#!/usr/bin/env bats

# The locked installation of the Python tools, with the real uv. Copier's small
# environment stands in for both: one function installs them.

load test_helper.bash

setup() {
  bats_require_minimum_version 1.14.0
  ROOT=$(repo_root)
  TOOLS="$BATS_TEST_TMPDIR/tools"
  mkdir "$TOOLS"
  cp -R "$ROOT/tools/copier" "$BATS_TEST_TMPDIR/copier"
  # The managed Python is already downloaded; everything else starts cold.
  ln -s "$ROOT/.tools/uv-python" "$TOOLS/uv-python"
  export UV_CACHE_DIR="$BATS_TEST_TMPDIR/cache"
}

# install_copier: sync_tool on the copy of the project, into TOOLS.
install_copier() {
  sed '$d' "$ROOT/template/kits/project/install-python.sh" >"$BATS_TEST_TMPDIR/functions.sh"
  root=$TOOLS kit=$ROOT/template/kits/project sh -euc \
    '. "$1"; sync_tool copier "$2"' sh "$BATS_TEST_TMPDIR/functions.sh" "$BATS_TEST_TMPDIR/copier"
}

@test "a cold install matches the lock and a repeated one needs no network" {
  run install_copier
  assert_success
  run "$TOOLS/bin/copier" --version
  assert_success
  [[ "$output" = *"9.19.1"* ]]
  UV_CACHE_DIR="$BATS_TEST_TMPDIR/empty-cache" UV_OFFLINE=1 run install_copier
  assert_success
}

@test "a missing lock fails the install" {
  rm "$BATS_TEST_TMPDIR/copier/uv.lock"
  run install_copier
  assert_failure
  [ ! -e "$TOOLS/bin/copier" ]
}

@test "a manifest that the lock does not answer fails the install" {
  sed -i.bak 's/copier==9.19.1/copier==9.19.0/' "$BATS_TEST_TMPDIR/copier/pyproject.toml"
  run install_copier
  assert_failure
  [ ! -e "$TOOLS/bin/copier" ]
}

@test "a wrong artifact hash fails the install" {
  # Every wheel hash, so that the wheel this platform picks is among them.
  sed -i.bak -E '/\.whl"/s/sha256:[0-9a-f]{8}/sha256:00000000/' "$BATS_TEST_TMPDIR/copier/uv.lock"
  run install_copier
  assert_failure
  [[ "$output" = *[Hh]"ash mismatch"* ]]
  [ ! -e "$TOOLS/bin/copier" ]
}
