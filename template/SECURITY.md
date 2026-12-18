# Security Policy

## Reporting a vulnerability

Do not open a public issue for a suspected vulnerability. Use GitHub's private
vulnerability reporting for this repository, or contact the maintainers through
an already-established private channel.

## How this project is protected

- **Sandbox.** Clone mode isolates edits. The host checkout remains readable
  at `/run/sandbox/source`, including ignored and uncommitted files. Keep
  secrets outside the project. Docker's default network policy allows outbound
  access and the host builds kit images outside the sandbox proxy.
- **Credentials.** Owner-only publication depends on withholding GitHub
  credentials. The sandbox can request Git signatures from the keys in your
  SSH agent. Follow the [signing key setup](README.md#signing-key) and trust
  only your signing key during review.
- **Review.** Verify signatures, scan outgoing history and review each patch
  before publishing the exact reviewed commit. CI runs after publication.
- **CI.** Import `.github/rulesets/main.json` to require the CI jobs on the
  default branch. Confirm enforcement in GitHub settings.
- **Pinned tools.** Tool versions live in `kits/project/`. aqua enforces a
  committed checksum for each download and verifies release attestations where
  the registry defines them. GitHub Actions are pinned to full commit SHAs and
  workflows get read-only permissions; the `actions-security` CI job checks both.
- **Commit hook.** See [Checks](README.md#checks) for hook coverage. The skill
  scanner uses deterministic analysis and blocks HIGH and CRITICAL findings in
  staged skills under `skills/`, `.agents/skills/` and `.claude/skills/`. The
  sandbox can bypass the hook. Review outgoing
  commits on the host and check CI before merging.

## Development tool policy

`make toolchain-audit` checks the development tools, the sandbox images and
the workflow actions for known vulnerabilities. It always fails when a scan
did not complete or when a lock does not match its manifest. It commits
nothing: what it derives from the pins is kept under `.tools/inventory`.

- **Skill scanner.** Every known vulnerability in its `uv.lock` blocks. Setup
  installs exactly the locked versions, from wheels whose SHA-256 the lock
  records. Fix a finding with `make update-python-tools` once a fixed release
  is seven days old.
- **Pinned executables.** The first time the audit sees a pin, it downloads
  that release, checks it against the committed checksum and lists the
  packages built into its executables, without running them. A finding blocks
  when the newest release of the tool that is at least seven days old no
  longer has it: upgrade the pin. The audit reports the other
  findings and lets the commit through, because no release fixes them yet.
  Set `TOOLCHAIN_AUDIT_VERBOSE=1` to list them. A reported finding can be
  serious; read the list before relying on a tool for untrusted input.
- **Sandbox images.** The first time the audit sees an image digest, Trivy
  reads that image from Docker Hub, for this computer's architecture and
  without Docker, and the audit keeps a CycloneDX SBOM of it. Later runs scan
  the SBOM. The rule is the same: a finding blocks when a newer build of the
  image, pushed at least seven days ago, no longer has it, and is reported
  otherwise. Most reported findings are in Debian packages that have
  no fixed version yet.
- **Workflow actions.** Every action must be pinned to a full commit. OSV is
  asked about each commit, and a known advisory blocks.
- **Not scanned.** `kits/project/toolchain-coverage.toml` names the tools and
  images in which no package can be read, with what protects them instead.
  What an agent kit downloads while Docker builds the sandbox, such as the
  agent itself, is not in any SBOM.

A blocking finding that you have reviewed can get an entry in
`kits/project/toolchain-exceptions.toml`. An entry covers one advisory in one
version of one package of one tool or image, names its owner and lasts at most
30 days. For an action, the target is `workflows` and the version is the commit.
It has no effect on the application's dependencies.

Once a day the audit asks GitHub and Docker Hub for newer releases and builds.
So a commit or a CI run can start to fail without a change of yours: a release
that fixes a finding turned seven days old. Upgrade the pin, or write an
exception. When upstream cannot be reached, the last answer counts for a week;
after that, or for a new pin, the audit fails.

## Dependency policy

- Use HTTPS registries and one authoritative source for each package namespace.
- Pin direct Git or URL dependencies to immutable commits.

`scripts/dependency-audit` uses OSV-Scanner to block known vulnerabilities in
supported lockfiles of the application. OSV's online service receives package metadata and file
hashes, not project source. If an exception is necessary, put an
`IgnoredVulns` entry in the adjacent `osv-scanner.toml` with its vulnerability
ID, reason, and `ignoreUntil` date.
