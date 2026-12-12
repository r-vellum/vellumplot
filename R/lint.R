#' @include seam.R compile-resolve.R
NULL

# A discrete legend beyond this many levels is not readable as a legend.
.LINT_MAX_LEGEND <- 24L

# Legend-bearing aesthetics whose *discrete* trained scales get grammar-level
# lint (position scales are not legends; continuous ones get a colour bar, not a
# per-level key).
.LINT_LEGEND_AES <- c(
  "color",
  "fill",
  "shape",
  "pattern",
  "linetype",
  "edge_color",
  "edge_linetype"
)

# What the grammar rules need from a plot's trained scales, and nothing else.
#
# Grammar rules live in vellum's registry, which hands a rule the resolved
# *scene* -- right for a geometric rule, and not enough for one about the
# encoding. So `.draw_plot()` leaves this on the scene. It is deliberately a
# summary rather than the scales themselves and emphatically not the spec: the
# levels of the legend-bearing scales come to a couple of kilobytes, where a
# `PlotSpec` for 50k rows is well over a megabyte and would keep the whole data
# frame alive for as long as anyone held the scene. `title` is the scale's
# plain-text title from the plot's titles record (.plot_titles), so a rule that
# names the encoding names it as the legend does.
.lint_scales_summary <- function(scales, titles = NULL) {
  out <- lapply(.LINT_LEGEND_AES, function(a) {
    sc <- scales[[a]]
    if (is.null(sc) || !identical(sc$type, "discrete")) {
      return(NULL)
    }
    list(
      type = sc$type,
      levels = as.character(sc$levels),
      title = titles$text[[a]] %||% a
    )
  })
  names(out) <- .LINT_LEGEND_AES
  out[!vapply(out, is.null, logical(1))]
}

# The summary a compiled plot's scene carries, or NULL. A scene that did not
# come from a vellumplot plot has none, which is how these rules stay silent
# on other people's scenes. A composition or table carries its cells'
# summaries instead (`.lint_cells()`).
.lint_scales <- function(scene) {
  attr(scene, "vellumplot_lint_scales", exact = TRUE)
}

# What a composition or table leaves on its scene for the grammar rules:
# the summary of each plot drawn (`cells`, each `unit`, its scope
# name, and its `scales`), and the key counts of each collected legend
# (`legends`), from the compile context's lint group (R/context.R). Cells
# and insets report ("cell-2", "cell-1-inset-1"); a plot drawn as a mark does
# not, as in a lone plot. A composition of one cell (an `inset()` base) names
# its cell as a lone plot is named, with no unit. A plot drawn twice reports
# once.
.lint_cells <- function(ctx) {
  is_mark <- function(sc) any(startsWith(sc$path, "mark-"))
  cells <- Filter(
    function(u) length(u$scope$path) && !is_mark(u$scope),
    ctx$lint$cells
  )
  units <- vapply(cells, function(u) .scope_name(u$scope), character(1))
  keep <- !duplicated(units, fromLast = TRUE)
  cells <- cells[keep]
  units <- units[keep]
  base <- vapply(cells, function(u) .scope_is_cell(u$scope), NA)
  if (sum(base) == 1L) {
    units[base] <- NA_character_
  }
  list(
    cells = Map(
      function(unit, u) list(unit = if (!is.na(unit)) unit, scales = u$scales),
      units,
      cells
    ),
    legends = ctx$lint$legends
  )
}

# The plots a scene's grammar rules report on: a lone plot (no `unit`) or a
# composition's or table's cells and insets.
.lint_units <- function(scene) {
  one <- .lint_scales(scene)
  if (!is.null(one)) {
    return(list(list(unit = NULL, scales = one)))
  }
  attr(scene, "vellumplot_lint_cells", exact = TRUE)$cells
}

# The keys a collected legend guide draws: its levels for a keyed legend,
# its breaks for a size or alpha legend of a continuous scale, none for a
# colour bar or steps.
.lint_guide_keys <- function(g) {
  if (g$kind %in% c("color_continuous", "color_steps", "color_bivariate")) {
    return(0L)
  }
  length(g$sc$levels %||% g$sc$legend_labels %||% g$sc$legend_breaks)
}

# How many other cells a shared finding's message names before it counts
# the rest.
.LINT_MAX_CELLS <- 3L

# One grammar rule's findings: `test(sc, aes)` gives the message for one
# trained-scale summary, or NULL. Not built with `vellum::vl_lint_finding()`:
# that is vectorised over rows of the node table and these findings are about
# a scale, which has no node and no box (vellum fills the geometry columns
# with NA). The node is `scale:<aes>`, under its cell's or inset's name in a
# composition or table (`cell-2/scale:color`, `cell-1-inset-1/scale:color`),
# so `vl_lint(exclude=)` accepts one cell's finding. The name is the cell's
# whatever the other cells report: a finding several cells share keeps one
# row per cell (so excluding one cell leaves the others), collapsed in the
# message, which names the other cells (the first few, then a count).
.lint_scale_findings <- function(scene, rule, severity, test) {
  rows <- list()
  for (u in .lint_units(scene)) {
    for (aes in names(u$scales)) {
      msg <- test(u$scales[[aes]], aes)
      if (!is.null(msg)) {
        rows[[length(rows) + 1L]] <- list(
          unit = u$unit %||% NA_character_,
          aes = aes,
          message = msg
        )
      }
    }
  }
  if (!length(rows)) {
    return(NULL)
  }
  key <- vapply(rows, function(r) paste(r$aes, r$message), character(1))
  units <- vapply(rows, `[[`, character(1), "unit")
  out <- lapply(seq_along(rows), function(i) {
    r <- rows[[i]]
    if (is.na(r$unit)) {
      return(data.frame(
        rule = rule,
        severity = severity,
        node = paste0("scale:", r$aes),
        message = r$message,
        stringsAsFactors = FALSE
      ))
    }
    others <- setdiff(stats::na.omit(units[key == key[i]]), r$unit)
    also <- if (length(others)) {
      shown <- utils::head(others, .LINT_MAX_CELLS)
      more <- length(others) - length(shown)
      paste0(
        " (the same in ",
        paste(shown, collapse = ", "),
        if (more) sprintf(" and %d more", more),
        ")"
      )
    }
    data.frame(
      rule = rule,
      severity = severity,
      node = paste0(r$unit, "/scale:", r$aes),
      message = paste0(r$unit, ": ", r$message, also),
      stringsAsFactors = FALSE
    )
  })
  do.call(rbind, out)
}

# Grammar-aware rules: findings vellum cannot see because they are about the
# *encoding* rather than the resolved geometry. Registered from `.onLoad()`, so
# `vellum::vl_lint()` on a compiled plot reports them alongside the geometric
# ones without going through `plot_lint()` at all.
.register_lint_rules <- function() {
  vellum::vl_lint_rule(
    "single_level_scale",
    function(scene, nodes, ctx) {
      .lint_scale_findings(
        scene,
        "single_level_scale",
        "note",
        function(sc, aes) {
          if (length(sc$levels) == 1L) {
            sprintf(
              "The %s scale has a single level (%s): the encoding conveys nothing and its legend is redundant.",
              aes,
              sc$levels[1]
            )
          }
        }
      )
    },
    "A discrete encoding has one level, so it encodes nothing.",
    tags = "grammar"
  )

  vellum::vl_lint_rule(
    "legend_overflow",
    function(scene, nodes, ctx) {
      rbind(
        .lint_scale_findings(
          scene,
          "legend_overflow",
          "warning",
          function(sc, aes) {
            k <- length(sc$levels)
            if (k > .LINT_MAX_LEGEND) {
              sprintf(
                "The %s scale has %d levels: a legend that long is unreadable -- consider binning, faceting, or direct labels.",
                aes,
                k
              )
            }
          }
        ),
        .lint_collected_overflow(scene)
      )
    },
    "A discrete encoding has more levels than a legend can show.",
    tags = "grammar"
  )

  vellum::vl_lint_rule(
    "undeclared_selection",
    function(scene, nodes, ctx) .lint_undeclared_selections(scene),
    "An interaction uses a selection the plot declares nowhere.",
    tags = "grammar"
  )
}

# undeclared_selection: a selection a `condition()`, `filter_by()` or
# `bind_scale()` uses that the plot (or its composition) declares nowhere,
# left on the scene by the PlotSpec and PlotComposition compiles. The node is
# `selection:<name>`, one per name, plot-wide like the selection itself.
.lint_undeclared_selections <- function(scene) {
  msgs <- .undeclared_selection_messages(
    attr(scene, "vellumplot_lint_selections", exact = TRUE) %||% list()
  )
  if (!length(msgs)) {
    return(NULL)
  }
  data.frame(
    rule = "undeclared_selection",
    severity = "warning",
    node = paste0("selection:", vapply(msgs, `[[`, "", "name")),
    message = paste(
      vapply(msgs, `[[`, "", "message"),
      vapply(msgs, `[[`, "", "hint")
    ),
    stringsAsFactors = FALSE
  )
}

# legend_overflow on a composition's collected legend (`guides = "collect"`),
# whose keys are those of every guide it pooled: too many in all, though no
# one guide is (that guide's own scale would report it). The node is the
# legend's viewport name ("legend", "comp-2-legend").
.lint_collected_overflow <- function(scene) {
  legends <- attr(scene, "vellumplot_lint_cells", exact = TRUE)$legends
  out <- lapply(legends, function(l) {
    n <- sum(l$keys)
    if (n <= .LINT_MAX_LEGEND || any(l$keys > .LINT_MAX_LEGEND)) {
      return(NULL)
    }
    data.frame(
      rule = "legend_overflow",
      severity = "warning",
      node = l$name,
      message = sprintf(
        "The collected legend has %d keys across %d guides: a legend that long is unreadable -- consider collecting fewer guides, binning, or direct labels.",
        n,
        length(l$keys)
      ),
      stringsAsFactors = FALSE
    )
  })
  do.call(rbind, out)
}

#' Lint a plot for legibility and accessibility problems
#'
#' `plot_lint()` compiles a plot and reports the design problems a static render
#' hides from a green test suite: text too small to read, colour contrast below
#' the WCAG threshold, two palette colours a colour-blind reader cannot tell
#' apart, labels that overlap or fall off the panel, and grammar-level mistakes
#' such as an encoding with a single level, a legend too long to read, or an
#' interaction ([condition()], [filter_by()], [bind_scale()]) that uses a
#' selection the plot never declares (in a composition, any cell or inset may
#' declare it). It is
#' the "flag it" step of the accessibility workflow — pair it with
#' `render_plot(cvd = )` to *see* a failing palette and [scale_pattern()] /
#' [pattern_hatch()] to *fix* it with a redundant non-colour encoding.
#'
#' The geometric rules come from the engine's [vellum::vl_lint()], which judges
#' them in resolved device pixels. The grammar rules are registered into the same
#' registry by vellumplot, so they are not special: [vellum::vl_lint_rules()]
#' lists them, `rules =` selects them, and `vellum::vl_lint()` on a compiled plot
#' reports them too. Findings are returned most-severe first.
#'
#' Because every finding carries the box it refers to,
#' [vellum::vl_lint_overlay()] can draw the report onto the plot, and
#' [vellum::vl_lint_assert()] can fail a test on it.
#'
#' On a composition or table the grammar rules report on each cell and inset,
#' naming it in the node (`cell-2/scale:color`, `cell-1-inset-1/scale:color`,
#' the viewport prefix), so `exclude = "cell-2/scale:color"` accepts that
#' cell's finding and leaves the others. A finding's node is the same however
#' many cells share it: each cell keeps its row, and the message names the
#' other cells with the same finding (the first few, then a count). A
#' composition of one cell (an [inset()] base) names its plot's findings as the
#' plot alone does (`scale:color`). Under `guides = "collect"`
#' `legend_overflow` also judges the collected legend as a whole (node
#' `legend`): too many keys in all, though no one scale has too many. Plots
#' drawn as marks are not linted, as in a lone plot.
#'
#' @param x A [PlotSpec] (or anything [vellum::as_vellum_scene()] accepts).
#' @param ... Passed to [vellum::vl_lint()]: `rules`, `exclude`, `severity`,
#'   `cvd`, `min_text_pt`, `max_overplot` and the rest of the thresholds. A
#'   grammar finding's `exclude` name is its node: `scale:color` on a plot,
#'   `cell-2/scale:color` for a composition or table cell (the same however
#'   many cells share the finding).
#' @param min_text_px Minimum legible text height in pixels (default `7`); text
#'   below it is flagged.
#' @param min_contrast Minimum acceptable contrast ratio between a mark and its
#'   background (default `3`, the WCAG AA threshold for graphical objects).
#' @return A data frame (class `vellum_lint`) with one row per finding: `rule`,
#'   `severity` (`"warning"`/`"note"`), `node`, a human `message`, and the
#'   device-px box `x0`/`y0`/`x1`/`y1` — `NA` for a grammar finding, which is
#'   about a scale and so has no box. Zero rows when the plot is clean.
#' @seealso [render_plot()] (`cvd =`), [scale_pattern()], [pattern_hatch()],
#'   [vellum::vl_lint()], [vellum::vl_lint_overlay()], [vellum::vl_lint_assert()]
#' @examples
#' # a tiny-text, single-level-scale plot trips the linter
#' p <- vplot(transform(mtcars, grp = "one group")) |>
#'   mark_point(x = wt, y = mpg, color = grp) |>
#'   theme(axis.text = element_text(size = 2))
#' plot_lint(p)
#'
#' # the engine's arguments come through, so a project can accept a finding
#' plot_lint(p, exclude = "scale:color")
#' @export
plot_lint <- function(x, ..., min_text_px = 7, min_contrast = 3) {
  scene <- vellum::as_vellum_scene(x)
  vellum::vl_lint(
    scene,
    ...,
    min_text_px = min_text_px,
    min_contrast = min_contrast
  )
}
