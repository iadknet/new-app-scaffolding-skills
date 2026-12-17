#!/usr/bin/env bats

# The audit's decisions, with canned OSV-Scanner answers and no network.

load test_helper.bash

setup() {
  bats_require_minimum_version 1.14.0
  ROOT=$(repo_root)
  PROJECT="$BATS_TEST_TMPDIR/project"
  KIT="$PROJECT/kits/project"
  mkdir -p "$PROJECT/.tools/python" "$PROJECT/bin" "$KIT/skill-scanner"
  cp -R "$ROOT/template/scripts" "$PROJECT/scripts"
  cp "$ROOT/template/kits/project/toolchain-exceptions.toml" "$KIT/"
  # The real interpreter; uv and the scanner are stand-ins.
  ln -s "$ROOT/.tools/python/skill-scanner" "$PROJECT/.tools/python/skill-scanner"
  printf '#!/bin/sh\nexit "${UV_STATUS:-0}"\n' >"$PROJECT/bin/uv"
  cat >"$PROJECT/bin/osv-scanner" <<'SCANNER'
#!/bin/sh
for lock do :; done
printf '%s\n' "$*" >>"$OSV_LOG"
[ -z "${OSV_STDERR:-}" ] || printf '%s\n' "$OSV_STDERR" >&2
if [ -n "${OSV_OUTPUT:-}" ]; then
  cat "$OSV_OUTPUT"
  exit "${OSV_STATUS:-0}"
fi
# By default a lock holding the version 6.6.6 is vulnerable.
if grep -q '6\.6\.6' "$lock"; then cat "$OSV_VULNERABLE"; exit 1; fi
cat "$OSV_CLEAN"
SCANNER
  chmod +x "$PROJECT/bin/uv" "$PROJECT/bin/osv-scanner"
  export PATH="$PROJECT/bin:$PATH" OSV_LOG="$BATS_TEST_TMPDIR/osv.log"
  export OSV_CLEAN="$BATS_TEST_TMPDIR/clean.json" OSV_VULNERABLE="$BATS_TEST_TMPDIR/vulnerable.json"
  printf '{"results":[{"packages":[{"package":{"name":"inner","version":"1.0.0","ecosystem":"PyPI"}}]}]}' >"$OSV_CLEAN"
  printf '{"results":[{"packages":[{"package":{"name":"inner","version":"6.6.6","ecosystem":"PyPI"},"groups":[{"ids":["PYSEC-1"],"aliases":["CVE-1","PYSEC-1"]}],"vulnerabilities":[{"id":"PYSEC-1"}]}]}]}' >"$OSV_VULNERABLE"
  write_project 1.0.0
  cd "$PROJECT"
  unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_PREFIX
}

# write_project INNER_VERSION: a manifest and a lock with one transitive package.
write_project() {
  printf '[project]\nname = "x"\n[tool.uv]\nexclude-newer = "7 days"\nno-build = true\n' >"$KIT/skill-scanner/pyproject.toml"
  cat >"$KIT/skill-scanner/uv.lock" <<LOCK
version = 1
[options]
exclude-newer-span = "P7D"
[[package]]
name = "x"
version = "0"
source = { virtual = "." }
[[package]]
name = "inner"
version = "$1"
source = { registry = "https://pypi.org/simple" }
wheels = [{ url = "https://example.invalid/inner.whl", hash = "sha256:$(printf '%064d' 0)" }]
LOCK
}

# days N: the UTC date N days from now.
days() {
  "$ROOT/.tools/python/skill-scanner/bin/python" -c \
    'import datetime, sys; print(datetime.datetime.now(datetime.UTC).date() + datetime.timedelta(int(sys.argv[1])))' "$1"
}

# write_exception EXPIRES [VERSION [ID [TARGET]]]
write_exception() {
  cat >"$KIT/toolchain-exceptions.toml" <<POLICY
[[exceptions]]
id = "${3:-CVE-1}"
target = "${4:-skill-scanner}"
package = "inner"
version = "${2:-6.6.6}"
reason = "Not reachable"
owner = "Test Owner"
expires = $1
POLICY
}

@test "a complete scan without findings passes" {
  run scripts/toolchain-audit
  assert_success
  [[ "$output" = *"scanned 1 packages"*"Toolchain audit passed."* ]]
  # A configuration beside the lock cannot filter the scan.
  grep -Fq -- '--config ' "$OSV_LOG"
}

@test "a vulnerable transitive dependency blocks" {
  write_project 6.6.6
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"VULNERABLE skill-scanner: inner 6.6.6: PYSEC-1, CVE-1"* ]]
}

@test "an exception allows and reports one finding until it expires" {
  write_project 6.6.6
  write_exception "$(days 30)"
  run scripts/toolchain-audit
  assert_success
  [[ "$output" = *"excepted until"*"Test Owner"*"Not reachable"* ]]

  write_exception "$(days 0)"
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"CVE-1 expired"* ]]
  write_exception "$(days 31)"
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"more than 30 days away"* ]]
}

@test "an exception covers only its own advisory, version and tool" {
  write_project 6.6.6
  for other in "6.6.5" "6.6.6 CVE-2" "6.6.6 CVE-1 copier"; do
    # shellcheck disable=SC2086
    write_exception "$(days 5)" $other
    run scripts/toolchain-audit
    assert_failure
    [[ "$output" = *"VULNERABLE"*"matches nothing; remove it"* ]]
  done
}

@test "a malformed or missing policy blocks" {
  write_exception "$(days 5)"
  for field in id target package version reason owner expires; do
    write_exception "$(days 5)"
    sed -i.bak "/^$field = /d" "$KIT/toolchain-exceptions.toml"
    run scripts/toolchain-audit
    assert_failure
    [[ "$output" = *"must have exactly these fields"* ]]
  done
  write_exception '"2099-01-01"'
  run scripts/toolchain-audit
  assert_failure
  printf 'not toml' >"$KIT/toolchain-exceptions.toml"
  run scripts/toolchain-audit
  assert_failure
  rm "$KIT/toolchain-exceptions.toml"
  run scripts/toolchain-audit
  assert_failure
}

@test "a scan that did not complete blocks" {
  # OSV-Scanner prints a well-formed empty result when the network fails.
  printf '{"results":[]}' >"$BATS_TEST_TMPDIR/empty.json"
  export OSV_OUTPUT="$BATS_TEST_TMPDIR/empty.json"
  OSV_STATUS=127 OSV_STDERR='connection refused' run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"did not complete (status 127)"*"connection refused"* ]]
  OSV_STATUS=128 run scripts/toolchain-audit
  assert_failure
  # Success without the expected packages is not a clean scan either.
  OSV_STATUS=0 run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"reported 0 packages and 1 were expected"* ]]
  # A failing status without a finding is not a pass.
  OSV_OUTPUT="$OSV_CLEAN" OSV_STATUS=1 run scripts/toolchain-audit
  assert_failure
  printf 'garbage' >"$OSV_OUTPUT"
  OSV_STATUS=0 run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"cannot read"* ]]
}

@test "a missing scanner, interpreter or lock blocks" {
  rm bin/osv-scanner
  PATH="$PROJECT/bin:/usr/bin:/bin" run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"cannot run osv-scanner"* ]]
  rm "$KIT/skill-scanner/uv.lock"
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"cannot read uv.lock"* ]]
  rm .tools/python/skill-scanner
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"run make setup"* ]]
}

@test "a stale or weakened lock blocks" {
  UV_STATUS=1 run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"does not match pyproject.toml"* ]]
  for edit in 's/P7D/P1D/' 's|pypi.org|mirror.invalid|' 's/sha256:/md5:/'; do
    write_project 1.0.0
    sed -i.bak "$edit" "$KIT/skill-scanner/uv.lock"
    run scripts/toolchain-audit
    assert_failure
  done
  write_project 1.0.0
  sed -i.bak '/no-build/d' "$KIT/skill-scanner/pyproject.toml"
  run scripts/toolchain-audit
  assert_failure
}

@test "--staged audits the index, not the working tree" {
  git init -q -b main
  write_project 6.6.6
  git add kits
  write_project 1.0.0
  run scripts/toolchain-audit --staged
  assert_failure
  [[ "$output" = *"VULNERABLE"* ]]
  run scripts/toolchain-audit
  assert_success
  git add kits
  write_project 6.6.6
  run scripts/toolchain-audit --staged
  assert_success
}
