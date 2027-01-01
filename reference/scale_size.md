# Size scale

Declare the scale for a mapped `size` aesthetic: data values map to the
marker's **area** over a point-size `range` (in mm), as in ggplot2, so
the size grows with the square root of the rescaled value and a value
halfway through the data has its area halfway between the two ends. A
size legend is drawn automatically. `scale_radius()` maps the values
linearly to the size instead, and `scale_size_area()` makes the area
proportional to the value itself, with 0 at size 0.

`scale_size_area()` maps the data value to the marker's **area** rather
than its radius, with value `0` at size `0` — the perceptually honest
default for bubble charts (a value twice as large looks twice as big in
ink). `max_size` is the size (mm) of the largest value.

`scale_radius()` maps the value linearly to the marker size (its
radius), as ggplot2's `scale_radius()`: a value halfway through the data
gets the size halfway through `range`, so its area is less than half
way.

`scale_size_binned()` cuts the variable into classes and gives each
class one size, the size of its centre on an area scale (as ggplot2's
`scale_size_binned()`); the legend keys the classes. Without `breaks`
the class boundaries are `n.breaks` "nice" values inside the data range,
and the outer classes are widened to whole bins, as in ggplot2.

`scale_size_manual()` sets the size (mm) of each level of a discrete
variable directly via `values` (named values match levels by name).
`scale_size_discrete()` / `scale_size_ordinal()` spread the levels
evenly (by area) over `range`; the discrete form warns that size is not
advised for an unordered variable, the ordinal form does not.

## Usage

``` r
scale_size(
  plot,
  range = NULL,
  limits = NULL,
  breaks = waiver(),
  name = waiver(),
  oob = NULL,
  labels = waiver()
)

scale_size_area(
  plot,
  max_size = 6,
  limits = NULL,
  breaks = waiver(),
  name = waiver(),
  labels = waiver()
)

scale_size_continuous(
  plot,
  range = NULL,
  limits = NULL,
  breaks = waiver(),
  name = waiver(),
  oob = NULL,
  labels = waiver()
)

scale_radius(
  plot,
  range = c(1, 6),
  limits = NULL,
  breaks = waiver(),
  name = waiver(),
  oob = NULL,
  labels = waiver()
)

scale_size_binned(
  plot,
  range = NULL,
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  n.breaks = NULL,
  show.limits = FALSE
)

scale_size_manual(
  plot,
  values,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
)

scale_size_discrete(
  plot,
  range = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
)

scale_size_ordinal(
  plot,
  range = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- range:

  Numeric length-2 output size range in mm (in points for the font size
  of text and label marks), or `NULL` for the default `c(1, 6)`
  (`c(2, 6)` for the discrete forms), as in ggplot2.

- limits:

  Numeric length-2 data domain, or `NULL` to train from the data.

- breaks:

  Explicit legend breaks,
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  (the default) to compute them, `NULL` for no legend, or a function,
  such as
  [`scales::breaks_width()`](https://scales.r-lib.org/reference/breaks_width.html),
  given the scale's limits that returns them.

- name:

  Legend title. The default,
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md),
  derives it from the encoding; `NULL` draws none.

- oob:

  What to do with values outside `limits`: `"censor"` (they get no size,
  so the mark is not drawn and the row is removed with a "Removed n
  rows" warning), `"squish"` (the size of the nearest limit), `"keep"`
  (extrapolated past the range), or a `function(x, range)`. `NULL`
  (default) censors, as in ggplot2.

- labels:

  Legend labels: a vector (one per break) or a labelling function of the
  breaks, such as
  [`scales::label_comma()`](https://scales.r-lib.org/reference/label_number.html);
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  (the default) computes them and `NULL` hides them. For
  `scale_size_binned()` they label the breaks between the classes, as in
  [`scale_color_steps()`](https://r-vellum.github.io/vellumplot/reference/scale_fill_binned.md);
  for the discrete forms, one label per key or a function of the levels.

- max_size:

  For `scale_size_area()`, the point size (mm) of the largest value.

- n.breaks:

  For `scale_size_binned()`, the approximate number of class boundaries
  (default 5) when `breaks` is not given.

- show.limits:

  For `scale_size_binned()`, also label the outer class boundaries (the
  limits), as
  [`scale_color_steps()`](https://r-vellum.github.io/vellumplot/reference/scale_fill_binned.md)'s
  `show.limits` (default `FALSE`).

- values:

  For `scale_size_manual()`, the sizes in mm, one per level (or named by
  level, when the names are the default `limits`: a level with no size
  gets no legend key, as in ggplot2). Unnamed sizes given with explicit
  `breaks` pair with the breaks in order.

- na.value:

  For the discrete forms, the size drawn for missing values, or `NULL`
  to drop them.

- drop:

  For the discrete forms, drop factor levels that no row uses (default
  `TRUE`, as in ggplot2): they get no legend key and no size, so the
  range is spread over the levels that remain. `FALSE` keeps every
  level. `limits` overrides it.

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

A factor, character or logical mapped to `size` gets a discrete scale:
the levels spread evenly (by area) over `range` (default `c(2, 6)`, as
in ggplot2), the legend keys are the levels, and `breaks` picks which of
them it shows. As in ggplot2, an unordered variable warns that size is
not advised for it; an ordered factor does not.

## Examples

``` r
vplot(mtcars) |> mark_point(x = wt, y = mpg, size = hp) |> scale_size(range = c(1, 8))

vplot(mtcars) |>
  mark_point(x = wt, y = mpg, size = hp) |>
  scale_size_area(max_size = 10)

vplot(mtcars) |>
  mark_point(x = wt, y = mpg, size = factor(cyl)) |>
  scale_size_manual(values = c(2, 4, 8))
```
