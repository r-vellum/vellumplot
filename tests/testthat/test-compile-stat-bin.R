# Histogram binning with ggplot2's semantics, mark_freqpoly(), the summary
# stat's fun.data, and horizontal box plots / violins.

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
    m <- scene_model_of(p)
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

test_that("a violin on a binned axis is estimated from the data, not the bin centres", {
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

test_that("a histogram on a transformed x bins in transformed space", {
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

test_that("a histogram on a reversed x bins on the reversed axis", {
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

test_that("zeros on a log histogram are left out with one warning", {
  d <- data.frame(x = c(0, 0, 1:20))
  w <- collect_warnings(
    s <- vellum::as_vellum_scene(
      vplot(d) |> mark_histogram(x = x, bins = 5) |> scale_x_log10()
    )
  )
  expect_length(w, 1L)
  expect_match(w, "Removed 2 rows containing non-finite values")
  r <- suppressWarnings(.resolve_layers(
    vplot(d) |> mark_histogram(x = x, bins = 5) |> scale_x_log10()
  ))[[1]]
  expect_identical(r$stat_dropped, 1:2)
  expect_true(all(is.finite(r$values$xmin)))
  expect_equal(sum(r$values$y), 20)
  # all zeros: an empty panel, no base R "NaNs produced"
  w <- collect_warnings(vellum::as_vellum_scene(
    vplot(data.frame(x = c(0, 0, 0))) |>
      mark_histogram(x = x) |>
      scale_x_log10()
  ))
  expect_match(w, "Removed 3 rows containing non-finite values", all = FALSE)
  expect_false(any(grepl("NaNs produced", w, fixed = TRUE)))
})

test_that("a break at 0 on a log axis keeps its bin", {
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

# A bin layer bins one continuous position, as ggplot2's stat_bin() requires.

test_that("a histogram of a discrete position aborts", {
  m <- mtcars
  m$cyl <- factor(m$cyl)
  expect_error(
    as_vellum_scene(vplot(m) |> mark_histogram(x = cyl)),
    class = "vellumplot_stat_bin_input"
  )
  expect_error(
    as_vellum_scene(vplot(m) |> mark_histogram(y = cyl)),
    class = "vellumplot_stat_bin_input"
  )
  expect_error(
    as_vellum_scene(vplot(m) |> mark_histogram(x = cyl) |> facet_wrap(~am)),
    class = "vellumplot_stat_bin_input"
  )
  expect_snapshot(
    as_vellum_scene(vplot(m) |> mark_histogram(x = cyl)),
    error = TRUE
  )
  expect_snapshot(
    as_vellum_scene(vplot(m) |> mark_histogram(y = cyl)),
    error = TRUE
  )
})

test_that("a histogram with both x and y aborts", {
  expect_error(
    as_vellum_scene(vplot(mtcars) |> mark_histogram(x = mpg, y = wt)),
    class = "vellumplot_stat_bin_input"
  )
  expect_snapshot(
    as_vellum_scene(vplot(mtcars) |> mark_freqpoly(x = mpg, y = wt)),
    error = TRUE
  )
  # a computed y is the stat's own, not a second position
  expect_no_error(
    as_vellum_scene(
      vplot(mtcars) |> mark_histogram(x = mpg, y = after_stat(density))
    )
  )
  expect_no_error(as_vellum_scene(vplot(mtcars) |> mark_histogram(y = mpg)))
})

test_that("ggplot2 rejects the same histograms", {
  skip_if_not_installed("ggplot2")
  m <- mtcars
  m$cyl <- factor(m$cyl)
  aes <- ggplot2::aes
  expect_error(ggplot2::ggplot_build(
    ggplot2::ggplot(m, aes(cyl)) + ggplot2::geom_histogram()
  ))
  expect_error(ggplot2::ggplot_build(
    ggplot2::ggplot(m, aes(mpg, wt)) + ggplot2::geom_histogram()
  ))
})

test_that("a time of day or a duration bins, as in ggplot2", {
  skip_if_not_installed("hms")
  set.seed(1)
  d <- data.frame(
    h = hms::as_hms(
      as.POSIXct("2020-01-01", tz = "UTC") + stats::runif(50, 0, 1e5)
    ),
    dt = as.difftime(stats::runif(50, 0, 100), units = "mins")
  )
  for (p in list(
    vplot(d) |> mark_histogram(x = h, bins = 10),
    vplot(d) |> mark_histogram(x = dt, bins = 10),
    vplot(d) |> mark_histogram(y = dt, bins = 10)
  )) {
    L <- .resolve_layers(p)[[1]]
    horiz <- identical(L$stat_params$orientation, "y")
    expect_equal(sum(if (horiz) L$values$x else L$values$y), 50)
  }
})

# The bin stats lay their breaks over the trained range of the panel's
# position scale, as ggplot2 does from `scale$dimension()`:
# shared across fixed facets, widened by other layers, set by the scale's
# limits (out-of-limits rows censored), in the axis transform's space. The
# expected values are ggplot2 4.0.3's `layer_data()`, compared live where
# ggplot2 is installed.

sr_built <- function(p) suppressWarnings(.build_panels(p))

# Every panel's rows of layer `layer` of a vellumplot spec, with `PANEL`.
sr_vp <- function(p, layer = 1L) {
  bp <- sr_built(p)
  do.call(
    rbind,
    lapply(seq_along(bp$panels), function(i) {
      v <- bp$panels[[i]]$resolved[[layer]]$values
      n <- max(lengths(v))
      v <- lapply(v[lengths(v) == n], function(z) {
        if (is.factor(z)) as.character(z) else z
      })
      d <- as.data.frame(v)
      d$PANEL <- i
      d
    })
  )
}

sr_gg <- function(p, layer = 1L) {
  suppressWarnings(suppressMessages(ggplot2::layer_data(p, layer)))
}

# One row per bin: panel, centre, count, edges along `axis`, sorted. A
# vellumplot histogram's count is its bar height (`ymax - ymin`; along x
# when horizontal), a frequency polygon's its `y`.
sr_bins <- function(panel, centre, count, lo, hi, group = 0) {
  out <- data.frame(
    panel = as.integer(panel),
    group = as.character(group),
    centre = centre,
    count = as.numeric(count),
    lo = pmin(lo, hi),
    hi = pmax(lo, hi)
  )
  out <- out[order(out$panel, out$group, out$centre), , drop = FALSE]
  rownames(out) <- NULL
  out
}
sr_vp_bins <- function(v, axis = "x", group = 0) {
  if (axis == "x") {
    sr_bins(v$PANEL, v$x, v$ymax - v$ymin, v$xmin, v$xmax, group)
  } else {
    sr_bins(v$PANEL, v$y, v$xmax - v$xmin, v$ymin, v$ymax, group)
  }
}
sr_gg_bins <- function(g, axis = "x", tf = identity, group = 0) {
  if (axis == "x") {
    sr_bins(g$PANEL, tf(g$x), g$count, tf(g$xmin), tf(g$xmax), group)
  } else {
    sr_bins(g$PANEL, tf(g$y), g$count, tf(g$ymin), tf(g$ymax), group)
  }
}
# ggplot2 censors the edges (and on a reversed axis the centre) of a bar
# hanging past the limits to NA when it maps the stat output; those compare
# as the vellumplot ones.
sr_expect_bins <- function(vb, gb) {
  expect_equal(nrow(vb), nrow(gb))
  for (nm in c("centre", "lo", "hi")) {
    na <- is.na(gb[[nm]])
    gb[[nm]][na] <- vb[[nm]][na]
  }
  expect_equal(vb, gb, tolerance = 1e-6)
}

sr_data <- function() {
  set.seed(1)
  data.frame(
    v = c(stats::rnorm(60, 10, 2), stats::rnorm(60, 20, 5)),
    a = rep(c("a", "b"), each = 60),
    b = rep(c("u", "w", "z"), 40),
    g = rep(c("g1", "g2"), 60),
    w = stats::runif(120)
  )
}

test_that("histogram bins are shared across fixed facets", {
  d <- data.frame(x = c(1, 2, 2, 3, 3, 3, 5, 6), f = rep(c("p", "q"), each = 4))
  v <- sr_vp(vplot(d) |> mark_histogram(x = x, bins = 3) |> facet_wrap(~f))
  # ggplot2: 3, 1, 0 and 0, 2, 2 at x = 1, 3.5, 6 in both panels
  expect_equal(v$x, rep(c(1, 3.5, 6), 2))
  expect_equal(v$y, c(3, 1, 0, 0, 2, 2))
  # a free x keeps each panel's own range: 1, 2, 1 and 2, 1, 1
  f <- sr_vp(
    vplot(d) |>
      mark_histogram(x = x, bins = 3) |>
      facet_wrap(~f, scales = "free_x")
  )
  expect_equal(f$y, c(1, 2, 1, 2, 1, 1))
  expect_equal(f$x[1:3], c(1, 2, 3))
  # a free y leaves x fixed
  fy <- sr_vp(
    vplot(d) |>
      mark_histogram(x = x, bins = 3) |>
      facet_wrap(~f, scales = "free_y")
  )
  expect_equal(fy$y, v$y)
})

test_that("facet and layer ranges match ggplot2", {
  skip_if_not_installed("ggplot2")
  m <- sr_data()
  gg <- ggplot2::ggplot(m, ggplot2::aes(v))
  vp <- vplot(m)
  cases <- list(
    list(
      gg + ggplot2::geom_histogram(bins = 6) + ggplot2::facet_grid(b ~ a),
      vp |> mark_histogram(x = v, bins = 6) |> facet_grid(b ~ a)
    ),
    list(
      gg +
        ggplot2::geom_histogram(bins = 6) +
        ggplot2::facet_grid(b ~ a, scales = "free_x"),
      vp |>
        mark_histogram(x = v, bins = 6) |>
        facet_grid(b ~ a, scales = "free_x")
    ),
    # a second layer widens the scale, so the bins
    list(
      gg +
        ggplot2::geom_histogram(bins = 10) +
        ggplot2::geom_point(
          ggplot2::aes(v, 0),
          data = data.frame(v = c(-5, 45))
        ),
      vp |>
        mark_histogram(x = v, bins = 10) |>
        mark_point(x = v, y = 0, data = data.frame(v = c(-5, 45)))
    ),
    # so does a rule's intercept
    list(
      gg +
        ggplot2::geom_histogram(bins = 10) +
        ggplot2::geom_vline(xintercept = 50),
      vp |> mark_histogram(x = v, bins = 10) |> mark_rule(xintercept = 50)
    ),
    list(
      gg + ggplot2::geom_histogram(binwidth = 2) + ggplot2::facet_wrap(~a),
      vp |> mark_histogram(x = v, binwidth = 2) |> facet_wrap(~a)
    ),
    list(
      ggplot2::ggplot(m, ggplot2::aes(v, weight = w)) +
        ggplot2::geom_histogram(bins = 7) +
        ggplot2::facet_wrap(~a),
      vp |> mark_histogram(x = v, weight = w, bins = 7) |> facet_wrap(~a)
    )
  )
  for (cs in cases) {
    sr_expect_bins(sr_vp_bins(sr_vp(cs[[2]])), sr_gg_bins(sr_gg(cs[[1]])))
  }
})

test_that("groups, stacks and frequency polygons share the range", {
  skip_if_not_installed("ggplot2")
  m <- sr_data()
  g <- sr_gg(
    ggplot2::ggplot(m, ggplot2::aes(v, fill = g)) +
      ggplot2::geom_histogram(bins = 7) +
      ggplot2::facet_wrap(~a)
  )
  v <- sr_vp(
    vplot(m) |> mark_histogram(x = v, fill = g, bins = 7) |> facet_wrap(~a)
  )
  grp <- c("g1", "g2")
  sr_expect_bins(
    sr_vp_bins(v, group = v$fill),
    sr_gg_bins(g, group = grp[g$group])
  )
  g <- sr_gg(
    ggplot2::ggplot(m, ggplot2::aes(v, colour = g)) +
      ggplot2::geom_freqpoly(bins = 7) +
      ggplot2::facet_wrap(~a)
  )
  v <- sr_vp(
    vplot(m) |> mark_freqpoly(x = v, color = g, bins = 7) |> facet_wrap(~a)
  )
  expect_equal(
    sr_bins(v$PANEL, v$x, v$y, v$x, v$x, v$color),
    sr_bins(g$PANEL, g$x, g$count, g$x, g$x, grp[g$group]),
    tolerance = 1e-6
  )
})

test_that("a horizontal histogram bins over the y scale", {
  skip_if_not_installed("ggplot2")
  m <- sr_data()
  gg <- ggplot2::ggplot(m, ggplot2::aes(y = v)) +
    ggplot2::geom_histogram(bins = 7)
  vp <- vplot(m) |> mark_histogram(y = v, bins = 7)
  sr_expect_bins(
    sr_vp_bins(sr_vp(vp |> facet_wrap(~a)), "y"),
    sr_gg_bins(sr_gg(gg + ggplot2::facet_wrap(~a)), "y")
  )
  sr_expect_bins(
    sr_vp_bins(sr_vp(vp |> scale_y_continuous(limits = c(5, 30))), "y"),
    sr_gg_bins(sr_gg(gg + ggplot2::scale_y_continuous(limits = c(5, 30))), "y")
  )
})

test_that("scale limits set the bins and censor the rows outside", {
  skip_if_not_installed("ggplot2")
  m <- sr_data()
  gg <- ggplot2::ggplot(m, ggplot2::aes(v))
  for (lim in list(c(0, 40), c(12, 25), c(12, NA))) {
    sr_expect_bins(
      sr_vp_bins(sr_vp(
        vplot(m) |>
          mark_histogram(x = v, bins = 10) |>
          scale_x_continuous(limits = lim)
      )),
      sr_gg_bins(sr_gg(
        gg +
          ggplot2::geom_histogram(bins = 10) +
          ggplot2::scale_x_continuous(limits = lim)
      ))
    )
  }
  # ggplot2 censors the 65 rows outside c(12, 25) before its stat
  p <- vplot(m) |>
    mark_histogram(x = v, bins = 10) |>
    scale_x_continuous(limits = c(12, 25))
  expect_warning(
    .build_panels(p),
    "Removed 65 rows containing missing values or values outside the scale range"
  )
  rep <- spec_diagnose(p)$report
  expect_equal(rep$limits[1], 65L)
  expect_equal(rep$oob[1], 0L)
  # squish bins them at the limits; keep keeps them (some fall outside the
  # bins), as ggplot2's oob_squish / oob_keep
  for (oob in c("squish", "keep")) {
    v <- sr_vp(
      vplot(m) |>
        mark_histogram(x = v, bins = 10) |>
        scale_x_continuous(limits = c(12, 25), oob = oob)
    )
    g <- sr_gg(
      gg +
        ggplot2::geom_histogram(bins = 10) +
        ggplot2::scale_x_continuous(
          limits = c(12, 25),
          oob = if (oob == "squish") scales::oob_squish else scales::oob_keep
        )
    )
    expect_equal(v$x, g$x, tolerance = 1e-6)
    expect_equal(v$y, g$count)
  }
  # a frequency polygon (a line) keeping them says how many fell outside
  expect_warning(
    .build_panels(
      vplot(m) |>
        mark_freqpoly(x = v, bins = 10) |>
        scale_x_continuous(limits = c(12, 25), oob = "keep")
    ),
    "outside the bin breaks"
  )
})

test_that("the range follows the axis transform", {
  skip_if_not_installed("ggplot2")
  m <- sr_data()
  inv <- list(
    log10 = function(z) 10^z,
    sqrt = function(z) z^2,
    reverse = function(z) -z
  )
  for (tr in names(inv)) {
    v <- sr_vp(
      vplot(m) |>
        mark_histogram(x = v, bins = 6) |>
        facet_wrap(~a) |>
        scale_x_continuous(transform = tr)
    )
    g <- sr_gg(
      ggplot2::ggplot(m, ggplot2::aes(v)) +
        ggplot2::geom_histogram(bins = 6) +
        ggplot2::facet_wrap(~a) +
        ggplot2::scale_x_continuous(transform = tr)
    )
    sr_expect_bins(sr_vp_bins(v), sr_gg_bins(g, tf = inv[[tr]]))
    v <- sr_vp(
      vplot(m) |>
        mark_histogram(x = v, bins = 6) |>
        scale_x_continuous(limits = c(8, 30), transform = tr)
    )
    g <- sr_gg(
      ggplot2::ggplot(m, ggplot2::aes(v)) +
        ggplot2::geom_histogram(bins = 6) +
        ggplot2::scale_x_continuous(limits = c(8, 30), transform = tr)
    )
    sr_expect_bins(sr_vp_bins(v), sr_gg_bins(g, tf = inv[[tr]]))
  }
})

test_that("bin2d breaks come from the trained scales", {
  skip_if_not_installed("ggplot2")
  set.seed(2)
  dd <- data.frame(
    x = c(stats::rnorm(40), stats::rnorm(40, 3, 2)),
    y = c(stats::rnorm(40), stats::rnorm(40, 2)),
    f = rep(c("p", "q"), each = 40),
    w = 1:80
  )
  cells <- function(panel, xmin, xmax, ymin, ymax, count) {
    out <- data.frame(
      panel = as.integer(panel),
      xmin = xmin,
      xmax = xmax,
      ymin = ymin,
      ymax = ymax,
      count = as.numeric(count)
    )
    out <- out[do.call(order, unname(as.list(out))), , drop = FALSE]
    rownames(out) <- NULL
    out
  }
  vc <- function(v) cells(v$PANEL, v$xmin, v$xmax, v$ymin, v$ymax, v$fill)
  gc <- function(g) cells(g$PANEL, g$xmin, g$xmax, g$ymin, g$ymax, g$count)
  gg <- ggplot2::ggplot(dd, ggplot2::aes(x, y))
  vp <- vplot(dd)
  pts <- data.frame(x = c(-8, 12), y = c(-6, 9))
  cases <- list(
    list(
      gg + ggplot2::geom_bin_2d(bins = 8) + ggplot2::facet_wrap(~f),
      vp |> mark_bin2d(x = x, y = y, bins = 8) |> facet_wrap(~f)
    ),
    list(
      gg +
        ggplot2::geom_bin_2d(bins = 8) +
        ggplot2::facet_wrap(~f, scales = "free"),
      vp |>
        mark_bin2d(x = x, y = y, bins = 8) |>
        facet_wrap(~f, scales = "free")
    ),
    list(
      gg + ggplot2::geom_bin_2d(bins = 8) + ggplot2::geom_point(data = pts),
      vp |>
        mark_bin2d(x = x, y = y, bins = 8) |>
        mark_point(x = x, y = y, data = pts)
    ),
    list(
      ggplot2::ggplot(dd, ggplot2::aes(x, y, weight = w)) +
        ggplot2::geom_bin_2d(bins = 6) +
        ggplot2::facet_wrap(~f),
      vp |> mark_bin2d(x = x, y = y, weight = w, bins = 6) |> facet_wrap(~f)
    )
  )
  for (cs in cases) {
    expect_equal(vc(sr_vp(cs[[2]])), gc(sr_gg(cs[[1]])), tolerance = 1e-6)
  }
  # x limits: the cells over the limits, the rows outside censored (and the
  # rows of every x still train y, as ggplot2 trains before it censors)
  p <- vp |>
    mark_bin2d(x = x, y = y, bins = 8) |>
    scale_x_continuous(limits = c(-1, 4))
  v <- vc(sr_vp(p))
  g <- gc(sr_gg(
    gg +
      ggplot2::geom_bin_2d(bins = 8) +
      ggplot2::scale_x_continuous(limits = c(-1, 4))
  ))
  expect_equal(sum(v$count), sum(g$count))
  inside <- v$xmin >= -1 & v$xmax <= 4
  expect_equal(
    v[inside, ],
    g[stats::complete.cases(g), ],
    ignore_attr = TRUE,
    tolerance = 1e-6
  )
  n_out <- sum(dd$x < -1 | dd$x > 4)
  expect_warning(
    .build_panels(p),
    paste(
      "Removed",
      n_out,
      "rows containing missing values or values outside the scale range"
    )
  )
})

test_that("bins with a boundary on the range follow bin_breaks_bins()", {
  r <- data.frame(x = c(0, 1, 2, 3, 4, 5, 6, 10))
  bins_of <- function(...) {
    .resolve_layers(vplot(r) |> mark_histogram(x = x, ...))[[1]]$values
  }
  # ggplot2: an end of the range on the boundary grid makes the width
  # range / bins, so five bins 2 wide
  b <- bins_of(bins = 5, boundary = 0)
  expect_equal(b$xmin, c(0, 2, 4, 6, 8))
  expect_equal(b$y, c(3, 2, 2, 0, 1))
  b <- bins_of(bins = 5, boundary = 2.5)
  expect_equal(b$xmin, c(-1.5, 0.5, 2.5, 4.5, 6.5, 8.5))
  expect_equal(b$y, c(1, 2, 2, 2, 0, 1))
  # off the grid, the width stays range / (bins - 1)
  b <- bins_of(bins = 5, boundary = 1)
  expect_equal(unique(round(b$width, 8)), 2.5)
  skip_if_not_installed("ggplot2")
  for (bd in c(0, 1, 2.5, 4)) {
    g <- sr_gg(
      ggplot2::ggplot(r, ggplot2::aes(x)) +
        ggplot2::geom_histogram(bins = 5, boundary = bd)
    )
    v <- bins_of(bins = 5, boundary = bd)
    expect_equal(v$xmin, g$xmin)
    expect_equal(v$y, g$count)
  }
})

test_that("the counts are tabulated as before", {
  # integer bin codes and tabulate() give the factor / table counts, with
  # a missing group left out and an unused group level kept
  x <- c(0.5, 1.5, 1.5, 2.5, 2.5, 2.5, NA, 3)
  br <- c(0, 1, 2, 3)
  expect_identical(
    .bin_index(x, br),
    cut(
      x,
      br + c(-1e-8, rep(1e-8, 3)),
      right = TRUE,
      include.lowest = TRUE,
      labels = FALSE
    )
  )
  d <- data.frame(
    v = c(1, 2, 2, 3, 3, 3, 4),
    g = factor(c("a", "b", NA, "a", "b", "a", "a"), levels = c("a", "b", "c"))
  )
  r <- suppressWarnings(
    .resolve_layers(vplot(d) |> mark_histogram(x = v, fill = g, bins = 4))
  )[[1]]$values
  cnt <- r$ymax - r$ymin
  expect_equal(cnt[r$fill == "a"], c(1, 0, 2, 1))
  expect_equal(cnt[r$fill == "b"], c(0, 1, 1, 0))
})

test_that("spec_diagnose() counts the stat's rows over the shared range", {
  d <- data.frame(x = c(1, 2, 2, 3, 3, 3, 5, 6), f = rep(c("p", "q"), each = 4))
  p <- vplot(d) |>
    mark_histogram(x = x, breaks = c(0, 2, 4)) |>
    facet_wrap(~f)
  # explicit breaks leave 5 and 6 out in every panel
  expect_equal(.stat_dropped_rows(p)[[1]], c(7L, 8L))
})

test_that("partial limits on a reversed axis open on ggplot2's side", {
  skip_if_not_installed("ggplot2")
  m <- sr_data()
  # c(40, NA) on a reversed axis is open below 40 (ggplot2 fills the NA end
  # from the trained range in transformed space), c(NA, 5) above 5: no row
  # is censored, where both used to empty the histogram
  for (lim in list(c(40, NA), c(NA, 5))) {
    p <- vplot(m) |>
      mark_histogram(x = v, bins = 6) |>
      scale_x_reverse(limits = lim)
    expect_no_warning(.build_panels(p))
    expect_equal(spec_diagnose(p)$report$limits[1], 0L)
    g <- sr_gg(
      ggplot2::ggplot(m, ggplot2::aes(v)) +
        ggplot2::geom_histogram(bins = 6) +
        ggplot2::scale_x_reverse(limits = lim)
    )
    neg <- function(z) -z
    sr_expect_bins(sr_vp_bins(sr_vp(p)), sr_gg_bins(g, tf = neg))
  }
  # a reversed c(30, NA) still censors the rows above 30
  p <- vplot(m) |>
    mark_histogram(x = v, bins = 6) |>
    scale_x_reverse(limits = c(30, NA))
  expect_warning(
    .build_panels(p),
    paste("Removed", sum(m$v > 30), "rows")
  )
})

test_that("mark_density() spans the trained x scale, as ggplot2's", {
  skip_if_not_installed("ggplot2")
  panel_x <- function(p) {
    built <- sr_built(p)
    lapply(built$panels, function(pn) range(pn$resolved[[1]]$values$x))
  }
  gg_x <- function(g) {
    d <- ggplot2::layer_data(g)
    unname(lapply(split(d$x, d$PANEL), range))
  }
  # fixed facets: every panel's curve spans the shared scale
  fixed <- panel_x(vplot(mtcars) |> mark_density(x = mpg) |> facet_wrap(~cyl))
  for (r in fixed) {
    expect_equal(r, range(mtcars$mpg))
  }
  expect_equal(
    fixed,
    gg_x(
      ggplot2::ggplot(mtcars, ggplot2::aes(mpg)) +
        ggplot2::geom_density() +
        ggplot2::facet_wrap(~cyl)
    )
  )
  # free facets: each panel's own range
  free <- panel_x(
    vplot(mtcars) |>
      mark_density(x = mpg) |>
      facet_wrap(~cyl, scales = "free_x")
  )
  expect_equal(
    free,
    gg_x(
      ggplot2::ggplot(mtcars, ggplot2::aes(mpg)) +
        ggplot2::geom_density() +
        ggplot2::facet_wrap(~cyl, scales = "free_x")
    )
  )
  # a second layer and the scale's limits widen the range
  d <- data.frame(v = mtcars$mpg, px = rep(c(0, 40), 16))
  expect_equal(
    panel_x(vplot(d) |> mark_density(x = v) |> mark_point(x = px, y = 0)),
    list(c(0, 40))
  )
  expect_equal(
    panel_x(
      vplot(mtcars) |>
        mark_density(x = mpg) |>
        scale_x_continuous(limits = c(5, 40))
    ),
    list(c(5, 40))
  )
  # a squishing oob moves the values onto the limits before the estimate
  sq <- vplot(mtcars) |>
    mark_density(x = mpg) |>
    scale_x_continuous(limits = c(15, 30), oob = scales::oob_squish)
  gsq <- ggplot2::layer_data(
    ggplot2::ggplot(mtcars, ggplot2::aes(mpg)) +
      ggplot2::geom_density() +
      ggplot2::scale_x_continuous(limits = c(15, 30), oob = scales::oob_squish)
  )
  vsq <- sr_built(sq)$panels[[1]]$resolved[[1]]$values
  expect_equal(range(vsq$x), c(15, 30))
  expect_equal(vsq$y, gsq$y, tolerance = 1e-6)
  # trim = TRUE still ends each group at its own data
  trimmed <- panel_x(
    vplot(mtcars) |> mark_density(x = mpg, trim = TRUE) |> facet_wrap(~cyl)
  )
  expect_equal(trimmed, unname(lapply(split(mtcars$mpg, mtcars$cyl), range)))
})

test_that("an identity layer carries no stat range", {
  d <- data.frame(x = c(1, 2, 2, 3, 3, 3, 5, 6), f = rep(c("p", "q"), each = 4))
  bp <- sr_built(
    vplot(d) |>
      mark_histogram(x = x, bins = 3) |>
      mark_point(x = x, y = 1) |>
      facet_wrap(~f)
  )
  for (p in bp$panels) {
    expect_null(p$resolved[[1]]$stat_range)
    expect_null(p$resolved[[2]]$stat_range)
  }
})

test_that("an animation's keyframes bin over every state's range", {
  d <- data.frame(x = c(1, 2, 2, 3, 3, 3, 5, 6), s = rep(c("p", "q"), each = 4))
  base <- vplot(d) |> mark_histogram(x = x, bins = 3)
  fr <- sr_built(base)$scales
  attr(fr, "bin_range") <- .frozen_bin_range(base)
  expect_equal(attr(fr, "bin_range"), list(x = c(1, 6)))
  state <- vplot(d[d$s == "p", ]) |> mark_histogram(x = x, bins = 3)
  v <- suppressWarnings(.build_panels(state, frozen_scales = fr))
  v <- v$panels[[1]]$resolved[[1]]$values
  expect_equal(v$x, c(1, 3.5, 6))
  expect_equal(v$y, c(3, 1, 0))
  expect_null(.frozen_bin_range(vplot(d) |> mark_point(x = x, y = 1)))
})

test_that("the million-bin guard names the mark", {
  d <- data.frame(x = c(0, 1e7), y = c(0, 1))
  expect_error(
    .build_panels(vplot(d) |> mark_histogram(x = x, binwidth = 1)),
    "mark_histogram"
  )
  expect_error(
    .bin2d_breaks(c(0, 1), 2e6),
    "mark_bin2d"
  )
})
