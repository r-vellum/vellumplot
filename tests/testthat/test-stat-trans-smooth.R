# The smooth family computes in transformed space on a transformed position
# scale, as ggplot2's stats do (VP-223): smooths, quantile lines, ellipses,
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

test_that("an lm smooth on a log y fits the logged values (VP-223)", {
  skip_if_not_installed("ggplot2")
  d <- sts_data()
  v <- sts_vals(
    vplot(d) |> mark_smooth(x = x, y = y, method = "lm") |> scale_y_log10()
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

test_that("smooths match ggplot2 on log, sqrt and reversed axes (VP-223)", {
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
        mark_smooth(x = x, y = y, method = "lm") |>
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
      vplot(d) |> mark_smooth(x = x, y = y, method = "loess") |> scale_x_sqrt()
    ),
    sts_gg(gg("loess", y ~ x, ggplot2::scale_x_sqrt())),
    cols,
    tx = "sqrt"
  )
  # glm on a reversed y: the band's ends come back in order
  v <- sts_vals(
    vplot(d) |> mark_smooth(x = x, y = y, method = "glm") |> scale_y_reverse()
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
    vplot(d) |> mark_smooth(x = x, y = y, method = "lm") |> scale_x_reverse()
  )
  expect_like_gg(
    r,
    sts_gg(gg("lm", y ~ x, ggplot2::scale_x_reverse())),
    cols,
    tx = "reverse"
  )
})

test_that("a weighted, grouped smooth fits each group on the axes (VP-223)", {
  skip_if_not_installed("ggplot2")
  d <- sts_data()
  v <- sts_vals(
    vplot(d) |>
      mark_smooth(x = x, y = y, weight = w, color = g, method = "lm") |>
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

test_that("a smooth on free facet scales fits each panel on its axis (VP-223)", {
  skip_if_not_installed("ggplot2")
  d <- sts_data()
  d$y[d$g == "b"] <- d$y[d$g == "b"] * 100
  b <- .build_panels(
    vplot(d) |>
      mark_smooth(x = x, y = y, method = "lm") |>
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

test_that("quantile lines match ggplot2 on transformed axes (VP-223)", {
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

test_that("ellipses match ggplot2 on transformed axes (VP-223)", {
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

test_that("a hull is the convex hull of the transformed points (VP-223)", {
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

test_that("2-D density contours match ggplot2 on transformed axes (VP-223)", {
  skip_if_not_installed("ggplot2")
  skip_if_not_installed("MASS")
  d <- sts_data()
  # the stat's raw output, with its `level`s
  sdf <- function(p) {
    L <- .resolve_layer(p@layers[[1]], d)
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

test_that("a z surface is contoured on the transformed grid (VP-223)", {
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

test_that("smooth-family rows a transform cannot map are counted once (VP-223)", {
  skip_if_not_installed("quantreg")
  skip_if_not_installed("MASS")
  set.seed(1)
  d <- data.frame(x = c(0, 0, 0, stats::rlnorm(30)), y = stats::rlnorm(33))
  cases <- list(
    vplot(d) |> mark_smooth(x = x, y = y, method = "lm") |> scale_x_log10(),
    vplot(d) |> mark_quantile(x = x, y = y) |> scale_x_log10(),
    vplot(d) |> mark_ellipse(x = x, y = y) |> scale_x_log10(),
    vplot(d) |> mark_hull(x = x, y = y) |> scale_x_log10(),
    vplot(d) |> mark_density_2d(x = x, y = y) |> scale_x_log10()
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
    expect_identical(r$stat_dropped, 1:3)
    rep <- spec_diagnose(p)$report
    expect_equal(rep$transform, 3L)
    expect_equal(rep$dropped, 3L)
  }
})

test_that(".stat_trans_inverse() never gives a non-finite value (VP-223)", {
  sq <- .TRANSFORMS$sqrt
  expect_equal(.stat_trans_clamp(c(-1, 0, 2, NA), sq), c(0, 0, 2, NA))
  expect_equal(.stat_trans_inverse(c(-0.5, 2), sq), c(0, 4))
  # no domain: only inverted
  expect_equal(.stat_trans_clamp(c(-5, 5), .TRANSFORMS$log10), c(-5, 5))
  expect_equal(.stat_trans_clamp(c(-5, 5), .STAT_REVERSE), c(-5, 5))
  p <- vplot(mtcars) |> mark_point(x = hp, y = mpg)
  tx <- function(tr) .stat_trans(p |> scale_x_continuous(trans = tr))$x
  # a scales transform brings its own domain
  expect_equal(.stat_trans_clamp(-1, tx(scales::transform_sqrt())), 0)
  # the reciprocal's domain has no interval image: left alone
  rc <- tx(scales::transform_reciprocal())
  expect_equal(.stat_trans_inverse(c(-2, 0.5), rc), c(-0.5, 2))
  # exp's image starts at 0 from an infinite domain end: below it, missing
  ex <- tx(scales::transform_exp())
  expect_equal(.stat_trans_inverse(c(-1, 1), ex), c(NA, 0))
})

test_that("stats on a reciprocal axis stay finite and match ggplot2 (VP-223)", {
  skip_if_not_installed("ggplot2")
  d <- sts_data()
  rec <- scales::transform_reciprocal()
  v <- sts_vals(
    vplot(d) |> mark_density(x = x) |> scale_x_continuous(trans = rec)
  )
  g <- sts_gg(
    ggplot2::ggplot(d, ggplot2::aes(x)) +
      ggplot2::geom_density() +
      ggplot2::scale_x_continuous(trans = "reciprocal")
  )
  expect_true(all(is.finite(v$x)))
  expect_equal(1 / v$x, g$x, tolerance = 1e-6)
  v <- sts_vals(
    vplot(d) |>
      mark_smooth(x = x, y = y, method = "lm") |>
      scale_y_continuous(trans = rec)
  )
  g <- sts_gg(
    ggplot2::ggplot(d, ggplot2::aes(x, y)) +
      ggplot2::geom_smooth(method = "lm", formula = y ~ x) +
      ggplot2::scale_y_continuous(trans = "reciprocal")
  )
  expect_true(all(is.finite(c(v$y, v$ymin, v$ymax))))
  expect_equal(1 / v$y, g$y, tolerance = 1e-6)
  s <- sts_vals(
    vplot(d) |>
      mark_summary(x = g, y = y, fun.data = "mean_se") |>
      scale_y_continuous(trans = rec)
  )
  gs <- sts_gg(
    ggplot2::ggplot(d, ggplot2::aes(g, y)) +
      ggplot2::stat_summary(fun.data = ggplot2::mean_se) +
      ggplot2::scale_y_continuous(trans = "reciprocal")
  )
  expect_true(all(is.finite(c(s$y, s$ymin, s$ymax))))
  expect_equal(1 / s$y, gs$y, tolerance = 1e-6)
})

test_that("a band beyond exp()'s image is left out, not infinite (VP-223)", {
  set.seed(3)
  e <- data.frame(x = 1:20, y = log(1:20) + stats::rnorm(20, 0, 0.2))
  p <- vplot(e) |>
    mark_smooth(x = x, y = y, method = "lm") |>
    scale_y_continuous(trans = scales::transform_exp())
  v <- sts_vals(p)
  expect_false(any(is.infinite(c(v$y, v$ymin, v$ymax))))
  # the band's low end dips below 0 in exp units at the left: missing there
  expect_true(all(is.na(v$ymin[1:4])))
  expect_true(all(is.finite(v$ymin[-(1:4)])))
  expect_true(all(is.finite(v$y)))
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that("a sqrt axis holds band ends at the origin (VP-223)", {
  skip_if_not_installed("ggplot2")
  s <- data.frame(x = 1:30, y = c(rep(0, 10), (1:20)^1.5 / 5))
  v <- sts_vals(
    vplot(s) |> mark_smooth(x = x, y = y, method = "loess") |> scale_y_sqrt()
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

test_that("a data-regular z surface is contoured right on a log or sqrt axis (VP-223)", {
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
