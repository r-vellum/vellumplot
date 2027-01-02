#' @include classes.R marks.R
NULL

#' Add a one-off annotation
#'
#' Draw a single mark (or a short vector of them) from values supplied directly,
#' rather than mapping a data column. The values become a small inline layer
#' `data` frame, so annotations are independent of the plot data (and repeat on
#' every facet panel). Supported `geom`s: `"text"`, `"label"`, `"point"`,
#' `"segment"`, `"rect"`, `"grob"`, and `"sparkline"`.
#'
#' `"grob"` places an arbitrary vellum grob (or a [PlotSpec], e.g. a
#' [vsparkline()]) at data coordinate(s), in a box of physical size — a general
#' "glyph / chart in a panel" seam. `"sparkline"` is the convenience for the
#' common case: pass `values =` and it builds and places a [vsparkline()].
#'
#' @param plot A [PlotSpec].
#' @param geom The annotation geometry: one of `"text"`, `"label"`, `"point"`,
#'   `"segment"`, `"rect"`, `"grob"`, `"sparkline"`.
#' @param x,y Position (text/label/point/grob/sparkline; segment start).
#' @param xend,yend Segment end.
#' @param xmin,xmax,ymin,ymax Rectangle extent.
#' @param label Text to draw (text/label): a string, or a rich label such as
#'   [vl_md()] or [vl_tex()] (a list of them for several positions).
#' @param ... Constant aesthetics passed to the mark (e.g. `color`, `fill`,
#'   `alpha`, `size`). For `"grob"`: `grob =` (a vellum grob or `PlotSpec`). For
#'   `"sparkline"`: `values =` plus any [vsparkline()] argument. Both accept
#'   `width`/`height`/`units` (the box, default `20 x 6` mm) and
#'   `halign` (`"left"`/`"centre"`/`"right"`) / `valign`
#'   (`"top"`/`"centre"`/`"bottom"`) to anchor the box relative to `(x, y)`.
#' @return The modified [PlotSpec].
#' @examples
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg) |>
#'   annotate("text", x = 4, y = 30, label = "note") |>
#'   annotate("rect", xmin = 3, xmax = 4, ymin = 15, ymax = 20, alpha = 0.2)
#' \dontrun{
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg) |>
#'   annotate("sparkline", x = 4, y = 30, values = cumsum(rnorm(30)))
#' }
#' @export
annotate <- function(
  plot,
  geom,
  x = NULL,
  y = NULL,
  xend = NULL,
  yend = NULL,
  xmin = NULL,
  xmax = NULL,
  ymin = NULL,
  ymax = NULL,
  label = NULL,
  ...
) {
  .check_plot(plot)
  geom <- rlang::arg_match0(
    geom,
    c("text", "label", "point", "segment", "rect", "grob", "sparkline")
  )
  n_before <- length(plot@layers)
  out <- switch(
    geom,
    text = ,
    label = {
      .req(geom, x = x, y = y, label = label)
      # A rich label (vl_md() / vl_tex(), or a list of them) is not a column: it
      # reaches the mark as a value, drawn at every position (or one each).
      d <- if (.is_rich(label) || is.list(label)) {
        data.frame(x = x, y = y)
      } else {
        data.frame(x = x, y = y, label = label, stringsAsFactors = FALSE)
      }
      mk <- if (geom == "text") mark_text else mark_label
      mk(plot, x = x, y = y, label = label, ..., data = d)
    },
    point = {
      .req(geom, x = x, y = y)
      d <- data.frame(x = x, y = y)
      mark_point(plot, x = x, y = y, ..., data = d)
    },
    segment = {
      .req(geom, x = x, y = y, xend = xend, yend = yend)
      d <- data.frame(x = x, y = y, xend = xend, yend = yend)
      mark_segment(plot, x = x, y = y, xend = xend, yend = yend, ..., data = d)
    },
    rect = {
      .req(geom, xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax)
      # Carry the bounds through unchanged rather than converting to centre +
      # size here: `xmin = -Inf, xmax = Inf` would collapse to `x = NaN,
      # width = Inf` and the row would be dropped at draw time. The `rect`
      # emitter clamps infinite bounds to the panel edge, where the range is
      # known (see `.emit_rect`).
      d <- data.frame(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax)
      mark_rect(
        plot,
        xmin = xmin,
        xmax = xmax,
        ymin = ymin,
        ymax = ymax,
        ...,
        data = d
      )
    },
    grob = {
      # Place an arbitrary vellum grob (or a PlotSpec, e.g. a vsparkline) at data
      # coordinate(s), sized in physical units -- a general "chart/glyph in a
      # panel" seam.
      .req(geom, x = x, y = y)
      args <- list(...)
      g <- args$grob
      if (is.null(g)) {
        cli::cli_abort(
          'annotate("grob") needs a {.arg grob} (a vellum grob or a {.cls PlotSpec})).'
        )
      }
      .annotate_grob(plot, x, y, g, args)
    },
    sparkline = {
      # A word-sized sparkline at data coordinate(s): build the vsparkline and
      # place it like a grob.
      .req(geom, x = x, y = y)
      args <- list(...)
      if (is.null(args$values)) {
        cli::cli_abort('annotate("sparkline") needs {.arg values}.')
      }
      place <- c("width", "height", "units", "halign", "valign")
      spark_args <- args[setdiff(names(args), c("values", place))]
      g <- do.call(vsparkline, c(list(values = args$values), spark_args))
      .annotate_grob(plot, x, y, g, args)
    }
  )
  # (`setdiff()`, not a negative index: `x[-integer(0)]` drops everything when
  # the plot had no layers before)
  for (i in setdiff(seq_along(out@layers), seq_len(n_before))) {
    out@layers[[i]]@annotation <- TRUE
  }
  out
}

# Add a "grob" annotation layer: draw `g` (a vellum grob or a PlotSpec) at each
# (x, y), in a box of physical size `width` x `height` (in `units`), aligned by
# `halign`/`valign`. Carried through `stat_params`; drawn by `.emit_grob`.
.annotate_grob <- function(plot, x, y, g, args) {
  n <- max(length(x), length(y))
  d <- data.frame(x = rep_len(x, n), y = rep_len(y, n))
  .add_layer(
    plot,
    "grob",
    rlang::quos(x = x, y = y),
    stat_params = list(
      grob = g,
      width = args$width %||% 20,
      height = args$height %||% 6,
      units = args$units %||% "mm",
      halign = args$halign %||% "centre",
      valign = args$valign %||% "centre"
    ),
    data = d
  )
}

#' Rectangle mark
#'
#' `mark_rect()` draws one rectangle per row, spanning `xmin`..`xmax` by
#' `ymin`..`ymax` (ggplot2's `geom_rect()`). Unlike [mark_tile()] (a centre and
#' a size), it takes the corner bounds, so an infinite bound reaches the panel
#' edge: `xmin = -Inf, xmax = Inf` shades a full-width band. `fill` fills
#' (default `"grey35"`) and `color` outlines; a `color` given without any
#' `fill` fills the rectangle instead, as for [mark_tile()].
#' [annotate()]`("rect", ...)` draws a one-off rectangle.
#'
#' @inheritParams mark_point
#' @param ... Encodings (tidy-eval): `xmin`, `xmax`, `ymin`, `ymax` (+ `fill`,
#'   `color`, `alpha`, `linewidth`, `pattern`).
#' @return The modified [PlotSpec].
#' @examples
#' recs <- data.frame(
#'   start = c(1, 4, 7), end = c(3, 5, 10),
#'   party = c("A", "B", "A")
#' )
#' vplot(recs) |>
#'   mark_rect(xmin = start, xmax = end, ymin = 0, ymax = 1, fill = party)
#' @export
mark_rect <- function(
  plot,
  ...,
  position = "identity",
  blend = NULL,
  sketch = NULL,
  data = NULL
) {
  .check_plot(plot)
  .add_layer(
    plot,
    "rect",
    rlang::enquos(...),
    blend = blend,
    sketch = sketch,
    data = data,
    position = position
  )
}

# Error if any required annotation aesthetic is missing.
.req <- function(geom, ...) {
  args <- list(...)
  missing <- names(args)[vapply(args, is.null, logical(1))]
  if (length(missing)) {
    cli::cli_abort(
      "{.fn annotate} {.val {geom}} needs {.arg {missing}}."
    )
  }
}
