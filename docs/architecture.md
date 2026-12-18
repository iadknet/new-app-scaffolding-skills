# Architecture

[Overview](../README.md) · [Security model](security-model.md) · [Verification](verification.md)

Copier creates an ordinary Git project. After rendering, the project owns its
tools, workflows and sandbox definitions. It only needs the template repository
again for a Copier update.

## Component diagram

```text
Copier template
  |
  +-- renders --> Host checkout
                    |-- Makefile and scripts/
                    |-- kits/project/ (tool pins, image, setup)
                    +-- .github/ (CI, Dependabot, ruleset)
                    |
                    | make sandbox (builds kit images on the host)
                    v
                  Docker sandbox
                    |-- pinned shell kit with two agent kits and a signing kit
                    |-- project kit tools
                    |-- host checkout mounted read-only at /run/sandbox/source
                    +-- writable Git clone with a pre-commit hook
                          |
                          | signed commits fetched to refs/sandboxes/
                          v
                  Host review --> owner push --> GitHub PR
                                                   |-- check
                                                   +-- actions-security
```

## From template to pull request

1. **Render.** [copier.yml](../copier.yml) selects files in
   [template/](../template/). Go adds tools, checks and Dependabot configuration.
   The agents answer selects the
   agent kits in the Makefile. Copier runs no post-copy commands.
2. **Create.** On the host, [make sandbox](../template/Makefile.jinja) passes
   Docker's pinned shell kit, two agent kits, its signing kit and the local
   kits to Docker Sandboxes. The agent kits are Codex and either Claude Code
   or Pi, chosen when the project is rendered. Docker builds the local kit
   images.
   The session opens in a shell on a Git clone of the checked-out commit, and
   the owner starts an agent from it.
3. **Work.** Docker's signing kit configures Git signing. The project kit
   links the image's tools into the clone and runs the same setup command
   used on the host. A Git hook runs checks before each commit. The agent runs the full suite before
   handing off a branch.
4. **Review.** `make sandbox-fetch` fetches into `refs/sandboxes/` on the host.
   `make sandbox-review` verifies signatures, scans outgoing history and prints
   patches from the fetched refs. The owner publishes the reviewed commit by ID.
5. **Merge.** A pull request starts [CI](../template/.github/workflows/ci.yml).
   The repository owner imports the [ruleset](../template/.github/rulesets/main.json)
   to require both jobs on the default branch.

## Where to make changes

| Rendered path | Responsibility |
| --- | --- |
| `Makefile` | Public commands, sandbox name, Docker kit digests and tool environment |
| `kits/project/project.yaml` | Network addition and install command |
| `kits/project/project.dockerfile` | Tool image built on the host from the kit directory |
| `kits/project/aqua.yaml` and checksums | Tool versions shared by host, CI and sandbox image |
| `kits/project/skill-scanner/` | Locked Python environment of the skill scanner |
| `kits/project/toolchain-coverage.toml` | Reviewed list of tools and images that cannot be scanned |
| `kits/project/toolchain-exceptions.toml` | Reviewed, dated exceptions for findings in the development tools |
| `scripts/` | Installation, checks and host review. |
| `.github/` | CI, dependency updates and ruleset to import |
| `AGENTS.md`, `CLAUDE.md` | Project-specific instructions and the Claude import |
| `.copier-answers.yml` | Template source, revision and answers for updates |

The project kit uses uv to install the Python-based skill scanner from its own
locked project into `.tools/python/skill-scanner`, and links the command into
`.tools/bin`. `scripts/toolchain-audit` runs on that environment's Python.
The audit keeps the package lists of the pinned executables and the SBOMs of
the pinned images in `.tools/inventory`, built on first use and never committed. [Aqua tool pins](../template/kits/project/aqua.yaml.jinja) · [Skill scanner project](../template/kits/project/skill-scanner/pyproject.toml) · [Installer](../template/kits/project/install-python.sh)

## Maintaining the template

The root Makefile tests the template. The rendered Makefile checks an
application. The root reuses the template's hook installer, Python tool
installer and scanners. Repository-specific tools include Copier, locked in
[tools/copier](../tools/copier/pyproject.toml), and Bats.
Tests render both stacks and both agent
choices, and exercise updates between local tags.

The [interactive diagram](../planning/scaffolding-boundaries.html) can be
opened locally. The [research handoff](../planning/scaffolding-reimagine-handoff.md)
records experiments and superseded proposals for historical reference.
