# Hand-drawn ("sketch") rendering

`sketch()` is
[`vellum::sketch()`](https://r-vellum.github.io/vellum/reference/vellum-deprecated.html),
re-exported — the one vocabulary vellumplot speaks for the hand-drawn
look (wobbly outlines, hachure fills, à la
[Rough.js](https://roughjs.com)). Pass a `sketch()` value to any mark's
`sketch =` argument, to an
[`element_line()`](https://r-vellum.github.io/vellumplot/reference/element.md)
/
[`element_rect()`](https://r-vellum.github.io/vellumplot/reference/element.md)
`sketch =` slot, or set it plot-wide with
[`theme_sketch()`](https://r-vellum.github.io/vellumplot/reference/theme_sketch.md):

## Details

    vplot(mpg) |> mark_point(x = displ, y = hwy, sketch = sketch(roughness = 1.2))

Sketch is a geometry property, not a layer
[effect](https://r-vellum.github.io/vellumplot/reference/glow.md): it
perturbs the mark itself (its wobble is generated natively in the vellum
engine, so it is exact, cross-backend, and works in PDF), rather than
compositing extra copies. Text is never sketched — pair a handwriting
`family` with it for a fully hand-drawn plot.

Resolution is most-specific-wins: a mark's `sketch =` beats an element
slot, which beats the plot-wide
[`theme_sketch()`](https://r-vellum.github.io/vellumplot/reference/theme_sketch.md)
default. At any level `sketch = NA` (or `FALSE`) forces that element
crisp, overriding a broader default; `sketch = NULL` inherits.

Its arguments are the sketch parameters of
[`vellum::sketch()`](https://r-vellum.github.io/vellum/reference/vellum-deprecated.html)
— `roughness`, `bowing`, `fill_style`, `fill_weight`, `hachure_angle`,
`hachure_gap`, `curve_tightness`, `disable_multi_stroke`,
`preserve_vertices`, `seed`; see there for defaults. It returns a
`vellum_sketch` object.

## See also

[`theme_sketch()`](https://r-vellum.github.io/vellumplot/reference/theme_sketch.md),
[`mark_point()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
[`element_line()`](https://r-vellum.github.io/vellumplot/reference/element.md)

## Examples

``` r
vplot(mtcars) |>
  mark_point(x = wt, y = mpg, sketch = sketch(roughness = 1.5, seed = 7))
#> Warning: `sketch()` was deprecated in vellum 0.24.0.
#> ℹ Please use `vl_sketch()` instead.
```
