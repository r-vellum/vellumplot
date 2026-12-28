#' @include classes.R
NULL

# ---------------------------------------------------------------------------
# The mark registry: one record per layer mark id (`LayerSpec@mark`), read by
# every consumer that needs to know what a mark is or does -- the emitter
# dispatch (`.emit_layer()`), the per-mark resolve step (`.resolve_layer()`),
# the axis footprint widening (`.widen_for_footprints()`), the legend key
# glyph, the alt text, the position checks, the missing-value policy and the
# effect, clipping and coord checks. Adding a mark means adding a record here;
# the consumers follow.
#
# Fields (one record per mark id):
#   id            the layer's mark id
#   constructor   the user-facing function that adds the mark (one mark id
#                 can come from several: `mark_histogram()` adds a "bar")
#   emit          the emitter, `fn(scene, L, scales)`
#   resolve       NULL, or a per-mark resolve step,
#                 `fn(r, layer, data)`, where `r` holds the resolved `values`,
#                 `types` and `n`; it returns `r`, changed, and may add the
#                 mark's own resolved fields (`sf`, `sankey`, `ds`, ...)
#   footprint     NULL, or the function giving the native extent
#                 the mark draws past its data along an axis,
#                 `fn(L, aes, sc)` (see `.widen_for_footprints()`)
#   key_glyph     the legend key it draws with: "point", "line", "label",
#                 the "square" swatch, or "blank" for none
#   phrase        the chart-type phrase of the alt text for a layer its own
#                 constructor added ("scatter plot"), or a function of the
#                 layer giving it
#   phrases       the phrases for the other constructors that add the mark,
#                 by constructor (`mark_histogram = "histogram"`)
#   aes           the scaled aesthetics (`.SCALED_AES`) it draws, as its
#                 ggplot2 geom takes them (with the vellumplot additions it
#                 documents, such as `pattern` on the filled marks and a lone
#                 `color` filling a raster); another is warned about with
#                 ggplot2's "Ignoring unknown aesthetics" and trains no scale
#                 or legend, though, mapped, it still groups the rows, as in
#                 ggplot2 (`.drop_undrawn_values()`). NULL for a mark that
#                 takes them all (sf, the graph and layout marks, the
#                 vellumplot-only marks)
#   positions     the position adjustments it supports besides `identity`
#                 and `nudge`, which every mark takes
#   na            what it does with a row missing a continuous position:
#                 "remove" (one element per row, the row is left out with a
#                 warning), "gap" (a path breaks there under the identity
#                 stat) or NULL (it computes its own positions)
#   graph         the graph identity its elements carry for an interactive
#                 host: "nodes", "edges", "flow" or NULL
#   flags         what else holds for it, from `.MARK_FLAGS`
#   vl            NULL, or how `spec_to_vegalite()` draws it (`.vl_record()`):
#                 the Vega-Lite mark type, its default stroke width in px,
#                 its default paint and whether `spec_from_vegalite()` reads
#                 that type back as this mark
# ---------------------------------------------------------------------------

# The flags a mark record may carry.
.MARK_FLAGS <- c(
  # its emitter honours a constant paint (gradient or pattern) `fill`; any
  # other mark would pass the paint into an undefined per-row fill, so
  # `.emit_layer()` rejects it up front (inherently multi-category fills --
  # pie, donut, sunburst, chord -- take textures from the mapped `pattern`)
  "paint",
  # draws one element per resolved row, so a row censored after the stat is
  # not drawn (`.censored_elements()`)
  "element",
  # draws nothing for a row whose size is missing
  "size_drop",
  # varies stroke width per element and drops a row whose line width is
  # missing; it reads the `linewidth` scale
  "linewidth_rows",
  # a graph edge: a mapped `linewidth` trains the edge width scale
  # (`scale_edge_width()`) rather than the `linewidth` one, so a graph can map
  # edge width and a line's width to different variables in one plot
  "edge_width",
  # drawn from the edge table: a faceted graph keeps a panel's edges only
  "edge_table",
  # its opacity is the `edge_alpha` channel
  "edge_alpha",
  # lays out a dodge or jitter itself; the generic native step skips it
  "own_position",
  # maps its own position axes, so a nudge along a discrete axis shifts its
  # `map` (`.nudge_native_map()`)
  "nudge_map",
  # takes a nudge along a discrete axis in its own geometry
  "nudge_geometry",
  # has no width of its own along the dodge axis
  "widthless",
  # takes a constant vector, one line per value, whatever the data's row
  # count (`mark_rule(yintercept = c(2, 10))`), as ggplot2's `geom_hline()`
  # and `geom_abline()` take one as a parameter
  "reference_line",
  # filled, with `color` stroking the outline
  "outline",
  # filled, with `fill` filling and a `color` beside it outlining
  "fill_outline",
  # glow(), outline() and shadow() decorate it
  "stroke_effects",
  # shadow() and glow() decorate it as text
  "text_effects",
  # a whole-plot layout in an axis-free panel: no other layers, no facets
  "layout",
  # its geometry legitimately extends past the panel bbox, so it is never
  # clipped: graph decorations (self-loops, node markers) and physically sized
  # annotations (grob / sparkline insets pinned at a data point near the
  # edge). A plot made entirely of these leaves the whole panel unclipped; a
  # mixed plot clips the panel for its ordinary marks and draws only these in
  # an unclipped sibling overlay (see `.dp_draw_panels`)
  "boundary",
  # drawn one per series (an animation matches it by group, never by row)
  "series",
  # `coord_trans()` warps it
  "trans",
  # a density shape per group, one fill and outline each, so a style that
  # varies within a group is dropped (`.drop_varying_shape_style()`)
  "density_shape"
)

.mark_entry <- function(
  id,
  constructor = paste0("mark_", id),
  emit,
  resolve = NULL,
  footprint = NULL,
  key_glyph = "square",
  phrase = NULL,
  phrases = character(),
  aes = NULL,
  positions = character(),
  na = NULL,
  graph = NULL,
  flags = character(),
  vl = NULL
) {
  stopifnot(is.function(emit), all(flags %in% .MARK_FLAGS))
  list(
    id = id,
    constructor = constructor,
    emit = emit,
    resolve = resolve,
    footprint = footprint,
    key_glyph = key_glyph,
    phrase = phrase,
    phrases = phrases,
    aes = aes,
    positions = positions,
    na = na,
    graph = graph,
    flags = flags,
    vl = vl
  )
}

# The Vega-Lite side of a mark record: `mark`, the Vega-Lite mark type it
# exports as; `stroke_width`, the stroke width it draws with no `linewidth`,
# in px (an R lwd is 1/96 inch, the size of a CSS px), or NULL to leave
# Vega-Lite's; `paint`, the colour it draws with when neither `color` nor
# `fill` is mapped or set and the role that colour plays (a light-theme
# literal, the stroke of a line-like mark or the fill of a filled one, as the
# emitter passes it to `.geom_paint()`), or NULL; and `import`, whether a
# Vega-Lite `mark` reads back as this mark. Several marks export as one
# Vega-Lite type (a segment is a rule); one of them reads it back.
.vl_record <- function(
  mark,
  stroke_width = NULL,
  paint = NULL,
  import = FALSE
) {
  list(mark = mark, stroke_width = stroke_width, paint = paint, import = import)
}

# The aesthetics that train a non-positional scale, which a mark's `aes`
# restricts, and the sets most marks take.
.SCALED_AES <- c(
  "color",
  "fill",
  "alpha",
  "size",
  "shape",
  "linewidth",
  "linetype",
  "pattern"
)
.STROKE_AES <- c("color", "alpha", "linewidth", "linetype")
.FILLED_AES <- c(.STROKE_AES, "fill", "pattern")

# The positions each family of marks supports, in the order messages list
# them (`.positions_for()`).
.MARK_POSITIONS <- c(
  "stack",
  "fill",
  "dodge",
  "dodge2",
  "jitter",
  "jitterdodge",
  "sina"
)
.POS_STACK_DODGE_JITTER <- c("stack", "fill", "dodge", "dodge2", "jitter")
.POS_DODGE <- c("dodge", "dodge2")

# The registry is built on first use, when every emitter and hook it holds is
# defined (they live in files collated after this one), and kept.
.mark_registry_cache <- new.env(parent = emptyenv())

.mark_registry <- function() {
  .mark_registry_cache$marks %||%
    (.mark_registry_cache$marks <- .build_mark_registry())
}

.build_mark_registry <- function() {
  marks <- list(
    .mark_entry(
      "point",
      emit = .emit_point,
      vl = .vl_record(
        "point",
        stroke_width = 1,
        paint = c("black", "colour"),
        import = TRUE
      ),
      key_glyph = "point",
      phrase = "scatter plot",
      positions = .MARK_POSITIONS,
      na = "remove",
      flags = c(
        "element",
        "size_drop",
        "own_position",
        "widthless",
        "stroke_effects",
        "trans"
      ),
      phrases = c(
        mark_qq = "Q-Q plot",
        mark_dotplot = "dot plot",
        mark_count = "count plot",
        mark_summary = "summary plot"
      ),
      aes = c("color", "fill", "alpha", "size", "shape")
    ),
    .mark_entry(
      "line",
      emit = .emit_line,
      vl = .vl_record(
        "line",
        stroke_width = 1.5,
        paint = c("black", "colour"),
        import = TRUE
      ),
      key_glyph = "line",
      phrase = "line chart",
      na = "gap",
      flags = c(
        "linewidth_rows",
        "stroke_effects",
        "series",
        "trans"
      ),
      phrases = c(
        mark_freqpoly = "frequency polygon",
        mark_quantile = "quantile regression plot",
        mark_qq_line = "Q-Q line",
        mark_path = "path plot"
      ),
      aes = .STROKE_AES
    ),
    .mark_entry(
      "step",
      emit = .emit_step,
      vl = .vl_record("line", stroke_width = 1.5, paint = c("black", "colour")),
      key_glyph = "line",
      phrase = "step chart",
      na = "gap",
      flags = c(
        "linewidth_rows",
        "stroke_effects",
        "series",
        "trans"
      ),
      phrases = c(mark_ecdf = "ECDF plot"),
      aes = .STROKE_AES
    ),
    .mark_entry(
      "blank",
      constructor = "expand_limits",
      emit = function(scene, L, scales) scene,
      key_glyph = "blank",
      phrase = "blank plot"
    ),
    .mark_entry(
      "rule",
      emit = .emit_rule,
      vl = .vl_record(
        "rule",
        stroke_width = 1,
        paint = c("grey40", "colour"),
        import = TRUE
      ),
      key_glyph = "line",
      phrase = "reference-line plot",
      flags = c("reference_line", "stroke_effects"),
      aes = .STROKE_AES
    ),
    .mark_entry(
      "abline",
      emit = .emit_abline,
      flags = "reference_line",
      phrase = "reference-line plot",
      aes = .STROKE_AES
    ),
    .mark_entry(
      "fun",
      constructor = "mark_function",
      emit = .emit_function,
      phrase = "function plot",
      aes = .STROKE_AES
    ),
    .mark_entry(
      "smooth",
      emit = .emit_smooth,
      key_glyph = "line",
      phrase = "smoothed-trend plot",
      na = "remove",
      flags = c("series", "trans"),
      aes = c(.STROKE_AES, "fill")
    ),
    .mark_entry(
      "segment",
      emit = .emit_segment,
      vl = .vl_record("rule", stroke_width = 1, paint = c("black", "colour")),
      key_glyph = "line",
      phrase = "segment plot",
      na = "remove",
      flags = c(
        "element",
        "linewidth_rows",
        "stroke_effects"
      ),
      phrases = c(mark_curve = "curve plot", mark_spoke = "spoke plot"),
      aes = .STROKE_AES
    ),
    .mark_entry(
      "edges",
      emit = .emit_edges,
      key_glyph = "line",
      phrase = "network graph",
      graph = "edges",
      flags = c(
        "edge_table",
        "edge_alpha",
        "edge_width",
        "stroke_effects",
        "boundary"
      )
    ),
    .mark_entry(
      "nodes",
      emit = .emit_point,
      key_glyph = "point",
      phrase = "network graph",
      graph = "nodes",
      flags = c("size_drop", "stroke_effects", "boundary", "trans")
    ),
    .mark_entry(
      "edge_bundle",
      emit = .emit_edge_bundle,
      key_glyph = "line",
      flags = c(
        "edge_table",
        "edge_alpha",
        "edge_width",
        "stroke_effects",
        "boundary"
      ),
      phrase = "network graph"
    ),
    .mark_entry(
      "flow_map",
      emit = .emit_flow_map,
      graph = "flow",
      flags = c("edge_table", "edge_width", "stroke_effects", "boundary"),
      phrase = "flow map"
    ),
    .mark_entry(
      "node_pie",
      emit = .emit_node_pie,
      resolve = .resolve_node_pie,
      graph = "nodes",
      flags = "boundary",
      phrase = "network graph"
    ),
    .mark_entry(
      "node_text",
      emit = .emit_text,
      phrase = "node labels",
      graph = "nodes",
      flags = c("size_drop", "text_effects", "boundary", "trans")
    ),
    .mark_entry(
      "edge_text",
      emit = .emit_text,
      flags = c("size_drop", "edge_table", "text_effects", "boundary"),
      phrase = "edge labels"
    ),
    .mark_entry(
      "bar",
      emit = .emit_bar,
      vl = .vl_record(
        "bar",
        stroke_width = 0.5,
        paint = c("grey35", "fill"),
        import = TRUE
      ),
      phrase = "bar chart",
      positions = c("stack", "fill", "dodge", "dodge2"),
      na = "remove",
      flags = c(
        "paint",
        "element",
        "own_position",
        "nudge_geometry",
        "fill_outline",
        "trans"
      ),
      phrases = c(
        mark_histogram = "histogram",
        mark_pie = "pie chart",
        mark_donut = "donut chart"
      ),
      aes = .FILLED_AES
    ),
    .mark_entry(
      "area",
      emit = .emit_area,
      vl = .vl_record(
        "area",
        stroke_width = 0.5,
        paint = c("grey20", "fill"),
        import = TRUE
      ),
      phrase = "area chart",
      positions = c("stack", "fill"),
      na = "gap",
      flags = c("paint", "fill_outline", "series", "trans"),
      phrases = c(mark_density = "density plot"),
      aes = .FILLED_AES
    ),
    .mark_entry(
      "ribbon",
      emit = .emit_ribbon,
      phrase = "ribbon chart",
      na = "gap",
      flags = c("paint", "fill_outline", "series", "trans"),
      aes = .FILLED_AES
    ),
    .mark_entry(
      "rect",
      emit = .emit_rect,
      # a tile reads back from Vega-Lite's rect, which this writes too
      vl = .vl_record("rect", paint = c("grey35", "fill")),
      phrase = "shaded rectangle",
      na = "remove",
      flags = c("paint", "element", "fill_outline", "trans"),
      aes = .FILLED_AES
    ),
    .mark_entry(
      "tile",
      emit = .emit_tile,
      vl = .vl_record(
        "rect",
        stroke_width = 0.5,
        paint = c("grey20", "fill"),
        import = TRUE
      ),
      phrase = "heatmap",
      na = "remove",
      flags = c("paint", "element", "fill_outline", "trans"),
      phrases = c(mark_bin2d = "binned heatmap"),
      aes = .FILLED_AES
    ),
    .mark_entry(
      "raster",
      emit = .emit_raster,
      vl = .vl_record("rect", paint = c("grey20", "fill")),
      phrase = "heatmap",
      aes = c("color", "fill", "alpha")
    ),
    .mark_entry(
      "image",
      emit = .emit_image,
      phrase = "pictograph",
      flags = "trans"
    ),
    .mark_entry(
      "boxplot",
      emit = .emit_boxplot,
      vl = .vl_record("boxplot", import = TRUE),
      phrase = "box plot",
      positions = .POS_DODGE,
      na = "remove",
      flags = c("paint", "own_position", "nudge_map", "outline"),
      aes = c(.FILLED_AES, "shape", "size")
    ),
    .mark_entry(
      "violin",
      emit = .emit_violin,
      footprint = .footprint_violin,
      phrase = "violin plot",
      positions = .POS_DODGE,
      na = "remove",
      flags = c(
        "paint",
        "own_position",
        "nudge_map",
        "outline",
        "series",
        "trans",
        "density_shape"
      ),
      aes = .FILLED_AES
    ),
    .mark_entry(
      "ridgeline",
      emit = .emit_ridgeline,
      footprint = .footprint_ridgeline,
      na = "remove",
      flags = c(
        "paint",
        "own_position",
        "nudge_map",
        "outline",
        "series",
        "trans",
        "density_shape"
      ),
      phrase = "ridgeline plot"
    ),
    .mark_entry(
      "halfeye",
      emit = .emit_halfeye,
      footprint = .footprint_halfeye,
      positions = .POS_DODGE,
      na = "remove",
      flags = c(
        "paint",
        "own_position",
        "nudge_map",
        "density_shape"
      ),
      phrase = "half-eye plot"
    ),
    .mark_entry(
      "interval",
      emit = .emit_interval,
      positions = .POS_DODGE,
      na = "remove",
      flags = c("own_position", "nudge_map"),
      phrase = "interval plot"
    ),
    .mark_entry(
      "hull",
      emit = .emit_region,
      flags = "paint",
      phrase = "hull plot",
      phrases = c(mark_node_hull = "node hull plot"),
      aes = .FILLED_AES
    ),
    .mark_entry(
      "ellipse",
      emit = .emit_region,
      flags = "paint",
      phrase = "ellipse plot",
      aes = .FILLED_AES
    ),
    .mark_entry(
      "polygon",
      emit = .emit_polygon,
      flags = c("paint", "fill_outline", "series", "trans"),
      phrase = "polygon plot",
      aes = .FILLED_AES
    ),
    .mark_entry(
      "sf",
      emit = .emit_sf,
      resolve = .resolve_sf,
      phrase = "map",
      flags = c("paint", "size_drop", "trans")
    ),
    .mark_entry(
      "sf_label",
      emit = .emit_text,
      resolve = .resolve_sf_label,
      flags = "size_drop",
      phrase = "map labels"
    ),
    .mark_entry("scalebar", emit = .emit_scalebar, phrase = "scale bar"),
    .mark_entry("compass", emit = .emit_compass, phrase = "compass"),
    .mark_entry(
      "text",
      emit = .emit_text,
      vl = .vl_record("text", paint = c("black", "colour"), import = TRUE),
      phrase = "text-label plot",
      positions = .POS_STACK_DODGE_JITTER,
      na = "remove",
      flags = c("element", "size_drop", "widthless", "text_effects", "trans"),
      phrases = c(
        mark_series_label = "line labels",
        mark_outlier_label = "outlier labels"
      ),
      aes = c("color", "alpha", "size")
    ),
    .mark_entry(
      "label",
      emit = .emit_label,
      vl = .vl_record("text", paint = c("black", "colour")),
      key_glyph = "label",
      phrase = "text-label plot",
      positions = .POS_STACK_DODGE_JITTER,
      na = "remove",
      flags = c(
        "element",
        "size_drop",
        "widthless",
        "text_effects",
        "trans"
      ),
      aes = c(.STROKE_AES, "fill", "size")
    ),
    .mark_entry(
      "text_path",
      emit = .emit_text_path,
      flags = "size_drop",
      phrase = "text-path plot"
    ),
    .mark_entry(
      "errorbar",
      emit = .emit_errorbar,
      vl = .vl_record("errorbar", paint = c("black", "colour"), import = TRUE),
      key_glyph = "line",
      phrase = "error-bar plot",
      positions = .POS_DODGE,
      na = "remove",
      flags = "element",
      aes = .STROKE_AES
    ),
    .mark_entry(
      "linerange",
      emit = .emit_linerange,
      key_glyph = "line",
      phrase = "line-range plot",
      positions = .POS_DODGE,
      na = "remove",
      flags = c("element", "widthless"),
      aes = .STROKE_AES
    ),
    .mark_entry(
      "pointrange",
      emit = .emit_pointrange,
      phrase = "point-range plot",
      positions = .POS_DODGE,
      na = "remove",
      flags = c("element", "size_drop", "widthless"),
      phrases = c(mark_summary = "summary plot"),
      aes = c(.STROKE_AES, "fill", "shape", "size")
    ),
    .mark_entry(
      "crossbar",
      emit = .emit_crossbar,
      phrase = "crossbar plot",
      positions = .POS_DODGE,
      na = "remove",
      flags = c("element", "fill_outline"),
      aes = c(.STROKE_AES, "fill")
    ),
    .mark_entry(
      "signif",
      emit = .emit_signif,
      flags = "nudge_map",
      phrase = "significance brackets"
    ),
    .mark_entry(
      "hex",
      emit = .emit_hex,
      phrase = "hex-bin plot",
      na = "remove",
      flags = c("fill_outline", "trans"),
      aes = c(.STROKE_AES, "fill")
    ),
    .mark_entry(
      "datashade",
      emit = .emit_datashade,
      resolve = .resolve_datashade,
      phrase = "datashaded scatter plot"
    ),
    .mark_entry(
      "rug",
      emit = .emit_rug,
      vl = .vl_record(
        "tick",
        stroke_width = 0.5,
        paint = c("black", "colour"),
        import = TRUE
      ),
      phrase = "rug plot",
      na = "remove",
      aes = .STROKE_AES
    ),
    .mark_entry(
      "contour",
      emit = .emit_contour,
      phrase = "contour plot",
      flags = "trans",
      phrases = c(mark_density_2d = "2-D density contour plot"),
      aes = .STROKE_AES
    ),
    .mark_entry(
      "contour_filled",
      emit = .emit_contour_filled,
      flags = c("fill_outline", "trans"),
      phrase = "filled contour plot",
      phrases = c(mark_density_2d_filled = "filled 2-D density plot"),
      aes = c(.STROKE_AES, "fill")
    ),
    .mark_entry(
      "sankey",
      emit = .emit_sankey,
      resolve = .resolve_sankey,
      flags = "layout",
      phrase = "Sankey diagram"
    ),
    .mark_entry(
      "venn",
      emit = .emit_venn,
      constructor = "vvenn",
      resolve = .resolve_venn,
      flags = "layout",
      phrase = "Venn diagram"
    ),
    .mark_entry(
      "waffle",
      emit = .emit_waffle,
      constructor = "vwaffle",
      resolve = .resolve_waffle,
      phrase = "waffle chart"
    ),
    .mark_entry(
      "sparkline",
      emit = .emit_sparkline,
      constructor = "vsparkline",
      flags = "boundary",
      phrase = "sparkline"
    ),
    .mark_entry(
      "grob",
      emit = .emit_grob,
      constructor = "annotate",
      flags = "boundary",
      phrase = "annotation"
    ),
    .mark_entry(
      "hierarchy",
      emit = .emit_hierarchy,
      resolve = .resolve_hierarchy,
      flags = "layout",
      phrase = .hierarchy_phrase
    ),
    .mark_entry(
      "chord",
      emit = .emit_chord,
      resolve = .resolve_chord,
      flags = "layout",
      phrase = "chord diagram"
    )
  )
  stats::setNames(marks, vapply(marks, function(m) m$id, character(1)))
}

# The registry record of mark `id`, or NULL for an unknown mark.
.mark_spec <- function(id) {
  if (is.character(id) && length(id) == 1L && !is.na(id)) {
    .mark_registry()[[id]]
  }
}

# A registered function of a record (its `emit`, `resolve` or `footprint`),
# or NULL when the record has none.
.mark_fn <- function(spec, field) {
  spec[[field]]
}

# Does each of `marks` carry `flag`? Unknown marks carry none.
.mark_has <- function(marks, flag) {
  vapply(
    marks,
    function(m) flag %in% .mark_spec(m)$flags,
    logical(1),
    USE.NAMES = FALSE
  )
}

# The mark ids carrying `flag`, in registry order.
.marks_with <- function(flag) {
  names(Filter(function(e) flag %in% e$flags, .mark_registry()))
}

# The chart-type phrase of the alt text for `layer`: its constructor's, from
# the record of its mark, else "<mark> plot" so an unregistered mark never
# produces a broken sentence.
.layer_phrase <- function(layer) {
  ctor <- .layer_constructor(layer)
  ph <- .COMPOSITE_PHRASES[ctor]
  if (!is.na(ph)) {
    return(unname(ph))
  }
  spec <- .mark_spec(layer@mark)
  ph <- spec$phrases[ctor]
  if (length(ph) && !is.na(ph)) {
    return(unname(ph))
  }
  ph <- spec$phrase
  if (is.function(ph)) {
    ph <- ph(layer)
  }
  ph %||% paste0(layer@mark, " plot")
}

# The phrases of the constructors that add several layers, each of a
# different mark, all of which record the constructor: the alt text names the
# chart once (`plot_alt()` lists each phrase once).
.COMPOSITE_PHRASES <- c(mark_raincloud = "raincloud plot")

# A hierarchy's phrase names the layout it draws.
.hierarchy_phrase <- function(layer) {
  switch(
    layer@params$type %||% "sunburst",
    sunburst = "sunburst chart",
    icicle = "icicle chart",
    treemap = "treemap",
    circlepack = "circle-packing chart",
    "hierarchy chart"
  )
}

# The scaled aesthetics a layer of mark `mark` and stat `stat` draws: its
# mark record's `aes`, and those its stat's own ggplot2 geom draws besides
# (`.STAT_AES`: `geom_dotplot()` dashes its dots' outlines). NULL when the
# mark takes them all.
.drawn_aes <- function(mark, stat = NULL) {
  drawn <- .mark_spec(mark)$aes
  if (is.null(drawn)) {
    return(NULL)
  }
  extra <- if (is.character(stat) && length(stat) == 1L) .STAT_AES[[stat]]
  union(drawn, extra)
}

# The scaled aesthetics a stat's geom draws beyond those of the mark that
# draws the stat (a dot plot is a "point" layer, whose points take no line
# type).
.STAT_AES <- list(dotplot = "linetype")

# Resolved layer `L` without the values of the scaled aesthetics its mark
# does not draw (`.drawn_aes()`), so they train no scale and draw no legend.
# The layer itself keeps them, for grouping and its rows.
.drop_undrawn_values <- function(L) {
  drawn <- .drawn_aes(L$mark, L$stat)
  if (is.null(drawn)) {
    return(L)
  }
  undrawn <- setdiff(intersect(names(L$values), .SCALED_AES), drawn)
  if (length(undrawn)) {
    L$values[undrawn] <- NULL
    L$types[undrawn] <- NULL
  }
  L
}

# Field `field` of the Vega-Lite side of mark `mark`'s record, or NULL.
.mark_vl <- function(mark, field) {
  .mark_spec(mark)$vl[[field]]
}

# The mark that Vega-Lite mark type `type` reads back as, or NULL.
.mark_from_vl <- function(type) {
  if (!is.character(type) || length(type) != 1L || is.na(type)) {
    return(NULL)
  }
  for (e in .mark_registry()) {
    if (isTRUE(e$vl$import) && identical(e$vl$mark, type)) {
      return(e$id)
    }
  }
  NULL
}

# The missing-position policy of `mark` ("remove", "gap" or NULL).
.mark_na <- function(mark) {
  .mark_spec(mark)$na
}
