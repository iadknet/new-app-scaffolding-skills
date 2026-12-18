"""Audit the dependencies of the development tools.

toolchain_audit.py TOOLS SOURCE KIT [DIRECTORY ...]

TOOLS is the installed tool directory. SOURCE is the tree to audit: the
checkout, or a snapshot of the Git index. KIT and each DIRECTORY are paths
inside SOURCE. A DIRECTORY with a uv.lock is one more Python tool; one with an
aqua.yaml is one more list of pinned tools.

The audit passes only when every scan completed. A finding in a Python lock
blocks. A finding in a pinned executable blocks when the newest eligible
release of the tool no longer has it, and is reported otherwise: nobody can
fix it yet. A valid exception allows a blocking finding. Anything the audit
cannot read or explain is a failure.

The images the sandbox is built from follow the same rule, with Trivy and
newer builds of the same image. The actions that the workflows pin are scanned
by commit, and a finding in one blocks.

The inventories of the executables and the SBOMs of the images are derived
from the pins. They are built on first use and kept under TOOLS/inventory.
"""

import datetime
import json
import os
import pathlib
import re
import sys
import tempfile
import tomllib

# -I keeps the script's folder off the module path; add only that folder.
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

import image_inventory as images  # noqa: E402
import toolchain_inventory as inventory  # noqa: E402
from toolchain_inventory import AuditError, run  # noqa: E402

POLICY = "toolchain-exceptions.toml"
PYPI = "https://pypi.org/simple"
COOLDOWN = "P7D"
MAX_EXCEPTION_DAYS = 30
EXCEPTION_TEXT = ("id", "target", "package", "version", "reason", "owner")
USES = re.compile(r"\s*(?:-\s+)?uses:\s*['\"]?([^\s'\"#]+)")


def load_toml(path):
    try:
        return tomllib.loads(path.read_text(encoding="utf-8"))
    except (OSError, UnicodeDecodeError, tomllib.TOMLDecodeError) as error:
        raise AuditError(f"cannot read {path.name}: {error}") from error


def load_exceptions(path, today):
    """Return the exceptions in the policy file, or raise on an invalid one."""
    policy = load_toml(path)
    entries = policy.pop("exceptions", [])
    if policy or not isinstance(entries, list):
        raise AuditError(f"{POLICY} may hold only [[exceptions]] entries")
    for number, entry in enumerate(entries, 1):
        where = f"{POLICY} exception {number}"
        if not isinstance(entry, dict) or set(entry) != {*EXCEPTION_TEXT, "expires"}:
            fields = ", ".join((*EXCEPTION_TEXT, "expires"))
            raise AuditError(f"{where} must have exactly these fields: {fields}")
        for field in EXCEPTION_TEXT:
            if not isinstance(entry[field], str) or not entry[field].strip():
                raise AuditError(f"{where}: {field} must be a non-empty string")
        expires = entry["expires"]
        # A datetime is a date too, so compare the exact type.
        if type(expires) is not datetime.date:
            raise AuditError(f"{where}: expires must be a date such as 2026-01-31")
        if expires <= today:
            raise AuditError(f"{where}: {entry['id']} expired on {expires} (UTC)")
        if (expires - today).days > MAX_EXCEPTION_DAYS:
            raise AuditError(
                f"{where}: expires is more than {MAX_EXCEPTION_DAYS} days away"
            )
    return entries


def locked_packages(project):
    """Validate a uv project and return its locked (name, version) pairs."""
    manifest = load_toml(project / "pyproject.toml")
    lock = load_toml(project / "uv.lock")
    settings = manifest.get("tool", {}).get("uv", {})
    if settings.get("exclude-newer") != "7 days" or settings.get("no-build") is not True:
        raise AuditError('pyproject.toml must keep exclude-newer = "7 days" and no-build = true')
    if lock.get("options", {}).get("exclude-newer-span") != COOLDOWN:
        raise AuditError("uv.lock was not resolved with the seven-day cooldown")
    packages = set()
    for package in lock.get("package", []):
        if package["source"] == {"virtual": "."}:
            continue
        label = f"{package['name']} {package.get('version')}"
        if package["source"] != {"registry": PYPI}:
            raise AuditError(f"{label} does not come from {PYPI}")
        wheels = package.get("wheels", [])
        if not wheels or not all(
            re.fullmatch(r"sha256:[0-9a-f]{64}", wheel.get("hash", "")) for wheel in wheels
        ):
            raise AuditError(f"{label} has no wheels with SHA-256 hashes")
        packages.add((package["name"], package["version"]))
    if not packages:
        raise AuditError("uv.lock lists no packages")
    return packages


def check_lock_is_current(tools, project):
    """Ask uv whether the lock still answers its manifest."""
    environment = {**os.environ, "UV_PYTHON_INSTALL_DIR": str(tools / "uv-python")}
    command = ["uv", "lock", "--check", "--managed-python", "--project", str(project)]
    result = run(command, environment)
    if result.returncode != 0:
        raise AuditError(
            "uv.lock does not match pyproject.toml; run make update-python-tools\n"
            + result.stderr.strip()
        )


def scan(sources):
    """Scan lockfiles with OSV-Scanner and return each one's findings.

    sources maps a lockfile argument to the (name, version) pairs it must hold.
    The result maps the same arguments to findings. OSV-Scanner exits 0 without
    findings and 1 with them. Other statuses mean the scan did not complete,
    even when it printed a well-formed empty result.
    """
    with tempfile.TemporaryDirectory() as scratch:
        # An empty configuration: an osv-scanner.toml beside a lock must not
        # filter findings before the toolchain policy sees them.
        config = pathlib.Path(scratch, "osv-scanner.toml")
        config.touch()
        command = ["osv-scanner", "scan", "source", "--format", "json", "--all-packages", "--config", str(config)]
        for lockfile in sources:
            command += ["--lockfile", lockfile]
        result = run(command)
    if result.returncode not in (0, 1):
        raise AuditError(
            f"OSV-Scanner did not complete (status {result.returncode})\n"
            + result.stderr.strip()
        )
    names = {pathlib.Path(lockfile.rpartition(":")[2]).name: lockfile for lockfile in sources}
    seen = {lockfile: set() for lockfile in sources}
    findings = {lockfile: [] for lockfile in sources}
    try:
        for source in json.loads(result.stdout)["results"]:
            lockfile = names[pathlib.Path(source["source"]["path"]).name]
            for item in source["packages"]:
                seen[lockfile].add((item["package"]["name"], item["package"]["version"]))
                findings[lockfile] += package_findings(item)
    except (ValueError, KeyError, TypeError, AttributeError) as error:
        raise AuditError(f"OSV-Scanner printed output this audit cannot read: {error!r}") from error
    for lockfile, expected in sources.items():
        if seen[lockfile] != expected:
            raise AuditError(
                f"OSV-Scanner reported {len(seen[lockfile])} packages and {len(expected)} were expected"
            )
    if any(findings.values()) != (result.returncode == 1):
        raise AuditError("OSV-Scanner's exit status and its findings disagree")
    return findings


def package_findings(item):
    """Yield one finding per vulnerability, with all the IDs it is known by."""
    package = item["package"]
    remaining = {advisory["id"] for advisory in item.get("vulnerabilities") or []}
    for group in item.get("groups") or []:
        ids = [*group["ids"], *(group.get("aliases") or [])]
        remaining -= set(ids)
        yield {**package, "ids": list(dict.fromkeys(ids))}
    for advisory in sorted(remaining):
        yield {**package, "ids": [advisory]}


def exception_for(target, finding, exceptions, used):
    """Return the exception that covers a finding, and note that it was used."""
    for number, entry in enumerate(exceptions):
        if (
            entry["id"] in finding["ids"]
            and entry["target"] == target
            and entry["package"] == finding["name"]
            and entry["version"] == finding["version"]
        ):
            used.add(number)
            return entry
    return None


def report_blocking(target, why, findings, exceptions, used):
    """Print findings that block and return how many have no exception."""
    blocked = 0
    for finding in findings:
        label = f"{finding['name']} {finding['version']}: {', '.join(finding['ids'])}"
        entry = exception_for(target, finding, exceptions, used)
        if entry:
            print(f"  excepted until {entry['expires']} ({entry['owner']}) {label}")
            print(f"    {entry['reason']}")
        else:
            blocked += 1
            print(f"  {why} {label}")
    return blocked


def audit_python(tools, source, projects, exceptions, used):
    failures = 0
    for project in projects:
        try:
            expected = locked_packages(source / project)
            check_lock_is_current(tools, source / project)
            lockfile = str(source / project / "uv.lock")
            findings = scan({lockfile: expected})[lockfile]
        except AuditError as error:
            failures += 1
            print(f"toolchain-audit: {project}: {error}", file=sys.stderr)
            continue
        print(f"toolchain-audit: {project}: scanned {len(expected)} packages")
        failures += report_blocking(project.name, f"VULNERABLE {project.name}:", findings, exceptions, used)
    return failures


def scan_inventories(inventories):
    """Scan package sets. inventories maps a label to ecosystem/name@version strings."""
    with tempfile.TemporaryDirectory() as scratch:
        sources, labels = {}, {}
        for number, (label, packages) in enumerate(inventories.items()):
            parsed = [inventory.PACKAGE.fullmatch(package).groups() for package in sorted(packages)]
            # OSV-Scanner's own format for a list of packages found elsewhere.
            document = {"results": [{"packages": [
                {"package": {"ecosystem": ecosystem, "name": name, "version": version}}
                for ecosystem, name, version in parsed
            ]}]}
            path = pathlib.Path(scratch, f"{number:04d}.json")
            path.write_text(json.dumps(document), encoding="utf-8")
            labels[f"osv-scanner:{path}"] = label
            sources[f"osv-scanner:{path}"] = {(name, version) for _, name, version in parsed}
        return {labels[lockfile]: findings for lockfile, findings in scan(sources).items()} if sources else {}


def fixed_by(findings, newer):
    """The findings that a newer release's findings no longer include."""
    remaining = {(finding["name"], advisory) for finding in newer for advisory in finding["ids"]}
    return [
        finding for finding in findings
        if not any((finding["name"], advisory) in remaining for advisory in finding["ids"])
    ]


def audit_executables(tools, source, kit, pins, image_pins, exceptions, used, now):
    pinned = inventory.load_all_pins(pins)
    coverage = inventory.load_coverage(source / kit / inventory.COVERAGE, now.date())
    # The same file lists the images that cannot be scanned.
    for image in image_pins:
        coverage.pop(image.name, None)
    scans, unsupported, problems = inventory.collect(tools, tools / "inventory" / "toolchain", pinned, coverage, now)
    aqua_root = pathlib.Path(os.environ.get("AQUA_ROOT_DIR") or tools / "aqua")
    problems += inventory.check_installed(pinned, aqua_root)
    for problem in problems:
        print(f"toolchain-audit: {problem}", file=sys.stderr)
    failures = len(problems)
    findings = scan_inventories(
        {(name, version): packages for name, versions in scans.items() for version, packages in versions}
    )
    verbose = os.environ.get("TOOLCHAIN_AUDIT_VERBOSE")
    for name, versions in scans.items():
        version, packages = versions[0]
        found = findings[name, version]
        print(f"toolchain-audit: {name} {version}: scanned {len(packages)} packages")
        fixed = []
        if len(versions) > 1:
            fixed = fixed_by(found, findings[name, versions[1][0]])
            why = f"FIXED IN {name} {versions[1][0]}:"  # the pin is behind a release without it
            failures += report_blocking(name, why, fixed, exceptions, used)
        waiting = [finding for finding in found if finding not in fixed]
        if waiting:
            print(f"  reported: {len(waiting)} known advisories that no eligible release of {name} fixes")
        for finding in waiting if verbose else ():
            print(f"    {finding['name']} {finding['version']}: {', '.join(finding['ids'])}")
    if not verbose and any(findings.values()):
        print("toolchain-audit: set TOOLCHAIN_AUDIT_VERBOSE=1 to list the reported advisories")
    for entry in unsupported:
        print(f"toolchain-audit: {entry['tool']} is not scanned: {entry['reason']}")
        print(f"  instead: {entry['alternative']} (reviewed {entry['reviewed']})")
    return failures


def audit_images(tools, source, kit, pinned, exceptions, used, now):
    coverage = inventory.load_coverage(source / kit / inventory.COVERAGE, now.date())
    scans, unsupported, problems = images.collect(tools, tools / "inventory" / "images", pinned, coverage, now)
    for problem in problems:
        print(f"toolchain-audit: {problem}", file=sys.stderr)
    failures = len(problems)
    verbose = os.environ.get("TOOLCHAIN_AUDIT_VERBOSE")
    for name, builds in scans.items():
        digest, path, packages = builds[0]
        found = images.scan(tools, [path])
        print(f"toolchain-audit: {name}@{images.short(digest)}: scanned {packages} packages")
        fixed = []
        if len(builds) > 1:
            fixed = fixed_by(found, images.scan(tools, [builds[1][1]]))
            why = f"FIXED IN {name}@{images.short(builds[1][0])}:"  # the pin is behind a build without it
            failures += report_blocking(name, why, fixed, exceptions, used)
        waiting = [finding for finding in found if finding not in fixed]
        if waiting:
            print(f"  reported: {len(waiting)} known advisories that no eligible build of {name} fixes")
        for finding in waiting if verbose else ():
            print(f"    {finding['name']} {finding['version']}: {', '.join(finding['ids'])}")
    for entry in unsupported:
        print(f"toolchain-audit: {entry['tool']} is not scanned: {entry['reason']}")
        print(f"  instead: {entry['alternative']} (reviewed {entry['reviewed']})")
    return failures


def pinned_actions(source, kit):
    """Return {(action, commit)} from the workflows, or raise on a reference that is not a commit."""
    folders = {source / ".github" / "workflows", source / kit.parent.parent / ".github" / "workflows"}
    actions = set()
    for folder in sorted(folders):
        for path in sorted(folder.glob("*")) if folder.is_dir() else ():
            for line in inventory.read(path).splitlines():
                used = USES.match(line)
                if not used or used.group(1).startswith(("./", "docker://")):
                    continue
                action, _, reference = used.group(1).partition("@")
                if not re.fullmatch(r"[0-9a-f]{40}", reference):
                    raise AuditError(f"{path.name}: {used.group(1)} is not pinned to a full commit")
                # owner/repo/path names a folder of the repository owner/repo.
                actions.add(("/".join(action.split("/")[:2]), reference))
    return actions


def audit_actions(source, kit, exceptions, used):
    actions = pinned_actions(source, kit)
    if not actions:
        print("toolchain-audit: the workflows use no action")
        return 0
    with tempfile.TemporaryDirectory() as scratch:
        # OSV matches a commit against the commit ranges of its advisories.
        document = {"results": [{"packages": [
            {"package": {"name": name, "commit": commit}} for name, commit in sorted(actions)
        ]}]}
        path = pathlib.Path(scratch, "actions.json")
        path.write_text(json.dumps(document), encoding="utf-8")
        lockfile = f"osv-scanner:{path}"
        findings = scan({lockfile: {(name, "") for name, _ in actions}})[lockfile]
    print(f"toolchain-audit: workflows: scanned {len(actions)} pinned actions")
    for finding in findings:
        finding["version"] = finding.get("commit", "")
    return report_blocking("workflows", "VULNERABLE action:", findings, exceptions, used)


def audit(tools, source, kit, projects, pins, now):
    exceptions = load_exceptions(source / kit / POLICY, now.date())
    used = set()
    failures = audit_python(tools, source, projects, exceptions, used)
    for part in (
        lambda: audit_executables(tools, source, kit, pins, images.load_pins(source, kit), exceptions, used, now),
        lambda: audit_images(tools, source, kit, images.load_pins(source, kit), exceptions, used, now),
        lambda: audit_actions(source, kit, exceptions, used),
    ):
        try:
            failures += part()
        except AuditError as error:
            failures += 1
            print(f"toolchain-audit: {error}", file=sys.stderr)
    for number, entry in enumerate(exceptions):
        if number not in used:
            print(f"toolchain-audit: exception {entry['id']} for {entry['target']} matches nothing; remove it")
    if failures:
        raise AuditError(f"{failures} problem(s) block this change")
    print("Toolchain audit passed.")


def main(arguments):
    tools, source, kit = (pathlib.Path(argument) for argument in arguments[:3])
    projects, pins = [kit / "skill-scanner"], [source / kit]
    for directory in map(pathlib.Path, arguments[3:]):
        if (source / directory / "aqua.yaml").exists():
            pins.append(source / directory)
        else:
            projects.append(directory)
    audit(tools, source, kit, projects, pins, datetime.datetime.now(datetime.UTC))


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except AuditError as failure:
        sys.exit(f"toolchain-audit: {failure}")
