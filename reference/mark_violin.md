# Density-shape marks

Marks that draw a variable's distribution as a filled shape.
`mark_violin()` draws a mirrored kernel density of `y` per categorical
`x` (like a boxplot's footprint); `mark_ridgeline()` draws a kernel
density of `x` per categorical `y` as overlapping ridges.
`mark_dotplot()` bins `x` and stacks one dot per observation. As in
ggplot2's `geom_dotplot()` (its default `method = "dotdensity"`), a bin
starts at the first value past the previous bin's end and is centred on
the range of its values; a dot is one bin wide on the `x` axis, so the
dots of a stack and of neighbouring bins touch, and the stacks rise from
y = 0 on a 0-1 "count" axis whose numbers mean nothing (hide it with
`scale_y_continuous(breaks = NULL)`). A `size` is ignored, with a
warning. The whole layer is binned together and the dots of every group
(a mapped `fill`, say) stack in one pile per bin, as
`geom_dotplot(binpositions = "all", stackgroups = TRUE)`; ggplot2's
default bins each group on its own and overlaps their stacks. As in
ggplot2, a mapped `weight` weights `mark_violin()`'s density (its
bandwidth is still chosen from the values alone), and on
`mark_dotplot()` is the number of dots a row stands for, so it must be a
whole number.

## Usage

``` r
mark_violin(
  plot,
  ...,
  position = "dodge",
  bw = "nrd0",
  adjust = 1,
  trim = TRUE,
  scale = c("area", "count", "width"),
  orientation = NA,
  blend = NULL,
  sketch = NULL,
  data = NULL
)

mark_ridgeline(
  plot,
  ...,
  position = "identity",
  bw = "nrd0",
  adjust = 1,
  height = 1.4,
  blend = NULL,
  sketch = NULL,
  data = NULL
)

mark_dotplot(
  plot,
  ...,
  position = "identity",
  binwidth = NULL,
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

  Encodings. `mark_violin()` needs categorical `x` and numeric `y`;
  `mark_ridgeline()` needs numeric `x` and categorical `y`;
  `mark_dotplot()` needs `x`. A mapped `color`/`fill` sets the shape
  fill. A `linetype` dashes the outlines of `mark_dotplot()`'s dots, as
  in ggplot2.

- position:

  Position adjustment; see
  [`mark_point()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md).
  A mark errors on a position it does not support, naming the ones it
  does. `mark_violin()` dodges its groups by default (`"dodge"`, as
  ggplot2's `geom_violin()`): side by side, with no gap between them.

- bw:

  For `mark_violin()` and `mark_ridgeline()`, the smoothing bandwidth,
  as in ggplot2: a positive number, or the name of a rule (`"nrd0"`, the
  default, `"nrd"`, `"ucv"`, `"bcv"`, `"sj"` and `"sj-dpi"`; see
  [`mark_density()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)).
  `mark_violin()` applies the rule to each violin's values.
  `mark_ridgeline()` gives all its ridges one bandwidth, as ggridges
  does: the mean of the rule's bandwidths of the ridges with at least
  two values, chosen per facet panel (in an animation, per panel once
  over all its states), with a message per panel saying which.

- adjust:

  Kernel-density bandwidth multiplier (violin/ridgeline).

- trim:

  For `mark_violin()`, `TRUE` (default, as ggplot2) ends each violin at
  the smallest and largest value of its data; `FALSE` lets the kernel's
  tails run on past them.

- scale:

  For `mark_violin()`, how the violins of a panel are sized against each
  other, as ggplot2's `geom_violin()`: `"area"` (default) draws the
  densest violin at the full width and every other in proportion to its
  peak density, so all violins have the same area; `"count"` also weighs
  each violin by its number of values; `"width"` draws every violin at
  the full width.

- orientation:

  For `mark_violin()`, `NA` (default) to infer it from the data
  (horizontal when `y` is discrete and `x` is not, as in ggplot2), `"x"`
  for vertical violins along a discrete `x`, or `"y"` for horizontal
  violins along `y`.

- blend, sketch, data:

  Standard layer arguments (see
  [`mark_point()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)).

- height:

  Height of the tallest ridge as a multiple of the row band (ridgeline;
  default `1.4`, so adjacent ridges overlap slightly). As in ggridges
  (its `scale`), every ridge of a panel shares that scale, so a ridge
  drawn lower than another has a lower density, and all of them run over
  the panel's whole range of `x`.

- binwidth:

  Dot-plot bin width, or `NULL` for a 30th of the position scale's
  range, as in ggplot2: every layer's values on the axis (shared across
  fixed facets) or the scale's `limits`.

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

`mark_violin()` draws a violin at most 0.8 of the band wide, where
ggplot2 uses 0.9; see [Differences from
ggplot2](https://r-vellum.github.io/vellumplot/articles/ggplot2-differences.html).

`mark_violin()`'s stat estimates one density per violin and gives every
row these variables of ggplot2's `stat_ydensity()` at the row's own
value, which
[`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md)
reads: `density`, `scaled` (the density over the violin's peak),
`ndensity` (the same as `scaled`), `count` (density times `n`), `n` (the
violin's number of values), `violinwidth` (the violin's width there, by
`scale`, as a fraction of the widest) and `width` (the share of the band
a violin may take, 0.8). ggplot2's `wdensity` and `quantile` are not
provided. A density on a transformed axis is per transformed unit, as in
ggplot2. A violin is drawn in the fill of its first row. Where the
trained scale moves a value (`oob = "squish"`, an infinite value on the
panel edge), the variables are those of the violin drawn from the moved
values. `mark_ridgeline()`'s stat likewise gives every row its ridge's
`density` at the row's value, `scaled` (over the ridge's peak),
`ndensity` (the same as `scaled`), `count` (density times `n`) and `n`;
ggplot2's `wdensity` is not provided. Where the trained scale moves a
value, the variables are those of the ridges drawn from the moved
values.

## Examples

``` r
df <- data.frame(g = rep(letters[1:3], each = 50), v = rnorm(150))
vplot(df) |> mark_violin(x = g, y = v)

vplot(df) |> mark_violin(x = v, y = g) # horizontal

vplot(df) |> mark_ridgeline(x = v, y = g)
#> Picking joint bandwidth of 0.394

vplot(df) |> mark_dotplot(x = v)
```
