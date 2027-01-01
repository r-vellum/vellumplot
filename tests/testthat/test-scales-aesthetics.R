# Size, alpha, linetype and shape scales, identity scales, and the breaks
# argument on every scale.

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

test_that("the not-enough-values error counts levels and names the manual scale", {
  d <- data.frame(x = 1:3, y = 1:3, g = c("a", "b", "c"))
  shp <- vplot(d) |>
    mark_point(x = x, y = y, shape = g) |>
    scale_shape_manual(values = c(1, 2))
  err <- tryCatch(train_scales(shp), error = function(e) e)
  msg <- cli::ansi_strip(conditionMessage(err))
  expect_match(msg, "3\\s+shape\\s+levels\\s+\\(2\\s+available\\)")
  expect_match(msg, "scale_shape_manual\\(values=\\)")
  lty <- vplot(d) |>
    mark_line(x = x, y = y, linetype = g) |>
    scale_linetype_manual(values = c("solid", "dashed"))
  err <- tryCatch(train_scales(lty), error = function(e) e)
  msg <- cli::ansi_strip(conditionMessage(err))
  expect_match(msg, "3\\s+linetype\\s+levels")
  expect_match(msg, "scale_linetype_manual\\(values=\\)")
  expect_error(
    .not_enough_abort("shapes", "shape", "scale_shape_manual(values=)", 1, 0),
    "1\\s+shape\\s+level\\s.*at\\s+least\\s+1\\s+shape\\s+via"
  )
})

test_that("manual shapes, sizes, opacities and line types named by their breaks still need one per level", {
  d <- data.frame(x = 1:3, y = 1:3, g = c("a", "b", "c"))
  b <- c("a", "b", "c")
  pt <- function(...) vplot(d) |> mark_point(x = x, y = y, ...)
  ln <- function(...) vplot(d) |> mark_line(x = x, y = y, group = 1, ...)
  short <- list(
    shape = pt(shape = g) |> scale_shape_manual(values = c(1, 2), breaks = b),
    size = pt(size = g) |> scale_size_manual(values = c(1, 2), breaks = b),
    alpha = pt(alpha = g) |>
      scale_alpha_manual(values = c(0.2, 0.5), breaks = b),
    linetype = ln(linetype = g) |>
      scale_linetype_manual(values = c(1, 2), breaks = b),
    linewidth = ln(linewidth = g) |>
      scale_linewidth_manual(values = c(1, 2), breaks = b)
  )
  for (aes in names(short)) {
    expect_error(
      train_scales(short[[aes]]),
      paste0("3\\s+", aes, "\\s+levels\\s+\\(2\\s+available\\)"),
      info = aes
    )
  }
  # as in ggplot2, the count is of the data's levels, not of the breaks:
  # two values for two levels do, with a third break
  two <- vplot(d[1:2, ]) |>
    mark_point(x = x, y = y, shape = g) |>
    scale_shape_manual(values = c(1, 2), breaks = b)
  expect_identical(
    unname(train_scales(two)$shape$map(c("a", "b"))),
    c("circle open", "triangle open")
  )
  # enough values with fewer breaks: the level no break names takes na.value
  ok <- pt(size = g) |>
    scale_size_manual(values = c(1, 2, 3), breaks = c("a", "b"))
  expect_no_error(suppressWarnings(train_scales(ok)))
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
