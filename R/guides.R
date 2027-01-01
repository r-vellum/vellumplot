#' @include classes.R
NULL

#' Control a scale's legend
#'
#' `guides()` overrides the legend (guide) for one or more aesthetics without
#' respelling the whole `scale_*()`. Pass `"none"` (or [guide_none()]) to hide a
#' legend, [guide_legend()] to tweak a keyed legend (reverse the key order,
#' override the title, restyle the keys with `override.aes`), `guide_colourbar()`
#' to size, tick and style a continuous colour bar, or `guide_coloursteps()` to style
#' the segmented bar a **binned** colour scale draws by default, as in ggplot2
#' (`guide_legend()` draws one key per break instead, as it does for a continuous
#' colour scale); on a continuous colour scale it draws one step between each
#' pair of breaks, as ggplot2 does. [guide_bins()]
#' draws a binned or continuous scale's keys with the bin boundaries on an axis. Applies to the
#' non-position legends (`color`/`fill`, `size`, `shape`, `alpha`, `linetype`);
#' for the position axes, pass [guide_axis()] (or `"none"`) as `x` / `y`.
#'
#' @param plot A [PlotSpec].
#' @param ... Named by aesthetic, e.g. `guides(color = "none", shape = guide_legend(reverse = TRUE))`.
#'   A guide may be named by a string, as in ggplot2: `"legend"`,
#'   `"colourbar"` (`"colorbar"`), `"coloursteps"` (`"colorsteps"`), `"bins"`,
#'   `"bivariate"`, `"axis"` or `"axis_logticks"` stands for that
#'   `guide_*()` function with its defaults, and `"none"` for [guide_none()].
#'   `x.sec` and `y.sec` take the secondary axes' guides, [guide_axis()] or
#'   `"none"`, over a `sec_axis(guide = )`; on a scale with no `sec.axis` an
#'   axis guide duplicates the primary axis (continuous, discrete or date),
#'   as in ggplot2 (see [sec_axis()]).
#' @param title An axis/legend title override, or `NULL` to keep the default.
#' @param reverse Reverse the order of the legend keys / the colour bar.
#' @param barwidth,barheight The colour bar's own width and height, in millimetres
#'   (`guide_colourbar()`). `barheight` sets the bar's **length** on the default
#'   vertical bar (and its thickness on a horizontal one); `barwidth` its
#'   thickness (and the bar length on a horizontal legend). `NULL` follows
#'   `theme(legend.key.width = , legend.key.height = )` where the theme sets
#'   them, and auto-sizes otherwise.
#' @param ticks Draw the break ticks on the colour bar? (Default `TRUE` for
#'   `guide_colourbar()`, `FALSE` for the segmented `guide_coloursteps()`.)
#' @param ticks.colour Colour of the break ticks (default `"white"`).
#' @param show.limits For `guide_coloursteps()`, label the outer ends of the
#'   bar (`TRUE`) or only the boundaries between steps (`FALSE`). `NULL`
#'   (default) follows the scale's `show.limits` (default `FALSE`, as in
#'   ggplot2), for the ggplot2-style binning; the classic styles (quantile,
#'   jenks, ...) label every boundary. A continuous scale has no
#'   `show.limits`, so `NULL` labels only the boundaries between steps.
#' @param label.position Which side of the colour bar the labels sit:
#'   `"right"` (default) or `"left"` of a vertical bar (a legend beside the
#'   panels), `"bottom"` (default) or `"top"` of a horizontal one (a legend
#'   above or below them, or one given `direction = "horizontal"`). The break
#'   ticks reach in from the labels' side. A side that does not fit the bar's
#'   direction is an error, as in ggplot2.
#' @param n.breaks Roughly how many ticks (and labels) to put on a **continuous**
#'   colour bar --- a target, not a promise: the break algorithm prefers round
#'   numbers over the bar's range and returns whatever count reads best near the
#'   one asked for, so `n.breaks = 4` may draw 3 or 5 rather than tick a value
#'   like 23.33. `NULL` (default) keeps the automatic count. An explicit
#'   `breaks =` on the scale names the values that get a tick and outranks this;
#'   so does `labels =`, which is paired with those breaks.
#'
#'   There is deliberately no `nbin` argument (ggplot2's band count for the
#'   gradient). The bar is drawn as one real gradient fill, not a stack of
#'   rectangles approximating one, so it has no bands to count; the segmented
#'   look is [guide_coloursteps()]: on a binned scale the segments are the
#'   scale's own bins, on a continuous one the spans between its breaks.
#' @param nested For a **size** legend, draw the keys as concentric,
#'   bottom-aligned circles (a proportional-symbol / "bubble" legend) with a
#'   leader from each circle to its label, instead of stacked rows. Best with a
#'   wide size range (e.g. `scale_size(range = c(2, 12))`) so the circles are
#'   large enough to read; ignored by non-size legends. Drawn for a vertical
#'   legend (a horizontal one keeps the stacked keys).
#' @param override.aes A named list of aesthetics to force on the legend **keys**,
#'   independent of the plotted data --- the classic "make faint, small points
#'   legible in the key" fix. Recognised names: `size` (mm), `alpha`,
#'   `colour`/`color`, `fill`, `shape`, and `linewidth`. For example
#'   `override.aes = list(size = 5, alpha = 1)` draws big, opaque keys over a
#'   scatter of tiny translucent points. `NULL` (default) leaves the keys as
#'   drawn from the data.
#' @param position Where this legend goes: `"right"`, `"left"`, `"top"`,
#'   `"bottom"` or `"inside"` (over the panels, at `theme(legend.position.inside
#'   = )` / `legend.justification`), or `"panel"`: beside each facet panel, on
#'   the side `theme(legend.position = )` names (right by default; inside each
#'   panel when the theme puts legends inside) and justified along the panel
#'   edge by `legend.justification`. A scale resolved `"independent"` across
#'   panels ([resolve_scale()]) draws each panel's legend there by default; a
#'   shared scale placed `"panel"` repeats its legend beside every panel. `NULL`
#'   (default) follows `theme(legend.position = )` (and `"panel"` for an
#'   independent scale). A guide's own position overrides the theme for
#'   that legend only, as in ggplot2 3.5, so legends can sit on different sides
#'   of one plot; legends at one position stack as usual. A legend at the top or
#'   bottom is laid out horizontally by default. `theme(legend.position = "none")` still
#'   hides every legend. Two legends that would merge (one variable, one title)
#'   only merge when they share a position.
#' @param direction The legend's own direction: `"vertical"` (keys stacked
#'   top to bottom, a colour bar running up) or `"horizontal"` (keys in a row,
#'   a bar running right). `NULL` (default) follows `theme(legend.direction =
#'   )`, and without that the legend's place: horizontal above or below the
#'   panels, vertical beside or inside them.
#' @return `guides()`: the modified [PlotSpec]. `guide_none()` / `guide_legend()`:
#'   a guide specification for use inside `guides()`.
#' @examples
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, color = factor(cyl)) |>
#'   guides(color = "none")
#'
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, color = factor(cyl)) |>
#'   guides(color = guide_legend(reverse = TRUE))
#'
#' # legible keys over faint, tiny points
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, color = factor(cyl), alpha = 0.15, size = 0.6) |>
#'   guides(color = guide_legend(override.aes = list(size = 5, alpha = 1)))
#'
#' # a taller, wider colour bar with left-side labels and no ticks
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, color = hp) |>
#'   guides(color = guide_colourbar(
#'     barwidth = 8, barheight = 60, ticks = FALSE, label.position = "left"
#'   ))
#'
#' # about four ticks on the bar instead of the automatic count
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, color = hp) |>
#'   guides(color = guide_colourbar(n.breaks = 4))
#'
#' # a binned colour scale as a segmented bar
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, color = hp) |>
#'   scale_color_binned() |>
#'   guides(color = guide_coloursteps())
#'
#' # a proportional-symbol (nested-circle) size legend
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, size = hp) |>
#'   scale_size(range = c(2, 12)) |>
#'   guides(size = guide_legend(nested = TRUE))
#'
#' # one legend at the bottom, the other on the (theme's default) right
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, color = factor(cyl), size = hp) |>
#'   guides(color = guide_legend(position = "bottom"))
#' @export
guides <- function(plot, ...) {
  .check_plot(plot)
  args <- list(...)
  nm <- names(args)
  if (is.null(nm) || any(!nzchar(nm))) {
    cli::cli_abort("All arguments to {.fn guides} must be named by aesthetic.")
  }
  for (aes in nm) {
    if (aes %in% c("x.sec", "y.sec")) {
      plot <- .set_sec_guide(
        plot,
        substr(aes, 1L, 1L),
        .sec_guide_arg(args[[aes]], aes)
      )
      next
    }
    plot <- .set_guide(plot, aes, args[[aes]])
  }
  plot
}

#' @rdname guides
#' @export
guide_none <- function() {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("guide_none"))
  }
  "none"
}

#' @rdname guides
#' @export
guide_legend <- function(
  title = NULL,
  reverse = FALSE,
  override.aes = NULL,
  nested = FALSE,
  position = NULL,
  direction = NULL
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("guide_legend"))
  }
  list(
    kind = "legend",
    title = title,
    reverse = isTRUE(reverse),
    override.aes = .check_override_aes(override.aes),
    nested = isTRUE(nested),
    position = .check_guide_position(position),
    direction = .check_guide_direction(direction)
  )
}

#' @rdname guides
#' @export
guide_colourbar <- function(
  title = NULL,
  barwidth = NULL,
  barheight = NULL,
  ticks = TRUE,
  ticks.colour = "white",
  label.position = NULL,
  n.breaks = NULL,
  reverse = FALSE,
  position = NULL,
  direction = NULL
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("guide_colourbar"))
  }
  .guide_bar(
    "colourbar",
    title,
    barwidth,
    barheight,
    ticks,
    ticks.colour,
    label.position,
    reverse,
    n.breaks,
    position,
    direction
  )
}

#' @rdname guides
#' @export
guide_colorbar <- guide_colourbar

#' @rdname guides
#' @export
guide_coloursteps <- function(
  title = NULL,
  barwidth = NULL,
  barheight = NULL,
  ticks = FALSE,
  ticks.colour = "white",
  label.position = NULL,
  reverse = FALSE,
  position = NULL,
  show.limits = NULL,
  direction = NULL
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("guide_coloursteps"))
  }
  .check_show_limits(show.limits, null_ok = TRUE)
  g <- .guide_bar(
    "coloursteps",
    title,
    barwidth,
    barheight,
    ticks,
    ticks.colour,
    label.position,
    reverse,
    position = position,
    direction = direction
  )
  g$show.limits <- show.limits
  g
}

#' @rdname guides
#' @export
guide_colorsteps <- guide_coloursteps

#' Axis guide
#'
#' `guide_axis()` controls how a position axis draws its tick labels and line:
#' pass it as `guides(x = guide_axis(...))` (or `y`), or as the `guide` of a
#' position scale (`scale_x_continuous(guide = guide_axis(...))`). As in
#' ggplot2, it can stagger crowded labels over several rows (`n.dodge`), rotate
#' them (`angle`), drop the ones that would overlap (`check.overlap`), add minor
#' ticks, and cap the axis line at the outermost breaks. The gutter that holds
#' the labels is measured with the dodging and rotation applied, so nothing is
#' clipped. `guides(x = "none")` draws the axis without labels or ticks.
#'
#' @section Long and crowded labels:
#' When neighbouring unrotated, undodged x tick labels overlap, the labels
#' wider than the space to their nearest neighbour wrap onto several lines
#' (an overlong word is hyphenated), keeping a small gap from it; the label
#' row grows to hold them. Labels that do not overlap stay on one line. A
#' secondary x axis wraps the same way. Labels that cannot break (numbers, short single
#' words) do not wrap. The wrapping is decided when the plot is compiled, from
#' the width it is drawn at: its `width` ([vplot()], 6 inches by default) or,
#' in a composition, its cell's share of the composition's width. A compiled
#' scene is laid out once, so labels cannot re-wrap later for the size an
#' image is shown at: set the `width` you render at. Free x scales and
#' fixed-aspect, polar and marginal plots keep single-line labels; the cells
#' of a composition nested in another one, whose size is not known when they
#' are laid out, wrap to their plot's own `width` or not at all.
#'
#' When a panel is squeezed to less than a quarter of the room its tick
#' labels take end to end -- by long strips, a legend, or a small `height` --
#' they would pile up, so the ones that collide are left out, as
#' `check.overlap = TRUE` does, and a panel less than half a label tall (or
#' wide) shows none. Ordinary dense axes are drawn in full, and so are a
#' panel's lone label and labels this guide staggers (`n.dodge`) or turns
#' (`angle`).
#'
#' @param title The axis title, or `NULL` to keep the scale's.
#' @param check.overlap If `TRUE`, leave out labels that would overlap one
#'   already drawn, keeping the first, the last and then those in the middle
#'   first (ggplot2's priority). Needs the panel's size, so it applies to a
#'   plot with a set page size; free facet scales are thinned panel by panel,
#'   and fixed-aspect and marginal plots use their laid-out panel size. Polar
#'   axes keep every label.
#' @param angle The rotation of the labels in degrees (overrides the theme's
#'   `axis.text.x`/`axis.text.y` angle), or `NULL` to keep the theme's. The
#'   labels are justified so their ends meet the ticks.
#' @param n.dodge The number of rows (x) or columns (y) to stagger the labels
#'   over, so neighbours alternate between them (default `1`).
#' @param minor.ticks If `TRUE`, also draw shorter ticks halfway between the
#'   breaks (on a continuous scale).
#' @param cap Cap the axis line (theme element `axis.line`) at the outermost
#'   breaks: `"none"` (default; the line spans the panel), `"both"`, `"upper"`
#'   or `"lower"`. `TRUE` / `FALSE` mean `"both"` / `"none"`. With
#'   `minor.ticks = TRUE` the line reaches the outermost tick, major or minor,
#'   as in ggplot2.
#' @return A guide specification for [guides()] or a scale's `guide`.
#' @examples
#' cars <- data.frame(model = rownames(mtcars), mpg = mtcars$mpg)
#' vplot(cars) |>
#'   mark_bar(x = model, y = mpg) |>
#'   guides(x = guide_axis(n.dodge = 2))
#'
#' vplot(cars) |>
#'   mark_bar(x = model, y = mpg) |>
#'   guides(x = guide_axis(angle = 45))
#'
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg) |>
#'   scale_y_continuous(guide = guide_axis(minor.ticks = TRUE)) |>
#'   theme(axis.line = element_line()) |>
#'   guides(x = guide_axis(cap = "both"))
#' @export
guide_axis <- function(
  title = NULL,
  check.overlap = FALSE,
  angle = NULL,
  n.dodge = 1,
  minor.ticks = FALSE,
  cap = "none"
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("guide_axis"))
  }
  if (
    !is.null(angle) &&
      (!is.numeric(angle) || length(angle) != 1L || !is.finite(angle))
  ) {
    cli::cli_abort(
      "{.arg angle} must be a single number of degrees or {.code NULL}."
    )
  }
  if (
    !is.numeric(n.dodge) ||
      length(n.dodge) != 1L ||
      !is.finite(n.dodge) ||
      n.dodge < 1 ||
      n.dodge != round(n.dodge)
  ) {
    cli::cli_abort("{.arg n.dodge} must be a whole number of at least 1.")
  }
  if (isTRUE(cap)) {
    cap <- "both"
  } else if (isFALSE(cap)) {
    cap <- "none"
  }
  cap <- rlang::arg_match0(cap, c("none", "both", "upper", "lower"), "cap")
  list(
    kind = "axis",
    title = title,
    check.overlap = isTRUE(check.overlap),
    angle = angle,
    n.dodge = as.integer(n.dodge),
    minor.ticks = isTRUE(minor.ticks),
    cap = cap
  )
}

#' @rdname guide_axis
#' @description `guide_axis_logticks()` draws log10 ticks: long ones at the
#'   powers of ten, middle ones at 5 x 10^k and short ones at the other
#'   integer multiples (ggplot2's `guide_axis_logticks()`). Use it on a
#'   `transform = "log10"` axis, or with `prescale.base = 10` on an axis whose data
#'   are already log10 values. As a secondary axis's guide
#'   (`guides(y.sec = guide_axis_logticks())`) it ticks the secondary axis's
#'   own values.
#' @param long,mid,short Lengths of the ticks at 10^k, 5 x 10^k and the other
#'   multiples, relative to the tick length of the axis's side (`axis.ticks.length`
#'   and its per-side forms, see [theme()]).
#' @param prescale.base The base the data were already log-transformed with
#'   (e.g. `10` for `log10(x)` plotted on a linear axis), or `NULL` (default)
#'   when the axis itself transforms (or the data are on their own scale).
#' @export
guide_axis_logticks <- function(
  long = 2.25,
  mid = 1.5,
  short = 0.75,
  prescale.base = NULL,
  cap = "none",
  title = NULL
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("guide_axis_logticks"))
  }
  for (nm in c("long", "mid", "short")) {
    v <- get(nm)
    if (!is.numeric(v) || length(v) != 1L || !is.finite(v) || v < 0) {
      cli::cli_abort("{.arg {nm}} must be a single non-negative number.")
    }
  }
  if (
    !is.null(prescale.base) &&
      (!is.numeric(prescale.base) ||
        length(prescale.base) != 1L ||
        !is.finite(prescale.base) ||
        prescale.base <= 1)
  ) {
    cli::cli_abort(
      "{.arg prescale.base} must be a number above 1, or {.code NULL}."
    )
  }
  g <- guide_axis(title = title, cap = cap)
  g$logticks <- list(
    long = long,
    mid = mid,
    short = short,
    base = prescale.base
  )
  g
}

# The log ticks of a trained position scale under `guide_axis_logticks()`:
# native positions and relative lengths of every 1..9 x 10^k inside its domain.
# A secondary axis (`sc$log_map`, `.sec_log_map()`) places them at its own
# values, through its lookup to the native positions.
.log_ticks <- function(sc, lt) {
  if (!is.null(sc$log_map)) {
    return(.sec_log_ticks(sc$log_map, lt))
  }
  dom <- range(sc$domain)
  log_axis <- identical(sc$transform, "log10")
  base <- lt$base
  # the axis's data range
  rng <- if (log_axis) {
    10^dom
  } else if (!is.null(base)) {
    base^dom
  } else {
    dom
  }
  rng[1] <- max(rng[1], .Machine$double.xmin)
  if (!all(is.finite(rng)) || rng[2] <= 0) {
    return(list(pos = numeric(0), len = numeric(0)))
  }
  k <- seq(floor(log10(rng[1])), ceiling(log10(rng[2])))
  v <- as.vector(outer(1:9, 10^k))
  mult <- rep(1:9, length(k))
  inside <- v >= rng[1] & v <= rng[2]
  v <- v[inside]
  mult <- mult[inside]
  pos <- if (log_axis) {
    log10(v)
  } else if (!is.null(base)) {
    log(v, base)
  } else {
    v
  }
  len <- ifelse(mult == 1, lt$long, ifelse(mult == 5, lt$mid, lt$short))
  list(pos = pos, len = len)
}

# The log ticks of a secondary axis whose values run along `map`
# (`.sec_log_map()`): every 1..9 x 10^k in its range, or, with
# `prescale.base`, every one whose logarithm in that base is in its range.
.sec_log_ticks <- function(map, lt) {
  base <- lt$base
  rng <- range(map$sec)
  if (!is.null(base)) {
    rng <- base^rng
  }
  rng[1] <- max(rng[1], .Machine$double.xmin)
  if (!all(is.finite(rng)) || rng[2] <= 0) {
    return(list(pos = numeric(0), len = numeric(0)))
  }
  k <- seq(floor(log10(rng[1])), ceiling(log10(rng[2])))
  v <- as.vector(outer(1:9, 10^k))
  mult <- rep(1:9, length(k))
  inside <- v >= rng[1] & v <= rng[2]
  v <- v[inside]
  mult <- mult[inside]
  at <- if (!is.null(base)) log(v, base) else v
  pos <- stats::approx(map$sec, map$native, xout = at, rule = 2)$y
  len <- ifelse(mult == 1, lt$long, ifelse(mult == 5, lt$mid, lt$short))
  list(pos = pos, len = len)
}

# Shared builder + validation for guide_colourbar() / guide_coloursteps().
.guide_bar <- function(
  kind,
  title,
  barwidth,
  barheight,
  ticks,
  ticks.colour,
  label.position,
  reverse,
  n.breaks = NULL,
  position = NULL,
  direction = NULL
) {
  # (NULL: the default side of the bar's direction, which the legend's
  # place decides; `.check_bar_label_position()` checks a side given)
  pos <- label.position
  if (
    !is.null(pos) &&
      (!.is_string(pos) || !pos %in% c("right", "left", "top", "bottom"))
  ) {
    cli::cli_abort(
      "{.arg label.position} must be {.val right}, {.val left}, {.val top} or {.val bottom}."
    )
  }
  list(
    kind = kind,
    title = title,
    bar_width = .check_bar_dim(barwidth, "barwidth"),
    bar_height = .check_bar_dim(barheight, "barheight"),
    ticks = isTRUE(ticks),
    ticks_colour = ticks.colour,
    label_position = pos,
    n_breaks = .check_n_breaks(n.breaks),
    reverse = isTRUE(reverse),
    position = .check_guide_position(position),
    direction = .check_guide_direction(direction)
  )
}

# A guide's `direction =`: NULL, "horizontal" or "vertical".
.check_guide_direction <- function(direction, arg = "direction") {
  if (is.null(direction)) {
    return(NULL)
  }
  if (!.is_string(direction) || !direction %in% c("horizontal", "vertical")) {
    cli::cli_abort(
      "{.arg {arg}} must be {.val horizontal}, {.val vertical} or {.code NULL}.",
      call = rlang::caller_env()
    )
  }
  direction
}

# The positions a legend guide's `position =` accepts (`NULL` follows the
# theme's `legend.position`).
.GUIDE_POSITIONS <- c("right", "left", "top", "bottom", "inside", "panel")

# A guide's `position =`: NULL, or one of `.GUIDE_POSITIONS`.
.check_guide_position <- function(position) {
  if (is.null(position)) {
    return(NULL)
  }
  if (!.is_string(position) || !position %in% .GUIDE_POSITIONS) {
    cli::cli_abort(
      "{.arg position} must be one of {.or {.val {(.GUIDE_POSITIONS)}}}, or {.code NULL}."
    )
  }
  position
}

# A colourbar dimension (`barwidth` / `barheight`) in mm: NULL, or one positive
# number.
.check_bar_dim <- function(x, arg) {
  if (is.null(x)) {
    return(NULL)
  }
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x <= 0) {
    cli::cli_abort(
      "{.arg {arg}} must be a single positive number (millimetres)."
    )
  }
  as.numeric(x)
}

# A requested tick count (`n.breaks`): NULL, or one whole number >= 2. Below two
# there is no bar left to read -- a single tick names one value and says nothing
# about the range -- so the floor is a real constraint, not a guard against
# arithmetic.
.check_n_breaks <- function(x) {
  if (is.null(x)) {
    return(NULL)
  }
  if (
    !is.numeric(x) ||
      length(x) != 1L ||
      !is.finite(x) ||
      x < 2 ||
      x != round(x)
  ) {
    cli::cli_abort("{.arg n.breaks} must be a single whole number >= 2.")
  }
  as.integer(x)
}

# Validate `override.aes`: NULL, or a fully-named list of aesthetic overrides.
.check_override_aes <- function(x) {
  if (is.null(x)) {
    return(NULL)
  }
  if (
    !is.list(x) ||
      length(x) == 0L ||
      is.null(names(x)) ||
      any(!nzchar(names(x)))
  ) {
    cli::cli_abort(
      "{.arg override.aes} must be a named list, e.g. {.code list(size = 5, alpha = 1)}."
    )
  }
  # Canonicalise the British spelling so the drawer only checks one key.
  names(x)[names(x) == "colour"] <- "color"
  x
}

# The guide functions a guide string names, as ggplot2 looks `guide_<name>()`
# up for `guides(colour = "legend")` or `scale_*(guide = "colourbar")`.
.GUIDE_STRINGS <- list(
  legend = function() guide_legend(),
  colourbar = function() guide_colourbar(),
  colorbar = function() guide_colourbar(),
  coloursteps = function() guide_coloursteps(),
  colorsteps = function() guide_coloursteps(),
  bins = function() guide_bins(),
  bivariate = function() guide_bivariate(),
  axis = function() guide_axis(),
  axis_logticks = function() guide_axis_logticks()
)

# A guide given as a string becomes the guide its `guide_<name>()` function
# builds with its defaults; `"none"`, a guide spec or NULL pass through. An
# unknown name is an error, as in ggplot2, rather than a guide that does
# nothing.
.guide_from_string <- function(
  guide,
  arg = "guide",
  call = rlang::caller_env()
) {
  if (!is.character(guide) || identical(guide, "none")) {
    return(guide)
  }
  if (length(guide) != 1L || is.na(guide) || is.null(.GUIDE_STRINGS[[guide]])) {
    cli::cli_abort(
      c(
        "{.arg {arg}} names no guide: {.val {guide}}.",
        i = "Use one of {.or {.val {c('none', names(.GUIDE_STRINGS))}}}, or a {.fn guide_*} function."
      ),
      call = call
    )
  }
  .GUIDE_STRINGS[[guide]]()
}

# Attach a guide spec to the scale for `aesthetic`: update the existing scale if
# one is declared, else add a guide-only scale (its type/palette are derived from
# the data at train time, exactly as if no scale had been declared).
.set_guide <- function(plot, aesthetic, guide) {
  aesthetic <- .canonical_lim_aes(aesthetic)
  guide <- .guide_from_string(guide, aesthetic, call = rlang::caller_env())
  guide <- .guide_math_title(guide, call = rlang::caller_env())
  # A guide that cannot draw a position warns here and draws no axis, as
  # ggplot2 replaces it with `guide_none()`. A position scale always exists,
  # and its axis is trained once per panel, so the call is the one place to
  # warn once. A legend guide is checked when its scale is built
  # (`.apply_guide()`), as ggplot2 checks only the scales a plot has.
  if (aesthetic %in% c("x", "y")) {
    misfit <- .guide_misfit(guide, aesthetic)
    if (!is.null(misfit)) {
      cli::cli_warn(
        misfit$message,
        .envir = misfit$env,
        call = rlang::caller_env()
      )
      guide <- "none"
    }
  }
  idx <- which(vapply(
    plot@scales,
    function(s) identical(s@aesthetic, aesthetic),
    logical(1)
  ))
  if (length(idx)) {
    plot@scales[[idx[length(idx)]]]@guide <- guide
  } else {
    s <- ScaleSpec(aesthetic = aesthetic)
    s@guide <- guide
    plot@scales <- c(plot@scales, list(s))
  }
  plot
}

# The guide functions by guide kind, to name them in a message.
.GUIDE_FNS <- c(
  legend = "guide_legend",
  bins = "guide_bins",
  colourbar = "guide_colourbar",
  coloursteps = "guide_coloursteps",
  bivariate = "guide_bivariate",
  axis = "guide_axis"
)

# Why `guide` cannot draw aesthetic `aesthetic` (a warning's `message` and
# the `env` it is formatted in), or NULL when it can. As ggplot2's guides
# list the aesthetics they take: an axis draws a position, a legend or bins
# any other aesthetic, and a colour bar, colour steps or a bivariate grid a
# colour or fill. The aesthetic then gets no guide, as ggplot2 replaces the
# guide with `guide_none()`.
.guide_misfit <- function(guide, aesthetic) {
  kind <- if (is.list(guide)) guide$kind
  if (!is.character(kind) || length(kind) != 1L || is.na(.GUIDE_FNS[kind])) {
    return(NULL)
  }
  position <- aesthetic %in% c("x", "y")
  colour <- identical(.AES_REGISTRY[[aesthetic]]$guide, "color")
  fn <- .GUIDE_FNS[[kind]]
  shown <- if (identical(aesthetic, "color")) "colour" else aesthetic
  use <- switch(
    kind,
    axis = if (!position) "Use it for {.field x} or {.field y}.",
    legend = ,
    bins = if (position) "Use it for any aesthetic but a position.",
    if (!colour) "Use it for {.field colour} or {.field fill}."
  )
  if (is.null(use)) {
    return(NULL)
  }
  none <- if (position) "no axis" else "no legend"
  list(
    message = c(
      "{.fn {fn}} cannot be used for {.field {shown}}.",
      i = use,
      i = "{.field {shown}} draws {none}, as with {.fn guide_none}."
    ),
    env = environment()
  )
}

# Why `guide` cannot draw trained scale `tr` (as `.guide_misfit()`), or NULL
# when it can: a colour bar needs a continuous scale and colour steps a
# continuous or binned one, as in ggplot2.
.guide_scale_misfit <- function(guide, tr) {
  kind <- if (is.list(guide)) guide$kind
  if (
    !is.character(kind) ||
      !kind %in% c("colourbar", "coloursteps") ||
      !identical(tr$type, "discrete")
  ) {
    return(NULL)
  }
  fn <- .GUIDE_FNS[[kind]]
  shown <- if (identical(tr$aesthetic, "color")) "colour" else tr$aesthetic
  need <- if (identical(kind, "colourbar")) {
    "a continuous scale"
  } else {
    "a continuous or binned scale"
  }
  list(
    message = c(
      "{.fn {fn}} needs {need}; {.field {shown}} is discrete.",
      i = "{.field {shown}} draws no legend, as with {.fn guide_none}."
    ),
    env = environment()
  )
}

# Set the secondary-axis guide (`guides(x.sec = )`) of position aesthetic
# `aesthetic` on its scale, adding a guide-only scale when none is declared;
# `.add_scale()` keeps it when a scale is declared later.
.set_sec_guide <- function(plot, aesthetic, guide) {
  if (is.null(guide)) {
    return(plot)
  }
  idx <- which(vapply(
    plot@scales,
    function(s) identical(s@aesthetic, aesthetic),
    logical(1)
  ))
  if (length(idx)) {
    plot@scales[[idx[length(idx)]]]@sec_guide <- guide
  } else {
    s <- ScaleSpec(aesthetic = aesthetic)
    s@sec_guide <- guide
    plot@scales <- c(plot@scales, list(s))
  }
  plot
}

# The guide a trained legend scale takes when its scale spec `ss` gives
# none: a binned colour or fill scale draws as colour steps, the default
# guide of ggplot2's binned colour scales; any other scale its own legend
# (NULL).
.default_guide <- function(trained) {
  binned_colour <- !is.null(trained) &&
    identical(trained$type, "binned") &&
    trained$aesthetic %in% c("color", "fill") &&
    is.null(trained$bivariate)
  if (binned_colour) guide_coloursteps()
}

# Apply a guide spec to a trained (non-position) scale: `"none"` drops the
# legend; `guide_legend()` can rename it or reverse the key order. Fields are set
# through `.scale_set()` and the result is re-checked (R/trained-scale.R), so a
# guide cannot leave the scale breaking its invariants.
.apply_guide <- function(trained, guide) {
  if (is.null(guide) || is.null(trained)) {
    return(trained)
  }
  if (identical(guide, "none")) {
    return(.scale_set(trained, no_guide = TRUE))
  }
  # A guide that cannot draw this scale warns, and the scale draws no
  # legend, as ggplot2 replaces the guide with `guide_none()`.
  misfit <- .guide_misfit(guide, trained$aesthetic) %||%
    .guide_scale_misfit(guide, trained)
  if (!is.null(misfit)) {
    cli::cli_warn(misfit$message, .envir = misfit$env, call = NULL)
    return(.scale_set(trained, no_guide = TRUE))
  }
  if (is.list(guide)) {
    if (identical(guide$kind, "bivariate")) {
      trained <- .apply_bivariate_guide(trained, guide)
    } else if (identical(guide$kind, "legend")) {
      # guide_legend() on a bivariate scale: the classes as a plain keyed list.
      trained <- .scale_set(trained, bivariate = NULL)
    }
    if (!is.null(guide$title)) {
      trained <- .scale_set(trained, name = guide$title)
    }
    # `position =`: where this legend goes, read by the layout
    # (`.legend_groups()`, R/compile-layout.R).
    if (!is.null(guide$position)) {
      trained <- .scale_set(trained, guide_position = guide$position)
    }
    # `direction =`: the guide's own direction, read by the legend packing
    # (`.guide_direction()`, R/compile-layout.R).
    if (!is.null(guide$direction)) {
      trained <- .scale_set(trained, guide_direction = guide$direction)
    }
    # guide_legend() on a binned or continuous colour scale: one key per
    # break, as ggplot2 draws it (`.keyed_colour_keys()`)
    if (identical(guide$kind, "legend") && .keys_at_breaks(trained)) {
      trained <- .keyed_colour_scale(trained, isTRUE(guide$reverse))
    }
    if (isTRUE(guide$reverse)) {
      trained <- .reverse_guide(trained)
    }
    # guide_bins(): keys per bin with the bin boundaries on an axis (drawn by
    # the bins drawers, R/guide-bins.R)
    if (identical(guide$kind, "bins")) {
      trained <- .apply_bins_guide(trained, guide)
    }
    if (!is.null(guide[["override.aes"]])) {
      # Carried to the key drawers (`.key_grob` / `.colour_key_grob`), which force
      # these aesthetics on the swatches only -- the marks are untouched.
      trained <- .scale_set(trained, override_aes = guide[["override.aes"]])
    }
    # guide_legend(nested = TRUE) on a size scale draws its keys as concentric,
    # bottom-aligned circles (a proportional-symbol legend) instead of stacked
    # rows; flagged here, re-routed to the bubble drawer in .legend_guides().
    # Any other scale ignores it.
    if (isTRUE(guide$nested) && identical(trained$aesthetic, "size")) {
      trained <- .scale_set(trained, nested = TRUE)
    }
    # guide_colourbar() / guide_coloursteps(): carry the bar geometry + tick/label
    # options onto the trained colour scale for the continuous-guide drawers to
    # read. `coloursteps` also flags a binned scale to render as a segmented bar
    # (re-routed from discrete swatches to the stepped bar in .legend_guides()).
    if (!is.null(guide$n_breaks)) {
      trained <- .rebreak_bar(trained, guide$n_breaks)
    }
    if (guide$kind %in% c("colourbar", "coloursteps")) {
      trained <- .scale_set(
        trained,
        bar_width = guide$bar_width,
        bar_height = guide$bar_height,
        bar_ticks = guide$ticks,
        bar_ticks_colour = guide$ticks_colour,
        bar_label_pos = guide$label_position
      )
      if (
        identical(guide$kind, "coloursteps") &&
          identical(trained$type, "continuous")
      ) {
        # A continuous scale under guide_coloursteps() draws as steps cut at
        # its breaks, as ggplot2's does (`.continuous_as_steps()`); the marks
        # keep their continuous colours.
        trained <- .scale_set(
          trained,
          stepped = TRUE,
          show_limits = isTRUE(guide$show.limits)
        )
      }
      if (
        identical(guide$kind, "coloursteps") &&
          identical(trained$type, "binned")
      ) {
        # `.reverse_guide()` above already flipped the bin colours (the `binned`
        # branch) but deliberately NOT `breaks` (they would desync a swatch
        # legend). The stepped bar pairs each break with a segment edge, so flip
        # the breaks too here to keep colours and boundary labels in step.
        trained <- .scale_set(
          trained,
          stepped = TRUE,
          breaks = if (isTRUE(guide$reverse)) {
            rev(trained$breaks)
          } else {
            trained$breaks
          },
          bin_labels = if (isTRUE(guide$reverse)) {
            rev(trained$bin_labels)
          } else {
            trained$bin_labels
          },
          bin_shown = .steps_bin_shown(trained, guide)
        )
      }
    }
  }
  # `.reverse_guide()`, `.rebreak_bar()` and the bivariate guide edit fields
  # directly; re-check what they leave.
  .validate_trained_scale(trained)
}

# Does `guide_legend()` key trained scale `tr` at its breaks: a binned or
# continuous colour or fill scale (not a bivariate one)?
.keys_at_breaks <- function(tr) {
  identical(.AES_REGISTRY[[tr$aesthetic]]$guide, "color") &&
    tr$aesthetic %in% c("color", "fill") &&
    tr$type %in% c("binned", "continuous") &&
    is.null(tr$bivariate)
}

# The keys `guide_legend()` draws for a binned or continuous colour scale
# `tr`, as ggplot2 4.x draws them: one per break, labelled as the break, in
# the colour the scale gives the break's value (on a binned scale, the class
# the break closes), with no key for missing values. A binned scale keys its
# breaks (`bin_break`: the inner boundaries, and an outer one only when it is
# a break, never a limit `show.limits` adds). Returns `list(levels, labels,
# colors, at)` (`at` the breaks keyed), reversed under `reverse`.
.keyed_colour_keys <- function(tr, reverse = FALSE) {
  if (identical(tr$type, "binned")) {
    # (the breaks only: an outer boundary `show.limits` labels is a limit,
    # which ggplot2's legend does not key)
    sl <- .steps_labels(tr, revb = FALSE)
    is_break <- tr$bin_break %||% sl$shown
    at <- as.numeric(tr$breaks)[is_break]
    labs <- sl$labs[is_break]
  } else {
    at <- tr$legend_breaks
    labs <- tr$legend_labels
  }
  cols <- tr$map(at)
  keep <- !is.na(at) & !is.na(cols)
  labs <- if (is.list(labs)) labs[keep] else as.character(labs[keep])
  # (the levels, which key the marks' series, are the labels' plain text)
  out <- list(
    levels = .label_text(labs),
    labels = labs,
    colors = unname(cols[keep]),
    at = at[keep]
  )
  if (reverse) lapply(out, rev) else out
}

# Trained scale `tr` flagged to draw the keys `guide_legend()` draws at its
# breaks (`keyed`, `.keyed_colour_keys()`). A binned scale's marks then join
# the key of the break that closes their class (`class_label()`, read by
# `.legend_membership()`), and none for a class no key stands for (past the
# last break shown) or a missing value.
.keyed_colour_scale <- function(tr, reverse = FALSE) {
  k <- .keyed_colour_keys(tr, reverse)
  cl <- tr$class_label
  if (identical(tr$type, "binned") && is.function(cl)) {
    # Two keys can share a class: a break at the lower limit falls in the
    # first class, which the next break closes. The marks join the closing
    # (larger) break, so the keys are matched from the largest down.
    o <- order(k$at, decreasing = TRUE)
    key_class <- cl(k$at[o])
    key_level <- k$levels[o]
    tr <- .scale_set(
      tr,
      class_label = function(x) key_level[match(cl(x), key_class)]
    )
  }
  .scale_set(tr, keyed = k)
}

# A legend scale `sc` flagged `keyed` (`.keyed_colour_keys()`) as the discrete
# colour scale its keyed legend draws: one key per entry, no NA key and none
# of the bar's fields. A local copy for the legend only; the marks keep `sc`.
.keyed_as_discrete <- function(sc) {
  k <- sc$keyed
  drop <- c(
    "keyed",
    "breaks",
    "bin_labels",
    "bin_shown",
    "show_limits",
    "class_label",
    "range",
    "pal256",
    "midpoint",
    "legend_breaks",
    "legend_labels",
    "breaks_asked",
    "labels_asked",
    "time_unit",
    "time_zone",
    "reverse_bar",
    "stepped",
    "bar_width",
    "bar_height",
    "bar_ticks",
    "bar_ticks_colour",
    "bar_label_pos"
  )
  # (a bins legend labels its boundaries with the scale's labels)
  if (isTRUE(sc$bins)) {
    drop <- setdiff(drop, "bin_labels")
  }
  sc[intersect(drop, names(sc))] <- NULL
  sc$type <- "discrete"
  sc$levels <- k$levels
  sc$labels <- k$labels
  sc$colors <- k$colors
  # (the breaks the keys stand for, so the legend merges with a size or
  # alpha legend keyed at the same breaks, as ggplot2's does)
  sc$key_breaks <- k$at
  sc$na <- FALSE
  .validate_trained_scale(sc)
}

# A continuous colour scale `sc` flagged `stepped` (`guide_coloursteps()`) as
# the binned scale its stepped bar draws: one segment per bin of
# `.continuous_bins()`, the outer boundaries labelled only under
# `show.limits`. A local copy for the legend only; the marks keep `sc`.
.continuous_as_steps <- function(sc) {
  cb <- .continuous_bins(sc)
  n <- length(cb$bounds)
  drop <- c(
    "range",
    "pal256",
    "midpoint",
    "legend_breaks",
    "legend_labels",
    "breaks_asked",
    "labels_asked",
    "time_unit",
    "time_zone"
  )
  sc[intersect(drop, names(sc))] <- NULL
  sc$type <- "binned"
  sc$levels <- cb$levels
  sc$labels <- cb$levels
  sc$colors <- unname(cb$values)
  sc$breaks <- cb$bounds
  sc$bin_labels <- cb$labels
  # the outer boundaries under `show.limits` or where they are breaks, and
  # none whose label is missing
  limits <- isTRUE(sc$show_limits)
  shown <- c(limits, rep(TRUE, max(n - 2L, 0L)), limits)[seq_len(n)]
  shown <- shown | cb$is_break
  if (!is.null(cb$labels)) {
    shown <- shown & !is.na(cb$labels)
  }
  sc$bin_shown <- shown
  .validate_trained_scale(sc)
}

# Which boundaries of a binned scale a stepped bar labels, in the order the
# guide draws them: all or only the inner ones when `guide_coloursteps(
# show.limits =)` says so, else the scale's own choice (`bin_shown`).
.steps_bin_shown <- function(trained, guide) {
  n <- length(trained$breaks)
  shown <- trained$bin_shown %||% rep(TRUE, n)
  if (is.logical(guide$show.limits) && n >= 2L) {
    shown <- c(guide$show.limits, rep(TRUE, n - 2L), guide$show.limits)
  }
  if (isTRUE(guide$reverse)) rev(shown) else shown
}

# guide_colourbar(n.breaks = n): re-derive the bar's tick positions for a
# requested count. The ticks of a continuous bar are the trained legend breaks,
# so asking for a different number of them means asking `scales` for a different
# break set over the same range -- not thinning the existing one, which would
# leave ugly gaps and could drop the end labels that tell you the range.
#
# `n` is a *target*: `breaks_extended()` optimises for round numbers over the
# range and returns whatever count reads best nearby, so `n.breaks = 4` may draw
# 3 or 5. That is the same contract as `ggplot2::scale_*(n.breaks =)`, and it is
# the right one -- honouring the count exactly would put ticks on values like
# 23.33.
#
# Silently a no-op unless it applies: only a continuous bar has derived ticks,
# and an explicit `breaks =` / `labels =` on the scale names the values that get
# a tick, which outranks a count.
.rebreak_bar <- function(tr, n) {
  if (
    !identical(tr$type, "continuous") ||
      isTRUE(tr$breaks_asked) ||
      isTRUE(tr$labels_asked) ||
      is.null(tr$range)
  ) {
    return(tr)
  }
  b <- scales::breaks_extended(n = n)(tr$range)
  b <- .filter_breaks_labels(b, NULL, tr$range)$breaks
  # A range `breaks_extended()` cannot place a tick in at this count keeps the
  # ticks it has: a bar with no labels at all is worse than one labelled at a
  # count you did not ask for.
  if (!length(b)) {
    return(tr)
  }
  tr$legend_breaks <- b
  tr$legend_labels <- .label_number_default(b)
  tr
}

# Reverse a legend's key order (display only; the data -> aesthetic mapping is
# unchanged). Reverses the paired display vectors the scale's legend draws: by
# type for a colour scale, by the registry row's guide for the others.
.reverse_guide <- function(tr) {
  rev_fields <- function(tr, fields) {
    for (f in fields) {
      if (!is.null(tr[[f]])) tr[[f]] <- rev(tr[[f]])
    }
    tr
  }
  switch(
    .scale_guide_key(tr) %||% "",
    discrete = rev_fields(tr, c("levels", "labels", "colors")),
    # Not `breaks`: they are bin boundaries (length n+1) paired index-wise with
    # the length-n colours/labels; reversing them here would desync boundaries
    # from swatches. Reverse only the n-length display vectors.
    binned = rev_fields(tr, c("levels", "labels", "colors")),
    shape = rev_fields(tr, c("levels", "shapes")),
    linetype = rev_fields(tr, c("levels", "linetypes")),
    pattern = rev_fields(tr, c("levels", "patterns")),
    # A continuous colourbar positions each label by its value, so reversing the
    # value/label arrays is a visible no-op. Flag the drawer to flip the gradient
    # and mirror each position (1 - frac) instead, keeping value<->label pairing.
    continuous = {
      tr$reverse_bar <- TRUE
      tr
    },
    rev_fields(
      tr,
      c(
        "levels",
        "legend_breaks",
        "legend_labels",
        "legend_sizes",
        "legend_alphas",
        "legend_widths"
      )
    )
  )
}

# Carry a position scale's axis guide (`guide_axis()`, or `"none"`) onto its
# trained scale as `axis_guide`, where the layout (gutter sizes, overlap) and the
# axis drawers read it; a `title` renames the axis. A secondary axis named
# `derive()` (the `dup_axis()` default) then takes the primary's final title,
# a guide's title included, as ggplot2's does.
.attach_axis_guide <- function(sc, scalespec) {
  g <- if (!is.null(scalespec)) scalespec@guide
  if (identical(g, "none")) {
    sc <- .scale_set(sc, axis_guide = list(kind = "none"))
  } else if (is.list(g) && identical(g$kind, "axis")) {
    sc <- .scale_set(sc, axis_guide = g)
    if (!is.null(g$title)) {
      sc <- .scale_set(sc, name = g$title)
    }
  }
  if (.is_derived(sc$sec$name)) {
    sec <- sc$sec
    sec["name"] <- list(sc$name)
    sc <- .scale_set(sc, sec = sec)
  }
  sc
}

# The axis guide of a trained position scale, or the default (plain) one.
.axis_guide_of <- function(sc) {
  g <- sc$axis_guide
  if (is.null(g)) {
    list(kind = "axis", n.dodge = 1L, cap = "none")
  } else {
    g
  }
}

# The rotation of an axis's tick labels: the guide's `angle`, else the theme
# element's.
.axis_rot <- function(sc, el) {
  .axis_guide_of(sc)$angle %||% .el_rot(el)
}

# The labels an axis draws: all of them, or none under `guide_none()`.
.axis_shows_labels <- function(sc) !identical(.axis_guide_of(sc)$kind, "none")

# Which of `n` labels to keep so none overlaps a kept one (ggplot2's
# `check.overlap`): first, last, then recursively the middle of each remaining
# run take priority. `centre`/`size` are each label's centre and extent along
# the axis (same units).
.overlap_keep <- function(centre, size) {
  n <- length(centre)
  keep <- rep(FALSE, n)
  if (!n) {
    return(keep)
  }
  prio <- .axis_label_priority(n)
  lo <- centre - size / 2
  hi <- centre + size / 2
  for (i in prio) {
    if (!is.finite(centre[i])) {
      next
    }
    k <- which(keep)
    if (!length(k) || !any(lo[i] < hi[k] & hi[i] > lo[k])) {
      keep[i] <- TRUE
    }
  }
  keep
}

# ggplot2's label priority order: the ends, then bisect.
.axis_label_priority <- function(n) {
  if (n <= 0L) {
    return(integer(0))
  }
  if (n == 1L) {
    return(1L)
  }
  out <- as.integer(c(1L, n))
  runs <- list(c(1L, n))
  while (length(runs)) {
    nxt <- list()
    for (r in runs) {
      if (r[2] - r[1] > 1L) {
        m <- (r[1] + r[2]) %/% 2L
        out <- c(out, m)
        nxt <- c(nxt, list(c(r[1], m), c(m, r[2])))
      }
    }
    runs <- nxt
  }
  out
}

# Set a position scale's `guide` from a scale constructor's `guide =` argument
# (validated as `guides()` would take it). NULL leaves it alone.
.with_axis_guide <- function(plot, aesthetic, guide) {
  if (is.null(guide)) {
    return(plot)
  }
  guide <- .guide_from_string(guide, call = rlang::caller_env())
  if (
    !identical(guide, "none") &&
      !(is.list(guide) && identical(guide$kind, "axis"))
  ) {
    cli::cli_abort(
      "{.arg guide} of a position scale must be {.fn guide_axis} or {.val none}.",
      call = rlang::caller_env()
    )
  }
  plot <- .set_guide(plot, aesthetic, guide)
  # A dup_axis() derives its guide from this one; `guides()` does not reach it.
  i <- which(vapply(
    plot@scales,
    function(s) identical(s@aesthetic, aesthetic),
    logical(1)
  ))
  i <- i[length(i)]
  sec <- plot@scales[[i]]@sec_axis
  if (S7::S7_inherits(sec, SecAxisSpec) && isTRUE(sec@dup)) {
    sec@guide <- guide
    plot@scales[[i]]@sec_axis <- sec
  }
  plot
}
