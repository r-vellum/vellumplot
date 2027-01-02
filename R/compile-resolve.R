#' @include classes.R
NULL

# Infer a channel's variable type from its resolved values.
.infer_type <- function(v) {
  if (is.numeric(v)) "quantitative" else "nominal"
}

# Numbers drawn as categories (a numeric column under `scale_x_discrete()`):
# their text, which the trained scale orders numerically (`.cat_levels()`),
# with a missing value kept missing.
.as_discrete_numbers <- function(v) {
  out <- as.character(v)
  out[is.na(v)] <- NA_character_
  out
}

# The prefix of the hidden data columns `.materialise_mappings()` adds.
.MAPPING_COL <- "..vellumplot_mapping_"

# Each layer's mappings evaluated once on the layer's whole data, before the
# data is split into facet panels or animation states. ggplot2 evaluates
# aesthetics on the whole layer data (`compute_aesthetics()`), and gganimate
# splits its states after that, so `y = mpg - mean(mpg)` centres on the mean
# of every row and `color = cut(hp, 3)` cuts the whole range into one set of
# bins, whichever panel or state a row lands in. The stats still run per panel,
# on the already evaluated values.
#
# A mapping that yields one value per row is kept as a hidden column of the
# layer's data (or the plot's, for a layer without its own), so it is subset
# with the rows; one that yields a single value is kept as that value. Either
# way the quosure gets a `vp_pre` attribute that `.eval_mapping()` reads in
# place of evaluating it again; its expression is unchanged, so titles and
# serialisation still read the mapping as written. A one-column matrix (what
# `scale()` returns) is taken as its column. An injected vector
# (`y = !!mtcars$mpg`) is evaluated like any other mapping, so it too is
# split with the rows. Left as they are: bare columns and single constants
# (row-wise already), `after_stat()` mappings
# (evaluated on the stat's output), mappings already evaluated, and any whose
# evaluation fails (they are evaluated on each subset, as before, where the
# error is reported in context). A mapping of any other length aborts, as in
# ggplot2: recycled over a panel's rows it would draw wrong values silently.
.materialise_mappings <- function(spec) {
  if (!S7::S7_inherits(spec, PlotSpec) || !length(spec@layers)) {
    return(spec)
  }
  plot_cols <- list()
  changed <- FALSE
  layers <- spec@layers
  for (i in seq_along(layers)) {
    layer <- layers[[i]]
    own <- !is.null(layer@data)
    data <- if (own) layer@data else spec@data
    if (!is.data.frame(data) || !nrow(data)) {
      next
    }
    n <- nrow(data)
    # the per-row values, by hidden column name
    cols <- new.env(parent = emptyenv())
    # the mappings whose length is neither 1 nor the row count
    bad <- new.env(parent = emptyenv())
    pre <- function(q, key, label = key) {
      if (
        !rlang::is_quosure(q) ||
          !is.null(attr(q, "vp_pre", exact = TRUE)) ||
          !is.null(.after_stat_inner(q))
      ) {
        return(q)
      }
      e <- rlang::quo_get_expr(q)
      if (is.symbol(e) || (is.atomic(e) && length(e) <= 1L)) {
        return(q)
      }
      v <- tryCatch(rlang::eval_tidy(q, data = data), error = function(e) NULL)
      if (is.matrix(v) && ncol(v) == 1L) {
        v <- v[, 1L]
      }
      v <- .posixct_of(v)
      if (is.null(v) || !is.null(dim(v))) {
        return(q)
      }
      if (length(v) == n) {
        col <- paste0(.MAPPING_COL, i, "_", key)
        assign(col, v, envir = cols)
        attr(q, "vp_pre") <- list(col = col)
      } else if (length(v) == 1L) {
        attr(q, "vp_pre") <- list(value = v)
      } else if (
        !(.mark_has(layer@mark, "reference_line") && !length(all.vars(e)))
      ) {
        assign(label, length(v), envir = bad)
      }
      q
    }
    enc <- layer@encoding
    for (nm in names(enc)) {
      ch <- enc[[nm]]
      if (isTRUE(ch@after)) {
        next
      }
      ch@expr <- pre(ch@expr, nm)
      if (!is.null(ch@condition$if_false)) {
        cnd <- ch@condition
        cnd$if_false <- pre(
          cnd$if_false,
          paste0(nm, "_if_false"),
          paste0(nm, " (condition() if_false)")
        )
        ch@condition <- cnd
      }
      enc[[nm]] <- ch
    }
    inter <- layer@interactivity
    for (nm in names(inter)) {
      inter[[nm]] <- pre(inter[[nm]], paste0("interactivity_", nm), nm)
    }
    .check_mapping_lengths(bad, n, i, layer@mark)
    if (
      !identical(enc, layer@encoding) || !identical(inter, layer@interactivity)
    ) {
      changed <- TRUE
      layer@encoding <- enc
      layer@interactivity <- inter
    }
    cols <- mget(sort(ls(cols, all.names = TRUE)), envir = cols)
    if (length(cols)) {
      if (own) {
        for (col in names(cols)) {
          layer@data[[col]] <- cols[[col]]
        }
      } else {
        plot_cols <- c(plot_cols, cols)
      }
    }
    layers[[i]] <- layer
  }
  if (!changed) {
    return(spec)
  }
  for (col in names(plot_cols)) {
    spec@data[[col]] <- plot_cols[[col]]
  }
  spec@layers <- layers
  spec
}

# Abort on the mappings of layer `i` (`bad`: an environment, mapping ->
# length) whose length is neither 1 nor the layer's row count `n`, with
# ggplot2's wording.
.check_mapping_lengths <- function(bad, n, i, mark) {
  bad <- mget(sort(ls(bad, all.names = TRUE)), envir = bad)
  if (!length(bad)) {
    return(invisible())
  }
  what <- sprintf("`%s` (length %d)", names(bad), unlist(bad))
  cli::cli_abort(
    c(
      "Aesthetics must be either length 1 or the same as the data ({n}).",
      x = "Fix the following {cli::qty(length(what))}mapping{?s} of layer {i} (a {mark} mark): {what}.",
      i = "Map a column of the data, or compute the values in the data first."
    ),
    class = "vellumplot_error_mapping_length",
    call = NULL
  )
}

# A mapping's values on `data`: the values `.materialise_mappings()` evaluated
# on the whole data (the rows of `data`, or the single value), else the
# mapping evaluated on `data` itself.
.eval_mapping <- function(q, data) {
  pre <- attr(q, "vp_pre", exact = TRUE)
  if (!is.null(pre)) {
    if (is.null(pre$col)) {
      return(pre$value)
    }
    v <- data[[pre$col]]
    if (!is.null(v)) {
      return(v)
    }
  }
  .posixct_of(rlang::eval_tidy(q, data = data))
}

# Date-times as POSIXct: a POSIXlt value (what `strptime()` and
# `as.POSIXlt()` return) is a list of fields underneath, which would train a
# discrete scale labelled by its text; as POSIXct, in its own time zone, it
# trains a date-time scale. Anything else is returned as it is.
.posixct_of <- function(v) {
  if (inherits(v, "POSIXlt")) as.POSIXct(v) else v
}

# Evaluate one layer's stage-1 (data) channel expressions against the data.
# `after_stat()` channels are deferred (kept as quosures in `after`) and
# evaluated later against the stat output. Returns the resolved values, types,
# the deferred after-channels, and the layer's stat/position config. `ctx` is
# the plot's resolve context (`.resolve_ctx()`), NULL for a layer outside a
# plot.
.resolve_layer <- function(layer, data, ctx) {
  values <- list()
  types <- list()
  after <- list()
  conditions <- list()
  # numeric positions drawn as categories
  as_disc <- ctx$discrete_pos
  disc_numbers <- character(0)
  for (nm in names(layer@encoding)) {
    ch <- layer@encoding[[nm]]
    if (isTRUE(ch@after)) {
      after[[nm]] <- ch@expr
      next
    }
    # An ordinary channel evaluates its `expr`; a `condition()` channel's `expr`
    # already *is* the `if_true` branch (set at split), so this resolves + trains
    # transparently. The condition's selection + `if_false` (a constant, or a
    # per-row column) are then recorded for the interactive host.
    # A constant `if_true` is a setting (the layer param holds it): it gets no
    # values, so it trains no scale and draws no legend.
    if (!.cond_constant(ch, nm)) {
      v <- .eval_mapping(ch@expr, data)
      if (nm %in% as_disc && is.numeric(v)) {
        v <- .as_discrete_numbers(v)
        disc_numbers <- c(disc_numbers, nm)
      }
      values[[nm]] <- v
      types[[nm]] <- if (nzchar(ch@type)) ch@type else .infer_type(v)
    }
    if (!is.null(ch@condition)) {
      cnd <- ch@condition
      if_false <- if (!is.null(cnd$if_false)) {
        .eval_mapping(cnd$if_false, data)
      } else {
        NULL
      }
      conditions[[nm]] <- list(
        selection = cnd$selection,
        if_false = if_false,
        empty = cnd$empty
      )
    }
  }
  n <- if (length(values)) max(lengths(values)) else nrow(data)

  # The mark's own resolve step (the mark registry's `resolve`): an sf layer
  # decomposes its geometry, a layout mark computes its layout, a datashade
  # layer keeps its full point cloud aside, ... Each may change the values,
  # types and row count, and add its own resolved fields.
  r <- list(values = values, types = types, n = n)
  hook <- .mark_fn(.mark_spec(layer@mark), "resolve")
  if (!is.null(hook)) {
    r <- hook(r, layer, data)
  }
  values <- r$values
  types <- r$types
  n <- r$n

  # Graph identity (inert): lets an interactive host relate nodes to edges for
  # neighbour highlighting. Node marks key by vertex `name`; edge marks carry
  # their two endpoint node `name`s as source/target plus a stable per-edge key
  # (endpoint pair + per-edge row index, joined with a unit separator so
  # parallel/reciprocal edges stay distinct and adjacent fields cannot run
  # together). Pure data -- NOT keyed here (untouched by `.resolve_interactivity`);
  # the emitter attaches it only when the plot is interactive, so the static
  # render stays byte-identical.
  # a nudge given one per row reads its rows' values from the hidden column
  # it was stored in (`.tie_row_nudges()`), so it follows them through every
  # subset of the data: a facet panel, an animation state, a page
  for (nm in c("nudge_x", "nudge_y")) {
    col <- layer@params[[paste0(nm, "_col")]]
    if (is.character(col) && is.null(values[[nm]]) && is.numeric(data[[col]])) {
      values[[nm]] <- data[[col]]
    }
    # and so does a `position_nudge()` shift given one per row
    # (`.tie_position_nudges()`)
    col <- layer@stat_params[[paste0(nm, "_col")]]
    if (is.character(col) && is.numeric(data[[col]])) {
      values[[paste0(".position_", nm)]] <- data[[col]]
    }
  }

  graph_identity <- NULL
  graph <- .mark_spec(layer@mark)$graph
  if (identical(graph, "nodes") && !is.null(data$name)) {
    graph_identity <- list(kind = "nodes", key = as.character(data$name))
  } else if (
    !is.null(graph) && graph %in% c("edges", "flow") && !is.null(data$from)
  ) {
    # A flow map's branches key by the edge they carry.
    frm <- as.character(data$from)
    to <- as.character(data$to)
    graph_identity <- list(
      kind = graph,
      key = paste(frm, to, seq_along(frm), sep = .EDGE_KEY_SEP),
      source = frm,
      target = to
    )
  }

  list(
    mark = layer@mark,
    constructor = layer@constructor,
    values = values,
    types = types,
    # channels whose numbers became categories, for the axis labeller
    discrete_numbers = disc_numbers,
    after = after,
    params = layer@params,
    n = n,
    sf = r$sf,
    sankey = r$sankey,
    hierarchy = r$hierarchy,
    hier_fill_mode = r$hier_fill_mode,
    chord = r$chord,
    ds = r$ds,
    graph_identity = graph_identity,
    stat = layer@stat,
    stat_params = layer@stat_params,
    position = layer@position,
    blend = layer@blend,
    effects = layer@effects,
    sketch = layer@sketch,
    clip = layer@clip, # per-layer clip (clip_layer()) | NULL
    annotation = layer@annotation, # from annotate(): no plot-level default keys

    # Per-row interactivity (NULL when none declared): a data key + optional
    # tooltip / hover-group, evaluated against the raw layer data. Kept out of
    # `values` so it is never scale-trained. Aligns to the drawn elements when the
    # mark is `stat = "identity"` (row-preserving); a length guard at emit time
    # drops it for aggregating stats where rows no longer map 1:1.
    meta = .resolve_interactivity(layer@interactivity, data),
    # Per-aesthetic conditional encodings (from `condition()`): selection name +
    # `if_false` + `empty`, keyed by aesthetic. Empty when the layer declares
    # none. Drives the per-element `cond` membership tags at emit and the
    # plot-level interaction block; inert on a static render.
    conditions = conditions
  )
}

# The per-mark resolve steps (the mark registry's `resolve`). Each takes `r`,
# the layer's resolved `values`, `types` and row count `n`, with the layer and
# its data, and returns them, changed, with any resolved fields of its own.

# An sf layer draws from its geometry column, not from x/y encodings. Decompose
# each feature's geometry into drawing primitives, and synthesise x/y values
# from the bounding box so the existing position-training path derives the
# panel domain (unioned across layers) from the projected extent. `n` stays the
# feature count -- style vectors recycle over features, geometry reads `sf`.
.resolve_sf <- function(r, layer, data) {
  values <- r$values
  types <- r$types
  n <- r$n
  if (!.is_sf(data)) {
    cli::cli_abort("{.fn mark_sf} requires an {.cls sf} data frame.")
  }
  sfc <- data[[.sf_geom_col(data)]]
  sf <- lapply(sfc, .sf_decompose)
  bb <- .sf_bbox(sf)
  values$x <- c(bb[1], bb[2])
  values$y <- c(bb[3], bb[4])
  types$x <- types$y <- "quantitative"
  n <- length(sf)
  list(values = values, types = types, n = n, sf = sf)
}

# An sf-label layer draws one text label at each feature's interior point. The
# geometry has already been reprojected to the target CRS (`.project_sf_data`),
# so the interior points come out in the same projected space as `mark_sf`'s
# rings -- position training then unions them into the same panel extent, and
# the text emitter maps them through the shared scales. `st_point_on_surface()`
# is guaranteed to fall inside each (multi)polygon (unlike a centroid), which is
# what a label wants. The `label`/`color`/`size` encodings resolved above.
.resolve_sf_label <- function(r, layer, data) {
  values <- r$values
  types <- r$types
  n <- r$n
  .need_pkg("sf", "mark_sf_label()")
  if (!.is_sf(data)) {
    cli::cli_abort("{.fn mark_sf_label} requires an {.cls sf} data frame.")
  }
  geom <- sf::st_geometry(data)
  # An empty geometry has no interior point (st_point_on_surface -> POINT EMPTY
  # -> NA coordinates); drop those features so a label is never placed at NA.
  # Subset the resolved encodings (label/colour/size, length = feature count) to
  # match, keeping every label aligned with its point.
  keep <- !sf::st_is_empty(geom)
  xy <- sf::st_coordinates(suppressWarnings(sf::st_point_on_surface(geom[
    keep
  ])))
  if (!all(keep)) {
    nf <- length(geom)
    values <- lapply(values, function(v) {
      if (length(v) == nf) v[keep] else v
    })
  }
  values$x <- as.numeric(xy[, "X"])
  values$y <- as.numeric(xy[, "Y"])
  types$x <- types$y <- "quantitative"
  n <- sum(keep)
  list(values = values, types = types, n = n)
}

# A sankey layer draws a flow diagram, not x/y points: compute the layout from
# the `from`/`to`/`value` channels into native [0, 1] coordinates (see
# `.sankey_layout`), then synthesise the panel extent so position training gets
# a domain (mirrors the sf path). Geometry is read from `sankey` by the emitter.
.resolve_sankey <- function(r, layer, data) {
  values <- r$values
  types <- r$types
  n <- r$n
  if (is.null(values$from) || is.null(values$to) || is.null(values$value)) {
    cli::cli_abort(
      "{.fn vsankey} needs {.arg from}, {.arg to}, and {.arg value}."
    )
  }
  sankey <- .sankey_layout(
    values$from,
    values$to,
    values$value,
    node_width = layer@params$node_width %||% .SANKEY_NODE_WIDTH,
    node_gap = layer@params$node_gap %||% .SANKEY_NODE_GAP,
    flow_color = layer@params$flow_color %||% "source"
  )
  # Nodes/ribbons live in [0, 1]; when node labels are drawn, widen the x
  # domain so the outer-column labels (left of the source column, right of the
  # terminal column) fall inside the panel instead of clipping at its edge.
  xmargin <- if (isTRUE(layer@params$label)) .SANKEY_LABEL_MARGIN else 0
  values$x <- c(-xmargin, 1 + xmargin)
  values$y <- c(0, 1)
  types$x <- types$y <- "quantitative"
  n <- nrow(sankey$nodes)
  list(values = values, types = types, n = n, sankey = sankey)
}

# A venn layer draws an abstract set diagram in npc; its geometry is
# precomputed on the layer (`params$venn`). Just synthesise the unit [0, 1]
# panel extent (drawn square by the fixed coord) so position training has a
# domain -- like the other layout marks above.
.resolve_venn <- function(r, layer, data) {
  values <- r$values
  types <- r$types
  n <- r$n
  values$x <- c(0, 1)
  values$y <- c(0, 1)
  types$x <- types$y <- "quantitative"
  n <- 1L
  list(values = values, types = types, n = n)
}

# A waffle layer draws a grid of cells in npc, one row per cell, coloured by the
# mapped `fill` (so a discrete legend trains). Synthesise the unit [0, 1] extent
# for position training but keep `n` (the cell count) and the per-cell fill.
.resolve_waffle <- function(r, layer, data) {
  values <- r$values
  types <- r$types
  n <- r$n
  values$x <- c(0, 1)
  values$y <- c(0, 1)
  types$x <- types$y <- "quantitative"
  list(values = values, types = types, n = n)
}

# A hierarchy layer (sunburst / icicle / treemap / circlepack) draws a
# space-filling tree: compute the layout from the `id`/`parent`/`value`
# channels (see `.hierarchy_layout`) and synthesise the centred [-1, 1] extent
# so the aspect-locked square panel holds it.
.resolve_hierarchy <- function(r, layer, data) {
  values <- r$values
  types <- r$types
  n <- r$n
  if (is.null(values$id) || is.null(values$parent) || is.null(values$value)) {
    cli::cli_abort(
      "{.fn vhierarchy} needs {.arg id}, {.arg parent}, and {.arg value}."
    )
  }
  hierarchy <- .hierarchy_layout(
    values$id,
    values$parent,
    values$value,
    type = layer@params$type %||% "sunburst",
    inner_radius = layer@params$inner_radius %||% 0,
    flow = layer@params$flow %||% "down"
  )
  # Fill is a normal discrete/continuous scale. Unmapped, colour by the depth-1
  # branch (a factor whose levels are the branches in input order, so the
  # default palette matches the historical look) and let the emitter lighten by
  # depth. Mapped, realign the node column to the layout's (depth-sorted) rows
  # and train it as given; the emitter uses it verbatim (no depth fade).
  if (is.null(values$fill)) {
    values$fill <- factor(
      hierarchy$branch,
      levels = attr(hierarchy, "branch_levels")
    )
    types$fill <- "nominal"
    hier_fill_mode <- "branch"
  } else {
    values$fill <- values$fill[hierarchy$.node]
    hier_fill_mode <- "mapped"
  }
  values$x <- c(-1, 1)
  values$y <- c(-1, 1)
  types$x <- types$y <- "quantitative"
  n <- nrow(hierarchy)
  list(
    values = values,
    types = types,
    n = n,
    hierarchy = hierarchy,
    hier_fill_mode = hier_fill_mode
  )
}

# A chord layer wraps a flow list onto a circle: sectors + ribbons computed
# from the `from`/`to`/`value` channels (see `.chord_layout`), drawn in the
# aspect-locked square panel. The ring is at native radius 1; widen the extent
# so the sector labels (which radiate outward past the ring) fit inside the
# panel instead of clipping at its edge.
.resolve_chord <- function(r, layer, data) {
  values <- r$values
  types <- r$types
  n <- r$n
  if (is.null(values$from) || is.null(values$to) || is.null(values$value)) {
    cli::cli_abort(
      "{.fn vchord} needs {.arg from}, {.arg to}, and {.arg value}."
    )
  }
  chord <- .chord_layout(
    values$from,
    values$to,
    values$value,
    gap = layer@params$gap %||% 0.02,
    sort = layer@params$sort %||% "input",
    link_color = layer@params$link_color %||% "source"
  )
  ext <- .chord_extent(
    chord$sectors$node,
    isTRUE(layer@params$label %||% TRUE)
  )
  chord$ext <- ext
  values$x <- c(-ext, ext)
  values$y <- c(-ext, ext)
  types$x <- types$y <- "quantitative"
  n <- nrow(chord$sectors)
  list(values = values, types = types, n = n, chord = chord)
}

# A datashade layer aggregates its (potentially hundreds of millions of) points
# into a raster in one Rust pass. Keep the full coordinate vectors in `ds` for
# the emitter, but hand scale training only their 2-value range via `values`:
# this way the position trainer never scans -- let alone copies or concatenates
# across layers -- the full point cloud (see `.train_position_continuous`).
.resolve_datashade <- function(r, layer, data) {
  values <- r$values
  types <- r$types
  n <- r$n
  ds <- list(x = values$x, y = values$y)
  if (!is.null(values$x)) {
    values$x <- suppressWarnings(range(as.numeric(values$x), finite = TRUE))
  }
  if (!is.null(values$y)) {
    values$y <- suppressWarnings(range(as.numeric(values$y), finite = TRUE))
  }
  # Categorical (count_cat) shading: a mapped colour/fill is the aggregation
  # category. Keep the full-length vector in `ds$cat` for the emitter, but hand
  # colour training only its unique levels -- the discrete colour (or fill)
  # scale (and its legend) trains from the levels, never the full cloud.
  ch <- if (!is.null(values$color)) "color" else "fill"
  cat <- values[[ch]]
  if (!is.null(cat)) {
    ds$cat <- cat
    ds$cat_channel <- ch
    values$color <- NULL
    values$fill <- NULL
    values[[ch]] <- unique(cat)
  }
  list(values = values, types = types, n = n, ds = ds)
}

# Pie node glyphs: the wedge categories (the `cols`) train the fill scale, so
# the wedge colours get a legend and `scale_fill_*()` recolours them.
# Training reads only the levels; the emitter maps the categories itself.
.resolve_node_pie <- function(r, layer, data) {
  values <- r$values
  types <- r$types
  n <- r$n
  if (is.null(values$fill)) {
    cats <- as.character(layer@stat_params$categories)
    values$fill <- factor(cats, levels = cats)
    types$fill <- "nominal"
  }
  list(values = values, types = types, n = n)
}

# Evaluate a layer's interactivity quosures (`tooltip`/`data_id`/`hover_group`)
# per data row. Returns NULL when none are declared (so a non-interactive layer
# gains nothing). Any interactive element needs an addressable key, so
# `data_id` defaults to the row index when a tooltip/hover-group is given without
# one. Scalars recycle to the row count.
.resolve_interactivity <- function(interactivity, data) {
  if (!length(interactivity)) {
    return(NULL)
  }
  n0 <- nrow(data)
  # An `after_stat()` value (`tooltip = after_stat(count)`) describes the
  # stat's output rows, not the data's: it is kept as a quosure and evaluated
  # against the stat output (`.merge_stat()`). Until then the element
  # is interactive, with a placeholder value per data row.
  after <- list()
  for (nm in names(interactivity)) {
    inner <- .after_stat_inner(interactivity[[nm]])
    if (!is.null(inner)) {
      after[[nm]] <- inner
    }
  }
  ev <- function(nm) {
    q <- interactivity[[nm]]
    if (is.null(q)) {
      return(NULL)
    }
    if (!is.null(after[[nm]])) {
      return(rep(NA, n0))
    }
    v <- .eval_mapping(q, data)
    if (length(v) == 1L && n0 != 1L) {
      v <- rep(v, n0)
    }
    # A per-row interactive value must align 1:1 with the data; a wrong-length
    # vector would silently misalign the element keys/metadata.
    if (length(v) != n0) {
      cli::cli_abort(c(
        "Interactive {.arg {nm}} must be length 1 or {n0} (the row count).",
        i = "Got length {length(v)}."
      ))
    }
    v
  }
  tooltip <- ev("tooltip")
  data_id <- ev("data_id")
  hover_group <- ev("hover_group")
  hover_color <- ev("hover_color")
  selected_color <- ev("selected_color")
  href <- ev("href")
  # Any declaration makes the element interactive; an interactive element needs
  # an addressable key, so default data_id to the row index when it is absent.
  present <- !is.null(tooltip) ||
    !is.null(hover_group) ||
    !is.null(hover_color) ||
    !is.null(selected_color) ||
    !is.null(href)
  # The row positions are a placeholder: `.compile_marks()` replaces a default
  # key with the panel/layer/row key from `.default_keys()`.
  default_id <- is.null(data_id) && present
  if (default_id) {
    data_id <- as.character(seq_len(n0))
  }
  if (is.null(data_id) && !present) {
    return(NULL)
  }
  list(
    data_id = if (!is.null(data_id)) .key_text(data_id) else NULL,
    tooltip = tooltip,
    hover_group = hover_group,
    hover_color = hover_color,
    selected_color = selected_color,
    href = if (!is.null(href)) as.character(href),
    n = n0,
    # no `data_id` declared: the key is a default (see `.default_keys()`)
    default_id = default_id,
    after = if (length(after)) after
  )
}

# The expression inside an `after_stat()` quosure, as a quosure in the same
# environment, or NULL when `q` is not an `after_stat()` call.
.after_stat_inner <- function(q) {
  e <- rlang::quo_get_expr(q)
  if (is.call(e) && identical(rlang::call_name(e), "after_stat")) {
    rlang::new_quosure(e[[2]], rlang::quo_get_env(q))
  }
}

# Resolve every layer of a spec against a given data frame (a facet panel's
# subset, or the whole data): evaluate channels, apply the stat, then apply the
# pre-train part of the position adjustment (stack/fill). A layer with its own
# `data` resolves against that instead (per-panel subsetting is handled upstream
# in `.build_panels`; this path is the non-faceted / fallback case).
.resolve_on <- function(spec, data) {
  # A point selection with `fields`/`group_by` (from select_point()) groups
  # elements sharing those column values — which is exactly what `hover_group`
  # already does. Compute the per-row group value here (spec + data both in
  # scope) so a host links the whole group on hover/click via the existing
  # hover-group machinery; the emitter (`.compile_marks`) sets it as the element
  # hover_group when the layer doesn't declare one. v1 uses the first such
  # selection whose columns are all present.
  fsel <- Filter(
    function(s) {
      S7::S7_inherits(s, SelectionSpec) && length(s@fields) > 0L
    },
    spec@selections
  )
  # the ranges the bin stats lay their breaks over, and the bins a count on
  # a binned scale counts in, trained before the stats as the compile trains
  # them (over the whole data: `spec@data`, the only data this is given)
  ranges <- .frozen_bin_range(spec)
  lapply(spec@layers, function(layer) {
    ld <- layer@data %||% data
    trans <- .stat_trans(spec)
    res <- .apply_position(
      # no resolve context: the Vega-Lite export reads the layers' own
      # values, numbers on a discrete axis included, which Vega-Lite orders
      # itself
      .apply_stat(
        .resolve_layer(layer, ld, NULL),
        trans = trans,
        range = ranges
      ),
      trans = trans
    )
    res$selgroup <- .realign_row_value(
      .selection_group_values(fsel, ld),
      res$stat_map
    )
    res
  })
}

# The per-row group key for the first fields-selection whose columns are all in
# `data` (the fields joined with a unit separator). NULL when none applies.
.selection_group_values <- function(fsel, data) {
  for (s in fsel) {
    if (all(s@fields %in% names(data))) {
      parts <- lapply(s@fields, function(col) as.character(data[[col]]))
      return(do.call(paste, c(parts, sep = "")))
    }
  }
  NULL
}

# Resolve every layer of a spec against its full data.
.resolve_layers <- function(spec) .resolve_on(spec, spec@data)

# Keys as text, by the rule vellum writes a grob's keys with (it exports no
# helper for it): a whole double below 2^53, where every whole number is
# exact, in full, so `1e5` is "100000" like its neighbour 100001 where
# `as.character()` gives "1e+05"; any other key by `as.character()` (15
# significant digits for a fraction, "NaN", "Inf", NA).
.key_text <- function(key) {
  out <- as.character(key)
  if (is.double(key)) {
    w <- is.finite(key) & key == trunc(key) & abs(key) < 2^53
    out[w] <- sprintf("%.0f", key[w] + 0)
  }
  out
}

# Does layer `L` draw with `.fill_and_outline()` semantics? A dot plot is a
# point layer whose dots are filled shapes.
.fills_and_outlines <- function(L) {
  .mark_has(L$mark, "fill_outline") ||
    (identical(L$mark, "point") && identical(L$stat, "dotplot"))
}

# A constant plain-colour `fill` param of `L` (not a gradient/pattern paint), or
# NULL. `fill = NA` is `NA_character_`: no fill, so the shape draws hollow, as
# in ggplot2.
.plain_fill_param <- function(L) {
  f <- L$params$fill
  if (.is_na_constant(f)) {
    NA_character_
  } else if (.is_string(f) && !.is_paint(f)) {
    f
  }
}

# The constant `fill` of `L` that colours its points when they have no
# `color` (`.aes_colour()`): a plain colour, or NULL. `fill = NA` gives none, so
# the points keep their default ink.
.fill_as_colour <- function(L) {
  f <- .plain_fill_param(L)
  if (!is.null(f) && !is.na(f)) f
}

# The constant half of a filled mark's legend key when the other half is mapped
# (ggplot2 draws both into the key): `list(col = )` -- a constant outline around
# swatches coloured by a mapped `fill` -- or `list(fill = )` -- a constant fill
# inside outlines coloured by a mapped `color`. NULL otherwise (the swatch is
# the mapped colour alone). Read from the first filled layer mapping the scale.
.key_style_for_aes <- function(resolved, aesthetic) {
  for (L in resolved) {
    if (!aesthetic %in% names(L$values)) {
      next
    }
    if (identical(L$mark, "label")) {
      return(list(label = .key_label_style(L, aesthetic)))
    }
    if (!.fills_and_outlines(L) && !.mark_has(L$mark, "outline")) {
      next
    }
    has_fill <- !is.null(L$values$fill)
    has_col <- !is.null(L$values$color)
    if (has_fill && !has_col && .is_string(L$params$color)) {
      return(list(col = L$params$color))
    }
    if (has_col && !has_fill && !is.null(.plain_fill_param(L))) {
      return(list(fill = .plain_fill_param(L)))
    }
    return(NULL)
  }
  NULL
}

# What a label key draws from its `mark_label()` layer, as ggplot2's
# `draw_key_label()` takes the layer's constants: the box fill and text
# colour the key colour does not set, the border colour, width and line type,
# the text colour (`text_color`), the font size, the angle, padding and corner
# radius. `role` is the aesthetic the legend keys: a colour legend inks the
# text and border, a fill legend fills the box.
.key_label_style <- function(L, aesthetic) {
  p <- L$params
  scalar <- function(x) {
    if (is.numeric(x) && length(x) == 1L && is.finite(x)) x
  }
  size <- scalar(p$size)
  angle <- scalar(p$angle)
  if (identical(angle, 0)) {
    angle <- NULL
  }
  col <- p$color
  if (!.is_string(col) || .is_paint(col)) {
    col <- NULL
  }
  # the font the labels share: a constant, or a column of one value
  font <- function(what) {
    v <- L$values[[what]] %||% p[[what]]
    if (is.factor(v)) {
      v <- as.character(v)
    }
    if (length(unique(v)) == 1L && !is.na(v[1])) v[1]
  }
  list(
    role = aesthetic,
    family = font("family"),
    fontface = font("fontface"),
    fill = .plain_fill_param(L),
    col = col,
    border = p[["border_color", exact = TRUE]],
    has_border = "border_color" %in% names(p),
    text_col = p$text_color,
    lwd = p$linewidth,
    lty = p$linetype,
    size = size,
    angle = angle,
    padding = p$label_padding,
    radius = p$label_radius
  )
}

# The point shape a legend key takes from the first point layer mapping
# `aesthetic`: `list(shape =, fill =, col =, role =)`, the layer's constant
# built-in shape, whatever it is -- open or bordered, or a solid
# square, triangle, ... -- (a mapped shape keys itself; an SVG icon
# is left to the default key), its constant plain `fill` and `color` (a
# bordered shape's fill and outline), and `role` "fill" when `aesthetic` is
# the fill (the key colour then fills the shape). A constant `color` alone
# colours a size or shape legend's keys, as the points are (and a constant
# `fill` does, as it colours the points). `size` is the layer's
# constant point size, which sizes its keys as ggplot2's do. NULL when
# the layer sets none of a shape, a colour or a size (the keys draw the default
# circle).
.key_point_for_aes <- function(resolved, aesthetic) {
  for (L in resolved) {
    # A pie's size keys are neutral discs: the wedge colours belong to the fill
    # legend, and a black disc reads as a category of its own.
    if (
      identical(aesthetic, "size") &&
        identical(L$mark, "node_pie") &&
        !is.null(L$values$size)
    ) {
      return(list(col = "grey60"))
    }
    if (
      !aesthetic %in% names(L$values) ||
        !identical(L$mark, "point") ||
        identical(L$stat, "dotplot")
    ) {
      next
    }
    sh <- if (is.null(L$values$shape)) .pch_to_shape(L$params$shape)
    if (.is_string(sh) && !.shape_parts(sh)$marker %in% .BUILTIN_SHAPES) {
      sh <- NULL
    }
    # the colour the points are drawn in: `color`, else (as `.aes_colour()`
    # falls back) a constant `fill` -- except around a bordered shape, whose
    # outline is `color` alone and whose `fill` fills it
    bordered <- .is_string(sh) && identical(.shape_parts(sh)$style, "filled")
    col <- if (.is_string(L$params$color)) {
      L$params$color
    } else if (!bordered && is.null(L$values$shape)) {
      .fill_as_colour(L)
    }
    size <- L$params$size
    if (
      !is.null(L$values$size) ||
        !is.numeric(size) ||
        length(size) != 1L ||
        !is.finite(size)
    ) {
      size <- NULL
    }
    out <- list(
      shape = if (.is_string(sh)) sh,
      fill = .plain_fill_param(L),
      col = col,
      size = size,
      role = if (identical(aesthetic, "fill")) "fill"
    )
    if (
      is.null(out$shape) &&
        is.null(L$values$shape) &&
        is.null(out$col) &&
        is.null(out$size)
    ) {
      return(NULL)
    }
    out <- Filter(Negate(is.null), out)
    return(if (length(out)) out)
  }
  NULL
}

# Whether key glyph `glyph` (`.key_glyph_for_aes()`) draws a line over
# filled layers' swatches.
.is_overlay_glyph <- function(glyph) {
  is.character(glyph) &&
    length(glyph) == 1L &&
    grepl("+line", glyph, fixed = TRUE)
}

# The opacities of a key that draws a line over filled swatches: the filled
# layers' (`.key_alpha_for_aes()`), with the line layer's own in `$line`, so
# each part of the key takes its own layer's alpha. NULL when neither sets
# one.
.key_alpha_overlay <- function(resolved, aesthetic) {
  ka <- .key_alpha_for_aes(resolved, aesthetic, "square")
  la <- .key_alpha_for_aes(resolved, aesthetic, "line")
  if (!is.null(la)) {
    ka$line <- la
  }
  ka
}

# The ink a line, line-width or alpha legend key takes from its layer,
# as ggplot2's `draw_key_path()` / `draw_key_point()` draw in the layer's
# colour: `list(col =, default =)` from the first layer mapping `aesthetic`
# that draws a point or a line key -- its constant plain `color` (`edge_color`
# on an edge layer; a point layer falls back to its constant `fill`, as its
# points do) and the built-in default its marks are drawn in, which the key
# takes through `.geom_paint()` (the theme's ink). NULL when that layer draws
# neither (a bar, an area, ...): the key keeps its neutral grey.
.key_ink_for_aes <- function(resolved, aesthetic) {
  for (L in resolved) {
    if (!aesthetic %in% names(L$values)) {
      next
    }
    glyph <- .key_glyph_for_mark(L$mark)
    if (!glyph %in% c("point", "line")) {
      return(NULL)
    }
    edge <- .mark_has(L$mark, "edge_alpha")
    col <- L$params[[if (edge) "edge_color" else "color"]]
    if (!.is_string(col) || .is_paint(col)) {
      col <- NULL
    }
    if (is.null(col) && identical(glyph, "point")) {
      col <- .fill_as_colour(L)
    }
    return(list(col = col, default = if (edge) "grey40" else "black"))
  }
  NULL
}

# The fill a filled mark draws with when its layer sets neither `fill` nor
# `color`, as its emitter passes it to `.fill_and_outline()`: the marks whose
# line-width and line-type legends key filled shapes (`.key_fill_for_aes()`).
# A crossbar keys lines: its box is drawn apart from its middle line.
.KEY_FILL_DEFAULTS <- c(
  bar = "grey35",
  rect = "grey35",
  tile = "grey20",
  polygon = "grey20",
  area = "grey20",
  ribbon = "grey20",
  hex = "grey50",
  contour_filled = "#3366bb"
)

# The filled key a line-width or line-type legend draws for filled marks, as
# ggplot2 keys them: an outlined rectangle for a bar, tile, polygon or other
# filled mark (`draw_key_polygon()`) and a dot with that outline for a dot
# plot (`draw_key_dotplot()`). `list(shape = "rect" | "dot", params =,
# default =, lwd =)`: the layer's constant `fill` and `color` (`params`),
# from which the key takes its fill and outline by the marks' own rule
# (`.filled_key_grob()`, `.fill_and_outline()`), the default fill its marks
# draw with, and its constant `linewidth` (NULL when it sets none). NULL
# when a layer mapping `aesthetic` draws a point or a line key, which the
# line key keeps, or when no filled mark of `.KEY_FILL_DEFAULTS` maps it.
.key_fill_for_aes <- function(resolved, aesthetic) {
  out <- NULL
  for (L in resolved) {
    if (!aesthetic %in% names(L$values)) {
      next
    }
    dot <- identical(L$mark, "point") && identical(L$stat, "dotplot")
    if (!dot && .key_glyph_for_mark(L$mark) %in% c("point", "line")) {
      return(NULL)
    }
    if (!is.null(out) || !(dot || L$mark %in% names(.KEY_FILL_DEFAULTS))) {
      next
    }
    lwd <- L$params$linewidth
    out <- list(
      shape = if (dot) "dot" else "rect",
      params = list(fill = L$params$fill, color = L$params$color),
      default = if (dot) "black" else .KEY_FILL_DEFAULTS[[L$mark]],
      lwd = if (is.numeric(lwd) && length(lwd) == 1L && is.finite(lwd)) lwd
    )
  }
  out
}

# The opacity a legend key takes from its layer, as ggplot2's key drawers
# (`draw_key_rect()`, `draw_key_point()`, `draw_key_path()`, ...) take the
# layer alpha. Read from the first layer mapping `aesthetic`
# that draws the scale's key glyph (`glyph`: a point layer for a point key, a
# line layer for a line key, a filled layer for a square or an outlined box):
# `list(alpha = )` for a constant `alpha` (`edge_alpha` on an edge layer),
# which the mark applies to its fill and outline alike, or `list(fill_alpha = )`
# for `mark_density()`'s default fill alpha, which leaves the outline opaque.
# NULL when that layer sets no alpha or maps one (a mapped alpha has its own
# legend), and for `mark_smooth()`, whose alpha is the band's: the fitted line,
# all its key draws, stays opaque.
.key_alpha_for_aes <- function(
  resolved,
  aesthetic,
  glyph = .key_glyph_for_aes(resolved, aesthetic)
) {
  # (a line over filled swatches, `.key_glyph_for_aes()`: the filled
  # layers' opacity, the line's in `$line`, see `.key_alpha_overlay()`)
  want <- if (glyph %in% c("point", "line", "label")) glyph else "square"
  for (L in resolved) {
    if (!aesthetic %in% names(L$values)) {
      next
    }
    if (!identical(.key_glyph_for_mark(L$mark), want)) {
      next
    }
    ch <- if (.mark_has(L$mark, "edge_alpha")) "edge_alpha" else "alpha"
    if (!is.null(L$values[[ch]]) || identical(L$mark, "smooth")) {
      return(NULL)
    }
    if (.density_default_alpha(L)) {
      return(list(fill_alpha = .DENSITY_FILL_ALPHA))
    }
    # a bundle's faint default opacity reaches its key too
    a <- L$params[[ch]] %||%
      if (identical(L$mark, "edge_bundle")) .EDGE_BUNDLE_ALPHA
    if (is.numeric(a) && length(a) == 1L && !is.na(a)) {
      return(list(alpha = a))
    }
    return(NULL)
  }
  NULL
}

# `mark_edge_bundle()`'s default opacity: bundled trunks overlap heavily, so a
# faint stroke lets their density read. Its legend key uses it too.
.EDGE_BUNDLE_ALPHA <- 0.3

# The legend key glyph a mark draws with (the mark registry's `key_glyph`): a
# filled point, a short line, a label, or a filled square swatch (the fallback
# for area/bar/tile/polygon-like marks).
.key_glyph_for_mark <- function(mark) {
  .mark_spec(mark)$key_glyph %||% "square"
}

# The key glyph for a scale, from the marks of the layers that map `aesthetic`.
# A point-drawing layer wins (the common scatter case), then a line-drawing
# layer, else the square swatch -- so a legend key matches what the plot
# actually draws (e.g. circles for a point layer, not squares). A line layer
# sharing the legend with filled ones (a bar, an area, a box plot) keys them
# all, the line over the filled layers' swatches in layer order
# ("square+line", "outline+line", "square+outline+line"), as ggplot2
# overlays the keys of every layer.
.key_glyph_for_aes <- function(resolved, aesthetic) {
  glyphs <- character(0)
  for (L in resolved) {
    if (aesthetic %in% names(L$values)) {
      glyph <- .key_glyph_for_mark(L$mark)
      # a blank layer (`expand_limits()`) draws no key
      if (identical(glyph, "blank")) {
        next
      }
      # A distribution mark whose `color` is mapped draws coloured outlines, so
      # the colour key is an outlined box. So does a filled mark (bar, tile,
      # area, ...) whose mapped `color` outlines a fill -- a constant one
      # or a mapped one, which the fill scale keys.
      outlines <- identical(aesthetic, "color") &&
        (.mark_has(L$mark, "outline") ||
          (.mark_has(L$mark, "fill_outline") &&
            (!is.null(L$values$fill) || !is.null(.plain_fill_param(L)))))
      if (outlines) {
        glyph <- "outline"
      }
      glyphs <- c(glyphs, glyph)
    }
  }
  filled <- unique(glyphs[glyphs %in% c("square", "outline")])
  if ("point" %in% glyphs) {
    "point"
  } else if ("line" %in% glyphs && length(filled)) {
    paste(c(filled, "line"), collapse = "+")
  } else if ("line" %in% glyphs) {
    "line"
  } else if (length(glyphs) && all(glyphs == "outline")) {
    "outline"
  } else if (length(glyphs) && all(glyphs == "label")) {
    "label"
  } else {
    "square"
  }
}

# The user-declared scale for an aesthetic (the last one declared), or NULL.
.scale_for <- function(spec, aesthetic) {
  for (s in rev(spec@scales)) {
    if (identical(s@aesthetic, aesthetic)) return(.labels_from_break_names(s))
  }
  NULL
}

# A continuous or binned scale whose named `breaks` come with no `labels`
# labels its ticks and keys by the names, as ggplot2 does (a break without a
# name gets an empty label); given labels win. Discrete breaks (text) are
# matched to their levels by name where they are trained instead.
.labels_from_break_names <- function(s) {
  ub <- s@breaks
  if (
    !is.null(s@labels) ||
      is.null(names(ub)) ||
      !(is.numeric(ub) || inherits(ub, c("Date", "POSIXt")))
  ) {
    return(s)
  }
  nm <- names(ub)
  nm[is.na(nm)] <- ""
  s@labels <- nm
  s
}

# Category levels for a discrete aesthetic, preserving factor level order. `x`
# may be a single vector or a list of vectors pooled across layers (or, under
# faceting, the same variable evaluated per panel). When any pooled value is a
# factor, the union of all factor levels wins, taken in first-appearance order so
# a declared factor ordering survives -- pooling one factor per panel (each
# carrying only its panel's level) must still recover every level, not just the
# first panel's. Otherwise: sorted unique character values.
#
# A missing value is never a level here, whichever branch runs; only an
# explicit NA factor level (`factor(x, exclude = NULL)`) is, at its place in
# the level order, as in ggplot2. A scale that shows missing values adds them
# as its own trailing level (ggplot2's `na.translate`): the discrete position
# trainer as an "NA" band, the colour / shape / ... trainers as an "NA" legend
# key drawn in the scale's `na_value`.
.cat_levels <- function(x) {
  vals <- if (is.list(x)) x else list(x)
  facs <- Filter(is.factor, vals)
  if (length(facs)) {
    # Union the factor levels (preserving their order), then append any categories
    # contributed only by non-factor layers. Combining with `c()` here would coerce
    # a factor to its integer codes when a sibling layer maps the same axis as a
    # character; taking levels + the extra strings keeps every real category.
    fac_levs <- unique(unlist(lapply(facs, levels), use.names = FALSE))
    others <- unique(as.character(unlist(
      lapply(Filter(Negate(is.factor), vals), as.character),
      use.names = FALSE
    )))
    others <- others[!is.na(others)]
    return(unique(c(fac_levs, others[!others %in% fac_levs])))
  }
  chr <- unique(as.character(unlist(
    lapply(vals, as.character),
    use.names = FALSE
  )))
  chr <- chr[!is.na(chr)]
  # Categories that are all numeric-looking (e.g. a numeric column drawn discretely
  # by mark_bar) order numerically, so bars run 1, 2, 10 rather than lexicographic
  # 1, 10, 2. Otherwise fall back to alphabetical order.
  num <- suppressWarnings(as.numeric(chr))
  if (length(chr) && !anyNA(num)) {
    chr[order(num)]
  } else {
    sort(chr)
  }
}

# `x` as a factor over `levels`, keeping an NA level (an explicit NA factor
# level from `.cat_levels()`) as a level: `factor()` drops NA from its levels
# unless told otherwise.
.level_factor <- function(x, levels, ordered = FALSE) {
  factor(
    x,
    levels = levels,
    ordered = ordered,
    exclude = if (anyNA(levels)) NULL else NA
  )
}

# Does any resolved layer draw bars along position axis `aes` (their lengths
# on it: y for vertical bars, x for horizontal ones), for a "count" default
# title when no layer maps that axis?
.has_bar <- function(resolved, aes = "y") {
  any(vapply(
    resolved,
    function(L) identical(L$mark, "bar") && identical(.value_axis(L), aes),
    logical(1)
  ))
}

# Marks that sit on a zero baseline, forcing position axis `aes` through 0:
# bars along their value axis (y, or x for horizontal bars), unless nudged
# along it, and areas on y.
.needs_zero <- function(resolved, aes = "y") {
  any(vapply(
    resolved,
    function(L) {
      L$mark %in%
        c("bar", "area") &&
        identical(.value_axis(L), aes) &&
        !.nudged_bar(L, aes)
    },
    logical(1)
  ))
}

# Is `L` a bar nudged along its length axis `aes`? Its base moved off zero
# with the rest of it (`.position_nudge()`), so the axis need not reach zero,
# as in ggplot2.
.nudged_bar <- function(L, aes) {
  identical(L$mark, "bar") &&
    identical(L$position, "nudge") &&
    isTRUE(any(
      (L$nudge_applied[[aes]] %||%
        L$stat_params[[paste0("nudge_", aes)]] %||%
        0) !=
        0
    ))
}

# The position axis a bar or area layer's lengths run along: x for a
# horizontal bar (`.bar_horizontal()`) or density (`.flips_xy()`), else y.
.value_axis <- function(L) {
  if (.bar_horizontal(L) || (identical(L$mark, "area") && .flips_xy(L))) {
    "x"
  } else {
    "y"
  }
}


# Pool the resolved values of an aesthetic across all layers that map it. For
# position channels this is x or y; returns NULL if no layer maps it.
.pool_values <- function(resolved, aesthetic) {
  vs <- lapply(resolved, function(L) L$values[[aesthetic]])
  vs <- vs[!vapply(vs, is.null, logical(1))]
  if (!length(vs)) {
    return(NULL)
  }
  vs
}
