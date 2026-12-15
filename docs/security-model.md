# Security model

[Overview](../README.md) · [Architecture](architecture.md) · [Verification](verification.md)

Treat the coding agent and every fetched branch as untrusted. The owner
controls the host checkout, SSH agent, GitHub credentials and repository
settings. The generated README contains the setup procedure.

## Sandboxing and network access

[`make sandbox`](../template/Makefile.jinja) creates a Docker sandbox in
[clone mode](https://docs.docker.com/ai/sandboxes/usage/). The agent edits its
own Git clone. Docker also mounts the host checkout read-only at
`/run/sandbox/source`, so the agent can read ignored files, uncommitted changes
and Git configuration. Keep secrets and private work outside that directory.

The project kit adds `api.osv.dev` to Docker's default network policy for
dependency scans, and Docker's signing kit adds `api.github.com`. Outbound access remains available. Docker builds kit images
on the host outside the sandbox proxy, so review kit changes before creation.

## Supply-chain security

- **Pin images and tools.** Docker's shell, agent and signing kits and the
  tool image's base use image digests. Host setup, the sandbox build and CI share the aqua tool versions
  and committed checksums. aqua verifies release attestations where the registry
  defines them. The aqua installer also checks the downloaded archive's checksum.
- **Review dependency updates.** For Node and Python dependency roots, the
  policy requires a lockfile, a seven-day minimum package age and a matching
  Dependabot cooldown. Node projects must also use an exact package-manager
  version. OSV-Scanner checks supported dependency files for known
  vulnerabilities. The Python skill scanner's own version is pinned. Its
  dependencies are resolved at install time with a seven-day cutoff.
- **Limit vulnerability exceptions.** The dependency policy rejects broad
  package overrides. Each OSV exception must include a vulnerability ID, a
  reason and an expiration date. [Dependency policy check](../template/scripts/dependency-policy-check)
- **Limit CI permissions.** GitHub Actions are pinned to full commit SHAs. The
  generated workflow uses read-only permissions and disables credential
  persistence at checkout. `scripts/policy-check` checks action pins and
  workflow permissions. The `actions-security` job audits workflows with zizmor.

## Signing and credentials

Docker's `git-ssh-sign` kit signs commits through the host's
[forwarded SSH agent](https://docs.docker.com/ai/sandboxes/configuration/settings/).
The private key stays on the host. The kit requests the agent for Git
signatures only, and the sandbox can request them from every key the agent
holds. Docker Sandboxes forwards the agent of the shell that runs `sbx`, and
creates a sandbox even when that agent holds no key.

The check is on the host. Each checkout trusts one signing key, and
`make sandbox-review` rejects a commit signed by any other key or by none. A
valid signature confirms which key signed the commit. The owner still reviews
the patch.

The kit requests no GitHub token. The owner keeps publication credentials on
the host and checks sandbox secrets, credential helpers, remote URLs and SSH
keys for usable credentials before starting work.

Docker's agent kits request the Anthropic and OpenAI sign-ins stored on the
host, and the owner approves them when creating the sandbox. Docker's proxy
adds them to requests for those services. The agents hold placeholder tokens.

## Scanning and merge controls

| Stage | Checks |
| --- | --- |
| Local commit | The Git hook checks policy, dependencies, shell scripts and workflows. It scans staged changes for secrets and staged skills for high or critical findings. |
| Host review | `make sandbox-review` verifies each outgoing commit's signature and runs Gitleaks across the outgoing range, including commits later reverted. The owner reviews the patches and pushes the approved commit by ID. |
| GitHub | CI runs `make check`, audits Git history for secrets and audits workflow security. The supplied ruleset requires `check` and `actions-security` on the default branch after the owner imports it and verifies enforcement. |

`make sandbox-review` treats agent-created branch names as data and validates
the resulting Git ref before resolving it. [Review command](../template/Makefile.jinja) · [Review script](../template/scripts/sandbox-review)

The sandbox can bypass its local hook, so review from a trusted host checkout.
Inspect changes to kits, scripts, Makefiles and workflows carefully because
they control what runs on the host or in CI. Pushing exposes the outgoing
history to everyone with repository access before CI runs.

See [reporting instructions](../SECURITY.md) for suspected vulnerabilities.
