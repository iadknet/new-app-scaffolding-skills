# Contributing

Contributions should keep the template small: one Copier template with no
tasks, and no control the design in `planning/` does not list.

## Development setup

Install the pinned toolchain and run the repository checks:

```sh
make setup
make check
```

`make check` renders all four answer sets (stack none or go, workflow kit yes
or no) and runs each one's `make setup` and `make check`.

`RUN_SANDBOX_SIMULATION=1 make test-sandbox-simulation` needs Docker and takes
minutes. It builds the kit images and replays the sandbox flow in a container:
the kit's install hook, a signed commit, a refused commit, fetch and review.
It does not run `sbx`, which needs a Docker account; CI runs it on every pull
request.

## Pull requests

- Keep changes focused and include tests for observable behavior.
- Preserve support for both Ubuntu and macOS.
- Keep GitHub Actions pinned to full commit SHAs with read-only permissions.
- Update the root README and `template/README.md.jinja` when behavior changes.
- Record the commands run and their results in the pull request.

Report suspected vulnerabilities through the private process in
[`SECURITY.md`](SECURITY.md), not through a public issue.
