# Theme elements

Typed building blocks for
[`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md).
Each describes how a family of theme slots is drawn; any property left
`NULL` is inherited from the slot's parent in the theme tree.
`element_blank()` draws nothing.

## Usage

``` r
element_text(
  family = NULL,
  face = NULL,
  colour = NULL,
  color = NULL,
  size = NULL,
  cex = NULL,
  hjust = NULL,
  vjust = NULL,
  angle = NULL,
  lineheight = NULL,
  margin = NULL,
  weight = NULL
)

element_line(
  colour = NULL,
  color = NULL,
  linewidth = NULL,
  linetype = NULL,
  lineend = NULL,
  sketch = NULL
)

element_rect(
  fill = NULL,
  colour = NULL,
  color = NULL,
  linewidth = NULL,
  linetype = NULL,
  sketch = NULL
)

element_blank()
```

## Arguments

- family, face, size, cex, colour, color, hjust, vjust, angle,
  lineheight, margin:

  Text properties. `color` is an alias for `colour`; `size` is in points
  and `cex` is a relative multiplier on the inherited `size`; `margin`
  is a numeric vector of millimetres (recycled to length 4: top, right,
  bottom, left), the room around the text of `plot.title`,
  `plot.subtitle`, `plot.caption`, `plot.tag`, `axis.title.x`,
  `axis.title.y` and `strip.text`. A
  [`ggplot2::margin()`](https://ggplot2.tidyverse.org/reference/element.html)
  (or any absolute grid unit) is converted to millimetres, so
  `margin(t = 20)` is 20 pt, about 7.03 mm. An `NA` side, such as those
  [`ggplot2::margin_part()`](https://ggplot2.tidyverse.org/reference/element.html)
  leaves unset, keeps the element's own default margin on that side
  (ggplot2 fills it from the parent element instead). Set it on those
  elements themselves: as in ggplot2's complete themes, each of them
  sets its own margin, so one set on a parent element such as
  `axis.title` does not reach them. A secondary axis title mirrors its
  axis's margin (vellumplot has no `axis.title.x.top`: the top x title
  takes the bottom one's top margin below it). Unset, each keeps the
  room vellumplot has always given it (for example 1.4 mm above and
  below the plot title). Tick labels and legend text do not take a
  margin.

- weight:

  Font weight for text: a number from `100` to `900` in steps of 100
  (300 light, 400 regular, 600 semi-bold, 700 bold) or a CSS weight name
  such as `"light"` or `"semi-bold"`, for families that ship more than
  regular and bold (see
  [`vellum::vl_gpar()`](https://r-vellum.github.io/vellum/reference/vl_gpar.html)'s
  `fontweight`). It keeps the italic of `face`; a bold `face` draws at
  least 700, so `face = "bold"` on a title stays bold under a light
  inherited weight. `NULL` (default) inherits.

- linewidth, linetype, lineend:

  Line properties.

- sketch:

  For `element_line()` / `element_rect()`, a
  [`vl_sketch()`](https://r-vellum.github.io/vellumplot/reference/vl_sketch.md)
  spec giving that theme element (gridlines, axis lines, ticks,
  panel/strip/legend backgrounds) a hand-drawn look, `NA` to force it
  crisp, or `NULL` (default) to inherit from its parent element / the
  plot-wide
  [`theme_sketch()`](https://r-vellum.github.io/vellumplot/reference/theme_sketch.md)
  default. Text elements are never sketched.

- fill:

  Fill colour (rectangles).

## Value

An element object for use in
[`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md).

## Examples

``` r
vplot(mtcars) |>
  mark_point(x = wt, y = mpg) |>
  theme(plot.title = element_text(size = 16), panel.grid.minor = element_blank())
```
