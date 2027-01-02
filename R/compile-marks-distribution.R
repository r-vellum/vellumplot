#' @include classes.R
NULL

# Mark emitters: distribution marks (boxplot, violin, ridgeline, slabinterval).

# Row indices grouped by category level (kept in `levs` order), computed once
# instead of an O(n * levels) `which(xchar == levs[j])` rescan per level. Each
# level from `.cat_levels()` is present, so every entry is a (non-empty) vector.
.idx_by_level <- function(xchar, levs) {
  split(seq_along(xchar), factor(xchar, levels = levs))
}

# The drawing cells of a distribution mark (boxplot, violin, ridgeline,
# slab-interval): one per category level on `axis`, each split into one cell per
# `.group_key()` sub-group present there. With `dodge`, sub-groups are dodged
# across `span` (native units -- the mark's full width at one category): with
# `position = "dodge"` by `.dodge_offsets()`, the groups present at each
# category sharing it without a gap (`position_dodge(preserve = "single")`
# keeps every slot one group wide); otherwise as ggplot2's dodge2 lays out
# boxes (`.dodge2_layer()`), one slot per cell with a `padding` gap between
# neighbours when some category holds more than one. Without `dodge` (a
# ridgeline, an identity violin) the sub-groups overlay each other at full
# width. `rel`, when given, is a function of a cell's rows giving its relative
# width (`mark_boxplot(varwidth = TRUE)`'s square root of n): each cell is
# that fraction of the largest (`L$varwidth_max`, over the whole layer, else
# over these cells) before it is dodged. Each cell carries its rows
# (provenance keys), its native `centre`, and `share`, the fraction of the
# mark's usual width it may take.
.DIST_DODGE_PAD <- 0.1 # gap between dodged sub-groups, as a fraction of a slot

.by_category <- function(
  L,
  scales,
  axis = "x",
  span = 1,
  dodge = TRUE,
  rel = NULL
) {
  cells <- .dist_cells(L, axis)
  if (!length(cells)) {
    return(cells)
  }
  centres <- scales[[axis]]$map(attr(cells, "values"))
  for (k in seq_along(cells)) {
    cells[[k]]$centre <- centres[cells[[k]]$level]
    cells[[k]]$share <- 1
  }
  g <- .group_key(L)
  vw <- rep(1, length(cells))
  if (!is.null(rel)) {
    r <- vapply(cells, function(cl) as.numeric(rel(cl$rows)), numeric(1))
    top <- L$varwidth_max %||% max(r[is.finite(r)], 0)
    if (is.finite(top) && top > 0) {
      vw <- ifelse(is.finite(r), r / top, 1)
    }
  }
  if (!dodge || is.null(g)) {
    for (k in seq_along(cells)) {
      cells[[k]]$share <- vw[k]
    }
    return(cells)
  }
  first <- vapply(cells, function(cl) cl$rows[1], integer(1))
  cg <- g[first]
  if (identical(L$position, "dodge")) {
    # position_dodge() gives each group its whole slot, as ggplot2 does
    d <- .dodge_offsets(
      vapply(cells, function(cl) cl$label, character(1)),
      cg,
      span,
      preserve = .dodge_preserve(L),
      n_single = L$dodge_n
    )
    share <- d$share * vw
  } else {
    d <- .dodge2_layer(
      L,
      vapply(cells, function(cl) cl$centre, numeric(1)),
      span * vw,
      grp = cg
    )
    share <- d$width / span
  }
  for (k in seq_along(cells)) {
    cells[[k]]$centre <- cells[[k]]$centre + d$offset[k]
    cells[[k]]$share <- share[k]
  }
  cells
}

# The cells of a distribution mark before they are placed: one per category
# level on `axis` (in `.cat_levels()` order) and `.group_key()` sub-group
# present there, each with its level index, label and rows. The levels ride
# along as attribute `levels`. The emitters place these cells
# (`.by_category()`), and the box plot stat summarises the same ones
# (`.stat_boxplot()`), so a box is drawn from the rows it was computed from.
.dist_cells <- function(L, axis = "x") {
  cv <- rep_len(L$values[[axis]], L$n)
  levs <- .cat_levels(cv)
  by_level <- .idx_by_level(as.character(cv), levs)
  g <- .group_key(L)
  if (!is.null(g)) {
    gch <- as.character(g)
    glevs <- .cat_levels(g)
  }
  cells <- list()
  for (j in seq_along(levs)) {
    sel <- by_level[[j]]
    if (!length(sel)) {
      next
    }
    parts <- if (is.null(g)) {
      list(sel)
    } else {
      Filter(length, split(sel, factor(gch[sel], levels = glevs)))
    }
    for (rows in parts) {
      cells[[length(cells) + 1L]] <- list(
        level = j,
        label = levs[j],
        rows = rows
      )
    }
  }
  attr(cells, "levels") <- levs
  attr(cells, "values") <- .cat_values(cv, levs)
  cells
}

# The category values `x` holds at its levels `levs` (from `.cat_levels()`),
# in their own type, for a position scale to map: a date or time category
# keeps its class, which its continuous scale reads, where the level's text
# ("2024-01-01") would map to NA. Other values map as their levels.
.cat_values <- function(x, levs) {
  if (!inherits(x, c("Date", "POSIXt"))) {
    return(levs)
  }
  x[match(levs, as.character(x))]
}

# The width (native units) of a layer's boxes at one category, which dodged
# boxes share: its constant `width`, in data units as in ggplot2's
# `geom_boxplot(width =)`, else 0.75 of the band `band` (1 on a discrete
# axis, the category resolution on a continuous one), ggplot2's
# `stat_boxplot()` default.
.box_width <- function(L, band = 1) {
  w <- L$params$width
  if (is.numeric(w) && length(w) == 1L && is.finite(w) && w > 0) {
    w
  } else {
    0.75 * band
  }
}

# A box's relative width under `mark_boxplot(varwidth = TRUE)`: the square
# root of its number of values (their total weight when weighted), as
# ggplot2's `stat_boxplot()` counts them -- the values its axis can show.
.box_relwidth <- function(v, w = NULL) {
  ok <- is.finite(v)
  if (!is.null(w)) {
    ok <- ok & is.finite(w)
    return(sqrt(sum(w[ok])))
  }
  sqrt(sum(ok))
}

# The most relative width (`.box_relwidth()`) of any box of each varwidth box
# plot layer, over every facet panel's copy of it, as ggplot2 scales every box
# of a layer against its widest: given to each copy as `L$varwidth_max`.
.share_varwidth_max <- function(panels) {
  if (!length(panels)) {
    return(panels)
  }
  nl <- length(panels[[1]]$resolved)
  same <- vapply(panels, function(p) length(p$resolved) == nl, logical(1))
  if (!nl || !all(same)) {
    return(panels)
  }
  for (j in seq_len(nl)) {
    L1 <- panels[[1]]$resolved[[j]]
    if (!identical(L1$mark, "boxplot") || !isTRUE(L1$stat_params$varwidth)) {
      next
    }
    top <- max(vapply(
      panels,
      function(p) .box_relwidth_max(p$resolved[[j]]),
      1
    ))
    for (i in seq_along(panels)) {
      panels[[i]]$resolved[[j]]$varwidth_max <- top
    }
  }
  panels
}

# The largest `.box_relwidth()` of box plot layer `L`'s boxes (0 for none),
# its boxes the cells `.by_category()` places. It counts the values the stat
# summarised, in the value axis's transformed units (`.box_value`), as each
# box counts them: a value the transform cannot map (0 on a log axis) counts
# in neither.
.box_relwidth_max <- function(L) {
  if (!isTRUE(L$n > 0L)) {
    return(0)
  }
  ca <- .dist_axes(.dist_orient(L))
  v <- as.numeric(rep_len(
    L$values$.box_value %||% L$values[[ca[["val"]]]],
    L$n
  ))
  w <- .stat_weights(L)
  r <- vapply(
    .dist_cells(L, ca[["cat"]]),
    # (negative weights have no square root; their box is skipped)
    function(cl) suppressWarnings(.box_relwidth(v[cl$rows], w[cl$rows])),
    numeric(1)
  )
  max(r[is.finite(r)], 0)
}

# The orientation of a box plot / violin / slab-interval: `"x"` when the categories run along
# x (vertical shapes), `"y"` when they run along y (horizontal shapes). An
# explicit `orientation` wins; otherwise, as in ggplot2, a discrete y with a
# continuous x is horizontal and everything else vertical.
.dist_orient <- function(L) {
  o <- L$stat_params$orientation
  if (length(o) == 1L && !is.na(o)) {
    return(o)
  }
  continuous <- function(v) {
    !is.null(v) &&
      !is.factor(v) &&
      (is.numeric(v) || inherits(v, c("Date", "POSIXt")))
  }
  if (!continuous(L$values$y) && continuous(L$values$x)) "y" else "x"
}

# The category axis and value axis of an oriented distribution mark.
.dist_axes <- function(orient) {
  if (identical(orient, "y")) {
    c(cat = "y", val = "x")
  } else {
    c(cat = "x", val = "y")
  }
}

# Native (category-position, value) coordinates to grob units, swapping them
# for a horizontal mark.
.dist_xy <- function(scales, orient, cpos, val) {
  if (identical(orient, "y")) {
    .xy_units(scales, val, cpos)
  } else {
    .xy_units(scales, cpos, val)
  }
}

# Fill and outline of a filled distribution mark, with ggplot2's semantics:
# `fill` fills, `color` strokes. A mapped `fill` goes through the fill scale,
# else a constant (non-paint) `fill`, else `fill_default`; the outline is a
# mapped or constant `color`, else `col_default`. Neither falls back to the other
# channel, so `color = g` outlines the shapes in g's colours over the default
# fill. Returns per-row vectors.
.dist_paint <- function(L, scales, fill_default, col_default = "grey20") {
  n <- L$n
  fill <- if (!is.null(scales$fill) && !is.null(L$values$fill)) {
    scales$fill$map(L$values$fill)
  } else {
    (if (.is_paint(L$params$fill)) NULL else L$params$fill) %||%
      .geom_paint(fill_default, "fill")
  }
  list(
    fill = rep_len(fill, n),
    col = rep_len(.aes_colour(L, scales, col_default, fill_fallback = FALSE), n)
  )
}

# The outline width of each row of a distribution mark (box plot, violin,
# ridgeline, half-eye interval): a mapped `linewidth` through its scale, else
# a constant one, else 1. A shape draws its whole outline at the width of its
# first row, so a mapped width varies by group, as ggplot2's `geom_boxplot()`
# and `geom_violin()` draw it. A width its scale censors is not finite and
# draws no outline.
.dist_linewidth <- function(L, scales) {
  .mapped_linewidth(L, scales, L$n) %||%
    rep_len(.aes_param(L, "linewidth", 1), L$n)
}

# Significance brackets (ggsignif/ggpubr style): for each precomputed bracket row
# draw a ┌──┐ over the two groups it spans (`x` .. `.x2` at height `y`, short
# down-ticks of `tip_length` of the y span) and its p-value label above.
.emit_signif <- function(scene, L, scales) {
  n <- L$n
  x0 <- scales$x$map(L$values$x)
  x1 <- scales$x$map(L$values$.x2)
  yv <- scales$y$map(L$values$y)
  labels <- L$values$.blabel
  tip <- (L$stat_params$tip_length %||% 0.03) * diff(scales$y$domain)
  col <- .aes_param(L, "color", .geom_paint("black"))
  lwd <- .aes_param(L, "linewidth", 0.6)
  fs <- .aes_param(L, "size", 8)
  sk <- .mark_sketch(L, scales)
  for (i in seq_len(n)) {
    ln <- .xy_path(
      scales,
      c(x0[i], x0[i], x1[i], x1[i]),
      c(yv[i] - tip, yv[i], yv[i], yv[i] - tip)
    )
    scene <- .draw(
      scene,
      vellum::vl_lines_grob(
        ln$x,
        ln$y,
        sketch = .sketch_bump(sk, i),
        gp = vellum::vl_gpar(col = col, lwd = lwd)
      )
    )
    pt <- .xy_units(scales, (x0[i] + x1[i]) / 2, yv[i] + tip * 0.5)
    scene <- .draw(
      scene,
      vellum::vl_text_grob(
        labels[i],
        pt$x,
        pt$y,
        just = c("centre", "bottom"),
        gp = .mark_gpar_text(fs, col, L)
      )
    )
  }
  scene
}

# The quartiles (Q1, median, Q3) of a box's values `y`; with weights `w`, the
# weighted quartiles of ggplot2's `stat_boxplot()`, a `quantreg::rq()` fit of
# `y ~ 1`. Weights it cannot use (negative ones, or all 0) give the
# cause as a string instead, for the emitter to skip the box with.
.box_quartiles <- function(y, w = NULL) {
  taus <- c(0.25, 0.5, 0.75)
  if (is.null(w)) {
    return(stats::quantile(y, taus, names = FALSE))
  }
  cause <- .weight_problem(w)
  if (!is.null(cause)) {
    return(cause)
  }
  # (rq's "Solution may be nonunique" is the usual case for a quantile of
  # tied values, not a problem with the box)
  fit <- tryCatch(
    withCallingHandlers(
      quantreg::rq(y ~ 1, weights = w, tau = taus, data = data.frame(y = y)),
      warning = function(cnd) {
        if (grepl("nonunique", conditionMessage(cnd), fixed = TRUE)) {
          invokeRestart("muffleWarning")
        }
      }
    ),
    error = function(e) {
      paste("its weighted quartiles failed:", conditionMessage(e))
    }
  )
  if (is.character(fit)) {
    return(fit)
  }
  as.numeric(stats::coef(fit))
}

# The summary of one box: its quartiles `q` (`.box_quartiles()`), the Tukey
# whisker ends `lo` and `hi` (the most extreme values within 1.5 IQR of the
# box) and `out`, which of the values `v` lie beyond them. `v` and the result
# are in the value axis's native (transformed) units, as ggplot2's
# `stat_boxplot()` computes after the scale transform: on a log axis the box
# and its outliers are those of the log values. The cause, as a
# string, for weights the quartiles cannot use.
.box_stats <- function(v, w = NULL) {
  q <- .box_quartiles(v, w)
  if (is.character(q)) {
    return(q)
  }
  iqr <- q[3] - q[1]
  lo <- min(v[v >= q[1] - 1.5 * iqr])
  hi <- max(v[v <= q[3] + 1.5 * iqr])
  list(q = q, lo = lo, hi = hi, out = v < lo | v > hi)
}

# The summary a box is drawn from, as `.box_stats()` gives it: the quartiles,
# whisker ends and outlier flags of its finite values, or the cause the box is
# skipped for. `sel` are the box's rows, `sel_fin` those with a finite value
# `yy` as the scale maps it (with weights `w`, or NULL). With `use_stat`, it
# is the box plot stat's summary (`.stat_boxplot()`); otherwise the scale
# maps the values to other ones than the stat summarised, and the summary is
# of the mapped values.
.box_cell_stats <- function(L, sel, sel_fin, yy, w, use_stat) {
  if (!use_stat) {
    return(.box_stats(yy, w))
  }
  v <- L$values
  i <- sel[1]
  if (!is.na(v$.box_skip[i])) {
    return(v$.box_skip[i])
  }
  list(
    q = c(v$.box_q1[i], v$.box_med[i], v$.box_q3[i]),
    lo = v$.box_lo[i],
    hi = v$.box_hi[i],
    out = v$.box_out[sel_fin]
  )
}

# A box-and-whisker per category: box (Q1-Q3), median line, Tukey whiskers
# (1.5 IQR) and outlier points, drawn from the box plot stat's summary of the
# cell's values in the value axis's native units (`.stat_boxplot()`). A value
# the axis transform cannot map (0 on a log axis) is left out, as the
# compile's "Removed n rows" warning counts it.
#
# The stat summarises the values as the axis transform maps them; the scale
# can map them further. On a binned axis the summary is of the values snapped
# to their bin centres (`.summary_values()`), as ggplot2's binned scale maps
# them before the stat, an `oob = "squish"` moves the values past a limit onto
# it, and an infinite value sits on the panel edge. The stat cannot know
# those trained scales, so `.box_refit()` summarises such a box again from the
# mapped values before the layer is drawn. A layer drawn without that step
# still gets the box of its mapped values: where they differ from the ones the
# stat summarised (`.box_value`), the box is summarised here instead
# (`.box_stats()`).
.emit_boxplot <- function(scene, L, scales) {
  orient <- .dist_orient(L)
  ax <- .dist_axes(orient)
  ca <- ax[["cat"]]
  yv <- .summary_values(
    scales[[ax[["val"]]]],
    rep_len(L$values[[ax[["val"]]]], L$n)
  )
  pt <- .dist_paint(L, scales, "white")
  alpha <- rep_len(.aes_alpha(L, scales, NA_real_), L$n)
  lwv <- .dist_linewidth(L, scales)
  sk <- .mark_sketch(L, scales)
  band <- scales[[ca]]$band_width %||%
    .resolution(scales[[ca]]$map(L$values[[ca]]))
  hw0 <- .box_width(L, band) / 2
  w <- .stat_weights(L)
  if (!is.null(w)) {
    .need_pkg("quantreg", "a weighted {.fn mark_boxplot}")
  }
  # Does the stat's summary hold for these rows: did it summarise the values
  # the scale maps them to?
  sv <- L$values$.box_value
  yv_na <- as.numeric(yv)
  yv_na[!is.finite(yv_na)] <- NA_real_
  from_stat <- function(rows) {
    !is.null(sv) && identical(yv_na[rows], sv[rows])
  }
  cells <- .by_category(
    L,
    scales,
    ca,
    span = 2 * hw0,
    rel = if (isTRUE(L$stat_params$varwidth)) {
      function(rows) {
        if (from_stat(rows)) {
          L$values$.box_rel[rows[1]]
        } else {
          .box_relwidth(yv[rows], w[rows])
        }
      }
    }
  )

  for (k in seq_along(cells)) {
    cl <- cells[[k]]
    sel <- cl$rows
    sel_fin <- sel[is.finite(yv[sel])]
    yy <- yv[sel_fin]
    if (!length(yy)) {
      next
    }
    bs <- .box_cell_stats(L, sel, sel_fin, yy, w[sel_fin], from_stat(sel))
    if (is.character(bs)) {
      # weights the quartiles cannot use: skip this box, keep the others
      gk <- .group_key(L)
      nm <- if (is.null(gk)) cl$label else paste(cl$label, gk[sel[1]])
      .skip_group_warn(nm, TRUE, bs, cli::format_inline("{.fn mark_boxplot}"))
      next
    }
    q1 <- bs$q[1]
    med <- bs$q[2]
    q3 <- bs$q[3]
    lo <- bs$lo
    hi <- bs$hi
    out <- yy[bs$out]
    xc <- cl$centre
    hw <- hw0 * cl$share
    i0 <- sel[1]
    a <- alpha[i0]
    stroke <- pt$col[i0]
    lwd <- lwv[i0]
    line_gp <- vellum::vl_gpar(col = stroke, lwd = lwd, alpha = gp_alpha(a))
    skj <- .sketch_bump(sk, k)

    vc <- (q1 + q3) / 2
    vh <- abs(q3 - q1)
    r <- if (identical(orient, "y")) {
      .rect_units(scales, vc, xc, vh, 2 * hw)
    } else {
      .rect_units(scales, xc, vc, 2 * hw, vh)
    }
    scene <- .draw(
      scene,
      vellum::vl_rect_grob(
        x = r$x,
        y = r$y,
        width = r$width,
        height = r$height,
        sketch = skj,
        gp = vellum::vl_gpar(
          fill = .pattern_at(L, scales, i0) %||% .paint_or(L, pt$fill[i0]),
          col = stroke,
          lwd = lwd,
          alpha = gp_alpha(a)
        )
      ),
      # PROVENANCE: a box summarises all rows of its category (and sub-group).
      rows = sel
    )
    # each segment as (category position, value) endpoints
    for (seg in list(
      c(xc - hw, med, xc + hw, med), # median
      c(xc, q3, xc, hi), # upper whisker
      c(xc, q1, xc, lo) # lower whisker
    )) {
      if (identical(orient, "y")) {
        seg <- seg[c(2L, 1L, 4L, 3L)]
      }
      s <- .seg_units(
        scales,
        vellum::vl_unit(seg[1], "native"),
        vellum::vl_unit(seg[2], "native"),
        vellum::vl_unit(seg[3], "native"),
        vellum::vl_unit(seg[4], "native")
      )
      scene <- .draw(
        scene,
        vellum::vl_segments_grob(
          s$x0,
          s$y0,
          s$x1,
          s$y1,
          sketch = skj,
          gp = line_gp
        ),
        # PROVENANCE: median/whisker summarise the cell's rows.
        rows = sel
      )
    }
    if (length(out)) {
      # The outlier points map 1:1 to their originating rows.
      out_rows <- sel_fin[bs$out]
      xy <- .dist_xy(scales, orient, rep(xc, length(out)), out)
      scene <- .draw(
        scene,
        vellum::vl_points_grob(
          xy$x,
          xy$y,
          size = vellum::vl_unit(1.2, "mm"),
          shape = "circle",
          sketch = skj,
          gp = vellum::vl_gpar(fill = stroke, col = stroke, alpha = gp_alpha(a))
        ),
        rows = out_rows
      )
    }
  }
  scene
}

# The values of a density-shape mark's value axis in native units, as its
# density is drawn. Like ggplot2, the density is estimated after the scale
# transform, so its support is drawn as is; mapping a data-space support
# instead would push the ~3-bandwidth padding below zero on a log/sqrt axis
# and emit NaN vertices. A density stat estimates from the same values
# (`.dist_stat_native()`), and the emitters estimate again from these where
# the trained scale moves a value elsewhere. Values the transform cannot
# represent (<= 0 on log10, < 0 on sqrt) become non-finite and are dropped by
# `.density_of()`, as training drops them. A binned axis's `map()` snaps a
# value to its bin centre, which would estimate the density of the bin centres
# (a lumpy shape cut off at the outer centres); its native space is the data
# space, so the continuous values are used as they are.
.native_values <- function(sc, v) {
  if (identical(sc$type, "binned")) {
    return(as.numeric(v))
  }
  suppressWarnings(sc$map(as.numeric(v)))
}

# The values of a summarising mark's value axis (box plot, point-interval) in
# native units, as it summarises them: through the scale transform, and on a
# binned axis snapped to their bin centres, as ggplot2's binned position scale
# maps the data before the stat (a box plot on `scale_y_binned()` has its
# quartiles at bin centres). Unlike a density (`.native_values()`), a summary
# of the snapped values draws at them.
.summary_values <- function(sc, v) {
  suppressWarnings(sc$map(as.numeric(v)))
}

# The kernel density of one cell's values, or NULL with fewer than two finite
# observations. `trim = TRUE` ends
# the curve at the cell's smallest and largest value (ggplot2's violin default)
# instead of running on into the kernel's tails. `bw` is a bandwidth or the
# name of a rule (`.check_bw()`) applied to the cell's own values.
#
# `w` (one weight per value, or NULL) weights the estimate, as ggplot2's
# violin does: the bandwidth is still chosen from the values alone, and the
# weights are scaled to sum to 1. Weights the estimate cannot use (negative, or
# summing to 0; `.weight_problem()`) leave the cell undrawn.
#
# `range` (`c(from, to)`, or NULL) evaluates the curve over that range instead,
# so several cells can share one grid (a ridgeline panel's ridges).
.density_of <- function(
  v,
  adjust,
  trim = FALSE,
  bw = "nrd0",
  w = NULL,
  range = NULL
) {
  ok <- is.finite(v)
  v <- v[ok]
  if (length(v) < 2) {
    return(NULL)
  }
  if (!is.null(w)) {
    w <- w[ok]
    if (!is.null(.weight_problem(w))) {
      return(NULL)
    }
    w <- w / sum(w)
  }
  bw <- .density_bw(v, bw)
  if (trim) {
    stats::density(
      v,
      bw = bw,
      adjust = adjust,
      weights = w,
      from = min(v),
      to = max(v)
    )
  } else if (!is.null(range)) {
    stats::density(
      v,
      bw = bw,
      adjust = adjust,
      weights = w,
      from = range[1],
      to = range[2]
    )
  } else {
    stats::density(v, bw = bw, adjust = adjust, weights = w)
  }
}

# Default extents (fractions/multiples of the category band) of the density-shape
# marks. Shared by the emitters below and by `.mark_footprint()` (compile-train.R)
# so a layer's drawn footprint and the domain expansion that makes room for it are
# computed from the same numbers.
.VIOLIN_HALFWIDTH <- 0.4 # violin half-width as a fraction of the band
.RIDGE_HEIGHT <- 1.4 # default ridge height as a multiple of the row band
.SLAB_WIDTH <- 0.9 # default halfeye slab width as a fraction of the band

# A half-eye slab's heights: its kernel density `d` divided by `peak` (the
# density `.slab_peaks()` gives the slab's full `extent`), times `extent`.
.density_offset <- function(d, extent, peak = max(d$y)) (d$y / peak) * extent

# The density each half-eye slab of one panel (`dens`, NULL for a slab not
# drawn, at category levels `level`) is divided by, by
# `mark_halfeye(normalize =)`, as ggdist's `normalize` scales its slabs'
# thickness: "all" by the tallest density of the layer, over every facet
# panel (`L$slab_peak`, `.share_slab_peak()`); "panels" by the panel's
# tallest; "xy" by the tallest at the slab's category; "groups" by its own
# peak; "none" not at all, so a density of 1 spans the full slab width.
.slab_peaks <- function(dens, level, normalize, layer_peak = NULL) {
  peak <- vapply(
    dens,
    function(d) if (is.null(d)) NA_real_ else max(d$y),
    numeric(1)
  )
  top <- function(p) if (all(is.na(p))) NA_real_ else max(p, na.rm = TRUE)
  switch(
    normalize,
    all = rep(layer_peak %||% top(peak), length(peak)),
    panels = rep(top(peak), length(peak)),
    xy = stats::ave(peak, level, FUN = top),
    groups = peak,
    none = rep(1, length(peak))
  )
}

# The tallest slab density of each `mark_halfeye(normalize = "all")` layer,
# over every facet panel's copy of it, given to each copy as `L$slab_peak`:
# ggdist scales every slab of a layer against its tallest. It runs once the
# panels' scales are trained (`shared`, or a panel's own `x_sc` / `y_sc`), so
# the densities are those `.emit_slabinterval()` draws, on the same native
# values. A peak an animation froze (`.freeze_slab_peak()`) is kept.
.share_slab_peak <- function(panels, shared) {
  if (!length(panels)) {
    return(panels)
  }
  nl <- length(panels[[1]]$resolved)
  same <- vapply(panels, function(p) length(p$resolved) == nl, logical(1))
  if (!nl || !all(same)) {
    return(panels)
  }
  for (j in seq_len(nl)) {
    L1 <- panels[[1]]$resolved[[j]]
    if (!.slab_shares_peak(L1) || !is.null(L1$stat_params$slab_peak)) {
      next
    }
    va <- .dist_axes(.dist_orient(L1))[["val"]]
    top <- max(vapply(
      panels,
      function(p) {
        .slab_peak_max(
          p$resolved[[j]],
          p[[paste0(va, "_sc")]] %||% shared[[va]]
        )
      },
      numeric(1)
    ))
    if (top > 0) {
      for (i in seq_along(panels)) {
        panels[[i]]$resolved[[j]]$slab_peak <- top
      }
    }
  }
  panels
}

# Does layer `L` scale its slabs against the layer's tallest
# (`mark_halfeye(normalize = "all")`)?
.slab_shares_peak <- function(L) {
  identical(L$mark, "halfeye") && identical(.slab_normalize(L), "all")
}

# `base` (an animation's spec) with the tallest slab density of each
# `mark_halfeye(normalize = "all")` layer settled over every keyframe, as
# its `slab_peak`: the most `.slab_peak_max()` over the panels of `builds`
# (each keyframe's `.build_panels()`), on the frozen scales `frozen` the
# keyframes draw with. A slab then keeps its height from keyframe to
# keyframe, as the frozen scales keep the axes; ggdist under gganimate scales
# each frame on its own instead. Only the state and time transitions freeze
# it: a reveal's early frames hold fewer rows, and taller densities, than
# the whole data.
.freeze_slab_peak <- function(base, builds, frozen) {
  for (j in seq_along(base@layers)) {
    lay <- base@layers[[j]]
    if (
      !identical(lay@mark, "halfeye") ||
        !identical(lay@stat_params$normalize %||% "all", "all")
    ) {
      next
    }
    top <- 0
    for (bp in builds) {
      for (p in bp$panels) {
        L <- p$resolved[[j]]
        if (is.null(L)) {
          next
        }
        va <- .dist_axes(.dist_orient(L))[["val"]]
        top <- max(top, .slab_peak_max(L, frozen[[va]]))
      }
    }
    if (top > 0) {
      base@layers[[j]]@stat_params$slab_peak <- top
    }
  }
  base
}

# The tallest slab density of half-eye layer `L` in one panel (0 for none),
# of the slabs `.emit_slabinterval()` draws on the trained value scale `sc`
# (`.slab_dens()`).
.slab_peak_max <- function(L, sc) {
  if (!isTRUE(L$n > 0L) || is.null(sc)) {
    return(0)
  }
  ax <- .dist_axes(.dist_orient(L))
  cells <- .dist_cells(L, ax[["cat"]])
  yv <- .summary_values(sc, rep_len(L$values[[ax[["val"]]]], L$n))
  dens <- .slab_dens(L, sc, cells)
  peaks <- vapply(
    seq_along(cells),
    function(k) {
      # a cell the emitter skips draws no slab
      if (sum(is.finite(yv[cells[[k]]$rows])) < 2L || is.null(dens[[k]])) {
        return(0)
      }
      max(dens[[k]]$y)
    },
    numeric(1)
  )
  max(peaks, 0)
}

# The densities of half-eye layer `L`'s slabs `cells` (`.dist_cells()`), as
# `.slab_estimate()` gives them, on its trained value scale `sc`: the slab
# stat's (`.stat_slab()`) when the scale maps every value to the native value
# the stat estimated from, else estimated again from the mapped values
# (`.native_values()`), as they are drawn.
.slab_dens <- function(L, sc, cells) {
  ax <- .dist_axes(.dist_orient(L))
  native <- .native_values(sc, rep_len(L$values[[ax[["val"]]]], L$n))
  native[!is.finite(native)] <- NA_real_
  .stat_dens_or(L, native, ".sl", cells, function() {
    .slab_estimate(L, native, cells)
  })
}

# A half-eye layer's `normalize` (`mark_halfeye()`), "all" by default.
.slab_normalize <- function(L) L$stat_params$normalize %||% "all"

# Native-coordinate vertices of a filled density polygon. `support` is the
# density support (`d$x`) already mapped to native on its own axis; `offset` is
# the normalised height (`.density_offset()`) laid out perpendicular from `base`.
# Orientation:
#   "violin" — mirrored about `base` (value axis), support runs along the other;
#   "slab"   — one-sided from `base` (flat edge at `base`, bulge to `base+offset`);
#   "ridge"  — one-sided, rising `offset` above a flat baseline at `base`.
# Returns `perp`/`supp`: the perpendicular (value) and support coordinates, which
# the caller assigns to x/y depending on which axis the value runs along.
.density_polygon <- function(support, base, offset, orient) {
  m <- length(support)
  supp <- c(support, rev(support))
  perp <- switch(
    orient,
    violin = c(base + offset, rev(base - offset)),
    slab = c(rep(base, m), base + rev(offset)),
    ridge = c(base + offset, rep(base, m))
  )
  list(perp = perp, supp = supp)
}

# A violin: a mirrored kernel-density of `y` per `x` category, drawn as a filled
# polygon whose half-width is the density scaled to the category band. Mirrors
# the boxplot layout (categorical x, value y). The densities are the violin
# stat's (`.violin_dens()`), so the half-widths can share one scale
# (`.violin_widths()`).
.emit_violin <- function(scene, L, scales) {
  orient <- .dist_orient(L)
  ax <- .dist_axes(orient)
  ca <- ax[["cat"]]
  va <- ax[["val"]]
  pt <- .dist_paint(L, scales, "grey70")
  alpha <- rep_len(.aes_alpha(L, scales, NA_real_), L$n)
  lwv <- .dist_linewidth(L, scales)
  band <- scales[[ca]]$band_width %||%
    .resolution(scales[[ca]]$map(L$values[[ca]]))
  hw0 <- .VIOLIN_HALFWIDTH * band
  sk <- .mark_sketch(L, scales)
  cells <- .violin_cells(L, scales, ca, span = 2 * hw0)
  est <- .violin_dens(L, scales[[va]], cells)
  for (k in which(!is.na(est$skip))) {
    .skip_group_warn(
      cells[[k]]$label,
      TRUE,
      est$skip[k],
      cli::format_inline("{.fn mark_violin}")
    )
  }
  dens <- est$dens
  widths <- .violin_widths(dens, est$counts, L$stat_params$scale %||% "area")
  for (k in seq_along(cells)) {
    d <- dens[[k]]
    if (is.null(d)) {
      next
    }
    cl <- cells[[k]]
    sel <- cl$rows
    i0 <- sel[1]
    # up the right side, then down the mirrored left side
    poly <- .density_polygon(
      d$x,
      cl$centre,
      widths[[k]] * hw0 * cl$share,
      "violin"
    )
    xy <- .dist_xy(scales, orient, poly$perp, poly$supp)
    scene <- .draw(
      scene,
      vellum::vl_polygon_grob(
        xy$x,
        xy$y,
        sketch = .sketch_bump(sk, k),
        gp = vellum::vl_gpar(
          fill = .pattern_at(L, scales, i0) %||% .paint_or(L, pt$fill[i0]),
          col = pt$col[i0],
          lwd = lwv[i0],
          alpha = gp_alpha(alpha[i0])
        )
      ),
      # PROVENANCE: a violin summarises all rows of its category (and sub-group).
      rows = sel
    )
  }
  scene
}

# The densities of violin layer `L`'s cells `cells` (`.dist_cells()`), as
# `.violin_estimate()` gives them, on its trained value scale `sc`: the
# violin stat's (`.stat_ydensity()`) for a violin whose values the scale maps
# to the native values the stat estimated from. The scale can map them to
# others the stat could not know -- `oob = "squish"` moves a value past a
# limit onto it, an infinite value sits on the panel edge -- and such a
# violin is estimated again from its mapped values (`.native_values()`), as
# it is drawn. So is every violin of a layer that did not go through the stat.
.violin_dens <- function(L, sc, cells) {
  ax <- .dist_axes(.dist_orient(L))
  native <- .native_values(sc, rep_len(L$values[[ax[["val"]]]], L$n))
  native[!is.finite(native)] <- NA_real_
  sv <- L$values$.vd_value
  stale <- if (is.null(sv) || is.null(L$dist_dens)) {
    rep(TRUE, length(cells))
  } else {
    vapply(
      cells,
      function(cl) !identical(native[cl$rows], sv[cl$rows]),
      logical(1)
    )
  }
  est <- list(
    dens = vector("list", length(cells)),
    counts = numeric(length(cells)),
    skip = rep(NA_character_, length(cells))
  )
  for (k in which(!stale)) {
    i <- cells[[k]]$rows[1]
    est$skip[k] <- L$values$.vd_skip[i]
    if (!is.na(L$values$.vd_cell[i])) {
      est$dens[k] <- list(L$dist_dens[[L$values$.vd_cell[i]]])
      est$counts[k] <- L$values$.vd_n[i]
    }
  }
  if (any(stale)) {
    again <- .violin_estimate(L, native, .stat_weights(L), cells[stale])
    est$dens[stale] <- again$dens
    est$counts[stale] <- again$counts
    est$skip[stale] <- again$skip
  }
  est
}

# Each violin's half-width profile as a fraction of the full half-band, by
# ggplot2's `scale` rule over the violins of one panel: "area" divides every
# density by the panel's largest, so violins compare by area as densities do;
# "count" also weighs each by its number of values `counts`; "width" scales
# each violin to its own peak. `dens` holds NULL for a violin not drawn.
.violin_widths <- function(dens, counts, scale) {
  drawn <- !vapply(dens, is.null, logical(1))
  if (!any(drawn)) {
    return(dens)
  }
  peak <- max(unlist(lapply(dens[drawn], function(d) d$y)))
  most <- max(counts[drawn])
  lapply(seq_along(dens), function(k) {
    d <- dens[[k]]
    if (is.null(d)) {
      return(NULL)
    }
    switch(
      scale,
      area = d$y / peak,
      count = d$y / peak * counts[k] / most,
      width = d$y / max(d$y)
    )
  })
}

# The cells of a violin layer (`.by_category()`). An identity violin is not
# dodged: grouped violins overlap at full width, as in ggplot2.
.violin_cells <- function(L, scales, ca, span) {
  .by_category(
    L,
    scales,
    ca,
    span = span,
    dodge = L$position %in% c("dodge", "dodge2")
  )
}

# A ridgeline plot: a kernel-density of `x` per `y` category, each drawn as a
# filled ridge whose baseline sits at the category's position. As in ggridges,
# the ridges of a panel share one bandwidth and one range (`.ridge_bw()`,
# `.ridge_range()`), and their heights share one scale: the tallest density of
# the panel rises `height` bands above its baseline, and every other ridge is
# drawn in proportion to it, so ridges compare by area as densities do. Drawn
# back-to-front so nearer ridges overlap farther ones. The densities are the
# ridgeline stat's (`.ridge_dens()`).
.emit_ridgeline <- function(scene, L, scales) {
  pt <- .dist_paint(L, scales, "grey70")
  band <- scales$y$band_width %||% 1
  scale_h <- (L$stat_params$height %||% .RIDGE_HEIGHT) * band
  alpha <- rep_len(.aes_alpha(L, scales, NA_real_), L$n)
  lwv <- .dist_linewidth(L, scales)
  sk <- .mark_sketch(L, scales)
  # Sub-groups share their category's baseline and overlap (ridges are compared
  # by outline, not set side by side).
  cells <- .by_category(L, scales, "y", dodge = FALSE)
  dens <- .ridge_dens(L, scales$x, cells)
  bw <- attr(dens, "bw")
  if (is.character(.density_param(L, "bw")) && is.numeric(bw)) {
    .inform_ridge_bw(bw)
  }
  peak <- max(0, unlist(lapply(dens, function(d) d$y)))
  # back-to-front, so nearer (lower) ridges overlap farther ones
  for (k in rev(seq_along(cells))) {
    cl <- cells[[k]]
    sel <- cl$rows
    d <- dens[[k]]
    if (is.null(d)) {
      next
    }
    i0 <- sel[1]
    poly <- .density_polygon(
      d$x,
      cl$centre,
      d$y / peak * scale_h,
      "ridge"
    )
    xy <- .xy_units(scales, poly$supp, poly$perp)
    scene <- .draw(
      scene,
      vellum::vl_polygon_grob(
        xy$x,
        xy$y,
        sketch = .sketch_bump(sk, k),
        gp = vellum::vl_gpar(
          fill = .pattern_at(L, scales, i0) %||% .paint_or(L, pt$fill[i0]),
          col = pt$col[i0],
          lwd = lwv[i0],
          alpha = gp_alpha(alpha[i0])
        )
      ),
      # PROVENANCE: a ridge summarises all rows of its category (and sub-group).
      rows = sel
    )
  }
  scene
}

# The densities of ridgeline layer `L`'s cells `cells` (`.dist_cells()`), as
# `.ridge_estimate()` gives them, on its trained x scale `sc`: the ridgeline
# stat's (`.stat_density_ridges()`) when the scale maps every value to the
# native value the stat estimated from. The ridges share one bandwidth and
# range, so when it maps any to another (`oob = "squish"`, an infinite value
# on the panel edge), or the layer did not go through the stat, they are all
# estimated again from the mapped values (`.native_values()`), as they are
# drawn.
.ridge_dens <- function(L, sc, cells) {
  native <- .native_values(sc, rep_len(L$values$x, L$n))
  native[!is.finite(native)] <- NA_real_
  .stat_dens_or(L, native, ".rd", cells, function() {
    .ridge_estimate(L, native, cells)
  })
}

# The densities of a density layer `L`'s cells `cells` from its stat
# (`L$dist_dens`, each row's cell in column `<prefix>_cell`), when the scale
# maps its values to the native values `native` the stat estimated from
# (`<prefix>_value`), else `again()`, an estimate from `native`.
.stat_dens_or <- function(L, native, prefix, cells, again) {
  sv <- L$values[[paste0(prefix, "_value")]]
  if (is.null(sv) || is.null(L$dist_dens) || !identical(native, sv)) {
    return(again())
  }
  cell <- L$values[[paste0(prefix, "_cell")]]
  dens <- lapply(cells, function(cl) {
    k <- cell[cl$rows[1]]
    if (!is.na(k)) L$dist_dens[[k]]
  })
  attributes(dens) <- attributes(L$dist_dens)
  dens
}

# The one bandwidth every ridge of a ridgeline layer (in one panel) shares, as
# ggridges chooses it: the mean of the rule `bw`'s bandwidths of the ridges
# (cells of category `cats` and sub-group `group`) with at least two finite
# values `vals`. A shared bandwidth keeps the ridges' smoothness comparable; a
# ridge with few values is not drawn smoother than its neighbours. A numeric
# `bw` is used as given.
.ridge_bw <- function(vals, cats, group, bw) {
  if (is.numeric(bw)) {
    return(bw)
  }
  bws <- .ridge_cell_bws(vals, cats, group, bw)
  # no ridge to draw: each cell falls back to its own rule
  if (!length(bws)) bw else mean(bws)
}

# The rule `bw`'s bandwidth of each ridge (`.ridge_bw()`) with at least two
# finite values, dropping those the rule cannot choose.
.ridge_cell_bws <- function(vals, cats, group, bw) {
  n <- length(vals)
  key <- as.character(rep_len(cats, n))
  if (!is.null(group)) {
    key <- paste(key, as.character(rep_len(group, n)), sep = "\r")
  }
  ok <- is.finite(vals)
  cells <- Filter(function(v) length(v) > 1L, split(vals[ok], key[ok]))
  bws <- vapply(cells, function(v) .density_bw(v, bw), numeric(1))
  unname(bws[is.finite(bws)])
}

# The range every ridge of a ridgeline panel is drawn over, as ggridges draws
# it: from the panel's smallest to its largest value `vals`, padded by the
# three (adjusted) bandwidths `stats::density()` pads a curve by. NULL without
# a bandwidth (`.ridge_bw()` found no ridge to draw) or finite values.
.ridge_range <- function(vals, bw, adjust) {
  rng <- .finite_range(vals)
  if (!is.numeric(bw) || is.null(rng)) {
    return(NULL)
  }
  rng + c(-3, 3) * bw * adjust
}

# The message ggridges gives when it chooses a ridgeline's joint bandwidth.
.inform_ridge_bw <- function(bw) {
  rlang::inform(
    paste0("Picking joint bandwidth of ", signif(bw, 3)),
    class = "vellumplot_ridge_bandwidth"
  )
}

# `base` (an animation's spec, before it is split into states or frames) with
# every ridgeline layer's bandwidth rule settled, per facet panel, to one
# bandwidth over all the `specs` its keyframes compile: the mean of the rule's
# bandwidths of every ridge the panel draws in any of them (`.ridge_bw()`), as
# a static plot chooses one per panel. They are kept by panel in the layer's
# `panel_bw` (`.ridge_panel_key()`), which `.panel_inputs()` hands each
# panel's layer as its `bw`. The keyframes then draw with one bandwidth per
# panel, so a ridge keeps its smoothness from state to state, and each choice
# is announced once per animation, not once per keyframe.
.freeze_ridge <- function(base, specs) {
  todo <- which(vapply(
    base@layers,
    function(l) {
      identical(l@mark, "ridgeline") &&
        is.character(l@stat_params$bw %||% .DENSITY_PARAMS$bw$default)
    },
    logical(1)
  ))
  if (!length(todo)) {
    return(base)
  }
  native <- .ridge_native(base)
  for (i in todo) {
    rule <- base@layers[[i]]@stat_params$bw %||% .DENSITY_PARAMS$bw$default
    pooled <- list()
    for (s in specs) {
      for (p in .facet_assign(s)$panels) {
        L <- .panel_inputs(s, p)[[i]]$L
        key <- .ridge_panel_key(p)
        pooled[[key]] <- c(
          pooled[[key]],
          .ridge_cell_bws(native(L$values$x), L$values$y, .group_key(L), rule)
        )
      }
    }
    pooled <- Filter(length, pooled)
    if (length(pooled)) {
      panel_bw <- vapply(pooled, mean, numeric(1))
      base@layers[[i]]@stat_params$panel_bw <- panel_bw
      for (bw in panel_bw) {
        .inform_ridge_bw(bw)
      }
    }
  }
  base
}

# The key of a facet panel `panel` (`.facet_assign()`) under which
# `.freeze_ridge()` keeps its bandwidth: its grid cell, which an animation
# keeps for every keyframe, as each lays its panels out from the whole data.
.ridge_panel_key <- function(panel) paste(panel$r, panel$c)

# The resolved ridgeline layer `L` of facet panel `panel` with the bandwidth
# `.freeze_ridge()` settled for that panel as its `bw`, if any.
.ridge_panel_bw <- function(L, panel) {
  bw <- L$stat_params$panel_bw[.ridge_panel_key(panel)]
  if (identical(L$mark, "ridgeline") && length(bw) && !is.na(bw)) {
    L$stat_params$bw <- unname(bw)
  }
  L
}

# A function taking a ridgeline's `x` values to the native units its density
# is estimated in (`.native_values()`), from the x scale `spec` sets, before
# that scale is trained: through the scale's transform, or as they are on a
# binned axis.
.ridge_native <- function(spec) {
  ss <- .scale_for(spec, "x")
  if (!is.null(ss) && identical(ss@type, "binned")) {
    return(as.numeric)
  }
  tr <- .resolve_trans(ss)$transform
  function(v) suppressWarnings(tr(as.numeric(v)))
}

# Equal-tailed quantile point-interval of a sample: the centre (median or mean)
# and the (lower, upper) bounds at each probability in `widths`. The emitter
# passes the values in the value axis's native (transformed) units, as ggdist
# summarises after the scale transform: on a log axis the mean is the
# geometric mean and the intervals are those of the log values.
.point_interval <- function(v, widths, point) {
  v <- v[is.finite(v)]
  ctr <- if (identical(point, "mean")) mean(v) else stats::median(v)
  ints <- lapply(widths, function(w) {
    a <- (1 - w) / 2
    unname(stats::quantile(v, c(a, 1 - a)))
  })
  list(point = ctr, ints = ints)
}

# ggdist-style slab + interval, per category. Always draws a point-interval
# (median/mean point, thick inner + thin outer quantile bars); with `slab = TRUE`
# also draws a one-sided density "slab" (half violin) to the right of the tick,
# or above it when horizontal (categories on y, `orientation = "y"`).
# Aimed at sample/posterior input: many `y` rows per category.
.emit_slabinterval <- function(scene, L, scales, slab) {
  orient <- .dist_orient(L)
  ax <- .dist_axes(orient)
  ca <- ax[["cat"]]
  va <- ax[["val"]]
  raw <- rep_len(L$values[[va]], L$n)
  yv <- .summary_values(scales[[va]], raw)
  band <- scales[[ca]]$band_width %||%
    .resolution(scales[[ca]]$map(L$values[[ca]]))
  widths <- sort(L$stat_params$width %||% c(0.66, 0.95))
  point <- L$stat_params$point %||% "median"
  colv <- rep_len(.aes_colour(L, scales, "grey30"), L$n)
  # the slab takes `fill` (ggdist's slab fill); `color` then paints only the
  # point-interval, while a lone `color` still colours both
  slabv <- .fill_and_outline(L, scales, "grey30", L$n)$fill
  alpha <- rep_len(.aes_alpha(L, scales, NA_real_), L$n)
  hw0 <- (L$stat_params$scale %||% .SLAB_WIDTH) * band
  sk <- .mark_sketch(L, scales)
  mrk <- if (slab) "mark_halfeye" else "mark_interval"
  has_lwd <- !is.null(L$params$linewidth) ||
    (!is.null(scales$linewidth) && !is.null(L$values$linewidth))
  lwv <- .dist_linewidth(L, scales)
  # inner intervals thick, outer thin; drawn widest-first so the thick bar is on top
  lwd_by_width <- seq(4, 1.5, length.out = length(widths))
  cells <- .by_category(L, scales, ca, span = .SLAB_WIDTH * band)
  # A point-interval summarises a distribution: a cell with fewer than 2
  # finite observations (a single/absent value has no interval and would
  # otherwise feed NA coordinates into the grobs) is skipped, matching
  # `.stat_density`.
  enough <- vapply(
    cells,
    function(cl) sum(is.finite(yv[cl$rows])) >= 2L,
    logical(1)
  )
  # the slabs' densities first, so `normalize` can scale them together
  dens <- vector("list", length(cells))
  if (slab) {
    dens <- .slab_dens(L, scales[[va]], cells)
    dens[!enough] <- list(NULL)
  }
  peaks <- if (slab) {
    .slab_peaks(
      dens,
      vapply(cells, function(cl) cl$level, integer(1)),
      .slab_normalize(L),
      L$stat_params$slab_peak %||% L$slab_peak
    )
  }

  for (k in seq_along(cells)) {
    cl <- cells[[k]]
    sel <- cl$rows
    if (!enough[k]) {
      cli::cli_warn(
        "Skipping {.field {cl$label}}: {.fn {mrk}} needs at least 2 points."
      )
      next
    }
    xc <- cl$centre
    ccol <- colv[sel[1]]
    a <- alpha[sel[1]]
    d <- dens[[k]]

    if (!is.null(d)) {
      # up the flat left edge, down the bulge
      poly <- .density_polygon(
        d$x,
        xc,
        .density_offset(d, hw0 * cl$share, peaks[k]),
        "slab"
      )
      xy <- .dist_xy(scales, orient, poly$perp, poly$supp)
      scene <- .draw(
        scene,
        vellum::vl_polygon_grob(
          xy$x,
          xy$y,
          sketch = .sketch_bump(sk, k),
          gp = vellum::vl_gpar(
            fill = .pattern_at(L, scales, sel[1]) %||%
              .paint_or(L, slabv[sel[1]]),
            col = NA,
            # honour a mapped/constant alpha; fall back to the slab's native 0.5
            alpha = gp_alpha(if (is.na(a)) 0.5 else a)
          )
        ),
        rows = sel
      )
    }

    pit <- .point_interval(yv[sel], widths, point)
    # a set or mapped `linewidth` draws every interval of the cell at that
    # width, as ggdist draws it
    lwd_k <- if (has_lwd) rep(lwv[sel[1]], length(widths)) else lwd_by_width
    # widest first (widths is sorted ascending) so the thick inner bar draws last
    for (wi in rev(seq_along(widths))) {
      lo <- pit$ints[[wi]][1]
      hi <- pit$ints[[wi]][2]
      ab <- .dist_xy(scales, orient, c(xc, xc), c(lo, hi))
      scene <- .draw(
        scene,
        vellum::vl_segments_grob(
          ab$x[1],
          ab$y[1],
          ab$x[2],
          ab$y[2],
          gp = vellum::vl_gpar(
            col = ccol,
            lwd = lwd_k[wi],
            alpha = gp_alpha(a)
          )
        ),
        # PROVENANCE: this category's rows -- the bar keys to its datum like the
        # slab and centre point do (a single segment, so the first key is used).
        rows = sel
      )
    }
    pt <- .dist_xy(scales, orient, xc, pit$point)
    scene <- .draw(
      scene,
      vellum::vl_points_grob(
        pt$x,
        pt$y,
        size = vellum::vl_unit(2, "mm"),
        shape = "circle",
        gp = vellum::vl_gpar(fill = ccol, col = ccol, alpha = gp_alpha(a))
      ),
      rows = sel
    )
  }
  scene
}

.emit_halfeye <- function(scene, L, scales) {
  .emit_slabinterval(scene, L, scales, slab = TRUE)
}

.emit_interval <- function(scene, L, scales) {
  .emit_slabinterval(scene, L, scales, slab = FALSE)
}
