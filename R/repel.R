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

# The node glyphs of a panel's resolved layers: their raw x/y, radius (mm),
# from `mark_nodes()` (the marker size is its radius) and `mark_node_pie()`
# (the pie radius), and for the repel pass their scale-mapped `xn`/`yn`, their
# drawn reach `rim` (mm, the radius plus half the outline) and whether they
# show at all (`visible`: not fully transparent, and for a marker not missing
# its colour). NULL when the panel has no repelled node labels or no node
# glyphs.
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
    n <- L$n
    if (!n || !L$mark %in% c("nodes", "node_pie")) {
      next
    }
    if (identical(L$mark, "nodes")) {
      r <- rep_len(.aes_size(L, scales, 1), n)
      # a marker is outlined at the default line width
      half <- 0.5 / .MM_TO_LWD
      alpha <- rep_len(.aes_alpha(L, scales, NA_real_), n)
      cm <- .colour_missing(L, scales$color, n)
      shown <- if (is.null(cm)) rep(TRUE, n) else !cm
    } else {
      sp <- L$stat_params
      r <- .node_pie_radius(L, scales, n)
      half <- (sp$linewidth %||% 0) / .MM_TO_LWD / 2
      alpha <- rep_len(sp$alpha %||% NA_real_, n)
      # a node whose weights are all zero draws no wedge
      shown <- rowSums(abs(sp$weights), na.rm = TRUE) > 0
    }
    x <- rep_len(L$values$x, n)
    y <- rep_len(L$values$y, n)
    out[[length(out) + 1L]] <- data.frame(
      x = as.numeric(x),
      y = as.numeric(y),
      r = as.numeric(r),
      xn = as.numeric(scales$x$map(x)),
      yn = as.numeric(scales$y$map(y)),
      rim = as.numeric(r) + half,
      visible = shown & !(is.finite(alpha) & alpha <= 0)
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
  # The glyph records and the leaders read the compile's context; the
  # leaders get a plot context of their own with the plot's paint (their
  # grey follows a dark theme's ink).
  old_ctx <- .ctx_bind(.plot_ctx(ctx, theme = .theme_of(spec)))
  on.exit(.ctx_bind(old_ctx), add = TRUE)
  # Node glyphs are hard obstacles: the solver weighs them like any other
  # mark, so in a crowd it can leave a node label on a pie or marker
  # (even its own) to come clear of edges. A label may travel as far as the
  # longest reach above to get off them.
  node_rows <- .repel_node_label_rows(sol, spec)
  glyphs <- if (any(node_rows)) .repel_glyphs(scene)
  if (!is.null(glyphs)) {
    reach <- max(
      15,
      min(
        max(.REPEL_WIDER),
        .REPEL_REACH_SHARE * .repel_panel_diagonal(scene)
      )
    )
    sol <- .repel_glyph_repair(
      scene,
      sol,
      node_rows,
      glyphs,
      p$padding,
      reach
    )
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
  if (!is.null(glyphs)) {
    .repel_warn_glyphs(moved, .repel_node_label_rows(moved, spec), glyphs)
  }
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

# Note where a cartesian panel's node glyphs are (`.node_glyphs()`), under
# the panel's viewport name `vname`, for the repel pass to place in device
# space. Under `coord_flip()` (`flip`) the panel's horizontal axis shows y,
# so the glyphs' mapped positions swap.
.repel_note_panel_glyphs <- function(vname, glyphs, flip = FALSE) {
  if (is.null(glyphs) || !nrow(glyphs)) {
    return(invisible())
  }
  if (flip) {
    glyphs[c("xn", "yn")] <- glyphs[c("yn", "xn")]
  }
  .ctx_note_glyph(.ctx_compile(), paste0("panel:", vname), glyphs)
  invisible()
}

# The scene's visible node glyphs in device px: `circles` (`cx`, `cy`, `r`)
# for those of cartesian panels, placed from their scale-mapped positions
# through the panel's scales (flipped ones included), and `boxes`
# (`x0`/`y0`/`x1`/`y1`, the drawn elements of the node layers) for the
# panels whose glyphs were not noted (polar and transformed coords, whose
# warp the compile does not map to the device). Hidden glyphs (fully
# transparent, or a marker missing its colour) are skipped only on noted
# panels: the drawn elements do not say how they are painted. NULL when
# there are none.
.repel_glyphs <- function(scene) {
  model <- vellum::vl_scene_model(scene)
  pn <- model$panels
  cc <- .ctx_compile()
  circles <- list()
  noted <- character(0)
  for (k in seq_len(nrow(pn))) {
    g <- .ctx_glyph(cc, paste0("panel:", pn$name[k]))
    if (is.null(g) || pn$name[k] %in% noted) {
      next
    }
    noted <- c(noted, pn$name[k])
    g <- g[g$visible & is.finite(g$xn) & is.finite(g$yn) & g$rim > 0, ]
    if (!nrow(g)) {
      next
    }
    sx <- (pn$px1[k] - pn$px0[k]) / (pn$xscale_hi[k] - pn$xscale_lo[k])
    sy <- (pn$py1[k] - pn$py0[k]) / (pn$yscale_hi[k] - pn$yscale_lo[k])
    circles[[length(circles) + 1L]] <- data.frame(
      cx = pn$px0[k] + (g$xn - pn$xscale_lo[k]) * sx,
      cy = pn$py1[k] - (g$yn - pn$yscale_lo[k]) * sy,
      r = g$rim * scene@dpi / 25.4
    )
  }
  circles <- do.call(rbind, circles)
  if (!is.null(circles)) {
    circles <- circles[stats::complete.cases(circles), , drop = FALSE]
  }
  el <- model$elements
  is_glyph <- !is.na(el$id) &
    grepl("(^|-)layer-[0-9]+-(nodes|node_pie)(-g[0-9]+)?$", el$id) &
    !(el$panel %in% noted) &
    is.finite(el$x0) &
    is.finite(el$y0) &
    is.finite(el$x1) &
    is.finite(el$y1)
  boxes <- el[is_glyph, c("x0", "y0", "x1", "y1"), drop = FALSE]
  if (!NROW(circles) && !nrow(boxes)) {
    return(NULL)
  }
  list(
    circles = circles %||%
      data.frame(cx = numeric(0), cy = numeric(0), r = numeric(0)),
    boxes = boxes
  )
}

# Which rows of a solve `sol` are labels of a `mark_node_text()` layer: the
# label node "repel:<panel>:<layer>:<group>" names its layer.
.repel_node_label_rows <- function(sol, spec) {
  li <- suppressWarnings(
    as.integer(sub("^.*:([0-9]+):[0-9]+$", "\\1", sol$name))
  )
  marks <- vapply(spec@layers, function(L) L@mark, character(1))
  ok <- !is.na(li) & li >= 1L & li <= length(marks)
  out <- logical(nrow(sol))
  out[ok] <- marks[li[ok]] == "node_text"
  out
}

# Does each box of `a` overlap any box of `b` by more than `tol` px each
# way?
.repel_hits_any <- function(a, b, tol = 0.5) {
  if (!nrow(a) || !nrow(b)) {
    return(logical(nrow(a)))
  }
  ox <- outer(a$x1, b$x1, pmin) - outer(a$x0, b$x0, pmax)
  oy <- outer(a$y1, b$y1, pmin) - outer(a$y0, b$y0, pmax)
  rowSums(ox > tol & oy > tol) > 0
}

# Does each box of `a` touch any glyph of `g` (`.repel_glyphs()`)? A disc is
# tested as a disc: the box's point nearest its centre lies inside it. Any
# overlap counts, however slight.
.repel_on_glyph <- function(a, g) {
  hit <- .repel_hits_any(a, g$boxes, tol = 0)
  ci <- g$circles
  if (!nrow(a) || !nrow(ci)) {
    return(hit)
  }
  na <- nrow(a)
  nc <- nrow(ci)
  col <- function(v) matrix(v, na, nc)
  row <- function(v) matrix(v, na, nc, byrow = TRUE)
  cx <- row(ci$cx)
  cy <- row(ci$cy)
  qx <- pmin(pmax(cx, col(a$x0)), col(a$x1))
  qy <- pmin(pmax(cy, col(a$y0)), col(a$y1))
  hit | rowSums((qx - cx)^2 + (qy - cy)^2 < row(ci$r)^2) > 0
}

# How far (px, along x and along y) each glyph of `g` and each box of `b`
# lies from the point (`x`, `y`): 0 along an axis the obstacle spans.
.repel_gaps <- function(g, b, x, y) {
  ci <- g$circles
  gap <- function(lo, hi, v) pmax(lo - v, v - hi, 0)
  list(
    circle = list(
      dx = gap(ci$cx - ci$r, ci$cx + ci$r, x),
      dy = gap(ci$cy - ci$r, ci$cy + ci$r, y)
    ),
    gbox = list(
      dx = gap(g$boxes$x0, g$boxes$x1, x),
      dy = gap(g$boxes$y0, g$boxes$y1, y)
    ),
    other = list(dx = gap(b$x0, b$x1, x), dy = gap(b$y0, b$y1, y))
  )
}

# Move each node label the solve `sol` leaves on a node glyph to the nearest
# spot around its anchor that is clear of every glyph and of every other
# label. Candidates lie on rings about the label's anchor (0.5 mm apart out
# to 5 mm, 1 mm apart beyond), 32 to a ring, tried nearest first, so a label
# travels no further than it must (at most `reach` mm). On the first ring
# with a clear spot, a spot that also keeps `padding` mm around the label
# beats one that only clears it, then the one nearest where the solve left
# the label wins. Each ring is tested only against the obstacles it can
# reach. A node label is drawn unclipped, so, as `vellum::vl_place()` keeps
# it, it stays on the page (or where its anchor put it). Fixed text (titles,
# axis labels, labels that do not repel) counts as a label. The search is
# deterministic. A label with no clear spot stays where the solve put it.
# Returns `sol` with the repaired offsets.
.repel_glyph_repair <- function(scene, sol, node_rows, glyphs, padding, reach) {
  dpi <- scene@dpi
  px_mm <- dpi / 25.4
  b <- .repel_solved_boxes(sol, dpi)
  ax <- (sol$x0 + sol$x1) / 2
  ay <- (sol$y0 + sol$y1) / 2
  on_glyph <- node_rows & is.finite(ax) & is.finite(ay)
  on_glyph[on_glyph] <- .repel_on_glyph(b[on_glyph, , drop = FALSE], glyphs)
  if (!any(on_glyph)) {
    return(sol)
  }
  fixed <- .repel_fixed_text(scene, unique(sol$name))
  page_w <- vellum::vl_convert(scene@width, "mm") * px_mm
  page_h <- vellum::vl_convert(scene@height, "mm") * px_mm
  hw0 <- (sol$x1 - sol$x0) / 2
  hh0 <- (sol$y1 - sol$y0) / 2
  ang <- seq(0, 2 * pi, length.out = 33)[-33]
  # 0.5 mm apart near the anchor, 1 mm apart further out
  radii <- c(seq(0, 5, by = 0.5), seq(6, max(6, reach), by = 1))
  radii <- radii[radii <= reach] * px_mm
  pad <- padding * px_mm
  sub_g <- function(keep) {
    list(
      circles = glyphs$circles[keep$circle, , drop = FALSE],
      boxes = glyphs$boxes[keep$gbox, , drop = FALSE]
    )
  }
  for (i in which(on_glyph)) {
    lo_x <- min(hw0[i], ax[i])
    hi_x <- max(page_w - hw0[i], ax[i])
    lo_y <- min(hh0[i], ay[i])
    hi_y <- max(page_h - hh0[i], ay[i])
    others <- rbind(b[-i, , drop = FALSE], fixed)
    others <- others[stats::complete.cases(others), , drop = FALSE]
    gaps <- .repel_gaps(glyphs, others, ax[i], ay[i])
    sx <- (b$x0[i] + b$x1[i]) / 2
    sy <- (b$y0[i] + b$y1[i]) / 2
    for (rad in radii) {
      cx <- ax[i] + rad * cos(ang)
      cy <- ay[i] + rad * sin(ang)
      if (rad == 0) {
        cx <- cx[1L]
        cy <- cy[1L]
      }
      ok <- cx >= lo_x & cx <= hi_x & cy >= lo_y & cy <= hi_y
      if (!any(ok)) {
        next
      }
      cx <- cx[ok]
      cy <- cy[ok]
      # the obstacles a padded box on this ring can touch
      ex <- rad + hw0[i] + pad
      ey <- rad + hh0[i] + pad
      keep <- lapply(gaps, function(d) d$dx < ex & d$dy < ey)
      g <- sub_g(keep)
      o <- others[keep$other, , drop = FALSE]
      box <- function(p) {
        data.frame(
          x0 = cx - hw0[i] - p,
          x1 = cx + hw0[i] + p,
          y0 = cy - hh0[i] - p,
          y1 = cy + hh0[i] + p
        )
      }
      clear <- function(p) {
        bx <- box(p)
        !.repel_on_glyph(bx, g) & !.repel_hits_any(bx, o, tol = 0)
      }
      ok <- clear(0)
      if (!any(ok)) {
        next
      }
      if (pad > 0) {
        padded <- ok & clear(pad)
        if (any(padded)) {
          ok <- padded
        }
      }
      cx <- cx[ok]
      cy <- cy[ok]
      j <- which.min((cx - sx)^2 + (cy - sy)^2)
      sol$dx[i] <- (cx[j] - ax[i]) / px_mm
      sol$dy[i] <- -(cy[j] - ay[i]) / px_mm
      b[i, ] <- data.frame(
        x0 = cx[j] - hw0[i],
        x1 = cx[j] + hw0[i],
        y0 = cy[j] - hh0[i],
        y1 = cy[j] + hh0[i]
      )
      break
    }
  }
  sol
}

# The device boxes (px) of the scene's text that does not repel (titles, axis
# and legend text, labels drawn in place), which a repaired label must not
# land on. `labels` names the repelled label nodes.
.repel_fixed_text <- function(scene, labels) {
  # Only the boxes are wanted: with no padding, no obstacles, no travel and
  # a single pass, the solve returns each text node's own box.
  all <- vellum::vl_place(
    scene,
    avoid = character(0),
    padding = 0,
    max_shift = 0,
    max_iter = 1
  )
  all <- all[!all$name %in% labels, , drop = FALSE]
  data.frame(x0 = all$x0, x1 = all$x1, y0 = all$y0, y1 = all$y1)
}

# Node labels still on a node glyph after the repair (`placed`, each label's
# device box where it is drawn; `node_rows`, which are node labels) are
# reported, one warning per layer, rather than left to overprint the glyph
# in silence.
.repel_warn_glyphs <- function(placed, node_rows, glyphs) {
  hit <- node_rows
  hit[hit] <- .repel_on_glyph(placed[hit, , drop = FALSE], glyphs)
  if (!any(hit)) {
    return(invisible())
  }
  li <- sub("^.*:([0-9]+):[0-9]+$", "\\1", placed$name[hit])
  for (layer in unique(li)) {
    n <- sum(li == layer)
    cli::cli_warn(
      c(
        paste(
          "{n} repelled label{?s} of layer {layer} still",
          "{cli::qty(n)}overlap{?s/} a node glyph."
        ),
        "i" = "Give the plot more room, shrink the nodes or label fewer of them."
      ),
      class = c("vellumplot_repel_on_glyph", "vellumplot_repel_unresolved")
    )
  }
  invisible()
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
