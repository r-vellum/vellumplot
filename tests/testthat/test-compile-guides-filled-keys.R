# Line-width and line-type legends of filled marks key what the marks draw:
# an outlined rectangle for bars, tiles and polygons, a dot outlined in the
# line type for a dot plot, as ggplot2's draw_key_polygon() and
# draw_key_dotplot() do.

# (the key glyphs: the boxes behind them, `legend.key`, left out)
filled_legend_svg <- function(p) {
  svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(p))
  legend <- regmatches(svg, regexpr('data-vellum-panel="legend.*', svg))
  gsub('<g data-vellum-name="legend-key-box">.*?</g>', "", legend, perl = TRUE)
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
  expect_null(kf$params$color)
  g <- .filled_key_grob(kf, NULL, "dashed", list(key = 5), NULL)
  expect_identical(g@gp@fill, .KEY_FILL_DEFAULTS[["tile"]])
  expect_true(is.na(g@gp@col))
})

test_that("a filled key takes its fill and outline by the marks' own rule", {
  d <- data.frame(x = c("a", "b"), y = 1:2, g = c("u", "v"))
  # a lone colour fills the bars, unoutlined, and their keys alike
  p <- vplot(d) |>
    mark_bar(x = x, y = y, linetype = g, color = "black", stat = "identity")
  kf <- .train_scales(p, .resolve_layers(p))$linetype$key_fill
  g <- .filled_key_grob(kf, NULL, "dashed", list(key = 5), NULL)
  expect_identical(g@gp@fill, "black")
  expect_true(is.na(g@gp@col))
  # a constant linewidth outlines a line-type key at that width
  p <- vplot(d) |>
    mark_bar(
      x = x,
      y = y,
      linetype = g,
      color = "black",
      fill = "white",
      linewidth = 2,
      stat = "identity"
    )
  kf <- .train_scales(p, .resolve_layers(p))$linetype$key_fill
  g <- .filled_key_grob(kf, NULL, "dashed", list(key = 5), NULL)
  expect_identical(c(g@gp@fill, g@gp@col), c("white", "black"))
  expect_equal(g@gp@lwd, 2)
})

test_that("a filled key takes the layer's constant opacity", {
  d <- data.frame(x = c("a", "b", "c"), y = 1:3, w = c(0.5, 1.5, 3))
  p <- vplot(d) |>
    mark_bar(
      x = x,
      y = y,
      linewidth = w,
      color = "red",
      fill = "grey80",
      alpha = 0.5,
      stat = "identity"
    )
  legend <- filled_legend_svg(p)
  keys <- regmatches(legend, gregexpr("<path [^>]*>", legend))[[1]]
  expect_true(all(grepl("fill-opacity=\"0.50", keys, fixed = TRUE)))
})

test_that("a crossbar's line-width legend keeps line keys", {
  d <- data.frame(x = c("a", "b"), y = 2:3, lo = 1:2, hi = 3:4, w = c(1, 2))
  p <- vplot(d) |>
    mark_crossbar(x = x, y = y, ymin = lo, ymax = hi, linewidth = w)
  expect_null(.train_scales(p, .resolve_layers(p))$linewidth$key_fill)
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

test_that("a fill legend merged with a line-type legend of bars keys outlined rectangles", {
  d <- data.frame(x = c("a", "b"), y = 1:2, g = c("u", "v"))
  p <- vplot(d) |>
    mark_bar(
      x = x,
      y = y,
      fill = g,
      linetype = g,
      color = "black",
      stat = "identity"
    )
  gl <- .legend_guides(.build_panels(p)$scales)
  expect_length(gl, 1L)
  expect_identical(gl[[1]]$sc$glyph, "filled")
  legend <- filled_legend_svg(p)
  keys <- regmatches(legend, gregexpr("<path [^>]*>", legend))[[1]]
  # each key a rectangle filled by the fill scale and outlined in the
  # layer's black, the second one dashed; no line drawn through it
  fills <- sub('.*fill="(#[0-9a-f]{6})".*', "\\1", keys[grepl('fill="#', keys)])
  expect_identical(fills, tolower(gl[[1]]$sc$fills))
  expect_true(all(grepl('stroke="#000000"', keys[grepl("stroke=", keys)])))
  expect_match(legend, "stroke-dasharray", fixed = TRUE)
  expect_false(any(grepl('d="M[0-9. ]+L[0-9. ]+"', keys)))
})

test_that("a colour legend merged with a line-type legend of bars outlines the rectangles", {
  d <- data.frame(x = c("a", "b"), y = 1:2, g = c("u", "v"))
  p <- vplot(d) |>
    mark_bar(
      x = x,
      y = y,
      color = g,
      linetype = g,
      fill = "white",
      stat = "identity"
    )
  gl <- .legend_guides(.build_panels(p)$scales)
  expect_identical(gl[[1]]$sc$glyph, "filled")
  g2 <- .merged_key_grob(gl[[1]]$sc, 2L, list(key = 5), NULL, list())
  expect_identical(g2@gp@fill, "white")
  expect_identical(g2@gp@col, gl[[1]]$sc$cols[[2]])
  expect_identical(g2@gp@lty, "dashed")
})

# A legend shared by a line layer and filled ones overlays their keys.

overlay_keys <- function(p) {
  legend <- filled_legend_svg(p)
  regmatches(legend, gregexpr("<path [^>]*>", legend))[[1]]
}

test_that("a legend shared by a line and a bar layer overlays both keys", {
  d <- data.frame(x = c("a", "b"), y = 1:2, g = c("u", "v"))
  p <- vplot(d) |>
    mark_bar(x = x, y = y, color = g, stat = "identity") |>
    mark_line(x = x, y = y, color = g, group = 1)
  sc <- .train_scales(p, .resolve_layers(p))$color
  expect_identical(sc$key_glyph, "square+line")
  keys <- overlay_keys(p)
  # per key a swatch, then a line over it, in the key's colour
  rect <- grepl("Z\"", keys)
  expect_identical(rect, rep(c(TRUE, FALSE), 2))
  expect_identical(
    sub('.*fill="(#[0-9a-f]{6})".*', "\\1", keys[rect]),
    sub('.*stroke="(#[0-9a-f]{6})".*', "\\1", keys[!rect])
  )
  # a bar outlined by its mapped colour keys an outlined box under the line
  q <- vplot(d) |>
    mark_bar(x = x, y = y, color = g, fill = "white", stat = "identity") |>
    mark_line(x = x, y = y, color = g, group = 1)
  expect_identical(
    .train_scales(q, .resolve_layers(q))$color$key_glyph,
    "outline+line"
  )
  # a point layer still wins: its key is the point
  r <- p |> mark_point(x = x, y = y, color = g)
  expect_identical(
    .train_scales(r, .resolve_layers(r))$color$key_glyph,
    "point"
  )
})

test_that("each part of an overlaid key takes its own layer's opacity", {
  d <- data.frame(x = c("a", "b"), y = 1:2, g = c("u", "v"))
  p <- vplot(d) |>
    mark_bar(x = x, y = y, color = g, alpha = 0.3, stat = "identity") |>
    mark_line(x = x, y = y, color = g, group = 1)
  keys <- overlay_keys(p)
  rect <- grepl("Z\"", keys)
  expect_true(all(grepl('opacity="0.3', keys[rect])))
  expect_false(any(grepl("opacity=", keys[!rect])))
  # and the other way round
  q <- vplot(d) |>
    mark_bar(x = x, y = y, color = g, stat = "identity") |>
    mark_line(x = x, y = y, color = g, group = 1, alpha = 0.5)
  keys <- overlay_keys(q)
  rect <- grepl("Z\"", keys)
  expect_true(all(grepl('opacity="0.5', keys[!rect])))
  expect_false(any(grepl("opacity=", keys[rect])))
})

test_that("an overlaid key merged with a line-type legend dashes the line and the outline", {
  d <- data.frame(x = c("a", "b"), y = 1:2, g = c("u", "v"))
  p <- vplot(d) |>
    mark_bar(
      x = x,
      y = y,
      color = g,
      linetype = g,
      fill = "white",
      stat = "identity"
    ) |>
    mark_line(x = x, y = y, color = g, linetype = g, group = 1)
  gl <- .legend_guides(.build_panels(p)$scales)
  expect_length(gl, 1L)
  expect_identical(gl[[1]]$sc$glyph, "outline+line")
  keys <- overlay_keys(p)
  # the second key: its outline and its line both dashed
  dashed <- grepl("stroke-dasharray", keys)
  expect_gte(sum(dashed), 2L)
  expect_true(any(dashed & grepl("Z\"", keys)))
  expect_true(any(dashed & !grepl("Z\"", keys)))
})

test_that("a line over two kinds of filled layers keys both swatches", {
  d <- data.frame(x = c("a", "b"), y = 1:2, g = c("u", "v"))
  p <- vplot(d) |>
    mark_bar(x = x, y = y, color = g, stat = "identity") |>
    mark_boxplot(x = x, y = y, color = g) |>
    mark_line(x = x, y = y, color = g, group = 1)
  sc <- .train_scales(p, .resolve_layers(p))$color
  expect_identical(sc$key_glyph, "square+outline+line")
  keys <- overlay_keys(p)
  # per key: the square, the outlined box, the line
  expect_identical(grepl("Z\"", keys), rep(c(TRUE, TRUE, FALSE), 2))
})

test_that("a merged overlaid key draws its line in the line layer's opacity", {
  d <- data.frame(x = c("a", "b"), y = 1:2, g = c("u", "v"))
  # the colour legend merged with the line layer's line-type legend
  p <- vplot(d) |>
    mark_bar(x = x, y = y, color = g, alpha = 0.3, stat = "identity") |>
    mark_line(x = x, y = y, color = g, linetype = g, group = 1)
  # the colour legend merged with the bar layer's fill legend
  q <- vplot(d) |>
    mark_bar(
      x = x,
      y = y,
      color = g,
      fill = g,
      alpha = 0.3,
      stat = "identity"
    ) |>
    mark_line(x = x, y = y, color = g, group = 1)
  for (plot in list(p, q)) {
    keys <- overlay_keys(plot)
    rect <- grepl("Z\"", keys)
    expect_true(any(rect))
    expect_true(any(!rect))
    expect_true(all(grepl('opacity="0.3', keys[rect])))
    expect_false(any(grepl("opacity=", keys[!rect])))
  }
})
