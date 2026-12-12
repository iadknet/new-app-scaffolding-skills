# Secure Agentic Project Scaffolding

[![Tests](https://github.com/iadknet/new-app-scaffolding-skills/actions/workflows/test.yml/badge.svg?branch=main)](https://github.com/iadknet/new-app-scaffolding-skills/actions/workflows/test.yml?query=branch%3Amain)
[![License: MIT](https://img.shields.io/github/license/iadknet/new-app-scaffolding-skills)](LICENSE)

Scaffolding for starting new agentic coding projects in a security-focused
manner. This repository is one [Copier](https://copier.readthedocs.io/)
template. A project rendered from it is built by a coding agent inside a
[Docker sandbox](https://docs.docker.com/ai/sandboxes/) (`sbx`):

- The agent works on its own clone, with pinned tools from an image.
- It signs its commits with a key that can only sign.
- It holds no GitHub credential, so it cannot push. Its work leaves the
  sandbox only when the owner fetches the branch, reviews the diff and pushes.
- CI, required on `main` by a ruleset, runs the same checks the agent's commit
  hook runs.

The design and its proofs are in
[`planning/scaffolding-reimagine-handoff.md`](planning/scaffolding-reimagine-handoff.md);
[`planning/scaffolding-boundaries.html`](planning/scaffolding-boundaries.html)
shows where each part lives.

## Create a project

You need Git, Make, Copier, Docker Desktop and `sbx`.

```sh
copier copy gh:iadknet/new-app-scaffolding-skills my-project
cd my-project
git init -b main && git add -A && git commit -m "chore: scaffold project"
```

Then follow the project's own README, the signing key first, before you run
`make sandbox`: without that step a sandbox may be handed your everyday SSH
keys.

Copier renders the latest release tag. The template starts with `v0.2.0`;
`v0.1.0` is the earlier shell-script design and cannot be rendered. Until
`v0.2.0` is tagged, add `--vcs-ref <branch>`.

The template has no tasks, migrations or Jinja extensions, so Copier never
asks for `--trust`. It asks three questions:

| Question | Answers | Effect |
| --- | --- | --- |
| `project_name` | text | README title and the project kit's display name |
| `stack` | `none`, `go` | `go` adds Go and golangci-lint to the pinned tools, with Go checks in `make check` |
| `workflow_kit` | yes, no | adds `kits/workflow`: five PRD workflow skills and the PRD commands, for the sandbox only |

The rendered project's own README covers host setup, the signing key, the
`main` ruleset, fetch and review, and the pins that are bumped by hand. Take a
newer template release into a project with `copier update`.

## What a rendered project holds

| Path | Holds |
| --- | --- |
| `Makefile` | `setup`, `check`, `sandbox`, `sandbox-fetch`, `sandbox-review` |
| `kits/project/` | The project kit: tool image, install hook that runs `make setup` in the clone, commit signing. Also the one pin list, `aqua.yaml` with its checksums, read by the image build, `make setup` and CI |
| `kits/workflow/` | Optional. The workflow skills and PRD commands, delivered to the agent by `sbx` |
| `scripts/` | The checks. `scripts/pre-commit-hook` is a plain Git hook that calls `make project-precommit`; the skill scanner is one line of `scripts/project-precommit` |
| `.github/` | CI, Dependabot, and the `main` ruleset file |
| `AGENTS.md`, `SECURITY.md`, `README.md` | Agent rules, the security policy, and the owner's steps |

## Repository layout

- `copier.yml` holds the questions; `template/` is what Copier renders.
- `skills/docker-bootstrap/` is a separate agent skill that adds a
  production-parity Dockerfile, a canonical `compose.yaml` and a Trivy gate to
  an existing application. Copy the folder into your agent's skills directory
  to use it. It needs Docker with Compose v2 and the Minimus plugin.
- `skills/go-project-scaffold/assets/project-skills/` holds ten Go skills kept
  from the earlier scaffold. The template does not render them.
- `tests/` renders all four answer sets and runs each one's `make setup` and
  `make check`, a commit through the hook, and a commit the skill scanner
  must refuse.

## Development

```sh
brew install aqua   # or https://aquaproj.github.io/docs/install/
make setup          # pinned tools, the skill scanner, Copier, and the Git hook
make check          # ShellCheck, actionlint, all tests, the skill scanner
```

`make check` needs network access the first time, for the tools of the Go
answer sets. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Releases

Projects update from Git tags, so releases are stable Semantic Versioning
tags. See [RELEASING.md](RELEASING.md).

## Contributing and support

See [CONTRIBUTING.md](CONTRIBUTING.md), [SUPPORT.md](SUPPORT.md) and
[SECURITY.md](SECURITY.md).

## License

[MIT](LICENSE)
