#' @include classes.R scales.R
NULL

# --- binned (classed) colour scales -----------------------------------------
#
# A binned scale cuts a continuous variable into classes and maps each class to
# one colour of a sequential palette -- the cartographic norm for choropleths
# (classed maps read back to a value range far more reliably than an unclassed
# ramp). Breaks come from `classInt::classIntervals()` when available (it offers
# jenks/fisher/etc.); a base-R fallback covers the common styles without the
# dependency. `classInt` lives in Suggests.

# Compute `n`-class breaks for `v` under a classification `style`. `quantile`,
# `equal`, and `pretty` are handled in base R so no dependency is needed; every
# other style (jenks, fisher, kmeans, headtails, sd, ...) routes through
# classInt::classIntervals(). Returns a sorted numeric vector of length n+1.
# Validate the user-facing `n` (bin count) and `style` up front, so a bad value
# gives a clear error instead of aborting deep in quantile()/seq()/classInt or on
# a length > 1 `style %in% ...` comparison.
.check_binned_args <- function(n, style, call = rlang::caller_env()) {
  if (
    !is.null(n) &&
      (!is.numeric(n) || length(n) != 1L || !is.finite(n) || n < 1)
  ) {
    cli::cli_abort("{.arg n} must be a single positive integer.", call = call)
  }
  if (!is.null(style) && (!is.character(style) || length(style) != 1L)) {
    cli::cli_abort("{.arg style} must be a single string.", call = call)
  }
}

# Check a binned scale's or guide's `show.limits`: `TRUE` or `FALSE` (a guide
# also takes `NULL`, "as the scale says").
.check_show_limits <- function(
  x,
  null_ok = FALSE,
  arg = "show.limits",
  call = rlang::caller_env()
) {
  if (null_ok && is.null(x)) {
    return(invisible(x))
  }
  if (!.is_flag(x)) {
    cli::cli_abort(
      "{.arg {arg}} must be {.code TRUE} or {.code FALSE}.",
      call = call
    )
  }
  invisible(x)
}

.binned_breaks <- function(v, n, style) {
  v <- v[is.finite(v)]
  if (!length(v)) {
    cli::cli_abort("A binned scale needs at least one finite value.")
  }
  base_styles <- c("quantile", "equal", "pretty")
  if (style %in% base_styles) {
    brks <- switch(
      style,
      quantile = stats::quantile(
        v,
        probs = seq(0, 1, length.out = n + 1),
        names = FALSE,
        type = 7
      ),
      equal = seq(min(v), max(v), length.out = n + 1),
      pretty = {
        p <- sort(unique(pretty(v, n = n)))
        # Keep the cuts that *bracket* the data: the largest cut <= min and the
        # smallest cut >= max, plus everything between. Trimming to strictly
        # inside the range would drop the outer cuts and leave values below
        # the first / above the last cut unclassified.
        lo <- which(p <= min(v))
        hi <- which(p >= max(v))
        i0 <- if (length(lo)) max(lo) else 1L
        i1 <- if (length(hi)) min(hi) else length(p)
        p[i0:i1]
      }
    )
    brks <- sort(unique(as.numeric(brks)))
    if (length(brks) < 2L) {
      brks <- range(v) + c(-0.5, 0.5)
    }
    return(brks)
  }
  .need_pkg(
    "classInt",
    sprintf("{.code scale_*_binned(style = \"%s\")}", .cli_verbatim(style))
  )
  ci <- classInt::classIntervals(v, n = n, style = style)
  sort(unique(as.numeric(ci$brks)))
}

# ggplot2's binned-scale breaks (`style = "extended"`, used by the
# ggplot2-named binned scales: scale_*_steps2(), _stepsn(), _fermenter(),
# _viridis_b(), scale_size_binned()): about `n` (default 5) "nice" boundaries
# inside the limits. Without user limits the outer classes widen to a whole bin
# past the outermost boundary, as ggplot2's `nice.breaks` does; with limits the
# limits are the outer boundaries. Returns every class boundary, sorted.
.extended_bin_breaks <- function(v, n = NULL, limits = NULL) {
  lim <- if (!is.null(limits)) sort(as.numeric(limits)) else range(v)
  brks <- scales::breaks_extended(n = n %||% 5)(lim)
  brks <- brks[is.finite(brks) & brks >= lim[1] & brks <= lim[2]]
  if (is.null(limits)) {
    brks <- brks[!brks %in% lim]
    nb <- length(brks)
    if (nb >= 2L) {
      lim <- c(
        brks[1] - (brks[2] - brks[1]),
        brks[nb] + (brks[nb] - brks[nb - 1L])
      )
    } else if (nb == 1L) {
      bin <- max(brks - lim[1], lim[2] - brks)
      lim <- brks + c(-bin, bin)
    } else if (diff(lim) == 0) {
      lim <- lim + c(-0.05, 0.05)
    }
  }
  sort(unique(c(lim[1], brks, lim[2])))
}

# The limits of a binned colour / size scale, in data units: its `limits`,
# else the range of the finite values `v`. A `breaks` function is given them.
.binned_limits <- function(v, scalespec) {
  rng <- if (length(v)) range(v) else c(NA_real_, NA_real_)
  dom <- scalespec@domain
  if (is.null(dom)) {
    return(rng)
  }
  dom <- as.numeric(dom)
  dom[is.na(dom)] <- rng[is.na(dom)]
  dom
}

# The class boundaries of a binned colour / size scale. Explicit `breaks` win:
# as given for the classic binned scales, and -- for the ggplot2-named ones
# (`style = "extended"`) -- framed by the limits (or the data range), as
# ggplot2 adds its limits as the outermost boundaries. Otherwise the scale's
# classification `style`/`n` over the data, restricted to any `limits`.
.binned_class_breaks <- function(v, scalespec, user_breaks = scalespec@breaks) {
  dom <- if (!is.null(scalespec@domain)) as.numeric(scalespec@domain)
  style <- scalespec@style %||% "quantile"
  if (identical(style, "extended")) {
    if (!is.null(user_breaks)) {
      lim <- if (!is.null(dom)) {
        sort(dom)
      } else if (length(v)) {
        range(v)
      }
      ub <- sort(as.numeric(user_breaks))
      ub <- ub[is.null(lim) | (ub >= min(lim) & ub <= max(lim))]
      return(sort(unique(c(lim, ub))))
    }
    if (!length(v) && is.null(dom)) {
      cli::cli_abort("A binned scale needs at least one finite value.")
    }
    return(.extended_bin_breaks(v, scalespec@n, dom))
  }
  if (!is.null(user_breaks)) {
    return(sort(as.numeric(user_breaks)))
  }
  # A user-set `limits` (domain) restricts the data the scale bins over, so the
  # classes cover the requested range rather than the observed data extent.
  if (!is.null(dom)) {
    v <- v[v >= min(dom) & v <= max(dom)]
  }
  .binned_breaks(v, as.integer(scalespec@n %||% 5L), style)
}

# The class index of each value under boundaries `brks`: classes are closed on
# the right ("(a, b]", the first "[a, b]") under ggplot2's `style =
# "extended"` and on the left otherwise. Values past the outer boundaries go to
# the outer classes (the caller handles out-of-bounds values first).
.class_index <- function(x, brks, right = FALSE) {
  findInterval(
    x,
    brks,
    left.open = right,
    rightmost.closed = TRUE,
    all.inside = TRUE
  )
}

# One colour per class of a binned colour scale. A ColorBrewer palette (from
# scale_*_fermenter()) gives its exact k-class colours. A colour ramp on a
# ggplot2-named binned scale (`style = "extended"`: steps2/stepsn) is sampled
# at each class's centre, rescaled over the boundaries -- about `midpoint` for
# a diverging scale -- as ggplot2 does. Anything else (named palettes, and the
# classic binned scales) spreads k colours evenly across the palette.
.binned_colours <- function(pal, brks, midpoint = NULL, style = NULL) {
  k <- length(brks) - 1L
  if (is.character(pal) && length(pal) == 1L && grepl(.BREWER_TOKEN, pal)) {
    return(.brewer_colours(pal, k))
  }
  # scale_*_viridis_b(): k colours of the map, as ggplot2's `binned_pal()`
  if (.is_viridis_pal(pal)) {
    return(.viridis_colours(pal, k))
  }
  # a spec saved before the viridis token stored a reversed viridis map as
  # "hclrev:<hcl.colors() name>"
  if (is.character(pal) && length(pal) == 1L && grepl("^hclrev:", pal)) {
    legacy <- .viridis_pal(sub("^hclrev:", "", pal), direction = -1)
    return(.viridis_colours(legacy, k))
  }
  stops <- .continuous_stops(pal)
  if (identical(style, "extended") && !.is_hcl_pal(pal) && !is.null(pal)) {
    mids <- brks[-1L] - diff(brks) / 2
    rng <- range(brks)
    at <- if (is.null(midpoint)) {
      scales::rescale(mids, from = rng)
    } else {
      scales::rescale_mid(mids, from = rng, mid = midpoint)
    }
    ramp <- .ramp_pal(stops, 1001L)
    return(ramp[round(pmin(pmax(at, 0), 1) * 1000) + 1L])
  }
  .ramp_pal(stops, k)
}

# Train a binned size / alpha scale (scale_size_binned()): one output per
# class, the class centre rescaled over the boundaries and mapped on an area
# scale for size (ggplot2's `pal_area()`), linearly otherwise. The legend keys
# the classes. Values past the outer boundaries squish onto the outer classes.
.train_binned_aes <- function(
  scalespec,
  values,
  aes,
  out_range,
  legend_field,
  titles
) {
  v <- as.numeric(unlist(values, use.names = FALSE))
  has_na <- anyNA(v)
  v <- v[is.finite(v)]
  scalespec@breaks <- .breaks_from_function(
    scalespec@breaks,
    .binned_limits(v, scalespec),
    aes
  )
  brks <- .binned_class_breaks(v, scalespec)
  k <- length(brks) - 1L
  if (k < 1L) {
    cli::cli_abort(c(
      "A binned {.field {aes}} scale needs at least 2 breaks (1 class).",
      i = "{.arg breaks} has {length(brks)} value{?s}."
    ))
  }
  right <- identical(scalespec@style, "extended")
  at <- scales::rescale(brks[-1L] - diff(brks) / 2, from = range(brks))
  outs <- if (identical(aes, "size")) {
    scales::rescale(sqrt(at), to = out_range, from = c(0, 1))
  } else {
    scales::rescale(at, to = out_range, from = c(0, 1))
  }
  oob <- .oob_fun(scalespec) %||% scales::oob_squish
  # The class of each value (NA for a missing or censored one): `map` sizes
  # it, and `class_label()` names it for `.legend_membership()`, so a mark's
  # legend key and its size cannot disagree on a boundary value.
  class_of <- function(x) {
    x <- oob(as.numeric(x), range = range(brks))
    i <- .class_index(x, brks, right)
    i[!is.finite(x)] <- NA_integer_
    i
  }
  map <- function(x) outs[class_of(x)]
  bl <- .binned_scale_labels(scalespec, brks, aes, right)
  # The class labels in class order, kept in the closure: a reversed legend
  # reverses the scale's `levels`, not this.
  class_keys <- bl$labels
  class_label <- function(x) class_keys[class_of(x)]
  rlang::exec(
    trained_scale,
    aes,
    "discrete",
    map = map,
    name = titles$title[[aes]],
    levels = bl$labels,
    na = has_na,
    legend_breaks = bl$labels,
    legend_labels = bl$shown_labels,
    key_fields = c("levels", "legend_breaks", "legend_labels", legend_field),
    bin_breaks = brks,
    bin_labels = bl$bin_labels,
    bin_shown = bl$bin_shown,
    show_limits = bl$show_limits,
    class_label = class_label,
    !!!rlang::set_names(list(outs), legend_field)
  )
}

# The labels of a binned colour / size scale with boundaries `brks`, for its
# trainer: `labels` keys the classes (one per class), `shown_labels` is what
# the class legend shows (blank when `labels = NULL` hides them),
# `bin_labels` the boundary labels of the stepped-bar and bins legends (NULL:
# the legend formats the boundaries), `bin_shown` which boundaries carry a
# label (`.binned_label_ends()`), and `show_limits` the scale's own
# `show.limits`. As in ggplot2, a vector of labels names the breaks alone:
# `show.limits` is ignored with it, with a warning.
.binned_scale_labels <- function(
  scalespec,
  brks,
  aes,
  right,
  user_breaks = scalespec@breaks
) {
  hidden <- .labels_hidden(scalespec@labels)
  ends <- .binned_label_ends(brks, scalespec, user_breaks)
  show_limits <- isTRUE(scalespec@show_limits)
  # which outer boundaries are breaks, not limits `show.limits` labels
  no_limits <- scalespec
  no_limits@show_limits <- FALSE
  break_ends <- .binned_label_ends(brks, no_limits, user_breaks)
  if (!hidden && .is_label_vector(scalespec@labels) && show_limits) {
    if (!identical(break_ends, ends)) {
      cli::cli_warn(
        c(
          "{.arg show.limits} is ignored when {.arg labels} are given as a
          vector.",
          i = "Add the limits to {.arg breaks}, or give {.arg labels} as a
          function."
        ),
        class = "vellumplot_show_limits_ignored"
      )
      ends <- break_ends
      show_limits <- FALSE
    }
  }
  bl <- .binned_labels(
    # hidden labels still key the classes by their intervals
    if (hidden) NULL else scalespec@labels,
    brks,
    aes,
    right,
    user_breaks,
    ends
  )
  k <- length(brks) - 1L
  list(
    labels = bl$labels,
    shown_labels = if (hidden) rep("", k) else bl$labels,
    bin_labels = if (hidden) rep("", length(brks)) else bl$bin_labels,
    bin_shown = c(ends[1], rep(TRUE, max(k - 1L, 0L)), ends[2]),
    bin_break = c(break_ends[1], rep(TRUE, max(k - 1L, 0L)), break_ends[2]),
    show_limits = show_limits
  )
}

# Which outer class boundaries carry a label, as `c(low, high)`. Under
# ggplot2's binning (`style = "extended"`) the outer boundaries are the
# limits: the user's `limits`, the data range around explicit `breaks`, or
# the rounded bin edges around computed ones. As in ggplot2 they are not
# labelled unless `show.limits = TRUE`; a limit that is itself a
# break (one of the user's, or a computed one landing on a user limit, as
# `limits = c(0, 400)` gives) keeps its label. The classic styles (quantile, jenks,
# ...) label every boundary: theirs are the classification's own.
.binned_label_ends <- function(
  brks,
  scalespec,
  user_breaks = scalespec@breaks
) {
  if (
    !identical(scalespec@style, "extended") ||
      isTRUE(scalespec@show_limits) ||
      length(brks) < 3L
  ) {
    return(c(TRUE, TRUE))
  }
  dom <- scalespec@domain
  ub <- if (is.numeric(user_breaks)) {
    as.numeric(user_breaks)
  } else if (is.numeric(dom) && length(dom) == 2L) {
    # computed breaks within user limits, as `.extended_bin_breaks()` takes them
    scales::breaks_extended(n = scalespec@n %||% 5)(sort(as.numeric(dom)))
  } else {
    numeric()
  }
  c(brks[1] %in% ub, brks[length(brks)] %in% ub)
}

# The class labels of a binned colour / size scale with boundaries `brks`.
# As in ggplot2, `labels` names the breaks: the boundaries `ends` leaves
# labelled (every inner one, and an outer one that is a break or shown as a
# limit). A vector gives one label per break; a labelling function (such as
# `scales::label_comma()`) is applied to the breaks. Each class is then
# labelled with its interval of boundary labels, "[a, b)"; by default, the
# plain intervals. Boundaries the user gave as `breaks` are formatted
# exactly (`.format_boundary()`), in the class labels and the stepped-bar
# and bins legends alike; computed ones keep the compact formats. An outer
# boundary `ends` leaves unlabelled makes its class an open one, "\u2264 b" /
# "> b". Returns `labels` (one per class) and `bin_labels` (one per boundary,
# for the stepped-bar and bins legends; `NULL` when neither labels nor user
# breaks formatted them, and the legend formats the boundaries itself).
# Plotmath (scales::label_math()) or rich labels give typeset boundary
# labels, a list of rich labels; their class labels read as text.
.binned_labels <- function(
  labels,
  brks,
  aes,
  right = FALSE,
  user_breaks = NULL,
  ends = c(TRUE, TRUE)
) {
  k <- length(brks) - 1L
  exact <- if (is.numeric(user_breaks)) brks %in% user_breaks else FALSE
  formatted <- NULL
  if (any(exact) || !is.null(labels)) {
    formatted <- .format_bin_breaks(brks)
    formatted[exact] <- vapply(brks[exact], .format_boundary, character(1))
  }
  if (is.null(labels)) {
    bin_labels <- if (any(exact)) {
      out <- .steps_break_labels(list(breaks = brks))
      out[exact] <- formatted[exact]
      out
    }
    return(list(
      labels = .interval_labels(brks, right = right, formatted, ends),
      bin_labels = bin_labels
    ))
  }
  shown <- c(ends[1], rep(TRUE, max(k - 1L, 0L)), ends[2])[seq_along(brks)]
  raw <- if (is.function(labels)) labels(brks[shown]) else labels
  b <- formatted
  b[shown] <- .label_strings(raw, sum(shown), aes)
  rich <- if (
    is.expression(raw) || .is_language_list(raw) || .is_rich_list(raw)
  ) {
    out <- as.list(b)
    out[shown] <- .label_values(raw)
    .as_rich_list(out)
  }
  list(
    labels = .interval_labels(brks, right, b, ends),
    bin_labels = rich %||% b
  )
}

# The output of a labelling function over `n` boundaries as plain strings: a
# plotmath expression (scales::label_math()) or a rich label gives its
# plain-text reading, since an interval label is built by pasting.
.label_strings <- function(x, n, aes, call = rlang::caller_env()) {
  if (length(x) != n) {
    cli::cli_abort(
      c(
        "{.arg labels} for the binned {.field {aes}} scale must have one entry per break.",
        i = "Got {length(x)} label{?s} for {n} break{?s}."
      ),
      call = call
    )
  }
  if (is.expression(x) || .is_language_list(x)) {
    x <- .expression_labels(x)
  }
  .label_text(if (is.list(x)) .as_rich_list(x) else x)
}

# Format computed class boundaries compactly: four significant digits, more
# only where two boundaries would otherwise read the same. Values from 1e4 up
# to 1e15 are written out (10000, not "1e+04"); smaller ones read as
# `formatC(format = "g")` gives them, scientific below 1e-4.
.format_bin_breaks <- function(x) {
  fmt <- function(d) {
    vapply(
      x,
      function(v) {
        r <- signif(v, d)
        if (is.finite(r) && abs(r) >= 1e4 && abs(r) < 1e15) {
          format(r, scientific = FALSE, trim = TRUE)
        } else {
          trimws(formatC(v, format = "g", digits = d))
        }
      },
      character(1)
    )
  }
  labs <- fmt(4L)
  for (d in 5:15) {
    if (!anyDuplicated(labs[!is.na(x)])) {
      break
    }
    labs <- fmt(d)
  }
  labs
}

# Human-readable interval labels "[a, b)" from a break vector; the last class is
# right-closed "[y, z]". With `right = TRUE` the classes close on the right,
# "(a, b]", the first left-closed "[a, b]". Numbers are formatted compactly;
# `formatted` (one string per boundary) replaces that formatting. `ends`
# (`c(low, high)`) FALSE leaves that outer boundary out: the first class
# reads "\u2264 b" ("< b" left-closed), the last "> a" ("\u2265 a").
.interval_labels <- function(
  brks,
  right = FALSE,
  formatted = NULL,
  ends = c(TRUE, TRUE)
) {
  k <- length(brks) - 1L
  if (k < 1L) {
    return(character(0))
  }
  b <- formatted %||% .format_bin_breaks(brks)
  lo <- b[-length(b)]
  hi <- b[-1]
  out <- if (right) {
    paste0(c("[", rep("(", k - 1L)), lo, ", ", hi, "]")
  } else {
    paste0("[", lo, ", ", hi, c(rep(")", k - 1L), "]"))
  }
  # an unlabelled outer boundary: the class is open on that side
  if (k >= 2L && !ends[1]) {
    out[1] <- paste0(if (right) "\u2264 " else "< ", hi[1])
  }
  if (k >= 2L && !ends[2]) {
    out[k] <- paste0(if (right) "> " else "\u2265 ", lo[k])
  }
  out
}

#' Binned (classed) colour scales
#'
#' `scale_fill_binned()` / `scale_color_binned()` cut a continuous aesthetic into
#' classes and colour each class with one step of a sequential palette — the
#' standard choropleth scale. By default the classes follow ggplot2's binning
#' (`style = "extended"`): about `n` "nice" class boundaries inside the data
#' range, the outer classes widened to whole bins, and classes closed on the
#' right, `(a, b]`. A classification `style` chooses other breaks: `quantile`,
#' `equal`, and `pretty` need no extra packages; other styles (e.g. `"jenks"`,
#' `"fisher"`, `"kmeans"`, `"headtails"`) delegate to the optional `classInt`
#' package (in `Suggests`) and error if it is absent. Those classes close on
#' the left, `[a, b)`.
#'
#' A colour vector `palette` is a ramp, sampled at each class's centre as in
#' ggplot2; a named palette (and the default) gives one evenly spaced colour
#' per class.
#'
#' The legend is a stepped colour bar labelled at the class boundaries
#' ([guide_coloursteps()]), as in ggplot2, for these scales and the
#' ggplot2-named ones (`scale_fill_steps()`, `scale_fill_fermenter()`,
#' `scale_fill_viridis_b()`, ...). `guides(fill = guide_legend())` draws one
#' key per break instead, labelled as the break and painted in the colour of
#' the class the break closes, with no key for missing values, as in ggplot2.
#'
#' @param plot A [PlotSpec].
#' @param style Classification style: `"extended"` (the default, ggplot2's
#'   breaks), `"quantile"`, `"equal"`, `"pretty"` (base R), or any
#'   `classInt::classIntervals()` style.
#' @param n For `"extended"`, the approximate number of class boundaries
#'   (default 5); for the other styles, the number of classes (default 5).
#'   Ignored when `breaks` is supplied.
#' @param breaks Explicit class boundaries, overriding `style`/`n`. Under
#'   `"extended"` the data range is added as the outer boundaries (as ggplot2
#'   adds its limits); under the other styles they are every boundary (length =
#'   number of classes + 1). `breaks = NULL` drops the legend. A function,
#'   such as [scales::breaks_width()], is given the scale's limits and
#'   returns the breaks.
#' @param show.limits Under `"extended"`, also label the outer class
#'   boundaries: the limits, the data range around explicit `breaks`, or the
#'   rounded bin edges around computed ones. `FALSE` (default) labels only
#'   the breaks, as ggplot2 does: [guide_coloursteps()] leaves the bar ends
#'   unlabelled. A limit that is itself a break keeps its label. The other
#'   styles label every boundary. [guide_coloursteps()] and [guide_bins()]
#'   follow this unless they set their own `show.limits`; [guide_legend()]
#'   keys only the breaks, as in ggplot2, whatever `show.limits` says.
#' @param palette A sequential palette: `NULL` (batlow), an `grDevices::hcl.pals()`
#'   name, or a vector of colours interpolated across the classes.
#' @param labels Break labels, as in ggplot2: a vector with one label per
#'   break (the class boundaries the legend labels: every inner one, and
#'   the outer ones only when they are breaks or shown by `show.limits`),
#'   or a labelling function applied to the breaks (such as
#'   [scales::label_comma()]). The stepped colour bar draws them at the
#'   boundaries, and [guide_legend()] beside its key for each break.
#'   [waiver()] (the default) formats the
#'   boundaries; `NULL` draws no labels (the keys stay). As in ggplot2,
#'   `show.limits` is ignored, with a warning, when `labels` is a vector.
#' @param na_value Deprecated: use `na.value` instead, as the other colour
#'   scales and ggplot2 name it.
#' @param name Legend title. The default, [waiver()], derives it from the
#'   encoding; `NULL` draws none.
#' @param aesthetics The aesthetics the scale sets: its own (`"colour"` or
#'   `"fill"`) by default, or both, `c("colour", "fill")`, to give colour and
#'   fill one scale, as ggplot2's `aesthetics` does. Both are
#'   trained on the values of both, so a level has one colour in either,
#'   as in ggplot2.
#' @return The modified [PlotSpec].
#' @seealso [mark_sf()], [scale_fill_continuous()]
#' @examples
#' vplot(faithful) |>
#'   mark_point(x = eruptions, y = waiting, color = waiting) |>
#'   scale_color_binned()
#' \dontrun{
#' nc <- sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
#' vplot(nc) |>
#'   mark_sf(fill = SID74) |>
#'   scale_fill_binned(style = "quantile", n = 5) |>
#'   coord_sf()
#' }
#' @export
scale_fill_binned <- function(
  plot,
  style = "extended",
  n = NULL,
  breaks = waiver(),
  palette = NULL,
  labels = waiver(),
  na.value = "grey50",
  name = waiver(),
  show.limits = FALSE,
  aesthetics = "fill",
  na_value = lifecycle::deprecated()
) {
  before <- .scale_before(plot, aesthetics, "fill")
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_fill_binned"))
  }
  if (lifecycle::is_present(na_value)) {
    lifecycle::deprecate_soft(
      "0.32.0",
      "scale_fill_binned(na_value)",
      "scale_fill_binned(na.value)"
    )
    na.value <- na_value
  }
  plot <- .binned_scale(
    plot,
    "fill",
    style,
    n,
    breaks,
    palette,
    labels,
    na.value,
    name,
    show_limits = show.limits
  )
  .with_aesthetics(plot, "fill", aesthetics, before)
}

#' @rdname scale_fill_binned
#' @export
scale_color_binned <- function(
  plot,
  style = "extended",
  n = NULL,
  breaks = waiver(),
  palette = NULL,
  labels = waiver(),
  na.value = "grey50",
  name = waiver(),
  show.limits = FALSE,
  aesthetics = "colour",
  na_value = lifecycle::deprecated()
) {
  before <- .scale_before(plot, aesthetics, "colour")
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_color_binned"))
  }
  if (lifecycle::is_present(na_value)) {
    lifecycle::deprecate_soft(
      "0.32.0",
      "scale_color_binned(na_value)",
      "scale_color_binned(na.value)"
    )
    na.value <- na_value
  }
  plot <- .binned_scale(
    plot,
    "color",
    style,
    n,
    breaks,
    palette,
    labels,
    na.value,
    name,
    show_limits = show.limits
  )
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_fill_binned
#' @description
#' The ggplot2-named binned colour scales follow ggplot2's binning: without
#' `breaks`, about `n.breaks` "nice" class boundaries inside the data range,
#' the outer classes widened to whole bins (with `limits`, the limits are the
#' outer boundaries); classes close on the right, `(a, b]`.
#'
#' * `scale_*_steps()` --- a two-colour `low`--`high` ramp, each class taking
#'   the ramp's colour at its centre.
#' * `scale_*_steps2()` --- a diverging `low`--`mid`--`high` ramp centred on
#'   `midpoint`, each class taking the ramp's colour at its centre.
#' * `scale_*_stepsn()` --- an n-colour ramp `colours`, sampled at each class
#'   centre.
#' * `scale_*_fermenter()` --- a ColorBrewer palette's k-class colours (as
#'   [scale_color_distiller()], but binned).
#' * `scale_*_viridis_b()` --- k evenly spaced viridis colours.
#'
#' @param low,mid,high,midpoint For `scale_*_steps()`, the end colours `low`
#'   and `high`; for `scale_*_steps2()`, the end and midpoint colours and the
#'   data value at `mid`.
#' @param colours For `scale_*_stepsn()`, the colours of the ramp.
#' @param values For `scale_*_stepsn()`, the positions (between 0 and 1, one
#'   per colour, increasing) of `colours` along the ramp, or `NULL` to space
#'   them evenly.
#' @param type,direction For `scale_*_fermenter()`, the ColorBrewer family a
#'   numeric `palette` indexes and its order (see [scale_color_brewer()]); for
#'   `scale_*_viridis_b()`, `direction = -1` reverses the map.
#' @param option For `scale_*_viridis_b()`, the viridis map (see
#'   [scale_color_viridis_c()]).
#' @param limits For the ggplot2-named scales, a length-2 numeric
#'   `c(min, max)`: the outer class boundaries.
#' @param n.breaks For the ggplot2-named scales, the approximate number of
#'   class boundaries when `breaks` is not given (default 5).
#' @param na.value The colour of missing values, `"grey50"` by default, as
#'   in ggplot2 and the other colour scales. As in ggplot2, no legend keys
#'   it: neither the stepped colour bar, [guide_legend()] nor [guide_bins()].
#' @param oob For the ggplot2-named scales, what to do with values outside the
#'   outer boundaries: `"squish"` (the default, as in ggplot2) colours them as
#'   the outer class, `"censor"` with `na.value`; or a `function(x, range)`.
#' @examples
#' vplot(faithful) |>
#'   mark_point(x = eruptions, y = waiting, color = waiting - 70) |>
#'   scale_color_steps2()
#' @export
scale_color_steps <- function(
  plot,
  low = "#132B43",
  high = "#56B1F7",
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "colour"
) {
  before <- .scale_before(plot, aesthetics, "colour")
  plot <- .gg_binned_scale(
    plot,
    "color",
    c(low, high),
    name = name,
    breaks = breaks,
    labels = labels,
    show_limits = show.limits,
    limits = limits,
    n.breaks = n.breaks,
    na.value = na.value,
    oob = oob
  )
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_fill_binned
#' @export
scale_colour_steps <- scale_color_steps

#' @rdname scale_fill_binned
#' @export
scale_fill_steps <- function(
  plot,
  low = "#132B43",
  high = "#56B1F7",
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "fill"
) {
  before <- .scale_before(plot, aesthetics, "fill")
  plot <- .gg_binned_scale(
    plot,
    "fill",
    c(low, high),
    name = name,
    breaks = breaks,
    labels = labels,
    show_limits = show.limits,
    limits = limits,
    n.breaks = n.breaks,
    na.value = na.value,
    oob = oob
  )
  .with_aesthetics(plot, "fill", aesthetics, before)
}

#' @rdname scale_fill_binned
#' @export
scale_color_steps2 <- function(
  plot,
  low = "#832424",
  mid = "#FFFFFF",
  high = "#3A3A98",
  midpoint = 0,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "colour"
) {
  before <- .scale_before(plot, aesthetics, "colour")
  plot <- .gg_binned_scale(
    plot,
    "color",
    c(low, mid, high),
    name = name,
    breaks = breaks,
    labels = labels,
    show_limits = show.limits,
    limits = limits,
    n.breaks = n.breaks,
    na.value = na.value,
    oob = oob,
    midpoint = midpoint
  )
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_fill_binned
#' @export
scale_color_stepsn <- function(
  plot,
  colours,
  values = NULL,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "colour"
) {
  before <- .scale_before(plot, aesthetics, "colour")
  .check_manual_values(colours, "colours")
  plot <- .gg_binned_scale(
    plot,
    "color",
    .positioned_ramp(colours, values),
    name = name,
    breaks = breaks,
    labels = labels,
    show_limits = show.limits,
    limits = limits,
    n.breaks = n.breaks,
    na.value = na.value,
    oob = oob
  )
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_fill_binned
#' @export
scale_color_fermenter <- function(
  plot,
  palette = 1,
  type = "seq",
  direction = -1,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "colour"
) {
  before <- .scale_before(plot, aesthetics, "colour")
  plot <- .gg_binned_scale(
    plot,
    "color",
    .brewer_scale_palette(palette, type, direction, "discrete"),
    name = name,
    breaks = breaks,
    labels = labels,
    show_limits = show.limits,
    limits = limits,
    n.breaks = n.breaks,
    na.value = na.value,
    oob = oob
  )
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_fill_binned
#' @export
scale_color_viridis_b <- function(
  plot,
  option = "viridis",
  direction = 1,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "colour"
) {
  before <- .scale_before(plot, aesthetics, "colour")
  plot <- .gg_binned_scale(
    plot,
    "color",
    .viridis_binned_pal(option, direction),
    name = name,
    breaks = breaks,
    labels = labels,
    show_limits = show.limits,
    limits = limits,
    n.breaks = n.breaks,
    na.value = na.value,
    oob = oob
  )
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_fill_binned
#' @export
scale_fill_steps2 <- function(
  plot,
  low = "#832424",
  mid = "#FFFFFF",
  high = "#3A3A98",
  midpoint = 0,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "fill"
) {
  before <- .scale_before(plot, aesthetics, "fill")
  plot <- .gg_binned_scale(
    plot,
    "fill",
    c(low, mid, high),
    name = name,
    breaks = breaks,
    labels = labels,
    show_limits = show.limits,
    limits = limits,
    n.breaks = n.breaks,
    na.value = na.value,
    oob = oob,
    midpoint = midpoint
  )
  .with_aesthetics(plot, "fill", aesthetics, before)
}

#' @rdname scale_fill_binned
#' @export
scale_fill_stepsn <- function(
  plot,
  colours,
  values = NULL,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "fill"
) {
  before <- .scale_before(plot, aesthetics, "fill")
  .check_manual_values(colours, "colours")
  plot <- .gg_binned_scale(
    plot,
    "fill",
    .positioned_ramp(colours, values),
    name = name,
    breaks = breaks,
    labels = labels,
    show_limits = show.limits,
    limits = limits,
    n.breaks = n.breaks,
    na.value = na.value,
    oob = oob
  )
  .with_aesthetics(plot, "fill", aesthetics, before)
}

#' @rdname scale_fill_binned
#' @export
scale_fill_fermenter <- function(
  plot,
  palette = 1,
  type = "seq",
  direction = -1,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "fill"
) {
  before <- .scale_before(plot, aesthetics, "fill")
  plot <- .gg_binned_scale(
    plot,
    "fill",
    .brewer_scale_palette(palette, type, direction, "discrete"),
    name = name,
    breaks = breaks,
    labels = labels,
    show_limits = show.limits,
    limits = limits,
    n.breaks = n.breaks,
    na.value = na.value,
    oob = oob
  )
  .with_aesthetics(plot, "fill", aesthetics, before)
}

#' @rdname scale_fill_binned
#' @export
scale_fill_viridis_b <- function(
  plot,
  option = "viridis",
  direction = 1,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  n.breaks = NULL,
  na.value = "grey50",
  oob = NULL,
  show.limits = FALSE,
  aesthetics = "fill"
) {
  before <- .scale_before(plot, aesthetics, "fill")
  plot <- .gg_binned_scale(
    plot,
    "fill",
    .viridis_binned_pal(option, direction),
    name = name,
    breaks = breaks,
    labels = labels,
    show_limits = show.limits,
    limits = limits,
    n.breaks = n.breaks,
    na.value = na.value,
    oob = oob
  )
  .with_aesthetics(plot, "fill", aesthetics, before)
}

#' @rdname scale_fill_binned
#' @export
scale_colour_steps2 <- scale_color_steps2

#' @rdname scale_fill_binned
#' @export
scale_colour_stepsn <- scale_color_stepsn

#' @rdname scale_fill_binned
#' @export
scale_colour_fermenter <- scale_color_fermenter

#' @rdname scale_fill_binned
#' @export
scale_colour_viridis_b <- scale_color_viridis_b

# The shared engine behind the ggplot2-named binned colour scales: a binned
# scale with ggplot2's breaks (`style = "extended"`).
.gg_binned_scale <- function(
  plot,
  aesthetic,
  palette,
  name,
  breaks,
  labels,
  limits,
  n.breaks,
  na.value,
  oob,
  midpoint = NULL,
  show_limits = FALSE,
  call = rlang::caller_env()
) {
  .check_plot(plot)
  .check_continuous_limits(limits, "limits", numeric = TRUE, call = call)
  .check_binned_args(n.breaks, "extended", call = call)
  .check_show_limits(show_limits, call = call)
  .add_scale(
    plot,
    ScaleSpec(
      aesthetic = aesthetic,
      type = "binned",
      palette = palette,
      breaks = .scale_breaks_arg(breaks),
      labels = .scale_labels_arg(labels),
      domain = limits,
      style = "extended",
      n = n.breaks,
      na_value = na.value,
      midpoint = midpoint,
      name = .scale_name(name),
      show_limits = show_limits,
      oob = .check_oob(oob, call = call)
    )
  )
}

# A colour ramp whose `colours` sit at `values` (positions in [0, 1], one per
# colour, increasing; scale_*_stepsn(values =)), as 256 evenly spaced stops --
# the form every ramp consumer reads. NULL `values` keeps `colours` as given.
.positioned_ramp <- function(colours, values, call = rlang::caller_env()) {
  if (is.null(values)) {
    return(colours)
  }
  ok <- is.numeric(values) &&
    length(values) == length(colours) &&
    all(is.finite(values)) &&
    all(values >= 0 & values <= 1) &&
    !is.unsorted(values, strictly = TRUE)
  if (!ok) {
    cli::cli_abort(
      "{.arg values} must be increasing numbers in [0, 1], one per colour.",
      call = call
    )
  }
  # each output stop's position on the evenly spaced ramp through `colours`
  at <- stats::approx(
    values,
    seq(0, 1, length.out = length(colours)),
    xout = seq(0, 1, length.out = 256L),
    rule = 2
  )$y
  ramp <- .ramp_pal(colours, 1001L)
  ramp[round(at * 1000) + 1L]
}

# The palette of scale_*_viridis_b(): the viridis map, reversed for
# `direction = -1`.
.viridis_binned_pal <- function(option, direction, call = rlang::caller_env()) {
  if (
    !identical(as.numeric(direction), 1) &&
      !identical(as.numeric(direction), -1)
  ) {
    cli::cli_abort(
      "{.arg direction} must be {.val {1}} or {.val {-1}}.",
      call = call
    )
  }
  .viridis_pal(option, direction)
}

#' Binned position scales
#'
#' `scale_x_binned()` / `scale_y_binned()` cut a continuous position variable into
#' bins: axis ticks fall at the bin **boundaries** and each datum is drawn at its
#' bin **centre**. Breaks use the same classification as the binned colour scales
#' (`style`/`n`; `classInt` for jenks/fisher/… — a Suggest). Handy to summarise a
#' dense continuous axis, or to place `mark_bar()` on a binned continuous `x`.
#'
#' @param plot A [PlotSpec].
#' @param style Binning style: `"pretty"` (default), `"equal"`, `"quantile"`, or a
#'   `classInt` style.
#' @param n Target number of bins.
#' @param breaks Explicit bin boundaries (overrides `style`/`n`), [waiver()]
#'   (the default) to compute them, or `NULL` for no ticks, labels or grid
#'   lines. As in ggplot2, explicit breaks are framed by `range(data, breaks)`:
#'   every break is kept, and the outer bins run to the data's extremes beyond
#'   them. A function is given the data range and returns the breaks.
#' @param labels Explicit boundary labels, [waiver()] (the default) to format
#'   the boundaries, or `NULL` for no tick labels (the ticks stay).
#' @param name Axis title. The default, [waiver()], derives it from the
#'   encoding; `NULL` draws none.
#' @param guide The axis guide: [guide_axis()] to stagger, rotate or thin the
#'   labels, `"none"` for no labels or ticks, or `NULL` (default) for the plain
#'   axis. Same as `guides(x = )` / `guides(y = )`.
#' @param show.limits Also tick and label the outer edges of the first and
#'   last bins (the scale's limits: the rounded edges of computed bins, or
#'   `range(data, breaks)` around explicit `breaks`). `FALSE` (default) ticks only the
#'   inner boundaries, as ggplot2 does; the outer bins still extend to their
#'   edges. A limit that is itself one of the `breaks` keeps its tick.
#' @return The modified [PlotSpec].
#' @examples
#' vplot(mtcars) |> mark_point(x = wt, y = mpg) |> scale_x_binned(n = 6)
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg) |>
#'   scale_x_binned(n = 6, show.limits = TRUE)
#' @export
scale_x_binned <- function(
  plot,
  style = "pretty",
  n = 10,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  guide = NULL,
  show.limits = FALSE
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_x_binned"))
  }
  .binned_position_scale(
    plot,
    "x",
    style,
    n,
    breaks,
    labels,
    name,
    guide,
    show.limits
  )
}

#' @rdname scale_x_binned
#' @export
scale_y_binned <- function(
  plot,
  style = "pretty",
  n = 10,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  guide = NULL,
  show.limits = FALSE
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_y_binned"))
  }
  .binned_position_scale(
    plot,
    "y",
    style,
    n,
    breaks,
    labels,
    name,
    guide,
    show.limits
  )
}

.binned_position_scale <- function(
  plot,
  aesthetic,
  style,
  n,
  breaks,
  labels,
  name,
  guide = NULL,
  show_limits = FALSE,
  call = rlang::caller_env()
) {
  .check_plot(plot)
  .check_binned_args(n, style)
  .check_show_limits(show_limits, call = call)
  plot <- .add_scale(
    plot,
    ScaleSpec(
      aesthetic = aesthetic,
      type = "binned",
      breaks = .scale_breaks_arg(breaks),
      labels = .scale_labels_arg(labels),
      style = style,
      n = n,
      name = .scale_name(name),
      show_limits = show_limits
    )
  )
  .with_axis_guide(plot, aesthetic, guide)
}

.binned_scale <- function(
  plot,
  aesthetic,
  style,
  n,
  breaks,
  palette,
  labels,
  na_value,
  name,
  show_limits = FALSE,
  call = rlang::caller_env()
) {
  .check_plot(plot)
  .check_binned_args(n, style)
  .check_show_limits(show_limits, call = call)
  .add_scale(
    plot,
    ScaleSpec(
      aesthetic = aesthetic,
      type = "binned",
      palette = palette,
      breaks = .scale_breaks_arg(breaks),
      labels = .scale_labels_arg(labels),
      style = style,
      n = n,
      na_value = na_value,
      name = .scale_name(name),
      show_limits = show_limits
    )
  )
}
