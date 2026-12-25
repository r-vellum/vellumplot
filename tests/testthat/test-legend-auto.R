# `theme(legend.position = "auto")`: the legend inside the panels where the
# marks leave room, else on the right.

auto_cars <- vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = factor(cyl)) |>
  theme(legend.position = "auto")

# The legend placement the resolved theme of `p` asks for.
placed <- function(p) {
  rt <- vellumplot:::.resolve_theme(
    vellumplot:::.theme_of(vellumplot:::.resolve_auto_legend(p))
  )
  list(
    position = rt[["legend.position"]],
    inside = rt[["legend.position.inside"]]
  )
}

# An ink matrix of `ny` x `nx` pixels over a `w` x `h` mm panel area.
ink_of <- function(ny = 40, nx = 60, w = 60, h = 40) {
  structure(matrix(FALSE, ny, nx), w = w, h = h)
}

test_that("theme() takes legend.position = 'auto'", {
  expect_no_error(theme(auto_cars, legend.position = "auto"))
  expect_snapshot(error = TRUE, theme(auto_cars, legend.position = "best"))
})

test_that("an auto legend goes inside the panel's empty top-right corner", {
  expect_identical(
    placed(auto_cars),
    list(position = "inside", inside = c(1, 1))
  )
  # drawn over the panel, in its top-right corner
  pn <- scene_model_of(auto_cars)$panels
  leg <- pn[pn$name == "legend", ]
  pan <- pn[pn$name == "panel-1-1", ]
  expect_true(leg$x1 <= pan$x1 && leg$y0 >= pan$y0)
  expect_gt(leg$x0, (pan$x0 + pan$x1) / 2)
  expect_lt(leg$y1, (pan$y0 + pan$y1) / 2)
})

test_that("an auto legend takes the first clear corner", {
  # mpg falling with wt fills the top-left and bottom-right; plotted the
  # other way round the top right is full
  flipped <- vplot(mtcars) |>
    mark_point(x = -wt, y = mpg, color = factor(cyl)) |>
    theme(legend.position = "auto")
  expect_identical(placed(flipped)$inside, c(0, 1))
})

test_that("an auto legend with no clear spot goes on the right", {
  grid <- expand.grid(x = 1:20, y = 1:20)
  grid$z <- grid$x * grid$y
  full <- vplot(grid) |>
    mark_tile(x = x, y = y, fill = z) |>
    theme(legend.position = "auto")
  expect_identical(placed(full)$position, "right")
  pk <- solved_plan(full, page = c(6, 4))$lay$legend_packs$right
  expect_length(pk$guides, 1L)
})

test_that("a plot with no legend keeps its auto position harmlessly", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    theme(legend.position = "auto")
  expect_identical(placed(p)$position, "right")
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that("a faceted plot's auto legend is placed on the panel area as a whole", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(gear)) |>
    facet_wrap(~cyl, ncol = 2) |>
    theme(legend.position = "auto")
  at <- placed(p)
  expect_identical(at$position, "inside")
  # (the top corners hold strips; the bottom left of the panel area is clear)
  expect_identical(at$inside, c(0, 0))
})

test_that("an auto legend in a composition's cell goes on the right", {
  comp <- concat(auto_cars, auto_cars)
  expect_no_error(vellum::as_vellum_scene(comp))
})

test_that("the spot search tries the corners, then the edges, then any clear spot", {
  box <- c(10, 8)
  ink <- ink_of()
  expect_identical(vellumplot:::.auto_legend_spot(ink, box), c(1, 1))
  ink[1:12, ] <- TRUE # the top band is inked
  expect_identical(vellumplot:::.auto_legend_spot(ink, box), c(0, 0))
  ink[29:40, ] <- TRUE # and the bottom band
  expect_identical(vellumplot:::.auto_legend_spot(ink, box), c(0, 0.5))
  ink[, 1:12] <- TRUE
  ink[, 49:60] <- TRUE
  ink[13:28, 25:36] <- TRUE # the left, right and centre too
  at <- vellumplot:::.auto_legend_spot(ink, box)
  expect_length(at, 2L)
  expect_true(all(at > 0 & at < 1))
  ink[] <- TRUE
  expect_null(vellumplot:::.auto_legend_spot(ink, box))
  # a box larger than the area fits nowhere
  expect_null(vellumplot:::.auto_legend_spot(ink_of(), c(70, 8)))
})
