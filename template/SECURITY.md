# Security Policy

## Reporting a vulnerability

Do not open a public issue for a suspected vulnerability. Use GitHub's private
vulnerability reporting for this repository, or contact the maintainers through
an already-established private channel.

## How this project is protected

- **Sandbox.** The coding agent runs in a Docker sandbox on its own clone. It
  holds no GitHub credential and cannot push. Its commits are signed with a
  key that GitHub accepts for signing only.
- **Review.** The agent's work reaches the owner as a fetched branch. The
  owner reviews the diff before checking it out or pushing it.
- **CI.** The `main` ruleset in `.github/rulesets/main.json` makes the CI jobs
  required. CI runs `make check`, a Gitleaks scan of the whole history, and an
  offline zizmor audit of the workflows.
- **Pinned tools.** Every tool is pinned in `kits/project/`. aqua enforces a
  committed checksum for each download and verifies release attestations where
  the registry defines them. GitHub Actions are pinned to full commit SHAs and
  workflows get read-only permissions; `scripts/policy-check` enforces both.
- **Commit hook.** `make project-precommit` checks policy, dependencies,
  shell scripts and workflows, staged secrets, and every skill in the
  repository. The skill scanner uses deterministic analysis only and blocks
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
