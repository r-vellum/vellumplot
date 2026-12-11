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

test_that("minor ticks longer than the major ones get their room, as ggplot2's", {
  # ggplot2's axis guide measures the longer of its major and minor ticks
  q <- function(minor = TRUE, ...) {
    vplot(mtcars, width = 4, height = 3) |>
      mark_point(x = wt, y = mpg) |>
      scale_x_continuous(
        sec.axis = dup_axis(),
        guide = guide_axis(minor.ticks = minor)
      ) |>
      theme(axis.ticks.length = 1.5, ...)
  }
  mm <- function(px) px * 25.4 / 96
  base <- panel_ticks(q())$panel
  # the default minor ticks (0.75) are shorter: nothing moves without them
  expect_equal(panel_ticks(q(minor = FALSE))$panel, base, tolerance = 1e-6)
  # rel(3) replaces the default rel(0.75): 4.5 mm minor ticks, 3 mm more
  # than the 1.5 mm major ones, at the bottom and at the top, where the
  # dup_axis() mirrors them (ggplot2's axis row grows by the same 3 mm)
  long <- panel_ticks(q(axis.minor.ticks.length = rel(3)))$panel
  expect_equal(mm(base[4] - long[4]), 3, tolerance = 0.01)
  expect_equal(mm(long[2] - base[2]), 3, tolerance = 0.01)
  expect_equal(long[c(1, 3)], base[c(1, 3)], tolerance = 1e-6)
  # an axis without minor ticks keeps its room, whatever their length
  plain <- panel_ticks(
    q(minor = FALSE, axis.minor.ticks.length = rel(3))
  )$panel
  expect_equal(plain, base, tolerance = 1e-6)
})

test_that("a composition's cells make room for their longer minor ticks", {
  cell <- function(...) {
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      guides(x = guide_axis(minor.ticks = TRUE)) |>
      theme(axis.ticks.length = 1.5, ...)
  }
  # the bottom edge (px) of each cell's panel
  bottoms <- function(comp) {
    svg <- vellum::scene_svg(vellum::as_vellum_scene(comp))
    d <- regmatches(
      svg,
      gregexpr('data-vellum-pan="cell-[0-9]+-panel-1-1"><path d="[^"]*"', svg)
    )[[1]]
    vapply(
      d,
      function(x) {
        v <- as.numeric(strsplit(trimws(gsub(".*d=\"|[MLZ\"]", " ", x)), " +")[[
          1
        ]])
        max(v[c(2, 4, 6, 8)])
      },
      numeric(1),
      USE.NAMES = FALSE
    )
  }
  base <- bottoms(concat(cell(), cell(), width = 6, height = 3))
  long <- bottoms(concat(
    cell(axis.minor.ticks.length = rel(3)),
    cell(axis.minor.ticks.length = rel(3)),
    width = 6,
    height = 3
  ))
  expect_length(base, 2L)
  expect_equal((base - long) * 25.4 / 96, c(3, 3), tolerance = 0.01)
})
