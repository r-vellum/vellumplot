# `withr` and `vctrs` are Suggests, so the two of their functions the suite uses
# are wrapped here behind `skip_if_not_installed()`. Without this a test errors
# (rather than skips) under `R CMD check --as-cran` with
# `_R_CHECK_DEPENDS_ONLY_=true`, where Suggests are not installed.
#
# `local_tempfile()` forwards `.local_envir` so cleanup still defers to the
# calling test frame (its default `parent.frame()` is the caller), matching a
# direct `withr::local_tempfile()` call.
local_tempfile <- function(..., .local_envir = parent.frame()) {
  skip_if_not_installed("withr")
  withr::local_tempfile(..., .local_envir = .local_envir)
}

vctrs_field <- function(x, i) {
  skip_if_not_installed("vctrs")
  vctrs::field(x, i)
}

# Compile a plot and read its pixels back via vellum's public raster accessor
# (no temp file). `vl_scene_raster()` returns an integer array [channel, x, y] in
# 0:255 with a top-left origin; reshape to the [y, x, channel] 0..1 layout the
# probes below expect (row 1 = top, matching a read-back PNG).
render_px <- function(plot) {
  arr <- vellum::vl_scene_raster(plot)
  aperm(arr, c(3, 2, 1)) / 255
}

# A platform-stable structural digest of a compiled plot, for refactor-safety
# snapshots. It captures only facts vellumplot *computes* — element counts per
# mark type, panel names, and the data-space (not pixel) scale ranges — never
# pixel geometry, which depends on font metrics and so differs between a
# macOS-local run and the Linux CI runner. `vl_scene_model()` is deterministic
# across compiles, and these facts are independent of the vellum version CI
# builds from source, so a snapshot generated locally matches on CI. A
# behaviour-preserving refactor must not change any of them.
scene_digest <- function(plot) {
  m <- vellum::vl_scene_model(vellum::as_vellum_scene(plot))
  el <- m$elements
  pan <- m$panels
  marks <- sort(table(el$mark))
  # Data-space scale ranges per drawing panel. Only `panel-*` panels carry
  # trained scales; the plot background, legend, and facet strips have layout
  # 0..1 ranges that are artefacts, not trained scales, so exclude them.
  is_data_panel <- grepl("^panel-", pan$name)
  scales <- lapply(which(is_data_panel), function(i) {
    list(
      panel = pan$name[i],
      x = round(c(pan$xscale_lo[i], pan$xscale_hi[i]), 3),
      y = round(c(pan$yscale_lo[i], pan$yscale_hi[i]), 3)
    )
  })
  list(
    n_elements = nrow(el),
    marks = as.list(marks),
    panels = sort(unique(pan$name)),
    scales = scales
  )
}

# Count pixels whose RGB is within `tol` of a target (each channel 0..1).
count_near <- function(img, rgb, tol = 0.06) {
  r <- img[,, 1]
  g <- img[,, 2]
  b <- img[,, 3]
  sum(abs(r - rgb[1]) < tol & abs(g - rgb[2]) < tol & abs(b - rgb[3]) < tol)
}

# Does a rectangular region (fractional bounds) contain near-black ink?
has_ink <- function(img, rows, cols, thresh = 0.3) {
  H <- dim(img)[1]
  W <- dim(img)[2]
  rr <- seq(max(1, floor(rows[1] * H)), min(H, ceiling(rows[2] * H)))
  cc <- seq(max(1, floor(cols[1] * W)), min(W, ceiling(cols[2] * W)))
  sub <- img[rr, cc, 1:3, drop = FALSE]
  any(rowSums(sub <= thresh, dims = 2) == 3)
}

# How many near-black ink pixels a rectangular region (fractional bounds) holds.
# Use relative counts (a solid mark vs a stray label/anti-aliased pixel) rather
# than exact emptiness, which is fragile across platforms' font/AA rendering.
count_ink <- function(img, rows, cols, thresh = 0.3) {
  H <- dim(img)[1]
  W <- dim(img)[2]
  rr <- seq(max(1, floor(rows[1] * H)), min(H, ceiling(rows[2] * H)))
  cc <- seq(max(1, floor(cols[1] * W)), min(W, ceiling(cols[2] * W)))
  sub <- img[rr, cc, 1:3, drop = FALSE]
  sum(rowSums(sub <= thresh, dims = 2) == 3)
}

# How many pixels in a rectangular region are a near-uniform grey of value `rgb`
# (each channel within `tol`). Used to detect a grey area fill (e.g. grey35
# marginal densities) that `count_ink`'s near-black test would miss.
count_ink_grey <- function(img, rows, cols, rgb = 0.349, tol = 0.06) {
  H <- dim(img)[1]
  W <- dim(img)[2]
  rr <- seq(max(1, floor(rows[1] * H)), min(H, ceiling(rows[2] * H)))
  cc <- seq(max(1, floor(cols[1] * W)), min(W, ceiling(cols[2] * W)))
  r <- img[rr, cc, 1]
  g <- img[rr, cc, 2]
  b <- img[rr, cc, 3]
  sum(abs(r - rgb) < tol & abs(g - rgb) < tol & abs(b - rgb) < tol)
}

# Shared shortcuts into the compile pipeline, used across the test files.

# The trained scales of an unfaceted plot (resolve its layers, then train). A
# faceted plot trains its position scales per panel: read them from
# `build_panels(p)$panels`.
train_scales <- function(p) {
  if (!is.null(p@facet)) {
    stop(
      "A faceted plot trains x and y per panel: use `build_panels()`.",
      call. = FALSE
    )
  }
  vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p))
}

# The built panels of a plot (layout, trained scales, resolved layers).
build_panels <- function(p) vellumplot:::.build_panels(p)

# The first resolved layer of a plot.
resolve1 <- function(p) vellumplot:::.resolve_layers(p)[[1]]

# The resolved values of a plot's first layer.
layer_values <- function(p) resolve1(p)$values

compile_plot <- function(p) vellumplot:::.compile_plot(p)

# The resolved theme of a plot.
plot_theme <- function(p) {
  vellumplot:::.resolve_theme(vellumplot:::.theme_of(p))
}

# The layout `.build_layout()` solves for a plot: with its legend guides when
# `guides`, its coord when `coord`, and its page size when `page`.
lay_of <- function(p, guides = FALSE, coord = FALSE, page = FALSE) {
  pl <- vellumplot:::.build_panels(p)
  vellumplot:::.build_layout(
    pl,
    if (guides) vellumplot:::.legend_guides(pl$scales) else list(),
    p@labels,
    plot_theme(p),
    coord = if (coord) vellumplot:::.coord_of(p),
    page_width = if (page) p@width,
    page_height = if (page) p@height
  )
}

# animate(), muffling the warning that the states cut rather than tween and
# the note that marks without a data_id pair by row order (mtcars by cyl draws
# a different number of points per state). Tests of those two say so with
# expect_warning() and expect_message() on animate() itself.
quiet_animate <- function(...) {
  muffle_row_order(
    suppressWarnings(animate(...), classes = "vellumplot_anim_cut")
  )
}

# Evaluate `expr`, muffling animate()'s note that marks without a data_id pair
# by row order.
muffle_row_order <- function(expr) {
  suppressMessages(expr, classes = "vellumplot_anim_row_order")
}

# Sorted unique text drawn in a scene's SVG (axis tick labels, titles, ...).
svg_labels <- function(scene) {
  svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(scene))
  m <- regmatches(svg, gregexpr(">([^<>]+)</text>", svg))[[1L]]
  sort(unique(gsub(">|</text>", "", m)))
}

# The kinds of a plot's legend guides, in order.
guide_kinds <- function(p) {
  vapply(vellumplot:::.legend_guides(train_scales(p)), function(g) g$kind, "")
}

# The keyed elements of a plot or composition's scene, legend keys left out.
keyed_elements <- function(x) {
  el <- vellum::vl_scene_model(vellum::as_vellum_scene(x))$elements
  el[!is.na(el$key) & !startsWith(el$key, "legend:"), , drop = FALSE]
}

# A plot's SVG as one string, through plot_svg() or through the vellum scene.
svg_text <- function(p) paste(plot_svg(p), collapse = "")
scene_svg_of <- function(x) vellum::vl_scene_svg(vellum::as_vellum_scene(x))

# The stroke widths of a mark layer's own paths, in draw order. Split on the
# vellum group tags and keep the pieces belonging to this layer, so a polar
# panel (whose mark group wraps its paths in a clip `<g>`) counts the same way.
mark_widths <- function(plot, layer = "layer-1") {
  parts <- strsplit(scene_svg_of(plot), "<g data-vellum-", fixed = TRUE)[[1]]
  mine <- parts[startsWith(parts, paste0('id="', layer, "-"))]
  w <- regmatches(mine, gregexpr('stroke-width="[0-9.]+"', mine))
  as.numeric(sub('"$', "", sub('stroke-width="', "", unlist(w))))
}

# A plot's SVG as render_plot() writes it, with the per-render ids made
# stable so two renders compare equal.
svg_file_of <- function(p) {
  f <- local_tempfile(fileext = ".svg")
  render_plot(p, f)
  gsub("vl[0-9]+", "vlID", paste(readLines(f), collapse = "\n"))
}

# The provenance records of a plot's elements of one mark.
provenance_of <- function(p, mark) {
  pr <- attr(vellum::as_vellum_scene(p), "vellumplot_provenance")
  Filter(function(e) identical(e$mark, mark), pr)
}

# Evaluate `expr`, muffling its warnings of class `class`; returns their
# messages.
collect_warnings <- function(expr, class = "warning") {
  w <- character()
  withCallingHandlers(
    expr,
    warning = function(c) {
      if (inherits(c, class)) {
        w <<- c(w, conditionMessage(c))
        invokeRestart("muffleWarning")
      }
    }
  )
  w
}

# The rows the "Removed n rows" warnings `w` count, summed. Only a message
# that starts "Removed n row(s) " counts.
removed_count <- function(w) {
  m <- regmatches(w, regexec("^Removed ([0-9]+) rows? ", w))
  sum(vapply(m, function(x) if (length(x)) as.integer(x[[2L]]) else 0L, 0L))
}

# Evaluate `expr`, muffling its messages of class `class`; returns their text.
collect_messages <- function(expr, class = "message") {
  m <- character()
  withCallingHandlers(
    expr,
    message = function(c) {
      if (inherits(c, class)) {
        m <<- c(m, conditionMessage(c))
        invokeRestart("muffleMessage")
      }
    }
  )
  m
}

# Evaluate `expr` without the message `mark_smooth()` gives when it settles
# a default method or formula, for tests about those defaults.
quiet_smooth <- function(expr) {
  suppressMessages(expr, classes = "vellumplot_smooth_method")
}

# Evaluate `expr` without the message a ridgeline gives when it picks its
# joint bandwidth.
quiet_ridges <- function(expr) {
  suppressMessages(expr, classes = "vellumplot_ridge_bandwidth")
}

# Render a plot to a PNG and expect a non-empty file.
expect_renders <- function(p) {
  f <- local_tempfile(fileext = ".png")
  render_plot(p, f)
  expect_gt(file.info(f)$size, 0)
}
