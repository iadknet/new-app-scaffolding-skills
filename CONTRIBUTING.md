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

`make toolchain-audit` scans the locks of the skill scanner and Copier. Run
`make update-python-tools` to refresh them, then `make setup` and `make check`.
A finding without a fixed release needs a reviewed entry in
[toolchain-exceptions.toml](template/kits/project/toolchain-exceptions.toml),
which generated projects receive too.

## Pull requests

- Test observable behavior on Ubuntu and macOS.
- Keep actions pinned to commit SHAs with read-only permissions.
- Update the relevant guides and generated README when behavior changes.
- Include commands run and results. Identify any unverified assumptions.

Report suspected vulnerabilities [privately](SECURITY.md).
