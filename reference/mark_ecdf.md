# Distribution marks

Marks that summarise the distribution of a variable. `mark_ecdf()` draws
the empirical cumulative distribution of `x` as a step; `mark_rug()`
draws marginal ticks at each datum; `mark_qq()` draws a
quantile-quantile plot of a `sample` against a theoretical distribution,
with `mark_qq_line()` adding the reference line. All respect a mapped
`color`/`fill` grouping.

## Usage

``` r
mark_ecdf(
  plot,
  ...,
  position = "identity",
  pad = TRUE,
  orientation = NA,
  blend = NULL,
  sketch = NULL,
  data = NULL
)

mark_rug(
  plot,
  ...,
  position = "identity",
  sides = "bl",
  length = 0.03,
  blend = NULL,
  data = NULL
)

mark_qq(
  plot,
  ...,
  position = "identity",
  distribution = "qnorm",
  blend = NULL,
  sketch = NULL,
  data = NULL
)

mark_qq_line(
  plot,
  ...,
  position = "identity",
  distribution = "qnorm",
  blend = NULL,
  sketch = NULL,
  data = NULL
)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- ...:

  Encodings. `mark_ecdf()` needs `x` (or `y`);
  `mark_qq()`/`mark_qq_line()` need `sample`; `mark_rug()` takes `x`
  and/or `y` (+ `color`, `alpha`, `linewidth`, `linetype`).

- position:

  Position adjustment; see
  [`mark_point()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md).
  A mark errors on a position it does not support, naming the ones it
  does.

- pad:

  For `mark_ecdf()`, `TRUE` (default) to carry the step out to the
  panel's edges, at 0 on the left and 1 on the right, as ggplot2's
  `stat_ecdf(pad = )`; `FALSE` starts it at the smallest value and ends
  it at the largest.

- orientation:

  For `mark_ecdf()`, `NA` (default) to infer it (along y when only `y`
  is mapped), `"x"` to accumulate along x, or `"y"` along y.

- blend, sketch, data:

  Standard layer arguments (see
  [`mark_point()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)).

- sides:

  Which edges `mark_rug()` draws ticks on: any of `"b"` (bottom), `"l"`
  (left), `"t"` (top), `"r"` (right); default `"bl"`.

- length:

  Rug tick length as a fraction of the panel (default `0.03`).

- distribution:

  Quantile function of the reference distribution for `mark_qq()` /
  `mark_qq_line()` (default
  [stats::qnorm](https://rdrr.io/r/stats/Normal.html)).

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

With only `y` mapped, `mark_ecdf()` accumulates along y and puts the
cumulative proportion on x, as ggplot2's `stat_ecdf()` does. On a
transformed axis it counts the transformed values: a value the transform
cannot show (a 0 on a log axis) is left out, with the "Removed n rows"
warning, and a reversed axis accumulates from its largest value.

Map `weight` on `mark_ecdf()` to weight the observations, as in ggplot2:
each step rises by the row's share of its group's total weight. A group
whose weights sum to 0 is skipped with a warning. The Q-Q marks, like
ggplot2's, ignore a `weight` (with a warning).

## Examples

``` r
vplot(mtcars) |> mark_ecdf(x = mpg)

vplot(mtcars) |> mark_point(x = wt, y = mpg) |> mark_rug()

vplot(mtcars) |> mark_qq(sample = mpg) |> mark_qq_line(sample = mpg)
```
