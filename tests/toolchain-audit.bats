#!/usr/bin/env bats

# The audit's decisions, with canned OSV-Scanner answers and no network.

load test_helper.bash

load toolchain_helper.bash

setup() {
  bats_require_minimum_version 1.14.0
  setup_toolchain_project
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
  [[ "$output" = *"VULNERABLE skill-scanner: inner 6.6.6: CVE-inner"* ]]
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
  [[ "$output" = *"CVE-inner expired"* ]]
  write_exception "$(days 31)"
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"more than 30 days away"* ]]
}

@test "an exception covers only its own advisory, version and tool" {
  write_project 6.6.6
  for other in "6.6.5" "6.6.6 CVE-2" "6.6.6 CVE-inner copier"; do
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
  printf '{"results":[{"source":{"path":"uv.lock"},"packages":[{"package":{"name":"inner","version":"1.0.0","ecosystem":"PyPI"}}]}]}' >"$BATS_TEST_TMPDIR/clean.json"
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
  OSV_OUTPUT="$BATS_TEST_TMPDIR/clean.json" OSV_STATUS=1 run scripts/toolchain-audit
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
  git add kits Makefile
  write_project 1.0.0
  run scripts/toolchain-audit --staged
  assert_failure
  [[ "$output" = *"VULNERABLE"* ]]
  run scripts/toolchain-audit
  assert_success
  git add kits Makefile
  write_project 6.6.6
  run scripts/toolchain-audit --staged
  assert_success
}
