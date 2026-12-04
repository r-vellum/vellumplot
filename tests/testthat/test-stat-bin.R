# Histogram binning with ggplot2's semantics, mark_freqpoly(), the summary
# stat's fun.data, and horizontal box plots / violins (F-10).

bin_of <- function(...) {
  .resolve_layers(vplot(mtcars) |> mark_histogram(x = mpg, ...))[[
    1
  ]]
}

test_that("bins follow ggplot2: the outer bins are centred on the data ends", {
  r <- bin_of(bins = 10)
  # ggplot2::layer_data(ggplot(mtcars, aes(mpg)) + geom_histogram(bins = 10))
  expect_equal(r$values$y, c(2, 2, 7, 6, 6, 3, 2, 0, 3, 1))
  expect_equal(range(r$values$x), range(mtcars$mpg))
})

test_that("binwidth and boundary align the bins as in ggplot2", {
  r <- bin_of(binwidth = 2, boundary = 10)
  expect_equal(r$values$x, seq(11, 33, by = 2))
  expect_equal(r$values$y, c(2, 1, 7, 3, 5, 5, 2, 2, 1, 0, 2, 2))
  expect_equal(unique(r$values$width), 2)
  # center = 11 gives the same bins
  expect_equal(bin_of(binwidth = 2, center = 11)$values$y, r$values$y)
  # bins + boundary: ggplot2 counts 2 6 5 5 7 1 2 2 1 1 with an edge at 10
  b <- bin_of(bins = 10, boundary = 10)
  expect_equal(b$values$y, c(2, 6, 5, 5, 7, 1, 2, 2, 1, 1))
  expect_equal(min(b$values$xmin), 10)
})

test_that("explicit breaks give bins of their own widths", {
  r <- bin_of(breaks = c(10, 15, 20, 25, 35))
  expect_equal(r$values$x, c(12.5, 17.5, 22.5, 30))
  expect_equal(r$values$width, c(5, 5, 5, 10))
  expect_equal(r$values$y, c(6, 12, 8, 6))
  # the x axis covers the outer bar edges
  p <- vplot(mtcars) |> mark_histogram(x = mpg, breaks = c(10, 15, 20, 25, 35))
  sc <- .train_scales(p, .resolve_layers(p))
  expect_lte(sc$x$domain[1], 10)
  expect_gte(sc$x$domain[2], 35)
})

test_that("closed = 'left' puts edge values in the bin above", {
  d <- data.frame(v = c(1, 2, 2, 3))
  right <- .resolve_layers(
    vplot(d) |> mark_histogram(x = v, breaks = c(1, 2, 3))
  )[[1]]
  left <- .resolve_layers(
    vplot(d) |> mark_histogram(x = v, breaks = c(1, 2, 3), closed = "left")
  )[[1]]
  expect_equal(right$values$y, c(3, 1))
  expect_equal(left$values$y, c(1, 3))
})

test_that("bad binning arguments fail in the constructor", {
  p <- vplot(mtcars)
  expect_error(mark_histogram(p, x = mpg, binwidth = -1), "`binwidth`")
  expect_error(mark_histogram(p, x = mpg, breaks = 3), "`breaks`")
  expect_error(mark_histogram(p, x = mpg, boundary = "a"), "`boundary`")
  expect_error(
    mark_histogram(p, x = mpg, binwidth = 1, boundary = 0, center = 0.5),
    "only one"
  )
  expect_error(mark_histogram(p, x = mpg, closed = "top"), "closed")
})

test_that("mark_freqpoly() draws padded bin counts as one line per group", {
  p <- vplot(mtcars) |>
    mark_freqpoly(x = mpg, color = factor(cyl), binwidth = 2, boundary = 10)
  expect_identical(p@layers[[1]]@mark, "line")
  r <- .resolve_layers(p)[[1]]
  for (lev in c("4", "6", "8")) {
    sel <- as.character(r$values$color) == lev
    y <- r$values$y[sel]
    # an empty bin at each end
    expect_equal(y[c(1, length(y))], c(0, 0))
    expect_equal(sum(y), sum(mtcars$cyl == as.numeric(lev)))
    expect_equal(range(r$values$x[sel]), c(9, 35))
  }
  # the y axis reads "count", as for a histogram
  ti <- .plot_titles(p)
  expect_identical(ti$title[["y"]], "count")
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that("mark_summary(fun.data = ) draws a point range per category", {
  p <- vplot(mtcars) |>
    mark_summary(x = factor(cyl), y = mpg, fun.data = "mean_se")
  expect_identical(p@layers[[1]]@mark, "pointrange")
  r <- .resolve_layers(p)[[1]]
  v <- mtcars$mpg[mtcars$cyl == 4]
  se <- sd(v) / sqrt(length(v))
  expect_equal(r$values$y[1], mean(v))
  expect_equal(r$values$ymin[1], mean(v) - se)
  expect_equal(r$values$ymax[1], mean(v) + se)
  # fun.args reaches the summary
  r2 <- .resolve_layers(
    vplot(mtcars) |>
      mark_summary(
        x = factor(cyl),
        y = mpg,
        fun.data = "mean_se",
        fun.args = list(mult = 2)
      )
  )[[1]]
  expect_equal(r2$values$ymax[1], mean(v) + 2 * se)
  # fun.min / fun.max
  r3 <- .resolve_layers(
    vplot(mtcars) |>
      mark_summary(x = factor(cyl), y = mpg, fun.min = min, fun.max = max)
  )[[1]]
  expect_equal(r3$values$ymin[1], min(v))
  expect_equal(r3$values$ymax[1], max(v))
  # a user function returning a data frame (like ggplot2::mean_se())
  f <- function(x) data.frame(y = median(x), ymin = min(x), ymax = max(x))
  r4 <- .resolve_layers(
    vplot(mtcars) |> mark_summary(x = factor(cyl), y = mpg, fun.data = f)
  )[[1]]
  expect_equal(r4$values$y[1], median(v))
  # grouped and dodged, it renders
  expect_no_error(vellum::as_vellum_scene(
    vplot(mtcars) |>
      mark_summary(
        x = factor(cyl),
        y = mpg,
        color = factor(am),
        fun.data = "mean_cl_normal",
        position = position_dodge(width = 0.75)
      )
  ))
  expect_error(
    mark_summary(vplot(mtcars), x = cyl, y = mpg, fun.data = "mean_nope"),
    "fun.data"
  )
  # without a range, mark_summary() still draws points
  expect_identical(
    (vplot(mtcars) |> mark_summary(x = cyl, y = mpg))@layers[[1]]@mark,
    "point"
  )
})

test_that("box plots and violins turn horizontal for a discrete y", {
  drawn <- function(p) {
    m <- vellum::scene_model(vellum::as_vellum_scene(p))
    m$elements
  }
  expect_identical(
    .dist_orient(
      .resolve_layers(
        vplot(mtcars) |> mark_boxplot(x = mpg, y = factor(cyl))
      )[[1]]
    ),
    "y"
  )
  expect_identical(
    .dist_orient(
      .resolve_layers(
        vplot(mtcars) |> mark_boxplot(x = factor(cyl), y = mpg)
      )[[1]]
    ),
    "x"
  )
  # a horizontal box is wider than tall; its median segment is vertical
  e <- drawn(vplot(mtcars) |> mark_boxplot(x = mpg, y = factor(cyl)))
  box <- e[e$mark == "rect", ][-1, ][1, ]
  expect_gt(box$x - box$x0, box$y - box$y0)
  # the horizontal violin trains x over the density and y over the bands
  p <- vplot(iris) |> mark_violin(x = Sepal.Length, y = Species, trim = FALSE)
  sc <- .train_scales(p, .resolve_layers(p))
  supp <- range(stats::density(iris$Sepal.Length[iris$Species == "setosa"])$x)
  expect_lte(sc$x$domain[1], supp[1])
  expect_true(isTRUE(sc$y$discrete))
  # orientation can be forced
  q <- vplot(mtcars) |>
    mark_violin(x = factor(cyl), y = mpg, orientation = "x")
  expect_identical(
    .dist_orient(.resolve_layers(q)[[1]]),
    "x"
  )
  expect_error(mark_boxplot(vplot(mtcars), orientation = "z"), "orientation")
  expect_no_error(drawn(
    vplot(mtcars) |> mark_boxplot(x = mpg, y = factor(cyl), fill = factor(am))
  ))
})

test_that("a violin on a binned axis is estimated from the data, not the bin centres (VP-30)", {
  p <- vplot(iris) |>
    mark_violin(x = Species, y = Sepal.Length) |>
    scale_y_binned(n = 5)
  sc <- .train_scales(p, .resolve_layers(p))
  expect_identical(sc$y$type, "binned")
  # trimmed to each species' real range, not to its outer bin centres
  v <- iris$Sepal.Length[iris$Species == "setosa"]
  expect_equal(range(.native_values(sc$y, v)), range(v))
  d <- .density_of(.native_values(sc$y, v), 1, trim = TRUE)
  expect_equal(range(d$x), range(v))
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that("a histogram on a transformed x bins in transformed space (VP-196)", {
  vals <- function(p) .resolve_layers(p)[[1]]$values
  logh <- function(...) {
    vals(vplot(mtcars) |> mark_histogram(x = hp, ...) |> scale_x_log10())
  }
  # ggplot2::layer_data(ggplot(mtcars, aes(hp)) + geom_histogram(bins = 6) +
  #   scale_x_log10()): equal bins on the log axis, edges back in data units
  r <- logh(bins = 6)
  expect_equal(r$y, c(2, 3, 12, 8, 6, 1))
  expect_equal(
    log10(c(r$xmin, r$xmax[6])),
    c(1.635099, 1.796907, 1.958716, 2.120524, 2.282332, 2.444141, 2.605949),
    tolerance = 1e-6
  )
  expect_equal(log10(r$x), (log10(r$xmin) + log10(r$xmax)) / 2)
  # binwidth and boundary are in transformed units, breaks in data units
  bw <- logh(binwidth = 0.1, boundary = 2)
  expect_equal(bw$y, c(2, 3, 4, 8, 2, 6, 5, 1, 1))
  expect_equal(bw$width, rep(0.1, 9))
  br <- logh(breaks = c(50, 100, 200, 400))
  expect_equal(br$y, c(9, 16, 7))
  expect_equal(br$xmin, c(50, 100, 200))
  # the frequency polygon pads on the log axis too
  fp <- vals(
    vplot(mtcars) |> mark_freqpoly(x = hp, bins = 6) |> scale_x_log10()
  )
  expect_equal(fp$y, c(0, 2, 3, 12, 8, 6, 1, 0))
  # sqrt as ggplot2: counts 5 9 5 8 4 1
  sq <- vals(
    vplot(mtcars) |> mark_histogram(x = hp, bins = 6) |> scale_x_sqrt()
  )
  expect_equal(sq$y, c(5, 9, 5, 8, 4, 1))
})

test_that("a histogram on a reversed x bins on the reversed axis (VP-217)", {
  vals <- function(p) .resolve_layers(p)[[1]]$values
  revh <- function(d, ...) {
    vals(vplot(d) |> mark_histogram(x = x, ...) |> scale_x_reverse())
  }
  # ggplot2::layer_data(ggplot(data.frame(x = 1:20), aes(x)) +
  #   geom_histogram(binwidth = 5, center = 1) + scale_x_reverse()):
  # edges 1.5, 6.5, ... in data units (centre 1 on the reversed axis)
  r <- revh(data.frame(x = 1:20), binwidth = 5, center = 1)
  expect_equal(r$xmin, c(16.5, 11.5, 6.5, 1.5, -3.5))
  expect_equal(r$xmax, c(21.5, 16.5, 11.5, 6.5, 1.5))
  expect_equal(r$x, c(19, 14, 9, 4, -1))
  expect_equal(r$y, c(4, 5, 5, 5, 1))
  expect_true(all(r$xmin < r$xmax))
  mt <- data.frame(x = mtcars$hp)
  # bins = 6: ggplot2's counts 1 1 5 8 12 5, edges from 363.3 down
  b <- revh(mt, bins = 6)
  expect_equal(b$y, c(1, 1, 5, 8, 12, 5))
  expect_equal(b$xmax[1], 363.3, tolerance = 1e-6)
  expect_equal(b$xmin[6], 23.7, tolerance = 1e-6)
  # boundary in reversed units, breaks in data units (sorted on the axis)
  bb <- revh(mt, binwidth = 50, boundary = 100)
  expect_equal(bb$y, c(1, 1, 5, 8, 8, 9))
  expect_equal(bb$xmin, c(300, 250, 200, 150, 100, 50))
  br <- revh(mt, breaks = c(50, 100, 200, 400))
  expect_equal(br$y, c(7, 16, 9))
  expect_equal(br$xmin, c(200, 100, 50))
  # the frequency polygon pads beyond both ends
  fp <- vals(
    vplot(mt) |> mark_freqpoly(x = x, bins = 6) |> scale_x_reverse()
  )
  expect_equal(fp$y, c(0, 1, 1, 5, 8, 12, 5, 0))
  expect_equal(fp$x[c(1, 8)], c(391.6, -4.6), tolerance = 1e-6)
  # it still draws, as many bars as on an unreversed axis
  expect_no_error(vellum::as_vellum_scene(
    vplot(mt) |> mark_histogram(x = x, bins = 6) |> scale_x_reverse()
  ))
})

test_that("zeros on a log histogram are left out with one warning (VP-196)", {
  d <- data.frame(x = c(0, 0, 1:20))
  w <- character(0)
  withCallingHandlers(
    s <- vellum::as_vellum_scene(
      vplot(d) |> mark_histogram(x = x, bins = 5) |> scale_x_log10()
    ),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  expect_length(w, 1L)
  expect_match(w, "Removed 2 rows containing non-finite values")
  r <- suppressWarnings(.resolve_layers(
    vplot(d) |> mark_histogram(x = x, bins = 5) |> scale_x_log10()
  ))[[1]]
  expect_identical(r$stat_dropped, 1:2)
  expect_true(all(is.finite(r$values$xmin)))
  expect_equal(sum(r$values$y), 20)
  # all zeros: an empty panel (VP-210), no base R "NaNs produced"
  w <- character(0)
  expect_no_error(
    withCallingHandlers(
      vellum::as_vellum_scene(
        vplot(data.frame(x = c(0, 0, 0))) |>
          mark_histogram(x = x) |>
          scale_x_log10()
      ),
      warning = function(cnd) {
        w <<- c(w, conditionMessage(cnd))
        invokeRestart("muffleWarning")
      }
    )
  )
  expect_match(w, "Removed 3 rows containing non-finite values", all = FALSE)
  expect_false(any(grepl("NaNs produced", w, fixed = TRUE)))
})

test_that("a break at 0 on a log axis keeps its bin (VP-196 review)", {
  set.seed(3)
  ln <- data.frame(x = stats::rlnorm(200, 2, 1))
  v <- function(br) {
    .resolve_layers(
      vplot(ln) |> mark_histogram(x = x, breaks = br) |> scale_x_log10()
    )[[1]]$values
  }
  # ggplot2 counts 2 120 76 2, the first bin (-Inf, 0] in log units; here
  # its lower edge is the smallest value, so it can be drawn
  r <- v(c(0, 1, 10, 100, 1000))
  expect_equal(r$y, c(2, 120, 76, 2))
  expect_equal(r$xmin[1], min(ln$x))
  expect_true(all(is.finite(log10(c(r$xmin, r$xmax)))))
  # with nothing below the next break, the empty outer bin goes
  r2 <- v(c(0, 0.001, 1, 10, 100, 1000))
  expect_equal(sum(r2$y), 200)
  expect_equal(r2$xmin, c(0.001, 1, 10, 100))
})
