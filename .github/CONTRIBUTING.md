# Contributing to vellumplot

Before a PR, run `devtools::test()` and format the code with `air format .`.
`CLAUDE.md` lists the conventions for tests, source comments and PR titles
(PR titles become NEWS bullets through fledge).

## A PR that needs an unmerged vellum change

vellumplot's CI installs `vellum` as it is on `main`: on pushes and PRs as an
r-universe binary when that meets the vellum floor in `DESCRIPTION`,
otherwise (and on the nightly run) from GitHub source, as the `Remotes:`
field in `DESCRIPTION` says. r-universe rebuilds `main` an hour or two after
a merge, so the binary can lag `main`; the job's notice names the commit it
was built from. A PR that needs a vellum change merged since then: if that
change bumped the vellum version, raise the floor in `DESCRIPTION`;
otherwise add `vellum-ref: main` to the PR description (see below). Either
sends the job to the source build. A vellumplot PR that builds on a vellum
PR that has not been merged yet would run against the old vellum, and the
tests that feature-detect the new vellum would skip or fail.

To check such a PR against the vellum branch, put a line like this in the PR
description (on its own line, anywhere in the text):

```
vellum-ref: my-feature-branch
```

The value is a branch or tag, by its full name (`proof` does not match
`x/proof`), or a commit SHA, full or abbreviated, on `r-vellum/vellum`. A SHA
that names no commit there, or abbreviates more than one, fails the job. The
R-CMD-check and pkgdown workflows read the description when they run and,
before installing any dependency, check that ref out and hand it to pak
beside the package's own dependencies, which come from `main` on GitHub (a
ref line turns the binaries off). pak builds vellum from the ref in the same
plan, so a PR that raises the vellum floor in `DESCRIPTION` installs too.
This happens in the CI job only: nothing is committed, so there is nothing to
undo when the PR merges. The job log shows a notice naming the ref and commit
it built against.

- Editing the description does not start a new run: re-run the jobs that
  read it (R-CMD-check and pkgdown), which read it afresh.
- Merge the vellum PR first. Then delete the `vellum-ref:` line and re-run
  the vellumplot PR's check, so it passes against vellum's `main` before you
  merge it. (If the branch was deleted with the merge, or no branch or tag
  has that name, the job warns and falls back to `main`.)
- Pushes to `main` and the nightly run always use `main` (pushes as
  r-universe binaries, the nightly from source).
