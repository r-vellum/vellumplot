#' @include classes.R
NULL

# A faceting specification: a `type` ("wrap" | "grid") and the row/col faceting
# variables (lists of quosures). For wrap, `cols` holds the variable(s) and
# `rows` is empty; for grid, both may be set.
FacetSpec <- S7::new_class(
  "FacetSpec",
  package = "vellumplot",
  properties = list(
    type = S7::class_character,
    rows = S7::new_property(S7::class_list, default = list()),
    cols = S7::new_property(S7::class_list, default = list()),
    ncol = S7::new_property(S7::class_any, default = NULL),
    nrow = S7::new_property(S7::class_any, default = NULL),
    labeller = S7::new_property(S7::class_any, default = NULL), # labeller | NULL
    # grid: "fixed" | "free_x" | "free_y" | "free" -- panel sizes follow
    # their scales' ranges along the free direction(s)
    space = S7::new_property(S7::class_character, default = "fixed")
  )
)

# Split an `a + b + c` call into a list of its term expressions.
.split_plus <- function(expr) {
  if (is.call(expr) && identical(expr[[1]], quote(`+`))) {
    c(.split_plus(expr[[2]]), .split_plus(expr[[3]]))
  } else {
    list(expr)
  }
}

# Quosures for one side of a faceting formula (`.` or empty -> none).
.side_quos <- function(side, env) {
  if (is.null(side) || identical(side, quote(.))) {
    return(list())
  }
  lapply(.split_plus(side), function(t) rlang::new_quosure(t, env))
}

# Facet quosures from what ggplot2's `as_facets_list()` takes for one set of
# variables: a list of quosures from `vars()` (ggplot2's and dplyr's are the
# same object), a character vector of column names, or a one-sided formula.
# A name is a column name as it stands, so a non-syntactic one such as
# `"my var"` or `"a-b"` is not parsed as code. A single string holding a `~`
# is read as a formula, as in ggplot2. NULL gives no variables.
.as_facet_quos <- function(x, arg, env) {
  if (is.null(x)) {
    return(list())
  }
  if (rlang::is_quosures(x)) {
    return(Filter(function(q) !rlang::quo_is_null(q), as.list(x)))
  }
  if (is.character(x) && length(x) == 1L && grepl("~", x, fixed = TRUE)) {
    x <- stats::as.formula(x, env = env)
  }
  if (rlang::is_formula(x)) {
    return(.side_quos(rlang::f_rhs(x), rlang::f_env(x)))
  }
  if (is.character(x) && !anyNA(x) && all(nzchar(x))) {
    return(lapply(x, function(nm) rlang::new_quosure(rlang::sym(nm), env)))
  }
  cli::cli_abort(
    "{.arg {arg}} must be a formula, {.fn vars} or a character vector of
      column names, not {.obj_type_friendly {x}}.",
    call = rlang::caller_env()
  )
}

# Translate a `scales=` argument into the resolve lattice (free => independent).
.apply_free <- function(plot, scales) {
  if (scales %in% c("free_x", "free")) {
    plot@resolve[["x"]] <- "independent"
  }
  if (scales %in% c("free_y", "free")) {
    plot@resolve[["y"]] <- "independent"
  }
  plot
}

#' Facet a plot into a grid of panels
#'
#' `facet_wrap()` lays panels out in a ribbon wrapped into `ncol`/`nrow`;
#' `facet_grid()` arranges them on a 2-D grid defined by a `rows ~ cols`
#' formula. Position scales are shared across panels by default (so axes align);
#' pass `scales = "free_x"`, `"free_y"`, or `"free"` to train them per panel.
#' Colour, size and the other non-position scales are shared too (one legend);
#' `resolve_scale(color = "independent")` gives each panel its own.
#'
#' @section Long strip labels:
#' A plain strip label wider than its strip wraps onto several lines, and the
#' strip grows to hold them (see `strip.clip` in [theme()]). The wrapping is
#' decided when the plot is compiled, from the width it is drawn at: its
#' `width` ([vplot()], 6 inches by default) or, in a composition, its cell's
#' share of the composition's width. A compiled scene is laid out once, so
#' the strips cannot grow later from the size an image is shown at; set the
#' `width` you render at. Some labels never wrap: rich labels (from a
#' labeller that returns them), the rotated row strips of `facet_grid()`,
#' labels with `strip.clip = "off"`, and labels whose wrapped strips would
#' take more than a quarter of the plot's height. Wrap those yourself with
#' `labeller = label_wrap_gen()` or a `"\n"` in the label.
#'
#' @param plot A [PlotSpec].
#' @param facets For `facet_wrap()`, the faceting variables: a one-sided
#'   formula such as `~ cyl` (one or more `+`-separated variables), [vars()]
#'   (`vars(cyl, gear)`) or a character vector of column names
#'   (`c("cyl", "gear")`). For `facet_grid()`, another name for `rows`, kept
#'   for code that names it. A column whose name is not syntactic is written
#'   in backticks in a formula or [vars()] (`` ~ `my var` ``), or as it
#'   stands in a character vector (`"my var"`); a character vector names
#'   columns, it is not parsed as code. A single string holding a `~`, such
#'   as `"am ~ cyl"`, is read as a formula, as in ggplot2.
#' @param rows,cols For `facet_grid()`, as in ggplot2: `rows` is a two-sided
#'   formula `rows ~ cols` (use `.` for no faceting on a side), or the row
#'   variables as [vars()] or a character vector of column names; `cols` the
#'   column variables as [vars()] or a character vector, when `rows` is not
#'   a formula. `scales`, `space` and `labeller` come after them, so name
#'   them.
#' @param ncol,nrow Number of columns/rows for `facet_wrap()`. With neither,
#'   the panels lie as ggplot2's `wrap_dims()` lays them out (three in a row,
#'   four in a 2 x 2 grid). The grid keeps only the columns its panels reach,
#'   as in ggplot2: two panels with `ncol = 3` lie in one row of two. With
#'   both, `ncol` sets the columns, and `ncol * nrow` below the number of
#'   panels is an error, as in ggplot2.
#' @param scales One of `"fixed"` (default), `"free_x"`, `"free_y"`, `"free"`.
#'   `"free_x"` frees the horizontal axis and `"free_y"` the vertical one, so
#'   under [coord_flip()] `"free_x"` frees the `y` scale, as in ggplot2.
#' @param space For `facet_grid()`, one of `"fixed"` (default: every panel the
#'   same size), `"free_x"`, `"free_y"` or `"free"`: a free direction sizes
#'   each column's width (each row's height) by the range of its scale, so one
#'   data unit takes the same room in every panel, as in ggplot2. Pair it with
#'   the matching free `scales`; with shared scales every range is the same.
#'   It cannot be combined with a theme `aspect.ratio` or [coord_polar()].
#' @param labeller How to label the facet strips: a labeller such as
#'   [label_both()], [label_value()] or [label_wrap_gen()], a named character
#'   vector looking values up (`c("4" = "Four")`), or a function from values to
#'   labels (see [as_labeller()]). The default, `NULL`, shows the values,
#'   several variables on one side joined by `", "`.
#' @return The modified [PlotSpec].
#' @seealso [labellers]
#' @examples
#' vplot(mtcars) |> mark_point(x = wt, y = mpg) |> facet_wrap(~cyl)
#' vplot(mtcars) |> mark_point(x = wt, y = mpg) |> facet_grid(am ~ cyl)
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg) |>
#'   facet_grid(vars(am), vars(cyl))
#'
#' # a column whose name is not syntactic
#' d <- data.frame(x = 1:4, y = 1:4, `fuel type` = c("a", "a", "b", "b"),
#'   check.names = FALSE)
#' vplot(d) |> mark_point(x = x, y = y) |> facet_wrap(vars(`fuel type`))
#' vplot(d) |> mark_point(x = x, y = y) |> facet_wrap("fuel type")
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg) |>
#'   facet_grid(am ~ cyl, labeller = label_both)
#' @export
facet_wrap <- function(
  plot,
  facets,
  ncol = NULL,
  nrow = NULL,
  scales = c("fixed", "free_x", "free_y", "free"),
  labeller = NULL
) {
  .check_plot(plot)
  scales <- rlang::arg_match(scales)
  labeller <- .as_facet_labeller(labeller)
  if (missing(facets)) {
    cli::cli_abort(
      "{.fn facet_wrap} needs {.arg facets}, e.g. {.code ~ cyl}."
    )
  }
  cols <- .as_facet_quos(facets, "facets", rlang::caller_env())
  if (!length(cols)) {
    cli::cli_abort(
      "{.fn facet_wrap} needs at least one variable, e.g. {.code ~ cyl}."
    )
  }
  plot@facet <- FacetSpec(
    type = "wrap",
    cols = cols,
    ncol = ncol,
    nrow = nrow,
    labeller = labeller
  )
  .apply_free(plot, scales)
}

#' @rdname facet_wrap
#' @export
facet_grid <- function(
  plot,
  rows = NULL,
  cols = NULL,
  scales = c("fixed", "free_x", "free_y", "free"),
  space = c("fixed", "free_x", "free_y", "free"),
  labeller = NULL,
  facets = NULL
) {
  .check_plot(plot)
  scales <- rlang::arg_match(scales)
  space <- rlang::arg_match(space)
  labeller <- .as_facet_labeller(labeller)
  env <- rlang::caller_env()
  rows_arg <- "rows"
  if (!is.null(facets)) {
    if (!is.null(rows)) {
      cli::cli_abort(
        "Give the row variables in {.arg rows} or {.arg facets}, not both."
      )
    }
    rows <- facets
    rows_arg <- "facets"
  }
  if (
    is.character(rows) && length(rows) == 1L && grepl("~", rows, fixed = TRUE)
  ) {
    rows <- stats::as.formula(rows, env = env)
  }
  # A formula holds both sides (`~ cyl` and `. ~ cyl` facet columns only).
  if (rlang::is_formula(rows)) {
    if (!is.null(cols)) {
      cli::cli_abort(
        "Give the column variables in the formula or {.arg cols}, not both."
      )
    }
    fenv <- rlang::f_env(rows)
    cols <- .side_quos(rlang::f_rhs(rows), fenv)
    rows <- .side_quos(rlang::f_lhs(rows), fenv)
  } else {
    rows <- .as_facet_quos(rows, rows_arg, env)
    cols <- .as_facet_quos(cols, "cols", env)
  }
  if (!length(rows) && !length(cols)) {
    cli::cli_abort(
      "{.fn facet_grid} needs a variable on at least one side of the formula."
    )
  }
  plot@facet <- FacetSpec(
    type = "grid",
    rows = rows,
    cols = cols,
    labeller = labeller,
    space = space
  )
  .apply_free(plot, scales)
}

#' Quote faceting variables
#'
#' `vars()` quotes the variables [facet_wrap()] and [facet_grid()] facet by,
#' as ggplot2's `vars()`: column names or expressions evaluated in the data.
#' A column whose name is not syntactic goes in backticks
#' (`` vars(`my var`) ``). A name given to an argument (`vars(Cylinders =
#' cyl)`) is the variable's name in the strip labels ([label_both()]). The
#' object is the same as ggplot2's and dplyr's `vars()`, so code ported from
#' ggplot2 works unchanged with either.
#'
#' @param ... Variables or expressions, evaluated in the data when the plot is
#'   drawn.
#' @return A list of quosures.
#' @examples
#' vplot(mtcars) |> mark_point(x = wt, y = mpg) |> facet_wrap(vars(cyl, am))
#' @export
vars <- function(...) rlang::quos(...)

#' Resolve scales as shared or independent across panels
#'
#' The scale-resolution lattice (after Vega-Lite): for each aesthetic, choose
#' whether faceted panels share one trained scale or train independent ones.
#' Every scale defaults to `"shared"`; `facet_*(scales = "free_*")` is sugar
#' for setting `x`/`y` to `"independent"`. `x` and `y` name the axes as drawn:
#' under [coord_flip()] `x = "independent"` frees the horizontal axis, which
#' shows the `y` aesthetic, as `scales = "free_x"` does in ggplot2.
#'
#' A non-position aesthetic (`color`, `fill`, `size`, `alpha`, `shape`, `linetype`,
#' `linewidth`, `pattern`, ...) set to `"independent"` is trained in each panel
#' from that panel's data alone, so each panel spends the whole palette or
#' range on its own values, and each panel gets its own legend, drawn **beside
#' its panel** (the guide position `"panel"`): right of each panel by default,
#' or on the side `theme(legend.position = )` names (left of, above or below
#' each panel, or inside it). Each column of panels (or row, for legends above
#' or below) gets a legend track as wide (tall) as its largest legend. To
#' collect them in the legend area instead, give the guide a position, e.g.
#' `guides(color = guide_legend(position = "right"))`; they are then titled
#' with the scale title and the panel's strip text (`"hp (cyl: 4)"`). Scales
#' left shared keep their single legend. `colour` is an alias for `color`;
#' `fill` is its own scale. A plot with a single panel ignores the setting.
#'
#' @param plot A [PlotSpec].
#' @param ... Named arguments mapping an aesthetic (`x`, `y`, `color`, `size`,
#'   ...) to `"shared"` or `"independent"`.
#' @return The modified [PlotSpec].
#' @examples
#' vplot(mtcars) |> mark_point(x = wt, y = mpg) |> facet_wrap(~cyl) |>
#'   resolve_scale(y = "independent")
#'
#' # one colour legend beside each panel
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, color = factor(gear)) |>
#'   facet_wrap(~cyl) |>
#'   resolve_scale(color = "independent")
#'
#' # the per-panel legends collected on the right instead
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, color = factor(gear)) |>
#'   facet_wrap(~cyl) |>
#'   resolve_scale(color = "independent") |>
#'   guides(color = guide_legend(position = "right"))
#' @export
resolve_scale <- function(plot, ...) {
  .check_plot(plot)
  args <- list(...)
  nms <- names(args)
  if (length(args) && (is.null(nms) || any(!nzchar(nms)))) {
    cli::cli_abort(
      "All arguments to {.fn resolve_scale} must be named, e.g. {.code resolve_scale(y = \"independent\")}."
    )
  }
  # British spellings name the same scales.
  nms <- .resolve_aes_names(nms)
  valid <- c("x", "y", .aes_legend_keys())
  bad <- setdiff(nms, valid)
  if (length(bad)) {
    cli::cli_abort(c(
      "{.fn resolve_scale} only accepts the {.val {valid}} aesthetic{?s}.",
      i = "Unknown aesthetic{?s}: {.val {bad}}."
    ))
  }
  for (k in seq_along(nms)) {
    plot@resolve[[nms[[k]]]] <- rlang::arg_match0(
      args[[k]],
      c("shared", "independent"),
      arg_nm = nms[[k]]
    )
  }
  plot
}

.resolve_aes_names <- function(nms) {
  alias <- c(
    colour = "color",
    edge_colour = "edge_color"
  )
  hit <- nms %in% names(alias)
  nms[hit] <- unname(alias[nms[hit]])
  nms
}

# The resolution for an aesthetic ("shared" unless set otherwise).
.resolve_for <- function(spec, aesthetic) {
  spec@resolve[[aesthetic]] %||% "shared"
}

# Is each position aesthetic's scale free across panels (`c(x =, y =)`)? The
# resolve lattice (`scales =`) names the axes as drawn, so under coord_flip(),
# whose horizontal axis shows y, a free x axis frees the y aesthetic and a
# free y axis the x one, as ggplot2's `CoordFlip$setup_layout()` swaps the
# layout's scale columns.
.free_position_aes <- function(spec) {
  free <- c(
    x = .resolve_for(spec, "x") == "independent",
    y = .resolve_for(spec, "y") == "independent"
  )
  if (identical(.coord_of(spec)@kind, "flip")) {
    free <- c(x = free[["y"]], y = free[["x"]])
  }
  free
}

# Is `spec` faceted with facet_grid()?
.is_grid_facet <- function(spec) {
  f <- spec@facet
  !is.null(f) && identical(f@type, "grid")
}

# The facet_grid() side along which a free position aesthetic's scale is
# shared: a column ("c") for the aesthetic on the horizontal axis, a row ("r")
# for the one on the vertical axis (x and y swap under coord_flip()).
.free_grid_side <- function(spec, aesthetic) {
  flip <- identical(.coord_of(spec)@kind, "flip")
  if (xor(identical(aesthetic, "x"), flip)) "c" else "r"
}
