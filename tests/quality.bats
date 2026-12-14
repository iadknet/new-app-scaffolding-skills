#!/usr/bin/env bats

load test_helper.bash

@test "ShellCheck and actionlint pass for this repository and the template" {
bats_require_minimum_version 1.14.0
if [ "$(git rev-parse --is-inside-work-tree 2>/dev/null || :)" = true ]; then
  git diff --check
  git diff --cached --check
  template/scripts/local-path-check
fi

actionlint=${AQUA_ROOT_DIR:-.tools/aqua}/bin/actionlint
shellcheck=${AQUA_ROOT_DIR:-.tools/aqua}/bin/shellcheck
if [ ! -x "$actionlint" ] || [ ! -x "$shellcheck" ]; then
  printf 'quality: pinned quality tools are missing; run make setup\n' >&2
  exit 1
fi

find scripts template/scripts template/kits skills/docker-bootstrap/assets/scripts tests/fixtures/docker-bootstrap tests/fixtures/sandbox-simulation \
  -type f -perm -111 -print |
  while IFS= read -r script; do
    "$shellcheck" --shell=sh --external-sources "$script"
  done
"$actionlint" -shellcheck="$shellcheck" .github/workflows/*.yml template/.github/workflows/*.yml
printf 'Quality validation passed.\n'
}
