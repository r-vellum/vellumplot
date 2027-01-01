# Transformed coordinate system

`coord_trans()` applies a nonlinear transform to the **display** of one
or both position axes, *after* the scale has trained. This differs from
a `scale_*(transform=)`: a scale transform rescales the data and picks
its breaks in the transformed space (so a log scale is labelled
`1, 10, 100`), whereas `coord_trans()` keeps the trained breaks at their
original data values and only warps *where* they are drawn — so the axis
is still labelled with the raw values, the gridlines bunch up, and
straight lines curve. Use it to show data on, say, a log display without
relabelling the axis in powers of ten.

## Usage

``` r
coord_trans(plot, x = "identity", y = "identity", expand = TRUE)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- x, y:

  Display transform for that axis (default `"identity"`).

- expand:

  If `TRUE` (default), the axes keep their scales' padding. If `FALSE`,
  they end exactly on the data, as in ggplot2. A logical vector picks
  the sides, as in
  [`coord_cartesian()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md).

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

The transform is separable per axis. Each of `x`/`y` is a transform name
(`"identity"`, `"log10"`, `"sqrt"`, or another name scales knows, such
as `"log2"`) or a `scales::transform_*()` object. It is intended for
continuous position axes; `"reverse"` is better expressed as
`scale_*(transform = "reverse")`.

As in ggplot2, the scale's padding (`expand =`) is added in the
transformed space, so a log axis over 1234 to 98765 runs from about 990
to 123000 rather than past zero, and the breaks are picked over that
padded range.

## Examples

``` r
vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_trans(y = "log10")

vplot(mtcars) |>
  mark_point(x = wt, y = mpg) |>
  coord_trans(y = "log10", expand = FALSE)
```
