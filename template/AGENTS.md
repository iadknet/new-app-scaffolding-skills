# Agent rules

You work in a Docker sandbox (`sbx`), on your own clone of this repository.
Work only in the clone. Do not read private files from the host source mount.

- Work on a branch, not on `main`, and commit in small steps.
- Do not push or request GitHub credentials. The owner reviews and publishes.
- Use the forwarded signing key for commits only. Leave Git's
  signing settings alone.
- The pre-commit hook runs `make project-precommit`. When it refuses a commit,
  fix the cause. Do not pass `--no-verify`.
- Run `make check` before you say the work is done.
- The pinned tools are in `.tools/aqua/bin`. `make` targets find them. To run
  one by hand, set this once per shell, from the repository root:
  `export AQUA_CONFIG="$PWD/kits/project/aqua.yaml" AQUA_ROOT_DIR="$PWD/.tools/aqua" PATH="$PWD/.tools/aqua/bin:$PATH"`
- The tools are pinned in `kits/project/`. To change a pin, edit it there, run
  `make update-checksums`, commit, and say so in the commit message. Do not
  expect the new version in this sandbox: its tools come from the image it was
  created with, so the change takes effect in a sandbox created afterwards.
- Do not add to `kits/project/toolchain-exceptions.toml`. Report the finding to
  the owner, who reviews it and writes the exception.
- Changes under `kits/`, `.github/`, `scripts/` and the `Makefile` decide what
  runs on the owner's machine and in CI. Keep them small and explain each one
  in its commit message.
