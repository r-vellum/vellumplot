# Inspect the compiled-scene provenance of a plot

Compiles `x` and returns its *provenance table*: one record per emitted
mark grob, tying each low-level primitive back to the data rows and
trained scales that produced it. Each record's `id` matches the grob's
`data-vellum-id` in the SVG output (and the `id` column of
[`vellum::vl_scene_model()`](https://r-vellum.github.io/vellum/reference/vl_scene_model.html)),
so it is a stable join key between the rendered scene and the grammar —
the substrate for interactivity, linked views, and accessibility.

## Usage

``` r
plot_provenance(x)
```

## Arguments

- x:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md)
  or plot composition.

## Value

A list of provenance records (see Details). Empty for a plot that emits
no mark grobs.

## Details

Each record is a plain, serializable list:

- `id`:

  stable node id, equal to `grob@id` / SVG `data-vellum-id` (join key).

- `layer`:

  1-based layer index within the (sub-)plot spec.

- `mark`:

  mark type (`"point"`, `"line"`, …).

- `kind`:

  `"mark"` (the core layer) or `"effect"` (a decorative underlay).

- `panel`:

  facet panel key (`"panel-r-c"`), or `NA` for a single panel. In a
  composition, the cell's id: `"cell-<k>"` for an aligned cell,
  `"cell-<k>-panel-r-c"` for a cell laid out on its own.

- `channels`:

  aesthetic → trained-scale reference (`scale`, `type`, `domain`).

- `rows`:

  the original input-data row indices this grob draws: rows of the whole
  source table (not of a facet panel's subset).

- `source`:

  the table `rows` refer to: `"plot"` for the plot's data, or
  `"layer:<i>"` for layer `i`'s own `data =`.

- `n_elements`:

  how many elements the grob draws (points, bars, segments, labels, or 1
  for a line, area or box), when each has rows of its own; absent
  otherwise (see below).

- `element_rows`:

  the source rows of those elements, in drawing order. Absent when they
  are `rows` as they stand (a scatter: element `i` draws `rows[i]`).

- `element_offsets`:

  0-based cuts of the element rows, `n_elements + 1` of them: element
  `i` draws rows `(element_offsets[i] + 1)` to `element_offsets[i + 1]`.
  Absent when each element draws exactly one row.

- `source_keys`:

  `TRUE` when the grob's elements carry data keys only so a host can
  tell which one was clicked
  ([`inspect_source()`](https://r-vellum.github.io/vellumplot/reference/inspect_source.md)
  on a plot that declares nothing else interactive): a host keeps them
  out of hover and selection. Absent otherwise.

One grob draws many elements: a colour-mapped scatter is one grob per
layer and panel, and its `rows` are the rows of every point. The element
fields say which rows each point, bar or label draws, compactly (one
integer vector and its cuts);
[`provenance_join()`](https://r-vellum.github.io/vellumplot/reference/provenance_join.md)
with `level = "element"` expands them into one row per element, with its
key and box. A bar or bin of a counting stat names the rows it counts, a
hexagon the rows binned into it, and a box, violin, density curve or
fitted line of a grouped stat the rows of its group; a line or area only
the rows it draws a vertex for. An ungrouped summary (one smooth over
the whole layer), a layout mark (sankey, chord, treemap, waffle, ...)
and a few reference or raster marks (rules, rasters, datashade) draw
elements that stand for the whole layer, so they have no element fields
and `rows` is the whole layer (in a faceted plot, the panel's rows).

## See also

[`vellum::vl_scene_model()`](https://r-vellum.github.io/vellum/reference/vl_scene_model.html)
and vellum's [scene contract
article](https://r-vellum.github.io/vellum/articles/scene-contract.html).

## Examples

``` r
df <- data.frame(wt = mtcars$wt, mpg = mtcars$mpg, model = rownames(mtcars))
p <- vplot(df) |> mark_point(x = wt, y = mpg, data_id = model)
prov <- plot_provenance(p)
prov[[1]]$id
#> [1] "layer-1-point-g1"
```
