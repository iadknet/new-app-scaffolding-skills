"""The pinned tools, their release artifacts and their dependency inventories.

A pin directory holds aqua.yaml and aqua-checksums.json, and the kit also holds
install-aqua. An inventory is the list of packages OSV-Scanner finds inside the
executables of one release artifact. Nothing of it is committed: the audit
builds an inventory from the checksum-verified artifact the first time it sees
a pin and keeps it in TOOLS/inventory/toolchain/TOOL/VERSION/OS-ARCH.json.

Once a day the audit also asks upstream for the newest release that is at
least seven days old. When that is newer than the pin, its inventory lets the
audit tell a finding that an upgrade fixes from one that has no fixed release
yet. TOOL/upstream.json keeps the answer.
"""

import dataclasses
import datetime
import hashlib
import json
import os
import pathlib
import platform
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
import tomllib
import urllib.error
import urllib.request

COVERAGE = "toolchain-coverage.toml"
COVERAGE_FIELDS = ("tool", "reason", "alternative", "reviewed")
COOLDOWN = datetime.timedelta(days=7)
# How long an answer about newer releases counts before upstream is asked again.
UPSTREAM_TTL = datetime.timedelta(hours=24)
PLATFORMS = (("darwin", "amd64"), ("darwin", "arm64"), ("linux", "amd64"), ("linux", "arm64"))
TIMEOUT = 300
# Copier's statement markers, spelled so that this file holds none itself.
OPEN, CLOSE = "{" + "%", "%" + "}"
JINJA = re.compile(re.escape(OPEN) + r"-?\s*(.*?)\s*-?" + re.escape(CLOSE))
PIN = re.compile(r"- name: ([\w.-]+/[\w.-]+)@([\w.+-]+)")
PACKAGE = re.compile(r"([^/@\s]+)/(\S+)@([^@\s]+)")
SHA256 = re.compile(r"[0-9a-f]{64}")
EXTRACT = (
    "osv-scanner scan source --format json --all-packages --offline"
    " --x-no-default-plugins --x-plugins go/binary"
    " --x-plugins rust/cargoauditable"
    # Extraction only: no advisory is looked up, so no network is used.
    " --x-disable-plugins vulnmatch/osvlocal"
).split()


class AuditError(Exception):
    """A reason the audit cannot pass."""


@dataclasses.dataclass
class Tool:
    """One pinned tool. artifacts maps (os, arch) to (checksum ID, SHA-256)."""

    repo: str
    version: str
    condition: str | None = None
    artifacts: dict = dataclasses.field(default_factory=dict)
    source_archive: bool = False
    bootstrap: bool = False

    @property
    def name(self):
        return self.repo.split("/")[1]


def read(path):
    try:
        return path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as error:
        raise AuditError(f"cannot read {path.name}: {error}") from error


def read_template(directory, name):
    """Read a pin file, which the template stores with a .jinja suffix."""
    for path in (directory / name, directory / f"{name}.jinja"):
        if path.exists():
            return read(path)
    raise AuditError(f"{directory.name} has no {name}")


def run(command, environment=None, timeout=TIMEOUT):
    try:
        return subprocess.run(
            command, env=environment, capture_output=True, text=True, timeout=timeout, check=False
        )
    except (OSError, subprocess.TimeoutExpired) as error:
        raise AuditError(f"cannot run {command[0]}: {error}") from error


def platform_of(asset):
    """The (os, arch) an asset name states, or None for another platform."""
    name = asset.lower()
    systems = [system for system, words in (("darwin", "darwin|apple|macos"), ("linux", "linux")) if re.search(words, name)]
    machines = [machine for machine, words in (("arm64", "arm64|aarch64"), ("amd64", "amd64|x86_64|x64|64bit")) if re.search(words, name)]
    if len(systems) != 1 or len(machines) != 1:
        raise AuditError(f"cannot tell the platform of {asset}")
    return systems[0], machines[0]


def load_pins(directory):
    """Read the pins, checksum records and bootstrap pin of one directory."""
    tools = []
    condition = None
    in_packages = False
    for line in read_template(directory, "aqua.yaml").splitlines():
        text = line.strip()
        statement = JINJA.fullmatch(text)
        if statement:
            if statement[1].startswith("if "):
                condition = statement[1][3:]
            elif statement[1] == "endif":
                condition = None
            else:
                raise AuditError(f"aqua.yaml: cannot read {text}")
        elif text == "packages:":
            in_packages = True
        elif in_packages and text and not text.startswith("#"):
            pin = PIN.fullmatch(text)
            if not pin:
                raise AuditError(f"aqua.yaml: expected '- name: owner/repo@version', got: {text}")
            tools.append(Tool(pin[1], pin[2], condition))

    records = "\n".join(
        line for line in read_template(directory, "aqua-checksums.json").splitlines() if not JINJA.fullmatch(line.strip())
    )
    try:
        entries = [(entry["id"], entry["algorithm"], entry["checksum"].lower()) for entry in json.loads(records)["checksums"]]
    except (ValueError, KeyError, TypeError, AttributeError) as error:
        raise AuditError(f"cannot read aqua-checksums.json: {error!r}") from error
    for identifier, algorithm, checksum in entries:
        parts = identifier.split("/")
        if parts[0] == "registries":
            continue
        if algorithm != "sha256" or not SHA256.fullmatch(checksum):
            raise AuditError(f"{identifier} has no SHA-256 checksum")
        if parts[0] in ("github_release", "github_archive") and len(parts) >= 5:
            owners = [tool for tool in tools if (tool.repo, tool.version) == ("/".join(parts[2:4]), parts[4])]
        elif parts[0] == "http":
            owners = [tool for tool in tools if tool.version in parts[-1]]
        else:
            raise AuditError(f"cannot read the checksum record {identifier}")
        if len(owners) != 1:
            raise AuditError(f"the checksum record {identifier} matches no pin; run make update-checksums")
        if parts[0] == "github_archive":
            owners[0].source_archive = True
        else:
            owners[0].artifacts[platform_of(parts[-1])] = (identifier, checksum)
    for tool in tools:
        if not tool.source_archive and set(tool.artifacts) != set(PLATFORMS):
            raise AuditError(f"{tool.name} {tool.version} lacks a checksum for a platform; run make update-checksums")

    installer = directory / "install-aqua"
    if installer.exists():
        values = dict(re.findall(r"^(version|sha256_arm64|sha256_amd64)=(\S+)$", read(installer), re.MULTILINE))
        if len(values) != 3:
            raise AuditError("install-aqua does not pin a version and two checksums")
        aqua = Tool("aquaproj/aqua", values["version"], bootstrap=True)
        for machine in ("amd64", "arm64"):
            asset = f"aqua_linux_{machine}.tar.gz"
            identifier = f"github_release/github.com/aquaproj/aqua/{aqua.version}/{asset}"
            aqua.artifacts["linux", machine] = (identifier, values[f"sha256_{machine}"].lower())
        tools.append(aqua)
    return tools


def load_all_pins(directories):
    """Merge pin directories. A tool pinned twice must be pinned alike."""
    merged = {}
    for directory in directories:
        for tool in load_pins(directory):
            known = merged.setdefault(tool.repo, tool)
            if (known.version, known.artifacts) != (tool.version, tool.artifacts):
                raise AuditError(f"{tool.name} is pinned differently in {directory.name or 'the repository'}")
    names = [tool.name for tool in merged.values()]
    if len(names) != len(set(names)):
        raise AuditError("two pinned tools share a name")
    return sorted(merged.values(), key=lambda tool: tool.name)


def load_coverage(path, today):
    """Return the reviewed tools that cannot be scanned, by name."""
    try:
        manifest = tomllib.loads(read(path))
    except tomllib.TOMLDecodeError as error:
        raise AuditError(f"cannot read {COVERAGE}: {error}") from error
    entries = manifest.pop("unsupported", [])
    if manifest or not isinstance(entries, list):
        raise AuditError(f"{COVERAGE} may hold only [[unsupported]] entries")
    coverage = {}
    for number, entry in enumerate(entries, 1):
        where = f"{COVERAGE} entry {number}"
        if not isinstance(entry, dict) or set(entry) != set(COVERAGE_FIELDS):
            raise AuditError(f"{where} must have exactly these fields: {', '.join(COVERAGE_FIELDS)}")
        if not all(isinstance(entry[field], str) and entry[field].strip() for field in COVERAGE_FIELDS[:3]):
            raise AuditError(f"{where}: tool, reason and alternative must be non-empty strings")
        if type(entry["reviewed"]) is not datetime.date or entry["reviewed"] > today:
            raise AuditError(f"{where}: reviewed must be a past date such as 2026-01-31")
        coverage[entry["tool"]] = entry
    return coverage


def upgrade_artifacts(tool, version):
    """The artifacts of another release, named like the pinned ones."""
    artifacts = {}
    for key, (identifier, _) in tool.artifacts.items():
        renamed = identifier.replace(tool.version, version)
        artifacts[key] = renamed.replace(tool.version.lstrip("v"), version.lstrip("v"))
    return artifacts


def render(tool, version, key, identifier, checksum, packages):
    record = {
        "tool": tool.repo,
        "version": version,
        "os": key[0],
        "arch": key[1],
        "artifact": identifier,
        "sha256": checksum,
        "packages": packages,
    }
    return json.dumps(record, indent=2) + "\n"


def read_inventory(path, tool, version, key, identifier, checksum=None):
    """Return the packages of one cached inventory, or raise if it is not that artifact's."""
    label = f"{tool.name} {version} {key[0]}-{key[1]}"
    if not path.is_file():
        raise AuditError(f"no inventory for {label}")
    try:
        record = json.loads(read(path))
        packages = record.pop("packages")
        valid = all(isinstance(package, str) and PACKAGE.fullmatch(package) for package in packages)
        recorded = record.pop("sha256")
    except (ValueError, KeyError, TypeError, AttributeError) as error:
        raise AuditError(f"cannot read the inventory of {label}: {error!r}") from error
    expected = {"tool": tool.repo, "version": version, "os": key[0], "arch": key[1], "artifact": identifier}
    if record != expected or not isinstance(recorded, str) or not SHA256.fullmatch(recorded):
        raise AuditError(f"the inventory of {label} is for another artifact")
    if checksum is not None and recorded != checksum:
        raise AuditError(f"the inventory of {label} has another checksum than the pin")
    if not valid or packages != sorted(set(packages)):
        raise AuditError(f"the inventory of {label} is not a sorted list of ecosystem/name@version")
    return packages, recorded


def host_platform():
    system = {"darwin": "darwin", "linux": "linux"}.get(sys.platform)
    machine = {"arm64": "arm64", "aarch64": "arm64", "x86_64": "amd64", "amd64": "amd64"}.get(platform.machine().lower())
    return system, machine


def write(path, text):
    """Write a cache file whole, so an interrupted run leaves no half of one."""
    path.parent.mkdir(parents=True, exist_ok=True)
    partial = path.with_name(f"{path.name}.{os.getpid()}.partial")
    partial.write_text(text, encoding="utf-8")
    os.replace(partial, path)


def packages_of(tools_directory, store, tool, version, key, identifier, checksum):
    """Return the packages of one release artifact: from the cache, or else from the artifact."""
    path = store / tool.name / version / f"{key[0]}-{key[1]}.json"
    try:
        return read_inventory(path, tool, version, key, identifier, checksum)[0]
    except AuditError:
        pass
    artifact, digest = fetch(tools_directory, identifier, checksum)
    packages = extract_packages(artifact)
    write(path, render(tool, version, key, identifier, digest, packages))
    print(f"toolchain-audit: {tool.name} {version}: read {len(packages)} packages from its release artifact")
    return packages


def remembered(path, pinned, now, lookup, describe):
    """Return lookup()'s answer for a pin, asked at most once a day and kept in path.

    The answer is a dictionary, or None when nothing newer is eligible. When
    upstream cannot be reached, an answer less than a week old still counts.
    """
    record = None
    try:
        record = json.loads(read(path))
        checked = datetime.datetime.fromisoformat(record["checked"])
        if record["pinned"] != pinned or not (record["newer"] is None or isinstance(record["newer"], dict)):
            record = None
    except (AuditError, ValueError, KeyError, TypeError):
        record = None
    if record and datetime.timedelta(0) <= now - checked < UPSTREAM_TTL:
        return record["newer"]
    try:
        newer = lookup()
    except AuditError as error:
        if record is None or not datetime.timedelta(0) <= now - checked < COOLDOWN:
            raise
        print(f"toolchain-audit: {error}", file=sys.stderr)
        print(f"toolchain-audit: {describe}: using the answer of {record['checked'][:10]}", file=sys.stderr)
        return record["newer"]
    write(path, json.dumps({"pinned": pinned, "checked": now.isoformat(), "newer": newer}, indent=2) + "\n")
    return newer


def collect(tools_directory, store, tools, coverage, now):
    """Build or reuse the inventories of the pinned tools.

    Returns (scans, unsupported, problems). scans maps a tool name to its
    pinned version with its packages on this computer's platform, then the
    same for the newest eligible release when that is newer. A problem is
    anything that could not be read or explained.
    """
    scans, unsupported, problems = {}, [], []
    here = host_platform()
    for tool in tools:
        listed = coverage.get(tool.name)
        if tool.source_archive:
            if listed:
                unsupported.append(listed)
            else:
                problems.append(f"{tool.name} is a source archive without an inventory; review it in {COVERAGE}")
            continue
        try:
            # A tool without an artifact for this platform is still scanned.
            key = here if here in tool.artifacts else min(tool.artifacts)
            identifier, checksum = tool.artifacts[key]
            found = [(tool.version, set(packages_of(tools_directory, store, tool, tool.version, key, identifier, checksum)))]
            if found[0][1]:
                newer = remembered(
                    store / tool.name / "upstream.json", tool.version, now,
                    lambda tool=tool: newest_eligible(tool, now), f"{tool.name}'s releases",
                )
                if newer:
                    version = newer["version"]
                    if not isinstance(version, str) or not re.fullmatch(r"[\w.+-]+", version):
                        raise AuditError(f"cannot read the newer release recorded for {tool.name}")
                    # The newer artifact has no committed checksum: its digest is recorded, and it is never run.
                    renamed = upgrade_artifacts(tool, version)[key]
                    found.append((version, set(packages_of(tools_directory, store, tool, version, key, renamed, None))))
        except AuditError as error:
            problems.append(f"{tool.name}: {error}")
            continue
        if not found[0][1]:
            # No packages is no evidence of safety: someone must have reviewed it.
            if listed:
                unsupported.append(listed)
            else:
                problems.append(f"nothing could be extracted from {tool.name}; review it in {COVERAGE}")
        elif listed:
            problems.append(f"{tool.name} has an inventory; remove it from {COVERAGE}")
        else:
            scans[tool.name] = found
    for name in coverage.keys() - {tool.name for tool in tools}:
        print(f"toolchain-audit: {COVERAGE} lists {name}, which is not pinned here")
    return scans, unsupported, problems


def check_installed(tools, aqua_root):
    """Return a problem for each pinned tool this computer has not installed."""
    system, machine = host_platform()
    problems = []
    for tool in tools:
        if tool.bootstrap:
            # On a Mac aqua comes from Homebrew, which this audit does not cover.
            if system == "linux" and tool.version.lstrip("v") not in run(["aqua", "--version"]).stdout:
                problems.append(f"the installed aqua is not the pinned {tool.version}")
        elif not tool.source_archive and tool.condition is None:
            # A conditional tool belongs to a stack that only a rendered project installs.
            identifier = tool.artifacts.get((system, machine), ("",))[0]
            if not identifier or not (aqua_root / "pkgs" / identifier).is_dir():
                problems.append(f"{tool.name} {tool.version} is not installed; run make setup")
    return problems


def download_url(identifier):
    kind, _, rest = identifier.partition("/")
    # The tests serve release artifacts from a folder.
    base = os.environ.get("TOOLCHAIN_DOWNLOAD_URL") or "https:/"
    if kind == "github_release":
        host, owner, repo, version, asset = rest.split("/")
        return f"{base}/{host}/{owner}/{repo}/releases/download/{version}/{asset}"
    if kind == "http":
        return f"{base}/{rest}"
    raise AuditError(f"cannot download {identifier}")


def fetch(tools_directory, identifier, checksum=None):
    """Download a release artifact, or reuse a cached one, and check its SHA-256.

    Without a checksum the artifact is new to this repository: its digest is
    returned and recorded. Artifacts are read, never run.
    """
    cache = tools_directory / "toolchain-cache"
    cache.mkdir(parents=True, exist_ok=True)
    if checksum and (cache / checksum).is_file():
        if hashlib.file_digest((cache / checksum).open("rb"), "sha256").hexdigest() == checksum:
            return cache / checksum, checksum
    digest = hashlib.sha256()
    with tempfile.NamedTemporaryFile(dir=cache, delete=False) as partial:
        try:
            with urllib.request.urlopen(download_url(identifier), timeout=TIMEOUT) as response:
                while block := response.read(1 << 20):
                    digest.update(block)
                    partial.write(block)
        except (OSError, ValueError) as error:
            os.unlink(partial.name)
            raise AuditError(f"cannot download {identifier}: {error}") from error
    if checksum and digest.hexdigest() != checksum:
        os.unlink(partial.name)
        raise AuditError(f"{identifier} does not match its SHA-256 checksum")
    os.replace(partial.name, cache / digest.hexdigest())
    return cache / digest.hexdigest(), digest.hexdigest()


def extract_packages(artifact):
    """List the packages built into the executables of a release artifact."""
    with tempfile.TemporaryDirectory() as scratch:
        count = 0
        if tarfile.is_tarfile(artifact):
            with tarfile.open(artifact) as archive:
                for member in archive:
                    if member.isfile() and member.mode & 0o111:
                        count += 1
                        target = pathlib.Path(scratch, f"{count:05d}")
                        with archive.extractfile(member) as source, target.open("wb") as copy:
                            shutil.copyfileobj(source, copy)
                        target.chmod(0o755)
        else:
            count = 1
            shutil.copyfile(artifact, pathlib.Path(scratch, "00001"))
            pathlib.Path(scratch, "00001").chmod(0o755)
        if not count:
            raise AuditError("the artifact holds no executable")
        result = run([*EXTRACT, scratch])
    if result.returncode == 128:
        return []
    if result.returncode != 0:
        raise AuditError(f"OSV-Scanner could not extract (status {result.returncode})\n{result.stderr.strip()}")
    try:
        packages = {
            "{ecosystem}/{name}@{version}".format(**item["package"])
            for source in json.loads(result.stdout)["results"]
            for item in source["packages"]
        }
    except (ValueError, KeyError, TypeError) as error:
        raise AuditError(f"OSV-Scanner printed an inventory this audit cannot read: {error!r}") from error
    if not all(PACKAGE.fullmatch(package) for package in packages):
        raise AuditError("OSV-Scanner printed a package without an ecosystem, name or version")
    return sorted(packages)


def github(path):
    """Read the GitHub API, with a token when the environment has one."""
    base = os.environ.get("GITHUB_API_URL") or "https://api.github.com"
    request = urllib.request.Request(f"{base}/{path}", headers={"Accept": "application/vnd.github+json"})
    token = os.environ.get("GH_TOKEN") or os.environ.get("GITHUB_TOKEN")
    if token:
        request.add_header("Authorization", f"Bearer {token}")
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            return json.load(response)
    except (OSError, ValueError) as error:
        raise AuditError(f"cannot read the GitHub API at {path}: {error}") from error


def numbers(version):
    return tuple(int(number) for number in re.findall(r"\d+", version))


def newest_eligible(tool, now):
    """The newest release at least seven days old that is newer than the pin.

    Returns {version, published} or None.
    """
    cutoff = now - COOLDOWN
    if tool.repo == "golang/go":
        # Go publishes no GitHub releases. Stay on the pinned minor version.
        line = re.match(r"go\d+\.\d+", tool.version)[0] + "."
        try:
            with urllib.request.urlopen("https://go.dev/dl/?mode=json&include=all", timeout=60) as response:
                listed = [release["version"] for release in json.load(response) if release["stable"]]
        except (OSError, ValueError, KeyError) as error:
            raise AuditError(f"cannot read the Go release list: {error}") from error
        newer = [version for version in listed if version.startswith(line) and numbers(version) > numbers(tool.version)]
        for version in sorted(newer, key=numbers, reverse=True):
            published = github(f"repos/golang/go/commits/{version}")["commit"]["committer"]["date"]
            if datetime.datetime.fromisoformat(published) <= cutoff:
                return {"version": version, "published": published}
        return None
    eligible = [
        (numbers(release["tag_name"]), release["tag_name"], release["published_at"])
        for release in github(f"repos/{tool.repo}/releases?per_page=100")
        if not release["draft"]
        and not release["prerelease"]
        and numbers(release["tag_name"]) > numbers(tool.version)
        and datetime.datetime.fromisoformat(release["published_at"]) <= cutoff
    ]
    if not eligible:
        return None
    _, version, published = max(eligible)
    return {"version": version, "published": published}
