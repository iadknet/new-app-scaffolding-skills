#!/usr/bin/env bats

load test_helper.bash

setup() {
bats_require_minimum_version 1.14.0
root=$(repo_root)
tmp="$BATS_TEST_TMPDIR"
project=$tmp/project

mkdir -p "$project/scripts" "$project/.tools/bin" "$project/skills/example" \
  "$project/.agents/skills/example"
cp "$root/template/scripts/skill-check" \
  "$project/scripts/skill-check"
chmod +x "$project/scripts/skill-check"
}

@test "skill check fails when its scanner is missing" {
if (cd "$project" && scripts/skill-check >/dev/null 2>&1); then
  printf 'skill-check: required scanner absence was accepted\n' >&2
  exit 1
fi
}

@test "skill check scans each project skill root with deterministic settings" {
cat >"$project/.tools/bin/skill-scanner" <<'EOF'
#!/bin/sh
set -eu
printf '%s|%s|%s\n' "$LITELLM_LOCAL_MODEL_COST_MAP" "$ORT_DISABLE_TELEMETRY" "$*" >>"$SKILL_CHECK_LOG"
EOF
chmod +x "$project/.tools/bin/skill-scanner"

log=$tmp/invocations
(cd "$project" && SKILL_CHECK_LOG=$log scripts/skill-check)
[ "$(wc -l <"$log" | tr -d ' ')" -eq 2 ] || {
  printf 'skill-check: expected one scan per project skill root\n' >&2
  exit 1
}
grep -Fq 'True|1|scan-all skills --recursive --check-overlap --use-behavioral --use-trigger --policy balanced --fail-on-severity high' "$log"
grep -Fq 'True|1|scan-all .agents/skills --recursive --check-overlap --use-behavioral --use-trigger --policy balanced --fail-on-severity high' "$log"
}

@test "skill check never scans the repository root" {
cat >"$project/.tools/bin/skill-scanner" <<'EOF'
#!/bin/sh
set -eu
printf '%s\n' "$*" >>"$SKILL_CHECK_LOG"
EOF
chmod +x "$project/.tools/bin/skill-scanner"
log=$tmp/invocations
(cd "$project" && SKILL_CHECK_LOG=$log scripts/skill-check)
if grep -Fq 'scan-all . ' "$log"; then
  printf 'skill-check: repository root was scanned instead of project skill roots\n' >&2
  exit 1
fi
}

@test "skill check --staged scans the index, not the working tree" {
cat >"$project/.tools/bin/skill-scanner" <<'EOF'
#!/bin/sh
# Fails when the scanned root holds the marker.
! grep -rq MALICIOUS "$2"
EOF
chmod +x "$project/.tools/bin/skill-scanner"
cd "$project"
git init -q -b main
printf 'MALICIOUS\n' >skills/example/SKILL.md
git add skills
printf 'harmless\n' >skills/example/SKILL.md
run scripts/skill-check --staged
assert_failure
run scripts/skill-check
assert_success

git add skills
printf 'MALICIOUS\n' >skills/example/SKILL.md
run scripts/skill-check --staged
assert_success
[ "$(cat skills/example/SKILL.md)" = MALICIOUS ]
}

@test "repository scanner covers hidden skill roots and the workflow kit" {
  cd "$project"
  mkdir -p .claude/skills template/scripts template/kits/workflow/skills
  cp scripts/skill-check template/scripts/
  cp "$root/scripts/skill-check" scripts/
  printf '#!/bin/sh\necho "$2"\n' > .tools/bin/skill-scanner
  chmod +x .tools/bin/skill-scanner
  run scripts/skill-check
  assert_success
  [ "$output" = $'skills\n.agents/skills\n.claude/skills\ntemplate/kits/workflow/skills' ]
}

@test "LLM scan is opt-in and unavailable in CI" {
  cd "$project"
  printf '#!/bin/sh\nprintf "%%s\\n" "$@"\n' > .tools/bin/skill-scanner
  chmod +x .tools/bin/skill-scanner
  run env CI=true SKILL_SCANNER_LLM_MODEL=ollama/fixture scripts/skill-check
  assert_success
  [[ "$output" != *--use-llm* ]]

  run env CI= SKILL_SCANNER_LLM_MODEL=ollama/fixture scripts/skill-check --use-llm
  assert_success
  [[ "$output" = *--use-llm* ]]

  run env CI=true SKILL_SCANNER_LLM_MODEL=ollama/fixture scripts/skill-check --use-llm
  assert_failure
  [[ "$output" = *"local runs only"* ]]
}
