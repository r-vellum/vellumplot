#' @include classes.R
NULL

#' Start a plot specification
#'
#' `vplot()` begins a declarative, pipe-first plot. It captures the data and
#' page size and returns an inspectable [PlotSpec]; nothing is drawn until the
#' spec is compiled (via [render_plot()] or [vellum::as_vellum_scene()]). Build
#' the plot up with [mark_point()] / [mark_line()] / [mark_rule()] and the
#' `scale_*()` functions.
#'
#' @param data A data frame. Encoding expressions in `mark_*()` are evaluated
#'   against it with tidy evaluation.
#' @param width,height Page size in inches. A dimension left at its default
#'   follows the device when the plot is printed (the Plots pane, a knitr
#'   chunk's figure), and the plot is laid out again when the pane is
#'   resized. A dimension you give keeps the layout at that size.
#' @param dpi Output resolution in dots per inch. The exported PNG's pixel
#'   dimensions are `width * dpi` by `height * dpi`; raising `dpi` yields a
#'   denser image at the same physical size. Overridable at render time via
#'   [render_plot()]'s `dpi` argument.
#' @return A [PlotSpec].
#' @examples
#' vplot(mtcars) |> mark_point(x = wt, y = mpg)
#' @export
vplot <- function(data, width = 6, height = 4, dpi = 96) {
  if (!is.data.frame(data)) {
    cli::cli_abort(
      "{.arg data} must be a data frame, not {.obj_type_friendly {data}}."
    )
  }
  .check_dim(width, "width")
  .check_dim(height, "height")
  .check_dpi(dpi)
  p <- PlotSpec(
    data = data,
    width = as.double(width),
    height = as.double(height),
    dpi = as.double(dpi)
  )
  # the dimensions left at their default, which a knitr chunk's figure size
  # may set (`.knit_svg()`)
  if (missing(width) || missing(height)) {
    attr(p, "vp_default_size") <- c(
      width = missing(width),
      height = missing(height)
    )
  }
  p
}

# A page dimension / resolution must be a single positive finite number.
# `!is.finite()` rejects NA and Inf (only reached once length == 1, so it never
# sees a vector).
.check_dim <- function(x, arg, call = rlang::caller_env()) {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x <= 0) {
    cli::cli_abort(
      "{.arg {arg}} must be a single positive number, not {.obj_type_friendly {x}}.",
      call = call
    )
  }
  invisible(x)
}

.check_dpi <- function(dpi, call = rlang::caller_env()) {
  .check_dim(dpi, "dpi", call = call)
}

# A JPEG quality: one whole number from 1 to 100, with the message
# `vellum::vl_render()` gives, so a bad value fails before the plot compiles.
.check_quality <- function(quality, call = rlang::caller_env()) {
  ok <- is.numeric(quality) &&
    length(quality) == 1L &&
    is.finite(quality) &&
    quality >= 1 &&
    quality <= 100 &&
    quality == round(quality)
  if (!ok) {
    shown <- if (is.atomic(quality) && length(quality) == 1L) {
      format(quality)
    } else {
      paste0("a ", class(quality)[1], " of length ", length(quality))
    }
    cli::cli_abort(
      "{.arg quality} must be a whole number from 1 to 100, not {shown}.",
      call = call
    )
  }
  invisible(quality)
}
