#!/bin/sh
# Shared by the project image, host setup and template development.
# The caller sets root to the absolute tool directory and kit to the absolute
# path of this directory, and has uv on its PATH.
: "${root:?missing tool directory}"
: "${kit:?missing kit directory}"

UV_PYTHON_INSTALL_DIR=$root/uv-python
# The python-build-standalone release of the managed Python that each
# project's requires-python names. uv checks the download's SHA-256.
UV_PYTHON_CPYTHON_BUILD=20261215
export UV_PYTHON_INSTALL_DIR UV_PYTHON_CPYTHON_BUILD

# sync_tool COMMAND PROJECT
# Make the environment in root/python match PROJECT's uv.lock, then link its
# COMMAND into root/bin. uv resolves nothing here: a missing or stale lock or a
# wrong hash fails. A matching environment needs no download.
sync_tool() {
  UV_PROJECT_ENVIRONMENT=$root/python/$1 \
    uv sync --locked --managed-python --no-progress --project "$2"
  mkdir -p "$root/bin"
  ln -sfn "../python/$1/bin/$1" "$root/bin/$1"
}

sync_tool skill-scanner "$kit/skill-scanner"
