# Axis titles: which axes are titled when no layer maps them.

xy_titles <- function(p) {
  unlist(vellumplot:::.plot_titles(p)$title[c("x", "y")])
}

test_that("a Q-Q plot and a function title the axes they compute", {
  d <- data.frame(s = c(-1.2, 0.3, 0.8, 1.9, -0.4))
  # a lone Q-Q plot titles its axes theoretical and sample; the last of
  # the Q-Q layers names them, as in ggplot2
  qq <- vplot(d) |> mark_qq(sample = s)
  expect_identical(xy_titles(qq), c(x = "theoretical", y = "sample"))
  expect_identical(
    xy_titles(qq |> mark_qq_line(sample = s)),
    c(x = "x", y = "y")
  )
  expect_identical(
    xy_titles(vplot(d) |> mark_qq_line(sample = s) |> mark_qq(sample = s)),
    c(x = "theoretical", y = "sample")
  )
  fun <- vplot(data.frame(a = 1)) |>
    mark_function(fun = dnorm) |>
    scale_x_continuous(limits = c(-2, 2))
  expect_identical(xy_titles(fun), c(x = "x", y = "y"))
})

test_that("an ecdf titles its cumulative axis ecdf", {
  d <- data.frame(s = c(-1.2, 0.3, 0.8, 1.9, -0.4))
  expect_identical(
    xy_titles(vplot(d) |> mark_ecdf(x = s)),
    c(x = "s", y = "ecdf")
  )
  expect_identical(
    xy_titles(vplot(d) |> mark_ecdf(y = s)),
    c(x = "ecdf", y = "s")
  )
})

test_that("a map draws no axis titles unless labs() names them", {
  skip_if_not_installed("sf")
  nc <- sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
  p <- vplot(nc) |> mark_sf()
  titles <- vellumplot:::.plot_titles(p)
  expect_null(titles$title$x)
  expect_null(titles$title$y)
  svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(p))
  expect_no_match(svg, ">[xy]</text>")
  expect_identical(
    xy_titles(p |> labs(x = "Longitude", y = "Latitude")),
    c(x = "Longitude", y = "Latitude")
  )
})

test_that("a scale's name = NULL draws no title, as in ggplot2", {
  d <- data.frame(g = c("a", "b"), a = 1:2, h = c(0.5, 2))
  p <- vplot(d) |> mark_point(x = g, y = a, color = h)
  expect_identical(
    xy_titles(p |> scale_y_continuous(name = NULL)),
    c(x = "g", y = "")
  )
  expect_identical(
    xy_titles(p |> scale_x_discrete(name = NULL)),
    c(x = "", y = "a")
  )
  expect_identical(xy_titles(p |> labs(x = NULL)), c(x = "", y = "a"))
  blank <- p |> scale_color_continuous(name = NULL)
  expect_identical(vellumplot:::.plot_titles(blank)$title$color, "")
  # the default still derives the title, and a title given first still
  # reads as the title
  expect_identical(
    xy_titles(p |> scale_y_continuous()),
    c(x = "g", y = "a")
  )
  expect_identical(
    xy_titles(p |> scale_y_continuous("Weight")),
    c(x = "g", y = "Weight")
  )
  svg <- svg_text(p |> scale_y_continuous(name = NULL))
  expect_match(svg, 'data-vellum-panel="axis-title-y"></g>', fixed = TRUE)
  expect_match(svg, ">g</text>")
})

test_that("a constant position titles its axis by the aesthetic's name", {
  # ggplot2 4.0.3: geom_text(aes(g, y = 1)) titles y "y"; a layer that maps
  # y names it, whichever layer comes first
  d <- data.frame(g = c("a", "b"), a = 1:2)
  expect_identical(
    xy_titles(vplot(d) |> mark_text(x = g, y = 1, label = "z")),
    c(x = "g", y = "y")
  )
  expect_identical(
    xy_titles(
      vplot(d) |>
        mark_text(x = g, y = 1, label = "z") |>
        mark_point(x = g, y = a)
    ),
    c(x = "g", y = "a")
  )
  expect_identical(
    xy_titles(vplot(d) |> mark_text(x = 1, y = 2, label = "z")),
    c(x = "x", y = "y")
  )
  # an annotation still titles nothing
  expect_null(
    xy_titles(vplot(d) |> annotate("text", x = 1, y = 2, label = "z"))
  )
})
