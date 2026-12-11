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
# (no temp file). `scene_raster()` returns an integer array [channel, x, y] in
# 0:255 with a top-left origin; reshape to the [y, x, channel] 0..1 layout the
# probes below expect (row 1 = top, matching a read-back PNG).
render_px <- function(plot) {
  arr <- vellum::scene_raster(plot)
  aperm(arr, c(3, 2, 1)) / 255
}

# A platform-stable structural digest of a compiled plot, for refactor-safety
# snapshots. It captures only facts vellumplot *computes* — element counts per
# mark type, panel names, and the data-space (not pixel) scale ranges — never
# pixel geometry, which depends on font metrics and so differs between a
# macOS-local run and the Linux CI runner. `scene_model()` is deterministic
# across compiles, and these facts are independent of the vellum version CI
# builds from source, so a snapshot generated locally matches on CI. A
# behaviour-preserving refactor must not change any of them.
scene_digest <- function(plot) {
  m <- vellum::scene_model(vellum::as_vellum_scene(plot))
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

# The trained scales of a plot (resolve its layers, then train). A faceted
# plot trains its position scales per panel, so it needs `panel` (an index
# into `build_panels(p)$panels`): its x and y are that panel's scales and the
# other aesthetics the plot-wide ones.
train_scales <- function(p, panel = NULL) {
  if (is.null(p@facet)) {
    if (!is.null(panel)) {
      stop("`panel` applies only to a faceted plot.", call. = FALSE)
    }
    return(vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p)))
  }
  if (is.null(panel)) {
    stop(
      "A faceted plot trains x and y per panel: pass `panel`.",
      call. = FALSE
    )
  }
  built <- build_panels(p)
  pn <- built$panels[[panel]]
  sc <- built$scales
  sc$x <- pn$x_sc %||% sc$x
  sc$y <- pn$y_sc %||% sc$y
  sc
}

# The built panels of a plot (layout, trained scales, resolved layers).
build_panels <- function(p) vellumplot:::.build_panels(p)

# The first resolved layer of a plot.
resolve1 <- function(p) vellumplot:::.resolve_layers(p)[[1]]

# The resolved values of a plot's first layer.
layer_values <- function(p) resolve1(p)$values

compile_plot <- function(p) vellumplot:::.compile_plot(p)

# The kinds of a plot's legend guides, in order.
guide_kinds <- function(p) {
  vapply(vellumplot:::.legend_guides(train_scales(p)), function(g) g$kind, "")
}

# The keyed elements of a plot or composition's scene, legend keys left out.
keyed_elements <- function(x) {
  el <- vellum::scene_model(vellum::as_vellum_scene(x))$elements
  el[!is.na(el$key) & !startsWith(el$key, "legend:"), , drop = FALSE]
}

# A plot's SVG as one string, through plot_svg() or through the vellum scene.
svg_text <- function(p) paste(plot_svg(p), collapse = "")
scene_svg_of <- function(x) vellum::scene_svg(vellum::as_vellum_scene(x))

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

# The rows the "Removed n rows" warnings `w` count, summed.
removed_count <- function(w) {
  m <- regmatches(w, regexpr("(?<=Removed )[0-9]+(?= rows?)", w, perl = TRUE))
  sum(as.integer(m))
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
