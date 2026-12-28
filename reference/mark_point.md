# Add marks to a plot

Each `mark_*()` appends a drawing layer to a
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).
Encodings are bare column names (or expressions) captured with tidy
evaluation, e.g. `x = wt, y = mpg, color = hp`. Scalar values (e.g.
`size = 3`, `color = "red"`) are treated as constant aesthetics rather
than data mappings.

## Usage

``` r
mark_point(
  plot,
  ...,
  size = NULL,
  shape = NULL,
  position = "identity",
  auto = FALSE,
  seed = NULL,
  blend = NULL,
  effects = list(),
  sketch = NULL,
  data = NULL
)

mark_line(
  plot,
  ...,
  position = "identity",
  window = NULL,
  auto = FALSE,
  blend = NULL,
  effects = list(),
  sketch = NULL,
  data = NULL
)

mark_rule(
  plot,
  ...,
  position = "identity",
  blend = NULL,
  effects = list(),
  sketch = NULL,
  data = NULL
)

mark_bar(
  plot,
  ...,
  position = "stack",
  orientation = NA,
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

  Encodings: named channel expressions such as `x`, `y`, `color`,
  `fill`, `size`, `shape`, `alpha`. Stroked marks (line, step, segment,
  rule, linerange) also take `linewidth` and `linetype`. On
  `mark_line()`,
  [`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)
  and
  [`mark_segment()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md),
  `linewidth` may be **mapped** as well as set: see
  [`scale_linewidth()`](https://r-vellum.github.io/vellumplot/reference/scale_linewidth.md)
  for the tapered stroke that gives, and when it falls back to
  per-segment widths. Everywhere else `linewidth` is a constant. Every
  mark also takes `group`, which says which rows form one series without
  styling them: `mark_line(x = t, y = y, group = id)` draws one line per
  `id`. Without it, as in ggplot2, the interaction of every discrete
  `color`, `fill`, `pattern`, `linetype`, `shape`, `alpha`, `size` and
  `linewidth` mapping groups; a continuous colour never does, so a line
  mapped to one stays connected and changes colour along its length.
  `group = 1` makes the whole layer one group.

  An argument no mark reads (a typo such as `colr = cyl`, or a ggplot2
  aesthetic vellumplot does not draw, such as `stroke`) is left out with
  ggplot2's "Ignoring unknown aesthetics" or "Ignoring unknown
  parameters" warning. So is an aesthetic the mark does not draw, as its
  ggplot2 geom does not (`linetype` on a point, `fill` on text, `size`
  on a tile): it trains no scale and draws no legend, but a mapped one
  still groups the rows, as in ggplot2 (`mark_line(shape = cyl)` draws
  one line per `cyl`).

  `mark_rule()` takes `yintercept` (horizontal lines) and `xintercept`
  (vertical lines), a constant (`yintercept = 0`) or a mapped column
  (one line per row), and draws each across the whole panel. An `x` or
  `y` given instead is read as `xintercept` / `yintercept`, so
  `mark_rule(x = 0)` draws a vertical line at zero. For a line between
  two points use
  [`mark_segment()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md);
  for a sloped line,
  [`mark_abline()`](https://r-vellum.github.io/vellumplot/reference/mark_abline.md).

- size, shape:

  Convenience arguments for the point size (in mm) / shape; may be a
  constant or a mapped expression. A shape is a built-in marker
  (`"circle"`, `"square"`, `"triangle"`, `"diamond"`, `"plus"`,
  `"cross"`, `"triangle_down"`, `"star"`), its open or bordered variant
  (`"circle open"`, `"circle filled"`, ...; see
  [`scale_shape()`](https://r-vellum.github.io/vellumplot/reference/scale_shape.md)),
  a ggplot2 shape code (`shape = 1` is an open circle, `21` a circle
  filled with `fill` inside a `color` outline), or an **SVG icon** — a
  path `d` string or a `.svg` file — drawn as a crisp vector marker. A
  `.svg` file's icon is sized by the file's `viewBox`, as
  [`vellum::vl_svg_grob()`](https://r-vellum.github.io/vellum/reference/vl_svg_path.html)
  sizes it, and reading one needs the xml2 package. Use a literal string
  (or `!!` a variable holding one) for a constant icon, map `shape` and
  pass icons to
  [`scale_shape()`](https://r-vellum.github.io/vellumplot/reference/scale_shape.md),
  or map a column of icons with
  [`scale_shape_identity()`](https://r-vellum.github.io/vellumplot/reference/scale_color_identity.md).
  A bare variable or column of SVG paths is a mapping like any other,
  and warns.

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

- auto:

  For `mark_point()`, `mark_line()`,
  [`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
  [`mark_segment()`](https://r-vellum.github.io/vellumplot/reference/mark_segment.md),
  and
  [`mark_edges()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md),
  when `TRUE` and the layer has very many rows, automatically render it
  as a datashaded density raster (see
  [`mark_datashade()`](https://r-vellum.github.io/vellumplot/reference/mark_datashade.md))
  instead of individual vector marks: points bin into a density grid
  ([`vellum::vl_datashade()`](https://r-vellum.github.io/vellum/reference/vl_datashade.html)),
  dense lines/steps rasterise as connected polylines
  ([`vellum::vl_datashade_lines()`](https://r-vellum.github.io/vellum/reference/vl_datashade_lines.html)),
  and segments/edges as independent segments
  ([`vellum::vl_datashade_segments()`](https://r-vellum.github.io/vellum/reference/vl_datashade_lines.html)).
  The datashaded line/segment output is `dynspread`-ed so thin marks
  stay visible (see the `spread` argument of
  [`mark_datashade()`](https://r-vellum.github.io/vellumplot/reference/mark_datashade.md)).
  The fallback is skipped under a warped coordinate system
  ([`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
  /
  [`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md)),
  which draws the vector marks instead.

- seed:

  For `mark_point(position = "jitter")`, an optional integer seed making
  the jitter reproducible. The global RNG stream is restored afterwards.

- blend:

  Optional blend mode for compositing this layer against what is already
  drawn beneath it (the panel and earlier layers), one of the CSS
  `mix-blend-mode` names, e.g. `"multiply"`, `"screen"`, `"darken"`. The
  whole layer composites as one isolated group (not per element).

- effects:

  A list of layer render effects applied to the mark at draw time —
  [`glow()`](https://r-vellum.github.io/vellumplot/reference/glow.md),
  [`outline()`](https://r-vellum.github.io/vellumplot/reference/outline.md),
  and
  [`shadow()`](https://r-vellum.github.io/vellumplot/reference/shadow.md).
  Available on stroked and point marks.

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

- window:

  For `mark_line()`, an optional window (rolling / cumulative / offset)
  transform of `y` computed per group over rows ordered by `x`, before
  the line is drawn. Either an op name (`"mean"`, `"sum"`, `"median"`,
  `"min"`, `"max"`, `"cumsum"`, `"cummean"`, `"cummax"`, `"cummin"`,
  `"lag"`, `"lead"`, `"rank"`) or a list
  `list(op=, k=, align=, partial=)`: `k` is the window size (rolling;
  default 7) or shift (`lag`/`lead`; default 1), `align` is `"right"`
  (trailing, default), `"left"`, or `"center"`, and `partial` (default
  `TRUE`) computes at the edges from the shorter available window. For
  example `window = list(op = "mean", k = 7)` is a 7-point trailing
  average. A window computes on the data values in data order, also on a
  transformed or reversed axis: `"cumsum"` on a
  [`scale_y_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  axis is a running sum, and `"lag"` on a
  [`scale_x_reverse()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  axis still shifts by increasing `x`.

- orientation:

  For `mark_bar()`, `NA` (default) to infer it from the data, `"x"` for
  vertical bars along `x`, or `"y"` for horizontal bars along `y`.

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

`mark_bar()` draws bars from a zero baseline. With an explicit `y` it
uses the `y` values as heights; with no `y` it counts rows per category
(the `"count"` stat). When `color`/`fill` is mapped, grouped bars are
stacked by default; use `position = "dodge"` for side-by-side bars or
`"fill"` to normalise to 1. `width` sets the bar width in data units, as
in ggplot2 (a fraction of the band on a categorical axis, days on a date
axis); the default is 90% of the smallest gap between bars. Dodged bars
share it. `fill` fills the bars and a `color` given alongside it
outlines them (`fill = "steelblue", color = "white"`); a `color` alone
fills them. `fill = NA` leaves the bars hollow, as in ggplot2:
`fill = NA, color = "black"` draws their outlines only. The count stat
computes `count` and `prop`, the share of its group (or of the layer,
ungrouped), for use with
[`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md),
e.g. `y = after_stat(prop)`. `density` is an older name for `prop`. Map
`weight` to count each row by its weight instead of once (`weight = n`
draws the sum of `n` per category), as in ggplot2; a missing weight
counts as 0. A weight feeds the count only: it trains no scale and draws
no legend.

Bars are horizontal when `y` holds the categories, as in ggplot2: a `y`
with no `x` counts rows per `y` category (`mark_bar(y = class)`), and a
discrete `y` with a numeric or date `x` draws bars of length `x`
(`mark_bar(x = n, y = class)`). Stacking, `"fill"` and dodging then run
along y, and the zero baseline and the "count" title move to the x axis.
`orientation` forces either.

`mark_bar()` differs from ggplot2 in three places: counting a numeric
`x` draws a discrete axis, bars in free-scale facets are sized per
panel, and bars under
[`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
fill the whole band; see [Differences from
ggplot2](https://r-vellum.github.io/vellumplot/articles/ggplot2-differences.html).

## Mappings and settings

A mark argument is either a *mapping*, whose values go through a scale
and get a legend, or a *setting*, drawn as given with no legend:

- A literal (`color = "red"`, `size = 3`) is a setting.

- A bare name that is a column of the layer's data (`color = cyl`) is a
  mapping. The layer's data is its own `data =`, else the plot's.

- A bare name that is **not** a column, and holds a single value in the
  calling environment, is a setting, like the literal it holds:
  `ink <- "#f4eee0"; mark_line(color = ink)` draws in that colour with
  no legend. A non-column name holding a longer vector (one value per
  row) still maps. The check is made when the plot is drawn, against the
  data it is drawn with, so a column always wins over a variable of the
  same name.

- Any other expression (`color = factor(cyl)`) is a mapping.

- `I(x)` always sets: `color = I(ink)`. `!!x` injects the value, so it
  sets too.

- `.env$x` always maps an R value (`color = .env$label` puts `label` in
  a one-entry legend titled "label"), and `.data$x` always reads a
  column.

The name rule applies to the arguments that train a non-positional
scale: `color`, `fill`, `size`, `shape`, `alpha`, `linewidth`,
`linetype`, `pattern` and the graph `edge_*` channels. Positions,
`label` and the interactivity arguments (`tooltip`, `data_id`, ...) keep
their meaning.

Unlike ggplot2, a constant `color = NA` on a filled shape (`shape = 21`
to `25`) draws the point without an outline; see [Differences from
ggplot2](https://r-vellum.github.io/vellumplot/articles/ggplot2-differences.html).

## Stats

A mark that draws its rows as they are takes `stat =` in `...`, as a
ggplot2 geom does, and draws what the stat computes:
`mark_line(x = mpg, stat = "density")` draws a density curve,
`mark_area(x = mpg, stat = "bin")` a histogram's outline filled,
`mark_errorbar(x = cyl, y = mpg, stat = "summary")` each group's mean
and standard error,
`mark_tile(x = wt, y = mpg, stat = "bin_2d", fill = after_stat(count))`
a 2-D histogram, and
`mark_text(x = cyl, stat = "count", label = after_stat(count))` each
category's count. The stat's parameters go in `...` too (`bw = 2`,
`bins = 20`, `fun = "median"`), and
[`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md)
reads what it computes. The summary stat takes `fun`, `fun.data`,
`fun.min`, `fun.max` and `fun.args` as
[`mark_summary()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
does, and with none of them draws the mean and its standard error
(`fun.data = "mean_se"`), as ggplot2's `stat_summary()`; a range mark
given only `fun` is an error, as it would draw no range. The summary
stats summarise `x` per `y` when `y` is discrete and `x` is not, or when
the mark is given `orientation = "y"`, as
[`mark_summary()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
does. With only `x` or only `y` mapped, the bin, count and density stats
work along the mapped axis, and the other axis is titled `"count"` or
`"density"`. An
[`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md)
position (`y = after_stat(prop)`) maps no data, so
`mark_bar(x = cyl, y = after_stat(prop), stat = "count")` counts along
x.

The stats are those of the statistical marks, by their vellumplot or
ggplot2 names: `"count"`, `"sum"`, `"bin"`, `"bin_2d"`, `"density_2d"`,
`"hexbin"`, `"density"`, `"aggregate"`, `"summary"`, `"smooth"`,
`"quantile"`, `"ecdf"`, `"qq"`, `"qq_line"`, `"dotplot"`, `"ellipse"`
and `"hull"`. The cartesian marks take them: `mark_point()`,
`mark_line()`,
[`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
[`mark_area()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
`mark_bar()`,
[`mark_tile()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md),
[`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md),
[`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md),
[`mark_ribbon()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
[`mark_errorbar()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
[`mark_linerange()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
[`mark_pointrange()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
and
[`mark_crossbar()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md).
A mark that computes a stat of its own
([`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md),
[`mark_boxplot()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md),
...), a stat the mark cannot draw (`mark_errorbar(stat = "aggregate")`
has no `ymin` and `ymax`), and the stats of the box plot, violin,
ridgeline and half-eye, which only their own marks draw, are errors of
class `vellumplot_stat_mark` that say what is missing.

## Interactivity

Any mark accepts reserved, per-row arguments (captured like encodings,
via tidy evaluation) that make its elements addressable — and stylable —
by an interactive host without changing what a static render draws:

- `data_id` — a per-element **data key** (e.g. `data_id = model`).
  Emitted by the SVG backend as `data-key` on each element and returned
  by
  [`vellum::vl_scene_model()`](https://r-vellum.github.io/vellum/reference/vl_scene_model.html);
  it is the join key a host uses to map a hover/click back to a datum,
  and to link the same datum across views.

- `tooltip` — per-element tooltip text (a column expression or a
  constant), surfaced in `vl_scene_model()` metadata. On a statistical
  mark, `tooltip = after_stat(count)` (any
  [`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md)
  expression, also for the other arguments here) is evaluated against
  the stat's output, one value per drawn bar, bin or curve.

- `hover_group` — a field grouping elements for linked emphasis:
  hovering one element in a JS host (such as `vellumwidget`) emphasises
  every element with the same value.

- `hover_color`, `selected_color` — per-element outline colours applied
  by the host when the element is hovered / selected (a constant, or
  mapped from a column so different marks highlight differently). They
  override the widget-wide theme set by
  `vellumwidget::as_widget(hover_color=, selected_color=)`.

- `href` — a per-element link (a column expression or a constant). A JS
  host such as `vellumwidget` opens it in a new tab when the element is
  clicked (or Enter is pressed on it); it accepts `http://`, `https://`
  and relative URLs only and ignores any other scheme.

These are inert for PNG/PDF and for an SVG opened without a JS host: a
plot with none of them compiles and renders as if they were absent.
Declaring any of them without `data_id` gives the element a default key,
so it is still addressable. A default key names the panel, the layer and
the row (`"p1-1:l2:7"`: row 7 of layer 2 in the first panel), so it
never matches another layer's keys; give two layers the same `data_id`
to link them.

On a mark whose stat summarises rows (a histogram's bins, a density
curve, hexagons), an element stands for many rows. A value constant
within each bar or bin of a counting mark (`data_id = cyl` on
`mark_bar(x = factor(cyl))`), within each group (`tooltip = species` on
a per-species density), or within the whole layer, is kept on those
elements, and an
[`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md)
value is computed per element. A value that varies within the rows of
one element has no single value for it and is dropped with a warning; a
`data_id` dropped so leaves the elements a default key, so the values
that are kept still reach them.

How these flow into the vellum scene (the `vl_scene_model()` element
table, the SVG `data-key` / `data-vellum-*` attributes, and the reserved
`meta` key vocabulary) is described in vellum's [scene contract
article](https://r-vellum.github.io/vellum/articles/scene-contract.html).

## Examples

``` r
vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)


# Declare interactivity (inert on a static render):
df <- data.frame(wt = mtcars$wt, mpg = mtcars$mpg, model = rownames(mtcars))
vplot(df) |> mark_point(x = wt, y = mpg, tooltip = model, data_id = model)


# A stat drawn by another mark: a density curve as a line, and group means
# with their standard errors
vplot(mtcars) |> mark_line(x = mpg, stat = "density")

vplot(mtcars) |>
  mark_point(x = factor(cyl), y = mpg, alpha = 0.3) |>
  mark_errorbar(x = factor(cyl), y = mpg, stat = "summary", width = 0.2)
```
