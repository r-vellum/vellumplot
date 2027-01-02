#' @include classes.R coord.R compile-resolve.R
NULL

# Reconcile user-supplied labels against the breaks they annotate. Labels and
# breaks must correspond one-to-one; silently recycling a short `labels` vector
# against an auto-computed break count mislabels the axis/legend, so we require
# matching lengths (ggplot2 semantics). A labelling function is applied to the
# break values first (as `scales::label_*()` expect).
# Returns NULL when no labels were given (the caller then formats the breaks
# itself), and blank labels when they are hidden (`labels = NULL`).
.match_labels <- function(
  user_labels,
  breaks,
  aes,
  call = rlang::caller_env()
) {
  if (is.null(user_labels)) {
    return(NULL)
  }
  if (.labels_hidden(user_labels)) {
    return(rep("", length(breaks)))
  }
  if (is.function(user_labels)) {
    # No breaks (none in range): no labels, and the function is not called
    # (`paste0(numeric(0), "u")` would give one label).
    if (!length(breaks)) {
      return(character(0))
    }
    user_labels <- .blank_na(user_labels(breaks))
  }
  if (length(user_labels) != length(breaks)) {
    cli::cli_abort(
      c(
        "{.arg labels} for the {.field {aes}} scale must have one entry per break.",
        i = "Got {length(user_labels)} label{?s} for {length(breaks)} break{?s}.",
        i = "Supply matching {.arg breaks}, or one label per break."
      ),
      call = call
    )
  }
  .label_values(user_labels)
}

# Normalise labels already matched to their breaks: plotmath (an expression or
# a list of calls, as scales::label_math() and parse() give) is typeset; a
# list holding rich labels stays a list (`.as_rich_list()`);
# anything else becomes a character vector. A missing label is blank, as
# ggplot2 draws it.
.label_values <- function(x) {
  if (is.expression(x) || .is_language_list(x)) {
    x <- .expression_labels(x)
  }
  if (.is_rich_list(x)) {
    return(.as_rich_list(x))
  }
  if (is.list(x)) {
    x <- vapply(x, function(l) as.character(l)[1], character(1))
  }
  x <- as.character(x)
  x[is.na(x)] <- ""
  x
}

# A labelling function's output with its missing labels blank, as ggplot2
# draws them (a factor is read as its labels).
.blank_na <- function(x) {
  if (is.factor(x)) {
    x <- as.character(x)
  }
  if (is.atomic(x) && anyNA(x)) {
    x <- as.character(x)
    x[is.na(x)] <- ""
  }
  x
}

# A list of labels with at least one rich (vl_md() / vl_tex()) label in it, as
# `labels = list(vl_tex("\\alpha"), "b")` gives. Such lists stay lists (one label
# per break) instead of being flattened to text; see `.as_rich_list()`.
.is_rich_list <- function(x) {
  is.list(x) &&
    !is.data.frame(x) &&
    any(vapply(x, .is_rich, logical(1)))
}
.is_rich <- function(x) inherits(x, "vellum::vellum_label")

# A label list holding rich labels, normalised: rich labels as they are, every
# other entry a plain string. vellum draws the strings literally (no markup or
# `$` is read), so `"b*c*"` beside a vl_tex() label stays "b*c*".
.as_rich_list <- function(x) {
  lapply(unname(x), function(l) {
    if (.is_rich(l)) {
      return(l)
    }
    l <- as.character(l)[1]
    if (is.na(l)) "" else l
  })
}

# The plain text of labels, for alt text, tooltips and payloads: a rich label's
# source text, a plain label as is. Takes one label, a character vector or a
# list of labels; returns a character vector.
.label_text <- function(x) {
  if (.is_rich(x)) {
    return(x@text)
  }
  if (is.list(x)) {
    return(vapply(
      x,
      function(l) if (.is_rich(l)) l@text else as.character(l)[1],
      character(1)
    ))
  }
  as.character(x)
}

# Keep only the breaks (and their paired labels) that are finite and inside
# `rng`. Shared by every continuous trainer's break/label filter. A break
# generator builds its values by arithmetic (`3 * 10^-1` is
# 0.30000000000000004), so a break meant to sit on a data end point can miss it
# by a rounding error; the ends get a tolerance of 1e-9 of the range's span.
# `trans` (a scale's transform) compares in transformed space: in data units
# a log axis's span is set by its top decade, and a tolerance of that size
# would keep breaks decades below its lower end.
.filter_breaks_labels <- function(breaks, labels, rng, trans = NULL) {
  keep <- is.finite(breaks) & .in_range_tol(breaks, rng, trans)
  list(
    breaks = breaks[keep],
    labels = if (!is.null(labels)) labels[keep] else NULL
  )
}

# Is each of `x` inside `rng`, ends included up to 1e-9 of the span, compared
# after `trans` (identity when NULL)? A value the transform cannot map is out.
.in_range_tol <- function(x, rng, trans = NULL) {
  if (!is.null(trans)) {
    x <- suppressWarnings(trans(x))
    rng <- suppressWarnings(trans(rng))
  }
  lo <- min(rng)
  hi <- max(rng)
  tol <- 1e-9 * (hi - lo)
  if (!is.finite(tol)) {
    tol <- 0
  }
  !is.na(x) & x >= lo - tol & x <= hi + tol
}

# Filter breaks to `rng` and pair them with the user's labels: a vector aligns
# to the unfiltered breaks and is filtered alongside; a labelling function is
# applied to the surviving breaks only (ggplot2 labels the in-range breaks).
.filter_match_labels <- function(breaks, user_labels, rng, aes, trans = NULL) {
  if (is.function(user_labels)) {
    fb <- .filter_breaks_labels(breaks, NULL, rng, trans)
    fb$labels <- .match_labels(user_labels, fb$breaks, aes)
    return(fb)
  }
  .filter_breaks_labels(
    breaks,
    .match_labels(user_labels, breaks, aes),
    rng,
    trans
  )
}

# An identity scale: values pass through verbatim (coerced), with no guide.
# Shared by the size/alpha/edge-width, shape, linetype and colour trainers.
# `...` carries any extra fields (the colour scale's NA colour and key glyph).
.identity_scale <- function(aesthetic, coerce, name, ...) {
  trained_scale(
    aesthetic,
    "identity",
    map = coerce,
    name = name,
    identity = TRUE,
    no_guide = TRUE,
    ...
  )
}

# "Not enough <noun>" abort for a discrete palette that ran short of levels.
# Shared by the colour / size / shape / pattern / linetype trainers.
.not_enough_abort <- function(noun, field, arg, n, avail) {
  # `arg` names the constructor and argument that take the values (or the
  # arguments, any of which does); the plural follows `n` (`cli::qty()`),
  # not the last value interpolated before it. `noun` is plural, and its
  # singular drops the final "s". The error is the scale's, not this
  # helper's, so it names no call.
  one <- if (n == 1) sub("s$", "", noun) else noun
  cli::cli_abort(
    c(
      "Not enough {noun} for {n} {.field {field}} {cli::qty(n)}level{?s} ({avail} available).",
      i = "Supply at least {n} {one} via {.or {.arg {arg}}}."
    ),
    call = NULL
  )
}

# Values a manual scale named by its `breaks` (`.name_values_by_breaks()`)
# count as unnamed in ggplot2: they need one value per level of the data, not
# only per break, so too few abort as too few unnamed values do.
.check_by_breaks_count <- function(scalespec, values, noun, field, arg) {
  pal <- if (!is.null(scalespec)) scalespec@palette
  if (!isTRUE(attr(pal, "vp_named_by_breaks"))) {
    return(invisible())
  }
  unnamed <- scalespec
  unnamed@palette <- NULL
  n_all <- length(.palette_levels(.discrete_scale_levels(unnamed, values)))
  if (length(pal) < n_all) {
    .not_enough_abort(noun, field, arg, n_all, length(pal))
  }
  invisible()
}

# Default perceptual ramp for continuous colour and qualitative palette for
# discrete colour. Batlow (Crameri's scientific colour maps) is perceptually
# uniform, colour-vision-deficient safe, and grayscale-safe like viridis, but
# its muted ink-and-sand tones suit vellum's aesthetic and are less ubiquitous.
.batlow <- function(n = 256) grDevices::hcl.colors(n, "Batlow")

# vellum's signature qualitative palette: muted, dark "ink" tones. More
# distinctive than hcl's "Dark 3", ordered so that progressively smaller k stay
# well separated (the most distinct hues come first).
.VELLUM_QUAL <- c(
  "#2F4858",
  "#0072B2",
  "#009E73",
  "#E69F00",
  "#D55E00",
  "#CC79A7"
)

# Return k qualitative colours. Up to length(.VELLUM_QUAL) we take the leading
# colours as-is; beyond that we interpolate in Lab space to fill k slots
# (distinctiveness necessarily degrades past the hand-picked set).
.qual_palette <- function(k) {
  n <- length(.VELLUM_QUAL)
  if (k <= n) {
    return(.VELLUM_QUAL[seq_len(k)])
  }
  grDevices::colorRampPalette(.VELLUM_QUAL, space = "Lab")(k)
}

# Point-size range (mm) a mapped `size` aesthetic spans: ggplot2's
# `pal_area()` range for a continuous or binned size, and the range its
# `scale_size_ordinal()` spreads the levels of a discrete size over.
.SIZE_RANGE <- c(1, 6)
.SIZE_RANGE_DISCRETE <- c(2, 6)

# Default continuous label formatter: no thousands grouping, so 4-digit values
# such as years or IDs stay "2010" rather than "2 010" (scales' default inserts
# a grouping separator). See #27. Breaks of extreme magnitude read in
# scientific notation (`.label_scientific_needed()`).
.label_number_default <- function(b) {
  if (.label_scientific_needed(b)) {
    return(scales::label_scientific()(b))
  }
  scales::label_number(big.mark = "")(b)
}

# Do breaks `b` need scientific notation? Plain digits stop being readable, and
# past about 15 significant digits stop being exact, once the largest break
# reaches 1e15 ("1e+300" rather than 301 digits); below 1e-6 they run to many
# leading zeros, and scales' fixed-point labels round them to "0".
.label_scientific_needed <- function(b) {
  b <- abs(suppressWarnings(as.numeric(b)))
  b <- b[is.finite(b) & b > 0]
  if (!length(b)) {
    return(FALSE)
  }
  m <- max(b)
  m >= 1e15 || m < 1e-6
}

# The data range a continuous axis computes and keeps its breaks over: its
# expanded native `domain` mapped back through the inverse of transform `tr`,
# as ggplot2 does. With `squish`, an end past the transform's own domain is
# squished onto it first, as ggplot2's scales do, so the padding below zero
# of a sqrt scale computes its breaks from 0 (ggplot2's coord_trans() does
# not). An end the inverse still cannot map back stays at the matching end
# of the trained range `rng`, and a transform without an inverse keeps `rng`.
.break_range <- function(domain, rng, tr, squish = FALSE) {
  if (!is.function(tr$inverse)) {
    return(rng)
  }
  nd <- sort(range(domain))
  tdom <- if (squish && length(tr$domain) == 2L) {
    sort(suppressWarnings(tr$transform(tr$domain)))
  }
  if (length(tdom) == 2L && !anyNA(tdom) && tdom[1] < tdom[2]) {
    nd <- pmin(pmax(nd, tdom[1]), tdom[2])
  }
  back <- suppressWarnings(tr$inverse(nd))
  there <- suppressWarnings(tr$transform(back))
  ok <- is.finite(back) & abs(there - nd) <= 1e-9 * max(1, diff(nd))
  ok[is.na(ok)] <- FALSE
  if (!all(ok)) {
    tr_rng <- suppressWarnings(tr$transform(rng))
    for (i in which(!ok)) {
      back[i] <- rng[which.min(abs(tr_rng - nd[i]))]
    }
  }
  sort(back)
}

# The native range a continuous axis computes its breaks over: the padded
# `domain` at each end `pad_ends` keeps padded and the bare data range
# `unpadded` (in the same orientation) at the others. A single value's
# placeholder window has no bare range and keeps the padded one.
.break_domain <- function(domain, unpadded, pad_ends, degenerate) {
  if (degenerate || all(pad_ends)) {
    return(domain)
  }
  ifelse(pad_ends, domain, unpadded)
}

# Derive a secondary-axis companion for a continuous position scale. A secondary
# axis places secondary-space breaks at the primary's NATIVE coordinates, with
# its own labels and title. `tfun` is the primary data->native map, `rng` the
# primary data range, `domain` the primary native domain (shared by both axes),
# and `primary_breaks`/`primary_labels` the trained primary axis (for `dup_axis`).
# `break_domain` is the native range the primary computed its breaks over
# (`.break_domain()`).
# `tr` is the primary's transform: as in ggplot2, the secondary's default breaks
# come from its break function (log breaks on a log10 axis), and the lookup grid
# is spaced evenly along the axis rather than in data units.
# Returns a list `{domain, breaks, labels, name}` (the shape the axis drawers
# read) or NULL when the range is degenerate.
.train_sec_axis <- function(
  sec,
  tfun,
  rng,
  primary_breaks,
  primary_labels,
  domain,
  aesthetic,
  tr = .TRANSFORMS$identity,
  break_domain = domain
) {
  # `breaks = NULL` hides the secondary axis's breaks, as in ggplot2.
  if (isFALSE(sec@breaks)) {
    return(list(
      domain = domain,
      breaks = numeric(0),
      labels = character(0),
      name = sec@name
    ))
  }
  # A plain duplicate with no overrides reuses the primary breaks/labels exactly.
  if (isTRUE(sec@dup) && is.null(sec@breaks) && is.null(sec@labels)) {
    return(list(
      domain = domain,
      breaks = primary_breaks,
      labels = primary_labels,
      name = sec@name
    ))
  }
  lo <- min(rng)
  hi <- max(rng)
  if (!is.finite(lo) || !is.finite(hi) || lo == hi) {
    return(NULL)
  }
  pg <- tr$inverse(seq(tr$transform(lo), tr$transform(hi), length.out = 1000L))
  pg[c(1L, 1000L)] <- c(lo, hi)
  native_g <- tfun(pg)
  sec_g <- suppressWarnings(as.numeric(sec@transform(pg)))
  # A transform with no value over part of the range (`sqrt(. - 50)` below
  # 50) has no secondary axis there: ggplot2 counts it as not monotonic.
  nan <- is.na(sec_g) & is.finite(native_g)
  ok <- is.finite(native_g) & is.finite(sec_g)
  native_g <- native_g[ok]
  sec_g <- sec_g[ok]
  dsec <- diff(sec_g)
  if (
    any(nan) ||
      (length(sec_g) >= 2L && !(all(dsec > 0) || all(dsec < 0)))
  ) {
    cli::cli_abort(
      c(
        "Transformation for secondary axes must be strictly monotonic.",
        x = if (any(nan)) {
          "The {.field {aesthetic}} secondary axis {.arg transform} gives no value over part of the range from {.val {signif(lo, 4)}} to {.val {signif(hi, 4)}}."
        } else {
          "The {.field {aesthetic}} secondary axis {.arg transform} is not strictly increasing or decreasing over the range from {.val {signif(lo, 4)}} to {.val {signif(hi, 4)}}."
        },
        i = "Use a transformation that is defined and monotonic over the whole range, or narrow the range with the primary scale's {.arg limits}."
      ),
      call = NULL
    )
  }
  if (length(sec_g) < 2L) {
    return(NULL)
  }
  # As on the primary axis, the breaks span the expanded range: the lookup
  # grid is extended over the padding where the transform has values there
  # and stays monotonic (it is checked over the data only, as in ggplot2),
  # over the range the primary's breaks span (`break_domain`).
  brng <- .break_range(break_domain, c(lo, hi), tr)
  if (brng[1] < lo || brng[2] > hi) {
    pg2 <- tr$inverse(seq(
      tr$transform(brng[1]),
      tr$transform(brng[2]),
      length.out = 1000L
    ))
    pg2[c(1L, 1000L)] <- brng
    native2 <- suppressWarnings(tr$transform(pg2))
    sec2 <- suppressWarnings(as.numeric(sec@transform(pg2)))
    ok2 <- is.finite(native2) & is.finite(sec2)
    d2 <- diff(sec2[ok2])
    if (sum(ok2) >= 2L && (all(d2 > 0) || all(d2 < 0))) {
      native_g <- native2[ok2]
      sec_g <- sec2[ok2]
      dsec <- d2
    }
  }
  srng <- range(sec_g)
  # A breaks function is called with the secondary axis's own range, as
  # ggplot2 calls it.
  sbreaks <- if (!is.null(sec@breaks)) {
    as.numeric(.breaks_from_function(sec@breaks, srng, aesthetic))
  } else {
    .sec_default_breaks(tr, srng, aesthetic)
  }
  # A vector of labels aligns to the unfiltered breaks and is filtered alongside;
  # a labelling function is applied to the surviving breaks (as the primary).
  # an explicit waiver() on dup_axis(): the default labels
  sec_labels <- if (.is_waiver(sec@labels)) NULL else sec@labels
  # (compared in the primary's transformed space, where its break function
  # works, unless the secondary range lies outside that transform's domain)
  str <- if (all(is.finite(suppressWarnings(tr$transform(srng))))) {
    tr$transform
  }
  fb <- .filter_match_labels(sbreaks, sec_labels, srng, aesthetic, str)
  sbreaks <- fb$breaks
  lab_vec <- fb$labels
  # `approx` needs an increasing x; flip both together for a decreasing transform.
  if (dsec[1] < 0) {
    sec_g <- rev(sec_g)
    native_g <- rev(native_g)
  }
  # A break kept at an end of the range by the filter's tolerance can sit a
  # rounding error outside `sec_g`, where `approx()` gives NA: place it at
  # that end.
  pos <- stats::approx(
    x = sec_g,
    y = native_g,
    xout = pmin(pmax(sbreaks, sec_g[1]), sec_g[length(sec_g)])
  )$y
  # labelled by the primary's rule, as ggplot2's secondary axis takes the
  # primary scale's labels (all breaks to one count of digits on a log axis)
  labels <- lab_vec %||% tr$format(sbreaks)
  fin <- is.finite(pos)
  list(
    domain = domain,
    breaks = pos[fin],
    labels = labels[fin],
    name = sec@name
  )
}

# The secondary axis of a discrete position scale `sc`, as ggplot2 draws one:
# a duplicate of the primary axis (its transform must be the identity), at the
# primary's breaks with its labels, or at the levels `sec@breaks` names, with
# `sec@labels` -- one per break, or a function of the levels -- or the level
# names for `waiver()`.
.train_sec_discrete <- function(sec, sc, aes) {
  probe <- c(1, 2, 3)
  same <- tryCatch(
    isTRUE(all.equal(as.numeric(sec@transform(probe)), probe)),
    error = function(e) FALSE
  )
  if (!same) {
    cli::cli_abort(
      c(
        "A secondary axis on the discrete {.field {aes}} scale must be a duplicate.",
        x = "Its {.arg transform} is not the identity, {.code ~ .}.",
        i = "Use {.fn dup_axis}, or {.code sec_axis(~ .)} with its own {.arg labels}."
      ),
      call = NULL
    )
  }
  out <- list(domain = sc$domain, name = sec@name, discrete = TRUE)
  if (isFALSE(sec@breaks)) {
    return(c(out, list(breaks = numeric(0), labels = character(0))))
  }
  levs <- sc$levels
  pos <- sc$breaks
  if (!is.null(sec@breaks)) {
    at <- which(levs %in% as.character(sec@breaks))
    pos <- at[at >= min(sc$domain) & at <= max(sc$domain)]
  }
  labels <- if (is.null(sec@labels) && is.null(sec@breaks)) {
    sc$labels
  } else if (is.null(sec@labels) || .is_waiver(sec@labels)) {
    levs[pos]
  } else {
    .match_labels(sec@labels, levs[pos], aes)
  }
  c(out, list(breaks = pos, labels = labels))
}

# A value of the class a date/time axis shows (Date, POSIXct with its time
# zone, or hms), for `.as_like_time()`: from the axis's data, else from its
# scale's type or the trained scale's time unit.
.time_proto <- function(values, scalespec, sc) {
  for (v in values) {
    if (inherits(v, c("Date", "POSIXct", "hms"))) {
      return(v[0])
    }
  }
  type <- if (!is.null(scalespec)) scalespec@type else ""
  if (identical(type, "time")) {
    .new_hms(numeric(0))
  } else if (identical(sc$time_unit, "day")) {
    structure(numeric(0), class = "Date")
  } else {
    .POSIXct(numeric(0), tz = "UTC")
  }
}

# The secondary axis of a date/time position scale `sc` (values like
# `proto`). A duplicate (the identity transform) takes the primary's breaks
# and labels, or its own `breaks` (dates) and `labels` (one per break, or a
# function of the break dates). Another transform maps the axis's dates to
# the secondary's (`~ . + 365`, which ggplot2 also takes), with `pretty()`
# breaks over that range unless `breaks` are given.
.train_sec_time <- function(sec, sc, proto, aes) {
  like <- function(v) .as_like_time(v, proto)
  out <- list(domain = sc$domain, name = sec@name)
  if (isFALSE(sec@breaks)) {
    return(c(out, list(breaks = numeric(0), labels = character(0))))
  }
  dom <- sort(sc$domain)
  grid <- seq(dom[1], dom[2], length.out = 512L)
  sv <- suppressWarnings(as.numeric(sec@transform(like(grid))))
  ident <- isTRUE(all.equal(sv, grid))
  user_labels <- if (.is_waiver(sec@labels)) NULL else sec@labels
  # (a labelling function sees the break dates, as the primary's does)
  if (is.function(user_labels)) {
    fn <- user_labels
    user_labels <- function(b) fn(like(b))
  }
  if (ident) {
    if (is.null(sec@breaks) && is.null(sec@labels)) {
      return(c(out, list(breaks = sc$breaks, labels = sc$labels)))
    }
    if (is.null(sec@breaks)) {
      pos <- sc$breaks
      labels <- .match_labels(user_labels, pos, aes) %||%
        (if (.is_waiver(sec@labels)) .format_time(like(pos)) else sc$labels)
    } else {
      fb <- .filter_match_labels(as.numeric(sec@breaks), user_labels, dom, aes)
      pos <- fb$breaks
      labels <- fb$labels %||% .format_time(like(pos))
    }
    return(c(out, list(breaks = pos, labels = labels)))
  }
  ok <- is.finite(sv)
  d <- diff(sv[ok])
  if (sum(ok) < 2L || !(all(d > 0) || all(d < 0))) {
    cli::cli_abort(
      c(
        "Transformation for secondary axes must be strictly monotonic.",
        x = "The {.field {aes}} secondary axis {.arg transform} is not strictly increasing or decreasing over the axis."
      ),
      call = NULL
    )
  }
  grid <- grid[ok]
  sv <- sv[ok]
  if (d[1] < 0) {
    grid <- rev(grid)
    sv <- rev(sv)
  }
  srng <- range(sv)
  if (!is.null(sec@breaks)) {
    b <- as.numeric(sec@breaks)
    auto <- NULL
  } else {
    # (pretty() steps a time of day as the date-time it is on 1 January 1970)
    pr <- if (inherits(proto, "hms")) {
      pretty(.POSIXct(srng, tz = "UTC"))
    } else {
      pretty(like(srng))
    }
    b <- as.numeric(pr)
    auto <- attr(pr, "labels")
  }
  keep <- .in_range_tol(b, srng)
  fb <- .filter_match_labels(b, user_labels, srng, aes)
  labels <- fb$labels %||%
    (if (!is.null(auto) && !inherits(proto, "hms")) auto[keep]) %||%
    .format_time(like(fb$breaks))
  at <- pmin(pmax(fb$breaks, srng[1]), srng[2])
  pos <- stats::approx(sv, grid, xout = at)$y
  c(out, list(breaks = pos, labels = labels))
}

# The secondary axis of position scale spec `s`: its `sec.axis`, or, when
# only `guides(x.sec = )` gave it an axis guide, a duplicate of the primary
# axis without a title, as ggplot2 draws one. NULL for none.
.sec_axis_of <- function(s) {
  if (is.null(s)) {
    return(NULL)
  }
  sec <- s@sec_axis
  if (is.null(sec) && is.list(s@sec_guide)) {
    sec <- dup_axis(name = NULL)
  }
  sec
}

# Carry a secondary axis's guide onto its trained companion `sec_list` as
# `axis_guide`, where the layout and the axis drawers read it as a primary
# axis's (`.axis_guide_of()`): `guides(x.sec = )` (on `scalespec`), else
# `sec_axis(guide = )`, else for a `dup_axis()` its scale's own guide (as
# ggplot2's `derive()`), else none, the plain axis. A guide's `title`
# renames the axis.
.attach_sec_guide <- function(sec_list, sec_spec, scalespec) {
  g <- scalespec@sec_guide %||%
    sec_spec@own_guide %||%
    (if (isTRUE(sec_spec@dup)) sec_spec@guide)
  if (identical(g, "none")) {
    sec_list$axis_guide <- list(kind = "none")
  } else if (is.list(g) && identical(g$kind, "axis")) {
    sec_list$axis_guide <- g
    if (!is.null(g$title)) {
      sec_list$name <- g$title
    }
  }
  sec_list
}

# The lookup a secondary axis's `guide_axis_logticks()` places its ticks
# through: native positions across the axis's `domain` (`native`) and the
# secondary values there (`sec`), increasing, so the log ticks fall at
# 1..9 x 10^k in the secondary axis's own units. NULL when the transform
# gives no increasing or decreasing run of values over the domain.
.sec_log_map <- function(sec, domain, tr) {
  native <- seq(min(domain), max(domain), length.out = 512L)
  vals <- suppressWarnings(as.numeric(sec@transform(tr$inverse(native))))
  ok <- is.finite(vals)
  native <- native[ok]
  vals <- vals[ok]
  d <- diff(vals)
  if (length(vals) < 2L || !(all(d > 0) || all(d < 0))) {
    return(NULL)
  }
  if (d[1] < 0) {
    native <- rev(native)
    vals <- rev(vals)
  }
  list(native = native, sec = vals)
}

# The default breaks of a secondary axis over its range `srng`, from the
# primary's break function `tr$breaks`, as in ggplot2. A range outside that
# function's domain (a log10 primary with `sec_axis(~ -.)`) has none: the
# axis then needs its breaks set.
.sec_default_breaks <- function(tr, srng, aesthetic) {
  inside <- all(is.finite(suppressWarnings(tr$transform(srng))))
  b <- if (inside) {
    tryCatch(suppressWarnings(tr$breaks(srng)), error = function(e) NULL)
  }
  if (!inside || !is.numeric(b)) {
    cli::cli_abort(
      c(
        "Can't compute the default breaks of the {.field {aesthetic}} secondary axis.",
        x = "Its range, from {.val {signif(srng[1], 4)}} to {.val {signif(srng[2], 4)}}, is outside the domain of the primary scale's transformation.",
        i = "Set its breaks with {.code sec_axis(breaks = )}."
      ),
      call = NULL
    )
  }
  b
}

# Breaks for a symlog axis: zero plus signed powers of ten (1, 10, 100, ...) that
# fall inside the data range. Falls back to a small symmetric set for a degenerate
# range. Breaks are in DATA units (the registry transforms them to positions).
.symlog_breaks <- function(rng) {
  hi <- max(abs(rng))
  if (!is.finite(hi) || hi <= 0) {
    brks <- c(-1, 0, 1)
  } else {
    p <- floor(log10(hi))
    pos <- 10^(0:max(p, 0))
    brks <- sort(unique(c(0, pos, -pos)))
  }
  brks[brks >= rng[1] & brks <= rng[2]]
}

# Continuous position transforms. Each is `(transform, inverse, breaks, format)`:
# `transform` maps data -> native (viewport) units; `breaks` generates breaks in
# DATA units (then transformed to positions); `format` labels them. Kept as a
# local registry (rather than scales::transform_*) so log10 label formatting
# stays under our control rather than tracking scales' defaults.
.TRANSFORMS <- list(
  identity = list(
    transform = function(x) x,
    inverse = function(x) x,
    breaks = function(rng) scales::breaks_extended()(rng),
    format = function(b) .label_number_default(b)
  ),
  log10 = list(
    transform = function(x) log10(x),
    inverse = function(x) 10^x,
    breaks = function(rng) scales::breaks_log()(rng),
    # base format() over the breaks together, as scales' log transform and
    # so ggplot2 label them: plain digits while they are no wider than
    # scientific notation ("1", "10", "100"), else "1e+03", "1e+04"
    format = function(b) format(b, trim = TRUE, justify = "left")
  ),
  sqrt = list(
    transform = function(x) sqrt(x),
    inverse = function(x) x^2,
    # the values `inverse` maps back from (`.stat_trans_clamp()`)
    domain = c(0, Inf),
    breaks = function(rng) scales::breaks_extended()(rng),
    format = function(b) .label_number_default(b)
  ),
  # Symmetric log ("symlog"): linear through zero, logarithmic in the tails, so
  # signed data spanning several orders of magnitude (and zero/negatives, which
  # log10 cannot show) reads on one axis. `sign(x) * log10(1 + |x|)` -- near zero
  # this is ~ x/ln(10) (linear), and for large |x| it is ~ sign(x)*log10(|x|).
  # Breaks sit at 0 and signed powers of ten within range.
  symlog = list(
    transform = function(x) sign(x) * log10(1 + abs(x)),
    inverse = function(x) sign(x) * (10^abs(x) - 1),
    breaks = function(rng) .symlog_breaks(rng),
    format = function(b) .label_number_default(b)
  ),
  # Reverse keeps the data mapping as identity and instead flips the trained
  # domain (a decreasing native domain is what vellum reads as a reversed axis).
  # Negating the data here as well would double-flip and cancel out.
  reverse = list(
    transform = function(x) x,
    inverse = function(x) x,
    breaks = function(rng) scales::breaks_extended()(rng),
    format = function(b) .label_number_default(b),
    flip = TRUE
  )
)

# Resolve a scalespec's transform to a `(transform, inverse, breaks, format)` object. A
# character name indexes the registry; a `scales::transform_*()` object is
# adapted directly (its `$transform`/`$breaks`/`$format`). A scalespec of
# `type = "log10"` with no transform gets the log10 transform, so specs written
# by `scale_*_continuous(trans = "log10")` in that older form keep working.
.resolve_trans <- function(scalespec) {
  tr <- if (!is.null(scalespec)) scalespec@trans else NULL
  if (
    is.null(tr) && !is.null(scalespec) && identical(scalespec@type, "log10")
  ) {
    tr <- "log10"
  }
  tr <- tr %||% "identity"
  if (is.character(tr)) {
    out <- .TRANSFORMS[[tr]]
    if (!is.null(out)) {
      return(out)
    }
    tr <- .scales_trans(tr)
  }
  # a scales transform object. A reverse transform is handled by our flip path
  # (identity map + flipped domain), so route it through the registry entry
  # rather than using its data-negating `$transform` (which would double-flip).
  if (identical(tr$name, "reverse")) {
    return(.TRANSFORMS$reverse)
  }
  list(
    transform = tr$transform,
    inverse = tr$inverse,
    breaks = tr$breaks %||% function(rng) scales::breaks_extended()(rng),
    format = tr$format %||% function(b) .label_number_default(b),
    domain = tr$domain,
    flip = FALSE
  )
}

# A transform name outside the registry, resolved by scales as ggplot2 does
# (`"exp"`, `"reciprocal"`, `"log2"`, ...), so a name behaves exactly like its
# `scales::transform_*()` object.
.scales_trans <- function(name, arg = NULL, call = rlang::caller_env()) {
  out <- tryCatch(scales::as.transform(name), error = function(e) NULL)
  if (is.null(out)) {
    what <- if (is.null(arg)) "transform" else "{.arg {arg}} transform"
    cli::cli_abort(
      c(
        paste0("Unknown ", what, " {.val {name}}."),
        i = "Use {.or {.val {names(.TRANSFORMS)}}}, a {.pkg scales} transform name, or a {.fn scales::transform_*} object."
      ),
      call = call
    )
  }
  out
}

# The transform's name (identity/log10/sqrt/reverse, or a scales object's name),
# mirroring `.resolve_trans`'s resolution. Recorded on the trained scale so a host
# knows how to invert native -> data (e.g. `10^native` for log10). `reverse` maps
# data identically and flips the (native) domain, so a host treats it as identity.
.trans_name <- function(scalespec) {
  tr <- if (!is.null(scalespec)) scalespec@trans else NULL
  if (
    is.null(tr) && !is.null(scalespec) && identical(scalespec@type, "log10")
  ) {
    return("log10")
  }
  tr <- tr %||% "identity"
  if (is.character(tr)) {
    if (tr %in% names(.TRANSFORMS)) {
      return(tr)
    }
    tr <- .scales_trans(tr)
  }
  if (identical(tr$name, "reverse")) {
    return("reverse")
  }
  tr$name %||% "identity"
}

# Dates and date-times have no transformed axis: as in ggplot2, whose
# transforms cannot negate or take the log of them, a transformed continuous
# scale (`scale_x_reverse()`, `scale_x_log10()`, ...) on one is an error,
# rather than an axis drawn untransformed or a stat that loses every row.
# Descending limits on the date scale reverse it instead.
.check_time_trans <- function(raw, scalespec, aesthetic) {
  if (
    !inherits(raw, c("Date", "POSIXct")) ||
      is.null(scalespec) ||
      scalespec@type %in% c("date", "datetime", "time", "discrete")
  ) {
    return(invisible())
  }
  name <- .trans_name(scalespec)
  if (identical(name, "identity")) {
    return(invisible())
  }
  date <- inherits(raw, "Date")
  cls <- if (date) "Date" else "POSIXct"
  fn <- paste0("scale_", aesthetic, if (date) "_date" else "_datetime")
  hint <- if (identical(name, "reverse")) {
    "To reverse a date axis, give {.fn {fn}} descending {.arg limits}."
  } else {
    "Use {.fn {fn}} for a date axis."
  }
  cli::cli_abort(
    c(
      "The {.field {aesthetic}} scale's {.val {name}} transform cannot map {.cls {cls}} values.",
      i = hint
    ),
    call = NULL
  )
}

# Normalise a palette name for case/space/punctuation-insensitive matching
# against grDevices::hcl.pals().
.norm_pal <- function(s) tolower(gsub("[ ._-]", "", s))

# grDevices::hcl.pals() and its normalised form, computed once per session
# (the palette list is constant) so name matching does not re-scan it each call.
.pal_cache <- new.env(parent = emptyenv())
.hcl_pal_table <- function() {
  if (is.null(.pal_cache$full)) {
    full <- grDevices::hcl.pals()
    .pal_cache$full <- full
    .pal_cache$norm <- .norm_pal(full)
  }
  .pal_cache
}
.is_hcl_pal <- function(x) {
  is.character(x) &&
    length(x) == 1L &&
    .norm_pal(x) %in% .hcl_pal_table()$norm
}
.hcl_full <- function(x) {
  tab <- .hcl_pal_table()
  tab$full[match(.norm_pal(x), tab$norm)]
}
.are_colours <- function(x) {
  tryCatch(
    {
      grDevices::col2rgb(x)
      TRUE
    },
    error = function(e) FALSE
  )
}

# Continuous-colour ramp stops: NULL -> batlow default; an hcl.pals() name ->
# that palette; else a user colour vector.
.continuous_stops <- function(palette) {
  if (is.null(palette)) {
    return(.batlow())
  }
  if (.is_hcl_pal(palette)) {
    return(grDevices::hcl.colors(256, .hcl_full(palette)))
  }
  # ggplot2's viridis_c ramps between six colours of the map, blended in
  # Lab; ramped that densely here, the scale's own blending changes nothing
  if (.is_viridis_pal(palette)) {
    stops <- .viridis_colours(palette, 6)
    ramp <- .ramp_pal(stops, 256, "lab")
    # (the ends are the map's own colours, not a Lab round trip of them)
    ramp[c(1L, 256L)] <- stops[c(1L, 6L)]
    return(ramp)
  }
  if (.is_brewer_pal(palette)) {
    return(.brewer_stops(palette))
  }
  if (!.are_colours(palette)) {
    cli::cli_abort(
      "{.arg palette} is not a known palette name or colour vector."
    )
  }
  palette
}

# Interpolate evenly-spaced colour `stops` into `n` colours, blending in `space`.
# The default is the perceptually-uniform Oklab, which removes the muddy,
# over-dark midtones and hue drift of sRGB interpolation (e.g. a blue->yellow
# ramp does not dip through grey) -- so a continuous or binned colour scale
# reads evenly. `grDevices::colorRampPalette()` only offers "rgb"/"Lab", so Oklab
# is done via farver (a `scales` dependency, always present). Set
# `options(vellumplot.color.interpolation = "srgb")` for sRGB interpolation.
.ramp_pal <- function(
  stops,
  n,
  space = getOption("vellumplot.color.interpolation", "oklab")
) {
  space <- match.arg(as.character(space), c("oklab", "srgb", "lab"))
  if (identical(space, "srgb")) {
    return(grDevices::colorRampPalette(stops)(n))
  }
  if (identical(space, "lab")) {
    return(grDevices::colorRampPalette(stops, space = "Lab")(n))
  }
  m <- length(stops)
  if (m == 1L || n == 1L) {
    return(grDevices::colorRampPalette(stops)(n))
  }
  lab <- farver::convert_colour(
    t(grDevices::col2rgb(stops)),
    from = "rgb",
    to = "oklab"
  )
  pos <- seq(0, 1, length.out = m)
  at <- seq(0, 1, length.out = n)
  interp <- vapply(
    1:3,
    function(ch) stats::approx(pos, lab[, ch], xout = at)$y,
    numeric(n)
  )
  rgb <- pmin(
    pmax(round(farver::convert_colour(interp, from = "oklab", to = "rgb")), 0),
    255
  )
  grDevices::rgb(rgb[, 1], rgb[, 2], rgb[, 3], maxColorValue = 255)
}

# Discrete colours for `levels`: NULL -> vellum qualitative; an hcl.pals() name
# -> that palette at k colours; a named colour vector -> mapped by name (manual;
# a level it does not name, or names with an NA colour, takes `na_value`, as
# ggplot2 draws it); else a colour vector taken in order. A scale's own
# unnamed vector (`short_abort`, the scale's aesthetic) must have a colour
# for every level, as ggplot2 requires, since recycling would give two levels
# one colour; a theme's palette is recycled.
.discrete_colours <- function(
  palette,
  levels,
  na_value = "grey50",
  short_abort = NULL
) {
  k <- length(levels)
  if (is.null(palette)) {
    return(.qual_palette(k))
  }
  tok <- .token_colours(palette, k)
  if (!is.null(tok)) {
    return(tok)
  }
  if (.is_hcl_pal(palette)) {
    return(grDevices::hcl.colors(k, .hcl_full(palette)))
  }
  if (.is_viridis_pal(palette)) {
    return(.viridis_colours(palette, k))
  }
  if (.is_brewer_pal(palette)) {
    return(.brewer_colours(palette, k))
  }
  if (!.are_colours(palette)) {
    cli::cli_abort(
      "{.arg palette}/{.arg values} are not colours or a palette name."
    )
  }
  if (
    !is.null(short_abort) &&
      is.null(.palette_names(palette)) &&
      length(palette) < k
  ) {
    .not_enough_abort(
      "colours",
      short_abort,
      c("values", "palette"),
      k,
      length(palette)
    )
  }
  if (!is.null(.palette_names(palette))) {
    cols <- unname(palette[match(levels, names(palette))])
    cols[is.na(cols)] <- na_value
    return(cols)
  }
  rep_len(palette, k)
}

# Default shapes a mapped `shape` aesthetic cycles through (the vellum marker
# vocabulary). The first six are stable; triangle_down/star extend the cycle.
.SHAPE_PALETTE <- c(
  "circle",
  "square",
  "triangle",
  "diamond",
  "plus",
  "cross",
  "triangle_down",
  "star"
)

# Train a position scale. Dispatches to a continuous (numeric/temporal) or a
# discrete (factor/character/logical) scale. Returns a `trained_scale()`: the
# native domain (for the viewport scale), break positions in native units, their
# labels, a data->native mapping function, and `discrete`/`band_width` flags the
# mark compiler uses (e.g. for bar widths). `pad_ends` says, for each end of
# the domain, whether a continuous axis computes its breaks over the padded
# range there or over the data's: a map's (coord_sf() or an sf layer) keeps
# both to the data, as ggplot2's graticule does; coord_polar() drops the
# padding; and coord_cartesian(expand = FALSE) drops it on the ends it names,
# where ggplot2 never pads the range its breaks are computed over.
.train_position <- function(
  aesthetic,
  values,
  scalespec,
  title,
  include_zero = FALSE,
  lim = NULL,
  fit = NULL,
  pad_ends = c(TRUE, TRUE),
  pad_trans = NULL
) {
  name <- title # resolved by the titles record (.plot_titles)
  raw <- do.call(c, values) # combine across layers, preserving class
  # c() keeps a time of day's class only while hms is loaded
  hms_vals <- Filter(length, values)
  if (
    length(hms_vals) &&
      all(vapply(hms_vals, inherits, logical(1), what = "hms"))
  ) {
    raw <- .new_hms(unlist(lapply(hms_vals, as.numeric), use.names = FALSE))
  }
  raw <- .time_with_numbers(values, raw)
  # A binned position scale bins the continuous variable (ticks at boundaries,
  # data drawn at bin centres). Checked before the numeric branch since the data
  # is numeric.
  if (!is.null(scalespec) && identical(scalespec@type, "binned")) {
    return(.train_position_binned(aesthetic, raw, scalespec, name))
  }
  is_time_type <- !is.null(scalespec) &&
    scalespec@type %in% c("date", "datetime", "time")
  # Categories pooled with plain numbers (`x = 1` in one layer, a factor in
  # another): `c()` turns a factor into its codes and a number into a level,
  # but ggplot2 keeps the discrete scale and reads the numbers as band
  # positions (1 is the first level). A continuous scale the user asked for
  # keeps the old reading.
  if (
    !is_time_type &&
      (is.null(scalespec) || !identical(scalespec@type, "continuous")) &&
      .categories_with_numbers(values)
  ) {
    return(.train_position_discrete(
      aesthetic,
      values,
      scalespec,
      name,
      lim,
      include_zero
    ))
  }
  if (
    is.numeric(raw) ||
      inherits(raw, c("Date", "POSIXct", "difftime")) ||
      is_time_type
  ) {
    .train_position_continuous(
      aesthetic,
      raw,
      scalespec,
      name,
      include_zero,
      lim,
      fit = fit,
      pad_ends = pad_ends,
      pad_trans = pad_trans
    )
  } else {
    .train_position_discrete(
      aesthetic,
      values,
      scalespec,
      name,
      lim,
      include_zero
    )
  }
}

# A plain number on a position axis: numeric, and no factor, date, date-time,
# time of day or duration.
.is_plain_number <- function(v) {
  is.numeric(v) &&
    !is.factor(v) &&
    !inherits(v, c("Date", "POSIXt", "difftime", "hms"))
}

# A vector of missing values only that is not a factor or text
# (`xintercept = NA`, a layer whose `x` is all NA): it names no category and
# no position, so it decides nothing about an axis's type.
.missing_only <- function(v) {
  length(v) > 0L && !is.factor(v) && !is.character(v) && all(is.na(v))
}

# Whether a position pool holds categories (a factor, text or logical) beside
# plain numbers or missing values only, the numbers then being band positions
# on a discrete axis and the missing values dropped, as ggplot2 keeps the
# discrete scale for `geom_vline(xintercept = NA)`.
.categories_with_numbers <- function(values) {
  vals <- Filter(length, values)
  missing <- vapply(vals, .missing_only, logical(1))
  num <- vapply(vals, .is_plain_number, logical(1)) & !missing
  cat <- vapply(
    vals,
    function(v) is.factor(v) || is.character(v) || is.logical(v),
    logical(1)
  ) &
    !missing
  any(cat) && (any(num) || any(missing)) && all(cat | num | missing)
}

# Dates or date-times pooled with plain numbers (a numeric `xintercept` on a
# date-time axis) as one vector of the dates' class, the numbers read as
# epochs. `c()` alone takes the class of whichever layer comes first and
# drops a date-time's zone when it meets a number, so the axis would lose its
# date breaks or move them to the session's zone; ggplot2 keeps the date
# scale and its zone either way. The layers' data decide the axis type, not
# their intercepts (marked by `.axis_pool()`): numeric data with a date
# intercept keeps a numeric axis, as ggplot2's continuous scale does. `raw`
# is returned as is when the layers mix other classes, or have only
# intercepts.
.time_with_numbers <- function(values, raw) {
  vals <- Filter(length, values)
  is_time <- function(v) inherits(v, c("Date", "POSIXct"))
  plain_num <- function(v) is.numeric(v) && !is_time(v)
  data <- Filter(function(v) !isTRUE(attr(v, "vp_intercept")), vals)
  if (!length(data) || !any(vapply(vals, is_time, logical(1)))) {
    return(raw)
  }
  timed <- Filter(is_time, data)
  if (!length(timed)) {
    # numeric data: a date intercept is read as its number
    if (all(vapply(data, plain_num, logical(1)))) {
      ok <- vapply(vals, function(v) plain_num(v) || is_time(v), logical(1))
      if (all(ok)) {
        return(unlist(lapply(vals, as.numeric), use.names = FALSE))
      }
    }
    return(raw)
  }
  if (length(timed) == length(vals)) {
    return(raw)
  }
  proto <- timed[[1]]
  cls <- if (inherits(proto, "Date")) "Date" else "POSIXct"
  plain <- function(v) inherits(v, cls) || plain_num(v)
  if (!all(vapply(vals, plain, logical(1)))) {
    return(raw)
  }
  .as_like_time(unlist(lapply(vals, as.numeric), use.names = FALSE), proto)
}

# Coerce a numeric vector back to the class of a Date/POSIXct/hms prototype,
# so scales::breaks_width() (which is class-aware) sees the right type.
.as_like_time <- function(num, proto) {
  if (inherits(proto, "Date")) {
    structure(num, class = "Date")
  } else if (inherits(proto, "POSIXct")) {
    .POSIXct(num, tz = attr(proto, "tzone") %||% "")
  } else if (inherits(proto, "hms")) {
    .new_hms(num)
  } else {
    num
  }
}

# Dates, date-times or times of day as label text: `fmt` (a strftime
# format) when given, else as they print. A time of day (`hms`) prints as
# its clock time, `hh:mm:ss` with any fraction of a second (hours run past
# 24, and a negative one takes a sign), as hms prints it; a `fmt` formats it
# as the date-time it is on 1 January 1970 UTC ("%H:%M"). Formatted here, as
# hms is only suggested and format() would fall back to "10000 secs".
.format_time <- function(x, fmt = NULL) {
  if (!inherits(x, "hms")) {
    return(if (is.null(fmt)) format(x) else format(x, fmt))
  }
  secs <- as.numeric(x)
  if (!is.null(fmt)) {
    return(format(.POSIXct(secs, tz = "UTC"), fmt, tz = "UTC"))
  }
  a <- abs(secs)
  whole <- floor(a + 1e-6)
  frac <- a - whole
  out <- sprintf(
    "%s%02d:%02d:%02d",
    ifelse(secs < 0, "-", ""),
    whole %/% 3600,
    (whole %/% 60) %% 60,
    whole %% 60
  )
  part <- !is.na(frac) & frac > 1e-6
  out[part] <- paste0(
    out[part],
    sub(
      "^0",
      "",
      formatC(frac[part], format = "f", digits = 6, drop0trailing = TRUE)
    )
  )
  out[is.na(secs)] <- NA_character_
  out
}

# Times of day as a time scale reads them: an `hms` column, or numbers
# (seconds) on a time scale (`scale_x_time()`), as ggplot2's hms transform
# reads them. A date or date-time, or any other duration, is not one.
.is_time_of_day <- function(raw, scalespec = NULL) {
  inherits(raw, "hms") ||
    (!is.null(scalespec) &&
      identical(scalespec@type, "time") &&
      is.numeric(raw) &&
      !inherits(raw, c("Date", "POSIXct")))
}

# Default breaks for a date/time axis: `pretty()` at decreasing densities until
# the labels fit the axis (`fit`, from `.axis_label_fit()`), else the sparsest
# tried. Labels are pretty()'s own ("2000", "Jan", "Jan 08", "06:00"),
# as ggplot2 shows them, or the scale's `date_labels` format. Breaks outside
# `rng` (the expanded range) are dropped before the fit is judged. A set
# whose labels fit in their panel but whose last label the axis leaves out
# for the next panel's first (a `fit` answer of FALSE with attribute
# `within`, and `drawn`, the labels the axis draws of it) competes by the
# labels drawn: the densest such set is kept over a sparser one that fits
# whole and draws fewer, and the one that fits whole wins a tie. When
# nothing fits, the axis keeps the first and last break of the sparsest set
# that still has two in range, rather than thinning to a single label that
# gives no sense of the scale. A sparser candidate whose breaks in range are
# all breaks of denser ones is also tried, first, with their labels ("Jan Jul",
# not pretty()'s "2023-01 2023-07") when those are shorter and stay distinct:
# they are no wider than the denser labels that did not fit, where pretty()'s
# own may be. Returns the breaks (classed like the data) and their
# labels.
.pretty_time_breaks <- function(rng, raw, domain, dlabels = NULL, fit = NULL) {
  x <- .as_like_time(rng, raw)
  best <- NULL
  multi <- NULL # sparsest candidate with at least two breaks in range
  within <- NULL # densest candidate that fits all but its end pair
  seen <- character(0) # each break's label in the denser candidates
  ends <- function(cand) {
    k <- unique(c(1L, length(cand$breaks)))
    list(breaks = cand$breaks[k], labels = cand$labels[k])
  }
  # (the kept set without the count it was weighed by)
  kept <- function(cand) {
    attr(cand, "drawn") <- NULL
    cand
  }
  for (n in c(5L, 4L, 3L, 2L, 1L)) {
    # times of day break at round seconds, minutes or hours (ggplot2's
    # `breaks_hms()`), as pretty() would break their seconds at 10000
    b <- if (inherits(x, "hms")) {
      .new_hms(as.numeric(scales::breaks_timespan("secs", n)(as.numeric(x))))
    } else {
      pretty(x, n)
    }
    lab <- if (inherits(b, "hms")) {
      .format_time(b, dlabels)
    } else if (!is.null(dlabels) && inherits(b, c("Date", "POSIXct"))) {
      format(b, dlabels)
    } else {
      attr(b, "labels") %||% format(b)
    }
    lab <- as.character(lab)
    keep <- as.numeric(b) >= min(rng) & as.numeric(b) <= max(rng)
    best <- list(breaks = b[keep], labels = lab[keep])
    if (is.null(fit)) {
      return(best)
    }
    # the denser candidates' labels for the breaks in range, when they all are
    # their breaks, the labels tell them apart and are shorter
    short <- NULL
    at <- seen[as.character(as.numeric(best$breaks))]
    if (
      length(at) &&
        !anyNA(at) &&
        !anyDuplicated(at) &&
        sum(nchar(at)) < sum(nchar(best$labels))
    ) {
      short <- list(breaks = best$breaks, labels = unname(at))
    }
    # remember each break's label, the first (densest) one seen
    nb <- as.character(as.numeric(b))
    new <- !nb %in% names(seen)
    seen <- c(seen, stats::setNames(lab[new], nb[new]))
    if (sum(keep) < 2L) {
      if (!is.null(within)) {
        return(kept(within))
      }
      return(if (is.null(multi)) best else ends(multi))
    }
    for (cand in list(short, best)) {
      if (is.null(cand)) {
        next
      }
      ok <- fit(as.numeric(cand$breaks), cand$labels, domain)
      if (isTRUE(ok)) {
        # (a denser set less its last label may still draw more)
        drawn <- attr(within, "drawn") %||% 0L
        return(if (drawn > length(cand$breaks)) kept(within) else cand)
      }
      if (is.null(within) && isTRUE(attr(ok, "within"))) {
        within <- structure(
          cand,
          drawn = attr(ok, "drawn") %||% (length(cand$breaks) - 1L)
        )
      }
    }
    multi <- short %||% best
  }
  if (!is.null(within)) {
    return(kept(within))
  }
  ends(multi)
}

# Clear space (mm) wanted between neighbouring tick labels. 1 mm, about a third
# of the default axis text's line height: with the panel measured as the
# layout does, 2 mm would thin six month labels on a 3-inch plot that sit
# 1.5 mm apart.
.LABEL_GAP_MM <- 1

# A test of whether a set of tick labels fits along position axis `aes`, for
# choosing date breaks by the available length. The labels are measured with
# vellum's text metrics in the theme's axis text font. They are drawn at the
# axis guide's `angle` (`guide_axis(angle =)`), else the theme element's,
# and `guide_axis(n.dodge =)` staggers them over rows, so neighbours in one row
# are `n.dodge` breaks apart. The axis length comes from a provisional
# layout (`.axis_fit_panel_mm()`), since the panel is laid out only after
# training, from `ctx` (`.axis_fit_ctx()`, or a function returning it,
# called only if the fit is used). Where panels side by side along the axis
# share its labels, the last label of one panel sits across the panel
# spacing from the first of the next, and the drawer leaves the last out
# where the two collide (`.axis_end_pair()`): a candidate whose end pair
# collides does not fit whole, and one that fits but for it answers FALSE
# with attribute `within` and the number of labels drawn of it (`drawn`),
# by which `.pretty_time_breaks()` weighs it against a sparser set.
# NULL (no thinning) for polar and other non-cartesian coordinates, blank
# axis text, or an axis without labels (`guides(x = "none")`).
# Every panel length it lays out is taken `shift` mm (w / h, the one along
# the axis) longer, by default the plot context's fit shift (`.plot_ctx()`); its attribute `shifted(d)` is the same test with the
# lengths `d` mm longer again, which `.fit_record()` keeps to pick the
# breaks again for another box without building the plot again. The
# labels' sizes it measures are kept in `sizes` (an environment, by
# label), which the shifted test shares.
.axis_label_fit <- function(
  spec,
  aes,
  ctx = NULL,
  shift = .ctx_plot()$layout$fit$shift %||% c(0, 0),
  sizes = new.env(parent = emptyenv())
) {
  # (an animation's builds that only pool their states' layers draw no
  # axis, `.ctx_anim_pooling()`)
  if (isTRUE(.ctx_anim()$pooling)) {
    return(NULL)
  }
  co <- .coord_of(spec)
  if (!co@kind %in% c("cartesian", "flip", "fixed")) {
    return(NULL)
  }
  horiz <- xor(identical(aes, "x"), identical(co@kind, "flip"))
  rt <- .resolve_theme(.theme_of(spec))
  el <- rt[[if (horiz) "axis.text.x" else "axis.text.y"]]
  if (is.null(el) || .is_blank(el)) {
    return(NULL)
  }
  ss <- .scale_for(spec, aes)
  g <- if (!is.null(ss)) ss@guide
  if (identical(g, "none")) {
    return(NULL)
  }
  g <- if (is.list(g) && identical(g$kind, "axis")) g else list()
  if (identical(g$kind, "none")) {
    return(NULL)
  }
  rot <- g$angle %||% .el_rot(el)
  n_dodge <- max(1L, g$n.dodge %||% 1L)
  # (a horizontal axis of unturned labels on a panel whose shape is not
  # locked: its labels' row height is the stand-in's)
  plain <- horiz &&
    rot %% 180 == 0 &&
    n_dodge == 1L &&
    !identical(co@kind, "fixed") &&
    is.null(rt[["aspect.ratio"]])
  # (the context is built on first use: only a date axis without set
  # breaks calls the fit)
  fit_ctx <- NULL
  spacing <- NULL
  # (the least panel length (mm) the candidates that fit without their
  # own layout are known to have, by their breaks)
  lows <- new.env(parent = emptyenv())
  fit <- function(breaks, labels, domain) {
    if (is.null(fit_ctx)) {
      fit_ctx <<- list(if (is.function(ctx)) ctx() else ctx)
      spacing <<- .axis_fit_pair_spacing(spec, rt, aes, horiz, rot, g)
    }
    fits_at <- function(len_mm) {
      .labels_fit(
        breaks,
        labels,
        domain,
        len_mm,
        el,
        rot,
        horiz,
        n_dodge,
        sizes
      )
    }
    len_of <- function(...) {
      .axis_fit_panel_mm(spec, rt, horiz, fit_ctx[[1]], domain, ...) +
        shift[[if (horiz) 1L else 2L]]
    }
    # (the drawer's own test of the end pair, on a panel `len_mm` long: the
    # labels it keeps, or NULL for all)
    pair_keep <- function(len_mm) {
      if (is.na(spacing)) {
        return(NULL)
      }
      sc <- list(breaks = breaks, labels = labels, domain = domain)
      axis <- if (horiz) "x" else "y"
      half <- c(spacing, spacing) / 2
      .axis_end_pair(NULL, sc, el, rot, len_mm, axis, len_mm, half)
    }
    pair_clear <- function(len_mm) is.null(pair_keep(len_mm))
    # (fits but for the end pair: the labels drawn of it on a panel
    # `len_mm` long)
    within <- function(len_mm) {
      structure(FALSE, within = TRUE, drawn = sum(pair_keep(len_mm)))
    }
    # Each candidate's own end labels take the room they will beside the
    # panel. A candidate that does not fit the panel laid out with a short
    # stand-in label does not fit its own, which its end labels' spacer and
    # its label row only shorten.
    stand_in <- len_of()
    if (!fits_at(stand_in)) {
      return(FALSE)
    }
    # Nor is one laid out again that fits with the whole width of its end
    # labels off the panel, more than their spacer takes: unturned
    # single-line labels across a panel of free shape that fit change no
    # other track. The end pair only reaches further past a shorter panel,
    # so one clear on that bound is clear on the panel, and one that
    # collides on the stand-in's collides on it.
    if (plain && length(labels) && !any(grepl("\n", labels))) {
      ends <- .axis_label_extents(
        as.character(labels[c(1L, length(labels))]),
        el,
        rot,
        "x"
      )
      if (!is.null(ends) && fits_at(stand_in - sum(ends))) {
        if (pair_clear(stand_in - sum(ends))) {
          lows[[paste(as.numeric(breaks), collapse = " ")]] <- stand_in -
            sum(ends)
          return(TRUE)
        }
        if (!pair_clear(stand_in)) {
          return(within(stand_in))
        }
      }
    }
    len <- len_of(breaks, labels)
    if (!fits_at(len)) {
      return(FALSE)
    }
    if (pair_clear(len)) TRUE else within(len)
  }
  # (with the context the fit already built, when it ran)
  attr(fit, "shifted") <- function(d) {
    .axis_label_fit(spec, aes, fit_ctx[[1]] %||% ctx, shift + d, sizes)
  }
  # (the panel length (mm) the fit gives candidate `breaks` / `labels`
  # over `domain`, and the panel side it runs along, 1 for the width)
  attr(fit, "panel_mm") <- function(breaks, labels, domain) {
    .axis_fit_panel_mm(
      spec,
      rt,
      horiz,
      (fit_ctx[[1]] %||% (if (is.function(ctx)) ctx() else ctx)),
      domain,
      breaks,
      labels
    ) +
      shift[[if (horiz) 1L else 2L]]
  }
  attr(fit, "side") <- if (horiz) 1L else 2L
  # (a lower bound on that length for candidate `breaks`, NA where the fit
  # measured none without laying the panel out)
  attr(fit, "panel_low") <- function(breaks) {
    lows[[paste(as.numeric(breaks), collapse = " ")]] %||% NA_real_
  }
  fit
}

# Keep, in the plot context's fit record, the date breaks `auto` picked for
# position aesthetic `aes` by fit `fit` (`.axis_label_fit()`) over `domain`
# and how to pick them again with every panel length `d` mm (w / h)
# longer: `again(d)` calls `.pretty_time_breaks()` through `pick(fit)`
# with the shifted fit. `panel()` is the panel length (mm) the fit gave
# the breaks it picked, along panel side `side` (1 the width, 2 the
# height). A composition reads it to tell whether a cell fitted to one box
# picks other breaks on another (`.comp_fit_terms()`), or on the panel it
# is drawn on (`.comp_solve_refit()`).
.fit_record <- function(aes, auto, fit, pick, domain = NULL) {
  rec <- .ctx_plot()$fit_read
  shifted <- attr(fit, "shifted")
  if (is.null(rec) || is.null(shifted)) {
    return(invisible())
  }
  picks <- rec$picks %||% list()
  panel_mm <- attr(fit, "panel_mm")
  panel_low <- attr(fit, "panel_low")
  picks[[aes]] <- list(
    breaks = auto$breaks,
    labels = auto$labels,
    again = function(d) pick(shifted(d)),
    side = attr(fit, "side"),
    panel = if (is.function(panel_mm)) {
      function() panel_mm(as.numeric(auto$breaks), auto$labels, domain)
    },
    panel_low = if (is.function(panel_low)) {
      function() panel_low(as.numeric(auto$breaks))
    }
  )
  rec$picks <- picks
  invisible()
}

# The panel spacing (mm) across which the last tick label of one panel
# meets the first of the next along the fitted axis of plot `spec` (theme
# `rt`, position aesthetic `aes`, drawn along the horizontal when `horiz`,
# at `rot` degrees under axis guide `g`), as the drawer pairs them
# (`.panel_keeps()`): a shared scale over more than one panel column (x) or
# row (y), with nothing drawn between the panels, of unturned and
# unstaggered labels. NA where no labels are paired so.
.axis_fit_pair_spacing <- function(spec, rt, aes, horiz, rot, g) {
  fa <- .ctx_plot()$layout$facet %||% .facet_assign(spec)
  free <- function(a) identical(.resolve_for(spec, a), "independent")
  wrap <- identical(fa$type, "wrap")
  paired <- if (horiz) {
    fa$C > 1L && !(wrap && free("y")) && !free("x")
  } else {
    fa$R > 1L && !wrap && !free("y")
  }
  if (
    !paired ||
      !isTRUE(rot == 0) ||
      (g$n.dodge %||% 1L) > 1L ||
      !is.null(g$angle)
  ) {
    return(NA_real_)
  }
  sp <- rt[[if (horiz) "panel.spacing.x" else "panel.spacing.y"]] %||%
    rt[["panel.spacing"]] %||%
    0
  as.numeric(sp)
}

# Do tick `labels` at `breaks` (on an axis spanning `domain` over `len_mm`)
# clear each other? Each label is measured on its own, and each pair of
# neighbours in one dodge row (`n_dodge` breaks apart) needs the clearance of
# their mean width -- half of each label reaches towards the other -- so a
# narrow label beside a wide one is not judged by the widest label of the
# axis.
.labels_fit <- function(
  breaks,
  labels,
  domain,
  len_mm,
  el,
  rot,
  horiz,
  n_dodge = 1L,
  sizes = NULL
) {
  n <- length(breaks)
  if (n - n_dodge < 1L) {
    return(TRUE)
  }
  o <- order(breaks)
  breaks <- breaks[o]
  labels <- labels[o]
  wh <- vapply(
    labels,
    function(l) {
      key <- as.character(l)
      if (!is.null(sizes) && !is.null(sizes[[key]])) {
        return(sizes[[key]])
      }
      tg <- .el_txt(l, el, features = .TNUM)
      out <- c(
        vellum::vl_convert(vellum::vl_grob_width(tg), "mm"),
        vellum::vl_convert(vellum::vl_grob_height(tg), "mm")
      )
      if (!is.null(sizes)) {
        sizes[[key]] <- out
      }
      out
    },
    numeric(2),
    USE.NAMES = FALSE
  )
  i <- seq_len(n - n_dodge)
  j <- i + n_dodge
  step <- (breaks[j] - breaks[i]) / abs(diff(domain)) * len_mm
  need <- vapply(
    seq_along(i),
    function(k) {
      .label_clearance_mm(
        (wh[1L, i[k]] + wh[1L, j[k]]) / 2,
        max(wh[2L, i[k]], wh[2L, j[k]]),
        rot,
        horiz
      )
    },
    numeric(1)
  )
  all(step >= need)
}

# The spacing along an axis two neighbouring tick labels (each `w` x `h` mm
# unrotated, drawn at `rot` degrees) need so they do not touch, with
# `.LABEL_GAP_MM` clear between them. Two equal rectangles rotated alike and
# offset by `d` along the axis are apart when `d` covers either their length
# along the text direction or their height across it -- so labels at 45 degrees
# pack as densely as their line height allows, not their width. Horizontal
# text on a horizontal axis needs `w` plus the gap, as before.
.label_clearance_mm <- function(w, h, rot, horiz) {
  th <- rot * pi / 180
  along <- abs(if (horiz) cos(th) else sin(th)) # text direction . axis
  across <- abs(if (horiz) sin(th) else cos(th)) # text normal . axis
  need <- function(size, f) if (f > 1e-6) (size + .LABEL_GAP_MM) / f else Inf
  min(need(w, along), need(h, across))
}

# The box (inches, w / h) the date-break fit lays the plot being built out
# on: its plot context's fit box (a composition cell's box less the
# figure's bands and collected legend), else its page, else its own size.
# A plot drawn on a page of its own size is drawn on whole pixels
# (`.px_page()`), so its fit takes the page as rounded.
.fit_page <- function(spec) {
  lay <- .ctx_plot()$layout
  if (.known_page(lay$fit$page)) {
    return(lay$fit$page)
  }
  own <- c(spec@width, spec@height)
  page <- if (.known_page(lay$page)) lay$page else own
  if (isTRUE(all.equal(unname(page), own))) {
    page[] <- .px_page(own, spec@dpi)
  }
  page
}

# A page `page` (inches, w / h) as the renderer draws it at `dpi`: each side
# a whole number of pixels, rounded half away from zero, at least one.
.px_page <- function(page, dpi) {
  pmax(floor(page * dpi + 0.5), 1) / dpi
}

# The context the date-break fit (`.axis_label_fit()`) estimates the panel
# from: the legends (`guides`), built from the trained legend scales as the
# layout places them, and each position axis trained so far (`vertical`,
# `horizontal`): its labels at their breaks, name, guide and range (the
# vertical axis's label gutter narrows the panels, a row of turned x labels
# shortens them, and the two ranges shape a `coord_fixed()` panel). `scales` holds the trained legend
# scales, and the vertical position scale when it is trained; `titles` the
# axis titles.
.axis_fit_ctx <- function(spec, scales, titles, flip = FALSE) {
  rt <- .resolve_theme(.theme_of(spec))
  guides <- tryCatch(.legend_guides(scales), error = function(e) list())
  # (the guides a composition collects from the plot take no room beside
  # its panels)
  collected <- .ctx_plot()$layout$fit$collected
  if (length(collected)) {
    guides <- Filter(function(g) !.guide_key(g) %in% collected, guides)
  }
  va <- if (flip) "x" else "y"
  ha <- if (flip) "y" else "x"
  trained <- function(sc, el) {
    list(
      name = sc$name,
      domain = sc$domain,
      breaks = suppressWarnings(as.numeric(sc$breaks)),
      labels = as.character(sc$labels),
      rot = .axis_rot(sc, el),
      n_dodge = .axis_guide_of(sc)$n.dodge %||% 1L,
      shows_labels = .axis_shows_labels(sc)
    )
  }
  vsc <- scales[[va]]
  hsc <- scales[[ha]]
  list(
    guides = guides,
    vertical = if (is.null(vsc)) {
      list(name = titles$title[[va]])
    } else {
      trained(vsc, rt[["axis.text.y"]])
    },
    horizontal = if (!is.null(hsc)) trained(hsc, rt[["axis.text.x"]]),
    horizontal_name = titles$title[[ha]]
  )
}

.train_position_continuous <- function(
  aesthetic,
  raw,
  scalespec,
  name,
  include_zero,
  lim = NULL,
  fit = NULL,
  pad_ends = c(TRUE, TRUE),
  pad_trans = NULL
) {
  .check_time_trans(raw, scalespec, aesthetic)
  is_time <- inherits(raw, c("Date", "POSIXct", "hms")) ||
    (!is.null(scalespec) && scalespec@type %in% c("date", "datetime", "time"))
  # A limits function maps the range trained without it, after the stat:
  # ggplot2's second call, which sets the axis.
  if (!is.null(scalespec) && is.function(scalespec@domain)) {
    fun <- scalespec@domain
    scalespec@domain <- NULL
    rng <- .train_position_continuous(
      aesthetic,
      raw,
      scalespec,
      name,
      include_zero,
      lim,
      fit
    )$data_range
    scalespec@domain <- .limits_from_function(fun, rng, aesthetic, scalespec)
  }
  # `lim` is the coord's zoom (`coord_cartesian(xlim =)`): it sets the window
  # but censors nothing. Only the scale's own limits pass through its `oob`.
  scale_lim <- if (!is.null(scalespec)) scalespec@domain else NULL
  user_lim <- lim %||% scale_lim
  tr <- if (is_time) NULL else .resolve_trans(scalespec)

  # The data range. Explicit user limits are taken verbatim (so a descending
  # `c(hi, lo)` reverses the axis) and short-circuit the data scan entirely --
  # important for very large layers (e.g. datashade), where materialising and
  # filtering the full coordinate vector would cost gigabytes. Otherwise derive
  # the range with an allocation-free single pass: `range(finite = TRUE)` drops
  # NA/Inf without building a filtered copy. Only when the transform cannot
  # represent the endpoints (e.g. non-positive values on a log/sqrt scale) do we
  # pay for a filtered pass to exclude the values it can't map (ggplot2 does the
  # same -- the mark is still drawn, clipped; only the trained range excludes them).
  rng <- if (!is.null(user_lim)) {
    .fill_limits(user_lim, raw, tr)
  } else if (is_time) {
    suppressWarnings(range(as.numeric(raw), finite = TRUE))
  } else {
    num <- as.numeric(raw)
    r <- suppressWarnings(range(num, finite = TRUE))
    # (a log or sqrt transform of a value it cannot map warns "NaNs
    # produced"; the value is dropped here, and the marks report it)
    if (
      all(is.finite(r)) && !all(is.finite(suppressWarnings(tr$transform(r))))
    ) {
      tnum <- suppressWarnings(tr$transform(num))
      r <- suppressWarnings(range(num[is.finite(tnum)], finite = TRUE))
      if (!all(is.finite(r))) {
        .abort_trans_overflow(aesthetic, num, tnum, tr)
      }
    }
    r
  }
  # Force a zero baseline for bars/areas, but only when the transform keeps it
  # finite (a log/sqrt scale cannot include 0) and the user has not set explicit
  # limits: `range(c(rng, 0))` sorts ascending, so zero-forcing an explicit
  # descending `c(hi, lo)` would silently un-reverse the axis and override the
  # user's chosen bound. Explicit limits are taken verbatim.
  if (include_zero && is.null(user_lim) && all(is.finite(rng))) {
    cand <- range(c(rng, 0))
    if (is_time || all(is.finite(tr$transform(cand)))) {
      rng <- cand
    }
  }
  # a single value (or none) trains a placeholder window around it
  degenerate <- !all(is.finite(rng)) || diff(rng) == 0
  if (degenerate) {
    rng <- .placeholder_range(rng, tr)
  }

  # The range the scale's `oob` acts on: its own limits, filled like `rng`.
  oob_rng <- if (is.null(scale_lim)) {
    NULL
  } else if (is.null(lim)) {
    rng
  } else {
    .fill_limits(scale_lim, raw, tr)
  }

  user_breaks <- if (!is.null(scalespec)) scalespec@breaks else NULL
  user_labels <- if (!is.null(scalespec)) scalespec@labels else NULL
  sec_spec <- .sec_axis_of(scalespec)
  sec_list <- NULL
  minor_breaks <- NULL

  if (is_time) {
    # Dates/times keep their dedicated pretty()/format() path, with optional
    # `date_breaks` (interval string) and `date_labels` (strftime format).
    dbreaks <- if (!is.null(scalespec)) scalespec@date_breaks else NULL
    dlabels <- if (!is.null(scalespec)) scalespec@date_labels else NULL
    is_classed <- inherits(raw, c("Date", "POSIXct"))
    # times of day break and label as clock times, whether an hms column or
    # seconds on scale_*_time()
    time_of_day <- .is_time_of_day(raw, scalespec)
    if (time_of_day) {
      raw <- .new_hms(as.numeric(raw))
    }
    tfun <- .oob_wrap(function(v) as.numeric(v), scalespec, oob_rng)
    domain <- .expand_domain_in(rng, scalespec, pad_trans)
    unpadded <- rng
    # Breaks span the expanded range, as ggplot2 computes them, so a break in
    # the padding beyond the data is drawn too. That range follows the
    # trained one, which honours explicit limits, not the raw data: a month
    # of data under 2019-2022 limits gets yearly ticks, not weekly ones
    # crammed into that month. An axis with no finite data and no limits has
    # nothing to tick (ggplot2 draws it bare); `rng` is then only a
    # placeholder window.
    brng <- range(.break_domain(domain, unpadded, pad_ends, degenerate))
    no_data <- is.null(user_lim) &&
      !any(is.finite(suppressWarnings(as.numeric(raw))))
    auto <- NULL
    fun_breaks <- is.function(user_breaks)
    user_breaks <- .breaks_from_function(
      user_breaks,
      .as_like_time(brng, raw),
      aesthetic
    )
    # A date or date-time axis takes its breaks as dates or date-times:
    # plain numbers from a breaks function would be labelled as numbers, so
    # they abort, as ggplot2's date transforms refuse them.
    if (
      fun_breaks &&
        is_classed &&
        length(user_breaks) &&
        !inherits(user_breaks, c("Date", "POSIXt"))
    ) {
      cls <- if (inherits(raw, "Date")) "Date" else "POSIXct"
      cli::cli_abort(
        c(
          "The {.arg breaks} function of the {.field {aesthetic}} scale must return {.cls {cls}} values.",
          i = "It returned {.obj_type_friendly {user_breaks}}."
        ),
        call = NULL
      )
    }
    braw <- if (!is.null(user_breaks)) {
      user_breaks
    } else if (no_data) {
      .as_like_time(numeric(0), raw)
    } else if (!is.null(dbreaks) && is_classed) {
      .width_breaks(dbreaks, .as_like_time(brng, raw), "date_breaks", aesthetic)
    } else if (!is.null(dbreaks) && time_of_day) {
      # an interval ("90 min", "4 hours") steps times of day from midnight,
      # as ggplot2's scale_x_time() does
      .new_hms(as.numeric(
        .width_breaks(dbreaks, .new_hms(brng), "date_breaks", aesthetic),
        units = "secs"
      ))
    } else {
      auto <- .pretty_time_breaks(brng, raw, domain, dlabels, fit)
      if (!is.null(fit)) {
        .fit_record(
          aesthetic,
          auto,
          fit,
          function(f) {
            .pretty_time_breaks(brng, raw, domain, dlabels, f)
          },
          domain = domain
        )
      }
      auto$breaks
    }
    keep <- .in_range_tol(as.numeric(braw), brng)
    if (is.function(user_labels)) {
      # A labelling function sees the in-range breaks only.
      braw <- braw[keep]
      lab <- .match_labels(user_labels, braw, aesthetic)
    } else {
      lab <- .match_labels(user_labels, braw, aesthetic) %||% auto$labels
      braw <- braw[keep]
      if (!is.null(lab)) {
        lab <- lab[keep]
      }
    }
    breaks <- as.numeric(braw)
    if (time_of_day) {
      braw <- .new_hms(breaks)
    }
    labels <- lab %||%
      (if (!is.null(dlabels) && inherits(braw, c("Date", "POSIXct", "hms"))) {
        .format_time(braw, dlabels)
      } else {
        .format_time(braw)
      })
    dminor <- if (!is.null(scalespec)) scalespec@date_minor_breaks
    if (!is.null(dminor) && !no_data && (is_classed || time_of_day)) {
      minor_breaks <- .time_minor_breaks(
        dminor,
        domain,
        raw,
        .drawn_majors(breaks, scalespec),
        aesthetic
      )
    } else if (!is.null(scalespec) && !is.null(scalespec@minor_breaks)) {
      minor_breaks <- .user_minor_breaks(
        scalespec@minor_breaks,
        brng,
        .drawn_majors(breaks, scalespec),
        to_data = function(x) .as_like_time(x, raw),
        to_native = as.numeric
      )
    }
    # `type` stays "continuous" so downstream (guides/coord) reads it as is; the
    # date/datetime nature is reported separately via `time_unit` (below), which a
    # host uses to interpret the numeric values (Date -> days, POSIXct -> seconds
    # since 1970). `transform` is identity (values are `as.numeric()` epochs).
    type <- "continuous"
    trans_name <- "identity"
    time_unit <- if (
      inherits(raw, c("POSIXct", "hms")) ||
        (!is.null(scalespec) && scalespec@type %in% c("datetime", "time"))
    ) {
      "second"
    } else {
      "day"
    }
  } else {
    trans_name <- .trans_name(scalespec)
    time_unit <- NULL
    # A value the transform cannot map (< 0 on a sqrt or log axis) maps to
    # NaN without base R's "NaNs produced": the compile's own "Removed n
    # rows" warning reports the row.
    tfun <- .oob_wrap(
      function(v) suppressWarnings(tr$transform(as.numeric(v))),
      scalespec,
      oob_rng
    )
    # An unmappable range (all-zero data on a log axis) aborts below, without
    # base R's "NaNs produced" beside the error.
    tdom <- suppressWarnings(tr$transform(rng))
    if (!all(is.finite(tdom))) {
      cli::cli_abort(c(
        "The {.field {aesthetic}} data range falls outside the scale transform's domain.",
        i = "Range {.val {rng}} is not valid for this transform (e.g. a log scale needs positive values)."
      ))
    }
    # A decreasing transform (reciprocal) maps the range high-to-low; as in
    # ggplot2 its axis still runs low-to-high in transformed space, so sort
    # it. Only a descending `rng` (limits given high-to-low) reverses the
    # axis, for every transform.
    tdom <- sort(tdom, decreasing = rng[1] > rng[2])
    domain <- .expand_domain_in(tdom, scalespec, pad_trans)
    unpadded <- tdom
    # A reverse transform flips the axis direction by decreasing the domain.
    if (isTRUE(tr$flip)) {
      domain <- rev(domain)
      unpadded <- rev(unpadded)
    }
    # Breaks span the expanded range, as ggplot2 computes them, so a break in
    # the padding beyond the data is drawn too (as on a date axis), unless
    # the axis keeps them to the data at an end (`pad_ends`).
    bdom <- .break_domain(domain, unpadded, pad_ends, degenerate)
    brng <- .break_range(bdom, rng, tr, squish = TRUE)
    user_breaks <- .breaks_from_function(user_breaks, brng, aesthetic)
    braw <- if (!is.null(user_breaks)) {
      as.numeric(user_breaks)
    } else {
      tr$breaks(brng)
    }
    fb <- .filter_match_labels(braw, user_labels, brng, aesthetic, tr$transform)
    braw <- fb$breaks
    lab <- fb$labels
    breaks <- tr$transform(braw)
    labels <- lab %||% tr$format(braw)
    if (!is.null(scalespec) && !is.null(scalespec@minor_breaks)) {
      minor_breaks <- .user_minor_breaks(
        scalespec@minor_breaks,
        brng,
        .drawn_majors(breaks, scalespec),
        to_data = tr$inverse,
        to_native = function(x) suppressWarnings(tr$transform(as.numeric(x)))
      )
    }
    type <- if (!is.null(scalespec) && identical(scalespec@type, "log10")) {
      "log10"
    } else {
      "continuous"
    }
    if (!is.null(sec_spec)) {
      sec_list <- .train_sec_axis(
        sec_spec,
        tfun,
        rng,
        breaks,
        labels,
        domain,
        aesthetic,
        tr,
        break_domain = bdom
      )
      if (!is.null(sec_list)) {
        sec_list <- .attach_sec_guide(sec_list, sec_spec, scalespec)
        if (!is.null(sec_list$axis_guide$logticks)) {
          sec_list$log_map <- .sec_log_map(sec_spec, domain, tr)
        }
      }
    }
  }

  out <- trained_scale(
    aesthetic,
    type,
    map = tfun,
    name = name,
    discrete = FALSE,
    band_width = NULL,
    data_range = rng,
    domain = domain,
    breaks = breaks,
    labels = labels,
    sec = sec_list,
    transform = trans_name,
    time_unit = time_unit,
    # The domain without the default padding, which coord_polar() drops
    # (`.polar_unpad()`); NULL when the scale sets its own `expand` or the
    # data is a single value, whose placeholder window has nothing to span.
    unpadded = if (
      !degenerate && (is.null(scalespec) || is.null(scalespec@expand))
    ) {
      unpadded
    },
    # without any padding, the scale's own `expand` too, which
    # coord_radial(expand = FALSE) drops
    bare = if (!degenerate) unpadded
  )
  if (!is.null(minor_breaks)) {
    # with the interval that stepped them, so a host that re-ticks a zoomed
    # axis (vellumwidget) steps its minor gridlines by it too
    out <- .scale_set(
      out,
      minor_breaks = minor_breaks,
      minor_interval = scalespec@date_minor_breaks
    )
  }
  out
}

# The major breaks an axis draws, which its minor breaks give way to: none
# when `breaks = NULL` hides them, so a minor break where a default major
# would sit stays, as ggplot2's grid keeps it.
.drawn_majors <- function(breaks, scalespec) {
  hidden <- .breaks_hidden(scalespec) ||
    (!is.null(scalespec) && isTRUE(scalespec@breaks_hidden))
  if (hidden) numeric(0) else breaks
}

# A scale's `breaks` given as a function (`scales::breaks_width(2)`, or any
# function of the limits) as the breaks it returns for `limits`, the scale's
# limits in data units (an axis's padding included), as ggplot2 calls it;
# any other `breaks` as given. A result that is not numbers, dates or times
# aborts naming the scale, rather than failing later in a coercion.
.breaks_from_function <- function(breaks, limits, aesthetic) {
  if (!is.function(breaks)) {
    return(breaks)
  }
  out <- breaks(limits)
  if (is.null(out)) {
    return(limits[0])
  }
  if (!is.numeric(out) && !inherits(out, c("Date", "POSIXt", "difftime"))) {
    cli::cli_abort(
      c(
        "The {.arg breaks} function of the {.field {aesthetic}} scale must return numbers, dates or times.",
        i = "It returned {.obj_type_friendly {out}}."
      ),
      call = NULL
    )
  }
  if (inherits(out, "POSIXlt")) {
    out <- as.POSIXct(out)
  }
  out
}

# The minor breaks (native) a scale's `minor_breaks` asks for, as ggplot2
# computes them: none for FALSE (`minor_breaks = NULL`); for a vector, those
# values; for a function, what it returns given the axis limits `lims` in
# data units (padding included), and the breaks too when it takes two
# arguments. `to_data` maps native values to data, `to_native` back. A minor
# break outside `lims` or on a break is dropped, as ggplot2's grid drops it.
.user_minor_breaks <- function(mb, lims, breaks, to_data, to_native) {
  if (isFALSE(mb)) {
    return(numeric(0))
  }
  if (is.function(mb)) {
    dl <- to_data(to_native(lims))
    mb <- if (length(rlang::fn_fmls_names(mb)) == 1L) {
      mb(dl)
    } else {
      mb(dl, to_data(breaks))
    }
  }
  out <- to_native(mb)
  out <- out[is.finite(out)]
  nl <- sort(to_native(lims))
  out <- out[.in_range_tol(out, nl)]
  unique(out[!out %in% breaks])
}

# The most breaks a `date_breaks` or `date_minor_breaks` interval gives an
# axis or legend. Every tick label is shaped and measured for the layout, so
# an interval far finer than the range ("1 sec" over three days, 259,201
# breaks) would keep the render busy for many minutes on labels that overlap
# into a solid bar. Past this count every k-th break is kept instead, with a
# warning; an ordinary axis has a few dozen breaks and is not touched.
.MAX_TIME_BREAKS <- 1000L

# The breaks the interval `width` (argument `arg` of the scale for `aes`)
# steps over the range `r` (dates, date-times or times of day), as
# `scales::breaks_width()` gives them, kept to every k-th break when there
# are more than `.MAX_TIME_BREAKS`. An interval of a fixed length (seconds
# to weeks) is counted from its first and last break before any is built,
# and only the kept ones are: building every second of three days takes
# seconds of its own. A month or year interval is built and then thinned.
.width_breaks <- function(width, r, arg, aes = NULL) {
  by_width <- scales::breaks_width(width)
  step <- .fixed_time_step(width, r)
  b <- NULL
  if (!is.null(step)) {
    # `breaks_width()` steps from the first break `lo` up to the end it
    # rounds the range's top to, one step past it rounded down. That end
    # need not lie on `lo`'s grid (a three-week step rounds each end to its
    # own week), so the count is the steps from `lo` that reach it.
    lo <- by_width(c(r[1], r[1]))[1]
    end <- if (inherits(r, "difftime")) {
      hi <- by_width(c(r[2], r[2]))
      hi[length(hi)]
    } else {
      by_width(rep(r[2] + step, 2L))[1]
    }
    n <- floor((as.numeric(end) - as.numeric(lo)) / step + 1e-9) + 1
    if (is.finite(n) && n > .MAX_TIME_BREAKS) {
      k <- ceiling(n / .MAX_TIME_BREAKS)
      b <- lo + seq(0, n - 1, by = k) * step
    }
  }
  if (is.null(b)) {
    b <- by_width(r)
    n <- length(b)
    if (n <= .MAX_TIME_BREAKS) {
      return(b)
    }
    k <- ceiling(n / .MAX_TIME_BREAKS)
    b <- b[seq(1L, n, by = k)]
  }
  kept <- sum(.in_range_tol(as.numeric(b), as.numeric(r)))
  .note_time_cap(
    c(
      "{.arg {arg}} = {.val {width}} gives {format(n, big.mark = ',')} breaks{if (!is.null(aes)) paste0(' on the ', aes, ' scale')}; keeping one in every {k} ({kept}).",
      i = "Give a wider interval for fewer breaks."
    ),
    aes,
    rlang::current_env()
  )
  b
}

# The length of one step of the interval `width` in the units of `r` (days
# for dates, seconds otherwise) when every step is the same length, as
# `scales::breaks_width()` steps it: seconds to weeks, and for a time of day
# every unit (a month counts 31 days there). NULL for a calendar month or
# year, or an interval it does not read.
.fixed_time_step <- function(width, r) {
  if (!rlang::is_string(width)) {
    return(NULL)
  }
  parts <- strsplit(width, " ", fixed = TRUE)[[1]]
  mult <- if (length(parts) == 1L) {
    1
  } else {
    suppressWarnings(as.numeric(parts[[1]]))
  }
  unit <- sub("s$", "", parts[[length(parts)]])
  secs <- c(sec = 1, min = 60, hour = 3600, day = 86400, week = 604800)
  if (!isTRUE(is.finite(mult) && mult > 0)) {
    return(NULL)
  }
  if (inherits(r, "difftime")) {
    all <- c(secs, month = 31 * 86400, year = 365 * 86400)
    if (!unit %in% names(all) || !identical(units(r), "secs")) {
      return(NULL)
    }
    return(mult * all[[unit]])
  }
  if (inherits(r, "Date")) {
    days <- c(day = 1, week = 7)
    return(if (unit %in% names(days)) mult * days[[unit]])
  }
  if (inherits(r, "POSIXct") && unit %in% names(secs)) {
    return(mult * secs[[unit]])
  }
  NULL
}

# Report that an interval's breaks were thinned (`msg`, a cli message
# evaluated in `env`). In a compile the report waits in the compile's
# collector until the plot is drawn (`.overrun_flush()`), so an axis that is
# trained more than once, or a pooled scale no panel draws, does not repeat
# it; outside one it warns at once.
.note_time_cap <- function(msg, aes, env) {
  coll <- .ctx_compile()$overrun
  if (is.null(coll)) {
    cli::cli_warn(msg, .envir = env)
    return(invisible())
  }
  text <- cli::format_inline(msg[[1]], .envir = env)
  coll$caps <- c(coll$caps, list(list(aes = aes %||% "", text = text)))
  invisible()
}

# The number of thinned-break reports `.note_time_cap()` holds, to mark
# where a training starts; `.drop_time_caps()` forgets those made after it
# (for `aes` only, if given) when that training is not drawn.
.time_caps_mark <- function() {
  length(.ctx_compile()$overrun$caps)
}
.drop_time_caps <- function(from, aes = NULL) {
  coll <- .ctx_compile()$overrun
  n <- length(coll$caps)
  if (is.null(coll) || n <= from) {
    return(invisible())
  }
  later <- seq_len(n) > from
  hit <- vapply(coll$caps, function(e) is.null(aes) || e$aes %in% aes, NA)
  coll$caps <- coll$caps[!(later & hit)]
  invisible()
}

# One warning for each distinct thinned-break report a compile (or an
# animation's compiles) collected.
.flush_time_caps <- function(coll) {
  for (text in unique(vapply(coll$caps, `[[`, "", "text"))) {
    cli::cli_warn(c(
      "{text}",
      i = "Give a wider interval for fewer breaks."
    ))
  }
  coll$caps <- list()
  invisible()
}

# The minor breaks of a date or time axis stepped by its `date_minor_breaks`
# interval `width` over the expanded range `domain`, as ggplot2's, in native
# units (days or seconds). A minor break at a major one (`breaks`) is left
# out: the major gridline covers it.
.time_minor_breaks <- function(width, domain, raw, breaks, aes = NULL) {
  rng <- range(domain)
  m <- if (inherits(raw, c("Date", "POSIXct"))) {
    as.numeric(.width_breaks(
      width,
      .as_like_time(rng, raw),
      "date_minor_breaks",
      aes
    ))
  } else {
    as.numeric(
      .width_breaks(width, .new_hms(rng), "date_minor_breaks", aes),
      units = "secs"
    )
  }
  m <- m[.in_range_tol(m, rng)]
  tol <- 1e-9 * diff(rng)
  m[!vapply(m, function(v) any(abs(v - breaks) <= tol), logical(1))]
}

# A position whose every finite value the transform sends to infinity, not
# because it lies outside the transform's domain (0 on a log axis maps to
# -Inf and back to 0) but because the result is too large for a number
# (`exp(800)` overflows): say so, rather than abort on a nonsense range.
# Returns invisibly when no value overflows, leaving the caller's
# domain handling to report the rest.
.abort_trans_overflow <- function(aesthetic, num, tnum, tr) {
  fin <- is.finite(num) & is.infinite(tnum)
  back <- suppressWarnings(tr$inverse(tnum[fin]))
  over <- num[fin][!is.finite(back) | abs(back - num[fin]) > 1e-8]
  if (!length(over)) {
    return(invisible())
  }
  over <- sort(unique(over))
  shown <- format(utils::head(over, 3L), trim = TRUE)
  rest <- length(over) - length(shown)
  # "800", "800 and 900", "800, 900 and 1000", "800, 900, 1000 and 2 more"
  what <- if (rest > 0L) {
    paste(paste(shown, collapse = ", "), "and", rest, "more")
  } else if (length(shown) > 1L) {
    paste(
      paste(utils::head(shown, -1L), collapse = ", "),
      "and",
      shown[length(shown)]
    )
  } else {
    shown
  }
  cli::cli_abort(
    c(
      "The {.field {aesthetic}} values overflow the scale transform.",
      x = "{what} {cli::qty(length(over))}map{?s/} to infinity, too large to draw.",
      i = "Use a transform that keeps the values finite, or rescale them."
    ),
    call = NULL
  )
}

# The window of an axis with no data range to train (no finite value, or a
# single one): one unit around the value, or around 0. It is built in the
# transform's space (`tr`; NULL for a date or time axis), so a log axis with
# no positive value, or one value below 0.5, gets a valid window instead of
# aborting. A transform whose domain ends at the value (0 on a sqrt
# axis) gets the unit on its valid side.
.placeholder_range <- function(rng, tr = NULL) {
  if (is.null(tr)) {
    centre <- if (all(is.finite(rng))) rng[1] else 0
    return(centre + c(-0.5, 0.5))
  }
  tc <- if (all(is.finite(rng))) {
    suppressWarnings(tr$transform(rng[1]))
  } else {
    NA_real_
  }
  if (!isTRUE(is.finite(tc))) {
    tc <- 0
  }
  round_trips <- function(t) {
    d <- suppressWarnings(tr$inverse(t))
    back <- suppressWarnings(tr$transform(d))
    all(is.finite(d)) &&
      all(is.finite(back)) &&
      isTRUE(all.equal(back, t)) &&
      d[1] != d[2]
  }
  # A transformed value too large for a unit window to change it (`exp(700)`
  # is about 1e304) gets one relative to its size instead, so its axis has
  # a range and distinct breaks rather than five ticks at the one value.
  # Near the largest number (`exp(709.5)`) only a window below the value
  # stays finite. With no value (`tc = 0`), a window on the positive side
  # suits a transform whose inverse needs positive values (exp).
  for (off in list(
    c(-0.5, 0.5),
    c(0, 1),
    c(-1, 0),
    c(-0.5, 0.5) * abs(tc),
    c(-0.5, 0) * abs(tc),
    c(0.5, 1.5)
  )) {
    if (round_trips(tc + off)) {
      return(tr$inverse(tc + off))
    }
  }
  # no window round-trips: the plain one, mapped back to data units
  suppressWarnings(tr$inverse(tc + c(-0.5, 0.5)))
}

# A discrete (band) position scale: levels map to integer positions 1..k, each
# occupying a unit-width band; the domain pads half a band each side. A user
# `limits` (in `scalespec@domain`) sets/reorders/subsets the levels. Missing
# values get a trailing "NA" band (ggplot2's `na.translate = TRUE`) unless the
# user set the limits, which then decide exactly what is shown.
#
# `lim` (coord_cartesian(xlim =) and friends) zooms the view as on a continuous
# axis: it is in the axis's native positions (level i sits at i), as in ggplot2,
# and pads half a band each side. Levels stay; ticks outside the view drop.
.train_position_discrete <- function(
  aesthetic,
  values,
  scalespec,
  name,
  lim = NULL,
  include_zero = FALSE
) {
  # Plain numbers among categories are band positions, not levels: the scale
  # maps them as they are, and they widen the axis to reach them (not half a
  # band past them), as ggplot2's continuous range of a discrete scale does.
  positions <- NULL
  if (.categories_with_numbers(values)) {
    missing <- vapply(values, .missing_only, logical(1))
    num <- vapply(values, .is_plain_number, logical(1)) & !missing
    positions <- unlist(lapply(values[num], as.numeric), use.names = FALSE)
    positions <- positions[is.finite(positions)]
    values <- values[!num & !missing]
  }
  # A function as `limits` (`limits = rev`) takes the trained levels and
  # returns the ones to show, as in ggplot2: the levels are trained as without
  # limits (dropping unused ones), then passed through it.
  limits_fun <- if (!is.null(scalespec) && is.function(scalespec@domain)) {
    scalespec@domain
  }
  user_limits <- !is.null(scalespec) &&
    !is.null(scalespec@domain) &&
    is.null(limits_fun)
  levs <- if (user_limits) {
    as.character(scalespec@domain)
  } else {
    .cat_levels(values)
  }
  # scale_*_discrete(drop = TRUE), the default as in ggplot2: a factor level no
  # row uses gets no band. Explicit limits decide the levels themselves.
  drop <- is.null(scalespec) || !isFALSE(scalespec@drop)
  if (!user_limits && drop) {
    seen <- unique(as.character(unlist(
      lapply(values, as.character),
      use.names = FALSE
    )))
    levs <- levs[levs %in% seen]
  }
  if (!is.null(limits_fun)) {
    # ggplot2 trains the missing values as a last level, so the function sees
    # it and places it (`rev` puts the NA band first); the result then acts
    # as explicit limits.
    if (!anyNA(levs) && anyNA(unlist(values, use.names = FALSE))) {
      levs <- c(levs, NA_character_)
    }
    levs <- .discrete_limits_from_function(limits_fun, levs, aesthetic)
    user_limits <- TRUE
  }
  scalespec <- .with_discrete_breaks(scalespec, levs)
  na_pos <- NULL
  # an explicit NA factor level already places the missing values
  if (
    !user_limits && !anyNA(levs) && anyNA(unlist(values, use.names = FALSE))
  ) {
    levs <- c(levs, "NA")
    na_pos <- length(levs)
    # an NA break ticks that trailing "NA" level, as ggplot2 draws it
    scalespec <- .na_break_as_level(scalespec)
  }
  k <- length(levs)
  domain <- c(0.5, k + 0.5)
  # Bars measured in levels start at position 0, below the first level; as
  # in ggplot2 the axis reaches down to it.
  if (include_zero) {
    domain[1] <- 0
  }
  if (length(positions)) {
    domain <- range(domain, positions)
  }
  breaks <- seq_len(k)
  labels <- .discrete_axis_labels(levs, scalespec, aesthetic)
  # scale_*_discrete(breaks =): only these levels get a tick (in level order).
  ub <- if (!is.null(scalespec)) scalespec@breaks else NULL
  if (!is.null(ub)) {
    shown <- levs %in% as.character(ub)
    breaks <- breaks[shown]
    labels <- labels[shown]
  }
  if (!is.null(lim)) {
    lim <- as.numeric(lim)
    lim[is.na(lim)] <- c(1, k)[is.na(lim)]
    pad <- if (lim[1] > lim[2]) c(0.5, -0.5) else c(-0.5, 0.5)
    domain <- lim + pad
    shown <- breaks >= min(domain) & breaks <= max(domain)
    breaks <- breaks[shown]
    labels <- labels[shown]
  }
  trained_scale(
    aesthetic,
    "discrete",
    map = function(x) {
      if (!is.null(positions) && .is_plain_number(x)) {
        return(as.numeric(x))
      }
      i <- match(as.character(x), levs)
      if (!is.null(na_pos)) {
        i[is.na(x)] <- na_pos
      }
      i
    },
    name = name,
    discrete = TRUE,
    band_width = 1,
    data_range = c(1, k),
    domain = domain,
    breaks = breaks,
    labels = labels,
    levels = levs, # stays the data levels even if `labels` is relabelled later
    transform = "identity",
    time_unit = NULL
  )
}

# `scalespec` with an NA among its discrete `breaks` as "NA", the name of the
# trailing level that holds the missing values (`.train_position_discrete()`),
# its name (a label, `.discrete_axis_labels()`) kept.
.na_break_as_level <- function(scalespec) {
  ub <- if (!is.null(scalespec)) scalespec@breaks
  if (is.null(ub) || isFALSE(ub) || is.function(ub) || !anyNA(ub)) {
    return(scalespec)
  }
  nm <- names(ub)
  ub <- as.character(ub)
  ub[is.na(ub)] <- "NA"
  names(ub) <- nm
  scalespec@breaks <- ub
  scalespec
}

# The levels a discrete scale's `limits` function keeps of the trained levels
# `levs`: its result as text, or an error naming the scale when it returns
# something that cannot name levels.
.discrete_limits_from_function <- function(fun, levs, aesthetic) {
  out <- fun(levs)
  if (!is.null(out) && !is.atomic(out)) {
    cli::cli_abort(
      c(
        "The {.arg limits} function of the {aesthetic} scale must return a vector of levels.",
        i = "It returned {.obj_type_friendly {out}}."
      ),
      call = NULL
    )
  }
  unique(as.character(out))
}

# The tick labels of a discrete axis, one per level: the levels themselves, or
# scale_*_discrete(labels =) -- a function of the levels, a vector named by
# level (unnamed levels keep their own text), or an unnamed vector with one
# label per break (`breaks`, else per level).
.discrete_axis_labels <- function(levs, scalespec, aesthetic) {
  ul <- if (!is.null(scalespec)) scalespec@labels else NULL
  if (is.null(ul)) {
    return(.named_break_labels(levs, scalespec) %||% .na_level_text(levs))
  }
  if (is.function(ul)) {
    # levels from a numeric column reach the function as numbers, so
    # `scales::label_percent()` works as in ggplot2; the "NA" level keeps its
    # text
    if (isTRUE(attr(scalespec, "vp_numeric_levels"))) {
      num <- suppressWarnings(as.numeric(levs))
      ok <- !is.na(num)
      lab <- .label_values(.blank_na(ul(num[ok])))
      return(.splice_labels(levs, ok, lab))
    }
    return(.label_values(.blank_na(ul(levs))))
  }
  if (!is.null(names(ul))) {
    hit <- levs %in% names(ul)
    vals <- .label_values(ul)
    names(vals) <- names(ul)
    return(.splice_labels(levs, hit, unname(vals[levs[hit]])))
  }
  ub <- if (!is.null(scalespec)) scalespec@breaks else NULL
  if (is.null(ub)) {
    return(.splice_labels(
      levs,
      rep(TRUE, length(levs)),
      .match_labels(ul, levs, aesthetic)
    ))
  }
  # As in ggplot2, an unnamed vector pairs each label with its break in the
  # order the breaks are given, whatever the level order; a break that is not
  # a level (a breaks vector reused across subsets) is dropped with its label.
  ub <- as.character(ub)
  lab <- .match_labels(ul, ub, aesthetic)
  ticked <- levs %in% ub
  .splice_labels(levs, ticked, lab[match(levs[ticked], ub)])
}

# Named discrete `breaks` with no `labels` label the levels they tick by
# their names, as in ggplot2 (a break without a name gets an empty label);
# NULL when the breaks carry no names.
.named_break_labels <- function(levs, scalespec) {
  ub <- if (!is.null(scalespec)) scalespec@breaks
  if (is.null(names(ub)) || is.function(ub)) {
    return(NULL)
  }
  nm <- names(ub)
  nm[is.na(nm)] <- ""
  hit <- levs %in% as.character(ub)
  .splice_labels(
    .na_level_text(levs),
    hit,
    nm[match(levs[hit], as.character(ub))]
  )
}

# The levels with the labels `lab` put in place of those at `hit`; a list
# (rich labels) when `lab` is one.
.splice_labels <- function(levs, hit, lab) {
  if (is.list(lab)) {
    out <- as.list(levs)
    out[hit] <- lab
    return(.as_rich_list(out))
  }
  out <- levs
  out[hit] <- lab
  out
}

# The bin edges of a binned position scale `scalespec` over the values `raw`
# of `aesthetic` (`breaks`), with its explicit breaks (`user`, or NULL). The
# scale's trainer ticks at them, and a count on the binned axis
# (`.stat_count()`) counts each bin's rows, so both read the one set of edges.
.binned_position_breaks <- function(raw, scalespec, aesthetic) {
  v <- as.numeric(raw)
  v <- v[is.finite(v)]
  if (!length(v)) {
    cli::cli_abort(
      "A binned {.field {aesthetic}} scale needs at least one finite value."
    )
  }
  ub <- if (!is.null(scalespec)) {
    .breaks_from_function(scalespec@breaks, range(v), aesthetic)
  }
  brks <- if (!is.null(ub)) {
    # as ggplot2, the limits are range(data, breaks): explicit breaks are
    # all kept, and the data range frames those inside it
    ub <- sort(unique(as.numeric(ub)))
    lim <- range(c(v, ub))
    sort(unique(c(lim, ub)))
  } else {
    n <- if (!is.null(scalespec@n)) as.integer(scalespec@n) else 10L
    style <- if (!is.null(scalespec@style)) scalespec@style else "pretty"
    .binned_breaks(v, n, style)
  }
  if (length(brks) < 2L) {
    brks <- range(v) + c(-0.5, 0.5)
  }
  list(breaks = brks, user = ub)
}

# The centre of the bin (of edges `brks`) each value of `x` falls in; a
# value outside the edges takes the nearest bin, as the scale draws it. Bins
# are closed on the right, as ggplot2's binned position scale closes them, so
# a value on an inner edge goes in the lower bin (and the lowest edge in the
# first).
.binned_centres <- function(x, brks) {
  centers <- (brks[-length(brks)] + brks[-1L]) / 2
  i <- findInterval(
    as.numeric(x),
    brks,
    rightmost.closed = TRUE,
    left.open = TRUE,
    all.inside = TRUE
  )
  centers[i]
}

# A binned position scale: bin the continuous data, tick at bin boundaries, and
# map each datum to its bin centre. `band_width` (the bin width) lets mark_bar
# size bars to a bin; unequal bins use the median width. As in ggplot2, the
# outer edges of the bins are the scale's limits (the rounded edges of
# computed bins, or range(data, breaks) around explicit ones) and get no tick
# unless `show.limits = TRUE` or they are explicit breaks themselves.
.train_position_binned <- function(aesthetic, raw, scalespec, name) {
  bins <- .binned_position_breaks(raw, scalespec, aesthetic)
  brks <- bins$breaks
  ub <- bins$user
  lo <- min(brks)
  hi <- max(brks)
  widths <- diff(brks)
  bw <- if (isTRUE(all.equal(max(widths), min(widths)))) {
    widths[1]
  } else {
    stats::median(widths)
  }
  ticks <- brks
  if (!isTRUE(scalespec@show_limits) && length(brks) > 2L) {
    # an outer edge that is itself an explicit break keeps its tick
    ends <- c(1L, length(brks))
    drop <- ends[!brks[ends] %in% ub]
    if (length(drop)) {
      ticks <- brks[-drop]
    }
  }
  ulab <- if (!is.null(scalespec)) scalespec@labels else NULL
  labs <- .match_labels(ulab, ticks, aesthetic) %||% format(ticks, trim = TRUE)
  trained_scale(
    aesthetic,
    "binned",
    map = function(x) .binned_centres(x, brks),
    name = name,
    discrete = FALSE,
    band_width = bw,
    data_range = c(lo, hi),
    domain = .expand_domain(c(lo, hi), scalespec),
    breaks = ticks,
    labels = labs,
    transform = "identity",
    time_unit = NULL
  )
}

# Train a colour scale -- `color`, `fill` or `edge_color`, each from every
# layer mapping its own channel (as ggplot2, a fill scale trains on all the
# fill values even when another layer maps a subset to `color`). Returns NULL
# when the channel is not mapped, else a trained-scale list carrying a
# values->colour mapping plus the data the legend needs.
.train_colour <- function(
  spec,
  resolved,
  channel = "color",
  aes = channel,
  titles = .plot_titles(spec, resolved)
) {
  values <- .pool_values(resolved, channel)
  if (!length(values)) {
    return(NULL)
  }

  scalespec <- .scale_for(spec, aes)
  # a scale declared for colour and fill at once trains on the values of
  # both, so a level gets one colour in either, as in ggplot2
  channels <- c(channel, .linked_channels(spec, scalespec, channel, aes))
  for (ch in channels[-1L]) {
    values <- c(values, .pool_values(resolved, ch))
  }
  explicit_type <- !is.null(scalespec) &&
    length(scalespec@type) &&
    nzchar(scalespec@type)
  chan_type <- .colour_channel_type(resolved, channels, explicit_type)
  # A date or date-time trains a continuous scale with date labels, as
  # ggplot2's default scale_colour_date() / scale_colour_datetime() do; an
  # explicit discrete scale still draws one key per value.
  time_proto <- .time_values(values)
  type <- if (explicit_type) {
    scalespec@type
  } else if (identical(chan_type, "quantitative") || !is.null(time_proto)) {
    "continuous"
  } else {
    "discrete"
  }
  if (type %in% c("date", "datetime", "time")) {
    .check_date_scale_values(values, type, aes)
    type <- "continuous"
  }
  # A discrete scale (scale_*_manual(), _discrete(), _brewer(), ...) on a
  # numeric variable: ggplot2 refuses it, rather than giving every distinct
  # number its own colour.
  if (explicit_type && identical(type, "discrete")) {
    # each linked channel on its own: one mapping a number is refused even
    # when the other maps a factor
    for (ch in channels) {
      .check_discrete_colour(resolved, ch, aes)
    }
  }
  title <- titles$title[[aes]]

  pal <- if (!is.null(scalespec)) scalespec@palette else NULL
  # No explicit palette? A theme may supply a default (e.g. theme_cyberpunk()'s
  # neon set): `palette` for discrete, `palette.continuous` for continuous/binned.
  if (is.null(pal)) {
    pal <- .theme_palette(spec, type)
  }
  # With no colour scale type of its own, an ordered factor takes the viridis
  # palette, as ggplot2's default `scale_colour_ordinal()` gives it: its
  # levels read as a sequence. An explicit discrete scale without a palette
  # (`scale_color_discrete()`) keeps the qualitative one, as in ggplot2; a
  # guide alone (`guides(color = )`) sets no type, so it keeps viridis.
  if (
    is.null(pal) &&
      !explicit_type &&
      identical(type, "discrete") &&
      .all_ordered(values)
  ) {
    pal <- .viridis_pal("viridis")
  }
  user_breaks <- if (!is.null(scalespec)) scalespec@breaks else NULL
  user_labels <- if (!is.null(scalespec)) scalespec@labels else NULL
  # Diverging continuous scale: the data value that sits at the ramp's midpoint
  # colour (scale_*_gradient2()). NULL for an ordinary single-ended ramp.
  midpoint <- if (!is.null(scalespec)) scalespec@midpoint else NULL

  # Colour for NA-valued features (choropleth "no data"), and whether any pooled
  # value was actually NA (so the guide shows a distinct NA swatch).
  na_value <- .colour_na_value(spec, scalespec, resolved)
  has_na <- any(is.na(unlist(values, use.names = FALSE)))
  key_glyph <- .key_glyph_for_aes(resolved, channel)
  key_style <- .key_style_for_aes(resolved, channel)
  key_alpha <- if (.is_overlay_glyph(key_glyph)) {
    .key_alpha_overlay(resolved, channel)
  } else {
    .key_alpha_for_aes(resolved, channel)
  }

  # A bivariate scale (scale_fill_bivariate()), or -- with no explicit type -- a
  # fill mapped to a bi_class() column or given guide_bivariate(): a discrete
  # scale over the "x-y" classes with a 2-D legend. See R/bivariate.R.
  bi_info <- if (aes %in% c("color", "fill")) .bivariate_info(spec, aes)
  wants_bi <- identical(type, "bivariate") ||
    (!explicit_type &&
      (!is.null(bi_info) ||
        (!is.null(scalespec) &&
          is.list(scalespec@guide) &&
          identical(scalespec@guide$kind, "bivariate"))))
  if (wants_bi) {
    return(.train_bivariate(
      titles$named[[aes]],
      scalespec,
      values,
      bi_info,
      na_value,
      has_na,
      key_glyph,
      aes
    ))
  }

  # An identity scale uses the data values verbatim as colours (they must already
  # be valid R/CSS colours) and draws no legend.
  if (identical(type, "identity")) {
    return(.identity_scale(
      aes,
      as.character,
      name = title,
      na = FALSE,
      na_value = na_value,
      key_glyph = key_glyph
    ))
  }

  if (identical(type, "binned")) {
    .check_binned_values(values)
    v <- as.numeric(unlist(values, use.names = FALSE))
    v <- v[is.finite(v)]
    user_breaks <- .breaks_from_function(
      user_breaks,
      .binned_limits(v, scalespec),
      aes
    )
    brks <- .binned_class_breaks(v, scalespec, user_breaks)
    # The ggplot2-named binned scales close classes on the right, as ggplot2.
    right <- identical(scalespec@style, "extended")
    k <- length(brks) - 1L
    # A binned scale needs >= 1 class, i.e. >= 2 breaks. User breaks skip
    # `.binned_breaks` (which self-guards), so a length-1 breaks would reach
    # colorRampPalette(...)(0) and abort cryptically. (Position-binned scales
    # recover by widening; a colour scale has no sensible one-class recovery.)
    if (k < 1L) {
      cli::cli_abort(c(
        "A binned {.field color} scale needs at least 2 breaks (1 class).",
        i = "{.arg breaks} has {length(brks)} value{?s}."
      ))
    }
    # A `range` of one colour per class gives the classes' colours as they
    # are, as a Vega-Lite threshold scale's range imports; a palette is
    # sampled at the classes instead.
    fixed <- if (!is.null(scalespec)) scalespec@range
    cols <- if (is.character(fixed) && length(fixed) == k) {
      fixed
    } else {
      .binned_colours(pal, brks, midpoint, scalespec@style)
    }
    # `oob` acts on values past the outer boundaries; by default they squish
    # onto the outer classes.
    oob <- .oob_fun(scalespec) %||% scales::oob_squish
    # The class of each value (NA for a missing or censored one): `map` paints
    # it, and `class_label()` names it for `.legend_membership()`, so
    # a mark's legend key and its colour cannot disagree on a boundary value.
    class_of <- function(x) {
      x <- oob(as.numeric(x), range = range(brks))
      i <- .class_index(x, brks, right)
      i[!is.finite(x)] <- NA_integer_
      i
    }
    map <- function(x) {
      i <- class_of(x)
      out <- cols[i]
      out[is.na(i)] <- na_value
      out
    }
    bl <- .binned_scale_labels(scalespec, brks, aes, right, user_breaks)
    # The class labels in class order, kept in the closure: a reversed legend
    # reverses the scale's `levels`, not this.
    class_keys <- bl$labels
    class_label <- function(x) class_keys[class_of(x)]
    trained_scale(
      aes,
      "binned",
      map = map,
      name = title,
      breaks = brks,
      levels = bl$labels,
      labels = bl$shown_labels,
      bin_labels = bl$bin_labels,
      bin_shown = bl$bin_shown,
      bin_break = bl$bin_break,
      show_limits = bl$show_limits,
      colors = cols,
      key_fields = c("levels", "labels", "colors"),
      class_label = class_label,
      na = has_na,
      na_value = na_value,
      key_glyph = key_glyph
    )
  } else if (identical(type, "continuous")) {
    # A factor on a continuous scale is drawn by its level positions (1, 2,
    # ...), which mean nothing on a colour ramp. ggplot2 refuses it; say so.
    if (any(vapply(values, is.factor, logical(1)))) {
      cli::cli_warn(
        c(
          "A continuous {.field {aes}} scale got a discrete variable.",
          i = "Its levels are drawn as 1, 2, ...; use a discrete scale, or map a number."
        ),
        class = "vellumplot_discrete_on_continuous"
      )
    }
    v <- as.numeric(unlist(values, use.names = FALSE))
    v <- v[is.finite(v)]
    # A user-set `limits` (domain) fixes the colour range, matching the size /
    # alpha trainer; without it the range is the observed data extent.
    rng <- .limits_or_range(scalespec, v)
    single <- diff(rng) == 0
    if (single) {
      rng <- rng + c(-0.5, 0.5)
    }
    pal256 <- .ramp_pal(.continuous_stops(pal), 256)
    # Quantize to <=256 bins so the mark style-grouping stays bounded. A diverging
    # scale (midpoint set) rescales *about the midpoint* so the neutral `mid`
    # colour (bin ~128) lands on `midpoint`, and each side spans as far as the
    # data reaches on that side -- `scales::rescale_mid`, matching ggplot2's
    # scale_*_gradient2().
    bin <- if (is.null(midpoint)) {
      function(x) {
        i <- floor(scales::rescale(x, to = c(0, 255), from = rng)) + 1L
        pmin(pmax(i, 1L), 256L)
      }
    } else {
      function(x) {
        i <- floor(
          scales::rescale_mid(x, to = c(0, 255), from = rng, mid = midpoint)
        ) +
          1L
        pmin(pmax(i, 1L), 256L)
      }
    }
    # `oob` (scale_*_continuous(oob =)) acts on values outside the range; the
    # default censors them to `na_value`, as ggplot2's `continuous_scale()`
    # does (a kept value squishes onto the ramp's ends: `bin()` clamps).
    oob <- .oob_fun(scalespec) %||% scales::oob_censor
    map <- function(x) {
      x <- oob(as.numeric(x), range = sort(rng))
      out <- pal256[bin(x)]
      out[!is.finite(x)] <- na_value
      out
    }
    keys <- .continuous_legend_keys(
      rng,
      user_breaks,
      user_labels,
      aes,
      time_proto,
      scalespec,
      single
    )
    trained_scale(
      aes,
      "continuous",
      map = map,
      name = title,
      range = rng,
      pal256 = pal256,
      midpoint = midpoint,
      legend_breaks = keys$breaks,
      legend_labels = keys$labels,
      limit_labels = keys$limit_labels,
      # Whether the breaks/labels above were *asked for* rather than derived.
      # `guide_colourbar(n.breaks =)` re-derives the tick positions, so it needs
      # to know when not to: an explicit `breaks =`/`labels =` on the scale is a
      # statement about which values get a tick, and outranks a count.
      breaks_asked = !is.null(user_breaks),
      labels_asked = !is.null(user_labels),
      na = has_na,
      # Only missing values (and no limits): no colourbar, as in ggplot2.
      no_guide = if (.all_missing(v, scalespec)) TRUE,
      na_value = na_value,
      key_glyph = key_glyph,
      # days or seconds since 1970 for a date or date-time, as on a position
      # scale (the Vega-Lite export reads it as a temporal field), and the
      # zone a date-time's labels are formatted in
      time_unit = .time_unit_of(time_proto),
      time_zone = .time_zone_of(time_proto)
    )
  } else {
    all_levels <- .discrete_scale_levels(scalespec, values)
    scalespec <- .with_discrete_breaks(scalespec, all_levels)
    pal_levels <- .palette_levels(all_levels)
    own_pal <- !is.null(scalespec) && !is.null(scalespec@palette)
    if (own_pal) {
      .check_by_breaks_count(
        scalespec,
        values,
        "colours",
        aes,
        c("values", "palette")
      )
    }
    cols <- .discrete_colours(
      pal,
      pal_levels,
      na_value,
      short_abort = if (own_pal) aes
    )
    names(cols) <- pal_levels
    map <- function(x) {
      out <- unname(cols[as.character(x)])
      # NA inputs *and* values outside the trained levels (lookup misses) both
      # fall back to na_value rather than rendering an invalid/transparent colour.
      out[is.na(out)] <- na_value
      out
    }
    # `breaks` selects which levels appear in the legend (and their order); the
    # colour mapping itself always covers every data level. Unknown breaks are
    # dropped. Labels (if given) must match the shown levels one-to-one.
    keys <- .discrete_legend_keys(scalespec, all_levels, aes)
    levels <- keys$levels
    labels <- keys$labels
    trained_scale(
      aes,
      "discrete",
      map = map,
      name = title,
      levels = levels,
      labels = labels,
      colors = map(levels),
      key_fields = c("levels", "labels", "colors"),
      na = .discrete_na_key(scalespec, values, all_levels),
      na_value = na_value,
      key_glyph = key_glyph,
      key_style = key_style,
      key_alpha = key_alpha
    )
  }
}

# The legend breaks and labels of a continuous colour, size or alpha scale
# over the range `rng`: the scale's own `breaks` and `labels` when it has
# them, else extended breaks with number labels -- or, for a date or
# date-time (`time_proto`), pretty() breaks with its date labels ("Jan",
# "Feb", "06:00"), as ggplot2's date scales label them. A date scale's
# `date_breaks` interval and `date_labels` format (`scalespec`) replace
# pretty()'s. A `single` date (the data's one value, which `rng` pads) is
# its own break, labelled in full ("2020-01-01"), as ggplot2 does.
.continuous_legend_keys <- function(
  rng,
  user_breaks,
  user_labels,
  aes,
  time_proto = NULL,
  scalespec = NULL,
  single = FALSE
) {
  dated <- !is.null(time_proto) && !is.null(scalespec)
  dbreaks <- if (dated) scalespec@date_breaks
  dlabels <- if (dated) scalespec@date_labels
  fmt_time <- function(b) .format_time(.as_like_time(b, time_proto), dlabels)
  user_breaks <- .breaks_from_function(
    user_breaks,
    if (!is.null(time_proto)) .as_like_time(rng, time_proto) else rng,
    aes
  )
  auto <- NULL
  lbrk <- if (!is.null(user_breaks)) {
    as.numeric(user_breaks)
  } else if (!is.null(time_proto) && single) {
    mean(rng)
  } else if (!is.null(time_proto) && !is.null(dbreaks)) {
    as.numeric(
      .width_breaks(
        dbreaks,
        .as_like_time(rng, time_proto),
        "date_breaks",
        aes
      ),
      units = if (inherits(time_proto, "hms")) "secs"
    )
  } else if (!is.null(time_proto)) {
    auto <- .pretty_time_breaks(rng, time_proto, NULL, dlabels)
    as.numeric(auto$breaks)
  } else {
    scales::breaks_extended()(rng)
  }
  fb <- if (is.function(user_labels) && !is.null(time_proto)) {
    # a labelling function of a date scale gets dates, as in ggplot2
    kept <- .filter_breaks_labels(lbrk, NULL, rng)
    kept$labels <- .match_labels(
      user_labels,
      .as_like_time(kept$breaks, time_proto),
      aes
    )
    kept
  } else {
    .filter_match_labels(lbrk, user_labels, rng, aes)
  }
  lbrk <- fb$breaks
  labels <- fb$labels %||%
    if (!is.null(auto)) {
      as.character(auto$labels[match(lbrk, as.numeric(auto$breaks))])
    } else if (!is.null(time_proto)) {
      fmt_time(lbrk)
    } else {
      .label_number_default(lbrk)
    }
  # The limits labelled as the scale labels values, for a bins legend or
  # stepped bar that shows them (`show.limits`), as ggplot2's
  # `get_labels(limits)`: by a labelling function, by the date or number
  # format, and not at all (NA) when the labels are a fixed vector.
  limit_labels <- if (is.function(user_labels)) {
    lims <- if (!is.null(time_proto)) .as_like_time(rng, time_proto) else rng
    out <- tryCatch(user_labels(lims), error = function(e) NULL)
    if (is.character(out) && length(out) == 2L) out
  } else if (isFALSE(user_labels) || !.labels_unset(user_labels)) {
    c(NA_character_, NA_character_)
  } else if (!is.null(time_proto)) {
    .format_time(.as_like_time(rng, time_proto), dlabels)
  } else {
    .label_number_default(rng)
  }
  list(breaks = lbrk, labels = labels, limit_labels = limit_labels)
}

# The range a continuous colour, size or alpha scale maps: the scale's
# `limits`, an NA end of them taken from the data (as ggplot2 fills it), or
# the data's range, or c(0, 1) with no data.
.limits_or_range <- function(scalespec, v) {
  data_rng <- if (length(v)) range(v) else c(0, 1)
  if (is.null(scalespec) || is.null(scalespec@domain)) {
    return(data_rng)
  }
  rng <- as.numeric(scalespec@domain)
  rng[is.na(rng)] <- data_rng[is.na(rng)]
  rng
}

# A date scale (`scale_colour_date()`, `scale_size_datetime()`, ...) maps
# only its own class, as ggplot2's refuses any other: a number would be read
# as days or seconds since 1970, and a Date on a date-time scale as seconds.
# A time scale (a spec's `type: "time"`) maps times of day (`hms`).
.check_date_scale_values <- function(values, type, aes) {
  cls <- switch(type, date = "Date", time = "hms", "POSIXct")
  vals <- Filter(function(v) length(v) && !all(is.na(v)), values)
  if (all(vapply(vals, inherits, logical(1), what = cls))) {
    return(invisible())
  }
  bad <- Filter(function(v) !inherits(v, cls), vals)[[1]]
  cli::cli_abort(
    c(
      "A {.fn scale_{aes}_{type}} scale needs {.cls {cls}} values.",
      x = "{.field {aes}} is mapped to {.obj_type_friendly {bad}}.",
      i = "Map a {.cls {cls}} column, or use another {aes} scale."
    ),
    call = NULL
  )
}

# A binned colour, fill or size scale classes numbers only. Dates
# and date-times would be classed, and labelled, as day or second counts,
# so they are refused with ggplot2's message.
.check_binned_values <- function(values) {
  if (any(vapply(values, inherits, logical(1), what = c("Date", "POSIXt")))) {
    cli::cli_abort(
      c(
        "Binned scales only support continuous data.",
        i = "A date or date-time is mapped to a binned scale."
      ),
      call = NULL
    )
  }
  invisible()
}

# The epoch unit of a continuous scale over `x` (`.time_values()`): "second"
# for a date-time or time of day, "day" for a date, NULL for anything else.
.time_unit_of <- function(x) {
  if (is.null(x)) {
    NULL
  } else if (inherits(x, c("POSIXct", "hms"))) {
    "second"
  } else {
    "day"
  }
}

# The zone a date-time `x` is labelled in ("" for the session's), else NULL.
.time_zone_of <- function(x) {
  if (inherits(x, "POSIXct")) attr(x, "tzone")[1] %||% ""
}

# The pooled values of a channel as one Date, POSIXct or hms vector when
# every layer that maps it with data maps a date, every one a date-time or
# every one a time of day, else NULL.
.time_values <- function(values) {
  vals <- Filter(function(v) length(v) && !all(is.na(v)), values)
  if (!length(vals)) {
    return(NULL)
  }
  for (cls in c("Date", "POSIXct")) {
    if (all(vapply(vals, inherits, logical(1), what = cls))) {
      return(do.call(c, unname(vals)))
    }
  }
  # times of day: c() would drop the hms class
  if (all(vapply(vals, inherits, logical(1), what = "hms"))) {
    return(.new_hms(unlist(lapply(vals, as.numeric), use.names = FALSE)))
  }
  NULL
}

# Abort when every layer that maps a colour channel maps a quantitative
# variable to a discrete colour scale.
.check_discrete_colour <- function(resolved, channels, aes) {
  votes <- .colour_channel_votes(resolved, channels)$votes
  if (!length(votes)) {
    return(invisible())
  }
  quant <- vapply(
    votes,
    function(f) identical(f$type, "quantitative"),
    logical(1)
  )
  if (all(quant)) {
    ch <- votes[[1]]$channel
    cli::cli_abort(
      c(
        "Continuous values supplied to a discrete {.field {aes}} scale.",
        x = "{.field {ch}} is mapped to a numeric variable.",
        i = "Map a factor (e.g. {.code {ch} = factor(...)}), or use a continuous
          scale such as {.fn scale_{aes}_continuous}."
      ),
      call = NULL
    )
  }
  invisible()
}

# The other aesthetics whose values colour or fill scale `scalespec` (of
# `aes`, trained on `channel`) trains on: those its declaration also set
# (`aesthetics = c("colour", "fill")`), while their own scale is still that
# declaration's (a later `scale_fill_*()` unlinks fill). Empty for any other
# scale.
.linked_channels <- function(spec, scalespec, channel, aes) {
  linked <- if (!is.null(scalespec)) scalespec@aesthetics
  if (length(linked) < 2L || !identical(channel, aes)) {
    return(character())
  }
  others <- setdiff(linked, aes)
  others[vapply(
    others,
    function(a) identical(.scale_for(spec, a)@aesthetics, linked),
    logical(1)
  )]
}

# The encoding type driving a colour scale, from every layer mapping one of
# `channels`. Layers that disagree on whether the variable is quantitative
# cannot share one scale; unless the user fixed the scale type explicitly, that
# is an error rather than a silent squish/grey.
.colour_channel_type <- function(resolved, channels, explicit_type = FALSE) {
  found <- .colour_channel_votes(resolved, channels)
  if (!length(found$votes)) {
    return(found$fallback)
  }
  clash <- .colour_type_clash(found$votes)
  if (!explicit_type && !is.null(clash)) {
    q <- clash$quantitative
    d <- clash$discrete
    cli::cli_abort(c(
      "Layers map {.field {q$channel}} to incompatible variable types.",
      "x" = "One layer maps it to a quantitative variable, another to a
        {d$type} one.",
      "i" = "Layers share one {.field {q$channel}} scale, so every layer
        mapping it must use the same kind of variable.",
      "i" = "Convert one of them (e.g. with {.fn factor} or
        {.fn as.numeric}), or set the scale type explicitly."
    ))
  }
  found$votes[[1]]$type
}

# Each layer's encoding type for the colour `channels`, as a list of
# `list(layer, channel, type)` votes, plus the first type seen at all (the
# fallback when no layer votes). Shared by `.colour_channel_type()` and the
# pre-compile check in `spec_diagnose()`, so the two agree on what clashes.
.colour_channel_votes <- function(resolved, channels) {
  votes <- list()
  fallback <- NULL
  for (i in seq_along(resolved)) {
    L <- resolved[[i]]
    for (ch in channels) {
      t <- L$types[[ch]]
      fallback <- fallback %||% t
      v <- L$values[[ch]]
      # An empty (e.g. an empty facet cell) or all-NA layer carries no type
      # information -- its inferred type is an artefact -- so it never votes.
      if (!is.null(t) && length(v) && !all(is.na(v))) {
        votes[[length(votes) + 1L]] <- list(layer = i, channel = ch, type = t)
      }
    }
  }
  list(votes = votes, fallback = fallback)
}

# The first quantitative and first non-quantitative vote when the colour votes
# disagree, or NULL when they agree.
.colour_type_clash <- function(votes) {
  quant <- vapply(
    votes,
    function(f) identical(f$type, "quantitative"),
    logical(1)
  )
  if (!any(quant) || all(quant)) {
    return(NULL)
  }
  list(
    quantitative = votes[[which(quant)[1]]],
    discrete = votes[[which(!quant)[1]]]
  )
}

# Colour for NA-valued features: a scale's explicit `na_value`, else an sf
# layer's `na_value` (from mark_sf(na_value=)), else a neutral grey. Only used
# when the data actually contains NA.
.colour_na_value <- function(spec, scalespec, resolved) {
  if (!is.null(scalespec) && !is.null(scalespec@na_value)) {
    return(scalespec@na_value)
  }
  for (L in resolved) {
    if (identical(L$mark, "sf") && !is.null(L$stat_params$na_value)) {
      return(L$stat_params$na_value)
    }
  }
  "grey50"
}

# Train a continuous, rescaled-to-a-range aesthetic (size / edge width / alpha):
# rescale the data range to an output range and carry representative breaks for a
# legend. The three differ only in constants, so they share this body:
#   channel      -- pool key + default-title key ("size"/"linewidth"/"alpha")
#   aes          -- scale_for key ("size"/"edge_width"/"alpha")
#   out_default  -- the output range when the user sets none
#   legend_field -- the mapped-break field a guide reads ("legend_sizes"/...)
# `na`, the identity short-circuit, and `.match_labels` are applied uniformly.
# (An identity edge-width scale is not currently constructible, and neither
# alpha nor edge width exposes `labels`, so those two paths are dormant for them
# -- they exist so the three trainers stay consistent, not to change behaviour.)
.train_continuous_aes <- function(
  spec,
  resolved,
  channel,
  aes,
  out_default,
  legend_field,
  titles = .plot_titles(spec, resolved)
) {
  values <- .pool_values(resolved, channel)
  if (is.null(values)) {
    return(NULL)
  }
  scalespec <- .scale_for(spec, aes)
  # An identity scale uses the data values verbatim (mm for size, opacity for
  # alpha), with no guide.
  if (!is.null(scalespec) && identical(scalespec@type, "identity")) {
    return(.identity_scale(aes, as.numeric, titles$default[[aes]]))
  }
  out_range <- if (!is.null(scalespec) && !is.null(scalespec@range)) {
    as.numeric(scalespec@range)
  } else {
    out_default
  }
  stype <- if (!is.null(scalespec)) scalespec@type else ""
  if (stype %in% c("date", "datetime", "time")) {
    .check_date_scale_values(values, stype, aes)
  }
  # scale_size_binned(): classes of the data, one size per class.
  if (identical(stype, "binned")) {
    .check_binned_values(values)
    return(.train_binned_aes(
      scalespec,
      values,
      aes,
      out_range,
      legend_field,
      titles
    ))
  }
  # A factor, character or logical mapped to size, alpha or line width trains
  # a discrete scale (ggplot2's scale_size_discrete() / scale_alpha_discrete()
  # / scale_linewidth_discrete()), so its legend keys are the levels, not the
  # factor's integer codes. So does an explicit discrete scale
  # (scale_size_manual(), scale_alpha_ordinal(), ...).
  if (
    aes %in%
      .DISCRETE_SIZED_AES &&
      (.discrete_values(values) || stype %in% c("discrete", "ordinal"))
  ) {
    if (is.null(scalespec) || is.null(scalespec@range)) {
      out_range <- switch(
        aes,
        size = .SIZE_RANGE_DISCRETE,
        linewidth = .LINEWIDTH_RANGE_DISCRETE,
        out_range
      )
    }
    # Manual values on a numeric variable: ggplot2 refuses it, rather than
    # giving every distinct number its own size.
    manual <- !is.null(scalespec) && !is.null(scalespec@palette)
    if (manual && !.discrete_values(values)) {
      cli::cli_abort(
        c(
          "Continuous values supplied to a discrete {.field {aes}} scale.",
          x = "{.field {channel}} is mapped to a numeric variable.",
          i = "Map a factor (e.g. {.code {channel} = factor(...)}), or use a
            continuous scale such as {.fn scale_{aes}_continuous}."
        ),
        call = NULL
      )
    }
    return(.train_discrete_aes(
      scalespec,
      values,
      aes,
      out_range,
      legend_field,
      titles
    ))
  }
  v <- as.numeric(unlist(values, use.names = FALSE))
  # Detect NA before dropping non-finite values, for the NA legend key. A
  # continuous size has none: its missing rows draw no mark, so a key
  # would describe nothing, and ggplot2 shows none either. A discrete size keeps
  # its key, which `na.value` gives a mark.
  has_na <- anyNA(v) && !identical(aes, "size")
  v <- v[is.finite(v)]
  rng <- .limits_or_range(scalespec, v)
  single <- diff(rng) == 0
  if (single) {
    rng <- rng + c(-0.5, 0.5)
  }
  # `scale_size_area()` (type "area") maps value -> marker *area*: size 0 at
  # value 0, and size = max_size * sqrt(value / data_max), so area is
  # proportional to the value. Otherwise a size maps to area over its range
  # and the other aesthetics rescale linearly (`map` below).
  area_mode <- !is.null(scalespec) && identical(scalespec@type, "area")
  # `oob` (scale_size(oob =) and friends) acts on values outside the range
  # before they are mapped. Size, alpha and the widths censor by default, as
  # ggplot2's `continuous_scale()` and ggraph's edge scales do: the row then
  # draws no mark (size, linewidth, edge width) or an opaque one (alpha, edge
  # alpha).
  oob <- .oob_fun(scalespec) %||%
    if (aes %in% .CENSORED_AES) scales::oob_censor else scales::oob_keep
  # A size scale read from Vega-Lite holds the sizes it draws at evenly
  # spaced stops over its range as its palette (`.vl_point_size_from_vl()`):
  # Vega-Lite interpolates the symbol's area linearly between them, and so
  # does this, so the sizes match it between the stops too.
  stops <- if (
    identical(aes, "size") &&
      !area_mode &&
      !is.null(scalespec) &&
      is.numeric(scalespec@palette) &&
      length(scalespec@palette) > 2L
  ) {
    as.numeric(scalespec@palette)
  }
  map <- if (area_mode) {
    max_size <- out_range[2]
    denom <- max(rng[2], .Machine$double.eps)
    # an area scale reaches down to 0 (size 0) unless its limits say otherwise
    oob_rng <- if (!is.null(scalespec@domain)) {
      sort(rng)
    } else {
      c(min(0, rng[1]), rng[2])
    }
    function(x) {
      x <- oob(as.numeric(x), range = oob_rng)
      max_size * sqrt(pmax(x, 0) / denom)
    }
  } else if (!is.null(stops)) {
    at <- seq(rng[1], rng[2], length.out = length(stops))
    function(x) {
      x <- oob(as.numeric(x), range = sort(rng))
      out <- sqrt(stats::approx(at, stops^2, xout = x)$y)
      # a stop draws its own size, not its square's root
      hit <- match(x, at)
      out[!is.na(hit)] <- stops[hit[!is.na(hit)]]
      out
    }
  } else if (identical(aes, "size") && !identical(stype, "radius")) {
    # A continuous size maps the value to the marker's area over `range`, as
    # ggplot2's `pal_area()`: the radius grows with the square root of the
    # rescaled value, so a mid-range value does not look too big.
    # `scale_radius()` (type "radius") keeps the radius linear in the value.
    function(x) {
      t <- scales::rescale(oob(as.numeric(x), range = sort(rng)), from = rng)
      # a value kept below the range has no area: it draws no mark
      t[!is.na(t) & t < 0] <- NA
      scales::rescale(sqrt(t), to = out_range, from = c(0, 1))
    }
  } else {
    function(x) {
      scales::rescale(
        oob(as.numeric(x), range = sort(rng)),
        to = out_range,
        from = rng
      )
    }
  }
  name <- titles$title[[aes]]
  time_proto <- .time_values(values)
  keys <- .continuous_legend_keys(
    rng,
    if (!is.null(scalespec)) scalespec@breaks,
    if (!is.null(scalespec)) scalespec@labels,
    aes,
    time_proto,
    scalespec,
    single
  )
  lbrk <- keys$breaks
  rlang::exec(
    trained_scale,
    aes,
    "continuous",
    map = map,
    name = name,
    range = rng,
    na = has_na,
    # Only missing values (and no limits): nothing to key, so no legend, as
    # in ggplot2 -- not a 0-1 legend for a range the data never had.
    no_guide = if (.all_missing(v, scalespec)) TRUE,
    legend_breaks = lbrk,
    legend_labels = keys$labels,
    limit_labels = keys$limit_labels,
    key_fields = c("legend_breaks", "legend_labels", legend_field),
    oob = oob,
    # days or seconds since 1970 for a date, date-time or time of day, and
    # the zone a date-time's labels are formatted in, as on a colour scale
    time_unit = .time_unit_of(time_proto),
    time_zone = .time_zone_of(time_proto),
    !!!rlang::set_names(list(map(lbrk)), legend_field)
  )
}

# The sized aesthetics that train a discrete scale for categorical data, as
# ggplot2's `scale_size_discrete()`, `scale_alpha_discrete()` and
# `scale_linewidth_discrete()` do. A graph edge's width stays continuous.
.DISCRETE_SIZED_AES <- c("size", "alpha", "linewidth")

# Is a pooled channel categorical (any layer maps a factor, character or
# logical)? An empty or all-NA layer (an empty facet cell) carries no type
# information -- a bare NA is logical -- so it never votes.
.discrete_values <- function(values) {
  any(vapply(
    values,
    function(v) {
      length(v) > 0L &&
        !all(is.na(v)) &&
        (is.factor(v) || is.character(v) || is.logical(v))
    },
    logical(1)
  ))
}

# Are the pooled values of a scale (`values`, one vector per layer) ordered
# factors? Layers whose values are all missing have no say.
.all_ordered <- function(values) {
  voting <- Filter(function(v) length(v) > 0L && !all(is.na(v)), values)
  length(voting) > 0L && all(vapply(voting, is.ordered, logical(1)))
}

# Train a discrete size / alpha scale: one key per level, the levels spread
# evenly over the output range -- in area for size (so the marks grow
# perceptually evenly), linearly for alpha -- as ggplot2's
# scale_size_ordinal() / scale_alpha_ordinal() do. Like ggplot2 it warns for an
# unordered variable, where size or alpha implies an order the data lacks.
# `breaks` picks the levels the legend shows; `labels` relabels them.
.train_discrete_aes <- function(
  scalespec,
  values,
  aes,
  out_range,
  legend_field,
  titles
) {
  all_levels <- .discrete_scale_levels(scalespec, values)
  scalespec <- .with_discrete_breaks(scalespec, all_levels)
  # Manual values (scale_size_manual(), scale_alpha_manual()) set each level's
  # output directly, so they imply no order and never warn.
  pal <- if (!is.null(scalespec)) scalespec@palette else NULL
  ordered <- .all_ordered(values) ||
    (!is.null(scalespec) && identical(scalespec@type, "ordinal"))
  if (!ordered && is.null(pal)) {
    cli::cli_warn(
      "Using {.field {aes}} for a discrete variable is not advised.",
      class = "vellumplot_discrete_sized_aes"
    )
  }
  .check_by_breaks_count(
    scalespec,
    values,
    "values",
    aes,
    paste0("scale_", aes, "_manual(values=)")
  )
  pal_levels <- .palette_levels(all_levels)
  n <- length(pal_levels)
  out <- if (!is.null(pal)) {
    if (is.null(names(pal)) && n > length(pal)) {
      .not_enough_abort(
        "values",
        aes,
        paste0("scale_", aes, "_manual(values=)"),
        n,
        length(pal)
      )
    }
    as.numeric(.palette_for_levels(pal, pal_levels))
  } else if (identical(aes, "size")) {
    sqrt(seq(out_range[1]^2, out_range[2]^2, length.out = n))
  } else {
    seq(out_range[1], out_range[2], length.out = n)
  }
  names(out) <- pal_levels
  na_out <- if (!is.null(scalespec)) scalespec@na_value else NULL
  map <- function(x) {
    o <- unname(out[as.character(x)])
    if (!is.null(na_out)) {
      o[is.na(o)] <- na_out
    }
    o
  }
  keys <- .discrete_legend_keys(scalespec, all_levels, aes)
  levels <- keys$levels
  labels <- keys$labels
  rlang::exec(
    trained_scale,
    aes,
    "discrete",
    map = map,
    name = titles$title[[aes]],
    levels = levels,
    na = .discrete_na_key(scalespec, values, all_levels),
    # the NA key's size or opacity: a size with no `na.value` draws no mark
    # for NA, so its key is empty, as ggplot2's is
    na_key_value = .key_values(map(NA), aes),
    legend_breaks = levels,
    legend_labels = labels,
    key_fields = c("levels", "legend_breaks", "legend_labels", legend_field),
    !!!rlang::set_names(list(.key_values(map(levels), aes)), legend_field)
  )
}

# Does a discrete legend end in an NA key? ggplot2's rule: when the pooled
# `values` have missing values (an explicit NA factor level among them),
# unless the scale's explicit `limits` or `breaks` leave NA out (both keep it
# when they name NA); and when `limits` name NA, whatever the data holds.
# When NA is one of the scale's `levels` (an explicit NA factor level, or NA
# inside `limits`), its key sits among the others instead.
.discrete_na_key <- function(scalespec, values, levels = NULL) {
  if (anyNA(levels)) {
    return(FALSE)
  }
  dom <- if (!is.null(scalespec)) scalespec@domain
  limits <- if (is.character(dom) || is.factor(dom)) dom
  keeps <- function(x) is.null(x) || anyNA(x)
  breaks_keep <- is.null(scalespec) || keeps(scalespec@breaks)
  if (anyNA(limits)) {
    return(breaks_keep)
  }
  vals <- if (is.list(values)) values else list(values)
  missing <- any(vapply(vals, function(v) anyNA(as.character(v)), NA))
  missing && keeps(limits) && breaks_keep
}

# A discrete size or alpha legend's key values for a level with no value (a
# partly named or limited manual scale), which the legend cannot measure as
# NA. Such a point has no size, so its size key draws no mark (0); an NA
# opacity leaves the point fully opaque, so its alpha key is opaque (1), as
# ggplot2's key is.
.key_values <- function(x, aes) {
  x[is.na(x)] <- if (identical(aes, "alpha")) 1 else 0
  x
}

# The continuous non-position scales whose default `oob` censors
# (`.train_continuous_aes()`).
.CENSORED_AES <- c("size", "alpha", "linewidth", "edge_width", "edge_alpha")

# Train the size scale (if any layer maps `size` to data). Maps values to a
# point-size range in mm and carries representative breaks for a size legend.
.train_size <- function(spec, resolved, titles = .plot_titles(spec, resolved)) {
  .train_continuous_aes(
    spec,
    resolved,
    channel = "size",
    aes = "size",
    out_default = .SIZE_RANGE,
    legend_field = "legend_sizes",
    titles = titles
  )
}

# Edge-width output range (lwd multiples) a mapped edge `linewidth` spans.
.EDGE_WIDTH_RANGE <- c(0.3, 3)

# Line-width output range (lwd units) a mapped `linewidth` spans, and the
# range the levels of a discrete one spread over: it starts thicker, as
# ggplot2's `scale_linewidth_ordinal()` range (2 to 6 mm) starts above its
# continuous one (1 to 6 mm), and ends at the same width.
.LINEWIDTH_RANGE <- c(0.5, 4)
.LINEWIDTH_RANGE_DISCRETE <- c(1, 4)

# The layers of `resolved` whose mark carries (or, with `invert`, does not
# carry) mark-registry flag `flag`.
.layers_with_mark <- function(resolved, flag, invert = FALSE) {
  hit <- vapply(resolved, function(L) .mark_has(L$mark, flag), logical(1))
  resolved[if (invert) !hit else hit]
}

# Train the edge-width scale (if any edge layer maps `linewidth` to data). Mirrors
# the size scale: rescale the data range to an lwd range; emits its own legend.
.train_edge_width <- function(
  spec,
  resolved,
  titles = .plot_titles(spec, resolved)
) {
  .train_continuous_aes(
    spec,
    .layers_with_mark(resolved, "edge_width"),
    channel = "linewidth",
    aes = "edge_width",
    out_default = .EDGE_WIDTH_RANGE,
    legend_field = "legend_widths",
    titles = titles
  )
}

# Train the line-width scale (if a layer other than a graph edge maps
# `linewidth`). Same shape as the edge-width scale.
.train_linewidth <- function(
  spec,
  resolved,
  titles = .plot_titles(spec, resolved)
) {
  .train_continuous_aes(
    spec,
    .layers_with_mark(resolved, "edge_width", invert = TRUE),
    channel = "linewidth",
    aes = "linewidth",
    out_default = .LINEWIDTH_RANGE,
    legend_field = "legend_widths",
    titles = titles
  )
}

# Does `x` read as SVG path data (a `d` attribute: a moveto with its two
# coordinates, then numbers and path commands) or name a `.svg` file?
.looks_like_svg_shape <- function(x) {
  x <- as.character(x)
  num <- "[-+]?(?:\\d+\\.?\\d*|\\.\\d+)(?:[eE][-+]?\\d+)?"
  !is.na(x) &
    (grepl(
      paste0(
        "^\\s*[Mm]\\s*",
        num,
        "[\\s,]*",
        num,
        "[-+.,0-9eE\\sMmLlHhVvCcSsQqTtAaZz]*$"
      ),
      x,
      perl = TRUE
    ) |
      grepl("\\.svg$", x, ignore.case = TRUE))
}

# A mapped `shape` whose values are SVG paths is a mapping, not icons: the
# levels cycle through the shape palette. Say so, once per plot, and
# point to the forms that draw the paths.
.warn_shape_paths <- function(levels) {
  if (!any(.looks_like_svg_shape(levels))) {
    return(invisible())
  }
  cli::cli_warn(
    c(
      "The mapped {.field shape} values look like SVG paths, but a mapped \\
       {.field shape} is a variable: its levels cycle through the shape \\
       palette.",
      i = "To draw one path for every point, give it as a literal string \\
           ({.code shape = \"M0 0 L1 1 ...\"}) or inject the variable \\
           ({.code shape = !!path}).",
      i = "To draw each row's own path, add {.fn scale_shape_identity}."
    ),
    class = "vellumplot_shape_svg_mapped"
  )
  invisible()
}

# Train the shape scale (if any layer maps `shape` to data). Shape is always
# discrete: levels cycle through `.SHAPE_PALETTE` (or a user `scale_shape(values)`).
.train_shape <- function(
  spec,
  resolved,
  titles = .plot_titles(spec, resolved)
) {
  values <- .pool_values(resolved, "shape")
  if (is.null(values)) {
    return(NULL)
  }
  scalespec <- .scale_for(spec, "shape")
  # An identity shape scale uses the data values verbatim as shape names.
  if (!is.null(scalespec) && identical(scalespec@type, "identity")) {
    return(.identity_scale(
      "shape",
      function(x) as.character(.pch_to_shape(x)),
      titles$default[["shape"]]
    ))
  }
  levels <- .discrete_scale_levels(scalespec, values)
  scalespec <- .with_discrete_breaks(scalespec, levels)
  .warn_shape_paths(levels)
  pal <- if (!is.null(scalespec) && !is.null(scalespec@palette)) {
    scalespec@palette
  } else {
    .SHAPE_PALETTE
  }
  .check_by_breaks_count(
    scalespec,
    values,
    "shapes",
    "shape",
    "scale_shape_manual(values=)"
  )
  pal_levels <- .palette_levels(levels)
  if (is.null(names(pal)) && length(pal_levels) > length(pal)) {
    .not_enough_abort(
      "shapes",
      "shape",
      "scale_shape_manual(values=)",
      length(pal_levels),
      length(pal)
    )
  }
  shapes <- .palette_for_levels(pal, pal_levels)
  names(shapes) <- pal_levels
  # NA values (and levels outside `limits`) map to `na.value`, NA by default
  # as in ggplot2: such a point is not drawn and its row is reported removed
  # (`.missing_size_rows()`), and the legend's NA key is blank.
  na_shape <- (if (!is.null(scalespec)) scalespec@na_value) %||% NA_character_
  map <- function(x) {
    s <- unname(shapes[as.character(x)])
    s[is.na(s)] <- na_shape
    s
  }
  keys <- .discrete_legend_keys(scalespec, levels, "shape")
  trained_scale(
    "shape",
    "discrete",
    map = map,
    name = titles$title[["shape"]],
    levels = keys$levels,
    labels = keys$labels,
    na = .discrete_na_key(scalespec, values, levels),
    na_key_value = na_shape,
    shapes = map(keys$levels),
    key_fields = c("levels", "labels", "shapes")
  )
}

# Distinct textures a mapped (discrete) `pattern` aesthetic cycles through, in a
# legible order (orientation then motif). Each is a `vellum_pattern`.
.pattern_palette <- function() {
  list(
    pattern_stripe(angle = 45),
    pattern_crosshatch(),
    pattern_dot(),
    pattern_grid(),
    pattern_stripe(angle = 0),
    pattern_stripe(angle = 90),
    pattern_checker(),
    pattern_stripe(angle = 135)
  )
}

# A `scale_pattern(values =)` palette to a list of fill paints: either a list of
# pattern/hatch objects already (raster `vellum_pattern` from `pattern_stripe()`
# etc., or crisp vector `vellum_hatch` from `pattern_hatch()`), or a character
# vector of builder names.
.resolve_pattern_values <- function(values) {
  if (
    is.list(values) &&
      all(vapply(
        values,
        function(v) inherits(v, c("vellum_pattern", "vellum_hatch")),
        logical(1)
      ))
  ) {
    return(values)
  }
  builders <- list(
    stripe = pattern_stripe,
    crosshatch = pattern_crosshatch,
    grid = pattern_grid,
    dot = pattern_dot,
    checker = pattern_checker
  )
  lapply(as.character(values), function(nm) {
    b <- builders[[nm]]
    if (is.null(b)) {
      cli::cli_abort(c(
        "Unknown pattern {.val {nm}} in {.arg scale_pattern(values=)}.",
        i = "Use {.or {.val {names(builders)}}}, or pass {.fn pattern_stripe}-style objects."
      ))
    }
    b()
  })
}

# Train the pattern scale (if any layer maps `pattern`). Always discrete: levels
# cycle through `.pattern_palette()` (or a user `scale_pattern(values)`). `map`
# returns the per-row level (a grouping key); `objs` looks the level up to its
# `vellum_pattern`, used as the fill paint at emit and the legend swatch.
.train_pattern <- function(
  spec,
  resolved,
  titles = .plot_titles(spec, resolved)
) {
  values <- .pool_values(resolved, "pattern")
  if (is.null(values)) {
    return(NULL)
  }
  scalespec <- .scale_for(spec, "pattern")
  levels <- .discrete_scale_levels(scalespec, values)
  pal <- if (!is.null(scalespec) && !is.null(scalespec@palette)) {
    .resolve_pattern_values(scalespec@palette)
  } else {
    .pattern_palette()
  }
  if (length(levels) > length(pal)) {
    .not_enough_abort(
      "patterns",
      "pattern",
      "scale_pattern(values=)",
      length(levels),
      length(pal)
    )
  }
  objs <- pal[seq_along(levels)]
  names(objs) <- levels
  trained_scale(
    "pattern",
    "discrete",
    map = function(x) as.character(x),
    name = titles$title[["pattern"]],
    objs = objs,
    levels = levels,
    patterns = unname(objs),
    key_fields = c("levels", "patterns")
  )
}

# Output opacity range a mapped `alpha` aesthetic spans (kept off 0 so the
# faintest mark is still visible).
.ALPHA_RANGE <- c(0.1, 1)

# Line types a mapped (discrete) `linetype` aesthetic cycles through.
.LINETYPE_PALETTE <- c(
  "solid",
  "dashed",
  "dotted",
  "dotdash",
  "longdash",
  "twodash"
)

# Train the alpha scale (if any layer maps `alpha` to data). Continuous: rescale
# the data range to an opacity range; carries breaks for an alpha legend.
.train_alpha <- function(
  spec,
  resolved,
  titles = .plot_titles(spec, resolved)
) {
  .train_continuous_aes(
    spec,
    resolved,
    channel = "alpha",
    aes = "alpha",
    out_default = .ALPHA_RANGE,
    legend_field = "legend_alphas",
    titles = titles
  )
}

# Train the linetype scale (if any layer maps `linetype` to data). Always
# discrete: levels cycle through `.LINETYPE_PALETTE` (or a user palette).
.train_linetype <- function(
  spec,
  resolved,
  channel = "linetype",
  aes = "linetype",
  titles = .plot_titles(spec, resolved)
) {
  values <- .pool_values(resolved, channel)
  if (is.null(values)) {
    return(NULL)
  }
  scalespec <- .scale_for(spec, aes)
  if (!is.null(scalespec) && identical(scalespec@type, "identity")) {
    return(.identity_scale(
      aes,
      as.character,
      titles$default[[aes]]
    ))
  }
  levels <- .discrete_scale_levels(scalespec, values)
  scalespec <- .with_discrete_breaks(scalespec, levels)
  pal <- if (!is.null(scalespec) && !is.null(scalespec@palette)) {
    scalespec@palette
  } else {
    .LINETYPE_PALETTE
  }
  .check_by_breaks_count(
    scalespec,
    values,
    "line types",
    aes,
    paste0("scale_", aes, "_manual(values=)")
  )
  pal_levels <- .palette_levels(levels)
  if (is.null(names(pal)) && length(pal_levels) > length(pal)) {
    .not_enough_abort(
      "line types",
      aes,
      if (identical(aes, "linetype")) {
        "scale_linetype_manual(values=)"
      } else {
        paste0("scale_", aes, "(values=)")
      },
      length(pal_levels),
      length(pal)
    )
  }
  ltys <- .palette_for_levels(pal, pal_levels)
  names(ltys) <- pal_levels
  na_lty <- if (!is.null(scalespec)) scalespec@na_value else NULL
  map <- function(x) {
    out <- unname(ltys[as.character(x)])
    if (!is.null(na_lty)) {
      out[is.na(out)] <- na_lty
    }
    # a missing value, a level the palette gives no line type, or an NA one
    # draws no line, as ggplot2 drops it; the renderer has no NA line type
    out[is.na(out)] <- "blank"
    out
  }
  keys <- .discrete_legend_keys(scalespec, levels, aes)
  trained_scale(
    aes,
    "discrete",
    map = map,
    name = titles$title[[aes]],
    levels = keys$levels,
    labels = keys$labels,
    na = .discrete_na_key(scalespec, values, levels),
    # the NA key's line type: the scale's `na.value`, else none
    na_key_value = map(NA),
    linetypes = map(keys$levels),
    key_fields = c("levels", "labels", "linetypes")
  )
}

# --- edge-scoped colour / alpha / linetype ---------------------------------
# Edge marks carry their colour / alpha / linetype on dedicated channels
# (`edge_color` / `edge_alpha` / `edge_linetype`), so an edge aesthetic never
# pools into -- and never collides with -- the node colour / alpha / linetype
# scale. Each edge trainer reuses the matching node trainer's body, only pointing
# it at the edge channel and the `scale_edge_*()` scale key. (`edge_width`, the
# one edge scale that shipped first, already works this way via the `linewidth`
# channel; these three complete the set.)

.train_edge_colour <- function(
  spec,
  resolved,
  titles = .plot_titles(spec, resolved)
) {
  .train_colour(spec, resolved, channel = "edge_color", titles = titles)
}

.train_fill <- function(spec, resolved, titles = .plot_titles(spec, resolved)) {
  .train_colour(spec, resolved, channel = "fill", titles = titles)
}

.train_edge_alpha <- function(
  spec,
  resolved,
  titles = .plot_titles(spec, resolved)
) {
  .train_continuous_aes(
    spec,
    resolved,
    channel = "edge_alpha",
    aes = "edge_alpha",
    out_default = .ALPHA_RANGE,
    legend_field = "legend_alphas",
    titles = titles
  )
}

.train_edge_linetype <- function(
  spec,
  resolved,
  titles = .plot_titles(spec, resolved)
) {
  .train_linetype(
    spec,
    resolved,
    channel = "edge_linetype",
    aes = "edge_linetype",
    titles = titles
  )
}

# Pool numeric values feeding a position axis: the channel itself plus, for
# rule layers, the matching intercept (which may be a constant in `params`), the
# segment endpoint (`<channel>end`), and any `<channel>min`/`<channel>max`
# extent (e.g. a smooth's confidence ribbon).
.axis_pool <- function(resolved, channel, intercept) {
  vs <- list()
  for (L in resolved) {
    # the discrete positions of the rows removed before the stat train the
    # axis too, ahead of the layer's own so a factor keeps its level order
    # (`.discrete_seen()`)
    seen <- L$discrete_seen[[channel]]
    if (!is.null(seen)) {
      vs <- c(vs, list(seen))
    }
    # a count of a binned axis's bins trains on the rows' values, not the
    # bin centres it draws at (`.stat_count_binned()`)
    v <- L$binned_seen[[channel]] %||% L$values[[channel]]
    if (is.null(v)) {
      # (an intercept: it does not decide the axis type,
      # `.time_with_numbers()`)
      v <- L$values[[intercept]] %||% L$params[[intercept]]
      if (!is.null(v)) {
        attr(v, "vp_intercept") <- TRUE
      }
    }
    if (!is.null(v)) {
      vs <- c(vs, list(v))
    }
    # Segment/edge endpoints extend the axis just like the start coordinate, so
    # a segment-only plot derives its domain from both ends (not just `x`/`y`).
    end <- L$values[[paste0(channel, "end")]]
    if (!is.null(end)) {
      vs <- c(vs, list(end))
    }
    lo <- L$values[[paste0(channel, "min")]]
    hi <- L$values[[paste0(channel, "max")]]
    if (!is.null(lo)) vs <- c(vs, list(lo, hi))
  }
  if (length(vs)) vs else NULL
}

# Native-coordinate extent a density-shape mark (violin/ridgeline/halfeye) will
# draw along one axis, so scale training can widen the panel to fit it. These
# marks draw the kernel densities their stats estimate, which extend past the
# raw data (the density support is padded ~3 bandwidths), and a ridge
# additionally rises `scale * band` above its category baseline -- none of
# which the raw-data axis pool sees. `sc` is the trained scale of axis `aes`;
# the result is `c(lo, hi)` in that scale's *native* (transformed) coordinates,
# or `NULL` when the mark does not extend the axis. The densities are the ones
# the emitters draw (`.footprint_support()`), so the trained domain matches
# what is drawn -- also on a log/sqrt axis.
.mark_footprint <- function(L, aes, sc) {
  # the mark registry's `footprint` for the mark
  fn <- .mark_fn(.mark_spec(L$mark), "footprint")
  if (is.null(fn)) NULL else fn(L, aes, sc)
}

# The native extent of the densities density layer `L` draws on its trained
# value scale `sc`: a violin's (`.violin_dens()`) and a half-eye's slabs'
# (`.slab_dens()`) supports, or the range a ridgeline's ridges share
# (`.ridge_dens()`).
.footprint_support <- function(L, sc) {
  if (identical(L$mark, "ridgeline")) {
    return(attr(.ridge_dens(L, sc, .dist_cells(L, "y")), "range"))
  }
  cells <- .dist_cells(L, .dist_axes(.dist_orient(L))[["cat"]])
  dens <- if (identical(L$mark, "violin")) {
    .violin_dens(L, sc, cells)$dens
  } else {
    .slab_dens(L, sc, cells)
  }
  .finite_range(unlist(lapply(dens, function(d) d$x)))
}

# The category positions of `cats` on discrete axis `aes`, widened by `lo` and
# `hi` bands (a nudge along a discrete axis shifts every category, in bands).
.footprint_cats <- function(L, sc, aes, cats, lo, hi) {
  nud <- L$nudge_native[[aes]] %||% 0
  pos <- sc$map(.cat_values(cats, .cat_levels(cats))) + nud
  # every row censored: no category to extend the axis
  if (!length(pos)) {
    return(NULL)
  }
  band <- sc$band_width %||% .resolution(sc$map(cats))
  c(min(pos) - lo * band, max(pos) + hi * band)
}

.footprint_violin <- function(L, aes, sc) {
  # a violin's value axis is y, or x when it is horizontal
  ax <- .dist_axes(.dist_orient(L))
  if (identical(aes, ax[["val"]])) {
    return(.footprint_support(L, sc))
  }
  .footprint_cats(
    L,
    sc,
    aes,
    L$values[[ax[["cat"]]]],
    .VIOLIN_HALFWIDTH,
    .VIOLIN_HALFWIDTH
  )
}

.footprint_halfeye <- function(L, aes, sc) {
  ax <- .dist_axes(.dist_orient(L))
  if (identical(aes, ax[["val"]])) {
    return(.footprint_support(L, sc))
  }
  # one-sided slab: extends to the right of (or above) each tick by its width
  .footprint_cats(
    L,
    sc,
    aes,
    L$values[[ax[["cat"]]]],
    0,
    L$stat_params$scale %||% .SLAB_WIDTH
  )
}

.footprint_ridgeline <- function(L, aes, sc) {
  if (identical(aes, "x")) {
    return(.footprint_support(L, sc))
  }
  # a ridge rises `height * band` above its category baseline
  nud <- L$nudge_native[[aes]] %||% 0
  pos <- sc$map(.cat_values(L$values$y, .cat_levels(L$values$y))) + nud
  if (!length(pos)) {
    return(NULL)
  }
  band <- sc$band_width %||% 1
  c(min(pos), max(pos) + (L$stat_params$height %||% .RIDGE_HEIGHT) * band)
}

# The range of the finite values of `x`, or NULL when there are none.
.finite_range <- function(x) {
  x <- x[is.finite(x)]
  if (length(x)) range(x) else NULL
}

# Grow a native domain to cover `ext`, keeping its orientation: a descending
# domain (a reversed axis, or explicit `c(hi, lo)` limits) stays descending.
.union_domain <- function(domain, ext) {
  out <- range(c(domain, ext))
  if (length(domain) == 2L && domain[1] > domain[2]) rev(out) else out
}

# Train one position axis: the data/intercept/extent pool through
# `.train_position()`, then widen the domain so any violin/ridgeline/halfeye
# layer's drawn footprint is not clipped. The widening only ever grows a domain,
# and is skipped when the user pinned this axis's limits (`coord_*(xlim=/ylim=)`
# or a scale `limits=`), since explicit limits are intentional cropping that must
# win. Breaks were picked for the raw data range, so a widened axis is re-broken
# over the drawn extent (`.rebreak_widened()`) -- else the density tails run past
# the last labelled tick. The single entry point for both the shared scales and
# free facet scales. `fit_ctx` is the date-break fit's context
# (`.axis_label_fit()`); FALSE fits no breaks to the panel.
.train_axis <- function(
  spec,
  resolved,
  aes,
  title,
  include_zero = FALSE,
  lim = NULL,
  values = .axis_pool(resolved, aes, paste0(aes, "intercept")),
  fit_ctx = NULL
) {
  scalespec <- .scale_for(spec, aes)
  # `breaks = NULL` trains the axis as usual and then drops its breaks: no
  # ticks, labels or grid lines, as in ggplot2.
  hidden <- .breaks_hidden(scalespec)
  scalespec <- .breaks_computed(scalespec)
  # A labelling function on numbers drawn as categories gets the numbers, as
  # in ggplot2 (`.discrete_axis_labels()`).
  if (
    !is.null(scalespec) &&
      is.function(scalespec@labels) &&
      any(vapply(
        resolved,
        function(L) any(L$discrete_numbers %in% .DIAG_POS_CHANNELS[[aes]]),
        logical(1)
      ))
  ) {
    attr(scalespec, "vp_numeric_levels") <- TRUE
  }
  fit <- if (!isFALSE(fit_ctx)) .axis_label_fit(spec, aes, fit_ctx)
  co <- .coord_of(spec)
  # (coord_polar() drops the default padding, and coord_radial(expand =
  # FALSE) a scale's own too: `.polar_unpad()`)
  data_breaks <- identical(co@kind, "sf") ||
    .has_sf_layer(spec) ||
    (identical(co@kind, "polar") &&
      !isTRUE(co@expand) &&
      is.null(lim) &&
      (isTRUE(co@radial) || is.null(scalespec) || is.null(scalespec@expand)))
  pad_ends <- if (data_breaks) c(FALSE, FALSE) else .coord_expand_ends(co, aes)
  pad_trans <- .coord_pad_trans(co, aes)
  caps <- .time_caps_mark()
  sc <- .train_position(
    aes,
    values,
    scalespec,
    title,
    include_zero,
    lim,
    fit,
    pad_ends,
    pad_trans
  )
  # Bars and box plots on a continuous x, and tiles / rasters on either axis,
  # reach half a cell past their centres: train on those edges too, as
  # ggplot2 does, so the end bars, boxes and tiles are not clipped.
  ext <- .mark_extent_data(
    sc,
    resolved,
    aes,
    scalespec,
    lim,
    polar = identical(.coord_of(spec)@kind, "polar") &&
      identical(aes, .coord_of(spec)@theta)
  )
  if (!is.null(ext)) {
    values <- c(values, list(ext))
    # (the axis is drawn from this second training)
    .drop_time_caps(caps)
    sc <- .train_position(
      aes,
      values,
      scalespec,
      title,
      include_zero,
      lim,
      fit,
      pad_ends,
      pad_trans
    )
  }
  sc <- .widen_for_footprints(
    sc,
    spec,
    resolved,
    aes,
    values,
    scalespec,
    title,
    lim
  )
  # Bars and tiles wider than their band widen a discrete Cartesian axis past
  # its half band, as ggplot2 trains a discrete scale's continuous range on
  # their edges (the polar axes span their bars in `.polar_unpad()`).
  if (
    isTRUE(sc$discrete) &&
      is.null(lim) &&
      !identical(.coord_of(spec)@kind, "polar")
  ) {
    ext <- .discrete_bar_extent(sc, resolved, aes)
    if (!is.null(ext)) {
      sc <- .scale_set(sc, domain = .union_domain(sc$domain, ext))
    }
  }
  sc <- .coord_unexpand(sc, spec, resolved, aes, lim, include_zero)
  sc <- .polar_unpad(sc, spec, resolved, aes, lim)
  # A discrete or date/time axis takes its secondary axis here, from its
  # final breaks and domain (a continuous one trained its own with them).
  if (isTRUE(sc$discrete) || !is.null(sc$time_unit)) {
    sec_spec <- .sec_axis_of(scalespec)
    if (!is.null(sec_spec)) {
      sec <- if (isTRUE(sc$discrete)) {
        .train_sec_discrete(sec_spec, sc, aes)
      } else {
        .train_sec_time(sec_spec, sc, .time_proto(values, scalespec, sc), aes)
      }
      sc <- .scale_set(sc, sec = .attach_sec_guide(sec, sec_spec, scalespec))
    }
  }
  # Infinite positions land on the (final) panel edge.
  if (!isTRUE(sc$discrete)) {
    sc <- .scale_set(
      sc,
      map = .inf_to_edge(sc$map, sc$domain, .pool_numbers(values))
    )
  }
  if (hidden) {
    sc <- .scale_set(sc, breaks = numeric(0), labels = character(0))
    # a duplicate secondary axis derives its breaks from the primary's
    sec <- .sec_axis_of(scalespec)
    if (!is.null(sc$sec) && isTRUE(sec@dup) && is.null(sec@breaks)) {
      sc$sec$breaks <- numeric(0)
      sc$sec$labels <- character(0)
    }
  }
  .attach_axis_guide(sc, scalespec)
}

# Train the legend scale of registry row `e` (its trainer). A scale with
# hidden breaks (`breaks = NULL`) trains as usual but draws no legend, as in
# ggplot2; the marks keep the mapping.
.train_aes_scale <- function(e, spec, resolved, titles) {
  resolved <- lapply(resolved, .drop_undrawn_values)
  hidden <- .breaks_hidden(.scale_for(spec, e$name))
  if (hidden) {
    spec@scales <- lapply(spec@scales, .breaks_computed)
  }
  sc <- .aes_trainer(e)(spec, resolved, titles = titles)
  if (hidden && !is.null(sc)) {
    sc <- .scale_set(sc, no_guide = TRUE)
  }
  sc
}

# The extent along position axis `aes` of the marks drawn wider than their
# centres, in data units: bars along their category axis, x or (horizontal
# bars) y (`mark_bar()`, `mark_histogram()`, ...: each
# bar's centre +/- half its width, computed in native units exactly as
# `.emit_bar()` places and sizes it via `.bar_geometry()`, after any dodge), and
# tiles and rasters on x and y (each cell's centre +/- half its width / height,
# as `.emit_tile()` / `.emit_raster()` size them), and error bars' caps and
# cross-bars' boxes along their category axis (`.errorbar_geometry()`) --
# ggplot2 trains on these xmin/xmax/ymin/ymax edges too. The native extent is
# taken back through the transform's inverse (a date axis keeps its class).
# NULL when there are no such marks, the axis is discrete or binned (cells fill
# their bands), or the user pinned the limits, which must win. On the angle
# of a polar coord (`polar`) bars fill their whole band (`.polar_bar_width()`),
# so they train on that width: a rose's outer wedges then end on the axis.
.mark_extent_data <- function(
  sc,
  resolved,
  aes,
  scalespec,
  lim,
  polar = FALSE
) {
  if (
    !aes %in% c("x", "y") ||
      isTRUE(sc$discrete) ||
      !is.null(sc$band_width) ||
      !is.null(lim) ||
      (!is.null(scalespec) && !is.null(scalespec@domain))
  ) {
    return(NULL)
  }
  ext <- NULL
  proto <- NULL
  for (L in resolved) {
    v <- L$values[[aes]]
    if (
      is.null(v) ||
        !L$mark %in%
          c("bar", "tile", "raster", "errorbar", "crossbar", "boxplot") ||
        (L$mark %in%
          c("bar", "errorbar", "crossbar") &&
          !identical(aes, .dodge_axis(L))) ||
        (identical(L$mark, "boxplot") &&
          (polar || !identical(aes, .dist_axes(.dist_orient(L))[["cat"]]))) ||
        (!is.numeric(v) && !inherits(v, c("Date", "POSIXct")))
    ) {
      next
    }
    vp <- sc$map(v)
    ok <- is.finite(vp)
    if (!any(ok)) {
      next
    }
    proto <- proto %||% v
    edges <- switch(
      L$mark,
      bar = {
        band <- .resolution(vp)
        if (polar) {
          L$params$width <- L$params$width %||% band
        }
        g <- .bar_geometry(L, vp, band, length(vp), map = sc$map)
        c(g$x[ok] - g$width[ok] / 2, g$x[ok] + g$width[ok] / 2)
      },
      errorbar = ,
      crossbar = {
        g <- .errorbar_geometry(L, vp, .resolution(vp), length(vp))
        c(g$x[ok] - g$width[ok] / 2, g$x[ok] + g$width[ok] / 2)
      },
      tile = {
        t <- .tile_native(L, aes, sc$map, length(vp))
        c(t$centre[ok] - t$size[ok] / 2, t$centre[ok] + t$size[ok] / 2)
      },
      raster = sc$map(.raster_extent(v)),
      # a box plot's boxes, `.box_width()` wide around each category, as
      # `.emit_boxplot()` draws them (its dodged boxes share that span);
      # under `varwidth = TRUE` the boxes as narrowed, placed as the emitter
      # places them (`.by_category()`)
      boxplot = {
        nud <- L$nudge_native[[aes]] %||% 0
        hw <- .box_width(L, .resolution(vp)) / 2
        if (isTRUE(L$stat_params$varwidth)) {
          cells <- .by_category(
            L,
            stats::setNames(list(sc), aes),
            aes,
            span = 2 * hw,
            rel = function(rows) L$values$.box_rel[rows[1]] %||% NA_real_
          )
          at <- vapply(cells, function(cl) cl$centre, 1) + nud
          half <- hw * vapply(cells, function(cl) cl$share, 1)
          c(at - half, at + half)
        } else {
          at <- vp[ok] + nud
          c(at - hw, at + hw)
        }
      }
    )
    ext <- range(c(ext, edges), finite = TRUE)
  }
  if (is.null(ext)) {
    return(NULL)
  }
  if (!is.null(sc$time_unit)) {
    return(.as_like_time(ext, proto))
  }
  inv <- .resolve_trans(scalespec)$inverse
  out <- suppressWarnings(inv(ext))
  if (all(is.finite(out))) out
}

# The native extent along discrete position axis `aes` (trained scale `sc`)
# of the bars, error bars and cross-bars on it: each one's centre +/- half its
# width, after any dodge, as `.emit_bar()` / `.emit_errorbar()` place them on
# the unit band; and of the tiles on it, on either axis, each one's centre +/-
# half its width or height, as `.emit_tile()` sizes it; and of any other
# mark nudged along it (`.nudge_native()`), its shifted positions. NULL when
# there are none.
.discrete_bar_extent <- function(sc, resolved, aes) {
  ext <- NULL
  for (L in resolved) {
    v <- L$values[[aes]]
    if (is.null(v) || !L$n) {
      next
    }
    nud <- L$nudge_native[[aes]]
    if (identical(L$mark, "tile")) {
      t <- .tile_native(L, aes, sc$map, L$n)
      t$centre <- t$centre + (nud %||% 0)
      ok <- is.finite(t$centre) & is.finite(t$size)
      if (!any(ok)) {
        next
      }
      ext <- range(
        c(ext, t$centre[ok] - t$size[ok] / 2, t$centre[ok] + t$size[ok] / 2),
        finite = TRUE
      )
      next
    }
    # a mark nudged along the axis reaches its shifted positions
    ranged <- L$mark %in%
      c("bar", "errorbar", "crossbar") &&
      identical(aes, .dodge_axis(L))
    if (!is.null(nud) && !ranged && .nudges_native(L)) {
      ext <- range(c(ext, rep_len(sc$map(v), L$n) + nud), finite = TRUE)
      next
    }
    # a box plot, interval or bracket nudged along its category axis reaches
    # its shifted centres, a box plot its boxes' edges (`.emit_boxplot()`);
    # violins, half-eyes and ridgelines widen it by their footprint
    # (`.mark_footprint()`)
    if (!is.null(nud) && L$mark %in% c("boxplot", "interval", "signif")) {
      hw <- if (identical(L$mark, "boxplot")) .box_width(L) / 2 else 0
      at <- sc$map(v) + nud
      ext <- range(c(ext, at - hw, at + hw), finite = TRUE)
      next
    }
    if (!ranged) {
      next
    }
    vp <- rep_len(sc$map(v), L$n)
    if (!identical(L$mark, "bar")) {
      vp <- vp + (nud %||% 0)
    }
    ok <- is.finite(vp)
    if (!any(ok)) {
      next
    }
    g <- if (identical(L$mark, "bar")) {
      .bar_geometry(L, vp, 1, L$n, map = sc$map)
    } else {
      .errorbar_geometry(L, vp, 1, L$n)
    }
    ok <- ok[seq_along(g$x)] & is.finite(g$x) & is.finite(g$width)
    ext <- range(
      c(ext, g$x[ok] - g$width[ok] / 2, g$x[ok] + g$width[ok] / 2),
      finite = TRUE
    )
  }
  ext
}

# The footprint widening of `.train_axis()` (see there).
.widen_for_footprints <- function(
  sc,
  spec,
  resolved,
  aes,
  values,
  scalespec,
  title,
  lim
) {
  explicit <- !is.null(lim) ||
    (!is.null(scalespec) && !is.null(scalespec@domain))
  if (explicit || !is.numeric(sc$domain)) {
    return(sc)
  }
  drawn <- NULL # native extent of every footprint
  for (L in resolved) {
    if (is.null(.mark_spec(L$mark)$footprint)) {
      next
    }
    ext <- .mark_footprint(L, aes, sc)
    if (!is.null(ext) && all(is.finite(ext))) {
      sc <- .scale_set(sc, domain = .union_domain(sc$domain, ext))
      drawn <- range(c(drawn, ext))
    }
  }
  if (!is.null(drawn)) {
    sc <- .rebreak_widened(sc, drawn, aes, values, scalespec, title)
  }
  sc
}

# Re-pick a continuous axis's breaks (labels, secondary axis) for the extent a
# density footprint widened it to. `drawn` is that footprint in native units; it
# goes back to data units through the transform's inverse and is unioned with the
# data range, then the axis is re-trained over that range as fixed limits, and
# only its breaks/labels/secondary axis are kept -- the (already widened) domain
# is left alone. A no-op for user-set `breaks` (taken as given), date/time axes,
# discrete axes, and a transform without an inverse.
.rebreak_widened <- function(sc, drawn, aes, values, scalespec, title) {
  if (
    isTRUE(sc$discrete) ||
      !is.null(sc$time_unit) ||
      (!is.null(scalespec) && !is.null(scalespec@breaks))
  ) {
    return(sc)
  }
  inv <- .resolve_trans(scalespec)$inverse
  if (is.null(inv)) {
    return(sc)
  }
  rng <- range(c(sc$data_range, suppressWarnings(inv(drawn))))
  if (!all(is.finite(rng))) {
    return(sc)
  }
  wide <- .train_position(aes, values, scalespec, title, lim = rng)
  .scale_set(sc, breaks = wide$breaks, labels = wide$labels, sec = wide$sec)
}

# Train all scales the plot needs: x, y (position), colour, and size. Bars force
# their value axis (y, or x for horizontal bars) to include the zero baseline.
.train_scales <- function(
  spec,
  resolved,
  titles = .plot_titles(spec, resolved)
) {
  # an aesthetic a mark does not draw trains no scale and keys no legend
  resolved <- lapply(resolved, .drop_undrawn_values)
  zero_base <- c(x = .needs_zero(resolved, "x"), y = .needs_zero(resolved, "y"))
  co <- .coord_of(spec)
  xs <- .axis_pool(resolved, "x", "xintercept")
  ys <- .axis_pool(resolved, "y", "yintercept")
  # A rug draws on whichever axes it has, so `mark_rug(x = )` alone trains an
  # empty y axis (as ggplot2 does) instead of asking for a y encoding. So does
  # a plot of reference rules (and rugs) alone, as the rules span the whole
  # panel: `mark_rule(x = )` draws its vertical rules over an empty y axis.
  # Any other layer with no y still asks for one.
  marks <- vapply(resolved, function(L) L$mark, character(1))
  spans <- "rug" %in%
    marks ||
    (length(marks) > 0L && all(marks %in% c("rug", "rule")))
  blank <- NULL
  if (spans && xor(is.null(xs), is.null(ys))) {
    blank <- if (is.null(xs)) "x" else "y"
    if (is.null(xs)) xs <- list(numeric(0)) else ys <- list(numeric(0))
  }
  if (is.null(xs) || is.null(ys)) {
    miss <- c("x", "y")[c(is.null(xs), is.null(ys))]
    cli::cli_abort(
      "No layer maps {.field {miss}}; every plot needs an {.field x} and a {.field y} position."
    )
  }
  # The legend scales first: they never read the position scales, and the
  # date-break fit of the axes takes the legends' width off the panel.
  # Then the vertical axis, whose label gutter the horizontal axis's fit also
  # subtracts.
  # Each registered scale by its trainer, then its guides() override
  # (guide = "none" / guide_legend()), else the default guide of a binned
  # colour scale (`.default_guide()`).
  aes_sc <- list()
  for (e in .AES_REGISTRY) {
    if (is.null(e$trainer)) {
      next
    }
    aes_sc[e$name] <- list(.train_legend_scale(e, spec, resolved, titles))
  }
  flip <- identical(co@kind, "flip")
  va <- if (flip) "x" else "y"
  ha <- if (flip) "y" else "x"
  # (a date axis down the panels beside a numeric one across fits its
  # breaks to the panels' height, which the horizontal axis's label row
  # takes from, so that axis is trained first)
  is_time <- function(aes) {
    ss <- .scale_for(spec, aes)
    vals <- if (identical(aes, "x")) xs else ys
    (!is.null(ss) && ss@type %in% c("date", "datetime", "time")) ||
      any(vapply(vals, inherits, NA, c("Date", "POSIXct", "hms")))
  }
  # (a free axis is drawn from each panel's own scale: its pooled one is
  # fitted only when the other axis is a date or time axis, whose fit
  # lays its labels out)
  pooled_only <- function(aes) {
    identical(.resolve_for(spec, aes), "independent") &&
      !is_time(if (identical(aes, "x")) "y" else "x")
  }
  train <- function(aes, scales_so_far) {
    .train_axis(
      spec,
      resolved,
      aes,
      titles$title[[aes]],
      include_zero = zero_base[[aes]],
      lim = if (identical(aes, "x")) co@xlim else co@ylim,
      values = if (identical(aes, "x")) xs else ys,
      fit_ctx = if (!pooled_only(aes)) {
        function() .axis_fit_ctx(spec, scales_so_far, titles, flip)
      } else {
        FALSE
      }
    )
  }
  first <- if (is_time(va) && !is_time(ha)) c(ha, va) else c(va, ha)
  pos <- list()
  for (aes in first) {
    pos[[aes]] <- train(aes, c(aes_sc, pos))
  }
  scales <- list(x = pos$x, y = pos$y)
  if (!is.null(blank)) {
    # The empty axis keeps what the user asked of it: limits (a scale's or the
    # coord's) keep their breaks, a `labs()` / scale name keeps the title.
    ss <- .scale_for(spec, blank)
    has_lim <- (!is.null(ss) && !is.null(ss@domain)) ||
      !is.null(if (identical(blank, "x")) co@xlim else co@ylim)
    if (!has_lim) {
      scales[[blank]] <- .scale_set(
        scales[[blank]],
        breaks = numeric(0),
        labels = character(0)
      )
    }
    if (is.null(titles$named[[blank]])) {
      scales[[blank]] <- .scale_set(scales[[blank]], name = NULL)
    }
  }
  # The registered scales follow x and y, in registry (legend) order; an
  # untrained one stays as a NULL entry so every key is always present.
  scales <- c(scales, aes_sc)
  if (identical(.fill_series_aes(scales), "fill")) {
    scales$fill$series_aes <- "fill"
  }
  scales
}

# The legend (non-position) scale of registry row `e` trained on `resolved`
# as `.train_scales()` trains it: by its trainer (`.train_aes_scale()`), with
# its guides() override, else the default guide of a binned colour scale
# (`.default_guide()`), and the key styles its legend takes from the layers.
.train_legend_scale <- function(e, spec, resolved, titles) {
  sc <- .train_aes_scale(e, spec, resolved, titles)
  # Blank layers (`expand_limits()`) widen the scale but draw nothing, so a
  # scale that only they map keys no legend, and they take no part in the
  # key styles below.
  resolved <- Filter(function(L) !identical(L$mark, "blank"), resolved)
  if (!is.null(sc) && !.aes_mapped_by(resolved, e)) {
    sc <- .scale_set(sc, no_guide = TRUE)
  }
  ss <- .scale_for(spec, e$name)
  g <- (if (!is.null(ss)) ss@guide) %||% .default_guide(sc)
  if (!is.null(sc) && !is.null(g)) {
    sc <- .apply_guide(sc, g)
  }
  if (!is.null(sc) && e$guide %in% .KEY_ALPHA_GUIDES && is.null(sc$key_alpha)) {
    sc <- .with_key_alpha(sc, e, resolved)
  }
  if (!is.null(sc) && e$guide %in% c("color", "size", "shape", "alpha")) {
    kp <- .key_point_for_aes(
      Filter(function(L) .aes_serves_mark(e, L$mark), resolved),
      e$aliases[[1]]
    )
    if (!is.null(kp)) {
      sc <- .scale_set(sc, key_point = kp)
    }
  }
  # A size, line-width or line-type legend of label layers keys boxed
  # labels, as ggplot2's `draw_key_label()` does, in the layer's style.
  if (!is.null(sc) && e$guide %in% .KEY_LABEL_GUIDES) {
    served <- Filter(function(L) .aes_serves_mark(e, L$mark), resolved)
    if (identical(.key_glyph_for_aes(served, e$aliases[[1]]), "label")) {
      kl <- .key_style_for_aes(served, e$aliases[[1]])$label
      sc <- .scale_set(sc, key_label = kl)
    }
  }
  # a line-width or line-type legend of filled marks keys what they draw
  if (!is.null(sc) && e$guide %in% c("linewidth", "linetype")) {
    kf <- .key_fill_for_aes(
      Filter(function(L) .aes_serves_mark(e, L$mark), resolved),
      e$aliases[[1]]
    )
    if (!is.null(kf)) {
      sc <- .scale_set(sc, key_fill = kf)
    }
  }
  # the layer ink of a line / alpha key
  if (!is.null(sc) && e$guide %in% .KEY_INK_GUIDES) {
    ki <- .key_ink_for_aes(
      Filter(function(L) .aes_serves_mark(e, L$mark), resolved),
      e$aliases[[1]]
    )
    if (!is.null(ki)) {
      sc <- .scale_set(sc, key_ink = ki)
    }
  }
  sc
}

# Does a layer of `resolved` map an aesthetic of registry row `e`?
.aes_mapped_by <- function(resolved, e) {
  any(vapply(
    resolved,
    function(L) any(e$aliases %in% names(L$values)),
    logical(1)
  ))
}

# `scales` with the legend scales fed by the channels `changed` trained again
# on `resolved` (`.train_legend_scale()`): after a box plot's summary was
# computed again from its trained position scale (`.box_refit()`), its
# `after_stat()` channels hold new values, which the legends must cover. The
# position scales are kept.
.retrain_legend_scales <- function(scales, spec, resolved, changed, titles) {
  resolved <- lapply(resolved, .drop_undrawn_values)
  for (e in .AES_REGISTRY) {
    if (is.null(e$trainer) || !any(e$aliases %in% changed)) {
      next
    }
    scales[e$name] <- list(.train_legend_scale(e, spec, resolved, titles))
  }
  if (identical(.fill_series_aes(scales), "fill")) {
    scales$fill$series_aes <- "fill"
  }
  scales
}

# The legends whose point / line keys take a layer's constant alpha;
# a discrete colour scale reads its own in `.train_colour()`.
.KEY_ALPHA_GUIDES <- c(
  "color",
  "size",
  "shape",
  "linewidth",
  "edge_width",
  "linetype"
)

# The legends whose keys are label boxes when only label layers map them.
.KEY_LABEL_GUIDES <- c("size", "linewidth", "linetype")

# The legends whose keys draw in their layer's ink (`.key_ink_for_aes()`):
# line keys and the alpha legend's points.
.KEY_INK_GUIDES <- c("linewidth", "edge_width", "linetype", "alpha")

# `sc` with the `key_alpha` (`.key_alpha_for_aes()`) of the layers registry row
# `e` serves, read on the scale's channel (`linewidth` for the edge widths).
.with_key_alpha <- function(sc, e, resolved) {
  served <- Filter(function(L) .aes_serves_mark(e, L$mark), resolved)
  ka <- .key_alpha_for_aes(served, e$aliases[[1]])
  if (is.null(ka)) sc else .scale_set(sc, key_alpha = ka)
}

# The namespace of a discrete (or binned) fill legend's interactive series keys
# ("<aes>:<level>", see `.legend_series_key()`): "fill", naming the aesthetic
# its entries stand for, unless the fill legend merges with a discrete or
# binned colour legend (the same title and keys), when the one merged legend
# keys "color:<level>" for the layers of both.
.fill_series_aes <- function(scales) {
  cs <- scales$color
  fs <- scales$fill
  if (is.null(fs)) {
    return("color")
  }
  merged <- !is.null(cs) &&
    cs$type %in% c("discrete", "binned") &&
    fs$type %in% c("discrete", "binned") &&
    identical(cs$name, fs$name) &&
    identical(cs$levels, fs$levels) &&
    identical(cs$labels, fs$labels)
  if (merged) "color" else "fill"
}

# Did a continuous legend scale see no finite value, and no limits to show
# instead? `v` is the pooled values with the non-finite ones dropped.
.all_missing <- function(v, scalespec) {
  !length(v) && (is.null(scalespec) || is.null(scalespec@domain))
}

# A scale's `oob` (out-of-bounds) handler as a `function(x, range)`, or NULL
# when the scale keeps its default. The strings name scales' handlers:
# "censor" (outside values become NA), "squish" (clamped to the limits),
# "keep" (left alone). Infinite values pass all three, as in scales.
.oob_fun <- function(scalespec) {
  oob <- if (!is.null(scalespec)) scalespec@oob else NULL
  if (is.null(oob) || is.function(oob)) {
    return(oob)
  }
  switch(
    oob,
    censor = scales::oob_censor,
    squish = scales::oob_squish,
    keep = scales::oob_keep
  )
}

# Explicit continuous position limits `lim` in data units, an `NA` end
# (`ylim(0, NA)`, `scale_*(limits = c(NA, hi))`) filled from the data `raw`.
# As in ggplot2 the fill happens in the transformed space of `tr`
# (`.resolve_trans()`; NULL for a time axis): the first end takes the low end
# of the transformed data range, the second its high end. So on a reversed
# axis `limits = c(40, NA)` reaches down to the smallest value, not up to the
# largest. Partial limits on a reversed axis come back in increasing
# order, so the axis is drawn reversed, as ggplot2 draws it. Given limits are
# taken verbatim (a descending `c(hi, lo)` reverses the axis), except on a
# reversed scale, where they are sorted.
.fill_limits <- function(lim, raw, tr) {
  ul <- as.numeric(lim)
  flip <- isTRUE(tr$flip)
  # On a reversed scale the limits are sorted first, as ggplot2 sorts them
  # in the transformed space, so `c(40, 5)` reverses the axis as `c(5, 40)`
  # does instead of undoing the reverse.
  if (!anyNA(ul)) {
    return(if (flip) sort(ul) else ul)
  }
  if (flip) {
    fwd <- inv <- function(x) -x
  } else if (is.function(tr$transform) && is.function(tr$inverse)) {
    fwd <- tr$transform
    inv <- tr$inverse
  } else {
    fwd <- inv <- identity
  }
  tv <- suppressWarnings(fwd(as.numeric(raw)))
  tr_r <- suppressWarnings(range(tv, finite = TRUE))
  tl <- suppressWarnings(fwd(ul))
  tl[is.na(ul)] <- tr_r[is.na(ul)]
  out <- ul
  out[is.na(ul)] <- suppressWarnings(inv(tl[is.na(ul)]))
  if (flip) sort(out) else out
}

# A position scale's `oob` handler (`.oob_fun()`). Without one it censors, as
# in ggplot2: a value outside the limits becomes `NA` and is not drawn.
.pos_oob_fun <- function(scalespec) {
  .oob_fun(scalespec) %||% scales::oob_censor
}

# Wrap a position scale's data -> native map with its `oob` handler
# (`.pos_oob_fun()`), applied in data space against the scale's limits `rng`
# (filled, `.fill_limits()`), when the handler moves values (`"squish"`).
# The map never censors: a value the handler would make `NA` keeps its
# place. Censoring happens on the data, once, where `.position_oob()`
# decides it (`.censored_position_rows()` before the stat, a path's gaps,
# `.censored_elements()` after it), so a mark's own geometry (a raster's
# edge, a bin or a contour a hair past a limit) never goes missing at draw
# time. Without limits nothing is out of bounds.
.oob_wrap <- function(map, scalespec, rng) {
  force(map)
  if (is.null(rng)) {
    return(map)
  }
  oob <- .pos_oob_fun(scalespec)
  if (identical(oob, scales::oob_keep) || identical(oob, scales::oob_censor)) {
    return(map)
  }
  lims <- sort(as.numeric(rng))
  function(v) {
    v <- as.numeric(v)
    moved <- suppressWarnings(as.numeric(oob(v, range = lims)))
    if (length(moved) != length(v)) {
      return(map(v))
    }
    gone <- is.na(moved) & !is.na(v)
    moved[gone] <- v[gone]
    map(moved)
  }
}

# A continuous position map that puts an infinite data position on the panel
# edge: `x = Inf` is the right edge, `-Inf` the left (under a reverse
# transform, mirrored), as ggplot2 does where the transform maps the
# infinity to one. Where it does not (log of -Inf, exp of -Inf, either end
# of the reciprocal) the infinity goes to the edge the transform runs
# towards, where ggplot2 draws at the transform's finite value (0) instead.
# Only infinite *data* moves: a finite value a transform cannot represent (0
# on a log axis) stays non-finite, so the marks and density estimates that
# drop it still do. `domain` is the final native domain; `data` the axis's
# finite data values (data units), around which the direction of a
# transform with no infinite end is read.
.inf_to_edge <- function(map, domain, data = NULL) {
  force(map)
  lo <- min(domain)
  hi <- max(domain)
  dir <- NULL
  direction <- function() {
    if (is.null(dir)) {
      dir <<- .inf_map_direction(map)
      if (is.na(dir)) {
        dir <<- .map_direction_at(map, data)
      }
    }
    dir
  }
  function(x) {
    out <- map(x)
    # a date, date-time, time of day (`hms`) or other `difftime` is not
    # `is.numeric()`, but its infinities are positions all the same
    xv <- if (is.numeric(x) || inherits(x, c("Date", "POSIXt", "difftime"))) {
      unclass(x)
    }
    inf <- is.numeric(xv) & !is.na(xv) & is.infinite(xv)
    if (any(inf) && is.numeric(out)) {
      # A transform with no value at one end (log or sqrt of -Inf) maps that
      # infinity to NaN, and one with no infinite end (the reciprocal, whose
      # ends both map to 0) to a finite value: either goes to the edge the
      # transform runs towards, which `map(c(-Inf, Inf))` shows at the other
      # end, or else the data's range does.
      lost <- inf & (is.na(out) | is.finite(out))
      if (any(lost) && !is.na(direction())) {
        out[lost] <- sign(xv[lost]) * direction() * Inf
      }
      # (both sides are chosen before either moves: on an axis of negative
      # values the high edge is itself below 0)
      up <- inf & !is.na(out) & out > 0
      down <- inf & !is.na(out) & out < 0
      out[up] <- hi
      out[down] <- lo
    }
    out
  }
}

# The direction a position map runs at the data values `data` (data
# units): 1 where it increases, -1 where it decreases, NA when that is not
# known. It is read over a small step around the value nearest the data's
# median that the map sends to finite positions, so a transform with a pole
# (the reciprocal at 0) is read on the data's side of it.
.map_direction_at <- function(map, data) {
  data <- suppressWarnings(as.numeric(data))
  data <- unique(data[is.finite(data)])
  if (!length(data)) {
    return(NA_real_)
  }
  mid <- stats::median(data)
  for (at in utils::head(data[order(abs(data - mid))], 5L)) {
    step <- max(abs(at), 1) * 1e-6
    ends <- tryCatch(
      suppressWarnings(as.numeric(map(at + c(-step, 0, step)))),
      error = function(e) NULL
    )
    if (length(ends) == 3L && all(is.finite(ends)) && ends[3] != ends[1]) {
      return(sign(ends[3] - ends[1]))
    }
  }
  NA_real_
}

# The finite numbers among a position's pooled values `values` (a list of
# vectors, `.axis_pool()`): plain numbers only.
.pool_numbers <- function(values) {
  out <- unlist(
    lapply(values, function(v) if (is.numeric(v) && !is.object(v)) v),
    use.names = FALSE
  )
  out <- suppressWarnings(as.numeric(out))
  out[is.finite(out)]
}

# Whether the position map `map` runs up (1) or down (-1) as its data value
# grows, read from where it sends -Inf and Inf; NA when it sends neither to
# an infinity.
.inf_map_direction <- function(map) {
  ends <- tryCatch(suppressWarnings(map(c(-Inf, Inf))), error = function(e) {
    NULL
  })
  if (!is.numeric(ends) || length(ends) != 2L) {
    return(NA_real_)
  }
  if (is.infinite(ends[2])) {
    sign(ends[2])
  } else if (is.infinite(ends[1])) {
    -sign(ends[1])
  } else {
    NA_real_
  }
}
