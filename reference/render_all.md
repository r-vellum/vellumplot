# Render many plots to separate files, in parallel

`render_all()` renders a list of independent plots to separate files
across CPU cores — small multiples, a batch export, one file per group.
The work is embarrassingly parallel (one whole plot per worker), and the
result is byte-identical to rendering them one by one. It is only worth
it for several substantial plots.

## Usage

``` r
render_all(plots, paths, workers = NULL, ...)
```

## Arguments

- plots:

  A named or unnamed list of plots.

- paths:

  Output paths, one per plot (the format of each comes from its
  extension, as in
  [`render_plot()`](https://r-vellum.github.io/vellumplot/reference/render_plot.md)).
  As a shortcut, when `plots` is **named** `paths` may be a single
  existing **directory**, and each plot is written to `<name>.png`
  inside it.

- workers:

  Number of parallel workers; `NULL` (default) uses one per available
  core, capped at the number of plots, and on macOS renders in turn. `1`
  forces sequential.

- ...:

  Passed to each
  [`vellum::render()`](https://r-vellum.github.io/vellum/reference/vl_scene.html)
  (e.g. `text`, `cvd`).

## Value

`paths` (the resolved file paths), invisibly.

## Details

On Linux and other Unix systems the workers are forked R processes. On
macOS the plots render one after another unless `workers` is given; then
each is rendered by a fresh R session, which pays off only for many
heavy plots, since starting the sessions takes about a second. On
Windows the plots render one after another.
[`vellum::render_all()`](https://r-vellum.github.io/vellum/reference/render_all.html)
has the details.

This wraps
[`vellum::render_all()`](https://r-vellum.github.io/vellum/reference/render_all.html),
which it masks when both packages are attached. It takes `plots` rather
than `scenes` and checks that every entry is a vellumplot plot before
rendering; vellum's accepts anything
[`vellum::as_vellum_scene()`](https://r-vellum.github.io/vellum/reference/as_vellum_scene.html)
can convert.

## See also

[`render_plot()`](https://r-vellum.github.io/vellumplot/reference/render_plot.md),
[`pdf_pages()`](https://r-vellum.github.io/vellumplot/reference/pdf_pages.md),
[`repeat_()`](https://r-vellum.github.io/vellumplot/reference/repeat_.md)

## Examples

``` r
plots <- list(
  wt = vplot(mtcars) |> mark_point(x = wt, y = mpg),
  hp = vplot(mtcars) |> mark_point(x = hp, y = mpg)
)
render_all(plots, tempdir())
```
