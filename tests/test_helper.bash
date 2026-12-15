#!/usr/bin/env bash

repo_root() {
  cd -- "$BATS_TEST_DIRNAME/.." && pwd
}

setup_test_tmpdir() {
  TEST_TMPDIR="$BATS_TEST_TMPDIR/work"
  mkdir -p "$TEST_TMPDIR"
}

assert_file() {
  [ -f "$1" ] || {
    printf 'expected file: %s\n' "$1" >&3
    return 1
  }
}

assert_success() {
  [ "$status" -eq 0 ] || {
    printf 'expected success, got status %s\n%s\n' "$status" "$output" >&3
    return 1
  }
}

assert_failure() {
  [ "$status" -ne 0 ] || {
    printf 'expected failure\n%s\n' "$output" >&3
    return 1
  }
}

# Copy only the template inputs. Local worktrees and unrelated untracked
# files must never enter Copier's temporary Git repository.
render_project() {
  local root source
  root=$(repo_root)
  source=$(mktemp -d "$BATS_TEST_TMPDIR/source.XXXXXX")
  cp -R "$root/copier.yml" "$root/template" "$source/"
  "$root/.tools/bin/copier" copy --quiet --defaults \
    -d stack="$2" -d workflow_kit="$3" -d agents="${4:-claude-codex}" "$source" "$1"
}
