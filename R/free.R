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
#' of every cell beside it, and its axis titles sit at the outer edge of
#' those shared tracks. `free()` loosens that for one cell, as patchwork's
#' `free()` does.
#'
#' @param x A plot ([vplot()]) or a composition ([concat()] and friends). A
#'   freed composition is laid out on its cell as one block. A spacer
#'   ([plot_spacer()]) is returned as it is.
#' @param type What to free:
#'   * `"panel"` (the default): the cell's panel no longer aligns with its
#'     neighbours' on the freed sides. Freed on all four sides, it is laid
#'     out on its whole cell area (axis tracks included) as a plot on its
#'     own, and its neighbours stay aligned with each other. Freed on some
#'     sides only, a plot keeps its panel edges aligned on the other sides,
#'     and on each freed side its panel reaches to the edge of its cell area
#'     less its own axis, titles and legend there, which take no room in
#'     the tracks its neighbours share: `vconcat(a, free(b, side = "l"))`
#'     lines up the right edges of `a`'s and `b`'s panels, and `b`'s left
#'     edge sits next to its own y axis. Its panel then takes the share of
#'     the grid a panel gets less its own tracks on the freed sides, so it
#'     may come out smaller than its neighbours', as in patchwork. Where
#'     that would leave it less than the least panel size, its share grows
#'     out of the other rows' or columns' panels, down to their own least
#'     size and keeping the ratio of their `widths` or `heights`, before the
#'     composition leaves out titles or labels for it. On a larger page it
#'     keeps growing from there, at half the rate of the other panels, until
#'     its share of the grid catches up with theirs, so it grows with the
#'     page rather than sitting at the least size while they take the room.
#'   * `"label"`: the panel stays aligned, but the axis title on each freed
#'     side sits next to the cell's own tick labels, not at the outer edge
#'     of the tracks its neighbours' wider labels take.
#'   * `"space"`: the panel stays aligned, but the axis (tick labels and
#'     title) on each freed side takes no room in the tracks it shares with
#'     its neighbours: they are sized by the other cells, and the axis
#'     reaches past them into the room beside them. Nothing keeps it clear
#'     of what lies there: it can draw over the neighbouring cell's panel,
#'     or, on a cell at the edge of the grid, past the figure margin and off
#'     the page.
#'
#'   `"label"` and `"space"` act on the cell's outermost axis on each side.
#'   A cell laid out on its own block of the grid is not changed by them,
#'   for example a polar, map or fixed-aspect plot, a plot without layers, a
#'   marginal plot beside a secondary axis on its side, a marginal plot
#'   freed with `type = "panel"` on some sides, or a nested composition. A
#'   plot whose `design` area spans several rows or columns takes such a
#'   block when it is freed with `"label"` or `"space"`; freed with
#'   `"panel"` on some sides, it stays aligned on the others.
#' @param side The sides to free, any of `"t"`, `"r"`, `"b"` and `"l"` in
#'   one string. Sides freed over several `free()` calls combine, and a
#'   cell may free some sides with one type and others with another. A
#'   composition (a plot with insets included) freed with `type = "panel"`
#'   must be freed on all four sides (`"trbl"`, the default): freeing some
#'   of its sides only is an error.
#' @return A freed cell, for [concat()], [hconcat()], [vconcat()] or
#'   [wrap_plots()]. Drawn on its own it is `x`. The settings are kept per
#'   side: freeing other sides of a freed cell adds them, and freeing a side
#'   `x` already frees replaces that side's setting, with a warning, as in
#'   patchwork. `free()` acts on the cells of a composition only: a freed
#'   plot an inset is placed on (`inset(free(x), p)`) or placed as an inset
#'   is drawn as `x`.
#' @examples
#' a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
#' b <- vplot(mtcars) |>
#'   mark_point(x = hp, y = disp * 1000) |>
#'   labs(y = "displacement (a long title)")
#' # b's long y labels push a's panel right ...
#' vconcat(a, b)
#' # ... unless b is freed
#' vconcat(a, free(b))
#' # b's panel free on the left only: the right edges still line up
#' vconcat(a, free(b, side = "l"))
#' # a's y title next to its own labels, the panels still aligned
#' vconcat(free(a, "label", "l"), b)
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
# A plot may free its panel on some sides only: it lays out those sides
# itself and stays aligned on the others (`.free_own()`). A composition
# freed so would need its own grid solved into the part of the shared grid
# its panels cover, so it is freed on all four sides or none.
.free_unwrap <- function(cell, i, call = rlang::caller_env()) {
  st <- cell@settings
  panel <- names(st)[st == "panel"]
  partial <- length(panel) > 0L && !all(c("t", "r", "b", "l") %in% panel)
  if (partial && S7::S7_inherits(cell@plot, PlotComposition)) {
    cli::cli_abort(
      c(
        "Argument {i} is a composition (or a plot with insets) freed on side{?s} {.val {panel}} only.",
        "x" = paste(
          "{.code free(type = \"panel\")} on some sides only applies to",
          "plots; a composition freed on some sides is not supported",
          "(patchwork allows it)."
        ),
        "i" = "Free all four sides ({.code side = \"trbl\"})."
      ),
      call = call
    )
  }
  st
}

# Is cell `i` of composition `comp` freed with `type = "panel"` on all four
# sides (`free()`)? It is then an opaque block of the aligned grid
# (`.comp_cell_modes()`). A cell freed so on some sides only stays aligned
# and lays out those sides itself (`.free_own()`).
.free_panel <- function(comp, i) {
  st <- if (i <= length(comp@free)) comp@free[[i]]
  all(c("t", "r", "b", "l") %in% names(st)[st == "panel"])
}

# The sides (t, r, b, l, a logical vector) cell `i` of composition `comp`
# frees with `type = "panel"` while it stays aligned on the others
# (`free()`): on those it lays out its own tracks inside its area instead
# of sharing the grid's (`.comp_cell_tracks()`). All FALSE for a cell
# freed on all four sides, which is a block.
.free_own <- function(comp, i) {
  own <- c(t = FALSE, r = FALSE, b = FALSE, l = FALSE)
  st <- if (i <= length(comp@free)) comp@free[[i]]
  if (.free_panel(comp, i)) {
    return(own)
  }
  own[intersect(names(own), names(st)[st == "panel"])] <- TRUE
  own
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
