# Draw simple-feature (sf) geometries

`mark_sf()` draws the geometry column of an `sf` object as a map layer:
`POINT`/`MULTIPOINT` render as points, `LINESTRING`/`MULTILINESTRING` as
polylines, and `POLYGON`/`MULTIPOLYGON` as filled paths (holes cut with
the even-odd rule, so ring winding need not be canonical). Coordinates
come from the geometry, so there are no `x`/`y` encodings; other
aesthetics map feature attributes as usual, e.g. `fill = AREA` for a
choropleth. Pair with
[`coord_sf()`](https://r-vellum.github.io/vellumplot/reference/coord_sf.md)
to reproject and lock the map aspect ratio.

## Usage

``` r
mark_sf(
  plot,
  ...,
  position = "identity",
  fill = NULL,
  color = NULL,
  alpha = NULL,
  linewidth = NULL,
  size = NULL,
  na_value = "grey80",
  merge = FALSE,
  blend = NULL,
  sketch = NULL,
  data = NULL
)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md)
  (from
  [`vplot()`](https://r-vellum.github.io/vellumplot/reference/vplot.md)).

- ...:

  Encodings mapping feature attributes to aesthetics: `fill`, `color`,
  `alpha`, `linewidth`, `size`. A geometry column is not encoded — it is
  read from the data.

- position:

  Position adjustment; see
  [`mark_point()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md).
  A mark errors on a position it does not support, naming the ones it
  does.

- fill, color, alpha, linewidth, size:

  Convenience aesthetic arguments; a constant or a mapped expression.

- na_value:

  Fill colour for features whose mapped `fill`/`color` value is `NA`. A
  discrete or class legend shows it as a swatch; a colour bar, as in
  ggplot2, keys none. Default `"grey80"`.

- merge:

  Dissolve adjacent features that share a fill into one region, so the
  internal borders between same-valued features disappear and each
  region is a single crisp path (no seam artefacts, and exact in PDF).
  The union is real boolean geometry via
  [`vellum::vl_path_op()`](https://r-vellum.github.io/vellum/reference/vl_path_op.html).
  Default `FALSE`. Ignored when the layer is interactive (merging would
  drop the per-feature keys).

- blend:

  Optional blend mode (see
  [`mark_point()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)).

- sketch:

  A
  [`vl_sketch()`](https://r-vellum.github.io/vellumplot/reference/vl_sketch.md)
  spec giving the layer a hand-drawn look, or `NULL` (default) to
  inherit.

- data:

  Optional layer data (an `sf` object); overrides the plot data.

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Details

`sf` is an optional dependency (in `Suggests`); `mark_sf()` errors with
an install hint if it is not available.

## See also

[`coord_sf()`](https://r-vellum.github.io/vellumplot/reference/coord_sf.md),
[`scale_fill_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_fill_binned.md)

## Examples

``` r
if (FALSE) { # \dontrun{
nc <- sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
vplot(nc) |> mark_sf(fill = BIR74) |> coord_sf()
} # }
```
