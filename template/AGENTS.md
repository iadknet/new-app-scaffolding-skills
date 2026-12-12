# Agent rules

You work in a Docker sandbox (`sbx`), on your own clone of this repository.
Nothing you do reaches the owner's checkout until they fetch your branch.

- Work on a branch, not on `main`, and commit in small steps.
- Do not push. The sandbox holds no GitHub credential; the owner fetches your
  branch, reviews the diff and pushes.
- Commits are signed through a forwarded key that can only sign. Leave Git's
  signing settings alone.
- The pre-commit hook runs `make project-precommit`. When it refuses a commit,
  fix the cause. Do not pass `--no-verify`.
- Run `make check` before you say the work is done.
- The tools are pinned in `kits/project/`. To change a pin, edit it there, run
  `make update-checksums`, and say so in the commit message: the change reaches
  sandboxes created afterwards.
- Changes under `kits/`, `.github/`, `scripts/` and the `Makefile` decide what
  runs on the owner's machine and in CI. Keep them small and explain each one
  in its commit message.
