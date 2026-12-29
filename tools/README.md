# Developer tools

Nothing here ships with the package (`tools/` is in `.Rbuildignore`).

## Layout safety net

A change to layout or composition code (any fix in `layout-solve.R`,
`plot-plan.R`, `seam.R`, `compile-layout.R`, `compile-composition.R`,
`concat.R`, `table.R`) has two checks. Both must come out unchanged, except for the cases
the change sets out to fix.

The layout code these nets guard: every plot is planned once (`R/plot-plan.R`:
`.plan_build()` builds it, `.plan_solve()` lays it out on its box) and then
drawn from the plan (`.draw_planned()`). The layout decisions are made in one
place, `R/layout-solve.R`, in one documented order (x-label wrap, end-tick
spacers, overrun drops in the order of `.DROP_TABLE`, tick thinning), for a
lone plot, an inset, a plot drawn as a mark, a table sparkline, and a
composition's merged grid (`R/compile-composition.R`, `.comp_solve()`), designs
included. Scopes (`R/scope.R`) name what
is drawn; the compile and plot contexts (`R/context.R`) carry what one compile
shares.

### 1. The combination matrix: `tests/testthat/test-layout-matrix.R`

It runs with the rest of the suite (`devtools::test()`), about 30 s, or on
its own (`devtools::test(filter = "layout-matrix")`, or
`testthat::test_file()`). Each case skips on CRAN from inside its test, so a
run without `NOT_CRAN=true` skips them all but keeps their snapshots; a skip
at the top of the file would make testthat delete `_snaps/layout-matrix.md`.
A generated pairwise design over twelve factors gives 62 cases:

* composition: single plot, hconcat and vconcat (always on the aligned
  grid), fallback (an hconcat the aligned grid refuses: a faceted cell),
  design (`design =`, the case named "indep"), nested, vtable, and a plot drawn as a mark
* facets, legend position and collection, secondary axes, coord
  (cartesian, flip, polar, fixed, sf with a graticule), marginals, insets,
  long labels, page size (normal, mid, short, narrow), titles and tags,
  interactivity, animation

39 more cases pin the messages of combinations the package rejects (a
secondary axis on a map among them), pages that drop part of the drop list (so
its order shows), a binding x-label wrap cap, a nested composition of aligned
cells with secondary x axes and long labels, a collected legend the
composition's theme puts at the bottom (with and without a design), a keyed
inset on cell 2, a keyed plot drawn as a mark in each cell of an aligned
composition, an inset sharing a condition tag with the cells, a cell whose
scale labeller compiles another plot (a nested compile), and a lone plot that
keeps its title, subtitle and caption; four cases of the one layout solve: a
collected legend that wraps into columns between a figure's title and caption
(with and without a design), an aligned column with unequal row heights on a
short page, and long labels that thin beside neighbouring cells; and three
cases: long x labels turned 90 degrees, and a collected legend below the
cells wrapped into rows (with and without a design). The pairwise cases that
pair a secondary axis with `coord_sf()` draw the map without one (a map
rejects it) and say so in their snapshot; seven extra cases put back the
secondary-axis pairs only they covered. Each case is rendered once and gets
two snapshots:

* **Structure**: the tree of named viewports (the `data-vellum-panel`
  groups of the SVG, with their nesting) and the grob ids each one holds;
  the pannable panels (`data-vellum-pan`); the text of every viewport but
  the tick labels (titles, tags, legends, strips, axis titles); the prefixes
  of the element keys; what `vellum::vl_scene_model()` gives the widget (each
  panel's cell and axis scales: type, transform, aesthetic, levels, data
  range, grid; per key prefix, how many elements carry each meta column;
  the condition tags); the lint scales; and every warning or error. None of it is a pixel
  position, a tick break or a tick label, which follow from the fonts.
  Normal-page cases share `_snaps/layout-matrix.md` on every system
  (except those listed in `lm_per_system`, whose small boxes drop rows the
  fonts decide). The test "shared cases do not depend on the fonts" draws
  each shared case again with the default text in a serif and in a
  monospace family and fails, naming the case, when its structure moves:
  such a case goes into `lm_per_system`, with its darwin and ci-linux
  snapshots (the ci-linux one from the CI artifact, or copied from the
  shared snapshot when CI passed it).
* Which rows a squeezed page drops depends on text heights, so the cases on
  a mid, short or narrow page keep one structure snapshot per system:
  `_snaps/darwin/` from a local macOS run and `_snaps/ci-linux/` from the
  ubuntu CI runner. They skip on other machines (a local Linux box has
  other fonts than the runner). When the runner's fonts change (a new
  ubuntu image), those cases fail on CI with no R change: download the
  run's `testthat-snapshots` artifact, check that only drop decisions
  moved, and copy its `layout-matrix.new.md` sections into
  `_snaps/ci-linux/layout-matrix.md`. Only the ubuntu runner has a variant:
  a macOS (or Windows) CI job would look for `_snaps/ci-darwin/` (or
  `ci-windows`), which does not exist, so its first run must be
  baselined the same way from its artifact.
* **Ink**, in `_snaps/darwin/layout-matrix.md`: one md5 of the SVG per case.
  Positions depend on the system fonts, so these hashes are compared only on
  a local macOS run; the test skips on CI and on other systems with a
  message saying so. The comment above the ink test names the macOS
  version, the fonts and the date the darwin snapshots were checked on. A change to a layout constant shows only here and in
  the corpus.

A case whose output is wrong today keeps that output; its snapshot starts with
`known wrong:` lines naming the board item (`lm_known()` in the test file;
empty at present). When a change fixes such an item, the cases naming it are
the only ones whose snapshots should change. Review the diff with
`testthat::snapshot_review("layout-matrix")`; never accept a change you cannot
explain.

The case list comes from `lm_pairwise()` in `helper-layout-matrix.R`, so
adding a factor or level renumbers the cases. Do that in its own commit,
with no R/ changes.

### 2. The corpus: `tools/layout-corpus.R`

It renders every documented scene (the articles' chunks, `inst/examples`,
the Rd examples including the `\dontrun{}` ones that are safe offline, and
the vellumgallery pages) to SVG plus the matrix's structure read-out, then
diffs two renders. A scene is every plot a source shows, prints, saves or
assigns, counted once: anything `as_vellum_scene()` draws, or an
animation. A selection or a spec diagnosis is not a scene, and neither is a
plot without layers that is only assigned (`gp <- vgraph(g)`, a base the
next plots add layers to). Install the two versions into separate libraries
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
`--gallery` (the vellumgallery checkout, by default `$VELLUMGALLERY` or
`../vellumgallery` next to `--src`; the render stops when it is not found,
so a worktree cannot silently leave the gallery out, and `--gallery none`
renders without it; the pages run in a temporary copy of its `gallery/`
directory, so the figures they save never touch the checkout) and
`--only REGEX` (just the sources whose name matches, for example
`--only '^art_facets'`). A full render (about 830 scenes) takes
about six minutes. Sources that download leave the render by default
(`network_sources` in the script: the gallery's brand-themes page fetches
Google fonts with a timeout, so what it draws, and how many scenes, varies
from one render to the next); `--network` renders them too.

A render ends by listing every error: each source that stopped at top
level (`<source>: [<expression>] ERROR ...`, also in its `.log`) and each
scene that failed to render (`<scene>: RENDER ERROR ...`). It then exits
with status 1, so a document that breaks cannot silently drop its scenes
from the comparison. On main it lists none. A gallery page that evaluates
an `eval: false` chunk through `knitr::knit_code$get()` gets the chunk's
code, as it does when knitted.

`diff` lists the scenes that were added, removed or changed (SVG bytes,
viewport tree with the warnings and messages the scene's render raised,
or the source's log of errors and warnings), prints the
tree and log differences, and exits with status 1 if anything differs (2
if a directory is missing). Two
renders of the same version give an empty diff, so every listed scene is a
real change. The SVG comparison is font-dependent like the matrix's ink
hashes: compare two renders made on the same machine.

The corpus has two modes. The **tree mode** (the default, above) says
*which* scenes changed: a changed SVG lists the scene even when its tree is
the same, but says nothing about what moved. The **ink mode** says *what*
changed in the drawing. Render both sides with `--ink`, which also writes a
`<scene>.ink` per scene (every drawn text: its string, the centre of its
box and its font size in px, and whether its ink leaves its clip box; every
named panel box of `vl_scene_model()`: the panels, axes, strips and
legends, in px), and diff with `--ink`:

```sh
Rscript tools/layout-corpus.R render /path/corpus-main   --lib /path/lib-main   --ink
Rscript tools/layout-corpus.R render /path/corpus-branch --lib /path/lib-branch --ink
Rscript tools/layout-corpus.R diff /path/corpus-main /path/corpus-branch --ink
```

Besides the tree mode's report, it lists the scenes whose ink differs, one
line each: the texts removed and added (a text whose size changed is both),
the texts moved by more than 0.5 px and by how much, the texts that became
clipped or stopped being clipped, and the panel boxes added, removed or
moved by more than 0.5 px. Panel boxes that share a name and instance in
one scene are compared by place (the second in reading order with the
second). The last line counts them (`..., 3 scenes' ink
differs`). A legend dropped from a viewport the tree still names, a title
moved down, or tick labels clipped by a narrower panel leave the tree as it
was; the ink mode names the scene and what moved, so a review need not
render main and the branch by hand. The `--ink` render takes about a tenth
longer. Like the SVG, the positions follow the fonts: compare renders made
on the same machine.

### 3. The mutations: `tools/layout-mutations.R`

`tools/layout-mutations.txt` lists refactor slips the net must catch (a
dropped panel meta, a swapped drop order, a lost key scope, ...). The script
applies each to a temporary copy of the package, runs the matrix there, and
prints a table of failing structure snapshots, failing relation tests (the
matrix's other tests: relations between drawn boxes that hold with any
fonts) and the ink result; the checkout is not touched. Run it on macOS,
outside CI:

```sh
Rscript tools/layout-mutations.R --lib /path/lib          # all, ~25 min
Rscript tools/layout-mutations.R --lib /path/lib --only M07,M08
Rscript tools/layout-mutations.R --lib /path/lib --shared-only
Rscript tools/layout-mutations.R --lib /path/lib --only M17 \
  --corpus /path/corpus-main --gallery /path/vellumgallery
```

`--lib` is the library with vellum and the other dependencies.
`--shared-only` runs the matrix as the Linux CI runner checks it whatever
its fonts: the per-system snapshots and the ink skip
(`VELLUMPLOT_LM_SHARED_ONLY`), so a slip caught then fails on CI too.
`--corpus`
also installs each mutant and diffs its corpus render against a render of
the unmutated package. Every slip must fail a structure snapshot or a
relation test, except a
pure layout constant (M17), which must fail the ink or the corpus, and a
slip in a track model that no output shows (R03), which must fail the unit tests of the plot plan and of the
compositions' merged track models the script also runs
(`test-plot-plan.R`, `test-compile-composition.R`, its `unit` column). Only the
slips listed in the script's `unit_only` may be caught by those tests
alone; the script exits 1 and names any slip nothing caught. When a refactor moves the
code a mutation patches, the script says it does not apply: update its
pattern to the new code rather than dropping it.


## Lint: `tools/jarl.sh`

vellumplot's `R/` is not jarl-clean yet; a change must not raise its
finding count above main's. Count with the jarl version CI pins (0.7.1, the
`lint.yaml` jobs of vellum and vellumwidget), since another version has
other rules (0.5.0 knows no `undesirable_operator`, which counts every
`<<-`, so it reports about 60 fewer findings here):

```sh
sh tools/jarl.sh                  # jarl check R --statistics, at 0.7.1
sh tools/jarl.sh check R --fix    # any other jarl arguments
```

The script installs the pinned binary once into `$JARL_HOME` (default
`~/.cache/vellum-tools/jarl-0.7.1`), leaving your `PATH` and any other jarl
alone. Run it on main and on the branch and compare the totals.
