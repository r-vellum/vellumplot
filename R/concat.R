#' @include classes.R seam.R
NULL

# A composition of plots arranged on a grid. A sub-plot keeps its own scales and
# axes; the composition aligns their panels (a shared track grid) and, by default,
# collects identical legends into one. `plots` may hold nested `PlotComposition`s
# (a recursive view tree), so every node can carry its own annotation.
PlotComposition <- S7::new_class(
  "PlotComposition",
  package = "vellumplot",
  properties = list(
    plots = S7::class_list, # list<PlotSpec | PlotComposition>
    nrow = S7::new_property(S7::class_double, default = 1),
    ncol = S7::new_property(S7::class_double, default = 1),
    byrow = S7::new_property(S7::class_logical, default = TRUE),
    widths = S7::new_property(S7::class_any, default = NULL), # per-col panel weights
    heights = S7::new_property(S7::class_any, default = NULL), # per-row panel weights
    guides = S7::new_property(S7::class_character, default = "collect"), # collect|keep
    design = S7::new_property(S7::class_any, default = NULL), # list<area> | NULL
    labels = S7::new_property(S7::class_list, default = list()), # figure title/...
    tag = S7::new_property(S7::class_any, default = NULL), # auto-tag spec | NULL
    theme = S7::new_property(S7::class_any, default = NULL), # figure-level theme | NULL
    insets = S7::new_property(S7::class_list, default = list()), # list<inset spec>
    # per cell, its `free()` settings (side -> type) or NULL; empty when no
    # cell is freed
    free = S7::new_property(S7::class_list, default = list()),
    width = S7::new_property(S7::class_double, default = 6),
    height = S7::new_property(S7::class_double, default = 4),
    dpi = S7::new_property(S7::class_double, default = 96)
  )
)

# The cells of a composition from `dots`: plots, compositions and spacers,
# a freed cell (`free()`) replaced by its plot, its settings kept per cell
# in the `free` attribute (absent when no cell is freed), which
# `.concat_impl()` stores on the composition.
.collect_plots <- function(dots, call = rlang::caller_env()) {
  if (!length(dots)) {
    cli::cli_abort("Provide at least one plot to arrange.", call = call)
  }
  free <- vector("list", length(dots))
  for (i in seq_along(dots)) {
    p <- dots[[i]]
    if (S7::S7_inherits(p, FreeCell)) {
      free[i] <- list(.free_unwrap(p, i, call = call))
      dots[[i]] <- p <- p@plot
    }
    if (
      !S7::S7_inherits(p, PlotSpec) &&
        !S7::S7_inherits(p, PlotComposition) &&
        !S7::S7_inherits(p, Spacer)
    ) {
      cli::cli_abort(
        c(
          "Composition expects {.cls PlotSpec} or {.cls PlotComposition} objects.",
          "x" = "Argument {i} is {.obj_type_friendly {p}}."
        ),
        call = call
      )
    }
  }
  if (any(lengths(free) > 0L)) {
    attr(dots, "free") <- free
  }
  dots
}

#' Arrange plots side by side
#'
#' Compose several independent plots into one image. `hconcat()` lays them in a
#' row, `vconcat()` in a column, and `concat()` on a grid of `ncol`/`nrow` cells.
#' Each sub-plot keeps its own scales, axes, and legend (this is view
#' composition, not faceting).
#'
#' Sub-plot panels are **aligned** across the grid (a shared track grid lines up
#' panel edges even when axis labels differ), and identical legends are
#' **collected** into one shared legend by default (`guides = "collect"`). Pass
#' `PlotComposition`s in `...` to nest a sub-grid. Annotate the whole figure with
#' [compose_annotation()].
#'
#' Faceted plots align panel by panel when their panel grids line up: the
#' plots in a row of the grid have as many panel rows, and those in a column
#' as many panel columns. A faceted plot that does not lines its whole panel
#' area up with the panels beside it, as patchwork does. A plot whose
#' `design` area spans several rows or columns lines its panel up with those
#' of the rows and columns it spans. A polar, map or fixed-aspect plot, a
#' nested composition and a plot whose `design` area overlaps another are
#' laid out on their whole cell area instead, their aspect kept, while the
#' other plots stay aligned. An
#' [inset()] over a composition of several plots keeps their panels
#' aligned: it is drawn over the whole figure.
#'
#' @param ... [PlotSpec]s or `PlotComposition`s to arrange.
#' @param ncol,nrow Grid dimensions for `concat()` and `wrap_plots()`. With
#'   neither, the grid is patchwork's: three plots lie in one row, four in a
#'   2 x 2 grid, five or six in two rows of three, seven to nine in a 3 x 3
#'   grid.
#' @param byrow Fill the grid by row (default) or by column.
#' @param widths,heights Relative panel sizes per column / row (recycled numeric
#'   vector), or `NULL` for equal panels. `hconcat()` takes `widths` and
#'   `vconcat()` takes `heights`.
#' @param guides `"collect"` (default) to dedupe identical legends across
#'   sub-plots into one, or `"keep"` to leave each sub-plot's legend in place.
#'   The collected legend goes where the composition's theme puts it
#'   (`theme(comp, legend.position = )`: `"right"`, the default, `"left"`,
#'   `"top"`, `"bottom"` or `"none"`), as in patchwork; the sub-plots' own
#'   themes do not move it. A nested composition that collects passes its
#'   legend up to a parent that collects too, so the figure shows one legend;
#'   give the nested one `guides = "keep"` to keep its sub-plots' legends
#'   beside them. A nested [inset()] over one plot passes that plot's legend
#'   up the same way (the inset plot keeps its own).
#' @param design An explicit layout: a list of [area()]s (one per plot, in the
#'   order plots are passed) or a textual layout string (rows split by `\n`, `#`
#'   an empty cell). In a string, distinct letters bind to the plots in `...` in
#'   **alphabetical** order (the first letter to the first plot), so there must
#'   be exactly one letter per plot and every row must be the same width.
#'   Enables spanning; `NULL` (default) uses the regular `ncol`/`nrow` grid.
#' @param width,height Output size in inches (defaults scale with the grid).
#' @param dpi Output resolution in dots per inch. `NULL` (default) inherits the
#'   first sub-plot's resolution; overridable at render time via [render_plot()].
#' @return A `PlotComposition` (renders via [render_plot()] / [vellum::vl_render()]).
#' @examples
#' a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
#' b <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 10)
#' hconcat(a, b)
#' @export
concat <- function(
  ...,
  ncol = NULL,
  nrow = NULL,
  byrow = TRUE,
  widths = NULL,
  heights = NULL,
  guides = c("collect", "keep"),
  design = NULL,
  width = NULL,
  height = NULL,
  dpi = NULL
) {
  .concat_impl(
    .collect_plots(list(...)),
    ncol = ncol,
    nrow = nrow,
    byrow = byrow,
    widths = widths,
    heights = heights,
    guides = match.arg(guides),
    design = design,
    width = width,
    height = height,
    dpi = dpi
  )
}

# The body of `concat()`, shared with `hconcat()`, `vconcat()` and
# `wrap_plots()` so they pass their plots as a list rather than splice them
# into a `do.call()` (whose errors would name no function and print the plot
# objects). Errors name `call`, the user's function.
.concat_impl <- function(
  plots,
  ncol = NULL,
  nrow = NULL,
  byrow = TRUE,
  widths = NULL,
  heights = NULL,
  guides = "collect",
  design = NULL,
  width = NULL,
  height = NULL,
  dpi = NULL,
  call = rlang::caller_env()
) {
  if (!is.null(dpi)) {
    .check_dpi(dpi, call = call)
  }
  if (!is.null(width)) {
    .check_dim(width, "width", call = call)
  }
  if (!is.null(height)) {
    .check_dim(height, "height", call = call)
  }
  n <- length(plots)
  design <- .parse_design(design, n, call = call)
  if (!is.null(design)) {
    nrow <- max(vapply(design, function(a) a$b, numeric(1)))
    ncol <- max(vapply(design, function(a) a$r, numeric(1)))
  }
  # With neither given, patchwork's grid (ggplot2's `wrap_dims()`):
  # `grDevices::n2mfrow()`'s rows and columns swapped, so three plots lie in
  # one row, not 2 x 2, and five in two rows of three.
  if (is.null(ncol) && is.null(nrow)) {
    ncol <- grDevices::n2mfrow(n)[1]
  }
  if (is.null(ncol)) {
    ncol <- ceiling(n / nrow)
  }
  if (is.null(nrow)) {
    nrow <- ceiling(n / ncol)
  }
  ncol <- as.double(ncol)
  nrow <- as.double(nrow)
  .check_track_weights(widths, "widths", ncol, "column", call)
  .check_track_weights(heights, "heights", nrow, "row", call)
  # Inherit size / dpi from the first real sub-plot; a leading spacer must not
  # dictate the composition's cell size or resolution.
  ref <- .first_real_plot(plots)
  w0 <- .comp_unit_size(ref, "width")
  h0 <- .comp_unit_size(ref, "height")
  comp <- PlotComposition(
    plots = plots,
    free = attr(plots, "free") %||% list(),
    nrow = nrow,
    ncol = ncol,
    byrow = byrow,
    widths = if (!is.null(widths)) as.double(widths),
    heights = if (!is.null(heights)) as.double(heights),
    guides = guides,
    design = design,
    width = width %||% (ncol * w0),
    height = height %||% (nrow * h0),
    dpi = as.double(dpi %||% .comp_dpi(ref))
  )
  # the dimensions it takes from a first plot that left them at the default,
  # which a knitr chunk's figure size may set (`.knit_svg()`)
  ref_free <- if (is.null(ref)) {
    c(width = TRUE, height = TRUE)
  } else {
    .size_defaults(ref)
  }
  free <- c(
    width = is.null(width) && ref_free[["width"]],
    height = is.null(height) && ref_free[["height"]]
  )
  if (any(free)) {
    attr(comp, "vp_default_size") <- free
  }
  comp
}

# `widths` / `heights`: NULL, or positive finite weights, one per column / row
# or a single one for all. A string, NA, a negative or a surplus weight is
# an error rather than a nonsense layout.
.check_track_weights <- function(x, arg, n, what, call) {
  if (is.null(x)) {
    return(invisible())
  }
  if (
    !is.numeric(x) ||
      !length(x) ||
      anyNA(x) ||
      !all(is.finite(x)) ||
      any(x <= 0)
  ) {
    cli::cli_abort(
      "{.arg {arg}} must be positive numbers, not {.obj_type_friendly {x}}{if (is.numeric(x)) paste0(' (', paste(x, collapse = ', '), ')')}.",
      call = call
    )
  }
  if (!length(x) %in% c(1L, n)) {
    cli::cli_abort(
      c(
        "{.arg {arg}} must have one value or one per {what}.",
        i = "Got {length(x)} value{?s} for {n} {if (n == 1) what else paste0(what, 's')}."
      ),
      call = call
    )
  }
  invisible()
}

# The first non-Spacer sub-plot, used to inherit size / dpi. Falls back to the
# first element when every entry is a spacer.
.first_real_plot <- function(plots) {
  for (p in plots) {
    if (!S7::S7_inherits(p, Spacer)) {
      return(p)
    }
  }
  plots[[1]]
}

# A reserved-but-empty cell.
Spacer <- S7::new_class("Spacer", package = "vellumplot")

#' Reserve an empty cell in a composition
#'
#' Use inside [concat()] / [wrap_plots()] (or a `design`) to leave a gap.
#' @return A spacer placeholder.
#' @examples
#' a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
#' concat(a, plot_spacer(), a, plot_spacer(), ncol = 2)
#' @export
plot_spacer <- function() Spacer()

#' Define a layout area for `design =`
#'
#' An `area()` is a rectangular block of grid cells (1-based, inclusive) that a
#' sub-plot occupies. Pass a list of `area()`s (one per plot, in order) as
#' `concat(..., design = )` to place plots on an explicit, possibly spanning,
#' grid.
#'
#' @param t,l,b,r Top, left, bottom, right cell indices (1-based, inclusive).
#' @return An `area` spec.
#' @examples
#' a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
#' b <- vplot(mtcars) |> mark_point(x = hp, y = mpg)
#' concat(a, b, design = list(area(1, 1, 1, 2), area(2, 1, 2, 1)))
#' @export
area <- function(t, l, b = t, r = l) {
  # A cell index must be a single positive integer. Guard before coercion:
  # `as.numeric("a")` is a silent `NA`, so `NA > b` would abort with the opaque
  # "missing value where TRUE/FALSE needed" rather than a clear message.
  cell <- function(v, nm) {
    n <- suppressWarnings(as.numeric(v))
    if (length(n) != 1L || is.na(n) || n < 1 || n != round(n)) {
      cli::cli_abort(c(
        "{.arg {nm}} must be a single positive integer (a 1-based cell index).",
        i = "Got {.obj_type_friendly {v}}."
      ))
    }
    n
  }
  t <- cell(t, "t")
  l <- cell(l, "l")
  b <- cell(b, "b")
  r <- cell(r, "r")
  if (t > b || l > r) {
    cli::cli_abort(c(
      "An {.fn area} must have {.code t <= b} and {.code l <= r}.",
      i = "Got t={t}, l={l}, b={b}, r={r}."
    ))
  }
  list(t = t, l = l, b = b, r = r)
}

# Normalise `design` into a list of area()s (one per plot) or NULL.
# Accepts a list of area()s, or a textual layout (rows separated by newlines;
# each distinct letter is one plot in alphabetical order, "#" = empty).
.parse_design <- function(design, n, call = rlang::caller_env()) {
  if (is.null(design)) {
    return(NULL)
  }
  if (is.list(design)) {
    if (length(design) != n) {
      cli::cli_abort(
        c(
          "A {.arg design} list must have one {.fn area} per plot.",
          i = "Got {length(design)} area{?s} for {n} plot{?s}."
        ),
        call = call
      )
    }
    # Validate each element is a well-formed area (t/l/b/r), so a hand-built list
    # missing a field fails here rather than later as a cryptic `$b`/`$r` error.
    ok_area <- function(a) {
      is.list(a) &&
        all(c("t", "l", "b", "r") %in% names(a)) &&
        all(vapply(
          a[c("t", "l", "b", "r")],
          function(v) is.numeric(v) && length(v) == 1L && !is.na(v),
          logical(1)
        )) &&
        a$t <= a$b &&
        a$l <= a$r
    }
    if (!all(vapply(design, ok_area, logical(1)))) {
      cli::cli_abort(
        c(
          "Each element of a {.arg design} list must be an {.fn area}.",
          i = "Build them with {.fn area}, e.g. {.code area(1, 1, 2, 2)}."
        ),
        call = call
      )
    }
    return(design)
  }
  if (is.character(design)) {
    rows <- trimws(strsplit(trimws(design), "\n")[[1]])
    widths <- nchar(rows)
    if (length(unique(widths)) != 1L) {
      cli::cli_abort(
        c(
          "Each row of a {.arg design} layout string must be the same width.",
          i = "Got rows of differing widths: {.val {widths}}."
        ),
        call = call
      )
    }
    m <- do.call(rbind, lapply(rows, function(s) strsplit(s, "")[[1]]))
    # Distinct letters bind to the plots in `...` in alphabetical order; "#" is
    # an empty cell.
    letters_used <- sort(setdiff(unique(as.vector(m)), "#"))
    if (length(letters_used) != n) {
      cli::cli_abort(
        c(
          "A {.arg design} layout must name exactly one area per plot.",
          i = "Got {length(letters_used)} area{?s} ({.val {letters_used}}) for {n} plot{?s}.",
          i = "Plots fill the lettered areas in alphabetical order."
        ),
        call = call
      )
    }
    out <- lapply(letters_used, function(ch) {
      rc <- which(m == ch, arr.ind = TRUE)
      tt <- min(rc[, 1])
      bb <- max(rc[, 1])
      ll <- min(rc[, 2])
      rr <- max(rc[, 2])
      # A letter must tile a solid rectangle; an L-shaped or scattered region
      # would silently expand to a filled bounding box and overlap a neighbour.
      if (nrow(rc) != (bb - tt + 1L) * (rr - ll + 1L)) {
        cli::cli_abort(
          c(
            "Area {.val {ch}} in the {.arg design} layout must be a solid rectangle.",
            i = "Its cells don't fill their {bb - tt + 1L} x {rr - ll + 1L} bounding box."
          ),
          call = call
        )
      }
      area(tt, ll, bb, rr)
    })
    return(out)
  }
  cli::cli_abort(
    "{.arg design} must be a list of {.fn area}s or a layout string.",
    call = call
  )
}

#' Overlay a plot as an inset
#'
#' Place `plot` as an inset over `base`, positioned by fractional coordinates
#' (0–1) of the chosen reference box. Returns a 1-cell `PlotComposition` carrying
#' the inset (compose it further or render directly).
#'
#' @param base A [PlotSpec] or `PlotComposition` to draw underneath.
#' @param plot The [PlotSpec] to overlay.
#' @param left,bottom,right,top Inset position as fractions (0–1).
#' @param align_to Reference box the fractions are measured in, as in
#'   patchwork's `inset_element()`:
#'   * `"panel"` (default): the base plot's panel area. For a faceted plot this
#'     is the area spanned by all panels (from the first panel to the last,
#'     the strips and gaps between them included).
#'   * `"plot"`: the base plot without its title, subtitle, caption and tag,
#'     axes and legends included (inside the plot margin).
#'   * `"full"`: the whole `base` cell, plot margin included.
#'
#'   When `base` is a composition of several plots there is no single plot to
#'   align to, and every inset is placed in the whole figure (`"full"`).
#'
#'   When the result of `inset()` is a cell of a larger composition
#'   (`hconcat(a, inset(b, x))`), `b` aligns with its neighbours like any
#'   cell and the inset is drawn over it, so it never moves the alignment.
#'   The reference box is then read from the composition's grid: `"panel"`
#'   is `b`'s panel area, `"plot"` its cell area (its row and column of the
#'   grid) without the title, subtitle, caption and tag rows of its row,
#'   and `"full"` the whole cell area. A legend the composition collects
#'   from `b` leaves its cell, so it is no longer inside the box.
#' @param on_top Draw the inset above (`TRUE`) or below the base.
#' @param shadow Optional drop shadow cast by the inset, from
#'   [vellum::vl_shadow()] (e.g. `vl_shadow(dx = 2, dy = 3, blur = 6)`).
#' @details Up to vellumplot 0.21.1 every inset was placed in the whole base
#'   cell, whatever `align_to` said; pass `align_to = "full"` for that placement.
#'
#'   A plot with a locked aspect ratio (`coord_fixed()`, `coord_sf()`,
#'   `coord_polar()`, or `theme(aspect.ratio =)`) is fitted inside the inset
#'   box: the box shrinks in one direction to the plot's own shape, keeping
#'   the side nearest the edge it sits on (a box in the right half keeps its
#'   right edge, one in the top half its top edge), so its background and
#'   border hug the panel rather than framing empty bands.
#'
#'   Each inset has a scope, `"cell-<n>:inset-<j>"`, where `cell-<n>` is the
#'   composition's first cell (the base plot's, for an inset over one plot)
#'   and `<j>` counts the insets scoped to that cell, in the order the
#'   compositions are entered (in `inset(hconcat(inset(a, x), b), y)`, `y`
#'   is `inset-1` and `x` `inset-2`). Its viewport is named by the scope,
#'   `"cell-<n>-inset-<j>"` (`"cell-1-inset-1"` for an inset over one plot),
#'   so it can be found with [vellum::vl_node_names()] and stays unique when
#'   several cells carry insets.
#'
#'   An interactive inset's mark keys start with its scope,
#'   `"cell-<n>:inset-<j>:"`, so the keys stay unique too. Its marks also
#'   carry the unprefixed key as their cross-view `join`, as composition
#'   cells do. Its panels are named with the same scope
#'   (`"cell-2-inset-1-panel-1-1"`) and carry it as their `cell`
#'   (`"cell-2:inset-1"`), so a host can tell two insets' panels apart. A
#'   selection declared on the inset plot is registered on that scope in the
#'   composition's [interaction_model()].
#' @return A `PlotComposition`.
#' @examples
#' a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
#' b <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
#' inset(a, b, left = 0.5, bottom = 0.45, right = 1, top = 1)
#' @export
inset <- function(
  base,
  plot,
  left = 0.6,
  bottom = 0.6,
  right = 0.98,
  top = 0.98,
  align_to = c("panel", "plot", "full"),
  on_top = TRUE,
  shadow = NULL
) {
  align_to <- match.arg(align_to)
  # (an inset is placed on its own, so freeing it changes nothing)
  base <- .free_plot(base)
  plot <- .free_plot(plot)
  if (!S7::S7_inherits(plot, PlotSpec)) {
    cli::cli_abort("{.arg plot} (the inset) must be a {.cls PlotSpec}.")
  }
  # left/bottom/right/top are fractions of the anchor region; a value outside
  # [0, 1] or an inverted pair (left >= right, bottom >= top) yields a
  # negative-size or overflowing viewport that renders silently wrong.
  bounds <- c(left = left, bottom = bottom, right = right, top = top)
  if (
    !all(vapply(
      bounds,
      function(v) is.numeric(v) && length(v) == 1L && is.finite(v),
      logical(1)
    ))
  ) {
    cli::cli_abort(
      "Inset {.arg left}/{.arg bottom}/{.arg right}/{.arg top} must each be a single finite number."
    )
  }
  if (any(bounds < 0) || any(bounds > 1)) {
    cli::cli_abort(
      "Inset {.arg left}/{.arg bottom}/{.arg right}/{.arg top} must be fractions in {.val {c(0, 1)}}."
    )
  }
  if (left >= right || bottom >= top) {
    cli::cli_abort(c(
      "Inset bounds must satisfy {.code left < right} and {.code bottom < top}.",
      "x" = "Got left={left}, right={right}, bottom={bottom}, top={top}."
    ))
  }
  comp <- if (S7::S7_inherits(base, PlotComposition)) {
    base
  } else {
    concat(base, ncol = 1, nrow = 1)
  }
  comp@insets <- c(
    comp@insets,
    list(list(
      plot = plot,
      left = left,
      bottom = bottom,
      right = right,
      top = top,
      align_to = align_to,
      on_top = on_top,
      shadow = shadow
    ))
  )
  comp
}

# Page size of a sub-plot (PlotSpec or nested PlotComposition) for auto-sizing.
.comp_unit_size <- function(x, which) {
  if (S7::S7_inherits(x, PlotComposition)) {
    if (which == "width") x@width / x@ncol else x@height / x@nrow
  } else if (S7::S7_inherits(x, Spacer)) {
    if (which == "width") 6 else 4
  } else {
    S7::prop(x, which)
  }
}

# Resolution to inherit for a composition: the first sub-plot's dpi (a Spacer
# carries none, so fall back to the scene default).
.comp_dpi <- function(x) {
  if (S7::S7_inherits(x, PlotSpec) || S7::S7_inherits(x, PlotComposition)) {
    x@dpi
  } else {
    96
  }
}

#' @rdname concat
#' @param plots A list of [PlotSpec]s / `PlotComposition`s (for `wrap_plots()`).
#' @export
wrap_plots <- function(
  plots,
  ncol = NULL,
  nrow = NULL,
  byrow = TRUE,
  widths = NULL,
  heights = NULL,
  guides = c("collect", "keep"),
  design = NULL,
  width = NULL,
  height = NULL,
  dpi = NULL
) {
  # Strip names so a list element named like a `concat` parameter (e.g. `ncol`)
  # is a plot, not that argument.
  .concat_impl(
    .collect_plots(unname(plots)),
    ncol = ncol,
    nrow = nrow,
    byrow = byrow,
    widths = widths,
    heights = heights,
    guides = match.arg(guides),
    design = design,
    width = width,
    height = height,
    dpi = dpi
  )
}

#' @rdname concat
#' @export
hconcat <- function(
  ...,
  widths = NULL,
  guides = c("collect", "keep"),
  width = NULL,
  height = NULL,
  dpi = NULL
) {
  plots <- .concat_dots(list(...), "hconcat")
  .concat_impl(
    plots,
    ncol = length(plots),
    nrow = 1,
    widths = widths,
    guides = match.arg(guides),
    width = width,
    height = height,
    dpi = dpi
  )
}

#' @rdname concat
#' @export
vconcat <- function(
  ...,
  heights = NULL,
  guides = c("collect", "keep"),
  width = NULL,
  height = NULL,
  dpi = NULL
) {
  plots <- .concat_dots(list(...), "vconcat")
  .concat_impl(
    plots,
    ncol = 1,
    nrow = length(plots),
    heights = heights,
    guides = match.arg(guides),
    width = width,
    height = height,
    dpi = dpi
  )
}

# The plots passed in `...` to `hconcat()` / `vconcat()`. A named argument
# that is `concat()`'s but not the function's own (e.g. `heights =` to
# `hconcat()`) would slip through to `concat()` and still count towards the
# grid size, so `vconcat(a, b, heights = c(3, 1))` would make a three-row
# grid, and `hconcat(a, b, width = 8)` a three-column one. Reject those, and
# any non-plot, with a clear error.
.concat_dots <- function(dots, fn, call = rlang::caller_env()) {
  nm <- names(dots) %||% rep("", length(dots))
  bad <- nzchar(nm) & nm %in% names(formals(concat))
  if (any(bad)) {
    own <- setdiff(names(formals(fn)), "...")
    cli::cli_abort(
      c(
        "{.fn {fn}} does not take {.arg {nm[bad]}}.",
        i = "Its arguments are {.arg {own}}; use {.fn concat} for full control."
      ),
      call = call
    )
  }
  .collect_plots(unname(dots), call = call)
}

#' Annotate a composition
#'
#' Add figure-level text (a `title`, `subtitle`, `caption`) spanning the whole
#' composition, and/or auto-tag the sub-plots (`A`, `B`, `C`, …). Because every
#' `PlotComposition` carries its own annotation, this works at any nesting level
#' (unlike patchwork, where annotation is top-level only).
#'
#' @param plot A `PlotComposition` (from [concat()] / [hconcat()] / [vconcat()]).
#' @param title,subtitle,caption Figure-level text. `NULL` passed explicitly
#'   removes one set before, as in [labs()]; leave the argument out to keep
#'   it. An empty string `""` keeps no room either.
#' @param tag_levels Auto-tag style: `"A"`, `"a"`, `"1"`, `"i"`, or `"I"`.
#'   `NULL` passed explicitly removes tags set before; leave it out to keep
#'   them.
#' @param tag_prefix,tag_suffix Strings wrapped around each tag.
#' @param alt A text alternative (alt text) describing the whole figure for
#'   screen readers and other assistive technology, as [labs()] sets it on a
#'   plot. It replaces the summary vellumplot writes itself (see
#'   [plot_alt()]) and goes into the exported SVG's `<desc>` and the tagged
#'   PDF's Figure `Alt`. `NULL` passed explicitly removes one set before.
#' @details
#' Repeated `compose_annotation()` calls merge: each changes only the
#' arguments it is given. Up to vellumplot 0.31, a `NULL` kept the value set
#' before, so `compose_annotation(title = NULL)` left the title as it was.
#' @return The modified `PlotComposition`.
#' @seealso [theme()], which also accepts a composition to set the figure-level
#'   chrome (title bands, collected legend, panel spacing, tags).
#' @examples
#' a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
#' b <- vplot(mtcars) |> mark_point(x = hp, y = mpg)
#' hconcat(a, b) |> compose_annotation(title = "Fuel economy", tag_levels = "A")
#' hconcat(a, b) |>
#'   compose_annotation(alt = "Two scatter plots: mpg falls with weight and power.")
#' @export
compose_annotation <- function(
  plot,
  title = NULL,
  subtitle = NULL,
  caption = NULL,
  tag_levels = NULL,
  tag_prefix = "",
  tag_suffix = "",
  alt = NULL
) {
  if (!S7::S7_inherits(plot, PlotComposition)) {
    cli::cli_abort("{.arg plot} must be a {.cls PlotComposition}.")
  }
  if (!is.null(alt) && !rlang::is_string(alt)) {
    cli::cli_abort(
      "{.arg alt} must be a single string, not {.obj_type_friendly {alt}}."
    )
  }
  # Only the arguments actually passed change the composition: an explicit
  # NULL removes a value set before (`modifyList()` drops a NULL entry), as
  # `labs(title = NULL)` does on a plot, and an argument left out keeps it.
  passed <- names(match.call())[-1L]
  over <- list(title = title, subtitle = subtitle, caption = caption, alt = alt)
  over <- over[intersect(names(over), passed)]
  plot@labels <- utils::modifyList(plot@labels, over)
  if (!is.null(tag_levels)) {
    plot@tag <- list(
      levels = tag_levels,
      prefix = tag_prefix,
      suffix = tag_suffix
    )
  } else if ("tag_levels" %in% passed) {
    plot@tag <- NULL
  }
  plot
}

# Compile a composition to a vellum scene. `.draw_composition()`
# (R/compile-composition.R) shares one track grid across sub-plots so panel
# edges line up and legends collect; cells that cannot share their
# neighbours' tracks (aspect-locked, a nested composition, a design area
# overlapping another) and spacers take
# blocks of that grid. A plot with insets and nothing else
# (`.comp_alignable()`) is drawn as that plot (`.draw_inset_plot()`).
# --- composition cell ids ----------------------------------------------------
# Every leaf plot of a composition is a *cell*, numbered depth-first ("cell-1",
# "cell-2", ...; spacers and insets are not cells). The compiler prefixes each
# cell's viewport names with its id and records it in the panel `meta`
# (`cell`), so the panels stay unique across the figure and a host
# (vellumwidget) can tell which cell a panel belongs to -- e.g. to zoom the
# detail cell a `bind_scale()` names. The interaction model tags
# binds/selections with the same ids. The ids, an inset's and a nested
# composition's come from one scope value, worked out from the top-level
# composition (`.comp_scope()`, R/scope.R) and passed down as an argument.

# `ctx` is the compile context (`.compile_ctx()`, R/context.R), bound for the
# compile and dropped with it; its collector gathers every row the cells and
# the figure give up into one warning, raised last, once the binding
# is put back.
.compile_composition <- function(
  comp,
  ctx = .compile_ctx(overrun = .ctx_overrun())
) {
  old_ctx <- .ctx_bind(ctx)
  on.exit(.ctx_bind(old_ctx), add = TRUE)
  ok <- FALSE
  on.exit(.overrun_flush(ctx$overrun, ok), add = TRUE)
  # every cell's, inset's and nested composition's scope, with the condition
  # tags two cells or insets share
  scope <- .comp_scope(comp)
  scene <- vellum::vl_scene(
    width = comp@width,
    height = comp@height,
    dpi = comp@dpi,
    # The page takes the figure theme's plot.background (white by default;
    # the first themed sub-plot's or a brand's page colour).
    bg = .scene_bg(.resolve_theme(.comp_figure_theme(comp))),
    # Accessibility: the figure title (if any) names the composition and the
    # generated summary describes it. Additive; see R/alt.R.
    title = .alt_name(comp@labels),
    desc = .alt_desc_safe(comp)
  )
  if (.comp_alignable(comp)) {
    scene <- vellum::vl_push(scene, vellum::vl_viewport())
    scene <- .draw_composition(
      scene,
      comp,
      page = c(comp@width, comp@height),
      scope = scope,
      ctx = ctx
    )
    scene <- vellum::vl_pop(scene)
  } else {
    # A plot with insets fills the page, so an inset's box has a known size
    # there (a fixed-aspect inset fits to it).
    scene <- .draw_inset_plot(
      scene,
      comp,
      box_mm = c(comp@width, comp@height) * 25.4,
      scopes = scope$insets,
      ctx = ctx,
      plot_scope = scope$plots[[1]]
    )
  }
  # Provenance accumulates across every sub-plot's marks; carry it out (DESIGN §4).
  attr(scene, "vellumplot_provenance") <- .provenance_snapshot(ctx)
  # each cell's trained-scale summary, for the grammar lint rules
  attr(scene, "vellumplot_lint_cells") <- .lint_cells(ctx)
  ok <- TRUE
  scene
}

# Is the plot of build `b`, laid out on a box `page` (inches) as a cell or
# block of a composition (its plan before drops, `.plan_solve(provisional =
# TRUE)`, with the guides `collected` left out and the plot margin
# `margin`), still too short in the direction drop `kind` (a `.DROP_TABLE`
# kind) frees once it gave up its own kinds before `kind`
# (`.solve_drops()`'s arithmetic over its track model)? So a composition
# gives up a row of its own (a figure band, its collected legend, its
# aligned cells' axis rows) for such a cell only when the cell cannot spare
# enough itself.
.plot_cell_short <- function(b, page, kind, collected = NULL, margin = NULL) {
  before <- names(.DROP_TABLE)[seq_len(match(kind, names(.DROP_TABLE)) - 1L)]
  # (short in the direction `kind` frees)
  ext <- if (.DROP_TABLE[[kind]]$dir == "row") "h" else "w"
  plan <- .plan_solve(
    b,
    page = page,
    collected = collected,
    margin = margin,
    provisional = TRUE
  )
  # (an aspect-locked cell keeps its shape whatever width the collected
  # legend leaves it, so it does not ask for the legend to go; its own
  # drops are judged by their gain)
  if (kind %in% c("legend_cols", "legend_rows") && isTRUE(plan$lay$respect)) {
    return(FALSE)
  }
  pm <- rep_len(plan$rt[["plot.margin"]] %||% 0, 4L)
  room <- page * 25.4 - c(pm[2] + pm[4], pm[1] + pm[3])
  room <- c(w = room[1], h = room[2])
  # (the cell's solve keeps long labels on one line before it drops)
  if (.any_wrap(plan$lay$xwrap_mm) || .any_wrap(plan$lay$x2wrap_mm)) {
    if (.panel_short(.panel_extent(plan$tracks, room)[["h"]])) {
      plan <- .plan_solve(
        b,
        page = page,
        collected = collected,
        margin = margin,
        provisional = TRUE,
        wrap_x = FALSE
      )
    }
  }
  st <- list(
    spec = plan$spec,
    built = plan$built,
    rt = plan$rt,
    guides = plan$guides,
    dropped_tracks = plan$dropped_tracks
  )
  steps <- Filter(
    function(s) s$kind %in% before,
    .plot_drop_steps(st, plan$flip, plan$polar)
  )
  tk <- plan$tracks
  for (s in .solve_drops(
    tk,
    room,
    steps,
    c(col = "panel-col", row = "panel-row")
  )) {
    tk$mm[s$select(tk)] <- 0
  }
  .panel_short(.panel_extent(tk, room)[[ext]])
}

# Which of a composition's insets are aligned to its base plot's panel or
# plot area and drawn by `.draw_plot()` inside the plot's own layout grid?
# That needs a single base plot; the rest are placed in the whole figure.
.comp_insets_in_plot <- function(comp) {
  single <- is.null(comp@design) &&
    length(comp@plots) == 1L &&
    S7::S7_inherits(comp@plots[[1]], PlotSpec)
  vapply(
    comp@insets,
    function(ins) single && !identical(ins$align_to %||% "full", "full"),
    logical(1)
  )
}

# --- placement: what a parent composition decided for a child ---------------
# A parent composition decides things about its children before it draws them:
# which legends it took into its collected legend, whether a nested
# composition gave its own collected legend up, and which outer margins sit
# next to one of its figure bands. That decision is the child's *placement*,
# passed to the child's draw call as an argument, not carried as attributes
# on the child spec. A composition's is a list (`.comp_place()`):
#
# * `up`: its parent collected its legend; it draws no legend band of
#   its own, its cells still leaving the collected guides out.
# * `block`: it is drawn as a block of an aligned parent, which builds its
#   date-fitted cells again for the block (`.comp_nested_refit()`), so
#   collecting its legend does not.
# * `plans`: an aligned one's plans and pooled guides (`.comp_plans()`), made
#   when its legend was collected, for `.draw_composition()` to draw from.
# * `trim`: the sides (`top`, `bottom`, `left`, `right`, logical) next to a
#   parent figure band, where it drops its own outer margin.
# * `trim_room`: the room (mm, named by side) past a trimmed side that its
#   cells' end tick labels may overhang into.
.comp_place <- function(
  up = FALSE,
  plans = NULL,
  trim = NULL,
  block = FALSE
) {
  list(up = up, plans = plans, trim = trim, block = block)
}

# The box (inches) each cell of composition `comp` lays itself out on for
# its date-break fit (`.fit_page()`) when the composition is drawn into
# `box_mm` (mm): its share (`.comp_cell_boxes()`) of what the figure's
# title bands and the collected legend `guides` (none by default) leave
# (`.comp_fit_bands()`, the trim of placement `place`), its margin and the
# spacing between cells, with its own plot margin added back. Its own
# tracks are measured by the fit itself. A neighbour's wider axis tracks,
# which the merge gives an aligned cell too, are not known before the grid
# exists, so the fit leaves them out. NULL entries when `box_mm` is
# unknown.
.comp_fit_pages <- function(
  comp,
  box_mm,
  rt0,
  guides = list(),
  place = .comp_place()
) {
  if (is.null(box_mm) || !all(is.finite(box_mm))) {
    return(vector("list", length(comp@plots)))
  }
  # (a composition drawn on a page of its own size is drawn on whole
  # pixels, `.px_page()`, and so is the box its cells share)
  own <- c(comp@width, comp@height)
  if (isTRUE(all.equal(unname(box_mm), own * 25.4))) {
    box_mm <- .px_page(own, comp@dpi) * 25.4
  }
  side <- .fig_legend_side(rt0)
  m <- .comp_apply_band_trim(
    rep_len(rt0[["plot.margin"]] %||% 0, 4L),
    place$trim
  )
  bands <- .comp_fit_bands(comp, guides, side, rt0, m, box_mm)
  mm <- function(rows) {
    sum(vapply(rows, function(u) vellum::vl_convert(u, "mm"), numeric(1)))
  }
  b <- box_mm - c(0, mm(c(bands$top, bands$bottom)))
  if (length(guides) && side %in% c("left", "right")) {
    # (packed as the collected legend is, in a direction of its own, into
    # the cells' rows: the content height less the bands and the legend's
    # margins)
    lm <- .legend_metrics(rt0)$margin
    rows <- c(bands$top, bands$bottom)
    avail_h <- box_mm[2] -
      m[1] -
      m[3] -
      mm(rows[names(rows) != "margin"]) -
      lm[1] -
      lm[3]
    pack <- .legend_pack(
      guides,
      rt0,
      "vertical",
      avail_h,
      collected = TRUE,
      across = .fig_legend_across(
        box_mm[1] - m[2] - m[4],
        box_mm[2] - m[1] - m[3]
      )[["side"]]
    )
    b[1] <- b[1] - pack$width - .comp_fit_leg_gap(comp, side, rt0)
  }
  # The aligned grid keeps the figure's plot margin around the cells,
  # where the bands have not taken it (a band's margin row is already off
  # `b`), and the panel spacing between them, and draws each cell without
  # its own plot margin. So each cell's share is taken of what is left
  # inside them, and its own plot margin is added back, as the fit lays
  # the cell out with it: the panel the cell is fitted to is then as wide
  # as the grid gives it, before a neighbour's wider tracks.
  if (!is.null(bands$top$margin)) {
    m[1] <- 0
  }
  if (!is.null(bands$bottom$margin)) {
    m[3] <- 0
  }
  gap <- rt0[["panel.spacing"]] %||% 5
  inner <- b -
    c(
      m[2] + m[4] + (comp@ncol - 1L) * gap,
      m[1] + m[3] + (comp@nrow - 1L) * gap
    )
  boxes <- .comp_cell_boxes(comp, pmax(inner, 0), rt0)
  lapply(seq_along(boxes), function(i) {
    p <- comp@plots[[i]]
    if (is.null(boxes[[i]]) || !S7::S7_inherits(p, PlotSpec)) {
      return(boxes[[i]])
    }
    a <- .comp_cell_area(comp, i)
    # (a cell spanning tracks spans the spacing between them too)
    span <- c(a$cs - 1L, a$rs - 1L) * gap
    pm <- rep_len(.resolve_theme(.theme_of(p))[["plot.margin"]] %||% 0, 4L)
    boxes[[i]] + (span + c(pm[2] + pm[4], pm[1] + pm[3])) / 25.4
  })
}

# The box (inches) each aligned cell of composition `comp` lays itself out
# on for its date-break fit, read from the aligned grid of its `plans`
# (with the collected legend `figguides`) on the box `box_mm` (mm) inside
# the figure's margin, trimmed as placement `place` says: its own fixed
# tracks and plot margin, plus the mm the grid gives its panel tracks.
# The grid shares the panel tracks out by `widths` / `heights` once every
# cell's axis tracks are taken (the merge giving each cell its row's and
# column's widest), so a cell beside one with a wide axis gets less panel
# than its share of the whole box would leave it. A provisional grid:
# before the solve wraps, spaces and drops. The mm of the panel each
# cell's fit measures (w / h per cell: the heaviest panel's share of its
# panel area, with the panel area over that share per side as attribute
# `count`, and `weighted` TRUE where the panels' weights differ) are its
# attribute `panel`. NULL entries for the cells that are not aligned, and
# all of them when the grid leaves no room.
.comp_grid_fit_pages <- function(comp, plans, rt0, figguides, box_mm, place) {
  out <- vector("list", length(plans))
  own <- c(comp@width, comp@height)
  if (isTRUE(all.equal(unname(box_mm), own * 25.4))) {
    box_mm <- .px_page(own, comp@dpi) * 25.4
  }
  m <- .comp_apply_band_trim(
    rep_len(rt0[["plot.margin"]] %||% 0, 4L),
    place$trim
  )
  glo <- .composition_grid(
    plans,
    comp,
    rt0,
    figguides,
    box_mm[2] - m[1] - m[3],
    box_mm[1] - m[2] - m[4]
  )
  one <- .comp_null_mm(glo, m, box_mm / 25.4)
  if (!all(is.finite(one)) || any(one <= 0)) {
    return(out)
  }
  panels <- vector("list", length(plans))
  grid_mm <- .comp_grid_mm(glo, one)
  for (i in seq_along(plans)) {
    pl <- plans[[i]]
    if (.comp_block(pl) || is.null(pl$lay)) {
      next
    }
    panel <- unname(.comp_cell_panel_mm(glo, i, grid_mm, "panels"))
    fixed <- function(u) {
      p <- .unit_parts(u)
      sum(p$mm[p$weight == 0], na.rm = TRUE)
    }
    pm <- rep_len(pl$rt[["plot.margin"]] %||% 0, 4L)
    out[[i]] <- (panel +
      c(fixed(pl$lay$widths), fixed(.lay_heights(pl$lay))) +
      c(pm[2] + pm[4], pm[1] + pm[3])) /
      25.4
    # (the panel the fit measures, the heaviest along each side, takes its
    # weight's share of the region's panel mm: an equal share each, unless
    # `facet_grid(space = "free")` weighs them by their ranges)
    share <- c(
      .lay_panel_share(pl$lay$widths, pl$lay$panel_col),
      .lay_panel_share(.lay_heights(pl$lay), pl$lay$panel_row)
    )
    n <- c(length(unique(pl$lay$panel_col)), length(unique(pl$lay$panel_row)))
    panels[[i]] <- structure(
      panel * share,
      count = 1 / share,
      weighted = any(abs(share * n - 1) > 1e-6)
    )
  }
  attr(out, "panel") <- panels
  out
}

# The share of its panels' room the heaviest panel track among `tracks`
# (track indices into the units `units`) takes: its null weight over all
# of theirs, 1 / n for n tracks of equal weight.
.lay_panel_share <- function(units, tracks) {
  w <- .unit_parts(units[unique(tracks)])$weight
  if (!length(w) || !all(is.finite(w)) || sum(w) <= 0) {
    return(1)
  }
  max(w) / sum(w)
}

# The rows a composition's figure bands take for the date-break fit of its
# cells (`.comp_fit_pages()`), measured on the box `box_mm` (mm, w / h)
# inside the figure's margin `m` (t, r, b, l mm): `top` (a margin row, the
# title and subtitle bands, a top collected legend of `guides` and its
# gap) and `bottom` (a bottom legend's gap and the legend, the caption
# band, a margin row), each a named list of track units, a row left out
# when the composition has none and a margin row only on a side with a
# band. An estimate made before the grid exists: the bands wrap to the
# content width.
.comp_fit_bands <- function(comp, guides, side, rt0, m, box_mm) {
  has <- function(x) !is.null(x) && !identical(x, "")
  lab <- comp@labels
  gap <- vellum::vl_unit(rt0[["panel.spacing"]] %||% 5, "mm")
  leg <- length(guides) > 0L
  inner_w <- max(box_mm[1] - m[2] - m[4], 0)
  band <- function(label, kind) {
    if (has(label)) .track_h_band(.band_el(rt0, kind), label, inner_w)
  }
  pack <- if (leg && side %in% c("top", "bottom")) {
    across <- .fig_legend_across(inner_w, box_mm[2] - m[1] - m[3])
    .legend_pack(
      guides,
      rt0,
      "horizontal",
      inner_w,
      collected = TRUE,
      across = across[["row"]]
    )
  }
  leg_h <- if (!is.null(pack)) vellum::vl_unit(pack$height, "mm")
  top <- has(lab$title) || has(lab$subtitle) || (leg && side == "top")
  bottom <- has(lab$caption) || (leg && side == "bottom")
  out <- list(
    top = list(
      margin = if (top) vellum::vl_unit(m[1], "mm"),
      title = band(lab$title, "title"),
      subtitle = band(lab$subtitle, "subtitle"),
      legend = if (leg && side == "top") leg_h,
      legend_gap = if (leg && side == "top") gap
    ),
    bottom = list(
      legend_gap = if (leg && side == "bottom") gap,
      legend = if (leg && side == "bottom") leg_h,
      caption = band(lab$caption, "caption"),
      margin = if (bottom) vellum::vl_unit(m[3], "mm")
    )
  )
  lapply(out, function(x) Filter(Negate(is.null), x))
}

# The gap (mm) the date-break fit of a composition's cells
# (`.comp_fit_pages()`) leaves between them and a collected legend on
# `side` ("left" / "right"): `panel.spacing` less the least plot margin
# the cells next to the legend have on that side (a nested composition's
# outer margin).
.comp_fit_leg_gap <- function(comp, side, rt0) {
  gap <- rt0[["panel.spacing"]] %||% 5
  k <- if (side == "left") 4L else 2L
  kept <- numeric()
  for (i in seq_along(comp@plots)) {
    a <- .comp_cell_area(comp, i)
    at_edge <- if (side == "left") a$c == 1L else a$c + a$cs - 1L == comp@ncol
    p <- comp@plots[[i]]
    if (!at_edge) {
      next
    }
    if (S7::S7_inherits(p, PlotComposition)) {
      theme <- .comp_figure_theme(p)
    } else if (S7::S7_inherits(p, PlotSpec)) {
      theme <- .theme_of(p)
    } else {
      next
    }
    m <- rep_len(.resolve_theme(theme)[["plot.margin"]] %||% 0, 4L)
    kept <- c(kept, m[[k]])
  }
  gap - if (length(kept)) min(kept) else 0
}

# Build `build` of plot `p` (in scope `scope`, compile context `ctx`, for
# box `page`) again on the date-break fit terms `fit` (`.plot_ctx()`: the
# box less the figure's bands and collected legend, and the guides
# collected from it), when its fit read its terms (`.axis_fit_panel_mm()`)
# and they changed; else `build` as it is. So only a cell with fitted date
# breaks pays the second build, which repeats none of the first's warnings
# and messages (`.comp_rebuild_quietly()`).
.comp_refit <- function(build, p, scope, ctx, page, fit, seen = NULL) {
  if (is.null(build) || !isTRUE(build$ctx$fit_read$yes)) {
    return(build)
  }
  fit$collected <- .fit_keys(fit$collected)
  old <- build$ctx$layout$fit
  same_page <- isTRUE(all.equal(unname(old$page), unname(fit$page))) &&
    isTRUE(all.equal(
      unname(old$shift %||% c(0, 0)),
      unname(fit$shift %||% c(0, 0))
    ))
  # (the first build left out the guides pooled before it: those it does
  # not draw itself change nothing)
  same_keys <- identical(
    .fit_keys(intersect(old$collected, .build_guide_keys(build))),
    fit$collected
  )
  if (same_page && same_keys) {
    return(build)
  }
  .comp_rebuild_quietly(
    .plan_build(p, scope %||% .scope_root(), ctx, page = page, fit = fit),
    seen
  )
}

# Below this panel size (mm) a cell is fitted again on its new box
# itself, not with a shift from the first (`.comp_fit_terms()`).
.FIT_SHIFT_MIN_MM <- 6

# The fit terms (`.plot_ctx()`) build `build`, whose date breaks were
# fitted on one box, is built again on for the box `page` (inches), with
# the guides `keys` collected from it; NULL when it picks the same breaks
# there and keeps its build. Each fitted axis picks its breaks again with
# every panel length longer by the difference of the two boxes
# (`.fit_record()`), its panel layouts already measured on the first box
# (`.ctx_fit_panel()`), which costs far less than building the cell
# again; a difference under half a millimetre keeps the build without
# asking. `panel` (mm, w / h) is one panel the box `page` gives, when
# known: where it or the first box's is very small, the cell is built
# again on `page` without asking. The difference is per panel: a cell
# with several panels along a side shares the difference of the two boxes
# out between them by their weights, so the panel its fit measures takes
# its own part (one over attribute `count` of `panel`), not all of it.
# Where the breaks change, the cell is built again on the first box with
# that difference as its fit shift, so its
# fit finds the panel layouts the question measured. A build without a
# record, or whose collected guides change (the room its legend takes
# changes too), is built again on `page` itself.
.comp_fit_terms <- function(build, page, keys, panel = NULL) {
  old <- build$ctx$layout$fit
  picks <- build$ctx$fit_read$picks
  anew <- list(page = page, collected = keys)
  if (!length(picks) || !.known_page(old$page) || !.known_page(page)) {
    return(anew)
  }
  same_keys <- identical(
    .fit_keys(intersect(old$collected, .build_guide_keys(build))),
    .fit_keys(keys)
  )
  if (!same_keys) {
    return(anew)
  }
  shift <- old$shift %||% c(0, 0)
  n <- attr(panel, "count") %||% c(1L, 1L)
  d <- (unname(page) - unname(old$page)) * 25.4 / n - shift
  prev <- .ctx_bind(build$ctx)
  on.exit(.ctx_bind(prev), add = TRUE)
  # (panels of unequal weights, which the composition does not ask again
  # after its solve (`.comp_refit_panel_one()`), take on a fitted side the
  # difference between the grid's panel and the one the fit measured: the
  # boxes' difference misses how the fixed tracks beside the panels,
  # end-label spacers among them, differ between the cell laid out alone
  # and on the grid)
  if (isTRUE(attr(panel, "weighted"))) {
    for (p in picks) {
      if (is.function(p$panel) && !is.null(p$side)) {
        d[[p$side]] <- unname(panel)[[p$side]] - p$panel()
      }
    }
  }
  if (all(abs(d) < 0.5)) {
    return(NULL)
  }
  # (a panel under `.FIT_SHIFT_MIN_MM` on either box: the fit's layout of
  # one that small leaves tracks out, which a shift would count again)
  if (!is.null(panel) && any(pmin(panel, panel - d) < .FIT_SHIFT_MIN_MM)) {
    return(anew)
  }
  for (p in picks) {
    again <- p$again(d)
    if (
      !identical(as.numeric(again$breaks), as.numeric(p$breaks)) ||
        !identical(as.character(again$labels), as.character(p$labels))
    ) {
      return(list(page = old$page, collected = keys, shift = shift + d))
    }
  }
  NULL
}

# The value of `expr`, a cell built again for other fit terms
# (`.comp_refit()`), without the warnings and messages its build raises:
# the first build of the same data and layers raised them already. With
# `seen`, the messages the first build raised (`.comp_conditions_seen()`),
# only those go quiet: a build after the solve, whose new breaks can raise
# a warning of their own, lets that one through.
.comp_rebuild_quietly <- function(expr, seen = NULL) {
  quiet <- function(cnd) is.null(seen) || conditionMessage(cnd) %in% seen
  withCallingHandlers(
    expr,
    warning = function(w) if (quiet(w)) invokeRestart("muffleWarning"),
    message = function(m) if (quiet(m)) invokeRestart("muffleMessage")
  )
}

# Guide keys `keys` as the date-break fit terms hold them: sorted and
# unique, NULL for none.
.fit_keys <- function(keys) {
  keys <- sort(unique(as.character(keys)))
  if (length(keys)) keys
}

# The keys of the guides build `build` draws outside its panels.
.build_guide_keys <- function(build) {
  vapply(.build_outside_guides(build), .guide_key, "")
}

# The fit terms (`.plot_ctx()`) cell `i` of composition `comp` is first
# built on, before its own legends are known: the guides `so_far` the cells
# before it gave up (which its own most likely join) left out of its fit,
# and its box `fit_page` (`.comp_fit_pages()`, bands only), less those
# guides' room when the composition places its legend itself (`room`).
# Where its own legends join that pool, the second build
# (`.comp_refit()`) finds nothing changed and keeps the first.
.comp_fit_guess <- function(
  comp,
  box_mm,
  rt0,
  so_far,
  place,
  fit_page,
  i,
  room = TRUE
) {
  # (a cell that cannot draw a date or time axis has no breaks to fit)
  if (!length(so_far) || !.may_time_axis(comp@plots[[i]])) {
    return(list(page = fit_page))
  }
  if (room && !is.null(box_mm) && all(is.finite(box_mm))) {
    fit_page <- .comp_fit_pages(comp, box_mm, rt0, so_far, place)[[i]]
  }
  list(
    page = fit_page,
    collected = .fit_keys(vapply(so_far, .guide_key, ""))
  )
}

# Could plot `p` draw a date or time position axis, whose breaks are fitted
# to its panel (`.axis_label_fit()`)? FALSE only when it plainly cannot:
# no x or y scale of a date or time type, and every layer's position
# channels (x, y and their ends, extents and intercepts) map columns of its
# data, or constants, that are not dates, date-times or times. TRUE when
# that is not known before the plot is built (an expression, a value
# mapped after the stat, a condition).
.may_time_axis <- function(p) {
  if (!S7::S7_inherits(p, PlotSpec)) {
    return(TRUE)
  }
  time <- c("Date", "POSIXct", "POSIXlt", "hms")
  for (aes in c("x", "y")) {
    ss <- .scale_for(p, aes)
    if (!is.null(ss) && ss@type %in% c("date", "datetime", "time")) {
      return(TRUE)
    }
  }
  for (L in p@layers) {
    data <- L@data %||% p@data
    if (any(vapply(L@params, inherits, NA, time))) {
      return(TRUE)
    }
    for (nm in grep("^[xy]", names(L@encoding), value = TRUE)) {
      ch <- L@encoding[[nm]]
      if (
        isTRUE(ch@after) ||
          !is.null(ch@condition) ||
          identical(ch@type, "temporal")
      ) {
        return(TRUE)
      }
      e <- if (rlang::is_quosure(ch@expr)) rlang::quo_get_expr(ch@expr)
      if (is.symbol(e) && is.data.frame(data)) {
        v <- data[[as.character(e)]]
        if (is.null(v) || inherits(v, time)) {
          return(TRUE)
        }
      } else if (!(is.atomic(e) && !inherits(e, time))) {
        return(TRUE)
      }
    }
  }
  FALSE
}

# A nested composition's collected legend, given up to its collecting parent:
# `NULL` unless it collects too (`guides = "collect"`); else its
# placement (`.comp_place()`) with `up` set (it then lays out and draws no
# legend band of its own, its cells still leaving the collected guides out),
# the guides it collected, and whether a collected cell is interactive. It
# pools its cells' outside legends from its cells' plans (`.comp_plans()`),
# built for its box in the parent (`box_mm`, when known), and keeps the
# plans for `.draw_composition()` to draw from (`plans`). One whose own
# theme drops its legend (`legend.position = "none"`) gives up no guides:
# the outer legend leaves them out, as the nested one would have. A
# composition of one plot with insets and labels of its own gives its
# plot's legend up too: keeping it would draw it twice beside an equal
# one. Its insets keep their own legends, as a nested composition's do.
# `scope` is the nested composition's scope (`.comp_scope()`), which the
# plans keep, and `ctx` the compile context they are made in
# (R/context.R).
.comp_collect_up <- function(
  comp,
  scope = NULL,
  ctx,
  box_mm = NULL,
  block = FALSE
) {
  if (!identical(comp@guides, "collect") || !length(comp@plots)) {
    return(NULL)
  }
  shown <- !identical(
    .fig_legend_side(.resolve_theme(.comp_figure_theme(comp))),
    "none"
  )
  # (planned as `.draw_composition()` draws it: its cells that are plots
  # with insets planned as their plots, `.comp_overlays()`)
  ov <- .comp_overlays(comp, scope)
  cp <- .comp_plans(
    ov$comp,
    ov$scope,
    ctx,
    page = if (!is.null(box_mm)) box_mm / 25.4,
    place = .comp_place(up = TRUE, block = block)
  )
  list(
    place = .comp_place(up = TRUE, plans = cp, block = block),
    guides = if (shown) cp$guides else list(),
    interactive = any(vapply(cp$plans, .comp_plan_interactive, NA))
  )
}

# The room past a nested composition's trimmed sides (its placement's
# `trim_room`, `.comp_block_draw()`) with every side named, 0 where it is
# not given.
.band_room <- function(room) {
  out <- c(top = 0, bottom = 0, left = 0, right = 0)
  out[intersect(names(room), names(out))] <- room[intersect(
    names(room),
    names(out)
  )]
  out
}

# A nested composition's outer margin (t, r, b, l mm) less the sides its
# placement trims (`trim`: a block of an aligned parent trims every side,
# `.comp_block_draw()`).
.comp_apply_band_trim <- function(m, trim) {
  if (isTRUE(trim[["top"]])) {
    m[1] <- 0
  }
  if (isTRUE(trim[["bottom"]])) {
    m[3] <- 0
  }
  if (isTRUE(trim[["left"]])) {
    m[4] <- 0
  }
  if (isTRUE(trim[["right"]])) {
    m[2] <- 0
  }
  m
}

# The grid area of cell `i` of a composition: its top row, left column and
# row / column spans (a design area's, else one row and column).
.comp_cell_area <- function(comp, i) {
  if (!is.null(comp@design)) {
    a <- comp@design[[i]]
    list(r = a$t, c = a$l, rs = a$b - a$t + 1L, cs = a$r - a$l + 1L)
  } else {
    pos <- .comp_cell(i, comp)
    list(r = pos$r, c = pos$c, rs = 1L, cs = 1L)
  }
}

# The auto-tag bands of a composition, for its cells' build boxes: its drawn
# cells (`drawn`, spacers get no tag), their tags (`tags`, NULL without
# `tag_levels`), and per composition row the band above it (`band`, as tall
# as the row's tallest tag).
.comp_tag_bands <- function(comp, rt0) {
  drawn <- which(!vapply(comp@plots, S7::S7_inherits, NA, Spacer))
  ctags <- .comp_tags(comp, length(drawn), rt0)
  band <- if (!is.null(ctags)) {
    lapply(seq_len(comp@nrow), function(r) {
      hit <- vapply(drawn, function(i) .comp_cell_area(comp, i)$r == r, NA)
      .umax(lapply(ctags[hit], function(tg) {
        .track_h_band(.band_el(rt0, "tag"), tg, NA_real_)
      }))
    })
  }
  list(drawn = drawn, tags = ctags, band = band)
}

# The box (inches, w / h) of each cell of a composition whose cell grid is
# `box_mm` (mm) large: its share of the null
# tracks once the tag bands (`tb`, `.comp_tag_bands()`) are taken. NULL
# entries when the size is unknown.
.comp_cell_boxes <- function(
  comp,
  box_mm,
  rt0,
  tb = .comp_tag_bands(comp, rt0)
) {
  n <- length(comp@plots)
  if (is.null(box_mm) || !all(is.finite(box_mm))) {
    return(vector("list", n))
  }
  ww <- rep_len(as.numeric(comp@widths %||% 1), comp@ncol)
  hh <- rep_len(as.numeric(comp@heights %||% 1), comp@nrow)
  band_mm <- if (!is.null(tb$tags)) {
    sum(vapply(tb$band, function(u) vellum::vl_convert(u, "mm"), numeric(1)))
  } else {
    0
  }
  lapply(seq_len(n), function(i) {
    a <- .comp_cell_area(comp, i)
    cs <- seq(a$c, length.out = a$cs)
    rs <- seq(a$r, length.out = a$rs)
    pmax(
      c(
        box_mm[1] * sum(ww[cs]) / sum(ww),
        (box_mm[2] - band_mm) * sum(hh[rs]) / sum(hh)
      ) /
        25.4,
      0
    )
  })
}

# Draw inset plots positioned by fractional coordinates of the current viewport.
# `on_top` selects which insets to draw: those layered above the base plots
# (`TRUE`, the default) or behind them (`FALSE`); `which` the indices of
# `comp@insets` to consider (all by default). `box_mm` is the viewport's
# physical size (width, height) in mm, when known. `scopes` holds one scope
# per inset (`.comp_scope()`). `ctx` is the compile context (R/context.R).
.draw_insets <- function(
  scene,
  comp,
  on_top = TRUE,
  box_mm = NULL,
  which = seq_along(comp@insets),
  scopes = NULL,
  ctx
) {
  for (k in which) {
    ins <- comp@insets[[k]]
    if (!identical(isTRUE(ins$on_top), on_top)) {
      next
    }
    scene <- .draw_inset(scene, ins, k, box_mm, scope = scopes[[k]], ctx = ctx)
  }
  scene
}

# Draw one inset (the k-th of its composition) at its fractional position in
# the current viewport, whose physical size is `box_mm` (NULL when unknown).
# `scope` is the inset's scope ("cell-2:inset-1", `.comp_scope()`): it names
# the inset's wrapper viewport ("cell-2-inset-1") and everything its
# plot draws, and prefixes its mark keys. `ctx` is the compile context
# (R/context.R), or a plot context whose compile the inset draws in.
.draw_inset <- function(scene, ins, k, box_mm = NULL, scope, ctx) {
  left <- ins$left
  right <- ins$right
  bottom <- ins$bottom
  top <- ins$top
  # The inset's plot is planned on its own box: the inset's share
  # of the box it is placed in (`box_mm`), so its tracks are sized, wrapped
  # and dropped for the room it has, as a plot's are on its page. (On an
  # unknown box, its own page.)
  known <- !is.null(box_mm) && all(is.finite(box_mm))
  box_of <- function() {
    if (known) c((right - left) * box_mm[1], (top - bottom) * box_mm[2]) / 25.4
  }
  build <- .plan_build(ins$plot, scope = scope, ctx = ctx, page = box_of())
  plan <- .plan_solve(build, page = box_of())
  # A fixed-aspect inset shrinks to its own shape inside the box, keeping the
  # side nearest the edge it sits on, and is placed again on the
  # shrunk box with the rows it kept on the whole box: the shrunk box holds
  # just its fixed rows and its panel, so the overrun loop run there would
  # find the panel short and drop rows it has room for. Needs the box's
  # physical size.
  if (known) {
    cf <- plan$content_fit
    fit <- if (!is.null(cf)) {
      .fit_box(cf, (right - left) * box_mm[1], (top - bottom) * box_mm[2])
    }
    if (!is.null(fit)) {
      fw <- fit[["w"]] / box_mm[1]
      fh <- fit[["h"]] / box_mm[2]
      if ((left + right) / 2 >= 0.5) {
        left <- right - fw
      } else {
        right <- left + fw
      }
      if ((bottom + top) / 2 >= 0.5) {
        bottom <- top - fh
      } else {
        top <- bottom + fh
      }
      plan <- .plan_solve(build, page = box_of(), placed = plan)
    }
  }
  w <- right - left
  h <- top - bottom
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      x = vellum::vl_unit(left + w / 2, "npc"),
      y = vellum::vl_unit(bottom + h / 2, "npc"),
      width = vellum::vl_unit(w, "npc"),
      height = vellum::vl_unit(h, "npc"),
      shadow = ins$shadow,
      # named, so the inset can be found (vl_node_names()) and edited by name
      name = .scope_name(scope)
    )
  )
  scene <- .draw_planned(scene, plan)
  vellum::vl_pop(scene)
}

# Grid cell (1-based row/col) of the i-th sub-plot, honouring byrow; with a
# `design`, the top left cell of its area.
.comp_cell <- function(i, comp) {
  if (!is.null(comp@design)) {
    a <- comp@design[[i]]
    return(list(r = a$t, c = a$l))
  }
  if (comp@byrow) {
    list(r = (i - 1L) %/% comp@ncol + 1L, c = (i - 1L) %% comp@ncol + 1L)
  } else {
    list(r = (i - 1L) %% comp@nrow + 1L, c = (i - 1L) %/% comp@nrow + 1L)
  }
}

S7::method(.as_vellum_scene, PlotComposition) <- function(x, ...) {
  .composition_scene(x)
}

# The compile behind a composition's as_vellum_scene(); `element_keys` as in
# `.plot_scene()`.
.composition_scene <- function(x, element_keys = FALSE) {
  scene <- .compile_composition(
    x,
    ctx = .compile_ctx(overrun = .ctx_overrun(), element_keys = element_keys)
  )
  # Cells are drawn through `.draw_plot()`, which leaves its trained-scale
  # summary on the scene it returns -- so without this a composition would carry
  # the *last* cell's scales and the grammar lint rules would report on that one
  # cell as though it were the whole figure. A composition carries every cell's
  # instead (`vellumplot_lint_cells`). See R/lint.R and vellumplot#147.
  attr(scene, "vellumplot_lint_scales") <- NULL
  # selections pooled over every cell and inset, as `interaction_model()` does
  undeclared <- .undeclared_selections(x)
  if (length(undeclared)) {
    attr(scene, "vellumplot_lint_selections") <- undeclared
  }
  scene
}

# Printing a composition draws it (like a plot); summary() reports its shape.
S7::method(print, PlotComposition) <- function(x, ...) {
  .display_plot(x)
  invisible(x)
}

S7::method(plot, PlotComposition) <- function(x, y, ...) {
  .display_plot(x)
  invisible(x)
}

S7::method(summary, PlotComposition) <- function(object, ...) {
  nested <- sum(vapply(
    object@plots,
    function(p) S7::S7_inherits(p, PlotComposition),
    logical(1)
  ))
  cli::cli_text(
    "{.cls PlotComposition} {length(object@plots)} plot{?s} in a {object@nrow}x{object@ncol} grid"
  )
  cli::cli_text(
    "guides: {object@guides}{if (nested) paste0(', ', nested, ' nested')}"
  )
  if (length(object@labels) || !is.null(object@tag)) {
    bits <- c(
      if (!is.null(object@labels$title)) "title",
      if (!is.null(object@tag)) paste0("tags (", object@tag$levels[1], ")")
    )
    cli::cli_text("annotation: {paste(bits, collapse = ', ')}")
  }
  invisible(object)
}
