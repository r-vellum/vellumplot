# Line-type scale

Declare the scale for a mapped (discrete) `linetype` aesthetic. Levels
cycle through a default set of line types unless `values` is given. A
line-type legend is drawn automatically. Applies to line-like marks
([`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
[`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md)).

## Usage

``` r
scale_linetype(
  plot,
  values = NULL,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
)

scale_linetype_manual(
  plot,
  values,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
)

scale_linetype_discrete(
  plot,
  values = NULL,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- values:

  Character vector of line types (each one of `"solid"`, `"dashed"`,
  `"dotted"`, `"dotdash"`, `"longdash"`, `"twodash"`), or `NULL` for the
  default set. For `scale_linetype_manual()` `values` is required, and
  may also be ggplot2's numeric line types (`1` solid, `2` dashed, ...
  `6` twodash). Named values are matched to levels by name, and the
  names are the default `limits`: a level with no line type gets no
  legend key, as in ggplot2. Unnamed values given with explicit `breaks`
  pair with the breaks in order.

- name:

  Legend title. The default,
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md),
  derives it from the encoding; `NULL` draws none.

- breaks, labels, limits:

  As for
  [`scale_shape()`](https://r-vellum.github.io/vellumplot/reference/scale_shape.md).

- na.value:

  The line type drawn for missing values, or `NULL`.

- drop:

  For the discrete scales, drop factor levels that no row uses (default
  `TRUE`, as in ggplot2): they get no legend key and no palette entry,
  so the colours go to the levels that remain. `FALSE` keeps every
  level. `limits` overrides it.

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Examples

``` r
df <- data.frame(x = rep(1:10, 2), y = rnorm(20), g = rep(c("a", "b"), each = 10))
vplot(df) |> mark_line(x = x, y = y, linetype = g)

vplot(df) |>
  mark_line(x = x, y = y, linetype = g) |>
  scale_linetype_manual(values = c(a = "dotted", b = "solid"))
```
