# Arrange plots side by side

Compose several independent plots into one image. `hconcat()` lays them
in a row, `vconcat()` in a column, and `concat()` on a grid of
`ncol`/`nrow` cells. Each sub-plot keeps its own scales, axes, and
legend (this is view composition, not faceting).

## Usage

``` r
concat(
  ...,
  ncol = NULL,
  nrow = NULL,
  byrow = TRUE,
  widths = NULL,
  heights = NULL,
  guides = c("collect", "keep"),
  design = NULL,
  width = NULL,
  height = NULL,
  dpi = NULL
)

wrap_plots(
  plots,
  ncol = NULL,
  nrow = NULL,
  byrow = TRUE,
  widths = NULL,
  heights = NULL,
  guides = c("collect", "keep"),
  design = NULL,
  width = NULL,
  height = NULL,
  dpi = NULL
)

hconcat(
  ...,
  widths = NULL,
  guides = c("collect", "keep"),
  width = NULL,
  height = NULL,
  dpi = NULL
)

vconcat(
  ...,
  heights = NULL,
  guides = c("collect", "keep"),
  width = NULL,
  height = NULL,
  dpi = NULL
)
```

## Arguments

- ...:

  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md)s
  or `PlotComposition`s to arrange.

- ncol, nrow:

  Grid dimensions for `concat()` and `wrap_plots()`. With neither, the
  grid is patchwork's: three plots lie in one row, four in a 2 x 2 grid,
  five or six in two rows of three, seven to nine in a 3 x 3 grid.

- byrow:

  Fill the grid by row (default) or by column.

- widths, heights:

  Relative panel sizes: one weight per column / row, or a single weight
  for all, or `NULL` for equal panels. `hconcat()` takes `widths` and
  `vconcat()` takes `heights`.

- guides:

  `"collect"` (default) to dedupe identical legends across sub-plots
  into one, or `"keep"` to leave each sub-plot's legend in place. The
  collected legend goes where the composition's theme puts it
  (`theme(comp, legend.position = )`: `"right"`, the default, `"left"`,
  `"top"`, `"bottom"` or `"none"`), as in patchwork; the sub-plots' own
  themes do not move it. A nested composition that collects passes its
  legend up to a parent that collects too, so the figure shows one
  legend; give the nested one `guides = "keep"` to keep its sub-plots'
  legends beside them. A nested
  [`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
  over one plot passes that plot's legend up the same way (the inset
  plot keeps its own).

- design:

  An explicit layout: a list of
  [`area()`](https://r-vellum.github.io/vellumplot/reference/area.md)s
  (one per plot, in the order plots are passed) or a textual layout
  string (rows split by `\n`, `#` an empty cell). In a string, distinct
  letters bind to the plots in `...` in **alphabetical** order (the
  first letter to the first plot), so there must be exactly one letter
  per plot and every row must be the same width. Enables spanning;
  `NULL` (default) uses the regular `ncol`/`nrow` grid.

- width, height:

  Output size in inches (defaults scale with the grid).

- dpi:

  Output resolution in dots per inch. `NULL` (default) inherits the
  first sub-plot's resolution; overridable at render time via
  [`render_plot()`](https://r-vellum.github.io/vellumplot/reference/render_plot.md).

- plots:

  A list of
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md)s
  / `PlotComposition`s (for `wrap_plots()`).

## Value

A `PlotComposition` (renders via
[`render_plot()`](https://r-vellum.github.io/vellumplot/reference/render_plot.md)
/
[`vellum::vl_render()`](https://r-vellum.github.io/vellum/reference/vl_scene.html)).

## Details

Sub-plot panels are **aligned** across the grid (a shared track grid
lines up panel edges even when axis labels differ), and identical
legends are **collected** into one shared legend by default
(`guides = "collect"`). Pass `PlotComposition`s in `...` to nest a
sub-grid. Annotate the whole figure with
[`compose_annotation()`](https://r-vellum.github.io/vellumplot/reference/compose_annotation.md).

Faceted plots align panel by panel when their panel grids line up: the
plots in a row of the grid have as many panel rows, and those in a
column as many panel columns. A faceted plot that does not lines its
whole panel area up with the panels beside it, as patchwork does. A plot
whose `design` area spans several rows or columns lines its panel up
with those of the rows and columns it spans. A polar, map or
fixed-aspect plot, a nested composition and a plot whose `design` area
overlaps another are laid out on their whole cell area instead, their
aspect kept, while the other plots stay aligned. An
[`inset()`](https://r-vellum.github.io/vellumplot/reference/inset.md)
over a composition of several plots keeps their panels aligned: it is
drawn over the whole figure.

## Examples

``` r
a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
b <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 10)
hconcat(a, b)
```
