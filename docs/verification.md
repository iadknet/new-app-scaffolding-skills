# Verification

[Overview](../README.md) · [Contributing](../CONTRIBUTING.md) · [Security model](security-model.md)

| Command | Evidence |
| --- | --- |
| `make quality` | ShellCheck, actionlint, whitespace checks and a check for the current checkout's full path |
| `make check` | ShellCheck, actionlint, skill scans, policy and PRD tests, four project variants, hook acceptance and rejection, a cold installation, signed history review and a tagged Copier update |
| `RUN_SANDBOX_SIMULATION=1 make test-sandbox-simulation` | Real kit image builds, install commands in a disposable Docker container, throwaway SSH signing, hook rejection, Git fetch and review |
| `RUN_DOCKER_BOOTSTRAP_INTEGRATION=1 make test-docker-integration` | Standalone Docker skill smoke tests and vulnerability gate |

This repository's commit hook and CI run `make quality`. The scaffold and
generated projects share a path check that searches staged content, tracked
files and unignored new files for the current checkout's full path. This helps
catch accidental disclosures of usernames and local directory names. [Path check](../template/scripts/local-path-check)

The simulation uses a local SSH agent, a substitute container and a stub for
`sbx exec`. It cannot verify Docker's kit parser, daemon forwarding, network
policy, the real clone remote or GitHub enforcement.

## Before a release

Use a disposable project and follow its generated README. Record the OS, Git,
Docker and sbx versions, template revision and results. Never include tokens,
private keys or real secrets in the evidence.

1. Verify the dedicated signing socket, the lack of GitHub credentials and
   the forwarded key from two ordinary host shells. Stop if the key differs.
2. Check the sandbox starts with the requested kits. Run `make check` in
   the clone. For Go, initialize a module and exercise an actual test.
3. Commit on a branch, stop the sandbox and fetch. Confirm signature
   verification, patch review and an unchanged host checkout.
4. Publish a harmless reviewed branch to the disposable repository. Confirm
   both jobs run and a failing required job prevents a merge.

The [original clone experiment](../planning/scaffolding-reimagine-handoff.md#L466)
observed ignored files on the source mount.

## Live startup test

On December 14, 2026, the default project generated from `7d3329c` passed
a cold host `make setup`, `make check`, and the initial commit. Docker built
the kit and created the real clone-mode sandbox with the read-only source
mount and pre-commit hook. The sandbox showed the same dedicated signing key
from two host shells, one with `SSH_AUTH_SOCK` unset and one with it set to a
different socket path. `sbx run --name` reached the Claude Code prompt using
an existing sign-in, and `/exit` returned to the host shell.

Versions used were macOS 27.2.1 on Apple silicon, Git 2.54.0, Copier 9.19.1,
Docker Engine 29.10.1, Docker Sandboxes 0.56.0, and Claude Code 2.1.346.
