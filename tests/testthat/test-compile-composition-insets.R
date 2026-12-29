# Insets on one cell of a composition: overlays on the solved grid.

# The row of scene model panels `pan` named `name`.
vp_row <- function(pan, name) pan[pan$name == name, , drop = FALSE]

test_that("an inset on one cell leaves the cells aligned", {
  pa <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  pb <- vplot(mtcars) |>
    mark_point(x = wt, y = disp * 1000, color = factor(cyl)) |>
    labs(y = "a long y title")
  pc <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
  comp <- concat(pa, inset(pb, pc), ncol = 1, width = 6, height = 6)
  ov <- .comp_overlays(comp)
  expect_false(is.null(ov$overlays[[2]]))
  expect_identical(.comp_cell_modes(ov$comp), c("aligned", "aligned"))
  pn <- scene_model_of(comp)$panels
  a <- vp_row(pn, "cell-1-panel-1-1")
  b <- vp_row(pn, "cell-2-panel-1-1")
  expect_equal(a$x0, b$x0)
  expect_equal(a$x1, b$x1)
  # the inset is drawn inside its cell's panel, under its own scope
  ins <- vp_row(pn, "cell-2-inset-1-plot-background")
  expect_identical(nrow(ins), 1L)
  expect_gte(ins$x0, b$x0 - 0.01)
  expect_lte(ins$x1, b$x1 + 0.01)
  expect_gte(ins$y0, b$y0 - 0.01)
  expect_lte(ins$y1, b$y1 + 0.01)
  # at its fractions of the panel (inset()'s defaults, 0.6 to 0.98)
  w <- b$x1 - b$x0
  h <- b$y1 - b$y0
  expect_equal(ins$x0, b$x0 + 0.6 * w, tolerance = 1e-4)
  expect_equal(ins$x1, b$x0 + 0.98 * w, tolerance = 1e-4)
  expect_equal(ins$y0, b$y1 - 0.98 * h, tolerance = 1e-4)
})

test_that("an inset on a cell keeps its box when the cell's legend is collected", {
  pa <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  pb <- vplot(mtcars) |> mark_point(x = wt, y = disp, color = factor(cyl))
  pc <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
  box_of <- function(align_to, guides) {
    comp <- concat(
      pa,
      inset(pb, pc, align_to = align_to, left = 0, right = 1),
      ncol = 1,
      width = 6,
      height = 6,
      guides = guides
    )
    pn <- scene_model_of(comp)$panels
    list(
      inset = vp_row(pn, "cell-2-inset-1-plot-background"),
      panel = vp_row(pn, "cell-2-panel-1-1"),
      other = vp_row(pn, "cell-1-panel-1-1")
    )
  }
  for (guides in c("keep", "collect")) {
    # "panel": the cell's panel, whatever else its column holds
    p <- box_of("panel", guides)
    expect_equal(p$inset$x0, p$panel$x0, tolerance = 0.01)
    expect_near(p$inset$x1, p$panel$x1, 0.5)
    # "plot" and "full": its block of the grid, which spans the panels of
    # both cells and lies inside the page
    for (al in c("plot", "full")) {
      b <- box_of(al, guides)
      expect_lt(b$inset$x0, b$panel$x0)
      expect_gte(b$inset$x1, max(b$panel$x1, b$other$x1) - 0.01)
      expect_lte(b$inset$x1, 6 * 96 + 0.01)
      expect_gte(b$inset$x0, -0.01)
    }
  }
  # with the legend collected, it is the figure's and the block ends with
  # the panels' column
  b <- box_of("full", "collect")
  expect_lt(b$inset$x1, b$panel$x1 + 20)
})

test_that("an inset over a cell's plot leaves out its row's title bands", {
  pa <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> labs(title = "A")
  pb <- vplot(mtcars) |> mark_point(x = wt, y = disp)
  pc <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
  top_of <- function(align_to) {
    comp <- hconcat(
      pa,
      inset(pb, pc, align_to = align_to, bottom = 0, top = 1),
      width = 8,
      height = 4
    )
    pn <- scene_model_of(comp)$panels
    vp_row(pn, "cell-2-inset-1-plot-background")$y0
  }
  pn <- scene_model_of(hconcat(pa, pb, width = 8, height = 4))$panels
  title_bottom <- vp_row(pn, "cell-1-panel-1-1")$y0
  # "plot" starts below the title row its neighbour's title opens, "full"
  # at the top of the block
  expect_gte(top_of("plot"), title_bottom - 0.01)
  expect_lt(top_of("full"), title_bottom - 5)
})

test_that("an inset cell whose plot is a block keeps the inset in its layout", {
  pa <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  fixed <- pa |> coord_fixed()
  pc <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
  comp <- hconcat(pa, inset(fixed, pc))
  ov <- .comp_overlays(comp)
  expect_null(ov$overlays[[2]])
  expect_identical(.comp_cell_modes(ov$comp), c("aligned", "opaque"))
  # (the small inset of the narrow fixed panel leaves out its axes)
  expect_true(
    "cell-2-inset-1-panel-1-1" %in%
      suppressWarnings(scene_model_of(comp))$panels$name
  )
  # one with labels of its own stays a nested composition
  titled <- inset(pa, pc) |> compose_annotation(title = "T")
  expect_null(.comp_overlays(hconcat(pa, titled))$overlays[[2]])
})

test_that("an inset behind a cell's plot keeps the cell laid out on its own", {
  pa <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  pb <- vplot(mtcars) |> mark_point(x = wt, y = disp * 1000)
  pc <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
  behind <- inset(
    pb,
    pc,
    on_top = FALSE,
    align_to = "full",
    left = 0,
    right = 0.35,
    bottom = 0,
    top = 0.35
  )
  comp <- hconcat(pa, behind, width = 8, height = 4)
  # (its plot's background covers the inset, as on a lone plot, so the
  # inset never shows under the cell's axis labels)
  expect_null(.comp_overlays(comp)$overlays[[2]])
  expect_identical(.comp_cell_modes(comp), c("aligned", "opaque"))
  nm <- vellum::vl_node_names(vellum::as_vellum_scene(comp))
  expect_true("cell-2-plot-background" %in% nm)
  expect_lt(
    match("cell-2-inset-1", nm),
    match("cell-2-plot-background", nm)
  )
})

test_that("an inset over a cell draws after every cell of the composition", {
  pa <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  pb <- vplot(mtcars) |> mark_point(x = wt, y = disp)
  pc <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
  # (an inset reaching to its block's edge, where the cell drawn after it
  # lets its end tick labels overhang into the gap)
  cell <- inset(
    pa,
    pc,
    align_to = "full",
    left = 0.6,
    right = 1,
    bottom = 0,
    top = 0.4
  )
  for (comp in list(hconcat(cell, pb), vconcat(cell, pb), hconcat(pb, cell))) {
    nm <- vellum::vl_node_names(vellum::as_vellum_scene(comp))
    ins <- match("cell-1-inset-1", sub("^cell-2-inset", "cell-1-inset", nm))
    expect_false(is.na(ins))
    cells <- grep("^cell-[12]-(?!inset)", nm, perl = TRUE)
    expect_gt(ins, max(cells))
  }
})
