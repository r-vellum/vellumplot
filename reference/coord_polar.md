# Polar coordinates

`coord_polar()` projects the panel into polar space: one position
aesthetic becomes the angle and the other the radius. With `theta = "x"`
(the default) the x aesthetic maps to angle and y to radius — a
categorical bar chart becomes a wind-rose / coxcomb, a line becomes a
radar/spider trace, a point cloud is positioned by `(angle, radius)`.
With `theta = "y"` a stacked bar becomes a pie (see also the
[`mark_pie()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md)
/
[`mark_donut()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md)
shortcuts). The panel is locked to a square. Lines, areas, and ribbons
are interpolated into smooth arcs.

`coord_radial()` is a fuller polar system (ggplot2 3.5's name): besides
`theta`/`start`/`direction` it takes `end` to sweep only a **partial
arc** (e.g. a half-circle gauge) and `inner_radius` to open a **donut
hole**. With `end = NULL` and `inner_radius = 0` it matches
`coord_polar()`, except that its axes keep their scales' usual padding,
as ggplot2's `coord_radial()` does: a discrete angle or radius reaches
0.6 of a band past its first and last level. A pie (stacked bars in a
single ring) ignores the angle's padding, so it still closes the circle,
and spans the whole radius, so it fills the disc.

## Usage

``` r
coord_polar(plot, theta = "x", start = 0, direction = 1)

coord_radial(
  plot,
  theta = "x",
  start = 0,
  end = NULL,
  direction = 1,
  inner_radius = 0,
  expand = TRUE,
  reverse = "none"
)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- theta:

  Which position aesthetic drives the angle: `"x"` (default) or `"y"`.

- start:

  Angular offset of the zero position, in radians (`0` places the first
  value at twelve o'clock).

- direction:

  Winding direction: `1` for clockwise (default), `-1` for
  counter-clockwise.

- end:

  Arc end angle in radians; `NULL` (default) sweeps a full turn from
  `start`. Set it for a partial arc — e.g. `start = -pi/2, end = pi/2`
  for a semicircular gauge. As in ggplot2, the background and the radius
  gridlines then run over the arc only, the panel is cropped to the box
  around it, and the radius axis runs along the arc's start spoke, on
  the side away from the arc. An `end` before `start` sweeps on past a
  full turn to reach it.

- inner_radius:

  Radius of the central hole as a fraction of the outer radius
  (`0`–`1`); `0` (default) is a filled disc, `> 0` a donut/ring.

- expand:

  If `TRUE` (default), the angle and radius axes keep their scales'
  usual padding, as described above. If `FALSE`, they span exactly their
  data, as in ggplot2, even when a scale sets its own `expand =`: the
  radius runs from the centre to the rim and a continuous angle's ends
  meet. A discrete angle still keeps half a band each side, as under
  `coord_polar()`, so its first and last levels do not share an angle
  (ggplot2's `coord_radial(expand = FALSE)` puts them on one); see
  [Differences from
  ggplot2](https://r-vellum.github.io/vellumplot/articles/ggplot2-differences.html).

- reverse:

  What to reverse, as in ggplot2 4: `"none"` (default), `"theta"` (the
  angle runs from `end` back to `start`, counter-clockwise on a full
  circle), `"r"` (the radius's high end at the centre, or at the inner
  radius) or `"thetar"` (both). `coord_radial(direction = )` is
  deprecated, as in ggplot2 4: any given `direction`, `1` included,
  reverses the angle as `reverse = "theta"` does (with `reverse = "r"`,
  as `"thetar"`), which on a partial arc or with a `start` runs it back
  from the arc's end rather than mirroring the arc.

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

The angle and radius axes span exactly their data, without the usual
padding, as in ggplot2's `coord_polar()`: the radius runs from the
centre to the rim, and a continuous angle's two ends meet at the start
angle, where breaks at both ends share one label (`"1/4"`). A discrete
angle keeps half a band each side. A scale's own `expand =` is kept.

Bars on the angle axis fill their whole band, so wedges meet without the
gaps ggplot2 draws; see [Differences from
ggplot2](https://r-vellum.github.io/vellumplot/articles/ggplot2-differences.html).

## See also

[`mark_pie()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md),
[`mark_donut()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md)

## Examples

``` r
vplot(mtcars) |> mark_bar(x = factor(cyl)) |> coord_polar(theta = "x")

vplot(mtcars) |>
  mark_bar(x = factor(cyl)) |>
  coord_radial(theta = "x", inner_radius = 0.3)
```
