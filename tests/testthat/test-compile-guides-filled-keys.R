# Line-width and line-type legends of filled marks key what the marks draw:
# an outlined rectangle for bars, tiles and polygons, a dot outlined in the
# line type for a dot plot, as ggplot2's draw_key_polygon() and
# draw_key_dotplot() do.

filled_legend_svg <- function(p) {
  svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(p))
  regmatches(svg, regexpr('data-vellum-panel="legend.*', svg))
}

test_that("a line-width legend of bars keys outlined rectangles at each width", {
  d <- data.frame(x = c("a", "b", "c"), y = 1:3, w = c(0.5, 1.5, 3))
  p <- vplot(d) |>
    mark_bar(
      x = x,
      y = y,
      linewidth = w,
      color = "red",
      fill = "grey80",
      stat = "identity"
    )
  sc <- .train_scales(p, .resolve_layers(p))$linewidth
  expect_identical(sc$key_fill$shape, "rect")
  legend <- filled_legend_svg(p)
  keys <- regmatches(legend, gregexpr("<path [^>]*>", legend))[[1]]
  expect_length(keys, length(sc$legend_widths))
  expect_true(all(grepl('fill="#cccccc" stroke="#ff0000"', keys)))
  widths <- as.numeric(sub('.*stroke-width="([0-9.]+)".*', "\\1", keys))
  expect_equal(widths, round(sc$legend_widths, 2), tolerance = 0.01)
  expect_no_match(legend, "<line", fixed = TRUE)
})

test_that("a filled key without a set colour is the mark's default fill, unoutlined", {
  d <- data.frame(x = 1:3, y = 1:3, lt = c("u", "v", "w"))
  p <- vplot(d) |> mark_tile(x = x, y = y, linetype = lt)
  kf <- .train_scales(p, .resolve_layers(p))$linetype$key_fill
  expect_identical(kf$shape, "rect")
  expect_null(kf$col)
  g <- .filled_key_grob(kf, NULL, "dashed", list(key = 5), NULL)
  expect_identical(g@gp@fill, .mark_spec("tile")$vl$paint[[1]])
  expect_true(is.na(g@gp@col))
})

test_that("a line-type legend of a dot plot keys dots dashed as the dots are", {
  p <- vplot(mtcars) |>
    mark_dotplot(
      x = mpg,
      linetype = factor(am),
      color = "black",
      fill = "white"
    )
  sc <- .train_scales(p, .resolve_layers(p))$linetype
  expect_identical(sc$key_fill$shape, "dot")
  legend <- filled_legend_svg(p)
  expect_no_match(legend, "<line", fixed = TRUE)
  expect_match(legend, '<circle[^>]*fill="#ffffff"')
  expect_match(legend, 'stroke="#000000"[^>]*stroke-dasharray')
})

test_that("a point or line layer keeps its line key beside a filled mark", {
  d <- data.frame(x = 1:3, y = 1:3, w = c(1, 2, 3))
  p <- vplot(d) |>
    mark_line(x = x, y = y, linewidth = w) |>
    mark_bar(x = x, y = y, linewidth = w, stat = "identity")
  expect_null(.train_scales(p, .resolve_layers(p))$linewidth$key_fill)
})
