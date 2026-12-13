#!/usr/bin/env bats

# What the template is and what each rendered project holds.

load test_helper.bash

setup() {
  bats_require_minimum_version 1.14.0
  ROOT=$(repo_root)
  PROJECT="$BATS_TEST_TMPDIR/project"
}

@test "the template has no tasks, migrations or Jinja extensions" {
  [ -f "$ROOT/copier.yml" ]
  run grep -En '^_(tasks|migrations|jinja_extensions)' "$ROOT/copier.yml"
  assert_failure
}

@test "removed parts stay removed" {
  cd "$ROOT"
  [ ! -e bin ]
  [ ! -e .pre-commit-config.yaml ]
  [ ! -e skills/agent-project-scaffold ]
  [ ! -e skills/go-project-scaffold/scripts ]
  # No pre-commit framework, npx skills step or initializer anywhere but the planning record.
  run git grep -nIE 'pre-commit-config|install-pre-commit|npx skills|init-agent-project|init-go-project' -- . ':!planning' ':!tests/template.bats' ':!CHANGELOG.md'
  assert_failure
  # Workflow and PRD files live only in the workflow kit.
  run git ls-files -- ':(glob)template/**/prd-*' ':(glob)template/**/prd-*/**' ':(glob)template/**/project-workflow/**' ':(glob)template/docs/**'
  assert_success
  [ -n "$output" ]
  while IFS= read -r file; do
    [[ "$file" = template/kits/*workflow*/* ]]
  done <<<"$output"
  # One project kit and one workflow kit; no push kit, no stack kit, no network deny.
  [ "$(find template/kits -mindepth 1 -maxdepth 1 | wc -l | tr -d ' ')" -eq 2 ]
  run grep -rn 'deny' template/kits template/Makefile.jinja
  assert_failure
}

# assert_baseline: the files every rendered project has.
assert_baseline() {
  for target in setup check project-precommit sandbox sandbox-fetch sandbox-review; do
    grep -Eq "^$target:" Makefile
  done
  for file in project.yaml project.dockerfile install-aqua install-tools aqua.yaml aqua-checksums.json; do
    assert_file "kits/project/$file"
  done
  [ -x kits/project/install-aqua ]
  [ -x kits/project/install-tools ]
  grep -Fq 'com.docker.sandbox/ssh-agent@1' kits/project/project.yaml
  grep -Fq 'commit.gpgsign true' kits/project/project.yaml
  grep -Fq 'make setup' kits/project/project.yaml
  grep -Eq '^FROM [^ ]+@sha256:[0-9a-f]{64} AS build$' kits/project/project.dockerfile
  grep -Eq '^AGENT_KIT \?= docker\.io/sbx/claude@sha256:[0-9a-f]{64}$' Makefile

  [ "$(tail -n 1 scripts/pre-commit-hook)" = 'exec make --no-print-directory project-precommit' ]
  grep -Fxq 'scripts/skill-check --require-tools --staged' scripts/project-precommit

  assert_file .github/workflows/ci.yml
  assert_file .github/dependabot.yml
  assert_file .github/rulesets/main.json
  assert_file SECURITY.md
  assert_file AGENTS.md
  assert_file .copier-answers.yml
  [ "$(cat CLAUDE.md)" = "@AGENTS.md" ]
  [ ! -e docs ]

  # The ruleset requires exactly the jobs CI defines.
  for job in check actions-security; do
    grep -Eq "^  $job:\$" .github/workflows/ci.yml
    grep -Fq "\"context\": \"$job\"" .github/rulesets/main.json
  done

  for topic in '## Host setup' '### Signing key' 'ssh.agentSocketPath' '### Ruleset for `main`' \
    '## Fetch and review' 'make sandbox-fetch' 'make sandbox-review' '## Pins bumped by hand'; do
    grep -Fq "$topic" README.md
  done

  # No Jinja left behind in any rendered file.
  run grep -rnE '\{%|\{\{ ' --exclude-dir=.git --exclude=ci.yml .
  assert_failure
}

@test "stack none without the workflow kit renders the baseline only" {
  render_project "$PROJECT" none false
  cd "$PROJECT"
  assert_baseline
  [ ! -e kits/workflow ]
  [ ! -e scripts/go-check ]
  [ ! -e .golangci.yml ]
  run grep -F 'go-check' Makefile
  assert_failure
  run grep -Eq 'golang|gomod' kits/project/aqua.yaml .github/dependabot.yml
  assert_failure
}

@test "the workflow kit holds the five skills and the PRD commands" {
  render_project "$PROJECT" none true
  cd "$PROJECT"
  assert_baseline
  assert_file kits/workflow/workflow.yaml
  assert_file kits/workflow/workflow.dockerfile
  for skill in project-workflow prd-create prd-review prd-implement public-repo-readiness; do
    assert_file "kits/workflow/skills/$skill/SKILL.md"
    grep -Fq "/usr/share/workflow-skills/$skill" kits/workflow/workflow.yaml
  done
  for command in prd-new prd-check prd-index prd-archive; do
    [ -x "kits/workflow/scripts/$command" ]
  done
  run make --no-print-directory --dry-run sandbox
  assert_success
  [[ "$output" = *"--clone --skills off --kit ./kits/project --kit ./kits/workflow "$AGENT_KIT""* ]]
}

@test "stack go adds Go and golangci-lint to the one pin list" {
  render_project "$PROJECT" go false
  cd "$PROJECT"
  assert_baseline
  grep -Fq 'name: golang/go@go' kits/project/aqua.yaml
  grep -Fq 'name: golangci/golangci-lint@' kits/project/aqua.yaml
  grep -Fq 'package-ecosystem: gomod' .github/dependabot.yml
  [ -x scripts/go-check ]
  # Unconditional: a missing or non-executable script fails make check.
  grep -Fxq "$(printf '\t@scripts/go-check')" Makefile
  assert_file .golangci.yml
  run make --no-print-directory --dry-run sandbox
  assert_success
  [[ "$output" != *"kits/workflow"* ]]
}

@test "the fetch and review targets use the refs sbx keeps after a stop" {
  render_project "$PROJECT" none false
  cd "$PROJECT"
  run make --no-print-directory --dry-run SANDBOX=demo sandbox-fetch
  assert_success
  [[ "$output" = *'git fetch "sandbox-$SANDBOX"'* ]]
  run make --no-print-directory --dry-run SANDBOX=demo BRANCH=feat/x sandbox-review
  assert_success
  [[ "$output" = *'git diff "$BASE...refs/sandboxes/$SANDBOX/$BRANCH"'* ]]
  run make --no-print-directory SANDBOX=demo sandbox-review
  assert_failure
}

@test "sandbox-review never lets Make or the shell run a branch name" {
  render_project "$PROJECT" none false
  cd "$PROJECT"
  git init -q -b main
  run make --no-print-directory SANDBOX=demo 'BRANCH=$(shell touch pwned-make)`touch pwned-shell`;touch pwned-list' sandbox-review
  assert_failure
  [[ "$output" = *"not a valid branch name"* ]]
  run make --no-print-directory 'SANDBOX=$(shell touch pwned-sandbox)' 'BASE=$(shell touch pwned-base)' \
    'AGENT_KIT=$(shell touch pwned-kit)' BRANCH=feat/x sandbox-review
  assert_failure
  run find . -name 'pwned-*'
  [ -z "$output" ]
}

@test "make setup keeps a pre-commit hook it did not install" {
  render_project "$PROJECT" none false
  cd "$PROJECT"
  git init -q -b main
  printf '#!/bin/sh\necho mine\n' >.git/hooks/pre-commit
  run scripts/install-hook
  assert_failure
  [[ "$output" = *"is not the hook of this project"* ]]
  grep -Fxq 'echo mine' .git/hooks/pre-commit
  rm .git/hooks/pre-commit
  scripts/install-hook
  scripts/install-hook
  cmp scripts/pre-commit-hook .git/hooks/pre-commit
}

@test "make setup never installs the hook into a shared hooks directory" {
  render_project "$PROJECT" none false
  cd "$PROJECT"
  git init -q -b main
  mkdir "$BATS_TEST_TMPDIR/shared-hooks"
  export GIT_CONFIG_GLOBAL="$BATS_TEST_TMPDIR/gitconfig"
  git config --global core.hooksPath "$BATS_TEST_TMPDIR/shared-hooks"
  run scripts/install-hook
  assert_failure
  [[ "$output" = *"core.hooksPath"* ]]
  [ -z "$(ls "$BATS_TEST_TMPDIR/shared-hooks")" ]
  [ ! -e .git/hooks/pre-commit ]

  # The message's own remedy works.
  git config --local core.hooksPath .git/hooks
  scripts/install-hook
  cmp scripts/pre-commit-hook .git/hooks/pre-commit
  [ -z "$(ls "$BATS_TEST_TMPDIR/shared-hooks")" ]
}
