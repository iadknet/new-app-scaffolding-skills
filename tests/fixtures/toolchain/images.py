"""Write image pins, a registry and image contents for tests/image-inventory.bats.

images.py PROJECT REGISTRY CONTENTS [NAME=PACKAGES[>NEWER] ...]

Each NAME is pinned by digest: in the Makefile when it has a slash, and in the
kit's Dockerfile, with the tag stable, when it has none. PACKAGES are
name@version, separated by commas; none is an image without packages. NEWER
adds a newer build with those packages, pushed 30 days ago; >> instead of >
makes it one day old. NAME=PACKAGES<OLDER leaves the pin without a tag, beside
one older tagged build. REGISTRY becomes a tree that IMAGE_REGISTRY_URL=file://REGISTRY
serves, and CONTENTS holds what the stand-in Trivy finds in each digest.
"""

import datetime
import hashlib
import json
import pathlib
import sys

project, registry, contents = (pathlib.Path(argument) for argument in sys.argv[1:4])
now = datetime.datetime.now(datetime.UTC)
contents.mkdir(parents=True, exist_ok=True)


def publish(repository, tag, packages, age):
    """Write one build and return (tag, digest, age)."""
    base = registry / "v2" / repository
    (base / "manifests").mkdir(parents=True, exist_ok=True)
    (base / "blobs").mkdir(exist_ok=True)
    config = json.dumps({"created": stamp(age), "packages": packages}).encode()
    config_digest = "sha256:" + hashlib.sha256(config).hexdigest()
    (base / "blobs" / config_digest).write_bytes(config)
    manifest = json.dumps({"config": {"digest": config_digest}}).encode()
    digest = "sha256:" + hashlib.sha256(manifest).hexdigest()
    (base / "manifests" / digest).write_bytes(manifest)
    (contents / digest.removeprefix("sha256:")).write_text("\n".join(packages) + "\n", encoding="utf-8")
    return tag, digest, age


def stamp(age):
    # Whole days: the same build has the same digest on every call.
    return (now - datetime.timedelta(days=age)).strftime("%Y-%m-%dT00:00:00.123456789Z")


def split(text):
    return [] if text in ("", "none") else text.split(",")


kits, base_image = [], ""
for argument in sys.argv[4:]:
    name, _, builds = argument.partition("=")
    untagged = "<" in builds
    pinned, marker, other = builds.partition("<" if untagged else ">")
    repository = name if "/" in name else f"library/{name}"
    tag = "1.0.0" if "/" in name else "stable"
    published = [publish(repository, tag, split(pinned), 90)]
    digest = published[0][1]
    if untagged:
        # No tag names the pin any more, and the only tagged build is older.
        published = [publish(repository, "0.9.0", split(other), 120)]
    elif marker:
        young = other.startswith(">")
        newer = publish(repository, "2.0.0" if "/" in name else tag, split(other.lstrip(">")), 1 if young else 30)
        published = [newer] if newer[0] == tag else [*published, newer]
    listing = registry / "hub" / repository / "tags"
    listing.parent.mkdir(parents=True, exist_ok=True)
    listing.write_text(json.dumps({"next": None, "results": [
        {"name": entry[0], "digest": entry[1], "tag_last_pushed": stamp(entry[2])}
        for entry in [*published, ("latest", published[-1][1], 0)]
    ]}), encoding="utf-8")
    if "/" in name:
        kits.append(f"--kit docker.io/{name}@{digest}")
    else:
        base_image = f"FROM {name}:{tag}@{digest} AS build\n"

(project / "Makefile").write_text("# A comment with docker.io/sbx/ignored@sha256:" + "0" * 64 + "\nKITS := " + " ".join(kits) + "\n", encoding="utf-8")
(project / "kits/project/project.dockerfile").write_text(base_image or "FROM scratch\n", encoding="utf-8")
