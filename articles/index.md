# Articles

### Get started

- [Get
  started](https://r-vellum.github.io/vellumplot/articles/vellumplot.md):

  From a data frame to a rendered plot: build a spec, layer marks, train
  scales, and render it into a vellum scene.

### Building plots

- [Marks, layer by
  layer](https://r-vellum.github.io/vellumplot/articles/marks.md):

  A tour of the mark families: points, lines and bars, areas and
  intervals, free-form shapes, tiles and bins, text, images, and pie.
  How encodings map, how rows group into series, what happens to missing
  values, and how scales train across every layer on the panel.

- [Scales and
  guides](https://r-vellum.github.io/vellumplot/articles/scales-and-guides.md):

  How data values become colour, size, shape, opacity, line type, and
  axis positions. Continuous, discrete, binned, manual, gradient,
  date/time, and identity scales, limit shortcuts, trained domains, and
  controlling the legends they produce.

- [Facets and
  composition](https://r-vellum.github.io/vellumplot/articles/facets-and-composition.md):

  Two ways to make many panels: facet one plot across a variable with
  shared or free scales, and combine separate plots into one figure with
  concat, tags, insets, and repeats.

### Beyond scatter plots

- [Spatial and
  networks](https://r-vellum.github.io/vellumplot/articles/spatial-and-networks.md):

  Two data shapes that are not tidy rows of x and y: sf geometries drawn
  as maps with coord_sf, and igraph graphs laid out and drawn as
  node-link diagrams with vgraph.

- [Flows and
  hierarchies](https://r-vellum.github.io/vellumplot/articles/flows-and-hierarchies.md):

  Plot types whose positions come from a layout, not from x/y columns:
  sankey flow diagrams with vsankey (and, later, hierarchies).
  Axis-free, computed R-side, drawn through vellum primitives.

- [Statistical
  marks](https://r-vellum.github.io/vellumplot/articles/statistical-marks.md):

  Marks that transform data before drawing: histograms, frequency
  polygons, densities, per-group summaries, smooths and quantile lines,
  ECDFs, Q-Q plots, rugs, violins, ridgelines, dot plots, 2-D densities,
  and horizontal layouts, plus after_stat for reaching the computed
  variables and mark_datashade for millions of points.

- [Datashading a third of a billion
  points](https://r-vellum.github.io/vellumplot/articles/datashading.md):

  When there are too many points to draw one marker each, datashading
  bins them into a raster and colours by density. A tour of
  mark_datashade, ending with the full US Census (about 306 million
  points) shaded two ways.

- [Effects and
  themes](https://r-vellum.github.io/vellumplot/articles/effects-and-themes.md):

  The non-data look of a plot: built-in themes, custom theme elements,
  layer effects like glow and shadow, gradient fills, brand.yml themes,
  and the one-line hand-drawn sketch mode.

- [Declarative
  interactivity](https://r-vellum.github.io/vellumplot/articles/interactivity.md):

  Declare interaction as part of the plot: named selections bound to
  gestures, conditional encodings that style by membership, filters that
  show only the selection, and cross-view cross-filtering. Inert on a
  static render; enacted by a host such as vellumwidget.

- [Animation](https://r-vellum.github.io/vellumplot/articles/animation.md):

  Non-reactive keyframe animation: compile a plot into one keyframe per
  state, train the scales once over every state and freeze them, then
  tween and encode the in-between frames (GIF, APNG or animated SVG) in
  vellum’s parallel Rust backend.

### Background

- [The compiler: spec to
  scene](https://r-vellum.github.io/vellumplot/articles/the-compiler.md):

  vellumplot is not a wrapper around drawing calls. A plot is an
  inspectable, serializable spec, and a real compiler turns it into a
  vellum scene. This is what that means and why it is useful.

- [Specs, agents, and
  interoperability](https://r-vellum.github.io/vellumplot/articles/specs-and-agents.md):

  A vellumplot plot is a serializable document. This article shows the
  spec round-trip, how an LLM / MCP agent generates and validates plots,
  the Vega-Lite bridge (with a coverage table), and data-traceable
  provenance.

- [Accessibility](https://r-vellum.github.io/vellumplot/articles/accessibility.md):

  What every plot gets for free (a labelled, described SVG, a tagged
  PDF, a generated text alternative, and a keyboard- and
  screen-reader-navigable interactive widget), what that baseline does
  not cover, and how to author the rest.

- [Differences from
  ggplot2](https://r-vellum.github.io/vellumplot/articles/ggplot2-differences.md):

  Where vellumplot deliberately draws something other than ggplot2
  would, why, and how to get the ggplot2 result when there is a way.
