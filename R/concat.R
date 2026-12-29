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
#' Faceted plots align when their panel grids line up: the plots in a row of
#' the grid have as many panel rows, and those in a column as many panel
#' columns. A composition with a faceted plot that does not, a polar, map or
#' fixed-aspect plot, a `design` or a nested composition gives each plot its
#' own cell instead, its aspect kept. An [inset()] over a composition of
#' several plots keeps their panels aligned: it is drawn over the whole
#' figure.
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
#' @param title,subtitle,caption Figure-level text (or `NULL`).
#' @param tag_levels Auto-tag style: `"A"`, `"a"`, `"1"`, `"i"`, or `"I"`
#'   (`NULL` = no tags).
#' @param tag_prefix,tag_suffix Strings wrapped around each tag.
#' @param alt A text alternative (alt text) describing the whole figure for
#'   screen readers and other assistive technology, as [labs()] sets it on a
#'   plot. It replaces the summary vellumplot writes itself (see
#'   [plot_alt()]) and goes into the exported SVG's `<desc>` and the tagged
#'   PDF's Figure `Alt`.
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
  over <- list(title = title, subtitle = subtitle, caption = caption, alt = alt)
  over <- over[!vapply(over, is.null, logical(1))]
  plot@labels <- utils::modifyList(plot@labels, over)
  if (!is.null(tag_levels)) {
    plot@tag <- list(
      levels = tag_levels,
      prefix = tag_prefix,
      suffix = tag_suffix
    )
  }
  plot
}

# Compile a composition to a vellum scene. The aligned path (.compile_aligned,
# in compile-composition.R) shares one track grid across sub-plots so panel edges
# line up and legends collect; it handles plots on a regular grid
# (`.comp_alignable()`), cells that cannot share their neighbours' tracks
# (aspect-locked, a panel grid that does not line up, a nested composition)
# and spacers taking blocks of that grid. Designs, an inset over a single
# plot and a composition of blocks only fall back to the independent
# per-cell layout.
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
    # The top-level grid fills the page, so an inset's box has a known size
    # there (a fixed-aspect inset fits to it).
    scene <- .compile_composition_independent(
      scene,
      comp,
      box_mm = c(comp@width, comp@height) * 25.4,
      scope = scope,
      ctx = ctx
    )
  }
  # Provenance accumulates across every sub-plot's marks; carry it out (DESIGN §4).
  attr(scene, "vellumplot_provenance") <- .provenance_snapshot(ctx)
  # each cell's trained-scale summary, for the grammar lint rules
  attr(scene, "vellumplot_lint_cells") <- .lint_cells(ctx)
  ok <- TRUE
  scene
}

# The rows the figure bands of an independent composition take around its
# cells (`.compile_composition_independent()`), in order: `top` (the margin
# row, the title and subtitle bands, a top collected legend and its gap) and
# `bottom` (a bottom collected legend's gap and the legend, the caption band,
# the margin row), each a named list of track units, a band left out when
# the composition has none and a margin row only on a side with a band. The
# one measure of those rows: the layout adds them as tracks and the cells'
# box is what they leave. `trim` is the composition's placement's
# `trim` (`.comp_place()`). `box_w` is the figure's width (mm; NA when
# unknown): the bands and a top / bottom legend span it inside the margins,
# so the bands wrap to that width as a lone plot's do and the legend's
# guides wrap into rows. Its `legend_pack` attribute is that legend's
# packing (`.legend_pack()`, NULL for none), which the drawer draws.
.comp_indep_bands <- function(
  comp,
  figguides,
  side,
  rt0,
  trim = NULL,
  box_w = NA_real_,
  box_h = NA_real_
) {
  has <- function(x) !is.null(x) && !identical(x, "")
  lab <- comp@labels
  m <- .comp_apply_band_trim(rep_len(rt0[["plot.margin"]] %||% 0, 4L), trim)
  gap <- vellum::vl_unit(rt0[["panel.spacing"]] %||% 5, "mm")
  leg <- length(figguides) > 0L
  inner_w <- if (is.finite(box_w)) max(box_w - m[2] - m[4], 0) else NA_real_
  band <- function(label, kind) {
    if (has(label)) .track_h_band(.band_el(rt0, kind), label, inner_w)
  }
  leg_w <- if (is.finite(inner_w)) inner_w else Inf
  # (a collected legend above or below the cells packed once: its row's
  # height and what the drawer draws, `.legend_pack()`)
  pack <- if (leg && side %in% c("top", "bottom")) {
    across <- .fig_legend_across(inner_w, box_h - m[1] - m[3])
    .legend_pack(
      figguides,
      rt0,
      "horizontal",
      leg_w,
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
  out <- lapply(out, function(x) Filter(Negate(is.null), x))
  # (the packed legend, for the drawer)
  attr(out, "legend_pack") <- pack
  out
}

# The fixed height (mm) the figure bands of an independent composition take
# around its cells (`.comp_indep_bands()`).
.comp_indep_band_mm <- function(
  comp,
  figguides,
  side,
  rt0,
  trim = NULL,
  box_w = NA_real_,
  box_h = NA_real_
) {
  b <- .comp_indep_bands(comp, figguides, side, rt0, trim, box_w, box_h)
  sum(vapply(
    c(b$top, b$bottom),
    function(u) vellum::vl_convert(u, "mm"),
    numeric(1)
  ))
}

# The most (mm) a guide laid out across an independent composition's
# collected legend may take the other way (`.fig_legend_across()`): its
# share of the figure box `box_mm` (w / h, mm; NULL when unknown) inside
# the figure's plot margins of theme `rt0`, trimmed by `trim`.
.comp_indep_across <- function(rt0, trim, box_mm) {
  if (is.null(box_mm)) {
    return(c(side = Inf, row = Inf))
  }
  m <- .comp_apply_band_trim(rep_len(rt0[["plot.margin"]] %||% 0, 4L), trim)
  .fig_legend_across(box_mm[1] - m[2] - m[4], box_mm[2] - m[1] - m[3])
}

# The height (mm) a collected legend beside an independent composition's
# cells wraps its guides to, by the rule of an aligned composition's
# (`.composition_grid()`) and a lone plot's: it sits in the cells' row, so
# the box's height (`box_mm`, w / h) inside the figure's plot margins less
# the figure bands (`.comp_indep_bands()`, their margin rows aside) and the
# legend's own margins.
.comp_indep_leg_avail_h <- function(comp, figguides, side, rt0, trim, box_mm) {
  lm <- .legend_metrics(rt0)$margin
  m <- .comp_apply_band_trim(rep_len(rt0[["plot.margin"]] %||% 0, 4L), trim)
  b <- .comp_indep_bands(comp, figguides, side, rt0, trim, box_mm[1], box_mm[2])
  bands <- c(b$top, b$bottom)
  bands <- bands[names(bands) != "margin"]
  box_mm[2] -
    m[1] -
    m[3] -
    sum(vapply(bands, function(u) vellum::vl_convert(u, "mm"), numeric(1))) -
    lm[1] -
    lm[3]
}

# An independent composition with the figure bands its cells cannot spare
# dropped, in the order an aligned composition drops them:
# its caption goes before its cells' captions, its subtitle before theirs,
# its title before theirs, and every band before the cells' axis rows. So a
# band goes when its cells leave less than `.PANEL_MIN_MM` for themselves,
# or when a plot cell, laid out on the box the bands leave it (its plan
# before drops, `.plan_solve(provisional = TRUE)`), would still be too short
# once it gave up the rows that go before the band (`.solve_drops()`'s
# arithmetic over its track model). The cells then drop what they still need
# when they are drawn. `place` is the composition's placement, whose cells
# get the builds made here (drawn by `.comp_independent_cells()`); `scope`
# and `ctx` as for it. Returns `list(comp, place)`; the drops are reported
# for the composition's one warning.
.comp_indep_drop_bands <- function(
  comp,
  figguides,
  side,
  rt0,
  box_mm,
  place,
  scope,
  ctx
) {
  dropped <- character()
  cells <- place$cells
  length(cells) <- length(comp@plots)
  plot_cell <- function(p) S7::S7_inherits(p, PlotSpec) && length(p@layers)
  build_pages <- .comp_build_pages(comp, box_mm / 25.4)
  build_of <- function(i) {
    if (is.null(cells[[i]]$build)) {
      cell <- cells[[i]] %||% list()
      cell$build <- .plan_build(
        comp@plots[[i]],
        scope$plots[[i]] %||% .scope_root(),
        ctx,
        page = build_pages[[i]],
        fit = list(page = place$fit_pages[[i]])
      )
      cells[i] <<- list(cell)
    }
    cells[[i]]$build
  }
  has <- function(x) !is.null(x) && !identical(x, "")
  # the cells' plot margins with the composition's bands as they are: a cell
  # next to a band drops its margin on that side, as drawn
  # (`.comp_trim_band_margins()`)
  margins <- function() {
    trim <- place$trim
    lab <- comp@labels
    leg <- length(figguides) > 0L
    tr <- .comp_trim_band_margins(
      comp,
      list(cells = cells, trim = trim),
      has(lab$title) ||
        has(lab$subtitle) ||
        (leg && side == "top") ||
        isTRUE(trim[["top"]]),
      has(lab$caption) || (leg && side == "bottom") || isTRUE(trim[["bottom"]]),
      isTRUE(trim[["left"]]),
      isTRUE(trim[["right"]]),
      leg && side == "left",
      leg && side == "right"
    )
    lapply(seq_along(cells), function(i) tr$place$cells[[i]]$margin)
  }
  # is some plot cell still too short with the composition's bands as they
  # are, once it dropped its own kinds before `kind`?
  cells_short <- function(kind) {
    margin <- margins()
    w <- box_mm[1]
    if (length(figguides) && side %in% c("left", "right")) {
      w <- w -
        vellum::vl_convert(
          .legend_width(
            figguides,
            rt0,
            .comp_indep_leg_avail_h(
              comp,
              figguides,
              side,
              rt0,
              place$trim,
              box_mm
            ),
            .comp_indep_across(rt0, place$trim, box_mm)[["side"]]
          ),
          "mm"
        ) -
        .comp_indep_leg_gap(
          comp,
          list(cells = lapply(margin, function(m) list(margin = m))),
          side,
          rt0
        )
    }
    h <- box_mm[2] -
      .comp_indep_band_mm(
        comp,
        figguides,
        side,
        rt0,
        place$trim,
        box_mm[1],
        box_mm[2]
      )
    boxes <- .comp_cell_boxes(comp, pmax(c(w, h), 0), rt0)
    # is the plot of build `b` too short on its box `page` (inches), once
    # it dropped its own kinds before `kind` (in the direction `kind`
    # frees: height for the bands and a legend above or below the cells,
    # width for one beside them)?
    plot_short <- function(b, page, collected = NULL, margin = NULL) {
      .plot_cell_short(b, page, kind, collected, margin)
    }
    # is a plot of the nested composition `cp`, on its box `page` (inches)
    # less its own bands, too short? Its cells are measured on their share
    # of that box, as an independent composition lays them out, with the
    # guides it collects (`guides = "collect"`) left out of them: given up
    # to its parent when that collects too (`.comp_collect_up()`), else in
    # its own legend beside or above / below them. `up`: does the
    # composition holding it collect?
    nested_short <- function(cp, page, up, cscope, cplace) {
      rtn <- .resolve_theme(.comp_figure_theme(cp))
      bw <- page[1] * 25.4
      pages <- .comp_build_pages(cp, page)
      # (built in the cells' own scopes, so the builds are the ones the
      # nested composition is drawn from; those its placement already has,
      # from collecting its legend, are taken from there)
      builds <- lapply(seq_along(cp@plots), function(j) {
        q <- cp@plots[[j]]
        if (plot_cell(q)) {
          cell <- .place_cell(cplace, j)
          cplace$plans$plans[[j]]$build %||%
            cell$build %||%
            .plan_build(
              q,
              cscope$plots[[j]] %||% .scope_root(),
              ctx,
              page = pages[[j]],
              fit = list(page = cplace$fit_pages[[j]])
            )
        }
      })
      fg <- list()
      keys <- list()
      sd <- .fig_legend_side(rtn)
      if (identical(cp@guides, "collect") && !identical(sd, "none")) {
        outside <- lapply(builds, function(b) {
          if (!is.null(b)) .build_outside_guides(b) else list()
        })
        keys <- lapply(outside, function(o) {
          if (length(o)) vapply(o, .guide_key, "")
        })
        # (given up, it takes no room in this box)
        fg <- if (!up) unname(.pool_guides(outside)) else list()
      }
      bh <- page[2] *
        25.4 -
        .comp_indep_band_mm(cp, fg, sd, rtn, NULL, bw, page[2] * 25.4)
      if (length(fg) && sd %in% c("left", "right")) {
        lh <- .comp_indep_leg_avail_h(
          cp,
          fg,
          sd,
          rtn,
          NULL,
          c(bw, page[2] * 25.4)
        )
        bw <- bw -
          vellum::vl_convert(
            .legend_width(
              fg,
              rtn,
              lh,
              .comp_indep_across(rtn, NULL, c(bw, page[2] * 25.4))[["side"]]
            ),
            "mm"
          ) -
          (rtn[["panel.spacing"]] %||% 5)
      }
      nb <- .comp_cell_boxes(cp, pmax(c(bw, bh), 0), rtn)
      for (j in seq_along(cp@plots)) {
        q <- cp@plots[[j]]
        if (is.null(nb[[j]])) {
          next
        }
        short <- if (plot_cell(q)) {
          plot_short(builds[[j]], nb[[j]], if (length(keys)) keys[[j]])
        } else if (S7::S7_inherits(q, PlotComposition)) {
          nested_short(
            q,
            nb[[j]],
            identical(cp@guides, "collect"),
            cscope$plots[[j]],
            .place_cell(cplace, j)
          )
        } else {
          FALSE
        }
        if (short) {
          return(TRUE)
        }
      }
      FALSE
    }
    for (i in seq_along(comp@plots)) {
      if (is.null(boxes[[i]])) {
        next
      }
      short <- if (plot_cell(comp@plots[[i]])) {
        plot_short(
          build_of(i),
          boxes[[i]],
          cells[[i]]$collected,
          margin[[i]]
        )
      } else if (S7::S7_inherits(comp@plots[[i]], PlotComposition)) {
        nested_short(
          comp@plots[[i]],
          boxes[[i]],
          identical(comp@guides, "collect"),
          scope$plots[[i]],
          cells[[i]]
        )
      } else {
        FALSE
      }
      if (short) {
        return(TRUE)
      }
    }
    FALSE
  }
  dirs <- "row"
  # (the figure's bands, in the drop table's order: caption, subtitle, title)
  for (kind in names(.DROP_TABLE)) {
    if (!has(comp@labels[[kind]])) {
      next
    }
    room <- box_mm[2] -
      .comp_indep_band_mm(
        comp,
        figguides,
        side,
        rt0,
        place$trim,
        box_mm[1],
        box_mm[2]
      )
    if (room >= .PANEL_MIN_MM && !cells_short(kind)) {
      next
    }
    labels <- comp@labels
    labels[kind] <- list(NULL)
    comp@labels <- labels
    dropped <- c(dropped, .overrun_label(paste0("fig_", kind)))
  }
  # The collected legend goes as an aligned composition's does:
  # when the cells beside (or above / below) it, once they gave up the axis
  # rows that go before it, would still be too narrow (short), or it runs
  # off the box even wrapped into columns or rows. Keeping it would take
  # what it needs and squeeze the cells away.
  if (length(figguides) && side %in% .LEGEND_SIDES) {
    across <- side %in% c("left", "right")
    kind <- if (across) "legend_cols" else "legend_rows"
    m <- .legend_metrics(rt0)
    over <- if (across) {
      h <- .comp_indep_leg_avail_h(
        comp,
        figguides,
        side,
        rt0,
        place$trim,
        box_mm
      )
      a <- .comp_indep_across(rt0, place$trim, box_mm)[["side"]]
      lw <- vellum::vl_convert(.legend_width(figguides, rt0, h, a), "mm")
      w1 <- vellum::vl_convert(.legend_width(figguides, rt0, across = a), "mm")
      # (or wrapped into key columns that take more than
      # `.LEGEND_SPLIT_MAX_SHARE` of the width, as a lone plot's)
      .legend_tallest_mm(figguides, m, h, across = a) > h + 0.01 ||
        box_mm[1] - lw < .PANEL_MIN_MM ||
        .legend_side_too_wide(figguides, rt0, lw, w1, box_mm[1])
    } else {
      aw <- box_mm[1] - m$margin[2] - m$margin[4]
      g <- .guides_directed(figguides, m, "horizontal")
      g <- .legend_fit(g, m, aw, horizontal = TRUE)
      # (a vertical guide here split into the key columns that fit the
      # height it may take, as the packing splits it)
      a <- .comp_indep_across(rt0, place$trim, box_mm)[["row"]]
      g <- .legend_fit(g, m, a - m$margin[1] - m$margin[3])
      max(vapply(g, .guide_w_mm, 0, m = m)) > aw + 0.01 ||
        box_mm[2] -
          .comp_indep_band_mm(
            comp,
            figguides,
            side,
            rt0,
            place$trim,
            box_mm[1],
            box_mm[2]
          ) <
          .PANEL_MIN_MM
    }
    if (over || cells_short(kind)) {
      bands <- length(dropped) > 0L
      figguides <- list()
      dropped <- c(dropped, .overrun_label("fig_legend"))
      dirs <- c(if (bands) "row", if (across) "col" else "row")
    }
  }
  .overrun_report(dropped, dirs = unique(dirs))
  place$cells <- cells
  list(comp = comp, place = place, figguides = figguides)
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

# Independent layout: an outer grid of null cells, each holding one sub-plot
# planned on its cell's box and drawn by the plot drawer (`.draw_planned()`,
# its own grid_layout inside the cell). No panel alignment. Used as a fallback for sub-plots the aligned path can't place
# (facets, polar / sf / fixed-aspect coords, designs, insets, nested
# compositions).
#
# The figure title / subtitle / caption and the collected legend
# (`guides = "collect"`) take bands around the cell grid, drawn by the aligned
# path's own helpers. A composition with none of them takes no bands.
#
# `scope` is the composition's scope (`.comp_scope()`), which names its cells,
# insets and collected legend; `place` its placement in its parent
# (`.comp_place()`), NULL at the top level. `ctx` is the compile context
# (R/context.R); the figure level (bands and collected legend) draws in a
# plot context of its own.
.compile_composition_independent <- function(
  scene,
  comp,
  box_mm = NULL,
  scope,
  place = NULL,
  ctx
) {
  rt0 <- .resolve_theme(.comp_figure_theme(comp))
  # (each cell's date-break fit box, less the figure's bands; collecting
  # the legend takes its share off too)
  place <- place %||% .comp_place()
  if (is.null(place$fit_pages)) {
    place$fit_pages <- .comp_fit_pages(comp, box_mm, rt0, place = place)
  }
  col <- .comp_collect_independent(
    comp,
    rt0,
    place = place,
    scope = scope,
    ctx = ctx,
    box_mm = box_mm
  )
  place <- col$place
  figguides <- col$figguides
  side <- .fig_legend_side(rt0)
  has <- function(x) !is.null(x) && !identical(x, "")
  # Figure bands that leave the cells too little height go, caption first,
  # as an aligned composition's do.
  if (!is.null(box_mm) && all(is.finite(box_mm))) {
    dr <- .comp_indep_drop_bands(
      comp,
      figguides,
      side,
      rt0,
      box_mm,
      place %||% .comp_place(),
      scope,
      ctx
    )
    comp <- dr$comp
    place <- dr$place
    figguides <- dr$figguides
  }
  lab <- comp@labels
  # A nested composition next to its parent's figure band drops its own
  # margin on that side: its cells' plot margins there, and its own
  # margin row above / below its bands.
  trim <- place$trim
  trim_top <- isTRUE(trim[["top"]])
  trim_bottom <- isTRUE(trim[["bottom"]])
  trim_left <- isTRUE(trim[["left"]])
  trim_right <- isTRUE(trim[["right"]])
  if (
    !has(lab$title) &&
      !has(lab$subtitle) &&
      !has(lab$caption) &&
      !length(figguides)
  ) {
    tr <- .comp_trim_band_margins(
      comp,
      place,
      trim_top,
      trim_bottom,
      trim_left,
      trim_right,
      room = place$trim_room
    )
    return(.comp_independent_cells(
      scene,
      tr$comp,
      box_mm,
      rt0,
      scope = scope,
      place = tr$place,
      ctx = ctx
    ))
  }
  m <- .comp_apply_band_trim(rep_len(rt0[["plot.margin"]] %||% 0, 4L), trim)
  # The collected legend sits `panel.spacing` from the cells, as in the
  # aligned path; that gap keeps a top or bottom legend off the cells. The
  # cells drop their own plot margin on its side, so a left or right legend
  # does not sit a cell's whole plot margin away.
  gap <- vellum::vl_unit(rt0[["panel.spacing"]] %||% 5, "mm")
  # (a collected legend beside the cells wraps into columns that fit the
  # height of the cells' row)
  leg_avail_h <- if (!is.null(box_mm) && all(is.finite(box_mm))) {
    .comp_indep_leg_avail_h(comp, figguides, side, rt0, trim, box_mm)
  } else {
    Inf
  }
  # (the bands and a top / bottom legend span the figure's width inside the
  # margins: they wrap to it)
  box_w <- if (!is.null(box_mm) && is.finite(box_mm[1])) box_mm[1] else NA_real_
  leg_avail_w <- if (is.finite(box_w)) max(box_w - m[2] - m[4], 0) else Inf
  leg_left <- length(figguides) && side == "left"
  leg_right <- length(figguides) && side == "right"
  # rows: [margin, title, subtitle, top legend], cells, [bottom legend,
  # caption, margin]; a margin row only on a side with a band.
  top <- has(lab$title) ||
    has(lab$subtitle) ||
    (length(figguides) && side == "top")
  bottom <- has(lab$caption) || (length(figguides) && side == "bottom")
  # (the rows `.comp_indep_bands()` measures, which the drop step read)
  box_h <- if (!is.null(box_mm) && is.finite(box_mm[2])) box_mm[2] else NA_real_
  bands <- .comp_indep_bands(comp, figguides, side, rt0, trim, box_w, box_h)
  # past the cells' trimmed margins: the bands, and the parent's room
  sum_mm <- function(rows) {
    sum(vapply(rows, function(u) vellum::vl_convert(u, "mm"), 0))
  }
  parent <- .band_room(place$trim_room)
  room <- c(
    top = sum_mm(bands$top) + parent[["top"]],
    bottom = sum_mm(bands$bottom) + parent[["bottom"]],
    left = parent[["left"]],
    right = parent[["right"]]
  )
  tr <- .comp_trim_band_margins(
    comp,
    place,
    top || trim_top,
    bottom || trim_bottom,
    trim_left,
    trim_right,
    leg_left,
    leg_right,
    room = room
  )
  comp <- tr$comp
  place <- tr$place
  # (beside the legend the cells keep their margin, which its gap gives
  # back: a margin wider than the gap reaches `over` mm under it)
  over <- 0
  if (leg_left || leg_right) {
    gap_mm <- .comp_indep_leg_gap(comp, place, side, rt0)
    over <- max(-gap_mm, 0)
    gap <- vellum::vl_unit(max(gap_mm, 0), "mm")
  }
  # columns: margin, [left legend, gap], cells, [gap, right legend], margin.
  # The cells also cover the margin columns (each cell keeps its own plot
  # margin), the title bands sit inside them.
  W <- .tracks()
  H <- .tracks()
  .tk_add(W, vellum::vl_unit(m[4], "mm"))
  leg_col <- leg_row <- NA_integer_
  # (the collected legend beside the cells packed once: its column's width
  # and what the drawer draws, `.legend_pack()`)
  leg_pack_v <- if (leg_left || leg_right) {
    .legend_pack(
      figguides,
      rt0,
      "vertical",
      leg_avail_h,
      collected = TRUE,
      across = .comp_indep_across(rt0, trim, box_mm)[["side"]]
    )
  }
  if (leg_left) {
    leg_col <- .tk_add(W, vellum::vl_unit(leg_pack_v$width, "mm"))
    .tk_add(W, gap)
  }
  cells_col <- .tk_add(W, vellum::vl_unit(1, "null"))
  if (leg_right) {
    .tk_add(W, gap)
    leg_col <- .tk_add(W, vellum::vl_unit(leg_pack_v$width, "mm"))
  }
  .tk_add(W, vellum::vl_unit(m[2], "mm"))
  at <- function(rows) {
    vapply(rows, function(u) .tk_add(H, u), 1L)
  }
  top_at <- at(bands$top)
  cells_row <- .tk_add(H, vellum::vl_unit(1, "null"))
  bottom_at <- at(bands$bottom)
  row_of <- function(rows, nm) {
    if (nm %in% names(rows)) rows[[nm]] else NA_integer_
  }
  glo <- list(
    figtitle_row = row_of(top_at, "title"),
    figsubtitle_row = row_of(top_at, "subtitle"),
    figcaption_row = row_of(bottom_at, "caption")
  )
  leg_row <- if (side == "top") {
    row_of(top_at, "legend")
  } else if (side == "bottom") {
    row_of(bottom_at, "legend")
  } else {
    NA_integer_
  }
  widths <- .tk_units(W)
  heights <- .tk_units(H)
  nw <- length(W$u)
  # the cells span every column but the legend's, every row but the bands'
  c0 <- if (!is.na(leg_col) && side == "left") cells_col else 1L
  c1 <- if (!is.na(leg_col) && side == "right") cells_col else nw
  # Insets placed in the whole figure keep the whole figure, bands and
  # legend included, as their reference box.
  fig_ins <- which(!.comp_insets_in_plot(comp))
  scene <- .draw_insets(
    scene,
    comp,
    on_top = FALSE,
    box_mm = box_mm,
    which = fig_ins,
    scopes = scope$insets,
    ctx = ctx
  )
  fig_box <- box_mm
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(layout = vellum::vl_grid_layout(widths, heights))
  )
  # the bands span the columns inside the margins (`.draw_band()` takes the
  # first column and a count)
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      row = 1,
      col = 2,
      rowspan = length(H$u),
      colspan = nw - 2L
    )
  )
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      layout = vellum::vl_grid_layout(widths[seq(2, nw - 1L)], heights)
    )
  )
  glo$ncol_total <- nw - 2L
  glo$band_w <- if (is.finite(leg_avail_w)) leg_avail_w else NA_real_
  scene <- .draw_figure_bands(scene, comp, glo, rt0)
  scene <- vellum::vl_pop(vellum::vl_pop(scene))
  # The collected legend's keys take the composition theme's default mark
  # colours, else the first plot's, as in the aligned path: the figure level
  # draws in a plot context of its own (R/context.R), dropped afterwards.
  first <- .first_real_plot(comp@plots)
  fig_ctx <- .plot_ctx(
    ctx,
    scope = scope,
    theme = if (
      !is.null(.theme_geom(comp@theme)) || !S7::S7_inherits(first, PlotSpec)
    ) {
      comp@theme
    } else {
      .theme_of(first)
    },
    # the collected legend keys its swatches when a collected cell is
    # interactive, as the cells' own legends did (`.tag_legend_swatch()`)
    legend_interactive = col$interactive
  )
  old_ctx <- .ctx_bind(fig_ctx)
  on.exit(.ctx_bind(old_ctx), add = TRUE)
  if (!is.na(leg_col) || !is.na(leg_row)) {
    .ctx_add_lint_legend(ctx, .scope_name(scope, "legend"), figguides)
  }
  if (!is.na(leg_row)) {
    scene <- .draw_legends(
      scene,
      list(row = leg_row, col = cells_col),
      attr(bands, "legend_pack"),
      rt0,
      just = .legend_row_just(rt0),
      scope = scope
    )
  }
  # The cells' box: the figure's less the bands and the legend.
  if (!is.null(box_mm)) {
    mm <- function(u) {
      sum(vapply(seq_along(u), function(i) vellum::vl_convert(u[i], "mm"), 0))
    }
    keep_w <- setdiff(seq_len(nw), seq(c0, c1))
    keep_h <- setdiff(seq_along(H$u), cells_row)
    # (no room left is a zero box, not the plots' own size)
    box_mm <- pmax(
      box_mm - c(mm(widths[keep_w]) - over, mm(heights[keep_h])),
      0
    )
  }
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(row = cells_row, col = c0, colspan = c1 - c0 + 1L)
  )
  if (over > 0) {
    # (centred half the overhang towards the legend)
    shift <- if (side == "left") -over / 2 else over / 2
    scene <- vellum::vl_push(
      scene,
      vellum::vl_viewport(
        x = vellum::vl_unit(0.5, "npc") + vellum::vl_unit(shift, "mm"),
        width = vellum::vl_unit(1, "npc") + vellum::vl_unit(over, "mm")
      )
    )
  }
  scene <- .comp_independent_cells(
    scene,
    comp,
    box_mm,
    rt0,
    figure_insets = FALSE,
    scope = scope,
    place = place,
    ctx = ctx
  )
  if (over > 0) {
    scene <- vellum::vl_pop(scene)
  }
  scene <- vellum::vl_pop(scene)
  # (a legend beside the cells is drawn over them: their margin may reach
  # under it)
  if (!is.na(leg_col)) {
    scene <- .draw_legends(
      scene,
      list(row = cells_row, col = leg_col),
      leg_pack_v,
      rt0,
      scope = scope
    )
  }
  scene <- vellum::vl_pop(scene)
  .draw_insets(
    scene,
    comp,
    on_top = TRUE,
    box_mm = fig_box,
    which = fig_ins,
    scopes = scope$insets,
    ctx = ctx
  )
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
# on the child spec. A plot cell's placement is a list of `build` (its build,
# when its composition already made one to collect its legends), `collected`
# (the keys of the guides its composition collected, which its plan leaves out)
# and `margin` (its plot margin, trimmed next to a figure band), each NULL
# when not decided. A composition's is a list (`.comp_place()`):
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
# * `cells`: one placement per `comp@plots` (a plot cell's, a nested
#   composition's, or NULL).
# * `fit_pages`: an independent one's date-break fit box per cell
#   (`.comp_fit_pages()`), set when it is drawn, so every pass builds a
#   cell on the same box.
.comp_place <- function(
  up = FALSE,
  plans = NULL,
  trim = NULL,
  cells = list(),
  block = FALSE
) {
  list(up = up, plans = plans, trim = trim, cells = cells, block = block)
}

# The placement of `comp@plots[[i]]` in its composition's placement `place`
# (NULL when there is none).
.place_cell <- function(place, i) {
  if (i <= length(place$cells)) place$cells[[i]]
}

# The collected legend of an independently laid-out composition
# (`guides = "collect"`): every outside legend of its plot cells, pooled and
# deduplicated by `.guide_key()` as the aligned path does. Per guide, as
# there: a cell's legends outside its panel join the figure's legend, and its
# legends inside its panel or beside each facet panel (`position = "panel"`,
# independent facet scales) stay with it. Each plot cell is built once
# (`.plan_build()`) and solved on the box it gets in the figure before the
# collected legend takes its share (`box_mm`, the figure's, when known), so
# its legends are collected from the plan it draws from: per-panel legends
# that plan collects on a narrow cell are pooled too. A cell's
# placement keeps its build (`build`, drawn by `.comp_independent_cells()`)
# and the keys of the guides it gave up (`collected`), which its plan leaves
# out. A nested
# composition that collects too gives its collected legend up to this one, as
# patchwork's do (else both would draw it): its placement says so (`up`,
# `.comp_collect_up()`) and it draws no legend band of its own. One that keeps
# its guides (`guides = "keep"`) keeps them. A single-plot composition (an
# `inset()` base) collects nothing on its own, since it has nothing to share a
# legend with and its insets are placed against its own box, legend included;
# nested in a collecting composition it gives its plot's legend up like any
# nested one (`up = TRUE`). `place` is the composition's own placement
# (`.comp_place()`), `scope` its scope (`.comp_scope()`) and `ctx` the
# compile context its cells are planned in (R/context.R). Returns its
# placement with the collected cells' builds and keys (`place`), the
# guides it draws as its legend (`figguides`: none under
# `legend.position = "none"` on the composition, which drops them, as in the
# aligned path, nor when it gives them up itself), all it pooled (`pooled`),
# and whether any collected cell is interactive (its legend swatches are then
# keyed).
.comp_collect_independent <- function(
  comp,
  rt0,
  up = FALSE,
  place = NULL,
  scope = NULL,
  ctx,
  box_mm = NULL
) {
  place <- place %||% .comp_place()
  out <- list(
    place = place,
    figguides = list(),
    pooled = list(),
    interactive = FALSE
  )
  # A composition that gave its legend up was collected by its parent
  # (`.comp_collect_up()`), its cells already placed: nothing to redo.
  if (
    !identical(comp@guides, "collect") ||
      (length(comp@plots) < 2L && !up) ||
      isTRUE(place$up)
  ) {
    return(out)
  }
  # each cell's box before the collected legend takes its share (inches;
  # NULL when the figure's size is unknown)
  known <- !is.null(box_mm) && all(is.finite(box_mm))
  side <- .fig_legend_side(rt0)
  cell_boxes <- function(guides) {
    if (known) .comp_fit_pages(comp, box_mm, rt0, guides, place)
  }
  boxes <- cell_boxes(list())
  build_pages <- .comp_build_pages(comp, box_mm / 25.4)
  # (the date-break fit lays a cell out on its box less the figure's bands,
  # and less the collected legend once it is known, below)
  fit_pages <- place$fit_pages %||%
    .comp_fit_pages(comp, box_mm, rt0, place = place)
  plots <- comp@plots
  cells <- place$cells
  length(cells) <- length(plots)
  # each collected cell's outside guides, in cell order
  outside <- vector("list", length(plots))
  plans <- vector("list", length(plots))
  outside_of <- function(plan) {
    unlist(.plan_legend_groups(plan)[.LEGEND_SIDES], recursive = FALSE)
  }
  for (i in seq_along(plots)) {
    p <- plots[[i]]
    if (S7::S7_inherits(p, PlotComposition)) {
      nested <- .comp_collect_up(
        p,
        scope$plots[[i]],
        ctx,
        box_mm = if (!is.null(boxes[[i]])) boxes[[i]] * 25.4
      )
      if (!is.null(nested)) {
        outside[i] <- list(nested$guides)
        # (a trim the parent already gave it stays)
        nested$place$trim <- cells[[i]]$trim
        nested$place$trim_room <- cells[[i]]$trim_room
        cells[i] <- list(nested$place)
        out$interactive <- out$interactive || nested$interactive
      }
      next
    }
    if (!S7::S7_inherits(p, PlotSpec) || !length(p@layers)) {
      next
    }
    build <- .plan_build(
      p,
      scope$plots[[i]] %||% .scope_root(),
      ctx,
      page = build_pages[[i]],
      fit = .comp_fit_guess(
        comp,
        box_mm,
        rt0,
        unname(.pool_guides(outside[seq_len(i - 1L)])),
        place,
        fit_pages[[i]],
        i,
        room = !up
      )
    )
    plans[[i]] <- .plan_solve(build, page = boxes[[i]], provisional = TRUE)
    outside[i] <- list(outside_of(plans[[i]]))
    cell <- cells[[i]] %||% list()
    cell$build <- build
    cells[i] <- list(cell)
  }
  # the guides pooled from `outside`, unnamed as the aligned path pools them
  # (a named guide list gives named legend sizes, whose units then refuse to
  # combine)
  pool <- function() unname(.pool_guides(outside))
  pooled <- pool()
  # The collected legend takes its share of the box, which can leave a
  # faceted cell's per-panel legends squeezing its panels when they did not
  # on the larger box: that cell then collects them into its own legend
  # which joins the pooled one. Solve such cells again on the box
  # the cells are drawn on, until the pooled legend settles.
  for (pass in 1:3) {
    if (!length(pooled) || up || !known || identical(side, "none")) {
      break
    }
    again <- which(vapply(
      plans,
      function(pl) !is.null(pl) && length(pl$lay$panel_legends$guides) > 1L,
      NA
    ))
    if (!length(again)) {
      break
    }
    boxes <- cell_boxes(pooled)
    for (i in again) {
      plans[[i]] <- .plan_solve(
        cells[[i]]$build,
        page = boxes[[i]],
        provisional = TRUE
      )
      outside[i] <- list(outside_of(plans[[i]]))
    }
    before <- vapply(pooled, .guide_key, "")
    pooled <- pool()
    if (identical(vapply(pooled, .guide_key, ""), before)) {
      break
    }
  }
  for (i in which(!vapply(plans, is.null, NA))) {
    if (length(outside[[i]])) {
      cells[[i]]$collected <- vapply(outside[[i]], .guide_key, "")
      out$interactive <- out$interactive || .spec_interactive(plots[[i]])
    }
  }
  # a cell whose date breaks were fitted to its box is built again without
  # the guides it gave up, on the box the collected legend leaves it, so
  # its breaks fit the panel drawn
  # (a block of an aligned parent is built again for its block instead)
  fitted <- vapply(cells, function(cl) isTRUE(cl$build$ctx$fit_read$yes), NA)
  if (length(pooled) && any(fitted) && !isTRUE(place$block)) {
    if (!up && known) {
      fit_pages <- .comp_fit_pages(comp, box_mm, rt0, pooled, place)
    }
    for (i in which(!vapply(plans, is.null, NA))) {
      cells[[i]]$build <- .comp_refit(
        cells[[i]]$build,
        plots[[i]],
        scope$plots[[i]],
        ctx,
        build_pages[[i]],
        list(page = fit_pages[[i]], collected = cells[[i]]$collected)
      )
    }
  }
  out$place$cells <- cells
  out$place$fit_pages <- fit_pages
  out$pooled <- pooled
  if (!length(pooled)) {
    return(out)
  }
  if (!up && !identical(.fig_legend_side(rt0), "none")) {
    out$figguides <- pooled
  }
  out
}

# The box (inches) each cell of composition `comp` lays itself out on for
# its date-break fit (`.fit_page()`) when the composition is drawn into
# `box_mm` (mm): its share of the box (`.comp_cell_boxes()`) once the
# figure's title bands and the collected legend `guides` (none by default)
# take theirs, as an independent composition places them
# (`.comp_indep_bands()`, the trim of placement `place`), with the plot
# margin a cell drops on a trimmed edge added back. An aligned
# composition's bands and legend take the same room, and its cells share
# what its margin and the spacing between them leave
# (`.comp_aligned_fit_boxes()`); their own tracks are measured by the fit
# itself. A neighbour's wider axis tracks, which the merge gives an aligned
# cell too, are not known before the grid exists, so the fit leaves them
# out. NULL entries when `box_mm` is unknown.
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
  b <- box_mm -
    c(
      0,
      .comp_indep_band_mm(
        comp,
        guides,
        side,
        rt0,
        place$trim,
        box_mm[1],
        box_mm[2]
      )
    )
  if (length(guides) && side %in% c("left", "right")) {
    # (packed as the collected legend is, in a direction of its own)
    pack <- .legend_pack(
      guides,
      rt0,
      "vertical",
      .comp_indep_leg_avail_h(comp, guides, side, rt0, place$trim, box_mm),
      collected = TRUE,
      across = .comp_indep_across(rt0, place$trim, box_mm)[["side"]]
    )
    b[1] <- b[1] - pack$width - .comp_indep_leg_gap(comp, place, side, rt0)
  }
  if (.comp_alignable(comp)) {
    return(.comp_aligned_fit_boxes(comp, b, rt0, guides, side, place, box_mm))
  }
  boxes <- .comp_cell_boxes(comp, pmax(b, 0), rt0)
  trim <- place$trim
  if (!any(vapply(trim, isTRUE, NA))) {
    return(boxes)
  }
  # (a cell on a trimmed edge is drawn without its plot margin there, so
  # its panel gains that margin over a lone plot's on the same box)
  lapply(seq_along(boxes), function(i) {
    p <- comp@plots[[i]]
    if (is.null(boxes[[i]]) || !S7::S7_inherits(p, PlotSpec)) {
      return(boxes[[i]])
    }
    a <- .comp_cell_area(comp, i)
    edge <- c(
      isTRUE(trim[["top"]]) && a$r == 1L,
      isTRUE(trim[["right"]]) && a$c + a$cs - 1L == comp@ncol,
      isTRUE(trim[["bottom"]]) && a$r + a$rs - 1L == comp@nrow,
      isTRUE(trim[["left"]]) && a$c == 1L
    )
    m <- rep_len(.resolve_theme(.theme_of(p))[["plot.margin"]] %||% 0, 4L)
    m[!edge] <- 0
    boxes[[i]] + c(m[2] + m[4], m[1] + m[3]) / 25.4
  })
}

# The fit boxes (inches) of the cells of aligned composition `comp`
# (`.comp_fit_pages()`), from `b` (mm, w / h): its box less the figure's
# bands and collected legend (`guides`, on `side`, as placed by `place` in
# `box_mm`). The aligned grid keeps the figure's plot margin around the
# cells, where the bands have not taken it, and the panel spacing between
# them, and draws each cell without its own plot margin. So each cell's
# share is taken of what is left inside them, and its own plot margin is
# added back, as the fit lays the cell out with it: the panel the cell is
# fitted to is then as wide as the grid gives it, before a neighbour's
# wider tracks.
.comp_aligned_fit_boxes <- function(comp, b, rt0, guides, side, place, box_mm) {
  m <- .comp_apply_band_trim(
    rep_len(rt0[["plot.margin"]] %||% 0, 4L),
    place$trim
  )
  bands <- .comp_indep_bands(
    comp,
    guides,
    side,
    rt0,
    place$trim,
    box_mm[1],
    box_mm[2]
  )
  # (a band row of the figure's margin is already off `b`)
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

# Build `build` of plot `p` (in scope `scope`, compile context `ctx`, for
# box `page`) again on the date-break fit terms `fit` (`.plot_ctx()`: the
# box less the figure's bands and collected legend, and the guides
# collected from it), when its fit read its terms (`.axis_fit_panel_mm()`)
# and they changed; else `build` as it is. So only a cell with fitted date
# breaks pays the second build.
.comp_refit <- function(build, p, scope, ctx, page, fit) {
  if (is.null(build) || !isTRUE(build$ctx$fit_read$yes)) {
    return(build)
  }
  fit$collected <- .fit_keys(fit$collected)
  old <- build$ctx$layout$fit
  same_page <- isTRUE(all.equal(unname(old$page), unname(fit$page)))
  # (the first build left out the guides pooled before it: those it does
  # not draw itself change nothing)
  same_keys <- identical(
    .fit_keys(intersect(old$collected, .build_guide_keys(build))),
    fit$collected
  )
  if (same_page && same_keys) {
    return(build)
  }
  .plan_build(p, scope %||% .scope_root(), ctx, page = page, fit = fit)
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
# the guides it collected, and whether a collected cell is interactive. An
# aligned one pools its cells' outside legends from its cells' plans
# (`.comp_plans()`), and keeps the plans for `.draw_composition()` to draw
# from (`plans`); an independent one pools as `.comp_collect_independent()`
# does, on its box in the parent (`box_mm`, when known), its own nested
# compositions included, and its cells' builds are kept for drawing. One
# whose own theme drops its legend (`legend.position = "none"`) gives up no
# guides: the outer legend leaves them out, as the nested one would have. A
# composition of one plot (an `inset()` over one plot) gives its plot's
# legend up too: keeping it would make
# `vconcat(inset(p, q), p |> facet_wrap(~am))` draw p's legend twice. Its
# insets keep their own legends, as a nested composition's do. `scope` is the
# nested composition's scope (`.comp_scope()`), which the plans keep, and
# `ctx` the compile context they are made in (R/context.R).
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
  if (.comp_alignable(comp)) {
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
    return(list(
      place = .comp_place(up = TRUE, plans = cp, block = block),
      guides = if (shown) cp$guides else list(),
      interactive = any(vapply(cp$plans, .comp_plan_interactive, NA))
    ))
  }
  # (`up`: a composition giving its guides up draws none, whatever its side)
  col <- .comp_collect_independent(
    comp,
    .resolve_theme(.comp_figure_theme(comp)),
    up = TRUE,
    place = .comp_place(block = block),
    scope = scope,
    ctx = ctx,
    box_mm = box_mm
  )
  col$place$up <- TRUE
  list(
    place = col$place,
    guides = if (shown) col$pooled else list(),
    interactive = col$interactive
  )
}

# A cell's own plot margin on the side of a figure band is dropped: above /
# below (`top`, `bottom`), the band's own margin row already separates the
# cell from the page edge, so keeping both left twice the gap the aligned
# layout has between a title and the panels; left / right
# (`left`, `right`, a nested composition's parent band there), the parent
# separates them. Beside a collected legend (`leg_left`, `leg_right`) every
# cell, a plot or a nested composition, keeps its margin and the legend's
# gap gives it back (`.comp_indep_leg_gap()`), so a cell next to the legend
# keeps the panel of an identical cell elsewhere in the row and the cells on
# that edge stay aligned. Only cells in the first / last
# row or column of the grid. A plot cell gets its margin (t, r, b, l mm) in
# its placement's `margin`, which its plan is solved with (`.plan_solve()`);
# a nested composition gets the side in its placement's `trim`, to drop its
# own outer margin on that side when drawn (`.comp_apply_band_trim()`).
# `room` (mm, named `top`, `bottom`, `left`, `right`) is what lies between a
# cell on that edge and the page edge once its margin is gone (the bands,
# the figure margin, a parent's bands): its end tick labels may overhang
# into it, as an aligned composition's overhang into its band tracks. A plot
# cell carries it as the `overhang` attribute of its margin (t, r, b, l),
# which `.tick_overhang_spacer()` reads; a nested composition as its
# placement's `trim_room`, which it adds to its own bands'.
# Returns `list(comp, place)`: the composition and its placement
# (`.comp_place()`) with the cells' margins and the nested compositions'
# trims.
.comp_trim_band_margins <- function(
  comp,
  place,
  top,
  bottom,
  left = FALSE,
  right = FALSE,
  leg_left = FALSE,
  leg_right = FALSE,
  room = NULL
) {
  place <- place %||% .comp_place()
  if (!top && !bottom && !left && !right && !leg_left && !leg_right) {
    return(list(comp = comp, place = place))
  }
  none <- c(top = FALSE, bottom = FALSE, left = FALSE, right = FALSE)
  plots <- comp@plots
  cells <- place$cells
  length(cells) <- length(plots)
  for (i in seq_along(plots)) {
    p <- plots[[i]]
    nested <- S7::S7_inherits(p, PlotComposition)
    if (!S7::S7_inherits(p, PlotSpec) && !nested) {
      next
    }
    if (!is.null(comp@design)) {
      r0 <- comp@design[[i]]$t
      r1 <- comp@design[[i]]$b
      c0 <- comp@design[[i]]$l
      c1 <- comp@design[[i]]$r
    } else {
      r0 <- r1 <- .comp_cell(i, comp)$r
      c0 <- c1 <- .comp_cell(i, comp)$c
    }
    edge <- c(
      top = top && r0 == 1,
      bottom = bottom && r1 == comp@nrow,
      left = left && c0 == 1,
      right = right && c1 == comp@ncol
    )
    # (the room past each trimmed side)
    gained <- .band_room(room)[names(edge)] * edge
    if (nested) {
      if (any(edge)) {
        pl <- cells[[i]] %||% .comp_place()
        old <- none
        old[names(pl$trim)] <- pl$trim
        pl$trim <- edge | old
        pl$trim_room <- pmax(.band_room(pl$trim_room), gained)
        cells[i] <- list(pl)
      }
      next
    }
    m <- rep_len(
      .resolve_theme(.theme_of(p))[["plot.margin"]] %||% 0,
      4L
    )
    m0 <- m
    m[c(1, 3, 4, 2)[edge]] <- 0
    if (!identical(m, m0)) {
      if (any(gained > 0)) {
        attr(m, "overhang") <- unname(gained[c(
          "top",
          "right",
          "bottom",
          "left"
        )])
      }
      pl <- cells[[i]] %||% list()
      pl$margin <- m
      cells[i] <- list(pl)
    }
  }
  place$cells <- cells
  list(comp = comp, place = place)
}

# `room` (`.comp_trim_band_margins()`) with every side named, 0 where it is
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
# parent placed next to a figure band (`trim`, `.comp_trim_band_margins()`).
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

# The cell grid of an independently laid-out composition, drawn into the
# current viewport (`box_mm` its size in mm, when known). `rt0` is the figure
# theme, resolved before `.comp_collect_independent()` themed any cell.
# `figure_insets = FALSE` leaves the insets placed in the whole figure to the
# caller. `scope` (`.comp_scope()`) names the cells and insets; `place`
# (`.comp_place()`) holds what the composition decided for each cell.
.comp_independent_cells <- function(
  scene,
  comp,
  box_mm = NULL,
  rt0,
  figure_insets = TRUE,
  scope,
  place = NULL,
  ctx
) {
  ncol <- comp@ncol
  nrow <- comp@nrow
  wfun <- function(v, k) {
    if (is.null(v)) {
      vellum::vl_unit(rep(1, k), "null")
    } else {
      vellum::vl_unit(rep_len(as.numeric(v), k), "null")
    }
  }
  area <- function(i) .comp_cell_area(comp, i)
  # The composition's auto-tags (`tag_levels`), one per drawn cell (spacers get
  # none), take a band above each row of cells as tall as the row's tallest
  # tag, as in the aligned path.
  tb <- .comp_tag_bands(comp, rt0)
  drawn <- tb$drawn
  ctags <- tb$tags
  heights <- wfun(comp@heights, nrow)
  # grid row of each composition row's cells (doubles, as `.comp_cell()` gives)
  row_of <- as.double(seq_len(nrow))
  if (!is.null(ctags)) {
    hw <- rep_len(as.numeric(comp@heights %||% 1), nrow)
    heights <- do.call(
      c,
      unlist(
        lapply(seq_len(nrow), function(r) {
          list(tb$band[[r]], vellum::vl_unit(hw[r], "null"))
        }),
        recursive = FALSE
      )
    )
    row_of <- 2 * seq_len(nrow)
  }
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      layout = vellum::vl_grid_layout(wfun(comp@widths, ncol), heights)
    )
  )
  # A cell's size (inches), when the figure's is known (`box_mm`): its share of
  # the null tracks once the tag bands are taken. NULL otherwise.
  boxes <- .comp_cell_boxes(comp, box_mm, rt0, tb)
  build_pages <- .comp_build_pages(comp, box_mm / 25.4)
  # Insets aligned to the base plot's panel area or plot area are drawn by
  # `.draw_plot()` inside the plot's own layout grid; that needs a
  # single base plot. The rest are placed in the whole figure.
  aligned <- .comp_insets_in_plot(comp)
  # under figure bands, the figure-wide insets are drawn by the caller
  fig_ins <- if (figure_insets) which(!aligned) else integer(0)
  # Insets with `on_top = FALSE` sit behind the base plots (visible only through
  # gaps); the rest overlay after the cells are drawn.
  scene <- .draw_insets(
    scene,
    comp,
    on_top = FALSE,
    box_mm = box_mm,
    which = fig_ins,
    scopes = scope$insets,
    ctx = ctx
  )
  for (i in seq_along(comp@plots)) {
    p <- comp@plots[[i]]
    if (S7::S7_inherits(p, Spacer)) {
      next
    }
    a <- area(i)
    # with a tag band, rows interleave (band, cells): a cell spanning `rs`
    # composition rows covers the bands between them too
    top <- row_of[a$r]
    span <- row_of[a$r + a$rs - 1L] - top + 1L
    if (!is.null(ctags)) {
      scene <- .draw_band_kind(
        scene,
        "tag",
        top - 1L,
        a$cs,
        ctags[match(i, drawn)],
        rt0,
        col = a$c
      )
    }
    scene <- vellum::vl_push(
      scene,
      vellum::vl_viewport(row = top, col = a$c, rowspan = span, colspan = a$cs)
    )
    if (S7::S7_inherits(p, PlotComposition)) {
      # A nested composition is drawn by the aligned path when it is itself
      # alignable (`.comp_alignable()`); otherwise it takes the independent
      # layout too.
      # It is laid out on its cell's box, as a plot cell is, so its x labels
      # wrap, its end labels get their spacer and a squeezed panel's labels
      # thin.
      box <- boxes[[i]]
      if (.comp_alignable(p)) {
        scene <- .draw_composition(
          scene,
          p,
          page = box,
          scope = scope$plots[[i]],
          place = .place_cell(place, i),
          ctx = ctx
        )
      } else {
        scene <- .compile_composition_independent(
          scene,
          p,
          box_mm = if (!is.null(box)) box * 25.4,
          scope = scope$plots[[i]],
          place = .place_cell(place, i),
          ctx = ctx
        )
      }
    } else {
      plot_insets <- if (any(aligned)) {
        list(
          insets = comp@insets,
          which = which(aligned),
          box_mm = box_mm,
          scopes = scope$insets
        )
      }
      # the cell's build from its composition's collected legend, else
      # built now, solved on its box with its placement's decisions
      cp <- .place_cell(place, i)
      build <- cp$build %||%
        .plan_build(
          p,
          scope$plots[[i]] %||% .scope_root(),
          ctx,
          page = build_pages[[i]],
          fit = list(page = place$fit_pages[[i]])
        )
      plan <- .plan_solve(
        build,
        page = boxes[[i]],
        collected = cp$collected,
        insets = plot_insets,
        margin = cp$margin
      )
      scene <- .draw_planned(scene, plan, insets = plot_insets)
    }
    scene <- vellum::vl_pop(scene)
  }
  scene <- .draw_insets(
    scene,
    comp,
    on_top = TRUE,
    box_mm = box_mm,
    which = fig_ins,
    scopes = scope$insets,
    ctx = ctx
  )
  vellum::vl_pop(scene)
}

# The gap (mm) between an independent composition's cells and its collected
# legend on `side` ("left" / "right"): `panel.spacing` less the plot margin
# the cells next to the legend keep on that side (`.comp_trim_band_margins()`,
# the least of them; a nested composition keeps its outer margin less its
# trimmed sides), so the legend sits `panel.spacing` from the nearest cell's
# plot area while every cell keeps its margin. Negative when that margin is
# wider than the spacing: the cells then reach that far under the legend's
# side of the grid, their margin's blank room overlapping the gap. `place` is
# the composition's placement, whose cells' `margin` the other bands may have
# set.
.comp_indep_leg_gap <- function(comp, place, side, rt0) {
  gap <- rt0[["panel.spacing"]] %||% 5
  if (!side %in% c("left", "right")) {
    return(gap)
  }
  k <- if (side == "left") 4L else 2L
  cells <- place$cells %||% list()
  length(cells) <- length(comp@plots)
  kept <- numeric()
  for (i in seq_along(comp@plots)) {
    a <- .comp_cell_area(comp, i)
    at_edge <- if (side == "left") a$c == 1L else a$c + a$cs - 1L == comp@ncol
    p <- comp@plots[[i]]
    if (!at_edge) {
      next
    }
    if (S7::S7_inherits(p, PlotComposition)) {
      m <- .comp_apply_band_trim(
        rep_len(
          .resolve_theme(.comp_figure_theme(p))[["plot.margin"]] %||% 0,
          4L
        ),
        cells[[i]]$trim
      )
      kept <- c(kept, m[[k]])
    } else if (S7::S7_inherits(p, PlotSpec)) {
      m <- cells[[i]]$margin %||%
        rep_len(.resolve_theme(.theme_of(p))[["plot.margin"]] %||% 0, 4L)
      kept <- c(kept, m[[k]])
    }
  }
  gap - if (length(kept)) min(kept) else 0
}

# The grid area of cell `i` of an independently laid-out composition: its
# top row, left column and row / column spans.
.comp_cell_area <- function(comp, i) {
  if (!is.null(comp@design)) {
    a <- comp@design[[i]]
    list(r = a$t, c = a$l, rs = a$b - a$t + 1L, cs = a$r - a$l + 1L)
  } else {
    pos <- .comp_cell(i, comp)
    list(r = pos$r, c = pos$c, rs = 1L, cs = 1L)
  }
}

# The auto-tag bands of an independently laid-out composition: its drawn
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

# The box (inches, w / h) of each cell of an independently laid-out
# composition whose cell grid is `box_mm` (mm) large: its share of the null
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

# Grid cell (1-based row/col) of the i-th sub-plot, honouring byrow.
.comp_cell <- function(i, comp) {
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
