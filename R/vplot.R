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
    data = .posixct_columns(data),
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

# A page dimension / resolution must be a single positive finite number. A
# value of the wrong type or length is described by its type; a number out of
# range is printed, since "not a number" would contradict the message.
.check_dim <- function(x, arg, call = rlang::caller_env()) {
  if (!is.numeric(x) || length(x) != 1L || is.na(x)) {
    cli::cli_abort(
      "{.arg {arg}} must be a single positive number, not {.obj_type_friendly {x}}.",
      call = call
    )
  }
  if (!is.finite(x) || x <= 0) {
    cli::cli_abort(
      "{.arg {arg}} must be a single positive number, not {format(x, digits = 6)}.",
      call = call
    )
  }
  invisible(x)
}

.check_dpi <- function(dpi, call = rlang::caller_env()) {
  .check_dim(dpi, "dpi", call = call)
}

# A data frame with its POSIXlt columns (what `strptime()` and `as.POSIXlt()`
# return) as POSIXct, each in its own time zone. A POSIXlt column is a list
# of fields underneath, so the spec would have to store the data frame by
# reference rather than inline; as POSIXct it is one atomic column.
.posixct_columns <- function(data) {
  lt <- vapply(data, inherits, logical(1), what = "POSIXlt")
  for (j in which(lt)) {
    data[[j]] <- as.POSIXct(data[[j]])
  }
  data
}
