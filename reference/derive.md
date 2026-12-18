# Take a secondary axis's title from the primary axis

`derive()` is the default `name` of
[`dup_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md):
the secondary axis takes the primary axis's title as it is drawn (from
the scale's `name`,
[`labs()`](https://r-vellum.github.io/vellumplot/reference/labs.md), the
mapped expression or the primary axis guide's `title`). Give it to
`sec_axis(name = )` for the same. The object is the same as ggplot2's
`derive()`.

## Usage

``` r
derive()
```

## Value

An empty object of class `"derived"`.

## See also

[`sec_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)

## Examples

``` r
vplot(mtcars) |>
  mark_point(x = wt, y = mpg) |>
  scale_y_continuous(
    name = "Miles per gallon",
    sec.axis = sec_axis(~ . * 0.425, name = derive())
  )
```
