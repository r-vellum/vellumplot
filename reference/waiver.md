# A default marker for scale arguments

`waiver()` is the default of every scale's `labels`: it asks the scale
to compute its labels from the breaks. It differs from `NULL`, which
hides the labels (the ticks or keys stay). The object is the same as
ggplot2's `waiver()`, so code ported from ggplot2 that spells it out
works unchanged.

## Usage

``` r
waiver()
```

## Value

An empty object of class `"waiver"`.

## Examples

``` r
# default labels, spelled out
vplot(mtcars) |>
  mark_point(x = wt, y = mpg) |>
  scale_x_continuous(labels = waiver())


# no tick labels on y
vplot(mtcars) |>
  mark_point(x = wt, y = mpg) |>
  scale_y_continuous(labels = NULL)
```
