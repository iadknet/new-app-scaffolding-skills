#!/usr/bin/env bats

# The SBOMs of the pinned images, which the audit builds on first use, and the
# pinned workflow actions, with a stand-in Trivy and a registry made of files.
# No network and no Docker.

load test_helper.bash

load toolchain_helper.bash

setup() {
  bats_require_minimum_version 1.14.0
  setup_toolchain_project
}

edit() {
  sed "$2" "$1" >"$1.new"
  mv "$1.new" "$1"
}

# workflow LINE ...: a workflow whose steps are the given lines.
workflow() {
  mkdir -p .github/workflows
  printf 'jobs:\n  check:\n    steps:\n' >.github/workflows/ci.yml
  printf '      %s\n' "$@" >>.github/workflows/ci.yml
}

@test "SBOMs are built from the pinned digests on first use, and reused" {
  write_images sbx/shell=libshell@1.0.0,libother@2.0.0 base=libbase@1.0.0
  run scripts/toolchain-audit
  assert_success
  [[ "$output" = *"sbx/shell@"*": read 2 packages from the registry"* ]]
  [[ "$output" = *"sbx/shell@"*": scanned 2 packages"* ]]
  [[ "$output" = *"base@"*": scanned 1 packages"* ]]
  # One SBOM per image, for this computer's architecture, and nothing in the kit.
  run find "$CACHE/images" -name 'linux-*.cdx.json'
  [ "${#lines[@]}" -eq 2 ]
  [ ! -e "$KIT/images" ]
  # A pin in a comment is not an image of this project.
  [ ! -e "$CACHE/images/ignored" ]
  sbom=$(find "$CACHE/images/shell" -name 'linux-*.cdx.json')
  grep -q '"name": "sbx/shell@sha256:' "$sbom"
  grep -q 'pkg:deb/debian/libother@2.0.0?arch=' "$sbom"
  # What Trivy writes anew each time, and what no scan needs, is left out.
  run grep -E 'serialNumber|timestamp|LayerDigest|licenses|[0-9a-f]{8}-[0-9a-f]{4}-' "$sbom"
  assert_failure

  # The second run needs neither the registry nor the images.
  : >"$TRIVY_LOG"
  mv "$BATS_TEST_TMPDIR/registry" "$BATS_TEST_TMPDIR/gone"
  mv "$TRIVY_IMAGES" "$BATS_TEST_TMPDIR/gone-too"
  run scripts/toolchain-audit
  assert_success
  [[ "$output" != *"from the registry"* ]]
  run grep -c -- '--image-src' "$TRIVY_LOG"
  [ "$output" = 0 ]
}

@test "a finding that no eligible build fixes is reported and does not block" {
  # The newer build is one day old: the cooldown keeps it out.
  write_images 'sbx/shell=libshell@6.6.6>>libshell@7.0.0' base=libbase@6.6.6
  run scripts/toolchain-audit
  assert_success
  [[ "$output" = *"reported: 1 known advisories that no eligible build of sbx/shell fixes"* ]]
  [[ "$output" = *"reported: 1 known advisories that no eligible build of base fixes"* ]]
  [[ "$output" != *"CVE-libshell"* ]]
  TOOLCHAIN_AUDIT_VERBOSE=1 run scripts/toolchain-audit
  [[ "$output" = *"libshell 6.6.6: CVE-libshell"* ]]

  # A tagged build that is older than the pin is not an upgrade.
  write_images 'sbx/shell=libshell@6.6.6<libshell@1.0.0'
  age_answers 2
  run scripts/toolchain-audit
  assert_success
  [[ "$output" = *"reported: 1 known advisories that no eligible build of sbx/shell fixes"* ]]
}

@test "a finding that the newest eligible build fixes blocks until it is excepted" {
  write_images 'sbx/shell=libbad@6.6.6,libworse@6.6.6>libbad@7.0.0,libworse@6.6.6' 'base=libbase@6.6.6>libbase@7.0.0'
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"FIXED IN sbx/shell@"*": libbad 6.6.6: CVE-libbad"* ]]
  [[ "$output" = *"FIXED IN base@"*": libbase 6.6.6: CVE-libbase"* ]]
  [[ "$output" != *"FIXED IN sbx/shell@"*": libworse"* ]]
  [[ "$output" = *"2 problem(s) block this change"* ]]

  write_exception "$(days 20)" 6.6.6 CVE-libbad sbx/shell libbad
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"excepted until"*"libbad 6.6.6: CVE-libbad"* ]]
  [[ "$output" = *"1 problem(s) block this change"* ]]
}

@test "a changed digest gets its own SBOM, and a cached SBOM of another image is rebuilt" {
  write_images sbx/shell=libshell@1.0.0
  run scripts/toolchain-audit
  assert_success
  write_images sbx/shell=libshell@1.0.0,libnew@6.6.6
  run scripts/toolchain-audit
  assert_success
  [[ "$output" = *"sbx/shell@"*": read 2 packages from the registry"* ]]
  [[ "$output" = *"reported: 1 known advisories"* ]]

  # Someone copies another image's SBOM over this one's.
  write_images sbx/shell=libshell@1.0.0,libnew@6.6.6 sbx/other=libother@1.0.0
  run scripts/toolchain-audit
  assert_success
  cp "$(find "$CACHE/images/other" -name 'linux-*.cdx.json')" "$(find "$CACHE/images/shell" -name 'linux-*.cdx.json' | xargs grep -l libnew)"
  run scripts/toolchain-audit
  assert_success
  [[ "$output" = *"sbx/shell@"*": read 2 packages from the registry"* ]]
  [[ "$output" = *"sbx/shell@"*": scanned 2 packages"* ]]
}

@test "an image that cannot be read from the registry blocks" {
  write_images sbx/shell=libshell@1.0.0
  mv "$TRIVY_IMAGES" "$BATS_TEST_TMPDIR/gone"
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"sbx/shell: Trivy could not read sbx/shell@sha256:"* ]]
}

@test "an image without packages is never a clean scan: it needs a reviewed entry" {
  write_images sbx/shell=libshell@1.0.0 sbx/agent=none
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"Trivy found no package in sbx/agent; review it in the coverage file"* ]]

  cat >"$KIT/toolchain-coverage.toml" <<COVERAGE
[[unsupported]]
tool = "sbx/agent"
reason = "One vendor executable."
alternative = "Watch the vendor's advisories."
reviewed = $(days -1)
COVERAGE
  run scripts/toolchain-audit
  assert_success
  [[ "$output" = *"sbx/agent is not scanned: One vendor executable."* ]]

  # An entry for an image that does have packages hides nothing.
  edit "$KIT/toolchain-coverage.toml" 's|sbx/agent|sbx/shell|'
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"sbx/shell has an SBOM with packages; remove it from the coverage file"* ]]
}

@test "an image scan that did not complete blocks" {
  write_images sbx/shell=libshell@1.0.0
  TRIVY_DB_STATUS=1 run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"Trivy could not update its advisory database"* ]]

  TRIVY_STATUS=1 run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"Trivy did not complete on linux-"* ]]

  # A well-formed answer that read none of the packages is not a clean scan.
  printf '{"Results": []}\n' >"$BATS_TEST_TMPDIR/empty.json"
  TRIVY_OUTPUT="$BATS_TEST_TMPDIR/empty.json" run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"Trivy read 0 packages from linux-"*" and 1 were expected"* ]]

  printf 'not json\n' >"$BATS_TEST_TMPDIR/broken.json"
  TRIVY_OUTPUT="$BATS_TEST_TMPDIR/broken.json" run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"Trivy printed output this audit cannot read"* ]]

  mv "$PROJECT/bin/trivy" "$BATS_TEST_TMPDIR/trivy"
  PATH="$PROJECT/bin:/usr/bin:/bin" run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"cannot run trivy"* ]]
}

@test "Docker Hub is asked once a day, and an outage is tolerated for a week" {
  write_images sbx/shell=libbad@6.6.6
  run scripts/toolchain-audit
  assert_success
  # A fixing build turns up. Today's answer still counts.
  write_images 'sbx/shell=libbad@6.6.6>libbad@7.0.0'
  run scripts/toolchain-audit
  assert_success
  age_answers 2
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"FIXED IN sbx/shell@"*": libbad 6.6.6: CVE-libbad"* ]]

  mv "$BATS_TEST_TMPDIR/registry" "$BATS_TEST_TMPDIR/gone"
  age_answers 2
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"sbx/shell's builds: using the answer of"* ]]
  [[ "$output" = *"FIXED IN sbx/shell@"* ]]
  age_answers 8
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"sbx/shell: cannot read file://"* ]]
  [[ "$output" != *"using the answer of"* ]]
}

@test "--staged audits the staged image pins" {
  git init -q -b main
  write_images sbx/shell=libshell@1.0.0
  git add kits Makefile
  write_images 'sbx/shell=libbad@6.6.6,libextra@1.0.0'
  run scripts/toolchain-audit --staged
  assert_success
  [[ "$output" = *"sbx/shell@"*": scanned 1 packages"* ]]
  git add Makefile
  run scripts/toolchain-audit --staged
  assert_success
  [[ "$output" = *"sbx/shell@"*": scanned 2 packages"* ]]
  [ ! -e "$KIT/images" ]
}

@test "an action with a known advisory blocks, and an action must be pinned to a commit" {
  good=1111111111111111111111111111111111111111
  bad=6661111111111111111111111111111111111111
  workflow "- uses: actions/checkout@$good # v7" "- uses: ./local/action" "- uses: docker://alpine:3"
  run scripts/toolchain-audit
  assert_success
  [[ "$output" = *"workflows: scanned 1 pinned actions"* ]]

  workflow "- uses: actions/checkout@$good" "- name: Changed" "  uses: acme/changed/sub@$bad # v1"
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"VULNERABLE action: acme/changed $bad: CVE-changed"* ]]
  write_exception "$(days 20)" "$bad" CVE-changed workflows acme/changed
  run scripts/toolchain-audit
  assert_success
  [[ "$output" = *"excepted until"*"acme/changed $bad"* ]]

  workflow "- uses: actions/checkout@v7"
  run scripts/toolchain-audit
  assert_failure
  [[ "$output" = *"ci.yml: actions/checkout@v7 is not pinned to a full commit"* ]]
}
