# Bars measured in the levels of a discrete scale.

discrete_bar_data <- data.frame(f = c("a", "b", "c"), g = c("x", "y", "x"))

test_that("one bar per x with a discrete length runs from 0 to its level, as ggplot2's", {
  skip_if_not_installed("ggplot2")
  for (pos in c("stack", "identity")) {
    expect_equal(
      d2_rects(
        vplot(discrete_bar_data) |> mark_bar(x = f, y = g, position = pos)
      ),
      d2_gg_rects(
        ggplot2::ggplot(discrete_bar_data, ggplot2::aes(f, g)) +
          ggplot2::geom_col(position = pos)
      ),
      info = pos
    )
  }
})

test_that("a discrete length axis reaches down to the bars' baseline", {
  p <- vplot(discrete_bar_data) |> mark_bar(x = f, y = g)
  expect_no_warning(sc <- train_scales(p))
  expect_true(sc$y$discrete)
  expect_equal(sc$y$domain, c(0, 2.5))
  expect_identical(sc$y$labels, c("x", "y"))
  # points on the same levels keep the usual half-band padding
  pt <- train_scales(vplot(discrete_bar_data) |> mark_point(x = f, y = g))
  expect_equal(pt$y$domain, c(0.5, 2.5))
})

test_that("bars with a discrete length at one x overlap rather than stack", {
  d <- data.frame(f = c("a", "a"), g = c("x", "y"))
  r <- d2_rects(vplot(d) |> mark_bar(x = f, y = g))
  expect_equal(r$ymin, c(0, 0))
  expect_equal(r$ymax, c(1, 2))
})
