# Rows dropped by stats and discrete limits, empty log axes, and weights
# (VP-209, VP-210, VP-212, VP-213, VP-214, VP-215).

collect_warnings <- function(expr) {
  w <- character()
  withCallingHandlers(
    expr,
    warning = function(c) {
      w <<- c(w, conditionMessage(c))
      invokeRestart("muffleWarning")
    }
  )
  w
}

# VP-209 ---------------------------------------------------------------------

test_that("path marks drop rows outside discrete limits and count them", {
  d <- data.frame(g = c("a", "b", "c", "a"), v = c(1, 2, 10, 3))
  for (m in c("mark_line", "mark_area", "mark_step", "mark_path")) {
    f <- get(m)
    p <- vplot(d) |>
      f(x = g, y = v, group = 1) |>
      scale_x_discrete(limits = c("a", "b"))
    w <- collect_warnings(b <- vellumplot:::.build_panels(p))
    expect_length(w, 1L)
    expect_match(
      w,
      "Removed 1 row containing missing values or values outside the scale range"
    )
    # the row outside the limits trains no y range
    expect_lt(max(b$scales$y$domain), 10)
    rep <- spec_diagnose(p)$report
    expect_identical(rep$limits, 1L)
  }
})

test_that("a path breaks at a row outside discrete limits", {
  d <- data.frame(t = c("a", "b", "c", "d"), v = c(1, 2, 10, 3))
  p <- vplot(d) |>
    mark_path(x = t, y = v) |>
    scale_x_discrete(limits = c("a", "b", "d"))
  b <- suppressWarnings(vellumplot:::.build_panels(p))
  L <- b$panels[[1]]$resolved[[1]]
  expect_true(is.na(L$values$y[3]))
  expect_identical(L$values$y[-3], c(1, 2, 3))
})

# VP-212 ---------------------------------------------------------------------

test_that("a numeric column on an explicit discrete axis is discrete", {
  p <- vplot(mtcars) |>
    mark_point(x = cyl, y = mpg) |>
    scale_x_discrete(limits = c("4", "6"))
  w <- collect_warnings(b <- vellumplot:::.build_panels(p))
  expect_identical(b$scales$x$type, "discrete")
  expect_identical(b$scales$x$labels, c("4", "6"))
  expect_match(w, "Removed 14 rows", fixed = TRUE)
  expect_identical(spec_diagnose(p)$report$limits, 14L)

  p <- vplot(data.frame(x = c(10, 2, 1), y = 1:3)) |>
    mark_point(x = x, y = y) |>
    scale_x_discrete()
  b <- vellumplot:::.build_panels(p)
  expect_identical(b$scales$x$type, "discrete")
  # numeric order, not text order
  expect_identical(b$scales$x$labels, c("1", "2", "10"))
})

test_that("a missing number on a discrete axis gets the NA band", {
  p <- vplot(data.frame(x = c(1, NA, 2), y = 1:3)) |>
    mark_point(x = x, y = y) |>
    scale_x_discrete()
  w <- collect_warnings(b <- vellumplot:::.build_panels(p))
  expect_length(w, 0L)
  expect_identical(b$scales$x$labels, c("1", "2", "NA"))
})

test_that("a stat that reads x as numbers keeps it numeric", {
  p <- vplot(mtcars) |>
    mark_histogram(x = mpg, bins = 5) |>
    scale_x_discrete()
  b <- vellumplot:::.build_panels(p)
  expect_equal(sum(b$panels[[1]]$resolved[[1]]$values$y), 32)
})

# VP-210 ---------------------------------------------------------------------

test_that("an empty or zero-width log range draws an empty panel", {
  p <- vplot(data.frame(x = rep(0, 10))) |>
    mark_histogram(x = x) |>
    scale_x_log10()
  b <- suppressWarnings(vellumplot:::.build_panels(p))
  expect_true(all(is.finite(b$scales$x$domain)))
  expect_equal(b$scales$x$data_range, 10^c(-0.5, 0.5))
  expect_no_error(suppressWarnings(vellum::as_vellum_scene(p)))

  p <- vplot(data.frame(x = 0.2, y = 1)) |>
    mark_point(x = x, y = y) |>
    scale_x_log10()
  b <- vellumplot:::.build_panels(p)
  expect_equal(log10(b$scales$x$data_range), log10(0.2) + c(-0.5, 0.5))

  p <- vplot(data.frame(x = c(-1, -2), y = 1)) |>
    mark_point(x = x, y = y) |>
    scale_x_sqrt()
  b <- suppressWarnings(vellumplot:::.build_panels(p))
  expect_equal(b$scales$x$data_range, c(0, 1))
})

test_that("a zero-width linear range keeps its one-unit window", {
  p <- vplot(data.frame(x = c(3, 3), y = 1)) |> mark_point(x = x, y = y)
  b <- vellumplot:::.build_panels(p)
  expect_equal(b$scales$x$data_range, c(2.5, 3.5))
})

# VP-213 ---------------------------------------------------------------------

test_that("stat non-finite rows warn once per layer across panels", {
  d <- data.frame(x = c(NA, 1:9, NA, 2:10), f = rep(c("a", "b"), c(10, 10)))
  d$x[c(3, 13)] <- 0
  p <- vplot(d) |>
    mark_histogram(x = x, bins = 5) |>
    facet_wrap(~f) |>
    scale_x_log10()
  w <- collect_warnings(vellum::as_vellum_scene(p))
  expect_identical(
    w,
    "Removed 4 rows containing missing or non-finite values (layer 1, `mark_histogram()`)."
  )
  p <- vplot(d) |> mark_density(x = x) |> facet_wrap(~f)
  w <- collect_warnings(vellum::as_vellum_scene(p))
  expect_identical(
    w,
    "Removed 2 rows containing non-finite values (layer 1, `mark_density()`)."
  )
})

test_that("the merged warning carries both classes and its counts", {
  p <- vplot(data.frame(x = c(0, 1, 2, NA))) |>
    mark_density(x = x) |>
    scale_x_log10()
  cnd <- NULL
  withCallingHandlers(
    vellum::as_vellum_scene(p),
    vellumplot_nonfinite_rows = function(c) {
      cnd <<- c
      invokeRestart("muffleWarning")
    }
  )
  expect_s3_class(cnd, "vellumplot_missing_rows")
  # the density reads log10(x), so the 0 is a non-finite input as the NA is
  # (VP-208)
  expect_identical(cnd$n_nonfinite, 2L)
  expect_identical(cnd$n_rows, 2L)
})

test_that("a stat run outside the compile still warns itself", {
  L <- vellumplot:::.resolve_layer(
    vplot(data.frame(x = c(1, 2, Inf))) |>
      mark_density(x = x) |>
      (\(p) p@layers[[1]])(),
    data.frame(x = c(1, 2, Inf))
  )
  expect_warning(
    vellumplot:::.apply_stat(L),
    class = "vellumplot_nonfinite_rows"
  )
})

# VP-214 ---------------------------------------------------------------------

test_that("rows outside explicit histogram breaks warn and are diagnosed", {
  set.seed(1)
  d <- data.frame(x = c(0.5, 0.7, exp(runif(198, 0.1, 6.5))))
  p <- vplot(d) |> mark_histogram(x = x, breaks = c(1, 10, 100, 1000))
  w <- collect_warnings(b <- vellumplot:::.build_panels(p))
  expect_identical(
    w,
    "Removed 2 rows containing values outside the bin breaks (layer 1, `mark_histogram()`)."
  )
  expect_equal(sum(b$panels[[1]]$resolved[[1]]$values$y), 198)
  rep <- spec_diagnose(p)$report
  expect_identical(rep$stat, 2L)
  expect_identical(rep$dropped, 2L)
  # on a log axis too
  w <- collect_warnings(vellumplot:::.build_panels(p |> scale_x_log10()))
  expect_match(w, "Removed 2 rows containing values outside the bin breaks")
})

# VP-215 ---------------------------------------------------------------------

test_that("weight is respected by bin, count and density", {
  d <- data.frame(x = c(1, 2, 2, 3, 3, 3), w = c(10, 1, 1, 1, 1, 1))
  yv <- function(p) {
    vellumplot:::.build_panels(p)$panels[[1]]$resolved[[1]]$values$y
  }
  expect_equal(
    yv(vplot(d) |> mark_histogram(x = x, weight = w, bins = 3)),
    c(10, 2, 3)
  )
  expect_equal(
    yv(vplot(d) |> mark_freqpoly(x = x, weight = w, bins = 3)),
    c(0, 10, 2, 3, 0)
  )
  expect_equal(yv(vplot(d) |> mark_bar(x = x, weight = w)), c(10, 2, 3))
  # grouped counts
  d$g <- c("a", "a", "b", "b", "a", "b")
  b <- vellumplot:::.build_panels(
    vplot(d) |> mark_bar(x = x, weight = w, fill = g, position = "dodge")
  )
  L <- b$panels[[1]]$resolved[[1]]
  expect_equal(sum(L$values$y), sum(d$w))
  # density: weights normalised per group, as ggplot2
  dens <- yv(vplot(d) |> mark_density(x = x, weight = w))
  ref <- stats::density(
    d$x,
    weights = d$w / sum(d$w),
    bw = stats::bw.nrd0(d$x),
    from = 1,
    to = 3
  )
  expect_equal(dens, ref$y)
})

test_that("a missing weight counts as 0 and weight stays out of scales", {
  d <- data.frame(x = c(1, 1, 2), w = c(2, NA, 5), g = c("a", "b", "a"))
  b <- vellumplot:::.build_panels(vplot(d) |> mark_bar(x = x, weight = w))
  L <- b$panels[[1]]$resolved[[1]]
  expect_equal(L$values$y, c(2, 5))
  expect_null(L$values$weight)
  expect_false("weight" %in% names(b$scales))
  expect_error(
    vellumplot:::.build_panels(vplot(d) |> mark_histogram(x = x, weight = g)),
    "must be numeric"
  )
})

# Review follow-ups -----------------------------------------------------------

test_that("one layer that needs numbers keeps the shared axis continuous", {
  p <- vplot(mtcars) |>
    mark_point(x = cyl, y = mpg) |>
    mark_smooth(x = cyl, y = mpg, method = "lm") |>
    scale_x_discrete()
  b <- vellumplot:::.build_panels(p)
  expect_identical(b$scales$x$type, "continuous")
  expect_true(is.numeric(b$panels[[1]]$resolved[[1]]$values$x))

  p <- vplot(mtcars) |>
    mark_histogram(x = cyl) |>
    mark_point(x = cyl, y = 1) |>
    scale_x_discrete()
  b <- vellumplot:::.build_panels(p)
  expect_identical(b$scales$x$type, "continuous")

  # a polygon draws its own geometry from the numbers
  d <- data.frame(x = c(1, 2, 3), y = c(1, 3, 1))
  for (p in list(
    vplot(d) |> mark_polygon(x = x, y = y) |> scale_x_discrete(),
    vplot(d) |>
      mark_point(x = x, y = y) |>
      mark_polygon(x = x, y = y) |>
      scale_x_discrete()
  )) {
    expect_identical(vellumplot:::.build_panels(p)$scales$x$type, "continuous")
  }

  # every layer can take categories: discrete
  p <- vplot(mtcars) |>
    mark_point(x = cyl, y = mpg) |>
    mark_line(x = cyl, y = mpg) |>
    scale_x_discrete()
  expect_identical(vellumplot:::.build_panels(p)$scales$x$type, "discrete")
})

test_that("numeric discrete limits name levels as text", {
  p <- vplot(mtcars) |>
    mark_point(x = cyl, y = mpg) |>
    scale_x_discrete(limits = c(4, 6))
  w <- collect_warnings(b <- vellumplot:::.build_panels(p))
  expect_identical(b$scales$x$labels, c("4", "6"))
  expect_match(w, "Removed 14 rows", fixed = TRUE)
  expect_identical(spec_diagnose(p)$report$limits, 14L)
  # a factor column too
  p <- vplot(transform(mtcars, f = factor(cyl))) |>
    mark_point(x = f, y = mpg) |>
    scale_x_discrete(limits = c(4, 6))
  w <- collect_warnings(b <- vellumplot:::.build_panels(p))
  expect_identical(b$scales$x$labels, c("4", "6"))
  expect_match(w, "Removed 14 rows", fixed = TRUE)
})

test_that("a labelling function gets numeric levels as numbers", {
  d <- data.frame(x = c(0.1, 0.25, NA), y = 1:3)
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    scale_x_discrete(labels = scales::label_percent())
  b <- vellumplot:::.build_panels(p)
  expect_identical(b$scales$x$labels, c("10%", "25%", "NA"))
  # text levels still reach it as text
  p <- vplot(data.frame(x = c("a", "b"), y = 1:2)) |>
    mark_point(x = x, y = y) |>
    scale_x_discrete(labels = toupper)
  expect_identical(vellumplot:::.build_panels(p)$scales$x$labels, c("A", "B"))
})

test_that("weights are validated", {
  d <- data.frame(
    x = c(1, 2, 3, 4),
    w = c(1, Inf, 1, 1),
    g = c("a", "a", "b", "b")
  )
  expect_error(
    vellumplot:::.build_panels(vplot(d) |> mark_histogram(x = x, weight = w)),
    "`mark_histogram\\(\\)`: weight must be finite"
  )
  d$w <- c(1, NaN, 1, 1)
  expect_error(
    vellumplot:::.build_panels(vplot(d) |> mark_bar(x = g, weight = w)),
    "must be finite"
  )
  d$w <- c(1, -1, 1, 1)
  w <- collect_warnings(
    b <- vellumplot:::.build_panels(vplot(d) |> mark_density(x = x, weight = w))
  )
  expect_match(w, "needs non-negative weight", all = FALSE)
  expect_length(b$panels[[1]]$resolved[[1]]$values$y, 0L)
  d$w <- c(0, 0, 1, 1)
  w <- collect_warnings(vellumplot:::.build_panels(
    vplot(d) |> mark_density(x = x, weight = w, fill = g)
  ))
  expect_match(w, "Skipping a: its weights sum to 0", all = FALSE)
  d$w <- 0
  w <- collect_warnings(vellumplot:::.build_panels(
    vplot(d) |> mark_density(x = x, weight = w)
  ))
  expect_match(w, "the weights sum to 0", all = FALSE)
})

test_that("a weighted count works with after_stat()", {
  d <- data.frame(w = c(5, 1, 2), g = c("a", "b", "c"))
  b <- vellumplot:::.build_panels(
    vplot(d) |> mark_bar(x = g, weight = w, y = after_stat(prop))
  )
  expect_equal(b$panels[[1]]$resolved[[1]]$values$y, c(5, 1, 2) / 8)
})

test_that("the merged warning reads naturally for every mix of reasons", {
  msg <- function(...) {
    tryCatch(
      vellumplot:::.warn_removed_rows(..., i = 1L, mark = "histogram"),
      warning = conditionMessage
    )
  }
  expect_match(msg(2L, 0L), "containing missing values (", fixed = TRUE)
  expect_match(
    msg(2L, 1L),
    "containing missing values or values outside the scale range (",
    fixed = TRUE
  )
  expect_match(
    msg(3L, 1L, n_nonfinite = 1L),
    "containing missing or non-finite values, or values outside the scale range (",
    fixed = TRUE
  )
  expect_match(
    msg(2L, 0L, n_nonfinite = 1L, n_breaks = 1L),
    "containing non-finite values or values outside the bin breaks (",
    fixed = TRUE
  )
  expect_match(
    msg(2L, 1L, n_breaks = 1L),
    "containing missing values, or values outside the scale range or the bin breaks (",
    fixed = TRUE
  )
})

test_that("an animation sums the merged counts per layer", {
  d <- data.frame(
    x = c(0, 0, NA, Inf, 1:16),
    t = rep(1:4, 5)
  )
  p <- vplot(d) |>
    mark_histogram(x = x, breaks = c(2, 5, 10)) |>
    transition_states(t)
  w <- character()
  cls <- list()
  withCallingHandlers(
    animate(p, nframes = 4),
    warning = function(c) {
      w <<- c(w, conditionMessage(c))
      cls[[length(cls) + 1L]] <<- c
      invokeRestart("muffleWarning")
    }
  )
  rr <- Filter(function(c) inherits(c, "vellumplot_missing_rows"), cls)
  expect_length(rr, 1L)
  expect_identical(rr[[1]]$n_nonfinite, 1L)
  expect_identical(rr[[1]]$n_rows, 11L)
  expect_identical(rr[[1]]$n_breaks, 9L)
  expect_match(
    conditionMessage(rr[[1]]),
    "missing or non-finite values, or values outside the bin breaks",
    fixed = TRUE
  )
  tl <- vellumplot:::.removed_rows_tally()
  tl$collect(vellumplot:::.warn_removed_rows(
    5L,
    1L,
    1L,
    "histogram",
    n_nonfinite = 2L,
    n_breaks = 1L
  ))
  tot <- tl$totals(function(i) sum)[["1"]]
  expect_identical(tot$nonfinite, 2L)
  expect_identical(tot$breaks, 1L)
})

test_that("an empty log axis works with free-scale facets", {
  f <- data.frame(x = c(0, 0, 10, 100, 1000), g = c("a", "a", "b", "b", "b"))
  p <- vplot(f) |>
    mark_histogram(x = x) |>
    scale_x_log10() |>
    facet_wrap(~g, scales = "free_x")
  b <- suppressWarnings(vellumplot:::.build_panels(p))
  doms <- lapply(b$panels, function(P) P$x_sc$domain)
  expect_true(all(is.finite(unlist(doms))))
  expect_no_error(suppressWarnings(vellum::as_vellum_scene(p)))
  # a single value on a log axis spans one decade around it
  p <- vplot(data.frame(x = 100, y = 1)) |>
    mark_point(x = x, y = y) |>
    scale_x_log10()
  expect_equal(
    vellumplot:::.build_panels(p)$scales$x$data_range,
    10^c(1.5, 2.5)
  )
})

test_that("the placeholder fallback returns data units", {
  tr <- list(
    transform = function(x) exp(x),
    inverse = function(x) log(x)
  )
  # exp(800) overflows: the window on the positive side of 0 round-trips
  # (VP-235)
  r <- vellumplot:::.placeholder_range(c(800, 800), tr)
  expect_equal(r, log(c(0.5, 1.5)))
  # with no window that round-trips, the plain one in data units
  tr <- list(transform = function(x) x * NaN, inverse = function(x) x)
  r <- vellumplot:::.placeholder_range(c(800, 800), tr)
  expect_equal(r, c(-0.5, 0.5))
})
