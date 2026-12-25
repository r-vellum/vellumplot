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

test_that("mark_bar() draws its line type on the bar outlines", {
  d <- data.frame(x = c("a", "b", "c"), y = c(3, 5, 2), g = c("p", "q", "q"))
  dashes <- function(p) {
    s <- plot_svg(p)
    regmatches(s, gregexpr("stroke-dasharray=\"[^\"]*\"", s))[[1]]
  }
  # a constant line type dashes every outline
  p <- vplot(d) |>
    mark_bar(x = x, y = y, linetype = "dashed", fill = "white", color = "black")
  expect_length(dashes(p), 3L)
  # a mapped one dashes the bars of its dashed level, plus that level's key
  q <- vplot(d) |>
    mark_bar(x = x, y = y, linetype = g, fill = "white", color = "black")
  expect_length(dashes(q), 3L)
  # without an outline colour there is nothing to dash
  expect_length(dashes(vplot(d) |> mark_bar(x = x, y = y)), 0L)
})
