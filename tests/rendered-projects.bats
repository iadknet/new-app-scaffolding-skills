#!/usr/bin/env bats

# Renders each stack and runs the result's own commands:
# make setup, make check, a commit through the hook, and a refused commit.

load test_helper.bash

setup() {
  bats_require_minimum_version 1.14.0
  ROOT=$(repo_root)
  PROJECT="$BATS_TEST_TMPDIR/project"
  # Git exports these to hooks; keep them away from the rendered repository.
  unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_PREFIX
}

# check_stack STACK
check_stack() {
  render_project "$PROJECT" "$1"
  cd "$PROJECT"
  git init -q -b main
  git config user.name 'Template Test'
  git config user.email 'template-test@example.invalid'
  git config commit.gpgsign false

  # Exercise a cold host install once. The other render reuses the tool cache.
  if [ "$1" != none ]; then ln -s "$ROOT/.tools" .tools; fi

  run make setup
  assert_success
  cmp scripts/pre-commit-hook .git/hooks/pre-commit

  run make check
  assert_success

  git add -A
  run git commit -m 'chore: scaffold project'
  assert_success

  mkdir -p .claude/skills
  cp -R "$ROOT/tests/fixtures/malicious-skill" .claude/skills/malicious-fixture
  git add -A
  run git commit -m 'feat: add a skill'
  assert_failure
  # The skill scanner, not another check, is what refused it.
  [[ "$output" = *"[FAIL] malicious-fixture"* ]]
  [ "$(git rev-list --count HEAD)" -eq 1 ]
  git reset -q --hard HEAD

  # So is a pinned tool that cannot be scanned and that nobody reviewed.
  printf '# Nothing is reviewed.\n' >kits/project/toolchain-coverage.toml
  git add kits/project/toolchain-coverage.toml
  run git commit -m 'chore: drop the coverage reviews'
  assert_failure
  [[ "$output" = *"nothing could be extracted from shellcheck; review it in toolchain-coverage.toml"* ]]
  [ "$(git rev-list --count HEAD)" -eq 1 ]
  git reset -q --hard HEAD
}

@test "stack none: setup, check and the commit hook work" {
  check_stack none
  [ ! -e scripts/go-check ]
  # The audit's inventories and SBOMs are derived data: none is in the project.
  [ ! -e kits/project/toolchain ]
  [ ! -e kits/project/images ]
  [ -z "$(git status --porcelain)" ]
}

@test "stack go: setup, check and the commit hook work" {
  check_stack go
  [ -x scripts/go-check ]
  run make --no-print-directory -f Makefile -f "$ROOT/tests/fixtures/go-version.mk" go-version
  assert_success
  pinned=$(sed -n 's|.*golang/go@\(go[0-9.]*\).*|\1|p' kits/project/aqua.yaml)
  [[ -n "$pinned" && "$output" = *" $pinned "* ]]
}

@test "stack go: the Go checks run once a module exists" {
  render_project "$PROJECT" go
  cd "$PROJECT"
  git init -q -b main
  ln -s "$ROOT/.tools" .tools
  make setup >/dev/null
  printf 'module example.com/probe\n\ngo 1.22\n' >go.mod
  printf '// Package probe is a test fixture.\npackage probe\n\n// Answer returns the answer.\nfunc Answer() int { return 42 }\n' >probe.go
  printf 'package probe\n\nimport "testing"\n\nfunc TestAnswer(t *testing.T) {\n\tif Answer() != 42 {\n\t\tt.Fatal("wrong answer")\n\t}\n}\n' >probe_test.go
  run make --no-print-directory -f Makefile -f "$ROOT/tests/fixtures/go-version.mk" go-check
  assert_success
  [[ "$output" = *"Go checks passed."* ]]

  printf 'package probe\n\nimport "testing"\n\nfunc TestAnswer(t *testing.T) {\n\tt.Fatal("always")\n}\n' >probe_test.go
  run make --no-print-directory -f Makefile -f "$ROOT/tests/fixtures/go-version.mk" go-check
  assert_failure

  # A module Go cannot load is a failure, not "no packages yet".
  printf 'module bad path!\n' >go.mod
  run make --no-print-directory -f Makefile -f "$ROOT/tests/fixtures/go-version.mk" go-check
  assert_failure
}
