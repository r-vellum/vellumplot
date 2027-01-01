# Provenance payload from a compiled scene

`provenance_payload_from_scene()` is
[`provenance_payload()`](https://r-vellum.github.io/vellumplot/reference/provenance_payload.md)
for a plot already compiled: a host that has compiled `x` (vellumwidget,
which draws the scene) passes that scene rather than have the plot
compiled again.

## Usage

``` r
provenance_payload_from_scene(x, scene, values = FALSE)
```

## Arguments

- x:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md)
  or composition.

- scene:

  `vellum::as_vellum_scene(x)`, the scene `x` compiles to.

- values:

  If `TRUE`, inline the source data rows (row-wise records) so the host
  needs no separate data access. Default `FALSE` (ids + row indices
  only).

## Value

As
[`provenance_payload()`](https://r-vellum.github.io/vellumplot/reference/provenance_payload.md).
