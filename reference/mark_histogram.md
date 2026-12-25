# Statistical marks

Marks that apply a statistical transform before drawing.
`mark_histogram()` bins a continuous `x` and draws the per-bin counts as
bars. The bin stat computes `count`, `density` (each group integrates to
1), `ncount` and `ndensity` (scaled to a maximum of 1), and `width`, for
[`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md).
Map `weight` to count each row by its weight instead of once, as in
ggplot2 (also for `mark_freqpoly()`); a weight feeds the counts only and
draws no legend.

## Usage

``` r
mark_histogram(
  plot,
  ...,
  bins = 30,
  binwidth = NULL,
  breaks = NULL,
  boundary = NULL,
  center = NULL,
  closed = c("right", "left"),
  position = "stack",
  orientation = NA,
  blend = NULL,
  sketch = NULL,
  data = NULL
)

mark_freqpoly(
  plot,
  ...,
  bins = 30,
  binwidth = NULL,
  breaks = NULL,
  boundary = NULL,
  center = NULL,
  closed = c("right", "left"),
  position = "identity",
  orientation = NA,
  blend = NULL,
  sketch = NULL,
  data = NULL
)

mark_smooth(
  plot,
  ...,
  position = "identity",
  method = "auto",
  formula = NULL,
  span = 0.75,
  se = TRUE,
  level = 0.95,
  method.args = list(),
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

  Encodings (tidy-eval), e.g. `x`, `y`, `color`/`fill`.

- bins:

  Number of histogram bins (default 30), used when neither `binwidth`
  nor `breaks` is given. As in ggplot2, the outer bins are centred on
  the ends of the binned axis's range unless `boundary` or `center` is
  set.

  That range, which `binwidth` bins cover too, is the position scale's,
  as in ggplot2: the smallest and largest values of every layer on that
  axis (a rule's intercept included), over every facet panel unless the
  facet frees the axis, or the scale's `limits`. Rows outside the limits
  are left out with a "Removed n rows" warning, as ggplot2 censors them;
  `oob = "squish"` bins them at the limits instead, and `oob = "keep"`
  keeps them.

- binwidth:

  Width of each bin, overriding `bins`.

- breaks:

  A numeric vector of bin edges, overriding `bins` and `binwidth`. Bins
  may have different widths; values outside the edges are not counted,
  with a "Removed n rows" warning (ggplot2 leaves them out silently),
  and
  [`spec_diagnose()`](https://r-vellum.github.io/vellumplot/reference/spec_diagnose.md)
  counts them.

- boundary, center:

  Where the bins are aligned: `boundary` is a position that falls on an
  edge between two bins, `center` one that falls on a bin's centre (give
  at most one). Either may lie outside the data. For example
  `binwidth = 1, boundary = 0` makes bins `(0, 1]`, `(1, 2]`, .... With
  neither, bins of a given `binwidth` are aligned on `binwidth / 2`.

  On a transformed x axis
  ([`scale_x_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  [`scale_x_sqrt()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
  ...) the histogram and frequency polygon bin in transformed space, as
  in ggplot2: `binwidth`, `boundary` and `center` are then in
  transformed units (`binwidth = 0.1` on a log10 axis is a tenth of a
  decade), while `breaks` are given in data units. Values the axis
  cannot show (zeros on a log axis) are left out with a warning.

- closed:

  Which side of each bin is closed: `"right"` (default, `(a, b]`) or
  `"left"` (`[a, b)`). The outermost edges always count.

- position:

  Position adjustment for the histogram bars (`"stack"`, `"dodge"`,
  `"fill"`).

- orientation:

  For `mark_histogram()` and `mark_freqpoly()`, `NA` (default) to infer
  it (horizontal when only `y` is mapped), `"x"` to bin along x, or
  `"y"` to bin along y.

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

- method:

  Smoothing method: one of `"auto"`, `"lm"`, `"loess"`, `"glm"`,
  `"gam"`, `"rq"`. `"auto"` chooses once per layer, as ggplot2 does:
  `"loess"` when the layer's largest group (over all facet panels) has
  fewer than 1,000 rows, `"gam"` otherwise, so every group is fitted the
  same way (in an animation, over all its states). As in ggplot2, a
  message says which method was chosen, and which default formula when
  `formula` is not given.

- formula:

  Model formula in terms of `x` and `y` (e.g. `y ~ poly(x, 2)`,
  `y ~ s(x)` for `gam`). Defaults to `y ~ x` (`y ~ s(x, bs = "cs")` for
  `gam`).

- span:

  `loess` neighbourhood size (larger = smoother).

- se:

  Draw a confidence ribbon around the smooth? Ignored for `"rq"`.

- level:

  Confidence level for the ribbon.

- method.args:

  Extra arguments to the fitting function, e.g.
  `list(family = binomial())` for `glm`, or `list(tau = 0.9)` for `rq`.

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

Map `y` instead of `x` for a horizontal histogram or frequency polygon,
as in ggplot2: the bins run along y and the counts along x (the "count"
title and the zero baseline move to x, and `x = after_stat(density)`
draws densities). On a transformed y axis the bins are equal on that
axis. `mark_smooth()` fits a model of `y` on `x` (per group) and draws
the fitted line, with a confidence ribbon when `se = TRUE`. Map `weight`
to pass it to the fit as its `weights` (every `method`), as in ggplot2.
On a transformed axis
([`scale_y_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
[`scale_x_sqrt()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
[`scale_x_reverse()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
...) the model is fitted to the transformed values, as in ggplot2:
`y ~ x` on a log `y` is a straight line on that axis, and its ribbon
stays above 0. A value the axis cannot show (a zero on a log axis) is
left out with a warning.

`mark_smooth()` supports several `method`s:

- `"auto"` (default) picks `"loess"` for small groups (\< 1000 points)
  and `"gam"` for large ones.

- `"lm"` / `"glm"` — linear and generalised linear fits (`glm` takes a
  `family` via `method.args`, e.g.
  [`binomial()`](https://rdrr.io/r/stats/family.html) for logistic).

- `"loess"` — local regression, controlled by `span`.

- `"gam"` — a generalised additive model with a smooth term (default
  `y ~ s(x, bs = "cs")`, fitted by REML unless `method.args` gives
  another `method`, as in ggplot2); needs the mgcv package. Without it,
  `"gam"` (asked for, or chosen by `"auto"`) falls back to `"lm"` with a
  message, as in ggplot2.

- `"rq"` — quantile regression at a single `method.args$tau` (default
  the median); needs the quantreg package and draws the fitted line only
  (no confidence ribbon). For several quantiles, add one layer per
  `tau`.

`mark_freqpoly()` draws the same bin counts as a line through the bin
centres (a frequency polygon), one line per group. Like ggplot2's
`geom_freqpoly()` it adds an empty bin at each end, so each line starts
and ends at zero. It takes the same binning arguments as
`mark_histogram()`, and `y = after_stat(density)` draws densities
instead of counts.

Unlike ggplot2, `mark_histogram()` keeps end bins that hang past a scale
limit, `mark_freqpoly()` holds a padding point below zero at zero on a
sqrt axis, and a missing weight counts as 0 without a warning; see
[Differences from
ggplot2](https://r-vellum.github.io/vellumplot/articles/ggplot2-differences.html).

## Examples

``` r
vplot(mtcars) |> mark_histogram(x = mpg, bins = 10)

# bins of width 2 with an edge at 10: (10, 12], (12, 14], ...
vplot(mtcars) |> mark_histogram(x = mpg, binwidth = 2, boundary = 10)

vplot(mtcars) |> mark_freqpoly(x = mpg, color = factor(cyl), binwidth = 2)

# horizontal: bins along y
vplot(mtcars) |> mark_histogram(y = mpg, bins = 10)

vplot(mtcars) |> mark_point(x = wt, y = mpg) |> mark_smooth(x = wt, y = mpg)
#> `mark_smooth()` using method = 'loess' and formula = 'y ~ x'

# local regression with a wider neighbourhood
vplot(mtcars) |>
  mark_point(x = wt, y = mpg) |>
  mark_smooth(x = wt, y = mpg, method = "loess", span = 0.9)
#> `mark_smooth()` using formula = 'y ~ x'
```
