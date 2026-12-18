"""A stand-in for OSV-Scanner in tests/toolchain-*.bats.

Extraction (--offline DIR): each line of each file in DIR names one package as
ecosystem/name@version. Scanning: every package whose version is 6.6.6 has one
advisory, named after the package, and so has every commit that starts with
666.

OSV_STATUS and OSV_OUTPUT replace the scan's exit status and output.
"""

import json
import os
import pathlib
import sys

arguments = sys.argv[1:]
with open(os.environ["OSV_LOG"], "a", encoding="utf-8") as log:
    log.write(" ".join(arguments) + "\n")
if os.environ.get("OSV_STDERR"):
    print(os.environ["OSV_STDERR"], file=sys.stderr)


def package(ecosystem, name, version):
    return {"package": {"name": name, "version": version, "ecosystem": ecosystem}}


if "--offline" in arguments:
    lines = [
        line
        for path in sorted(pathlib.Path(arguments[-1]).iterdir())
        for line in path.read_text(encoding="utf-8").splitlines()
        if line and not line.startswith("#")
    ]
    if not lines:
        sys.exit(128)
    packages = []
    for line in lines:
        ecosystem, _, rest = line.partition("/")
        packages.append(package(ecosystem, *rest.rsplit("@", 1)))
    print(json.dumps({"results": [{"source": {"path": arguments[-1]}, "packages": packages}]}))
    sys.exit(0)

if os.environ.get("OSV_OUTPUT"):
    sys.stdout.write(pathlib.Path(os.environ["OSV_OUTPUT"]).read_text(encoding="utf-8"))
    sys.exit(int(os.environ.get("OSV_STATUS", "0")))

results = []
vulnerable = False
for position, argument in enumerate(arguments):
    if argument != "--lockfile":
        continue
    path = pathlib.Path(arguments[position + 1].removeprefix("osv-scanner:"))
    if path.suffix == ".json":
        items = json.loads(path.read_text(encoding="utf-8"))["results"][0]["packages"]
    else:
        # The uv.lock of the fixture: one registry package named inner.
        version = path.read_text(encoding="utf-8").split('name = "inner"\nversion = "')[1].split('"')[0]
        items = [package("PyPI", "inner", version)]
    for item in items:
        # A package given by commit, as the real scanner prints it.
        if "commit" in item["package"]:
            item["package"].update(version="", ecosystem="GIT")
        if item["package"]["version"] == "6.6.6" or item["package"].get("commit", "").startswith("666"):
            vulnerable = True
            advisory = "CVE-" + item["package"]["name"].rsplit("/", 1)[-1]
            item["groups"] = [{"ids": [advisory], "aliases": [advisory]}]
            item["vulnerabilities"] = [{"id": advisory}]
    results.append({"source": {"path": str(path)}, "packages": items})
print(json.dumps({"results": results}))
sys.exit(int(os.environ.get("OSV_STATUS", "1" if vulnerable else "0")))
