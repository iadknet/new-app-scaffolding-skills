"""Audit the dependencies of the development tools.

toolchain_audit.py TOOLS SOURCE KIT [TOOL_PROJECT ...]

TOOLS is the installed tool directory. SOURCE is the tree to audit: the
checkout, or a snapshot of the Git index. KIT and each TOOL_PROJECT are paths
inside SOURCE.

The audit passes only when every scan completed and every finding has a valid
exception. Anything it cannot read or explain is a failure.
"""

import datetime
import json
import os
import pathlib
import re
import subprocess
import sys
import tempfile
import tomllib

POLICY = "toolchain-exceptions.toml"
PYPI = "https://pypi.org/simple"
COOLDOWN = "P7D"
MAX_EXCEPTION_DAYS = 30
EXCEPTION_TEXT = ("id", "target", "package", "version", "reason", "owner")
SCAN_TIMEOUT = 300


class AuditError(Exception):
    """A reason the audit cannot pass."""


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


def run(command, environment=None):
    try:
        return subprocess.run(
            command,
            env=environment,
            capture_output=True,
            text=True,
            timeout=SCAN_TIMEOUT,
            check=False,
        )
    except (OSError, subprocess.TimeoutExpired) as error:
        raise AuditError(f"cannot run {command[0]}: {error}") from error


def scan(lockfile, expected):
    """Scan one lockfile with OSV-Scanner and return its findings.

    OSV-Scanner exits 0 without findings and 1 with them. Other statuses mean
    the scan did not complete, even when it printed a well-formed empty result.
    """
    with tempfile.TemporaryDirectory() as scratch:
        # An empty configuration: an osv-scanner.toml beside the lock must not
        # filter findings before the toolchain policy sees them.
        config = pathlib.Path(scratch, "osv-scanner.toml")
        config.touch()
        result = run(
            ["osv-scanner", "scan", "source", "--format", "json", "--all-packages"]
            + ["--config", str(config), "--lockfile", str(lockfile)]
        )
    if result.returncode not in (0, 1):
        raise AuditError(
            f"OSV-Scanner did not complete (status {result.returncode})\n"
            + result.stderr.strip()
        )
    try:
        scanned = [
            package for source in json.loads(result.stdout)["results"] for package in source["packages"]
        ]
        seen = {(item["package"]["name"], item["package"]["version"]) for item in scanned}
        findings = [finding for item in scanned for finding in package_findings(item)]
    except (ValueError, KeyError, TypeError, AttributeError) as error:
        raise AuditError(f"OSV-Scanner printed output this audit cannot read: {error!r}") from error
    if seen != expected:
        raise AuditError(
            f"OSV-Scanner reported {len(seen)} packages and {len(expected)} were expected"
        )
    if bool(findings) != (result.returncode == 1):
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


def apply_exceptions(target, findings, exceptions, used):
    """Report each finding and return how many have no exception."""
    blocked = 0
    for finding in findings:
        label = f"{target}: {finding['name']} {finding['version']}: {', '.join(finding['ids'])}"
        for number, entry in enumerate(exceptions):
            if (
                entry["id"] in finding["ids"]
                and entry["target"] == target
                and entry["package"] == finding["name"]
                and entry["version"] == finding["version"]
            ):
                used.add(number)
                print(f"  excepted until {entry['expires']} ({entry['owner']}) {label}")
                print(f"    {entry['reason']}")
                break
        else:
            blocked += 1
            print(f"  VULNERABLE {label}")
    return blocked


def main(arguments):
    tools, source, kit = (pathlib.Path(argument) for argument in arguments[:3])
    projects = [kit / "skill-scanner", *map(pathlib.Path, arguments[3:])]
    today = datetime.datetime.now(datetime.UTC).date()
    exceptions = load_exceptions(source / kit / POLICY, today)
    used = set()
    failures = 0
    for project in projects:
        target = project.name
        try:
            expected = locked_packages(source / project)
            check_lock_is_current(tools, source / project)
            findings = scan(source / project / "uv.lock", expected)
        except AuditError as error:
            failures += 1
            print(f"toolchain-audit: {project}: {error}", file=sys.stderr)
            continue
        print(f"toolchain-audit: {project}: scanned {len(expected)} packages")
        failures += apply_exceptions(target, findings, exceptions, used)
    for number, entry in enumerate(exceptions):
        if number not in used:
            print(f"toolchain-audit: exception {entry['id']} for {entry['target']} matches nothing; remove it")
    if failures:
        raise AuditError(f"{failures} problem(s) block this change")
    print("Toolchain audit passed.")


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except AuditError as failure:
        sys.exit(f"toolchain-audit: {failure}")
