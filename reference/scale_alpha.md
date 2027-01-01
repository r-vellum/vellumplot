# Alpha (opacity) scale

Declare the scale for a mapped `alpha` aesthetic: data values map to an
opacity `range` in `[0, 1]`. An alpha legend is drawn automatically.

`scale_alpha_manual()` sets the opacity of each level of a discrete
variable directly via `values` (named values match levels by name).
`scale_alpha_discrete()` / `scale_alpha_ordinal()` spread the levels
evenly over `range`; the discrete form warns that alpha is not advised
for an unordered variable, the ordinal form does not.

## Usage

``` r
scale_alpha(
  plot,
  range = NULL,
  limits = NULL,
  breaks = waiver(),
  name = waiver(),
  oob = NULL,
  labels = waiver()
)

scale_alpha_continuous(
  plot,
  range = NULL,
  limits = NULL,
  breaks = waiver(),
  name = waiver(),
  oob = NULL,
  labels = waiver()
)

scale_alpha_manual(
  plot,
  values,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
)

scale_alpha_discrete(
  plot,
  range = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
)

scale_alpha_ordinal(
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

  Numeric length-2 output opacity range, or `NULL` for the default
  `c(0.1, 1)`.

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

  What to do with values outside `limits`: `"censor"` (their alpha is
  missing, so the mark is drawn opaque, as in ggplot2), `"squish"` (the
  opacity of the nearest limit), `"keep"` (extrapolated past the range),
  or a `function(x, range)`. `NULL` (default) censors.

- labels:

  Legend labels: a vector (one per break) or a labelling function of the
  breaks, such as
  [`scales::label_percent()`](https://scales.r-lib.org/reference/label_percent.html);
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  (the default) computes them and `NULL` hides them. For the discrete
  forms, one label per key, a vector named by level, or a function of
  the levels.

- values:

  For `scale_alpha_manual()`, opacities in `[0, 1]`, one per level (or
  named by level, when the names are the default `limits`: a level with
  no opacity gets no legend key, as in ggplot2). Unnamed opacities given
  with explicit `breaks` pair with the breaks in order.

- na.value:

  For the discrete forms, the opacity drawn for missing values, or
  `NULL` to drop them.

- drop:

  For the discrete forms, drop factor levels that no row uses (default
  `TRUE`, as in ggplot2): they get no legend key and no opacity, so the
  range is spread over the levels that remain. `FALSE` keeps every
  level. `limits` overrides it.

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

A factor, character or logical mapped to `alpha` gets a discrete scale,
its levels spread evenly over `range`, with a warning for an unordered
variable (as in ggplot2).

## Examples

``` r
vplot(mtcars) |> mark_point(x = wt, y = mpg, alpha = hp) |> scale_alpha(range = c(0.2, 1))

vplot(mtcars) |>
  mark_point(x = wt, y = mpg, alpha = factor(cyl)) |>
  scale_alpha_manual(values = c(0.2, 0.5, 1))
```
