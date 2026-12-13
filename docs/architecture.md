# Architecture

[Overview](../README.md) · [Security model](security-model.md) · [Verification](verification.md)

Copier creates an ordinary Git project. After rendering, the project owns its
tools, workflows and sandbox definitions. It only needs the template repository
again for a Copier update.

## From template to pull request

1. **Render.** [copier.yml](../copier.yml) selects files in
   [template/](../template/). Go adds tools, checks and Dependabot configuration.
   The workflow option adds a directory. No post-copy commands run.
2. **Create.** On the host, [make sandbox](../template/Makefile.jinja) passes a
   pinned agent image and the local kits to Docker Sandboxes. Docker builds
   the kit images. The agent gets a Git clone of the checked-out commit.
3. **Work.** The project kit configures Git signing, links the image's tools
   into the clone and runs the same setup command used on the host. A Git
   hook runs checks before each commit. The agent runs the full suite before
   handing off a branch.
4. **Review.** The host fetches into sandbox refs. The owner verifies and
   scans the outgoing commits, inspects the patches and publishes the reviewed
   commit by ID. No checkout of the agent's branch is needed.
5. **Merge.** A pull request starts [CI](../template/.github/workflows/ci.yml).
   The repository owner imports the [ruleset](../template/.github/rulesets/main.json)
   to require both jobs on the default branch.

## Where to make changes

| Rendered path | Responsibility |
| --- | --- |
| `Makefile` | Public commands, sandbox name, agent digest and tool environment |
| `kits/project/project.yaml` | Network addition, Git identity, signing and install commands |
| `kits/project/project.dockerfile` | Tool image built on the host from the kit directory |
| `kits/project/aqua.yaml` and checksums | Tool versions shared by host, CI and sandbox image |
| `kits/workflow/` | Optional agent instructions, five skills and four PRD commands |
| `scripts/` | Installation, checks and host review. Node and Python policy files apply when their manifests appear. |
| `.github/` | CI, dependency updates and ruleset to import |
| `AGENTS.md`, `CLAUDE.md` | Project-specific instructions and the Claude import |
| `.copier-answers.yml` | Template source, revision and answers for updates |

The workflow kit supplies commands inside the sandbox. PRDs created with
those commands live in the application's Git history. The baseline does not
require a PRD to commit or merge.

## Maintaining the template

The root Makefile tests the template. The rendered Makefile checks an
application. The root reuses the template's hook installer, Python tool
installer and scanners. Repository-specific tools include Copier and Bats.
Tests render all four combinations and exercise updates between local tags.

The [interactive diagram](../planning/scaffolding-boundaries.html) can be
opened locally. The [research handoff](../planning/scaffolding-reimagine-handoff.md)
records experiments and superseded proposals for historical reference.
