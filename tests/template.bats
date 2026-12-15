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
  run git ls-files -- bin .pre-commit-config.yaml skills/agent-project-scaffold skills/go-project-scaffold/scripts
  assert_success
  [ -z "$output" ]
  # Workflow and PRD files live only in the workflow kit.
  run git ls-files -- ':(glob)template/**/prd-*' ':(glob)template/**/prd-*/**' ':(glob)template/**/project-workflow/**' template/docs/prds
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
  # Docker's kit signs commits; the project kit configures no signing.
  grep -Eq -- '--kit docker\.io/sbx/git-ssh-sign@sha256:[0-9a-f]{64}$' Makefile
  run grep -En 'ssh-agent|gpgsign' kits/project/project.yaml
  assert_failure
  grep -Fq 'make setup' kits/project/project.yaml
  grep -Eq '^FROM [^ ]+@sha256:[0-9a-f]{64} AS build$' kits/project/project.dockerfile
  grep -Eq '^AGENT_KIT \?= docker\.io/sbx/shell@sha256:[0-9a-f]{64}$' Makefile
  grep -Eq -- '--kit docker\.io/sbx/codex-mixin@sha256:[0-9a-f]{64}$' Makefile

  [ "$(tail -n 1 scripts/pre-commit-hook)" = 'exec make --no-print-directory project-precommit' ]
  grep -Fxq 'scripts/skill-check --staged' scripts/project-precommit

  assert_file .github/workflows/ci.yml
  assert_file .github/dependabot.yml
  assert_file .github/rulesets/main.json
  assert_file SECURITY.md
  assert_file AGENTS.md
  assert_file .copier-answers.yml
  assert_file docs/scaffolding.md
  [ "$(cat CLAUDE.md)" = "@AGENTS.md" ]
  [ ! -e docs/prds ]

  # The ruleset requires exactly the jobs CI defines.
  for job in check actions-security; do
    grep -Eq "^  $job:\$" .github/workflows/ci.yml
    grep -Fq "\"context\": \"$job\"" .github/rulesets/main.json
  done

  for topic in '### Install tools on your computer' '### Signing key' 'ssh.agentSocketPath' '### Ruleset for `main`' \
    '## Fetch and review' 'make sandbox-fetch' 'make sandbox-review' 'docs/scaffolding.md#updating-pinned-tools'; do
    grep -Fq "$topic" README.md
  done

  grep -Fq '/run/sandbox/source' README.md
  grep -Fq 'sbx exec my-project ssh-add -l' README.md
  grep -Fq 'make sandbox-review BASE=origin/main' README.md
  grep -Fq 'make update-checksums' docs/scaffolding.md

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
  [[ "$output" = *"-mixin@sha256:"*" --kit ./kits/project --kit ./kits/workflow \"\$AGENT_KIT\""* ]]
}

# sandbox_command: the sbx command `make sandbox` would run, on one line.
sandbox_command() {
  make --no-print-directory --dry-run sandbox | grep -F 'sbx create'
}

@test "the default agents are Claude Code and Codex over the shell kit" {
  render_project "$PROJECT" none false
  cd "$PROJECT"
  run sandbox_command
  assert_success
  [[ "$output" =~ ^sbx\ create\ --name\ \"\$SANDBOX\"\ --clone\ --skills\ off\ --kit\ docker\.io/sbx/claude-mixin@sha256:[0-9a-f]{64}\ +--kit\ docker\.io/sbx/codex-mixin@sha256:[0-9a-f]{64}\ --kit\ docker\.io/sbx/git-ssh-sign@sha256:[0-9a-f]{64}\ --kit\ \./kits/project\ +\"\$AGENT_KIT\"\ \.$ ]]
  [[ "$output" != *pi-mixin* ]]
  grep -Fq 'with `claude` or `codex`' README.md
  grep -Fq 'Claude Code and Codex' docs/scaffolding.md
}

@test "agents pi-codex swaps Claude Code for Pi" {
  render_project "$PROJECT" none false pi-codex
  cd "$PROJECT"
  assert_baseline
  run sandbox_command
  assert_success
  [[ "$output" =~ --skills\ off\ --kit\ docker\.io/sbx/pi-mixin@sha256:[0-9a-f]{64}\ +--kit\ docker\.io/sbx/codex-mixin@sha256:[0-9a-f]{64}\ --kit\ docker\.io/sbx/git-ssh-sign@sha256:[0-9a-f]{64}\ --kit\ \./kits/project ]]
  [[ "$output" != *claude-mixin* ]]
  grep -Fq 'with `pi` or `codex`' README.md
  grep -Fq 'Pi and Codex' docs/scaffolding.md
  run grep -F 'Claude Code uses' README.md
  assert_failure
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
  [[ "$output" = *'git fetch --no-tags "sandbox-$SANDBOX"'* ]]
  run make --no-print-directory --dry-run SANDBOX=demo BRANCH=feat/x sandbox-review
  assert_success
  [[ "$output" = *'scripts/sandbox-review'* ]]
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
  printf '# local customization\n' >>.git/hooks/pre-commit
  run scripts/install-hook
  assert_failure
  grep -q 'local customization' .git/hooks/pre-commit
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

@test "make check fails when required tools are absent" {
  render_project "$PROJECT" none false
  cd "$PROJECT"
  git init -q -b main
  run make check
  assert_failure
  [[ "$output" = *"missing; run make setup"* ]]
}

@test "generated checks catch the checkout path in staged and untracked files" {
  render_project "$PROJECT" none false
  cd "$PROJECT"
  git init -q -b main
  git config user.name 'Template Test'
  git config user.email 'template-test@example.invalid'
  git config commit.gpgsign false
  ln -s "$ROOT/.tools" .tools
  scripts/install-hook

  checkout_path=$(git rev-parse --show-toplevel)
  printf 'Project directory: %s\n' "$checkout_path" >notes.md
  git add -A
  printf 'Project directory: .\n' >notes.md

  run git commit -m 'chore: scaffold project'
  assert_failure
  [[ "$output" = *'notes.md'*'absolute checkout path found in project files (--cached)'* ]]
  [[ "$output" != *"$checkout_path"* ]]

  git add notes.md
  run git commit -m 'chore: scaffold project'
  assert_success

  printf 'Project directory: %s\n' "$checkout_path" >local-notes.md
  run make check
  assert_failure
  [[ "$output" = *'local-notes.md'*'absolute checkout path found in project files (--untracked)'* ]]
}

@test "Copier update preserves local rules and documentation across tagged releases" {
  source_dir="$BATS_TEST_TMPDIR/releases"
  mkdir "$source_dir"
  cp -R "$ROOT/copier.yml" "$ROOT/template" "$source_dir/"
  export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=test@example.invalid
  export GIT_COMMITTER_NAME=Test GIT_COMMITTER_EMAIL=test@example.invalid
  cd "$source_dir"
  git init -q -b main
  git add .
  git -c commit.gpgsign=false commit -qm initial
  git tag --no-sign v0.2.0
  "$ROOT/.tools/bin/copier" copy --quiet --defaults "$source_dir" "$PROJECT"
  cd "$PROJECT"
  git init -q -b main
  printf 'Local rules\n' >AGENTS.md
  printf '\nLocal application notes\n' >> README.md
  git add .
  git -c commit.gpgsign=false commit -qm customize
  cd "$source_dir"
  printf '\nNew template rules\n' >>template/AGENTS.md
  printf '\nNew policy\n' >>template/SECURITY.md
  git -c commit.gpgsign=false commit -qam update
  git tag --no-sign v0.2.1
  cd "$PROJECT"
  "$ROOT/.tools/bin/copier" update --defaults
  [ "$(cat AGENTS.md)" = 'Local rules' ]
  grep -q 'Local application notes' README.md
  grep -q 'New policy' SECURITY.md
  grep -q v0.2.1 .copier-answers.yml
  ln -s "$ROOT/.tools" .tools
  make check
}

@test "review rejects unsigned commits and secrets removed in a later signed commit" {
  render_project "$PROJECT" none false
  cd "$PROJECT"
  git init -q -b main
  git config user.name Test
  git config user.email test@example.invalid
  git config commit.gpgsign false
  git add .
  git commit -qm initial
  ln -s "$ROOT/.tools" .tools
  git switch -qc work
  git commit --allow-empty -qm unsigned
  git update-ref refs/sandboxes/demo/work HEAD
  run make sandbox-review SANDBOX=demo BRANCH=work
  assert_failure
  [[ "$output" = *'Unverified commit'* ]]

  key="$BATS_TEST_TMPDIR/test-key"
  ssh-keygen -q -t ed25519 -N '' -f "$key"
  printf 'test@example.invalid %s\n' "$(cat "$key.pub")" >"$key.allowed"
  git config gpg.format ssh
  git config gpg.ssh.allowedSignersFile "$key.allowed"
  git config user.signingkey "$key"
  git config commit.gpgsign true
  git switch -qc signed main
  printf '[[rules]]\nid = "fixture"\ndescription = "test only"\nregex = "REVIEW_FIXTURE_123"\n' >"$key.toml"
  export GITLEAKS_CONFIG="$key.toml"
  echo REVIEW_FIXTURE_123 >probe
  git add probe
  git commit -qm first
  git rm -q probe
  git commit -qm second
  git update-ref refs/sandboxes/demo/work HEAD
  run make sandbox-review SANDBOX=demo BRANCH=work
  assert_failure
  [[ "$output" = *'leaks found'* ]]
}
