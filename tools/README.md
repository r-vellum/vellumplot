# Developer tools

Nothing here ships with the package (`tools/` is in `.Rbuildignore`).

## Layout safety net

A change to layout or composition code (the R-16 to R-20 refactor, or any
fix in `seam.R`, `compile-layout.R`, `compile-composition.R`, `concat.R`,
`table.R`) has two checks. Both must come out unchanged, except for the cases
the change sets out to fix.

### 1. The combination matrix: `tests/testthat/test-layout-matrix.R`

It runs with the rest of the suite (`devtools::test()`), about 25 s. A
generated pairwise design over twelve factors (composition kind, facets,
legend position and collection, secondary axes, coord, marginals, insets,
long labels, page size, titles and tags, interactivity, animation) gives 53
cases, and 9 more pin the messages of combinations the package rejects. Each
case is rendered once and gets two snapshots:

* **Structure**: the tree of named viewports (the `data-vellum-panel`
  groups of the SVG, with their nesting), the grob ids each one holds, the
  prefixes of the element keys the widget matches on, the lint scales the
  scene carries, and every warning or error. Normal-page cases share
  `_snaps/layout-matrix.md` on every system. Which rows a short or narrow
  page drops depends on text heights, so those 24 cases keep one snapshot
  per system: `_snaps/darwin/` from a local macOS run and `_snaps/linux/`
  from the ubuntu CI runner (take it from the run's
  `testthat-snapshots` artifact when it changes). They skip elsewhere.
* **Ink**, in `_snaps/darwin/layout-matrix.md`: one md5 of the SVG per case.
  Positions depend on the system fonts, so these hashes are compared only on
  a local macOS run; the test skips on CI and on other systems with a
  message saying so.

A case whose output is wrong today keeps that output; its snapshot starts
with `known wrong:` lines naming the board item (`lm_known()` in the test
file). When a stage fixes such an item, the cases naming it are the only
ones whose snapshots should change. Review the diff with
`testthat::snapshot_review("layout-matrix")`; never accept a change you
cannot explain.

The case list comes from `lm_pairwise()` in `helper-layout-matrix.R`, so
adding a factor or level renumbers the cases. Do that in its own commit,
with no R/ changes.

### 2. The corpus: `tools/layout-corpus.R`

It renders every documented scene (the articles' chunks, `inst/examples`,
the Rd examples and the vellumgallery pages) to SVG plus a viewport tree,
then diffs two renders. Install the two versions into separate libraries
and render the same documents with each:

```sh
# main and the branch, each in its own library
R CMD INSTALL -l /path/lib-main /path/vellumplot-main
R CMD INSTALL -l /path/lib-branch .

Rscript tools/layout-corpus.R render /path/corpus-main   --lib /path/lib-main
Rscript tools/layout-corpus.R render /path/corpus-branch --lib /path/lib-branch
Rscript tools/layout-corpus.R diff /path/corpus-main /path/corpus-branch
```

`render` takes `--src` (the source tree whose documents are run; the
default is this checkout, so both renders run the same documents),
`--gallery` (the vellumgallery checkout, by default `../vellumgallery`) and
`--only REGEX` (just the sources whose name matches, for example
`--only '^art_facets'`). A full render (about 690 scenes) takes about
three minutes.

`diff` lists the scenes that were added, removed or changed (SVG bytes,
viewport tree, or the source's log of errors and warnings), prints the
tree and log differences, and exits with status 1 if anything differs. Two
renders of the same version give an empty diff, so every listed scene is a
real change. The SVG comparison is font-dependent like the matrix's ink
hashes: compare two renders made on the same machine.
