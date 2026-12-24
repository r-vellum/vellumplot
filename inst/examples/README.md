# vellumplot examples

A tour of (nearly) everything vellumplot can draw. Each script is standalone:
it loads the package, builds a handful of plots, and renders them as PNGs into
a `figures/` subfolder.

```sh
# from this directory
cd inst/examples
Rscript 01-basic-marks.R          # run one
for f in [0-9]*.R; do Rscript "$f"; done   # run them all
```

Outputs land in `inst/examples/figures/`. The scripts only use base R datasets
(`mtcars`, `datasets::penguins`, `iris`, `faithful`, …) plus a little simulated
data, so nothing beyond vellumplot needs to be installed — the exceptions are
`18-spatial-maps.R` (optional `sf` / `classInt`) and `19-datashader-census.R`
(optional `arrow` / `dplyr` plus a large one-time download); both skip themselves
if their packages are absent.

| Script | Feature group |
|--------|---------------|
| `01-basic-marks.R`        | point, line, rule, segment, bar, step |
| `02-statistical-marks.R`  | histogram, density, smooth, boxplot, summary, error bars |
| `03-heatmaps-2d.R`        | tile, raster, bin2d, hex |
| `04-area-ribbon-step.R`   | area, ribbon, step directions |
| `05-color-scales.R`       | continuous / discrete / manual / gradient colour |
| `06-size-shape-scales.R`  | size and shape aesthetics |
| `07-position-scales.R`    | limits, transforms, breaks/labels, discrete order |
| `08-coordinates.R`        | cartesian zoom, flip, fixed/equal aspect |
| `09-polar-pie-donut.R`    | polar rose, radar, pie, donut |
| `10-facets.R`             | facet_wrap, facet_grid, free scales, resolve_scale |
| `11-positions.R`          | jitter, stack, dodge, fill |
| `12-themes.R`             | built-in themes, legend positions, custom elements |
| `13-labels-richtext.R`    | labs, tags, captions, `vl_md()` rich text |
| `14-annotations.R`        | annotate text / label / point / segment / rect |
| `15-composition.R`        | concat, wrap_plots, design, spacer, inset, tags, repeat_ |
| `16-datashade-blend.R`    | datashading millions of points, auto, blend modes |
| `17-introspection.R`      | layout debug overlay, `vl_why_size()`, per-layer SVG ids |
| `18-spatial-maps.R`       | sf geometries, choropleths, classed breaks, `coord_sf` projection (needs `sf`) |
| `19-datashader-census.R`  | datashader's 306M-point US Census map: density + additive per-race shading (needs `arrow`/`dplyr` + a 1.44 GB download) |
| `20-networks.R`           | igraph node-link diagrams: stress/other layouts, node & edge aesthetics, filtered labels, directed arrows, self-loops, edge-width legend, large-graph batching (needs `igraph`/`graphlayouts`) |
| `21-cyberpunk-effects.R`  | `theme_cyberpunk()`, `glow()` layer effect on lines/points, `vl_linear_gradient()` fills |
| `22-layer-effects.R`      | `outline()`, `shadow()`, composing effects |
| `23-sketch.R`             | hand-drawn `vl_sketch()` marks, fill styles, `theme_sketch()`, per-element / per-layer control, cross-backend |
