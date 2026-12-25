# Expand the limits of scales to include values

`expand_limits()` makes sure the scales of a plot cover the values
given, as ggplot2's `expand_limits()` does: `expand_limits(y = 0)`
brings zero into the y axis, `expand_limits(color = c(0, 100))`
stretches a colour ramp to 0–100. The values become the data of a blank
layer, which trains the scales like any other layer but draws nothing
and keys no legend. It widens a scale and never narrows one; to set
limits exactly, use
[`lims()`](https://r-vellum.github.io/vellumplot/reference/lims.md) or a
scale's `limits`.

## Usage

``` r
expand_limits(plot, ...)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- ...:

  Named vectors of values, one per aesthetic (`x`, `y`, `color` or
  `colour`, `fill`, `size`, ...), or data frames whose columns are such
  vectors. Vectors of different lengths are recycled to the longest. A
  name that is not an aesthetic, such as a facet variable, becomes a
  column of the layer's data without being mapped.

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

The layer is independent of the plot data, so under facets it repeats on
every panel: with free scales, each panel's scale includes the values. A
value given for a facet variable (`expand_limits(y = 100, cyl = 4)`
under `facet_wrap(~cyl)`) limits it to that panel instead. A scale that
only `expand_limits()` maps keys no legend, as nothing in the plot draws
it.

## See also

[`lims()`](https://r-vellum.github.io/vellumplot/reference/lims.md) to
set limits exactly.

## Examples

``` r
vplot(mtcars) |>
  mark_point(x = wt, y = mpg) |>
  expand_limits(y = 0)


vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = cyl) |>
  expand_limits(x = 0, y = c(-10, 50), color = c(0, 10))


# only the panel of the 4-cylinder cars reaches 50
vplot(mtcars) |>
  mark_point(x = wt, y = mpg) |>
  facet_wrap(~cyl, scales = "free_y") |>
  expand_limits(data.frame(y = 50, cyl = 4))
```
