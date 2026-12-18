# Coordinate systems

`coord_cartesian()` is the default Cartesian system; pass `xlim`/`ylim`
to **zoom** the view (out-of-range marks are clipped, not dropped —
unlike a `scale_*(limits=)`, which removes the values outside them, as
in ggplot2). `coord_flip()` swaps the x and y axes, e.g. for horizontal
bars. `coord_fixed()` / `coord_equal()` lock the aspect ratio so one
data unit on the y axis occupies `ratio` times the physical length of
one unit on x (the panel shrinks to fit and is centred). Coordinate
limits take precedence over scale limits.

## Usage

``` r
coord_cartesian(plot, xlim = NULL, ylim = NULL, expand = TRUE)

coord_flip(plot, xlim = NULL, ylim = NULL, expand = TRUE)

coord_fixed(plot, ratio = 1, xlim = NULL, ylim = NULL, expand = TRUE)

coord_equal(plot, ratio = 1, xlim = NULL, ylim = NULL, expand = TRUE)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- xlim, ylim:

  Length-2 view-window limits, or `NULL` to use the trained range.

- expand:

  If `TRUE` (default), the axes keep their scales' padding past the data
  or the limits. If `FALSE`, they end exactly on them, even when a scale
  sets its own `expand =`, as in ggplot2: `xlim` and `ylim` are then the
  exact view, and a discrete axis runs from its first level to its last
  (or to the edges of bars wider than their band). A logical vector of
  length 4 (top, right, bottom, left, recycled) or a named one
  (`c(bottom = FALSE)`, other sides `TRUE`) picks the sides; they are
  the panel's sides, so under `coord_flip()` `top` is the end of the `x`
  axis.

- ratio:

  Aspect ratio for `coord_fixed()`: the device length of one y unit
  relative to one x unit (default `1`).

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Examples

``` r
vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_cartesian(xlim = c(2, 4))

vplot(mtcars) |>
  mark_bar(x = factor(cyl)) |>
  coord_cartesian(expand = c(bottom = FALSE))

vplot(mtcars) |> mark_bar(x = factor(cyl)) |> coord_flip()

vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_fixed()
```
