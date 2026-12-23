# Panel gridlines: where the major and minor lines are drawn.

test_that("minor gridlines past the expanded limits are not drawn", {
  # breaks 0, 2.5, ..., 10 on an axis from -0.5 to 10.5 put the outer minor
  # breaks at -1.25 and 11.25, outside the panel; ggplot2 drops them
  d <- data.frame(x = 0:10, y = 0:10)
  els <- scene_model_of(vplot(d) |> mark_point(x = x, y = y))$elements
  panel <- els[els$panel %in% "panel-1-1", , drop = FALSE]
  bg <- panel[panel$mark == "rect", , drop = FALSE][1L, ]
  grid <- panel[panel$mark == "segment", , drop = FALSE]
  expect_true(all(grid$x0 >= bg$x0 & grid$x0 <= bg$x1))
  expect_true(all(grid$y0 >= bg$y0 & grid$y0 <= bg$y1))
  expect_true(all(grid$y1 >= bg$y0 & grid$y1 <= bg$y1))
  # 4 minor and 5 major lines along each axis
  expect_identical(nrow(grid), 18L)
})
