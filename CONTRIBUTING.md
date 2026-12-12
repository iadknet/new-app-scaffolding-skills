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

## Pull requests

- Keep changes focused and include tests for observable behavior.
- Preserve support for both Ubuntu and macOS.
- Keep GitHub Actions pinned to full commit SHAs with read-only permissions.
- Update the root README and `template/README.md.jinja` when behavior changes.
- Record the commands run and their results in the pull request.

Report suspected vulnerabilities through the private process in
[`SECURITY.md`](SECURITY.md), not through a public issue.
