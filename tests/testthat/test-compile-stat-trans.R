# Stats compute in transformed space on a transformed position scale, as
# ggplot2's do: inputs are mapped by the axis transform, position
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

test_that("a density on a log x is estimated on the log axis", {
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

test_that("a summary on a log y summarises on the log axis", {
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

test_that("rows a transform cannot map are counted once", {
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
    w <- collect_warnings(vellum::as_vellum_scene(p))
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
    .apply_stat(.resolve_layer(p@layers[[1]], d, NULL), trans = .stat_trans(p)),
    "Removed 3 rows containing non-finite values .*mark_summary"
  )
})

test_that("a dot plot on a log x bins on the log axis", {
  d <- data.frame(x = c(1, 1.1, 10, 11, 100, 110))
  r <- st_vals(
    vplot(d) |> mark_dotplot(x = x, binwidth = 0.1) |> scale_x_log10()
  )
  # bins 0.1 wide in log10 units: one stack per decade
  expect_equal(r$.stackpos, c(0.5, 1.5, 0.5, 1.5, 0.5, 1.5))
  # each centred on its values' range in log10 units
  ctr <- (log10(c(1, 10, 100)) + log10(c(1.1, 11, 110))) / 2
  expect_equal(log10(r$x), rep(ctr, each = 2))
})

test_that("a window computes on the data values in data order", {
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

test_that("marginals compute in the axis transform's space", {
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
    w <- collect_warnings(vellum::as_vellum_scene(p))
    expect_length(w, 1L)
    expect_match(w, "^Removed 1 row .*mark_point")
    expect_equal(sum(spec_diagnose(p)$report$dropped), 1L)
  }
})

test_that("a summary with no mappable row draws nothing", {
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

test_that("a horizontal bar's stat gets the axis transforms swapped", {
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
  h <- .resolve_layer((vplot(d) |> mark_bar(y = g))@layers[[1]], d, NULL)
  .apply_stat(h, trans = tr)
  expect_identical(seen[[1]], list(x = "y-trans", y = "x-trans"))
  v <- .resolve_layer((vplot(d) |> mark_bar(x = g))@layers[[1]], d, NULL)
  .apply_stat(v, trans = tr)
  expect_identical(seen[[2]], tr)
})

test_that("horizontal count bars draw on a log count axis", {
  d <- data.frame(g = rep(c("a", "b", "c"), c(1, 10, 100)))
  p <- vplot(d) |> mark_bar(y = g) |> scale_x_log10()
  r <- .resolve_layers(p)[[1]]$values
  expect_equal(sort(r$x), c(1, 10, 100))
  expect_no_error(vellum::as_vellum_scene(p))
})

# 2-D bins on transformed position scales: `mark_bin2d()` and
# `mark_hex()` bin in the axis transform's space, as ggplot2 does, and map
# their cell centres (and bin2d edges) back to data units. The bin2d cells
# are compared with ggplot2::layer_data() (ggplot2 4.0.3), whose positions
# are in transformed units.

b2_lognormal <- function(n = 200) {
  set.seed(3)
  data.frame(
    x = stats::rlnorm(n, 2, 1),
    y = stats::rlnorm(n, 1, 0.7),
    g = rep(c("a", "b"), length.out = n),
    f = rep(c("p", "q"), each = n / 2)
  )
}

# The cells of a resolved bin2d layer (`b2_vp()`, its count as `fill` or
# `alpha`, its edges taken to transformed units by `tx` / `ty`) or of a
# ggplot2 layer_data() (`b2_gg()`), sorted.
b2_cells <- function(xmin, xmax, ymin, ymax, count, group = NULL) {
  out <- data.frame(
    xmin = pmin(xmin, xmax),
    xmax = pmax(xmin, xmax),
    ymin = pmin(ymin, ymax),
    ymax = pmax(ymin, ymax),
    count = as.numeric(count)
  )
  if (!is.null(group)) {
    out$group <- as.character(group)
  }
  out <- out[do.call(order, unname(as.list(out))), , drop = FALSE]
  rownames(out) <- NULL
  out
}
b2_vp <- function(v, tx = identity, ty = identity, group = NULL) {
  b2_cells(
    tx(v$xmin),
    tx(v$xmax),
    ty(v$ymin),
    ty(v$ymax),
    v$fill %||% v$alpha,
    group
  )
}
b2_gg <- function(g, group = NULL) {
  b2_cells(g$xmin, g$xmax, g$ymin, g$ymax, g$count, group)
}
b2_neg <- function(v) -v

b2_layer_data <- function(d, ..., mapping = ggplot2::aes(x, y), bins = 30) {
  # (ggplot2 notes that it drops a `weight` after the stat)
  suppressWarnings(suppressMessages(ggplot2::layer_data(
    Reduce(
      `+`,
      list(...),
      ggplot2::ggplot(d, mapping) + ggplot2::geom_bin_2d(bins = bins)
    )
  )))
}

test_that("bin2d matches ggplot2 untransformed, at any bins", {
  skip_if_not_installed("ggplot2")
  ln <- b2_lognormal()
  for (bins in c(5, 12, 30)) {
    v <- suppressWarnings(.resolve_layers(
      vplot(ln) |> mark_bin2d(x = x, y = y, bins = bins)
    ))[[1]]$values
    expect_equal(b2_vp(v), b2_gg(b2_layer_data(ln, bins = bins)))
  }
  # mtcars at bins = 5
  v <- .resolve_layers(
    vplot(mtcars) |> mark_bin2d(x = wt, y = mpg, bins = 5)
  )[[1]]$values
  g <- b2_layer_data(mtcars, mapping = ggplot2::aes(wt, mpg), bins = 5)
  expect_equal(b2_vp(v), b2_gg(g))
  # weighted counts sum each cell's weights, on the same cells
  w <- .resolve_layers(
    vplot(mtcars) |> mark_bin2d(x = wt, y = mpg, weight = hp, bins = 5)
  )[[1]]$values
  gw <- b2_layer_data(
    mtcars,
    mapping = ggplot2::aes(wt, mpg, weight = hp),
    bins = 5
  )
  expect_equal(b2_vp(w), b2_gg(gw))
})

test_that("bin2d bins on log, sqrt and reversed axes as ggplot2", {
  skip_if_not_installed("ggplot2")
  ln <- b2_lognormal()
  base <- vplot(ln) |> mark_bin2d(x = x, y = y)
  cases <- list(
    list(
      vp = base |> scale_x_log10() |> scale_y_log10(),
      gg = list(ggplot2::scale_x_log10(), ggplot2::scale_y_log10()),
      tx = log10,
      ty = log10
    ),
    list(
      vp = base |> scale_x_sqrt(),
      gg = list(ggplot2::scale_x_sqrt()),
      tx = sqrt,
      ty = identity
    ),
    list(
      vp = base |> scale_y_sqrt(),
      gg = list(ggplot2::scale_y_sqrt()),
      tx = identity,
      ty = sqrt
    ),
    list(
      vp = base |> scale_x_reverse() |> scale_y_log10(),
      gg = list(ggplot2::scale_x_reverse(), ggplot2::scale_y_log10()),
      tx = b2_neg,
      ty = log10
    ),
    list(
      vp = base |> scale_y_reverse(),
      gg = list(ggplot2::scale_y_reverse()),
      tx = identity,
      ty = b2_neg
    )
  )
  for (cs in cases) {
    v <- .resolve_layers(cs$vp)[[1]]$values
    g <- do.call(b2_layer_data, c(list(ln), cs$gg))
    expect_equal(b2_vp(v, cs$tx, cs$ty), b2_gg(g))
  }
  # a small lognormal sample
  set.seed(3)
  small <- data.frame(x = stats::rlnorm(40), y = stats::rlnorm(40))
  v <- .resolve_layers(
    vplot(small) |>
      mark_bin2d(x = x, y = y) |>
      scale_x_log10() |>
      scale_y_log10()
  )[[1]]$values
  g <- b2_layer_data(small, ggplot2::scale_x_log10(), ggplot2::scale_y_log10())
  expect_equal(b2_vp(v, log10, log10), b2_gg(g))
  # the centres are the cells' midpoints on the axis, in data units
  expect_equal(log10(v$x), (log10(v$xmin) + log10(v$xmax)) / 2)
  # width and height stay in transformed units
  expect_equal(v$width, log10(v$xmax) - log10(v$xmin))
})

test_that("grouped and weighted bin2d on a log axis match ggplot2", {
  skip_if_not_installed("ggplot2")
  ln <- b2_lognormal()
  ln$w <- seq_len(nrow(ln)) %% 4
  v <- .resolve_layers(
    vplot(ln) |>
      mark_bin2d(
        x = x,
        y = y,
        color = g,
        alpha = after_stat(count),
        bins = 10
      ) |>
      scale_x_log10()
  )[[1]]$values
  g <- b2_layer_data(
    ln,
    ggplot2::scale_x_log10(),
    mapping = ggplot2::aes(x, y, group = g),
    bins = 10
  )
  expect_equal(
    b2_vp(v, log10, group = v$color),
    b2_gg(g, group = c("a", "b")[g$group])
  )
  vw <- .resolve_layers(
    vplot(ln) |>
      mark_bin2d(x = x, y = y, weight = w, bins = 10) |>
      scale_x_log10() |>
      scale_y_reverse()
  )[[1]]$values
  gw <- b2_layer_data(
    ln,
    ggplot2::scale_x_log10(),
    ggplot2::scale_y_reverse(),
    mapping = ggplot2::aes(x, y, weight = w),
    bins = 10
  )
  expect_equal(b2_vp(vw, log10, b2_neg), b2_gg(gw))
})

test_that("bin2d in free facets bins each panel on its log axis", {
  skip_if_not_installed("ggplot2")
  ln <- b2_lognormal()
  ln$x[ln$f == "q"] <- ln$x[ln$f == "q"] * 1000
  b <- .build_panels(
    vplot(ln) |>
      mark_bin2d(x = x, y = y, bins = 8) |>
      facet_wrap(~f, scales = "free") |>
      scale_x_log10()
  )
  g <- b2_layer_data(
    ln,
    ggplot2::facet_wrap(~f, scales = "free"),
    ggplot2::scale_x_log10(),
    bins = 8
  )
  for (k in 1:2) {
    v <- b$panels[[k]]$resolved[[1]]$values
    expect_equal(
      b2_vp(v, log10),
      b2_gg(g[as.integer(g$PANEL) == k, ])
    )
  }
})

test_that("bin2d and hex leave out the rows a log axis cannot map", {
  d <- data.frame(
    x = c(0, -1, 1, 2, 5, 10, 20, 50, 100),
    y = c(1, 1, 0, 2, 3, 4, 5, 6, 7)
  )
  for (mk in list(mark_bin2d, mark_hex)) {
    p <- vplot(d) |>
      mk(x = x, y = y, bins = 4) |>
      scale_x_log10() |>
      scale_y_log10()
    w <- collect_warnings(vellum::as_vellum_scene(p))
    expect_length(w, 1L)
    expect_match(w, "Removed 3 rows containing non-finite values")
    r <- suppressWarnings(.resolve_layers(p))[[1]]
    expect_identical(r$stat_dropped, 1:3)
    expect_equal(sum(r$values$fill), 6)
    expect_equal(spec_diagnose(p)$report$dropped, 3L)
  }
  # every row unmappable: the layer draws nothing, with the one warning
  z <- data.frame(x = c(0, 0), y = c(1, 2))
  for (mk in list(mark_bin2d, mark_hex)) {
    p <- vplot(z) |> mk(x = x, y = y) |> scale_x_log10()
    r <- suppressWarnings(.resolve_layers(p))[[1]]
    expect_identical(r$n, 0L)
  }
})

test_that("hex bins on the log axis: the lattice of the logged data", {
  ln <- b2_lognormal()
  res <- function(p) .resolve_layers(p)[[1]]$values
  lg <- res(
    vplot(ln) |>
      mark_hex(x = x, y = y, bins = 12) |>
      scale_x_log10() |>
      scale_y_sqrt()
  )
  pre <- res(
    vplot(transform(ln, x = log10(x), y = sqrt(y))) |>
      mark_hex(x = x, y = y, bins = 12)
  )
  expect_equal(log10(lg$x), pre$x)
  expect_equal(sqrt(lg$y), pre$y)
  expect_equal(lg$fill, pre$fill)
  # the hexagon size stays in transformed units, so the emitter draws it on
  # the axis's native (transformed) units
  expect_equal(lg$width, pre$width)
  expect_equal(lg$height, pre$height)
  # far more cells than binning the raw values, which piles into a corner
  raw <- res(vplot(ln) |> mark_hex(x = x, y = y, bins = 12))
  expect_gt(length(lg$x), 1.5 * length(raw$x))
  # a reversed axis mirrors the lattice; weights still sum per cell
  ln$w <- seq_len(nrow(ln)) %% 3
  rv <- res(
    vplot(ln) |>
      mark_hex(x = x, y = y, weight = w, bins = 12) |>
      scale_x_reverse()
  )
  mir <- res(
    vplot(transform(ln, x = -x)) |>
      mark_hex(x = x, y = y, weight = w, bins = 12)
  )
  expect_equal(rv$x, -mir$x)
  expect_equal(rv$fill, mir$fill)
  expect_equal(sum(rv$fill), sum(ln$w))
})

test_that("bin2d cells draw from their edges on a log axis", {
  d <- data.frame(x = c(1, 10, 100, 1000), y = c(1, 10, 100, 1000))
  p <- vplot(d) |>
    mark_bin2d(x = x, y = y, bins = 3) |>
    scale_x_log10() |>
    scale_y_log10()
  b <- .build_panels(p)
  L <- b$panels[[1]]$resolved[[1]]
  t <- .tile_native(L, "x", b$scales$x$map, L$n)
  # native units of a log axis are log10: each cell spans its edges there
  expect_equal(t$size, rep(1, L$n))
  expect_equal(t$centre - t$size / 2, log10(L$values$xmin))
  # the edge cells train the axis, so the outer cells are not clipped
  expect_lte(b$scales$x$domain[1], log10(min(L$values$xmin)))
  expect_gte(b$scales$x$domain[2], log10(max(L$values$xmax)))
  expect_no_error(vellum::as_vellum_scene(p))
  expect_no_error(vellum::as_vellum_scene(p |> coord_flip()))
})

test_that("hex on a sqrt axis draws edge centres below 0 unmirrored", {
  set.seed(8)
  d <- data.frame(x = stats::runif(200, 0, 10), y = stats::runif(200, 0, 25))
  d$y[which.min(d$y)] <- 0
  b <- .build_panels(
    vplot(d) |> mark_hex(x = x, y = y, bins = 6) |> scale_y_sqrt()
  )
  L <- b$panels[[1]]$resolved[[1]]
  pre <- .resolve_layers(
    vplot(transform(d, y = sqrt(y))) |> mark_hex(x = x, y = y, bins = 6)
  )[[1]]$values
  # the emitter draws at the native centres: those of the pre-transformed
  # data, an edge row below 0 included (x^2 would mirror it above 0)
  expect_lt(min(pre$y), 0)
  expect_equal(L$values$.y_native, pre$y)
  expect_equal(L$values$fill, pre$fill)
  expect_null(L$values$.x_native)
  # a reversed axis is drawn as a flipped identity: native is the data value
  r <- .build_panels(
    vplot(d) |> mark_hex(x = x, y = y, bins = 6) |> scale_x_reverse()
  )$panels[[1]]$resolved[[1]]
  expect_equal(r$values$.x_native, r$values$x)
  # untransformed, the hexes are mapped from the data as before
  u <- .resolve_layers(vplot(d) |> mark_hex(x = x, y = y, bins = 6))[[1]]
  expect_null(u$values$.y_native)
  expect_no_error(vellum::as_vellum_scene(
    vplot(d) |> mark_hex(x = x, y = y, bins = 6) |> scale_y_sqrt()
  ))
})

test_that("position_nudge() moves bin2d cells whole", {
  d <- data.frame(x = c(1, 2, 3, 4), y = c(1, 3, 2, 4))
  base <- .resolve_layers(
    vplot(d) |> mark_bin2d(x = x, y = y, bins = 3)
  )[[1]]$values
  nu <- .resolve_layers(
    vplot(d) |>
      mark_bin2d(
        x = x,
        y = y,
        bins = 3,
        position = position_nudge(x = 5, y = 1)
      )
  )[[1]]$values
  for (a in c("x", "xmin", "xmax")) {
    expect_equal(nu[[a]], base[[a]] + 5)
  }
  for (a in c("y", "ymin", "ymax")) {
    expect_equal(nu[[a]], base[[a]] + 1)
  }
  # drawn from the nudged edges, and trained on them
  b <- .build_panels(
    vplot(d) |>
      mark_bin2d(x = x, y = y, bins = 3, position = position_nudge(x = 5))
  )
  L <- b$panels[[1]]$resolved[[1]]
  t <- .tile_native(L, "x", b$scales$x$map, L$n)
  expect_equal(t$centre - t$size / 2, L$values$xmin)
  b0 <- .build_panels(vplot(d) |> mark_bin2d(x = x, y = y, bins = 3))
  expect_equal(b$scales$x$domain, b0$scales$x$domain + 5)
})

test_that("bin2d of a range too narrow to split gets one column", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(x = c(1e9, 1e9 + 1e-6, 1e9), y = 1:3)
  v <- .resolve_layers(vplot(d) |> mark_bin2d(x = x, y = y))[[1]]$values
  g <- b2_layer_data(d)
  # one column of cells, 0.1 wide (the y values split into rows)
  expect_length(unique(v$xmin), 1L)
  expect_equal(b2_vp(v), b2_gg(g))
})

# Box plots and point-intervals summarise in transformed space on a
# transformed value axis, as ggplot2's stat_boxplot() and ggdist do.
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

# The summary each box `p` draws is drawn from (`.box_cell_stats()`), in
# drawing order, as a data frame of ggplot2's `layer_data()` columns plus the
# outlier count.
box_summaries <- function(p) {
  seen <- list()
  box_cell_stats <- .box_cell_stats
  local_mocked_bindings(
    .box_cell_stats = function(...) {
      r <- box_cell_stats(...)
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

test_that("a box plot on a log y summarises the log values", {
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

test_that("a box plot on a sqrt or reversed y matches ggplot2", {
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

test_that("a horizontal box plot on a log or reversed x matches", {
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

test_that("dodged and weighted box plots summarise on the log axis", {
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

test_that("box plots in free-scale facets use each panel's axis", {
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

test_that("a box plot leaves out and counts the rows a log y drops", {
  z <- dist_lognormal()[1:40, ]
  z$x[1:3] <- 0
  p <- vplot(z) |> mark_boxplot(x = g, y = x) |> scale_y_log10()
  w <- collect_warnings(vellum::as_vellum_scene(p))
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

test_that("a halfeye on a log y summarises the log values", {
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

test_that("a box plot on a binned y summarises the bin centres", {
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

test_that(".summary_values() maps through the axis, binned too", {
  sc <- list(type = "binned", map = function(v) round(v))
  expect_identical(.summary_values(sc, c(2.4, 3.6)), c(2, 4))
  # a density estimates on the data values of a binned axis
  expect_identical(.native_values(sc, c(2.4, 3.6)), c(2.4, 3.6))
})

test_that("outlier labels agree with a log-axis box plot", {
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

# The smooth family computes in transformed space on a transformed position
# scale, as ggplot2's stats do: smooths, quantile lines, ellipses,
# hulls and 2-D densities read the transformed values, and their prediction
# grids, bands and vertices are mapped back to data units. ggplot2's
# layer_data() is in transformed units, so vellum's values are transformed by
# the axis before they are compared.

sts_data <- function() {
  set.seed(3)
  d <- data.frame(x = stats::rlnorm(200, 2, 1), g = rep(c("a", "b"), 100))
  d$y <- exp(0.5 * log(d$x) + stats::rnorm(200, 0, 0.3))
  d$w <- stats::runif(200, 0.5, 2)
  d
}

sts_vals <- function(p) .resolve_layers(p)[[1]]$values

# The stat output of a ggplot2 plot, by layer_data().
sts_gg <- function(p) suppressWarnings(ggplot2::layer_data(p))

# vellum's position column `col` in transformed units: `tr` maps data to
# transformed units ("log10", "sqrt", "reverse" or "identity"). A reversal
# swaps a range's ends, so ggplot2's `ymin` is vellum's `ymax`.
sts_col <- function(v, col, tr = "identity") {
  if (identical(tr, "reverse") && col %in% c("ymin", "ymax", "xmin", "xmax")) {
    col <- sub("min$", "MAX", col)
    col <- sub("max$", "min", col)
    col <- sub("MAX$", "max", col)
  }
  f <- switch(
    tr,
    log10 = log10,
    sqrt = sqrt,
    reverse = function(z) -z,
    identity = identity
  )
  f(as.numeric(v[[col]]))
}

# Expect vellum's values `v` to equal ggplot2's `g` on the columns `cols`,
# with `tx` / `ty` the x / y transforms.
expect_like_gg <- function(
  v,
  g,
  cols,
  tx = "identity",
  ty = "identity",
  tolerance = 1e-6
) {
  for (cl in cols) {
    tr <- if (startsWith(cl, "x")) tx else ty
    expect_equal(sts_col(v, cl, tr), g[[cl]], tolerance = tolerance)
  }
}

test_that("an lm smooth on a log y fits the logged values", {
  skip_if_not_installed("ggplot2")
  d <- sts_data()
  v <- sts_vals(
    vplot(d) |>
      mark_smooth(x = x, y = y, method = "lm", formula = y ~ x) |>
      scale_y_log10()
  )
  g <- sts_gg(
    ggplot2::ggplot(d, ggplot2::aes(x, y)) +
      ggplot2::geom_smooth(method = "lm", formula = y ~ x) +
      ggplot2::scale_y_log10()
  )
  expect_like_gg(v, g, c("x", "y", "ymin", "ymax"), ty = "log10")
  # the item's reproducer: the band stays positive (it reached -12 when the
  # fit ran on the raw values)
  expect_true(all(v$ymin > 0))
  # the fit is a straight line on the log axis
  expect_equal(diff(diff(log10(v$y))), rep(0, 78), tolerance = 1e-8)
})

test_that("smooths match ggplot2 on log, sqrt and reversed axes", {
  skip_if_not_installed("ggplot2")
  d <- sts_data()
  gg <- function(method, formula, ...) {
    Reduce(
      `+`,
      list(...),
      ggplot2::ggplot(d, ggplot2::aes(x, y)) +
        ggplot2::geom_smooth(method = method, formula = formula)
    )
  }
  cols <- c("x", "y", "ymin", "ymax")
  # lm on a log x and a log y
  expect_like_gg(
    sts_vals(
      vplot(d) |>
        mark_smooth(x = x, y = y, method = "lm", formula = y ~ x) |>
        scale_x_log10() |>
        scale_y_log10()
    ),
    sts_gg(gg("lm", y ~ x, ggplot2::scale_x_log10(), ggplot2::scale_y_log10())),
    cols,
    tx = "log10",
    ty = "log10"
  )
  # loess on a sqrt x
  expect_like_gg(
    sts_vals(
      vplot(d) |>
        mark_smooth(x = x, y = y, method = "loess", formula = y ~ x) |>
        scale_x_sqrt()
    ),
    sts_gg(gg("loess", y ~ x, ggplot2::scale_x_sqrt())),
    cols,
    tx = "sqrt"
  )
  # glm on a reversed y: the band's ends come back in order
  v <- sts_vals(
    vplot(d) |>
      mark_smooth(x = x, y = y, method = "glm", formula = y ~ x) |>
      scale_y_reverse()
  )
  expect_true(all(v$ymin <= v$y & v$y <= v$ymax))
  expect_like_gg(
    v,
    sts_gg(gg("glm", y ~ x, ggplot2::scale_y_reverse())),
    cols,
    ty = "reverse"
  )
  # lm on a reversed x: the same line as on the identity axis, the grid
  # mirrored
  r <- sts_vals(
    vplot(d) |>
      mark_smooth(x = x, y = y, method = "lm", formula = y ~ x) |>
      scale_x_reverse()
  )
  expect_like_gg(
    r,
    sts_gg(gg("lm", y ~ x, ggplot2::scale_x_reverse())),
    cols,
    tx = "reverse"
  )
})

test_that("a weighted, grouped smooth fits each group on the axes", {
  skip_if_not_installed("ggplot2")
  d <- sts_data()
  v <- sts_vals(
    vplot(d) |>
      mark_smooth(
        x = x,
        y = y,
        weight = w,
        color = g,
        method = "lm",
        formula = y ~ x
      ) |>
      scale_x_log10() |>
      scale_y_log10()
  )
  g <- sts_gg(
    ggplot2::ggplot(d, ggplot2::aes(x, y, weight = w, colour = g)) +
      ggplot2::geom_smooth(method = "lm", formula = y ~ x) +
      ggplot2::scale_x_log10() +
      ggplot2::scale_y_log10()
  )
  expect_like_gg(v, g, c("x", "y", "ymin", "ymax"), "log10", "log10")
})

test_that("a smooth on free facet scales fits each panel on its axis", {
  skip_if_not_installed("ggplot2")
  d <- sts_data()
  d$y[d$g == "b"] <- d$y[d$g == "b"] * 100
  b <- .build_panels(
    vplot(d) |>
      mark_smooth(x = x, y = y, method = "lm", formula = y ~ x) |>
      scale_y_log10() |>
      facet_wrap(~g, scales = "free")
  )
  g <- sts_gg(
    ggplot2::ggplot(d, ggplot2::aes(x, y)) +
      ggplot2::geom_smooth(method = "lm", formula = y ~ x) +
      ggplot2::scale_y_log10() +
      ggplot2::facet_wrap(~g, scales = "free")
  )
  for (i in 1:2) {
    v <- b$panels[[i]]$resolved[[1]]$values
    gi <- g[g$PANEL == i, ]
    expect_like_gg(v, gi, c("x", "y", "ymin", "ymax"), ty = "log10")
  }
})

test_that("quantile lines match ggplot2 on transformed axes", {
  skip_if_not_installed("ggplot2")
  skip_if_not_installed("quantreg")
  d <- sts_data()
  base <- ggplot2::ggplot(d, ggplot2::aes(x, y)) +
    ggplot2::geom_quantile(formula = y ~ x)
  expect_like_gg(
    sts_vals(vplot(d) |> mark_quantile(x = x, y = y) |> scale_y_log10()),
    sts_gg(base + ggplot2::scale_y_log10()),
    c("x", "y"),
    ty = "log10"
  )
  expect_like_gg(
    sts_vals(vplot(d) |> mark_quantile(x = x, y = y) |> scale_x_sqrt()),
    sts_gg(base + ggplot2::scale_x_sqrt()),
    c("x", "y"),
    tx = "sqrt"
  )
  # on a reversed y the fit runs on the negated values: ggplot2's 0.25 line
  # is the data's upper quartile
  v <- sts_vals(vplot(d) |> mark_quantile(x = x, y = y) |> scale_y_reverse())
  g <- sts_gg(base + ggplot2::scale_y_reverse())
  expect_like_gg(v, g, c("x", "y"), ty = "reverse")
  q25 <- v$y[seq_len(100)]
  expect_gt(mean(d$y > stats::approx(v$x[1:100], q25, d$x, rule = 2)$y), 0.2)
  expect_lt(mean(d$y > stats::approx(v$x[1:100], q25, d$x, rule = 2)$y), 0.3)
})

test_that("ellipses match ggplot2 on transformed axes", {
  skip_if_not_installed("ggplot2")
  d <- sts_data()
  base <- ggplot2::ggplot(d, ggplot2::aes(x, y, colour = g)) +
    ggplot2::stat_ellipse()
  expect_like_gg(
    sts_vals(
      vplot(d) |>
        mark_ellipse(x = x, y = y, color = g) |>
        scale_x_log10() |>
        scale_y_log10()
    ),
    sts_gg(base + ggplot2::scale_x_log10() + ggplot2::scale_y_log10()),
    c("x", "y"),
    "log10",
    "log10"
  )
  expect_like_gg(
    sts_vals(
      vplot(d) |> mark_ellipse(x = x, y = y, color = g) |> scale_x_reverse()
    ),
    sts_gg(base + ggplot2::scale_x_reverse()),
    c("x", "y"),
    tx = "reverse"
  )
  # on a sqrt axis the ellipse matches where it stays on the axis, and a
  # vertex below the axis origin is held at 0 (ggplot2 draws it past 0)
  v <- sts_vals(
    vplot(d) |> mark_ellipse(x = x, y = y, color = g) |> scale_x_sqrt()
  )
  g <- sts_gg(base + ggplot2::scale_x_sqrt())
  expect_true(any(g$x < 0))
  expect_equal(sqrt(v$x), pmax(g$x, 0), tolerance = 1e-6)
  expect_equal(v$y, g$y, tolerance = 1e-6)
})

test_that("a hull is the convex hull of the transformed points", {
  d <- data.frame(x = c(1, 10, 100, 1000, 10, 100), y = c(1, 1, 1, 1, 5, 4))
  v <- sts_vals(vplot(d) |> mark_hull(x = x, y = y) |> scale_x_log10())
  # (100, 4) lies above the log-axis chord from (10, 5) to (1000, 1), so it
  # is a vertex there; in data units it falls inside the hull
  expect_true(any(v$x == 100 & v$y == 4))
  u <- sts_vals(vplot(d) |> mark_hull(x = x, y = y))
  expect_false(any(u$x == 100 & u$y == 4))
  h <- rev(grDevices::chull(log10(d$x), d$y))
  expect_equal(v$x, d$x[h])
  expect_equal(v$y, d$y[h])
  # an expanded hull grows by the same margin on the log axis as drawn
  e <- sts_vals(
    vplot(d) |> mark_hull(x = x, y = y, expand = 0.1) |> scale_x_log10()
  )
  expect_equal(range(log10(e$x)), c(-0.3, 3.3), tolerance = 1e-3)
})

test_that("2-D density contours match ggplot2 on transformed axes", {
  skip_if_not_installed("ggplot2")
  skip_if_not_installed("MASS")
  d <- sts_data()
  # the stat's raw output, with its `level`s
  sdf <- function(p) {
    L <- .resolve_layer(p@layers[[1]], d, NULL)
    out <- NULL
    local_mocked_bindings(
      .stat_trans_out = function(sdf, applied, stat) {
        out <<- sdf
        sdf
      }
    )
    .apply_stat(L, trans = .stat_trans(p))
    out
  }
  cases <- list(
    list(
      vplot(d) |>
        mark_density_2d(x = x, y = y) |>
        scale_x_log10() |>
        scale_y_log10(),
      ggplot2::ggplot(d, ggplot2::aes(x, y)) +
        ggplot2::geom_density_2d() +
        ggplot2::scale_x_log10() +
        ggplot2::scale_y_log10()
    ),
    list(
      vplot(d) |> mark_density_2d(x = x, y = y) |> scale_y_reverse(),
      ggplot2::ggplot(d, ggplot2::aes(x, y)) +
        ggplot2::geom_density_2d() +
        ggplot2::scale_y_reverse()
    )
  )
  for (cs in cases) {
    s <- sdf(cs[[1]])
    g <- sts_gg(cs[[2]])
    expect_equal(sort(unique(s$level)), sort(unique(g$level)))
    for (lv in unique(g$level)) {
      a <- g[g$level == lv, ]
      b <- s[abs(s$level - lv) < 1e-9, ]
      expect_equal(nrow(b), nrow(a))
      expect_equal(range(b$x), range(a$x), tolerance = 1e-6)
      expect_equal(range(b$y), range(a$y), tolerance = 1e-6)
    }
  }
  # the vertices come back in data units
  v <- sts_vals(cases[[1]][[1]])
  g <- sts_gg(cases[[1]][[2]])
  expect_equal(range(log10(v$x)), range(g$x), tolerance = 1e-6)
  expect_equal(range(log10(v$y)), range(g$y), tolerance = 1e-6)
  # filled bands draw on a log axis
  expect_no_error(vellum::as_vellum_scene(
    vplot(d) |>
      mark_density_2d_filled(x = x, y = y) |>
      scale_x_log10() |>
      scale_y_log10()
  ))
})

test_that("a z surface is contoured on the transformed grid", {
  grid <- expand.grid(x = 10^(0:4), y = 1:5)
  grid$z <- log10(grid$x) + grid$y
  v <- sts_vals(
    vplot(grid) |>
      mark_contour(x = x, y = y, z = z, breaks = 3.5) |>
      scale_x_log10()
  )
  # z = log10(x) + y is linear on the log axis: the 3.5 contour is the
  # straight line log10(x) = 3.5 - y there
  expect_equal(log10(v$x), 3.5 - v$y, tolerance = 1e-9)
})

test_that("smooth-family rows a transform cannot map are counted once", {
  skip_if_not_installed("quantreg")
  skip_if_not_installed("MASS")
  set.seed(1)
  d <- data.frame(x = c(0, 0, 0, stats::rlnorm(30)), y = stats::rlnorm(33))
  cases <- list(
    vplot(d) |>
      mark_smooth(x = x, y = y, method = "lm", formula = y ~ x) |>
      scale_x_log10(),
    vplot(d) |> mark_quantile(x = x, y = y) |> scale_x_log10(),
    vplot(d) |> mark_ellipse(x = x, y = y) |> scale_x_log10(),
    vplot(d) |> mark_hull(x = x, y = y) |> scale_x_log10(),
    vplot(d) |> mark_density_2d(x = x, y = y) |> scale_x_log10()
  )
  for (p in cases) {
    w <- collect_warnings(vellum::as_vellum_scene(p))
    expect_length(w, 1L)
    expect_match(w, "Removed 3 rows containing non-finite values")
    r <- suppressWarnings(.resolve_layers(p))[[1]]
    expect_identical(r$stat_dropped, 1:3)
    rep <- spec_diagnose(p)$report
    expect_equal(rep$transform, 3L)
    expect_equal(rep$dropped, 3L)
  }
})

test_that(".stat_trans_inverse() never gives a non-finite value", {
  sq <- .TRANSFORMS$sqrt
  expect_equal(.stat_trans_clamp(c(-1, 0, 2, NA), sq), c(0, 0, 2, NA))
  expect_equal(.stat_trans_inverse(c(-0.5, 2), sq), c(0, 4))
  # no domain: only inverted
  expect_equal(.stat_trans_clamp(c(-5, 5), .TRANSFORMS$log10), c(-5, 5))
  expect_equal(.stat_trans_clamp(c(-5, 5), .STAT_REVERSE), c(-5, 5))
  p <- vplot(mtcars) |> mark_point(x = hp, y = mpg)
  tx <- function(tr) .stat_trans(p |> scale_x_continuous(transform = tr))$x
  # a scales transform brings its own domain
  expect_equal(.stat_trans_clamp(-1, tx(scales::transform_sqrt())), 0)
  # the reciprocal's domain has no interval image: left alone
  rc <- tx(scales::transform_reciprocal())
  expect_equal(.stat_trans_inverse(c(-2, 0.5), rc), c(-0.5, 2))
  # exp's image starts at 0 from an infinite domain end: below it, missing
  ex <- tx(scales::transform_exp())
  expect_equal(.stat_trans_inverse(c(-1, 1), ex), c(NA, 0))
})

test_that("stats on a reciprocal axis stay finite and match ggplot2", {
  skip_if_not_installed("ggplot2")
  d <- sts_data()
  rec <- scales::transform_reciprocal()
  v <- sts_vals(
    vplot(d) |> mark_density(x = x) |> scale_x_continuous(transform = rec)
  )
  g <- sts_gg(
    ggplot2::ggplot(d, ggplot2::aes(x)) +
      ggplot2::geom_density() +
      ggplot2::scale_x_continuous(transform = "reciprocal")
  )
  expect_true(all(is.finite(v$x)))
  expect_equal(1 / v$x, g$x, tolerance = 1e-6)
  v <- sts_vals(
    vplot(d) |>
      mark_smooth(x = x, y = y, method = "lm", formula = y ~ x) |>
      scale_y_continuous(transform = rec)
  )
  g <- sts_gg(
    ggplot2::ggplot(d, ggplot2::aes(x, y)) +
      ggplot2::geom_smooth(method = "lm", formula = y ~ x) +
      ggplot2::scale_y_continuous(transform = "reciprocal")
  )
  expect_true(all(is.finite(c(v$y, v$ymin, v$ymax))))
  expect_equal(1 / v$y, g$y, tolerance = 1e-6)
  s <- sts_vals(
    vplot(d) |>
      mark_summary(x = g, y = y, fun.data = "mean_se") |>
      scale_y_continuous(transform = rec)
  )
  gs <- sts_gg(
    ggplot2::ggplot(d, ggplot2::aes(g, y)) +
      ggplot2::stat_summary(fun.data = ggplot2::mean_se) +
      ggplot2::scale_y_continuous(transform = "reciprocal")
  )
  expect_true(all(is.finite(c(s$y, s$ymin, s$ymax))))
  expect_equal(1 / s$y, gs$y, tolerance = 1e-6)
})

test_that("a band beyond exp()'s image is left out, not infinite", {
  set.seed(3)
  e <- data.frame(x = 1:20, y = log(1:20) + stats::rnorm(20, 0, 0.2))
  p <- vplot(e) |>
    mark_smooth(x = x, y = y, method = "lm", formula = y ~ x) |>
    scale_y_continuous(transform = scales::transform_exp())
  v <- sts_vals(p)
  expect_false(any(is.infinite(c(v$y, v$ymin, v$ymax))))
  # the band's low end dips below 0 in exp units at the left: missing there
  expect_true(all(is.na(v$ymin[1:4])))
  expect_true(all(is.finite(v$ymin[-(1:4)])))
  expect_true(all(is.finite(v$y)))
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that("a sqrt axis holds band ends at the origin", {
  skip_if_not_installed("ggplot2")
  s <- data.frame(x = 1:30, y = c(rep(0, 10), (1:20)^1.5 / 5))
  v <- sts_vals(
    vplot(s) |>
      mark_smooth(x = x, y = y, method = "loess", formula = y ~ x) |>
      scale_y_sqrt()
  )
  g <- sts_gg(
    ggplot2::ggplot(s, ggplot2::aes(x, y)) +
      ggplot2::geom_smooth(method = "loess", formula = y ~ x) +
      ggplot2::scale_y_sqrt()
  )
  expect_equal(sqrt(v$ymin), pmax(g$ymin, 0), tolerance = 1e-6)
  expect_equal(sqrt(v$y), pmax(g$y, 0), tolerance = 1e-6)
  # a histogram bin straddling the origin starts at 0 (it folded to 0.25)
  h <- sts_vals(
    vplot(data.frame(x = c(0, 0, 1, 4, 9, 16, 25))) |>
      mark_histogram(x = x, binwidth = 1, center = 0) |>
      scale_x_sqrt()
  )
  expect_equal(h$xmin[1:2], c(0, 0.25))
})

test_that("a data-regular z surface is contoured right on a log or sqrt axis", {
  gr <- expand.grid(
    x = seq(1, 100, length.out = 30),
    y = seq(1, 10, length.out = 20)
  )
  gr$z <- (gr$x - 50)^2 / 400 + (gr$y - 5)^2
  zf <- function(v) (v$x - 50)^2 / 400 + (v$y - 5)^2
  # the vertices lie on the level, to the grid's linear interpolation
  # (ggplot2: 3.944 to 4.020)
  for (p in list(
    vplot(gr) |>
      mark_contour(x = x, y = y, z = z, breaks = 4) |>
      scale_x_log10(),
    vplot(gr) |>
      mark_contour(x = x, y = y, z = z, breaks = 4) |>
      scale_y_sqrt(),
    vplot(gr) |>
      mark_contour_filled(x = x, y = y, z = z, breaks = c(0, 4, 8)) |>
      scale_x_log10()
  )) {
    v <- sts_vals(p)
    z <- zf(v)
    # a filled band's ring also runs along the grid's edge (padded a hair
    # outside it): its vertices inside the grid lie on a level
    inner <- v$x > 1.01 & v$x < 99 & v$y > 1.01 & v$y < 9.99
    lv <- if (is.null(v$fill)) 4 else c(4, 8)
    dist <- vapply(z[inner], function(zz) min(abs(zz - lv)), numeric(1))
    expect_true(all(dist < 0.15))
    expect_true(all(v$x > 0.99 & v$x < 100.01))
    if (!is.null(v$fill)) {
      expect_equal(range(v$x), c(1, 100), tolerance = 1e-5)
    }
  }
})

test_that("a stat over times of day or dates keeps them, so the axis labels as ggplot2's", {
  set.seed(1)
  d <- data.frame(
    t = .new_hms(stats::runif(100, 0, 86400)),
    day = as.Date("2020-01-01") + sample(0:99, 100, TRUE),
    at = as.POSIXct("2020-01-01", tz = "UTC") + stats::runif(100, 0, 864000),
    v = stats::rnorm(100),
    g = rep(c("a", "b"), 50)
  )
  # the stat's position columns come back as hms, on either axis
  h <- st_vals(vplot(d) |> mark_histogram(x = t, bins = 10))
  for (nm in c("x", "xmin", "xmax")) {
    expect_s3_class(h[[nm]], "hms")
  }
  expect_false(inherits(h$y, "hms"))
  expect_s3_class(st_vals(vplot(d) |> mark_histogram(y = t))$y, "hms")
  expect_s3_class(st_vals(vplot(d) |> mark_density(x = t))$x, "hms")
  b <- st_vals(vplot(d) |> mark_bin2d(x = t, y = v))
  expect_s3_class(b$x, "hms")
  expect_false(inherits(b$y, "hms"))
  expect_s3_class(
    st_vals(vplot(d) |> mark_summary(x = g, y = t, fun.data = "mean_se"))$ymax,
    "hms"
  )
  # dates and date-times too, in their zone
  expect_s3_class(st_vals(vplot(d) |> mark_freqpoly(x = day))$x, "Date")
  a <- st_vals(vplot(d) |> mark_density(x = at))$x
  expect_s3_class(a, "POSIXct")
  expect_identical(attr(a, "tzone"), "UTC")
  # so the axis breaks and labels as clock times and dates
  lab <- function(p, a = "x") .build_panels(p)$scales[[a]]$labels
  expect_identical(
    lab(vplot(d) |> mark_histogram(x = t, bins = 10)),
    c("00:00:00", "10:00:00", "20:00:00")
  )
  expect_match(lab(vplot(d) |> mark_density(x = t)), "^\\d\\d:00:00$")
  expect_identical(
    lab(vplot(d) |> mark_histogram(x = day, bins = 10))[1:2],
    c("Jan", "Feb")
  )
})

test_that("mark_ecdf() leaves out the values a log axis cannot show, as ggplot2's stat_ecdf()", {
  d <- data.frame(x = c(0, -1, 1, 10, 100))
  p <- vplot(d) |> mark_ecdf(x = x) |> scale_x_log10()
  w <- collect_warnings(v <- drawn_values(p))
  expect_identical(removed_count(w), 2L)
  # the 0 and the -1 are not counted: the step starts at 1, at 1/3
  expect_equal(v$x, c(-Inf, 1, 10, 100, Inf))
  expect_equal(v$y, c(0, 1, 2, 3, 3) / 3)
  # a reversed axis accumulates from its largest value, as ggplot2 does on
  # the negated values
  v <- drawn_values(vplot(d) |> mark_ecdf(x = x) |> scale_x_reverse())
  expect_equal(v$x, c(Inf, 100, 10, 1, 0, -1, -Inf))
  expect_equal(v$y, c(0, 1:5, 5) / 5)
  skip_if_not_installed("ggplot2")
  g <- suppressWarnings(ggplot2::layer_data(
    ggplot2::ggplot(d, ggplot2::aes(x)) +
      ggplot2::stat_ecdf() +
      ggplot2::scale_x_log10()
  ))
  expect_equal(c(0, 1, 2, 3, 3) / 3, g$y)
})

test_that("mark_ecdf() of a single value pads its step to the ends a decreasing axis runs to", {
  neg <- scales::trans_new("neg", function(x) -x, function(x) -x)
  d <- data.frame(x = 5)
  # the padding rows name axis ends in data units: on a decreasing axis the
  # step starts at the data's Inf end, which the axis draws on the left
  for (sc in list(
    function(p) scale_x_continuous(p, transform = neg),
    function(p) scale_x_reverse(p)
  )) {
    v <- drawn_values(sc(vplot(d) |> mark_ecdf(x = x)))
    expect_equal(v$x, c(Inf, 5, -Inf))
    expect_equal(v$y, c(0, 1, 1))
  }
  # as with two or more values, where the range shows the direction
  v <- drawn_values(
    vplot(data.frame(x = c(5, 6))) |>
      mark_ecdf(x = x) |>
      scale_x_continuous(transform = neg)
  )
  expect_equal(v$x, c(Inf, 6, 5, -Inf))
  # a transform with no infinite end reads its direction around the value
  expect_true(.stat_trans_decreasing(scales::transform_reciprocal(), 0.2))
  expect_false(.stat_trans_decreasing(.TRANSFORMS$log10, 1))
  skip_if_not_installed("ggplot2")
  for (gsc in list(
    ggplot2::scale_x_continuous(transform = neg),
    ggplot2::scale_x_reverse()
  )) {
    g <- ggplot2::layer_data(
      ggplot2::ggplot(d, ggplot2::aes(x)) + ggplot2::stat_ecdf() + gsc
    )
    # ggplot2 keeps the padding in transformed units, where it is increasing
    expect_equal(g$x, neg$transform(c(Inf, 5, -Inf)))
    expect_equal(g$y, c(0, 1, 1))
  }
})
