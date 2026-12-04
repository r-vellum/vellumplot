# 2-D bins on transformed position scales (VP-224): `mark_bin2d()` and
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

test_that("bin2d matches ggplot2 untransformed, at any bins (VP-304)", {
  skip_if_not_installed("ggplot2")
  ln <- b2_lognormal()
  for (bins in c(5, 12, 30)) {
    v <- suppressWarnings(.resolve_layers(
      vplot(ln) |> mark_bin2d(x = x, y = y, bins = bins)
    ))[[1]]$values
    expect_equal(b2_vp(v), b2_gg(b2_layer_data(ln, bins = bins)))
  }
  # mtcars at bins = 5, the case of the sprint 115 review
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

test_that("bin2d bins on log, sqrt and reversed axes as ggplot2 (VP-224)", {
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

test_that("grouped and weighted bin2d on a log axis match ggplot2 (VP-224)", {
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

test_that("bin2d in free facets bins each panel on its log axis (VP-224)", {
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

test_that("bin2d and hex leave out the rows a log axis cannot map (VP-224)", {
  d <- data.frame(
    x = c(0, -1, 1, 2, 5, 10, 20, 50, 100),
    y = c(1, 1, 0, 2, 3, 4, 5, 6, 7)
  )
  for (mk in list(mark_bin2d, mark_hex)) {
    p <- vplot(d) |>
      mk(x = x, y = y, bins = 4) |>
      scale_x_log10() |>
      scale_y_log10()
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

test_that("hex bins on the log axis: the lattice of the logged data (VP-224)", {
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

test_that("bin2d cells draw from their edges on a log axis (VP-224)", {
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

test_that("hex on a sqrt axis draws edge centres below 0 unmirrored (VP-224)", {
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

test_that("position_nudge() moves bin2d cells whole (VP-224)", {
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

test_that("bin2d of a range too narrow to split gets one column (VP-224)", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(x = c(1e9, 1e9 + 1e-6, 1e9), y = 1:3)
  v <- .resolve_layers(vplot(d) |> mark_bin2d(x = x, y = y))[[1]]$values
  g <- b2_layer_data(d)
  # one column of cells, 0.1 wide (the y values split into rows)
  expect_length(unique(v$xmin), 1L)
  expect_equal(b2_vp(v), b2_gg(g))
})
