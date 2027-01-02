#!/usr/bin/env bats

load test_helper.bash

setup() {
bats_require_minimum_version 1.14.0
root=$(repo_root)
tmp="$BATS_TEST_TMPDIR"
project=$tmp/project
mkdir -p "$project/scripts" "$project/.tools/aqua/bin"
cp "$root/template/scripts/dependency-audit" \
  "$project/scripts/dependency-audit"
chmod +x "$project/scripts/dependency-audit"
}

@test "dependency audit succeeds when no dependency roots exist" {
(cd "$project" && scripts/dependency-audit >/dev/null)
}

@test "a tool lock alone starts no application scan" {
mkdir -p "$project/kits/project/skill-scanner"
touch "$project/kits/project/skill-scanner/uv.lock"
cd "$project"
run scripts/dependency-audit
assert_success
[[ "$output" = *"no supported dependency lockfiles found"* ]]
# An application lock of the same name elsewhere still needs the scan.
mkdir -p app/skill-scanner
touch app/skill-scanner/uv.lock
AQUA_ROOT_DIR="$project/.tools/aqua" run scripts/dependency-audit
assert_failure
[[ "$output" = *"OSV-Scanner is missing"* ]]
}

@test "dependency audit requires a scanner for a detected lockfile" {
touch "$project/package-lock.json"
if (cd "$project" && AQUA_ROOT_DIR="$project/.tools/aqua" PATH="$project/.tools/aqua/bin:$PATH" scripts/dependency-audit >/dev/null 2>&1); then
  printf 'dependency-audit: required scanner absence was accepted\n' >&2
  exit 1
fi
}

@test "dependency audit invokes OSV scanner for a detected lockfile" {
touch "$project/package-lock.json"
cat >"$project/.tools/aqua/bin/osv-scanner" <<'EOF'
#!/bin/sh
set -eu
printf '%s\n' "$*" >>"$OSV_SCANNER_LOG"
EOF
chmod +x "$project/.tools/aqua/bin/osv-scanner"
log=$tmp/invocations
(cd "$project" && AQUA_ROOT_DIR="$project/.tools/aqua" PATH="$project/.tools/aqua/bin:$PATH" OSV_SCANNER_LOG=$log scripts/dependency-audit)
grep -Fx 'scan source --recursive --experimental-exclude kits/project/skill-scanner .' "$log" >/dev/null || {
  printf 'dependency-audit: scanner did not receive the expected source scan command\n' >&2
  exit 1
}
}

@test "OSV exceptions require an ID, a reason and an expiry date" {
cat >"$project/osv-scanner.toml" <<'EOF'
[[IgnoredVulns]]
id = "CVE-2026-0001"
reason = "Not reachable in this application"
ignoreUntil = 2026-09-01
EOF
(cd "$project" && scripts/dependency-audit >/dev/null)
sed -i.bak '/ignoreUntil/d' "$project/osv-scanner.toml"
rm "$project/osv-scanner.toml.bak"
run sh -c 'cd "$1" && scripts/dependency-audit' sh "$project"
[ "$status" -ne 0 ]
[[ "$output" = *"exceptions require id, reason, and ignoreUntil"* ]]
printf '[[PackageOverrides]]\nname = "x"\n' >"$project/osv-scanner.toml"
run sh -c 'cd "$1" && scripts/dependency-audit' sh "$project"
[ "$status" -ne 0 ]
}
