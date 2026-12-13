# Verification

[Overview](../README.md) · [Contributing](../CONTRIBUTING.md) · [Security model](security-model.md)

| Command | Evidence |
| --- | --- |
| `make check` | ShellCheck, actionlint, skill scans, policy and PRD tests, four project variants, hook acceptance and rejection, a cold installation, signed history review and a tagged Copier update |
| `RUN_SANDBOX_SIMULATION=1 make test-sandbox-simulation` | Real kit image builds, install commands in a disposable Docker container, throwaway SSH signing, hook rejection, Git fetch and review |
| `RUN_DOCKER_BOOTSTRAP_INTEGRATION=1 make test-docker-integration` | Standalone Docker skill smoke tests and vulnerability gate |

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
observed ignored files on the source mount. The fixed socket across sessions
still needs live verification. A passing simulation alone cannot establish it.
