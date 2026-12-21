# Position adjustments

Fine-grained control over how a mark's overlapping elements are placed.
Pass the result to a mark's `position` argument (e.g.
`mark_point(position = position_jitter(width = 0.2))`). A bare string
(`position = "dodge"`) still works and uses the defaults.

## Usage

``` r
position_nudge(x = 0, y = 0)

position_jitter(width = NULL, height = NULL, seed = NULL)

position_dodge(width = NULL, preserve = c("total", "single"))

position_dodge2(
  width = NULL,
  preserve = c("total", "single"),
  padding = 0.1,
  reverse = FALSE
)

position_stack(vjust = 1, reverse = FALSE)

position_fill(vjust = 1, reverse = FALSE)

position_sina(width = 0.8, seed = NULL)

position_jitterdodge(
  jitter.width = NULL,
  jitter.height = 0,
  dodge.width = 0.75,
  seed = NULL
)
```

## Arguments

- x, y:

  `position_nudge()` shift (in the axis's transformed units): one
  number, or one per row of the data, as in ggplot2. A shift per row
  needs a mark that draws one element per row (`stat = "identity"`); a
  box plot, violin or other mark that draws one shape per category takes
  one number.

- width, height:

  Maximum jitter (data units); `NULL` uses the default. For
  `position_sina()`, `width` is the spread as a fraction of the band.
  For `position_dodge()` and `position_dodge2()`, `width` is the total
  data-space width the elements at one x share; `NULL` (the default)
  uses the elements' own width (bars, boxes, error bars), and a point,
  text, label, line range or point range, which has none, is not dodged.

- seed:

  Optional integer seed for the random jitter.

- preserve:

  `position_dodge()`: `"total"` splits the dodge width between the
  groups present at each x; `"single"` gives each element the width of
  one group at the x with the most groups, counted over the whole layer
  (every facet panel), as in ggplot2. `position_dodge2()`: `"single"`
  gives every element the width of one slot at the x with the most
  elements, and keeps a sparser x's elements centred on it.

- padding:

  `position_dodge2()` gap between dodged elements, as a fraction of the
  element width.

- reverse:

  `position_dodge2()`: `TRUE` dodges the groups in reverse order.
  `position_stack()` / `position_fill()`: `TRUE` stacks the first group
  at the bottom instead of the top.

- vjust:

  `position_stack()` / `position_fill()`: where a point, text or label
  sits inside its stacked span, from `0` (bottom) to `1` (top).

- dodge.width, jitter.width, jitter.height:

  `position_jitterdodge()` dodge / jitter extents.

## Value

A `vellumplot_position` object for a mark's `position` argument.

## Details

- `position_nudge()` shifts every element by a constant amount in the
  axis's **transformed** units, as in ggplot2 — handy for offsetting
  labels from points. On a
  [`scale_y_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
  axis `y = 1` multiplies by 10, and a bar nudged along its length moves
  its base from 1 too; on a reversed axis a positive nudge still moves
  up. A nudge past a square-root axis's origin stops at zero. Along a
  discrete axis one unit is one category band, and the axis widens to
  the shifted marks (to the edges of bars and error bars), as in
  ggplot2.

- `position_jitter()` adds uniform random noise; `width`/`height` are
  the maximum shift in data units (default: 40% of the resolution),
  `seed` makes it reproducible.

- `position_dodge()` places grouped elements side by side; `width` is
  the total data-space width shared by the groups at one x (default: the
  elements' own width, such as a bar's 90% of the category band). As in
  ggplot2, only the groups present at an x share it: with
  `preserve = "total"` (the default) an x with fewer groups gets wider
  elements, while `preserve = "single"` keeps every element as wide as
  one group at the fullest x.

- `position_dodge2()` gives every element at an x its own slot (every
  row, not every group, as ggplot2's) and splits the band between them
  with a `padding` gap — so ragged groupings stay centred and evenly
  spaced. The gap is left out when no x holds more than one element.
  Elements dodge together when their extents overlap, so on a continuous
  axis bars of different widths still sit side by side. A bar, box or
  error bar dodges across its own width; a point, text, label, line
  range or point range has none, so it needs `width`. Its arguments
  follow ggplot2's order: `width`, `preserve`, `padding`, `reverse`.

- As in ggplot2, `position_dodge()` and `position_dodge2()` without a
  `width` leave a point, text, label, line range or point range where it
  is, with a warning.

- `position_jitterdodge()` dodges grouped elements, then jitters within
  each dodged slot (points over dodged boxes). As in ggplot2, the
  default `jitter.width` is 40% of the resolution divided by (the most
  groups at any x, over every facet panel, + 2), and there is no
  vertical jitter.

- `position_stack()` / `position_fill()` stack grouped elements sharing
  an x (`fill` normalises each stack to 1). Bars and areas take the
  stacked span; a point, text or label moves to a height inside its
  span: `vjust = 1` (the default) is the top, `0.5` the middle – so
  `mark_text(position = position_stack(vjust = 0.5))` centres labels on
  the segments of a stacked bar.

- `position_sina()` spreads each category's points along x by a
  quasirandom offset scaled to the local y-density, so the cloud traces
  the distribution's shape (ggforce's sina). `width` is the maximum
  spread as a fraction of the category band (default `0.8`).

- Along a discrete axis, `position_nudge()` moves box plots, violins,
  half-eyes, intervals, ridgelines, rainclouds and significance brackets
  whole, as it moves points and bars, and the axis widens to the edges
  of the moved box plots and violins, as in ggplot2.

## Examples

``` r
vplot(mtcars) |>
  mark_point(x = factor(cyl), y = mpg, position = position_jitter(width = 0.15))
```
