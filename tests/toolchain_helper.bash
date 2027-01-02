#!/usr/bin/env bash

# A kit with the real audit scripts and interpreter, and stand-ins for uv,
# OSV-Scanner, Trivy, the registry, the release downloads and the installed
# tools. No network. The audit builds its inventories and SBOMs in $CACHE.

setup_toolchain_project() {
  ROOT=$(repo_root)
  PROJECT="$BATS_TEST_TMPDIR/project"
  KIT="$PROJECT/kits/project"
  PYTHON="$ROOT/.tools/python/skill-scanner/bin/python"
  mkdir -p "$PROJECT/.tools/python" "$PROJECT/bin" "$KIT/skill-scanner"
  cp -R "$ROOT/template/scripts" "$PROJECT/scripts"
  cp "$ROOT/template/kits/project/toolchain-exceptions.toml" "$KIT/"
  printf '# Nothing is unsupported in this fixture.\n' >"$KIT/toolchain-coverage.toml"
  ln -s "$ROOT/.tools/python/skill-scanner" "$PROJECT/.tools/python/skill-scanner"
  printf '#!/bin/sh\nexit "${UV_STATUS:-0}"\n' >"$PROJECT/bin/uv"
  printf '#!/bin/sh\nexec "%s" -I "%s" "$@"\n' "$PYTHON" "$ROOT/tests/fixtures/toolchain/fake-osv-scanner.py" \
    >"$PROJECT/bin/osv-scanner"
  printf '#!/bin/sh\nexec "%s" -I "%s" "$@"\n' "$PYTHON" "$ROOT/tests/fixtures/toolchain/fake-trivy.py" \
    >"$PROJECT/bin/trivy"
  chmod +x "$PROJECT/bin/uv" "$PROJECT/bin/osv-scanner" "$PROJECT/bin/trivy"
  export PATH="$PROJECT/bin:$PATH" OSV_LOG="$BATS_TEST_TMPDIR/osv.log" TRIVY_LOG="$BATS_TEST_TMPDIR/trivy.log"
  export TRIVY_IMAGES="$BATS_TEST_TMPDIR/image-contents" IMAGE_REGISTRY_URL="file://$BATS_TEST_TMPDIR/registry"
  export TOOLCHAIN_DOWNLOAD_URL="file://$BATS_TEST_TMPDIR/downloads"
  CACHE="$PROJECT/.tools/inventory"
  # make exports the real tool directory; the fixture has its own.
  export AQUA_ROOT_DIR="$PROJECT/.tools/aqua"
  write_project 1.0.0
  write_pins
  cd "$PROJECT"
  write_images sbx/shell=libshell@1.0.0 base=libbase@1.0.0
  unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_PREFIX GH_TOKEN GITHUB_TOKEN
}

# write_project INNER_VERSION: the skill scanner's manifest and a lock with one
# transitive package.
write_project() {
  printf '[project]\nname = "x"\n[tool.uv]\nexclude-newer = "7 days"\nno-build = true\n' >"$KIT/skill-scanner/pyproject.toml"
  cat >"$KIT/skill-scanner/uv.lock" <<LOCK
version = 1
[options]
exclude-newer-span = "P7D"
[[package]]
name = "x"
version = "0"
source = { virtual = "." }
[[package]]
name = "inner"
version = "$1"
source = { registry = "https://pypi.org/simple" }
wheels = [{ url = "https://example.invalid/inner.whl", hash = "sha256:$(printf '%064d' 0)" }]
LOCK
}

# write_pins [NAME@VERSION=PACKAGES ...]: see tests/fixtures/toolchain/pins.py.
write_pins() {
  "$PYTHON" -I "$ROOT/tests/fixtures/toolchain/pins.py" "$KIT" "$PROJECT/.tools" "$BATS_TEST_TMPDIR/downloads" "$@"
}

# write_images [NAME=PACKAGES[>NEWER] ...]: pin these images and publish them.
# See tests/fixtures/toolchain/images.py.
write_images() {
  "$PYTHON" -I "$ROOT/tests/fixtures/toolchain/images.py" "$PROJECT" "$BATS_TEST_TMPDIR/registry" "$TRIVY_IMAGES" "$@"
}

# age_answers DAYS: make every remembered upstream answer that many days old.
age_answers() {
  find "$CACHE" -name upstream.json -exec "$PYTHON" -I -c '
import datetime, json, sys
for path in sys.argv[2:]:
    record = json.load(open(path))
    record["checked"] = (datetime.datetime.now(datetime.UTC) - datetime.timedelta(days=int(sys.argv[1]))).isoformat()
    json.dump(record, open(path, "w"))
' "$1" {} +
}

# days N: the UTC date N days from now.
days() {
  "$PYTHON" -c \
    'import datetime, sys; print(datetime.datetime.now(datetime.UTC).date() + datetime.timedelta(int(sys.argv[1])))' "$1"
}

# write_exception EXPIRES [VERSION [ID [TARGET [PACKAGE]]]]
write_exception() {
  cat >"$KIT/toolchain-exceptions.toml" <<POLICY
[[exceptions]]
id = "${3:-CVE-inner}"
target = "${4:-skill-scanner}"
package = "${5:-inner}"
version = "${2:-6.6.6}"
reason = "Not reachable"
owner = "Test Owner"
expires = $1
POLICY
}
