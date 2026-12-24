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
#   emit          the emitter's name, `fn(scene, L, scales)`
#   resolve       NULL, or the name of a per-mark resolve step,
#                 `fn(r, layer, data)`, where `r` holds the resolved `values`,
#                 `types` and `n`; it returns `r`, changed, and may add the
#                 mark's own resolved fields (`sf`, `sankey`, `ds`, ...)
#   footprint     NULL, or the name of the function giving the native extent
#                 the mark draws past its data along an axis,
#                 `fn(L, aes, sc)` (see `.widen_for_footprints()`)
#   key_glyph     the legend key it draws with: "point", "line", "label" or
#                 the "square" swatch
#   phrase        the chart-type phrase of the alt text, or NULL for
#                 "<mark> plot"
#   positions     the position adjustments it supports besides `identity`
#                 and `nudge`, which every mark takes
#   na            what it does with a row missing a continuous position:
#                 "remove" (one element per row, the row is left out with a
#                 warning), "gap" (a path breaks there under the identity
#                 stat) or NULL (it computes its own positions)
#   graph         the graph identity its elements carry for an interactive
#                 host: "nodes", "edges", "flow" or NULL
#   flags         what else holds for it, from `.MARK_FLAGS`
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
  # a mapped `linewidth` trains the `linewidth` scale rather than the edge
  # width scale
  "linewidth_scale",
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
  "trans"
)

.mark_entry <- function(
  id,
  constructor = paste0("mark_", id),
  emit = paste0(".emit_", id),
  resolve = NULL,
  footprint = NULL,
  key_glyph = "square",
  phrase = NULL,
  positions = character(),
  na = NULL,
  graph = NULL,
  flags = character()
) {
  stopifnot(all(flags %in% .MARK_FLAGS))
  list(
    id = id,
    constructor = constructor,
    emit = emit,
    resolve = resolve,
    footprint = footprint,
    key_glyph = key_glyph,
    phrase = phrase,
    positions = positions,
    na = na,
    graph = graph,
    flags = flags
  )
}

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

.MARK_REGISTRY <- local({
  marks <- list(
    .mark_entry(
      "point",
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
      )
    ),
    .mark_entry(
      "line",
      key_glyph = "line",
      phrase = "line chart",
      na = "gap",
      flags = c(
        "linewidth_rows",
        "linewidth_scale",
        "stroke_effects",
        "series",
        "trans"
      )
    ),
    .mark_entry(
      "step",
      key_glyph = "line",
      phrase = "step chart",
      na = "gap",
      flags = c(
        "linewidth_rows",
        "linewidth_scale",
        "stroke_effects",
        "series",
        "trans"
      )
    ),
    .mark_entry(
      "rule",
      key_glyph = "line",
      phrase = "reference-line plot",
      flags = c("reference_line", "stroke_effects")
    ),
    .mark_entry("abline", flags = "reference_line"),
    .mark_entry("fun", constructor = "mark_function", emit = ".emit_function"),
    .mark_entry(
      "smooth",
      key_glyph = "line",
      phrase = "smoothed-trend plot",
      na = "remove",
      flags = c("series", "trans")
    ),
    .mark_entry(
      "segment",
      key_glyph = "line",
      phrase = "segment plot",
      na = "remove",
      flags = c(
        "element",
        "linewidth_rows",
        "linewidth_scale",
        "stroke_effects"
      )
    ),
    .mark_entry(
      "edges",
      key_glyph = "line",
      phrase = "network graph",
      graph = "edges",
      flags = c("edge_table", "edge_alpha", "stroke_effects", "boundary")
    ),
    .mark_entry(
      "nodes",
      emit = ".emit_point",
      key_glyph = "point",
      phrase = "network graph",
      graph = "nodes",
      flags = c("size_drop", "stroke_effects", "boundary", "trans")
    ),
    .mark_entry(
      "edge_bundle",
      key_glyph = "line",
      flags = c("edge_table", "edge_alpha", "stroke_effects", "boundary")
    ),
    .mark_entry(
      "flow_map",
      graph = "flow",
      flags = c("edge_table", "stroke_effects", "boundary")
    ),
    .mark_entry(
      "node_pie",
      resolve = ".resolve_node_pie",
      graph = "nodes",
      flags = "boundary"
    ),
    .mark_entry(
      "node_text",
      emit = ".emit_text",
      phrase = "node labels",
      graph = "nodes",
      flags = c("size_drop", "text_effects", "boundary", "trans")
    ),
    .mark_entry(
      "edge_text",
      emit = ".emit_text",
      flags = c("size_drop", "edge_table", "text_effects", "boundary")
    ),
    .mark_entry(
      "bar",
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
      )
    ),
    .mark_entry(
      "area",
      phrase = "area chart",
      positions = c("stack", "fill"),
      na = "gap",
      flags = c("paint", "fill_outline", "series", "trans")
    ),
    .mark_entry(
      "ribbon",
      phrase = "ribbon chart",
      na = "gap",
      flags = c("paint", "fill_outline", "series", "trans")
    ),
    .mark_entry(
      "rect",
      phrase = "shaded rectangle",
      na = "remove",
      flags = c("paint", "element", "fill_outline", "trans")
    ),
    .mark_entry(
      "tile",
      phrase = "heatmap",
      na = "remove",
      flags = c("paint", "element", "fill_outline", "trans")
    ),
    .mark_entry("raster", phrase = "heatmap"),
    .mark_entry("image", phrase = "pictograph", flags = "trans"),
    .mark_entry(
      "boxplot",
      phrase = "box plot",
      positions = .POS_DODGE,
      na = "remove",
      flags = c("paint", "own_position", "nudge_map", "outline")
    ),
    .mark_entry(
      "violin",
      footprint = ".footprint_violin",
      phrase = "violin plot",
      positions = .POS_DODGE,
      na = "remove",
      flags = c(
        "paint",
        "own_position",
        "nudge_map",
        "outline",
        "series",
        "trans"
      )
    ),
    .mark_entry(
      "ridgeline",
      footprint = ".footprint_ridgeline",
      na = "remove",
      flags = c(
        "paint",
        "own_position",
        "nudge_map",
        "outline",
        "series",
        "trans"
      )
    ),
    .mark_entry(
      "halfeye",
      footprint = ".footprint_halfeye",
      positions = .POS_DODGE,
      na = "remove",
      flags = c("paint", "own_position", "nudge_map")
    ),
    .mark_entry(
      "interval",
      positions = .POS_DODGE,
      na = "remove",
      flags = c("own_position", "nudge_map")
    ),
    .mark_entry("hull", emit = ".emit_region", flags = "paint"),
    .mark_entry("ellipse", emit = ".emit_region", flags = "paint"),
    .mark_entry(
      "polygon",
      flags = c("paint", "fill_outline", "series", "trans")
    ),
    .mark_entry(
      "sf",
      resolve = ".resolve_sf",
      phrase = "map",
      flags = c("paint", "size_drop", "trans")
    ),
    .mark_entry(
      "sf_label",
      emit = ".emit_text",
      resolve = ".resolve_sf_label",
      flags = "size_drop"
    ),
    .mark_entry("scalebar"),
    .mark_entry("compass"),
    .mark_entry(
      "text",
      phrase = "text-label plot",
      positions = .POS_STACK_DODGE_JITTER,
      na = "remove",
      flags = c("element", "size_drop", "widthless", "text_effects", "trans")
    ),
    .mark_entry(
      "label",
      key_glyph = "label",
      phrase = "text-label plot",
      positions = .POS_STACK_DODGE_JITTER,
      na = "remove",
      flags = c(
        "element",
        "size_drop",
        "linewidth_scale",
        "widthless",
        "text_effects",
        "trans"
      )
    ),
    .mark_entry("text_path", flags = "size_drop"),
    .mark_entry(
      "errorbar",
      key_glyph = "line",
      phrase = "error-bar plot",
      positions = .POS_DODGE,
      na = "remove",
      flags = "element"
    ),
    .mark_entry(
      "linerange",
      key_glyph = "line",
      phrase = "line-range plot",
      positions = .POS_DODGE,
      na = "remove",
      flags = c("element", "widthless")
    ),
    .mark_entry(
      "pointrange",
      phrase = "point-range plot",
      positions = .POS_DODGE,
      na = "remove",
      flags = c("element", "size_drop", "widthless")
    ),
    .mark_entry(
      "crossbar",
      phrase = "crossbar plot",
      positions = .POS_DODGE,
      na = "remove",
      flags = c("element", "fill_outline")
    ),
    .mark_entry("signif", flags = "nudge_map"),
    .mark_entry(
      "hex",
      phrase = "hex-bin plot",
      na = "remove",
      flags = c("fill_outline", "trans")
    ),
    .mark_entry("datashade", resolve = ".resolve_datashade"),
    .mark_entry("rug", phrase = "rug plot", na = "remove"),
    .mark_entry("contour", phrase = "contour plot", flags = "trans"),
    .mark_entry("contour_filled", flags = c("fill_outline", "trans")),
    .mark_entry("sankey", resolve = ".resolve_sankey", flags = "layout"),
    .mark_entry(
      "venn",
      constructor = "vvenn",
      resolve = ".resolve_venn",
      flags = "layout"
    ),
    .mark_entry("waffle", constructor = "vwaffle", resolve = ".resolve_waffle"),
    .mark_entry("sparkline", constructor = "vsparkline", flags = "boundary"),
    .mark_entry("grob", constructor = "annotate", flags = "boundary"),
    .mark_entry(
      "hierarchy",
      resolve = ".resolve_hierarchy",
      flags = "layout"
    ),
    .mark_entry("chord", resolve = ".resolve_chord", flags = "layout")
  )
  stats::setNames(marks, vapply(marks, function(m) m$id, character(1)))
})

# The registry record of mark `id`, or NULL for an unknown mark.
.mark_spec <- function(id) {
  if (is.character(id) && length(id) == 1L && !is.na(id)) {
    .MARK_REGISTRY[[id]]
  }
}

# A registered function of a record (its `emit`, `resolve` or `footprint`),
# or NULL when the record names none.
.mark_fn <- function(spec, field) {
  nm <- spec[[field]]
  if (is.null(nm)) {
    return(NULL)
  }
  get(nm, mode = "function", envir = topenv(environment(.mark_entry)))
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
  names(Filter(function(e) flag %in% e$flags, .MARK_REGISTRY))
}

# The missing-position policy of `mark` ("remove", "gap" or NULL).
.mark_na <- function(mark) {
  .mark_spec(mark)$na
}
