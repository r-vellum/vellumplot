#' @include classes.R compile-resolve.R
NULL

# Which position adjustments each mark supports: the mark registry's
# `positions`. `identity` and `nudge` work on every mark and are not listed. A
# mark asked for anything else errors when the layer is built
# (`.check_position()`), rather than silently drawing unadjusted.
#
# Where each one runs:
#   * stack / fill -- data space, before training (`.apply_position()`): a
#     bar/area gets a `[ymin, ymax]` span; a point/text/label moves to a height
#     inside that span (`position_stack(vjust =)`), so labels sit on the bars
#     they annotate.
#   * dodge / dodge2 / jitter -- native space, at draw time. Bars, points
#     (jitter/jitterdodge/sina) and the distribution marks (flagged
#     `own_position`) lay these out themselves; every other supporting mark
#     goes through the generic `.position_native()` step, which shifts its x
#     before the emitter runs.

# The positions `mark` accepts, in a stable order for messages.
.positions_for <- function(mark) {
  ok <- intersect(.MARK_POSITIONS, .mark_spec(mark)$positions)
  c("identity", "nudge", ok)
}

# Abort when a layer asks for a position its mark does not support. `fn` names
# the user-facing constructor (e.g. `mark_histogram`, whose layer mark is "bar").
.check_position <- function(mark, type, fn = NULL, call = rlang::caller_env()) {
  ok <- .positions_for(mark)
  if (type %in% ok) {
    return(invisible(type))
  }
  known <- unique(c(ok, .MARK_POSITIONS))
  what <- if (is.null(fn)) "The {.val {mark}} mark" else "{.fn {fn}}"
  cli::cli_abort(
    c(
      paste0(what, " does not support {.code position = \"{type}\"}."),
      i = "It supports: {.val {ok}}.",
      if (!type %in% known) {
        c(x = "{.val {type}} is not a position adjustment.")
      }
    ),
    call = call
  )
}

# Apply a layer's position adjustment that must run *before* training (because
# it changes the data extent). `stack`/`fill` give each bar/area a `ymin`/`ymax`
# span, and place a point/text/label inside the matching span; `dodge` and
# `jitter` are deferred to draw time (they only shift native geometry within the
# trained scales). Identity is a no-op. A horizontal bar stacks along x, with
# x and y swapped as for its stat (`.with_bar_orient()`).
#
# `trans` holds the position scales' transforms (`.stat_trans()`). As in
# ggplot2, a stack on a transformed value axis (log, square root, reversed)
# adds the transformed heights and maps the stacked ends back to data units:
# bars on a log axis stack from 1 (log 0), each adding its log height.
.apply_position <- function(L, trans = NULL) {
  # Nudge shifts every element by a constant in transformed units, before
  # training so the shifted positions stay in view. Any mark. It runs on the
  # data axes, not a horizontal bar's swapped ones: `x = ` shifts along x, as
  # in ggplot2.
  if (identical(L$position, "nudge")) {
    return(.position_nudge(L, trans))
  }
  tr <- if (.flips_xy(L)) trans$x else trans$y
  .with_bar_orient(L, function(L) .apply_position_xy(L, tr))
}

# The position step of `.apply_position()`, in the layer's own orientation;
# `tr` is the value (y) axis's transform, or NULL.
.apply_position_xy <- function(L, tr = NULL) {
  if (
    !L$position %in% c("stack", "fill") ||
      is.null(L$values$y) ||
      !"stack" %in% .mark_spec(L$mark)$positions
  ) {
    return(L)
  }
  y <- L$values$y
  # A discrete height has no sum before its scale gives the levels positions;
  # each bar is drawn from 0 to its level instead (`.emit_bar()`).
  if (is.character(y) || is.factor(y) || is.logical(y)) {
    return(L)
  }
  tr <- if (is.numeric(y) && !inherits(y, c("Date", "POSIXt"))) tr
  unmapped <- NULL
  if (!is.null(tr)) {
    raw <- as.numeric(y)
    L$values$y <- suppressWarnings(tr$transform(raw))
    # A height the transform cannot map (0 or below on a log axis) stacks as
    # nothing and is not drawn: the "Removed n rows" warning counts it
    # (`.unshown_position_rows()`). ggplot2 drops a negative one too, but
    # draws a zero one from the panel's bottom.
    unmapped <- is.finite(raw) & !is.finite(L$values$y)
    # It stacks as zero; only a height that is infinite in the data reaches
    # the panel edge.
    L$values$y[unmapped] <- 0
  }
  fill <- identical(L$position, "fill")
  if (L$mark %in% c("bar", "area")) {
    L <- .position_stack(L, fill = fill)
  } else {
    # A located mark takes a height inside its stacked span: `vjust = 1` (the
    # default) its top, `0.5` its middle -- where a label over a stacked bar
    # segment belongs. The span itself is not kept: these marks have no extent.
    # Under fill, a row stacked below an infinite height has a proportion
    # of zero (its share of an infinite total), so it sits at 0 as in
    # ggplot2; the infinite row and those above it have none.
    S <- .stack_spans(L, fill = fill)
    vj <- L$stat_params$stack_vjust %||% 1
    L$values$y <- S$start + vj * (S$end - S$start)
    lost <- S$nonfinite & !S$below_inf
    L$values$y[S$below_inf] <- 0
    L$values$y[lost] <- NA_real_
    L$position_nonfinite <- lost
  }
  if (!is.null(tr)) {
    for (nm in intersect(c("y", "ymin", "ymax"), names(L$values))) {
      L$values[[nm]] <- .stat_trans_inverse_ends(L$values[[nm]], tr)
    }
    # a decreasing transform (the reversal) swaps a span's ends
    if (!is.null(L$values$ymin) && !is.null(L$values$ymax)) {
      a <- L$values$ymin
      L$values$ymin <- pmin(a, L$values$ymax)
      L$values$ymax <- pmax(a, L$values$ymax)
    }
    # rows added by `.align_area()` come after the input's and map
    if (any(unmapped)) {
      hide <- c(unmapped, rep(FALSE, L$n - length(unmapped)))
      for (nm in intersect(c("y", "ymin", "ymax"), names(L$values))) {
        if (length(L$values[[nm]]) == L$n) {
          L$values[[nm]][hide] <- NA_real_
        }
      }
    }
  }
  L
}

# The rank of each element's group in group-level order. A missing group comes
# after every level, as ggplot2 numbers it last: it dodges rightmost and
# stacks at the bottom.
.group_rank <- function(grp) {
  levs <- .cat_levels(grp)
  r <- match(as.character(grp), levs)
  r[is.na(r)] <- length(levs) + 1L
  r
}

# Dodge offsets: element i sits at category `x[i]` in group `grp[i]`; returns
# its `offset` from the category centre and its `share` of the dodged span (the
# fraction of `span` its slot gets). `span` (native units, scalar or per row) is
# the total width the groups at one category share. The one implementation of
# ggplot2's `pos_dodge()` -- bars, points, jitterdodge, dodge2, the generic
# native step and the distribution marks all call it, so dodged elements of
# different marks land on exactly the same centres.
#
# At each category only the groups present there are ranked (in group-level
# order), as ggplot2 does. `preserve = "total"` (ggplot2's default) splits the
# span between those `k` groups, so a category with fewer groups centres them
# and gives each a wider slot. `preserve = "single"` gives every slot the width
# of one group at the fullest category (`n` groups), packing a sparser
# category's groups from the left: `(rank - 0.5) / n - 0.5` of the span.
# ggplot2 takes that `n` over the whole layer, every facet panel included, not
# just the categories drawn here: pass it as `n` (`L$dodge_n`, see
# `.share_dodge_n()`) so every panel's slots are equally wide.
.dodge_offsets <- function(x, grp, span, preserve = "total", n_single = NULL) {
  n <- length(x)
  if (is.null(grp) || !n) {
    return(list(offset = rep(0, n), share = rep(1, n)))
  }
  span <- rep_len(span, n)
  rank <- .group_rank(rep_len(grp, n))
  key <- as.character(x)
  cells <- split(seq_len(n), factor(key, levels = unique(key)))
  r <- integer(n)
  k <- integer(n)
  for (rows in cells) {
    present <- sort(unique(rank[rows]))
    r[rows] <- match(rank[rows], present)
    k[rows] <- length(present)
  }
  if (identical(preserve, "single")) {
    k[] <- max(k, n_single)
  }
  list(offset = ((r - 0.5) / k - 0.5) * span, share = 1 / k)
}

# dodge2 slots, as ggplot2's `pos_dodge2()` lays them out: every *row* gets
# its own slot, not every group, so two rows of one group at one x sit side by
# side. Element i, centred at `x[i]` (native units) in group `grp[i]`, is
# `width[i]` wide (scalar or per row). Elements dodge together when their
# extents `[x - width / 2, x + width / 2]` overlap, as ggplot2's
# `find_x_overlaps()` groups them: on a discrete axis that is every element at
# one category, on a continuous one any run of overlapping elements, whatever
# their centres. The `k` elements of a run take `width / k` each (`width / n`
# with `n`, `position_dodge2(preserve = "single")`'s most elements at any x),
# laid out side by side from the left in x, then group order (rows of one
# group in data order; groups reversed with `reverse`), centred on the run's
# overall extent. Each element is then narrowed by `padding` (a fraction of
# its slot), but only when some run holds more than one element: with none to
# dodge, ggplot2 leaves every element its full width. Returns each element's
# `offset` from its own centre and its drawn `width`.
.dodge2_offsets <- function(
  x,
  grp,
  width,
  padding = 0.1,
  n = NULL,
  reverse = FALSE
) {
  ne <- length(x)
  width <- rep_len(width, ne)
  if (!ne) {
    return(list(offset = numeric(0), width = width))
  }
  x <- as.numeric(x)
  rank <- if (is.null(grp)) {
    rep(1L, ne)
  } else {
    .group_rank(rep_len(grp, ne))
  }
  if (isTRUE(reverse)) {
    rank <- -rank
  }
  lo <- x - width / 2
  hi <- x + width / 2
  ord <- order(x, rank, seq_len(ne))
  ord <- ord[is.finite(lo[ord]) & is.finite(hi[ord])]
  offset <- numeric(ne)
  slot <- width
  if (!length(ord)) {
    return(list(offset = offset, width = slot))
  }
  # A run breaks where an element starts at or past the furthest end so far;
  # a zero-width element only past it, so elements at one x stay together.
  # The tolerance keeps two elements that merely touch (a mapped `x` a hair
  # off its neighbour's edge) apart.
  s <- lo[ord]
  e <- hi[ord]
  reach <- cummax(c(e[1], e[-length(e)]))
  tol <- 1e-9 * max(1, abs(range(c(s, e))))
  brk <- s > reach + tol | (s > reach - tol & e != s)
  runs <- split(ord, cumsum(brk))
  for (rows in runs) {
    if (length(rows) < 2L && is.null(n)) {
      next
    }
    w <- width[rows] / (n %||% length(rows))
    centre <- (min(lo[rows]) + max(hi[rows])) / 2
    offset[rows] <- centre - sum(w) / 2 + cumsum(w) - w / 2 - x[rows]
    slot[rows] <- w
  }
  pad <- if (any(lengths(runs) > 1L)) 1 - padding else 1
  list(offset = offset, width = slot * pad)
}

# `.dodge2_offsets()` with a dodge2 layer's own parameters: its `padding`,
# `reverse`, and under `preserve = "single"` the most elements at any x of the
# whole layer (`L$dodge_n`, `.share_dodge_n()`), else of the elements given.
.dodge2_layer <- function(L, x, width, grp = .group_key(L)) {
  n <- if (identical(.dodge_preserve(L), "single")) {
    max(1L, L$dodge_n %||% .max_per_x(x))
  }
  .dodge2_offsets(
    x,
    grp,
    width,
    padding = L$stat_params$dodge2_padding %||% 0.1,
    n = n,
    reverse = isTRUE(L$stat_params$position_reverse)
  )
}

# The most values of `x` sharing one value (0 for none).
.max_per_x <- function(x) {
  x <- as.character(x)
  x <- x[!is.na(x)]
  if (length(x)) max(tabulate(match(x, unique(x)))) else 0L
}

# The span a dodged layer of `mark` dodges across, or NULL when it does not
# move: the position's `width` when given, else the element's own `width`
# for a mark that has one (`own`), else nothing for a width-less mark.
.dodge_span <- function(L, own = NULL) {
  L$stat_params$dodge_width %||%
    (if (!.mark_has(L$mark, "widthless")) own)
}

# Warn, when a layer is built, that a dodge of a width-less mark with no
# `width` does nothing, as ggplot2's `position_dodge()` / `position_dodge2()`
# do.
.warn_dodge_width <- function(mark, type, args, call = rlang::caller_env()) {
  if (
    !type %in% c("dodge", "dodge2") ||
      !.mark_has(mark, "widthless") ||
      !is.null(args$dodge_width)
  ) {
    return(invisible())
  }
  cli::cli_warn(
    c(
      "Width not defined, so the {.val {mark}} mark is not dodged.",
      i = "Set it with {.code position_{type}(width = ...)}."
    ),
    class = "vellumplot_dodge_width",
    call = call
  )
}

# The default dodge span, as a fraction of the band: a bar's width, so error
# bars, text and points dodged without a `position_dodge(width =)` land on the
# centres of dodged bars.
.DODGE_WIDTH <- 0.9

# How a dodged layer sizes its slots: `position_dodge(preserve =)` or
# `position_dodge2(preserve =)`, else "total".
.dodge_preserve <- function(L) {
  if (L$position %in% c("dodge", "dodge2")) {
    L$stat_params$dodge_preserve %||% "total"
  } else {
    "total"
  }
}

# The category axis a dodged layer is dodged along: y for a horizontal bar,
# box plot / violin / slab-interval, range mark or cross-bar, and for a point, text or
# label along a discrete y (`.flips_xy()`), else x.
.dodge_axis <- function(L) {
  if (L$mark %in% c("boxplot", "violin", "halfeye", "interval")) {
    .dist_axes(.dist_orient(L))[["cat"]]
  } else if (.flips_xy(L)) {
    "y"
  } else if (
    L$mark %in%
      c("errorbar", "linerange", "pointrange", "crossbar") &&
      identical(.range_orient(L), "y")
  ) {
    "y"
  } else {
    "x"
  }
}

# The most groups a layer has at any one category of its dodge axis (0 for an
# empty layer, 1 for an ungrouped one).
.dodge_cell_max <- function(L) {
  if (!L$n) {
    return(0L)
  }
  g <- .group_key(L)
  x <- L$values[[.dodge_axis(L)]]
  if (is.null(g) || is.null(x)) {
    return(1L)
  }
  x <- as.character(rep_len(x, L$n))
  pair <- !duplicated(data.frame(x = x, g = as.character(g)))
  max(tabulate(match(x[pair], unique(x[pair]))))
}

# The most elements a dodge2 layer has at any one category of its dodge axis:
# rows, one slot each, or for a distribution mark (one shape per group at a
# category) its groups.
.dodge2_cell_max <- function(L) {
  if (L$mark %in% c("boxplot", "violin", "halfeye", "interval")) {
    return(.dodge_cell_max(L))
  }
  x <- L$values[[.dodge_axis(L)]]
  if (!L$n || is.null(x)) {
    return(as.integer(L$n > 0L))
  }
  .max_per_x(rep_len(x, L$n))
}

# ggplot2 sizes a `position_dodge(preserve = "single")` or
# `position_dodge2(preserve = "single")` layer's slots, and a
# `position_jitterdodge()` layer's jitter, from the most groups (dodge2: rows)
# at any (PANEL, x) of the *whole* layer. Facet panels are resolved one by
# one, so count that here, over every panel's copy of each such layer, and
# give each copy the shared count as `L$dodge_n`.
.share_dodge_n <- function(panels) {
  if (!length(panels)) {
    return(panels)
  }
  nl <- length(panels[[1]]$resolved)
  same <- vapply(panels, function(p) length(p$resolved) == nl, logical(1))
  if (!nl || !all(same)) {
    return(panels)
  }
  for (j in seq_len(nl)) {
    L1 <- panels[[1]]$resolved[[j]]
    pos <- L1$position %||% "identity"
    if (
      !identical(pos, "jitterdodge") &&
        !(pos %in%
          c("dodge", "dodge2") &&
          identical(.dodge_preserve(L1), "single"))
    ) {
      next
    }
    count <- if (identical(pos, "dodge2")) .dodge2_cell_max else .dodge_cell_max
    n <- max(vapply(
      panels,
      function(p) as.integer(count(p$resolved[[j]])),
      integer(1)
    ))
    for (i in seq_along(panels)) {
      panels[[i]]$resolved[[j]]$dodge_n <- n
    }
  }
  panels
}

# The x- / y-family aesthetics a position shift moves together.
.X_AES <- c("x", "xend", "xmin", "xmax")
.Y_AES <- c("y", "yend", "ymin", "ymax")

# The generic draw-time position step, for every mark that does not lay out its
# own dodge / jitter (flagged `own_position`). It maps the layer's x-family
# values to native coordinates, shifts them, and hands the emitter an x scale
# whose `map` is the identity -- so the emitter draws at the shifted positions
# without knowing a position ran. Under dodge, a mark with a cap / box width
# (errorbar, crossbar) also narrows it to its slot, as a dodged bar does. A
# horizontal range mark (`orientation = "y"`: errorbar, linerange, pointrange)
# dodges along y, its category axis, as a horizontal box plot does, and so
# does text or a label along a discrete y.
.position_native <- function(L, scales) {
  if (.nudges_native(L)) {
    return(.nudge_native(L, scales))
  }
  if (length(L$nudge_native) && L$n > 0L && .mark_has(L$mark, "nudge_map")) {
    scales <- .nudge_native_map(L, scales)
  }
  type <- L$position %||% "identity"
  if (
    !type %in% c("dodge", "dodge2", "jitter") ||
      .mark_has(L$mark, "own_position") ||
      !L$n
  ) {
    return(list(L = L, scales = scales))
  }
  # the axis the shift runs along: x, or y for a horizontal range mark and for
  # text or a label dodged along a discrete y (`.dodge_axis()`)
  ca <- if (identical(type, "jitter")) "x" else .dodge_axis(L)
  if (is.null(L$values[[ca]])) {
    return(list(L = L, scales = scales))
  }
  n <- L$n
  sx <- scales[[ca]]
  xn <- rep_len(sx$map(L$values[[ca]]), n)
  band <- sx$band_width %||% .resolution(xn)
  if (identical(type, "jitter")) {
    # The same defaults as a jittered point: 40% of the resolution each way.
    sy <- scales$y
    yn <- rep_len(sy$map(L$values$y), n)
    ax <- L$stat_params$jitter_width %||% (0.4 * band)
    ay <- L$stat_params$jitter_height %||% (0.4 * .resolution(yn))
    jit <- .with_seed(
      L$stat_params$seed,
      list(x = stats::runif(n, -ax, ax), y = stats::runif(n, -ay, ay))
    )
    off <- jit$x
    for (a in intersect(.Y_AES, names(L$values))) {
      L$values[[a]] <- rep_len(sy$map(L$values[[a]]), n) + jit$y
    }
    sy$map <- function(v) v
    scales$y <- sy
  } else if (L$mark %in% c("errorbar", "crossbar")) {
    # a dodged cap / box takes its slot, as a dodged bar's width does; both
    # widths are in data units
    g <- .errorbar_geometry(L, xn, band, n)
    off <- g$x - xn
    L$values$width <- g$width
  } else {
    span <- .dodge_span(L)
    if (is.null(span)) {
      # a width-less mark with no dodge width stays put
      return(list(L = L, scales = scales))
    }
    off <- if (identical(type, "dodge2")) {
      .dodge2_layer(L, xn, span)$offset
    } else {
      .dodge_offsets(
        xn,
        .group_key(L),
        span,
        preserve = .dodge_preserve(L),
        n_single = L$dodge_n
      )$offset
    }
  }
  fam <- if (identical(ca, "y")) .Y_AES else .X_AES
  for (a in intersect(fam, names(L$values))) {
    L$values[[a]] <- rep_len(sx$map(L$values[[a]]), n) + off
  }
  sx$map <- function(v) v
  # The band is kept (marks size caps / boxes from it); the trained domain is in
  # native units already.
  sx$band_width <- band
  scales[[ca]] <- sx
  list(L = L, scales = scales)
}

# Does layer `L` take its nudge along a discrete axis in `.nudge_native()`?
# Bars take it in `.bar_geometry()`; the marks that lay out their own
# positions (box plots, violins, intervals, ...) and significance brackets
# map their axes themselves, through a shifted `map` (`.nudge_native_map()`).
.nudges_native <- function(L) {
  length(L$nudge_native) > 0L &&
    L$n > 0L &&
    !.mark_has(L$mark, "nudge_map") &&
    !.mark_has(L$mark, "nudge_geometry")
}

# The scales of a layer that maps its own positions (a box plot, violin,
# interval, ...; flagged `nudge_map`), nudged along a discrete axis: the
# axis's `map` shifts every level by the nudge (in bands), so the whole mark
# moves, as ggplot2 shifts its `x`, `xmin` and `xmax`.
.nudge_native_map <- function(L, scales) {
  for (axis in names(L$nudge_native)) {
    sx <- scales[[axis]]
    if (is.null(sx$map)) {
      next
    }
    map <- sx$map
    shift <- L$nudge_native[[axis]]
    sx$map <- function(v) map(v) + shift
    scales[[axis]] <- sx
  }
  scales
}

# Draw a layer nudged along a discrete axis (`L$nudge_native`, from
# `.position_nudge()`) at its shifted positions: map the axis's family to
# native units, add the shift to the channels the data-unit step could not
# move, and hand the emitter that axis with an identity `map`, as a dodge
# does. Bars shift in `.bar_geometry()` instead.
.nudge_native <- function(L, scales) {
  for (axis in names(L$nudge_native)) {
    sx <- scales[[axis]]
    fam <- if (identical(axis, "x")) .X_AES else .Y_AES
    for (a in intersect(fam, names(L$values))) {
      v <- L$values[[a]]
      shift <- if (is.numeric(v)) 0 else L$nudge_native[[axis]]
      L$values[[a]] <- rep_len(sx$map(v), L$n) + shift
    }
    sx$map <- function(v) v
    scales[[axis]] <- sx
  }
  list(L = L, scales = scales)
}

# Shift the numeric x- and y-family positions (`x`, `xmin`, `xmax`, `xend`,
# and the y ones) by the nudge amount, as ggplot2's `position_nudge()` does,
# so a mark drawn from its edges (a `mark_bin2d()` cell) moves whole. As in
# ggplot2 the shift is in the axis's transformed units (`trans`, from
# `.stat_trans()`): `y = 1` on a log10 axis multiplies by 10, and on a
# reversed axis it still moves up. The shifted values are mapped back to data
# units by `.stat_trans_inverse()`, so one that leaves the transform's domain
# (below 0 on a square-root axis) is held at its edge. A discrete channel has
# no positions until its scale is trained: its shift is kept in
# `L$nudge_native` (per axis, in bands), as ggplot2 shifts the mapped
# positions. Bars take it in `.bar_geometry()`, other marks in
# `.nudge_native()`, and the axis widens to the shifted marks
# (`.discrete_bar_extent()`).
.position_nudge <- function(L, trans = NULL) {
  nudge <- list(
    x = L$values[[".position_nudge_x"]] %||% L$stat_params[["nudge_x"]] %||% 0,
    y = L$values[[".position_nudge_y"]] %||% L$stat_params[["nudge_y"]] %||% 0
  )
  L$values[[".position_nudge_x"]] <- NULL
  L$values[[".position_nudge_y"]] <- NULL
  # A shift given per row of the data (`.tie_position_nudges()`) belongs to
  # those rows; a stat that makes new rows (counts, summaries) leaves no row
  # to give it to, so it is refused rather than spread over the new ones.
  if (max(lengths(nudge)) > 1L && !is.null(L$stat_map)) {
    cli::cli_abort(
      c(
        "A {.fn position_nudge} shift given per row needs {.code stat = \"identity\"}.",
        i = "The {.val {L$stat}} stat of the {.val {L$mark}} layer makes new rows, so a shift per data row has no row to move."
      ),
      call = NULL
    )
  }
  nudge <- lapply(nudge, function(v) if (length(v) > 1L) rep_len(v, L$n) else v)
  # (the shifts as applied, for `.nudged_bar()`)
  L$nudge_applied <- nudge
  # A bar nudged along its length moves whole, base and tip, as in ggplot2:
  # its baseline becomes a lower end that the shift below moves too. The
  # base is 0 in transformed units, as a bar is drawn from (1 on a log axis).
  if (identical(L$mark, "bar") && L$n) {
    va <- .value_axis(L)
    vmin <- paste0(va, "min")
    if (
      any(nudge[[va]] != 0) &&
        is.null(L$values[[vmin]]) &&
        is.numeric(L$values[[va]])
    ) {
      base <- if (is.null(trans[[va]])) 0 else trans[[va]]$inverse(0)
      L$values[[vmin]] <- rep(if (is.finite(base)) base else 0, L$n)
    }
  }
  for (axis in c("x", "y")) {
    if (all(nudge[[axis]] == 0)) {
      next
    }
    tr <- trans[[axis]]
    fam <- if (identical(axis, "x")) .X_AES else .Y_AES
    for (a in intersect(fam, names(L$values))) {
      v <- L$values[[a]]
      if (is.numeric(v) && !is.null(tr)) {
        # a value the axis cannot show (0 on a log axis) stays as it is, and
        # is counted into the "Removed n rows" warning
        tv <- suppressWarnings(tr$transform(v))
        out <- .stat_trans_inverse(tv + nudge[[axis]], tr)
        keep <- !is.finite(tv)
        out[keep] <- v[keep]
        L$values[[a]] <- out
      } else if (is.numeric(v)) {
        L$values[[a]] <- v + nudge[[axis]]
      } else {
        L$nudge_native[[axis]] <- nudge[[axis]]
      }
    }
    # a hex's native centre (`.hex_native_centres()`) gives way to the nudged
    # data value
    L$values[[paste0(".", axis, "_native")]] <- NULL
  }
  L
}

# Stack the rows sharing an x: give each a `[ymin, ymax]` span, as ggplot2's
# `position_stack()` does.
#   * Every row at an x stacks -- grouped or not, so ungrouped duplicates pile up
#     rather than all starting at zero.
#   * Positive and negative heights stack separately, away from zero, so mixed
#     signs never overlap.
#   * The order is ggplot2's: the last `.group_key()` level sits at the bottom and
#     the first on top, matching the legend read top-down; rows of one group keep
#     data order, the first lowest.
# `fill = TRUE` normalises each x's positive stack to `[0, 1]` and its negative
# stack to `[-1, 0]`. Areas are first interpolated onto a common x grid
# (`.align_area()`), so groups sampled at different x still stack.
.position_stack <- function(L, fill = FALSE) {
  gap <- NULL
  height <- NULL
  if (identical(L$mark, "area")) {
    # Under fill an infinite height has no proportion. As ggplot2's
    # `stat_align()` does, its row is left out before the areas are aligned
    # (with the "Removed n rows" warning), so its series is interpolated
    # across it and the other series at its x keep their shares.
    if (fill) {
      L <- .drop_layer_rows(L, is.infinite(rep_len(L$values$y, L$n)))
    }
    # A missing height leaves a gap in its own series. `.align_area()`
    # appends its rows after the input's, which are never gaps.
    gap <- is.na(rep_len(L$values$y, L$n))
    L <- .align_area(L)
    gap <- c(gap, rep(FALSE, L$n - length(gap)))
    if (any(gap)) {
      height <- .area_gap_heights(L, gap)
    }
  }
  S <- .stack_spans(L, fill, height = height)
  L$values$ymin <- pmin(S$start, S$end)
  L$values$ymax <- pmax(S$start, S$end)
  L$values$y <- S$end # the far end, for any y reference / training
  hide <- if (is.null(gap)) S$unknown else gap | S$unknown
  L$position_nonfinite <- S$nonfinite
  if (any(hide)) {
    L$values$ymin[hide] <- NA_real_
    L$values$ymax[hide] <- NA_real_
    L$values$y[hide] <- NA_real_
  }
  L
}

# Layer `L` without its rows `drop`, which are recorded as left out for a
# non-finite value (`L$stat_removed$nonfinite`, as input rows) for the
# layer's "Removed n rows" warning. The row map and interactivity follow the
# kept rows, as after a stat.
.drop_layer_rows <- function(L, drop) {
  n <- L$n
  if (!any(drop)) {
    return(L)
  }
  keep <- which(!drop)
  old <- L$stat_map
  gone <- if (is.null(old)) which(drop) else old$rows[drop]
  for (nm in names(L$values)) {
    v <- L$values[[nm]]
    if (length(v) == n) {
      L$values[[nm]] <- v[keep]
    }
  }
  L <- .realign_meta(L, list(rows = keep, n_in = n, n_out = length(keep)))
  members <- as.list(keep)
  L$stat_map <- if (is.null(old)) {
    list(rows = keep, members = members, n_in = n, n_out = length(keep))
  } else {
    old$members <- if (!is.null(old$members)) old$members[keep]
    old$element_rows <- .element_rows_members(old$element_rows, members)
    old$rows <- old$rows[keep]
    old$sgroup <- old$sgroup[keep]
    old$out_group <- old$out_group[keep]
    old$n_out <- length(keep)
    old
  }
  L$stat_removed$nonfinite <- sort(unique(c(
    L$stat_removed$nonfinite,
    as.integer(gone)
  )))
  L$n <- length(keep)
  L
}

# The heights a stacked area stacks with when some are missing (`gap`): its
# own, with each missing one interpolated along its series (its group, in x
# order) from the nearest known heights either side. The interpolated height
# is never drawn -- the series leaves a gap there -- but it is the baseline of
# the groups stacked above it, and part of the total under `position =
# "fill"`, so those keep their place instead of dropping to the axis or
# spiking to 100%. A missing height at a series end has no
# neighbour on one side, so it stays NA: `.stack_spans()` then breaks the
# groups above it (under `fill`, every group) at that x too.
.area_gap_heights <- function(L, gap) {
  n <- L$n
  y <- as.numeric(rep_len(L$values$y, n))
  xv <- rep_len(L$values$x, n)
  # categories by their place on the axis
  x <- if (.is_continuous_position(xv)) {
    as.numeric(xv)
  } else {
    match(as.character(xv), .cat_levels(xv))
  }
  grp <- .group_key(L)
  g <- if (is.null(grp)) rep("", n) else as.character(grp)
  for (rows in split(seq_len(n), g)) {
    miss <- rows[gap[rows] & is.finite(x[rows])]
    known <- rows[!gap[rows] & is.finite(x[rows]) & is.finite(y[rows])]
    if (!length(miss) || length(known) < 2L) {
      next
    }
    y[miss] <- stats::approx(
      x[known],
      y[known],
      xout = x[miss],
      ties = mean,
      rule = 1
    )$y
  }
  y
}

# The stacked extent of every row: `start` is the end nearer zero, `end` the far
# end (below `start` for a negative height). See `.position_stack()`.
#
# `height`, when given, replaces the rows' heights (`.area_gap_heights()`); an
# NA in it is an unknown height. It stacks as zero, but no row it would hold
# up has a known position -- the rows above it in its stack, and under `fill`
# every row at its x, whose total it is part of -- so `unknown` marks them
# (and the row itself).
.stack_spans <- function(L, fill = FALSE, height = NULL) {
  n <- L$n
  # Recycle to n: a constant x (e.g. a pie's `x = factor(1)`) resolves to length
  # one, but stacking runs by row, so every value must be n long.
  x <- rep_len(L$values$x, n)
  if (is.factor(x)) {
    x <- as.character(x)
  }
  y <- as.numeric(rep_len(height %||% L$values$y, n))
  unknown <- if (is.null(height)) rep(FALSE, n) else is.na(y)
  # A missing height would poison the whole stack's cumulative sum (and, under
  # fill, every proportion in it). ggplot2 drops NA rows before stacking; treat
  # it as a zero-height contribution so the rest of the stack is sound. An
  # infinite height stacks as ggplot2 stacks it: its row reaches the panel edge
  # and the rows above it start there. Under fill the total it is part of is
  # infinite, so no row on its side of the axis at its x has a proportion:
  # `nonfinite` marks them, to be left out with the "Removed n rows"
  # warning. Those stacked nearer zero than the infinite height
  # (`below_inf`) have a share of zero, where a located mark sits. The
  # infinite height stacks as zero so the other side's proportions stay
  # sound.
  inf <- if (fill) is.infinite(y) else rep(FALSE, n)
  inf_neg <- inf & y < 0
  nonfinite <- rep(FALSE, n)
  # (the rows stacked nearer zero than the side's first infinite height)
  below_inf <- rep(FALSE, n)
  y[if (fill) !is.finite(y) else is.na(y)] <- 0
  grp <- .group_key(L)
  rank <- if (is.null(grp)) {
    rep(1L, n)
  } else {
    # a missing group stacks at the bottom (on top under `reverse`)
    .group_rank(grp)
  }
  start <- numeric(n)
  end <- numeric(n)
  # ggplot2 stacks the last group at the bottom; `reverse` the first
  if (isTRUE(L$stat_params$position_reverse)) {
    rank <- -rank
  }
  for (rows in split(seq_len(n), match(x, unique(x)))) {
    rows <- rows[order(-rank[rows], rows)]
    # an infinite height stays on its own side of the axis though it stacks
    # as zero
    side_neg <- y[rows] < 0 | inf_neg[rows]
    for (neg in c(FALSE, TRUE)) {
      r <- rows[side_neg == neg]
      if (!length(r)) {
        next
      }
      if (any(inf[r])) {
        nonfinite[r] <- TRUE
        below_inf[r[seq_along(r) < which(inf[r])[1]]] <- TRUE
      }
      h <- y[r]
      if (any(unknown[r])) {
        # An unknown height (stacked as zero, so on the positive side) leaves
        # every row above it unknown; under fill, every row at this x.
        first <- which(unknown[r])[1]
        unknown[if (fill) rows else r[seq_along(r) >= first]] <- TRUE
      }
      cum <- cumsum(h)
      total <- abs(cum[length(cum)])
      if (fill && total > 0) {
        h <- h / total
        cum <- cum / total
      }
      end[r] <- cum
      # the running total below each row; `cum - h` would be `Inf - Inf`
      # for an infinite row
      start[r] <- c(0, cum[-length(cum)])
    }
  }
  list(
    start = start,
    end = end,
    unknown = unknown | nonfinite,
    nonfinite = nonfinite,
    below_inf = below_inf
  )
}

# Interpolate a grouped area onto the union of its groups' x values, as
# ggplot2's `stat_align()` does, so groups sampled at different x still stack:
# each group gains a row at every other group's x inside its own range (y
# linearly interpolated), and drops to zero just outside an edge that ends
# inside the layer's range. A layer whose groups already share their x values,
# or whose x is not continuous, is returned unchanged. Added rows copy the
# style of their group's nearest earlier row, and provenance keys them to the
# rows they were interpolated between.
.align_area <- function(L) {
  n <- L$n
  grp <- .group_key(L)
  x0 <- L$values$x
  if (is.null(grp) || n < 2L || length(x0) != n) {
    return(L)
  }
  if (!is.numeric(x0) && !inherits(x0, c("Date", "POSIXct"))) {
    return(L)
  }
  x <- as.numeric(x0)
  y <- as.numeric(rep_len(L$values$y, n))
  okx <- is.finite(x)
  ok <- okx & is.finite(y)
  g <- as.character(grp)
  series <- split(which(ok), factor(g[ok], levels = unique(g[ok])))
  if (length(series) < 2L) {
    return(L)
  }
  # A group's rows with a known x, its gap rows (a missing height) included:
  # a gap row holds its x, so the group is not interpolated across it.
  grp_rows <- split(which(okx), factor(g[okx], levels = names(series)))
  ux <- sort(unique(x[ok]))
  shared <- vapply(
    names(series),
    function(k) identical(sort(unique(x[grp_rows[[k]]])), ux),
    logical(1)
  )
  if (all(shared)) {
    return(L)
  }
  lo <- ux[1L]
  hi <- ux[length(ux)]
  adj <- min(diff(range(ux)) * 0.001, min(diff(ux)) / 3)
  # An edge inside the layer's range drops to zero a hair outside it.
  pads <- unlist(lapply(series, function(idx) {
    r <- range(x[idx])
    c(if (r[1] > lo) r[1] - adj, if (r[2] < hi) r[2] + adj)
  }))
  grid <- sort(unique(c(ux, pads)))

  new_x <- numeric(0)
  new_y <- numeric(0)
  new_src <- integer(0)
  new_members <- list()
  for (k in names(series)) {
    idx <- series[[k]]
    all_idx <- grp_rows[[k]]
    all_idx <- all_idx[order(x[all_idx])]
    # The group's runs between gap rows; each run is interpolated on its own.
    run <- cumsum(!ok[all_idx])[ok[all_idx]]
    idx <- all_idx[ok[all_idx]]
    r <- range(x[idx])
    for (ri in split(seq_along(idx), run)) {
      ridx <- idx[ri]
      xs <- x[ridx]
      inside <- grid[grid > xs[1] & grid < xs[length(xs)] & !grid %in% xs]
      # The group's own pads go with its first and last runs.
      rpad <- c(
        if (ri[1] == 1L && r[1] > lo) r[1] - adj,
        if (ri[length(ri)] == length(idx) && r[2] < hi) r[2] + adj
      )
      yi <- if (length(inside)) {
        stats::approx(xs, y[ridx], xout = inside, ties = mean)$y
      } else {
        numeric(0)
      }
      gx <- c(inside, rpad)
      if (!length(gx)) {
        next
      }
      # The run's nearest row at or left of each added x (its first row for a
      # left pad); the right neighbour too, for provenance.
      left <- findInterval(gx, xs)
      right <- pmin(left + 1L, length(xs))
      left[left < 1L] <- 1L
      new_x <- c(new_x, gx)
      new_y <- c(new_y, yi, rep(0, length(rpad)))
      new_src <- c(new_src, ridx[left])
      new_members <- c(
        new_members,
        Map(function(a, b) unique(c(a, b)), ridx[left], ridx[right])
      )
    }
  }
  if (!length(new_x)) {
    return(L)
  }
  rows <- c(seq_len(n), new_src)
  for (nm in setdiff(names(L$values), c("x", "y"))) {
    v <- L$values[[nm]]
    if (length(v) == n) {
      L$values[[nm]] <- v[rows]
    }
  }
  xx <- c(x, new_x)
  L$values$x <- if (inherits(x0, "Date")) {
    structure(xx, class = "Date")
  } else if (inherits(x0, "POSIXct")) {
    .POSIXct(xx, tz = attr(x0, "tzone"))
  } else {
    xx
  }
  L$values$y <- c(y, new_y)
  members <- c(as.list(seq_len(n)), new_members)
  # Realign the interactivity to the new rows, then compose the row map with any
  # an earlier stat left, so provenance and selection still reach input rows.
  local_map <- list(rows = rows, n_in = n, n_out = length(rows))
  L <- .realign_meta(L, local_map)
  old <- L$stat_map
  L$stat_map <- if (is.null(old)) {
    list(rows = rows, members = members, n_in = n, n_out = length(rows))
  } else {
    old$members <- if (!is.null(old$members)) {
      lapply(members, function(m) unique(unlist(old$members[m])))
    }
    old$element_rows <- .element_rows_members(old$element_rows, members)
    old$rows <- old$rows[rows]
    old$sgroup <- old$sgroup[rows]
    old$out_group <- old$out_group[rows]
    old$n_out <- length(rows)
    old
  }
  L$n <- length(rows)
  L
}

# Element rows after `.align_area()` merges rows: each new row stands for the
# old rows `members[[k]]` and summarises all of their input rows. The rows it
# merges belong to one group, so a grouped stat's compact element rows stay
# compact, with each new row in its old rows' group.
.element_rows_members <- function(x, members) {
  if (is.null(x)) {
    return(NULL)
  }
  if (.is_group_rows(x)) {
    groups <- lapply(members, function(m) unique(x$group[m]))
    if (all(lengths(groups) == 1L)) {
      return(.group_rows(unlist(groups, use.names = FALSE), x$rows))
    }
  }
  lapply(members, function(m) .element_rows_union(x, m))
}
