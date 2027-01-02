#' @include classes.R
NULL

# --- living beside ggplot2 ----------------------------------------------------
#
# ggplot2 looks two kinds of constructor up *by name* from the plot's
# environment, i.e. along the search path: the default scale of each mapped
# aesthetic (`scale_colour_continuous()`, `scale_x_discrete()`, ...) and a guide
# given as a string (`guide = "legend"`, the default of every discrete scale).
# With vellumplot attached after ggplot2 that lookup finds vellumplot's
# constructor of the same name and calls it with no arguments, which breaks the
# ggplot. Each constructor ggplot2 can reach this way therefore starts with
# `if (.ggplot2_asks()) return(.ggplot2_own("<name>"))`: called from inside
# ggplot2's namespace, it hands back ggplot2's own scale or guide.

# Is the caller of the calling constructor ggplot2's own code?
.ggplot2_asks <- function(env = parent.frame(2)) {
  top <- topenv(env)
  isNamespace(top) && identical(getNamespaceName(top), c(name = "ggplot2"))
}

# ggplot2's constructor `name`, called with its defaults.
.ggplot2_own <- function(name) getExportedValue("ggplot2", name)()

#' A default marker for scale arguments
#'
#' `waiver()` is the default of every scale's `breaks` and `labels`: it asks
#' the scale to compute them. It differs from `NULL`, which hides them:
#' `labels = NULL` hides the labels (the ticks or keys stay), and
#' `breaks = NULL` the breaks (no ticks, labels or grid lines on an axis, no
#' legend for a legend scale), as in ggplot2. The object is the same as ggplot2's
#' `waiver()`, so code ported from ggplot2 that spells it out works unchanged.
#'
#' @return An empty object of class `"waiver"`.
#' @examples
#' # default labels, spelled out
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg) |>
#'   scale_x_continuous(labels = waiver())
#'
#' # no tick labels on y
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg) |>
#'   scale_y_continuous(labels = NULL)
#' @export
waiver <- function() structure(list(), class = "waiver")

.is_waiver <- function(x) inherits(x, "waiver")

#' Take a secondary axis's title from the primary axis
#'
#' `derive()` is the default `name` of [dup_axis()]: the secondary axis takes
#' the primary axis's title as it is drawn (from the scale's `name`, [labs()],
#' the mapped expression or the primary axis guide's `title`). Give it to
#' `sec_axis(name = )` for the same. The object is the same as ggplot2's
#' `derive()`.
#'
#' @return An empty object of class `"derived"`.
#' @seealso [sec_axis()]
#' @examples
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg) |>
#'   scale_y_continuous(
#'     name = "Miles per gallon",
#'     sec.axis = sec_axis(~ . * 0.425, name = derive())
#'   )
#' @export
derive <- function() structure(list(), class = "derived")

.is_derived <- function(x) inherits(x, "derived")

# A scale's `labels` argument as its spec stores it. `waiver()` (the default)
# is NULL there, "compute the labels"; `NULL` hides them, as in ggplot2, and is
# stored as FALSE so it survives serialization. Anything else
# is kept as given.
.scale_labels_arg <- function(labels) {
  if (.is_waiver(labels)) {
    return(NULL)
  }
  if (is.null(labels)) {
    return(FALSE)
  }
  labels
}

# A scale's `breaks` argument as its spec stores it, mirroring
# `.scale_labels_arg()`: `waiver()` (the default) is NULL there, "compute the
# breaks"; `NULL` hides them, as in ggplot2, and is stored as FALSE so it
# survives serialization. Anything else is kept as given.
.scale_breaks_arg <- function(breaks) {
  if (.is_waiver(breaks)) {
    return(NULL)
  }
  if (is.null(breaks)) {
    return(FALSE)
  }
  breaks
}

# Are a stored scale's breaks hidden (`breaks = NULL`)?
.breaks_hidden <- function(scalespec) {
  !is.null(scalespec) && isFALSE(scalespec@breaks)
}

# `scalespec` with hidden breaks put back to "compute", for the trainers: a
# scale with hidden breaks still trains its domain and mapping as usual, and
# only its ticks (`.train_axis()`) or legend (`.train_aes_scale()`) are
# dropped afterwards. It remembers that they are hidden, as its minor breaks
# then give way to no major break (`.drawn_majors()`).
.breaks_computed <- function(scalespec) {
  if (.breaks_hidden(scalespec)) {
    scalespec@breaks <- NULL
    scalespec@breaks_hidden <- TRUE
  }
  scalespec
}

# Is a scale's `labels` argument one of the markers (waiver(), NULL, or the
# stored hidden marker FALSE) rather than labels to check?
.labels_unset <- function(labels) {
  is.null(labels) || .is_waiver(labels) || isFALSE(labels)
}

# Are a stored scale's labels hidden (`labels = NULL`)?
.labels_hidden <- function(labels) isFALSE(labels)

# A scale's `name` as stored: the default `waiver()` leaves the title to the
# titles record (`.plot_titles()`), and `NULL` blanks it, as in ggplot2. A
# blank title is "", as `labs(x = NULL)` stores it.
.scale_name <- function(name) {
  if (.is_waiver(name)) {
    return(NULL)
  }
  name %||% ""
}

# Append a scale, replacing any existing scale for the same aesthetic
# (last-one-wins).
.add_scale <- function(plot, scale) {
  # A plotmath name or guide title is typeset, as in `labs()`.
  scale@name <- .math_label(scale@name, "name", call = rlang::caller_env())
  scale@guide <- .guide_from_string(scale@guide, call = rlang::caller_env())
  scale@guide <- .guide_math_title(scale@guide, call = rlang::caller_env())
  keep <- !vapply(
    plot@scales,
    function(s) identical(s@aesthetic, scale@aesthetic),
    logical(1)
  )
  # A guide set earlier with `guides()` survives a later scale declaration
  # that does not set its own (as ggplot2 keeps `guides()` apart from scales).
  if (!all(keep)) {
    old <- plot@scales[!keep]
    old <- old[[length(old)]]
    scale@guide <- scale@guide %||% old@guide
    scale@sec_guide <- scale@sec_guide %||% old@sec_guide
  }
  plot@scales <- c(plot@scales[keep], list(scale))
  # a scale linked to this aesthetic by another declaration
  # (`aesthetics = c("colour", "fill")`) is linked no longer: this one
  # replaces its partner
  for (i in seq_along(plot@scales)) {
    s <- plot@scales[[i]]
    if (
      scale@aesthetic %in%
        s@aesthetics &&
        !identical(s@aesthetics, scale@aesthetics)
    ) {
      plot@scales[[i]]@aesthetics <- NULL
    }
  }
  plot
}

# Set `drop` on the scale just declared for `aesthetic` (a discrete legend
# scale): `TRUE` (the default, as in ggplot2) drops factor levels no row uses
# from the legend and the palette, `FALSE` keeps every level.
.with_drop <- function(plot, aesthetic, drop, call = rlang::caller_env()) {
  if (!is.logical(drop) || length(drop) != 1L || is.na(drop)) {
    cli::cli_abort(
      "{.arg drop} must be {.code TRUE} or {.code FALSE}.",
      call = call
    )
  }
  if (isTRUE(drop)) {
    return(plot)
  }
  i <- which(vapply(
    plot@scales,
    function(s) identical(s@aesthetic, aesthetic),
    logical(1)
  ))
  if (length(i)) {
    i <- i[length(i)]
    sc <- plot@scales[[i]]
    sc@drop <- FALSE
    plot@scales[[i]] <- sc
  }
  plot
}

# The canonical names of a scale's `aesthetics` (`"colour"` is `"color"`).
.scale_aes_names <- function(aesthetics) {
  unique(sub("^colou?r$", "color", aesthetics))
}

# The plot a colour or fill scale constructor was given, kept when its
# `aesthetics` name more than its own aesthetic `own` (`.with_aesthetics()`
# then needs the scales the declaration replaced); NULL otherwise. `plot` is
# evaluated only then.
.scale_before <- function(plot, aesthetics, own) {
  if (!identical(.scale_aes_names(aesthetics), .scale_aes_names(own))) plot
}

# The colour or fill scale just declared for `own`, declared for each of
# `aesthetics` instead, as ggplot2's `aesthetics =` declares one scale for
# several aesthetics: `scale_colour_manual(aesthetics = c("colour", "fill"))`
# gives colour and fill the same palette, limits, breaks and title. `before`
# is the plot as the constructor got it (`.scale_before()`). When
# `aesthetics` leaves `own` out, `own` keeps the scale it had in `before`.
# A copy keeps the guide its own aesthetic was given (`guides(fill = )`)
# unless the declaration set one itself: a guide the declaration only
# carried over from `guides(colour = )` stays with colour.
.with_aesthetics <- function(
  plot,
  own,
  aesthetics,
  before = NULL,
  call = rlang::caller_env()
) {
  if (!is.character(aesthetics) || !length(aesthetics) || anyNA(aesthetics)) {
    cli::cli_abort(
      "{.arg aesthetics} must be a character vector of aesthetic names.",
      call = call
    )
  }
  aes <- .scale_aes_names(aesthetics)
  if (identical(aes, own)) {
    return(plot)
  }
  bad <- setdiff(aes, c("color", "fill"))
  if (length(bad)) {
    cli::cli_abort(
      c(
        "A colour scale cannot set {.val {bad}}.",
        i = "{.arg aesthetics} takes {.val colour} and {.val fill}."
      ),
      call = call
    )
  }
  last_for <- function(p, a) {
    i <- which(vapply(p@scales, function(s) identical(s@aesthetic, a), NA))
    if (length(i)) p@scales[[i[length(i)]]]
  }
  sc <- last_for(plot, own)
  old <- if (!is.null(before)) last_for(before, own)
  carried <- !is.null(old) &&
    identical(sc@guide, old@guide) &&
    identical(sc@sec_guide, old@sec_guide)
  out <- if (own %in% aes || is.null(before)) plot else before
  # the scales of one declaration train together, on the values of all the
  # aesthetics it sets (`.linked_channels()`)
  sc@aesthetics <- if (length(aes) > 1L) aes
  if (own %in% aes) {
    i <- which(vapply(out@scales, function(s) identical(s@aesthetic, own), NA))
    i <- i[length(i)]
    out@scales[[i]]@aesthetics <- sc@aesthetics
  }
  for (a in setdiff(aes, own)) {
    cp <- sc
    cp@aesthetic <- a
    if (carried) {
      cp@guide <- NULL
      cp@sec_guide <- NULL
    }
    out <- .add_scale(out, cp)
  }
  out
}

# Validate a continuous scale bound (`limits` or an output `range`). `NULL` means
# "derive from the data" and is always allowed. Otherwise it must be a length-2
# vector `c(min, max)`; `numeric = TRUE` additionally requires it to be numeric
# (for size/alpha/edge-width output ranges and their data limits, which are never
# dates). Without this, a malformed bound (a length-1 or length-3 vector) slips
# into the training code as `diff(rng)` / `is.finite(rng)` inside `if()`/`||` and
# aborts with a cryptic low-level message instead of a clear one.
.check_continuous_limits <- function(
  x,
  arg = "limits",
  numeric = FALSE,
  lower = NULL,
  upper = NULL,
  call = rlang::caller_env()
) {
  if (is.null(x)) {
    return(invisible(x))
  }
  if (length(x) != 2L) {
    cli::cli_abort(
      c(
        "{.arg {arg}} must be a length-2 vector {.code c(min, max)} or {.code NULL}.",
        i = "Got {length(x)} value{?s}."
      ),
      call = call
    )
  }
  if (numeric && !is.numeric(x)) {
    cli::cli_abort(
      c(
        "{.arg {arg}} must be numeric.",
        i = "Got {.obj_type_friendly {x}}."
      ),
      call = call
    )
  }
  # A non-finite entry in a numeric range/limit would make the `<`/`>` bound
  # checks below return NA (and abort with a cryptic base-R message); reject it
  # with a clear one instead.
  if (numeric && any(!is.finite(x))) {
    cli::cli_abort(
      c(
        "{.arg {arg}} must be finite.",
        i = "Got {.val {x}}."
      ),
      call = call
    )
  }
  # Output-range bounds (e.g. opacity in [0, 1], size/width non-negative): reject
  # a range outside the aesthetic's valid interval up front rather than emitting
  # silently invalid opacities/sizes.
  if (numeric && !is.null(lower) && any(x < lower)) {
    cli::cli_abort(
      "{.arg {arg}} must be >= {lower}; got {.val {x}}.",
      call = call
    )
  }
  if (numeric && !is.null(upper) && any(x > upper)) {
    cli::cli_abort(
      "{.arg {arg}} must be <= {upper}; got {.val {x}}.",
      call = call
    )
  }
  invisible(x)
}

# Validate the `limits` of a continuous position scale as ggplot2 does: a
# function of the trained range, or two numbers, either of which may be `NA`
# (taken from the data). Text or dates on a continuous axis would otherwise
# coerce to `NA` limits with only a base R coercion warning.
.check_position_limits <- function(limits, call = rlang::caller_env()) {
  if (is.function(limits)) {
    return(invisible(limits))
  }
  .check_continuous_limits(limits, "limits", call = call)
  if (!is.null(limits) && !is.numeric(limits) && !all(is.na(limits))) {
    cli::cli_abort(
      c(
        "{.arg limits} must be a numeric vector, a function or {.code NULL}.",
        i = "Got {.obj_type_friendly {limits}}."
      ),
      call = call
    )
  }
  invisible(limits)
}

# Normalise a `sec_axis()`/`dup_axis()` `transform` to a plain forward function
# mapping primary data values to secondary data values. Accepts a formula
# (`~ . * 2`), a function, or a `scales::transform_*()` object.
.as_sec_fun <- function(transform) {
  if (rlang::is_formula(transform) || is.function(transform)) {
    return(rlang::as_function(transform))
  }
  if (is.list(transform) && is.function(transform$transform)) {
    return(transform$transform)
  }
  cli::cli_abort(c(
    "{.arg transform} must be a formula, a function, or a {.fn scales::transform_*} object.",
    i = "For example {.code sec_axis(~ . * 1.8 + 32)} or {.code sec_axis(scales::transform_log10())}."
  ))
}

# How the serializer writes a secondary axis's `transform`: a formula as its
# text (`list(formula = "~. * 2")`), a scales transform object by the name
# `scales::as.transform()` rebuilds it from (`list(trans = "log10")` for
# `transform_log10()`, whose own name is "log-10") when the rebuilt one maps
# values alike (a `transform_pseudo_log(sigma = 2)` does not rebuild from its
# name), else NULL: an R function, which does not serialize.
.sec_source <- function(transform) {
  if (rlang::is_formula(transform)) {
    return(list(formula = paste(deparse(transform), collapse = " ")))
  }
  name <- if (is.list(transform)) transform$name
  if (!rlang::is_string(name) || !is.function(transform$transform)) {
    return(NULL)
  }
  probe <- c(-2, 0.25, 0.5, 1, 3, 10)
  want <- suppressWarnings(transform$transform(probe))
  for (cand in unique(c(name, gsub("-", "", name, fixed = TRUE)))) {
    rebuilt <- tryCatch(scales::as.transform(cand), error = function(e) NULL)
    if (
      !is.null(rebuilt) &&
        identical(rebuilt$name, name) &&
        isTRUE(all.equal(suppressWarnings(rebuilt$transform(probe)), want))
    ) {
      return(list(trans = cand))
    }
  }
  NULL
}

# Validate the `sec.axis =` argument of a position scale.
.check_sec_axis <- function(sec) {
  if (is.null(sec)) {
    return(NULL)
  }
  if (!S7::S7_inherits(sec, SecAxisSpec)) {
    cli::cli_abort(
      "{.arg sec.axis} must be created with {.fn sec_axis} or {.fn dup_axis}, or be {.code NULL}."
    )
  }
  sec
}

# Axis-expansion padding for a continuous position scale. `NULL` keeps the
# default 5% multiplicative pad. A numeric of length 1 or 2 is `c(mult, add)`:
# a proportion of the data range plus a constant in data units (either may be 0),
# applied to both ends -- so `expand = c(0, 0)` clamps the axis to the data.
.check_expand <- function(expand) {
  if (is.null(expand)) {
    return(NULL)
  }
  if (
    !is.numeric(expand) ||
      length(expand) < 1L ||
      length(expand) > 2L ||
      anyNA(expand) ||
      any(expand < 0)
  ) {
    cli::cli_abort(
      "{.arg expand} must be {.code NULL} or a non-negative numeric {.code c(mult, add)} (length 1 or 2)."
    )
  }
  as.numeric(expand)
}

# Resolve a continuous position scale's expansion to a padded domain. Reads the
# `expand` slot (c(mult, add)); falls back to the historic 5% multiplicative pad.
.expand_domain <- function(rng, scalespec) {
  e <- if (!is.null(scalespec)) scalespec@expand else NULL
  if (is.null(e)) {
    return(scales::expand_range(rng, mul = 0.05))
  }
  scales::expand_range(
    rng,
    mul = e[[1L]],
    add = if (length(e) >= 2L) e[[2L]] else 0
  )
}

# Shared builder for colour/fill scales.
.colour_scale <- function(
  plot,
  aesthetic,
  type,
  palette,
  breaks,
  labels,
  name,
  midpoint = NULL,
  domain = NULL,
  oob = NULL,
  na.value = NULL
) {
  .check_plot(plot)
  .add_scale(
    plot,
    ScaleSpec(
      aesthetic = aesthetic,
      type = type,
      palette = palette,
      breaks = .scale_breaks_arg(breaks),
      labels = .scale_labels_arg(labels),
      name = .scale_name(name),
      midpoint = midpoint,
      domain = domain,
      na_value = na.value,
      oob = oob
    )
  )
}

# Shared builder for the named continuous colour scales (gradient, gradient2,
# gradientn, viridis_c, distiller): validates `limits` and `oob`.
.continuous_colour_scale <- function(
  plot,
  aesthetic,
  palette,
  name,
  breaks,
  labels,
  limits,
  na.value,
  oob,
  midpoint = NULL,
  call = rlang::caller_env()
) {
  .check_plot(plot)
  .check_continuous_limits(limits, "limits", numeric = TRUE, call = call)
  .add_scale(
    plot,
    ScaleSpec(
      aesthetic = aesthetic,
      type = "continuous",
      palette = palette,
      breaks = .scale_breaks_arg(breaks),
      labels = .scale_labels_arg(labels),
      name = .scale_name(name),
      midpoint = midpoint,
      domain = limits,
      na_value = na.value,
      oob = .check_oob(oob, call = call)
    )
  )
}

#' Position scales
#'
#' Declare a position scale to override the trained default. `scale_x_continuous()`
#' / `scale_y_continuous()` handle numeric (and date/time) axes;
#' `scale_x_discrete()` / `scale_y_discrete()` handle categorical (band) axes and
#' let you set the level order via `limits`. A numeric column on an axis with a
#' discrete scale is drawn as categories (one band per value, in numeric
#' order), so `scale_x_discrete(limits = c("4", "6"))` on a numeric `cyl` shows
#' just those two bands, and a labelling function gets the values as numbers.
#' This needs every layer on the axis to draw categories (points, bars, lines,
#' areas, boxplots, ...): a layer that reads the column as numbers (a
#' histogram's or a smooth's `x`) or draws its own geometry from it (a
#' polygon) keeps the whole axis continuous.
#'
#' Continuous position scales differ from ggplot2 in a few places:
#' descending `limits` reverse the axis, rows
#' dropped for a missing other position do not train the axis, `oob` squishes
#' data values but not bar edges, and a box plot box or histogram end bin
#' that reaches past a limit is kept; see [Differences from ggplot2](https://r-vellum.github.io/vellumplot/articles/ggplot2-differences.html).
#'
#' @param plot A [PlotSpec].
#' @param limits For continuous scales a numeric length-2 domain `c(min, max)`
#'   (an `NA` end is taken from the data), or a function that takes the
#'   trained range and returns new limits, as in ggplot2;
#'   for discrete scales a vector of levels, matched as text (sets order / subset;
#'   rows whose level is not listed are removed with a warning, before the
#'   other scales are trained; a line or area keeps such a row as a gap), or a
#'   function that takes the trained levels and returns those to show, such as
#'   `rev`, as in ggplot2 (a missing value reaches it as a last `NA` level).
#'   `NULL` trains from the data.
#' @param transform Transformation: `"identity"` (default), `"log10"`, `"sqrt"`,
#'   `"symlog"` (symmetric log --- linear through zero, logarithmic in the tails,
#'   so signed data and zero/negatives read on one axis), `"reverse"`, any
#'   other transform name scales knows (`"exp"`, `"reciprocal"`, `"log2"`,
#'   `"pseudo_log"`, ...), or a [scales::transform_log10()]-style transform
#'   object.
#' @param trans Deprecated: use `transform` instead, as
#'   in ggplot2 3.5 and later.
#' @param breaks,labels Explicit break positions (data units) and their labels.
#'   `breaks = waiver()` (the default) computes the breaks and `breaks = NULL`
#'   hides them: no ticks, labels or grid lines. As in ggplot2, the breaks
#'   span the padded axis range (see `expand`), so a break can fall in the
#'   padding beyond the data; pass `breaks` to choose them yourself. `breaks`
#'   may also be a function, such as [scales::breaks_width()], given the axis
#'   limits in data units (padding included) that returns the breaks, as in
#'   ggplot2. Named `breaks` with no `labels` label their ticks by the names,
#'   as in ggplot2, on this and every other continuous, binned or date
#'   scale, axis or legend. `labels = waiver()`
#'   (the default) computes the labels and `labels = NULL` hides them, keeping
#'   the ticks, as in ggplot2. Otherwise `labels` is a character vector (one
#'   per break) or a labelling function such as [scales::label_percent()],
#'   which is given the break values and returns one label each. On a
#'   discrete scale `breaks` is the levels that get a tick (or a function
#'   given the levels that returns them), and `labels` a
#'   character vector (one per break, or named by level) or a function of the
#'   levels. Labels given as plotmath (an [expression()], or a function
#'   returning one, such as [scales::label_math()]) are typeset as math. The
#'   default labels are plain numbers without a thousands separator ("2010");
#'   only when the largest break is 1e15 or more, or below 1e-6, do they
#'   switch to scientific notation ("1e+20"). That is vellumplot's choice:
#'   ggplot2 formats with [format()], which turns scientific far sooner. A
#'   log10 axis labels as ggplot2's does, with [format()]: plain digits while
#'   they are no wider than scientific notation ("1", "10", "100"), else
#'   "1e+03", "1e+04".
#' @param name Axis title. The default, [waiver()], derives it from the
#'   encoding; `NULL` draws none. ggplot2
#'   takes the title first, so a continuous scale given one string or an
#'   [expression()] in place of `limits` (and no `name`) reads it as the
#'   title: `scale_y_continuous("Weight")` works as in ggplot2. A discrete
#'   scale reads it as its one level; write `name = ` there.
#' @param expand Axis padding beyond the data. `NULL` (default) keeps the usual
#'   5% breathing room; a numeric `c(mult, add)` sets a proportion of the range
#'   plus a constant (either may be `0`), applied to both ends. Both act in the
#'   scale's *transformed* space, so on a `transform = "log10"` axis `add` is in log
#'   units (matching how the axis is drawn). Use `expand = c(0, 0)` to clamp the
#'   axis exactly to the data (e.g. a bar chart's baseline), or `expand = c(0.1,
#'   0)` for a wider margin.
#' @param sec.axis A secondary axis from [sec_axis()] / [dup_axis()], drawn on
#'   the opposite edge, or `NULL` for none. Cartesian plots only; on a
#'   discrete scale it is a duplicate of the primary axis (see [sec_axis()]
#'   for the current limitations).
#' @param oob What to do with values outside `limits`, as in
#'   [scales::oob_censor()] and friends: `"censor"` drops them (they become
#'   `NA` and are not drawn, with a "Removed n rows" warning), `"squish"`
#'   moves them onto the nearest limit, `"keep"` draws them where they fall,
#'   clipped by the panel. A function `function(x, range)` such as
#'   [scales::oob_squish_any()] also works. `NULL` (default) is `"censor"` on
#'   a position axis, as in ggplot2: a row outside the limits is removed
#'   before the layer's statistic (a boxplot or a smooth summarises the rows
#'   inside them), a line breaks there, and a bar that its stat or a stack
#'   carries past the limits, or whose baseline is outside them, is left
#'   out, with a second warning. A rule outside the limits is removed too.
#'   What a stat computes for a line, an area or a contour, a histogram's end
#'   bins and an abline are not censored; the panel clips them. To zoom
#'   without removing anything use
#'   `coord_cartesian(xlim =, ylim =)`. Infinite values are never out of
#'   bounds: `x = Inf` sits on the panel edge.
#' @param drop For discrete scales, drop factor levels that do not occur in
#'   the data (default `TRUE`, as in ggplot2). `limits` overrides it.
#' @param guide The axis guide: [guide_axis()] to stagger, rotate or thin the
#'   labels (or the string `"axis"`), `"none"` for no labels or ticks, or `NULL`
#'   (default) for the plain axis. Same as `guides(x = )` / `guides(y = )`.
#' @param minor_breaks Where the minor gridlines (and the minor ticks of
#'   `guide_axis(minor.ticks = TRUE)`) go, as in ggplot2: [waiver()] (the
#'   default) puts one midway between each pair of breaks, `NULL` draws
#'   none, a numeric vector places them at those values (data units), and a
#'   function is given the axis limits (in data units, padding included) and
#'   returns them; a function of two arguments is also given the breaks. A
#'   minor break outside the axis or on a break is not drawn.
#' @return The modified [PlotSpec].
#' @examples
#' vplot(mtcars) |> mark_point(x = wt, y = mpg) |> scale_x_continuous(limits = c(0, 6))
#' vplot(mtcars) |> mark_point(x = wt, y = mpg) |> scale_y_continuous(transform = "sqrt")
#' @export
scale_x_continuous <- function(
  plot,
  limits = NULL,
  transform = "identity",
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  expand = NULL,
  sec.axis = NULL,
  oob = NULL,
  guide = NULL,
  minor_breaks = waiver(),
  trans = lifecycle::deprecated()
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_x_continuous"))
  }
  if (lifecycle::is_present(trans)) {
    lifecycle::deprecate_soft(
      "0.32.0",
      "scale_x_continuous(trans)",
      "scale_x_continuous(transform)"
    )
    transform <- trans
  }
  plot <- .continuous_position_scale(
    plot,
    "x",
    limits,
    transform,
    breaks,
    labels,
    name,
    expand,
    sec.axis,
    oob,
    minor_breaks = minor_breaks
  )
  .with_axis_guide(plot, "x", guide)
}

#' @rdname scale_x_continuous
#' @export
scale_y_continuous <- function(
  plot,
  limits = NULL,
  transform = "identity",
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  expand = NULL,
  sec.axis = NULL,
  oob = NULL,
  guide = NULL,
  minor_breaks = waiver(),
  trans = lifecycle::deprecated()
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_y_continuous"))
  }
  if (lifecycle::is_present(trans)) {
    lifecycle::deprecate_soft(
      "0.32.0",
      "scale_y_continuous(trans)",
      "scale_y_continuous(transform)"
    )
    transform <- trans
  }
  plot <- .continuous_position_scale(
    plot,
    "y",
    limits,
    transform,
    breaks,
    labels,
    name,
    expand,
    sec.axis,
    oob,
    minor_breaks = minor_breaks
  )
  .with_axis_guide(plot, "y", guide)
}

#' @rdname scale_x_continuous
#' @description
#' `scale_x_log10()`, `scale_x_sqrt()` and `scale_x_reverse()` (and their `y`
#' forms) are shortcuts for `scale_x_continuous(transform = "log10")` and so on,
#' as in ggplot2; `...` takes the other arguments of `scale_x_continuous()`.
#' @param ... For the transform shortcuts, further arguments to
#'   `scale_x_continuous()` / `scale_y_continuous()` (not `transform`).
#' @export
scale_x_log10 <- function(plot, ...) {
  scale_x_continuous(plot, ..., transform = "log10")
}

#' @rdname scale_x_continuous
#' @export
scale_x_sqrt <- function(plot, ...) {
  scale_x_continuous(plot, ..., transform = "sqrt")
}

#' @rdname scale_x_continuous
#' @export
scale_x_reverse <- function(plot, ...) {
  scale_x_continuous(plot, ..., transform = "reverse")
}

#' @rdname scale_x_continuous
#' @export
scale_y_log10 <- function(plot, ...) {
  scale_y_continuous(plot, ..., transform = "log10")
}

#' @rdname scale_x_continuous
#' @export
scale_y_sqrt <- function(plot, ...) {
  scale_y_continuous(plot, ..., transform = "sqrt")
}

#' @rdname scale_x_continuous
#' @export
scale_y_reverse <- function(plot, ...) {
  scale_y_continuous(plot, ..., transform = "reverse")
}

# Shared body of scale_x_continuous() / scale_y_continuous() (identical but for
# the aesthetic).
.continuous_position_scale <- function(
  plot,
  aesthetic,
  limits,
  trans,
  breaks,
  labels,
  name,
  expand,
  sec.axis,
  oob = NULL,
  minor_breaks = waiver(),
  call = rlang::caller_env()
) {
  .check_plot(plot)
  moved <- .name_given_first(limits, name)
  limits <- moved$limits
  name <- moved$name
  .check_position_limits(limits, call = call)
  .check_minor_breaks(minor_breaks, call = call)
  .add_scale(
    plot,
    ScaleSpec(
      aesthetic = aesthetic,
      type = "continuous",
      domain = limits,
      trans = trans,
      breaks = .scale_breaks_arg(breaks),
      labels = .scale_labels_arg(labels),
      name = .scale_name(name),
      expand = .check_expand(expand),
      sec_axis = .check_sec_axis(sec.axis),
      oob = .check_oob(oob),
      minor_breaks = .scale_breaks_arg(minor_breaks)
    )
  )
}

# Check a position scale's `minor_breaks`: `waiver()`, NULL, a vector of
# values or a function, as ggplot2 takes them; a lone NA is refused as
# ggplot2 refuses it.
.check_minor_breaks <- function(minor_breaks, call = rlang::caller_env()) {
  if (identical(minor_breaks, NA)) {
    cli::cli_abort(
      "Invalid {.arg minor_breaks}. Use {.code NULL}, not {.code NA}.",
      call = call
    )
  }
  ok <- .is_waiver(minor_breaks) ||
    is.null(minor_breaks) ||
    is.function(minor_breaks) ||
    is.numeric(minor_breaks) ||
    inherits(minor_breaks, c("Date", "POSIXct", "difftime"))
  if (!ok) {
    cli::cli_abort(
      "{.arg minor_breaks} must be {.code waiver()}, {.code NULL}, a vector of values or a function, not {.obj_type_friendly {minor_breaks}}.",
      call = call
    )
  }
  invisible(minor_breaks)
}

# ggplot2's position scales take the axis title as their first argument, so
# ported code writes `scale_y_continuous("Weight")`; here the first argument
# after the plot is `limits`. A continuous or date scale's limits are never
# one string or an expression, so such a value given as `limits`, with no
# `name`, is the title. A discrete scale's limits can be one string, so it
# does not get this reading.
.name_given_first <- function(limits, name) {
  is_title <- (is.character(limits) &&
    length(limits) == 1L &&
    !is.na(limits)) ||
    is.expression(limits)
  if (is_title && .is_waiver(name)) {
    return(list(limits = NULL, name = limits))
  }
  list(limits = limits, name = name)
}

# ggplot2's colour scales take the legend title first too, so ported code
# writes `scale_colour_continuous("Horsepower")`; here the first argument
# after the plot is a palette, colours or a viridis option. One string (or an
# expression) given there by position, not as `arg = ` (a partial name such
# as `lo = ` counts as named, as R matches it), that `is_valid()` cannot read
# as one, with no `name` and no further argument by position, is the title,
# and the first argument takes its `default`. With a second positional
# argument (`scale_colour_gradient(p, "notacolour", "red")`) the string is
# read as the colour it stands in place of, and validated as one.
.title_given_first <- function(x, name, is_valid, default) {
  arg <- deparse(substitute(x))
  call <- sys.call(-1L)
  formal_names <- setdiff(names(formals(sys.function(-1L))), "...")
  given <- names(call)[-1L] %||% rep("", length(call) - 1L)
  explicit <- formal_names[pmatch(
    given[nzchar(given)],
    formal_names,
    duplicates.ok = TRUE
  )]
  named <- arg %in% explicit
  # the formals the positional arguments fill, in order
  by_position <- setdiff(formal_names, explicit)[seq_len(sum(!nzchar(given)))]
  at <- match(arg, by_position)
  more <- !is.na(at) && at < length(by_position)
  lone <- (is.character(x) && length(x) == 1L && !is.na(x)) ||
    is.expression(x)
  if (
    !named &&
      !more &&
      lone &&
      .is_waiver(name) &&
      (is.expression(x) || !is_valid(x))
  ) {
    return(list(x = default, name = x))
  }
  list(x = x, name = name)
}

# Abort unless each of `cols` (named by the argument it came from) is one
# colour.
.check_colour_args <- function(cols, call = rlang::caller_env()) {
  for (arg in names(cols)) {
    x <- cols[[arg]]
    if (length(x) != 1L || is.na(x) || !.are_colours(x)) {
      cli::cli_abort(
        "{.arg {arg}} must be one colour, not {.val {x}}.",
        call = call
      )
    }
  }
  invisible()
}

# Can `x` be a continuous colour scale's `palette`: an hcl.colors() or
# ColorBrewer name, or colours?
.is_continuous_palette <- function(x) {
  .is_hcl_pal(x) || .is_viridis_pal(x) || .is_brewer_pal(x) || .are_colours(x)
}

# ggplot2's viridis options: the letters A to H and their names.
.VIRIDIS_OPTIONS <- c(
  letters[1:8],
  "magma",
  "inferno",
  "plasma",
  "viridis",
  "cividis",
  "rocket",
  "mako",
  "turbo"
)

# Shared body of scale_x_discrete() / scale_y_discrete().
.discrete_position_scale <- function(
  plot,
  aesthetic,
  limits,
  name,
  breaks,
  labels,
  drop,
  sec.axis = NULL
) {
  .check_plot(plot)
  if (!is.logical(drop) || length(drop) != 1L || is.na(drop)) {
    cli::cli_abort("{.arg drop} must be {.code TRUE} or {.code FALSE}.")
  }
  # Levels are matched as text, so `limits = c(4, 6)` (or a factor) names the
  # levels "4" and "6".
  if (!is.null(limits) && !is.function(limits)) {
    limits <- as.character(limits)
  }
  if (
    !.labels_unset(labels) &&
      !is.function(labels) &&
      !.is_label_vector(labels)
  ) {
    cli::cli_abort(
      "{.arg labels} must be a character vector, a list of labels, an expression, a function, or {.code NULL}."
    )
  }
  .add_scale(
    plot,
    ScaleSpec(
      aesthetic = aesthetic,
      type = "discrete",
      domain = limits,
      name = .scale_name(name),
      breaks = .scale_breaks_arg(breaks),
      labels = .scale_labels_arg(labels),
      drop = drop,
      sec_axis = .check_sec_axis(sec.axis)
    )
  )
}

# Check a scale's `oob` argument: NULL, one of the handler names, or a
# `function(x, range)`. scales' own handlers are stored by name, so a spec that
# uses them still serializes.
.check_oob <- function(oob, call = rlang::caller_env()) {
  if (is.null(oob)) {
    return(NULL)
  }
  if (is.function(oob)) {
    known <- list(
      censor = scales::oob_censor,
      squish = scales::oob_squish,
      keep = scales::oob_keep
    )
    for (nm in names(known)) {
      if (identical(oob, known[[nm]])) {
        return(nm)
      }
    }
    return(oob)
  }
  if (!is.character(oob) || length(oob) != 1L) {
    cli::cli_abort(
      "{.arg oob} must be {.val censor}, {.val squish}, {.val keep}, or a function.",
      call = call
    )
  }
  rlang::arg_match0(oob, c("censor", "squish", "keep"), "oob", call)
}

# Logical per row of `data`: does a position scale's `oob` (censor by
# default, as in ggplot2) map one of `layer`'s continuous position
# channels outside its numeric limits to NA (`.position_oob()`)? Such rows are
# removed before the stat, as ggplot2 censors before it computes its stats,
# and counted into the "Removed n rows" warning, as for missing positions
# (see `.missing_position_rows()`). This is the one rule for every layer
# whose stat reads its rows (a histogram's bins, a boxplot, a density, a
# smooth: they summarise the rows inside the limits only, and a bin stat lays
# its bins over them), for the marks that draw one element per row,
# and for a raster's cells.
# A path under the identity stat keeps the row instead, as a gap: its scale
# maps it to NA (`.oob_wrap()`) and it is counted as not shown
# (`.unshown_position_rows()`).
#
# A discrete position scale with explicit `limits` drops the rows whose value
# is not one of them (a missing value included) the same way, whatever its
# `oob`: they have no place on the axis, and removing them before the stat
# keeps them out of the other scales' ranges too (ggplot2 still
# trains the other scales on them). Only on the marks that draw rows: a path
# keeps such a row as a gap (`.discrete_gap_rows()`).
.censored_position_rows <- function(spec, layer, data) {
  n <- nrow(data)
  out <- rep(FALSE, n)
  draws_rows <- identical(.mark_na(layer@mark), "remove")
  censors <- draws_rows ||
    identical(layer@mark, "raster") ||
    !identical(layer@stat, "identity")
  if (!n || !censors) {
    return(out)
  }
  if (draws_rows) {
    out <- .outside_discrete_rows(spec, layer, data)
  }
  for (axis in names(.DIAG_POS_CHANNELS)) {
    sc <- .scale_for(spec, axis)
    if (is.null(sc) || .has_discrete_limits(sc)) {
      next
    }
    chans <- intersect(.DIAG_POS_CHANNELS[[axis]], names(layer@encoding))
    for (nm in chans) {
      ch <- layer@encoding[[nm]]
      if (isTRUE(ch@after)) {
        next
      }
      v <- .eval_mapping(ch@expr, data)
      if (length(v) == n && .is_continuous_position(v)) {
        out <- out | .position_oob(sc, v)$gone
      }
    }
  }
  out
}

# Per value of `v` (a continuous position on the axis of scale `sc`): `out`,
# outside the scale's numeric limits, and what its `oob` handler
# (`.pos_oob_fun()`, censor by default as in ggplot2) makes of it:
# `gone` (censored to `NA`) or `shown` (moved onto a limit). Compared in the
# space the stats compute in (`.stat_limits()`), where an `NA` end of the
# limits is open on its own side of the transformed axis, as ggplot2 fills
# it: on a reversed axis `limits = c(40, NA)` bounds only the values
# above 40. A value the transform cannot map is not out of bounds (it is
# reported as such), nor one within 1e-9 of the limits' range of a limit
# (no tolerance for a range of 0).
# All `FALSE` when the scale has no numeric limits.
.position_oob <- function(sc, v) {
  none <- rep(FALSE, length(v))
  tr <- .scale_stat_trans(sc)
  lims <- .stat_limits(sc, tr)
  if (is.null(lims)) {
    return(list(out = none, shown = none, gone = none))
  }
  tv <- as.numeric(v)
  if (!is.null(tr)) {
    tv <- suppressWarnings(tr$transform(tv))
  }
  # a value past a limit by floating-point roundoff (a bin centre computed
  # from the limits) is on it: within 1e-9 of the limits' range, an open end
  # filled from the values as the training fills it (`.fill_limits()`)
  filled <- lims
  if (anyNA(filled)) {
    fin <- tv[is.finite(tv)]
    filled[is.na(filled)] <- if (length(fin)) range(fin)[is.na(filled)] else NA
  }
  span <- abs(diff(filled))
  tol <- if (is.finite(span)) 1e-9 * span else 0
  lims[is.na(lims)] <- c(-Inf, Inf)[is.na(lims)]
  rng <- sort(lims)
  out <- is.finite(tv) & (tv < rng[1] - tol | tv > rng[2] + tol)
  if (!any(out)) {
    return(list(out = out, shown = none, gone = none))
  }
  ov <- suppressWarnings(as.numeric(.pos_oob_fun(sc)(tv, range = rng)))
  list(
    out = out,
    shown = out & is.finite(ov) & ov >= rng[1] & ov <= rng[2],
    gone = out & !is.finite(ov)
  )
}

# Logical per row of `data`: is a position of `layer` on a discrete axis
# with explicit `limits` not one of them (`.has_discrete_limits()`)? A
# discrete value, or a number drawn as one (`.discrete_position_channels()`),
# counts; a date or a number the layer's stat reads does not.
.outside_discrete_rows <- function(spec, layer, data) {
  n <- nrow(data)
  out <- rep(FALSE, n)
  if (!n) {
    return(out)
  }
  as_disc <- .discrete_position_channels(spec, layer)
  for (axis in names(.DIAG_POS_CHANNELS)) {
    sc <- .scale_for(spec, axis)
    if (!.has_discrete_limits(sc)) {
      next
    }
    chans <- intersect(.DIAG_POS_CHANNELS[[axis]], names(layer@encoding))
    for (nm in chans) {
      ch <- layer@encoding[[nm]]
      if (isTRUE(ch@after)) {
        next
      }
      v <- .eval_mapping(ch@expr, data)
      if (
        length(v) == n &&
          (!.is_continuous_position(v) || (is.numeric(v) && nm %in% as_disc))
      ) {
        out <- out | .outside_discrete_limits(sc, v)
      }
    }
  }
  out
}

# Logical per row of `data`: a path (line, step, area, ribbon; identity stat)
# row outside a discrete axis's explicit `limits` (`.outside_discrete_rows()`).
# The path keeps the row as a gap, so it breaks there instead of joining its
# neighbours across it, and the row trains no scale; it counts into the
# "Removed n rows" warning, as on the marks that draw rows.
.discrete_gap_rows <- function(spec, layer, data) {
  if (!.path_drops_discrete(layer)) {
    return(rep(FALSE, nrow(data)))
  }
  .outside_discrete_rows(spec, layer, data)
}

# Is `layer` a path (identity stat) that keeps a row outside a discrete axis's
# limits as a gap (`.discrete_gap_rows()`)?
.path_drops_discrete <- function(layer) {
  identical(layer@stat, "identity") &&
    identical(.mark_na(layer@mark), "gap")
}

# `L` (a resolved layer) with every position of the rows `rows` missing, so a
# path breaks there and the rows train no scale. The positions along axis
# `keep` ("x" or "y"), when given, stay.
.blank_positions <- function(L, rows, keep = NULL) {
  n <- length(rows)
  chans <- unlist(.DIAG_POS_CHANNELS[setdiff(names(.DIAG_POS_CHANNELS), keep)])
  for (nm in intersect(chans, names(L$values))) {
    v <- L$values[[nm]]
    if (length(v) == n) {
      v[rows] <- NA
      L$values[[nm]] <- v
    }
  }
  L
}

# The position channels of `layer` whose numbers are drawn as categories: on
# an axis whose numbers are categories (`.discrete_numeric_axis()`), a numeric
# column is a set of levels (ordered numerically), not a continuous range.
.discrete_position_channels <- function(spec, layer) {
  out <- character(0)
  for (axis in names(.DIAG_POS_CHANNELS)) {
    if (.discrete_numeric_axis(spec, axis)) {
      out <- c(out, .layer_axis_channels(layer, axis))
    }
  }
  out
}

# The per-row data channels (not `after_stat()`) `layer` maps on `axis`.
.layer_axis_channels <- function(layer, axis) {
  chans <- intersect(.DIAG_POS_CHANNELS[[axis]], names(layer@encoding))
  chans[
    !vapply(
      chans,
      function(nm) isTRUE(layer@encoding[[nm]]@after),
      logical(1)
    )
  ]
}

# Are the numbers on position `axis` drawn as categories? Only under an
# explicit discrete scale (`scale_x_discrete()`), and only when every layer
# mapping the axis can draw categories: a mark that draws rows or paths
# (the mark registry's `na` policy) whose stat does not read the channel
# as numbers. The axis is shared, so one layer that needs numbers (a
# histogram's or a smooth's `x`, a polygon's vertices) keeps the whole axis
# continuous, as before.
.discrete_numeric_axis <- function(spec, axis) {
  sc <- .scale_for(spec, axis)
  if (is.null(sc) || !identical(sc@type, "discrete")) {
    return(FALSE)
  }
  for (layer in spec@layers) {
    chans <- .layer_axis_channels(layer, axis)
    if (!length(chans)) {
      next
    }
    if (
      is.null(.mark_na(layer@mark)) ||
        any(chans %in% .stat_spec(layer@stat)$finite)
    ) {
      return(FALSE)
    }
  }
  TRUE
}

# What `.resolve_layer()` needs to know about the plot `spec` that `layer`
# sits in: `discrete_pos`, the position channels whose numbers it evaluates as
# categories (`.discrete_position_channels()`). Every caller passes it, so a
# layer resolves the same way wherever it is resolved.
.resolve_ctx <- function(spec, layer) {
  chans <- .discrete_position_channels(spec, layer)
  list(discrete_pos = if (length(chans)) chans)
}

# Does position scale `sc` restrict a discrete axis to explicit `limits`?
.has_discrete_limits <- function(sc) {
  !is.null(sc) &&
    identical(sc@type, "discrete") &&
    is.character(sc@domain) &&
    length(sc@domain) > 0L
}

# Per value of `v`: not one of the discrete scale's `limits` (a missing value
# never is), so not drawn.
.outside_discrete_limits <- function(sc, v) {
  !(as.character(v) %in% sc@domain)
}

# Logical per row of `data`: is a continuous position of `layer` kept but not
# shown, because its axis transform cannot map it (a log axis at <= 0), or a
# scale's `oob` maps it outside the limits to NA on a mark that keeps the row
# (a path's censored gap)? These rows stay in the data, so the drawing is
# unchanged, but they count into the "Removed n rows" warning, as
# `spec_diagnose()` counts them (`.layer_drop_reasons()`, whose tests this
# repeats). A row outside the limits under `oob = "keep"` is drawn
# where it falls and the panel clips it; the limits are expanded, so it
# often still shows, and it does not warn, as in ggplot2's `oob_keep`.
# Under the identity stat only on the marks that draw rows
# (those with an `na` policy in the mark registry; layout and graph marks compute their
# own positions). A stat layer (a histogram, density or smooth on a log axis)
# counts its input rows the same way, as `spec_diagnose()` does; the
# rows its stat leaves out itself (a non-finite value, which it warns about,
# or a group too small to summarise) are taken out again after the stat
# (`.resolve_panels()`), so no row counts in two warnings.
.unshown_position_rows <- function(spec, layer, data) {
  n <- nrow(data)
  out <- rep(FALSE, n)
  if (
    !n ||
      (identical(layer@stat, "identity") &&
        is.null(.mark_na(layer@mark)))
  ) {
    return(out)
  }
  is_num <- function(v) is.numeric(v) || inherits(v, c("Date", "POSIXt"))
  for (axis in names(.DIAG_POS_CHANNELS)) {
    sc <- .scale_for(spec, axis)
    chans <- intersect(.DIAG_POS_CHANNELS[[axis]], names(layer@encoding))
    if (is.null(sc) || !length(chans)) {
      next
    }
    is_time_scale <- sc@type %in% c("date", "datetime", "time")
    tr <- if (is_time_scale) NULL else .resolve_trans(sc)
    for (nm in chans) {
      ch <- layer@encoding[[nm]]
      if (isTRUE(ch@after)) {
        next
      }
      v <- .eval_mapping(ch@expr, data)
      if (length(v) != n || !is_num(v)) {
        next
      }
      num <- as.numeric(v)
      if (!is.null(tr) && !inherits(v, c("Date", "POSIXt"))) {
        tv <- suppressWarnings(tr$transform(num))
        out <- out | (is.finite(num) & !is.finite(tv))
      }
      out <- out | .position_oob(sc, v)$gone
    }
  }
  out
}

#' Secondary axes
#'
#' Add a secondary axis to a position scale: a second set of ticks and
#' labels on the opposite edge (top for `x`, right for `y`), computed as a 1:1
#' monotonic transform of the primary axis. Pass the result to the `sec.axis`
#' argument of [scale_x_continuous()] / [scale_y_continuous()], the discrete
#' scales ([scale_x_discrete()]) or the date and time scales
#' ([scale_x_date()], [scale_x_datetime()], [scale_x_time()]). This is a
#' labelling convenience (unit conversions, count/proportion dual readouts,
#' duplicating an axis on a wide plot) --- **not** an independent second axis with
#' its own data.
#'
#' `sec_axis()` maps the primary axis through `transform`; `dup_axis()` is the
#' identity special case (a plain duplicate) with tidy defaults.
#'
#' A secondary axis takes its own guide, as in ggplot2: [guide_axis()] (angle,
#' `n.dodge`, `check.overlap`, `minor.ticks`, `cap`, `title`) or `"none"`, given
#' with `guides(x.sec = , y.sec = )` or with `sec_axis(guide = )`; the first
#' wins. Without one, `dup_axis()` copies its scale's own guide
#' (`scale_x_continuous(guide = )`, not `guides(x = )`, as ggplot2's
#' `derive()`) and `sec_axis()` draws the plain axis. A guide given with
#' `guides(x.sec = )` on a scale with no `sec.axis` duplicates the primary
#' axis, without a title, as in ggplot2.
#'
#' `dup_axis()` repeats the primary axis's title by default ([derive()]), as
#' in ggplot2; `dup_axis(name = NULL)` draws the secondary axis without one.
#'
#' On a discrete scale the secondary axis duplicates the primary one, as in
#' ggplot2: its `transform` must be the identity, its `breaks` name levels and
#' its `labels` (one per break, or a function of the levels) relabel them. On
#' a date or time scale `transform` maps dates to dates (`~ . + 365`, which
#' sees `Date`, `POSIXct` or `hms` values), `breaks` are dates and a labelling
#' function gets the break dates.
#'
#' @section Limitations (current version):
#' Secondary axes are supported only under the default Cartesian coordinate
#' system. With free [facet_grid()] scales each
#' row (column) draws its own secondary axis on the outer edge, as in
#' ggplot2. Combining `sec.axis` with [coord_flip()] / [coord_polar()] /
#' [coord_trans()], with free [facet_wrap()] scales, or with [add_marginal()]
#' raises an error. In a plot
#' composition ([hconcat()], [vconcat()], [concat()]) the secondary axis is not
#' drawn.
#'
#' @param transform The primary-to-secondary mapping: a formula using `.`
#'   (e.g. `~ . * 1.8 + 32`), a function, or a [scales::transform_log10()]-style
#'   transform object. Must be monotonic over the axis range. Defaults to the
#'   identity, `~ .`.
#' @param name Secondary axis title, [derive()] for the primary axis's
#'   title, or `NULL` for none. `sec_axis()` draws none by default and
#'   `dup_axis()` the primary's.
#' @param breaks Break positions in **secondary** units, a function that
#'   takes the secondary axis's range and returns them (such as
#'   `scales::breaks_width()`), [waiver()] (the default) to compute them, or
#'   `NULL` for none.
#' @param labels A character vector of labels (one per break) or a labelling
#'   function, [waiver()] for the default number format, or `NULL` for no
#'   labels. Not given, `sec_axis()` uses the default number format and
#'   `dup_axis()` repeats the primary axis's labels (with its breaks, when
#'   `breaks` is not given either); `dup_axis(labels = waiver())` formats the
#'   breaks afresh, so a primary `labels = NULL` does not hide them.
#' @param guide The secondary axis's guide: [guide_axis()] or `"none"` (no
#'   ticks, labels or line; the title stays). [waiver()], the default, draws
#'   the plain axis for `sec_axis()` and copies the scale's own guide for
#'   `dup_axis()`. `guides(x.sec = , y.sec = )` overrides it.
#' @return A `SecAxisSpec` to pass to `sec.axis`.
#' @seealso [scale_x_continuous()]
#' @examples
#' # Celsius with a Fahrenheit axis on top
#' vplot(data.frame(t = 0:100, y = (0:100)^2)) |>
#'   mark_line(x = t, y = y) |>
#'   scale_x_continuous(name = "°C", sec.axis = sec_axis(~ . * 1.8 + 32, name = "°F"))
#'
#' # Duplicate the y axis on the right
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg) |>
#'   scale_y_continuous(sec.axis = dup_axis())
#' @export
sec_axis <- function(
  transform = ~.,
  name = NULL,
  breaks = waiver(),
  labels = waiver(),
  guide = waiver()
) {
  SecAxisSpec(
    transform = .as_sec_fun(transform),
    name = .math_label(name, "name"),
    breaks = .scale_breaks_arg(breaks),
    labels = .scale_labels_arg(labels),
    dup = FALSE,
    own_guide = .sec_guide_arg(guide),
    source = .sec_source(transform)
  )
}

# A secondary axis's guide (`sec_axis(guide = )`, `guides(x.sec = )`),
# validated as a primary axis's: `guide_axis()` (or `"axis"`) or `"none"`,
# with its title typeset. NULL when not given ([waiver()] or NULL).
.sec_guide_arg <- function(guide, arg = "guide", call = rlang::caller_env()) {
  if (.is_waiver(guide) || is.null(guide)) {
    return(NULL)
  }
  # (ggplot2's name for the default axis guide)
  if (identical(guide, "axis")) {
    guide <- guide_axis()
  }
  if (
    !identical(guide, "none") &&
      !(is.list(guide) && identical(guide$kind, "axis"))
  ) {
    cli::cli_abort(
      "{.arg {arg}} of a secondary axis must be {.fn guide_axis} or {.val none}.",
      call = call
    )
  }
  .guide_math_title(guide, call = call)
}

#' @rdname sec_axis
#' @export
dup_axis <- function(
  transform = ~.,
  name = derive(),
  breaks = waiver(),
  labels = waiver(),
  guide = waiver()
) {
  SecAxisSpec(
    transform = .as_sec_fun(transform),
    name = .math_label(name, "name"),
    breaks = .scale_breaks_arg(breaks),
    # not given: the primary axis's labels (as ggplot2's `derive()`); an
    # explicit waiver() stays, asking for the default labels
    labels = if (missing(labels)) {
      NULL
    } else if (.is_waiver(labels)) {
      labels
    } else {
      .scale_labels_arg(labels)
    },
    dup = TRUE,
    own_guide = .sec_guide_arg(guide),
    source = .sec_source(transform)
  )
}

#' @rdname scale_x_continuous
#' @export
scale_x_discrete <- function(
  plot,
  limits = NULL,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  drop = TRUE,
  guide = NULL,
  sec.axis = NULL
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_x_discrete"))
  }
  plot <- .discrete_position_scale(
    plot,
    "x",
    limits,
    name,
    breaks,
    labels,
    drop,
    sec.axis
  )
  .with_axis_guide(plot, "x", guide)
}

#' @rdname scale_x_continuous
#' @export
scale_y_discrete <- function(
  plot,
  limits = NULL,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  drop = TRUE,
  guide = NULL,
  sec.axis = NULL
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_y_discrete"))
  }
  plot <- .discrete_position_scale(
    plot,
    "y",
    limits,
    name,
    breaks,
    labels,
    drop,
    sec.axis
  )
  .with_axis_guide(plot, "y", guide)
}

#' Date and time position scales
#'
#' Position scales for `Date` (`scale_*_date`), date-time `POSIXct`
#' (`scale_*_datetime`), and time-of-day / `difftime` / `hms`
#' (`scale_*_time`) axes. A `Date`/`POSIXct` column already gets a sensible date
#' axis automatically, and an `hms` column a time axis labelled with clock
#' times (`"06:00:00"`), as ggplot2 labels them; declare one of these to
#' control the break interval or the label format. `scale_*_time()` reads
#' plain numbers as seconds since midnight, and its `date_labels` format
#' times of day as clock times (`"%H:%M"`).
#'
#' @param plot A [PlotSpec].
#' @param limits Length-2 vector giving the axis range, or `NULL` to train
#'   from the data: `Date` values for `scale_*_date()`, `POSIXct` for
#'   `scale_*_datetime()`, and `hms` (or seconds, or `POSIXct`) for
#'   `scale_*_time()`. An
#'   `NA` end is taken from the data.
#' @param date_breaks A break interval string, e.g. `"1 month"`, `"2 weeks"`,
#'   `"10 years"` (passed to [scales::breaks_width()]). `NULL` uses `pretty()`.
#'   As in ggplot2, the breaks span the padded axis range, so a break can fall
#'   in the padding beyond the data. An interval that gives more than 1000
#'   breaks (`"1 sec"` over days) keeps one in every few of them, with a
#'   warning, where ggplot2 draws them all.
#' @param date_labels A [base::strftime()] format string for the tick labels, e.g.
#'   `"%b %Y"`. `NULL` uses the default format. The flags that drop zero
#'   padding, such as `"%-d"`, come from glibc's `strftime()`: R on macOS and
#'   Windows prints them literally (`"-d Jan"`), as ggplot2 does there. For
#'   days without a leading zero on every system, give `labels` a function,
#'   such as `function(x) sub("^0", "", format(x, "%d %b"))`.
#' @param breaks,labels Explicit break positions / labels (override
#'   `date_breaks`/`date_labels`); `breaks = NULL` hides the breaks and
#'   [waiver()] (the default) computes them. Breaks are `Date` values on
#'   `scale_*_date()` and `POSIXct` on `scale_*_datetime()`; numbers, text or
#'   values of the other class are an error, as in ggplot2. `breaks` may also be a function
#'   of the axis limits, such as [scales::breaks_width()] (`"2 months"`),
#'   that returns the break dates. `labels` may also
#'   be a labelling function of the break dates, such as
#'   [scales::label_date()]; [waiver()] (the default) formats the dates and
#'   `NULL` hides the tick labels.
#' @param name Axis title. The default, [waiver()], derives it from the
#'   encoding; `NULL` draws none. As in
#'   ggplot2, one string or an [expression()] given in place of `limits` (and
#'   no `name`) is the title: `scale_x_date("Day")`.
#' @param guide The axis guide: [guide_axis()] to stagger, rotate or thin the
#'   labels, `"none"` for no labels or ticks, or `NULL` (default) for the plain
#'   axis. Same as `guides(x = )` / `guides(y = )`.
#' @param date_minor_breaks A minor break interval string, e.g. `"1 week"`,
#'   for the minor gridlines (and the minor ticks of
#'   `guide_axis(minor.ticks = TRUE)`), as in ggplot2. `NULL` (default) puts
#'   one minor break midway between each pair of breaks.
#' @param sec.axis A secondary axis from [dup_axis()] or [sec_axis()], drawn
#'   on the opposite edge, or `NULL` for none. `dup_axis()` repeats the
#'   axis; a `sec_axis()` transform maps the dates to others (`~ . + 365`).
#' @param minor_breaks The minor breaks, as in ggplot2: [waiver()] (the
#'   default) leaves them to `date_minor_breaks`, `NULL` draws none, a vector
#'   of dates or times places them there, and a function is given the axis
#'   limits (as dates or times, padding included) and returns them.
#'   `date_minor_breaks` overrides it, as in ggplot2.
#' @return The modified [PlotSpec].
#' @examples
#' df <- data.frame(day = as.Date("2020-01-01") + 0:364, y = cumsum(rnorm(365)))
#' vplot(df) |>
#'   mark_line(x = day, y = y) |>
#'   scale_x_date(date_breaks = "3 months", date_labels = "%b %Y")
#' @export
scale_x_date <- function(
  plot,
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  guide = NULL,
  date_minor_breaks = NULL,
  sec.axis = NULL,
  minor_breaks = waiver()
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_x_date"))
  }
  .date_scale(
    plot,
    "x",
    "date",
    limits,
    date_breaks,
    date_labels,
    breaks,
    labels,
    name,
    guide,
    date_minor_breaks = date_minor_breaks,
    sec.axis = sec.axis,
    minor_breaks = minor_breaks
  )
}

#' @rdname scale_x_date
#' @export
scale_y_date <- function(
  plot,
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  guide = NULL,
  date_minor_breaks = NULL,
  sec.axis = NULL,
  minor_breaks = waiver()
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_y_date"))
  }
  .date_scale(
    plot,
    "y",
    "date",
    limits,
    date_breaks,
    date_labels,
    breaks,
    labels,
    name,
    guide,
    date_minor_breaks = date_minor_breaks,
    sec.axis = sec.axis,
    minor_breaks = minor_breaks
  )
}

#' @rdname scale_x_date
#' @export
scale_x_datetime <- function(
  plot,
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  guide = NULL,
  date_minor_breaks = NULL,
  sec.axis = NULL,
  minor_breaks = waiver()
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_x_datetime"))
  }
  .date_scale(
    plot,
    "x",
    "datetime",
    limits,
    date_breaks,
    date_labels,
    breaks,
    labels,
    name,
    guide,
    date_minor_breaks = date_minor_breaks,
    sec.axis = sec.axis,
    minor_breaks = minor_breaks
  )
}

#' @rdname scale_x_date
#' @export
scale_y_datetime <- function(
  plot,
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  guide = NULL,
  date_minor_breaks = NULL,
  sec.axis = NULL,
  minor_breaks = waiver()
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_y_datetime"))
  }
  .date_scale(
    plot,
    "y",
    "datetime",
    limits,
    date_breaks,
    date_labels,
    breaks,
    labels,
    name,
    guide,
    date_minor_breaks = date_minor_breaks,
    sec.axis = sec.axis,
    minor_breaks = minor_breaks
  )
}

#' @rdname scale_x_date
#' @export
scale_x_time <- function(
  plot,
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  guide = NULL,
  date_minor_breaks = NULL,
  sec.axis = NULL,
  minor_breaks = waiver()
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_x_time"))
  }
  .date_scale(
    plot,
    "x",
    "time",
    limits,
    date_breaks,
    date_labels,
    breaks,
    labels,
    name,
    guide,
    date_minor_breaks = date_minor_breaks,
    sec.axis = sec.axis,
    minor_breaks = minor_breaks
  )
}

#' @rdname scale_x_date
#' @export
scale_y_time <- function(
  plot,
  limits = NULL,
  date_breaks = NULL,
  date_labels = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  guide = NULL,
  date_minor_breaks = NULL,
  sec.axis = NULL,
  minor_breaks = waiver()
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_y_time"))
  }
  .date_scale(
    plot,
    "y",
    "time",
    limits,
    date_breaks,
    date_labels,
    breaks,
    labels,
    name,
    guide,
    date_minor_breaks = date_minor_breaks,
    sec.axis = sec.axis,
    minor_breaks = minor_breaks
  )
}

.date_scale <- function(
  plot,
  aesthetic,
  type,
  limits,
  date_breaks,
  date_labels,
  breaks,
  labels,
  name,
  guide = NULL,
  date_minor_breaks = NULL,
  sec.axis = NULL,
  minor_breaks = waiver(),
  call = rlang::caller_env()
) {
  .check_plot(plot)
  moved <- .name_given_first(limits, name)
  limits <- moved$limits
  name <- moved$name
  # `strptime()` and `as.POSIXlt()` give date-times as POSIXlt, a list per
  # field: the scale keeps them as POSIXct, in their time zone.
  if (inherits(limits, "POSIXlt")) {
    limits <- as.POSIXct(limits)
  }
  .check_continuous_limits(limits, "limits", call = call)
  .check_time_limits_class(limits, type, call = call)
  .check_time_breaks_class(breaks, aesthetic, type, call = call)
  .check_date_interval(date_breaks, "date_breaks", type, call = call)
  .check_date_interval(
    date_minor_breaks,
    "date_minor_breaks",
    type,
    call = call
  )
  .check_minor_breaks(minor_breaks, call = call)
  plot <- .add_scale(
    plot,
    ScaleSpec(
      aesthetic = aesthetic,
      type = type,
      domain = limits,
      breaks = .scale_breaks_arg(breaks),
      labels = .scale_labels_arg(labels),
      date_breaks = date_breaks,
      date_labels = date_labels,
      date_minor_breaks = date_minor_breaks,
      minor_breaks = .scale_breaks_arg(minor_breaks),
      name = .scale_name(name),
      sec_axis = .check_sec_axis(sec.axis)
    )
  )
  .with_axis_guide(plot, aesthetic, guide)
}

# Check the `date_breaks` or `date_minor_breaks` interval `x` (argument `arg`)
# of a date (`type` "date"), date-time ("datetime") or time of day ("time")
# scale when the scale is built: NULL, or one interval string, such as
# "1 month" or "6 hours", that `scales::breaks_width()` can step over that
# class of value, as the axis does when it computes its breaks. Without this
# a bad interval ("1 fortnight", "1 hour" on dates) fails only at the
# render, in a base R error that names neither.
.check_date_interval <- function(x, arg, type, call = rlang::caller_env()) {
  if (is.null(x)) {
    return(invisible(x))
  }
  # a time of day steps by seconds to hours, so its examples are those
  examples <- if (identical(type, "time")) {
    c("30 mins", "2 hours", "1 hour")
  } else {
    c("1 month", "2 weeks", "1 week")
  }
  if (!.is_string(x)) {
    cli::cli_abort(
      c(
        "{.arg {arg}} must be a single interval string, such as {.val {examples[3]}}, or {.code NULL}.",
        i = "Got {.obj_type_friendly {x}}."
      ),
      call = call
    )
  }
  probe <- switch(
    type,
    date = as.Date(c("2000-01-01", "2001-01-01")),
    datetime = as.POSIXct(c("2000-01-01", "2000-01-02"), tz = "UTC"),
    time = .new_hms(c(0, 86400))
  )
  steps <- tryCatch(
    suppressWarnings(scales::breaks_width(x)(probe)),
    error = function(e) NULL
  )
  if (!length(steps) || anyNA(steps)) {
    units <- switch(
      type,
      date = "{.val day}, {.val week}, {.val month} or {.val year}",
      "{.val sec}, {.val min}, {.val hour}, {.val day}, {.val week}, {.val month} or {.val year}"
    )
    cli::cli_abort(
      c(
        "{.arg {arg}} must be an interval such as {.val {examples[1]}} or {.val {examples[2]}}.",
        x = "{.val {x}} is not one.",
        i = paste0("Give a positive number and one of ", units, ".")
      ),
      call = call
    )
  }
  invisible(x)
}

# The limits of a date (`type` "date"), date-time ("datetime") or time of
# day ("time") position scale are of the class the scale maps, as ggplot2's
# date transforms require: dates, date-times, or times of day (`hms`, another
# `difftime`, or seconds). A time scale also takes date-times, read as their
# seconds since 1970 as ggplot2's hms transform reads them. An `NA` end is
# taken from the data.
.check_time_limits_class <- function(x, type, call = rlang::caller_env()) {
  if (is.null(x) || all(is.na(x))) {
    return(invisible(x))
  }
  ok <- switch(
    type,
    date = inherits(x, "Date"),
    datetime = inherits(x, "POSIXct"),
    time = inherits(x, c("difftime", "POSIXct")) ||
      (is.numeric(x) && !inherits(x, c("Date", "POSIXt")))
  )
  if (!ok) {
    what <- switch(
      type,
      date = "{.cls Date} values",
      datetime = "{.cls POSIXct} values",
      time = "times of day ({.cls hms}), seconds or {.cls POSIXct} values"
    )
    cli::cli_abort(
      c(
        paste0("{.arg limits} must be ", what, "."),
        i = "Got {.obj_type_friendly {x}}."
      ),
      call = call
    )
  }
  invisible(x)
}

# The `breaks` of a date or date-time scale (position, colour, fill, size or
# alpha) are values of the scale's own class, dates or date-times, as
# ggplot2's date transforms require: plain numbers would be labelled as
# numbers (`19725`) rather than as the dates they stand for. A time of day
# scale takes seconds, so numbers stay allowed there.
.check_time_breaks_class <- function(
  x,
  aesthetic,
  type,
  call = rlang::caller_env()
) {
  if (
    !type %in% c("date", "datetime") ||
      is.null(x) ||
      .is_waiver(x) ||
      is.function(x) ||
      isFALSE(x) ||
      all(is.na(x))
  ) {
    return(invisible(x))
  }
  cls <- if (identical(type, "date")) "Date" else "POSIXct"
  ok <- if (identical(type, "date")) {
    inherits(x, "Date")
  } else {
    inherits(x, "POSIXt")
  }
  if (!ok) {
    fn <- paste0("scale_", aesthetic, "_", type)
    cli::cli_abort(
      c(
        "The {.arg breaks} of {.fn {fn}} must be {.cls {cls}} values.",
        i = "Got {.obj_type_friendly {x}}."
      ),
      call = call
    )
  }
  invisible(x)
}

# Canonicalise an aesthetic name for a limits shortcut (British spelling).
.canonical_lim_aes <- function(aesthetic) {
  switch(
    aesthetic,
    colour = "color",
    aesthetic
  )
}

# The shared engine behind lims()/xlim()/ylim(): declare a scale for `aesthetic`
# carrying `limits` as its domain. The scale kind is inferred from the limits
# value (character/factor -> discrete, else continuous), which matches how the
# data itself would train, so a discrete colour limit stays discrete etc.
.lim_scale <- function(plot, aesthetic, limits) {
  if (is.null(limits)) {
    return(plot)
  }
  aesthetic <- .canonical_lim_aes(aesthetic)
  discrete <- is.character(limits) || is.factor(limits)
  dom <- if (is.factor(limits)) as.character(limits) else limits
  if (!discrete) {
    .check_continuous_limits(dom, "limits")
  }
  .add_scale(
    plot,
    ScaleSpec(
      aesthetic = aesthetic,
      type = if (discrete) "discrete" else "continuous",
      domain = dom
    )
  )
}

#' Set scale limits with a shortcut
#'
#' Convenience wrappers that declare a scale carrying only its limits, instead of
#' spelling out a full `scale_*()`. `xlim()` / `ylim()` set the position range;
#' `lims()` sets limits for any named aesthetic. They are shortcuts for
#' `scale_*(limits = ...)`: like there, an explicit range sets the trained
#' (view) window, and values outside it are removed with a warning (the
#' scale's default `oob`, as in ggplot2). Use `coord_cartesian(xlim =, ylim
#' =)` to zoom instead.
#'
#' @param plot A [PlotSpec].
#' @param ... For `xlim()`/`ylim()`, the limits: two numbers `xlim(0, 10)` (or a
#'   length-2 vector) for a continuous axis, or a set of levels
#'   `xlim("a", "b", "c")` for a discrete one. For `lims()`, named limit vectors,
#'   one per aesthetic, e.g. `lims(x = c(0, 10), color = c(0, 100))`.
#' @return The modified [PlotSpec].
#' @seealso [scale_x_continuous()]
#' @examples
#' vplot(mtcars) |> mark_point(x = wt, y = mpg) |> xlim(0, 6)
#' vplot(mtcars) |> mark_point(x = wt, y = mpg) |> lims(x = c(0, 6), y = c(10, 35))
#' @export
lims <- function(plot, ...) {
  .check_plot(plot)
  args <- list(...)
  nm <- names(args)
  if (is.null(nm) || any(!nzchar(nm))) {
    cli::cli_abort("All arguments to {.fn lims} must be named by aesthetic.")
  }
  for (aes in nm) {
    plot <- .lim_scale(plot, aes, args[[aes]])
  }
  plot
}

#' @rdname lims
#' @export
xlim <- function(plot, ...) {
  .check_plot(plot)
  .lim_scale(plot, "x", c(...))
}

#' @rdname lims
#' @export
ylim <- function(plot, ...) {
  .check_plot(plot)
  .lim_scale(plot, "y", c(...))
}

#' Expand the limits of scales to include values
#'
#' `expand_limits()` makes sure the scales of a plot cover the values given,
#' as ggplot2's `expand_limits()` does: `expand_limits(y = 0)` brings zero
#' into the y axis, `expand_limits(color = c(0, 100))` stretches a colour
#' ramp to 0--100. The values become the data of a blank layer, which trains
#' the scales like any other layer but draws nothing and keys no legend. It
#' widens a scale and never narrows one; to set limits exactly, use [lims()]
#' or a scale's `limits`.
#'
#' The layer is independent of the plot data, so under facets it repeats on
#' every panel: with free scales, each panel's scale includes the values. A
#' value given for a facet variable (`expand_limits(y = 100, cyl = 4)` under
#' `facet_wrap(~cyl)`) limits it to that panel instead. A scale that only
#' `expand_limits()` maps keys no legend, as nothing in the plot draws it.
#'
#' @param plot A [PlotSpec].
#' @param ... Named vectors of values, one per aesthetic (`x`, `y`, `color` or
#'   `colour`, `fill`, `size`, ...), or data frames whose columns are such
#'   vectors. Vectors of different lengths are recycled to the longest. A name
#'   that is not an aesthetic, such as a facet variable, becomes a column of
#'   the layer's data without being mapped.
#' @return The modified [PlotSpec].
#' @seealso [lims()] to set limits exactly.
#' @examples
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg) |>
#'   expand_limits(y = 0)
#'
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, color = cyl) |>
#'   expand_limits(x = 0, y = c(-10, 50), color = c(0, 10))
#'
#' # only the panel of the 4-cylinder cars reaches 50
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg) |>
#'   facet_wrap(~cyl, scales = "free_y") |>
#'   expand_limits(data.frame(y = 50, cyl = 4))
#' @export
expand_limits <- function(plot, ...) {
  .check_plot(plot)
  dots <- rlang::list2(...)
  # a data frame contributes its columns, as ggplot2's `expand_limits()` takes
  # them
  frames <- vapply(dots, is.data.frame, logical(1))
  dots[frames] <- lapply(dots[frames], as.list)
  dots <- unlist(
    lapply(seq_along(dots), function(i) {
      if (frames[i]) dots[[i]] else dots[i]
    }),
    recursive = FALSE
  )
  dots <- Filter(Negate(is.null), dots)
  nm <- names(dots)
  if (!length(dots)) {
    return(plot)
  }
  if (is.null(nm) || !all(nzchar(nm))) {
    cli::cli_abort(
      "All arguments to {.fn expand_limits} must be named by aesthetic."
    )
  }
  nm <- sub("colour", "color", nm, fixed = TRUE)
  dup <- unique(nm[duplicated(nm)])
  if (length(dup)) {
    cli::cli_abort(c(
      "{.fn expand_limits} got more than one set of values for
        {.field {dup}}.",
      i = "Give each aesthetic once ({.code colour} and {.code color} are
        the same aesthetic)."
    ))
  }
  names(dots) <- nm
  n <- max(lengths(dots))
  data <- as.data.frame(
    lapply(dots, rep, length.out = n),
    optional = TRUE,
    stringsAsFactors = FALSE
  )
  # only the aesthetics are mapped; another column (a facet variable) stays
  # in the data, where the facets read it
  aes <- nm[nm %in% .MARK_ARGS]
  encoding <- lapply(rlang::syms(aes), rlang::new_quosure, env = globalenv())
  names(encoding) <- aes
  plot <- .add_layer(
    plot,
    "blank",
    encoding,
    data = data,
    constructor = "expand_limits"
  )
  # an annotation layer names no axis or legend and repeats on every panel
  plot@layers[[length(plot@layers)]]@annotation <- TRUE
  plot
}

#' Colour scales
#'
#' Declare the scale for the `color` or the `fill` channel. Continuous data get a
#' perceptual ramp; discrete data get a qualitative palette. `scale_*_manual()`
#' sets exact colours, `scale_*_gradient()` a two-point ramp, and
#' `scale_*_gradient2()` a diverging three-point ramp (`low`--`mid`--`high`)
#' centred on `midpoint` --- for signed or anomaly data where a meaningful zero
#' should sit at the neutral colour. The `fill` variants set the fill scale the
#' same way: `color` and `fill` are separate scales with separate legends, as in
#' ggplot2, drawn as one legend when they show the same title and keys. A
#' legend is drawn automatically when colour or fill is mapped.
#'
#' Continuous and binned ramps built from a plain colour vector are interpolated
#' in the perceptually-uniform **Oklab** space, so they avoid the muddy, over-dark
#' midtones and hue drift of sRGB blending. Designed perceptual palettes (the
#' default, `hcl.colors()` names, and the viridis maps, which blend their six
#' stops in Lab as ggplot2's `scale_*_viridis_c()` does) are unaffected. Set
#' `options(vellumplot.color.interpolation = "srgb")` (or `"lab"`) to change the
#' blend space globally.
#'
#' @param plot A [PlotSpec].
#' @param palette A vector of colours, or a single palette name passed to
#'   [grDevices::hcl.colors()] (e.g. `"Batlow"`, `"Blues"`, `"Set 2"`; matched
#'   case/space-insensitively). `NULL` uses a sensible default.
#' @param values For `scale_*_manual()`, a vector of colours; if named, matched to
#'   data levels by name, and the names are the default `limits`: a level
#'   with no colour draws in `na.value` and gets no legend key, as in ggplot2.
#'   A vector that names only some colours is matched by name too, and its
#'   unnamed colours go unused. Unnamed colours given with explicit `breaks`
#'   pair with the breaks in order, and a level no break names draws in
#'   `na.value`, as in ggplot2. Otherwise unnamed colours are taken in level
#'   order. Either way, fewer unnamed colours than levels (unused levels kept
#'   by `drop = FALSE` included) is an error, as in ggplot2.
#' @param colours For `scale_*_gradientn()`, an n-stop vector of colours the
#'   continuous ramp interpolates through.
#' @param limits For the continuous colour scales (including the gradient
#'   ones), a length-2 numeric `c(min, max)` fixing the mapped data range (the
#'   direct form of `lims(color = ...)`). For `scale_*_manual()`, the levels
#'   the scale covers.
#' @param low,high For `scale_*_gradient()`/`scale_*_gradient2()`, the endpoint
#'   colours.
#' @param mid For `scale_*_gradient2()`, the midpoint colour.
#' @param midpoint For `scale_*_gradient2()`, the data value placed at `mid`
#'   (default `0`); values above and below diverge to `high` and `low`.
#' @param breaks,labels Explicit legend breaks / labels. `breaks = waiver()`
#'   (the default) computes the breaks and `breaks = NULL` drops the legend; `labels = waiver()` (the default)
#'   computes the labels and `labels = NULL` hides them (the keys stay).
#'   `breaks` may also be a function, such as [scales::breaks_width()],
#'   given the scale's limits that returns the breaks.
#'   `labels` may be a vector (one per break) or a labelling function of the
#'   breaks. The default labels are plain numbers, in scientific notation only
#'   for extreme breaks, as on [scale_x_continuous()].
#' @param name Legend title. The default, [waiver()], derives it from the
#'   encoding; `NULL` draws none. ggplot2
#'   takes the title first, so `scale_*_continuous()`, `scale_*_gradient()`
#'   and `scale_*_gradient2()` given one string or an [expression()] in place
#'   of `palette` or `low` (and no `name`) read it as the title when it is no
#'   palette name or colour: `scale_colour_continuous("Horsepower")` works as
#'   in ggplot2. A string that names a palette or colour stays one; write
#'   `name = ` there.
#' @param oob For the continuous scales (`scale_*_continuous()`,
#'   `_gradient()`, `_gradient2()`, `_gradientn()`), what to do with values
#'   outside `limits`: `"censor"` gives them the NA colour, `"squish"` the
#'   colour of the nearest limit, `"keep"` the same (a ramp cannot extend past
#'   its ends), or a `function(x, range)`. `NULL` (default) censors, as in
#'   ggplot2.
#' @param na.value For the continuous and gradient scales, the colour of
#'   missing (and censored) values; for `scale_*_manual()`, also of levels
#'   outside `limits` and of levels a named `values` gives no colour.
#'   `NULL` keeps the default grey. `NA` draws nothing for those rows: a
#'   point, or a row at either end of a line or step, is then removed with a
#'   "Removed n rows" warning, as in ggplot2; a filled mark or a segment
#'   simply draws nothing there.
#' @param drop For the discrete scales, drop factor levels that no row uses
#'   (default `TRUE`, as in ggplot2): they get no legend key and no palette
#'   entry, so the colours go to the levels that remain. `FALSE` keeps every
#'   level. `limits` overrides it.
#' @param aesthetics The aesthetics the scale sets: its own (`"colour"` or
#'   `"fill"`) by default, or both, `c("colour", "fill")`, to give colour and
#'   fill one scale, as ggplot2's `aesthetics` does. Both are
#'   trained on the values of both, so a level has one colour in either,
#'   as in ggplot2.
#' @return The modified [PlotSpec].
#' @examples
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, color = hp) |>
#'   scale_color_continuous(palette = "Batlow")
#' @export
scale_color_continuous <- function(
  plot,
  palette = NULL,
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  oob = NULL,
  na.value = NULL,
  aesthetics = "colour"
) {
  before <- .scale_before(plot, aesthetics, "colour")
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_color_continuous"))
  }
  moved <- .title_given_first(palette, name, .is_continuous_palette, NULL)
  palette <- moved$x
  name <- moved$name
  .check_continuous_limits(limits, "limits", numeric = TRUE)
  plot <- .colour_scale(
    plot,
    "color",
    "continuous",
    palette,
    breaks,
    labels,
    name,
    domain = limits,
    oob = .check_oob(oob),
    na.value = na.value
  )
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_color_continuous
#' @export
scale_color_discrete <- function(
  plot,
  palette = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  drop = TRUE,
  aesthetics = "colour"
) {
  before <- .scale_before(plot, aesthetics, "colour")
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_color_discrete"))
  }
  plot <- .colour_scale(
    plot,
    "color",
    "discrete",
    palette,
    breaks,
    labels,
    name
  )
  plot <- .with_drop(plot, "color", drop)
  .with_aesthetics(plot, "color", aesthetics, before)
}

# Validate the `values` supplied to a manual colour/fill scale.
.check_manual_values <- function(values, arg = "values") {
  if (missing(values) || !is.character(values) || !length(values)) {
    cli::cli_abort(
      "{.arg {arg}} must be a non-empty character vector of colours."
    )
  }
}

#' @rdname scale_color_continuous
#' @export
scale_color_manual <- function(
  plot,
  values,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE,
  aesthetics = "colour"
) {
  before <- .scale_before(plot, aesthetics, "colour")
  .check_manual_values(values)
  plot <- .discrete_colour_scale(
    plot,
    "color",
    .name_values_by_breaks(values, breaks),
    name,
    breaks,
    labels,
    limits,
    na.value
  )
  plot <- .with_drop(plot, "color", drop)
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_color_continuous
#' @export
scale_color_gradient <- function(
  plot,
  low = "#132B43",
  high = "#56B1F7",
  name = waiver(),
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  na.value = NULL,
  oob = NULL,
  aesthetics = "colour"
) {
  before <- .scale_before(plot, aesthetics, "colour")
  moved <- .title_given_first(low, name, .are_colours, "#132B43")
  low <- moved$x
  name <- moved$name
  .check_colour_args(list(low = low, high = high))
  plot <- .continuous_colour_scale(
    plot,
    "color",
    c(low, high),
    name,
    breaks,
    labels,
    limits,
    na.value,
    oob
  )
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_color_continuous
#' @export
scale_color_gradient2 <- function(
  plot,
  low = "#832424",
  mid = "#FFFFFF",
  high = "#3A3A98",
  midpoint = 0,
  name = waiver(),
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  na.value = NULL,
  oob = NULL,
  aesthetics = "colour"
) {
  before <- .scale_before(plot, aesthetics, "colour")
  moved <- .title_given_first(low, name, .are_colours, "#832424")
  low <- moved$x
  name <- moved$name
  .check_colour_args(list(low = low, mid = mid, high = high))
  plot <- .continuous_colour_scale(
    plot,
    "color",
    c(low, mid, high),
    name,
    breaks,
    labels,
    limits,
    na.value,
    oob,
    midpoint = midpoint
  )
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_color_continuous
#' @export
scale_fill_continuous <- function(
  plot,
  palette = NULL,
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  oob = NULL,
  na.value = NULL,
  aesthetics = "fill"
) {
  before <- .scale_before(plot, aesthetics, "fill")
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_fill_continuous"))
  }
  moved <- .title_given_first(palette, name, .is_continuous_palette, NULL)
  palette <- moved$x
  name <- moved$name
  .check_continuous_limits(limits, "limits", numeric = TRUE)
  plot <- .colour_scale(
    plot,
    "fill",
    "continuous",
    palette,
    breaks,
    labels,
    name,
    domain = limits,
    oob = .check_oob(oob),
    na.value = na.value
  )
  .with_aesthetics(plot, "fill", aesthetics, before)
}

#' @rdname scale_color_continuous
#' @export
scale_color_gradientn <- function(
  plot,
  colours,
  name = waiver(),
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  na.value = NULL,
  oob = NULL,
  aesthetics = "colour"
) {
  before <- .scale_before(plot, aesthetics, "colour")
  .check_manual_values(colours, "colours")
  plot <- .continuous_colour_scale(
    plot,
    "color",
    colours,
    name,
    breaks,
    labels,
    limits,
    na.value,
    oob
  )
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_color_continuous
#' @export
scale_fill_gradientn <- function(
  plot,
  colours,
  name = waiver(),
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  na.value = NULL,
  oob = NULL,
  aesthetics = "fill"
) {
  before <- .scale_before(plot, aesthetics, "fill")
  .check_manual_values(colours, "colours")
  plot <- .continuous_colour_scale(
    plot,
    "fill",
    colours,
    name,
    breaks,
    labels,
    limits,
    na.value,
    oob
  )
  .with_aesthetics(plot, "fill", aesthetics, before)
}

#' @rdname scale_color_continuous
#' @export
scale_colour_gradientn <- scale_color_gradientn

#' @rdname scale_color_continuous
#' @export
scale_fill_discrete <- function(
  plot,
  palette = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  drop = TRUE,
  aesthetics = "fill"
) {
  before <- .scale_before(plot, aesthetics, "fill")
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_fill_discrete"))
  }
  plot <- .colour_scale(plot, "fill", "discrete", palette, breaks, labels, name)
  plot <- .with_drop(plot, "fill", drop)
  .with_aesthetics(plot, "fill", aesthetics, before)
}

#' @rdname scale_color_continuous
#' @export
scale_fill_manual <- function(
  plot,
  values,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE,
  aesthetics = "fill"
) {
  before <- .scale_before(plot, aesthetics, "fill")
  .check_manual_values(values)
  plot <- .discrete_colour_scale(
    plot,
    "fill",
    .name_values_by_breaks(values, breaks),
    name,
    breaks,
    labels,
    limits,
    na.value
  )
  plot <- .with_drop(plot, "fill", drop)
  .with_aesthetics(plot, "fill", aesthetics, before)
}

#' @rdname scale_color_continuous
#' @export
scale_fill_gradient <- function(
  plot,
  low = "#132B43",
  high = "#56B1F7",
  name = waiver(),
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  na.value = NULL,
  oob = NULL,
  aesthetics = "fill"
) {
  before <- .scale_before(plot, aesthetics, "fill")
  moved <- .title_given_first(low, name, .are_colours, "#132B43")
  low <- moved$x
  name <- moved$name
  .check_colour_args(list(low = low, high = high))
  plot <- .continuous_colour_scale(
    plot,
    "fill",
    c(low, high),
    name,
    breaks,
    labels,
    limits,
    na.value,
    oob
  )
  .with_aesthetics(plot, "fill", aesthetics, before)
}

#' @rdname scale_color_continuous
#' @export
scale_fill_gradient2 <- function(
  plot,
  low = "#832424",
  mid = "#FFFFFF",
  high = "#3A3A98",
  midpoint = 0,
  name = waiver(),
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  na.value = NULL,
  oob = NULL,
  aesthetics = "fill"
) {
  before <- .scale_before(plot, aesthetics, "fill")
  moved <- .title_given_first(low, name, .are_colours, "#832424")
  low <- moved$x
  name <- moved$name
  .check_colour_args(list(low = low, mid = mid, high = high))
  plot <- .continuous_colour_scale(
    plot,
    "fill",
    c(low, mid, high),
    name,
    breaks,
    labels,
    limits,
    na.value,
    oob,
    midpoint = midpoint
  )
  .with_aesthetics(plot, "fill", aesthetics, before)
}

#' Hue, grey and ordinal colour scales
#'
#' ggplot2's other discrete colour scales, for code migrating from it.
#'
#' * `scale_*_hue()` --- evenly spaced hues around the HCL colour wheel
#'   (ggplot2's default discrete palette, via [scales::pal_hue()]).
#' * `scale_*_grey()` --- a grey ramp from `start` to `end` (0 is black, 1
#'   white), via [scales::pal_grey()].
#' * `scale_*_ordinal()` --- the viridis palette ggplot2 uses for an ordered
#'   factor (as [scale_color_viridis_d()]).
#'
#' The colours depend on the number of levels, so they are drawn when the plot
#' is compiled.
#'
#' @param plot A [PlotSpec].
#' @param h Range of hues, in degrees on the colour wheel.
#' @param c,l Chroma and luminance of the hues.
#' @param h.start Hue to start at.
#' @param direction `1` runs clockwise round the wheel, `-1` anticlockwise.
#' @param start,end Grey levels of the first and last colour, in `[0, 1]`.
#' @param option For `scale_*_ordinal()`, the viridis map (see
#'   [scale_color_viridis_d()]).
#' @param name Legend title. The default, [waiver()], derives it from the
#'   encoding; `NULL` draws none.
#' @param breaks,labels The levels the legend shows and their labels (one per
#'   shown level, a vector named by level, or a function). `breaks` may also
#'   be a function given the levels that returns the ones to show.
#'   `breaks = waiver()` (the default) shows every level and `breaks = NULL`
#'   drops the legend; `labels = waiver()` (the default) labels each key with
#'   its level and `labels = NULL` leaves the keys unlabelled.
#' @param limits The levels the scale covers, or `NULL` for those in the data.
#' @param na.value Colour for missing values (and levels outside `limits`).
#' @param drop For the discrete scales, drop factor levels that no row uses
#'   (default `TRUE`, as in ggplot2): they get no legend key and no palette
#'   entry, so the colours go to the levels that remain. `FALSE` keeps every
#'   level. `limits` overrides it.
#' @param aesthetics The aesthetics the scale sets: its own (`"colour"` or
#'   `"fill"`) by default, or both, `c("colour", "fill")`, to give colour and
#'   fill one scale, as ggplot2's `aesthetics` does. Both are
#'   trained on the values of both, so a level has one colour in either,
#'   as in ggplot2.
#' @return The modified [PlotSpec].
#' @seealso [scale_color_discrete()], [scale_viridis]
#' @examples
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, color = factor(cyl)) |>
#'   scale_color_hue(l = 45)
#' vplot(mtcars) |>
#'   mark_bar(x = factor(gear), fill = factor(cyl)) |>
#'   scale_fill_grey()
#' @name scale_hue
NULL

# A discrete palette built from a palette *function* of the level count
# (pal_hue(), pal_grey()) is stored on the ScaleSpec as a string token,
# "<kind>:<arg>:<arg>...", like the brewer tokens: the colours depend on the
# trained level count, and a string keeps the spec serializable.
.PALETTE_TOKEN <- "^(hue|grey):"

.palette_token <- function(kind, ...) {
  args <- c(...)
  paste0(
    kind,
    ":",
    paste(format(args, digits = 15, trim = TRUE), collapse = ":")
  )
}

# `k` colours from a hue/grey palette token, or NULL when `x` is not one.
.token_colours <- function(x, k) {
  if (!is.character(x) || length(x) != 1L || !grepl(.PALETTE_TOKEN, x)) {
    return(NULL)
  }
  parts <- strsplit(x, ":", fixed = TRUE)[[1L]]
  a <- as.numeric(parts[-1L])
  switch(
    parts[[1L]],
    hue = scales::pal_hue(
      h = a[1:2],
      c = a[3],
      l = a[4],
      h.start = a[5],
      direction = a[6]
    )(k),
    grey = scales::pal_grey(start = a[1], end = a[2])(k)
  )
}

.check_unit_interval <- function(x, arg, call = rlang::caller_env()) {
  if (!is.numeric(x) || length(x) != 1L || is.na(x) || x < 0 || x > 1) {
    cli::cli_abort("{.arg {arg}} must be a number in [0, 1].", call = call)
  }
}

.discrete_colour_scale <- function(
  plot,
  aesthetic,
  palette,
  name,
  breaks,
  labels,
  limits,
  na.value,
  call = rlang::caller_env()
) {
  .check_plot(plot)
  .check_manual_labels(labels, call = call)
  .add_scale(
    plot,
    ScaleSpec(
      aesthetic = aesthetic,
      type = "discrete",
      palette = palette,
      name = .scale_name(name),
      breaks = .scale_breaks_arg(breaks),
      labels = .scale_labels_arg(labels),
      domain = .check_discrete_limits(limits, call = call),
      na_value = na.value
    )
  )
}

.hue_scale <- function(
  plot,
  aesthetic,
  h,
  c,
  l,
  h.start,
  direction,
  name,
  breaks,
  labels,
  limits,
  na.value,
  call = rlang::caller_env()
) {
  if (!is.numeric(h) || length(h) != 2L || anyNA(h)) {
    cli::cli_abort(
      "{.arg h} must be a numeric range {.code c(from, to)}.",
      call = call
    )
  }
  for (a in list(list(c, "c"), list(l, "l"), list(h.start, "h.start"))) {
    if (!is.numeric(a[[1]]) || length(a[[1]]) != 1L || is.na(a[[1]])) {
      cli::cli_abort("{.arg {a[[2]]}} must be a single number.", call = call)
    }
  }
  if (
    !identical(as.numeric(direction), 1) &&
      !identical(as.numeric(direction), -1)
  ) {
    cli::cli_abort(
      "{.arg direction} must be {.val {1}} or {.val {-1}}.",
      call = call
    )
  }
  .discrete_colour_scale(
    plot,
    aesthetic,
    .palette_token("hue", h, c, l, h.start, direction),
    name,
    breaks,
    labels,
    limits,
    na.value,
    call = call
  )
}

#' @rdname scale_hue
#' @export
scale_color_hue <- function(
  plot,
  h = c(0, 360) + 15,
  c = 100,
  l = 65,
  h.start = 0,
  direction = 1,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  na.value = "grey50",
  drop = TRUE,
  aesthetics = "colour"
) {
  before <- .scale_before(plot, aesthetics, "colour")
  plot <- .hue_scale(
    plot,
    "color",
    h,
    c,
    l,
    h.start,
    direction,
    name,
    breaks,
    labels,
    limits,
    na.value
  )
  plot <- .with_drop(plot, "color", drop)
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_hue
#' @export
scale_colour_hue <- scale_color_hue

#' @rdname scale_hue
#' @export
scale_fill_hue <- function(
  plot,
  h = c(0, 360) + 15,
  c = 100,
  l = 65,
  h.start = 0,
  direction = 1,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  na.value = "grey50",
  drop = TRUE,
  aesthetics = "fill"
) {
  before <- .scale_before(plot, aesthetics, "fill")
  plot <- .hue_scale(
    plot,
    "fill",
    h,
    c,
    l,
    h.start,
    direction,
    name,
    breaks,
    labels,
    limits,
    na.value
  )
  plot <- .with_drop(plot, "fill", drop)
  .with_aesthetics(plot, "fill", aesthetics, before)
}

.grey_scale <- function(
  plot,
  aesthetic,
  start,
  end,
  name,
  breaks,
  labels,
  limits,
  na.value,
  call = rlang::caller_env()
) {
  .check_unit_interval(start, "start", call = call)
  .check_unit_interval(end, "end", call = call)
  .discrete_colour_scale(
    plot,
    aesthetic,
    .palette_token("grey", start, end),
    name,
    breaks,
    labels,
    limits,
    na.value,
    call = call
  )
}

#' @rdname scale_hue
#' @export
scale_color_grey <- function(
  plot,
  start = 0.2,
  end = 0.8,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  na.value = "red",
  drop = TRUE,
  aesthetics = "colour"
) {
  before <- .scale_before(plot, aesthetics, "colour")
  plot <- .grey_scale(
    plot,
    "color",
    start,
    end,
    name,
    breaks,
    labels,
    limits,
    na.value
  )
  plot <- .with_drop(plot, "color", drop)
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_hue
#' @export
scale_colour_grey <- scale_color_grey

#' @rdname scale_hue
#' @export
scale_fill_grey <- function(
  plot,
  start = 0.2,
  end = 0.8,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  na.value = "red",
  drop = TRUE,
  aesthetics = "fill"
) {
  before <- .scale_before(plot, aesthetics, "fill")
  plot <- .grey_scale(
    plot,
    "fill",
    start,
    end,
    name,
    breaks,
    labels,
    limits,
    na.value
  )
  plot <- .with_drop(plot, "fill", drop)
  .with_aesthetics(plot, "fill", aesthetics, before)
}

#' @rdname scale_hue
#' @export
scale_color_ordinal <- function(
  plot,
  option = "viridis",
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  na.value = "grey50",
  drop = TRUE,
  aesthetics = "colour"
) {
  before <- .scale_before(plot, aesthetics, "colour")
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_color_ordinal"))
  }
  plot <- .discrete_colour_scale(
    plot,
    "color",
    .viridis_pal(option),
    name,
    breaks,
    labels,
    limits,
    na.value
  )
  plot <- .with_drop(plot, "color", drop)
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_hue
#' @export
scale_colour_ordinal <- scale_color_ordinal

#' @rdname scale_hue
#' @export
scale_fill_ordinal <- function(
  plot,
  option = "viridis",
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  na.value = "grey50",
  drop = TRUE,
  aesthetics = "fill"
) {
  before <- .scale_before(plot, aesthetics, "fill")
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_fill_ordinal"))
  }
  plot <- .discrete_colour_scale(
    plot,
    "fill",
    .viridis_pal(option),
    name,
    breaks,
    labels,
    limits,
    na.value
  )
  plot <- .with_drop(plot, "fill", drop)
  .with_aesthetics(plot, "fill", aesthetics, before)
}

# A viridis `option` (a name or ggplot2's A-H letter) as a palette token,
# "viridis:<letter>" (":-1" appended for `direction = -1`), whose colours
# `.viridis_colours()` takes from viridisLite, as ggplot2's viridis scales do.
# An unknown option draws viridis, as viridisLite does.
.viridis_pal <- function(option, direction = 1) {
  letter <- switch(
    tolower(option),
    a = ,
    magma = "A",
    b = ,
    inferno = "B",
    c = ,
    plasma = "C",
    e = ,
    cividis = "E",
    f = ,
    rocket = "F",
    g = ,
    mako = "G",
    h = ,
    turbo = "H",
    "D"
  )
  paste0("viridis:", letter, if (direction == -1) ":-1")
}

.VIRIDIS_TOKEN <- "^viridis:[A-H](:-1)?$"

.is_viridis_pal <- function(x) {
  is.character(x) &&
    length(x) == 1L &&
    !is.na(x) &&
    grepl(.VIRIDIS_TOKEN, x)
}

# `n` colours of a viridis palette token (`.viridis_pal()`), evenly spaced
# along the map as `viridisLite::viridis()` gives them.
.viridis_colours <- function(x, n) {
  parts <- strsplit(x, ":", fixed = TRUE)[[1L]]
  direction <- if (length(parts) > 2L) -1 else 1
  cols <- viridisLite::viridis(n, option = parts[[2L]], direction = direction)
  # viridisLite appends an opaque alpha ("#440154FF"); keep plain hex
  substr(cols, 1L, 7L)
}

#' Viridis and ColorBrewer scales
#'
#' Named convenience constructors for popular palettes, easing migration from
#' ggplot2. They are thin wrappers over the `palette =` argument of
#' [scale_color_continuous()] / [scale_color_discrete()] (any
#' [grDevices::hcl.colors()] name works there directly).
#'
#' * `scale_*_viridis_c()` / `scale_*_viridis_d()` — the perceptually-uniform,
#'   colour-vision-deficient-safe viridis maps, continuous (`_c`) or discrete
#'   (`_d`), with viridisLite's colours as in ggplot2. `option` picks the map:
#'   `"magma"` (`"A"`), `"inferno"` (`"B"`), `"plasma"` (`"C"`), `"viridis"`
#'   (`"D"`), `"cividis"` (`"E"`), `"rocket"` (`"F"`), `"mako"` (`"G"`) or
#'   `"turbo"` (`"H"`); an unknown option draws viridis.
#' * `scale_*_brewer()` — a discrete ColorBrewer palette (sequential,
#'   diverging or qualitative, via [scales::pal_brewer()]);
#'   `scale_*_distiller()` — the same palette's 7-class ramp interpolated for
#'   continuous data. `palette` is a ColorBrewer name (`"Set1"`, `"Dark2"`,
#'   `"Paired"`, `"Blues"`, `"RdBu"`, `"Spectral"`, ...; matched ignoring case,
#'   spaces and punctuation, so `"Set 2"` is `"Set2"`) or an index into the
#'   palettes of `type`. Any other [grDevices::hcl.colors()] name (e.g.
#'   `"Batlow"`) is passed through unchanged, as by [scale_color_discrete()] /
#'   [scale_color_continuous()].
#'
#' @param plot A [PlotSpec].
#' @param option Which viridis map (see above).
#' @param palette A ColorBrewer palette name or index (see above), or a
#'   `grDevices::hcl.colors()` palette name.
#' @param type When `palette` is a number, which ColorBrewer family it indexes:
#'   `"seq"` (sequential), `"div"` (diverging) or `"qual"` (qualitative).
#' @param direction `1` keeps a ColorBrewer palette's order, `-1` reverses it.
#'   `scale_*_distiller()` defaults to `-1`, as in ggplot2, so high values are
#'   light. Ignored for non-ColorBrewer palette names.
#' @param name,breaks,labels As for [scale_color_continuous()]. As there,
#'   `scale_*_viridis_c()` and `scale_*_distiller()` read one string given in
#'   place of `option` or `palette` (and no `name`) as the title when it is no
#'   viridis option or ColorBrewer name: `scale_fill_viridis_c("Density")`.
#' @param limits,oob,na.value For the continuous scales (`_viridis_c()`,
#'   `_distiller()`), the mapped data range `c(min, max)`, what to do with
#'   values outside it (`"censor"`, `"squish"`, `"keep"` or a function; `NULL`,
#'   the default, censors) and the colour of missing values, as for
#'   [scale_color_continuous()].
#' @param drop For the discrete scales, drop factor levels that no row uses
#'   (default `TRUE`, as in ggplot2): they get no legend key and no palette
#'   entry, so the colours go to the levels that remain. `FALSE` keeps every
#'   level. `limits` overrides it.
#' @param aesthetics The aesthetics the scale sets: its own (`"colour"` or
#'   `"fill"`) by default, or both, `c("colour", "fill")`, to give colour and
#'   fill one scale, as ggplot2's `aesthetics` does. Both are
#'   trained on the values of both, so a level has one colour in either,
#'   as in ggplot2.
#' @return The modified [PlotSpec].
#' @seealso [scale_color_continuous()]
#' @examples
#' vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp) |> scale_color_viridis_c()
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, color = factor(cyl)) |>
#'   scale_color_brewer(palette = "Set1")
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, color = hp) |>
#'   scale_color_distiller(palette = "Spectral")
#' @name scale_viridis
NULL

#' @rdname scale_viridis
#' @export
scale_color_viridis_c <- function(
  plot,
  option = "viridis",
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  oob = NULL,
  aesthetics = "colour"
) {
  before <- .scale_before(plot, aesthetics, "colour")
  moved <- .title_given_first(
    option,
    name,
    function(o) tolower(o) %in% .VIRIDIS_OPTIONS,
    "viridis"
  )
  option <- moved$x
  name <- moved$name
  plot <- .continuous_colour_scale(
    plot,
    "color",
    .viridis_pal(option),
    name,
    breaks,
    labels,
    limits,
    na.value,
    oob
  )
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_viridis
#' @export
scale_color_viridis_d <- function(
  plot,
  option = "viridis",
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  drop = TRUE,
  aesthetics = "colour"
) {
  before <- .scale_before(plot, aesthetics, "colour")
  plot <- .colour_scale(
    plot,
    "color",
    "discrete",
    .viridis_pal(option),
    breaks,
    labels,
    name
  )
  plot <- .with_drop(plot, "color", drop)
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_viridis
#' @export
scale_fill_viridis_c <- function(
  plot,
  option = "viridis",
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  oob = NULL,
  aesthetics = "fill"
) {
  before <- .scale_before(plot, aesthetics, "fill")
  moved <- .title_given_first(
    option,
    name,
    function(o) tolower(o) %in% .VIRIDIS_OPTIONS,
    "viridis"
  )
  option <- moved$x
  name <- moved$name
  plot <- .continuous_colour_scale(
    plot,
    "fill",
    .viridis_pal(option),
    name,
    breaks,
    labels,
    limits,
    na.value,
    oob
  )
  .with_aesthetics(plot, "fill", aesthetics, before)
}

#' @rdname scale_viridis
#' @export
scale_fill_viridis_d <- function(
  plot,
  option = "viridis",
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  drop = TRUE,
  aesthetics = "fill"
) {
  before <- .scale_before(plot, aesthetics, "fill")
  plot <- .colour_scale(
    plot,
    "fill",
    "discrete",
    .viridis_pal(option),
    breaks,
    labels,
    name
  )
  plot <- .with_drop(plot, "fill", drop)
  .with_aesthetics(plot, "fill", aesthetics, before)
}

#' @rdname scale_viridis
#' @export
scale_color_brewer <- function(
  plot,
  palette = "Blues",
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  type = "seq",
  direction = 1,
  drop = TRUE,
  aesthetics = "colour"
) {
  before <- .scale_before(plot, aesthetics, "colour")
  palette <- .brewer_scale_palette(palette, type, direction, "discrete")
  plot <- .colour_scale(
    plot,
    "color",
    "discrete",
    palette,
    breaks,
    labels,
    name
  )
  plot <- .with_drop(plot, "color", drop)
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_viridis
#' @export
scale_fill_brewer <- function(
  plot,
  palette = "Blues",
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  type = "seq",
  direction = 1,
  drop = TRUE,
  aesthetics = "fill"
) {
  before <- .scale_before(plot, aesthetics, "fill")
  palette <- .brewer_scale_palette(palette, type, direction, "discrete")
  plot <- .colour_scale(plot, "fill", "discrete", palette, breaks, labels, name)
  plot <- .with_drop(plot, "fill", drop)
  .with_aesthetics(plot, "fill", aesthetics, before)
}

#' @rdname scale_viridis
#' @export
scale_color_distiller <- function(
  plot,
  palette = "Blues",
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  type = "seq",
  direction = -1,
  limits = NULL,
  na.value = NULL,
  oob = NULL,
  aesthetics = "colour"
) {
  before <- .scale_before(plot, aesthetics, "colour")
  moved <- .title_given_first(palette, name, .is_continuous_palette, "Blues")
  palette <- moved$x
  name <- moved$name
  palette <- .brewer_scale_palette(palette, type, direction, "continuous")
  plot <- .continuous_colour_scale(
    plot,
    "color",
    palette,
    name,
    breaks,
    labels,
    limits,
    na.value,
    oob
  )
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_viridis
#' @export
scale_fill_distiller <- function(
  plot,
  palette = "Blues",
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  type = "seq",
  direction = -1,
  limits = NULL,
  na.value = NULL,
  oob = NULL,
  aesthetics = "fill"
) {
  before <- .scale_before(plot, aesthetics, "fill")
  moved <- .title_given_first(palette, name, .is_continuous_palette, "Blues")
  palette <- moved$x
  name <- moved$name
  palette <- .brewer_scale_palette(palette, type, direction, "continuous")
  plot <- .continuous_colour_scale(
    plot,
    "fill",
    palette,
    name,
    breaks,
    labels,
    limits,
    na.value,
    oob
  )
  .with_aesthetics(plot, "fill", aesthetics, before)
}

# ColorBrewer palettes by family, in the order scales::pal_brewer() indexes them
# (so a numeric `palette` picks the same palette as in ggplot2).
.BREWER_PALS <- list(
  seq = c(
    "Blues",
    "BuGn",
    "BuPu",
    "GnBu",
    "Greens",
    "Greys",
    "Oranges",
    "OrRd",
    "PuBu",
    "PuBuGn",
    "PuRd",
    "Purples",
    "RdPu",
    "Reds",
    "YlGn",
    "YlGnBu",
    "YlOrBr",
    "YlOrRd"
  ),
  div = c(
    "BrBG",
    "PiYG",
    "PRGn",
    "PuOr",
    "RdBu",
    "RdGy",
    "RdYlBu",
    "RdYlGn",
    "Spectral"
  ),
  qual = c(
    "Accent",
    "Dark2",
    "Paired",
    "Pastel1",
    "Pastel2",
    "Set1",
    "Set2",
    "Set3"
  )
)

# The canonical ColorBrewer name `x` refers to (matched like hcl names: case,
# spaces and punctuation ignored), or NA when `x` is not one.
.brewer_name <- function(x) {
  if (!is.character(x) || length(x) != 1L || is.na(x)) {
    return(NA_character_)
  }
  all <- unlist(.BREWER_PALS, use.names = FALSE)
  all[match(.norm_pal(x), .norm_pal(all))]
}

# A discrete ColorBrewer palette is stored on the ScaleSpec as a plain string
# token, "brewer:<Name>" or "brewer:<Name>:reverse": the colours depend on the
# trained level count (ColorBrewer's 3-class Blues is not the first three of its
# 9-class Blues), so they are only drawn at compile time, by .discrete_colours().
# A string keeps the spec serializable.
.BREWER_TOKEN <- "^brewer:"
.is_brewer_pal <- function(x) {
  is.character(x) &&
    length(x) == 1L &&
    !is.na(x) &&
    (grepl(.BREWER_TOKEN, x) || !is.na(.brewer_name(x)))
}

# Split a brewer token (or bare ColorBrewer name) into its name and direction.
.brewer_parts <- function(x) {
  if (!grepl(.BREWER_TOKEN, x)) {
    return(list(name = .brewer_name(x), direction = 1))
  }
  parts <- strsplit(sub(.BREWER_TOKEN, "", x), ":", fixed = TRUE)[[1L]]
  name <- .brewer_name(parts[[1L]])
  if (is.na(name)) {
    cli::cli_abort("{.val {x}} is not a known ColorBrewer palette.")
  }
  rev <- length(parts) > 1L && identical(parts[[2L]], "reverse")
  list(name = name, direction = if (rev) -1 else 1)
}

# `k` discrete colours from a ColorBrewer palette. Past the palette's maximum
# the colours recycle, with a warning (ColorBrewer defines no more classes).
.brewer_colours <- function(palette, k) {
  if (k == 0L) {
    return(character())
  }
  bp <- .brewer_parts(palette)
  pal <- scales::pal_brewer(palette = bp$name, direction = bp$direction)
  max_k <- scales::palette_nlevels(pal)
  if (k <= max_k) {
    return(pal(k))
  }
  cli::cli_warn(c(
    "ColorBrewer palette {.val {bp$name}} has at most {max_k} colours.",
    i = "Its colours are recycled for the {k} levels."
  ))
  rep_len(pal(max_k), k)
}

# Continuous ramp stops for a ColorBrewer palette: its 7-class colours (as
# ggplot2's distiller uses), optionally reversed.
.brewer_stops <- function(palette, direction = NULL) {
  bp <- .brewer_parts(palette)
  scales::pal_brewer(
    palette = bp$name,
    direction = direction %||% bp$direction
  )(7L)
}

# Resolve the `palette` of scale_*_brewer() / scale_*_distiller(): a
# ColorBrewer name or index becomes a brewer token (discrete) or the 7-class
# ramp (continuous), honouring `direction`; any other value (an hcl.pals() name,
# colours) passes through unchanged.
.brewer_scale_palette <- function(
  palette,
  type,
  direction,
  scale_type,
  call = rlang::caller_env()
) {
  if (
    !is.numeric(direction) ||
      length(direction) != 1L ||
      !direction %in% c(-1, 1)
  ) {
    cli::cli_abort(
      "{.arg direction} must be {.val {1}} or {.val {-1}}.",
      call = call
    )
  }
  if (is.numeric(palette)) {
    type <- rlang::arg_match0(type, names(.BREWER_PALS), error_call = call)
    pals <- .BREWER_PALS[[type]]
    if (
      length(palette) != 1L ||
        is.na(palette) ||
        !palette %in% seq_along(pals)
    ) {
      cli::cli_abort(
        "A numeric {.arg palette} must be a whole number from 1 to {length(pals)} for {.code type = {.val {type}}}.",
        call = call
      )
    }
    name <- pals[[palette]]
  } else {
    name <- .brewer_name(palette)
  }
  if (is.na(name)) {
    return(palette)
  }
  if (identical(scale_type, "continuous")) {
    return(.brewer_stops(name, direction))
  }
  paste0("brewer:", name, if (direction == -1) ":reverse")
}

# British-spelling aliases: `colour` is honoured everywhere `color` is (the
# `mark_*()` encodings, `labs()`, `element_*()`), so the scale constructors take
# the alias too.
#' @rdname scale_color_continuous
#' @export
scale_colour_continuous <- scale_color_continuous

#' @rdname scale_color_continuous
#' @export
scale_colour_discrete <- scale_color_discrete

#' @rdname scale_color_continuous
#' @export
scale_colour_manual <- scale_color_manual

#' @rdname scale_color_continuous
#' @export
scale_colour_gradient <- scale_color_gradient

#' @rdname scale_color_continuous
#' @export
scale_colour_gradient2 <- scale_color_gradient2

#' @rdname scale_viridis
#' @export
scale_colour_viridis_c <- scale_color_viridis_c

#' @rdname scale_viridis
#' @export
scale_colour_viridis_d <- scale_color_viridis_d

#' @rdname scale_viridis
#' @export
scale_colour_brewer <- scale_color_brewer

#' @rdname scale_viridis
#' @export
scale_colour_distiller <- scale_color_distiller

# A vector of labels a scale can take, one per break or level: text, numbers,
# a factor, a plotmath `expression()`, or a list of rich labels or quoted
# calls.
.is_label_vector <- function(x) {
  is.character(x) ||
    is.numeric(x) ||
    is.factor(x) ||
    is.expression(x) ||
    .is_rich_list(x) ||
    .is_language_list(x)
}

# Check a legend scale's `labels`: `NULL`, a vector (one per break), or a
# labelling function of the breaks.
.check_legend_labels <- function(labels) {
  if (
    !.labels_unset(labels) &&
      !is.function(labels) &&
      !.is_label_vector(labels) &&
      !is.list(labels)
  ) {
    cli::cli_abort(
      "{.arg labels} must be a vector, a function, or {.code NULL}."
    )
  }
  invisible(labels)
}

# The shared engine behind the continuous output-range scales (size / alpha /
# edge_width / edge_alpha): validate the data `limits` and the output `range`
# (non-negative, and <= `upper` when the aesthetic is bounded like opacity), then
# declare a continuous scale for `aesthetic`. `type` is "radius" for
# `scale_radius()`, which maps a size linearly rather than by area.
.continuous_range_scale <- function(
  plot,
  aesthetic,
  range,
  limits,
  breaks,
  name,
  upper = NULL,
  oob = NULL,
  labels = waiver(),
  type = "continuous"
) {
  .check_plot(plot)
  .check_continuous_limits(limits, "limits", numeric = TRUE)
  .check_continuous_limits(
    range,
    "range",
    numeric = TRUE,
    lower = 0,
    upper = upper
  )
  .check_legend_labels(labels)
  .add_scale(
    plot,
    ScaleSpec(
      aesthetic = aesthetic,
      type = type,
      domain = limits,
      range = range,
      breaks = .scale_breaks_arg(breaks),
      labels = .scale_labels_arg(labels),
      name = .scale_name(name),
      oob = .check_oob(oob)
    )
  )
}

#' Size scale
#'
#' Declare the scale for a mapped `size` aesthetic: data values map to the
#' marker's **area** over a point-size `range` (in mm), as in ggplot2, so the
#' size grows with the square root of the rescaled value and a value halfway
#' through the data has its area halfway between the two ends. A size legend is
#' drawn automatically. [scale_radius()] maps the values linearly to the size
#' instead, and [scale_size_area()] makes the area proportional to the value
#' itself, with 0 at size 0.
#'
#' A factor, character or logical mapped to `size` gets a discrete scale: the
#' levels spread evenly (by area) over `range` (default `c(2, 6)`, as in
#' ggplot2), the legend keys are the levels,
#' and `breaks` picks which of them it shows. As in ggplot2, an unordered
#' variable warns that size is not advised for it; an ordered factor does not.
#'
#' @param plot A [PlotSpec].
#' @param range Numeric length-2 output size range in mm (in points for the
#'   font size of text and label marks), or `NULL` for the
#'   default `c(1, 6)` (`c(2, 6)` for the discrete forms), as in ggplot2.
#' @param limits Numeric length-2 data domain, or `NULL` to train from the data.
#' @param breaks Explicit legend breaks, [waiver()] (the default) to compute
#'   them, `NULL` for no legend, or a function, such as
#'   [scales::breaks_width()], given the scale's limits that returns them.
#' @param labels Legend labels: a vector (one per break) or a labelling
#'   function of the breaks, such as [scales::label_comma()]; [waiver()] (the
#'   default) computes them and `NULL` hides them. For
#'   `scale_size_binned()` they label the breaks between the classes, as
#'   in [scale_color_steps()]; for the discrete forms, one label per key or
#'   a function of the levels.
#' @param name Legend title. The default, [waiver()], derives it from the
#'   encoding; `NULL` draws none.
#' @param oob What to do with values outside `limits`: `"censor"` (they get
#'   no size, so the mark is not drawn and the row is removed with a
#'   "Removed n rows" warning), `"squish"` (the size of the nearest limit),
#'   `"keep"` (extrapolated past the range), or a `function(x, range)`.
#'   `NULL` (default) censors, as in ggplot2.
#' @return The modified [PlotSpec].
#' @examples
#' vplot(mtcars) |> mark_point(x = wt, y = mpg, size = hp) |> scale_size(range = c(1, 8))
#' @export
scale_size <- function(
  plot,
  range = NULL,
  limits = NULL,
  breaks = waiver(),
  name = waiver(),
  oob = NULL,
  labels = waiver()
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_size"))
  }
  .continuous_range_scale(
    plot,
    "size",
    range,
    limits,
    breaks,
    name,
    oob = oob,
    labels = labels
  )
}

#' @rdname scale_size
#'
#' @description
#' `scale_size_area()` maps the data value to the marker's **area** rather than
#' its radius, with value `0` at size `0` — the perceptually honest default for
#' bubble charts (a value twice as large looks twice as big in ink). `max_size`
#' is the size (mm) of the largest value.
#'
#' @param max_size For `scale_size_area()`, the point size (mm) of the largest
#'   value.
#' @examples
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, size = hp) |>
#'   scale_size_area(max_size = 10)
#' @export
scale_size_area <- function(
  plot,
  max_size = 6,
  limits = NULL,
  breaks = waiver(),
  name = waiver(),
  labels = waiver()
) {
  .check_plot(plot)
  .check_continuous_limits(limits, "limits", numeric = TRUE)
  .check_dim(max_size, "max_size")
  .check_legend_labels(labels)
  .add_scale(
    plot,
    ScaleSpec(
      aesthetic = "size",
      type = "area",
      domain = limits,
      range = c(0, as.numeric(max_size)),
      breaks = .scale_breaks_arg(breaks),
      labels = .scale_labels_arg(labels),
      name = .scale_name(name)
    )
  )
}

#' @rdname scale_size
#' @export
scale_size_continuous <- scale_size

#' @rdname scale_size
#'
#' @description
#' `scale_radius()` maps the value linearly to the marker size (its radius),
#' as ggplot2's `scale_radius()`: a value halfway through the data gets the
#' size halfway through `range`, so its area is less than half way.
#' @export
scale_radius <- function(
  plot,
  range = c(1, 6),
  limits = NULL,
  breaks = waiver(),
  name = waiver(),
  oob = NULL,
  labels = waiver()
) {
  .continuous_range_scale(
    plot,
    "size",
    range,
    limits,
    breaks,
    name,
    oob = oob,
    labels = labels,
    type = "radius"
  )
}

#' @rdname scale_size
#'
#' @description
#' `scale_size_binned()` cuts the variable into classes and gives each class
#' one size, the size of its centre on an area scale (as ggplot2's
#' `scale_size_binned()`); the legend keys the classes. Without `breaks` the
#' class boundaries are `n.breaks` "nice" values inside the data range, and the
#' outer classes are widened to whole bins, as in ggplot2.
#'
#' @param n.breaks For `scale_size_binned()`, the approximate number of class
#'   boundaries (default 5) when `breaks` is not given.
#' @param show.limits For `scale_size_binned()`, also label the outer class
#'   boundaries (the limits), as [scale_color_steps()]'s `show.limits`
#'   (default `FALSE`).
#' @export
scale_size_binned <- function(
  plot,
  range = NULL,
  limits = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  n.breaks = NULL,
  show.limits = FALSE
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_size_binned"))
  }
  .check_plot(plot)
  .check_continuous_limits(limits, "limits", numeric = TRUE)
  .check_continuous_limits(range, "range", numeric = TRUE, lower = 0)
  .check_binned_args(n.breaks, "extended")
  .check_show_limits(show.limits)
  .add_scale(
    plot,
    ScaleSpec(
      aesthetic = "size",
      type = "binned",
      domain = limits,
      range = range,
      breaks = .scale_breaks_arg(breaks),
      labels = .scale_labels_arg(labels),
      style = "extended",
      n = n.breaks,
      name = .scale_name(name),
      show_limits = show.limits
    )
  )
}

#' @rdname scale_size
#'
#' @description
#' `scale_size_manual()` sets the size (mm) of each level of a discrete
#' variable directly via `values` (named values match levels by name).
#' `scale_size_discrete()` / `scale_size_ordinal()` spread the levels evenly
#' (by area) over `range`; the discrete form warns that size is not advised for
#' an unordered variable, the ordinal form does not.
#'
#' @param values For `scale_size_manual()`, the sizes in mm, one per level (or
#'   named by level, when the names are the default `limits`: a level with no
#'   size gets no legend key, as in ggplot2). Unnamed sizes given with
#'   explicit `breaks` pair with the breaks in order.
#' @param na.value For the discrete forms, the size drawn for missing values,
#'   or `NULL` to drop them.
#' @param drop For the discrete forms, drop factor levels that no row uses
#'   (default `TRUE`, as in ggplot2): they get no legend key and no size, so the
#'   range is spread over the levels that remain. `FALSE` keeps every level.
#'   `limits` overrides it.
#' @examples
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, size = factor(cyl)) |>
#'   scale_size_manual(values = c(2, 4, 8))
#' @export
scale_size_manual <- function(
  plot,
  values,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
) {
  .check_manual_present(values)
  plot <- .discrete_range_scale(
    plot,
    "size",
    "discrete",
    values = .name_values_by_breaks(
      .check_manual_numbers(values, lower = 0),
      breaks
    ),
    breaks = breaks,
    labels = labels,
    name = name,
    limits = limits,
    na_value = na.value
  )
  .with_drop(plot, "size", drop)
}

#' @rdname scale_size
#' @export
scale_size_discrete <- function(
  plot,
  range = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_size_discrete"))
  }
  plot <- .discrete_range_scale(
    plot,
    "size",
    "discrete",
    range = range,
    breaks = breaks,
    labels = labels,
    name = name,
    limits = limits,
    na_value = na.value
  )
  .with_drop(plot, "size", drop)
}

#' @rdname scale_size
#' @export
scale_size_ordinal <- function(
  plot,
  range = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_size_ordinal"))
  }
  plot <- .discrete_range_scale(
    plot,
    "size",
    "ordinal",
    range = range,
    breaks = breaks,
    labels = labels,
    name = name,
    limits = limits,
    na_value = na.value
  )
  .with_drop(plot, "size", drop)
}

# The shared engine behind the discrete size / alpha scales: manual `values`,
# or levels spread over an output `range`; `type` "ordinal" never warns that
# the aesthetic implies an order.
.discrete_range_scale <- function(
  plot,
  aesthetic,
  type,
  values = NULL,
  range = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na_value = NULL,
  upper = NULL,
  call = rlang::caller_env()
) {
  .check_plot(plot)
  .check_manual_labels(labels, call = call)
  .check_continuous_limits(
    range,
    "range",
    numeric = TRUE,
    lower = 0,
    upper = upper,
    call = call
  )
  if (!is.null(na_value)) {
    na_value <- .check_manual_numbers(
      na_value,
      "na.value",
      lower = 0,
      upper = upper,
      call = call
    )
  }
  .add_scale(
    plot,
    ScaleSpec(
      aesthetic = aesthetic,
      type = type,
      palette = values,
      range = range,
      breaks = .scale_breaks_arg(breaks),
      labels = .scale_labels_arg(labels),
      name = .scale_name(name),
      domain = .check_discrete_limits(limits, call = call),
      na_value = na_value
    )
  )
}

# Numeric manual values (sizes, opacities), each within [lower, upper].
.check_manual_numbers <- function(
  x,
  arg = "values",
  lower = NULL,
  upper = NULL,
  call = rlang::caller_env()
) {
  if (!is.numeric(x) || anyNA(x)) {
    cli::cli_abort(
      "{.arg {arg}} must be numeric, without missing values.",
      call = call
    )
  }
  if (
    (!is.null(lower) && any(x < lower)) || (!is.null(upper) && any(x > upper))
  ) {
    cli::cli_abort(
      "{.arg {arg}} must lie in [{lower %||% -Inf}, {upper %||% Inf}].",
      call = call
    )
  }
  x
}

#' Line-width scale
#'
#' Declare the scale for a mapped `linewidth` aesthetic on a stroked or
#' outlined mark -- `mark_line()`, `mark_segment()`, `mark_bar()`,
#' `mark_polygon()` and the others. Data values are rescaled
#' linearly onto a line-width `range` (in `lwd` units, as everywhere else in the
#' package) and a line-width legend is drawn automatically.
#'
#' On `mark_line()` and `mark_step()`, a mapped `linewidth` draws each series as
#' **one continuous stroke whose width tapers smoothly** between the values at
#' its vertices (via vellum's `vl_lines_grob(lwd_profile = )`). The stroke is built
#' as a filled outline at render time, so it looks the same in PNG, SVG and PDF
#' and stays one element per series in [vellum::vl_scene_model()] and the SVG. A
#' constant `linewidth =` is unaffected and still draws an ordinary stroke.
#'
#' A tapered stroke has one colour and no dash pattern, so a series falls back to
#' **one segment per span** -- each at the mean of its two endpoint widths, so
#' the width steps at every vertex -- when it also maps a continuous colour that
#' varies along the series (each segment then takes its own colour), uses a dashed or dotted `linetype`, is
#' drawn with a sketch theme, or has a missing width. That fallback emits one
#' path element per segment, worth knowing before combining those with tens of
#' thousands of rows. `mark_segment()` is already one element per row and takes
#' one width per segment.
#'
#' The other marks draw one width per element or group, as ggplot2 does: each
#' bar, tile, rectangle, hexagon, error bar, cross-bar (whose middle line is
#' 2.5 times its outline), rule and rug tick its own row's width, and each
#' polygon, hull, ellipse, area or ribbon outline, smooth, contour and sf
#' feature its group's. An area or ribbon is one polygon, so its width may not
#' vary along it, as in ggplot2. On these marks a missing width strokes no
#' outline, and the fill is still drawn.
#'
#' A mapped `linewidth` on any mark trains this scale, except on the graph edges
#' of `mark_edges()`, `mark_edge_bundle()` and `mark_flow_map()`, which train
#' [scale_edge_width()] instead: an edge's
#' width is trained and legended independently of the line-width scale. That also
#' means `guides(linewidth = )` and `lims(linewidth = )` address *this* scale;
#' use `guides(edge_width = )` / `lims(edge_width = )` for a graph's edges.
#'
#' A missing (`NA`) width inside a series takes its segment's width from
#' whichever endpoint is known, so one missing value thins the line rather than
#' erasing the two segments that meet at it. A segment missing a width at both
#' ends is dropped. (A series with a missing width is drawn per segment, as
#' above.) Missing widths at either end of a series are removed with a
#' "Removed n rows" warning, as ggplot2 removes them, and so is a segment
#' (`mark_segment()`) without a width.
#'
#' @param plot A [PlotSpec].
#' @param range Output line-width range `c(min, max)`, or `NULL` for the
#'   default `c(0.5, 4)`.
#' @param limits Data limits `c(min, max)`, or `NULL` to train from the data.
#' @param breaks Explicit legend breaks, [waiver()] (the default) to compute
#'   them, `NULL` for no legend, or a function, such as
#'   [scales::breaks_width()], given the scale's limits that returns them.
#' @param labels Legend labels: a vector (one per break) or a labelling
#'   function of the breaks, such as [scales::label_comma()]; [waiver()] (the
#'   default) computes them and `NULL` hides them.
#' @param name Legend title. The default, [waiver()], derives it from the
#'   encoding; `NULL` draws none.
#' @param oob What to do with values outside `limits`: `"censor"` (the
#'   default, as in ggplot2: the width is missing, see above), `"squish"`
#'   (the width of the nearest limit), `"keep"` (extrapolated past the
#'   range), or a `function(x, range)`.
#' @return The modified [PlotSpec].
#' @seealso [mark_line()], [mark_step()], [mark_segment()], [scale_edge_width()]
#' @examples
#' vplot(pressure) |>
#'   mark_line(x = temperature, y = pressure, linewidth = pressure) |>
#'   scale_linewidth(range = c(0.5, 5))
#' @export
scale_linewidth <- function(
  plot,
  range = NULL,
  limits = NULL,
  breaks = waiver(),
  name = waiver(),
  labels = waiver(),
  oob = NULL
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_linewidth"))
  }
  .continuous_range_scale(
    plot,
    "linewidth",
    range,
    limits,
    breaks,
    name,
    oob = oob,
    labels = labels
  )
}

#' @rdname scale_linewidth
#' @export
scale_linewidth_continuous <- scale_linewidth

#' @rdname scale_linewidth
#'
#' @description
#' A factor, character or logical mapped to `linewidth` trains a discrete
#' scale, as in ggplot2. `scale_linewidth_manual()` sets the width of each
#' level directly via `values` (named values match levels by name).
#' `scale_linewidth_discrete()` / `scale_linewidth_ordinal()` spread the levels
#' evenly over `range` (default `c(1, 4)`); the discrete form, also
#' the default for categorical data, warns that a line width is not advised
#' for an unordered variable, the ordinal form does not.
#' `scale_linewidth_identity()` draws the data values as the widths, with no
#' legend.
#'
#' @param values For `scale_linewidth_manual()`, the widths, one per level (or
#'   named by level: a level with no width gets no legend key, as in ggplot2).
#'   Unnamed widths given with explicit `breaks` pair with the breaks in order.
#' @param na.value For the discrete forms, the width drawn for missing values,
#'   or `NULL` to draw none.
#' @param drop For the discrete forms, drop factor levels that no row uses
#'   (default `TRUE`, as in ggplot2): they get no legend key and no width, so
#'   the range is spread over the levels that remain. `FALSE` keeps every
#'   level. `limits` overrides it.
#' @examples
#' df <- data.frame(x = rep(1:5, 3), y = c(1:5, 2:6, 3:7), g = rep(c("a", "b", "c"), each = 5))
#' vplot(df) |>
#'   mark_line(x = x, y = y, linewidth = g) |>
#'   scale_linewidth_manual(values = c(a = 0.5, b = 1.5, c = 3))
#' @export
scale_linewidth_manual <- function(
  plot,
  values,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
) {
  .check_manual_present(values)
  plot <- .discrete_range_scale(
    plot,
    "linewidth",
    "discrete",
    values = .name_values_by_breaks(
      .check_manual_numbers(values, lower = 0),
      breaks
    ),
    breaks = breaks,
    labels = labels,
    name = name,
    limits = limits,
    na_value = na.value
  )
  .with_drop(plot, "linewidth", drop)
}

#' @rdname scale_linewidth
#' @export
scale_linewidth_discrete <- function(
  plot,
  range = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_linewidth_discrete"))
  }
  plot <- .discrete_range_scale(
    plot,
    "linewidth",
    "discrete",
    range = range,
    breaks = breaks,
    labels = labels,
    name = name,
    limits = limits,
    na_value = na.value
  )
  .with_drop(plot, "linewidth", drop)
}

#' @rdname scale_linewidth
#' @export
scale_linewidth_ordinal <- function(
  plot,
  range = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_linewidth_ordinal"))
  }
  plot <- .discrete_range_scale(
    plot,
    "linewidth",
    "ordinal",
    range = range,
    breaks = breaks,
    labels = labels,
    name = name,
    limits = limits,
    na_value = na.value
  )
  .with_drop(plot, "linewidth", drop)
}

#' @rdname scale_linewidth
#' @export
scale_linewidth_identity <- function(plot) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_linewidth_identity"))
  }
  .check_plot(plot)
  .add_scale(plot, ScaleSpec(aesthetic = "linewidth", type = "identity"))
}

#' Edge-width scale
#'
#' Declare the scale for a mapped edge `linewidth` aesthetic (e.g.
#' `mark_edges(linewidth = weight)` on a [vgraph()] plot). The data range is
#' rescaled to a line-width range and an edge-width legend is drawn automatically.
#'
#' @param plot A [PlotSpec].
#' @param range Output line-width range `c(min, max)`, or `NULL` for the
#'   default `c(0.3, 3)`.
#' @param limits Data limits `c(min, max)`, or `NULL` to train from the data.
#' @param breaks Explicit legend breaks, [waiver()] (the default) to compute
#'   them, `NULL` for no legend, or a function, such as
#'   [scales::breaks_width()], given the scale's limits that returns them.
#' @param name Legend title. The default, [waiver()], derives it from the
#'   encoding; `NULL` draws none.
#' @param oob What to do with values outside `limits`: `"censor"` (the edge
#'   gets no width and is not drawn), `"squish"` (the width of the nearest
#'   limit), `"keep"` (extrapolated past the range), or a `function(x, range)`.
#'   `NULL` (default) censors, as in ggraph.
#' @return The modified [PlotSpec].
#' @seealso [mark_edges()], [vgraph()]
#' @examples
#' \dontrun{
#' g <- igraph::sample_gnp(20, 0.2)
#' g <- igraph::set_edge_attr(g, "w", value = runif(igraph::ecount(g)))
#' vgraph(g) |> mark_edges(linewidth = w) |> mark_nodes() |> scale_edge_width(range = c(0.3, 4))
#' }
#' @export
scale_edge_width <- function(
  plot,
  range = NULL,
  limits = NULL,
  breaks = waiver(),
  name = waiver(),
  oob = NULL
) {
  .continuous_range_scale(
    plot,
    "edge_width",
    range,
    limits,
    breaks,
    name,
    oob = oob
  )
}

#' Edge colour / alpha / line-type scales
#'
#' Declare the scale for a mapped edge aesthetic on a [vgraph()] plot -- the
#' colour (`mark_edges(color = )`), opacity (`alpha = `), or line type
#' (`linetype = `) of the edges. These are the edge counterparts of
#' [scale_color_continuous()] / [scale_alpha()] / [scale_linetype()]: an edge
#' aesthetic is trained and legended **independently of the node scales**, so a
#' figure can map, say, node fill to a discrete community *and* edge colour to a
#' continuous weight without the two collapsing into one legend. Each draws its
#' own legend automatically.
#'
#' `scale_edge_color()` infers discrete vs continuous from the mapped data (a
#' factor/character trains a discrete swatch legend; a number a colour bar), the
#' same as the node colour scale. `scale_edge_colour()` is a British-spelling
#' alias.
#'
#' @param plot A [PlotSpec], normally from [vgraph()].
#' @param palette For `scale_edge_color()`, a vector of colours or a single
#'   palette name (as in [scale_color_continuous()]); `NULL` for a default.
#' @param values For `scale_edge_linetype()`, a character vector of line types
#'   (as in [scale_linetype()]); `NULL` for the default palette.
#' @param range For `scale_edge_alpha()`, the output opacity range `c(min, max)`,
#'   or `NULL` for the default.
#' @param limits,breaks,labels Data limits, explicit legend breaks, and explicit
#'   labels. `limits` derives from the data when `NULL`; `breaks` and `labels`
#'   do when [waiver()] (the default). `breaks = NULL` drops the legend and
#'   `labels = NULL` hides the labels.
#' @param midpoint For `scale_edge_color()`, the data value placed at the ramp's
#'   midpoint (a diverging scale); `NULL` for an ordinary ramp.
#' @param name Legend title. The default, [waiver()], derives it from the
#'   encoding; `NULL` draws none.
#' @param oob For `scale_edge_alpha()`, what to do with values outside
#'   `limits`: `"censor"` (the edge is drawn opaque), `"squish"` (the opacity
#'   of the nearest limit), `"keep"` (extrapolated past the range), or a
#'   `function(x, range)`. `NULL` (default) censors, as in ggraph.
#' @return The modified [PlotSpec].
#' @seealso [mark_edges()], [scale_edge_width()], [vgraph()]
#' @examples
#' \dontrun{
#' g <- igraph::make_graph("Zachary")
#' g <- igraph::set_edge_attr(g, "w", value = runif(igraph::ecount(g)))
#' vgraph(g) |>
#'   mark_edges(color = w) |>
#'   mark_nodes(fill = factor(igraph::membership(igraph::cluster_louvain(g)))) |>
#'   scale_edge_color(palette = "Grays")
#' }
#' @name scale_edge
NULL

#' @rdname scale_edge
#' @export
scale_edge_color <- function(
  plot,
  palette = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  midpoint = NULL
) {
  .colour_scale(
    plot,
    "edge_color",
    "",
    palette,
    breaks,
    labels,
    name,
    midpoint = midpoint
  )
}

#' @rdname scale_edge
#' @export
scale_edge_colour <- scale_edge_color

#' @rdname scale_edge
#' @export
scale_edge_alpha <- function(
  plot,
  range = NULL,
  limits = NULL,
  breaks = waiver(),
  name = waiver(),
  oob = NULL
) {
  .continuous_range_scale(
    plot,
    "edge_alpha",
    range,
    limits,
    breaks,
    name,
    upper = 1,
    oob = oob
  )
}

# The shared engine behind the discrete-palette scales (shape / linetype /
# edge_linetype, and their `_manual()` forms): validate `values` against the
# aesthetic's fixed palette, then declare a discrete scale. `breaks` picks the
# levels the legend shows, `labels` relabels them, `limits` fixes the level set
# (data outside it draws as `na.value`) and `na_value` is the value drawn for
# missing data. Named `values` are matched to levels by name.
.discrete_palette_scale <- function(
  plot,
  aesthetic,
  values,
  valid,
  noun,
  name,
  svg_ok = FALSE,
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  na_value = NULL,
  call = rlang::caller_env()
) {
  .check_plot(plot)
  .check_manual_labels(labels, call = call)
  for (v in list(values, na_value)) {
    if (is.null(v)) {
      next
    }
    # NA is a level (or missing value) drawn with no mark, as in ggplot2
    bad <- setdiff(as.character(v[!is.na(v)]), valid)
    # For `shape`, a value that is not a built-in marker is an SVG icon -- a
    # `.svg` file, or a path `d` (which begins with a moveto). Both are
    # legitimate, so don't reject them; a genuine typo still errors.
    if (svg_ok && length(bad)) {
      is_svg <- grepl("\\.svg$", bad, ignore.case = TRUE) |
        grepl("^\\s*[Mm][\\s0-9.,+-]", bad, perl = TRUE)
      bad <- bad[!is_svg]
    }
    if (length(bad)) {
      # Pluralise the noun in R (the count governs, not cli's `{?s}` which would
      # attach to the length-1 `{noun}` interpolation before it).
      label <- if (length(bad) > 1L) paste0(noun, "s") else noun
      cli::cli_abort(
        c(
          "Unknown {label} in {.arg values}: {.val {bad}}.",
          i = "Use {.or {.val {valid}}}."
        ),
        call = call
      )
    }
  }
  .add_scale(
    plot,
    ScaleSpec(
      aesthetic = aesthetic,
      type = "discrete",
      palette = values,
      name = .scale_name(name),
      breaks = .scale_breaks_arg(breaks),
      labels = .scale_labels_arg(labels),
      domain = .check_discrete_limits(limits, call = call),
      na_value = na_value
    )
  )
}

# `labels` of a discrete (manual) scale: NULL, a vector (one per shown break,
# or named by level), or a function of the shown levels.
.check_manual_labels <- function(labels, call = rlang::caller_env()) {
  if (
    !.labels_unset(labels) &&
      !is.function(labels) &&
      !.is_label_vector(labels)
  ) {
    cli::cli_abort(
      "{.arg labels} must be a character vector, a list of labels, an expression, a function, or {.code NULL}.",
      call = call
    )
  }
  invisible(labels)
}

# `limits` of a discrete scale: NULL or the levels (a character vector or a
# factor, whose levels are taken in order).
.check_discrete_limits <- function(limits, call = rlang::caller_env()) {
  if (is.null(limits)) {
    return(NULL)
  }
  if (is.factor(limits)) {
    limits <- levels(limits)
  }
  if (!is.atomic(limits) || !length(limits)) {
    cli::cli_abort(
      "{.arg limits} must be a vector of levels or {.code NULL}.",
      call = call
    )
  }
  as.character(limits)
}

# The levels a discrete legend scale trains: its `limits` when set, else the
# data's levels in factor order. As in ggplot2, a factor level no row uses is
# dropped (`drop = TRUE`, the default), so it gets neither a legend key nor a
# palette colour -- the colours go to the levels that remain; the
# scale's `drop = FALSE` keeps every level. `values` pools every panel, so a
# level used in only some facet panels stays. A manual scale whose `values`
# are named keeps only the levels it names, as ggplot2's default limits for a
# named manual palette do: a level it gives no value is drawn in `na.value`
# and gets no legend key. As there, a palette with only some values named is
# a named one (the unnamed values go unused).
.discrete_scale_levels <- function(scalespec, values) {
  dom <- if (!is.null(scalespec)) scalespec@domain else NULL
  if (is.character(dom) || is.factor(dom)) {
    # NA named in `limits` is a level at its place in them, drawn in the
    # scale's `na.value`, as ggplot2 places it; at the end it is the
    # legend's NA key (`.discrete_na_key()`), which draws the same
    return(.trailing_na_dropped(as.character(dom)))
  }
  levs <- .cat_levels(values)
  if (is.null(scalespec) || !isFALSE(scalespec@drop)) {
    vals <- if (is.list(values)) values else list(values)
    seen <- unique(unlist(lapply(vals, as.character), use.names = FALSE))
    levs <- levs[levs %in% seen]
  }
  named <- .named_palette_levels(scalespec)
  if (!is.null(named)) {
    # (an explicit NA level stays, drawn in `na.value` at its place, as
    # ggplot2 keys it)
    shared <- levs[levs %in% named | is.na(levs)]
    # ggplot2's limits keep NA, so a column with missing values never warns
    has_na <- anyNA(unlist(values, use.names = FALSE))
    if (length(levs) && !any(levs %in% named) && !has_na) {
      cli::cli_warn(
        c(
          "No shared levels found between {.code names(values)} of the manual
          scale and the data's {.field {scalespec@aesthetic}} values."
        ),
        class = "vellumplot_manual_no_shared_levels"
      )
    }
    levs <- shared
  }
  levs
}

# The names of a manual scale's `values` (an atomic vector: colours, shapes,
# line types, sizes or opacities) when any value is named, else NULL.
.named_palette_levels <- function(scalespec) {
  pal <- if (!is.null(scalespec)) scalespec@palette else NULL
  if (!is.atomic(pal)) {
    return(NULL)
  }
  .palette_names(pal)
}

# The non-empty names of a palette, or NULL when it names no value. As in
# ggplot2, a palette that names any value is looked up by name.
.palette_names <- function(pal) {
  nms <- names(pal)
  nms <- nms[!is.na(nms) & nzchar(nms)]
  if (length(nms)) nms
}

# `scalespec` with a breaks function replaced by the breaks it gives for the
# scale's `levels`: ggplot2 calls a discrete scale's breaks function with its
# limits. A function that returns NULL leaves no breaks.
.with_discrete_breaks <- function(scalespec, levels) {
  if (is.null(scalespec) || !is.function(scalespec@breaks)) {
    return(scalespec)
  }
  scalespec@breaks <- scalespec@breaks(levels) %||% character()
  scalespec
}

# The legend keys of a discrete scale: the levels `breaks` selects (unknown
# breaks dropped; all levels by default) and their labels -- from a function of
# the levels, a vector named by level (unnamed levels keep their name), or a
# plain vector with one entry per break (per shown key without `breaks`).
.discrete_legend_keys <- function(scalespec, all_levels, aes) {
  ub <- if (!is.null(scalespec)) scalespec@breaks else NULL
  levels <- if (is.null(ub)) {
    all_levels
  } else {
    ub <- as.character(ub)
    ub[ub %in% all_levels]
  }
  ul <- if (!is.null(scalespec)) scalespec@labels else NULL
  # named breaks with no labels label their keys by their names, as in
  # ggplot2 (a break without a name gets an empty label)
  named_ub <- if (!is.null(scalespec)) scalespec@breaks
  if (is.null(ul) && !is.null(names(named_ub))) {
    nm <- names(named_ub)
    nm[is.na(nm)] <- ""
    ul <- nm[match(levels, as.character(named_ub))]
  }
  if (is.function(ul)) {
    ul <- ul(levels)
  } else if (!is.null(names(ul))) {
    hit <- levels %in% names(ul)
    vals <- .label_values(ul)
    names(vals) <- names(ul)
    ul <- .splice_labels(levels, hit, unname(vals[levels[hit]]))
  } else if (!is.null(ul) && !is.null(ub) && !.labels_hidden(ul)) {
    # one label per given break: a break that is not a level goes with its
    # label, as in ggplot2
    ul <- .match_labels(ul, ub, aes)[ub %in% all_levels]
  }
  list(
    levels = levels,
    labels = .match_labels(ul, levels, aes) %||% .na_level_text(levels)
  )
}

# Levels as text, an NA level (an explicit NA factor level, or NA in
# `limits`) as "NA", as ggplot2 labels it.
.na_level_text <- function(levels) {
  levels[is.na(levels)] <- "NA"
  levels
}

# `levels` without the NAs at their end: missing values that come last are
# the scale's trailing NA level or key, drawn after the levels anyway.
.trailing_na_dropped <- function(levels) {
  n <- length(levels)
  while (n > 0L && is.na(levels[n])) {
    n <- n - 1L
  }
  levels[seq_len(n)]
}

# The levels a discrete scale's palette spans: every level but an NA one,
# which takes the scale's `na.value` instead, as in ggplot2.
.palette_levels <- function(levels) {
  levels[!is.na(levels)]
}

# Palette values for `levels`: a vector that names any value is looked up by
# name (an unmatched level gets NA, drawn as the scale's `na.value`; an
# unnamed value goes unused, as in ggplot2); an unnamed one is taken in
# order. The caller has already checked there are enough values.
.palette_for_levels <- function(pal, levels) {
  if (!is.null(.palette_names(pal))) {
    return(unname(pal[match(levels, names(pal))]))
  }
  rep_len(unname(pal), length(levels))
}

# ggplot2's numeric shape codes (R `pch`) as vellum marker names. The open
# codes 0-14 become "<marker> open" (stroke only, in the point colour), the
# solid codes 15-20 a marker filled with the point colour, and the bordered
# codes 21-25 "<marker> filled" (`fill` inside a `color` outline), as ggplot2
# draws them. Of the solid codes R outlines only 19 and 20, so 15-18
# are "<marker> bare" (no outline), and 20, the bullet, is "circle small" (2/3
# the size of 19). Composite open glyphs (7, 9-14) take the nearest
# open marker; 3 and 4 are the line glyphs "plus" and "cross"; the asterisk (8)
# is an open star. Unknown codes are circles.
.pch_to_shape <- function(x) {
  if (!is.numeric(x)) {
    return(x)
  }
  map <- c(
    "0" = "square open",
    "1" = "circle open",
    "2" = "triangle open",
    "3" = "plus open",
    "4" = "cross open",
    "5" = "diamond open",
    "6" = "triangle_down open",
    "7" = "square_cross open",
    "8" = "asterisk open",
    "9" = "diamond_plus open",
    "10" = "circle_plus open",
    "11" = "triangles open",
    "12" = "square_plus open",
    "13" = "circle_cross open",
    "14" = "square_triangle open",
    "15" = "square bare",
    "16" = "circle bare",
    "17" = "triangle bare",
    "18" = "diamond bare",
    "19" = "circle",
    "20" = "circle small",
    "21" = "circle filled",
    "22" = "square filled",
    "23" = "diamond filled",
    "24" = "triangle filled",
    "25" = "triangle_down filled"
  )
  out <- unname(map[as.character(x)])
  out[is.na(out)] <- "circle"
  names(out) <- names(x)
  out
}

# Every built-in shape name a scale accepts: the markers and their open and
# bordered variants, and the outline-free and small solid ones the
# pch codes 15-18 and 20 name, and the composite markers of pch
# 7-14.
.SHAPE_VALID <- c(
  .SHAPE_PALETTE,
  paste(.SHAPE_PALETTE, "open"),
  paste(.SHAPE_PALETTE, "filled"),
  paste(.SHAPE_PALETTE, "bare"),
  paste(.SHAPE_PALETTE, "small"),
  paste(.COMPOSITE_SHAPES, "open")
)

# ggplot2's numeric line types (0 = blank, 1 = solid, 2 = dashed, ...) as names.
# vellum has no blank line, so 0 is solid.
.lty_to_linetype <- function(x) {
  if (!is.numeric(x)) {
    return(x)
  }
  out <- c("solid", .LINETYPE_PALETTE)[pmin(pmax(as.integer(x), 0L), 6L) + 1L]
  names(out) <- names(x)
  out
}

#' @rdname scale_edge
#' @export
scale_edge_linetype <- function(plot, values = NULL, name = waiver()) {
  .discrete_palette_scale(
    plot,
    "edge_linetype",
    values,
    .LINETYPE_PALETTE,
    "line type",
    name
  )
}

#' Shape scale
#'
#' Declare the scale for a mapped (discrete) `shape` aesthetic. Levels cycle
#' through a default set of marker shapes unless `values` is given. A shape legend
#' is drawn automatically.
#'
#' @param plot A [PlotSpec].
#' @param values Character vector of shapes, or `NULL` for the default. Each is
#'   either a built-in marker (`"circle"`, `"square"`, `"triangle"`,
#'   `"diamond"`, `"plus"`, `"cross"`, `"triangle_down"`, `"star"`) **or an SVG
#'   icon** — a path `d` string (what icon sets ship) or a path to a `.svg`
#'   file. SVG values are drawn as crisp vector markers (via
#'   [vellum::vl_svg_grob()]) and the legend shows the icon; the `size` aesthetic
#'   scales them.
#'
#'   For `scale_shape_manual()` `values` is required (unnamed values given
#'   with explicit `breaks` pair with the breaks in order), and may also be
#'   ggplot2's numeric shape codes (`16`, `17`, ...), which map to the nearest
#'   marker. As in ggplot2, the open codes (0-14) draw an outline in the point
#'   colour, the solid ones (15-20) fill with it, and the bordered ones (21-25)
#'   fill with `fill` inside a `color` outline (unfilled when no `fill` is
#'   given). Of the solid codes, 15-18 have no outline and 20 is 2/3 the size
#'   of 19, as in ggplot2. Each code draws at R's size for it: the triangles
#'   are larger than the circle (equal in area), the bordered square (22) a
#'   little smaller than the open and solid ones, and so on. By name, these are
#'   `"circle open"`, `"circle filled"`, `"circle bare"` (no outline),
#'   `"circle small"` and so on for every built-in marker; the plain names
#'   (`"triangle"`) keep vellum's own sizes. Named values are matched to levels
#'   by name, and the names are the default `limits`: a level with no shape
#'   gets no legend key, as in ggplot2.
#' @param name Legend title. The default, [waiver()], derives it from the
#'   encoding; `NULL` draws none.
#' @param breaks The levels the legend shows (and their order), [waiver()]
#'   (the default) for all of them, or `NULL` for no legend.
#' @param labels Legend labels: one per shown level, a vector named by level,
#'   or a function of the levels; [waiver()] (the default) keeps the levels
#'   and `NULL` leaves the keys unlabelled. A plotmath
#'   [expression()] is typeset as math.
#' @param limits The levels the scale covers (a character vector), or `NULL`
#'   for the levels in the data. Data outside `limits` draws as `na.value`.
#' @param na.value The shape drawn for missing values and for levels outside
#'   `limits`. `NULL` (the default) draws none, as in ggplot2: those points
#'   are removed with a warning and the legend's NA key is blank.
#' @param drop For the discrete scales, drop factor levels that no row uses
#'   (default `TRUE`, as in ggplot2): they get no legend key and no palette
#'   entry, so the colours go to the levels that remain. `FALSE` keeps every
#'   level. `limits` overrides it.
#' @return The modified [PlotSpec].
#' @examples
#' vplot(mtcars) |> mark_point(x = wt, y = mpg, shape = factor(cyl))
#' # SVG icon markers, one per level:
#' star <- "M12 2l3 7h7l-5.5 4.5 2 7-6.5-4.5-6.5 4.5 2-7L2 9h7z"
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, shape = factor(cyl)) |>
#'   scale_shape(values = c(star, star, star))
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, shape = factor(cyl)) |>
#'   scale_shape_manual(values = c("4" = 16, "6" = 17, "8" = 15))
#' @export
scale_shape <- function(
  plot,
  values = NULL,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_shape"))
  }
  plot <- .discrete_palette_scale(
    plot,
    "shape",
    .pch_to_shape(values),
    .SHAPE_VALID,
    "shape",
    name,
    svg_ok = TRUE,
    breaks = breaks,
    labels = labels,
    limits = limits,
    na_value = .pch_to_shape(na.value)
  )
  .with_drop(plot, "shape", drop)
}

#' @rdname scale_shape
#' @export
scale_shape_manual <- function(
  plot,
  values,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
) {
  .check_manual_present(values)
  plot <- scale_shape(
    plot,
    values = .name_values_by_breaks(.pch_to_shape(values), breaks),
    name = name,
    breaks = breaks,
    labels = labels,
    limits = limits,
    na.value = na.value
  )
  .with_drop(plot, "shape", drop)
}

#' @rdname scale_shape
#' @export
scale_shape_discrete <- scale_shape

# A `_manual()` scale needs its `values`.
.check_manual_present <- function(values, call = rlang::caller_env()) {
  if (missing(values) || is.null(values) || !length(values)) {
    cli::cli_abort("{.arg values} must be a non-empty vector.", call = call)
  }
  invisible(values)
}

# A `_manual()` scale's unnamed `values` paired with its explicit `breaks`, in
# order, as ggplot2's `manual_scale()` does: the first value goes to the first
# break, and a level no break names gets no value (it draws in `na.value`).
# More breaks than values name only as many as there are values. Named values,
# a breaks function and computed or hidden breaks leave `values` as given.
# The values are marked as named by breaks: the scale still needs one value
# per level of the data, as ggplot2 counts them as unnamed
# (`.check_by_breaks_count()`).
.name_values_by_breaks <- function(values, breaks) {
  if (
    !is.vector(values) ||
      !is.null(names(values)) ||
      .is_waiver(breaks) ||
      is.null(breaks) ||
      is.function(breaks)
  ) {
    return(values)
  }
  names(values) <- as.character(breaks)[seq_along(values)]
  attr(values, "vp_named_by_breaks") <- TRUE
  values
}

#' Pattern (texture) scale
#'
#' Map a discrete variable to fill **textures** -- the greyscale- and
#' colour-vision-safe companion of a fill palette -- via a filled mark's `pattern`
#' aesthetic: `mark_bar(x = g, y = n, pattern = series)`. Each level takes a
#' distinct [pattern_stripe()]-family texture. Applies to the filled marks (bar,
#' area, tile, rect, boxplot, violin, hull).
#'
#' @param plot A [PlotSpec].
#' @param values Optional textures, one per level: a character vector of builder
#'   names (`"stripe"`, `"crosshatch"`, `"grid"`, `"dot"`, `"checker"`), or a list
#'   of `vellum_pattern` objects (e.g. from [pattern_stripe()]). `NULL` (default)
#'   cycles a built-in palette of distinct textures.
#' @param name Optional legend title.
#' @return The modified [PlotSpec].
#' @seealso [pattern_stripe()], [scale_shape()]
#' @examples
#' df <- data.frame(g = c("a", "b", "c"), n = c(3, 5, 2))
#' vplot(df) |> mark_bar(x = g, y = n, pattern = g) |> scale_pattern()
#' @export
scale_pattern <- function(plot, values = NULL, name = waiver()) {
  .check_plot(plot)
  .add_scale(
    plot,
    ScaleSpec(
      aesthetic = "pattern",
      type = "discrete",
      palette = values,
      name = .scale_name(name)
    )
  )
}

#' Identity scales
#'
#' Use the data values *directly* as the aesthetic — no training and no legend.
#' The mapped column must already contain valid aesthetic values: colours for
#' `scale_color_identity()` / `scale_fill_identity()`, sizes in mm for
#' `scale_size_identity()`, and shape names for `scale_shape_identity()`. Useful
#' when a column already holds the exact colours/sizes you want to draw.
#'
#' @param plot A [PlotSpec].
#' @param aesthetics The aesthetics the scale sets: its own (`"colour"` or
#'   `"fill"`) by default, or both, `c("colour", "fill")`, to give colour and
#'   fill one scale, as ggplot2's `aesthetics` does. Both are
#'   trained on the values of both, so a level has one colour in either,
#'   as in ggplot2.
#' @return The modified [PlotSpec].
#' @examples
#' df <- data.frame(x = 1:3, y = 1:3, col = c("red", "green", "blue"))
#' vplot(df) |> mark_point(x = x, y = y, color = col) |> scale_color_identity()
#' @export
scale_color_identity <- function(plot, aesthetics = "colour") {
  before <- .scale_before(plot, aesthetics, "colour")
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_color_identity"))
  }
  .check_plot(plot)
  plot <- .add_scale(plot, ScaleSpec(aesthetic = "color", type = "identity"))
  .with_aesthetics(plot, "color", aesthetics, before)
}

#' @rdname scale_color_identity
#' @export
scale_fill_identity <- function(plot, aesthetics = "fill") {
  before <- .scale_before(plot, aesthetics, "fill")
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_fill_identity"))
  }
  .check_plot(plot)
  plot <- .add_scale(plot, ScaleSpec(aesthetic = "fill", type = "identity"))
  .with_aesthetics(plot, "fill", aesthetics, before)
}

#' @rdname scale_color_identity
#' @export
scale_colour_identity <- scale_color_identity

#' @rdname scale_color_identity
#' @export
scale_size_identity <- function(plot) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_size_identity"))
  }
  .check_plot(plot)
  .add_scale(plot, ScaleSpec(aesthetic = "size", type = "identity"))
}

#' @rdname scale_color_identity
#' @export
scale_shape_identity <- function(plot) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_shape_identity"))
  }
  .check_plot(plot)
  .add_scale(plot, ScaleSpec(aesthetic = "shape", type = "identity"))
}

#' @rdname scale_color_identity
#' @export
scale_alpha_identity <- function(plot) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_alpha_identity"))
  }
  .check_plot(plot)
  .add_scale(plot, ScaleSpec(aesthetic = "alpha", type = "identity"))
}

#' @rdname scale_color_identity
#' @export
scale_linetype_identity <- function(plot) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_linetype_identity"))
  }
  .check_plot(plot)
  .add_scale(plot, ScaleSpec(aesthetic = "linetype", type = "identity"))
}

#' Alpha (opacity) scale
#'
#' Declare the scale for a mapped `alpha` aesthetic: data values map to an
#' opacity `range` in `[0, 1]`. An alpha legend is drawn automatically.
#'
#' A factor, character or logical mapped to `alpha` gets a discrete scale, its
#' levels spread evenly over `range`, with a warning for an unordered variable
#' (as in ggplot2).
#'
#' @param plot A [PlotSpec].
#' @param range Numeric length-2 output opacity range, or `NULL` for the
#'   default `c(0.1, 1)`.
#' @param limits Numeric length-2 data domain, or `NULL` to train from the data.
#' @param breaks Explicit legend breaks, [waiver()] (the default) to compute
#'   them, `NULL` for no legend, or a function, such as
#'   [scales::breaks_width()], given the scale's limits that returns them.
#' @param labels Legend labels: a vector (one per break) or a labelling
#'   function of the breaks, such as [scales::label_percent()]; [waiver()]
#'   (the default) computes them and `NULL` hides them.
#'   For the discrete forms, one label per key, a vector named by level, or
#'   a function of the levels.
#' @param name Legend title. The default, [waiver()], derives it from the
#'   encoding; `NULL` draws none.
#' @param oob What to do with values outside `limits`: `"censor"` (their
#'   alpha is missing, so the mark is drawn opaque, as in ggplot2),
#'   `"squish"` (the opacity of the nearest limit), `"keep"` (extrapolated
#'   past the range), or a `function(x, range)`. `NULL` (default) censors.
#' @return The modified [PlotSpec].
#' @examples
#' vplot(mtcars) |> mark_point(x = wt, y = mpg, alpha = hp) |> scale_alpha(range = c(0.2, 1))
#' @export
scale_alpha <- function(
  plot,
  range = NULL,
  limits = NULL,
  breaks = waiver(),
  name = waiver(),
  oob = NULL,
  labels = waiver()
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_alpha"))
  }
  .continuous_range_scale(
    plot,
    "alpha",
    range,
    limits,
    breaks,
    name,
    upper = 1,
    oob = oob,
    labels = labels
  )
}

#' @rdname scale_alpha
#' @export
scale_alpha_continuous <- scale_alpha

#' @rdname scale_alpha
#'
#' @description
#' `scale_alpha_manual()` sets the opacity of each level of a discrete
#' variable directly via `values` (named values match levels by name).
#' `scale_alpha_discrete()` / `scale_alpha_ordinal()` spread the levels evenly
#' over `range`; the discrete form warns that alpha is not advised for an
#' unordered variable, the ordinal form does not.
#'
#' @param values For `scale_alpha_manual()`, opacities in `[0, 1]`, one per
#'   level (or named by level, when the names are the default `limits`: a
#'   level with no opacity gets no legend key, as in ggplot2). Unnamed
#'   opacities given with explicit `breaks` pair with the breaks in order.
#' @param na.value For the discrete forms, the opacity drawn for missing
#'   values, or `NULL` to drop them.
#' @param drop For the discrete forms, drop factor levels that no row uses
#'   (default `TRUE`, as in ggplot2): they get no legend key and no opacity, so
#'   the range is spread over the levels that remain. `FALSE` keeps every level.
#'   `limits` overrides it.
#' @examples
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, alpha = factor(cyl)) |>
#'   scale_alpha_manual(values = c(0.2, 0.5, 1))
#' @export
scale_alpha_manual <- function(
  plot,
  values,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
) {
  .check_manual_present(values)
  plot <- .discrete_range_scale(
    plot,
    "alpha",
    "discrete",
    values = .name_values_by_breaks(
      .check_manual_numbers(values, lower = 0, upper = 1),
      breaks
    ),
    breaks = breaks,
    labels = labels,
    name = name,
    limits = limits,
    na_value = na.value,
    upper = 1
  )
  .with_drop(plot, "alpha", drop)
}

#' @rdname scale_alpha
#' @export
scale_alpha_discrete <- function(
  plot,
  range = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_alpha_discrete"))
  }
  plot <- .discrete_range_scale(
    plot,
    "alpha",
    "discrete",
    range = range,
    breaks = breaks,
    labels = labels,
    name = name,
    limits = limits,
    na_value = na.value,
    upper = 1
  )
  .with_drop(plot, "alpha", drop)
}

#' @rdname scale_alpha
#' @export
scale_alpha_ordinal <- function(
  plot,
  range = NULL,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_alpha_ordinal"))
  }
  plot <- .discrete_range_scale(
    plot,
    "alpha",
    "ordinal",
    range = range,
    breaks = breaks,
    labels = labels,
    name = name,
    limits = limits,
    na_value = na.value,
    upper = 1
  )
  .with_drop(plot, "alpha", drop)
}

#' Line-type scale
#'
#' Declare the scale for a mapped (discrete) `linetype` aesthetic. Levels cycle
#' through a default set of line types unless `values` is given. A line-type
#' legend is drawn automatically. Applies to line-like marks (`mark_line()`,
#' `mark_step()`).
#'
#' @param plot A [PlotSpec].
#' @param values Character vector of line types (each one of `"solid"`,
#'   `"dashed"`, `"dotted"`, `"dotdash"`, `"longdash"`, `"twodash"`), or `NULL`
#'   for the default set.
#'   For `scale_linetype_manual()` `values` is required, and may also be
#'   ggplot2's numeric line types (`1` solid, `2` dashed, ... `6` twodash).
#'   Named values are matched to levels by name, and the names are the
#'   default `limits`: a level with no line type gets no legend key, as in
#'   ggplot2. Unnamed values given with explicit `breaks` pair with the
#'   breaks in order.
#' @param name Legend title. The default, [waiver()], derives it from the
#'   encoding; `NULL` draws none.
#' @param breaks,labels,limits As for [scale_shape()].
#' @param na.value The line type drawn for missing values, or `NULL`.
#' @param drop For the discrete scales, drop factor levels that no row uses
#'   (default `TRUE`, as in ggplot2): they get no legend key and no palette
#'   entry, so the colours go to the levels that remain. `FALSE` keeps every
#'   level. `limits` overrides it.
#' @return The modified [PlotSpec].
#' @examples
#' df <- data.frame(x = rep(1:10, 2), y = rnorm(20), g = rep(c("a", "b"), each = 10))
#' vplot(df) |> mark_line(x = x, y = y, linetype = g)
#' vplot(df) |>
#'   mark_line(x = x, y = y, linetype = g) |>
#'   scale_linetype_manual(values = c(a = "dotted", b = "solid"))
#' @export
scale_linetype <- function(
  plot,
  values = NULL,
  name = waiver(),
  breaks = waiver(),
  labels = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
) {
  if (.ggplot2_asks()) {
    return(.ggplot2_own("scale_linetype"))
  }
  plot <- .discrete_palette_scale(
    plot,
    "linetype",
    .lty_to_linetype(values),
    .LINETYPE_PALETTE,
    "line type",
    name,
    breaks = breaks,
    labels = labels,
    limits = limits,
    na_value = .lty_to_linetype(na.value)
  )
  .with_drop(plot, "linetype", drop)
}

#' @rdname scale_linetype
#' @export
scale_linetype_manual <- function(
  plot,
  values,
  breaks = waiver(),
  labels = waiver(),
  name = waiver(),
  limits = NULL,
  na.value = NULL,
  drop = TRUE
) {
  .check_manual_present(values)
  plot <- scale_linetype(
    plot,
    values = .name_values_by_breaks(.lty_to_linetype(values), breaks),
    name = name,
    breaks = breaks,
    labels = labels,
    limits = limits,
    na.value = na.value
  )
  .with_drop(plot, "linetype", drop)
}

#' @rdname scale_linetype
#' @export
scale_linetype_discrete <- scale_linetype
