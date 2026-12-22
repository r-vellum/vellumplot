#' @include classes.R
NULL

# Mark emitters: text and label marks.

# Text colour for text/label marks: `.aes_colour` without the fill fallback,
# since `fill` is the label background here, not the ink colour.
.text_colour <- function(L, scales, default) {
  .aes_colour(L, scales, default, fill_fallback = FALSE)
}

# Per-element text angle: a mapped channel or a constant param (degrees).
.text_angle <- function(L, n) {
  if (!is.null(L$values$angle)) {
    rep_len(L$values$angle, n)
  } else {
    rep_len(.aes_param(L, "angle", 0), n)
  }
}

# The line pitch of multi-line text and labels, as a multiple of the font
# size. ggplot2 sets them at `lineheight = 1.2`, and R's devices space lines
# 1.2 font sizes apart before that multiple, so ggplot2's baselines sit 1.44
# font sizes apart.
.TEXT_LINEHEIGHT <- 1.2 * 1.2

# How the lines of a multi-line label line up with each other: grid justifies
# every line by `hjust`, so lines are left-aligned for hjust 0, centred for
# 0.5 and right-aligned for 1. A justification in between takes the nearest.
.line_align <- function(hj) {
  h <- .label_just(hj[[1]], "h")
  if (!is.finite(h)) {
    "centre"
  } else if (h < 0.25) {
    "left"
  } else if (h > 0.75) {
    "right"
  } else {
    "centre"
  }
}

# Per-label font family or face (`what`): a mapped column, or a constant that
# arrives as a value or a param. NULL when the layer sets none, so the grob's
# gpar decides.
.text_font <- function(L, what, n) {
  v <- L$values[[what]] %||% .aes_param(L, what, NULL)
  if (is.null(v)) {
    return(NULL)
  }
  # a factor column names its fonts by its labels, as ggplot2 reads it
  if (is.factor(v)) {
    v <- as.character(v)
  }
  rep_len(v, n)
}

# Which rows a text / label layer draws. A repel layer drops rows with a missing
# position or label before emitting: the solver skips such a label, and an
# element it cannot place has nothing to repel. (A plain layer keeps them; they
# draw nothing.) `label` is NULL for rich labels, which are never missing.
.repel_keep <- function(repel_on, xn, yn, label = NULL) {
  if (!repel_on) {
    return(rep(TRUE, length(xn)))
  }
  is.finite(xn) & is.finite(yn) & (if (is.null(label)) TRUE else !is.na(label))
}

# The labels of a text / label layer: a mapped column (`L$values$label`) or a
# constant (a literal passes through to `L$params$label`, bypassing the
# encoding split). With `parse = TRUE` plain strings are read as plotmath and
# become tex() labels, one per row (ggplot2's `parse = TRUE`).
# A rich result carries `attr(, "missing")`: which labels were NA (before any
# parsing), so a layer drops those rows instead of drawing an empty label.
.layer_labels <- function(L) {
  raw <- L$values$label %||% .aes_param(L, "label", NULL)
  if (is.null(raw)) {
    return(NULL)
  }
  missing <- if (.is_rich(raw)) {
    FALSE
  } else if (is.list(raw)) {
    vapply(
      raw,
      function(l) !.is_rich(l) && is.na(as.character(l)[1]),
      logical(1)
    )
  } else {
    is.na(raw)
  }
  if (
    isTRUE(.aes_param(L, "parse", FALSE)) &&
      !.is_rich(raw) &&
      !.is_rich_list(raw)
  ) {
    raw <- vellum::plotmath(as.character(raw))
  }
  if (.is_rich_list(raw)) {
    raw <- .as_rich_list(raw)
  }
  # Only a rich list marks them: plain NA labels keep their old path.
  if (.is_rich_list(raw)) {
    attr(raw, "missing") <- missing
  }
  raw
}

.emit_text <- function(scene, L, scales) {
  n <- L$n
  # A text mark with no label has nothing to write (it would otherwise draw
  # invisible `NA` glyphs at every point), so fail with a clear message.
  raw <- .layer_labels(L)
  if (is.null(raw)) {
    fn <- switch(
      L$mark,
      sf_label = "mark_sf_label",
      node_text = "mark_node_text",
      edge_text = "mark_edge_text",
      "mark_text"
    )
    cli::cli_abort("{.fn {fn}} needs a {.field label} encoding.")
  }
  # Labels are drawn at their data anchors; a repel layer is nudged afterwards by
  # the engine solver, which addresses each label grob by the `name` set below.
  repel_on <- isTRUE(L$stat_params$repel$on)
  xn <- rep_len(scales$x$map(L$values$x), n)
  yn <- rep_len(scales$y$map(L$values$y), n)
  # `raw` (resolved above) may be plain character (multi-line "\n" supported by
  # vellum), a single rich md() label (drawn at every position), or a per-datum
  # list of md() labels. Only plain labels are flattened with as.character(); rich
  # labels pass through.
  # A list with any rich label is a rich list; its plain strings are drawn
  # literally.
  rich_single <- .is_rich(raw)
  rich_list <- !rich_single && .is_rich_list(raw)
  missing <- rep_len(attr(raw, "missing") %||% FALSE, n)
  if (rich_list) {
    labs <- raw[rep_len(seq_along(raw), n)]
  } else if (!rich_single) {
    label <- rep_len(as.character(raw), n)
  }
  .label_of <- function(idx) {
    if (rich_single) {
      raw
    } else if (rich_list) {
      labs[idx]
    } else {
      label[idx]
    }
  }
  col <- rep_len(.text_colour(L, scales, "black"), n)
  alpha <- rep_len(.aes_alpha(L, scales, NA_real_), n)
  ang <- .text_angle(L, n)
  # A mapped `size` trains a size scale (as for points); honour it, falling back
  # to a constant `size` param and then the 8pt default. The size, like the
  # colour and opacity, rides along per label.
  fs <- rep_len(.aes_size(L, scales, .aes_param(L, "size", 8)), n)
  # `hjust`/`vjust` may arrive as a constant param or (when passed a variable) a
  # resolved value; check values first, like `.text_angle`. Each label takes
  # its own; a text grob has one justification, so the labels are drawn in
  # one grob per justification below.
  hj <- L$values$hjust %||% .aes_param(L, "hjust", "centre")
  vj <- L$values$vjust %||% .aes_param(L, "vjust", "centre")
  hrow <- rep_len(hj, n)
  vrow <- rep_len(vj, n)
  # A missing size draws no label, as in ggplot2, and a zero size (where
  # `scale_size_area()` maps 0) draws one too small to see, so it is left out.
  keep <- .repel_keep(
    repel_on,
    xn,
    yn,
    if (!rich_single && !rich_list) label
  ) &
    !missing &
    is.finite(fs) &
    fs > 0
  # In an animation, a plain label may carry frame variables:
  # `label = "{round(frame_time)}"`. Each keyframe draws it filled in with
  # that keyframe's values; the render then swaps every frame's string in.
  tpl <- NULL
  actx <- .ctx_anim()
  if (!is.null(actx$kvars) && !rich_single && !rich_list && !repel_on) {
    is_tpl <- .is_frame_template(label)
    if (any(is_tpl)) {
      tpl <- ifelse(is_tpl, label, NA_character_)
      label[is_tpl] <- vapply(
        label[is_tpl],
        .glue_one,
        character(1),
        vars = actx$kvars,
        env = actx$env %||% globalenv(),
        USE.NAMES = FALSE
      )
    }
  }

  # Colour, opacity and size ride along per label, so the labels are one grob
  # that paints them in row order.
  idx <- which(keep)
  if (!length(idx)) {
    return(scene)
  }
  family <- .text_font(L, "family", n)
  face <- .text_font(L, "fontface", n)
  xy <- .nudge_xy(.xy_units(scales, xn[idx], yn[idx]), L, idx, scales)
  if (repel_on && identical(L$mark, "node_text")) {
    .repel_note_glyphs(.repel_name(0L), L, idx, xn[idx], yn[idx], scales)
  }
  # "inward" / "outward" justify each label by where it sits in the panel.
  # Labels justified alike are drawn as one grob each. A repelled label is
  # placed by the solver and stays centred, all of them in the one grob the
  # solver moves.
  inout <- if (!repel_on) {
    .inout_just(
      scales,
      xn[idx],
      yn[idx],
      ang[idx],
      .just_rows(hj, idx, n),
      .just_rows(vj, idx, n)
    )
  }
  # The resolved justifications are numbers; kept as numbers (not written
  # into a character column) so `.line_align()` can read them.
  if (!is.null(inout)) {
    hrow <- vrow <- numeric(n)
    hrow[idx] <- inout$h
    vrow[idx] <- inout$v
  }
  if (repel_on) {
    hrow[] <- if (.is_inout(hj)) "centre" else hj[[1]]
    vrow[] <- if (.is_inout(vj)) "centre" else vj[[1]]
  }
  key <- paste(hrow[idx], vrow[idx])
  runs <- unname(split(seq_along(idx), factor(key, levels = unique(key))))
  for (j in runs) {
    rows <- idx[j]
    scene <- .draw(
      scene,
      vellum::text_grob(
        .label_of(rows),
        xy$x[j],
        xy$y[j],
        just = c(hrow[rows[1]], vrow[rows[1]]),
        rot = ang[rows],
        name = if (repel_on) .repel_name(0L),
        gp = vellum::vl_gpar(lineheight = .TEXT_LINEHEIGHT),
        align = .line_align(hrow[rows[1]]),
        col = .one_or_all(col[rows]),
        alpha = .elem_alpha(alpha[rows]),
        fontsize = .one_or_all(fs[rows]),
        fontfamily = .one_or_all(family[rows]),
        fontface = .one_or_all(face[rows])
      ),
      # PROVENANCE: the layer rows the labels draw, one per label.
      rows = rows
    )
  }
  if (!is.null(tpl)) {
    # each label's own style, as it is drawn
    gp_of <- function(i) {
      vellum::vl_gpar(
        fontsize = fs[i],
        col = col[i],
        fontfamily = family[i],
        fontface = face[i],
        lineheight = .TEXT_LINEHEIGHT,
        alpha = gp_alpha(alpha[i])
      )
    }
    .note_label_templates(idx, tpl, function(i) c(hrow[i], vrow[i]), ang, gp_of)
  }
  scene
}

# Is each label a frame-variable template (a `{...}` that is not a `{{`
# escape)?
.is_frame_template <- function(x) {
  x <- gsub("{{", "", gsub("}}", "", x, fixed = TRUE), fixed = TRUE)
  !is.na(x) & grepl("\\{[^{}]*\\}", x)
}

# Record how each templated label of rows `idx` was drawn, by its animation
# key, so the render can shape every frame's string the same way. `just_of(i)`
# is row `i`'s justification and `gp_of(i)` its gpar: its own colour, opacity
# and size.
# Only keyed (animation identity) labels can be swapped per frame.
.note_label_templates <- function(idx, tpl, just_of, ang, gp_of) {
  actx <- .ctx_anim()
  k <- actx$k
  keys <- .ctx_plot()$layer$data_id
  if (is.null(k) || !isTRUE(actx$identity) || is.null(keys)) {
    return(invisible())
  }
  rec <- actx$labels %||% list()
  for (i in idx) {
    if (is.na(tpl[i]) || is.na(keys[i])) {
      next
    }
    rec[[as.character(k)]][[keys[i]]] <- list(
      template = tpl[i],
      just = just_of(i),
      rot = ang[i],
      gp = gp_of(i)
    )
  }
  .ctx_anim_labels(actx, rec)
  invisible()
}

# ggplot2's 0.25 mm label border (`linewidth * .pt`) in lwd units.
.LABEL_BORDER_LWD <- 0.25 * 72.27 / 25.4

# A label box size (`label_padding`, `label_radius`) in millimetres, from a vellum
# unit (`vl_unit(0.25, "line")`, where a line is one of 12pt text) or a number
# of millimetres. NULL stays NULL: the label's own size sets it.
.label_mm <- function(x, arg, call = rlang::caller_env()) {
  if (is.null(x)) {
    return(NULL)
  }
  if (vellum::is_unit(x)) {
    x <- vellum::vl_convert(x, "mm")
  }
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x < 0) {
    cli::cli_abort(
      "{.arg {arg}} must be one non-negative {.fn vellum::vl_unit} or number of millimetres.",
      call = call
    )
  }
  as.numeric(x)
}

# A text mark with a filled rounded background sized to each label.
.emit_label <- function(scene, L, scales) {
  n <- L$n
  # Anchors; a repel layer is nudged afterwards by the engine solver, which
  # addresses the text ("repel:...") and its background ("repelbg:...") by name.
  repel_on <- isTRUE(L$stat_params$repel$on)
  xn <- rep_len(scales$x$map(L$values$x), n)
  yn <- rep_len(scales$y$map(L$values$y), n)
  # Plain strings, or rich labels (one for every row, or a list of them).
  raw <- .layer_labels(L)
  rich <- .is_rich(raw) || .is_rich_list(raw)
  missing <- rep_len(attr(raw, "missing") %||% FALSE, n)
  label <- if (.is_rich(raw)) {
    rep(list(raw), n)
  } else if (rich) {
    raw[rep_len(seq_along(raw), n)]
  } else {
    rep_len(as.character(raw), n)
  }
  col <- rep_len(.text_colour(L, scales, "black"), n)
  # Label background: a mapped `fill` channel (through the fill scale), else a
  # constant `fill` param, else white. `.text_colour` deliberately keeps `fill`
  # out of the ink colour, so the background is resolved here on its own.
  bg <- if (!is.null(scales$fill) && !is.null(L$values$fill)) {
    scales$fill$map(L$values$fill)
  } else {
    L$params$fill %||% .geom_paint("white", "fill")
  }
  bg <- rep_len(bg, n)
  alpha <- rep_len(.aes_alpha(L, scales, NA_real_), n)
  sk <- .mark_sketch(L, scales)
  # A mapped `size` trains a size scale (as for points); honour it per datum so
  # each box is measured at its own font size. Falls back to a constant `size`
  # param, then the 8pt default.
  fs <- rep_len(.aes_size(L, scales, .aes_param(L, "size", 8)), n)
  # ggplot2 4.0's box: `label_padding` on each side of the text, corners of
  # radius `label_radius`, and a border in the label's colour unless
  # `border_color` says otherwise; a zero `linewidth` or `border_color = NA`
  # draws none. ggplot2's border is 0.25 mm; `linewidth` is in lwd (1/96
  # inch), as on the other marks, so the default is that width in lwd. The
  # border's width and line type may be mapped, as in ggplot2, and
  # `text_color` (ggplot2's `text.colour`) inks the text apart from the
  # border.
  border <- rep_len(L$params$border_color %||% col, n)
  lwd <- .mapped_linewidth(L, scales, n) %||%
    rep_len(.aes_param(L, "linewidth", .LABEL_BORDER_LWD), n)
  border[!is.finite(lwd) | lwd == 0] <- NA_character_
  lty <- .resolve_lty(L, scales, n)
  if (!is.null(L$params$text_color)) {
    col <- rep_len(L$params$text_color, n)
  }
  # The text is measured in the font it is drawn in, each label in its own.
  # A missing size draws no label, and a zero size one ggplot2 draws as a
  # speck (its padding is a fraction of the text's size); measure them at the
  # default so the boxes can still be built, then leave them out below.
  family <- .text_font(L, "family", n)
  face <- .text_font(L, "fontface", n)
  sized <- is.finite(fs) & fs > 0
  fs_m <- ifelse(sized, fs, 8)
  # Padding and corner radius default to ggplot2's 0.25 and 0.15 lines of
  # the label's own text.
  box <- .label_box_mm(
    label,
    fs_m,
    family,
    face,
    rich,
    padding = L$params$label_padding,
    radius = L$params$label_radius
  )
  ws <- box$w
  hs <- box$h
  r_mm <- box$r
  text_dy <- box$text_dy
  # A missing label draws neither text nor its background box.
  keep <- .repel_keep(repel_on, xn, yn, if (!rich) label) & !missing & sized

  # Background, colour, opacity and size ride along per label, so the boxes
  # are one grob and the texts another, each painting in row order; every
  # box paints before every text. Turned boxes are one grob each, after the
  # level ones.
  idx <- which(keep)
  if (!length(idx)) {
    return(scene)
  }
  xy <- .nudge_xy(.xy_units(scales, xn[idx], yn[idx]), L, idx, scales)
  r_mm <- rep_len(r_mm, n)
  r_of <- function(j) vellum::vl_unit(.one_or_all(r_mm[idx[j]]), "mm")
  # the border's width and line type for boxes `j` (of `idx`), NULL where
  # none is drawn
  box_lwd <- function(j) {
    if (!all(is.na(border[idx[j]]))) .one_or_all(lwd[idx[j]])
  }
  box_lty <- function(j) if (!is.null(lty)) .one_or_all(lty[idx[j]])
  # A rotated label turns its box with its text about the anchor, as
  # ggplot2's `geom_label()` does. A repelled label stays level: the solver
  # places upright boxes.
  ang <- if (repel_on) rep(0, length(idx)) else .text_angle(L, n)[idx]
  ang[!is.finite(ang)] <- 0
  flat <- ang == 0
  # `hjust`/`vjust` place the whole label, box and text, against its anchor,
  # as ggplot2's `geom_label()` does: 0 puts the box's left (bottom) edge on
  # the anchor. The text stays centred in its box, which turns with it. A
  # repelled label is centred: the solver places boxes by their centres.
  hj <- L$values$hjust %||% .aes_param(L, "hjust", "centre")
  vj <- L$values$vjust %||% .aes_param(L, "vjust", "centre")
  inout <- if (!repel_on) {
    .inout_just(
      scales,
      xn[idx],
      yn[idx],
      ang,
      .just_rows(hj, idx, n),
      .just_rows(vj, idx, n)
    )
  }
  if (is.null(inout)) {
    hj <- .label_just(hj, "h")
    vj <- .label_just(vj, "v")
  } else {
    hj <- vj <- numeric(n)
    hj[idx] <- inout$h
    vj[idx] <- inout$v
  }
  bx <- if (repel_on) 0 else (0.5 - rep_len(hj, n)[idx]) * ws[idx]
  by <- if (repel_on) 0 else (0.5 - rep_len(vj, n)[idx]) * hs[idx]
  rad <- ang * pi / 180
  # each box's centre, and its text's, in mm from the anchor, turned with
  # the label
  turn <- function(x, y, base) {
    dx <- x * cos(rad) - y * sin(rad)
    dy <- x * sin(rad) + y * cos(rad)
    if (any(dx != 0)) {
      base$x <- base$x + vellum::vl_unit(dx, "mm")
    }
    if (any(dy != 0)) {
      base$y <- base$y + vellum::vl_unit(dy, "mm")
    }
    base
  }
  bx <- rep_len(bx, length(idx))
  by <- rep_len(by, length(idx))
  cxy <- turn(bx, by, xy)
  txy <- turn(bx, by + rep_len(text_dy, n)[idx], xy)
  # Key the background box, not the text on top: the rounded rect is the whole
  # label's hit target, and (being a keyed batch mark) it contributes exactly
  # one `scene_model()` row per label when keyed and none when not -- so a label
  # is one addressable element, never two. The text stays unkeyed backdrop-side.
  # For a repel layer the background is named "repelbg:..." so it moves in
  # lockstep with its text ("repel:...", which the solver actually places).
  if (any(flat)) {
    j <- which(flat)
    scene <- .draw(
      scene,
      vellum::roundrect_grob(
        x = cxy$x[j],
        y = cxy$y[j],
        width = vellum::vl_unit(ws[idx[j]], "mm"),
        height = vellum::vl_unit(hs[idx[j]], "mm"),
        r = r_of(j),
        sketch = sk,
        name = if (repel_on) .repel_name(0L, bg = TRUE),
        lwd = box_lwd(j),
        lty = box_lty(j),
        col = .one_or_all(border[idx[j]]),
        fill = .one_or_all(bg[idx[j]]),
        alpha = .elem_alpha(alpha[idx[j]])
      ),
      # PROVENANCE: the layer rows the boxes draw, one per label.
      rows = idx[j]
    )
  }
  # A turned box is drawn in a zero-size viewport at its anchor that is
  # rotated by the label's angle, offset from the anchor by its justification.
  for (j in which(!flat)) {
    scene <- .draw(
      scene,
      vellum::roundrect_grob(
        x = vellum::vl_unit(bx[j], "mm"),
        y = vellum::vl_unit(by[j], "mm"),
        width = vellum::vl_unit(ws[idx[j]], "mm"),
        height = vellum::vl_unit(hs[idx[j]], "mm"),
        r = r_of(j),
        sketch = sk,
        vp = vellum::vl_viewport(
          x = xy$x[j],
          y = xy$y[j],
          width = vellum::vl_unit(0, "mm"),
          height = vellum::vl_unit(0, "mm"),
          angle = ang[j]
        ),
        lwd = box_lwd(j),
        lty = box_lty(j),
        col = border[idx[j]],
        fill = bg[idx[j]],
        alpha = .elem_alpha(alpha[idx[j]])
      ),
      # PROVENANCE: the layer row this box draws.
      rows = idx[j]
    )
  }
  # The lines of each label line up by its own hjust; a text grob aligns
  # every label's lines alike, so the texts are one grob per alignment.
  # Repelled labels stay in the one grob the solver moves, aligned by the
  # first hjust.
  al <- if (repel_on) {
    rep(.line_align(hj), length(idx))
  } else {
    vapply(rep_len(hj, n)[idx], .line_align, character(1))
  }
  for (j in unname(split(seq_along(idx), factor(al, levels = unique(al))))) {
    rows <- idx[j]
    scene <- .draw(
      scene,
      vellum::text_grob(
        label[rows],
        txy$x[j],
        txy$y[j],
        rot = .one_or_all(ang[j]),
        name = if (repel_on) .repel_name(0L),
        gp = vellum::vl_gpar(lineheight = .TEXT_LINEHEIGHT),
        align = al[j[1]],
        col = .one_or_all(col[rows]),
        alpha = .elem_alpha(alpha[rows]),
        fontsize = .one_or_all(fs[rows]),
        fontfamily = .one_or_all(family[rows]),
        fontface = .one_or_all(face[rows])
      )
    )
  }
  scene
}

# The box of each label (mm), as ggplot2 4.0's `geom_label()` and
# `draw_key_label()` size it: `w` and `h`, its corner radius `r`, and
# `text_dy`, how far its text is moved up from the box's centre. The box is
# sized on grid's height of the text, a capital letter's height (and a line
# per extra line), not on the line box the text is set in. The padding below
# the baseline is at least the depth of the descenders, and so is the padding
# above the capitals, so the capitals sit centred in the box and the
# descenders hang into its lower padding. `padding` and `radius` are in mm;
# NULL takes 0.25 and 0.15 lines of each label's own text.
.label_box_mm <- function(
  label,
  size,
  family,
  face,
  rich,
  padding = NULL,
  radius = NULL
) {
  ext <- .label_text_mm(label, size, family, face, rich)
  fm <- .label_font_mm(family, face, size)
  pad <- padding %||% (0.25 * fm$line)
  cap_h <- ext$h - (fm$ascent + fm$descent) + fm$cap_height
  list(
    w = unname(ext$w + 2 * pad),
    h = unname(cap_h + 2 * pmax(pad, fm$descender)),
    r = radius %||% (0.15 * fm$line),
    # the text is set centred on its line box; this moves it so the capitals
    # are centred in the box instead
    text_dy = (fm$ascent - fm$descent - fm$cap_height) / 2
  )
}

# The width and height (mm) of each label's text, in its own font (`family`
# and `face`, one per label or NULL for the default) at its own size. Plain
# strings are shaped together, one batch per font; a rich label is measured as
# the grob it draws as.
.label_text_mm <- function(label, size, family, face, rich) {
  n <- length(label)
  if (!rich) {
    w <- h <- numeric(n)
    for (rows in .font_runs(family, face, n)) {
      fam <- if (is.null(family)) "" else family[rows[1]]
      fc <- if (is.null(face)) "plain" else face[rows[1]]
      w[rows] <- vellum::vl_strwidth(
        label[rows],
        fam,
        fc,
        size[rows],
        unit = "mm"
      )
      h[rows] <- vellum::vl_strheight(
        label[rows],
        fam,
        fc,
        size[rows],
        unit = "mm",
        lineheight = .TEXT_LINEHEIGHT
      )
    }
    return(list(w = w, h = h))
  }
  wh <- vapply(
    seq_along(label),
    function(i) {
      g <- vellum::text_grob(
        label[[i]],
        gp = vellum::vl_gpar(
          fontsize = size[i],
          fontfamily = family[i],
          fontface = face[i],
          lineheight = .TEXT_LINEHEIGHT
        )
      )
      c(
        vellum::vl_convert(vellum::grobwidth(g), "mm"),
        vellum::vl_convert(vellum::grobheight(g), "mm")
      )
    },
    numeric(2)
  )
  list(w = wh[1, ], h = wh[2, ])
}

# The rows of `n` labels that share one font, as a list of row indices.
.font_runs <- function(family, face, n) {
  key <- paste(family %||% "", face %||% "plain", sep = "\r")
  split(seq_len(n), factor(rep_len(key, n), levels = unique(key)))
}

# The vertical metrics (mm) of each label's font (`family` and `face`, one per
# label or NULL for the default) at its size `size` (points), from
# `vellum::vl_font_metrics()`: the line box's `ascent` and `descent`, the
# `cap_height` and `descender` (ink) depths, and `line`, a line of that text
# (1.2 times its size). Metrics scale with the size, so they are read once
# per font, at 100 pt.
.label_font_mm <- function(family, face, size) {
  n <- length(size)
  m <- matrix(0, n, 4, dimnames = list(NULL, .LABEL_METRICS))
  for (rows in .font_runs(family, face, n)) {
    one <- vellum::vl_font_metrics(
      family = if (is.null(family)) "" else family[rows[1]],
      fontface = if (is.null(face)) "plain" else face[rows[1]],
      fontsize = 100,
      unit = "mm"
    )
    m[rows, ] <- rep(unlist(one[.LABEL_METRICS]), each = length(rows))
  }
  k <- size / 100
  list(
    ascent = m[, "ascent"] * k,
    descent = m[, "descent"] * k,
    cap_height = m[, "cap_height"] * k,
    descender = m[, "descender"] * k,
    line = 1.2 * size * 25.4 / 72
  )
}

.LABEL_METRICS <- c("ascent", "descent", "cap_height", "descender")

# The justifications of the drawn rows `idx` (of `n`): a mapped one per row
# is subset with them, so a left-out row does not shift the rest; a single
# value stands for every row.
.just_rows <- function(just, idx, n) {
  if (length(just) > 1L) rep_len(just, n)[idx] else just
}

# Does a justification ask for "inward" or "outward"?
.is_inout <- function(just) {
  is.character(just) && any(just %in% c("inward", "outward"))
}

# Each label's justification when `hj` or `vj` is "inward" or "outward", as
# numbers in [0, 1], or NULL when neither is. As ggplot2's `compute_just()`:
# "inward" justifies a label towards the centre of the panel (left on its left
# half, right on its right half, centred in the middle) and "outward" away from
# it, judged along the axis the text runs on, so a label turned by 90 degrees
# takes its hjust from its vertical position. `xn`, `yn` and `ang` are the
# labels' anchors (trained native units) and angles.
.inout_just <- function(scales, xn, yn, ang, hj, vj) {
  if (!.is_inout(hj) && !.is_inout(vj)) {
    return(NULL)
  }
  n <- length(xn)
  xy <- .xy_units(scales, xn, yn)
  rng <- .panel_scale_range(scales)
  npc <- function(u, r) {
    (as.numeric(vctrs::field(u, "value")) - r[1]) / (r[2] - r[1])
  }
  x <- rep_len(npc(xy$x, rng$x), n)
  y <- rep_len(npc(xy$y, rng$y), n)
  ang <- rep_len(ang, n) %% 360
  ang <- ifelse(ang > 180, ang - 360, ang)
  turned <- abs(ang) > 45 & abs(ang) < 135
  swap <- (ang < -45 & ang > -135) | abs(ang) > 135
  resolve <- function(just, a, b, axis) {
    just <- rep_len(just, n)
    if (!.is_inout(just)) {
      return(.label_just(just, axis))
    }
    pos <- ifelse(turned, b, a)
    dir <- ifelse(
      is.na(pos) | abs(pos - 0.5) <= 1e-3,
      2L,
      ifelse(pos < 0.5, 1L, 3L)
    )
    inward <- (just == "inward" & !swap) | (just == "outward" & swap)
    outward <- (just == "outward" & !swap) | (just == "inward" & swap)
    out <- .label_just(just, axis)
    out[inward] <- c(0, 0.5, 1)[dir[inward]]
    out[outward] <- c(1, 0.5, 0)[dir[outward]]
    out
  }
  list(h = resolve(hj, x, y, "h"), v = resolve(vj, y, x, "v"))
}

# A label's justification as a number in [0, 1]: numbers pass through, and
# the names `geom_label()` takes map to their edge.
.label_just <- function(x, axis) {
  if (is.numeric(x)) {
    return(x)
  }
  x <- as.character(x)
  out <- if (axis == "h") {
    c(left = 0, centre = 0.5, center = 0.5, middle = 0.5, right = 1)[x]
  } else {
    c(bottom = 0, centre = 0.5, center = 0.5, middle = 0.5, top = 1)[x]
  }
  out[is.na(out)] <- 0.5
  unname(out)
}

# A label set ALONG a path: one string per group, its glyphs following the
# group's points (in data order) rotated to the local tangent -- for a contour, a
# curved axis, or a directly-labelled trend line. Distinct from `.emit_text` (one
# label at each point): here the whole group is one run riding one polyline.
# Groups split on style AND label, so two series with different colours or labels
# each get their own run; the label is constant within a run (a per-run string,
# taken from the group's first row). Glyphs follow the tangent, so a label on the
# underside of a closed curve reads upside-down -- reverse the path to flip it.
.emit_text_path <- function(scene, L, scales) {
  n <- L$n
  xn <- rep_len(scales$x$map(L$values$x), n)
  yn <- rep_len(scales$y$map(L$values$y), n)
  col <- rep_len(.text_colour(L, scales, "black"), n)
  alpha <- rep_len(.aes_alpha(L, scales, NA_real_), n)
  label <- rep_len(as.character(L$values$label), n)
  # Honour a mapped `size` (trained size scale) like the other text marks; a run
  # carries one font size, so size joins the grouping key below.
  fs <- rep_len(.aes_size(L, scales, .aes_param(L, "size", 8)), n)
  # `hjust` slides the run along the baseline (left = start of the path, centre,
  # right = end); `vjust` sets the glyphs' standoff from the baseline.
  hj <- L$values$hjust %||% .aes_param(L, "hjust", "centre")
  vj <- L$values$vjust %||% .aes_param(L, "vjust", "centre")
  just <- c(hj[[1]], vj[[1]])
  # Perpendicular standoff in points (+ = left of travel), for a label riding
  # just above or below its curve rather than sitting on it.
  offset <- .aes_param(L, "offset", 0)
  fam <- .aes_param(L, "family", NULL)
  face <- .aes_param(L, "fontface", NULL)
  for (idx in .series_groups(
    L,
    n,
    list(col = col, alpha = alpha, lab = label, size = fs)
  )) {
    lab <- label[idx[1]]
    if (is.na(lab) || !nzchar(lab) || length(idx) < 2L) {
      next # a path needs a label and at least two points
    }
    if (!is.finite(fs[idx[1]])) {
      next # a missing size draws no label
    }
    xy <- .xy_path(scales, xn[idx], yn[idx])
    scene <- .draw(
      scene,
      vellum::text_path_grob(
        lab,
        xy$x,
        xy$y,
        just = just,
        offset = offset,
        gp = vellum::vl_gpar(
          fontsize = fs[idx[1]],
          col = col[idx[1]],
          fontfamily = fam,
          fontface = face,
          alpha = gp_alpha(alpha[idx[1]])
        )
      )
    )
  }
  scene
}
