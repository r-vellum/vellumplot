# Position scales

Declare a position scale to override the trained default.
`scale_x_continuous()` / `scale_y_continuous()` handle numeric (and
date/time) axes; `scale_x_discrete()` / `scale_y_discrete()` handle
categorical (band) axes and let you set the level order via `limits`. A
numeric column on an axis with a discrete scale is drawn as categories
(one band per value, in numeric order), so
`scale_x_discrete(limits = c("4", "6"))` on a numeric `cyl` shows just
those two bands, and a labelling function gets the values as numbers.
This needs every layer on the axis to draw categories (points, bars,
lines, areas, boxplots, ...): a layer that reads the column as numbers
(a histogram's or a smooth's `x`) or draws its own geometry from it (a
polygon) keeps the whole axis continuous.

`scale_x_log10()`, `scale_x_sqrt()` and `scale_x_reverse()` (and their
`y` forms) are shortcuts for `scale_x_continuous(transform = "log10")`
and so on, as in ggplot2; `...` takes the other arguments of
`scale_x_continuous()`.

## Usage

``` r
scale_x_continuous(
  plot,
  limits = NULL,
  transform = "identity",
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  expand = NULL,
  sec.axis = NULL,
  oob = NULL,
  guide = NULL,
  minor_breaks = waiver(),
  trans = lifecycle::deprecated()
)

scale_y_continuous(
  plot,
  limits = NULL,
  transform = "identity",
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  expand = NULL,
  sec.axis = NULL,
  oob = NULL,
  guide = NULL,
  minor_breaks = waiver(),
  trans = lifecycle::deprecated()
)

scale_x_log10(plot, ...)

scale_x_sqrt(plot, ...)

scale_x_reverse(plot, ...)

scale_y_log10(plot, ...)

scale_y_sqrt(plot, ...)

scale_y_reverse(plot, ...)

scale_x_discrete(
  plot,
  limits = NULL,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  drop = TRUE,
  guide = NULL,
  sec.axis = NULL
)

scale_y_discrete(
  plot,
  limits = NULL,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  drop = TRUE,
  guide = NULL,
  sec.axis = NULL
)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- limits:

  For continuous scales a numeric length-2 domain `c(min, max)` (an `NA`
  end is taken from the data), or a function that takes the trained
  range and returns new limits, as in ggplot2; for discrete scales a
  vector of levels, matched as text (sets order / subset; rows whose
  level is not listed are removed with a warning, before the other
  scales are trained; a line or area keeps such a row as a gap), or a
  function that takes the trained levels and returns those to show, such
  as `rev`, as in ggplot2 (a missing value reaches it as a last `NA`
  level). `NULL` trains from the data.

- transform:

  Transformation: `"identity"` (default), `"log10"`, `"sqrt"`,
  `"symlog"` (symmetric log — linear through zero, logarithmic in the
  tails, so signed data and zero/negatives read on one axis),
  `"reverse"`, any other transform name scales knows (`"exp"`,
  `"reciprocal"`, `"log2"`, `"pseudo_log"`, ...), or a
  [`scales::transform_log10()`](https://scales.r-lib.org/reference/transform_log.html)-style
  transform object.

- breaks, labels:

  Explicit break positions (data units) and their labels.
  `breaks = waiver()` (the default) computes the breaks and
  `breaks = NULL` hides them: no ticks, labels or grid lines. As in
  ggplot2, the breaks span the padded axis range (see `expand`), so a
  break can fall in the padding beyond the data; pass `breaks` to choose
  them yourself. `breaks` may also be a function, such as
  [`scales::breaks_width()`](https://scales.r-lib.org/reference/breaks_width.html),
  given the axis limits in data units (padding included) that returns
  the breaks, as in ggplot2. Named `breaks` with no `labels` label their
  ticks by the names, as in ggplot2, on this and every other continuous,
  binned or date scale, axis or legend. `labels = waiver()` (the
  default) computes the labels and `labels = NULL` hides them, keeping
  the ticks, as in ggplot2. Otherwise `labels` is a character vector
  (one per break) or a labelling function such as
  [`scales::label_percent()`](https://scales.r-lib.org/reference/label_percent.html),
  which is given the break values and returns one label each. On a
  discrete scale `breaks` is the levels that get a tick (or a function
  given the levels that returns them), and `labels` a character vector
  (one per break, or named by level) or a function of the levels. Labels
  given as plotmath (an
  [`expression()`](https://rdrr.io/r/base/expression.html), or a
  function returning one, such as
  [`scales::label_math()`](https://scales.r-lib.org/reference/label_parse.html))
  are typeset as math. The default labels are plain numbers without a
  thousands separator ("2010"); only when the largest break is 1e15 or
  more, or below 1e-6, do they switch to scientific notation ("1e+20").
  That is vellumplot's choice: ggplot2 formats with
  [`format()`](https://rdrr.io/r/base/format.html), which turns
  scientific far sooner. A log10 axis labels as ggplot2's does, with
  [`format()`](https://rdrr.io/r/base/format.html): plain digits while
  they are no wider than scientific notation ("1", "10", "100"), else
  "1e+03", "1e+04".

- name:

  Axis title. The default,
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md),
  derives it from the encoding; `NULL` draws none. ggplot2 takes the
  title first, so a continuous scale given one string or an
  [`expression()`](https://rdrr.io/r/base/expression.html) in place of
  `limits` (and no `name`) reads it as the title:
  `scale_y_continuous("Weight")` works as in ggplot2. A discrete scale
  reads it as its one level; write `name = ` there.

- expand:

  Axis padding beyond the data. `NULL` (default) keeps the usual 5%
  breathing room; a numeric `c(mult, add)` sets a proportion of the
  range plus a constant (either may be `0`), applied to both ends. Both
  act in the scale's *transformed* space, so on a `transform = "log10"`
  axis `add` is in log units (matching how the axis is drawn). Use
  `expand = c(0, 0)` to clamp the axis exactly to the data (e.g. a bar
  chart's baseline), or `expand = c(0.1, 0)` for a wider margin.

- sec.axis:

  A secondary axis from
  [`sec_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)
  /
  [`dup_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md),
  drawn on the opposite edge, or `NULL` for none. Cartesian plots only;
  on a discrete scale it is a duplicate of the primary axis (see
  [`sec_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)
  for the current limitations).

- oob:

  What to do with values outside `limits`, as in
  [`scales::oob_censor()`](https://scales.r-lib.org/reference/oob.html)
  and friends: `"censor"` drops them (they become `NA` and are not
  drawn, with a "Removed n rows" warning), `"squish"` moves them onto
  the nearest limit, `"keep"` draws them where they fall, clipped by the
  panel. A function `function(x, range)` such as
  [`scales::oob_squish_any()`](https://scales.r-lib.org/reference/oob.html)
  also works. `NULL` (default) is `"censor"` on a position axis, as in
  ggplot2: a row outside the limits is removed before the layer's
  statistic (a boxplot or a smooth summarises the rows inside them), a
  line breaks there, and a bar that its stat or a stack carries past the
  limits, or whose baseline is outside them, is left out, with a second
  warning. A rule outside the limits is removed too. What a stat
  computes for a line, an area or a contour, a histogram's end bins and
  an abline are not censored; the panel clips them. To zoom without
  removing anything use `coord_cartesian(xlim =, ylim =)`. Infinite
  values are never out of bounds: `x = Inf` sits on the panel edge.

- guide:

  The axis guide:
  [`guide_axis()`](https://r-vellum.github.io/vellumplot/reference/guide_axis.md)
  to stagger, rotate or thin the labels (or the string `"axis"`),
  `"none"` for no labels or ticks, or `NULL` (default) for the plain
  axis. Same as `guides(x = )` / `guides(y = )`.

- minor_breaks:

  Where the minor gridlines (and the minor ticks of
  `guide_axis(minor.ticks = TRUE)`) go, as in ggplot2:
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  (the default) puts one midway between each pair of breaks, `NULL`
  draws none, a numeric vector places them at those values (data units),
  and a function is given the axis limits (in data units, padding
  included) and returns them; a function of two arguments is also given
  the breaks. A minor break outside the axis or on a break is not drawn.

- trans:

  Deprecated: use `transform` instead, as in ggplot2 3.5 and later.

- ...:

  For the transform shortcuts, further arguments to
  `scale_x_continuous()` / `scale_y_continuous()` (not `transform`).

- drop:

  For discrete scales, drop factor levels that do not occur in the data
  (default `TRUE`, as in ggplot2). `limits` overrides it.

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

Continuous position scales differ from ggplot2 in a few places:
descending `limits` reverse the axis, rows dropped for a missing other
position do not train the axis, `oob` squishes data values but not bar
edges, and a box plot box or histogram end bin that reaches past a limit
is kept; see [Differences from
ggplot2](https://r-vellum.github.io/vellumplot/articles/ggplot2-differences.html).

## Examples

``` r
vplot(mtcars) |> mark_point(x = wt, y = mpg) |> scale_x_continuous(limits = c(0, 6))

vplot(mtcars) |> mark_point(x = wt, y = mpg) |> scale_y_continuous(transform = "sqrt")
```
