#!/usr/bin/env bats

# The sandbox path without sbx, which needs a Docker account: build the kit
# images with plain Docker, lay them over a stand-in container, run the kit's
# install hook as written, work in the clone, then fetch and review on the
# host. What only sbx can show stays an owner check: that it accepts the
# descriptors, the kit capabilities, and the clone remote it creates.

load test_helper.bash

setup() {
  bats_require_minimum_version 1.14.0
  [ "${RUN_SANDBOX_SIMULATION:-}" = 1 ] || skip 'set RUN_SANDBOX_SIMULATION=1 to run the sandbox simulation'
  docker info >/dev/null 2>&1 || {
    printf 'a Docker daemon is required when the sandbox simulation is enabled\n' >&2
    return 1
  }
  ROOT=$(repo_root)
  FIXTURES="$ROOT/tests/fixtures"
  PROJECT="$BATS_TEST_TMPDIR/project"
  NAME="sandbox-simulation-$(uuidgen | tr '[:upper:]' '[:lower:]')"
  IMAGES=()
  unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_PREFIX
}

teardown() {
  [ "${RUN_SANDBOX_SIMULATION:-}" = 1 ] || return 0
  if [ -n "${CONTAINER_ID:-}" ]; then docker rm --force "$CONTAINER_ID" >/dev/null; fi
  if [ "${#IMAGES[@]}" -gt 0 ]; then docker image rm "${IMAGES[@]}" >/dev/null; fi
}

# The INDEXth install command of the rendered project kit, as written.
hook_command() {
  "$ROOT/.tools/uv-tools/copier/bin/python" "$FIXTURES/sandbox-simulation/hook-command.py" \
    "$PROJECT/kits/project/project.yaml" "$1"
}

# simulate STACK WORKFLOW_KIT
simulate() {
  render_project "$PROJECT" "$1" "$2"
  cd "$PROJECT"
  git init -q -b main
  git config user.name 'Template Test'
  git config user.email 'template-test@example.invalid'
  git config commit.gpgsign false
  git add -A
  git commit -q -m 'chore: scaffold project'

  # The kit images, each built from its kit folder as sbx builds it.
  docker build --quiet -t "$NAME-project" -f kits/project/project.dockerfile kits/project
  IMAGES+=("$NAME-project")
  base=$(awk '/^FROM / {print $2; exit}' kits/project/project.dockerfile)
  set -- "$@" --build-arg "PROJECT_KIT=$NAME-project" --build-arg "BASE_IMAGE=$base"
  if [ "$2" = true ]; then
    docker build --quiet -t "$NAME-workflow" -f kits/workflow/workflow.dockerfile kits/workflow
    IMAGES+=("$NAME-workflow")
    set -- "$@" --build-arg "WORKFLOW_KIT=$NAME-workflow"
  fi
  stack=$1 workflow_kit=$2
  shift 2
  docker build --quiet -t "$NAME" "$@" "$FIXTURES/sandbox-simulation"

  # The stand-in sandbox, with the agent's own clone as sbx --clone makes it.
  IMAGES+=("$NAME")
  CONTAINER_ID=$(docker run --detach --name "$NAME" "$NAME" sleep infinity)
  docker cp --quiet "$PROJECT" "$NAME:/source"
  docker cp --quiet "$FIXTURES" "$NAME:/fixtures"
  docker exec "$NAME" chown -R agent:agent /source
  docker exec --user 1000 "$NAME" git clone --quiet /source /home/agent/workspace

  # Signing, as Docker's git-ssh-sign kit sets it up in a real sandbox.
  run docker exec --user 0 "$NAME" sh -c "git config --system gpg.format ssh &&
    git config --system gpg.ssh.defaultKeyCommand 'ssh-add -L' &&
    git config --system commit.gpgsign true"
  assert_success
  # The project kit's install hook, as user 1000.
  run docker exec --user 1000 --env WORKSPACE_DIR=/home/agent/workspace "$NAME" sh -c "$(hook_command 0)"
  assert_success

  run docker exec --user 1000 --env WORKSPACE_DIR=/home/agent/workspace "$NAME" \
    /fixtures/sandbox-simulation/in-sandbox "$stack" "$workflow_kit"
  assert_success

  # Fetch and review on the host. sbx is a stub; the remote and its refspec
  # are what sbx creates for a clone-mode sandbox named demo.
  docker cp --quiet "$NAME:/home/agent/workspace" "$BATS_TEST_TMPDIR/clone"
  docker cp --quiet "$NAME:/home/agent/allowed-signers" "$BATS_TEST_TMPDIR/allowed-signers"
  mkdir "$BATS_TEST_TMPDIR/bin"
  printf '#!/bin/sh\nexit 0\n' >"$BATS_TEST_TMPDIR/bin/sbx"
  chmod +x "$BATS_TEST_TMPDIR/bin/sbx"
  PATH="$BATS_TEST_TMPDIR/bin:$PATH"
  git remote add sandbox-demo "$BATS_TEST_TMPDIR/clone"
  git config remote.sandbox-demo.fetch '+refs/heads/*:refs/sandboxes/demo/*'
  git config gpg.ssh.allowedSignersFile "$BATS_TEST_TMPDIR/allowed-signers"
  git -C "$BATS_TEST_TMPDIR/clone" tag agent-tag
  ln -s "$ROOT/.tools" .tools
  main=$(git rev-parse main)

  run make --no-print-directory SANDBOX=demo sandbox-fetch
  assert_success
  [[ "$output" = *"agent/work  "*"feat: add a probe"* ]]

  [ -z "$(git tag --list agent-tag)" ]
  run make --no-print-directory SANDBOX=demo BRANCH=agent/work sandbox-review
  assert_success
  [[ "$output" = *'Good "git" signature for agent@example.invalid'* ]]
  [[ "$output" = *"probe.txt"* ]]

  [ "$(git rev-parse main)" = "$main" ]
  [ "$(git symbolic-ref --short HEAD)" = main ]
  [ -z "$(git status --porcelain)" ]
}

@test "stack none, no workflow kit: the kit image, install hook, signing and review work" {
  simulate none false
}

@test "stack go, workflow kit: the kit images, install hook, signing and review work" {
  simulate go true
}
