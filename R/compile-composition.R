#' @include classes.R concat.R compile-layout.R compile-guides.R seam.R
NULL

# ============================================================================
# Patchwork-style aligned composition.
#
# Instead of giving each sub-plot its own grid (the independent fallback), the
# aligned path builds ONE vellum grid_layout for the whole figure: every
# sub-plot's panel sits on a shared `null` track, and the decoration tracks
# (axis title / labels, legend) are sized to the max across the relevant
# composition row/column. Because the panel tracks are shared, panel edges line
# up across sub-plots even when their axis labels differ (patchwork's killer
# feature). Identical legends are collected into one (guides = "collect").
#
# Phase scope: single-panel, non-polar, non-sf, free-aspect sub-plots on a
# regular grid. Faceted / polar / sf / fixed-aspect sub-plots fall back to the
# independent layout (see
# .compile_composition), where each is drawn through .draw_plot() (so an sf map
# is projected and its graticule drawn, which the aligned path does not do).
# ============================================================================

# Can every sub-plot be placed on the shared aligned grid?
.comp_alignable <- function(comp) {
  if (!length(comp@plots)) {
    return(FALSE)
  }
  if (!is.null(comp@design) || length(comp@insets)) {
    return(FALSE)
  }
  ok <- function(p) {
    S7::S7_inherits(p, PlotSpec) &&
      length(p@layers) > 0L &&
      is.null(p@facet) &&
      !identical(.coord_of(p)@kind, "polar") &&
      # An sf map is aspect-locked (respect = TRUE), like polar, and needs
      # projection + graticule that the aligned path never runs (`.plan_plot`
      # skips `.dp_setup_coord`). Fall back to the independent layout, where
      # `.draw_plot` projects it correctly.
      !identical(.coord_of(p)@kind, "sf") &&
      !.has_sf_layer(p) &&
      !.aspect_locked(p)
  }
  all(vapply(comp@plots, ok, logical(1)))
}

# Does a plot lock its panel's aspect (`coord_fixed()`, a Venn diagram, a
# theme `aspect.ratio`)? The shared grid gives every cell in a row / column the
# same panel track, so it would stretch such a panel to the track's shape (a
# Venn's circles drew as ellipses, VP-154). Rather than letterbox the panel
# inside the shared tracks -- which would break the alignment the grid is for
# anyway -- these cells take the independent layout, where `.draw_plot()`
# keeps the aspect inside its own cell, as polar and sf cells already do.
.aspect_locked <- function(p) {
  identical(.coord_of(p)@kind, "fixed") ||
    !is.null(.resolve_theme(.theme_of(p))[["aspect.ratio"]])
}

# Front half of .draw_plot(): everything needed to measure and place a plot,
# without drawing. Returns the resolved theme, built panels, guide list, coord
# flags and the per-plot layout (which carries the measured gutter sizes),
# and the plot's `scope` (`.comp_scope()`), which names what it draws. `ctx`
# is the compile context the plan is measured in (R/context.R: its text
# memo), NULL outside a compile (required, so a call that forgets it cannot
# silently measure outside its compile); the plan is made at the compile level, with
# no plot's draw state.
.plan_plot <- function(spec, scope = .scope_root(), ctx) {
  old_ctx <- .ctx_bind(.ctx_compile(ctx))
  on.exit(.ctx_bind(old_ctx), add = TRUE)
  spec <- .settle_constants(spec)
  rt <- .resolve_theme(.theme_of(spec))
  # keyed legend swatches for an interactive cell, as `.draw_plot()` sets
  rt[[".interactive"]] <- .spec_interactive(spec)
  built <- .build_panels(spec)
  guides <- .facet_legend_guides(built)
  co <- .coord_of(spec)
  flip <- identical(co@kind, "flip")
  # secondary axes only where a single plot draws them (VP-199)
  .check_sec_axis_compat(
    spec,
    built,
    flip,
    identical(co@kind, "polar"),
    identical(co@kind, "trans")
  )
  lay <- .build_layout(built, guides, spec@labels, rt, flip, co)
  list(
    spec = spec,
    scope = scope,
    rt = rt,
    built = built,
    guides = guides,
    co = co,
    flip = flip,
    lay = lay
  )
}

# The plans of an aligned composition's cells (`.plan_plot()`), each with its
# cell's scope from the composition's `scope` (`.comp_scope()`), measured in
# compile context `ctx`.
.comp_plans <- function(comp, scope = NULL, ctx) {
  lapply(seq_along(comp@plots), function(i) {
    .plan_plot(comp@plots[[i]], scope$plots[[i]] %||% .scope_root(), ctx)
  })
}

# Max of vellum units (`max()` is unreliable on units; pairwise `>` works, even
# across mm / grobwidth kinds). Empty -> 0 mm.
.umax <- function(units) {
  units <- Filter(Negate(is.null), units)
  if (!length(units)) {
    return(vellum::vl_unit(0, "mm"))
  }
  Reduce(function(a, b) if (b > a) b else a, units)
}

# Read a measured track size off a per-plot layout by role index (NA -> 0 mm).
.lay_w <- function(lay, idx) {
  if (length(idx) && !is.na(idx[1])) {
    lay$widths[idx[1]]
  } else {
    vellum::vl_unit(0, "mm")
  }
}
.lay_h <- function(lay, idx) {
  if (length(idx) && !is.na(idx[1])) {
    lay$heights[idx[1]]
  } else {
    vellum::vl_unit(0, "mm")
  }
}

# Where a sub-plot's own legends go in the aligned path: its guides split by
# side as its layout placed them (each guide's `position =`, else the theme's
# `legend.position`; nothing at all under `legend.position = "none"`). A legend
# beside its (single) panel, `position = "panel"`, joins the side the theme
# names for those. Returns the guide lists `left`, `right`, `top`, `bottom`
# (bands around the sub-plot's cell, or pooled into the figure's legend when
# guides are collected) and `inside` (over its panel, at `inside_at`, even when
# collecting).
.subplot_legend_groups <- function(plan) {
  lay <- plan$lay
  sides <- c("left", "right", "top", "bottom", "inside")
  out <- stats::setNames(rep(list(list()), length(sides)), sides)
  groups <- lay$legend_groups
  for (sd in sides) {
    out[[sd]] <- groups[[sd]] %||% list()
  }
  pl <- lay$panel_legends
  if (!is.null(pl) && length(pl$guides) && length(pl$guides[[1]])) {
    out[[pl$side]] <- c(out[[pl$side]], pl$guides[[1]])
  }
  out$inside_at <- lay$legend_inside %||% pl$inside
  out
}

# The outside sides (`.subplot_legend_groups()`) holding any legend.
.LEGEND_SIDES <- c("left", "right", "top", "bottom")
.subplot_legend_sides <- function(lg) {
  .LEGEND_SIDES[vapply(.LEGEND_SIDES, function(sd) length(lg[[sd]]) > 0L, NA)]
}

# Decompose a single-panel plan into canonical decoration bands + the panel.
# A sub-plot's legends take a band on the side each was placed (zero when
# guides are collected at the figure level, or for a side with none); `legends`
# says which sides hold any, so a figure adds a left / top / bottom legend
# track only where some sub-plot uses it. A secondary axis (VP-199) takes a
# label and a title band on the right (y) or top (x); `sec` says which of
# "x" / "y" the plot has, so a figure adds those tracks only in a row / column
# where some sub-plot draws one.
.plot_bands <- function(plan, collect) {
  lay <- plan$lay
  z <- vellum::vl_unit(0, "mm")
  lg <- .subplot_legend_groups(plan)
  sides <- if (collect) character(0) else .subplot_legend_sides(lg)
  legw <- function(sd) {
    if (sd %in% sides) .legend_width(lg[[sd]], plan$rt) else z
  }
  legh <- function(sd) {
    if (sd %in% sides) .legend_height(lg[[sd]], plan$rt) else z
  }
  list(
    legends = sides,
    sec = c("x", "y")[c(!is.na(lay$x2labels_row), !is.na(lay$y2labels_col))],
    L_legend = legw("left"),
    T_legend = legh("top"),
    B_legend = legh("bottom"),
    L_ytitle = .lay_w(lay, lay$ytitle_col),
    L_ylabels = .lay_w(lay, lay$ylabels_col[1]),
    R_y2labels = .lay_w(lay, lay$y2labels_col),
    R_y2title = .lay_w(lay, lay$y2title_col),
    R_legend = legw("right"),
    T_tag = .lay_h(lay, lay$tag_row),
    T_title = .lay_h(lay, lay$title_row),
    T_subtitle = .lay_h(lay, lay$subtitle_row),
    T_x2title = .lay_h(lay, lay$x2title_row),
    # (wrapped to the cell's width, `.comp_wrap_x()`)
    T_x2labels = lay$x2labels_h %||% .lay_h(lay, lay$x2labels_row),
    # (wrapped to the cell's width, `.comp_wrap_x()`)
    B_xlabels = lay$xlabels_h %||% .lay_h(lay, lay$xlabels_row[1]),
    B_xtitle = .lay_h(lay, lay$xtitle_row),
    B_caption = .lay_h(lay, lay$caption_row)
  )
}

# Recycle a relative-size vector to length n (NULL -> all 1).
.size_weights <- function(v, n) {
  if (is.null(v)) {
    return(rep(1, n))
  }
  rep_len(as.numeric(v), n)
}

# Build the shared figure grid: width/height track vectors plus, for each
# sub-plot, the global track indices its pieces draw into (`map`). Also returns
# the collected guide list and the figure-band row indices. `up`: the
# composition's parent collected its legend (its placement's `up`,
# `.comp_place()`), so it lays out none of its own.
.composition_grid <- function(plans, comp, collect, rt0, up = FALSE) {
  nr <- as.integer(comp@nrow)
  nc <- as.integer(comp@ncol)
  bands <- lapply(plans, .plot_bands, collect = collect)
  cell <- lapply(seq_along(plans), .comp_cell, comp = comp)
  in_col <- function(c) which(vapply(cell, function(e) e$c == c, logical(1)))
  in_row <- function(r) which(vapply(cell, function(e) e$r == r, logical(1)))

  # per-column shared left/right widths; per-row shared top/bottom heights.
  # A left / top / bottom legend track exists only in a column / row where some
  # sub-plot puts a legend there (decided by presence, not measured size).
  uses <- function(ix, sd) {
    any(vapply(bands[ix], function(b) sd %in% b$legends, NA))
  }
  # Likewise a secondary axis's label + title tracks (VP-199): only in a
  # column (y) / row (x) where some sub-plot draws one, sized to the largest,
  # so its neighbours without one keep their panels aligned with it.
  uses_sec <- function(ix, axis) {
    any(vapply(bands[ix], function(b) axis %in% b$sec, NA))
  }
  Lyt <- Lyl <- Rleg <- Lleg <- Ry2l <- Ry2t <- vector("list", nc)
  for (c in seq_len(nc)) {
    ix <- in_col(c)
    Lyt[[c]] <- .umax(lapply(bands[ix], `[[`, "L_ytitle"))
    Lyl[[c]] <- .umax(lapply(bands[ix], `[[`, "L_ylabels"))
    Rleg[[c]] <- .umax(lapply(bands[ix], `[[`, "R_legend"))
    if (uses(ix, "left")) {
      Lleg[[c]] <- .umax(lapply(bands[ix], `[[`, "L_legend"))
    }
    if (uses_sec(ix, "y")) {
      Ry2l[[c]] <- .umax(lapply(bands[ix], `[[`, "R_y2labels"))
      Ry2t[[c]] <- .umax(lapply(bands[ix], `[[`, "R_y2title"))
    }
  }
  Ttag <- Ttit <- Tsub <- Bxl <- Bxt <- Bcap <- vector("list", nr)
  # The composition's own auto-tags (`tag_levels`) take a band above each row
  # of cells, as tall as the row's tallest tag measured as drawn (rotated by
  # the plot.tag element's angle), like a plot's own tag track (VP-142).
  # Before, they were drawn over the top-left corner of each panel.
  ctags <- .comp_tags(comp, length(plans), rt0)
  Ctag <- vector("list", nr)
  Tleg <- Bleg <- Tx2t <- Tx2l <- vector("list", nr)
  for (r in seq_len(nr)) {
    ix <- in_row(r)
    if (uses(ix, "top")) {
      Tleg[[r]] <- .umax(lapply(bands[ix], `[[`, "T_legend"))
    }
    if (uses_sec(ix, "x")) {
      Tx2t[[r]] <- .umax(lapply(bands[ix], `[[`, "T_x2title"))
      Tx2l[[r]] <- .umax(lapply(bands[ix], `[[`, "T_x2labels"))
    }
    if (uses(ix, "bottom")) {
      Bleg[[r]] <- .umax(lapply(bands[ix], `[[`, "B_legend"))
    }
    if (!is.null(ctags)) {
      Ctag[[r]] <- .umax(lapply(ix, function(i) {
        .track_h_band(rt0[["plot.tag"]], ctags[i], .PAD_MM, NA_real_)
      }))
    }
    Ttag[[r]] <- .umax(lapply(bands[ix], `[[`, "T_tag"))
    Ttit[[r]] <- .umax(lapply(bands[ix], `[[`, "T_title"))
    Tsub[[r]] <- .umax(lapply(bands[ix], `[[`, "T_subtitle"))
    Bxl[[r]] <- .umax(lapply(bands[ix], `[[`, "B_xlabels"))
    Bxt[[r]] <- .umax(lapply(bands[ix], `[[`, "B_xtitle"))
    Bcap[[r]] <- .umax(lapply(bands[ix], `[[`, "B_caption"))
  }

  gap <- vellum::vl_unit(rt0[["panel.spacing"]] %||% 5, "mm")
  wts_w <- .size_weights(comp@widths, nc)
  wts_h <- .size_weights(comp@heights, nr)

  # The collected legend goes where the composition theme's `legend.position`
  # puts it, as patchwork's does: a column left / right of the cells, or a row
  # above / below them; "none" drops it (VP-62).
  # A nested composition whose parent collects its legend (`up`, VP-194)
  # draws none: its cells still leave their legends out.
  up <- isTRUE(up)
  figguides <- if (collect && !up) .pool_guides(plans) else list()
  figside <- .fig_legend_side(rt0)
  if (identical(figside, "none")) {
    figguides <- list()
  }
  has_fig <- length(figguides) > 0L

  # --- columns -------------------------------------------------------------
  W <- .tracks()
  ytitle_col <- ylabels_col <- panel_col <- rleg_col <- integer(nc)
  lleg_col <- y2labels_col <- y2title_col <- rep(NA_integer_, nc)
  figlegend_col <- NA_integer_
  if (has_fig && identical(figside, "left")) {
    figlegend_col <- .tk_add(W, .legend_width(figguides, rt0))
    .tk_add(W, gap)
  }
  for (c in seq_len(nc)) {
    if (!is.null(Lleg[[c]])) {
      lleg_col[c] <- .tk_add(W, Lleg[[c]])
    }
    ytitle_col[c] <- .tk_add(W, Lyt[[c]])
    ylabels_col[c] <- .tk_add(W, Lyl[[c]])
    panel_col[c] <- .tk_add(W, vellum::vl_unit(wts_w[c], "null"))
    # (a secondary y axis just right of the panel: labels, then title, inside
    # the right legend, as in a single plot)
    if (!is.null(Ry2l[[c]])) {
      y2labels_col[c] <- .tk_add(W, Ry2l[[c]])
      y2title_col[c] <- .tk_add(W, Ry2t[[c]])
    }
    rleg_col[c] <- .tk_add(W, Rleg[[c]])
    if (c < nc) .tk_add(W, gap)
  }
  if (has_fig && identical(figside, "right")) {
    .tk_add(W, gap)
    figlegend_col <- .tk_add(W, .legend_width(figguides, rt0))
  }

  # --- rows ----------------------------------------------------------------
  H <- .tracks()
  figtitle_row <- if (!is.null(comp@labels$title)) {
    .tk_add(
      H,
      .track_h_band(
        rt0[["plot.title"]],
        comp@labels$title,
        2 * .PAD_MM,
        NA_real_
      )
    )
  } else {
    NA_integer_
  }
  figsubtitle_row <- if (!is.null(comp@labels$subtitle)) {
    .tk_add(
      H,
      .track_h_band(
        rt0[["plot.subtitle"]],
        comp@labels$subtitle,
        .PAD_MM,
        NA_real_
      )
    )
  } else {
    NA_integer_
  }
  figlegend_row <- NA_integer_
  if (has_fig && identical(figside, "top")) {
    figlegend_row <- .tk_add(H, .legend_height(figguides, rt0))
    .tk_add(H, gap)
  }
  tag_row <- title_row <- subtitle_row <- integer(nr)
  panel_row <- xlabels_row <- xtitle_row <- caption_row <- integer(nr)
  tleg_row <- bleg_row <- ctag_row <- rep(NA_integer_, nr)
  x2title_row <- x2labels_row <- rep(NA_integer_, nr)
  for (r in seq_len(nr)) {
    if (!is.null(Ctag[[r]])) {
      ctag_row[r] <- .tk_add(H, Ctag[[r]])
    }
    tag_row[r] <- .tk_add(H, Ttag[[r]])
    title_row[r] <- .tk_add(H, Ttit[[r]])
    subtitle_row[r] <- .tk_add(H, Tsub[[r]])
    if (!is.null(Tleg[[r]])) {
      tleg_row[r] <- .tk_add(H, Tleg[[r]])
    }
    # (a secondary x axis just above the panel: title outermost, then labels,
    # inside the top legend, as in a single plot)
    if (!is.null(Tx2t[[r]])) {
      x2title_row[r] <- .tk_add(H, Tx2t[[r]])
      x2labels_row[r] <- .tk_add(H, Tx2l[[r]])
    }
    panel_row[r] <- .tk_add(H, vellum::vl_unit(wts_h[r], "null"))
    xlabels_row[r] <- .tk_add(H, Bxl[[r]])
    xtitle_row[r] <- .tk_add(H, Bxt[[r]])
    if (!is.null(Bleg[[r]])) {
      bleg_row[r] <- .tk_add(H, Bleg[[r]])
    }
    caption_row[r] <- .tk_add(H, Bcap[[r]])
    if (r < nr) .tk_add(H, gap)
  }
  if (has_fig && identical(figside, "bottom")) {
    .tk_add(H, gap)
    figlegend_row <- .tk_add(H, .legend_height(figguides, rt0))
  }
  figcaption_row <- if (!is.null(comp@labels$caption)) {
    .tk_add(
      H,
      .track_h_band(
        rt0[["plot.caption"]],
        comp@labels$caption,
        .PAD_MM,
        NA_real_
      )
    )
  } else {
    NA_integer_
  }

  map <- lapply(seq_along(plans), function(i) {
    e <- cell[[i]]
    list(
      panel_row = panel_row[e$r],
      panel_col = panel_col[e$c],
      ytitle_col = ytitle_col[e$c],
      ylabels_col = ylabels_col[e$c],
      xlabels_row = xlabels_row[e$r],
      xtitle_row = xtitle_row[e$r],
      x2labels_row = x2labels_row[e$r],
      x2title_row = x2title_row[e$r],
      y2labels_col = y2labels_col[e$c],
      y2title_col = y2title_col[e$c],
      tag_row = tag_row[e$r],
      ctag_row = ctag_row[e$r],
      title_row = title_row[e$r],
      subtitle_row = subtitle_row[e$r],
      caption_row = caption_row[e$r],
      # the cell's horizontal extent (its left legend / y title column through
      # its right legend column), which its own title bands span
      first_col = if (is.na(lleg_col[e$c])) ytitle_col[e$c] else lleg_col[e$c],
      last_col = rleg_col[e$c],
      legend_col = rleg_col[e$c],
      legend_cols = c(left = lleg_col[e$c], right = rleg_col[e$c]),
      legend_rows = c(top = tleg_row[e$r], bottom = bleg_row[e$r])
    )
  })

  list(
    widths = .tk_units(W),
    heights = .tk_units(H),
    ncol_total = length(W$u),
    map = map,
    tags = ctags,
    figguides = figguides,
    figlegend_side = figside,
    figlegend_col = figlegend_col,
    figlegend_row = figlegend_row,
    panel_row_span = c(min(panel_row), max(panel_row)),
    panel_col_span = c(min(panel_col), max(panel_col)),
    figtitle_row = figtitle_row,
    figsubtitle_row = figsubtitle_row,
    figcaption_row = figcaption_row
  )
}

# Where a composition's collected legend goes: the composition theme's
# `legend.position` ("right", the default, "left", "top", "bottom" or "none").
# An inside position has no cell to sit in, so it falls back to the right.
.fig_legend_side <- function(rt) {
  pos <- .legend_default_position(rt)
  if (
    is.character(pos) && length(pos) == 1L && pos %in% c(.LEGEND_SIDES, "none")
  ) {
    pos
  } else {
    "right"
  }
}

# A declarative key for a guide, so identical guides across sub-plots collapse to
# one (dedupe by spec, not by rendered grob, so robust to position/theme diffs).
# Only identical guides merge, as in patchwork (VP-175): the key covers the
# whole guide -- its kind, aesthetic and every value of its trained scale
# (title, levels or breaks and limits, labels, the resolved palette / sizes /
# shapes, the NA key, the key glyph and its style) -- so a manual palette
# beside the default one, or a point colour legend beside a bar fill legend
# with the same levels, stay two legends. Left out: closures and environments
# (the scale's `map`), which differ per sub-plot even when the guide draws the
# same, and the guide's position (`guide_legend(position =)`), since a
# collected legend is drawn on the composition's side whatever its cell asked.
.guide_key <- function(g) {
  rlang::hash(.guide_key_data(g))
}

# `x` without its functions, environments and guide positions (`position`,
# `guide_position`), at any depth.
.guide_key_data <- function(x) {
  if (!is.list(x)) {
    return(x)
  }
  keep <- !vapply(
    x,
    function(v) is.function(v) || is.environment(v),
    logical(1)
  )
  if (!is.null(names(x))) {
    keep <- keep & !names(x) %in% c("position", "guide_position")
  }
  lapply(x[keep], .guide_key_data)
}

# Pool guides across sub-plots, keeping the first of each distinct key. Only
# legends outside their panel contribute, from whichever side (see
# `.subplot_legend_groups()`); an inside one stays in its cell.
.pool_guides <- function(plans) {
  out <- list()
  seen <- character(0)
  for (p in plans) {
    lg <- .subplot_legend_groups(p)
    for (g in unlist(lg[.LEGEND_SIDES], recursive = FALSE)) {
      k <- .guide_key(g)
      if (!k %in% seen) {
        seen <- c(seen, k)
        out <- c(out, list(g))
      }
    }
  }
  out
}

# Draw one sub-plot's panel + axes + titles into the shared grid cells.
# `scope` is the cell's scope (`.comp_scope()`), which names its viewports and
# prefixes its mark keys. `ctx` is the compile context (R/context.R); the cell
# draws in a plot context of its own (the aligned path does not go through
# `.draw_plot`): its interaction (a cell declaring an interaction keys its
# marks, and a cell with a `filter_by()` tags its elements so a host scopes
# the filter to this view), its panel's size and its theme's default mark
# colours, for its marks and own legend. Nothing carries over to the next
# cell.
.draw_subplot_aligned <- function(
  scene,
  plan,
  gm,
  collect,
  panel_mm = NULL,
  scope = plan$scope,
  ctx
) {
  pctx <- .plot_ctx(ctx, plan$spec, scope, panel_mm = panel_mm)
  old_ctx <- .ctx_bind(pctx)
  on.exit(.ctx_bind(old_ctx), add = TRUE)
  built <- plan$built
  rt <- plan$rt
  panel <- built$panels[[1]]
  hv <- .hv_roles(panel$x_sc, panel$y_sc, plan$flip)
  hsc <- hv$h
  vsc <- hv$v
  psc <- list(
    x = panel$x_sc,
    y = panel$y_sc,
    color = built$scales$color,
    fill = built$scales$fill,
    size = built$scales$size,
    shape = built$scales$shape,
    pattern = built$scales$pattern,
    edge_width = built$scales$edge_width,
    linewidth = built$scales$linewidth,
    alpha = built$scales$alpha,
    linetype = built$scales$linetype,
    edge_color = built$scales$edge_color,
    edge_alpha = built$scales$edge_alpha,
    edge_linetype = built$scales$edge_linetype,
    flip = plan$flip,
    polar = NULL,
    sf_geographic = isTRUE(built$sf_geographic),
    sf_crs = built$sf_crs
  )
  # panel: background + marks. Named per cell and, like a single plot's cartesian
  # panel, carrying the scale descriptors + a clip-stable pan group, so a host can
  # map its pixels to data and zoom it on its own (axis-aware zoom, bind_scale()).
  cell <- .scope_unit(scope)
  co_g <- .coord_of(plan$spec)
  linear <- !identical(co_g@kind, "trans")
  scene <- vellum::push(
    scene,
    vellum::vl_viewport(
      row = gm$panel_row,
      col = gm$panel_col,
      xscale = hsc$domain,
      yscale = vsc$domain,
      clip = TRUE,
      name = .scope_name(scope, "panel-1-1"),
      meta = if (linear) .panel_meta(hsc, vsc, cell, rt),
      pannable = linear
    )
  )
  scene <- .draw_panel_bg(scene, hsc, vsc, rt)
  if (
    identical(co_g@kind, "sf") &&
      !is.null(co_g@graticule) &&
      !is.null(built$sf_crs)
  ) {
    scene <- .draw_graticule(
      scene,
      hsc,
      vsc,
      rt,
      built$sf_crs,
      isTRUE(built$sf_geographic),
      co_g@graticule
    )
  }
  # The cell id ("cell-<k>", numbered across the whole figure) prefixes the
  # cell's mark keys, as in the cell-by-cell layout (VP-167).
  pkey <- cell %||% NA_character_
  scene <- .compile_marks(scene, panel$resolved, psc, panel = pkey)
  # the cell's trained-scale summary for the lint rules, kept per cell in
  # the compile context as `.draw_plot()` keeps it (VP-254)
  lint <- .lint_scales_summary(built$scales, built$titles)
  .ctx_add_lint(pctx$compile, scope, lint)
  scene <- vellum::pop(scene)
  # axes + axis titles
  scene <- .draw_y_axis(
    scene,
    gm$panel_row,
    gm$ylabels_col,
    vsc,
    rt,
    keep = plan$lay$y_keep,
    scope = scope
  )
  scene <- .draw_x_axis(
    scene,
    gm$xlabels_row,
    gm$panel_col,
    hsc,
    rt,
    plan$lay$xwrap_mm %||% NA_real_,
    keep = plan$lay$x_keep,
    scope = scope
  )
  # Secondary axes on the opposite edges, in the tracks the shared grid gave
  # them (VP-199). Like a single plot's, they keep the plain guide.
  if (!is.null(vsc$sec) && !is.na(gm$y2labels_col)) {
    scene <- .draw_y_axis_sec(
      scene,
      gm$panel_row,
      gm$y2labels_col,
      vsc$sec,
      rt,
      scope = scope
    )
  }
  if (!is.null(hsc$sec) && !is.na(gm$x2labels_row)) {
    scene <- .draw_x_axis_sec(
      scene,
      gm$x2labels_row,
      gm$panel_col,
      hsc$sec,
      rt,
      plan$lay$x2wrap_mm %||% NA_real_,
      scope = scope
    )
  }
  # Axis names are scoped by the cell like its panel (VP-204).
  scene <- .draw_y_title(
    scene,
    gm$panel_row,
    gm$ytitle_col,
    vsc$name,
    rt,
    scope = scope
  )
  scene <- .draw_x_title(
    scene,
    gm$xtitle_row,
    gm$panel_col,
    hsc$name,
    rt,
    scope = scope
  )
  if (!is.null(vsc$sec) && !is.na(gm$y2title_col)) {
    scene <- .draw_y_title_sec(
      scene,
      gm$panel_row,
      gm$y2title_col,
      vsc$sec$name,
      rt,
      scope = scope
    )
  }
  if (!is.null(hsc$sec) && !is.na(gm$x2title_row)) {
    scene <- .draw_x_title_sec(
      scene,
      gm$x2title_row,
      gm$panel_col,
      hsc$sec$name,
      rt,
      scope = scope
    )
  }
  scene <- .draw_subplot_bands(scene, plan, gm)
  # per-sub-plot legends: inside its own panel cell, and (only when not
  # collecting) in the band on each side a legend was placed -- a vertical
  # stack beside the panel (left / right), a horizontal row above / below it.
  # The legends at the theme's own position keep the viewport name "legend",
  # scoped by the cell like its panel ("cell-2-legend", VP-222).
  lg <- .subplot_legend_groups(plan)
  vp_name <- function(pos) {
    if (identical(pos, plan$lay$legend_pos)) {
      "legend"
    } else {
      paste0("legend-", pos)
    }
  }
  if (length(lg$inside) && !is.null(lg$inside_at)) {
    scene <- .draw_legend_inside(
      scene,
      list(
        legend_inside = lg$inside_at,
        panel_row = gm$panel_row,
        panel_col = gm$panel_col,
        R = 1L,
        C = 1L
      ),
      lg$inside,
      rt,
      name = vp_name("inside"),
      scope = scope
    )
  }
  if (!collect) {
    for (sd in .subplot_legend_sides(lg)) {
      vertical <- sd %in% c("left", "right")
      at <- if (vertical) {
        list(row = gm$panel_row, col = gm$legend_cols[[sd]])
      } else {
        list(row = gm$legend_rows[[sd]], col = gm$panel_col)
      }
      scene <- .draw_legends(
        scene,
        at,
        lg[[sd]],
        rt,
        orient = if (vertical) "vertical" else "horizontal",
        name = vp_name(sd),
        scope = scope
      )
    }
  }
  scene
}

# A sub-plot's own tag / title / subtitle / caption (its `labs()`), drawn in
# the rows the shared grid reserved for them (the row's tallest band, so cells
# in a row keep their panels aligned), across the cell's own columns. Before,
# the rows were reserved but nothing was drawn into them (VP-119).
.draw_subplot_bands <- function(scene, plan, gm) {
  labels <- plan$spec@labels
  rt <- plan$rt
  col <- gm$first_col
  ncol <- gm$last_col - gm$first_col + 1L
  has <- function(x) !is.null(x) && !identical(x, "")
  if (has(labels$tag) && !is.na(plan$lay$tag_row)) {
    scene <- .draw_tag(scene, gm$tag_row, ncol, labels$tag, rt, col = col)
  }
  if (has(labels$title) && !is.na(plan$lay$title_row)) {
    scene <- .draw_title(
      scene,
      gm$title_row,
      ncol,
      labels$title,
      rt,
      col = col
    )
  }
  if (has(labels$subtitle) && !is.na(plan$lay$subtitle_row)) {
    scene <- .draw_subtitle(
      scene,
      gm$subtitle_row,
      ncol,
      labels$subtitle,
      rt,
      col = col
    )
  }
  if (has(labels$caption) && !is.na(plan$lay$caption_row)) {
    scene <- .draw_caption(
      scene,
      gm$caption_row,
      ncol,
      labels$caption,
      rt,
      col = col
    )
  }
  scene
}

# Figure-level title / subtitle / caption bands spanning the whole grid.
.draw_figure_bands <- function(scene, comp, glo, rt0) {
  if (!is.na(glo$figtitle_row)) {
    scene <- .draw_title(
      scene,
      glo$figtitle_row,
      glo$ncol_total,
      comp@labels$title,
      rt0
    )
  }
  if (!is.na(glo$figsubtitle_row)) {
    scene <- .draw_subtitle(
      scene,
      glo$figsubtitle_row,
      glo$ncol_total,
      comp@labels$subtitle,
      rt0
    )
  }
  if (!is.na(glo$figcaption_row)) {
    scene <- .draw_caption(
      scene,
      glo$figcaption_row,
      glo$ncol_total,
      comp@labels$caption,
      rt0
    )
  }
  scene
}

# Draw a composition into the current viewport (so nesting works): push the
# shared grid, draw figure bands, the collected legend, then each sub-plot.
# `page` is the (width, height) in inches of the box it is drawn into: the
# figure's for the top-level composition, its cell's for a nested one (VP-195);
# NULL when that is unknown. `scope` is the composition's scope
# (`.comp_scope()`), which names its cells and its collected legend; `place`
# its placement in its parent (`.comp_place()`), NULL at the top level. `ctx`
# is the compile context (R/context.R); the figure level (its collected
# legend) draws in a plot context of its own, each cell in its own.
.draw_composition <- function(
  scene,
  comp,
  page = NULL,
  scope,
  place = NULL,
  ctx
) {
  collect <- identical(comp@guides, "collect")
  up <- isTRUE(place$up)
  # (a nested composition whose legend its parent collected keeps the plans
  # made for that, `.comp_collect_up()`)
  plans <- place$plans %||% .comp_plans(comp, scope, ctx)
  # Figure-level chrome (title/subtitle/caption bands, the collected legend, panel
  # gap, tags) honours a theme set on the composition (compose_annotation(theme=)),
  # else the first themed sub-plot's (see `.comp_figure_theme()`). Sub-plots
  # resolve their own theme in `.plan_plot`.
  rt0 <- .resolve_theme(.comp_figure_theme(comp))
  # The collected legend keys its swatches (a hoverable element per series)
  # when any cell is interactive, as a single plot's legend does; before, it
  # never did (VP-152 review).
  rt0[[".interactive"]] <- any(vapply(
    plans,
    function(pl) .spec_interactive(pl$spec),
    NA
  ))
  glo <- .composition_grid(plans, comp, collect, rt0, up)
  # Default mark colours: each cell takes its own theme's; the collected
  # legend keys take the composition theme's, else the first sub-plot's, in
  # the figure level's own plot context, dropped afterwards.
  fig_ctx <- .plot_ctx(
    ctx,
    scope = scope,
    theme = if (!is.null(.theme_geom(comp@theme))) {
      comp@theme
    } else {
      .theme_of(plans[[1]]$spec)
    }
  )
  old_ctx <- .ctx_bind(fig_ctx)
  on.exit(.ctx_bind(old_ctx), add = TRUE)

  # The figure keeps the theme's `plot.margin` around its grid, as a single
  # plot does (`.dp_push_frame()`); before, the first row's panels touched the
  # top edge and the last column's the right edge (VP-50).
  m <- rep_len(rt0[["plot.margin"]] %||% 0, 4L) # (t, r, b, l) mm
  # nested next to its parent's figure band: no margin on that side (VP-168)
  m <- .comp_apply_band_trim(m, place$trim)
  # End tick labels of the cells on the figure's edge get the room the margin
  # and the tracks outside them cannot give, as a single plot's do (VP-138,
  # VP-140): the spacer widens the margin frame, so no grid index moves.
  if (!is.null(page)) {
    m0 <- m
    dropped <- character()
    wrap_x <- TRUE
    repeat {
      m <- m0
      # Long x tick labels wrap to their cell's panel width, as a single
      # plot's do (VP-188); the label rows grow, so the grid is laid out
      # again. The spacer narrows the panels, so with a left / right one the
      # labels wrap once more to the narrower panels.
      wraps <- function() {
        any(vapply(
          plans,
          function(pl) {
            !is.null(pl$lay$xlabels_h) || !is.null(pl$lay$x2labels_h)
          },
          NA
        ))
      }
      rewrap <- function(mm) {
        before <- wraps()
        plans <<- .comp_wrap_x(plans, glo, mm, page, enabled = wrap_x)
        if (before || wraps()) {
          glo <<- .composition_grid(plans, comp, collect, rt0, up)
        }
      }
      rewrap(m)
      sp <- .comp_overhang_spacer(comp, plans, glo, m, page)
      if (wraps() && sp[["l"]] + sp[["r"]] > 0) {
        rewrap(m + unname(sp[c("t", "r", "b", "l")]))
        sp <- .comp_overhang_spacer(comp, plans, glo, m, page)
      }
      m <- m + unname(sp[c("t", "r", "b", "l")])
      # Fixed rows that leave the panels too short first stop the long x
      # labels wrapping, then drop their optional rows one at a time, as a
      # single plot's do (VP-197), and the grid is laid out again.
      short <- .panel_short(.comp_panel_h_mm(glo, m, page))
      if (!short) {
        break
      }
      if (wrap_x && wraps()) {
        wrap_x <- FALSE
        next
      }
      d <- .comp_drop_overrun_row(comp, plans)
      if (is.null(d)) {
        break
      }
      comp <- d$comp
      plans <- d$plans
      dropped <- c(dropped, d$dropped)
      glo <- .composition_grid(plans, comp, collect, rt0, up)
    }
    .overrun_report(dropped, short)
    # Tick labels of a cell squeezed too small for them thin, as a single
    # plot's do (VP-189), and `check.overlap` applies, on the solved grid.
    plans <- .comp_tick_keep(plans, glo, m, page)
  }
  scene <- vellum::push(
    scene,
    vellum::vl_viewport(
      layout = vellum::grid_layout(
        c(
          vellum::vl_unit(m[4], "mm"),
          vellum::vl_unit(1, "null"),
          vellum::vl_unit(m[2], "mm")
        ),
        c(
          vellum::vl_unit(m[1], "mm"),
          vellum::vl_unit(1, "null"),
          vellum::vl_unit(m[3], "mm")
        )
      )
    )
  )
  scene <- vellum::push(scene, vellum::vl_viewport(row = 2, col = 2))
  scene <- vellum::push(
    scene,
    vellum::vl_viewport(layout = vellum::grid_layout(glo$widths, glo$heights))
  )
  scene <- .draw_figure_bands(scene, comp, glo, rt0)
  if (collect && length(glo$figguides) && !is.na(glo$figlegend_col)) {
    span <- glo$panel_row_span
    scene <- .draw_legends(
      scene,
      list(
        row = span[1],
        col = glo$figlegend_col,
        rowspan = span[2] - span[1] + 1L
      ),
      glo$figguides,
      rt0,
      orient = "vertical",
      scope = scope
    )
  }
  if (collect && length(glo$figguides) && !is.na(glo$figlegend_row)) {
    span <- glo$panel_col_span
    scene <- .draw_legends(
      scene,
      list(
        row = glo$figlegend_row,
        col = span[1],
        colspan = span[2] - span[1] + 1L
      ),
      glo$figguides,
      rt0,
      orient = "horizontal",
      scope = scope
    )
  }
  # Each cell's panel mm size on the page, for emitters that fit text to it
  # (VP-148); unknown (NULL) without a page.
  one <- if (!is.null(page)) {
    as_list <- function(u) lapply(seq_along(u), function(i) u[i])
    wu <- as_list(glo$widths)
    hu <- as_list(glo$heights)
    list(
      wu = wu,
      hu = hu,
      mm = .panel_mm(wu, hu, page[1], page[2], list(plot.margin = m))
    )
  }
  cell_panel_mm <- function(i) {
    if (is.null(one) || !all(is.finite(one$mm))) {
      return(NULL)
    }
    gm <- glo$map[[i]]
    out <- c(
      w = .null_weight(one$wu[[gm$panel_col]]),
      h = .null_weight(one$hu[[gm$panel_row]])
    ) *
      one$mm
    if (isTRUE(plans[[i]]$lay$respect)) {
      out[] <- min(out)
    }
    if (all(out > 0)) out
  }
  for (i in seq_along(plans)) {
    scene <- .draw_subplot_aligned(
      scene,
      plans[[i]],
      glo$map[[i]],
      collect,
      panel_mm = cell_panel_mm(i),
      scope = scope$plots[[i]] %||% .scope_root(),
      ctx = ctx
    )
  }
  for (i in seq_along(glo$tags)) {
    scene <- .draw_tag_corner(scene, glo$map[[i]], glo$tags[i], rt0)
  }
  vellum::pop(vellum::pop(vellum::pop(scene)))
}

# The end-tick spacer (mm per side, t / r / b / l) an aligned composition
# needs around its grid (VP-140): each cell's end tick labels on a figure edge
# must fit in the figure margin `m`, the tracks between the cell's panel and
# that edge, and the end gap of its panel, which the spacer itself shrinks.
# The cell sizes come from the solved figure grid on the `page` (inches).
# Aspect-locked cells (whose panel size the grid alone does not give) get none.
.comp_overhang_spacer <- function(comp, plans, glo, m, page) {
  zero <- c(t = 0, r = 0, b = 0, l = 0)
  if (any(vapply(plans, function(pl) isTRUE(pl$lay$respect), NA))) {
    return(zero)
  }
  as_list <- function(u) lapply(seq_along(u), function(i) u[i])
  wu <- as_list(glo$widths)
  hu <- as_list(glo$heights)
  nr <- as.integer(comp@nrow)
  nc <- as.integer(comp@ncol)
  cells <- lapply(seq_along(plans), function(i) {
    pl <- plans[[i]]
    gm <- glo$map[[i]]
    e <- .comp_cell(i, comp)
    rt <- pl$rt
    rt[["plot.margin"]] <- m # the figure's margin is the room at its edge
    hv <- .hv_roles(pl$built$scales$x, pl$built$scales$y, pl$flip)
    list(
      pl = pl,
      rt = rt,
      gm = gm,
      wt = c(
        w = .null_weight(wu[[gm$panel_col]]),
        h = .null_weight(hu[[gm$panel_row]])
      ),
      xrot = .axis_rot(hv$h, rt[["axis.text.x"]]),
      yrot = .axis_rot(hv$v, rt[["axis.text.y"]]),
      edge = c(t = e$r == 1L, r = e$c == nc, b = e$r == nr, l = e$c == 1L),
      outer = list(
        t = seq_len(gm$panel_row - 1L),
        b = seq_along(hu)[-seq_len(gm$panel_row)],
        l = seq_len(gm$panel_col - 1L),
        r = seq_along(wu)[-seq_len(gm$panel_col)]
      )
    )
  })
  rt_page <- list(plot.margin = m)
  null_mm <- function(s) {
    .panel_mm(
      wu,
      hu,
      page[1] - (s[["l"]] + s[["r"]]) / 25.4,
      page[2] - (s[["t"]] + s[["b"]]) / 25.4,
      rt_page
    )
  }
  .solve_overhang(function(s) {
    one <- null_mm(s)
    if (!all(is.finite(one))) {
      return(s) # no grid left to place: keep what was found
    }
    need <- zero
    for (cl in cells) {
      n <- .tick_overhang_spacer(
        cl$pl$built,
        cl$pl$flip,
        cl$rt,
        cl$wt * one,
        cl$xrot,
        cl$yrot,
        cl$pl$lay$xwrap_mm %||% NA_real_,
        wu,
        hu,
        cl$pl$co,
        cl$outer,
        cur = s,
        x2wrap_mm = cl$pl$lay$x2wrap_mm %||% NA_real_
      )
      need <- pmax(need, ifelse(cl$edge, n, 0))
    }
    need
  })
}

# The plans of an aligned composition drawn on a `page` (inches) with their
# long x tick labels wrapped to the width of their cell's panel, as a single
# plot wraps them (`.build_layout()`, VP-188): each plan whose neighbouring
# labels collide gets its budgets (`lay$xwrap_mm`, which the axis drawer
# reads) and the wrapped label row's height (`lay$xlabels_h`, which
# `.plot_bands()` reads); the others have both cleared. A secondary x axis's
# labels wrap the same way (`lay$x2wrap_mm`, `lay$x2labels_h`, VP-199). The
# panel widths come from the figure grid `glo` inside the margin `m` (mm,
# t / r / b / l).
.comp_wrap_x <- function(plans, glo, m, page, enabled = TRUE) {
  for (i in seq_along(plans)) {
    plans[[i]]$lay$xwrap_mm <- NA_real_
    plans[[i]]$lay["xlabels_h"] <- list(NULL)
    plans[[i]]$lay$x2wrap_mm <- NA_real_
    plans[[i]]$lay["x2labels_h"] <- list(NULL)
  }
  # (`enabled = FALSE`: a figure too short for its rows keeps them on one
  # line, VP-197)
  if (!enabled) {
    return(plans)
  }
  one <- .comp_null_mm(glo, m, page)
  if (!is.finite(one[["w"]])) {
    return(plans)
  }
  # each row of cells may give its wrapped labels its share of the figure
  # height (by the rows' weights), as a single plot gives its one row the page
  hw <- vapply(
    seq_along(glo$heights),
    function(k) .null_weight(glo$heights[k]),
    numeric(1)
  )
  avail_h <- page[2] * 25.4 - m[1] - m[3]
  for (i in seq_along(plans)) {
    pl <- plans[[i]]
    rt <- pl$rt
    el <- rt[["axis.text.x"]]
    if (isTRUE(pl$lay$respect) || .is_blank(el)) {
      next
    }
    hsc <- .hv_roles(pl$built$scales$x, pl$built$scales$y, pl$flip)$h
    gm <- glo$map[[i]]
    w <- .null_weight(glo$widths[gm$panel_col]) * one[["w"]]
    row_h <- avail_h * hw[gm$panel_row] / sum(hw)
    # The wrap budgets for scale `sc`'s labels, NA when they keep one line
    # (they fit, or wrap too tall for the figure, as a single plot's do).
    wrap_of <- function(sc) {
      wrap <- .x_wrap_budget(
        sc,
        w,
        .tick_natural_mm(sc$labels, el),
        function() .tick_widths_mm(sc$labels, el)
      )
      if (!.any_wrap(wrap) || !.x_wrap_fits(rt, sc$labels, wrap, row_h)) {
        return(NA_real_)
      }
      wrap
    }
    if (
      .axis_shows_labels(hsc) &&
        length(hsc$breaks) &&
        .axis_rot(hsc, el) == 0 &&
        (.axis_guide_of(hsc)$n.dodge %||% 1L) == 1L
    ) {
      wrap <- wrap_of(hsc)
      if (.any_wrap(wrap)) {
        plans[[i]]$lay$xwrap_mm <- wrap
        plans[[i]]$lay$xlabels_h <- .x_track_h(
          rt,
          hsc$labels,
          rt[["axis.ticks.length"]],
          0,
          wrap
        )
      }
    }
    # A secondary x axis (VP-199) wraps the same way; it keeps the plain
    # guide, so only the theme's angle can rotate its labels.
    x2 <- hsc$sec
    if (!is.null(x2) && length(x2$breaks) && .el_rot(el) == 0) {
      wrap <- wrap_of(x2)
      if (.any_wrap(wrap)) {
        plans[[i]]$lay$x2wrap_mm <- wrap
        plans[[i]]$lay$x2labels_h <- .x_track_h(
          rt,
          x2$labels,
          rt[["axis.ticks.length"]],
          0,
          wrap
        )
      }
    }
  }
  plans
}

# The mm one `null` unit of the figure grid `glo` takes on a `page` (inches)
# inside the margin `m` (mm): `c(w, h)`, NA where unknown (and, unless
# `overflow`, where the fixed tracks leave nothing).
.comp_null_mm <- function(glo, m, page, overflow = FALSE) {
  as_list <- function(u) lapply(seq_along(u), function(i) u[i])
  .panel_mm(
    as_list(glo$widths),
    as_list(glo$heights),
    page[1],
    page[2],
    list(plot.margin = m),
    overflow = overflow
  )
}

# The height (mm) of the shortest panel row of the figure grid `glo` on a
# `page` (inches) inside the margin `m` (mm): zero or negative when the fixed
# rows overrun the page, NA when unknown.
.comp_panel_h_mm <- function(glo, m, page) {
  one <- .comp_null_mm(glo, m, page, overflow = TRUE)[["h"]]
  rows <- unique(vapply(glo$map, function(gm) gm$panel_row, numeric(1)))
  one * min(vapply(rows, function(r) .null_weight(glo$heights[r]), numeric(1)))
}

# An aligned composition with the first optional row it still shows left out,
# when its fixed rows leave the panels too short (VP-197): its own caption,
# then its cells' captions, and so on through the subtitles and titles, then
# the cells' secondary x axes (VP-243), x-axis titles and x tick labels
# (`.OVERRUN_DROPS`, as a single plot gives them up). Each step leaves the
# row out of every cell at once, so cells in a row keep matching.
# `list(comp, plans, dropped)` with the plans' layouts rebuilt and `dropped`
# the row's name for the warning (`.overrun_label()`), or NULL when nothing
# is left to drop.
.comp_drop_overrun_row <- function(comp, plans) {
  rt0 <- .resolve_theme(.comp_figure_theme(comp))
  # apply `step` to every cell; the names of the cells it changed
  # (flipped or not), or none
  cells <- function(step) {
    flips <- logical()
    for (i in seq_along(plans)) {
      d <- step(plans[[i]])
      if (is.null(d)) {
        next
      }
      pl <- plans[[i]]
      flips <- c(flips, isTRUE(pl$flip))
      pl$spec <- d$spec
      pl$built <- d$built
      pl$rt <- d$rt
      pl$lay <- .build_layout(
        pl$built,
        pl$guides,
        pl$spec@labels,
        pl$rt,
        pl$flip,
        pl$co
      )
      plans[[i]] <<- pl
    }
    flips
  }
  done <- function(label) list(comp = comp, plans = plans, dropped = label)
  # (a cell's own band of this kind, else nothing)
  band_step <- function(kind) {
    function(pl) {
      if (!.has_band(pl$spec@labels, pl$rt, kind)) {
        return(NULL)
      }
      spec <- pl$spec
      labels <- spec@labels
      labels[kind] <- list(NULL)
      spec@labels <- labels
      list(spec = spec, built = pl$built, rt = pl$rt)
    }
  }
  for (kind in c("caption", "subtitle", "title")) {
    if (.has_band(comp@labels, rt0, kind)) {
      labels <- comp@labels
      labels[kind] <- list(NULL)
      comp@labels <- labels
      return(done(.overrun_label(paste0("fig_", kind))))
    }
    if (length(cells(band_step(kind)))) {
      return(done(.overrun_label(kind, cell = TRUE)))
    }
  }
  # The axis rows, through the single-plot drop once the bands are gone:
  # the secondary x axes, the x-axis titles, then the x tick labels.
  # Aligned cells are never polar.
  for (kind in c("x_sec", "x_title", "x_labels")) {
    step <- function(pl) {
      d <- .drop_overrun_row(pl$spec, pl$built, pl$rt, pl$flip, FALSE)
      if (!is.null(d) && identical(d$dropped, kind)) d
    }
    flips <- cells(step)
    if (length(flips)) {
      return(done(.overrun_label(kind, flip = all(flips), cell = TRUE)))
    }
  }
  NULL
}

# The plans of an aligned composition with their tick-label keep masks
# (`lay$x_keep`, `lay$y_keep`, `.axis_keep()`) for their panel's size in the
# solved figure grid `glo` on the `page` inside the margin `m`: the labels of
# a cell squeezed far below what they need thin (VP-189), and
# `guide_axis(check.overlap = TRUE)` applies, as in a single plot.
.comp_tick_keep <- function(plans, glo, m, page) {
  # (a cell squeezed away keeps 0 mm, so its labels thin to none)
  one <- pmax(.comp_null_mm(glo, m, page, overflow = TRUE), 0)
  if (!all(is.finite(one))) {
    return(plans)
  }
  for (i in seq_along(plans)) {
    pl <- plans[[i]]
    if (isTRUE(pl$lay$respect)) {
      next
    }
    gm <- glo$map[[i]]
    pmm <- c(
      w = .null_weight(glo$widths[gm$panel_col]) * one[["w"]],
      h = .null_weight(glo$heights[gm$panel_row]) * one[["h"]]
    )
    rt <- pl$rt
    hv <- .hv_roles(pl$built$scales$x, pl$built$scales$y, pl$flip)
    plans[[i]]$lay$x_keep <- .axis_keep(
      hv$h,
      rt[["axis.text.x"]],
      .axis_rot(hv$h, rt[["axis.text.x"]]),
      pmm[["w"]],
      "x",
      if (.any_wrap(pl$lay$xwrap_mm)) NA_real_ else pmm[["w"]]
    )
    plans[[i]]$lay$y_keep <- .axis_keep(
      hv$v,
      rt[["axis.text.y"]],
      .axis_rot(hv$v, rt[["axis.text.y"]]),
      pmm[["h"]],
      "y",
      pmm[["h"]]
    )
  }
  plans
}

# Spreadsheet-style alphabetic labels: A..Z, AA, AB, ... (bijective base-26), so
# a composition of more than 26 sub-plots keeps labelling instead of hitting the
# NA that `LETTERS[seq_len(n)]` returns past 26.
.alpha_labels <- function(n, upper = TRUE) {
  alph <- if (upper) LETTERS else letters
  vapply(
    seq_len(n),
    function(i) {
      out <- character(0)
      while (i > 0) {
        i <- i - 1L
        out <- c(alph[i %% 26L + 1L], out)
        i <- i %/% 26L
      }
      paste(out, collapse = "")
    },
    character(1)
  )
}

# Auto-tag labels for n sub-plots, e.g. "A","B",… / "1","2",… / "i","ii",…
.format_tags <- function(n, tag) {
  level <- tag$levels[1]
  body <- switch(
    level,
    "A" = .alpha_labels(n, upper = TRUE),
    "a" = .alpha_labels(n, upper = FALSE),
    "1" = as.character(seq_len(n)),
    "i" = tolower(utils::as.roman(seq_len(n))),
    "I" = as.character(utils::as.roman(seq_len(n))),
    as.character(seq_len(n))
  )
  paste0(tag$prefix %||% "", body, tag$suffix %||% "")
}

# A composition's auto-tag labels, one per sub-plot, or NULL when it has none
# (no `tag_levels`, or a blank plot.tag element).
.comp_tags <- function(comp, n, rt) {
  if (is.null(comp@tag) || .is_blank(rt[["plot.tag"]])) {
    return(NULL)
  }
  .format_tags(n, comp@tag)
}

# Draw a sub-plot's auto-tag in the band reserved above its row
# (`ctag_row`, VP-142), across the cell's own columns: at its top-left
# corner, as ggplot2 / patchwork place plot.tag, and rotated by the element's
# angle as the plot tag is (VP-137).
.draw_tag_corner <- function(scene, gm, text, rt) {
  ncol <- gm$last_col - gm$first_col + 1L
  .draw_tag(scene, gm$ctag_row, ncol, text, rt, col = gm$first_col)
}
