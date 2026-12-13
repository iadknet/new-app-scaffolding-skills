#!/bin/sh
# Sourced by dependency-policy-check from the repository root.
exact_version_at_least() {
  value=$1
  required_major=$2
  required_minor=$3
  version=${value#*@}
  [ "$version" != "$value" ] || return 1
  printf '%s\n' "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || return 1
  major=${version%%.*}
  remainder=${version#*.}
  minor=${remainder%%.*}
  [ "$major" -gt "$required_major" ] || {
    [ "$major" -eq "$required_major" ] && [ "$minor" -ge "$required_minor" ]
  }
}

package_manager() {
  node -e '
    const value = JSON.parse(require("fs").readFileSync("package.json", "utf8")).packageManager;
    if (typeof value === "string") process.stdout.write(value);
  '
}

node_workspace_declared() {
  directory=$1
  manager=$(cd "$directory" && package_manager) || return 1
  case $manager in
    pnpm@*) awk '/^[[:space:]]*packages:[[:space:]]*/ { found = 1 } END { exit found ? 0 : 1 }' "$directory/pnpm-workspace.yaml" ;;
    *) node -e '
      const value = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")).workspaces;
      const packages = Array.isArray(value) ? value : value && value.packages;
      process.exit(Array.isArray(packages) && packages.length > 0 ? 0 : 1);
    ' "$directory/package.json" ;;
  esac
}

manager_version() {
  manager=$1
  command=$2
  expected=${manager#*@}
  actual=$("$command" --version 2>/dev/null) || fail "$command is required to verify packageManager $manager"
  [ "$actual" = "$expected" ] || fail "packageManager $manager does not match installed $command version $actual"
}

config_value_is() {
  expected=$1
  shift
  actual=$("$@" 2>/dev/null) || fail "could not read package-manager configuration with: $*"
  [ "$actual" = "$expected" ] || fail "package-manager configuration expected $expected, found $actual"
}

check_node() {
  [ -f package.json ] || return 0
  manager=$(package_manager) || fail 'package.json must contain valid JSON'
  [ -n "$manager" ] || fail 'package.json requires an exact packageManager field'

  lock_count=0
  lock_kind=
  for candidate in package-lock.json pnpm-lock.yaml yarn.lock bun.lock bun.lockb; do
    [ -f "$candidate" ] || continue
    lock_count=$((lock_count + 1))
    lock_kind=$candidate
  done
  [ "$lock_count" -eq 1 ] || fail 'package.json requires exactly one committed Node lockfile'

  case $manager in
    npm@*)
      exact_version_at_least "$manager" 11 10 || fail 'npm packageManager must be an exact version at least 11.10.0'
      manager_version "$manager" npm
      [ "$lock_kind" = package-lock.json ] || fail "npm requires package-lock.json, found $lock_kind"
      if [ ! -f .npmrc ]; then
        fail 'npm requires .npmrc min-release-age=7'
      fi
      config_value_is 7 npm config get min-release-age --location=project
      ;;
    pnpm@*)
      exact_version_at_least "$manager" 10 16 || fail 'pnpm packageManager must be an exact version at least 10.16.0'
      manager_version "$manager" pnpm
      [ "$lock_kind" = pnpm-lock.yaml ] || fail "pnpm requires pnpm-lock.yaml, found $lock_kind"
      [ -f pnpm-workspace.yaml ] || fail 'pnpm requires pnpm-workspace.yaml'
      config_value_is 10080 pnpm config get --location=project minimumReleaseAge
      config_value_is true pnpm config get --location=project minimumReleaseAgeStrict
      config_value_is false pnpm config get --location=project minimumReleaseAgeIgnoreMissingTime
      ;;
    yarn@*)
      exact_version_at_least "$manager" 4 12 || fail 'Yarn packageManager must be an exact version at least 4.12.0'
      manager_version "$manager" yarn
      [ "$lock_kind" = yarn.lock ] || fail "Yarn requires yarn.lock, found $lock_kind"
      if [ ! -f .yarnrc.yml ]; then
        fail 'Yarn requires .yarnrc.yml npmMinimalAgeGate: 7d'
      fi
      config_value_is 7d yarn config get npmMinimalAgeGate
      ;;
    bun@*) fail 'Bun is not yet supported by the enforced age-gate policy; select npm, pnpm, Yarn, or record a reviewed exception' ;;
    *) fail "unsupported packageManager: $manager" ;;
  esac
  relative_directory=${PWD#"$repository_root"}
  [ -n "$relative_directory" ] || relative_directory=/
  dependabot_has_cooldown npm "$relative_directory" || fail "package.json requires an npm Dependabot entry for $relative_directory with default-days: 7"
}
