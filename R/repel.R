#' @include classes.R compile-marks.R
NULL

# Label repulsion (ggrepel-style), resolved by the engine's placement solver.
#
# `vl_place()` / `vl_repel()` (vellum) solve label collisions over the scene's
# *resolved device geometry* and express the answer as an absolute millimetre
# offset added on top of each label's existing coordinate. Because that offset is
# a compound `<anchor> + <mm>` unit resolved at render, repel is
# coordinate-system agnostic: faceted, polar and warped panels are just more
# boxes to the solver, and every panel is solved together. So repel here is a
# single post-compile pass over the built scene -- no second compile, no
# per-panel affine, and no "single cartesian panel only" limit.
#
# Flow (`.repel_scene`): the marks compile once with each repel label emitted as
# a NAMED node ("repel:<panel>:<layer>:<group>"; a mark_label's rounded
# background as "repelbg:<...>"). Then: solve (`vl_place`), shift each label node
# -- and its background -- by the solved offset, and draw a leader from each
# moved label back to its anchor. Every other mark is an obstacle by default (a
# point under the label is avoided); an obstacle that *contains* a label is
# background, not a collision (vellum handles that).

# Do any of a spec's layers request repulsion?
.any_repel <- function(spec) {
  if (!S7::S7_inherits(spec, PlotSpec)) {
    return(FALSE)
  }
  for (L in spec@layers) {
    if (isTRUE(L@stat_params$repel$on)) {
      return(TRUE)
    }
  }
  FALSE
}

# `point_padding` and `seed` stay in the text marks' signatures so code ported
# from ggrepel runs, but they steer nothing: the solver pads every label by
# `box_padding` and is deterministic. Passing either warns, so a ported
# example does not silently do nothing.
.repel_warn_ignored <- function(fn, point_padding, seed) {
  args <- c("point_padding", "seed")[c(point_padding, seed)]
  if (!length(args)) {
    return(invisible())
  }
  cli::cli_warn(
    c(
      "{.fn {fn}} ignores {.arg {args}}.",
      "i" = "The repel solver is deterministic and pads every label by {.arg box_padding}; set {.arg box_padding} to keep labels further apart."
    ),
    class = "vellumplot_repel_ignored_arg"
  )
  invisible()
}

# The repel params stored on a text/label layer, or NULL when repel is off.
.repel_params <- function(
  repel,
  box_padding,
  point_padding,
  min_segment_length,
  seed,
  avoid = "marks"
) {
  if (!isTRUE(repel)) {
    return(NULL)
  }
  list(
    on = TRUE,
    box_padding = box_padding,
    min_segment_length = min_segment_length,
    # What the solve treats as obstacles: "marks" (the default -- scatter text
    # dodges every mark) or "labels" (direct series labels belong AT their line
    # end, so they may only be pushed off each other, never off the marks).
    avoid = avoid
  )
}

# The node name a repel label (or its background) carries, unique per panel so a
# faceted layer's per-panel copies never collide. The layer context's `panel`
# is the enclosing panel (`.mark_panel_id()`: "panel-r-c", "cell-<k>" or
# "cell-<k>-panel-r-c"), or absent for a lone panel.
.repel_name <- function(gi, bg = FALSE) {
  pn <- .mark_panel_id()
  if (is.null(pn) || is.na(pn)) {
    pn <- "p"
  }
  sprintf(
    "%s:%s:%s:%d",
    if (bg) "repelbg" else "repel",
    pn,
    .ctx_plot()$layer$layer %||% 0L,
    gi
  )
}

# The node glyph under each repelled node label, keyed by the label
# node's name: per label element, the glyph radius (mm, 0 where no glyph sits at
# the label's vertex) and the label's nudge off its vertex (device-oriented mm),
# so the leader can stop at the glyph's rim instead of crossing it to the centre.
# Noted in the compile context while the marks compile (`.ctx_note_glyph()`,
# R/context.R), read by `.repel_leaders()` from the context of the compile
# that drew the scene.

# The node glyphs of a panel's resolved layers: their native x/y and radius
# (mm), from `mark_nodes()` (the marker size is its radius) and
# `mark_node_pie()` (the pie radius). NULL when the panel has no repelled node
# labels or no node glyphs.
.node_glyphs <- function(resolved, scales) {
  wants <- any(vapply(
    resolved,
    function(L) {
      identical(L$mark, "node_text") && isTRUE(L$stat_params$repel$on)
    },
    logical(1)
  ))
  if (!wants) {
    return(NULL)
  }
  out <- list()
  for (L in resolved) {
    r <- switch(
      L$mark,
      nodes = rep_len(.aes_size(L, scales, 1), L$n),
      node_pie = .node_pie_radius(L, scales, L$n),
      NULL
    )
    if (is.null(r) || !L$n) {
      next
    }
    out[[length(out) + 1L]] <- data.frame(
      x = rep_len(as.numeric(L$values$x), L$n),
      y = rep_len(as.numeric(L$values$y), L$n),
      r = as.numeric(r)
    )
  }
  if (!length(out)) {
    return(NULL)
  }
  do.call(rbind, out)
}

# Note the glyph radius and nudge of the label elements `idx` of a node-label
# layer, drawn as the repel node `name` at vertices `x`/`y` (raw values).
.repel_note_glyphs <- function(name, L, idx, x, y, scales) {
  g <- scales$node_glyphs
  r <- numeric(length(idx))
  if (!is.null(g) && nrow(g)) {
    key <- function(a, b) sprintf("%.15g %.15g", a, b)
    gk <- key(g$x, g$y)
    lk <- key(as.numeric(x), as.numeric(y))
    # the largest glyph at each label's vertex (a pie over a node marker)
    big <- tapply(g$r, gk, max, na.rm = TRUE)
    r <- unname(big[lk])
    r[!is.finite(r)] <- 0
  }
  nu <- .nudge_mm(L, idx, scales)
  .ctx_note_glyph(
    .ctx_compile(),
    name,
    list(
      r = r,
      nx = rep_len(as.numeric(nu$x %||% 0), length(idx)),
      ny = rep_len(as.numeric(nu$y %||% 0), length(idx))
    )
  )
  invisible()
}

# The tuning for the whole-scene solve. All repel labels are solved together, so
# a single set applies; take it from the first repel layer. A label first
# travels up to `.REPEL_REACH` mm from its anchor (see `.repel_solve()`).
.repel_scene_params <- function(spec) {
  for (L in spec@layers) {
    pr <- L@stat_params$repel
    if (isTRUE(pr$on)) {
      return(list(
        padding = pr$box_padding %||% 1,
        max_shift = .REPEL_REACH,
        min_seg = pr$min_segment_length %||% 2
      ))
    }
  }
  list(padding = 1, max_shift = .REPEL_REACH, min_seg = 2)
}

# The reach (mm) of the first solve, then of the solves a crowd that still
# overlaps gets: 15 mm lets five labels stacked on one point fan out clear
# whatever the font's metrics (at 10 mm, wider fonts left two of them
# overlapping). A reach past 15 mm stays within `.REPEL_REACH_SHARE` of the
# smallest panel's diagonal.
.REPEL_REACH <- 10
.REPEL_WIDER <- c(15, 25, 40)
.REPEL_REACH_SHARE <- 0.1

# Resolve label repulsion over a fully compiled scene: solve, shift each label
# (and its background) by the solved mm offset, then draw the leaders. Returns
# the edited scene. A no-op when the scene carries no named repel labels.
# `ctx` is the context of the compile that drew `scene` (R/context.R), whose
# node glyphs the leaders stop at.
.repel_scene <- function(scene, spec, ctx) {
  out <- .repel_solve(scene, spec, ctx)
  # Each edit builds a new scene, which drops the compile's attributes (the
  # provenance among them); the labels keep their ids, so the records still
  # name them at their moved positions.
  keep <- grep("^vellumplot_", names(attributes(scene)), value = TRUE)
  for (nm in keep) {
    attr(out, nm) <- attr(scene, nm)
  }
  out
}

.repel_solve <- function(scene, spec, ctx) {
  labs <- grep("^repel:", vellum::vl_node_names(scene), value = TRUE)
  if (!length(labs)) {
    return(scene)
  }
  p <- .repel_scene_params(spec)
  # When every repel layer is a direct-label layer ("labels" mode), the solver
  # avoids only the labels themselves -- an end-of-line label must not be shoved
  # off its own (or a neighbour's) polyline, whose bounding box spans the whole
  # diagonal. Otherwise keep the default (avoid every mark), as scatter text wants.
  avoid <- if (.repel_avoid_labels_only(spec)) labs else NULL
  solve <- function(reach) {
    vellum::vl_place(
      scene,
      labels = labs,
      avoid = avoid,
      padding = p$padding,
      max_shift = reach
    )
  }
  sol <- solve(p$max_shift)
  if (!nrow(sol)) {
    return(scene)
  }
  # A crowd the first solve leaves overlapping is solved again with a longer
  # reach, but only a solve that clears every label replaces the first: one
  # that leaves others overlapping would carry labels far from what they
  # label for nothing (and can leave more overlapping, not fewer). Past
  # 15 mm the reach stays within a tenth of the smallest panel's diagonal,
  # where a leader still reads as belonging to its point. The extra solves
  # run only while labels overlap, and stop at the first that clears them.
  if (.repel_overlapping(.repel_solved_boxes(sol, scene@dpi))) {
    cap <- NULL
    tried <- p$max_shift
    for (reach in .REPEL_WIDER) {
      if (reach > 15) {
        cap <- cap %||% (.REPEL_REACH_SHARE * .repel_panel_diagonal(scene))
        reach <- min(reach, cap)
      }
      if (reach <= tried + 1e-9) {
        next
      }
      tried <- reach
      wide <- solve(reach)
      if (!.repel_overlapping(.repel_solved_boxes(wide, scene@dpi))) {
        sol <- wide
        break
      }
    }
  }
  scene <- .repel_shift(scene, sol)
  # Re-solve the shifted scene: the labels no longer overlap, so this returns
  # each label's box at its *moved* position (the residual dx/dy is ~0). Those
  # boxes are where the leaders must land.
  moved <- vellum::vl_place(
    scene,
    labels = labs,
    avoid = avoid,
    padding = p$padding,
    max_shift = p$max_shift
  )
  .repel_warn_overlaps(moved)
  # The leaders are drawn after the plot's draw, so they get a plot context
  # of their own with the plot's paint (their grey follows a dark theme's
  # ink).
  old_ctx <- .ctx_bind(.plot_ctx(ctx, theme = .theme_of(spec)))
  on.exit(.ctx_bind(old_ctx), add = TRUE)
  .repel_leaders(scene, sol, moved, spec@dpi, spec@height, p$min_seg)
}

# Labels the solver could not move clear within the travel budget stay
# where it left them: when their text boxes (`placed`, each label's device
# box where it is drawn) still overlap another label's, say so, as ggrepel
# does for the labels it gives up on, rather than overprint in silence. The
# solver's own `resolved` flag is no count of that: it pads every box and
# counts any mark it touches.
.repel_warn_overlaps <- function(placed) {
  n <- .repel_overlapping(placed)
  if (!n) {
    return(invisible())
  }
  cli::cli_warn(
    c(
      "{n} repelled label{?s} still overlap{?s/} another label.",
      "i" = "Give the plot more room or label fewer points."
    ),
    class = "vellumplot_repel_unresolved"
  )
  invisible()
}

# The device boxes (px) of the labels a solve `sol` (`vellum::vl_place()`)
# moves, where they land: each box shifted by its solved mm offset (up for
# a positive `dy`, as device y grows downward).
.repel_solved_boxes <- function(sol, dpi) {
  dx <- sol$dx / 25.4 * dpi
  dy <- -sol$dy / 25.4 * dpi
  data.frame(
    x0 = sol$x0 + dx,
    x1 = sol$x1 + dx,
    y0 = sol$y0 + dy,
    y1 = sol$y1 + dy
  )
}

# The diagonal (mm) of the smallest panel of a scene (the page's when it
# names none).
.repel_panel_diagonal <- function(scene) {
  pn <- vellum::vl_scene_model(scene)$panels
  pn <- pn[grepl("(^|-)panel-[0-9]+-[0-9]+$", pn$name), , drop = FALSE]
  if (!nrow(pn)) {
    w <- vellum::vl_convert(scene@width, "mm")
    h <- vellum::vl_convert(scene@height, "mm")
    return(sqrt(w^2 + h^2))
  }
  min(sqrt((pn$px1 - pn$px0)^2 + (pn$py1 - pn$py0)^2)) / scene@dpi * 25.4
}

# How many of the label boxes `b` (device px, `x0`/`y0`/`x1`/`y1`) overlap
# another one by more than half a pixel each way (boxes that only touch do
# not count).
.repel_overlapping <- function(b, tol = 0.5) {
  n <- nrow(b)
  if (n < 2L) {
    return(0L)
  }
  hit <- logical(n)
  for (i in seq_len(n - 1L)) {
    j <- seq.int(i + 1L, n)
    o <- pmin(b$x1[i], b$x1[j]) - pmax(b$x0[i], b$x0[j]) > tol &
      pmin(b$y1[i], b$y1[j]) - pmax(b$y0[i], b$y0[j]) > tol
    if (any(o)) {
      hit[i] <- TRUE
      hit[j[o]] <- TRUE
    }
  }
  sum(hit)
}

# TRUE when every repel-enabled layer asks to avoid only the other labels (the
# direct-series-label mode). A mixed plot (any scatter-text repel) falls back to
# avoiding all marks, so those labels still dodge the geometry.
.repel_avoid_labels_only <- function(spec) {
  modes <- character(0)
  for (L in spec@layers) {
    pr <- L@stat_params$repel
    if (isTRUE(pr$on)) {
      modes <- c(modes, pr$avoid %||% "marks")
    }
  }
  length(modes) > 0L && all(modes == "labels")
}

# Shift each solved label node -- and its paired "repelbg:" background box, if
# any -- by the solved per-index mm offset. Mirrors `vellum::vl_repel()`'s edit,
# but also carries a mark_label's rounded background along with its text so the
# two move as one.
.repel_shift <- function(scene, sol) {
  present <- vellum::vl_node_names(scene)
  for (nm in unique(sol$name)) {
    s <- sol[sol$name == nm, , drop = FALSE]
    s <- s[order(s$index), , drop = FALSE]
    scene <- .repel_move_node(scene, nm, s$dx, s$dy, present, s$index)
    bg <- sub("^repel:", "repelbg:", nm)
    scene <- .repel_move_node(scene, bg, s$dx, s$dy, present, s$index)
  }
  scene
}

# Add an absolute (mm) offset to a named node's anchor. A text label has no
# background, so the "repelbg:" name is skipped when it is not in `present`
# (`vl_get_node()` aborts on an unknown name rather than returning NULL).
#
# `vl_place()` reports only the elements it could place -- it skips a label
# whose box is not finite -- so `dx`/`dy` can be shorter than the node. They are
# scattered onto the node's elements by `index` (1-based); an element the solver
# skipped stays where it is.
.repel_move_node <- function(scene, name, dx, dy, present, index = NULL) {
  if (!name %in% present) {
    return(scene)
  }
  node <- vellum::vl_get_node(scene, name)
  m <- max(length(node@x), length(node@y), index, length(dx))
  ox <- numeric(m)
  oy <- numeric(m)
  index <- index %||% seq_along(dx)
  ox[index] <- dx
  oy[index] <- dy
  nx <- vctrs::vec_recycle(node@x, m)
  ny <- vctrs::vec_recycle(node@y, m)
  vellum::vl_edit_node(
    scene,
    name,
    x = nx + vellum::vl_unit(ox, "mm"),
    y = ny + vellum::vl_unit(oy, "mm")
  )
}

# The point on a box's edge nearest the anchor, for a leader's far end (so the
# line stops at the box rather than crossing the text). Vectorised.
.repel_edge <- function(cx, cy, hw, hh, ax, ay) {
  dx <- ax - cx
  dy <- ay - cy
  tx <- ifelse(dx != 0, hw / abs(dx), Inf)
  ty <- ifelse(dy != 0, hh / abs(dy), Inf)
  t <- pmin(tx, ty, 1)
  list(x = cx + dx * t, y = cy + dy * t)
}

# The noted glyph radius and nudge (mm) of each solved label element (rows of
# `sol`); zero where none was noted.
.repel_glyph_lookup <- function(sol) {
  cc <- .ctx_compile()
  n <- nrow(sol)
  out <- list(r = numeric(n), nx = numeric(n), ny = numeric(n))
  for (i in seq_len(n)) {
    g <- .ctx_glyph(cc, sol$name[i])
    j <- sol$index[i]
    if (is.null(g) || j > length(g$r)) {
      next
    }
    out$r[i] <- g$r[j]
    out$nx[i] <- g$nx[j]
    out$ny[i] <- g$ny[j]
  }
  out
}

# Draw a thin leader from each moved label back to its anchor. Drawn in device
# space at the scene root (px -> mm, y flipped from device-down to root-up), so
# it is coordinate-agnostic exactly like the offsets: it needs no panel viewport
# and works under any coord. `sol` supplies each label's ORIGINAL box (its
# anchor); `moved` the box after shifting. A leader is drawn only when the label
# travelled at least `min_seg` mm, and it ends at the moved box's nearest edge.
.repel_leaders <- function(scene, sol, moved, dpi, height_in, min_seg) {
  key <- function(d) paste(d$name, d$index, sep = "\r")
  m <- moved[match(key(sol), key(moved)), , drop = FALSE]
  ax <- (sol$x0 + sol$x1) / 2
  ay <- (sol$y0 + sol$y1) / 2
  mx <- (m$x0 + m$x1) / 2
  my <- (m$y0 + m$y1) / 2
  hw <- (m$x1 - m$x0) / 2
  hh <- (m$y1 - m$y0) / 2
  min_px <- min_seg / 25.4 * dpi
  dist <- sqrt((mx - ax)^2 + (my - ay)^2)
  keep <- is.finite(dist) & is.finite(mx) & dist >= min_px
  if (!any(keep)) {
    return(scene)
  }
  # A node label's leader runs from its vertex (the anchor less the label's
  # nudge) and stops at the node glyph's rim, plus the small gap edges leave,
  # rather than crossing the glyph to its centre.
  gl <- .repel_glyph_lookup(sol)
  px_mm <- dpi / 25.4
  cx <- ax - gl$nx * px_mm
  cy <- ay + gl$ny * px_mm # device y runs down
  glyph <- gl$r > 0
  ox <- ifelse(glyph, cx, ax)
  oy <- ifelse(glyph, cy, ay)
  edge <- .repel_edge(mx, my, hw, hh, ox, oy)
  rim <- ifelse(glyph, (gl$r + 0.4) * px_mm, 0)
  len <- sqrt((edge$x - ox)^2 + (edge$y - oy)^2)
  # a label still touching its glyph needs no leader
  keep <- keep & (!glyph | (is.finite(len) & len > rim))
  if (!any(keep)) {
    return(scene)
  }
  t <- ifelse(glyph & len > 0, rim / len, 0)
  ax <- ox + (edge$x - ox) * t
  ay <- oy + (edge$y - oy) * t
  edge <- list(x = edge$x[keep], y = edge$y[keep])
  h_px <- height_in * dpi
  x2mm <- function(px) px / dpi * 25.4
  y2mm <- function(py) (h_px - py) / dpi * 25.4
  vellum::vl_draw(
    scene,
    vellum::vl_segments_grob(
      vellum::vl_unit(x2mm(ax[keep]), "mm"),
      vellum::vl_unit(y2mm(ay[keep]), "mm"),
      vellum::vl_unit(x2mm(edge$x), "mm"),
      vellum::vl_unit(y2mm(edge$y), "mm"),
      gp = vellum::vl_gpar(col = .geom_paint("grey50", "neutral"), lwd = 0.4)
    )
  )
}
