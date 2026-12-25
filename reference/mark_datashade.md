# Datashade a large point cloud

For data too dense to draw one marker each (overplotted, up to millions
of points), `mark_datashade()` bins the points into a canvas-sized grid
in one pass and colours each cell by density (via
[`vellum::vl_datashade()`](https://r-vellum.github.io/vellum/reference/vl_datashade.html)),
drawing a single raster that fills the panel. Cost is decoupled from
point count and overplotting.

## Usage

``` r
mark_datashade(
  plot,
  ...,
  position = "identity",
  width = 400,
  height = 300,
  colors = NULL,
  how = "eq_hist",
  span = NULL,
  clip = NULL,
  spread = NULL,
  blend = NULL,
  data = NULL
)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md)
  (from
  [`vplot()`](https://r-vellum.github.io/vellumplot/reference/vplot.md)).

- ...:

  Encodings; `x` and `y` are required. Map `color`/`fill` to a discrete
  variable for categorical (`count_cat`) shading.

- position:

  Position adjustment: a string — `"identity"` (default), `"nudge"`,
  `"stack"`, `"fill"`, `"dodge"`, `"dodge2"`, `"jitter"`,
  `"jitterdodge"`, `"sina"` — or a parameterised
  [position](https://r-vellum.github.io/vellumplot/reference/position.md)
  object such as
  [`position_dodge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
  or
  [`position_stack()`](https://r-vellum.github.io/vellumplot/reference/position.md).
  Every mark takes `"identity"` and `"nudge"`. `"stack"`/`"fill"` work
  on bars, areas, points, text and labels (so a label can sit on its
  stacked bar); `"dodge"`/`"dodge2"` on bars, points, text, labels,
  error bars, line/point ranges, cross-bars, box plots, violins and
  slab-intervals (so error bars dodge over dodged bars; a point, text,
  label or line/point range has no width of its own and needs
  `position_dodge(width =)`, as in ggplot2); `"jitter"` on points, text
  and labels; `"jitterdodge"` and `"sina"` on points. A position a mark
  does not support is an error naming the ones it does.

- width, height:

  Aggregation grid size in cells (output raster pixels).

- colors:

  Two or more colours forming the low-to-high density ramp (plain
  density shading only; ignored when a `color`/`fill` aesthetic is
  mapped).

- how:

  Density-to-colour mapping (and, categorically, per-cell opacity):
  `"eq_hist"` (default), `"log"`, `"cbrt"`, or `"linear"`.

- span, clip:

  Optional density-range clamping passed to
  [`vellum::vl_datashade()`](https://r-vellum.github.io/vellum/reference/vl_datashade.html):
  `span = c(lo, hi)` absolute limits, or `clip = c(0.01, 0.99)`
  percentiles, so a few extreme cells don't flatten the rest. Both
  default `NULL`.

- spread:

  Optional post-aggregation spreading to keep sparse output visible
  (passed to
  [`vellum::vl_datashade()`](https://r-vellum.github.io/vellum/reference/vl_datashade.html)):
  `NULL` (default) none — the raw one-pass aggregation; a positive
  integer dilates each shaded pixel by that radius
  ([`vellum::vl_spread()`](https://r-vellum.github.io/vellum/reference/vl_spread.html));
  `"auto"` picks the radius from the image density
  ([`vellum::vl_dynspread()`](https://r-vellum.github.io/vellum/reference/vl_dynspread.html)).
  Datashaded lines/segments (`auto = TRUE` on
  [`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
  /
  [`mark_segment()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md)
  etc.) default to `"auto"` since single-pixel lines otherwise vanish.

- blend:

  Optional blend mode for compositing this layer against what is already
  drawn beneath it (the panel and earlier layers), one of the CSS
  `mix-blend-mode` names, e.g. `"multiply"`, `"screen"`, `"darken"`. The
  whole layer composites as one isolated group (not per element).

- data:

  Optional layer data frame; overrides the plot data for this layer. A
  function, or a one-sided formula such as `~ subset(.x, cyl == 4)`, is
  applied to the plot data, as in ggplot2: the layer draws the data
  frame it returns.

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

Map a discrete `color` (or `fill`) aesthetic to shade **categorically**
(datashader's `count_cat`): each category is aggregated separately and
every cell is coloured by the count-weighted average of the category
hues it holds, with opacity from its total density — so you see which
category dominates where, and where they mix, with a colour legend. The
category hues come from the usual discrete colour scale (so
[`scale_color_manual()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)
etc. apply). Without a mapped colour, cell colour encodes plain density
via the `colors` ramp.

## Examples

``` r
n <- 1e5
d <- data.frame(x = rnorm(n), y = rnorm(n), g = sample(c("a", "b"), n, TRUE))
vplot(d) |> mark_datashade(x = x, y = y)

# categorical: colour by group
vplot(d) |> mark_datashade(x = x, y = y, color = g)
```
