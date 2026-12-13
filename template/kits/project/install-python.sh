#!/bin/sh
# Shared by the project image, host setup and template development.
# The caller sets root to the absolute tool directory.
: "${root:?missing tool directory}"
skill_scanner_version=2.3.3

UV_TOOL_DIR=$root/uv-tools
UV_TOOL_BIN_DIR=$root/bin
UV_PYTHON_INSTALL_DIR=$root/uv-python
export UV_TOOL_DIR UV_TOOL_BIN_DIR UV_PYTHON_INSTALL_DIR

# install_tool COMMAND PACKAGE VERSION
install_tool() {
  if [ -x "$root/bin/$1" ] &&
    LITELLM_LOCAL_MODEL_COST_MAP=True ORT_DISABLE_TELEMETRY=1 "$root/bin/$1" --version 2>/dev/null |
    grep -Fq "$1 $3"; then
    printf '%s %s is already installed.\n' "$1" "$3"
  else
    uv tool install "$2==$3" --python 3.12 --managed-python --no-progress --exclude-newer '7 days'
  fi
}

install_tool skill-scanner cisco-ai-skill-scanner "$skill_scanner_version"
