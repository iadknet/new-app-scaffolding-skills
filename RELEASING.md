# Releasing

This repository uses stable Semantic Versioning tags as its release source of
truth. Projects update from those tags with `copier update`. `v0.1.0` is the
earlier shell-script design; the Copier template starts with `v0.2.0`.

From a clean, reviewed `main` checkout whose required GitHub check is green,
run:

```sh
make changelog VERSION=v0.2.0
git add CHANGELOG.md
git commit -m 'chore: prepare v0.2.0'
make release-check VERSION=v0.2.0
git tag -a v0.2.0 -m 'v0.2.0'
git push origin v0.2.0
```

`make changelog` groups `feat` commits under Added, `fix` commits under Fixed,
and every other non-merge commit under Changed. Review the generated section
before committing it. The preparation commit must change only `CHANGELOG.md`
and use the exact subject `chore: prepare v0.2.0` (substitute the version being
released). `make release-check` verifies that the release section records every
non-merge commit since the previous release exactly once, then runs
`make check`.

The tag workflow validates that the SemVer tag resolves to the checked-out
commit, has a matching dated changelog section, and passes `make check`.
After that workflow passes, publish its GitHub Release with generated notes:

```sh
gh release create v0.2.0 --generate-notes --verify-tag
```

Projects pin the template by that tag:

```sh
copier copy --vcs-ref v0.2.0 gh:iadknet/new-app-scaffolding-skills my-project
```
