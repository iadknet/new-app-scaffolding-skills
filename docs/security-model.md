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
dependency scans, and `go.dev` in a Go project for the list of Go releases, and Docker's signing kit adds `api.github.com`. Outbound access remains available. Docker builds kit images
on the host outside the sandbox proxy, so review kit changes before creation.

## Supply-chain security

- **Pin images and tools.** Docker's shell, agent and signing kits and the
  tool image's base use image digests. Host setup, the sandbox build and CI share the aqua tool versions
  and committed checksums. aqua verifies release attestations where the registry
  defines them. The aqua installer also checks the downloaded archive's checksum.
- **Review dependency updates.** Dependabot proposes updates after a
  seven-day cooldown, grouped into one pull request per ecosystem. OSV-Scanner checks supported dependency files for known
  vulnerabilities.
- **Lock Python tools.** The skill scanner and Copier each have a committed
  `uv.lock`, resolved with a seven-day cutoff. Setup installs it unchanged from
  hashed wheels and never builds a source distribution. The managed Python's
  patch release and build are pinned, and uv checks its SHA-256. The locks cover
  Apple silicon Macs with macOS 14 or later, and Linux on both architectures.
- **Inventory the executables.** The audit lists the packages built into each
  pinned Go or Rust tool, from the release artifact for this computer's
  platform, after checking it against the committed checksum and without
  running it. The lists are derived data: they are built on first use, kept
  under `.tools/inventory` and never committed, so there is nothing to forge
  in a commit.
- **Audit the tools.** `make toolchain-audit` blocks every known vulnerability
  in the Python locks and every scan that did not complete. In an executable it
  blocks a finding that the newest eligible release fixes and reports the rest,
  which no upgrade can remove yet. It asks upstream for newer releases once a
  day, so an unchanged revision can start to fail. ShellCheck and
  Bats carry no dependency list and are [reported as unscanned](../template/kits/project/toolchain-coverage.toml). Exceptions live in one
  [policy file](../template/kits/project/toolchain-exceptions.toml), each for a
  single advisory, version and tool, with an owner and at most 30 days. [Audit](../template/scripts/lib/toolchain_audit.py)
- **Inventory and audit the images.** Trivy reads each pinned image from the
  registry, for this computer's architecture and without Docker, the first
  time the audit sees its digest. The audit keeps a reduced CycloneDX SBOM and
  scans it under the rule for executables, with newer builds taken from Docker
  Hub's tags. An image in which Trivy reads no package must be in the coverage
  file: the Claude Code, Codex and signing kits are. The project kit's own
  image holds only the pinned tools and the skill scanner, which are covered
  above, so it has no SBOM. Nothing covers what an agent kit downloads while
  Docker builds the sandbox. [Image inventory](../template/scripts/lib/image_inventory.py)
- **Audit the actions.** The audit refuses a workflow action that is not
  pinned to a full commit and asks OSV about each pinned commit.
- **Limit vulnerability exceptions.** The dependency audit rejects broad
  package overrides. Each OSV exception must include a vulnerability ID, a
  reason and an expiration date. [Dependency audit](../template/scripts/dependency-audit)
- **Limit CI permissions.** GitHub Actions are pinned to full commit SHAs. The
  generated workflow uses read-only permissions and disables credential
  persistence at checkout. The `actions-security` job audits action pins and
  workflow permissions with zizmor.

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
keys for usable credentials before starting work: `sbx secret ls` on the host,
then `ssh-add -l`, `git remote -v` and `git config --get-all credential.helper`
through `sbx exec <name>`.

Docker's agent kits request the Anthropic and OpenAI sign-ins stored on the
host, and the owner approves them when creating the sandbox. Docker's proxy
adds them to requests for those services. The agents hold placeholder tokens.

## Scanning and merge controls

| Stage | Checks |
| --- | --- |
| Local commit | The Git hook checks dependencies, shell scripts and workflows. It scans staged changes for secrets, staged skills for high or critical findings and the staged tool locks and inventories for known vulnerabilities. |
| Host review | `make sandbox-review` verifies each outgoing commit's signature and runs Gitleaks across the outgoing range, including commits later reverted. The owner reviews the patches and pushes the approved commit by ID. |
| GitHub | CI runs `make check`, audits Git history for secrets and audits workflow security. The supplied ruleset requires `check` and `actions-security` on the default branch after the owner imports it and verifies enforcement. |

`make sandbox-review` treats agent-created branch names as data and validates
the resulting Git ref before resolving it. [Review command](../template/Makefile.jinja) · [Review script](../template/scripts/sandbox-review)

The sandbox can bypass its local hook, so review from a trusted host checkout.
Inspect changes to kits, scripts, Makefiles and workflows carefully because
they control what runs on the host or in CI. Pushing exposes the outgoing
history to everyone with repository access before CI runs.

See [reporting instructions](../SECURITY.md) for suspected vulnerabilities.
