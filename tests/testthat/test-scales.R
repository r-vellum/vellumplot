# Position scale breadth: discrete limits, transforms, explicit breaks.

test_that("scale_x_discrete(limits=) reorders / subsets levels", {
  p <- vplot(mtcars) |>
    mark_bar(x = factor(cyl)) |>
    scale_x_discrete(limits = c("8", "4", "6"))
  x <- train_scales(p)$x
  expect_identical(x$labels, c("8", "4", "6"))
  expect_identical(x$map("8"), 1L)
  expect_identical(x$map("6"), 3L)
})

test_that("scale_y_discrete(limits=) reorders / subsets levels on the y axis", {
  p <- vplot(mtcars) |>
    mark_point(x = mpg, y = factor(cyl)) |>
    scale_y_discrete(limits = c("8", "4", "6"))
  y <- train_scales(p)$y
  expect_identical(y$labels, c("8", "4", "6"))
  expect_identical(y$map("8"), 1L)
  expect_identical(y$map("6"), 3L)
})

test_that("a function as discrete limits takes the trained levels, as ggplot2", {
  d <- data.frame(g = factor(c("a", "b", "c"), levels = c("a", "b", "c", "z")))
  x <- train_scales(
    vplot(d) |> mark_bar(x = g) |> scale_x_discrete(limits = rev)
  )$x
  # the unused level "z" is dropped before the function sees the levels
  expect_identical(x$labels, c("c", "b", "a"))
  expect_identical(x$map("c"), 1L)
  expect_identical(x$map("a"), 3L)
  y <- train_scales(
    vplot(d) |>
      mark_point(x = 1, y = g) |>
      scale_y_discrete(limits = rev, drop = FALSE)
  )$y
  expect_identical(y$labels, c("z", "c", "b", "a"))
  # ggplot2 trains a missing value as the last level, so `rev` puts its
  # band first
  dn <- data.frame(g = c("a", "b", NA), v = 1:3)
  xn <- train_scales(
    vplot(dn) |> mark_point(x = g, y = v) |> scale_x_discrete(limits = rev)
  )$x
  expect_identical(xn$labels, c("NA", "b", "a"))
  expect_identical(xn$map(c("a", NA)), c(3L, 1L))
  # a function that keeps some levels shows only those
  xs <- train_scales(
    vplot(dn) |>
      mark_point(x = g, y = v) |>
      scale_x_discrete(limits = function(l) l[-1])
  )$x
  expect_identical(xs$labels, c("b", "NA"))
  # the plot draws
  f <- withr::local_tempfile(fileext = ".svg")
  expect_no_error(render_plot(
    vplot(dn) |> mark_point(x = g, y = v) |> scale_x_discrete(limits = rev),
    f
  ))
})

test_that("rows outside a discrete limits function's levels are removed with a warning", {
  d <- data.frame(g = c("a", "b", "b", NA), v = 1:4)
  keep_b <- function(l) setdiff(l, "b")
  for (add in list(
    function(p) mark_point(p, x = g, y = v),
    function(p) mark_bar(p, x = g, y = v, stat = "identity"),
    function(p) mark_line(p, x = g, y = v)
  )) {
    p <- add(vplot(d)) |> scale_x_discrete(limits = keep_b)
    expect_warning(
      build_panels(p),
      "Removed 2 rows containing missing values or values outside the scale range"
    )
  }
  # the missing values keep their band when the function keeps them, and are
  # counted with the others when it drops them
  p <- vplot(d) |>
    mark_point(x = g, y = v) |>
    scale_x_discrete(limits = function(l) setdiff(l, c("b", NA)))
  expect_warning(build_panels(p), "Removed 3 rows")
  # a free axis takes each panel's levels
  d2 <- data.frame(
    g = c("a", "b", "c", "a", "b", "d"),
    f = rep(c("u", "w"), each = 3),
    v = 1:6
  )
  p <- vplot(d2) |>
    mark_point(x = g, y = v) |>
    facet_wrap(~f, scales = "free_x") |>
    scale_x_discrete(limits = function(l) l[-1])
  expect_warning(build_panels(p), "Removed 2 rows")
  # a function that keeps every level removes nothing
  expect_no_warning(build_panels(
    vplot(d2) |> mark_point(x = g, y = v) |> scale_x_discrete(limits = rev)
  ))
})

test_that("a discrete limits function must return levels", {
  d <- data.frame(g = c("a", "b"))
  p <- vplot(d) |>
    mark_bar(x = g) |>
    scale_x_discrete(limits = function(l) list(l))
  expect_error(train_scales(p), "must return a vector of levels")
})

test_that("default continuous labels don't group thousands (#27)", {
  # A 4-digit continuous variable (years, IDs) must render as "2010", not the
  # grouped "2 010" scales inserts by default.
  df <- data.frame(year = 2007:2025, n = seq_along(2007:2025))
  p <- vplot(df) |> mark_line(x = year, y = n)
  x <- train_scales(p)$x
  expect_true("2010" %in% x$labels)
  expect_false(any(grepl("[[:space:],]", x$labels)))
})

test_that("trans='sqrt' transforms the map and is continuous", {
  p <- cars_pts() |> scale_y_continuous(trans = "sqrt")
  y <- train_scales(p)$y
  expect_equal(y$map(16), 4)
  expect_false(y$discrete)
})

test_that("trans='symlog' is symmetric, linear through zero, log in the tails", {
  p <- vplot(data.frame(x = c(-100, -1, 0, 1, 100), y = 1:5)) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(trans = "symlog")
  x <- train_scales(p)$x
  # sign(x) * log10(1 + |x|): zero stays put, and it is odd-symmetric
  expect_equal(x$map(0), 0)
  expect_equal(x$map(9), -x$map(-9))
  # compresses the tails: 100 is far less than 100x the position of 1
  expect_lt(x$map(100) / x$map(1), 10)
  expect_false(x$discrete)
})

test_that("symlog breaks sit at zero and signed powers of ten within range", {
  expect_equal(
    vellumplot:::.symlog_breaks(c(-100, 100)),
    c(-100, -10, -1, 0, 1, 10, 100)
  )
  expect_equal(vellumplot:::.symlog_breaks(c(0, 500)), c(0, 1, 10, 100))
})

test_that("a symlog axis reports its transform in the panel scales descriptor", {
  s <- scene_model_of(
    vplot(data.frame(x = c(-10, 0, 10), y = 1:3)) |>
      mark_point(x = x, y = y) |>
      scale_x_continuous(trans = "symlog")
  )$panels
  i <- match("panel-1-1", s$name)
  expect_equal(s$meta[[i]]$scales$x$transform, "symlog")
})

test_that("trans='reverse' flips the axis via a decreasing domain", {
  p <- cars_pts() |> scale_x_continuous(trans = "reverse")
  x <- train_scales(p)$x
  # The data mapping stays identity; the domain decreases so the axis reverses
  # (negating the data too would double-flip and cancel out).
  expect_equal(x$map(3), 3)
  expect_gt(x$domain[1], x$domain[2])
})

test_that("segment endpoints (yend) and a literal baseline both train the axis", {
  # A segment-only plot must derive its y-domain from both the baseline (`y = 0`,
  # a positional literal) and the endpoint (`yend`); otherwise the domain
  # collapses onto 0 and the sticks render off-panel.
  d <- data.frame(i = 1:4, v = c(2, 5, 9, 12))
  p <- vplot(d) |> mark_segment(x = i, y = 0, xend = i, yend = v)
  y <- train_scales(p)$y
  expect_lte(y$domain[1], 0)
  expect_gte(y$domain[2], 12)
})

test_that("an unknown transform errors", {
  p <- cars_pts() |> scale_x_continuous(trans = "wobble")
  expect_error(train_scales(p), "transform")
})

test_that("a scales transform name works as its transform object", {
  d <- data.frame(x = c(0.5, 1, 2, 3), y = 1:4)
  p <- vplot(d) |> mark_point(x = x, y = y)
  for (nm in c("exp", "reciprocal", "log", "log2", "log1p", "pseudo_log")) {
    by_name <- train_scales(p |> scale_x_continuous(trans = nm))$x
    by_obj <- train_scales(
      p |> scale_x_continuous(trans = scales::as.transform(nm))
    )$x
    expect_equal(by_name$map(d$x), by_obj$map(d$x), info = nm)
    expect_equal(by_name$domain, by_obj$domain, info = nm)
    expect_equal(by_name$breaks, by_obj$breaks, info = nm)
    expect_identical(by_name$labels, by_obj$labels, info = nm)
    expect_identical(by_name$transform, by_obj$transform, info = nm)
  }
  # the y axis and the plotted scene too
  s <- scene_model_of(p |> scale_y_continuous(trans = "reciprocal"))$panels
  i <- match("panel-1-1", s$name)
  expect_equal(s$meta[[i]]$scales$y$transform, "reciprocal")
})

test_that("a decreasing transform runs its axis as ggplot2 does", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(x = c(0.5, 3), y = 1:2)
  p <- vplot(d) |> mark_point(x = x, y = y)
  x <- train_scales(p |> scale_x_continuous(trans = "reciprocal"))$x
  g <- ggplot2::ggplot_build(
    ggplot2::ggplot(d, ggplot2::aes(x, y)) +
      ggplot2::geom_point() +
      ggplot2::scale_x_continuous(trans = "reciprocal")
  )
  expect_equal(x$domain, g$layout$panel_params[[1]]$x.range)
  # so x = 0.5 (1/x = 2) is drawn right of x = 3
  expect_gt(x$map(0.5), x$map(3))
  # the transform object too
  xo <- train_scales(
    p |> scale_x_continuous(trans = scales::transform_reciprocal())
  )$x
  expect_equal(xo$domain, x$domain)
  # limits given high-to-low still reverse the axis, and "reverse" still
  # reverses it
  lim <- train_scales(
    p |> scale_x_continuous(trans = "reciprocal", limits = c(3, 0.5))
  )$x
  expect_gt(lim$domain[1], lim$domain[2])
  desc <- train_scales(p |> scale_x_continuous(limits = c(3, 0.5)))$x
  expect_gt(desc$domain[1], desc$domain[2])
  for (rv in list("reverse", scales::transform_reverse())) {
    r <- train_scales(p |> scale_x_continuous(trans = rv))$x
    expect_gt(r$domain[1], r$domain[2])
  }
})

test_that("explicit position breaks/labels are honoured", {
  p <- cars_pts() |>
    scale_x_continuous(breaks = c(2, 4), labels = c("two", "four"))
  x <- train_scales(p)$x
  expect_equal(x$breaks, c(2, 4))
  expect_identical(x$labels, c("two", "four"))
})

test_that("log10 transform is preserved (breaks within range, log-mapped)", {
  d <- data.frame(x = c(1, 10, 100, 1000), y = 1:4)
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(trans = "log10")
  x <- train_scales(p)$x
  expect_equal(x$map(100), 2) # log10(100)
  expect_true(all(x$breaks >= log10(1) - 1e-9 & x$breaks <= log10(1000) + 1e-9))
})

test_that("scale_x/y_continuous(expand=) controls axis padding and round-trips", {
  dom <- function(p, aes = "x") {
    build_panels(p)$scales[[aes]]$domain
  }
  p <- cars_pts()
  # default keeps ~5% breathing room beyond the data
  expect_gt(diff(dom(p)), diff(range(mtcars$wt)))
  # expand = c(0, 0) clamps exactly to the data range
  expect_equal(dom(p |> scale_x_continuous(expand = c(0, 0))), range(mtcars$wt))
  # additive term pads in data units
  expect_equal(
    dom(p |> scale_x_continuous(expand = c(0, 1))),
    range(mtcars$wt) + c(-1, 1)
  )
  # round-trips through a spec
  q <- from_spec(as_spec(p |> scale_y_continuous(expand = c(0, 0))))
  expect_equal(q@scales[[1]]@expand, c(0, 0))
  # invalid values are rejected up front
  expect_error(scale_x_continuous(p, expand = -1), "non-negative")
  expect_error(scale_x_continuous(p, expand = c(1, 2, 3)), "length 1 or 2")
})

# Colour scale breadth: palettes, manual, gradient, fill mirror.

test_that("a named palette resolves via hcl.colors and differs from default", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  def <- train_scales(base)$color$pal256
  blues <- train_scales(
    base |> scale_color_continuous(palette = "Blues")
  )$color$pal256
  expect_length(blues, 256)
  expect_false(identical(def, blues))
})

test_that("palette names match case/space-insensitively", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  a <- train_scales(
    base |> scale_color_continuous(palette = "viridis")
  )$color$pal256
  b <- train_scales(
    base |> scale_color_continuous(palette = "Viridis")
  )$color$pal256
  expect_identical(a, b)
})

test_that("scale_color_manual maps named values to levels", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    scale_color_manual(values = c("4" = "red", "6" = "blue", "8" = "green"))
  cl <- train_scales(p)$color
  expect_identical(cl$levels, c("4", "6", "8"))
  expect_identical(cl$colors, c("red", "blue", "green"))
})

test_that("unnamed manual values recycle by level order; missing named -> grey", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    scale_color_manual(values = c("4" = "red"))
  cl <- train_scales(p)$color
  # the unnamed levels draw grey50 and get no legend key
  expect_identical(cl$levels, "4")
  expect_identical(cl$colors, "red")
  expect_identical(cl$map(c("4", "6", "8")), c("red", "grey50", "grey50"))
})

test_that("scale_color_gradient sets a two-point ramp", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_gradient(low = "white", high = "black")
  pal <- train_scales(p)$color$pal256
  expect_length(pal, 256)
  expect_false(identical(
    pal,
    train_scales(
      vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
    )$color$pal256
  ))
})

test_that("scale_fill_manual() trains the fill scale", {
  p <- vplot(mtcars) |>
    mark_bar(x = factor(cyl), fill = factor(cyl)) |>
    scale_fill_manual(values = c("4" = "red", "6" = "blue", "8" = "green"))
  expect_identical(train_scales(p)$fill$colors, c("red", "blue", "green"))
  expect_null(train_scales(p)$color)
})

test_that("an unknown palette name errors", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_continuous(palette = "definitelynotapalette")
  expect_error(train_scales(p), "palette")
})

test_that("explicit colour breaks/labels are honoured", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_continuous(breaks = c(100, 200), labels = c("lo", "hi"))
  cl <- train_scales(p)$color
  expect_identical(cl$legend_labels, c("lo", "hi"))
})

test_that("scale_fill_continuous applies a palette to a fill aesthetic", {
  base <- vplot(mtcars) |> mark_bar(x = factor(cyl), y = mpg, fill = hp)
  def <- train_scales(base)$fill$pal256
  blues <- train_scales(
    base |> scale_fill_continuous(palette = "Blues")
  )$fill$pal256
  expect_length(blues, 256)
  expect_false(identical(def, blues))
})

test_that("scale_color_continuous() and scale_fill_continuous() take na.value", {
  d <- data.frame(x = 1:3, y = 1:3, v = c(1, NA, 10))
  col <- train_scales(
    vplot(d) |>
      mark_point(x = x, y = y, color = v) |>
      scale_color_continuous(limits = c(0, 5), na.value = "#ff0000")
  )$color
  # a missing and a censored value both take na.value
  expect_identical(col$map(c(NA, 10)), c("#ff0000", "#ff0000"))
  fill <- train_scales(
    vplot(d) |>
      mark_bar(x = x, y = y, fill = v) |>
      scale_fill_continuous(limits = c(0, 5), na.value = "#00ff00")
  )$fill
  expect_identical(fill$map(c(NA, 10)), c("#00ff00", "#00ff00"))
  # the default stays grey
  def <- train_scales(
    vplot(d) |>
      mark_point(x = x, y = y, color = v) |>
      scale_color_continuous(limits = c(0, 5))
  )$color
  expect_identical(def$map(10), "grey50")
})

test_that("scale_fill_gradient sets a two-point fill ramp", {
  base <- vplot(mtcars) |> mark_bar(x = factor(cyl), y = mpg, fill = hp)
  pal <- train_scales(
    base |> scale_fill_gradient(low = "white", high = "black")
  )$fill$pal256
  expect_length(pal, 256)
  expect_false(identical(pal, train_scales(base)$fill$pal256))
})

test_that("scale_color_binned cuts a continuous colour aesthetic into classes", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_binned(n = 4)
  cl <- train_scales(p)$color
  expect_identical(cl$type, "binned")
})

test_that("a binned colour scale with too-few breaks errors clearly", {
  # user breaks skip .binned_breaks; a length-1 (or empty) breaks used to crash
  # in colorRampPalette(...)(0).
  p1 <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_binned(style = "quantile", breaks = 100)
  expect_error(train_scales(p1), "at least 2 breaks")
  p0 <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_binned(style = "quantile", breaks = numeric(0))
  expect_error(train_scales(p0), "at least 2 breaks")
  # two breaks (one class) is the minimum and still trains
  p2 <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_binned(breaks = c(100, 200))
  expect_identical(train_scales(p2)$color$type, "binned")
})

test_that("scale_color_manual / scale_fill_manual reject missing or bad values", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  expect_error(scale_color_manual(base), "character vector")
  expect_error(scale_color_manual(base, values = 42), "character vector")
  expect_error(
    scale_color_manual(base, values = character(0)),
    "character vector"
  )
  expect_error(scale_fill_manual(base, values = 1:3), "character vector")
})

# Perceptual (Oklab) interpolation is the default for continuous/binned ramps.

test_that("a two-point continuous ramp blends perceptually (Oklab) by default", {
  withr::local_options(vellumplot.color.interpolation = NULL) # default
  df <- data.frame(x = 1:3, y = 1:3, z = c(0, 0.5, 1))
  cl <- train_scales(
    vplot(df) |>
      mark_point(x = x, y = y, color = z) |>
      scale_color_gradient(low = "black", high = "white")
  )$color
  midR <- as.integer(grDevices::col2rgb(cl$pal256[128]))[1]
  # Oklab midpoint (~99, 50% perceived lightness) is clearly darker than the
  # sRGB code midpoint (~127).
  expect_lt(midR, 112L)
  expect_gt(midR, 85L)
})

test_that("options(vellumplot.color.interpolation='srgb') restores sRGB blending", {
  df <- data.frame(x = 1:3, y = 1:3, z = c(0, 0.5, 1))
  p <- vplot(df) |>
    mark_point(x = x, y = y, color = z) |>
    scale_color_gradient(low = "black", high = "white")
  withr::local_options(vellumplot.color.interpolation = "srgb")
  midR <- as.integer(grDevices::col2rgb(train_scales(p)$color$pal256[128]))[1]
  expect_true(abs(midR - 127L) < 6L)
})

test_that("a designed perceptual palette (batlow default) is unchanged by the space", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  ok <- withr::with_options(
    list(vellumplot.color.interpolation = "oklab"),
    train_scales(base)$color$pal256
  )
  sr <- withr::with_options(
    list(vellumplot.color.interpolation = "srgb"),
    train_scales(base)$color$pal256
  )
  expect_identical(ok, sr) # already 256 dense perceptual stops -> resample is a no-op
})

test_that("binned colour scales also use the perceptual ramp", {
  df <- data.frame(x = 1:20, y = 1:20, z = 1:20)
  cl <- train_scales(
    vplot(df) |>
      mark_point(x = x, y = y, color = z) |>
      scale_color_binned(palette = c("black", "white"), n = 4)
  )$color
  expect_identical(cl$type, "binned")
  # the middle class colour is perceptual, not the sRGB code-midpoint grey
  mids <- as.integer(grDevices::col2rgb(cl$colors[2]))[1]
  expect_lt(mids, 130L)
})

test_that("scale_color_gradient2 centres the mid colour on the midpoint", {
  df <- data.frame(x = 1:5, y = 1:5, z = c(-2, -1, 0, 1, 2))
  cl <- train_scales(
    vplot(df) |>
      mark_point(x = x, y = y, color = z) |>
      scale_color_gradient2(
        low = "blue",
        mid = "white",
        high = "red",
        midpoint = 0
      )
  )$color
  expect_equal(cl$midpoint, 0)
  # the midpoint value maps to ~white; the extremes to ~blue / ~red
  mid_rgb <- as.integer(grDevices::col2rgb(cl$map(0)))
  expect_true(all(mid_rgb > 240L))
  lo <- as.integer(grDevices::col2rgb(cl$map(-2)))
  hi <- as.integer(grDevices::col2rgb(cl$map(2)))
  expect_gt(lo[3], lo[1]) # blue dominates the low end
  expect_gt(hi[1], hi[3]) # red dominates the high end
})

test_that("gradient2 rescales about the midpoint, not the data centre", {
  # asymmetric range about 0: the midpoint colour must still land on value 0,
  # not on the data mean (which is positive here).
  df <- data.frame(x = 1:4, y = 1:4, z = c(-1, 2, 4, 8))
  cl <- train_scales(
    vplot(df) |>
      mark_point(x = x, y = y, color = z) |>
      scale_color_gradient2(low = "blue", mid = "white", high = "red")
  )$color
  mid_rgb <- as.integer(grDevices::col2rgb(cl$map(0)))
  expect_true(all(mid_rgb > 240L)) # value 0 is still ~white
})

test_that("scale_fill_gradient2 mirrors the colour version", {
  df <- data.frame(x = 1:3, y = 1:3, z = c(-1, 0, 1))
  cl <- train_scales(
    vplot(df) |>
      mark_tile(x = x, y = y, fill = z) |>
      scale_fill_gradient2(midpoint = 0)
  )$fill
  expect_equal(cl$midpoint, 0)
})

test_that("a diverging colorbar reports midpoint in its descriptor", {
  df <- data.frame(x = 1:5, y = 1:5, z = c(-2, -1, 0, 1, 2))
  bars <- scene_model_of(
    vplot(df) |>
      mark_point(x = x, y = y, color = z) |>
      scale_color_gradient2(midpoint = 0)
  )$elements
  metas <- bars$meta[!vapply(bars$meta, is.null, logical(1))]
  cbars <- Filter(function(m) !is.null(m$colorbar), metas)
  expect_gt(length(cbars), 0)
  expect_true(isTRUE(cbars[[1]]$colorbar$diverging))
  expect_equal(cbars[[1]]$colorbar$midpoint, 0)
})

test_that("the fill scale trains on every fill value when a layer maps color", {
  # #195: tiles filled by z under points coloured by a subset of z. The subset
  # must not set the range: the fill scale trains on all of z, the colour
  # scale on the points' values alone (as ggplot2).
  d <- data.frame(x = rep(1:10, 10), y = rep(1:10, each = 10), z = 1:100)
  p <- vplot(d) |>
    mark_tile(x = x, y = y, fill = z) |>
    mark_point(data = subset(d, z > 50), x = x, y = y, color = z)
  sc <- train_scales(p)
  expect_identical(sc$fill$type, "continuous")
  expect_identical(sc$fill$range, c(1, 100))
  expect_identical(sc$color$range, c(51, 100))
  # the tiles below the points' range get distinct colours, not one squished end
  expect_false(identical(sc$fill$map(1), sc$fill$map(50)))
})

test_that("discrete color and fill layers train separate scales", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    mark_point(x = wt, y = qsec, fill = factor(gear))
  sc <- train_scales(p)
  expect_identical(sc$color$levels, c("4", "6", "8"))
  expect_identical(sc$fill$levels, c("3", "4", "5"))
  # two variables, two legends; the fill keys keep their own namespace
  expect_length(.legend_guides(sc), 2L)
  expect_identical(sc$fill$series_aes, "fill")
})

test_that("a quantitative fill beside a discrete color is two scales", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    mark_point(x = wt, y = qsec, fill = hp)
  sc <- train_scales(p)
  expect_identical(sc$color$type, "discrete")
  expect_identical(sc$fill$type, "continuous")
})

test_that("one channel mapped to mixed variable types is a clear error", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    mark_point(x = wt, y = qsec, color = hp)
  expect_error(train_scales(p), "incompatible variable types")
  train <- train_scales # the snapshot records the call as `train(p)`
  expect_snapshot(train(p), error = TRUE)
})

test_that("an explicit colour scale kind settles mixed color types", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    mark_point(x = wt, y = qsec, color = carb) |>
    scale_color_discrete()
  cl <- train_scales(p)$color
  expect_identical(cl$type, "discrete")
  expect_true(all(c("4", "6", "8", "1", "2") %in% cl$levels))
})

test_that("colour and fill bars fold into one only with the same keys and palette", {
  d <- data.frame(x = rep(1:10, 10), y = rep(1:10, each = 10), z = 1:100)
  # a subset on the points: other breaks, two colour bars (as ggplot2)
  p <- vplot(d) |>
    mark_tile(x = x, y = y, fill = z) |>
    mark_point(data = subset(d, z > 50), x = x, y = y, color = z)
  guides <- .legend_guides(.build_panels(p)$scales)
  expect_length(guides, 2L)
  expect_no_error(.compile_plot(p))
  # one variable over the same rows: one colour bar
  same <- vplot(d) |>
    mark_tile(x = x, y = y, fill = z) |>
    mark_point(x = x, y = y, color = z)
  guides <- .legend_guides(.build_panels(same)$scales)
  expect_length(guides, 1L)
  expect_identical(guides[[1]]$kind, "color_continuous")
  # ... unless the palettes differ
  apart <- same |> scale_fill_viridis_c()
  expect_length(.legend_guides(.build_panels(apart)$scales), 2L)
})

# Size scale: range/limits/breaks overrides.

test_that("scale_size(range=) sets the output mm range", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, size = hp) |>
    scale_size(range = c(2, 10))
  sz <- train_scales(p)$size
  expect_gte(min(sz$legend_sizes), 2 - 1e-9)
  expect_lte(max(sz$map(range(mtcars$hp))), 10 + 1e-9)
})

test_that("default size range is c(1, 6) via scale_size", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, size = hp) |>
    scale_size()
  rng <- range(train_scales(p)$size$map(range(mtcars$hp)))
  expect_equal(rng, c(1, 6), tolerance = 1e-6)
})

test_that("scale_size() maps to area and scale_radius() to radius", {
  d <- data.frame(x = 1:5, y = 1, s = c(0, 25, 50, 75, 100))
  p <- vplot(d) |> mark_point(x = x, y = y, size = s)
  area <- c(1, 1 + 5 * sqrt(c(0.25, 0.5, 0.75)), 6)
  # the default scale and an explicit scale_size() both scale area
  expect_equal(train_scales(p)$size$map(d$s), area)
  expect_equal(train_scales(p |> scale_size())$size$map(d$s), area)
  # the legend keys are drawn at the sizes the marks get
  sz <- train_scales(p)$size
  expect_equal(sz$legend_sizes, sz$map(sz$legend_breaks))
  # scale_radius() is linear in the value
  expect_equal(
    train_scales(p |> scale_radius())$size$map(d$s),
    c(1, 2.25, 3.5, 4.75, 6)
  )
})

test_that("scale_size(limits=) sets the data domain", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, size = hp) |>
    scale_size(limits = c(0, 400))
  expect_identical(train_scales(p)$size$range, c(0, 400))
})

test_that("explicit size breaks are honoured", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, size = hp) |>
    scale_size(breaks = c(100, 200, 300))
  expect_identical(train_scales(p)$size$legend_breaks, c(100, 200, 300))
})

test_that("a larger range renders larger points", {
  small <- render_px(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, size = hp) |>
      scale_size(range = c(1, 2))
  )
  big <- render_px(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, size = hp) |>
      scale_size(range = c(4, 10))
  )
  ink <- function(img) {
    sum(rowSums(img[,, 1:3, drop = FALSE] <= 0.3, dims = 2) == 3)
  }
  expect_gt(ink(big), ink(small))
})

# --- categorical size / alpha -----------------------------------------------

test_that("a factor mapped to size trains a discrete scale keyed by its levels", {
  d <- transform(mtcars, cyl = factor(cyl))
  p <- vplot(d) |> mark_point(x = wt, y = mpg, size = cyl)
  expect_warning(
    .build_panels(p),
    class = "vellumplot_discrete_sized_aes"
  )
  sc <- suppressWarnings(.build_panels(p)$scales$size)
  expect_identical(sc$type, "discrete")
  expect_identical(sc$levels, c("4", "6", "8"))
  expect_identical(sc$legend_labels, c("4", "6", "8"))
  # evenly spaced in area over the size range, smallest first
  expect_equal(sc$legend_sizes^2, seq(4, 36, length.out = 3))
  expect_equal(sc$map(c("8", "4")), sc$legend_sizes[c(3, 1)])
  expect_no_error(suppressWarnings(vellum::as_vellum_scene(p)))
})

test_that("an ordered factor or a character trains discrete too", {
  d <- data.frame(
    x = 1:3,
    y = 1:3,
    o = factor(
      c("lo", "mid", "hi"),
      levels = c("lo", "mid", "hi"),
      ordered = TRUE
    ),
    ch = c("b", "a", "c")
  )
  p <- vplot(d) |> mark_point(x = x, y = y, size = o)
  # ordered: an order the size can show, so no warning (ggplot2's ordinal scale)
  expect_no_warning(.build_panels(p))
  sc <- .build_panels(p)$scales$size
  expect_identical(sc$levels, c("lo", "mid", "hi"))
  p2 <- vplot(d) |> mark_point(x = x, y = y, alpha = ch)
  expect_warning(.build_panels(p2), "alpha")
  sc2 <- suppressWarnings(.build_panels(p2)$scales$alpha)
  expect_identical(sc2$type, "discrete")
  expect_identical(sc2$levels, c("a", "b", "c"))
  expect_equal(sc2$legend_alphas, c(0.1, 0.55, 1))
})

test_that("a discrete size legend merges with the colour legend of the same variable", {
  d <- transform(mtcars, cyl = factor(cyl))
  p <- vplot(d) |> mark_point(x = wt, y = mpg, size = cyl, color = cyl)
  sc <- suppressWarnings(.build_panels(p)$scales)
  g <- .legend_guides(sc)
  expect_length(g, 1L)
  expect_identical(g[[1]]$kind, "merged")
  expect_identical(g[[1]]$sc$labels, c("4", "6", "8"))
  expect_length(g[[1]]$sc$sizes_mm, 3L)
})

test_that("a discrete size scale honours breaks, range and reverse", {
  d <- transform(mtcars, cyl = factor(cyl))
  p <- vplot(d) |>
    mark_point(x = wt, y = mpg, size = cyl) |>
    scale_size(breaks = c("4", "8"), range = c(2, 6))
  sc <- suppressWarnings(.build_panels(p)$scales$size)
  expect_identical(sc$levels, c("4", "8"))
  # the mapping still spans every level; breaks only pick the legend keys
  expect_equal(sc$legend_sizes, c(2, 6))
  expect_equal(sc$map("6"), sqrt(20))
  rev <- .reverse_guide(sc)
  expect_identical(rev$levels, c("8", "4"))
  expect_identical(rev$legend_labels, c("8", "4"))
})

# Mapped alpha and linetype aesthetics (new in 0.2.0).

df <- data.frame(
  x = rep(1:10, 2),
  y = rnorm(20),
  grp = rep(c("a", "b"), each = 10),
  w = runif(20)
)

test_that("a mapped alpha trains a continuous opacity scale with a legend", {
  p <- vplot(df) |> mark_point(x = x, y = y, alpha = w)
  b <- build_panels(p)
  expect_identical(b$scales$alpha$type, "continuous")
  # data range maps into the [0.1, 1] default opacity range
  expect_equal(b$scales$alpha$map(range(df$w)), c(0.1, 1))
  guides <- vellumplot:::.legend_guides(b$scales)
  expect_true(any(vapply(guides, function(g) g$kind == "alpha", logical(1))))
})

test_that("size / edge_width / alpha trainers are unified and consistent", {
  # All three now flow through .train_continuous_aes and carry the `na` flag
  # (alpha and edge_width previously omitted it). Guards against re-drift.
  dna <- data.frame(x = 1:5, y = 1:5, w = c(1, 2, NA, 4, 5))
  a <- build_panels(
    vplot(dna) |> mark_point(x = x, y = y, alpha = w)
  )$scales$alpha
  # (the NA row draws no point, with a warning)
  s <- suppressWarnings(
    build_panels(vplot(dna) |> mark_point(x = x, y = y, size = w)),
    classes = "vellumplot_missing_rows"
  )$scales$size
  expect_true(isTRUE(a$na))
  # a continuous size alone has no NA key: its NA rows draw no mark
  expect_false(isTRUE(s$na))
  # the continuous rescale still works after unification
  expect_equal(a$map(range(dna$w, na.rm = TRUE)), c(0.1, 1))
})

test_that("scale_alpha(range=) sets the opacity output range", {
  p <- vplot(df) |>
    mark_point(x = x, y = y, alpha = w) |>
    scale_alpha(range = c(0.4, 0.8))
  b <- build_panels(p)
  expect_equal(b$scales$alpha$map(range(df$w)), c(0.4, 0.8))
})

test_that("a mapped linetype trains a discrete scale cycling line types", {
  p <- vplot(df) |> mark_line(x = x, y = y, linetype = grp)
  b <- build_panels(p)
  expect_identical(b$scales$linetype$map(c("a", "b")), c("solid", "dashed"))
  guides <- vellumplot:::.legend_guides(b$scales)
  expect_true(any(vapply(guides, function(g) g$kind == "linetype", logical(1))))
})

test_that("scale_linetype(values=) sets the line types and rejects unknown ones", {
  p <- vplot(df) |>
    mark_line(x = x, y = y, linetype = grp) |>
    scale_linetype(values = c("dotted", "dashed"))
  b <- build_panels(p)
  expect_identical(b$scales$linetype$map(c("a", "b")), c("dotted", "dashed"))
  expect_error(
    vplot(df) |>
      mark_line(x = x, y = y, linetype = grp) |>
      scale_linetype(values = "wiggly"),
    "Unknown line type"
  )
})

test_that("more linetype levels than the palette errors, not silent recycling", {
  d <- data.frame(x = 1:7, y = 1:7, g = factor(letters[1:7]))
  p <- vplot(d) |> mark_line(x = x, y = y, linetype = g)
  expect_error(build_panels(p), "Not enough line types")
})

test_that("identity alpha/linetype use values verbatim and draw no legend", {
  d <- data.frame(
    x = 1:3,
    y = 1:3,
    a = c(0.2, 0.5, 0.9),
    lt = c("solid", "dashed", "dotted")
  )
  pa <- vplot(d) |>
    mark_point(x = x, y = y, alpha = a) |>
    scale_alpha_identity()
  ba <- build_panels(pa)
  expect_equal(ba$scales$alpha$map(c(0.2, 0.9)), c(0.2, 0.9))
  expect_length(vellumplot:::.legend_guides(ba$scales), 0L)
})

test_that("a constant alpha param still works (mapping is opt-in)", {
  expect_renders(vplot(df) |> mark_point(x = x, y = y, alpha = 0.3))
})

test_that("alpha- and linetype-mapped plots render", {
  expect_renders(vplot(df) |> mark_point(x = x, y = y, alpha = w))
  expect_renders(vplot(df) |> mark_line(x = x, y = y, linetype = grp))
})

# Shape as a mapped aesthetic.

test_that("a mapped shape trains a discrete shape scale", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, shape = factor(cyl))
  sh <- train_scales(p)$shape
  expect_false(is.null(sh))
  expect_identical(sh$type, "discrete")
  expect_identical(sh$levels, c("4", "6", "8"))
  expect_identical(sh$shapes, c("circle", "square", "triangle"))
  expect_identical(sh$map("6"), "square")
})

test_that("shape is NULL when unmapped", {
  p <- cars_pts()
  expect_null(train_scales(p)$shape)
})

test_that("scale_shape(values=) overrides the default shapes", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, shape = factor(cyl)) |>
    scale_shape(values = c("plus", "cross", "diamond"))
  expect_identical(train_scales(p)$shape$shapes, c("plus", "cross", "diamond"))
})

test_that("more shape levels than the palette errors, not silent recycling", {
  # The default palette has 8 shapes, so 9 levels overflow it.
  d <- data.frame(x = 1:9, y = 1:9, g = factor(letters[1:9]))
  p <- vplot(d) |> mark_point(x = x, y = y, shape = g)
  expect_error(train_scales(p), "Not enough shapes")
})

test_that("triangle_down and star extend the default palette and are valid values", {
  # 7th/8th default shapes cover 7-8 levels without an explicit scale.
  expect_identical(
    vellumplot:::.SHAPE_PALETTE[7:8],
    c("triangle_down", "star")
  )
  d <- data.frame(x = 1:8, y = 1:8, g = factor(letters[1:8]))
  sh <- train_scales(vplot(d) |> mark_point(x = x, y = y, shape = g))$shape
  expect_identical(sh$shapes[7:8], c("triangle_down", "star"))
  # accepted as explicit scale_shape() values, and render without error
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, shape = factor(cyl)) |>
    scale_shape(values = c("triangle_down", "star", "circle"))
  expect_identical(
    train_scales(p)$shape$shapes,
    c("triangle_down", "star", "circle")
  )
  expect_renders(p)
})

test_that("a constant shape param still works (no scale)", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, shape = "square")
  expect_null(train_scales(p)$shape)
  expect_renders(p)
})

test_that("mapped shapes render distinct glyphs", {
  # two groups, well separated in x, with different shapes -> ink in both halves
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, shape = factor(cyl))
  img <- render_px(p)
  expect_true(has_ink(img, rows = c(0.1, 0.9), cols = c(0.1, 0.5)))
  expect_true(has_ink(img, rows = c(0.1, 0.9), cols = c(0.5, 0.9)))
})

# Identity scales: use data values verbatim as the aesthetic, with no legend.

df <- data.frame(
  x = 1:3,
  y = 1:3,
  col = c("red", "green", "blue"),
  sz = c(2, 5, 9),
  shp = c("circle", "square", "diamond")
)

test_that("scale_color_identity() maps colours verbatim and draws no legend", {
  p <- vplot(df) |>
    mark_point(x = x, y = y, color = col) |>
    scale_color_identity()
  b <- build_panels(p)
  expect_identical(b$scales$color$type, "identity")
  expect_identical(b$scales$color$map(c("red", "blue")), c("red", "blue"))
  expect_length(vellumplot:::.legend_guides(b$scales), 0L)
})

test_that("scale_fill_identity() behaves like the colour identity", {
  p <- vplot(df) |>
    mark_point(x = x, y = y, fill = col) |>
    scale_fill_identity()
  b <- build_panels(p)
  expect_identical(b$scales$fill$type, "identity")
})

test_that("scale_size_identity() uses raw sizes and draws no legend", {
  p <- vplot(df) |> mark_point(x = x, y = y, size = sz) |> scale_size_identity()
  b <- build_panels(p)
  expect_identical(b$scales$size$map(c(2, 9)), c(2, 9))
  expect_length(vellumplot:::.legend_guides(b$scales), 0L)
})

test_that("scale_shape_identity() uses shape names verbatim and draws no legend", {
  p <- vplot(df) |>
    mark_point(x = x, y = y, shape = shp) |>
    scale_shape_identity()
  b <- build_panels(p)
  expect_identical(
    b$scales$shape$map(c("circle", "diamond")),
    c("circle", "diamond")
  )
  expect_length(vellumplot:::.legend_guides(b$scales), 0L)
})

test_that("identity-scaled plots render", {
  p <- vplot(df) |>
    mark_point(x = x, y = y, color = col, size = sz) |>
    scale_color_identity() |>
    scale_size_identity()
  expect_renders(p)
})

# Single-channel plots (only `color`, or only `fill`) must render exactly as
# they did when colour and fill shared one scale. The signature keeps
# every paint attribute, text node and element tag of the SVG, in order, but no
# coordinates. The snapshot was recorded on macOS with the shared scale; the
# SVG still differs in detail between platforms (and vellum builds), so it is checked
# locally only.
svg_signature <- function(plot) {
  svg <- plot_svg(plot)
  # page-unique ids differ per compile; geometry differs per platform
  svg <- gsub(
    '\\s(d|x|y|x1|x2|y1|y2|cx|cy|r|rx|ry|width|height|points|transform|viewBox|font-size|textLength|dx|dy|id|clip-path|aria-labelledby|href|xlink:href|stroke-width)="[^"]*"',
    "",
    svg
  )
  svg <- gsub("url\\(#[^)]*\\)", "url()", svg)
  # the font a generic family resolves to differs per platform: keep only the
  # generic family, as it is written with or without the resolved face first
  svg <- gsub(
    'font-family="(?:[^"]*, )?(sans-serif|serif|monospace)"',
    'font-family="\\1"',
    svg,
    perl = TRUE
  )
  rlang::hash(svg)
}

test_that("single-channel colour / fill plots are unchanged by split scales", {
  skip_on_ci()
  skip_on_os(c("windows", "linux", "solaris"))
  df <- data.frame(
    x = rep(c("a", "b", "c"), each = 4),
    y = c(3, 5, 2, 6, 4, 7, 5, 3, 8, 6, 4, 5),
    g = rep(c("p", "q"), 6),
    z = seq(0.5, 6, by = 0.5)
  )
  tiles <- expand.grid(a = 1:6, b = 1:5)
  tiles$v <- tiles$a * tiles$b
  plots <- list(
    bar_fill = vplot(mtcars) |>
      mark_bar(x = factor(cyl), fill = factor(gear)),
    bar_fill_outline = vplot(mtcars) |>
      mark_bar(x = factor(cyl), fill = factor(gear), color = "black"),
    point_colour_shape = vplot(mtcars) |>
      mark_point(x = wt, y = mpg, color = factor(cyl), shape = factor(cyl)),
    point_colour_cont = vplot(mtcars) |>
      mark_point(x = wt, y = mpg, color = hp),
    tile_fill_cont = vplot(tiles) |> mark_tile(x = a, y = b, fill = v),
    tile_viridis = vplot(tiles) |>
      mark_tile(x = a, y = b, fill = v) |>
      scale_fill_viridis_c(),
    tile_binned = vplot(tiles) |>
      mark_tile(x = a, y = b, fill = v) |>
      scale_fill_binned(style = "quantile", n = 5),
    box_fill = vplot(df) |> mark_boxplot(x = x, y = y, fill = x),
    box_colour = vplot(df) |> mark_boxplot(x = x, y = y, color = x),
    bar_brewer = vplot(df) |>
      mark_bar(x = x, y = y, fill = g, stat = "identity") |>
      scale_fill_brewer(palette = "Set2"),
    density_fill = vplot(df) |>
      mark_density(x = y, fill = g, alpha = 0.5),
    labs_fill = vplot(df) |>
      mark_bar(x = x, y = y, fill = g, stat = "identity") |>
      labs(fill = "Group"),
    labs_colour = vplot(df) |>
      mark_line(x = z, y = y, color = g) |>
      labs(color = "Group"),
    facet_fill = vplot(mtcars) |>
      mark_bar(x = factor(gear), fill = factor(am)) |>
      facet_wrap(~cyl),
    marginal_group = vplot(mtcars) |>
      mark_point(x = wt, y = mpg, color = factor(cyl)) |>
      add_marginal(group = TRUE),
    interactive_fill = vplot(df) |>
      mark_bar(x = x, y = y, fill = g, stat = "identity", data_id = g),
    interactive_cont_fill = vplot(tiles) |>
      mark_tile(x = a, y = b, fill = v, data_id = v)
  )
  sigs <- vapply(plots, svg_signature, character(1))
  expect_snapshot(sigs)
})

# `color` and `fill` are separate scales with separate legends, merged
# into one legend when they map the same variable under the same title and
# keys -- as ggplot2.

test_that("scale_fill_*() and scale_color_*() set their scales independently", {
  p <- vplot(mtcars) |>
    mark_bar(x = factor(cyl), fill = factor(gear), color = factor(gear)) |>
    scale_fill_manual(values = c("white", "grey70", "grey30")) |>
    scale_color_manual(values = c("red", "darkgreen", "blue"))
  sc <- train_scales(p)
  expect_identical(sc$fill$colors, c("white", "grey70", "grey30"))
  expect_identical(sc$color$colors, c("red", "darkgreen", "blue"))
  # one variable, one title, the same keys: one legend whose keys carry both
  g <- .legend_guides(sc)
  expect_length(g, 1L)
  expect_identical(g[[1]]$kind, "merged")
  expect_identical(g[[1]]$sc$fills, c("white", "grey70", "grey30"))
  expect_identical(g[[1]]$sc$cols, c("red", "darkgreen", "blue"))
  expect_true(g[[1]]$sc$outlined)
  # the bars are filled by the fill scale and outlined by the colour scale
  svg <- plot_svg(p)
  expect_match(svg, 'fill="#4d4d4d"', fixed = TRUE)
  expect_match(svg, 'stroke="#0000ff"', fixed = TRUE)
  expect_false(grepl('fill="#0000ff"', svg, fixed = TRUE))
})

test_that("a fill scale does not reach a colour mapping (as ggplot2)", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    scale_fill_manual(values = c("red", "blue", "green"))
  sc <- train_scales(p)
  expect_null(sc$fill)
  expect_false(identical(sc$color$colors, c("red", "blue", "green")))
})

test_that("colour and fill legends merge only on the same title and keys", {
  base <- vplot(mtcars) |>
    mark_bar(x = factor(cyl), fill = factor(gear), color = factor(gear))
  expect_identical(guide_kinds(base), "merged")
  # another title keeps them apart
  expect_identical(
    guide_kinds(base |> labs(fill = "Gears")),
    c("color_discrete", "color_discrete")
  )
  # so do other breaks
  expect_length(
    guide_kinds(base |> scale_fill_discrete(breaks = c("3", "4"))),
    2L
  )
  # and another variable
  other <- vplot(mtcars) |>
    mark_boxplot(
      x = factor(cyl),
      y = mpg,
      fill = factor(cyl),
      color = factor(am)
    )
  expect_length(guide_kinds(other), 2L)
})

test_that("a merged colour + fill + shape key keeps every encoding", {
  p <- vplot(mtcars) |>
    mark_point(
      x = wt,
      y = mpg,
      fill = factor(cyl),
      color = factor(cyl),
      shape = factor(cyl)
    ) |>
    scale_color_manual(values = c("black", "grey40", "grey70"))
  g <- .legend_guides(train_scales(p))
  expect_length(g, 1L)
  expect_identical(g[[1]]$sc$cols, c("black", "grey40", "grey70"))
  expect_length(unique(g[[1]]$sc$fills), 3L)
  expect_length(g[[1]]$sc$shapes, 3L)
})

test_that("a merged legend keeps a filled mark's constant outline (#243)", {
  p <- vplot(mtcars) |>
    mark_bar(
      x = factor(gear),
      fill = factor(gear),
      alpha = factor(gear),
      color = "black"
    )
  g <- suppressWarnings(.legend_guides(train_scales(p)))
  expect_length(g, 1L)
  expect_identical(g[[1]]$sc$cols, rep("black", 3))
  expect_true(g[[1]]$sc$outlined)
  grob <- .merged_key_grob(g[[1]]$sc, 1L, list(key = 5), NULL, list())
  expect_identical(grob@gp@col, "black")
})

test_that("interactive legend keys stay unique with two discrete legends", {
  d <- data.frame(x = c("a", "b", "a", "b"), y = 1:4, g = c("p", "q", "q", "p"))
  # a lone fill keys "fill:<level>", so its entries name their aesthetic
  lone <- vplot(d) |>
    mark_bar(x = x, y = y, fill = x, stat = "identity", data_id = x)
  expect_identical(train_scales(lone)$fill$series_aes, "fill")
  svg <- plot_svg(lone)
  expect_match(svg, "legend:fill:a", fixed = TRUE)
  expect_false(grepl("legend:color:", svg, fixed = TRUE))
  m <- scene_model_of(lone)$elements
  expect_setequal(
    unlist(lapply(m$meta, function(x) x$legend)),
    c("fill:a", "fill:b")
  )
  # beside a separate colour legend, the fill keys are "fill:<level>"
  both <- vplot(d) |>
    mark_bar(x = x, y = y, fill = x, color = g, stat = "identity", data_id = x)
  svg <- plot_svg(both)
  expect_match(svg, "legend:fill:a", fixed = TRUE)
  expect_match(svg, "legend:color:p", fixed = TRUE)
  m <- scene_model_of(both)$elements
  legend <- unlist(lapply(m$meta, function(x) x$legend))
  expect_true(all(c("fill:a", "color:p") %in% legend))
  # merged (one variable): one set of "color:<level>" keys
  same <- vplot(d) |>
    mark_bar(x = x, y = y, fill = x, color = x, stat = "identity", data_id = x)
  svg <- plot_svg(same)
  expect_match(svg, "legend:color:a", fixed = TRUE)
  expect_false(grepl("legend:fill:", svg, fixed = TRUE))
})

test_that("guides(fill =) and lims(fill =) reach the fill scale", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, fill = factor(gear), color = factor(am)) |>
    guides(fill = "none")
  expect_identical(guide_kinds(p), "color_discrete")
  expect_identical(.legend_guides(train_scales(p))[[1]]$sc$name, "factor(am)")
  l <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, fill = hp, color = hp) |>
    lims(fill = c(0, 400))
  sc <- train_scales(l)
  expect_identical(sc$fill$range, c(0, 400))
  expect_identical(sc$color$range, range(mtcars$hp))
})

test_that("a plot with both scales round-trips through the spec", {
  p <- vplot(mtcars) |>
    mark_bar(x = factor(cyl), fill = factor(gear), color = factor(gear)) |>
    scale_fill_brewer(palette = "Set2") |>
    scale_color_manual(values = c("red", "darkgreen", "blue")) |>
    labs(fill = "Gears", color = "Gears")
  s1 <- as_spec(p)
  p2 <- from_spec(s1)
  s2 <- as_spec(p2)
  expect_identical(
    s1[setdiff(names(s1), "data")],
    s2[setdiff(names(s2), "data")]
  )
  expect_setequal(
    vapply(s1$scales, function(s) s$aesthetic, ""),
    c("fill", "color")
  )
  expect_identical(p2@labels$fill, "Gears")
  expect_identical(train_scales(p2)$fill$colors, train_scales(p)$fill$colors)
  expect_identical(train_scales(p2)$color$colors, c("red", "darkgreen", "blue"))
})

# scale_*_brewer() / scale_*_distiller() draw real ColorBrewer palettes (via
# scales::pal_brewer()), not only the hcl.pals() names.

brewer_names <- c(
  "Blues",
  "BuGn",
  "BuPu",
  "GnBu",
  "Greens",
  "Greys",
  "Oranges",
  "OrRd",
  "PuBu",
  "PuBuGn",
  "PuRd",
  "Purples",
  "RdPu",
  "Reds",
  "YlGn",
  "YlGnBu",
  "YlOrBr",
  "YlOrRd",
  "BrBG",
  "PiYG",
  "PRGn",
  "PuOr",
  "RdBu",
  "RdGy",
  "RdYlBu",
  "RdYlGn",
  "Spectral",
  "Accent",
  "Dark2",
  "Paired",
  "Pastel1",
  "Pastel2",
  "Set1",
  "Set2",
  "Set3"
)

test_that("scale_color_brewer() accepts Set1 (the reported repro)", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    scale_color_brewer(palette = "Set1")
  expect_no_error(vellum::as_vellum_scene(p))
  expect_identical(
    train_scales(p)$color$colors,
    c("#E41A1C", "#377EB8", "#4DAF4A")
  )
})

test_that("every ColorBrewer palette compiles with k distinct colours", {
  d <- data.frame(x = 1:5, y = 1:5, g = letters[1:5])
  for (pal in brewer_names) {
    for (k in c(3L, 5L)) {
      dk <- d[seq_len(k), ]
      pc <- vplot(dk) |>
        mark_point(x = x, y = y, color = g) |>
        scale_color_brewer(palette = pal)
      pf <- vplot(dk) |>
        mark_bar(x = g, y = y, fill = g) |>
        scale_fill_brewer(palette = pal)
      expect_no_error(vellum::as_vellum_scene(pc))
      expect_no_error(vellum::as_vellum_scene(pf))
      cols <- train_scales(pc)$color$colors
      expect_identical(cols, scales::pal_brewer(palette = pal)(k), info = pal)
      expect_length(unique(cols), k)
      expect_identical(train_scales(pf)$fill$colors, cols, info = pal)
    }
  }
})

test_that("ColorBrewer names match loosely; type/palette index and direction", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  set1 <- train_scales(
    base |> scale_color_brewer(palette = "Set1")
  )$color$colors
  expect_identical(
    train_scales(base |> scale_color_brewer(palette = "set 1"))$color$colors,
    set1
  )
  expect_identical(
    train_scales(
      base |> scale_color_brewer(type = "qual", palette = 6)
    )$color$colors,
    set1
  )
  expect_identical(
    train_scales(
      base |> scale_color_brewer(palette = "Set1", direction = -1)
    )$color$colors,
    rev(set1)
  )
  expect_snapshot(error = TRUE, {
    scale_color_brewer(base, type = "qual", palette = 99)
    scale_color_brewer(base, palette = "Set1", direction = 2)
  })
})

test_that("more levels than a ColorBrewer palette has recycle with a warning", {
  d <- data.frame(x = 1:10, y = 1:10, g = letters[1:10])
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = g) |>
    scale_color_brewer(palette = "Set2")
  expect_warning(cols <- train_scales(p)$color$colors, "at most 8")
  expect_length(cols, 10)
})

test_that("scale_*_distiller() interpolates the ColorBrewer ramp", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  for (pal in c("Spectral", "RdBu", "YlOrRd", "Set1")) {
    p <- base |> scale_color_distiller(palette = pal)
    expect_no_error(vellum::as_vellum_scene(p))
    pal256 <- train_scales(p)$color$pal256
    stops <- rev(scales::pal_brewer(palette = pal)(7))
    expect_identical(toupper(pal256[c(1, 256)]), stops[c(1, 7)], info = pal)
  }
  up <- train_scales(
    base |> scale_color_distiller(palette = "Blues", direction = 1)
  )
  expect_identical(toupper(up$color$pal256[1]), "#EFF3FF")
  pf <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, fill = hp, shape = "circle") |>
    scale_fill_distiller(palette = "PuOr")
  expect_no_error(vellum::as_vellum_scene(pf))
})

test_that("hcl.pals() names still work in the brewer/distiller scales", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  p <- base |> scale_color_brewer(palette = "Dark 3")
  expect_no_error(vellum::as_vellum_scene(p))
  expect_identical(
    train_scales(p)$color$colors,
    grDevices::hcl.colors(3, "Dark 3")
  )
  pc <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_distiller(palette = "Batlow")
  expect_identical(
    train_scales(pc)$color$pal256,
    train_scales(
      vplot(mtcars) |>
        mark_point(x = wt, y = mpg, color = hp) |>
        scale_color_continuous(palette = "Batlow")
    )$color$pal256
  )
})

test_that("scale_color_discrete() also accepts a ColorBrewer-only name", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    scale_color_discrete(palette = "Paired")
  expect_identical(
    train_scales(p)$color$colors,
    scales::pal_brewer(palette = "Paired")(3)
  )
})

test_that("a brewer scale survives spec serialization", {
  skip_if_not_installed("jsonlite")
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    scale_color_brewer(palette = "Set1")
  rt <- spec_from_json(spec_to_json(p), data = mtcars)
  expect_identical(train_scales(rt)$color$colors, train_scales(p)$color$colors)
})

# lims()/xlim()/ylim(): shortcuts that declare a scale carrying only its limits.

test_that("xlim()/ylim() set a continuous position window", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> xlim(0, 6)
  b <- vellumplot:::.build_panels(p)
  # expanded 5% around c(0, 6)
  expect_equal(b$scales$x$domain, scales::expand_range(c(0, 6), mul = 0.05))

  p2 <- cars_pts() |> ylim(10, 35)
  b2 <- build_panels(p2)
  expect_equal(b2$scales$y$domain, scales::expand_range(c(10, 35), mul = 0.05))
})

test_that("lims() dispatches per named aesthetic", {
  p <- cars_pts() |> lims(x = c(0, 6), y = c(10, 35))
  b <- build_panels(p)
  expect_equal(b$scales$x$domain, scales::expand_range(c(0, 6), mul = 0.05))
  expect_equal(b$scales$y$domain, scales::expand_range(c(10, 35), mul = 0.05))
})

test_that("a character xlim sets discrete levels (order/subset)", {
  df <- data.frame(g = c("a", "b", "c"), y = c(1, 2, 3))
  p <- vplot(df) |> mark_bar(x = g, y = y) |> xlim("c", "a")
  # the "b" row is outside the levels: removed with a warning
  expect_warning(b <- build_panels(p), "Removed 1 row")
  expect_equal(b$scales$x$labels, c("c", "a"))
})

test_that("a descending continuous limit reverses the axis", {
  p <- cars_pts() |> xlim(6, 0)
  b <- build_panels(p)
  expect_gt(b$scales$x$domain[1], b$scales$x$domain[2])
})

test_that("a bar's zero baseline does not un-reverse a descending user limit", {
  # mark_bar forces include_zero; range(c(rng, 0)) used to sort ascending and
  # cancel the reverse. Explicit limits must win, order preserved.
  df <- data.frame(g = c("a", "b", "c"), y = c(3, 1, 2))
  p <- vplot(df) |> mark_bar(x = g, y = y) |> ylim(10, 0)
  b <- build_panels(p)
  expect_gt(b$scales$y$domain[1], b$scales$y$domain[2]) # stays descending
})

test_that("continuous limits must be length 2, and lims args must be named", {
  expect_error(
    cars_pts() |> xlim(1, 2, 3),
    "length-2"
  )
  expect_error(
    cars_pts() |> lims(c(0, 1)),
    "named"
  )
})

test_that("a plot with limits still renders", {
  expect_renders(vplot(mtcars) |> mark_point(x = wt, y = mpg) |> xlim(0, 6))
})

# Input validation turns cryptic low-level failures / silent misbehaviour
# into clear errors.

# --- continuous scale limits / range must be length-2 -------------------

test_that("scale_x/y_continuous(limits=) rejects a non-length-2 vector", {
  p <- cars_pts()
  expect_error(
    scale_x_continuous(p, limits = c(1, 2, 3)),
    "length-2"
  )
  expect_error(
    scale_y_continuous(p, limits = 5),
    "length-2"
  )
})

test_that("scale_x/y_continuous(limits=) must be numbers, NA or a function", {
  p <- cars_pts()
  expect_snapshot(error = TRUE, {
    scale_x_continuous(p, limits = c("a", "b"))
    scale_y_continuous(p, limits = as.Date(c("2020-01-01", "2020-02-01")))
  })
  # an NA end, or both, is taken from the data
  expect_equal(
    train_scales(scale_x_continuous(p, limits = c(NA, 10)))$x$data_range,
    c(min(mtcars$wt), 10)
  )
  expect_equal(
    train_scales(scale_x_continuous(p, limits = c(NA, NA)))$x$data_range,
    range(mtcars$wt)
  )
})

test_that("a function as continuous limits maps the trained range", {
  p <- cars_pts()
  seen <- NULL
  x <- build_panels(
    scale_x_continuous(p, limits = function(r) {
      seen <<- r
      c(0, r[2] * 2)
    })
  )$scales$x
  expect_equal(seen, range(mtcars$wt))
  expect_equal(x$data_range, c(0, max(mtcars$wt) * 2))
  # the range a stat trains: a histogram's counts on y
  h <- vplot(data.frame(v = c(1, 1, 2, 3))) |>
    mark_histogram(x = v, binwidth = 1) |>
    scale_y_continuous(limits = function(r) c(0, r[2] + 1))
  expect_equal(build_panels(h)$scales$y$data_range, c(0, 3))
  # on a transformed axis it sees and returns data units
  y <- build_panels(
    scale_y_log10(p, limits = function(r) c(r[1] / 10, r[2]))
  )$scales$y
  expect_equal(y$data_range, c(min(mtcars$mpg) / 10, max(mtcars$mpg)))
  expect_snapshot(
    build_panels(scale_x_continuous(p, limits = function(r) "a")),
    error = TRUE
  )
  # the scales trained outside a panel build (an animation's frozen scales)
  # call it too
  expect_equal(
    train_scales(scale_x_continuous(p, limits = function(r) {
      c(0, 10)
    }))$x$data_range,
    c(0, 10)
  )
})

test_that("a function as limits maps each free panel's own range, as ggplot2", {
  seen <- list()
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~cyl, scales = "free_x") |>
    scale_x_continuous(limits = function(r) {
      seen[[length(seen) + 1L]] <<- r
      c(0, r[2])
    })
  panels <- build_panels(p)$panels
  by_cyl <- lapply(split(mtcars$wt, mtcars$cyl), range)
  for (i in seq_along(panels)) {
    expect_equal(panels[[i]]$x_sc$data_range, c(0, by_cyl[[i]][2]))
  }
  for (r in by_cyl) {
    expect_true(any(vapply(seen, function(s) isTRUE(all.equal(s, r)), NA)))
  }
  # a histogram bins each panel over its own limits
  h <- vplot(mtcars) |>
    mark_histogram(x = wt, bins = 5) |>
    facet_wrap(~cyl, scales = "free_x") |>
    scale_x_continuous(limits = function(r) r + c(-1, 1))
  bins <- lapply(build_panels(h)$panels, function(p) as.numeric(p$bin_range$x))
  expect_equal(bins, unname(lapply(by_cyl, function(r) r + c(-1, 1))))
})

test_that("a function as limits drops each free panel's rows outside them before the stat, as ggplot2", {
  skip_if_not_installed("ggplot2")
  lf <- function(r) c(r[1] + 1, r[2])
  for (facet in c("wrap", "grid")) {
    p <- vplot(mtcars) |> mark_density(x = mpg)
    g <- ggplot2::ggplot(mtcars, ggplot2::aes(mpg)) + ggplot2::geom_density()
    if (facet == "wrap") {
      p <- facet_wrap(p, ~cyl, scales = "free_x")
      g <- g + ggplot2::facet_wrap(~cyl, scales = "free_x")
    } else {
      p <- facet_grid(p, am ~ cyl, scales = "free_x")
      g <- g + ggplot2::facet_grid(am ~ cyl, scales = "free_x")
    }
    p <- scale_x_continuous(p, limits = lf)
    g <- g + ggplot2::scale_x_continuous(limits = lf)
    # the rows below each panel's limits are removed, and counted
    expect_warning(
      panels <- build_panels(p)$panels,
      "Removed 6 rows"
    )
    theirs <- suppressWarnings(ggplot2::layer_data(g))
    for (i in seq_along(panels)) {
      expect_equal(
        panels[[i]]$resolved[[1]]$values$y,
        theirs$y[theirs$PANEL == i],
        tolerance = 1e-6,
        info = paste(facet, "panel", i)
      )
    }
  }
})

test_that("a function as limits drops the rows outside its limits for the data range before the stat, as ggplot2", {
  skip_if_not_installed("ggplot2")
  seen <- list()
  lf <- function(r) {
    seen[[length(seen) + 1L]] <<- r
    c(r[1] + 2, r[2])
  }
  facets <- list(
    none = list(identity, NULL),
    wrap = list(
      function(p) facet_wrap(p, ~cyl, scales = "free_x"),
      ggplot2::facet_wrap(~cyl, scales = "free_x")
    ),
    grid = list(
      function(p) facet_grid(p, am ~ cyl, scales = "free_x"),
      ggplot2::facet_grid(am ~ cyl, scales = "free_x")
    )
  )
  for (nm in names(facets)) {
    seen <- list()
    p <- vplot(mtcars) |>
      mark_smooth(x = wt, y = mpg, method = "lm", formula = y ~ x) |>
      facets[[nm]][[1]]() |>
      scale_y_continuous(limits = lf)
    built <- suppressWarnings(build_panels(p))
    # first on mpg's own range, which removes the rows below 12.4 before the
    # fit
    expect_equal(seen[[1]], range(mtcars$mpg), info = nm)
    g <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
      ggplot2::geom_smooth(method = "lm", formula = y ~ x) +
      facets[[nm]][[2]] +
      ggplot2::scale_y_continuous(limits = lf)
    gb <- suppressWarnings(ggplot2::ggplot_build(g))
    # then on the fitted range, for the axis
    expect_equal(
      built$scales$y$data_range,
      gb$layout$panel_scales_y[[1]]$get_limits(),
      tolerance = 1e-6,
      info = nm
    )
    theirs <- gb$data[[1]]
    for (i in seq_along(built$panels)) {
      expect_equal(
        built$panels[[i]]$resolved[[1]]$values$y,
        theirs$y[theirs$PANEL == i],
        tolerance = 1e-6,
        info = paste(nm, "panel", i)
      )
    }
  }
})

test_that("a function as limits removes the elements outside its final limits after the stat, as ggplot2", {
  skip_if_not_installed("ggplot2")
  # the drawn elements and the "after the stat" count of a plot
  ours <- function(p) {
    w <- character()
    b <- withCallingHandlers(
      build_panels(p),
      warning = function(x) {
        w <<- c(w, conditionMessage(x))
        invokeRestart("muffleWarning")
      }
    )
    drawn <- sum(vapply(
      b$panels,
      function(pn) sum(!is.na(pn$resolved[[1]]$values$y)),
      integer(1)
    ))
    late <- regmatches(
      w,
      regexpr(
        "[0-9]+(?= rows? containing values outside the scale range after)",
        w,
        perl = TRUE
      )
    )
    list(drawn = drawn, late = as.integer(late %||% 0L))
  }
  theirs <- function(g) {
    d <- suppressWarnings(ggplot2::layer_data(g))
    y <- if ("ymax" %in% names(d)) d$ymax else d$y
    sum(is.finite(d$x) & is.finite(y))
  }
  half <- function(r) c(0, r[2] / 2)
  lf <- function(r) c(r[1] + 2, r[2])
  free <- function(p) facet_wrap(p, ~cyl, scales = "free_x")
  gfree <- ggplot2::facet_wrap(~cyl, scales = "free_x")
  cases <- list(
    histogram = list(
      vplot(mtcars) |> mark_histogram(x = mpg, bins = 8),
      ggplot2::ggplot(mtcars, ggplot2::aes(mpg)) +
        ggplot2::geom_histogram(bins = 8),
      half,
      3L
    ),
    points = list(
      vplot(mtcars) |> mark_point(x = wt, y = mpg),
      ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point(),
      lf,
      6L
    )
  )
  for (nm in names(cases)) {
    cs <- cases[[nm]]
    for (facet in c("fixed", "free")) {
      p <- cs[[1]]
      g <- cs[[2]]
      if (facet == "free") {
        p <- free(p)
        g <- g + gfree
      }
      got <- ours(scale_y_continuous(p, limits = cs[[3]]))
      want <- theirs(g + ggplot2::scale_y_continuous(limits = cs[[3]]))
      info <- paste(nm, facet)
      expect_identical(got$drawn, want, info = info)
      if (facet == "fixed") {
        expect_identical(got$late, cs[[4]], info = info)
      }
    }
  }
})

test_that("a limits function on a reversed scale sees its range high to low, as ggplot2", {
  seen <- NULL
  b <- build_panels(
    vplot(mtcars) |>
      mark_point(x = mpg, y = wt) |>
      scale_x_reverse(limits = function(r) {
        seen <<- r
        c(r[1] + 1, r[2])
      })
  )
  expect_identical(seen, rev(range(mtcars$mpg)))
  expect_equal(b$scales$x$data_range, c(10.4, 34.9))
})

test_that("summary() shows a function as limits", {
  withr::local_options(cli.width = 200)
  out <- cli::cli_fmt(summary(
    cars_pts() |> scale_x_continuous(limits = function(r) r)
  ))
  expect_match(out, "domain[<function>]", fixed = TRUE, all = FALSE)
})

test_that("date and time position scales reject limits that are not two values of their class", {
  p <- cars_pts()
  # a single limit, or three, gives the continuous scales' error
  expect_error(
    scale_x_time(p, limits = .new_hms(5)),
    "length-2",
    class = "rlang_error"
  )
  expect_error(
    scale_y_date(p, limits = as.Date("2020-01-01")),
    "length-2",
    class = "rlang_error"
  )
  expect_error(
    scale_x_datetime(p, limits = Sys.time() + 1:3),
    "length-2",
    class = "rlang_error"
  )
  # limits of another class, as ggplot2's date transforms refuse them
  expect_error(
    scale_x_date(p, limits = c("2020-01-01", "2020-02-01")),
    "<Date>"
  )
  expect_error(
    scale_x_datetime(p, limits = as.Date(c("2020-01-01", "2020-02-01"))),
    "<POSIXct>"
  )
  expect_error(scale_y_time(p, limits = Sys.Date() + 0:1), "times of day")
  # an NA end, and seconds on a time scale, are limits
  expect_no_error(scale_x_date(p, limits = as.Date(c("2020-01-01", NA))))
  expect_no_error(scale_x_date(p, limits = c(NA, NA)))
  expect_no_error(scale_x_time(p, limits = c(0, 3600)))
  # date-times on a time scale are their seconds since 1970, as in ggplot2
  d <- data.frame(t = .new_hms(c(3600, 30000)), v = 1:2)
  lim <- as.POSIXct(c("1970-01-01 01:00", "1970-01-01 10:00"), tz = "UTC")
  x <- .build_panels(
    vplot(d) |> mark_point(x = t, y = v) |> scale_x_time(limits = lim)
  )$scales$x
  expect_identical(x$labels[c(1, length(x$labels))], c("02:00:00", "10:00:00"))
})

test_that("date_minor_breaks steps the minor breaks of date and time axes", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(day = as.Date("2020-01-01") + 0:120, y = 1)
  p <- vplot(d) |>
    mark_line(x = day, y = y) |>
    scale_x_date(date_breaks = "1 month", date_minor_breaks = "1 week")
  x <- build_panels(p)$scales$x
  g <- ggplot2::ggplot_build(
    ggplot2::ggplot(d, ggplot2::aes(day, y)) +
      ggplot2::geom_line() +
      ggplot2::scale_x_date(
        date_breaks = "1 month",
        date_minor_breaks = "1 week"
      )
  )
  expect_equal(
    x$minor_breaks,
    as.numeric(g$layout$panel_params[[1]]$x$get_breaks_minor())
  )
  # the minor ticks of guide_axis(minor.ticks = TRUE) follow them
  expect_equal(.minor_in_domain(x), x$minor_breaks)
  # a minor break at a major one is left to the major gridline
  y <- build_panels(
    vplot(d) |>
      mark_point(x = y, y = day) |>
      scale_y_date(date_breaks = "1 month", date_minor_breaks = "1 day")
  )$scales$y
  expect_false(any(y$minor_breaks %in% y$breaks))
  days <- seq(ceiling(min(y$domain)), floor(max(y$domain)))
  expect_setequal(c(y$minor_breaks, y$breaks), days)
  # times of day step by it too
  t <- data.frame(t = .new_hms(c(3600, 30000)), y = 1:2)
  x <- build_panels(
    vplot(t) |>
      mark_point(x = t, y = y) |>
      scale_x_time(date_breaks = "2 hours", date_minor_breaks = "1 hour")
  )$scales$x
  expect_identical(x$minor_breaks, 3600 * c(1, 3, 5, 7))
  # without it, minor breaks sit midway between the breaks
  expect_null(build_panels(cars_pts())$scales$x$minor_breaks)
  # it round-trips through the JSON spec
  back <- spec_from_json(spec_to_json(p))
  expect_identical(.scale_for(back, "x")@date_minor_breaks, "1 week")
  expect_error(
    scale_x_datetime(p, date_minor_breaks = 7),
    "must be a single interval string"
  )
})

test_that("a date scale refuses an interval it cannot step by when it is built", {
  d <- data.frame(day = as.Date("2020-01-01") + 0:100, y = 1:101)
  p <- vplot(d) |> mark_line(x = day, y = y)
  expect_snapshot(error = TRUE, {
    scale_x_date(p, date_breaks = "1 fortnight")
    scale_y_date(p, date_minor_breaks = "6 hours")
    scale_x_datetime(p, date_breaks = "1 DSTday")
    scale_x_time(p, date_minor_breaks = "x mins")
    scale_x_date(p, date_breaks = 14)
    scale_x_time(p, date_breaks = 14)
  })
  # every unit the axes step by is accepted
  for (w in c("2 days", "1 week", "3 months", "10 years")) {
    expect_no_error(scale_x_date(p, date_breaks = w, date_minor_breaks = w))
  }
  for (w in c("30 secs", "15 mins", "6 hours", "1 day", "1 month")) {
    expect_no_error(scale_x_datetime(p, date_breaks = w))
    expect_no_error(scale_x_time(p, date_breaks = w))
  }
})

test_that("valid length-2 continuous limits still work", {
  p <- cars_pts() |> scale_x_continuous(limits = c(0, 6))
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that("scale_size/alpha/edge_width limits and range are validated", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, size = hp)
  expect_error(scale_size(p, limits = 5), "length-2")
  expect_error(scale_size(p, range = c(1, 2, 3)), "length-2")
  expect_error(scale_size(p, limits = c("a", "b")), "must be numeric")
  expect_error(scale_alpha(p, range = 0.5), "length-2")
  expect_error(scale_edge_width(p, limits = 1), "length-2")
  expect_error(scale_edge_alpha(p, range = c(1, 2, 3)), "length-2")
})

test_that("scale_size_area validates limits and max_size", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, size = hp)
  expect_error(scale_size_area(p, limits = c(1, 2, 3)), "length-2")
  expect_error(scale_size_area(p, max_size = c(1, 2)), "single positive")
  expect_error(scale_size_area(p, max_size = -1), "single positive")
})

test_that("the shortcut path (xlim) already-validated behaviour is unchanged", {
  p <- cars_pts()
  expect_error(xlim(p, 1, 2, 3), "length-2")
})

# Theme presets, viridis/brewer scales, gradientn, limits=, layouts.

p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
pd <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))

test_that("viridis / brewer / distiller scales render", {
  expect_no_error(svg_text(scale_color_viridis_c(p)))
  expect_no_error(svg_text(scale_color_viridis_c(p, option = "inferno")))
  expect_no_error(svg_text(scale_color_viridis_d(pd)))
  expect_no_error(svg_text(scale_fill_viridis_d(
    pd |> mark_point(x = wt, y = mpg, fill = factor(cyl))
  )))
  expect_no_error(svg_text(scale_color_brewer(pd, palette = "Set 2")))
  expect_no_error(svg_text(scale_color_distiller(p, palette = "Blues")))
  expect_no_error(svg_text(scale_colour_viridis_c(p))) # British alias
})

test_that("gradientn interpolates an n-stop ramp", {
  expect_no_error(svg_text(scale_color_gradientn(
    p,
    colours = c("navy", "white", "firebrick")
  )))
  expect_error(scale_color_gradientn(p, colours = 1:3), "colours")
})

test_that("limits= fixes the continuous colour domain", {
  b <- build_panels(scale_color_continuous(p, limits = c(50, 250)))
  expect_equal(b$scales$color$range, c(50, 250))
  expect_error(scale_color_continuous(p, limits = c(1, 2, 3)), "length-2")
})

# Output range and shape validation.

test_that("scale_alpha/size reject an out-of-bounds output range", {
  p <- cars_pts()
  expect_error(scale_alpha(p, range = c(-0.2, 1)))
  expect_error(scale_alpha(p, range = c(0, 2)))
  expect_error(scale_size(p, range = c(-1, 5)))
  expect_no_error(scale_alpha(p, range = c(0.1, 0.9)))
  expect_no_error(scale_size(p, range = c(1, 6)))
})

d <- data.frame(x = 1:10, y = 1:10, g = rep(c("a", "b"), 5))

test_that("a numeric output range rejects a non-finite bound clearly", {
  expect_error(
    vplot(d) |>
      mark_point(x = x, y = y, size = x) |>
      scale_size(range = c(NA, 4)),
    "finite"
  )
})


test_that("scale_shape rejects unknown shape names at declaration", {
  expect_error(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, shape = factor(cyl)) |>
      scale_shape(values = "pentagon"),
    "Unknown shape"
  )
})

test_that("breaks = waiver() gives the default breaks on every scale", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp, size = qsec)
  def <- build_panels(p)$scales
  w <- build_panels(
    p |>
      scale_x_continuous(breaks = waiver()) |>
      scale_y_continuous(breaks = ggplot2::waiver()) |>
      scale_color_continuous(breaks = waiver()) |>
      scale_size(breaks = waiver())
  )$scales
  expect_identical(w$x$breaks, def$x$breaks)
  expect_identical(w$y$breaks, def$y$breaks)
  expect_identical(w$color$legend_breaks, def$color$legend_breaks)
  expect_identical(w$size$legend_breaks, def$size$legend_breaks)
  # discrete, binned and date scales and the secondary axis too
  d <- vplot(mtcars) |> mark_point(x = factor(cyl), y = mpg)
  expect_identical(
    build_panels(d |> scale_x_discrete(breaks = waiver()))$scales$x$breaks,
    build_panels(d)$scales$x$breaks
  )
  expect_identical(
    build_panels(p |> scale_color_binned(breaks = waiver()))$scales$color,
    build_panels(p |> scale_color_binned())$scales$color,
    ignore_function_env = TRUE
  )
  expect_identical(
    build_panels(p |> scale_x_binned(breaks = waiver()))$scales$x$breaks,
    build_panels(p |> scale_x_binned())$scales$x$breaks
  )
  dt <- vplot(data.frame(d = as.Date("2020-01-01") + 0:99, v = 1:100)) |>
    mark_line(x = d, y = v)
  expect_identical(
    build_panels(dt |> scale_x_date(breaks = waiver()))$scales$x$breaks,
    build_panels(dt)$scales$x$breaks
  )
  sec <- function(...) {
    build_panels(
      p |> scale_y_continuous(sec.axis = sec_axis(~ . * 2, ...))
    )$scales$y$sec$breaks
  }
  expect_identical(sec(breaks = waiver()), sec())
  expect_gt(length(sec()), 0L)
})

test_that("breaks = NULL hides the breaks on every scale, as in ggplot2", {
  skip_if_not_installed("ggplot2")
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = factor(cyl), color = hp, shape = factor(am))
  sc <- build_panels(
    p |>
      scale_x_continuous(breaks = NULL) |>
      scale_y_discrete(breaks = NULL) |>
      scale_color_continuous(breaks = NULL) |>
      scale_shape(breaks = NULL)
  )$scales
  g <- ggplot2::ggplot_build(
    ggplot2::ggplot(mtcars, ggplot2::aes(wt, factor(cyl))) +
      ggplot2::geom_point() +
      ggplot2::scale_x_continuous(breaks = NULL) +
      ggplot2::scale_y_discrete(breaks = NULL)
  )$layout$panel_params[[1]]
  # position axes: no ticks or labels (and so no grid lines)
  expect_length(sc$x$breaks, 0L)
  expect_length(sc$x$labels, 0L)
  expect_length(g$x$breaks, 0L)
  expect_length(sc$y$breaks, 0L)
  expect_true(all(is.na(g$y$breaks)))
  # the axes keep their range and mapping
  def <- build_panels(p)$scales
  expect_equal(sc$x$domain, def$x$domain)
  expect_equal(sc$x$map(3), def$x$map(3))
  # legend scales: no legend, as ggplot2 drops it, but the marks keep the
  # mapping
  expect_true(sc$color$no_guide)
  expect_true(sc$shape$no_guide)
  expect_identical(sc$color$map(150), def$color$map(150))
  s <- layout_scene(
    p |> scale_color_continuous(breaks = NULL) |> scale_shape(breaks = NULL)
  )
  expect_false(any(c("hp", "factor(am)") %in% drawn_text(s)$label))
  # date, binned and secondary axes too
  dt <- vplot(data.frame(d = as.Date("2020-01-01") + 0:99, v = 1:100)) |>
    mark_line(x = d, y = v)
  expect_length(
    build_panels(dt |> scale_x_date(breaks = NULL))$scales$x$breaks,
    0L
  )
  q <- cars_pts()
  expect_length(
    build_panels(q |> scale_x_binned(breaks = NULL))$scales$x$breaks,
    0L
  )
  sec <- build_panels(
    q |> scale_y_continuous(sec.axis = sec_axis(~ . * 2, breaks = NULL))
  )$scales$y
  expect_length(sec$sec$breaks, 0L)
  expect_gt(length(sec$breaks), 0L)
  dup <- build_panels(
    q |> scale_y_continuous(breaks = NULL, sec.axis = dup_axis())
  )$scales$y
  expect_length(dup$sec$breaks, 0L)
  # omitting breaks, or waiver(), still computes them
  expect_identical(
    build_panels(q |> scale_x_continuous())$scales$x$breaks,
    build_panels(q)$scales$x$breaks
  )
})

test_that("hidden breaks survive the JSON round trip and reach Vega-Lite", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_x_continuous(breaks = NULL) |>
    scale_y_continuous() |>
    scale_color_continuous(breaks = NULL)
  json <- spec_to_json(p)
  if (rlang::is_installed("jsonvalidate")) {
    validator <- getExportedValue("jsonvalidate", "json_validator")
    v <- validator(spec_schema(as = "path"), engine = "ajv")
    expect_true(v(json))
  }
  back <- spec_from_json(json, data = mtcars)
  by_aes <- function(spec, a) {
    Filter(function(s) identical(s@aesthetic, a), spec@scales)[[1]]@breaks
  }
  expect_false(by_aes(back, "x"))
  expect_null(by_aes(back, "y"))
  expect_false(by_aes(back, "color"))
  expect_length(build_panels(back)$scales$x$breaks, 0L)
  vl <- spec_to_vegalite(p)
  expect_identical(vl$encoding$x$axis$values, list())
  expect_true("legend" %in% names(vl$encoding$color))
  expect_null(vl$encoding$color$legend)
  expect_null(vl$encoding$y$axis)
})

test_that("sec_axis(guide = ) and dup_axis(guide = ) take a guide_axis() or \"none\"", {
  expect_identical(
    sec_axis(~ . * 2, guide = guide_axis(angle = 90))@own_guide$angle,
    90
  )
  expect_identical(dup_axis(guide = guide_none())@own_guide, "none")
  expect_identical(dup_axis(guide = "none")@own_guide, "none")
  # the default (waiver()) and NULL leave the guide to be derived
  expect_null(sec_axis(~ . * 2, guide = waiver())@own_guide)
  expect_null(dup_axis(guide = NULL)@own_guide)
  expect_error(sec_axis(~ . * 2, guide = guide_legend()), "guide_axis")
  # it wins over the guide a dup_axis() derives from its scale
  sc <- train_scales(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      scale_x_continuous(
        guide = guide_axis(minor.ticks = TRUE),
        sec.axis = dup_axis(guide = guide_axis(angle = 45))
      )
  )$x
  expect_identical(sc$sec$axis_guide$angle, 45)
  expect_false(isTRUE(sc$sec$axis_guide$minor.ticks))
  expect_true(sc$axis_guide$minor.ticks)
})
