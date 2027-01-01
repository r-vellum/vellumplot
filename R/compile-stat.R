#' @include classes.R compile-resolve.R
NULL

# The grouping key of a layer: which rows belong to the same series / stat group.
# This is the ONE place grouping is derived; stats, positions and the connected
# marks all ask it rather than open-coding `color %||% fill`.
#
# Semantics (ggplot2's `add_group()`): an explicit `group` wins outright --
# mapped (`group = id`) it is the key, set as a constant (`group = 1`) it makes
# the whole layer one group. Without one, the key is the interaction of every
# *discrete* mapped aesthetic in `.GROUP_AES`, so `mark_bar(fill = gear, color =
# am)` counts, dodges and stacks one bar per (gear, am) pair, and a layer
# split only by a pattern or a linetype groups as one split by fill does. A
# continuous colour never groups: it varies within a series (a line
# coloured along its length), it does not split it.
#
# A layer with a single discrete grouping aesthetic -- or several that split the
# rows the same way (`color = cyl, fill = cyl`) -- returns that aesthetic's own
# vector unchanged, so its level order, and everything keyed on it, stays as it
# was. Only a genuine interaction builds a new factor (`.interaction_key()`).
#
# Returns NULL (ungrouped) or a vector recycled to the layer's row count, so a
# grouping aesthetic that resolved shorter than the data (a constant) still
# aligns 1:1 when masked by `is.finite(x)` etc. `aes` narrows the aesthetics
# the key may come from, for a stat whose groups are a narrower notion than
# the layer's (the outlier rule, `.OUTLIER_GROUP_AES`).
.group_key <- function(L, aes = .GROUP_AES) {
  # a layer whose stat kept its rows keeps the grouping it was computed with
  # (`.merge_kept_rows()`)
  if (!is.null(L$group_in) && identical(aes, .GROUP_AES)) {
    return(L$group_in[[1]])
  }
  g <- L$values$group
  if (is.null(g) && !is.null(L$params$group)) {
    g <- L$params$group
  }
  n <- L$n
  if (is.null(g)) {
    # Mapping order (the order of `L$values`), as ggplot2 takes its data
    # columns: the first aesthetic varies slowest in the interaction.
    disc <- list()
    for (a in intersect(names(L$values), aes)) {
      v <- L$values[[a]]
      if (length(v) && !.is_continuous_group(v)) {
        disc[[a]] <- v
      }
    }
    g <- .interaction_key(disc, n)
  }
  if (is.null(g)) {
    return(NULL)
  }
  n <- n %||% length(g)
  if (length(g) >= 1L && length(g) != n) {
    g <- rep_len(g, n)
  }
  g
}

# The aesthetics a layer without `group` takes its grouping key from: the
# interaction of the discrete ones among them, as ggplot2 groups by every
# discrete aesthetic (alpha, size and linewidth included).
.GROUP_AES <- c(
  "color",
  "fill",
  "pattern",
  "linetype",
  "shape",
  "alpha",
  "size",
  "linewidth"
)

# The aesthetics the outlier rule (`mark_outlier_label()`) splits its data by.
# A discrete alpha, size or linewidth styles the labels it draws -- a bigger
# label for the "big" rows -- rather than splitting the distribution an outlier
# is judged against, so they are carried by row instead.
.OUTLIER_GROUP_AES <- setdiff(.GROUP_AES, c("alpha", "size", "linewidth"))

# The interaction of the discrete vectors `disc` (in order, the first varying
# slowest), or NULL for none. A vector that does not split any group further
# than the ones before it (a constant, or a duplicate mapping) is skipped, and a
# leading constant gives way to the first vector that does split; if only one is
# left it is returned as is. Otherwise the key is a factor with one
# level per combination present, ordered by each component's own level order
# (an NA category last), as ggplot2's `id()` numbers its groups. The labels join
# the components' labels with ":" (falling back to the combination number in the
# unlikely case two combinations would share a label).
.interaction_key <- function(disc, n = NULL) {
  if (!length(disc)) {
    return(NULL)
  }
  n <- n %||% max(lengths(disc))
  codes <- list()
  comb <- NULL
  for (k in seq_along(disc)) {
    v <- disc[[k]]
    if (length(v) != n) {
      v <- rep_len(v, n)
    }
    levs <- .cat_levels(v)
    code <- match(as.character(v), levs)
    code[is.na(code)] <- length(levs) + 1L
    this <- list(code = code, v = v, k = k)
    if (is.null(comb)) {
      comb <- as.character(code)
      codes <- list(this)
      next
    }
    nxt <- paste(comb, code, sep = "\r")
    if (length(unique(nxt)) == length(unique(comb))) {
      next # splits no group further
    }
    if (length(unique(comb)) == 1L) {
      # everything so far was one constant group: this one replaces it
      comb <- as.character(code)
      codes <- list(this)
    } else {
      comb <- nxt
      codes[[length(codes) + 1L]] <- this
    }
  }
  if (length(codes) == 1L) {
    return(disc[[codes[[1L]]$k]])
  }
  ord <- do.call(order, lapply(codes, `[[`, "code"))
  id <- match(comb, unique(comb[ord]))
  labs <- do.call(
    paste,
    c(
      lapply(codes, function(cc) {
        lab <- as.character(cc$v)
        lab[is.na(lab)] <- "NA"
        lab
      }),
      sep = ":"
    )
  )
  first <- match(seq_len(max(id)), id)
  levs <- labs[first]
  if (anyDuplicated(levs)) {
    levs <- as.character(seq_along(levs))
  }
  factor(levs[id], levels = levs)
}

# A vector that varies continuously (numeric / date-time), which `.group_key()`
# never splits on. A factor is discrete whatever its levels look like.
.is_continuous_group <- function(v) {
  !is.factor(v) && (is.numeric(v) || inherits(v, c("Date", "POSIXt")))
}

# Apply a layer's statistical transform, producing new `values` (and evaluating
# any `after_stat()` channels against the stat output). The identity stat is a
# no-op; a bar with no `y` defaults to the count stat.
#
# `trans` holds the position scales' transforms (`.stat_trans()`). A stat in
# `.STAT_TRANS` computes in transformed space, as ggplot2's stats do: its
# position inputs are mapped by the axis transform first, and its position
# outputs are mapped back to data units after. So a histogram
# on a log axis gets bins of equal width on that axis, a density is estimated
# on the log axis, and a summary's mean of a log y is the geometric mean.
# Parameters such as `binwidth`, `boundary` and `center` are in transformed
# units, `breaks` in data units; a non-position output (`density`, `width`)
# stays in transformed units. A value the transform cannot map (<= 0 on a log
# axis) is left out with the stat's non-finite warning.
#
# The rows the stat leaves out for a non-finite input, and (bin stat) for a
# value outside explicit `breaks`, are recorded as `L$stat_removed`
# (`nonfinite`, `breaks`: indices into the layer's rows). With `warn = TRUE`
# the stat warns about them itself; the compile passes `warn = FALSE` and
# gives one "Removed n rows" warning per layer instead, summed over the facet
# panels with the rows removed before the stat (`.build_panels()`).
#
# A horizontal bar layer (`.bar_orient()`) runs its stat with x and y swapped
# (`.with_bar_orient()`): the count stat counts the categories on y, and the
# output comes back with the counts on x. Its axis transforms swap with it, so
# the stat, reading the layer as a vertical one, finds the y scale's transform
# under `x` (a horizontal histogram on a log y bins on that axis).
#
# `range` holds, per axis, the trained range of the panel's position scale in
# the stat's (transformed) space (`.stat_bin_ranges()`), which the bin stats
# lay their breaks over, as ggplot2's do from `scale$dimension()`. It swaps
# with the axes too. NULL (or a missing axis) bins over the
# layer's own values.
.apply_stat <- function(L, trans = NULL, warn = TRUE, range = NULL) {
  L <- .orient_bar(L)
  if (.flips_xy(L)) {
    trans <- list(x = trans$y, y = trans$x)
    range <- list(x = range$y, y = range$x)
  }
  L$stat_range <- range
  out <- .with_bar_orient(L, function(L) .apply_stat_xy(L, trans, warn))
  out$stat_range <- NULL
  out
}

# The stat of `.apply_stat()`, in the layer's own orientation: a horizontal
# bar's x and y are already swapped, so it reads as a vertical one.
.apply_stat_xy <- function(L, trans = NULL, warn = TRUE) {
  stat <- L$stat
  if (identical(L$mark, "bar") && stat == "identity" && is.null(L$values$x)) {
    # no categories: no position at all, or an `orientation` naming the axis
    # the layer leaves unmapped
    ca <- if (identical(L$stat_params$orientation, "y")) "y" else "x"
    cli::cli_abort(
      c(
        "{.fn mark_bar} has no {.field {ca}} to place its bars along.",
        i = "Map {.field x} for vertical bars or {.field y} for horizontal ones (with {.arg orientation} left to infer it), or both for bars of given lengths."
      ),
      call = NULL
    )
  }
  if (identical(L$mark, "bar") && stat == "identity" && is.null(L$values$y)) {
    stat <- "count"
  }
  if (stat == "identity") {
    # a mark whose stat is its own (a box plot's summary) computes it under
    # the identity stat a layer stores
    stat <- .mark_stat(L$mark) %||% stat
  }
  if (identical(stat, "bin")) {
    .check_bin_input(L)
  }
  if (identical(.orient_rule(L), "stat")) {
    .check_stat_axis(L)
  }
  if (identical(L$mark, "bar") && stat == "identity") {
    .check_bar_value_axis(L)
  }
  if (.mark_has(L$mark, "density_shape")) {
    L <- .drop_varying_shape_style(L)
  }
  if (stat == "identity") {
    if (length(L$after) || length(L$meta$after)) {
      cli::cli_abort(
        c(
          "{.fn after_stat} needs a statistical mark (e.g. {.fn mark_histogram}).",
          i = "Or give the mark a stat to compute, as in {.code mark_text(stat = \"count\", label = after_stat(count))}."
        )
      )
    }
    return(L)
  }
  spec <- .stat_spec(stat)
  if (isTRUE(spec$keeps_rows)) {
    return(.apply_kept_rows_stat(L, stat, spec, trans))
  }
  # A structurally-empty input (e.g. an unpopulated facet_grid cell) has no rows
  # to aggregate. The binning/density stats abort on empty input, which would
  # kill the whole render; short-circuit to an empty layer that draws nothing so
  # the panel renders blank (matching ggplot2).
  n_in <- if (length(L$values)) max(lengths(L$values)) else 0L
  if (n_in == 0L) {
    return(.merge_stat(L, data.frame()))
  }
  # The layer as resolved, in data units: the stat's output merges into it.
  L_data <- L
  L <- .stat_trans_in(L, stat, trans)
  applied <- L$stat_trans
  bad <- .nonfinite_rows(L, stat) | L$stat_skip
  if (warn) {
    .warn_nonfinite(L, stat, bad)
  }
  outside <- integer(0)
  # the computing function the stat registry names for the stat
  if (is.null(spec)) {
    cli::cli_abort("Unknown stat {.val {stat}}.")
  }
  sdf <- spec$compute(L)
  # the binning stats record the rows outside their breaks
  outside <- attr(sdf, "outside_breaks") %||% outside
  if (identical(stat, "bin")) {
    if (warn) {
      .warn_outside_breaks(L, length(outside))
    }
    sdf <- .stat_dropped(
      sdf,
      c(which(!is.finite(as.numeric(L$values$x))), outside)
    )
  }
  if (identical(stat, "hexbin")) {
    sdf <- .hex_native_centres(sdf, applied)
  }
  sdf <- .stat_time_out(.stat_trans_out(sdf, applied, stat), L_data)
  out <- .merge_stat(L_data, sdf, stat)
  # a count of a binned axis's bins trains that axis on the rows' own
  # values (`.stat_count_binned()`)
  if (identical(stat, "count") && !is.null(attr(L$stat_range$x, "bins"))) {
    out$binned_seen <- list(x = L_data$values$x)
  }
  # A `weight` feeds the stat only (`.stat_weights()`): its input-row values
  # describe no output row, train no scale and draw no legend.
  out$values$weight <- NULL
  out$types$weight <- NULL
  out$stat_removed <- list(
    nonfinite = which(bad),
    breaks = as.integer(outside)
  )
  out
}

# The stat of `.apply_stat_xy()` for a stat that keeps its input rows
# (`keeps_rows`): it computes from the layer's values in data units, with the
# position transforms `trans` at hand (`L$stat_axis_trans`) for a stat that
# summarises in an axis's native units, and adds its columns to the rows
# (`.merge_kept_rows()`). It removes no rows, so the rows it cannot use are
# the ones the compile already counts. Its positions stay the layer's: an
# `after_stat()` cannot replace them, as the mark draws from the stat's own
# columns.
.apply_kept_rows_stat <- function(L, stat, spec, trans) {
  pos <- intersect(names(L$after), c("x", "y"))
  if (length(pos)) {
    fn <- .L_constructor(L)
    cli::cli_abort(
      c(
        "{.fn {fn}} cannot take {.fn after_stat} on {.field {pos}}.",
        i = "It draws from its stat's own columns; map {.fn after_stat} to another aesthetic, such as {.field fill}."
      ),
      call = NULL
    )
  }
  n <- if (length(L$values)) max(lengths(L$values)) else 0L
  if (n == 0L) {
    return(.merge_kept_rows(L, data.frame(), stat))
  }
  L$stat_axis_trans <- trans
  sdf <- spec$compute(L)
  L$stat_axis_trans <- NULL
  .merge_kept_rows(L, sdf, stat)
}

# The orientation of a layer, as ggplot2 infers it (`flipped_aes`): `"x"`
# for vertical bars (categories along x, the default), `"y"` for horizontal
# ones (categories along y). An explicit `orientation =` wins. Which layers
# have one, and how it is inferred (`.ORIENT_RULE`):
# * `mark_bar()` (identity and count): a bar with a `y` and no `x` counts
#   along y, and one whose `y` alone is discrete (`x` numeric or a date) is
#   horizontal;
# * the bin, count, density and ECDF stats (`mark_histogram()`,
#   `mark_freqpoly()`, `mark_text(stat = "count")`, `mark_density()`,
#   `mark_ecdf()`, ...): a `y` with no `x` bins, counts, estimates or
#   accumulates along y, as ggplot2's `stat_bin()`, `stat_count()`,
#   `stat_density()` and `stat_ecdf()`;
# * a point, text or label stacked or dodged: a discrete `y` with a
#   numeric or date `x` stacks along x and dodges along y, as ggplot2's
#   `position_stack()`, `position_dodge()` and `position_jitterdodge()`;
# * the summary stats (`mark_summary()`, `stat = "summary"`): a discrete `y`
#   with a numeric or date `x` summarises `x` per `y`, as ggplot2's
#   `stat_summary()`. An `orientation` given to a mark taking the stat
#   through `stat =` (a layer parameter there) counts too.
# Everything else is vertical. `.orient_bar()` records the result in the
# layer, which every later step reads.
.bar_orient <- function(L) {
  rule <- .orient_rule(L)
  if (is.null(rule)) {
    return("x")
  }
  o <- L$stat_params$orientation
  if (is.null(o) && identical(rule, "summary")) {
    o <- L$params$orientation
  }
  if (length(o) == 1L && !is.na(o)) {
    return(o)
  }
  x <- L$values$x
  y <- L$values$y
  if (!rule %in% c("position", "summary") && (is.null(x) || is.null(y))) {
    return(if (is.null(x) && !is.null(y)) "y" else "x")
  }
  if (identical(rule, "stat") || is.null(x) || is.null(y)) {
    return("x")
  }
  if (!.is_continuous_position(y) && .is_continuous_position(x)) "y" else "x"
}

# How `.bar_orient()` infers a layer's orientation: `"bar"` (a missing `x`
# counts along y; else a discrete `y` with a continuous `x`), `"stat"` (a
# missing `x` bins / counts along y; two positions stay vertical),
# `"position"` (a discrete `y` with a continuous `x`, for a stack or dodge
# only) or `"summary"` (a discrete `y` with a continuous `x`, for a summary
# stat), or NULL for a layer that is always vertical.
.orient_rule <- function(L) {
  mark <- L$mark
  stat <- L$stat
  if (identical(mark, "bar") && stat %in% c("identity", "count")) {
    return("bar")
  }
  if (
    .is_string(stat) &&
      stat %in% c("bin", "count", "density", "ecdf") &&
      .is_string(mark) &&
      mark %in% .STAT_ORIENT_MARKS
  ) {
    return("stat")
  }
  if (.is_string(stat) && stat %in% c("summary", "aggregate")) {
    return("summary")
  }
  if (
    identical(stat, "identity") &&
      mark %in% c("point", "text", "label") &&
      (L$position %||% "identity") %in%
        c("stack", "fill", "dodge", "dodge2", "jitterdodge")
  ) {
    return("position")
  }
  NULL
}

# The marks that bin, count or estimate a density along y when the layer
# maps `y` and no `x` (`.orient_rule()`): those `stat =` can feed
# (`.STAT_MARK_NEEDS`) with one value per position.
.STAT_ORIENT_MARKS <- c(
  "bar",
  "line",
  "step",
  "area",
  "point",
  "text",
  "label",
  "tile"
)

# Record a layer's orientation (`.bar_orient()`) in its stat params, so the
# position, training and drawing steps read the same answer after the stat
# has replaced the values it was inferred from. A no-op for a layer with no
# orientation; a vertical stat layer other than a bar records none.
.orient_bar <- function(L) {
  if (identical(L$mark, "bar")) {
    L$stat_params$orientation <- .bar_orient(L)
  } else if (!is.null(.orient_rule(L)) && identical(.bar_orient(L), "y")) {
    L$stat_params$orientation <- "y"
  }
  L
}

# Is `L` a horizontal bar layer (categories along y)?
.bar_horizontal <- function(L) {
  identical(L$mark, "bar") && identical(.bar_orient(L), "y")
}

# Does `L` run its stat and position steps with x and y swapped
# (`.with_bar_orient()`)? A horizontal bar, histogram or frequency polygon, a
# count text, or a stacked or dodged point, text or label along a discrete y.
.flips_xy <- function(L) {
  !is.null(.orient_rule(L)) && identical(.bar_orient(L), "y")
}

# The x/y-family names a horizontal bar swaps (ggplot2's `flip_data()`). A
# bar's `width` is its thickness along the category axis in either
# orientation, so it is not swapped.
.FLIP_NAMES <- c(
  x = "y",
  y = "x",
  xmin = "ymin",
  ymin = "xmin",
  xmax = "ymax",
  ymax = "xmax",
  xend = "yend",
  yend = "xend"
)

# `L` with its x- and y-family channels swapped: values, types, deferred
# `after_stat()` channels and the numbers-as-categories record. Its own
# inverse.
.flip_layer_xy <- function(L) {
  swap <- function(nms) {
    hit <- nms %in% names(.FLIP_NAMES)
    nms[hit] <- .FLIP_NAMES[nms[hit]]
    nms
  }
  for (f in c("values", "types", "after", "binned_seen")) {
    if (length(L[[f]])) {
      names(L[[f]]) <- swap(names(L[[f]]))
    }
  }
  if (length(L$discrete_numbers)) {
    L$discrete_numbers <- swap(L$discrete_numbers)
  }
  L
}

# A bar of given lengths needs a continuous value axis. An explicit
# `orientation` that puts the lengths on the categories (`mark_bar(y = g, x =
# v, orientation = "x")`) would draw zero-length bars, so say which
# orientation fits. Called inside `.with_bar_orient()`, where the value axis
# reads as y; inference never picks such an orientation. Two discrete
# positions are left alone.
.check_bar_value_axis <- function(L) {
  if (
    .is_continuous_position(L$values$y) ||
      !.is_continuous_position(L$values$x)
  ) {
    return(invisible())
  }
  o <- L$stat_params$orientation
  va <- if (identical(o, "y")) "x" else "y"
  other <- if (identical(o, "y")) "x" else "y"
  cli::cli_abort(
    c(
      "{.code mark_bar(orientation = \"{o}\")} needs numeric bar lengths on {.field {va}}, but {.field {va}} is discrete.",
      i = "Use {.code orientation = \"{other}\"}, or leave {.arg orientation} to infer it."
    ),
    call = NULL
  )
}

# A bin or count layer reads its values from the axis its orientation names:
# an explicit `orientation` naming the axis the layer leaves unmapped
# (`mark_histogram(x = v, orientation = "y")`) has nothing to bin, as in
# ggplot2. Called inside `.with_bar_orient()`, where the binned axis reads as
# x; inference never picks such an orientation.
.check_stat_axis <- function(L) {
  if (!is.null(L$values$x) || is.null(L$values$y)) {
    return(invisible())
  }
  o <- L$stat_params$orientation %||% "x"
  other <- if (identical(o, "y")) "x" else "y"
  fn <- .L_constructor(L)
  cli::cli_abort(
    c(
      "{.code {fn}(orientation = \"{o}\")} needs {.field {o}}, but only {.field {other}} is mapped.",
      i = "Use {.code orientation = \"{other}\"}, or leave {.arg orientation} to infer it."
    ),
    call = NULL
  )
}

# A bin layer bins one continuous position, as ggplot2's `stat_bin()`
# requires: mapping both `x` and `y` is an error (the count goes on
# the other axis), and so is a discrete position to bin (a factor's codes are
# not values: count it with `mark_bar()`). Called inside
# `.with_bar_orient()`, where the binned axis reads as x.
.check_bin_input <- function(L) {
  who <- .stat_who(L, "bin", start = TRUE)
  if (!is.null(L$values$x) && !is.null(L$values$y)) {
    cli::cli_abort(
      c(
        "{who} must only have an {.field x} {.emph or} {.field y} aesthetic.",
        i = "It counts the values of one position and puts the counts on the other."
      ),
      class = "vellumplot_stat_bin_input",
      call = NULL
    )
  }
  # only a categorical position is discrete here: a time of day (hms) or a
  # duration (difftime) is a number with a class, and bins as one
  v <- L$values$x
  if (is.factor(v) || is.character(v) || is.logical(v)) {
    ax <- if (identical(L$stat_params$orientation, "y")) "y" else "x"
    cli::cli_abort(
      c(
        "{who} requires a continuous {.field {ax}} aesthetic.",
        x = "The {.field {ax}} aesthetic is discrete.",
        i = "Perhaps you want {.fn mark_bar}, which counts each category?"
      ),
      class = "vellumplot_stat_bin_input",
      call = NULL
    )
  }
  invisible()
}

# Run `f` on a layer in its own orientation: a horizontal bar is swapped to
# read as a vertical one, so the count stat and the stacking need no
# horizontal branch, and the result is swapped back (the flipped_aes trick).
# Kept to this one step so other x/y-aware stat steps compose with it.
.with_bar_orient <- function(L, f) {
  if (!.flips_xy(L)) {
    return(f(L))
  }
  .flip_layer_xy(f(.flip_layer_xy(L)))
}

# The stats that compute in transformed space, and their position columns:
# per axis, the input channel the stat reads (named as the axis) and the
# output columns it writes on that axis, which are mapped back to data units.
# A stat not listed computes in data units. A column the stat writes in its
# own units (`density`, `width`, a count `y`) is not listed, so it stays in
# transformed units, as in ggplot2. A summary only groups by `x`, so its `x`
# stays in data units. A window (`mark_line(window = )`) computes on the data
# values in data order: ggplot2 has no such stat, and a running sum of a log
# `y` should stay a sum. The smooth family fits, traces and outlines in
# transformed space: a smooth's prediction grid and band, a quantile
# line, an ellipse, a hull and a contour are computed from the transformed
# values and their vertices mapped back, so a straight lm fit on a log axis is
# straight on that axis and its band stays positive. A 2-D density's `level`
# is per transformed unit squared, as in ggplot2. An ECDF counts the
# transformed values, so a value the transform cannot map (a 0 on a log axis)
# is left out of the count, and a decreasing transform reverses the order it
# accumulates in, as ggplot2's `stat_ecdf()` does.
# The 2-D bins map their cell centres and (bin2d) edges back; a
# cell's `width` / `height` stay in transformed units, the hexagon size its
# emitter draws in the axis's native (transformed) units.
.STAT_TRANS <- list(
  bin2d = list(x = c("x", "xmin", "xmax"), y = c("y", "ymin", "ymax")),
  hexbin = list(x = "x", y = "y"),
  bin = list(x = c("x", "xmin", "xmax")),
  density = list(x = "x"),
  ecdf = list(x = "x"),
  dotplot = list(x = c("x", "xmin", "xmax")),
  summary = list(y = c("y", "ymin", "ymax")),
  aggregate = list(y = "y"),
  outlier = list(y = "y"),
  smooth = list(x = "x", y = c("y", "ymin", "ymax")),
  quantile = list(x = "x", y = "y"),
  ellipse = list(x = "x", y = "y"),
  hull = list(x = "x", y = "y"),
  density_2d = list(x = "x", y = "y")
)

# The transforms of a spec's position scales that a stat computes in, as
# `list(x =, y =)`; an entry is NULL for an identity, date or time, or
# discrete axis. A reversed axis is drawn as a flipped identity axis
# (`.TRANSFORMS$reverse`), but its stats compute on the negated values, as
# in ggplot2, so it gets the negating transform here.
.stat_trans <- function(spec) {
  list(x = .stat_axis_trans(spec, "x"), y = .stat_axis_trans(spec, "y"))
}
.stat_axis_trans <- function(spec, axis) {
  .scale_stat_trans(.scale_for(spec, axis))
}
# The same for one position scale `sc`.
.scale_stat_trans <- function(sc) {
  if (is.null(sc) || sc@type %in% c("date", "datetime", "time", "discrete")) {
    return(NULL)
  }
  tr <- .resolve_trans(sc)
  if (isTRUE(tr$flip)) {
    return(.STAT_REVERSE)
  }
  if (identical(tr, .TRANSFORMS$identity)) {
    return(NULL)
  }
  tr
}
.STAT_REVERSE <- list(
  transform = function(x) -x,
  inverse = function(x) -x
)

# Per panel, the trained range of its x and y position scales in the space
# the stats compute in (`.stat_trans()`), as `list(x =, y =)`, for the bin
# stats to lay their breaks over. `inputs` holds each panel's layers resolved
# up to their stat (`.panel_inputs()`; NULL for a panel that could not be
# resolved). As ggplot2 trains its scales before the stats, a range covers the
# data positions of every layer (a second layer, or a rule's intercept, widens
# it), of every panel sharing the scale: all of them on a fixed axis, the
# panel itself (a grid: its column or row, `.free_grid_side()`) on a free axis
# (`free`, by aesthetic; by default `.free_position_aes()`). A scale's
# `limits` replace the range (an `NA` end keeps the data's); a range carries
# the scale's `oob` handler as attribute `oob` when it is one that moves
# values (`.stat_range_oob()`). An axis is NULL when the panel has no
# continuous value on it, or is discrete; so is every panel's range when no
# layer has a bin stat.
.stat_bin_ranges <- function(spec, inputs, fa = NULL, free = NULL) {
  np <- length(inputs)
  out <- rep(list(NULL), np)
  # a marginal histogram bins over its panel's range too
  marg <- .marginal_bins(spec)
  # a count on a binned axis counts the scale's bins
  binned_axes <- .binned_position_axes(spec)
  counts <- length(binned_axes) > 0L &&
    any(vapply(spec@layers, .counts_layer, logical(1)))
  binned <- vapply(
    inputs,
    function(inp) {
      marg ||
        counts ||
        any(vapply(
          inp,
          function(x) isTRUE(.stat_spec(x$L$stat)$scale_range),
          logical(1)
        ))
    },
    logical(1)
  )
  if (!any(binned)) {
    return(out)
  }
  free <- free %||% .free_position_aes(spec)
  trans <- .stat_trans(spec)
  for (axis in c("x", "y")) {
    key <- .position_scale_key(spec, fa, free, axis, np)
    for (k in unique(key)) {
      sel <- which(key == k)
      if (!any(binned[sel])) {
        next
      }
      lays <- unlist(inputs[sel], recursive = FALSE)
      rng <- .stat_scale_range(spec, lays, axis, trans[[axis]])
      if (is.null(rng)) {
        next
      }
      if (axis %in% binned_axes) {
        # the bin edges the scale trains, from the same values
        attr(rng, "bins") <- .binned_position_breaks(
          .pre_stat_positions(lays, axis),
          .scale_for(spec, axis),
          axis
        )$breaks
      }
      for (i in sel) {
        out[[i]][[axis]] <- rng
      }
    }
  }
  out
}

# Per panel (`np` of them, of the facet assignment `fa`), which instance of
# position scale `axis` it trains: one shared by every panel on a fixed axis,
# its own on a free one (`free`, by aesthetic), or its column's or row's in a
# grid (`.free_grid_side()`). Panels with the same key share the scale.
.position_scale_key <- function(spec, fa, free, axis, np = length(fa$panels)) {
  if (!isTRUE(free[[axis]]) || np < 2L) {
    rep(1L, np)
  } else if (identical(fa$type, "grid")) {
    side <- .free_grid_side(spec, axis)
    vapply(fa$panels, function(p) as.integer(p[[side]] %||% 1L), integer(1))
  } else {
    seq_len(np)
  }
}

# The continuous positions on `axis` that train its scale before the stats,
# over the layers `lays` (`.panel_inputs()`): their resolved values and
# those of the rows censored before the stat, as numbers.
.pre_stat_positions <- function(lays, axis) {
  vals <- c(
    .axis_pool(lapply(lays, `[[`, "L"), axis, paste0(axis, "intercept")),
    lapply(lays, function(x) .censored_positions(x, axis))
  )
  unlist(
    lapply(vals, function(v) {
      if (.is_continuous_position(v)) as.numeric(v)
    }),
    use.names = FALSE
  )
}

# The trained range of position scale `axis` over the layers `lays`
# (`.panel_inputs()`: resolved before their stats, with the rows censored
# before the stat), in the transformed space of `tr` (`.stat_trans()`), with
# the scale's limits applied (`.stat_bin_ranges()`). NULL for a discrete
# axis, or one with no finite value and no complete limits.
.stat_scale_range <- function(spec, lays, axis, tr) {
  sc <- .scale_for(spec, axis)
  if (!is.null(sc) && identical(sc@type, "discrete")) {
    return(NULL)
  }
  # an axis no layer gives a value (a histogram's count axis) has nothing to
  # transform: `log10(NULL)` would error
  tf <- function(v) {
    if (is.null(tr) || !length(v)) v else suppressWarnings(tr$transform(v))
  }
  raw <- .pre_stat_positions(lays, axis)
  # a limits function maps the range of these layers' values before the stat
  if (!is.null(sc) && is.function(sc@domain)) {
    fin <- raw[is.finite(raw)]
    if (!length(fin)) {
      return(NULL)
    }
    sc@domain <- .limits_from_function(sc@domain, range(fin), axis, sc)
  }
  tv <- tf(raw)
  tv <- tv[is.finite(raw) & is.finite(tv)]
  lims <- .stat_limits(sc, tr)
  if (!is.null(lims)) {
    # an open end takes the data's end on that side
    if (anyNA(lims)) {
      if (!length(tv)) {
        return(NULL)
      }
      lims[is.na(lims)] <- range(tv)[is.na(lims)]
    }
    rng <- sort(lims)
    oob <- .oob_fun(sc)
    if (
      !is.null(oob) &&
        !identical(oob, scales::oob_censor) &&
        !identical(oob, scales::oob_keep)
    ) {
      attr(rng, "oob") <- oob
    }
    return(rng)
  }
  if (!length(tv)) {
    return(NULL)
  }
  range(tv)
}

# The numeric `limits` of position scale `sc` in the space of the stat
# transform `tr` (`.stat_trans()`), in their given order, or NULL when it has
# none. An `NA` end (or one the transform sends to an infinite value) stays
# `NA`: as in ggplot2, the first is open towards the low end of the
# transformed axis and the second towards its high end, filled from the
# trained range by position (`.stat_scale_range()`). On a reversed axis
# `limits = c(40, NA)` is open below 40 in data units, so the bins cover the
# data up to 40 and only rows above 40 are outside (`.censored_position_rows()`).
.stat_limits <- function(sc, tr) {
  dom <- if (!is.null(sc)) sc@domain
  if (length(dom) != 2L || !.is_continuous_position(dom)) {
    return(NULL)
  }
  lims <- as.numeric(dom)
  if (!is.null(tr)) {
    lims <- suppressWarnings(tr$transform(lims))
  }
  lims[!is.finite(lims)] <- NA
  lims
}

# The values of the continuous position channels on `axis` of the rows of
# one layer (`.panel_inputs()`) censored before its stat, or NULL.
.censored_positions <- function(lay, axis) {
  cd <- lay$censored_data
  if (is.null(cd) || !nrow(cd)) {
    return(NULL)
  }
  chans <- intersect(.DIAG_POS_CHANNELS[[axis]], names(lay$layer@encoding))
  out <- lapply(chans, function(nm) {
    ch <- lay$layer@encoding[[nm]]
    if (isTRUE(ch@after)) {
      return(NULL)
    }
    v <- .eval_mapping(ch@expr, cd)
    if (length(v) == nrow(cd) && .is_continuous_position(v)) as.numeric(v)
  })
  unlist(out, use.names = FALSE)
}

# `L` with the position inputs of `stat` mapped into the transformed space of
# `trans` (`.stat_trans()`). Records the transforms applied, by axis, as
# `L$stat_trans` (for `.stat_trans_out()`), and as `L$stat_skip` the rows a
# transform cannot map (a finite value that becomes non-finite, such as 0 on a
# log axis): the stat leaves them out and counts them as non-finite rows. A
# bin stat's explicit `breaks` are mapped too. The data-unit values of a
# mapped axis stay in `L$stat_raw`, for a stat that labels with them.
.stat_trans_in <- function(L, stat, trans) {
  n <- L$n %||% max(0L, lengths(L$values))
  L$stat_skip <- rep(FALSE, n)
  L$stat_trans <- list()
  L$stat_raw <- list()
  io <- .STAT_TRANS[[stat]]
  for (axis in intersect(names(io), names(Filter(Negate(is.null), trans)))) {
    raw <- L$values[[axis]]
    if (!is.numeric(raw) || inherits(raw, c("Date", "POSIXt"))) {
      next
    }
    tr <- trans[[axis]]
    raw <- as.numeric(raw)
    tv <- suppressWarnings(tr$transform(raw))
    # every value overflowing the transform (`exp(800)`) leaves nothing to
    # compute and no axis: say why, as the position training does
    if (!any(is.finite(tv)) && any(is.finite(raw))) {
      .abort_trans_overflow(axis, raw, tv, tr)
    }
    if (length(tv) == n) {
      L$stat_skip <- L$stat_skip | (is.finite(raw) & !is.finite(tv))
    }
    L$values[[axis]] <- tv
    L$stat_trans[[axis]] <- tr
    L$stat_raw[[axis]] <- raw
  }
  if (identical(stat, "bin") && !is.null(L$stat_trans$x)) {
    L <- .bin_breaks_in_trans_space(L, L$stat_trans$x)
  }
  L
}

# A bin layer whose `x` is in the transformed space of `tr`, with its explicit
# `breaks` (given in data units) mapped there too, sorted for a decreasing
# transform such as the reversal.
.bin_breaks_in_trans_space <- function(L, tr) {
  br <- L$stat_params$breaks
  if (!is.numeric(br)) {
    return(L)
  }
  br <- sort(suppressWarnings(tr$transform(br)), na.last = TRUE)
  # A break the transform sends to -Inf / Inf (0 on a log axis) still bounds
  # its outer bin, as in ggplot2: it moves to the outermost finite value, so
  # the bin keeps its rows and has finite edges. With no row beyond the next
  # break the bin is empty and the break is dropped.
  fx <- L$values$x[is.finite(L$values$x)]
  fb <- br[is.finite(br)]
  if (length(fx) && length(fb)) {
    br[br == -Inf] <- if (min(fx) < min(fb)) min(fx) else NA
    br[br == Inf] <- if (max(fx) > max(fb)) max(fx) else NA
  }
  L$stat_params$breaks <- br[is.finite(br)]
  L
}

# A stat's output mapped back from the transformed space of the transforms in
# `applied` (`L$stat_trans`): its position columns (`.STAT_TRANS[[stat]]`) in
# data units. A decreasing transform (the reversal) swaps a range's ends, so
# each `xmin`/`xmax` (`ymin`/`ymax`) pair is sorted back into order.
# A value outside the transform's range (a smooth band or an ellipse dipping
# below 0 on a square-root axis) has no data value: it is held at a finite
# edge of the transform's domain or left out (`.stat_trans_inverse()`).
# An ECDF's padding rows at `-Inf` and `Inf` stand for the ends of the axis,
# not for values, so they stay infinite (`.stat_trans_inverse_ends()`).
.stat_trans_out <- function(sdf, applied, stat) {
  if (!length(applied) || !nrow(sdf)) {
    return(sdf)
  }
  # the stat's own attributes ("dropped") survive the column updates
  extra <- setdiff(names(attributes(sdf)), c("names", "row.names", "class"))
  keep <- attributes(sdf)[extra]
  for (axis in names(applied)) {
    tr <- applied[[axis]]
    for (nm in intersect(.STAT_TRANS[[stat]][[axis]], names(sdf))) {
      if (is.numeric(sdf[[nm]])) {
        sdf[[nm]] <- if (identical(stat, "ecdf")) {
          .stat_trans_inverse_ends(sdf[[nm]], tr)
        } else {
          .stat_trans_inverse(sdf[[nm]], tr)
        }
      }
    }
    lo <- paste0(axis, "min")
    hi <- paste0(axis, "max")
    if (all(c(lo, hi) %in% names(sdf))) {
      a <- sdf[[lo]]
      b <- sdf[[hi]]
      sdf[[lo]] <- pmin(a, b)
      sdf[[hi]] <- pmax(a, b)
    }
  }
  attributes(sdf)[extra] <- keep
  sdf
}

# A stat's output with the class of the dates, date-times or times of day it
# read: each position column (`x`, `xmin`, `xmax`, `xend`, and the same for
# y) on an axis whose input in `L` is a `Date`, `POSIXct` or `hms` comes back
# as one, so the axis trains and labels as that axis would without the stat.
# ggplot2 gets the same from its scales, which take their class from the data
# before any stat runs.
.stat_time_out <- function(sdf, L) {
  if (!nrow(sdf)) {
    return(sdf)
  }
  extra <- setdiff(names(attributes(sdf)), c("names", "row.names", "class"))
  keep <- attributes(sdf)[extra]
  for (axis in c("x", "y")) {
    proto <- L$values[[axis]]
    if (!inherits(proto, c("Date", "POSIXct", "hms"))) {
      next
    }
    cols <- paste0(axis, c("", "min", "max", "end"))
    for (nm in intersect(cols, names(sdf))) {
      v <- sdf[[nm]]
      if (is.numeric(v) && !inherits(v, c("Date", "POSIXct", "difftime"))) {
        sdf[[nm]] <- .as_like_time(as.numeric(v), proto)
      }
    }
  }
  attributes(sdf)[extra] <- keep
  sdf
}

# Transformed values `v` mapped back to data units by `tr`, never to a
# non-finite value. A value outside the image of the transform's `domain` (in
# data units, as a scales transform gives it) has no data value: beyond an
# edge where the domain is finite (sqrt's 0) it is held at that edge, so a
# band or ellipse dipping below 0 on a square-root axis stops at the axis
# origin (ggplot2 draws it past the origin); beyond an edge where the domain
# is infinite (`exp()`'s image starts at 0, from -Inf) it is left out as
# missing, as is any value the inverse sends to a non-finite one. A transform
# with no usable `domain` (none, or one whose image is not an interval, such
# as the reciprocal's) is only inverted.
.stat_trans_inverse <- function(v, tr) {
  out <- tr$inverse(.stat_trans_clamp(v, tr))
  out[!is.finite(out)] <- NA
  out
}

# `.stat_trans_inverse()` for values whose infinite entries mark the ends of
# the axis: an infinite value stays infinite, at the end it names in data
# units, which a decreasing transform (the reversal, or a user's decreasing
# transform) swaps.
.stat_trans_inverse_ends <- function(v, tr) {
  ends <- is.infinite(v)
  out <- .stat_trans_inverse(v, tr)
  if (any(ends)) {
    decreasing <- .stat_trans_decreasing(tr, unique(v[is.finite(v)]))
    out[ends] <- if (decreasing) -v[ends] else v[ends]
  }
  out
}

# Whether the transform `tr` runs down as its data value grows, near the
# transformed values `fin`. Two or more values show it through the inverse
# over their range. With fewer (an ECDF of a single value), the direction is
# read as `.inf_map_direction()` reads a position map's, from where the
# transform sends -Inf and Inf, and failing that (a transform with no
# infinite end, such as the reciprocal) from the inverse just either side of
# the one value, or of 0 when there is none.
.stat_trans_decreasing <- function(tr, fin) {
  if (length(fin) >= 2L) {
    fin <- range(fin)
    return(isTRUE(tr$inverse(fin[2]) < tr$inverse(fin[1])))
  }
  dir <- .inf_map_direction(tr$transform)
  if (!is.na(dir)) {
    return(dir < 0)
  }
  at <- if (length(fin)) fin[1] else 0
  step <- max(abs(at), 1) * 1e-6
  inv <- tryCatch(
    suppressWarnings(tr$inverse(at + c(-step, step))),
    error = function(e) NULL
  )
  is.numeric(inv) &&
    length(inv) == 2L &&
    all(is.finite(inv)) &&
    inv[2] < inv[1]
}

# `v` held inside the image of `tr`'s domain, as `.stat_trans_inverse()`
# describes: held at an edge whose domain end is finite, NA beyond one whose
# domain end is infinite.
.stat_trans_clamp <- function(v, tr) {
  dom <- suppressWarnings(as.numeric(tr$domain))
  if (length(dom) != 2L || anyNA(dom)) {
    return(v)
  }
  img <- suppressWarnings(tr$transform(dom))
  if (length(img) != 2L || anyNA(img) || img[1] == img[2]) {
    return(v)
  }
  o <- order(img)
  img <- img[o]
  dom <- dom[o]
  lo <- !is.na(v) & v < img[1]
  hi <- !is.na(v) & v > img[2]
  v[lo] <- if (is.finite(dom[1])) img[1] else NA
  v[hi] <- if (is.finite(dom[2])) img[2] else NA
  v
}

# A hexbin output `sdf` (in the transformed space of `applied`) with its hex
# centres also kept in the axes' native units, as `.x_native` / `.y_native`,
# which `.emit_hex()` draws at. A lattice centre can fall outside the image of
# the transform's domain (an edge centre below 0 on a sqrt axis, which
# `.stat_trans_inverse()` holds at 0 and `x^2` alone would mirror), so the
# hexagons are not placed through the round trip. A native axis is the transformed one, except a reversed axis,
# drawn as a flipped identity: there it is the data value, the negated centre.
.hex_native_centres <- function(sdf, applied) {
  if (!length(applied) || !nrow(sdf)) {
    return(sdf)
  }
  for (axis in names(applied)) {
    v <- sdf[[axis]]
    sdf[[paste0(".", axis, "_native")]] <- if (
      identical(applied[[axis]], .STAT_REVERSE)
    ) {
      -v
    } else {
      v
    }
  }
  sdf
}

# The constructor to name in a stat's message: the stat registry's `fn`,
# except where
# several constructors share a stat: the bin stat draws both histograms and
# frequency polygons, and the 2-D density stat contours (`mark_contour()`,
# `mark_contour_filled()`) and `mark_density_2d()` (`_filled()`), which alone
# record a `contour_var`.
#
# Given the layer's `constructor`, it is NULL for a stat the layer borrows
# through `stat =` (`mark_bar(stat = "bin")`, `mark_path(stat = "ellipse")`):
# a constructor other than the stat's own made a layer of a mark that takes
# a stat that way (`.STAT_MARK_NEEDS`), so its messages name the stat
# instead (`.stat_who()`).
.stat_fn <- function(L, stat) {
  .stat_constructor(stat, L$mark, L$stat_params, L$constructor)
}
.stat_constructor <- function(
  stat,
  mark,
  stat_params = list(),
  constructor = NULL
) {
  own <- .stat_own_constructor(stat, mark, stat_params)
  if (
    .is_string(constructor) &&
      nzchar(constructor) &&
      !identical(constructor, own) &&
      isTRUE(mark %in% names(.STAT_MARK_NEEDS))
  ) {
    return(NULL)
  }
  own
}
.stat_own_constructor <- function(stat, mark, stat_params) {
  if (identical(stat, "bin") && identical(mark, "line")) {
    return("mark_freqpoly")
  }
  if (identical(stat, "density_2d")) {
    base <- if (is.null(stat_params$contour_var)) {
      "mark_contour"
    } else {
      "mark_density_2d"
    }
    filled <- identical(mark, "contour_filled") || isTRUE(stat_params$filled)
    return(if (filled) paste0(base, "_filled") else base)
  }
  .stat_spec(stat)$fn
}

# What a stat's messages name, as formatted text: the constructor whose stat
# it is (`mark_histogram()`), or the stat itself ("the bin stat") when the
# layer borrows it through `stat =` (`mark_bar(stat = "bin")`), so a message
# never names a constructor the user did not call. A mark computing its own
# stat under the identity stat (a violin's density) names the layer's
# constructor. `start = TRUE` capitalises it to open a sentence.
.stat_who <- function(L, stat, start = FALSE) {
  fn <- if (identical(L$stat, "identity")) {
    .L_constructor(L)
  } else {
    .stat_fn(L, stat)
  }
  if (is.null(fn)) {
    return(paste(if (start) "The" else "the", stat, "stat"))
  }
  cli::format_inline("{.fn {fn}}")
}

# Per row of `L`, does the stat leave it out for a non-finite input (an `Inf`,
# or a missing value on a mark whose missing rows are not removed up front)?
# An `Inf` cannot be binned, smoothed or estimated, so ggplot2's stats remove
# such rows too.
.nonfinite_rows <- function(L, stat) {
  n <- L$n %||% max(0L, lengths(L$values))
  bad <- rep(FALSE, n)
  chans <- .stat_spec(stat)$finite
  if (is.null(chans)) {
    return(bad)
  }
  if (stat %in% c("qq", "qq_line") && is.null(L$values$sample)) {
    chans <- if (!is.null(L$values$y)) "y" else "x"
  }
  for (ch in chans) {
    v <- L$values[[ch]]
    if (is.numeric(v) && length(v) == n) {
      bad <- bad | !is.finite(v)
    }
  }
  bad
}

# Is every row of `L` one the stat leaves out for a non-finite input
# (`.nonfinite_rows()`)? Those rows are reported by the "Removed n rows"
# warning, so a stat left with nothing to compute drops its layer without a
# second warning of its own: an all-zero histogram on a log axis
# says only "Removed 3 rows containing non-finite values", as ggplot2 does.
.all_rows_nonfinite <- function(L, stat) {
  bad <- .nonfinite_rows(L, stat)
  length(bad) > 0L && all(bad)
}

# Say how many rows a stat leaves out for a non-finite input (`bad`, from
# `.nonfinite_rows()`), in ggplot2's wording ("Removed n rows containing
# non-finite values"), rather than dropping them silently. For a stat computed
# outside the compile (a marginal); the compile sums these rows into its
# per-layer warning instead.
.warn_nonfinite <- function(L, stat, bad = .nonfinite_rows(L, stat)) {
  if (any(bad)) {
    who <- .stat_who(L, stat)
    cli::cli_warn(
      "Removed {sum(bad)} row{?s} containing non-finite values ({who}).",
      class = "vellumplot_nonfinite_rows"
    )
  }
  invisible()
}

# Say how many rows fall outside a bin stat's explicit `breaks` and so are in
# no bin. ggplot2 leaves them out silently; vellumplot says so.
.warn_outside_breaks <- function(L, n) {
  if (n > 0L) {
    who <- .stat_who(L, "bin")
    cli::cli_warn(
      "Removed {n} row{?s} containing values outside the bin breaks ({who}).",
      class = "vellumplot_outside_breaks"
    )
  }
  invisible()
}

# A violin, ridge or slab is one polygon per category (and group), so it has
# one fill, colour and alpha. A per-row aesthetic that varies within one shape
# -- typically a continuous `fill` mapped to the value itself -- has no single
# value to paint it with. ggplot2 computes these shapes with a stat
# (`stat_ydensity()`), which drops such an aesthetic with a warning; so do we,
# before training, so no legend promises a gradient the shapes cannot show
# (without the drop, each shape would silently take the fill of its first
# row). An aesthetic constant within every shape (one value per category) is
# kept.
.drop_varying_shape_style <- function(L) {
  n <- L$n %||% max(lengths(L$values))
  cat_axis <- if (identical(L$mark, "ridgeline")) {
    "y"
  } else {
    .dist_axes(.dist_orient(L))[["cat"]]
  }
  cats <- L$values[[cat_axis]]
  if (!n || length(cats) != n) {
    return(L)
  }
  grp <- .group_key(L)
  key <- paste(
    as.character(cats),
    if (is.null(grp)) "" else as.character(grp),
    sep = "\r"
  )
  cells <- split(seq_len(n), key)
  dropped <- character(0)
  for (nm in intersect(.STAT_CARRIED, names(L$values))) {
    v <- L$values[[nm]]
    if (length(v) != n || nm == "group") {
      next
    }
    varies <- any(vapply(
      cells,
      function(i) length(unique(v[i])) > 1L,
      logical(1)
    ))
    if (varies) {
      L$values[[nm]] <- NULL
      L$types[[nm]] <- NULL
      dropped <- c(dropped, nm)
    }
  }
  if (length(dropped)) {
    fn <- .L_constructor(L)
    cli::cli_warn(
      c(
        "{.fn {fn}} dropped {.field {dropped}}: {?it varies/they vary} within one shape.",
        i = "Each {L$mark} is a single polygon with one {dropped[[1]]}. Map a variable that is constant within each category, or a discrete one."
      ),
      class = "vellumplot_dropped_aes"
    )
  }
  L
}

# The per-row styling aesthetics a stat carries through: it neither computes
# them nor consumes them as input (unlike `z` or `sample`), so after the stat
# they must be realigned to its output rows. `.STAT_OWNED` lists what the stat
# output itself supplies.
.STAT_CARRIED <- c(
  "color",
  "fill",
  "group",
  "alpha",
  "size",
  "shape",
  "linetype",
  "linewidth",
  "pattern"
)
.STAT_OWNED <- c(
  "x",
  "y",
  "xmin",
  "xmax",
  "ymin",
  "ymax",
  "width",
  "height",
  "label",
  ".piece",
  ".ring",
  ".x2",
  ".blabel"
)

# Realign every carried aesthetic to the stat's output rows, so a stat that
# changes the row count or order never leaves a pre-stat vector for `rep_len` to
# smear across its output (painting each output row from an arbitrary input row).
#
#   * A row-preserving stat (one output row per surviving input row -- dot plot,
#     outlier callout, count, window) returns `.rows`, the input row of each
#     output row: every carried aesthetic is indexed by it.
#   * A grouped stat returns `group`, the `.group_key()` level of each output
#     row. The aesthetic that *is* the key takes that factor (keeping its level
#     order for the scale), unless it is numeric: a numeric key keeps its
#     values, and so its continuous scale, through the next rule. One constant
#     within every group takes its group's value, so `group = id, color =
#     treatment` keeps each fit's own treatment.
#   * An ungrouped stat keeps an aesthetic only if it is constant.
#
# An aesthetic that varies within a group has no single value for a summary row,
# so it is dropped with a warning (ggplot2 does the same) rather than drawn wrong.
.realign_carried <- function(L, g_in, sdf, after_names, map = NULL) {
  carried <- setdiff(intersect(.STAT_CARRIED, names(L$values)), after_names)
  if (!length(carried)) {
    return(L)
  }
  map <- map %||% .stat_row_map(L, g_in, sdf)
  n_in <- map$n_in %||% max(lengths(L$values[carried]))
  rows <- map$rows
  sgroup <- map$sgroup
  out_group <- map$out_group
  dropped <- character(0)
  for (nm in carried) {
    v <- L$values[[nm]]
    if (length(v) <= 1L || length(v) != n_in) {
      next # a constant, or not a per-input-row vector (the guard checks)
    }
    if (!is.null(rows)) {
      L$values[[nm]] <- v[rows]
      next
    }
    if (!is.null(out_group) && !anyNA(out_group)) {
      # (a number that is the key keeps its values, and so its continuous
      # scale, as each group's own value below)
      if (identical(v, g_in) && !is.numeric(v)) {
        L$values[[nm]] <- sgroup
        next
      }
      per_group <- .per_group_value(v, map)
      if (!is.null(per_group)) {
        L$values[[nm]] <- per_group
        next
      }
    } else if (is.null(sgroup) && length(unique(v)) == 1L) {
      L$values[[nm]] <- v[1L]
      next
    } else if (!is.null(sgroup)) {
      # A stat whose groups are not the layer's key levels: tag colour/fill with
      # the stat's groups, so at least they stay length-consistent.
      if (nm %in% c("color", "fill")) {
        L$values[[nm]] <- sgroup
        next
      }
    }
    L$values[[nm]] <- NULL
    dropped <- c(dropped, nm)
  }
  if (length(dropped)) {
    cli::cli_warn(c(
      "Dropped {.field {dropped}}: {?it varies/they vary} within a group, so a summarised row has no single value.",
      i = "Map it to a variable that is constant within each group, or set {.arg group} to match."
    ))
  }
  L
}

# How a stat's output rows relate to its input rows, for realigning anything
# carried per input row (aesthetics, interactivity, provenance):
#   `rows`      the input row of each output row (a row-preserving stat's `.rows`);
#   `members`   the input rows each output row stands for -- `rows` as a list,
#               or a stat's own `members` attribute when one output row merges
#               several input rows (`.stat_sum()`'s coincident points);
#   `sgroup`, `out_group`, `in_group`, `glevs`  a grouped stat's output group
#               and the layer's `.group_key()` levels it indexes;
#   `elements`  for a counting stat, the output row each input row is counted
#               in (`.stat_elements()`);
#   `element_rows`  for a summarising stat, the input rows each output row
#               summarises (`.stat_element_rows()`), or NULL;
#   `n_in`, `n_out`  input and output row counts.
.stat_row_map <- function(L, g_in, sdf, stat = L$stat, x_in = L$values$x) {
  rows <- sdf$.rows
  sgroup <- sdf$group
  glevs <- if (!is.null(g_in)) .cat_levels(g_in)
  members <- attr(sdf, "members") %||% (if (!is.null(rows)) as.list(rows))
  in_group <- if (!is.null(g_in)) match(as.character(g_in), glevs)
  out_group <- if (!is.null(sgroup) && !is.null(g_in)) {
    match(as.character(sgroup), glevs)
  }
  elements <- if (is.null(rows)) .stat_elements(x_in, L, g_in, sdf, stat)
  # A binning stat other than the counting ones may still say which output
  # row counts each input row (a hexbin); provenance reads it.
  binned <- elements %||%
    (if (is.null(rows) && isTRUE(length(attr(sdf, "elements")) == L$n)) {
      attr(sdf, "elements")
    })
  list(
    rows = rows,
    members = members,
    sgroup = sgroup,
    glevs = glevs,
    in_group = in_group,
    out_group = out_group,
    elements = elements,
    element_rows = if (is.null(members)) {
      .stat_element_rows(
        binned,
        in_group,
        out_group,
        length(glevs),
        L$n,
        nrow(sdf),
        attr(sdf, "dropped")
      )
    },
    n_in = L$n,
    n_out = nrow(sdf)
  )
}

# The input rows each output row of a summarising stat stands for, so
# provenance can name the rows behind one bar, bin, box or fitted curve rather
# than the whole layer: a counting stat's bar or bin counts the rows
# `elements` assigns it; a grouped stat's row summarises its group's rows (less
# any the stat `dropped`). NULL for an ungrouped summary, where every output row
# stands for the whole layer.
.stat_element_rows <- function(
  elements,
  in_group,
  out_group,
  n_groups,
  n_in,
  n_out,
  dropped = NULL
) {
  if (length(n_in) != 1L || !n_in || !n_out) {
    return(NULL)
  }
  if (!is.null(elements)) {
    if (length(elements) != n_in) {
      return(NULL)
    }
    ok <- !is.na(elements) & elements >= 1L & elements <= n_out
    return(unname(split(
      seq_len(n_in)[ok],
      factor(elements[ok], levels = seq_len(n_out))
    )))
  }
  if (
    is.null(in_group) ||
      is.null(out_group) ||
      anyNA(out_group) ||
      length(in_group) != n_in ||
      !n_groups
  ) {
    return(NULL)
  }
  keep <- setdiff(seq_len(n_in), dropped)
  keep <- keep[!is.na(in_group[keep])]
  by_group <- split(keep, factor(in_group[keep], levels = seq_len(n_groups)))
  .group_rows(out_group, unname(by_group))
}

# A grouped stat's element rows, kept compact: `group` is each output row's
# group and `rows` each group's input rows. A density or an ECDF makes
# hundreds or thousands of output rows per group, and a list holding the
# group's rows once per output row grows with rows x output rows as soon as
# anything flattens it; the compact form is expanded only for the elements a
# consumer asks for (`.element_rows_at()`).
.group_rows <- function(group, rows) {
  structure(list(group = group, rows = rows), class = "vp_group_rows")
}

.is_group_rows <- function(x) inherits(x, "vp_group_rows")

# How many output rows element rows (a list, or `.group_rows()`) describe.
.element_rows_n <- function(x) {
  if (.is_group_rows(x)) length(x$group) else length(x)
}

# The input rows of output rows `i`, one vector per output row, as a list.
.element_rows_at <- function(x, i) {
  if (.is_group_rows(x)) x$rows[x$group[i]] else x[i]
}

# The sorted distinct input rows of output rows `i` together. For the compact
# form only the distinct groups are flattened.
.element_rows_union <- function(x, i) {
  if (.is_group_rows(x)) {
    sort(unique(unlist(x$rows[unique(x$group[i])], use.names = FALSE)))
  } else {
    sort(unique(unlist(x[i], use.names = FALSE)))
  }
}

# For the counting stats, the output row (bar or bin) each input row (with
# position `x`) is counted in, NA for a row counted in none; NULL for any
# other stat. A bar counts the rows of its x category and group; a bin's rows
# are the ones the bin stat recorded (its "elements" attribute). Interactivity is realigned per element with it, so a
# `data_id = cyl` on `mark_bar(x = factor(cyl))` keys each bar by its category.
.stat_elements <- function(x, L, g_in, sdf, stat) {
  n <- L$n %||% length(x)
  if (
    !isTRUE(stat %in% c("count", "bin")) || is.null(x) || is.null(sdf$x) || !n
  ) {
    return(NULL)
  }
  x <- rep_len(x, n)
  gin <- if (is.null(g_in)) rep("", n) else as.character(rep_len(g_in, n))
  gout <- if (is.null(sdf$group)) {
    rep("", nrow(sdf))
  } else {
    as.character(sdf$group)
  }
  if (identical(stat, "bin")) {
    # the bin stat records each row's bin as it counted it (after any `oob`
    # squish, in the scale's transformed space)
    el <- attr(sdf, "elements")
    return(if (length(el) == n) el)
  }
  key_in <- as.character(x)
  key_out <- as.character(sdf$x)
  match(paste(key_in, gin, sep = "\r"), paste(key_out, gout, sep = "\r"))
}

# The value of a per-input-row vector `v` for each output row, when `v` is
# constant within every element (`map$elements`); NULL when it varies within
# one. An element no input row is counted in gets NA.
.per_element_value <- function(v, map) {
  el <- map$elements
  ok <- !is.na(el)
  pairs <- unique(data.frame(el = el[ok], v = v[ok]))
  if (anyDuplicated(pairs$el)) {
    return(NULL)
  }
  out <- v[NA_integer_][rep(1L, map$n_out)]
  out[pairs$el] <- pairs$v
  out
}

# The value of a per-input-row vector `v` for each output row of a grouped stat,
# when `v` is constant within every group (one distinct value per group present);
# NULL when it varies within a group, so a summary row has no single value.
.per_group_value <- function(v, map) {
  in_group <- map$in_group
  if (
    length(unique(paste(in_group, v, sep = "\r"))) != length(unique(in_group))
  ) {
    return(NULL)
  }
  v[match(seq_along(map$glevs), in_group)[map$out_group]]
}

# Realign one per-input-row interactivity vector (a tooltip, data key, hover
# group, ...) to a stat's output rows. The rule, shared by every such value:
#   * a row-preserving stat (`.rows`): each output row takes its own input row's
#     value -- a dot's tooltip is its own observation's, whatever the stat's order;
#   * a counting stat (`elements`): a value constant within each bar or bin is
#     kept per bar or bin (`data_id = cyl` on bars of `cyl`);
#   * a grouped summarising stat: a value constant within each `.group_key()`
#     group is kept per group (a `tooltip = species` on a per-species density);
#   * an ungrouped summarising stat: a value constant across the layer is kept;
#   * otherwise NULL -- a summary row (a bin, a hexagon, a fitted line) stands
#     for many rows and has no single per-row value, so it is dropped rather than
#     drawn against the wrong element.
# A constant or a vector that is not one value per input row is returned as is.
.realign_row_value <- function(v, map) {
  if (is.null(v) || is.null(map) || length(v) != map$n_in) {
    return(v)
  }
  if (!is.null(map$rows)) {
    return(v[map$rows])
  }
  if (!is.null(map$elements)) {
    return(.per_element_value(v, map))
  }
  og <- map$out_group
  if (!is.null(og) && !anyNA(og)) {
    return(.per_group_value(v, map))
  }
  if (is.null(map$sgroup) && length(unique(v)) == 1L) {
    return(rep(v[1L], map$n_out))
  }
  NULL
}

# Realign a layer's interactivity (`L$meta`, from `.resolve_interactivity()`)
# and the per-row `if_false` of its conditional encodings to a stat's output rows
# (see `.realign_row_value()` for the rule). A value that cannot be realigned
# (it varies within the rows one output row stands for) is dropped on its own
# and named in `L$dropped_interactivity`, for the layer's one warning
# (`.warn_lost_interactivity()`); the values that can be kept still reach the
# elements. A `data_id` dropped so leaves the elements a default key, rebuilt
# over the output rows like the key of a layer that declares none.
.realign_meta <- function(L, map) {
  if (is.null(map)) {
    return(L) # an empty stat output draws nothing
  }
  m <- L$meta
  if (!is.null(m)) {
    lost <- character()
    fields <- c(
      "tooltip",
      "hover_group",
      "hover_color",
      "selected_color",
      "href"
    )
    for (nm in fields) {
      if (!is.null(m[[nm]])) {
        v <- .realign_row_value(m[[nm]], map)
        if (is.null(v) && is.null(m$after[[nm]])) {
          lost <- c(lost, nm)
        }
        m[nm] <- list(v)
      }
    }
    # A default key is a placeholder until `.default_keys()` builds the real
    # one at emit (panel, layer, row); it only has to align to the output rows.
    id <- if (isTRUE(m$default_id)) {
      as.character(seq_len(map$n_out))
    } else {
      .realign_row_value(m$data_id, map)
    }
    if (is.null(id)) {
      if (is.null(m$after$data_id)) {
        lost <- c("data_id", lost)
      }
      m$default_id <- TRUE
      id <- as.character(seq_len(map$n_out))
    }
    m$data_id <- id
    m$n <- map$n_out
    # Nothing left to make the elements interactive: no key either.
    kept <- c(fields, if (!isTRUE(m$default_id)) "data_id")
    if (!any(vapply(m[kept], Negate(is.null), logical(1)))) {
      m <- NULL
    }
    L$meta <- m
    if (length(lost)) {
      L$dropped_interactivity <- union(L$dropped_interactivity, lost)
    }
  }
  for (nm in names(L$conditions)) {
    f <- L$conditions[[nm]]$if_false
    if (length(f) > 1L) {
      L$conditions[[nm]]["if_false"] <- list(.realign_row_value(f, map))
    }
  }
  L
}

# Evaluate a layer's `after_stat()` interactivity (`tooltip =
# after_stat(count)`, kept by `.resolve_interactivity()`) against the stat
# output `sdf`, one value per output row, like an `after_stat()` aesthetic.
# The realigned meta (`.realign_meta()`) already has the output's row count.
.after_stat_meta <- function(L, sdf) {
  m <- L$meta
  if (is.null(m) || !length(m$after)) {
    return(L)
  }
  n <- nrow(sdf)
  for (nm in names(m$after)) {
    v <- if (n == 0L) {
      logical(0)
    } else {
      rlang::eval_tidy(m$after[[nm]], data = sdf)
    }
    if (length(v) == 1L && n != 1L) {
      v <- rep(v, n)
    }
    if (length(v) != n) {
      cli::cli_abort(
        c(
          "{.code {nm} = after_stat()} must give 1 or {n} value{?s} (the stat's rows).",
          i = "Got {length(v)}."
        ),
        call = NULL
      )
    }
    m[nm] <- list(if (identical(nm, "data_id")) as.character(v) else v)
  }
  m$after <- NULL
  L$meta <- m
  L
}

# One warning per layer for the interactivity arguments its stat dropped
# (`L$dropped_interactivity`, from `.realign_meta()`, gathered over the facet panels):
# a value that varies within the rows one element stands for (a bin, a
# density curve) has no single value for that element.
.warn_lost_interactivity <- function(spec, panels) {
  for (i in seq_along(spec@layers)) {
    lost <- unique(unlist(lapply(panels, function(p) {
      p$resolved[[i]]$dropped_interactivity
    })))
    if (!length(lost)) {
      next
    }
    lost <- intersect(c("data_id", .INTERACT_ARGS), lost)
    # with nothing else declared left, the elements get no key at all
    kept <- setdiff(names(spec@layers[[i]]@interactivity), lost)
    fn <- .layer_constructor(spec@layers[[i]])
    cli::cli_warn(
      c(
        "{.fn {fn}} drops {.arg {lost}} (layer {i}): {cli::qty(length(lost))}{?it varies/they vary} within the rows one element stands for.",
        i = "A value constant within each bar, bin or group, or an {.fn after_stat} value, is kept.",
        i = if ("data_id" %in% lost && length(kept)) {
          "The elements get a default key instead."
        }
      ),
      class = "vellumplot_interactivity_dropped"
    )
  }
  invisible()
}

# The internal-consistency guard after a stat: every carried aesthetic is now a
# constant or one value per output row. Anything else would be recycled with
# `rep_len()` and silently paint output rows from unrelated input rows.
.check_stat_lengths <- function(L, nrow_out, after_names, stat) {
  for (nm in setdiff(intersect(.STAT_CARRIED, names(L$values)), after_names)) {
    len <- length(L$values[[nm]])
    if (len != 1L && len != nrow_out) {
      cli::cli_abort(
        c(
          "The {.val {stat}} stat left {.field {nm}} with {len} value{?s} for {nrow_out} output row{?s}.",
          i = "A stat that changes the rows must return {.field group} or {.field .rows} so its aesthetics can be realigned."
        ),
        .internal = TRUE
      )
    }
  }
  invisible(L)
}

# An `after_stat()` channel `q` (on aesthetic `aes`) reads the variables
# the stat computed (`adf`); a name that is neither one of them nor bound
# where the channel was written (a spec's sandbox binds none) would fail as
# "object not found". It is reported naming the stat's variables instead.
.check_stat_variables <- function(q, adf, stat, aes) {
  e <- if (rlang::is_quosure(q)) rlang::quo_get_expr(q) else q
  env <- if (rlang::is_quosure(q)) rlang::quo_get_env(q) else emptyenv()
  vars <- setdiff(all.vars(e), c(".data", ".env", names(adf)))
  missing <- vars[!vapply(vars, exists, logical(1), envir = env)]
  if (length(missing)) {
    cli::cli_abort(
      c(
        "{.code after_stat()} on {.field {aes}} reads {.var {missing[1]}}, which stat {.val {stat}} does not compute.",
        "i" = "It computes {.var {names(adf)}}."
      ),
      class = c("vellumplot_unknown_stat_variable", "vellumplot_bad_spec"),
      call = NULL
    )
  }
  invisible()
}

# Fold a stat's output data frame back into the layer. After a stat, the layer's
# data IS the stat output: x (and y) come from it, raw stage-1 inputs are
# replaced. `after_stat()` channels (evaluated against the stat output) take
# precedence over the stat's default y.
.merge_stat <- function(L, sdf, stat = L$stat) {
  after_names <- names(L$after)
  # The pre-stat grouping, taken before any `after_stat()` channel replaces an
  # aesthetic with a stat-output-length vector.
  g_in <- .group_key(L)
  # The pre-stat positions, which a counting stat's elements are found from
  # (`.stat_elements()`) after the stat's `x` replaces them below.
  x_in <- L$values$x
  # An empty stat output (an unpopulated facet cell short-circuits `.apply_stat`
  # with a column-less `data.frame()`) has none of the columns the `after_stat()`
  # channels reference, so evaluating them would abort with "object '<col>' not
  # found". A zero-row layer draws nothing, so a zero-length value is correct --
  # skip the evaluation and let the empty layer render as a blank panel.
  empty <- nrow(sdf) == 0L
  # A horizontal bar's stat runs swapped (`.with_bar_orient()`), but its
  # `after_stat()` expressions name the columns as drawn, as in ggplot2: `x`
  # is the count, `y` the category.
  adf <- sdf
  if (.flips_xy(L) && !empty) {
    hit <- names(adf) %in% names(.FLIP_NAMES)
    names(adf)[hit] <- .FLIP_NAMES[names(adf)[hit]]
  }
  for (nm in after_names) {
    if (!empty) {
      .check_stat_variables(L$after[[nm]], adf, stat, nm)
    }
    L$values[[nm]] <- if (empty) {
      logical(0)
    } else {
      rlang::eval_tidy(L$after[[nm]], data = adf)
    }
    L$types[[nm]] <- .infer_type(L$values[[nm]])
  }
  # An `after_stat()` bound to x takes precedence over the stat's default x, just
  # as it does for y below; only fall back to `sdf$x` when x was not overridden.
  if (!("x" %in% after_names) && !is.null(sdf$x)) {
    L$values$x <- sdf$x
  }
  map <- if (!empty) .stat_row_map(L, g_in, sdf, stat, x_in)
  # Input rows the stat left out; a stat that dropped the whole layer (an
  # empty result from non-empty input) left out every row.
  L$stat_dropped <- attr(sdf, "dropped") %||%
    (if (empty && length(L$values)) seq_len(max(lengths(L$values))))
  if (!empty) {
    L <- .realign_carried(L, g_in, sdf, after_names, map)
  }
  L <- .realign_meta(L, map)
  L <- .after_stat_meta(L, adf)
  if (!("y" %in% after_names) && !is.null(sdf$y)) {
    L$values$y <- sdf$y
    L$types$y <- "quantitative"
  }
  # An empty layer still has the y axis its stat would have produced (a count,
  # a density), so a plot of zero rows trains an empty panel instead of failing
  # for want of a y encoding.
  if (empty && is.null(L$values$y)) {
    L$values$y <- numeric(0)
    L$types$y <- "quantitative"
  }
  if (!is.null(sdf$ymin)) {
    L$values$ymin <- sdf$ymin
    L$values$ymax <- sdf$ymax
  }
  if (!is.null(sdf$xmin)) {
    L$values$xmin <- sdf$xmin
    L$values$xmax <- sdf$xmax
  }
  if (!is.null(sdf$width)) {
    L$values$width <- sdf$width
  }
  if (!is.null(sdf$height)) {
    L$values$height <- sdf$height
  }
  # A hexbin on a transformed axis keeps its hex centres in native units too
  # (`.hex_native_centres()`), which `.emit_hex()` draws at; a dot plot keeps
  # each dot's place in its stack, which `.emit_point()` lays out.
  for (nm in intersect(c(".x_native", ".y_native", ".stackpos"), names(sdf))) {
    L$values[[nm]] <- sdf[[nm]]
  }
  # Contour stats emit ordered vertices grouped into pieces (one polyline/band per
  # piece) and, for filled bands, sub-path rings; the contour emitters read these.
  if (!is.null(sdf$.piece)) {
    L$values$.piece <- sdf$.piece
    L$values$.ring <- sdf$.ring
  }
  # Significance brackets carry a second x endpoint (`.x2`) and a label (`.blabel`)
  # per row; the signif emitter reads these.
  if (!is.null(sdf$.x2)) {
    L$values$.x2 <- sdf$.x2
    L$values$.blabel <- sdf$.blabel
  }
  # A row-filtering stat (e.g. the outlier callout) that keeps a subset of the
  # input rows carries the surviving text labels forward, so a user-mapped
  # `label` aesthetic stays aligned with the reduced row set.
  if (!is.null(sdf$label) && !("label" %in% after_names)) {
    L$values$label <- sdf$label
    L$types$label <- .infer_type(sdf$label)
  }
  L$n <- nrow(sdf)
  if (!empty) {
    .check_stat_lengths(L, L$n, after_names, stat)
  }
  # The rows are now the stat's output, not the input data. A summarising stat's
  # element no longer maps to source rows, so provenance keys the layer whole; a
  # row-preserving stat's `stat_map` lets provenance and late per-row values
  # (`selgroup`) follow each output row back to its input row(s) (see
  # `.layer_source`, `.realign_row_value`).
  L$aggregated <- TRUE
  L$stat_map <- map
  L
}

# The per-row `weight` of a counting or density stat: the mapped
# `weight` channel, or a constant `weight =`, as numbers (a missing weight
# counts as 0, as in ggplot2), or NULL when the layer gives none (every row
# counts once). `keep` subsets them to the rows the stat uses. A weight only
# feeds the stat: it trains no scale and draws no legend.
.stat_weights <- function(L, keep = NULL) {
  w <- L$values$weight %||% L$params$weight
  if (is.null(w)) {
    return(NULL)
  }
  fn <- .L_constructor(L)
  if (!is.numeric(w) && !is.logical(w)) {
    cli::cli_abort(
      "{.fn {fn}}: {.field weight} must be numeric, not {.obj_type_friendly {w}}.",
      call = NULL
    )
  }
  w <- as.numeric(w)
  if (any(is.nan(w) | is.infinite(w))) {
    cli::cli_abort(
      c(
        "{.fn {fn}}: {.field weight} must be finite.",
        x = "It has {sum(is.nan(w) | is.infinite(w))} infinite or NaN value{?s}.",
        i = "A missing weight ({.code NA}) counts as 0."
      ),
      call = NULL
    )
  }
  n <- L$n %||% max(0L, lengths(L$values))
  w <- rep_len(w, n)
  w[is.na(w)] <- 0
  if (!is.null(keep)) {
    w <- w[keep]
  }
  w
}

# One warning for a layer given a `weight` it does not use: ggplot2
# weights only its counting, density, smoothing, box plot, violin, dot plot,
# ellipse and ECDF stats, and
# a weight elsewhere would otherwise vanish without a word. Said when the
# layer is added (`.add_layer()`; `i` is its position), so once per layer
# however many facet panels, groups or animation states it is drawn in.
.MARKS_USING_WEIGHT <- c(
  "mark_histogram",
  "mark_freqpoly",
  "mark_bar",
  "mark_density",
  "mark_bin2d",
  "mark_hex",
  "mark_smooth",
  "mark_quantile",
  "mark_ecdf",
  "mark_count",
  "mark_boxplot",
  "mark_violin",
  "mark_dotplot",
  "mark_ellipse"
)

# Does a bar layer count its rows (`.apply_stat()`)? It does when its value
# axis -- y, or x for a horizontal bar (`.bar_orient()`) -- has no data
# channel (none, or an `after_stat()` one). Read from the spec, before any
# data: a mapped position stands in for its values, which is all
# `.bar_orient()` needs to tell a count from bars of given lengths.
.bar_counts_spec <- function(layer) {
  if (!identical(layer@mark, "bar") || !identical(layer@stat, "identity")) {
    return(FALSE)
  }
  data_pos <- function(a) {
    ch <- layer@encoding[[a]]
    (!is.null(ch) && !isTRUE(ch@after)) || !is.null(layer@params[[a]])
  }
  L <- list(
    mark = "bar",
    stat = "identity",
    stat_params = layer@stat_params,
    values = list(
      x = if (data_pos("x")) TRUE,
      y = if (data_pos("y")) TRUE
    )
  )
  va <- if (identical(.bar_orient(L), "y")) "x" else "y"
  !data_pos(va)
}

.warn_unused_weight <- function(layer, i) {
  has_w <- "weight" %in% names(layer@encoding) || !is.null(layer@params$weight)
  if (!has_w) {
    return(invisible())
  }
  stat <- layer@stat
  counts <- .bar_counts_spec(layer)
  if (
    isTRUE(.stat_spec(stat)$weighted) ||
      layer@mark %in% c("boxplot", "violin") ||
      counts
  ) {
    return(invisible())
  }
  fn <- .layer_constructor(layer)
  marks <- .MARKS_USING_WEIGHT
  cli::cli_warn(
    c(
      "{.fn {fn}} ignores {.field weight} (layer {i}).",
      i = "Marks that use a {.field weight}: {.fn {marks}}."
    ),
    class = "vellumplot_weight_ignored"
  )
  invisible()
}

# Count rows per x (per x and group, if a colour/fill is mapped). x (and the
# group) are kept as factors so a custom factor level order survives into the
# trained position/colour scales rather than being re-sorted alphabetically.
# A missing x (or group) is counted too, as an NA category: the trained scales
# draw it as their trailing "NA" level, as ggplot2 does.
# With a `weight`, each row counts its weight (`.stat_weights()`), as in
# ggplot2; a category with rows keeps its bar even when its weights sum to 0.
.stat_count <- function(L) {
  bins <- attr(L$stat_range$x, "bins")
  if (!is.null(bins)) {
    return(.stat_count_binned(L, bins))
  }
  xlevs <- .cat_levels(L$values$x)
  x <- .level_factor(as.character(L$values$x), xlevs)
  grp <- .group_key(L)
  w <- .stat_weights(L)
  if (is.null(grp)) {
    t <- table(x, useNA = "ifany")
    present <- t > 0
    n <- if (is.null(w)) {
      as.numeric(t[present])
    } else {
      as.numeric(tapply(w, addNA(x, ifany = TRUE), sum, default = 0))[present]
    }
    data.frame(
      x = .level_factor(names(t)[present], xlevs),
      count = n,
      y = n,
      prop = n / sum(n),
      # `density` is an alias of `prop`, kept for code that reads it.
      density = n / sum(n),
      stringsAsFactors = FALSE
    )
  } else {
    glevs <- .cat_levels(grp)
    g <- .level_factor(as.character(grp), glevs)
    agg <- as.data.frame(
      table(x = x, group = g, useNA = "ifany"),
      stringsAsFactors = FALSE
    )
    present <- agg$Freq > 0
    if (!is.null(w)) {
      # the weighted counts, in the table's order (x varies fastest)
      agg$Freq <- as.vector(tapply(
        w,
        list(addNA(x, ifany = TRUE), addNA(g, ifany = TRUE)),
        sum,
        default = 0
      ))
    }
    agg <- agg[present, , drop = FALSE]
    out <- data.frame(
      x = .level_factor(agg$x, xlevs),
      group = .level_factor(agg$group, glevs),
      count = agg$Freq,
      y = agg$Freq,
      # proportion within each group (each group sums to 1), matching ggplot2
      # (an NA group is a group of its own; `ave()` would skip it). ggplot2
      # calls it `prop`; `density` is kept as an alias.
      prop = agg$Freq /
        stats::ave(agg$Freq, addNA(factor(agg$group)), FUN = sum),
      stringsAsFactors = FALSE
    )
    out$density <- out$prop
    out
  }
}

# `.stat_count()` on a binned x scale, whose edges are `bins`
# (`.stat_bin_ranges()`): each row counts in the bin its x falls in, and x
# comes out as the bins' centres, as ggplot2 maps a binned scale before its
# stat. The scale trains on the rows' own x values (`L$binned_seen`), so its
# ticks are those of the same plot with an explicit `y`. Each bar fills 90%
# of its own bin, as ggplot2 draws a bar on a binned axis: the outer bins,
# which run to the data's limits, are wider or narrower than the inner ones,
# and so are their bars. A `width` given to the mark is kept.
.stat_count_binned <- function(L, bins) {
  raw <- L$values$x
  centres <- .binned_centres(raw, bins)
  centres[is.na(raw)] <- NA_real_
  L$values$x <- centres
  L$stat_range <- NULL
  out <- .stat_count(L)
  out$x <- as.numeric(as.character(out$x))
  if (is.null(L$params$width)) {
    # each bar's bin by its position among the bins, not by matching its
    # centre, which has been through text and lost its last digits
    i <- findInterval(
      out$x,
      bins,
      rightmost.closed = TRUE,
      all.inside = TRUE
    )
    out$width <- 0.9 * diff(bins)[i]
    out$width[is.na(out$x)] <- NA_real_
  }
  out
}

# Count coincident (x, y) observations (per group), keeping one row per unique
# point with its count `n` and proportion `prop`. `mark_count()` maps `size` to
# `after_stat(n)`, so overlapping points become one bubble sized by overlap.
.stat_sum <- function(L) {
  Who <- .stat_who(L, "sum", start = TRUE)
  x <- L$values$x
  y <- L$values$y
  # It counts the rows at each (x, y) point, so it needs both, as ggplot2's
  # `stat_sum()` does.
  miss <- c("x", "y")[c(is.null(x), is.null(y))]
  if (length(miss)) {
    cli::cli_abort(
      c(
        "{Who} requires the {.field {miss}} aesthetic{?s}.",
        i = "It counts the rows at each {.field x} and {.field y} position;
          {.fn mark_bar} counts the rows of each category."
      ),
      class = "vellumplot_stat_sum_input",
      call = NULL
    )
  }
  grp <- .group_key(L)
  key <- if (is.null(grp)) {
    paste(as.character(x), as.character(y), sep = "\r")
  } else {
    paste(as.character(x), as.character(y), as.character(grp), sep = "\r")
  }
  first <- !duplicated(key)
  w <- .stat_weights(L)
  # with a `weight`, a point counts the sum of its rows' weights, as in
  # ggplot2
  cnt <- if (is.null(w)) {
    as.integer(table(key)[key[first]])
  } else {
    as.numeric(tapply(w, factor(key, levels = key[first]), sum))
  }
  out <- data.frame(
    x = x[first],
    y = y[first],
    n = cnt,
    stringsAsFactors = FALSE
  )
  # `prop` is the share of the point's group (ggplot2's `stat_sum()`), so each
  # group's bubbles sum to 1; ungrouped, the group is the whole layer.
  if (is.null(grp)) {
    out$prop <- out$n / sum(out$n)
  } else {
    out$group <- grp[first]
    out$prop <- out$n /
      stats::ave(out$n, addNA(factor(as.character(out$group))), FUN = sum)
  }
  # Each bubble keeps its first row for per-row values (`.rows`) and names every
  # coincident row it merges for provenance (`members`).
  out$.rows <- which(first)
  attr(out, "members") <- unname(split(
    seq_along(key),
    factor(key, levels = key[first])
  ))
  out
}

# The p-values at which the significance stars change.
.SIGNIF_STARS <- c(1e-4, 1e-3, 1e-2, 0.05)

# Format a p-value as text or significance stars. The text follows ggsignif:
# two significant digits, and a bound below machine precision. Rounding to two
# digits can carry a p-value just below a star threshold onto it (0.0499999
# reads "p = 0.05" yet earns a star), so a value is given as many more digits
# as keep it on its own side of every threshold.
.signif_label <- function(p, kind) {
  if (!is.finite(p)) {
    return("NA")
  }
  if (identical(kind, "stars")) {
    c("****", "***", "**", "*", "ns")[sum(p >= .SIGNIF_STARS) + 1L]
  } else if (p < .Machine$double.eps) {
    # Below machine precision the value is not meaningful (it may be exactly
    # 0), so the label states a bound, as ggsignif does.
    sprintf("p < %.2e", .Machine$double.eps)
  } else {
    below <- p < .SIGNIF_STARS
    for (digits in 2:17) {
      # sprintf() never pads; formatC() right-aligns short values such as 0
      # or 1.
      txt <- sprintf("%.*g", digits, p)
      if (identical(as.numeric(txt) < .SIGNIF_STARS, below)) {
        break
      }
    }
    paste("p =", txt)
  }
}

# Pairwise significance brackets. For each `comparisons` pair of `x` groups, run
# `method` on the two groups' `y` and emit one bracket row: its two endpoints
# (`x` = left group, `.x2` = right group), a stacked height `y` (above the data
# so the y-scale expands to show it), and the p-value `.blabel`. The signif
# emitter draws the bracket + label; the y-scale training uses `y`.
.stat_signif <- function(L) {
  x <- as.character(L$values$x)
  y <- as.numeric(L$values$y)
  ok <- !is.na(x) & is.finite(y)
  x <- x[ok]
  y <- y[ok]
  if (!length(y)) {
    cli::cli_abort("{.fn mark_signif} needs finite {.field y} values.")
  }
  levs <- .cat_levels(x)
  sp <- L$stat_params
  comparisons <- sp$comparisons %||%
    lapply(seq_len(length(levs) - 1L), function(i) levs[c(i, i + 1L)])
  if (!length(comparisons)) {
    cli::cli_abort("{.fn mark_signif} needs at least two {.field x} groups.")
  }
  testfun <- match.fun(sp[["method"]] %||% "wilcox.test")
  span <- diff(range(y))
  if (!is.finite(span) || span == 0) {
    span <- 1
  }
  step <- .stat_param(L, "step") * span
  y0 <- max(y)
  rows <- lapply(seq_along(comparisons), function(i) {
    cc <- as.character(comparisons[[i]])
    a <- y[x == cc[1]]
    b <- y[x == cc[2]]
    if (length(a) < 2L || length(b) < 2L) {
      return(NULL)
    }
    p <- tryCatch(
      suppressWarnings(testfun(a, b)$p.value),
      error = function(e) NA_real_
    )
    data.frame(
      x = cc[1],
      .x2 = cc[2],
      y = y0 + step * i,
      # the label above the bracket gets the room a bracket's label has
      # below the next one, so the y-scale shows the top label too
      ymin = y0 + step * i,
      ymax = y0 + step * (i + 1),
      .blabel = .signif_label(p, .stat_param(L, "label")),
      stringsAsFactors = FALSE
    )
  })
  out <- do.call(rbind, rows)
  if (is.null(out) || !nrow(out)) {
    cli::cli_abort(
      "{.fn mark_signif}: no comparable groups (each needs >= 2 finite values)."
    )
  }
  out
}

# Direct labels: one label per colour/fill series at its line end (the row with
# the largest x). `lab` is the series name, `group` realigns the colour so the
# label inherits the series colour. `mark_series_label()` maps `label` to
# `after_stat(lab)` and repels the labels apart.
.stat_series_label <- function(L) {
  n <- if (length(L$values)) max(lengths(L$values)) else 0L
  xn <- suppressWarnings(as.numeric(rep_len(L$values$x, n)))
  yn <- suppressWarnings(as.numeric(rep_len(L$values$y, n)))
  # The line end is the largest-x point, so a discrete/categorical x has no
  # "end" to label -- coercing it to numeric would give all-NA and crash below.
  if (n > 0L && !any(is.finite(xn))) {
    cli::cli_abort(c(
      "{.fn mark_series_label} needs a continuous {.field x} (it labels each series at its largest x).",
      i = "The mapped {.field x} is discrete; use {.fn mark_text} to label a categorical axis."
    ))
  }
  grp <- .group_key(L)
  if (is.null(grp)) {
    i <- which.max(xn)
    return(data.frame(
      x = xn[i],
      y = yn[i],
      lab = "",
      .rows = i,
      stringsAsFactors = FALSE
    ))
  }
  g <- as.character(rep_len(grp, n))
  keep <- vapply(
    unique(g),
    function(lev) {
      sel <- which(g == lev)
      # `which.max` is empty for an all-NA group; fall back to its last row so a
      # single non-finite series never aborts the whole label set.
      m <- which.max(xn[sel])
      if (length(m)) sel[m] else sel[length(sel)]
    },
    integer(1)
  )
  data.frame(
    x = xn[keep],
    y = yn[keep],
    group = g[keep],
    lab = g[keep],
    .rows = keep,
    stringsAsFactors = FALSE
  )
}

# Outlier callout: keep only the rows whose y is an outlier (per colour/fill
# group, and per category of a discrete x), so the text/repel emitter labels
# just the extremes. `"iqr"` flags y outside [Q1 - k*IQR, Q3 + k*IQR] (the
# boxplot rule); `"sd"` flags |y - mean| > k*sd. A user-mapped `label` is
# subset to the survivors (`.merge_stat` carries it); when none is mapped,
# `.olab` (the formatted y value) is the default label.
# On a transformed y the rule applies to the transformed values, as the box
# plot's does (`.STAT_TRANS`), and `.olab` formats the data value.
.stat_outlier <- function(L) {
  n <- if (length(L$values)) max(lengths(L$values)) else 0L
  y <- as.numeric(rep_len(L$values$y, n))
  # A discrete x keeps its categories, which the axis places.
  x <- rep_len(L$values$x, n)
  x_disc <- is.factor(x) || is.character(x) || is.logical(x)
  if (!x_disc) {
    x <- as.numeric(x)
  }
  method <- .stat_param(L, "method", "outlier")
  k <- .stat_param(L, "k", "outlier")
  grp <- .group_key(L, .OUTLIER_GROUP_AES)
  gvec <- if (is.null(grp)) rep_len("", n) else as.character(rep_len(grp, n))
  # On a discrete x each category is its own distribution, as each box of a
  # box plot is: an outlier is judged within its category (and group).
  cell <- if (x_disc) paste(as.character(x), gvec, sep = "\r") else gvec
  is_out <- logical(n)
  for (lev in unique(cell)) {
    sel <- which(cell == lev & is.finite(y))
    yy <- y[sel]
    if (length(yy) < 3L) {
      next # too few to judge an outlier
    }
    flag <- if (method == "sd") {
      s <- stats::sd(yy)
      if (s == 0) rep(FALSE, length(yy)) else abs(yy - mean(yy)) > k * s
    } else {
      q <- stats::quantile(yy, c(0.25, 0.75), names = FALSE)
      iqr <- q[2L] - q[1L]
      yy < q[1L] - k * iqr | yy > q[2L] + k * iqr
    }
    is_out[sel[flag]] <- TRUE
  }
  keep <- which(is_out)
  out <- data.frame(x = x[keep], y = y[keep], stringsAsFactors = FALSE)
  if (!is.null(grp)) {
    out$group <- gvec[keep]
  }
  lab <- L$values$label
  if (!is.null(lab)) {
    out$label <- rep_len(lab, n)[keep]
  }
  y_data <- rep_len(L$stat_raw$y %||% y, n)
  out$.olab <- format(y_data[keep], trim = TRUE)
  out$.rows <- keep
  out
}

# The bin edges of a histogram over the finite values `x`, with ggplot2's
# semantics (`bin_breaks_bins()` / `bin_breaks_width()`):
#   * `breaks` -- used as given (sorted);
#   * `binwidth` -- bins of that width, aligned so one edge falls on `boundary`
#     (or one centre on `center`); with neither, on `binwidth / 2`, which puts
#     the data's ends in the outer halves of their bins;
#   * else `bins` -- `bins` bins whose width is `range / (bins - 1)`, so the
#     outer bins are centred on the smallest and largest values, unless a
#     `boundary` or `center` is given to align them. A `boundary` that puts an
#     end of the range on a bin edge makes the width `range / bins` instead,
#     so that end opens no extra bin. One bin spans the range.
# The range is `rng`, the trained range of the panel's scale
# (`.stat_bin_ranges()`), or else the range of `x`. `who` names the stat in
# its messages (`.stat_who()`); `grid = TRUE` for the 2-D bins, which take no
# `binwidth`.
.bin_breaks <- function(
  x,
  sp,
  rng = NULL,
  who = cli::format_inline("{.fn mark_histogram}"),
  grid = FALSE
) {
  if (!is.null(sp$breaks)) {
    return(sort(unique(as.numeric(sp$breaks))))
  }
  rng <- rng %||% range(x)
  boundary <- sp$boundary
  center <- sp$center
  width <- sp$binwidth
  if (is.null(width)) {
    bins <- sp$bins %||% .stat_default("bin", "bins")
    if (scales::zero_range(rng)) {
      width <- 0.1
    } else if (bins == 1L) {
      return(rng)
    } else {
      width <- diff(rng) / (bins - 1)
      if (is.null(center)) {
        boundary <- boundary %||% (rng[1] - width / 2)
        if (any(rng %% width == boundary %% width)) {
          width <- diff(rng) / bins
        }
      }
    }
  }
  if (is.null(boundary)) {
    boundary <- if (is.null(center)) width / 2 else center - width / 2
  }
  origin <- boundary + floor((rng[1] - boundary) / width) * width
  # the small correction keeps a maximum that sits on an edge from opening an
  # empty extra bin (ggplot2's `1 - 1e-08`)
  max_x <- rng[2] + (1 - 1e-08) * width
  if ((max_x - origin) / width > 1e6) {
    cli::cli_abort(c(
      "{who} would make more than a million bins.",
      i = if (grid) {
        "Use fewer {.arg bins}."
      } else {
        "Use a larger {.arg binwidth} or fewer {.arg bins}."
      }
    ))
  }
  breaks <- seq(origin, max_x, by = width)
  if (length(breaks) == 1L) {
    breaks <- c(breaks, breaks + width)
  }
  breaks
}

# The bin index of each value of `x` for `breaks`, ggplot2's way: bins are
# closed on the right (`(a, b]`, the first also taking its left edge) or on the
# left, with the edges nudged by a tiny fuzz so a value that sits on an edge
# after floating-point error still lands in the bin it belongs to. A value
# outside the breaks gets NA.
.bin_index <- function(x, breaks, closed = "right") {
  fuzz <- 1e-08 * stats::median(diff(breaks))
  nb <- length(breaks)
  fuzzy <- if (identical(closed, "left")) {
    breaks + c(rep(-fuzz, nb - 1L), fuzz)
  } else {
    breaks + c(-fuzz, rep(fuzz, nb - 1L))
  }
  # `cut(labels = FALSE)` without its checks, which cost as much as the
  # binning on a large layer: the breaks are sorted and distinct
  .bincode(x, fuzzy, right = !identical(closed, "left"), include.lowest = TRUE)
}

# The values `v` of a bin stat's binned axis held to the scale range `rng`
# (`.stat_bin_ranges()`) by the scale's `oob` handler, when it is one that
# moves values (`oob = "squish"`): ggplot2 applies it before the stat. The
# handlers that remove values did so before the stat (`.censored_position_rows()`).
.stat_range_oob <- function(v, rng) {
  oob <- attr(rng, "oob")
  if (is.null(oob)) {
    return(v)
  }
  out <- suppressWarnings(as.numeric(oob(v, range = as.numeric(rng))))
  if (length(out) != length(v)) {
    return(v)
  }
  out[is.na(out) & !is.na(v)] <- v[is.na(out) & !is.na(v)]
  out
}

# Bin a continuous x (per group) and count per bin. The breaks (`.bin_breaks()`)
# are laid over the panel's scale range (`L$stat_range$x`) and shared
# by every group. Per bin: its centre `x`, `width`, `count`,
# `density` (count / (total * width), so each group integrates to 1),
# `ncount` / `ndensity` (scaled to a maximum of 1). `pad = TRUE` (the frequency
# polygon) adds an empty bin at each end so the polygon starts and ends at 0.
.stat_bin <- function(L) {
  rng <- L$stat_range$x
  x0 <- .stat_range_oob(as.numeric(L$values$x), rng)
  ok <- is.finite(x0)
  x <- x0[ok]
  who <- .stat_who(L, "bin", start = TRUE)
  if (!length(x)) {
    if (.all_rows_nonfinite(L, "bin")) {
      return(data.frame())
    }
    return(.stat_drop_layer("{who} needs at least one finite value."))
  }
  sp <- L$stat_params
  breaks <- .bin_breaks(x, sp, rng, who)
  nb <- length(breaks) - 1L
  idx <- .bin_index(x, breaks, sp$closed %||% .stat_default("bin", "closed"))
  # Rows outside explicit `breaks` fall in no bin: recorded as the
  # result's "outside_breaks" attribute (indices into the layer's rows).
  outside <- which(ok)[is.na(idx)]
  centers <- (utils::head(breaks, -1L) + breaks[-1L]) / 2
  widths <- diff(breaks)
  grp <- .group_key(L)
  glevs <- if (is.null(grp)) "" else .cat_levels(grp)
  ng <- length(glevs)
  # the group of each row as an integer code (NA: no group level), so the
  # counts are one `tabulate()` over bin x group cells
  gi <- if (is.null(grp)) {
    rep(1L, length(x))
  } else {
    gch <- as.character(grp)[ok]
    out <- match(gch, glevs)
    out[is.na(gch)] <- NA_integer_
    out
  }
  cell <- idx + nb * (gi - 1L)
  w <- .stat_weights(L, ok)
  tab <- if (is.null(w)) {
    matrix(tabulate(cell, nb * ng), nb, ng)
  } else {
    matrix(
      tapply(w, factor(cell, levels = seq_len(nb * ng)), sum, default = 0),
      nb,
      ng
    )
  }
  parts <- lapply(seq_along(glevs), function(k) {
    count <- as.numeric(tab[, k])
    xc <- centers
    w <- widths
    if (isTRUE(sp$pad)) {
      count <- c(0, count, 0)
      xc <- c(xc[1] - w[1], xc, xc[nb] + w[nb])
      w <- c(w[1], w, w[nb])
    }
    total <- sum(count)
    dens <- if (total > 0) count / (total * w) else count
    df <- data.frame(
      x = xc,
      count = count,
      y = count,
      width = w,
      density = dens,
      ncount = if (max(count) > 0) count / max(count) else count,
      ndensity = if (max(dens) > 0) dens / max(dens) else dens
    )
    if (!isTRUE(sp$pad)) {
      # the bar edges, so the x axis is trained to cover the outer bars
      df$xmin <- xc - w / 2
      df$xmax <- xc + w / 2
    }
    if (!is.null(grp)) {
      df$group <- factor(glevs[k], levels = glevs)
    }
    df
  })
  out <- do.call(rbind, parts)
  attr(out, "outside_breaks") <- outside
  # The output row each input row is counted in (NA for none), for realigning
  # per-row interactivity per bin (`.stat_elements()`): each group's rows are
  # one block of bins, padded by an empty bin at each end with `pad`.
  per_group <- nb + if (isTRUE(sp$pad)) 2L else 0L
  el <- rep(NA_integer_, length(x0))
  el[ok] <- (gi - 1L) * per_group + idx + if (isTRUE(sp$pad)) 1L else 0L
  attr(out, "elements") <- el
  out
}

# Bin a continuous (x, y) into a grid of about `bins` cells per axis; one row
# per non-empty cell with its centre, count, edges (`xmin`, `xmax`, `ymin`,
# `ymax`) and cell width/height. The breaks are ggplot2 4.0's
# (`.bin2d_breaks()`), laid over the panel's scale ranges
# (`L$stat_range`), and on a transformed axis they are laid in the
# transform's space, so the cells are regular on that axis. A row
# outside the breaks (a scale's limits under `oob = "keep"`) is in no cell:
# recorded as the result's "outside_breaks" attribute.
#
# Per group (`.group_key()`): every group is counted on the one grid laid over
# all the layer's points, so the groups' cells coincide and each cell row
# carries its group (and so its colour) instead of all groups being pooled.
.stat_bin2d <- function(L) {
  rx <- L$stat_range$x
  ry <- L$stat_range$y
  x0 <- .stat_range_oob(as.numeric(L$values$x), rx)
  y0 <- .stat_range_oob(as.numeric(L$values$y), ry)
  xy <- .finite_xy(x0, y0)
  who <- .stat_who(L, "bin2d", start = TRUE)
  if (!length(xy$x)) {
    if (.all_rows_nonfinite(L, "bin2d")) {
      return(data.frame())
    }
    return(.stat_drop_layer(
      "{who} needs at least one finite (x, y) pair."
    ))
  }
  bins <- .stat_param(L, "bins", "bin2d")
  xb <- .bin2d_breaks(xy$x, bins, rx, who)
  yb <- .bin2d_breaks(xy$y, bins, ry, who)

  nx <- length(xb) - 1L
  ny <- length(yb) - 1L
  ix <- .bin_index(x0, xb)
  iy <- .bin_index(y0, yb)
  fin <- is.finite(x0) & is.finite(y0)
  outside <- which(fin & (is.na(ix) | is.na(iy)))
  w <- .stat_weights(L)
  out <- .per_group(
    L,
    length(x0),
    function(idx, gn, grouped, k) {
      ok <- fin[idx] & !is.na(ix[idx]) & !is.na(iy[idx])
      if (!any(ok)) {
        return(NULL)
      }
      fx <- factor(ix[idx][ok], levels = seq_len(nx))
      fy <- factor(iy[idx][ok], levels = seq_len(ny))
      tab <- table(fx, fy)
      # every occupied cell is drawn; with a `weight`, it counts the sum of
      # its rows' weights, as ggplot2 does
      cells <- which(tab > 0, arr.ind = TRUE)
      count <- if (is.null(w)) {
        tab
      } else {
        tapply(w[idx][ok], list(fx, fy), sum, default = 0)
      }
      i <- cells[, 1]
      j <- cells[, 2]
      data.frame(
        x = (xb[i] + xb[i + 1L]) / 2,
        y = (yb[j] + yb[j + 1L]) / 2,
        count = as.numeric(count[cells]),
        width = xb[i + 1L] - xb[i],
        height = yb[j + 1L] - yb[j],
        xmin = xb[i],
        xmax = xb[i + 1L],
        ymin = yb[j],
        ymax = yb[j + 1L]
      )
    },
    paste(who, "needs at least one finite (x, y) pair."),
    usable = is.finite(x0) & is.finite(y0)
  )
  if (length(outside)) {
    out <- .stat_dropped(out, c(attr(out, "dropped"), outside))
    attr(out, "outside_breaks") <- outside
  }
  out
}

# The breaks of one axis of `mark_bin2d()`, as ggplot2 4.0's `stat_bin_2d()`
# lays them for `bins` over the range `rng` (the panel's scale range, else
# that of `v`): `.bin_breaks()` with a boundary at 0, so bins of width
# range / (bins - 1), or range / bins when an end of the range falls on that
# alignment; one bin spanning the range for `bins = 1`, and 0.1 wide bins for
# a range too narrow to split (`scales::zero_range()`, as ggplot2).
.bin2d_breaks <- function(
  v,
  bins,
  rng = NULL,
  who = cli::format_inline("{.fn mark_bin2d}")
) {
  .bin_breaks(v, list(bins = bins, boundary = 0), rng, who, grid = TRUE)
}

# The 2-D scalar field to contour: a kernel density estimate of (x, y) (the
# default), or a supplied `z` surface reshaped from a regular (x, y) grid.
# Returns the grid coords `gx`/`gy` and a matrix `gz` with **rows = x, cols = y**
# -- the base-R convention `vl_contour()` uses (`dim(z) == c(length(x),
# length(y))`, as `image()`/`contour()`/`outer(xs, ys, f)` do).
#
# `lims` (`c(xmin, xmax, ymin, ymax)`) fixes the KDE grid; a grouped contour
# passes the whole layer's range so every group is estimated over the same
# window and its rings close inside it rather than at its own points' edge.
.contour_field <- function(L, lims = NULL) {
  x <- as.numeric(L$values$x)
  y <- as.numeric(L$values$y)
  z <- L$values$z
  if (!is.null(z)) {
    # A grid position the axis cannot show (a zero or negative value on a log
    # axis) is left out with its cells, and the rest of the surface contoured,
    # as in ggplot2; the "Removed n rows" warning counts those rows.
    ok <- is.finite(x) & is.finite(y)
    z <- rep_len(z, length(x))[ok]
    x <- x[ok]
    y <- y[ok]
    ux <- sort(unique(x))
    uy <- sort(unique(y))
    # A complete regular grid needs the right row count AND one z per cell; a
    # count-only check passes a duplicated cell paired with a missing one, which
    # would leave a silent NA hole in the surface.
    if (
      length(ux) * length(uy) != length(z) ||
        anyDuplicated(cbind(match(y, uy), match(x, ux)))
    ) {
      cli::cli_abort(c(
        "Contouring a {.arg z} surface needs {.arg x}/{.arg y} on a complete regular grid.",
        i = "Got {length(x)} rows for a {length(ux)} x {length(uy)} grid; every (x, y) cell must appear exactly once."
      ))
    }
    m <- matrix(NA_real_, nrow = length(ux), ncol = length(uy))
    m[cbind(match(x, ux), match(y, uy))] <- as.numeric(z)
    list(gx = ux, gy = uy, gz = m)
  } else {
    .need_pkg("MASS", "2-D density contours (mark_contour())")
    xy <- .finite_xy(x, y)
    x <- xy$x
    y <- xy$y
    if (length(x) < 3L) {
      cli::cli_abort("A 2-D density contour needs at least 3 finite points.")
    }
    sp <- L$stat_params
    ng <- sp$n %||% .stat_default("density_2d", "n")
    # Bandwidths as ggplot2's stat_density_2d(): `h` (default MASS's normal
    # reference `bandwidth.nrd()` per axis, also kde2d's own default) times
    # `adjust`.
    h <- rep_len(
      sp$h %||% c(MASS::bandwidth.nrd(x), MASS::bandwidth.nrd(y)),
      2L
    ) *
      rep_len(sp$adjust %||% .stat_default("density_2d", "adjust"), 2L)
    if (any(!is.finite(h) | h <= 0)) {
      cli::cli_abort(c(
        "A 2-D density needs a positive bandwidth on both axes.",
        i = "Do {.arg x} and {.arg y} both vary? Otherwise set {.arg h}."
      ))
    }
    kd <- MASS::kde2d(
      x,
      y,
      h = h,
      n = ng,
      lims = lims %||% c(range(x), range(y))
    )
    # kde2d's z is already [x, y] (rows = x) -- exactly what vl_contour() wants.
    z <- switch(
      sp$contour_var %||% .stat_default("density_2d", "contour_var"),
      density = kd$z,
      ndensity = kd$z / max(kd$z, na.rm = TRUE),
      count = kd$z * length(x)
    )
    list(gx = kd$x, gy = kd$y, gz = z)
  }
}

# Contour break levels: explicit `breaks`, else a `binwidth` grid, else ~`bins`
# pretty cuts. Only levels strictly inside the field range are kept -- except,
# with `lowest = TRUE` (filled bands), the highest break at or below the field's
# minimum too: it bounds ggplot2's lowest band, `(b0, b1]`, which covers the
# whole field below the first inner level. Every break, inside the range or
# not, rides along as `attr(, "all")`: a band's upper bound is the next one.
# A `binwidth` grid reaches the first multiple at or above the maximum, so the
# top band has an upper bound, as ggplot2's `fullseq()` grid does.
.contour_breaks <- function(gz, sp, lowest = FALSE) {
  rng <- range(gz, na.rm = TRUE)
  br <- if (!is.null(sp$breaks)) {
    sort(unique(as.numeric(sp$breaks)))
  } else if (!is.null(sp$binwidth)) {
    bw <- sp$binwidth
    seq(floor(rng[1] / bw) * bw, ceiling(rng[2] / bw) * bw, by = bw)
  } else {
    pretty(rng, n = sp$bins %||% .stat_default("density_2d", "bins"))
  }
  inner <- br[br > rng[1] & br < rng[2]]
  below <- br[br <= rng[1]]
  if (lowest && length(inner) && length(below)) {
    inner <- c(max(below), inner)
  }
  structure(inner, all = br)
}

# Is the point (`px`, `py`) inside the ring `x`, `y` (even-odd ray casting)?
.point_in_ring <- function(px, py, x, y) {
  n <- length(x)
  j <- c(n, seq_len(n - 1L))
  crosses <- (y > py) != (y[j] > py) &
    px < (x[j] - x) * (py - y) / (y[j] - y) + x
  sum(crosses, na.rm = TRUE) %% 2L == 1L
}

# The interval labels of the bands `(low, high]`, as ggplot2's
# `stat_contour_filled()` writes them: every bound formatted with the same
# number of significant digits (3, or more until no two breaks read alike).
.band_labels <- function(low, high, digits = 3L) {
  breaks <- unique(c(low, high))
  while (anyDuplicated(format(breaks, digits = digits, trim = TRUE))) {
    digits <- digits + 1L
  }
  sprintf(
    "(%s, %s]",
    format(low, digits = digits, trim = TRUE),
    format(high, digits = digits, trim = TRUE)
  )
}

# The filled bands' `level` columns, as ggplot2's `stat_contour_filled()`
# gives them: `level_low` and `level_high` (the band's breaks), `level_mid`,
# `nlevel` (the upper bound over the largest), and `level`, the interval as an
# ordered factor of the bands drawn. `all` is every break, the labels are
# formatted over all its bands as ggplot2 does.
.band_columns <- function(df, all) {
  if (!nrow(df)) {
    df$level <- factor(character(), ordered = TRUE)
    df$level_low <- df$level_high <- df$level_mid <- df$nlevel <- numeric()
    return(df)
  }
  lows <- all[-length(all)]
  highs <- all[-1L]
  labels <- .band_labels(lows, highs)
  i <- match(df$level, lows)
  df$level_low <- lows[i]
  df$level_high <- highs[i]
  df$level_mid <- (df$level_low + df$level_high) / 2
  df$nlevel <- df$level_high / max(df$level_high)
  drawn <- sort(unique(i))
  df$level <- factor(labels[i], levels = labels[drawn], ordered = TRUE)
  df
}

# Are the grid coordinates `g` evenly spaced (to rounding)?
.evenly_spaced <- function(g) {
  if (length(g) < 3L) {
    return(TRUE)
  }
  d <- diff(g)
  isTRUE(all(abs(d - mean(d)) <= 1e-8 * max(abs(mean(d)), .Machine$double.eps)))
}

# Pad a contour field with a border far below every level, so each filled
# band's contour closes on itself along the edge of the data grid. Closing an
# open contour along the grid boundary (`.close_contour_ring()`) has to guess
# which side holds the band, and for a band that spans two peaks (faithful's
# lowest level) it guessed the outside, flooding the panel. The padded rows sit
# a hair outside the grid: the iso-lines meet the original boundary to within
# 1e-6 of a cell, as the border value is ~1e6 ranges below the field.
.pad_field <- function(fld) {
  gz <- fld$gz
  rng <- range(gz, na.rm = TRUE)
  low <- rng[1] - 1e6 * max(diff(rng), abs(rng[1]), 1)
  step <- function(g) {
    if (length(g) > 1L) diff(range(g)) / (length(g) - 1L) else 1
  }
  pad <- function(g) c(g[1] - step(g), g, g[length(g)] + step(g))
  m <- matrix(low, nrow(gz) + 2L, ncol(gz) + 2L)
  m[2:(nrow(gz) + 1L), 2:(ncol(gz) + 1L)] <- gz
  m[is.na(m)] <- low
  list(gx = pad(fld$gx), gy = pad(fld$gy), gz = m)
}

# Empty contour vertex table (the shape .emit_contour / .emit_contour_filled read).
.empty_contour_df <- function() {
  data.frame(
    x = numeric(),
    y = numeric(),
    level = numeric(),
    .piece = integer(),
    .ring = integer()
  )
}

# `vl_contour()` output -> the ordered vertex table `.emit_contour()` reads: one
# `.piece` per traced contour (chained polyline). A closed contour comes back as
# an open sequence, so its first point is repeated to close the ring.
.vl_contour_lines_df <- function(cc) {
  if (!nrow(cc)) {
    return(.empty_contour_df())
  }
  ids <- unique(cc$id)
  parts <- lapply(seq_along(ids), function(k) {
    e <- cc[cc$id == ids[k], , drop = FALSE]
    if (isTRUE(e$closed[1])) {
      e <- rbind(e, e[1L, , drop = FALSE])
    }
    data.frame(
      x = e$x,
      y = e$y,
      level = e$level[1],
      .piece = k,
      .ring = NA_integer_
    )
  })
  do.call(rbind, parts)
}

# Close an *open* contour -- one that leaves the grid, so its endpoints sit on
# the domain boundary -- into a filled ring by walking the domain rectangle
# clockwise from the contour's end point back to its start, inserting the corners
# passed along the way. `vl_contour()` orients every traced line consistently
# (the field-above-level side on the right), so the clockwise return keeps that
# region enclosed instead of cutting a straight chord across the panel (which
# leaves triangular wedges). Endpoints not on the boundary -- which should not
# occur for an open marching-squares contour -- fall back to a straight close.
.close_contour_ring <- function(ex, ey, xlim, ylim) {
  x0 <- xlim[1]
  x1 <- xlim[2]
  y0 <- ylim[1]
  y1 <- ylim[2]
  eps <- 1e-9 * max(x1 - x0, y1 - y0, 1)
  # Clockwise perimeter parameter t in [0, 4): left edge up [0, 1), top edge
  # right [1, 2), right edge down [2, 3), bottom edge left [3, 4). Corners fall
  # at the integers t = 0, 1, 2, 3.
  perim_t <- function(px, py) {
    if (abs(px - x0) <= eps) {
      return((py - y0) / (y1 - y0))
    }
    if (abs(py - y1) <= eps) {
      return(1 + (px - x0) / (x1 - x0))
    }
    if (abs(px - x1) <= eps) {
      return(2 + (y1 - py) / (y1 - y0))
    }
    if (abs(py - y0) <= eps) {
      return(3 + (x1 - px) / (x1 - x0))
    }
    NA_real_
  }
  n <- length(ex)
  t_end <- perim_t(ex[n], ey[n])
  t_start <- perim_t(ex[1], ey[1])
  if (is.na(t_end) || is.na(t_start)) {
    return(list(x = ex, y = ey))
  }
  corner_x <- c(x0, x0, x1, x1) # t = 0, 1, 2, 3
  corner_y <- c(y0, y1, y1, y0)
  span <- (t_start - t_end) %% 4 # clockwise arc length from end back to start
  off <- (c(0, 1, 2, 3) - t_end) %% 4 # each corner's clockwise offset from end
  keep <- which(off > eps & off < span - eps)
  keep <- keep[order(off[keep])]
  list(x = c(ex, corner_x[keep]), y = c(ey, corner_y[keep]))
}

# `vl_contour()` output -> filled bands. Each contour becomes a filled ring, and
# the rings are ordered by level ascending so an inner (higher) level paints over
# the outer (lower) one -- painter's order, which for the nested closed loops of
# a density gives the layered filled look without an even-odd band construction.
# An open contour (one that exits the `xlim`/`ylim` grid) is closed along the
# domain boundary so it fills the region on the field-above-level side rather
# than closing with a chord that would slice a wedge across the panel.
#
# The contours at `cap`, the top band's upper bound when no band lies above
# it, are not bands: each band takes them as holes (its piece is drawn
# even-odd), so the field above `cap` stays unfilled.
.vl_contour_bands_df <- function(cc, xlim, ylim, cap = NULL) {
  if (!nrow(cc)) {
    return(.empty_contour_df())
  }
  ids <- unique(cc$id)
  pieces <- lapply(ids, function(i) cc[cc$id == i, , drop = FALSE])
  # a sliver traced where the padded border meets a grid corner (fewer than
  # three vertices) encloses nothing
  pieces <- pieces[vapply(pieces, nrow, integer(1)) >= 3L]
  ring_of <- function(e) {
    if (isTRUE(e$closed[1])) {
      list(x = e$x, y = e$y)
    } else {
      .close_contour_ring(e$x, e$y, xlim, ylim)
    }
  }
  is_cap <- vapply(
    pieces,
    function(e) !is.null(cap) && identical(e$level[1], cap),
    logical(1)
  )
  holes <- lapply(pieces[is_cap], ring_of)
  pieces <- pieces[!is_cap]
  if (!length(pieces)) {
    return(.empty_contour_df())
  }
  pieces <- pieces[order(vapply(pieces, function(e) e$level[1], numeric(1)))]
  parts <- lapply(seq_along(pieces), function(k) {
    e <- pieces[[k]]
    outer <- ring_of(e)
    # contours do not cross, so a hole is inside this ring when one of its
    # points is
    inside <- vapply(
      holes,
      function(h) .point_in_ring(h$x[1], h$y[1], outer$x, outer$y),
      logical(1)
    )
    rings <- c(list(outer), holes[inside])
    data.frame(
      x = unlist(lapply(rings, `[[`, "x")),
      y = unlist(lapply(rings, `[[`, "y")),
      level = e$level[1],
      .piece = k,
      .ring = rep(seq_along(rings), lengths(lapply(rings, `[[`, "x")))
    )
  })
  do.call(rbind, parts)
}

# stat_density_2d / stat_contour: trace iso-lines (or, when `filled`, filled
# iso-rings) of the 2-D field with the engine's marching-squares
# `vellum::vl_contour()`. Output is an ordered vertex table consumed by
# .emit_contour / .emit_contour_filled. Needs no `isoband`.
#
# Per group (`.group_key()`): each group gets its own field -- its own KDE, so
# `mark_contour(color = Species)` draws one set of rings per species rather than
# one KDE of every point pooled. The break levels are shared, computed over all
# the groups' fields, so a level means the same density in every group.
.stat_density_2d <- function(L) {
  # Every row at a position the axis cannot show: the "Removed n rows"
  # warning says so, and the layer draws nothing.
  if (.all_rows_nonfinite(L, "density_2d")) {
    return(data.frame())
  }
  grp <- .group_key(L)
  g <- .stat_groups(grp, L$n %||% length(L$values$x))
  lims <- NULL
  if (!is.null(grp) && is.null(L$values$z)) {
    xy <- .finite_xy(as.numeric(L$values$x), as.numeric(L$values$y))
    if (length(xy$x)) {
      lims <- c(range(xy$x), range(xy$y))
    }
  }
  fields <- lapply(names(g$groups), function(gn) {
    idx <- g$groups[[gn]]
    Lg <- L
    Lg$values <- lapply(L$values, function(v) {
      if (length(v) > 1L) v[idx] else v
    })
    Lg$n <- length(idx)
    if (!is.null(grp) && is.null(L$values$z)) {
      # A group with too few points for a density (or none: a facet panel
      # holds only some groups) is left out, as ggplot2 drops it.
      nfin <- length(
        .finite_xy(as.numeric(Lg$values$x), as.numeric(Lg$values$y))$x
      )
      if (nfin < 3L) {
        if (nfin > 0L) {
          cli::cli_warn(
            "Skipping {.field {gn}}: a 2-D density needs at least 3 points."
          )
        }
        return(NULL)
      }
    }
    .contour_field(Lg, lims)
  })
  names(fields) <- names(g$groups)
  fields <- fields[!vapply(fields, is.null, logical(1))]
  if (!length(fields)) {
    return(.stat_drop_layer("A 2-D density needs at least 3 points per group."))
  }
  filled <- isTRUE(L$stat_params$filled)
  gz_all <- unlist(lapply(fields, `[[`, "gz"), use.names = FALSE)
  brks <- .contour_breaks(gz_all, L$stat_params, lowest = filled)
  all_brks <- attr(brks, "all")
  brks <- as.numeric(brks)
  # whether the first level bounds the lowest band (at or below every field)
  has_lowest <- filled && length(brks) && brks[1] <= min(gz_all, na.rm = TRUE)
  if (!length(brks)) {
    cli::cli_abort(c(
      "No contour levels fall inside the data range.",
      i = "Set {.arg breaks} or {.arg binwidth} explicitly."
    ))
  }
  # A filled band runs from its break to the next one. The last break, when
  # none lies above it, is no band's lower bound but the top band's upper
  # one: the field above it is left unfilled, as ggplot2 leaves it.
  cap <- NULL
  if (filled && !any(all_brks > brks[length(brks)])) {
    cap <- brks[length(brks)]
    brks <- brks[-length(brks)]
    if (!length(brks)) {
      cli::cli_abort(c(
        "No contour band falls inside the data range.",
        i = "Set {.arg breaks} or {.arg binwidth} explicitly."
      ))
    }
  }
  pieces <- 0L
  parts <- lapply(names(fields), function(gn) {
    fld <- fields[[gn]]
    levels <- brks
    if (filled) {
      # The lowest band's level can sit at (or below) the field's minimum: trace
      # it a hair below, so cells exactly at the level are inside the band and
      # it covers the whole field, then label it with its break.
      zr <- range(fld$gz, na.rm = TRUE)
      if (has_lowest && levels[1] >= zr[1]) {
        levels[1] <- zr[1] - 1e-9 * max(diff(zr), abs(zr[1]), 1)
      }
      fld <- .pad_field(fld)
    }
    # `vl_contour()` spaces the grid evenly over `xlim` / `ylim`. A grid that
    # is uneven (a `z` surface regular in data units, on a log or sqrt axis)
    # is traced on its cell indices instead and each vertex placed by linear
    # interpolation between its cell's coordinates, which is where marching
    # squares puts it on the uneven grid.
    uneven <- !.evenly_spaced(fld$gx) || !.evenly_spaced(fld$gy)
    gx <- if (uneven) seq_along(fld$gx) - 1 else fld$gx
    gy <- if (uneven) seq_along(fld$gy) - 1 else fld$gy
    xlim <- range(gx)
    ylim <- range(gy)
    cc <- vellum::vl_contour(
      fld$gz,
      levels = c(levels, cap),
      xlim = xlim,
      ylim = ylim
    )
    cc$level <- c(brks, cap)[match(cc$level, c(levels, cap))]
    df <- if (filled) {
      .vl_contour_bands_df(cc, xlim, ylim, cap)
    } else {
      .vl_contour_lines_df(cc)
    }
    if (uneven && nrow(df)) {
      df$x <- stats::approx(gx, fld$gx, df$x, rule = 2)$y
      df$y <- stats::approx(gy, fld$gy, df$y, rule = 2)$y
    }
    # pieces numbered across groups, so no two groups share a polyline / ring
    df$.piece <- df$.piece + pieces
    pieces <<- pieces + length(unique(df$.piece))
    if (!is.null(grp)) {
      df$group <- factor(rep(gn, nrow(df)), levels = g$levels)
    }
    df
  })
  out <- do.call(rbind, parts)
  if (filled) {
    out <- .band_columns(out, all_brks)
  }
  # The rows the density leaves out (a non-finite position, such as a zero on
  # a log axis, or a group too small to estimate), so the layer's "Removed n
  # rows" warning counts them as the stat's own.
  if (is.null(L$values$z)) {
    x <- as.numeric(L$values$x)
    y <- as.numeric(L$values$y)
    gone <- unlist(g$groups[setdiff(names(g$groups), names(fields))])
    return(.stat_dropped(out, c(which(!is.finite(x) | !is.finite(y)), gone)))
  }
  out
}

# Round axial hex coordinates (q, r) to the nearest hex centre via cube rounding
# (Red Blob Games). Vectorised; returns the integer axial coordinates.
.hex_round <- function(q, rax) {
  xc <- q
  zc <- rax
  yc <- -xc - zc
  rx <- round(xc)
  ry <- round(yc)
  rz <- round(zc)
  dx <- abs(rx - xc)
  dy <- abs(ry - yc)
  dz <- abs(rz - zc)
  cond_x <- dx > dy & dx > dz
  cond_z <- !cond_x & (dz > dy)
  rx[cond_x] <- -ry[cond_x] - rz[cond_x]
  rz[cond_z] <- -rx[cond_z] - ry[cond_z]
  list(q = rx, r = rz)
}

# Hexagonal 2-D binning (flat-top). Bins (x, y) into a hex lattice with ~`bins`
# columns across the panel's x scale range (`L$stat_range`, else the data's);
# returns one row per occupied hex with its data-space centre,
# count, and circumradius `width` (in x-data units) used to size the hexagon.
# Binning is done in an isotropic space (y scaled to the x range) so hexes are
# regular there; they render geometrically exact under coord_fixed(). On a
# transformed axis the lattice is laid in the transform's space: the
# centres are mapped back to data units, while `width` and `height` stay in
# transformed units, which are the axis's native units the emitter sizes each
# hexagon in, so its vertices are the back-transformed lattice vertices.
#
# Per group (`.group_key()`): the lattice is laid over all the layer's points,
# then each group is counted on it, so groups share hex centres and every hex
# row carries its own group's colour.
.stat_hexbin <- function(L) {
  Who <- .stat_who(L, "hexbin", start = TRUE)
  x0 <- .stat_range_oob(as.numeric(L$values$x), L$stat_range$x)
  y0 <- .stat_range_oob(as.numeric(L$values$y), L$stat_range$y)
  xy <- .finite_xy(x0, y0)
  if (!length(xy$x)) {
    if (.all_rows_nonfinite(L, "hexbin")) {
      return(data.frame())
    }
    return(.stat_drop_layer(
      "{Who} needs at least one finite (x, y) pair."
    ))
  }
  bins <- .stat_param(L, "bins", "hexbin")
  # the lattice spans the panel's scale range, as ggplot2 sizes its
  # cells from `scale$dimension()`
  xr <- .pad_degenerate_range(L$stat_range$x %||% range(xy$x))
  yr <- .pad_degenerate_range(L$stat_range$y %||% range(xy$y))
  r <- diff(xr) / (bins * 1.5) # circumradius in x-units (flat-top columns at 1.5r)
  asp <- diff(xr) / diff(yr)
  w <- .stat_weights(L)
  # Each input row's hex within its group, and each group's hex count, so the
  # output can say which rows every hex counts (its "elements" attribute).
  local_hex <- rep(NA_integer_, length(x0))
  group_of <- rep(NA_integer_, length(x0))
  n_hex <- integer(0)
  out <- .per_group(
    L,
    length(x0),
    function(idx, gn, grouped, k) {
      ok <- is.finite(x0[idx]) & is.finite(y0[idx])
      if (!any(ok)) {
        return(NULL)
      }
      px <- x0[idx][ok] - xr[1]
      py <- (y0[idx][ok] - yr[1]) * asp # isotropic y in x-units
      ax <- .hex_round((2 / 3 * px) / r, (-1 / 3 * px + sqrt(3) / 3 * py) / r)
      key <- paste(ax$q, ax$r, sep = ",")
      # every occupied hex is drawn; with a `weight`, it counts the sum of its
      # rows' weights, as ggplot2 does
      tab <- if (is.null(w)) {
        table(key)
      } else {
        tapply(w[idx][ok], key, sum)
      }
      local_hex[idx[ok]] <<- match(key, names(tab))
      group_of[idx[ok]] <<- k
      n_hex[k] <<- length(tab)
      qr <- do.call(rbind, lapply(strsplit(names(tab), ","), as.numeric))
      qi <- qr[, 1]
      ri <- qr[, 2]
      cx <- r * 1.5 * qi + xr[1]
      cy_iso <- r * sqrt(3) * (ri + qi / 2)
      cy <- cy_iso / asp + yr[1]
      # `width` is the x-data circumradius; `height` the full y-data extent of a
      # hex (the isotropic r*sqrt(3) un-scaled back to y-data units). The emitter
      # draws each hex from these so they tile data space at any panel aspect.
      data.frame(
        x = cx,
        y = cy,
        count = as.numeric(tab),
        width = r,
        height = r * sqrt(3) / asp
      )
    },
    paste(Who, "needs at least one finite (x, y) pair."),
    usable = is.finite(x0) & is.finite(y0)
  )
  if (nrow(out) && sum(n_hex, na.rm = TRUE) == nrow(out)) {
    start <- c(0L, cumsum(ifelse(is.na(n_hex), 0L, n_hex)))
    attr(out, "elements") <- local_hex + start[group_of]
  }
  out
}

# Split `n` row indices into groups, preserving factor level order (so a custom
# factor order survives into the trained position/colour scales). Returns a named
# list keyed by level, or a single "all" group when ungrouped, plus the levels.
.stat_groups <- function(grp, n) {
  if (is.null(grp)) {
    return(list(groups = list(all = seq_len(n)), levels = NULL))
  }
  glevs <- .cat_levels(grp)
  gc <- as.character(grp)
  # One pass in level order, instead of a which() scan per level (O(n * groups)).
  groups <- split(seq_len(n), factor(gc, levels = glevs))
  # A level with no rows (an unused factor level, or one a facet panel does
  # not hold) is no group at all, as in ggplot2: it is neither computed nor
  # warned about.
  list(groups = groups[lengths(groups) > 0L], levels = glevs)
}

# The shared per-group scaffold for the grouped stats (density/ecdf/qq/qq_line/
# smooth/ellipse/hull). `compute(idx, gn, grouped, k)` gets a group's row indices,
# its level name, whether the layer is grouped, and the group's 1-based index
# (for a `.piece`); it returns that group's stat rows (without the `group`
# column) or NULL to drop the group. The scaffold splits by group, drops the
# NULLs, attaches the `group` factor, warns with `empty_msg` and drops the layer
# when every group is dropped, and rbinds the survivors. `empty_msg` may be a
# function returning the message, or NULL when the groups already said why
# they were dropped; the layer is then dropped silently.
#
# `usable` (a logical per input row, e.g. `is.finite(x)`) marks the rows the stat
# can use. The input rows the stat leaves out -- unusable rows, and every row of
# a dropped group -- are recorded as the result's "dropped" attribute (see
# `.stat_dropped()`).
.per_group <- function(L, n, compute, empty_msg, usable = NULL) {
  grp <- .group_key(L)
  g <- .stat_groups(grp, n)
  glevs <- g$levels
  gnames <- names(g$groups)
  parts <- lapply(seq_along(gnames), function(k) {
    gn <- gnames[[k]]
    df <- compute(g$groups[[gn]], gn, !is.null(grp), k)
    if (is.null(df)) {
      return(NULL)
    }
    if (!is.null(grp)) {
      df$group <- factor(gn, levels = glevs)
    }
    df
  })
  kept <- !vapply(parts, is.null, logical(1))
  parts <- parts[kept]
  if (!length(parts)) {
    if (is.function(empty_msg)) {
      empty_msg <- empty_msg()
    }
    if (is.null(empty_msg)) {
      return(data.frame())
    }
    return(.stat_drop_layer(empty_msg))
  }
  dropped <- c(
    unlist(g$groups[!kept], use.names = FALSE),
    if (!is.null(usable)) which(!usable)
  )
  .stat_dropped(do.call(rbind, parts), dropped)
}

# Warn that a stat leaves out group `gn` (ungrouped: the whole layer) for
# `cause`, plain text such as "its weights sum to 0", naming the stat as
# `who` (`.stat_who()`). A grouped stat keeps its other groups, as ggplot2's
# stats drop a group they cannot compute.
.skip_group_warn <- function(gn, grouped, cause, who) {
  if (grouped) {
    cli::cli_warn("Skipping {.field {gn}}: {cause} ({who}).")
  } else {
    cause <- sub("^its ", "the ", cause)
    who <- paste0(toupper(substr(who, 1, 1)), substring(who, 2))
    cli::cli_warn(
      c("{who}: {cause}.", i = "The layer is dropped."),
      class = "vellumplot_stat_dropped"
    )
  }
  invisible()
}

# What is wrong with one group's weights `wi` for a fit or a quantile, as a
# cause for `.skip_group_warn()`, or NULL when they are usable (or absent).
.weight_problem <- function(wi) {
  if (is.null(wi)) {
    return(NULL)
  }
  if (any(wi < 0)) {
    return("its weights include negative values")
  }
  if (sum(wi) <= 0) {
    return("its weights sum to 0")
  }
  NULL
}

# Record which input rows (indices into the layer's rows) a stat left out of its
# computation -- a non-finite value, or a group too small to summarise -- as the
# output's "dropped" attribute. `.merge_stat()` keeps it as `L$stat_dropped`;
# `spec_diagnose()`'s report counts these rows.
.stat_dropped <- function(sdf, rows) {
  attr(sdf, "dropped") <- sort(unique(as.integer(rows)))
  sdf
}

# A stat with nothing to compute (too few points, no finite values) warns and
# returns an empty result, so its layer draws nothing while the rest of the plot
# renders -- ggplot2's behaviour, and the same whether or not the layer is
# grouped. `.merge_stat()` turns the zero-row result into an empty layer.
.stat_drop_layer <- function(msg, env = parent.frame()) {
  cli::cli_warn(
    c(msg, i = "The layer is dropped."),
    class = "vellumplot_stat_dropped",
    .envir = env
  )
  data.frame()
}

# Keep only the positions where both x and y are finite (a common pre-filter for
# the 2-D stats).
.finite_xy <- function(x, y) {
  ok <- is.finite(x) & is.finite(y)
  list(x = x[ok], y = y[ok])
}

# Expand a degenerate (zero-width) range so downstream binning has a non-zero
# span to divide.
.pad_degenerate_range <- function(rng) {
  if (diff(rng) == 0) rng + c(-0.5, 0.5) else rng
}

# A 1-D kernel density of x (per group): a dense (x, density) curve, with its
# `count`, `scaled`, `ndensity` and `wdensity` variants and the group's `n`. Groups with fewer than 2 finite points are
# skipped with a warning (a density needs >= 2).
#
# As in ggplot2, the curve is evaluated over the scale's range only, never the
# ~3-bandwidth tails `stats::density()` pads by default: over the trained range
# of the panel's x scale (`trim = FALSE`, the default, so every group's curve,
# and on a fixed facet axis every panel's, spans the same x; the layer's own x
# range when there is no trained range), or over each group's own range
# (`trim = TRUE`).
.stat_density <- function(L) {
  Who <- .stat_who(L, "density", start = TRUE)
  who <- .stat_who(L, "density")
  # A density runs along one position (as ggplot2's `stat_density()`): `y`
  # would be ignored. A density along y arrives here with its axes swapped.
  if (!is.null(L$values$x) && !is.null(L$values$y)) {
    cli::cli_abort(
      c(
        "{Who} must only have an {.field x} {.emph or} {.field y} aesthetic.",
        i = "Map {.field x} for a density along x, or only {.field y} for one along y."
      ),
      call = NULL
    )
  }
  # a squishing `oob` moves the values onto the scale's limits first, as
  # ggplot2's scale does before the stat
  x <- .stat_range_oob(as.numeric(L$values$x), L$stat_range$x)
  adjust <- .stat_param(L, "adjust", "density")
  bw <- .stat_param(L, "bw", "density")
  trim <- isTRUE(.stat_param(L, "trim", "density"))
  layer_rng <- if (length(L$stat_range$x) == 2L) {
    as.numeric(L$stat_range$x)
  } else {
    .finite_range(x)
  }
  # groups skipped with a warning of their own, out of all the groups
  n_skipped <- 0L
  grp <- .group_key(L)
  n_groups <- if (is.null(grp)) 1L else length(.cat_levels(grp))
  w <- .stat_weights(L)
  if (!is.null(w)) {
    # As ggplot2, whose density fails ("Computation failed") on them.
    if (any(w < 0)) {
      return(.stat_drop_layer(
        "{Who} needs non-negative {.field weight}s."
      ))
    }
    if (is.null(.group_key(L)) && sum(w[is.finite(x)]) <= 0) {
      return(.stat_drop_layer(
        "{Who}: the {.field weight}s sum to 0."
      ))
    }
  }
  .per_group(
    L,
    length(x),
    function(idx, gn, grouped, k) {
      fin <- is.finite(x[idx])
      xi <- x[idx][fin]
      if (length(xi) < 2) {
        if (grouped) {
          cli::cli_warn(
            "Skipping {.field {gn}}: {who} needs at least 2 points."
          )
          n_skipped <<- n_skipped + 1L
        }
        return(NULL)
      }
      rng <- if (trim) range(xi) else layer_rng
      # The bandwidth is chosen from the values alone, weighted or not, as
      # in ggplot2 (`.density_bw()`); given up front, `density()` does not
      # warn that a rule ignores the weights. A rule that cannot choose one
      # from this group's values (all equal) skips the group, not the plot.
      bwi <- tryCatch(.density_bw(xi, bw), error = function(e) NA_real_)
      if (!isTRUE(is.finite(bwi) && bwi > 0)) {
        cause <- if (length(unique(xi)) == 1L) {
          cli::format_inline(
            "the {.val {bw}} bandwidth rule needs values that are not all equal"
          )
        } else {
          cli::format_inline(
            "the {.val {bw}} bandwidth rule cannot choose a bandwidth"
          )
        }
        .skip_group_warn(gn, grouped, cause, who)
        n_skipped <<- n_skipped + 1L
        return(NULL)
      }
      d <- if (is.null(w)) {
        stats::density(
          xi,
          bw = bwi,
          adjust = adjust,
          from = rng[1],
          to = rng[2]
        )
      } else {
        # Weighted, as ggplot2: the weights normalised to sum to 1.
        wi <- w[idx][fin]
        if (sum(wi) <= 0) {
          cli::cli_warn(
            "Skipping {.field {gn}}: its {.field weight}s sum to 0 ({who})."
          )
          n_skipped <<- n_skipped + 1L
          return(NULL)
        }
        stats::density(
          xi,
          weights = wi / sum(wi),
          bw = bwi,
          adjust = adjust,
          from = rng[1],
          to = rng[2]
        )
      }
      # As ggplot2's `stat_density()`: `count` scales the density by the
      # number of points (weights aside), `wdensity` by the sum of the
      # weights (the number of points unweighted), and `scaled` and its
      # alias `ndensity` to a maximum of 1; `n` is the number of points.
      nx <- length(xi)
      w_sum <- if (is.null(w)) nx else sum(w[idx][fin])
      data.frame(
        x = d$x,
        y = d$y,
        density = d$y,
        count = d$y * nx,
        scaled = d$y / max(d$y),
        ndensity = d$y / max(d$y),
        wdensity = d$y * w_sum,
        n = nx
      )
    },
    # When every group was skipped with its own warning, that is the whole
    # story: no second, generic warning.
    function() {
      if (n_skipped < n_groups) {
        paste(Who, "needs at least 2 finite points.")
      }
    },
    usable = is.finite(x)
  )
}

# Warn about aggregated categories whose summary is `NA` (an empty group, or a
# summary of data containing `NA` when `fun` does not remove it -- e.g. the
# default `mean` without `na.rm = TRUE`), and return the keep mask. Both branches
# of `.stat_aggregate` use this so the grouped and ungrouped paths drop `NA`
# summaries on identical terms.
.drop_na_summary <- function(is_na) {
  if (any(is_na)) {
    cli::cli_warn(
      "Dropped {sum(is_na)} categor{?y/ies} with a missing summary value ({.code NA})."
    )
  }
  !is_na
}

# Summarise y per x category (per group) with `fun` (default mean), called
# with `fun.args` after the values. `fun` sees
# every value in a category (including NAs); a category whose summary is `NA` is
# dropped with a warning, and a category with no rows is left out. The grouped path uses `na.action = na.pass` so it feeds
# `fun` the same NA-inclusive values the ungrouped `tapply` path does.
#
# A row the y transform cannot map (`L$stat_skip`, e.g. a 0 on a log axis) is
# left out of its category, and recorded as dropped.
.stat_aggregate <- function(L) {
  x <- L$values$x
  y <- as.numeric(L$values$y)
  f <- .stat_fun(.stat_param(L, "fun", "aggregate"))
  args <- L$stat_params[["fun.args"]] %||% list()
  fun <- if (length(args)) function(v) do.call(f, c(list(v), args)) else f
  xlevs <- .cat_levels(x)
  xf <- .level_factor(as.character(x), xlevs)
  grp <- .group_key(L)
  skip <- .stat_skip(L, length(y))
  use <- !skip
  # every row unmappable: the "Removed n rows" warning says it all
  if (!any(use)) {
    return(.stat_dropped(data.frame(), which(skip)))
  }
  out <- if (is.null(grp)) {
    # A level with no rows (an unused factor level, or one a facet panel does
    # not hold) is no category at all, as in ggplot2: `tapply()` gives it an
    # `NA` summary, which is neither drawn nor warned about. The grouped
    # path's `aggregate()` leaves it out by itself.
    present <- xlevs %in% as.character(x[use])
    yv <- tapply(y[use], xf[use], fun)[present]
    keep <- .drop_na_summary(is.na(yv))
    data.frame(
      x = .level_factor(xlevs[present][keep], xlevs),
      y = as.numeric(yv[keep])
    )
  } else {
    glevs <- .cat_levels(grp)
    gf <- .level_factor(as.character(grp), glevs)
    agg <- stats::aggregate(
      y ~ xf + gf,
      data = data.frame(y = y, xf = xf, gf = gf)[use, , drop = FALSE],
      FUN = fun,
      na.action = stats::na.pass
    )
    keep <- .drop_na_summary(is.na(agg$y))
    data.frame(
      x = .level_factor(as.character(agg$xf[keep]), xlevs),
      group = .level_factor(as.character(agg$gf[keep]), glevs),
      y = agg$y[keep]
    )
  }
  # a numeric, date or time x stays on a continuous axis, each category at
  # its value, as the summary stat and ggplot2's `stat_summary()` keep it
  if (.is_continuous_group(x)) {
    out$x <- x[match(as.character(out$x), as.character(x))]
  }
  if (any(skip)) .stat_dropped(out, which(skip)) else out
}

# Per input row, is it one a stat's position transform cannot map
# (`.stat_trans_in()`)? All FALSE for a stat computing in data units.
.stat_skip <- function(L, n) {
  sk <- L$stat_skip
  if (length(sk) == n) sk else rep(FALSE, n)
}

# The built-in `fun.data` summaries of `mark_summary()`, by name: ggplot2's
# `mean_se()`, and base-R versions of its Hmisc wrappers `mean_cl_normal()`,
# `mean_sdl()` and `median_hilow()`. Each takes the finite values of one
# category and returns `c(y, ymin, ymax)`; `mult` / `conf.int` follow ggplot2.
.SUMMARY_FUNS <- list(
  mean_se = function(v, mult = 1) {
    m <- mean(v)
    se <- if (length(v) > 1L) stats::sd(v) / sqrt(length(v)) else NA_real_
    c(y = m, ymin = m - mult * se, ymax = m + mult * se)
  },
  mean_cl_normal = function(v, conf.int = 0.95) {
    m <- mean(v)
    n <- length(v)
    h <- if (n > 1L) {
      stats::qt((1 + conf.int) / 2, n - 1L) * stats::sd(v) / sqrt(n)
    } else {
      NA_real_
    }
    c(y = m, ymin = m - h, ymax = m + h)
  },
  mean_sdl = function(v, mult = 2) {
    m <- mean(v)
    s <- if (length(v) > 1L) stats::sd(v) else NA_real_
    c(y = m, ymin = m - mult * s, ymax = m + mult * s)
  },
  median_hilow = function(v, conf.int = 0.95) {
    q <- stats::quantile(v, c(0.5, (1 - conf.int) / 2, (1 + conf.int) / 2))
    c(y = q[[1]], ymin = q[[2]], ymax = q[[3]])
  }
)

# Turn `fun.data` (a name from `.SUMMARY_FUNS` or a function) into a function of
# one category's values returning `c(y, ymin, ymax)`. A user function may
# return a data frame or a named vector with those names (what ggplot2's
# `mean_se()` and the Hmisc wrappers return), so ggplot2's own helpers work.
.summary_fun_data <- function(fun.data, args) {
  f <- if (is.character(fun.data)) .SUMMARY_FUNS[[fun.data]] else fun.data
  function(v) {
    out <- do.call(f, c(list(v), args))
    out <- unlist(as.list(out)[c("y", "ymin", "ymax")])
    if (length(out) != 3L) {
      cli::cli_abort(c(
        "{.arg fun.data} must return {.field y}, {.field ymin} and {.field ymax}.",
        i = "For example {.code fun.data = \"mean_se\"}."
      ))
    }
    out
  }
}

# The function of base R or the stats exports named `name`, or NULL. A
# function the user defines by such a name is not one of them.
.base_stats_fun <- function(name) {
  hit <- get0(name, envir = baseenv(), mode = "function", inherits = FALSE)
  if (is.null(hit) && name %in% getNamespaceExports("stats")) {
    hit <- get0(
      name,
      envir = getNamespace("stats"),
      mode = "function",
      inherits = FALSE
    )
  }
  hit
}

# A stat's function parameter as a function: a function as it is, a name
# looked up in base R and stats first, so a spec that wrote `"median"` for
# `stats::median` (`.fun_param_name()`) computes with it whatever the
# session defines by that name, and any other name as `match.fun()` finds it.
.stat_fun <- function(f) {
  if (is.character(f) && length(f) == 1L && !is.na(f)) {
    hit <- .base_stats_fun(f)
    if (!is.null(hit)) {
      return(hit)
    }
  }
  match.fun(f)
}

# Summarise y per x category (per group) into a point and a range, for
# `mark_summary(fun.data = )` (or `fun.min` / `fun.max`), drawn as a point
# range: ggplot2's `stat_summary()`. Missing values are left out; a category
# with no finite value is dropped.
.stat_summary <- function(L) {
  Who <- .stat_who(L, "summary", start = TRUE)
  x <- L$values$x
  y <- as.numeric(L$values$y)
  sp <- L$stat_params
  args <- sp[["fun.args"]] %||% list()
  summ <- if (!is.null(sp[["fun.data"]])) {
    .summary_fun_data(sp[["fun.data"]], args)
  } else {
    centre <- .stat_fun(sp[["fun"]] %||% "mean")
    lo <- if (!is.null(sp[["fun.min"]])) .stat_fun(sp[["fun.min"]])
    hi <- if (!is.null(sp[["fun.max"]])) .stat_fun(sp[["fun.max"]])
    function(v) {
      yc <- do.call(centre, c(list(v), args))
      c(
        y = yc,
        ymin = if (is.null(lo)) yc else do.call(lo, c(list(v), args)),
        ymax = if (is.null(hi)) yc else do.call(hi, c(list(v), args))
      )
    }
  }
  xlevs <- .cat_levels(x)
  xc <- as.character(x)
  grp <- .group_key(L)
  gc <- if (is.null(grp)) rep("", length(y)) else as.character(grp)
  # a row a position transform cannot map is in no cell
  skip <- .stat_skip(L, length(y))
  use <- which(!skip)
  if (!length(use)) {
    return(.stat_dropped(data.frame(), which(skip)))
  }
  key <- paste(xc, gc, sep = "\r")[use]
  cells <- split(use, factor(key, levels = unique(key)))
  rows <- lapply(cells, function(idx) {
    v <- y[idx]
    v <- v[is.finite(v)]
    if (!length(v)) {
      return(NULL)
    }
    s <- summ(v)
    data.frame(
      x = xc[idx[1]],
      g = gc[idx[1]],
      y = s[["y"]],
      ymin = s[["ymin"]],
      ymax = s[["ymax"]],
      stringsAsFactors = FALSE
    )
  })
  out <- do.call(rbind, rows)
  if (is.null(out)) {
    return(.stat_drop_layer(
      "{Who} needs finite {.field y} values."
    ))
  }
  # a numeric x stays numeric (a continuous axis); a discrete x keeps its levels
  out$x <- if (is.numeric(x)) {
    as.numeric(out$x)
  } else {
    factor(out$x, levels = xlevs)
  }
  if (!is.null(grp)) {
    out$group <- factor(out$g, levels = .cat_levels(grp))
  }
  out$g <- NULL
  # one row per category in axis order (then group order), as ggplot2's
  o <- if (is.null(grp)) order(out$x) else order(out$x, out$group)
  out <- out[o, , drop = FALSE]
  rownames(out) <- NULL
  if (any(skip)) .stat_dropped(out, which(skip)) else out
}

# Supported smoothing methods. "auto" resolves once per layer by the row count
# of its largest group (loess below 1000 rows, gam from there) -- ggplot2's
# rule (`.smooth_resolve()`).
.SMOOTH_METHODS <- c("auto", "lm", "loess", "glm", "gam", "rq")

# Resolve "auto" to a concrete method given the row count of a layer's largest
# group.
.smooth_auto <- function(n) {
  if (n < 1000) "loess" else "gam"
}

# The stat params `sp` of a `mark_smooth()` layer with its method and formula
# settled: "auto" becomes the method for a largest group of `n_max` rows, and
# a missing formula the method's default (`y ~ s(x, bs = "cs")` for gam,
# `y ~ x` otherwise). ggplot2 settles both once per layer and says what it
# chose; so does this. Settled params pass through silently, so the stat can
# settle again whatever reached it unsettled. Without mgcv, gam (asked for or
# chosen) falls back to lm with ggplot2's message, rather than failing the fit.
.smooth_resolve <- function(sp, n_max = NULL) {
  method <- sp[["method"]] %||% "auto"
  what <- character()
  if (identical(method, "auto")) {
    method <- .smooth_auto(n_max)
    what <- paste0("method = '", method, "'")
  }
  if (.gam_unavailable(method)) {
    cli::cli_inform(
      c(
        "The {.arg method} was set to {.val gam}, but {.pkg mgcv} is not installed.",
        "!" = "Falling back to {.code method = \"lm\"}.",
        "i" = "Install {.pkg mgcv} or change the {.arg method} argument to resolve this issue."
      ),
      class = "vellumplot_smooth_fallback"
    )
    method <- "lm"
  }
  if (is.null(sp[["formula"]])) {
    sp[["formula"]] <- if (identical(method, "gam")) {
      y ~ s(x, bs = "cs")
    } else {
      y ~ x
    }
    what <- c(what, paste0("formula = '", deparse(sp[["formula"]]), "'"))
  }
  sp[["method"]] <- method
  if (length(what)) {
    cli::cli_inform(
      "{.fn mark_smooth} using {what}",
      class = "vellumplot_smooth_method"
    )
  }
  sp
}

# The row count of the largest group of the resolved layer `L` (all its rows
# when it is ungrouped).
.largest_group <- function(L) {
  grp <- .group_key(L)
  if (is.null(grp)) {
    return(as.integer(L$n %||% max(0L, lengths(L$values))))
  }
  max(0L, tabulate(match(as.character(grp), unique(as.character(grp)))))
}

# The row count of the largest group of one panel's layer `inp`
# (`.panel_inputs()`), counting the rows removed before the stat for a missing
# or censored position too: ggplot2 counts a group for `method = "auto"`
# before it removes them.
.smooth_panel_rows <- function(spec, inp) {
  data <- inp$layer@data %||% spec@data
  rows <- sort(unique(c(inp$idx, inp$missing_rows, inp$censored_rows)))
  if (!length(rows)) {
    return(0L)
  }
  if (length(rows) == length(inp$idx)) {
    return(.largest_group(inp$L))
  }
  .largest_group(
    .resolve_layer(inp$layer, data[rows, , drop = FALSE], inp$rctx)
  )
}

# Per layer of `spec`, the row count of its largest group over the panels'
# `inputs` (`.panel_inputs()`; NULL for a panel that could not be resolved),
# for the layers `which`.
.smooth_largest <- function(spec, inputs, which) {
  inputs <- Filter(Negate(is.null), inputs)
  vapply(
    which,
    function(i) {
      max(
        0L,
        vapply(inputs, function(inp) .smooth_panel_rows(spec, inp[[i]]), 0L)
      )
    },
    integer(1)
  )
}

# `inputs` (`.panel_inputs()`, one list of layers per panel) with every
# `mark_smooth()` layer's method and formula settled once over all the panels
# (`.smooth_resolve()`), as ggplot2 settles them from the whole layer before
# splitting it into panels.
.settle_smooth <- function(spec, inputs) {
  todo <- which(.unsettled_smooth_layers(spec))
  auto <- .auto_smooth_layers(spec)
  n_max <- .smooth_largest(spec, inputs, todo[auto[todo]])
  names(n_max) <- todo[auto[todo]]
  for (i in todo) {
    if (auto[[i]] && n_max[[as.character(i)]] == 0L) {
      next
    }
    sp <- .smooth_resolve(
      spec@layers[[i]]@stat_params,
      if (auto[[i]]) n_max[[as.character(i)]]
    )
    for (p in seq_along(inputs)) {
      if (!is.null(inputs[[p]])) {
        inputs[[p]][[i]]$L$stat_params <- sp
      }
    }
  }
  inputs
}

# `base` (an animation's spec, before it is split into states or frames) with
# every `mark_smooth()` layer's method and formula settled once over all the
# `specs` its keyframes compile, as ggplot2 settles them over the whole layer:
# one method and one message per animation, not one per keyframe.
.freeze_smooth <- function(base, specs) {
  todo <- which(.unsettled_smooth_layers(base))
  if (!length(todo)) {
    return(base)
  }
  auto <- .auto_smooth_layers(base)
  n_max <- rep(0L, length(base@layers))
  for (s in specs) {
    fa <- .facet_assign(s)
    inputs <- lapply(fa$panels, function(p) .panel_inputs(s, p))
    got <- .smooth_largest(s, inputs, todo[auto[todo]])
    n_max[todo[auto[todo]]] <- pmax(n_max[todo[auto[todo]]], got)
  }
  for (i in todo) {
    if (auto[[i]] && n_max[[i]] == 0L) {
      next
    }
    base@layers[[i]]@stat_params <- .smooth_resolve(
      base@layers[[i]]@stat_params,
      if (auto[[i]]) n_max[[i]]
    )
  }
  base
}

# Is `method` gam, without mgcv to fit it?
.gam_unavailable <- function(method) {
  identical(method, "gam") && !rlang::is_installed("mgcv")
}

# Per layer of `spec`, is it a `mark_smooth()` whose method is "auto"?
.auto_smooth_layers <- function(spec) {
  vapply(
    spec@layers,
    function(l) {
      identical(l@stat, "smooth") &&
        identical(
          l@stat_params[["method"]] %||% .stat_default("smooth", "method"),
          "auto"
        )
    },
    logical(1)
  )
}

# Per layer of `spec`, is it a `mark_smooth()` with a known method whose
# method ("auto", or gam without mgcv) or formula (none given) is still to be
# settled?
.unsettled_smooth_layers <- function(spec) {
  vapply(
    spec@layers,
    function(l) {
      sp <- l@stat_params
      m <- sp[["method"]] %||% "auto"
      identical(l@stat, "smooth") &&
        is.character(m) &&
        length(m) == 1L &&
        m %in% .SMOOTH_METHODS &&
        (identical(m, "auto") ||
          is.null(sp[["formula"]]) ||
          .gam_unavailable(m))
    },
    logical(1)
  )
}

# Fit one group with `method` and predict on the dense grid `xg`, returning a
# data frame of `(x, y[, ymin, ymax])`. The confidence band is a t-interval for
# lm/loess (residual df) and a normal interval for glm/gam (on the link scale,
# back-transformed); quantile regression (`rq`) draws the fitted line only.
.smooth_fit <- function(
  method,
  xi,
  yi,
  xg,
  se,
  level,
  span,
  formula,
  method.args,
  wi = NULL
) {
  d <- data.frame(x = xi, y = yi)
  nd <- data.frame(x = xg)
  z <- stats::qnorm(1 - (1 - level) / 2)
  # A `weight` reaches every fit as its `weights`, as in ggplot2.
  if (!is.null(wi)) {
    method.args$weights <- wi
  }

  if (method == "lm") {
    fo <- formula %||% (y ~ x)
    fit <- do.call(stats::lm, c(list(formula = fo, data = d), method.args))
    pr <- stats::predict(fit, newdata = nd, se.fit = se)
    fitv <- if (se) pr$fit else pr
    out <- data.frame(x = xg, y = fitv)
    if (se) {
      t <- stats::qt(1 - (1 - level) / 2, fit$df.residual)
      out$ymin <- fitv - t * pr$se.fit
      out$ymax <- fitv + t * pr$se.fit
    }
    return(out)
  }

  if (method == "loess") {
    fo <- formula %||% (y ~ x)
    fit <- do.call(
      stats::loess,
      c(list(formula = fo, data = d, span = span), method.args)
    )
    pr <- stats::predict(fit, newdata = nd, se = se)
    fitv <- if (se) pr$fit else pr
    out <- data.frame(x = xg, y = fitv)
    if (se) {
      t <- stats::qt(1 - (1 - level) / 2, pr$df)
      out$ymin <- fitv - t * pr$se.fit
      out$ymax <- fitv + t * pr$se.fit
    }
    return(out)
  }

  if (method == "glm") {
    fo <- formula %||% (y ~ x)
    args <- method.args
    if (is.null(args[["family"]])) {
      args[["family"]] <- stats::gaussian()
    }
    fit <- do.call(stats::glm, c(list(formula = fo, data = d), args))
    pr <- stats::predict(fit, newdata = nd, se.fit = se, type = "link")
    linkinv <- fit$family$linkinv
    fitv <- if (se) pr$fit else pr
    out <- data.frame(x = xg, y = linkinv(fitv))
    if (se) {
      out$ymin <- linkinv(fitv - z * pr$se.fit)
      out$ymax <- linkinv(fitv + z * pr$se.fit)
    }
    return(out)
  }

  if (method == "gam") {
    .need_pkg("mgcv", "{.code mark_smooth(method = \"gam\")}")
    # ggplot2's defaults: a shrinkage cubic regression spline, with the
    # smoothness chosen by REML rather than mgcv's own GCV.
    fo <- formula %||% (y ~ s(x, bs = "cs"))
    # gam looks up smooth constructors (`s`, `te`, ...) in the formula's
    # environment; point it at mgcv's namespace so the default (and a bare
    # `y ~ s(x)` from the caller) resolves without mgcv being attached. A
    # formula from an untrusted spec keeps its sandbox and gets only
    # `s()`, `te()` and `ti()` added, never the whole namespace.
    environment(fo) <- if (identical(environment(fo), .spec_formula_env())) {
      .spec_gam_env()
    } else {
      asNamespace("mgcv")
    }
    args <- method.args
    if (is.null(args[["family"]])) {
      args[["family"]] <- stats::gaussian()
    }
    args[["method"]] <- args[["method"]] %||% "REML"
    fit <- do.call(mgcv::gam, c(list(formula = fo, data = d), args))
    pr <- mgcv::predict.gam(fit, newdata = nd, se.fit = se, type = "link")
    linkinv <- fit$family$linkinv
    fitv <- if (se) pr$fit else pr
    out <- data.frame(x = xg, y = linkinv(fitv))
    if (se) {
      out$ymin <- linkinv(fitv - z * pr$se.fit)
      out$ymax <- linkinv(fitv + z * pr$se.fit)
    }
    return(out)
  }

  if (method == "rq") {
    .need_pkg("quantreg", "{.code mark_smooth(method = \"rq\")}")
    tau <- method.args$tau %||% 0.5
    if (length(tau) != 1) {
      cli::cli_abort(c(
        "{.fn mark_smooth} with {.val rq} takes a single {.arg tau}.",
        i = "For several quantiles, add one {.fn mark_smooth} layer per {.arg tau}."
      ))
    }
    fo <- formula %||% (y ~ x)
    fit <- do.call(
      quantreg::rq,
      c(
        list(formula = fo, tau = tau, data = d),
        method.args[intersect("weights", names(method.args))]
      )
    )
    fitv <- as.numeric(stats::predict(fit, newdata = nd))
    return(data.frame(x = xg, y = fitv))
  }

  cli::cli_abort("Unknown smoothing method {.val {method}}.")
}

# Fit y ~ x (per group) with the requested method and predict on a dense grid,
# with a confidence ribbon where the method supports one.
.stat_smooth <- function(L) {
  Who <- .stat_who(L, "smooth", start = TRUE)
  who <- .stat_who(L, "smooth")
  method <- .stat_param(L, "method", "smooth")
  ok_methods <- .SMOOTH_METHODS
  if (!method %in% ok_methods) {
    cli::cli_abort(c(
      "Unknown {.arg method} {.val {method}} for {.fn mark_smooth}.",
      i = "Use one of {.or {.val {ok_methods}}}."
    ))
  }
  se <- isTRUE(.stat_param(L, "se", "smooth"))
  # Quantile regression has no symmetric confidence band; never draw a ribbon.
  if (identical(method, "rq")) {
    se <- FALSE
  }
  level <- .stat_param(L, "level", "smooth")
  span <- .stat_param(L, "span", "smooth")
  formula <- L$stat_params[["formula"]]
  method.args <- .stat_param(L, "method.args", "smooth")
  x <- as.numeric(L$values$x)
  y <- as.numeric(L$values$y)
  # A layer built into panels arrives settled over all of them
  # (`.settle_smooth()`); one resolved on its own is settled here.
  sp <- .smooth_resolve(
    L$stat_params,
    if (identical(method, "auto")) .largest_group(L)
  )
  method <- sp[["method"]]
  formula <- sp[["formula"]]
  w <- .stat_weights(L)
  n_skipped <- 0L
  grp <- .group_key(L)
  n_groups <- if (is.null(grp)) 1L else length(.cat_levels(grp))
  .per_group(
    L,
    length(x),
    function(idx, gn, grouped, k) {
      ok <- is.finite(x[idx]) & is.finite(y[idx])
      xi <- x[idx][ok]
      yi <- y[idx][ok]
      if (length(unique(xi)) < 2) {
        if (grouped) {
          cli::cli_warn(
            "Skipping {.field {gn}}: {who} needs at least 2 distinct x values."
          )
        }
        return(NULL)
      }
      xg <- seq(min(xi), max(xi), length.out = 80)
      wi <- if (!is.null(w)) w[idx][ok]
      # Weights a fit cannot use skip the group with a warning, as ggplot2's
      # "Failed to fit group" does, instead of aborting the plot.
      cause <- .weight_problem(wi)
      if (!is.null(cause)) {
        .skip_group_warn(gn, grouped, cause, who)
        n_skipped <<- n_skipped + 1L
        return(NULL)
      }
      fit <- function() {
        .smooth_fit(
          method,
          xi,
          yi,
          xg,
          se,
          level,
          span,
          formula,
          method.args,
          wi = wi
        )
      }
      # A group the model cannot fit (a loess through two points) is skipped
      # with a warning and the other groups drawn, as ggplot2's "Failed to
      # fit group" does. vellumplot's own argument errors (a missing package,
      # several `tau`s) still abort.
      tryCatch(fit(), error = function(e) {
        if (inherits(e, "rlang_error")) {
          stop(e)
        }
        what <- if (is.null(wi)) "the fit" else "the weighted fit"
        .skip_group_warn(
          gn,
          grouped,
          paste(what, "failed:", conditionMessage(e)),
          who
        )
        n_skipped <<- n_skipped + 1L
        NULL
      })
    },
    function() {
      if (n_skipped < n_groups) {
        paste(Who, "needs at least 2 distinct x values to fit.")
      }
    },
    usable = is.finite(x) & is.finite(y)
  )
}

# Quantile regression lines (ggplot2's stat_quantile()): per group, one
# `quantreg::rq()` fit of `formula` (default `y ~ x`) per quantile, predicted on
# 100 points across the group's x range (or `xseq`). Each fitted line is its own
# `.piece`, numbered across groups, so the line emitter draws one polyline per
# (group, quantile); `quantile` is available to `after_stat()`.
.stat_quantile <- function(L) {
  Who <- .stat_who(L, "quantile", start = TRUE)
  who <- .stat_who(L, "quantile")
  .need_pkg("quantreg", Who)
  sp <- L$stat_params
  qs <- .stat_param(L, "quantiles", "quantile")
  fo <- sp[["formula"]] %||% (y ~ x)
  margs <- sp[["method.args"]] %||% list()
  x <- as.numeric(L$values$x)
  y <- as.numeric(L$values$y)
  w <- .stat_weights(L)
  n_skipped <- 0L
  grp <- .group_key(L)
  n_groups <- if (is.null(grp)) 1L else length(.cat_levels(grp))
  .per_group(
    L,
    length(x),
    function(idx, gn, grouped, k) {
      ok <- is.finite(x[idx]) & is.finite(y[idx])
      f <- list(x = x[idx][ok], y = y[idx][ok])
      if (length(unique(f$x)) < 2L) {
        if (grouped) {
          cli::cli_warn(
            "Skipping {.field {gn}}: {who} needs at least 2 distinct x values."
          )
        }
        return(NULL)
      }
      d <- data.frame(x = f$x, y = f$y)
      # a `weight` weights each fit, as in ggplot2; weights rq
      # cannot use skip the group
      wargs <- if (!is.null(w)) list(weights = w[idx][ok])
      cause <- .weight_problem(wargs$weights)
      if (!is.null(cause)) {
        .skip_group_warn(gn, grouped, cause, who)
        n_skipped <<- n_skipped + 1L
        return(NULL)
      }
      xg <- sp$xseq %||% seq(min(f$x), max(f$x), length.out = 100)
      nd <- data.frame(x = xg)
      parts <- lapply(seq_along(qs), function(j) {
        fit <- do.call(
          quantreg::rq,
          c(list(formula = fo, tau = qs[j], data = d), margs, wargs)
        )
        data.frame(
          x = xg,
          y = as.numeric(stats::predict(fit, newdata = nd)),
          quantile = qs[j],
          .piece = (k - 1L) * length(qs) + j
        )
      })
      do.call(rbind, parts)
    },
    function() {
      if (n_skipped < n_groups) {
        paste(Who, "needs at least 2 distinct x values to fit.")
      }
    },
    usable = is.finite(x) & is.finite(y)
  )
}

# The empirical cumulative distribution of x (per group): one row per
# distinct x, sorted, against the cumulative proportion there, drawn as a
# right-continuous step, as ggplot2's `stat_ecdf()`. With `pad` (the default)
# a row at `-Inf` (0) and one at `Inf` (1) carry the step out to the panel's
# edges, as ggplot2 pads it.
.stat_ecdf <- function(L) {
  Who <- .stat_who(L, "ecdf", start = TRUE)
  who <- .stat_who(L, "ecdf")
  x <- as.numeric(L$values$x)
  pad <- .stat_param(L, "pad", "ecdf")
  w <- .stat_weights(L)
  grp <- .group_key(L)
  n_groups <- if (is.null(grp)) 1L else length(.cat_levels(grp))
  n_skipped <- 0L
  .per_group(
    L,
    length(x),
    function(idx, gn, grouped, k) {
      ok <- is.finite(x[idx])
      if (!any(ok)) {
        return(NULL)
      }
      if (is.null(w)) {
        xi <- sort(x[idx][ok])
        n <- length(xi)
        y <- seq_len(n) / n
      } else {
        # Weighted, as ggplot2: each step rises by the row's share of the
        # group's total weight.
        o <- order(x[idx][ok])
        xi <- x[idx][ok][o]
        wi <- w[idx][ok][o]
        if (sum(wi) == 0) {
          if (grouped) {
            cli::cli_warn(
              "Skipping {.field {gn}}: its {.field weight}s sum to 0 ({who})."
            )
            n_skipped <<- n_skipped + 1L
          }
          return(NULL)
        }
        y <- cumsum(wi) / sum(wi)
      }
      # a run of tied values is one step, to the proportion after the run
      last <- !duplicated(xi, fromLast = TRUE)
      xi <- xi[last]
      y <- y[last]
      if (pad) {
        xi <- c(-Inf, xi, Inf)
        y <- c(0, y, 1)
      }
      data.frame(x = xi, y = y, ecdf = y)
    },
    # Groups skipped with their own warning, and rows the "Removed n rows"
    # warning reports, need no second message.
    function() {
      if (n_skipped == n_groups || .all_rows_nonfinite(L, "ecdf")) {
        return(NULL)
      }
      if (!is.null(w)) {
        paste0(Who, ": the {.field weight}s sum to 0.")
      } else {
        paste(Who, "needs at least one finite value.")
      }
    },
    usable = is.finite(x)
  )
}

# Sorted sample values against the theoretical quantiles of a reference
# distribution (per group): x = theoretical, y = sample.
.stat_qq <- function(L) {
  Who <- .stat_who(L, "qq", start = TRUE)
  s0 <- L$values$sample %||% L$values$y %||% L$values$x
  s0 <- as.numeric(s0)
  dist <- .stat_fun(.stat_param(L, "distribution", "qq"))
  .per_group(
    L,
    length(s0),
    function(idx, gn, grouped, k) {
      s <- sort(s0[idx])
      s <- s[is.finite(s)]
      if (!length(s)) {
        return(NULL)
      }
      theo <- dist(stats::ppoints(length(s)))
      data.frame(x = theo, y = s, sample = s, theoretical = theo)
    },
    paste(Who, "needs at least one finite sample value."),
    usable = is.finite(s0)
  )
}

# The Q-Q reference line (per group): the line through the 1st and 3rd sample
# quartiles vs the matching theoretical quartiles, drawn across the theoretical
# range.
.stat_qq_line <- function(L) {
  Who <- .stat_who(L, "qq_line", start = TRUE)
  s0 <- L$values$sample %||% L$values$y %||% L$values$x
  s0 <- as.numeric(s0)
  dist <- .stat_fun(.stat_param(L, "distribution", "qq_line"))
  .per_group(
    L,
    length(s0),
    function(idx, gn, grouped, k) {
      s <- sort(s0[idx])
      s <- s[is.finite(s)]
      if (length(s) < 2) {
        return(NULL)
      }
      theo <- dist(stats::ppoints(length(s)))
      sq <- stats::quantile(s, c(0.25, 0.75), names = FALSE)
      tq <- dist(c(0.25, 0.75))
      slope <- diff(sq) / diff(tq)
      intercept <- sq[1] - slope * tq[1]
      xr <- range(theo)
      data.frame(x = xr, y = intercept + slope * xr)
    },
    paste(Who, "needs at least 2 finite sample values."),
    usable = is.finite(s0)
  )
}

# A dot plot: bin x into dot-density bins and stack one dot per observation
# within its bin. Returns one row per observation with x = bin centre, its
# bin's edges, and `.stackpos` = its place in the stack (0.5, 1.5, ...), for
# the point emitter.
.stat_dotplot <- function(L) {
  Who <- .stat_who(L, "dotplot", start = TRUE)
  x0 <- .stat_range_oob(as.numeric(L$values$x), L$stat_range$x)
  # Each dot is one observation, so it keeps its input row (`.rows`): colour and
  # the other carried aesthetics follow their own row through the sort, instead
  # of being recycled in input order over the sorted dots.
  grp <- .group_key(L)
  ok <- which(is.finite(x0))
  # Within a bin the dots stack grouped (by `.group_key()` level, then x), so a
  # coloured stack reads as bands rather than an interleaved mix.
  gk <- if (is.null(grp)) {
    integer(length(x0))
  } else {
    match(as.character(grp), .cat_levels(grp))
  }
  rows <- ok[order(x0[ok], gk[ok])]
  # A `weight` is a number of dots, as in ggplot2: a row stands for that many
  # observations (none for a weight of 0), so it must be a whole number.
  w <- .stat_weights(L)
  if (!is.null(w)) {
    if (any(w < 0 | w != round(w))) {
      cli::cli_abort(
        c(
          "{Who}: {.field weight} must be whole non-negative numbers.",
          i = "Each row is drawn as {.field weight} dots."
        ),
        call = NULL
      )
    }
    rows <- rep(rows, w[rows])
  }
  x <- x0[rows]
  if (!length(x)) {
    return(.stat_drop_layer(
      "{Who} needs at least one finite value."
    ))
  }
  # the default bin width is a 30th of the panel's scale range, as ggplot2's:
  # a second layer or the limits widen it
  span <- diff(L$stat_range$x %||% range(x))
  bw <- L$stat_params$binwidth %||% (if (span > 0) span / 30 else 1)
  if (!is.finite(bw) || bw <= 0) {
    bw <- 1
  }
  # The bins are laid as ggplot2's default `method = "dotdensity"` lays them
  # (`densitybin()`): in x order, a value at or past the current bin's end
  # starts a new bin `bw` wide, and each bin is centred on the range of its
  # values, so a dot stack sits over the values it counts.
  bin <- .dotdensity_bins(x, bw)
  if (!is.null(grp)) {
    o <- order(bin, gk[rows])
    rows <- rows[o]
    x <- x[o]
    bin <- bin[o]
  }
  stack <- stats::ave(seq_along(bin), bin, FUN = seq_along)
  centre <- (stats::ave(x, bin, FUN = min) + stats::ave(x, bin, FUN = max)) / 2
  # As ggplot2's `stat_bindot()`, every dot sits at y = 0 and the layer spans
  # y 0 to 1: the stack is laid out at draw time, one dot diameter (the bin
  # width along x) per dot, so its height on the y axis means nothing. The bin
  # edges train x, so the outer dots are not cut off.
  out <- data.frame(
    x = centre,
    xmin = centre - 0.5 * bw,
    xmax = centre + 0.5 * bw,
    y = 0,
    ymin = 0,
    ymax = 1,
    .stackpos = stack - 0.5,
    count = 1,
    .rows = rows
  )
  .stat_dropped(out, which(!is.finite(x0)))
}

# The dot-density bin of each of the sorted values `x`, as ggplot2's
# `densitybin()` numbers them: a value at or past the end of the current bin
# opens the next one, which ends `bw` after it.
.dotdensity_bins <- function(x, bw) {
  bin <- integer(length(x))
  k <- 0L
  end <- -Inf
  for (i in seq_along(x)) {
    if (x[i] >= end) {
      k <- k + 1L
      end <- x[i] + bw
    }
    bin[i] <- k
  }
  bin
}

# Window (rolling / cumulative / offset) operations on an x-ordered y series.
.WINDOW_OPS <- c(
  "mean",
  "sum",
  "median",
  "min",
  "max",
  "cumsum",
  "cummean",
  "cummax",
  "cummin",
  "lag",
  "lead",
  "rank"
)

# A sliding-window reduction of `y` with window size `k` and alignment
# ("right" = trailing, "left" = leading, "center"). `partial = TRUE` computes at
# the edges from the available (shorter) window; `FALSE` leaves them NA.
.roll <- function(y, k, fun, align, partial) {
  n <- length(y)
  out <- rep(NA_real_, n)
  lead_n <- switch(
    align,
    right = 0L,
    left = k - 1L,
    center = ceiling((k - 1) / 2)
  )
  lag_n <- k - 1L - lead_n
  for (i in seq_len(n)) {
    lo <- max(i - lag_n, 1L)
    hi <- min(i + lead_n, n)
    if (!partial && (hi - lo + 1L) < k) {
      next
    }
    out[i] <- fun(y[lo:hi])
  }
  out
}

# Apply one window op to an x-ordered `y`.
.window_apply <- function(y, op, k, align, partial) {
  n <- length(y)
  switch(
    op,
    cumsum = cumsum(y),
    cummean = cumsum(y) / seq_len(n),
    cummax = cummax(y),
    cummin = cummin(y),
    rank = as.numeric(rank(y, ties.method = "average")),
    lag = c(rep(NA_real_, min(k, n)), utils::head(y, -k)),
    lead = c(utils::tail(y, -k), rep(NA_real_, min(k, n))),
    mean = .roll(y, k, mean, align, partial),
    sum = .roll(y, k, sum, align, partial),
    median = .roll(y, k, stats::median, align, partial),
    min = .roll(y, k, min, align, partial),
    max = .roll(y, k, max, align, partial)
  )
}

# Window transform: a rolling / cumulative / offset statistic of `y` computed
# per group, over rows ordered by `x`. Output is the standard `(x, y[, group])`
# stat shape, so any line/point emitter draws it unchanged. Rows where the
# statistic is undefined (non-partial edges, lag/lead shifts) are dropped, so a
# line does not dip to a gap.
.stat_window <- function(L) {
  op <- L$stat_params$op
  ok_ops <- .WINDOW_OPS
  if (is.null(op) || !op %in% ok_ops) {
    cli::cli_abort(c(
      "{.fn mark_line} {.arg window} needs an {.field op}.",
      i = "Use one of {.or {.val {ok_ops}}}."
    ))
  }
  # Rolling windows default to 7; lag/lead shift by 1 unless told otherwise.
  k <- L$stat_params$k %||% (if (op %in% c("lag", "lead")) 1L else 7L)
  if (!is.numeric(k) || length(k) != 1L || is.na(k) || k < 1 || k != round(k)) {
    cli::cli_abort(c(
      "{.fn mark_line} {.arg window} needs a positive integer {.field k}.",
      i = "Got {.obj_type_friendly {k}}."
    ))
  }
  k <- as.integer(k)
  align <- .stat_param(L, "align", "window")
  partial <- .stat_param(L, "partial", "window")
  x <- as.numeric(L$values$x)
  y <- as.numeric(L$values$y)
  grp <- .group_key(L)
  g <- .stat_groups(grp, length(x))
  glevs <- g$levels
  gnames <- names(g$groups)
  parts <- lapply(gnames, function(gn) {
    i <- g$groups[[gn]]
    o <- order(x[i])
    xi <- x[i][o]
    yi <- y[i][o]
    yo <- .window_apply(yi, op, k, align, partial)
    df <- data.frame(x = xi, y = yo, .rows = i[o])
    if (!is.null(grp)) {
      df$group <- factor(gn, levels = glevs)
    }
    df[is.finite(df$y), , drop = FALSE]
  })
  parts <- parts[vapply(parts, nrow, integer(1)) > 0]
  if (!length(parts)) {
    cli::cli_abort("{.fn mark_line} {.arg window} produced no finite values.")
  }
  out <- do.call(rbind, parts)
  .stat_dropped(out, setdiff(seq_along(x), out$.rows))
}

# Require x and y for the region stats (ellipse/hull), with a clear message.
.need_xy <- function(L, what) {
  if (is.null(L$values$x) || is.null(L$values$y)) {
    cli::cli_abort("{what} needs both {.arg x} and {.arg y}.")
  }
}

# Boundary vertices of a data-space confidence ellipse for one group, following
# ggplot2's `stat_ellipse`: a unit circle transformed by the Cholesky factor of
# the (robust `t`, normal, or Euclidean) covariance, scaled by an F-quantile
# radius, and translated to the centre. Returns a `segments+1 x 2` matrix.
# `w` (or NULL) weights the centre and covariance, as ggplot2 does; the
# degrees of freedom still count every row.
.ellipse_points <- function(x, y, type, level, segments, w = NULL) {
  n <- length(x)
  dfn <- 2
  dfd <- n - 1
  angles <- (0:segments) * 2 * pi / segments
  unit <- cbind(cos(angles), sin(angles))
  w <- if (is.null(w)) rep(1 / n, n) else w / sum(w)
  if (type == "euclid") {
    # A circle of radius `level` (data units) about the mean -- no covariance.
    centre <- c(sum(w * x), sum(w * y))
    pts <- sweep(level * unit, 2, centre, "+")
    return(pts)
  }
  if (type == "t") {
    .need_pkg("MASS", "{.code mark_ellipse(type = \"t\")}")
    fit <- MASS::cov.trob(cbind(x, y), wt = w * n)
    cov <- fit$cov
    centre <- fit$center
  } else {
    fit <- stats::cov.wt(cbind(x, y), wt = w)
    cov <- fit$cov
    centre <- unname(fit$center)
  }
  radius <- sqrt(dfn * stats::qf(level, dfn, dfd))
  chol_decomp <- chol(cov)
  t(centre + radius * t(unit %*% chol_decomp))
}

# Per-group confidence/data ellipse. Emits ordered boundary vertices with a
# per-group `.piece` (so each ellipse is a distinct closed polygon) and the
# `group` column so colour/fill flows back through `.merge_stat`.
.stat_ellipse <- function(L) {
  Who <- .stat_who(L, "ellipse", start = TRUE)
  who <- .stat_who(L, "ellipse")
  .need_xy(L, Who)
  type <- .stat_param(L, "type", "ellipse")
  if (!type %in% c("t", "norm", "euclid")) {
    cli::cli_abort(c(
      "Unknown ellipse {.arg type} {.val {type}}.",
      i = "Use one of {.or {.val {c('t', 'norm', 'euclid')}}}."
    ))
  }
  level <- .stat_param(L, "level", "ellipse")
  segments <- .stat_param(L, "segments", "ellipse")
  x <- as.numeric(L$values$x)
  y <- as.numeric(L$values$y)
  w <- .stat_weights(L)
  n_skipped <- 0L
  .per_group(
    L,
    length(x),
    function(idx, gn, grouped, k) {
      ok <- is.finite(x[idx]) & is.finite(y[idx])
      xi <- x[idx][ok]
      yi <- y[idx][ok]
      if (length(xi) < 3) {
        if (grouped) {
          cli::cli_warn(
            "Skipping {.field {gn}}: {who} needs at least 3 points."
          )
        }
        return(NULL)
      }
      wi <- if (!is.null(w)) w[idx][ok]
      cause <- .weight_problem(wi)
      if (!is.null(cause)) {
        .skip_group_warn(gn, grouped, cause, who)
        n_skipped <<- n_skipped + 1L
        return(NULL)
      }
      pts <- .ellipse_points(xi, yi, type, level, segments, wi)
      data.frame(x = pts[, 1], y = pts[, 2], .piece = k)
    },
    function() {
      if (n_skipped == 0L) {
        paste(Who, "needs at least 3 points to fit.")
      }
    },
    usable = is.finite(x) & is.finite(y)
  )
}

# Per-group convex hull. Emits the hull vertices (counter-clockwise) with a
# per-group `.piece`; `polygon_grob` closes the ring.
.stat_hull <- function(L) {
  Who <- .stat_who(L, "hull", start = TRUE)
  who <- .stat_who(L, "hull")
  .need_xy(L, Who)
  x <- as.numeric(L$values$x)
  y <- as.numeric(L$values$y)
  expand <- .stat_param(L, "expand", "hull")
  # The margin is measured against the whole layer's extent, so every group's
  # hull grows by the same amount.
  xspan <- diff(.finite_range(x) %||% c(0, 1))
  yspan <- diff(.finite_range(y) %||% c(0, 1))
  .per_group(
    L,
    length(x),
    function(idx, gn, grouped, k) {
      f <- .finite_xy(x[idx], y[idx])
      xi <- f$x
      yi <- f$y
      if (length(xi) < 3) {
        if (grouped) {
          cli::cli_warn(
            "Skipping {.field {gn}}: {who} needs at least 3 points."
          )
        }
        return(NULL)
      }
      # chull() lists the hull clockwise; reverse to counter-clockwise.
      h <- rev(grDevices::chull(xi, yi))
      hx <- xi[h]
      hy <- yi[h]
      # `expand` grows the hull outward so it encloses the node markers (whose
      # centres the raw hull passes through). 0 = the tight hull.
      if (expand > 0) {
        off <- .offset_hull(hx, hy, expand, xspan, yspan)
        hx <- off$x
        hy <- off$y
      }
      data.frame(x = hx, y = hy, .piece = k)
    },
    paste(Who, "needs at least 3 points."),
    usable = is.finite(x) & is.finite(y)
  )
}

# Grow a convex polygon (counter-clockwise vertices `x`, `y`) outward by a
# uniform margin with rounded corners: its Minkowski sum with a disc, the
# outline ggforce's hull marks draw. The margin is `expand` of the layer's span
# on each axis (`xspan`, `yspan`), so the offset is done in coordinates where
# both spans are 1 and is the same on every side however long, thin or small
# the hull is. (Scaling about the centroid would barely thicken a long thin
# hull and grow a large one more than a small one.) Each vertex becomes an
# arc between the outward normals of its two edges, with a point every
# `step` radians at most.
.offset_hull <- function(x, y, expand, xspan, yspan, step = pi / 18) {
  sx <- if (isTRUE(xspan > 0)) xspan else 1
  sy <- if (isTRUE(yspan > 0)) yspan else 1
  u <- x / sx
  v <- y / sy
  m <- length(u)
  nxt <- c(seq_len(m)[-1L], 1L)
  # outward normal angle of each edge i -> nxt[i] (counter-clockwise ring)
  ang <- atan2(-(u[nxt] - u), v[nxt] - v)
  ox <- list()
  oy <- list()
  for (i in seq_len(m)) {
    a0 <- ang[c(m, seq_len(m - 1L))][i] # the edge arriving at vertex i
    a1 <- ang[i] # the edge leaving it
    while (a1 < a0) {
      a1 <- a1 + 2 * pi
    }
    a <- seq(a0, a1, length.out = max(2L, ceiling((a1 - a0) / step) + 1L))
    ox[[i]] <- u[i] + expand * cos(a)
    oy[[i]] <- v[i] + expand * sin(a)
  }
  list(x = unlist(ox) * sx, y = unlist(oy) * sy)
}

# The box plot stat (`mark_boxplot()`): per box -- a category on the
# category axis and `.group_key()` sub-group, the cells `.dist_cells()` gives
# the emitter -- the quartiles, Tukey whisker ends and outliers of its values
# (`.box_stats()`), its notches, its number of values `n` (their total weight
# when weighted) and `relvarwidth`, the square root of n that
# `mark_boxplot(varwidth = TRUE)` sizes it by (`.box_relwidth()`).
#
# The stat keeps its input rows, one to one and in order (`keeps_rows` in
# the registry): every row carries the summary of the box it belongs to, and
# `outlier` says whether the row itself is one of its box's outliers. So the
# layer's positions still train the axes and its rows stay its provenance
# keys and its dodge input, as they were before any stat. The public columns
# (`.box_public()`) are named as ggplot2's `stat_boxplot()` names them
# (`xlower`, `xmin`, ... for horizontal boxes); `after_stat()` reads them.
#
# The summary is computed in the value axis's native units, as the scale maps
# them: through its transform, but a reversed axis unnegated, since it is
# drawn flipped rather than negated. The emitter draws from the native
# columns (`.box_q1`, ...; `.box_value` is the native value of each row the
# summary used, NA for one it left out), so a box is drawn from what this stat
# computed. Weights its quartiles cannot use are recorded per box as a cause
# (`.box_skip`) for the emitter to warn about when it skips the box. The
# transform rides along as attribute `value_trans`, for `.box_refit()`.
.stat_boxplot <- function(L) {
  n <- L$n %||% max(0L, lengths(L$values))
  orient <- .dist_orient(L)
  ax <- .dist_axes(orient)
  native <- .dist_stat_native(L, ax[["val"]], n)
  tr <- attr(native, "trans")
  attr(native, "trans") <- NULL
  w <- .stat_weights(L)
  if (!is.null(w)) {
    .need_pkg("quantreg", "a weighted {.fn mark_boxplot}")
  }
  na <- rep(NA_real_, n)
  box <- list(
    .box_value = native,
    .box_q1 = na,
    .box_med = na,
    .box_q3 = na,
    .box_lo = na,
    .box_hi = na,
    .box_n = na,
    .box_out = rep(FALSE, n),
    .box_rel = na,
    .box_skip = rep(NA_character_, n)
  )
  box <- .box_summarise(box, .dist_cells(L, ax[["cat"]]), w)
  sdf <- cbind(
    .box_public(box, tr, orient, L$values[[ax[["val"]]]]),
    as.data.frame(box, stringsAsFactors = FALSE)
  )
  attr(sdf, "value_trans") <- tr
  sdf
}

# The values on axis `axis` of distribution layer `L` (its first `n`) in the
# axis's native units, as a distribution stat computes from them: through the
# axis transform (`L$stat_axis_trans`), but a reversed axis unnegated, since
# it is drawn flipped rather than negated. A value the transform cannot map is
# NA. The transform rides along as attribute `trans` (NULL for none).
.dist_stat_native <- function(L, axis, n) {
  tr <- L$stat_axis_trans[[axis]]
  if (identical(tr, .STAT_REVERSE)) {
    tr <- NULL
  }
  native <- as.numeric(rep_len(L$values[[axis]], n))
  if (!is.null(tr)) {
    native <- suppressWarnings(as.numeric(tr$transform(native)))
  }
  native[!is.finite(native)] <- NA_real_
  attr(native, "trans") <- tr
  native
}

# The native summary columns `box` (as `.stat_boxplot()` lays them out) with
# the boxes of `cells` summarised from their native values `box$.box_value`,
# with weights `w` (one per row, or NULL).
.box_summarise <- function(box, cells, w) {
  native <- box$.box_value
  for (cl in cells) {
    sel <- cl$rows
    # (negative weights have no square root; their box is skipped below)
    box$.box_rel[sel] <- suppressWarnings(.box_relwidth(native[sel], w[sel]))
    sel_fin <- sel[!is.na(native[sel])]
    box$.box_out[sel] <- FALSE
    box$.box_skip[sel] <- NA_character_
    for (nm in c(".box_q1", ".box_med", ".box_q3", ".box_lo", ".box_hi")) {
      box[[nm]][sel] <- NA_real_
    }
    box$.box_n[sel] <- NA_real_
    if (!length(sel_fin)) {
      next
    }
    wi <- if (!is.null(w)) w[sel_fin]
    bs <- .box_stats(native[sel_fin], wi)
    if (is.character(bs)) {
      box$.box_skip[sel] <- bs
      next
    }
    box$.box_q1[sel] <- bs$q[1]
    box$.box_med[sel] <- bs$q[2]
    box$.box_q3[sel] <- bs$q[3]
    box$.box_lo[sel] <- bs$lo
    box$.box_hi[sel] <- bs$hi
    box$.box_n[sel] <- if (is.null(wi)) length(sel_fin) else sum(wi)
    box$.box_out[sel_fin[bs$out]] <- TRUE
  }
  box
}

# The public columns of the box plot stat, which `after_stat()` reads, from
# its native columns `box`: back in data units through the transform `tr`
# (NULL for none; a value outside what it can map back is held at the edge of
# its domain, `.stat_trans_inverse()`), and in the class of the value axis's
# data `proto` on a date or time axis, as the other stats' position outputs
# are. The five box values are named for x on a horizontal box plot
# (`orient = "y"`), as ggplot2 names them.
.box_public <- function(box, tr, orient, proto) {
  # ggplot2's notches: the median +/- 1.58 IQR / sqrt(n)
  notch <- 1.58 * (box$.box_q3 - box$.box_q1) / sqrt(box$.box_n)
  to_data <- function(v) {
    if (!is.null(tr)) {
      v <- .stat_trans_inverse(v, tr)
    }
    if (inherits(proto, c("Date", "POSIXct", "hms"))) {
      v <- .as_like_time(v, proto)
    }
    v
  }
  pub <- data.frame(
    ymin = to_data(box$.box_lo),
    lower = to_data(box$.box_q1),
    middle = to_data(box$.box_med),
    upper = to_data(box$.box_q3),
    ymax = to_data(box$.box_hi),
    notchlower = to_data(box$.box_med - notch),
    notchupper = to_data(box$.box_med + notch),
    n = box$.box_n,
    relvarwidth = box$.box_rel,
    outlier = box$.box_out
  )
  if (identical(orient, "y")) {
    names(pub)[1:5] <- c("xmin", "xlower", "xmiddle", "xupper", "xmax")
  }
  pub
}

# The box plot layer `L` once its value scale is trained (from `scales`):
# where the scale maps a box's values to other ones than the stat summarised
# -- a binned axis snaps them to its bin centres, `oob = "squish"` moves
# those past a limit onto it, an infinite value sits on the panel edge -- the
# box is summarised again from the mapped values, as it is drawn, and its
# `after_stat()` channels and tooltip are evaluated again, so they read the
# summary the viewer sees. `.build_panels()` and an animation's frozen
# scales call it (`.stat_refit_all()`) once the position scales are trained,
# and train the legend scales again when a channel changed. Every other layer
# is returned as it is.
.box_refit <- function(L, scales) {
  sv <- L$values$.box_value
  if (!identical(L$mark, "boxplot") || is.null(sv) || !isTRUE(L$n > 0L)) {
    return(L)
  }
  orient <- .dist_orient(L)
  ax <- .dist_axes(orient)
  sc <- scales[[ax[["val"]]]]
  if (is.null(sc)) {
    return(L)
  }
  yv <- as.numeric(.summary_values(sc, rep_len(L$values[[ax[["val"]]]], L$n)))
  yv[!is.finite(yv)] <- NA_real_
  cells <- Filter(
    function(cl) !identical(yv[cl$rows], sv[cl$rows]),
    .dist_cells(L, ax[["cat"]])
  )
  if (!length(cells)) {
    return(L)
  }
  box <- L$values[startsWith(names(L$values), ".box_")]
  for (cl in cells) {
    box$.box_value[cl$rows] <- yv[cl$rows]
  }
  box <- .box_summarise(box, cells, .stat_weights(L))
  L$values[names(box)] <- box
  after <- L$box_after
  if (!length(L$after) && !length(after$meta)) {
    return(L)
  }
  .refit_after(
    L,
    .box_public(box, after$trans, orient, L$values[[ax[["val"]]]])
  )
}

# `L`, a layer whose kept-rows stat was refitted, with its `after_stat()`
# channels and tooltip evaluated again against the stat's refitted public
# columns `pub`.
.refit_after <- function(L, pub) {
  after <- L$box_after
  for (nm in names(L$after)) {
    v <- rlang::eval_tidy(L$after[[nm]], data = pub)
    L$values[[nm]] <- if (length(v) == 1L && L$n != 1L) rep(v, L$n) else v
  }
  if (length(after$meta)) {
    L$meta$after <- after$meta
    L <- .after_stat_meta(L, pub)
  }
  L
}

# A layer whose stat keeps its rows, refitted against the trained position
# scales `scales`: a box plot (`.box_refit()`) or a density mark
# (`.violin_refit()`, `.density_refit()`). Every other layer is returned as
# it is.
.stat_refit <- function(L, scales) {
  switch(
    L$mark %||% "",
    boxplot = .box_refit(L, scales),
    violin = .violin_refit(L, scales),
    ridgeline = ,
    halfeye = .density_refit(L, scales),
    L
  )
}

# Every layer of `resolved` refitted against the trained position scales
# `scales` (`.stat_refit()`), as `resolved`, with `changed`, the
# `after_stat()` channels whose values the refit changed: the legend scales
# they feed are trained again (`.retrain_legend_scales()`).
.stat_refit_all <- function(resolved, scales) {
  changed <- character()
  resolved <- lapply(resolved, function(L) {
    L2 <- .stat_refit(L, scales)
    for (nm in names(L$after)) {
      if (!identical(L2$values[[nm]], L$values[[nm]])) {
        changed <<- c(changed, nm)
      }
    }
    L2
  })
  list(resolved = resolved, changed = unique(changed))
}

# Fold the output of a stat that keeps its input rows (`keeps_rows` in the
# stat registry: one output row per input row, in order) into the layer: its
# `after_stat()` channels are evaluated against the stat's public columns,
# its internal (dot-named) columns join the layer's values for the emitter,
# and everything else -- positions, aesthetics, the rows' provenance -- stays
# as it was, as under the identity stat. The layer keeps its grouping from
# before the stat (`L$group_in`, read by `.group_key()`): an `after_stat()`
# colour or fill does not split a box it was computed for. Its tooltip
# expressions and the stat's `value_trans` are kept as `L$box_after`, for a
# later look at the stat's output (`.box_refit()`), and the densities of a
# density stat (attribute `dens`, one per cell) as `L$dist_dens`, for the
# emitter and the axis footprint to draw from.
.merge_kept_rows <- function(L, sdf, stat) {
  pub <- sdf[!startsWith(names(sdf), ".")]
  n <- nrow(sdf)
  g_in <- .group_key(L)
  for (nm in names(L$after)) {
    if (n) {
      .check_stat_variables(L$after[[nm]], pub, stat, nm)
    }
    v <- if (n) rlang::eval_tidy(L$after[[nm]], data = pub) else logical(0)
    L$values[[nm]] <- if (length(v) == 1L && n != 1L) rep(v, n) else v
    L$types[[nm]] <- .infer_type(L$values[[nm]])
  }
  if (any(names(L$after) %in% c("group", .GROUP_AES))) {
    L$group_in <- list(g_in)
  }
  for (nm in names(L$meta$after)) {
    if (n) {
      .check_stat_variables(L$meta$after[[nm]], pub, stat, nm)
    }
  }
  L$box_after <- list(meta = L$meta$after, trans = attr(sdf, "value_trans"))
  L$dist_dens <- attr(sdf, "dens")
  L <- .after_stat_meta(L, pub)
  for (nm in names(sdf)[startsWith(names(sdf), ".")]) {
    L$values[[nm]] <- sdf[[nm]]
  }
  L
}

# The violin density stat (`mark_violin()`), as ggplot2's `stat_ydensity()`
# estimates it: per violin -- a category on the category axis and
# `.group_key()` sub-group, the cells `.dist_cells()` gives the emitter -- one
# kernel density of its values (`.density_of()`), in the value axis's native
# units (`.dist_stat_native()`), weighted by a mapped `weight`, and each
# violin's width profile by the layer's `scale` (`.violin_widths()`).
#
# The stat keeps its input rows, one to one and in order (`keeps_rows` in the
# registry), so the layer's positions still train the axes and its rows stay
# its provenance keys and dodge input. Every row carries the variables of
# ggplot2's `stat_ydensity()` (`.violin_public()`), evaluated at its own
# value, which `after_stat()` reads. The emitter and the axis footprint draw
# from the densities themselves, kept with the layer as `L$dist_dens`
# (`.merge_kept_rows()`): `.vd_cell` gives each row's density there, NA for a
# violin not drawn, `.vd_value` its native value (NA for one the density
# left out), `.vd_n` its violin's number of finite values, and `.vd_skip` the
# cause a violin's weights are refused for, which the emitter warns about
# when it skips it.
.stat_ydensity <- function(L) {
  n <- L$n %||% max(0L, lengths(L$values))
  ax <- .dist_axes(.dist_orient(L))
  native <- .dist_stat_native(L, ax[["val"]], n)
  attr(native, "trans") <- NULL
  cells <- .dist_cells(L, ax[["cat"]])
  .violin_columns(
    L,
    native,
    cells,
    .violin_estimate(L, native, .stat_weights(L), cells)
  )
}

# The columns of the violin stat (`.stat_ydensity()`) for the violins
# `cells` (`.dist_cells()`) of the native values `native`, from their
# estimates `est` (`.violin_estimate()`): the public ones (`.violin_public()`)
# and the internal ones the emitter reads, with the densities as attribute
# `dens`. The violin refit (`.violin_refit()`) builds them again from the
# values the trained scale maps.
.violin_columns <- function(L, native, cells, est) {
  n <- length(native)
  widths <- .violin_widths(
    est$dens,
    est$counts,
    L$stat_params$scale %||% "area"
  )
  cell <- rep(NA_integer_, n)
  skip <- rep(NA_character_, n)
  nn <- rep(NA_real_, n)
  for (k in seq_along(cells)) {
    rows <- cells[[k]]$rows
    skip[rows] <- est$skip[k]
    nn[rows] <- est$counts[k]
    if (!is.null(est$dens[[k]])) {
      cell[rows] <- k
    }
  }
  sdf <- .violin_public(native, cell, nn, est$dens, widths)
  sdf$.vd_value <- native
  sdf$.vd_cell <- cell
  sdf$.vd_n <- nn
  sdf$.vd_skip <- skip
  attr(sdf, "dens") <- est$dens
  sdf
}

# The violin layer `L` once its value scale is trained (from `scales`), as
# `.box_refit()` refits a box plot: where the scale maps a violin's values to
# other native values than the stat estimated from (`oob = "squish"`, an
# infinite value on the panel edge), the violin is estimated again from the
# mapped values (`.violin_dens()`), as it is drawn, and the stat's columns
# are built again for every violin of the layer, since `violinwidth` scales
# them against each other. Its `after_stat()` channels and tooltip are then
# evaluated again (`.refit_after()`). Every other layer is returned as it is.
.violin_refit <- function(L, scales) {
  sv <- L$values$.vd_value
  if (is.null(sv) || is.null(L$dist_dens) || !isTRUE(L$n > 0L)) {
    return(L)
  }
  ax <- .dist_axes(.dist_orient(L))
  sc <- scales[[ax[["val"]]]]
  if (is.null(sc)) {
    return(L)
  }
  native <- .native_values(sc, rep_len(L$values[[ax[["val"]]]], L$n))
  native[!is.finite(native)] <- NA_real_
  if (identical(native, sv)) {
    return(L)
  }
  cells <- .dist_cells(L, ax[["cat"]])
  sdf <- .violin_columns(L, native, cells, .violin_dens(L, sc, cells))
  .refit_columns(L, sdf)
}

# `L` with the columns `sdf` of its refitted stat (a kept-rows stat's output,
# as `.merge_kept_rows()` folds it in): its internal columns and densities
# replace the stat's, and its `after_stat()` channels and tooltip are
# evaluated again from the public ones (`.refit_after()`).
.refit_columns <- function(L, sdf) {
  for (nm in names(sdf)[startsWith(names(sdf), ".")]) {
    L$values[[nm]] <- sdf[[nm]]
  }
  L$dist_dens <- attr(sdf, "dens")
  .refit_after(L, sdf[!startsWith(names(sdf), ".")])
}

# The kernel density of each violin of `cells` (`.dist_cells()`) from the
# native values `native` with weights `w` (one per row, or NULL), as
# `list(dens, counts, skip)`: per cell, its density (NULL for a violin not
# drawn: fewer than two finite values, or weights it cannot use), its number
# of finite values, and the cause its weights are refused for (NA for none).
.violin_estimate <- function(L, native, w, cells) {
  adjust <- .density_param(L, "adjust")
  trim <- isTRUE(.density_param(L, "trim"))
  bw <- .density_param(L, "bw")
  dens <- vector("list", length(cells))
  counts <- numeric(length(cells))
  skip <- rep(NA_character_, length(cells))
  for (k in seq_along(cells)) {
    rows <- cells[[k]]$rows
    vals <- native[rows]
    wi <- w[rows]
    cause <- if (!is.null(wi)) .weight_problem(wi[is.finite(vals)])
    if (!is.null(cause)) {
      skip[k] <- cause
      next
    }
    d <- .density_of(vals, adjust, trim, bw, wi)
    if (!is.null(d)) {
      dens[k] <- list(d)
      counts[k] <- sum(is.finite(vals))
    }
  }
  list(dens = dens, counts = counts, skip = skip)
}

# The public columns of the violin stat, which `after_stat()` reads, named as
# ggplot2's `stat_ydensity()` names them: per row, its violin's density
# `density` at the row's native value `native` (per native unit, as ggplot2
# leaves it on a transformed axis), `scaled` (that density over the violin's
# peak; `ndensity` is the same, as in ggplot2), `count` (density times
# `n`), `n` (the violin's number of finite values), `violinwidth` (the
# violin's half-width there as a fraction of the widest the layer draws, by
# its `scale`, `widths`) and `width` (the share of the band a violin may
# take). `cell` gives each row's violin in `dens` and
# `widths`, NA for one not drawn, whose rows get NA.
.violin_public <- function(native, cell, nn, dens, widths) {
  n <- length(native)
  at <- function(k, rows, y) {
    stats::approx(dens[[k]]$x, y, xout = native[rows], ties = "ordered")$y
  }
  density <- scaled <- vw <- rep(NA_real_, n)
  for (k in unique(cell[!is.na(cell)])) {
    rows <- which(cell == k)
    d <- dens[[k]]
    density[rows] <- at(k, rows, d$y)
    scaled[rows] <- density[rows] / max(d$y)
    vw[rows] <- at(k, rows, widths[[k]])
  }
  nn[is.na(cell)] <- NA_real_
  data.frame(
    density = density,
    scaled = scaled,
    ndensity = scaled,
    count = density * nn,
    n = nn,
    violinwidth = vw,
    width = rep(2 * .VIOLIN_HALFWIDTH, n)
  )
}

# The ridgeline density stat (`mark_ridgeline()`), as ggridges'
# `stat_density_ridges()` estimates it: per ridge -- a category on y and
# `.group_key()` sub-group, the cells `.dist_cells()` gives the emitter -- one
# kernel density of its x values in the axis's native units
# (`.dist_stat_native()`). The ridges of a panel share one bandwidth
# (`.ridge_bw()`; one an animation settled, `.ridge_panel_bw()`, is used as
# given) and one range (`.ridge_range()`).
#
# Like the violin stat (`.stat_ydensity()`), it keeps its input rows: every
# row carries its ridge's `density` at the row's own value, `scaled` (that
# density over the ridge's peak), `ndensity`, `count` (density times `n`) and
# `n` (the ridge's number of finite values), which `after_stat()` reads. The
# densities are kept with the layer as `L$dist_dens`, with the shared
# bandwidth and range as its attributes `bw` and `range`; `.rd_cell` gives
# each row's density there (NA for a ridge not drawn), `.rd_value` its
# native value.
.stat_density_ridges <- function(L) {
  n <- L$n %||% max(0L, lengths(L$values))
  native <- .dist_stat_native(L, "x", n)
  attr(native, "trans") <- NULL
  cells <- .dist_cells(L, "y")
  .density_columns(native, cells, .ridge_estimate(L, native, cells), ".rd")
}

# The columns of a density stat whose shapes are one per cell
# (`.stat_density_ridges()`, `.stat_slab()`) for the cells `cells` of the
# native values `native`, from their densities `dens`: the public ones
# (`.density_public()`) and the internal `<prefix>_value` and
# `<prefix>_cell` the emitters read, with the densities as attribute `dens`.
# A refit (`.density_refit()`) builds them again from the values the trained
# scale maps.
.density_columns <- function(native, cells, dens, prefix) {
  sdf <- .density_public(native, cells, dens)
  sdf[[paste0(prefix, "_value")]] <- native
  sdf[[paste0(prefix, "_cell")]] <- attr(sdf, "cell")
  attr(sdf, "cell") <- NULL
  attr(sdf, "dens") <- dens
  sdf
}

# The ridgeline or half-eye layer `L` once its value scale is trained (from
# `scales`), as `.violin_refit()` refits a violin: where the scale maps any
# value to another native value than the stat estimated from
# (`oob = "squish"`, an infinite value on the panel edge), the densities are
# estimated again from the mapped values (`.ridge_dens()`, every ridge, as
# they share one bandwidth and range; `.slab_dens()`), as they are drawn, and
# the stat's columns and `after_stat()` channels with them
# (`.refit_columns()`). Every other layer is returned as it is.
.density_refit <- function(L, scales) {
  ridge <- identical(L$mark, "ridgeline")
  prefix <- if (ridge) ".rd" else ".sl"
  sv <- L$values[[paste0(prefix, "_value")]]
  if (is.null(sv) || is.null(L$dist_dens) || !isTRUE(L$n > 0L)) {
    return(L)
  }
  ax <- if (ridge) c(cat = "y", val = "x") else .dist_axes(.dist_orient(L))
  sc <- scales[[ax[["val"]]]]
  if (is.null(sc)) {
    return(L)
  }
  native <- .native_values(sc, rep_len(L$values[[ax[["val"]]]], L$n))
  native[!is.finite(native)] <- NA_real_
  if (identical(native, sv)) {
    return(L)
  }
  cells <- .dist_cells(L, ax[["cat"]])
  dens <- if (ridge) .ridge_dens(L, sc, cells) else .slab_dens(L, sc, cells)
  .refit_columns(L, .density_columns(native, cells, dens, prefix))
}

# The kernel density of each ridge of `cells` (`.dist_cells()`) from the
# native x values `native`, over the bandwidth and range the ridges share
# (`.stat_density_ridges()`), which ride along as attributes `bw` and
# `range`. A ridge with fewer than two finite values has none (NULL).
.ridge_estimate <- function(L, native, cells) {
  adjust <- .density_param(L, "adjust")
  bw <- .ridge_bw(native, L$values$y, .group_key(L), .density_param(L, "bw"))
  rng <- .ridge_range(native, bw, adjust)
  dens <- lapply(cells, function(cl) {
    .density_of(native[cl$rows], adjust, bw = bw, range = rng)
  })
  attr(dens, "bw") <- bw
  attr(dens, "range") <- rng
  dens
}

# The half-eye slab stat (`mark_halfeye()`): per slab -- a category on the
# category axis and `.group_key()` sub-group, the cells `.dist_cells()` gives
# the emitter -- one kernel density of its values in the value axis's native
# units (`.dist_stat_native()`), for a slab with at least two finite values
# (`.slab_estimate()`).
#
# Like the violin stat (`.stat_ydensity()`), it keeps its input rows: every
# row carries its slab's `density` at the row's own value, `scaled`,
# `ndensity`, `count` and `n` (`.density_public()`), which `after_stat()`
# reads. The densities
# are kept with the layer as `L$dist_dens`; `.sl_cell` gives each row's
# density there (NA for a slab not drawn), `.sl_value` its native value.
.stat_slab <- function(L) {
  n <- L$n %||% max(0L, lengths(L$values))
  ax <- .dist_axes(.dist_orient(L))
  native <- .dist_stat_native(L, ax[["val"]], n)
  attr(native, "trans") <- NULL
  cells <- .dist_cells(L, ax[["cat"]])
  .density_columns(native, cells, .slab_estimate(L, native, cells), ".sl")
}

# The kernel density of each half-eye slab of `cells` (`.dist_cells()`) from
# the native values `native`, or NULL for a slab with fewer than two finite
# values, which the emitter skips.
.slab_estimate <- function(L, native, cells) {
  adjust <- .density_param(L, "adjust")
  lapply(cells, function(cl) {
    v <- native[cl$rows]
    if (sum(is.finite(v)) >= 2L) .density_of(v, adjust)
  })
}

# The public columns of a density stat whose shapes are one per cell
# (`.stat_density_ridges()`, `.stat_slab()`), named as ggplot2's
# `stat_density()` names them (its `wdensity` left out, as these stats take
# no weights): per row, its cell's density `density` at the row's native
# value `native` (per native unit, as ggplot2 leaves it on a transformed
# axis), `scaled` (that density over the cell's peak; `ndensity` is the
# same, as ggridges and ggplot2 give it), `count`
# (density times `n`) and `n` (the cell's number of finite values). `dens`
# holds each cell's density, NULL for one not drawn, whose rows get NA. Each
# row's cell in `dens` rides along as attribute `cell`.
.density_public <- function(native, cells, dens) {
  n <- length(native)
  density <- scaled <- nn <- rep(NA_real_, n)
  cell <- rep(NA_integer_, n)
  for (k in seq_along(cells)) {
    d <- dens[[k]]
    if (is.null(d)) {
      next
    }
    rows <- cells[[k]]$rows
    cell[rows] <- k
    density[rows] <- stats::approx(
      d$x,
      d$y,
      xout = native[rows],
      ties = "ordered"
    )$y
    scaled[rows] <- density[rows] / max(d$y)
    nn[rows] <- sum(is.finite(native[rows]))
  }
  out <- data.frame(
    density = density,
    scaled = scaled,
    ndensity = scaled,
    count = density * nn,
    n = nn
  )
  attr(out, "cell") <- cell
  out
}
