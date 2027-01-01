#' @include spec-serialize.R
NULL

# ---------------------------------------------------------------------------
# Vega-Lite interop.
#
# `spec_to_vegalite()` / `spec_from_vegalite()` translate a vellumplot spec IR
# to and from a Vega-Lite specification. Both engines are layered grammars of
# graphics, so the encoding-level mapping is direct; the bridge covers a
# documented subset and *reports* what it cannot map (a warning listing dropped
# features) rather than silently diverging. See the "Vega-Lite interoperability"
# vignette for the coverage table.
# ---------------------------------------------------------------------------

# vellumplot marks and Vega-Lite mark types map through the `vl` fields of
# the mark registry (`.mark_vl()`, `.mark_from_vl()`); a pie or donut, a bar
# around a polar circle, is Vega-Lite's arc (`.vl_pie_layer()`).

# Vega-Lite's step interpolations of a line -> `mark_step()` directions (the
# export writes the inverse).
.VL_STEP_DIRECTION <- c(`step-after` = "hv", `step-before` = "vh", step = "mid")

# vellumplot aesthetic <-> Vega-Lite encoding channel.
.VL_CHANNEL <- c(
  x = "x",
  y = "y",
  color = "color",
  fill = "color",
  size = "size",
  shape = "shape",
  alpha = "opacity",
  label = "text",
  group = "detail",
  xmin = "x",
  xmax = "x2",
  ymin = "y",
  ymax = "y2"
)
.VL_CHANNEL_INV <- c(
  x = "x",
  y = "y",
  x2 = "xmax",
  y2 = "ymax",
  color = "color",
  fill = "fill",
  stroke = "color",
  size = "size",
  shape = "shape",
  opacity = "alpha",
  text = "label",
  detail = "group"
)

# transform name <-> Vega-Lite scale type.
.VL_SCALE_TYPE <- c(
  log10 = "log",
  log = "log",
  log2 = "log",
  sqrt = "sqrt",
  identity = "linear"
)

# vellumplot aesthetic <-> the Vega-Lite channel its scale resolves on (for the
# facet-level `resolve`). `fill` shares Vega-Lite's `color` channel, as in the
# encoding map, except on a bordered point, whose `fill` and `color` are
# Vega-Lite's `fill` and `stroke` (`.resolve_to_vl()` is told so).
.VL_RESOLVE <- c(
  x = "x",
  y = "y",
  color = "color",
  fill = "color",
  size = "size",
  shape = "shape",
  alpha = "opacity",
  linetype = "strokeDash",
  linewidth = "strokeWidth"
)
.VL_RESOLVE_INV <- c(
  x = "x",
  y = "y",
  color = "color",
  fill = "fill",
  stroke = "color",
  size = "size",
  shape = "shape",
  opacity = "alpha",
  strokeDash = "linetype",
  strokeWidth = "linewidth"
)

# Look up `key` in a named lookup vector, returning NULL (not an error) when the
# key is absent. `map[[key]]` on a named ATOMIC vector throws "subscript out of
# bounds" for a missing name, which would defeat the is.null()/%||% fallbacks the
# translator relies on to degrade gracefully (report an unmapped mark / channel /
# transform, never crash).
.vl_get <- function(map, key) {
  if (length(key) == 1L && !is.na(key) && key %in% names(map)) {
    map[[key]]
  } else {
    NULL
  }
}

# A mark's stroke width and opacity as Vega-Lite mark properties: the
# layer's constant `linewidth`, else vellumplot's default (the mark record's
# `stroke_width`; a rug's ticks take it as their `thickness`; Vega-Lite's own
# defaults differ, 2 for a line or a hollow point); and, on a point or rug
# with no alpha, opacity 1, where Vega-Lite would draw them at 0.7.
.vl_mark_style <- function(L) {
  out <- list()
  lw <- L$params$linewidth
  if (
    identical(L$mark, "point") ||
      !is.numeric(lw) ||
      length(lw) != 1L ||
      !is.finite(lw)
  ) {
    lw <- .mark_vl(L$mark, "stroke_width")
  }
  if (!is.null(lw)) {
    out[[if (identical(L$mark, "rug")) "thickness" else "strokeWidth"]] <- lw
  }
  if (
    L$mark %in%
      c("point", "rug") &&
      is.null(L$encoding$alpha) &&
      is.null(L$params$alpha)
  ) {
    out$opacity <- 1
  }
  out
}

# A mark's default colour as Vega-Lite mark properties (the mark record's
# `paint`; Vega-Lite would draw every mark in its own blue), in the theme's
# version of it (`theme`, the plot's; NULL for the light defaults) and as
# hex: `color`, which Vega-Lite applies to a filled mark's fill and a stroked
# one's stroke. A box plot fills its boxes in white and draws its whiskers,
# median and (filled) outliers in grey20, Vega-Lite's `box`, `rule`, `median`
# and `outliers` parts. A mark that maps or sets either colour gets none:
# its encoding colours it (and would lose to a box plot's parts).
.vl_mark_paint <- function(L, theme = NULL) {
  if (any(c("color", "fill") %in% .vl_layer_aes(L))) {
    return(list())
  }
  old <- .ctx_bind(.plot_ctx(NULL, theme = theme))
  on.exit(.ctx_bind(old))
  hex <- function(col, role) .vl_css_colours(.geom_paint(col, role))
  if (identical(L$mark, "boxplot")) {
    ink <- hex("grey20", "colour")
    return(list(
      box = list(fill = hex("white", "fill"), stroke = ink),
      rule = list(color = ink),
      median = list(color = ink),
      outliers = list(color = ink, filled = TRUE)
    ))
  }
  p <- .mark_vl(L$mark, "paint")
  if (is.null(p)) {
    return(list())
  }
  list(color = hex(p[[1]], p[[2]]))
}

# The aesthetics a serialised layer maps or sets that its export keeps: the
# `after_stat()` channels of a mark whose stat keeps its rows (a box plot, a
# violin; `.vl_kept_rows_mark()`) are left out, so they paint no part of it.
.vl_layer_aes <- function(L) {
  enc <- L$encoding
  if (.vl_kept_rows_mark(L$mark)) {
    enc <- Filter(function(ch) !isTRUE(ch$after_stat), enc)
  }
  c(names(enc), names(L$params))
}

# Is `mark` one whose own stat keeps its rows (`keeps_rows`: a box plot's
# summary, a violin's, ridgeline's or half-eye's density)? Its stat's
# columns exist only in the compile, so no Vega-Lite field holds them: the
# export leaves its `after_stat()` channels and tooltip out, with a note.
.vl_kept_rows_mark <- function(mark) {
  st <- if (is.character(mark) && length(mark) == 1L) .mark_stat(mark)
  !is.null(st) && isTRUE(.stat_spec(st)$keeps_rows)
}

# Is a serialised layer a pie or donut (`mark_pie()`, `mark_donut()`) that
# Vega-Lite draws as an arc: a stacked pie bar around a full polar circle,
# its values on theta = "y", in a plot with no other coordinate setting
# (`coord_radial()`'s partial arcs and inner axes have no arc equivalent).
.vl_pie_layer <- function(L, coord) {
  isTRUE(L$stat_params$pie) &&
    identical(L$mark, "bar") &&
    is.list(coord) &&
    identical(coord$kind, "polar") &&
    identical(coord$theta, "y") &&
    !isTRUE(coord$radial) &&
    is.null(coord$end)
}

# A pie's theta channel: its values stacked around the circle as vellumplot
# draws them, the first level last. Vega-Lite stacks the first level from
# the start of its theta range, clockwise from twelve o'clock. vellumplot
# measures `start` clockwise, and with `direction = -1` both its slices and
# its `start` run counterclockwise. So the range runs backwards from
# `start` + 2 pi down to `start`, or for `direction = -1` from `-start` up
# to 2 pi - `start`.
.vl_pie_theta <- function(def, coord) {
  start <- coord$start %||% 0
  def$scale$range <- if (identical(coord$direction, -1)) {
    c(-start, 2 * pi - start)
  } else {
    c(start + 2 * pi, start)
  }
  def
}

# A donut's hole as the arc mark's `innerRadius`: `rmin`, its share of the
# radius, of Vega-Lite's default arc radius (half the view's shorter side).
.vl_pie_radius <- function(coord) {
  r <- coord$rmin
  if (!is.numeric(r) || length(r) != 1L || !is.finite(r) || r <= 0) {
    return(list())
  }
  list(
    innerRadius = list(expr = paste0(format(r, digits = 15), .VL_RADIUS_EXPR))
  )
}

# The field a pie's slices are stacked by, when its levels are not in
# ascending order.
.VL_PIE_ORDER <- "vellumplot_pie_order"

# The field stacked bars and areas are ordered by, when their levels are not
# in ascending order.
.VL_STACK_ORDER <- "vellumplot_stack_order"

# The channels Vega-Lite does not stack bars and areas by: every other
# channel with a field groups them into a stack.
.VL_UNSTACKED_CHANNELS <- c(
  "x",
  "y",
  "x2",
  "y2",
  "xOffset",
  "yOffset",
  "order",
  "tooltip",
  "href"
)

# Whether an encoding aggregates (a count, sum, ...): Vega-Lite does not
# stack an aggregate with no groups, which has one mark per band.
.vl_aggregated <- function(enc) {
  any(vapply(
    enc,
    function(d) is.list(d) && !is.null(names(d)) && !is.null(d$aggregate),
    logical(1)
  ))
}

# Whether a bar or area layer's encoding groups its marks, so Vega-Lite
# stacks them unless told otherwise.
.vl_stack_grouped <- function(enc) {
  rest <- enc[setdiff(names(enc), .VL_UNSTACKED_CHANNELS)]
  any(vapply(rest, function(d) is.list(d) && !is.null(d$field), logical(1)))
}

# A bar or area layer's position as Vega-Lite's `stack` on its value
# channel. Vega-Lite stacks bars and areas, grouped or not, as vellumplot's
# `position = "stack"` does, so that writes nothing. A fill stack is
# normalised to 1; a dodge sets the groups side by side on the offset
# channel inside the band (Vega-Lite has no offset on a continuous axis,
# where the groups overlap); any other position, and a dodge with no
# groups, overlaps them.
.vl_position_stack <- function(enc, L, mark_def, notes) {
  pos <- L$position %||% "identity"
  horizontal <- identical(mark_def$orient, "horizontal")
  value_ch <- if (horizontal) "x" else "y"
  band_ch <- if (horizontal) "y" else "x"
  if (identical(pos, "stack") || is.null(enc[[value_ch]])) {
    return(enc)
  }
  if (identical(pos, "fill")) {
    enc[[value_ch]]$stack <- "normalize"
    return(enc)
  }
  grouped <- .vl_stack_grouped(enc)
  # (an aggregate with no groups is one mark per band, which Vega-Lite does
  # not stack)
  if (!grouped && .vl_aggregated(enc)) {
    return(enc)
  }
  enc[[value_ch]]["stack"] <- list(NULL)
  if (!pos %in% c("dodge", "dodge2") || !grouped) {
    return(enc)
  }
  .vl_dodge_offset(enc, L, band_ch, notes)
}

# A dodge as Vega-Lite's offset channel: the groups side by side inside each
# band of the discrete axis `band_ch`, by the field of the channel that
# groups the marks (the colour's first). Vega-Lite has no offset on a
# continuous axis, where the groups overlap, and offsets by one field and
# across the whole band, so a dodge on a continuous axis, by a second field,
# or narrower than the band is reported.
.vl_dodge_offset <- function(enc, L, band_ch, notes) {
  pos <- L$position
  # (as in ggplot2, only discrete channels group the marks, and a text
  # mark's label does not)
  rest <- enc[setdiff(names(enc), c(.VL_UNSTACKED_CHANNELS, "text"))]
  rest <- rest[order(!names(rest) %in% c("color", "fill"))]
  grouping <- Filter(
    function(d) {
      is.list(d) &&
        !is.null(d$field) &&
        isTRUE(d$type %in% c("nominal", "ordinal"))
    },
    rest
  )
  if (!length(grouping)) {
    return(enc)
  }
  group <- grouping[[1]]
  band <- if (!is.null(band_ch)) enc[[band_ch]]
  discrete_band <- is.list(band) &&
    isTRUE(band$type %in% c("nominal", "ordinal")) &&
    is.null(band$bin)
  if (!discrete_band) {
    .vl_note(
      notes,
      paste0(
        "position '",
        pos,
        "' (Vega-Lite offsets groups only on a discrete axis: they overlap)"
      )
    )
    return(enc)
  }
  # a field the band is on too is the same at each x, so it splits nothing
  fields <- unique(vapply(grouping, function(d) format(d$field), ""))
  fields <- setdiff(fields, format(band$field))
  if (!length(fields)) {
    return(enc)
  }
  group <- grouping[[match(
    fields[1],
    vapply(grouping, function(d) format(d$field), "")
  )]]
  if (length(fields) > 1L) {
    .vl_note(
      notes,
      paste0(
        "position '",
        pos,
        "' by ",
        paste0("'", fields[-1], "'", collapse = ", "),
        " (Vega-Lite offsets by one field, '",
        fields[1],
        "')"
      )
    )
  }
  offset <- list(field = group$field, type = group$type %||% "nominal")
  if (!is.null(group$sort)) {
    offset$sort <- group$sort
  }
  # side by side up a discrete y, its first group lowest, as the y runs
  if (identical(band_ch, "y")) {
    offset$scale <- list(reverse = TRUE)
  }
  enc[[paste0(band_ch, "Offset")]] <- offset
  sp <- L$stat_params
  # (Vega-Lite offsets across the band, which the default dodge width spans)
  w <- sp$dodge_width
  if (!is.null(w) && !isTRUE(all.equal(w, .DODGE_WIDTH))) {
    .vl_note(notes, "position_dodge() width")
  }
  if (isTRUE(sp$position_reverse)) {
    .vl_note(notes, "position_dodge2() reverse")
  }
  enc
}

# A dodge on a mark other than a bar or an area: the offset runs along its
# discrete position axis, x before y. A box plot sets its groups side by side
# at any position, `"identity"` too (`mark_boxplot()`), and Vega-Lite's
# boxplot takes the offset channel as a bar does.
.vl_position_dodge <- function(enc, L, notes) {
  box <- identical(L$mark, "boxplot") &&
    isTRUE((L$position %||% "identity") %in% c("identity", "dodge", "dodge2"))
  # (a mark with no width of its own is not dodged without a `width`)
  if (
    !box &&
      (!isTRUE(L$position %in% c("dodge", "dodge2")) ||
        is.null(.dodge_span(L, own = TRUE)))
  ) {
    return(enc)
  }
  discrete <- function(ch) {
    d <- enc[[ch]]
    is.list(d) && isTRUE(d$type %in% c("nominal", "ordinal")) && is.null(d$bin)
  }
  band_ch <- if (discrete("x")) {
    "x"
  } else if (discrete("y")) {
    "y"
  }
  .vl_dodge_offset(enc, L, band_ch, notes)
}

# The plain name a nudged position channel reads its shifted copy from.
.VL_NUDGE_COPY <- "vellumplot_nudge_"

# A `position_nudge()` shift as a `calculate` transform: the channel reads a
# copy of its field plus the shift, titled with the field's name. Vega-Lite
# adds the shift in the data's units, which is ggplot2's shift only on a
# continuous, untransformed axis of the rows as drawn; anything else (a
# discrete or temporal axis, a transformed scale, a computed or binned
# position, a second position channel, a bar or area drawn from its
# baseline, a shift that differs between rows) is reported. A shift given
# per row lives in a hidden column of `values`, the columns of the rows the
# layer draws; one equal on every row is that one shift.
# Returns the encoding and the transforms to put first in the layer's.
.vl_position_nudge <- function(
  enc,
  L,
  scales_by_aes,
  notes,
  columns = NULL,
  values = NULL
) {
  out <- list(encoding = enc, transform = list())
  if (!identical(L$position, "nudge")) {
    return(out)
  }
  sp <- L$stat_params
  for (axis in c("x", "y")) {
    nm <- paste0("nudge_", axis)
    what <- paste0("position_nudge() ", axis)
    by <- sp[[nm]]
    col <- sp[[paste0(nm, "_col")]]
    if (!is.null(col)) {
      v <- suppressWarnings(as.numeric(unlist(values[[col]])))
      if (!length(v) || anyNA(v) || any(v != v[1L])) {
        .vl_note(notes, paste0(what, " (one shift per row)"))
        next
      }
      by <- v[1L]
    }
    if (!is.numeric(by) || length(by) != 1L || is.na(by) || by == 0) {
      next
    }
    d <- enc[[axis]]
    trans <- scales_by_aes[[axis]]$trans %||% "identity"
    faithful <- is.list(d) &&
      is.character(d$field) &&
      identical(d$type, "quantitative") &&
      is.null(d$bin) &&
      is.null(d$aggregate) &&
      is.null(d$timeUnit) &&
      is.null(enc[[paste0(axis, "2")]]) &&
      identical(trans, "identity") &&
      identical(L[["stat"]] %||% "identity", "identity") &&
      !L$mark %in% c("bar", "area")
    if (!faithful) {
      .vl_note(notes, paste0(what, " (on this axis)"))
      next
    }
    copy <- paste0(.VL_NUDGE_COPY, axis)
    # a column of that name would be overwritten for every channel reading it
    if (copy %in% columns) {
      .vl_note(notes, paste0(what, " (a column is named '", copy, "')"))
      next
    }
    # a missing value stays missing, where `null + 0.5` would draw at 0.5
    field <- paste0("datum[", .vl_expr_quote(d$field), "]")
    out$transform <- c(
      out$transform,
      list(list(
        calculate = paste0(
          "isValid(",
          field,
          ") ? ",
          field,
          " + ",
          format(by, digits = 15L),
          " : null"
        ),
        as = copy
      ))
    )
    if (!"title" %in% names(d)) {
      d$title <- d$field
    }
    d$field <- copy
    out$encoding[[axis]] <- d
  }
  out
}

# A text mark's own `nudge_x` / `nudge_y` (mm) as the mark's `dx` / `dy` in
# px, at 96 px to the inch: Vega's `dy` runs down, where `nudge_y` runs up.
# A nudge given per row lives in a hidden column the export keeps out of the
# data, and `dx` / `dy` are mark properties, not channels, so a per-row nudge
# is reported, unless every row takes the same one. `values`: the columns
# of the rows the layer draws.
.vl_text_nudge <- function(L, values, notes) {
  out <- list()
  for (axis in c("x", "y")) {
    nm <- paste0("nudge_", axis)
    by <- L$params[[nm]]
    col <- L$params[[paste0(nm, "_col")]]
    if (!is.null(col)) {
      v <- suppressWarnings(as.numeric(unlist(values[[col]])))
      if (length(v) && !anyNA(v) && all(v == v[1L])) {
        by <- v[1L]
      } else {
        .vl_note(notes, paste0(nm, " (one per row)"))
        next
      }
    }
    if (!is.numeric(by) || length(by) != 1L || !is.finite(by) || by == 0) {
      next
    }
    px <- by * 96 / 25.4
    if (identical(axis, "x")) {
      out$dx <- px
    } else {
      out$dy <- -px
    }
  }
  out
}

# The reverse, on import: a text mark's `dx` / `dy` (px) as its `nudge_x` /
# `nudge_y` (mm), rounded so a nudge read back is the one exported. Any other
# form (an expression) is reported.
.vl_text_nudge_from_vl <- function(m, params, note) {
  if (!is.list(m)) {
    return(params)
  }
  for (p in c("dx", "dy")) {
    v <- m[[p]]
    if (is.null(v)) {
      next
    }
    if (!is.numeric(v) || length(v) != 1L || !is.finite(v)) {
      note(paste0("mark ", p, " (not a number)"))
      next
    }
    mm <- round(v * 25.4 / 96, 10)
    if (identical(p, "dx")) {
      params$nudge_x <- mm
    } else {
      params$nudge_y <- -mm
    }
  }
  params
}

# What a line, area or trail mark draws that the imported layer does not,
# reported on import: a curve through its points (`interpolate` "monotone",
# "basis", ...: vellumplot joins them with straight lines) and the points or
# the outline Vega-Lite draws over it (`point`, `line`), set on the mark or
# for every mark of its type in the spec's `config` (`config$line$point`).
# `plain`: whether a step interpolation is left, which a line reads as
# `mark_step()`.
.vl_mark_overlay_from_vl <- function(m, mark, plain, note, config = NULL) {
  defaults <- if (is.list(config)) config[[mark]]
  if (!is.list(m)) {
    m <- list()
  }
  ip <- m$interpolate
  if (
    is.character(ip) &&
      length(ip) == 1L &&
      !identical(ip, "linear") &&
      (plain || !identical(mark, "line"))
  ) {
    note(paste0("interpolate '", ip, "'"))
  }
  # (Vega-Lite draws points over a line, trail or area, and a line over an
  # area; on any other mark the properties draw nothing)
  parts <- c(
    if (mark %in% c("line", "trail", "area")) "point",
    if (identical(mark, "area")) "line"
  )
  for (part in parts) {
    over <- if (part %in% names(m)) m[[part]] else defaults[[part]]
    # (an object, even an empty one, draws the overlay with its defaults;
    # transparent points only catch the pointer, and draw nothing)
    if (isTRUE(over) || is.list(over)) {
      note(paste0("mark property '", part, "' (drawn over the ", mark, ")"))
    }
  }
  invisible()
}

# The reverse, on import: a view whose position channel reads a nudged copy
# (`.vl_position_nudge()`) reads its column again, and the shift returns as
# the layer's `position_nudge()`. Returns the view and the shifts.
.vl_position_nudge_from_vl <- function(v) {
  tr <- v$transform
  shifts <- list()
  if (!is.list(tr) || !is.list(v$encoding)) {
    return(list(view = v, shifts = shifts))
  }
  re <- paste0(
    "^isValid\\(datum\\['((?:[^'\\\\]|\\\\.)*)'\\]\\) \\? ",
    "datum\\['\\1'\\] \\+ (-?[0-9.]+(?:e[-+]?[0-9]+)?) : null$"
  )
  keep <- rep(TRUE, length(tr))
  for (i in seq_along(tr)) {
    t <- tr[[i]]
    if (!.is_string(t$as)) {
      next
    }
    axis <- sub(.VL_NUDGE_COPY, "", t$as, fixed = TRUE)
    d <- v$encoding[[axis]]
    if (
      !is.character(t$calculate) ||
        !is.character(t$as) ||
        !axis %in% c("x", "y") ||
        !identical(t$as, paste0(.VL_NUDGE_COPY, axis)) ||
        !grepl(re, t$calculate, perl = TRUE) ||
        !is.list(d) ||
        !identical(d$field, t$as)
    ) {
      next
    }
    col <- gsub("\\\\(.)", "\\1", sub(re, "\\1", t$calculate, perl = TRUE))
    d$field <- col
    if (identical(d$title, col)) {
      d$title <- NULL
    }
    v$encoding[[axis]] <- d
    shifts[[paste0("nudge_", axis)]] <- as.numeric(
      sub(re, "\\2", t$calculate, perl = TRUE)
    )
    keep[i] <- FALSE
  }
  v$transform <- if (any(keep)) tr[keep]
  list(view = v, shifts = shifts)
}

# The expression `.vl_pie_radius()` scales a donut's hole by.
.VL_RADIUS_EXPR <- " * min(width, height) / 2"

# Vega-Lite's default view, in pixels: the size an arc's radius is half of
# when the spec gives none.
.VL_VIEW_SIZE <- c(width = 200, height = 200)

# The reverse, on import: an arc's polar coordinate from its theta scale's
# range (`start`, `direction`) and its `innerRadius` (the hole), as the
# export writes them. With no such range, Vega-Lite's own (0 to 2 pi) stacks
# the first level clockwise from twelve o'clock, which vellumplot draws with
# `direction = -1`. A hole in pixels is its share of Vega-Lite's default
# radius, half the shorter side of the view (`size`, its width and height in
# pixels); one that fills the circle, or an expression of another form, has
# no vellumplot equivalent: reported through `note`.
.vl_pie_coord_from_vl <- function(
  range,
  m,
  note = function(x) NULL,
  size = .VL_VIEW_SIZE
) {
  start <- 0
  direction <- -1
  rg <- suppressWarnings(as.numeric(unlist(range)))
  if (
    length(rg) == 2L &&
      all(is.finite(rg)) &&
      isTRUE(all.equal(abs(diff(rg)), 2 * pi))
  ) {
    if (rg[1] > rg[2]) {
      start <- rg[2]
      direction <- 1
    } else {
      start <- -rg[1]
    }
  }
  rmin <- 0
  ir <- if (is.list(m)) m$innerRadius
  if (is.list(ir) && is.character(ir$expr) && length(ir$expr) == 1L) {
    num <- sub(.VL_RADIUS_EXPR, "", ir$expr, fixed = TRUE)
    r <- suppressWarnings(as.numeric(num))
    if (!identical(num, ir$expr) && isTRUE(r > 0 && r < 1)) {
      rmin <- r
    }
  } else if (is.numeric(ir) && length(ir) == 1L) {
    r <- ir / (min(size) / 2)
    if (isTRUE(r > 0 && r < 1)) {
      rmin <- r
    }
  }
  if (!is.null(ir) && rmin == 0) {
    note("mark.innerRadius (not a share of the radius)")
  }
  list(
    kind = "polar",
    theta = "y",
    start = start,
    direction = direction,
    rmin = rmin,
    # a pie fills the circle, as `mark_pie()` sets it
    expand = FALSE
  )
}

# Is a vellumplot mark one both engines fill with its colour (a bar, area,
# tile or pie)? With a `fill` beside it, its `color` is the outline,
# Vega-Lite's `stroke`. A box plot has its own parts.
.vl_filled_mark <- function(mark) {
  identical(.mark_vl(mark, "paint")[2], "fill")
}

# A box plot with a colour and no fill: vellumplot draws its boxes in white,
# outlined in the colour, with the whiskers, median and (filled) outliers in
# it. Vega-Lite would fill the boxes with a colour encoding and leave the
# whiskers black, so the export writes the boxes' white fill, which outranks
# the encoding, and maps the colour to `stroke` too (`spec_to_vegalite()`),
# which draws the outlines, whiskers and median; the median's white fill is
# left out (as its `color`: a `fill` would draw Vega-Lite's warning that it
# drops the colour) and the outliers filled, which takes their colour from
# the colour encoding.
.vl_box_outline <- function(mark_def, theme = NULL) {
  old <- .ctx_bind(.plot_ctx(NULL, theme = theme))
  on.exit(.ctx_bind(old))
  mark_def$box <- list(fill = .vl_css_colours(.geom_paint("white", "fill")))
  mark_def$median <- list(color = "transparent")
  mark_def$outliers <- list(filled = TRUE)
  mark_def
}

# The reverse, on import: a stroke width (a tick's thickness) other than the
# mark's default is its `linewidth`, and an opacity below 1 its `alpha`
# (unless an opacity encoding, which Vega-Lite draws instead, maps alpha).
.vl_mark_style_from_vl <- function(m, mark, params, mapped_alpha = FALSE) {
  if (!is.list(m)) {
    return(params)
  }
  lw <- if (identical(mark, "rug")) m$thickness else m$strokeWidth
  def <- .mark_vl(mark, "stroke_width")
  if (
    !identical(mark, "point") &&
      is.numeric(lw) &&
      length(lw) == 1L &&
      is.null(params$linewidth) &&
      !isTRUE(all.equal(lw, def))
  ) {
    params$linewidth <- lw
  }
  op <- m$opacity
  if (
    !mapped_alpha &&
      is.numeric(op) &&
      length(op) == 1L &&
      op < 1 &&
      is.null(params$alpha)
  ) {
    params$alpha <- op
  }
  params
}

# A mark's constant colours, on import: Vega-Lite's `mark.color` paints a
# filled mark's fill and a stroked one's stroke, `mark.fill` the fill and
# `mark.stroke` the stroke (a filled mark's outline: vellumplot's `color`).
# Vega-Lite ranks them below the encoding of the same aesthetic, and
# `mark.color` below any colour encoding of what it paints; a constant the
# layer already holds (an encoding's `{value}`) stays. The colour the export
# writes for a mark that sets none (`.vl_mark_paint()`, light theme) is the
# mark's own default and stays unset. `colour_mapped`: the view maps a field
# to Vega-Lite's `color` channel. A filled mark Vega-Lite draws hollow
# (`filled: false`) takes `mark.color` as its outline.
.vl_mark_paint_from_vl <- function(
  m,
  mark,
  params,
  enc,
  note = function(x) NULL,
  colour_mapped = any(c("color", "fill") %in% names(enc)),
  hollow = FALSE
) {
  if (!is.list(m)) {
    return(params)
  }
  one_colour <- function(x) is.character(x) && length(x) == 1L && !is.na(x)
  filled <- (.vl_filled_mark(mark) && !hollow) || identical(mark, "boxplot")
  default <- .vl_mark_paint(list(mark = mark), NULL)$color
  # the colours the encoding sets, as a field or a constant
  encoded <- c(names(params), names(enc))
  set <- function(params, aes, val, over = aes, k = aes) {
    if (one_colour(val)) {
      hex <- .vl_colour_from_css(val)
      if (is.na(hex)) {
        note(paste0("mark.", k, " '", val, "' (not a CSS colour)"))
        return(params)
      }
    }
    if (
      one_colour(val) &&
        is.null(params[[aes]]) &&
        !any(over %in% encoded) &&
        !identical(tolower(val), tolower(default %||% ""))
    ) {
      params[[aes]] <- hex
    }
    params
  }
  # Vega-Lite draws a mark's own fill or stroke over its colour encoding,
  # where vellumplot's encoding outranks the constant: the constant stays
  # unset, reported. On a filled mark (a bar) the colour encoding is only
  # its fill, and its stroke, the outline, imports
  clash <- if (filled && !identical(mark, "boxplot")) {
    "fill"
  } else {
    c("fill", "stroke")
  }
  for (k in clash) {
    if (colour_mapped && !is.null(m[[k]])) {
      note(paste0("mark.", k, " (with a colour encoding)"))
      m[k] <- list(NULL)
    }
  }
  params <- set(params, "fill", m$fill, k = "fill")
  params <- set(params, "color", m$stroke, k = "stroke")
  set(
    params,
    if (filled) "fill" else "color",
    m$color,
    over = if (filled && !identical(mark, "boxplot")) {
      "fill"
    } else {
      c("color", "fill")
    },
    k = "color"
  )
}

# CSS colour keywords and their colours, as browsers (and d3-color) read
# them. Some share a name with an R colour of another shade ("gray",
# "green", "maroon", "purple"), and some R does not know ("teal", "aqua").
.CSS_COLOURS <- c(
  aliceblue = "#F0F8FF",
  antiquewhite = "#FAEBD7",
  aqua = "#00FFFF",
  aquamarine = "#7FFFD4",
  azure = "#F0FFFF",
  beige = "#F5F5DC",
  bisque = "#FFE4C4",
  black = "#000000",
  blanchedalmond = "#FFEBCD",
  blue = "#0000FF",
  blueviolet = "#8A2BE2",
  brown = "#A52A2A",
  burlywood = "#DEB887",
  cadetblue = "#5F9EA0",
  chartreuse = "#7FFF00",
  chocolate = "#D2691E",
  coral = "#FF7F50",
  cornflowerblue = "#6495ED",
  cornsilk = "#FFF8DC",
  crimson = "#DC143C",
  cyan = "#00FFFF",
  darkblue = "#00008B",
  darkcyan = "#008B8B",
  darkgoldenrod = "#B8860B",
  darkgray = "#A9A9A9",
  darkgreen = "#006400",
  darkgrey = "#A9A9A9",
  darkkhaki = "#BDB76B",
  darkmagenta = "#8B008B",
  darkolivegreen = "#556B2F",
  darkorange = "#FF8C00",
  darkorchid = "#9932CC",
  darkred = "#8B0000",
  darksalmon = "#E9967A",
  darkseagreen = "#8FBC8F",
  darkslateblue = "#483D8B",
  darkslategray = "#2F4F4F",
  darkslategrey = "#2F4F4F",
  darkturquoise = "#00CED1",
  darkviolet = "#9400D3",
  deeppink = "#FF1493",
  deepskyblue = "#00BFFF",
  dimgray = "#696969",
  dimgrey = "#696969",
  dodgerblue = "#1E90FF",
  firebrick = "#B22222",
  floralwhite = "#FFFAF0",
  forestgreen = "#228B22",
  fuchsia = "#FF00FF",
  gainsboro = "#DCDCDC",
  ghostwhite = "#F8F8FF",
  gold = "#FFD700",
  goldenrod = "#DAA520",
  gray = "#808080",
  green = "#008000",
  greenyellow = "#ADFF2F",
  grey = "#808080",
  honeydew = "#F0FFF0",
  hotpink = "#FF69B4",
  indianred = "#CD5C5C",
  indigo = "#4B0082",
  ivory = "#FFFFF0",
  khaki = "#F0E68C",
  lavender = "#E6E6FA",
  lavenderblush = "#FFF0F5",
  lawngreen = "#7CFC00",
  lemonchiffon = "#FFFACD",
  lightblue = "#ADD8E6",
  lightcoral = "#F08080",
  lightcyan = "#E0FFFF",
  lightgoldenrodyellow = "#FAFAD2",
  lightgray = "#D3D3D3",
  lightgreen = "#90EE90",
  lightgrey = "#D3D3D3",
  lightpink = "#FFB6C1",
  lightsalmon = "#FFA07A",
  lightseagreen = "#20B2AA",
  lightskyblue = "#87CEFA",
  lightslategray = "#778899",
  lightslategrey = "#778899",
  lightsteelblue = "#B0C4DE",
  lightyellow = "#FFFFE0",
  lime = "#00FF00",
  limegreen = "#32CD32",
  linen = "#FAF0E6",
  magenta = "#FF00FF",
  maroon = "#800000",
  mediumaquamarine = "#66CDAA",
  mediumblue = "#0000CD",
  mediumorchid = "#BA55D3",
  mediumpurple = "#9370DB",
  mediumseagreen = "#3CB371",
  mediumslateblue = "#7B68EE",
  mediumspringgreen = "#00FA9A",
  mediumturquoise = "#48D1CC",
  mediumvioletred = "#C71585",
  midnightblue = "#191970",
  mintcream = "#F5FFFA",
  mistyrose = "#FFE4E1",
  moccasin = "#FFE4B5",
  navajowhite = "#FFDEAD",
  navy = "#000080",
  oldlace = "#FDF5E6",
  olive = "#808000",
  olivedrab = "#6B8E23",
  orange = "#FFA500",
  orangered = "#FF4500",
  orchid = "#DA70D6",
  palegoldenrod = "#EEE8AA",
  palegreen = "#98FB98",
  paleturquoise = "#AFEEEE",
  palevioletred = "#DB7093",
  papayawhip = "#FFEFD5",
  peachpuff = "#FFDAB9",
  peru = "#CD853F",
  pink = "#FFC0CB",
  plum = "#DDA0DD",
  powderblue = "#B0E0E6",
  purple = "#800080",
  rebeccapurple = "#663399",
  red = "#FF0000",
  rosybrown = "#BC8F8F",
  royalblue = "#4169E1",
  saddlebrown = "#8B4513",
  salmon = "#FA8072",
  sandybrown = "#F4A460",
  seagreen = "#2E8B57",
  seashell = "#FFF5EE",
  sienna = "#A0522D",
  silver = "#C0C0C0",
  skyblue = "#87CEEB",
  slateblue = "#6A5ACD",
  slategray = "#708090",
  slategrey = "#708090",
  snow = "#FFFAFA",
  springgreen = "#00FF7F",
  steelblue = "#4682B4",
  tan = "#D2B48C",
  teal = "#008080",
  thistle = "#D8BFD8",
  tomato = "#FF6347",
  turquoise = "#40E0D0",
  violet = "#EE82EE",
  wheat = "#F5DEB3",
  white = "#FFFFFF",
  whitesmoke = "#F5F5F5",
  yellow = "#FFFF00",
  yellowgreen = "#9ACD32"
)

# CSS colours, as Vega-Lite takes them, -> colours R draws: hex (`#rgb`,
# `#rgba`, `#rrggbb`, `#rrggbbaa`; six or eight digits stay as written), a
# CSS keyword, `transparent`, and `rgb()`, `rgba()`, `hsl()`, `hsla()` in
# their comma or space forms. Anything else is NA.
.vl_colour_from_css <- function(x) {
  one <- function(v) {
    if (!is.character(v) || length(v) != 1L || is.na(v)) {
      return(NA_character_)
    }
    v <- trimws(v)
    key <- tolower(v)
    if (grepl("^#([0-9a-f]{6}|[0-9a-f]{8})$", key)) {
      return(v)
    }
    if (grepl("^#([0-9a-f]{3}|[0-9a-f]{4})$", key)) {
      digits <- strsplit(substring(key, 2), "")[[1]]
      return(toupper(paste0("#", paste0(digits, digits, collapse = ""))))
    }
    if (identical(key, "transparent")) {
      return("transparent")
    }
    if (key %in% names(.CSS_COLOURS)) {
      return(.CSS_COLOURS[[key]])
    }
    m <- regmatches(key, regexec("^(rgba?|hsla?)\\((.*)\\)$", key))[[1]]
    if (length(m) != 3L) {
      return(NA_character_)
    }
    parts <- strsplit(trimws(m[3]), "\\s*[,/]\\s*|\\s+")[[1]]
    if (!length(parts) %in% c(3L, 4L)) {
      return(NA_character_)
    }
    # a number, a percentage of `full`, or an angle in degrees
    num <- function(t, full) {
      pct <- endsWith(t, "%")
      t <- sub("(%|deg)$", "", t)
      if (!grepl("^[-+]?([0-9]*\\.)?[0-9]+([eE][-+]?[0-9]+)?$", t)) {
        return(NA_real_)
      }
      as.numeric(t) * if (pct) full / 100 else 1
    }
    alpha <- if (length(parts) == 4L) num(parts[4], 1) else 1
    if (startsWith(m[2], "rgb")) {
      rgb <- vapply(parts[1:3], num, numeric(1), full = 255)
    } else {
      h <- num(parts[1], 360)
      s_ <- num(parts[2], 1) / if (endsWith(parts[2], "%")) 1 else 100
      l <- num(parts[3], 1) / if (endsWith(parts[3], "%")) 1 else 100
      if (anyNA(c(h, s_, l))) {
        return(NA_character_)
      }
      s_ <- min(max(s_, 0), 1)
      l <- min(max(l, 0), 1)
      f <- function(n) {
        k <- (n + h / 30) %% 12
        a <- s_ * min(l, 1 - l)
        l - a * max(-1, min(k - 3, 9 - k, 1))
      }
      rgb <- 255 * c(f(0), f(8), f(4))
    }
    if (anyNA(c(rgb, alpha))) {
      return(NA_character_)
    }
    rgb <- round(pmin(pmax(rgb, 0), 255))
    alpha <- min(max(alpha, 0), 1)
    out <- grDevices::rgb(rgb[1], rgb[2], rgb[3], maxColorValue = 255)
    if (alpha < 1) {
      out <- paste0(out, sprintf("%02X", round(alpha * 255)))
    }
    out
  }
  vapply(x, one, character(1), USE.NAMES = FALSE)
}

# The colour Vega-Lite draws a mark in when nothing else colours it.
.VL_DEFAULT_COLOUR <- "#4c78a8"

.vl_note <- function(env, what) {
  env$dropped <- c(env$dropped, what)
}

# Record a feature the export keeps but Vega-Lite draws differently from
# vellumplot, reported apart from the dropped ones.
.vl_note_differ <- function(env, what) {
  env$differ <- c(env$differ, what)
}

# vellumplot draws a mark at an infinite position on the panel's edge
# (`annotate("rect", xmin = -Inf, xmax = Inf)` shades the whole panel,
# `mark_rect(ymin = -Inf)` runs from the bottom). Vega-Lite has no infinity
# and drops a mark whose position is missing, so a position channel whose
# values are all the same infinity is drawn at the view's edge in pixels
# instead; the finite end of a range keeps the field and its scale. A
# channel whose rows mix infinite and other values is reported, as
# Vega-Lite leaves those rows out. `values` holds the values of a channel
# whose field is no column of `rows` (a constant from the environment);
# `what` names the layer in the note.
.vl_infinite_positions <- function(
  enc,
  rows,
  notes,
  values = list(),
  what = "annotation "
) {
  inf_sign <- function(d, vlc) {
    v <- if ("datum" %in% names(d)) {
      d$datum
    } else if (is.character(d$field) && length(d$field) == 1L) {
      if (d$field %in% names(rows)) rows[[d$field]] else values[[vlc]]
    }
    # a date or date-time at -Inf or Inf is infinite too (written as the
    # text "-Inf" on a temporal field, which Vega-Lite would drop)
    if (inherits(v, c("Date", "POSIXt"))) {
      v <- as.numeric(unclass(v))
    }
    if (!is.numeric(v) || !length(v) || !any(is.infinite(v))) {
      return(NULL)
    }
    if (all(is.infinite(v)) && length(unique(v)) == 1L) {
      return(sign(v[[1]]))
    }
    NA
  }
  # the pixel of the view's edge an infinity of sign `sg` lies on: y runs
  # down from the top
  edge <- function(ax, sg, reverse) {
    high <- xor(sg > 0, reverse)
    if (identical(ax, "x")) {
      if (high) "width" else 0
    } else {
      if (high) 0 else "height"
    }
  }
  for (ax in c("x", "y")) {
    ax2 <- paste0(ax, "2")
    p <- enc[[ax]]
    if (is.null(p)) {
      next
    }
    s <- enc[[ax2]]
    sp <- inf_sign(p, ax)
    ss <- if (!is.null(s)) inf_sign(s, ax2)
    if (identical(sp, NA) || identical(ss, NA)) {
      .vl_note_differ(
        notes,
        paste0(
          what,
          ax,
          " positions mixing infinite and finite values (rows left out)"
        )
      )
      next
    }
    reverse <- isTRUE(p$scale$reverse)
    if (!is.null(sp) && (is.null(s) || !is.null(ss))) {
      # every end is infinite: the mark sits on (or spans) the view's edges
      enc[[ax]] <- list(value = edge(ax, sp, reverse))
      if (!is.null(s)) {
        enc[[ax2]] <- list(value = edge(ax, ss, reverse))
      }
    } else if (!is.null(sp)) {
      # the start is infinite: the finite end takes the primary channel,
      # which carries the type and scale, and the start goes to the edge
      keep <- p[setdiff(names(p), c("field", "datum"))]
      enc[[ax]] <- c(s[intersect(c("field", "datum"), names(s))], keep)
      enc[[ax2]] <- list(value = edge(ax, sp, reverse))
    } else if (!is.null(ss)) {
      enc[[ax2]] <- list(value = edge(ax, ss, reverse))
    }
  }
  enc
}

# The infinity a Vega-Lite position value on axis `ax` stands for when it
# is one of the view's edges in pixels, as `.vl_infinite_positions()` writes
# them, or NULL for any other value: 0 is the left edge on x and the top on
# y (y runs down), "width" the right edge and "height" the bottom.
.vl_edge_infinity <- function(val, ax, reverse = FALSE) {
  if (!(is.numeric(val) || is.character(val)) || length(val) != 1L) {
    return(NULL)
  }
  far <- if (identical(ax, "x")) "width" else "height"
  high <- if (identical(val, 0) || identical(val, 0L)) {
    identical(ax, "y")
  } else if (identical(val, far)) {
    identical(ax, "x")
  }
  if (is.null(high)) {
    return(NULL)
  }
  if (xor(high, reverse)) Inf else -Inf
}

# A tile layer read from a Vega-Lite rect, as a `mark_rect()` layer when it
# has both ends on x and on y (`x`/`x2`, `y`/`y2`): the start reads back as
# `xmin` (`ymin`). An infinite end sits where `annotate("rect")` has it, -Inf
# at the start and Inf at the end, as the export moves the finite end of a
# range to the start's channel. NULL when the rect is no such rectangle.
.vl_rect_from_tile <- function(enc, params) {
  given <- c(names(enc), names(params))
  if (!all(c("x", "xmax", "y", "ymax") %in% given)) {
    return(NULL)
  }
  for (ax in c("x", "y")) {
    lo <- paste0(ax, "min")
    hi <- paste0(ax, "max")
    # the start and end as (list of) channel and param
    start <- list(enc = enc[[ax]], param = params[[ax]])
    end <- list(enc = enc[[hi]], param = params[[hi]])
    swap <- identical(end$enc$expr, "-Inf") ||
      identical(start$enc$expr, "Inf")
    if (swap) {
      tmp <- start
      start <- end
      end <- tmp
    }
    enc <- enc[setdiff(names(enc), c(ax, lo, hi))]
    params <- params[setdiff(names(params), c(ax, lo, hi))]
    enc[[lo]] <- start$enc
    params[[lo]] <- start$param
    enc[[hi]] <- end$enc
    params[[hi]] <- end$param
  }
  list(enc = enc, params = params)
}

.VL_FIELD_TYPES <- c("quantitative", "temporal", "ordinal", "nominal")

# The Vega-Lite field `type` of one exported channel. Vega-Lite reads a field
# with no type as nominal, so a numeric column would get a discrete axis or
# legend. The trained scale decides: a discrete scale is ordinal for an
# ordered factor (Vega-Lite then keeps the order and a sequential palette)
# and nominal otherwise; a continuous or binned one is temporal for a date or
# date-time and quantitative otherwise. A channel with no trained scale
# (`label`, `group`) or an identity one reads the class of its values.
.vl_field_type <- function(trained, values) {
  if (.is_trained_scale(trained) && !identical(trained$type, "identity")) {
    if (identical(trained$type, "discrete") || isTRUE(trained$discrete)) {
      return(if (is.ordered(values)) "ordinal" else "nominal")
    }
    temporal <- !is.null(trained$time_unit) ||
      inherits(values, c("Date", "POSIXt", "hms"))
    return(if (temporal) "temporal" else "quantitative")
  }
  if (inherits(values, c("Date", "POSIXt", "hms"))) {
    "temporal"
  } else if (is.ordered(values)) {
    "ordinal"
  } else if (is.numeric(values)) {
    "quantitative"
  } else {
    "nominal"
  }
}

# R colours as CSS ones for a Vega-Lite range: R's own names ("grey50",
# "red3") are no CSS colours, and Vega draws them black or not at all, so
# every colour is written as hex (#RRGGBB, or #RRGGBBAA when translucent).
# "transparent" and NA pass through.
.vl_css_colours <- function(x) {
  ok <- !is.na(x) & x != "transparent"
  if (!any(ok)) {
    return(x)
  }
  rgba <- grDevices::col2rgb(x[ok], alpha = TRUE)
  opaque <- rgba[4, ] == 255
  hex <- grDevices::rgb(
    rgba[1, ],
    rgba[2, ],
    rgba[3, ],
    rgba[4, ],
    maxColorValue = 255
  )
  hex[opaque] <- substr(hex[opaque], 1L, 7L)
  out <- unname(x)
  out[ok] <- hex
  out
}

# The d3 time format of a continuous date or date-time legend or axis, or
# NULL: the first of the formats pretty() labels date breaks with that
# reproduces the trained scale's labels, with the breaks read in the scale's
# own zone (as vellumplot labels them; an axis's is `tz`, its values' zone).
# Labels of another shape (a `labels =` the user gave) get none.
.vl_time_format <- function(trained, tz = NULL) {
  unit <- .vl_time_unit(trained)
  if (is.null(unit)) {
    return(NULL)
  }
  legend <- !is.null(trained$legend_breaks)
  brk <- as.numeric(if (legend) trained$legend_breaks else trained$breaks)
  if (!length(brk)) {
    return(NULL)
  }
  at <- if (identical(unit, "day")) {
    structure(brk, class = "Date")
  } else {
    .POSIXct(brk, tz = tz %||% trained$time_zone %||% "UTC")
  }
  labels <- .label_text(if (legend) trained$legend_labels else trained$labels)
  if (length(labels) != length(at)) {
    return(NULL)
  }
  formats <- c(
    "%Y",
    "%Y-%m",
    "%b",
    "%b %Y",
    "%b %d",
    "%H:%M",
    "%S",
    "%H:%M:%S",
    "%b %d %H:%M",
    "%Y-%m-%d",
    "%Y-%m-%d %H:%M:%S"
  )
  for (f in formats) {
    if (identical(format(at, f), labels)) {
      return(f)
    }
  }
  NULL
}

# The time unit of a trained date or date-time scale ("day" or "second"),
# or NULL.
.vl_time_unit <- function(trained) {
  if (.is_trained_scale(trained)) trained$time_unit
}

# The zone a trained date or date-time legend scale is labelled in, as
# `.vl_time_zone()` names an axis's: "UTC" for a date, a time of day or a
# date-time in UTC or GMT, "" for one in the session's zone, else its
# zone's name; NULL for a scale over anything else.
.vl_legend_zone <- function(trained) {
  unit <- .vl_time_unit(trained)
  if (is.null(unit)) {
    return(NULL)
  }
  tz <- trained$time_zone
  if (identical(unit, "day") || is.null(tz)) {
    return("UTC")
  }
  .vl_time_zone(.POSIXct(0, tz = tz))
}

# A trained date or date-time scale's breaks (its legend's, with `legend`)
# as Vega-Lite DateTime objects in UTC, or NULL.
.vl_time_breaks <- function(trained, legend = FALSE) {
  unit <- .vl_time_unit(trained)
  if (is.null(unit)) {
    return(NULL)
  }
  brk <- as.numeric(if (legend) trained$legend_breaks else trained$breaks)
  brk <- brk[is.finite(brk)]
  if (!length(brk)) {
    return(NULL)
  }
  at <- if (identical(unit, "day")) {
    structure(brk, class = "Date")
  } else {
    .POSIXct(brk, tz = "UTC")
  }
  lapply(at, .vl_datetime)
}

# strftime conversions -> the d3-time-format ones, where they differ. Every
# other conversion d3 shares with strftime (`.VL_D3_SAME`); one in neither
# list has no d3 equivalent: `%C`, `%Z` (a time zone's name), and the
# locale's `%c`, `%x` and `%X`, which d3 writes in its own en-US form.
.VL_D3_FORMAT <- c(
  D = "%m/%d/%y",
  F = "%Y-%m-%d",
  h = "%b",
  k = "%_H",
  l = "%_I",
  n = "\n",
  r = "%I:%M:%S %p",
  R = "%H:%M",
  t = "\t",
  T = "%H:%M:%S",
  z = "%Z",
  OS = "%S",
  OS3 = "%S.%L",
  OS6 = "%S.%f"
)
.VL_D3_SAME <- c(strsplit("aAbBdeHIjmMpSuUVwWyYgG%", "")[[1]])

# A date scale's `date_labels`, an strftime format, as the d3-time-format
# Vega-Lite labels with; NULL, and reported, when it uses a conversion d3
# lacks. A padding flag (`%-d` unpadded, `%_H` space-padded, `%0e`
# zero-padded), which d3 reads as glibc's strftime does, passes through on a
# single conversion (`%-k` is d3's `%-H`); any other flag (`%^b`, `%#d`), or
# one on a conversion d3 spells as several (`%-T`), is read whole, so the
# report names it.
.vl_date_labels <- function(scale, notes, aes) {
  fmt <- scale$date_labels
  if (!is.character(fmt) || length(fmt) != 1L || is.na(fmt)) {
    return(NULL)
  }
  codes <- gregexpr("%(OS[0-9]?|[-_0^#]?.)", fmt)[[1]]
  if (codes[1] == -1L) {
    return(fmt)
  }
  lens <- attr(codes, "match.length")
  out <- character()
  from <- 1L
  for (k in seq_along(codes)) {
    code <- substr(fmt, codes[k] + 1L, codes[k] + lens[k] - 1L)
    d3 <- if (code %in% .VL_D3_SAME) {
      paste0("%", code)
    } else {
      .VL_D3_FORMAT[code]
    }
    flag <- substr(code, 1L, 1L)
    base <- substr(code, 2L, nchar(code))
    if (is.na(d3) && flag %in% c("-", "_", "0") && nchar(base) == 1L) {
      d3 <- if (base %in% setdiff(.VL_D3_SAME, "%")) {
        paste0("%", flag, base)
      } else if (base %in% c("k", "l")) {
        paste0("%", flag, c(k = "H", l = "I")[[base]])
      } else {
        NA_character_
      }
    }
    if (is.na(d3)) {
      .vl_note(
        notes,
        paste0("date_labels '%", code, "' (", aes, ", no d3 format)")
      )
      return(NULL)
    }
    out <- c(out, substr(fmt, from, codes[k] - 1L), d3)
    from <- codes[k] + lens[k]
  }
  paste0(c(out, substr(fmt, from, nchar(fmt))), collapse = "")
}

# The d3-time-format of a date or date-time axis or legend as the strftime
# format `date_labels` takes, the reverse of `.vl_date_labels()`: d3's
# space-padded `%_H`, `%_I`, `%_d` are strftime's `%k`, `%l`, `%e`, its
# offset `%Z` strftime's `%z`, and a `0` (zero-pad) flag is strftime's
# default. NULL, and reported through `note`, for a conversion strftime has
# no portable equivalent of: an unpadded one (`%-d`), the locale's `%c`,
# `%x`, `%X`, epoch `%s` / `%Q`, `%q`, or a bare `%L` / `%f`. (A time of day,
# once read as `hms`, labels itself: `.vl_hms_scale()` drops it.)
.vl_date_labels_from_vl <- function(def, aes, note = function(x) NULL) {
  fmt <- if (aes %in% c("x", "y")) def$axis$format else def$legend$format
  if (
    !identical(def$type, "temporal") ||
      !is.character(fmt) ||
      length(fmt) != 1L ||
      is.na(fmt)
  ) {
    return(NULL)
  }
  back <- c(
    "%S.%L" = "%OS3",
    "%S.%f" = "%OS6",
    "_H" = "%k",
    "_I" = "%l",
    "_d" = "%e",
    "_e" = "%e",
    "Z" = "%z"
  )
  hits <- gregexpr("%S\\.%[Lf]|%[-_0]?.", fmt)[[1]]
  if (hits[1] == -1L) {
    return(fmt)
  }
  lens <- attr(hits, "match.length")
  out <- character()
  from <- 1L
  for (k in seq_along(hits)) {
    tok <- substr(fmt, hits[k], hits[k] + lens[k] - 1L)
    code <- sub("^%0?", "", tok)
    r <- if (tok %in% names(back)) {
      back[[tok]]
    } else if (code %in% names(back)) {
      back[[code]]
    } else if (code %in% .VL_D3_SAME) {
      paste0("%", code)
    }
    if (is.null(r)) {
      note(paste0("format '", tok, "' (", aes, ", no strftime conversion)"))
      return(NULL)
    }
    out <- c(out, substr(fmt, from, hits[k] - 1L), r)
    from <- hits[k] + lens[k]
  }
  paste0(c(out, substr(fmt, from, nchar(fmt))), collapse = "")
}

# The level order of a discrete channel as a Vega-Lite `sort` array, or NULL.
# Vega-Lite sorts a nominal or ordinal field's values ascending, which loses a
# factor's level order (and may differ from R's locale order for text), so the
# trained scale's levels are written whenever they are in any other order.
# Numbers and logicals drawn as categories keep their order in both and are
# left alone unless they have missing values, which need the array to come
# last (then written as numbers or booleans).
.vl_level_order <- function(trained, values) {
  if (
    !.is_trained_scale(trained) ||
      !(identical(trained$type, "discrete") || isTRUE(trained$discrete))
  ) {
    return(NULL)
  }
  lv <- .discrete_levels(trained)
  # a position scale trains missing values as a trailing "NA" level, which is
  # no value of the field; Vega-Lite places the values a sort array leaves
  # out after it, where vellumplot draws them
  na_at <- which(lv == "NA")
  if (anyNA(values) && length(na_at)) {
    lv <- lv[-max(na_at)]
  }
  if (is.factor(values) || is.character(values)) {
    .vl_sort_array(lv, force = anyNA(values))
  } else if ((is.numeric(values) || is.logical(values)) && anyNA(values)) {
    .vl_sort_array(.vl_typed_domain(lv, values), force = TRUE)
  }
}

# Levels as a Vega-Lite `sort` array, or NULL when Vega-Lite's ascending
# order already gives them. With no sort array Vega puts null first, so
# `force` (the field has missing values) writes the array whatever its
# order: the values it leaves out, null among them, then follow it.
.vl_sort_array <- function(lv, force = FALSE) {
  if (force && length(lv)) {
    return(lv)
  }
  if (length(lv) < 2L || identical(lv, sort(lv, method = "radix"))) {
    return(NULL)
  }
  lv
}

# vellumplot's markers as Vega symbol shapes. Vega names a plus "cross" and
# has no x-shaped cross or star, which are written as SVG paths in Vega's
# unit box (-1 to 1 on both axes, y down). The composite markers (pch 7-14)
# take the marker they are drawn around.
.VL_SHAPE <- c(
  circle = "circle",
  square = "square",
  triangle = "triangle-up",
  diamond = "diamond",
  plus = "cross",
  cross = paste0(
    "M-1,-0.6L-0.6,-1L0,-0.4L0.6,-1L1,-0.6L0.4,0",
    "L1,0.6L0.6,1L0,0.4L-0.6,1L-1,0.6L-0.4,0Z"
  ),
  triangle_down = "triangle-down",
  star = paste0(
    "M0,-1L0.235,-0.324L0.951,-0.309L0.38,0.124L0.588,0.809",
    "L0,0.4L-0.588,0.809L-0.38,0.124L-0.951,-0.309L-0.235,-0.324Z"
  ),
  square_cross = "square",
  asterisk = "cross",
  diamond_plus = "diamond",
  circle_plus = "circle",
  triangles = "triangle-up",
  square_plus = "square",
  circle_cross = "circle",
  square_triangle = "square"
)

# The outlines of the open markers as Vega paths: the marker with a hole cut
# out (the inner contour runs the other way), for a filled point mark that
# also draws solid shapes, as Vega fills or strokes a whole mark.
.VL_SHAPE_OUTLINE <- c(
  circle = paste0(
    "M0,-1A1,1,0,1,1,0,1A1,1,0,1,1,0,-1Z",
    "M0,-0.75A0.75,0.75,0,1,0,0,0.75A0.75,0.75,0,1,0,0,-0.75Z"
  ),
  square = "M-1,-1H1V1H-1ZM-0.75,-0.75V0.75H0.75V-0.75Z",
  diamond = "M0,-1L1,0L0,1L-1,0ZM0,-0.7L-0.7,0L0,0.7L0.7,0Z",
  `triangle-up` = "M0,-1L1,0.8L-1,0.8ZM0,-0.52L-0.6,0.56L0.6,0.56Z",
  `triangle-down` = "M0,1L-1,-0.8L1,-0.8ZM0,0.52L0.6,-0.56L-0.6,-0.56Z",
  # the line glyphs of pch 3 and 4: thin bars, as R strokes them
  cross = paste0(
    "M-1,-0.1L-0.1,-0.1L-0.1,-1L0.1,-1L0.1,-0.1L1,-0.1",
    "L1,0.1L0.1,0.1L0.1,1L-0.1,1L-0.1,0.1L-1,0.1Z"
  ),
  x = paste0(
    "M-0.8,-0.97L0,-0.18L0.8,-0.97L0.97,-0.8L0.18,0L0.97,0.8",
    "L0.8,0.97L0,0.18L-0.8,0.97L-0.97,0.8L-0.18,0L-0.97,-0.8Z"
  ),
  star = paste0(
    "M0,-1L0.235,-0.324L0.951,-0.309L0.38,0.124L0.588,0.809",
    "L0,0.4L-0.588,0.809L-0.38,0.124L-0.951,-0.309L-0.235,-0.324Z",
    "M-0.129,-0.178L-0.523,-0.17L-0.209,0.068L-0.323,0.445L0,0.22",
    "L0.323,0.445L0.209,0.068L0.523,-0.17L0.129,-0.178L0,-0.55Z"
  )
)

# Split vellumplot shape names into their marker and variant ("open",
# "filled", "bare", "small" or ""). Any other value (an SVG path) is its
# own marker.
.vl_shape_parts <- function(x) {
  x <- as.character(.pch_to_shape(x))
  variant <- sub("^.* ", "", x)
  known <- grepl(" ", x) & variant %in% c("open", "filled", "bare", "small")
  base <- ifelse(known, sub(" [^ ]*$", "", x), x)
  list(base = base, variant = ifelse(known, variant, ""))
}

# Are all of these shapes open (drawn as an outline)?
.vl_all_open <- function(x) {
  length(x) > 0L && all(.vl_shape_parts(x)$variant == "open")
}

# vellumplot shapes as Vega ones. On a hollow mark (`filled = FALSE`, every
# shape open) each is its marker; on a filled mark an open marker is its
# outline path where it has one. An SVG path the user gave passes through.
.vl_shapes <- function(x, filled) {
  if (is.null(x)) {
    return(x)
  }
  parts <- .vl_shape_parts(x)
  out <- unname(.VL_SHAPE[parts$base])
  out[is.na(out)] <- parts$base[is.na(out)]
  if (filled) {
    # the outline of the marker, keyed by the Vega shape it maps to, or by
    # its own name where that is a path (the x-shaped cross, the star)
    key <- ifelse(parts$base %in% c("cross", "star"), parts$base, out)
    key[key == "cross" & parts$base == "cross"] <- "x"
    open <- parts$variant == "open" & key %in% names(.VL_SHAPE_OUTLINE)
    out[open] <- unname(.VL_SHAPE_OUTLINE[key[open]])
  }
  out
}

# An SVG path that draws nothing: the shape of a point vellumplot does not
# draw (a missing shape with no `na.value`) and of its blank legend key.
.VL_NO_SHAPE <- "M0,0Z"

# Vega's symbol shapes that have a bordered vellumplot shape.
.VL_SHAPE_INV <- c(
  circle = "circle",
  square = "square",
  diamond = "diamond",
  `triangle-up` = "triangle",
  `triangle-down` = "triangle_down"
)

# An imported size scale of a point layer, from Vega's areas back to
# vellumplot's radii in mm: a discrete scale's range is its palette, a
# continuous one's the ends of its range, over the ends of its domain. Stops
# between them (the export writes nine, evenly spaced) that lie on
# `scale_radius()`'s line or `scale_size()`'s area curve are that scale, as
# the export of one writes them. Other evenly spaced stops are kept as the
# palette, which the scale interpolates by area between, as Vega-Lite does,
# so the sizes it draws match Vega-Lite's, and export as the same stops (to
# rounding).
.vl_point_size_from_vl <- function(srec) {
  rng <- srec$palette
  if (is.list(rng)) {
    rng <- unlist(rng, use.names = FALSE)
  }
  if (!is.numeric(rng) || !length(rng)) {
    return(srec)
  }
  r <- .vl_point_radius(rng)
  if (identical(srec$type, "discrete")) {
    srec$palette <- r
    # a null level's size (`.vl_point_size_na()`): no size draws no point
    na <- srec$na_value
    if (is.numeric(na) && length(na) == 1L) {
      srec$na_value <- if (na > 0) .vl_point_radius(na) else NA_real_
    }
    return(srec)
  }
  srec$palette <- NULL
  srec$range <- r[c(1L, length(r))]
  dom <- srec$domain
  # a date or date-time domain (read from epoch milliseconds) keeps its ends
  if (.is_time_ir(dom)) {
    x <- .time_from_ir(dom)
    if (length(x) > 2L) {
      srec$domain <- .time_to_ir(x[c(1L, length(x))])
    }
    return(srec)
  }
  if (is.list(dom)) {
    dom <- unlist(dom, use.names = FALSE)
  }
  # Stops whose radii are linear in the domain came from `scale_radius()`,
  # and those whose radii grow with the square root of the rescaled value
  # from `scale_size()`, which scales area
  on_curve <- FALSE
  if (
    is.numeric(dom) &&
      length(dom) == length(r) &&
      length(r) > 2L &&
      all(is.finite(dom)) &&
      dom[length(dom)] != dom[1L]
  ) {
    t <- (dom - dom[1L]) / (dom[length(dom)] - dom[1L])
    ends <- r[c(1L, length(r))]
    near <- function(fit) max(abs(fit - r)) <= 1e-6 * max(abs(r), 1e-12)
    if (diff(ends) != 0 && near(ends[1] + t * diff(ends))) {
      srec$type <- "radius"
      on_curve <- TRUE
    } else if (all(t >= 0) && near(ends[1] + sqrt(t) * diff(ends))) {
      on_curve <- TRUE
    }
  }
  if (is.numeric(dom) && length(dom) > 2L) {
    step <- diff(dom)
    even <- length(dom) == length(r) &&
      all(is.finite(dom)) &&
      all(step > 0) &&
      max(abs(step - mean(step))) <= 1e-9 * abs(dom[length(dom)] - dom[1L])
    if (even && !on_curve) {
      srec$palette <- r
    }
    srec$domain <- dom[c(1L, length(dom))]
  }
  srec
}

# Does a point layer draw every point in a bordered shape (pch 21-25, "circle
# filled" and its siblings), filled with `fill` inside a `color` outline?
# The shapes are the constant `shape`, or those the shape scale draws.
.vl_bordered_point <- function(L, trained) {
  shapes <- if (!is.null(L$encoding$shape)) {
    if (.is_trained_scale(trained) && identical(trained$type, "discrete")) {
      trained$shapes
    }
  } else {
    L$params$shape
  }
  if (!length(shapes) || is.list(shapes)) {
    return(FALSE)
  }
  all(.shape_parts(.pch_to_shape(shapes))$style == "filled")
}

# Vega's symbol size is the area of its bounding box in px^2 (a circle of
# size s has radius sqrt(s) / 2), where vellumplot's point size is the
# marker's radius in mm. These convert between the two, at 96 px to the inch.
.vl_point_area <- function(r_mm) (2 * r_mm * 96 / 25.4)^2
.vl_point_radius <- function(area) sqrt(area) / 2 * 25.4 / 96

# A point layer's size encoding in Vega's area: a constant size, scaled as
# vellumplot draws its constant shape (`.shape_size_factor()`: pch 20 is 2/3
# of pch 19, ...), or a mapped one, whose scale writes the areas vellumplot
# draws: a discrete scale one per level, a continuous one at nine stops
# over its range, which Vega-Lite interpolates piecewise (the area is not
# linear in the value: `scale_size()` adds a constant to its square root and
# `scale_radius()` grows it as the square of the value).
.vl_point_size <- function(def, L, trained, values = NULL) {
  if (is.numeric(def$value)) {
    sp <- .shape_parts(.pch_to_shape(L$params$shape %||% "circle"))
    def$value <- .vl_point_area(
      def$value * .shape_size_factor(sp$style, sp$marker)
    )
    return(def)
  }
  if (!.is_trained_scale(trained) || !is.function(trained$map)) {
    return(def)
  }
  at <- if (identical(trained$type, "discrete")) {
    trained$levels
  } else if (length(trained$range) == 2L && all(is.finite(trained$range))) {
    seq(trained$range[1], trained$range[2], length.out = 9L)
  }
  r <- if (length(at)) {
    tryCatch(trained$map(at), error = function(e) NULL)
  }
  if (length(r) != length(at) || !all(is.finite(r))) {
    return(def)
  }
  # Vega-Lite reads a temporal domain in epoch milliseconds: a date's days
  # and a date-time's seconds (a time of day's, on 1 January 1970 UTC)
  # scaled to them
  ms <- if (identical(def$type, "temporal")) {
    if (inherits(values, "Date")) {
      864e5
    } else if (inherits(values, c("POSIXct", "difftime"))) {
      1000
    } else {
      return(def)
    }
  }
  def$scale$domain <- if (identical(trained$type, "discrete")) {
    .vl_typed_domain(as.character(at), values)
  } else {
    at * (ms %||% 1)
  }
  def$scale$range <- .vl_point_area(r)
  # a time of day's `type: "utc"` first, whether its domain was given or not
  if (!identical(trained$type, "discrete")) {
    def$scale <- def$scale[union(
      intersect("type", names(def$scale)),
      names(def$scale)
    )]
  }
  if (identical(trained$type, "discrete")) {
    # Vega-Lite's default scale for a discrete size is a point scale, which
    # spreads the levels evenly between the range's ends; an ordinal one
    # gives each level its own area
    def$scale$type <- "ordinal"
    if (anyNA(values)) {
      def <- .vl_point_size_na(def, trained, values)
    }
  }
  def
}

# A discrete size scale over missing values: a null level drawn at the area
# of the scale's na.value, or, with none, at no size, as vellumplot draws no
# such point. Its legend key reads "NA", as vellumplot labels it, or is left
# out when vellumplot draws none.
.vl_point_size_na <- function(def, trained, values) {
  na <- tryCatch(trained$map(NA), error = function(e) NULL)
  area <- if (length(na) == 1L && is.finite(na)) .vl_point_area(na) else 0
  hidden <- "legend" %in% names(def) && is.null(def$legend)
  shown <- def$scale$domain
  def$scale$domain <- c(def$scale$domain, NA)
  def$scale$range <- c(def$scale$range, area)
  if (!hidden && isTRUE(trained$na)) {
    def$legend$labelExpr <- .vl_label_expr(values)
  } else if (!hidden) {
    def$legend$values <- shown
  }
  def
}

# A point layer's shapes in Vega's terms. Vega-Lite's point mark is hollow
# by default, where vellumplot fills its default point, so the mark says
# `filled` either way: hollow when every shape it draws is open, filled
# otherwise. A shape scale with no palette writes the trained shapes, as
# Vega-Lite's default shapes run in another order; the domain keeps them on
# their levels.
.vl_point_shapes <- function(mark_def, enc, trained, values = NULL) {
  sh <- enc$shape
  ok <- !is.null(sh$field) &&
    .is_trained_scale(trained) &&
    identical(trained$type, "discrete") &&
    length(trained$shapes) == length(trained$levels) &&
    length(trained$levels)
  if (ok && (is.null(sh$scale$range) || is.null(sh$scale$domain))) {
    # no palette, or an unnamed one Vega-Lite would pair with its sorted
    # domain: the trained levels and the shapes drawn for them
    sh$scale$domain <- as.character(trained$levels)
    sh$scale$range <- trained$shapes
  }
  if (!is.null(sh$scale$domain)) {
    sh$scale$domain <- .vl_typed_domain(unlist(sh$scale$domain), values)
  }
  na_shape <- NULL
  if (ok && anyNA(values) && !is.null(sh$scale$domain)) {
    # missing values: a null level drawn in the shape vellumplot gives them
    # (the scale's na.value), or, with none, in an empty path, as vellumplot
    # draws no such point and keys it blank
    na_shape <- tryCatch(trained$map(NA), error = function(e) NULL)
    if (length(na_shape) != 1L) {
      na_shape <- NA_character_
    }
  }
  drawn <- if (!is.null(sh$value)) {
    sh$value
  } else if (!is.null(sh$scale$range)) {
    c(unlist(sh$scale$range), na_shape[!is.na(na_shape)])
  } else if (is.null(sh)) {
    "circle"
  }
  filled <- !.vl_all_open(drawn)
  mark_def$filled <- filled
  if (!is.null(sh$value)) {
    sh$value <- .vl_shapes(sh$value, filled)
  }
  if (!is.null(sh$scale$range)) {
    sh$scale$range <- .vl_shapes(unlist(sh$scale$range), filled)
  }
  if (!is.null(na_shape)) {
    hidden <- "legend" %in% names(sh) && is.null(sh$legend)
    shown <- sh$legend$values %||% sh$scale$domain
    sh$scale$domain <- c(sh$scale$domain, NA)
    sh$scale$range <- c(
      sh$scale$range,
      if (is.na(na_shape)) .VL_NO_SHAPE else .vl_shapes(na_shape, filled)
    )
    if (!hidden && isTRUE(trained$na) && is.null(sh$legend$values)) {
      sh$legend$labelExpr <- .vl_label_expr(values)
    } else if (!hidden && is.null(sh$legend$values)) {
      sh$legend$values <- shown
    }
  }
  # a logical's keys read FALSE / TRUE, as vellumplot labels them
  if (
    ok &&
      is.logical(values) &&
      is.null(sh$legend$labelExpr) &&
      !("legend" %in% names(sh) && is.null(sh$legend))
  ) {
    sh$legend$labelExpr <- .vl_label_expr(values)
  }
  if (!is.null(sh)) {
    # the legend after the scale the shapes add, as on a re-export
    nm <- names(sh)
    enc$shape <- sh[c(setdiff(nm, "legend"), intersect("legend", nm))]
  }
  list(mark = mark_def, encoding = enc)
}

# The label expression of a discrete axis, facet header or legend over
# `values`, or NULL. Vega labels null "null" and booleans "false" / "true",
# where vellumplot writes "NA", "FALSE" and "TRUE".
.vl_label_expr <- function(values) {
  if (is.logical(values)) {
    paste(
      .VL_NA_TEST,
      "datum.value === true ? 'TRUE' :",
      "datum.value === false ? 'FALSE' : datum.label"
    )
  } else if (anyNA(values)) {
    .VL_NA_LABEL
  }
}

# The panel order of a facet field as a Vega-Lite `sort` array, or NULL. The
# panels follow a factor's levels, which Vega-Lite's ascending sort of the
# headers would lose. The levels are pooled over the plot's and the layers'
# data, as the panels are. Missing values are left out of the array, which
# is then written whatever its order, so their panel follows it, last, as
# in vellumplot; Vega puts null first when there is no array. Numbers and
# text with no missing values sort the same way in both and get none.
.vl_facet_sort <- function(vals) {
  if (!length(vals)) {
    return(NULL)
  }
  pooled <- .facet_pool(vals)
  na <- anyNA(pooled)
  if (!na && !is.factor(pooled)) {
    return(NULL)
  }
  lv <- levels(.facet_key_vals(list(pooled), na_level = FALSE))
  .vl_sort_array(.vl_typed_domain(lv, pooled), force = na)
}

# The values of a facet field in the plot's and the layers' data, one
# vector per table that has the field.
.vl_facet_values <- function(plot, field) {
  if (!S7::S7_inherits(plot, PlotSpec) || !is.character(field)) {
    return(list())
  }
  datas <- c(list(plot@data), lapply(plot@layers, function(l) l@data))
  lapply(
    Filter(function(d) is.data.frame(d) && field %in% names(d), datas),
    function(d) d[[field]]
  )
}

# Vega labels a null value "null"; vellumplot labels a missing category "NA".
# The test leads every label expression that relabels values.
.VL_NA_TEST <- "datum.value === null ? 'NA' :"
.VL_NA_LABEL <- paste(.VL_NA_TEST, "datum.label")

# A layer's missing values of a continuous colour, drawn as vellumplot draws
# them: in the scale's na.value. Vega-Lite leaves out a row whose value on a
# continuous scale is invalid, so the mark is told to show invalid values,
# the colour gives them na.value by a condition, and every other continuous
# field of the layer filters its invalid values out as before (vellumplot
# removes those rows). Returns the mark, the encoding and the layer's
# `transform` (NULL when there is nothing to filter).
.vl_continuous_na <- function(
  mark_def,
  enc,
  L,
  RL,
  trained,
  scales_by_aes,
  channels = c(color = "color", fill = "color")
) {
  out <- list(mark = mark_def, encoding = enc, transform = NULL)
  continuous <- function(d) isTRUE(d$type %in% c("quantitative", "temporal"))
  shown <- character()
  for (aes in intersect(names(channels), names(L$encoding))) {
    vlc <- channels[[aes]]
    d <- out$encoding[[vlc]]
    if (
      vlc %in%
        shown ||
        !is.list(d) ||
        !is.character(d$field) ||
        !identical(L$encoding[[aes]]$field, d$field) ||
        !continuous(d) ||
        !is.null(d$aggregate) ||
        !anyNA(RL$values[[aes]])
    ) {
      next
    }
    out$encoding[[vlc]]$condition <- list(
      test = paste0("!isValid(datum[", .vl_expr_quote(d$field), "])"),
      value = .vl_na_colour(scales_by_aes[[aes]], trained[[aes]])
    )
    shown <- c(shown, vlc)
  }
  if (!length(shown)) {
    return(out)
  }
  out$mark$invalid <- "show"
  filters <- list()
  for (vlc in setdiff(names(enc), c(shown, "tooltip", "href"))) {
    d <- enc[[vlc]]
    # x2 / y2 have no type of their own: they share x's / y's
    typed <- if (vlc %in% c("x2", "y2")) enc[[substr(vlc, 1, 1)]] else d
    if (
      is.list(d) &&
        is.character(d$field) &&
        is.null(d$aggregate) &&
        continuous(typed)
    ) {
      filters[[length(filters) + 1L]] <- list(
        filter = list(field = d$field, valid = TRUE)
      )
    }
  }
  if (length(filters)) {
    out$transform <- filters
  }
  out
}

# One IR channel + its matching scale -> a Vega-Lite encoding definition.
# `values` are the layer's resolved values of the channel and `trained` its
# trained scale, when known.
# A channel that is one constant (`y = 3`, `x = "b"`,
# `y = as.Date("2020-01-05")`) -> Vega-Lite's datum, which its scale reads
# in the data's units, as vellumplot's does: `list(datum, type)`, else NULL.
.vl_constant_datum <- function(ch, infinite = FALSE) {
  if (!is.null(ch$field) || !is.character(ch$expr)) {
    return(NULL)
  }
  e <- tryCatch(str2lang(ch$expr), error = function(e) NULL)
  if (
    is.call(e) &&
      identical(e[[1]], as.name("as.Date")) &&
      length(e) == 2L &&
      is.character(e[[2]])
  ) {
    d <- tryCatch(as.Date(e[[2]]), error = function(e) NULL)
    if (length(d) == 1L && !is.na(d)) {
      return(list(datum = .vl_datetime(d), type = "temporal"))
    }
    return(NULL)
  }
  # `Inf` is a name; on a position (`infinite`) it is the panel's edge,
  # which `.vl_infinite_positions()` writes
  if (infinite && identical(e, as.name("Inf"))) {
    e <- Inf
  }
  if (is.call(e) && identical(e[[1]], as.name("-")) && length(e) == 2L) {
    inner <- e[[2]]
    if (infinite && identical(inner, as.name("Inf"))) {
      inner <- Inf
    }
    e <- if (is.numeric(inner)) -inner
  }
  if (length(e) != 1L || is.na(e)) {
    return(NULL)
  }
  if (is.numeric(e) && (is.finite(e) || infinite)) {
    list(datum = as.numeric(e), type = "quantitative")
  } else if (is.character(e) || is.logical(e)) {
    list(datum = e, type = "nominal")
  }
}

# Expression channels (`y = abs(y)`) as data columns, for Vega-Lite, which
# has no inline R expression: each is evaluated on its layer's data and kept
# as a column named after the expression's text, and the channel reads that
# column. The export then writes the column with the inline data, so the
# chart draws as the plot does and reads back; the expression itself is
# named in a message (`notes$as_values`), as nothing is lost. A channel stays as it is (and is reported as before) when it is
# evaluated after the stat, reads no column (a constant, written as a
# datum), is an intercept, does not give one value per row, or when the data
# with the column would be too large to write inline.
.vl_expression_columns <- function(plot, notes) {
  if (!S7::S7_inherits(plot, PlotSpec)) {
    return(plot)
  }
  for (i in seq_along(plot@layers)) {
    layer <- plot@layers[[i]]
    own <- !is.null(layer@data)
    data <- if (own) layer@data else plot@data
    if (!is.data.frame(data) || !nrow(data)) {
      next
    }
    enc <- layer@encoding
    changed <- FALSE
    for (aes in setdiff(names(enc), c("xintercept", "yintercept"))) {
      ch <- enc[[aes]]
      q <- ch@expr
      if (
        isTRUE(ch@after) ||
          !rlang::is_quosure(q) ||
          !is.null(.after_stat_inner(q))
      ) {
        next
      }
      e <- rlang::quo_get_expr(q)
      if (!is.call(e) || !any(all.vars(e) %in% names(data))) {
        next
      }
      v <- tryCatch(.eval_mapping(q, data), error = function(err) NULL)
      if (is.matrix(v) && ncol(v) == 1L) {
        v <- v[, 1L]
      }
      if (!is.atomic(v) || !is.null(dim(v)) || length(v) != nrow(data)) {
        next
      }
      label <- rlang::as_label(e)
      name <- label
      k <- 1L
      while (name %in% names(data) && !identical(data[[name]], v)) {
        k <- k + 1L
        name <- paste0(label, "_", k)
      }
      grown <- data
      grown[[name]] <- v
      if (is.null(.data_to_ir(grown)$values)) {
        next
      }
      data <- grown
      ch@expr <- rlang::new_quosure(rlang::sym(name), rlang::quo_get_env(q))
      enc[[aes]] <- ch
      changed <- TRUE
      notes$as_values <- c(notes$as_values, label)
    }
    if (changed) {
      layer@encoding <- enc
      if (own) {
        layer@data <- data
      } else {
        plot@data <- data
      }
      plot@layers[[i]] <- layer
    }
  }
  plot
}

.channel_to_vl <- function(
  ch,
  aes,
  scale,
  notes,
  values = NULL,
  trained = NULL
) {
  def <- list()
  def$field <- ch$field %||% ch$expr
  if (is.null(ch$field) && !is.null(ch$expr)) {
    # Vega-Lite has no inline expression channel; the raw R text is exported as
    # the field name (approximate), so flag it rather than emit silently-invalid
    # VL. A future pass could lower it to a VL `calculate` transform.
    .vl_note(notes, paste0("expression channel '", ch$expr, "'"))
  }
  if (!is.null(ch$type) && nzchar(ch$type)) {
    def$type <- ch$type
  }
  if (isTRUE(ch$after_stat) && identical(ch$field, "count")) {
    def <- list(aggregate = "count")
  }
  if (!is.null(scale)) {
    sc <- list()
    if (.is_time_ir(scale$domain)) {
      sc <- c(sc, .vl_time_domain(.time_from_ir(scale$domain)))
    } else if (
      is.numeric(scale$domain) &&
        length(scale$domain) == 2L &&
        anyNA(scale$domain)
    ) {
      # an open (NA) end is left out and the other written as `domainMin` or
      # `domainMax`: Vega reads a null in `domain` as zero
      if (!is.na(scale$domain[1])) {
        sc$domainMin <- scale$domain[1]
      }
      if (!is.na(scale$domain[2])) {
        sc$domainMax <- scale$domain[2]
      }
    } else if (!is.null(scale$domain)) {
      sc$domain <- scale$domain
    } else if (
      length(scale$aesthetics) > 1L &&
        is.numeric(trained$range) &&
        length(trained$range) == 2L &&
        all(is.finite(trained$range))
    ) {
      # a continuous colour scale linked across colour and fill
      # (`aesthetics = c("colour", "fill")`) spans the values of both, where
      # Vega-Lite would give each channel its own field's extent
      sc$domain <- as.numeric(trained$range)
    }
    if (!is.null(scale$trans)) {
      t <- .vl_get(.VL_SCALE_TYPE, scale$trans) %||% NA_character_
      if (is.na(t)) {
        .vl_note(notes, paste0("scale transform '", scale$trans, "'"))
      } else if (t != "linear") {
        sc$type <- t
      }
    }
    colour <- aes %in% c("color", "fill")
    if (
      !is.null(scale$palette) &&
        is.character(scale$palette) &&
        length(scale$palette) > 1
    ) {
      sc$range <- if (colour) .vl_css_colours(scale$palette) else scale$palette
    }
    # a diverging colour (`scale_*_gradient2()`) puts its middle colour on
    # the midpoint, which Vega-Lite would put at the middle of the domain.
    # Blended in RGB: Vega's default HCL blending tints the white middle of
    # the default palette pink and oversaturates the sides.
    mid <- scale$midpoint
    if (
      colour &&
        !is.null(sc$range) &&
        is.numeric(mid) &&
        length(mid) == 1L &&
        is.finite(mid)
    ) {
      sc$domainMid <- mid
      sc$interpolate <- "rgb"
    }
    pal <- .named_from_ir(scale$palette)
    legend_values <- NULL
    if (is.character(pal) && !is.null(names(pal)) && !colour) {
      # a named palette of another aesthetic (shapes): its levels with a
      # value, paired by position; there is no colour to give the rest
      lv <- as.character(sc$domain %||% names(pal))
      lv <- lv[lv %in% names(pal)]
      sc$domain <- lv
      sc$range <- unname(pal[lv])
    } else if (is.character(pal) && !is.null(names(pal))) {
      # a named manual palette: Vega-Lite pairs range with domain by
      # position, so write the levels as the domain and the colours in its
      # order. The legend's levels lead: the scale's limits, else the levels
      # the trained scale keeps (those the palette names, in data order).
      # Vega-Lite's ordinal scale would give a value outside its domain the
      # next colour of the range, so the data's other levels follow, in
      # na.value, and the legend lists only the first. A level with no
      # colour, or an NA one, is the scale's na.value, as
      # `.discrete_colours()` draws it; `na.value = NA` draws nothing, which
      # Vega-Lite spells "transparent" (it rejects a null colour).
      shown <- if (!is.null(sc$domain)) {
        as.character(sc$domain)
      } else if (
        .is_trained_scale(trained) && identical(trained$type, "discrete")
      ) {
        as.character(trained$levels)
      } else {
        names(pal)
      }
      data_lv <- if (!is.null(values)) {
        lv <- .cat_levels(values)
        lv[lv %in% as.character(values)]
      }
      lv <- c(shown, setdiff(data_lv, shown))
      col <- unname(pal[lv])
      na <- scale$na_value %||% "grey50"
      if (length(na) != 1L || is.na(na)) {
        na <- "transparent"
      }
      col[is.na(col)] <- na
      sc$domain <- lv
      sc$range <- .vl_css_colours(col)
      if (length(lv) > length(shown)) {
        legend_values <- shown
      }
    }
    if (length(sc)) {
      def$scale <- sc
    }
    if (!is.null(legend_values)) {
      def$legend <- list(values = legend_values)
    }
    # a blank name draws no title: a null one, where Vega-Lite would fall
    # back to the field
    if (identical(scale$name, "")) {
      def["title"] <- list(NULL)
    } else if (!is.null(scale$name)) {
      def$title <- scale$name
    }
    # hidden breaks (`breaks = NULL`): an axis with no tick values (so no
    # ticks, labels or grid lines), or no legend
    if (isFALSE(scale$breaks)) {
      if (aes %in% c("x", "y")) {
        def$axis <- list(values = list())
      } else {
        def["legend"] <- list(NULL)
      }
    }
    # a hidden guide (`guides(color = "none")`, `guide = "none"`) draws no
    # legend
    if (identical(scale$guide, "none") && !aes %in% c("x", "y")) {
      def["legend"] <- list(NULL)
    }
  }
  if (aes %in% c("color", "fill")) {
    def <- .vl_colour_identity(def, scale, values, notes, aes)
    def <- .vl_colour_levels(def, scale, trained, values)
    def <- .vl_colour_ramp(def, trained)
    def <- .vl_colour_bins(def, trained, values, notes)
  }
  .vl_breaks(def, aes, scale, values)
}

# An identity colour (`scale_color_identity()`) draws the field's values as
# they are: Vega-Lite's null scale, which needs them as CSS colours (an R
# colour name CSS lacks is reported).
.vl_colour_identity <- function(def, scale, values, notes, aes) {
  if (!identical(scale$type, "identity")) {
    return(def)
  }
  def["scale"] <- list(NULL)
  css <- .vl_colour_from_css(unique(as.character(values[!is.na(values)])))
  if (anyNA(css)) {
    .vl_note(notes, paste0("identity ", aes, " values (not CSS colours)"))
  }
  def
}

# A scale's explicit breaks as the values its axis (x / y) or legend shows:
# numbers or levels as they are, dates and date-times as Vega-Lite DateTime
# objects in UTC. A hidden legend, and the empty axis of `breaks = NULL`,
# stay as they are.
.vl_breaks <- function(def, aes, scale, values) {
  brk <- scale$breaks
  if (is.null(brk) || is.logical(brk) && !length(brk)) {
    return(def)
  }
  if (.is_time_ir(brk)) {
    x <- .time_from_ir(brk)
    brk <- lapply(x[!is.na(x)], .vl_datetime)
  } else if (is.numeric(brk) || is.character(brk)) {
    brk <- brk[!is.na(brk)]
    if (is.character(brk)) {
      brk <- .vl_typed_domain(brk, values)
    }
  } else {
    return(def)
  }
  if (!length(brk)) {
    return(def)
  }
  if (aes %in% c("x", "y")) {
    if (!identical(def$axis$values, list())) {
      def$axis$values <- brk
    }
  } else if (!("legend" %in% names(def) && is.null(def$legend))) {
    def$legend$values <- brk
  }
  def
}

# A continuous colour channel with no colours of its own exports the
# gradient vellumplot draws, where Vega-Lite would use its blues: 17
# colours sampled evenly from the trained ramp, which Vega spreads evenly
# over the scale's domain, as vellumplot spreads the ramp over its range.
# A range that dense (one the scale gives, or one read back on import) is
# blended in RGB: between close stops that is nearest the OKLab ramp
# vellumplot draws. Measured against the trained scale, every colour is then
# within 3 CIELAB units (nine colours, or Vega's default HCL blending, reach
# 5 to 8). A diverging ramp (a `midpoint`) is not spread evenly and is left
# alone.
.vl_colour_ramp <- function(def, trained) {
  if (
    !.is_trained_scale(trained) ||
      !identical(trained$type, "continuous") ||
      !is.null(trained$midpoint) ||
      length(trained$pal256) != 256L
  ) {
    return(def)
  }
  if (is.null(def$scale$range)) {
    at <- round(seq(1, 256, length.out = .VL_RAMP_STOPS))
    def$scale$range <- .vl_css_colours(trained$pal256[at])
  }
  if (length(def$scale$range) >= .VL_RAMP_STOPS) {
    def$scale$interpolate <- "rgb"
  }
  def
}

# A binned colour channel (`scale_*_binned()`, `scale_*_steps()`) is a
# Vega-Lite threshold scale: its inner breaks as the domain and the colour
# vellumplot draws each bin in as the range, where a linear scale would blend
# the palette into a gradient (or Vega-Lite pick its own). Vega-Lite's
# thresholds are closed on the left and vellumplot's bins on the right, so a
# value on an inner break takes the next bin's colour there: reported.
.vl_colour_bins <- function(def, trained, values, notes) {
  brk <- if (.is_trained_scale(trained)) as.numeric(trained$breaks)
  if (
    !identical(trained$type, "binned") ||
      length(brk) < 2L ||
      length(trained$colors) != length(brk) - 1L
  ) {
    return(def)
  }
  inner <- brk[-c(1L, length(brk))]
  def$scale$type <- "threshold"
  def$scale$domain <- inner
  def$scale$range <- .vl_css_colours(trained$colors)
  def$scale$domainMin <- NULL
  def$scale$domainMax <- NULL
  x <- suppressWarnings(as.numeric(values))
  if (any(x %in% inner)) {
    .vl_note(notes, "binned colours closed on the right (values on a break)")
  }
  def
}

# The number of colours a continuous colour's ramp is written with.
.VL_RAMP_STOPS <- 17L

# The colour of a discrete scale's missing values as a Vega colour: the
# scale's na.value, grey50 by default; `na.value = NA` draws nothing, which
# Vega-Lite spells "transparent" (it rejects a null colour).
.vl_na_colour <- function(scale, trained) {
  na <- scale$na_value %||% trained$na_value %||% "grey50"
  if (length(na) != 1L || is.na(na)) "transparent" else .vl_css_colours(na)
}

# A discrete colour channel's domain and range, paired level by level.
# Vega-Lite pairs a range with its domain by position, and with no domain it
# sorts the field's values (null first), so an unnamed palette would land on
# the wrong levels: its levels and colours are written as the trained scale
# has them, with any other levels of the data after them in the colour the
# scale maps them to (na.value outside the limits) and kept out of the
# legend.
# A palette name resolves to its colours the same way, and a scale with no
# palette writes the default one vellumplot draws (the theme's), where
# Vega-Lite would draw its own. Missing values are a
# null level at the end of the domain, in na.value; their legend key reads
# "NA", as vellumplot labels it, or is left out when vellumplot draws none.
.vl_colour_levels <- function(def, scale, trained, values) {
  if (
    !.is_trained_scale(trained) ||
      !identical(trained$type, "discrete") ||
      is.null(values)
  ) {
    return(def)
  }
  na <- .vl_na_colour(scale, trained)
  hidden <- "legend" %in% names(def) && is.null(def$legend)
  named <- !is.null(names(.named_from_ir(scale$palette)))
  if (!named && length(trained$colors) == length(trained$levels)) {
    lv <- as.character(trained$levels)
    data_lv <- .cat_levels(values)
    extra <- setdiff(data_lv[data_lv %in% as.character(values)], lv)
    def$scale$domain <- c(lv, extra)
    # a level the legend leaves out (`breaks`) keeps its colour; one outside
    # the limits is na.value, as the trained scale maps it
    extra_col <- if (length(extra) && is.function(trained$map)) {
      tryCatch(trained$map(extra), error = function(e) NULL)
    }
    if (length(extra_col) != length(extra)) {
      extra_col <- rep(NA_character_, length(extra))
    }
    extra_col <- .vl_css_colours(extra_col)
    extra_col[is.na(extra_col)] <- na
    def$scale$range <- c(.vl_css_colours(trained$colors), extra_col)
    if (length(extra) && !hidden) {
      def$legend$values <- lv
    }
  }
  if (anyNA(values) && length(def$scale$domain)) {
    shown <- def$legend$values %||% def$scale$domain
    # limits that hold NA give the missing values their level (and legend
    # key) already, where the limits put it
    na_level <- anyNA(def$scale$domain)
    if (!na_level) {
      def$scale$domain <- c(def$scale$domain, NA)
      def$scale$range <- c(def$scale$range, na)
    }
    if (!hidden && (isTRUE(trained$na) || na_level)) {
      def$legend$labelExpr <- .vl_label_expr(values)
      # a legend's `values` array cannot hold null, but an expression can
      if (!is.null(def$legend$values)) {
        keys <- if (anyNA(shown)) shown else c(shown, NA)
        def$legend$values <- list(
          expr = .vl_expr_array(.vl_typed_domain(keys, values))
        )
      }
    } else if (!hidden) {
      def$legend$values <- .vl_typed_domain(shown[!is.na(shown)], values)
    }
  }
  # a logical's keys read FALSE / TRUE, as vellumplot labels them
  if (!hidden && is.logical(values) && is.null(def$legend$labelExpr)) {
    def$legend$labelExpr <- .vl_label_expr(values)
  }
  if (length(def$scale$domain)) {
    def$scale$domain <- .vl_typed_domain(def$scale$domain, values)
  }
  def
}

# A vector as a Vega expression array literal: text in single quotes,
# logicals as booleans, NA as null.
.vl_expr_array <- function(x) {
  el <- if (is.logical(x)) {
    ifelse(x, "true", "false")
  } else if (is.numeric(x)) {
    format(x, digits = 15, trim = TRUE)
  } else {
    .vl_expr_quote(x)
  }
  el[is.na(x)] <- "null"
  paste0("[", paste(el, collapse = ","), "]")
}

# Text as a Vega expression string literal, in single quotes.
.vl_expr_quote <- function(x) {
  paste0("'", gsub("'", "\\\\'", gsub("\\\\", "\\\\\\\\", x)), "'")
}

# Domain levels in the type of the field's values: Vega matches a domain
# value to a datum by strict equality, so the levels of a number or logical
# drawn as a category are written as numbers or booleans, not text.
.vl_typed_domain <- function(lv, values) {
  if (is.numeric(values)) {
    suppressWarnings(as.numeric(lv))
  } else if (is.logical(values)) {
    as.logical(lv)
  } else {
    lv
  }
}

# Date or date-time limits as Vega-Lite scale properties: both ends as the
# `domain`, or an open (NA) end left out, the other written as `domainMin`
# or `domainMax` (a null in `domain` would be read as a collapsed domain).
# An end alone is a DateTime object in UTC, as Vega-Lite takes no date text
# there.
.vl_time_domain <- function(x) {
  x <- .vl_hms_time(x)
  if (!anyNA(x)) {
    return(list(domain = .vl_time_values(x)))
  }
  out <- list()
  if (length(x) == 2L && !is.na(x[1])) {
    out$domainMin <- .vl_datetime(x[1])
  }
  if (length(x) == 2L && !is.na(x[2])) {
    out$domainMax <- .vl_datetime(x[2])
  }
  out
}

# A date or date-time as a Vega-Lite DateTime object in UTC; a date has no
# time of day.
.vl_datetime <- function(x) {
  x <- .vl_hms_time(x)
  lt <- as.POSIXlt(if (inherits(x, "Date")) x else as.POSIXct(x), tz = "UTC")
  out <- list(year = lt$year + 1900L, month = lt$mon + 1L, date = lt$mday)
  if (!inherits(x, "Date")) {
    sec <- as.numeric(lt$sec)
    out$hours <- lt$hour
    out$minutes <- lt$min
    out$seconds <- floor(sec)
    out$milliseconds <- round((sec - floor(sec)) * 1000)
  }
  out$utc <- TRUE
  out
}

# The `config` keys the import reads into the theme: the font size and
# colour of the axis, legend and title text, by config block, as the theme
# element and its field each sets.
.VL_CONFIG_THEME <- list(
  axis = list(
    labelFontSize = c("axis.text", "size"),
    labelColor = c("axis.text", "colour"),
    titleFontSize = c("axis.title", "size"),
    titleColor = c("axis.title", "colour")
  ),
  axisX = list(
    labelFontSize = c("axis.text.x", "size"),
    labelColor = c("axis.text.x", "colour"),
    titleFontSize = c("axis.title.x", "size"),
    titleColor = c("axis.title.x", "colour")
  ),
  axisY = list(
    labelFontSize = c("axis.text.y", "size"),
    labelColor = c("axis.text.y", "colour"),
    titleFontSize = c("axis.title.y", "size"),
    titleColor = c("axis.title.y", "colour")
  ),
  legend = list(
    labelFontSize = c("legend.text", "size"),
    labelColor = c("legend.text", "colour"),
    titleFontSize = c("legend.title", "size"),
    titleColor = c("legend.title", "colour")
  ),
  title = list(
    fontSize = c("plot.title", "size"),
    color = c("plot.title", "colour"),
    subtitleFontSize = c("plot.subtitle", "size"),
    subtitleColor = c("plot.subtitle", "colour")
  )
)

# A Vega-Lite `config` block read as theme settings (`.VL_CONFIG_THEME`):
# `elements`, the `element_text()` each theme element takes (a font size in
# px, at 96 to the inch, as points; a CSS colour as R draws it), and
# `ignored`, the keys it does not read ("axis.grid", "background", ...). The
# overlays a mark's own block draws (`config$line$point`) are read, and
# reported, with the mark.
.vl_config_theme <- function(config) {
  out <- list(elements = list(), ignored = character(0))
  if (!is.list(config) || is.null(names(config))) {
    return(out)
  }
  fields <- list()
  ignore <- function(k) out$ignored <<- c(out$ignored, k)
  overlay <- list(line = "point", trail = "point", area = c("point", "line"))
  for (block in names(config)) {
    # (Altair writes the view's default size and stroke on every spec; the
    # import reads a view's size from the view itself)
    if (identical(block, "view")) {
      next
    }
    sub <- config[[block]]
    map <- .VL_CONFIG_THEME[[block]]
    if (
      !is.list(sub) ||
        is.null(names(sub)) ||
        (is.null(map) && !block %in% names(overlay))
    ) {
      ignore(block)
      next
    }
    for (key in names(sub)) {
      if (key %in% overlay[[block]]) {
        next
      }
      to <- map[[key]]
      v <- sub[[key]]
      val <- if (is.null(to)) {
        NULL
      } else if (identical(to[2], "size")) {
        if (
          is.numeric(v) && length(v) == 1L && is.finite(v) && v > 0 && v <= 1000
        ) {
          v * 72 / 96
        }
      } else {
        col <- .vl_colour_from_css(v)
        if (!is.na(col)) col
      }
      if (is.null(val)) {
        ignore(paste0(block, ".", key))
        next
      }
      fields[[to[1]]][[to[2]]] <- val
    }
  }
  out$elements <- lapply(fields, function(f) do.call(element_text, f))
  out
}

# The theme settings of `plot` that a Vega-Lite `config` block holds (the
# ones the import reads, `.VL_CONFIG_THEME`), as that block, or NULL when it
# sets none: each font size (points, written as px at 96 to the inch) and
# colour that differs from the theme a read plot starts from. The axes are
# written per axis (`axisX`, `axisY`), as the theme draws each axis with its
# own elements (`axis.text.x`), never the shared `axis` block.
.vl_theme_config <- function(plot) {
  .vl_theme_config_parts(plot)$config
}

# The `config` block of `.vl_theme_config()` and whether it is `complete`:
# every covered setting the plot's theme changes was written (a size that is
# not one finite number, or a colour that is not one string, is not), and
# the plot draws no text the config has no key for
# (`.vl_text_outside_config()`).
.vl_theme_config_parts <- function(plot) {
  th <- plot@theme
  if (is.null(th)) {
    return(list(config = NULL, complete = TRUE))
  }
  # (each element resolved on its own through the tree: in the resolved
  # theme `axis.text.x` is the bottom labels' element, `.resolve_axis_sides()`,
  # and Vega-Lite cannot style one side of an axis, so a per-side element
  # such as `axis.text.x.bottom` is not written here but reported dropped)
  resolver <- function(theme) {
    cache <- new.env(parent = emptyenv())
    function(el) .resolve_slot(el, theme, cache)
  }
  rt <- resolver(.theme_of(plot))
  base <- resolver(.vl_theme_start(th))
  field_of <- function(res, el, field) {
    e <- res(el)
    if (S7::S7_inherits(e, .element_text)) S7::prop(e, field)
  }
  out <- list()
  complete <- TRUE
  for (block in setdiff(names(.VL_CONFIG_THEME), "axis")) {
    map <- .VL_CONFIG_THEME[[block]]
    for (key in names(map)) {
      el <- map[[key]][1]
      field <- map[[key]][2]
      v <- field_of(rt, el, field)
      if (is.null(v) || identical(v, field_of(base, el, field))) {
        next
      }
      val <- if (identical(field, "size")) {
        if (is.numeric(v) && length(v) == 1L && is.finite(v)) {
          as.numeric(v) * 96 / 72
        }
      } else if (is.character(v) && length(v) == 1L) {
        .vl_css_colours(v)
      }
      if (is.null(val)) {
        complete <- FALSE
      } else {
        out[[block]][[key]] <- val
      }
    }
  }
  if (length(.vl_text_outside_config(plot))) {
    complete <- FALSE
  }
  list(config = if (length(out)) out, complete = complete)
}

# The theme elements a plot draws text with that have no key in a Vega-Lite
# `config` block (`.VL_CONFIG_THEME`) -- a facet's strip labels, a caption, a
# tag -- and that take their size or colour from the root `text` element.
# Through them that size or colour still shows beyond what the config
# carries; an element that sets both itself (`strip.text =
# element_text(size = 9, colour = "blue")`) does not pass them on. The
# strips read their side's element: `strip.text.x` for the wrap and column
# strips, `strip.text.y` for a grid's row strips.
.vl_text_outside_config <- function(plot) {
  given <- function(nm) {
    lab <- plot@labels[[nm]]
    !is.null(lab) && !identical(lab, "") && !.is_na_label(lab)
  }
  facet <- plot@facet
  grid <- !is.null(facet) && identical(facet@type, "grid")
  drawn <- c(
    if (!is.null(facet) && (!grid || length(facet@cols))) "strip.text.x",
    if (grid && length(facet@rows)) "strip.text.y",
    if (given("caption")) "plot.caption",
    if (given("tag")) "plot.tag"
  )
  if (!length(drawn)) {
    return(character(0))
  }
  # an element inherits from `text` when its resolved size or colour moves
  # with the root's
  rt <- .resolve_theme(.theme_of(plot))
  probe <- theme(
    plot,
    text = element_text(size = 123.456, colour = "#010203")
  )
  rp <- .resolve_theme(.theme_of(probe))
  inherits_text <- function(el) {
    a <- rt[[el]]
    b <- rp[[el]]
    if (
      !S7::S7_inherits(a, .element_text) || !S7::S7_inherits(b, .element_text)
    ) {
      return(FALSE)
    }
    !identical(a@size, b@size) || !identical(a@colour, b@colour)
  }
  drawn[vapply(drawn, inherits_text, logical(1))]
}

# The theme a plot read back from Vega-Lite starts from, which its `config`
# block styles: the automatic default for deferred `theme()` tweaks, else the
# preset the theme was built from.
.vl_theme_start <- function(th) {
  if (.is_theme_tweak(th)) {
    return(.theme_auto())
  }
  .preset_theme(attr(th, "vp_preset") %||% "gray")
}

# Theme `th` without the text sizes and colours a Vega-Lite `config` block
# carries (`.vl_theme_config()`), for the spec IR: what is left is what the
# export reports as dropped. A deferred tweak loses those fields (and an
# element left with none); a full theme takes them from its preset. When the
# `config` block is `complete`, the root `text` element's size and colour
# count as carried too: they reach Vega-Lite through the elements that
# inherit them (`theme_minimal(base_size = 16)` writes every size), and no
# other drawn text inherits them.
.vl_theme_without_config <- function(th, complete = FALSE) {
  if (is.null(th)) {
    return(th)
  }
  covered <- unique(vapply(
    unlist(.VL_CONFIG_THEME, recursive = FALSE),
    `[[`,
    character(1),
    1L
  ))
  covered <- c(
    covered,
    sub("[.][xy]$", "", covered[grepl("[.][xy]$", covered)])
  )
  covered <- unique(c(covered, if (complete) "text"))
  fields <- c("size", "colour")
  if (.is_theme_tweak(th)) {
    tweaks <- attr(th, "vp_tweaks")
    for (i in seq_along(tweaks)) {
      args <- tweaks[[i]]$args
      for (nm in intersect(names(args), covered)) {
        e <- args[[nm]]
        if (!S7::S7_inherits(e, .element_text)) {
          next
        }
        for (f in fields) {
          # (only a field that is set: some S7 versions drop the attribute
          # of a field set to NULL, so the element would no longer compare
          # identical to one that never set it)
          if (!is.null(S7::prop(e, f))) {
            S7::prop(e, f) <- NULL
          }
        }
        if (all(vapply(S7::props(e), is.null, logical(1)))) {
          args[[nm]] <- NULL
        } else {
          args[[nm]] <- e
        }
      }
      tweaks[[i]]$args <- args
    }
    attr(th, "vp_tweaks") <- tweaks
    return(th)
  }
  # Vega-Lite has no preset to rebuild, so the arguments a preset was built
  # with reach it only through the config block; what that block cannot
  # carry is judged against the preset's defaults and reported.
  attr(th, "vp_preset_args") <- NULL
  start <- .vl_theme_start(th)
  for (nm in intersect(names(th), covered)) {
    e <- th[[nm]]
    if (!S7::S7_inherits(e, .element_text)) {
      next
    }
    ref <- start[[nm]]
    for (f in fields) {
      v <- if (S7::S7_inherits(ref, .element_text)) S7::prop(ref, f)
      if (!identical(S7::prop(e, f), v)) {
        S7::prop(e, f) <- v
      }
    }
    th[[nm]] <- e
  }
  th
}

# `ir_plot` with each position scale's `limits` function (which the spec IR
# cannot hold) replaced by the limits it gives, as the plot `plot` draws
# them: a continuous scale's over the trained range, a discrete scale's
# levels in the order it gives them. A function it cannot evaluate, or one whose
# limits differ by panel (a free facet axis), is dropped and reported.
.vl_function_limits <- function(ir_plot, plot, notes) {
  fun <- which(vapply(
    ir_plot@scales,
    function(s) is.function(s@domain),
    logical(1)
  ))
  if (!length(fun)) {
    return(ir_plot)
  }
  # (its warnings come again from the export's own build of the plot)
  trained <- tryCatch(
    suppressWarnings(.build_panels(plot))$scales,
    error = function(e) NULL
  )
  for (i in fun) {
    s <- ir_plot@scales[[i]]
    aes <- s@aesthetic
    free <- aes %in% c("x", "y") && .resolve_for(plot, aes) == "independent"
    rng <- if (!free) trained[[aes]]$data_range
    lim <- if (!free && identical(s@type, "discrete")) {
      # a discrete scale's function limits as the levels it gives the
      # levels the plot trains without them, in order
      .vl_discrete_function_limits(trained, aes)
    } else if (
      is.numeric(rng) &&
        length(rng) == 2L &&
        all(is.finite(rng)) &&
        !isTRUE(trained[[aes]]$discrete)
    ) {
      switch(
        s@type,
        date = structure(as.numeric(rng), class = "Date"),
        datetime = .POSIXct(as.numeric(rng), tz = "UTC"),
        time = NULL,
        as.numeric(rng)
      )
    }
    if (is.null(lim)) {
      .vl_note(
        notes,
        paste0(
          "limits function (",
          aes,
          if (free) ", limits differ by panel",
          ")"
        )
      )
    }
    ir_plot@scales[[i]]@domain <- lim
  }
  ir_plot
}

# The levels the `limits` function of the discrete scale `aes` gives the
# levels the plot's axis trains without it, as the plot's trained scales
# `trained` hold them, or NULL when the training failed. The missing values'
# level, when the function keeps it, is `NA`, which the domain writes as
# null, as Vega-Lite reads a missing value.
.vl_discrete_function_limits <- function(trained, aes) {
  lv <- trained[[aes]]$levels
  if (isTRUE(trained[[aes]]$discrete) && length(lv)) as.character(lv)
}

# Band positions `v` on a discrete axis with levels `levels` (1 is the first
# level), as the text Vega-Lite reads there: a whole band as its level.
# Vega-Lite reads any other number as a category of its own, which it draws
# in a band added for it; that is reported, naming the position `what`.
.vl_band_datum <- function(v, levels, what, notes) {
  n <- length(levels)
  whole <- is.finite(v) & v == round(v) & v >= 1 & v <= n
  out <- format(v, digits = 15, trim = TRUE)
  out[whole] <- as.character(levels[v[whole]])
  where <- if (any(v[!whole] > n)) {
    "past the last band"
  } else if (any(v[!whole] < 1)) {
    "before the first band"
  } else {
    "between the bands"
  }
  if (!all(whole)) {
    .vl_note_differ(
      notes,
      paste0(
        what,
        " ",
        where,
        " of a discrete axis (Vega-Lite draws it in a band of its own)"
      )
    )
  }
  out
}

# A rule's finite intercepts, as the values Vega-Lite reads on its axis: a
# number on a date or date-time axis as the date or date-time it stands
# for (days or seconds since 1970), so it exports as one. A missing one is
# left out, as vellumplot draws no rule for it. NULL when none is left or
# they are not numbers, dates or date-times.
.vl_intercept_values <- function(val, trained) {
  if (inherits(val, "hms")) {
    val <- .vl_hms_time(val)
  }
  temporal <- inherits(val, c("Date", "POSIXct"))
  if (!length(val) || !(is.numeric(val) || temporal)) {
    return(NULL)
  }
  val <- val[is.finite(as.numeric(val))]
  if (!length(val)) {
    return(NULL)
  }
  unit <- .vl_time_unit(trained)
  if (!temporal && identical(unit, "day")) {
    val <- structure(as.numeric(val), class = "Date")
  } else if (!temporal && identical(unit, "second")) {
    val <- .POSIXct(as.numeric(val), tz = "UTC")
  }
  val
}

# The zone a date or date-time column is labelled in: "UTC" for a date
# (Vega-Lite reads `YYYY-MM-DD` as UTC midnight) or a date-time in UTC or
# GMT, "" for one in the session's zone, else its zone's name; NULL for
# anything else.
.vl_time_zone <- function(x) {
  if (inherits(x, "Date")) {
    return("UTC")
  }
  if (!inherits(x, "POSIXct")) {
    return(NULL)
  }
  tz <- attr(x, "tzone")[1] %||% ""
  if (is.na(tz)) {
    return("")
  }
  utc <- c("UTC", "GMT", "Etc/UTC", "Etc/GMT", "Etc/UCT", "UCT", "Zulu")
  if (tz %in% utc) "UTC" else tz
}

# A time of day (`hms`) as the date-time Vega-Lite draws it at: its clock
# time on 1 January 1970, UTC. Anything else passes through.
.vl_hms_time <- function(x) {
  if (inherits(x, "hms")) .POSIXct(as.numeric(x), tz = "UTC") else x
}

# The d3 format of a time of day, as `hms` prints it.
.VL_HMS_FORMAT <- "%H:%M:%S"

# Is an imported field definition a time of day: temporal, and labelled on
# its axis or legend with a clock time alone?
.vl_is_hms_def <- function(def) {
  fmt <- def$axis$format %||% def$legend$format
  identical(def$type, "temporal") &&
    is.character(fmt) &&
    length(fmt) == 1L &&
    fmt %in% c(.VL_HMS_FORMAT, "%H:%M")
}

# Date-times on 1 January 1970 (or its end, 24:00:00) -> times of day
# (`hms`), the reverse of `.vl_hms_time()`: the clock time in the zone the
# date-times are in, UTC or, read on a local scale, the session's. A Date or
# a date-time on any other day is left as it is.
.vl_hms_from <- function(x) {
  if (!inherits(x, "POSIXct")) {
    return(x)
  }
  secs <- as.numeric(as.POSIXct(
    format(x, "%Y-%m-%d %H:%M:%OS6"),
    tz = "UTC",
    format = "%Y-%m-%d %H:%M:%OS"
  ))
  ok <- is.na(secs) | (secs >= 0 & secs <= 86400)
  if (!all(ok)) {
    return(x)
  }
  .new_hms(secs)
}

# An imported scale record on a time-of-day field (`hms_field`, set when its
# definition is labelled with a clock time): once the field reads back as
# `hms`, a time scale whose limits and breaks are times of day too. A field
# that stayed a date-time (a time past 24 hours) keeps its date-time scale,
# and with no inline data the limits and breaks decide.
.vl_hms_scale <- function(srec, data) {
  field <- srec$hms_field
  srec$hms_field <- NULL
  if (is.null(field)) {
    return(srec)
  }
  slots <- intersect(c("domain", "breaks"), names(srec))
  slots <- slots[vapply(srec[slots], .is_time_ir, logical(1))]
  vals <- lapply(srec[slots], function(v) .vl_hms_from(.time_from_ir(v)))
  col <- if (is.data.frame(data)) data[[field]]
  hms_col <- if (is.null(col)) {
    all(vapply(vals, inherits, logical(1), what = "hms"))
  } else {
    inherits(col, "hms")
  }
  if (!hms_col || !all(vapply(vals, inherits, logical(1), what = "hms"))) {
    return(srec)
  }
  srec$type <- "time"
  srec$date_labels <- NULL
  srec[slots] <- lapply(vals, .time_to_ir)
  srec
}

# Vega-Lite draws a discrete y from the top down, its first level at the
# top, where vellumplot draws it from the bottom up. A discrete y whose scale
# is not reversed (as `spec_to_vegalite()` writes one) imports in reverse, so
# it draws as Vega-Lite does: a scale domain as the y limits, reversed; else
# the y column's levels reversed, as a factor, which keeps a missing value's
# band (on top, where Vega-Lite draws a null) and each free panel's own
# levels; else, when another channel reads the same field (whose order the
# factor would change too), the y limits, unless a missing value or an
# independent y needs the factor, which is reported. Returns the scales and
# the data.
# The fields a view reads on any channel but y (its layers' too), and a
# facet's.
.vl_fields_used <- function(view, facet = NULL, channel = "y") {
  walk <- function(x) {
    if (!is.list(x)) {
      return(character())
    }
    nm <- names(x) %||% rep("", length(x))
    c(
      if (is.character(x[["field"]])) x[["field"]],
      unlist(lapply(x[nm != "data"], walk), use.names = FALSE)
    )
  }
  # (a layered view's own encoding is its layers')
  views <- if (!is.null(view$layer)) c(list(view), view$layer) else list(view)
  enc <- lapply(views, function(v) {
    v$encoding[setdiff(names(v$encoding), channel)]
  })
  unique(c(walk(enc), walk(facet)))
}

# `data` with the `fields` a sort made factors of (`sorts`) back as text,
# for the x order to apply instead.
.vl_unsorted <- function(data, fields, sorts) {
  for (f in intersect(intersect(fields, names(sorts)), names(data))) {
    if (is.factor(data[[f]])) {
      data[[f]] <- as.character(data[[f]])
    }
  }
  data
}

# A discrete x Vega-Lite sorts by its values (`x_order`: "ascending", its
# default, or "descending"): a column whose levels run that way, a null
# placed as Vega-Lite places it, first in ascending order and last in
# descending. A column with no missing values sorted ascending is left as it
# is, as vellumplot sorts it so too. A null comes first on any other channel
# too, but a descending field another channel reads keeps its order, which
# the factor would change there too, and is reported.
.vl_discrete_x_from_vl <- function(data, x_order, used, note_dropped = NULL) {
  for (f in intersect(names(x_order), names(data))) {
    x <- data[[f]]
    desc <- identical(x_order[[f]], "descending")
    if (is.factor(x) || (!desc && !anyNA(x))) {
      next
    }
    if (desc && f %in% used) {
      if (!is.null(note_dropped)) {
        note_dropped(paste0(
          "the order of discrete x '",
          f,
          "' (its field is on another channel)"
        ))
      }
      next
    }
    levs <- .cat_levels(x)
    levs <- if (desc) c(rev(levs), if (anyNA(x)) NA) else c(NA, levs)
    data[[f]] <- .level_factor(as.character(x), levs)
  }
  data
}

# Vega-Lite sorts a discrete x's values with the numbers a datum adds, but
# a number and a text compare as neither smaller nor larger, so the number
# keeps its place in the layer order: after the bands of a layer above it.
# vellumplot sorts the number's band, read as text, among the others; a
# field in ascending order as a factor keeps its bands first, and the
# datum's band comes after them. A field of numbers written as text sorts
# with the datum in Vega-Lite too, and is left as it is.
.vl_number_band_last <- function(data, x_order) {
  if (is.null(data)) {
    return(data)
  }
  for (f in intersect(names(x_order), names(data))) {
    x <- data[[f]]
    if (!identical(x_order[[f]], "ascending") || !is.character(x)) {
      next
    }
    v <- x[!is.na(x)]
    if (!length(v) || !anyNA(suppressWarnings(as.numeric(v)))) {
      next
    }
    data[[f]] <- .level_factor(x, .cat_levels(x))
  }
  data
}

.vl_discrete_y_from_vl <- function(
  scales,
  data,
  fields,
  used,
  independent,
  note_dropped,
  sorted = character(),
  layer_data = list(),
  last = character()
) {
  is_y <- vapply(
    scales,
    function(s) identical(s$aesthetic, "y") && identical(s$type, "discrete"),
    logical(1)
  )
  dom <- NULL
  for (s in scales[is_y]) {
    dom <- dom %||% s$domain
  }
  limits <- function(levs) {
    scales[is_y] <- lapply(scales[is_y], function(s) {
      s$domain <- rev(levs)
      s
    })
    scales
  }
  done <- function(scales) {
    list(scales = scales, data = frames[[1]], layer_data = frames[-1])
  }
  # the view's rows and each layer's own: the y fields of all of them share
  # the scale
  frames <- c(list(data), layer_data)
  if (!is.null(dom)) {
    return(done(limits(unlist(dom, use.names = FALSE))))
  }
  cols <- unique(unlist(lapply(frames, function(d) {
    if (is.data.frame(d)) intersect(fields, names(d))
  })))
  values <- unlist(
    lapply(frames, function(d) {
      if (is.data.frame(d)) as.list(d[intersect(cols, names(d))])
    }),
    recursive = FALSE
  )
  if (!length(cols)) {
    return(done(scales))
  }
  if (!any(cols %in% used)) {
    # the fields of one y share its scale, whose order runs over all of them
    levs <- rev(.cat_levels(values))
    # the bands numbers add after the field's layer (`last`) go below its
    # levels, as `.vl_number_band_last()` puts them after an x's; a field of
    # numbers written as text sorts them among its own
    v <- unlist(values, use.names = FALSE)
    v <- as.character(v[!is.na(v)])
    if (length(last) && !anyNA(suppressWarnings(as.numeric(v)))) {
      levs <- rev(.cat_levels(c(values, list(last))))
    } else {
      levs <- c(rev(setdiff(last, levs)), levs)
    }
    # a sorted field's missing values come after its levels, top down, so at
    # the bottom; an unsorted one's null is on top, as its trailing NA band
    if (anyNA(unlist(values[names(values) %in% sorted], use.names = FALSE))) {
      levs <- c(NA, levs)
    }
    frames <- lapply(frames, function(d) {
      for (f in intersect(cols, names(d))) {
        x <- d[[f]]
        d[[f]] <- .level_factor(as.character(x), levs, is.ordered(x))
      }
      d
    })
  } else if (!independent && !anyNA(unlist(values, use.names = FALSE))) {
    levs <- .cat_levels(values)
    scales <- limits(c(levs, setdiff(last, levs)))
  } else {
    note_dropped(paste0(
      "the top-down order of discrete y '",
      paste(cols, collapse = "', '"),
      "' (its field is on another channel)"
    ))
  }
  done(scales)
}

# A discrete y sorted "descending" runs from the last level at the top down
# to the first, which is vellumplot's ascending order from the bottom up;
# Vega-Lite draws a null below them all, so the y `fields` with missing
# values become factors with an NA level first. A field another channel reads
# too keeps its missing values on top, as the factor would reorder that
# channel.
.vl_descending_null <- function(data, fields, used) {
  cols <- if (is.data.frame(data)) setdiff(intersect(fields, names(data)), used)
  for (f in cols) {
    x <- data[[f]]
    if (anyNA(x) && !is.factor(x)) {
      data[[f]] <- .level_factor(as.character(x), c(NA, .cat_levels(x)))
    }
  }
  data
}

# An imported scale record on a temporal field (`time_field`) whose values
# read back as dates: limits and breaks that read as date-times at UTC
# midnight (epoch milliseconds, as a size scale's domain is written) are
# those dates, on a date scale.
.vl_date_scale <- function(srec, data) {
  field <- srec$time_field
  srec$time_field <- NULL
  col <- if (is.data.frame(data) && is.character(field)) data[[field]]
  if (!inherits(col, "Date")) {
    return(srec)
  }
  slots <- intersect(c("domain", "breaks"), names(srec))
  slots <- slots[vapply(srec[slots], .is_time_ir, logical(1))]
  vals <- lapply(srec[slots], .time_from_ir)
  # a slot already read as dates (a legend's DateTime objects with no time
  # of day) stays as it is
  timed <- vapply(vals, inherits, logical(1), what = "POSIXct")
  midnight <- vapply(
    vals[timed],
    function(x) all(is.na(x) | as.numeric(x) %% 86400 == 0),
    logical(1)
  )
  if (!any(timed) || !all(midnight)) {
    return(srec)
  }
  srec[slots[timed]] <- lapply(vals[timed], function(x) {
    .time_to_ir(structure(as.numeric(x) %/% 86400, class = "Date"))
  })
  srec$type <- "date"
  srec
}

# The reverse of `.vl_datetime()`: a DateTime object -> a Date (no time of
# day) or a POSIXct; epoch milliseconds or date text as
# `.vl_parse_temporal()` reads them; NULL for anything else. A DateTime's
# clock time is in UTC with `utc: true` and in local time without, as
# Vega-Lite reads it; the date-time is in UTC on a utc scale and in the
# session's zone on a local one (`local`).
.vl_datetime_from <- function(d, local = FALSE) {
  if (is.numeric(d) || is.character(d)) {
    out <- .vl_parse_temporal(d, local)
    return(if (inherits(out, c("Date", "POSIXct"))) out)
  }
  if (!is.list(d) || is.null(d[["year"]])) {
    return(NULL)
  }
  bad <- function(what) {
    cli::cli_abort(
      c("Cannot read a Vega-Lite DateTime.", "x" = "{what}"),
      class = "vellumplot_bad_spec"
    )
  }
  # a month is its number or its English name, in full or abbreviated, in
  # any case ("Mar", "march"); one of another form is refused, not read as
  # January
  month <- d[["month"]] %||% 1
  if (is.character(month) && length(month) == 1L) {
    key <- tolower(month)
    month <- match(key, tolower(month.name))
    if (is.na(month)) {
      month <- match(key, tolower(month.abb))
    }
    if (is.na(month)) {
      bad(paste0("`month` \"", d[["month"]], "\" is no month name."))
    }
  }
  # each part a whole number in its range, as sprintf() and the date
  # arithmetic below need
  parts <- list(
    year = list(d[["year"]], c(0, 9999)),
    month = list(month, c(1, 12)),
    date = list(d[["date"]] %||% 1, c(1, 31)),
    hours = list(d[["hours"]] %||% 0, c(0, 24)),
    minutes = list(d[["minutes"]] %||% 0, c(0, 59)),
    seconds = list(d[["seconds"]] %||% 0, c(0, 59)),
    milliseconds = list(d[["milliseconds"]] %||% 0, c(0, 999))
  )
  for (k in names(parts)) {
    v <- parts[[k]][[1]]
    r <- parts[[k]][[2]]
    whole <- is.numeric(v) &&
      length(v) == 1L &&
      is.finite(v) &&
      v == round(v) &&
      v >= r[1] &&
      v <= r[2]
    if (!whole) {
      bad(paste0(
        "`",
        k,
        "` must be a whole number from ",
        r[1],
        " to ",
        r[2],
        "."
      ))
    }
    parts[[k]] <- v
  }
  day <- sprintf("%04d-%02d-%02d", parts$year, parts$month, parts$date)
  out <- as.Date(day, format = "%Y-%m-%d")
  if (is.na(out)) {
    bad(paste0("`", day, "` is no date."))
  }
  clock <- c("hours", "minutes", "seconds", "milliseconds")
  if (!any(clock %in% names(d))) {
    return(out)
  }
  # 24:00 is the next day's midnight; the clock time is read as text, so a
  # local one falls on the zone's offset of that day
  if (parts$hours == 24) {
    out <- out + 1L
    parts$hours <- 0
  }
  wall <- as.numeric(out) *
    86400 +
    parts$hours * 3600 +
    parts$minutes * 60 +
    parts$seconds +
    parts$milliseconds / 1000
  at <- if (isTRUE(d[["utc"]])) wall else .vl_local_instant(wall)
  .POSIXct(at, tz = if (local) "" else "UTC")
}

# The session zone's offset from UTC at instants `t` (seconds since the
# epoch), in seconds: `gmtoff`, where the platform gives it (`gmtoff`
# FALSE skips it), else the local clock time read as UTC.
.vl_zone_offset <- function(t, gmtoff = TRUE) {
  if (gmtoff) {
    off <- as.POSIXlt(.POSIXct(t, tz = ""))$gmtoff
    if (length(off) == length(t) && !anyNA(off[!is.na(t)])) {
      return(as.numeric(off))
    }
  }
  lt <- format(.POSIXct(t, tz = ""), "%Y-%m-%d %H:%M:%OS6")
  as.numeric(as.POSIXct(lt, tz = "UTC", format = "%Y-%m-%d %H:%M:%OS")) - t
}

# Local clock times, given as their seconds on a UTC clock (`wall`), -> the
# instants they name in the session's zone, as JavaScript reads them: a
# clock time the zone skips (a spring-forward gap) is moved forward by the
# gap, and one it passes twice (falling back) is the earlier instant.
# The clock times are resolved all at once, as an imported column of
# date-times can be long.
.vl_local_instant <- function(wall) {
  # the offsets in force around each clock time (a day before and after it
  # covers any one change of offset), each tried as the instant's own; an
  # instant that holds both is the earlier, one that holds neither (a gap)
  # moves forward by it
  before <- .vl_zone_offset(wall - 86400)
  after <- .vl_zone_offset(wall + 86400)
  hi <- pmax(before, after)
  lo <- pmin(before, after)
  early <- wall - hi
  late <- wall - lo
  ok_early <- .vl_zone_offset(early) == hi
  ok_late <- .vl_zone_offset(late) == lo
  out <- ifelse(ok_early, early, ifelse(ok_late, late, wall - before))
  out[is.na(wall)] <- NA_real_
  out
}

# A domain's ends (DateTime objects, date text or epoch milliseconds, a null
# an open end) -> one Date or POSIXct vector, NA at an open end; NULL when
# an end is unread or the ends mix dates with date-times.
.vl_datetimes_from <- function(ends, local = FALSE) {
  x <- lapply(ends, function(e) if (!is.null(e)) .vl_datetime_from(e, local))
  given <- !vapply(ends, is.null, logical(1))
  read <- !vapply(x, is.null, logical(1))
  if (!any(given) || any(given & !read)) {
    return(NULL)
  }
  cls <- unique(vapply(x[read], function(e) class(e)[1], ""))
  if (length(cls) != 1L) {
    return(NULL)
  }
  na <- x[read][[1]][NA_integer_]
  do.call(c, lapply(x, function(e) e %||% na))
}

# Dates or date-times as Vega-Lite reads them: a date as `YYYY-MM-DD`, which
# Vega parses as UTC midnight, and a date-time as ISO 8601 in UTC, the forms
# the inline data takes (`.values_to_vl()`).
.vl_time_values <- function(x) {
  if (inherits(x, "Date")) {
    return(as.character(x))
  }
  format(x, "%Y-%m-%dT%H:%M:%OS3Z", tz = "UTC")
}

# Column-wise inline values -> Vega-Lite row-wise `values`. A time of day
# (`hms`, stored as seconds) is an ISO 8601 date-time on 1 January 1970 UTC
# in a field some channel reads as temporal (`times`), else the text `hms`
# prints it as, for a discrete channel.
.values_to_vl <- function(data_ir, times = character()) {
  if (is.null(data_ir) || is.null(data_ir$values)) {
    return(NULL)
  }
  cols <- data_ir$values
  # (vellumplot's own hidden columns, such as a per-row nudge, are not data)
  cols <- cols[!.is_hidden_col(names(cols))]
  types <- data_ir$value_types %||% list()
  for (nm in names(cols)) {
    # an infinite date or date-time ("-Inf", "Inf") is no date to Vega-Lite:
    # a channel on it is drawn at the view's edge (`.vl_infinite_positions()`)
    # and the value itself is written as null
    if (isTRUE(types[[nm]] %in% c("Date", "POSIXct"))) {
      x <- cols[[nm]]
      x[!is.na(x) & x %in% c("Inf", "-Inf")] <- NA
      cols[[nm]] <- x
    }
    if (identical(types[[nm]], "POSIXct")) {
      # the spec stores a date-time as UTC wall-clock text with a space, which
      # a browser's date parser reads as local time (or rejects); ISO 8601 with
      # a `Z` is the instant everywhere
      x <- cols[[nm]]
      ok <- !is.na(x)
      x[ok] <- format(
        as.POSIXct(x[ok], tz = "UTC"),
        "%Y-%m-%dT%H:%M:%OS3Z",
        tz = "UTC"
      )
      cols[[nm]] <- x
    } else if (identical(types[[nm]], "hms")) {
      x <- .new_hms(as.numeric(unlist(cols[[nm]])))
      cols[[nm]] <- if (nm %in% times) {
        out <- format(.vl_hms_time(x), "%Y-%m-%dT%H:%M:%OS3Z", tz = "UTC")
        out[is.na(x)] <- NA
        out
      } else {
        out <- format(x)
        out[is.na(x)] <- NA
        out
      }
    }
  }
  # a frame with no columns (an imported view whose layers hold the data)
  # has no rows to write
  if (!length(cols)) {
    return(NULL)
  }
  n <- length(cols[[1]])
  rows <- lapply(seq_len(n), function(i) {
    lapply(cols, function(col) col[[i]])
  })
  rows
}

# A faceted spec's resolve lattice -> Vega-Lite's facet-level `resolve`: each
# independent scale becomes `resolve.scale.<channel> = "independent"`, with the
# matching guide made independent too -- `resolve.axis` for x / y (each panel
# draws its own axis, as free facet scales do) and `resolve.legend` for the
# rest (one legend per panel). Shared is Vega-Lite's facet default, so shared
# entries are left out. An aesthetic with no Vega-Lite channel is reported.
# NULL when nothing is independent.
.resolve_to_vl <- function(resolve, notes, channels = list()) {
  out <- list()
  for (aes in names(resolve)) {
    if (!identical(resolve[[aes]], "independent")) {
      next
    }
    # a colour aesthetic resolves on the channels its layers drew it on (a
    # bordered point's `fill` and `stroke`)
    chs <- channels[[aes]] %||% .vl_get(.VL_RESOLVE, aes)
    if (is.null(chs)) {
      .vl_note(notes, paste0("resolve '", aes, "'"))
      next
    }
    for (ch in chs) {
      out$scale[[ch]] <- "independent"
      guide <- if (ch %in% c("x", "y")) "axis" else "legend"
      out[[guide]][[ch]] <- "independent"
    }
  }
  if (length(out)) out[intersect(c("scale", "axis", "legend"), names(out))]
}

# Vega-Lite's facet-level `resolve` -> the resolve lattice. An independent
# scale maps back to its aesthetic. A guide made independent over a shared
# scale (separate axes / legends showing one scale) has no vellumplot
# equivalent and is reported in `dropped`, as is a channel with no aesthetic.
.resolve_from_vl <- function(res) {
  resolve <- list()
  dropped <- character(0)
  sc <- res$scale %||% list()
  for (ch in names(sc)) {
    if (!identical(sc[[ch]], "independent")) {
      next
    }
    aes <- .vl_get(.VL_RESOLVE_INV, ch)
    if (is.null(aes)) {
      dropped <- c(dropped, paste0("resolve.scale '", ch, "'"))
      next
    }
    resolve[[aes]] <- "independent"
  }
  for (guide in c("axis", "legend")) {
    g <- res[[guide]] %||% list()
    for (ch in names(g)) {
      if (
        identical(g[[ch]], "independent") &&
          !identical(sc[[ch]], "independent")
      ) {
        dropped <- c(
          dropped,
          paste0("resolve.", guide, " '", ch, "' over a shared scale")
        )
      }
    }
  }
  list(resolve = resolve, dropped = dropped)
}

# The x and y values of blank (`expand_limits()`) layer records, by
# aesthetic, as Vega-Lite domain values: numbers, text, or date-time objects.
# An aesthetic other than x and y, or values read from no inline column, are
# reported as dropped. A missing or non-finite value extends nothing, and
# neither does one outside its scale's transform (a value <= 0 on a log
# scale, < 0 on a sqrt one), as the scale drops it when it trains; an
# aesthetic left with no value is not extended. `trans` names each
# aesthetic's scale transform. A record that also names a facet variable
# (one of `facets`) widens only its own panels in the scene, but a
# Vega-Lite domain is shared by every panel of the facet, so its values
# widen every panel, which is reported as drawn differently.
.vl_blank_extents <- function(
  layers,
  notes,
  trans = list(),
  facets = character()
) {
  out <- list()
  for (L in layers) {
    rec <- L$data
    by <- intersect(facets, names(rec$values))
    if (length(by)) {
      .vl_note_differ(
        notes,
        paste0(
          "expand_limits() by facet variable ",
          paste0("'", by, "'", collapse = ", "),
          " (Vega-Lite widens every panel)"
        )
      )
    }
    for (aes in names(L$encoding)) {
      field <- L$encoding[[aes]]$field
      vals <- if (.is_string(field)) rec$values[[field]]
      if (!aes %in% c("x", "y") || is.null(vals)) {
        .vl_note(notes, paste0("expand_limits() on '", aes, "'"))
        next
      }
      vals <- unique(unlist(vals, use.names = FALSE))
      vals <- vals[!is.na(vals)]
      type <- rec$value_types[[field]] %||% ""
      if (is.numeric(vals)) {
        vals <- vals[is.finite(vals)]
        if (!type %in% c("Date", "POSIXct", "hms")) {
          tt <- .vl_get(.VL_SCALE_TYPE, trans[[aes]] %||% "identity")
          vals <- switch(
            tt %||% "linear",
            log = vals[vals > 0],
            sqrt = vals[vals >= 0],
            vals
          )
        }
      }
      if (!length(vals)) {
        next
      }
      vals <- switch(
        type,
        Date = lapply(as.Date(vals), .vl_datetime),
        POSIXct = lapply(as.POSIXct(vals, tz = "UTC"), .vl_datetime),
        hms = lapply(
          as.POSIXct(vals, tz = "UTC", origin = "1970-01-01"),
          .vl_datetime
        ),
        factor = ,
        ordered = as.list(as.character(vals)),
        as.list(vals)
      )
      out[[aes]] <- c(out[[aes]], vals)
    }
  }
  out
}

# Does an exported x / y encoding need `scale: {zero: false}`? Yes for
# a continuous (linear / sqrt) position scale whose trained domain leaves zero
# out, when the export sets no explicit domain (which Vega-Lite would honour
# anyway). A log scale never includes zero in Vega-Lite either.
.vl_zero_false <- function(sc, def) {
  if (is.null(sc) || !identical(sc$type, "continuous") || isTRUE(sc$discrete)) {
    return(FALSE)
  }
  # `[[` matches exactly, where `$domain` would also take `domainMax`
  # a domain that only extends the data's (`unionWith`) still trains on it
  dom <- def$scale[["domain"]]
  fixed <- !is.null(dom) && !(is.list(dom) && !is.null(dom$unionWith))
  if (fixed || identical(def$scale$type, "log")) {
    return(FALSE)
  }
  if (.vl_bins(def) || identical(def$aggregate, "count")) {
    return(FALSE)
  }
  if (!is.null(sc$time_unit)) {
    return(FALSE)
  }
  dom <- suppressWarnings(range(as.numeric(sc$domain), finite = TRUE))
  all(is.finite(dom)) && (dom[1] > 0 || dom[2] < 0)
}

# A layer's tooltip quosure -> a Vega-Lite tooltip definition: a bare column
# is one field; any other expression lists the columns it reads (approximate,
# reported), as Vega-Lite has no expression tooltip.
.tooltip_to_vl <- function(q, notes) {
  e <- rlang::quo_get_expr(q)
  if (is.symbol(e)) {
    return(list(field = rlang::as_string(e)))
  }
  if (is.character(e) && length(e) == 1L) {
    return(list(value = e))
  }
  # an imported tooltip goes back out as it came in
  orig <- attr(q, "vellumplot_vl_tooltip")
  if (!is.null(orig)) {
    return(orig)
  }
  vars <- setdiff(all.vars(e), c("T", "F"))
  if (!length(vars)) {
    .vl_note(notes, "tooltip expression")
    return(NULL)
  }
  .vl_note(notes, "tooltip expression (exported as its fields)")
  lapply(vars, function(v) list(field = v))
}

# A layer's `href` quosure -> Vega-Lite's href channel, which a Vega view
# opens when the mark is clicked: a bare column is its field, a string the
# one link of every mark. Vega-Lite has no expression channel, so any other
# expression is reported and left out.
.href_to_vl <- function(q, notes) {
  e <- rlang::quo_get_expr(q)
  if (is.symbol(e)) {
    return(list(field = rlang::as_string(e), type = "nominal"))
  }
  if (is.character(e) && length(e) == 1L && !is.na(e)) {
    return(list(value = e))
  }
  .vl_note(notes, "href expression")
  NULL
}

# The interactive channels vellumplot drops from each layer of `plot`, as
# they vary within the rows one element of a stat stands for
# (`.realign_meta()`: a bar that counts its rows, a histogram's bin, a
# frequency polygon's group), by layer index: those across all panels. A box
# plot, which vellumplot draws from all its rows, is a Vega-Lite aggregate:
# a tooltip or link that varies within one box would split it, so it counts
# as dropped too. The plot is built with its interactivity, which the export
# takes off before its own build, and quietly, as the export's own build
# reports; only when a layer with a tooltip or link summarises its rows (a
# stat, a bar that counts them, a box plot), as a layer drawn one element
# per row drops none.
.vl_interactivity_dropped <- function(plot) {
  can_drop <- function(l) {
    counted_bar <- identical(l@mark, "bar") &&
      !all(c("x", "y") %in% names(l@encoding))
    any(c("tooltip", "href") %in% names(l@interactivity)) &&
      (!identical(l@stat, "identity") ||
        counted_bar ||
        identical(l@mark, "boxplot"))
  }
  if (
    !S7::S7_inherits(plot, PlotSpec) ||
      !any(vapply(plot@layers, can_drop, logical(1)))
  ) {
    return(list())
  }
  built <- tryCatch(
    suppressMessages(suppressWarnings(.build_panels(plot))),
    error = function(e) NULL
  )
  lapply(seq_along(plot@layers), function(i) {
    # an `after_stat()` value (`tooltip = after_stat(count)`) is the
    # aggregate's own output, which Vega-Lite computes per element too
    ia <- plot@layers[[i]]@interactivity
    stat_out <- Filter(
      function(nm) !is.null(.after_stat_inner(ia[[nm]])),
      intersect(c("tooltip", "href"), names(ia))
    )
    unique(unlist(lapply(built$panels, function(p) {
      RL <- if (i <= length(p$resolved)) p$resolved[[i]]
      c(
        RL$dropped_interactivity,
        setdiff(.vl_element_varying(RL), stat_out)
      )
    })))
  })
}

# The tooltip and link of a layer (resolved, `RL`) that vary within one
# element Vega-Lite draws from several of vellumplot's: a box plot's box
# (its discrete position and its group), and a frequency polygon's whole
# line (its group), where vellumplot keeps one per bin. A field that varies
# along the line joins the line's groups in Vega-Lite and splits it. The
# empty bins that pad a polygon stand for no row, so their missing value
# is left out; a missing link in a box or a bin with rows counts.
.vl_element_varying <- function(RL) {
  if (is.null(RL$meta)) {
    return(NULL)
  }
  freqpoly <- identical(RL$mark, "line") && identical(RL$stat, "bin")
  if (!identical(RL$mark, "boxplot") && !freqpoly) {
    return(NULL)
  }
  parts <- c(
    if (!freqpoly) Filter(Negate(is.numeric), RL$values[c("x", "y")]),
    list(.group_key(RL))
  )
  parts <- Filter(length, parts)
  els <- RL$source$elements
  varies <- function(nm) {
    v <- RL$meta[[nm]]
    if (length(v) <= 1L) {
      return(FALSE)
    }
    key <- if (length(parts)) interaction(parts, drop = TRUE) else 1L
    key <- rep_len(key, length(v))
    if (freqpoly && !is.null(els) && .element_rows_n(els) == length(v)) {
      has_rows <- lengths(.element_rows_at(els, seq_along(v))) > 0L
      v <- v[has_rows]
      key <- key[has_rows]
    }
    any(
      tapply(v, key, function(z) length(unique(z)) > 1L),
      na.rm = TRUE
    )
  }
  Filter(varies, c("tooltip", "href"))
}

# A Vega-Lite title or subtitle text as one string: an array of lines
# joined by newlines, as vellumplot draws a label with them; NULL when it is
# none or blank.
.vl_title_text <- function(x) {
  if (is.list(x)) {
    x <- unlist(x, use.names = FALSE)
  }
  if (!is.character(x) || !length(x)) {
    return(NULL)
  }
  x <- paste(x, collapse = "\n")
  if (nzchar(trimws(x))) x
}

# The reverse: an href channel's field as the column, its value as the
# constant link; NULL for none. A condition is left out (the reader
# reports it), so a conditional link reads as its default branch.
.href_from_vl <- function(def) {
  if (!is.list(def)) {
    return(NULL)
  }
  if (is.character(def$field) && length(def$field) == 1L) {
    return(rlang::sym(def$field))
  }
  if (is.character(def$value) && length(def$value) == 1L) {
    return(def$value)
  }
  NULL
}

# Type the field entries of an exported tooltip (one definition or a list
# of them) from their data columns, as the other channels are typed; an entry
# that already has a type keeps it.
.vl_type_tooltip <- function(tt, data) {
  type1 <- function(d) {
    if (is.list(d) && is.character(d$field) && is.null(d$type)) {
      col <- if (is.data.frame(data)) data[[d$field]]
      d$type <- .vl_field_type(NULL, col)
    }
    d
  }
  if (is.list(tt) && is.null(names(tt))) lapply(tt, type1) else type1(tt)
}

# Does a Vega-Lite field definition bin its field (`bin: true` or bin
# parameters), rather than read bins already made (`binned`)?
.vl_bins <- function(def) {
  isTRUE(def$bin) || (is.list(def$bin) && !isTRUE(def$bin$binned))
}

# The `bin` of a histogram's binned channel `aes` (layer `i` of the built
# panels `built`): the bins vellumplot draws, as their `extent` (the outer
# edges) and `step`, with `nice: false`, where `bin: true` would let
# Vega-Lite pick about ten bins with rounded edges of its own. A temporal
# field's edges are in epoch milliseconds, as Vega-Lite bins it. `TRUE`,
# reported, when no such bins exist: uneven `breaks`, bins in a transformed
# axis's space, or other bins in each facet panel. Vega-Lite's bins are
# closed on the left, so a value on an inner edge of bins closed on the
# right counts in the bin above it there: reported. `edges`, a list of edge
# vectors (one per facet panel), gives the bins where the built layer holds
# none (a count on a binned scale); `what` names the bins in the notes.
.vl_bin_def <- function(
  built,
  i,
  aes,
  sp,
  values,
  notes,
  edges = NULL,
  what = "histogram bins"
) {
  lo <- paste0(aes, "min")
  hi <- paste0(aes, "max")
  edges <- edges %||%
    lapply(built$panels, function(p) {
      v <- if (i <= length(p$resolved)) p$resolved[[i]]$values
      if (!is.null(v[[lo]]) && !is.null(v[[hi]])) {
        lows <- as.numeric(v[[lo]])
        highs <- as.numeric(v[[hi]])
      } else if (!is.null(v[[aes]]) && length(v$width) == length(v[[aes]])) {
        # a frequency polygon holds its bins' midpoints and widths
        mid <- as.numeric(v[[aes]])
        half <- as.numeric(v$width) / 2
        lows <- mid - half
        highs <- mid + half
      } else {
        return(NULL)
      }
      # each bin's lower edge, once (a stacked histogram has a row per bin
      # and group), and the last one's upper edge: an upper edge can differ
      # from the next lower one in its last bits
      lows <- sort(lows)
      top <- max(highs)
      tol <- 1e-8 * max(abs(top - lows[1]), 1e-12)
      lows <- lows[c(TRUE, diff(lows) > tol)]
      e <- c(lows, top)
      # a padded frequency polygon adds an empty bin at each end, which the
      # export imputes (`.vl_freqpoly_transforms()`)
      if (isTRUE(sp$pad) && length(e) > 3L) {
        e <- e[-c(1L, length(e))]
      }
      e
    })
  edges <- Filter(length, edges)
  if (!length(edges)) {
    return(TRUE)
  }
  e <- edges[[1]]
  sc <- built$scales[[aes]]
  same <- all(vapply(
    edges,
    function(x) length(x) == length(e) && isTRUE(all.equal(x, e)),
    logical(1)
  ))
  w <- diff(e)
  why <- if (!identical(sc$transform %||% "identity", "identity")) {
    "on a transformed axis"
  } else if (!same) {
    "per facet panel"
  } else if (length(e) < 2L || !isTRUE(all.equal(w, rep(w[1], length(w))))) {
    "uneven breaks"
  }
  if (!is.null(why)) {
    .vl_note(notes, paste0(what, " (", why, ")"))
    return(TRUE)
  }
  inner <- e[-c(1L, length(e))]
  x <- as.numeric(values)
  x <- x[is.finite(x)]
  tol <- 1e-8 * w[1]
  if (
    !identical(sp$closed, "left") &&
      any(vapply(inner, function(b) any(abs(x - b) <= tol), logical(1)))
  ) {
    .vl_note(
      notes,
      paste(what, "closed on the right (values on an inner edge)")
    )
  }
  # The bins as a start, a step and their count, so that bins read back
  # from them (`binwidth`, `boundary`) export the same numbers: the layer's
  # own `binwidth` and `boundary` where the bins are theirs (their edges
  # differ from them in the last bits), and the end as the start plus the
  # bins. A temporal field's are whole epoch milliseconds, which a day or
  # second divides into and multiplies back from with no drift.
  step <- w[1]
  start <- e[1]
  near <- function(a, b) {
    is.numeric(a) && length(a) == 1L && isTRUE(abs(a - b) <= tol)
  }
  if (near(sp$binwidth, step)) {
    step <- sp$binwidth
  }
  if (near(sp$boundary, start)) {
    start <- sp$boundary
  }
  ms <- switch(sc$time_unit %||% "", day = 86400000, second = 1000, 1)
  if (ms != 1) {
    step <- round(step * ms)
    start <- round(start * ms)
  } else {
    # computed edges carry float noise (1.0499999999999998 for 1.05), and
    # Vega bins nothing above the extent's end, so a value on the top edge
    # would be dropped: a start and step are rounded to 14 digits of the
    # edges' magnitude when that moves them within the tolerance
    digits <- 14L - floor(log10(max(abs(e), .Machine$double.xmin)))
    snap <- function(v) {
      r <- round(v, digits)
      if (abs(r - v) <= tol) r else v
    }
    step <- snap(step)
    start <- snap(start)
  }
  # Vega counts the bins as ceiling((end - start) / step) in the same
  # doubles, and a value on the top edge falls in the last bin only when
  # that count is the bins': float noise can make it one more (1.05 - 1 is
  # a little over 0.05), an empty bin past the end that takes the top
  # value. An end a billionth of a bin short of the top edge counts the
  # bins right; the axis, which would end there and lose its top tick, gets
  # the bins' edges as its domain (`domain` attribute). The import reads
  # only the start and the step, and leaves that domain out.
  n <- length(e) - 1L
  end <- start + n * step
  domain <- NULL
  if (ceiling((end - start) / step) != n) {
    domain <- c(start, end)
    end <- start + (n - 1e-9) * step
  }
  structure(
    list(extent = c(start, end), step = step, nice = FALSE),
    domain = domain
  )
}

# The prefix of the fields a frequency polygon's transforms compute
# (`.vl_freqpoly_transforms()`).
.VL_FREQPOLY <- "vellumplot_freqpoly_"

# The stats besides the bin and count stats that `.vl_stat_transforms()`
# writes as Vega-Lite transforms or aggregates, where it can.
.VL_STATS <- c("density", "aggregate", "summary")

# The Vega-Lite aggregate ops of the summary functions vellumplot names, by
# R name.
.VL_AGGREGATE_OPS <- c(
  mean = "mean",
  median = "median",
  min = "min",
  max = "max",
  sum = "sum",
  var = "variance",
  sd = "stdev",
  prod = "product",
  length = "count"
)

# The Vega-Lite aggregate op of summary function `fun`, by name (a spec
# holds a function only by its name), or NULL for one Vega-Lite has none for.
.vl_aggregate_op <- function(fun) {
  if (
    is.character(fun) && length(fun) == 1L && fun %in% names(.VL_AGGREGATE_OPS)
  ) {
    .VL_AGGREGATE_OPS[[fun]]
  }
}

# A layer's density or summary stat (`.VL_STATS`) as Vega-Lite computes it,
# on the exported layer `res`: a density as a `density` transform over the
# binned axis (grouped by the layer's discrete channels, its bandwidth when
# given as a number) whose estimate is the other position; a summary as an
# aggregate of the value axis (`mean`, `median`, ...), and a mean with its
# standard error (`mean_se`) as an error bar's `stderr` extent. Vega-Lite
# picks its own bandwidth (Scott's rule) where vellumplot's default is R's
# `"nrd0"`, and evaluates a density over the data's extent rather than the
# scale's. A stat it cannot express is reported as dropped, and the layer
# draws its rows as they are. The density axis takes the title the plot
# gives that axis (`title_to()`: a scale name or `labs()`), else "density".
.vl_stat_transforms <- function(
  res,
  L,
  notes,
  facets = NULL,
  title_to = function(d, aes) d
) {
  stat <- L[["stat"]] %||% "identity"
  if (!.is_string(stat) || !stat %in% .VL_STATS) {
    return(res)
  }
  enc <- res$encoding
  flipped <- .vl_stat_flipped(L, stat, enc)
  ca <- if (flipped) "y" else "x"
  va <- if (flipped) "x" else "y"
  dropped <- function(what = stat) {
    .vl_note(notes, paste0("stat '", what, "'"))
    res
  }
  if (identical(stat, "density")) {
    field <- enc[[ca]]$field
    va_ch <- L$encoding[[va]]
    if (
      !is.character(field) ||
        (!is.null(va_ch) &&
          !(isTRUE(va_ch$after_stat) && identical(va_ch$field, "density")))
    ) {
      return(dropped())
    }
    tr <- list(density = field)
    by <- unlist(lapply(
      enc[setdiff(names(enc), c("x", "y", "x2", "y2", "tooltip", "href"))],
      function(d) {
        if (
          is.list(d) &&
            is.character(d$field) &&
            d$type %in% c("nominal", "ordinal")
        ) {
          d$field
        }
      }
    ))
    by <- c(by, facets[is.character(facets)])
    if (length(by)) {
      tr$groupby <- as.list(unique(unname(by)))
    }
    bw <- L$stat_params$bw
    if (is.numeric(bw)) {
      tr$bandwidth <- bw * (L$stat_params$adjust %||% 1)
    }
    tr$as <- list(field, "density")
    res$transform <- c(list(tr), res$transform)
    # a horizontal area fills from the y axis out to its estimate
    if (flipped && is.list(res$mark)) {
      res$mark$orient <- "horizontal"
    }
    res$encoding[[va]] <- title_to(
      list(
        field = "density",
        type = "quantitative",
        title = enc[[va]]$title %||% "density"
      ),
      va
    )
    # Vega-Lite stacks grouped areas, where vellumplot overlays them unless
    # the layer stacks
    pos <- L$position %||% "identity"
    if (identical(pos, "fill")) {
      res$encoding[[va]]$stack <- "normalize"
    } else if (!identical(pos, "stack")) {
      res$encoding[[va]]["stack"] <- list(NULL)
    }
    return(res)
  }
  if (!is.character(enc[[va]]$field)) {
    return(dropped())
  }
  sp <- L$stat_params
  if (identical(stat, "summary") && !is.null(sp$fun.data)) {
    ok <- identical(sp$fun.data, "mean_se") && !length(sp$fun.args)
    if (ok && identical(L$mark, "errorbar")) {
      res$mark$extent <- "stderr"
      return(res)
    }
    if (!ok || !L$mark %in% c("point", "line", "step", "area", "bar")) {
      return(dropped())
    }
    op <- "mean"
  } else {
    if (
      identical(stat, "summary") &&
        (!is.null(sp$fun.min) || !is.null(sp$fun.max))
    ) {
      return(dropped())
    }
    op <- .vl_aggregate_op(sp$fun %||% "mean")
    if (is.null(op)) {
      return(dropped())
    }
    # A Vega-Lite aggregate takes no extra arguments: it skips missing values
    # (`na.rm = TRUE`) and has no `trim`, so any other argument is reported
    # as dropped.
    args <- sp$fun.args
    nms <- names(args) %||% rep("", length(args))
    nms[!nzchar(nms)] <- "(unnamed)"
    lost <- unique(setdiff(nms, if (isTRUE(args$na.rm)) "na.rm"))
    for (a in lost) {
      .vl_note(notes, paste0("fun.args '", a, "' of stat '", stat, "'"))
    }
  }
  res$encoding[[va]]$aggregate <- op
  res
}

# Does a layer's stat run along y? An explicit `orientation = "y"`, or for a
# summary stat (whose orientation a mark taking it through `stat =` holds as a
# layer parameter) a discrete `y` with a continuous `x`, as the compile
# infers it (`.bar_orient()`).
.vl_stat_flipped <- function(L, stat, enc) {
  o <- L$stat_params$orientation
  summary <- stat %in% c("summary", "aggregate")
  if (is.null(o) && summary) {
    o <- L$params$orientation
  }
  if (length(o) == 1L && !is.na(o)) {
    return(identical(o, "y"))
  }
  # a density of y alone (`mark_density(y = )`) runs horizontal, its
  # estimate along x
  if (identical(stat, "density")) {
    after <- function(ch) is.null(ch) || isTRUE(ch$after_stat)
    return(
      !is.null(L$encoding$y) &&
        !isTRUE(L$encoding$y$after_stat) &&
        after(L$encoding$x)
    )
  }
  summary &&
    isTRUE(enc$y$type %in% c("nominal", "ordinal")) &&
    isTRUE(enc$x$type %in% c("quantitative", "temporal"))
}

# The prefix of the helper fields an ECDF's transforms compute
# (`.vl_ecdf_transforms()`).
.VL_ECDF <- "vellumplot_ecdf_"

# An ECDF (`mark_ecdf()`, an exported step line over one position) as the
# transforms that compute it, per group (the layer's discrete channels and
# the facets): the rows with a value, sorted, and a window that counts the
# rows (a weighted ECDF: sums the weights) up to and including each row and
# its peers, the rows tied with it, over the group's count (total weight). A
# run of tied values so takes the proportion after the run, as vellumplot's
# step does. A missing weight counts as 0, as in vellumplot: Vega's sums skip
# it. A group whose weights sum to 0, which vellumplot skips, draws nothing.
# The proportion is the other position (`ecdf`), titled as the plot titles
# that axis (`title_to()`), else "ecdf". Vega-Lite has no row at an
# axis end, so a padded step (`pad = TRUE`) is carried out to the smallest
# and largest value of the layer (per panel on a free axis), at 0 and 1:
# vellumplot carries it to the panel edges. A line joins its points in the
# order of the value and then of the proportion, so the padding row at a
# value the data holds comes first. An ECDF along y rises along x as a step
# taken vertically first (Vega-Lite's "step-before"). A value that is not a
# number, or a field name the computed ones would clash with, is reported as
# a dropped stat.
.vl_ecdf_transforms <- function(
  res,
  L,
  notes,
  facets = NULL,
  resolve = NULL,
  title_to = function(d, aes) d
) {
  if (!identical(L[["stat"]], "ecdf")) {
    return(res)
  }
  enc <- res$encoding
  dropped <- function() {
    .vl_note(notes, "stat 'ecdf'")
    res
  }
  o <- L$stat_params$orientation
  flipped <- if (length(o) == 1L && !is.na(o)) {
    identical(o, "y")
  } else {
    is.null(enc$x) && !is.null(enc$y)
  }
  ca <- if (flipped) "y" else "x"
  va <- if (flipped) "x" else "y"
  def <- enc[[ca]]
  va_ch <- L$encoding[[va]]
  if (
    !is.list(def) ||
      !is.character(def$field) ||
      !identical(def$type, "quantitative") ||
      (!is.null(va_ch) &&
        !(isTRUE(va_ch$after_stat) && identical(va_ch$field, "ecdf")))
  ) {
    return(dropped())
  }
  field <- def$field
  by <- unlist(lapply(
    enc[setdiff(names(enc), c("x", "y", "x2", "y2", "tooltip", "href"))],
    function(d) {
      if (
        is.list(d) &&
          is.character(d$field) &&
          d$type %in% c("nominal", "ordinal")
      ) {
        d$field
      }
    }
  ))
  by <- unique(unname(c(by, facets[is.character(facets)])))
  w <- L$encoding$weight$field
  if (
    any(c(field, by, w) == "ecdf") ||
      any(startsWith(c(field, by, w), .VL_ECDF))
  ) {
    return(dropped())
  }
  nm <- function(x) paste0(.VL_ECDF, x)
  dat <- function(x) paste0("datum[", .vl_expr_quote(x), "]")
  # `groupby` takes field paths, escaped as a channel's `field` is (the
  # export escapes those at the end)
  grp <- function(x) {
    if (length(x)) list(groupby = as.list(.vl_escape_field(x)))
  }
  sort <- list(list(field = field, order = "ascending"))
  pad <- !isFALSE(L$stat_params$pad)
  tr <- list(list(filter = list(field = field, valid = TRUE)))
  total <- list(op = "count", as = nm("total"))
  upto <- list(op = "count", as = nm("upto"))
  # a group whose weights sum to 0 has no proportions
  skip_empty <- NULL
  if (is.character(w)) {
    total <- list(op = "sum", field = w, as = nm("total"))
    upto <- list(op = "sum", field = w, as = nm("upto"))
    skip_empty <- list(list(filter = paste0(dat(nm("total")), " > 0")))
  }
  tr <- c(
    tr,
    list(
      c(
        list(joinaggregate = list(total, list(op = "count", as = nm("n")))),
        grp(by)
      )
    ),
    skip_empty,
    list(
      # the default frame holds every row up to this one and its peers
      # (Vega's `cume_dist` would miss the peers of a group's first row)
      c(
        list(
          window = list(upto, list(op = "row_number", as = nm("row"))),
          sort = sort
        ),
        grp(by)
      ),
      list(
        calculate = paste0(dat(nm("upto")), " / ", dat(nm("total"))),
        as = "ecdf"
      )
    )
  )
  if (pad) {
    # the ends a padded step reaches: the layer's extent, or each panel's
    # on a free axis
    ext_by <- if (identical(resolve[[ca]], "independent")) {
      facets[is.character(facets)]
    }
    first <- paste0(dat(nm("row")), " == 1")
    last <- paste0(dat(nm("row")), " == ", dat(nm("n")))
    tr <- c(
      tr,
      list(
        c(
          list(
            joinaggregate = list(
              list(op = "min", field = field, as = nm("lo")),
              list(op = "max", field = field, as = nm("hi"))
            )
          ),
          grp(unique(unname(ext_by)))
        ),
        list(
          calculate = paste0(
            first,
            " ? (",
            last,
            " ? [-1, 0, 1] : [-1, 0]) : (",
            last,
            " ? [0, 1] : [0])"
          ),
          as = nm("pad")
        ),
        list(flatten = list(nm("pad"))),
        list(
          calculate = paste0(
            dat(nm("pad")),
            " < 0 ? ",
            dat(nm("lo")),
            " : ",
            dat(nm("pad")),
            " > 0 ? ",
            dat(nm("hi")),
            " : ",
            dat(field)
          ),
          as = field
        ),
        list(
          calculate = paste0(
            dat(nm("pad")),
            " < 0 ? 0 : ",
            dat(nm("pad")),
            " > 0 ? 1 : datum.ecdf"
          ),
          as = "ecdf"
        )
      )
    )
  }
  enc[[va]] <- title_to(
    list(
      field = "ecdf",
      type = "quantitative",
      title = enc[[va]]$title %||% "ecdf"
    ),
    va
  )
  # the order a line joins its points in, by value and then proportion
  tr <- c(
    tr,
    list(c(
      list(
        window = list(list(op = "row_number", as = nm("order"))),
        sort = c(sort, list(list(field = "ecdf", order = "ascending")))
      ),
      grp(by)
    ))
  )
  enc$order <- list(field = nm("order"), type = "quantitative")
  res$encoding <- enc
  if (flipped && is.list(res$mark)) {
    res$mark$interpolate <- "step-before"
  }
  res$transform <- c(res$transform, tr)
  res
}

# A frequency polygon (`mark_freqpoly()`, an exported line with a binned
# position and a count on the other) as explicit transforms, so Vega-Lite
# draws its empty bins at zero as vellumplot does: binned and counted on its
# own, Vega-Lite has no row, and so no point, for a bin with no data, and
# the line would cut across it. The bins (`.vl_bin_def()`'s) are numbered
# from 0 and the count is imputed as 0 for every bin number from the first
# to the last -- with the empty bin the padding adds at each end -- per group
# (the fields of the other channels and the facets); each bin's centre is
# then the position, under the binned field's own name. Bin numbers, not
# their edges, key the imputation, so no edge computed in floating point
# needs to match another. A weighted polygon sums its weight. A temporal
# field (whose values Vega-Lite would need to parse before binning) keeps
# the channel's own bin, and its empty bins are reported when it has any.
.vl_freqpoly_transforms <- function(
  res,
  L,
  facets,
  panels,
  notes,
  cols = NULL
) {
  if (!identical(L$mark, "line") || !identical(L$stat, "bin")) {
    return(res)
  }
  enc <- res$encoding
  ca <- if (is.list(enc$x$bin)) {
    "x"
  } else if (is.list(enc$y$bin)) {
    "y"
  }
  if (is.null(ca)) {
    return(res)
  }
  va <- setdiff(c("x", "y"), ca)
  def <- enc[[ca]]
  agg <- enc[[va]]
  b <- def$bin
  ok_agg <- identical(agg$aggregate, "count") ||
    (identical(agg$aggregate, "sum") && is.character(agg$field))
  if (
    !is.character(def$field) ||
      !ok_agg ||
      !is.numeric(b$step) ||
      length(unlist(b$extent)) != 2L
  ) {
    return(res)
  }
  if (!identical(def$type, "quantitative")) {
    if (.vl_freqpoly_empty_bins(panels, va)) {
      .vl_note_differ(
        notes,
        "frequency polygon over dates (Vega-Lite draws no point for an empty bin)"
      )
    }
    return(res)
  }
  # A field channel left on the line is constant within each group (one
  # that varies, vellumplot drops: `.vl_interactivity_dropped()`), so it
  # joins the groups, where it splits none and its value outlives the
  # aggregate. A tooltip can list several fields. Only a column of the
  # layer's data (`cols`, when known) can group: a field the aggregate
  # computes (`tooltip = after_stat(count)`) exists after it.
  field_of <- function(d) {
    if (
      is.list(d) &&
        is.character(d$field) &&
        is.null(d$aggregate) &&
        (is.null(cols) || d$field %in% cols)
    ) {
      d$field
    }
  }
  others <- enc[setdiff(names(enc), c(ca, va))]
  groups <- unique(c(
    unlist(lapply(others, function(d) {
      if (is.list(d) && is.null(names(d))) lapply(d, field_of) else field_of(d)
    })),
    facets
  ))
  nm <- function(x) paste0(.VL_FREQPOLY, x)
  if (any(c(def$field, groups) %in% c("count", nm(c("bin", "index"))))) {
    return(res)
  }
  ext <- unlist(b$extent)
  start <- ext[1]
  n <- as.integer(ceiling((ext[2] - start) / b$step - 1e-6))
  pad <- isTRUE(L$stat_params$pad)
  num <- function(x) format(x, digits = 15, trim = TRUE)
  impute <- list(
    impute = "count",
    key = nm("index"),
    keyvals = list(
      start = if (pad) -1L else 0L,
      stop = if (pad) n + 1L else n,
      step = 1L
    )
  )
  # `groupby` takes field paths, escaped as a channel's `field` is (the
  # export escapes those at the end)
  by <- vapply(groups, .vl_escape_field, character(1), USE.NAMES = FALSE)
  if (length(groups)) {
    impute$groupby <- as.list(by)
  }
  impute$value <- 0L
  op <- if (identical(agg$aggregate, "sum")) {
    list(op = "sum", field = agg$field, as = "count")
  } else {
    list(op = "count", as = "count")
  }
  tr <- list(
    list(bin = b, field = def$field, as = nm("bin")),
    list(aggregate = list(op), groupby = as.list(c(nm("bin"), by))),
    list(
      calculate = paste0(
        "round((datum.",
        nm("bin"),
        " - ",
        num(start),
        ") / ",
        num(b$step),
        ")"
      ),
      as = nm("index")
    ),
    impute,
    list(
      calculate = paste0(
        num(start),
        " + (datum.",
        nm("index"),
        " + 0.5) * ",
        num(b$step)
      ),
      as = def$field
    )
  )
  def$bin <- NULL
  agg$aggregate <- NULL
  agg$field <- NULL
  enc[[ca]] <- def
  enc[[va]] <- c(list(field = "count", type = "quantitative"), agg)
  # a line joins its points in x order: a vertical one, in the order of its
  # bins
  if (identical(ca, "y") && is.null(enc$order)) {
    enc$order <- list(field = def$field, type = "quantitative")
  }
  res$encoding <- enc
  res$transform <- c(res$transform, tr)
  res
}

# Does a frequency polygon (its resolved layer in each panel, `panels`)
# have an empty bin between two others in any group of any panel? Its
# counts are on axis `va`, one line per group in bin order; the padding bins
# at either end of each line do not count.
.vl_freqpoly_empty_bins <- function(panels, va) {
  for (RL in panels) {
    counts <- RL$values[[va]]
    if (!is.numeric(counts) || !length(counts)) {
      next
    }
    g <- .group_key(RL)
    g <- if (is.null(g)) rep("", length(counts)) else rep_len(g, length(counts))
    for (idx in split(seq_along(counts), g)) {
      inner <- counts[idx]
      inner <- inner[-c(1L, length(inner))]
      if (any(inner == 0)) {
        return(TRUE)
      }
    }
  }
  FALSE
}

# The reverse, on import: a view whose transforms end with an ECDF's
# (`.vl_ecdf_transforms()`), from the filter on its value to the window that
# orders its line, and whose other position is the `ecdf` they compute. The
# transforms and that position go, and the view carries what
# `mark_ecdf()` takes as attribute `vellumplot_ecdf`: whether the step is
# padded (it flattens in padding rows), the field it sums as its weight, and
# the computed axis (`axis`) with its title when it has one other than
# "ecdf" (`title`, a list of it, which the import makes the axis's name).
.vl_ecdf_from_vl <- function(v) {
  tr <- v$transform
  if (!is.list(tr) || !is.null(names(tr)) || length(tr) < 5L) {
    return(v)
  }
  nm <- function(x) paste0(.VL_ECDF, x)
  as_of <- function(t, key) {
    if (is.list(t) && is.list(t[[key]])) {
      vapply(t[[key]], function(o) as.character(o$as %||% ""), "")
    } else {
      character()
    }
  }
  last <- tr[[length(tr)]]
  j <- which(vapply(
    tr,
    function(t) nm("total") %in% as_of(t, "joinaggregate"),
    NA
  ))
  if (!identical(as_of(last, "window"), nm("order")) || length(j) != 1L) {
    return(v)
  }
  total <- tr[[j]]$joinaggregate[[1]]
  w <- if (identical(total$op, "sum")) total$field
  start <- j - 1L
  filt <- if (start >= 1L) tr[[start]]$filter
  field <- if (is.list(filt) && isTRUE(filt$valid)) filt$field
  enc <- v$encoding
  ca <- if (is.character(field) && identical(enc$x$field, field)) {
    "x"
  } else if (is.character(field) && identical(enc$y$field, field)) {
    "y"
  }
  va <- setdiff(c("x", "y"), ca)
  if (is.null(ca) || !identical(enc[[va]]$field, "ecdf")) {
    return(v)
  }
  ours <- tr[start:length(tr)]
  # the computed axis's title, unless it is the computed name the export
  # writes for an untitled axis; a null title is kept as one
  titled <- "title" %in% names(enc[[va]]) && !identical(enc[[va]]$title, "ecdf")
  title <- if (titled) list(enc[[va]]$title)
  enc[[va]] <- NULL
  enc$order <- NULL
  v$encoding <- enc
  v$transform <- if (start > 1L) tr[seq_len(start - 1L)]
  attr(v, "vellumplot_ecdf") <- list(
    pad = any(vapply(ours, function(t) is.list(t) && !is.null(t$flatten), NA)),
    weight = w,
    axis = va,
    title = title
  )
  v
}

# The reverse, on import: a view whose transforms end with a frequency
# polygon's (`.vl_freqpoly_transforms()`) as the binned channel and the
# count it stands for, which the import reads as `mark_freqpoly()`; the
# padding bins it imputes, when it does, are the polygon's padding.
.vl_freqpoly_from_vl <- function(v) {
  tr <- v$transform
  if (!is.list(tr) || !is.null(names(tr)) || length(tr) < 5L) {
    return(v)
  }
  k <- length(tr) - 4:0
  t <- tr[k]
  nm <- function(x) paste0(.VL_FREQPOLY, x)
  is_tr <- function(x, key) is.list(x) && !is.null(x[[key]])
  shaped <- is_tr(t[[1]], "bin") &&
    identical(t[[1]]$as, nm("bin")) &&
    is.character(t[[1]]$field) &&
    is_tr(t[[2]], "aggregate") &&
    is_tr(t[[3]], "calculate") &&
    identical(t[[3]]$as, nm("index")) &&
    is_tr(t[[4]], "impute") &&
    identical(t[[4]]$key, nm("index")) &&
    is_tr(t[[5]], "calculate") &&
    identical(t[[5]]$as, t[[1]]$field)
  if (!shaped) {
    return(v)
  }
  enc <- v$encoding
  ca <- if (identical(enc$x$field, t[[1]]$field)) {
    "x"
  } else if (identical(enc$y$field, t[[1]]$field)) {
    "y"
  }
  va <- setdiff(c("x", "y"), ca)
  op <- t[[2]]$aggregate[[1]]
  if (is.null(ca) || !identical(enc[[va]]$field, "count") || !is.list(op)) {
    return(v)
  }
  enc[[ca]]$bin <- t[[1]]$bin
  cnt <- enc[[va]]
  cnt$field <- NULL
  cnt$type <- NULL
  enc[[va]] <- c(
    if (identical(op$op, "sum")) {
      list(aggregate = "sum", field = op$field)
    } else {
      list(aggregate = "count")
    },
    cnt
  )
  if (identical(ca, "y") && identical(enc$order$field, t[[1]]$field)) {
    enc$order <- NULL
  }
  v$encoding <- enc
  v$transform <- if (length(tr) > 5L) tr[seq_len(length(tr) - 5L)]
  attr(v, "vellumplot_freqpoly_pad") <- identical(
    as.numeric(t[[4]]$keyvals$start),
    -1
  )
  v
}

# Is a binned channel's scale domain the one `.vl_bin_def()` writes: from
# the extent's start to the end of the bins Vega counts in it?
.vl_bin_domain <- function(def) {
  if (!is.list(def$bin) || !is.list(def$scale)) {
    return(FALSE)
  }
  dom <- unlist(def$scale[["domain"]])
  ext <- unlist(def$bin$extent)
  step <- def$bin$step
  is.numeric(dom) &&
    length(dom) == 2L &&
    is.numeric(ext) &&
    length(ext) == 2L &&
    is.numeric(step) &&
    length(step) == 1L &&
    identical(dom[1], ext[1]) &&
    identical(dom[2], ext[1] + ceiling((ext[2] - ext[1]) / step) * step)
}

# The reverse, on import: a `bin` with a `step` and an `extent` (as
# `.vl_bin_def()` writes it) is a histogram of that `binwidth` with an edge
# at the extent's start (`boundary`), its bins closed on the left, as
# Vega-Lite's are; any other bin is closed on the left too. A temporal field's are
# in epoch milliseconds, until `.vl_bin_time_units()` knows its values.
.vl_bin_params_from_vl <- function(def) {
  b <- def$bin
  ext <- if (is.list(b)) unlist(b$extent)
  if (
    !is.list(b) ||
      !is.numeric(b$step) ||
      length(b$step) != 1L ||
      !is.numeric(ext) ||
      length(ext) != 2L
  ) {
    return(list(closed = "left"))
  }
  out <- list(binwidth = b$step, boundary = ext[1], closed = "left")
  if (identical(def$type, "temporal")) {
    attr(out, "ms_field") <- def$field
  }
  out
}

# An imported histogram's `binwidth` and `boundary` over a temporal field,
# in epoch milliseconds, in the units its column holds once read: days for
# a `Date`, seconds for a date-time.
.vl_bin_time_units <- function(L, data) {
  f <- attr(L$stat_params, "ms_field")
  if (is.null(f)) {
    return(L)
  }
  attr(L$stat_params, "ms_field") <- NULL
  per <- if (inherits(data[[f]], "Date")) 86400000 else 1000
  L$stat_params$binwidth <- L$stat_params$binwidth / per
  L$stat_params$boundary <- L$stat_params$boundary / per
  L
}

# The axis a serialised bin layer bins along: y for a horizontal histogram or
# frequency polygon (an explicit `orientation = "y"`, or a `y` with no data
# `x`, as `.bar_orient()` infers it), else x.
.vl_bin_axis <- function(L) {
  o <- L$stat_params$orientation
  if (length(o) == 1L && !is.na(o)) {
    return(o)
  }
  # an `after_stat()` channel (`x = after_stat(density)`) is a stat output,
  # not a binned input
  data_enc <- Filter(function(e) !isTRUE(e$after_stat), L$encoding)
  enc <- names(data_enc)
  if ("y" %in% enc && !"x" %in% enc) "y" else "x"
}

#' Convert between a vellumplot spec and a Vega-Lite specification
#'
#' `spec_to_vegalite()` translates a [PlotSpec] into a
#' [Vega-Lite](https://vega.github.io/vega-lite/) specification;
#' `spec_from_vegalite()` translates one back. Both are layered grammars of
#' graphics, so the mapping is direct for the common cases — marks, encodings,
#' scales (domain / log-sqrt type / categorical range / title / a diverging
#' colour's midpoint as `domainMid`), `bin` +
#' `count`, faceting, inline data, and the plot title.
#'
#' Vega-Lite has no R expressions, so a channel mapped to an expression of
#' columns (`y = abs(y)`) exports as a column of its values, named after the
#' expression's text and added to the inline data; the chart draws as the
#' plot does, and a message (of class `vellumplot_vl_as_values`) names the
#' expressions, apart from the warnings about features dropped.
#'
#' The plot title exports with the frame [theme()]'s `plot.title.position`
#' aligns it with: `"group"`, the data area, for `"panel"` and `"bounds"`,
#' the whole view with its axes, for `"plot"`. On import a title's `frame`
#' sets `plot.title.position`; a title with none takes the frame Vega-Lite
#' gives it (a single or layered view's group, a faceted view's bounds). A
#' blank title (`labs(title = NULL)` or `""`) exports no `title`. A subtitle
#' exports as the title's `subtitle` (under a blank title text when the plot
#' has no title, as Vega draws no title with an empty text) and reads back;
#' a title or subtitle given as an array of lines imports joined by newlines. Vega-Lite has no place for a caption or a
#' tag, so they are reported and left out.
#'
#' On import the `config` block sets the theme where it can: the font size
#' (in px, read at 96 to the inch as points) and colour of the axis labels
#' and titles (`axis`, `axisX`, `axisY`), the legend labels and title
#' (`legend`) and the plot title and subtitle (`title`). The keys it does
#' not read are reported in one note, less `view`, the view defaults Altair
#' writes on every spec. The export writes the same settings back as a
#' `config` block where the theme's differ from the theme a read plot starts
#' from (its preset, or the default for [theme()] tweaks on an unthemed
#' plot): the axis text per axis (`axisX`, `axisY`), sizes in px at 96 to the
#' inch. Other custom theme elements are reported as dropped.
#'
#' A position scale's `limits` given as a function export as the limits it
#' gives over the trained range (on a discrete scale, the levels it gives,
#' in order); on a free facet axis, whose limits differ by panel, they are
#' reported and left out.
#'
#' A time of day (`hms`) exports as a `temporal` field, its clock time on
#' 1 January 1970 UTC on a `utc` scale labelled `%H:%M:%S`, an x or y axis
#' with the ticks vellumplot draws (as `axis.values`, `date_breaks` too),
#' and imports as `hms` on a time scale again. Vega-Lite has no time-of-day
#' type: a time past 24 hours is labelled with its hour of the day, and
#' imports as a date-time. A discrete channel over times of day reads them
#' as text.
#'
#' Free facet scales and [resolve_scale()] map to the facet's Vega-Lite
#' `resolve`: an independent scale becomes `resolve.scale`, with its axis
#' (`x`/`y`) or legend made independent too. On import, a facet-level
#' `resolve.scale` comes back as the resolve lattice; an independent axis or
#' legend over a shared scale, and a resolve between the layers of one view
#' (e.g. a dual axis), have no vellumplot equivalent and are reported.
#'
#' A channel is titled as the plot titles its axis or legend: by the
#' scale's `name`, else its [labs()] entry, else (Vega-Lite's default) its
#' field. A blank one (`labs(x = NULL)`) is a null title, which draws none.
#' A title imports as the scale's `name`.
#'
#' A box plot with a `color` and no `fill` exports its white boxes, and the
#' colour also maps to Vega-Lite's `stroke`, so the outlines, whiskers and
#' median take it, as vellumplot draws them; Vega-Lite would fill the boxes.
#' Beside a `fill`, the `color` exports as Vega-Lite's `stroke`, which draws
#' the outlines, whiskers and median (the median with no fill of its own,
#' where Vega-Lite would fill it white); a `fill` alone keeps the grey20
#' outlines, whiskers and median as a constant `stroke`, which reads back as
#' the box plot's default colour. Beside a `fill`, the outliers are filled
#' points in a constant stroke, as vellumplot draws them; a mapped `color`
#' beside a `fill` fills them in the boxes' colour, ringed in the stroke,
#' which is reported.
#' On import, a box plot's colour encoding is its `fill`, as Vega-Lite fills
#' the boxes with it, and its `stroke` its `color`, unless the boxes are white
#' and the colour is also on `stroke`, as this export writes an outlined box
#' plot.
#'
#' A pie or donut ([mark_pie()], [mark_donut()]) exports as Vega-Lite's `arc`:
#' its values stacked on `theta`, whose scale `range` runs from `start` + 2 pi
#' back to `start` (for `direction = -1`, which turns `start` the other way
#' too, from `-start` up to 2 pi - `start`), so the slices sit where
#' vellumplot draws them, a donut's hole as the mark's `innerRadius` (a share
#' of the default radius), and levels in an order of their own stacked by it
#' (a computed `order` field). An arc imports as a pie (a donut with an
#' `innerRadius` the export wrote), in the polar coordinate its theta range
#' gives; an arc with Vega-Lite's own range is drawn with `direction = -1`,
#' as Vega-Lite draws it. A theta that sums a field reads as that field; any
#' other aggregate is refused. A hole in pixels is its share of Vega-Lite's
#' radius, half the shorter side of the view (200 pixels square by default);
#' one as wide as the circle is reported.
#'
#' A step ([mark_step()]) exports as a line with Vega-Lite's matching step
#' `interpolate`, which imports as a step again. Any other interpolation
#' (`"monotone"`, `"basis"`, ...) and the points or outline Vega-Lite draws
#' over a line or area (`point`, `line`) have no vellumplot equivalent on the
#' layer: the import draws the plain line or area and reports them.
#'
#' A bar, area, tile or pie is filled with its `fill` inside a `color`
#' outline, and a `color` alone fills it. With a `fill`, the `fill` exports
#' as Vega-Lite's `color`, which fills these marks, and the `color` as its
#' `stroke`; a `color` alone stays Vega-Lite's `color`. On import, a colour
#' encoding on a bar, area, rect or arc is its `fill` and a stroke its
#' `color` (an outline alone with the mark's own fill, or Vega-Lite's
#' default blue); a hollow mark (`filled: false`) keeps its colour as
#' `color`, with a transparent `fill`.
#'
#' Stacked bars and areas whose fill levels are in another order than
#' Vega-Lite's ascending one stack by an `order` computed from the levels,
#' so the first level is on top, as vellumplot stacks it; a reversed stack
#' (`position_stack(reverse = TRUE)`) sorts that order ascending, the first
#' level at the bottom. The import leaves the computed order out and reads
#' an ascending one as `reverse = TRUE`.
#'
#' A bar or area layer's position is the `stack` of its value channel:
#' `position_stack()` writes none (Vega-Lite stacks bars and areas that
#' share a band by default, grouped or not), `position_fill()` writes
#' `"normalize"`, and any other position writes `null`, so the bars
#' overlap; a count, one bar per band, writes none.
#' `position_dodge()` and `position_dodge2()` also offset the groups inside
#' each band on `xOffset` (`yOffset` for horizontal bars); Vega-Lite has no
#' offset on a continuous axis, so dodged bars there overlap, and a dodge
#' `width` other than 0.9 (the band Vega-Lite offsets across) is not
#' exported, both reported. Only a discrete channel groups the marks, as in
#' ggplot2, and a text mark's label never does. Vega-Lite keeps a slot for every
#' group in each band, so where a band lacks a group it leaves a gap that
#' vellumplot's dodge fills by widening the others. The import reads these
#' back: a bar or area with no `stack` is stacked, as Vega-Lite draws it,
#' unless it is an ungrouped count. A dodge of any other mark (points, text,
#' error bars) is an offset along its discrete position axis in the same way;
#' on import an offset on such a mark is a dodge across 0.9 of the band.
#'
#' A discrete y writes `scale: {reverse: true}` (and so does its `yOffset`),
#' as vellumplot, like ggplot2, puts the first level at the bottom where
#' Vega-Lite puts it at the top. On import, a discrete y with no such
#' `reverse` (a spec written elsewhere) is reversed, so it draws its first
#' level at the top, as Vega-Lite does: its `sort` array, the data's order
#' (a null `sort`) or ascending order (a `"descending"` sort runs the other
#' way), over the fields of every layer on y together (their own data
#' included), and each free panel's
#' own levels. A null category is where Vega-Lite draws it: on top with no
#' sort, among the values a sort array or a null `sort` leaves to the data's
#' order, and at the bottom with a `"descending"` sort. The y column becomes
#' a factor in reverse (a null an NA level, unless it is on top); a scale
#' `domain`, or a field another channel reads too, is reversed as the y
#' limits instead. A sort by another channel or field is
#' reported and leaves the order as it is, as does `reverse: true`. Layers
#' that sort y in different ways are sorted ascending, as Vega-Lite merges
#' them, and reported; a null `sort` leaves the order to the other layers'.
#'
#' A position scale's `oob` is not exported: Vega-Lite has no censoring
#' scale, so its limits export as the scale's `domain` and the rows outside
#' them stay in the data (drawn past the axis), where vellumplot removes them
#' (or squishes them, with `oob = "squish"`). Filter the data first for the
#' same counts. Nor is the censoring of the colour, fill, size and alpha
#' scales: values outside their limits export as they are.
#'
#' A `position_nudge()` shift on a continuous, untransformed axis exports as
#' a `calculate` transform that adds it to the field (`vellumplot_nudge_x`,
#' titled with the field's name; a missing value stays missing), which the
#' import reads back as the shift, in a faceted plot too. A shift on a
#' discrete, temporal or transformed axis, on a bar or area, on a computed
#' position, that differs between rows, or whose copy's name is already a
#' column is reported; one given per row but equal on every row is that one
#' shift. The text marks' own `nudge_x` and `nudge_y` (in mm) export as
#' the text mark's `dx` and `dy` in pixels (96 to the inch, `dy` pointing
#' down), which the import reads back as the nudges; a nudge that differs by
#' row is reported, as Vega-Lite takes `dx` and `dy` only as mark
#' properties.
#'
#' A histogram exports the bins vellumplot draws as its `bin`'s `extent` (the
#' outer edges), `step` and `nice: false`, in whole epoch milliseconds for a
#' date or date-time, where `bin: true` would let Vega-Lite pick its own; the
#' extent spans a whole number of steps, so bins read back export the same
#' numbers. These import
#' as `binwidth` and `boundary`, and every imported bin as `closed = "left"`,
#' as Vega-Lite bins. A frequency polygon ([mark_freqpoly()]) exports the
#' same bins as explicit `bin`, `aggregate`, `impute` and `calculate`
#' transforms, which count a bin with no data, and the empty bin its padding
#' adds at each end, as 0, so Vega-Lite draws its line down to zero there as
#' vellumplot does; these import as the frequency polygon, a weighted one
#' with its `weight`. One over dates
#' keeps the channel's `bin`, and Vega-Lite, which draws no point for an empty
#' bin, joins the bins on either side of one: reported. Uneven `breaks`, bins on a transformed axis
#' and bins of free facet panels have no such form and export `bin: true`,
#' reported. Vega-Lite's bins are closed on the left, so a value on an inner
#' edge of bins closed on the right (the default) counts in the next bin
#' there, reported.
#'
#' Limits with an open end (`limits = c(NA, 10)`) export the other end alone,
#' as the scale's `domainMin` or `domainMax`, and import as such limits.
#'
#' A rule at a constant intercept ([mark_rule()] with `y = 5`) exports it as
#' the `datum` of its position channel, in the data's units (a date or
#' date-time, or a number on a date or date-time axis, as a DateTime), and a
#' rule's datum imports as its intercept: a number as it is, a date (a
#' DateTime or date text) as the `as.Date()` call that makes it, a date-time
#' as its seconds since 1970 (date-time text with no zone in local time, as
#' Vega-Lite reads it), and text, on an axis another layer reads as
#' categories, as a rule at that category; any other datum is reported. On a
#' discrete axis an intercept is a band position (`xintercept = 2` is the
#' second level) and exports as its level; one between or past the bands
#' exports too, and is reported as drawn differently, as Vega-Lite draws it
#' in a band of its own. A rule at a datum
#' takes one empty row of data of its own, so Vega-Lite draws it once rather
#' than once per row of the plot's data; a plot of that rule alone still
#' writes its data at the top level and the rule as a one-view `layer`, so a
#' layer added after import draws the data. Several
#' intercepts (`yintercept = c(2, 4)`) export as rows of the layer's own
#' data, which import back as the intercepts (reported in a faceted plot,
#' whose inner view takes no data), less any missing one; an intercept
#' mapped to a column is reported, and one read from a variable that is no
#' column (`y = h`) exports as its value. Vega-Lite draws a rule with both an x
#' and a y datum as a point, so a rule given both keeps its y and reports
#' its x.
#'
#' On any other mark, a channel that is one constant (`y = 3`, `x = "b"`,
#' `y = as.Date("2020-01-05")`) exports as its `datum`, which Vega-Lite reads
#' on the channel's scale, as vellumplot does. A datum imports as that
#' constant: a number or text as it is, a date as the `as.Date()` call that
#' makes it, and a `text` datum as a constant label. A date-time datum is
#' reported. A number on a discrete axis is a band of its own: it exports as
#' text, which Vega-Lite sorts among the levels as vellumplot does, and a
#' number imported there, which Vega-Lite does not sort among text, adds its
#' band after the bands of the layers above it (below them on a discrete y),
#' where Vega-Lite places it.
#'
#' Every field carries its Vega-Lite `type`, read from the trained scale:
#' `quantitative` for a continuous or binned scale, `temporal` for a date or
#' date-time one, `ordinal` for a discrete scale over an ordered factor and
#' `nominal` for any other discrete scale. A discrete field whose levels run
#' in another order than Vega-Lite's ascending one (a factor's) carries them
#' as its `sort`, and so does a facet field whose panels follow a factor's
#' levels. On import, a `sort` array orders its field as a factor: the
#' array's values first, then the field's other values in the order they
#' first appear in the data, as Vega-Lite draws them; a null `sort`, or a
#' sort `order` with no `field` on a channel, orders it by the data alone (a
#' facet sorts its panels ascending all the same). A discrete x sorted
#' `"descending"` imports with its levels in that order, and a null on a
#' discrete x sorted by its values is an NA level where Vega-Lite draws it:
#' first in ascending order (the default), last in descending order. A
#' descending field another channel reads too keeps its order there, and a
#' discrete x sorted by another channel or field, which vellumplot cannot
#' follow, is reported. Layers that sort x in different ways are sorted
#' ascending, as Vega-Lite merges them, and reported; a null `sort` leaves
#' the order to the other layers'. Colours, constant or in a scale's `range`, export as
#' hex, as Vega reads no R colour names ("grey50"). A discrete colour or fill
#' scale writes its levels as the scale's `domain` with the colours vellumplot
#' draws them in (its palette, else the default one, where Vega-Lite would
#' draw its own) as its `range`; missing values are a null level drawn in
#' `na.value`, with an "NA" legend key; on import, that null level becomes
#' the scale's `na.value` again.
#' A continuous colour or fill draws its missing values in
#' `na.value` too (Vega-Lite would leave those rows out), with no legend
#' key, as in vellumplot. A continuous colour or fill with no colours of its
#' own writes the gradient vellumplot draws as 17 colours in its `range`
#' (Vega-Lite would draw its blues), except a diverging one (a `midpoint`).
#' A binned colour or fill ([scale_color_binned()], [scale_color_steps()])
#' writes a `threshold` scale: its inner breaks as the `domain` and the colour
#' vellumplot draws each bin in as the `range`. Vega-Lite's thresholds are
#' closed on the left, so a value on a break takes the next bin's colour
#' there, reported. A threshold scale imports as a binned one on those
#' breaks that draws each bin in its colour from the `range`.
#' A point mark says whether it is `filled`
#' (Vega-Lite's point is hollow by default): hollow when every shape it draws is
#' open (`"circle open"`, pch 0-14), filled otherwise, with each open shape
#' among filled ones written as an outline path. Shapes Vega has no name for
#' (`"cross"`, `"star"`) export as SVG paths, and a shape scale writes
#' vellumplot's shapes for its levels. A point in a bordered shape (pch 21-25)
#' exports its `fill` as Vega-Lite's `fill` and its `color` as the `stroke`
#' around it (black by default). Point sizes, vellumplot's marker radius in mm,
#' export as the symbol areas Vega-Lite reads (a size scale writes the areas it
#' draws at stops over its range, a discrete one an ordinal scale of one area
#' per level, with missing values a null level at the area of its `na.value`),
#' and read back in mm on import. A size legend over dates, date-times or
#' times of day lists the keys vellumplot draws, with the format of their
#' labels, on a `utc` scale (for date-times in UTC; see the zones of date-time
#' axes below, which legends share). A continuous scale whose stops lie on
#' `scale_size()`'s or `scale_radius()`'s curve reads back as that scale;
#' other evenly spaced stops are kept, and the scale interpolates the area
#' between them, as Vega-Lite does. A field name's dots and brackets are
#' escaped (`Sepal\.Length`), as Vega-Lite would read them as a nested
#' property, and the field is titled with its name as it is; a discrete one
#' writes its levels as the scale's domain, and a facet on one facets on a
#' copy of the column under a plain name. The import reads them all back.
#' (Vega-Lite reads no field whose name holds a backslash.) Date-times export as
#' ISO 8601 in UTC, and a date or date-time x or y axis on a `utc` scale with
#' the ticks vellumplot draws (as `axis.values`) and the d3 format of its tick
#' labels, so a viewer in another time zone sees the same labels. A scale's
#' `date_labels` is written as that format, its strftime conversions translated
#' to d3's; one d3 lacks (`%C`, `%Z`) or writes otherwise (the locale's `%c`,
#' `%x`, `%X`) drops the format, reported. The padding flags d3 shares with
#' glibc's strftime (`%-d` unpadded, `%_d` space-padded, `%0d` zero-padded) pass
#' through; R's own strftime (macOS, Windows) prints them as they are. The
#' import reads the ticks back as the scale's breaks and the format as its
#' `date_labels`; a d3 conversion strftime has no portable form of (an unpadded
#' `%-d`, `%c`, `%x`, `%X`) leaves the labels to vellumplot, reported. A
#' date-time in the session's time zone (no `tzone`) keeps Vega-Lite's local
#' time scale, which labels it in the viewer's zone; one in a named zone, which
#' Vega-Lite cannot hold, is labelled in UTC and reported. A colour, fill or
#' size legend over date-times follows the same rule (Vega-Lite then picks a
#' local or named zone's keys, labelled in vellumplot's format). On import,
#' inline values of a `temporal` field become a `Date` (bare
#' `YYYY-MM-DD` values) or a `POSIXct`: in UTC on a `utc` scale, and in the
#' session's time zone on a local one, where a date-time with no offset is
#' read as local time, as a browser reads it (a time the zone skips moves
#' forward, and one it passes twice is the earlier). A DateTime object (in a
#' domain or axis values) is a UTC time with `utc: true` and a local time
#' without.
#'
#' Each mark carries the stroke width vellumplot draws it with (a constant
#' `linewidth`, else the mark's default) and a point or rug its opacity, as
#' Vega-Lite's defaults differ (a 2 px line, points at 70% opacity); on
#' import, a width other than the default reads back as `linewidth` and a
#' mark's opacity as `alpha`. A mark with no `color` or `fill` carries the
#' colour vellumplot draws it in (black points and lines, grey35 bars, white
#' box plots outlined in grey20, in the theme's `element_geom()` ink and
#' paper), where Vega-Lite would draw it blue. On import, a mark's `color`,
#' `fill` and `stroke` read as constant colours (`color` as the fill of a
#' filled mark, `stroke` as a filled mark's outline). As Vega-Lite ranks
#' them, an encoding of the same colour outranks each, and any colour
#' encoding `color`; the default colour the export writes reads back as
#' none. A mark's `fill` or `stroke` beside a mapped colour is reported and
#' left out. Every imported colour (a mark's, an encoding's `value`, a
#' scale's `range`) is read as CSS reads it, into hex: keywords such as
#' `"teal"` (and CSS's own `"gray"` and `"green"`), `rgb()` and `hsl()`; one
#' that is no CSS colour is reported and left out.
#'
#' An identity colour or fill ([scale_color_identity()]) exports a null
#' `scale`, which draws the field's values as CSS colours (an R colour name
#' CSS lacks, such as "grey40", is reported), and a null scale imports as an
#' identity scale.
#'
#' A continuous x or y scale whose data leaves zero out exports
#' `scale: {zero: false}`, as Vega-Lite otherwise stretches a quantitative
#' position axis to zero. A layer's `tooltip =` is Vega-Lite's `tooltip`
#' channel: a column exports as that field, any other expression as the fields
#' it reads (reported). On import, one tooltip field becomes that column, and
#' an array of fields (or `tooltip: true`) a "title: value" line per field.
#' A layer's `href =` is Vega-Lite's `href` channel, which a Vega view opens
#' on a click: a column exports as that field and a string as the one link;
#' any other expression is reported. Both import back as the layer's `href`;
#' a conditional link imports as its default field or value, and its
#' `condition` is reported.
#' A tooltip or link field that varies within the rows one aggregated element
#' stands for (a counted bar, a bin) is left out and reported, as vellumplot
#' drops it too. A box plot's box and a frequency polygon's whole line are one
#' element in Vega-Lite, where vellumplot keeps a box's first link and one per
#' bin: a field that varies within a box or along a line would split it, so
#' it is left out and reported. One constant within each element is kept. Other interactive arguments (`data_id`, `onclick`, ...) are reported.
#'
#' A scale's explicit `breaks` are the `values` of its axis or legend (dates
#' as DateTime objects in UTC), and read back as its breaks on import. A
#' hidden legend (`guides(color = "none")`) is a null `legend`, which reads
#' back as a hidden guide.
#' Vega-Lite draws no minor gridlines, so a position scale's `minor_breaks`
#' and a date or time axis's `date_minor_breaks` are reported and left out.
#'
#' The bridge covers a **documented subset** (see the "Specs, agents, and
#' interoperability" article). Anything it cannot map — polar/flipped
#' coordinates, layer effects, patterns, statistical marks without a Vega-Lite
#' equivalent, a jittered or sina position — is **reported** via a warning listing the dropped features, never
#' silently diverged.
#'
#' A stat exports where Vega-Lite computes it: the bin stat as `bin`, the
#' count stat as a `count` aggregate, the density stat as a `density`
#' transform (with Vega-Lite's own bandwidth unless `bw` is a number; a
#' density of `y`, `mark_density(y = )`, on a horizontal area), and a
#' summary by a named function (`fun = "mean"`, `"median"`, `"min"`, `"max"`,
#' `"sum"`, `"var"`, `"sd"`) as an aggregate of the value axis, its mean and
#' standard error (`fun.data = "mean_se"`) on an error bar as the
#' `"stderr"` extent. This holds for a stat drawn by another mark
#' (`mark_line(stat = "density")`) too. [mark_ecdf()] exports as the
#' transforms that compute it per group (a running count of the sorted
#' values, or a running sum of its `weight`, over the group's total, a run
#' of tied values as one step) on a step line, and imports back as
#' [mark_ecdf()]. Vega-Lite has no row at an axis end, so a padded ECDF
#' (`pad = TRUE`) runs from the layer's smallest to its largest value (per
#' panel on a free axis) rather than from panel edge to panel edge. The
#' axis a density or ECDF computes takes the title the plot gives it (a
#' scale's `name` or `labs()`), else the computed name (`"density"`,
#' `"ecdf"`); an ECDF's reads back as the axis name. A density's
#' transform imports back as the density stat (its bandwidth as `bw`, its
#' stacking as the position, a title other than the computed name as the
#' axis name), as does any `density` transform whose estimate a position
#' channel reads; its `counts`, `cumulative`, `extent` and step settings are
#' reported. Other stats are reported.
#'
#' A layer's own data (a layer's `data =`) exports as that layer's `data`:
#' its rows inline as `values`, up to the size the plot's data is written
#' inline at, else by name (`"layer2"`), as the plot's data is. A faceted
#' plot's inner view takes no data of its own, so there it is reported.
#' On import, a layer's own inline `data` `values` are its data, as a layer's
#' `data =`, and an empty `values` array is a layer with no rows, which draws
#' nothing, as in Vega-Lite. A view `transform` the export did not write (a `filter`, a
#' `calculate`, ...) is reported and not applied, as is a layer's data given
#' by name or URL. A channel that reads a field such a transform makes (its
#' `as`, `fold`'s `key` and `value`) is reported and left out, as the data
#' has no such column. `spec_from_vegalite()` reads one view, single,
#' layered or faceted: a `concat`, `hconcat`, `vconcat` or `repeat` view, or
#' one with neither a `mark` nor a `layer`, is refused with a
#' `vellumplot_vl_unsupported` error. A field that names no column of the
#' data is refused with a `vellumplot_missing_field` error.
#'
#' [expand_limits()] writes no layer: its x and y values extend the x and y
#' scale domains of the other layers (`scale: {domain: {unionWith: [...]}}`),
#' as it widens the scales without drawing. A missing value, or one the
#' scale cannot show (a value <= 0 on a log scale, < 0 on a sqrt scale), is
#' left out, as the scale leaves it out. Its values for another aesthetic
#' are reported as dropped. Values given with a facet variable
#' (`expand_limits(y = 100, cyl = 4)`) widen only that variable's panels in
#' the plot, but a Vega-Lite domain is shared by the panels, so the export
#' widens every panel and warns that it draws them differently. An
#' [annotate()] layer exports as a layer with its own data, as a layer's
#' `data =` does; a `"rect"` is Vega-Lite's `rect`, its `xmin`/`xmax` and
#' `ymin`/`ymax` on `x`/`x2` and `y`/`y2`. A position at `-Inf` or `Inf`, in
#' an annotation or any other layer, is drawn at the view's edge, as the plot
#' draws it at the panel's edge, so
#' `annotate("rect", xmin = -Inf, xmax = 0, ymin = -Inf, ymax = Inf)` shades
#' the full height left of 0 and `mark_rect(ymin = -Inf)` runs from the
#' bottom; positions that mix infinite and finite values across a layer's
#' rows are reported, as Vega-Lite leaves those rows out. On import a
#' position value at the view's edge (`0`, `"width"` or `"height"` pixels)
#' reads back as `-Inf` or `Inf`, and a `rect` with both ends on `x` and on
#' `y` as [mark_rect()] (a `rect` with fewer ends as [mark_tile()]).
#'
#' @param plot A [PlotSpec].
#' @param vl A Vega-Lite spec as a parsed list or a JSON string.
#' @param json For `spec_to_vegalite()`, return a JSON string instead of a list.
#' @param data Optional data frame for a Vega-Lite spec whose data is external.
#' @param env Environment channel expressions are re-quoted in (for
#'   `spec_from_vegalite()`, and only when `trusted = TRUE`).
#' @param trusted For `spec_from_vegalite()`, whether the Vega-Lite spec is
#'   trusted code. By default (`FALSE`) it is untrusted input, read like
#'   [spec_from_json()] reads one: field names that become expressions (a
#'   facet field) are checked against an allowlist before anything is
#'   evaluated, and refused with a `vellumplot_unsafe_spec` error otherwise.
#'   See the Security section of [from_spec()].
#' @return `spec_to_vegalite()` returns a Vega-Lite spec (a list, or JSON string
#'   if `json = TRUE`); `spec_from_vegalite()` returns a [PlotSpec].
#' @seealso [as_spec()], [spec_to_json()]
#' @examples
#' p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = cyl)
#' vl <- spec_to_vegalite(p)
#' vl$mark
#' @export
spec_to_vegalite <- function(plot, json = FALSE) {
  .spec_enter()
  notes <- new.env(parent = emptyenv())
  notes$dropped <- character(0)
  # Per-row interactivity is taken off the layers before the spec IR is
  # built, which refuses a tooltip expression Vega-Lite can still take as
  # its fields. A layer's `tooltip` becomes Vega-Lite's tooltip channel and
  # its `href` the href channel; its other interactive arguments have no
  # Vega-Lite channel and are reported.
  tips <- list()
  hrefs <- list()
  ia_dropped <- .vl_interactivity_dropped(plot)
  if (S7::S7_inherits(plot, PlotSpec)) {
    for (i in seq_along(plot@layers)) {
      ia <- plot@layers[[i]]@interactivity
      if (!length(ia)) {
        next
      }
      tips[i] <- list(ia$tooltip)
      hrefs[i] <- list(ia$href)
      for (a in setdiff(names(ia), c("tooltip", "href"))) {
        .vl_note(notes, paste0("interactivity '", a, "'"))
      }
      plot@layers[[i]]@interactivity <- list()
    }
  }
  plot <- .vl_expression_columns(plot, notes)
  # A layer's own data is taken off for `as_spec()`, which writes it only
  # inline, and put back on the IR layer as its data record, inline or by
  # name under the plot data's size limit, which the layer writes as its own
  # Vega-Lite data.
  # A missing label (`labs(title = NA)`) draws none, as a blank one does, and
  # the spec IR takes only text: it goes as the blank label.
  if (S7::S7_inherits(plot, PlotSpec)) {
    na_lab <- vapply(plot@labels, .is_na_label, logical(1))
    plot@labels[na_lab] <- list("")
  }
  ir_plot <- plot
  layer_data <- list()
  if (S7::S7_inherits(plot, PlotSpec)) {
    for (i in seq_along(plot@layers)) {
      if (!is.null(plot@layers[[i]]@data)) {
        layer_data[[i]] <- .data_to_ir(
          plot@layers[[i]]@data,
          name = paste0("layer", i)
        )
        ir_plot@layers[[i]]@data <- NULL
      }
    }
    ir_plot <- .vl_function_limits(ir_plot, plot, notes)
    # the theme's text sizes and colours go in the `config` block, so only
    # the rest of a custom theme is reported as dropped
    ir_plot@theme <- .vl_theme_without_config(
      ir_plot@theme,
      complete = .vl_theme_config_parts(plot)$complete
    )
    # a discrete scale trains from its levels, not from a function of them,
    # so the plot read below takes the levels the function gives
    for (i in seq_along(plot@scales)) {
      s <- plot@scales[[i]]
      if (
        is.function(s@domain) &&
          identical(s@type, "discrete") &&
          !is.null(ir_plot@scales[[i]]@domain)
      ) {
        plot@scales[[i]]@domain <- ir_plot@scales[[i]]@domain
      }
    }
    # Vega-Lite draws no minor gridlines, so a scale's `minor_breaks` is
    # reported and taken off before the spec IR is built, which refuses a
    # function.
    # (`minor_breaks = NULL`, stored as FALSE, asks for none: nothing lost)
    for (i in seq_along(ir_plot@scales)) {
      mb <- ir_plot@scales[[i]]@minor_breaks
      if (isFALSE(mb)) {
        ir_plot@scales[[i]]@minor_breaks <- NULL
      } else if (!is.null(mb)) {
        .vl_note(
          notes,
          paste0(
            "minor_breaks (",
            ir_plot@scales[[i]]@aesthetic,
            ", no minor gridlines in Vega-Lite)"
          )
        )
        ir_plot@scales[[i]]@minor_breaks <- NULL
      }
    }
  }
  spec <- as_spec(ir_plot)
  for (i in seq_along(layer_data)) {
    if (!is.null(layer_data[[i]])) {
      spec$layers[[i]]$data <- layer_data[[i]]
    }
  }
  # the theme whose default mark colours the marks take
  theme <- if (S7::S7_inherits(plot, PlotSpec)) .theme_of(plot)
  # The trained position scales, for `scale.zero`: vellumplot only
  # reaches zero when the data (or a bar / area) does, while Vega-Lite starts a
  # quantitative x / y at zero unless told not to.
  built <- tryCatch(.build_panels(plot), error = function(e) NULL)
  trained <- built$scales
  # The resolved layers, for the bars' orientation, which can hang on the
  # data (a discrete y with a continuous x runs horizontal).
  resolved <- tryCatch(.resolve_layers(plot), error = function(e) NULL)
  # The bins a count on a binned position scale counts in (`mark_bar(x = )`
  # with `scale_x_binned()`), by axis, one set per facet panel, as the
  # compile trains them before the stats (a free scale: each panel's own)
  binned_edges <- if (S7::S7_inherits(plot, PlotSpec)) {
    rng <- tryCatch(
      {
        fa <- .facet_assign(plot)
        .stat_bin_ranges(
          plot,
          lapply(fa$panels, function(p) .panel_inputs(plot, p)),
          fa
        )
      },
      error = function(e) NULL
    )
    lapply(c(x = "x", y = "y"), function(a) {
      Filter(length, lapply(rng, function(r) attr(r[[a]], "bins")))
    })
  }
  # The titles the user gave, as the renderer resolves them: a scale's name,
  # else its `labs()` entry. Vega-Lite titles the rest with their field, as
  # vellumplot titles them with the mapped column. A blank one
  # (`labs(x = NULL)`) draws no title: `title_to()` writes it as a null
  # title, where Vega-Lite would fall back to the field.
  plot_titles <- if (S7::S7_inherits(plot, PlotSpec)) {
    tryCatch(.plot_titles(plot), error = function(e) NULL)
  }
  user_titles <- plot_titles$named
  # An `annotate()` layer's x and y title nothing in vellumplot: they take
  # the axis title the plot draws (none on a plot of annotations alone),
  # since Vega-Lite would title the axis with their fields ("x", or "wt, x"
  # beside a data layer's). A null title in any layer blanks the axis.
  title_to <- function(d, aes, annotation = FALSE) {
    key <- .vl_get(c(xmin = "x", xmax = "x", ymin = "y", ymax = "y"), aes) %||%
      aes
    t <- user_titles[[key]]
    if (identical(t, "")) {
      d["title"] <- list(NULL)
    } else if (!is.null(.plain_title(t))) {
      d$title <- .plain_title(t)
    } else if (annotation && key %in% c("x", "y")) {
      drawn <- .plain_title(plot_titles$title[[key]])
      d["title"] <- list(if (!identical(drawn, "")) drawn)
    }
    d
  }

  scales_by_aes <- list()
  # the time-of-day (`hms`) fields a channel reads as temporal, whose inline
  # values are then written as date-times
  hms_fields <- new.env(parent = emptyenv())
  hms_fields$temporal <- character()
  # the Vega-Lite channels each mapped colour aesthetic lands on (a bordered
  # point's fill and stroke, else colour), for the facet-level `resolve`
  colour_channels <- new.env(parent = emptyenv())
  for (sc in spec$scales %||% list()) {
    scales_by_aes[[sc$aesthetic]] <- sc
  }

  # A blank layer (`expand_limits()`) draws nothing and only widens its
  # scales: its x and y values extend the domain of every layer's x and y
  # (`unionWith`), and it writes no layer of its own. A plot of blank layers
  # alone keeps them, as there is no other layer to carry the domain.
  blank <- vapply(
    spec$layers %||% list(),
    function(L) identical(L$mark, "blank"),
    logical(1)
  )
  skip_blank <- any(blank) && !all(blank)
  extend <- if (skip_blank) {
    .vl_blank_extents(
      spec$layers[blank],
      notes,
      trans = list(
        x = scales_by_aes[["x"]]$trans,
        y = scales_by_aes[["y"]]$trans
      ),
      facets = as.character(unlist(c(spec$facet$rows, spec$facet$cols)))
    )
  } else {
    list()
  }

  layer_to_vl <- function(L, i) {
    # The spec IR tags an integer constant (`size = 2L`) so its JSON reads
    # back as one; Vega-Lite takes it as a plain number.
    if (length(L$params)) {
      L$params <- lapply(L$params, function(v) {
        if (is.list(v) && !is.null(v[[".integer"]])) v[[".integer"]] else v
      })
    }
    # a pie or donut (`mark_pie()`: a stacked bar on one band, drawn around
    # a polar theta = "y") is Vega-Lite's arc, its values stacked on theta
    pie <- .vl_pie_layer(L, spec$coord)
    mk <- if (pie) "arc" else .mark_vl(L$mark, "mark")
    if (is.null(mk)) {
      .vl_note(notes, paste0("mark '", L$mark, "'"))
      mk <- "point"
    }
    mark_def <- list(type = mk)
    if (identical(L$mark, "step")) {
      # Vega-Lite's step interpolations match the directions: "step-after"
      # runs horizontal then vertical, "step-before" vertical first, and
      # "step" rises halfway between neighbouring x values.
      mark_def$interpolate <- switch(
        L$stat_params$direction %||% "hv",
        vh = "step-before",
        mid = "step",
        "step-after"
      )
    }
    mark_def <- c(mark_def, .vl_mark_style(L), .vl_mark_paint(L, theme))
    annotation <- S7::S7_inherits(plot, PlotSpec) &&
      isTRUE(plot@layers[[i]]@annotation)
    # the rows the layer draws, whose hidden per-row nudges are read
    # whether or not the data is small enough to write inline
    rows <- if (S7::S7_inherits(plot, PlotSpec)) {
      plot@layers[[i]]@data %||% plot@data
    } else {
      (L$data %||% spec$data)$values
    }
    if (identical(mk, "text")) {
      mark_def <- c(mark_def, .vl_text_nudge(L, rows, notes))
    }
    if (length(L$effects)) {
      .vl_note(notes, "layer effects")
    }
    enc <- list()
    RL <- if (i <= length(resolved)) resolved[[i]]
    # the values each position channel draws, for a field that is no
    # column of `rows` (a constant from the plot's environment)
    position_values <- list()
    lstat <- L[["stat"]] %||% "identity"
    # a histogram counts along the axis it does not bin (x for a horizontal
    # one), as does a bar with no length mapped (`mark_bar(x = )` counts its
    # rows along y, `mark_bar(y = )` along x); a `weight` sums instead
    ca <- if (identical(.vl_bin_axis(L), "y")) "x" else "y"
    counts <- lstat %in%
      c("bin", "count") ||
      (identical(L$mark, "bar") &&
        identical(lstat, "identity") &&
        !ca %in% names(L$encoding))
    # an ECDF sums its weight in its own transforms
    # (`.vl_ecdf_transforms()`)
    wfield <- if (counts || identical(lstat, "ecdf")) {
      L$encoding$weight$field
    }
    # a point in a bordered shape (pch 21-25) fills with `fill` inside a
    # `color` outline: Vega-Lite's fill and stroke, not its colour
    bordered <- identical(L$mark, "point") &&
      .vl_bordered_point(L, trained[["shape"]])
    # a filled mark (a bar) with a `fill` draws its `color` as the outline
    # around it, Vega-Lite's stroke; a colour alone fills it in both. A box
    # plot with a `fill` draws its outlines, whiskers and median in its
    # `color`, which Vega-Lite's stroke paints too.
    outlined <- (.vl_filled_mark(L$mark) || identical(L$mark, "boxplot")) &&
      "fill" %in% .vl_layer_aes(L)
    channel_of <- function(aes) {
      if (pie && aes %in% c("x", "y")) {
        # the pie's one band (`factor(1)`) has no Vega-Lite channel
        c(x = NA_character_, y = "theta")[[aes]]
      } else if (bordered && aes %in% c("color", "fill")) {
        c(color = "stroke", fill = "fill")[[aes]]
      } else if (outlined && identical(aes, "color")) {
        "stroke"
      } else {
        .vl_get(.VL_CHANNEL, aes)
      }
    }
    # a rule's constant intercepts, given or computed from constants, are
    # written below; one mapped to the data (a column, or an expression of
    # one) is reported as before, as its rows would lose the layer's other
    # mapped channels
    intercepts <- intersect(c("yintercept", "xintercept"), names(L$params))
    # the columns the layer reads, when its data is inline: a name that is
    # none of them is a constant from the plot's environment (`y = h`)
    columns <- names((L$data %||% spec$data)$values)
    for (aes in intersect(c("yintercept", "xintercept"), names(L$encoding))) {
      ch <- L$encoding[[aes]]
      vars <- if (is.character(ch$field)) {
        ch$field
      } else if (is.character(ch$expr)) {
        tryCatch(all.vars(str2lang(ch$expr)), error = function(e) NA)
      } else {
        NA
      }
      constant <- !anyNA(vars) &&
        (!length(vars) || (!is.null(columns) && !any(vars %in% columns)))
      if (constant) {
        intercepts <- c(intercepts, aes)
      }
    }
    intercepts <- intersect(c("yintercept", "xintercept"), intercepts)
    rule_data <- NULL
    for (aes in names(L$encoding)) {
      if (identical(aes, "weight") && !is.null(wfield)) {
        next
      }
      if (aes %in% intercepts) {
        next
      }
      vlc <- channel_of(aes)
      if (identical(vlc, NA_character_)) {
        next
      }
      if (is.null(vlc)) {
        .vl_note(notes, paste0("encoding '", aes, "'"))
        next
      }
      if (aes %in% c("color", "fill")) {
        assign(aes, union(colour_channels[[aes]], vlc), envir = colour_channels)
      }
      # fill has its own scale, though both land on Vega-Lite's colour
      sc <- scales_by_aes[[aes]]
      # Several vellumplot aesthetics map onto one Vega-Lite channel (color + fill
      # -> "color"; y + ymin -> "y"). If two of them are set, the second would
      # silently overwrite the first; report the collision as a dropped encoding
      # rather than losing it invisibly, and keep the first-mapped channel.
      if (!is.null(enc[[vlc]])) {
        .vl_note(
          notes,
          paste0(
            "encoding '",
            aes,
            "' (Vega-Lite channel '",
            vlc,
            "' already used)"
          )
        )
        next
      }
      ch <- L$encoding[[aes]]
      if (vlc %in% c("x", "x2", "y", "y2")) {
        position_values[[vlc]] <- RL$values[[aes]]
      }
      const <- .vl_constant_datum(
        ch,
        infinite = aes %in% c("x", "y", "xmin", "xmax", "ymin", "ymax")
      )
      if (!is.null(const)) {
        # the type of the scale the constant is drawn on (a number on a
        # discrete axis is a level), and a continuous position's start where
        # vellumplot's does: not at zero unless the data reaches it
        pos <- .vl_get(
          c(xmin = "x", xmax = "x", ymin = "y", ymax = "y"),
          aes
        ) %||%
          aes
        if (
          .is_trained_scale(trained[[pos]]) &&
            !identical(const$type, "temporal")
        ) {
          const$type <- .vl_field_type(trained[[pos]], RL$values[[aes]])
        }
        # A number on an axis of categories is a band position (1 is the
        # first level): Vega-Lite would read it as one more category, so a
        # whole band exports as its level, and a position between bands is
        # reported.
        psc <- trained[[pos]]
        if (
          pos %in%
            c("x", "y") &&
            isTRUE(psc$discrete) &&
            .is_plain_number(RL$values[[aes]]) &&
            is.numeric(const$datum)
        ) {
          const$datum <- .vl_band_datum(
            const$datum,
            psc$levels,
            paste("constant", aes),
            notes
          )
        }
        # vellumplot sorts a number's band on a discrete axis as its text,
        # among the others; Vega-Lite sorts a number apart from text
        if (
          const$type %in% c("nominal", "ordinal") && is.numeric(const$datum)
        ) {
          const$datum <- format(const$datum, digits = 15)
        }
        if (aes %in% c("x", "y") && .vl_zero_false(trained[[aes]], const)) {
          const$scale$zero <- FALSE
        }
        enc[[vlc]] <- if (vlc %in% c("x2", "y2")) {
          const["datum"]
        } else {
          title_to(const, aes, annotation)
        }
        next
      }
      # a histogram's computed variable other than its count (`after_stat(
      # density)`) has no Vega-Lite aggregate: the layer exports its counts.
      # Nor does the stat of a mark that keeps its rows (a box plot's
      # `after_stat(middle)`, a violin's `after_stat(density)`): no
      # Vega-Lite field holds it.
      if (
        (identical(L[["stat"]], "bin") &&
          isTRUE(ch$after_stat) &&
          !identical(ch$field, "count")) ||
          (.vl_kept_rows_mark(L[["mark"]]) && isTRUE(ch$after_stat))
      ) {
        .vl_note(
          notes,
          paste0("encoding '", aes, "' (after_stat(", ch$field, "))")
        )
        next
      }
      d <- .channel_to_vl(
        ch,
        aes,
        sc,
        notes,
        values = RL$values[[aes]],
        trained = trained[[aes]]
      )
      # x2 / y2 take the type of x / y and accept none of their own. A
      # channel with a type of its own (an imported one) keeps it, and gets
      # its level order and labels all the same.
      if (!is.null(d$field) && !vlc %in% c("x2", "y2")) {
        pos <- .vl_get(c(xmin = "x", ymin = "y"), aes) %||% aes
        if (!isTRUE(d$type %in% .VL_FIELD_TYPES)) {
          d$type <- .vl_field_type(trained[[pos]], RL$values[[aes]])
        }
        # a colour's domain pairs its levels with its colours, and Vega-Lite
        # still stacks and orders its legend by the field's sort, so it
        # takes both
        colour_domain <- aes %in% c("color", "fill") && !is.null(d$scale$domain)
        if ((is.null(d$scale$domain) || colour_domain) && is.null(d$sort)) {
          srt <- .vl_level_order(trained[[pos]], RL$values[[aes]])
          if (
            colour_domain && (length(srt) < 2L || .vl_needs_escape(d$field))
          ) {
            # the domain holds the levels' order already (a single level
            # has none to keep)
            srt <- NULL
          } else if (!is.null(srt) && .vl_needs_escape(d$field)) {
            # Vega-Lite's sort array names its index field after the escaped
            # field and then misreads it, so the levels lose their order:
            # write them as the scale's domain, missing values last
            d$scale$domain <- c(srt, if (anyNA(RL$values[[aes]])) NA)
          } else {
            d$sort <- srt
          }
        }
        # a discrete y runs up from its first level, as in ggplot2, where
        # Vega-Lite runs a band scale down from the top
        if (
          identical(vlc, "y") &&
            isTRUE(d$type %in% c("nominal", "ordinal")) &&
            is.null(d$bin)
        ) {
          d$scale$reverse <- TRUE
        }
        # a discrete axis labels its missing values "NA", as vellumplot does
        if (
          aes %in%
            c("x", "y") &&
            d$type %in% c("nominal", "ordinal") &&
            !is.null(.vl_label_expr(RL$values[[aes]])) &&
            !identical(d$axis$values, list())
        ) {
          d$axis$labelExpr <- .vl_label_expr(RL$values[[aes]])
        }
        # a date legend: Vega-Lite's default format ("%b %d, %Y") would give
        # hourly data identical labels, so write the one vellumplot labels
        # its keys with. Its zone follows the axes' rule: dates and
        # date-times in UTC on a utc scale (`legend.formatType` has no
        # "utc" and would drop the format); a date-time in the session's
        # zone keeps the local scale, which labels it in the viewer's zone;
        # one in a named zone, which Vega-Lite cannot hold, is labelled in
        # UTC, and reported.
        shown <- !("legend" %in% names(d) && is.null(d$legend))
        # (a rect's `xmin`/`ymin` is on a position channel: it has an axis)
        zone <- if (!vlc %in% c("x", "y", "x2", "y2") && shown) {
          .vl_legend_zone(trained[[pos]])
        }
        fmt <- if (!is.null(zone) && is.null(d$legend$format)) {
          .vl_time_format(trained[[pos]], if (nzchar(zone)) zone)
        }
        if (!is.null(zone) && nzchar(zone)) {
          d$scale$type <- "utc"
          if (!identical(zone, "UTC")) {
            .vl_note(
              notes,
              paste0("time zone '", zone, "' (", aes, " labelled in UTC)")
            )
          }
        }
        if (!is.null(fmt)) {
          d$legend$format <- fmt
        }
        # a size legend lists the keys vellumplot draws, where Vega-Lite
        # would pick its own (three keys of one day, for hourly data): its
        # breaks as DateTime objects in UTC, as an axis's, on a utc scale
        # only, as an axis's (elsewhere they would read at other clock times)
        if (
          identical(aes, "size") &&
            identical(zone, "UTC") &&
            is.null(d$legend$values)
        ) {
          brk <- .vl_time_breaks(trained[[pos]], legend = TRUE)
          if (!is.null(brk)) {
            d$legend <- c(list(values = brk), d$legend)
          }
        }
        # the legend after the scale, whether its values were given or not
        d <- d[c(setdiff(names(d), "legend"), intersect("legend", names(d)))]
      }
      if (!"title" %in% names(d) && !vlc %in% c("x2", "y2")) {
        d <- title_to(d, aes, annotation)
      }
      # a count on a binned position scale counts in the scale's bins,
      # which Vega-Lite bins the field into (bins closed on the right, as
      # the scale's are)
      count_bins <- if (
        counts &&
          !identical(L[["stat"]], "bin") &&
          aes %in% c("x", "y") &&
          aes != ca &&
          identical(trained[[aes]]$type, "binned")
      ) {
        binned_edges[[aes]]
      }
      if (
        (identical(L[["stat"]], "bin") && aes == .vl_bin_axis(L)) ||
          length(count_bins) > 0L
      ) {
        # the binned column, as the layer's data holds it (the resolved
        # layer holds the bins)
        lyr_data <- if (S7::S7_inherits(plot, PlotSpec)) {
          plot@layers[[i]]@data %||% plot@data
        }
        d$bin <- .vl_bin_def(
          built,
          i,
          aes,
          if (length(count_bins)) list() else L$stat_params,
          if (is.character(ch$field)) lyr_data[[ch$field]],
          notes,
          edges = if (length(count_bins)) count_bins,
          what = if (length(count_bins)) {
            paste(L$mark, "count bins")
          } else {
            "histogram bins"
          }
        )
        dom <- attr(d$bin, "domain")
        attr(d$bin, "domain") <- NULL
        if (!is.null(dom) && is.null(d$scale[["domain"]])) {
          d$scale$domain <- dom
        }
      }
      # a time of day is a date-time on 1 January 1970 UTC, labelled with
      # its clock time as `hms` prints it (an imported channel, already
      # typed, too)
      hms_time <- identical(d$type, "temporal") &&
        inherits(RL$values[[aes]], "hms") &&
        is.character(d$field)
      if (hms_time) {
        hms_fields$temporal <- union(hms_fields$temporal, d$field)
        d$scale$type <- "utc"
        guide <- if (vlc %in% c("x", "y")) "axis" else "legend"
        hidden <- (guide %in% names(d) && is.null(d[[guide]])) ||
          identical(d[[guide]]$values, list())
        if (!hidden && is.null(d[[guide]]$format)) {
          d[[guide]]$format <- .VL_HMS_FORMAT
        }
      }
      # a date or date-time axis: the values are written in UTC, and a
      # Vega-Lite time scale would label them in the viewer's zone (a date
      # at UTC midnight reads "01 AM" in Berlin), so it reads them on a utc
      # scale, which labels them in UTC too. A date-time in the session's
      # zone (no `tzone`) keeps the local scale, the viewer's zone; one in
      # a named zone Vega-Lite cannot hold is labelled in UTC, and reported.
      # The axis takes the format vellumplot labels its ticks with. A time
      # of day, on its utc scale already, is in UTC too.
      zone <- if (
        vlc %in%
          c("x", "y") &&
          identical(d$type, "temporal") &&
          (is.null(d$scale$type) || hms_time)
      ) {
        if (hms_time) "UTC" else .vl_time_zone(RL$values[[aes]])
      }
      if (!is.null(zone)) {
        if (!identical(zone, "")) {
          d$scale$type <- "utc"
        }
        if (!zone %in% c("", "UTC")) {
          .vl_note(
            notes,
            paste0("time zone '", zone, "' (", aes, " labelled in UTC)")
          )
        }
        hidden <- ("axis" %in% names(d) && is.null(d$axis)) ||
          identical(d$axis$values, list())
        # the ticks vellumplot computes (weeks start on a Monday, where
        # Vega-Lite's start on a Sunday), on a utc scale (dates, date-times
        # in UTC), unless the breaks are given or each panel trains its
        # own. A local scale labels in the viewer's zone, where breaks at
        # the session's midnights would fall at other clock times, and one
        # in a named zone is labelled at UTC clock times: Vega-Lite picks
        # their ticks
        if (
          !hidden &&
            is.null(d$axis$values) &&
            identical(zone, "UTC") &&
            !identical(spec$resolve[[vlc]], "independent")
        ) {
          d$axis$values <- .vl_time_breaks(trained[[vlc]])
        }
        fmt <- .vl_date_labels(sc, notes, aes) %||%
          .vl_time_format(trained[[vlc]], zone)
        if (!hidden && is.null(d$axis$format) && !is.null(fmt)) {
          d$axis$format <- fmt
        }
        # the ticks before their format, as given breaks write them (a time
        # of day's format is written first)
        if (!is.null(d$axis$values)) {
          d$axis <- d$axis[union("values", names(d$axis))]
        }
        # the axis after the scale, whether the breaks were given or not
        d <- d[c(setdiff(names(d), "axis"), intersect("axis", names(d)))]
      }
      # Vega-Lite draws no minor gridlines (its axes have no minor ticks),
      # so the ones a date or time axis's `date_minor_breaks` steps are lost
      # (a scale's `minor_breaks` is reported before the spec IR is built)
      if (vlc %in% c("x", "y") && !is.null(sc$date_minor_breaks)) {
        .vl_note(
          notes,
          paste0(
            "date_minor_breaks '",
            sc$date_minor_breaks,
            "' (",
            aes,
            ", no minor gridlines in Vega-Lite)"
          )
        )
      }
      # Vega-Lite takes no `zero` on a utc scale (a time of day); a rect's
      # xmin / ymin is its x / y
      at <- .vl_get(c(xmin = "x", ymin = "y"), aes) %||% aes
      if (
        at %in%
          c("x", "y") &&
          !vlc %in% c("x2", "y2") &&
          !identical(d$scale$type, "utc") &&
          .vl_zero_false(trained[[at]], d)
      ) {
        d$scale$zero <- FALSE
      }
      if (
        at %in%
          names(extend) &&
          !vlc %in% c("x2", "y2") &&
          !any(c("domain", "domainMin", "domainMax") %in% names(d$scale))
      ) {
        d$scale$domain <- list(unionWith = extend[[at]])
      }
      # the type follows the field, where an imported channel has it
      enc[[vlc]] <- d[union(intersect(c("field", "type"), names(d)), names(d))]
    }
    enc <- .vl_infinite_positions(
      enc,
      rows,
      notes,
      values = position_values,
      what = if (annotation) "annotation " else ""
    )
    stack_order <- NULL
    if (pie && !is.null(enc$theta)) {
      enc$theta <- .vl_pie_theta(enc$theta, spec$coord)
      mark_def <- c(mark_def, .vl_pie_radius(spec$coord))
    }
    # vellumplot stacks in the fill's level order: the first level on top of
    # stacked bars and areas (at the bottom with `reverse = TRUE`), and first
    # around a pie. Vega-Lite stacks a pie in ascending order of the field,
    # and bars and areas in descending order (the first value on top), which
    # match only when the levels ascend: levels in another order (or with
    # missing values), and a reversed stack, stack by their position in
    # them, computed into a field of its own.
    stacked <- if (pie) {
      !is.null(enc$theta)
    } else {
      L$mark %in%
        c("bar", "area") &&
        (L$position %||% "identity") %in% c("stack", "fill")
    }
    reverse <- stacked && !pie && isTRUE(L$stat_params$position_reverse)
    fill_aes <- intersect(c("fill", "color"), names(L$encoding))[1]
    lv <- if (stacked && !is.na(fill_aes) && is.character(enc$color$field)) {
      lv <- .vl_level_order(trained[[fill_aes]], RL$values[[fill_aes]])
      if (reverse && is.null(lv) && .is_trained_scale(trained[[fill_aes]])) {
        lv <- .discrete_levels(trained[[fill_aes]])
      }
      lv
    }
    if (length(lv)) {
      as <- if (pie) .VL_PIE_ORDER else .VL_STACK_ORDER
      field <- paste0("datum[", .vl_expr_quote(enc$color$field), "]")
      calc <- paste0(
        "indexof(",
        .vl_expr_array(.vl_typed_domain(lv, RL$values[[fill_aes]])),
        ", ",
        field,
        ")"
      )
      # a missing group stacks at the bottom of bars and areas (on top of a
      # reversed stack), as vellumplot stacks it: it is the last of the
      # levels, where indexof() would make it the first (-1)
      if (!pie && anyNA(RL$values[[fill_aes]])) {
        calc <- paste0("isValid(", field, ") ? ", calc, " : ", length(lv))
      }
      stack_order <- list(list(calculate = calc, as = as))
      enc$order <- list(field = as, type = "quantitative")
      if (!pie && !reverse) {
        enc$order$sort <- "descending"
      }
    }
    tip <- if (i <= length(tips)) tips[[i]]
    href <- if (i <= length(hrefs)) hrefs[[i]]
    # A tooltip or link that varies within the rows one element of a stat
    # stands for is dropped by vellumplot, which warns; in Vega-Lite its
    # field would split the aggregate into an element per value.
    dropped <- if (i <= length(ia_dropped)) ia_dropped[[i]]
    if (!is.null(tip) && "tooltip" %in% dropped) {
      .vl_note(notes, "tooltip (varies within an aggregated element)")
      tip <- NULL
    }
    # a tooltip that reads the stat of a mark that keeps its rows has no
    # Vega-Lite field
    if (!is.null(tip) && .vl_kept_rows_mark(L[["mark"]])) {
      te <- rlang::quo_get_expr(tip)
      if (is.call(te) && identical(rlang::call_name(te), "after_stat")) {
        .vl_note(
          notes,
          paste0("tooltip (", rlang::expr_deparse(te, width = Inf), ")")
        )
        tip <- NULL
      }
    }
    if (!is.null(href) && "href" %in% dropped) {
      .vl_note(notes, "href (varies within an aggregated element)")
      href <- NULL
    }
    if (!is.null(tip)) {
      lyr_data <- if (S7::S7_inherits(plot, PlotSpec)) {
        plot@layers[[i]]@data %||% plot@data
      }
      enc$tooltip <- .vl_type_tooltip(.tooltip_to_vl(tip, notes), lyr_data)
    }
    if (!is.null(href)) {
      enc$href <- .href_to_vl(href, notes)
    }
    if (counts && is.null(enc[[ca]])) {
      enc[[ca]] <- if (is.null(wfield)) {
        list(aggregate = "count")
      } else {
        list(aggregate = "sum", field = wfield)
      }
      enc[[ca]] <- title_to(enc[[ca]], ca)
    } else if (!lstat %in% c("identity", "bin", "count", "ecdf", .VL_STATS)) {
      .vl_note(notes, paste0("stat '", lstat, "'"))
    }
    if (identical(L$mark, "bar") && !is.null(RL) && .bar_horizontal(RL)) {
      mark_def$orient <- "horizontal"
    }
    if (!pie && L$mark %in% c("bar", "area")) {
      enc <- .vl_position_stack(enc, L, mark_def, notes)
    } else if (!pie) {
      enc <- .vl_position_dodge(enc, L, notes)
    }
    # the copy's name is checked against every column, inline or not
    nudged <- .vl_position_nudge(
      enc,
      L,
      scales_by_aes,
      notes,
      unlist((L$data %||% spec$data)$columns) %||% columns,
      rows
    )
    # a jitter or a sina spread is a random shift Vega-Lite would have to
    # draw again
    if ((L$position %||% "identity") %in% c("jitter", "jitterdodge", "sina")) {
      .vl_note(notes, paste0("position '", L$position, "'"))
    }
    enc <- nudged$encoding
    # A rule at a constant intercept is a datum on its position channel, in
    # the data's units (a `value` there would be pixels); a date or
    # date-time one, or a number on a date or date-time axis, a DateTime.
    # Several intercepts are rows of the layer's own data (a faceted view
    # takes no data of its own, so they are reported there). Vega-Lite
    # draws a rule with an x and a y datum as one point, so a layer with
    # both keeps its horizontal line and reports the vertical one.
    for (p in intercepts) {
      val <- if (p %in% names(L$params)) L$params[[p]] else RL$values[[p]]
      pos <- substr(p, 1L, 1L)
      other <- setdiff(c("x", "y"), pos)
      val <- .vl_intercept_values(val, trained[[pos]])
      # On an axis of categories an intercept is a band position (1 is the
      # first level), which exports as its level, as a constant does.
      band <- isTRUE(trained[[pos]]$discrete) &&
        is.numeric(val) &&
        !inherits(val, c("Date", "POSIXct"))
      if (band) {
        val <- .vl_band_datum(
          val,
          trained[[pos]]$levels,
          paste0("rule '", p, "'"),
          notes
        )
      }
      if (!is.null(enc[[pos]]) || !is.null(enc[[other]])) {
        .vl_note(
          notes,
          paste0("rule '", p, "' (beside a ", other, " intercept)")
        )
      } else if (length(val) == 1L) {
        enc[[pos]] <- list(
          datum = if (
            band || (is.numeric(val) && !inherits(val, c("Date", "POSIXct")))
          ) {
            val
          } else {
            .vl_datetime(val)
          }
        )
      } else if (length(val) > 1L && is.null(spec$facet)) {
        temporal <- inherits(val, c("Date", "POSIXct"))
        vals <- if (temporal) .vl_time_values(val) else val
        rule_data <- list(
          values = lapply(vals, function(v) stats::setNames(list(v), p))
        )
        enc[[pos]] <- list(
          field = p,
          type = if (temporal) {
            "temporal"
          } else if (band) {
            "nominal"
          } else {
            "quantitative"
          }
        )
      } else {
        .vl_note(notes, paste0("rule '", p, "'"))
      }
    }
    # Vega-Lite draws a mark once per row of its data, so a rule at a datum
    # in a view with data would repeat on every row: it takes one empty row
    # of its own, as vellumplot draws it once. (A faceted view takes no data
    # of its own.)
    datum_only <- length(enc) &&
      all(vapply(
        enc,
        function(e) {
          is.list(e) && !is.null(names(e)) && is.null(e[["field"]])
        },
        logical(1)
      ))
    if (
      identical(L$mark, "rule") &&
        is.null(rule_data) &&
        is.null(spec$facet) &&
        datum_only &&
        (!is.null(L$data) || !is.null(spec$data))
    ) {
      rule_data <- list(values = list(stats::setNames(list(), character(0))))
    }
    for (p in names(L$params)) {
      vlc <- channel_of(p)
      # Vega-Lite has no pattern fill: report it rather than write the recipe
      # as a colour value
      if (.is_pattern_ir(L$params[[p]])) {
        .vl_note(notes, paste0("pattern ", p))
        next
      }
      if (!is.null(vlc) && is.null(enc[[vlc]])) {
        val <- L$params[[p]]
        # `fill = NA` is no fill: Vega-Lite spells it "transparent" (it
        # rejects a null colour). A point that is not a bordered shape has no
        # fill, and its ink stays the default.
        if (identical(p, "fill") && .is_na_constant(val)) {
          if (identical(L$mark, "point") && !bordered) {
            next
          }
          val <- "transparent"
        }
        # a constant colour as hex, as Vega reads no R colour name
        # ("grey40"); hex the user gave stays as written
        if (p %in% c("color", "fill") && is.character(val)) {
          not_hex <- !grepl("^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$", val)
          val[not_hex] <- .vl_css_colours(val[not_hex])
        }
        enc[[vlc]] <- list(value = val)
      }
    }
    box_set <- .vl_layer_aes(L)
    if (
      identical(L$mark, "boxplot") &&
        !is.null(enc$color) &&
        !"fill" %in% box_set
    ) {
      mark_def <- .vl_box_outline(mark_def, theme)
      # the stroke parts take the colour on a copy of its encoding, without
      # a second legend
      enc$stroke <- enc$color
      if (!is.null(enc$stroke$field)) {
        enc$stroke["legend"] <- list(NULL)
      }
    } else if (
      identical(L$mark, "boxplot") &&
        is.null(enc$stroke) &&
        "fill" %in% box_set &&
        !"color" %in% box_set
    ) {
      # a filled box plot keeps its default grey20 outlines, whiskers and
      # median, where Vega-Lite would draw no outline and a white median
      enc$stroke <- list(
        value = .vl_mark_paint(list(mark = "boxplot"), theme)$rule$color
      )
      mark_def$median <- list(color = "transparent")
    } else if (identical(L$mark, "boxplot") && !is.null(enc$stroke)) {
      # beside a fill, the stroke paints the median too: its white fill (a
      # 1 px tick) is left out, as for a box plot outlined in its colour
      mark_def$median <- list(color = "transparent")
    }
    if (
      identical(L$mark, "boxplot") &&
        !is.null(enc$stroke) &&
        "fill" %in% box_set
    ) {
      # vellumplot draws the outliers as solid dots in the outline colour.
      # Vega-Lite draws them hollow in the stroke (and drops the colour
      # encoding, with a warning) unless they are filled; filled, they take
      # the fill, so a constant stroke is written as their fill too. A
      # mapped stroke cannot be: those fill in the boxes' colour, ringed in
      # the stroke.
      mark_def$outliers <- list(filled = TRUE)
      if (!is.null(enc$stroke[["value"]])) {
        mark_def$outliers$fill <- enc$stroke[["value"]]
      } else if (
        !is.null(enc$stroke$field) &&
          !identical(enc$color$field, enc$stroke$field)
      ) {
        # (filled in the fill of a field the stroke maps too, they come out
        # the colour vellumplot draws)
        .vl_note(notes, "box plot outlier colour (filled in the box's fill)")
      }
    }
    if (bordered) {
      # the outline is black and the inside empty unless given
      enc$stroke <- enc$stroke %||% list(value = "black")
      enc$fill <- enc$fill %||% list(value = "transparent")
    }
    if (identical(L$mark, "point") && !is.null(enc$size)) {
      enc$size <- .vl_point_size(
        enc$size,
        L,
        trained[["size"]],
        RL$values[["size"]]
      )
      # the legend after the scale the sizes add, as on a re-export
      nm <- names(enc$size)
      enc$size <- enc$size[c(setdiff(nm, "legend"), intersect("legend", nm))]
    }
    na <- .vl_continuous_na(
      mark_def,
      enc,
      L,
      RL,
      trained,
      scales_by_aes,
      c(color = channel_of("color"), fill = channel_of("fill"))
    )
    res <- if (identical(mk, "point") && identical(L$mark, "point")) {
      .vl_point_shapes(
        na$mark,
        na$encoding,
        trained[["shape"]],
        RL$values[["shape"]]
      )
    } else {
      na[c("mark", "encoding")]
    }
    tr <- c(nudged$transform, na$transform, stack_order)
    res$transform <- if (length(tr)) tr
    res <- .vl_freqpoly_transforms(
      res,
      L,
      unlist(c(spec$facet$rows, spec$facet$cols)),
      lapply(built$panels, function(p) {
        if (i <= length(p$resolved)) p$resolved[[i]]
      }),
      notes,
      cols = if (S7::S7_inherits(plot, PlotSpec)) {
        names(plot@layers[[i]]@data %||% plot@data)
      }
    )
    res <- .vl_stat_transforms(
      res,
      L,
      notes,
      unlist(c(spec$facet$rows, spec$facet$cols)),
      title_to
    )
    res <- .vl_ecdf_transforms(
      res,
      L,
      notes,
      unlist(c(spec$facet$rows, spec$facet$cols)),
      spec$resolve,
      title_to
    )
    # a rule with no intercept left writes an empty encoding object, which
    # the schema takes where an empty array it does not
    if (!length(res$encoding)) {
      res$encoding <- stats::setNames(list(), character(0))
    }
    # a faceted view's layers take no data of their own: Vega-Lite splits
    # the view's data into the panels
    if (!is.null(L$data) && !is.null(spec$facet)) {
      .vl_note(notes, "layer data (in a faceted view)")
    } else if (is.null(rule_data) && !is.null(L$data)) {
      vals <- .values_to_vl(L$data, hms_fields$temporal)
      rule_data <- if (!is.null(vals)) {
        list(values = vals)
      } else {
        list(name = L$data$name)
      }
    }
    if (!is.null(rule_data)) {
      res <- c(list(data = rule_data), res)
    }
    res
  }

  layers_vl <- lapply(seq_along(spec$layers), function(i) {
    if (skip_blank && blank[[i]]) {
      return(NULL)
    }
    layer_to_vl(spec$layers[[i]], i)
  })
  layers_vl <- Filter(Negate(is.null), layers_vl)
  out <- list(`$schema` = "https://vega.github.io/schema/vega-lite/v5.json")
  vals <- .values_to_vl(spec$data, hms_fields$temporal)
  if (!is.null(vals)) {
    out$data <- list(values = vals)
  } else if (!is.null(spec$data) && is.null(spec$data$values)) {
    out$data <- list(name = spec$data$name %||% "data")
  }
  # A blank title (`labs(title = NULL)` or `""`) draws none, so it writes
  # no `title` rather than an empty one. A subtitle is the title's
  # `subtitle`; with no title it sits under a blank title text, as Vega
  # draws no title at all, subtitle included, when its text is empty.
  drawn <- function(x) {
    is.character(x) && length(x) == 1L && !is.na(x) && nzchar(trimws(x))
  }
  title <- spec$labels$title
  subtitle <- spec$labels$subtitle
  if (drawn(title) || drawn(subtitle)) {
    # `plot.title.position` is the frame the title aligns with: "panel"
    # the plot's data area (Vega-Lite's group), "plot" the whole plot with
    # its axes (Vega-Lite's bounds, its default)
    position <- if (!is.null(theme)) theme[["plot.title.position"]]
    out$title <- list(text = if (drawn(title)) title else " ")
    if (drawn(subtitle)) {
      out$title$subtitle <- subtitle
    }
    out$title$frame <- if (identical(position, "plot")) "bounds" else "group"
  }
  # Vega-Lite has no place for a caption below the plot or a tag in its
  # corner: a title holds the title and the subtitle only
  for (nm in c("caption", "tag")) {
    if (drawn(spec$labels[[nm]])) {
      .vl_note(notes, nm)
    }
  }
  if (
    length(layers_vl) == 1 &&
      !is.null(layers_vl[[1]]$data) &&
      !is.null(out$data)
  ) {
    # a rule's own row or intercepts sit on its layer, so the plot's data
    # stays at the top for a layer added after import
    out$layer <- layers_vl
  } else if (length(layers_vl) == 1) {
    # a rule's intercepts are the data of a view with nothing else
    if (!is.null(layers_vl[[1]]$data)) {
      out$data <- layers_vl[[1]]$data
    }
    out$mark <- layers_vl[[1]]$mark
    out$encoding <- layers_vl[[1]]$encoding
    out$transform <- layers_vl[[1]]$transform
  } else {
    out$layer <- layers_vl
  }
  # faceting -> Vega-Lite facet operator wrapping the view.
  if (!is.null(spec$facet)) {
    inner <- out[c("mark", "encoding", "layer")]
    inner <- inner[!vapply(inner, is.null, logical(1))]
    out[c("mark", "encoding", "layer")] <- NULL
    facet_calc <- new.env(parent = emptyenv())
    facet_calc$transform <- list()
    facet_def <- function(field) {
      field <- .facet_field_name(field)
      def <- list(field = field, type = "nominal")
      vals <- .vl_facet_values(plot, field)
      def$sort <- .vl_facet_sort(vals)
      if (!is.null(def$sort) && .vl_needs_escape(field)) {
        # Vega-Lite names the fields it derives to sort the panels after the
        # escaped field and then misreads them, so the panels lose their
        # order: facet on a copy of the column under a plain name instead,
        # titled with the column's own (`spec_from_vegalite()` reads the copy
        # back as the column)
        copy <- paste0(.VL_FACET_COPY, length(facet_calc$transform) + 1L)
        facet_calc$transform <- c(
          facet_calc$transform,
          list(list(
            calculate = paste0("datum[", .vl_expr_quote(field), "]"),
            as = copy
          ))
        )
        def$field <- copy
        def$title <- field
      }
      if (length(vals)) {
        lab <- .vl_label_expr(.facet_pool(vals))
        if (!is.null(lab)) {
          def$header <- list(labelExpr = lab)
        }
      }
      def
    }
    if (identical(spec$facet$type, "wrap")) {
      out$facet <- facet_def(unlist(spec$facet$cols)[1])
      if (!is.null(spec$facet$ncol)) {
        out$columns <- spec$facet$ncol
      }
    } else {
      if (length(spec$facet$rows)) {
        out$facet$row <- facet_def(unlist(spec$facet$rows)[1])
      }
      if (length(spec$facet$cols)) {
        out$facet$column <- facet_def(unlist(spec$facet$cols)[1])
      }
    }
    out$spec <- inner
    if (length(facet_calc$transform)) {
      out$transform <- c(out$transform, facet_calc$transform)
    }
    # free facet scales / resolve_scale() -> the facet-level resolve
    res <- .resolve_to_vl(
      spec$resolve %||% list(),
      notes,
      as.list(colour_channels)
    )
    if (!is.null(res)) {
      out$resolve <- res
    }
  }
  # a pie's polar coordinate is its arc's
  pies <- vapply(
    spec$layers,
    function(L) .vl_pie_layer(L, spec$coord),
    logical(1)
  )
  if (
    !is.null(spec$coord) &&
      !spec$coord$kind %in% c("cartesian") &&
      !(length(pies) && all(pies))
  ) {
    .vl_note(notes, paste0("coord '", spec$coord$kind, "'"))
  }

  out <- .vl_fields(out, .vl_escape_field)
  if (S7::S7_inherits(plot, PlotSpec)) {
    out$config <- .vl_theme_config(plot)
  }
  if (length(notes$dropped)) {
    cli::cli_warn(c(
      "Vega-Lite export dropped {length(unique(notes$dropped))} unsupported feature{?s}:",
      "x" = "{unique(notes$dropped)}"
    ))
  }
  if (length(notes$differ)) {
    cli::cli_warn(c(
      "Vega-Lite draws {length(unique(notes$differ))} exported feature{?s} differently:",
      "!" = "{unique(notes$differ)}"
    ))
  }
  if (length(notes$as_values)) {
    as_values <- unique(notes$as_values)
    cli::cli_inform(
      c(
        "Vega-Lite export wrote {length(as_values)} expression channel{?s} as {?a /}data column{?s} of {?its/their} values:",
        "i" = "{.code {as_values}}"
      ),
      class = "vellumplot_vl_as_values"
    )
  }
  if (isTRUE(json)) {
    .need_pkg("jsonlite", "spec_to_vegalite(json = TRUE)")
    # numbers in full (jsonlite's default keeps four digits) and a missing
    # or infinite value as JSON null, not the string "NA" or "Inf"
    return(jsonlite::toJSON(
      .json_exact_doubles(.vl_keep_arrays(out), nonfinite = "null"),
      auto_unbox = TRUE,
      null = "null",
      na = "null",
      pretty = TRUE,
      digits = NA,
      json_verbatim = TRUE
    ))
  }
  out
}

# Vega-Lite reads a dot in a field name as a nested property and brackets as
# an index, so a column such as `Sepal.Length` names nothing unless the dots,
# brackets and backslashes are escaped with a backslash. Expressions
# (`datum['Sepal.Length']`) take the name as it is.
# The plain name a facet field is copied to when its own needs escaping.
.VL_FACET_COPY <- "vellumplot_facet_"

# A Vega-Lite spec the import reads is one view: a single, layered or
# faceted one. A concatenation or a repeat, or a view with neither a mark nor
# layers, is refused before anything of it is read, rather than failing
# later on a layer with no mark.
.vl_check_view <- function(vl) {
  if (!is.list(vl) || is.null(names(vl))) {
    cli::cli_abort(
      "{.fn spec_from_vegalite} needs a Vega-Lite spec: a JSON object.",
      class = c("vellumplot_vl_unsupported", "vellumplot_bad_spec"),
      call = NULL
    )
  }
  comp <- intersect(c("concat", "hconcat", "vconcat", "repeat"), names(vl))
  if (length(comp)) {
    cli::cli_abort(
      c(
        "{.fn spec_from_vegalite} reads a single, layered or faceted view.",
        "x" = "A {.field {comp[[1]]}} view is not supported.",
        "i" = "Import each of its views on its own and compose the plots in vellumplot."
      ),
      class = c("vellumplot_vl_unsupported", "vellumplot_bad_spec"),
      call = NULL
    )
  }
  view <- if (is.list(vl$facet) && is.list(vl$spec)) vl$spec else vl
  if (!is.list(view) || (is.null(view$mark) && is.null(view$layer))) {
    cli::cli_abort(
      c(
        "{.fn spec_from_vegalite} reads a single, layered or faceted view.",
        "x" = "The view has neither a {.field mark} nor a {.field layer}."
      ),
      class = c("vellumplot_vl_unsupported", "vellumplot_bad_spec"),
      call = NULL
    )
  }
  invisible()
}

# The transforms of an imported view the import does not draw, as a list of
# `list(kind, transform)`. Those the export writes and the import reads
# elsewhere are left out: a stacking order (read from the `order` channel)
# and a filter of a field's invalid values (vellumplot leaves those rows out
# itself). A nudged copy, a facet copy, an ECDF's, a frequency polygon's and
# a density's transforms are taken off before this runs.
.vl_dropped_transforms <- function(tr) {
  if (!is.list(tr)) {
    return(list())
  }
  if (!is.null(names(tr))) {
    tr <- list(tr)
  }
  kinds <- c(
    "aggregate",
    "bin",
    "calculate",
    "density",
    "extent",
    "filter",
    "flatten",
    "fold",
    "impute",
    "joinaggregate",
    "loess",
    "lookup",
    "pivot",
    "quantile",
    "regression",
    "sample",
    "stack",
    "timeUnit",
    "window"
  )
  out <- list()
  for (t in tr) {
    if (!is.list(t)) {
      next
    }
    order_copy <- is.character(t$calculate) &&
      isTRUE(t$as %in% c(.VL_STACK_ORDER, .VL_PIE_ORDER))
    valid_filter <- is.list(t$filter) &&
      isTRUE(t$filter$valid) &&
      setequal(names(t$filter), c("field", "valid"))
    if (order_copy || valid_filter) {
      next
    }
    kind <- intersect(kinds, names(t))[1L]
    if (is.na(kind)) {
      kind <- names(t)[1L] %||% "?"
    }
    out[[length(out) + 1L]] <- list(kind = kind, transform = t)
  }
  out
}

# Report the transforms the import does not draw through `note`.
.vl_note_transforms <- function(tr, note) {
  for (d in .vl_dropped_transforms(tr)) {
    note(paste0("transform '", d$kind, "'"))
  }
  invisible()
}

# The fields the transforms the import drops would make, named by their
# transform's kind: a channel that reads one reads a field the imported data
# does not have. Vega-Lite's default names count (`fold`'s key and value, a
# density's value and density, a quantile's prob and value); a transform
# whose output keeps its input's name (an impute, a regression without
# `as`) or takes names from the data (a pivot) makes none this can name.
.vl_transform_made <- function(tr) {
  as_of <- function(t, default = NULL) {
    a <- t$as %||% default
    a <- unlist(a)
    if (is.character(a)) a else character()
  }
  ops_as <- function(ops) {
    if (!is.list(ops)) {
      return(character())
    }
    if (!is.null(names(ops))) {
      ops <- list(ops)
    }
    unlist(lapply(ops, function(o) {
      if (is.list(o) && .is_string(o$as)) o$as
    }))
  }
  made <- character()
  for (d in .vl_dropped_transforms(tr)) {
    t <- d$transform
    fields <- switch(
      d$kind,
      calculate = ,
      bin = ,
      timeUnit = ,
      flatten = ,
      stack = ,
      regression = ,
      loess = as_of(t),
      fold = as_of(t, list("key", "value")),
      density = as_of(t, list("value", "density")),
      quantile = as_of(t, list("prob", "value")),
      lookup = as_of(t, if (is.list(t$from)) t$from$fields),
      aggregate = ops_as(t$aggregate),
      joinaggregate = ops_as(t$joinaggregate),
      window = ops_as(t$window),
      character()
    )
    fields <- fields[!is.na(fields) & nzchar(fields)]
    made <- c(made, stats::setNames(rep(d$kind, length(fields)), fields))
  }
  made[!duplicated(names(made))]
}

# View `v` without the channels that read a field a dropped transform makes
# (`made`, from `.vl_transform_made()`) and that is none of the data's
# `columns` (NULL: the data is not known, so every such field is missing).
# Each is reported, naming the transform, rather than left to fail as a
# field the data does not have.
.vl_drop_made_channels <- function(v, made, columns, note) {
  enc <- if (is.list(v)) v$encoding
  if (!length(made) || !is.list(enc) || !length(enc)) {
    return(v)
  }
  for (vlc in names(enc)) {
    def <- enc[[vlc]]
    field <- if (is.list(def)) def$field
    if (
      !.is_string(field) ||
        !field %in% names(made) ||
        (!is.null(columns) && field %in% columns)
    ) {
      next
    }
    note(paste0(
      "channel '",
      vlc,
      "' (field '",
      field,
      "' made by transform '",
      made[[field]],
      "')"
    ))
    enc[[vlc]] <- NULL
  }
  v$encoding <- enc
  v
}

# The reverse of the density export (`.vl_stat_transforms()`), on import: a
# view whose one density transform estimates a field and writes it back
# under the name one position channel reads (`as: [<x field>, <y field>]`),
# the other position reading the estimate, reads as the density stat on
# that field, as `mark_density()` draws it. The transform's bandwidth is
# `bw`; the estimate's stacking (`stack`: null overlays the groups,
# "normalize" fills) is the position, and its title, other than the
# computed name, the axis name. Returns the view without the transform and
# the estimate's channel, the stat's settings as its `vellumplot_density`
# attribute; any other view as it is.
.vl_density_from_vl <- function(v) {
  tr <- if (is.list(v)) v$transform
  if (!is.list(tr) || !length(tr)) {
    return(v)
  }
  named <- !is.null(names(tr))
  if (named) {
    tr <- list(tr)
  }
  k <- which(vapply(tr, function(t) is.list(t) && !is.null(t$density), NA))
  mk <- if (is.list(v$mark)) v$mark$type else v$mark
  if (length(k) != 1L || !isTRUE(mk %in% c("area", "line"))) {
    return(v)
  }
  t <- tr[[k]]
  as <- unlist(t$as %||% list("value", "density"))
  enc <- v$encoding
  if (!.is_string(t$density) || !is.character(as) || length(as) != 2L) {
    return(v)
  }
  ca <- if (identical(enc$x$field, as[[1]])) {
    "x"
  } else if (identical(enc$y$field, as[[1]])) {
    "y"
  }
  va <- setdiff(c("x", "y"), ca)
  if (is.null(ca) || !identical(enc[[va]]$field, as[[2]])) {
    return(v)
  }
  est <- enc[[va]]
  position <- if ("stack" %in% names(est) && is.null(est$stack)) {
    NULL
  } else if (identical(est$stack, "normalize")) {
    "fill"
  } else {
    "stack"
  }
  # a title is text, or null for none; any other value is left to the
  # computed name
  titled <- "title" %in%
    names(est) &&
    (is.null(est$title) || .is_string(est$title)) &&
    !identical(est$title, as[[2]])
  # a bandwidth of 0 asks Vega-Lite to pick one, as vellumplot's default
  # does; a negative or non-numeric one is reported
  bw <- t$bandwidth
  bw_ok <- is.numeric(bw) && length(bw) == 1L && isTRUE(bw >= 0)
  enc[[ca]]$field <- t$density
  enc[[va]] <- NULL
  v$encoding <- enc
  rest <- tr[-k]
  v$transform <- if (length(rest)) rest
  unread <- intersect(
    c("cumulative", "counts", "extent", "steps", "minsteps", "maxsteps"),
    names(t)
  )
  if (!is.null(bw) && !bw_ok) {
    unread <- c(unread, "bandwidth")
  }
  attr(v, "vellumplot_density") <- list(
    bw = if (bw_ok && bw > 0) bw,
    position = position,
    axis = va,
    title = if (titled) list(est$title),
    unread = unread
  )
  v
}

# The reverse of that copy: a facet on a column `spec_to_vegalite()` copied
# (a top-level `calculate` of `datum['<column>']` as `vellumplot_facet_<n>`)
# facets on the column again, and the copy and its title go.
.vl_facet_copies_from_vl <- function(vl) {
  tr <- vl$transform
  if (!is.list(tr) || !is.list(vl$facet)) {
    return(vl)
  }
  re <- "^datum\\['((?:[^'\\\\]|\\\\.)*)'\\]$"
  keep <- rep(TRUE, length(tr))
  for (i in seq_along(tr)) {
    t <- tr[[i]]
    as <- t$as
    if (
      !is.character(t$calculate) ||
        !is.character(as) ||
        !startsWith(as, .VL_FACET_COPY) ||
        !grepl(re, t$calculate, perl = TRUE)
    ) {
      next
    }
    col <- gsub("\\\\(.)", "\\1", sub(re, "\\1", t$calculate, perl = TRUE))
    restore <- function(def) {
      if (is.list(def) && identical(def$field, as)) {
        def$field <- col
        if (identical(def$title, col)) {
          def$title <- NULL
        }
      }
      def
    }
    vl$facet <- if (!is.null(vl$facet$field)) {
      restore(vl$facet)
    } else {
      lapply(vl$facet, restore)
    }
    keep[i] <- FALSE
  }
  vl$transform <- if (any(keep)) tr[keep]
  vl
}

.vl_needs_escape <- function(x) {
  is.character(x) && length(x) == 1L && grepl("[][.\\\\]", x, perl = TRUE)
}

.vl_escape_field <- function(x) {
  gsub("([][.\\\\])", "\\\\\\1", x, perl = TRUE)
}

.vl_unescape_field <- function(x) {
  gsub("\\\\([][.\\\\])", "\\1", x, perl = TRUE)
}

# A Vega-Lite spec with `f` applied to every field name: each `field` string
# in it (encodings, sorts, facets, filters, tooltips), but not the inline
# `data`, whose row keys are the column names themselves.
.vl_fields <- function(x, f) {
  if (!is.list(x)) {
    return(x)
  }
  fld <- x[["field"]]
  if (is.character(fld) && length(fld) == 1L) {
    x[["field"]] <- f(fld)
    # Vega-Lite titles a field definition (an axis, legend or facet header)
    # with its field, escapes and all: an escaped field gets its name as the
    # title, and that title is dropped again on import (a null title, no
    # title at all, stays)
    if (!is.null(x[["type"]]) && !identical(x[["field"]], fld)) {
      if (identical(f, .vl_escape_field) && !"title" %in% names(x)) {
        x[["title"]] <- fld
      } else if (identical(x[["title"]], x[["field"]])) {
        x[["title"]] <- NULL
      }
    }
  }
  keep <- names(x) %||% rep("", length(x))
  todo <- which(keep != "data" & vapply(x, is.list, logical(1)))
  x[todo] <- lapply(x[todo], .vl_fields, f = f)
  x
}

# jsonlite's `auto_unbox` writes a length-one vector as a scalar, but a
# scale's `domain` and `range` and a legend's `values` must be arrays in the
# Vega-Lite schema, as must an axis's `values`: mark them with I() wherever
# they appear.
.vl_keep_arrays <- function(x) {
  if (!is.list(x)) {
    return(x)
  }
  arrays <- c(
    scale = "domain",
    scale = "range",
    legend = "values",
    axis = "values"
  )
  for (nm in names(x)) {
    el <- x[[nm]]
    if (!is.list(el)) {
      next
    }
    for (k in unname(arrays[names(arrays) == nm])) {
      if (is.atomic(el[[k]]) && !is.null(el[[k]])) {
        el[[k]] <- I(el[[k]])
      }
    }
    x[[nm]] <- el
  }
  x[] <- lapply(x, .vl_keep_arrays)
  x
}

# Inline values of a temporal Vega-Lite field -> a Date (every value a bare
# `YYYY-MM-DD`), a POSIXct (every value an ISO 8601 date-time, or numbers as
# Vega-Lite's epoch milliseconds), or the values unchanged. A `Z` or
# `+HH:MM` / `-HH:MM` suffix is applied to reach the instant. On a utc scale
# a date-time is in UTC, and one with no suffix is read as UTC, the zone
# `spec_to_vegalite()` writes. On a local scale (`local`) Vega-Lite labels
# the instants in the viewer's zone and reads a date-time with no suffix as
# local time, as JavaScript does: the date-times come back in the session's
# zone (`tzone` ""). Any value of another shape (a partial date, a date among
# date-times) leaves the column as text rather than risk reading it wrongly.
.vl_parse_temporal <- function(x, local = FALSE) {
  out_tz <- if (local) "" else "UTC"
  if (is.numeric(x)) {
    return(as.POSIXct(x / 1000, origin = "1970-01-01", tz = out_tz))
  }
  if (!is.character(x)) {
    return(x)
  }
  ok <- !is.na(x)
  if (all(grepl("^\\d{4}-\\d{2}-\\d{2}$", x[ok]))) {
    out <- as.Date(x, format = "%Y-%m-%d")
    return(if (any(ok & is.na(out))) x else out)
  }
  re <- paste0(
    "^(\\d{4}-\\d{2}-\\d{2})[T ]",
    "(\\d{2}:\\d{2}(:\\d{2}(\\.\\d+)?)?)",
    "(Z|[+-]\\d{2}:?\\d{2})?$"
  )
  if (!all(grepl(re, x[ok]))) {
    return(x)
  }
  day <- sub(re, "\\1", x[ok])
  clock <- sub(re, "\\2", x[ok])
  clock <- ifelse(nchar(clock) == 5L, paste0(clock, ":00"), clock)
  zone <- sub(re, "\\5", x[ok])
  wall <- as.POSIXct(
    paste(day, clock),
    tz = "UTC",
    format = "%Y-%m-%d %H:%M:%OS"
  )
  # the offset is local time minus UTC, so subtract it to reach UTC
  off <- rep(0, length(zone))
  signed <- grepl("^[+-]", zone)
  digits <- gsub(":", "", zone[signed])
  off[signed] <- ifelse(startsWith(zone[signed], "-"), -1, 1) *
    (as.numeric(substr(digits, 2, 3)) *
      3600 +
      as.numeric(substr(digits, 4, 5)) * 60)
  utc <- wall - off
  if (local && !all(nzchar(zone))) {
    bare <- !nzchar(zone)
    utc[bare] <- .vl_local_instant(as.numeric(wall[bare]))
  }
  if (anyNA(utc)) {
    return(x)
  }
  out <- as.POSIXct(rep(NA_real_, length(x)), tz = out_tz)
  out[ok] <- utc
  attr(out, "tzone") <- out_tz
  out
}

# The direction a Vega-Lite bar's encoding fixes, whatever `mark.orient`
# says: vertical when x is a pre-binned field, or a field with no aggregate
# against an aggregated y; horizontal for the mirror case; else NULL. This
# follows Vega-Lite's own `orient()` (src/compile/mark/init.ts), where a count
# counts as a field definition.
.vl_bar_fixed_orient <- function(enc) {
  field_def <- function(d) {
    is.list(d) && (!is.null(d$field) || identical(d$aggregate, "count"))
  }
  binned <- function(d) {
    identical(d$bin, "binned") || (is.list(d$bin) && isTRUE(d$bin$binned))
  }
  fixes <- function(a, b) {
    field_def(a) &&
      (binned(a) ||
        (field_def(b) && !is.null(b$aggregate) && is.null(a$aggregate)))
  }
  x <- enc$x
  y <- enc$y
  if (fixes(x, y)) {
    "vertical"
  } else if (fixes(y, x)) {
    "horizontal"
  }
}

# An imported discrete scale record whose domain holds null (the missing
# values, as `spec_to_vegalite()` writes them): its colour (or size) in the range
# becomes the scale's na.value ("transparent" is `na.value = NA`), and the
# domain, which becomes the scale's limits, keeps NA as its last entry, as
# limits that include NA show the missing values' legend key. A position
# axis draws its levels in the domain's order, the missing values' band
# included, so there NA keeps its place (`[null, "b", "a"]` puts the band
# first). A repeated null is one level, as Vega-Lite reads it.
.vl_null_level_from_vl <- function(srec) {
  dom <- srec$domain
  if (is.null(dom) || !identical(srec$type, "discrete")) {
    return(srec)
  }
  if (is.list(dom)) {
    dom <- lapply(dom, function(v) if (is.null(v)) NA else v)
  }
  miss <- vapply(dom, function(v) length(v) == 1L && is.na(v), logical(1))
  if (!any(miss)) {
    return(srec)
  }
  pal <- srec$palette
  if (is.list(pal)) {
    pal <- unlist(lapply(pal, function(v) v %||% NA), use.names = FALSE)
  }
  if ((is.character(pal) || is.numeric(pal)) && length(pal) == length(dom)) {
    na <- pal[which(miss)[1]]
    srec$na_value <- if (identical(na, "transparent")) NA_character_ else na
    srec$palette <- pal[!miss]
  }
  if (isTRUE(srec$aesthetic %in% c("x", "y"))) {
    keep <- !miss | seq_along(dom) == which(miss)[1]
    dom[miss] <- list(NA)
    srec$domain <- unlist(dom[keep], use.names = FALSE)
    return(srec)
  }
  dom <- dom[!miss]
  dom <- if (is.list(dom)) unlist(dom, use.names = FALSE) else dom
  srec$domain <- c(dom, NA)
  srec
}

# The strings a Vega-Lite `sort` takes that are not a sort array: an order,
# or a channel to sort by (minus for descending).
.VL_SORT_WORDS <- local({
  ch <- c(
    "x",
    "y",
    "color",
    "fill",
    "stroke",
    "strokeWidth",
    "size",
    "shape",
    "fillOpacity",
    "opacity",
    "strokeOpacity",
    "text"
  )
  c("ascending", "descending", ch, paste0("-", ch))
})

# A facet field's definition, its sort an order with no field taken off:
# Vega-Lite sorts the panels ascending all the same, where a channel's
# domain keeps the data's order.
.vl_facet_sort_from_vl <- function(def) {
  srt <- if (is.list(def)) def$sort
  if (is.list(srt) && !is.null(names(srt)) && all(names(srt) == "order")) {
    def$sort <- NULL
  }
  def
}

# The levels a Vega-Lite field definition's `sort` array names, or NULL for
# no sort or a sort order (`"ascending"`, a channel, a sort by another
# field). A one-value array reads from JSON as a single value: any but a
# sort order or a sort by a channel (`"-x"`) is that array. A null sort is the data's
# order, an empty array, as is an order with no field (`{order:
# "descending"}`) on a channel. A quantitative or temporal field keeps its
# continuous scale and gets none.
.vl_sort_levels <- function(def) {
  srt <- def$sort
  if (
    !is.list(def) ||
      !is.character(def$field) ||
      isTRUE(def$type %in% c("quantitative", "temporal"))
  ) {
    return(NULL)
  }
  if ("sort" %in% names(def) && is.null(srt)) {
    return(character(0))
  }
  if (is.list(srt) && !is.null(names(srt))) {
    # an order with no field to sort by leaves a channel's domain unsorted,
    # as Vega-Lite compiles it: the data's order (a facet's is read by
    # `.vl_facet_sort_from_vl()` first)
    return(if (all(names(srt) == "order")) character(0))
  }
  if (is.list(srt)) {
    if (
      !all(vapply(srt, function(v) is.atomic(v) && length(v) == 1L, logical(1)))
    ) {
      return(NULL)
    }
    srt <- unlist(srt, use.names = FALSE)
  }
  if (
    !is.atomic(srt) ||
      !length(srt) ||
      (length(srt) == 1L && isTRUE(srt %in% .VL_SORT_WORDS))
  ) {
    return(NULL)
  }
  as.character(srt)
}

# A column ordered by a Vega-Lite sort array: a factor whose levels are the
# array's values, then the column's other values in the order they first
# appear, which is where Vega-Lite draws them (it sorts by the index of a
# value in the array, all others taking the same index after it, and keeps
# the data's order among equals); an ordered factor for an ordinal field. A
# null is one of those other values, so it is an NA level at its place,
# unless it comes last, where the factor's missing values draw anyway.
.vl_apply_sort <- function(x, srt) {
  vals <- as.character(x)
  levs <- .trailing_na_dropped(c(srt$levels, setdiff(unique(vals), srt$levels)))
  .level_factor(vals, levs, ordered = isTRUE(srt$ordered))
}

# The values an imported axis (x / y) or legend shows, as the scale's
# breaks, or NULL: numbers or text as they are, dates and date-times (a
# temporal field's DateTime objects, date text or epoch milliseconds) as a
# tagged time record. An empty axis, or values of any other form (an
# expression), give none.
.vl_breaks_from_vl <- function(def, aes) {
  vals <- if (aes %in% c("x", "y")) def$axis$values else def$legend$values
  if (!length(vals) || (is.list(vals) && !is.null(names(vals)))) {
    return(NULL)
  }
  if (identical(def$type, "temporal")) {
    x <- lapply(
      if (is.list(vals)) vals else as.list(vals),
      .vl_datetime_from,
      local = .vl_local_time(def)
    )
    if (any(vapply(x, is.null, logical(1)))) {
      return(NULL)
    }
    cls <- unique(vapply(x, function(e) class(e)[1], ""))
    if (length(cls) != 1L) {
      return(NULL)
    }
    return(.time_to_ir(do.call(c, x)))
  }
  if (is.list(vals)) {
    scalar <- vapply(vals, function(v) is.atomic(v) && length(v) == 1L, NA)
    if (!all(scalar)) {
      return(NULL)
    }
    vals <- unlist(vals, use.names = FALSE)
  }
  if (is.numeric(vals)) {
    as.numeric(vals)
  } else if (is.character(vals) || is.logical(vals)) {
    as.character(vals)
  }
}

# Does an imported temporal field definition label its date-times in local
# time, on a scale that is not `utc`?
.vl_local_time <- function(def) {
  identical(def$type, "temporal") && !identical(def$scale$type, "utc")
}

# One Vega-Lite encoding def -> an IR channel + (optionally) a scale record.
.channel_from_vl <- function(def, aes) {
  ch <- list()
  if (!is.null(def$aggregate) && identical(def$aggregate, "count")) {
    ch$field <- "count"
    ch$after_stat <- TRUE
  } else {
    ch$field <- def$field
  }
  if (!is.null(def$type)) {
    ch$type <- def$type
  }
  ch
}

# A rule's intercept from a Vega-Lite datum: a number as it is, a date
# (a DateTime with no clock time, or `YYYY-MM-DD` text) as the `as.Date()`
# call that makes it, and a date-time as its seconds since 1970 in UTC.
# Date-time text with no zone is local time (`local`), as Vega-Lite reads
# it off a utc scale. NULL for anything else.
.vl_intercept_from_vl <- function(datum, local = FALSE) {
  if (is.numeric(datum) && length(datum) == 1L && is.finite(datum)) {
    return(datum)
  }
  at <- if (is.list(datum) || (is.character(datum) && length(datum) == 1L)) {
    .vl_datetime_from(datum, local)
  }
  if (length(at) != 1L || is.na(at)) {
    return(NULL)
  }
  if (inherits(at, "Date")) {
    return(paste0("as.Date(\"", format(at), "\")"))
  }
  as.numeric(at)
}

# Several intercepts from the rows of a rule layer's own data, the field
# its channel reads: numbers as a `c()` of them, categories (a nominal or
# ordinal field) as a `c()` of their text, dates as the `as.Date()` of their
# text, date-times as a `c()` of their seconds since 1970. NULL when any is
# something else.
.vl_intercepts_from_vl <- function(rows, def) {
  vals <- lapply(rows, function(r) r[[def$field]])
  if (
    all(vapply(
      vals,
      function(x) is.numeric(x) && length(x) == 1L && is.finite(x),
      logical(1)
    ))
  ) {
    return(paste0(
      "c(",
      paste(format(unlist(vals), digits = 15, trim = TRUE), collapse = ", "),
      ")"
    ))
  }
  # categories (a discrete axis's levels) as a `c()` of their text
  if (
    isTRUE(def$type %in% c("nominal", "ordinal")) &&
      all(vapply(
        vals,
        function(x) is.character(x) && length(x) == 1L && !is.na(x),
        logical(1)
      ))
  ) {
    return(paste0(
      "c(",
      paste(vapply(unlist(vals), deparse, character(1)), collapse = ", "),
      ")"
    ))
  }
  if (!identical(def$type, "temporal")) {
    return(NULL)
  }
  txt <- vapply(
    vals,
    function(x) if (is.character(x) && length(x) == 1L) x else NA_character_,
    character(1)
  )
  at <- .vl_parse_temporal(txt, local = .vl_local_time(def))
  if (!inherits(at, c("Date", "POSIXct")) || anyNA(at)) {
    return(NULL)
  }
  if (inherits(at, "POSIXct")) {
    return(paste0(
      "c(",
      paste(format(as.numeric(at), digits = 15, trim = TRUE), collapse = ", "),
      ")"
    ))
  }
  paste0("as.Date(c(", paste0("\"", format(at), "\"", collapse = ", "), "))")
}

# A bar or area layer's position from Vega-Lite's `stack` on its value
# channel (the inverse of `.vl_position_stack()`): a normalised stack is
# `"fill"`, a null one `"dodge"` beside an offset channel and `"identity"`
# without one, and a grouped layer that leaves the default stacks. The
# export's stacking order sorted ascending is a reversed stack. Returns
# NULL for a layer with nothing to read, else a list of `position` (NULL to
# keep the default) and `reverse`.
.vl_position_from_vl <- function(encoding, note_dropped) {
  value <- NULL
  for (ch in c("y", "x")) {
    if (is.list(encoding[[ch]]) && "stack" %in% names(encoding[[ch]])) {
      value <- encoding[[ch]]
      break
    }
  }
  offset <- intersect(c("xOffset", "yOffset"), names(encoding))
  order <- encoding$order
  reverse <- is.list(order) &&
    identical(order$field, .VL_STACK_ORDER) &&
    !identical(order$sort, "descending")
  grouped <- .vl_stack_grouped(encoding)
  stack <- if (is.null(value)) "zero" else value$stack
  position <- if (is.null(stack) || isFALSE(stack)) {
    if (length(offset)) "dodge" else "identity"
  } else if (identical(stack, "normalize")) {
    "fill"
  } else {
    if (!identical(stack, "zero") && !isTRUE(stack)) {
      note_dropped(paste0("stack '", format(stack), "'"))
    }
    # Vega-Lite stacks bars and areas that share a band whether or not a
    # channel groups them; an aggregate with no groups has one per band
    if (grouped || !.vl_aggregated(encoding)) "stack"
  }
  if (length(offset) && !identical(position, "dodge")) {
    note_dropped(paste0("channel '", offset[1], "' (on a stack)"))
  }
  if (is.null(position) && !reverse && !length(offset)) {
    return(NULL)
  }
  list(position = position, reverse = reverse)
}

#' @rdname spec_to_vegalite
#' @export
spec_from_vegalite <- function(
  vl,
  data = NULL,
  env = globalenv(),
  trusted = FALSE
) {
  if (is.character(vl)) {
    # Also accepts a file path (matching spec_from_json), via the shared reader.
    vl <- .read_json_spec(vl, "spec_from_vegalite()")
  }
  .vl_check_view(vl)
  if (!trusted) {
    .check_vl_guide_values(vl)
  }
  if (is.list(vl)) {
    vl <- .vl_facet_copies_from_vl(.vl_fields(vl, .vl_unescape_field))
  }
  # a faceted single view keeps its transforms at the top level, outside
  # its `spec`, a nudged copy among them
  top_shifts <- list()
  if (
    is.list(vl) &&
      is.list(vl$facet) &&
      is.list(vl$spec) &&
      is.null(vl$spec$layer)
  ) {
    top <- .vl_position_nudge_from_vl(
      list(encoding = vl$spec$encoding, transform = vl$transform)
    )
    fp <- .vl_ecdf_from_vl(.vl_freqpoly_from_vl(top$view))
    fp$mark <- vl$spec$mark
    fp <- .vl_density_from_vl(fp)
    vl$spec$encoding <- fp$encoding
    vl$transform <- fp$transform
    attr(vl$spec, "vellumplot_freqpoly_pad") <- attr(
      fp,
      "vellumplot_freqpoly_pad"
    )
    attr(vl$spec, "vellumplot_ecdf") <- attr(fp, "vellumplot_ecdf")
    attr(vl$spec, "vellumplot_density") <- attr(fp, "vellumplot_density")
    top_shifts <- top$shifts
  }
  dropped <- character(0)
  # the closures below report what the import drops through this one
  note_dropped <- function(what) {
    dropped <<- c(dropped, what)
  }

  # The level order of each field a sort array orders, applied to the data
  # once it is built.
  sorts <- list()
  # Fields a channel reads as numbers or dates: a factor would make every
  # channel on them discrete, so a sort array elsewhere leaves them alone.
  continuous <- character(0)
  add_sort <- function(def) {
    lv <- .vl_sort_levels(def)
    # a null sort (the data's order) gives way to a field's sort array
    # elsewhere, as Vega-Lite merges an unsorted domain into a sorted one
    if (
      !is.null(lv) &&
        !length(lv) &&
        length(sorts[[def$field]]$levels)
    ) {
      return(invisible())
    }
    if (!is.null(lv)) {
      sorts[[def$field]] <<- list(
        levels = lv,
        ordered = identical(def$type, "ordinal")
      )
    }
  }

  # unwrap a facet operator to reach the view spec. A facet field is a
  # column, written in backticks when its name is not syntactic (`a-b`), as
  # the spec writes one, so it is not read as code.
  facet_col <- function(field) {
    if (is.character(field) && length(field) == 1L && !is.na(field)) {
      deparse(rlang::sym(field), backtick = TRUE)
    } else {
      field
    }
  }
  facet_ir <- NULL
  if (!is.null(vl$facet) && !is.null(vl$spec)) {
    if (!is.null(vl$facet$field)) {
      facet_ir <- list(type = "wrap", cols = list(facet_col(vl$facet$field)))
      add_sort(.vl_facet_sort_from_vl(vl$facet))
      if (!is.null(vl$columns)) {
        facet_ir$ncol <- vl$columns
      }
    } else {
      facet_ir <- list(type = "grid")
      if (!is.null(vl$facet$row)) {
        facet_ir$rows <- list(facet_col(vl$facet$row$field))
        add_sort(.vl_facet_sort_from_vl(vl$facet$row))
      }
      if (!is.null(vl$facet$column)) {
        facet_ir$cols <- list(facet_col(vl$facet$column$field))
        add_sort(.vl_facet_sort_from_vl(vl$facet$column))
      }
    }
    view <- vl$spec
  } else {
    view <- vl
  }
  # A facet-level resolve maps onto the resolve lattice. A resolve between
  # layers (a dual axis, separate legends of one view) has no vellumplot
  # equivalent: its panels are facets, never overlaid layers.
  resolve_ir <- NULL
  if (!is.null(vl$resolve)) {
    if (!is.null(facet_ir)) {
      r <- .resolve_from_vl(vl$resolve)
      if (length(r$resolve)) {
        resolve_ir <- r$resolve
      }
      dropped <- c(dropped, r$dropped)
    } else {
      dropped <- c(dropped, "resolve (between layers)")
    }
  }
  if (!is.null(view$resolve)) {
    dropped <- c(dropped, "resolve (between layers)")
  }

  views <- if (!is.null(view$layer)) view$layer else list(view)
  # the encoding of a layered view is every layer's, each layer's own
  # channels taking precedence, as Vega-Lite inherits it
  if (!is.null(view$layer) && is.list(view$encoding) && length(view$encoding)) {
    views <- lapply(views, function(v) {
      if (!is.list(v)) {
        return(v)
      }
      enc <- view$encoding
      enc[names(v$encoding)] <- v$encoding
      v$encoding <- enc
      v
    })
  }
  # the position channels some layer reads as categories (a nominal or
  # ordinal field), where a rule's text datum is a category
  discrete_pos <- unique(unlist(lapply(c(list(view), views), function(v) {
    enc <- if (is.list(v)) v$encoding
    Filter(
      function(ch) {
        is.list(enc[[ch]]) &&
          isTRUE(enc[[ch]]$type %in% c("nominal", "ordinal"))
      },
      intersect(c("x", "y"), names(enc))
    )
  })))
  # the view's size in pixels, where the spec gives it (an arc's radius is
  # half its shorter side)
  view_size <- .VL_VIEW_SIZE
  for (k in names(view_size)) {
    px <- view[[k]] %||% vl[[k]]
    if (is.numeric(px) && length(px) == 1L && isTRUE(px > 0)) {
      view_size[[k]] <- px
    }
  }
  scales <- list()

  tooltips <- list()
  tooltip_defs <- list()
  hrefs <- list()
  # the fields of a discrete y, and whether its order stands as it is (a
  # reversed scale, as the export writes it, or a sort that runs top down
  # already or cannot be followed), for `.vl_discrete_y_from_vl()`
  discrete_y <- character(0)
  keep_y <- FALSE
  # the sorts of the discrete y channels, and whether one reverses its scale
  y_sorts <- character(0)
  reverse_y <- FALSE
  # the discrete y fields sorted "descending", whose null Vega-Lite draws at
  # the bottom
  descending_y <- character(0)
  # the discrete x fields Vega-Lite sorts by their values, and in which
  # order, for `.vl_discrete_x_from_vl()`
  x_order <- list()
  # the sorts of the discrete x channels, merged across the layers below
  x_sorts <- character(0)
  # whether a layer above reads a discrete x field, and whether a number
  # (a datum) adds a band to it after that layer, which Vega-Lite places
  # last
  x_field_seen <- FALSE
  x_number_after <- FALSE
  # the same for a discrete y: the numbers (as text) that add their bands
  # after a y field's layer, at the bottom, as Vega-Lite draws them last
  y_field_seen <- FALSE
  y_numbers_after <- character(0)
  temporal <- character(0)
  # temporal fields some channel reads on a utc scale; the rest are local
  # time (`.vl_local_time()`)
  utc_fields <- character(0)
  # temporal fields labelled with a clock time alone: times of day (`hms`)
  hms_fields <- character(0)
  # the fields the transforms around the layers (a layered view's, a
  # facet's) make, and the columns of the data a layer reads (NULL when
  # neither inline values nor `data` give them)
  outer_made <- c(
    if (!is.null(view$layer)) .vl_transform_made(view$transform),
    if (!is.null(facet_ir)) .vl_transform_made(vl$transform)
  )
  keys_of <- function(values) {
    if (is.list(values)) {
      unique(unlist(lapply(values, function(r) if (is.list(r)) names(r))))
    }
  }
  data_columns <- function(v) {
    own <- if (is.list(v$data)) v$data$values
    if (is.list(own)) {
      return(keys_of(own) %||% character())
    }
    if (!is.null(data)) {
      return(names(data))
    }
    if (is.list(vl$data$values)) keys_of(vl$data$values) %||% character()
  }
  # whether the x and y axes run reversed, as any layer's scale says (a
  # view's layers share them), for the edges a position value stands for
  reversed_axes <- vapply(
    c(x = "x", y = "y"),
    function(ax) {
      any(vapply(
        views,
        function(w) {
          d <- if (is.list(w) && is.list(w$encoding)) w$encoding[[ax]]
          is.list(d) && is.list(d$scale) && isTRUE(d$scale$reverse)
        },
        NA
      ))
    },
    NA
  )
  view_to_layer <- function(v) {
    nudged <- .vl_position_nudge_from_vl(v)
    pad <- attr(v, "vellumplot_freqpoly_pad")
    ecdf <- attr(v, "vellumplot_ecdf")
    density <- attr(v, "vellumplot_density")
    v <- .vl_density_from_vl(
      .vl_ecdf_from_vl(.vl_freqpoly_from_vl(nudged$view))
    )
    if (isTRUE(pad)) {
      attr(v, "vellumplot_freqpoly_pad") <- TRUE
    }
    ecdf <- attr(v, "vellumplot_ecdf") %||% ecdf
    density <- attr(v, "vellumplot_density") %||% density
    .vl_note_transforms(v$transform, note_dropped)
    # a channel on a field a dropped transform (this layer's, or the
    # layered view's or facet's around it) makes has nothing to read
    made <- c(.vl_transform_made(v$transform), outer_made)
    v <- .vl_drop_made_channels(
      v,
      made[!duplicated(names(made))],
      data_columns(v),
      note_dropped
    )
    nudged$shifts <- c(nudged$shifts, top_shifts)
    # a conditional tooltip keeps its default definition, as a link does
    if (is.list(v$encoding$tooltip) && !is.null(v$encoding$tooltip$condition)) {
      note_dropped("tooltip condition")
    }
    tooltips[length(tooltips) + 1L] <<- list(.tooltip_from_vl(v$encoding))
    tooltip_defs[length(tooltip_defs) + 1L] <<- list(v$encoding$tooltip)
    # a conditional link (`{condition: {param: ..., value: ...}, value:
    # ...}`) keeps its default branch, a field or a value; the link that
    # follows a selection or test has no vellumplot counterpart
    if (is.list(v$encoding$href) && !is.null(v$encoding$href$condition)) {
      note_dropped("href condition")
    }
    hrefs[length(hrefs) + 1L] <<- list(.href_from_vl(v$encoding$href))
    mk <- if (is.list(v$mark)) v$mark$type else v$mark
    mark <- (if (identical(mk, "arc")) "pie" else .mark_from_vl(mk)) %||%
      {
        note_dropped(paste0("mark '", mk, "'"))
        "point"
      }
    # an arc is a pie (`mark_pie()`): a stacked bar on one band, its theta
    # the bar's y, drawn around a polar coordinate
    arc <- identical(mark, "pie")
    pie_coord <- NULL
    if (arc) {
      mark <- "bar"
    }
    enc <- list()
    params <- list()
    stat <- "identity"
    bin_params <- NULL
    edge_reverse <- function(vlc) reversed_axes[[substr(vlc, 1L, 1L)]]
    # A Vega-Lite box plot fills its boxes with its colour encoding, which
    # is vellumplot's `fill`. Only a box plot outlined in its colour, as the
    # export writes one (white `box.fill`, the colour copied to `stroke`),
    # reads its colour as vellumplot's `color`. Beside a filling colour, a
    # `stroke` paints the outlines, whiskers and median: vellumplot's `color`.
    box_fill <- identical(mark, "boxplot") &&
      "color" %in% names(v$encoding) &&
      !"fill" %in% names(v$encoding) &&
      !(is.list(v$mark) && !is.null(v$mark$box$fill))
    # A bar, area, rect or arc is filled with its colour encoding (its
    # `stroke` is the outline, vellumplot's `color`), unless it says it is
    # hollow; beside a `fill` encoding the colour paints nothing
    hollow <- .vl_filled_mark(mark) &&
      is.list(v$mark) &&
      isFALSE(v$mark$filled)
    filled <- .vl_filled_mark(mark) && !hollow
    stacking <- if (!arc && mark %in% c("bar", "area")) {
      .vl_position_from_vl(v$encoding, note_dropped)
    } else if (!arc && any(c("xOffset", "yOffset") %in% names(v$encoding))) {
      # an offset on any other mark is a dodge across the band, as the
      # export writes one
      list(position = "dodge", reverse = FALSE)
    }
    for (vlc in names(v$encoding)) {
      def <- v$encoding[[vlc]]
      if (vlc %in% c("tooltip", "href")) {
        next # read above, into the layer's tooltip and link
      }
      # the stacking order the export computes is the fill's level order
      if (
        identical(vlc, "order") &&
          ((arc && identical(def$field, .VL_PIE_ORDER)) ||
            identical(def$field, .VL_STACK_ORDER))
      ) {
        next
      }
      # an offset is a dodge, read with the stack below
      if (vlc %in% c("xOffset", "yOffset") && !is.null(stacking)) {
        next
      }
      if (arc && identical(vlc, "theta")) {
        # a sum of a field over each colour draws what the field's values
        # stacked do; another aggregate has no value for `mark_pie()`
        agg <- def$aggregate
        if (identical(agg, "sum")) {
          def$aggregate <- NULL
        } else if (!is.null(agg) || is.null(def$field)) {
          what <- if (is.null(agg)) {
            "no field"
          } else {
            paste0("a ", agg, " aggregate")
          }
          cli::cli_abort(
            c(
              "Can't read a Vega-Lite arc as a pie: its theta is {what}.",
              i = "{.fn mark_pie} draws a column of values: compute them first (e.g. count the rows), then map {.arg value} to it."
            ),
            call = NULL
          )
        }
        # the theta range places the circle (`.vl_pie_theta()`)
        pie_coord <- .vl_pie_coord_from_vl(
          def$scale$range,
          v$mark,
          note_dropped,
          view_size
        )
        def$scale$range <- NULL
        def$stack <- NULL
        if (!length(def$scale)) {
          def$scale <- NULL
        }
        vlc <- "y"
      }
      aes <- .vl_get(.VL_CHANNEL_INV, vlc) %||%
        {
          note_dropped(paste0("channel '", vlc, "'"))
          next
        }
      if (box_fill && identical(vlc, "color")) {
        aes <- "fill"
      }
      if (filled && identical(vlc, "color")) {
        if ("fill" %in% names(v$encoding)) {
          note_dropped("channel 'color' (with a fill encoding)")
          next
        }
        aes <- "fill"
      }
      # a rule's datum is its intercept, in the data's units; the rule reads
      # a constant x or y as one. A date is the `as.Date()` call that makes
      # it; a date-time its seconds since 1970, as a date-time axis reads a
      # number. Rows of the layer's own data are several intercepts.
      if (identical(mark, "rule") && aes %in% c("x", "y")) {
        icpt <- if ("datum" %in% names(def)) {
          .vl_intercept_from_vl(
            def$datum,
            local = !identical(def$scale$type, "utc")
          )
        } else if (is.character(def$field) && !is.null(v$data$values)) {
          .vl_intercepts_from_vl(v$data$values, def)
        } else {
          FALSE
        }
        # text that is no date, on an axis of categories, is a category: a
        # rule at its band
        if (
          is.null(icpt) &&
            aes %in% discrete_pos &&
            "datum" %in% names(def) &&
            is.character(def$datum) &&
            length(def$datum) == 1L &&
            !is.na(def$datum)
        ) {
          params[[aes]] <- def$datum
          next
        }
        if (is.null(icpt)) {
          note_dropped(paste0(
            "rule ",
            vlc,
            " (not a number, date or date-time)"
          ))
          next
        }
        if (is.character(icpt)) {
          enc[[aes]] <- list(expr = icpt)
          next
        }
        if (is.numeric(icpt)) {
          params[[aes]] <- icpt
          next
        }
      }
      # A datum on any other channel is one constant in the data's units,
      # which Vega-Lite runs through the channel's scale (a position's
      # domain takes it in): the constant expression `y = 3` makes in
      # vellumplot, a date the `as.Date()` call that makes it. Text is a
      # constant label.
      if ("datum" %in% names(def)) {
        datum <- def$datum
        if (identical(aes, "label")) {
          params$label <- as.character(unlist(datum))
          next
        }
        # a date or date-time (a DateTime, or text a position reads as
        # one): a date-time has no constant expression the import allows
        when <- if (
          is.list(datum) ||
            (is.character(datum) && aes %in% c("x", "y", "xmax", "ymax"))
        ) {
          .vl_intercept_from_vl(datum)
        }
        expr <- if (is.character(when)) {
          when
        } else if (!is.null(when) || is.list(datum) || length(datum) != 1L) {
          NULL
        } else if (is.character(datum)) {
          deparse(datum)
        } else if (
          is.numeric(datum) &&
            is.finite(datum) &&
            aes %in% c("x", "y") &&
            isTRUE(def$type %in% c("nominal", "ordinal"))
        ) {
          # a number on a discrete axis is a band of its own, not a
          # position among the bands, so it is its text
          txt <- format(datum, digits = 15)
          if (identical(aes, "x") && x_field_seen) {
            x_number_after <<- TRUE
          }
          if (identical(aes, "y") && y_field_seen) {
            y_numbers_after <<- union(y_numbers_after, txt)
          }
          deparse(txt)
        } else if (is.logical(datum) && !is.na(datum)) {
          deparse(datum)
        } else if (is.numeric(datum) && is.finite(datum)) {
          format(datum, digits = 15)
        }
        if (is.null(expr)) {
          note_dropped(paste0("datum of channel '", vlc, "'"))
          next
        }
        enc[[aes]] <- list(expr = expr)
        next
      }
      # a null value is a constant NA (`color = NA`), as the export writes it
      if ("value" %in% names(def) && is.null(def$value)) {
        params[aes] <- list(NA)
        next
      }
      if (!is.null(def$value)) {
        val <- def$value
        # a position value is in pixels: the view's edges (0, "width",
        # "height") are where the export draws an infinite position, and
        # where vellumplot draws one, so they read back as -Inf or Inf
        edge <- if (aes %in% c("x", "xmax", "y", "ymax")) {
          .vl_edge_infinity(val, substr(vlc, 1L, 1L), edge_reverse(vlc))
        }
        if (!is.null(edge)) {
          enc[[aes]] <- list(expr = format(edge))
          next
        }
        # a filled box plot's grey20 outline, as the export writes it, is
        # the box plot's own colour
        if (
          identical(mark, "boxplot") &&
            identical(vlc, "stroke") &&
            identical(
              toupper(val),
              .vl_mark_paint(list(mark = "boxplot"))$rule$color
            )
        ) {
          next
        }
        # a colour as one R draws (a CSS keyword R lacks, `rgb()`, ...)
        if (aes %in% c("color", "fill") && is.character(val)) {
          val <- .vl_colour_from_css(val)
          if (anyNA(val)) {
            note_dropped(paste0(
              "encoding '",
              vlc,
              "' value '",
              def$value[1],
              "' (not a CSS colour)"
            ))
            next
          }
        }
        params[[aes]] <- if (
          identical(aes, "size") && identical(mark, "point")
        ) {
          .vl_point_radius(val)
        } else {
          val
        }
        next
      }
      if (.vl_bins(def)) {
        stat <- "bin"
        # the domain the export gives bins whose extent ends short
        if (.vl_bin_domain(def)) {
          def$scale[["domain"]] <- NULL
          if (!length(def$scale)) {
            def$scale <- NULL
          }
        }
        # the bins the export writes (`.vl_bin_def()`): their width and an
        # edge, in the field's units (days or seconds for a temporal one)
        bin_params <- .vl_bin_params_from_vl(def)
      }
      # A count is implied by the mark: a bar with no binned position counts
      # per category (`mark_bar(x = )` or `mark_bar(y = )`), and its channel
      # is left out; any other count bins (a histogram), and only a count on
      # x is kept, which marks the histogram horizontal. A bar's sum of a
      # field is that count weighted by the field.
      # only a binned position bins the rows (a binned colour is a scale)
      binned <- any(vapply(
        v$encoding[intersect(c("x", "y"), names(v$encoding))],
        function(d) is.list(d) && .vl_bins(d),
        logical(1)
      ))
      counted_bar <- identical(mark, "bar") && !binned
      if (identical(def$aggregate, "count")) {
        if (!counted_bar) {
          stat <- "bin"
        }
        if (vlc == "y" || counted_bar) {
          next
        }
      }
      # a frequency polygon's sum (`.vl_freqpoly_from_vl()`) is its weight
      if (
        identical(def$aggregate, "sum") &&
          (identical(mark, "bar") || (identical(mark, "line") && binned)) &&
          !is.null(def$field)
      ) {
        if (binned) {
          stat <- "bin"
        }
        enc$weight <- list(field = def$field)
        next
      }
      enc[[aes]] <- .channel_from_vl(def, aes)
      add_sort(def)
      if (
        identical(vlc, "y") &&
          identical(aes, "y") &&
          isTRUE(def$type %in% c("nominal", "ordinal")) &&
          is.null(def$bin)
      ) {
        discrete_y <<- union(discrete_y, def$field)
        y_field_seen <<- TRUE
        srt <- def$sort
        # the sort Vega-Lite merges across the layers: none for a null
        # sort or an order with no field, which leave the domain unsorted
        unsorted <- ("sort" %in% names(def) && is.null(srt)) ||
          (is.list(srt) && !is.null(names(srt)) && all(names(srt) == "order"))
        if (!unsorted) {
          key <- if (is.null(srt) || identical(srt, "ascending")) {
            "ascending"
          } else {
            paste(deparse(srt), collapse = "")
          }
          y_sorts <<- union(y_sorts, key)
        }
        if (isTRUE(def$scale$reverse)) {
          reverse_y <<- TRUE
        }
        sort_array <- !is.null(.vl_sort_levels(def))
        if (isTRUE(def$scale$reverse) || identical(srt, "descending")) {
          # a descending sort, top down, is vellumplot's ascending order
          # from the bottom up
          keep_y <<- TRUE
          if (!isTRUE(def$scale$reverse)) {
            descending_y <<- union(descending_y, def$field)
          }
        } else if (
          !is.null(srt) &&
            !identical(srt, "ascending") &&
            !sort_array
        ) {
          note_dropped(paste0("sort of discrete y '", def$field, "'"))
          keep_y <<- TRUE
        }
      }
      if (
        identical(vlc, "x") &&
          isTRUE(def$type %in% c("nominal", "ordinal")) &&
          is.null(def$bin) &&
          is.character(def$field)
      ) {
        x_field_seen <<- TRUE
        srt <- def$sort
        # the sort Vega-Lite merges across the layers: none for a null sort
        # or an order with no field, which leave the domain unsorted
        unsorted <- ("sort" %in% names(def) && is.null(srt)) ||
          (is.list(srt) && !is.null(names(srt)) && all(names(srt) == "order"))
        if (!unsorted) {
          key <- if (is.null(srt) || identical(srt, "ascending")) {
            "ascending"
          } else {
            paste(deparse(srt), collapse = "")
          }
          x_sorts <<- union(x_sorts, key)
        }
        if (!"sort" %in% names(def) || identical(srt, "ascending")) {
          x_order[[def$field]] <<- "ascending"
        } else if (identical(srt, "descending")) {
          x_order[[def$field]] <<- "descending"
        } else if (is.null(.vl_sort_levels(def))) {
          note_dropped(paste0("sort of discrete x '", def$field, "'"))
        }
      }
      if (isTRUE(def$type %in% c("quantitative", "temporal"))) {
        continuous <<- union(continuous, def$field)
      }
      if (identical(def$type, "temporal") && is.character(def$field)) {
        temporal <<- union(temporal, def$field)
        if (!.vl_local_time(def)) {
          utc_fields <<- union(utc_fields, def$field)
        }
        if (.vl_is_hms_def(def)) {
          hms_fields <<- union(hms_fields, def$field)
        }
      }
      # a null scale draws the values as they are: an identity colour, its
      # scale record made below
      identity <- aes %in%
        c("color", "fill") &&
        "scale" %in% names(def) &&
        is.null(def$scale)
      if (identity) {
        def$scale <- list()
      }
      # a nominal or ordinal field is discrete whatever its values: numbers
      # would otherwise train a continuous scale
      categorical <- isTRUE(def$type %in% c("nominal", "ordinal")) &&
        aes %in% c("x", "y", "color", "fill", "size", "alpha", "shape")
      brk <- .vl_breaks_from_vl(def, aes)
      # a temporal field's breaks are dates or date-times; values of any
      # other kind leave its breaks to the scale, reported
      given <- if (aes %in% c("x", "y")) def$axis$values else def$legend$values
      if (
        is.null(brk) &&
          identical(def$type, "temporal") &&
          length(given) &&
          is.null(names(given))
      ) {
        note_dropped(paste0(
          if (aes %in% c("x", "y")) "axis" else "legend",
          ".values of temporal field '",
          def$field %||% aes,
          "' (not dates)"
        ))
      }
      # a threshold colour scale is a binned one, its domain the breaks
      # between the bins and its range their colours
      thr <- unlist(def$scale[["domain"]])
      threshold <- aes %in%
        c("color", "fill") &&
        identical(def$scale$type, "threshold") &&
        is.numeric(thr) &&
        length(thr) > 0L
      if (threshold) {
        brk <- as.numeric(thr)
        def$scale[c("type", "domain")] <- NULL
      }
      date_labels <- .vl_date_labels_from_vl(def, aes, note_dropped)
      # a null legend hides the guide. A stroke that copies the colour field
      # (an outlined box plot) has a null legend whatever the colour's, and
      # its scale record takes the colour's: the colour draws the legend.
      legend_of <- if (
        identical(vlc, "stroke") &&
          identical(def$field, v$encoding$color$field)
      ) {
        v$encoding$color
      } else {
        def
      }
      no_legend <- "legend" %in% names(legend_of) && is.null(legend_of$legend)
      if (
        !is.null(def$scale) ||
          "title" %in% names(def) ||
          no_legend ||
          categorical ||
          !is.null(brk) ||
          !is.null(date_labels)
      ) {
        srec <- list(
          aesthetic = aes,
          type = if (isTRUE(def$type %in% c("nominal", "ordinal"))) {
            "discrete"
          } else {
            "continuous"
          }
        )
        # `[[` matches exactly, where `$domain` would also take `domainMin`
        if (!is.null(def$scale[["domain"]])) {
          srec$domain <- def$scale[["domain"]]
          # a piecewise domain (three stops of a diverging ramp) has no
          # vellumplot limits, which are two values. A point size's stops
          # are the areas its scale draws at, which its own reader turns
          # back into limits (`.vl_point_size_from_vl()`).
          n_dom <- length(srec$domain)
          if (
            isTRUE(def$type %in% c("quantitative", "temporal")) &&
              n_dom != 2L &&
              !(identical(aes, "size") && identical(mark, "point"))
          ) {
            note_dropped(paste0(
              "scale.domain of ",
              n_dom,
              if (n_dom == 1L) " value" else " values"
            ))
            srec$domain <- NULL
          }
        }
        # One end alone (`domainMin` or `domainMax`) leaves the other open.
        # Only a position scale takes an open end, so a quantitative field
        # on any other scale imports limits only when both ends are given.
        # A channel with no scale (its axis values or title alone) has
        # neither, and no limits.
        ends <- def$scale[c("domainMin", "domainMax")]
        num_ends <- vapply(
          ends,
          function(e) is.numeric(e) && length(e) == 1L,
          logical(1)
        )
        if (
          identical(def$type, "quantitative") &&
            is.null(srec$domain) &&
            any(num_ends) &&
            (all(num_ends) || aes %in% c("x", "y"))
        ) {
          srec$domain <- vapply(
            seq_along(ends),
            function(k) if (num_ends[[k]]) ends[[k]] else NA_real_,
            numeric(1)
          )
        }
        # a temporal field's ends, and its domain below, arrive as date text
        # or epoch milliseconds: read them as the dates or date-times the
        # field's values become
        if (
          identical(def$type, "temporal") &&
            is.null(srec$domain) &&
            !all(vapply(ends, is.null, logical(1)))
        ) {
          dom <- .vl_datetimes_from(unname(ends), .vl_local_time(def))
          if (!is.null(dom)) {
            srec$type <- if (inherits(dom, "Date")) "date" else "datetime"
            srec$domain <- .time_to_ir(dom)
          }
        }
        if (
          identical(def$type, "temporal") &&
            !is.null(srec$domain) &&
            !.is_time_ir(srec$domain)
        ) {
          dom <- srec$domain
          dom <- if (is.list(dom) && any(vapply(dom, is.list, logical(1)))) {
            # DateTime objects (`{year, month, date}`), a null an open end
            .vl_datetimes_from(dom, .vl_local_time(def))
          } else {
            if (is.list(dom)) {
              dom <- unlist(
                lapply(dom, function(e) e %||% NA),
                use.names = FALSE
              )
            }
            .vl_parse_temporal(dom, .vl_local_time(def))
          }
          if (inherits(dom, c("Date", "POSIXct"))) {
            srec$type <- if (inherits(dom, "Date")) "date" else "datetime"
            srec$domain <- .time_to_ir(dom)
          } else {
            # text of another shape: vellumplot would read it as no date
            note_dropped("scale.domain of a temporal field, not read as dates")
            srec$domain <- NULL
          }
        }
        # a date field's scale becomes a date scale once its values are read
        # back as dates (`.vl_date_scale()`)
        if (identical(def$type, "temporal") && is.character(def$field)) {
          srec$time_field <- def$field
        }
        # a time of day's scale becomes a time scale once its field is read
        # back as times of day (`.vl_hms_scale()`)
        if (.vl_is_hms_def(def)) {
          srec$hms_field <- def$field
        }
        if (!is.null(def$scale$type)) {
          srec$trans <- switch(
            def$scale$type,
            log = "log10",
            sqrt = "sqrt",
            NULL
          )
        }
        if (!is.null(def$scale$range)) {
          srec$palette <- def$scale$range
          pal <- srec$palette
          if (
            is.list(pal) &&
              all(vapply(
                pal,
                function(e) is.character(e) && length(e) == 1L,
                NA
              ))
          ) {
            pal <- unlist(pal, use.names = FALSE)
          }
          if (aes %in% c("color", "fill") && is.character(pal)) {
            hex <- .vl_colour_from_css(pal)
            given <- !is.na(pal)
            if (any(given & is.na(hex))) {
              note_dropped("scale.range (not CSS colours)")
              srec$palette <- NULL
            } else {
              hex[!given] <- NA
              srec$palette <- hex
            }
          }
        }
        mid <- def$scale$domainMid
        if (is.numeric(mid) && length(mid) == 1L && is.finite(mid)) {
          srec$midpoint <- mid
        }
        # a threshold scale's bins, framed by the data, as
        # `scale_*_binned()` frames its own
        if (threshold) {
          srec$type <- "binned"
          srec$style <- "extended"
          # the range is the colour of each bin, drawn as given rather than
          # sampled from as a palette
          if (length(srec$palette) == length(brk) + 1L) {
            srec$range <- srec$palette
            srec$palette <- NULL
          }
        }
        srec <- .vl_null_level_from_vl(srec)
        if (identical(aes, "size") && identical(mark, "point")) {
          srec <- .vl_point_size_from_vl(srec)
        }
        if (identity) {
          srec$type <- "identity"
        }
        if (!is.null(def$title)) {
          srec$name <- def$title
        } else if ("title" %in% names(def)) {
          # a null title draws none, as a blank name does
          srec$name <- ""
        }
        if (!is.null(brk)) {
          srec$breaks <- brk
        }
        # a null legend draws none: a hidden guide
        if (!aes %in% c("x", "y") && no_legend) {
          srec$guide <- "none"
        }
        srec$date_labels <- date_labels
        scales[[length(scales) + 1]] <<- srec
      }
    }
    # a point with a fill inside a stroke is a bordered one (pch 21-25)
    if (
      identical(mark, "point") &&
        all(c("fill", "stroke") %in% names(v$encoding)) &&
        is.null(enc$shape)
    ) {
      shp <- params$shape %||% "circle"
      base <- .vl_get(.VL_SHAPE_INV, shp)
      if (!is.null(base)) {
        params$shape <- paste(base, "filled")
      }
    }
    # the export scales a constant size by its constant shape's size factor
    # (`.vl_point_size()`): undo it, so the size reads back as given
    if (
      identical(mark, "point") &&
        is.numeric(params$size) &&
        is.character(params$shape) &&
        length(params$shape) == 1L
    ) {
      sp <- .shape_parts(params$shape)
      params$size <- params$size / .shape_size_factor(sp$style, sp$marker)
    }
    params <- .vl_mark_style_from_vl(v$mark, mark, params, !is.null(enc$alpha))
    if (identical(mark, "text")) {
      params <- .vl_text_nudge_from_vl(v$mark, params, note_dropped)
    }
    params <- .vl_mark_paint_from_vl(
      v$mark,
      mark,
      params,
      enc,
      note_dropped,
      # on a filled mark only a mapped `color` is under its fill; a mapped
      # `stroke` is the outline, which the mark's fill does not touch
      colour_mapped = if (filled) {
        "fill" %in% names(enc)
      } else {
        any(c("color", "fill") %in% names(enc))
      },
      hollow = hollow
    )
    # vellumplot fills a bar with a colour alone, so an outline needs its
    # fill: a hollow mark's is transparent, and a stroked one's the mark's
    # own fill or colour, else Vega-Lite's default blue
    given <- c(names(enc), names(params))
    if (.vl_filled_mark(mark) && "color" %in% given && !"fill" %in% given) {
      m <- if (is.list(v$mark)) v$mark else list()
      fill <- if (hollow) {
        "transparent"
      } else {
        .vl_colour_from_css(m$fill %||% m$color %||% .VL_DEFAULT_COLOUR)
      }
      if (!is.na(fill)) {
        params$fill <- fill
      }
    }
    if (arc) {
      # the pie's one band, as `mark_pie()` adds it
      enc$x <- list(expr = "factor(1)")
      pie_coord <- pie_coord %||%
        .vl_pie_coord_from_vl(NULL, v$mark, note_dropped, view_size)
    }
    # a rect with both ends on x and on y is a rectangle between them
    # (`mark_rect()`, as `annotate("rect")` draws one), not tiles centred
    # on its start
    if (identical(mark, "tile")) {
      rect <- .vl_rect_from_tile(enc, params)
      if (!is.null(rect)) {
        mark <- "rect"
        enc <- rect$enc
        params <- rect$params
      }
    }
    L <- list(mark = mark, encoding = enc)
    # a line's step interpolation is a step (`mark_step()`), its direction
    # the inverse of the export's
    step <- if (identical(mark, "line") && is.list(v$mark)) {
      .vl_get(.VL_STEP_DIRECTION, v$mark$interpolate %||% "")
    }
    if (!is.null(step)) {
      L$mark <- "step"
      L$stat_params <- list(direction = step, auto = FALSE)
    }
    .vl_mark_overlay_from_vl(
      v$mark,
      mark,
      is.null(step),
      note_dropped,
      if (is.list(vl)) vl$config
    )
    if (!identical(stat, "identity")) {
      L$stat <- stat
      if (identical(stat, "bin") && length(bin_params)) {
        L$stat_params <- bin_params
        # a frequency polygon's padding bins (`.vl_freqpoly_from_vl()`)
        if (isTRUE(attr(v, "vellumplot_freqpoly_pad"))) {
          L$stat_params$pad <- TRUE
        }
      }
    }
    # an ECDF's transforms (`.vl_ecdf_from_vl()`) are `mark_ecdf()`'s step
    if (!is.null(ecdf)) {
      L$mark <- "step"
      L$stat <- "ecdf"
      L$stat_params <- list(pad = ecdf$pad)
      if (is.character(ecdf$weight)) {
        L$encoding$weight <- list(field = ecdf$weight)
      }
      # its axis title, as the scale's name (a null title: a blank one)
      if (length(ecdf$title)) {
        name <- ecdf$title[[1]] %||% ""
        at <- which(vapply(
          scales,
          function(sr) identical(sr$aesthetic, ecdf$axis),
          NA
        ))
        if (!length(at)) {
          scales[[length(scales) + 1L]] <<- list(
            aesthetic = ecdf$axis,
            type = "continuous",
            name = name
          )
        } else if (is.null(scales[[at[1]]]$name)) {
          scales[[at[1]]]$name <<- name
        }
      }
    }
    # a density's transform (`.vl_density_from_vl()`) is the density stat
    if (!is.null(density)) {
      L$stat <- "density"
      if (!is.null(density$bw)) {
        L$stat_params <- list(bw = density$bw)
      }
      # the estimate's own stacking, which the view's colour would
      # otherwise decide as Vega-Lite stacks a coloured area
      stacking <- NULL
      if (!is.null(density$position)) {
        L$position <- density$position
      }
      for (u in density$unread) {
        note_dropped(paste0("density ", u))
      }
      if (length(density$title)) {
        name <- density$title[[1]] %||% ""
        at <- which(vapply(
          scales,
          function(sr) identical(sr$aesthetic, density$axis),
          NA
        ))
        if (!length(at)) {
          scales[[length(scales) + 1L]] <<- list(
            aesthetic = density$axis,
            type = "continuous",
            name = name
          )
        } else if (is.null(scales[[at[1]]]$name)) {
          scales[[at[1]]]$name <<- name
        }
      }
    }
    if (arc) {
      L$stat_params <- list(pie = TRUE)
      L$position <- "stack"
    }
    # `mark.orient` decides what the data cannot: bars over two continuous
    # axes run vertical unless told otherwise. Vega-Lite ignores it when an
    # aggregate or a pre-binned field fixes the direction, and so does this.
    orient <- if (is.list(v$mark)) v$mark$orient
    if (
      identical(mark, "bar") &&
        isTRUE(orient %in% c("horizontal", "vertical")) &&
        is.null(.vl_bar_fixed_orient(v$encoding))
    ) {
      L$stat_params <- list(
        orientation = if (identical(orient, "horizontal")) "y" else "x"
      )
    }
    if (!is.null(stacking$position)) {
      L$position <- stacking$position
      if (
        identical(L$position, "dodge") &&
          .mark_has(L$mark, "widthless")
      ) {
        L$stat_params$dodge_width <- .DODGE_WIDTH
      }
    }
    if (isTRUE(stacking$reverse)) {
      L$stat_params$position_reverse <- TRUE
    }
    if (length(nudged$shifts) && !is.null(L$position)) {
      note_dropped(paste0(
        "position_nudge() (beside position '",
        L$position,
        "')"
      ))
    } else if (length(nudged$shifts)) {
      L$position <- "nudge"
      L$stat_params[c("nudge_x", "nudge_y")] <- list(
        nudged$shifts$nudge_x %||% 0,
        nudged$shifts$nudge_y %||% 0
      )
    }
    if (length(params)) {
      L$params <- params
    }
    # the polar coordinate of an arc, taken off the layer below
    attr(L, "vl_pie_coord") <- pie_coord
    L
  }

  layers <- lapply(views, view_to_layer)
  # the transforms of a layered view apply to each layer, and a facet's
  # (outside its `spec`) to the whole
  if (!is.null(view$layer)) {
    .vl_note_transforms(view$transform, note_dropped)
  }
  if (!is.null(facet_ir)) {
    .vl_note_transforms(vl$transform, note_dropped)
  }
  # Layers that sort their discrete y differently are sorted ascending, as
  # Vega-Lite merges their domains (with a warning): the sort arrays and
  # descending sorts make way for vellumplot's reversed ascending order
  if (length(y_sorts) > 1L) {
    note_dropped(paste0(
      "the conflicting sorts of discrete y '",
      paste(discrete_y, collapse = "', '"),
      "' (sorted ascending, as Vega-Lite does)"
    ))
    sorts[intersect(discrete_y, names(sorts))] <- NULL
    keep_y <- reverse_y
    descending_y <- character(0)
  } else if (length(y_sorts)) {
    # beside a sort order, a null sort leaves the order to it
    for (f in intersect(discrete_y, names(sorts))) {
      if (!length(sorts[[f]]$levels)) {
        sorts[[f]] <- NULL
      }
    }
  }
  pie_coord <- NULL
  for (k in seq_along(layers)) {
    pie_coord <- pie_coord %||% attr(layers[[k]], "vl_pie_coord")
    attr(layers[[k]], "vl_pie_coord") <- NULL
  }

  # inline data.values (row-wise) -> a data frame for from_spec.
  # rows that are all empty (a rule's one row, drawn once) are no data
  empty_rows <- is.list(vl$data$values) &&
    length(vl$data$values) &&
    all(lengths(vl$data$values) == 0L)
  rows_to_df <- function(rows) {
    nm <- unique(unlist(lapply(rows, names)))
    cols <- lapply(nm, function(k) {
      # Type-tolerant column build: collect per-row values (NULL/missing -> NA)
      # then `unlist` so the common type is derived from *all* rows, not a fragile
      # `vapply` template keyed off the first row (which breaks when row 1 is
      # missing the key or holds NA).
      vals <- lapply(rows, function(r) r[[k]] %||% NA)
      unlist(vals, use.names = FALSE)
    })
    names(cols) <- nm
    # a temporal field arrives as date text or epoch milliseconds; read it
    # back as a date or date-time so its scale is continuous again
    for (k in intersect(temporal, nm)) {
      cols[[k]] <- .vl_parse_temporal(cols[[k]], !k %in% utc_fields)
      if (k %in% hms_fields) {
        cols[[k]] <- .vl_hms_from(cols[[k]])
      }
    }
    out <- as.data.frame(cols, stringsAsFactors = FALSE, check.names = FALSE)
    for (k in setdiff(intersect(names(sorts), names(out)), continuous)) {
      out[[k]] <- .vl_apply_sort(out[[k]], sorts[[k]])
    }
    out
  }
  if (is.null(data) && !is.null(vl$data$values) && !empty_rows) {
    data <- rows_to_df(vl$data$values)
  } else if (!is.null(data)) {
    for (k in setdiff(intersect(names(sorts), names(data)), continuous)) {
      data[[k]] <- .vl_apply_sort(data[[k]], sorts[[k]])
    }
  }
  # A layer's own inline rows are its data, as a layer's `data =`. A rule's
  # are its intercepts (read above), and a layer's rows given by name or URL
  # are not here to read.
  layer_data <- vector("list", length(views))
  if (!is.null(view$layer)) {
    for (k in seq_along(views)) {
      ld <- views[[k]]$data
      if (is.null(ld) || identical(layers[[k]]$mark, "rule")) {
        next
      }
      vals <- if (is.list(ld)) ld$values
      if (is.list(vals) && length(vals) && !all(lengths(vals) == 0L)) {
        layer_data[[k]] <- rows_to_df(vals)
      } else if (is.list(vals) && !length(vals)) {
        # no rows: Vega-Lite draws nothing of the layer
        layer_data[[k]] <- .vl_empty_rows(views[[k]]$encoding, data)
      } else if (is.null(vals)) {
        note_dropped("layer data (not inline values)")
      }
    }
  }

  if (length(x_order)) {
    used_x <- .vl_fields_used(view, vl$facet, channel = "x")
    # layers that sort x in different ways are sorted ascending, as
    # Vega-Lite merges their domains (with a warning); beside a sort, a null
    # sort leaves the order to it
    x_fields <- names(x_order)
    if (length(x_sorts) > 1L) {
      note_dropped(paste0(
        "the conflicting sorts of discrete x '",
        paste(x_fields, collapse = "', '"),
        "' (sorted ascending, as Vega-Lite does)"
      ))
      x_order[] <- "ascending"
      data <- .vl_unsorted(data, x_fields, sorts)
      layer_data <- lapply(layer_data, .vl_unsorted, x_fields, sorts)
    } else if (length(x_sorts)) {
      data_order <- Filter(function(f) !length(sorts[[f]]$levels), x_fields)
      data <- .vl_unsorted(data, data_order, sorts)
      layer_data <- lapply(layer_data, .vl_unsorted, data_order, sorts)
    }
    data <- .vl_discrete_x_from_vl(data, x_order, used_x, note_dropped)
    layer_data <- lapply(layer_data, function(d) {
      if (is.null(d)) d else .vl_discrete_x_from_vl(d, x_order, used_x)
    })
    if (x_number_after) {
      data <- .vl_number_band_last(data, x_order)
      layer_data <- lapply(layer_data, .vl_number_band_last, x_order)
    }
  }
  layers <- lapply(layers, .vl_bin_time_units, data = data)
  if (length(discrete_y) && !keep_y) {
    flipped <- .vl_discrete_y_from_vl(
      scales,
      data,
      fields = discrete_y,
      used = .vl_fields_used(view, vl$facet),
      independent = identical(vl$resolve$scale$y, "independent"),
      note_dropped = note_dropped,
      sorted = names(sorts),
      layer_data = layer_data,
      last = y_numbers_after
    )
    scales <- flipped$scales
    data <- flipped$data
    layer_data <- flipped$layer_data
  }
  data <- .vl_descending_null(
    data,
    descending_y,
    .vl_fields_used(view, vl$facet)
  )
  scales <- lapply(scales, .vl_date_scale, data = data)
  scales <- lapply(scales, .vl_hms_scale, data = data)
  # a layer with data of its own is built on that data, so its fields are
  # checked against its own columns, and joins the plot's layers after
  own <- !vapply(layer_data, is.null, logical(1))
  ir <- list(version = .SPEC_VERSION, layers = layers[!own])
  if (length(scales)) {
    ir$scales <- scales
  }
  if (!is.null(facet_ir)) {
    ir$facet <- facet_ir
  }
  if (!is.null(pie_coord)) {
    ir$coord <- pie_coord
  }
  if (!is.null(resolve_ir)) {
    ir$resolve <- resolve_ir
  }
  # a title is its text, or a title object's, with its subtitle; its frame
  # is read below. A blank text (the export's " " above a subtitle alone)
  # is no title.
  title_obj <- is.list(vl$title) && !is.null(names(vl$title))
  title <- .vl_title_text(if (title_obj) vl$title$text else vl$title)
  subtitle <- if (title_obj) .vl_title_text(vl$title$subtitle)
  if (!is.null(title)) {
    ir$labels$title <- title
  }
  if (!is.null(subtitle)) {
    ir$labels$subtitle <- subtitle
  }
  if (!is.null(data)) {
    ir$data <- .data_to_ir(data)
  }
  cfg <- .vl_config_theme(if (is.list(vl)) vl$config)
  if (length(cfg$ignored)) {
    note_dropped(paste0("config (", paste(cfg$ignored, collapse = ", "), ")"))
  }
  if (length(dropped)) {
    cli::cli_warn(c(
      "Vega-Lite import dropped {length(unique(dropped))} unsupported feature{?s}:",
      "x" = "{unique(dropped)}"
    ))
  }
  out <- .vl_layer_numbers(
    from_spec(ir, data = data, env = env, trusted = trusted),
    which(!own)
  )
  if (any(own)) {
    built <- vector("list", length(layers))
    built[!own] <- out@layers
    for (k in which(own)) {
      ld <- layer_data[[k]]
      one <- .vl_layer_numbers(
        from_spec(
          list(
            version = .SPEC_VERSION,
            layers = list(layers[[k]]),
            data = .data_to_ir(ld)
          ),
          data = ld,
          env = env,
          trusted = trusted
        ),
        k
      )
      built[[k]] <- one@layers[[1]]
      built[[k]]@data <- ld
    }
    out@layers <- built
    # a plot whose layers all bring their own rows draws on no rows of its
    # own, as `vplot(data.frame())` does
    if (is.null(out@data)) {
      out@data <- data.frame()
    }
  }
  # a title framed by the whole view aligns with the plot, one framed by
  # its group with the panel, vellumplot's default. With no frame given,
  # Vega-Lite frames a single or layered view's title by its group and a
  # faceted view's by its bounds.
  if (!is.null(title) || !is.null(subtitle)) {
    frame <- if (title_obj) vl$title$frame
    frame <- frame %||% if (!is.null(facet_ir)) "bounds" else "group"
    if (identical(frame, "bounds")) {
      out <- theme(out, plot.title.position = "plot")
    }
  }
  if (length(cfg$elements)) {
    out <- do.call(theme, c(list(out), cfg$elements))
  }
  if (!trusted) {
    env <- .spec_sandbox()
  }
  # The tooltip channel is set on each layer once the plot is built, with
  # the Vega-Lite definition it came from, which the export writes back.
  for (i in seq_along(out@layers)) {
    e <- if (i <= length(tooltips)) tooltips[[i]]
    if (!is.null(e)) {
      q <- rlang::new_quosure(e, env)
      attr(q, "vellumplot_vl_tooltip") <- tooltip_defs[[i]]
      out@layers[[i]]@interactivity$tooltip <- q
    }
    h <- if (i <= length(hrefs)) hrefs[[i]]
    if (!is.null(h)) {
      out@layers[[i]]@interactivity$href <- rlang::new_quosure(h, env)
    }
  }
  out
}

# The import builds the layers with their own data apart from the others,
# so an untrusted spec's refusal names a layer by its place among the
# layers built together: `expr` is evaluated with that place (`layers[[i]]`)
# renamed to the layer's place in the view (`index[i]`).
.vl_layer_numbers <- function(expr, index) {
  withCallingHandlers(
    expr,
    vellumplot_unsafe_spec = function(cnd) {
      where <- cnd$field
      at <- regmatches(where, regexec("^layers\\[\\[([0-9]+)\\]\\]", where))
      i <- if (length(at[[1]])) as.integer(at[[1]][2])
      if (!is.null(i) && i <= length(index) && index[i] != i) {
        .unsafe_spec(
          sub(
            at[[1]][1],
            paste0("layers[[", index[i], "]]"),
            where,
            fixed = TRUE
          ),
          cnd$body[["x"]]
        )
      }
    }
  )
}

# The rows of a layer whose own data has none: an empty column for each
# field its `encoding` reads, of the type the view's `data` holds it in (a
# number for a quantitative or temporal field it lacks, else text).
.vl_empty_rows <- function(encoding, data) {
  cols <- list()
  for (def in encoding) {
    f <- if (is.list(def)) def$field
    if (!is.character(f) || length(f) != 1L || f %in% names(cols)) {
      next
    }
    cols[[f]] <- if (is.data.frame(data) && f %in% names(data)) {
      data[[f]][0]
    } else if (isTRUE(def$type %in% c("quantitative", "temporal"))) {
      numeric(0)
    } else {
      character(0)
    }
  }
  as.data.frame(cols, stringsAsFactors = FALSE, check.names = FALSE)
}

# A Vega-Lite view's tooltip encoding -> the expression vellumplot's `tooltip =`
# takes, or NULL: one field is that column; an array of fields (or
# `tooltip: true` / `{content: "data"}`, every encoded field) becomes a
# "title: value" line per field. A field's `title` labels its line.
.tooltip_from_vl <- function(enc) {
  tt <- enc$tooltip
  if (is.null(tt) || isFALSE(tt)) {
    return(NULL)
  }
  if (isTRUE(tt) || (is.list(tt) && identical(tt$content, "data"))) {
    tt <- unname(Filter(
      function(d) is.list(d) && !is.null(d$field),
      enc[setdiff(names(enc), "tooltip")]
    ))
  } else if (is.list(tt) && !is.null(names(tt))) {
    # a single definition
    if (!is.null(tt$value)) {
      return(as.character(tt$value))
    }
    if (!is.null(tt$field) && is.null(tt$title)) {
      return(rlang::sym(tt$field))
    }
    tt <- list(tt)
  }
  fields <- Filter(function(d) is.list(d) && !is.null(d$field), tt)
  if (!length(fields)) {
    return(NULL)
  }
  parts <- list()
  for (k in seq_along(fields)) {
    d <- fields[[k]]
    if (k > 1L) {
      parts <- c(parts, list("\n"))
    }
    parts <- c(
      parts,
      list(paste0(d$title %||% d$field, ": "), rlang::sym(d$field))
    )
  }
  as.call(c(list(as.name("paste0")), parts))
}

# Is a label missing, a single NA (`labs(title = NA)`)?
.is_na_label <- function(x) {
  is.atomic(x) && length(x) == 1L && is.na(x)
}
