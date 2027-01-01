# Binned (classed) colour scales

`scale_fill_binned()` / `scale_color_binned()` cut a continuous
aesthetic into classes and colour each class with one step of a
sequential palette — the standard choropleth scale. By default the
classes follow ggplot2's binning (`style = "extended"`): about `n`
"nice" class boundaries inside the data range, the outer classes widened
to whole bins, and classes closed on the right, `(a, b]`. A
classification `style` chooses other breaks: `quantile`, `equal`, and
`pretty` need no extra packages; other styles (e.g. `"jenks"`,
`"fisher"`, `"kmeans"`, `"headtails"`) delegate to the optional
`classInt` package (in `Suggests`) and error if it is absent. Those
classes close on the left, `[a, b)`.

The ggplot2-named binned colour scales follow ggplot2's binning: without
`breaks`, about `n.breaks` "nice" class boundaries inside the data
range, the outer classes widened to whole bins (with `limits`, the
limits are the outer boundaries); classes close on the right, `(a, b]`.

- `scale_*_steps()` — a two-colour `low`–`high` ramp, each class taking
  the ramp's colour at its centre.

- `scale_*_steps2()` — a diverging `low`–`mid`–`high` ramp centred on
  `midpoint`, each class taking the ramp's colour at its centre.

- `scale_*_stepsn()` — an n-colour ramp `colours`, sampled at each class
  centre.

- `scale_*_fermenter()` — a ColorBrewer palette's k-class colours (as
  [`scale_color_distiller()`](https://r-vellum.github.io/vellumplot/reference/scale_viridis.md),
  but binned).

- `scale_*_viridis_b()` — k evenly spaced viridis colours.

## Usage

``` r
scale_fill_binned(
  plot,
  style = "extended",
  n = NULL,
  breaks = waiver(),
  palette = NULL,
  labels = waiver(),
  na.value = "grey50",
  name = waiver(),
  show.limits = FALSE,
  aesthetics = "fill",
  na_value = lifecycle::deprecated()
)

scale_color_binned(
  plot,
  style = "extended",
  n = NULL,
  breaks = waiver(),
  palette = NULL,
  labels = waiver(),
  na.value = "grey50",
  name = waiver(),
  show.limits = FALSE,
  aesthetics = "colour",
  na_value = lifecycle::deprecated()
)

scale_color_steps(
  plot,
  low = "#132B43",
  high = "#56B1F7",
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "colour"
)

scale_colour_steps(
  plot,
  low = "#132B43",
  high = "#56B1F7",
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "colour"
)

scale_fill_steps(
  plot,
  low = "#132B43",
  high = "#56B1F7",
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "fill"
)

scale_color_steps2(
  plot,
  low = "#832424",
  mid = "#FFFFFF",
  high = "#3A3A98",
  midpoint = 0,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "colour"
)

scale_color_stepsn(
  plot,
  colours,
  values = NULL,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "colour"
)

scale_color_fermenter(
  plot,
  palette = 1,
  type = "seq",
  direction = -1,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "colour"
)

scale_color_viridis_b(
  plot,
  option = "viridis",
  direction = 1,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "colour"
)

scale_fill_steps2(
  plot,
  low = "#832424",
  mid = "#FFFFFF",
  high = "#3A3A98",
  midpoint = 0,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "fill"
)

scale_fill_stepsn(
  plot,
  colours,
  values = NULL,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "fill"
)

scale_fill_fermenter(
  plot,
  palette = 1,
  type = "seq",
  direction = -1,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "fill"
)

scale_fill_viridis_b(
  plot,
  option = "viridis",
  direction = 1,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "fill"
)

scale_colour_steps2(
  plot,
  low = "#832424",
  mid = "#FFFFFF",
  high = "#3A3A98",
  midpoint = 0,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "colour"
)

scale_colour_stepsn(
  plot,
  colours,
  values = NULL,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "colour"
)

scale_colour_fermenter(
  plot,
  palette = 1,
  type = "seq",
  direction = -1,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "colour"
)

scale_colour_viridis_b(
  plot,
  option = "viridis",
  direction = 1,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "colour"
)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- style:

  Classification style: `"extended"` (the default, ggplot2's breaks),
  `"quantile"`, `"equal"`, `"pretty"` (base R), or any
  [`classInt::classIntervals()`](https://r-spatial.github.io/classInt/reference/classIntervals.html)
  style.

- n:

  For `"extended"`, the approximate number of class boundaries (default
  5); for the other styles, the number of classes (default 5). Ignored
  when `breaks` is supplied.

- breaks:

  Explicit class boundaries, overriding `style`/`n`. Under `"extended"`
  the data range is added as the outer boundaries (as ggplot2 adds its
  limits); under the other styles they are every boundary (length =
  number of classes + 1). `breaks = NULL` drops the legend. A function,
  such as
  [`scales::breaks_width()`](https://scales.r-lib.org/reference/breaks_width.html),
  is given the scale's limits and returns the breaks.

- palette:

  A sequential palette: `NULL` (batlow), an
  [`grDevices::hcl.pals()`](https://rdrr.io/r/grDevices/palettes.html)
  name, or a vector of colours interpolated across the classes.

- labels:

  Break labels, as in ggplot2: a vector with one label per break (the
  class boundaries the legend labels: every inner one, and the outer
  ones only when they are breaks or shown by `show.limits`), or a
  labelling function applied to the breaks (such as
  [`scales::label_comma()`](https://scales.r-lib.org/reference/label_number.html)).
  The stepped colour bar draws them at the boundaries, and
  [`guide_legend()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  beside its key for each break.
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  (the default) formats the boundaries; `NULL` draws no labels (the keys
  stay). As in ggplot2, `show.limits` is ignored, with a warning, when
  `labels` is a vector.

- na.value:

  The colour of missing values, `"grey50"` by default, as in ggplot2 and
  the other colour scales. As in ggplot2, no legend keys it: neither the
  stepped colour bar,
  [`guide_legend()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  nor
  [`guide_bins()`](https://r-vellum.github.io/vellumplot/reference/guide_bins.md).

- name:

  Legend title. The default,
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md),
  derives it from the encoding; `NULL` draws none.

- show.limits:

  Under `"extended"`, also label the outer class boundaries: the limits,
  the data range around explicit `breaks`, or the rounded bin edges
  around computed ones. `FALSE` (default) labels only the breaks, as
  ggplot2 does:
  [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  leaves the bar ends unlabelled. A limit that is itself a break keeps
  its label. The other styles label every boundary.
  [`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  and
  [`guide_bins()`](https://r-vellum.github.io/vellumplot/reference/guide_bins.md)
  follow this unless they set their own `show.limits`;
  [`guide_legend()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
  keys only the breaks, as in ggplot2, whatever `show.limits` says.

- aesthetics:

  The aesthetics the scale sets: its own (`"colour"` or `"fill"`) by
  default, or both, `c("colour", "fill")`, to give colour and fill one
  scale, as ggplot2's `aesthetics` does. Both are trained on the values
  of both, so a level has one colour in either, as in ggplot2.

- na_value:

  Deprecated: use `na.value` instead, as the other colour scales and
  ggplot2 name it.

- low, mid, high, midpoint:

  For `scale_*_steps()`, the end colours `low` and `high`; for
  `scale_*_steps2()`, the end and midpoint colours and the data value at
  `mid`.

- limits:

  For the ggplot2-named scales, a length-2 numeric `c(min, max)`: the
  outer class boundaries.

- n.breaks:

  For the ggplot2-named scales, the approximate number of class
  boundaries when `breaks` is not given (default 5).

- oob:

  For the ggplot2-named scales, what to do with values outside the outer
  boundaries: `"squish"` (the default, as in ggplot2) colours them as
  the outer class, `"censor"` with `na.value`; or a
  `function(x, range)`.

- colours:

  For `scale_*_stepsn()`, the colours of the ramp.

- values:

  For `scale_*_stepsn()`, the positions (between 0 and 1, one per
  colour, increasing) of `colours` along the ramp, or `NULL` to space
  them evenly.

- type, direction:

  For `scale_*_fermenter()`, the ColorBrewer family a numeric `palette`
  indexes and its order (see
  [`scale_color_brewer()`](https://r-vellum.github.io/vellumplot/reference/scale_viridis.md));
  for `scale_*_viridis_b()`, `direction = -1` reverses the map.

- option:

  For `scale_*_viridis_b()`, the viridis map (see
  [`scale_color_viridis_c()`](https://r-vellum.github.io/vellumplot/reference/scale_viridis.md)).

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

A colour vector `palette` is a ramp, sampled at each class's centre as
in ggplot2; a named palette (and the default) gives one evenly spaced
colour per class.

The legend is a stepped colour bar labelled at the class boundaries
([`guide_coloursteps()`](https://r-vellum.github.io/vellumplot/reference/guides.md)),
as in ggplot2, for these scales and the ggplot2-named ones
(`scale_fill_steps()`, `scale_fill_fermenter()`,
`scale_fill_viridis_b()`, ...). `guides(fill = guide_legend())` draws
one key per break instead, labelled as the break and painted in the
colour of the class the break closes, with no key for missing values, as
in ggplot2.

## See also

[`mark_sf()`](https://r-vellum.github.io/vellumplot/reference/mark_sf.md),
[`scale_fill_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md)

## Examples

``` r
vplot(faithful) |>
  mark_point(x = eruptions, y = waiting, color = waiting) |>
  scale_color_binned()

if (FALSE) { # \dontrun{
nc <- sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
vplot(nc) |>
  mark_sf(fill = SID74) |>
  scale_fill_binned(style = "quantile", n = 5) |>
  coord_sf()
} # }
vplot(faithful) |>
  mark_point(x = eruptions, y = waiting, color = waiting - 70) |>
  scale_color_steps2()
```
