# Colour scales

Declare the scale for the `color` or the `fill` channel. Continuous data
get a perceptual ramp; discrete data get a qualitative palette.
`scale_*_manual()` sets exact colours, `scale_*_gradient()` a two-point
ramp, and `scale_*_gradient2()` a diverging three-point ramp
(`low`–`mid`–`high`) centred on `midpoint` — for signed or anomaly data
where a meaningful zero should sit at the neutral colour. The `fill`
variants set the fill scale the same way: `color` and `fill` are
separate scales with separate legends, as in ggplot2, drawn as one
legend when they show the same title and keys. A legend is drawn
automatically when colour or fill is mapped.

## Usage

``` r
scale_color_continuous(
  plot,
  palette = NULL,
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  oob = NULL,
  na.value = NULL,
  aesthetics = "colour"
)

scale_color_discrete(
  plot,
  palette = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  drop = TRUE,
  aesthetics = "colour"
)

scale_color_manual(
  plot,
  values,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE,
  aesthetics = "colour"
)

scale_color_gradient(
  plot,
  low = "#132B43",
  high = "#56B1F7",
  name = waiver(),
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  na.value = NULL,
  oob = NULL,
  aesthetics = "colour"
)

scale_color_gradient2(
  plot,
  low = "#832424",
  mid = "#FFFFFF",
  high = "#3A3A98",
  midpoint = 0,
  name = waiver(),
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  na.value = NULL,
  oob = NULL,
  aesthetics = "colour"
)

scale_fill_continuous(
  plot,
  palette = NULL,
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  oob = NULL,
  na.value = NULL,
  aesthetics = "fill"
)

scale_color_gradientn(
  plot,
  colours,
  name = waiver(),
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  na.value = NULL,
  oob = NULL,
  aesthetics = "colour"
)

scale_fill_gradientn(
  plot,
  colours,
  name = waiver(),
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  na.value = NULL,
  oob = NULL,
  aesthetics = "fill"
)

scale_colour_gradientn(
  plot,
  colours,
  name = waiver(),
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  na.value = NULL,
  oob = NULL,
  aesthetics = "colour"
)

scale_fill_discrete(
  plot,
  palette = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  drop = TRUE,
  aesthetics = "fill"
)

scale_fill_manual(
  plot,
  values,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE,
  aesthetics = "fill"
)

scale_fill_gradient(
  plot,
  low = "#132B43",
  high = "#56B1F7",
  name = waiver(),
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  na.value = NULL,
  oob = NULL,
  aesthetics = "fill"
)

scale_fill_gradient2(
  plot,
  low = "#832424",
  mid = "#FFFFFF",
  high = "#3A3A98",
  midpoint = 0,
  name = waiver(),
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  na.value = NULL,
  oob = NULL,
  aesthetics = "fill"
)

scale_colour_continuous(
  plot,
  palette = NULL,
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  oob = NULL,
  na.value = NULL,
  aesthetics = "colour"
)

scale_colour_discrete(
  plot,
  palette = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  drop = TRUE,
  aesthetics = "colour"
)

scale_colour_manual(
  plot,
  values,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE,
  aesthetics = "colour"
)

scale_colour_gradient(
  plot,
  low = "#132B43",
  high = "#56B1F7",
  name = waiver(),
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  na.value = NULL,
  oob = NULL,
  aesthetics = "colour"
)

scale_colour_gradient2(
  plot,
  low = "#832424",
  mid = "#FFFFFF",
  high = "#3A3A98",
  midpoint = 0,
  name = waiver(),
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  na.value = NULL,
  oob = NULL,
  aesthetics = "colour"
)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- palette:

  A vector of colours, or a single palette name passed to
  [`grDevices::hcl.colors()`](https://rdrr.io/r/grDevices/palettes.html)
  (e.g. `"Batlow"`, `"Blues"`, `"Set 2"`; matched
  case/space-insensitively). `NULL` uses a sensible default.

- limits:

  For the continuous colour scales (including the gradient ones), a
  length-2 numeric `c(min, max)` fixing the mapped data range (the
  direct form of `lims(color = ...)`). For `scale_*_manual()`, the
  levels the scale covers.

- breaks, labels:

  Explicit legend breaks / labels. `breaks = waiver()` (the default)
  computes the breaks and `breaks = NULL` drops the legend;
  `labels = waiver()` (the default) computes the labels and
  `labels = NULL` hides them (the keys stay). `breaks` may also be a
  function, such as
  [`scales::breaks_width()`](https://scales.r-lib.org/reference/breaks_width.html),
  given the scale's limits that returns the breaks. `labels` may be a
  vector (one per break) or a labelling function of the breaks. The
  default labels are plain numbers, in scientific notation only for
  extreme breaks, as on
  [`scale_x_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md).

- name:

  Legend title. The default,
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md),
  derives it from the encoding; `NULL` draws none. ggplot2 takes the
  title first, so `scale_*_continuous()`, `scale_*_gradient()` and
  `scale_*_gradient2()` given one string or an
  [`expression()`](https://rdrr.io/r/base/expression.html) in place of
  `palette` or `low` (and no `name`) read it as the title when it is no
  palette name or colour: `scale_colour_continuous("Horsepower")` works
  as in ggplot2. A string that names a palette or colour stays one;
  write `name = ` there.

- oob:

  For the continuous scales (`scale_*_continuous()`, `_gradient()`,
  `_gradient2()`, `_gradientn()`), what to do with values outside
  `limits`: `"censor"` gives them the NA colour, `"squish"` the colour
  of the nearest limit, `"keep"` the same (a ramp cannot extend past its
  ends), or a `function(x, range)`. `NULL` (default) censors, as in
  ggplot2.

- na.value:

  For the continuous and gradient scales, the colour of missing (and
  censored) values; for `scale_*_manual()`, also of levels outside
  `limits` and of levels a named `values` gives no colour. `NULL` keeps
  the default grey. `NA` draws nothing for those rows: a point, or a row
  at either end of a line or step, is then removed with a "Removed n
  rows" warning, as in ggplot2; a filled mark or a segment simply draws
  nothing there.

- aesthetics:

  The aesthetics the scale sets: its own (`"colour"` or `"fill"`) by
  default, or both, `c("colour", "fill")`, to give colour and fill one
  scale, as ggplot2's `aesthetics` does. Both are trained on the values
  of both, so a level has one colour in either, as in ggplot2.

- drop:

  For the discrete scales, drop factor levels that no row uses (default
  `TRUE`, as in ggplot2): they get no legend key and no palette entry,
  so the colours go to the levels that remain. `FALSE` keeps every
  level. `limits` overrides it.

- values:

  For `scale_*_manual()`, a vector of colours; if named, matched to data
  levels by name, and the names are the default `limits`: a level with
  no colour draws in `na.value` and gets no legend key, as in ggplot2. A
  vector that names only some colours is matched by name too, and its
  unnamed colours go unused. Unnamed colours given with explicit
  `breaks` pair with the breaks in order, and a level no break names
  draws in `na.value`, as in ggplot2. Otherwise unnamed colours are
  taken in level order. Either way, fewer unnamed colours than levels
  (unused levels kept by `drop = FALSE` included) is an error, as in
  ggplot2.

- low, high:

  For `scale_*_gradient()`/`scale_*_gradient2()`, the endpoint colours.

- mid:

  For `scale_*_gradient2()`, the midpoint colour.

- midpoint:

  For `scale_*_gradient2()`, the data value placed at `mid` (default
  `0`); values above and below diverge to `high` and `low`.

- colours:

  For `scale_*_gradientn()`, an n-stop vector of colours the continuous
  ramp interpolates through.

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

Continuous and binned ramps built from a plain colour vector are
interpolated in the perceptually-uniform **Oklab** space, so they avoid
the muddy, over-dark midtones and hue drift of sRGB blending. Designed
perceptual palettes (the default,
[`hcl.colors()`](https://rdrr.io/r/grDevices/palettes.html) names, and
the viridis maps, which blend their six stops in Lab as ggplot2's
`scale_*_viridis_c()` does) are unaffected. Set
`options(vellumplot.color.interpolation = "srgb")` (or `"lab"`) to
change the blend space globally.

## Examples

``` r
vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = hp) |>
  scale_color_continuous(palette = "Batlow")
```
