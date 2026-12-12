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

# render_project DEST STACK WORKFLOW_KIT: render the template with Copier, as
# a user would, without --trust. --vcs-ref HEAD takes the working tree, not
# the latest release tag.
render_project() {
  "$(repo_root)/.tools/bin/copier" copy --quiet --vcs-ref HEAD --defaults \
    -d stack="$2" -d workflow_kit="$3" "$(repo_root)" "$1"
}
