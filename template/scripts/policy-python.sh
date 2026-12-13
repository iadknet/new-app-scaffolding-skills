#!/bin/sh
# Sourced by dependency-policy-check from the repository root.
uv_workspace_declared() {
  directory=$1
  awk '/^\[tool\.uv\.workspace\][[:space:]]*(#.*)?$/ { found = 1 } END { exit found ? 0 : 1 }' "$directory/pyproject.toml"
}

uv_exclude_newer_is_set() {
  file=$1
  case $file in
    pyproject.toml)
      awk '
        /^\[tool\.uv\][[:space:]]*(#.*)?$/ { in_uv = 1; next }
        /^\[/ { in_uv = 0 }
        in_uv && /^[[:space:]]*exclude-newer[[:space:]]*=[[:space:]]*"7 days"[[:space:]]*(#.*)?$/ { found = 1 }
        END { exit found ? 0 : 1 }
      ' "$file"
      ;;
    uv.toml)
      awk '
        BEGIN { in_root = 1 }
        /^\[/ { in_root = 0 }
        in_root && /^[[:space:]]*exclude-newer[[:space:]]*=[[:space:]]*"7 days"[[:space:]]*(#.*)?$/ { found = 1 }
        END { exit found ? 0 : 1 }
      ' "$file"
      ;;
    *) return 1 ;;
  esac
}

check_python() {
  [ -f pyproject.toml ] || return 0
  grep -Eq '^[[:space:]]*\[project\][[:space:]]*$' pyproject.toml || return 0
  [ -f uv.lock ] || fail 'Python projects require a committed uv.lock'
  if [ -f uv.toml ]; then
    uv_exclude_newer_is_set uv.toml || fail 'Python projects require uv exclude-newer = "7 days"'
  elif ! uv_exclude_newer_is_set pyproject.toml; then
    fail 'Python projects require uv exclude-newer = "7 days"'
  fi
  relative_directory=${PWD#"$repository_root"}
  [ -n "$relative_directory" ] || relative_directory=/
  dependabot_has_cooldown uv "$relative_directory" || fail "Python projects require a uv Dependabot entry for $relative_directory with default-days: 7"
}
