# Date and date-time scales for colour, fill, size and alpha

Declare the scale of a `Date` (`_date`) or date-time `POSIXct`
(`_datetime`) variable mapped to `color`, `fill`, `size` or `alpha`. A
date on these aesthetics already trains a continuous scale with date
labels; declare one of these to set the break interval, the label
format, the limits as dates, or the palette.

## Usage

``` r
scale_colour_date(
  plot,
  name = waiver(),
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  low = "#132B43",
  high = "#56B1F7",
  na.value = NULL,
  oob = NULL,
  aesthetics = "colour"
)

scale_colour_datetime(
  plot,
  name = waiver(),
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  low = "#132B43",
  high = "#56B1F7",
  na.value = NULL,
  oob = NULL,
  aesthetics = "colour"
)

scale_color_date(
  plot,
  name = waiver(),
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  low = "#132B43",
  high = "#56B1F7",
  na.value = NULL,
  oob = NULL,
  aesthetics = "colour"
)

scale_color_datetime(
  plot,
  name = waiver(),
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  low = "#132B43",
  high = "#56B1F7",
  na.value = NULL,
  oob = NULL,
  aesthetics = "colour"
)

scale_fill_date(
  plot,
  name = waiver(),
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  low = "#132B43",
  high = "#56B1F7",
  na.value = NULL,
  oob = NULL,
  aesthetics = "fill"
)

scale_fill_datetime(
  plot,
  name = waiver(),
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  low = "#132B43",
  high = "#56B1F7",
  na.value = NULL,
  oob = NULL,
  aesthetics = "fill"
)

scale_size_date(
  plot,
  name = waiver(),
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  range = NULL,
  oob = NULL
)

scale_size_datetime(
  plot,
  name = waiver(),
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  range = NULL,
  oob = NULL
)

scale_alpha_date(
  plot,
  name = waiver(),
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  range = NULL,
  oob = NULL
)

scale_alpha_datetime(
  plot,
  name = waiver(),
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  range = NULL,
  oob = NULL
)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- name:

  Legend title. The default,
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md),
  derives it from the encoding; `NULL` draws none.

- limits:

  A length-2 `Date` (for `_date`) or `POSIXct` (for `_datetime`) vector
  fixing the mapped range, or `NULL` to train from the data. An `NA` end
  is taken from the data.

- date_breaks:

  A break interval string, e.g. `"1 month"`, `"2 weeks"` or `"6 hours"`
  (passed to
  [`scales::breaks_width()`](https://scales.r-lib.org/reference/breaks_width.html)).
  `NULL` uses [`pretty()`](https://rdrr.io/r/base/pretty.html).

- date_labels:

  A [`base::strftime()`](https://rdrr.io/r/base/strptime.html) format
  string for the legend labels, e.g. `"%b %Y"`. `NULL` uses the default
  format. Flags such as `"%-d"` that drop zero padding work only where
  the system's [`strftime()`](https://rdrr.io/r/base/strptime.html) has
  them (glibc): R on macOS and Windows prints them literally, as ggplot2
  does there. See
  [`scale_x_date()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md).

- breaks, labels:

  Explicit legend breaks and labels; they override `date_breaks` and
  `date_labels`. Breaks are `Date` values on the `*_date()` scales and
  `POSIXct` on the `*_datetime()` ones; numbers or values of the other
  class are an error, as in ggplot2. `breaks = NULL` drops the legend
  and `labels = NULL` hides its labels. `breaks` may be a function of
  the scale's limits, such as
  [`scales::breaks_width()`](https://scales.r-lib.org/reference/breaks_width.html),
  and `labels` a labelling function of the break dates.

- low, high:

  For the colour and fill forms, the colours at the start and end of the
  ramp.

- na.value:

  For the colour and fill forms, the colour of missing dates and of
  dates outside `limits`. `NULL` keeps the default grey.

- oob:

  What to do with dates outside `limits`: `"censor"`, `"squish"`,
  `"keep"` or a `function(x, range)`. `NULL` (default) censors, as in
  ggplot2.

- aesthetics:

  The aesthetics the scale sets: its own (`"colour"` or `"fill"`) by
  default, or both, `c("colour", "fill")`, to give colour and fill one
  scale, as ggplot2's `aesthetics` does. Both are trained on the values
  of both, so a level has one colour in either, as in ggplot2.

- range:

  For the size and alpha forms, the numeric length-2 output range: point
  size in mm (default `c(1, 6)`) or opacity (default `c(0.1, 1)`).

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

Of their ggplot2 namesakes' arguments they take `name`, `limits`,
`date_breaks`, `date_labels`, `breaks`, `labels`, `oob`, `low`, `high`
and `na.value` (colour and fill) and `range` (size and alpha). They have
no `timezone` (date-times are labelled in their own zone),
`minor_breaks` or `date_minor_breaks` (a legend has no minor breaks),
`guide` (set it with
[`guides()`](https://r-vellum.github.io/vellumplot/reference/guides.md)),
`space` (ramps blend in Oklab, see
[`scale_color_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md))
or `aesthetics` (each constructor sets one aesthetic). A date scale maps
only its own class: a number, or a `Date` on a `_datetime` scale, is an
error, as in ggplot2.

The colour and fill forms ramp from `low` to `high` and draw a
colourbar. The size form maps the dates to the marker's area over
`range`, as
[`scale_size()`](https://r-vellum.github.io/vellumplot/reference/scale_size.md)
does, and the alpha form maps them linearly onto `range`, as
[`scale_alpha()`](https://r-vellum.github.io/vellumplot/reference/scale_alpha.md)
does.

## See also

[`scale_x_date()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md)
for date axes.

## Examples

``` r
df <- data.frame(
  x = 1:12,
  y = cumsum(rnorm(12)),
  month = seq(as.Date("2020-01-01"), by = "month", length.out = 12)
)
vplot(df) |>
  mark_point(x = x, y = y, color = month, size = month) |>
  scale_colour_date(date_breaks = "3 months", date_labels = "%b %Y") |>
  scale_size_date(range = c(1, 5), date_labels = "%b")
```
