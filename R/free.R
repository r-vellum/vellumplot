#' @include concat.R
NULL

# A plot or composition wrapped by `free()`: the plot (`plot`) and its free
# settings, one type per side (`settings`, named by side letter). A
# composition takes the plot in its place and keeps the settings
# (`.collect_plots()`); drawn on its own it is its plot.
FreeCell <- S7::new_class(
  "FreeCell",
  package = "vellumplot",
  properties = list(
    plot = S7::class_any,
    settings = S7::class_character
  )
)

#' Free a composition cell from the alignment of its neighbours
#'
#' In a composition the panels of neighbouring cells line up: their axis and
#' title tracks are shared, so a cell with long tick labels moves the panel
#' of every cell beside it. `free()` takes a cell out of that alignment: it is
#' laid out on its whole cell area (axis tracks included) as a plot on its
#' own, and its neighbours stay aligned with each other. This is patchwork's
#' `free()`.
#'
#' @param x A plot ([vplot()]) or a composition ([concat()] and friends). A
#'   freed composition is laid out on its cell as one block. A spacer
#'   ([plot_spacer()]) is returned as it is.
#' @param type What to free. Only `"panel"` (the default) is supported:
#'   the cell's panel no longer aligns with its neighbours'. patchwork's
#'   `"label"` (axis titles beside the cell's own tick labels) and `"space"`
#'   (axes that take no room) are not supported yet.
#' @param side The sides to free, any of `"t"`, `"r"`, `"b"` and `"l"` in
#'   one string. A cell freed with `type = "panel"` must be freed on all four
#'   sides (`"trbl"`, the default), possibly over several `free()` calls;
#'   freeing some sides only is not supported yet.
#' @return A freed cell, for [concat()], [hconcat()], [vconcat()] or
#'   [wrap_plots()]. Drawn on its own it is `x`. Freeing a side `x` already
#'   frees replaces that side's setting, with a warning, as in patchwork.
#' @examples
#' a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
#' b <- vplot(mtcars) |>
#'   mark_point(x = hp, y = disp * 1000) |>
#'   labs(y = "displacement (a long title)")
#' # b's long y labels push a's panel right ...
#' vconcat(a, b)
#' # ... unless b is freed
#' vconcat(a, free(b))
#' @export
free <- function(x, type = c("panel", "label", "space"), side = "trbl") {
  # (a spacer has nothing to free, as in patchwork)
  if (S7::S7_inherits(x, Spacer)) {
    return(x)
  }
  base <- .free_plot(x)
  if (
    !S7::S7_inherits(base, PlotSpec) &&
      !S7::S7_inherits(base, PlotComposition)
  ) {
    cli::cli_abort(
      c(
        "{.arg x} must be a plot or a composition.",
        "x" = "It is {.obj_type_friendly {x}}."
      )
    )
  }
  type <- rlang::arg_match(type)
  if (!identical(type, "panel")) {
    cli::cli_abort(
      c(
        "{.code free(type = \"{type}\")} is not supported yet.",
        "i" = "Use {.code type = \"panel\"}."
      )
    )
  }
  if (
    !rlang::is_string(side) ||
      !nzchar(side) ||
      grepl("[^trbl]", tolower(side))
  ) {
    cli::cli_abort(
      "{.arg side} must be one string of the letters t, r, b and l."
    )
  }
  sides <- unique(strsplit(tolower(side), "")[[1]])
  settings <- stats::setNames(rep(type, length(sides)), sides)
  old <- if (S7::S7_inherits(x, FreeCell)) x@settings else character()
  overlap <- names(old) %in% sides
  if (any(overlap)) {
    cli::cli_warn("Overwriting free settings for {names(old)[overlap]}")
    old <- old[!overlap]
  }
  FreeCell(plot = base, settings = c(settings, old))
}

# The plot of `x`, unwrapped when it is a freed cell (`free()`): where a
# cell is not aligned (an inset, a serialized spec), freeing it changes
# nothing.
.free_plot <- function(x) {
  if (S7::S7_inherits(x, FreeCell)) x@plot else x
}

# The plot a composition draws for freed cell `cell` (`FreeCell`), and its
# free settings, which the composition keeps per cell (`.collect_plots()`).
# A freed panel must be free on all four sides: a cell opaque in one
# direction and merged in the other is not designed yet.
.free_unwrap <- function(cell, i, call = rlang::caller_env()) {
  st <- cell@settings
  panel <- names(st)[st == "panel"]
  if (length(panel) && !all(c("t", "r", "b", "l") %in% panel)) {
    cli::cli_abort(
      c(
        "Argument {i} is freed on side{?s} {.val {panel}} only.",
        "x" = "{.code free(type = \"panel\")} on some sides only is not supported yet.",
        "i" = "Free all four sides ({.code side = \"trbl\"})."
      ),
      call = call
    )
  }
  st
}

# Is cell `i` of composition `comp` freed with `type = "panel"`
# (`free()`)? It is then an opaque block of the aligned grid
# (`.comp_cell_modes()`).
.free_panel <- function(comp, i) {
  st <- if (i <= length(comp@free)) comp@free[[i]]
  any(st == "panel")
}

S7::method(.as_vellum_scene, FreeCell) <- function(x, ...) {
  vellum::as_vellum_scene(x@plot, ...)
}

S7::method(print, FreeCell) <- function(x, ...) {
  .display_plot(x@plot)
  invisible(x)
}

S7::method(plot, FreeCell) <- function(x, y, ...) {
  .display_plot(x@plot)
  invisible(x)
}
