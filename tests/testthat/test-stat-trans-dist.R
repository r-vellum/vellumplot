# Box plots and point-intervals summarise in transformed space on a
# transformed value axis, as ggplot2's stat_boxplot() and ggdist do (VP-225).
# The box reference values come from ggplot2::layer_data() (ggplot2 4.0.3) on
# the same data; they are in transformed units (log10 here), as are the
# summaries the emitters compute.

dist_lognormal <- function() {
  set.seed(3)
  d <- data.frame(x = stats::rlnorm(200, 2, 1), g = rep(c("a", "b"), 100))
  d$h <- rep(c("u", "u", "v", "v"), 50)
  d$w <- rep(1:4, 50)
  d
}

# The `.box_stats()` results of each box `p` draws, in drawing order, as a
# data frame of ggplot2's `layer_data()` columns plus the outlier count.
box_summaries <- function(p) {
  seen <- list()
  box_stats <- .box_stats
  local_mocked_bindings(
    .box_stats = function(v, w = NULL) {
      r <- box_stats(v, w)
      seen[[length(seen) + 1L]] <<- r
      r
    }
  )
  suppressWarnings(vellum::as_vellum_scene(p))
  do.call(
    rbind,
    lapply(seen, function(r) {
      data.frame(
        lower = r$q[1],
        middle = r$q[2],
        upper = r$q[3],
        ymin = r$lo,
        ymax = r$hi,
        nout = sum(r$out)
      )
    })
  )
}

# The `.point_interval()` results of each point-interval `p` draws.
point_intervals <- function(p) {
  seen <- list()
  point_interval <- .point_interval
  local_mocked_bindings(
    .point_interval = function(v, widths, point) {
      r <- point_interval(v, widths, point)
      seen[[length(seen) + 1L]] <<- r
      r
    }
  )
  suppressWarnings(vellum::as_vellum_scene(p))
  seen
}

# ggplot(ln, aes(g, x)) + geom_boxplot() + scale_y_log10()
GG_BOX_LOG <- data.frame(
  lower = c(0.5777347, 0.5265799),
  middle = c(0.9559948, 0.8015909),
  upper = c(1.211010, 1.167041),
  ymin = c(0.1197158, -0.1753089),
  ymax = c(2.031035, 2.012975),
  nout = c(0L, 0L)
)

test_that("a box plot on a log y summarises the log values (VP-225)", {
  ln <- dist_lognormal()
  b <- box_summaries(
    vplot(ln) |> mark_boxplot(x = g, y = x) |> scale_y_log10()
  )
  # in data space the 1.5 IQR rule flags 11 outliers; on the log axis none
  expect_equal(b, GG_BOX_LOG, tolerance = 1e-6)
  # an untransformed axis is unchanged: ggplot(ln, aes(g, x)) + geom_boxplot()
  u <- box_summaries(vplot(ln) |> mark_boxplot(x = g, y = x))
  expect_equal(u$middle, c(9.036522, 6.332750), tolerance = 1e-6)
  expect_equal(u$ymax, c(32.87832, 28.85095), tolerance = 1e-6)
  expect_identical(u$nout, c(7L, 4L))
})

test_that("a box plot on a sqrt or reversed y matches ggplot2 (VP-225)", {
  ln <- dist_lognormal()
  s <- box_summaries(
    vplot(ln) |> mark_boxplot(x = g, y = x) |> scale_y_sqrt()
  )
  # ggplot(ln, aes(g, x)) + geom_boxplot() + scale_y_sqrt()
  expect_equal(s$lower, c(1.944779, 1.833542), tolerance = 1e-6)
  expect_equal(s$middle, c(3.006070, 2.516493), tolerance = 1e-6)
  expect_equal(s$upper, c(4.031863, 3.832875), tolerance = 1e-6)
  expect_equal(s$ymin, c(1.1477780, 0.8172323), tolerance = 1e-6)
  expect_equal(s$ymax, c(7.135782, 6.106680), tolerance = 1e-6)
  expect_identical(s$nout, c(3L, 2L))
  # a reversed axis draws flipped: its box is the untransformed one, which
  # ggplot2 reports negated (lower -16.25597 is the upper quartile)
  r <- box_summaries(
    vplot(ln) |> mark_boxplot(x = g, y = x) |> scale_y_reverse()
  )
  expect_equal(r$upper, c(16.25597, 14.69121), tolerance = 1e-6)
  expect_equal(r$ymax, c(32.87832, 28.85095), tolerance = 1e-6)
  expect_identical(r$nout, c(7L, 4L))
})

test_that("a horizontal box plot on a log or reversed x matches (VP-225)", {
  ln <- dist_lognormal()
  # ggplot(ln, aes(x, g)) + geom_boxplot() + scale_x_log10(): the same boxes
  # as the vertical one, as xlower .. xmax
  h <- box_summaries(
    vplot(ln) |> mark_boxplot(x = x, y = g) |> scale_x_log10()
  )
  expect_equal(h, GG_BOX_LOG, tolerance = 1e-6)
  r <- box_summaries(
    vplot(ln) |> mark_boxplot(x = x, y = g) |> scale_x_reverse()
  )
  expect_equal(r$middle, c(9.036522, 6.332750), tolerance = 1e-6)
  expect_identical(r$nout, c(7L, 4L))
})

test_that("dodged and weighted box plots summarise on the log axis (VP-225)", {
  ln <- dist_lognormal()
  # ggplot(ln, aes(g, x, fill = h)) + geom_boxplot() + scale_y_log10()
  g <- box_summaries(
    vplot(ln) |> mark_boxplot(x = g, y = x, fill = h) |> scale_y_log10()
  )
  expect_equal(
    g$middle,
    c(0.9967448, 0.9293667, 0.8737400, 0.7890854),
    tolerance = 1e-6
  )
  expect_equal(
    g$ymin,
    c(0.1197158, 0.1733605, -0.1152622, -0.1753089),
    tolerance = 1e-6
  )
  expect_equal(
    g$upper,
    c(1.252051, 1.169247, 1.125410, 1.172451),
    tolerance = 1e-6
  )
  expect_identical(g$nout, rep(0L, 4))
  skip_if_not_installed("quantreg")
  # ggplot(ln, aes(g, x, weight = w)) + geom_boxplot() + scale_y_log10():
  # rq()'s weighted quartiles of the log values
  w <- box_summaries(
    vplot(ln) |> mark_boxplot(x = g, y = x, weight = w) |> scale_y_log10()
  )
  expect_equal(w$lower, c(0.5451344, 0.5235013), tolerance = 1e-6)
  expect_equal(w$middle, c(0.9346216, 0.8004686), tolerance = 1e-6)
  expect_equal(w$upper, c(1.184251, 1.173665), tolerance = 1e-6)
  expect_equal(w$ymax, c(2.031035, 2.012975), tolerance = 1e-6)
})

test_that("box plots in free-scale facets use each panel's axis (VP-225)", {
  ln <- dist_lognormal()
  ln$f <- rep(c("p", "q"), each = 100)
  ln$x[ln$f == "q"] <- ln$x[ln$f == "q"] * 100
  b <- box_summaries(
    vplot(ln) |>
      mark_boxplot(x = g, y = x) |>
      scale_y_log10() |>
      facet_wrap(~f, scales = "free_y")
  )
  # ggplot(ln, aes(g, x)) + geom_boxplot() + scale_y_log10() +
  #   facet_wrap(~f, scales = "free_y")
  expect_equal(
    b$middle,
    c(0.9441190, 0.8518711, 2.9644185, 2.7650512),
    tolerance = 1e-6
  )
  expect_equal(
    b$ymin,
    c(0.2556148, -0.1152622, 2.1197158, 1.8246911),
    tolerance = 1e-6
  )
  expect_identical(b$nout, c(0L, 0L, 0L, 1L))
})

test_that("a box plot leaves out and counts the rows a log y drops (VP-225)", {
  z <- dist_lognormal()[1:40, ]
  z$x[1:3] <- 0
  p <- vplot(z) |> mark_boxplot(x = g, y = x) |> scale_y_log10()
  w <- character(0)
  withCallingHandlers(
    vellum::as_vellum_scene(p),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  expect_length(w, 1L)
  expect_match(w, "Removed 3 rows")
  # ggplot(z, aes(g, x)) + geom_boxplot() + scale_y_log10(): the zeros left
  # out ("Removed 3 rows containing non-finite outside the scale range")
  b <- box_summaries(p)
  expect_equal(b$lower, c(0.5724480, 0.5030491), tolerance = 1e-6)
  expect_equal(b$middle, c(0.8086983, 0.8852016), tolerance = 1e-6)
  expect_equal(b$ymin, c(0.3392459, 0.1448481), tolerance = 1e-6)
  expect_equal(b$ymax, c(1.433327, 1.419000), tolerance = 1e-6)
})

test_that("a halfeye on a log y summarises the log values (VP-225)", {
  ln <- dist_lognormal()
  # ggdist summarises after the scale transform: the median and quantile
  # intervals of log10(x), and with point = "mean" the mean of log10(x)
  ref <- lapply(c("a", "b"), function(k) log10(ln$x[ln$g == k]))
  pis <- point_intervals(
    vplot(ln) |> mark_halfeye(x = g, y = x) |> scale_y_log10()
  )
  expect_length(pis, 2L)
  for (i in 1:2) {
    expect_equal(pis[[i]]$point, stats::median(ref[[i]]))
    expect_equal(
      pis[[i]]$ints[[1]],
      unname(stats::quantile(ref[[i]], c(0.17, 0.83)))
    )
    expect_equal(
      pis[[i]]$ints[[2]],
      unname(stats::quantile(ref[[i]], c(0.025, 0.975)))
    )
  }
  expect_equal(pis[[1]]$point, 0.9559948, tolerance = 1e-6)
  m <- point_intervals(
    vplot(ln) |>
      mark_interval(x = g, y = x, point = "mean") |>
      scale_y_log10()
  )
  expect_equal(
    vapply(m, `[[`, numeric(1), "point"),
    c(0.9171329, 0.8330612),
    tolerance = 1e-6
  )
  # horizontal, on a log x: the same intervals
  h <- point_intervals(
    vplot(ln) |> mark_halfeye(x = x, y = g) |> scale_x_log10()
  )
  expect_equal(h[[2]]$ints, pis[[2]]$ints)
  # a zero on the log axis is left out of the interval, not summarised as -Inf
  z <- data.frame(g = "a", y = c(0, 1, 10, 100))
  zp <- point_intervals(
    vplot(z) |> mark_interval(x = g, y = y) |> scale_y_log10()
  )
  expect_equal(zp[[1]]$point, 1)
  expect_true(all(is.finite(unlist(zp[[1]]$ints))))
})

# The value-axis positions a box plot draws: its box (from `.rect_units()`)
# and its median and whisker ends (from `.seg_units()`), per box.
drawn_boxes <- function(p) {
  rects <- list()
  segs <- list()
  rect_units <- .rect_units
  seg_units <- .seg_units
  local_mocked_bindings(
    .rect_units = function(scales, xc, yc, w, h) {
      rects[[length(rects) + 1L]] <<- c(yc - h / 2, yc + h / 2)
      rect_units(scales, xc, yc, w, h)
    },
    .seg_units = function(scales, x0, y0, x1, y1) {
      v <- function(u) vctrs::field(u, "value")
      segs[[length(segs) + 1L]] <<- c(v(y0), v(y1))
      seg_units(scales, x0, y0, x1, y1)
    }
  )
  suppressWarnings(vellum::as_vellum_scene(p))
  lapply(seq_along(rects), function(k) {
    s <- segs[(3L * k - 2L):(3L * k)] # median, upper, lower whisker
    c(
      lower = rects[[k]][1],
      middle = s[[1]][1],
      upper = rects[[k]][2],
      ymin = s[[3]][2],
      ymax = s[[2]][2]
    )
  })
}

test_that("a box plot on a binned y summarises the bin centres (VP-225)", {
  ln <- dist_lognormal()
  p <- vplot(ln) |> mark_boxplot(x = g, y = x) |> scale_y_binned()
  # ggplot(ln, aes(g, x)) + geom_boxplot() + scale_y_binned(): the binned
  # scale maps the data to bin centres before the stat, so the box is of
  # the centres (the upper whisker of "a" is 25, not the bin of 32.9)
  b <- drawn_boxes(p)
  for (k in 1:2) {
    expect_equal(
      b[[k]],
      c(lower = 5, middle = 5, upper = 15, ymin = 5, ymax = 25)
    )
  }
  s <- box_summaries(p)
  expect_identical(s$nout, c(9L, 4L))
  # an interval summarises the centres too
  pis <- point_intervals(
    vplot(ln) |> mark_interval(x = g, y = x) |> scale_y_binned()
  )
  ctr <- lapply(c("a", "b"), function(k) {
    v <- ln$x[ln$g == k]
    10 * floor(v / 10) + 5
  })
  for (i in 1:2) {
    expect_equal(pis[[i]]$point, stats::median(ctr[[i]]))
    expect_equal(
      pis[[i]]$ints[[2]],
      unname(stats::quantile(ctr[[i]], c(0.025, 0.975)))
    )
  }
})

test_that(".summary_values() maps through the axis, binned too (VP-225)", {
  sc <- list(type = "binned", map = function(v) round(v))
  expect_identical(.summary_values(sc, c(2.4, 3.6)), c(2, 4))
  # a density estimates on the data values of a binned axis
  expect_identical(.native_values(sc, c(2.4, 3.6)), c(2.4, 3.6))
})

test_that("outlier labels agree with a log-axis box plot (VP-225)", {
  ln <- dist_lognormal()
  # on log10 the box plot flags none (ggplot2 too); the labels follow
  ln$i <- seq_len(nrow(ln))
  p <- vplot(ln) |>
    mark_outlier_label(x = i, y = x, color = g) |>
    scale_y_log10()
  r <- suppressWarnings(.resolve_layers(p))[[1]]
  expect_identical(r$n, 0L)
  # on a linear axis both flag the same 11 rows
  u <- .resolve_layers(
    vplot(ln) |> mark_outlier_label(x = i, y = x, color = g)
  )[[1]]
  expect_identical(u$n, 11L)
  # a label reads the data value, not the logged one
  d <- data.frame(g = "a", i = 1:7, y = c(1, 2, 2, 3, 3, 4, 1000))
  o <- .resolve_layers(
    vplot(d) |> mark_outlier_label(x = i, y = y) |> scale_y_log10()
  )[[1]]
  expect_identical(o$n, 1L)
  expect_equal(o$values$y, 1000)
  expect_identical(o$values$label, "1000")
  b <- box_summaries(vplot(d) |> mark_boxplot(x = g, y = y) |> scale_y_log10())
  expect_identical(b$nout, 1L)
})
