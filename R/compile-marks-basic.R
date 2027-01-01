#' @include classes.R
NULL

# Mark emitters: basic marks (point, line, rule, bar, area/step, smooth).

.emit_point <- function(scene, L, scales) {
  n <- L$n
  if (
    isTRUE(L$stat_params$auto) && n > .DATASHADE_AUTO && .can_datashade(scales)
  ) {
    return(.emit_datashade(scene, L, scales))
  }
  sk <- .mark_sketch(L, scales)
  xn <- rep_len(scales$x$map(L$values$x), n)
  yn <- rep_len(scales$y$map(L$values$y), n)
  # A dodge runs along the category axis: y beside horizontal bars and box
  # plots (`.dodge_axis()`). The positions are swapped so the steps
  # below read it as x, and swapped back after.
  hz <- L$position %in%
    c("dodge", "dodge2", "jitterdodge") &&
    identical(.dodge_axis(L), "y")
  if (hz) {
    xy <- list(yn, xn)
    xn <- xy[[1]]
    yn <- xy[[2]]
  }
  # Only jitter and sina read the band; finding it sorts every distinct x, a
  # noticeable share of a large scatter's compile, so other points skip it.
  band_x <- if (L$position %in% c("jitter", "jitterdodge", "sina")) {
    scales[[if (hz) "y" else "x"]]$band_width %||% .resolution(xn)
  }
  # jitterdodge first offsets each element into its group's dodged slot, then
  # jitters it. As in ggplot2, the default jitter is 40% of the resolution
  # divided by (the most groups at any x of the whole layer + 2), and none
  # vertically.
  jd <- identical(L$position, "jitterdodge")
  if (jd) {
    grp <- .group_key(L)
    dw <- L$stat_params$dodge_width %||% 0.75
    nd <- L$dodge_n %||% 1L
    if (!is.null(grp)) {
      d <- .dodge_offsets(xn, grp, dw * band_x)
      xn <- xn + d$offset
      nd <- L$dodge_n %||% max(1 / d$share)
    }
  } else if (L$position %in% c("dodge", "dodge2") && !is.null(.dodge_span(L))) {
    # a point dodges only across a given `width`; with none it stays put, as
    # in ggplot2. dodge2 gives every row its own slot.
    xn <- xn +
      if (identical(L$position, "dodge2")) {
        .dodge2_layer(L, xn, .dodge_span(L))$offset
      } else {
        .dodge_offsets(
          xn,
          .group_key(L),
          .dodge_span(L),
          preserve = .dodge_preserve(L),
          n_single = L$dodge_n
        )$offset
      }
  }
  if (L$position %in% c("jitter", "jitterdodge")) {
    ax <- L$stat_params$jitter_width %||%
      (0.4 * band_x / (if (jd) nd + 2 else 1))
    ay <- L$stat_params$jitter_height %||%
      (if (jd) 0 else 0.4 * .resolution(yn))
    jit <- .with_seed(
      L$stat_params$seed,
      list(
        x = stats::runif(n, -ax, ax),
        y = stats::runif(n, -ay, ay)
      )
    )
    xn <- xn + jit$x
    yn <- yn + jit$y
  }
  if (hz) {
    xy <- list(yn, xn)
    xn <- xy[[1]]
    yn <- xy[[2]]
  }
  # Sina: spread each category's points along x by a quasirandom offset scaled to
  # the local y-density, so the point cloud traces the violin's shape (ggforce's
  # geom_sina). Dense y regions spread wide, sparse ones stay narrow.
  if (identical(L$position, "sina")) {
    grp_x <- as.character(rep_len(L$values$x, n))
    maxw <- (L$stat_params$sina_width %||% 0.8) * band_x / 2
    dens <- numeric(n)
    for (lev in unique(grp_x)) {
      sel <- which(grp_x == lev)
      yy <- yn[sel]
      fin <- is.finite(yy)
      # density()/range() error on NA, so estimate on the finite y only and give
      # a non-finite point no offset (it will be dropped downstream anyway).
      if (sum(fin) > 1L && diff(range(yy[fin])) > 0) {
        d <- stats::density(yy[fin])
        w <- stats::approx(d$x, d$y, xout = yy, rule = 2)$y
        w[!is.finite(w)] <- 0
        dens[sel] <- w / max(w[fin])
      } else {
        dens[sel] <- 0
      }
    }
    off <- .with_seed(L$stat_params$seed, stats::runif(n, -1, 1)) * dens * maxw
    xn <- xn + off
  }
  col <- rep_len(.aes_colour(L, scales, "black"), n)
  fillv <- col
  # A dot plot's dots are filled marks: `fill` fills and a `color` given with
  # it outlines them; a lone `color` still paints the whole dot.
  if (identical(L$stat, "dotplot")) {
    fo <- .fill_and_outline(L, scales, "black", n)
    fillv <- fo$fill
    # a hollow dot (`fill = NA`) with no `color` keeps the default ink as its
    # outline, as ggplot2's
    hollow <- is.null(L$values$fill) && .is_na_constant(L$params$fill)
    col <- ifelse(is.na(fo$col), if (hollow) col else fillv, fo$col)
  }
  size <- rep_len(.aes_size(L, scales, 1), n)
  dots <- if (identical(L$stat, "dotplot")) .dot_stack(L, scales, n)
  if (!is.null(dots)) {
    size <- dots$r
  }
  shape <- rep_len(.aes_shape(L, scales, "circle"), n)
  alpha <- rep_len(.aes_alpha(L, scales, NA_real_), n)
  # Open shapes draw only their outline in the point colour; bordered ones
  # (ggplot2's 21-25) fill with `fill` inside it, unfilled without one.
  sp <- .shape_parts(shape)
  if (any(sp$style != "solid")) {
    bfill <- if (!is.null(L$values$fill) && !is.null(scales$fill)) {
      scales$fill$map(L$values$fill)
    } else {
      .plain_fill_param(L) %||% NA_character_
    }
    fillv <- .shape_fill(sp$style, fillv, bfill)
    # a bordered shape's outline is `color` alone (black by default), never
    # the `fill` it surrounds
    hit <- sp$style == "filled"
    if (any(hit)) {
      bcol <- .aes_colour(L, scales, "black", fill_fallback = FALSE)
      col[hit] <- rep_len(bcol, n)[hit]
    }
    # pch 15-18 have no outline, pch 20 is 2/3 the size of 19 and
    # the triangles, diamonds, bordered square, plus and cross take R's sizes,
    # as in ggplot2
    col <- .shape_col(sp$style, col)
    size <- size * .shape_size_factor(sp$style, sp$marker)
    shape <- sp$marker
  }

  # A `shape` that is not a built-in marker is an SVG icon (a `d` path or a
  # `.svg` file); those points are drawn as crisp vector `vl_svg_grob()`s, the rest
  # as the usual batched `vl_points_grob()`.
  icons <- .shape_svg(shape)
  dsvg <- icons$d
  # A row whose mapped size is missing (an `NA` under a continuous size scale,
  # or one `oob = "censor"` puts outside the limits) draws no point, as in
  # ggplot2; so does one whose mapped colour is missing (`na.value = NA`),
  # except a dot plot's, whose dots need no colour.
  # `.warn_missing_positions()` reports them.
  sized <- is.finite(size)
  if (!identical(L$stat, "dotplot")) {
    cm <- .colour_missing(L, scales$color, n)
    if (!is.null(cm)) {
      sized <- sized & !cm
    }
  }
  # a missing shape (no `na.value`) draws no point, as in ggplot2
  sized <- sized & !is.na(shape)
  svg_i <- which(!is.na(dsvg) & sized)
  pt_ok <- is.na(dsvg) & sized

  # Colours and opacities ride along per point, so a mapped layer is one grob
  # that paints its rows in order, as ggplot2 does.
  idx <- which(pt_ok) # the built-in markers
  if (length(idx)) {
    # A dot plot's dots take a line type for their outlines, as
    # `geom_dotplot()`'s do; it rides along per dot like the colours.
    lty <- if (!is.null(dots)) .resolve_lty(L, scales, n)
    if (!is.null(lty)) {
      # a missing line type draws no outline, as in ggplot2
      lty[is.na(lty)] <- "blank"
    }
    xy <- .dot_lift(.xy_units(scales, xn[idx], yn[idx]), dots, idx, scales)
    # PROVENANCE: `idx` are the layer rows the grob draws, one per point -- the
    # row-key refinement (DESIGN §4). This is the canonical example; other
    # emitters below should pass `rows = idx` the same way. A composite marker
    # (pch 8, 11) draws several grobs, each keyed to its own rows.
    parts <- .marker_grobs(
      xy$x,
      xy$y,
      size[idx],
      shape[idx],
      sketch = sk,
      gp = vellum::vl_gpar(),
      col = col[idx],
      fill = fillv[idx],
      alpha = alpha[idx],
      lty = if (!is.null(lty)) lty[idx]
    )
    for (part in parts) {
      scene <- .draw(scene, part$grob, rows = idx[part$i])
    }
  }
  # SVG icons: one `vl_svg_grob()` per point. `size` is the icon's longer-side
  # length in mm; the `size` aesthetic scales it, with a factor so a default-size
  # icon is legible rather than point-sized. Icons are drawn unkeyed: a keyed
  # multi-sub-path svg path miscounts between `vl_scene_model()`'s grammar walk and
  # the backend (a vellum-side accounting gap), so per-icon interactivity is not
  # wired yet -- the icons still render on every backend.
  for (i in svg_i) {
    xy <- .dot_lift(.xy_units(scales, xn[i], yn[i]), dots, i, scales)
    # a dot plot's icon is one dot wide, as its circles are
    icon_mm <- if (is.null(dots)) size[i] * .SVG_MARKER_MM else 2 * size[i]
    scene <- .draw(
      scene,
      vellum::vl_svg_grob(
        dsvg[i],
        xy$x,
        xy$y,
        size = vellum::vl_unit(icon_mm, "mm"),
        viewbox = icons$viewbox[[i]],
        gp = vellum::vl_gpar(
          fill = col[i],
          col = col[i],
          alpha = gp_alpha(alpha[i])
        )
      )
    )
  }
  scene
}

# Longer-side length (mm) of a `size = 1` SVG icon marker; the `size` aesthetic
# scales from here. Chosen so a default icon reads as an icon, not a dot.
.SVG_MARKER_MM <- 5

# The dots of a dot plot, laid out as ggplot2's `geom_dotplot()` draws them:
# each dot's diameter is the bin width measured along the binned axis (`x`,
# drawn vertically under `coord_flip()`), so the dots of a bin touch, and each
# dot sits that many diameters above y = 0 as its place in the stack
# (`.stackpos`) says. The panel's own size is known once the layout is solved
# (`scales$panel_mm`), so both come out in millimetres: `r`, the
# radius `vl_points_grob()` draws, and `off`, the offset along the stacking
# axis. ggplot2 sizes the dots from the first bin's width, and so does this.
.dot_stack <- function(L, scales, n) {
  sc <- scales$x
  dia <- abs(sc$map(L$values$xmax[1L]) - sc$map(L$values$xmin[1L]))
  span <- abs(diff(sc$domain))
  pm <- scales$panel_mm %||% .ctx_plot()$layout$panel_mm
  len <- if (is.null(pm)) NA_real_ else pm[[if (.flipped(scales)) "h" else "w"]]
  # with no panel size known, dots are drawn as on a 100 mm panel
  if (!isTRUE(is.finite(len) && len > 0)) {
    len <- 100
  }
  d_mm <- if (isTRUE(is.finite(dia) && span > 0)) dia / span * len else 0
  list(
    r = rep_len(d_mm / 2, n),
    off = d_mm * rep_len(L$values$.stackpos %||% 0.5, n)
  )
}

.emit_line <- function(scene, L, scales) {
  n <- L$n
  if (
    isTRUE(L$stat_params$auto) && n > .DATASHADE_AUTO && .can_datashade(scales)
  ) {
    return(.emit_line_datashade(scene, L, scales))
  }
  xn <- rep_len(scales$x$map(L$values$x), n)
  yn <- rep_len(scales$y$map(L$values$y), n)
  col <- rep_len(.aes_colour(L, scales, "black"), n)
  alpha <- rep_len(.aes_alpha(L, scales, NA_real_), n)
  lty <- .resolve_lty(L, scales, n)
  lwd <- .aes_param(L, "linewidth", 1.5)
  # A mapped `linewidth` draws the group as one tapered `lwd_profile` stroke (or
  # per-segment widths where a profile can't express it, see
  # `.draw_var_width_line()`); a constant one keeps the plain `lines_grob`.
  lwv <- .mapped_linewidth(L, scales, n)
  # A continuous colour varies along a series rather than splitting it: keep it
  # out of the style key and colour the series per segment instead.
  cv <- .continuous_colour(L, scales, n)
  cm <- .colour_missing(L, scales$color, n)
  sk <- .mark_sketch(L, scales)

  gi <- 0L
  for (idx in .series_groups(
    L,
    n,
    list(col = if (is.null(cv)) col, alpha = alpha, lty = lty)
  )) {
    o <- .line_vertex_order(L, idx, xn, yn)
    # Rows at either end of the series whose width or colour is missing are
    # not drawn, as ggplot2 removes them, so the rest of the series is judged
    # without them: a series whose continuous colour holds constant over the
    # rows left is one plain path (as in `.emit_step()`), and the shared
    # stroke takes a row whose colour is not missing.
    known <- rep_len(
      (if (is.null(lwv)) TRUE else is.finite(lwv[o])) &
        !(if (is.null(cm)) FALSE else cm[o]),
      length(o)
    )
    if (!any(known)) {
      gi <- gi + 1L
      next
    }
    kept <- which(known)
    trimmed <- kept[1L] > 1L || kept[length(kept)] < length(o)
    o <- o[kept[1L]:kept[length(kept)]]
    gcv <- .varying_colour(cv, o)
    if (!is.null(lwv) || !is.null(gcv) || any(cm[o])) {
      scene <- .draw_var_width_line(
        scene,
        scales,
        xn[o],
        yn[o],
        if (is.null(lwv)) rep(lwd, length(o)) else lwv[o],
        o,
        .gp_stroke(col, alpha, o[1L], lwd, lty),
        .sketch_bump(sk, gi),
        cv = if (!is.null(gcv)) gcv[o],
        gone = cm[o]
      )
      gi <- gi + 1L
      next
    }
    # a series trimmed to one row has no segment left to draw
    if (trimmed && length(o) < 2L) {
      gi <- gi + 1L
      next
    }
    xy <- .xy_path(scales, xn[o], yn[o])
    scene <- .draw(
      scene,
      vellum::new_vl_lines_grob(
        xy$x,
        xy$y,
        sketch = .sketch_bump(sk, gi),
        gp = .gp_stroke(col, alpha, o[1L], lwd, lty)
      ),
      # PROVENANCE: `o` are the layer rows this polyline draws (x-ordered).
      rows = o
    )
    gi <- gi + 1L
  }
  scene
}

# The rows `idx` of one series of line layer `L` in the order it is drawn: x
# order (y order for a horizontal frequency polygon, `.flips_xy()`), on the
# mapped positions `xn` / `yn`; a path (`sort = FALSE`) in data order.
.line_vertex_order <- function(L, idx, xn, yn) {
  if (isFALSE(L$stat_params$sort)) {
    idx
  } else if (.flips_xy(L)) {
    idx[order(yn[idx])]
  } else {
    idx[order(xn[idx])]
  }
}

# Draw one polyline whose width varies along it: `w` is the width at each
# vertex, `rows` the layer rows those vertices came from.
#
# The default is ONE `vl_lines_grob(lwd_profile = w)`: a single continuous ribbon
# per series whose width tapers linearly between vertices (#165). The engine
# builds the ribbon at render, inside the panel viewport, so the taper tracks the
# laid-out panel. The gpar's `lwd` is set to 1, so the profile IS the width in
# lwd units -- the same units `vl_segments_grob(lwd = )` takes.
#
# The ribbon takes the line type: a dashed or dotted `lty` cuts it into
# tapered dashes, the pattern scaled by the line's mean width, and a blank one
# draws nothing, as vellum draws a profile. A profile is one filled outline in one
# colour, so the series falls back to the per-segment drawing
# (`.draw_var_width_segments()`) when it needs something a profile cannot
# express:
# * a continuous colour (`cv`) -- each segment then takes its own colour;
# * a `sketch` -- vellum refuses sketch + profile (a jittered silhouette is not
#   a hand-drawn line);
# * a missing width -- a profile has no "unknown" value, while the per-segment
#   rule lets a missing width cost only that datum's contribution;
# * a width profile with no positive value (nothing to draw as a ribbon).
.draw_var_width_line <- function(
  scene,
  scales,
  x,
  y,
  w,
  rows,
  gp,
  sketch,
  cv = NULL,
  gone = NULL
) {
  # The vertices before the first and after the last known width (and, given
  # `gone`, colour) are not drawn, as ggplot2 removes them
  # (`.missing_linewidth_rows()` counts them).
  known <- which(is.finite(w) & !(gone %||% FALSE))
  if (!length(known)) {
    return(scene)
  }
  if (known[1L] > 1L || known[length(known)] < length(w)) {
    keep <- seq(known[1L], known[length(known)])
    x <- x[keep]
    y <- y[keep]
    w <- w[keep]
    rows <- rows[keep]
    if (!is.null(cv)) {
      cv <- cv[keep]
    }
  }
  if (length(x) < 2L) {
    return(scene)
  }
  if (!.can_lwd_profile(w, gp, sketch, cv)) {
    return(.draw_var_width_segments(
      scene,
      scales,
      x,
      y,
      w,
      rows,
      gp,
      sketch,
      cv
    ))
  }
  d <- .xy_path_w(scales, x, y, w)
  gp@lwd <- 1
  .draw(
    scene,
    vellum::vl_lines_grob(d$x, d$y, lwd_profile = d$w, gp = gp),
    # PROVENANCE: one ribbon for the series -- every vertex row it passes through.
    rows = rows
  )
}

# Whether a variable-width series can be drawn as one `lwd_profile` ribbon (see
# `.draw_var_width_line()` for why each case falls back to segments).
.can_lwd_profile <- function(w, gp, sketch, cv) {
  is.null(cv) &&
    is.null(sketch) &&
    !anyNA(w) &&
    all(is.finite(w)) &&
    all(w >= 0) &&
    any(w > 0)
}

# The per-segment fallback for `.draw_var_width_line()`. The gpar's own `lwd` is
# overridden per element by `vl_segments_grob(lwd = )`, so it only carries the
# colour / alpha / line type the group shares. `cv`, when given, is a continuous
# colour value at each vertex: each segment then takes the colour of the vertex
# it starts at, as ggplot2's `geom_path()` does, so a line mapped to a
# continuous colour stays one connected path whose colour shifts along it, and
# a segment starting at a vertex whose colour the scale makes `NA` (a missing
# or censored value with `na.value = NA`) is not drawn.
.draw_var_width_segments <- function(
  scene,
  scales,
  x,
  y,
  w,
  rows,
  gp,
  sketch,
  cv = NULL
) {
  s <- .seg_widths_path(scales, x, y, w)
  if (is.null(s)) {
    return(scene)
  }
  seg_col <- NULL
  if (!is.null(cv)) {
    # `cv` is the layer's `color`, or its `fill` when it maps no colour
    seg_col <- (scales$color %||% scales$fill)$map(cv[-length(cv)])[s$row]
    shown <- !is.na(seg_col)
    if (!any(shown)) {
      return(scene)
    }
    if (!all(shown)) {
      s <- lapply(s, function(e) e[shown])
      seg_col <- seg_col[shown]
    }
  }
  .draw(
    scene,
    vellum::vl_segments_grob(
      s$x0,
      s$y0,
      s$x1,
      s$y1,
      sketch = sketch,
      gp = gp,
      col = seg_col,
      lwd = s$lwd
    ),
    # PROVENANCE: one row per drawn segment -- the vertex it starts at.
    rows = rows[s$row]
  )
}

# A sparkline (vsparkline()): a compact, axis-free chart of one series drawn to
# FILL the panel box, directly in npc (like the layout marks) rather than through
# the trained scales -- so it fits tightly with no axis expansion. `type` picks
# the shape: a "line" trend (optional dots on its extremes / last point, kept off
# the edge by a small pad), a "bar" column micro-chart (bars from the box floor),
# or a "winloss" chart of equal up/down bars about the mid line.
.emit_sparkline <- function(scene, L, scales) {
  n <- L$n
  sp <- L$stat_params
  type <- sp$type %||% "line"
  rawx <- rep_len(L$values$x, n)
  rawy <- rep_len(L$values$y, n)
  o <- order(rawx)
  rawx <- rawx[o]
  rawy <- rawy[o]
  col <- sp$color %||% .geom_paint("grey30")
  npc <- function(u) vellum::vl_unit(u, "npc")

  xr <- range(rawx[is.finite(rawx)])
  xn <- if (diff(xr) > 0) (rawx - xr[1]) / diff(xr) else rep(0.5, n)
  yr <- range(rawy[is.finite(rawy)])
  yspan <- yr[2] - yr[1]
  bw <- 0.7 / n # bar slot as a fraction of the box width

  if (identical(type, "line")) {
    pad <- 0.14 # keep the trend (and its dots) off the top/bottom edge
    yn <- if (yspan > 0) {
      pad + (1 - 2 * pad) * (rawy - yr[1]) / yspan
    } else {
      rep(0.5, n)
    }
    scene <- .draw(
      scene,
      vellum::vl_lines_grob(
        npc(xn),
        npc(yn),
        gp = vellum::vl_gpar(
          col = col,
          lwd = sp$linewidth %||% 1,
          lineend = "round",
          linejoin = "round"
        )
      ),
      rows = o
    )
    hi <- switch(
      sp$points %||% "extremes",
      extremes = unique(c(which.min(rawy), which.max(rawy))),
      last = n,
      integer(0)
    )
    if (length(hi)) {
      pc <- sp$point_color %||% .geom_paint("firebrick", "accent")
      scene <- .draw(
        scene,
        vellum::vl_points_grob(
          npc(xn[hi]),
          npc(yn[hi]),
          # point_size is a diameter (mm); points_grob wants a radius.
          size = vellum::vl_unit((sp$point_size %||% 1.4) / 2, "mm"),
          shape = "circle",
          gp = vellum::vl_gpar(fill = pc, col = pc)
        ),
        rows = o[hi]
      )
    }
    return(scene)
  }

  # bar centres inset by half a slot so the edge bars sit inside the box.
  bx <- bw / 2 + xn * (1 - bw)

  if (identical(type, "bar")) {
    base <- min(rawy, sp$baseline %||% Inf, na.rm = TRUE) # box floor
    top <- max(rawy, na.rm = TRUE)
    frac <- if (top > base) (rawy - base) / (top - base) else rep(0.5, n)
    h <- 0.94 * frac
    return(.draw(
      scene,
      vellum::vl_rect_grob(
        npc(bx),
        npc(h / 2),
        width = npc(rep(bw, n)),
        height = npc(h),
        gp = vellum::vl_gpar(fill = col, col = NA)
      ),
      rows = o
    ))
  }

  # winloss: equal up/down bars about the mid line.
  up <- rawy >= (sp$baseline %||% 0)
  h <- 0.4
  draw_side <- function(scene, sel, yc, fill) {
    if (!length(sel)) {
      return(scene)
    }
    .draw(
      scene,
      vellum::vl_rect_grob(
        npc(bx[sel]),
        npc(yc),
        width = npc(rep(bw, length(sel))),
        height = npc(h),
        gp = vellum::vl_gpar(fill = fill, col = NA)
      ),
      rows = o[sel]
    )
  }
  scene <- draw_side(
    scene,
    which(up),
    0.5 + h / 2,
    sp$win_color %||% .geom_paint("#2c7fb8", "accent")
  )
  scene <- draw_side(
    scene,
    which(!up),
    0.5 - h / 2,
    sp$loss_color %||% "#d7301f"
  )
  scene
}

# A grob / sub-plot annotation (annotate("grob"/"sparkline")): place a supplied
# vellum grob or a PlotSpec (e.g. a vsparkline) at each data coordinate, in a box
# of physical size `width` x `height`, aligned by `halign`/`valign`. The box is
# anchored with a compound native+mm coordinate so it tracks the data point at any
# size/aspect. A PlotSpec is drawn via the same `.draw_plot` seam `inset()` uses.
.emit_grob <- function(scene, L, scales) {
  n <- L$n
  sp <- L$stat_params
  g <- sp$grob
  w_mm <- .mm(sp$width, sp$units)
  h_mm <- .mm(sp$height, sp$units)
  hoff <- switch(sp$halign %||% "centre", left = 0.5, right = -0.5, 0) * w_mm
  voff <- switch(sp$valign %||% "centre", bottom = 0.5, top = -0.5, 0) * h_mm
  xn <- rep_len(scales$x$map(L$values$x), n)
  yn <- rep_len(scales$y$map(L$values$y), n)
  is_plot <- S7::S7_inherits(g, PlotSpec)
  if (is_plot) {
    g <- .inherit_sparkline_geom(g)
  }
  for (i in seq_len(n)) {
    pos <- .xy_units(scales, xn[i], yn[i])
    scene <- vellum::vl_push(
      scene,
      vellum::vl_viewport(
        x = pos$x + vellum::vl_unit(hoff, "mm"),
        y = pos$y + vellum::vl_unit(voff, "mm"),
        width = vellum::vl_unit(w_mm, "mm"),
        height = vellum::vl_unit(h_mm, "mm")
      )
    )
    if (is_plot) {
      # its own scope under its host's, "mark-<m>" numbered in draw order
      # within the host, so its names and keys do not repeat the host's
      # (R/scope.R); planned on its box, as an inset is.
      host <- .ctx_plot()
      m <- .ctx_next_mark_plot(host)
      scene <- .draw_plot(
        scene,
        g,
        page = c(w_mm, h_mm) / 25.4,
        scope = .scope_mark(host$scope, m),
        ctx = host
      )
    } else {
      scene <- vellum::vl_draw(scene, g)
    }
    scene <- vellum::vl_pop(scene)
  }
  scene
}

# A sparkline drawn inside another plot (`annotate("sparkline")`) has no
# background of its own, so unless its theme sets default mark colours it takes
# the host plot's (its plot context's paint): a sparkline on a dark theme is
# drawn in that theme's ink. Any other inset plot keeps its own theme.
.inherit_sparkline_geom <- function(g) {
  # deferred theme() tweaks resolve here, so a geom they set counts
  if (.is_theme_tweak(g@theme)) {
    g@theme <- .theme_of(g)
  }
  host <- .ctx_plot()$paint$geom
  marks <- vapply(g@layers, function(l) l@mark, character(1))
  if (
    is.null(host) ||
      !length(marks) ||
      !all(marks == "sparkline") ||
      !is.null(.theme_geom(g@theme))
  ) {
    return(g)
  }
  g@theme[["geom"]] <- do.call(element_geom, host)
  g
}

# Polygons (`mark_polygon()`): one filled shape per series group, vertices in
# data order. A `subgroup` splits a group into rings drawn as one even-odd path,
# so an inner ring cuts a hole. `fill` fills and `color` outlines (see
# `.fill_and_outline()`).
.emit_polygon <- function(scene, L, scales) {
  n <- L$n
  if (!n) {
    return(scene)
  }
  xn <- rep_len(scales$x$map(L$values$x), n)
  yn <- rep_len(scales$y$map(L$values$y), n)
  fo <- .fill_and_outline(L, scales, "grey20", n)
  alpha <- rep_len(.aes_alpha(L, scales, NA_real_), n)
  lwd <- .aes_param(L, "linewidth", 0.5)
  lwv <- .mapped_linewidth(L, scales, n)
  lty <- .resolve_lty(L, scales, n)
  sub <- L$values$subgroup
  sub <- if (is.null(sub)) rep(1L, n) else rep_len(sub, n)
  sk <- .mark_sketch(L, scales)
  gi <- 0L
  for (idx in .series_groups(
    L,
    n,
    # (a width stays out of the split: each polygon is stroked at its first
    # row's, as ggplot2's `GeomPolygon` strokes it, so a width varying
    # along it does not break it apart)
    list(fill = fo$fill, col = fo$col, alpha = alpha, lty = lty)
  )) {
    i0 <- idx[1]
    ring <- match(sub[idx], unique(sub[idx]))
    # each ring densified on its own (polar / coord_trans), keeping its id
    parts <- lapply(unname(split(seq_along(idx), ring)), function(j) {
      d <- .xy_path(scales, xn[idx[j]], yn[idx[j]])
      list(d = d, id = rep(ring[j[1]], length(d$x)))
    })
    px <- do.call(c, lapply(parts, function(p) p$d$x))
    py <- do.call(c, lapply(parts, function(p) p$d$y))
    pid <- unlist(lapply(parts, `[[`, "id"), use.names = FALSE)
    scene <- .draw(
      scene,
      vellum::new_vl_path_grob(
        px,
        py,
        path_id = pid,
        rule = "evenodd",
        sketch = .sketch_bump(sk, gi),
        gp = .gp_cached(
          fill = .pattern_at(L, scales, i0) %||% .paint_or(L, fo$fill[i0]),
          col = fo$col[i0],
          lwd = .lwd_at(lwv, lwd, i0),
          lty = if (is.null(lty)) NULL else lty[i0],
          alpha = gp_alpha(alpha[i0])
        )
      ),
      # PROVENANCE: a polygon is drawn from all of its group's rows.
      rows = idx
    )
    gi <- gi + 1L
  }
  scene
}

# Contour lines: one polyline per traced piece, vertices kept in trace order (not
# x-sorted — a contour is not a function of x), coloured by the mapped level.
.emit_contour <- function(scene, L, scales) {
  n <- L$n
  if (!n) {
    return(scene)
  }
  xn <- rep_len(scales$x$map(L$values$x), n)
  yn <- rep_len(scales$y$map(L$values$y), n)
  col <- rep_len(.aes_colour(L, scales, "#3366bb"), n)
  alpha <- rep_len(.aes_alpha(L, scales, NA_real_), n)
  lwd <- .aes_param(L, "linewidth", 0.6)
  lwv <- .mapped_linewidth(L, scales, n)
  lty <- .resolve_lty(L, scales, n)
  piece <- L$values$.piece
  sk <- .mark_sketch(L, scales)
  gi <- 0L
  # split once (first-appearance order) instead of a which() rescan per piece.
  for (idx in split(seq_along(piece), factor(piece, levels = unique(piece)))) {
    xy <- .xy_path(scales, xn[idx], yn[idx])
    scene <- .draw(
      scene,
      vellum::new_vl_lines_grob(
        xy$x,
        xy$y,
        sketch = .sketch_bump(sk, gi),
        gp = .gp_stroke(col, alpha, idx[1], .lwd_at(lwv, lwd, idx[1]), lty)
      ),
      rows = idx
    )
    gi <- gi + 1L
  }
  scene
}

# Filled contour bands: one even-odd path per band (rings via `id`, so holes are
# cut out), filled by the band's level. As in ggplot2's `geom_contour_filled()`,
# `fill` fills a band and a `color` beside it outlines the band.
.emit_contour_filled <- function(scene, L, scales) {
  n <- L$n
  if (!n) {
    return(scene)
  }
  xn <- rep_len(scales$x$map(L$values$x), n)
  yn <- rep_len(scales$y$map(L$values$y), n)
  fo <- .fill_and_outline(L, scales, "#3366bb", n)
  fill <- fo$fill
  col <- fo$col
  lwd <- .aes_param(L, "linewidth", 0.5)
  lwv <- .mapped_linewidth(L, scales, n)
  lty <- .resolve_lty(L, scales, n)
  alpha <- rep_len(.aes_alpha(L, scales, NA_real_), n)
  piece <- L$values$.piece
  ring <- L$values$.ring
  sk <- .mark_sketch(L, scales)
  gi <- 0L
  # split once (first-appearance order) instead of a which() rescan per piece.
  for (idx in split(seq_along(piece), factor(piece, levels = unique(piece)))) {
    a <- alpha[idx[1]]
    xy <- .xy_path(scales, xn[idx], yn[idx])
    scene <- .draw(
      scene,
      vellum::new_vl_path_grob(
        xy$x,
        xy$y,
        path_id = ring[idx],
        rule = "evenodd",
        sketch = .sketch_bump(sk, gi),
        gp = .gp_cached(
          fill = fill[idx[1]],
          col = col[idx[1]],
          lwd = if (!is.na(col[idx[1]])) .lwd_at(lwv, lwd, idx[1]),
          lty = if (!is.null(lty)) lty[idx[1]],
          alpha = gp_alpha(a)
        )
      ),
      rows = idx
    )
    gi <- gi + 1L
  }
  scene
}

# Horizontal (`yintercept`) and vertical (`xintercept`) reference lines spanning
# the panel. A mapped colour / alpha / linetype varies per line: each family
# of lines is one batched segments grob that styles each line on its own (as
# `.emit_abline()` does), so every rule takes its own row's style and matches
# the legend, and the rules paint in row order.
.emit_rule <- function(scene, L, scales) {
  col <- .aes_colour(L, scales, "grey40")
  lwd <- .aes_param(L, "linewidth", 1)
  lwv <- .mapped_linewidth(L, scales, L$n)
  lty <- .aes_linetype(L, scales, NULL)
  alpha <- .aes_alpha(L, scales, NA_real_)
  sk <- .mark_sketch(L, scales)
  # One family of lines: `v` intercepts (native), `seg(v)` their segment
  # endpoints, drawn as one grob.
  draw_family <- function(scene, v, seg, bump) {
    k <- length(v)
    if (!k) {
      return(scene)
    }
    colk <- rep_len(col, k)
    alphak <- rep_len(alpha, k)
    ltyk <- if (!is.null(lty)) rep_len(lty, k)
    lwvk <- if (!is.null(lwv)) rep_len(lwv, k)
    per_row <- identical(k, L$n)
    # an intercept its scale censored is missing: not drawn
    idx <- which(is.finite(v))
    if (!length(idx)) {
      return(scene)
    }
    s <- seg(v[idx])
    .draw(
      scene,
      vellum::vl_segments_grob(
        s$x0,
        s$y0,
        s$x1,
        s$y1,
        sketch = .sketch_bump(sk, bump),
        gp = .gp_stroke(colk, alphak, idx[1], lwd, ltyk),
        col = .varying(colk[idx]),
        alpha = .varying(alphak[idx]),
        lty = if (!is.null(ltyk)) .varying(ltyk[idx]),
        lwd = if (!is.null(lwvk)) lwvk[idx]
      ),
      # PROVENANCE: one rule per layer row when the intercept is mapped.
      rows = if (per_row) idx
    )
  }
  yi <- .intercept(L, "yintercept")
  xi <- .intercept(L, "xintercept")
  if (!is.null(scales$polar)) {
    # Under coord_polar() / coord_radial() a rule follows the warped grid: an
    # intercept on the radius aesthetic is a circle (an arc over a partial
    # sweep), one on the angle aesthetic a spoke from the inner to the outer
    # radius. Cartesian segments would land outside the [-1, 1] polar panel
    # and be clipped away.
    return(.emit_rule_polar(
      scene,
      L,
      scales,
      xi,
      yi,
      col,
      lwv %||% lwd,
      lty,
      alpha,
      sk
    ))
  }
  if (!is.null(yi)) {
    scene <- draw_family(
      scene,
      scales$y$map(yi),
      function(vy) {
        k <- length(vy)
        .seg_units(
          scales,
          vellum::vl_unit(rep(0, k), "npc"),
          vellum::vl_unit(vy, "native"),
          vellum::vl_unit(rep(1, k), "npc"),
          vellum::vl_unit(vy, "native")
        )
      },
      0L
    )
  }
  if (!is.null(xi)) {
    scene <- draw_family(
      scene,
      scales$x$map(xi),
      function(vx) {
        k <- length(vx)
        .seg_units(
          scales,
          vellum::vl_unit(vx, "native"),
          vellum::vl_unit(rep(0, k), "npc"),
          vellum::vl_unit(vx, "native"),
          vellum::vl_unit(rep(1, k), "npc")
        )
      },
      1L
    )
  }
  scene
}

# `.emit_rule()` under a polar coord. Each intercept is one polyline in data
# space, densified by `.xy_path()` so a circle bends smoothly: a constant
# radius traced over the whole angular domain, or a constant angle traced from
# the radius domain's start to its end. Intercepts outside their scale's
# domain are dropped (the cartesian path draws them outside the panel, where
# the clip hides them).
.emit_rule_polar <- function(
  scene,
  L,
  scales,
  xi,
  yi,
  col,
  lwd,
  lty,
  alpha,
  sk
) {
  ctx <- scales$polar
  theta_aes <- ctx$theta_aes
  r_aes <- if (identical(theta_aes, "x")) "y" else "x"
  fam <- list(x = xi, y = yi)
  bump <- 0L
  for (aes in c("y", "x")) {
    v <- fam[[aes]]
    k <- length(v)
    if (!k) {
      next
    }
    vn <- scales[[aes]]$map(v)
    colk <- rep_len(col, k)
    alphak <- rep_len(alpha, k)
    ltyk <- if (!is.null(lty)) rep_len(lty, k)
    lwdk <- rep_len(lwd, k)
    per_row <- identical(k, L$n)
    on_r <- identical(aes, r_aes)
    dom <- range(if (on_r) ctx$r_dom else ctx$theta_dom)
    other <- range(if (on_r) ctx$theta_dom else ctx$r_dom)
    for (i in seq_len(k)) {
      if (!is.finite(vn[i]) || vn[i] < dom[1] || vn[i] > dom[2]) {
        next
      }
      # the varying coordinate: the full angle range for a circle (many
      # vertices, so the munch has an arc to follow), the radius for a spoke
      t <- if (on_r) seq(other[1], other[2], length.out = 2L) else other
      th <- if (on_r) t else rep(vn[i], 2L)
      rr <- if (on_r) rep(vn[i], 2L) else t
      xy <- if (identical(theta_aes, "x")) {
        .xy_path(scales, th, rr)
      } else {
        .xy_path(scales, rr, th)
      }
      scene <- .draw(
        scene,
        vellum::vl_lines_grob(
          xy$x,
          xy$y,
          sketch = .sketch_bump(sk, bump),
          gp = .gp_stroke(colk, alphak, i, lwdk[i], ltyk)
        ),
        # PROVENANCE: one rule per layer row when the intercept is mapped.
        rows = if (per_row) i
      )
      bump <- bump + 1L
    }
  }
  scene
}

# A sloped reference line y = slope * x + intercept, drawn across the panel's x
# range. `slope`/`intercept` may be vectors (several lines). Assumes linear axes
# (the common case); the panel clip trims any overflow beyond the y range.
.emit_abline <- function(scene, L, scales) {
  slope <- as.numeric(.intercept(L, "slope") %||% 1)
  intercept <- as.numeric(.intercept(L, "intercept") %||% 0)
  k <- max(length(slope), length(intercept))
  if (!k) {
    return(scene)
  }
  slope <- rep_len(slope, k)
  intercept <- rep_len(intercept, k)
  xd <- scales$x$domain
  col <- rep_len(.aes_colour(L, scales, "grey40"), k)
  lwd <- .aes_param(L, "linewidth", 1)
  lwv <- .mapped_linewidth(L, scales, k)
  lty <- .aes_linetype(L, scales, NULL)
  alpha <- rep_len(.aes_alpha(L, scales, NA_real_), k)
  sk <- .mark_sketch(L, scales)
  # a line missing its slope or intercept is not drawn
  # (`.count_missing_ablines()` counts it)
  for (i in which(!is.na(slope) & !is.na(intercept))) {
    y0 <- scales$y$map(slope[i] * xd[1] + intercept[i])
    y1 <- scales$y$map(slope[i] * xd[2] + intercept[i])
    s <- .seg_units(
      scales,
      vellum::vl_unit(xd[1], "native"),
      vellum::vl_unit(y0, "native"),
      vellum::vl_unit(xd[2], "native"),
      vellum::vl_unit(y1, "native")
    )
    scene <- .draw(
      scene,
      vellum::vl_segments_grob(
        s$x0,
        s$y0,
        s$x1,
        s$y1,
        sketch = .sketch_bump(sk, i),
        gp = .gp_stroke(
          col,
          alpha,
          i,
          .lwd_at(lwv, lwd, i),
          if (is.null(lty)) NULL else lty
        )
      )
    )
  }
  scene
}

# A curve y = fun(x) sampled over the panel's x range (`n` points), drawn as one
# path. `fun` is a param (a function), `args` extra arguments to it. Assumes a
# linear x axis; pairs with `after_stat`-free overlays (e.g. a `dnorm` fit).
.emit_function <- function(scene, L, scales) {
  fun <- L$params[["fun"]]
  if (is.null(fun)) {
    cli::cli_abort("{.fn mark_function} needs a {.arg fun}.")
  }
  fun <- match.fun(fun)
  n <- as.integer(L$params[["n"]] %||% 101L)
  xg <- seq(scales$x$domain[1], scales$x$domain[2], length.out = n)
  yg <- as.numeric(do.call(fun, c(list(xg), L$params[["args"]] %||% list())))
  ok <- is.finite(xg) & is.finite(yg)
  xg <- xg[ok]
  yg <- yg[ok]
  if (length(xg) < 2L) {
    return(scene)
  }
  col <- .aes_colour(L, scales, "grey20")[1]
  lwd <- .lwd_at(
    .mapped_linewidth(L, scales, 1L),
    .aes_param(L, "linewidth", 1),
    1L
  )
  lty <- .aes_linetype(L, scales, NULL)
  alpha <- .aes_alpha(L, scales, NA_real_)[1]
  sk <- .mark_sketch(L, scales)
  ln <- .xy_path(scales, xg, scales$y$map(yg))
  .draw(
    scene,
    vellum::vl_lines_grob(
      ln$x,
      ln$y,
      sketch = sk,
      gp = vellum::vl_gpar(
        col = col,
        lwd = lwd,
        lty = lty,
        alpha = gp_alpha(alpha)
      )
    )
  )
}

# The resolution a layer's elements are sized by along `axis`, from its
# native positions `vp`: the one kept from before its censored rows were
# blanked (`.native_resolutions()`), else `vp`'s own.
.layer_resolution <- function(L, axis, vp) {
  L$native_res[[axis]] %||% .resolution(vp)
}

# Smallest positive gap between sorted unique positions (the bar width unit on a
# continuous x); 1 if there is only one bar.
.resolution <- function(x) {
  u <- sort(unique(x[is.finite(x)]))
  if (length(u) < 2) {
    return(1)
  }
  min(diff(u))
}

# Bars in polar space become annular sectors (wedges). With the category axis
# on theta (theta = "x" for vertical bars: rose / coxcomb) the category band
# sets the angular span and the length the radius. With the length on theta
# (theta = "y" for vertical bars: pie, bullseye, radial bar chart) each bar
# sweeps its [ymin, ymax] on the theta scale, as in ggplot2, in a ring set by
# its category band: coord_polar()'s theta spans exactly the data, so a pie
# closes the circle and a ring with a smaller total sweeps its share of the
# largest. A pie (stacked slices in a single ring) under coord_radial()
# sweeps the theta scale without its padding (`ctx$theta_stack_map`), so it
# closes too; other bars there follow the padded scale and its axis. A
# mark_pie() / mark_donut() layer (`stat_params$pie`) is normalized per
# x-group instead, so each of its pies closes the circle whatever the other
# panels hold.
# By default the wedges of a rose fill their band and tile the circle (no
# inter-bar gap), and the rings of a bullseye take 90% of theirs, as in
# ggplot2 (`.polar_bar_width()`); a constant `mark_bar(width =)`, in data
# units as on the Cartesian path, sets either (`width = 0.9` gives a rose
# ggplot2's gaps).
.emit_bar_polar <- function(scene, L, scales) {
  ctx <- scales$polar
  n <- L$n
  hz <- .bar_horizontal(L)
  ca <- if (hz) "y" else "x"
  va <- if (hz) "x" else "y"
  xp <- rep_len(scales[[ca]]$map(L$values[[ca]]), n)
  fo <- .fill_and_outline(L, scales, "grey35", n)
  fill <- fo$fill
  alpha <- rep_len(.aes_alpha(L, scales, NA_real_), n)
  lwd <- .aes_param(L, "linewidth", 0.5)
  lwv <- .mapped_linewidth(L, scales, n)
  band <- scales[[ca]]$band_width %||% .resolution(xp)
  on_theta <- identical(ctx$theta_aes, ca)
  w <- .polar_bar_width(L, band, n, theta = on_theta)
  # Dodged bars split their band as on the Cartesian path, from the width
  # an undodged bar takes.
  dodged <- L$position %in% c("dodge", "dodge2")
  if (dodged) {
    L$params$width <- L$params$width %||%
      .polar_bar_width(list(), band, 1L, theta = on_theta)
    g <- .bar_geometry(L, xp, band, n, map = scales[[ca]]$map)
    xp <- g$x
    w <- g$width
  }

  len <- .bar_length(L, scales[[va]], va, n)
  ymin <- len$y0
  ymax <- len$y1
  vdisc <- len$discrete

  if (on_theta) {
    a0 <- ctx$theta_map(xp - w / 2)
    a1 <- ctx$theta_map(xp + w / 2)
    r0 <- ctx$r_map(ymin)
    r1 <- ctx$r_map(ymax)
  } else if (!isTRUE(L$stat_params$pie) || hz || dodged || vdisc) {
    # Each bar sweeps its own share of the theta scale. Unstacked bars at one
    # x overlap rather than add up, so their angle shows each value, as in
    # ggplot2.
    # A pie (stacked slices in a single ring) sweeps the unpadded theta
    # scale, so it closes the circle under coord_radial() too.
    pie <- !hz &&
      !dodged &&
      !vdisc &&
      L$position %in% c("stack", "fill") &&
      length(unique(xp[is.finite(xp)])) <= 1L
    tmap <- if (pie) ctx$theta_stack_map else ctx$theta_map
    a0 <- tmap(ymin)
    a1 <- tmap(ymax)
    r0 <- ctx$r_map(xp - w / 2)
    r1 <- ctx$r_map(xp + w / 2)
  } else {
    # A pie layer: normalize by the sum of the per-slice spans within an
    # x-group. For the stacked input this path expects (ymin/ymax cumulative
    # from 0) this equals max(ymax); summing the spans keeps the total
    # correct if the slices are not pre-stacked.
    total <- stats::ave(
      ymax - ymin,
      as.character(rep_len(L$values$x, n)),
      FUN = sum
    )
    total[total == 0] <- 1
    a0 <- ctx$ang_frac(ymin / total)
    a1 <- ctx$ang_frac(ymax / total)
    r0 <- ctx$r_map(xp - w / 2)
    r1 <- ctx$r_map(xp + w / 2)
  }
  theta0 <- pmin(a0, a1)
  theta1 <- pmax(a0, a1)
  # A reversed radius maps a bar's baseline outside its end.
  rr <- r0
  r0 <- pmin(rr, r1)
  r1 <- pmax(rr, r1)
  sk <- .mark_sketch(L, scales)

  # Fill, outline and opacity ride along per bar, so the bars are one grob
  # that paints them in row order.
  if (!n) {
    return(scene)
  }
  col <- rep_len(fo$col, n)
  .draw(
    scene,
    vellum::vl_sector_grob(
      x = vellum::vl_unit(rep(0, n), "native"),
      y = vellum::vl_unit(rep(0, n), "native"),
      r0 = vellum::vl_unit(r0, "native"),
      r1 = vellum::vl_unit(r1, "native"),
      theta0 = theta0,
      theta1 = theta1,
      fill = .one_or_all(rep_len(fill, n)),
      col = .one_or_all(col),
      alpha = .elem_alpha(rep_len(alpha, n)),
      sketch = sk,
      gp = vellum::vl_gpar(lwd = if (!all(is.na(col))) lwd),
      lwd = if (!all(is.na(col))) lwv
    ),
    rows = seq_len(n)
  )
}

# The shared per-style-group rect draw for the filled rectangular marks (bar,
# tile, rect): group by fill/alpha/pattern, then draw one `rect_grob` per group
# from the precomputed centre (`xc`, `yc`) and size (`w`, `h`) vectors. `paint` is
# a constant fill (e.g. a gradient) that overrides the per-group pattern object.
# `col` (per row, or NULL for no outline) strokes the rects at width `lwd`
# (one, or one per row: a mapped `linewidth`) in the layer's line type.
.emit_rect_groups <- function(
  scene,
  L,
  scales,
  xc,
  yc,
  w,
  h,
  fill,
  alpha,
  sk,
  paint = NULL,
  col = NULL,
  lwd = 0.5
) {
  n <- L$n
  gi <- 0L
  pkey <- .aes_pattern_key(L, scales, n)
  lty <- if (!is.null(col)) .resolve_lty(L, scales, n)
  # a rect with a missing bound (a censored position) is not drawn
  ok <- is.finite(rep_len(xc, n)) &
    is.finite(rep_len(yc, n)) &
    is.finite(rep_len(w, n)) &
    is.finite(rep_len(h, n))
  # A plain colour fill, an outline and an opacity ride along per bar, so bars
  # paint in row order; a pattern or paint fill splits them by fill.
  plain <- is.null(paint) && is.null(pkey) && is.atomic(fill)
  alpha <- rep_len(alpha, n)
  for (idx in .style_groups(
    n,
    c(
      if (!plain) list(fill = fill),
      if (!is.null(pkey)) list(pat = pkey)
    )
  )) {
    idx <- idx[ok[idx]]
    if (!length(idx)) {
      next
    }
    gp <- .gp_fill(
      fill,
      NA_real_,
      idx[1],
      paint %||% .pattern_obj(scales, pkey, idx[1])
    )
    if (!is.null(col)) {
      gp <- vellum::vl_gpar(
        fill = gp@fill,
        col = col[idx[1]],
        lwd = lwd[if (length(lwd) > 1L) idx[1] else 1L],
        lty = if (!is.null(lty)) lty[idx[1]]
      )
    }
    if (plain) {
      gp@fill <- NULL
    }
    r <- .rect_units(scales, xc[idx], yc[idx], w[idx], h[idx])
    scene <- .draw(
      scene,
      vellum::vl_rect_grob(
        x = r$x,
        y = r$y,
        width = r$width,
        height = r$height,
        sketch = .sketch_bump(sk, gi),
        gp = gp,
        col = if (!is.null(col)) .one_or_all(col[idx]),
        fill = if (plain) .one_or_all(fill[idx]),
        lwd = if (!is.null(col) && length(lwd) > 1L) lwd[idx],
        lty = if (!is.null(lty)) .one_or_all(lty[idx]),
        alpha = .elem_alpha(alpha[idx])
      ),
      rows = idx
    )
    gi <- gi + 1L
  }
  scene
}

# Each bar's centre `x` and `width` in native units, after any dodge, along its
# category axis (`xp`: x positions, or y for a horizontal bar). The width
# is a stat-provided or mapped `width` (histogram bins fill their bin so bars
# touch), else a constant `mark_bar(width =)` in data units as in ggplot2's
# geom_bar(), else 90% of the band (`band`: the discrete band or the
# resolution), leaving a 10% gap. Shared by `.emit_bar()` and the x-extent
# training (`.mark_extent_data()`), so the trained axis covers exactly the bars
# drawn.
.bar_geometry <- function(L, xp, band, n, map = NULL) {
  # a nudge along a discrete category axis (`.position_nudge()`)
  xp <- xp + (L$nudge_native[[if (.bar_horizontal(L)) "y" else "x"]] %||% 0)
  w <- rep_len(L$values$width %||% L$params$width %||% (0.9 * band), n)
  xc <- xp
  if (!L$position %in% c("dodge", "dodge2")) {
    return(list(x = xc, width = w))
  }
  grp <- .group_key(L)
  # A row removed for a missing length (or one its scale censors) still
  # holds its slot, as in ggplot2, which dodges before it drops the row: it
  # joins the dodge here (`.dodge_ghosts()`) and is left out of the result.
  gh <- if (!is.null(map)) .bar_ghosts(L, xp, w, band, n, map)
  if (!is.null(gh)) {
    xp <- gh$xp
    w <- gh$w
    grp <- gh$grp
  }
  if (identical(L$position, "dodge")) {
    # The groups at each x share the bar width, or `dodge_width` (data units)
    # when given; `preserve` says whether a sparse x widens its bars (ggplot2's
    # position_dodge()).
    d <- .dodge_offsets(
      xp,
      grp,
      L$stat_params$dodge_width %||% w,
      preserve = .dodge_preserve(L),
      n_single = L$dodge_n
    )
    w <- w * d$share
    xc <- xp + d$offset
  } else {
    # dodge2: the rows at each x share its full width `w`, one slot per row
    # (ggplot2's `pos_dodge2()`), separated by `padding` (a fraction
    # of the slot) -- so a ragged category gets wider bars centred on the
    # tick, not gaps for absent groups.
    d <- .dodge2_layer(L, xp, w, grp = grp)
    xc <- xp + d$offset
    w <- d$width
  }
  if (!is.null(gh)) {
    xc <- xc[gh$kept]
    w <- w[gh$kept]
  }
  list(x = xc, width = w)
}

# The dodge inputs of a bar layer with its removed rows put back
# (`L$dodge_ghost`, recorded by `.panel_inputs()`): category positions `xp`
# (the removed rows' through `map`), widths `w` and the group key of every
# row, kept or removed, with `kept` marking the layer's own rows. NULL when
# the layer has none, or its rows no longer line up with the record.
.bar_ghosts <- function(L, xp, w, band, n, map) {
  gh <- L$dodge_ghost
  if (is.null(gh) || sum(gh$kept) != n) {
    return(NULL)
  }
  ca <- if (.bar_horizontal(L)) "y" else "x"
  N <- length(gh$kept)
  cat_v <- gh$values[[ca]]
  if (is.null(cat_v)) {
    return(NULL)
  }
  all_xp <- numeric(N)
  all_xp[gh$kept] <- xp
  all_xp[!gh$kept] <- rep_len(map(cat_v), N)[!gh$kept]
  all_w <- rep_len(
    gh$values$width %||% L$params$width %||% (0.9 * band),
    N
  )
  all_w[gh$kept] <- w
  ok <- gh$kept | is.finite(all_xp)
  list(
    xp = all_xp[ok],
    w = all_w[ok],
    grp = if (!is.null(gh$group)) rep_len(gh$group, N)[ok],
    kept = gh$kept[ok]
  )
}

# The two ends of each of a layer's `n` bars along its length axis `va`
# ("y" for a vertical bar), mapped through that axis's trained scale `vsc`
# to native units: a stacked [ymin, ymax] (xmin / xmax), else 0 -> y (x).
# Mapping through the scale keeps a transformed length (sqrt, log) in step
# with its axis, and the baseline is clamped into the finite domain so a
# log/sqrt scale (where map(0) = -Inf) still draws bars from the axis floor
# rather than a degenerate rect or wedge. A discrete length (bars measured in
# levels) runs from position 0, below the first level, as in ggplot2;
# `discrete` flags it. Shared by the Cartesian and polar bar emitters.
.bar_length <- function(L, vsc, va, n) {
  vmin <- L$values[[paste0(va, "min")]]
  vmax <- L$values[[paste0(va, "max")]]
  ymin_d <- if (!is.null(vmin)) vmin else rep(0, n)
  ymax_d <- if (!is.null(vmax)) vmax else L$values[[va]]
  disc <- is.null(vmin) && isTRUE(vsc$discrete)
  y0 <- if (disc) {
    rep(0, n)
  } else {
    rep_len(.clamp_baseline(.bar_end(ymin_d, vsc), vsc$domain), n)
  }
  list(y0 = y0, y1 = rep_len(.bar_end(ymax_d, vsc), n), discrete = disc)
}

# A bar end mapped through its length scale, an infinite end on the panel
# edge (as ggplot2 draws `y = Inf`) rather than dropped as non-finite.
.bar_end <- function(v, vsc) {
  if (isTRUE(vsc$discrete) || !is.numeric(v) || !any(is.infinite(v))) {
    return(vsc$map(v))
  }
  .bound_native(v, vsc)
}

.emit_bar <- function(scene, L, scales) {
  grad <- .paint_fill(L)
  if (!is.null(scales$polar)) {
    if (!is.null(grad)) {
      cli::cli_abort(
        "Paint fills (gradient/pattern) are not supported for polar bars / pies."
      )
    }
    return(.emit_bar_polar(scene, L, scales))
  }
  n <- L$n
  sk <- .mark_sketch(L, scales)
  # A vertical bar has its categories on x (`ca`) and its length on y (`va`);
  # a horizontal one (`.bar_horizontal()`) the other way round.
  hz <- .bar_horizontal(L)
  ca <- if (hz) "y" else "x"
  va <- if (hz) "x" else "y"
  xp <- rep_len(scales[[ca]]$map(L$values[[ca]]), n)
  # `fill` fills and `color` outlines; a lone `color` still fills
  fo <- .fill_and_outline(L, scales, "grey35", n)
  fill <- if (is.null(grad)) fo$fill
  lwd <- .mapped_linewidth(L, scales, n) %||% .aes_param(L, "linewidth", 0.5)
  alpha <- rep_len(.aes_alpha(L, scales, NA_real_), n)
  band <- scales[[ca]]$band_width %||% .layer_resolution(L, ca, xp)

  len <- .bar_length(L, scales[[va]], va, n)
  y0 <- len$y0
  y1 <- len$y1

  g <- .bar_geometry(L, xp, band, n, map = scales[[ca]]$map)
  # the rects' centres and sizes in (x, y) order
  rc <- list(g$x, (y0 + y1) / 2, g$width, abs(y1 - y0))
  if (hz) {
    rc <- rc[c(2L, 1L, 4L, 3L)]
  }

  # A gradient fill paints every bar as one rect grob sharing the paint.
  if (!is.null(grad)) {
    # a bar with a censored bound is not drawn
    keep <- which(Reduce(`&`, lapply(rc, function(v) is.finite(rep_len(v, n)))))
    rc <- lapply(rc, function(v) rep_len(v, n)[keep])
    r <- .rect_units(scales, rc[[1]], rc[[2]], rc[[3]], rc[[4]])
    return(.draw(
      scene,
      vellum::vl_rect_grob(
        x = r$x,
        y = r$y,
        width = r$width,
        height = r$height,
        sketch = sk,
        gp = vellum::vl_gpar(
          fill = grad,
          col = fo$col[1],
          lwd = if (!is.na(fo$col[1])) lwd[1],
          lty = if (!is.na(fo$col[1])) .resolve_lty(L, scales, n)[1]
        ),
        lwd = if (!is.na(fo$col[1]) && length(lwd) > 1L) lwd[keep]
      ),
      rows = keep
    ))
  }

  .emit_rect_groups(
    scene,
    L,
    scales,
    rc[[1]],
    rc[[2]],
    rc[[3]],
    rc[[4]],
    fill,
    alpha,
    sk,
    col = .outline_or_null(fo$col),
    lwd = lwd
  )
}

# A fitted smooth: a confidence ribbon (polygon) under a fitted line, one per
# colour group.
.emit_smooth <- function(scene, L, scales) {
  n <- L$n
  xn <- rep_len(scales$x$map(L$values$x), n)
  yn <- rep_len(scales$y$map(L$values$y), n)
  col <- rep_len(.aes_colour(L, scales, "#3366CC"), n)
  # a mapped/constant band alpha overrides the ribbon's native 0.25; the fitted
  # line honours a `linewidth` param (its own default weight is 1.5)
  alpha <- rep_len(.aes_alpha(L, scales, NA_real_), n)
  lwd <- .aes_param(L, "linewidth", 1.5)
  lwv <- .mapped_linewidth(L, scales, n)
  lty <- .resolve_lty(L, scales, n)
  sk <- .mark_sketch(L, scales)
  has_se <- !is.null(L$values$ymin)
  ymin <- if (has_se) scales$y$map(L$values$ymin)
  ymax <- if (has_se) scales$y$map(L$values$ymax)

  gi <- 0L
  for (idx in .series_groups(
    L,
    n,
    # (a width stays out of the split: each fit is drawn at its first row's)
    list(col = col, alpha = alpha, lty = lty)
  )) {
    o <- idx[order(xn[idx])]
    cc <- col[idx[1]]
    a <- alpha[idx[1]]
    if (has_se) {
      poly <- .xy_area(scales, xn[o], ymin[o], xn[o], ymax[o])
      scene <- .draw(
        scene,
        vellum::vl_polygon_grob(
          poly$x,
          poly$y,
          sketch = .sketch_bump(sk, gi),
          gp = vellum::vl_gpar(
            fill = cc,
            col = NA,
            alpha = gp_alpha(if (is.na(a)) 0.25 else a)
          )
        ),
        # PROVENANCE: the band and the line draw the fit of this group's rows;
        # they name those rows but stay unkeyed, as a smooth always was.
        rows = o,
        keyed = FALSE
      )
    }
    ln <- .xy_path(scales, xn[o], yn[o])
    scene <- .draw(
      scene,
      vellum::new_vl_lines_grob(
        ln$x,
        ln$y,
        sketch = .sketch_bump(sk, gi + 50L),
        gp = .gp_cached(
          col = cc,
          lwd = .lwd_at(lwv, lwd, idx[1]),
          lty = lty[idx[1]]
        )
      ),
      rows = o,
      keyed = FALSE
    )
    gi <- gi + 1L
  }
  scene
}

# A filled band between two y boundaries `ya`/`yb` (already mapped to native y),
# drawn as one x-ordered polygon per style group -- the shared body of the ribbon
# and area marks. A gradient fill paints the whole band as one polygon. A `color`
# given alongside a `fill` outlines the band as ggplot2's `outline.type` default
# does: along `ya` only for `outline = "upper"` (area, density), along both
# boundaries for `"both"` (ribbon) -- never down the closing sides.
# `mark_density()` stays filled (ggplot2's `geom_density()` is unfilled), so
# its fill is drawn slightly see-through: a single curve reads lighter, and
# overlapping groups show the ones behind them.
.DENSITY_FILL_ALPHA <- 0.8

# Does the layer take the density's default fill alpha? A `mark_density()`
# layer (an area with the density stat) with no `alpha` set or mapped.
.density_default_alpha <- function(L) {
  identical(L$mark, "area") &&
    identical(L$stat, "density") &&
    is.null(L$values$alpha) &&
    !"alpha" %in% names(L$params)
}

.emit_band <- function(
  scene,
  L,
  scales,
  ya,
  yb,
  outline = "upper",
  horizontal = FALSE
) {
  n <- L$n
  # `xn` is the position along the band, `ya`/`yb` its two boundaries across
  # it: x and y for a vertical band, y and x for a horizontal one (a ribbon
  # over `y` from `xmin` to `xmax`), which `path()`/`area()` swap back.
  xn <- rep_len(
    scales[[if (horizontal) "y" else "x"]]$map(
      L$values[[if (horizontal) "y" else "x"]]
    ),
    n
  )
  path <- function(along, across) {
    if (horizontal) {
      .xy_path(scales, across, along)
    } else {
      .xy_path(scales, along, across)
    }
  }
  area <- function(along, a, b) {
    if (horizontal) {
      .xy_area(scales, a, along, b, along)
    } else {
      .xy_area(scales, along, a, along, b)
    }
  }
  sk <- .mark_sketch(L, scales)
  fo <- .fill_and_outline(L, scales, "grey20", n)
  lwd <- .aes_param(L, "linewidth", 0.5)
  lwv <- .mapped_linewidth(L, scales, n)
  # The boundary line(s) of a series, stroked in colour `cc` at width `lw`.
  # `runs` are its x-ordered rows between missing values (`.band_runs()`):
  # one line per boundary, broken (NA) between runs, so a series stays one
  # object.
  lty <- .resolve_lty(L, scales, n)
  stroke <- function(scene, runs, cc, a, gi, lw = lwd, lt = lty[1]) {
    if (is.na(cc)) {
      return(scene)
    }
    for (yy in if (identical(outline, "both")) list(ya, yb) else list(ya)) {
      ln <- .band_join(lapply(runs, function(o) {
        path(xn[o], yy[o])
      }))
      scene <- .draw(
        scene,
        vellum::new_vl_lines_grob(
          ln$x,
          ln$y,
          sketch = .sketch_bump(sk, gi + 50L),
          gp = .gp_cached(
            col = cc,
            lwd = lw,
            lty = lt,
            alpha = gp_alpha(a)
          )
        ),
        rows = unlist(runs)
      )
    }
    scene
  }
  # One series' fill: a polygon, or -- split by missing values into several
  # runs -- one path with a sub-path per run, so the series is still a single
  # element (one key, one provenance record) that an animation tweens or
  # switches whole instead of morphing into its first run.
  fill_series <- function(scene, runs, sketch, gp) {
    polys <- lapply(runs, function(o) {
      area(xn[o], ya[o], yb[o])
    })
    g <- if (length(runs) == 1L) {
      vellum::vl_polygon_grob(
        polys[[1]]$x,
        polys[[1]]$y,
        sketch = sketch,
        gp = gp
      )
    } else {
      vellum::new_vl_path_grob(
        do.call(c, lapply(polys, `[[`, "x")),
        do.call(c, lapply(polys, `[[`, "y")),
        path_id = rep(
          seq_along(polys),
          vapply(polys, function(p) length(p$x), 1L)
        ),
        sketch = sketch,
        gp = gp
      )
    }
    # PROVENANCE: the layer rows this series draws (x-ordered, run by run).
    .draw(scene, g, rows = unlist(runs))
  }

  grad <- .paint_fill(L)
  if (!is.null(grad)) {
    # One element over the whole layer, in x order.
    runs <- .band_runs(order(xn), xn, ya, yb)
    if (!length(runs)) {
      return(scene)
    }
    scene <- fill_series(
      scene,
      runs,
      sk,
      vellum::vl_gpar(fill = grad, col = NA)
    )
    return(stroke(scene, runs, fo$col[1], NA_real_, 0L, .lwd_at(lwv, lwd, 1L)))
  }

  .check_band_style(L, scales, n)
  fill <- fo$fill
  alpha <- rep_len(.aes_alpha(L, scales, NA_real_), n)
  # The fill's own opacity: the layer alpha, or a density's default (the
  # outline keeps the layer alpha, so a density's stays opaque).
  fill_alpha <- if (.density_default_alpha(L)) {
    rep_len(.DENSITY_FILL_ALPHA, n)
  } else {
    alpha
  }

  gi <- 0L
  for (idx in .series_groups(
    L,
    n,
    list(fill = fill, alpha = alpha, col = fo$col, lty = lty)
  )) {
    runs <- .band_runs(idx[order(xn[idx])], xn, ya, yb)
    if (length(runs)) {
      scene <- fill_series(
        scene,
        runs,
        .sketch_bump(sk, gi),
        .gp_fill(fill, fill_alpha, idx[1])
      )
      scene <- stroke(
        scene,
        runs,
        fo$col[idx[1]],
        alpha[idx[1]],
        gi,
        .lwd_at(lwv, lwd, idx[1]),
        lty[idx[1]]
      )
    }
    gi <- gi + 1L
  }
  scene
}

# The runs of a band's x-ordered rows `o` between its missing values: a row
# whose x or either boundary (`ya`, `yb`, mapped) is missing ends one run and
# isn't drawn, so the band leaves a gap there, as a line does, instead of
# joining across it. Rows with every value present give one run, `o`.
.band_runs <- function(o, xn, ya, yb) {
  bad <- is.na(xn[o]) | is.na(ya[o]) | is.na(yb[o])
  if (!any(bad)) {
    return(list(o))
  }
  run <- cumsum(bad)
  unname(split(o[!bad], run[!bad]))
}

# Join the mapped paths (`.xy_path()` results) of a series' runs into one line,
# broken by a missing point between runs.
.band_join <- function(paths) {
  if (length(paths) == 1L) {
    return(paths[[1]])
  }
  gap <- vellum::vl_unit(NA_real_, "native")
  pick <- function(k) {
    out <- paths[[1]][[k]]
    for (p in paths[-1]) {
      out <- c(out, gap, p[[k]])
    }
    out
  }
  list(x = pick("x"), y = pick("y"))
}

# A polygon takes a single fill, so a filled connected mark (area, ribbon,
# density) cannot vary a continuous `fill`/`color` or `alpha` along one series:
# splitting by the per-row value -- as `.series_groups()` does for a discrete
# style -- would shatter the band into one sliver polygon per vertex. (A line
# colours per segment instead; a polygon has no segments to colour.) As ggplot2
# does, refuse it with a pointer to the fixes. A continuous value that is
# constant within each series (one value per `group`) is fine and draws as usual.
.check_band_style <- function(L, scales, n) {
  cv <- .continuous_colour(L, scales, n)
  av <- if (!is.null(scales$alpha) && is.numeric(L$values$alpha)) {
    rep_len(L$values$alpha, n)
  }
  lv <- if (!is.null(scales$linewidth) && is.numeric(L$values$linewidth)) {
    rep_len(L$values$linewidth, n)
  }
  if (is.null(cv) && is.null(av) && is.null(lv)) {
    return(invisible())
  }
  # Series = explicit `group`, then any *discrete* style still in play; the
  # continuous channels under test must not split the series themselves.
  fill <- if (is.null(cv)) {
    rep_len(.aes_colour(L, scales, "grey20", role = "fill"), n)
  }
  alpha <- if (is.null(av)) rep_len(.aes_alpha(L, scales, NA_real_), n)
  varies <- function(v, idx) length(unique(v[idx])) > 1L
  for (idx in .series_groups(L, n, list(fill = fill, alpha = alpha))) {
    bad <- c(
      if (!is.null(cv) && varies(cv, idx)) {
        if (!is.null(L$values$color)) "color" else "fill"
      },
      if (!is.null(av) && varies(av, idx)) "alpha",
      if (!is.null(lv) && varies(lv, idx)) "linewidth"
    )
    if (length(bad)) {
      fn <- .L_constructor(L)
      shape <- if (identical(L$mark, "ribbon")) "ribbon" else "area"
      cli::cli_abort(
        c(
          "{.fn {fn}} can't vary {.field {bad[[1]]}} continuously along one {shape}.",
          i = "A filled {shape} is a single polygon, so it takes one {bad[[1]]} per series.",
          i = "Map a discrete variable, set a {.field group} with one value per group, or use a constant {bad[[1]]}."
        ),
        call = NULL
      )
    }
  }
  invisible()
}

# A filled ribbon between ymin and ymax, one polygon per style group; or,
# horizontal, between xmin and xmax along y: a ribbon with an `xmin`/`xmax`
# range and no `ymin`/`ymax` is horizontal, as `.range_orient()` reads a range
# mark.
.emit_ribbon <- function(scene, L, scales) {
  n <- L$n
  va <- if (identical(.range_orient(L), "y")) "x" else "y"
  lo <- rep_len(scales[[va]]$map(L$values[[paste0(va, "min")]]), n)
  hi <- rep_len(scales[[va]]$map(L$values[[paste0(va, "max")]]), n)
  .emit_band(
    scene,
    L,
    scales,
    lo,
    hi,
    outline = "both",
    horizontal = identical(va, "x")
  )
}

# An area mark: the region between `y` and the zero baseline, or between a
# stacked `[ymin, ymax]` span when `position = "stack"`/`"fill"` set one (see
# `.position_stack`). Baseline resolution mirrors `.emit_bar`. A horizontal
# density (`.flips_xy()`) is the same along y: between `x` (or a stacked
# `[xmin, xmax]`) and the zero baseline of the x axis.
.emit_area <- function(scene, L, scales) {
  n <- L$n
  va <- .value_axis(L)
  # the span across the area: a stacked [min, max], else 0 -> the value. The
  # baseline is clamped into the finite domain so a log/sqrt scale (map(0) =
  # -Inf) still draws from the axis floor. `.emit_band` takes (near, far) =
  # (y1, y0) to match the historical polygon winding.
  vals <- L$values
  lo_d <- vals[[paste0(va, "min")]] %||% rep(0, n)
  hi_d <- vals[[paste0(va, "max")]] %||% vals[[va]]
  sc <- scales[[va]]
  y0 <- rep_len(.clamp_baseline(sc$map(lo_d), sc$domain), n)
  y1 <- rep_len(sc$map(hi_d), n)
  .emit_band(scene, L, scales, y1, y0, horizontal = identical(va, "x"))
}

# Lift the dot plot dots `i` of positions `xy` (`.xy_units()`) up their
# stacks by `dots$off` mm (`.dot_stack()`); along x under `coord_flip()`.
# `xy` passes through when `dots` is NULL (not a dot plot).
.dot_lift <- function(xy, dots, i, scales) {
  if (is.null(dots)) {
    return(xy)
  }
  up <- if (.flipped(scales)) "x" else "y"
  xy[[up]] <- xy[[up]] + vellum::vl_unit(dots$off[i], "mm")
  xy
}

# The vertices of a staircase through points already in x order, as ggplot2's
# `stairstep()` builds them: "hv" runs horizontal then vertical, "vh" vertical
# then horizontal, and "mid" rises halfway between neighbouring x values.
# `row` indexes the datum each vertex carries, as `stairstep()` carries the
# other columns: with each segment coloured and reported from its start
# (`.draw_var_width_segments()`), an "hv" riser takes the datum it rises to, a
# "vh" riser and the tread after it the datum the riser leaves, and a tooltip
# names the datum whose colour it shows. `w` indexes the datum whose width
# each vertex takes, which follows y so a tread keeps one width.
.stair_path <- function(sx, sy, dir) {
  m <- length(sx)
  ys <- rep(seq_len(m), each = 2L)
  if (identical(dir, "mid")) {
    xs <- rep(seq_len(m - 1L), each = 2L)
    mid <- (sx[-m] + sx[-1L]) / 2
    return(list(
      x = c(sx[1L], mid[xs], sx[m]),
      y = sy[ys],
      row = c(1L, xs, m),
      w = ys
    ))
  }
  if (identical(dir, "vh")) {
    xs <- ys[-2L * m]
    ys <- c(1L, rep(seq_len(m)[-1L], each = 2L))
  } else {
    ys <- ys[-2L * m]
    xs <- c(1L, rep(seq_len(m)[-1L], each = 2L))
  }
  list(x = sx[xs], y = sy[ys], row = xs, w = ys)
}

# A staircase line: the points of each series are expanded into the stairs of
# `.stair_path()` before drawing. A layer whose stat ran along y
# (`orientation = "y"`, a `mark_ecdf(y = )`) is ordered by y and stepped with
# x and y swapped, as ggplot2's `geom_step()` steps a flipped layer.
.emit_step <- function(scene, L, scales) {
  n <- L$n
  if (
    isTRUE(L$stat_params$auto) && n > .DATASHADE_AUTO && .can_datashade(scales)
  ) {
    return(.emit_line_datashade(scene, L, scales, step = TRUE))
  }
  xn <- rep_len(scales$x$map(L$values$x), n)
  yn <- rep_len(scales$y$map(L$values$y), n)
  col <- rep_len(.aes_colour(L, scales, "black"), n)
  alpha <- rep_len(.aes_alpha(L, scales, NA_real_), n)
  lty <- .resolve_lty(L, scales, n)
  lwd <- .aes_param(L, "linewidth", 1.5)
  lwv <- .mapped_linewidth(L, scales, n)
  cv <- .continuous_colour(L, scales, n)
  cm <- .colour_missing(L, scales$color, n)
  dir <- L$stat_params$direction %||% "hv"
  flip <- identical(L$stat_params$orientation, "y")
  sk <- .mark_sketch(L, scales)

  gi <- 0L
  for (idx in .series_groups(
    L,
    n,
    list(col = if (is.null(cv)) col, alpha = alpha, lty = lty)
  )) {
    o <- idx[order(if (flip) yn[idx] else xn[idx])]
    # Rows at either end of the series whose width or colour is missing are
    # removed before the stairs are built, as ggplot2 removes them before
    # `stairstep()`; trimming the stair vertices afterwards would keep the
    # tread or riser a removed row shares with its neighbour.
    known <- rep_len(
      (if (is.null(lwv)) TRUE else is.finite(lwv[o])) &
        !(if (is.null(cm)) FALSE else cm[o]),
      length(o)
    )
    if (!any(known)) {
      next
    }
    kept <- which(known)
    o <- o[kept[1L]:kept[length(kept)]]
    sx <- xn[o]
    sy <- yn[o]
    m <- length(sx)
    gcv <- .varying_colour(cv, o)
    ew <- if (!is.null(lwv)) {
      lwv[o]
    } else if (!is.null(gcv)) {
      rep(lwd, m)
    }
    ec <- if (!is.null(gcv)) gcv[o]
    if (m >= 2) {
      if (flip) {
        st <- .stair_path(sy, sx, dir)
        ex <- st$y
        ey <- st$x
      } else {
        st <- .stair_path(sx, sy, dir)
        ex <- st$x
        ey <- st$y
      }
      # The width follows the coordinate that holds across a tread, so a tread
      # is drawn at its own datum's width and only the riser blends.
      if (!is.null(ew)) {
        ew <- ew[st$w]
      }
      er <- o[st$row]
      if (!is.null(ec)) ec <- ec[st$row]
    } else {
      ex <- sx
      ey <- sy
      er <- o
    }
    if (!is.null(ew)) {
      scene <- .draw_var_width_line(
        scene,
        scales,
        ex,
        ey,
        ew,
        er,
        .gp_stroke(col, alpha, o[1], lwd, lty),
        .sketch_bump(sk, gi),
        cv = ec
      )
      gi <- gi + 1L
      next
    }
    ln <- .xy_path(scales, ex, ey)
    scene <- .draw(
      scene,
      vellum::new_vl_lines_grob(
        ln$x,
        ln$y,
        sketch = .sketch_bump(sk, gi),
        gp = .gp_stroke(col, alpha, o[1], lwd, lty)
      ),
      # PROVENANCE: `o` are the layer rows this staircase draws (x-ordered,
      # or y-ordered when flipped).
      rows = o
    )
    gi <- gi + 1L
  }
  scene
}

# A group summary region (ellipse / convex hull): one closed polygon per group
# `.piece`. Stroked by the `color` aesthetic; filled only when a `fill` is
# mapped or set (so the ggplot2 default -- an unfilled boundary -- holds). The
# `.piece` grouping comes from the stat; each polygon draws its own vertices.
#
# PROVENANCE: `rows = idx` records the polygon's own vertices; when the layer
# maps a discrete colour/fill, each vertex also carries its series key
# ("<aes>:<value>") in `meta$legend` (via `.legend_membership`), which is the
# cross-layer hook a host uses to link a region to its group's points.
.emit_region <- function(scene, L, scales) {
  n <- L$n
  if (!n) {
    return(scene)
  }
  xn <- rep_len(scales$x$map(L$values$x), n)
  yn <- rep_len(scales$y$map(L$values$y), n)
  stroke <- rep_len(
    .aes_colour(L, scales, "#3366bb", fill_fallback = FALSE),
    n
  )
  # Fill only when the layer supplies one; otherwise draw an unfilled boundary.
  # A constant paint (gradient/pattern) fill is substituted at the gp below, not
  # carried in the per-row colour vector (which `rep_len` would corrupt).
  paint <- .paint_fill(L)
  fillv <- if (!is.null(L$values$fill)) {
    scales$fill$map(L$values$fill)
  } else if (!is.null(L$params$fill) && is.null(paint)) {
    L$params$fill
  } else {
    NA
  }
  fillv <- rep_len(fillv, n)
  alpha <- rep_len(.aes_alpha(L, scales, NA_real_), n)
  lwd <- .aes_param(L, "linewidth", 1)
  lwv <- .mapped_linewidth(L, scales, n)
  piece <- L$values$.piece
  sk <- .mark_sketch(L, scales)
  gi <- 0L
  # split once (first-appearance order) instead of a which() rescan per piece.
  for (idx in split(seq_along(piece), factor(piece, levels = unique(piece)))) {
    i0 <- idx[1]
    xy <- .xy_path(scales, xn[idx], yn[idx])
    scene <- .draw(
      scene,
      vellum::vl_polygon_grob(
        xy$x,
        xy$y,
        sketch = .sketch_bump(sk, gi),
        gp = vellum::vl_gpar(
          fill = .pattern_at(L, scales, i0) %||% .paint_or(L, fillv[i0]),
          col = stroke[i0],
          lwd = .lwd_at(lwv, lwd, i0),
          alpha = gp_alpha(alpha[i0])
        )
      ),
      rows = idx
    )
    gi <- gi + 1L
  }
  scene
}
