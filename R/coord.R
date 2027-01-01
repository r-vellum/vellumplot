#' @include classes.R
NULL

# A coordinate system: `kind` ("cartesian" | "flip" | "fixed" | "polar" | "sf")
# plus optional view-window limits. `flip` swaps the x and y axes at render time;
# `xlim`/`ylim` zoom the view (clipping marks, never dropping data); `fixed`
# aspect-locks the panel so one data unit on y occupies `ratio` times the device
# length of one unit on x; `polar` projects one position aesthetic to angle and the other to
# radius (`theta` picks which is the angle; `start`/`direction` orient it; `rmin`
# is the inner-hole radius for a donut, as a fraction of the rim radius).
CoordSpec <- S7::new_class(
  "CoordSpec",
  package = "vellumplot",
  properties = list(
    kind = S7::new_property(S7::class_character, default = "cartesian"),
    xlim = S7::new_property(S7::class_any, default = NULL),
    ylim = S7::new_property(S7::class_any, default = NULL),
    ratio = S7::new_property(S7::class_any, default = NULL),
    theta = S7::new_property(S7::class_character, default = "x"),
    start = S7::new_property(S7::class_double, default = 0),
    end = S7::new_property(S7::class_any, default = NULL), # polar/radial arc end angle (rad); NULL = full circle
    direction = S7::new_property(S7::class_double, default = 1),
    # coord_radial(reverse =): "theta" runs the angle from the arc's end back
    # to its start, "r" puts the radius's high end at the centre, "thetar"
    # both, as ggplot2 4's
    reverse = S7::new_property(S7::class_character, default = "none"),
    rmin = S7::new_property(S7::class_double, default = 0),
    # polar: do the angle and radius axes keep their scales' default padding?
    # coord_radial() keeps it; coord_polar() (and the pie) do not, as in
    # ggplot2, so the axes span exactly their data (`.polar_unpad()`).
    expand = S7::new_property(S7::class_logical, default = FALSE),
    # polar: coord_radial() rather than coord_polar(). Without `expand`,
    # coord_radial() drops a scale's own `expand` too, as ggplot2's does;
    # coord_polar() keeps it, as ggplot2's does.
    radial = S7::new_property(S7::class_logical, default = FALSE),
    # cartesian, flip, fixed, trans, sf: which panel sides (top, right,
    # bottom, left) keep the scales' padding, as ggplot2's `expand =`; NULL
    # pads all four. A side that does not ends on the data or the limits.
    expand_sides = S7::new_property(S7::class_any, default = NULL),
    crs = S7::new_property(S7::class_any, default = NULL), # coord_sf target CRS
    graticule = S7::new_property(S7::class_any, default = NULL), # coord_sf lon/lat grid spec (list) or NULL
    # coord_trans per-axis display transform (name or scales::transform_* object).
    xtrans = S7::new_property(S7::class_any, default = "identity"),
    ytrans = S7::new_property(S7::class_any, default = "identity")
  ),
  # A coord built another way than by its constructor (`spec_from_json()`, or
  # by hand) refuses a `reverse` it would otherwise draw as "none".
  validator = function(self) {
    rev <- self@reverse
    ok <- .COORD_REVERSE
    if (length(rev) != 1L || is.na(rev) || !rev %in% ok) {
      cli::cli_abort(
        "{.arg reverse} must be one of {.or {.val {ok}}}, not {.val {rev}}.",
        call = NULL
      )
    }
    NULL
  }
)

# The values of `coord_radial(reverse = )`, as ggplot2 4's.
.COORD_REVERSE <- c("none", "theta", "r", "thetar")

# The coord for a spec, or the cartesian default. A compile asks for it many
# times, and building a `CoordSpec` validates every property, so the default
# is built once per session (an S7 object is a value: no caller can change the
# shared one).
.coord_default <- new.env(parent = emptyenv())
.coord_of <- function(spec) {
  spec@coord %||%
    .coord_default$cartesian %||%
    (.coord_default$cartesian <- CoordSpec(kind = "cartesian"))
}

# Validate a central-hole radius fraction. Shared by coord_radial() and the
# vhierarchy() sunburst so they reject the same range identically.
.check_inner_radius <- function(
  x,
  arg = "inner_radius",
  call = rlang::caller_env()
) {
  if (!is.numeric(x) || length(x) != 1L || is.na(x) || x < 0 || x >= 1) {
    cli::cli_abort(
      "{.arg {arg}} must be a single number in {.code [0, 1)}.",
      call = call
    )
  }
}

# A single finite numeric scalar (optionally strictly positive). Guards coord
# scalars (`ratio`, `start`, `end`) that otherwise fail late and opaquely inside
# the layout / polar mapping (e.g. a length-2 `ratio` becomes a length-2 null
# panel weight; a length-2 `end` makes every polar angle length-2).
.check_finite_scalar <- function(
  x,
  arg,
  positive = FALSE,
  call = rlang::caller_env()
) {
  if (
    !is.numeric(x) || length(x) != 1L || !is.finite(x) || (positive && x <= 0)
  ) {
    cli::cli_abort(
      "{.arg {arg}} must be a single {if (positive) 'positive ' else ''}finite number.",
      call = call
    )
  }
}

# Build the per-panel polar context from a coord and the panel's trained x/y
# scales. The theta aesthetic drives the angle, the other drives the radius.
# Angles follow ggplot2's familiar convention (zero at twelve o'clock, clockwise
# for direction = 1) but are emitted in vellum's radians (zero at three o'clock,
# CCW) via `ang_frac()`. The rim sits at `rmax` (< 1) so labels fit inside the
# clipped square panel; `rmin` is the donut hole. `theta_map`/`r_map` convert a
# trained-scale native value to an angle / panel-native radius; emitters and the
# polar guide drawer use these and never see the convention math.
# The package's 12-o'clock / clockwise polar convention: a fraction of the circle
# (0 at the top, increasing clockwise) mapped to an angle in radians. Shared by
# the chord and hierarchy (sunburst) diagrams.
.frac_to_angle <- function(frac) pi / 2 - 2 * pi * frac

#
# The angle labels sit at `rlab` (0.92), outside the rim. On a panel of
# `panel_mm` (w / h, square) with the theme `rt`, labels that would reach
# past the panel's edge there (a small panel: a plot drawn as a mark, a tiny
# page) pull in, and the rim with them, so they keep inside the panel and
# clear of the rim (`.polar_rim()`); without either, or when they
# fit, the rim stays at 0.8. `bbox` is the panel's native extent
# (`.polar_bbox()`): the box the layout shaped the panel to, for the rim it
# solved (`lay$polar_rmax`), by default the box for a rim at 0.8.
.polar_ctx <- function(
  co,
  x_sc,
  y_sc,
  rt = NULL,
  panel_mm = NULL,
  room = NULL,
  bbox = .polar_bbox(co)
) {
  theta_aes <- co@theta
  tsc <- if (theta_aes == "x") x_sc else y_sc
  rsc <- if (theta_aes == "x") y_sc else x_sc
  arc <- .polar_arc(co)
  start <- arc[1]
  dir <- co@direction
  if (!isTRUE(co@expand) && is.null(co@end)) {
    tsc <- .polar_theta_ends(tsc)
  }
  tdom <- tsc$domain
  rdom <- rsc$domain
  # Angular sweep: a full turn (coord_polar), or `end - start` for a partial arc
  # (coord_radial(end=), e.g. a half-circle gauge).
  sweep <- arc[2] - arc[1]
  ang_frac <- function(frac) pi / 2 - dir * (start + sweep * frac)
  # Domain spans (and whether they are usable) are constant across the
  # panel's points; compute once rather than per `theta_map`/`r_map` call. A
  # reversed scale has a decreasing domain and a negative span, which maps
  # its first end to fraction 0 just the same.
  tspan <- tdom[2] - tdom[1]
  rspan <- rdom[2] - rdom[1]
  tok <- isTRUE(is.finite(tspan) && tspan != 0)
  rok <- isTRUE(is.finite(rspan) && rspan != 0)
  theta_map <- function(v) {
    ang_frac(if (tok) (v - tdom[1]) / tspan else 0)
  }
  # A pie's stacked slices sweep the theta scale without coord_radial()'s
  # padding, so it closes the circle as it does under coord_polar(), whose
  # theta is already unpadded.
  sdom <- if (isTRUE(co@expand)) tsc$unpadded %||% tdom else tdom
  sspan <- sdom[2] - sdom[1]
  sok <- isTRUE(is.finite(sspan) && sspan != 0)
  theta_stack_map <- function(v) {
    ang_frac(if (sok) (v - sdom[1]) / sspan else 0)
  }
  r_aes <- if (theta_aes == "x") "y" else "x"
  rim <- .polar_rim(
    tsc,
    if (!is.null(rt)) rt[[paste0("axis.text.", theta_aes)]],
    theta_map,
    panel_mm,
    rsc,
    if (!is.null(rt)) rt[[paste0("axis.text.", r_aes)]],
    room,
    bbox
  )
  rmax <- rim$rmax
  rmin <- (co@rmin %||% 0) * rmax
  # coord_radial(reverse = "r"): the radius's high end at the inner radius
  r_rev <- .polar_reversed(co, "r")
  list(
    theta_aes = theta_aes,
    start = start,
    direction = dir,
    theta_dom = tdom,
    r_dom = rdom,
    rmin = rmin,
    rmax = rmax,
    rlab = rim$rlab,
    rim_drop = rim$drop,
    # the mm one native unit takes (the panel's half-width on a full
    # turn), NA when unknown: the radius labels thin on it
    half_mm = .polar_mm_per_unit(panel_mm, bbox),
    # the panel's native extent: [-1, 1] on each axis, or the box around a
    # partial arc (`.polar_bbox()`)
    bbox = bbox,
    # a partial arc draws its radius axis along its start spoke, as ggplot2
    partial = .polar_partial(co),
    theta_sc = tsc,
    r_sc = rsc,
    ang_frac = ang_frac,
    # Guard degenerate (single-value / empty) domains: a zero-width span would
    # otherwise divide by zero and emit non-finite angles/radii. Map everything
    # to the domain start (fraction 0) in that case.
    theta_map = theta_map,
    theta_stack_map = theta_stack_map,
    r_map = function(v) {
      frac <- if (rok) (v - rdom[1]) / rspan else 0
      if (r_rev) {
        frac <- 1 - frac
      }
      rmin + frac * (rmax - rmin)
    }
  )
}

# coord_polar()'s position axes, as in ggplot2, which expands neither the
# radius nor a continuous angle: trained scale `sc` of axis `aes` spans
# exactly its data. A continuous axis drops its default padding (its
# `unpadded` domain; a scale with its own `expand` keeps it, as in ggplot2,
# except under coord_radial(expand = FALSE), which drops that too: its `bare`
# domain). A discrete
# radius spans its levels and the bars along it (each centre +/- half its
# width, `.polar_bar_width()`), so a pie's or bullseye's rings run from the
# centre to the rim whatever their width; bars measured in its levels reach
# down to position 0, as ggplot2's radius does. A discrete angle keeps its
# half-band padding, as ggplot2's does. coord_radial() keeps the usual
# padding on both, as ggplot2's `coord_radial(expand = TRUE)` does, and pads
# a discrete axis further (`.radial_pad_discrete()`); explicit limits (`lim`)
# always win.
.polar_unpad <- function(sc, spec, resolved, aes, lim = NULL) {
  co <- .coord_of(spec)
  if (!identical(co@kind, "polar") || !is.null(lim)) {
    return(sc)
  }
  if (isTRUE(co@expand)) {
    return(.radial_pad_discrete(sc, co, resolved, aes))
  }
  if (!isTRUE(sc$discrete)) {
    dom <- if (isTRUE(co@radial)) sc$bare else sc$unpadded
    if (is.null(dom)) {
      return(sc)
    }
    # A numeric axis computed its breaks over the data's range here
    # (`.train_axis()`); a date axis's, computed over the padded range, keep
    # to it too.
    keep <- .in_range_tol(sc$breaks, dom)
    sc <- .scale_set(
      sc,
      domain = dom,
      breaks = sc$breaks[keep],
      labels = sc$labels[keep]
    )
    if (!is.null(sc$minor_breaks)) {
      sc$minor_breaks <- sc$minor_breaks[.in_range_tol(sc$minor_breaks, dom)]
    }
    return(sc)
  }
  if (identical(aes, co@theta)) {
    return(sc)
  }
  .polar_radius_span(sc, resolved, aes)
}

# A discrete radius `aes` (trained scale `sc`) spanning its levels and the
# bars along it (each centre +/- half its width, `.polar_bar_width()`), as
# ggplot2's unexpanded radius does; bars measured in its levels reach down
# to position 0.
.polar_radius_span <- function(sc, resolved, aes) {
  k <- length(sc$levels)
  if (!k) {
    return(sc)
  }
  ext <- c(1, k)
  for (L in resolved) {
    if (!identical(L$mark, "bar") || is.null(L$n) || !L$n) {
      next
    }
    ca <- if (.bar_horizontal(L)) "y" else "x"
    # bars measured in levels along this radius run from position 0
    if (!identical(ca, aes) && is.null(L$values[[paste0(aes, "min")]])) {
      if (!is.null(L$values[[aes]])) {
        ext <- c(0, ext)
      }
      next
    }
    if (is.null(L$values[[ca]])) {
      next
    }
    xp <- rep_len(sc$map(L$values[[ca]]), L$n)
    w <- .polar_bar_width(L, 1, L$n, theta = FALSE)
    ext <- c(ext, xp - w / 2, xp + w / 2)
  }
  dom <- range(ext, finite = TRUE)
  if (sc$domain[1] > sc$domain[2]) {
    dom <- rev(dom)
  }
  .scale_set(sc, domain = dom)
}

# How far past its first and last level coord_radial() pads a discrete axis,
# in bands: ggplot2's default discrete expansion (`expansion(add = 0.6)`).
.RADIAL_DISCRETE_PAD <- 0.6

# coord_radial()'s discrete axis `aes` (trained scale `sc`), padded as
# ggplot2 pads it: 0.6 of a band past the first and last level, where the
# trained axis stops half a band out, so a rose's wedges no longer start at
# the start angle. A domain that already reaches further (bars measured in
# levels, which run from position 0) keeps its reach. A pie's radius (one
# ring of stacked slices) spans its ring unpadded (`.polar_radius_span()`),
# so the pie fills the disc just as its slices close the circle
# (`theta_stack_map`).
.radial_pad_discrete <- function(sc, co, resolved, aes) {
  k <- length(sc$levels)
  if (!isTRUE(sc$discrete) || !k) {
    return(sc)
  }
  if (!identical(aes, co@theta) && k == 1L && .has_pie_layer(resolved)) {
    return(.polar_radius_span(sc, resolved, aes))
  }
  pad <- .RADIAL_DISCRETE_PAD
  dom <- sort(sc$domain)
  dom <- c(min(dom[1], 1 - pad), max(dom[2], k + pad))
  if (sc$domain[1] > sc$domain[2]) {
    dom <- rev(dom)
  }
  .scale_set(sc, domain = dom)
}

# Does any of the `resolved` layers draw a pie: bars that stack (or a
# `mark_pie()` / `mark_donut()` layer)?
.has_pie_layer <- function(resolved) {
  any(vapply(
    resolved,
    function(L) {
      identical(L$mark, "bar") &&
        (isTRUE(L$stat_params$pie) ||
          isTRUE(L$position %in% c("stack", "fill")))
    },
    logical(1)
  ))
}

# The width of each of a layer's `n` polar bars on a category axis of band
# `band`: a stat-provided or mapped `width`, else a constant
# `mark_bar(width =)` in data units as on the Cartesian path, else on the
# angle (`theta = TRUE`) the full band, so the wedges of a rose tile the
# circle, and on the radius 90% of it, as ggplot2's bars, so the rings of a
# bullseye keep their gaps and a discrete radius spans `[0.55, k + 0.45]`.
.polar_bar_width <- function(L, band, n, theta = TRUE) {
  default <- if (theta) band else 0.9 * band
  rep_len(L$values$width %||% L$params$width %||% default, n)
}

# The breaks of coord_polar()'s continuous angle scale `tsc`, as ggplot2
# labels them: on a full turn the two ends of the range meet at the start
# angle, so breaks at both ends would print one label over the other; the
# last carries both ("1/4") and the first is dropped.
.polar_theta_ends <- function(tsc) {
  brk <- tsc$breaks
  lab <- tsc$labels
  n <- length(brk)
  d <- tsc$domain
  if (
    isTRUE(tsc$discrete) ||
      n < 2L ||
      !is.character(lab) ||
      length(lab) != n ||
      length(d) != 2L
  ) {
    return(tsc)
  }
  span <- abs(d[2] - d[1])
  ends_apart <- abs(brk[n] - brk[1]) / span
  if (span > 0 && is.finite(ends_apart) && 1 - ends_apart < 0.05 / (2 * pi)) {
    lab[n] <- paste(lab[1], lab[n], sep = "/")
    .scale_set(tsc, breaks = brk[-1], labels = lab[-1])
  } else {
    tsc
  }
}

# Where a polar panel's rim and angle labels go: the rim at `rmax`
# and the labels' centres at `rlab` (panel-native, the panel's half-width
# 1). By default 0.8 and 0.92, which leaves a large panel's labels room. On
# a panel `panel_mm` (w / h mm, square) where a label of theta scale `tsc`
# (drawn in element `el`, at the angles `theta_map()` gives its breaks)
# would reach past the panel's edge, the labels pull in until each keeps
# inside it, and the rim sits inside the nearest label by that label's reach
# towards the centre (and a small gap). `drop` is TRUE when that leaves the
# rim less than `.POLAR_MIN_RIM` of the panel: the labels do not fit, and
# the plot leaves them out (`.plan_solve()`). The radius labels (scale
# `rsc`, element `rel`) run up the top spoke to the rim: the rim also keeps
# the outermost of them inside the panel. `room` (mm, `c(l, r, b, t)`) is
# the room beside a lone aspect-locked panel inside its track: a label may
# reach that far past the panel's edge before the labels pull in, so a
# panel with room around it keeps its rim at 0.8.
.polar_rim <- function(
  tsc,
  el,
  theta_map,
  panel_mm,
  rsc = NULL,
  rel = NULL,
  room = NULL,
  bbox = .POLAR_FULL_BOX
) {
  out <- list(rmax = .POLAR_RMAX, rlab = 0.92, drop = FALSE)
  if (is.null(panel_mm) || !all(is.finite(panel_mm))) {
    return(out)
  }
  half <- .polar_mm_per_unit(panel_mm, bbox)
  full <- identical(bbox, .POLAR_FULL_BOX)
  # (the radius labels' tallest half-height: the rim keeps the top one in;
  # a partial arc draws them along its start spoke instead)
  r_cap <- Inf
  if (
    full &&
      !is.null(rsc) &&
      !is.null(rel) &&
      !.is_blank(rel) &&
      length(rsc$breaks) &&
      .axis_shows_labels(rsc)
  ) {
    hr <- max(vapply(
      rsc$labels,
      function(l) .tick_label_box(l, rel, NA_real_)[["h"]],
      0
    ))
    if (half > 0 && (half - hr / 2) / half < out$rmax) {
      r_cap <- max((half - hr / 2) / half, 0)
    }
  }
  if (
    is.null(el) ||
      .is_blank(el) ||
      !length(tsc$breaks) ||
      !.axis_shows_labels(tsc)
  ) {
    out$rmax <- min(out$rmax, r_cap)
    return(out)
  }
  ok <- is.finite(tsc$breaks)
  ang <- theta_map(tsc$breaks[ok])
  boxes <- lapply(tsc$labels[ok], .tick_label_box, el = el, wrap_mm = NA_real_)
  w <- vapply(boxes, `[[`, 0, "w") / 2
  h <- vapply(boxes, `[[`, 0, "h") / 2
  if (!length(w)) {
    return(out)
  }
  cx <- abs(cos(ang))
  cy <- abs(sin(ang))
  # (the room past the panel's edge on the side each label faces)
  rm <- if (length(room) == 4L && all(is.finite(room))) room else rep(0, 4)
  rx <- ifelse(cos(ang) >= 0, rm[2], rm[1])
  ry <- ifelse(sin(ang) >= 0, rm[4], rm[3])
  # the furthest out (panel-native) each label's centre may sit and keep
  # inside the panel and the room beside it: the panel's edge on the side it
  # faces is `ex` / `ey` native units from the centre
  ex <- ifelse(cos(ang) >= 0, bbox$x[2], -bbox$x[1])
  ey <- ifelse(sin(ang) >= 0, bbox$y[2], -bbox$y[1])
  lim <- pmin(
    ifelse(cx > 1e-9, (ex * half + rx - w) / (half * cx), Inf),
    ifelse(cy > 1e-9, (ey * half + ry - h) / (half * cy), Inf)
  )
  if (all(lim >= out$rlab - 1e-9)) {
    out$rmax <- min(out$rmax, r_cap)
    return(out)
  }
  rlab <- min(out$rlab, lim)
  reach <- (w * cx + h * cy + .POLAR_LABEL_GAP_MM) / half
  rmax <- min(out$rmax, rlab - max(reach), r_cap)
  if (!is.finite(rmax) || rmax < .POLAR_MIN_RIM) {
    return(list(rmax = min(out$rmax, r_cap), rlab = out$rlab, drop = TRUE))
  }
  list(rmax = rmax, rlab = rlab, drop = FALSE)
}

# The rim radius of a polar panel with room for its angle labels
# (panel-native, the panel's half-width 1). A small panel's labels pull the
# rim in (`.polar_rim()`).
.POLAR_RMAX <- 0.8

# The native extent of a polar panel that sweeps a full turn.
.POLAR_FULL_BOX <- list(x = c(-1, 1), y = c(-1, 1))

# The arc a polar coord sweeps, `c(start, end)` in radians (clockwise from
# twelve o'clock for direction 1): a full turn from `start`, or from `start`
# to coord_radial()'s `end`. An `end` before `start` is reached by sweeping
# on past a full turn, as ggplot2 does: `start` moves back by whole turns.
# A reversed angle (`reverse = "theta"`) sweeps the same arc from its end
# back to its start, as ggplot2 4 reverses it: `c(end, start)`.
.polar_arc <- function(co) {
  start <- co@start
  end <- co@end %||% (start + 2 * pi)
  if (start > end) {
    start <- start - ((start - end) %/% (2 * pi) + 1) * 2 * pi
  }
  if (.polar_reversed(co, "theta")) c(end, start) else c(start, end)
}

# Does coord_radial(reverse =) reverse polar coord `co`'s angle ("theta")
# or its radius ("r")?
.polar_reversed <- function(co, what) {
  rev <- co@reverse
  length(rev) == 1L && rev %in% c(what, "thetar")
}

# Does a polar coord sweep less than a full turn? Then, as in ggplot2's
# coord_radial(), its panel is the box around the arc (`.polar_bbox()`) and
# its radius axis runs along its start spoke.
.polar_partial <- function(co) {
  abs(diff(.polar_arc(co))) < 1.999 * pi
}

# The panel's native extent around a polar coord's arc, as ggplot2's
# `polar_bbox()` crops a partial arc's panel: on a full turn the square
# [-1, 1]; else, on each side, to the edge (1) where the arc passes through
# that side's direction, or to the furthest the arc's ends reach out (their
# angle labels included, at radius 1) or, past the centre (the inner
# radius's ends, for a rim at `rmax`), a margin of `.POLAR_BOX_MARGIN`. A
# partial arc's box also takes in `reach` (native, `list(x = c(lo, hi), y =
# c(lo, hi))`): how far its radius labels reach along its start spoke
# (`.polar_r_reach()`), so they stay inside the panel.
.polar_bbox <- function(co, rmax = .POLAR_RMAX, reach = NULL) {
  if (!.polar_partial(co)) {
    return(.POLAR_FULL_BOX)
  }
  arc <- .polar_arc(co)
  dir <- co@direction
  # the math angles (counter-clockwise from three o'clock) of the arc's ends
  ends <- pi / 2 - dir * arc
  rin <- (co@rmin %||% 0) * rmax
  m <- .POLAR_BOX_MARGIN
  # the cardinal directions top, right, bottom, left; is each in the arc?
  card <- c(pi / 2, 0, -pi / 2, pi)
  off <- (dir * (pi / 2 - card) - min(arc)) %% (2 * pi)
  inside <- off <= abs(arc[2] - arc[1]) + 1e-9
  ends_reach <- c(
    max(sin(ends), max(rin * sin(ends)) + m),
    max(cos(ends), max(rin * cos(ends)) + m),
    min(sin(ends), min(rin * sin(ends)) - m),
    min(cos(ends), min(rin * cos(ends)) - m)
  )
  b <- ifelse(inside, c(1, 1, -1, -1), ends_reach)
  out <- list(x = c(b[4], b[2]), y = c(b[3], b[1]))
  if (!is.null(reach)) {
    out$x <- c(min(out$x[1], reach$x[1]), max(out$x[2], reach$x[2]))
    out$y <- c(min(out$y[1], reach$y[1]), max(out$y[2], reach$y[2]))
  }
  out
}

# How far past the centre (or the inner radius) a partial arc's panel
# reaches, in native units: ggplot2's 0.05 of the panel, whose rim radius is
# 0.4 of it.
.POLAR_BOX_MARGIN <- 0.1

# The mm one native unit of a polar panel `panel_mm` (w, h mm) with native
# extent `bbox` takes; NA when the panel's size is unknown.
.polar_mm_per_unit <- function(panel_mm, bbox = .POLAR_FULL_BOX) {
  if (is.null(panel_mm) || !all(is.finite(panel_mm))) {
    return(NA_real_)
  }
  min(panel_mm[1] / diff(bbox$x), panel_mm[2] / diff(bbox$y))
}

# The gap (mm) between a polar panel's rim and its pulled-in angle labels,
# and the smallest rim (of the panel's half-width) they may leave before
# they are left out.
.POLAR_LABEL_GAP_MM <- 0.5
.POLAR_MIN_RIM <- 0.4

# --- coord_trans (nonlinear display remap) ---------------------------------
# Unlike scale_*(transform=), which transforms the scale (breaks chosen in
# transformed space, data rescaled), coord_trans leaves the trained scale alone
# and warps only the final data->position mapping: gridlines/ticks relocate but
# their labels keep the original data values, and straight lines curve.

# Resolve a coord_trans axis argument to a forward transform function `f(x)`.
# Reuses the position-transform registry (`.TRANSFORMS`, compile-train.R); also
# accepts a `scales::transform_*()` object (its `$transform`). NULL -> identity.
.resolve_coord_trans <- function(t, arg) {
  .coord_trans_obj(t, arg)$transform
}

# The transform object (`transform` and `inverse`) behind a coord_trans axis
# argument, as `.resolve_coord_trans()` reads it.
.coord_trans_obj <- function(t, arg) {
  if (is.null(t)) {
    return(.TRANSFORMS$identity)
  }
  if (is.character(t)) {
    return(.TRANSFORMS[[t]] %||% .scales_trans(t, arg))
  }
  if (is.list(t) && is.function(t$transform)) {
    return(t)
  }
  cli::cli_abort(
    "{.arg {arg}} must be a transform name or a {.fn scales::transform_*} object."
  )
}

# The coord_trans() transform of position axis `aes` when it is nonlinear,
# else NULL. The axis pads its range in that transform's space, as ggplot2
# does, so a log axis over 1234 to 98765 pads to about 990 to 123000 rather
# than past zero.
.coord_pad_trans <- function(co, aes) {
  if (!identical(co@kind, "trans") || !aes %in% c("x", "y")) {
    return(NULL)
  }
  t <- if (identical(aes, "x")) co@xtrans else co@ytrans
  if (.is_linear_trans(t)) {
    return(NULL)
  }
  .coord_trans_obj(t, aes)
}

# Pad native range `dom` as `.expand_domain()` does, but in the space of the
# coord_trans() transform `pad_trans` (`.coord_pad_trans()`), and map the
# padded range back. An end the transform cannot map back (padding below
# zero on a sqrt axis) stays on the data. A range the transform cannot map
# at all pads as usual, and the coord reports it (`.trans_ctx()`).
.expand_domain_in <- function(dom, scalespec, pad_trans) {
  if (is.null(pad_trans)) {
    return(.expand_domain(dom, scalespec))
  }
  cdom <- suppressWarnings(pad_trans$transform(dom))
  if (!all(is.finite(cdom))) {
    return(.expand_domain(dom, scalespec))
  }
  out <- .break_range(.expand_domain(sort(cdom), scalespec), dom, pad_trans)
  if (dom[1] > dom[2]) rev(out) else out
}

# Is an axis transform linear (identity/reverse)? Linear axes need no polyline
# densification (a straight data segment stays straight); nonlinear ones curve.
.is_linear_trans <- function(t) {
  is.null(t) || (is.character(t) && t %in% c("identity", "reverse"))
}

# Per-panel coord_trans context: the forward maps and the warped native domain
# (which the panel viewport uses). `x_lin`/`y_lin` gate densification.
.trans_ctx <- function(co, x_sc, y_sc) {
  fx <- .resolve_coord_trans(co@xtrans, "x")
  fy <- .resolve_coord_trans(co@ytrans, "y")
  # An out-of-domain transform (e.g. log of a non-positive value) yields NaN with
  # a warning; suppress it here and report the real problem via the finite check.
  xdom <- suppressWarnings(fx(x_sc$domain))
  ydom <- suppressWarnings(fy(y_sc$domain))
  if (!all(is.finite(xdom))) {
    cli::cli_abort(c(
      "The x range is outside the {.fn coord_trans} x transform's domain.",
      i = "A log transform, for example, needs strictly positive values."
    ))
  }
  if (!all(is.finite(ydom))) {
    cli::cli_abort(c(
      "The y range is outside the {.fn coord_trans} y transform's domain.",
      i = "A log transform, for example, needs strictly positive values."
    ))
  }
  list(
    x_map = fx,
    y_map = fy,
    x_dom = xdom,
    y_dom = ydom,
    x_lin = .is_linear_trans(co@xtrans),
    y_lin = .is_linear_trans(co@ytrans)
  )
}

# A display copy of a trained scale with its break/domain positions warped by `f`
# but its labels kept — the panel background, gridlines, and axis drawers read
# this so ticks relocate while their text stays at the original data values.
# The minor breaks are placed in the scale's space and warped with the rest
# (a date axis's `date_minor_breaks` included), as ggplot2's `coord_trans()`
# transforms them; one the transform cannot map is dropped.
.warp_scale <- function(sc, f) {
  minor <- NULL
  if (!isTRUE(sc$discrete)) {
    minor <- suppressWarnings(f(sc$minor_breaks %||% .minor_breaks(sc$breaks)))
    minor <- minor[is.finite(minor)]
  }
  .scale_set(
    sc,
    domain = f(sc$domain),
    breaks = f(sc$breaks),
    minor_breaks = minor
  )
}

# Horizontal / vertical roles of an (x, y) pair under coord_flip: flip swaps the
# horizontal (bottom) and vertical (left) axes. The single source of truth for
# the swap, shared by the layout builder and the seam.
.hv_roles <- function(x, y, flip) {
  if (flip) list(h = y, v = x) else list(h = x, v = y)
}

#' Coordinate systems
#'
#' `coord_cartesian()` is the default Cartesian system; pass `xlim`/`ylim` to
#' **zoom** the view (out-of-range marks are clipped, not dropped --- unlike a
#' `scale_*(limits=)`, which removes the values outside them, as in ggplot2).
#' `coord_flip()` swaps the x and y axes, e.g. for horizontal bars.
#' `coord_fixed()` / `coord_equal()` lock the aspect ratio so one data unit on
#' the y axis occupies `ratio` times the physical length of one unit on x (the
#' panel shrinks to fit and is centred). Coordinate limits take precedence over
#' scale limits.
#'
#' @param plot A [PlotSpec].
#' @param xlim,ylim Length-2 view-window limits, or `NULL` to use the trained
#'   range.
#' @param ratio Aspect ratio for `coord_fixed()`: the device length of one y unit
#'   relative to one x unit (default `1`).
#' @param expand If `TRUE` (default), the axes keep their scales' padding
#'   past the data or the limits. If `FALSE`, they end exactly on them, even
#'   when a scale sets its own `expand =`, as in ggplot2: `xlim` and `ylim`
#'   are then the exact view, and a discrete axis runs from its first level
#'   to its last (or to the edges of bars wider than their band). A logical
#'   vector of length 4 (top, right, bottom, left, recycled) or a named one
#'   (`c(bottom = FALSE)`, other sides `TRUE`) picks the sides; they are the
#'   panel's sides, so under `coord_flip()` `top` is the end of the `x`
#'   axis.
#' @return The modified [PlotSpec].
#' @examples
#' vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_cartesian(xlim = c(2, 4))
#' vplot(mtcars) |>
#'   mark_bar(x = factor(cyl)) |>
#'   coord_cartesian(expand = c(bottom = FALSE))
#' vplot(mtcars) |> mark_bar(x = factor(cyl)) |> coord_flip()
#' vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_fixed()
#' @export
coord_cartesian <- function(plot, xlim = NULL, ylim = NULL, expand = TRUE) {
  .check_plot(plot)
  .check_continuous_limits(xlim, "xlim")
  .check_continuous_limits(ylim, "ylim")
  plot@coord <- CoordSpec(
    kind = "cartesian",
    xlim = xlim,
    ylim = ylim,
    expand_sides = .parse_coord_expand(expand)
  )
  plot
}

#' @rdname coord_cartesian
#' @export
coord_flip <- function(plot, xlim = NULL, ylim = NULL, expand = TRUE) {
  .check_plot(plot)
  .check_continuous_limits(xlim, "xlim")
  .check_continuous_limits(ylim, "ylim")
  plot@coord <- CoordSpec(
    kind = "flip",
    xlim = xlim,
    ylim = ylim,
    expand_sides = .parse_coord_expand(expand)
  )
  plot
}

#' @rdname coord_cartesian
#' @export
coord_fixed <- function(
  plot,
  ratio = 1,
  xlim = NULL,
  ylim = NULL,
  expand = TRUE
) {
  .check_plot(plot)
  .check_finite_scalar(ratio, "ratio", positive = TRUE)
  .check_continuous_limits(xlim, "xlim")
  .check_continuous_limits(ylim, "ylim")
  plot@coord <- CoordSpec(
    kind = "fixed",
    xlim = xlim,
    ylim = ylim,
    ratio = ratio,
    expand_sides = .parse_coord_expand(expand)
  )
  plot
}

#' @rdname coord_cartesian
#' @export
coord_equal <- function(
  plot,
  ratio = 1,
  xlim = NULL,
  ylim = NULL,
  expand = TRUE
) {
  coord_fixed(plot, ratio = ratio, xlim = xlim, ylim = ylim, expand = expand)
}

# The panel sides a Cartesian coord's `expand` pads, as ggplot2's
# `parse_coord_expand()` reads it: TRUE/FALSE (or 1/0) for every side, an
# unnamed vector recycled over top, right, bottom, left, or a vector named by
# side, the sides it leaves out padded. NULL when every side is padded, the
# default, so a spec that pads all four stays as it was.
.parse_coord_expand <- function(expand, call = rlang::caller_env()) {
  if (is.numeric(expand) && length(expand) && all(expand %in% c(0, 1))) {
    expand <- as.logical(expand)
  }
  if (!is.logical(expand) || !length(expand) || anyNA(expand)) {
    cli::cli_abort(
      "{.arg expand} must be {.code TRUE}, {.code FALSE} or a logical vector without missing values.",
      call = call
    )
  }
  sides <- c("top", "right", "bottom", "left")
  nm <- names(expand)
  if (is.null(nm)) {
    if (length(expand) > 4L) {
      cli::cli_abort(
        "{.arg expand} takes at most 4 values (top, right, bottom, left), not {length(expand)}.",
        call = call
      )
    }
    out <- rep_len(expand, 4L)
  } else {
    bad <- setdiff(nm, sides)
    if (length(bad)) {
      cli::cli_abort(
        c(
          "{.arg expand} names sides {.val {sides}}.",
          x = "Unknown side{?s}: {.val {bad}}."
        ),
        call = call
      )
    }
    out <- rep(TRUE, 4L)
    out[match(nm, sides)] <- unname(expand)
  }
  if (all(out)) NULL else out
}

# Whether the low and high ends of position axis `aes`'s domain keep their
# padding under the coord: the low end is drawn at the panel's left (x) or
# bottom (y), the high end at its right or top, and coord_flip() draws x
# up the side.
.coord_expand_ends <- function(co, aes) {
  e <- co@expand_sides
  if (
    is.null(e) || !co@kind %in% c("cartesian", "flip", "fixed", "trans", "sf")
  ) {
    return(c(TRUE, TRUE))
  }
  vertical <- xor(identical(aes, "y"), identical(co@kind, "flip"))
  unname(if (vertical) e[c(3L, 1L)] else e[c(4L, 2L)])
}

# Trained position scale `sc` of axis `aes` under a Cartesian, transformed
# or map coord's `expand = FALSE` (`.coord_expand_ends()`): an end that drops its padding
# ends on the data, or on the limits `lim`, as in ggplot2, which also drops a
# scale's own `expand` there. A continuous axis ends on its `bare` domain; a
# discrete one on its first and last level, the edges of the bars and tiles
# that reach past them (`.discrete_bar_extent()`), and position 0 when bars
# are measured along it (`include_zero`). Breaks past the new ends are
# dropped.
.coord_unexpand <- function(sc, spec, resolved, aes, lim, include_zero) {
  ends <- .coord_expand_ends(.coord_of(spec), aes)
  if (all(ends)) {
    return(sc)
  }
  dom <- sc$domain
  rev_dom <- dom[1] > dom[2]
  bare <- if (!isTRUE(sc$discrete)) {
    sc$bare
  } else if (length(sc$levels)) {
    ext <- .discrete_bar_extent(sc, resolved, aes)
    b <- range(c(if (include_zero) 0 else 1, length(sc$levels), ext))
    if (!is.null(lim)) {
      # an NA limit takes that end of the levels and bars, as ggplot2 fills
      # it from the trained range
      lim <- as.numeric(lim)
      lim[is.na(lim)] <- b[is.na(lim)]
      lim
    } else if (rev_dom) {
      rev(b)
    } else {
      b
    }
  }
  if (length(bare) != 2L || !all(is.finite(bare))) {
    return(sc)
  }
  new <- ifelse(ends, dom, bare)
  if (!isTRUE(new[1] != new[2])) {
    return(sc)
  }
  lo <- min(new)
  hi <- max(new)
  tol <- 1e-9 * (hi - lo)
  keep <- is.finite(sc$breaks) &
    sc$breaks >= lo - tol &
    sc$breaks <= hi + tol
  out <- .scale_set(sc, domain = new)
  if (!all(keep) && length(sc$labels) == length(sc$breaks)) {
    out <- .scale_set(out, breaks = sc$breaks[keep], labels = sc$labels[keep])
  }
  out
}

#' Polar coordinates
#'
#' `coord_polar()` projects the panel into polar space: one position aesthetic
#' becomes the angle and the other the radius. With `theta = "x"` (the default)
#' the x aesthetic maps to angle and y to radius — a categorical bar chart
#' becomes a wind-rose / coxcomb, a line becomes a radar/spider trace, a point
#' cloud is positioned by `(angle, radius)`. With `theta = "y"` a stacked bar
#' becomes a pie (see also the [mark_pie()] / [mark_donut()] shortcuts). The
#' panel is locked to a square. Lines, areas, and ribbons are interpolated into
#' smooth arcs.
#'
#' The angle and radius axes span exactly their data, without the usual
#' padding, as in ggplot2's `coord_polar()`: the radius runs from the centre
#' to the rim, and a continuous angle's two ends meet at the start angle,
#' where breaks at both ends share one label (`"1/4"`). A discrete angle
#' keeps half a band each side. A scale's own `expand =` is kept.
#'
#' Bars on the angle axis fill their whole band, so wedges meet without the
#' gaps ggplot2 draws; see [Differences from ggplot2](https://r-vellum.github.io/vellumplot/articles/ggplot2-differences.html).
#'
#' @param plot A [PlotSpec].
#' @param theta Which position aesthetic drives the angle: `"x"` (default) or
#'   `"y"`.
#' @param start Angular offset of the zero position, in radians (`0` places the
#'   first value at twelve o'clock).
#' @param direction Winding direction: `1` for clockwise (default), `-1` for
#'   counter-clockwise.
#' @return The modified [PlotSpec].
#' @seealso [mark_pie()], [mark_donut()]
#' @examples
#' vplot(mtcars) |> mark_bar(x = factor(cyl)) |> coord_polar(theta = "x")
#' @export
coord_polar <- function(plot, theta = "x", start = 0, direction = 1) {
  .check_plot(plot)
  theta <- rlang::arg_match0(theta, c("x", "y"))
  .check_finite_scalar(start, "start")
  if (length(direction) != 1L || !direction %in% c(1, -1)) {
    cli::cli_abort("{.arg direction} must be {.val 1} or {.val -1}.")
  }
  plot@coord <- CoordSpec(
    kind = "polar",
    theta = theta,
    start = as.double(start),
    direction = as.double(direction)
  )
  plot
}

#' @rdname coord_polar
#'
#' @description
#' `coord_radial()` is a fuller polar system (ggplot2 3.5's name): besides
#' `theta`/`start`/`direction` it takes `end` to sweep only a **partial arc**
#' (e.g. a half-circle gauge) and `inner_radius` to open a **donut hole**. With
#' `end = NULL` and `inner_radius = 0` it matches `coord_polar()`, except that
#' its axes keep their scales' usual padding, as ggplot2's `coord_radial()`
#' does: a discrete angle or radius reaches 0.6 of a band past its first and
#' last level. A pie (stacked bars in a single ring) ignores the angle's
#' padding, so it still closes the circle, and spans the whole radius, so it
#' fills the disc.
#'
#' @param end Arc end angle in radians; `NULL` (default) sweeps a full turn from
#'   `start`. Set it for a partial arc — e.g. `start = -pi/2, end = pi/2` for a
#'   semicircular gauge. As in ggplot2, the background and the radius
#'   gridlines then run over the arc only, the panel is cropped to the box
#'   around it, and the radius axis runs along the arc's start spoke, on the
#'   side away from the arc. An `end` before `start` sweeps on past a full
#'   turn to reach it.
#' @param inner_radius Radius of the central hole as a fraction of the outer
#'   radius (`0`–`1`); `0` (default) is a filled disc, `> 0` a donut/ring.
#' @param reverse What to reverse, as in ggplot2 4: `"none"` (default),
#'   `"theta"` (the angle runs from `end` back to `start`, counter-clockwise
#'   on a full circle), `"r"` (the radius's high end at the centre, or at
#'   the inner radius) or `"thetar"` (both). `coord_radial(direction = )` is
#'   deprecated, as in ggplot2 4: any given `direction`, `1` included,
#'   reverses the angle as `reverse = "theta"` does (with `reverse = "r"`,
#'   as `"thetar"`), which on a partial arc or with a `start` runs it back
#'   from the arc's end rather than mirroring the arc.
#' @param expand If `TRUE` (default), the angle and radius axes keep their
#'   scales' usual padding, as described above. If `FALSE`, they span exactly
#'   their data, as in ggplot2, even when a scale sets its own `expand =`:
#'   the radius runs from the centre to the rim and a continuous angle's ends
#'   meet. A discrete angle still keeps half a band each side, as under
#'   `coord_polar()`, so its first and last levels do not share an angle
#'   (ggplot2's `coord_radial(expand = FALSE)` puts them on one); see
#'   [Differences from ggplot2](https://r-vellum.github.io/vellumplot/articles/ggplot2-differences.html).
#' @examples
#' vplot(mtcars) |>
#'   mark_bar(x = factor(cyl)) |>
#'   coord_radial(theta = "x", inner_radius = 0.3)
#' @export
coord_radial <- function(
  plot,
  theta = "x",
  start = 0,
  end = NULL,
  direction = 1,
  inner_radius = 0,
  expand = TRUE,
  reverse = "none"
) {
  .check_plot(plot)
  theta <- rlang::arg_match0(theta, c("x", "y"))
  .check_finite_scalar(start, "start")
  if (!is.null(end)) {
    .check_finite_scalar(end, "end")
  }
  if (!missing(direction)) {
    if (length(direction) != 1L || !direction %in% c(1, -1)) {
      cli::cli_abort("{.arg direction} must be {.val 1} or {.val -1}.")
    }
    cli::cli_warn(
      c(
        paste(
          "The {.arg direction} argument of {.fn coord_radial} is deprecated",
          "as of ggplot2 4.0.0."
        ),
        i = "Please use the {.arg reverse} argument instead."
      ),
      .frequency = "regularly",
      .frequency_id = "vellumplot_coord_radial_direction"
    )
    # ggplot2 4 reads any given `direction`, 1 included, as a reversed
    # angle: a reversed radius stays reversed, and every other `reverse`
    # becomes "theta" ("thetar" too).
    reverse <- if (identical(reverse, "r")) "thetar" else "theta"
  }
  reverse <- rlang::arg_match0(reverse, .COORD_REVERSE)
  .check_inner_radius(inner_radius)
  if (!rlang::is_bool(expand)) {
    cli::cli_abort("{.arg expand} must be {.code TRUE} or {.code FALSE}.")
  }
  plot@coord <- CoordSpec(
    kind = "polar",
    theta = theta,
    start = as.double(start),
    end = if (is.null(end)) NULL else as.double(end),
    reverse = reverse,
    rmin = as.double(inner_radius),
    expand = expand,
    radial = TRUE
  )
  plot
}

#' Transformed coordinate system
#'
#' `coord_trans()` applies a nonlinear transform to the **display** of one or both
#' position axes, *after* the scale has trained. This differs from a
#' `scale_*(transform=)`: a scale transform rescales the data and picks its breaks in
#' the transformed space (so a log scale is labelled `1, 10, 100`), whereas
#' `coord_trans()` keeps the trained breaks at their original data values and only
#' warps *where* they are drawn — so the axis is still labelled with the raw
#' values, the gridlines bunch up, and straight lines curve. Use it to show data
#' on, say, a log display without relabelling the axis in powers of ten.
#'
#' The transform is separable per axis. Each of `x`/`y` is a transform name
#' (`"identity"`, `"log10"`, `"sqrt"`, or another name scales knows, such as
#' `"log2"`) or a `scales::transform_*()` object. It is
#' intended for continuous position axes; `"reverse"` is better expressed as
#' `scale_*(transform = "reverse")`.
#'
#' As in ggplot2, the scale's padding (`expand =`) is added in the transformed
#' space, so a log axis over 1234 to 98765 runs from about 990 to 123000
#' rather than past zero, and the breaks are picked over that padded range.
#'
#' @param plot A [PlotSpec].
#' @param x,y Display transform for that axis (default `"identity"`).
#' @param expand If `TRUE` (default), the axes keep their scales' padding.
#'   If `FALSE`, they end exactly on the data, as in ggplot2. A logical
#'   vector picks the sides, as in [coord_cartesian()].
#' @return The modified [PlotSpec].
#' @examples
#' vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_trans(y = "log10")
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg) |>
#'   coord_trans(y = "log10", expand = FALSE)
#' @export
coord_trans <- function(plot, x = "identity", y = "identity", expand = TRUE) {
  .check_plot(plot)
  expand_sides <- .parse_coord_expand(expand)
  # Fail fast on an unknown transform name (rather than at render time).
  .resolve_coord_trans(x, "x")
  .resolve_coord_trans(y, "y")
  # `reverse` is only a display flip; coord_trans warps by a forward map and has
  # nowhere to apply the flag, so it would be a silent no-op. Reject it and point
  # to the scale, which does support it.
  .reject_coord_reverse(x, "x")
  .reject_coord_reverse(y, "y")
  plot@coord <- CoordSpec(
    kind = "trans",
    xtrans = x,
    ytrans = y,
    expand_sides = expand_sides
  )
  plot
}

# Refuse a `reverse` transform (name or a transform object) for coord_trans.
.reject_coord_reverse <- function(t, arg) {
  is_rev <- (is.character(t) && identical(t, "reverse")) ||
    (is.list(t) && identical(t$name, "reverse"))
  if (is_rev) {
    scale_fn <- paste0("scale_", arg, "_continuous(transform = \"reverse\")")
    cli::cli_abort(c(
      "{.fn coord_trans} does not support a {.val reverse} {.arg {arg}} transform.",
      i = "It would be a silent no-op; reverse the axis with {.code {scale_fn}} instead."
    ))
  }
}

#' Map coordinate system
#'
#' `coord_sf()` is the coordinate system for [mark_sf()] maps. Before scale
#' training it reprojects every `sf` layer to a common CRS (via
#' `sf::st_transform()`), so the renderer only ever sees projected Cartesian
#' coordinates, and it locks the panel aspect ratio so the map is not stretched:
#' `1` for a projected CRS, and the equirectangular correction
#' `1/cos(mean_latitude)` for unprojected longitude/latitude data.
#'
#' `sf` is an optional dependency (in `Suggests`); `coord_sf()` errors with an
#' install hint if it is not available at render time.
#'
#' @param plot A [PlotSpec].
#' @param crs Target coordinate reference system to project all layers into
#'   (anything `sf::st_crs()` accepts, e.g. an EPSG code, `"OGC:CRS84"`, or a
#'   proj/WKT string). `NULL` (default) uses the CRS of the first `sf` layer. For
#'   guaranteed longitude/latitude order, use `"OGC:CRS84"` rather than
#'   `EPSG:4326`. For choropleths, prefer an equal-area CRS.
#' @param xlim,ylim Length-2 view-window limits in the target CRS, or `NULL`.
#' @param graticule Draw meridians and parallels behind the map. `FALSE`
#'   (default) draws none; `TRUE` picks round longitude/latitude breaks
#'   automatically; a list `list(lon = , lat = )` sets the breaks explicitly (in
#'   degrees). For a projected CRS the lines are reprojected and therefore curved;
#'   for unprojected longitude/latitude they are straight.
#' @param graticule_labels Label the graticule lines with their degree values
#'   (default `TRUE`); ignored when `graticule` is `FALSE`.
#' @param expand If `TRUE` (default), the map is padded past its extent, or
#'   past `xlim` and `ylim`. If `FALSE`, it ends exactly on them, as in
#'   ggplot2. A logical vector picks the sides, as in [coord_cartesian()].
#' @return The modified [PlotSpec].
#' @seealso [mark_sf()], [mark_scalebar()], [mark_compass()]
#' @examples
#' \dontrun{
#' nc <- sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
#' vplot(nc) |> mark_sf(fill = BIR74) |> coord_sf(crs = "OGC:CRS84")
#' vplot(nc) |> mark_sf(fill = BIR74) |> coord_sf(crs = 3857, graticule = TRUE)
#' }
#' @export
coord_sf <- function(
  plot,
  crs = NULL,
  xlim = NULL,
  ylim = NULL,
  graticule = FALSE,
  graticule_labels = TRUE,
  expand = TRUE
) {
  .check_plot(plot)
  .check_continuous_limits(xlim, "xlim")
  .check_continuous_limits(ylim, "ylim")
  expand_sides <- .parse_coord_expand(expand)
  grat <- if (isTRUE(graticule)) {
    list(labels = graticule_labels)
  } else if (is.list(graticule)) {
    utils::modifyList(list(labels = graticule_labels), graticule)
  } else {
    NULL
  }
  plot@coord <- CoordSpec(
    kind = "sf",
    crs = crs,
    xlim = xlim,
    ylim = ylim,
    graticule = grat,
    expand_sides = expand_sides
  )
  plot
}
