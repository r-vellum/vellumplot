# Control a scale's legend

`guides()` overrides the legend (guide) for one or more aesthetics
without respelling the whole `scale_*()`. Pass `"none"` (or
`guide_none()`) to hide a legend, `guide_legend()` to tweak a keyed
legend (reverse the key order, override the title, restyle the keys with
`override.aes`), `guide_colourbar()` to size, tick and style a
continuous colour bar, or `guide_coloursteps()` to style the segmented
bar a **binned** colour scale draws by default, as in ggplot2
(`guide_legend()` draws one key per break instead, as it does for a
continuous colour scale); on a continuous colour scale it draws one step
between each pair of breaks, as ggplot2 does.
[`guide_bins()`](https://r-vellum.github.io/vellumplot/reference/guide_bins.md)
draws a binned or continuous scale's keys with the bin boundaries on an
axis. Applies to the non-position legends (`color`/`fill`, `size`,
`shape`, `alpha`, `linetype`); for the position axes, pass
[`guide_axis()`](https://r-vellum.github.io/vellumplot/reference/guide_axis.md)
(or `"none"`) as `x` / `y`.

## Usage

``` r
guides(plot, ...)

guide_none()

guide_legend(
  title = NULL,
  reverse = FALSE,
  override.aes = NULL,
  nested = FALSE,
  position = NULL,
  direction = NULL
)

guide_colourbar(
  title = NULL,
  barwidth = NULL,
  barheight = NULL,
  ticks = TRUE,
  ticks.colour = "white",
  label.position = NULL,
  n.breaks = NULL,
  reverse = FALSE,
  position = NULL,
  direction = NULL
)

guide_colorbar(
  title = NULL,
  barwidth = NULL,
  barheight = NULL,
  ticks = TRUE,
  ticks.colour = "white",
  label.position = NULL,
  n.breaks = NULL,
  reverse = FALSE,
  position = NULL,
  direction = NULL
)

guide_coloursteps(
  title = NULL,
  barwidth = NULL,
  barheight = NULL,
  ticks = FALSE,
  ticks.colour = "white",
  label.position = NULL,
  reverse = FALSE,
  position = NULL,
  show.limits = NULL,
  direction = NULL
)

guide_colorsteps(
  title = NULL,
  barwidth = NULL,
  barheight = NULL,
  ticks = FALSE,
  ticks.colour = "white",
  label.position = NULL,
  reverse = FALSE,
  position = NULL,
  show.limits = NULL,
  direction = NULL
)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- ...:

  Named by aesthetic, e.g.
  `guides(color = "none", shape = guide_legend(reverse = TRUE))`. A
  guide may be named by a string, as in ggplot2: `"legend"`,
  `"colourbar"` (`"colorbar"`), `"coloursteps"` (`"colorsteps"`),
  `"bins"`, `"bivariate"`, `"axis"` or `"axis_logticks"` stands for that
  `guide_*()` function with its defaults, and `"none"` for
  `guide_none()`. `x.sec` and `y.sec` take the secondary axes' guides,
  [`guide_axis()`](https://r-vellum.github.io/vellumplot/reference/guide_axis.md)
  or `"none"`, over a `sec_axis(guide = )`; on a scale with no
  `sec.axis` an axis guide duplicates the primary axis (continuous,
  discrete or date), as in ggplot2 (see
  [`sec_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)).

- title:

  An axis/legend title override, or `NULL` to keep the default.

- reverse:

  Reverse the order of the legend keys / the colour bar.

- override.aes:

  A named list of aesthetics to force on the legend **keys**,
  independent of the plotted data — the classic "make faint, small
  points legible in the key" fix. Recognised names: `size` (mm),
  `alpha`, `colour`/`color`, `fill`, `shape`, and `linewidth`. For
  example `override.aes = list(size = 5, alpha = 1)` draws big, opaque
  keys over a scatter of tiny translucent points. `NULL` (default)
  leaves the keys as drawn from the data.

- nested:

  For a **size** legend, draw the keys as concentric, bottom-aligned
  circles (a proportional-symbol / "bubble" legend) with a leader from
  each circle to its label, instead of stacked rows. Best with a wide
  size range (e.g. `scale_size(range = c(2, 12))`) so the circles are
  large enough to read; ignored by non-size legends. Drawn for a
  vertical legend (a horizontal one keeps the stacked keys).

- position:

  Where this legend goes: `"right"`, `"left"`, `"top"`, `"bottom"` or
  `"inside"` (over the panels, at `theme(legend.position.inside = )` /
  `legend.justification`), or `"panel"`: beside each facet panel, on the
  side `theme(legend.position = )` names (right by default; inside each
  panel when the theme puts legends inside) and justified along the
  panel edge by `legend.justification`. A scale resolved `"independent"`
  across panels
  ([`resolve_scale()`](https://r-vellum.github.io/vellumplot/reference/resolve_scale.md))
  draws each panel's legend there by default; a shared scale placed
  `"panel"` repeats its legend beside every panel. `NULL` (default)
  follows `theme(legend.position = )` (and `"panel"` for an independent
  scale). A guide's own position overrides the theme for that legend
  only, as in ggplot2 3.5, so legends can sit on different sides of one
  plot; legends at one position stack as usual. A legend at the top or
  bottom is laid out horizontally by default.
  `theme(legend.position = "none")` still hides every legend. Two
  legends that would merge (one variable, one title) only merge when
  they share a position.

- direction:

  The legend's own direction: `"vertical"` (keys stacked top to bottom,
  a colour bar running up) or `"horizontal"` (keys in a row, a bar
  running right). `NULL` (default) follows `theme(legend.direction = )`,
  and without that the legend's place: horizontal above or below the
  panels, vertical beside or inside them.

- barwidth, barheight:

  The colour bar's own width and height, in millimetres
  (`guide_colourbar()`). `barheight` sets the bar's **length** on the
  default vertical bar (and its thickness on a horizontal one);
  `barwidth` its thickness (and the bar length on a horizontal legend).
  `NULL` follows `theme(legend.key.width = , legend.key.height = )`
  where the theme sets them, and auto-sizes otherwise.

- ticks:

  Draw the break ticks on the colour bar? (Default `TRUE` for
  `guide_colourbar()`, `FALSE` for the segmented `guide_coloursteps()`.)

- ticks.colour:

  Colour of the break ticks (default `"white"`).

- label.position:

  Which side of the colour bar the labels sit: `"right"` (default) or
  `"left"` of a vertical bar (a legend beside the panels), `"bottom"`
  (default) or `"top"` of a horizontal one (a legend above or below
  them, or one given `direction = "horizontal"`). The break ticks reach
  in from the labels' side. A side that does not fit the bar's direction
  is an error, as in ggplot2.

- n.breaks:

  Roughly how many ticks (and labels) to put on a **continuous** colour
  bar — a target, not a promise: the break algorithm prefers round
  numbers over the bar's range and returns whatever count reads best
  near the one asked for, so `n.breaks = 4` may draw 3 or 5 rather than
  tick a value like 23.33. `NULL` (default) keeps the automatic count.
  An explicit `breaks =` on the scale names the values that get a tick
  and outranks this; so does `labels =`, which is paired with those
  breaks.

  There is deliberately no `nbin` argument (ggplot2's band count for the
  gradient). The bar is drawn as one real gradient fill, not a stack of
  rectangles approximating one, so it has no bands to count; the
  segmented look is `guide_coloursteps()`: on a binned scale the
  segments are the scale's own bins, on a continuous one the spans
  between its breaks.

- show.limits:

  For `guide_coloursteps()`, label the outer ends of the bar (`TRUE`) or
  only the boundaries between steps (`FALSE`). `NULL` (default) follows
  the scale's `show.limits` (default `FALSE`, as in ggplot2), for the
  ggplot2-style binning; the classic styles (quantile, jenks, ...) label
  every boundary. A continuous scale has no `show.limits`, so `NULL`
  labels only the boundaries between steps.

## Value

`guides()`: the modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).
`guide_none()` / `guide_legend()`: a guide specification for use inside
`guides()`.

## Examples

``` r
vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = factor(cyl)) |>
  guides(color = "none")


vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = factor(cyl)) |>
  guides(color = guide_legend(reverse = TRUE))


# legible keys over faint, tiny points
vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = factor(cyl), alpha = 0.15, size = 0.6) |>
  guides(color = guide_legend(override.aes = list(size = 5, alpha = 1)))


# a taller, wider colour bar with left-side labels and no ticks
vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = hp) |>
  guides(color = guide_colourbar(
    barwidth = 8, barheight = 60, ticks = FALSE, label.position = "left"
  ))


# about four ticks on the bar instead of the automatic count
vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = hp) |>
  guides(color = guide_colourbar(n.breaks = 4))


# a binned colour scale as a segmented bar
vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = hp) |>
  scale_color_binned() |>
  guides(color = guide_coloursteps())


# a proportional-symbol (nested-circle) size legend
vplot(mtcars) |>
  mark_point(x = wt, y = mpg, size = hp) |>
  scale_size(range = c(2, 12)) |>
  guides(size = guide_legend(nested = TRUE))


# one legend at the bottom, the other on the (theme's default) right
vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = factor(cyl), size = hp) |>
  guides(color = guide_legend(position = "bottom"))
```
