# Boxplot, error bar, and summary marks

`mark_boxplot()` draws a box-and-whisker per `x` category from the raw
`y` values (box = Q1-Q3, median line, 1.5\*IQR whiskers, outlier
points). Its stat gives every row the summary of its box, which
[`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md)
reads. These variables carry ggplot2's `stat_boxplot()` names: `lower`,
`middle`, `upper`, `ymin` and `ymax` (the whisker ends), `notchlower`,
`notchupper` and `relvarwidth` (the square root of the box's number of
values). A horizontal box plot names the first five `xlower`, `xmiddle`,
`xupper`, `xmin` and `xmax`. vellumplot adds `n`, the number of values
(or their total weight), and gives each row `outlier`, `TRUE` for a row
that is one of its box's outliers, in place of ggplot2's list column
`outliers`. ggplot2's `width` is not provided. The values are in data
units on a transformed axis too, and dates on a date axis, so
`fill = after_stat(middle)` colours each box by its median. On a binned
axis they are the summary of the values snapped to their bin centres, as
the box is drawn. `mark_errorbar()` draws vertical bars from `ymin` to
`ymax` with horizontal caps; `mark_linerange()` omits the caps.
`mark_summary()` aggregates `y` per `x` with `fun` (default mean) and
draws the result as points; give it `fun.data` (or `fun.min` /
`fun.max`) and it draws each summary as a point with a range instead,
like ggplot2's `stat_summary()`. `geom` draws them with another mark: a
line, bars, error bars, a ribbon.

## Usage

``` r
mark_boxplot(
  plot,
  ...,
  position = "identity",
  varwidth = FALSE,
  orientation = NA,
  blend = NULL,
  sketch = NULL,
  data = NULL
)

mark_errorbar(
  plot,
  ...,
  position = "identity",
  orientation = NA,
  width = NULL,
  blend = NULL,
  sketch = NULL,
  data = NULL
)

mark_linerange(
  plot,
  ...,
  position = "identity",
  orientation = NA,
  blend = NULL,
  sketch = NULL,
  data = NULL
)

mark_summary(
  plot,
  ...,
  position = "identity",
  orientation = NA,
  fun = "mean",
  fun.data = NULL,
  fun.min = NULL,
  fun.max = NULL,
  fun.args = list(),
  geom = NULL,
  blend = NULL,
  sketch = NULL,
  data = NULL
)

mark_pointrange(
  plot,
  ...,
  position = "identity",
  orientation = NA,
  blend = NULL,
  sketch = NULL,
  data = NULL
)

mark_crossbar(
  plot,
  ...,
  position = "identity",
  width = NULL,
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

  Encodings (tidy-eval): `x`, `y` for boxplot/summary; `x`, `ymin`,
  `ymax` (or `y`, `xmin`, `xmax`) for errorbar/linerange; plus
  `color`/`fill` (and `linetype` for errorbar/linerange).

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

- varwidth:

  For `mark_boxplot()`, `TRUE` makes each box's width proportional to
  the square root of its number of values (their total weight when
  weighted), as ggplot2's `varwidth`; the box with the most values, over
  the whole layer, keeps the full width. Under `position = "dodge"` each
  group keeps its slot and its box is narrowed inside it, where ggplot2
  dodges the narrowed boxes themselves.

- orientation:

  For `mark_boxplot()`, `NA` (default) to infer it from the data
  (horizontal when `y` is discrete and `x` is not), `"x"` for vertical
  boxes along a discrete `x`, or `"y"` for horizontal boxes along `y`.
  For `mark_errorbar()`, `mark_linerange()` and `mark_pointrange()`,
  `NA` (default) draws horizontal ranges when the layer maps
  `xmin`/`xmax` and no `ymin`/`ymax` (ggplot2's `geom_errorbarh()`),
  vertical ones otherwise; `"x"` / `"y"` force either. For
  `mark_summary()`, `NA` (default) to summarise `x` per `y` when `y` is
  discrete and `x` is not, `y` per `x` otherwise; `"x"` / `"y"` force
  either.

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

- width:

  For `mark_errorbar()`, the cap width in data units, as for
  `mark_bar(width =)` and ggplot2's `geom_errorbar()`. `NULL` (default)
  is 90% of the band (the resolution on a continuous axis), the width of
  a default bar, so error bars over bars span them. Dodged error bars
  share it among the groups, as dodged bars do. For `mark_crossbar()`,
  the box width, the same way. For `mark_boxplot()`, the box width in
  data units, as ggplot2's `geom_boxplot(width =)`: `width = 0.3` draws
  boxes 0.3 wide on a numeric axis whatever the spacing of its
  categories, and 0.3 of a band on a discrete one. `NULL` (default) is
  0.75 of the band (the resolution on a continuous axis), as in ggplot2.
  Dodged boxes share it.

- fun:

  For `mark_summary()`, the aggregation function or its name (default
  `"mean"`). With `fun.min` / `fun.max` it gives the point of the range.
  A function of base R or stats, given by name (`"median"`) or as itself
  (`median`), keeps the plot's spec serialisable
  ([`spec_to_json()`](https://r-vellum.github.io/vellumplot/reference/spec_to_json.md),
  which writes it by name) and exportable to Vega-Lite; another function
  (a closure, another package's) cannot be serialised.

- fun.data:

  For `mark_summary()`, a summary giving a point and a range per
  category: `"mean_se"` (mean +/- one standard error),
  `"mean_cl_normal"` (mean with a t-based confidence interval),
  `"mean_sdl"` (mean +/- two standard deviations), `"median_hilow"`
  (median with the central 95% of the data), or a function of the values
  that returns `y`, `ymin` and `ymax` (such as ggplot2's `mean_se()`).
  Overrides `fun`, `fun.min` and `fun.max`.

- fun.min, fun.max:

  For `mark_summary()`, functions giving the bottom and top of each
  category's range (e.g. `fun.min = min, fun.max = max`).

- fun.args:

  For `mark_summary()`, a list of extra arguments to the summary
  functions, e.g. `list(mult = 2)` for `"mean_se"` or
  `list(conf.int = 0.9)` for `"mean_cl_normal"`.

- geom:

  For `mark_summary()`, the mark that draws the summaries:
  `"pointrange"`, `"point"`, `"line"`, `"errorbar"`, `"crossbar"`,
  `"linerange"`, `"bar"`, `"area"` or `"ribbon"`, as ggplot2's
  `stat_summary(geom = )`. `NULL` (default) draws points, or points with
  ranges when a range is given. A mark that draws a range
  (`"pointrange"`, `"errorbar"`, `"crossbar"`, `"linerange"`,
  `"ribbon"`) with none of `fun`, `fun.data`, `fun.min` and `fun.max`
  given draws the mean and its standard error (`fun.data = "mean_se"`),
  as ggplot2 does; with only `fun` it is an error. Its settings go in
  `...` (`width = 0.2` for error bars, `group = 1` to join one line
  across the categories).

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

A box plot is vertical when `x` is the discrete axis. When `y` is
discrete and `x` continuous (`mark_boxplot(x = mpg, y = factor(cyl))`)
it is drawn horizontally, as in ggplot2; `orientation` forces either.
`mark_summary()` likewise summarises `x` per `y` category when `y` is
discrete and `x` continuous, as ggplot2's `stat_summary()` does. Map
`weight` on `mark_boxplot()` to weight the quartiles, as ggplot2 does:
the box and median are weighted quantiles (a
[`quantreg::rq()`](https://rdrr.io/pkg/quantreg/man/rq.html) fit, so
this needs the quantreg package), and the whiskers and outliers follow
them. `mark_summary()` ignores a `weight`, as ggplot2 does, with a
warning. Error bars and ranges are horizontal when they map
`xmin`/`xmax` at each `y` instead:
`mark_errorbar(y = g, xmin = lo, xmax = hi)`.

`mark_boxplot()` differs from ggplot2 in a few places:
`position = "identity"` places groups side by side, a box that passes a
continuous limit is kept, and `varwidth` narrows boxes inside their
dodge slots; see [Differences from
ggplot2](https://r-vellum.github.io/vellumplot/articles/ggplot2-differences.html).
Unlike ggplot2, `mark_summary()` groups a numeric `x` by its value
printed to 15 significant digits.

`mark_pointrange()` draws a point at `(x, y)` with a vertical line from
`ymin` to `ymax` (an identity mark — supply the summary values yourself,
e.g. from a model). `mark_crossbar()` draws a box spanning
`ymin`..`ymax` with a horizontal line at `y`. Both are the identity
counterparts of the aggregating
[`mark_interval()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md).

## Examples

``` r
vplot(mtcars) |> mark_boxplot(x = factor(cyl), y = mpg)

# horizontal: the discrete variable on y
vplot(mtcars) |> mark_boxplot(x = mpg, y = factor(cyl))

# mean and standard error per category
vplot(mtcars) |> mark_summary(x = factor(cyl), y = mpg, fun.data = "mean_se")

# the means joined by a line, over error bars
vplot(mtcars) |>
  mark_summary(x = factor(cyl), y = mpg, geom = "errorbar", width = 0.2) |>
  mark_summary(x = factor(cyl), y = mpg, geom = "line", group = 1)

# horizontal error bars
est <- data.frame(term = c("a", "b", "c"), lo = c(-1, 0.2, 1), hi = c(1, 1.5, 2.4))
vplot(est) |> mark_errorbar(y = term, xmin = lo, xmax = hi, width = 0.3)
```
