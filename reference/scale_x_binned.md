# Binned position scales

`scale_x_binned()` / `scale_y_binned()` cut a continuous position
variable into bins: axis ticks fall at the bin **boundaries** and each
datum is drawn at its bin **centre**. Breaks use the same classification
as the binned colour scales (`style`/`n`; `classInt` for jenks/fisher/…
— a Suggest). Handy to summarise a dense continuous axis, or to place
[`mark_bar()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
on a binned continuous `x`.

## Usage

``` r
scale_x_binned(
  plot,
  style = "pretty",
  n = 10,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  guide = NULL,
  show.limits = FALSE
)

scale_y_binned(
  plot,
  style = "pretty",
  n = 10,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  guide = NULL,
  show.limits = FALSE
)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- style:

  Binning style: `"pretty"` (default), `"equal"`, `"quantile"`, or a
  `classInt` style.

- n:

  Target number of bins.

- breaks:

  Explicit bin boundaries (overrides `style`/`n`),
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  (the default) to compute them, or `NULL` for no ticks, labels or grid
  lines. As in ggplot2, explicit breaks are framed by
  `range(data, breaks)`: every break is kept, and the outer bins run to
  the data's extremes beyond them. A function is given the data range
  and returns the breaks.

- labels:

  Explicit boundary labels,
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  (the default) to format the boundaries, or `NULL` for no tick labels
  (the ticks stay).

- name:

  Axis title. The default,
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md),
  derives it from the encoding; `NULL` draws none.

- guide:

  The axis guide:
  [`guide_axis()`](https://r-vellum.github.io/vellumplot/reference/guide_axis.md)
  to stagger, rotate or thin the labels, `"none"` for no labels or
  ticks, or `NULL` (default) for the plain axis. Same as `guides(x = )`
  / `guides(y = )`.

- show.limits:

  Also tick and label the outer edges of the first and last bins (the
  scale's limits: the rounded edges of computed bins, or
  `range(data, breaks)` around explicit `breaks`). `FALSE` (default)
  ticks only the inner boundaries, as ggplot2 does; the outer bins still
  extend to their edges. A limit that is itself one of the `breaks`
  keeps its tick.

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Examples

``` r
vplot(mtcars) |> mark_point(x = wt, y = mpg) |> scale_x_binned(n = 6)

vplot(mtcars) |>
  mark_point(x = wt, y = mpg) |>
  scale_x_binned(n = 6, show.limits = TRUE)
```
