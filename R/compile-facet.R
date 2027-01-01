#' @include classes.R facet.R coord.R compile-resolve.R compile-train.R
NULL

# A factor key from one or more faceting quosures, preserving factor level order
# for a single factor and ordering by each variable's natural type otherwise
# (numeric numerically, factor by level, character lexicographically) -- so a
# numeric facet reads 1, 2, 10 rather than the lexicographic 1, 10, 2.
#
# A missing facet value is a level of its own, labelled "NA" and placed last,
# as in ggplot2: its rows get their own trailing panel rather than vanishing.
# With several variables each one's NA sorts last within that variable.
# `na_level = FALSE` gives such a row an NA key instead (no level), for callers
# that drop it, such as the animation states.
.facet_key <- function(quos, data, na_level = TRUE) {
  vals <- lapply(quos, function(q) rlang::eval_tidy(q, data))
  .facet_key_vals(vals, na_level)
}

# `.facet_key()` on already evaluated facet values (one vector per quosure).
#
# The level order is that of the rows sorted by each variable in turn, but the
# sort and the labels are worked out once per distinct combination of values:
# each combination's first row stands for it, the representatives are
# sorted (`order()` breaks ties by position, i.e. by first row, as it would
# for all rows), and every row takes its combination's level.
.facet_key_vals <- function(vals, na_level = TRUE) {
  if (length(vals) == 1 && is.factor(vals[[1]])) {
    f <- droplevels(vals[[1]])
    if (!anyNA(f) || !na_level) {
      return(f)
    }
    chr <- as.character(f)
    chr[is.na(chr)] <- "NA"
    return(factor(chr, levels = unique(c(levels(f), "NA"))))
  }
  combo <- .combo_id(vals)
  first <- which(!duplicated(combo))
  rep_vals <- lapply(vals, function(v) v[first])
  label <- do.call(paste, c(lapply(rep_vals, .facet_chr), sep = ", "))
  if (!na_level) {
    label[Reduce(`|`, lapply(rep_vals, is.na))] <- NA_character_
  }
  # Order the combinations by each variable in turn (factors by level code,
  # everything else by its own type; `order()` puts NA last), then take the
  # level order from it.
  ord <- do.call(
    order,
    lapply(rep_vals, function(v) if (is.factor(v)) as.integer(v) else v)
  )
  lv <- unique(label[ord])
  lv <- lv[!is.na(lv)]
  codes <- match(label, lv)[combo]
  structure(codes, levels = lv, class = "factor")
}

# One integer id per distinct combination of values across the vectors in
# `vals` (all of one length), numbered in order of first appearance.
.combo_id <- function(vals) {
  id <- NULL
  for (v in vals) {
    code <- if (is.factor(v)) as.integer(v) else match(v, unique(v))
    code[is.na(code)] <- 0L
    id <- if (is.null(id)) {
      code
    } else {
      # Pair the ids so far with this variable's codes; doubles hold the
      # product exactly, and renumbering keeps the ids small.
      pair <- as.numeric(id) * (max(code, 0L) + 1) + code
      match(pair, unique(pair))
    }
  }
  match(id, unique(id))
}

# One facet variable's values as the labels panels are matched on ("NA" for a
# missing value).
.facet_chr <- function(v) {
  v <- as.character(v)
  v[is.na(v)] <- "NA"
  v
}

# Variables one facet quosure reads.
.quo_vars <- function(q) all.vars(rlang::quo_get_expr(q))

# Pool one facet variable's values from several tables. Values of one type
# combine as that type (factors union their levels, numbers stay numeric), so
# the pooled levels sort the way a single table's would; mixed types fall back
# to character.
.facet_pool <- function(vs) {
  if (length(vs) == 1L) {
    return(vs[[1]])
  }
  if (all(vapply(vs, is.factor, logical(1)))) {
    return(do.call(c, vs))
  }
  cls <- unique(lapply(vs, class))
  if (length(cls) == 1L && !is.factor(vs[[1]])) {
    return(do.call(c, vs))
  }
  unlist(lapply(vs, as.character), use.names = FALSE)
}

# The panel levels along one facet dimension (`quos`), unioned over every table
# in `datas` that carries all of the dimension's variables -- the plot data and
# any layer's own data, as ggplot2 does -- so a level that only a layer has
# still gets its panel. Returns the levels and, per level, each quosure's own
# value (`parts`), which `.layer_panel_idx()` matches a layer on when the layer
# carries only some of the facet variables.
.facet_dim <- function(quos, datas) {
  if (!length(quos)) {
    return(list(levels = "", parts = list(character(0))))
  }
  vars <- unique(unlist(lapply(quos, .quo_vars)))
  datas <- Filter(function(d) all(vars %in% names(d)), datas)
  vals <- lapply(seq_along(quos), function(k) {
    .facet_pool(lapply(datas, function(d) rlang::eval_tidy(quos[[k]], d)))
  })
  fkey <- .facet_key_vals(vals)
  levs <- levels(fkey)
  first <- match(seq_along(levs), as.integer(fkey))
  list(
    levels = levs,
    parts = lapply(first, function(i) {
      vapply(vals, function(v) .facet_chr(v[i]), character(1))
    })
  )
}

# The rows of `key` (a factor) at each of `levs`, as `which(as.character(key)
# == levs[i])` for every `i`, in one pass.
.rows_by_level <- function(key, levs) {
  code <- match(levels(key), levs)[as.integer(key)]
  .split_rows(code, length(levs))
}

# Row indices grouped by `code` (integers 1..k, NA for none): element `i` holds
# `which(code == i)`.
.split_rows <- function(code, k) {
  f <- structure(code, levels = as.character(seq_len(k)), class = "factor")
  unname(split(seq_along(code), f))
}

# Facet key(s) for `data`: the single wrap key, or the row and column keys for a
# grid (an empty-string factor for an unfaceted dimension). The one place that
# builds panel-membership keys from a facet + data, shared by `.facet_assign`
# (enumerate levels, slice each panel) and `.layer_panel_idx` (match a panel's
# stored level). Returns factors; `.layer_panel_idx` compares them as characters.
.facet_keys <- function(facet, data) {
  empty <- factor(rep("", nrow(data)))
  if (facet@type == "wrap") {
    list(wrap = .facet_key(facet@cols, data))
  } else {
    list(
      r = if (length(facet@rows)) .facet_key(facet@rows, data) else empty,
      c = if (length(facet@cols)) .facet_key(facet@cols, data) else empty
    )
  }
}

# The layout of an unfacetted plot: one panel holding every row of `data`.
.facet_none <- function(data) {
  list(
    type = "none",
    R = 1L,
    C = 1L,
    panels = list(list(
      r = 1L,
      c = 1L,
      idx = seq_len(nrow(data)),
      lvl = NULL
    )),
    col_labels = NULL,
    row_labels = NULL,
    wrap_labels = NULL
  )
}

# Assign every data row to a panel and lay panels out on a grid. Returns the grid
# dimensions, the per-panel row indices and grid position, and strip labels.
.facet_assign <- function(spec) {
  data <- spec@data
  facet <- spec@facet
  if (is.null(facet)) {
    return(.facet_none(data))
  }

  # Levels come from the plot data and every layer's own data; rows of the
  # plot data are assigned here, a layer's own rows in `.layer_panel_idx()`.
  datas <- c(
    list(data),
    Filter(Negate(is.null), lapply(spec@layers, function(l) l@data)),
    # An animation keyframe lays its panels out from the whole data, so every
    # frame has every panel whichever rows its state holds.
    .ctx_anim()$facet_datas
  )
  if (facet@type == "wrap") {
    key <- .facet_keys(facet, data)$wrap
    dim <- .facet_dim(facet@cols, datas)
    levs <- dim$levels
    n <- length(levs)
    # No facet values (no data row holds the facet variables): the plot
    # draws one empty panel, as the same plot unfacetted does (ggplot2 draws
    # an empty panel too).
    if (!n) {
      return(.facet_none(data))
    }
    # With neither given, ggplot2's `wrap_dims()`: `grDevices::n2mfrow()`'s
    # rows and columns swapped, so three panels lie in one row, not 2 x 2.
    ncol <- facet@ncol %||%
      (if (!is.null(facet@nrow)) {
        ceiling(n / facet@nrow)
      } else {
        grDevices::n2mfrow(n)[1]
      })
    # Both given must hold every panel, as ggplot2's `wrap_dims()` checks.
    if (!is.null(facet@ncol) && !is.null(facet@nrow)) {
      cells <- facet@ncol * facet@nrow
      if (cells < n) {
        cli::cli_abort(c(
          "Need {n} panel{?s}, but together {.arg nrow} and {.arg ncol} only provide {cells}.",
          i = "Increase {.arg ncol} and/or {.arg nrow}."
        ))
      }
    }
    # A column no panel reaches is dropped, as ggplot2 lays out only the rows
    # and columns its panels use: two panels under `ncol = 3` fill one row of
    # two, not three cells with the last empty.
    ncol <- max(1L, min(as.integer(ncol), n))
    nrow <- as.integer(ceiling(n / ncol))
    rows <- .rows_by_level(key, levs)
    panels <- lapply(seq_len(n), function(i) {
      list(
        r = (i - 1L) %/% ncol + 1L,
        c = (i - 1L) %% ncol + 1L,
        idx = rows[[i]],
        lvl = list(wrap = levs[i]),
        match = .panel_match(facet@cols, dim$parts[[i]])
      )
    })
    list(
      type = "wrap",
      R = nrow,
      C = ncol,
      panels = panels,
      col_labels = NULL,
      row_labels = NULL,
      wrap_labels = .strip_labels(facet@labeller, facet@cols, dim$parts, levs)
    )
  } else {
    keys <- .facet_keys(facet, data)
    rdim <- .facet_dim(facet@rows, datas)
    cdim <- .facet_dim(facet@cols, datas)
    rlevs <- rdim$levels
    clevs <- cdim$levels
    R <- length(rlevs)
    C <- length(clevs)
    if (!R || !C) {
      return(.facet_none(data))
    }
    # Each row's cell, numbered row-major like the panels.
    rcode <- match(levels(keys$r), rlevs)[as.integer(keys$r)]
    ccode <- match(levels(keys$c), clevs)[as.integer(keys$c)]
    rows <- .split_rows((rcode - 1L) * C + ccode, R * C)
    panels <- vector("list", R * C)
    k <- 0L
    for (r in seq_len(R)) {
      for (cc in seq_len(C)) {
        k <- k + 1L
        panels[[k]] <- list(
          r = r,
          c = cc,
          idx = rows[[k]],
          lvl = list(r = rlevs[r], c = clevs[cc]),
          match = c(
            .panel_match(facet@rows, rdim$parts[[r]]),
            .panel_match(facet@cols, cdim$parts[[cc]])
          )
        )
      }
    }
    list(
      type = "grid",
      R = R,
      C = C,
      space = facet@space,
      panels = panels,
      col_labels = if (length(facet@cols)) {
        .strip_labels(facet@labeller, facet@cols, cdim$parts, clevs)
      },
      row_labels = if (length(facet@rows)) {
        .strip_labels(facet@labeller, facet@rows, rdim$parts, rlevs)
      },
      wrap_labels = NULL
    )
  }
}

# A panel's membership test, one entry per facet quosure: the quosure and the
# value (as `.facet_chr()` labels it) a row needs to belong to the panel.
.panel_match <- function(quos, parts) {
  lapply(seq_along(quos), function(k) list(quo = quos[[k]], value = parts[[k]]))
}

# Row indices of `data` belonging to `panel`, for a layer with its own data.
# The layer is split on whichever facet variables it carries, as in ggplot2: a
# row must match the panel on each facet quosure whose variables are all in
# `data`, and a quosure the data lacks does not constrain it. So in
# `facet_grid(am ~ cyl)` a layer with only `am` draws in its `am` row, repeated
# across the `cyl` columns, and a layer with no facet variable draws in every
# panel. Guarding on the variables being present (not a catch-all `tryCatch`)
# lets a real evaluation error propagate.
.layer_panel_idx <- function(facet, data, panel) {
  if (is.null(facet) || is.null(panel$lvl)) {
    return(seq_len(nrow(data)))
  }
  keep <- rep(TRUE, nrow(data))
  for (m in panel$match %||% .panel_match_from_lvl(facet, panel$lvl)) {
    if (all(.quo_vars(m$quo) %in% names(data))) {
      keep <- keep & .facet_chr(rlang::eval_tidy(m$quo, data)) == m$value
    }
  }
  which(keep)
}

# A faceted graph splits its nodes (the plot data) by a vertex attribute, which
# the edge table lacks, so an edge layer would otherwise draw in full in every
# panel, with edges whose endpoints are not there. Keep the edges whose two
# endpoints are both among the panel's nodes, as ggraph's `facet_nodes()`
# does. Endpoints are matched by vertex name: the edge table's `from`/`to`
# and the node table's `name` come from the same igraph vertex ids.
.graph_panel_edges <- function(spec, layer, panel, idx) {
  d <- layer@data
  nm <- spec@data$name
  if (
    is.null(spec@facet) ||
      is.null(panel$lvl) ||
      is.null(spec@edge_data) ||
      !.mark_has(layer@mark, "edge_table") ||
      is.null(nm) ||
      is.null(d$from) ||
      is.null(d$to)
  ) {
    return(idx)
  }
  nodes <- as.character(nm[panel$idx])
  idx[
    as.character(d$from[idx]) %in% nodes & as.character(d$to[idx]) %in% nodes
  ]
}

# A graph edge's key ends in its row index. A panel that keeps only some edges
# (see `.graph_panel_edges()`) numbers them by their row in the whole edge
# table, so an edge's key, and its `join`, is the same in every panel and in
# the unfaceted plot.
.edge_keys_by_row <- function(gi, idx) {
  if (
    !isTRUE(gi$kind %in% c("edges", "flow")) || length(gi$source) != length(idx)
  ) {
    return(gi)
  }
  gi$key <- paste(gi$source, gi$target, idx, sep = .EDGE_KEY_SEP)
  gi
}

# The membership test for a panel given only its level labels (no `match`
# recorded): a single-quosure dimension's label is its value.
.panel_match_from_lvl <- function(facet, lvl) {
  one <- function(quos, label) {
    if (length(quos) == 1L) .panel_match(quos, label) else list()
  }
  if (facet@type == "wrap") {
    one(facet@cols, lvl$wrap)
  } else {
    c(one(facet@rows, lvl$r), one(facet@cols, lvl$c))
  }
}

# Resolve every layer of every panel of the facet assignment `fa`
# (`.facet_assign()`). Main-data layers use the panel's precomputed row
# indices; a layer with its own `data` is subset by the facet variable(s)
# found in that data (or drawn whole when it lacks them). In two steps, so
# that the bin stats can lay their breaks over the trained range of every
# panel sharing a scale: `.panel_inputs()` resolves each panel's
# layers up to their stat, `.panel_stats()` runs their stats over the ranges
# of `.stat_bin_ranges()`: shared by every panel, or per panel (a grid: per
# column / row) on a free axis (`free`, by axis), or the given `bin_range`
# (`list(x =, y =)`) in every panel. A `mark_smooth()` layer with its method
# or formula left to choose needs every panel's inputs too, to choose them
# once (`.settle_smooth()`). Without either each panel is resolved in one go,
# so only one panel's inputs are held at a time. With
# `safe = TRUE` a panel that cannot be resolved gives NULL.
.resolve_panels <- function(
  spec,
  fa,
  free = NULL,
  safe = FALSE,
  bin_range = NULL,
  limits = NULL
) {
  try_or_null <- function(expr) {
    if (!safe) {
      return(expr)
    }
    tryCatch(expr, error = function(e) NULL)
  }
  range_stat <- .has_scale_range_stat(spec)
  # each panel censors its rows by its own limits (`.panel_limit_specs()`)
  specs <- .panel_limit_specs(spec, fa, free, try_or_null, limits)
  if (!range_stat && !any(.unsettled_smooth_layers(spec))) {
    return(.warn_stat_drops(
      lapply(seq_along(fa$panels), function(k) {
        try_or_null(.panel_stats(
          spec,
          .panel_inputs(specs[[k]], fa$panels[[k]])
        ))
      }),
      fa
    ))
  }
  inputs <- lapply(seq_along(fa$panels), function(k) {
    try_or_null(.panel_inputs(specs[[k]], fa$panels[[k]]))
  })
  inputs <- try_or_null(.settle_smooth(spec, inputs)) %||% inputs
  ranges <- if (!range_stat) {
    vector("list", length(inputs))
  } else if (!is.null(bin_range)) {
    rep(list(bin_range), length(inputs))
  } else {
    try_or_null(.stat_bin_ranges(spec, inputs, fa, free))
  }
  out <- lapply(seq_along(inputs), function(i) {
    if (is.null(inputs[[i]])) {
      return(NULL)
    }
    res <- try_or_null(.panel_stats(spec, inputs[[i]], ranges[[i]]))
    # the range, for a marginal histogram (`.build_panels()`)
    if (!is.null(res)) {
      attr(res, "bin_range") <- ranges[[i]]
    }
    res
  })
  .warn_stat_drops(out, fa)
}

# Signal the warnings the stats of the resolved panels `res` (one list of
# layers per panel of `fa`) held back (`stat_drop_warnings`), and remove them.
# A layer that still draws in another panel is dropped from its panel only,
# and the warning names that panel, as ggplot2 drops a stat's output per
# panel.
.warn_stat_drops <- function(res, fa) {
  for (k in seq_along(res)) {
    for (j in seq_along(res[[k]])) {
      drops <- res[[k]][[j]]$stat_drop_warnings
      if (!length(drops)) {
        next
      }
      res[[k]][[j]]$stat_drop_warnings <- NULL
      elsewhere <- any(vapply(
        res[-k],
        function(r) isTRUE((r[[j]]$n %||% 0L) > 0L),
        logical(1)
      ))
      for (w in drops) {
        if (elsewhere) {
          label <- paste(unlist(fa$panels[[k]]$lvl), collapse = ", ")
          w$message <- sub(
            "The layer is dropped.",
            cli::format_inline(
              "The layer is dropped from panel {.val {label}}."
            ),
            conditionMessage(w),
            fixed = TRUE
          )
        }
        warning(w)
      }
    }
  }
  res
}

# Is `s` a position scale whose limits are a function of the range it trains
# on? Each facet panel's limits then come from the build
# (`.panel_limit_specs()`), and the report of dropped rows waits for them
# (`.can_drop_late()`).
.is_limits_function_scale <- function(s) {
  s@aesthetic %in% c("x", "y") && is.function(s@domain)
}

# The indices of the scales of `spec` that `.is_limits_function_scale()`
# holds for (none: an empty vector).
.limits_function_scales <- function(spec) {
  which(vapply(spec@scales, .is_limits_function_scale, logical(1)))
}

# Per panel of the facet assignment `fa`, `spec` with the limits function of
# each continuous position scale replaced by what it returns for the range
# that panel's scale trains before the stats: the positions of every layer in
# every panel on a fixed scale, or on a free one (`free`, by aesthetic) in
# the panel or its grid column or row (`.position_scale_key()`).
# `.panel_inputs()` then removes the rows outside them before the stat, as
# ggplot2 censors by the limits its function gives for the range before it
# computes the stats. Finding that range resolves the panels once without
# the limits. `limits` (by aesthetic) gives them instead: an animation's
# keyframes take the limits for every state's data (`.pooled_limits()`).
# `try_or_null` wraps the resolve (`.resolve_panels(safe = )`).
.panel_limit_specs <- function(
  spec,
  fa,
  free = NULL,
  try_or_null = identity,
  limits = NULL
) {
  np <- length(fa$panels)
  out <- rep(list(spec), np)
  fun_scales <- .limits_function_scales(spec)
  if (!length(fun_scales) || !np) {
    return(out)
  }
  given <- fun_scales[vapply(
    fun_scales,
    function(i) !is.null(limits[[spec@scales[[i]]@aesthetic]]),
    logical(1)
  )]
  for (i in given) {
    for (j in seq_len(np)) {
      out[[j]]@scales[[i]]@domain <- limits[[spec@scales[[i]]@aesthetic]]
    }
  }
  fun_scales <- setdiff(fun_scales, given)
  if (!length(fun_scales)) {
    return(out)
  }
  free <- free %||% .free_position_aes(spec)
  # (its warnings come again from the resolve with the limits)
  probe <- suppressWarnings(lapply(fa$panels, function(p) {
    try_or_null(.panel_inputs(spec, p))
  }))
  for (i in fun_scales) {
    sc <- spec@scales[[i]]
    key <- .position_scale_key(spec, fa, free, sc@aesthetic, np)
    for (k in unique(key)) {
      sel <- which(key == k)
      if (identical(sc@type, "discrete")) {
        lim <- try_or_null(.discrete_function_levels(probe[sel], sc))
        for (j in sel) {
          out[[j]]@scales[[i]]@domain <- lim %||% sc@domain
        }
        next
      }
      raw <- .pre_stat_positions(
        unlist(probe[sel], recursive = FALSE),
        sc@aesthetic
      )
      fin <- raw[is.finite(raw)]
      if (!length(fin)) {
        next
      }
      lim <- .limits_from_function(sc@domain, range(fin), sc@aesthetic, sc)
      for (j in sel) {
        out[[j]]@scales[[i]]@domain <- lim
      }
    }
  }
  out
}

# The levels the `limits` function of discrete position scale `sc` keeps of
# the levels the layers of `probe` (per panel, `.panel_inputs()` without the
# limits) train before their stats, as the axis training gives them (the
# missing values a level of their own, `NA`, when the function keeps them),
# or NULL when the layers train no discrete levels there. As explicit limits
# they remove the rows outside them before the stat, counted into the
# "Removed n rows" warning as for vector limits.
.discrete_function_levels <- function(probe, sc) {
  lays <- unlist(probe, recursive = FALSE)
  if (!length(lays)) {
    return(NULL)
  }
  aes <- sc@aesthetic
  values <- .axis_pool(
    lapply(lays, `[[`, "L"),
    aes,
    paste0(aes, "intercept")
  )
  if (!length(values)) {
    return(NULL)
  }
  trained <- .train_position(aes, values, sc, NULL)
  if (isTRUE(trained$discrete) && length(trained$levels)) trained$levels
}

# `spec` with the limits function of each continuous position scale
# replaced by its entry in `limits` (by aesthetic), where it has one.
.spec_with_limits <- function(spec, limits) {
  for (i in seq_along(spec@scales)) {
    sc <- spec@scales[[i]]
    lim <- limits[[sc@aesthetic]]
    if (.is_limits_function_scale(sc) && !is.null(lim)) {
      spec@scales[[i]]@domain <- lim
    }
  }
  spec
}

# What the limits function of each continuous position scale of `spec` (an
# animation's whole spec, every state's rows) returns for the range of all
# its data before the stats, by aesthetic, or NULL when none has one. Every
# keyframe removes the rows outside them before its stat
# (`.build_panels(limits = )`), as a fixed scale removes them in every panel.
.pooled_limits <- function(spec) {
  spec <- .settle_constants(spec)
  if (!length(.limits_function_scales(spec))) {
    return(NULL)
  }
  spec <- .materialise_mappings(spec)
  specs <- .panel_limit_specs(
    spec,
    .facet_assign(spec),
    free = c(x = FALSE, y = FALSE)
  )
  out <- list()
  for (sc in specs[[1]]@scales) {
    if (sc@aesthetic %in% c("x", "y") && is.numeric(sc@domain)) {
      out[[sc@aesthetic]] <- sc@domain
    }
  }
  if (length(out)) out
}

# Does a layer of `spec` bin over the scale range (its stat's `scale_range`
# in the stat registry), or
# its marginal histogram (`.marginal_bins()`)?
.has_scale_range_stat <- function(spec) {
  .marginal_bins(spec) ||
    any(vapply(
      spec@layers,
      function(l) {
        isTRUE(.stat_spec(l@stat)$scale_range) ||
          (.counts_layer(l) && length(.binned_position_axes(spec)) > 0L)
      },
      logical(1)
    ))
}

# Whether layer spec `l` counts its rows: `stat = "count"`, or a `mark_bar()`
# with no length (`.bar_counts_spec()`).
.counts_layer <- function(l) {
  identical(l@stat, "count") || .bar_counts_spec(l)
}

# The position axes ("x", "y") whose scale is binned.
.binned_position_axes <- function(spec) {
  Filter(
    function(a) {
      sc <- .scale_for(spec, a)
      !is.null(sc) && identical(sc@type, "binned")
    },
    c("x", "y")
  )
}

# Does `spec` draw marginal histograms (`add_marginal(type = "histogram")`)?
# They bin over their panel's scale range, as its own histograms do.
.marginal_bins <- function(spec) {
  ms <- spec@marginal
  !is.null(ms) && identical(ms@type, "histogram")
}

# The bin range an animation's keyframes share (`.build_panels()`'s
# `frozen_scales`, as their attribute "bin_range"): `.stat_bin_ranges()` over
# the whole data of `base`, every panel pooled, so a histogram's breaks stay
# put across the states as its frozen axes do. NULL without a bin layer.
.frozen_bin_range <- function(base) {
  if (!.has_scale_range_stat(base)) {
    return(NULL)
  }
  fa <- .facet_assign(base)
  inputs <- lapply(fa$panels, function(p) .panel_inputs(base, p))
  .stat_bin_ranges(
    spec = base,
    inputs = list(unlist(inputs, recursive = FALSE))
  )[[1]]
}

# The layers of one panel resolved up to their stat (`.resolve_panels()`): per
# layer, the resolved layer `L` with its rows `idx`, the rows removed before
# the stat (`missing_rows`, `censored_rows`; `censored_data`, the data rows
# censored) and the per-row flags the stat step needs.
.panel_inputs <- function(spec, panel) {
  lapply(seq_along(spec@layers), function(i) {
    layer <- spec@layers[[i]]
    rctx <- .resolve_ctx(spec, layer)
    if (is.null(layer@data)) {
      idx <- panel$idx
      d <- spec@data[idx, , drop = FALSE]
    } else {
      idx <- .layer_panel_idx(spec@facet, layer@data, panel)
      idx <- .graph_panel_edges(spec, layer, panel, idx)
      d <- layer@data[idx, , drop = FALSE]
    }
    # Rows missing a continuous position are removed before the stat, so they
    # are neither drawn nor counted as drawn by provenance. `.build_panels()`
    # sums the per-panel counts into one warning per layer.
    miss <- .missing_position_rows(layer, d, rctx)
    # A path (area, ribbon, line, step) keeps such rows, so it can leave
    # a gap there, but they are not drawn and count in the same warning.
    gap <- .missing_gap_rows(layer, d, rctx)
    # So are rows a position scale's `oob` (censor by default) puts
    # outside its limits (before the stat, as in ggplot2), counted into the
    # same warning; a bin stat bins only the rows inside them.
    cens <- !miss & .censored_position_rows(spec, layer, d)
    # A path keeps a row outside a discrete axis's limits as a gap.
    dgap <- !(miss | gap) & .discrete_gap_rows(spec, layer, d)
    # Rows kept but not shown: a position the axis transform cannot map, or
    # a path's censored gap. They stay in the data and count as outside the
    # scale range.
    unshown <- !(miss | gap | cens | dgap) &
      .unshown_position_rows(spec, layer, d)
    # Their input rows, so a layer repeated in several panels counts each once.
    missing_rows <- idx[miss | gap]
    censored_rows <- idx[cens | unshown | dgap]
    # ggplot2 trains its scales before it censors, so the censored rows still
    # widen the range the bin stats bin over (`.stat_bin_ranges()`)
    censored_data <- if (any(cens)) d[cens, , drop = FALSE]
    ghost <- .dodge_ghosts(layer, d, miss | cens, rctx)
    seen <- .discrete_seen(layer, d, miss | cens, rctx)
    if (any(miss | cens)) {
      keep <- !(miss | cens)
      d <- d[keep, , drop = FALSE]
      idx <- idx[keep]
      unshown <- unshown[keep]
      dgap <- dgap[keep]
    }
    L <- .resolve_layer(layer, d, rctx)
    # an animation's ridgeline draws each panel with the bandwidth settled for
    # it over every keyframe
    L <- .ridge_panel_bw(L, panel)
    if (any(dgap)) {
      L <- .blank_positions(L, dgap)
    }
    # a path's positions outside the limits are gaps (`unshown` counts them)
    L <- .blank_censored_path(spec, layer, L)
    L$dodge_ghost <- ghost
    L$discrete_seen <- seen
    list(
      i = i,
      layer = layer,
      rctx = rctx,
      L = L,
      d = d,
      idx = idx,
      unshown = unshown,
      missing_rows = missing_rows,
      censored_rows = censored_rows,
      censored_data = censored_data
    )
  })
}

# The stat and position steps of the layers `inputs` of one panel
# (`.panel_inputs()`), the bin stats over the scale ranges `bin_range`.
.panel_stats <- function(spec, inputs, bin_range = NULL) {
  # group_by/fields point selections -> per-row hover_group (see `.resolve_on`).
  fsel <- Filter(
    function(s) S7::S7_inherits(s, SelectionSpec) && length(s@fields) > 0L,
    spec@selections
  )
  trans <- .stat_trans(spec)
  lapply(inputs, function(inp) {
    i <- inp$i
    layer <- inp$layer
    d <- inp$d
    idx <- inp$idx
    unshown <- inp$unshown
    censored_rows <- inp$censored_rows
    # before a stat bins dates over a transformed range it cannot map them to
    for (axis in c("x", "y")) {
      .check_time_trans(inp$L$values[[axis]], .scale_for(spec, axis), axis)
    }
    # a stat that drops the layer in this panel warns once every panel is
    # resolved (`.warn_stat_drops()`), when it is known whether the layer
    # still draws in another
    drops <- list()
    res <- withCallingHandlers(
      .apply_position(
        .apply_stat(inp$L, trans = trans, warn = FALSE, range = bin_range),
        trans = trans
      ),
      vellumplot_stat_dropped = function(w) {
        drops[[length(drops) + 1L]] <<- w
        tryInvokeRestart("muffleWarning")
      }
    )
    res$stat_drop_warnings <- drops
    # The rows the stat left out for a non-finite value or (a histogram) a
    # value outside its breaks, as input rows: `.build_panels()` sums them
    # into the layer's one "Removed n rows" warning.
    sr <- res$stat_removed
    res$nonfinite_rows <- as.integer(idx[sr$nonfinite])
    # and the rows `position = "fill"` left without a proportion, beside an
    # infinite height (`.stack_spans()`)
    pn <- which(res$position_nonfinite %||% logical(0))
    res$position_nonfinite <- NULL
    res$outside_break_rows <- as.integer(idx[sr$breaks])
    # A row the stat leaves out itself is its stat's to report.
    if (length(res$stat_dropped) && any(unshown)) {
      censored_rows <- setdiff(
        censored_rows,
        idx[intersect(which(unshown), res$stat_dropped)]
      )
    }
    res$graph_identity <- .edge_keys_by_row(res$graph_identity, idx)
    res$selgroup <- .realign_row_value(
      .selection_group_values(fsel, d),
      res$stat_map
    )
    res$source <- .layer_source(res, layer, i, idx)
    if (length(pn)) {
      res$nonfinite_rows <- c(
        res$nonfinite_rows,
        .source_input_rows(res$source, pn)
      )
    }
    res$missing_rows <- as.integer(inp$missing_rows)
    res$censored_rows <- as.integer(censored_rows)
    res
  })
}

# The input rows behind elements `k` of a resolved layer, by its `source`
# (`.layer_source()`): their members, or the rows themselves when the layer
# keeps one element per row; none when its elements do not map back.
.source_input_rows <- function(src, k) {
  rows <- if (!is.null(src$members)) {
    src$rows[unlist(src$members[k])]
  } else if (isTRUE(src$per_row)) {
    src$rows[k]
  }
  as.integer(rows)
}

# Is `v` a continuous position value (numeric, date or date-time)? A discrete
# one keeps its NA, which the trained scale draws as a trailing "NA" level.
.is_continuous_position <- function(v) {
  is.numeric(v) || inherits(v, c("Date", "POSIXt"))
}

# Logical per row of `data`: is a continuous position channel (`x`, `y`, `xend`,
# `ymin`, ...; see `.DIAG_POS_CHANNELS`) of `layer` missing? Only per-row data
# channels count: a constant, or an `after_stat()` channel, describes no row.
# Only for the marks whose missing-position policy (the mark registry's `na`)
# is `na`: "remove" for the marks that draw one element per row and leave out
# a row whose position is missing, with a warning, rather than let it reach
# the emitter at NaN; "gap" for the paths (line, step, area, ribbon), where an
# interior NA breaks the path into a gap, as in ggplot2, and the row counts as
# removed. Layout and graph marks compute their own positions.
.missing_position_rows <- function(layer, data, ctx, na = "remove") {
  n <- nrow(data)
  miss <- rep(FALSE, n)
  if (!n || !identical(.mark_na(layer@mark), na)) {
    return(miss)
  }
  # A number drawn as a category keeps its NA as an "NA" level.
  chans <- setdiff(
    intersect(
      unlist(.DIAG_POS_CHANNELS, use.names = FALSE),
      names(layer@encoding)
    ),
    ctx$discrete_pos
  )
  for (nm in chans) {
    ch <- layer@encoding[[nm]]
    if (isTRUE(ch@after)) {
      next
    }
    v <- .eval_mapping(ch@expr, data)
    if (length(v) == n && .is_continuous_position(v)) {
      miss <- miss | is.na(v)
    }
  }
  miss
}

# The rows a path keeps as a gap: `.missing_position_rows()` for the marks
# whose `na` policy is "gap", under the identity stat only: a stat that reads
# the row (a density) drops it with its own warning.
.missing_gap_rows <- function(layer, data, ctx) {
  if (!identical(layer@stat, "identity")) {
    return(rep(FALSE, nrow(data)))
  }
  .missing_position_rows(layer, data, ctx, na = "gap")
}

# A dodged bar layer's rows removed before the stat (`gone`: a missing or
# censored length) still hold their slots, as in ggplot2, which dodges before
# it drops them: the whole layer resolved, its group key and which rows are
# kept, for `.bar_geometry()`. NULL for any other layer, or with none gone.
.dodge_ghosts <- function(layer, data, gone, ctx) {
  if (
    !any(gone) ||
      !identical(layer@mark, "bar") ||
      !identical(layer@stat, "identity") ||
      !layer@position %in% c("dodge", "dodge2")
  ) {
    return(NULL)
  }
  Lf <- .resolve_layer(layer, data, ctx)
  list(
    kept = !gone,
    values = Lf$values[intersect(c("x", "y", "width"), names(Lf$values))],
    group = .group_key(Lf)
  )
}

# The discrete positions of a layer's rows, those about to be removed
# (`gone`: a missing or censored continuous position) included, per axis
# ("x", "y"), for the discrete axes to train on (`.axis_pool()`): ggplot2
# trains its scales before it removes such rows, so a category whose every
# row is missing a value keeps its place on the axis. NULL when no row goes
# or no position is discrete.
.discrete_seen <- function(layer, data, gone, ctx) {
  if (!any(gone)) {
    return(NULL)
  }
  Lf <- .resolve_layer(layer, data, ctx)
  out <- list()
  for (axis in c("x", "y")) {
    v <- Lf$values[[axis]]
    if (!is.null(v) && !.is_continuous_position(v)) {
      out[[axis]] <- v
    }
  }
  if (length(out)) out
}

# `L` (resolved layer `layer`, before its stat) with each continuous
# position its scale's `oob` censors (`.position_oob()`) made missing, when
# the layer is a path under the identity stat (`.path_drops_discrete()`): the path
# breaks there, as in ggplot2. Only the censored channel goes, so the row
# still trains the other axis, as ggplot2 trains its scales before it
# censors.
.blank_censored_path <- function(spec, layer, L) {
  n <- L$n %||% max(0L, lengths(L$values))
  if (!n || !.path_drops_discrete(layer)) {
    return(L)
  }
  for (axis in names(.DIAG_POS_CHANNELS)) {
    sc <- .scale_for(spec, axis)
    if (is.null(sc) || identical(sc@type, "discrete")) {
      next
    }
    for (nm in intersect(.DIAG_POS_CHANNELS[[axis]], names(L$values))) {
      v <- L$values[[nm]]
      if (length(v) == n && .is_continuous_position(v)) {
        gone <- .position_oob(sc, v)$gone
        if (any(gone)) {
          v[gone] <- NA
          L$values[[nm]] <- v
        }
      }
    }
  }
  L
}

# Per row of resolved layer `L`, after its stat and position: does a
# position scale's `oob` (censor by default) put one of its positions outside
# the limits (`.position_oob()`)? ggplot2 maps the positions again after the
# stat and the position adjustment and drops such rows with the "Removed n
# rows" warning: a histogram's or a count's bar taller than the limits, a
# stacked bar reaching past them, a bar whose baseline (0) is outside them, a
# summary point outside them. The rows censored before the stat are
# gone already (`.censored_position_rows()`). A bin's position along its
# binned axis is not checked: the bins are laid over the limits, and an end
# bin hanging past them stays (ggplot2 drops it). Given the panel's trained
# position `scales`, a mark drawn wider than its centre is checked by its
# drawn extent too (`.censored_extents()`): a bar, cross-bar or tile, dodged
# or not, reaching past a limit of a continuous axis. NULL when none is.
.censored_elements <- function(spec, L, scales = NULL) {
  n <- L$n
  if (!isTRUE(n > 0L) || !isTRUE(.mark_has(L$mark, "element"))) {
    return(NULL)
  }
  edges <- switch(
    L$stat,
    bin = .DIAG_POS_CHANNELS[[if (.bar_horizontal(L)) "y" else "x"]],
    bin2d = unlist(.DIAG_POS_CHANNELS, use.names = FALSE),
    dotplot = .DIAG_POS_CHANNELS$x,
    character(0)
  )
  gone <- rep(FALSE, n)
  for (axis in names(.DIAG_POS_CHANNELS)) {
    sc <- .scale_for(spec, axis)
    if (is.null(sc) || identical(sc@type, "discrete")) {
      next
    }
    for (nm in setdiff(.DIAG_POS_CHANNELS[[axis]], edges)) {
      v <- L$values[[nm]]
      if (length(v) == n && .is_continuous_position(v)) {
        gone <- gone | .position_oob(sc, v)$gone
      }
    }
    # a bar without a stacked start rises from 0
    if (
      identical(L$mark, "bar") &&
        identical(axis, if (.bar_horizontal(L)) "x" else "y") &&
        is.null(L$values[[paste0(axis, "min")]])
    ) {
      gone <- gone | .position_oob(sc, rep(0, n))$gone
    }
  }
  if (!is.null(scales)) {
    gone <- gone | .censored_extents(spec, L, scales)
  }
  if (any(gone)) gone
}

# Per row of resolved layer `L`: does the drawn extent of its element along a
# continuous axis -- a bar's or cross-bar's width along its category axis
# after any dodge (`.bar_geometry()`, `.errorbar_geometry()`), a tile's width
# and height (`.tile_native()`) -- reach past that axis's limits? ggplot2
# checks these elements' `xmin` / `xmax` (`ymin` / `ymax`) against the limits
# after the position adjustment, as it does every other position, so a
# dodged bar beyond a limit is dropped. An error bar is not: ggplot2 draws
# its stem and the part of its cap inside the limits. The extent is
# computed with the panel's trained `scales` as the emitters draw it, then
# taken back to data units through the scale's transform. A histogram's or
# a binned tile's bins are laid over the limits and are not checked.
.censored_extents <- function(spec, L, scales) {
  n <- L$n
  gone <- rep(FALSE, n)
  if (
    !L$mark %in% c("bar", "crossbar", "tile") ||
      L$stat %in% c("bin", "bin2d")
  ) {
    return(gone)
  }
  for (axis in c("x", "y")) {
    ss <- .scale_for(spec, axis)
    sc <- scales[[axis]]
    v <- L$values[[axis]]
    if (
      is.null(ss) ||
        identical(ss@type, "discrete") ||
        is.null(sc) ||
        isTRUE(sc$discrete) ||
        !is.null(sc$band_width) ||
        is.null(v) ||
        !.is_continuous_position(v) ||
        (!identical(L$mark, "tile") && !identical(axis, .dodge_axis(L)))
    ) {
      next
    }
    vp <- rep_len(sc$map(v), n)
    ends <- switch(
      L$mark,
      bar = {
        g <- .bar_geometry(L, vp, .resolution(vp), n, map = sc$map)
        list(g$x - g$width / 2, g$x + g$width / 2)
      },
      tile = {
        t <- .tile_native(L, axis, sc$map, n)
        list(t$centre - t$size / 2, t$centre + t$size / 2)
      },
      {
        g <- .errorbar_geometry(L, vp, .resolution(vp), n)
        list(g$x - g$width / 2, g$x + g$width / 2)
      }
    )
    inv <- if (is.null(sc$time_unit)) .resolve_trans(ss)$inverse else identity
    for (e in ends) {
      gone <- gone | .position_oob(ss, suppressWarnings(inv(e)))$gone
    }
  }
  gone
}

# `spec` with the limits function of each continuous position scale replaced
# by the limits it gave the panel's trained scale (`scales`, by axis: its
# `data_range`, from the range after the stat), which the elements are
# censored by after the stat, as ggplot2 maps them against the limits of its
# second call.
.spec_with_trained_limits <- function(spec, scales) {
  for (i in seq_along(spec@scales)) {
    sc <- spec@scales[[i]]
    if (!.is_limits_function_scale(sc)) {
      next
    }
    rng <- scales[[sc@aesthetic]]$data_range
    spec@scales[[i]]@domain <- if (length(rng) == 2L) as.numeric(rng)
  }
  spec
}

# `L` with the elements `.censored_elements()` finds left undrawn (against
# the panel's trained position `scales`): their positions missing
# (`.blank_positions()`), and flagged in `L$oob_gone` for the "Removed n rows"
# count (`.layer_dropped_rows()`).
.drop_censored_elements <- function(spec, L, scales = NULL) {
  if (is.null(L)) {
    return(L)
  }
  if (identical(L$mark, "rule")) {
    return(.drop_censored_rules(spec, L))
  }
  if (identical(L$mark, "abline")) {
    return(.count_missing_ablines(L))
  }
  gone <- .censored_elements(spec, L, scales)
  if (is.null(gone)) {
    return(L)
  }
  # A dodged element keeps its place along the dodge axis, so the others
  # keep their slots, as ggplot2 dodges before it censors; its other
  # positions go, so it is not drawn.
  keep <- if (L$position %in% c("dodge", "dodge2")) .dodge_axis(L)
  # ggplot2 sizes bars, cross-bars and tiles from the data's resolution
  # before it censors: keep the resolution of every row, removed ones
  # included, so the elements left keep their widths (`.layer_resolution()`)
  if (
    !is.null(scales) && L$mark %in% c("bar", "crossbar", "errorbar", "tile")
  ) {
    L$native_res <- .native_resolutions(L, scales)
  }
  L <- .blank_positions(L, gone, keep = keep)
  L$oob_gone <- gone
  L
}

# The resolution (`.resolution()`) of layer `L`'s positions along each
# continuous axis of its trained `scales`, in native units; NULL for none.
.native_resolutions <- function(L, scales) {
  out <- list()
  for (axis in c("x", "y")) {
    sc <- scales[[axis]]
    v <- L$values[[axis]]
    if (
      is.null(sc) ||
        isTRUE(sc$discrete) ||
        !is.null(sc$band_width) ||
        is.null(v) ||
        !.is_continuous_position(v)
    ) {
      next
    }
    out[[axis]] <- .resolution(rep_len(sc$map(v), L$n))
  }
  if (length(out)) out
}

# Rule layer `L` with each intercept a position scale's `oob` (censor by
# default) puts outside the limits made missing, so it is not drawn, as
# ggplot2 censors a `geom_hline()` / `geom_vline()`. Each intercept is
# counted in every panel it is censored in (`L$censored_loose`), as ggplot2
# counts a rule repeated across facet panels once per panel, mapped or
# constant. A missing intercept is not drawn either and is counted the same
# way (`L$missing_loose`), as ggplot2 removes it with the same warning. The
# counts feed the "Removed n rows" warning (`.layer_dropped_rows()`).
.drop_censored_rules <- function(spec, L) {
  for (axis in c("x", "y")) {
    nm <- paste0(axis, "intercept")
    mapped <- !is.null(L$values[[nm]])
    v <- if (mapped) L$values[[nm]] else L$params[[nm]]
    if (!length(v)) {
      next
    }
    n_na <- sum(is.na(v))
    if (n_na > 0L) {
      L$missing_loose <- (L$missing_loose %||% 0L) + n_na
    }
    sc <- .scale_for(spec, axis)
    if (
      is.null(sc) ||
        identical(sc@type, "discrete") ||
        !.is_continuous_position(v)
    ) {
      next
    }
    gone <- .position_oob(sc, v)$gone
    if (!any(gone)) {
      next
    }
    v[gone] <- NA
    if (mapped) {
      L$values[[nm]] <- v
    } else {
      L$params[[nm]] <- v
    }
    L$censored_loose <- (L$censored_loose %||% 0L) + sum(gone)
  }
  L
}

# Abline layer `L` with each line missing its slope or intercept counted in
# `L$missing_loose`, once in every panel, as ggplot2 removes a
# `geom_abline()` row missing either with the "Removed n rows" warning
# (`.layer_dropped_rows()`). `.emit_abline()` does not draw such a line. A
# sloped line is not censored: the panel clips it.
.count_missing_ablines <- function(L) {
  slope <- .intercept(L, "slope") %||% 1
  intercept <- .intercept(L, "intercept") %||% 0
  k <- max(length(slope), length(intercept))
  if (!k) {
    return(L)
  }
  n_na <- sum(is.na(rep_len(slope, k)) | is.na(rep_len(intercept, k)))
  if (n_na > 0L) {
    L$missing_loose <- (L$missing_loose %||% 0L) + n_na
  }
  L
}

# One warning per layer for the rows not drawn, in ggplot2's wording: the rows
# `.resolve_panels()` removed (a missing position, or one a position scale's
# `oob` censors) and, given the trained `shared` scales, the rows whose size is
# missing (`.missing_size_rows()`), counted by `.layer_dropped_rows()`. A
# censored row makes the wording name values outside the scale range, as
# ggplot2's does.
.warn_missing_positions <- function(spec, panels, shared = NULL) {
  for (i in seq_along(spec@layers)) {
    dr <- .layer_dropped_rows(panels, i, shared)
    n_miss <- length(dr$missing) + dr$loose_missing
    n_cens <- length(dr$censored) + dr$loose_censored
    n_nonfinite <- length(dr$nonfinite)
    n_breaks <- length(dr$breaks)
    mark <- .layer_constructor(spec@layers[[i]])
    .warn_removed_rows(
      n_miss + n_cens + n_nonfinite + n_breaks,
      n_cens,
      i,
      mark,
      n_nonfinite = n_nonfinite,
      n_breaks = n_breaks
    )
    .warn_censored_elements(dr$late_n, i, mark)
  }
  invisible()
}

# The second "Removed n rows" warning of layer `i` (mark `mark`): `n` rows of
# the computed layer (a histogram's bins, a stack's bars) its position scales
# censored after the stat and position adjustment (`.censored_elements()`),
# as ggplot2 warns about them from the geom, apart from the input rows of the
# first warning (`.warn_removed_rows()`). Class `vellumplot_censored_elements`
# (and `vellumplot_missing_rows`, so it is muffled with the first), its count
# riding on the condition (`n_rows`, `layer`, `mark`) for an animation's tally.
.warn_censored_elements <- function(n, i, mark) {
  if (!isTRUE(n > 0L)) {
    return(invisible())
  }
  cli::cli_warn(
    "Removed {n} row{?s} containing values outside the scale range after the stat and position adjustment (layer {i}, {.fn {mark}}).",
    class = c("vellumplot_censored_elements", "vellumplot_missing_rows"),
    n_rows = as.integer(n),
    layer = as.integer(i),
    mark = mark
  )
}

# The input rows of layer `i` that the built `panels` do not draw: `missing`
# (a missing position or size), `censored` (a position or size its scale's
# `oob = "censor"` puts outside the limits), `nonfinite` (a value its stat
# cannot use) and `breaks` (outside a histogram's breaks), each counted once
# even where the
# layer is repeated in several panels (its data lacks the facet variable), as
# ggplot2 counts its input rows. Size drops are found against
# the trained `shared` scales (`.panel_size_drops()`; none without them) and
# mapped back to input rows through the resolved layer's source; where its
# rows do not map back (a stat aggregated them) the dropped elements are
# counted as they are, in `loose_missing` / `loose_censored`. The elements
# censored after the stat (`.censored_elements()`) are kept apart: `late_n`
# of them, the input rows they stand for in `late` (or `late_loose`, counted
# as they are). The one tally of rows not drawn, used by the compile warnings
# and by `spec_diagnose()`'s report, so they agree.
.layer_dropped_rows <- function(panels, i, shared = NULL) {
  miss <- cens <- nonfin <- brk <- late <- integer(0)
  loose_miss <- loose_cens <- late_loose <- late_n <- 0L
  for (p in panels) {
    L <- p$resolved[[i]]
    miss <- c(miss, L$missing_rows)
    cens <- c(cens, L$censored_rows)
    nonfin <- c(nonfin, L$nonfinite_rows)
    brk <- c(brk, L$outside_break_rows)
    # rule intercepts missing or outside the limits (`.drop_censored_rules()`)
    # and ablines missing a slope or intercept (`.count_missing_ablines()`)
    loose_miss <- loose_miss + (L$missing_loose %||% 0L)
    loose_cens <- loose_cens + (L$censored_loose %||% 0L)
    # the elements a position scale censored after the stat (`.censored_elements()`)
    og <- L$oob_gone %||% logical(0)
    late_n <- late_n + sum(og)
    sz <- if (!is.null(shared)) .panel_size_drops(p, i, shared)
    if (!any(sz$missing) && !any(sz$censored) && !any(og)) {
      next
    }
    src <- L$source
    if (!is.null(src$members)) {
      to_input <- function(k) src$rows[unlist(src$members[k])]
    } else if (isTRUE(src$per_row)) {
      to_input <- function(k) src$rows[k]
    } else {
      loose_miss <- loose_miss + sum(sz$missing)
      loose_cens <- loose_cens + sum(sz$censored)
      late_loose <- late_loose + sum(og)
      next
    }
    miss <- c(miss, to_input(which(sz$missing)))
    cens <- c(cens, to_input(which(sz$censored)))
    late <- c(late, to_input(which(og)))
  }
  miss <- unique(miss[!is.na(miss)])
  cens <- setdiff(unique(cens[!is.na(cens)]), miss)
  nonfin <- setdiff(unique(nonfin[!is.na(nonfin)]), c(miss, cens))
  brk <- setdiff(unique(brk[!is.na(brk)]), c(miss, cens, nonfin))
  list(
    missing = miss,
    censored = cens,
    nonfinite = nonfin,
    breaks = brk,
    loose_missing = as.integer(loose_miss),
    loose_censored = as.integer(loose_cens),
    late = setdiff(unique(late[!is.na(late)]), c(miss, cens, nonfin, brk)),
    late_loose = as.integer(late_loose),
    late_n = as.integer(late_n)
  )
}

# The "Removed n rows" warning for layer `i` (mark `mark`): `n` rows not drawn,
# `n_cens` of them censored. The counts ride on the condition (`n_rows`,
# `n_censored`, `layer`, `mark`) so an animation can collect the warnings of its
# keyframes and give one per layer instead (`.removed_rows_tally()`).
# The user-facing function a layer came from, for summaries, messages and alt
# text: the one it recorded (`LayerSpec@constructor`), else, for a layer read
# from a spec written before layers recorded it, the best guess from its mark
# and stat (`.derived_constructor()`).
.layer_constructor <- function(layer) {
  ctor <- layer@constructor
  if (.is_string(ctor) && nzchar(ctor)) ctor else .derived_constructor(layer)
}

# The constructor a layer's mark and stat point to: the stat's constructor
# (the stat registry's `fn`: `mark_histogram()` for a bar binned by its stat,
# not `mark_bar()`), `mark_pie()` for a bar marked as a pie, `mark_path()` for
# an unsorted line, else the mark's own (the mark registry's `constructor`).
.derived_constructor <- function(layer) {
  stat <- layer@stat
  if (!is.null(.stat_spec(stat)$fn)) {
    .stat_constructor(stat, layer@mark, layer@stat_params)
  } else if (identical(layer@mark, "bar") && isTRUE(layer@stat_params$pie)) {
    "mark_pie"
  } else if (identical(layer@mark, "line") && isFALSE(layer@stat_params$sort)) {
    "mark_path"
  } else {
    .mark_spec(layer@mark)$constructor %||% paste0("mark_", layer@mark)
  }
}

# The constructor of resolved layer `L` (it carries its layer's, from
# `.resolve_layer()`).
.L_constructor <- function(L) {
  ctor <- L$constructor
  if (.is_string(ctor) && nzchar(ctor)) ctor else paste0("mark_", L$mark)
}

#
# `n_nonfinite` of the rows are ones the layer's stat could not use (a
# non-finite value, e.g. a zero on a log axis) and `n_breaks` ones outside a
# histogram's explicit breaks; they join the same warning, so a layer warns
# once however many reasons and facet panels its rows were removed for. The
# warning then also has class `vellumplot_nonfinite_rows`.
.warn_removed_rows <- function(
  n,
  n_cens,
  i,
  mark,
  n_nonfinite = 0L,
  n_breaks = 0L
) {
  if (n <= 0L) {
    return(invisible())
  }
  n_miss <- n - n_cens - n_nonfinite - n_breaks
  # Missing and censored values are named together, in ggplot2's wording
  # ("missing values or values outside the scale range"), whichever of the
  # two the rows hold.
  kinds <- c(
    if (n_miss > 0L || n_cens > 0L) "missing",
    if (n_nonfinite > 0L) "non-finite"
  )
  outside <- c(
    if (n_miss > 0L || n_cens > 0L) "the scale range",
    if (n_breaks > 0L) "the bin breaks"
  )
  parts <- c(
    if (length(kinds)) paste(paste(kinds, collapse = " or "), "values"),
    if (length(outside)) {
      paste("values outside", paste(outside, collapse = " or "))
    }
  )
  what <- paste(
    parts,
    collapse = if (length(kinds) > 1L || length(outside) > 1L) {
      ", or "
    } else {
      " or "
    }
  )
  cli::cli_warn(
    "Removed {n} row{?s} containing {what} (layer {i}, {.fn {mark}}).",
    class = c(
      "vellumplot_missing_rows",
      if (n_nonfinite > 0L) "vellumplot_nonfinite_rows"
    ),
    n_rows = as.integer(n),
    n_censored = as.integer(n_cens),
    n_nonfinite = as.integer(n_nonfinite),
    n_breaks = as.integer(n_breaks),
    layer = as.integer(i),
    mark = mark
  )
}

# `.missing_size_rows()` and `.missing_linewidth_rows()` for layer `i` of
# built panel `p`, against the scales the compile maps it with: the panel's
# own (an independent scale) or the shared one. The one tally of size and
# linewidth drops, used by the compile warning and by `spec_diagnose()`'s
# report, so the two count the same rows.
.panel_size_drops <- function(p, i, shared) {
  L <- p$resolved[[i]]
  csc <- p$aes_sc$color %||% shared$color
  sz <- .missing_size_rows(
    L,
    p$aes_sc$size %||% shared$size,
    csc,
    p$aes_sc$shape %||% shared$shape
  )
  lw <- .missing_linewidth_rows(
    L,
    p$aes_sc$linewidth %||% shared$linewidth,
    list(x = p$x_sc %||% shared$x, y = p$y_sc %||% shared$y),
    csc
  )
  if (!length(lw$missing)) {
    return(sz)
  }
  if (!length(sz$missing)) {
    return(lw)
  }
  list(missing = sz$missing | lw$missing, censored = sz$censored | lw$censored)
}

# The rows of layer `L` whose mapped colour is missing through the colour
# scale `csc` (`.colour_missing()`), as `missing` (the value is `NA`) and
# `censored` (a value outside the limits); NULL when `L` maps no colour.
.missing_colour_split <- function(L, csc, n) {
  .missing_split(.colour_missing(L, csc, n), L$values$color, n)
}

# Rows `gone` (or NULL) split by their values `v` into `missing` (the value is
# `NA`) and `censored` (a value outside the limits).
.missing_split <- function(gone, v, n) {
  if (is.null(gone)) {
    return(NULL)
  }
  raw <- is.na(rep_len(v, n))
  list(missing = gone & raw, censored = gone & !raw)
}

# Two `missing` / `censored` splits (either NULL) as one: a row is missing
# when either says so, and censored when either censors it and neither
# finds it missing.
.or_split <- function(a, b) {
  if (is.null(a) || is.null(b)) {
    return(a %||% b)
  }
  miss <- a$missing | b$missing
  list(missing = miss, censored = (a$censored | b$censored) & !miss)
}

# Per row of resolved layer `L`, is its mapped linewidth (through the
# linewidth scale `sc`) missing, so that it is not drawn? `missing`: the
# value is `NA`; `censored`: a value the scale's `oob` censors. A segment
# drops such a row; a line or a step only at either end of a series, as
# ggplot2 removes them there and keeps an interior one (`.draw_var_width_line()`
# thins the line there instead). A line or step likewise drops a row at a
# series end whose colour is missing through the colour scale `csc`
# (`.colour_missing()`); a segment needs no colour. The series are ordered as
# the emitter orders them, on the positions the panel scales `pos` map.
.missing_linewidth_rows <- function(L, sc, pos, csc = NULL) {
  none <- list(missing = logical(0), censored = logical(0))
  n <- L$n
  v <- L$values$linewidth
  if (!isTRUE(n > 0L) || !isTRUE(.mark_has(L$mark, "linewidth_rows"))) {
    return(none)
  }
  lw <- if (!is.null(sc) && !is.null(v) && length(v) %in% c(1L, n)) {
    v <- rep_len(v, n)
    gone <- !is.finite(rep_len(as.numeric(sc$map(v)), n))
    list(missing = gone & is.na(v), censored = gone & !is.na(v))
  }
  cl <- if (!identical(L$mark, "segment")) .missing_colour_split(L, csc, n)
  if (is.null(lw) && is.null(cl)) {
    return(none)
  }
  miss <- (lw$missing %||% FALSE) | (cl$missing %||% FALSE)
  cens <- ((lw$censored %||% FALSE) | (cl$censored %||% FALSE)) & !miss
  gone <- rep_len(miss | cens, n)
  if (!any(gone)) {
    return(list(missing = gone, censored = gone))
  }
  if (!identical(L$mark, "segment")) {
    xn <- rep_len(pos$x$map(L$values$x), n)
    yn <- rep_len(pos$y$map(L$values$y), n)
    ends <- rep(FALSE, n)
    for (idx in .series_groups(L, n, list())) {
      o <- if (identical(L$mark, "step")) {
        idx[order(xn[idx])]
      } else {
        .line_vertex_order(L, idx, xn, yn)
      }
      keep <- which(!gone[o])
      if (!length(keep)) {
        ends[o] <- TRUE
        next
      }
      out <- seq_along(o) < keep[1L] | seq_along(o) > keep[length(keep)]
      ends[o[out]] <- TRUE
    }
    gone <- gone & ends
  }
  list(missing = gone & miss, censored = gone & !miss)
}

# Per row of resolved layer `L`, is its size missing, so that its emitter draws
# nothing for it? `missing`: the value is `NA` (or a constant
# `size = NA`); `censored`: a value the size scale `sc` maps to `NA`, i.e. one
# its `oob = "censor"` puts outside the limits. Mirrors `.aes_size()`. A point
# (not a dot plot's dot) is also not drawn when its colour is missing through
# the colour scale `csc` (`.colour_missing()`) or its shape through the shape
# scale `ssc` (`.shape_missing()`), as `.emit_point()` skips it.
.missing_size_rows <- function(L, sc, csc = NULL, ssc = NULL) {
  none <- list(missing = logical(0), censored = logical(0))
  n <- L$n
  if (!isTRUE(n > 0L) || !isTRUE(.mark_has(L$mark, "size_drop"))) {
    return(none)
  }
  cl <- if (identical(L$mark, "point") && !identical(L$stat, "dotplot")) {
    .or_split(
      .missing_colour_split(L, csc, n),
      .missing_split(
        .shape_missing(L, ssc, n),
        L$values$shape %||% L$params$shape,
        n
      )
    )
  }
  sz <- .missing_size_only(L, sc, n)
  if (is.null(cl)) {
    return(sz)
  }
  if (!length(sz$missing)) {
    return(cl)
  }
  miss <- sz$missing | cl$missing
  list(missing = miss, censored = (sz$censored | cl$censored) & !miss)
}

# The size half of `.missing_size_rows()`.
.missing_size_only <- function(L, sc, n) {
  none <- list(missing = logical(0), censored = logical(0))
  v <- L$values$size
  if (!is.null(sc) && !is.null(v)) {
    if (!length(v) %in% c(1L, n)) {
      return(none)
    }
    v <- rep_len(v, n)
    mapped <- rep_len(sc$map(v), n)
  } else {
    v <- L$params$size
    if (is.null(v) || !(is.numeric(v) || all(is.na(v)))) {
      return(none)
    }
    v <- rep_len(v, n)
    mapped <- as.numeric(v)
  }
  gone <- !is.finite(mapped)
  if (identical(L$mark, "sf")) {
    has_point <- vapply(
      L$sf %||% vector("list", n),
      function(prims) {
        any(vapply(prims, function(p) identical(p$kind, "point"), logical(1)))
      },
      logical(1)
    )
    gone <- gone & rep_len(has_point, n)
  }
  list(missing = gone & is.na(v), censored = gone & !is.na(v))
}

# Which table a resolved layer's rows come from, and where they sit in it -- the
# provenance row-key mapping (see `R/provenance.R`). `idx` is the panel subset's
# row indices into that table (the plot data, or the layer's own `data =`).
# Emitters refine provenance with indices *into the resolved layer*; `per_row`
# says whether those map one-to-one onto `idx` (the layer kept its input rows, in
# order: identity stat and one element per row) or not (a stat aggregated them,
# or a layout mark made its own rows), in which case every element keys to the
# whole panel subset. A row-preserving stat (dot plot, outlier callout, window,
# ...) reorders or filters the rows but records which input row(s) each output
# row stands for (`L$stat_map$members`); `members` carries that through, so each
# element still names its own source rows. A summarising stat's output rows
# keep the input rows each one summarises (`L$stat_map$element_rows`) as
# `elements`: the layer still keys the panel subset whole, but each drawn
# element (a bar, a bin, a box) can name its own rows.
.layer_source <- function(L, layer, i, idx) {
  members <- L$stat_map$members
  if (!is.null(members) && (.is_layout_layer(L) || length(members) != L$n)) {
    members <- NULL
  }
  elements <- if (is.null(members)) L$stat_map$element_rows
  if (
    !is.null(elements) &&
      (.is_layout_layer(L) ||
        .element_rows_n(elements) != L$n ||
        .element_rows_beyond(elements, length(idx)))
  ) {
    elements <- NULL
  }
  list(
    name = if (is.null(layer@data)) {
      "plot"
    } else {
      # the plot context keeps the user's layer order when the plan sorted
      # the layers by `z`
      paste0("layer:", .ctx_plot()$layer_order[i] %||% i)
    },
    rows = as.integer(idx),
    members = members,
    elements = elements,
    per_row = !is.null(members) ||
      (!isTRUE(L$aggregated) &&
        !.is_layout_layer(L) &&
        isTRUE(L$n == length(idx)))
  )
}

# Whether element rows (a list, or `.group_rows()`) name a row past `n`. The
# compact form holds each group's rows once, so it is checked per group.
.element_rows_beyond <- function(x, n) {
  lst <- if (.is_group_rows(x)) x$rows else x
  any(vapply(lst, function(r) length(r) && max(r) > n, logical(1)))
}

# A layout mark (sankey, chord, hierarchy, venn, waffle) computes its own
# elements -- nodes, sectors, cells -- from the data, so its rows never map
# one-to-one onto the input rows, even when the counts happen to agree.
.is_layout_layer <- function(L) {
  !is.null(L$sankey) ||
    !is.null(L$chord) ||
    !is.null(L$hierarchy) ||
    L$mark %in% c("venn", "waffle")
}

# The limits function `fun` of position scale `aesthetic` (its spec `sc`)
# called on the trained range `rng`, checked to return two numbers (an `NA`
# end is taken from the data). As in ggplot2 the range runs in the order of
# the scale's transform: high to low on a reversed or decreasing one
# (`scale_x_reverse()`), whose limits are read in that order too
# (`.stat_limits()`).
.limits_from_function <- function(fun, rng, aesthetic, sc = NULL) {
  rng <- sort(as.numeric(rng))
  tr <- .resolve_trans(sc)
  ends <- suppressWarnings(tr$transform(rng))
  if (isTRUE(tr$flip) || isTRUE(ends[1] > ends[2])) {
    rng <- rev(rng)
  }
  lim <- fun(rng)
  if (
    length(lim) != 2L ||
      !(is.numeric(lim) || all(is.na(lim))) ||
      inherits(lim, c("Date", "POSIXt", "difftime"))
  ) {
    cli::cli_abort(
      c(
        "The {.field {aesthetic}} scale's {.arg limits} function must return two numbers.",
        i = "It returned {.obj_type_friendly {lim}}."
      ),
      call = NULL
    )
  }
  as.numeric(lim)
}

# Build the panels with their resolved layers (per-panel data subset), then
# train scales honouring the resolve lattice: every scale is shared by default;
# position is independent per panel (wrap) / per column-row (grid) when free,
# and a non-position scale set to "independent" (`resolve_scale(color = )`) is
# trained per panel, into `p$aes_sc`.
.build_panels <- function(
  spec,
  frozen_scales = NULL,
  limits = attr(frozen_scales, "limits")
) {
  spec <- .settle_constants(spec)
  # the mappings evaluated on each layer's whole data, before the facet split
  spec <- .materialise_mappings(spec)
  # Mark labels measured while resolving (a chord's label room) take this
  # plot's theme font, whoever builds the panels: the draw, a
  # composition plan, an animation's frozen scales. So the build runs in a
  # copy of the caller's context with that font (R/context.R), dropped after.
  bctx <- .ctx_for_build(.ctx_now(), .text_font_of(.theme_of(spec)))
  old_ctx <- .ctx_bind(bctx)
  on.exit(.ctx_bind(old_ctx), add = TRUE)
  fa <- .facet_assign(spec)
  # The panel grid and facet layout, for the date-break label fit
  # (`.axis_label_fit()`), which lays the panels out with their strips.
  .ctx_set_panel_grid(bctx, c(R = fa$R %||% 1L, C = fa$C %||% 1L), fa)
  # a frozen-scale compile (an animation's keyframe) shares every scale (see
  # below), and its bins the range of every state (`.frozen_bin_range()`)
  free <- if (is.null(frozen_scales)) {
    .free_position_aes(spec)
  } else {
    c(x = FALSE, y = FALSE)
  }
  resolved <- .resolve_panels(
    spec,
    fa,
    free,
    bin_range = attr(frozen_scales, "bin_range"),
    limits = limits
  )
  panels <- lapply(seq_along(fa$panels), function(i) {
    p <- fa$panels[[i]]
    p$resolved <- resolved[[i]]
    # the scale ranges a marginal histogram bins over
    p$bin_range <- attr(resolved[[i]], "bin_range")
    p
  })
  panels <- .share_dodge_n(panels)

  all_res <- unlist(lapply(panels, function(p) p$resolved), recursive = FALSE)
  zero_x <- .needs_zero(all_res, "x")
  zero_y <- .needs_zero(all_res, "y")
  # Every axis/legend title, resolved once (scale name > labs > mapping), and
  # read by the trainers, the alt text and the lint summary. See .plot_titles().
  titles <- .plot_titles(spec, all_res)

  # Whether the horizontal (`free_x`) and vertical (`free_y`) axes as drawn
  # vary by panel, which the layout reads; `free` above names the aesthetics.
  free_x <- .resolve_for(spec, "x") == "independent"
  free_y <- .resolve_for(spec, "y") == "independent"

  # Shared scales (x, y, colour, size) trained on the pooled data. Colour/size
  # are always taken from here; x/y are used unless the aesthetic is free.
  # For a frozen-scale compile (a keyframe of an animation), the scales were
  # trained once over every state and are injected here instead of retrained, and
  # every aesthetic is shared (a frozen animation never has free/independent
  # scales) so axis breaks don't move between frames -- the non-reactive contract.
  # An animation's pass that freezes the scales (`limits` given, no frozen
  # scales) keeps only each state's resolved layers, so its scales train
  # under the limits for all the data: a limits function is never called
  # for one state's range. Its elements are not censored after the stat
  # (below); the keyframes censor them against the frozen limits.
  tspec <- if (!is.null(limits) && is.null(frozen_scales)) {
    .spec_with_limits(spec, limits)
  } else {
    spec
  }
  if (is.null(frozen_scales)) {
    caps <- .time_caps_mark()
    shared <- .train_scales(tspec, all_res, titles = titles)
    # a free axis is drawn from each panel's own scale, not the pooled one
    .drop_time_caps(caps, names(free)[free])
  } else {
    shared <- frozen_scales
    free_x <- FALSE
    free_y <- FALSE
  }

  # Group resolved layers for free training: per panel (wrap) or per grid
  # column / row (`.free_grid_side()`).
  group_res <- function(sel) {
    unlist(lapply(panels[sel], function(p) p$resolved), recursive = FALSE)
  }
  co <- .coord_of(spec)
  # the date-break fit of a free axis estimates its panel from the shared
  # legends and vertical axis
  fit_ctx <- function() {
    .axis_fit_ctx(spec, shared, titles, identical(co@kind, "flip"))
  }
  train_free <- function(aes, intercept, title, inc0, lim) {
    function(res) {
      values <- .axis_pool(res, aes, intercept)
      # An axis no layer maps (rules or a rug alone) stays the empty
      # axis the shared training gave it.
      if (is.null(values)) {
        return(shared[[aes]])
      }
      .train_axis(
        tspec,
        res,
        aes,
        title,
        include_zero = inc0,
        lim = lim,
        values = values,
        fit_ctx = fit_ctx
      )
    }
  }
  tx <- train_free("x", "xintercept", titles$title[["x"]], zero_x, co@xlim)
  ty <- train_free("y", "yintercept", titles$title[["y"]], zero_y, co@ylim)

  # A grid free scale is shared down a column (the horizontal axis's
  # aesthetic) / across a row (the vertical one's), so train it once per
  # column/row and reuse it rather than retraining for every panel.
  trainer <- list(x = tx, y = ty)
  side_sc <- list(x = list(), y = list())
  for (i in seq_along(panels)) {
    p <- panels[[i]]
    for (aes in c("x", "y")) {
      sc <- if (!free[[aes]]) {
        shared[[aes]]
      } else if (fa$type == "grid") {
        side <- .free_grid_side(spec, aes)
        key <- as.character(p[[side]])
        if (is.null(side_sc[[aes]][[key]])) {
          side_sc[[aes]][[key]] <- trainer[[aes]](group_res(vapply(
            panels,
            function(q) q[[side]] == p[[side]],
            logical(1)
          )))
        }
        side_sc[[aes]][[key]]
      } else {
        trainer[[aes]](p$resolved)
      }
      p[[paste0(aes, "_sc")]] <- sc
    }
    panels[[i]] <- p
  }

  # A box plot or density mark whose trained position scale moves its
  # values (bins, a squish, an infinite value) is summarised or estimated
  # again from the mapped values (`.stat_refit()`), and its `after_stat()`
  # channels with it; the shared legend scales those channels feed are
  # trained again, so they cover what the shapes draw. A frozen (animation)
  # compile keeps its scales: the animation refitted its pooled layers
  # against the frozen position scales and trained the legends from them
  # (`.freeze_scales()`), as each keyframe refits its boxes and density
  # marks here.
  changed <- character()
  for (i in seq_along(panels)) {
    psc <- list(
      x = panels[[i]]$x_sc %||% shared$x,
      y = panels[[i]]$y_sc %||% shared$y
    )
    rf <- .stat_refit_all(panels[[i]]$resolved, psc)
    panels[[i]]$resolved <- rf$resolved
    changed <- union(changed, rf$changed)
  }
  # A varwidth box plot sizes its boxes against the widest box of the
  # layer as drawn, so the widest is found once the refit has counted the
  # values the trained scales move (an infinite value on the panel edge).
  panels <- .share_varwidth_max(panels)
  if (length(changed) && is.null(frozen_scales)) {
    shared <- .retrain_legend_scales(
      shared,
      tspec,
      unlist(lapply(panels, function(p) p$resolved), recursive = FALSE),
      changed,
      titles
    )
  }

  # Independent non-position scales: each panel trains its own from its own
  # layers. Only with several panels, and never for a frozen (animation)
  # compile, whose frames must share every scale.
  independent <- if (is.null(frozen_scales) && length(panels) > 1L) {
    .independent_aes(spec)
  } else {
    character(0)
  }
  if (length(independent)) {
    for (i in seq_along(panels)) {
      panels[[i]]$aes_sc <- .train_panel_aes(
        spec,
        panels[[i]]$resolved,
        independent,
        titles
      )
    }
  }

  # The elements a position scale censors after the stat and position, once
  # the scales are trained (as ggplot2 maps them again then): not drawn.
  for (i in seq_along(panels)) {
    psc <- list(
      x = panels[[i]]$x_sc %||% shared$x,
      y = panels[[i]]$y_sc %||% shared$y
    )
    # (an animation's pass that freezes the scales leaves that to the
    # keyframes, which censor against the frozen limits)
    pspec <- if (is.null(limits) || !is.null(frozen_scales)) {
      .spec_with_trained_limits(spec, psc)
    } else {
      spec
    }
    panels[[i]]$resolved <- lapply(
      panels[[i]]$resolved,
      function(L) .drop_censored_elements(pspec, L, psc)
    )
  }

  # a half-eye layer's slabs share its tallest density over the panels,
  # estimated on the trained scales they are drawn on
  panels <- .share_slab_peak(panels, shared)

  # One "Removed n rows" warning per layer, for the rows removed before the
  # stat (missing or censored positions), the elements censored after it, and
  # those drawn without a mark because their size is missing, which needs the
  # trained scales.
  .warn_missing_positions(spec, panels, shared)
  .warn_lost_interactivity(spec, panels)

  list(
    fa = fa,
    panels = panels,
    scales = shared,
    titles = titles,
    free_x = free_x,
    free_y = free_y,
    independent = independent
  )
}

# The non-position aesthetics (registry scale names, e.g. "color", "size")
# whose scale the spec resolves as independent across panels.
.independent_aes <- function(spec) {
  keys <- .aes_legend_keys()
  keys[vapply(
    keys,
    function(k) identical(.resolve_for(spec, k), "independent"),
    logical(1)
  )]
}

# Train the `keys` scales on one panel's resolved layers, as `.train_scales()`
# does for the pooled data (the registry trainer, then any guides() override).
# A scale the panel gives no value to stays out of the result, so the panel
# falls back to the shared scale (and shows no legend of its own for it).
.train_panel_aes <- function(spec, resolved, keys, titles) {
  out <- list()
  for (k in keys) {
    e <- .AES_REGISTRY[[k]]
    sc <- .train_aes_scale(e, spec, resolved, titles)
    if (is.null(sc)) {
      next
    }
    ss <- .scale_for(spec, k)
    g <- (if (!is.null(ss)) ss@guide) %||% .default_guide(sc)
    if (!is.null(g)) {
      sc <- .apply_guide(sc, g)
    }
    out[[k]] <- sc
  }
  out
}

# The scale a panel's marks use for non-position aesthetic `key`: its own when
# the aesthetic is independent (see `.train_panel_aes()`), else the shared one.
.panel_scale <- function(built, panel, key) {
  panel$aes_sc[[key]] %||% built$scales[[key]]
}

# The strip text of panel `i` on one line, for titling its own legends: the
# wrap strip, or a grid's column and row strips joined by ", ".
.panel_label <- function(fa, i) {
  panel <- fa$panels[[i]]
  lab <- switch(
    fa$type,
    wrap = .label_text(fa$wrap_labels[[i]]),
    grid = paste(
      c(
        if (!is.null(fa$col_labels)) .label_text(fa$col_labels[[panel$c]]),
        if (!is.null(fa$row_labels)) .label_text(fa$row_labels[[panel$r]])
      ),
      collapse = ", "
    ),
    ""
  )
  gsub("\n", " ", lab %||% "")
}

.is_plain_title <- function(x) {
  is.character(x) && length(x) == 1L && !is.na(x) && nzchar(x)
}

# The legend guides of a faceted plot: the shared scales' guides (as
# `.legend_guides()` builds them), then each panel's guides for the
# aesthetics resolved as independent. A panel's own legend is drawn beside its
# panel by default (`position = "panel"`, tagged with the panel's index in
# `$panel`, see `.panel_legend_guides()`); one whose guide asks for another
# position (`guide_legend(position = "right")`) is collected with the shared
# legends, titled with the panel's strip text -- "title (panel)", or the panel
# alone for an untitled scale. Guides merge within one panel (a colour and a
# size legend of one variable), never across panels. With no independent
# aesthetic this is exactly `.legend_guides(built$scales)`. `collect = TRUE`
# moves every per-panel legend into the plot's legend (where the theme puts
# it), as if its guide had asked for that position: the fallback when legends
# beside each panel would leave the panels too narrow.
.facet_legend_guides <- function(built, collect = FALSE) {
  indep <- built$independent %||% character(0)
  if (collect) {
    unpanel <- function(sc) {
      if (identical(sc$guide_position, "panel")) {
        sc$guide_position <- NULL
      }
      sc
    }
    built$scales <- lapply(built$scales, function(sc) {
      if (is.null(sc)) sc else unpanel(sc)
    })
  }
  if (!length(indep)) {
    return(.legend_guides(built$scales))
  }
  shared <- built$scales
  shared[indep] <- list(NULL)
  out <- .legend_guides(shared)
  for (i in seq_along(built$panels)) {
    p <- built$panels[[i]]
    own <- p$aes_sc[intersect(indep, names(p$aes_sc))]
    # a panel with no values of a discrete aesthetic has no keys to show
    own <- Filter(
      function(sc) !identical(sc$type, "discrete") || length(sc$levels) > 0L,
      own
    )
    if (!length(own)) {
      next
    }
    label <- .panel_label(built$fa, i)
    own <- lapply(own, function(sc) {
      pos <- sc$guide_position %||% "panel"
      if (collect && identical(pos, "panel")) {
        sc$guide_position <- NULL
        pos <- "collected"
      }
      if (identical(pos, "panel")) {
        # beside its own panel, the legend needs no panel label
        return(.scale_set(sc, guide_position = pos))
      }
      # A plain-text title gains the panel; a rich-text or empty one gives way
      # to the panel label, which is what tells the legends apart.
      sc$name <- if (.is_plain_title(sc$name)) {
        paste0(sc$name, " (", label, ")")
      } else {
        label
      }
      sc
    })
    gs <- lapply(.legend_guides(own), function(g) {
      if (identical(.guide_position(g), "panel")) {
        g$panel <- i
      }
      g
    })
    out <- c(out, gs)
  }
  out
}

# The legends drawn beside panel `i`, from the guides placed "panel": a shared
# scale's (repeated beside every panel) and the panel's own (`$panel == i`).
.panel_legend_guides <- function(guides, i) {
  Filter(function(g) is.null(g$panel) || identical(g$panel, i), guides)
}
