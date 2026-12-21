#' @include classes.R
NULL

# Position adjustments with parameters. Marks still accept a bare string
# (`position = "dodge"`); the `position_*()` constructors below add tunable
# parameters (ggplot2's model). A constructor returns a small classed record; the
# layer builder (`.normalize_position`) splits it into the `position` type string
# (stored on the LayerSpec) plus a parameter list merged into `stat_params`, where
# the emitters and `.apply_position` read them.

#' Position adjustments
#'
#' Fine-grained control over how a mark's overlapping elements are placed. Pass
#' the result to a mark's `position` argument (e.g.
#' `mark_point(position = position_jitter(width = 0.2))`). A bare string
#' (`position = "dodge"`) still works and uses the defaults.
#'
#' * `position_nudge()` shifts every element by a constant amount in the
#'   axis's **transformed** units, as in ggplot2 — handy for offsetting labels
#'   from points. On a `scale_y_log10()` axis `y = 1` multiplies by 10, and a
#'   bar nudged along its length moves its base from 1 too; on a reversed
#'   axis a positive nudge still moves up. A nudge past a square-root axis's
#'   origin stops at zero. Along a discrete axis one unit is one category
#'   band, and the axis widens to the shifted marks (to the edges of bars and
#'   error bars), as in ggplot2.
#' * `position_jitter()` adds uniform random noise; `width`/`height` are the
#'   maximum shift in data units (default: 40% of the resolution), `seed` makes
#'   it reproducible.
#' * `position_dodge()` places grouped elements side by side; `width` is the
#'   total data-space width shared by the groups at one x (default: the
#'   elements' own width, such as a bar's 90% of the category band). As in ggplot2, only the groups present
#'   at an x share it: with `preserve = "total"` (the default) an x with fewer
#'   groups gets wider elements, while `preserve = "single"` keeps every
#'   element as wide as one group at the fullest x.
#' * `position_dodge2()` gives every element at an x its own slot (every
#'   row, not every group, as ggplot2's) and splits the band between them with
#'   a `padding` gap — so ragged groupings stay centred and evenly spaced. The
#'   gap is left out when no x holds more than one element. Elements dodge
#'   together when their extents overlap, so on a continuous axis bars of
#'   different widths still sit side by side. A bar, box or
#'   error bar dodges across its own width; a point, text, label, line range
#'   or point range has none, so it needs `width`. Its arguments follow
#'   ggplot2's order: `width`, `preserve`, `padding`, `reverse`.
#' * As in ggplot2, `position_dodge()` and `position_dodge2()` without a
#'   `width` leave a point, text, label, line range or point range where it
#'   is, with a warning.
#' * `position_jitterdodge()` dodges grouped elements, then jitters within each
#'   dodged slot (points over dodged boxes). As in ggplot2, the default
#'   `jitter.width` is 40% of the resolution divided by (the most groups at
#'   any x, over every facet panel, + 2), and there is no vertical jitter.
#' * `position_stack()` / `position_fill()` stack grouped elements sharing an
#'   x (`fill` normalises each stack to 1). Bars and areas take the stacked
#'   span; a point, text or label moves to a height inside its span: `vjust = 1`
#'   (the default) is the top, `0.5` the middle -- so
#'   `mark_text(position = position_stack(vjust = 0.5))` centres labels on the
#'   segments of a stacked bar.
#' * `position_sina()` spreads each category's points along x by a quasirandom
#'   offset scaled to the local y-density, so the cloud traces the distribution's
#'   shape (ggforce's sina). `width` is the maximum spread as a fraction of the
#'   category band (default `0.8`).
#' * Along a discrete axis, `position_nudge()` moves box plots, violins,
#'   half-eyes, intervals, ridgelines, rainclouds and significance brackets
#'   whole, as it moves points and bars, and the axis widens to the edges of
#'   the moved box plots and violins, as in ggplot2.
#'
#' @param x,y `position_nudge()` shift (in the axis's transformed units): one
#'   number, or one per row of the data, as in ggplot2. A shift per row needs
#'   a mark that draws one element per row (`stat = "identity"`); a box plot,
#'   violin or other mark that draws one shape per category takes one number.
#' @param width,height Maximum jitter (data units); `NULL` uses the default. For
#'   `position_sina()`, `width` is the spread as a fraction of the band. For
#'   `position_dodge()` and `position_dodge2()`, `width` is the total
#'   data-space width the elements at one x share; `NULL` (the default) uses
#'   the elements' own width (bars, boxes, error bars), and a point, text,
#'   label, line range or point range, which has none, is not dodged.
#' @param dodge.width,jitter.width,jitter.height `position_jitterdodge()`
#'   dodge / jitter extents.
#' @param padding `position_dodge2()` gap between dodged elements, as a fraction
#'   of the element width.
#' @param preserve `position_dodge()`: `"total"` splits the dodge width
#'   between the groups present at each x; `"single"` gives each element the
#'   width of one group at the x with the most groups, counted over the whole
#'   layer (every facet panel), as in ggplot2. `position_dodge2()`: `"single"`
#'   gives every element the width of one slot at the x with the most
#'   elements, and keeps a sparser x's elements centred on it.
#' @param reverse `position_dodge2()`: `TRUE` dodges the groups in reverse
#'   order. `position_stack()` / `position_fill()`: `TRUE` stacks the first
#'   group at the bottom instead of the top.
#' @param seed Optional integer seed for the random jitter.
#' @param vjust `position_stack()` / `position_fill()`: where a point, text or
#'   label sits inside its stacked span, from `0` (bottom) to `1` (top).
#' @return A `vellumplot_position` object for a mark's `position` argument.
#' @examples
#' vplot(mtcars) |>
#'   mark_point(x = factor(cyl), y = mpg, position = position_jitter(width = 0.15))
#' @name position
NULL

.new_position <- function(type, ...) {
  structure(c(list(type = type), list(...)), class = "vellumplot_position")
}

#' @rdname position
#' @export
position_nudge <- function(x = 0, y = 0) {
  .new_position("nudge", nudge_x = as.numeric(x), nudge_y = as.numeric(y))
}

#' @rdname position
#' @export
position_jitter <- function(width = NULL, height = NULL, seed = NULL) {
  .new_position(
    "jitter",
    jitter_width = width,
    jitter_height = height,
    seed = seed
  )
}

#' @rdname position
#' @export
position_dodge <- function(width = NULL, preserve = c("total", "single")) {
  preserve <- rlang::arg_match(preserve)
  .new_position("dodge", dodge_width = width, dodge_preserve = preserve)
}

#' @rdname position
#' @export
position_dodge2 <- function(
  width = NULL,
  preserve = c("total", "single"),
  padding = 0.1,
  reverse = FALSE
) {
  preserve <- rlang::arg_match(preserve)
  .new_position(
    "dodge2",
    dodge_width = width,
    dodge_preserve = preserve,
    dodge2_padding = padding,
    position_reverse = .check_reverse(reverse)
  )
}

#' @rdname position
#' @export
position_stack <- function(vjust = 1, reverse = FALSE) {
  .new_position(
    "stack",
    stack_vjust = .check_vjust(vjust),
    position_reverse = .check_reverse(reverse)
  )
}

#' @rdname position
#' @export
position_fill <- function(vjust = 1, reverse = FALSE) {
  .new_position(
    "fill",
    stack_vjust = .check_vjust(vjust),
    position_reverse = .check_reverse(reverse)
  )
}

# `reverse` as a layer parameter: TRUE, or NULL (dropped by
# `.normalize_position()`) for the default, so a layer that keeps the default
# order carries nothing extra.
.check_reverse <- function(reverse, call = rlang::caller_env()) {
  if (!rlang::is_bool(reverse)) {
    cli::cli_abort(
      "{.arg reverse} must be {.code TRUE} or {.code FALSE}.",
      call = call
    )
  }
  if (reverse) TRUE
}

.check_vjust <- function(vjust, call = rlang::caller_env()) {
  if (!is.numeric(vjust) || length(vjust) != 1L || !is.finite(vjust)) {
    cli::cli_abort("{.arg vjust} must be a single finite number.", call = call)
  }
  vjust
}

#' @rdname position
#' @export
position_sina <- function(width = 0.8, seed = NULL) {
  .new_position("sina", sina_width = as.numeric(width), seed = seed)
}

#' @rdname position
#' @export
position_jitterdodge <- function(
  jitter.width = NULL,
  jitter.height = 0,
  dodge.width = 0.75,
  seed = NULL
) {
  .new_position(
    "jitterdodge",
    jitter_width = jitter.width,
    jitter_height = jitter.height,
    dodge_width = dodge.width,
    seed = seed
  )
}

# Split a `position` argument (string or `vellumplot_position`) into the type
# string + a list of parameters to merge into a layer's `stat_params`. Drops
# NULL parameters so a layer without them is unchanged.
.normalize_position <- function(position, call = rlang::caller_env()) {
  if (inherits(position, "vellumplot_position")) {
    args <- position[setdiff(names(position), "type")]
    args <- args[!vapply(args, is.null, logical(1))]
    return(list(type = position$type, args = args))
  }
  if (is.character(position) && length(position) == 1L) {
    return(list(type = position, args = list()))
  }
  cli::cli_abort(
    "{.arg position} must be a string or a {.fn position_*} object.",
    call = call
  )
}
