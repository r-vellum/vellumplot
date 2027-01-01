# Line-width scale

Declare the scale for a mapped `linewidth` aesthetic on a stroked or
outlined mark –
[`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
[`mark_segment()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md),
[`mark_bar()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
[`mark_polygon()`](https://r-vellum.github.io/vellumplot/reference/mark_polygon.md)
and the others. Data values are rescaled linearly onto a line-width
`range` (in `lwd` units, as everywhere else in the package) and a
line-width legend is drawn automatically.

A factor, character or logical mapped to `linewidth` trains a discrete
scale, as in ggplot2. `scale_linewidth_manual()` sets the width of each
level directly via `values` (named values match levels by name).
`scale_linewidth_discrete()` / `scale_linewidth_ordinal()` spread the
levels evenly over `range` (default `c(1, 4)`); the discrete form, also
the default for categorical data, warns that a line width is not advised
for an unordered variable, the ordinal form does not.
`scale_linewidth_identity()` draws the data values as the widths, with
no legend.

## Usage

``` r
scale_linewidth(
  plot,
  range = NULL,
  limits = NULL,
  breaks = waiver(),
  name = waiver(),
  labels = waiver(),
  oob = NULL
)

scale_linewidth_continuous(
  plot,
  range = NULL,
  limits = NULL,
  breaks = waiver(),
  name = waiver(),
  labels = waiver(),
  oob = NULL
)

scale_linewidth_manual(
  plot,
  values,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
)

scale_linewidth_discrete(
  plot,
  range = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
)

scale_linewidth_ordinal(
  plot,
  range = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
)

scale_linewidth_identity(plot)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- range:

  Output line-width range `c(min, max)`, or `NULL` for the default
  `c(0.5, 4)`.

- limits:

  Data limits `c(min, max)`, or `NULL` to train from the data.

- breaks:

  Explicit legend breaks,
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  (the default) to compute them, `NULL` for no legend, or a function,
  such as
  [`scales::breaks_width()`](https://scales.r-lib.org/reference/breaks_width.html),
  given the scale's limits that returns them.

- name:

  Legend title. The default,
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md),
  derives it from the encoding; `NULL` draws none.

- labels:

  Legend labels: a vector (one per break) or a labelling function of the
  breaks, such as
  [`scales::label_comma()`](https://scales.r-lib.org/reference/label_number.html);
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  (the default) computes them and `NULL` hides them.

- oob:

  What to do with values outside `limits`: `"censor"` (the default, as
  in ggplot2: the width is missing, see above), `"squish"` (the width of
  the nearest limit), `"keep"` (extrapolated past the range), or a
  `function(x, range)`.

- values:

  For `scale_linewidth_manual()`, the widths, one per level (or named by
  level: a level with no width gets no legend key, as in ggplot2).
  Unnamed widths given with explicit `breaks` pair with the breaks in
  order.

- na.value:

  For the discrete forms, the width drawn for missing values, or `NULL`
  to draw none.

- drop:

  For the discrete forms, drop factor levels that no row uses (default
  `TRUE`, as in ggplot2): they get no legend key and no width, so the
  range is spread over the levels that remain. `FALSE` keeps every
  level. `limits` overrides it.

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

On
[`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
and
[`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
a mapped `linewidth` draws each series as **one continuous stroke whose
width tapers smoothly** between the values at its vertices (via vellum's
`vl_lines_grob(lwd_profile = )`). The stroke is built as a filled
outline at render time, so it looks the same in PNG, SVG and PDF and
stays one element per series in
[`vellum::vl_scene_model()`](https://r-vellum.github.io/vellum/reference/vl_scene_model.html)
and the SVG. A constant `linewidth =` is unaffected and still draws an
ordinary stroke.

A tapered stroke has one colour and no dash pattern, so a series falls
back to **one segment per span** – each at the mean of its two endpoint
widths, so the width steps at every vertex – when it also maps a
continuous colour that varies along the series (each segment then takes
its own colour), uses a dashed or dotted `linetype`, is drawn with a
sketch theme, or has a missing width. That fallback emits one path
element per segment, worth knowing before combining those with tens of
thousands of rows.
[`mark_segment()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md)
is already one element per row and takes one width per segment.

The other marks draw one width per element or group, as ggplot2 does:
each bar, tile, rectangle, hexagon, error bar, cross-bar (whose middle
line is 2.5 times its outline), rule and rug tick its own row's width,
and each polygon, hull, ellipse, area or ribbon outline, smooth, contour
and sf feature its group's. An area or ribbon is one polygon, so its
width may not vary along it, as in ggplot2. On these marks a missing
width strokes no outline, and the fill is still drawn.

A mapped `linewidth` on any mark trains this scale, except on the graph
edges of
[`mark_edges()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md),
[`mark_edge_bundle()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md)
and
[`mark_flow_map()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md),
which train
[`scale_edge_width()`](https://r-vellum.github.io/vellumplot/reference/scale_edge_width.md)
instead: an edge's width is trained and legended independently of the
line-width scale. That also means `guides(linewidth = )` and
`lims(linewidth = )` address *this* scale; use `guides(edge_width = )` /
`lims(edge_width = )` for a graph's edges.

A missing (`NA`) width inside a series takes its segment's width from
whichever endpoint is known, so one missing value thins the line rather
than erasing the two segments that meet at it. A segment missing a width
at both ends is dropped. (A series with a missing width is drawn per
segment, as above.) Missing widths at either end of a series are removed
with a "Removed n rows" warning, as ggplot2 removes them, and so is a
segment
([`mark_segment()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md))
without a width.

## See also

[`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
[`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
[`mark_segment()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md),
[`scale_edge_width()`](https://r-vellum.github.io/vellumplot/reference/scale_edge_width.md)

## Examples

``` r
vplot(pressure) |>
  mark_line(x = temperature, y = pressure, linewidth = pressure) |>
  scale_linewidth(range = c(0.5, 5))

df <- data.frame(x = rep(1:5, 3), y = c(1:5, 2:6, 3:7), g = rep(c("a", "b", "c"), each = 5))
vplot(df) |>
  mark_line(x = x, y = y, linewidth = g) |>
  scale_linewidth_manual(values = c(a = 0.5, b = 1.5, c = 3))
```
