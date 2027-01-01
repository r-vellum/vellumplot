# Edge-width scale

Declare the scale for a mapped edge `linewidth` aesthetic (e.g.
`mark_edges(linewidth = weight)` on a
[`vgraph()`](https://r-vellum.github.io/vellumplot/reference/vgraph.md)
plot). The data range is rescaled to a line-width range and an
edge-width legend is drawn automatically.

## Usage

``` r
scale_edge_width(
  plot,
  range = NULL,
  limits = NULL,
  breaks = waiver(),
  name = waiver(),
  oob = NULL
)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- range:

  Output line-width range `c(min, max)`, or `NULL` for the default
  `c(0.3, 3)`.

- limits:

  Data limits `c(min, max)`, or `NULL` to train from the data.

- breaks:

  Explicit legend breaks,
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md)
  (the default) to compute them, `NULL` for no legend, or a function,
  such as
  [`scales::breaks_width()`](https://scales.r-lib.org/reference/breaks_width.html),
  given the scale's limits that returns them.

- name:

  Legend title. The default,
  [`waiver()`](https://r-vellum.github.io/vellumplot/reference/waiver.md),
  derives it from the encoding; `NULL` draws none.

- oob:

  What to do with values outside `limits`: `"censor"` (the edge gets no
  width and is not drawn), `"squish"` (the width of the nearest limit),
  `"keep"` (extrapolated past the range), or a `function(x, range)`.
  `NULL` (default) censors, as in ggraph.

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## See also

[`mark_edges()`](https://r-vellum.github.io/vellumplot/reference/mark_graph.md),
[`vgraph()`](https://r-vellum.github.io/vellumplot/reference/vgraph.md)

## Examples

``` r
if (FALSE) { # \dontrun{
g <- igraph::sample_gnp(20, 0.2)
g <- igraph::set_edge_attr(g, "w", value = runif(igraph::ecount(g)))
vgraph(g) |> mark_edges(linewidth = w) |> mark_nodes() |> scale_edge_width(range = c(0.3, 4))
} # }
```
