# Date and time position scales

Position scales for `Date` (`scale_*_date`), date-time `POSIXct`
(`scale_*_datetime`), and time-of-day / `difftime` / `hms`
(`scale_*_time`) axes. A `Date`/`POSIXct` column already gets a sensible
date axis automatically, and an `hms` column a time axis labelled with
clock times (`"06:00:00"`), as ggplot2 labels them; declare one of these
to control the break interval or the label format. `scale_*_time()`
reads plain numbers as seconds since midnight, and its `date_labels`
format times of day as clock times (`"%H:%M"`).

## Usage

``` r
scale_x_date(
  plot,
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  guide = NULL,
  date_minor_breaks = NULL,
  sec.axis = NULL,
  minor_breaks = waiver()
)

scale_y_date(
  plot,
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  guide = NULL,
  date_minor_breaks = NULL,
  sec.axis = NULL,
  minor_breaks = waiver()
)

scale_x_datetime(
  plot,
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  guide = NULL,
  date_minor_breaks = NULL,
  sec.axis = NULL,
  minor_breaks = waiver()
)

scale_y_datetime(
  plot,
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  guide = NULL,
  date_minor_breaks = NULL,
  sec.axis = NULL,
  minor_breaks = waiver()
)

scale_x_time(
  plot,
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  guide = NULL,
  date_minor_breaks = NULL,
  sec.axis = NULL,
  minor_breaks = waiver()
)

scale_y_time(
  plot,
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  guide = NULL,
  date_minor_breaks = NULL,
  sec.axis = NULL,
  minor_breaks = waiver()
)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- limits:

  Length-2 vector giving the axis range, or `NULL` to train from the
  data: `Date` values for `scale_*_date()`, `POSIXct` for
  `scale_*_datetime()`, and `hms` (or seconds, or `POSIXct`) for
  `scale_*_time()`. An `NA` end is taken from the data.

- date_breaks:

  A break interval string, e.g. `"1 month"`, `"2 weeks"`, `"10 years"`
  (passed to
  [`scales::breaks_width()`](https://scales.r-lib.org/reference/breaks_width.html)).
  `NULL` uses [`pretty()`](https://rdrr.io/r/base/pretty.html). As in
  ggplot2, the breaks span the padded axis range, so a break can fall in
  the padding beyond the data. An interval that gives more than 1000
  breaks (`"1 sec"` over days) keeps one in every few of them, with a
  warning, where ggplot2 draws them all.

- date_labels:

  A [`base::strftime()`](https://rdrr.io/r/base/strptime.html) format
  string for the tick labels, e.g. `"%b %Y"`. `NULL` uses the default
  format. The flags that drop zero padding, such as `"%-d"`, come from
  glibc's [`strftime()`](https://rdrr.io/r/base/strptime.html): R on
  macOS and Windows prints them literally (`"-d Jan"`), as ggplot2 does
  there. For days without a leading zero on every system, give `labels`
  a function, such as `function(x) sub("^0", "", format(x, "%d %b"))`.

- breaks, labels:

  Explicit break positions / labels (override
  `date_breaks`/`date_labels`); `breaks = NULL` hides the breaks and
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  (the default) computes them. Breaks are `Date` values on
  `scale_*_date()` and `POSIXct` on `scale_*_datetime()`; numbers, text
  or values of the other class are an error, as in ggplot2. `breaks` may
  also be a function of the axis limits, such as
  [`scales::breaks_width()`](https://scales.r-lib.org/reference/breaks_width.html)
  (`"2 months"`), that returns the break dates. `labels` may also be a
  labelling function of the break dates, such as
  [`scales::label_date()`](https://scales.r-lib.org/reference/label_date.html);
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  (the default) formats the dates and `NULL` hides the tick labels.

- name:

  Axis title. The default,
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md),
  derives it from the encoding; `NULL` draws none. As in ggplot2, one
  string or an [`expression()`](https://rdrr.io/r/base/expression.html)
  given in place of `limits` (and no `name`) is the title:
  `scale_x_date("Day")`.

- guide:

  The axis guide:
  [`guide_axis()`](https://r-vellum.github.io/vellumplot/reference/guide_axis.md)
  to stagger, rotate or thin the labels, `"none"` for no labels or
  ticks, or `NULL` (default) for the plain axis. Same as `guides(x = )`
  / `guides(y = )`.

- date_minor_breaks:

  A minor break interval string, e.g. `"1 week"`, for the minor
  gridlines (and the minor ticks of `guide_axis(minor.ticks = TRUE)`),
  as in ggplot2. `NULL` (default) puts one minor break midway between
  each pair of breaks.

- sec.axis:

  A secondary axis from
  [`dup_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)
  or
  [`sec_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md),
  drawn on the opposite edge, or `NULL` for none.
  [`dup_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)
  repeats the axis; a
  [`sec_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)
  transform maps the dates to others (`~ . + 365`).

- minor_breaks:

  The minor breaks, as in ggplot2:
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  (the default) leaves them to `date_minor_breaks`, `NULL` draws none, a
  vector of dates or times places them there, and a function is given
  the axis limits (as dates or times, padding included) and returns
  them. `date_minor_breaks` overrides it, as in ggplot2.

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Examples

``` r
df <- data.frame(day = as.Date("2020-01-01") + 0:364, y = cumsum(rnorm(365)))
vplot(df) |>
  mark_line(x = day, y = y) |>
  scale_x_date(date_breaks = "3 months", date_labels = "%b %Y")
```
