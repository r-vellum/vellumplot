# Axis ticks: the length and element of each side's major and minor ticks.

test_that("each axis side draws its ticks at its own length, as ggplot2's theme elements", {
  p <- vplot(mtcars, width = 4, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(
      sec.axis = dup_axis(),
      guide = guide_axis(minor.ticks = TRUE)
    ) |>
    scale_y_continuous(
      sec.axis = dup_axis(),
      guide = guide_axis(minor.ticks = TRUE)
    ) |>
    theme(
      axis.ticks.length = 2,
      axis.ticks.length.x.bottom = 4,
      axis.ticks.length.y.right = 3,
      axis.minor.ticks.length.x.top = rel(0.5),
      axis.minor.ticks.length.y = 1,
      axis.minor.ticks.x.bottom = element_line(colour = "red")
    )
  tk <- panel_ticks(p)$ticks
  lens <- function(side) sort(unique(tk$mm[tk$side == side]))
  # major, then minor: three quarters of the side's major length by default
  expect_equal(lens("bottom"), c(3, 4), tolerance = 0.01)
  # rel(0.5) scales the inherited rel(0.75) of the top's 2 mm: 0.5 x 0.75 x 2
  expect_equal(lens("top"), c(0.75, 2), tolerance = 0.01)
  # an absolute minor length holds whatever the major length
  expect_equal(lens("left"), c(1, 2), tolerance = 0.01)
  expect_equal(lens("right"), c(1, 3), tolerance = 0.01)
  # the minor ticks take their own element, inheriting from their side's
  bottom <- tk[tk$side == "bottom", ]
  expect_identical(unique(bottom$col[bottom$mm == 3]), "#ff0000")
  expect_false("#ff0000" %in% bottom$col[bottom$mm == 4])
  expect_false("#ff0000" %in% tk$col[tk$side != "bottom"])
})

test_that("blanking a side's minor tick element keeps its major ticks", {
  p <- vplot(mtcars, width = 4, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(guide = guide_axis(minor.ticks = TRUE)) |>
    theme(axis.minor.ticks.x.bottom = element_blank())
  tk <- panel_ticks(p)$ticks
  expect_identical(unique(tk$mm[tk$side == "bottom"]), 1.5)
})

test_that("the layout makes room for each axis side's own tick length", {
  q <- function(...) {
    vplot(mtcars, width = 4, height = 3) |>
      mark_point(x = wt, y = mpg) |>
      scale_x_continuous(sec.axis = dup_axis()) |>
      scale_y_continuous(sec.axis = dup_axis()) |>
      theme(...)
  }
  base <- panel_ticks(q(axis.ticks.length = 1.5))$panel
  mm <- function(px) px * 25.4 / 96
  # 4.5 mm more than the default 1.5 mm on one side moves that edge only
  for (side in c("x.bottom", "x.top", "y.left", "y.right")) {
    args <- stats::setNames(list(6), paste0("axis.ticks.length.", side))
    got <- do.call(q, args)
    box <- panel_ticks(got)$panel
    i <- switch(side, x.bottom = 4, x.top = 2, y.left = 1, y.right = 3)
    expect_equal(abs(mm(box[i] - base[i])), 4.5, tolerance = 0.01, info = side)
    expect_equal(box[-i], base[-i], tolerance = 1e-6, info = side)
  }
})
