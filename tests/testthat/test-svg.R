# plot_svg() (inline SVG string) + gt_vsparkline() (gt bridge).

test_that("plot_svg() returns a self-contained <svg> string", {
  svg <- plot_svg(vsparkline(cumsum(rnorm(20))))
  expect_type(svg, "character")
  expect_length(svg, 1L)
  expect_match(svg, "^<\\?xml|^<svg", perl = TRUE)
  expect_match(svg, "viewBox")
})

test_that('scaling = "fit" makes the root svg fluid but keeps the viewBox', {
  fit <- plot_svg(vsparkline(1:10), scaling = "fit")
  # the root <svg ...> element carries width/height 100%
  root <- regmatches(fit, regexpr("<svg[^>]*>", fit))
  expect_match(root, 'width="100%"')
  expect_match(root, 'height="100%"')
  expect_match(fit, "viewBox")
  # fixed keeps a pixel size
  fixed <- plot_svg(vsparkline(1:10))
  froot <- regmatches(fixed, regexpr("<svg[^>]*>", fixed))
  expect_no_match(froot, "100%")
})

test_that("plot_svg() takes anything vellum renders, and sizes only plots", {
  sc <- vellum::vl_scene(2, 1) |> vellum::vl_draw(vellum::vl_rect_grob())
  expect_match(plot_svg(sc), "<svg", fixed = TRUE)
  g <- grid::rectGrob()
  expect_match(plot_svg(g), "<svg", fixed = TRUE)
  skip_if_not_installed("ggplot2")
  gg <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point()
  expect_match(plot_svg(gg), "<svg", fixed = TRUE)
  for (u in c("px", "in")) {
    expect_error(
      plot_svg(gg, width = 100, units = u),
      "size a <PlotSpec>, <PlotComposition> or <VTable>.*as_vellum"
    )
  }
  expect_error(plot_svg(sc, height = 2), "size a <PlotSpec>")
})

test_that("plot_svg() draws a freed plot and refuses an animation or an object vellum cannot draw", {
  p <- cars_pts()
  expect_identical(plot_svg(free(p)), plot_svg(p))
  a <- cars_pts(width = 2, height = 2) |>
    transition_states(cyl) |>
    quiet_animate(nframes = 2)
  expect_snapshot(error = TRUE, {
    plot_svg(a)
    plot_svg(1:3)
    plot_svg(p, scaling = "Fit")
  })
})

test_that("plot_svg() takes its size in units", {
  p <- cars_pts()
  inches <- plot_svg(p, width = 3, height = 2)
  expect_identical(
    plot_svg(p, width = 7.62, height = 5.08, units = "cm"),
    inches
  )
  expect_identical(
    plot_svg(p, width = 76.2, height = 50.8, units = "mm"),
    inches
  )
  # pixels count at the plot's dpi
  expect_identical(
    plot_svg(p, width = 288, height = 192, units = "px"),
    inches
  )
  expect_identical(
    plot_svg(cars_pts(dpi = 50), width = 150, height = 100, units = "px"),
    plot_svg(cars_pts(dpi = 50), width = 3, height = 2)
  )
  # a composition and a table count pixels at their own dpi
  comp <- concat(cars_pts(), cars_pts())
  comp@dpi <- 300
  expect_identical(
    plot_svg(comp, width = 900, height = 600, units = "px"),
    plot_svg(comp, width = 3, height = 2)
  )
  tab <- vtable(head(mtcars, 3))
  tab@dpi <- 150
  expect_identical(
    plot_svg(tab, width = 450, height = 300, units = "px"),
    plot_svg(tab, width = 3, height = 2)
  )
  expect_error(plot_svg(p, width = 3, units = "pt"), "units")
  expect_error(plot_svg(p, width = -1), "width")
})

test_that("plot_svg() coerces a vtable and a composition too", {
  df <- data.frame(a = c("x", "y"))
  df$v <- list(1:5, 6:10)
  expect_match(plot_svg(vtable(df, spark = list(v = "line"))), "<svg")
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_match(plot_svg(p, width = 3, height = 2), "<svg")
})

test_that("gt_vsparkline() embeds a sparkline SVG per row", {
  skip_if_not_installed("gt")
  df <- data.frame(metric = c("A", "B", "C"))
  df$trend <- list(1:6, c(3, 1, 4, 1, 5), c(9, 7, 8, 6))
  g <- gt::gt(df) |> gt_vsparkline(trend, type = "line")
  html <- as.character(gt::as_raw_html(g))
  # one embedded <svg> per row
  expect_equal(length(gregexpr("<svg", html)[[1]]), 3L)
})

test_that("gt_vsparkline() cells hold SVG fragments without an XML prolog", {
  skip_if_not_installed("gt")
  df <- data.frame(metric = c("A", "B"))
  df$trend <- list(1:6, c(3, 1, 4, 1, 5))
  html <- as.character(gt::as_raw_html(gt_vsparkline(gt::gt(df), trend)))
  expect_equal(length(gregexpr("<svg", html)[[1]]), 2L)
  expect_no_match(html, "<?xml", fixed = TRUE)
})

test_that("gt_vsparkline() accepts a string column and forwards the type", {
  skip_if_not_installed("gt")
  df <- data.frame(m = c("A", "B"))
  df$v <- list(1:8, 8:1)
  g <- gt::gt(df) |> gt_vsparkline("v", type = "bar")
  html <- as.character(gt::as_raw_html(g))
  expect_match(html, "<svg")
})

test_that("gt_vsparkline() errors on a missing or non-list column", {
  skip_if_not_installed("gt")
  df <- data.frame(m = c("A", "B"), n = c(1, 2))
  df$v <- list(1:3, 4:6)
  expect_error(gt::gt(df) |> gt_vsparkline(nope), "no column")
  expect_error(gt::gt(df) |> gt_vsparkline(n), "must be a list-column")
})

# --- inline embedding (transparent, prolog-free, recolor) --------------------

test_that("inline = TRUE strips the XML prolog", {
  s <- plot_svg(vsparkline(1:10), inline = TRUE)
  expect_false(startsWith(s, "<?xml"))
  expect_true(startsWith(sub("^\\s*", "", s), "<svg"))
  # default keeps the stand-alone prolog
  expect_true(startsWith(plot_svg(vsparkline(1:10)), "<?xml"))
})

test_that("a sparkline has a transparent background (no white fill)", {
  s <- plot_svg(vsparkline(cumsum(rnorm(20))))
  expect_false(grepl("fill=\"#ffffff\"", s, fixed = TRUE))
})

test_that("an ordinary plot keeps its white background", {
  s <- plot_svg(vplot(mtcars) |> mark_point(x = wt, y = mpg))
  expect_true(grepl("fill=\"#ffffff\"", s, fixed = TRUE))
})

test_that("recolor swaps a source colour for a verbatim token, leaving others", {
  s <- plot_svg(
    vsparkline(cumsum(rnorm(20)), color = "grey30"),
    recolor = c(grey30 = "currentColor")
  )
  expect_true(grepl("currentColor", s, fixed = TRUE))
  expect_false(grepl("#4d4d4d", s, fixed = TRUE)) # grey30 hex gone
  expect_true(grepl("b22222", tolower(s), fixed = TRUE)) # firebrick dots untouched
})

test_that("recolor accepts a hex source and requires names", {
  s <- plot_svg(
    vsparkline(1:8, color = "#4d4d4d"),
    recolor = c("#4d4d4d" = "red")
  )
  expect_true(grepl("stroke=\"red\"", s, fixed = TRUE))
  expect_error(
    plot_svg(vsparkline(1:8), recolor = "currentColor"),
    "must be a named vector"
  )
})

# plot_data_uri() + adaptive knit_print.

p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))

test_that("plot_data_uri encodes a valid svg data URI", {
  uri <- plot_data_uri(p)
  expect_match(uri, "^data:image/svg\\+xml;base64,")
  svg <- rawToChar(jsonlite::base64_dec(sub(
    "^data:image/svg\\+xml;base64,",
    "",
    uri
  )))
  expect_match(svg, "<svg")
})

test_that("plot_data_uri encodes a valid png data URI", {
  skip_if_not_installed("png")
  uri <- plot_data_uri(p, format = "png", dpi = 72)
  expect_match(uri, "^data:image/png;base64,")
  bytes <- jsonlite::base64_dec(sub("^data:image/png;base64,", "", uri))
  # PNG magic number
  expect_equal(as.integer(bytes[1:4]), c(137L, 80L, 78L, 71L))
})

test_that("plot_data_uri sizes a png in the units it is given, as the svg branch does", {
  skip_if_not_installed("png")
  png_dim <- function(uri) {
    f <- withr::local_tempfile(fileext = ".png")
    writeBin(jsonlite::base64_dec(sub("^data:image/png;base64,", "", uri)), f)
    dim(png::readPNG(f))[1:2]
  }
  expect_equal(
    png_dim(plot_data_uri(p, "png", width = 300, height = 200, units = "px")),
    c(200L, 300L)
  )
  expect_equal(
    png_dim(plot_data_uri(p, "png", width = 2, height = 1, dpi = 50)),
    c(50L, 100L)
  )
  svg <- rawToChar(jsonlite::base64_dec(sub(
    "^data:image/svg\\+xml;base64,",
    "",
    plot_data_uri(p, width = 300, height = 200, units = "px")
  )))
  expect_match(svg, 'width="300"', fixed = TRUE)
  expect_error(plot_data_uri(p, "png", width = -1), "width")
})

test_that("plot_data_uri draws a free() plot as the plot it wraps", {
  uri <- plot_data_uri(free(p), format = "png", width = 3, dpi = 50)
  expect_identical(
    uri,
    plot_data_uri(p, format = "png", width = 3, dpi = 50)
  )
})

test_that("plot_data_uri() names itself when it refuses its plot", {
  a <- cars_pts(width = 2, height = 2) |>
    transition_states(cyl) |>
    quiet_animate(nframes = 2)
  expect_snapshot(error = TRUE, {
    plot_data_uri(1, "png")
    plot_data_uri(a)
  })
})
