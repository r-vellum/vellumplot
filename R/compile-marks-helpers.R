#' @include classes.R
NULL

# Mark emitters: shared aesthetic helpers and coordinate transforms.

# Group row indices by the tuple of gpar-borne style fields, mirroring
# `vellum:::.gv_groups`: a batched grob carries a single gpar, so rows that must
# differ in fill/col/alpha/lwd have to be emitted as separate grobs. Geometry-
# borne aesthetics (size, shape, x, y) are vectorised and do NOT force a split.
# Continuous colour is already quantized upstream, so the group count is bounded.
.style_groups <- function(n, fields) {
  fields <- fields[!vapply(fields, is.null, logical(1))]
  # Fast path: with no styling fields, or when every field is constant (the
  # common large-n case of a single colour/alpha), there is exactly one group.
  # Skip the O(n) rep_len + paste + split entirely.
  if (
    !length(fields) ||
      all(vapply(fields, function(v) length(unique(v)) <= 1L, logical(1)))
  ) {
    return(list(seq_len(n)))
  }
  codes <- lapply(fields, function(v) {
    v <- rep_len(v, n)
    match(v, unique(v))
  })
  # One id per style tuple. The groups come in the order `split()`
  # gives the tuples' code strings ("<code>\036<code>..."), built once per
  # tuple rather than per row: their first appearances are those of the rows,
  # so `as.factor()` orders them the same way.
  combo <- .combo_id(codes)
  first <- which(!duplicated(combo))
  label <- do.call(paste, c(lapply(codes, `[`, first), sep = "\036"))
  pos <- match(label, levels(as.factor(label)))
  .split_rows(pos[combo], length(label))
}

# Row groups for a *connected* mark (line, step, area, ribbon, smooth, text
# path): one series per `.group_key()` level when the layer declares an explicit
# `group`, each then split by style tuple exactly as `.style_groups()` would --
# so `group = id` draws one polyline per id even when every id shares a colour,
# and a discrete colour varying within an id still breaks it into styled runs.
# Without an explicit `group` the key is the interaction of the discrete
# styling aesthetics, which the style split usually already separates: then
# this is `.style_groups()` unchanged (same groups, same order, same output).
# Only when the key splits a style group further -- it includes an aesthetic
# the mark does not style by, e.g. a `linetype` on a smooth's ribbon -- is each
# style group split by key level too, so two series never join into one path.
.series_groups <- function(L, n, fields) {
  piece <- L$values$.piece
  if (is.null(L$values$group) && is.null(L$params$group) && is.null(piece)) {
    groups <- .style_groups(n, fields)
    g <- .group_key(L)
    if (is.null(g) || length(groups) == 1L && length(unique(g)) <= 1L) {
      return(groups)
    }
    g <- rep_len(as.character(g), n)
    pure <- vapply(groups, function(i) length(unique(g[i])) <= 1L, logical(1))
    if (all(pure)) {
      return(groups)
    }
    out <- list()
    for (idx in groups) {
      for (j in unname(split(idx, match(g[idx], unique(g[idx]))))) {
        out[[length(out) + 1L]] <- j
      }
    }
    return(out)
  }
  g <- .group_key(L)
  g <- if (is.null(g)) rep("", n) else rep_len(as.character(g), n)
  # A stat that fits several lines per group (`mark_quantile()`) marks each
  # with a `.piece`: one series per (group, piece).
  if (!is.null(piece)) {
    g <- paste(g, rep_len(piece, n), sep = "\r")
  }
  fields <- fields[!vapply(fields, is.null, logical(1))]
  # Recycle each field once, not once per series: with thousands of series a
  # per-series `rep_len()` copies every full-length field again each time. A
  # field holding one value throughout is kept as that value, so the per-series
  # style split skips it.
  fields <- lapply(fields, function(v) {
    if (length(v) <= 1L) {
      v
    } else if (length(unique(v)) == 1L) {
      v[1L]
    } else {
      rep_len(v, n)
    }
  })
  out <- list()
  for (idx in unname(split(seq_len(n), match(g, unique(g))))) {
    sub <- lapply(fields, function(v) if (length(v) > 1L) v[idx] else v)
    for (j in .style_groups(length(idx), sub)) {
      out[[length(out) + 1L]] <- idx[j]
    }
  }
  out
}

# The raw per-row values of a *continuous* (or binned) mapped colour, or NULL. A
# connected mark must not split its series on these -- each vertex would become
# its own one-point series and the line would vanish -- so it keeps the series
# whole and colours it per segment instead (`.draw_var_width_segments(cv = )`).
.continuous_colour <- function(L, scales, n) {
  ch <- if (!is.null(L$values$color)) "color" else "fill"
  v <- L$values[[ch]]
  type <- scales[[ch]]$type
  if (
    is.null(v) ||
      is.null(type) ||
      !type %in% c("continuous", "binned") ||
      !is.numeric(v)
  ) {
    return(NULL)
  }
  rep_len(as.numeric(v), n)
}

# `cv` (from `.continuous_colour()`) if it varies over the series rows `idx`,
# else NULL. A series whose continuous colour holds constant (one value per
# `group`, as contour levels are) needs no per-segment colouring: its mapped row
# colour is already right, so it draws as one plain path, not a segment each.
.varying_colour <- function(cv, idx) {
  if (is.null(cv) || length(unique(cv[idx])) <= 1L) {
    return(NULL)
  }
  cv
}

# Resolve a layer's mark colour: a mapped colour channel (via the trained colour
# scale), a constant colour param, or the supplied default. `fill_fallback` lets
# `fill` stand in for `color` (true for fill-based marks; false for text/label,
# where `fill` is the label background, not the ink colour). The default is the
# theme's version of the built-in one (`.geom_paint()`), for a stroke or, for a
# filled mark, a fill (`role`).
.aes_colour <- function(
  L,
  scales,
  default,
  fill_fallback = TRUE,
  role = "colour"
) {
  if (!is.null(scales$color) && !is.null(L$values$color)) {
    return(scales$color$map(L$values$color))
  }
  if (fill_fallback && !is.null(scales$fill) && !is.null(L$values$fill)) {
    return(scales$fill$map(L$values$fill))
  }
  # A paint-valued `fill` (gradient/pattern) is not a per-row colour: ignore it
  # here (the emitter substitutes it at the `vl_gpar(fill = )` site via
  # `.paint_or()`), so this returns a plain colour the row vector / grouping needs.
  # `fill = NA` (no fill) gives no outline or point colour to fall back on;
  # as the fill itself (`role = "fill"`) it stays no fill
  no_fill <- .is_na_constant(L$params$fill) && !identical(role, "fill")
  fillp <- if (.is_paint(L$params$fill) || no_fill) {
    NULL
  } else {
    L$params$fill
  }
  if (fill_fallback) {
    L$params$color %||% fillp %||% .geom_paint(default, role)
  } else {
    L$params$color %||% .geom_paint(default, role)
  }
}

# Per row of layer `L` (`n` rows), is its mapped colour missing through the
# colour scale `sc`: an `NA` the scale's `na.value = NA` gives a missing or
# censored value? NULL when `L` maps no colour. The marks ggplot2 needs a
# colour for (a point; a line or step at a series end) draw no such row, and
# `.panel_size_drops()` counts it in the "Removed n rows" warning.
.colour_missing <- function(L, sc, n = L$n) {
  .mapped_missing(L$values$color, sc, n)
}

# Per row of layer `L` (`n` rows), is its shape missing: a mapped value
# the shape scale `sc` maps to NA (a missing value, or one outside the
# limits, with no `na.value`), or a constant `shape = NA`? NULL when `L`
# maps no shape and sets none. A point draws no such row, as in ggplot2, and
# `.panel_size_drops()` counts it in the "Removed n rows" warning.
.shape_missing <- function(L, sc, n = L$n) {
  if (is.null(L$values$shape) && .is_na_constant(L$params$shape)) {
    return(rep(TRUE, n))
  }
  .mapped_missing(L$values$shape, sc, n)
}

# Is `x` a constant set to NA (`shape = NA`)?
.is_na_constant <- function(x) {
  length(x) == 1L && is.atomic(x) && is.na(x)
}

# Per row, does the scale `sc` map the values `v` (one, or one per row of
# `n`) to NA? NULL without a scale or values.
.mapped_missing <- function(v, sc, n) {
  if (is.null(sc) || is.null(v) || !length(v) %in% c(1L, n)) {
    return(NULL)
  }
  is.na(rep_len(sc$map(v), n))
}

# Resolve a per-row *fill* colour, preferring the `fill` channel over `color`
# (the mirror of `.aes_colour`, which prefers `color`). For a polygon the fill
# and stroke are distinct channels: a constant `color` sets the border and must
# never leak into the fill. Mapped `fill` wins, then mapped `color`; as a
# constant, `fill` (a plain colour, not a paint) then `default` -- never `color`.
.aes_fill_colour <- function(L, scales, default) {
  if (!is.null(scales$fill) && !is.null(L$values$fill)) {
    return(scales$fill$map(L$values$fill))
  }
  if (!is.null(scales$color) && !is.null(L$values$color)) {
    return(scales$color$map(L$values$color))
  }
  fillp <- if (.is_paint(L$params$fill)) NULL else L$params$fill
  fillp %||% .geom_paint(default, "fill")
}

# Per-row fill and outline of a filled mark (bar, histogram, tile, rect, area,
# ribbon, density, polygon, hex, crossbar, pie) with ggplot2's semantics: `fill`
# fills and `color` outlines (no outline unless a `color` is given). A `color`
# with no `fill` at all fills the shape instead -- vellumplot's long-standing
# shorthand, kept for back-compat -- so `color = g` alone still paints the
# shapes. A paint `fill` (gradient/pattern) counts as a fill; the
# emitter substitutes it at the gp via `.paint_or()`. Returns `fill` and `col`
# vectors of length `n` (`col` is NA where there is no outline).
.fill_and_outline <- function(L, scales, default, n = L$n) {
  has_fill <- !is.null(L$values$fill) || !is.null(L$params$fill)
  has_col <- !is.null(L$values$color) || !is.null(L$params$color)
  if (!has_fill) {
    return(list(
      fill = rep_len(.aes_colour(L, scales, default, role = "fill"), n),
      col = rep_len(NA_character_, n)
    ))
  }
  col <- if (!has_col) {
    NA_character_
  } else if (!is.null(L$values$color) && !is.null(scales$color)) {
    scales$color$map(L$values$color)
  } else {
    L$params$color %||% NA_character_
  }
  # the fill comes from `fill` alone: a mapped `color` beside a constant `fill`
  # outlines, it never leaks into the fill
  fill <- if (!is.null(L$values$fill) && !is.null(scales$fill)) {
    scales$fill$map(L$values$fill)
  } else {
    .plain_fill_param(L) %||% .geom_paint(default, "fill")
  }
  list(
    fill = rep_len(fill, n),
    col = rep_len(col, n)
  )
}

# The outline vector for `.emit_rect_groups(col = )`: NULL when nothing is
# outlined, so an unoutlined mark keeps its plain fill-only gp.
.outline_or_null <- function(col) if (!all(is.na(col))) col

# A fill value can be a constant *paint* (a gradient, a tile pattern, or a
# vector hatch from `pattern_hatch()`), not just a colour.
.is_paint <- function(x) {
  inherits(x, c("vellum_gradient", "vellum_pattern", "vellum_hatch"))
}

.aes_param <- function(L, name, default) L$params[[name]] %||% default

# The text element a mark's own labels (chord, sankey, treemap / sunburst /
# circle-pack, scale bar) are set in at `fontsize`: the theme's base text
# family, face and weight (`.text_font_of()`), unless the layer sets its own
# `family` / `fontface`. A layer's own `fontface` replaces the
# theme's face and its weight: `fontface = "plain"` on a light or heavy brand
# draws the plain face, not the brand's weight.
#
# `face` is a face the label always draws in (venn set names and the compass
# "N" are bold): it replaces the theme's face but keeps its family and
# weight, so a heavy brand stays heavy and a light one is lifted to bold
# (`.el_weight()`). A layer's own `fontface` still wins.
.mark_text_el <- function(fontsize, L = NULL, face = NULL) {
  font <- .ctx_plot()$paint$font
  own_face <- .aes_param(L, "fontface", NULL)
  .element_text(
    size = fontsize,
    family = .aes_param(L, "family", font$family),
    face = own_face %||% face %||% font$face,
    weight = if (is.null(own_face)) font$weight
  )
}

# The gpar for a mark label: `.mark_text_el()`'s font plus a colour. With no
# theme font set this is `vl_gpar(fontsize =, col =)` exactly, so a
# default-font plot is unchanged.
.mark_gpar_text <- function(fontsize, col = NULL, L = NULL, face = NULL) {
  el <- .mark_text_el(fontsize, L, face)
  vellum::vl_gpar(
    fontsize = fontsize,
    col = col,
    fontfamily = el@family,
    fontface = el@face,
    fontweight = .el_weight(el)
  )
}

# A checked `vl_gpar()` of these arguments, built once per distinct set of
# values and reused: a layer of thousands of series usually shares a handful
# of styles, and building and validating a gpar costs more than the rest of a
# series' grob. The checked constructor still sees every distinct style, so a
# bad colour or opacity fails as it would without the memo. A gpar is never
# modified in place, so one object can serve every series.
.gp_memo <- new.env(parent = emptyenv())
.gp_cached <- function(...) {
  args <- list(...)
  key <- rlang::hash(args)
  gp <- .gp_memo[[key]]
  if (is.null(gp)) {
    gp <- do.call(vellum::vl_gpar, args)
    if (length(.gp_memo) >= 10000L) {
      rm(list = ls(.gp_memo, all.names = TRUE), envir = .gp_memo)
    }
    assign(key, gp, envir = .gp_memo)
  }
  gp
}

# Resolve a per-group alpha for a `vl_gpar`: `NA` means "no alpha set" (the mark's
# native opacity), which vellum expects as `NULL` rather than `NA`.
gp_alpha <- function(a) if (is.na(a)) NULL else a

# The gpar for a filled mark's style group `i` (fill from the group's colour, no
# stroke, per-group alpha). Shared by the filled marks (band/bar/tile).
.gp_fill <- function(fill, alpha, i, paint = NULL) {
  .gp_cached(
    fill = paint %||% fill[i],
    col = NA,
    alpha = gp_alpha(alpha[i])
  )
}

# The gpar for a stroked mark's style group `i`: per-group colour + alpha, a
# shared line width, and an optional per-group line type (`lty = NULL` omits it,
# matching an unset linetype). Shared by the stroked marks
# (line/step/contour/segment/rug).
.gp_stroke <- function(col, alpha, i, lwd, lty = NULL) {
  .gp_cached(
    col = col[i],
    lwd = lwd,
    lty = if (is.null(lty)) NULL else lty[i],
    alpha = gp_alpha(alpha[i])
  )
}

# Clamp a mapped baseline into the finite trained span. On a log/sqrt y scale the
# zero baseline maps to -Inf/NaN (`map(0)`), which yields degenerate bars/areas;
# pin any non-finite (or out-of-range) baseline to the nearest edge of the
# domain. `min`/`max` (not `domain[1]`) so a reversed, decreasing domain works.
.clamp_baseline <- function(v, domain) {
  if (is.null(domain)) {
    return(v)
  }
  lo <- min(domain)
  hi <- max(domain)
  v[!is.finite(v)] <- lo
  pmin(pmax(v, lo), hi)
}

# Map a rectangle bound to native coords, resolving `-Inf`/`Inf` to the panel
# edge (mirrors ggplot2's `annotate("rect", xmin = -Inf, ...)` full-panel band).
# Infinities are substituted *before* mapping so a log/sqrt scale, where
# `map(-Inf)` would be `NaN`, still lands on the edge. Finite bounds keep their
# usual behaviour -- drawn full-size and clipped by the panel viewport, not
# clamped. `-Inf`/`Inf` map to the low/high native edge positionally; on a
# reversed axis this mirrors the band, an accepted edge case.
.bound_native <- function(v, scale) {
  lo <- min(scale$domain)
  hi <- max(scale$domain)
  out <- rep(NA_real_, length(v))
  neg <- !is.na(v) & v == -Inf
  pos <- !is.na(v) & v == Inf
  fin <- is.finite(v)
  out[neg] <- lo
  out[pos] <- hi
  if (any(fin)) {
    out[fin] <- scale$map(v[fin])
  }
  out
}

# A constant paint fill value on a layer (from `fill = vl_linear_gradient(...)` or a
# `pattern_*()` builder), or NULL. When present, a filled mark paints its shapes
# with the paint rather than a per-row colour vector (a single value, not mapped).
.paint_fill <- function(L) {
  f <- L$params$fill
  if (.is_paint(f)) f else NULL
}

# Substitute a layer's constant paint fill for a resolved colour at a
# `vl_gpar(fill = )` site; returns the colour unchanged when there is no paint.
.paint_or <- function(L, col) .paint_fill(L) %||% col

# Per-row grouping key for a mapped `pattern` aesthetic (the trained level), or
# NULL when the layer has no pattern channel. Added to a fill mark's style
# grouping so each level draws with its own texture.
.aes_pattern_key <- function(L, scales, n) {
  if (!is.null(scales$pattern) && !is.null(L$values$pattern)) {
    rep_len(scales$pattern$map(L$values$pattern), n)
  }
}

# The `vellum_pattern` for the group whose representative row `i` has key
# `pkey[i]`, or NULL when there is no pattern mapping.
.pattern_obj <- function(scales, pkey, i) {
  if (is.null(pkey)) {
    return(NULL)
  }
  scales$pattern$objs[[pkey[i]]]
}

# The mapped `vellum_pattern` for layer row `i` (or NULL) -- the convenience used
# by the per-group emitters (boxplot / violin / ridgeline / halfeye / hull) whose
# fill is resolved one representative row at a time.
.pattern_at <- function(L, scales, i) {
  .pattern_obj(scales, .aes_pattern_key(L, scales, L$n), i)
}

# Resolve a layer's point size (mm): a mapped size channel (via the trained size
# scale), a constant size param, or the supplied default.
.aes_size <- function(L, scales, default) {
  if (!is.null(scales$size) && !is.null(L$values$size)) {
    return(scales$size$map(L$values$size))
  }
  L$params$size %||% default
}

# Resolve a layer's point shape: a mapped shape channel (via the trained shape
# scale), a constant shape param, or the supplied default.
.aes_shape <- function(L, scales, default) {
  if (!is.null(scales$shape) && !is.null(L$values$shape)) {
    return(scales$shape$map(L$values$shape))
  }
  # a constant ggplot2 shape code (`shape = 1`) names its marker
  .pch_to_shape(L$params$shape) %||% default
}

# vellum's built-in point-marker shapes; anything else a `shape` resolves to is
# taken to be an SVG icon (a path `d` string, or a `.svg` file).
.BUILTIN_SHAPES <- c(
  "circle",
  "square",
  "triangle",
  "diamond",
  "plus",
  "cross",
  "triangle_down",
  "star",
  # vellumplot's composite markers (`.marker_grobs()`)
  "square_cross",
  "asterisk",
  "diamond_plus",
  "circle_plus",
  "triangles",
  "square_plus",
  "circle_cross",
  "square_triangle"
)

# Split resolved shapes into vellum's marker and a paint style:
# "solid" for a plain marker (filled with the point colour), "open" for
# "<marker> open" (outline only, in the point colour) and "filled" for
# "<marker> filled" (ggplot2's bordered shapes 21-25: `fill` inside a `color`
# outline). Two more styles keep ggplot2's solid pch codes apart:
# "bare" for "<marker> bare" (filled, with no outline: pch 15-18, which R
# draws without a border) and "small" for "<marker> small" (pch 20, the
# bullet: a solid marker at 2/3 the size of pch 19). Anything else (an SVG
# icon) is passed through as a solid marker.
.shape_parts <- function(shape) {
  shape <- as.character(shape)
  # A layer holds few distinct shapes but may hold millions of rows: parse each
  # distinct value once and index the result back onto the rows.
  u <- unique(shape)
  m <- regmatches(u, regexec("^(.+) (open|filled|bare|small)$", u))
  base <- vapply(m, function(z) if (length(z)) z[2] else NA_character_, "")
  ok <- !is.na(base) & base %in% .BUILTIN_SHAPES
  style <- rep("solid", length(u))
  style[ok] <- vapply(m[ok], `[`, "", 3L)
  marker <- u
  marker[ok] <- base[ok]
  if (length(u) == length(shape)) {
    return(list(marker = marker, style = style))
  }
  i <- match(shape, u)
  list(marker = marker[i], style = style[i])
}

# The fill of points drawn with `style` (`.shape_parts()`): the solid fill
# `solid` (the point colour), none for an open shape, and `bordered` (the
# `fill` aesthetic, NA when unset, as in ggplot2) for a bordered one.
.shape_fill <- function(style, solid, bordered) {
  n <- length(style)
  out <- rep_len(solid, n)
  out[style == "open"] <- NA_character_
  hit <- style == "filled"
  out[hit] <- rep_len(bordered, n)[hit]
  out
}

# The outline of points drawn with `style` (`.shape_parts()`): `col`, or none
# for a "bare" marker (pch 15-18).
.shape_col <- function(style, col) {
  out <- rep_len(col, length(style))
  out[style == "bare"] <- NA_character_
  out
}

# R's graphics engine (`GESymbol()`) draws its symbols from a radius `r`
# (0.375 of the font size) that is the circle's radius and the open and solid
# squares' half side -- as vellum's markers take their size -- but scales the
# others: every triangle (pch 2, 6, 17, 24, 25) has circumradius
# `TRC0 * r`, sqrt(4 pi / (3 sqrt(3))), the size whose area matches the
# circle's, where vellum's triangle has circumradius `r`; the open diamond
# (5, 9) has half-diagonal sqrt(2) r and the bordered one (23) `DMDC * r`,
# sqrt(pi / 4) sqrt(2), while the solid 18 keeps `r`; the bordered square (22)
# has half side `SQRC * r`, sqrt(pi / 4), equal in area to the circle; and the
# plus (3) and cross (4) reach sqrt(2) r and r along the axes and diagonals,
# sqrt(2) times vellum's. The composite pch 7-14 size their parts themselves
# (`.COMPOSITE_PARTS`). The bullet (20, "small") has radius 0.25 against
# 0.375, 2/3 of the circle's.
.PCH_SIZE_FACTORS <- c(
  "triangle open" = sqrt(4 * pi / (3 * sqrt(3))),
  "triangle bare" = sqrt(4 * pi / (3 * sqrt(3))),
  "triangle filled" = sqrt(4 * pi / (3 * sqrt(3))),
  "triangle_down open" = sqrt(4 * pi / (3 * sqrt(3))),
  "triangle_down bare" = sqrt(4 * pi / (3 * sqrt(3))),
  "triangle_down filled" = sqrt(4 * pi / (3 * sqrt(3))),
  "diamond open" = sqrt(2),
  "diamond filled" = sqrt(pi / 4) * sqrt(2),
  "square filled" = sqrt(pi / 4),
  "plus open" = sqrt(2),
  "cross open" = sqrt(2)
)

# The size factor of points drawn as `marker` with `style` (`.shape_parts()`):
# a ggplot2 shape code is drawn at R's size for it (`.PCH_SIZE_FACTORS`), the
# bullet ("small") at 2/3, and a plain named marker or an SVG icon at its size.
.shape_size_factor <- function(style, marker = NULL) {
  f <- ifelse(style == "small", 2 / 3, 1)
  if (!is.null(marker)) {
    k <- .PCH_SIZE_FACTORS[paste(marker, style)]
    hit <- !is.na(k)
    f[hit] <- k[hit]
  }
  unname(f)
}

# vellumplot's composite markers, drawn from vellum primitives: R's
# pch 7 to 14 overlay two glyphs. Each part is a vellum marker at a size
# factor of the point's radius `r` -- R's sizes, as `.PCH_SIZE_FACTORS` gives
# them for the single glyphs: an open square or circle of radius `r`, a
# diamond of half-diagonal sqrt(2) r, a plus reaching `r` (pch 10, 12) or
# sqrt(2) r (pch 8, 9) along the axes, a cross reaching the square's corners
# (sqrt(2) times vellum's) -- or "tri11" / "tri14", the triangles of pch 11
# and 14, which are not equilateral and draw as paths (`.marker_path_xy()`).
.COMPOSITE_PARTS <- list(
  square_cross = list(square = 1, cross = sqrt(2)),
  asterisk = list(plus = sqrt(2), cross = sqrt(2)),
  diamond_plus = list(diamond = sqrt(2), plus = sqrt(2)),
  circle_plus = list(circle = 1, plus = 1),
  triangles = list(tri11 = 1),
  square_plus = list(square = 1, plus = 1),
  circle_cross = list(circle = 1, cross = sqrt(2)),
  square_triangle = list(square = 1, tri14 = 1)
)
.COMPOSITE_SHAPES <- names(.COMPOSITE_PARTS)

# The vertices (multiples of the radius `r`, y up) and sub-path ids of R's
# non-equilateral triangle glyphs (`GESymbol()`): pch 11's two triangles, with
# apexes at `TRC0 * r` above and below the centre, bases at `0.75 * TRC0 * r`
# and half width `TRC1 * r` -- taller than a regular star of David -- and pch
# 14's triangle on the square's base corners with its apex at the top middle.
.marker_path_xy <- function(part) {
  trc0 <- sqrt(4 * pi / (3 * sqrt(3)))
  switch(
    part,
    tri11 = list(
      x = trc0 * sqrt(3) / 2 * c(0, 1, -1, 0, 1, -1),
      y = trc0 * c(-1, 0.75, 0.75, 1, -0.75, -0.75),
      id = rep(1:2, each = 3L)
    ),
    tri14 = list(x = c(-1, 0, 1), y = c(-1, 1, -1), id = rep(1L, 3L))
  )
}

# The grobs that draw markers `shape` (built-in markers, `.shape_parts()`'s
# `marker`) of radius `size` (mm) at `x`, `y` (units), as
# `list(list(i =, grob =), ...)`: `i` the points each grob draws (for its
# provenance rows). vellum's own markers are one `vl_points_grob()`; a composite
# marker (`.COMPOSITE_PARTS`) is one `vl_points_grob()` per marker part over the
# same points, and a `vl_path_grob()` per point for a triangle part. `col`,
# `fill`, `alpha` and `lty`, when given, are per-point values over `gp`'s, so
# points of many colours, opacities and line types stay one grob and paint in
# row order.
.marker_grobs <- function(
  x,
  y,
  size,
  shape,
  sketch = NULL,
  gp = NULL,
  col = NULL,
  fill = NULL,
  alpha = NULL,
  lty = NULL
) {
  n <- length(shape)
  size <- rep_len(size, n)
  gp <- gp %||% vellum::vl_gpar()
  if (!is.null(col)) {
    col <- rep_len(col, n)
  }
  if (!is.null(fill)) {
    fill <- rep_len(fill, n)
  }
  if (!is.null(alpha)) {
    alpha <- rep_len(alpha, n)
  }
  if (!is.null(lty)) {
    lty <- rep_len(lty, n)
  }
  pts <- function(i, marker, f = 1) {
    list(
      i = i,
      grob = vellum::vl_points_grob(
        x[i],
        y[i],
        size = vellum::vl_unit(size[i] * f, "mm"),
        shape = marker,
        sketch = sketch,
        gp = gp,
        col = .one_or_all(col[i]),
        fill = .one_or_all(fill[i]),
        lty = if (!is.null(lty)) .one_or_all(lty[i]),
        alpha = .elem_alpha(alpha[i])
      )
    )
  }
  out <- list()
  plain <- which(!shape %in% .COMPOSITE_SHAPES)
  if (length(plain)) {
    out <- list(pts(plain, .one_or_all(shape[plain])))
  }
  for (cs in intersect(.COMPOSITE_SHAPES, shape)) {
    hit <- which(shape == cs)
    parts <- .COMPOSITE_PARTS[[cs]]
    for (part in names(parts)) {
      xy <- .marker_path_xy(part)
      if (is.null(xy)) {
        out <- c(out, list(pts(hit, part, parts[[part]])))
        next
      }
      # One path per point, as R strokes each glyph on its own: a shared path
      # would paint overlapping strokes once under a translucent colour and
      # lose each point's own provenance. What is per point is only the grob;
      # the offsets are summed for all the points at once, and the points
      # sharing a style share one gpar.
      m <- length(xy$x)
      nh <- length(hit)
      at <- rep(hit, each = m)
      xs <- x[at] + vellum::vl_unit(rep(xy$x, nh) * size[at], "mm")
      ys <- y[at] + vellum::vl_unit(rep(xy$y, nh) * size[at], "mm")
      styles <- Filter(Negate(is.null), list(col, fill, alpha, lty))
      style <- if (length(styles)) {
        .combo_id(lapply(styles, `[`, hit))
      } else {
        rep(1L, nh)
      }
      gps <- lapply(match(seq_len(max(style)), style), function(j) {
        k <- hit[j]
        gk <- gp
        if (!is.null(col)) {
          gk@col <- col[k]
        }
        if (!is.null(fill)) {
          gk@fill <- fill[k]
        }
        if (!is.null(alpha) && !is.na(alpha[k])) {
          gk@alpha <- alpha[k]
        }
        if (!is.null(lty)) {
          gk@lty <- lty[k]
        }
        gk
      })
      tri <- vector("list", nh)
      for (j in seq_len(nh)) {
        s <- (j - 1L) * m + seq_len(m)
        tri[[j]] <- list(
          i = hit[j],
          grob = vellum::new_vl_path_grob(
            xs[s],
            ys[s],
            path_id = xy$id,
            sketch = sketch,
            gp = gps[[style[j]]]
          )
        )
      }
      out <- c(out, tri)
    }
  }
  out
}

# A per-element colour vector as a grob constructor's `col`/`fill` takes it:
# its one value when every element shares it (stored in the grob's gpar, as a
# single colour always was), else the vector. NULL stays NULL.
.one_or_all <- function(v) {
  if (length(v) <= 1L) {
    return(v)
  }
  # Comparing with the first value skips the hashing `unique()` does over a
  # million colours. A vector with a missing value takes `unique()`, which
  # counts NA as one value, and so does a classed one, whose `!=` may mean
  # something else.
  plain <- is.atomic(v) && !is.object(v) && !anyNA(v)
  same <- if (plain) !any(v != v[1L]) else length(unique(v)) == 1L
  if (same) v[1L] else v
}

# Per-element opacities as a grob constructor's `alpha` takes them, or NULL
# when none is set (every one missing: the viewport's opacity stands). Like
# `.one_or_all()`, one shared value goes into the grob's gpar.
.elem_alpha <- function(a) {
  if (is.null(a) || all(is.na(a))) {
    return(NULL)
  }
  .one_or_all(a)
}

# A per-segment style vector for `vl_segments_grob()` (`col`, `lwd`, `lty`,
# `alpha`), or NULL when every segment shares one value. `vl_segments_grob()`
# strokes each segment on its own once a style is given per segment, so a
# shared value stays in the gpar (`.gp_stroke()` puts the first one there) and
# the segments keep drawing as one stroke.
.varying <- function(v) {
  if (length(unique(v)) > 1L) v
}

# Is `style` a plain solid marker, filled and outlined in one colour (or not
# outlined at all), rather than an open or a bordered one?
.shape_plain <- function(style) {
  style %in% c("solid", "bare", "small")
}

# For each resolved shape, the SVG path `d` to draw it as a vector icon, or NA
# for a built-in marker. Any non-builtin string other than a `.svg` file is
# taken to be a `d` already; see `.shape_svg()` for files.
.shape_svg_d <- function(shape) {
  .shape_svg(shape)$d
}

# For each resolved shape, `d` (as `.shape_svg_d()`) and `viewbox`: a list of
# the `c(xmin, ymin, width, height)` each icon is sized by in
# `vellum::vl_svg_grob()`, NULL to size it by its ink. A `.svg` file is parsed
# once per distinct shape, not once per point: its `<path d=...>` attributes
# are concatenated (icon sets ship exactly these paths) and its `viewBox` kept,
# so the icons of one set keep their relative sizes.
.shape_svg <- function(shape) {
  shape <- as.character(shape)
  u <- unique(shape)
  parsed <- lapply(u, function(s) {
    if (is.na(s) || .shape_parts(s)$marker %in% .BUILTIN_SHAPES) {
      return(list(d = NA_character_, viewbox = NULL))
    }
    if (grepl("\\.svg$", s, ignore.case = TRUE) && file.exists(s)) {
      return(.read_svg_shape(s))
    }
    list(d = s, viewbox = NULL) # already a path `d`
  })
  i <- match(shape, u)
  list(
    d = vapply(parsed, `[[`, "", "d")[i],
    viewbox = lapply(parsed, `[[`, "viewbox")[i]
  )
}

.read_svg_shape <- function(file) {
  .need_pkg("xml2", "SVG-file markers (shape = a .svg path)")
  doc <- xml2::read_xml(file)
  # local-name() so it matches whether or not the SVG carries a namespace.
  ds <- xml2::xml_attr(
    xml2::xml_find_all(doc, ".//*[local-name()='path']"),
    "d"
  )
  ds <- ds[!is.na(ds)]
  if (!length(ds)) {
    cli::cli_abort(
      "SVG file {.file {file}} has no {.field <path d=...>} to draw."
    )
  }
  others <- xml2::xml_find_all(
    doc,
    paste0(
      ".//*[local-name()='circle' or local-name()='rect' or ",
      "local-name()='ellipse' or local-name()='line' or ",
      "local-name()='polyline' or local-name()='polygon']"
    )
  )
  if (length(others)) {
    # The file is read again for every layer and legend key that uses it, so
    # the warning is given once per file per session.
    cli::cli_warn(
      c(
        "SVG file {.file {file}} draws its {.code <path>} elements only.",
        i = "Ignored {length(others)} other shape{?s}."
      ),
      .frequency = "once",
      .frequency_id = paste0("vellumplot-svg-shape-", normalizePath(file))
    )
  }
  list(
    d = paste(ds, collapse = " "),
    viewbox = .svg_viewbox(xml2::xml_attr(doc, "viewBox"))
  )
}

# An SVG `viewBox` attribute as `c(xmin, ymin, width, height)`, or NULL when it
# is missing, malformed or empty (zero width or height): such an icon is sized
# by its ink.
.svg_viewbox <- function(attr) {
  if (is.na(attr)) {
    return(NULL)
  }
  vb <- suppressWarnings(as.numeric(
    strsplit(trimws(attr), "[[:space:],]+")[[1L]]
  ))
  if (length(vb) != 4L || anyNA(vb) || !(vb[3L] > 0 && vb[4L] > 0)) {
    return(NULL)
  }
  vb
}

# Resolve a layer's opacity: a mapped alpha channel (via the trained alpha
# scale), a constant alpha param, or the supplied default. Vectorised when mapped.
.aes_alpha <- function(L, scales, default = NA_real_) {
  if (!is.null(scales$alpha) && !is.null(L$values$alpha)) {
    return(scales$alpha$map(L$values$alpha))
  }
  L$params$alpha %||% default
}

# Resolve a layer's line type: a mapped linetype channel (via the trained
# linetype scale), a constant linetype param, or the supplied default.
.aes_linetype <- function(L, scales, default = NULL) {
  if (!is.null(scales$linetype) && !is.null(L$values$linetype)) {
    return(scales$linetype$map(L$values$linetype))
  }
  L$params$linetype %||% default
}

# The layer's resolved line type recycled to the element count `n`, or NULL when
# no linetype is mapped/set (so the caller falls back to its own default). The
# per-mark idiom shared by the point/line/step/segment/area/... emitters.
.resolve_lty <- function(L, scales, n) {
  lty <- .aes_linetype(L, scales, NULL)
  if (is.null(lty)) NULL else rep_len(lty, n)
}

# Edge-scoped colour / alpha / linetype: identical to the `.aes_*` resolvers
# above but keyed on the edge channels + edge scales, so an edge's colour is
# trained and mapped independently of the node colour scale. A constant
# (e.g. `mark_edges(color = "grey60")`) lands in the matching edge param.
.aes_edge_colour <- function(L, scales, default) {
  if (!is.null(scales$edge_color) && !is.null(L$values$edge_color)) {
    return(scales$edge_color$map(L$values$edge_color))
  }
  L$params$edge_color %||% .geom_paint(default)
}
.aes_edge_alpha <- function(L, scales, default = NA_real_) {
  if (!is.null(scales$edge_alpha) && !is.null(L$values$edge_alpha)) {
    return(scales$edge_alpha$map(L$values$edge_alpha))
  }
  L$params$edge_alpha %||% default
}
.aes_edge_linetype <- function(L, scales, default = NULL) {
  if (!is.null(scales$edge_linetype) && !is.null(L$values$edge_linetype)) {
    return(scales$edge_linetype$map(L$values$edge_linetype))
  }
  L$params$edge_linetype %||% default
}

# Apply a layer's `nudge_x`/`nudge_y` (millimetres) to a resolved `.xy_units()`
# pair, as a device-exact compound offset (vellum's `native + mm` unit). A zero
# nudge is left untouched, so an un-nudged mark is byte-identical. `scales`
# orients the nudge along the data axes (coord_flip, reversed axes).
.nudge_xy <- function(xy, L, idx = NULL, scales = NULL) {
  nu <- .nudge_mm(L, idx, scales)
  nx <- nu$x
  ny <- nu$y
  if (!is.null(nx) && any(nx != 0)) {
    xy$x <- xy$x + vellum::vl_unit(nx, "mm")
  }
  if (!is.null(ny) && any(ny != 0)) {
    xy$y <- xy$y + vellum::vl_unit(ny, "mm")
  }
  xy
}

# A layer's nudge (mm) in device orientation (`x` right, `y` up), as
# `.nudge_xy()` applies it: `list(x, y)`, each a scalar or one per row of `idx`.
.nudge_mm <- function(L, idx = NULL, scales = NULL) {
  # A per-row nudge (mm) mapped as a `nudge_x`/`nudge_y` channel wins over the
  # scalar `nudge_x`/`nudge_y` param -- this is how `mark_node_text(dist=)` pushes
  # each label radially outward from the graph centroid. `idx` subsets it to the
  # rows drawn in the current style group.
  nx <- L$values$nudge_x %||% .aes_param(L, "nudge_x", 0)
  ny <- L$values$nudge_y %||% .aes_param(L, "nudge_y", 0)
  if (!is.null(idx)) {
    if (length(nx) > 1L) {
      nx <- nx[idx]
    }
    if (length(ny) > 1L) ny <- ny[idx]
  }
  # The nudge follows the data axes, as in ggplot2: under coord_flip() the data
  # x runs vertically, so `nudge_x` moves a label up/down and `nudge_y` across,
  # and on a reversed axis a positive nudge points toward larger data
  # values. `xy` is already in device orientation, so swap the two offsets.
  if (!is.null(scales) && is.null(scales$polar)) {
    nx <- nx * .axis_dir(scales$x)
    ny <- ny * .axis_dir(scales$y)
  }
  if (.flipped(scales)) {
    tmp <- nx
    nx <- ny
    ny <- tmp
  }
  list(x = nx, y = ny)
}

# Coordinate placement honouring coord_flip: under flip the horizontal axis
# carries the data y and the vertical axis the data x. Emitters compute native
# coordinates in data space, then place them through these helpers so only the
# final grob arguments swap.
.flipped <- function(scales) isTRUE(scales$flip)

# Whether the `auto` datashade fallback may fire. A datashade raster bins in
# uniform data space and fills its viewport linearly, so it misplaces under a
# warped coordinate system (polar / coord_trans) -- the same reason `seam.R`
# refuses raster/datashade marks under `coord_trans`. When warped, the `auto`
# switch is skipped and the mark's ordinary vector path draws instead.
.can_datashade <- function(scales) {
  is.null(scales$polar) && is.null(scales$trans)
}

# Map a pair of trained-scale native values to cartesian panel-native coordinates
# under polar projection: the theta aesthetic drives the angle, the other the
# radius, and the result lands in the [-1, 1] square panel. Vectorised.
.polar_xy <- function(scales, x, y) {
  ctx <- scales$polar
  if (identical(ctx$theta_aes, "x")) {
    ang <- ctx$theta_map(x)
    rad <- ctx$r_map(y)
  } else {
    ang <- ctx$theta_map(y)
    rad <- ctx$r_map(x)
  }
  list(
    x = vellum::vl_unit(rad * cos(ang), "native"),
    y = vellum::vl_unit(rad * sin(ang), "native")
  )
}

# Map trained-native (x, y) through a coord_trans display warp (separable per
# axis). No flip under coord_trans, so x stays horizontal.
.trans_xy <- function(scales, x, y) {
  ctx <- scales$trans
  list(
    x = vellum::vl_unit(ctx$x_map(x), "native"),
    y = vellum::vl_unit(ctx$y_map(y), "native")
  )
}

# Densify a polyline (trained-native x/y, draw order) so a straight data segment
# bends smoothly under a nonlinear coord_trans warp: split each segment into
# sub-steps proportional to how far it spans the warped range (short segments —
# already-dense data — get none). Linear axes (identity/reverse) return as is, so
# an identity coord_trans leaves output unchanged.
.trans_munch <- function(scales, x, y, k = 200L, cap = 500L) {
  ctx <- scales$trans
  m <- length(x)
  if (m < 2L || (isTRUE(ctx$x_lin) && isTRUE(ctx$y_lin))) {
    return(list(x = x, y = y, at = seq_along(x)))
  }
  xw <- ctx$x_map(x)
  yw <- ctx$y_map(y)
  xr <- diff(range(xw[is.finite(xw)]))
  yr <- diff(range(yw[is.finite(yw)]))
  xr <- if (isTRUE(xr > 0)) xr else 1
  yr <- if (isTRUE(yr > 0)) yr else 1
  ox <- vector("list", m - 1L)
  oy <- vector("list", m - 1L)
  oa <- vector("list", m - 1L)
  for (i in seq_len(m - 1L)) {
    frac <- max(abs(xw[i + 1L] - xw[i]) / xr, abs(yw[i + 1L] - yw[i]) / yr)
    steps <- max(1L, min(cap, ceiling(frac * k)))
    t <- seq(0, 1, length.out = steps + 1L)[-(steps + 1L)]
    ox[[i]] <- x[i] + t * (x[i + 1L] - x[i])
    oy[[i]] <- y[i] + t * (y[i + 1L] - y[i])
    oa[[i]] <- i + t # see `.polar_munch`
  }
  list(x = c(unlist(ox), x[m]), y = c(unlist(oy), y[m]), at = c(unlist(oa), m))
}

.xy_units <- function(scales, x, y) {
  if (!is.null(scales$polar)) {
    return(.polar_xy(scales, x, y))
  }
  if (!is.null(scales$trans)) {
    return(.trans_xy(scales, x, y))
  }
  if (.flipped(scales)) {
    list(
      x = vellum::new_vl_unit(y, "native"),
      y = vellum::new_vl_unit(x, "native")
    )
  } else {
    list(
      x = vellum::new_vl_unit(x, "native"),
      y = vellum::new_vl_unit(y, "native")
    )
  }
}

# Densify a polyline (trained-native x/y, in draw order) so that, under polar
# projection, straight data segments bend into smooth arcs: between consecutive
# vertices insert points until the angular step is <= `max_step`, interpolating
# x and y linearly. Returns the denser x/y; a < 2-point path is returned as is.
.polar_munch <- function(scales, x, y, max_step = 4 * pi / 180) {
  ctx <- scales$polar
  m <- length(x)
  if (m < 2L) {
    return(list(x = x, y = y, at = seq_along(x)))
  }
  tsrc <- if (identical(ctx$theta_aes, "x")) x else y
  ang <- ctx$theta_map(tsrc)
  ox <- vector("list", m - 1L)
  oy <- vector("list", m - 1L)
  oa <- vector("list", m - 1L)
  for (i in seq_len(m - 1L)) {
    steps <- max(1L, ceiling(abs(ang[i + 1L] - ang[i]) / max_step))
    t <- seq(0, 1, length.out = steps + 1L)[-(steps + 1L)]
    ox[[i]] <- x[i] + t * (x[i + 1L] - x[i])
    oy[[i]] <- y[i] + t * (y[i + 1L] - y[i])
    # `at` is each output point's position in ORIGINAL vertex-index space, so a
    # caller carrying a per-vertex quantity (a width profile) can resample it on
    # the identical parameterisation rather than guessing the expansion.
    oa[[i]] <- i + t
  }
  list(x = c(unlist(ox), x[m]), y = c(unlist(oy), y[m]), at = c(unlist(oa), m))
}

# Map an ordered polyline to grob units, densifying first under polar/trans.
.xy_path <- function(scales, x, y) {
  if (!is.null(scales$polar)) {
    d <- .polar_munch(scales, x, y)
    return(.xy_units(scales, d$x, d$y))
  }
  if (!is.null(scales$trans)) {
    d <- .trans_munch(scales, x, y)
    return(.xy_units(scales, d$x, d$y))
  }
  .xy_units(scales, x, y)
}

# `.xy_path()`, but carrying a per-vertex weight through the same densification.
#
# Under polar/`coord_trans` a polyline is munched into MORE vertices than it went
# in with, so a per-vertex width profile would desync from the coordinates. Both
# munchers report `at`, each output vertex's position in original vertex-index
# space, so the weight is resampled on exactly the parameterisation the geometry
# used -- linear, matching the munchers' own linear interpolation.
.xy_path_w <- function(scales, x, y, w) {
  if (length(x) < 2L || (is.null(scales$polar) && is.null(scales$trans))) {
    xy <- .xy_path(scales, x, y)
    return(list(x = xy$x, y = xy$y, w = w))
  }
  d <- if (!is.null(scales$polar)) {
    .polar_munch(scales, x, y)
  } else {
    .trans_munch(scales, x, y)
  }
  wm <- stats::approx(seq_along(w), w, xout = d$at, rule = 2)$y
  xy <- .xy_units(scales, d$x, d$y)
  list(x = xy$x, y = xy$y, w = wm)
}

# Map a filled outline (forward path a + reversed path b) to polygon units,
# densifying each side under polar so the band follows the arcs.
.xy_area <- function(scales, xa, ya, xb, yb) {
  if (!is.null(scales$polar)) {
    da <- .polar_munch(scales, xa, ya)
    db <- .polar_munch(scales, rev(xb), rev(yb))
    return(.xy_units(scales, c(da$x, db$x), c(da$y, db$y)))
  }
  if (!is.null(scales$trans)) {
    da <- .trans_munch(scales, xa, ya)
    db <- .trans_munch(scales, rev(xb), rev(yb))
    return(.xy_units(scales, c(da$x, db$x), c(da$y, db$y)))
  }
  .xy_units(scales, c(xa, rev(xb)), c(ya, rev(yb)))
}

# The direction of a position scale's native axis: -1 for a reversed axis (a
# decreasing domain, from a reverse transform or descending limits), else 1.
.axis_dir <- function(sc) {
  d <- sc$domain
  if (is.numeric(d) && length(d) == 2L && all(is.finite(d)) && d[2] < d[1]) {
    -1
  } else {
    1
  }
}

.rect_units <- function(scales, xc, yc, w, h) {
  if (!is.null(scales$trans)) {
    # A separable warp keeps an axis-aligned rect axis-aligned, but its centre and
    # extent move nonlinearly, so map the corners and rebuild centre/size.
    ctx <- scales$trans
    x0 <- ctx$x_map(xc - w / 2)
    x1 <- ctx$x_map(xc + w / 2)
    y0 <- ctx$y_map(yc - h / 2)
    y1 <- ctx$y_map(yc + h / 2)
    return(list(
      x = vellum::vl_unit((x0 + x1) / 2, "native"),
      y = vellum::vl_unit((y0 + y1) / 2, "native"),
      width = vellum::vl_unit(abs(x1 - x0), "native"),
      height = vellum::vl_unit(abs(y1 - y0), "native")
    ))
  }
  if (.flipped(scales)) {
    list(
      x = vellum::vl_unit(yc, "native"),
      y = vellum::vl_unit(xc, "native"),
      width = vellum::vl_unit(h, "native"),
      height = vellum::vl_unit(w, "native")
    )
  } else {
    list(
      x = vellum::vl_unit(xc, "native"),
      y = vellum::vl_unit(yc, "native"),
      width = vellum::vl_unit(w, "native"),
      height = vellum::vl_unit(h, "native")
    )
  }
}

# Swap the two endpoints of a segment under flip (each arg is already a unit).
.seg_units <- function(scales, x0, y0, x1, y1) {
  if (.flipped(scales)) {
    list(x0 = y0, y0 = x0, x1 = y1, y1 = x1)
  } else {
    list(x0 = x0, y0 = y0, x1 = x1, y1 = y1)
  }
}

# An intercept may arrive as a mapped channel or a constant param.
.intercept <- function(L, name) L$values[[name]] %||% L$params[[name]]

# --- per-mark emitters (draw into the panel viewport, native units) ---------

# Above this row count, `mark_point(auto = TRUE)` switches to datashading.
.DATASHADE_AUTO <- 50000L

# Evaluate `expr` with the RNG temporarily seeded, restoring the caller's RNG
# stream afterwards (so a jitter seed gives reproducible output without
# disturbing the global random state). `seed = NULL` runs `expr` untouched.
.with_seed <- function(seed, expr) {
  if (is.null(seed)) {
    return(expr)
  }
  has_old <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  if (has_old) {
    old <- get(".Random.seed", envir = globalenv())
    on.exit(assign(".Random.seed", old, envir = globalenv()))
  } else {
    on.exit(rm(".Random.seed", envir = globalenv()))
  }
  set.seed(seed)
  expr
}

# --- sketch (hand-drawn) resolution -----------------------------------------

# The effective sketch spec for the layer currently being emitted: an explicit
# per-layer sketch wins; `NA`/`FALSE` forces crisp; `NULL` inherits the
# plot-wide theme_sketch() default carried on `scales$sketch`. A per-layer seed
# offset keeps different layers from sharing an identical wobble (the engine
# already varies the seed per element *within* a batched grob).
.mark_sketch <- function(L, scales) {
  s <- L$sketch
  if (is.null(s)) {
    s <- scales$sketch # inherit plot-wide default (NULL if none)
  } else if (length(s) == 1L && is.logical(s) && is.na(s)) {
    return(NULL) # NA / FALSE -> forced crisp
  }
  .sketch_bump(s, 100L * (.ctx_plot()$layer$layer %||% 0L))
}

# Return `s` with its seed shifted by `offset` (identity for NULL / non-sketch),
# so repeated grobs (style groups, categories) don't render the same wobble.
.sketch_bump <- function(s, offset) {
  if (is.null(s) || !inherits(s, "vellum_sketch") || !offset) {
    return(s)
  }
  s$seed <- s$seed + offset
  s
}

# Resolve a per-row stroke width from a mapped `linewidth` channel, or NULL when
# the layer sets none (the caller then uses its constant `linewidth` param, and
# the cheaper single-`lwd` grob that goes with it). `.lwd_add` is the widening an
# effect copy asked for (`.emit_copies()`), which for a constant width lands in
# `params$linewidth` instead -- a halo must widen the mapped widths too.
# `.lwd_add` is internal: a dot-prefixed `params` entry is never a user-facing
# mark argument, only a channel between an effect copy and this resolver.
.mapped_linewidth <- function(L, scales, n) {
  if (is.null(scales$linewidth) || is.null(L$values$linewidth)) {
    return(NULL)
  }
  w <- as.numeric(scales$linewidth$map(L$values$linewidth))
  rep_len(w, n) + (L$params$.lwd_add %||% 0)
}

# The stroke width of element or group `i`: the mapped widths `lwv`
# (`.mapped_linewidth()`) at `i`, else the layer's constant `lwd`. A missing
# mapped width strokes nothing (the backend draws a non-finite width as 0),
# while the fill is drawn.
.lwd_at <- function(lwv, lwd, i) {
  if (is.null(lwv)) lwd else lwv[i]
}

# Split an ordered polyline into the segments a per-segment width draws it as
# (the fallback of `.draw_var_width_line()` when a `lwd_profile` can't be used):
# each segment carries one width, the mean of its two endpoint values, so the
# width steps at every vertex (see `scale_linewidth()`). Under polar/trans the
# segment is munched exactly as `.xy_path()` would munch the whole polyline, and
# every piece of it inherits that segment's width, so a warped panel bends the
# same way it does for a constant-width line. Returns grob units plus `row`, the
# index (into `x`/`y`) of each drawn piece's originating vertex, for provenance.
.seg_widths_path <- function(scales, x, y, w) {
  m <- length(x)
  if (m < 2L) {
    return(NULL)
  }
  # The mean of the two endpoint widths -- but a missing width must not poison
  # the mean, or one missing value would erase BOTH segments meeting at that
  # vertex (a non-finite `lwd` reaches the backend as width 0, i.e. invisible).
  # Fall back to whichever endpoint is known, so a missing value costs that one
  # datum's contribution instead and the line stays continuous; only a segment
  # missing a width at *both* ends is dropped. See `scale_linewidth()`.
  lwd <- (w[-m] + w[-1L]) / 2
  if (anyNA(lwd)) {
    lwd <- rowMeans(cbind(w[-m], w[-1L]), na.rm = TRUE)
    lwd[!is.finite(lwd)] <- NA_real_
  }
  row <- seq_len(m - 1L)
  if (is.null(scales$polar) && is.null(scales$trans)) {
    xa <- x[-m]
    ya <- y[-m]
    xb <- x[-1L]
    yb <- y[-1L]
  } else {
    parts <- lapply(row, function(i) {
      j <- c(i, i + 1L)
      d <- if (!is.null(scales$polar)) {
        .polar_munch(scales, x[j], y[j])
      } else {
        .trans_munch(scales, x[j], y[j])
      }
      k <- length(d$x)
      list(
        xa = d$x[-k],
        ya = d$y[-k],
        xb = d$x[-1L],
        yb = d$y[-1L],
        lwd = rep(lwd[i], k - 1L),
        row = rep(i, k - 1L)
      )
    })
    fld <- function(nm) unlist(lapply(parts, `[[`, nm), use.names = FALSE)
    xa <- fld("xa")
    ya <- fld("ya")
    xb <- fld("xb")
    yb <- fld("yb")
    lwd <- fld("lwd")
    row <- fld("row")
  }
  # A segment with no width at either end carries no information: drop it rather
  # than hand the backend a width-0 element that silently renders as nothing.
  if (anyNA(lwd)) {
    keep <- !is.na(lwd)
    if (!any(keep)) {
      return(NULL)
    }
    xa <- xa[keep]
    ya <- ya[keep]
    xb <- xb[keep]
    yb <- yb[keep]
    lwd <- lwd[keep]
    row <- row[keep]
  }
  a <- .xy_units(scales, xa, ya)
  b <- .xy_units(scales, xb, yb)
  list(x0 = a$x, y0 = a$y, x1 = b$x, y1 = b$y, lwd = lwd, row = row)
}

# Resolve an edge's width: a mapped linewidth channel via the trained edge-width
# scale, a constant linewidth param, or the default.
.edge_width <- function(L, scales, default) {
  if (!is.null(scales$edge_width) && !is.null(L$values$linewidth)) {
    return(scales$edge_width$map(L$values$linewidth))
  }
  L$params$linewidth %||% default
}
