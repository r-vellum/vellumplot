# Plot themes

Control the non-data look of a plot. `theme_gray()` is the default (grey
panel, white gridlines); `theme_minimal()` drops the panel fill for
light gridlines on the page; `theme_bw()` is a white panel with light
grey gridlines in a dark grey frame (`theme_light()` and
`theme_linedraw()` frame theirs too); `theme_classic()` has axis lines
and no gridlines; `theme_void()` strips everything but the marks,
legend, and titles, with no plot margin (as in ggplot2);
`theme_cyberpunk()` is a dark neon theme (see Details). As in ggplot2
4.0, the legend keys sit on boxes of the panel background (`legend.key`
inherits `panel.background`): grey in `theme_gray()`, white in
`theme_bw()`, none in `theme_minimal()`;
`theme(legend.key = element_blank())` drops them.

## Usage

``` r
theme_gray(plot, base_size = 11, base_family = "")

theme_minimal(plot, base_size = 11, base_family = "")

theme_bw(plot, base_size = 11, base_family = "")

theme_classic(plot, base_size = 11, base_family = "")

theme_void(plot, base_size = 11, base_family = "")

theme_light(plot, base_size = 11, base_family = "")

theme_dark(plot, base_size = 11, base_family = "")

theme_linedraw(plot, base_size = 11, base_family = "")

theme_cyberpunk(plot, base_size = 11, base_family = "")

theme(plot, ...)

set_theme(
  plot,
  panel_bg = NULL,
  grid_col = NULL,
  label_col = NULL,
  strip_bg = NULL
)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md),
  or a
  [`vtable()`](https://r-vellum.github.io/vellumplot/reference/vtable.md),
  which takes its colours and font from the theme. `theme()` also
  accepts a `PlotComposition`, setting the figure-level chrome (title
  bands, collected legend, panel spacing, tags).

- base_size:

  Base text size in points (default 11). Every text element is sized
  relative to it, so `theme_gray(base_size = 14)` scales titles, axis
  text, legend text and strips together.

- base_family:

  Base font family for all text; `""` (default) keeps the system
  default.

- ...:

  Named theme elements, e.g. `plot.title = element_text(size = 16)`,
  `panel.grid.minor = element_blank()`, or settings like
  `legend.position`, one of `"right"` (default), `"left"`, `"top"`,
  `"bottom"`, `"none"`, or `"inside"`. An inside legend sits over the
  panels at `legend.position.inside = c(x, y)` (fractions of the panel
  area; the older `legend.position = c(x, y)` works too), its
  `legend.justification` point (`c(x, y)` or words such as
  `c("right", "top")`, defaulting to the position) on that spot. An
  inside legend stays inside the panel area (all the panels of a faceted
  plot, or of a composition cell): one too large for it wraps its keys
  into more columns (legends set side by side with
  `legend.box = "horizontal"` wrap into rows), then shrinks its keys to
  the height of a label line, and one that still does not fit is left
  out with a warning, as a legend beside the panels is; one whose
  justification would hang it past an edge moves back inside. Its outer
  `legend.margin` may still hang over the edge. A legend placed wholly
  outside the panel area (a position below 0 or above 1, or e.g.
  `c(1, 0.5)` justified `c(0, 0.5)`) is left where it is. ggplot2 keeps
  every legend's own size and place, so there it can run off the panels
  or the page. `"auto"` puts the legend inside the panels at a spot
  their marks leave empty: a corner, else the middle of an edge, else
  any clear spot, keeping 1 mm clear of the ink; where no spot is clear
  it goes on the right. A faceted plot's legend is placed on the panel
  area as a whole, so an empty facet slot can take it. ggplot2 has no
  `"auto"`; this follows matplotlib's `loc = "best"`. A plot in a
  composition has its auto legend on the right; an animation places it
  once, from the whole plot, and keeps it there in every frame. Legends
  drawn beside each facet panel (`guide_legend(position = "panel")`) sit
  on the side `legend.position` names, justified along the panel edge by
  `legend.justification` (e.g. `"top"` aligns a legend right of a panel
  with the panel's top). With an inside position they sit inside each
  panel, and each fits its own panel as an inside legend fits the panel
  area; where they are left out, one warning says so. One placed outside
  its panel on purpose keeps its size and place, so it may cover the
  neighbouring panel. `panel.border` (an
  [`element_rect()`](https://r-vellum.github.io/vellumplot/reference/element.md),
  blank by default) frames each panel, drawn over its marks; as in
  ggplot2 4.0 its fill is ignored. It is clipped to the panel, so half
  its stroke shows, and a
  [`clip_to()`](https://r-vellum.github.io/vellumplot/reference/clip.md)
  or
  [`set_mask()`](https://r-vellum.github.io/vellumplot/reference/clip.md)
  mask masks it along with the panel background.
  `geom = element_geom(ink, paper, accent)` sets the default colours of
  unmapped marks (see
  [`element_geom()`](https://r-vellum.github.io/vellumplot/reference/element_geom.md)).
  Tick labels, axis titles and axis lines have an element per side too:
  `axis.text.x.bottom` and `axis.text.x.top`, `axis.text.y.left` and
  `axis.text.y.right`, likewise `axis.title.*` and `axis.line.*`, each
  inheriting from its axis's (`axis.text.x`, ...), so
  `theme(axis.text.x.top = element_text(colour = "red"))` colours only a
  secondary x axis's labels. Axis ticks have an element per side, as in
  ggplot2: `axis.ticks.x.bottom` and `axis.ticks.y.left` for the primary
  axes, `axis.ticks.x.top` and `axis.ticks.y.right` for a secondary axis
  (`sec.axis =`), each inheriting from `axis.ticks.x` or `axis.ticks.y`,
  so `theme(axis.ticks.x.top = element_blank())` removes only the ticks
  of a secondary x axis. Minor ticks (`guide_axis(minor.ticks = TRUE)`)
  have their own elements, `axis.minor.ticks.x.bottom`,
  `axis.minor.ticks.x.top`, `axis.minor.ticks.y.left` and
  `axis.minor.ticks.y.right`, each inheriting from the tick element of
  its side. `axis.ticks.length` sets the length of all ticks (mm,
  default 1.5); as in ggplot2, `axis.ticks.length.x` and
  `axis.ticks.length.y` override it per axis, and
  `axis.ticks.length.x.bottom`, `axis.ticks.length.x.top`,
  `axis.ticks.length.y.left` and `axis.ticks.length.y.right` per side.
  Minor ticks take `axis.minor.ticks.length` (default `rel(0.75)`), with
  the same `.x`, `.y` and per-side forms. Each of these takes a length
  in mm or a
  [`rel()`](https://r-vellum.github.io/vellumplot/reference/rel.md) of
  the length it inherits; a relative minor length scales the major
  length of its side, so `axis.minor.ticks.length = rel(0.5)` makes
  every minor tick half as long as the major ticks beside it. `NULL`
  unsets one, so it inherits again. As in ggplot2, ticks point out of
  the panel, and a negative length points them into it. The layout makes
  room for each side's own length, or for its minor ticks when they are
  longer (or for the long ticks of
  [`guide_axis_logticks()`](https://r-vellum.github.io/vellumplot/reference/guide_axis.md));
  a side whose ticks are blank or point inward takes none, and an axis
  whose labels are blank keeps the room of its ticks. Legend geometry is
  tunable via `legend.key.size` (key/swatch side, mm),
  `legend.key.width` and `legend.key.height` (the keys' width and
  height, mm, each `legend.key.size` unless set, as in ggplot2; a colour
  bar set by them is `legend.key.width` thick and five
  `legend.key.height`s long upright, `legend.key.height` thick and five
  `legend.key.width`s long lying down, as in ggplot2 4, unless its guide
  sets `barwidth` or `barheight`; a bar neither sets is sized to its
  labels. A small `legend.key.height` makes an upright bar short, and
  its labels may then overlap: give the guide a `barheight`, or fewer
  breaks), `legend.key.point.min` (the smallest radius, mm, a point key
  of a layer with a constant `size` is drawn at, default 1 – an unsized
  point's radius – so tiny points keep readable keys; a size legend
  keeps its mapped sizes), `legend.spacing` (gap between stacked guides,
  mm), and `legend.margin` (inset around the legend block, one or four
  millimetres, `t, r, b, l`). `legend.direction` (`"horizontal"` or
  `"vertical"`) lays every legend out in that direction, as in ggplot2;
  `NULL` (the default) follows each legend's place, horizontal above or
  below the panels and vertical beside or inside them. A guide's own
  `direction =`
  ([`guide_legend()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  and the other legend guides) outranks it. `legend.box` (`"horizontal"`
  or `"vertical"`) sets how the legends on one side are arranged: in a
  row or in a column. `NULL` (the default) follows the side, as in
  ggplot2: a row above or below the panels, a column beside or inside
  them. A row of legends beside the panels (or a column above or below
  them) does not wrap, and sits as one block justified along its side.
  `legend.box.just` places each legend across that arrangement, as
  `legend.justification` places the legend (`"top"`, `"bottom"`,
  `"left"`, `"right"`, `"center"` or a numeric `c(x, y)`): `"bottom"`
  aligns the feet of a row of legends, `"right"` the right edges of a
  column. `NULL` (the default) aligns the tops of a row and the left
  edges of a column. `panel.spacing` (mm, default 1.6) is the room
  between facet panels; as in ggplot2, `panel.spacing.x` sets it between
  the panel columns and `panel.spacing.y` between the rows (`NULL`:
  `panel.spacing`). Every length among these settings (the margins,
  spacings, key sizes and tick lengths) also takes an absolute grid
  unit, or a sum of them, converted to mm, so ported ggplot2 code such
  as `plot.margin = ggplot2::margin(1, 1, 1, 1, "cm")` or
  `legend.key.size = grid::unit(1, "cm")` works; a relative unit
  (`"npc"`, `"lines"`) has no fixed length and is refused. A margin side
  given as `NA` (as
  [`ggplot2::margin_part()`](https://ggplot2.tidyverse.org/reference/element.html)
  gives the sides it leaves out) keeps the margin it is laid over.
  `strip.clip` sets whether facet strip text is clipped to its strip, as
  in ggplot2: `"inherit"` (the default) and `"on"` clip it at the
  strip's edge; `"off"` lets it run past the strip (a neighbouring strip
  drawn after it still paints over it, as in ggplot2). With clipping on,
  a plain label wider than its wrap or column strip wraps to the strip's
  width, and the strip grows to fit it (see "Long strip labels" in
  [`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  for when it cannot); with `"off"` it stays on one line.
  `labeller = label_wrap_gen()` wraps by character count instead. As in
  ggplot2, `strip.text.x` and `strip.background.x` style the strips of
  [`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  and the column strips of
  [`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md),
  and `strip.text.y` and `strip.background.y` its row strips, each
  inheriting from `strip.text` or `strip.background`. A row strip's text
  is turned by `strip.text.y`'s `angle`: 90 by default (reading up),
  `-90` reading down as in ggplot2, `0` level, its strip as wide as its
  widest label; `strip.text.x`'s `angle` turns the wrap and column
  strips likewise, the strip as tall as its tallest turned label (a
  turned label does not wrap). A margin set on `strip.text` reaches both
  unless one sets its own, and fills the sides one leaves `NA`.
  `strip.placement` sets where the top facet strips go when the plot has
  a secondary x axis on top, and the right strips of
  [`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
  when it has a secondary y axis, as in ggplot2: `"inside"` (the
  default) puts them between the axis and the panels, `"outside"`
  between the axis's title and its labels. `plot.title.position` sets
  what the title and subtitle align with, as in ggplot2: `"panel"` (the
  default) spans the panels, so a left-aligned title starts at the
  panels' left edge; `"plot"` spans the whole plot, so it starts at the
  plot's margin, left of the axis. The tag keeps the plot's top-left
  corner either way. `plot.caption.position` does the same for the
  caption.

- panel_bg, grid_col, label_col, strip_bg:

  Colours (or `NA` to draw nothing) for the panel background, gridlines,
  axis-label/legend text, and facet strip background.

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

`theme()` overrides individual elements on top of the current theme
using
[`element_text()`](https://r-vellum.github.io/vellumplot/reference/element.md)
/
[`element_line()`](https://r-vellum.github.io/vellumplot/reference/element.md)
/
[`element_rect()`](https://r-vellum.github.io/vellumplot/reference/element.md)
/
[`element_blank()`](https://r-vellum.github.io/vellumplot/reference/element.md).
`set_theme()` is a small back-compatible shortcut for the most common
colours. On a plot with no theme of its own, both apply on top of the
default theme chosen when the plot is drawn (the brand theme under
`options(vellumplot.brand)`, see
[`theme_brand()`](https://r-vellum.github.io/vellumplot/reference/theme_brand.md),
else `theme_gray()`).

`theme_cyberpunk()` sets a dark canvas with dim neon gridlines and a
bright neon default palette (both discrete and continuous), in the
spirit of [mplcyberpunk](https://github.com/dhaitz/mplcyberpunk). It
pairs with the
[`glow()`](https://r-vellum.github.io/vellumplot/reference/glow.md)
layer effect and
[`vl_linear_gradient()`](https://r-vellum.github.io/vellumplot/reference/gradients.md)
fills for the full neon look; the palette is only a *default*, so
`scale_*` overrides still win. Unmapped marks draw in the light
foreground colour (`element_geom(ink = "#c7d0f0")`), with smooths and
contours in neon cyan.

## Examples

``` r
vplot(mtcars) |> mark_point(x = wt, y = mpg) |> theme_minimal()

vplot(mtcars) |>
  mark_point(x = wt, y = mpg) |>
  theme(panel.grid.minor = element_blank(), legend.position = "none")


# a legend tucked into the top-right corner of the panel
vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = factor(cyl)) |>
  theme(legend.position = "inside", legend.justification = c(1, 1))
```
