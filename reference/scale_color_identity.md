# Identity scales

Use the data values *directly* as the aesthetic — no training and no
legend. The mapped column must already contain valid aesthetic values:
colours for `scale_color_identity()` / `scale_fill_identity()`, sizes in
mm for `scale_size_identity()`, and shape names for
`scale_shape_identity()`. Useful when a column already holds the exact
colours/sizes you want to draw.

## Usage

``` r
scale_color_identity(plot, aesthetics = "colour")

scale_fill_identity(plot, aesthetics = "fill")

scale_colour_identity(plot, aesthetics = "colour")

scale_size_identity(plot)

scale_shape_identity(plot)

scale_alpha_identity(plot)

scale_linetype_identity(plot)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- aesthetics:

  The aesthetics the scale sets: its own (`"colour"` or `"fill"`) by
  default, or both, `c("colour", "fill")`, to give colour and fill one
  scale, as ggplot2's `aesthetics` does. The two are trained apart, each
  on the variable it maps (see the ggplot2 differences article).

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Examples

``` r
df <- data.frame(x = 1:3, y = 1:3, col = c("red", "green", "blue"))
vplot(df) |> mark_point(x = x, y = y, color = col) |> scale_color_identity()
```
