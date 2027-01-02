# Statistical marks: boxplot / errorbar / linerange / summary.

eb <- data.frame(
  g = c("a", "b", "c"),
  m = c(2, 4, 3),
  lo = c(1, 3, 2.5),
  hi = c(3, 5, 3.5)
)

test_that("constructors set mark/stat", {
  expect_identical(
    (vplot(mtcars) |> mark_boxplot(x = factor(cyl), y = mpg))@layers[[1]]@mark,
    "boxplot"
  )
  expect_identical(
    (vplot(eb) |> mark_errorbar(x = g, ymin = lo, ymax = hi))@layers[[1]]@mark,
    "errorbar"
  )
  expect_identical(
    (vplot(eb) |> mark_linerange(x = g, ymin = lo, ymax = hi))@layers[[1]]@mark,
    "linerange"
  )
  sl <- (vplot(mtcars) |> mark_summary(x = factor(cyl), y = mpg))@layers[[1]]
  expect_identical(sl@mark, "point")
  expect_identical(sl@stat, "aggregate")
})

test_that("stat aggregate computes the per-group function", {
  r <- resolve1(vplot(mtcars) |> mark_summary(x = factor(cyl), y = mpg))
  expect_identical(r$n, 3L)
  expect_equal(
    sort(round(r$values$y, 2)),
    sort(round(tapply(mtcars$mpg, mtcars$cyl, mean), 2)),
    ignore_attr = TRUE
  )
  r2 <- resolve1(
    vplot(mtcars) |> mark_summary(x = factor(cyl), y = mpg, fun = median)
  )
  expect_equal(
    sort(r2$values$y),
    sort(as.numeric(tapply(mtcars$mpg, mtcars$cyl, median)))
  )
})

test_that("boxplot y axis covers the raw data (not forced to zero)", {
  sc <- train_scales(vplot(mtcars) |> mark_boxplot(x = factor(cyl), y = mpg))
  expect_gt(sc$y$domain[1], 0) # mpg minimum is ~10, so the axis need not include 0
})

test_that("box plots on a numeric category axis widen it to their boxes, as ggplot2's", {
  p <- vplot(mtcars) |> mark_boxplot(x = cyl, y = mpg)
  dom <- train_scales(p)$x$domain
  # boxes 0.75 of the 2-unit spacing wide: 3.25..8.75, plus 5% each side
  expect_equal(dom, c(3.25, 8.75) + c(-1, 1) * 0.05 * 5.5)
  # dodged boxes share that span, and a horizontal box plot widens y alike
  dodged <- vplot(mtcars) |> mark_boxplot(x = cyl, y = mpg, fill = factor(am))
  expect_equal(train_scales(dodged)$x$domain, dom)
  flat <- vplot(mtcars) |> mark_boxplot(x = mpg, y = cyl, orientation = "y")
  expect_equal(train_scales(flat)$y$domain, dom)
  skip_if_not_installed("ggplot2")
  g <- ggplot2::ggplot(mtcars, ggplot2::aes(cyl, mpg, group = cyl)) +
    ggplot2::geom_boxplot()
  gdom <- ggplot2::layer_scales(g)$x$dimension(ggplot2::expansion(mult = 0.05))
  expect_equal(dom, gdom)
})

test_that("mark_boxplot(width =) is in data units on a numeric category axis, as ggplot2's", {
  skip_if_not_installed("ggplot2")
  m <- transform(mtcars, am = factor(am))
  # cyl steps by 2: width = 0.3 is 0.3 wide, not 0.3 of the step
  p <- vplot(m) |> mark_boxplot(x = cyl, y = mpg, width = 0.3)
  r <- d2_x(d2_rects(p))
  expect_equal(r$xmax - r$xmin, rep(0.3, 3), tolerance = 1e-3)
  g <- ggplot2::ggplot(m, ggplot2::aes(cyl, mpg, group = cyl)) +
    ggplot2::geom_boxplot(width = 0.3)
  expect_equal(r, d2_x(d2_gg_rects(g)), tolerance = 1e-3)
  gdom <- ggplot2::layer_scales(g)$x$dimension(ggplot2::expansion(mult = 0.05))
  expect_equal(train_scales(p)$x$domain, gdom)
  # dodged boxes share the width, as ggplot2's dodge2
  dodged <- vplot(m) |> mark_boxplot(x = cyl, y = mpg, fill = am, width = 0.3)
  gd <- ggplot2::ggplot(
    m,
    ggplot2::aes(cyl, mpg, group = interaction(cyl, am), fill = am)
  ) +
    ggplot2::geom_boxplot(width = 0.3)
  expect_equal(d2_x(d2_rects(dodged)), d2_x(d2_gg_rects(gd)), tolerance = 1e-3)
})

test_that("varwidth box plots widen a numeric category axis to their drawn boxes, as ggplot2's", {
  skip_if_not_installed("ggplot2")
  for (w in list(NULL, 0.5)) {
    p <- if (is.null(w)) {
      vplot(mtcars) |> mark_boxplot(x = cyl, y = mpg, varwidth = TRUE)
    } else {
      vplot(mtcars) |>
        mark_boxplot(x = cyl, y = mpg, varwidth = TRUE, width = !!w)
    }
    dom <- train_scales(p)$x$domain
    r <- d2_rects(p)
    # the axis reaches the narrowed end boxes, not the full width
    expect_equal(
      dom,
      range(r$xmin, r$xmax) + c(-1, 1) * 0.05 * diff(range(r$xmin, r$xmax)),
      tolerance = 1e-3
    )
    g <- ggplot2::ggplot(mtcars, ggplot2::aes(cyl, mpg, group = cyl)) +
      if (is.null(w)) {
        ggplot2::geom_boxplot(varwidth = TRUE)
      } else {
        ggplot2::geom_boxplot(varwidth = TRUE, width = w)
      }
    gdom <- ggplot2::layer_scales(g)$x$dimension(
      ggplot2::expansion(mult = 0.05)
    )
    expect_equal(dom, gdom, tolerance = 1e-6)
  }
})

test_that("errorbar pools ymin/ymax into the y domain", {
  sc <- train_scales(vplot(eb) |> mark_errorbar(x = g, ymin = lo, ymax = hi))
  expect_lte(sc$y$domain[1], min(eb$lo))
  expect_gte(sc$y$domain[2], max(eb$hi))
})

test_that("boxplot / errorbar / linerange / summary render (incl. flipped)", {
  builds <- list(
    function() vplot(mtcars) |> mark_boxplot(x = factor(cyl), y = mpg),
    function() vplot(eb) |> mark_errorbar(x = g, ymin = lo, ymax = hi),
    function() vplot(eb) |> mark_linerange(x = g, ymin = lo, ymax = hi),
    function() vplot(mtcars) |> mark_summary(x = factor(cyl), y = mpg),
    function() {
      vplot(mtcars) |> mark_boxplot(x = factor(cyl), y = mpg) |> coord_flip()
    },
    function() {
      vplot(eb) |> mark_errorbar(x = g, ymin = lo, ymax = hi) |> coord_flip()
    }
  )
  for (mk in builds) {
    expect_renders(mk())
  }
})

test_that("boxplot draws ink across the panel (boxes + whiskers)", {
  img <- render_px(vplot(mtcars) |> mark_boxplot(x = factor(cyl), y = mpg))
  expect_true(has_ink(img, rows = c(0.2, 0.8), cols = c(0.1, 0.9)))
})

test_that("a boxplot + jittered points overlay renders", {
  expect_renders(
    vplot(mtcars) |>
      mark_boxplot(x = factor(cyl), y = mpg) |>
      mark_point(x = factor(cyl), y = mpg, position = "jitter")
  )
})

# Density-shape marks: mark_violin, mark_ridgeline, mark_dotplot (new in 0.2.0).

set.seed(1)
df <- data.frame(g = rep(letters[1:3], each = 50), v = rnorm(150))

test_that("mark_violin() records its mark and renders (plain and filled)", {
  expect_identical(
    (vplot(df) |> mark_violin(x = g, y = v))@layers[[1]]@mark,
    "violin"
  )
  expect_renders(vplot(df) |> mark_violin(x = g, y = v))
  expect_renders(vplot(df) |> mark_violin(x = g, y = v, fill = g))
})

test_that("mark_violin() provenance ties each violin to its category's rows", {
  prov <- plot_provenance(vplot(df) |> mark_violin(x = g, y = v))
  vio <- Filter(function(e) e$mark == "violin", prov)
  expect_length(vio, 3L)
  expect_true(all(vapply(vio, function(e) length(e$rows) == 50L, logical(1))))
})

test_that("mark_ridgeline() records its mark and renders", {
  expect_identical(
    (vplot(df) |> mark_ridgeline(x = v, y = g))@layers[[1]]@mark,
    "ridgeline"
  )
  f <- local_tempfile(fileext = ".png")
  expect_no_error(quiet_ridges(
    render_plot(vplot(df) |> mark_ridgeline(x = v, y = g), f)
  ))
  expect_no_error(quiet_ridges(render_plot(
    vplot(df) |> mark_ridgeline(x = v, y = g, fill = g),
    f
  )))
})

# A per-category alpha must reach each shape, not collapse to
# the first category's value. Comparing a mapped alpha (distinct per category)
# against a flat constant alpha proves the mapping is threaded per category: if
# alpha were collapsed to `[1]`, the two renders would be identical.
alpha_df <- data.frame(
  g = rep(c("a", "b"), each = 50),
  v = rnorm(100),
  al = rep(c(0.15, 1), each = 50)
)

test_that("mark_violin() honours a per-category alpha", {
  mapped <- vplot(alpha_df) |>
    mark_violin(x = g, y = v, fill = g, alpha = al) |>
    scale_alpha_identity()
  flat <- vplot(alpha_df) |>
    mark_violin(x = g, y = v, fill = g, alpha = 0.15)
  expect_false(identical(
    vellum::vl_scene_raster(mapped),
    vellum::vl_scene_raster(flat)
  ))
})

test_that("mark_ridgeline() honours a per-category alpha", {
  mapped <- vplot(alpha_df) |>
    mark_ridgeline(x = v, y = g, fill = g, alpha = al) |>
    scale_alpha_identity()
  flat <- vplot(alpha_df) |>
    mark_ridgeline(x = v, y = g, fill = g, alpha = 0.15)
  expect_false(identical(
    quiet_ridges(vellum::vl_scene_raster(mapped)),
    quiet_ridges(vellum::vl_scene_raster(flat))
  ))
})

test_that("mark_dotplot() bins and stacks one dot per observation", {
  d <- data.frame(v = c(1, 1, 1, 2, 5))
  L <- vellumplot:::.resolve_layer(
    (vplot(d) |> mark_dotplot(x = v, binwidth = 0.5))@layers[[1]],
    d,
    NULL
  )
  sdf <- vellumplot:::.apply_stat(L)
  # one row per observation, each at y = 0 with its place in the stack
  expect_equal(nrow(sdf$values$x |> as.data.frame()), 5L)
  expect_equal(sdf$values$y, rep(0, 5))
  # three 1's stacked -> places 0.5, 1.5, 2.5
  expect_equal(max(sdf$values$.stackpos), 2.5)
})

test_that("mark_dotplot() renders", {
  expect_renders(vplot(df) |> mark_dotplot(x = v))
})

# The dots' circles in the SVG, as their centres and radii (px).
dot_circles <- function(p) {
  svg <- scene_svg_of(p)
  m <- regmatches(svg, gregexpr("<circle [^>]*>", svg))[[1]]
  num <- function(a) {
    as.numeric(sub(paste0('.* ', a, '="([-0-9.]+)".*'), "\\1", m))
  }
  data.frame(cx = num("cx"), cy = num("cy"), r = num("r"))
}

test_that("mark_dotplot() dots are one bin wide and touch, as geom_dotplot()", {
  d <- data.frame(v = c(1, 1, 1, 2.5, 4))
  c0 <- dot_circles(
    vplot(d) |> mark_dotplot(x = v, binwidth = 1.5)
  )
  expect_identical(nrow(c0), 5L)
  r <- unique(round(c0$r, 1))
  expect_length(r, 1L)
  # neighbouring bins sit one diameter apart, so their dots touch
  expect_near(diff(sort(unique(c0$cx))), rep(2 * r, 2), 0.5)
  # a stack rises one diameter per dot
  stack <- sort(c0$cy[c0$cx == min(c0$cx)], decreasing = TRUE)
  expect_near(diff(-stack), rep(2 * r, 2), 0.5)
  # the bin edges train x, so the outer dots are not cut off: bins centred
  # on 1, 2.5 and 4, each 1.5 wide
  b <- .build_panels(vplot(d) |> mark_dotplot(x = v, binwidth = 1.5))
  expect_equal(b$scales$x$data_range, c(0.25, 4.75))
})

test_that("mark_dotplot() bins as geom_dotplot()'s dot density", {
  skip_if_not_installed("ggplot2")
  # each bin's centre and its count, from the resolved layer and from ggplot2
  bins_of <- function(p) {
    v <- .build_panels(p)$panels[[1]]$resolved[[1]]$values
    n <- table(round(v$x, 10))
    data.frame(x = as.numeric(names(n)), count = as.vector(n))
  }
  gg_bins <- function(d, var, binwidth = NULL) {
    g <- ggplot2::ggplot(d, ggplot2::aes(.data[[var]])) +
      ggplot2::geom_dotplot(binwidth = binwidth)
    ld <- suppressMessages(ggplot2::layer_data(g))
    ld <- unique(ld[c("x", "count")])
    data.frame(x = ld$x, count = ld$count)
  }
  d <- data.frame(v = c(1, 1.2, 1.4, 2, 3.1, 3.3, 5, 5.1, 5.2, 5.3, 7))
  expect_equal(
    bins_of(vplot(d) |> mark_dotplot(x = v, binwidth = 1.5)),
    gg_bins(d, "v", 1.5)
  )
  # and with the default bin width, a 30th of the range
  expect_equal(
    bins_of(vplot(faithful) |> mark_dotplot(x = waiting)),
    gg_bins(faithful, "waiting")
  )
  expect_equal(
    bins_of(vplot(mtcars) |> mark_dotplot(x = mpg, binwidth = 1)),
    gg_bins(mtcars, "mpg", 1)
  )
})

test_that("mark_dotplot() draws a 0-1 count axis, as geom_dotplot()", {
  d <- data.frame(v = c(1, 1, 1, 2.5, 4))
  b <- .build_panels(vplot(d) |> mark_dotplot(x = v, binwidth = 1.5))
  expect_equal(b$scales$y$domain, c(-0.05, 1.05))
  expect_identical(b$titles$title$y, "count")
  skip_if_not_installed("ggplot2")
  g <- ggplot2::ggplot(d, ggplot2::aes(v)) +
    ggplot2::geom_dotplot(binwidth = 1.5)
  gb <- ggplot2::ggplot_build(g)
  expect_equal(gb$layout$panel_params[[1]]$y.range, b$scales$y$domain)
})

test_that("mark_dotplot() stacks along x under coord_flip()", {
  d <- data.frame(v = c(1, 1, 1, 2.5, 4))
  c0 <- dot_circles(
    vplot(d) |>
      mark_dotplot(x = v, binwidth = 1.5) |>
      coord_flip()
  )
  r <- unique(round(c0$r, 1))
  expect_length(r, 1L)
  expect_near(diff(sort(unique(c0$cy))), rep(2 * r, 2), 0.5)
  stack <- sort(c0$cx[c0$cy == max(c0$cy)])
  expect_near(diff(stack), rep(2 * r, 2), 0.5)
})

# Density-shape marks draw geometry beyond the raw data range (the
# density support for a violin, the ridge height above the top category for a
# ridgeline). Scale training must widen the panel to fit that footprint, else the
# tallest ridge / density tails are clipped (see NEWS: "no longer clip").
test_that("mark_violin() trains y to cover the full density support", {
  sc <- train_scales(
    vplot(iris) |> mark_violin(x = Species, y = Sepal.Length, trim = FALSE)
  )
  supp <- unlist(lapply(levels(iris$Species), function(l) {
    range(stats::density(iris$Sepal.Length[iris$Species == l])$x)
  }))
  expect_lte(sc$y$domain[1], min(supp))
  expect_gte(sc$y$domain[2], max(supp))
})

test_that("mark_ridgeline() trains y above the top ridge and x over the support", {
  sc <- train_scales(
    vplot(iris) |> mark_ridgeline(x = Sepal.Length, y = Species)
  )
  k <- nlevels(iris$Species)
  # top ridge rises `scale` (default 1.4) above the top category baseline (k)
  expect_gte(sc$y$domain[2], k + 1.4)
  # the ridges share one bandwidth (see the joint-bandwidth test below)
  bw <- mean(tapply(iris$Sepal.Length, iris$Species, stats::bw.nrd0))
  supp <- unlist(lapply(levels(iris$Species), function(l) {
    range(stats::density(iris$Sepal.Length[iris$Species == l], bw = bw)$x)
  }))
  expect_lte(sc$x$domain[1], min(supp))
  expect_gte(sc$x$domain[2], max(supp))
})

# The footprint lives in data space but the domain in native (transformed)
# space: it must go through the scale transform, and the union must keep a
# reversed axis reversed.
vio_supp <- function() {
  unlist(lapply(c(4, 6, 8), function(l) {
    range(stats::density(mtcars$mpg[mtcars$cyl == l])$x)
  }))
}

test_that("a log10 violin axis covers the density support in log units", {
  sc <- train_scales(
    vplot(mtcars) |>
      mark_violin(x = factor(cyl), y = mpg, trim = FALSE) |>
      scale_y_continuous(transform = "log10")
  )
  # the density is estimated on the transformed values (as ggplot2 does)
  supp <- unlist(lapply(c(4, 6, 8), function(l) {
    range(stats::density(log10(mtcars$mpg[mtcars$cyl == l]))$x)
  }))
  expect_lte(sc$y$domain[1], min(supp))
  expect_gte(sc$y$domain[2], max(supp))
  # a sane log domain (mpg ~ 10^0.9 .. 10^1.6), not raw values in log space
  expect_lt(sc$y$domain[2], 2)
})

test_that("a reversed violin axis stays reversed after the footprint union", {
  sc <- train_scales(
    vplot(mtcars) |>
      mark_violin(x = factor(cyl), y = mpg, trim = FALSE) |>
      scale_y_continuous(transform = "reverse")
  )
  expect_gt(sc$y$domain[1], sc$y$domain[2])
  expect_gte(sc$y$domain[1], max(vio_supp()))
  expect_lte(sc$y$domain[2], min(vio_supp()))
})

test_that("free facet scales are widened by the density footprint too", {
  b <- .build_panels(
    vplot(mtcars) |>
      mark_violin(x = factor(cyl), y = mpg, trim = FALSE) |>
      facet_wrap(~am, scales = "free_y")
  )
  for (q in b$panels) {
    d <- mtcars[q$idx, , drop = FALSE]
    supp <- unlist(lapply(split(d$mpg, d$cyl), function(v) {
      if (length(v) >= 2) range(stats::density(v)$x)
    }))
    expect_lte(q$y_sc$domain[1], min(supp))
    expect_gte(q$y_sc$domain[2], max(supp))
  }
})

test_that("explicit limits are not widened by the density footprint", {
  vio <- train_scales(
    vplot(iris) |>
      mark_violin(x = Species, y = Sepal.Length) |>
      coord_cartesian(ylim = c(4, 8))
  )
  # With the axis pinned, the violin footprint must add nothing: the y domain
  # matches a footprint-free mark under the same limits, and stays clear of the
  # density support top (~8.52) it would otherwise expand to.
  ref <- train_scales(
    vplot(iris) |>
      mark_boxplot(x = Species, y = Sepal.Length) |>
      coord_cartesian(ylim = c(4, 8))
  )
  expect_equal(vio$y$domain, ref$y$domain)
  expect_lt(vio$y$domain[2], 8.5)
})

# On a log/sqrt axis the density is estimated on the transformed values, not
# in data space (whose support, padded ~3 bandwidths, goes below zero for data
# near 0 and maps to NaN outline vertices), so every drawn vertex is finite
# and training still covers the shape.
drawn_polygons <- function(p) {
  cap <- list()
  local_mocked_bindings(
    .draw = function(scene, grob, rows = NULL) {
      if (inherits(grob, "vellum::grob_polygon")) {
        cap[[length(cap) + 1L]] <<- list(
          x = vctrs::field(grob@x, "value"),
          y = vctrs::field(grob@y, "value")
        )
      }
      scene
    }
  )
  vellumplot:::.compile_plot(p)
  cap
}

set.seed(29)
near0 <- data.frame(g = rep(c("a", "b"), 100), v = stats::rexp(200))

test_that("density shapes on log/sqrt axes draw only finite vertices", {
  plots <- list(
    vplot(near0) |>
      mark_violin(x = g, y = v) |>
      scale_y_continuous(transform = "log10"),
    vplot(near0) |>
      mark_violin(x = g, y = v) |>
      scale_y_continuous(transform = "sqrt"),
    vplot(near0) |>
      mark_halfeye(x = g, y = v) |>
      scale_y_continuous(transform = "log10"),
    vplot(near0) |>
      mark_ridgeline(x = v, y = g) |>
      scale_x_continuous(transform = "log10"),
    vplot(mtcars) |>
      mark_violin(x = factor(cyl), y = mpg, trim = FALSE) |>
      scale_y_continuous(transform = "log10")
  )
  for (p in plots) {
    polys <- expect_no_warning(quiet_ridges(drawn_polygons(p)))
    expect_gt(length(polys), 0L)
    for (pg in polys) {
      expect_true(all(is.finite(pg$x)) && all(is.finite(pg$y)))
    }
  }
})

test_that("the trained log axis covers the drawn violin outline", {
  p <- vplot(near0) |>
    mark_violin(x = g, y = v) |>
    scale_y_continuous(transform = "log10")
  sc <- train_scales(p)
  ys <- unlist(lapply(drawn_polygons(p), `[[`, "y"))
  expect_lte(sc$y$domain[1], min(ys))
  expect_gte(sc$y$domain[2], max(ys))
})

test_that("an identity-scale violin outline is the data-space density", {
  p <- vplot(iris) |> mark_violin(x = Species, y = Sepal.Length, trim = FALSE)
  polys <- drawn_polygons(p)
  ref <- stats::density(iris$Sepal.Length[iris$Species == "setosa"])
  expect_equal(polys[[1]]$y, c(ref$x, rev(ref$x)))
})

# A domain widened for the footprint is re-broken over its new extent, so the
# tails do not run past the last labelled tick.
test_that("a footprint-widened axis is re-broken over its new extent", {
  sc <- train_scales(
    vplot(iris) |> mark_violin(x = Species, y = Sepal.Length, trim = FALSE)
  )$y
  step <- min(diff(sc$breaks))
  expect_lte(sc$domain[2] - max(sc$breaks), step)
  expect_lte(min(sc$breaks) - sc$domain[1], step)
  expect_identical(sc$labels, format(sc$breaks, trim = TRUE))

  lg <- train_scales(
    vplot(mtcars) |>
      mark_violin(x = factor(cyl), y = mpg, trim = FALSE) |>
      scale_y_continuous(transform = "log10")
  )$y
  lstep <- min(diff(lg$breaks))
  expect_lte(lg$domain[2] - max(lg$breaks), lstep)
  expect_lte(min(lg$breaks) - lg$domain[1], lstep)

  rg <- train_scales(
    vplot(iris) |> mark_ridgeline(x = Sepal.Length, y = Species)
  )$x
  expect_lte(rg$domain[2] - max(rg$breaks), min(diff(rg$breaks)))
})

test_that("explicit breaks survive the footprint widening", {
  sc <- train_scales(
    vplot(iris) |>
      mark_violin(x = Species, y = Sepal.Length) |>
      scale_y_continuous(breaks = c(5, 6, 7))
  )$y
  expect_equal(sc$breaks, c(5, 6, 7))
})

test_that("free facet axes are re-broken over their footprint too", {
  b <- .build_panels(
    vplot(mtcars) |>
      mark_violin(x = factor(cyl), y = mpg, trim = FALSE) |>
      facet_wrap(~am, scales = "free_y")
  )
  for (q in b$panels) {
    sc <- q$y_sc
    expect_lte(sc$domain[2] - max(sc$breaks), min(diff(sc$breaks)))
  }
})

test_that("mark_violin() trims each violin to its data range by default", {
  p <- vplot(iris) |> mark_violin(x = Species, y = Sepal.Length)
  polys <- drawn_polygons(p)
  v <- iris$Sepal.Length[iris$Species == "setosa"]
  expect_equal(range(polys[[1]]$y), range(v))
  ref <- stats::density(v, from = min(v), to = max(v))
  expect_equal(polys[[1]]$y, c(ref$x, rev(ref$x)))
  # the trained axis is not padded past the data
  sc <- train_scales(p)
  expect_lte(sc$y$domain[2], max(iris$Sepal.Length) + 0.5)
})

test_that("mark_violin() and mark_ridgeline() take a bandwidth `bw`", {
  v <- iris$Sepal.Length[iris$Species == "setosa"]
  ref <- stats::density(v, bw = 0.5, adjust = 2, from = min(v), to = max(v))
  polys <- drawn_polygons(
    vplot(iris) |>
      mark_violin(x = Species, y = Sepal.Length, bw = 0.5, adjust = 2)
  )
  expect_equal(polys[[1]]$y, c(ref$x, rev(ref$x)))
  # a rule name picks one bandwidth for all the ridges (the mean of the
  # rule's per-ridge bandwidths); ridges draw back to front, so setosa's
  # comes last
  bw <- mean(tapply(iris$Sepal.Length, iris$Species, stats::bw.SJ))
  rng <- range(iris$Sepal.Length) + c(-3, 3) * bw
  sj <- stats::density(v, bw = bw, from = rng[1], to = rng[2])
  polys <- suppressMessages(drawn_polygons(
    vplot(iris) |> mark_ridgeline(x = Sepal.Length, y = Species, bw = "SJ")
  ))
  expect_equal(polys[[3]]$x, c(sj$x, rev(sj$x)))
  # the trained axis covers the wider support
  sc <- train_scales(
    vplot(iris) |>
      mark_violin(x = Species, y = Sepal.Length, bw = 1, trim = FALSE)
  )
  expect_lte(sc$y$domain[1], min(iris$Sepal.Length) - 3)
  expect_error(
    vplot(iris) |> mark_violin(x = Species, y = Sepal.Length, bw = -1),
    "bw"
  )
})

test_that("mark_ridgeline() smooths every ridge with one joint bandwidth", {
  set.seed(2)
  d <- data.frame(
    v = c(rnorm(200, sd = 3), rnorm(15)),
    g = rep(c("wide", "narrow"), c(200, 15))
  )
  # as ggridges: the mean of the ridges' nrd0 bandwidths
  bw <- mean(c(stats::bw.nrd0(d$v[1:200]), stats::bw.nrd0(d$v[201:215])))
  rng <- range(d$v) + c(-3, 3) * bw
  p <- vplot(d) |> mark_ridgeline(x = v, y = g)
  polys <- suppressMessages(drawn_polygons(p))
  # "narrow" sorts first, so draws last
  ref <- stats::density(
    d$v[d$g == "narrow"],
    bw = bw,
    from = rng[1],
    to = rng[2]
  )
  expect_equal(polys[[2]]$x, c(ref$x, rev(ref$x)))
  # the trained x axis covers the joint-bandwidth support
  sc <- suppressMessages(train_scales(p))
  expect_lte(sc$x$domain[1], min(ref$x))
  # a numeric bandwidth is used as given for every ridge
  rng1 <- range(d$v) + c(-3, 3) * 0.3
  ref1 <- stats::density(
    d$v[d$g == "narrow"],
    bw = 0.3,
    from = rng1[1],
    to = rng1[2]
  )
  polys <- drawn_polygons(vplot(d) |> mark_ridgeline(x = v, y = g, bw = 0.3))
  expect_equal(polys[[2]]$x, c(ref1$x, rev(ref1$x)))
})

test_that("mark_ridgeline() scales every ridge against the panel's tallest density", {
  set.seed(2)
  d <- data.frame(
    v = c(rnorm(200, sd = 3), rnorm(15)),
    g = rep(c("wide", "narrow"), c(200, 15))
  )
  bw <- mean(c(stats::bw.nrd0(d$v[1:200]), stats::bw.nrd0(d$v[201:215])))
  rng <- range(d$v) + c(-3, 3) * bw
  dens <- lapply(c("narrow", "wide"), function(l) {
    stats::density(d$v[d$g == l], bw = bw, from = rng[1], to = rng[2])
  })
  peak <- max(dens[[1]]$y, dens[[2]]$y)
  polys <- suppressMessages(drawn_polygons(
    vplot(d) |> mark_ridgeline(x = v, y = g, height = 1.4)
  ))
  # back to front: "wide" (level 2) first, then "narrow" (level 1)
  m <- length(dens[[1]]$x)
  for (k in 1:2) {
    poly <- polys[[3 - k]]
    expect_equal(poly$x[seq_len(m)], dens[[k]]$x)
    expect_equal(poly$y[seq_len(m)] - k, 1.4 * dens[[k]]$y / peak)
  }
  # the wide ridge, the lower density, stays well below the band height
  expect_lt(max(polys[[1]]$y) - 2, 0.6)
})

test_that("mark_ridgeline() says which joint bandwidth it picks, once per panel", {
  set.seed(2)
  d <- data.frame(
    v = c(rnorm(200, sd = 3), rnorm(15)),
    g = rep(c("wide", "narrow"), c(200, 15)),
    f = rep(c("p", "q"), c(100, 115))
  )
  bw <- mean(c(stats::bw.nrd0(d$v[1:200]), stats::bw.nrd0(d$v[201:215])))
  msgs <- collect_messages(
    compile_plot(vplot(d) |> mark_ridgeline(x = v, y = g)),
    "vellumplot_ridge_bandwidth"
  )
  expect_identical(msgs, paste0("Picking joint bandwidth of ", signif(bw, 3)))
  # each facet panel picks its own, as ggridges does
  msgs <- collect_messages(
    compile_plot(vplot(d) |> mark_ridgeline(x = v, y = g) |> facet_wrap(~f)),
    "vellumplot_ridge_bandwidth"
  )
  expect_length(msgs, 2L)
  # a bandwidth given as a number is not announced
  expect_no_message(
    compile_plot(vplot(d) |> mark_ridgeline(x = v, y = g, bw = 0.5))
  )
})

test_that("mark_violin() weights its density, with the bandwidth from the values", {
  d <- data.frame(
    g = "a",
    y = c(1, 2, 2.5, 3, 4, 6),
    w = c(1, 1, 1, 1, 1, 5)
  )
  polys <- drawn_polygons(vplot(d) |> mark_violin(x = g, y = y, weight = w))
  ref <- stats::density(
    d$y,
    bw = stats::bw.nrd0(d$y),
    weights = d$w / sum(d$w),
    from = min(d$y),
    to = max(d$y)
  )
  m <- length(ref$x)
  half <- polys[[1]]$x[seq_len(m)]
  expect_equal(polys[[1]]$y[seq_len(m)], ref$x)
  # the half-width follows the weighted density, peak at the heavy value
  expect_equal((half - 1) / max(half - 1), ref$y / max(ref$y))
  # weights that sum to 0 leave that violin out with a warning
  d2 <- rbind(d, data.frame(g = "b", y = 1:4, w = 0))
  expect_warning(
    polys <- drawn_polygons(vplot(d2) |> mark_violin(x = g, y = y, weight = w)),
    "Skipping b: its weights sum to 0"
  )
  expect_length(polys, 1L)
})

# Each violin's widest half-width, as a fraction of the band's 0.4 maximum.
violin_peaks <- function(p, centres) {
  polys <- drawn_polygons(p)
  mapply(
    function(poly, ctr) max(abs(poly$x - ctr)) / 0.4,
    polys,
    centres
  )
}

wide_narrow <- data.frame(
  g = rep(c("a", "b", "c"), c(40, 40, 10)),
  v = c(
    stats::qnorm(stats::ppoints(40)),
    4 * stats::qnorm(stats::ppoints(40)),
    stats::qnorm(stats::ppoints(10))
  )
)

test_that("mark_violin() scales its violins by area by default, as ggplot2", {
  skip_if_not_installed("ggplot2")
  ref <- function(scale) {
    ld <- ggplot2::layer_data(
      ggplot2::ggplot(wide_narrow, ggplot2::aes(g, v)) +
        ggplot2::geom_violin(scale = scale)
    )
    as.numeric(tapply(ld$violinwidth, ld$group, max))
  }
  peaks <- function(...) {
    violin_peaks(vplot(wide_narrow) |> mark_violin(x = g, y = v, ...), 1:3)
  }
  # the densest violin spans the full width; the others in proportion to
  # their peak density
  expect_equal(peaks(), ref("area"), tolerance = 1e-6)
  expect_equal(peaks(scale = "area"), ref("area"), tolerance = 1e-6)
  expect_lt(peaks()[2], 0.3)
  # "count" also weighs each violin by its number of values
  expect_equal(peaks(scale = "count"), ref("count"), tolerance = 1e-6)
  # "width" draws every violin at the full width
  expect_equal(peaks(scale = "width"), c(1, 1, 1))
  expect_error(
    vplot(wide_narrow) |> mark_violin(x = g, y = v, scale = "peak"),
    "scale"
  )
})

test_that("dodged violins share the area scale of their panel", {
  d <- wide_narrow[wide_narrow$g != "c", ]
  d$h <- rep(c("p", "q"), length.out = nrow(d))
  polys <- drawn_polygons(vplot(d) |> mark_violin(x = g, y = v, fill = h))
  half <- vapply(polys, function(poly) diff(range(poly$x)) / 2, numeric(1))
  # each dodged violin has half the band; the wide-spread category's violins
  # are much narrower than the full half-band
  expect_equal(max(half), 0.2, tolerance = 1e-6)
  expect_lt(max(half[3:4]), 0.1)
})

# Distribution marks: mark_ecdf, mark_rug, mark_qq, mark_qq_line (new in 0.2.0).

test_that("mark_ecdf() computes a cumulative step", {
  df <- data.frame(v = c(3, 1, 2, 4))
  p <- vplot(df) |> mark_ecdf(x = v)
  L <- vellumplot:::.resolve_layer(p@layers[[1]], df, NULL)
  sdf <- vellumplot:::.apply_stat(L)
  # x is sorted; y is the cumulative proportion 1/n..1, padded out to the
  # panel's edges
  expect_equal(sdf$values$x, c(-Inf, 1, 2, 3, 4, Inf))
  expect_equal(sdf$values$y, c(0, 0.25, 0.5, 0.75, 1, 1))
})

test_that("mark_ecdf() has one row per distinct value and pads as ggplot2's stat_ecdf()", {
  v <- drawn_values(vplot(mtcars) |> mark_ecdf(x = mpg))
  expect_length(v$x, length(unique(mtcars$mpg)) + 2L)
  expect_false(anyDuplicated(v$x) > 0)
  v <- drawn_values(vplot(mtcars) |> mark_ecdf(x = mpg, pad = FALSE))
  expect_equal(v$x, sort(unique(mtcars$mpg)))
  expect_equal(v$y, stats::ecdf(mtcars$mpg)(v$x))
  expect_error(vplot(mtcars) |> mark_ecdf(x = mpg, pad = NA), "pad")
  skip_if_not_installed("ggplot2")
  g <- ggplot2::layer_data(
    ggplot2::ggplot(mtcars, ggplot2::aes(mpg)) + ggplot2::stat_ecdf()
  )
  g <- g[order(g$x), ]
  v <- drawn_values(vplot(mtcars) |> mark_ecdf(x = mpg))
  expect_equal(v$x, g$x)
  expect_equal(v$y, g$y)
})

test_that("mark_ecdf() carries its step to the panel edges on a date axis too", {
  d <- data.frame(t = as.Date("2020-01-01") + c(0, 3, 3, 10, 20))
  s <- as_vellum_scene(vplot(d) |> mark_ecdf(x = t))
  # the line's extent across the page, from its resolved box, against the
  # panel's
  n <- vellum:::.resolved_nodes(s)
  n <- n[n$kind == "lines", , drop = FALSE]
  pan <- vellum::vl_scene_model(s)$panels
  pan <- pan[grepl("^panel-", pan$name), , drop = FALSE]
  expect_equal(min(n$x0), min(pan$px0), tolerance = 1e-6)
  expect_equal(max(n$x1), max(pan$px1), tolerance = 1e-6)
})

test_that("mark_ecdf() records its mark/stat and renders (incl. grouped)", {
  df <- data.frame(v = rnorm(60), g = rep(c("a", "b"), 30))
  expect_identical(
    vplot(df) |> mark_ecdf(x = v) |> (\(p) p@layers[[1]]@stat)(),
    "ecdf"
  )
  expect_renders(vplot(df) |> mark_ecdf(x = v, color = g))
})

test_that("mark_rug() draws alongside another layer", {
  expect_renders(
    vplot(mtcars) |> mark_point(x = wt, y = mpg) |> mark_rug(x = wt, y = mpg)
  )
  expect_renders(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      mark_rug(x = wt, sides = "b")
  )
})

test_that("mark_rug() honours a mapped colour per tick", {
  # A mapped colour must produce distinct ticks, not one collapsed colour.
  dg <- data.frame(
    wt = mtcars$wt,
    mpg = mtcars$mpg,
    grp = factor(ifelse(mtcars$cyl == 8, "hi", "lo"))
  )
  img <- render_px(
    vplot(dg) |>
      mark_rug(x = wt, y = mpg, color = grp, sides = "b") |>
      scale_color_manual(values = c(hi = "red", lo = "blue"))
  )
  expect_gt(count_near(img, c(1, 0, 0), 0.15), 3) # red ticks
  expect_gt(count_near(img, c(0, 0, 1), 0.15), 3) # blue ticks
})

test_that("mark_qq() maps sample to theoretical vs observed quantiles", {
  df <- data.frame(s = qnorm(ppoints(50)) * 2 + 1) # linear in normal quantiles
  L <- vellumplot:::.resolve_layer(
    (vplot(df) |> mark_qq(sample = s))@layers[[1]],
    df,
    NULL
  )
  sdf <- vellumplot:::.apply_stat(L)
  # x = theoretical quantiles (roughly symmetric about 0), y = sorted sample
  expect_equal(mean(sdf$values$x), 0, tolerance = 0.01)
  expect_equal(sdf$values$y, sort(df$s))
})

test_that("mark_qq() + mark_qq_line() render", {
  expect_renders(
    vplot(mtcars) |> mark_qq(sample = mpg) |> mark_qq_line(sample = mpg)
  )
})

# Uncertainty marks: mark_halfeye() (slab + interval) and mark_interval().

test_that("the marks record their type and params", {
  he <- (vplot(mtcars) |>
    mark_halfeye(x = factor(cyl), y = mpg, .width = c(0.5, 0.9)))@layers[[1]]
  expect_identical(he@mark, "halfeye")
  expect_equal(he@stat_params$width, c(0.5, 0.9))
  iv <- (vplot(mtcars) |>
    mark_interval(x = factor(cyl), y = mpg, point = "mean"))@layers[[1]]
  expect_identical(iv@mark, "interval")
  expect_identical(iv@stat_params$point, "mean")
})

test_that("the point-interval is a median + nested equal-tailed quantiles", {
  set.seed(1)
  v <- rnorm(20000)
  pit <- vellumplot:::.point_interval(v, c(0.66, 0.95), "median")
  expect_equal(pit$point, stats::median(v))
  # 95% interval strictly contains the 66% interval
  expect_lt(pit$ints[[2]][1], pit$ints[[1]][1])
  expect_gt(pit$ints[[2]][2], pit$ints[[1]][2])
  # equal-tailed 95% ~ +/- 1.96
  expect_equal(unname(pit$ints[[2]]), c(-1.96, 1.96), tolerance = 0.1)
})

test_that("point = 'mean' uses the mean as the centre", {
  v <- c(rep(0, 9), 100) # mean 10, median 0
  pit <- vellumplot:::.point_interval(v, 0.5, "mean")
  expect_equal(pit$point, mean(v))
})

test_that("a halfeye extends the x domain to the right of the last category", {
  set.seed(1)
  d <- data.frame(g = rep(c("a", "b", "c"), each = 200), v = rnorm(600))
  sc <- build_panels(vplot(d) |> mark_halfeye(x = g, y = v))$scales
  # three band positions are 1..3; the one-sided slab pushes the max past 3
  expect_gt(sc$x$domain[2], 3)
})

# the drawn width of each half-eye slab, from its flat edge at the category
slab_widths <- function(p) {
  vapply(
    drawn_polygons(p),
    function(poly) diff(range(poly$x)),
    numeric(1)
  )
}

test_that("mark_halfeye() scales its slabs to the layer's tallest density by default", {
  set.seed(1)
  d <- data.frame(
    g = rep(c("a", "b"), each = 500),
    v = c(rnorm(500, 0, 1), rnorm(500, 0, 4))
  )
  peak <- vapply(
    split(d$v, d$g),
    function(v) max(stats::density(v)$y),
    numeric(1)
  )
  w <- slab_widths(vplot(d) |> mark_halfeye(x = g, y = v))
  # the tallest slab spans the full scale of the band; the other in
  # proportion to its density, as ggdist's normalize = "all"
  expect_equal(max(w), 0.9, tolerance = 1e-6)
  expect_equal(w[2] / w[1], peak[[2]] / peak[[1]], tolerance = 1e-6)
  # each slab at its own peak
  w_g <- slab_widths(
    vplot(d) |> mark_halfeye(x = g, y = v, normalize = "groups")
  )
  expect_equal(w_g, c(0.9, 0.9), tolerance = 1e-6)
  # the density as it is: a density of 1 spans the scale
  w_n <- slab_widths(vplot(d) |> mark_halfeye(x = g, y = v, normalize = "none"))
  expect_equal(w_n, 0.9 * unname(peak), tolerance = 1e-6)
  expect_error(
    vplot(d) |> mark_halfeye(x = g, y = v, normalize = "nope"),
    "normalize"
  )
})

test_that("mark_halfeye(normalize =) scales across panels, within a panel or within a category", {
  set.seed(2)
  d <- data.frame(
    g = rep(c("a", "b"), each = 400),
    h = rep(c("p", "q"), 400),
    f = rep(c("one", "two"), each = 400),
    v = c(rnorm(400, 0, 1), rnorm(400, 0, 3))
  )
  d$v[d$h == "q"] <- d$v[d$h == "q"] * 2
  # panel one holds a narrow "a" and a wide "b", panel two a middling "a"
  pf <- data.frame(
    f = rep(c("one", "one", "two"), each = 300),
    g = rep(c("a", "b", "a"), each = 300),
    v = c(rnorm(300, 0, 1), rnorm(300, 0, 3), rnorm(300, 0, 2))
  )
  peak <- vapply(
    split(pf$v, paste(pf$f, pf$g)),
    function(v) max(stats::density(v)$y),
    numeric(1)
  )
  base <- vplot(pf) |> facet_wrap(~f)
  widths <- function(normalize) {
    slab_widths(base |> mark_halfeye(x = g, y = v, normalize = normalize))
  }
  # slabs in drawing order: panel one's "a", "b", then panel two's "a"
  expect_equal(widths("all"), 0.9 * unname(peak) / max(peak), tolerance = 1e-6)
  expect_equal(
    widths("panels"),
    0.9 *
      c(
        peak[["one a"]] / peak[["one a"]],
        peak[["one b"]] / peak[["one a"]],
        1
      ),
    tolerance = 1e-6
  )
  # one slab per category: each fills the scale
  expect_equal(widths("xy"), rep(0.9, 3), tolerance = 1e-6)
  # dodged groups: "xy" scales the two slabs at a category together
  dd <- d[d$f == "one", ]
  dodged <- function(normalize) {
    slab_widths(
      vplot(dd) |>
        mark_halfeye(
          x = g,
          y = v,
          fill = h,
          position = "dodge",
          normalize = normalize
        )
    )
  }
  w_xy <- dodged("xy")
  w_grp <- dodged("groups")
  expect_equal(w_grp[1], w_grp[2], tolerance = 1e-6)
  # the wider-spread group "q" is drawn lower than "p" at the same category
  expect_equal(max(w_xy), max(w_grp), tolerance = 1e-6)
  expect_lt(w_xy[2], w_xy[1])
})

test_that("mark_halfeye() scales its slabs on the values it draws, squished or infinite", {
  set.seed(1)
  d <- data.frame(
    g = rep(c("a", "b"), each = 200),
    v = c(rnorm(200), rnorm(200, 0, 3))
  )
  squished <- vplot(d) |>
    mark_halfeye(x = g, y = v) |>
    scale_y_continuous(limits = c(-1, 1), oob = scales::oob_squish)
  expect_equal(max(slab_widths(squished)), 0.9, tolerance = 1e-9)
  # infinite values are drawn at the axis edge, and counted there
  d_inf <- rbind(d, data.frame(g = "a", v = c(Inf, Inf, Inf)))
  w <- suppressWarnings(slab_widths(vplot(d_inf) |> mark_halfeye(x = g, y = v)))
  expect_equal(max(w), 0.9, tolerance = 1e-9)
})

test_that("an animated mark_halfeye() keeps one slab height scale over its keyframes", {
  set.seed(1)
  d <- data.frame(
    s = rep(c("s1", "s2"), each = 400),
    g = rep(rep(c("a", "b"), each = 200), 2),
    v = c(rnorm(200), rnorm(200, 0, 3), rnorm(200), rnorm(200, 0, 0.3))
  )
  peaks <- numeric(0)
  local_mocked_bindings(
    .density_offset = function(d, extent, peak = max(d$y)) {
      peaks <<- c(peaks, peak)
      (d$y / peak) * extent
    }
  )
  suppressWarnings(animate(
    vplot(d) |> mark_halfeye(x = g, y = v) |> transition_states(s),
    nframes = 4
  ))
  # every keyframe divides by the tallest density over both states: the
  # narrow "b" of state s2
  expect_length(unique(round(peaks, 10)), 1L)
  expect_equal(
    peaks[[1]],
    max(stats::density(d$v[d$s == "s2" & d$g == "b"])$y),
    tolerance = 1e-6
  )
})

test_that("each transition_reveal() frame scales mark_halfeye()'s slabs on its own", {
  set.seed(1)
  d <- data.frame(
    t = 1:400,
    g = rep(c("a", "b"), 200),
    v = rnorm(400) * rep(c(1, 3), 200)
  )
  ratios <- numeric(0)
  local_mocked_bindings(
    .density_offset = function(d, extent, peak = max(d$y)) {
      ratios <<- c(ratios, max(d$y) / peak)
      (d$y / peak) * extent
    }
  )
  suppressWarnings(animate(
    vplot(d) |> mark_halfeye(x = g, y = v) |> transition_reveal(t),
    nframes = 4
  ))
  # no slab reaches past the scale, and in each frame drawn (two slabs) the
  # taller fills it
  expect_gt(length(ratios), 2L)
  expect_true(all(ratios <= 1 + 1e-9))
  expect_equal(sum(abs(ratios - 1) < 1e-9), length(ratios) / 2)
})

test_that("mark_interval does not widen the x domain (no slab)", {
  set.seed(1)
  d <- data.frame(g = rep(c("a", "b", "c"), each = 200), v = rnorm(600))
  sc <- build_panels(vplot(d) |> mark_interval(x = g, y = v))$scales
  expect_lte(sc$x$domain[2], 3.5) # stays within the band grid (no rightward slab)
})

test_that("halfeye and interval render, plain and grouped", {
  set.seed(1)
  d <- data.frame(
    g = rep(c("a", "b", "c"), each = 300),
    v = rnorm(900, rep(0:2, each = 300))
  )
  for (p in list(
    vplot(d) |> mark_halfeye(x = g, y = v),
    vplot(d) |> mark_interval(x = g, y = v),
    vplot(d) |> mark_halfeye(x = g, y = v, color = g)
  )) {
    expect_renders(p)
  }
})

test_that("width = is rejected (a likely typo for .width)", {
  expect_error(
    vplot(mtcars) |> mark_halfeye(x = factor(cyl), y = mpg, width = 0.9),
    "\\.width"
  )
  expect_error(
    vplot(mtcars) |> mark_interval(x = factor(cyl), y = mpg, width = 0.9),
    "\\.width"
  )
})

test_that("a category with < 2 finite observations is skipped with a warning", {
  d <- data.frame(
    g = c("a", "a", "a", "a", "b"), # b has a single observation
    v = c(1, 2, 3, 4, 5)
  )
  f <- local_tempfile(fileext = ".png")
  expect_warning(
    render_plot(vplot(d) |> mark_interval(x = g, y = v), f),
    "Skipping.*b"
  )
  expect_gt(file.info(f)$size, 0) # group a still draws
})

test_that("halfeye and interval infer and honour orientation", {
  set.seed(1)
  d <- data.frame(g = rep(c("a", "b", "c"), each = 200), v = rnorm(600))
  h <- vplot(d) |> mark_halfeye(x = v, y = g)
  expect_identical(
    vellumplot:::.dist_orient(vellumplot:::.resolve_layers(h)[[1]]),
    "y"
  )
  # the slab widens the discrete y axis upwards, the value axis is x
  sc <- build_panels(h)$scales
  expect_gt(sc$y$domain[2], 3)
  expect_lt(sc$x$domain[1], min(d$v))
  iv <- vplot(d) |> mark_interval(x = v, y = g)
  expect_identical(
    vellumplot:::.dist_orient(vellumplot:::.resolve_layers(iv)[[1]]),
    "y"
  )
  forced <- vplot(d) |> mark_interval(x = g, y = v, orientation = "x")
  expect_identical(
    vellumplot:::.dist_orient(vellumplot:::.resolve_layers(forced)[[1]]),
    "x"
  )
  expect_error(mark_halfeye(vplot(d), orientation = "z"), "orientation")
  expect_error(mark_interval(vplot(d), orientation = "z"), "orientation")
  for (p in list(h, iv, vplot(d) |> mark_halfeye(x = v, y = g, fill = g))) {
    expect_no_error(vellum::as_vellum_scene(p))
  }
})

test_that("a horizontal interval draws its bars along x", {
  set.seed(1)
  d <- data.frame(g = rep(c("a", "b"), each = 200), v = rnorm(400))
  el <- scene_model_of(vplot(d) |> mark_interval(x = v, y = g))$elements
  bars <- el[grepl("interval", el$id) & el$mark == "segment", ]
  # two categories x two widths, each a horizontal bar
  expect_identical(nrow(bars), 4L)
  expect_true(all(bars$h < 1e-6 & bars$w > 0))
})

# Statistical-annotation layer (mark_signif).

set.seed(1)
d <- data.frame(
  g = rep(c("a", "b", "c"), each = 30),
  y = c(rnorm(30), rnorm(30, 2), rnorm(30, 0.3))
)
base <- vplot(d) |> mark_boxplot(x = g, y = y)

test_that("mark_signif renders with default, explicit, stars, and t.test", {
  expect_no_error(svg_text(base |> mark_signif(x = g, y = y)))
  expect_no_error(svg_text(
    base |>
      mark_signif(x = g, y = y, comparisons = list(c("a", "b"), c("a", "c")))
  ))
  expect_no_error(svg_text(base |> mark_signif(x = g, y = y, label = "stars")))
  expect_no_error(svg_text(
    base |> mark_signif(x = g, y = y, method = "t.test")
  ))
})

test_that("the signif stat computes one bracket per comparison, stacked upward", {
  p <- base |>
    mark_signif(x = g, y = y, comparisons = list(c("a", "b"), c("a", "c")))
  L <- build_panels(p)$panels[[1]]$resolved[[2]]
  expect_equal(L$n, 2L)
  expect_identical(L$values$x, c("a", "a")) # left endpoints
  expect_identical(L$values$.x2, c("b", "c")) # right endpoints
  expect_true(all(diff(L$values$y) > 0)) # stacked heights increase
  expect_true(all(grepl("^p = ", L$values$.blabel)))
})

test_that("the y-axis expands to fit the brackets", {
  b <- build_panels(base |> mark_signif(x = g, y = y))
  expect_gt(b$scales$y$data_range[2], max(d$y))
})

test_that("the y-axis holds the top bracket's label", {
  p <- base |>
    mark_signif(
      x = g,
      y = y,
      comparisons = list(c("a", "b"), c("a", "c"), c("b", "c"))
    )
  b <- build_panels(p)
  top <- max(b$panels[[1]]$resolved[[2]]$values$y)
  step <- 0.12 * diff(range(d$y))
  # the room above the top bracket is that between two brackets
  expect_gte(b$scales$y$data_range[2], top + step - 1e-9)
  # drawn at 4 x 3 in, the 8 pt label sits inside the panel
  s <- vellum::as_vellum_scene(p, width = 4, height = 3)
  pn <- vellum::vl_scene_model(s)$panels
  pn <- pn[pn$name == "panel-1-1", ]
  lo <- pn$yscale_lo
  hi <- pn$yscale_hi
  tip <- 0.03 * (hi - lo)
  base_px <- pn$py1 - (top + tip / 2 - lo) / (hi - lo) * (pn$py1 - pn$py0)
  expect_gte(base_px - 8 / 72 * 96, pn$py0)
})

test_that("stars labels and a real difference read as significant", {
  L <- build_panels(
    base |>
      mark_signif(
        x = g,
        y = y,
        comparisons = list(c("a", "b")),
        label = "stars"
      )
  )$panels[[1]]$resolved[[2]]
  expect_true(L$values$.blabel %in% c("*", "**", "***", "****")) # a vs b (mean +2) is significant
})

test_that("mark_signif errors when a group has too few values, and round-trips", {
  thin <- data.frame(g = c("a", "b"), y = c(1, 2))
  expect_error(
    build_panels(vplot(thin) |> mark_signif(x = g, y = y)),
    "no comparable groups|finite"
  )
  expect_no_error(from_spec(as_spec(
    base |> mark_signif(x = g, y = y, comparisons = list(c("a", "b")))
  )))
})

# Outlier callout (mark_outlier_label): keep and label only the y-outliers.

resolved2 <- function(p) build_panels(p)$panels[[1]]$resolved[[2]]

test_that("iqr flags the high mpg outlier and labels it", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_outlier_label(x = wt, y = mpg, label = rownames(mtcars))
  expect_no_error(svg_text(p))
  L <- resolved2(p)
  expect_equal(L$n, 1L)
  expect_identical(L$values$label, "Toyota Corolla") # 33.9 mpg, the extreme
})

test_that("no mapped label falls back to the outlier's y value", {
  L <- resolved2(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      mark_outlier_label(x = wt, y = mpg)
  )
  expect_equal(L$n, 1L)
  expect_identical(L$values$label, "33.9")
})

test_that("outliers are detected within each colour group", {
  # fixed data: no RNG, so the result can't depend on test order
  calm <- seq(-0.5, 0.5, length.out = 29)
  d <- data.frame(
    x = seq_len(60),
    y = c(calm, 20, rev(calm), -20),
    g = rep(c("a", "b"), each = 30)
  )
  L <- resolved2(
    vplot(d) |>
      mark_point(x = x, y = y, color = g) |>
      mark_outlier_label(x = x, y = y, color = g, label = x)
  )
  expect_equal(L$n, 2L) # one spike per group
  expect_setequal(as.character(L$values$color), c("a", "b"))
})

test_that("on a discrete x, outliers are judged and placed per category", {
  d <- data.frame(
    g = rep(c("a", "b"), each = 10),
    y = c(1:9, 30, 101:109, 200)
  )
  for (xg in list(quote(g), quote(factor(g)))) {
    p <- rlang::inject(
      vplot(d) |>
        mark_point(x = !!xg, y = y) |>
        mark_outlier_label(x = !!xg, y = y)
    )
    L <- resolved2(p)
    # pooled, neither spike is an outlier of the two-humped whole
    expect_equal(L$n, 2L)
    expect_identical(sort(L$values$label), c("200", "30"))
    expect_identical(as.character(L$values$x), c("a", "b"))
    expect_no_warning(svg_text(p))
  }
})

test_that("the sd method and k threshold both work", {
  base <- cars_pts()
  expect_no_error(svg_text(
    base |> mark_outlier_label(x = wt, y = mpg, method = "sd")
  ))
  # a huge k flags nothing -> an empty (blank) layer, still renders
  L <- resolved2(base |> mark_outlier_label(x = wt, y = mpg, k = 100))
  expect_equal(L$n, 0L)
})

test_that("mark_outlier_label round-trips through a spec", {
  # `rownames(mtcars)` reads an object outside the data, so only a trusted
  # read evaluates it
  expect_no_error(from_spec(
    as_spec(
      vplot(mtcars) |>
        mark_point(x = wt, y = mpg) |>
        mark_outlier_label(x = wt, y = mpg, label = rownames(mtcars))
    ),
    trusted = TRUE
  ))
})

# Sina position + raincloud composition.

set.seed(1)
d <- data.frame(
  g = rep(c("a", "b", "c"), each = 60),
  y = c(rnorm(60), rnorm(60, 1.5), rgamma(60, 2))
)

test_that("sina position spreads points and accepts a constructor", {
  expect_no_error(svg_text(
    vplot(d) |> mark_point(x = g, y = y, position = "sina")
  ))
  expect_no_error(svg_text(
    vplot(d) |> mark_point(x = g, y = y, position = position_sina(width = 0.9))
  ))
  # the offset actually moves points off the category centre
  base <- build_panels(vplot(d) |> mark_point(x = g, y = y))
  # (a plain point layer keeps x at the category; a sina layer is applied in the
  #  emitter, so just assert it renders differently)
  expect_false(identical(
    svg_text(vplot(d) |> mark_point(x = g, y = y)),
    svg_text(vplot(d) |> mark_point(x = g, y = y, position = "sina"))
  ))
})

test_that("mark_raincloud composes a halfeye and sina points", {
  p <- vplot(d) |> mark_raincloud(x = g, y = y)
  expect_length(p@layers, 2L)
  expect_identical(p@layers[[1]]@mark, "halfeye")
  expect_identical(p@layers[[2]]@mark, "point")
  expect_no_error(svg_text(p))
})

test_that("sina and raincloud tolerate NA values in y", {
  dn <- data.frame(
    g = rep(c("a", "b"), each = 20),
    y = c(rnorm(19), NA, rnorm(20))
  )
  # the NA row is removed with a warning, once per layer
  expect_warning(
    svg_text(vplot(dn) |> mark_point(x = g, y = y, position = "sina")),
    "Removed 1 row"
  )
  expect_no_error(suppressWarnings(
    svg_text(vplot(dn) |> mark_raincloud(x = g, y = y)),
    classes = "vellumplot_missing_rows"
  ))
})

test_that("mark_raincloud forwards colour and does not train a spurious alpha scale", {
  p <- vplot(d) |> mark_raincloud(x = g, y = y, color = g)
  b <- build_panels(p)
  expect_false(is.null(b$scales$color)) # colour is mapped
  expect_null(b$scales$alpha) # the constant alpha must stay a param
})

test_that("a boxplot tolerates NA in y", {
  d <- data.frame(
    g = rep(c("a", "b"), each = 5),
    y = c(1, 2, NA, 4, 5, 2, 3, 4, NA, 6)
  )
  p <- vplot(d) |> mark_boxplot(x = g, y = y)
  f <- local_tempfile(fileext = ".png")
  # the NA rows are removed (with ggplot2's warning) before the stat
  expect_warning(render_plot(p, f), "Removed 2 rows")
})

test_that("mark_boxplot(varwidth = TRUE) sizes boxes by the square root of n, as ggplot2", {
  expect_null(
    (vplot(mtcars) |> mark_boxplot(x = cyl, y = mpg))@layers[[
      1
    ]]@stat_params$varwidth
  )
  expect_error(
    vplot(mtcars) |> mark_boxplot(x = factor(cyl), y = mpg, varwidth = "yes"),
    "varwidth"
  )
  skip_if_not_installed("ggplot2")
  m <- transform(mtcars, cyl = factor(cyl), am = factor(am))
  aes <- ggplot2::aes
  gb <- ggplot2::geom_boxplot
  cases <- list(
    plain = list(
      vplot(m) |> mark_boxplot(x = cyl, y = mpg, varwidth = TRUE),
      ggplot2::ggplot(m, aes(cyl, mpg)) + gb(varwidth = TRUE)
    ),
    # dodged boxes of unequal widths sit side by side
    grouped = list(
      vplot(m) |> mark_boxplot(x = cyl, y = mpg, fill = am, varwidth = TRUE),
      ggplot2::ggplot(m, aes(cyl, mpg, fill = am)) + gb(varwidth = TRUE)
    )
  )
  for (nm in names(cases)) {
    expect_equal(
      d2_x(d2_rects(cases[[nm]][[1]])),
      d2_x(d2_gg_rects(cases[[nm]][[2]])),
      tolerance = 1e-3,
      info = nm
    )
  }
  # the widest box of the whole layer, over every facet panel, sets the scale
  g <- ggplot2::layer_data(
    ggplot2::ggplot(m, aes(cyl, mpg)) +
      gb(varwidth = TRUE) +
      ggplot2::facet_wrap(~am)
  )
  g <- g[g$PANEL == 1, ]
  expect_equal(
    d2_x(d2_rects(
      vplot(m) |>
        mark_boxplot(x = cyl, y = mpg, varwidth = TRUE) |>
        facet_wrap(~am)
    )),
    d2_x(data.frame(xmin = round(g$xmin, 4), xmax = round(g$xmax, 4))),
    tolerance = 1e-3
  )
})

test_that("varwidth boxes in facets on a log axis count the values the axis shows", {
  skip_if_not_installed("ggplot2")
  # the zeros of panel u fall off the log axis: its widest box holds 3
  # values, as panel v's boxes hold 4
  d <- data.frame(
    g = c(rep("a", 9), rep("b", 3), rep("a", 4), rep("b", 4)),
    f = rep(c("u", "v"), c(12, 8)),
    y = c(rep(0, 6), 1:3, 1:3, 1:4, 1:4)
  )
  g <- suppressWarnings(ggplot2::layer_data(
    ggplot2::ggplot(d, ggplot2::aes(g, y)) +
      ggplot2::geom_boxplot(varwidth = TRUE) +
      ggplot2::facet_wrap(~f) +
      ggplot2::scale_y_log10()
  ))
  g <- g[g$PANEL == 1, ]
  v <- suppressWarnings(d2_rects(
    vplot(d) |>
      mark_boxplot(x = g, y = y, varwidth = TRUE) |>
      facet_wrap(~f) |>
      scale_y_log10()
  ))
  expect_equal(
    d2_x(v),
    d2_x(data.frame(xmin = round(g$xmin, 4), xmax = round(g$xmax, 4))),
    tolerance = 1e-3
  )
})

test_that("varwidth boxes with an infinite value are sized against the widest box drawn", {
  # the infinite value sits on the panel edge and counts in box a, so a
  # holds 10 values and is the full 0.75 wide, and b's 4 values make it
  # sqrt(4 / 10) of that
  d <- data.frame(g = rep(c("a", "b"), c(10, 4)), y = c(1:9, Inf, 1:4))
  r <- d2_x(d2_rects(
    vplot(d) |> mark_boxplot(x = g, y = y, varwidth = TRUE)
  ))
  expect_equal(r$xmax - r$xmin, 0.75 * c(1, sqrt(4 / 10)), tolerance = 1e-3)
})

# Each drawn violin's centre and width along x, in data units, from the
# outlines in the SVG (the violins are the only paths with many vertices).
violin_spans <- function(p) {
  sc <- vellum::as_vellum_scene(p)
  m <- vellum::vl_scene_model(sc)
  pn <- m$panels[m$panels$name == "panel-1-1", ]
  svg <- vellum::vl_scene_svg(sc)
  d <- regmatches(svg, gregexpr("<path d=\"[^\"]+\"", svg))[[1]]
  xs <- lapply(d, function(s) {
    n <- as.numeric(regmatches(s, gregexpr("-?[0-9.]+", s))[[1]])
    n[seq(1, length(n), 2)]
  })
  xs <- xs[lengths(xs) > 20]
  fx <- function(v) {
    pn$xscale_lo +
      (v - pn$px0) / (pn$px1 - pn$px0) * (pn$xscale_hi - pn$xscale_lo)
  }
  out <- t(vapply(
    xs,
    function(x) {
      r <- fx(range(x))
      c(centre = mean(r), width = diff(r))
    },
    numeric(2)
  ))
  out[order(out[, 1]), , drop = FALSE]
}

test_that("an identity violin is not dodged: grouped violins overlap at full width", {
  m <- transform(mtcars, cyl = factor(cyl), am = factor(am))
  full <- 2 * .VIOLIN_HALFWIDTH
  # scale = "width" draws every violin at its full width, so the spans
  # measure the position alone
  id <- violin_spans(
    vplot(m) |>
      mark_violin(
        x = cyl,
        y = mpg,
        fill = am,
        position = "identity",
        scale = "width"
      )
  )
  expect_equal(unname(id[, "centre"]), rep(1:3, each = 2), tolerance = 1e-3)
  expect_equal(unname(id[, "width"]), rep(full, 6), tolerance = 1e-2)
  # the default dodge splits the band between the two groups, without a gap
  dg <- violin_spans(
    vplot(m) |> mark_violin(x = cyl, y = mpg, fill = am, scale = "width")
  )
  expect_equal(unname(dg[, "width"]), rep(full / 2, 6), tolerance = 1e-2)
  # dodge2 pads between neighbours
  d2 <- violin_spans(
    vplot(m) |>
      mark_violin(
        x = cyl,
        y = mpg,
        fill = am,
        position = "dodge2",
        scale = "width"
      )
  )
  expect_equal(unname(d2[, "width"]), rep(full / 2 * 0.9, 6), tolerance = 1e-2)
})

test_that("mark_boxplot(width =) sets the box width, and a nudged box widens the axis to it, as ggplot2", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(g = rep(c("a", "b", "c"), each = 10), y = rep(1:10, 3))
  for (w in c(0.5, 1.2)) {
    p <- vplot(d) |>
      mark_boxplot(
        x = g,
        y = y,
        width = !!w,
        position = position_nudge(x = 0.3)
      )
    gg <- ggplot2::ggplot(d, ggplot2::aes(g, y)) +
      ggplot2::geom_boxplot(
        width = w,
        position = ggplot2::position_nudge(x = 0.3)
      )
    expect_equal(d2_x(d2_rects(p)), d2_x(d2_gg_rects(gg)), info = w)
    # the axis reaches the shifted boxes' edges (vellumplot pads a discrete
    # axis by half a band where ggplot2 pads by 0.6)
    expect_equal(
      build_panels(p)$scales$x$domain[2],
      max(3.5, 3 + 0.3 + w / 2),
      info = w
    )
  }
  # dodged boxes share the width
  d$f <- rep(c("p", "q"), 15)
  p <- vplot(d) |>
    mark_boxplot(x = g, y = y, fill = f, width = 0.5, position = "dodge")
  gg <- ggplot2::ggplot(d, ggplot2::aes(g, y, fill = f)) +
    ggplot2::geom_boxplot(width = 0.5, position = "dodge")
  expect_equal(d2_x(d2_rects(p)), d2_x(d2_gg_rects(gg)))
})

test_that("mark_dotplot() sizes its dots to each panel's own width", {
  # with `space = "free_x"` a panel is as wide as its x range, so a bin is as
  # many mm wide in both panels and the dots are the same size
  d <- data.frame(
    v = c(1, 5, 5, 10, 20, seq(110, 200, by = 10)),
    g = rep(c("a", "b"), c(5, 10))
  )
  p <- vplot(d) |>
    mark_dotplot(x = v, binwidth = 1) |>
    facet_grid(cols = vars(g), scales = "free_x", space = "free_x")
  c0 <- dot_circles(p)
  expect_identical(nrow(c0), 15L)
  expect_length(unique(round(c0$r, 2)), 1L)
  # and so inside a composition, beside a plot of its own
  solo <- vplot(d) |> mark_dotplot(x = v, binwidth = 1)
  c1 <- dot_circles(hconcat(solo, p))
  expect_identical(nrow(c1), 30L)
  # the faceted plot's 15 dots (drawn after the lone plot's) share one size
  expect_length(unique(round(c1$r[16:30], 2)), 1L)
  # and it is one bin wide: dots one bin apart in a stack touch
  b <- c1[16:30, ]
  stack <- b[b$cx == b$cx[duplicated(b$cx)][1], ]
  expect_equal(abs(diff(stack$cy)), 2 * stack$r[1], tolerance = 0.01)
  # on equal panels, each panel's dots follow its own x range
  q <- vplot(d) |>
    mark_dotplot(x = v, binwidth = 1) |>
    facet_grid(cols = vars(g), scales = "free_x")
  expect_length(unique(round(dot_circles(q)$r, 2)), 2L)
})

test_that("mark_dotplot() dots are one bin wide on an aspect-locked panel", {
  # bins centred 1.5 apart, one bin width: neighbouring stacks touch, so the
  # dots are as wide as the bins are far apart, along the binned axis
  d <- data.frame(v = c(1, 1, 1, 2.5, 4), g = c("a", "a", "a", "b", "b"))
  base <- vplot(d) |> mark_dotplot(x = v, binwidth = 1.5)
  one_bin <- function(p, along = "cx") {
    c0 <- dot_circles(p)
    r <- unique(round(c0$r, 2))
    expect_length(r, 1L)
    gaps <- diff(sort(unique(round(c0[[along]], 2))))
    expect_near(gaps, 2 * c0$r[1], 0.5)
  }
  one_bin(base |> coord_fixed())
  one_bin(base |> theme(aspect.ratio = 0.3))
  one_bin(base |> coord_flip() |> theme(aspect.ratio = 0.3), along = "cy")
  # a free-x facet grid of fixed aspect: each panel's dots fit its own bins
  c1 <- dot_circles(
    base |>
      facet_grid(cols = vars(g), scales = "free_x", space = "free_x") |>
      coord_fixed()
  )
  expect_length(unique(round(c1$r, 2)), 1L)
  b <- c1[c1$cx > max(c1$cx[1:3]), ]
  expect_near(diff(sort(b$cx)), 2 * b$r[1], 0.5)
})

test_that("mark_dotplot() stacks SVG icon dots as it stacks circles", {
  d <- data.frame(v = c(1, 1, 1, 2.5))
  got <- list()
  real_draw <- .draw
  testthat::local_mocked_bindings(
    .draw = function(scene, grob, rows = NULL) {
      if (S7::S7_inherits(grob, vellum:::grob_path)) {
        got[[length(got) + 1L]] <<- grob
      }
      real_draw(scene, grob, rows)
    },
    .package = "vellumplot"
  )
  vellum::as_vellum_scene(
    vplot(d) |>
      mark_dotplot(x = v, binwidth = 1.5, shape = "M0 0 L10 0 L10 10 Z")
  )
  expect_length(got, 4L)
  off <- vapply(got, function(g) vctrs::field(g@y, "offset")[1], numeric(1))
  # the three icons of the first bin rise one step each; the lone icon of
  # the second bin sits at the bottom
  expect_equal(diff(off[1:3]), rep(off[2] - off[1], 2))
  expect_gt(off[2] - off[1], 0)
  expect_equal(off[4], off[1])
})

test_that("mark_dotplot() ignores a size, with a warning, and draws no size legend", {
  d <- data.frame(v = c(1, 1, 2.5), s = c(1, 2, 3))
  expect_snapshot(p <- vplot(d) |> mark_dotplot(x = v, size = s))
  expect_null(p@layers[[1]]@encoding$size)
  expect_null(.build_panels(p)$scales$size)
})

# the outline width of each shape a distribution mark draws, by grob class
drawn_lwd <- function(p) {
  out <- list()
  local_mocked_bindings(
    .draw = function(scene, grob, rows = NULL) {
      if (!inherits(grob, "vellum::grob_points")) {
        cls <- sub("^vellum::grob_", "", class(grob)[1])
        out[[cls]] <<- c(out[[cls]], grob@gp@lwd)
      }
      scene
    }
  )
  vellumplot:::.compile_plot(p)
  lapply(out, unique)
}

test_that("a mapped linewidth draws each group's outline at its width on the distribution marks", {
  set.seed(3)
  d <- data.frame(
    g = rep(c("a", "b"), each = 60),
    v = rnorm(120),
    w = rep(c(1, 3), each = 60)
  )
  sc <- function(p) p |> scale_linewidth(range = c(0.5, 4))
  box <- drawn_lwd(
    vplot(d) |> mark_boxplot(x = g, y = v, linewidth = w) |> sc()
  )
  expect_setequal(box$rect, c(0.5, 4))
  # the median and whiskers take the box's width
  expect_setequal(box$segments, c(0.5, 4))
  vio <- drawn_lwd(vplot(d) |> mark_violin(x = g, y = v, linewidth = w) |> sc())
  expect_setequal(vio$polygon, c(0.5, 4))
  rid <- suppressMessages(drawn_lwd(
    vplot(d) |> mark_ridgeline(x = v, y = g, linewidth = w) |> sc()
  ))
  expect_setequal(rid$polygon, c(0.5, 4))
  # a half-eye draws both intervals of a group at its width, as ggdist does
  he <- drawn_lwd(vplot(d) |> mark_halfeye(x = g, y = v, linewidth = w) |> sc())
  expect_setequal(he$segments, c(0.5, 4))
  # a constant width, and the defaults without one
  expect_identical(
    drawn_lwd(vplot(d) |> mark_violin(x = g, y = v, linewidth = 2))$polygon,
    2
  )
  expect_identical(drawn_lwd(vplot(d) |> mark_boxplot(x = g, y = v))$rect, 1)
  expect_setequal(
    drawn_lwd(vplot(d) |> mark_interval(x = g, y = v))$segments,
    c(4, 1.5)
  )
})

test_that("a box plot is drawn from its stat's summary", {
  used <- logical()
  box_cell_stats <- .box_cell_stats
  local_mocked_bindings(
    .box_cell_stats = function(L, sel, sel_fin, yy, w, use_stat) {
      used[[length(used) + 1L]] <<- use_stat
      box_cell_stats(L, sel, sel_fin, yy, w, use_stat)
    }
  )
  p <- vplot(mtcars) |> mark_boxplot(x = factor(cyl), y = mpg)
  vellum::as_vellum_scene(p)
  vellum::as_vellum_scene(p |> scale_y_log10())
  vellum::as_vellum_scene(p |> scale_y_reverse())
  # a binned axis snaps the values to its bin centres: the box is summarised
  # again from them before it is drawn (`.box_refit()`)
  vellum::as_vellum_scene(p |> scale_y_binned())
  expect_identical(used, rep(TRUE, 12))
})
