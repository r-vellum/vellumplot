# Shape scale

Declare the scale for a mapped (discrete) `shape` aesthetic. Levels
cycle through a default set of marker shapes unless `values` is given. A
shape legend is drawn automatically.

## Usage

``` r
scale_shape(
  plot,
  values = NULL,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
)

scale_shape_manual(
  plot,
  values,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
)

scale_shape_discrete(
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

  Character vector of shapes, or `NULL` for the default. Each is either
  a built-in marker (`"circle"`, `"square"`, `"triangle"`, `"diamond"`,
  `"plus"`, `"cross"`, `"triangle_down"`, `"star"`) **or an SVG icon** —
  a path `d` string (what icon sets ship) or a path to a `.svg` file.
  SVG values are drawn as crisp vector markers (via
  [`vellum::svg_grob()`](https://r-vellum.github.io/vellum/reference/vellum-deprecated.html))
  and the legend shows the icon; the `size` aesthetic scales them.

  For `scale_shape_manual()` `values` is required (unnamed values given
  with explicit `breaks` pair with the breaks in order), and may also be
  ggplot2's numeric shape codes (`16`, `17`, ...), which map to the
  nearest marker. As in ggplot2, the open codes (0-14) draw an outline
  in the point colour, the solid ones (15-20) fill with it, and the
  bordered ones (21-25) fill with `fill` inside a `color` outline
  (unfilled when no `fill` is given). Of the solid codes, 15-18 have no
  outline and 20 is 2/3 the size of 19, as in ggplot2. Each code draws
  at R's size for it: the triangles are larger than the circle (equal in
  area), the bordered square (22) a little smaller than the open and
  solid ones, and so on. By name, these are `"circle open"`,
  `"circle filled"`, `"circle bare"` (no outline), `"circle small"` and
  so on for every built-in marker; the plain names (`"triangle"`) keep
  vellum's own sizes. Named values are matched to levels by name, and
  the names are the default `limits`: a level with no shape gets no
  legend key, as in ggplot2.

- name:

  Legend title. The default,
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md),
  derives it from the encoding; `NULL` draws none.

- breaks:

  The levels the legend shows (and their order),
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  (the default) for all of them, or `NULL` for no legend.

- labels:

  Legend labels: one per shown level, a vector named by level, or a
  function of the levels;
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  (the default) keeps the levels and `NULL` leaves the keys unlabelled.
  A plotmath [`expression()`](https://rdrr.io/r/base/expression.html) is
  typeset as math.

- limits:

  The levels the scale covers (a character vector), or `NULL` for the
  levels in the data. Data outside `limits` draws as `na.value`.

- na.value:

  The shape drawn for missing values and for levels outside `limits`.
  `NULL` (the default) draws none, as in ggplot2: those points are
  removed with a warning and the legend's NA key is blank.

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
vplot(mtcars) |> mark_point(x = wt, y = mpg, shape = factor(cyl))

# SVG icon markers, one per level:
star <- "M12 2l3 7h7l-5.5 4.5 2 7-6.5-4.5-6.5 4.5 2-7L2 9h7z"
vplot(mtcars) |>
  mark_point(x = wt, y = mpg, shape = factor(cyl)) |>
  scale_shape(values = c(star, star, star))

vplot(mtcars) |>
  mark_point(x = wt, y = mpg, shape = factor(cyl)) |>
  scale_shape_manual(values = c("4" = 16, "6" = 17, "8" = 15))
```
