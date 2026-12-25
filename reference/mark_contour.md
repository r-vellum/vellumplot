# 2-D density contours

`mark_contour()` draws iso-density contour **lines** of a 2-D point
cloud (`x`, `y`); `mark_contour_filled()` fills the bands between them.
By default the field is a kernel density estimate (needs the MASS
package); map a `z` aesthetic to instead contour a supplied surface over
a regular `x`/`y` grid. Contours are coloured by level automatically —
`mark_contour()` maps `color = after_stat(level)`,
`mark_contour_filled()` maps `fill`. Contour tracing is done by the
engine
([`vellum::vl_contour()`](https://r-vellum.github.io/vellum/reference/vl_contour.html)),
so no extra package is needed for the lines; a density field
additionally needs MASS.

## Usage

``` r
mark_contour(
  plot,
  ...,
  position = "identity",
  bins = 10,
  binwidth = NULL,
  breaks = NULL,
  n = 100,
  blend = NULL,
  sketch = NULL,
  data = NULL
)

mark_contour_filled(
  plot,
  ...,
  position = "identity",
  bins = 10,
  binwidth = NULL,
  breaks = NULL,
  n = 100,
  blend = NULL,
  sketch = NULL,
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

  Encodings (tidy-eval): `x`, `y` (+ optional `z` surface, `color` /
  `fill`, `linewidth`, `linetype`).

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

- bins:

  Target number of contour levels (when neither `breaks` nor `binwidth`
  is given).

- binwidth:

  Spacing between contour levels, or `NULL`.

- breaks:

  Explicit contour levels, or `NULL` to derive from `bins` / `binwidth`.

- n:

  Density-estimate grid resolution per axis (KDE mode only).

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

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

As in ggplot2, each filled band runs from one break to the next, and its
`level` is that interval, `"(0.005, 0.010]"`, an ordered factor, so the
bands get a legend of discrete keys, one per band.
`after_stat(level_low)`, `level_high`, `level_mid` and `nlevel`
(`level_high` over the largest) are numbers. The lowest band – from the
highest break at or below the field's minimum (e.g. `0` for a density) –
covers the whole grid, so the field's low-lying parts are painted rather
than left as background. The field above the last break, when no break
lies above it (explicit `breaks`), is left unfilled. As in ggplot2's
`geom_contour_filled()`, a `color` outlines the bands and keeps their
level fill (no outline by default; `linewidth` sets its width, default
`0.5`), a constant `fill` replaces the level fill, and
`fill = NA, color = "black"` draws the band outlines only.

On a transformed axis
([`scale_x_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
a reversal, ...) the density is estimated on the transformed values and
a `z` surface interpolated in them, as in ggplot2, so the levels of a
density are per transformed unit.

Unlike ggplot2, `bins` picks round contour levels with
[`pretty()`](https://rdrr.io/r/base/pretty.html), so it is a target
rather than an exact count; see [Differences from
ggplot2](https://r-vellum.github.io/vellumplot/articles/ggplot2-differences.html).

## Examples

``` r
vplot(faithful) |>
  mark_point(x = eruptions, y = waiting) |>
  mark_contour(x = eruptions, y = waiting)

vplot(faithful) |> mark_contour_filled(x = eruptions, y = waiting)
```
