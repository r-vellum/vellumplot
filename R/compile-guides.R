#' @include classes.R elements.R theme-tree.R compile-layout.R
NULL

# Tabular-figures OpenType feature, for axis tick labels (constant digit width).
.TNUM <- c(tnum = 1L)

# Minor gridline positions, as ggplot2 places them (`scales::regular_minor_breaks()`):
# midway between sorted finite breaks, in the scale's own (transformed) space,
# and past each outer break one step of the first gap further, at its
# midpoint and at its end. The axis keeps those inside its domain
# (`.minor_in_domain()`), so on a sqrt or log axis, whose gaps shrink or grow,
# the line a full first gap past an outer break shows where it fits, as in
# ggplot2. Empty when there are fewer than two breaks.
.minor_breaks <- function(b) {
  b <- sort(b[is.finite(b)])
  if (length(b) < 2) {
    return(numeric(0))
  }
  n <- length(b)
  gap <- b[2] - b[1]
  mids <- (utils::head(b, -1) + utils::tail(b, -1)) / 2
  c(b[1] - gap, b[1] - gap / 2, mids, b[n] + gap / 2, b[n] + gap)
}

# Vertical gridlines at `xs` (native), spanning the panel height. Drawn as one
# batched segments_grob (vellum splits it per element only where gpar differs).
.vlines <- function(scene, xs, gp, sketch = NULL) {
  if (!length(xs)) {
    return(scene)
  }
  k <- length(xs)
  g <- vellum::vl_segments_grob(
    vellum::new_vl_unit(xs, "native"),
    vellum::new_vl_unit(rep(0, k), "npc"),
    vellum::new_vl_unit(xs, "native"),
    vellum::new_vl_unit(rep(1, k), "npc"),
    sketch = sketch,
    gp = gp
  )
  g@role <- "grid" # so an interactive host can hide + re-draw gridlines on zoom
  vellum::vl_draw(scene, g)
}

# Horizontal gridlines at `ys` (native), spanning the panel width.
.hlines <- function(scene, ys, gp, sketch = NULL) {
  if (!length(ys)) {
    return(scene)
  }
  k <- length(ys)
  g <- vellum::vl_segments_grob(
    vellum::new_vl_unit(rep(0, k), "npc"),
    vellum::new_vl_unit(ys, "native"),
    vellum::new_vl_unit(rep(1, k), "npc"),
    vellum::new_vl_unit(ys, "native"),
    sketch = sketch,
    gp = gp
  )
  g@role <- "grid" # so an interactive host can hide + re-draw gridlines on zoom
  vellum::vl_draw(scene, g)
}

# Panel background + gridlines, drawn while the scene is positioned inside the
# panel viewport (so `"native"` resolves against the panel's trained scales).
# `rt` is the resolved theme. Minor gridlines sit under major ones. The axis
# ticks are not panel furniture: they point out of the panel into the axis
# gutters, as ggplot2 draws them, so the axes draw them (`.draw_axis_ticks()`).
.draw_panel_bg <- function(scene, x_sc, y_sc, rt) {
  # Panel furniture is decorative in a tagged PDF: gridlines carry `role =
  # "grid"` (which the engine also treats as decorative, so the interactive-host
  # selector survives). The panel *background* is deliberately left un-roled: it
  # is the grob that carries the panel viewport's clip, and tagging it moves the
  # SVG clip off the panel group. It is a single rect, so the cost of a screen
  # reader naming it once is negligible next to thousands of gridlines/ticks.
  pb <- rt[["panel.background"]]
  if (!.is_blank(pb)) {
    scene <- vellum::vl_draw(
      scene,
      vellum::vl_rect_grob(gp = .el_gpar_rect(pb), sketch = .el_sketch(pb, 1L))
    )
  }
  # Major gridlines and ticks sit at the finite breaks; a non-finite break (e.g. a
  # degenerate single-value domain) would anchor a line/tick at a bad coordinate.
  xb <- x_sc$breaks[is.finite(x_sc$breaks)]
  yb <- y_sc$breaks[is.finite(y_sc$breaks)]
  mnx <- rt[["panel.grid.minor.x"]]
  # A discrete position scale has no minor gridlines: its breaks sit at category
  # centres, so `.minor_breaks()` would draw lines *between and outside* the
  # categories (ggplot2 draws none). A minor break past the expanded limits
  # is dropped, as ggplot2 drops it: the panel would clip its line anyway, but
  # the line would still stretch the panel element's bounds in the scene.
  if (!.is_blank(mnx) && !isTRUE(x_sc$discrete)) {
    scene <- .vlines(
      scene,
      .minor_in_domain(x_sc),
      .el_gpar_line(mnx),
      .el_sketch(mnx, 2L)
    )
  }
  mny <- rt[["panel.grid.minor.y"]]
  if (!.is_blank(mny) && !isTRUE(y_sc$discrete)) {
    scene <- .hlines(
      scene,
      .minor_in_domain(y_sc),
      .el_gpar_line(mny),
      .el_sketch(mny, 3L)
    )
  }
  gx <- rt[["panel.grid.major.x"]]
  if (!.is_blank(gx)) {
    scene <- .vlines(scene, xb, .el_gpar_line(gx), .el_sketch(gx, 4L))
  }
  gy <- rt[["panel.grid.major.y"]]
  if (!.is_blank(gy)) {
    scene <- .hlines(scene, yb, .el_gpar_line(gy), .el_sketch(gy, 5L))
  }
  scene
}

# The panel's border (`panel.border`), drawn over its marks in the panel
# viewport, as ggplot2 draws it in the panel's foreground, clipped to the
# panel so half its stroke shows, as in ggplot2; `clip` clips it in a
# viewport of its own, for a panel that does not clip. Its fill is ignored,
# as in ggplot2 4.0: a border that filled would hide the marks.
.draw_panel_border <- function(scene, rt, clip = FALSE) {
  pb <- rt[["panel.border"]]
  if (is.null(pb) || .is_blank(pb)) {
    return(scene)
  }
  pb@fill <- NA_character_
  if (clip) {
    scene <- vellum::vl_push(scene, vellum::vl_viewport(clip = TRUE))
    scene <- .draw_panel_border(scene, rt)
    return(vellum::vl_pop(scene))
  }
  vellum::vl_draw(
    scene,
    vellum::vl_rect_grob(
      gp = .el_gpar_rect(pb),
      sketch = .el_sketch(pb, 13L),
      role = "presentation"
    )
  )
}

# The room (mm) an axis side's ticks take from its gutter, as ggplot2's axis
# guide measures it: the longest tick the side draws, major (under
# `guide_axis_logticks()` the longest log tick), or minor when the side draws
# longer minor ticks. A side whose tick element is blank takes none, and a
# negative length, which points the ticks into the panel, takes none either.
# `sc` is the side's trained scale, or for a secondary axis (`sec = TRUE`)
# its companion (`sc$sec`), which carries its own guide.
.axis_tick_room <- function(rt, side, sc, sec = FALSE) {
  guide <- .axis_guide_of(sc)
  major <- if (.is_blank(rt[[paste0("axis.ticks.", side)]])) {
    0
  } else {
    .tick_length(rt, side)
  }
  # (a secondary axis places log ticks through its own values, `sc$log_map`)
  lt <- if (!sec || !is.null(sc$log_map)) guide$logticks
  if (!is.null(lt) && !isTRUE(sc$discrete)) {
    major <- major * max(lt$long, lt$mid, lt$short)
  }
  minor <- isTRUE(guide$minor.ticks) && !isTRUE(sc$discrete)
  minor <- minor && !.is_blank(rt[[paste0("axis.minor.ticks.", side)]])
  max(0, major, if (minor) .tick_length(rt, side, minor = TRUE))
}

# The ticks of one axis, drawn in its gutter viewport (`.draw_axis()`): out of
# the panel from the gutter's panel-adjacent edge, as ggplot2's axis guide
# draws them. `side` is "x.bottom", "x.top", "y.left" or "y.right"; `sc` the
# axis's trained scale (for a secondary axis its companion, `sc$sec`, whose
# breaks sit at the primary's native positions); `guide` its axis guide.
# Each side takes its own tick element and length (`axis.ticks.x.top`,
# `axis.ticks.length.x.top`, ...), and its minor ticks their own
# (`axis.minor.ticks.x.top`, ...). `guide_axis_logticks()` puts log10 ticks
# in place of the major ones; `guide_axis(minor.ticks = TRUE)` adds minor
# ones halfway between the breaks, as does a dup_axis() whose scale's guide
# draws them.
.draw_axis_ticks <- function(scene, sc, rt, side, guide, sec = FALSE) {
  if (identical(guide$kind, "none")) {
    return(scene)
  }
  el <- rt[[paste0("axis.ticks.", side)]]
  seed <- c(x.bottom = 6L, y.left = 7L, x.top = 13L, y.right = 14L)[[side]]
  continuous <- !isTRUE(sc$discrete)
  if (!.is_blank(el)) {
    len <- .tick_length(rt, side)
    log_ok <- !sec || !is.null(sc$log_map)
    if (log_ok && !is.null(guide$logticks) && continuous) {
      t <- .log_ticks(sc, guide$logticks)
      scene <- .tick_segments(scene, t$pos, t$len * len, el, side)
    } else {
      b <- sc$breaks[is.finite(sc$breaks)]
      scene <- .tick_segments(scene, b, len, el, side, seed)
    }
  }
  minor <- isTRUE(guide$minor.ticks) && continuous
  mel <- rt[[paste0("axis.minor.ticks.", side)]]
  if (minor && !.is_blank(mel)) {
    scene <- .tick_segments(
      scene,
      .minor_in_domain(sc),
      .tick_length(rt, side, minor = TRUE),
      mel,
      side
    )
  }
  scene
}

# Tick segments at native positions `pos` of an axis gutter, `len` mm long
# (one length, or one per tick), from the gutter's panel-adjacent edge out
# of the panel (a negative length points into it). A zero-length tick draws
# nothing, as ggplot2's butt-capped ticks do.
.tick_segments <- function(scene, pos, len, el, side, seed = NULL) {
  len <- rep_len(len, length(pos))
  keep <- is.finite(pos) & len != 0
  pos <- pos[keep]
  len <- len[keep]
  k <- length(pos)
  if (!k) {
    return(scene)
  }
  # the panel-adjacent edge of the gutter (npc), and which way is out
  edge <- if (side %in% c("x.bottom", "y.left")) 1 else 0
  out <- if (edge == 1) -1 else 1
  at <- vellum::new_vl_unit(pos, "native")
  e0 <- vellum::new_vl_unit(rep(edge, k), "npc")
  e1 <- e0 + vellum::new_vl_unit(out * len, "mm")
  g <- if (startsWith(side, "x")) {
    vellum::vl_segments_grob(
      at,
      e0,
      at,
      e1,
      sketch = if (!is.null(seed)) .el_sketch(el, seed),
      gp = .el_gpar_tick(el),
      role = "presentation"
    )
  } else {
    vellum::vl_segments_grob(
      e0,
      at,
      e1,
      at,
      sketch = if (!is.null(seed)) .el_sketch(el, seed),
      gp = .el_gpar_tick(el),
      role = "presentation"
    )
  }
  vellum::vl_draw(scene, g)
}

# The minor breaks of scale `sc` inside its domain: where the minor ticks go.
# A date axis's `date_minor_breaks` set them; else they sit midway between
# the breaks.
.minor_in_domain <- function(sc) {
  m <- sc$minor_breaks %||% .minor_breaks(sc$breaks)
  dom <- range(sc$domain)
  m[m >= dom[1] & m <= dom[2]]
}

# Points around a circle of radius `r` (closed; native units), for polar
# backgrounds and concentric gridlines. With the polar context `ctx` of a
# partial arc, the points run along the arc only, from its start to its end.
.circle_pts <- function(r, n = 120L, ctx = NULL) {
  t <- if (isTRUE(ctx$partial)) {
    ctx$ang_frac(seq(0, 1, length.out = n + 1L))
  } else {
    seq(0, 2 * pi, length.out = n + 1L)
  }
  list(x = r * cos(t), y = r * sin(t))
}

# Polar panel background + gridlines + axis labels, drawn inside the square
# [-1, 1] panel viewport (polar plots have no gutters). The theta aesthetic's
# breaks become radial spokes + rim labels; the radius aesthetic's breaks become
# concentric circles + labels up the top-centre. Theme elements follow the
# underlying aesthetic, so theming flows as in the cartesian case.
.draw_panel_polar <- function(scene, ctx, rt) {
  theta_aes <- ctx$theta_aes
  r_aes <- if (theta_aes == "x") "y" else "x"

  # background disk (an annulus for a donut, so the hole stays empty rather than
  # filled with panel colour and crossed by spokes); a partial arc's is the
  # sector it sweeps, as ggplot2 draws it
  pb <- rt[["panel.background"]]
  if (!.is_blank(pb)) {
    co <- .circle_pts(ctx$rmax, ctx = ctx)
    if (isTRUE(ctx$partial)) {
      ci <- .circle_pts(ctx$rmin, ctx = ctx)
      bx <- c(co$x, rev(ci$x))
      by <- c(co$y, rev(ci$y))
    } else if (ctx$rmin > 0) {
      ci <- .circle_pts(ctx$rmin)
      bx <- c(co$x, NA, rev(ci$x))
      by <- c(co$y, NA, rev(ci$y))
    } else {
      bx <- co$x
      by <- co$y
    }
    scene <- vellum::vl_draw(
      scene,
      vellum::vl_polygon_grob(
        vellum::vl_unit(bx, "native"),
        vellum::vl_unit(by, "native"),
        sketch = .el_sketch(pb, 1L),
        gp = .el_gpar_rect(pb)
      )
    )
  }

  # concentric circles at the radius breaks
  r_grid <- rt[[paste0("panel.grid.major.", r_aes)]]
  rbreaks <- ctx$r_sc$breaks
  if (!.is_blank(r_grid) && length(rbreaks)) {
    gp <- .el_gpar_line(r_grid)
    rsk <- .el_sketch(r_grid, 5L)
    for (b in rbreaks) {
      rr <- ctx$r_map(b)
      if (rr <= 0) {
        next
      }
      cp <- .circle_pts(rr, ctx = ctx)
      scene <- vellum::vl_draw(
        scene,
        vellum::vl_lines_grob(
          vellum::vl_unit(cp$x, "native"),
          vellum::vl_unit(cp$y, "native"),
          sketch = rsk,
          gp = gp
        )
      )
    }
  }

  # radial spokes at the theta breaks
  theta_grid <- rt[[paste0("panel.grid.major.", theta_aes)]]
  tbreaks <- ctx$theta_sc$breaks
  if (!.is_blank(theta_grid) && length(tbreaks)) {
    ang <- ctx$theta_map(tbreaks)
    # Spokes run from the inner radius to the rim, so a donut's hole is not
    # crossed by lines converging at the centre.
    scene <- vellum::vl_draw(
      scene,
      vellum::vl_segments_grob(
        vellum::vl_unit(ctx$rmin * cos(ang), "native"),
        vellum::vl_unit(ctx$rmin * sin(ang), "native"),
        vellum::vl_unit(ctx$rmax * cos(ang), "native"),
        vellum::vl_unit(ctx$rmax * sin(ang), "native"),
        sketch = .el_sketch(theta_grid, 4L),
        gp = .el_gpar_line(theta_grid)
      )
    )
  }

  # angular tick labels just outside the rim
  tel <- rt[[paste0("axis.text.", theta_aes)]]
  if (!.is_blank(tel) && length(tbreaks)) {
    gp <- .el_gpar_text(tel, features = .TNUM)
    ang <- ctx$theta_map(tbreaks)
    # (pulled in on a small panel, `.polar_rim()`)
    rl <- ctx$rlab %||% (ctx$rmax + 0.12)
    labs <- ctx$theta_sc$labels
    # (on a small panel neighbouring labels would overlap: those that
    # collide thin by the overlap rule)
    keep <- .polar_theta_keep(ctx, ang, rl, labs, tel)
    for (i in seq_along(ang)) {
      if (!keep[i]) {
        next
      }
      scene <- vellum::vl_draw(
        scene,
        vellum::vl_text_grob(
          labs[i],
          x = vellum::vl_unit(rl * cos(ang[i]), "native"),
          y = vellum::vl_unit(rl * sin(ang[i]), "native"),
          just = c("centre", "centre"),
          gp = gp
        )
      )
    }
  }

  # Radius ticks up the top-centre spoke, out towards their labels as a
  # Cartesian axis's ticks point out of the panel towards its labels; ggplot2
  # draws its r axis with ticks too. They take the tick element and length of
  # the radius aesthetic's side, as the labels take its text element. A
  # partial arc draws them along its start spoke instead, on the side away
  # from the arc, as ggplot2's coord_radial() does (`.polar_r_axis()`).
  ax <- .polar_r_axis(ctx)
  r_side <- if (r_aes == "y") "y.left" else "x.bottom"
  tel_r <- rt[[paste0("axis.ticks.", r_side)]]
  tick_mm <- .polar_r_tick_mm(ctx, rt)
  if (!.is_blank(tel_r) && length(rbreaks)) {
    rr <- vapply(rbreaks, ctx$r_map, 0)
    rr <- rr[is.finite(rr)]
    if (length(rr) && tick_mm != 0) {
      scene <- vellum::vl_draw(
        scene,
        vellum::vl_segments_grob(
          vellum::vl_unit(rr * ax$dx, "native"),
          vellum::vl_unit(rr * ax$dy, "native"),
          vellum::vl_unit(rr * ax$dx, "native") +
            vellum::vl_unit(tick_mm * ax$nx, "mm"),
          vellum::vl_unit(rr * ax$dy, "native") +
            vellum::vl_unit(tick_mm * ax$ny, "mm"),
          sketch = .el_sketch(tel_r, c(x.bottom = 6L, y.left = 7L)[[r_side]]),
          gp = .el_gpar_tick(tel_r),
          role = "presentation"
        )
      )
    }
  }

  # radial tick labels up the top-centre spoke, past the ticks
  rel <- rt[[paste0("axis.text.", r_aes)]]
  rl <- .polar_r_labels(ctx, rt)
  if (!is.null(rl)) {
    gp <- .el_gpar_text(rel, features = .TNUM)
    for (i in which(rl$keep)) {
      scene <- vellum::vl_draw(
        scene,
        vellum::vl_text_grob(
          rl$labels[i],
          x = vellum::vl_unit(rl$x[i], "native") +
            vellum::vl_unit(rl$off_mm * ax$nx, "mm"),
          y = vellum::vl_unit(rl$y[i], "native") +
            vellum::vl_unit(rl$off_mm * ax$ny, "mm"),
          just = ax$just,
          gp = gp
        )
      )
    }
  }
  scene
}

# The length (mm) of a polar panel's radius ticks (`ctx`, `.polar_ctx()`,
# theme `rt`): the tick length of the radius aesthetic's side, 0 when its
# ticks are blank or there are no breaks.
.polar_r_tick_mm <- function(ctx, rt) {
  r_side <- if (ctx$theta_aes == "x") "y.left" else "x.bottom"
  if (
    .is_blank(rt[[paste0("axis.ticks.", r_side)]]) || !length(ctx$r_sc$breaks)
  ) {
    return(0)
  }
  .tick_length(rt, r_side)
}

# Where a polar panel (`ctx`, `.polar_ctx()`, theme `rt`) draws its radius
# labels along its radius axis (`.polar_r_axis()`): each label's anchor
# (`x`, `y`, native) and the mm (`off_mm`) it stands off the spoke along
# the axis's normal, past the ticks (or a sliver off the spoke without
# them), the labels, which of them it keeps (`.polar_radius_keep()`) and
# their element. NULL when it draws none.
.polar_r_labels <- function(ctx, rt) {
  r_aes <- if (ctx$theta_aes == "x") "y" else "x"
  rel <- rt[[paste0("axis.text.", r_aes)]]
  rbreaks <- ctx$r_sc$breaks
  if (.is_blank(rel) || !length(rbreaks)) {
    return(NULL)
  }
  ax <- .polar_r_axis(ctx)
  labs <- ctx$r_sc$labels
  tick_mm <- .polar_r_tick_mm(ctx, rt)
  gap <- .axis_text_gap(rel, if (r_aes == "y") "y.left" else "x.bottom")
  off_nat <- if (tick_mm > 0) 0 else 0.02
  rr <- vapply(rbreaks, ctx$r_map, 0)
  list(
    x = rr * ax$dx + off_nat * ax$nx,
    y = rr * ax$dy + off_nat * ax$ny,
    off_mm = if (tick_mm > 0) tick_mm + gap else 0,
    labels = labs,
    keep = .polar_radius_keep(ctx, rbreaks, labs, rel) & is.finite(rr),
    el = rel
  )
}

# How far (panel-native, `list(x = c(lo, hi), y = c(lo, hi))`) the radius
# labels a partial arc (`ctx`, `.polar_ctx()`, on a panel of known size)
# draws along its start spoke reach, with a small gap
# (`.POLAR_LABEL_GAP_MM`) around them: the box around the arc takes them in
# (`.polar_bbox()`), so they stay inside the panel. NULL on a full turn,
# an unknown size or with no labels drawn.
.polar_r_reach <- function(ctx, rt) {
  half <- ctx$half_mm %||% NA_real_
  if (!isTRUE(ctx$partial) || !is.finite(half) || half <= 0) {
    return(NULL)
  }
  rl <- .polar_r_labels(ctx, rt)
  if (is.null(rl) || !any(rl$keep)) {
    return(NULL)
  }
  ax <- .polar_r_axis(ctx)
  k <- which(rl$keep)
  box <- vapply(
    rl$labels[k],
    function(l) .tick_label_box(l, rl$el, NA_real_)[c("w", "h")],
    c(w = 0, h = 0)
  )
  # (each label's extent from its anchor, by its justification)
  span <- function(just, size) {
    a <- c(left = 0, bottom = 0, centre = 0.5, right = 1, top = 1)[[just]]
    cbind(-a * size, (1 - a) * size)
  }
  sx <- span(ax$just[1], box["w", ])
  sy <- span(ax$just[2], box["h", ])
  g <- .POLAR_LABEL_GAP_MM
  cx <- rl$x[k] + rl$off_mm * ax$nx / half
  cy <- rl$y[k] + rl$off_mm * ax$ny / half
  list(
    x = c(min(cx + (sx[, 1] - g) / half), max(cx + (sx[, 2] + g) / half)),
    y = c(min(cy + (sy[, 1] - g) / half), max(cy + (sy[, 2] + g) / half))
  )
}

# Which angle labels (`labs` at angles `ang`, radius `rl`, element `el`) a
# polar panel (`ctx`, `.polar_ctx()`) draws: on a panel of known size, those
# whose glyphs would overlap a kept neighbour's thin, in the cartesian axes'
# priority order (`.axis_label_priority()`: the ends, then the middles); all
# of them when the size is unknown. A label's room is its glyphs' height,
# not its line box, as a y axis's.
.polar_theta_keep <- function(ctx, ang, rl, labs, el) {
  n <- length(ang)
  half <- ctx$half_mm %||% NA_real_
  keep <- rep(TRUE, n)
  if (n < 2L || !is.finite(half) || half <= 0) {
    return(keep)
  }
  em <- .el_gpar_text(el)@fontsize * 25.4 / 72
  box <- vapply(
    seq_len(n),
    function(i) .tick_label_box(labs[[i]], el, NA_real_)[c("w", "h")],
    c(w = 0, h = 0)
  )
  w <- box["w", ]
  h <- pmax(box["h", ] - em + .GLYPH_EM * em, 0)
  cx <- rl * cos(ang) * half
  cy <- rl * sin(ang) * half
  keep[] <- FALSE
  for (i in .axis_label_priority(n)) {
    if (!is.finite(cx[i]) || !is.finite(cy[i])) {
      next
    }
    k <- which(keep)
    hit <- abs(cx[i] - cx[k]) < (w[i] + w[k]) / 2 &
      abs(cy[i] - cy[k]) < (h[i] + h[k]) / 2
    if (!any(hit)) {
      keep[i] <- TRUE
    }
  }
  keep
}

# The spoke a polar panel (`ctx`, `.polar_ctx()`) draws its radius axis
# along: the unit direction of the spoke (`dx`, `dy`), the unit normal its
# ticks and labels stand off it by (`nx`, `ny`) and the labels'
# justification. On a full turn, up the top-centre spoke with the labels to
# its right; on a partial arc, along the arc's start spoke, on the side away
# from the arc, as ggplot2's coord_radial() draws it.
.polar_r_axis <- function(ctx) {
  if (!isTRUE(ctx$partial)) {
    return(list(dx = 0, dy = 1, nx = 1, ny = 0, just = c("left", "centre")))
  }
  a <- ctx$ang_frac(0)
  # the arc turns counter-clockwise from its start spoke when its angle
  # grows, so the side away from it is clockwise of the spoke
  ccw <- ctx$ang_frac(1e-3) > a
  n <- if (ccw) c(sin(a), -cos(a)) else c(-sin(a), cos(a))
  just <- if (abs(n[1]) >= abs(n[2])) {
    c(if (n[1] > 0) "left" else "right", "centre")
  } else {
    c("centre", if (n[2] > 0) "bottom" else "top")
  }
  list(dx = cos(a), dy = sin(a), nx = n[1], ny = n[2], just = just)
}

# Which radius labels (`labs` at `rbreaks`, element `el`) a polar panel
# (`ctx`, `.polar_ctx()`) draws along its spoke: on a panel of known
# size, those whose glyphs would overlap a kept neighbour thin by the
# overlap rule (`.overlap_keep()`); all of them when the size is unknown.
# A label's room along the spoke is its extent in the spoke's direction:
# up an upright spoke its glyphs' height, not its line box, as for a y axis
# (`.axis_keep()`); along a level spoke its width; between the two, the
# projection of both.
.polar_radius_keep <- function(ctx, rbreaks, labs, el) {
  n <- length(rbreaks)
  half <- ctx$half_mm %||% NA_real_
  if (n < 2L || !is.finite(half)) {
    return(rep(TRUE, n))
  }
  ax <- .polar_r_axis(ctx)
  rr <- vapply(rbreaks, ctx$r_map, 0)
  em <- .el_gpar_text(el)@fontsize * 25.4 / 72
  size <- vapply(
    seq_len(n),
    function(i) {
      box <- .tick_label_box(labs[[i]], el, NA_real_)
      h <- max(box[["h"]] - em + .GLYPH_EM * em, 0)
      abs(ax$dx) * box[["w"]] + abs(ax$dy) * h
    },
    0
  )
  ok <- is.finite(rr)
  keep <- rep(FALSE, n)
  keep[ok] <- .overlap_keep(rr[ok] * half, size[ok])
  keep
}

# y-axis labels for `y_sc`, right-aligned in the gutter cell and aligned to the
# gridlines (the gutter viewport shares the panel's y native scale).
# One axis-label track. `axis` is "x"/"y"; `sec = TRUE` is the secondary
# (opposite-gutter) variant. The four .draw_{x,y}_axis[_sec] drawers differ
# only in the small geometry table below (viewport name + scale, the axis-line
# segment endpoints and its sketch seed, and the label anchor +
# justification), so they are thin wrappers over this.
# hjust/vjust (0..1) bucketed to a justification word, matching `.band_anchor`.
.just_h <- function(h) {
  if (h < 0.25) {
    "left"
  } else if (h > 0.75) {
    "right"
  } else {
    "centre"
  }
}
.just_v <- function(v) {
  if (v < 0.25) {
    "bottom"
  } else if (v > 0.75) {
    "top"
  } else {
    "centre"
  }
}

# The justification a tick label uses. Unrotated labels keep the track's fixed
# anchor (`geom$just`). A rotated label honours the element's own `hjust`/`vjust`
# when set; otherwise it anchors the *end* of the run at the tick so the slanted
# text hangs clear of the panel (down-outward along the bottom, up-outward along
# the top).
.axis_text_just <- function(geom, el, rot) {
  if (rot == 0) {
    return(geom$just)
  }
  hj <- el@hjust
  vj <- el@vjust
  if (!is.null(hj) || !is.null(vj)) {
    return(c(
      if (!is.null(hj)) .just_h(hj) else geom$just[1],
      if (!is.null(vj)) .just_v(vj) else geom$just[2]
    ))
  }
  if (identical(geom$just[2], "top")) {
    c(if (rot > 0) "right" else "left", "top")
  } else if (identical(geom$just[2], "bottom")) {
    c(if (rot > 0) "left" else "right", "bottom")
  } else {
    geom$just
  }
}

# A wrapped tick label with each word wider than its wrap box broken across
# lines. The box is the tick's whole share of the panel, so a word
# wider than it reaches into the neighbouring tick's label, and the word wrap
# alone cannot help: it gives a long word a line of its own but never breaks
# it. Such a word is broken at a hyphen it already has, else between letters
# with a hyphen added, into pieces that each fit the box less a small gutter
# (`.HYPHEN_GUTTER_MM`, so neighbouring labels don't touch), at least
# `.HYPHEN_MIN` letters a piece and at most `.HYPHEN_MAX_LINES` pieces. A word
# that cannot be broken within those limits is left whole: a
# column too narrow for it would otherwise get a tower of fragments. Only
# words of Latin, Greek or Cyrillic letters (and hyphens) are broken -- never
# a number, a code, or a script that is not hyphenated this way (CJK, Arabic,
# Hebrew). A combining accent stays with its letter, so a decomposed accent
# reads as the composed one. A label with no overlong word is returned
# unchanged. The result is
# cached per label, width and font for the compile (in its context,
# `.ctx_hyphen_cache()`), since the layout measures each label several times.
.HYPHEN_MIN <- 5L
.HYPHEN_MAX_LINES <- 3L
.HYPHEN_GUTTER_MM <- 1

# A letter of a hyphenated script, with any combining marks.
.HYPHEN_LETTER <- "[\\p{Latin}\\p{Greek}\\p{Cyrillic}]\\p{M}*"

.hyphenate_label <- function(label, el, wrap_mm) {
  if (!is.character(label) || length(label) != 1L || is.na(label)) {
    return(label)
  }
  key <- paste(
    label,
    wrap_mm,
    el@family %||% "",
    el@face %||% "",
    el@size %||% "",
    el@cex %||% "",
    .el_weight(el) %||% "",
    sep = "\u0001"
  )
  cache <- .ctx_hyphen_cache()
  hit <- cache[[key]]
  if (!is.null(hit)) {
    return(hit)
  }
  out <- .hyphenate_label_uncached(enc2utf8(label), el, wrap_mm)
  assign(key, out, envir = cache)
  out
}

.hyphenate_label_uncached <- function(label, el, wrap_mm) {
  box <- wrap_mm - .HYPHEN_GUTTER_MM
  if (!isTRUE(box > 0)) {
    return(label)
  }
  width <- function(x) .el_strwidth(x, el, features = .TNUM)
  L <- .HYPHEN_LETTER
  words <- unique(regmatches(label, gregexpr("\\S+", label, perl = TRUE))[[1]])
  words <- words[grepl(
    paste0("^", L, "(?:", L, "|-)*", L, "$"),
    words,
    perl = TRUE
  )]
  if (!length(words)) {
    return(label)
  }
  long <- words[width(words) > wrap_mm]
  for (w in long) {
    rep <- .hyphenate_word(w, width, box)
    if (is.null(rep)) {
      next
    }
    label <- gsub(
      paste0("(?<![\\p{L}\\p{M}-])", w, "(?![\\p{L}\\p{M}-])"),
      rep,
      label,
      perl = TRUE
    )
  }
  label
}

# Break the word `w` into at most `.HYPHEN_MAX_LINES` lines no wider than
# `box` (by `width()`, in mm): greedily, the longest piece that fits, after
# one of its own hyphens if one fits, else between letters with a hyphen
# added (found by bisection, as the width grows with the piece), keeping
# `.HYPHEN_MIN` letters on each side of a break and never parting a letter
# from its combining marks. NULL when the word cannot be broken that way.
.hyphenate_word <- function(w, width, box) {
  m <- .HYPHEN_MIN
  out <- character(0)
  rest <- w
  while (width(rest) > box) {
    if (length(out) >= .HYPHEN_MAX_LINES - 1L) {
      return(NULL)
    }
    ch <- strsplit(rest, "")[[1]]
    n <- length(ch)
    base <- !grepl("^[\\p{M}-]$", ch, perl = TRUE)
    left <- cumsum(base)
    right <- sum(base) - left
    # A break after character k: not before a combining mark, with enough
    # letters on each side.
    nxt_mark <- c(grepl("^\\p{M}$", ch[-1], perl = TRUE), TRUE)
    ok <- which(!nxt_mark & left >= m & right >= m)
    ok <- ok[ok < n]
    if (!length(ok)) {
      return(NULL)
    }
    own <- ok[ch[ok] == "-"]
    k <- NA_integer_
    if (length(own)) {
      fits <- own[width(substring(rest, 1L, own)) <= box]
      if (length(fits)) {
        k <- max(fits)
      }
    }
    if (is.na(k)) {
      cand <- ok[ch[ok] != "-" & c(ch[-1], "")[ok] != "-"]
      piece_w <- function(i) width(paste0(substring(rest, 1L, cand[i]), "-"))
      if (!length(cand) || piece_w(1L) > box) {
        return(NULL)
      }
      lo <- 1L
      hi <- length(cand)
      while (lo < hi) {
        mid <- (lo + hi + 1L) %/% 2L
        if (piece_w(mid) <= box) lo <- mid else hi <- mid - 1L
      }
      k <- cand[lo]
      out <- c(out, paste0(substring(rest, 1L, k), "-"))
    } else {
      out <- c(out, substring(rest, 1L, k))
    }
    rest <- substring(rest, k + 1L)
  }
  paste(c(out, rest), collapse = "\n")
}

# The `text_grob` for one tick label. When `wrap_mm` (the mm width a single tick
# gets) is finite and the label is unrotated, the text wraps to that width and
# its lines centre under the tick; otherwise it is an ordinary single line
# anchored at `x`, `y` by `just`. Shared by the draw and the row/gutter
# height measurement (`.track_h_axis`) so the reserved track always matches.
.axis_text_grob <- function(
  label,
  el,
  just,
  x = vellum::vl_unit(0.5, "npc"),
  y = vellum::vl_unit(0.5, "npc"),
  rot = 0,
  wrap_mm = NA_real_
) {
  wrap <- length(wrap_mm) == 1L && is.finite(wrap_mm) && wrap_mm > 0 && rot == 0
  if (wrap) {
    label <- .hyphenate_label(label, el, wrap_mm)
  }
  # Tabular figures on tick labels: digits keep a constant advance width, so a
  # column of numbers does not jitter left/right from tick to tick. Harmless on
  # non-numeric labels (only digit glyphs are affected).
  vellum::new_vl_text_grob(
    label,
    x = x,
    y = y,
    just = just,
    rot = rot,
    width = if (wrap) vellum::vl_unit(wrap_mm, "mm") else NULL,
    align = if (wrap) "centre" else "left",
    gp = .el_gpar_text(el, features = .TNUM)
  )
}

# One axis's tick labels and line, in viewport "axis-y-<row>" / "axis-x-<col>"
# (secondary: "axis-y2-<row>" / "axis-x2-<col>"; `row` / `col` are layout
# tracks), scoped by the plot's `scope` (`.scope_name()`).
# `free = TRUE` -- a free facet scale, drawn per panel -- names it by both
# tracks, "axis-y-<row>-<col>" / "axis-x-<row>-<col>", since the panels of
# one layout row (column) each draw their own y (x) axis there and would
# otherwise share a name. `name_at` gives the row and column the name
# carries where they are not `row` and `col` (an aligned composition cell
# drawn on tracks of its own names its axes by the grid's tracks).
.draw_axis <- function(
  scene,
  row,
  col,
  sc,
  rt,
  axis,
  sec = FALSE,
  wrap_mm = NA_real_,
  keep = NULL,
  at = NULL,
  scope = .plot_scope(),
  free = FALSE,
  name_at = NULL
) {
  nrow_ <- name_at[1] %||% row
  ncol_ <- name_at[2] %||% col
  # The axis honours its `guide_axis()` (angle, dodging, overlap, cap) or
  # `guide_none()`, a secondary axis its own (`.attach_sec_guide()`).
  # (a secondary axis whose labels the layout solve gave back draws none)
  guide <- if (sec && isTRUE(sc$labels_gone)) {
    list(kind = "none")
  } else {
    .axis_guide_of(sc)
  }
  is_y <- identical(axis, "y")
  side <- if (is_y) {
    if (sec) "y.right" else "y.left"
  } else if (sec) {
    "x.top"
  } else {
    "x.bottom"
  }
  # (each side's own elements: a secondary axis's labels and line are
  # `axis.text.x.top`, `axis.line.y.right`, ...; the primary ones are
  # `axis.text.x`, `axis.line.y`, ..., which their sides stand for,
  # `.resolve_axis_sides()`)
  el <- rt[[paste0("axis.text.", if (sec) side else axis)]]
  aline <- rt[[paste0("axis.line.", if (sec) side else axis)]]
  # the tick room of this axis's side, which its gutter makes room for
  tick <- .axis_tick_room(rt, side, sc, sec)
  # (a secondary axis whose labels the layout solve gave back draws no
  # ticks either, as the primary axes do not when their labels go)
  ticks <- !identical(guide$kind, "none") &&
    (!.is_blank(rt[[paste0("axis.ticks.", side)]]) ||
      !.is_blank(rt[[paste0("axis.minor.ticks.", side)]]))
  # (nothing to draw: no labels, line or ticks; a secondary axis whose
  # labels the layout solve gave back draws no labels, whatever its
  # element)
  gone <- sec && isTRUE(sc$labels_gone)
  if ((gone || .is_blank(el)) && .is_blank(aline) && !ticks) {
    return(scene)
  }
  geom <- if (is_y && !sec) {
    # panel-adjacent (right) edge; labels right-justified in the left gutter
    list(
      nm = if (free) {
        sprintf("axis-y-%d-%d", nrow_, ncol_)
      } else {
        sprintf("axis-y-%d", nrow_)
      },
      seg = c(1, 0, 1, 1),
      seed = 9L,
      lx = 0.96,
      just = c("right", "centre")
    )
  } else if (is_y && sec) {
    # panel-adjacent (left) edge; labels left-justified in the right gutter
    list(
      nm = sprintf("axis-y2-%d", nrow_),
      seg = c(0, 0, 0, 1),
      seed = 11L,
      lx = 0.04,
      just = c("left", "centre")
    )
  } else if (!is_y && !sec) {
    # panel-adjacent (top) edge; labels top-justified in the bottom gutter
    list(
      nm = if (free) {
        sprintf("axis-x-%d-%d", nrow_, ncol_)
      } else {
        sprintf("axis-x-%d", ncol_)
      },
      seg = c(0, 1, 1, 1),
      seed = 8L,
      ly = 0.82,
      just = c("centre", "top")
    )
  } else {
    # panel-adjacent (bottom) edge; labels bottom-justified in the top gutter
    list(
      nm = sprintf("axis-x2-%d", ncol_),
      seg = c(0, 0, 1, 0),
      seed = 12L,
      ly = 0.18,
      just = c("centre", "bottom")
    )
  }
  vp <- if (is_y) {
    vellum::new_vl_viewport(
      row = at[1] %||% row,
      col = at[2] %||% col,
      yscale = sc$domain,
      name = .scope_name(scope, geom$nm)
    )
  } else {
    vellum::new_vl_viewport(
      row = at[1] %||% row,
      col = at[2] %||% col,
      xscale = sc$domain,
      name = .scope_name(scope, geom$nm)
    )
  }
  scene <- vellum::vl_push(scene, vp)
  if (!.is_blank(aline)) {
    s <- .axis_line_seg(
      geom$seg,
      sc,
      guide$cap,
      is_y,
      minor = isTRUE(guide$minor.ticks) && !isTRUE(sc$discrete)
    )
    scene <- vellum::vl_draw(
      scene,
      vellum::vl_segments_grob(
        s[[1]],
        s[[2]],
        s[[3]],
        s[[4]],
        sketch = .el_sketch(aline, geom$seed),
        gp = .el_gpar_line(aline)
      )
    )
  }
  if (ticks) {
    scene <- .draw_axis_ticks(scene, sc, rt, side, guide, sec)
  }
  if (!.is_blank(el) && !identical(guide$kind, "none")) {
    rot <- guide$angle %||% .el_rot(el)
    # A guide's angle sets the justification itself (the label's end meets the
    # tick), as ggplot2's guide_axis(angle =) does, rather than the element's.
    just <- if (is.null(guide$angle)) {
      .axis_text_just(geom, el, rot)
    } else {
      .axis_text_just(geom, .el_unjust(el), rot)
    }
    nd <- guide$n.dodge %||% 1L
    # Wrapped x labels: the row grows to the tallest wrapped label,
    # so an anchor at an npc fraction of it would sit further from the panel
    # the taller the row, and push the labels' last lines into the axis title.
    # They hang instead from the anchor the unwrapped labels would have,
    # measured in mm from the panel edge, so the row's slack stays below them.
    # (one budget per label, NA for a label left on one line)
    wrapped <- !is_y && .any_wrap(wrap_mm) && rot == 0
    wrap_of <- function(i) {
      if (length(wrap_mm) == length(sc$breaks)) wrap_mm[[i]] else wrap_mm[[1]]
    }
    # The labels sit past the ticks, their margin on the panel's side beyond
    # the room the ticks take, measured in mm from the panel edge.
    off_mm <- tick + .axis_text_gap(el, side)
    # Staggered rows / columns: row k sits (k - 1) label extents further from
    # the panel, measured as the layout measured the gutter.
    step_mm <- 0
    if (nd > 1L) {
      # the widest and the most-lined label, as the layout sized the track
      ext <- max(vapply(
        .axis_probe(sc$labels, el),
        function(l) {
          probe <- .axis_text_grob(l, el, just, rot = rot)
          vellum::vl_convert(
            if (is_y) {
              vellum::vl_grob_width(probe)
            } else {
              vellum::vl_grob_height(probe)
            },
            "mm"
          )
        },
        numeric(1)
      ))
      step_mm <- ext + .DODGE_GAP_MM
    }
    # Rotated x labels: each sits in the band an unrotated label would
    # start at,
    # placed by where its anchor is in its rotated box (`.rot_label_drop()`):
    # a label whose anchor is its top (the default, and `hjust = 1` at 45 or
    # 90 degrees) hangs from the ticks; one anchored at its bottom sits on
    # the row's bottom, as ggplot2 places them.
    rotated <- !is_y && rot != 0 && nd == 1L
    if (rotated) {
      probes <- .axis_probe(sc$labels, el)
      boxes <- lapply(probes, .tick_label_box, el = el, wrap_mm = NA_real_)
      tall_mm <- max(vapply(
        boxes,
        function(b) .rot_label_drop(b, rot, just)[["h"]],
        numeric(1)
      ))
    }
    # Rotated y labels, the same across the column: each sits in
    # the band an unrotated label would end at, placed by where its anchor
    # is in its rotated box (`.rot_label_reach()`), so its near side meets
    # the ticks.
    rotated_y <- is_y && rot != 0 && nd == 1L
    if (rotated_y) {
      probes <- .axis_probe(sc$labels, el)
      boxes <- lapply(probes, .tick_label_box, el = el, wrap_mm = NA_real_)
      wide_mm <- max(vapply(
        boxes,
        function(b) .rot_label_reach(b, rot, just)[["w"]],
        numeric(1)
      ))
    }
    for (i in seq_along(sc$breaks)) {
      if (!is.finite(sc$breaks[i])) {
        next # a non-finite break has no position to anchor its label
      }
      if (!is.null(keep) && !isTRUE(keep[i])) {
        next # dropped by check.overlap
      }
      k <- (i - 1L) %% nd
      off <- if (rotated_y) {
        d <- .rot_label_reach(
          .tick_label_box(sc$labels[[i]], el, NA_real_),
          rot,
          just
        )
        # (from the panel edge: the anchor's reach to its box's right side
        # for the left axis, to its left side for the right one)
        near <- if (geom$lx > 0.5) d[["right"]] else d[["left"]]
        .axis_anchor_mm(
          geom$lx,
          off_mm,
          near + near / max(d[["w"]], 1e-9) * max(wide_mm - d[["w"]], 0)
        )
      } else if (is_y) {
        .axis_anchor_mm(geom$lx, off_mm, k * step_mm)
      } else if (wrapped) {
        .axis_anchor_mm(geom$ly, off_mm)
      } else if (rotated) {
        d <- .rot_label_drop(
          .tick_label_box(sc$labels[[i]], el, NA_real_),
          rot,
          just
        )
        # (from the panel edge: the anchor's depth below its box's top for
        # the bottom axis, its height above the box's bottom for the top one)
        near <- if (geom$ly > 0.5) d[["top"]] else d[["bottom"]]
        .axis_anchor_mm(
          geom$ly,
          off_mm,
          near + near / max(d[["h"]], 1e-9) * max(tall_mm - d[["h"]], 0)
        )
      } else {
        .axis_anchor_mm(geom$ly, off_mm, k * step_mm)
      }
      x <- if (is_y) off else vellum::new_vl_unit(sc$breaks[i], "native")
      y <- if (is_y) vellum::new_vl_unit(sc$breaks[i], "native") else off
      scene <- vellum::vl_draw(
        scene,
        .axis_text_grob(
          sc$labels[i],
          el,
          just,
          x = x,
          y = y,
          rot = rot,
          wrap_mm = wrap_of(i)
        )
      )
    }
  }
  vellum::vl_pop(scene)
}

# The anchor of a tick label `off_mm` from the gutter's panel-adjacent edge
# (the high edge when the labels sit at npc fraction `a > 0.5`), `out_mm`
# further out (a staggered row or column, or a rotated label's reach).
.axis_anchor_mm <- function(a, off_mm, out_mm = 0) {
  if (a > 0.5) {
    vellum::new_vl_unit(1, "npc") - vellum::new_vl_unit(off_mm + out_mm, "mm")
  } else {
    vellum::new_vl_unit(off_mm + out_mm, "mm")
  }
}

# Where a tick label's anchor sits in its box once rotated: the box
# `b` (`.tick_label_box()`: its unrotated width `w` and height `h`, mm)
# turned by `rot` degrees about the anchor its justification `just` names.
# Returns how far the rotated box reaches above the anchor (`top`) and below
# it (`bottom`), and its height `h` (their sum).
.rot_label_drop <- function(b, rot, just) {
  hj <- .just_frac(just[1])
  vj <- .just_frac(just[2])
  th <- rot * pi / 180
  x <- c(-hj, 1 - hj, 1 - hj, -hj) * b[["w"]]
  y <- c(-vj, -vj, 1 - vj, 1 - vj) * b[["h"]]
  up <- x * sin(th) + y * cos(th)
  c(top = max(up), bottom = -min(up), h = max(up) - min(up))
}

# How far a tick label's box reaches left (`left`) and right (`right`) of
# its anchor once rotated, and its width `w` (their sum): the
# across-the-column twin of `.rot_label_drop()` for a y axis.
.rot_label_reach <- function(b, rot, just) {
  hj <- .just_frac(just[1])
  vj <- .just_frac(just[2])
  th <- rot * pi / 180
  x <- c(-hj, 1 - hj, 1 - hj, -hj) * b[["w"]]
  y <- c(-vj, -vj, 1 - vj, 1 - vj) * b[["h"]]
  across <- x * cos(th) - y * sin(th)
  c(left = -min(across), right = max(across), w = max(across) - min(across))
}

# The axis line's endpoints (npc, or native along the axis when capped at the
# outermost breaks by `guide_axis(cap =)`). With `minor` ticks drawn the cap
# reaches the outermost tick, major or minor, as ggplot2's does: a line that
# stopped at the end break would leave a minor tick hanging past it.
.axis_line_seg <- function(seg, sc, cap, is_y, minor = FALSE) {
  u <- lapply(seg, vellum::new_vl_unit, units = "npc")
  b <- sc$breaks[is.finite(sc$breaks)]
  if (minor && length(b)) {
    b <- c(b, .minor_in_domain(sc))
  }
  if (is.null(cap) || identical(cap, "none") || !length(b)) {
    return(u)
  }
  # the coordinate that runs along the axis: y (2, 4) on a y axis, else x (1, 3)
  lo_i <- if (is_y) 2L else 1L
  hi_i <- if (is_y) 4L else 3L
  dom <- sc$domain
  rev_dom <- length(dom) == 2L && is.numeric(dom) && dom[1] > dom[2]
  lo <- if (rev_dom) max(b) else min(b)
  hi <- if (rev_dom) min(b) else max(b)
  if (cap %in% c("both", "lower")) {
    u[[lo_i]] <- vellum::new_vl_unit(lo, "native")
  }
  if (cap %in% c("both", "upper")) {
    u[[hi_i]] <- vellum::new_vl_unit(hi, "native")
  }
  u
}

# A copy of a text element without its own hjust / vjust.
.el_unjust <- function(el) {
  el@hjust <- NULL
  el@vjust <- NULL
  el
}

# y-axis labels for `y_sc`, right-justified against each gridline.
.draw_y_axis <- function(
  scene,
  row,
  col,
  y_sc,
  rt,
  keep = NULL,
  scope = .plot_scope(),
  free = FALSE,
  name_at = NULL
) {
  .draw_axis(
    scene,
    row,
    col,
    y_sc,
    rt,
    "y",
    keep = keep,
    scope = scope,
    free = free,
    name_at = name_at
  )
}

# x-axis labels for `x_sc`, centred under each gridline. `wrap_mm` is the mm
# width one tick gets, so a long label wraps to its column instead of colliding
# with its neighbour; `NA` (the default, and every unknown-width path) keeps
# single-line labels.
.draw_x_axis <- function(
  scene,
  row,
  col,
  x_sc,
  rt,
  wrap_mm = NA_real_,
  keep = NULL,
  scope = .plot_scope(),
  free = FALSE,
  at = NULL,
  name_at = NULL
) {
  .draw_axis(
    scene,
    row,
    col,
    x_sc,
    rt,
    "x",
    wrap_mm = wrap_mm,
    keep = keep,
    at = at,
    scope = scope,
    free = free,
    name_at = name_at
  )
}

# A facet strip: an optional filled background plus a centred label. `dir`
# is the strip's direction, "x" for a wrap or column strip and "y" for a
# right-side (row) strip, whose elements (`strip.text.x`,
# `strip.background.y`, ...) it draws with, turned by `.strip_rot()`.
# `label_out` draws the background alone (a label the layout solve left
# out).
.draw_strip <- function(
  scene,
  row,
  col,
  label,
  rt,
  dir = "x",
  rowspan = 1,
  colspan = 1,
  name = sprintf("strip-%d-%d", row, col),
  wrap_mm = NA_real_,
  label_out = FALSE
) {
  # Scoped by composition cell and inset like the panels.
  name <- .scope_name(.plot_scope(), name)
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      row = row,
      col = col,
      rowspan = rowspan,
      colspan = colspan,
      name = name
    )
  )
  sb <- rt[[paste0("strip.background.", dir)]]
  if (!.is_blank(sb)) {
    scene <- vellum::vl_draw(
      scene,
      vellum::vl_rect_grob(gp = .el_gpar_rect(sb), sketch = .el_sketch(sb, 10L))
    )
  }
  st <- rt[[paste0("strip.text.", dir)]]
  rot <- .strip_rot(st, dir)
  if (!.is_blank(st) && !label_out) {
    # The text is clipped to the strip, as ggplot2 clips its strips
    # by default (`strip.clip = "inherit"`): a label longer than its panel is
    # cut at the strip's edge instead of running into the next panel or off
    # the page. A plain label wider than its strip wraps to `wrap_mm` instead
    # onto lines the strip track reserves; `label_wrap_gen()` wraps
    # by character count. The background stays unclipped, so a hand-drawn
    # strip keeps its whole outline. `theme(strip.clip = "off")` lets the text
    # overflow.
    clip <- !identical(rt[["strip.clip"]], "off")
    if (clip) {
      scene <- vellum::vl_push(scene, vellum::vl_viewport(clip = TRUE))
    }
    # (unequal margins move the text off the strip's centre)
    shift <- .margin_shift(st)
    moved <- any(shift != 0)
    if (moved) {
      scene <- vellum::vl_push(
        scene,
        vellum::vl_viewport(
          x = vellum::vl_unit(0.5, "npc") + vellum::vl_unit(shift[1], "mm"),
          y = vellum::vl_unit(0.5, "npc") + vellum::vl_unit(shift[2], "mm")
        )
      )
    }
    scene <- vellum::vl_draw(
      scene,
      .strip_text_grob(label, rot, .el_gpar_text(st), st, wrap_mm)
    )
    if (moved) {
      scene <- vellum::vl_pop(scene)
    }
    if (clip) {
      scene <- vellum::vl_pop(scene)
    }
  }
  vellum::vl_pop(scene)
}

# Strip text. A multi-line label (from a labeller) centres each line: lines
# align within a text box, so the box is the label's own measured width (no
# re-wrapping).
#
# A plain label wider than `wrap_mm` (the strip's width less its padding, NA
# for no wrapping; only for unrotated strips) wraps to that width instead,
# its overlong words hyphenated as tick labels are (`.hyphenate_label()`, in
# the strip element `el`'s font), and its lines centred. A label that fits
# draws on one line.
.strip_text_grob <- function(label, rot, gp, el = NULL, wrap_mm = NA_real_) {
  if (.strip_wraps(label, rot, gp, wrap_mm)) {
    label <- .hyphenate_label(label, el, wrap_mm)
    return(vellum::vl_text_grob(
      label,
      width = vellum::vl_unit(wrap_mm, "mm"),
      align = "centre",
      gp = gp
    ))
  }
  if (.is_rich(label) || !grepl("\n", label, fixed = TRUE)) {
    return(vellum::vl_text_grob(label, rot = rot, gp = gp))
  }
  w <- vellum::vl_grob_width(vellum::vl_text_grob(label, gp = gp))
  vellum::vl_text_grob(label, rot = rot, width = w, align = "centre", gp = gp)
}

# Does the strip label wrap to `wrap_mm`: a plain, unrotated label wider than
# that (in the strip font `gp`)?
.strip_wraps <- function(label, rot, gp, wrap_mm) {
  length(wrap_mm) == 1L &&
    is.finite(wrap_mm) &&
    wrap_mm > 0 &&
    rot == 0 &&
    is.character(label) &&
    length(label) == 1L &&
    !is.na(label) &&
    vellum::vl_convert(
      vellum::vl_grob_width(vellum::vl_text_grob(label, gp = gp)),
      "mm"
    ) >
      wrap_mm
}

# One axis-title band. `axis` is "x"/"y"; `sec = TRUE` is the secondary variant
# (right/top). An axis with no title (`name` NULL: no layer maps it and no
# `labs()` or scale names it) draws none. The four former
# .draw_{x,y}_title[_sec] drawers differed only in rotation, the viewport name
# and the row/col span axis.
.draw_axis_title <- function(
  scene,
  row,
  col,
  name,
  rt,
  axis,
  sec = FALSE,
  span = 1,
  scope = .plot_scope(),
  wrap_mm = NA_real_,
  nudge = c(0, 0)
) {
  is_y <- identical(axis, "y")
  # (a secondary title is `axis.title.x.top` or `axis.title.y.right`, its
  # margins mirrored to face the panels, `.resolve_axis_sides()`)
  el <- rt[[paste0(
    "axis.title.",
    if (!sec) {
      axis
    } else if (is_y) {
      "y.right"
    } else {
      "x.top"
    }
  )]]
  if (.is_blank(el) || is.null(name)) {
    return(scene)
  }
  vp_name <- .scope_name(
    scope,
    paste0("axis-title-", axis, if (sec) "2" else "")
  )
  rot <- if (!is_y) {
    0
  } else if (sec) {
    -90
  } else {
    90
  }
  vp <- if (is_y) {
    vellum::new_vl_viewport(
      row = row,
      col = col,
      rowspan = span,
      name = vp_name
    )
  } else {
    vellum::new_vl_viewport(
      row = row,
      col = col,
      colspan = span,
      name = vp_name
    )
  }
  scene <- vellum::vl_push(scene, vp)
  # (`wrap_mm`: a y title wrapped to the panels' height; its margins move
  # it off the centre of its track)
  scene <- vellum::vl_draw(
    scene,
    .axis_title_grob(name, el, rot, wrap_mm, shift = .margin_shift(el) + nudge)
  )
  vellum::vl_pop(scene)
}

.draw_y_title <- function(
  scene,
  row,
  col,
  name,
  rt,
  rowspan = 1,
  scope = .plot_scope(),
  wrap_mm = NA_real_,
  nudge = c(0, 0)
) {
  .draw_axis_title(
    scene,
    row,
    col,
    name,
    rt,
    "y",
    span = rowspan,
    scope = scope,
    wrap_mm = wrap_mm,
    nudge = nudge
  )
}

.draw_x_title <- function(
  scene,
  row,
  col,
  name,
  rt,
  colspan = 1,
  scope = .plot_scope(),
  wrap_mm = NA_real_,
  nudge = c(0, 0)
) {
  .draw_axis_title(
    scene,
    row,
    col,
    name,
    rt,
    "x",
    span = colspan,
    scope = scope,
    wrap_mm = wrap_mm,
    nudge = nudge
  )
}

# Secondary y-axis: mirror of `.draw_y_axis` on the RIGHT gutter. The axis line
# sits on the panel-adjacent (left) edge and labels are left-justified.
# `scope` scopes its viewport name as the primary axis's (an aligned
# composition cell's).
.draw_y_axis_sec <- function(
  scene,
  row,
  col,
  y_sc,
  rt,
  scope = .plot_scope(),
  keep = NULL,
  at = NULL,
  name_at = NULL
) {
  .draw_axis(
    scene,
    row,
    col,
    y_sc,
    rt,
    "y",
    sec = TRUE,
    keep = keep,
    at = at,
    scope = scope,
    name_at = name_at
  )
}

# Secondary x-axis: mirror of `.draw_x_axis` on the TOP gutter. The axis line
# sits on the panel-adjacent (bottom) edge and labels are bottom-justified.
# Long labels wrap to `wrap_mm` as the primary axis's do.
.draw_x_axis_sec <- function(
  scene,
  row,
  col,
  x_sc,
  rt,
  wrap_mm = NA_real_,
  scope = .plot_scope(),
  keep = NULL,
  name_at = NULL
) {
  .draw_axis(
    scene,
    row,
    col,
    x_sc,
    rt,
    "x",
    sec = TRUE,
    wrap_mm = wrap_mm,
    keep = keep,
    scope = scope,
    name_at = name_at
  )
}

.draw_y_title_sec <- function(
  scene,
  row,
  col,
  name,
  rt,
  rowspan = 1,
  scope = .plot_scope(),
  wrap_mm = NA_real_,
  nudge = c(0, 0)
) {
  .draw_axis_title(
    scene,
    row,
    col,
    name,
    rt,
    "y",
    sec = TRUE,
    span = rowspan,
    scope = scope,
    wrap_mm = wrap_mm,
    nudge = nudge
  )
}

.draw_x_title_sec <- function(
  scene,
  row,
  col,
  name,
  rt,
  colspan = 1,
  scope = .plot_scope(),
  nudge = c(0, 0)
) {
  .draw_axis_title(
    scene,
    row,
    col,
    name,
    rt,
    "x",
    sec = TRUE,
    span = colspan,
    scope = scope,
    nudge = nudge
  )
}

# --- plot title / subtitle / caption / tag bands ----------------------------
# Each spans its columns (`col` on for `ncol`): the plot's, or the panels'. `default_hjust`
# reproduces the ggplot2 default placement (title/subtitle/tag flush left,
# caption flush right); a theme `hjust` overrides it.

# The anchor (x position + horizontal justification) a band uses for a given
# hjust. Kept as a single source so the height measurement (layout) and the draw
# stay in lockstep. `hjust` buckets to left / centre / right, and a left or
# right band sits flush with its edge, as ggplot2 draws it.
.band_anchor <- function(hj) {
  if (hj < 0.25) {
    list(x = 0, just = "left")
  } else if (hj > 0.75) {
    list(x = 1, just = "right")
  } else {
    list(x = 0.5, just = "centre")
  }
}

# The `text_grob` for a title/subtitle/caption/tag band. When `band_w` (the mm
# width the band spans) is finite and the band is unrotated, the text wraps to
# that width and its lines are aligned by the element's hjust (`align=`); a label
# that fits on one line lands where a point-anchored label would (the box is
# anchored the same way, so a single line lands on the same edge).
# With `band_w` unset (the composition path, which does not know its page width
# here) it is an ordinary single-line label. Shared by the layout height
# measurement and the draw so the reserved height always matches the drawn text.
.band_text_grob <- function(
  text,
  el,
  band_w = NA_real_,
  default_hjust = 0,
  key = NULL
) {
  hj <- el@hjust %||% default_hjust
  a <- .band_anchor(hj)
  rot <- .el_rot(el)
  # The element's margins keep the text off the band's edges: its left and
  # right ones narrow the width it wraps to and move its anchor in, its top
  # and bottom ones move it up or down in its track (which they add to).
  m <- .el_margin(el)
  if (is.finite(band_w) && m[2] + m[4] != 0) {
    band_w <- max(band_w - m[2] - m[4], 0)
  }
  dx <- switch(a$just, left = m[4], right = -m[2], (m[4] - m[2]) / 2)
  dy <- (m[3] - m[1]) / 2
  at_x <- function(off = 0) {
    x <- vellum::vl_unit(a$x, "npc")
    if (off + dx != 0) {
      x <- x + vellum::vl_unit(off + dx, "mm")
    }
    x
  }
  # (moved only when a margin moves it, so the grob is otherwise as before)
  band_grob <- function(...) {
    if (dy != 0) {
      vellum::vl_text_grob(
        ...,
        y = vellum::vl_unit(0.5, "npc") + vellum::vl_unit(dy, "mm")
      )
    } else {
      vellum::vl_text_grob(...)
    }
  }
  # Wrap only for an unrotated band: a rotated box's width is along the rotated
  # axis, which is not the page-width wrapping the caller measured.
  wrap <- is.finite(band_w) && band_w > 0 && isTRUE(rot == 0)
  if (!isTRUE(rot == 0)) {
    # A rotated band turns about its centre, which sits half the rotated
    # width in from the band's edge: rotating about a left / right
    # anchor would swing half the text out of the track that measures it.
    g <- vellum::vl_text_grob(text, rot = rot, gp = .el_gpar_text(el))
    half <- vellum::vl_convert(vellum::vl_grob_width(g), "mm") / 2
    off <- switch(a$just, left = half, right = -half, 0)
    return(band_grob(
      text,
      x = vellum::vl_unit(a$x, "npc") + vellum::vl_unit(off + dx, "mm"),
      just = c("centre", "centre"),
      rot = rot,
      gp = .el_gpar_text(el),
      key = key
    ))
  }
  # (rich titles, CJK and words longer than the band break too)
  if (wrap) {
    text <- .prewrap_label(text, el, band_w)
  }
  band_grob(
    text,
    x = at_x(),
    just = c(a$just, "centre"),
    rot = rot,
    width = if (wrap) vellum::vl_unit(band_w, "mm") else NULL,
    align = if (wrap) a$just else "left",
    gp = .el_gpar_text(el),
    key = key
  )
}

.draw_band <- function(
  scene,
  row,
  ncol,
  text,
  el,
  default_hjust,
  band_w = NA_real_,
  slot = NULL,
  col = 1
) {
  if (.is_blank(el)) {
    return(scene)
  }
  # In an animation keyframe whose labels carry frame variables, key
  # the band's text ("vp:title") and record how it was drawn, so the render can
  # shape every frame's string the same way and swap it in per frame.
  key <- NULL
  actx <- .ctx_anim()
  if (!is.null(slot) && slot %in% names(actx$bands)) {
    key <- paste0("vp:", slot)
    .ctx_anim_band(
      actx,
      slot,
      list(el = el, band_w = band_w, default_hjust = default_hjust)
    )
  }
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(row = row, col = col, colspan = ncol)
  )
  scene <- vellum::vl_draw(
    scene,
    .band_text_grob(text, el, band_w, default_hjust, key = key)
  )
  vellum::vl_pop(scene)
}

# Draw band `kind` (`.BANDS`: "tag", "title", "subtitle" or "caption") with
# text `text` in row `row` across `ncol` columns from `col`, in its theme
# element of `rt` and its default hjust. A band that wraps wraps to
# `band_w` mm and keys its text in an animation (`.draw_band()`); the tag
# keeps one line, its track sized to a single line.
.draw_band_kind <- function(
  scene,
  kind,
  row,
  ncol,
  text,
  rt,
  band_w = NA_real_,
  col = 1
) {
  b <- .BANDS[[kind]]
  if (!b$wraps) {
    return(.draw_band(
      scene,
      row,
      ncol,
      text,
      .band_el(rt, kind),
      b$hjust,
      col = col
    ))
  }
  .draw_band(
    scene,
    row,
    ncol,
    text,
    .band_el(rt, kind),
    b$hjust,
    band_w,
    kind,
    col = col
  )
}

# --- legend -----------------------------------------------------------------

# The list of guides a plot needs, in draw order -- the order of the legend rows
# of `.AES_REGISTRY` (colour, size, shape, pattern, edge width, line width,
# alpha, linetype, then the edge colour / alpha / linetype). Each guide is
# `list(kind, sc, key)` where `sc` is the trained scale (or, for a merged guide,
# a synthesized pseudo-scale), `kind` is the registry row's `guide`, resolved
# per scale kind for the colour guides, and `key` the registry row.
#
# Legends then merge as in ggplot2 (`.merge_legend_guides()`): two legends of
# registry rows marked `legend_merge` that share a title and identical keys
# draw as one legend whose keys carry every encoding. Give one scale a
# different `name=` to keep them apart.
.legend_guides <- function(scales) {
  out <- list()
  keys <- .aes_legend_keys()
  # A scale can opt out of its legend (an identity scale, or `guide = "none"`):
  # the mapping still applies to the marks, but no guide is drawn. Drop it here
  # so neither the standalone nor the merge path picks it up. This is a local
  # copy, so the emitters' own scales are unaffected.
  for (k in keys) {
    if (!is.null(scales[[k]]) && isTRUE(scales[[k]]$no_guide)) {
      scales[k] <- list(NULL)
    }
  }
  add <- function(kind, sc, key) {
    # A colour bar, smooth or stepped, has no NA key: as in ggplot2, the
    # missing values are drawn in `na.value` but not keyed.
    if (kind %in% c("color_continuous", "color_steps") && isTRUE(sc$na)) {
      sc <- .scale_set(sc, na = FALSE)
    }
    out <<- c(out, list(list(kind = kind, sc = sc, key = key)))
  }
  for (k in keys) {
    sc <- scales[[k]]
    if (is.null(sc)) {
      next
    }
    guide <- .AES_REGISTRY[[k]]$guide
    if (k %in% c("color", "fill")) {
      gk <- sc$type
      # A binned (classed) colour scale draws as discrete swatches with interval
      # labels, so it reuses the discrete guide -- unless guide_coloursteps()
      # asked for a segmented bar, which routes to its own stepped-bar drawer.
      discrete <- gk %in% c("discrete", "binned")
      if (!is.null(sc$bivariate)) {
        # A bivariate scale draws its 2-D grid and never merges with a partner.
        add("color_bivariate", sc, k)
      } else if (!is.null(sc$keyed)) {
        # guide_legend() on a binned or continuous scale: keys at its breaks
        add("color_discrete", .keyed_as_discrete(sc), k)
      } else if (identical(gk, "binned") && isTRUE(sc$stepped)) {
        add("color_steps", sc, k)
      } else if (identical(gk, "continuous") && isTRUE(sc$stepped)) {
        # guide_coloursteps() on a continuous scale: steps cut at its breaks
        add("color_steps", .continuous_as_steps(sc), k)
      } else {
        add(paste0("color_", if (discrete) "discrete" else gk), sc, k)
      }
    } else if (k == "size" && isTRUE(sc$nested)) {
      # guide_legend(nested = TRUE) draws the size keys as concentric circles.
      add("size_nested", sc, k)
    } else if (identical(guide, "color")) {
      # Edge colour reuses the node colour renderers (the scale objects are
      # structurally identical) but never merges with shape/size -- it belongs to
      # the edge layer, whose key glyph is a line. When it is the same encoding
      # as the node colour scale (one variable colouring both), its guide would
      # duplicate the node swatch, so it folds into the node guide instead.
      if (.can_merge_edge_color(scales$color, sc)) {
        next
      }
      gk <- sc$type
      add(
        paste0(
          "color_",
          if (gk %in% c("discrete", "binned")) "discrete" else gk
        ),
        sc,
        k
      )
    } else {
      add(guide, sc, k)
    }
  }
  .merge_legend_guides(out)
}

# A node colour scale and an edge colour scale describe the same encoding when
# one variable colours both nodes/text and edges (e.g. `vdendrogram(k=)`). Both
# come from the same `.train_colour`, so their palette-defining fields are
# directly comparable; the registry names them (title, kind, and the fields that
# fix the palette and its breaks). When they match, the node colour guide
# already carries the whole encoding, so the edge guide is dropped rather than
# drawn as a redundant twin.
.can_merge_edge_color <- function(color, edge_color) {
  .aes_can_merge(edge_color, color, "edge_color", "color")
}

# The guide kinds that can join a merged legend: keyed legends drawn one key
# per row (a bubble stack or bivariate grid never merges). A continuous
# colour bar only finds a partner among the continuous keyed legends, since
# its keys are numeric breaks; a stepped bar only another stepped bar
# (`.same_colourbar()`).
.MERGEABLE_GUIDE_KINDS <- c(
  "color_discrete",
  "color_continuous",
  "color_steps",
  "shape",
  "linetype",
  "size",
  "alpha",
  "linewidth"
)

# What two legends must share to merge (ggplot2's rule): the title, the key
# values (discrete levels or numeric breaks) and the labels shown, NA row
# included. NULL for a guide that cannot merge.
.legend_merge_sig <- function(g) {
  if (
    !isTRUE(.AES_REGISTRY[[g$key]]$legend_merge) ||
      !g$kind %in% .MERGEABLE_GUIDE_KINDS ||
      isTRUE(g$sc$bins)
  ) {
    return(NULL)
  }
  sc <- g$sc
  labels <- .guide_labels(g)
  list(
    name = sc$name,
    # (keys at the breaks of a binned or continuous colour scale,
    # `.keyed_as_discrete()`, compare by those breaks)
    values = sc$key_breaks %||% sc$levels %||% sc$legend_breaks,
    labels = labels,
    # legends placed at different positions (`guide_legend(position =)`)
    # stay apart
    position = sc$guide_position
  )
}

# Merge legends that share a title and identical keys into one guide, placed
# where the first of them would have been drawn. Legends that differ only in
# title stay apart, and so do legends that share a title but not their keys
# (two variables given the same `labs()` title).
.merge_legend_guides <- function(guides) {
  sigs <- lapply(guides, .legend_merge_sig)
  used <- logical(length(guides))
  out <- list()
  for (i in seq_along(guides)) {
    if (used[i]) {
      next
    }
    members <- i
    if (!is.null(sigs[[i]])) {
      for (j in seq_along(guides)[-seq_len(i)]) {
        if (
          !used[j] &&
            identical(sigs[[i]], sigs[[j]]) &&
            .same_colourbar(guides[[i]], guides[[j]])
        ) {
          members <- c(members, j)
        }
      }
    }
    used[members] <- TRUE
    kinds <- vapply(guides[members], function(g) g$kind, character(1))
    out <- c(
      out,
      # A colour bar and a fill bar of one variable, title and palette are
      # one colour bar, as in ggplot2 (and two stepped bars one stepped bar).
      if (
        length(members) == 1L ||
          all(kinds == "color_continuous") ||
          all(kinds == "color_steps")
      ) {
        guides[i]
      } else {
        list(list(
          kind = "merged",
          sc = .merged_legend(guides[members], sigs[[i]]),
          key = guides[[i]]$key,
          position = sigs[[i]]$position
        ))
      }
    )
  }
  out
}

# Two continuous colour legends (a colour and a fill bar) fold into one only when
# they also share their palette, and two stepped bars when they share their
# steps' colours and boundaries; a stepped bar never folds into another kind
# of legend. Any other pair is decided by the signature.
.same_colourbar <- function(a, b) {
  if (identical(a$kind, "color_steps") || identical(b$kind, "color_steps")) {
    return(
      identical(a$kind, b$kind) &&
        identical(a$sc$colors, b$sc$colors) &&
        identical(a$sc$breaks, b$sc$breaks)
    )
  }
  if (!identical(a$kind, "color_continuous") || a$kind != b$kind) {
    return(TRUE)
  }
  identical(a$sc$pal256, b$sc$pal256) && identical(a$sc$range, b$sc$range)
}

# A legend's per-level key `values` followed by its NA key's value, when the
# scale draws an NA key and gives it a value (`na_key_value`).
.with_na_key <- function(sc, values) {
  if (isTRUE(sc$na) && !is.null(sc$na_key_value)) {
    c(values, sc$na_key_value)
  } else {
    values
  }
}

# Pseudo-scale for a merged legend: one row per shared key, carrying each
# member's per-key style -- `fills` and `cols` (the fill and the stroke colour),
# `shapes`, `sizes_mm`, `linetypes`, `alphas`, `linewidths` -- aligned to
# `labels` (NA rows padded with neutral values). A member that does not set a
# style leaves it NULL. The fill scale fills and the colour scale strokes; a
# lone colour member does both, unless its filled mark's constant other half
# (`key_style`) supplies the outline or the fill. `outlined` / `filled`
# say the stroke / fill is its own colour. `glyph` picks the key drawing: a
# point, a line, both, a swatch under a line, or the colour scales' own swatch
# when nothing asks for a point or a line.
.merged_legend <- function(members, sig) {
  labels <- sig$labels
  k <- length(labels)
  pad <- function(v, fill) c(v, rep(fill, k - length(v)))
  style <- list()
  colour_glyph <- NULL
  fill_glyph <- NULL
  ks <- list()
  ka <- NULL
  kp <- NULL
  ki <- NULL
  kf <- NULL
  series_aes <- NULL
  levels <- NULL
  override <- list()
  for (g in members) {
    sc <- g$sc
    is_fill <- identical(g$key, "fill")
    paint <- switch(
      g$kind,
      color_discrete = pad(
        c(sc$colors, if (isTRUE(sc$na)) sc$na_value),
        .geom_paint("grey50", "neutral")
      ),
      color_continuous = pad(
        c(sc$map(sig$values), if (isTRUE(sc$na)) sc$na_value),
        .geom_paint("grey50", "neutral")
      )
    )
    if (!is.null(paint)) {
      glyph <- if (identical(g$kind, "color_continuous")) {
        "point"
      } else {
        sc$key_glyph
      }
      if (is_fill) {
        style$fills <- paint
        fill_glyph <- glyph
        ks$col <- ks$col %||% sc$key_style$col
      } else {
        style$cols <- paint
        colour_glyph <- glyph
        ks$fill <- ks$fill %||% sc$key_style$fill
      }
      if (identical(g$kind, "color_discrete")) {
        series_aes <- series_aes %||% (sc$series_aes %||% "color")
      }
    }
    switch(
      g$kind,
      shape = {
        # the NA row's shape is the scale's na.value; with none, the NA
        # points are not drawn and the row's key is blank
        na_shape <- if (isTRUE(sc$na)) sc$na_key_value
        style$shapes <- pad(c(sc$shapes, na_shape), "circle")
        if (isTRUE(sc$na) && is.na(na_shape %||% NA)) {
          style$shape_blank <- pad(rep(FALSE, length(sc$shapes)), TRUE)
        }
        series_aes <- series_aes %||% "shape"
      },
      linetype = {
        style$linetypes <- pad(.with_na_key(sc, sc$linetypes), "solid")
      },
      size = {
        style$sizes_mm <- pad(.with_na_key(sc, sc$legend_sizes), NA)
      },
      alpha = {
        style$alphas <- pad(.with_na_key(sc, sc$legend_alphas), NA)
      },
      linewidth = {
        style$linewidths <- pad(sc$legend_widths, NA)
      }
    )
    ka <- ka %||% sc$key_alpha
    kp <- kp %||% sc$key_point
    ki <- ki %||% sc$key_ink
    if (g$kind %in% c("linetype", "linewidth")) {
      kf <- kf %||% sc$key_fill
    }
    if (is.character(sc$levels)) {
      levels <- levels %||% sc$levels
    }
    # guide_legend(override.aes=) of every member applies; the first to name
    # an aesthetic wins (the colour legend comes first).
    ov <- sc$override_aes %||% list()
    override <- c(override, ov[setdiff(names(ov), names(override))])
  }
  # With no discrete colour or shape member, the first discrete member names
  # the series (its marks carry "<aes>:<level>", `.legend_membership()`).
  if (is.null(series_aes)) {
    for (g in members) {
      if (identical(g$sc$type, "discrete") && is.character(g$sc$levels)) {
        series_aes <- g$key
        levels <- levels %||% g$sc$levels
        break
      }
    }
  }
  glyphs <- c(colour_glyph, fill_glyph)
  # a colour key that draws a line over filled layers' swatches
  overlay <- Filter(.is_overlay_glyph, glyphs)
  has_line <- !is.null(style$linetypes) ||
    !is.null(style$linewidths) ||
    "line" %in% glyphs ||
    length(overlay) > 0L
  has_point <- !is.null(style$shapes) ||
    !is.null(style$sizes_mm) ||
    any(glyphs %in% c("point", "circle")) ||
    (!length(glyphs) && !has_line)
  # the swatch the colour scales draw on their own: the fill's, when it has one
  swatch <- fill_glyph %||% colour_glyph
  # The line-type or line-width legend of filled marks keys what they draw,
  # an outlined rectangle (`.key_fill_for_aes()`), and so does the legend it
  # merges into when no member asks for a point or a line: the fill and
  # colour members paint the rectangle, as they paint the marks.
  filled_key <- !is.null(kf) &&
    !has_point &&
    !any(c("line", "point", "circle") %in% glyphs)
  glyph <- if (filled_key) {
    "filled"
  } else if (has_line && has_point) {
    "line+point"
  } else if (length(overlay)) {
    # (the line takes the line-type and line-width members' styles, and an
    # outlined swatch the line type too)
    overlay[[1]]
  } else if (has_line && identical(fill_glyph, "square")) {
    "square+line"
  } else if (has_line) {
    "line"
  } else if (has_point) {
    "point"
  } else {
    swatch
  }
  outlined <- !is.null(style$cols) &&
    !is.null(style$fills) ||
    is.null(style$cols) && !is.null(ks$col)
  filled <- !is.null(style$fills) || !is.null(ks$fill)
  # with no colour member, a point key takes the layer's constant colour, else
  # the points' default (black, as drawn and as ggplot2 keys it), and a line
  # key its layer's ink
  fills <- style$fills %||%
    (if (!is.null(ks$fill)) rep_len(ks$fill, k)) %||%
    style$cols %||%
    rep_len(
      if (has_point) {
        kp$col %||% .geom_paint("black")
      } else {
        .key_ink(ki, "grey35", "fill")
      },
      k
    )
  cols <- style$cols %||%
    (if (!is.null(ks$col)) rep_len(ks$col, k)) %||%
    fills
  list(
    name = sig$name,
    # The shared discrete key: `.legend_series_key()` tags the merged swatches
    # for interactive highlight (marks carry `color:<level>`/`shape:<level>`).
    levels = if (!is.null(series_aes)) levels,
    series_aes = series_aes,
    labels = labels,
    fills = fills,
    cols = cols,
    outlined = outlined,
    filled = filled && !is.null(style$cols),
    shapes = style$shapes,
    shape_blank = style$shape_blank,
    sizes_mm = style$sizes_mm,
    linetypes = style$linetypes,
    alphas = style$alphas,
    linewidths = style$linewidths,
    glyph = glyph,
    key_alpha = ka,
    # open / bordered point shapes: the layer's shape and paints, the
    # fill scale's colours and whether a colour scale strokes the keys
    key_point = kp,
    by_fill = style$fills,
    by_col = !is.null(style$cols),
    # the filled key of a merged line-type or line-width legend of filled
    # marks (glyph "filled")
    key_fill = if (filled_key) kf,
    override_aes = if (length(override)) override
  )
}

# --- legend geometry --------------------------------------------------------
# Legends are laid out in absolute millimetres, never in fractions of the
# (variable-height) legend cell. Each guide is measured to its content height
# (a title line + one row per key, the row pitch driven by the key's drawn
# size), guides are stacked with a fixed inter-guide gap, and the whole block is
# centred in the legend track. Everything is placed through nested
# `vl_grid_layout()` cells so a key and its label land in their own mm-sized boxes
# and no npc/mm unit arithmetic (which vellum disallows) is ever needed.

# Millimetre text metrics at a given point size (device-space, resize-stable),
# in the font of the resolved text element `el` (family, face, weight, cex; NULL
# = the default family, plain) -- the legend's `legend.text` / `legend.title`
# so a wide or heavy theme font reserves the room it draws at.
.mm_th <- function(fs, el = NULL) .el_strheight("Ag", el, fs)
.mm_tw <- function(s, fs, el = NULL) {
  # Rich (vl_md() / vl_tex()) labels, alone or in a list, measure as they draw.
  if (.is_rich(s)) {
    return(.el_strwidth(s, el, fs))
  }
  if (is.list(s)) {
    if (!length(s)) {
      return(0)
    }
    return(max(.el_strwidth(.as_rich_list(s), el, fs)))
  }
  s <- as.character(s)
  s <- s[!is.na(s)]
  if (!length(s)) {
    return(0)
  }
  s[!nzchar(s)] <- " "
  max(.el_strwidth(s, el, fs))
}

# The gap (mm) between a legend key (or colour bar) and its labels: the
# labels' margin on the side facing the key (`m$text_margin`, t / r / b /
# l), as ggplot2 takes it by the label position. Labels right of their keys
# take the left margin; `before`, labels left of a vertical bar take the
# right one; on a `horizontal` bar, labels under it the top one and labels
# above it (`before`) the bottom one.
.lab_gap <- function(m, before = FALSE, horizontal = FALSE) {
  tm <- m$text_margin %||% rep(m$lab_gap, 4L)
  if (horizontal) {
    if (before) tm[3] else tm[1]
  } else {
    if (before) tm[2] else tm[4]
  }
}

# Where a horizontal colour bar's labels sit across their row (its height
# the text's and `.lab_gap()`): where they sit with the default margin,
# moved away from the bar (down under it, up when `before` it) by however
# much more margin faces it, so the gap from the bar grows by just that.
.hbar_lab_y <- function(m, before) {
  extra <- .lab_gap(m, before, horizontal = TRUE) - .LEGEND_KEY_LABEL_GAP_MM
  vellum::vl_unit(0.5, "npc") +
    vellum::vl_unit(if (before) extra / 2 else -extra / 2, "mm")
}

# Resolved legend geometry (all mm, except the two font sizes). The theme can
# override the key size / spacings; the defaults live in `.SETTINGS_DEFAULTS`.
.legend_metrics <- function(rt) {
  # a blank legend title (`element_blank()`) is left out, as in ggplot2: it
  # takes no room and is measured at no size
  title <- rt[["legend.title"]]
  no_title <- .is_blank(title)
  list(
    text_fs = rt[["legend.text"]]@size,
    title_fs = if (no_title) 0 else title@size,
    # the resolved elements, so labels and titles measure in their own font
    text_el = rt[["legend.text"]],
    title_el = title,
    text_h = .mm_th(rt[["legend.text"]]@size, rt[["legend.text"]]),
    title_h = if (no_title) 0 else .mm_th(title@size, title),
    key = rt[["legend.key.size"]],
    # the key glyphs' width and height (`legend.key.width`,
    # `legend.key.height`, each `legend.key.size` unless set), and which of
    # the two the theme set (they size the colour bars, `.bar_from_keys()`)
    key_w = rt[["legend.key.width"]] %||% rt[["legend.key.size"]],
    key_h = rt[["legend.key.height"]] %||% rt[["legend.key.size"]],
    key_w_set = !is.null(rt[["legend.key.width"]]),
    key_h_set = !is.null(rt[["legend.key.height"]]),
    key_point_min = rt[["legend.key.point.min"]],
    bar_w = .LEGEND_BAR_MM,
    row_gap = .LEGEND_ROW_GAP_MM,
    # (the gap below the title and between a key and its label: the
    # title's bottom margin and the labels' margin facing the key,
    # `.lab_gap()`: the left one for labels right of their keys)
    title_gap = if (no_title) 0 else .el_margin(title)[3],
    spacing = rt[["legend.spacing"]],
    lab_gap = .el_margin(rt[["legend.text"]])[4],
    text_margin = .el_margin(rt[["legend.text"]]),
    # (the room between neighbouring labels along a bar or a row of bins)
    lab_space = .LEGEND_KEY_LABEL_GAP_MM,
    pad = .LEGEND_INNER_PAD_MM,
    # inset (t, r, b, l) around the whole legend block
    margin = rep_len(rt[["legend.margin"]], 4L),
    show_title = !no_title,
    # every legend's direction (`theme(legend.direction = )`), NULL to
    # follow the legend's place (`.guide_direction()`)
    direction = rt[["legend.direction"]],
    # how the legends of one side stack (`theme(legend.box = )`), NULL for
    # the side's own way, and where each sits across that stack
    # (`legend.box.just`, numeric c(x, y)), NULL to fill it
    box = rt[["legend.box"]],
    box_just = .legend_just(rt[["legend.box.just"]])
  )
}

# The label of a legend's NA key: "NA", or blank when the scale hides its
# labels (`labels = NULL`), as ggplot2 does.
.na_label <- function(sc) {
  if (.all_blank_labels(sc$legend_labels %||% sc$labels)) "" else "NA"
}

# The row labels a guide shows. A discrete/binned colour guide, and a discrete
# size, alpha, shape or linetype guide, appends an "NA" row where the scale
# keys missing values (`.discrete_na_key()`; its key is drawn in the NA
# colour, size, opacity or line type, or the neutral NA glyph).
.guide_labels <- function(g) {
  sc <- g$sc
  switch(
    g$kind,
    color_continuous = sc$legend_labels,
    # A stepped colour bar labels the N+1 bin boundaries (the numeric breaks),
    # not the interval strings a discrete binned legend shows.
    color_steps = .steps_drawn_labels(sc),
    color_discrete = {
      l <- sc$labels %||% sc$levels
      if (isTRUE(sc$na)) c(l, .na_label(sc)) else l
    },
    # The bubble legend draws no NA key, so it reserves no "NA" label either.
    size_nested = sc$legend_labels,
    size = {
      l <- sc$legend_labels
      if (isTRUE(sc$na)) c(l, .na_label(sc)) else l
    },
    shape = {
      l <- sc$labels %||% sc$levels
      if (isTRUE(sc$na)) c(l, .na_label(sc)) else l
    },
    pattern = sc$levels,
    edge_width = ,
    linewidth = sc$legend_labels,
    alpha = {
      l <- sc$legend_labels
      if (isTRUE(sc$na) && identical(sc$type, "discrete")) {
        c(l, .na_label(sc))
      } else {
        l
      }
    },
    linetype = {
      l <- sc$labels %||% sc$levels
      if (isTRUE(sc$na)) c(l, .na_label(sc)) else l
    },
    merged = sc$labels,
    color_bivariate = c(sc$bivariate$xlab, sc$bivariate$ylab)
  )
}

# The drawn diameter (mm) of a guide's key, used to size the row pitch / key
# column so the largest key never collides with its neighbours. `points_grob`
# sizes are radii, so a size key of radius r is 2r across.
.guide_key_d <- function(g, m) {
  sizes <- if (g$kind %in% c("size", "size_nested")) {
    g$sc$legend_sizes
  } else if (g$kind == "merged") {
    g$sc$sizes_mm
  } else {
    NULL
  }
  # A `guide_legend(override.aes = list(size = ))` forces the key marker size, so
  # the key cell must grow to hold it (else large keys overflow their rows).
  ov_size <- g$sc$override_aes[["size"]]
  cand <- c(
    # (a size legend of labels keys font sizes, not marker radii)
    if (length(sizes) && is.null(g$sc$key_label)) 2 * max(sizes),
    if (!is.null(ov_size)) 2 * ov_size,
    # a label key's box, with a gap so neighbouring boxes do not touch
    if (identical(g$sc$key_glyph, "label")) {
      max(.label_key_mm(g$sc$key_style$label)) + .LABEL_KEY_GAP_MM
    },
    if (!is.null(g$sc$key_label)) {
      max(.label_key_mm(.label_key_largest(g))) + .LABEL_KEY_GAP_MM
    },
    m$key
  )
  max(cand)
}

# The drawn width and height (mm) of a guide's keys: `.guide_key_d()` with
# the key side the theme's `legend.key.width` / `legend.key.height`
# (`m$key_w`, `m$key_h`).
.guide_key_w <- function(g, m) {
  m$key <- m$key_w %||% m$key
  .guide_key_d(g, m)
}
.guide_key_h <- function(g, m) {
  m$key <- m$key_h %||% m$key
  .guide_key_d(g, m)
}

# The theme's key box (mm, width and height) a key glyph fills.
.key_box <- function(m) c(m$key_w %||% m$key, m$key_h %||% m$key)

# The continuous colour-bar length (mm) for a vertical guide: long enough that
# consecutive break labels never touch.
.bar_len_mm <- function(g, m) {
  # guide_colourbar(barheight = ) fixes the bar length; else it auto-sizes so
  # consecutive break labels never touch.
  if (!is.null(g$sc$bar_height)) {
    return(g$sc$bar_height)
  }
  k <- length(.guide_labels(g))
  max(.LEGEND_MIN_BAR_MM, k * (m$text_h + m$lab_space))
}

# The colourbar's thickness (mm): guide_colourbar(barwidth = ) or the theme default.
.bar_w_mm <- function(g, m) g$sc$bar_width %||% m$bar_w

# Head/foot room (mm) above and below a vertical colour bar. Break labels are
# centred on their ticks, so a label at a bar end overhangs it by half a text
# line -- without this the top label ran into the legend title, and the bottom
# one into the NA key or whatever follows the legend.
.bar_end_pad_mm <- function(m) m$text_h / 2

# The N+1 bin boundaries of a stepped colour bar, as labels. Each break is
# formatted on its own, in the colourbar's plain number style (no big mark, no
# scientific notation), so quantile breaks spanning orders of magnitude read
# "0.0002, 0.066, 2.32, 193, 806" rather than all padded to the smallest one's
# precision. Three significant digits, more only where two labels would
# otherwise read the same. A scale's own `bin_labels` (from a labelling
# function, or user breaks formatted exactly) win.
.steps_break_labels <- function(sc) {
  b <- as.numeric(sc$breaks)
  # Boundaries formatted by the scale's labelling function.
  if (length(sc$bin_labels) == length(b) && length(b)) {
    bl <- sc$bin_labels
    # typeset boundary labels (plotmath) stay a list of rich labels
    return(if (.is_rich_list(bl)) .as_rich_list(bl) else as.character(bl))
  }
  fmt <- function(digits) {
    vapply(
      b,
      function(x) {
        format(x, digits = digits, scientific = FALSE, trim = TRUE)
      },
      character(1)
    )
  }
  labs <- fmt(3L)
  for (d in 4:15) {
    if (!anyDuplicated(labs[!is.na(b)])) {
      break
    }
    labs <- fmt(d)
  }
  labs
}

# The boundary labels of a stepped colour bar in drawing order (flipped for a
# reversed bar), with `shown`, which of them are drawn: an outer boundary the
# scale or guide leaves unlabelled (`show.limits`) is not.
.steps_labels <- function(sc, revb = isTRUE(sc$reverse_bar)) {
  brk <- if (revb) rev(sc$breaks) else sc$breaks
  bl <- if (revb) rev(sc$bin_labels) else sc$bin_labels
  labs <- .steps_break_labels(list(breaks = brk, bin_labels = bl))
  shown <- sc$bin_shown
  if (length(shown) != length(labs)) {
    shown <- rep(TRUE, length(labs))
  } else if (revb) {
    shown <- rev(shown)
  }
  list(labs = labs, shown = shown)
}

# The labels of a stepped colour bar as the legend measures them: the ones it
# does not draw are blank.
.steps_drawn_labels <- function(sc) {
  sl <- .steps_labels(sc)
  labs <- sl$labs
  labs[!sl$shown] <- if (is.list(labs)) list("") else ""
  labs
}

# The geometry (mm) of a horizontal stepped colour bar: its boundary labels
# (`labs`) and which are drawn (`show`), the bar length `len`, and the
# overhangs `over_l` / `over_r` past the bar ends. Each label is centred on its
# boundary, the end ones on the bar ends, as on the vertical bar. The
# bar is long enough that no two drawn labels touch, up to `g$max_len` (the
# room the legend has, `.legend_fit()`); a fixed `barwidth` or that cap too
# short for them thins them instead, keeping the ends first.
.steps_h_geom <- function(g, m) {
  sl <- .steps_labels(g$sc)
  labs <- sl$labs
  show <- sl$shown
  n <- length(labs)
  w <- vapply(
    seq_len(n),
    function(i) {
      if (show[i]) .mm_tw(labs[[i]], fs = m$text_fs, el = m$text_el) else 0
    },
    0
  )
  fr <- if (n > 1L) seq(0, 1, length.out = n) else 0.5
  idx <- which(show)
  need <- 0
  if (length(idx) >= 2L) {
    a <- idx[-length(idx)]
    b <- idx[-1L]
    need <- max((w[a] / 2 + w[b] / 2 + m$lab_space) / (fr[b] - fr[a]))
  }
  len <- max(
    .LEGEND_MIN_BAR_MM,
    g$sc$bar_width %||%
      min(max(sum(w[idx] + m$lab_space), need), g$max_len %||% Inf)
  )
  if (length(idx) >= 2L) {
    keep <- .overlap_keep(fr[idx] * len, w[idx] + m$lab_space)
    show[idx[!keep]] <- FALSE
  }
  list(
    labs = labs,
    show = show,
    len = len,
    over_l = if (n && show[1]) w[1] / 2 else 0,
    over_r = if (n && show[n]) w[n] / 2 else 0
  )
}

# The width (mm) of a horizontal stepped colour bar without its title: the bar
# and its end labels' overhangs.
.steps_h_width_mm <- function(g, m) {
  geo <- .steps_h_geom(g, m)
  geo$over_l + geo$len + geo$over_r
}

# One user-supplied class boundary as a label: at least four significant digits, more
# until the label reads back as the boundary (within 1e-9 relative, at most
# 15 digits), so a value can be placed in its class from the labels. Plain
# notation (10000, not "1e+04"), except scientific for magnitudes of 1e15 and
# above or below 1e-4.
.format_boundary <- function(x) {
  if (!is.finite(x)) {
    return(as.character(x))
  }
  sci <- x != 0 && (abs(x) >= 1e15 || abs(x) < 1e-4)
  fmt <- function(d) {
    if (sci) {
      formatC(x, format = "g", digits = d)
    } else {
      format(x, digits = d, scientific = FALSE, trim = TRUE)
    }
  }
  for (d in 4:15) {
    lab <- trimws(fmt(d))
    if (abs(as.numeric(lab) - x) <= 1e-9 * abs(x)) {
      return(lab)
    }
  }
  lab
}

# Measured height (mm) of a vertical guide: title line + key rows (uniform pitch
# = max(key diameter, text height) + gap), or title + colour bar (+ NA row).
.guide_height_mm <- function(g, m) {
  # A guide only reserves a title band when the theme shows titles AND this guide
  # actually has a name; otherwise a titleless guide would reserve an empty band
  # and its keys would sit lower than a titled sibling's (misaligned legends).
  if (g$kind == "color_bivariate") {
    return(.bi_geom(g, m)$height)
  }
  if (isTRUE(g$sc$bins)) {
    return(.bins_geom(g, m)$height)
  }
  m$show_title <- isTRUE(m$show_title) && !is.null(g$sc$name)
  th <- if (m$show_title) m$title_h + m$title_gap else 0
  if (g$kind %in% c("color_continuous", "color_steps")) {
    th + .bar_len_mm(g, m) + 2 * .bar_end_pad_mm(m)
  } else if (g$kind == "size_nested") {
    # Concentric circles share one bottom baseline, so the stack is as tall as the
    # largest diameter, plus headroom for the top circle's label.
    th + 2 * max(g$sc$legend_sizes) + m$text_h
  } else {
    k <- length(.guide_labels(g))
    pitch <- max(.guide_key_h(g, m), m$text_h) + m$row_gap
    # (keys split into columns, `.legend_fit()`, take their longest column)
    th + .key_grid(k, g)$nr * pitch
  }
}

# Measured width (mm) of a horizontal guide: the wider of its title and its key
# row (keys packed left-to-right, each followed by its own label).
.guide_width_mm <- function(g, m) {
  if (g$kind == "color_bivariate") {
    return(.bi_geom(g, m)$width)
  }
  if (isTRUE(g$sc$bins)) {
    return(.bins_geom(g, m, horizontal = TRUE)$width)
  }
  labs <- .guide_labels(g)
  tw <- if (m$show_title && !is.null(g$sc$name)) {
    .mm_tw_any(g$sc$name, m$title_fs, m$title_el)
  } else {
    0
  }
  if (g$kind == "color_steps") {
    body <- .steps_h_width_mm(g, m)
  } else if (g$kind == "color_continuous") {
    # On a horizontal legend the bar length is `barwidth`; without one it auto-
    # sizes so the boundary labels never touch.
    body <- max(
      .LEGEND_MIN_BAR_MM,
      g$sc$bar_width %||%
        max(
          sum(
            vapply(labs, .mm_tw, 0, fs = m$text_fs, el = m$text_el) +
              m$lab_space
          ),
          .hbar_min_len_mm(g, m)
        )
    )
  } else if (!is.null(g$key_rows)) {
    # keys split into rows (`.legend_fit()`): the aligned key columns
    body <- sum(.key_cell_cols(g, m))
  } else {
    key_d <- .guide_key_w(g, m)
    body <- sum(
      key_d +
        m$lab_gap +
        vapply(labs, .mm_tw, 0, fs = m$text_fs, el = m$text_el) +
        m$spacing
    )
  }
  max(tw, body)
}

# The shortest horizontal (continuous) colour bar (mm) on which no two
# adjacent break labels touch. Labels sit at their values' positions along the
# bar (end labels justified inward, as the drawer does), so unevenly spaced
# breaks -- or an end label pulled inward next to its neighbour -- need more
# length than the summed label widths. A stepped bar sizes itself in
# `.steps_h_geom()`.
.hbar_min_len_mm <- function(g, m) {
  sc <- g$sc
  labs <- sc$legend_labels
  fr <- scales::rescale(sc$legend_breaks, from = sc$range)
  if (isTRUE(sc$reverse_bar)) {
    fr <- 1 - fr
  }
  ends <- ifelse(fr <= 0.01, "left", ifelse(fr >= 0.99, "right", "centre"))
  if (length(labs) < 2L) {
    return(0)
  }
  w <- vapply(as.character(labs), .mm_tw, 0, fs = m$text_fs, el = m$text_el)
  o <- order(fr)
  fr <- fr[o]
  w <- w[o]
  ends <- ends[o]
  # Each label's extent either side of its anchor.
  lo <- ifelse(ends == "left", 0, ifelse(ends == "right", w, w / 2))
  hi <- w - lo
  i <- seq_len(length(fr) - 1L)
  gap <- fr[i + 1L] - fr[i]
  need <- (hi[i] + lo[i + 1L] + m$lab_space) / gap
  max(need[is.finite(need) & gap > 0], 0)
}

# Title width in mm. A rich vl_md() title is measured through vl_strwidth()'s rich
# path (the same run composition the renderer draws), so super/subscripts and
# bold runs reserve the space they actually occupy — otherwise the legend column
# is sized as if the title were empty and the drawn title clips.
.mm_tw_any <- function(name, fs, el = NULL) {
  if (is.character(name)) {
    return(.mm_tw(name, fs, el))
  }
  .el_strwidth(name, el, fs)
}

# A unit vector of `sizes` (mm) separated by `gap` (mm) spacers, for a stacking
# grid_layout: c(size1, gap, size2, gap, ..., sizeN). Guides live in the odd
# tracks (2*i - 1).
.interleave_mm <- function(sizes, gap) {
  n <- length(sizes)
  if (!n) {
    return(vellum::vl_unit(numeric(0), "mm"))
  }
  parts <- vector("list", 2L * n - 1L)
  for (i in seq_len(n)) {
    parts[[2L * i - 1L]] <- vellum::vl_unit(sizes[i], "mm")
    if (i < n) {
      parts[[2L * i]] <- vellum::vl_unit(gap, "mm")
    }
  }
  do.call(c, parts)
}

# Concatenate a list of units, dropping NULL entries (conditional tracks).
.c_units <- function(...) {
  do.call(c, Filter(Negate(is.null), list(...)))
}

# --- key glyphs -------------------------------------------------------------
# A single key glyph, drawn centred in the current (cell) viewport.
# `sc$key_glyph` swaps the discrete-colour swatch for a mark-matched glyph.

# `sketch` is the plot-wide hand-drawn spec (from theme_sketch()), or NULL: it
# makes the legend keys match a hand-drawn plot. A per-key seed bump keeps
# stacked keys from sharing an identical wobble.
# Key `i`'s value from a legend's per-level `values`, or `na` for the NA key
# that follows them.
.key_at <- function(values, i, na) {
  if (i > length(values)) na else values[[i]]
}

# A legend key glyph for a `shape`: an `vl_svg_grob()` icon when the shape is an
# SVG (a `d` path or `.svg` file), otherwise the usual `vl_points_grob()` marker.
# `size_mm` is the marker size for the built-in case (the icon uses a slightly
# larger longer-side so it reads at legend scale). A ggplot2 shape code or an
# open / bordered shape draws as the plot does: an open one is its
# outline in `col`, a bordered one fills with `bfill` (none when NA).
.shape_key_grob <- function(
  shape,
  size_mm,
  fill,
  col,
  sk,
  alpha = NULL,
  bfill = NA_character_
) {
  sp <- .shape_parts(.pch_to_shape(shape))
  fill <- .shape_fill(sp$style, fill, bfill)
  col <- .shape_col(sp$style, col)
  size_mm <- size_mm * .shape_size_factor(sp$style, sp$marker)
  shape <- sp$marker
  icon <- .shape_svg(shape)
  if (!is.na(icon$d)) {
    return(vellum::vl_svg_grob(
      icon$d,
      vellum::vl_unit(0.5, "npc"),
      vellum::vl_unit(0.5, "npc"),
      size = vellum::vl_unit(2 * size_mm, "mm"),
      viewbox = icon$viewbox[[1L]],
      gp = vellum::vl_gpar(fill = fill, col = col, alpha = alpha)
    ))
  }
  .key_marker_grob(
    size_mm,
    shape,
    sk,
    vellum::vl_gpar(fill = fill, col = col, alpha = alpha)
  )
}

# The radius (mm) a point key is drawn at, before its shape's size factor: the
# point layer's constant `size` (`kp$size`, `.key_point_for_aes()`), as ggplot2
# keys a layer at its point size, but no smaller than the theme's
# `legend.key.point.min` (`m$key_point_min`) so a plot of tiny points
# keeps readable keys, and capped at half the key side so a large point keeps
# to its key; half the key side when the layer sets none, and for an SVG icon
# `shape`, whose `size` scales an icon many times a point's size
# (`.SVG_MARKER_MM`), so its key keeps filling the key box. A size legend's
# mapped sizes and an `override.aes` size do not come through here.
.key_point_size <- function(kp, m, shape = NULL) {
  half <- min(.key_box(m)) / 2
  icon <- !is.null(shape) &&
    !is.na(.shape_svg_d(.shape_parts(.pch_to_shape(shape))$marker))
  if (!is.numeric(kp$size) || icon) {
    return(half)
  }
  lo <- m$key_point_min %||% .SETTINGS_DEFAULTS[["legend.key.point.min"]]
  min(max(kp$size, lo), half)
}

# The colour a line / alpha key draws in: its layer's constant colour, else the
# default the layer's marks are drawn in, through the theme (`ki`,
# `.key_ink_for_aes()`); `fallback` (with `role`) when the layer draws
# neither points nor lines.
.key_ink <- function(ki, fallback, role = "colour") {
  if (is.null(ki)) {
    return(.geom_paint(fallback, role))
  }
  ki$col %||% .geom_paint(ki$default %||% "black")
}

# A point key's marker, centred in the key cell: one `vl_points_grob()`, or a
# composite marker's grobs as a list (`.marker_grobs()`).
.key_marker_grob <- function(size_mm, marker, sketch, gp) {
  parts <- .marker_grobs(
    vellum::vl_unit(0.5, "npc"),
    vellum::vl_unit(0.5, "npc"),
    size_mm,
    marker,
    sketch = sketch,
    gp = gp
  )
  grobs <- lapply(parts, `[[`, "grob")
  if (length(grobs) == 1L) grobs[[1L]] else grobs
}

.key_grob <- function(g, i, m, sketch = NULL) {
  sc <- g$sc
  sk <- .sketch_bump(sketch, 200L + i)
  # `override.aes` (from guide_legend(override.aes=)) forces aesthetics on the
  # swatch only. Read each named entry with `%||%` so an absent one keeps the
  # data-driven default. `colour` was canonicalised to `color` in guide_legend().
  ov <- sc$override_aes %||% list()
  # the layer's constant opacity (`.key_alpha_for_aes()`) for the point
  # and line keys of a size / shape / line-width / line-type legend
  ka <- ov$alpha %||% sc$key_alpha$alpha
  # a size, line-width or line-type legend of label layers
  if (!is.null(sc$key_label) && g$kind %in% .KEY_LABEL_GUIDES) {
    kl <- .label_key_at(g, i)
    if (is.null(kl)) {
      return(list())
    }
    return(.label_key_grob(
      ov$color %||% kl$col %||% .geom_paint("black"),
      kl,
      sk,
      ov,
      ka
    ))
  }
  # a line-width or line-type legend of filled marks (`.key_fill_for_aes()`)
  if (!is.null(sc$key_fill) && g$kind %in% c("linewidth", "linetype")) {
    lwd <- if (identical(g$kind, "linewidth")) {
      .key_at(sc$legend_widths, i, sc$na_key_value %||% 0)
    }
    lty <- if (identical(g$kind, "linetype")) {
      .key_at(sc$linetypes, i, sc$na_key_value %||% "blank")
    }
    return(.filled_key_grob(
      sc$key_fill,
      ov$linewidth %||% lwd,
      ov$linetype %||% lty,
      m,
      sk,
      ov,
      ka
    ))
  }
  switch(
    g$kind,
    color_discrete = {
      cols <- sc$colors
      if (isTRUE(sc$na)) {
        cols <- c(cols, sc$na_value)
      }
      .colour_key_grob(
        sc$key_glyph,
        cols[i],
        m,
        sk,
        ov,
        sc$key_style,
        sc$key_alpha,
        sc$key_point
      )
    },
    size_nested = ,
    # the NA key draws the NA rows' size (`na.value`); without one they draw
    # no mark, so their key is empty (size 0)
    size = {
      kp <- sc$key_point
      sp <- .shape_parts(
        .pch_to_shape(ov$shape %||% kp$shape %||% sc$key_glyph %||% "circle")
      )
      fill <- .shape_fill(
        sp$style,
        ov$fill %||% ov$color %||% kp$col %||% .geom_paint("black"),
        ov$fill %||% kp$fill %||% NA_character_
      )
      .key_marker_grob(
        (ov$size %||% .key_at(sc$legend_sizes, i, sc$na_key_value %||% 0)) *
          .shape_size_factor(sp$style, sp$marker),
        sp$marker,
        sk,
        vellum::vl_gpar(
          fill = fill,
          # the layer's constant colour, as the points are drawn
          col = .shape_col(
            sp$style,
            ov$color %||% kp$col %||% .geom_paint("black")
          ),
          alpha = ka
        )
      )
    },
    shape = {
      sh <- ov$shape %||% .key_at(sc$shapes, i, sc$na_key_value)
      kp <- sc$key_point
      # the NA key draws the NA points' shape (`na.value`); without one they
      # are not drawn, so their key is empty, as in ggplot2
      blank <- is.null(sh) || is.na(sh)
      if (blank) {
        sh <- "circle"
      }
      .shape_key_grob(
        sh,
        if (blank) 0 else ov$size %||% .key_point_size(kp, m, sh),
        ov$fill %||% ov$color %||% kp$col %||% .geom_paint("black"),
        ov$color %||% kp$col %||% .geom_paint("black"),
        sk,
        ka,
        ov$fill %||% kp$fill %||% NA_character_
      )
    },
    pattern = vellum::vl_rect_grob(
      vellum::vl_unit(0.5, "npc"),
      vellum::vl_unit(0.5, "npc"),
      width = vellum::vl_unit(0.86, "npc"),
      height = vellum::vl_unit(0.86, "npc"),
      sketch = sk,
      gp = vellum::vl_gpar(
        fill = sc$patterns[[i]],
        col = .geom_paint("grey55", "neutral")
      )
    ),
    edge_width = ,
    linewidth = vellum::vl_segments_grob(
      vellum::vl_unit(0.12, "npc"),
      vellum::vl_unit(0.5, "npc"),
      vellum::vl_unit(0.88, "npc"),
      vellum::vl_unit(0.5, "npc"),
      sketch = sk,
      gp = vellum::vl_gpar(
        col = ov$color %||% .key_ink(sc$key_ink, "grey35"),
        lwd = sc$legend_widths[i],
        alpha = ka
      )
    ),
    alpha = vellum::vl_points_grob(
      vellum::vl_unit(0.5, "npc"),
      vellum::vl_unit(0.5, "npc"),
      size = vellum::vl_unit(
        ov$size %||% .key_point_size(sc$key_point, m),
        "mm"
      ),
      shape = ov$shape %||% "circle",
      sketch = sk,
      gp = vellum::vl_gpar(
        fill = ov$fill %||%
          ov$color %||%
          .key_ink(sc$key_ink, "grey20", "fill"),
        col = NA,
        alpha = ov$alpha %||%
          .key_at(sc$legend_alphas, i, sc$na_key_value %||% 1)
      )
    ),
    linetype = vellum::vl_segments_grob(
      vellum::vl_unit(0.12, "npc"),
      vellum::vl_unit(0.5, "npc"),
      vellum::vl_unit(0.88, "npc"),
      vellum::vl_unit(0.5, "npc"),
      sketch = sk,
      gp = vellum::vl_gpar(
        col = ov$color %||% .key_ink(sc$key_ink, "grey35"),
        lwd = ov$linewidth %||% 1.5,
        lty = ov$linetype %||%
          .key_at(sc$linetypes, i, sc$na_key_value %||% "blank"),
        alpha = ka
      )
    ),
    merged = .merged_key_grob(sc, i, m, sk, ov)
  )
}

# A line-width or line-type key of filled marks (`kf`,
# `.key_fill_for_aes()`), as ggplot2 draws it: a rectangle outlined at width
# `lwd` (`draw_key_polygon()`), or a dot outlined in line type `lty`
# (`draw_key_dotplot()`). Its fill and outline follow the marks' own rule
# (`.fill_and_outline()`) from the layer's constant `fill` and `color`: a
# lone `color` fills the shape, with `fill` it outlines it, and a paint fill
# (a gradient or pattern) keys the mark's default fill. A dot outlines in
# its fill unless the layer sets a colour (a hollow one in the default
# ink), as its dots do. A NULL `lwd` is the layer's constant line width
# (else the marks' default), a NULL `lty` a solid line. `ka` is the layer's
# constant opacity.
.filled_key_grob <- function(kf, lwd, lty, m, sk, ov = list(), ka = NULL) {
  fo <- .fill_and_outline(
    list(params = kf$params, values = list()),
    list(),
    kf$default,
    1L
  )
  fill <- ov$fill %||% fo$fill
  col <- ov$color %||% fo$col
  dot <- identical(kf$shape, "dot")
  lwd <- lwd %||% kf$lwd %||% (if (dot) 1 else 0.5)
  lty <- lty %||% "solid"
  if (dot) {
    if (is.na(col)) {
      col <- if (is.na(fill)) .geom_paint("black") else fill
    }
    return(.key_marker_grob(
      min(.key_box(m)) / 4,
      "circle",
      sk,
      vellum::vl_gpar(fill = fill, col = col, lwd = lwd, lty = lty, alpha = ka)
    ))
  }
  side <- pmax(.key_box(m) - lwd * 25.4 / 96, 0)
  vellum::vl_rect_grob(
    width = vellum::vl_unit(side[1], "mm"),
    height = vellum::vl_unit(side[2], "mm"),
    sketch = sk,
    gp = vellum::vl_gpar(
      fill = fill,
      col = col,
      lwd = lwd,
      lty = lty,
      alpha = ka
    )
  )
}

# The key of a merged legend row: every member's encoding in one key, drawn as
# a point (colour, shape, size), a line (colour, linetype, linewidth), both
# stacked, or the colour scale's own swatch. Alpha applies to whichever is
# drawn. Returns one grob, or a list of grobs for a line-and-point key.
.merged_key_grob <- function(sc, i, m, sk, ov) {
  pick <- function(v, default) {
    x <- if (length(v) >= i) v[[i]] else NULL
    if (is.null(x) || is.na(x)) default else x
  }
  alpha <- ov$alpha %||% pick(sc$alphas, NULL) %||% sc$key_alpha$alpha
  col <- ov$color %||% sc$cols[i]
  kp <- sc$key_point
  point <- function() {
    sh <- ov$shape %||% pick(sc$shapes, NULL) %||% kp$shape %||% "circle"
    plain <- .shape_plain(.shape_parts(.pch_to_shape(sh))$style)
    # a row whose shape is missing draws no point (`.merged_legend()`)
    blank <- is.null(ov$shape) && isTRUE(sc$shape_blank[i])
    .shape_key_grob(
      sh,
      if (blank) {
        0
      } else {
        ov$size %||% pick(sc$sizes_mm, .key_point_size(kp, m, sh))
      },
      ov$fill %||% ov$color %||% sc$fills[i],
      # an open / bordered shape's outline: the colour scale's, else the
      # layer's constant colour
      if (plain || isTRUE(sc$by_col)) {
        col
      } else {
        ov$color %||% kp$col %||% .geom_paint("black")
      },
      sk,
      alpha,
      # a bordered shape's fill: the fill scale's, else the layer's own
      ov$fill %||%
        (if (!is.null(sc$by_fill)) sc$by_fill[i]) %||%
        kp$fill %||%
        NA_character_
    )
  }
  line <- function(a = alpha) {
    vellum::vl_segments_grob(
      vellum::vl_unit(0.12, "npc"),
      vellum::vl_unit(0.5, "npc"),
      vellum::vl_unit(0.88, "npc"),
      vellum::vl_unit(0.5, "npc"),
      sketch = sk,
      gp = vellum::vl_gpar(
        col = col,
        lwd = ov$linewidth %||% pick(sc$linewidths, 1.5),
        lty = ov$linetype %||% pick(sc$linetypes, "solid"),
        alpha = a
      )
    )
  }
  # the colour scales' own swatch: an outlined box keeps its stroke colour
  # (and a fill of its own) and the line type, any other glyph is filled and
  # maybe outlined
  swatch <- function(glyph) {
    ova <- utils::modifyList(ov, list(alpha = alpha))
    if (identical(glyph, "outline")) {
      ova$linetype <- ov$linetype %||% pick(sc$linetypes, NULL)
    }
    if (identical(glyph, "outline")) {
      ks <- if (isTRUE(sc$filled)) list(fill = sc$fills[i])
      .colour_key_grob(glyph, sc$cols[i], m, sk, ova, ks, sc$key_alpha)
    } else {
      ks <- if (isTRUE(sc$outlined)) list(col = sc$cols[i])
      .colour_key_grob(glyph, sc$fills[i], m, sk, ova, ks, sc$key_alpha)
    }
  }
  # an outlined rectangle (or dot) as the filled marks draw it, painted by
  # the fill and colour members through the marks' own fill and outline rule
  filled <- function() {
    kf <- sc$key_fill
    if (!is.null(sc$by_fill)) {
      kf$params$fill <- sc$by_fill[i]
    }
    if (isTRUE(sc$by_col)) {
      kf$params$color <- sc$cols[i]
    }
    .filled_key_grob(
      kf,
      ov$linewidth %||% pick(sc$linewidths, NULL),
      ov$linetype %||% pick(sc$linetypes, NULL),
      m,
      sk,
      ov,
      alpha
    )
  }
  glyph <- sc$glyph %||% "point"
  if (.is_overlay_glyph(glyph)) {
    # each filled swatch, then the line over them; the line in its own
    # layer's opacity (`.key_alpha_overlay()`), never the filled layers'
    parts <- strsplit(glyph, "+", fixed = TRUE)[[1]]
    line_alpha <- ov$alpha %||%
      pick(sc$alphas, NULL) %||%
      sc$key_alpha$line$alpha
    return(unlist(
      lapply(parts, function(part) {
        if (part == "line") list(line(line_alpha)) else .grob_list(swatch(part))
      }),
      recursive = FALSE
    ))
  }
  switch(
    glyph,
    point = point(),
    line = line(),
    filled = filled(),
    `line+point` = c(list(line()), .grob_list(point())),
    swatch(glyph)
  )
}

# A discrete-colour key drawn as the mark's glyph: a filled point for point/glyph
# marks, a short line for line marks, else the default filled square swatch.
# `ks` (`.key_style_for_aes()`) is a filled mark's constant other half: a
# `col` outlines the square / point swatch, a `fill` fills the outlined box.
# `ka` (`.key_alpha_for_aes()`) is the layer opacity: `alpha` for the whole
# key (point, line, square or outlined box), `fill_alpha` for a square's fill
# alone (the outline stays opaque, so the key is a fill and an outline).
# `kp` (`.key_point_for_aes()`) is a point layer's open or bordered shape:
# the point key then draws that shape, its outline in the key colour
# (an open shape) or the key colour inside the layer's outline (a bordered
# shape keyed by `fill`).
.colour_key_grob <- function(
  glyph,
  col,
  m,
  sketch = NULL,
  ov = list(),
  ks = NULL,
  ka = NULL,
  kp = NULL
) {
  # `override.aes` forces key aesthetics: fill/stroke take the overridden colour,
  # a point key its overridden size/shape/alpha, a line key its linewidth. The
  # colour itself defaults to the data-driven `col`.
  fill <- ov$fill %||% ov$color %||% ks$fill %||% col
  line_col <- ov$color %||% col
  # the swatch outline: a constant `color` around a mapped fill, or the mapped
  # colour around a constant fill (a point key; the square becomes "outline")
  edge <- ov$color %||% ks$col %||% (if (!is.null(ks$fill)) col)
  alpha <- ov$alpha %||% ka$alpha
  glyph <- if (!is.null(ov$shape)) "point" else (glyph %||% "square")
  # filled layers and a line layer sharing the legend: each filled layer's
  # swatch, then the line over them, each in its own layer's opacity
  # (`.key_alpha_overlay()`)
  if (.is_overlay_glyph(glyph)) {
    parts <- strsplit(glyph, "+", fixed = TRUE)[[1]]
    ka_line <- ka$line
    ka$line <- NULL
    return(unlist(
      lapply(parts, function(part) {
        .grob_list(.colour_key_grob(
          part,
          col,
          m,
          sketch,
          ov,
          ks,
          if (part == "line") ka_line else ka,
          kp
        ))
      }),
      recursive = FALSE
    ))
  }
  sp <- .shape_parts(.pch_to_shape(
    ov$shape %||% (if (identical(glyph, "point")) kp$shape) %||% "circle"
  ))
  pt_edge <- if (is.null(ks)) NA else edge
  if (identical(sp$style, "open")) {
    fill <- NA_character_
    pt_edge <- line_col
  } else if (identical(sp$style, "filled")) {
    by_fill <- identical(kp$role, "fill")
    fill <- ov$fill %||%
      (if (by_fill) col else kp$fill) %||%
      NA_character_
    pt_edge <- ov$color %||%
      (if (by_fill) kp$col %||% .geom_paint("black") else col)
  } else if (identical(sp$style, "bare")) {
    pt_edge <- NA_character_
  }
  switch(
    glyph,
    point = ,
    circle = .key_marker_grob(
      (ov$size %||% .key_point_size(kp, m)) *
        .shape_size_factor(sp$style, sp$marker),
      sp$marker,
      sketch,
      vellum::vl_gpar(
        fill = fill,
        col = pt_edge,
        alpha = alpha
      )
    ),
    line = vellum::vl_segments_grob(
      vellum::vl_unit(0.12, "npc"),
      vellum::vl_unit(0.5, "npc"),
      vellum::vl_unit(0.88, "npc"),
      vellum::vl_unit(0.5, "npc"),
      sketch = sketch,
      gp = vellum::vl_gpar(
        col = line_col,
        lwd = ov$linewidth %||% 2,
        lty = ov$linetype,
        alpha = alpha
      )
    ),
    label = .label_key_grob(col, ks$label, sketch, ov, alpha),
    # An outlined box: the key of a box plot / violin coloured through `color`.
    outline = .swatch_key_grob(
      .key_box(m) * 0.8,
      ov$fill %||% ks$fill %||% .geom_paint("white", "fill"),
      line_col,
      ov$linewidth %||% 1.5,
      sketch,
      ov$alpha %||% ka$alpha %||% ka$fill_alpha,
      ov$alpha %||% ka$alpha,
      lty = ov$linetype
    ),
    if (is.null(ks$col)) {
      vellum::vl_rect_grob(
        width = vellum::vl_unit(.key_box(m)[1], "mm"),
        height = vellum::vl_unit(.key_box(m)[2], "mm"),
        sketch = sketch,
        gp = vellum::vl_gpar(
          fill = fill,
          col = NA,
          alpha = ov$alpha %||% ka$alpha %||% ka$fill_alpha
        )
      )
    } else {
      .swatch_key_grob(
        .key_box(m),
        fill,
        edge,
        1,
        sketch,
        ov$alpha %||% ka$alpha %||% ka$fill_alpha,
        ov$alpha %||% ka$alpha,
        lty = ov$linetype
      )
    }
  )
}

# The room (mm) between neighbouring label keys.
.LABEL_KEY_GAP_MM <- 1

# The font size (pt) and padding (mm, each side) of a label key, from the
# layer's label style `kl`. ggplot2's key pads and rounds its box by lines of
# the legend's 12 pt text, not of the label's own.
.label_key_fs <- function(kl) kl$size %||% 8
.label_key_pad <- function(kl) {
  kl$padding %||% .label_mm(vellum::vl_unit(0.25, "line"), "label_padding")
}

# A label key's box (`.label_box_mm()`): its "a" in the layer's font and
# size, padded on each side as `draw_key_label()` pads it.
.label_key_box <- function(kl) {
  .label_box_mm(
    "a",
    .label_key_fs(kl),
    kl$family,
    kl$fontface,
    FALSE,
    padding = .label_key_pad(kl),
    radius = kl$radius %||%
      .label_mm(vellum::vl_unit(0.15, "line"), "label_radius")
  )
}

# The width and height (mm) of a label key's box, as `.label_key_grob()`
# draws it. A turned key takes the room of its turned box.
.label_key_mm <- function(kl) {
  b <- .label_key_box(kl)
  wh <- c(b$w, b$h)
  a <- (kl$angle %||% 0) * pi / 180
  if (a == 0) {
    return(wh)
  }
  c(
    wh[1] * abs(cos(a)) + wh[2] * abs(sin(a)),
    wh[1] * abs(sin(a)) + wh[2] * abs(cos(a))
  )
}

# The label style `kl` of a size, line-width or line-type legend's key `i`:
# the layer's style with that key's font size, border width or line type.
# NULL for a key that draws no label (a missing size).
.label_key_at <- function(g, i) {
  sc <- g$sc
  kl <- sc$key_label
  switch(
    g$kind,
    size = {
      fs <- .key_at(sc$legend_sizes, i, sc$na_key_value %||% 0)
      if (!is.finite(fs) || fs <= 0) {
        return(NULL)
      }
      kl$size <- fs
    },
    linewidth = {
      kl$lwd <- sc$legend_widths[i]
    },
    linetype = {
      kl$lty <- .key_at(sc$linetypes, i, sc$na_key_value %||% "blank")
    }
  )
  kl
}

# The largest label key of a size legend (its largest font size), or the
# layer's label for the other legends.
.label_key_largest <- function(g) {
  kl <- g$sc$key_label
  if (identical(g$kind, "size")) {
    fs <- g$sc$legend_sizes[is.finite(g$sc$legend_sizes)]
    if (length(fs)) {
      kl$size <- max(fs)
    }
  }
  kl
}

# A label key, as ggplot2's `draw_key_label()`: an "a" in a rounded box with
# the layer's border, padding and corner radius. `kl` is the layer's label
# style (`.key_label_style()`); the key colour `col` inks the text and border
# of a colour legend and fills the box of a fill legend. The layer's
# `text_color` inks the "a" apart from the border, as on the plot.
.label_key_grob <- function(col, kl, sketch = NULL, ov = list(), alpha = NULL) {
  by_fill <- identical(kl$role, "fill")
  ink <- ov$color %||%
    (if (by_fill) kl$col %||% .geom_paint("black") else col)
  box_fill <- ov$fill %||%
    (if (by_fill) col else kl$fill %||% .geom_paint("white", "fill"))
  border <- if (isTRUE(kl$has_border)) kl$border %||% ink else ink
  lwd <- kl$lwd %||% .LABEL_BORDER_LWD
  if (identical(lwd, 0)) {
    border <- NA_character_
  }
  b <- .label_key_box(kl)
  # a turned key turns its box about the key's centre, with its "a", whose
  # capitals are centred in the box
  angle <- kl$angle %||% 0
  a <- angle * pi / 180
  vp <- if (angle != 0) {
    vellum::vl_viewport(
      width = vellum::vl_unit(0, "mm"),
      height = vellum::vl_unit(0, "mm"),
      angle = angle
    )
  }
  list(
    vellum::vl_roundrect_grob(
      width = vellum::vl_unit(b$w, "mm"),
      height = vellum::vl_unit(b$h, "mm"),
      vp = vp,
      r = vellum::vl_unit(b$r, "mm"),
      sketch = sketch,
      gp = vellum::vl_gpar(
        fill = box_fill,
        col = border,
        lwd = if (!is.na(border)) lwd,
        lty = kl$lty,
        alpha = alpha
      )
    ),
    vellum::vl_text_grob(
      "a",
      x = vellum::vl_unit(0.5, "npc") -
        vellum::vl_unit(b$text_dy * sin(a), "mm"),
      y = vellum::vl_unit(0.5, "npc") +
        vellum::vl_unit(b$text_dy * cos(a), "mm"),
      rot = angle,
      gp = vellum::vl_gpar(
        fontsize = .label_key_fs(kl),
        fontfamily = kl$family,
        fontface = kl$fontface,
        col = ov$color %||% kl$text_col %||% ink,
        alpha = alpha
      )
    )
  )
}

# A square key `size` mm wide, filled with `fill` and outlined in `col` (`lwd`
# wide). One rect when the fill and the outline share an opacity; otherwise a
# fill-only rect under an outline-only one, so a see-through fill (a density's
# default `fill_alpha`) keeps an opaque outline, as the mark draws it.
.swatch_key_grob <- function(
  size,
  fill,
  col,
  lwd,
  sketch,
  fill_alpha,
  col_alpha,
  lty = NULL
) {
  # (`size`: one side, or the width and the height)
  rect <- function(gp) {
    vellum::vl_rect_grob(
      width = vellum::vl_unit(size[1], "mm"),
      height = vellum::vl_unit(size[length(size)], "mm"),
      sketch = sketch,
      gp = gp
    )
  }
  if (identical(fill_alpha, col_alpha)) {
    return(rect(vellum::vl_gpar(
      fill = fill,
      col = col,
      lwd = lwd,
      lty = lty,
      alpha = fill_alpha
    )))
  }
  list(
    rect(vellum::vl_gpar(fill = fill, col = NA, alpha = fill_alpha)),
    rect(vellum::vl_gpar(
      fill = NA,
      col = col,
      lwd = lwd,
      lty = lty,
      alpha = col_alpha
    ))
  )
}

# A key's grobs as a list: a key glyph is one grob or a list of grobs.
.grob_list <- function(x) if (S7::S7_inherits(x)) list(x) else x

# --- guide drawers ----------------------------------------------------------

.draw_guide_title <- function(scene, name, rt) {
  el <- rt[["legend.title"]]
  if (.is_blank(el) || is.null(name)) {
    return(scene)
  }
  # The band is the title's height and its bottom margin: the title sits
  # where it does in the band of the default margin, moved up by however
  # much more margin its element sets (so the gap above the keys grows by
  # just that).
  extra <- .el_margin(el)[3] - .TEXT_MARGINS$legend.title[3]
  vellum::vl_draw(
    scene,
    vellum::vl_text_grob(
      name,
      x = vellum::vl_unit(0, "npc"),
      y = vellum::vl_unit(0.4, "npc") + vellum::vl_unit(0.6 * extra, "mm"),
      just = c("left", "centre"),
      gp = .el_gpar_text(el)
    )
  )
}

# Are the legend swatches of the plot being drawn keyed for a host (its
# plot context's legend group, `.ctx_legend()`)?
.legend_interactive <- function() isTRUE(.ctx_plot()$legend$interactive)

# Draw a vertical guide into the current viewport (its exact measured mm height).
# Is `spec` interactive: does any layer declare a `data_id`/`tooltip`/... arg
# or a `condition()`, or the plot a selection, filter or scale bind (all of
# which key its marks)? When TRUE, discrete legend swatches are tagged so a
# host can drive series highlight/select from the legend: a plot with only
# `select_point()` keys its swatches too, so a legend click acts on it.
.spec_interactive <- function(spec) {
  length(spec@selections) > 0L ||
    length(spec@filters) > 0L ||
    length(spec@binds) > 0L ||
    any(vapply(spec@layers, function(l) length(l@interactivity) > 0L, NA)) ||
    !is.null(unlist(.layer_condition_tags(spec@layers)))
}

# Does `spec` key its marks for click-to-source alone: it declares
# `inspect_source()` and nothing else interactive? A host tells the clicked
# element by its key, so the marks are keyed, but the plot gains no hover,
# selection or legend select from it (its provenance records say so with
# `source_keys`). A plot that is interactive otherwise keys its marks as it
# always does.
.spec_source_keyed <- function(spec) {
  !is.null(spec@source) && !.spec_interactive(spec)
}

# The series key a discrete legend key `i` represents, as "<aes>:<level>" — the
# join value between a legend swatch (`legend_for`) and the marks of that series
# (their `legend` membership, set in `.compile_marks`). NULL for guide kinds that
# key no series (continuous colourbars, a size legend's keys at breaks, ...).
# A size, alpha, line width, line type, pattern or edge legend names its
# registry row and keys its levels, or its bins' labels under `guide_bins()`
# (`.keyed_legend_values()`).
.legend_series_key <- function(g, i) {
  if (
    g$kind %in%
      c("size", "alpha", "linewidth", "linetype", "pattern", "edge_width")
  ) {
    sc <- g$sc
    keys <- if (is.function(sc$class_label) && is.null(sc$levels)) {
      sc$legend_labels
    } else if (identical(sc$type, "discrete")) {
      sc$levels
    }
    if (is.null(keys) || .is_rich_list(keys)) {
      return(NULL)
    }
    # The NA key (past the levels) is keyed only when it draws something: a
    # missing size, opacity or line type leaves an empty key with no extent.
    if (i > length(keys)) {
      v <- sc$na_key_value
      drawn <- length(v) == 1L &&
        !is.na(v) &&
        (!is.numeric(v) || (is.finite(v) && v > 0))
      if (!drawn) {
        return(NULL)
      }
    }
    return(paste0(g$key, ":", as.character(keys[i])))
  }
  aes <- switch(
    g$kind,
    # a fill legend keys "fill:<level>" unless merged with a colour legend
    color_discrete = ,
    # a stepped bar's segments are a binned scale's classes
    color_steps = ,
    color_bivariate = g$sc$series_aes %||% "color",
    shape = "shape",
    # A merged legend joins the series of its discrete colour or shape
    # member, else of its first discrete member (`.merged_legend()`: size +
    # alpha of one variable keys "size:<value>"); one with no discrete member
    # (say, continuous colour + size) has no series and stays untagged.
    merged = g$sc$series_aes,
    NULL
  )
  if (is.null(aes)) {
    return(NULL)
  }
  paste0(aes, ":", as.character(g$sc$levels[i]))
}

# Tag a legend swatch grob so it becomes a keyed, hoverable element: `data_id` a
# stable per-series id, `meta$legend_for` the series key (vellumwidget highlights every
# mark whose `legend` contains it), `meta$tooltip` the level's label. A no-op when
# the plot is not interactive or the guide is not a discrete colour/shape legend,
# so a static plot's legend is unchanged.
# The key names the series, not the legend, so two legends of one series (each
# composition cell keeping its own, or two nested compositions each collecting
# one) share their swatch keys. The series includes its aesthetic: a variable
# on colour in one cell and on fill in another is two series ("color:<v>" and
# "fill:<v>"), so their legends do not highlight each other's marks, as each
# legend describes a different aesthetic. That is deliberate: vellumwidget
# drives a swatch by its `legend_for` series across the whole figure, styles
# every node carrying the key, and keeps swatch keys out of selections, so a
# per-legend key would change nothing a host does but break the "legend:"
# prefix it falls back on.
.tag_legend_swatch <- function(swatch, g, i, label, interactive) {
  if (!isTRUE(interactive)) {
    return(swatch)
  }
  key <- .legend_series_key(g, i)
  if (is.null(key)) {
    return(swatch)
  }
  swatch@keys <- paste0("legend:", key)
  swatch@meta <- list(list(legend_for = key, tooltip = .label_text(label)))
  swatch
}

# Tag segment `i` of a stepped colour bar (class `i` of the binned scale, in
# the order of its `levels`) as that class's legend swatch, so a host drives
# the series from the bar as from a keyed binned legend.
.tag_steps_segment <- function(grob, g, i, rt) {
  .tag_legend_swatch(grob, g, i, g$sc$levels[[i]], .legend_interactive())
}

# Draw legend key `i` of guide `g` into the current viewport, tagging each of
# its grobs (a merged key may be a line and a point) for interactive highlight.
.draw_key <- function(scene, g, i, m, rt, label) {
  # the theme's `legend.key` box behind the glyph, its fill and outline, as
  # ggplot2 draws it (it inherits `panel.background`)
  kb <- rt[["legend.key"]]
  if (!is.null(kb) && !.is_blank(kb)) {
    scene <- vellum::vl_draw(
      scene,
      vellum::vl_rect_grob(
        width = vellum::vl_unit(.guide_key_w(g, m), "mm"),
        height = vellum::vl_unit(.guide_key_h(g, m), "mm"),
        gp = .el_gpar_rect(kb),
        # (named, so a reader of the scene tells it from the key's glyph)
        name = "legend-key-box"
      )
    )
  }
  grobs <- .key_grob(g, i, m, .ctx_plot()$legend$sketch)
  if (S7::S7_inherits(grobs)) {
    grobs <- list(grobs)
  }
  for (grob in grobs) {
    scene <- vellum::vl_draw(
      scene,
      .tag_legend_swatch(grob, g, i, label, .legend_interactive())
    )
  }
  scene
}

.draw_guide_v <- function(scene, g, m, rt) {
  # Reserve the title band only when this guide has a name (see .guide_height_mm);
  # the normalised `m` also flows to the continuous drawer and its `th`.
  m$show_title <- isTRUE(m$show_title) && !is.null(g$sc$name)
  txt <- .el_gpar_text(rt[["legend.text"]])
  th <- if (m$show_title) m$title_h + m$title_gap else 0
  if (isTRUE(g$sc$bins)) {
    return(.draw_guide_bins_v(scene, g, m, rt))
  }
  if (g$kind == "color_continuous") {
    return(.draw_guide_continuous(scene, g, m, rt, txt, th, FALSE))
  }
  if (g$kind == "color_steps") {
    return(.draw_guide_steps(scene, g, m, rt, txt, th, FALSE))
  }
  if (g$kind == "size_nested") {
    return(.draw_guide_bubbles_v(scene, g, m, rt, txt, th))
  }
  if (g$kind == "color_bivariate") {
    return(.draw_guide_bivariate(scene, g, m, rt))
  }
  labs <- .guide_labels(g)
  k <- length(labs)
  key_d <- .guide_key_w(g, m)
  pitch <- max(.guide_key_h(g, m), m$text_h) + m$row_gap
  key_w <- m$pad + key_d + m$lab_gap
  # keys split into columns (`.legend_fit()`): a key and a label
  # track per column, the columns `legend.spacing` apart
  kg <- .key_grid(k, g)
  widths <- if (kg$nc == 1L) {
    c(vellum::vl_unit(key_w, "mm"), vellum::vl_unit(1, "null"))
  } else {
    lw <- .key_col_widths(g, m) - key_d - m$lab_gap
    w <- as.vector(rbind(key_w, lw, m$spacing))
    vellum::vl_unit(w[-length(w)], "mm")
  }
  heights <- .c_units(
    if (m$show_title) vellum::vl_unit(th, "mm"),
    vellum::vl_unit(rep(pitch, kg$nr), "mm")
  )
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      layout = vellum::vl_grid_layout(heights = heights, widths = widths)
    )
  )
  off <- if (m$show_title) 1L else 0L
  if (m$show_title) {
    scene <- vellum::vl_push(
      scene,
      vellum::vl_viewport(row = 1, col = 1, colspan = 3L * kg$nc - 1L)
    )
    scene <- .draw_guide_title(scene, g$sc$name, rt)
    scene <- vellum::vl_pop(scene)
  }
  for (i in seq_len(k)) {
    kr <- off + kg$row[i]
    kc <- 3L * kg$col[i] - 2L
    scene <- vellum::vl_push(scene, vellum::vl_viewport(row = kr, col = kc))
    scene <- .draw_key(scene, g, i, m, rt, labs[i])
    scene <- vellum::vl_pop(scene)
    scene <- vellum::vl_push(
      scene,
      vellum::vl_viewport(row = kr, col = kc + 1L)
    )
    scene <- vellum::vl_draw(
      scene,
      vellum::vl_text_grob(
        labs[i],
        x = vellum::vl_unit(0, "npc"),
        y = vellum::vl_unit(0.5, "npc"),
        just = c("left", "centre"),
        gp = txt
      )
    )
    scene <- vellum::vl_pop(scene)
  }
  vellum::vl_pop(scene)
}

# The per-element `meta` for a continuous colorbar's gradient-bar rect: a
# `colorbar` descriptor a host reads (with the rect's device-px bbox from
# `vl_scene_model()`) to overlay an interactive value-range filter. `orientation` is
# "v"/"h"; `reverse` flags a reversed bar (high value at the low-position end).
# A diverging scale (scale_*_gradient2()) also reports `midpoint` + `diverging`,
# so a host can centre a value-range filter (visualMap) on the neutral value.
.colorbar_meta <- function(cl, revb, orientation) {
  desc <- list(
    aesthetic = "color",
    lo = as.numeric(cl$range[1]),
    hi = as.numeric(cl$range[2]),
    orientation = orientation,
    reverse = isTRUE(revb)
  )
  if (!is.null(cl$midpoint)) {
    desc$diverging <- TRUE
    desc$midpoint <- as.numeric(cl$midpoint)
  }
  list(list(colorbar = desc))
}

# --- colour bar drawers -----------------------------------------------------
# A colour bar (`guide_colourbar()`) and a stepped one (`guide_coloursteps()`)
# each have one drawer for both orientations: `horizontal` FALSE for a legend
# beside the panels (the bar runs up, its labels beside it), TRUE for one
# above or below them (the bar runs right, its labels in a row of their own).
# Along the bar: a vertical bar keeps half a text line of room at each end
# (`.bar_end_pad_mm()`) for the labels centred on its ends; a horizontal
# one justifies its end labels inward (a smooth bar) or lets them overhang
# into room of their own (a stepped bar, `.steps_h_geom()`). Across it: the
# thickness is `barwidth` on a vertical bar and `barheight` on a horizontal
# one, and `label.position` puts the labels before the bar (`"left"` of a
# vertical one, `"top"` of a horizontal one) or after it (the default), the
# break ticks on the labels' side.

# Whether colour bar `cl`'s labels sit before the bar across its axis.
.bar_labels_before <- function(cl, horizontal) {
  identical(cl$bar_label_pos, if (horizontal) "top" else "left")
}

# Push a colour bar's frame: its title band (when `m$show_title`, `th` mm
# tall, spanning every column) and its tracks. A vertical bar's are its end
# pads around the bar, one column holding bar and labels; a horizontal
# bar's are the bar row (`thick` mm) and the label row, ordered by
# `before`, in columns `widths` (the bar's column is the middle one of
# three). Returns the scene and the cells of the bar and of the labels
# (`row`, `col`).
.push_bar_frame <- function(
  scene,
  name,
  m,
  rt,
  th,
  horizontal,
  before = FALSE,
  thick = NULL,
  widths = vellum::vl_unit(1, "null")
) {
  title <- if (m$show_title) vellum::vl_unit(th, "mm")
  off <- if (m$show_title) 1L else 0L
  if (horizontal) {
    bar <- vellum::vl_unit(thick, "mm")
    lab <- vellum::vl_unit(
      m$text_h + .lab_gap(m, before, horizontal = TRUE),
      "mm"
    )
    heights <- if (before) {
      .c_units(title, lab, bar)
    } else {
      .c_units(title, bar, lab)
    }
    bar_row <- off + if (before) 2L else 1L
    lab_row <- off + if (before) 1L else 2L
  } else {
    pad <- vellum::vl_unit(.bar_end_pad_mm(m), "mm")
    heights <- .c_units(title, pad, vellum::vl_unit(1, "null"), pad)
    bar_row <- off + 2L
    lab_row <- bar_row
  }
  nc <- length(widths)
  col <- if (nc == 3L) 2L else 1L
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      layout = vellum::vl_grid_layout(heights = heights, widths = widths)
    )
  )
  if (m$show_title) {
    scene <- vellum::vl_push(
      scene,
      if (nc > 1L) {
        vellum::vl_viewport(row = 1, col = 1, colspan = nc)
      } else {
        vellum::vl_viewport(row = 1, col = 1)
      }
    )
    scene <- .draw_guide_title(scene, name, rt)
    scene <- vellum::vl_pop(scene)
  }
  list(
    scene = scene,
    bar = c(row = bar_row, col = col),
    lab = c(row = lab_row, col = col)
  )
}

# The across geometry of a vertical colour bar (mm from its cell's left):
# its left edge `x0` past the labels when they sit `before` it (`lw` mm
# wide), the labels' anchor `lab_x` and justification `lab_just`.
.vbar_across <- function(m, bw, before, lw) {
  gap <- .lab_gap(m, before)
  x0 <- m$pad + if (before) lw + gap else 0
  list(
    x0 = x0,
    lab_x = if (before) x0 - gap else x0 + bw + gap,
    lab_just = c(if (before) "right" else "left", "centre")
  )
}

# A break tick at `frac` along a colour bar, reaching in from the bar's
# labels' edge: on a vertical bar from its edge at `x0` (labels `before`)
# or `x0 + bw` (mm); on a horizontal one from its top or bottom edge.
.bar_tick_grob <- function(frac, horizontal, before, tick_col, x0 = 0, bw = 0) {
  gp <- vellum::vl_gpar(col = tick_col, lwd = 0.8)
  if (horizontal) {
    edge <- vellum::vl_unit(if (before) 1 else 0, "npc")
    inner <- if (before) {
      vellum::vl_unit(1, "npc") - vellum::vl_unit(.LEGEND_TICK_MM, "mm")
    } else {
      vellum::vl_unit(.LEGEND_TICK_MM, "mm")
    }
    return(vellum::vl_segments_grob(
      vellum::vl_unit(frac, "npc"),
      edge,
      vellum::vl_unit(frac, "npc"),
      inner,
      gp = gp
    ))
  }
  tx <- if (before) {
    c(x0, x0 + .LEGEND_TICK_MM)
  } else {
    c(x0 + bw - .LEGEND_TICK_MM, x0 + bw)
  }
  vellum::vl_segments_grob(
    vellum::vl_unit(tx[1], "mm"),
    vellum::vl_unit(frac, "npc"),
    vellum::vl_unit(tx[2], "mm"),
    vellum::vl_unit(frac, "npc"),
    gp = gp
  )
}

# A smooth colour bar (`guide_colourbar()`): one gradient fill, the breaks
# ticked and labelled along it.
.draw_guide_continuous <- function(scene, g, m, rt, txt, th, horizontal) {
  cl <- g$sc
  ticks_on <- cl$bar_ticks %||% TRUE
  tick_col <- cl$bar_ticks_colour %||% "white"
  before <- .bar_labels_before(cl, horizontal)
  thick <- (if (horizontal) cl$bar_height else cl$bar_width) %||% m$bar_w
  fr <- .push_bar_frame(scene, cl$name, m, rt, th, horizontal, before, thick)
  scene <- fr$scene
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(row = fr$bar[["row"]], col = fr$bar[["col"]])
  )
  # guide_legend(reverse = TRUE) flips a continuous bar by reversing the
  # gradient and mirroring every value position, keeping each value paired
  # with its label.
  revb <- isTRUE(cl$reverse_bar)
  pal <- if (revb) rev(cl$pal256) else cl$pal256
  fracs <- scales::rescale(cl$legend_breaks, from = cl$range)
  if (revb) {
    fracs <- 1 - fracs
  }
  gp_bar <- function(grad) {
    vellum::vl_gpar(
      fill = grad,
      col = .geom_paint("grey50", "neutral"),
      lwd = 0.5
    )
  }
  if (horizontal) {
    bar <- vellum::vl_rect_grob(
      x = vellum::vl_unit(0.5, "npc"),
      y = vellum::vl_unit(0.5, "npc"),
      width = vellum::vl_unit(1, "npc"),
      height = vellum::vl_unit(1, "npc"),
      gp = gp_bar(vellum::vl_linear_gradient(
        pal,
        x1 = 0,
        y1 = 0,
        x2 = 1,
        y2 = 0
      ))
    )
  } else {
    lw <- if (before) .mm_tw(cl$legend_labels, m$text_fs, m$text_el) else 0
    ac <- .vbar_across(m, thick, before, lw)
    bar <- vellum::vl_rect_grob(
      x = vellum::vl_unit(ac$x0 + thick / 2, "mm"),
      y = vellum::vl_unit(0.5, "npc"),
      width = vellum::vl_unit(thick, "mm"),
      height = vellum::vl_unit(1, "npc"),
      gp = gp_bar(vellum::vl_linear_gradient(
        pal,
        x1 = 0,
        y1 = 0,
        x2 = 0,
        y2 = 1
      ))
    )
  }
  # Carry the colorbar descriptor so a host can overlay an interactive value
  # filter; it surfaces (with the bar's device-px bbox) via vl_scene_model().
  bar@meta <- .colorbar_meta(cl, revb, if (horizontal) "h" else "v")
  scene <- vellum::vl_draw(scene, bar)
  if (!horizontal) {
    # each break's tick and its label, beside the bar in its cell
    for (i in seq_along(cl$legend_breaks)) {
      if (ticks_on) {
        scene <- vellum::vl_draw(
          scene,
          .bar_tick_grob(fracs[i], FALSE, before, tick_col, ac$x0, thick)
        )
      }
      scene <- vellum::vl_draw(
        scene,
        vellum::vl_text_grob(
          cl$legend_labels[i],
          x = vellum::vl_unit(ac$lab_x, "mm"),
          y = vellum::vl_unit(fracs[i], "npc"),
          just = ac$lab_just,
          gp = txt
        )
      )
    }
    scene <- vellum::vl_pop(scene)
    return(vellum::vl_pop(scene))
  }
  if (ticks_on) {
    for (frac in fracs) {
      scene <- vellum::vl_draw(
        scene,
        .bar_tick_grob(frac, TRUE, before, tick_col)
      )
    }
  }
  scene <- vellum::vl_pop(scene)
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(row = fr$lab[["row"]], col = fr$lab[["col"]])
  )
  for (i in seq_along(cl$legend_breaks)) {
    frac <- fracs[i]
    # Justify the end labels inward so they never spill past the bar ends.
    hjust <- if (frac <= 0.01) {
      "left"
    } else if (frac >= 0.99) {
      "right"
    } else {
      "centre"
    }
    scene <- vellum::vl_draw(
      scene,
      vellum::vl_text_grob(
        cl$legend_labels[i],
        x = vellum::vl_unit(frac, "npc"),
        y = .hbar_lab_y(m, before),
        just = c(hjust, "centre"),
        gp = txt
      )
    )
  }
  scene <- vellum::vl_pop(scene)
  vellum::vl_pop(scene)
}

# A stepped (segmented) colour bar for a binned scale under
# guide_coloursteps(): N equal segments in the bin colours, the N+1 bin
# boundaries labelled at the segment edges (ticks default off). A
# horizontal bar's end labels, centred on the bar ends, overhang them into
# columns of their own (`.steps_h_geom()`), which its title spans.
.draw_guide_steps <- function(scene, g, m, rt, txt, th, horizontal) {
  cl <- g$sc
  revb <- isTRUE(cl$reverse_bar)
  cols <- if (revb) rev(cl$colors) else cl$colors
  n <- length(cols)
  ticks_on <- cl$bar_ticks %||% FALSE
  tick_col <- cl$bar_ticks_colour %||% "white"
  before <- .bar_labels_before(cl, horizontal)
  thick <- (if (horizontal) cl$bar_height else cl$bar_width) %||% m$bar_w
  if (horizontal) {
    geo <- .steps_h_geom(g, m)
    blabs <- geo$labs
    shown <- geo$show
    # [ left overhang | bar | right overhang ]
    widths <- .c_units(
      vellum::vl_unit(geo$over_l, "mm"),
      vellum::vl_unit(1, "null"),
      vellum::vl_unit(geo$over_r, "mm")
    )
  } else {
    sl <- .steps_labels(cl, revb)
    blabs <- sl$labs
    shown <- sl$shown
    widths <- vellum::vl_unit(1, "null")
  }
  fr <- .push_bar_frame(
    scene,
    cl$name,
    m,
    rt,
    th,
    horizontal,
    before,
    thick,
    widths
  )
  scene <- fr$scene
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(row = fr$bar[["row"]], col = fr$bar[["col"]])
  )
  segment <- function(i, x, y, width, height) {
    .tag_steps_segment(
      vellum::vl_rect_grob(
        x = x,
        y = y,
        width = width,
        height = height,
        gp = vellum::vl_gpar(
          fill = cols[i],
          col = .geom_paint("grey50", "neutral"),
          lwd = 0.5
        )
      ),
      g,
      if (revb) n + 1L - i else i,
      rt
    )
  }
  if (horizontal) {
    for (i in seq_len(n)) {
      scene <- vellum::vl_draw(
        scene,
        segment(
          i,
          vellum::vl_unit((i - 0.5) / n, "npc"),
          vellum::vl_unit(0.5, "npc"),
          vellum::vl_unit(1 / n, "npc"),
          vellum::vl_unit(1, "npc")
        )
      )
      if (ticks_on && i < n) {
        scene <- vellum::vl_draw(
          scene,
          .bar_tick_grob(i / n, TRUE, before, tick_col)
        )
      }
    }
    scene <- vellum::vl_pop(scene)
    scene <- vellum::vl_push(
      scene,
      vellum::vl_viewport(row = fr$lab[["row"]], col = fr$lab[["col"]])
    )
    for (j in 0:n) {
      if (!isTRUE(shown[j + 1L])) {
        next
      }
      scene <- vellum::vl_draw(
        scene,
        vellum::vl_text_grob(
          blabs[[j + 1L]],
          x = vellum::vl_unit(j / n, "npc"),
          y = .hbar_lab_y(m, before),
          just = c("centre", "centre"),
          gp = txt
        )
      )
    }
    scene <- vellum::vl_pop(scene)
    return(vellum::vl_pop(scene))
  }
  lw <- if (before) {
    .mm_tw(.steps_drawn_labels(cl), m$text_fs, m$text_el)
  } else {
    0
  }
  ac <- .vbar_across(m, thick, before, lw)
  for (i in seq_len(n)) {
    scene <- vellum::vl_draw(
      scene,
      segment(
        i,
        vellum::vl_unit(ac$x0 + thick / 2, "mm"),
        vellum::vl_unit((i - 0.5) / n, "npc"),
        vellum::vl_unit(thick, "mm"),
        vellum::vl_unit(1 / n, "npc")
      )
    )
  }
  for (j in 0:n) {
    frac <- j / n
    if (ticks_on && j > 0L && j < n) {
      scene <- vellum::vl_draw(
        scene,
        .bar_tick_grob(frac, FALSE, before, tick_col, ac$x0, thick)
      )
    }
    if (!shown[j + 1L]) {
      next
    }
    scene <- vellum::vl_draw(
      scene,
      vellum::vl_text_grob(
        blabs[[j + 1L]],
        x = vellum::vl_unit(ac$lab_x, "mm"),
        y = vellum::vl_unit(frac, "npc"),
        just = ac$lab_just,
        gp = txt
      )
    )
  }
  scene <- vellum::vl_pop(scene)
  vellum::vl_pop(scene)
}

# A proportional-symbol ("nested circle") size legend: the size keys drawn as
# concentric, bottom-aligned hollow circles with a leader from each circle's top
# to its label. Compact -- one big-circle's height rather than a stacked row per
# break -- and reads size directly. Drawn for a vertical legend; a horizontal one
# falls back to the stacked size keys.
.draw_guide_bubbles_v <- function(scene, g, m, rt, txt, th) {
  cl <- g$sc
  sizes <- cl$legend_sizes # radii, mm
  labs <- cl$legend_labels
  n <- length(sizes)
  bigr <- max(sizes)
  h <- 2 * bigr + m$text_h # bubble-area height (mm)
  xc <- m$pad + bigr # circle centre x (mm)
  label_x <- m$pad + 2 * bigr + m$lab_gap # label column x (mm)
  heights <- .c_units(
    if (m$show_title) vellum::vl_unit(th, "mm"),
    vellum::vl_unit(h, "mm")
  )
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      layout = vellum::vl_grid_layout(
        heights = heights,
        widths = vellum::vl_unit(1, "null")
      )
    )
  )
  row_bub <- if (m$show_title) 2L else 1L
  if (m$show_title) {
    scene <- vellum::vl_push(scene, vellum::vl_viewport(row = 1, col = 1))
    scene <- .draw_guide_title(scene, cl$name, rt)
    scene <- vellum::vl_pop(scene)
  }
  scene <- vellum::vl_push(scene, vellum::vl_viewport(row = row_bub, col = 1))
  # Circles bottom-aligned (centre at radius above the baseline), largest first so
  # the smaller outlines stay visible on top.
  for (i in order(sizes, decreasing = TRUE)) {
    scene <- vellum::vl_draw(
      scene,
      vellum::vl_points_grob(
        vellum::vl_unit(xc, "mm"),
        vellum::vl_unit(sizes[i] / h, "npc"),
        size = vellum::vl_unit(sizes[i], "mm"),
        shape = "circle",
        gp = vellum::vl_gpar(fill = NA, col = .geom_paint("grey35"), lwd = 0.7)
      )
    )
  }
  # A leader from each circle's top edge out to its label.
  for (i in seq_len(n)) {
    top <- 2 * sizes[i] / h
    scene <- vellum::vl_draw(
      scene,
      vellum::vl_segments_grob(
        vellum::vl_unit(xc, "mm"),
        vellum::vl_unit(top, "npc"),
        vellum::vl_unit(label_x - m$lab_gap / 2, "mm"),
        vellum::vl_unit(top, "npc"),
        gp = vellum::vl_gpar(col = .geom_paint("grey70", "neutral"), lwd = 0.4)
      )
    )
    scene <- vellum::vl_draw(
      scene,
      vellum::vl_text_grob(
        labs[i],
        x = vellum::vl_unit(label_x, "mm"),
        y = vellum::vl_unit(top, "npc"),
        just = c("left", "centre"),
        gp = txt
      )
    )
  }
  scene <- vellum::vl_pop(scene)
  vellum::vl_pop(scene)
}

# --- horizontal guide drawers (top/bottom legend) ---------------------------

# Draw a horizontal guide into the current viewport (its exact measured mm width).
.draw_guide_h <- function(scene, g, m, rt) {
  # Reserve the title band only when this guide has a name (see .guide_height_mm).
  m$show_title <- isTRUE(m$show_title) && !is.null(g$sc$name)
  txt <- .el_gpar_text(rt[["legend.text"]])
  th <- if (m$show_title) m$title_h + m$title_gap else 0
  if (isTRUE(g$sc$bins)) {
    return(.draw_guide_bins_h(scene, g, m, rt))
  }
  if (g$kind == "color_continuous") {
    return(.draw_guide_continuous(scene, g, m, rt, txt, th, TRUE))
  }
  if (g$kind == "color_steps") {
    return(.draw_guide_steps(scene, g, m, rt, txt, th, TRUE))
  }
  if (g$kind == "color_bivariate") {
    return(.draw_guide_bivariate(scene, g, m, rt))
  }
  labs <- .guide_labels(g)
  k <- length(labs)
  key_d <- .guide_key_w(g, m)
  # per-key cell width: key + gap + label + trailing spacer
  cellw <- key_d +
    m$lab_gap +
    vapply(labs, .mm_tw, 0, fs = m$text_fs, el = m$text_el) +
    m$spacing
  heights <- .c_units(
    if (m$show_title) vellum::vl_unit(th, "mm"),
    vellum::vl_unit(1, "null")
  )
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      layout = vellum::vl_grid_layout(
        heights = heights,
        widths = vellum::vl_unit(1, "null")
      )
    )
  )
  key_row <- if (m$show_title) 2L else 1L
  if (m$show_title) {
    scene <- vellum::vl_push(scene, vellum::vl_viewport(row = 1, col = 1))
    scene <- .draw_guide_title(scene, g$sc$name, rt)
    scene <- vellum::vl_pop(scene)
  }
  # keys split into rows (`.legend_fit()`): aligned key columns
  kg <- .key_grid(k, g, horizontal = TRUE)
  if (kg$nr > 1L) {
    cellw <- .key_cell_cols(g, m)
  }
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      row = key_row,
      col = 1,
      layout = vellum::vl_grid_layout(
        widths = vellum::vl_unit(cellw, "mm"),
        heights = vellum::vl_unit(rep(1, kg$nr), "null")
      )
    )
  )
  for (i in seq_len(k)) {
    scene <- vellum::vl_push(
      scene,
      vellum::vl_viewport(row = kg$row[i], col = kg$col[i])
    )
    scene <- vellum::vl_push(
      scene,
      vellum::vl_viewport(
        x = vellum::vl_unit(key_d / 2, "mm"),
        width = vellum::vl_unit(key_d, "mm")
      )
    )
    scene <- .draw_key(scene, g, i, m, rt, labs[i])
    scene <- vellum::vl_pop(scene)
    scene <- vellum::vl_draw(
      scene,
      vellum::vl_text_grob(
        labs[i],
        x = vellum::vl_unit(key_d + m$lab_gap, "mm"),
        y = vellum::vl_unit(0.5, "npc"),
        just = c("left", "centre"),
        gp = txt
      )
    )
    scene <- vellum::vl_pop(scene)
  }
  scene <- vellum::vl_pop(scene)
  vellum::vl_pop(scene)
}

# --- legend assembly --------------------------------------------------------

# Draw guide `g` into its cell of a legend box of direction `orient`, in the
# guide's own direction (`g$dir`, `.guide_direction()`). A guide laid out
# across the box (a vertical guide in a row of guides, a horizontal one in a
# column) draws in a block of its own measured size at the cell's top left,
# where ggplot2's default `legend.box.just` puts it; one along the box fills
# its cell, as the box sized it. With `legend.box.just` set (`m$box_just`)
# every guide draws in a block of its own size, justified across the box by
# it: up or down in a row, left or right in a column.
.draw_guide_cell <- function(scene, g, m, rt, orient) {
  box_h <- identical(orient, "horizontal")
  horiz <- if (is.null(g$dir)) box_h else .guide_horizontal(g)
  drawer <- if (horiz) .draw_guide_h else .draw_guide_v
  just <- m$box_just
  if (horiz == box_h && is.null(just)) {
    return(drawer(scene, g, m, rt))
  }
  vp <- if (box_h) {
    h <- .guide_h_mm(g, m)
    jy <- just[2] %||% 1
    vellum::vl_viewport(
      y = vellum::vl_unit(jy, "npc") + vellum::vl_unit((0.5 - jy) * h, "mm"),
      height = vellum::vl_unit(h, "mm")
    )
  } else {
    w <- .guide_w_mm(g, m)
    jx <- just[1] %||% 0
    vellum::vl_viewport(
      x = vellum::vl_unit(jx, "npc") + vellum::vl_unit((0.5 - jx) * w, "mm"),
      width = vellum::vl_unit(w, "mm")
    )
  }
  scene <- vellum::vl_push(scene, vp)
  scene <- drawer(scene, g, m, rt)
  vellum::vl_pop(scene)
}

# Justify a legend block of `size_mm` along one axis ("x" / "y") of the current
# cell: `just` 0 is the left / bottom edge, 1 the right / top, 0.5 (the
# default, and what every legend area uses) centred -- which pushes nothing:
# a centred legend draws in the cell itself. Otherwise a three-track grid (the
# slack split `just : 1 - just` around the block) leaves the cursor in a cell
# exactly `size_mm` long. Undo with `.pop_justified()`.
.push_justified <- function(scene, size_mm, just, axis) {
  if (isTRUE(all.equal(just, 0.5))) {
    return(scene)
  }
  # rows run top to bottom, so on y the slack before the block is `1 - just`
  before <- if (axis == "x") just else 1 - just
  tracks <- c(
    vellum::vl_unit(before, "null"),
    vellum::vl_unit(size_mm, "mm"),
    vellum::vl_unit(1 - before, "null")
  )
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      layout = if (axis == "x") {
        vellum::vl_grid_layout(widths = tracks)
      } else {
        vellum::vl_grid_layout(heights = tracks)
      }
    )
  )
  vellum::vl_push(
    scene,
    vellum::vl_viewport(
      row = if (axis == "x") 1L else 2L,
      col = if (axis == "x") 2L else 1L
    )
  )
}
.pop_justified <- function(scene, just) {
  if (isTRUE(all.equal(just, 0.5))) {
    return(scene)
  }
  vellum::vl_pop(vellum::vl_pop(scene))
}
# Draw a packed legend (`pack`, `.legend_pack()`) in the legend cell. A
# vertical (left/right) legend stacks each column's guides top-to-bottom in
# a mm-height block justified in its column; a horizontal (top/bottom)
# legend lays each row's guides left-to-right in a mm-width block justified
# along the row. The packing is the plan's: the drawer measures nothing
# and arranges the guides as their track was sized. The viewport
# is `name`, scoped by the plot's composition cell or inset (`scope`, "cell-2"
# -> "cell-2-legend"); a figure-level legend passes its composition's
# scope ("legend" at the top level, "comp-2-legend" nested).
.draw_legends <- function(
  scene,
  cell,
  pack,
  rt,
  name = "legend",
  just = 0.5,
  shift_mm = 0,
  shift_x_mm = 0,
  scope = .plot_scope()
) {
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      row = cell$row,
      col = cell$col,
      rowspan = cell$rowspan %||% 1,
      colspan = cell$colspan %||% 1,
      name = .scope_name(scope, name)
    )
  )
  shifted <- shift_mm != 0 || shift_x_mm != 0
  if (shifted) {
    # (the legend moved down by `shift_mm` and right by `shift_x_mm`: its
    # viewport keeps its name, the one the lint and the widget read)
    scene <- vellum::vl_push(
      scene,
      vellum::vl_viewport(
        x = vellum::vl_unit(0.5, "npc") + vellum::vl_unit(shift_x_mm, "mm"),
        y = vellum::vl_unit(0.5, "npc") - vellum::vl_unit(shift_mm, "mm")
      )
    )
  }
  lb <- rt[["legend.background"]]
  if (!.is_blank(lb)) {
    scene <- vellum::vl_draw(
      scene,
      vellum::vl_rect_grob(gp = .el_gpar_rect(lb), sketch = .el_sketch(lb, 11L))
    )
  }
  m <- pack$m
  guides <- pack$guides
  n <- length(guides)
  if (!n) {
    if (shifted) {
      scene <- vellum::vl_pop(scene)
    }
    return(vellum::vl_pop(scene))
  }
  # Inset the content block by `legend.margin` (t, r, b, l) via a margin grid, so
  # everything below draws inside the middle (2, 2) cell.
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      layout = vellum::vl_grid_layout(
        widths = c(
          vellum::vl_unit(m$margin[4], "mm"),
          vellum::vl_unit(1, "null"),
          vellum::vl_unit(m$margin[2], "mm")
        ),
        heights = c(
          vellum::vl_unit(m$margin[1], "mm"),
          vellum::vl_unit(1, "null"),
          vellum::vl_unit(m$margin[3], "mm")
        )
      )
    )
  )
  scene <- vellum::vl_push(scene, vellum::vl_viewport(row = 2, col = 2))
  # A box stacked across its place (`theme(legend.box = )`: a row of guides
  # beside the panels, a column above or below them) is one block of its
  # own size, justified along the place by `just`; inside it the guides
  # fill the block.
  across <- !identical(pack$orient, pack$side_orient %||% pack$orient)
  if (across) {
    ax <- if (identical(pack$side_orient, "horizontal")) "x" else "y"
    size <- if (ax == "x") {
      pack$width - m$margin[2] - m$margin[4]
    } else {
      pack$height - m$margin[1] - m$margin[3]
    }
    block_just <- just
    scene <- .push_justified(scene, size, block_just, ax)
    scene <- vellum::vl_push(
      scene,
      if (ax == "x") {
        vellum::vl_viewport(width = vellum::vl_unit(size, "mm"))
      } else {
        vellum::vl_viewport(height = vellum::vl_unit(size, "mm"))
      }
    )
    just <- 0.5
  }
  if (identical(pack$orient, "horizontal")) {
    # one row of guides, left to right in a block justified along the row
    draw_row <- function(scene, idx) {
      gs <- guides[idx]
      ws <- pack$stacks[idx]
      total <- sum(ws) + (length(gs) - 1) * m$spacing
      scene <- .push_justified(scene, total, just, "x")
      scene <- vellum::vl_push(
        scene,
        vellum::vl_viewport(
          x = vellum::vl_unit(0.5, "npc"),
          width = vellum::vl_unit(total, "mm"),
          height = vellum::vl_unit(1, "npc"),
          layout = vellum::vl_grid_layout(
            widths = .interleave_mm(ws, m$spacing),
            heights = vellum::vl_unit(1, "null")
          )
        )
      )
      for (i in seq_along(gs)) {
        scene <- vellum::vl_push(
          scene,
          vellum::vl_viewport(row = 1, col = 2L * i - 1L)
        )
        scene <- .draw_guide_cell(scene, gs[[i]], m, rt, "horizontal")
        scene <- vellum::vl_pop(scene)
      }
      scene <- vellum::vl_pop(scene)
      .pop_justified(scene, just)
    }
    # Guides that overrun the width the legend has wrap into rows, top to
    # bottom, as the plan packed them.
    rows <- pack$groups
    if (length(rows) == 1L) {
      scene <- draw_row(scene, rows[[1]])
    } else {
      hs <- pack$sizes
      scene <- vellum::vl_push(
        scene,
        vellum::vl_viewport(
          layout = vellum::vl_grid_layout(
            widths = vellum::vl_unit(1, "null"),
            heights = .interleave_mm(hs, m$spacing)
          )
        )
      )
      for (r in seq_along(rows)) {
        scene <- vellum::vl_push(
          scene,
          vellum::vl_viewport(row = 2L * r - 1L, col = 1)
        )
        scene <- draw_row(scene, rows[[r]])
        scene <- vellum::vl_pop(scene)
      }
      scene <- vellum::vl_pop(scene)
    }
  } else {
    # The guides packed into as many columns as it took to fit the height
    # the legend has, so a tall stack wraps sideways instead of spilling off
    # the top and bottom of the page (#80).
    cols <- pack$groups
    ncol <- length(cols)
    colw <- pack$sizes
    scene <- vellum::vl_push(
      scene,
      vellum::vl_viewport(
        layout = vellum::vl_grid_layout(
          widths = .interleave_mm(colw, m$spacing),
          heights = vellum::vl_unit(1, "null")
        )
      )
    )
    for (c in seq_len(ncol)) {
      idx <- cols[[c]]
      hs <- pack$stacks[idx]
      total <- sum(hs) + (length(idx) - 1L) * m$spacing
      scene <- vellum::vl_push(
        scene,
        vellum::vl_viewport(row = 1, col = 2L * c - 1L)
      )
      scene <- .push_justified(scene, total, just, "y")
      scene <- vellum::vl_push(
        scene,
        vellum::vl_viewport(
          y = vellum::vl_unit(0.5, "npc"),
          width = vellum::vl_unit(1, "npc"),
          height = vellum::vl_unit(total, "mm"),
          layout = vellum::vl_grid_layout(
            heights = .interleave_mm(hs, m$spacing),
            widths = vellum::vl_unit(1, "null")
          )
        )
      )
      for (i in seq_along(idx)) {
        scene <- vellum::vl_push(
          scene,
          vellum::vl_viewport(row = 2L * i - 1L, col = 1)
        )
        scene <- .draw_guide_cell(scene, guides[[idx[i]]], m, rt, "vertical")
        scene <- vellum::vl_pop(scene)
      }
      scene <- vellum::vl_pop(scene) # this column's stack
      scene <- .pop_justified(scene, just)
      scene <- vellum::vl_pop(scene) # this column's cell
    }
    scene <- vellum::vl_pop(scene) # columns grid
  }
  if (across) {
    scene <- .pop_justified(vellum::vl_pop(scene), block_just)
  }
  scene <- vellum::vl_pop(scene) # content (2, 2) cell
  scene <- vellum::vl_pop(scene) # margin grid
  if (shifted) {
    scene <- vellum::vl_pop(scene) # the shifted block
  }
  vellum::vl_pop(scene) # legend cell
}
