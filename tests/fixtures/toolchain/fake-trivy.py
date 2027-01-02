"""A stand-in for Trivy in tests/image-inventory.bats.

image ... REPOSITORY@DIGEST: the file TRIVY_IMAGES/<digest> names one package
per line as name@version. The SBOM has a random serial number and reference,
as Trivy's does. sbom FILE: every package whose version is 6.6.6 has one
advisory, named after the package.

TRIVY_DB_STATUS replaces the status of the database update. TRIVY_STATUS and
TRIVY_OUTPUT replace a scan's status and output.
"""

import datetime
import json
import os
import pathlib
import sys
import uuid

arguments = sys.argv[1:]
with open(os.environ["TRIVY_LOG"], "a", encoding="utf-8") as log:
    log.write(" ".join(arguments) + "\n")

if "--download-db-only" in arguments:
    sys.exit(int(os.environ.get("TRIVY_DB_STATUS", "0")))

if arguments[0] == "image":
    reference = next(argument for argument in arguments if "@sha256:" in argument)
    architecture = arguments[arguments.index("--platform") + 1].removeprefix("linux/")
    source = pathlib.Path(os.environ["TRIVY_IMAGES"], reference.rpartition("sha256:")[2])
    if not source.exists():
        sys.exit(f"cannot pull {reference}")
    system = str(uuid.uuid4())
    components = [{"bom-ref": system, "type": "operating-system", "name": "debian", "version": "13"}]
    for line in source.read_text(encoding="utf-8").split():
        name, _, version = line.partition("@")
        purl = f"pkg:deb/debian/{name}@{version}?arch={architecture}"
        components.append({
            "bom-ref": purl, "type": "library", "name": name, "version": version, "purl": purl,
            "licenses": [{"license": {"id": "MIT"}}],
            "properties": [{"name": "aquasecurity:trivy:LayerDigest", "value": str(uuid.uuid4())}],
        })
    print(json.dumps({
        "bomFormat": "CycloneDX", "specVersion": "1.7", "serialNumber": f"urn:uuid:{uuid.uuid4()}",
        "metadata": {"timestamp": datetime.datetime.now(datetime.UTC).isoformat()},
        "components": components,
    }))
    sys.exit(0)

if os.environ.get("TRIVY_OUTPUT"):
    sys.stdout.write(pathlib.Path(os.environ["TRIVY_OUTPUT"]).read_text(encoding="utf-8"))
    sys.exit(int(os.environ.get("TRIVY_STATUS", "0")))

document = json.loads(pathlib.Path(next(a for a in arguments if a.endswith(".json"))).read_text(encoding="utf-8"))
packages = [component for component in document["components"] if component["type"] == "library"]
print(json.dumps({"Results": [{
    "Packages": [{"Name": component["name"]} for component in packages],
    "Vulnerabilities": [
        {"PkgName": component["name"], "InstalledVersion": component["version"], "VulnerabilityID": f"CVE-{component['name']}"}
        for component in packages if component["version"] == "6.6.6"
    ],
}]}))
sys.exit(int(os.environ.get("TRIVY_STATUS", "0")))
