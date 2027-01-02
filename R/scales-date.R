#' @include scales.R
NULL

#' Date and date-time scales for colour, fill, size and alpha
#'
#' Declare the scale of a `Date` (`_date`) or date-time `POSIXct`
#' (`_datetime`) variable mapped to `color`, `fill`, `size` or `alpha`. A
#' date on these aesthetics already trains a continuous scale with date
#' labels; declare one of these to set the break interval, the label format,
#' the limits as dates, or the palette.
#'
#' Of their ggplot2 namesakes' arguments they take `name`, `limits`,
#' `date_breaks`, `date_labels`, `breaks`, `labels`, `oob`, `low`, `high` and
#' `na.value` (colour and fill) and `range` (size and alpha). They have no
#' `timezone` (date-times are labelled in their own zone), `minor_breaks` or
#' `date_minor_breaks` (a legend has no minor breaks), `guide` (set it with
#' [guides()]), `space` (ramps blend in Oklab, see [scale_color_continuous()])
#' or `aesthetics` (each constructor sets one aesthetic). A date scale maps
#' only its own class: a number, or a `Date` on a `_datetime` scale, is an
#' error, as in ggplot2.
#'
#' The colour and fill forms ramp from `low` to `high` and draw a colourbar.
#' The size form maps the dates to the marker's area over `range`, as
#' [scale_size()] does, and the alpha form maps them linearly onto `range`, as
#' [scale_alpha()] does.
#'
#' @param plot A [PlotSpec].
#' @param name Legend title. The default, [waiver()], derives it from the
#'   encoding; `NULL` draws none.
#' @param limits A length-2 `Date` (for `_date`) or `POSIXct` (for
#'   `_datetime`) vector fixing the mapped range, or `NULL` to train from the
#'   data. An `NA` end is taken from the data.
#' @param date_breaks A break interval string, e.g. `"1 month"`, `"2 weeks"`
#'   or `"6 hours"` (passed to [scales::breaks_width()]). `NULL` uses
#'   `pretty()`.
#' @param date_labels A [base::strftime()] format string for the legend
#'   labels, e.g. `"%b %Y"`. `NULL` uses the default format. Flags such as
#'   `"%-d"` that drop zero padding work only where the system's
#'   `strftime()` has them (glibc): R on macOS and Windows prints them
#'   literally, as ggplot2 does there. See [scale_x_date()].
#' @param breaks,labels Explicit legend breaks and labels; they
#'   override `date_breaks` and `date_labels`. Breaks are `Date` values on
#'   the `*_date()` scales and `POSIXct` on the `*_datetime()` ones; numbers
#'   or values of the other class are an error, as in ggplot2. `breaks = NULL` drops the
#'   legend and `labels = NULL` hides its labels. `breaks` may be a function
#'   of the scale's limits, such as [scales::breaks_width()], and `labels` a
#'   labelling function of the break dates.
#' @param low,high For the colour and fill forms, the colours at the start
#'   and end of the ramp.
#' @param na.value For the colour and fill forms, the colour of missing
#'   dates and of dates outside `limits`. `NULL` keeps the default grey.
#' @param range For the size and alpha forms, the numeric length-2 output
#'   range: point size in mm (default `c(1, 6)`) or opacity (default
#'   `c(0.1, 1)`).
#' @param oob What to do with dates outside `limits`: `"censor"`, `"squish"`,
#'   `"keep"` or a `function(x, range)`. `NULL` (default) censors, as in
#'   ggplot2.
#' @param aesthetics The aesthetics the scale sets: its own (`"colour"` or
#'   `"fill"`) by default, or both, `c("colour", "fill")`, to give colour and
#'   fill one scale, as ggplot2's `aesthetics` does. Both are
#'   trained on the values of both, so a level has one colour in either,
#'   as in ggplot2.
#' @return The modified [PlotSpec].
#' @seealso [scale_x_date()] for date axes.
#' @examples
#' df <- data.frame(
#'   x = 1:12,
#'   y = cumsum(rnorm(12)),
#'   month = seq(as.Date("2020-01-01"), by = "month", length.out = 12)
#' )
#' vplot(df) |>
#'   mark_point(x = x, y = y, color = month, size = month) |>
#'   scale_colour_date(date_breaks = "3 months", date_labels = "%b %Y") |>
#'   scale_size_date(range = c(1, 5), date_labels = "%b")
#' @name scale_colour_date
NULL

#' @rdname scale_colour_date
#' @export
scale_colour_date <- function(
  plot,
  name = waiver(),
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  low = "#132B43",
  high = "#56B1F7",
  na.value = NULL,
  oob = NULL,
  aesthetics = "colour"
) {
  before <- .scale_before(plot, aesthetics, "colour")
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_colour_date"))
  }
  plot <- .date_aes_scale(
    plot,
    "color",
    "Date",
    name = name,
    limits = limits,
    date_breaks = date_breaks,
    date_labels = date_labels,
    breaks = breaks,
    labels = labels,
    palette = c(low, high),
    na.value = na.value,
    oob = oob
  )
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_colour_date
#' @export
scale_colour_datetime <- function(
  plot,
  name = waiver(),
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  low = "#132B43",
  high = "#56B1F7",
  na.value = NULL,
  oob = NULL,
  aesthetics = "colour"
) {
  before <- .scale_before(plot, aesthetics, "colour")
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_colour_datetime"))
  }
  plot <- .date_aes_scale(
    plot,
    "color",
    "POSIXct",
    name = name,
    limits = limits,
    date_breaks = date_breaks,
    date_labels = date_labels,
    breaks = breaks,
    labels = labels,
    palette = c(low, high),
    na.value = na.value,
    oob = oob
  )
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_colour_date
#' @export
scale_color_date <- scale_colour_date

#' @rdname scale_colour_date
#' @export
scale_color_datetime <- scale_colour_datetime

#' @rdname scale_colour_date
#' @export
scale_fill_date <- function(
  plot,
  name = waiver(),
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  low = "#132B43",
  high = "#56B1F7",
  na.value = NULL,
  oob = NULL,
  aesthetics = "fill"
) {
  before <- .scale_before(plot, aesthetics, "fill")
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_fill_date"))
  }
  plot <- .date_aes_scale(
    plot,
    "fill",
    "Date",
    name = name,
    limits = limits,
    date_breaks = date_breaks,
    date_labels = date_labels,
    breaks = breaks,
    labels = labels,
    palette = c(low, high),
    na.value = na.value,
    oob = oob
  )
  .with_aesthetics(plot, "fill", aesthetics, before)
}

#' @rdname scale_colour_date
#' @export
scale_fill_datetime <- function(
  plot,
  name = waiver(),
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  low = "#132B43",
  high = "#56B1F7",
  na.value = NULL,
  oob = NULL,
  aesthetics = "fill"
) {
  before <- .scale_before(plot, aesthetics, "fill")
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_fill_datetime"))
  }
  plot <- .date_aes_scale(
    plot,
    "fill",
    "POSIXct",
    name = name,
    limits = limits,
    date_breaks = date_breaks,
    date_labels = date_labels,
    breaks = breaks,
    labels = labels,
    palette = c(low, high),
    na.value = na.value,
    oob = oob
  )
  .with_aesthetics(plot, "fill", aesthetics, before)
}

#' @rdname scale_colour_date
#' @export
scale_size_date <- function(
  plot,
  name = waiver(),
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  range = NULL,
  oob = NULL
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_size_date"))
  }
  .date_aes_scale(
    plot,
    "size",
    "Date",
    name = name,
    limits = limits,
    date_breaks = date_breaks,
    date_labels = date_labels,
    breaks = breaks,
    labels = labels,
    range = range,
    oob = oob
  )
}

#' @rdname scale_colour_date
#' @export
scale_size_datetime <- function(
  plot,
  name = waiver(),
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  range = NULL,
  oob = NULL
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_size_datetime"))
  }
  .date_aes_scale(
    plot,
    "size",
    "POSIXct",
    name = name,
    limits = limits,
    date_breaks = date_breaks,
    date_labels = date_labels,
    breaks = breaks,
    labels = labels,
    range = range,
    oob = oob
  )
}

#' @rdname scale_colour_date
#' @export
scale_alpha_date <- function(
  plot,
  name = waiver(),
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  range = NULL,
  oob = NULL
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_alpha_date"))
  }
  .date_aes_scale(
    plot,
    "alpha",
    "Date",
    name = name,
    limits = limits,
    date_breaks = date_breaks,
    date_labels = date_labels,
    breaks = breaks,
    labels = labels,
    range = range,
    oob = oob
  )
}

#' @rdname scale_colour_date
#' @export
scale_alpha_datetime <- function(
  plot,
  name = waiver(),
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  range = NULL,
  oob = NULL
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_alpha_datetime"))
  }
  .date_aes_scale(
    plot,
    "alpha",
    "POSIXct",
    name = name,
    limits = limits,
    date_breaks = date_breaks,
    date_labels = date_labels,
    breaks = breaks,
    labels = labels,
    range = range,
    oob = oob
  )
}

# The shared builder of the date scales for colour, fill, size and alpha: a
# continuous scale whose limits are dates of class `cls`. The trainers read
# the dates as days or seconds since 1970, as they read the data.
.date_aes_scale <- function(
  plot,
  aesthetic,
  cls,
  name,
  limits,
  date_breaks,
  date_labels,
  breaks,
  labels,
  palette = NULL,
  na.value = NULL,
  range = NULL,
  oob = NULL,
  call = rlang::caller_env()
) {
  .check_plot(plot)
  # date-times given as POSIXlt (`strptime()`) are kept as POSIXct, in their
  # time zone
  if (inherits(limits, "POSIXlt")) {
    limits <- as.POSIXct(limits)
  }
  .check_date_limits(limits, cls, call = call)
  .check_time_breaks_class(
    breaks,
    aesthetic,
    if (identical(cls, "Date")) "date" else "datetime",
    call = call
  )
  .check_date_interval(
    date_breaks,
    "date_breaks",
    if (identical(cls, "Date")) "date" else "datetime",
    call = call
  )
  if (aesthetic %in% c("size", "alpha")) {
    .check_continuous_limits(
      range,
      "range",
      numeric = TRUE,
      lower = 0,
      upper = if (identical(aesthetic, "alpha")) 1,
      call = call
    )
  }
  .check_legend_labels(labels)
  .add_scale(
    plot,
    ScaleSpec(
      aesthetic = aesthetic,
      # "date" / "datetime" mark the class the scale maps, checked against
      # the data when it trains; it trains as a continuous scale
      type = if (identical(cls, "Date")) "date" else "datetime",
      domain = limits,
      palette = palette,
      range = range,
      breaks = .scale_breaks_arg(breaks),
      labels = .scale_labels_arg(labels),
      date_breaks = date_breaks,
      date_labels = date_labels,
      name = .scale_name(name),
      na_value = na.value,
      oob = .check_oob(oob, call = call)
    )
  )
}

# Validate the limits of a date scale: NULL, or two values of class `cls`
# ("Date" or "POSIXct"). An NA end is taken from the data, as in ggplot2.
.check_date_limits <- function(x, cls, call = rlang::caller_env()) {
  if (is.null(x)) {
    return(invisible(x))
  }
  if (!inherits(x, cls) || length(x) != 2L) {
    cli::cli_abort(
      c(
        "{.arg limits} must be two {.cls {cls}} values.",
        i = "Got {.obj_type_friendly {x}}."
      ),
      call = call
    )
  }
  if (!anyNA(x)) {
    .check_continuous_limits(x, "limits", call = call)
  }
  invisible(x)
}
