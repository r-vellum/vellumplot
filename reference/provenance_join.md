# Join a plot's provenance to its rendered geometry

`provenance_join()` compiles `x` once and returns a tidy table tying
each drawn primitive to **both** the source data rows that produced it
(`rows`, a list column) **and** its device-pixel geometry (`x0`, `y0`,
`x1`, `y1`, `x`, `y`, `w`, `h`) from
[`vellum::vl_scene_model()`](https://r-vellum.github.io/vellum/reference/vl_scene_model.html).
It is the consumer of the provenance table that
[`plot_provenance()`](https://r-vellum.github.io/vellumplot/reference/plot_provenance.md)
emits — the substrate for click-to-source interactivity, auditing "which
rows made this element?", and linked views.

## Usage

``` r
provenance_join(x, level = c("grob", "element"))
```

## Arguments

- x:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md)
  or composition.

- level:

  `"grob"` for one row per emitted grob, or `"element"` for one row per
  drawn element.

## Value

A data frame: `id`, `layer`, `mark`, `kind`, `panel`, `source` (the
table `rows` refer to, see
[`plot_provenance()`](https://r-vellum.github.io/vellumplot/reference/plot_provenance.md)),
the pixel bbox (`x0`, `y0`, `x1`, `y1`, `x`, `y`, `w`, `h`), `n_rows`,
and `rows` (a list column of integer source-row indices). With
`level = "element"`, also `element` (the element's 1-based position
within its grob) and `key` (its SVG `data-key`, `NA` for an unkeyed
layer). Empty for a plot with no mark grobs.

## Details

With `level = "grob"` (the default) there is one row per emitted grob: a
colour-mapped scatter is one grob per layer and panel, so its row covers
every point, and its box bounds them all. With `level = "element"` there
is one row per drawn element (a point, a bar, a label, the one shape of
a line), with that element's own rows and box. A grob whose elements do
not map to rows of their own (see
[`plot_provenance()`](https://r-vellum.github.io/vellumplot/reference/plot_provenance.md))
stays one row, with `element` and `key` `NA`. An element's key and box
come from
[`vellum::vl_scene_model()`](https://r-vellum.github.io/vellum/reference/vl_scene_model.html);
an unkeyed mark (a label, a line) has its box all the same, and `key`
`NA`.

## See also

[`plot_provenance()`](https://r-vellum.github.io/vellumplot/reference/plot_provenance.md),
[`vellum::vl_scene_model()`](https://r-vellum.github.io/vellum/reference/vl_scene_model.html)

## Examples

``` r
df <- data.frame(wt = mtcars$wt, mpg = mtcars$mpg, cyl = factor(mtcars$cyl))
p <- vplot(df) |> mark_point(x = wt, y = mpg, color = cyl)
pj <- provenance_join(p)
pj[, c("id", "mark", "n_rows")]
#>                 id  mark n_rows
#> 1 layer-1-point-g1 point     32
# one row per point, each with its own source row
pe <- provenance_join(p, level = "element")
head(pe[, c("id", "element", "n_rows", "x", "y")])
#>                 id element n_rows        x        y
#> 1 layer-1-point-g1       1      1 196.2421 182.6823
#> 2 layer-1-point-g1       2      1 223.7227 182.6823
#> 3 layer-1-point-g1       3      1 163.9121 160.2541
#> 4 layer-1-point-g1       4      1 260.3634 177.6983
#> 5 layer-1-point-g1       5      1 284.6110 211.3406
#> 6 layer-1-point-g1       6      1 286.7663 218.8167
```
