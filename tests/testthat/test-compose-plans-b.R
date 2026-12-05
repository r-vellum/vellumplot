# R-19 (b): insets, tables and plots drawn as marks are planned on their own
# box; the grammar lint rules report on compositions and tables per cell
# (VP-254); faceted cells align when their panel grids line up.

cb_mt <- transform(mtcars, fcyl = factor(cyl), one = "only")
cb_plot <- function(x = "wt", y = "mpg", ...) {
  vplot(cb_mt) |> mark_point(x = .data[[x]], y = .data[[y]], ...)
}
cb_panels <- function(x) vellum::scene_model(vellum::as_vellum_scene(x))$panels
cb_row <- function(pan, name) pan[pan$name == name, , drop = FALSE]
cb_names <- function(x) vellum::node_names(vellum::as_vellum_scene(x))

test_that("an inset is laid out on its box (VP-238)", {
  pt <- cb_plot()
  q <- vplot(mtcars) |>
    mark_histogram(x = mpg, bins = 8) |>
    labs(title = "Inset title", x = "mpg value")
  p <- inset(pt, q, left = .6, bottom = .6, right = .95, top = .8)
  # the box (0.35 x 0.2 of the plot) leaves no room for the inset's title
  # and x title: its own overrun handling leaves them out, and warns
  expect_warning(
    pan <- cb_panels(p),
    "Not enough height for the panels"
  )
  inner <- cb_row(pan, "cell-1-inset-1-panel-1-1")
  expect_equal(nrow(inner), 1L)
  # the panel keeps a real share of the box (it collapsed to a sliver when
  # the inset was laid out on its own page and squeezed into the box)
  box <- cb_row(pan, "cell-1-inset-1-plot-background")
  expect_gt(inner$py1 - inner$py0, 0.25 * (box$py1 - box$py0))
  # on a box with room it keeps them
  big <- inset(pt, q, left = .3, bottom = .3, right = .95, top = .95)
  expect_no_warning(nm <- cb_names(big))
  expect_true("cell-1-inset-1-axis-title-x" %in% nm)
})

test_that("an inset's plan is solved on its box", {
  pt <- cb_plot()
  q <- cb_plot("hp", "qsec") |> labs(title = "Inset")
  p <- inset(pt, q, left = .5, bottom = .5, right = 1, top = 1)
  pages <- list()
  solve <- .plan_solve
  local_mocked_bindings(
    .plan_solve = function(build, page = NULL, ...) {
      if (identical(build$scope$path, c("cell-1", "inset-1"))) {
        pages[[length(pages) + 1L]] <<- page
      }
      solve(build, page = page, ...)
    }
  )
  suppressWarnings(vellum::as_vellum_scene(p))
  expect_gte(length(pages), 1L)
  # half the 6 x 4 in figure each way, less nothing: it is the box, not the
  # inset plot's own 6 x 4 in page
  page <- pages[[length(pages)]]
  expect_length(page, 2L)
  expect_lt(page[1], 3.01)
  expect_lt(page[2], 2.01)
})

test_that("a plot drawn as a mark is planned on its box", {
  q <- cb_plot("hp", "qsec") |> labs(title = "Mark title", x = "hp")
  host <- function(w, h) {
    vplot(data.frame(x = c(0, 10), y = c(0, 10))) |>
      mark_point(x = x, y = y) |>
      annotate("grob", x = 5, y = 5, grob = q, width = w, height = h)
  }
  # a roomy box keeps the title; a small one leaves it out, as an inset does
  expect_no_warning(nm <- cb_names(host(90, 60)))
  expect_true("mark-1-axis-title-x" %in% nm)
  expect_warning(cb_names(host(40, 22)), "Not enough height")
  # several small mark plots: one warning for the compile
  three <- vplot(data.frame(x = c(0, 10), y = c(0, 10))) |>
    mark_point(x = x, y = y) |>
    annotate("grob", x = c(2, 5, 8), y = 5, grob = q, width = 40, height = 22)
  w <- character()
  withCallingHandlers(
    cb_names(three),
    warning = function(c) {
      w <<- c(w, conditionMessage(c))
      invokeRestart("muffleWarning")
    }
  )
  expect_length(grep("Not enough height", w), 1L)
})

test_that("an aspect-locked inset keeps the rows its box has room for", {
  pt <- cb_plot()
  wide <- vplot(data.frame(x = c(0, 100), y = c(0, 12))) |>
    mark_point(x = x, y = y) |>
    coord_fixed() |>
    labs(title = "Wide map")
  ins <- inset(pt, wide, left = .5, bottom = .5, right = .98, top = .98)
  # it shrinks to its shape (VP-120), placed with the rows it kept on its
  # whole box: its title stays. Its panel, locked to a thin strip, gives up
  # the y-axis title to keep `.PANEL_MIN_MM` down (the solve reads the
  # aspect lock, VP-287), or, where that would hardly grow it (with other
  # fonts' metrics), says it has almost no room (VP-346); it is never left
  # smaller without a word
  w <- character()
  sc <- withCallingHandlers(
    vellum::as_vellum_scene(ins),
    warning = function(c) {
      w <<- c(w, conditionMessage(c))
      invokeRestart("muffleWarning")
    }
  )
  pan <- vellum::scene_model(sc)$panels
  p1 <- pan[grepl("inset-1-panel-1-1$", pan$name), ]
  side_mm <- min(p1$px1 - p1$px0, p1$py1 - p1$py0) * 25.4 / 96
  if (side_mm < 5) {
    expect_match(
      w,
      "left out the inset y-axis title|almost no room",
      all = FALSE
    )
  }
  expect_true(grepl("Wide map", vellum::scene_svg(sc), fixed = TRUE))
})

test_that("a table's sparklines are planned on their cells", {
  df <- data.frame(name = c("a", "b"))
  df$trend <- list(c(1, 3, 2, 5), c(2, 2, 4, 3))
  vt <- vtable(df, spark = list(trend = "line"))
  pages <- list()
  draw <- .draw_plot
  local_mocked_bindings(
    .draw_plot = function(scene, spec, ..., page = NULL) {
      pages[[length(pages) + 1L]] <<- page
      draw(scene, spec, ..., page = page)
    }
  )
  vellum::as_vellum_scene(vt)
  expect_length(pages, 2L)
  expect_equal(
    pages[[1]],
    c(vt@col_widths[2] * 0.94, vt@row_heights[2] * 0.78) / 25.4
  )
})

test_that("a vtable is not a composition cell (VP-247)", {
  df <- data.frame(name = c("a", "b"))
  df$trend <- list(c(1, 3, 2, 5), c(2, 2, 4, 3))
  vt <- vtable(df, spark = list(trend = "line"))
  expect_error(hconcat(cb_plot(), vt))
  expect_error(inset(cb_plot(), vt))
})

# ---- lint (VP-254) ---------------------------------------------------------

test_that("grammar lint reports on a composition's cells, named in the node", {
  one <- cb_plot(color = one)
  lots <- vplot(data.frame(x = 1:30, y = 1:30, g = sprintf("g%02d", 1:30))) |>
    mark_point(x = x, y = y, color = g)
  lt <- plot_lint(hconcat(one, lots, guides = "keep"))
  single <- lt[lt$rule == "single_level_scale", ]
  over <- lt[lt$rule == "legend_overflow", ]
  expect_identical(single$node, "cell-1/scale:color")
  expect_match(single$message, "^cell-1: ")
  expect_identical(over$node, "cell-2/scale:color")
  # exclude= matches the cell's node, and nothing else
  lt2 <- plot_lint(
    hconcat(one, lots, guides = "keep"),
    exclude = "cell-1/scale:color"
  )
  expect_false("single_level_scale" %in% lt2$rule)
  expect_true("legend_overflow" %in% lt2$rule)
  # vellumplot#147's report: the default (collecting) composition reports
  # both, as each plot alone does
  rules <- plot_lint(hconcat(one, lots))$rule
  expect_true(all(c("single_level_scale", "legend_overflow") %in% rules))
  # a lone plot keeps its plain node
  expect_identical(
    plot_lint(one, rules = "single_level_scale")$node,
    "scale:color"
  )
})

test_that("a finding several cells share keeps its name per cell", {
  one <- cb_plot(color = one)
  other <- vplot(transform(mtcars, g = "other")) |>
    mark_point(x = wt, y = mpg, color = g)
  lt <- plot_lint(hconcat(one, one, other), rules = "single_level_scale")
  # one row per cell, its node the same whether or not another cell shares
  # it; the shared finding is collapsed in the message
  expect_identical(
    lt$node,
    c("cell-1/scale:color", "cell-2/scale:color", "cell-3/scale:color")
  )
  expect_match(lt$message[1], "^cell-1: .*\\(the same in cell-2\\)$")
  expect_match(lt$message[2], "^cell-2: .*\\(the same in cell-1\\)$")
  expect_false(grepl("the same in", lt$message[3]))
  expect_identical(
    plot_lint(hconcat(one, other), rules = "single_level_scale")$node[1],
    "cell-1/scale:color"
  )
  # excluding one cell leaves the cell that shares its finding, and warns of
  # nothing stale
  expect_no_warning(
    lt <- plot_lint(
      hconcat(one, one),
      rules = "single_level_scale",
      exclude = "cell-1/scale:color"
    )
  )
  expect_identical(lt$node, "cell-2/scale:color")
  # a long list of cells is cut short
  many <- do.call(hconcat, rep(list(one), 6))
  msg <- plot_lint(many, rules = "single_level_scale")$message[1]
  expect_match(msg, "the same in cell-2, cell-3, cell-4 and 2 more\\)$")
})

test_that("insets are linted under their own name, plots drawn as marks not", {
  one <- cb_plot(color = one)
  lots <- vplot(data.frame(x = 1:30, y = 1:30, g = sprintf("g%02d", 1:30))) |>
    mark_point(x = x, y = y, color = g)
  # a one-cell composition (an inset() base) names its plot's findings as
  # the plot alone does; the inset under its own name
  lt <- suppressWarnings(plot_lint(inset(one, lots)))
  expect_identical(lt$node[lt$rule == "single_level_scale"], "scale:color")
  expect_identical(
    lt$node[lt$rule == "legend_overflow"],
    "cell-1-inset-1/scale:color"
  )
  # in a composition of several cells, the base cell is named
  lt <- suppressWarnings(plot_lint(
    hconcat(cb_plot(), inset(cb_plot(), one)),
    rules = "single_level_scale"
  ))
  expect_identical(lt$node, "cell-2-inset-1/scale:color")
  # a plot drawn as a mark is not linted
  host <- cb_plot() |>
    annotate("grob", x = 3, y = 25, grob = one, width = 90, height = 60)
  expect_equal(nrow(plot_lint(host, rules = "single_level_scale")), 0L)
})

test_that("nested, independent and inset compositions report their cells", {
  one <- cb_plot(color = one)
  lt <- plot_lint(
    hconcat(cb_plot(), vconcat(cb_plot(), one)),
    rules = "single_level_scale"
  )
  expect_identical(lt$node, "cell-3/scale:color")
  lt <- plot_lint(
    concat(cb_plot(), one, design = list(area(1, 1), area(1, 2))),
    rules = "single_level_scale"
  )
  expect_identical(lt$node, "cell-2/scale:color")
})

test_that("legend_overflow judges the collected legend as a whole", {
  pts <- function(lev) {
    vplot(data.frame(x = seq_along(lev), y = seq_along(lev), g = lev)) |>
      mark_point(x = x, y = y, color = g)
  }
  a <- pts(sprintf("a%02d", 1:15))
  b <- pts(sprintf("b%02d", 1:15))
  # 30 keys in one collected legend, though neither scale has too many
  lt <- plot_lint(hconcat(a, b, guides = "collect"), rules = "legend_overflow")
  expect_identical(lt$node, "legend")
  expect_match(lt$message, "30 keys across 2 guides")
  # kept legends are judged one by one
  expect_equal(
    nrow(plot_lint(hconcat(a, b, guides = "keep"), rules = "legend_overflow")),
    0L
  )
  # an independent composition's collected legend too
  lt <- plot_lint(
    concat(a, b, design = list(area(1, 1), area(1, 2)), guides = "collect"),
    rules = "legend_overflow"
  )
  expect_identical(lt$node, "legend")
  # and a nested one's, under its own name
  lt <- plot_lint(
    hconcat(cb_plot(), vconcat(a, b, guides = "collect"), guides = "keep"),
    rules = "legend_overflow"
  )
  expect_identical(lt$node, "comp-1-legend")
})

test_that("grammar lint reports on a table's sparklines", {
  df <- data.frame(name = c("a", "b"))
  df$trend <- list(c(1, 3, 2, 5), c(2, 2, 4, 3))
  one_level <- function(v) {
    vplot(data.frame(x = seq_along(v), y = v, g = "k")) |>
      mark_line(x = x, y = y, color = g)
  }
  vt <- vtable(df, spark = list(trend = one_level))
  # (a full plot in a sparkline's cell leaves out its axes and legend: one
  # warning for the table, naming its sizes, VP-267)
  expect_warning(
    lt <- plot_lint(vt, rules = "single_level_scale"),
    "Not enough room.*sparkline legend.*row_height"
  )
  expect_identical(lt$node, c("cell-1/scale:color", "cell-2/scale:color"))
  expect_match(lt$message[1], "^cell-1: .*the same in cell-2")
})

test_that("a collected size legend counts its keys", {
  g <- list(kind = "size", sc = list(legend_breaks = 1:5, legend_labels = 1:5))
  expect_identical(.lint_guide_keys(g), 5L)
  expect_identical(
    .lint_guide_keys(list(kind = "color_continuous", sc = list())),
    0L
  )
  b <- .plan_build(
    cb_plot(size = hp),
    scope = .scope_root(),
    ctx = .compile_ctx()
  )
  keys <- vapply(.build_outside_guides(b), .lint_guide_keys, 1L)
  expect_true(all(keys > 0L))
})

# ---- alignment -------------------------------------------------------------

test_that("faceted cells align when their panel grids line up", {
  a <- cb_plot() |> facet_wrap(~am)
  b <- cb_plot("hp", "qsec") |>
    facet_wrap(~vs) |>
    labs(y = "a much longer y title")
  plain <- cb_plot("hp", "qsec")
  # a column of cells with as many panel columns, a row with as many rows
  expect_true(.comp_alignable(vconcat(a, b)))
  expect_true(.comp_alignable(hconcat(a, plain)))
  # different counts fall back
  expect_false(.comp_alignable(vconcat(a, plain)))
  expect_false(.comp_alignable(hconcat(a, cb_plot() |> facet_grid(gear ~ .))))
  # aspect-locked cells still fall back
  expect_false(.comp_alignable(hconcat(plain, plain |> coord_fixed())))
  expect_false(.comp_alignable(hconcat(plain, plain |> coord_polar())))
  # the aligned faceted cells share their panel columns
  pan <- cb_panels(vconcat(a, b))
  for (p in c("1-1", "1-2")) {
    c1 <- cb_row(pan, paste0("cell-1-panel-", p))
    c2 <- cb_row(pan, paste0("cell-2-panel-", p))
    expect_equal(c1$px0, c2$px0)
    expect_equal(c1$px1, c2$px1)
  }
})
