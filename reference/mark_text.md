# Text marks

`mark_text()` draws the `label` aesthetic as text at each `(x, y)`;
`mark_label()` adds a filled rounded background behind each label.
`size` is the font size in points; `angle` (degrees) may be mapped or
constant.

## Usage

``` r
mark_text(
  plot,
  ...,
  position = "identity",
  stat = "identity",
  size = NULL,
  family = NULL,
  fontface = NULL,
  hjust = "centre",
  vjust = "centre",
  angle = NULL,
  nudge_x = 0,
  nudge_y = 0,
  repel = FALSE,
  box_padding = 1,
  point_padding = 1,
  min_segment_length = 2,
  seed = NULL,
  effects = list(),
  blend = NULL,
  parse = FALSE,
  data = NULL
)

mark_label(
  plot,
  ...,
  position = "identity",
  stat = "identity",
  size = NULL,
  family = NULL,
  fontface = NULL,
  hjust = "centre",
  vjust = "centre",
  angle = NULL,
  nudge_x = 0,
  nudge_y = 0,
  fill = NULL,
  border_color = NULL,
  text_color = NULL,
  label_padding = NULL,
  label_radius = NULL,
  repel = FALSE,
  box_padding = 1,
  point_padding = 1,
  min_segment_length = 2,
  seed = NULL,
  effects = list(),
  blend = NULL,
  sketch = NULL,
  parse = FALSE,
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

  Encodings (tidy-eval): `x`, `y`, `label` (+ `color`, `angle`; and for
  `mark_label()` `linewidth`, in lwd units, and `linetype` for the box
  border).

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

- stat:

  `"identity"` (default) to place each label at its row's position,
  `"count"` to count rows per category first (see Details), or another
  stat to label what it computes, as for
  [`mark_point()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)'s
  `stat`.

- size:

  Font size in points.

- family, fontface:

  Font family / face (`"plain"`, `"bold"`, `"italic"`, `"bold.italic"`):
  one value, or a column of the data, which sets each label's own font
  as ggplot2's `aes(family = , fontface = )` does.

- hjust, vjust:

  Horizontal / vertical justification (constant; `"left"`, `"centre"`,
  `"right"`, `"bottom"`, `"top"`, or numeric in `[0, 1]`). `"inward"`
  justifies each label towards the centre of the panel and `"outward"`
  away from it, by where its anchor sits, as in ggplot2; a repelled
  label stays centred. The lines of a multi-line label line up by
  `hjust`, as in ggplot2: left for 0, centred for 0.5, right for 1 (a
  value in between takes the nearest).

- angle:

  Text rotation in degrees.

- nudge_x, nudge_y:

  Shift each label by an exact absolute distance in millimetres along
  the data x / y axis (`+x` right, `+y` up on ordinary axes; under
  [`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  `nudge_x` moves vertically and `nudge_y` horizontally, and on a
  reversed axis a positive nudge points toward larger values, as in
  ggplot2), device-resolved so the nudge is constant regardless of scale
  or panel aspect. Default `0`.

- repel:

  Move overlapping labels apart (force-directed, ggrepel-style), with
  leader lines to the points? Works under facets and any coord (not
  inside a composition, whose plots are drawn without repel).

- box_padding:

  Extra space (mm) kept around each label box during repulsion.

- point_padding:

  Ignored, with a warning when given: the repulsion solver pads every
  label by `box_padding`. Kept so code ported from ggrepel runs.

- min_segment_length:

  Shortest leader line (mm) worth drawing; a label that barely moved
  gets none.

- seed:

  Ignored, with a warning when given: the repel layout is deterministic,
  so there is nothing for a seed to vary. Kept so code ported from
  ggrepel runs.

- effects:

  A list of layer render effects applied to the mark at draw time —
  [`glow()`](https://r-vellum.github.io/vellumplot/reference/glow.md),
  [`outline()`](https://r-vellum.github.io/vellumplot/reference/outline.md),
  and
  [`shadow()`](https://r-vellum.github.io/vellumplot/reference/shadow.md).
  Available on stroked and point marks.

- blend:

  Optional blend mode for compositing this layer against what is already
  drawn beneath it (the panel and earlier layers), one of the CSS
  `mix-blend-mode` names, e.g. `"multiply"`, `"screen"`, `"darken"`. The
  whole layer composites as one isolated group (not per element).

- parse:

  If `TRUE`, each label is read as R's plotmath notation and typeset as
  math (see
  [`vl_plotmath()`](https://r-vellum.github.io/vellumplot/reference/vl_tex.md)),
  as in ggplot2. A `label` can also be a rich label itself: one
  [`vl_md()`](https://r-vellum.github.io/vellumplot/reference/vl_md.md)
  or
  [`vl_tex()`](https://r-vellum.github.io/vellumplot/reference/vl_tex.md)
  label for every row, or a list with one per row.

- data:

  Optional layer data frame; overrides the plot data for this layer. A
  function, or a one-sided formula such as `~ subset(.x, cyl == 4)`, is
  applied to the plot data, as in ggplot2: the layer draws the data
  frame it returns.

- fill:

  For `mark_label()`, the label background: a constant colour, or a
  mapped encoding (e.g. `fill = group`) coloured through the fill/colour
  scale. Default: the theme's paper colour (white; see
  [`element_geom()`](https://r-vellum.github.io/vellumplot/reference/element_geom.md)).

- border_color:

  For `mark_label()`, the colour of the box border: `NULL` (the default)
  draws it in each label's `color`, as ggplot2's `border.colour`; `NA`
  draws no border.

- text_color:

  For `mark_label()`, one colour for the text, as ggplot2's
  `text.colour`. `NULL` (the default) draws the text in the label's
  `color`, like its border.

- label_padding, label_radius:

  For `mark_label()`, the space between the text and each side of its
  box, and the radius of the box's corners: a
  [`vellum::vl_unit()`](https://r-vellum.github.io/vellum/reference/vl_unit.html)
  (a `"line"` is a line of 12 pt text) or a bare number of millimetres.
  `NULL` (the default) is ggplot2's `label.padding` and `label.r`, 0.25
  and 0.15 lines of the label's own text, so the box grows with the text
  (at 8 pt, 0.85 mm and 0.51 mm). As in ggplot2, the box is as tall as
  the text's capitals plus the padding above and below, and the padding
  is never less than the depth of the font's descenders. `label_padding`
  sizes the box that is drawn; `box_padding` is extra room kept around
  that box when `repel` moves labels apart, and draws nothing.

- sketch:

  A
  [`vl_sketch()`](https://r-vellum.github.io/vellumplot/reference/vl_sketch.md)
  spec giving this layer a hand-drawn look (wobbly outlines, hachure
  fills), `NA`/`FALSE` to force it crisp (overriding a plot-wide
  [`theme_sketch()`](https://r-vellum.github.io/vellumplot/reference/theme_sketch.md)),
  or `NULL` (default) to inherit. Geometry marks accept it; text,
  raster, hex and datashade marks do not.

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

As in ggplot2 4.0's `geom_label()`, each label's box has a border in the
label's `color`. Set `linewidth` (in `...`) to change its width,
`border_color` its colour, and `linewidth = 0` or `border_color = NA` to
draw the box without one. `linewidth` is in lwd units (1/96 inch), as
for every other vellumplot outline, not ggplot2's millimetres: the
default, `0.25 * 72.27 / 25.4` (about 0.71), draws ggplot2's 0.25 mm
border. The border's `linewidth` and `linetype` may be constants or
mapped. `text_color` inks the text in its own colour, leaving `color` to
the border.

The `label` for `mark_text()` may be plain text (embedded newlines `\n`
wrap onto stacked lines) or rich
[`vellum::vl_md()`](https://r-vellum.github.io/vellum/reference/vl_md.html)
labels — map `label = vl_md(<expr>)` for a per-datum styled label
(bold/italic/super-/subscript/colour). (Rich labels are not yet
supported by `mark_label()`'s background box.)

Set `repel = TRUE` to move overlapping labels apart with a
force-directed layout (like ggrepel), drawing a thin leader line back to
each label's point. Repulsion is resolved exactly against the true
rendered panel size, so it does not depend on the data scale. It is
currently limited to a single cartesian panel (no facets / composition /
polar).

With `stat = "count"` the labels count rows per category, as
`geom_text(stat = "count")` does: `label = after_stat(count)` writes
each bar's count at its end (`vjust = -0.5` lifts it clear), and with a
grouping `position = position_stack(vjust = 0.5)` centres it on each
stacked segment. A `y` with no `x` counts along y, for horizontal bars.

Stacked and dodged labels follow the bars they annotate: with a discrete
`y` and a numeric `x` they stack along x and dodge along y, as on
horizontal bars (also for
[`mark_point()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)).

## Examples

``` r
vplot(mtcars) |> mark_text(x = wt, y = mpg, label = rownames(mtcars))

d <- data.frame(x = 1:3, y = 1:3, f = c("alpha[1]", "beta^2", "sqrt(gamma)"))
vplot(d) |> mark_label(x = x, y = y, label = f, parse = TRUE)

vplot(mtcars) |> mark_point(x = wt, y = mpg) |>
  mark_text(x = wt, y = mpg, label = rownames(mtcars), nudge_y = 2)

# each bar's count at its end
vplot(mtcars) |>
  mark_bar(y = factor(cyl)) |>
  mark_text(y = factor(cyl), label = after_stat(count), stat = "count", hjust = -0.5)
```
