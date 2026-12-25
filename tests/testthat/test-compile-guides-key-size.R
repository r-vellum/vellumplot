# The legend keys' width and height (`theme(legend.key.width = ,
# legend.key.height = )`) and the colour bars they size.

key_fill <- vplot(mtcars) |>
  mark_bar(x = factor(gear), fill = factor(cyl))

key_bar <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)

mm_px <- function(mm) mm * 96 / 25.4

# The scene-model rows of the legend's filled key swatches of `p`.
legend_rects <- function(p) {
  e <- scene_model_of(p)$elements
  e[e$panel %in% "legend" & e$mark == "rect", , drop = FALSE]
}

# The drawn colour bar of `p` (px box) and its orientation.
bar_box <- function(p) {
  e <- scene_model_of(p)$elements
  bar <- e[vapply(e$meta, function(m) !is.null(m$colorbar), NA), ]
  list(w = bar$w, h = bar$h, orientation = bar$meta[[1]]$colorbar$orientation)
}

test_that("legend.key.width and legend.key.height inherit legend.key.size and are checked", {
  m <- vellumplot:::.legend_metrics(
    vellumplot:::.resolve_theme(key_fill@theme)
  )
  expect_identical(c(m$key_w, m$key_h), c(m$key, m$key))
  expect_false(m$key_w_set || m$key_h_set)
  p <- key_fill |> theme(legend.key.size = 7, legend.key.height = 3)
  m <- vellumplot:::.legend_metrics(vellumplot:::.resolve_theme(p@theme))
  expect_identical(c(m$key_w, m$key_h), c(7, 3))
  expect_no_error(theme(key_fill, legend.key.width = NULL))
  expect_snapshot(error = TRUE, {
    theme(key_fill, legend.key.width = -1)
    theme(key_fill, legend.key.height = "tall")
  })
})

test_that("a filled key is legend.key.width wide and legend.key.height tall", {
  r <- legend_rects(
    key_fill |> theme(legend.key.width = 12, legend.key.height = 6)
  )
  expect_gt(nrow(r), 0L)
  expect_equal(unique(round(r$w, 2)), round(mm_px(12), 2))
  expect_equal(unique(round(r$h, 2)), round(mm_px(6), 2))
})

test_that("taller keys space the legend's rows further apart, wider keys widen it", {
  pk <- function(p) solved_plan(p, page = c(6, 4))$lay$legend_packs$right
  # (a one-letter title, so the keys and labels set the legend's width)
  key_fill <- key_fill |> guides(fill = guide_legend(title = "c"))
  base <- pk(key_fill)
  tall <- pk(key_fill |> theme(legend.key.height = 10))
  wide <- pk(key_fill |> theme(legend.key.width = 10))
  # three keys, each 6 mm taller
  expect_equal(tall$height - base$height, 3 * (10 - 4), tolerance = 1e-6)
  expect_equal(tall$width, base$width, tolerance = 1e-6)
  expect_equal(wide$width - base$width, 10 - 4, tolerance = 1e-6)
  expect_equal(wide$height, base$height, tolerance = 1e-6)
})

test_that("legend.key.width and legend.key.height size a colour bar as ggplot2 4 does", {
  # unset, the bar keeps its own thickness and its labels' length
  expect_equal(bar_box(key_bar)$w, mm_px(6), tolerance = 1e-4)
  up <- bar_box(key_bar |> theme(legend.key.width = 10, legend.key.height = 8))
  expect_equal(c(up$w, up$h), mm_px(c(10, 5 * 8)), tolerance = 1e-4)
  flat <- bar_box(
    key_bar |>
      theme(
        legend.position = "bottom",
        legend.key.width = 10,
        legend.key.height = 3
      )
  )
  expect_identical(flat$orientation, "h")
  expect_equal(c(flat$w, flat$h), mm_px(c(5 * 10, 3)), tolerance = 1e-4)
  # the guide's own barheight wins
  own <- bar_box(
    key_bar |>
      theme(legend.key.height = 8) |>
      guides(color = guide_colourbar(barheight = 20))
  )
  expect_equal(own$h, mm_px(20), tolerance = 1e-4)
})
