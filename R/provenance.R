#' @include classes.R
NULL

# ---------------------------------------------------------------------------
# Emitted-scene provenance: the row-key / scale-ref metadata schema (DESIGN §4).
#
# This is the concrete realisation of the "keep the emitted scene carrying
# stable node IDs and data bindings" requirement -- the correctness-of-
# architecture lesson from Gadfly (#680): once the grammar has been compiled to
# the low-level layer, *which row / which scale produced which primitive* must
# still be recoverable, or any future interaction / accessibility / linked-view
# feature would have to recompute the entire grammar per frame.
#
# The schema is deliberately implemented *before* it has a consumer. Nothing in
# vellumplot reads it yet; it exists so the metadata never has to be retrofitted onto
# the emitter after the fact. The eventual consumers are SVG interactivity, a11y
# annotations, and linked/brushed views -- see the plug points in DESIGN §4.
#
# WHERE IT LIVES
#   * Every emitted grob is stamped with a globally-unique, stable id (`grob@id`,
#     which vellum surfaces as `data-vellum-id` in SVG). This is the JOIN KEY.
#   * A parallel provenance table -- one plain, serializable record per emitted
#     grob, keyed by that id -- is accumulated during compile and attached to the
#     returned scene as attr(scene, "vellumplot_provenance"). vellum grobs expose only
#     `id` + `role` (no arbitrary metadata slot, and invariant §8 forbids touching
#     vellum internals), so the rich record is carried vellumplot-side.
#
# SCHEMA (one entry per emitted grob; all fields plain / serializable):
#   id       chr   stable node id == grob@id == SVG data-vellum-id (join key)
#   layer    int   1-based layer index within the (sub-)plot spec
#   mark     chr   mark type ("point", "line", ...)
#   kind     chr   "mark" (the core layer) or "effect" (a decorative underlay copy)
#   panel    chr   facet panel key ("panel-r-c"), or NA for a single panel; in
#                  a composition the cell's: "cell-<k>" (aligned) or
#                  "cell-<k>-panel-r-c" (a block)
#   channels list  aesthetic -> list(scale=, type=, domain=): the SCALE-REF half
#   rows     int   original input-data row indices this grob draws: the ROW-KEY half
#   source   chr   the table `rows` index: "plot" (the plot data) or "layer:<i>"
#                  (layer i's own `data =`); NA when the layer has no source
#   n_elements      int  how many elements the grob draws, when they have rows
#                        of their own (absent otherwise, see below)
#   element_rows    int  the source rows of those elements, in element order;
#                        absent when they are `rows` as they stand
#   element_offsets int  0-based cuts of the element rows per element; absent
#                        when each element draws exactly one row
#   source_keys     lgl  TRUE when the grob's keys exist only for
#                        click-to-source (`inspect_source()` on a plot that
#                        declares nothing else interactive); absent otherwise
#
# A grob draws many elements (a colour-mapped scatter is one grob per layer and
# panel), so `rows` alone cannot say which point drew which row; the element
# fields can. They stay compact (one integer vector and its cuts, nothing per
# element) so a million-point layer costs no more than its `rows`;
# `provenance_join(level = "element")` expands them, with each element's key.
#
# THE ROW-KEY CONTRACT (this is the "plug it wherever needed" seam)
#   The layer context's `rows` defaults to *all* rows of the current layer, so
#   every entry is correct-but-coarse out of the box and never wrong. An emitter that groups
#   rows by resolved style (the `.style_groups()` pattern) should refine it to the
#   actual rows of each emitted group by passing `rows=` to `.draw()`. Grep for
#   `PROVENANCE:` to see where this is done.
#
#   Emitters index the *resolved layer* (the panel's subset, after the stat).
#   `.resolve_panels()` records the layer's source (`.layer_source()`): which table
#   it reads and the panel subset's row indices into it. `.provenance_record()`
#   maps the emitter's indices through that, so a key always names a row of the
#   whole source table -- correct under facets and for a layer's own `data =`.
#   A row-preserving stat (dot plot, outlier callout, window, series label,
#   count) records the input row(s) of each output row, so its elements key
#   their own rows through that. When a stat aggregated the rows (histogram,
#   density, smooth, ...) or a layout mark made its own, there is no per-row
#   mapping and the grob's `rows` are the panel's whole subset. A summarising
#   stat that knows which rows each output row summarises (a counted bar, a
#   bin, a hex, a grouped density, box or fit: `stat_map$element_rows`) still
#   gives each element its own rows in the element fields.
#
#   REFINED (rows resolve to the actual data rows an element draws): point, bar,
#   bar-polar, tile, segment, sf, edges (main segments), line, area, ribbon,
#   step, text, boxplot, errorbar/linerange, smooth, hex.
#   WHOLE-LAYER (correct but coarse): rule, raster, datashade, and the
#   self-loop draw in `.emit_edges`.
#   These are aggregates or references where a per-row key is ill-defined or of
#   low value; refine them when a consumer needs finer granularity.
# ---------------------------------------------------------------------------

# Which trained scale resolves each aesthetic channel (the scale-ref lookup) is
# the aesthetic registry's (`.AES_REGISTRY`, R/aes-registry.R): a channel routes
# to the scale whose `aliases` list it, and a
# `linewidth` channel to the line-width or the edge-width scale by the layer's
# mark. See `.aes_scale_for_channel()`.

# Normalise a trained scale (R/trained-scale.R) to a compact, serializable
# reference: its type (as `.scale_public_type()` reports it), and its domain -- `domain` for an axis, `levels` for a
# keyed legend scale. Best-effort and defensive -- a missing field is NA/NULL,
# never an error.
.scale_ref <- function(key, sc) {
  list(
    scale = key,
    type = if (is.null(sc$type)) NA_character_ else .scale_public_type(key, sc),
    domain = sc$domain %||% sc$levels
  )
}

# The scale-ref half for one resolved layer: each aesthetic the layer actually
# maps (present in `L$values`) that routes through a trained scale.
.layer_channels <- function(L, scales) {
  out <- list()
  for (ch in .aes_channels()) {
    if (is.null(L$values[[ch]])) {
      next
    }
    key <- .aes_scale_for_channel(ch, L$mark)
    sc <- if (!is.null(key)) scales[[key]]
    if (is.null(sc)) {
      next
    }
    out[[ch]] <- .scale_ref(key, sc)
  }
  out
}

# The provenance table and the grob counter live in the compile context
# (`.compile_ctx()`, R/context.R), so entries accumulate across every panel /
# sub-plot of one compile and a nested compile keeps its own.

# Snapshot the accumulated table of compile context `cc` (the value attached
# to the compiled scene).
.provenance_snapshot <- function(cc) {
  .ctx_provenance_table(cc)
}

# Record one emitted grob. Returns the stable id to stamp on the grob. Called
# only from `.draw()`, the single choke point every mark grob passes through, so
# every emitter gets scale-ref + stable-id provenance for free; only the row-key
# refinement is per-emitter (see the row-key contract above).
.provenance_record <- function(rows = NULL, grob = NULL) {
  ctx <- .ctx_plot()
  lc <- ctx$layer
  base <- lc$id
  cc <- .ctx_compile(ctx)
  if (is.null(base) || is.null(cc)) {
    return(NULL) # not emitting a mark layer (e.g. a guide/strip grob)
  }
  id <- sprintf("%s-g%d", base, .ctx_next_seq(cc))
  src <- lc$source
  entry <- list(
    id = id,
    layer = lc$layer,
    mark = lc$mark,
    kind = lc$kind %||% "mark",
    panel = .mark_panel_id() %||% NA_character_,
    channels = lc$channels %||% list(),
    rows = .source_rows(rows %||% lc$rows, src),
    source = src$name %||% NA_character_
  )
  # The per-element half: only an emitter that refined `rows` says which
  # element draws which row (`rows[i]` is element i, or the one shape a line
  # or polygon draws from all of them).
  if (!is.null(rows) && !is.null(grob)) {
    n <- .grob_element_n(grob)
    # a line or polygon names only the rows it draws a vertex for
    drawn <- if (identical(n, 1L) && .is_single_shape(grob)) {
      .grob_drawn_rows(grob, rows)
    } else {
      rows
    }
    el <- .element_rows(drawn, src, n)
    if (!is.null(el)) {
      entry$n_elements <- n
      if (!identical(el$rows, entry$rows)) {
        entry$element_rows <- el$rows
      }
      entry$element_offsets <- el$offsets
    }
  }
  if (isTRUE(lc$source_keys) && length(grob@keys)) {
    entry$source_keys <- TRUE
  }
  .ctx_add_provenance(cc, entry)
  id
}

# How many elements vellum draws for `grob`: one for a single shape (a line, a
# path, a polygon), else the longest of its per-element properties, as vellum
# recycles them.
.grob_element_n <- function(grob) {
  if (.is_single_shape(grob)) {
    return(1L)
  }
  props <- intersect(
    S7::prop_names(grob),
    c(
      "label",
      "x",
      "y",
      "width",
      "height",
      "r",
      "size",
      "x0",
      "y0",
      "x1",
      "y1",
      "r0",
      "r1",
      "theta0",
      "theta1"
    )
  )
  n <- vapply(props, function(p) length(S7::prop(grob, p)), integer(1))
  if (!length(n)) 0L else max(n)
}

# The source rows of each of a grob's `n` elements. An emitter passes `rows`
# one per element (`rows[i]` is element i's row of the resolved layer), or for
# a grob of one element -- a line, a polygon, a box -- every row it draws.
# Compact: `rows` holds the source rows in element order and `offsets`
# (0-based, `n + 1` of them) cuts it per element; `offsets` is NULL when each
# element draws exactly one row. NULL when the elements do not map to rows of
# their own: a summary over the whole layer, a layout mark, or `rows` that do
# not line up with the elements.
.element_rows <- function(rows, src, n) {
  rows <- as.integer(rows)
  single <- identical(n, 1L)
  if (!single && length(rows) != n) {
    return(NULL)
  }
  per <- NULL
  if (is.null(src) || (isTRUE(src$per_row) && is.null(src$members))) {
    flat <- if (is.null(src)) rows else src$rows[rows]
  } else {
    lst <- if (isTRUE(src$per_row)) src$members else src$elements
    if (is.null(lst) || any(rows > .element_rows_n(lst), na.rm = TRUE)) {
      return(NULL)
    }
    if (single) {
      # one shape names the union of its elements' rows, so a grouped stat's
      # curve flattens its group's rows once rather than once per vertex
      flat <- src$rows[.element_rows_union(lst, rows)]
      flat <- sort(unique(as.integer(flat[!is.na(flat)])))
      return(list(rows = flat, offsets = c(0L, length(flat))))
    }
    per <- lapply(.element_rows_at(lst, rows), function(m) src$rows[m])
    flat <- unlist(per, use.names = FALSE) %||% integer(0)
  }
  flat <- as.integer(flat)
  if (single) {
    flat <- sort(unique(flat[!is.na(flat)]))
    return(list(rows = flat, offsets = c(0L, length(flat))))
  }
  if (is.null(per)) {
    return(list(rows = flat, offsets = NULL))
  }
  list(rows = flat, offsets = c(0L, cumsum(lengths(per, use.names = FALSE))))
}

# Map an emitter's row indices (into the resolved layer) to rows of the table
# the layer was drawn from. A row-preserving layer looks them up in the panel
# subset's indices, so a facet panel or an NA-dropping emitter keys the original
# rows; an aggregated layer (a stat, a layout mark) has no per-row mapping and
# keys the whole panel subset. Without a recorded source (a layer resolved
# outside `.resolve_panels()`), the local indices pass through unchanged.
.source_rows <- function(rows, src) {
  if (is.null(src)) {
    return(rows)
  }
  if (!isTRUE(src$per_row)) {
    return(src$rows)
  }
  if (!is.null(src$members)) {
    # a row-preserving stat: output rows -> their input rows -> source rows
    return(src$rows[sort(unique(unlist(src$members[rows])))])
  }
  src$rows[rows]
}

#' Inspect the compiled-scene provenance of a plot
#'
#' Compiles `x` and returns its *provenance table*: one record per emitted mark
#' grob, tying each low-level primitive back to the data rows and trained scales
#' that produced it. Each record's `id` matches the grob's `data-vellum-id` in
#' the SVG output (and the `id` column of [vellum::vl_scene_model()]), so it is a
#' stable join key between the rendered scene and the grammar — the substrate for
#' interactivity, linked views, and accessibility.
#'
#' @details
#' Each record is a plain, serializable list:
#' \describe{
#'   \item{`id`}{stable node id, equal to `grob@id` / SVG `data-vellum-id` (join key).}
#'   \item{`layer`}{1-based layer index within the (sub-)plot spec.}
#'   \item{`mark`}{mark type (`"point"`, `"line"`, …).}
#'   \item{`kind`}{`"mark"` (the core layer) or `"effect"` (a decorative underlay).}
#'   \item{`panel`}{facet panel key (`"panel-r-c"`), or `NA` for a single panel.
#'     In a composition, the cell's id: `"cell-<k>"` for an aligned cell,
#'     `"cell-<k>-panel-r-c"` for a cell laid out on its own.}
#'   \item{`channels`}{aesthetic → trained-scale reference (`scale`, `type`, `domain`).}
#'   \item{`rows`}{the original input-data row indices this grob draws: rows of
#'     the whole source table (not of a facet panel's subset).}
#'   \item{`source`}{the table `rows` refer to: `"plot"` for the plot's data, or
#'     `"layer:<i>"` for layer `i`'s own `data =`.}
#'   \item{`n_elements`}{how many elements the grob draws (points, bars,
#'     segments, labels, or 1 for a line, area or box), when each has rows of
#'     its own; absent otherwise (see below).}
#'   \item{`element_rows`}{the source rows of those elements, in drawing
#'     order. Absent when they are `rows` as they stand (a scatter: element
#'     `i` draws `rows[i]`).}
#'   \item{`element_offsets`}{0-based cuts of the element rows, `n_elements +
#'     1` of them: element `i` draws rows `(element_offsets[i] + 1)` to
#'     `element_offsets[i + 1]`. Absent when each element draws exactly one
#'     row.}
#'   \item{`source_keys`}{`TRUE` when the grob's elements carry data keys only
#'     so a host can tell which one was clicked ([inspect_source()] on a plot
#'     that declares nothing else interactive): a host keeps them out of
#'     hover and selection. Absent otherwise.}
#' }
#'
#' One grob draws many elements: a colour-mapped scatter is one grob per layer
#' and panel, and its `rows` are the rows of every point. The element fields
#' say which rows each point, bar or label draws, compactly (one integer
#' vector and its cuts); [provenance_join()] with `level = "element"` expands
#' them into one row per element, with its key and box. A bar or bin of a
#' counting stat names the rows it counts, a hexagon the rows binned into it,
#' and a box, violin, density curve or fitted line of a grouped stat the rows
#' of its group; a line or area only the rows it draws a vertex for. An
#' ungrouped summary (one smooth over the whole layer), a layout mark (sankey,
#' chord, treemap, waffle, ...) and a few reference or raster marks (rules,
#' rasters, datashade) draw elements that stand for the whole layer, so they
#' have no element fields and `rows` is the whole layer (in a faceted plot,
#' the panel's rows).
#'
#' @param x A [PlotSpec] or plot composition.
#' @return A list of provenance records (see Details). Empty for a plot that
#'   emits no mark grobs.
#' @seealso [vellum::vl_scene_model()] and vellum's
#'   [scene contract article](https://r-vellum.github.io/vellum/articles/scene-contract.html).
#' @examples
#' df <- data.frame(wt = mtcars$wt, mpg = mtcars$mpg, model = rownames(mtcars))
#' p <- vplot(df) |> mark_point(x = wt, y = mpg, data_id = model)
#' prov <- plot_provenance(p)
#' prov[[1]]$id
#' @export
plot_provenance <- function(x) {
  x <- .free_plot(x)
  attr(vellum::as_vellum_scene(x), "vellumplot_provenance") %||% list()
}

# A record's per-element rows as a list, one integer vector per element;
# NULL when the record has none.
.record_element_list <- function(p) {
  if (is.null(p$n_elements)) {
    return(NULL)
  }
  flat <- p$element_rows %||% p$rows %||% integer(0)
  off <- p$element_offsets
  if (is.null(off)) {
    return(as.list(flat))
  }
  lapply(seq_len(length(off) - 1L), function(i) {
    if (off[i + 1L] > off[i]) flat[(off[i] + 1L):off[i + 1L]] else integer(0)
  })
}

#' Join a plot's provenance to its rendered geometry
#'
#' `provenance_join()` compiles `x` once and returns a tidy table tying each
#' drawn primitive to **both** the source data rows that produced it (`rows`, a
#' list column) **and** its device-pixel geometry (`x0`, `y0`, `x1`, `y1`, `x`,
#' `y`, `w`, `h`) from [vellum::vl_scene_model()]. It is the consumer of the
#' provenance table that [plot_provenance()] emits — the substrate for
#' click-to-source interactivity, auditing "which rows made this element?", and
#' linked views.
#'
#' With `level = "grob"` (the default) there is one row per emitted grob: a
#' colour-mapped scatter is one grob per layer and panel, so its row covers
#' every point, and its box bounds them all. With `level = "element"` there is
#' one row per drawn element (a point, a bar, a label, the one shape of a line),
#' with that element's own rows and box. A grob whose elements do not map to
#' rows of their own (see [plot_provenance()]) stays one row, with `element`
#' and `key` `NA`. An element's key and box come from [vellum::vl_scene_model()];
#' an unkeyed mark (a label, a line) has its box all the same, and `key` `NA`.
#'
#' @param x A [PlotSpec] or composition.
#' @param level `"grob"` for one row per emitted grob, or `"element"` for one
#'   row per drawn element.
#' @return A data frame: `id`, `layer`, `mark`, `kind`, `panel`, `source` (the
#'   table `rows` refer to, see [plot_provenance()]), the pixel bbox (`x0`, `y0`,
#'   `x1`, `y1`, `x`, `y`, `w`, `h`), `n_rows`, and `rows` (a list column of
#'   integer source-row indices). With `level = "element"`, also `element` (the
#'   element's 1-based position within its grob) and `key` (its SVG
#'   `data-key`, `NA` for an unkeyed layer). Empty for a plot with no mark
#'   grobs.
#' @seealso [plot_provenance()], [vellum::vl_scene_model()]
#' @examples
#' df <- data.frame(wt = mtcars$wt, mpg = mtcars$mpg, cyl = factor(mtcars$cyl))
#' p <- vplot(df) |> mark_point(x = wt, y = mpg, color = cyl)
#' pj <- provenance_join(p)
#' pj[, c("id", "mark", "n_rows")]
#' # one row per point, each with its own source row
#' pe <- provenance_join(p, level = "element")
#' head(pe[, c("id", "element", "n_rows", "x", "y")])
#' @export
provenance_join <- function(x, level = c("grob", "element")) {
  level <- rlang::arg_match(level)
  by_element <- identical(level, "element")
  if (S7::S7_inherits(x, PlotSpec) && !length(x@layers)) {
    return(.empty_provenance_join(by_element))
  }
  # Unkeyed labels and single shapes take stand-in keys in this compile, so
  # vl_scene_model() lists their elements and boxes as it does any other mark's.
  scene <- .provenance_scene(x)
  prov <- attr(scene, "vellumplot_provenance") %||% list()
  if (!length(prov)) {
    return(.empty_provenance_join(by_element))
  }
  model <- vellum::vl_scene_model(scene)
  el <- model$elements
  el <- el[!is.na(el$id), , drop = FALSE]
  el$key[startsWith(el$key, .ELEMENT_KEY_STANDIN) %in% TRUE] <- NA_character_
  el_by_id <- split(seq_len(nrow(el)), factor(el$id, levels = unique(el$id)))
  geom_cols <- c("x0", "y0", "x1", "y1", "x", "y", "w", "h")
  # A grob (one provenance record) can expand to many elements in scene_model
  # (e.g. a points grob -> one box per point) that share its id. Reduce to the
  # group's aggregate bounding box so the grob view is one row per record.
  geom_for <- function(id) {
    g <- el[el_by_id[[id]] %||% integer(0), , drop = FALSE]
    if (!nrow(g)) {
      return(stats::setNames(as.list(rep(NA_real_, 8L)), geom_cols))
    }
    x0 <- min(g$x0)
    y0 <- min(g$y0)
    x1 <- max(g$x1)
    y1 <- max(g$y1)
    list(
      x0 = x0,
      y0 = y0,
      x1 = x1,
      y1 = y1,
      x = mean(g$x),
      y = mean(g$y),
      w = x1 - x0,
      h = y1 - y0
    )
  }
  parts <- lapply(prov, function(p) {
    base <- list(
      id = p$id,
      layer = p$layer,
      mark = p$mark,
      kind = p$kind %||% "mark",
      panel = p$panel %||% NA_character_,
      source = p$source %||% NA_character_
    )
    erows <- if (by_element) .record_element_list(p)
    if (is.null(erows)) {
      rows <- list(p$rows %||% integer(0))
      out <- as.data.frame(
        c(base, list(n_rows = length(rows[[1L]])), geom_for(p$id)),
        stringsAsFactors = FALSE
      )
      if (by_element) {
        out$element <- NA_integer_
        out$key <- NA_character_
      }
      out$rows <- rows
      return(out)
    }
    n <- length(erows)
    # The scene model lists a grob's elements in drawing order, as the record
    # does; when the counts disagree the element boxes cannot be matched.
    g <- el_by_id[[p$id]] %||% integer(0)
    geom <- if (length(g) == n) {
      as.list(el[g, geom_cols, drop = FALSE])
    } else {
      stats::setNames(rep(list(rep(NA_real_, n)), 8L), geom_cols)
    }
    keys <- if (length(g) == n) {
      as.character(el$key[g])
    } else {
      rep(NA_character_, n)
    }
    out <- data.frame(
      lapply(base, rep, length.out = n),
      n_rows = lengths(erows, use.names = FALSE),
      geom,
      element = seq_len(n),
      key = as.character(keys),
      stringsAsFactors = FALSE
    )
    out$rows <- erows
    out
  })
  out <- do.call(rbind, parts)
  out$n_rows <- as.integer(out$n_rows)
  cols <- c(
    "id",
    if (by_element) c("element", "key"),
    "layer",
    "mark",
    "kind",
    "panel",
    "source",
    "n_rows",
    geom_cols,
    "rows"
  )
  out <- out[, cols, drop = FALSE]
  ord <- if (by_element) {
    order(out$layer, out$id, out$element)
  } else {
    order(out$layer, out$id)
  }
  out <- out[ord, , drop = FALSE]
  if (by_element) {
    rownames(out) <- NULL
  }
  out
}

# `x` compiled with stand-in keys on its unkeyed marks (`.plot_scene()`).
.provenance_scene <- function(x) {
  if (S7::S7_inherits(x, PlotSpec)) {
    return(.plot_scene(x, element_keys = TRUE))
  }
  if (S7::S7_inherits(x, PlotComposition)) {
    return(.composition_scene(x, element_keys = TRUE))
  }
  vellum::as_vellum_scene(x)
}

.empty_provenance_join <- function(by_element = FALSE) {
  df <- data.frame(
    id = character(0),
    layer = integer(0),
    mark = character(0),
    kind = character(0),
    panel = character(0),
    source = character(0),
    n_rows = integer(0),
    x0 = numeric(0),
    y0 = numeric(0),
    x1 = numeric(0),
    y1 = numeric(0),
    x = numeric(0),
    y = numeric(0),
    w = numeric(0),
    h = numeric(0),
    stringsAsFactors = FALSE
  )
  if (by_element) {
    df$element <- integer(0)
    df$key <- character(0)
    df <- df[, c(
      "id",
      "element",
      "key",
      setdiff(names(df), c("id", "element", "key"))
    )]
  }
  df$rows <- list()
  df
}

#' A reproducibility manifest for a plot
#'
#' `plot_manifest()` returns a small, serializable fingerprint of a plot: a hash
#' of its input data (order- and column-sensitive), the data's shape and column
#' names, a structural hash of the spec, and the number of emitted elements. It
#' is what [plot_svg()] can embed (with `manifest = TRUE`) so a figure carries
#' its own provenance, and what [plot_verify()] recomputes to confirm a figure
#' still matches its data.
#'
#' The data hash covers the data's column names, columns and row names, not
#' the columns vellumplot adds for its own use (such as per-row nudges), so a
#' figure verifies against the data frame it was drawn from. Text is hashed
#' as UTF-8, so the same strings in another encoding hash the same.
#'
#' @param x A [PlotSpec], or a [free()] one, whose manifest is its plot's.
#' @return A named list: `version` (the manifest format, `"2"`), `data` (a
#'   `hash`/`nrow`/`columns` record),
#'   `spec_hash`, `n_elements`, and `fonts` (the faces the plot resolved to, via
#'   [vellum::vl_font_pin()], each a `path`/`index`/`glyphs` record). The fonts are
#'   what lets [plot_verify()] tell a font-stack difference apart from a data
#'   change — the same pixels are only guaranteed when the same fonts are
#'   present.
#' @seealso [plot_verify()], [plot_svg()], [provenance_join()]
#' @examples
#' plot_manifest(vplot(mtcars) |> mark_point(x = wt, y = mpg))$data$hash
#' @export
plot_manifest <- function(x) {
  # a free() plot on its own has nothing to be freed from: its manifest is
  # the plot's, as the output functions draw it. Anything else is checked
  # before the scene is compiled.
  x <- .free_plot(x)
  if (!S7::S7_inherits(x, PlotSpec)) {
    cli::cli_abort(
      c(
        "{.arg x} must be a {.cls PlotSpec}, not {.obj_type_friendly {x}}.",
        i = if (S7::S7_inherits(x, PlotComposition)) {
          "A composition has no manifest of its own: take each plot's."
        }
      )
    )
  }
  .plot_manifest(x)
}

# `plot_manifest()` of `x` from its compiled `scene` (compiled here when
# NULL): the fonts and the element count both read the one scene, and
# `plot_svg(manifest = TRUE)` passes the scene it has just drawn.
.plot_manifest <- function(x, scene = NULL) {
  scene <- scene %||% vellum::as_vellum_scene(x)
  data_ir <- .data_to_ir(x@data)
  data_rec <- if (is.null(data_ir)) {
    NULL
  } else {
    # vellumplot's hidden columns (per-row nudges) are not the user's, so
    # neither the column list nor the hash includes them: plot_verify()
    # checks the figure against the data the user has
    columns <- data_ir$columns[!.is_hidden_col(unlist(data_ir$columns))]
    list(
      hash = .manifest_data_hash(.user_columns(x@data)),
      nrow = data_ir$nrow,
      columns = columns
    )
  }
  # Fonts the scene resolved to (path/index/glyphs). vellum's determinism holds
  # only when the same faces are present, so pinning them turns "same pixels"
  # from an assumption into something plot_verify() can check.
  fonts <- tryCatch(
    {
      pin <- vellum::vl_font_pin(scene)
      f <- pin$fonts
      if (is.null(f) || !nrow(f)) NULL else f
    },
    error = function(e) NULL
  )
  # A structural spec hash that does not depend on full serialisability: try the
  # real spec, else fall back to the layer/encoding skeleton.
  spec_hash <- tryCatch(
    {
      s <- .as_spec_unchecked(x)
      rlang::hash(s[setdiff(names(s), "data")])
    },
    error = function(e) {
      skel <- lapply(x@layers, function(L) {
        list(mark = L@mark, aes = names(L@encoding), stat = L@stat)
      })
      rlang::hash(skel)
    }
  )
  n_elements <- length(attr(scene, "vellumplot_provenance") %||% list())
  list(
    version = .MANIFEST_VERSION,
    data = data_rec,
    spec_hash = spec_hash,
    n_elements = n_elements,
    fonts = fonts
  )
}

# The manifest's format version. "1" hashed the data with `.data_hash()`,
# hidden columns included; "2" hashes the user's columns with
# `.manifest_data_hash()`.
.MANIFEST_VERSION <- "2"

# A content hash of a data frame's column names, columns and row names that
# does not depend on the order of the frame's attributes. Adding a hidden
# column and taking it away again (`.user_columns()`) leaves the same data
# with its attributes in another order, which `rlang::hash()` of the frame
# itself would tell apart. Strings are hashed in UTF-8, whatever their
# declared encoding. Row names count only when they are names (as
# mtcars' are); integer row names, automatic or left by a subset, hash as the
# row count.
.manifest_data_hash <- function(df) {
  if (is.null(df) || !nrow(df)) {
    return("empty")
  }
  rn <- attr(df, "row.names")
  if (!is.character(rn)) {
    rn <- nrow(df)
  }
  # text hashes as UTF-8, so a latin1 copy of the same strings matches
  utf8 <- function(x) {
    if (is.character(x)) {
      x[] <- enc2utf8(x)
    } else if (is.factor(x)) {
      levels(x) <- enc2utf8(levels(x))
    }
    x
  }
  cols <- lapply(unname(as.list(df)), utf8)
  rlang::hash(list(enc2utf8(names(df)), cols, utf8(rn)))
}

# Font paths recorded in a (round-tripped) manifest, whichever JSON shape they
# came back in: a list of `{path,...}` records (fromJSON simplifyDataFrame=FALSE)
# or a columnar `list(path = c(...))`. Empty character vector when none.
.manifest_font_paths <- function(fonts) {
  if (is.null(fonts) || !length(fonts)) {
    return(character(0))
  }
  if (!is.null(fonts$path)) {
    return(as.character(fonts$path))
  }
  as.character(unlist(lapply(fonts, function(r) r$path %||% NA_character_)))
}

#' Verify a rendered figure against its data
#'
#' `plot_verify()` extracts the manifest embedded in an SVG written with
#' [plot_svg()]`(manifest = TRUE)` and recomputes the data fingerprint from
#' `data`, reporting whether the figure still matches the data it was drawn from
#' — a lightweight, self-contained reproducibility check.
#'
#' A font mismatch is reported as a **distinct outcome** from a data mismatch:
#' `data_ok` is whether the data still hashes the same, `fonts_ok` whether every
#' font the figure was drawn with is still present on this machine, and `ok`
#' their conjunction. A pixel difference with `data_ok = TRUE` but
#' `fonts_ok = FALSE` is the font stack, not your data — a different cause with a
#' different fix (install/register the font) than a data change.
#'
#' A manifest written by an older vellumplot (format `"1"`) is checked with the
#' data hash it was written with, so stored figures still verify.
#'
#' @param svg An SVG string (from [plot_svg()]) or a path to an `.svg` file.
#' @param data The data frame to check the figure against.
#' @return A list with `ok` (data *and* fonts match), `data_ok`, `expected` /
#'   `actual` (the embedded vs recomputed data hash), `fonts_ok`, and
#'   `fonts_missing` (the recorded font paths absent on this machine). Errors if
#'   the SVG carries no manifest.
#' @seealso [plot_manifest()], [plot_svg()]
#' @examplesIf requireNamespace("jsonlite", quietly = TRUE)
#' svg <- plot_svg(vplot(mtcars) |> mark_point(x = wt, y = mpg), manifest = TRUE)
#' plot_verify(svg, mtcars)$ok
#' @export
plot_verify <- function(svg, data) {
  .need_pkg("jsonlite", "plot_verify()")
  if (length(svg) == 1 && !grepl("<svg", svg) && file.exists(svg)) {
    svg <- paste(readLines(svg, warn = FALSE), collapse = "\n")
  }
  # Non-greedy match up to the first comment terminator, so a payload can't be
  # over-matched across other comments.
  m <- regmatches(
    svg,
    regexpr("vellumplot-manifest:\\s*(.+?)\\s*-->", svg, perl = TRUE)
  )
  if (!length(m)) {
    cli::cli_abort(c(
      "No vellumplot manifest found in the SVG.",
      "i" = "Write it with {.code plot_svg(x, manifest = TRUE)}."
    ))
  }
  payload <- trimws(sub(
    ".*vellumplot-manifest:\\s*(.+?)\\s*-->.*",
    "\\1",
    m,
    perl = TRUE
  ))
  # Current form is base64; the legacy form embedded raw JSON (starts with `{`).
  json <- if (startsWith(payload, "{")) {
    payload
  } else {
    rawToChar(jsonlite::base64_dec(payload))
  }
  manifest <- jsonlite::fromJSON(
    json,
    simplifyVector = TRUE,
    simplifyDataFrame = FALSE
  )
  expected <- manifest$data$hash
  # a manifest written before the data hash ignored attribute order keeps
  # the hash it was written with, so stored figures still verify
  version <- as.character(manifest$version %||% "1")
  actual <- if (version %in% c("1", "")) {
    .data_hash(data)
  } else {
    .manifest_data_hash(data)
  }
  data_ok <- identical(expected, actual)
  # Fonts: a distinct cause. A recorded face absent here means the figure cannot
  # reproduce pixel-for-pixel on this machine even if the data is identical.
  font_paths <- .manifest_font_paths(manifest$fonts)
  fonts_missing <- font_paths[!file.exists(font_paths)]
  fonts_ok <- length(fonts_missing) == 0L
  list(
    ok = data_ok && fonts_ok,
    data_ok = data_ok,
    expected = expected,
    actual = actual,
    fonts_ok = fonts_ok,
    fonts_missing = fonts_missing
  )
}

#' A widget-ready provenance payload (click-to-source)
#'
#' `provenance_payload()` returns a JSON-serializable structure mapping each
#' rendered element's stable id (`data-vellum-id`, the join key an SVG / widget
#' carries) to the source data rows that produced it — the enabler for a host
#' (e.g. vellumwidget) to answer "which rows made this element?" on click,
#' without re-running the grammar. With `values = TRUE` the referenced data rows
#' are inlined so the host can display them directly.
#'
#' Row indices are 1-based and refer to the table named by the element's
#' `source`: `"plot"` for the plot's data, or `"layer:<i>"` for the data passed
#' to layer `i`'s own `data =` argument. In a faceted plot they are rows of that
#' whole table, not of the panel's subset.
#'
#' @param x A [PlotSpec] or composition.
#' @param values If `TRUE`, inline the source data rows (row-wise records) so the
#'   host needs no separate data access. Default `FALSE` (ids + row indices only).
#' @return A list with
#'   \describe{
#'     \item{`fields`}{the plot data's column names.}
#'     \item{`elements`}{a list of `list(id, rows, source)` records, one per
#'       drawn grob (`id` is its `data-vellum-id`). A grob whose elements map
#'       to rows of their own (see [plot_provenance()]) also carries
#'       `n_elements`, `element_rows` (their source rows in drawing order;
#'       absent when they are `rows`), and `element_offsets` (0-based,
#'       `n_elements + 1` of them) when an element draws other than exactly
#'       one row: element `i` draws rows `element_offsets[i] + 1` to
#'       `element_offsets[i + 1]`. Without `element_offsets`, element `i`
#'       draws row `i`. `source_keys = TRUE` marks a grob whose keys exist
#'       only for click-to-source (see [plot_provenance()]).}
#'     \item{`sources`}{for a [PlotSpec], one record per table an element's rows
#'       refer to, named by `source`: `list(fields)`, plus `data` (row-wise
#'       records) when `values = TRUE`.}
#'     \item{`data`}{when `values = TRUE`, row-wise records of the plot's data
#'       (the `"plot"` source, kept at the top level for existing hosts).}
#'   }
#' @seealso [provenance_join()], [plot_provenance()]
#' @examples
#' p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
#' pl <- provenance_payload(p)
#' pl$elements[[1]]$id
#' pl$elements[[1]]$source
#' @export
provenance_payload <- function(x, values = FALSE) {
  provenance_payload_from_scene(x, vellum::as_vellum_scene(x), values)
}

#' Provenance payload from a compiled scene
#'
#' `provenance_payload_from_scene()` is [provenance_payload()] for a plot
#' already compiled: a host that has compiled `x` (vellumwidget, which draws
#' the scene) passes that scene rather than have the plot compiled again.
#'
#' @param x A [PlotSpec] or composition.
#' @param scene `vellum::as_vellum_scene(x)`, the scene `x` compiles to.
#' @inheritParams provenance_payload
#' @return As [provenance_payload()].
#' @keywords internal
#' @export
provenance_payload_from_scene <- function(x, scene, values = FALSE) {
  # anything but a scene has no provenance, and would give no elements
  # without a word
  if (!inherits(scene, "vellum::vellum_scene")) {
    cli::cli_abort(
      c(
        "{.arg scene} must be a vellum scene, not {.obj_type_friendly {scene}}.",
        i = "Compile it with {.code vellum::as_vellum_scene(x)}."
      )
    )
  }
  prov <- attr(scene, "vellumplot_provenance") %||% list()
  is_plot <- S7::S7_inherits(x, PlotSpec)
  data <- if (is_plot) .user_columns(x@data) else NULL
  elements <- lapply(prov, function(p) {
    rec <- list(
      id = p$id,
      rows = as.integer(p$rows %||% integer(0)),
      source = p$source %||% NA_character_
    )
    if (!is.null(p$n_elements)) {
      rec$n_elements <- as.integer(p$n_elements)
      if (!is.null(p$element_rows)) {
        rec$element_rows <- as.integer(p$element_rows)
      }
      if (!is.null(p$element_offsets)) {
        rec$element_offsets <- as.integer(p$element_offsets)
      }
    }
    if (isTRUE(p$source_keys)) {
      rec$source_keys <- TRUE
    }
    rec
  })
  out <- list(
    fields = as.list(names(data) %||% character(0)),
    elements = elements
  )
  if (is_plot) {
    used <- unique(vapply(elements, function(e) e$source, character(1)))
    used <- used[!is.na(used)]
    sources <- list()
    # the plot's records, built once for both `sources$plot` and `data`
    plot_records <- NULL
    if (isTRUE(values) && !is.null(data)) {
      plot_records <- .row_records(data)
    }
    for (nm in used) {
      tbl <- if (identical(nm, "plot")) {
        data
      } else {
        .user_columns(.provenance_source_table(x, nm))
      }
      if (is.null(tbl)) {
        next
      }
      rec <- list(fields = as.list(names(tbl)))
      if (isTRUE(values)) {
        rec$data <- if (identical(nm, "plot")) {
          plot_records
        } else {
          .row_records(tbl)
        }
      }
      sources[[nm]] <- rec
    }
    out$sources <- sources
    if (!is.null(plot_records)) {
      out$data <- plot_records
    }
  }
  out
}

# The table a provenance `source` name refers to: the plot's data ("plot") or a
# layer's own `data =` ("layer:<i>", `i` indexing `x@layers`). NULL when absent.
.provenance_source_table <- function(x, name) {
  if (identical(name, "plot")) {
    return(x@data)
  }
  i <- suppressWarnings(as.integer(sub("^layer:", "", name)))
  if (is.na(i) || i < 1L || i > length(x@layers)) {
    return(NULL)
  }
  x@layers[[i]]@data
}

# A data frame as row-wise records (one named list per row).
.row_records <- function(df) {
  # Slicing each column is what `df[i, ]` does per row, without building a
  # one-row data frame for every row. A matrix column gives its row `i`.
  cols <- as.list(df)
  if (any(vapply(cols, function(col) length(dim(col)) == 2L, NA))) {
    return(lapply(seq_len(nrow(df)), function(i) {
      as.list(df[i, , drop = FALSE])
    }))
  }
  lapply(seq_len(nrow(df)), function(i) lapply(cols, `[`, i))
}

# The manifest as a single-line HTML/XML comment for embedding in an SVG. The
# JSON is base64-encoded so a column name containing `--` (or `>`) can never
# corrupt the enclosing comment; `plot_verify()` decodes it (and still reads the
# legacy raw-JSON form).
.manifest_comment <- function(x, scene = NULL) {
  .need_pkg("jsonlite", "plot_svg(manifest = TRUE)")
  json <- jsonlite::toJSON(
    .plot_manifest(x, scene),
    auto_unbox = TRUE,
    null = "null"
  )
  enc <- gsub("\\s", "", jsonlite::base64_enc(json))
  paste0("<!-- vellumplot-manifest: ", enc, " -->")
}
