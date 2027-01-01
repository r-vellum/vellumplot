#' @include classes.R compile-guides.R
NULL

#' Binned legend
#'
#' `guide_bins()` draws the legend of a **binned** scale the way ggplot2's
#' `guide_bins()` does: one key per bin, stacked edge to edge, with a small
#' axis beside them whose ticks and labels mark the bin **boundaries** rather
#' than naming each bin as an interval. Use it for [scale_size_binned()]
#' and the binned colour scales ([scale_color_binned()],
#' `scale_*_steps()`, `scale_*_fermenter()`, ...), or for a continuous scale.
#' It follows the legend's
#' direction: keys run top to bottom (smallest first) in a left / right legend
#' and left to right in a top / bottom one, or as `direction =` says.
#'
#' On a continuous scale (colour, fill, size, alpha, ...) it bins the legend as
#' ggplot2 does: the scale's limits and breaks bound the bins, and each key
#' shows the value the scale maps at its bin's midpoint. The marks keep their
#' continuous values.
#'
#' A bins legend is drawn on its own: it does not merge with another legend of
#' the same variable, and it shows no key for missing values. On a discrete
#' scale it is ignored, with a warning, and the scale keeps its usual legend.
#'
#' @param title The legend title, or `NULL` to keep the scale's.
#' @param show.limits Also label the outer limits of the first and last bins.
#'   `NULL` (default) follows the scale's `show.limits` (default `FALSE`: only
#'   the boundaries between bins are labelled).
#' @param reverse Reverse the order of the keys.
#' @param axis Draw the axis line and ticks beside the keys (default `TRUE`).
#' @inheritParams guides
#' @return A guide specification for [guides()] or a scale's `guide`.
#' @seealso [guides()], [guide_coloursteps()] for a binned colour scale as a
#'   segmented bar.
#' @examples
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, size = hp) |>
#'   scale_size_binned() |>
#'   guides(size = guide_bins())
#'
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, color = qsec) |>
#'   scale_color_binned(n = 4) |>
#'   guides(color = guide_bins(show.limits = TRUE)) |>
#'   theme(legend.position = "bottom")
#' @export
guide_bins <- function(
  title = NULL,
  show.limits = NULL,
  reverse = FALSE,
  axis = TRUE,
  position = NULL,
  direction = NULL
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("guide_bins"))
  }
  .check_show_limits(show.limits, null_ok = TRUE)
  for (nm in c("reverse", "axis")) {
    v <- get(nm)
    if (!.is_flag(v)) {
      cli::cli_abort("{.arg {nm}} must be {.code TRUE} or {.code FALSE}.")
    }
  }
  g <- list(
    kind = "bins",
    title = title,
    reverse = reverse,
    axis = axis,
    position = .check_guide_position(position),
    direction = .check_guide_direction(direction)
  )
  g$show.limits <- show.limits
  g
}

# Apply `guide_bins()` to a trained legend scale: flag it `bins` and record the
# bin boundaries the drawer labels (`bin_breaks`, one more than the keys, in key
# order -- `.reverse_guide()` has already flipped the keys when `reverse`). A
# continuous scale is cut into bins at its breaks first (`.continuous_bins()`),
# as ggplot2's guide draws it. A scale with no bins (a discrete one) keeps its
# usual legend, with a warning.
.apply_bins_guide <- function(trained, guide) {
  if (identical(trained$type, "continuous")) {
    trained <- .bins_from_continuous(trained, guide)
  }
  brks <- trained$bin_breaks %||%
    (if (identical(trained$type, "binned")) trained$breaks)
  k <- .bins_n_keys(trained)
  if (is.null(brks) || length(brks) != k + 1L) {
    cli::cli_warn(c(
      "{.fn guide_bins} needs a binned or continuous scale; the {.field {trained$aesthetic}} legend is drawn as usual.",
      i = "Use e.g. {.fn scale_size_binned} or {.fn scale_color_binned}."
    ))
    return(trained)
  }
  ord <- order(as.numeric(brks))
  brks <- as.numeric(brks)[ord]
  labs <- if (length(trained$bin_labels) == length(brks)) {
    trained$bin_labels[ord]
  }
  is_break <- if (length(trained[["bin_break"]]) == length(brks)) {
    trained[["bin_break"]][ord]
  }
  if (isTRUE(guide$reverse)) {
    brks <- rev(brks)
    labs <- rev(labs)
    is_break <- rev(is_break)
  }
  .scale_set(
    trained,
    bins = TRUE,
    bin_breaks = brks,
    bin_labels = labs,
    bins_break = is_break,
    bins_limits = isTRUE(guide$show.limits %||% trained$show_limits),
    bins_axis = !isFALSE(guide$axis)
  )
}

# The number of keys a bins legend draws: one per bin (no NA key).
.bins_n_keys <- function(sc) {
  length(sc$colors %||% sc$legend_breaks %||% sc$levels)
}

# The labels of a bins legend, one per boundary (`k + 1`), formatted like a
# stepped colour bar's; the outer two are only drawn under `show.limits`.
.bins_labels <- function(sc) {
  .steps_break_labels(list(breaks = sc$bin_breaks, bin_labels = sc$bin_labels))
}

# Which boundaries (0-based, 0..k) carry a tick and a label: the inner ones,
# the outer ones under `show.limits` or where they are breaks, as ggplot2's
# guide labels them, and none whose label is missing (a limit of a scale
# with fixed labels).
.bins_shown <- function(sc) {
  k <- .bins_n_keys(sc)
  shown <- if (isTRUE(sc$bins_limits)) 0:k else seq_len(max(k - 1L, 0L))
  if (length(sc[["bins_break"]]) == k + 1L) {
    shown <- sort(union(shown, which(sc[["bins_break"]]) - 1L))
  }
  if (length(sc$bin_labels) == k + 1L && !.is_rich_list(sc$bin_labels)) {
    shown <- setdiff(shown, which(is.na(sc$bin_labels)) - 1L)
  }
  shown
}

# The geometry (mm) of a bins legend, shared by its measurement and its
# drawer. `key_d` is the keys' extent across the run of keys, their width
# in a column and their height in a row (`legend.key.width`,
# `legend.key.height`). Vertical: the keys stack `pitch` apart in a column `key_d` wide; the
# axis runs down their right edge, ticks `tick` long, labels `gap` beyond.
# Horizontal: the keys sit `cell` apart (wide enough that neighbouring boundary
# labels never touch), the axis under them, labels below the ticks.
.bins_geom <- function(g, m, horizontal = FALSE) {
  sc <- g$sc
  k <- .bins_n_keys(sc)
  key_d <- if (horizontal) .guide_key_h(g, m) else .guide_key_w(g, m)
  labs <- .bins_labels(sc)
  shown <- .bins_shown(sc)
  lw <- vapply(labs, .mm_tw, 0, fs = m$text_fs, el = m$text_el)
  lw[-(shown + 1L)] <- 0
  tick <- .LEGEND_TICK_MM
  gap <- m$lab_space / 2
  th <- if (isTRUE(m$show_title) && !is.null(sc$name)) {
    m$title_h + m$title_gap
  } else {
    0
  }
  tw <- if (th > 0) .mm_tw_any(sc$name, m$title_fs, m$title_el) else 0
  # an end label (show.limits) overhangs the key run by half its extent
  if (horizontal) {
    # neighbouring boundary labels sit one cell apart, centred on their ticks
    pair <- if (k > 1L) (lw[-1L] + lw[-(k + 1L)]) / 2 else 0
    cell <- max(.guide_key_w(g, m), max(pair) + m$lab_space)
    over_l <- unname(lw[1]) / 2
    over_r <- unname(lw[k + 1L]) / 2
    width <- max(tw, over_l + k * cell + over_r)
    height <- th + key_d + tick + gap + m$text_h
    list(
      k = k,
      key_d = key_d,
      labs = labs,
      shown = shown,
      tick = tick,
      gap = gap,
      th = th,
      cell = cell,
      x0 = over_l,
      width = width,
      height = height
    )
  } else {
    pitch <- max(.guide_key_h(g, m), m$text_h)
    # (headroom for a label on an outer boundary)
    end <- if (any(c(0L, k) %in% shown)) m$text_h / 2 else 0
    width <- max(tw, m$pad + key_d + tick + gap + max(lw))
    height <- th + 2 * end + k * pitch
    list(
      k = k,
      key_d = key_d,
      labs = labs,
      shown = shown,
      tick = tick,
      gap = gap,
      th = th,
      pitch = pitch,
      end = end,
      width = width,
      height = height
    )
  }
}

# Draw a vertical bins legend into the current viewport (`.draw_guide_v()`).
.draw_guide_bins_v <- function(scene, g, m, rt) {
  m$show_title <- isTRUE(m$show_title) && !is.null(g$sc$name)
  geo <- .bins_geom(g, m)
  txt <- .el_gpar_text(rt[["legend.text"]])
  if (geo$th > 0) {
    scene <- vellum::vl_push(
      scene,
      vellum::vl_viewport(
        y = vellum::vl_unit(1, "npc") - vellum::vl_unit(geo$th / 2, "mm"),
        height = vellum::vl_unit(geo$th, "mm")
      )
    )
    scene <- .draw_guide_title(scene, g$sc$name, rt)
    scene <- vellum::vl_pop(scene)
  }
  run <- geo$k * geo$pitch
  top <- geo$th + geo$end # mm from the top to the first key's top edge
  y_at <- function(d) {
    vellum::vl_unit(1, "npc") - vellum::vl_unit(top + d, "mm")
  }
  key_x <- m$pad + geo$key_d / 2
  for (i in seq_len(geo$k)) {
    scene <- vellum::vl_push(
      scene,
      vellum::vl_viewport(
        x = vellum::vl_unit(key_x, "mm"),
        y = y_at((i - 0.5) * geo$pitch),
        width = vellum::vl_unit(geo$key_d, "mm"),
        height = vellum::vl_unit(geo$pitch, "mm")
      )
    )
    scene <- .draw_key(scene, g, i, m, rt, geo$labs[i])
    scene <- vellum::vl_pop(scene)
  }
  ax <- m$pad + geo$key_d
  line_gp <- vellum::vl_gpar(col = "grey20", lwd = 0.5)
  if (isTRUE(g$sc$bins_axis)) {
    scene <- vellum::vl_draw(
      scene,
      vellum::vl_segments_grob(
        vellum::vl_unit(ax, "mm"),
        y_at(0),
        vellum::vl_unit(ax, "mm"),
        y_at(run),
        gp = line_gp
      )
    )
  }
  for (j in geo$shown) {
    if (isTRUE(g$sc$bins_axis)) {
      scene <- vellum::vl_draw(
        scene,
        vellum::vl_segments_grob(
          vellum::vl_unit(ax, "mm"),
          y_at(j * geo$pitch),
          vellum::vl_unit(ax + geo$tick, "mm"),
          y_at(j * geo$pitch),
          gp = line_gp
        )
      )
    }
    scene <- vellum::vl_draw(
      scene,
      vellum::vl_text_grob(
        geo$labs[j + 1L],
        x = vellum::vl_unit(ax + geo$tick + geo$gap, "mm"),
        y = y_at(j * geo$pitch),
        just = c("left", "centre"),
        gp = txt
      )
    )
  }
  scene
}

# Draw a horizontal bins legend into the current viewport (`.draw_guide_h()`).
.draw_guide_bins_h <- function(scene, g, m, rt) {
  m$show_title <- isTRUE(m$show_title) && !is.null(g$sc$name)
  geo <- .bins_geom(g, m, horizontal = TRUE)
  txt <- .el_gpar_text(rt[["legend.text"]])
  if (geo$th > 0) {
    scene <- vellum::vl_push(
      scene,
      vellum::vl_viewport(
        y = vellum::vl_unit(1, "npc") - vellum::vl_unit(geo$th / 2, "mm"),
        height = vellum::vl_unit(geo$th, "mm")
      )
    )
    scene <- .draw_guide_title(scene, g$sc$name, rt)
    scene <- vellum::vl_pop(scene)
  }
  y_at <- function(d) {
    vellum::vl_unit(1, "npc") - vellum::vl_unit(geo$th + d, "mm")
  }
  x_at <- function(d) vellum::vl_unit(geo$x0 + d, "mm")
  for (i in seq_len(geo$k)) {
    scene <- vellum::vl_push(
      scene,
      vellum::vl_viewport(
        x = x_at((i - 0.5) * geo$cell),
        y = y_at(geo$key_d / 2),
        width = vellum::vl_unit(geo$cell, "mm"),
        height = vellum::vl_unit(geo$key_d, "mm")
      )
    )
    scene <- .draw_key(scene, g, i, m, rt, geo$labs[i])
    scene <- vellum::vl_pop(scene)
  }
  line_gp <- vellum::vl_gpar(col = "grey20", lwd = 0.5)
  if (isTRUE(g$sc$bins_axis)) {
    scene <- vellum::vl_draw(
      scene,
      vellum::vl_segments_grob(
        x_at(0),
        y_at(geo$key_d),
        x_at(geo$k * geo$cell),
        y_at(geo$key_d),
        gp = line_gp
      )
    )
  }
  for (j in geo$shown) {
    if (isTRUE(g$sc$bins_axis)) {
      scene <- vellum::vl_draw(
        scene,
        vellum::vl_segments_grob(
          x_at(j * geo$cell),
          y_at(geo$key_d),
          x_at(j * geo$cell),
          y_at(geo$key_d + geo$tick),
          gp = line_gp
        )
      )
    }
    scene <- vellum::vl_draw(
      scene,
      vellum::vl_text_grob(
        geo$labs[j + 1L],
        x = x_at(j * geo$cell),
        y = y_at(geo$key_d + geo$tick + geo$gap),
        just = c("centre", "top"),
        gp = txt
      )
    )
  }
  scene
}

# The bins ggplot2's `guide_bins()` and `guide_coloursteps()` cut a continuous
# scale `tr` into: its limits and the breaks inside them are the boundaries,
# and each bin is drawn in the value the scale maps at its midpoint. Returns
# `list(bounds, labels, is_break, mids, values, levels)`: `labels` labels
# each boundary (the breaks' own labels, the limits as the scale labels them,
# `limit_labels`, NA where it gives them none; NULL when the breaks' labels
# are typeset), `is_break` flags the boundaries that are breaks (a break on a
# limit is labelled whether or not the limits are), `levels` names each bin
# by its interval.
.continuous_bins <- function(tr) {
  rng <- range(as.numeric(tr$range))
  b <- as.numeric(tr$legend_breaks)
  # (in ascending order: a reversed guide has flipped the breaks)
  keep <- which(is.finite(b) & b >= rng[1] & b <= rng[2])
  keep <- keep[order(b[keep])]
  b <- b[keep]
  blabs <- tr$legend_labels
  rich <- .is_rich_list(blabs)
  blabs <- if (!rich) as.character(blabs)[keep]
  lim_labs <- tr$limit_labels
  if (length(lim_labs) != 2L) {
    lim_labs <- .steps_break_labels(list(breaks = rng))
  }
  bounds <- c(rng[1], b, rng[2])
  labels <- if (!rich) c(lim_labs[1], blabs, lim_labs[2])
  is_break <- c(FALSE, rep(TRUE, length(b)), FALSE)
  # (a break on a limit stands for it, with its own label)
  keep <- c(!rng[1] %in% b, rep(TRUE, length(b)), !rng[2] %in% b)
  bounds <- bounds[keep]
  labels <- labels[keep]
  is_break <- is_break[keep]
  mids <- (utils::head(bounds, -1) + utils::tail(bounds, -1)) / 2
  shown <- .steps_break_labels(list(breaks = bounds))
  if (!is.null(labels)) {
    shown[!is.na(labels)] <- labels[!is.na(labels)]
  }
  levels <- paste0(
    ifelse(seq_along(mids) == 1L, "[", "("),
    utils::head(shown, -1),
    ", ",
    utils::tail(shown, -1),
    "]"
  )
  list(
    bounds = bounds,
    labels = labels,
    is_break = is_break,
    mids = mids,
    values = tr$map(mids),
    levels = levels
  )
}

# Continuous legend scale `tr` keyed by its bins (`.continuous_bins()`) for
# `guide_bins()`: one key per bin, in key order (reversed under `reverse`),
# with the bin boundaries ready for `.apply_bins_guide()`. A colour scale
# draws its keys as swatches (`keyed`), any other aesthetic in its mapped
# sizes, opacities or widths.
.bins_from_continuous <- function(tr, guide) {
  if (length(tr$range) != 2L || length(tr$legend_breaks) == 0L) {
    return(tr)
  }
  cb <- .continuous_bins(tr)
  if (length(cb$mids) < 1L) {
    return(tr)
  }
  key <- function(x) if (isTRUE(guide$reverse)) rev(x) else x
  # the mapped sizes, opacities or widths change with the keys in one step,
  # so the key vectors keep equal lengths
  field <- intersect(
    c("legend_sizes", "legend_alphas", "legend_widths"),
    names(tr)
  )
  tr <- rlang::exec(
    .scale_set,
    tr,
    legend_breaks = key(cb$mids),
    legend_labels = key(cb$levels),
    bin_breaks = cb$bounds,
    bin_labels = cb$labels,
    bin_break = cb$is_break,
    !!!rlang::set_names(rep(list(key(cb$values)), length(field)), field)
  )
  if (identical(.AES_REGISTRY[[tr$aesthetic]]$guide, "color")) {
    return(.scale_set(
      tr,
      keyed = list(
        levels = key(cb$levels),
        labels = key(cb$levels),
        colors = key(unname(cb$values)),
        at = key(cb$mids)
      )
    ))
  }
  # The bin each value falls in, named as its key (`.legend_membership()`),
  # closed as the key labels read: "[lo, b1]", then "(b1, b2]", ... The
  # scale's `oob` applies first, as `map` applies it, so a value squished
  # onto the range joins the end bin it is drawn in; a censored one, or one
  # kept outside the range, joins none.
  bounds <- cb$bounds
  bin_keys <- cb$levels
  oob <- tr$oob %||% scales::oob_keep
  rng <- range(as.numeric(tr$range))
  tr$class_label <- function(x) {
    x <- oob(as.numeric(x), range = rng)
    out <- bin_keys[.class_index(x, bounds, right = TRUE)]
    out[!is.finite(x) | x < bounds[[1L]] | x > bounds[[length(bounds)]]] <-
      NA_character_
    out
  }
  .validate_trained_scale(tr)
}
