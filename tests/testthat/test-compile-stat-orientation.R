# Horizontal bars, with the orientation inferred from a discrete y as in
# ggplot2. The drawn bars are compared with ggplot2's in data units.

# The drawn bars of panel 1 as data-unit rectangles (xmin, xmax, ymin, ymax),
# sorted, with the panel's x and y ranges.
.hbar_rects <- function(p) {
  m <- vellum::vl_scene_model(vellum::as_vellum_scene(p))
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

test_that("a discrete y draws horizontal bars like ggplot2", {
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
  # a histogram stays vertical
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
    el <- vellum::vl_scene_model(vellum::as_vellum_scene(p))$elements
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
  # (the key boxes behind the glyphs left out)
  p <- vplot(.hmt) |>
    mark_bar(y = cyl, fill = gear, tooltip = gear) |>
    theme(legend.key = element_blank())
  el <- vellum::vl_scene_model(vellum::as_vellum_scene(p))$elements
  # one legend key per gear level, first on top
  keys <- el[el$panel == "legend" & el$mark == "rect", ]
  keys <- keys[keys$w < 50, ]
  expect_identical(nrow(keys), 3L)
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

# Horizontal histograms and frequency polygons, counts as text, and labels
# and points stacked or dodged along horizontal bars. The
# reference values come from ggplot2::layer_data() on the same data
# (ggplot2 4.0.3); on a transformed axis ggplot2 reports transformed units.

hb_layer <- function(p, i = 1L) suppressWarnings(.resolve_layers(p))[[i]]
hb_vals <- function(p, i = 1L) hb_layer(p, i)$values

hb_d <- function() {
  data.frame(
    g = rep(c("a", "b", "c"), each = 2),
    h = rep(c("p", "q"), 3),
    v = c(1, 2, 3, 4, 2, 5)
  )
}

test_that("a histogram or frequency polygon of y bins along y", {
  orient <- function(p) .bar_orient(hb_layer(p))
  expect_identical(orient(vplot(mtcars) |> mark_histogram(y = hp)), "y")
  expect_identical(orient(vplot(mtcars) |> mark_freqpoly(y = hp)), "y")
  expect_identical(orient(vplot(mtcars) |> mark_histogram(x = hp)), "x")
  expect_identical(
    orient(vplot(mtcars) |> mark_histogram(y = hp, orientation = "y")),
    "y"
  )
  # an inferred orientation leaves the spec as it was
  expect_null(
    (vplot(mtcars) |> mark_histogram(y = hp))@layers[[
      1
    ]]@stat_params$orientation
  )
  # an orientation naming the unmapped axis has nothing to bin
  expect_error(
    hb_layer(vplot(mtcars) |> mark_histogram(x = hp, orientation = "y")),
    "orientation = \"y\".*needs .*y.*only .*x"
  )
  expect_error(
    hb_layer(vplot(mtcars) |> mark_freqpoly(y = hp, orientation = "x")),
    "mark_freqpoly"
  )
  expect_error(mark_histogram(vplot(mtcars), y = hp, orientation = "z"))
})

test_that("horizontal histograms bin as ggplot2 on transformed y", {
  base <- vplot(mtcars) |> mark_histogram(y = hp, bins = 6)
  h <- hb_vals(base)
  expect_equal(h$x, c(5, 12, 8, 5, 1, 1))
  expect_equal(h$ymin, c(23.7, 80.3, 136.9, 193.5, 250.1, 306.7))
  expect_equal(h$ymax, c(80.3, 136.9, 193.5, 250.1, 306.7, 363.3))
  expect_equal(h$xmin, rep(0, 6))
  # log10: equal bins on the log axis
  l <- hb_vals(base |> scale_y_log10())
  expect_equal(l$x, c(2, 3, 12, 8, 6, 1))
  expect_equal(
    log10(l$ymin),
    c(1.635099, 1.796907, 1.958716, 2.120524, 2.282332, 2.444141),
    tolerance = 1e-6
  )
  expect_equal(log10(l$ymax[6]), 2.605949, tolerance = 1e-6)
  # the bin width stays in transformed units
  expect_equal(l$width, rep(0.1618083, 6), tolerance = 1e-6)
  s <- hb_vals(base |> scale_y_sqrt())
  expect_equal(s$x, c(5, 9, 5, 8, 4, 1))
  expect_equal(
    sqrt(s$ymin),
    c(6.101912, 8.320293, 10.53867, 12.75705, 14.97543, 17.19381),
    tolerance = 1e-6
  )
  # reversed: the same bins, mirrored, each range in order
  r <- hb_vals(base |> scale_y_reverse())
  expect_equal(sort(r$x), sort(c(1, 1, 5, 8, 12, 5)))
  expect_equal(sort(r$ymin), c(23.7, 80.3, 136.9, 193.5, 250.1, 306.7))
  expect_true(all(r$ymin < r$ymax))
  # a transformed count axis leaves the bins and counts alone
  for (sc in list(scale_x_sqrt, scale_x_reverse)) {
    t <- hb_vals(base |> sc())
    expect_equal(t$x, h$x)
    expect_equal(t$ymin, h$ymin)
  }
})

test_that("grouped horizontal histograms stack along x", {
  h <- hb_vals(
    vplot(mtcars) |>
      mark_histogram(y = hp, fill = factor(am), bins = 4) |>
      scale_y_log10()
  )
  key <- order(as.character(h$fill), h$ymin)
  expect_equal(h$xmin[key], c(4, 6, 1, 2, 0, 0, 0, 0))
  expect_equal(h$xmax[key], c(5, 12, 13, 2, 4, 6, 1, 2))
  expect_equal(
    log10(h$ymin[key]),
    rep(c(1.581163, 1.850844, 2.120524, 2.390205), 2),
    tolerance = 1e-6
  )
})

test_that("a horizontal frequency polygon runs through the bins in y order", {
  p <- vplot(mtcars) |> mark_freqpoly(y = hp, bins = 5) |> scale_y_log10()
  f <- hb_vals(p)
  expect_equal(f$x, c(0, 3, 6, 10, 12, 1, 0))
  expect_equal(
    log10(f$y),
    c(1.513743, 1.716003, 1.918264, 2.120524, 2.322784, 2.525045, 2.727305),
    tolerance = 1e-6
  )
  # drawn as one line in y order, not in count order: its vertices climb
  svg <- vellum::vl_scene_svg(as_vellum_scene(p))
  d <- regmatches(
    svg,
    regexpr('layer-1-line-g1"[^>]*><path d="[^"]+', svg)
  )
  xy <- scan(text = gsub("[ML]", " ", sub(".*d=\"", "", d)), quiet = TRUE)
  dev_y <- xy[c(FALSE, TRUE)]
  expect_length(dev_y, 7L)
  expect_true(all(diff(dev_y) < 0))
})

test_that("x = after_stat(density) draws horizontal densities", {
  h <- hb_vals(
    vplot(mtcars) |>
      mark_histogram(y = hp, x = after_stat(density), bins = 5) |>
      scale_y_log10()
  )
  expect_equal(
    h$x,
    c(0.4635115, 0.9270229, 1.545038, 1.854046, 0.1545038),
    tolerance = 1e-6
  )
})

test_that("a density of y is estimated along y and drawn from x = 0", {
  skip_if_not_installed("ggplot2")
  orient <- function(p) .bar_orient(hb_layer(p))
  expect_identical(orient(vplot(mtcars) |> mark_density(y = hp)), "y")
  expect_identical(orient(vplot(mtcars) |> mark_density(x = hp)), "x")
  expect_identical(
    orient(vplot(mtcars) |> mark_density(y = hp, orientation = "y")),
    "y"
  )
  # an inferred orientation leaves the spec as it was
  expect_null(
    (vplot(mtcars) |> mark_density(y = hp))@layers[[1]]@stat_params$orientation
  )
  expect_error(
    hb_layer(vplot(mtcars) |> mark_density(x = hp, orientation = "y")),
    "mark_density"
  )
  expect_error(mark_density(vplot(mtcars), y = hp, orientation = "z"))
  # the curve is ggplot2's, with the density on x
  h <- hb_vals(vplot(mtcars) |> mark_density(y = hp))
  g <- ggplot2::layer_data(
    ggplot2::ggplot(mtcars, ggplot2::aes(y = hp)) + ggplot2::geom_density()
  )
  expect_equal(as.numeric(h$y), g$y, tolerance = 1e-6)
  expect_equal(as.numeric(h$x), g$x, tolerance = 1e-6)
  # x starts at zero; stacked groups stack along x
  p <- vplot(mtcars) |> mark_density(y = hp)
  b <- .build_panels(p)
  expect_true(.needs_zero(b$panels[[1]]$resolved, "x"))
  expect_false(.needs_zero(b$panels[[1]]$resolved, "y"))
  s <- hb_vals(
    vplot(mtcars) |>
      mark_density(y = hp, fill = factor(am), position = "stack")
  )
  expect_true(all(s$xmin <= s$xmax))
  expect_gt(max(s$xmax), max(h$x))
  # and the drawn area spans x from 0, and y over the data's range
  m <- vellum::vl_scene_model(
    vellum::as_vellum_scene(
      vplot(mtcars) |> mark_density(y = hp, data_id = "d")
    )
  )
  pn <- m$panels[m$panels$name == "panel-1-1", ]
  poly <- m$elements[m$elements$mark == "polygon" & !is.na(m$elements$key), ]
  expect_identical(nrow(poly), 1L)
  fx <- function(v) {
    pn$xscale_lo +
      (v - pn$px0) / (pn$px1 - pn$px0) * (pn$xscale_hi - pn$xscale_lo)
  }
  fy <- function(v) {
    pn$yscale_lo +
      (pn$py1 - v) / (pn$py1 - pn$py0) * (pn$yscale_hi - pn$yscale_lo)
  }
  expect_equal(fx(poly$x0), 0, tolerance = 1e-6)
  expect_equal(fx(poly$x1), max(h$x), tolerance = 1e-3)
  expect_equal(fy(c(poly$y1, poly$y0)), range(mtcars$hp), tolerance = 1e-3)
})

test_that("horizontal histograms bin per panel on free facet scales", {
  b <- suppressWarnings(.build_panels(
    vplot(mtcars) |>
      mark_histogram(y = hp, bins = 4) |>
      facet_wrap(~am, scales = "free") |>
      scale_y_log10()
  ))
  p1 <- b$panels[[1]]$resolved[[1]]$values
  p2 <- b$panels[[2]]$resolved[[1]]$values
  expect_equal(p1$x, c(1, 6, 7, 5))
  expect_equal(p2$x, c(4, 6, 1, 2))
  expect_equal(
    log10(p1$ymin),
    c(1.692929, 1.891854, 2.090779, 2.289704),
    tolerance = 1e-6
  )
  expect_equal(
    log10(p2$ymin),
    c(1.581163, 1.850844, 2.120524, 2.390205),
    tolerance = 1e-6
  )
})

test_that("rows a log y cannot show are counted once", {
  d <- data.frame(y = c(0, 1, 10, 100, 1000, 0, 0, 2, 20, 200, NA, Inf))
  for (mk in c(mark_histogram, mark_freqpoly)) {
    p <- vplot(d) |> mk(y = y, bins = 4) |> scale_y_log10()
    w <- collect_warnings(as_vellum_scene(p))
    expect_length(w, 1L)
    expect_match(w, "Removed 5 rows")
    expect_identical(hb_layer(p)$stat_dropped, c(1L, 6L, 7L, 11L, 12L))
    rep <- spec_diagnose(p)$report
    expect_equal(rep$transform, 3L)
    expect_equal(rep$dropped, 5L)
  }
})

test_that("a horizontal histogram titles x 'count' and starts it at zero", {
  p <- vplot(mtcars) |> mark_histogram(y = hp, bins = 6)
  b <- suppressWarnings(.build_panels(p))
  t <- .plot_titles(p, b$panels[[1]]$resolved)
  expect_identical(t$title$x, "count")
  expect_identical(t$title$y, "hp")
  expect_true(.needs_zero(b$panels[[1]]$resolved, "x"))
  expect_false(.needs_zero(b$panels[[1]]$resolved, "y"))
  # from the spec alone too, and for a frequency polygon
  expect_true(.counts_on(p, "x"))
  expect_false(.counts_on(p, "y"))
  f <- vplot(mtcars) |> mark_freqpoly(y = hp)
  expect_true(.counts_on(f, "x"))
  expect_false(.counts_on(f, "y"))
  expect_true(.counts_on(vplot(mtcars) |> mark_histogram(x = hp), "y"))
})

test_that("a horizontal histogram under coord_polar() is a radial chart", {
  p <- vplot(mtcars) |> mark_histogram(y = hp, bins = 6) |> coord_polar()
  s <- as_vellum_scene(p)
  el <- vellum::vl_scene_model(s)$elements
  expect_true(any(!is.na(el$id) & startsWith(el$id, "layer-1")))
  expect_identical(sum(el$mark == "sector", na.rm = TRUE), 6L)
  # as ggplot2: the counts sweep theta (the x scale), the bins set the rings
  L <- hb_layer(p)
  expect_identical(.bar_orient(L), "y")
  expect_equal(range(L$values$x), c(1, 12))
})

test_that("text counts rows per category, in either orientation", {
  v <- hb_vals(
    vplot(mtcars) |>
      mark_text(x = factor(cyl), label = after_stat(count), stat = "count")
  )
  expect_equal(v$y, c(11, 7, 14))
  expect_equal(v$label, c(11, 7, 14))
  h <- hb_layer(
    vplot(mtcars) |>
      mark_text(y = factor(cyl), label = after_stat(count), stat = "count")
  )
  expect_identical(h$stat_params$orientation, "y")
  expect_equal(h$values$x, c(11, 7, 14))
  expect_identical(as.character(h$values$y), c("4", "6", "8"))
  # centred on each stacked segment of a horizontal count bar, as ggplot2
  s <- hb_vals(
    vplot(mtcars) |>
      mark_label(
        y = factor(cyl),
        group = factor(am),
        label = after_stat(count),
        stat = "count",
        position = position_stack(vjust = 0.5)
      )
  )
  key <- order(as.character(s$group), as.character(s$y))
  expect_equal(s$x[key], c(9.5, 5, 8, 4, 1.5, 1))
  expect_equal(s$label[key], c(3, 4, 12, 8, 3, 2))
  expect_error(mark_text(vplot(mtcars), x = cyl, stat = "bin"), "stat")
  # the count axis reads "count"
  expect_true(
    .counts_on(
      vplot(mtcars) |>
        mark_text(y = factor(cyl), label = after_stat(count), stat = "count"),
      "x"
    )
  )
})

test_that("text, labels and points stack along horizontal bars", {
  d <- hb_d()
  st <- function(mk, pos) {
    hb_vals(vplot(d) |> mk(y = g, x = v, label = v, group = h, position = pos))
  }
  w <- collect_warnings(top <- st(mark_text, "stack"))
  expect_length(w, 0L)
  expect_equal(top$x, c(3, 2, 7, 4, 7, 5))
  expect_identical(top$y, d$g)
  expect_equal(
    st(mark_label, position_stack(vjust = 0.5))$x,
    c(2.5, 1, 5.5, 2, 6, 2.5)
  )
  expect_equal(
    st(mark_text, position_fill(vjust = 0.5))$x,
    c(0.8333333, 0.3333333, 0.7857143, 0.2857143, 0.8571429, 0.3571429),
    tolerance = 1e-6
  )
  pt <- hb_vals(
    vplot(d) |> mark_point(y = g, x = v, group = h, position = "stack")
  )
  expect_equal(pt$x, c(3, 2, 7, 4, 7, 5))
  # on the ends of the stacked bars they annotate
  bars <- hb_vals(vplot(d) |> mark_bar(y = g, x = v, fill = h))
  expect_equal(bars$xmax, top$x)
  # vertical stacking is unchanged
  vt <- hb_vals(
    vplot(d) |>
      mark_text(x = g, y = v, label = v, group = h, position = "stack")
  )
  expect_equal(vt$y, c(3, 2, 7, 4, 7, 5))
  # a nudge still moves along its own axis
  nd <- hb_vals(
    vplot(d) |>
      mark_point(y = g, x = v, position = position_nudge(x = 1))
  )
  expect_equal(nd$x, d$v + 1)
})

test_that("text, labels and points dodge along horizontal bars", {
  d <- hb_d()[-6, ]
  for (mk in c(mark_text, mark_label)) {
    # text has no width of its own: dodge across a bar's
    for (pos in list(
      position_dodge(width = 0.9),
      position_dodge2(width = 0.9)
    )) {
      p <- vplot(d) |> mk(y = g, x = v, label = v, group = h, position = pos)
      b <- .build_panels(p)
      pn <- .position_native(b$panels[[1]]$resolved[[1]], b$scales)
      # ggplot2: position_dodge(0.9) along the discrete y
      expect_equal(pn$L$values$y, c(0.775, 1.225, 1.775, 2.225, 3))
      expect_equal(pn$L$values$x, d$v)
    }
  }
  # points: the same centres, read from the drawn scene against a reference
  # layer at the category centres
  p <- vplot(d) |>
    mark_point(
      y = g,
      x = v,
      group = h,
      position = position_dodge(width = 0.9)
    ) |>
    mark_point(y = g, x = 0, data = data.frame(g = c("a", "b", "c")))
  el <- vellum::vl_scene_model(as_vellum_scene(p))$elements
  el <- el[!is.na(el$id), ]
  # device y grows downwards: "a", the first category, is the lowest
  ref <- sort(unique(el$y[startsWith(el$id, "layer-2")]), decreasing = TRUE)
  pts <- el[startsWith(el$id, "layer-1"), ]
  step <- ref[1] - ref[2]
  got <- sort(round(1 + (ref[1] - pts$y) / step, 4))
  expect_equal(got, c(0.775, 1.225, 1.775, 2.225, 3))
  expect_identical(.dodge_axis(hb_layer(p)), "y")
  # dodged text over dodged horizontal bars lands on the bar centres
  bp <- vplot(d) |> mark_bar(y = g, x = v, fill = h, position = "dodge")
  bb <- .build_panels(bp)
  Lb <- bb$panels[[1]]$resolved[[1]]
  g <- .bar_geometry(
    Lb,
    bb$scales$y$map(Lb$values$y),
    bb$scales$y$band_width,
    Lb$n
  )
  expect_equal(g$x, c(0.775, 1.225, 1.775, 2.225, 3))
})

# Device positions of layer `i`'s elements in category units along y, from a
# reference point layer (`ref`) at the category centres a, b, c.
hb_y_units <- function(p, i, ref) {
  el <- vellum::vl_scene_model(as_vellum_scene(p))$elements
  el <- el[!is.na(el$id), ]
  # device y grows downwards: "a", the first category, is the lowest
  r <- sort(unique(el$y[startsWith(el$id, paste0("layer-", ref))]), TRUE)
  e <- el[startsWith(el$id, paste0("layer-", i)), ]
  list(el = e, y = 1 + (r[1] - e$y) / (r[1] - r[2]), step = r[1] - r[2])
}

test_that("horizontal cross-bars draw along x and dodge along y", {
  d <- hb_d()
  p <- vplot(d) |>
    mark_crossbar(
      y = g,
      x = v,
      xmin = v - 1,
      xmax = v + 1,
      group = h,
      position = "dodge"
    ) |>
    mark_point(y = g, x = 0, data = data.frame(g = c("a", "b", "c")))
  expect_identical(.dodge_axis(hb_layer(p)), "y")
  u <- hb_y_units(p, 1, 2)
  box <- u$el[u$el$mark == "rect", ]
  # ggplot2 geom_crossbar(orientation = "y", position_dodge(0.9)): boxes
  # centred at 0.775, 1.225, ... and 0.45 high, 2 wide
  expect_equal(
    sort(round(u$y[u$el$mark == "rect"], 4)),
    c(0.775, 1.225, 1.775, 2.225, 2.775, 3.225)
  )
  expect_equal(unique(round(box$h / u$step, 4)), 0.45)
  expect_true(all(box$w > box$h))
  # text dodged beside it lands on the same centres
  b <- .build_panels(
    vplot(d) |>
      mark_text(
        y = g,
        x = v,
        label = v,
        group = h,
        position = position_dodge(width = 0.9)
      )
  )
  pn <- .position_native(b$panels[[1]]$resolved[[1]], b$scales)
  expect_equal(pn$L$values$y, c(0.775, 1.225, 1.775, 2.225, 2.775, 3.225))
  # a vertical cross-bar still dodges along x
  v <- hb_layer(
    vplot(d) |>
      mark_crossbar(x = g, y = v, ymin = v - 1, ymax = v + 1, group = h)
  )
  expect_identical(.dodge_axis(v), "x")
})

test_that("jitterdodge follows a discrete y, as ggplot2", {
  d <- hb_d()
  p <- vplot(d) |>
    mark_point(
      y = g,
      x = v,
      color = h,
      position = position_jitterdodge(
        jitter.width = 0,
        jitter.height = 0,
        seed = 1
      )
    ) |>
    mark_point(y = g, x = 0, data = data.frame(g = c("a", "b", "c")))
  u <- hb_y_units(p, 1, 2)
  # ggplot2 layer_data(): dodged along y by 0.75, x untouched
  expect_equal(
    sort(round(u$y, 4)),
    c(0.8125, 1.1875, 1.8125, 2.1875, 2.8125, 3.1875)
  )
  # the default jitter runs along y too, never along the values
  q <- vplot(d) |>
    mark_point(
      y = g,
      x = v,
      color = h,
      position = position_jitterdodge(seed = 1)
    ) |>
    mark_point(y = g, x = 0, data = data.frame(g = c("a", "b", "c")))
  el <- vellum::vl_scene_model(as_vellum_scene(q))$elements
  el <- el[!is.na(el$id), ]
  xs <- el$x[startsWith(el$id, "layer-1")]
  # equal values share a device x (no horizontal jitter): five values, five xs
  expect_length(unique(round(xs, 4)), length(unique(d$v)))
})

test_that("horizontal histograms export to Vega-Lite and back", {
  enc <- function(p) suppressWarnings(spec_to_vegalite(p))$encoding
  e <- enc(vplot(mtcars) |> mark_histogram(y = mpg, bins = 6))
  expect_identical(e$y$field, "mpg")
  expect_true(is.list(e$y$bin))
  expect_identical(e$x, list(aggregate = "count"))
  # a frequency polygon bins in its transforms, counted on x
  f <- enc(vplot(mtcars) |> mark_freqpoly(y = mpg))
  expect_identical(f$y$field, "mpg")
  expect_identical(f$x$field, "count")
  # the vertical export is unchanged
  v <- enc(vplot(mtcars) |> mark_histogram(x = mpg))
  expect_true(is.list(v$x$bin))
  expect_identical(v$y, list(aggregate = "count"))
  # a density has no Vega-Lite aggregate: said, and the counts exported
  expect_warning(
    d <- spec_to_vegalite(
      vplot(mtcars) |> mark_histogram(y = mpg, x = after_stat(density))
    ),
    "after_stat\\(density\\)"
  )
  expect_true(is.list(d$encoding$y$bin))
  expect_identical(d$encoding$x, list(aggregate = "count"))
  # the round trip draws the same horizontal histogram
  r <- spec_from_vegalite(spec_to_vegalite(
    vplot(mtcars) |> mark_histogram(y = mpg)
  ))
  L <- hb_layer(r)
  expect_identical(.bar_orient(L), "y")
  expect_equal(sum(L$values$x), nrow(mtcars))
})

test_that("the spec schema takes orientation and a count text", {
  skip_if_not_installed("jsonvalidate")
  validator <- getExportedValue("jsonvalidate", "json_validator")
  v <- validator(spec_schema(as = "path"), engine = "ajv")
  p <- vplot(mtcars) |>
    mark_histogram(y = mpg, orientation = "y") |>
    mark_text(y = mpg, label = after_stat(count), stat = "count")
  expect_true(v(spec_to_json(p)))
  sch <- spec_schema(as = "list")
  sp <- sch$`$defs`$layer$properties$stat_params$properties
  expect_true("orientation" %in% names(sp))
  expect_match(sch$`$defs`$layer$properties$stat$description, "count")
})

test_that("a horizontal histogram on a sqrt y clamps like a vertical one", {
  d <- data.frame(v = c(0, 0, 1, 4, 9, 16, 25, 2, 3))
  vt <- hb_vals(vplot(d) |> mark_histogram(x = v, bins = 4) |> scale_x_sqrt())
  hz <- hb_vals(vplot(d) |> mark_histogram(y = v, bins = 4) |> scale_y_sqrt())
  expect_equal(hz$x, vt$y)
  expect_equal(hz$ymin, vt$xmin)
  expect_equal(hz$ymax, vt$xmax)
  expect_equal(hz$ymin[1], 0)
})

test_that("a summary stat along a discrete y summarises x per y, as ggplot2's stat_summary()", {
  d <- transform(mtcars, cyl = factor(cyl))
  m <- tapply(d$mpg, d$cyl, mean)
  se <- tapply(d$mpg, d$cyl, function(v) stats::sd(v) / sqrt(length(v)))
  # inferred from a discrete y with a continuous x
  v <- drawn_values(vplot(d) |> mark_summary(x = mpg, y = cyl))
  expect_equal(v$x, as.vector(m))
  expect_identical(as.character(v$y), levels(d$cyl))
  v <- drawn_values(
    vplot(d) |> mark_summary(x = mpg, y = cyl, fun.data = "mean_se")
  )
  expect_equal(v$xmin, as.vector(m - se))
  expect_equal(v$xmax, as.vector(m + se))
  expect_null(v$ymin)
  # through `stat =`, inferred or given as the mark's `orientation`
  v <- drawn_values(
    vplot(d) |> mark_errorbar(x = mpg, y = cyl, stat = "summary")
  )
  expect_equal(v$xmin, as.vector(m - se))
  v <- drawn_values(
    vplot(d) |>
      mark_point(x = mpg, y = cyl, stat = "summary", orientation = "y")
  )
  expect_equal(v$x, as.vector(m))
  # `orientation = "x"` keeps summarising y per x
  v <- drawn_values(
    vplot(d) |> mark_summary(x = mpg, y = cyl, orientation = "x")
  )
  expect_length(v$x, length(unique(d$mpg)))
  # a discrete x stays vertical
  v <- drawn_values(vplot(d) |> mark_summary(x = cyl, y = mpg))
  expect_equal(v$y, as.vector(m))
})

test_that("a horizontal summary exports to Vega-Lite as an aggregate of x", {
  d <- transform(mtcars, cyl = factor(cyl))
  v <- spec_to_vegalite(vplot(d) |> mark_summary(x = mpg, y = cyl))
  expect_identical(v$encoding$x$aggregate, "mean")
  expect_null(v$encoding$y$aggregate)
  v <- spec_to_vegalite(vplot(d) |> mark_summary(x = cyl, y = mpg))
  expect_identical(v$encoding$y$aggregate, "mean")
})

test_that("mark_ecdf() with only y mapped accumulates along y, as ggplot2's stat_ecdf()", {
  v <- drawn_values(vplot(mtcars) |> mark_ecdf(y = mpg))
  expect_equal(v$y, c(-Inf, sort(unique(mtcars$mpg)), Inf))
  expect_equal(v$x, c(0, stats::ecdf(mtcars$mpg)(sort(unique(mtcars$mpg))), 1))
  skip_if_not_installed("ggplot2")
  g <- ggplot2::layer_data(
    ggplot2::ggplot(mtcars, ggplot2::aes(y = mpg)) + ggplot2::stat_ecdf()
  )
  g <- g[order(g$y), ]
  expect_equal(v$y, g$y)
  expect_equal(v$x, g$x)
})

test_that("a step along y rises before it runs, as ggplot2's flipped geom_step()", {
  p <- vplot(data.frame(v = c(1, 2, 4))) |> mark_ecdf(y = v, pad = FALSE)
  svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(p))
  d <- regmatches(
    svg,
    regexpr('layer-1-step-g1"[^>]*><path d="[^"]*"', svg, perl = TRUE)
  )
  xy <- as.numeric(strsplit(trimws(gsub('.*d="|[ML]|"', " ", d)), " +")[[1]])
  x <- xy[c(TRUE, FALSE)]
  y <- xy[c(FALSE, TRUE)]
  # five vertices: up, across, up, across, ordered from the lowest value
  expect_length(x, 5L)
  expect_equal(diff(x) == 0, c(TRUE, FALSE, TRUE, FALSE))
  expect_equal(diff(y) == 0, c(FALSE, TRUE, FALSE, TRUE))
  expect_true(all(diff(y) <= 0))
  expect_true(all(diff(x) >= 0))
})

test_that("mark_ecdf(orientation = ) names the axis to accumulate along", {
  v <- drawn_values(vplot(mtcars) |> mark_ecdf(y = mpg, orientation = "y"))
  expect_equal(v$y, c(-Inf, sort(unique(mtcars$mpg)), Inf))
  expect_error(
    drawn_values(vplot(mtcars) |> mark_ecdf(x = mpg, orientation = "y")),
    "needs y, but only x is mapped"
  )
  expect_error(vplot(mtcars) |> mark_ecdf(x = mpg, orientation = "z"))
  # an inferred orientation is not written into the spec
  p <- vplot(mtcars) |> mark_ecdf(y = mpg)
  expect_null(p@layers[[1]]@stat_params$orientation)
})
