#' @include classes.R vplot.R theme.R vgraph.R
NULL

# A chrome-free theme that blanks the plot background (so the box is transparent
# -- a sparkline exists to be embedded) and reserves only `margin` (t,r,b,l mm)
# around the panel. The default is a zero margin (tight fill); a line sparkline
# with dots passes a small horizontal margin so its first/last-point dots aren't
# cropped at the box edge (the vertical pad in the emitter reserves the top/bottom
# dot room).
.theme_sparkline <- function(margin = c(0, 0, 0, 0)) {
  .merge_theme(
    .theme_vgraph(),
    list(
      plot.margin = margin,
      panel.spacing = 0,
      plot.background = element_blank()
    )
  )
}

# Length in `units` -> inches, for the sparkline's physical page size.
.spark_inches <- function(x, units) {
  switch(
    units,
    mm = x / 25.4,
    cm = x / 2.54,
    `in` = x,
    pt = x / 72,
    cli::cli_abort(
      "{.arg units} must be one of {.val {c('mm','cm','in','pt')}}."
    )
  )
}

# The sparkline's alt text, read from its values: how many there are, their
# range and the last one, the facts a reader takes from a word-sized trend.
.spark_alt <- function(values) {
  fin <- values[is.finite(values)]
  num <- function(v) format(v, digits = 4L, trim = TRUE)
  paste0(
    "Sparkline of ",
    length(fin),
    if (length(fin) == 1L) " value" else " values",
    " from ",
    num(min(fin)),
    " to ",
    num(max(fin)),
    ", last ",
    num(fin[length(fin)]),
    "."
  )
}

#' Sparklines — tiny word-sized charts
#'
#' `vsparkline()` builds a compact, axis-free chart of a single numeric series,
#' sized in physical units (mm by default) so it reads as a *word-sized graphic*
#' (Tufte's sparkline) — for a table cell, a caption, or a dashboard tile. It is a
#' self-contained [PlotSpec]: render it with [render_plot()], drop it into a
#' composition with [inset()], or (soon) a table cell.
#'
#' Three shapes via `type`: a `"line"` trend (with optional dots on its extremes
#' or last point), a `"bar"` column micro-chart, and a `"winloss"` chart of equal
#' up/down bars about a baseline (for streaks of wins/losses, gains/drops).
#'
#' The chart fills its box with no axes, gridlines, labels, or legend. Its alt
#' text ([plot_alt()], also the SVG's `<desc>`) gives the number of values,
#' their range and the last value; set your own with `labs(alt = )`.
#'
#' @param values A numeric vector (the series), length >= 2.
#' @param type `"line"` (default), `"bar"`, or `"winloss"`.
#' @param color Trend / bar colour. `NULL` (the default) is the theme's
#'   `col_mix(ink, paper, 0.3)`: `"grey30"` on a light theme, a light grey on a
#'   dark one such as [theme_cyberpunk()].
#' @param points For `type = "line"`, which points get a dot: `"extremes"`
#'   (default -- the min and max), `"last"`, or `"none"`.
#' @param point_color Dot colour. `NULL` (the default) is the theme's accent
#'   colour ([element_geom()]), else `"firebrick"`.
#' @param baseline For `"bar"`, the value bars grow from (default `0`); for
#'   `"winloss"`, the threshold separating a win (`>=`) from a loss (default `0`).
#' @param win_color,loss_color For `"winloss"`, the up / down bar colours.
#'   `win_color = NULL` (the default) is the theme's accent colour, else blue;
#'   `loss_color` defaults to red.
#' @param linewidth Trend line width (default `1`).
#' @param point_size Dot **diameter** in mm (default `1.4`).
#' @param width,height,units Physical size of the sparkline; `units` is one of
#'   `"mm"` (default), `"cm"`, `"in"`, `"pt"`. Default `20 x 6` mm.
#' @param dpi Resolution for raster output.
#' @return A [PlotSpec].
#' @seealso [render_plot()], [inset()]
#' @examples
#' set.seed(1)
#' vsparkline(cumsum(rnorm(30)))
#' vsparkline(rpois(20, 5), type = "bar")
#' vsparkline(sample(c(-1, 1), 20, replace = TRUE), type = "winloss")
#' @export
vsparkline <- function(
  values,
  type = c("line", "bar", "winloss"),
  color = NULL,
  points = c("extremes", "last", "none"),
  point_color = NULL,
  baseline = 0,
  win_color = NULL,
  loss_color = "#d7301f",
  linewidth = 1,
  point_size = 1.4,
  width = 20,
  height = 6,
  units = "mm",
  dpi = 96
) {
  type <- rlang::arg_match(type)
  points <- rlang::arg_match(points)
  values <- as.numeric(values)
  if (length(values) < 2L || !any(is.finite(values))) {
    cli::cli_abort("{.arg values} must be a numeric vector of length >= 2.")
  }
  w_in <- .spark_inches(width, units)
  h_in <- .spark_inches(height, units)
  df <- data.frame(.i = seq_along(values), .v = values)
  # A line sparkline's first/last-point dot can sit on the box's left/right edge;
  # reserve a horizontal margin of the dot radius plus a small gap (mm) so the dot
  # sits fully inside the box. (The emitter's vertical pad handles the top/bottom
  # dot room.)
  hm <- if (type == "line" && points != "none") point_size / 2 + 0.4 else 0
  p <- PlotSpec(
    data = df,
    coord = CoordSpec(kind = "cartesian"), # free aspect; chrome-free via the theme
    theme = .theme_sparkline(margin = c(0, hm, 0, hm)),
    # The data columns `.i`/`.v` are internal; screen readers announce the
    # axis labels and the alt text, so both describe the series instead.
    labels = list(x = "index", y = "value", alt = .spark_alt(values)),
    width = as.double(w_in),
    height = as.double(h_in),
    dpi = as.double(dpi)
  )
  p <- .add_layer(
    p,
    "sparkline",
    rlang::quos(x = .i, y = .v),
    stat_params = list(
      type = type,
      color = color,
      points = points,
      point_color = point_color,
      baseline = as.numeric(baseline),
      win_color = win_color,
      loss_color = loss_color,
      linewidth = linewidth,
      point_size = point_size
    )
  )
  # a sparkline stays axis-free under any theme (`.theme_of()`)
  attr(p, "vp_sparkline") <- TRUE
  # ... and keeps the room of its end dots
  attr(p, "vp_sparkline_margin") <- c(0, hm, 0, hm)
  p
}
