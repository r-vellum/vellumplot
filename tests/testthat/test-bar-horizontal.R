# Horizontal bars, with the orientation inferred from a discrete y as in
# ggplot2 (VP-207). The drawn bars are compared with ggplot2's in data units.

# The drawn bars of panel 1 as data-unit rectangles (xmin, xmax, ymin, ymax),
# sorted, with the panel's x and y ranges.
.hbar_rects <- function(p) {
  m <- vellum::scene_model(vellum::as_vellum_scene(p))
  pn <- m$panels[m$panels$name == "panel-1-1", ]
  el <- m$elements
  r <- el[el$mark == "rect" & el$panel == "panel-1-1", ]
  r <- r[-which.max(r$w * r$h), ] # the panel background
  fx <- function(v) {
    pn$xscale_lo +
      (v - pn$px0) / (pn$px1 - pn$px0) * (pn$xscale_hi - pn$xscale_lo)
  }
  fy <- function(v) {
    pn$yscale_lo +
      (pn$py1 - v) / (pn$py1 - pn$py0) * (pn$yscale_hi - pn$yscale_lo)
  }
  out <- round(
    data.frame(
      xmin = fx(r$x0),
      xmax = fx(r$x1),
      ymin = fy(r$y1),
      ymax = fy(r$y0)
    ),
    3
  )
  out <- out[do.call(order, out), ]
  rownames(out) <- NULL
  list(
    rects = out,
    x = c(pn$xscale_lo, pn$xscale_hi),
    y = c(pn$yscale_lo, pn$yscale_hi)
  )
}

# ggplot2's bars for the same plot, as `.hbar_rects()` gives them, with each
# bar's group (the fill level's rank).
.gg_rects <- function(g) {
  b <- ggplot2::ggplot_build(g)
  d <- b$data[[1]]
  out <- round(
    data.frame(
      xmin = d$xmin,
      xmax = d$xmax,
      ymin = d$ymin,
      ymax = d$ymax
    ),
    3
  )
  ord <- do.call(order, out)
  out <- out[ord, ]
  rownames(out) <- NULL
  list(
    rects = out,
    group = d$group[ord],
    x = b$layout$panel_params[[1]]$x.range
  )
}

.hmt <- local({
  m <- mtcars
  m$cyl <- factor(m$cyl)
  m$gear <- factor(m$gear)
  m
})
.hd2 <- data.frame(
  g = rep(c("a", "b", "c"), 2),
  h = rep(c("p", "q"), each = 3),
  v = c(3, 2, 5, 1, 4, -2)
)

test_that("a discrete y draws horizontal bars like ggplot2 (VP-207)", {
  skip_if_not_installed("ggplot2")
  gg <- ggplot2::ggplot
  ae <- ggplot2::aes
  cases <- list(
    count = list(
      vplot(.hmt) |> mark_bar(y = cyl),
      gg(.hmt, ae(y = cyl)) + ggplot2::geom_bar()
    ),
    count_stack = list(
      vplot(.hmt) |> mark_bar(y = cyl, fill = gear),
      gg(.hmt, ae(y = cyl, fill = gear)) + ggplot2::geom_bar()
    ),
    count_fill = list(
      vplot(.hmt) |> mark_bar(y = cyl, fill = gear, position = "fill"),
      gg(.hmt, ae(y = cyl, fill = gear)) +
        ggplot2::geom_bar(position = "fill")
    ),
    count_dodge = list(
      vplot(.hmt) |> mark_bar(y = cyl, fill = gear, position = "dodge"),
      gg(.hmt, ae(y = cyl, fill = gear)) +
        ggplot2::geom_bar(position = "dodge")
    ),
    count_dodge2 = list(
      vplot(.hmt) |> mark_bar(y = cyl, fill = gear, position = "dodge2"),
      gg(.hmt, ae(y = cyl, fill = gear)) +
        ggplot2::geom_bar(position = "dodge2")
    ),
    col_stack = list(
      vplot(.hd2) |> mark_bar(y = g, x = v, fill = h),
      gg(.hd2, ae(y = g, x = v, fill = h)) + ggplot2::geom_col()
    ),
    col_fill = list(
      vplot(.hd2[.hd2$v > 0, ]) |>
        mark_bar(y = g, x = v, fill = h, position = "fill"),
      gg(.hd2[.hd2$v > 0, ], ae(y = g, x = v, fill = h)) +
        ggplot2::geom_col(position = "fill")
    ),
    col_dodge = list(
      vplot(.hd2) |> mark_bar(y = g, x = v, fill = h, position = "dodge"),
      gg(.hd2, ae(y = g, x = v, fill = h)) +
        ggplot2::geom_col(position = "dodge")
    ),
    col_width = list(
      vplot(.hd2) |> mark_bar(y = g, x = v, width = 0.5, position = "identity"),
      gg(.hd2, ae(y = g, x = v)) +
        ggplot2::geom_col(width = 0.5, position = "identity")
    ),
    prop = list(
      vplot(.hmt) |> mark_bar(y = cyl, x = after_stat(prop), group = 1),
      gg(.hmt, ae(y = cyl, x = ggplot2::after_stat(prop), group = 1)) +
        ggplot2::geom_bar()
    )
  )
  for (nm in names(cases)) {
    v <- .hbar_rects(cases[[nm]][[1]])
    g <- .gg_rects(cases[[nm]][[2]])
    # bar ends, stacking and dodge order (the rects as a set)
    expect_equal(v$rects, g$rects, tolerance = 1e-3, info = nm)
    # the value axis: through zero, with ggplot2's expansion
    expect_equal(v$x, g$x, tolerance = 1e-3, info = nm)
  }
})

test_that("stacking and dodge order follow ggplot2's group order", {
  skip_if_not_installed("ggplot2")
  r <- function(p) .resolve_layers(p)[[1]]
  # stacked: the first fill level sits at the far end, as in ggplot2
  L <- r(vplot(.hd2) |> mark_bar(y = g, x = v, fill = h))
  gd <- ggplot2::layer_data(
    ggplot2::ggplot(.hd2, ggplot2::aes(y = g, x = v, fill = h)) +
      ggplot2::geom_col()
  )
  expect_equal(L$values$xmin, gd$xmin)
  expect_equal(L$values$xmax, gd$xmax)
  expect_null(L$values$ymin)
  # dodged: the first fill level is lowest on each category
  b <- .build_panels(
    vplot(.hd2) |> mark_bar(y = g, x = v, fill = h, position = "dodge")
  )
  Ld <- b$panels[[1]]$resolved[[1]]
  yp <- b$scales$y$map(Ld$values$y)
  g <- .bar_geometry(Ld, yp, b$scales$y$band_width, Ld$n)
  first <- Ld$values$fill == "p"
  expect_true(all(g$x[first] < g$x[!first]))
})

test_that("orientation is inferred as ggplot2 infers it", {
  orient <- function(p) .resolve_layers(p)[[1]]$stat_params$orientation
  d <- data.frame(g = c("a", "b"), v = 1:2, w = 3:4)
  expect_identical(orient(vplot(d) |> mark_bar(x = g, y = v)), "x")
  expect_identical(orient(vplot(d) |> mark_bar(x = g)), "x")
  expect_identical(orient(vplot(d) |> mark_bar(y = g, x = v)), "y")
  expect_identical(orient(vplot(d) |> mark_bar(y = g)), "y")
  # a y alone counts along y even when numeric (ggplot2's stat_count)
  expect_identical(orient(vplot(d) |> mark_bar(y = v)), "y")
  # two continuous positions stay vertical
  expect_identical(orient(vplot(d) |> mark_bar(x = v, y = w)), "x")
  # explicit orientation wins
  expect_identical(
    orient(vplot(d) |> mark_bar(x = v, y = w, orientation = "y")),
    "y"
  )
  # a histogram stays vertical (VP-226)
  expect_identical(
    .bar_orient(.resolve_layers(vplot(d) |> mark_histogram(x = v))[[1]]),
    "x"
  )
  expect_error(
    mark_bar(vplot(d), y = g, orientation = "z"),
    "orientation"
  )
  # nothing to count
  expect_error(
    vellum::as_vellum_scene(vplot(d) |> mark_bar(x = g, orientation = "y")),
    "no .*y.* to place"
  )
  # an explicit orientation keeps the spec field; an inferred one adds none
  expect_identical(
    (vplot(d) |> mark_bar(y = g))@layers[[1]]@stat_params,
    list()
  )
})

test_that("horizontal bars draw a numeric y as ggplot2 orientation = 'y'", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(y = 1:3, x = c(2, 5, 1))
  v <- .hbar_rects(vplot(d) |> mark_bar(x = x, y = y, orientation = "y"))
  g <- .gg_rects(
    ggplot2::ggplot(d, ggplot2::aes(x, y)) +
      ggplot2::geom_col(orientation = "y")
  )
  expect_equal(v$rects, g$rects, tolerance = 1e-3)
  expect_equal(v$x, g$x, tolerance = 1e-3)
  # the bars' edges widen the continuous y axis, as on x for vertical bars
  expect_equal(v$y, c(0.55, 3.45) + c(-1, 1) * 0.05 * 2.9)
})

test_that("a date x draws horizontal bars from zero", {
  skip_if_not_installed("ggplot2")
  dd <- data.frame(
    d = as.Date("2024-01-01") + c(0, 10, 25),
    g = c("a", "b", "c")
  )
  v <- .hbar_rects(vplot(dd) |> mark_bar(y = g, x = d))
  g <- .gg_rects(
    ggplot2::ggplot(dd, ggplot2::aes(y = g, x = d)) + ggplot2::geom_col()
  )
  expect_equal(v$rects, g$rects, tolerance = 1e-3)
  expect_equal(v$x, g$x, tolerance = 1e-3)
})

test_that("the count title and the zero baseline move to x", {
  b <- .build_panels(vplot(.hmt) |> mark_bar(y = cyl))
  expect_identical(b$titles$title$x, "count")
  expect_identical(b$titles$title$y, "cyl")
  expect_identical(min(b$scales$x$data_range), 0)
  # the spec-only titles (plot_alt() on a bare spec) agree
  t0 <- .plot_titles(vplot(.hmt) |> mark_bar(y = cyl))
  expect_identical(t0$title$x, "count")
  expect_identical(t0$title$y, "cyl")
  expect_match(plot_alt(vplot(.hmt) |> mark_bar(y = cyl)), "count")
  # bars of given lengths: no count title, x still through zero
  d <- data.frame(g = c("a", "b"), v = c(5, 7))
  b2 <- .build_panels(vplot(d) |> mark_bar(y = g, x = v))
  expect_identical(b2$titles$title$x, "v")
  expect_identical(b2$scales$x$data_range[1], 0)
  expect_false(isTRUE(b2$scales$y$include_zero))
  # free facet scales take the baseline on x too
  bf <- .build_panels(
    vplot(.hmt) |>
      mark_bar(y = cyl) |>
      facet_wrap(~am, scales = "free_x")
  )
  for (p in bf$panels) {
    expect_identical(p$x_sc$data_range[1], 0)
  }
})

test_that("vertical bars are unchanged by the orientation step", {
  p <- vplot(.hmt) |> mark_bar(x = cyl, fill = gear)
  b <- .build_panels(p)
  expect_identical(b$titles$title$y, "count")
  expect_identical(b$scales$y$data_range[1], 0)
  expect_true(isTRUE(b$scales$x$discrete))
})

test_that("coord_flip() of horizontal bars draws them vertical", {
  v <- .hbar_rects(vplot(.hmt) |> mark_bar(y = cyl) |> coord_flip())
  h <- .hbar_rects(vplot(.hmt) |> mark_bar(x = cyl))
  expect_equal(v$rects, h$rects)
})

test_that("horizontal bars under coord_polar() draw radial bars", {
  sectors <- function(p) {
    el <- vellum::scene_model(vellum::as_vellum_scene(p))$elements
    el[el$panel == "panel-1-1" & el$mark == "sector", ]
  }
  # theta = "y": the categories go round, the same rose as vertical bars
  # under theta = "x"
  h <- sectors(vplot(.hmt) |> mark_bar(y = cyl) |> coord_polar(theta = "y"))
  v <- sectors(vplot(.hmt) |> mark_bar(x = cyl) |> coord_polar())
  expect_equal(nrow(h), 3L)
  expect_equal(h[, c("x0", "y0", "x1", "y1")], v[, c("x0", "y0", "x1", "y1")])
  # theta = "x": each bar sweeps its count, in a ring per category (no
  # normalisation to a full circle, as in ggplot2)
  b <- .build_panels(vplot(.hmt) |> mark_bar(y = cyl) |> coord_polar())
  L <- b$panels[[1]]$resolved[[1]]
  expect_identical(.bar_orient(L), "y")
  r <- sectors(vplot(.hmt) |> mark_bar(y = cyl) |> coord_polar())
  expect_equal(nrow(r), 3L)
  # the longest bar (14 of 8-cylinder cars) is the outer ring and the widest
  expect_identical(which.max(r$w), unname(which.max(table(mtcars$cyl))))
})

test_that("coord_trans() checks the baseline on the bars' value axis", {
  d <- data.frame(g = c("a", "b"), v = c(5, 7))
  expect_error(
    vellum::as_vellum_scene(
      vplot(d) |> mark_bar(y = g, x = v) |> coord_trans(x = "log10")
    ),
    "nonlinear .*x.* axis"
  )
  expect_no_error(
    vellum::as_vellum_scene(
      vplot(d) |> mark_bar(y = g, x = v) |> coord_trans(y = "sqrt")
    )
  )
  expect_error(
    vellum::as_vellum_scene(
      vplot(d) |> mark_bar(x = g, y = v) |> coord_trans(y = "log10")
    ),
    "nonlinear .*y.* axis"
  )
})

test_that("legends and tooltips of horizontal bars", {
  p <- vplot(.hmt) |> mark_bar(y = cyl, fill = gear, tooltip = gear)
  el <- vellum::scene_model(vellum::as_vellum_scene(p))$elements
  # one legend key per gear level, first on top
  keys <- el[el$panel == "legend" & el$mark == "rect", ]
  keys <- keys[keys$w < 50, ]
  expect_true(all(diff(keys$y) > 0))
})

test_that("an explicit orientation on the wrong axis aborts, not zero bars", {
  d <- data.frame(g = c("a", "b", "c", "a"), v = c(-3, 2, -5, 4))
  scene <- function(p) vellum::as_vellum_scene(p)
  expect_error(
    scene(vplot(d) |> mark_bar(y = g, x = v, orientation = "x")),
    "orientation = \"y\""
  )
  expect_error(
    scene(vplot(d) |> mark_bar(x = g, y = v, orientation = "y")),
    "orientation = \"x\""
  )
  # the right orientation (or none) draws
  expect_no_error(scene(vplot(d) |> mark_bar(y = g, x = v, orientation = "y")))
  expect_no_error(scene(vplot(d) |> mark_bar(x = g, y = v, orientation = "x")))
})

test_that("after_stat() on horizontal bars sees x and y as drawn", {
  r <- function(p) .resolve_layers(p)[[1]]
  # x is the count, as in ggplot2
  L <- r(vplot(.hmt) |> mark_bar(y = cyl, alpha = after_stat(x / max(x))))
  n <- as.numeric(table(mtcars$cyl))
  expect_equal(L$values$alpha, n / max(n))
  L2 <- r(
    vplot(.hmt) |>
      mark_bar(y = cyl, fill = after_stat(paste0("x=", x, " y=", y)))
  )
  expect_identical(
    as.character(L2$values$fill),
    paste0("x=", n, " y=", levels(.hmt$cyl))
  )
  # an after_stat() on a position still lands on the axis it names
  L3 <- r(vplot(.hmt) |> mark_bar(y = cyl, x = after_stat(count / 2)))
  expect_equal(L3$values$x, n / 2)
})

test_that("an after_stat() tooltip on a horizontal count bar reads the count", {
  L <- .resolve_layers(
    vplot(.hmt) |>
      mark_bar(y = cyl, tooltip = after_stat(paste0("x=", x, " y=", y)))
  )[[1]]
  n <- as.numeric(table(mtcars$cyl))
  expect_identical(L$meta$tooltip, paste0("x=", n, " y=", levels(.hmt$cyl)))
  L2 <- .resolve_layers(
    vplot(.hmt) |> mark_bar(y = cyl, tooltip = after_stat(count))
  )[[1]]
  expect_equal(L2$meta$tooltip, n)
})

test_that("a weighted horizontal count bar uses its weight without a warning", {
  d <- data.frame(g = c("a", "a", "b"), w = c(2, 3, 4), v = 1:3)
  p <- vplot(d) |> mark_bar(y = g, weight = w)
  expect_no_warning(b <- .build_panels(p))
  expect_equal(b$panels[[1]]$resolved[[1]]$values$x, c(5, 4))
  # bars of given lengths still say the weight is unused, either way round
  expect_warning(
    vplot(d) |> mark_bar(y = g, x = v, weight = w),
    "ignores weight"
  )
  expect_warning(
    vplot(d) |> mark_bar(x = g, y = v, weight = w),
    "ignores weight"
  )
  # an explicit orientation counting along x is a count too
  expect_no_warning(
    vplot(d) |> mark_bar(y = g, weight = w, orientation = "y")
  )
})
