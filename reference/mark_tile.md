# Heatmap marks

`mark_tile()` draws a rectangular tile at each `(x, y)` coloured by
`fill`; `mark_raster()` draws the same as one raster image (a fast path
requiring a complete regular grid). `mark_bin2d()` bins continuous
`x`/`y` into a grid and colours each cell by count. `mark_density()`
draws a 1-D kernel density of `x` as a filled curve; map `y` instead for
a horizontal density along y, as in ggplot2. On all of them a `color`
given alongside a `fill` (or the default count fill of `mark_bin2d()` /
`mark_hex()`, which a `color` never replaces) outlines the shapes; a
`color` alone fills them, and `fill = NA` leaves them hollow, as in
ggplot2. With no `color` there is no outline. Unmapped, tiles, rasters
and densities fill with `col_mix(ink, paper, 0.2)` from the theme's
[`element_geom()`](https://r-vellum.github.io/vellumplot/reference/element_geom.md)
(`"grey20"` on a light theme), the fill of ggplot2's `geom_tile()` and
`geom_area()`. (ggplot2's `geom_density()` draws an unfilled outline;
`mark_density()` keeps its filled curve, filled like an area.)

## Usage

``` r
mark_tile(
  plot,
  ...,
  position = "identity",
  blend = NULL,
  sketch = NULL,
  data = NULL
)

mark_raster(plot, ..., position = "identity", blend = NULL, data = NULL)

mark_bin2d(
  plot,
  ...,
  position = "identity",
  bins = 30,
  blend = NULL,
  data = NULL
)

mark_density(
  plot,
  ...,
  position = "identity",
  bw = "nrd0",
  adjust = 1,
  trim = FALSE,
  orientation = NA,
  blend = NULL,
  sketch = NULL,
  data = NULL
)

mark_hex(
  plot,
  ...,
  position = "identity",
  bins = 30,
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

  Encodings (tidy-eval): `x`, `y`, `fill` for tile/raster; `x`, `y` for
  bin2d; `x` or `y` (+ `fill`/`color`) for density. `mark_tile()` also
  takes `width` and `height` (data units; default the resolution, so
  tiles abut). On a continuous axis the tiles' edges train the scale, as
  in ggplot2, so the end tiles are not clipped.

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

- blend:

  Optional blend mode for compositing this layer against what is already
  drawn beneath it (the panel and earlier layers), one of the CSS
  `mix-blend-mode` names, e.g. `"multiply"`, `"screen"`, `"darken"`. The
  whole layer composites as one isolated group (not per element).

- sketch:

  A
  [`vl_sketch()`](https://r-vellum.github.io/vellumplot/reference/vl_sketch.md)
  spec giving this layer a hand-drawn look (wobbly outlines, hachure
  fills), `NA`/`FALSE` to force it crisp (overriding a plot-wide
  [`theme_sketch()`](https://r-vellum.github.io/vellumplot/reference/theme_sketch.md)),
  or `NULL` (default) to inherit. Geometry marks accept it; text,
  raster, hex and datashade marks do not.

- data:

  Optional layer data frame; overrides the plot data for this layer. A
  function, or a one-sided formula such as `~ subset(.x, cyl == 4)`, is
  applied to the plot data, as in ggplot2: the layer draws the data
  frame it returns.

- bins:

  Number of bins per axis for `mark_bin2d()` / hex columns for
  `mark_hex()`. `mark_bin2d()` lays its bins as ggplot2 4.0 does: of
  width range / (`bins` - 1), aligned to 0, so there may be one bin
  more. The range is each position scale's, as for
  [`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md):
  every layer's values on the axis, shared across fixed facets, or the
  scale's `limits` (rows outside them are left out). `mark_hex()`
  spreads its `bins` columns over the same range, as ggplot2 sizes its
  hexes from it, but on a lattice of its own (flat-top hexes, columns
  1.5 circumradii apart), so its cells differ from ggplot2's.

- bw:

  For `mark_density()`, the smoothing bandwidth, as in ggplot2: a
  positive number, or the name of a rule that picks it from each group's
  values: `"nrd0"` (default,
  [`stats::bw.nrd0()`](https://rdrr.io/r/stats/bandwidth.html)),
  `"nrd"`, `"ucv"`, `"bcv"`, `"sj"` (or `"sj-ste"`) and `"sj-dpi"`
  ([`stats::bw.SJ()`](https://rdrr.io/r/stats/bandwidth.html)). The name
  is not case sensitive. `adjust` multiplies it.

- adjust:

  Bandwidth multiplier for `mark_density()`.

- trim:

  For `mark_density()`, `FALSE` (default) estimates every group's
  density over the range of the whole layer's `x`, as ggplot2 does;
  `TRUE` trims each group's curve to the range of its own data. The
  curve never runs past the data, so the axis is not padded by the
  kernel's tails.

- orientation:

  For `mark_density()`, `NA` (default) to infer it (horizontal when only
  `y` is mapped), `"x"` for a density along x, or `"y"` for one along y.

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

`mark_density()` draws its fill at 80% opacity, so a single curve reads
lighter and overlapping groups show through each other. An `alpha` you
set or map replaces the 0.8, and an outline (a `color` beside a `fill`)
stays opaque. Map `weight` to weight the observations, as in ggplot2:
each group's weights are normalised to sum to 1 (the bandwidth is chosen
from the values alone). A weight feeds the estimate only and draws no
legend.

`mark_density()` computes `density`, `count` (the density times the
group's number of points, so stacked groups show their sizes),
`wdensity` (the density times the sum of the group's weights, its number
of points when unweighted), `scaled` and `ndensity` (both the density
scaled to a maximum of 1) and `n` (the group's number of points), for
[`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md),
as ggplot2's `stat_density()`: `y = after_stat(count)`.

`mark_bin2d()` and `mark_hex()` count each row by its `weight` when one
is mapped, as in ggplot2: a cell's `count` is the sum of its rows'
weights (a missing weight counts as 0), and every cell with rows is
drawn, even one whose weights sum to 0.

On a transformed position scale
([`scale_x_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
[`scale_y_sqrt()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
`scale_*_reverse()`, ...) `mark_bin2d()` and `mark_hex()` bin in
transformed space, as ggplot2 does, so the cells are regular on the
axis. The cells' centres (and the `mark_bin2d()` edges `xmin`, `xmax`,
`ymin`, `ymax`) are in data units; their `width` and `height` are in
transformed units.

With its count fill turned off (`fill = NULL`), `mark_hex()` fills with
ggplot2's `col_mix(ink, paper, 0.5)` (`"grey50"` on a light theme). On a
theme whose panel is that same grey, such as
[`theme_dark()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md),
it uses `col_mix(ink, paper, 0.2)` (`"grey20"`) instead, so the hexes
stay visible. This differs from ggplot2, which draws grey50 hexes on
[`theme_dark()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)'s
grey50 panel.

`mark_hex()` bins on its own flat-topped lattice, so its cells differ
from ggplot2's `geom_hex()`; see [Differences from
ggplot2](https://r-vellum.github.io/vellumplot/articles/ggplot2-differences.html).

## Examples

``` r
d <- expand.grid(x = 1:5, y = 1:5)
d$z <- d$x * d$y
vplot(d) |> mark_tile(x = x, y = y, fill = z)
```
