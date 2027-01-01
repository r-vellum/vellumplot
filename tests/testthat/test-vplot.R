# Spec-IR tests: building the spec is pure data manipulation, no rendering.

test_that("vplot() builds an empty PlotSpec carrying the data and page size", {
  p <- vplot(mtcars, width = 5, height = 3)
  expect_s3_class(p, "vellumplot::PlotSpec")
  expect_identical(p@data, mtcars)
  expect_equal(p@width, 5)
  expect_equal(p@height, 3)
  expect_length(p@layers, 0)
})

test_that("vplot() rejects non-data-frame input", {
  expect_error(vplot(1:10), "data frame")
})

test_that("mark_point() appends a layer with the right mark and channels", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  expect_length(p@layers, 1)
  L <- p@layers[[1]]
  expect_identical(L@mark, "point")
  expect_named(L@encoding, c("x", "y", "color"))
  expect_identical(vellumplot:::.channel_label(L@encoding$x), "wt")
})

test_that("scalar aesthetics become params, mapped ones become channels", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, size = 3, color = "red")
  L <- p@layers[[1]]
  expect_named(L@encoding, c("x", "y"))
  expect_equal(L@params$size, 3)
  expect_equal(L@params$color, "red")
})

test_that("a positional literal is a constant coordinate channel, not a param", {
  # `y = 0` (a segment baseline) must train the position scale, so it stays a
  # channel; a style literal like `color` remains a param.
  d <- data.frame(i = 1:3, v = c(2, 5, 9))
  p <- vplot(d) |>
    mark_segment(x = i, y = 0, xend = i, yend = v, color = "red")
  L <- p@layers[[1]]
  expect_named(L@encoding, c("x", "xend", "yend", "y"), ignore.order = TRUE)
  expect_null(L@params$y)
  expect_equal(L@params$color, "red")

  # It resolves to a constant vector recycled over the layer's rows.
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_equal(r$values$y, 0)
  expect_identical(r$types$y, "quantitative")
})

test_that("a constant width/height literal stays a param, not a coordinate", {
  # `width`/`height` are geometry but not coordinates: they never train a
  # position scale and their meaning is mark-specific (a data-unit band width on
  # a bar vs a physical box size on a label). So a constant stays in `params`,
  # where each emitter reads it -- it is deliberately not a `.POSITION_AES`
  # channel (vellumplot#3).
  p <- vplot(data.frame(x = c("a", "b"), y = c(1, 2))) |>
    mark_bar(x = x, y = y, width = 0.5)
  L <- p@layers[[1]]
  expect_equal(L@params$width, 0.5)
  expect_false("width" %in% names(L@encoding))

  # The param survives resolution rather than being dropped, so the emitter can
  # read it (a mapped `width = col` would instead be a channel in `values`).
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_equal(r$params$width, 0.5)
  expect_null(r$values$width)
})

test_that("multiple marks stack into multiple layers", {
  p <- vplot(mtcars) |>
    mark_line(x = wt, y = mpg) |>
    mark_point(x = wt, y = mpg)
  expect_length(p@layers, 2)
  expect_identical(
    vapply(p@layers, function(L) L@mark, character(1)),
    c("line", "point")
  )
})

test_that("scale_*() appends and overrides last-wins per aesthetic", {
  p <- cars_pts() |>
    scale_x_continuous(limits = c(0, 6)) |>
    scale_x_continuous(limits = c(1, 5))
  xs <- Filter(function(s) s@aesthetic == "x", p@scales)
  expect_length(xs, 1)
  expect_equal(xs[[1]]@domain, c(1, 5))
})

test_that("channel type is inferred at resolve time", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_identical(r$types$x, "quantitative")
  expect_identical(r$types$color, "nominal")
})

test_that("summary() shows a readable spec tree", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_continuous()
  out <- cli::cli_fmt(summary(p))
  expect_true(any(grepl("PlotSpec", out)))
  expect_true(any(grepl("mark_point", out)))
  expect_true(any(grepl("color", out)))
})

test_that("print() draws the plot and returns the spec invisibly", {
  p <- cars_pts()
  f <- local_tempfile(fileext = ".png")
  grDevices::png(f, width = 400, height = 300)
  on.exit(grDevices::dev.off(), add = TRUE)
  out <- withVisible(print(p))
  expect_false(out$visible)
  expect_identical(out$value, p)
  grDevices::dev.off()
  on.exit()
  expect_gt(file.info(f)$size, 0) # something was drawn into the device
})

test_that("the spec round-trips through serialize()", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  p2 <- unserialize(serialize(p, NULL))
  expect_length(p2@layers, 1)
  expect_identical(
    vellumplot:::.channel_label(p2@layers[[1]]@encoding$y),
    "mpg"
  )
})

# Resolution (dpi) control: the authored dpi drives the exported PNG's pixel
# dimensions (width * dpi by height * dpi), and render_plot() can override it.

test_that("authored dpi scales the rendered pixel dimensions", {
  p <- cars_pts(width = 6, height = 4)
  # vl_scene_raster() returns [channel, x, y]; default 96 dpi -> 6*96 by 4*96.
  d <- dim(vellum::vl_scene_raster(p))
  expect_equal(d, c(4, 576, 384))

  p2 <- cars_pts(width = 6, height = 4, dpi = 150)
  expect_equal(dim(vellum::vl_scene_raster(p2)), c(4, 900, 600))
})

test_that("vplot() stores dpi on the spec", {
  expect_equal(vplot(mtcars)@dpi, 96)
  expect_equal(vplot(mtcars, dpi = 300)@dpi, 300)
})

test_that("render_plot(dpi =) overrides the authored resolution", {
  p <- cars_pts(width = 4, height = 3)
  lo <- local_tempfile(fileext = ".png")
  hi <- local_tempfile(fileext = ".png")
  expect_equal(render_plot(p, lo, dpi = 72), lo)
  render_plot(p, hi, dpi = 300)
  # A denser raster is a larger file; a weak but robust smoke check that dpi
  # reached the backend without needing a PNG decoder.
  expect_gt(file.size(hi), file.size(lo))
})

test_that("render_plot() returns the path invisibly", {
  p <- cars_pts()
  f <- local_tempfile(fileext = ".png")
  expect_invisible(render_plot(p, f))
})

test_that("a composition inherits its first sub-plot's dpi", {
  a <- cars_pts(dpi = 150)
  b <- vplot(mtcars) |> mark_point(x = hp, y = mpg)
  expect_equal(hconcat(a, b)@dpi, 150)
  # explicit dpi wins over inheritance
  expect_equal(concat(a, b, dpi = 200)@dpi, 200)
})

test_that("an invalid dpi is rejected", {
  expect_error(vplot(mtcars, dpi = 0), "positive number")
  expect_error(vplot(mtcars, dpi = -10), "positive number")
  expect_error(vplot(mtcars, dpi = c(96, 150)), "single positive number")
  expect_error(vplot(mtcars, dpi = Inf), "positive number") # now rejected too
  p <- cars_pts()
  f <- local_tempfile(fileext = ".png")
  expect_error(render_plot(p, f, dpi = "hi"), "positive number")
  expect_error(concat(p, p, dpi = 0), "positive number")
})

test_that("an out-of-range size or dpi is reported by its value, a wrong type by its type", {
  p <- cars_pts()
  f <- local_tempfile(fileext = ".png")
  expect_snapshot(error = TRUE, {
    render_plot(p, f, dpi = -1)
    render_plot(p, f, width = 0)
    render_plot(p, f, height = Inf)
    render_plot(p, f, dpi = "hi")
    vplot(mtcars, width = NA)
  })
})

test_that("an out-of-range size is printed to six significant digits", {
  expect_error(vplot(mtcars, width = -1 / 3), "not -0.333333.$")
})

test_that("an invalid width/height is rejected", {
  expect_error(vplot(mtcars, width = 0), "width")
  expect_error(vplot(mtcars, width = -1), "width")
  expect_error(vplot(mtcars, height = NA), "height")
  expect_error(vplot(mtcars, height = Inf), "height")
  expect_error(vplot(mtcars, width = c(5, 6)), "single positive number")
  # valid dims still construct
  p <- vplot(mtcars, width = 5, height = 3)
  expect_identical(c(p@width, p@height), c(5, 3))
})

test_that("a POSIXlt column is kept as POSIXct in its time zone, so the spec stores it inline", {
  d <- data.frame(y = 1:3)
  d$t <- as.POSIXlt(
    c("2024-01-01 00:00", "2024-01-01 01:00", "2024-01-01 02:00"),
    tz = "Europe/Vienna"
  )
  p <- vplot(d) |> mark_line(x = t, y = y)
  expect_s3_class(p@data$t, "POSIXct")
  expect_identical(attr(p@data$t, "tzone"), "Europe/Vienna")
  expect_equal(as.numeric(p@data$t), as.numeric(as.POSIXct(d$t)))
  # the spec reads back without `data =`
  back <- spec_from_json(spec_to_json(p))
  expect_identical(back@data$t, p@data$t)
  # layer data, given as a data frame or a function of the plot data, too
  base <- vplot(data.frame(y = 1:3))
  for (ld in list(d, function(x) d)) {
    L <- mark_point(base, data = ld, x = t, y = y)@layers[[1]]
    expect_s3_class(L@data$t, "POSIXct")
    expect_identical(attr(L@data$t, "tzone"), "Europe/Vienna")
  }
})
