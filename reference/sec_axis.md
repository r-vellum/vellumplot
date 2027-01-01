# Secondary axes

Add a secondary axis to a position scale: a second set of ticks and
labels on the opposite edge (top for `x`, right for `y`), computed as a
1:1 monotonic transform of the primary axis. Pass the result to the
`sec.axis` argument of
[`scale_x_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
/
[`scale_y_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md),
the discrete scales
([`scale_x_discrete()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md))
or the date and time scales
([`scale_x_date()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md),
[`scale_x_datetime()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md),
[`scale_x_time()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md)).
This is a labelling convenience (unit conversions, count/proportion dual
readouts, duplicating an axis on a wide plot) — **not** an independent
second axis with its own data.

## Usage

``` r
sec_axis(
  transform = ~.,
  name = NULL,
  breaks = waiver(),
  labels = waiver(),
  guide = waiver()
)

dup_axis(
  transform = ~.,
  name = derive(),
  breaks = waiver(),
  labels = waiver(),
  guide = waiver()
)
```

## Arguments

- transform:

  The primary-to-secondary mapping: a formula using `.` (e.g.
  `~ . * 1.8 + 32`), a function, or a
  [`scales::transform_log10()`](https://scales.r-lib.org/reference/transform_log.html)-style
  transform object. Must be monotonic over the axis range. Defaults to
  the identity, `~ .`.

- name:

  Secondary axis title,
  [`derive()`](https://r-vellum.github.io/vellumplot/reference/derive.md)
  for the primary axis's title, or `NULL` for none. `sec_axis()` draws
  none by default and `dup_axis()` the primary's.

- breaks:

  Break positions in **secondary** units, a function that takes the
  secondary axis's range and returns them (such as
  [`scales::breaks_width()`](https://scales.r-lib.org/reference/breaks_width.html)),
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  (the default) to compute them, or `NULL` for none.

- labels:

  A character vector of labels (one per break) or a labelling function,
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  for the default number format, or `NULL` for no labels. Not given,
  `sec_axis()` uses the default number format and `dup_axis()` repeats
  the primary axis's labels (with its breaks, when `breaks` is not given
  either); `dup_axis(labels = waiver())` formats the breaks afresh, so a
  primary `labels = NULL` does not hide them.

- guide:

  The secondary axis's guide:
  [`guide_axis()`](https://r-vellum.github.io/vellumplot/reference/guide_axis.md)
  or `"none"` (no ticks, labels or line; the title stays).
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md),
  the default, draws the plain axis for `sec_axis()` and copies the
  scale's own guide for `dup_axis()`. `guides(x.sec = , y.sec = )`
  overrides it.

## Value

A `SecAxisSpec` to pass to `sec.axis`.

## Details

`sec_axis()` maps the primary axis through `transform`; `dup_axis()` is
the identity special case (a plain duplicate) with tidy defaults.

A secondary axis takes its own guide, as in ggplot2:
[`guide_axis()`](https://r-vellum.github.io/vellumplot/reference/guide_axis.md)
(angle, `n.dodge`, `check.overlap`, `minor.ticks`, `cap`, `title`) or
`"none"`, given with `guides(x.sec = , y.sec = )` or with
`sec_axis(guide = )`; the first wins. Without one, `dup_axis()` copies
its scale's own guide (`scale_x_continuous(guide = )`, not
`guides(x = )`, as ggplot2's
[`derive()`](https://r-vellum.github.io/vellumplot/reference/derive.md))
and `sec_axis()` draws the plain axis. A guide given with
`guides(x.sec = )` on a scale with no `sec.axis` duplicates the primary
axis, without a title, as in ggplot2.

`dup_axis()` repeats the primary axis's title by default
([`derive()`](https://r-vellum.github.io/vellumplot/reference/derive.md)),
as in ggplot2; `dup_axis(name = NULL)` draws the secondary axis without
one.

On a discrete scale the secondary axis duplicates the primary one, as in
ggplot2: its `transform` must be the identity, its `breaks` name levels
and its `labels` (one per break, or a function of the levels) relabel
them. On a date or time scale `transform` maps dates to dates
(`~ . + 365`, which sees `Date`, `POSIXct` or `hms` values), `breaks`
are dates and a labelling function gets the break dates.

## Limitations (current version)

Secondary axes are supported only under the default Cartesian coordinate
system. With free
[`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
scales each row (column) draws its own secondary axis on the outer edge,
as in ggplot2. Combining `sec.axis` with
[`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
/
[`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
/
[`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md),
with free
[`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
scales, or with
[`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md)
raises an error. In a plot composition
([`hconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
[`vconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
[`concat()`](https://r-vellum.github.io/vellumplot/reference/concat.md))
the secondary axis is not drawn.

## See also

[`scale_x_continuous()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)

## Examples

``` r
# Celsius with a Fahrenheit axis on top
vplot(data.frame(t = 0:100, y = (0:100)^2)) |>
  mark_line(x = t, y = y) |>
  scale_x_continuous(name = "°C", sec.axis = sec_axis(~ . * 1.8 + 32, name = "°F"))


# Duplicate the y axis on the right
vplot(mtcars) |>
  mark_point(x = wt, y = mpg) |>
  scale_y_continuous(sec.axis = dup_axis())
```
