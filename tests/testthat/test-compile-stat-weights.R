# Stats: density bandwidth, weights, one message per cause and
# after_stat() tooltips.

resolved <- function(p, i = 1L) {
  vellumplot:::.build_panels(p)$panels[[1]]$resolved[[i]]
}

set.seed(115)
wd <- data.frame(
  x = round(stats::runif(60, 0, 10), 1),
  y = stats::rnorm(60),
  w = stats::rpois(60, 3),
  g = rep(c("a", "b"), 30)
)
wd$y <- wd$y + wd$x

# Density bandwidth ----------------------------------------------------------

test_that("mark_density(bw =) takes a number or a rule name, as ggplot2", {
  x <- wd$x
  dens <- function(...) resolved(vplot(wd) |> mark_density(x = x, ...))$values$y
  ref <- function(bw, ...) {
    stats::density(x, bw = bw, from = min(x), to = max(x), ...)$y
  }
  expect_equal(dens(bw = 0.3), ref(0.3))
  expect_equal(dens(bw = 0.3, adjust = 2), ref(0.3, adjust = 2))
  expect_equal(dens(bw = "SJ"), ref(stats::bw.SJ(x)))
  expect_equal(dens(bw = "sj-dpi"), ref(stats::bw.SJ(x, method = "dpi")))
  expect_equal(dens(bw = "nrd"), ref(stats::bw.nrd(x)))
  # the default is unchanged
  expect_equal(dens(), ref(stats::bw.nrd0(x)))
  # weighted: the bandwidth still comes from the values alone
  dw <- resolved(vplot(wd) |> mark_density(x = x, weight = w, bw = "nrd"))
  expect_equal(
    dw$values$y,
    stats::density(
      x,
      weights = wd$w / sum(wd$w),
      bw = stats::bw.nrd(x),
      from = min(x),
      to = max(x)
    )$y
  )
  expect_error(vplot(wd) |> mark_density(x = x, bw = "silverman"), "bw")
  expect_error(vplot(wd) |> mark_density(x = x, bw = -1), "positive number")
  expect_error(vplot(wd) |> mark_density(x = x, bw = c(1, 2)), "bw")
})

test_that("mark_density(bw =) matches ggplot2", {
  skip_if_not_installed("ggplot2")
  ld <- function(...) {
    ggplot2::layer_data(
      ggplot2::ggplot(wd, ggplot2::aes(x, weight = w)) +
        ggplot2::geom_density(...)
    )$density
  }
  vd <- function(...) {
    resolved(vplot(wd) |> mark_density(x = x, weight = w, ...))$values$y
  }
  # (ucv may warn that its minimum is at the end of its search range)
  expect_equal(
    suppressWarnings(vd(bw = "ucv")),
    suppressWarnings(ld(bw = "ucv"))
  )
  expect_equal(vd(bw = 0.5, adjust = 0.5), ld(bw = 0.5, adjust = 0.5))
})

# Weighted stats -------------------------------------------------------------

test_that("bin2d and hex count weights", {
  d <- data.frame(x = c(1, 1, 2, 3), y = c(1, 1, 2, 3), w = c(2, 3, 0, 4))
  b <- resolved(vplot(d) |> mark_bin2d(x = x, y = y, weight = w, bins = 2))
  # the first cell holds rows 1-2 (2 + 3), the last rows 3-4 (0 + 4)
  expect_equal(sort(b$values$fill), c(4, 5))
  h <- resolved(vplot(d) |> mark_hex(x = x, y = y, weight = w, bins = 2))
  expect_equal(sum(h$values$fill), sum(d$w))
  # an occupied cell whose weights sum to 0 is still drawn, as in ggplot2
  d$w <- c(2, 3, 0, 0)
  b <- resolved(vplot(d) |> mark_bin2d(x = x, y = y, weight = w, bins = 2))
  expect_equal(sort(b$values$fill), c(0, 5))
  # grouped: each group counts its own weights
  wb <- resolved(
    vplot(wd) |> mark_bin2d(x = x, y = y, weight = w, fill = g, bins = 4)
  )
  cells <- data.frame(x = wb$values$x, y = wb$values$y, g = wb$values$fill)
  expect_equal(anyDuplicated(cells), 0L)
  # unweighted is unchanged
  b <- resolved(vplot(wd) |> mark_bin2d(x = x, y = y, bins = 5))
  expect_equal(sum(b$values$fill), nrow(wd))
})

test_that("mark_smooth() and mark_quantile() weight their fits as ggplot2", {
  skip_if_not_installed("ggplot2")
  gg <- function(geom, ...) {
    ggplot2::layer_data(
      ggplot2::ggplot(wd, ggplot2::aes(x, y, weight = w)) + geom(...)
    )
  }
  for (m in c("lm", "loess")) {
    v <- resolved(
      vplot(wd) |>
        mark_smooth(x = x, y = y, weight = w, method = m, formula = y ~ x)
    )
    g <- gg(ggplot2::geom_smooth, method = m, formula = y ~ x)
    expect_equal(v$values$y, g$y)
    expect_equal(v$values$ymin, g$ymin)
  }
  v <- resolved(
    vplot(wd) |>
      mark_smooth(
        x = x,
        y = y,
        weight = w,
        method = "glm",
        method.args = list(family = stats::gaussian()),
        formula = y ~ x
      )
  )
  g <- gg(
    ggplot2::geom_smooth,
    method = "glm",
    formula = y ~ x,
    method.args = list(family = stats::gaussian())
  )
  expect_equal(v$values$y, g$y)
  skip_if_not_installed("quantreg")
  v <- resolved(
    vplot(wd) |>
      mark_smooth(
        x = x,
        y = y,
        weight = w,
        method = "rq",
        method.args = list(tau = 0.5),
        formula = y ~ x
      )
  )
  fit <- quantreg::rq(y ~ x, tau = 0.5, data = wd, weights = w)
  expect_equal(
    v$values$y,
    unname(stats::predict(fit, data.frame(x = v$values$x)))
  )
  v <- resolved(vplot(wd) |> mark_quantile(x = x, y = y, weight = w))
  g <- gg(ggplot2::geom_quantile, formula = y ~ x)
  expect_equal(sort(v$values$y), sort(g$y))
})

test_that("mark_ecdf() is weighted as ggplot2", {
  d <- data.frame(x = c(3, 1, 2, 2), w = c(1, 2, 3, 4))
  v <- resolved(vplot(d) |> mark_ecdf(x = x, weight = w))
  expect_equal(v$values$x, c(1, 2, 2, 3))
  expect_equal(v$values$y, c(2, 5, 9, 10) / 10)
  skip_if_not_installed("ggplot2")
  v <- resolved(vplot(wd) |> mark_ecdf(x = x, weight = w))
  g <- ggplot2::layer_data(
    ggplot2::ggplot(wd, ggplot2::aes(x, weight = w)) + ggplot2::stat_ecdf()
  )
  fin <- is.finite(g$x)
  f <- stats::approxfun(g$x[fin], g$y[fin], method = "constant", f = 0)
  # the step's height after each run of tied values
  last <- !duplicated(v$values$x, fromLast = TRUE)
  expect_equal(v$values$y[last], f(v$values$x[last]))
})

test_that("a weighted ECDF whose weights sum to 0 warns once per cause", {
  d <- data.frame(
    x = c(1, 2, 3, 4),
    w = c(0, 0, 1, 1),
    g = c("a", "a", "b", "b")
  )
  w <- collect_warnings(
    v <- resolved(vplot(d) |> mark_ecdf(x = x, weight = w, color = g))
  )
  expect_equal(w, "Skipping a: its weights sum to 0 (`mark_ecdf()`).")
  expect_equal(v$values$y, c(0.5, 1))
  d$w <- 0
  w <- collect_warnings(resolved(vplot(d) |> mark_ecdf(x = x, weight = w)))
  expect_length(w, 1L)
  expect_match(w, "the weights sum to 0")
  w <- collect_warnings(
    resolved(vplot(d) |> mark_ecdf(x = x, weight = w, color = g))
  )
  expect_length(w, 2L)
  expect_match(w, "^Skipping")
})

test_that("mark_boxplot() weights its quartiles as ggplot2", {
  skip_if_not_installed("quantreg")
  q <- vellumplot:::.box_quartiles
  expect_equal(q(c(1, 2, 3, 4, 5)), c(2, 3, 4))
  # a weight of 3 on the top value pulls the median up
  expect_equal(q(c(1, 2, 3, 4, 5), c(1, 1, 1, 1, 3))[2], 4)
  skip_if_not_installed("ggplot2")
  for (k in c("a", "b")) {
    s <- wd[wd$g == k, ]
    # (rq says "Solution may be nonunique" for tied quantiles)
    gb <- suppressWarnings(ggplot2::layer_data(
      ggplot2::ggplot(s, ggplot2::aes(g, y, weight = w)) +
        ggplot2::geom_boxplot()
    ))
    expect_equal(q(s$y, s$w), c(gb$lower, gb$middle, gb$upper))
  }
  # the drawn box follows the weighted quartiles
  d <- data.frame(g = "a", y = c(1, 2, 3, 4, 5), w = c(1, 1, 1, 1, 3))
  m <- vellum::scene_model(
    as_vellum_scene(vplot(d) |> mark_boxplot(x = g, y = y, weight = w))
  )
  expect_no_warning(
    as_vellum_scene(vplot(d) |> mark_boxplot(x = g, y = y, weight = w))
  )
  plain <- vellum::scene_model(
    as_vellum_scene(vplot(d) |> mark_boxplot(x = g, y = y))
  )
  expect_false(identical(m$elements, plain$elements))
})

test_that("mark_ellipse() weights its centre and covariance as ggplot2", {
  skip_if_not_installed("ggplot2")
  skip_if_not_installed("MASS")
  for (type in c("norm", "t", "euclid")) {
    v <- resolved(
      vplot(wd) |> mark_ellipse(x = x, y = y, weight = w, type = type)
    )
    g <- ggplot2::layer_data(
      ggplot2::ggplot(wd, ggplot2::aes(x, y, weight = w)) +
        ggplot2::stat_ellipse(type = type)
    )
    expect_equal(v$values$x, g$x)
    expect_equal(v$values$y, g$y)
  }
  # an unweighted ellipse is unchanged
  v <- resolved(vplot(wd) |> mark_ellipse(x = x, y = y, type = "norm"))
  g <- ggplot2::layer_data(
    ggplot2::ggplot(wd, ggplot2::aes(x, y)) +
      ggplot2::stat_ellipse(type = "norm")
  )
  expect_equal(v$values$x, g$x)
  # weights that sum to 0 skip the group with a warning
  wd0 <- transform(wd, w = ifelse(g == "a", 0, w))
  w <- collect_warnings(resolved(
    vplot(wd0) |> mark_ellipse(x = x, y = y, color = g, weight = w)
  ))
  expect_equal(w, "Skipping a: its weights sum to 0 (`mark_ellipse()`).")
})

test_that("mark_dotplot() draws a row as `weight` dots", {
  d <- data.frame(x = c(1, 1, 2, 3), w = c(2, 1, 3, 0))
  v <- resolved(vplot(d) |> mark_dotplot(x = x, weight = w, binwidth = 0.5))
  expect_equal(v$n, 6L)
  expect_equal(as.vector(table(v$values$x)), c(3L, 3L))
  expect_equal(max(v$values$y), 2.5)
  expect_error(
    resolved(vplot(d) |> mark_dotplot(x = x, weight = w / 2)),
    "whole non-negative"
  )
})

test_that("mark_count() sums weights", {
  d <- data.frame(x = c(1, 1, 2), y = c(1, 1, 2), w = c(2, 3, 4))
  v <- resolved(vplot(d) |> mark_count(x = x, y = y, weight = w))
  expect_equal(unname(v$values$size), c(5, 4))
})

test_that("a weight a mark does not use warns once per layer", {
  d <- data.frame(
    x = c(1, 2, 3, 4),
    y = c(1, 3, 2, 4),
    w = 1:4,
    f = c("p", "p", "q", "q")
  )
  w <- collect_warnings(
    vellumplot:::.build_panels(
      vplot(d) |> mark_point(x = x, y = y, weight = w) |> facet_wrap(~f)
    )
  )
  expect_length(w, 1L)
  expect_match(w, "^`mark_point\\(\\)` ignores weight \\(layer 1\\)\\.")
  w <- collect_warnings(
    vellumplot:::.build_panels(
      vplot(d) |> mark_summary(x = f, y = y, weight = w)
    )
  )
  expect_match(w, "`mark_summary\\(\\)` ignores weight")
  # a bar with a `y` draws its heights; with none, it counts the weights
  w <- collect_warnings(
    vellumplot:::.build_panels(vplot(d) |> mark_bar(x = f, y = y, weight = w))
  )
  expect_match(w, "`mark_bar\\(\\)` ignores weight")
  for (p in list(
    vplot(d) |> mark_bar(x = f, weight = w),
    vplot(d) |> mark_histogram(x = x, weight = w),
    vplot(d) |>
      mark_smooth(x = x, y = y, weight = w, method = "lm", formula = y ~ x),
    vplot(d) |> mark_ecdf(x = x, weight = 2),
    vplot(d) |> mark_bin2d(x = x, y = y, weight = w),
    vplot(d) |> mark_violin(x = f, y = y, weight = w),
    vplot(d) |> mark_dotplot(x = x, weight = w),
    vplot(d) |> mark_ellipse(x = x, y = y, weight = w, type = "norm")
  )) {
    expect_no_warning(vellumplot:::.build_panels(p))
  }
})

# One message per cause ------------------------------------------------------

test_that("an all-zero histogram on a log axis warns once", {
  p <- vplot(data.frame(x = c(0, 0, 0))) |>
    mark_histogram(x = x) |>
    scale_x_log10()
  w <- collect_warnings(b <- vellumplot:::.build_panels(p))
  expect_equal(
    w,
    "Removed 3 rows containing non-finite values (layer 1, `mark_histogram()`)."
  )
  # the same for the 2-D bins
  d <- data.frame(x = c(Inf, -Inf), y = c(1, 2))
  for (f in list(mark_bin2d, mark_hex)) {
    w <- collect_warnings(vellumplot:::.build_panels(
      vplot(d) |> f(x = x, y = y)
    ))
    expect_length(w, 1L)
    expect_match(w, "^Removed 2 rows containing non-finite values")
  }
})

test_that("a grouped density with no usable group warns once per group", {
  d <- data.frame(x = c(1, 2, 3, 4), g = c("a", "a", "b", "b"))
  w <- collect_warnings(vellumplot:::.build_panels(
    vplot(d) |> mark_density(x = x, weight = 0, fill = g)
  ))
  expect_equal(
    w,
    c(
      "Skipping a: its weights sum to 0 (`mark_density()`).",
      "Skipping b: its weights sum to 0 (`mark_density()`)."
    )
  )
  d$g <- c("a", "b", "c", "d")
  w <- collect_warnings(vellumplot:::.build_panels(
    vplot(d) |> mark_density(x = x, fill = g)
  ))
  expect_length(w, 4L)
  expect_match(w, "needs at least 2 points")
  # ungrouped, the one message stays
  w <- collect_warnings(vellumplot:::.build_panels(
    vplot(data.frame(x = 1)) |> mark_density(x = x)
  ))
  expect_match(w, "needs at least 2 finite points")
})

test_that("a value that overflows the transform says so", {
  p <- vplot(data.frame(x = 800, y = 1)) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(trans = scales::transform_exp())
  expect_error(
    vellumplot:::.build_panels(p),
    "800 maps to infinity"
  )
  expect_snapshot(vellumplot:::.build_panels(p), error = TRUE)
  # one value left: an axis around it, with distinct breaks
  p <- vplot(data.frame(x = c(700, 800), y = 1)) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(trans = scales::transform_exp())
  w <- collect_warnings(b <- vellumplot:::.build_panels(p))
  expect_length(w, 1L)
  expect_match(w, "Removed 1 row")
  lab <- b$scales$x$labels
  expect_gt(length(lab), 1L)
  expect_false(anyDuplicated(lab) > 0L)
  # an all-zero log axis keeps its own message
  p <- vplot(data.frame(x = c(0, 0), y = 1)) |>
    mark_point(x = x, y = y) |>
    scale_x_log10()
  expect_no_error(suppressWarnings(vellumplot:::.build_panels(p)))
})

# after_stat() tooltips ------------------------------------------------------

test_that("tooltip = after_stat() is evaluated against the stat output", {
  d <- data.frame(x = c(1, 2, 2, 3, 3, 3))
  p <- vplot(d) |> mark_histogram(x = x, bins = 3, tooltip = after_stat(count))
  L <- resolved(p)
  expect_equal(L$meta$tooltip, c(1, 2, 3))
  expect_length(L$meta$data_id, 3L)
  el <- vellum::scene_model(as_vellum_scene(p))$elements
  el <- el[!is.na(el$key), ]
  tips <- vapply(el$meta, function(m) as.character(m$tooltip), "")
  expect_setequal(tips, c("1", "2", "3"))
  # an expression of stat variables, grouped
  d$g <- c("a", "b", "a", "b", "a", "b")
  L <- resolved(
    vplot(d) |>
      mark_bar(x = g, tooltip = after_stat(paste0("n = ", count)))
  )
  expect_equal(L$meta$tooltip, c("n = 3", "n = 3"))
  # a density's tooltip, and a data_id from the stat
  L <- resolved(
    vplot(d) |>
      mark_histogram(
        x = x,
        bins = 3,
        tooltip = after_stat(round(density, 2)),
        data_id = after_stat(x)
      )
  )
  expect_equal(L$meta$data_id, as.character(c(1, 2, 3)))
  # a mark with no stat cannot use it
  expect_error(
    vellumplot:::.build_panels(
      vplot(d) |> mark_point(x = x, y = x, tooltip = after_stat(count))
    ),
    "needs a statistical mark"
  )
})

# Weights per group, warnings once, overflow, unsupported after_stat() ---------

test_that("weights a group cannot use skip that group, not the plot", {
  skip_if_not_installed("quantreg")
  d <- data.frame(
    g = rep(c("a", "b"), each = 10),
    y = c(1:10, 11:20),
    w = c(rep(0, 10), 1:10)
  )
  scn <- function(p) vellum::scene_model(as_vellum_scene(p))
  w <- collect_warnings(scn(vplot(d) |> mark_boxplot(x = g, y = y, weight = w)))
  expect_equal(w, "Skipping a: its weights sum to 0 (`mark_boxplot()`).")
  d$w <- c(-1, rep(1, 19))
  w <- collect_warnings(scn(vplot(d) |> mark_boxplot(x = g, y = y, weight = w)))
  expect_equal(
    w,
    "Skipping a: its weights include negative values (`mark_boxplot()`)."
  )
  d$w <- c(rep(NA, 10), 1:10)
  w <- collect_warnings(scn(vplot(d) |> mark_boxplot(x = g, y = y, weight = w)))
  expect_match(w, "Skipping a: its weights sum to 0")

  # smooth: the other group is still fitted
  sw <- ifelse(wd$g == "a", 0, wd$w)
  w <- collect_warnings(
    L <- resolved(
      vplot(wd) |>
        mark_smooth(
          x = x,
          y = y,
          color = g,
          weight = sw,
          method = "lm",
          formula = y ~ x
        )
    )
  )
  expect_equal(w, "Skipping a: its weights sum to 0 (`mark_smooth()`).")
  expect_setequal(as.character(unique(L$values$color)), "b")
  sw <- ifelse(seq_len(nrow(wd)) == 1L, -1, wd$w)
  w <- collect_warnings(
    resolved(
      vplot(wd) |>
        mark_smooth(x = x, y = y, weight = sw, method = "lm", formula = y ~ x)
    )
  )
  expect_length(w, 1L)
  expect_match(
    w,
    "^`mark_smooth\\(\\)`: the weights include negative values\\."
  )
  w <- collect_warnings(
    resolved(vplot(wd) |> mark_quantile(x = x, y = y, color = g, weight = sw))
  )
  expect_match(w, "^Skipping a: its weights include negative values")

  # density: a bandwidth rule that fails on one group's values
  dd <- data.frame(
    x = c(1, 1, 1, 1, stats::rnorm(20)),
    g = rep(c("a", "b"), c(4, 20))
  )
  for (bw in c("sj", "ucv", "nrd")) {
    w <- collect_warnings(
      L <- resolved(vplot(dd) |> mark_density(x = x, fill = g, bw = bw))
    )
    expect_match(w[1], "Skipping a: the .* bandwidth rule needs values")
    expect_setequal(as.character(unique(L$values$fill)), "b")
  }
  w <- collect_warnings(
    resolved(vplot(data.frame(x = c(2, 2))) |> mark_density(x = x, bw = "sj"))
  )
  expect_length(w, 1L)
  expect_match(w, "bandwidth rule needs values that are not all equal")
})

test_that("the weight warning is given once, also in an animation", {
  d <- data.frame(x = 1:4, y = 1:4, w = 1, t = c(1, 1, 2, 2))
  w <- collect_warnings({
    p <- vplot(d) |>
      mark_point(x = x, y = y, weight = w) |>
      transition_states(t)
    a <- animate(p, nframes = 4)
  })
  expect_length(w, 1L)
  expect_match(w, "ignores weight")
  # the hint names the marks that use one
  expect_match(
    conditionMessage(rlang::catch_cnd(
      vplot(d) |> mark_ridgeline(x = x, y = factor(t), weight = w),
      "warning"
    )),
    "Marks that use a weight: `mark_histogram\\(\\)`"
  )
})

test_that("overflowing transforms: near the largest number, binned, many", {
  ex <- scales::transform_exp()
  b <- vellumplot:::.build_panels(
    vplot(data.frame(x = 709.5, y = 1)) |>
      mark_point(x = x, y = y) |>
      scale_x_continuous(trans = ex)
  )
  lab <- b$scales$x$labels
  expect_gt(length(lab), 1L)
  expect_equal(anyDuplicated(lab), 0L)
  expect_error(
    vellumplot:::.build_panels(
      vplot(data.frame(x = c(800, 801))) |>
        mark_histogram(x = x) |>
        scale_x_continuous(trans = ex)
    ),
    "800 and 801 map to infinity"
  )
  expect_error(
    vellumplot:::.build_panels(
      vplot(data.frame(x = 1, y = c(800, 900, 1000, 1e4, 2e4))) |>
        mark_point(x = x, y = y) |>
        scale_y_continuous(trans = ex)
    ),
    "800, 900, 1000 and 2 more map to infinity"
  )
})

test_that("distribution marks say they do not support after_stat()", {
  d <- data.frame(g = c("a", "a", "b"), y = c(1, 2, 3))
  expect_error(
    vellumplot:::.build_panels(
      vplot(d) |> mark_boxplot(x = g, y = y, tooltip = after_stat(count))
    ),
    "`mark_boxplot\\(\\)` does not support `after_stat\\(\\)` yet"
  )
  expect_error(
    vellumplot:::.build_panels(
      vplot(d) |> mark_violin(x = g, y = y, tooltip = after_stat(n))
    ),
    "`mark_violin\\(\\)` does not support"
  )
})
