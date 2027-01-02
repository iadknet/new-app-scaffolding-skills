# Verification

[Overview](../README.md) · [Contributing](../CONTRIBUTING.md) · [Security model](security-model.md)

| Command | Evidence |
| --- | --- |
| `make quality` | ShellCheck, actionlint, whitespace checks and a check for the current checkout's full path |
| `make check` | ShellCheck, actionlint, skill scans, both stacks, both agent choices, hook acceptance and rejection, a cold installation, refusal of stale or tampered tool locks, the toolchain audit, signed history review and a tagged Copier update |
| `RUN_SANDBOX_SIMULATION=1 make test-sandbox-simulation` | Real kit image builds, install commands in a disposable Docker container, throwaway SSH signing, hook rejection, Git fetch and review |
| `RUN_DOCKER_BOOTSTRAP_INTEGRATION=1 make test-docker-integration` | Standalone Docker skill smoke tests and vulnerability gate |

The audit's decisions are tested with canned OSV-Scanner answers, release
artifacts and release lists in `tests/toolchain-audit.bats` and
`tests/toolchain-inventory.bats`. `tests/image-inventory.bats` does the same
for the image SBOMs and the workflow actions, with a stand-in Trivy and a
registry made of files. No test runs the pinned Trivy or reads Docker Hub:
`make check` does, on the real pins, when `.tools/inventory` is empty. Two contract tests there run the pinned
OSV-Scanner on real executables and packages; keep them when upgrading it.
`make check` also queries OSV, so a newly
published advisory can fail an unchanged revision.

This repository's commit hook and CI run `make quality`. The scaffold and
generated projects share a path check that searches staged content, tracked
files and unignored new files for the current checkout's full path. This helps
catch accidental disclosures of usernames and local directory names. [Path check](../template/scripts/local-path-check)

The simulation uses a local SSH agent, a substitute container and a stub for
`sbx exec`. It sets up signing itself in place of Docker's signing kit. It
cannot verify Docker's kit parser, its shell, agent and signing kits, daemon
forwarding, network policy, the real clone remote or GitHub enforcement.

## Before a release

Do this when a release changes the sandbox commands, the kit or the review
script, which CI cannot exercise. Use a disposable project and follow its generated README. Record the OS, Git,
Docker and sbx versions, template revision and results. Never include tokens,
private keys or real secrets in the evidence.

1. Verify the lack of GitHub credentials and that the sandbox lists the
   signing key the checkout trusts. Stop if the key differs. The
   [security model](security-model.md#signing-and-credentials) lists the commands.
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

## Shell and agent kit test

On December 14, 2026, two projects were rendered from the working tree with
the workflow kit, one per `agents` answer. For each, the generated
`make sandbox` created a clone-mode sandbox on Docker's shell kit. The
project kit's setup ran, both agents and the PRD commands were on the shell's
path, and the workflow kit's context was in each agent's instruction file.
`sbx run --name` opened bash in the clone. The workflow skills and a passing
`make check` in the clone were seen in earlier sandboxes created by hand with
the same kits.

Docker's kits set Claude Code and Codex to run without permission prompts and
Pi to trust the project. Docker Sandboxes refused the Claude Code and Pi kits
together because both declare the Anthropic credential.

Without a terminal, `sbx create` injected no credentials and the agents were
signed out. With a terminal it asked to approve them, with "No" as the default
answer. After "Approve all", Claude Code and Pi each answered a prompt from
inside their sandbox, and creating a sandbox with the same kits again did not
ask. Codex was refused with a 401 in both sandboxes and in one created from
Docker's own Codex kit, so the stored OpenAI sign-in was at fault. No Codex
session was tested.

Versions used were Docker Sandboxes 0.56.0, Claude Code 2.1.346, Codex CLI
0.177.4 and Pi 1.10.0.

## Signing kit test

On December 14, 2026, a project rendered from the working tree was created
with `make sandbox`, with Docker's `git-ssh-sign` kit 1.0.4 in place of the
project kit's own signing commands. A throwaway key was loaded into the macOS
SSH agent. The sandbox listed that key, its clone had the `origin` remote the
kit needs to sign, and a commit there ran the pre-commit hook and was signed.
On the host, `make sandbox-fetch` and `make sandbox-review` verified the
commit against the key the checkout trusted. No run tested a key the checkout
did not trust, an agent holding several keys or 1Password's agent.

## Single kit test

On December 15, 2026, with sbx v0.56.0 on macOS, a default project rendered
from commit `70c33c5` passed `make setup` and `make check`, and `make sandbox`
created its sandbox from the shell, agent and signing kits and the project
kit alone. The sandbox listed the throwaway key, `claude` and `codex` were on
the login shell's path, and `make check` passed in the clone without Node.js.
A commit there was signed. On the host, `make sandbox-fetch` and
`make sandbox-review` verified it and left the checkout on `main`. No agent
session and no Pi or Go project was run.
