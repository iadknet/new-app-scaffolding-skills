# Contributing

Read the [architecture](docs/architecture.md) and [security model](docs/security-model.md)
before changing a sandbox boundary. Keep the template small and task-free.

## Local development

Install Git, Make, OpenSSH and [aqua](https://aquaproj.github.io/docs/install/)
(`brew install aqua` on macOS). Run from the repository root:

```sh
make setup
make check
```

Setup installs the hook, pinned tools, scanner and Copier. It refuses to
replace an existing pre-commit hook or to use a shared hooks directory. Move
your hook aside first, and put its checks in `scripts/project-precommit`.

Checks need network access for the isolated tool installation. Run
`make quality` for a quick lint pass. The [verification guide](docs/verification.md)
covers the optional local Docker tests and live sandbox checks. CI runs
both Docker suites on pull requests.

## Optional LLM skill scan

Run `make skill-check-llm` for a second opinion on the skills in your local
checkout. The regular `make check`, commit hook and CI use deterministic
analysis. With Ollama running and a model already downloaded, set the model
to an installed name from `ollama list`:

```sh
SKILL_SCANNER_LLM_MODEL=ollama/llama3 make skill-check-llm
```

Ollama runs the model on your machine. A hosted provider can receive skill
contents, including untracked local skills. The LLM adds per-skill analysis.
Cross-skill warnings from the pinned scanner still require manual review.
See the [scanner's provider guide](https://cisco-ai-defense.github.io/docs/skill-scanner/llm-providers).

## Tool dependencies

`make toolchain-audit` scans the locks of the skill scanner and Copier and the
inventories of the pinned tools. Run `make update-python-tools` to refresh the
locks, then `make setup` and `make check`.

A tool is pinned in the root `aqua.yaml` and in the template's, and the two
must agree. After changing a pin, refresh both checksum files and run
`make setup`. The template's checksum file needs the
`stack` conditions around the Go entries: render a Go project, run
`make update-checksums` there and copy the entries back.

The images that generated projects pin are in `template/Makefile.jinja` and
`template/kits/project/project.dockerfile`. The audit reads a new digest from
Docker Hub on its next run and needs no Docker for it.

The audit keeps what it derives from the pins under `.tools/inventory`, and
asks upstream for newer releases and builds once a day. Remove that folder to
make it start over. Docker Hub allows about 100 anonymous requests an hour;
one cold run uses about 20.

Two pins travel with others. `aqua_version` in the test workflow must equal
the version in `install-aqua`, because the audit on Linux checks the installed
aqua. And uv embeds the list of managed Python builds, so a uv upgrade can
require a newer `requires-python` and `UV_PYTHON_CPYTHON_BUILD`, then a relock.

A blocking finding without a usable upgrade needs a reviewed entry in
[toolchain-exceptions.toml](template/kits/project/toolchain-exceptions.toml),
which generated projects receive too.

## Pull requests

- Test observable behavior on Ubuntu and macOS.
- Keep actions pinned to commit SHAs with read-only permissions.
- Update the relevant guides and generated README when behavior changes.
- Include commands run and results. Identify any unverified assumptions.

Report suspected vulnerabilities [privately](SECURITY.md).
