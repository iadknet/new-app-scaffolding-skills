# Secure Agentic Project Scaffolding

[![Tests](https://github.com/iadknet/new-app-scaffolding-skills/actions/workflows/test.yml/badge.svg?branch=main)](https://github.com/iadknet/new-app-scaffolding-skills/actions/workflows/test.yml?query=branch%3Amain)
[![License: MIT](https://img.shields.io/github/license/iadknet/new-app-scaffolding-skills)](LICENSE)

Start a project where a coding agent can write, test and commit code in a
[Docker sandbox](https://docs.docker.com/ai/sandboxes/). You fetch the
agent's branch, review the outgoing commits and decide what to publish.

One [Copier](https://copier.readthedocs.io/) template provides pinned tools,
SSH commit signing, dependency and secret scanning, and GitHub Actions CI.
Choose Go or a language-neutral starting point. Add a planning workflow
if you want explicit approval before implementation.

## Create a project

Install Git and Copier. To use the generated workflow you'll also need Make,
OpenSSH, [aqua](https://aquaproj.github.io/docs/install/), Docker Desktop,
`sbx`, a Docker account and access to the selected coding agent.

```sh
copier copy --vcs-ref major-refactor gh:iadknet/new-app-scaffolding-skills my-project
cd my-project
```

Use this branch until the first Copier release, `v0.2.0`. The earlier
`v0.1.0` tag contains shell initializers. Once released, omit
`--vcs-ref major-refactor` to use the latest tag. Copier needs no `--trust`.

| Question | What to choose |
| --- | --- |
| `project_name` | The title of the project README and sandbox kit |
| `stack` | `none` for shared checks only, or `go` for Go, formatting, lint, tests and module updates |
| `workflow_kit` | Choose yes for a product requirements document (PRD) workflow with creation, approval, staged implementation, final review and archival. Choose no for an open-ended workflow. |

**Continue in the new project's README.** It walks you through the first
commit, GitHub setup, signing, sandbox creation and your first pull request.

> **Before starting a sandbox, keep secrets outside the project directory.**
> Clone mode lets the agent read the host checkout, including ignored files
> and uncommitted changes. Keeping publication under your control also
> requires a dedicated signing agent and no GitHub credentials in the sandbox.

## How it works

```text
Copier → project on your host → sandbox clone → signed commits
              ↑                                     │
              └────────── fetch and review ──────────┘
              │
              └── owner pushes reviewed commit → pull request → CI → main
```

- [Architecture](docs/architecture.md) explains the components, the two
  kits and where to make changes.
- [Security model](docs/security-model.md) describes what the agent can read,
  what the owner must configure and what CI enforces.
- [Verification](docs/verification.md) lists automated coverage and checks
  that require a real sandbox.
- [Contributing](CONTRIBUTING.md) covers development setup and testing.
  [Releasing](RELEASING.md) covers versioning and publication.

## Standalone skills

These are independent of the generated project. Copy the individual skill
folder into your agent's skills directory to use it.

- [Docker bootstrap](skills/docker-bootstrap/SKILL.md) adds a Dockerfile,
  Compose configuration and a Trivy check to an existing application.
  It uses Docker Compose v2 and the Minimus plugin.
- [Go skills](skills/go/) cover style, testing, concurrency, security and
  other Go practices. Choosing the Go stack installs tools only.

[Support](SUPPORT.md) · [Report a vulnerability](SECURITY.md) · [MIT license](LICENSE)
