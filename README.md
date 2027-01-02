# Project scaffold for AI coding in Docker Sandboxes

[![Tests](https://github.com/iadknet/new-app-scaffolding-skills/actions/workflows/test.yml/badge.svg?branch=main)](https://github.com/iadknet/new-app-scaffolding-skills/actions/workflows/test.yml?query=branch%3Amain)
[![License: MIT](https://img.shields.io/github/license/iadknet/new-app-scaffolding-skills)](LICENSE)

Create a project where a coding agent works in its own Git clone in a Docker
sandbox. You fetch and review its signed commits on your computer before
pushing to GitHub.

[Copier](https://copier.readthedocs.io/) generates the sandbox configuration,
pinned tools, a pre-commit hook, commit review commands, and GitHub Actions checks
with a ruleset you can import. Choose a language-neutral project or add Go
support. The sandbox
opens in a shell with Codex and either Claude Code or Pi installed.

[Create a project](#create-a-project) · [Make commands](#make-commands) · [Architecture](#architecture) · [Security practices and tools](#security-practices-and-tools) · [Repository layout](#repository-layout)

[Pre-commit hook](#pre-commit-hook) · [CI](#continuous-integration-ci) · [Application dependencies](#application-dependencies) · [Tooling dependencies](#tooling-dependencies)

## Create a project

### 1. Install tools on your computer

Use an Apple silicon Mac with macOS 14 or later, or Linux. The locked skill
scanner has no safe packages for Intel Macs, so `make setup` fails there.

On a Mac with Homebrew, install the tools below. If `make` is
missing, run `xcode-select --install`. [Homebrew](https://brew.sh/)

```sh
brew install git copier aqua gh
brew install --cask docker-desktop
brew trust docker/tap
brew install docker/tap/sbx
```

For your first Docker Sandboxes sign-in, run `sbx login`.

### 2. Generate the project

Run these commands from the parent directory where you want to create
`my-project`.

```sh
copier copy --vcs-ref main gh:iadknet/new-app-scaffolding-skills my-project && cd my-project
```

Accept the defaults for a language-neutral project with Claude Code and Codex,
or select Go, or Pi in place of Claude Code, at the prompts.

### 3. Make the initial commit

The sandbox starts from this commit. Keep secrets outside the project directory
on your computer. The sandbox can read even ignored files there.

```sh
git init -b main && git add -A && git commit -m "chore: scaffold project"
```

### 4. Create the sandbox and start an agent

Load your signing key into your SSH agent first. For first-time setup, see
**Signing key** in `my-project/README.md`. [README template](template/README.md.jinja)

Create the sandbox once. Use an unused name in place of `my-project` if needed.
Choose **Approve all** when Docker Sandboxes asks about the kit's credentials,
so the agents start signed in.

```sh
make sandbox SANDBOX=my-project
```

Open a shell in the sandbox with the same name, then start `claude` (or `pi`) or `codex`.

```sh
sbx run --name my-project
```

## Architecture

The generated project owns its tools, sandbox definitions and GitHub workflows.
The project kit supplies the tools and sets up the pre-commit hook in the
sandbox. Docker's signing kit sets up signed commits.

```text
This repository (copier.yml + template/)
  |
  | copier copy
  v
Generated project on your computer
  |-- Makefile + scripts/   Setup, checks and commit review
  |-- kits/project/         Tool pins, Docker image and Git setup
  |-- .github/              CI, Dependabot and a ruleset
  |
  | make sandbox (pinned shell and agent kits + local kits)
  v
Docker sandbox
  |-- Shell with two agents Claude Code or Pi, and Codex
  |-- Writable Git clone    Agent edits, tests and commits here
  `-- Original checkout     /run/sandbox/source (read-only)
```

Fetch the agent's Git commits to your computer and check the outgoing history
before you publish it to GitHub.

```text
Docker sandbox       Your computer                     GitHub
--------------       -------------                     ------
Signed branch -----> Fetch into refs/sandboxes/
                         |
                         v
                     Verify, scan and review
                         |
                         +-- Owner pushes commit ----> Pull request
                                                           |
                                                           v
                                                   check + actions-security
```

See [Architecture](docs/architecture.md) for how the kits are built and where
to change the generated project.

## Security practices and tools

### Sandboxing and credential isolation

- **Docker Sandboxes (`sbx`)** gives the agent a separate Git clone. The agent
  can still read ignored files, uncommitted changes and Git configuration from
  the checkout on your computer. Keep secrets outside the checkout. [Docker clone mode](https://docs.docker.com/ai/sandboxes/usage/#clone-mode)
- **Network policy** allows outbound access under Docker's policy. The project
  kit adds `api.osv.dev` for dependency scans, and `go.dev` in a Go project,
  and Docker's signing kit adds
  `api.github.com`. Kit images build on your computer
  outside the sandbox proxy, so review kit changes before building them. [Network and sandbox details](docs/security-model.md#sandboxing-and-network-access)
- **OpenSSH and Git signing.** Docker's `git-ssh-sign` kit signs commits
  through the SSH agent on your computer. The private key stays there. Review
  accepts only commits signed by the key your checkout trusts. Keep GitHub
  credentials on your computer so you control publication. [Signing and credential setup](docs/security-model.md#signing-and-credentials)

### Pre-commit hook

Run `make setup` from the generated project directory on your computer to
install the pinned tools and the Git pre-commit hook. When `make sandbox`
creates the sandbox, the project kit runs `make setup` inside the sandbox
clone. Before each commit, the hook runs `make project-precommit`.

- **Known vulnerabilities.** **OSV-Scanner** scans dependencies when it finds a
  supported dependency file. The toolchain audit scans the staged lock of the
  skill scanner and the tools and images that the staged files pin.
- **Script and workflow quality.** **ShellCheck** and **actionlint** check shell
  scripts and GitHub workflows. `git diff --check` checks both staged and
  unstaged changes for whitespace errors.
- **Staged secrets and skills.** **Gitleaks** scans staged changes for secrets.
  **Cisco AI Skill Scanner** scans the staged versions of project skills and
  blocks high or critical findings.
- **Local paths.** The hook checks staged content, tracked files and unignored
  new files for the checkout's full path. This helps keep usernames and
  machine-specific folder names out of commits.

The sandbox can bypass its local hook. Review the fetched commits from your
original checkout before pushing. [Pre-commit checks](template/scripts/project-precommit)

### Review before pushing

`make sandbox-fetch` fetches branches without checking them out.
`make sandbox-review` verifies each outgoing signature with Git, runs
**Gitleaks** across the full outgoing commit range, and shows each patch and
the combined diff. The scan covers intermediate commits, including changes
later reverted. Review the patches and push the exact commit you approved.
GitHub checks run after publication.
[Commit review script](template/scripts/sandbox-review)

### Continuous integration (CI)

**GitHub Actions** runs two jobs on pull requests and pushes to `main`.

| Job | What it runs |
| --- | --- |
| `check` | `make setup` installs the pinned tools. `make check` runs quality, project skill, dependency and toolchain checks. For a Go module with packages, it also checks formatting and lint with **golangci-lint** and runs `go test`. `make audit` scans Git history with **Gitleaks**. |
| `actions-security` | **zizmor** audits GitHub workflows for security issues. |

The workflow uses read-only permissions and disables credential persistence at
checkout. The supplied **GitHub ruleset** requires both jobs on the default
branch once an owner imports it and confirms enforcement. Availability depends
on the plan and repository visibility. [CI workflow](template/.github/workflows/ci.yml) · [Ruleset availability](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets)

### Supply-chain security

#### Application dependencies

- **Go.** The Go option configures **Dependabot** to propose module updates
  with a seven-day cooldown, grouped into one pull request a week.
- **Known vulnerabilities.** **OSV-Scanner** checks supported dependency
  files. Each exception needs a vulnerability ID, a reason and an expiration
  date. [OSV exception policy](template/SECURITY.md#dependency-policy)

#### Tooling dependencies

- **CLI tools.** Setup on your computer, kit builds and CI share the same
  **aqua** pins and committed checksums. aqua verifies release attestations
  where its registry defines them. The kit build and CI also verify the aqua
  release archive against a pinned SHA-256 checksum. [Tool pins](template/kits/project/aqua.yaml.jinja)
- **Dependencies inside the tools.** `make toolchain-audit` lists the packages
  built into each pinned Go or Rust executable and checks them against OSV. It
  reads the list from the checksum-verified release the first time it sees a
  pin and keeps it under `.tools/inventory`; nothing generated is committed. A
  finding blocks when a newer release of the tool, at least seven days old, no
  longer has it. Other findings are reported on every run: no upgrade can fix
  them yet. ShellCheck and Bats cannot be scanned this way and are listed as
  such. [Coverage limits](template/kits/project/toolchain-coverage.toml)
- **Skill scanner.** **uv** installs Cisco AI Skill Scanner and its managed
  Python from a committed lock with SHA-256 hashes, from wheels only. Releases
  enter the lock after seven days. `make toolchain-audit` blocks every known
  vulnerability in the lock that has no dated exception. [Scanner lock](template/kits/project/skill-scanner/pyproject.toml) · [Exception policy](template/kits/project/toolchain-exceptions.toml)
- **Container images and workflow actions.** Docker's shell, agent and signing
  kits and the project kit's base image are pinned by digest. The first time
  the audit sees a digest, **Trivy** reads the image from the registry, without
  Docker, and a CycloneDX SBOM of it is kept under `.tools/inventory`. Later
  runs scan that SBOM, under the same rule as the tools: a finding blocks when
  a newer build of the image, at least seven days old, no longer has it. The
  Claude Code, Codex and signing kits hold no package Trivy can
  read and are listed as unscanned. GitHub Actions are pinned to full commit
  SHAs; the audit refuses any other reference and blocks a commit with a known
  advisory. **Dependabot** proposes action updates with a seven-day
  cooldown, grouped into one pull request a week.
  [Dependabot configuration](template/.github/dependabot.yml.jinja)

See the [Security model](docs/security-model.md) for which controls depend on
owner setup, and [Verification](docs/verification.md) for test coverage.

## Make commands

### In a generated project

| Command | Where to run it | What it does |
| --- | --- | --- |
| `make help` | Your computer or the sandbox | Lists the available project commands. Plain `make` does the same. |
| `make setup` | Your computer | Installs the pinned tools and Git pre-commit hook. The project kit also runs this command automatically in the sandbox. |
| `make check` | Your computer or the sandbox | Checks dependencies, the skill scanner's lock, shell scripts, workflows, local paths and skills. The Go option adds formatting, lint and tests once the module has packages. |
| `make project-precommit` | Your computer or the sandbox | Runs the Git pre-commit checks, including local paths and staged secret, skill and toolchain scans. |
| `make audit` | Your computer, the sandbox or CI | Scans Git history for secrets with Gitleaks. |
| `make sandbox` | Your computer | Builds the local kits and creates a named clone-mode sandbox. Open its shell separately with `sbx run --name "$SANDBOX"` and start an agent there. |
| `make sandbox-fetch` | Your computer | Fetches and lists sandbox branches without checking them out. Reuse the name from `make sandbox`. |
| `make sandbox-review BASE=origin/main BRANCH=docs/project-description` | Your computer | Verifies outgoing signatures, scans outgoing history and shows the patches and exact commit to review. Use the generated README’s branch prompt to enter a name from the agent. |
| `make toolchain-audit` | Your computer or the sandbox | Validates and scans the dependencies of the pinned tools, the skill scanner, the sandbox images and the workflow actions. |
| `make update-checksums` | Your computer | Regenerates the aqua checksum file after you change a tool pin. |
| `make update-python-tools` | Your computer | Refreshes the skill scanner's lock with releases at least seven days old. |

### In this scaffold repository

| Command | What it does |
| --- | --- |
| `make help` | Lists the template maintenance commands. Plain `make` does the same. |
| `make setup` | Installs the template development tools and Git pre-commit hook. |
| `make require-bats` | Checks that Bats is installed. Test targets use it as a prerequisite. |
| `make project-precommit` | Runs this repository's Git pre-commit checks. |
| `make quality` | Checks shell scripts, workflows, whitespace and accidental references to the local checkout path. |
| `make skill-check` | Scans the repository's agent skills. |
| `make skill-check-llm` | Runs the local skill scan with a configured LLM. |
| `make toolchain-audit` | Validates and scans the dependencies of the pinned tools, the skill scanner, Copier, the sandbox images and the workflow actions. |
| `make update-python-tools` | Refreshes both locks with releases at least seven days old. |
| `make check` | Runs quality checks, the test suite, the skill scan and the toolchain audit. |
| `make test` | Tests the template, including rendering and checking both stacks and both agent choices. |
| `RUN_DOCKER_BOOTSTRAP_INTEGRATION=1 make test-docker-integration` | Runs the standalone Docker skill integration tests. |
| `RUN_SANDBOX_SIMULATION=1 make test-sandbox-simulation` | Builds the kits and tests signing, the hook, fetch and review in a disposable Docker container. |

## Repository layout

| Source path | What it contains |
| --- | --- |
| [`copier.yml`](copier.yml) and [`template/`](template/) | Copier prompts and the files it renders into a new project. |
| [`template/Makefile.jinja`](template/Makefile.jinja) and [`template/scripts/`](template/scripts/) | Generated commands for setup, checks and reviewing sandbox branches. |
| [`template/kits/project/`](template/kits/project/) | Tool pins and checksums, the Dockerfile, and the sandbox setup configuration. |
| [`tools/copier/`](tools/copier/) | The locked Copier environment, used only in this repository. |
| [`template/.github/`](template/.github/) | The generated CI workflow, Dependabot settings and the ruleset to import. |
| [`skills/`](skills/) | Standalone Docker and Go skills for existing projects. |
| [`docs/`](docs/) and [`tests/`](tests/) | Architecture and security guides, template tests and sandbox simulation. |

## Standalone skills

Copy each skill you want into your agent's skills directory.

- [Docker bootstrap](skills/docker-bootstrap/SKILL.md) adds a Dockerfile,
  Compose configuration and a Trivy scan to an existing application. It uses
  Docker Compose v2 and the Minimus plugin.
- [Go skills](skills/go/) cover style, testing, concurrency and security.
  The Copier Go option installs Go tools separately.

[Contributing](CONTRIBUTING.md) · [Releasing](RELEASING.md) · [Support](SUPPORT.md) · [Report a vulnerability](SECURITY.md) · [MIT license](LICENSE)
