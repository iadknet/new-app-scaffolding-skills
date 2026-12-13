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
  credentials and forwarding only a dedicated signing key. Follow the
  [host setup](README.md#host-setup) and verify the actual forwarded key.
- **Review.** Verify signatures, scan outgoing history and review each patch
  before publishing the exact reviewed commit. CI runs after publication.
- **CI.** Import `.github/rulesets/main.json` to require the CI jobs on the
  default branch. Confirm enforcement in GitHub settings.
- **Pinned tools.** Tool versions live in `kits/project/`. aqua enforces a
  committed checksum for each download and verifies release attestations where
  the registry defines them. GitHub Actions are pinned to full commit SHAs and
  workflows get read-only permissions; `scripts/policy-check` enforces both.
- **Commit hook.** `make project-precommit` checks policy, dependencies,
  shell scripts and workflows, staged secrets, and staged skills in
  `skills/`, `.agents/skills/`, `.claude/skills/` and `kits/workflow/skills/`. The skill scanner uses deterministic analysis only and blocks
  HIGH and CRITICAL findings. The hook is an early warning; review and CI are
  the enforcement.

## Dependency policy

Once a Node or Python manifest is added, `make check` requires a committed
lockfile, an exact package-manager version, a seven-day minimum package age,
and a matching seven-day Dependabot cooldown, for each dependency root.

- Use HTTPS registries and one authoritative source for each package namespace.
- Pin direct Git or URL dependencies to immutable commits.
- An urgent security fix may bypass the age gate only for a specific reviewed
  package and version. Record the reason in the pull request.

`scripts/dependency-audit` uses OSV-Scanner to block known vulnerabilities in
supported lockfiles. OSV's online service receives package metadata and file
hashes, not project source. If an exception is necessary, put an
`IgnoredVulns` entry in the adjacent `osv-scanner.toml` with its vulnerability
ID, reason, and `ignoreUntil` date.
