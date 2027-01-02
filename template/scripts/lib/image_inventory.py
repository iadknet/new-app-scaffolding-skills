"""Inventory the container images that the sandbox is built from.

The Makefile and the project kit's Dockerfile pin each image by digest. This
module lists those pins and asks Trivy for a CycloneDX SBOM of each one, for
this computer's architecture, read from the registry without Docker. Nothing of
it is committed: a reduced copy is kept in TOOLS/inventory/images, and Trivy
scans that copy on later runs without the image.

Once a day Docker Hub is asked for a newer build of each image that was pushed
at least seven days ago; IMAGE/upstream.json keeps the answer.
"""

import dataclasses
import datetime
import hashlib
import json
import os
import pathlib
import re
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor

from toolchain_inventory import COOLDOWN, JINJA, AuditError, host_platform, read, read_template, remembered, run, write

REGISTRY = "https://registry-1.docker.io"
HUB = "https://hub.docker.com/v2/repositories"
TOKENS = "https://auth.docker.io/token?service=registry.docker.io&scope=repository:{}:pull"
MANIFESTS = ", ".join((
    "application/vnd.oci.image.index.v1+json",
    "application/vnd.docker.distribution.manifest.list.v2+json",
    "application/vnd.oci.image.manifest.v1+json",
    "application/vnd.docker.distribution.manifest.v2+json",
))
PIN = re.compile(r"(?<![\w./-])(?:docker\.io/)?([a-z0-9][a-z0-9._/-]*?)(?::([\w][\w.-]*))?@(sha256:[0-9a-f]{64})")
RANDOM = re.compile(r"[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}")


@dataclasses.dataclass
class Image:
    """One image pinned by digest, and the template condition around the pin."""

    repository: str
    tag: str | None
    digest: str
    condition: str | None = None

    @property
    def name(self):
        return self.repository.removeprefix("library/")

    @property
    def folder(self):
        return self.name.rpartition("/")[2]


def short(digest):
    return digest.removeprefix("sha256:")[:12]


def pins_in(text, images):
    """Add the pins in one file. An else branch inverts its condition."""
    conditions = []
    for line in text.splitlines():
        statement = JINJA.search(line)
        if statement:
            words = statement.group(1)
            if words.startswith("if "):
                conditions.append(words[3:])
            elif words == "else" and conditions:
                conditions.append(f"not ({conditions.pop()})")
            elif words == "endif" and conditions:
                conditions.pop()
            else:
                raise AuditError(f"cannot follow the template statement: {line.strip()}")
            continue
        if line.lstrip().startswith("#"):
            continue
        for repository, tag, digest in PIN.findall(line):
            if "/" not in repository:
                repository = f"library/{repository}"
            image = Image(repository, tag or None, digest, " and ".join(conditions) or None)
            if images.setdefault(image.name, image) != image:
                raise AuditError(f"{image.name} is pinned to two digests")


def load_pins(source, kit):
    """The images pinned by the Makefile beside the kits and by the kit's Dockerfile."""
    images = {}
    pins_in(read_template(source / kit.parent.parent, "Makefile"), images)
    pins_in(read_template(source / kit, "project.dockerfile"), images)
    if not images:
        raise AuditError("no image is pinned by digest")
    return [images[name] for name in sorted(images)]


class Registry:
    """Read Docker Hub: its list of an image's tags, and when a digest was built."""

    def __init__(self):
        self.tokens = {}

    def fetch(self, url, headers):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=60) as response:
                return response.read()
        except urllib.error.HTTPError as error:
            hint = "; Docker Hub limits anonymous requests per hour, so try again later" if error.code == 429 else ""
            raise AuditError(f"cannot read {url}: {error}{hint}") from error
        except (OSError, ValueError) as error:
            raise AuditError(f"cannot read {url}: {error}") from error

    def get(self, repository, path, accept=MANIFESTS):
        base = os.environ.get("IMAGE_REGISTRY_URL")
        headers = {"Accept": accept}
        if base:
            return self.fetch(f"{base}/v2/{repository}/{path}", headers)
        if repository not in self.tokens:
            try:
                self.tokens[repository] = json.loads(self.fetch(TOKENS.format(repository), {}))["token"]
            except (ValueError, KeyError) as error:
                raise AuditError(f"cannot sign in to the registry for {repository}: {error!r}") from error
        headers["Authorization"] = f"Bearer {self.tokens[repository]}"
        return self.fetch(f"{REGISTRY}/v2/{repository}/{path}", headers)

    def built(self, repository, digest):
        """Return when a digest was built, from its amd64 image."""
        try:
            manifest = json.loads(self.get(repository, f"manifests/{digest}"))
            for entry in manifest.get("manifests", []):
                platform = entry.get("platform", {})
                if (platform.get("os"), platform.get("architecture")) == ("linux", "amd64"):
                    manifest = json.loads(self.get(repository, f"manifests/{entry['digest']}"))
                    break
            config = json.loads(self.get(repository, f"blobs/{manifest['config']['digest']}", "*/*"))
            return when(config["created"])
        except (ValueError, KeyError, TypeError, AttributeError) as error:
            raise AuditError(f"cannot read when {repository}@{short(digest)} was built: {error!r}") from error

    def tags(self, repository):
        """Return [(tag, digest, time of the push)], newest push first."""
        base = os.environ.get("IMAGE_REGISTRY_URL")
        url = f"{base}/hub/{repository}/tags" if base else f"{HUB}/{repository}/tags?page_size=100"
        found = []
        try:
            # Two pages: more tags than that are older than any pin worth following.
            for _ in range(2):
                page = json.loads(self.fetch(url, {"Accept": "application/json"}))
                found += [
                    (entry["name"], entry["digest"], when(entry["tag_last_pushed"]))
                    for entry in page["results"] if entry.get("digest")
                ]
                url = page.get("next")
                if not url:
                    break
        except (ValueError, KeyError, TypeError) as error:
            raise AuditError(f"cannot list the tags of {repository}: {error!r}") from error
        return sorted(found, key=lambda entry: entry[2], reverse=True)


def when(text):
    """Parse a timestamp; Python 3.12 reads at most six digits of a fraction."""
    text = re.sub(r"(\.\d{6})\d+", r"\1", text.replace("Z", "+00:00"))
    return datetime.datetime.fromisoformat(text)


def newest_eligible(image, registry, now):
    """Return {tag, digest, pushed} of the newest build past the cooldown, or None.

    A pin with a tag follows that tag. A pin without one follows the image's
    version tags. None means that the pin is the newest such build, or that no
    newer one is old enough yet. A build counts as newer when it was pushed
    after the pinned one was pushed, or built when no tag names the pin now.
    """
    wanted = (lambda tag: tag == image.tag) if image.tag else (lambda tag: re.fullmatch(r"v?\d+(\.\d+)*", tag))
    for tag, digest, pushed in registry.tags(image.repository):
        if not wanted(tag):
            continue
        if digest == image.digest:
            return None
        if pushed <= now - COOLDOWN:
            if pushed <= registry.built(image.repository, image.digest):
                return None
            return {"tag": tag, "digest": digest, "pushed": pushed.strftime("%Y-%m-%dT%H:%M:%SZ")}
    return None


def cache_of(tools):
    cache = pathlib.Path(tools, "trivy-cache")
    (cache / "tmp").mkdir(parents=True, exist_ok=True)
    return cache


def trivy(tools, *arguments):
    cache = cache_of(tools)
    # Trivy unpacks image layers in its temporary folder; keep them out of /tmp.
    environment = {**os.environ, "TMPDIR": str(cache / "tmp")}
    return run(["trivy", *arguments, "--quiet", "--cache-dir", str(cache)], environment, timeout=1800)


def reduce(document, image, digest, architecture):
    """Keep what a later scan needs from Trivy's SBOM, in a reproducible form.

    Trivy writes a random serial number, a timestamp and random references
    for components without a package URL. Licenses, suppliers, layers and the
    dependency graph are dropped: scanning the result finds the same advisories,
    and two runs on one image give the same file.
    """
    components = []
    for component in document.get("components", []):
        kept = {key: component[key] for key in ("type", "group", "name", "version", "purl") if key in component}
        reference = component["bom-ref"]
        if RANDOM.fullmatch(reference):
            reference = f"{component['type']}:{component['name']}@{component.get('version', '')}"
        kept["bom-ref"] = reference
        properties = [item for item in component.get("properties", []) if "Layer" not in item["name"]]
        if properties:
            kept["properties"] = sorted(properties, key=lambda item: (item["name"], item["value"]))
        components.append(kept)
    reduced = {
        "bomFormat": "CycloneDX",
        "specVersion": document["specVersion"],
        "version": 1,
        "metadata": {"component": {
            "bom-ref": "image", "type": "container", "name": f"{image.name}@{digest}",
            "properties": [{"name": "platform", "value": f"linux/{architecture}"}],
        }},
        # One package installed twice has one reference: order by everything.
        "components": sorted(components, key=lambda component: json.dumps(component, sort_keys=True)),
    }
    return json.dumps(reduced, indent=1, sort_keys=True) + "\n"


def sbom(tools, image, digest, architecture):
    """Ask Trivy for the SBOM of one image on one architecture, from the registry."""
    reference = f"{image.repository}@{digest}"
    result = trivy(
        tools, "image", "--image-src", "remote", "--platform", f"linux/{architecture}",
        "--format", "cyclonedx", "--skip-java-db-update", reference,
    )
    if result.returncode != 0:
        raise AuditError(f"Trivy could not read {reference} for {architecture}\n{result.stderr.strip()}")
    try:
        return reduce(json.loads(result.stdout), image, digest, architecture)
    except (ValueError, KeyError, TypeError) as error:
        raise AuditError(f"Trivy printed an SBOM this audit cannot read: {error!r}") from error


def cached_sbom(tools, store, image, digest, architecture):
    """Return (path, package count) of an image's SBOM: from the cache, or else from the registry."""
    path = store / image.folder / short(digest) / f"linux-{architecture}.cdx.json"
    try:
        document = json.loads(read(path))
        subject = document["metadata"]["component"]
        if subject["name"] != f"{image.name}@{digest}" or subject["properties"][0]["value"] != f"linux/{architecture}":
            raise ValueError("it describes another image")
        return path, len(packages_in(document))
    except (AuditError, ValueError, KeyError, TypeError, IndexError):
        pass
    text = sbom(tools, image, digest, architecture)
    write(path, text)
    count = len(packages_in(json.loads(text)))
    print(f"toolchain-audit: {image.name}@{short(digest)}: read {count} packages from the registry")
    return path, count


def packages_in(document):
    """The package components of an SBOM. Two can share a reference: one package installed twice."""
    return [component["bom-ref"] for component in document["components"] if component["type"] == "library"]


def collect(tools, store, images, coverage, now):
    """Build or reuse the SBOMs of the pinned images.

    Returns (scans, unsupported, problems). scans maps an image name to its
    pinned digest with its SBOM and package count, then the same for the
    newest eligible build when that is newer.
    """
    scans, unsupported, problems = {}, [], []
    architecture = host_platform()[1]
    registry = Registry()
    for image in images:
        listed = coverage.get(image.name)
        try:
            if architecture is None:
                raise AuditError("this computer's architecture has no Linux images")
            found = [(image.digest, *cached_sbom(tools, store, image, image.digest, architecture))]
            if found[0][2]:
                newer = remembered(
                    store / image.folder / "upstream.json", image.digest, now,
                    lambda image=image: newest_eligible(image, registry, now), f"{image.name}'s builds",
                )
                if newer:
                    if not re.fullmatch(r"sha256:[0-9a-f]{64}", str(newer.get("digest"))):
                        raise AuditError(f"cannot read the newer build recorded for {image.name}")
                    found.append((newer["digest"], *cached_sbom(tools, store, image, newer["digest"], architecture)))
        except AuditError as error:
            problems.append(f"{image.name}: {error}")
            continue
        if not found[0][2]:
            # No packages is no evidence of safety: someone must have reviewed it.
            if listed:
                unsupported.append(listed)
            else:
                problems.append(f"Trivy found no package in {image.name}; review it in the coverage file")
        elif listed:
            problems.append(f"{image.name} has an SBOM with packages; remove it from the coverage file")
        else:
            scans[image.name] = found
    return scans, unsupported, problems


def update_database(tools):
    """Fetch Trivy's advisory database unless the cached one is current."""
    result = trivy(tools, "image", "--download-db-only")
    if result.returncode != 0:
        raise AuditError(f"Trivy could not update its advisory database\n{result.stderr.strip()}")


def scan_one(tools, path, expected):
    result = trivy(
        tools, "sbom", "--skip-db-update", "--skip-java-db-update", "--format", "json", "--list-all-pkgs", str(path)
    )
    if result.returncode != 0:
        raise AuditError(f"Trivy did not complete on {path.name} (status {result.returncode})\n{result.stderr.strip()}")
    try:
        results = json.loads(result.stdout).get("Results") or []
        seen = sum(len(entry.get("Packages") or []) for entry in results)
        findings = [
            {"name": item["PkgName"], "version": item["InstalledVersion"], "ids": [item["VulnerabilityID"]]}
            for entry in results for item in entry.get("Vulnerabilities") or []
        ]
    except (ValueError, KeyError, TypeError, AttributeError) as error:
        raise AuditError(f"Trivy printed output this audit cannot read: {error!r}") from error
    if seen != expected:
        raise AuditError(f"Trivy read {seen} packages from {path.name} and {expected} were expected")
    return findings


def scan(tools, files):
    """Scan committed SBOMs with Trivy and return the distinct findings of all of them."""
    update_database(tools)
    with ThreadPoolExecutor(max_workers=4) as pool:
        jobs = [pool.submit(scan_one, tools, path, len(packages_in(json.loads(read(path))))) for path in files]
        found = {}
        for job in jobs:
            for finding in job.result():
                found[finding["name"], finding["version"], finding["ids"][0]] = finding
    return [found[key] for key in sorted(found)]
