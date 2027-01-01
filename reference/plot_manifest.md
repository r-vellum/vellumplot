# A reproducibility manifest for a plot

`plot_manifest()` returns a small, serializable fingerprint of a plot: a
hash of its input data (order- and column-sensitive), the data's shape
and column names, a structural hash of the spec, and the number of
emitted elements. It is what
[`plot_svg()`](https://r-vellum.github.io/vellumplot/reference/plot_svg.md)
can embed (with `manifest = TRUE`) so a figure carries its own
provenance, and what
[`plot_verify()`](https://r-vellum.github.io/vellumplot/reference/plot_verify.md)
recomputes to confirm a figure still matches its data.

## Usage

``` r
plot_manifest(x)
```

## Arguments

- x:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md),
  or a
  [`free()`](https://r-vellum.github.io/vellumplot/reference/free.md)
  one, whose manifest is its plot's.

## Value

A named list: `version` (the manifest format, `"2"`), `data` (a
`hash`/`nrow`/`columns` record), `spec_hash`, `n_elements`, and `fonts`
(the faces the plot resolved to, via
[`vellum::vl_font_pin()`](https://r-vellum.github.io/vellum/reference/vl_font_pin.html),
each a `path`/`index`/`glyphs` record). The fonts are what lets
[`plot_verify()`](https://r-vellum.github.io/vellumplot/reference/plot_verify.md)
tell a font-stack difference apart from a data change — the same pixels
are only guaranteed when the same fonts are present.

## Details

The data hash covers the data's column names, columns and row names, not
the columns vellumplot adds for its own use (such as per-row nudges), so
a figure verifies against the data frame it was drawn from. Text is
hashed as UTF-8, so the same strings in another encoding hash the same.

## See also

[`plot_verify()`](https://r-vellum.github.io/vellumplot/reference/plot_verify.md),
[`plot_svg()`](https://r-vellum.github.io/vellumplot/reference/plot_svg.md),
[`provenance_join()`](https://r-vellum.github.io/vellumplot/reference/provenance_join.md)

## Examples

``` r
plot_manifest(vplot(mtcars) |> mark_point(x = wt, y = mpg))$data$hash
#> [1] "cfda9280e056962dd48c37a961efb66e"
```
