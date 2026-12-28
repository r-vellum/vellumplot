# `theme(legend.position = "auto")`: the legend goes inside the panels, at a
# spot the marks leave empty, or to the right of them where there is none.
#
# The spot is found on the plot drawn once without its legend: that probe is
# rasterised at a low resolution with the plot and panel backgrounds, the
# grid lines and the panel border left out, so every pixel with ink over the
# panel area is a mark, a strip or an annotation. Ink is read rather than
# the scene's boxes because a scene keeps one box per grob, and the box of a
# scatter's points grob covers its whole cloud, leaving no room inside it.
# Then the legend's box (measured as an inside legend) is tried, with a
# little clearance, at the panel area's corners and the middles of its
# edges, the corners first, as matplotlib's `loc = "best"` does; the first
# spot clear of ink takes it. Where none is clear, any spot on the probe's
# grid that is clear will do, the one nearest a corner; where no spot is
# clear the legend goes to the right. An animation places its legend once,
# from the whole plot, so it stays put through the frames. A faceted plot
# has its legend placed in the panel area as a whole, as an inside legend
# is, so an empty facet slot or the corner of a sparse panel can take it.

# The probe's resolution (dots per inch): about half a millimetre a pixel.
.AUTO_LEGEND_DPI <- 48

# The clearance (mm) kept between an auto-placed legend and the nearest ink.
.AUTO_LEGEND_PAD_MM <- 1

# The anchors tried, in order, as c(x, y) in panel-area fractions: the four
# corners (top right first), then the middles of the top, bottom, left and
# right edges, then the centre.
.AUTO_LEGEND_ANCHORS <- list(
  c(1, 1),
  c(0, 1),
  c(0, 0),
  c(1, 0),
  c(0.5, 1),
  c(0.5, 0),
  c(0, 0.5),
  c(1, 0.5),
  c(0.5, 0.5)
)

# `spec` with an auto legend placed: inside at the spot `.auto_legend_spot()`
# finds, else on the right. Any other legend position returns `spec` as it
# is. `fits` is the date-break fit cache of the compile that draws the
# plot (`.compile_ctx()`): the probes lay out the panel the plot draws, so
# they share it.
.resolve_auto_legend <- function(spec, fits = new.env(parent = emptyenv())) {
  rt <- .resolve_theme(.theme_of(spec))
  if (!identical(rt[["legend.position"]], "auto")) {
    return(spec)
  }
  inside <- theme(spec, legend.position = "inside")
  box <- .auto_legend_box(inside, fits)
  at <- if (!is.null(box)) {
    .auto_legend_spot(.auto_legend_ink(spec, fits), box)
  }
  if (is.null(at)) {
    return(theme(spec, legend.position = "right"))
  }
  theme(
    inside,
    legend.position.inside = at,
    legend.justification = at
  )
}

# The size (mm, width and height) of the inside legend of `spec`, as its
# plan measures it, or NULL when it has none. `fits`: the date-break fit
# cache it shares (`.resolve_auto_legend()`).
.auto_legend_box <- function(spec, fits = new.env(parent = emptyenv())) {
  ctx <- .compile_ctx(fits = fits)
  old <- .ctx_bind(ctx)
  on.exit(.ctx_bind(old))
  plan <- .plan_solve(.plan_build(spec, ctx = ctx))
  box <- plan$lay$legend_inside_box
  if (is.null(box)) {
    return(NULL)
  }
  c(box[[1]], box[[2]])
}

# The ink over the panel area of `spec` drawn without its legend: a logical
# matrix, rows from the top, TRUE where a pixel is inked, with the area's
# size (`w`, `h`, mm) as attributes. The probe is compiled at the plot's
# own resolution, as the plot is (so its date-break fit, `fits`, is the
# plot's), and rasterised at the probe's.
.auto_legend_ink <- function(spec, fits = new.env(parent = emptyenv())) {
  blank <- element_blank()
  probe <- theme(
    spec,
    legend.position = "none",
    plot.background = blank,
    panel.background = blank,
    panel.border = blank,
    panel.grid = blank,
    panel.grid.major = blank,
    panel.grid.minor = blank,
    panel.grid.major.x = blank,
    panel.grid.major.y = blank,
    panel.grid.minor.x = blank,
    panel.grid.minor.y = blank
  )
  scene <- suppressWarnings(suppressMessages(
    .compile_plot(probe, ctx = .compile_ctx(fits = fits))
  ))
  scene <- S7::set_props(scene, dpi = .AUTO_LEGEND_DPI)
  pan <- vellum::vl_scene_model(scene)$panels
  pan <- pan[grepl("^panel-", pan$name), , drop = FALSE]
  px <- vellum::vl_scene_raster(scene)
  nx <- dim(px)[2]
  ny <- dim(px)[3]
  # (the panels' viewports, not their ink: blanked, a panel may have none;
  # a pixel in from each edge, past the ticks' antialiased ends)
  x0 <- max(1L, ceiling(min(pan$px0)) + 1L)
  x1 <- min(nx, floor(max(pan$px1)) - 1L)
  y0 <- max(1L, ceiling(min(pan$py0)) + 1L)
  y1 <- min(ny, floor(max(pan$py1)) - 1L)
  ink <- t(px[4, x0:x1, y0:y1, drop = FALSE][1, , ] > 0)
  mm <- 25.4 / scene@dpi
  structure(ink, w = (x1 - x0 + 1) * mm, h = (y1 - y0 + 1) * mm)
}

# Where a legend box of `box` mm (width, height) goes on the panel area
# whose ink is `ink` (`.auto_legend_ink()`): c(x, y) in panel-area
# fractions, the point of the box at those fractions (its justification),
# or NULL when the box fits nowhere clear of the ink.
.auto_legend_spot <- function(ink, box) {
  ny <- nrow(ink)
  nx <- ncol(ink)
  w_mm <- attr(ink, "w")
  h_mm <- attr(ink, "h")
  pad <- .AUTO_LEGEND_PAD_MM
  # the box and its clearance, in pixels
  bw <- ceiling((box[1] + pad) / w_mm * nx)
  bh <- ceiling((box[2] + pad) / h_mm * ny)
  if (bw > nx || bh > ny) {
    return(NULL)
  }
  # inked pixels summed over every top-left corner's box (an integral image)
  sat <- matrix(0L, ny + 1L, nx + 1L)
  sat[-1L, -1L] <- t(apply(apply(ink, 2L, cumsum), 1L, cumsum))
  inked <- function(r, c) {
    sat[r + bh, c + bw] - sat[r, c + bw] - sat[r + bh, c] + sat[r, c]
  }
  for (a in .AUTO_LEGEND_ANCHORS) {
    c0 <- round(a[1] * (nx - bw)) + 1L
    r0 <- round((1 - a[2]) * (ny - bh)) + 1L
    if (inked(r0, c0) == 0L) {
      return(a)
    }
  }
  rs <- seq_len(ny - bh + 1L)
  cs <- seq_len(nx - bw + 1L)
  free <- sat[rs + bh, cs + bw] -
    sat[rs, cs + bw] -
    sat[rs + bh, cs] +
    sat[rs, cs] ==
    0L
  if (!any(free)) {
    return(NULL)
  }
  at <- which(free, arr.ind = TRUE)
  # each clear box as the fractions an inside legend is placed and
  # justified at, and the one nearest a corner
  fx <- if (nx > bw) (at[, 2] - 1) / (nx - bw) else rep(0.5, nrow(at))
  fy <- if (ny > bh) 1 - (at[, 1] - 1) / (ny - bh) else rep(0.5, nrow(at))
  corner <- pmin(fx, 1 - fx)^2 + pmin(fy, 1 - fy)^2
  i <- which.min(corner)
  c(fx[i], fy[i])
}
