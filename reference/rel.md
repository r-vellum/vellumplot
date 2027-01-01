# Relative sizing

`rel()` gives a theme element size as a multiple of the size it
inherits, as in ggplot2.
`theme(axis.text = element_text(size = rel(0.8)))` draws the axis text
at 80% of the base text size, so it follows a later
`theme(text = element_text(size = ...))` or a preset's `base_size`.

## Usage

``` r
rel(x)
```

## Arguments

- x:

  A single positive number, the multiplier.

## Value

A number of class `rel`, for the `size` of
[`element_text()`](https://r-vellum.github.io/vellumplot/reference/element.md),
the `linewidth` of
[`element_line()`](https://r-vellum.github.io/vellumplot/reference/element.md)
or
[`element_rect()`](https://r-vellum.github.io/vellumplot/reference/element.md),
or a tick length in
[`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md).

## Details

A `rel()` size is resolved against the parent element in the theme tree
(`text` -\> `axis.text` -\> `axis.text.x` and so on). Set on a slot that
already holds an absolute size, such as the `text` root, it scales that
size instead: `theme(text = element_text(size = rel(2)))` doubles every
text size.

The `linewidth` of
[`element_line()`](https://r-vellum.github.io/vellumplot/reference/element.md)
and
[`element_rect()`](https://r-vellum.github.io/vellumplot/reference/element.md)
takes a `rel()` the same way, as in ggplot2:
`theme(panel.grid.minor = element_line( linewidth = rel(0.5)))` draws
the minor grid half as wide as the major grid it inherits from. A
relative width with no width above it scales the width of an unset line,
1.

Tick lengths below `axis.ticks.length` take a `rel()` too (see
[`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)):
`theme(axis.minor.ticks.length = rel(0.5))` draws minor ticks at half
the major length of their side.

## Examples

``` r
vplot(mtcars) |>
  mark_point(x = wt, y = mpg) |>
  theme(axis.text = element_text(size = rel(1.2)))
```
