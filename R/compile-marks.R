#' @include classes.R
NULL

# Mark dispatch (.emit_layer), the scene-drawing machinery, per-mark effects,
# and the top-level compile entry point. The per-mark emitters live in the
# sibling compile-marks-*.R files.

.emit_layer <- function(scene, L, scales) {
  # A constant paint `fill` (gradient/pattern) is only honoured by the filled
  # marks; anywhere else it would leak into a per-row `vl_gpar(fill = ...)`
  # undefined, so reject it with a clear message (cf. the polar-bar abort in
  # `.emit_bar`).
  if (!is.null(.paint_fill(L)) && !L$mark %in% .PAINT_MARKS) {
    cli::cli_abort(c(
      "A paint {.arg fill} (gradient or pattern) is not supported for the {.val {L$mark}} mark.",
      i = "It works on the filled marks: {.val {(.PAINT_MARKS)}}."
    ))
  }
  # The generic draw-time position step (dodge / jitter for marks that do not
  # lay them out themselves); a no-op for every other layer.
  pos <- .position_native(L, scales)
  L <- pos$L
  scales <- pos$scales
  switch(
    L$mark,
    point = .emit_point(scene, L, scales),
    sf = .emit_sf(scene, L, scales),
    scalebar = .emit_scalebar(scene, L, scales),
    compass = .emit_compass(scene, L, scales),
    line = .emit_line(scene, L, scales),
    rule = .emit_rule(scene, L, scales),
    abline = .emit_abline(scene, L, scales),
    fun = .emit_function(scene, L, scales),
    bar = .emit_bar(scene, L, scales),
    smooth = .emit_smooth(scene, L, scales),
    area = .emit_area(scene, L, scales),
    ribbon = .emit_ribbon(scene, L, scales),
    step = .emit_step(scene, L, scales),
    text = .emit_text(scene, L, scales),
    sf_label = .emit_text(scene, L, scales),
    text_path = .emit_text_path(scene, L, scales),
    label = .emit_label(scene, L, scales),
    tile = .emit_tile(scene, L, scales),
    rect = .emit_rect(scene, L, scales),
    raster = .emit_raster(scene, L, scales),
    image = .emit_image(scene, L, scales),
    boxplot = .emit_boxplot(scene, L, scales),
    signif = .emit_signif(scene, L, scales),
    errorbar = .emit_errorbar(scene, L, scales),
    linerange = .emit_linerange(scene, L, scales),
    pointrange = .emit_pointrange(scene, L, scales),
    crossbar = .emit_crossbar(scene, L, scales),
    segment = .emit_segment(scene, L, scales),
    edges = .emit_edges(scene, L, scales),
    edge_bundle = .emit_edge_bundle(scene, L, scales),
    flow_map = .emit_flow_map(scene, L, scales),
    nodes = .emit_point(scene, L, scales),
    node_pie = .emit_node_pie(scene, L, scales),
    node_text = .emit_text(scene, L, scales),
    edge_text = .emit_text(scene, L, scales),
    hex = .emit_hex(scene, L, scales),
    datashade = .emit_datashade(scene, L, scales),
    rug = .emit_rug(scene, L, scales),
    violin = .emit_violin(scene, L, scales),
    ridgeline = .emit_ridgeline(scene, L, scales),
    halfeye = .emit_halfeye(scene, L, scales),
    interval = .emit_interval(scene, L, scales),
    contour = .emit_contour(scene, L, scales),
    contour_filled = .emit_contour_filled(scene, L, scales),
    ellipse = .emit_region(scene, L, scales),
    hull = .emit_region(scene, L, scales),
    polygon = .emit_polygon(scene, L, scales),
    sankey = .emit_sankey(scene, L, scales),
    venn = .emit_venn(scene, L, scales),
    waffle = .emit_waffle(scene, L, scales),
    sparkline = .emit_sparkline(scene, L, scales),
    grob = .emit_grob(scene, L, scales),
    hierarchy = .emit_hierarchy(scene, L, scales),
    chord = .emit_chord(scene, L, scales),
    cli::cli_abort("Unknown mark {.val {L$mark}}.")
  )
}

# A rug: short marginal ticks at each datum's x (bottom/top) and/or y (left/
# right) position. Ticks are drawn at the panel edge in npc units, so `sides`
# selects the edges. Cartesian only (no flip/polar). `length` is the tick length
# as a fraction of the panel (npc).
.emit_rug <- function(scene, L, scales) {
  n <- L$n
  sides <- L$stat_params$sides %||% "bl"
  len <- L$stat_params$length %||% 0.03
  col <- rep_len(.aes_colour(L, scales, "black"), n)
  alpha <- rep_len(.aes_alpha(L, scales, NA_real_), n)
  lwd <- .aes_param(L, "linewidth", 0.5)
  lty <- .resolve_lty(L, scales, n)
  # One segments grob per side, each tick with its own colour, opacity and
  # line type, so a mapped colour/alpha/linetype is honoured per tick rather
  # than collapsed to the first row's style, and the ticks paint in row order.
  idx <- seq_len(n)
  gp <- .gp_stroke(col, alpha, 1L, lwd, lty)
  style <- list(
    col = .varying(col),
    alpha = .varying(alpha),
    lty = if (!is.null(lty)) .varying(lty)
  )
  # `pos` are native positions over all rows.
  tick <- function(scene, pos, y0, y1, vertical) {
    if (!n) {
      return(scene)
    }
    u <- vellum::vl_unit(pos[idx], "native")
    ends <- if (vertical) {
      list(u, vellum::vl_unit(y0, "npc"), u, vellum::vl_unit(y1, "npc"))
    } else {
      list(vellum::vl_unit(y0, "npc"), u, vellum::vl_unit(y1, "npc"), u)
    }
    grob <- do.call(vellum::vl_segments_grob, c(ends, list(gp = gp), style))
    .draw(scene, grob, rows = idx)
  }
  if (!is.null(L$values$x) && (grepl("b", sides) || grepl("t", sides))) {
    nx <- rep_len(scales$x$map(L$values$x), n)
    if (grepl("b", sides)) {
      scene <- tick(scene, nx, 0, len, TRUE)
    }
    if (grepl("t", sides)) scene <- tick(scene, nx, 1, 1 - len, TRUE)
  }
  if (!is.null(L$values$y) && (grepl("l", sides) || grepl("r", sides))) {
    ny <- rep_len(scales$y$map(L$values$y), n)
    if (grepl("l", sides)) {
      scene <- tick(scene, ny, 0, len, FALSE)
    }
    if (grepl("r", sides)) scene <- tick(scene, ny, 1, 1 - len, FALSE)
  }
  scene
}

# The position channels ("x" / "y") any interval selection on this plot brushes,
# or NULL when it declares none. Their per-element data values are emitted so a
# host can test interval membership by data value (see `.interval_values`).
.interval_encodings <- function(selections) {
  enc <- unlist(lapply(selections, function(s) {
    if (!identical(s@kind, "interval")) {
      return(NULL)
    }
    s@encodings %||% .on_encodings(s@on)
  }))
  if (length(enc)) intersect(c("x", "y"), enc) else NULL
}

# Per-row data values of a layer on the brushed position channels, for interval
# membership. A named list of vectors aligned to the layer's rows: `x` / `y`
# hold the value -- numeric for a continuous / date / datetime / binned scale (a
# date as its epoch number, the same units the host inverts a pixel to), the
# category label for a discrete scale (the host matches it against the brushed
# levels). A mark that spans a numeric range on the channel (`xmin`/`xmax` of a
# rect, `x`/`xend` of a segment) also gets `xh` / `yh`, the upper end, so the
# host tests overlap. A channel the layer does not map is omitted. NULL when
# there is nothing to carry.
.interval_values <- function(L, scales, aes) {
  val <- function(nm) {
    v <- L$values[[nm]]
    if (is.null(v) || !length(v)) {
      return(NULL)
    }
    v <- rep_len(v, L$n)
    if (is.numeric(v) || inherits(v, c("Date", "POSIXt"))) as.numeric(v)
  }
  out <- list()
  for (a in aes) {
    v <- L$values[[a]]
    if (isTRUE(scales[[a]]$discrete)) {
      if (!is.null(v) && length(v)) {
        out[[a]] <- as.character(rep_len(v, L$n))
      }
      next
    }
    lo <- val(a)
    hi <- NULL
    if (is.null(lo)) {
      lo <- val(paste0(a, "min"))
      hi <- val(paste0(a, "max"))
    } else {
      hi <- val(paste0(a, "end"))
    }
    if (is.null(lo)) {
      next
    }
    if (!is.null(hi)) {
      # order each row's pair so `a` <= `ah` (a segment may run backwards)
      out[[a]] <- pmin(lo, hi)
      out[[paste0(a, "h")]] <- pmax(lo, hi)
    } else {
      out[[a]] <- lo
    }
  }
  if (length(out)) out else NULL
}

# Stamp every emitted grob with its stable, globally-unique node id (surfaced as
# `data-vellum-id` in SVG) and record its provenance (DESIGN §4, see
# `R/provenance.R`). `rows` is the row-key refinement: pass the original
# input-data row indices this grob draws when the emitter groups rows by style;
# it defaults to the whole layer (the layer context's `rows`) otherwise.
# Purely additive metadata -- raster/PDF output is unchanged. `elem` overrides a keyed
# element's identity where it is not one of `rows`' own: `key` replaces its key,
# `tooltip` sets its tooltip, and `source` / `target` / `join` replace those
# meta fields (NA leaves the field out). A flow-map branch uses it. `keyed =
# FALSE` records `rows` for provenance only, leaving the grob unkeyed: a mark
# that was never addressable (a fitted smooth) names its rows without
# becoming hoverable or selectable.
.draw <- function(scene, grob, rows = NULL, elem = NULL, keyed = TRUE) {
  ctx <- .ctx_plot()
  lc <- ctx$layer
  # Accessibility (#145): a chart is ONE figure with one text alternative -- the
  # plot-level `plot_alt()` description handed to the scene title/desc. The
  # individual marks are the visual content of that figure, not sub-figures, so
  # they are decorative for tagging. Without a role, the tagged-PDF backend makes
  # every mark its own `Figure` and fills its `/Alt` from the mark's provenance
  # `id` (a `mark_text(repel=)` label from its `vl_place` handle name), so a
  # screen reader announces internal identifiers ("layer-1-line-g1",
  # "repel:panel-1-1:2:0"). `role = "presentation"` marks them as artifacts (the
  # mechanism that already silences gridlines) -- vellum then keeps the single
  # whole-page Figure carrying `plot_alt()`. `id`/`keys` are untouched, so
  # provenance and interactivity are unchanged; an emitter that set its own role
  # (e.g. "grid") keeps it.
  if (is.null(grob@role)) {
    grob@role <- "presentation"
  }
  # Per-element interactivity. Attach the data
  # key + tooltip/hover metadata only when the emitter refined `rows` to *this*
  # grob's own elements (so `data_id[rows]` aligns 1:1 with what is drawn) and
  # this is a real mark, not an effect halo. Gated on a declared `data_id` in the
  # layer context, so a non-interactive plot sets nothing. `keys`/`meta` flow into
  # vellum's SVG `data-key` and `vl_scene_model()`; a static PNG/SVG render ignores
  # them.
  if (
    !is.null(rows) &&
      keyed &&
      identical(lc$kind, "mark") &&
      !is.null(lc$data_id)
  ) {
    grob@keys <- lc$data_id[rows]
    if (!is.null(lc$anim_series) && length(rows) && .is_single_shape(grob)) {
      # one series in an animation keyframe: its group, not its first row
      grob@keys <- lc$anim_series[rows[[1L]]]
    }
    m <- .elem_meta(rows)
    if (!is.null(m) && length(rows) > 1L && .is_single_shape(grob)) {
      m <- .interval_series_span(m[1L, , drop = FALSE], rows)
    }
    if (!is.null(elem)) {
      grob@keys <- elem$key %||% grob@keys
      for (f in intersect(
        names(elem),
        c("tooltip", "source", "target", "join")
      )) {
        if (!is.null(m) && (f == "tooltip" || f %in% names(m))) {
          m[[f]] <- elem[[f]]
        }
      }
    }
    rk <- .single_shape_row_keys(grob, rows, elem)
    if (!is.null(rk)) {
      if (is.null(m)) {
        m <- structure(
          list(),
          names = character(),
          class = "data.frame",
          row.names = .set_row_names(1L)
        )
      }
      # The series gets a key of its own, apart from every row key, so a
      # layer keyed by the same `data_id` (points on the line) never shares
      # its first row's key: "<first row key>\u241fs<layer>" (U+241F, the
      # symbol for the unit separator: valid in XML, unlike a control
      # character, so a static SVG stays well-formed). Its rows are
      # `row_keys`, and in a composition or facet their cross-view
      # identities `row_joins`.
      grob@keys <- paste0(
        rk$keys[[1L]],
        .SERIES_KEY_SEP,
        lc$layer %||% 0L
      )
      m$row_keys <- list(rk$keys)
      if (!is.null(rk$joins)) {
        m$row_joins <- list(rk$joins)
      }
    }
    if (!is.null(m)) {
      grob@meta <- m
    }
  } else if (
    !is.null(rows) &&
      keyed &&
      identical(lc$kind, "effect") &&
      isTRUE(.ctx_compile(ctx)$anim$identity) &&
      !is.null(lc$data_id)
  ) {
    # An effect underlay (glow, outline, shadow, motion trail) in an animation
    # keyframe is keyed with its mark plus the copy's place in the layer's
    # underlays, so it fades in and out with its mark instead of
    # switching at the midpoint. No metadata: a halo is not a data element.
    keys <- lc$data_id[rows]
    if (!is.null(lc$anim_series) && length(rows) && .is_single_shape(grob)) {
      keys <- lc$anim_series[rows[[1L]]]
    }
    grob@keys <- paste0(keys, "~fx", lc$fx_seq %||% 0L)
  }
  id <- .provenance_record(rows = rows, grob = grob)
  if (!is.null(id)) {
    grob@id <- id
    # provenance_join()'s compile: vl_scene_model() lists the elements of an
    # unkeyed label or single shape only when it has keys, so an unkeyed mark
    # takes stand-in keys here, after its record is made, and
    # provenance_join() reports them as NA.
    if (
      !length(grob@keys) && isTRUE(.ctx_compile(ctx)$provenance$element_keys)
    ) {
      grob@keys <- paste0(
        .ELEMENT_KEY_STANDIN,
        id,
        ":",
        seq_len(.grob_element_n(grob))
      )
    }
  }
  vellum::vl_draw(scene, grob)
}

# The prefix of the stand-in keys provenance_join()'s compile gives unkeyed
# marks (U+241F, as `.SERIES_KEY_SEP`: no data key starts with it).
.ELEMENT_KEY_STANDIN <- "\u241fel:"

# Default element keys for an interactive layer that declares no `data_id`.
# Keys must be unique across the whole scene: a host addresses
# elements by key, so a repeated key makes a hover/brush/selection in one place
# light up every element sharing it. So every default key names its panel, its
# layer and its row -- "p<r>-<c>:l<layer>:<row>", e.g. "p1-1:l2:7" for row 7 of
# layer 2 in the top-left (or only) panel -- whatever produced it: plain
# keyed layers, tooltip-only layers (`meta$default_id`), stat output and
# line/polygon series (which take their first row's key). <row> is the
# source-table row the element draws when the layer maps one-to-one onto its
# input rows (provenance's `.layer_source()`), and its position in the layer
# otherwise. Two layers never share a default key; layers meant to link share
# an explicit `data_id`. Composition cells add their cell id (`cell-<k>`) in
# front in `.compile_marks()`, insets their scope (`cell-<k>:inset-<j>`).
#
# Besides `key`, returns `join` -- the cross-view identity a host matches
# filters on: the source row in a facet panel (so the same datum drawn in two
# panels still links), NULL otherwise -- and `cross`, the identity a
# composition cell falls back to when there is no `join` (the row, or
# "<panel>:<row>" in a facet panel whose rows are not source rows).
.default_keys <- function(L, panel, layer) {
  rows <- seq_len(L$n)
  src <- L$source
  per_row <- !is.null(src) &&
    isTRUE(src$per_row) &&
    is.null(src$members) &&
    length(src$rows) == L$n &&
    !anyDuplicated(src$rows)
  if (per_row) {
    rows <- src$rows
  }
  rc <- if (!is.na(panel) && startsWith(panel, "panel-")) {
    sub("^panel-", "", panel)
  } else {
    "1-1" # an aligned composition cell draws one panel
  }
  key <- paste0("p", rc, ":l", layer, ":", rows)
  if (
    !isTRUE(.ctx_plot()$layout$faceted) ||
      is.na(panel) ||
      !startsWith(panel, "panel-")
  ) {
    return(list(key = key, join = NULL, cross = as.character(rows)))
  }
  list(
    key = key,
    join = if (per_row) as.character(rows),
    cross = if (per_row) as.character(rows) else paste0(panel, ":", rows)
  )
}

# The enclosing panel's figure-wide id, for provenance and repel label names.
# A composition cell laid out on its own names its panels "panel-r-c" like a
# lone plot, so those get the cell id in front ("cell-2-panel-1-1", the panel's
# viewport name), and so do an inset's, with its scope ("cell-2-inset-1-
# panel-1-1"); an aligned cell's "cell-<k>" and a lone plot's
# "panel-r-c" (or NA) pass through.
.mark_panel_id <- function() {
  ctx <- .ctx_plot()
  pn <- ctx$layer$panel
  scope <- ctx$scope %||% .scope_root()
  if (
    is.null(pn) || is.na(pn) || !length(scope$path) || !startsWith(pn, "panel-")
  ) {
    return(pn)
  }
  .scope_name(scope, pn)
}

# A grob vellum treats as ONE element however many rows it draws (a line,
# path, or polygon series): `vl_scene_model()` keeps only its first meta record.
.is_single_shape <- function(grob) {
  inherits(
    grob,
    c("vellum::grob_lines", "vellum::grob_path", "vellum::grob_polygon")
  )
}

# The keys of every row a single-shape element draws, for its
# `row_keys` meta field, and their cross-view `join`s (`row_joins`) where the
# layer has them. vellum keys a line, path or polygon by one key, so a host
# matching rows (a crosstalk filter or selection, a cross-view filter_by())
# would otherwise see only its first row. Rows not drawn (a missing position)
# are left out. NULL -- the element keeps its first row's key -- when it draws
# one distinct key, in an animation keyframe (keyed by series), when the
# emitter overrides its key (`elem$key`), or when the keys don't compress into
# at most `.ROW_KEYS_MAX_RUNS` runs (ids with no integer pattern), to keep the
# payload small.
.single_shape_row_keys <- function(grob, rows, elem = NULL) {
  if (
    length(rows) < 2L ||
      !.is_single_shape(grob) ||
      !is.null(.ctx_plot()$layer$anim_series) ||
      !is.null(elem$key)
  ) {
    return(NULL)
  }
  lc <- .ctx_plot()$layer
  rows <- .grob_drawn_rows(grob, rows)
  k <- as.character(lc$data_id[rows])
  keep <- !is.na(k) & !duplicated(k)
  k <- k[keep]
  if (length(k) < 2L || .key_runs(k) > .ROW_KEYS_MAX_RUNS) {
    return(NULL)
  }
  j <- lc$join
  joins <- if (!is.null(j)) {
    jj <- as.character(j[rows][keep])
    jj <- unique(jj[!is.na(jj)])
    if (length(jj) && .key_runs(jj) <= .ROW_KEYS_MAX_RUNS) jj
  }
  list(keys = k, joins = joins)
}

# Joins a multi-row mark's first row key to "s<layer>" in its own key.
.SERIES_KEY_SEP <- "\u241fs"

# Graph keys use printable separators, never a control character: U+0001 is
# not allowed in XML, so a static SVG of an interactive graph carrying one in
# its `data-vellum-id` did not parse. An edge's key joins its source,
# target and row with U+241E (the record separator symbol), and a flow-map
# branch carrying one edge appends "\u241eflow" to that edge's key. Not
# U+241F: the widget shows (and reports to Shiny's hover / click inputs) a
# key only up to its first U+241F, the series-key separator, so an
# edge, or a branch, would be reported as part of its key.
.EDGE_KEY_SEP <- "\u241e"
.FLOW_KEY_SUFFIX <- "\u241eflow"

# The most runs a multi-row mark's row keys may take (see
# `.key_runs()`); above it the mark keeps its first row's key and ships no
# `row_keys`.
.ROW_KEYS_MAX_RUNS <- 1000L

# The rows of `rows` a line, path or polygon grob draws: those whose x and y
# are finite, when the grob's coordinates align with `rows` (one vertex per
# row); all of them otherwise.
.grob_drawn_rows <- function(grob, rows) {
  val <- function(u) {
    v <- tryCatch(unclass(u)$value, error = function(e) NULL)
    if (is.numeric(v) && length(v) == length(rows)) v
  }
  x <- val(grob@x)
  y <- val(grob@y)
  if (is.null(x) || is.null(y)) {
    return(rows)
  }
  rows[is.finite(x) & is.finite(y)]
}

# How many runs keys `k` (distinct) pack into, as vellumwidget ships them: a
# run is keys sharing a text prefix whose integer suffixes (no leading zero,
# at most 9 digits) count up by one once sorted; any other key is a run of
# its own.
.key_runs <- function(k) {
  m <- regexpr("(0|[1-9][0-9]{0,8})$", k)
  hit <- m > 0L
  if (!any(hit)) {
    return(length(k))
  }
  pre <- substring(k[hit], 1L, m[hit] - 1L)
  num <- as.numeric(substring(k[hit], m[hit]))
  o <- order(pre, num)
  pre <- pre[o]
  num <- num[o]
  n <- length(num)
  brk <- if (n > 1L) {
    sum(pre[-1L] != pre[-n] | num[-1L] != num[-n] + 1)
  } else {
    0L
  }
  sum(!hit) + 1L + brk
}

# For a single-shape element drawn from several rows, widen its numeric interval
# values to the span of all those rows (`ix` = min, `ixh` = max; likewise y), so
# a host counts the series a member when any part of it lies in the brushed
# range rather than only its first vertex. A discrete value stays the first row's.
# `rec` is the element's one-row meta data frame.
.interval_series_span <- function(rec, rows) {
  iv <- .ctx_plot()$layer$interval_values
  for (a in intersect(c("x", "y"), names(iv))) {
    v <- iv[[a]]
    if (!is.numeric(v)) {
      next
    }
    r <- suppressWarnings(range(
      v[rows],
      iv[[paste0(a, "h")]][rows],
      na.rm = TRUE
    ))
    if (all(is.finite(r))) {
      rec[[paste0("i", a)]] <- r[[1L]]
      rec[[paste0("i", a, "h")]] <- r[[2L]]
    }
  }
  rec
}

# A per-row `if_false` of a colour aesthetic (`color = condition(sel, g, col)`)
# as the colours a host paints non-members with: taken through the
# layer's trained scale for that aesthetic when the values lie in its domain (a
# discrete scale's levels, or numbers on a continuous / binned one) -- the same
# mapping `if_true` gets -- and otherwise read as colours, `NA` where a value is
# neither (the host falls back to the theme dim there). Constant `if_false`
# values and other aesthetics pass through unchanged.
.cond_rowvals_resolve <- function(conditions, scales) {
  for (nm in intersect(names(conditions), c("color", "fill"))) {
    f <- conditions[[nm]]$if_false
    if (is.null(f) || length(f) <= 1L) {
      next
    }
    conditions[[nm]]$if_false <- .cond_colours(f, scales[[nm]])
  }
  conditions
}

.cond_colours <- function(v, sc) {
  set <- !is.na(v)
  chr <- is.character(v) || is.factor(v)
  colours <- function() {
    v <- as.character(v)
    lv <- unique(v[set])
    ok <- lv[vapply(lv, .is_colour1, logical(1))]
    ifelse(set & v %in% ok, v, NA_character_)
  }
  if (is.null(sc) || isTRUE(sc$identity)) {
    return(if (chr) colours() else rep(NA_character_, length(v)))
  }
  if (identical(sc$type, "discrete")) {
    # A value that is one of the scale's levels maps; any other is read as a
    # colour (NA when it is not one).
    lev <- set & as.character(v) %in% as.character(sc$levels)
    out <- if (chr) colours() else rep(NA_character_, length(v))
    if (any(lev)) {
      out[lev] <- as.character(sc$map(v[lev]))
    }
    return(out)
  }
  if (is.numeric(v)) {
    out <- as.character(sc$map(v))
    out[!set] <- NA_character_
    out
  } else if (chr) {
    colours()
  } else {
    rep(NA_character_, length(v))
  }
}

# Build the per-element `meta` list (one record per drawn element) from the layer
# context's resolved tooltip / hover-group, indexed by this grob's `rows`. Returns
# NULL when neither is declared (so grobs carry no `meta`).
.elem_meta <- function(rows) {
  ctx <- .ctx_plot()
  lc <- ctx$layer
  tt <- lc$tooltip
  hg <- lc$hover_group
  hc <- lc$hover_color
  sc <- lc$selected_color
  lg <- lc$legend
  fv <- lc$filter_value
  cond <- lc$conditions
  # Graph edge endpoints: the two node keys (`name`s) this edge joins, so a host
  # can relate edges to nodes for neighbour highlighting. NULL for non-edge marks.
  esrc <- lc$edge_source
  etgt <- lc$edge_target
  # Data values on the brushed channels (interval selections), per row.
  iv <- lc$interval_values
  # The "<sel>:<aes>" tags this layer's elements participate in (same for every
  # row of the layer, since a condition applies to the whole layer), with the
  # layer index appended when another layer shares the tag
  # (`.condition_tags()`). A per-row `if_false` column is carried per element
  # as `cond_value`;
  # a constant one lives in the plot-level block.
  cond_tags <- if (length(cond)) {
    own <- paste0(
      vapply(cond, function(cnd) cnd$selection, character(1)),
      ":",
      names(cond)
    )
    li <- lc$layer
    pt <- ctx$interaction$cond_tags
    lt <- if (is.numeric(li) && li >= 1L && li <= length(pt)) pt[[li]] else NULL
    fixed <- if (is.null(lt)) NULL else unname(lt[names(cond)])
    if (length(fixed) == length(own) && !anyNA(fixed)) fixed else own
  } else {
    NULL
  }
  cond_rowvals <- if (length(cond)) {
    cv <- lapply(cond, function(cnd) {
      f <- cnd$if_false
      if (!is.null(f) && length(f) > 1L) f else NULL # per-row only
    })
    if (any(lengths(cv) > 0L)) stats::setNames(cv, cond_tags) else NULL
  } else {
    NULL
  }
  # `filt` tags: the selection names whose filter_by() targets this view (plot /
  # composition cell), the same for every element. A host hides a tagged element
  # when it is not in that selection's members — scoped to this view, so a
  # cross-view filter never touches the source cell.
  filt_tags <- ctx$interaction$filters
  # `join`: the cross-view identity (the original data id before per-cell key
  # prefixing), so a host can match a selection in one cell to rows in another.
  # Present only in a composition; NULL in a single plot.
  join <- lc$join
  if (
    is.null(tt) &&
      is.null(hg) &&
      is.null(hc) &&
      is.null(sc) &&
      is.null(lg) &&
      is.null(fv) &&
      is.null(cond_tags) &&
      is.null(filt_tags) &&
      is.null(join) &&
      is.null(esrc) &&
      is.null(etgt) &&
      is.null(iv)
  ) {
    return(NULL)
  }
  ctx <- list(
    tt = tt,
    hg = hg,
    hc = hc,
    sc = sc,
    esrc = esrc,
    etgt = etgt,
    lg = lg,
    fv = fv,
    cond_tags = cond_tags,
    cond_rowvals = cond_rowvals,
    filt_tags = filt_tags,
    join = join,
    iv = iv
  )
  .elem_meta_df(rows, ctx)
}

# `.elem_meta()`'s columns: a data frame with one row per element and
# one column per field, which vellum reads as one record per row (a NULL entry
# of a list-column leaves its field out of that record). Built a field at a
# time, so a big scatter never makes a record per point: vellum hands the
# columns on to a host as they are (`vl_scene_model(meta = "columns")`). Field
# order: tooltip, hover_group, hover_color, selected_color, source, target,
# legend, filter_value, cond, cond_value, filt, join, then the interval values.
.elem_meta_df <- function(rows, ctx) {
  n <- length(rows)
  chr <- function(v) {
    if (is.atomic(v)) {
      as.character(unname(v[rows]))
    } else {
      lapply(unname(v[rows]), as.character)
    }
  }
  raw <- function(v) {
    if (is.atomic(v) && !is.object(v)) {
      unname(v[rows])
    } else if (is.list(v) && !is.object(v)) {
      unname(v[rows])
    } else {
      lapply(rows, function(i) v[[i]])
    }
  }
  cols <- list()
  if (!is.null(ctx$tt)) {
    cols$tooltip <- chr(ctx$tt)
  }
  if (!is.null(ctx$hg)) {
    cols$hover_group <- chr(ctx$hg)
  }
  if (!is.null(ctx$hc)) {
    cols$hover_color <- chr(ctx$hc)
  }
  if (!is.null(ctx$sc)) {
    cols$selected_color <- chr(ctx$sc)
  }
  if (!is.null(ctx$esrc)) {
    cols$source <- chr(ctx$esrc)
  }
  if (!is.null(ctx$etgt)) {
    cols$target <- chr(ctx$etgt)
  }
  # `legend`: the discrete series this element belongs to ("<aes>:<value>"), so a
  # legend swatch (tagged with `legend_for`) can highlight the whole series.
  if (!is.null(ctx$lg)) {
    cols$legend <- raw(ctx$lg)
  }
  # `filter_value`: this element's value on the continuous colour scale, for the
  # interactive colorbar filter.
  if (!is.null(ctx$fv)) {
    cols$filter_value <- raw(ctx$fv)
  }
  # `cond`: the conditional-encoding tags this element participates in, and a
  # per-row `if_false` value per tag as `cond_value`.
  if (!is.null(ctx$cond_tags)) {
    cols$cond <- rep(list(ctx$cond_tags), n)
    if (!is.null(ctx$cond_rowvals)) {
      cv <- lapply(ctx$cond_rowvals, function(v) raw(v))
      cols$cond_value <- .mapply(
        function(...) list(...),
        lapply(cv, function(v) if (is.list(v)) v else as.list(v)),
        NULL
      )
    }
  }
  # `filt`: the filter selections this view is filtered by.
  if (!is.null(ctx$filt_tags)) {
    cols$filt <- rep(list(ctx$filt_tags), n)
  }
  # `join`: cross-view identity (per-cell key prefixing keeps it separate).
  if (!is.null(ctx$join)) {
    cols$join <- chr(ctx$join)
  }
  # `ix` / `iy`: the element's data value on a brushed position channel
  # (numeric), or `ixd` / `iyd` for a discrete channel (the category label).
  # (`ixh` / `iyh` is the upper end when the element spans a range.)
  for (a in names(ctx$iv)) {
    v <- raw(ctx$iv[[a]])
    f <- if (is.character(v)) paste0("i", a, "d") else paste0("i", a)
    cols[[f]] <- v
  }
  structure(
    cols,
    names = names(cols) %||% character(),
    class = "data.frame",
    row.names = .set_row_names(n)
  )
}

# Per-row legend membership: for each discrete colour/fill/shape scale the layer
# maps, the element's series key(s) "<aes>:<value>". Returns a character vector
# (one key per row) for a single aesthetic, a list (one character vector per
# row) for several, or NULL when the layer maps no discrete legend
# aesthetic. Matches the `legend_for` a discrete legend swatch carries. A fill
# key reads "fill:<value>" unless the fill legend merges with a colour legend,
# when it reads "color:<value>" (`.fill_series_aes()`). A binned colour/fill scale keys each
# row by its class's label, "<aes>:<interval>", binned by the scale's own
# `class_label()` (the classes `map` paints), so it matches the binned legend's
# swatch keys under `reverse` and `show.limits` alike. A value with
# no class (missing, or censored by `oob`) keys "<aes>:NA" when the legend
# draws an NA key (the data has missing values and the guide is a class
# legend, not `guide_bins()`, the stepped colour bar or `guide_legend()`'s
# keys at the breaks, which draw none), and is left out of the series
# otherwise.
.legend_membership <- function(L, scales) {
  n <- L$n
  cols <- list()
  for (ch in c("color", "fill")) {
    sc <- scales[[ch]]
    v <- L$values[[ch]]
    if (is.null(sc) || is.null(v)) {
      next
    }
    binned <- identical(sc$type, "binned") && is.function(sc$class_label)
    vals <- if (identical(sc$type, "discrete")) {
      as.character(rep_len(v, n))
    } else if (binned) {
      as.character(sc$class_label(rep_len(v, n)))
    }
    if (!is.null(vals)) {
      ns <- if (ch == "fill") sc$series_aes %||% "color" else "color"
      key <- paste0(ns, ":", vals)
      na_key <- isTRUE(sc$na) &&
        !isTRUE(sc$bins) &&
        !isTRUE(sc$stepped) &&
        is.null(sc$keyed)
      if (binned && !na_key) {
        key[is.na(vals)] <- NA_character_
      }
      # a layer mapping both to one variable keys each element once
      if (!identical(cols[["color"]], key)) {
        cols[[ch]] <- key
      }
    }
  }
  if (!is.null(scales$shape) && !is.null(L$values$shape)) {
    cols[["shape"]] <- paste0(
      "shape:",
      as.character(rep_len(L$values$shape, n))
    )
  }
  if (!length(cols)) {
    return(NULL)
  }
  # One series key per aesthetic per element, without a closure per element. A
  # single aesthetic stays a character vector (one key per element), which the
  # columnar element meta carries as is.
  cols <- unname(cols)
  if (length(cols) == 1L) {
    return(cols[[1L]])
  }
  # (a binned key left out above drops from the row's keys)
  .mapply(
    function(...) {
      k <- c(...)
      k[!is.na(k)]
    },
    cols,
    NULL
  )
}

# The [xscale, yscale] a blend/effect wrapper viewport carries so native
# coordinates still resolve inside it (a polar panel uses the fixed [-1, 1]
# square, or the box around a partial arc).
.panel_scale_range <- function(scales) {
  if (is.null(scales$polar)) {
    list(x = scales$x$domain, y = scales$y$domain)
  } else {
    scales$polar$bbox %||% .POLAR_FULL_BOX
  }
}

# grid `lwd` per millimetre of stroke width (1 lwd = 1/96 inch, as in grid).
.MM_TO_LWD <- 96 / 25.4

# The glow halo's base width: a stroke's linewidth (lwd) or a point's diameter
# (mm), read from the same param + default the emitter would use.
.glow_base <- function(L) {
  if (L$mark %in% c("point", "nodes")) {
    L$params$size %||% 1
  } else {
    L$params$linewidth %||%
      switch(
        L$mark,
        line = 1.5,
        step = 1.5,
        edges = 0.5,
        edge_bundle = 0.5,
        1
      )
  }
}

# Paint an effect copy in one `colour` (NULL keeps the mark's own colours).
# Dropping the mapped colour/fill would also drop the grouping it implied, and a
# multi-series line would come out as one path joining every series, so
# the copy keeps the layer's group key as an explicit `group`.
.fx_recolour <- function(L, colour) {
  if (is.null(colour)) {
    return(L)
  }
  if (is.null(L$values$group) && is.null(L$params$group)) {
    g <- .group_key(L)
    if (!is.null(g) && length(unique(g)) > 1L) {
      L$values$group <- g
    }
  }
  L$values$color <- NULL
  L$values$fill <- NULL
  L$params$color <- colour
  L$params$fill <- colour
  L
}

# Generalized underlay copy-emitter for glow / outline / shadow: draw one copy
# of the mark per entry of `deltas` (width in mm added to the base stroke width /
# point diameter), at `alpha` and `colour`, composited under `blend`, offset by
# (`xoff`, `yoff`) in **millimetres** (device-exact, via vellum's compound
# `npc + mm` unit). Reuses the mark's own emitter so coords / flip / polar all
# stay correct. Widest first, so opacity accumulates toward centre.
.emit_copies <- function(
  scene,
  L,
  scales,
  deltas,
  alpha,
  colour,
  blend,
  xoff = 0,
  yoff = 0
) {
  is_point <- L$mark %in% c("point", "nodes")
  base <- .glow_base(L)
  rng <- .panel_scale_range(scales)
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      x = vellum::vl_unit(0.5, "npc") + vellum::vl_unit(xoff, "mm"),
      y = vellum::vl_unit(0.5, "npc") + vellum::vl_unit(yoff, "mm"),
      xscale = rng$x,
      yscale = rng$y,
      blend = if (identical(blend, "normal")) NULL else blend
    )
  )
  for (d in deltas) {
    L2 <- L
    L2$effects <- list() # copies are plain (their halo followed the same path)
    L2$params$alpha <- alpha
    L2 <- .fx_recolour(L2, colour)
    if (is_point) {
      L2$values$size <- NULL
      L2$params$size <- base + d
    } else {
      L2$params$linewidth <- base + d * .MM_TO_LWD
      # A mapped `linewidth` ignores `params$linewidth`, so the halo would come
      # out the width of the mark it is meant to sit behind. Carry the widening
      # separately for `.mapped_linewidth()` to add to each mapped width.
      L2$params$.lwd_add <- d * .MM_TO_LWD
    }
    .ctx_next_effect_copy(.ctx_plot())
    scene <- .emit_layer(scene, L2, scales)
  }
  vellum::vl_pop(scene)
}

# One soft copy of the layer inside a blurred group -- a real blur rather than a
# stack of N widened low-opacity copies. `blur` is the Gaussian
# radius (mm); the engine blurs the whole group once (cheaper, smoother, and it
# works on text, unlike stroking N glyph copies). `widen` optionally fattens the
# stroke/point first so the halo has body before the blur spreads it.
.emit_soft <- function(
  scene,
  L,
  scales,
  blur,
  alpha,
  colour,
  blend = "normal",
  xoff = 0,
  yoff = 0,
  widen = 0
) {
  is_point <- L$mark %in% c("point", "nodes")
  base <- .glow_base(L)
  rng <- .panel_scale_range(scales)
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      x = vellum::vl_unit(0.5, "npc") + vellum::vl_unit(xoff, "mm"),
      y = vellum::vl_unit(0.5, "npc") + vellum::vl_unit(yoff, "mm"),
      xscale = rng$x,
      yscale = rng$y,
      blur = blur,
      blend = if (identical(blend, "normal")) NULL else blend
    )
  )
  L2 <- L
  L2$effects <- list()
  L2$params$alpha <- alpha
  L2 <- .fx_recolour(L2, colour)
  # Widening fattens a stroke/point before the blur; a text glyph cannot be
  # fattened, so a text halo comes from the blur alone.
  if (widen > 0 && L$mark %in% .STROKE_POINT_MARKS) {
    if (is_point) {
      L2$values$size <- NULL
      L2$params$size <- base + widen
    } else {
      L2$params$linewidth <- base + widen * .MM_TO_LWD
      L2$params$.lwd_add <- widen * .MM_TO_LWD
    }
  }
  .ctx_next_effect_copy(.ctx_plot())
  scene <- .emit_layer(scene, L2, scales)
  vellum::vl_pop(scene)
}

.emit_glow <- function(scene, L, scales, g) {
  # A real Gaussian blur of one wider copy -- a soft neon halo -- instead of a
  # stack of `layers` widened copies. `alpha` is the per-copy opacity times
  # `layers`, so brightness matches what such a stack would give; `blend`
  # (screen by default) keeps the additive neon look over a dark backdrop.
  .emit_soft(
    scene,
    L,
    scales,
    blur = g@size * 0.6,
    alpha = min(1, g@alpha * g@layers),
    colour = g@color,
    blend = g@blend,
    widen = g@size * 0.35
  )
}

.emit_outline <- function(scene, L, scales, o) {
  # one opaque copy, wider by `size` per side, in a contrasting colour (sharp --
  # a sticker halo, not blurred)
  col <- o@color %||% .geom_paint("white", "neutral")
  .emit_copies(scene, L, scales, 2 * o@size, o@alpha, col, "normal")
}

.emit_shadow <- function(scene, L, scales, s) {
  # A real drop shadow: one blurred, offset copy in the shadow colour, instead of
  # a stack of widened copies.
  .emit_soft(
    scene,
    L,
    scales,
    blur = s@spread,
    alpha = min(1, s@alpha * s@layers),
    colour = s@color,
    blend = "normal",
    xoff = s@x,
    yoff = s@y
  )
}

.emit_motion <- function(scene, L, scales, m) {
  # A fading trail: copy `i` sits at fraction `f` of the (x, y) offset and widens
  # by `spread * f`; opacity ramps from `alpha` at the nearest copy toward the
  # tail (shaped by `decay`). Draw furthest/faintest first so nearer, stronger
  # ghosts overpaint, all beneath the crisp original.
  for (i in seq.int(m@n, 1L)) {
    f <- i / m@n
    a <- m@alpha * ((m@n - i + 1L) / m@n)^m@decay
    scene <- .emit_copies(
      scene,
      L,
      scales,
      m@spread * f,
      a,
      m@color,
      m@blend,
      xoff = m@x * f,
      yoff = m@y * f
    )
  }
  scene
}

.emit_underlay <- function(scene, L, scales, e) {
  # Effect copies are decorative underlays, not the core layer: tag their
  # provenance entries so a consumer can tell a halo apart from the data mark.
  ctx <- .ctx_plot()
  old_kind <- .ctx_set_kind(ctx, "effect")
  on.exit(.ctx_set_kind(ctx, old_kind), add = TRUE)
  if (S7::S7_inherits(e, GlowSpec)) {
    .emit_glow(scene, L, scales, e)
  } else if (S7::S7_inherits(e, OutlineSpec)) {
    .emit_outline(scene, L, scales, e)
  } else if (S7::S7_inherits(e, ShadowSpec)) {
    .emit_shadow(scene, L, scales, e)
  } else if (S7::S7_inherits(e, MotionSpec)) {
    .emit_motion(scene, L, scales, e)
  } else {
    scene
  }
}

# A graph edge's endpoints name the node keys it joins; when a composition
# prefixes this cell's keys, prefix the endpoints alike so they still match.
# `ends` holds `edge_source`, `edge_target` and `flow_prefix`.
.prefix_edge_ends <- function(ends, prefix) {
  lapply(ends, function(v) if (!is.null(v)) paste0(prefix, ":", v))
}

# The layer context (`.ctx_layer()`) for drawing resolved layer `L` with the
# panel's `scales`: `li` is its index in the original layer list, `panel` the
# panel key, `ctx` the plot context (its interaction, layout and scope).
.layer_state <- function(L, scales, li, panel, ctx) {
  ia <- ctx$interaction
  # Per-row interactivity for this layer (NULL when none declared). A stat has
  # already realigned it to its output rows (`.realign_meta()`): a
  # row-preserving stat follows `.rows`, a summarising one keeps only values
  # constant per group or drops them. The length check is a last guard that
  # it aligns to the drawn rows.
  ok <- !is.null(L$meta) &&
    !is.null(L$meta$data_id) &&
    length(L$meta$data_id) == L$n
  data_id <- if (ok) L$meta$data_id else NULL
  tooltip <- if (ok) L$meta$tooltip else NULL
  hover_group <- if (ok) L$meta$hover_group else NULL
  # Legend membership (for legend-driven series highlight/select) — only when the
  # layer is interactive (its elements are keyed and thus addressable).
  legend <- if (ok) .legend_membership(L, scales) else NULL
  # Per-mark value on a continuous colour scale, for the interactive colorbar
  # filter (a host hides marks whose value is outside the dragged range). Only
  # for keyed marks (addressable) with a continuous colour (else fill) scale;
  # the raw data value is the layer's `color` (else `fill`), recycled to the
  # row count.
  filter_value <- local({
    v <- NULL
    for (ch in c("color", "fill")) {
      cc <- scales[[ch]]
      if (!is.null(cc) && identical(cc$type, "continuous")) {
        v <- L$values[[ch]]
        if (!is.null(v)) break
      }
    }
    if (!ok || is.null(v)) NULL else as.numeric(rep_len(v, L$n))
  })
  # Conditional encodings (from `condition()`): a layer bearing one is
  # interactive, so its elements need addressable keys even if no `data_id` was
  # declared -- a default key (see `.default_keys()`). `cond` carries, per row,
  # the "<sel>:<aes>" tags this element participates in (like `legend`), so a
  # host can style non-members; the `if_false` constant + `empty` live in the plot-level block.
  # A per-row colour `if_false` is resolved to colours here.
  conditions <- if (length(L$conditions)) {
    .cond_rowvals_resolve(L$conditions, scales)
  } else {
    NULL
  }
  # Every default key -- a tooltip-only layer's (`meta$default_id`), or a
  # keyless layer made interactive by a condition or a plot-level selection
  # (not an annotation) -- comes from `.default_keys()`.
  default_join <- NULL
  default_cross <- NULL
  # Keys that exist only so click-to-source can tell the clicked element
  # apart: the record says so, and a host keeps those elements out of hover
  # and selection.
  source_keys <- FALSE
  if (
    (ok && isTRUE(L$meta$default_id)) ||
      (is.null(data_id) &&
        (length(L$conditions) ||
          ((isTRUE(ia$interactive) || isTRUE(ia$source_keys)) &&
            !isTRUE(L$annotation))) &&
        L$n >= 1L)
  ) {
    dk <- .default_keys(L, panel, li)
    source_keys <- !(ok && isTRUE(L$meta$default_id)) &&
      !length(L$conditions) &&
      !isTRUE(ia$interactive)
    data_id <- dk$key
    default_join <- dk$join
    default_cross <- dk$cross
    # A layer keyed for a plot-level selection, filter or bind, or by its
    # own conditions, joins its legend's series too, as its keyed swatches
    # expect (`.spec_interactive()`).
    if (
      is.null(legend) &&
        (isTRUE(ia$interactive) || length(L$conditions)) &&
        !isTRUE(L$annotation)
    ) {
      legend <- .legend_membership(L, scales)
    }
  }
  # A `group_by`/`fields` point selection groups elements sharing those column
  # values -- carried as the element `hover_group`, so a host links the whole
  # group on hover/click (the existing hover-group machinery; the condition then
  # spotlights the group). Only when the layer doesn't already declare a
  # hover_group, and the values align 1:1 with the drawn rows.
  if (
    is.null(hover_group) &&
      !is.null(L$selgroup) &&
      length(L$selgroup) == L$n
  ) {
    hover_group <- as.character(L$selgroup)
  }
  # Graph marks (nodes/edges): when the plot is interactive, key nodes by vertex
  # `name` and carry each edge's two endpoint node names as source/target, so a
  # host can relate nodes to edges for neighbour highlighting. Overrides the
  # default key above with the stable graph key. A node with no declared
  # tooltip defaults to its name. Inert on a static render (gated on
  # `interactive`). Straight / gradient / elbow edges all carry per-edge
  # keys (they pass `rows=` to `.draw`); self-loops draw without `rows=` so they
  # stay unkeyed -- harmless, a loop's only neighbour is its own node.
  ends <- list(edge_source = NULL, edge_target = NULL, flow_prefix = NULL)
  flow_tooltip <- NULL
  gi <- L$graph_identity
  if (isTRUE(ia$interactive) && !is.null(gi)) {
    # A faceted graph draws a layer the facet variable does not split (the
    # edges, for a vertex facet) in every panel, so the vertex-name keys
    # repeat. Key each panel's copy uniquely ("p1-2:v1"), its edges'
    # endpoints with the same prefix so neighbours still link within the
    # panel, and keep the bare name as `join`, the cross-panel identity, as
    # facet default keys do.
    pfx <- ""
    default_join <- NULL
    if (
      isTRUE(ctx$layout$faceted) &&
        !is.na(panel) &&
        startsWith(panel, "panel-")
    ) {
      pfx <- paste0("p", sub("^panel-", "", panel), ":")
      default_join <- gi$key
    }
    data_id <- paste0(pfx, gi$key)
    default_cross <- NULL
    if (gi$kind %in% c("edges", "flow")) {
      ends$edge_source <- paste0(pfx, gi$source)
      ends$edge_target <- paste0(pfx, gi$target)
    }
    if (identical(gi$kind, "flow")) {
      # A flow-map branch keys by the edge it carries, apart from that
      # edge's `mark_edges()` key ("<edge key>\u241eflow"), and carries the
      # edge key as `join`; a branch merging several flows keys in the emitter
      # (`.flow_branch_ids()`), under `flow_prefix`.
      data_id <- paste0(pfx, gi$key, .FLOW_KEY_SUFFIX)
      default_join <- gi$key
      ends$flow_prefix <- pfx
      flow_tooltip <- is.null(tooltip)
    } else if (identical(gi$kind, "nodes") && is.null(tooltip)) {
      tooltip <- gi$key
    }
  }
  # Interval selections test membership by data value: carry each keyed
  # element's value on the brushed channel(s).
  interval_values <- if (!is.null(data_id) && length(ia$interval_aes)) {
    .interval_values(L, scales, ia$interval_aes)
  }
  # In a composition, each cell is a separate plot compiled independently, so
  # cells share keys that would collide in one host runtime (hiding one cell's
  # "p1-1:l1:3" would hit every cell's). So a composition cell's DOM key is
  # made unique (prefixed with its cell id, `cell-<k>`), while a cross-view
  # identity is kept as `join` -- what a host matches on (brush cell A ->
  # filter cell B's rows with the same join): a declared `data_id` as given, a
  # default key's row (`.default_keys()`). A single plot gets no prefix, and a
  # `join` only for facet-panel default keys (the source row).
  join <- NULL
  if (!is.null(default_join) && length(default_join) == length(data_id)) {
    join <- default_join
  }
  if (!is.null(data_id) && !is.na(panel) && startsWith(panel, "cell-")) {
    join <- join %||% default_cross %||% data_id
    data_id <- paste0(panel, ":", data_id)
    ends <- .prefix_edge_ends(ends, panel)
  }
  # A composition cell drawn as a whole plot (faceted, or otherwise not
  # aligned) names its panels `panel-r-c` like a lone plot, so its keys
  # repeat from cell to cell. Prefix them with the plot's scope unit
  # ("cell-2:p1-1:l1:3"), keeping a cross-view identity as `join` (the facet
  # default's source row, a default key's row, or a declared value), as for
  # an aligned cell. An inset ("cell-1:inset-1:p1-1:l1:3")
  # and a plot drawn as a mark ("cell-2:mark-1:l1:3") take theirs
  # the same way.
  unit <- .scope_unit(ctx$scope)
  if (
    !is.null(data_id) &&
      !is.null(unit) &&
      !is.na(panel) &&
      startsWith(panel, "panel-")
  ) {
    join <- join %||% default_cross %||% data_id
    data_id <- paste0(unit, ":", data_id)
    ends <- .prefix_edge_ends(ends, unit)
  }
  # Animation identity: in an `animate()` keyframe every mark is
  # keyed by its data identity, so the tween matches marks across states by
  # key rather than by node and row position (`.anim_keys()`).
  anim_series <- NULL
  if (isTRUE(ctx$compile$anim$identity)) {
    explicit <- if (ok && !isTRUE(L$meta$default_id)) {
      L$meta$data_id
    } else if (length(gi$key) == L$n) {
      gi$key
    }
    ak <- .anim_keys(L, li, explicit)
    data_id <- ak$key
    anim_series <- ak$series
  }
  # Provenance context for every grob this layer emits (DESIGN §4): `.draw()`
  # reads it. `rows` defaults to the whole layer -- an emitter that groups
  # rows by style refines it per group (see `PROVENANCE:`). Those are indices
  # into the resolved layer; `source` maps them back to the rows of the table
  # the layer was drawn from (see `.provenance_record`). The effect copies
  # (glow / outline / shadow) count from 0.
  .ctx_layer(
    panel = panel,
    id = sprintf("layer-%d-%s", li, L$mark),
    layer = li,
    mark = L$mark,
    channels = .layer_channels(L, scales),
    rows = seq_len(L$n),
    source = L$source,
    kind = "mark",
    data_id = data_id,
    source_keys = source_keys,
    tooltip = tooltip,
    hover_group = hover_group,
    hover_color = if (ok) L$meta$hover_color else NULL,
    selected_color = if (ok) L$meta$selected_color else NULL,
    legend = legend,
    filter_value = filter_value,
    conditions = conditions,
    edge_source = ends$edge_source,
    edge_target = ends$edge_target,
    flow_prefix = ends$flow_prefix,
    flow_tooltip = flow_tooltip,
    interval_values = interval_values,
    join = join,
    anim_series = anim_series,
    fx_seq = 0L
  )
}

# Compile every layer's marks into the (already panel-positioned) scene. A layer
# with a non-normal blend mode is wrapped in its own vl_viewport(blend=) so its
# whole content composites as one isolated group against the backdrop (the panel
# and earlier layers); the wrapper carries the panel's scales so native
# coordinates still resolve. Each layer's context (`.layer_state()`) goes into
# the plot context for `.draw()`, which stamps each grob with the layer's `id`
# (SVG `data-vellum-id`, e.g. "layer-1-point-g3"), keys it and records its
# provenance.
.compile_marks <- function(
  scene,
  resolved,
  scales,
  panel = NA_character_,
  layer_index = seq_along(resolved)
) {
  ctx <- .ctx_plot()
  on.exit(.ctx_end_layer(ctx), add = TRUE)
  .ctx_set_panel(ctx, panel)
  for (i in seq_along(resolved)) {
    L <- resolved[[i]]
    if (!L$n) {
      next
    } # empty facet panel
    # The layer's stable index in the *original* layer list, so a partitioned
    # draw (clipped vs unclipped overlay, see `.dp_draw_panels`) keeps provenance
    # ids/layer numbers consistent with the un-partitioned order.
    li <- layer_index[i]
    .ctx_set_layer(ctx, .layer_state(L, scales, li, panel, ctx))
    # Layer effects (glow / outline / shadow) draw beneath the core, in order.
    for (e in .underlay_effects(L)) {
      scene <- .emit_underlay(scene, L, scales, e)
    }
    # The core layer, optionally isolated in its own group for a blend and/or a
    # per-layer clip (clip_layer()). Both are viewport properties, so a layer that
    # has both takes one group carrying the mask + blend together.
    blend <- L$blend %||% "normal"
    # Per-layer clip (cartesian only, like the panel-level clip); the native-coord
    # mask would not align under polar / nonlinear trans.
    layer_mask <- if (
      !is.null(L$clip) && is.null(scales$polar) && is.null(scales$trans)
    ) {
      rng <- .panel_scale_range(scales)
      .clip_mask(L$clip, rng$x, rng$y)
    }
    if (!identical(blend, "normal") || !is.null(layer_mask)) {
      rng <- .panel_scale_range(scales)
      scene <- vellum::vl_push(
        scene,
        vellum::vl_viewport(
          xscale = rng$x,
          yscale = rng$y,
          blend = if (identical(blend, "normal")) NULL else blend,
          mask = layer_mask
        )
      )
      scene <- .emit_layer(scene, L, scales)
      scene <- vellum::vl_pop(scene)
    } else {
      scene <- .emit_layer(scene, L, scales)
    }
  }
  scene
}
