# Label the outliers

`mark_outlier_label()` labels only the **outlying** points — the
extremes, where the story usually is — instead of every datum. It keeps
the rows whose `y` is an outlier (per colour/fill group, and on a
discrete `x` per category, as each box of
[`mark_boxplot()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
is judged) and labels just those, repelled apart with the same solver as
[`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md).
Layer it over the raw points. A discrete `alpha`, `size` or `linewidth`
styles the labels without splitting the groups outliers are judged
within.

## Usage

``` r
mark_outlier_label(
  plot,
  ...,
  position = "identity",
  method = c("iqr", "sd"),
  k = 1.5,
  size = NULL,
  repel = TRUE,
  box_padding = 1,
  min_segment_length = 2,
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

  Encodings (tidy-eval): `x`, `y`, an optional `label` (what to write on
  each outlier), and optionally `color` / `fill` to detect outliers
  within each group.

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

- method:

  Outlier rule: `"iqr"` (Tukey's, the default) or `"sd"`.

- k:

  Threshold multiplier — IQR whisker length (default `1.5`) or number of
  standard deviations.

- size:

  Font size in points.

- repel:

  Move overlapping labels apart (force-directed, ggrepel-style), with
  leader lines to the points? Works under facets and any coord (not
  inside a composition, whose plots are drawn without repel).

- box_padding:

  Extra space (mm) kept around each label box during repulsion.

- min_segment_length:

  Shortest leader line (mm) worth drawing; a label that barely moved
  gets none.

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

The default `method = "iqr"` flags `y` outside
`[Q1 - k*IQR, Q3 + k*IQR]` (the boxplot whisker rule); `method = "sd"`
flags `|y - mean| > k * sd`. Map a `label` to name each outlier; with
none mapped, the outlier's `y` value is the label. On a transformed `y`
scale
([`scale_y_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md))
the rule applies to the transformed values, as
[`mark_boxplot()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)'s
does, while the default label stays the data value.

## See also

[`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md),
[`mark_boxplot()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)

## Examples

``` r
vplot(mtcars) |>
  mark_point(x = wt, y = mpg) |>
  mark_outlier_label(x = wt, y = mpg, label = rownames(mtcars))
```
