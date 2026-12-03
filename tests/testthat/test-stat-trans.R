# Stats compute in transformed space on a transformed position scale, as
# ggplot2's do (VP-208): inputs are mapped by the axis transform, position
# outputs mapped back to data units. The reference values come from
# ggplot2::layer_data() on the same data (ggplot2 4.0.3).

st_vals <- function(p) .resolve_layers(p)[[1]]$values

st_lognormal <- function() {
  set.seed(3)
  data.frame(x = stats::rlnorm(200, 2, 1), g = rep(c("a", "b"), 100))
}

test_that(".stat_trans() gives each axis's transform, reverse negated", {
  p <- vplot(mtcars) |> mark_point(x = hp, y = mpg)
  expect_null(.stat_trans(p)$x)
  expect_null(.stat_trans(p)$y)
  tr <- .stat_trans(p |> scale_x_log10() |> scale_y_reverse())
  expect_equal(tr$x$transform(100), 2)
  expect_equal(tr$y$transform(3), -3)
  expect_equal(tr$y$inverse(-3), 3)
  expect_null(.stat_trans(p |> scale_x_continuous())$x)
  # a date axis computes in data units
  d <- data.frame(t = as.Date("2024-01-01") + 0:9, y = 1:10)
  expect_null(
    .stat_trans(vplot(d) |> mark_point(x = t, y = y) |> scale_x_date())$x
  )
})

test_that("a density on a log x is estimated on the log axis (VP-208)", {
  ln <- st_lognormal()
  d <- st_vals(vplot(ln) |> mark_density(x = x) |> scale_x_log10())
  # ggplot(ln, aes(x)) + geom_density() + scale_x_log10(): peak at 1.029329
  # (log10 units), 0.810664 high; the curve spans the data's log range
  expect_equal(log10(d$x[which.max(d$y)]), 1.029329, tolerance = 1e-6)
  expect_equal(max(d$y), 0.810664, tolerance = 1e-6)
  expect_equal(range(log10(d$x)), c(-0.1753089, 2.0310354), tolerance = 1e-6)
  # on a reversed axis the same curve, mirrored
  r <- st_vals(vplot(mtcars) |> mark_density(x = hp) |> scale_x_reverse())
  u <- st_vals(vplot(mtcars) |> mark_density(x = hp))
  expect_equal(range(r$x), range(u$x))
  expect_equal(max(r$y), max(u$y), tolerance = 1e-3)
})

test_that("a summary on a log y summarises on the log axis (VP-208)", {
  ln <- st_lognormal()
  s <- st_vals(
    vplot(ln) |>
      mark_summary(x = g, y = x, fun.data = "mean_se") |>
      scale_y_log10()
  )
  # ggplot(ln, aes(g, x)) + stat_summary(fun.data = mean_se) +
  #   scale_y_log10(): the mean of log10(x), and its standard error
  expect_equal(log10(s$y), c(0.9171329, 0.8330612), tolerance = 1e-6)
  expect_equal(log10(s$ymin), c(0.8745686, 0.7905023), tolerance = 1e-6)
  expect_equal(log10(s$ymax), c(0.9596973, 0.8756200), tolerance = 1e-6)
  # the point summary (`fun` alone): the geometric mean
  a <- st_vals(vplot(ln) |> mark_summary(x = g, y = x) |> scale_y_log10())
  expect_equal(log10(a$y), c(0.9171329, 0.8330612), tolerance = 1e-6)
  # reversed: the same summary, its range in order
  r <- st_vals(
    vplot(ln) |>
      mark_summary(x = g, y = x, fun.data = "mean_se") |>
      scale_y_reverse()
  )
  expect_equal(r$y, c(13.35430, 11.09108), tolerance = 1e-6)
  expect_equal(r$ymin, c(11.781247, 9.641808), tolerance = 1e-6)
  expect_equal(r$ymax, c(14.92736, 12.54035), tolerance = 1e-6)
  # a summary only groups by x: a numeric x on a log axis keeps its exact
  # values (no transform round trip)
  x30 <- st_vals(
    vplot(data.frame(x = rep(c(3, 7, 30), each = 4), y = 1:12)) |>
      mark_summary(x = x, y = y, fun.data = "mean_se") |>
      scale_x_log10()
  )
  expect_identical(x30$x, c(3, 7, 30))
  n <- st_vals(
    vplot(data.frame(x = rep(c(1, 10, 100), each = 2), y = 1:6)) |>
      mark_summary(x = x, y = y, fun.min = min, fun.max = max) |>
      scale_x_log10()
  )
  expect_equal(n$x, c(1, 10, 100))
  expect_equal(n$y, c(1.5, 3.5, 5.5))
  expect_equal(n$ymin, c(1, 3, 5))
})

test_that("rows a transform cannot map are counted once (VP-208)", {
  d <- data.frame(
    g = rep(c("a", "b"), each = 5),
    y = c(0, 1, 10, 100, 1000, 0, 0, 2, 20, 200)
  )
  cases <- list(
    vplot(d) |>
      mark_summary(x = g, y = y, fun.data = "mean_se") |>
      scale_y_log10(),
    vplot(d) |> mark_summary(x = g, y = y) |> scale_y_log10(),
    vplot(d) |> mark_density(x = y) |> scale_x_log10(),
    vplot(d) |> mark_dotplot(x = y) |> scale_x_log10()
  )
  for (p in cases) {
    w <- character(0)
    withCallingHandlers(
      vellum::as_vellum_scene(p),
      warning = function(cnd) {
        w <<- c(w, conditionMessage(cnd))
        invokeRestart("muffleWarning")
      }
    )
    expect_length(w, 1L)
    expect_match(w, "Removed 3 rows containing non-finite values")
    r <- suppressWarnings(.resolve_layers(p))[[1]]
    expect_identical(r$stat_dropped, c(1L, 6L, 7L))
    rep <- spec_diagnose(p)$report
    expect_equal(rep$transform, 3L)
    expect_equal(rep$dropped, 3L)
  }
  # the summaries leave the zeros out: geometric means of the rest
  r <- suppressWarnings(.resolve_layers(cases[[2]]))[[1]]
  expect_equal(r$values$y, c(10^1.5, 20))
  # the stat outside the compile warns itself, naming its constructor
  p <- cases[[1]]
  expect_warning(
    .apply_stat(.resolve_layer(p@layers[[1]], d), trans = .stat_trans(p)),
    "Removed 3 rows containing non-finite values .*mark_summary"
  )
})

test_that("a dot plot on a log x bins on the log axis (VP-208)", {
  d <- data.frame(x = c(1, 1.1, 10, 11, 100, 110))
  r <- st_vals(
    vplot(d) |> mark_dotplot(x = x, binwidth = 0.1) |> scale_x_log10()
  )
  # bins 0.1 wide in log10 units: one stack per decade
  expect_equal(r$y, c(0.5, 1.5, 0.5, 1.5, 0.5, 1.5))
  expect_equal(log10(r$x), c(0.05, 0.05, 1.05, 1.05, 2.05, 2.05))
})

test_that("a window computes on the data values in data order (VP-208)", {
  d <- data.frame(x = 1:4, y = c(1, 100, 1, 100))
  w <- function(p) st_vals(p)[c("x", "y")]
  base <- function(op) vplot(d) |> mark_line(x = x, y = y, window = op)
  # a running sum on a log axis is still a sum, not a product
  expect_equal(
    w(base(list(op = "cumsum")) |> scale_y_log10()),
    w(base(list(op = "cumsum")))
  )
  expect_equal(
    w(base(list(op = "cumsum")) |> scale_y_log10())$y,
    c(1, 101, 102, 202)
  )
  # a reversed x leaves the order, lags and cumulative starts unchanged
  for (op in list(
    list(op = "cumsum"),
    list(op = "lag"),
    list(op = "mean", k = 2)
  )) {
    expect_equal(w(base(op) |> scale_x_reverse()), w(base(op)))
  }
  expect_null(.STAT_TRANS$window)
})

test_that("marginals compute in the axis transform's space (VP-208)", {
  ln <- st_lognormal()
  ln$y <- ln$x
  ml <- .marg_layer(
    list(x = ln$x),
    add_marginal(vplot(ln) |> mark_point(x = x, y = y))@marginal,
    .stat_trans(vplot(ln) |> scale_x_log10())$x
  )
  d <- st_vals(vplot(ln) |> mark_density(x = x) |> scale_x_log10())
  expect_equal(ml$L$values$x, d$x)
  expect_equal(ml$maxd, max(d$y))
  expect_no_error(vellum::as_vellum_scene(
    vplot(ln) |>
      mark_point(x = x, y = y) |>
      scale_x_log10() |>
      scale_y_reverse() |>
      add_marginal(type = "histogram")
  ))
  # a row the axis cannot map is reported once, by the panel layer
  z <- data.frame(x = c(0, 1, 2, 5, 10, 20, 50, 100), y = 1:8)
  for (ty in c("density", "histogram")) {
    p <- vplot(z) |>
      mark_point(x = x, y = y) |>
      add_marginal(type = ty) |>
      scale_x_log10()
    w <- character(0)
    withCallingHandlers(
      vellum::as_vellum_scene(p),
      warning = function(cnd) {
        w <<- c(w, conditionMessage(cnd))
        invokeRestart("muffleWarning")
      }
    )
    expect_length(w, 1L)
    expect_match(w, "^Removed 1 row .*mark_point")
    expect_equal(sum(spec_diagnose(p)$report$dropped), 1L)
  }
})

test_that("a summary with no mappable row draws nothing (VP-208)", {
  d <- data.frame(g = c("a", "b"), x = 1:2, y = c(0, 0))
  cases <- list(
    vplot(d) |> mark_summary(x = g, y = y) |> scale_y_log10(),
    vplot(d) |>
      mark_summary(x = g, y = y, fun.data = "mean_se") |>
      scale_y_log10()
  )
  for (p in cases) {
    r <- suppressWarnings(.resolve_layers(p))[[1]]
    expect_identical(r$n, 0L)
    expect_identical(r$stat_dropped, 1:2)
  }
})

test_that("a horizontal bar's stat gets the axis transforms swapped (VP-208)", {
  seen <- list()
  local_mocked_bindings(
    .apply_stat_xy = function(L, trans = NULL, warn = TRUE) {
      seen[[length(seen) + 1L]] <<- trans
      L
    }
  )
  tr <- list(x = "x-trans", y = "y-trans")
  d <- data.frame(g = c("a", "b", "b"))
  # categories on y: the stat reads the layer as vertical, so the y scale's
  # transform is the one it finds under `x`
  h <- .resolve_layer((vplot(d) |> mark_bar(y = g))@layers[[1]], d)
  .apply_stat(h, trans = tr)
  expect_identical(seen[[1]], list(x = "y-trans", y = "x-trans"))
  v <- .resolve_layer((vplot(d) |> mark_bar(x = g))@layers[[1]], d)
  .apply_stat(v, trans = tr)
  expect_identical(seen[[2]], tr)
})

test_that("horizontal count bars draw on a log count axis (VP-208)", {
  d <- data.frame(g = rep(c("a", "b", "c"), c(1, 10, 100)))
  p <- vplot(d) |> mark_bar(y = g) |> scale_x_log10()
  r <- .resolve_layers(p)[[1]]$values
  expect_equal(sort(r$x), c(1, 10, 100))
  expect_no_error(vellum::as_vellum_scene(p))
})
