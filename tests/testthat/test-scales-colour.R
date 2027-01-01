# Colour and fill scales: palettes, manual and gradient ramps, split colour
# and fill scales, and ColorBrewer.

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

test_that("too few unnamed manual colours abort instead of repeating a colour", {
  d <- data.frame(x = 1:3, y = 1:3, g = c("a", "b", "c"))
  pt <- vplot(d) |> mark_point(x = x, y = y, color = g)
  expect_error(
    train_scales(pt |> scale_color_manual(values = c("red", "blue"))),
    "Not enough colours.*2 available"
  )
  expect_error(
    train_scales(pt |> scale_color_discrete(palette = c("red", "blue"))),
    "Not enough colours"
  )
  bar <- vplot(d) |> mark_bar(x = g, y = y, fill = g)
  expect_error(
    train_scales(bar |> scale_fill_manual(values = c("red", "blue"))),
    "3\\s+fill\\s+levels"
  )
  # enough colours, or colours named by level, keep working
  three <- train_scales(
    pt |> scale_color_manual(values = c("red", "blue", "green"))
  )
  expect_identical(three$color$colors, c("red", "blue", "green"))
  named <- train_scales(
    pt |> scale_color_manual(values = c(a = "red", b = "blue"))
  )
  expect_identical(named$color$colors[1:2], c("red", "blue"))
})

test_that("the too-few-colours error names the arguments that take colours, not a missing function", {
  d <- data.frame(x = 1:3, y = 1:3, g = c("a", "b", "c"))
  err <- tryCatch(
    train_scales(
      vplot(d) |>
        mark_point(x = x, y = y, color = g) |>
        scale_color_discrete(palette = c("red", "blue"))
    ),
    error = function(e) e
  )
  msg <- cli::ansi_strip(conditionMessage(err))
  expect_match(msg, "`values`\\s+or\\s+`palette`")
  expect_no_match(msg, "_manual")
  # the error is the scale's: no internal helper in its header
  expect_null(conditionCall(err))
})

test_that("manual colours named by their breaks still need one colour per level", {
  d <- data.frame(x = 1:3, y = 1:3, g = c("a", "b", "c"))
  pt <- vplot(d) |> mark_point(x = x, y = y, color = g)
  expect_error(
    train_scales(
      pt |> scale_color_manual(values = c("red", "blue"), breaks = c("a", "b"))
    ),
    "Not enough colours.*3.*2 available"
  )
  # enough colours with fewer breaks: the level no break names is na.value
  ok <- train_scales(
    pt |>
      scale_color_manual(
        values = c("red", "blue", "green", "black"),
        breaks = c("a", "b")
      )
  )$color
  expect_identical(ok$map(c("a", "b")), c("red", "blue"))
})

test_that("unused levels kept by drop = FALSE need manual colours too", {
  d <- data.frame(
    x = 1:3,
    y = 1:3,
    g = factor(c("a", "b", "c"), levels = c("a", "b", "c", "z"))
  )
  pt <- vplot(d) |> mark_point(x = x, y = y, color = g)
  expect_error(
    train_scales(
      pt |>
        scale_color_manual(values = c("red", "blue", "green"), drop = FALSE)
    ),
    "4\\s+color\\s+levels"
  )
  expect_no_error(
    train_scales(pt |> scale_color_manual(values = c("red", "blue", "green")))
  )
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

test_that("aesthetics = gives colour and fill one scale and one legend", {
  p <- vplot(mtcars) |>
    mark_point(
      x = wt,
      y = mpg,
      color = factor(cyl),
      fill = factor(cyl),
      shape = "circle filled"
    ) |>
    scale_colour_manual(
      values = c("red", "green", "blue"),
      name = "Cylinders",
      aesthetics = c("colour", "fill")
    )
  aes <- vapply(p@scales, function(s) s@aesthetic, "")
  expect_setequal(aes, c("color", "fill"))
  sc <- train_scales(p)
  lv <- factor(c(4, 6, 8))
  expect_identical(sc$color$map(lv), sc$fill$map(lv))
  expect_identical(sc$fill$name, "Cylinders")
  # the same title and keys: the two legends merge into one
  expect_length(vellumplot:::.legend_guides(sc), 1L)
  # one scale for each, through the JSON round trip
  back <- spec_from_json(spec_to_json(p))
  expect_equal(back@scales, p@scales)
})

test_that("colour and fill linked by aesthetics = train on the values of both", {
  d <- data.frame(
    x = 1:4,
    y = 1:4,
    a = c("a", "b", "a", "b"),
    b = c("b", "c", "b", "c")
  )
  base <- vplot(d) |>
    mark_point(x = x, y = y, colour = a, fill = b, shape = "circle filled")
  p <- base |> scale_colour_hue(aesthetics = c("colour", "fill"))
  expect_identical(p@scales[[1]]@aesthetics, c("color", "fill"))
  sc <- train_scales(p)
  expect_identical(sc$color$levels, c("a", "b", "c"))
  expect_identical(sc$fill$levels, c("a", "b", "c"))
  # level b has one colour in both
  expect_identical(sc$color$map("b"), sc$fill$map("b"))
  # two titles, two legends; one title, one legend
  expect_length(vellumplot:::.legend_guides(sc), 2L)
  sc <- train_scales(p |> labs(colour = "g", fill = "g"))
  expect_length(vellumplot:::.legend_guides(sc), 1L)
  # the link survives the JSON round trip and reaches Vega-Lite as one domain
  back <- spec_from_json(spec_to_json(p), data = d)
  expect_identical(back@scales[[1]]@aesthetics, c("color", "fill"))
  expect_identical(spec_to_json(back), spec_to_json(p))
  vl <- spec_to_vegalite(p)
  expect_identical(vl$encoding$stroke$scale$domain, c("a", "b", "c"))
  expect_identical(vl$encoding$fill$scale$domain, c("a", "b", "c"))
  # a later fill scale unlinks fill: each trains on its own values again
  q <- p |> scale_fill_viridis_d()
  expect_null(q@scales[[1]]@aesthetics)
  expect_null(q@scales[[2]]@aesthetics)
  sc <- train_scales(q)
  expect_identical(sc$color$levels, c("a", "b"))
  expect_identical(sc$fill$levels, c("b", "c"))
  # an unlinked plot trains each apart
  sc <- train_scales(base)
  expect_identical(sc$color$levels, c("a", "b"))
})

test_that("colour and fill linked by aesthetics = pool their continuous ranges", {
  d <- data.frame(x = 1:4, y = 1:4, u = 1:4, w = c(10, 20, 30, 40))
  p <- vplot(d) |>
    mark_point(x = x, y = y, colour = u, fill = w, shape = "circle filled") |>
    scale_colour_gradient(aesthetics = c("colour", "fill"))
  sc <- train_scales(p)
  expect_equal(sc$color$range, c(1, 40))
  expect_equal(sc$fill$range, c(1, 40))
  # a scale with no colour mapped draws no colour legend
  only_fill <- vplot(d) |>
    mark_point(x = x, y = y, fill = w, shape = "circle filled") |>
    scale_colour_gradient(aesthetics = c("colour", "fill"))
  expect_null(train_scales(only_fill)$color)
  # Vega-Lite spans the values of both on each channel
  vl <- spec_to_vegalite(p)
  expect_equal(vl$encoding$stroke$scale$domain, c(1, 40))
  expect_equal(vl$encoding$fill$scale$domain, c(1, 40))
  vl <- spec_to_vegalite(
    vplot(d) |>
      mark_point(x = x, y = y, colour = u, fill = w, shape = "circle filled") |>
      scale_colour_viridis_c(aesthetics = c("colour", "fill"))
  )
  expect_equal(vl$encoding$stroke$scale$domain, c(1, 40))
  expect_equal(vl$encoding$fill$scale$domain, c(1, 40))
  # a binned scale with explicit breaks bins both alike
  b <- train_scales(
    vplot(d) |>
      mark_point(x = x, y = y, colour = u, fill = w, shape = "circle filled") |>
      scale_color_binned(
        aesthetics = c("colour", "fill"),
        breaks = c(5, 15, 25)
      )
  )
  expect_identical(b$color$breaks, b$fill$breaks)
  expect_identical(b$color$map(c(1, 10, 40)), b$fill$map(c(1, 10, 40)))
  expect_error(
    ScaleSpec(aesthetic = "color", aesthetics = c("color", "size")),
    "aesthetics"
  )
})

test_that("a discrete scale linked across colour and fill refuses a numeric mapping on either", {
  d <- data.frame(x = 1:4, y = 1:4, a = c("a", "b", "a", "b"), w = 1:4)
  linked <- function(...) {
    vplot(d) |>
      mark_point(x = x, y = y, ..., shape = "circle filled") |>
      scale_colour_hue(aesthetics = c("colour", "fill"))
  }
  expect_error(
    train_scales(linked(colour = a, fill = w)),
    "fill.*numeric variable"
  )
  expect_error(
    train_scales(linked(colour = w, fill = a)),
    "color.*numeric variable"
  )
})

test_that("aesthetics = on a colour scale may name fill alone", {
  p <- vplot(mtcars) |>
    mark_bar(x = factor(cyl), fill = factor(am)) |>
    scale_color_viridis_d(aesthetics = "fill")
  expect_identical(
    vapply(p@scales, function(s) s@aesthetic, ""),
    "fill"
  )
  q <- vplot(mtcars) |>
    mark_bar(x = factor(cyl), fill = factor(am)) |>
    scale_fill_gradient(low = "white", high = "red", aesthetics = "color")
  expect_identical(q@scales[[1]]@aesthetic, "color")
  # an existing colour scale stays when the colour constructor sets fill only
  kept <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), fill = factor(cyl)) |>
    scale_colour_manual(values = c("red", "green", "blue")) |>
    scale_colour_viridis_d(aesthetics = "fill")
  col <- Filter(function(s) identical(s@aesthetic, "color"), kept@scales)
  expect_length(col, 1L)
  expect_identical(col[[1]]@palette, c("red", "green", "blue"))
  expect_true(any(vapply(kept@scales, function(s) s@aesthetic == "fill", NA)))
  expect_error(
    scale_fill_manual(vplot(mtcars), values = "red", aesthetics = "size"),
    "cannot set"
  )
  expect_error(
    scale_fill_manual(vplot(mtcars), values = "red", aesthetics = 1),
    "character vector"
  )
})

test_that("a linked fill scale keeps the guide set for fill, not colour's", {
  base <- vplot(mtcars) |>
    mark_point(
      x = wt,
      y = mpg,
      color = factor(cyl),
      fill = factor(cyl),
      shape = "circle filled"
    )
  p <- base |>
    guides(colour = "none") |>
    scale_colour_manual(
      values = c("red", "green", "blue"),
      aesthetics = c("colour", "fill")
    )
  guide_of <- function(p, a) {
    Filter(function(s) identical(s@aesthetic, a), p@scales)[[1]]@guide
  }
  expect_identical(guide_of(p, "color"), "none")
  expect_null(guide_of(p, "fill"))
  # the fill legend is drawn
  expect_length(vellumplot:::.legend_guides(train_scales(p)), 1L)
  # a fill guide given before is kept by the fill copy
  q <- base |>
    guides(fill = "none") |>
    scale_colour_manual(
      values = c("red", "green", "blue"),
      aesthetics = c("colour", "fill")
    )
  expect_identical(guide_of(q, "fill"), "none")
})
