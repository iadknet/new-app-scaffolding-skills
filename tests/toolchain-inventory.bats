#!/usr/bin/env bats

# The inventories of the pinned executables, which the audit builds on first
# use, and its decisions on them. Release artifacts, the release list and
# OSV-Scanner are stand-ins, except in the two contract tests at the end.

load test_helper.bash
load toolchain_helper.bash

setup() {
  bats_require_minimum_version 1.14.0
  setup_toolchain_project
  # A local stand-in for the GitHub API's release lists.
  API="$BATS_TEST_TMPDIR/api"
  mkdir -p "$API"
  port=$("$PYTHON" -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
  "$PYTHON" -m http.server "$port" --bind 127.0.0.1 --directory "$API" >/dev/null 2>&1 3>&- &
  API_PID=$!
  export GITHUB_API_URL="http://127.0.0.1:$port"
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    if curl -fs "$GITHUB_API_URL/" >/dev/null; then break; fi
    sleep 0.2
  done
}

teardown() {
  kill "$API_PID"
  wait "$API_PID" 2>/dev/null || :
}

# pin NAME@VERSION=PACKAGES ...: pin the tools; upstream has no other release.
pin() {
  write_pins "$@"
  for specification; do
    name=${specification%%@*}
    version=${specification#*@}
    releases "${name%\?}" "${version%%=*}"
  done
}

# releases NAME VERSION[:PUBLISHED] ...: what upstream lists for a tool.
releases() {
  mkdir -p "$API/repos/acme/$1"
  listing="$API/repos/acme/$1/releases"
  shift
  separator='['
  : >"$listing"
  for release; do
    case $release in
      *:*) published=${release#*:} ;;
      *) published=2026-01-01T00:00:00Z ;;
    esac
    printf '%s{"tag_name": "%s", "draft": false, "prerelease": false, "published_at": "%s"}' \
      "$separator" "${release%%:*}" "$published" >>"$listing"
    separator=,
  done
  printf ']' >>"$listing"
}

# edit FILE SED_EXPRESSION
edit() {
  sed "$2" "$1" >"$BATS_TEST_TMPDIR/edited"
  mv "$BATS_TEST_TMPDIR/edited" "$1"
}

# with_upgrade NAME PINNED_PACKAGES UPGRADE_PACKAGES
# Pin NAME at v1.0.0; upstream also has v2.0.0, old enough to count.
with_upgrade() {
  write_pins "$1@v2.0.0=$3"
  write_pins "$1@v1.0.0=$2"
  releases "$1" v1.0.0 v2.0.0
}

@test "inventories are built from the release artifacts on first use, and reused" {
  pin 'gotool@v1.0.0=Go/stdlib@1.0.0,Go/example.com/lib@1.2.3' 'rusttool@v1.0.0=crates.io/serde@1.0.0'
  run scripts/toolchain-audit
  assert_success
  [[ "$output" = *"gotool v1.0.0: read 2 packages from its release artifact"* ]]
  [[ "$output" = *"gotool v1.0.0: scanned 2 packages"*"rusttool v1.0.0: scanned 1 packages"*"Toolchain audit passed."* ]]
  # One inventory per tool, for this computer's platform, and nothing in the kit.
  [ "$(find "$CACHE/toolchain" -name '*-*.json' | wc -l | tr -d ' ')" -eq 2 ]
  grep -rFq '"Go/example.com/lib@1.2.3"' "$CACHE/toolchain/gotool/v1.0.0"
  [ ! -e "$KIT/toolchain" ]

  # The second run needs neither the artifacts nor the release lists.
  mv "$BATS_TEST_TMPDIR/downloads" "$BATS_TEST_TMPDIR/gone"
  mv "$API/repos" "$BATS_TEST_TMPDIR/gone-too"
  run scripts/toolchain-audit
  assert_success
  [[ "$output" != *"from its release artifact"* ]]
  [[ "$output" = *"gotool v1.0.0: scanned 2 packages"* ]]
}

@test "a finding that no eligible release fixes is reported and does not block" {
  pin 'gotool@v1.0.0=Go/bad@6.6.6,Go/fine@1.0.0' 'rusttool@v1.0.0=crates.io/worse@6.6.6'
  # A release that fixes it, published today: the cooldown keeps it out.
  write_pins 'gotool@v3.0.0=Go/bad@7.0.0'
  pin 'gotool@v1.0.0=Go/bad@6.6.6,Go/fine@1.0.0' 'rusttool@v1.0.0=crates.io/worse@6.6.6'
  releases gotool v1.0.0 "v3.0.0:$(days 0)T00:00:00Z"
  run scripts/toolchain-audit
  assert_success
  [[ "$output" = *"reported: 1 known advisories that no eligible release of gotool fixes"* ]]
  [[ "$output" = *"reported: 1 known advisories that no eligible release of rusttool fixes"* ]]
  [[ "$output" != *"CVE-bad"* ]]
  [ ! -e "$CACHE/toolchain/gotool/v3.0.0" ]
  TOOLCHAIN_AUDIT_VERBOSE=1 run scripts/toolchain-audit
  assert_success
  [[ "$output" = *"bad 6.6.6: CVE-bad"*"worse 6.6.6: CVE-worse"* ]]
}

@test "a finding that the newest eligible release fixes blocks until it is excepted" {
  with_upgrade gotool 'Go/bad@6.6.6,Go/worse@6.6.6' 'Go/bad@7.0.0,Go/worse@6.6.6'
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"FIXED IN gotool v2.0.0: bad 6.6.6: CVE-bad"* ]]
  # The newer release still has the other one, so nobody can fix it yet.
  [[ "$output" != *"FIXED IN gotool v2.0.0: worse"* ]]
  [[ "$output" = *"reported: 1 known advisories"* ]]

  write_exception "$(days 20)" 6.6.6 CVE-bad gotool bad
  run scripts/toolchain-audit
  assert_success
  [[ "$output" = *"excepted until"*"bad 6.6.6: CVE-bad"* ]]
  # An exception for the tool does not cover the Python lock.
  write_project 6.6.6
  write_exception "$(days 20)" 6.6.6 CVE-inner gotool inner
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"VULNERABLE skill-scanner: inner 6.6.6"* ]]
}

@test "a changed pin never reuses the previous version's inventory" {
  pin 'gotool@v1.0.0=Go/fine@1.0.0'
  run scripts/toolchain-audit
  assert_success
  pin 'gotool@v1.1.0=Go/fine@1.0.0,Go/bad@6.6.6'
  run scripts/toolchain-audit
  assert_success
  [[ "$output" = *"gotool v1.1.0: read 2 packages from its release artifact"* ]]
  [[ "$output" = *"gotool v1.1.0: scanned 2 packages"*"reported: 1 known advisories"* ]]
}

@test "an artifact with another checksum blocks, and a cached inventory of another artifact is rebuilt" {
  pin 'gotool@v1.0.0=Go/fine@1.0.0,Go/other@1.0.0'
  run scripts/toolchain-audit
  assert_success
  inventory=$(find "$CACHE/toolchain/gotool/v1.0.0" -name '*.json')

  # Someone edits the cache: it no longer answers for the pinned artifact.
  edit "$inventory" 's/"version": "v1.0.0"/"version": "v0.9.0"/'
  run scripts/toolchain-audit
  assert_success
  [[ "$output" = *"gotool v1.0.0: read 2 packages from its release artifact"* ]]
  grep -Fq '"version": "v1.0.0"' "$inventory"

  # The committed checksums change: the artifact upstream is not that file.
  "$PYTHON" -c 'import json, sys
d = json.load(open(sys.argv[1]))
for entry in d["checksums"][:4]: entry["checksum"] = "A" * 64
json.dump(d, open(sys.argv[1], "w"))' "$KIT/aqua-checksums.json"
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"gotool: github_release/github.com/acme/gotool/v1.0.0/"*" does not match its SHA-256 checksum"* ]]
}

@test "an artifact that cannot be downloaded blocks" {
  pin 'gotool@v1.0.0=Go/fine@1.0.0'
  mv "$BATS_TEST_TMPDIR/downloads" "$BATS_TEST_TMPDIR/gone"
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"gotool: cannot download github_release/github.com/acme/gotool"* ]]
}

@test "an empty extraction is never a clean scan: it needs a reviewed entry" {
  pin 'hask@v1.0.0=' 'gotool@v1.0.0=Go/fine@1.0.0' 'scripts@v1.0.0=archive'
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"nothing could be extracted from hask"* ]]
  [[ "$output" = *"scripts is a source archive without an inventory"* ]]

  entry() { printf '[[unsupported]]\ntool = "%s"\nreason = "No dependency list"\nalternative = "Checksum only"\nreviewed = %s\n' "$1" "$2"; }
  { entry hask 2026-01-01; entry scripts 2026-01-01; } >"$KIT/toolchain-coverage.toml"
  run scripts/toolchain-audit
  assert_success
  [[ "$output" = *"hask is not scanned: No dependency list"*"instead: Checksum only (reviewed 2026-01-01)"* ]]
  [[ "$output" = *"scripts is not scanned"* ]]

  # A listed tool that does have an inventory is a stale review.
  entry gotool 2026-01-01 >>"$KIT/toolchain-coverage.toml"
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"gotool has an inventory; remove it"* ]]

  entry hask "$(days 2)" >"$KIT/toolchain-coverage.toml"
  run scripts/toolchain-audit
  assert_failure
  entry hask 2026-01-01 | sed '/alternative/d' >"$KIT/toolchain-coverage.toml"
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"must have exactly these fields"* ]]
}

@test "a pinned tool that this computer has not installed blocks" {
  pin 'gotool@v1.0.0=Go/fine@1.0.0'
  mv "$PROJECT/.tools/aqua/pkgs/github_release/github.com/acme/gotool" "$BATS_TEST_TMPDIR/uninstalled"
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"gotool v1.0.0 is not installed; run make setup"* ]]
}

@test "the template's stack tools are scanned and need no installation" {
  pin 'gotool?@v1.0.0=Go/bad@6.6.6' 'common@v1.0.0=Go/fine@1.0.0'
  [ -f "$KIT/aqua.yaml.jinja" ]
  mv "$PROJECT/.tools/aqua/pkgs/github_release/github.com/acme/gotool" "$BATS_TEST_TMPDIR/uninstalled"
  run scripts/toolchain-audit
  assert_success
  [[ "$output" = *"gotool v1.0.0: scanned 1 packages"*"reported: 1 known advisories"* ]]
}

@test "--staged audits the staged pins, not the working tree" {
  git init -q -b main
  pin 'gotool@v1.0.0=Go/fine@1.0.0'
  git add kits Makefile
  write_pins 'gotool@v2.0.0=Go/bad@7.0.0'
  write_pins 'gotool@v1.1.0=Go/bad@6.6.6'
  releases gotool v1.0.0 v1.1.0 v2.0.0
  run scripts/toolchain-audit --staged
  assert_success
  [[ "$output" = *"gotool v1.0.0: scanned 1 packages"* ]]
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"FIXED IN gotool v2.0.0"* ]]
  git add kits
  run scripts/toolchain-audit --staged
  assert_failure
  [ ! -e "$KIT/toolchain" ]
}

@test "a tool scan that did not complete blocks" {
  pin 'gotool@v1.0.0=Go/fine@1.0.0'
  mv "$PROJECT/bin/osv-scanner" "$BATS_TEST_TMPDIR/osv-scanner"
  PATH="$PROJECT/bin:/usr/bin:/bin" run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"cannot run osv-scanner"* ]]
}

@test "the release list is asked once a day, and an outage is tolerated for a week" {
  pin 'gotool@v1.0.0=Go/bad@6.6.6'
  run scripts/toolchain-audit
  assert_success
  # A fixing release turns up. Today's answer still counts.
  with_upgrade gotool 'Go/bad@6.6.6' 'Go/bad@7.0.0'
  run scripts/toolchain-audit
  assert_success
  age_answers 2
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"FIXED IN gotool v2.0.0: bad 6.6.6: CVE-bad"* ]]

  # Upstream is unreachable: yesterday's answer is used, and said to be.
  mv "$API/repos" "$BATS_TEST_TMPDIR/gone"
  age_answers 2
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"cannot read the GitHub API"*"gotool's releases: using the answer of"* ]]
  [[ "$output" = *"FIXED IN gotool v2.0.0"* ]]
  age_answers 8
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"gotool: cannot read the GitHub API"* ]]
  [[ "$output" != *"using the answer of"* ]]

  # A new pin has no answer to fall back on.
  pin 'gotool@v1.1.0=Go/fine@1.0.0'
  mv "$API/repos" "$BATS_TEST_TMPDIR/gone-again"
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"gotool: cannot read the GitHub API"* ]]
}

# The contract with the pinned OSV-Scanner, whose binary plugins and custom
# lockfile format are experimental. Keep these when upgrading it.
real_tools() {
  cd "$ROOT"
  PATH=${PATH#"$PROJECT/bin:"}
  export AQUA_ROOT_DIR="$ROOT/.tools/aqua"
}

@test "the pinned OSV-Scanner extracts Go and Rust dependencies from executables" {
  real_tools
  run "$PYTHON" -I -B -c '
import pathlib, sys
sys.path.insert(0, "template/scripts/lib")
import toolchain_inventory as inventory
packages_root = pathlib.Path(sys.argv[1]) / "pkgs"
for tool in inventory.load_pins(pathlib.Path(".")):
    if tool.name not in ("actionlint", "uv"):
        continue
    [identifier] = [value[0] for value in tool.artifacts.values() if (packages_root / value[0]).is_dir()]
    [binary] = [path for path in (packages_root / identifier).rglob(tool.name) if path.is_file()]
    packages = inventory.extract_packages(binary)
    print(tool.name, len(packages), *[package for package in packages if "stdlib@" in package or "/uv@" in package])
' "$AQUA_ROOT_DIR"
  assert_success
  [[ "$output" =~ actionlint\ [0-9]+\ Go/stdlib@1\. ]]
  uv_version=$(sed -n 's|.*astral-sh/uv@||p' aqua.yaml)
  [[ "$output" =~ uv\ [0-9]{3}\ crates\.io/uv@$uv_version ]]
}

@test "the pinned OSV-Scanner finds advisories for inventoried Go and Rust packages" {
  real_tools
  run "$PYTHON" -I -B -c '
import sys
sys.path.insert(0, "template/scripts/lib")
import toolchain_audit as audit
found = audit.scan_inventories({"old": ["Go/stdlib@1.20.0", "crates.io/time@0.1.45", "Go/example.invalid/none@1.0.0"]})["old"]
print(sorted({finding["name"] for finding in found}))
'
  assert_success
  [ "$output" = "['stdlib', 'time']" ]
}
