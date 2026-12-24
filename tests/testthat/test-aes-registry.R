# British spelling: mark_*(colour = ) must behave exactly like color = ; the
# mapping is not dropped silently, and it trains a colour scale.

distinct_fills <- function(p) {
  f <- tempfile(fileext = ".svg")
  on.exit(unlink(f), add = TRUE)
  render_plot(p, f)
  s <- paste(readLines(f), collapse = "")
  length(unique(unlist(regmatches(s, gregexpr('fill="#[0-9a-fA-F]{6}"', s)))))
}

test_that("mark_*(colour=) trains a colour scale identically to color=", {
  us <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  gb <- vplot(mtcars) |> mark_point(x = wt, y = mpg, colour = factor(cyl))
  n <- distinct_fills(us)
  expect_gt(n, 1L) # colour is actually mapped (multiple category colours)
  expect_equal(distinct_fills(gb), n) # British spelling is identical
})

test_that("colour is normalised to the color channel (provenance, alt text)", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, colour = factor(cyl))
  chans <- plot_provenance(p)[[1]]$channels
  expect_true("color" %in% names(chans))
  expect_false("colour" %in% names(chans))
  # the alt text now truthfully reports the colour mapping it actually drew
  expect_match(plot_alt(p), "colour shows factor(cyl)", fixed = TRUE)
})

test_that("scale_colour_* are aliases of scale_color_*", {
  expect_identical(scale_colour_continuous, scale_color_continuous)
  expect_identical(scale_colour_discrete, scale_color_discrete)
  expect_identical(scale_colour_manual, scale_color_manual)
  expect_identical(scale_colour_gradient, scale_color_gradient)
  expect_identical(scale_colour_identity, scale_color_identity)
})

test_that("scale_colour_continuous() declares a colour scale", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, colour = hp) |>
    scale_colour_continuous(palette = "Blues")
  expect_true(any(vapply(
    p@scales,
    function(s) s@aesthetic == "color",
    logical(1)
  )))
})

test_that("a mapped linewidth trains the linewidth scale on every mark but graph edges", {
  d <- data.frame(x = 1:3, y = c(2, 4, 3), w = c(1, 2, 3))
  p <- vplot(d) |>
    mark_errorbar(x = x, ymin = y - 1, ymax = y + 1, linewidth = w) |>
    scale_linewidth(range = c(5, 10), name = "My width")
  sc <- .build_panels(p)$scales
  expect_null(sc$edge_width)
  expect_identical(sc$linewidth$name, "My width")
  expect_equal(sc$linewidth$map(c(1, 3)), c(5, 10))
  # an errorbar and a line mapping the same variable share one legend
  both <- vplot(d) |>
    mark_errorbar(x = x, ymin = y - 1, ymax = y + 1, linewidth = w) |>
    mark_line(x = x, y = y, linewidth = w)
  sc <- .build_panels(both)$scales
  expect_null(sc$edge_width)
  expect_false(is.null(sc$linewidth))
  for (mark in c("rect", "polygon", "boxplot", "edges", "flow_map")) {
    expect_identical(
      .aes_scale_for_channel("linewidth", mark),
      if (mark %in% c("edges", "flow_map")) "edge_width" else "linewidth"
    )
  }
})
