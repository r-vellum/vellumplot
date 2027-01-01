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

test_that("a bar of infinite length reaches the panel edge, as ggplot2's", {
  d <- data.frame(x = c("a", "b", "c"), y = c(1, Inf, 3))
  p <- vplot(d) |> mark_bar(x = x, y = y)
  expect_no_warning(r <- d2_rects(p))
  top <- max(train_scales(p)$y$domain)
  expect_equal(nrow(r), 3L)
  expect_equal(r$ymax, c(1, top, 3))
  expect_equal(r$ymin, c(0, 0, 0))

  d$y[2] <- -Inf
  p <- vplot(d) |> mark_bar(x = x, y = y)
  expect_no_warning(r <- d2_rects(p))
  bottom <- min(train_scales(p)$y$domain)
  expect_equal(nrow(r), 3L)
  expect_equal(r$ymin[2], bottom)
  expect_equal(r$ymax[2], 0)
})

test_that("a horizontal bar of infinite length reaches the panel edge", {
  d <- data.frame(x = c("a", "b", "c"), y = c(1, Inf, 3))
  p <- vplot(d) |> mark_bar(x = y, y = x)
  r <- d2_rects(p)
  expect_equal(nrow(r), 3L)
  expect_equal(max(r$xmax), max(train_scales(p)$x$domain))
})

test_that("an infinite bar on a transformed length scale reaches the panel edge", {
  d <- data.frame(x = c("a", "b", "c"), y = c(1, Inf, 3))
  p <- vplot(d) |> mark_bar(x = x, y = y)
  for (s in list(scale_y_log10, scale_y_reverse, scale_y_sqrt)) {
    q <- s(p)
    r <- d2_rects(q)
    expect_equal(nrow(r), 3L)
    b <- r[2, ]
    dom <- train_scales(q)$y$domain
    expect_true(
      any(abs(c(b$ymin, b$ymax) - max(dom)) < 1e-4) ||
        any(abs(c(b$ymin, b$ymax) - min(dom)) < 1e-4)
    )
    expect_gt(abs(b$ymax - b$ymin), 0)
  }
})

test_that("a bar stacked on an infinite one starts at the panel edge", {
  d <- data.frame(x = c("a", "a"), g = c("u", "v"), y = c(2, Inf))
  p <- vplot(d) |> mark_bar(x = x, y = y, fill = g)
  v <- drawn_values(p)
  expect_equal(v$ymin, c(Inf, 0))
  expect_equal(v$ymax, c(Inf, Inf))
})
