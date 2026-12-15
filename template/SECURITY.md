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
  workflows get read-only permissions; `scripts/policy-check` enforces both.
- **Commit hook.** See [Checks](README.md#checks) for hook coverage. The skill
  scanner uses deterministic analysis and blocks HIGH and CRITICAL findings in
  staged skills under `skills/`, `.agents/skills/`, `.claude/skills/` and
  `kits/workflow/skills/`. The sandbox can bypass the hook. Review outgoing
  commits on the host and check CI before merging.

## Dependency policy

For each Node or Python dependency root, `make check` requires a lockfile, a
seven-day minimum package age, and a matching seven-day Dependabot cooldown.
Node projects must also use an exact package-manager version.

- Use HTTPS registries and one authoritative source for each package namespace.
- Pin direct Git or URL dependencies to immutable commits.
- An urgent security fix may bypass the age gate only for a specific reviewed
  package and version. Record the reason in the pull request.

`scripts/dependency-audit` uses OSV-Scanner to block known vulnerabilities in
supported lockfiles. OSV's online service receives package metadata and file
hashes, not project source. If an exception is necessary, put an
`IgnoredVulns` entry in the adjacent `osv-scanner.toml` with its vulnerability
ID, reason, and `ignoreUntil` date.
