"""Write the pins of a fixture kit: pins.py KIT TOOLS DOWNLOADS [NAME@VERSION=PACKAGES ...]

Each tool gets a release artifact per platform, in the tree that
TOOLCHAIN_DOWNLOAD_URL=file://DOWNLOADS serves, and is marked as installed in
TOOLS. Artifacts of earlier calls stay downloadable. PACKAGES is a comma-separated list of
ecosystem/name@version that its executable "contains"; "archive" makes the
tool a source archive instead. A NAME that ends in ? is pinned inside a
template condition.
"""

import hashlib
import io
import json
import pathlib
import sys
import tarfile

kit, tools, downloads = (pathlib.Path(argument) for argument in sys.argv[1:4])
pins, checksums = ["packages:"], []
for specification in sys.argv[4:]:
    pin, _, packages = specification.partition("=")
    name, version = pin.split("@")
    conditional = name.endswith("?")
    name = name.rstrip("?")
    if conditional:
        pins.append("{%- if stack == 'go' %}")
    pins.append(f"  - name: acme/{name}@{version}")
    if conditional:
        pins.append("{%- endif %}")
    if packages == "archive":
        identifier = f"github_archive/github.com/acme/{name}/{version}"
        checksums.append({"id": identifier, "checksum": "0" * 64, "algorithm": "sha256"})
        continue
    for platform in ("darwin_amd64", "darwin_arm64", "linux_amd64", "linux_arm64"):
        content = "\n".join(filter(None, packages.split(","))).encode() + f"\n# {platform}\n".encode() * bool(packages)
        buffer = io.BytesIO()
        with tarfile.open(fileobj=buffer, mode="w") as archive:
            member = tarfile.TarInfo(name)
            member.size, member.mode = len(content), 0o755
            archive.addfile(member, io.BytesIO(content))
        digest = hashlib.sha256(buffer.getvalue()).hexdigest()
        served = downloads / f"github.com/acme/{name}/releases/download/{version}/{name}_{platform}.tar"
        served.parent.mkdir(parents=True, exist_ok=True)
        served.write_bytes(buffer.getvalue())
        identifier = f"github_release/github.com/acme/{name}/{version}/{name}_{platform}.tar"
        checksums.append({"id": identifier, "checksum": digest.upper(), "algorithm": "sha256"})
        (tools / "aqua" / "pkgs" / identifier).mkdir(parents=True, exist_ok=True)
checksums.append({"id": "registries/github_content/github.com/aquaproj/aqua-registry/v1/registry.yaml", "checksum": "0" * 64, "algorithm": "sha256"})
suffix = ".jinja" if "{%" in "".join(pins) else ""
for stale in kit.glob("aqua*"):
    stale.unlink()
(kit / f"aqua.yaml{suffix}").write_text("\n".join(pins) + "\n", encoding="utf-8")
(kit / "aqua-checksums.json").write_text(json.dumps({"checksums": checksums}, indent=2) + "\n", encoding="utf-8")
