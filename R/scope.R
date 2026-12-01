#' @include classes.R
NULL

#' Name scopes: one value for every viewport name and key prefix
#'
#' A plot drawn as part of something larger (a composition cell, an inset, a
#' table's sparkline, a plot drawn as a mark) must name its viewports and key
#' its marks so they stay unique across the figure. One *scope* value says
#' where a plot (or a composition) sits, and one function, `.scope_name()`,
#' turns it into every name; `.scope_unit()` gives the matching key prefix and
#' panel `cell` meta. The caller that places a plot builds its scope and passes
#' it down: `.draw_plot()`, `.plan_plot()`, `.draw_subplot_aligned()`,
#' `.draw_composition()` and `.compile_composition_independent()` all take it
#' as an argument. Nothing is handed over through a global.
#'
#' A scope is a list of class `vellumplot_scope`:
#'
#' * `path`: the segments naming the plot, outermost first. Empty for a lone
#'   plot and for the top-level composition.
#' * `shared`: the condition tags two plots of the figure share
#'   (`.comp_shared_cond_tags()`), which the plot prefixes with its unit
#'   (VP-75). Built once by the root and inherited by every child.
#' * a composition's scope also carries `plots` (one entry per
#'   `comp@plots`: the scope of a cell, of a nested composition, or `NULL`
#'   for a spacer) and `insets` (one per `comp@insets`), all worked out by
#'   `.comp_scope()` in one walk from the root.
#'
#' The segments, and the names they give:
#'
#' * `cell-<k>`: a composition cell, numbered depth first across the whole
#'   figure in the order the compiler draws them (nested compositions in
#'   place; spacers and insets are not cells), and a table's sparkline,
#'   numbered in row-major order. Cells are figure-wide, so a cell's path
#'   starts at its cell: `cell-3-panel-1-1`, `cell-3-axis-x-1`,
#'   `cell-3-legend`, keys `cell-3:p1-1:l1:3`.
#' * `inset-<j>`: an inset, under the first cell of the composition it
#'   belongs to (`<j>` counts the insets scoped to that cell, in the order
#'   the compositions are entered). The inset's wrapper viewport takes the
#'   scope's own name, `cell-1-inset-1` (VP-246; before, a bare `inset-<k>`
#'   repeated from cell to cell), and its plot names `cell-1-inset-1-panel-1-1`,
#'   keys `cell-1:inset-1:p1-1:l1:3` (VP-182, VP-191).
#' * `comp-<n>`: a nested composition, numbered depth first across the
#'   figure (the top-level composition has no segment). It names only what
#'   the composition draws itself, its collected legend: `comp-2-legend`
#'   (VP-244; before, two nested compositions each collecting a legend both
#'   drew a `legend`). Its cells keep their own figure-wide `cell-<k>` paths.
#' * `mark-<m>`: a plot drawn as a mark (`annotate("grob", grob = <plot>)`),
#'   under its host's scope, numbered in draw order within the host:
#'   `mark-1-panel-1-1` in a lone plot, `cell-2-mark-1-panel-1-1` and keys
#'   `cell-2:mark-1:l1:3` in a cell (VP-257; before, it repeated its host's
#'   names, `plot`, `panel-1-1`, `legend`, and its keys were not scoped).
#'
#' Viewport names join the path with `-` and put it in front of the plain
#' name (`.scope_name()`); key prefixes and the panel `cell` meta join it
#' with `:` (`.scope_unit()`). An empty path leaves every name as a lone
#' plot's.
#'
#' Inside a plot the mark emitters and guide drawers read the scope of the
#' plot being drawn from `.mark_ctx$scope`, set once at the plot boundary
#' (`.set_interaction_ctx()`) from the scope argument; R-17 replaces that
#' last ambient binding with the per-plot draw context.
#' @name vellumplot-scope
#' @keywords internal
#' @noRd
NULL

# A scope with the given path (see above).
.scope <- function(path = character(), shared = NULL) {
  structure(list(path = path, shared = shared), class = "vellumplot_scope")
}

# The scope of a lone plot or a top-level composition / table.
.scope_root <- function(shared = NULL) .scope(character(), shared)

# A child scope: `seg` appended to `scope`'s path (an inset under its cell, a
# mark-plot under its host).
.scope_child <- function(scope, seg) {
  scope <- scope %||% .scope_root()
  .scope(c(scope$path, seg), scope$shared)
}

# A composition cell's scope, "cell-<k>" (figure-wide, so not under its
# composition's path).
.scope_cell <- function(scope, k) {
  .scope(sprintf("cell-%d", k), (scope %||% .scope_root())$shared)
}

# An inset's scope, "cell-<k>:inset-<j>": the `j`-th inset scoped to cell `k`.
.scope_inset <- function(k, j) {
  .scope(c(sprintf("cell-%d", k), sprintf("inset-%d", j)))
}

# The scope of the `m`-th plot drawn as a mark in the plot of scope `scope`,
# "mark-<m>" under it.
.scope_mark <- function(scope, m) .scope_child(scope, sprintf("mark-%d", m))

# A nested composition's scope, "comp-<n>".
.scope_comp <- function(n) .scope(sprintf("comp-%d", n))

# The scope's key unit ("cell-2", "cell-1:inset-1"): the prefix of its mark
# keys and the `cell` meta of its panels; NULL for an empty path.
.scope_unit <- function(scope) {
  path <- scope$path
  if (!length(path)) NULL else paste(path, collapse = ":")
}

# THE naming function: the viewport name `name` takes in `scope`
# ("panel-1-1" -> "cell-2-inset-1-panel-1-1"); unchanged for an empty path.
# `name = NULL` gives the scope's own name ("cell-1-inset-1", an inset's
# wrapper viewport).
.scope_name <- function(scope, name = NULL) {
  path <- scope$path
  if (!length(path)) {
    return(name)
  }
  paste(c(path, name), collapse = "-")
}

# Is the scope a composition cell's (its last segment "cell-<k>")? An inset or
# a mark-plot is not, so the overrun warning calls it a plot.
.scope_is_cell <- function(scope) {
  n <- length(scope$path)
  n > 0L && startsWith(scope$path[[n]], "cell-")
}

# The scope of the plot being drawn (`.mark_ctx$scope`, set at the plot
# boundary), for the drawers that are not handed one: a lone plot's when none
# is set.
.plot_scope <- function() .mark_ctx$scope %||% .scope_root()

# A composition's scope with the scopes of everything in it worked out
# (`plots`, `insets`, see above), from the top-level composition down: cells
# numbered depth first, each composition's insets scoped to the next cell to
# be numbered as it is entered, nested compositions numbered "comp-<n>" in
# the same walk. `.composition_units()` reads the same walk, so the ids the
# interaction model gives a cell or an inset are the ones its marks carry.
# The condition tags two units share (VP-75) are stamped on every scope.
.comp_scope <- function(comp) {
  st <- new.env(parent = emptyenv())
  st$cells <- 0L
  st$comps <- 0L
  st$used <- integer(0)
  walk <- function(cp, sc) {
    if (length(cp@insets)) {
      first <- st$cells + 1L
      key <- as.character(first)
      j0 <- if (key %in% names(st$used)) st$used[[key]] else 0L
      st$used[[key]] <- j0 + length(cp@insets)
      sc$insets <- lapply(j0 + seq_along(cp@insets), function(j) {
        .scope_inset(first, j)
      })
    }
    sc$plots <- lapply(cp@plots, function(p) {
      if (S7::S7_inherits(p, PlotComposition)) {
        # (numbered before its children: pre-order, as cells are)
        st$comps <- st$comps + 1L
        own <- .scope_comp(st$comps)
        walk(p, own)
      } else if (S7::S7_inherits(p, PlotSpec)) {
        st$cells <- st$cells + 1L
        .scope_cell(NULL, st$cells)
      }
    })
    sc
  }
  scope <- walk(comp, .scope_root())
  shared <- .comp_shared_cond_tags(
    lapply(.scope_units(comp, scope), `[[`, "plot")
  )
  .scope_stamp(scope, shared)
}

# Every plot of a composition a host addresses on its own, with its scope, in
# compile order: the leaf cells (nested compositions depth first), then each
# composition's insets after its plots. `list(plot, scope)` each.
.scope_units <- function(comp, scope) {
  out <- list()
  for (i in seq_along(comp@plots)) {
    p <- comp@plots[[i]]
    if (S7::S7_inherits(p, PlotComposition)) {
      out <- c(out, .scope_units(p, scope$plots[[i]]))
    } else if (S7::S7_inherits(p, PlotSpec)) {
      out <- c(out, list(list(plot = p, scope = scope$plots[[i]])))
    }
  }
  for (k in seq_along(comp@insets)) {
    out <- c(
      out,
      list(list(plot = comp@insets[[k]]$plot, scope = scope$insets[[k]]))
    )
  }
  out
}

# `scope` and everything under it with `shared` condition tags.
.scope_stamp <- function(scope, shared) {
  if (is.null(scope)) {
    return(NULL)
  }
  scope$shared <- shared
  if (length(scope$plots)) {
    scope$plots <- lapply(scope$plots, .scope_stamp, shared = shared)
  }
  if (length(scope$insets)) {
    scope$insets <- lapply(scope$insets, .scope_stamp, shared = shared)
  }
  scope
}
