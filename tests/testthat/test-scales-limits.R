trained <- function(p) .train_scales(p, .resolve_layers(p))

test_that("expand_limits() widens the position scales to include its values", {
  sc <- trained(cars_pts() |> expand_limits(y = 0, x = c(0, 7)))
  expect_lte(sc$y$domain[1], 0)
  expect_gte(sc$x$domain[2], 7)
  expect_lte(sc$x$domain[1], 0)
  skip_if_not_installed("ggplot2")
  g <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
    ggplot2::geom_point() +
    ggplot2::expand_limits(y = 0, x = c(0, 7))
  ls <- ggplot2::layer_scales(g)
  pad <- ggplot2::expansion(mult = 0.05)
  expect_equal(sc$y$domain, ls$y$dimension(pad), tolerance = 1e-9)
  expect_equal(sc$x$domain, ls$x$dimension(pad), tolerance = 1e-9)
})

test_that("expand_limits() never narrows a scale", {
  base <- trained(cars_pts())
  sc <- trained(cars_pts() |> expand_limits(y = 20))
  expect_equal(sc$y$domain, base$y$domain)
})

test_that("expand_limits() widens continuous and discrete legend scales", {
  sz <- trained(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, size = hp) |>
      expand_limits(size = 0)
  )$size
  expect_equal(sz$range[1], 0)
  col <- trained(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, colour = factor(cyl)) |>
      expand_limits(colour = "12")
  )$color
  expect_identical(col$levels, c("4", "6", "8", "12"))
})

test_that("expand_limits() takes dates on a date axis", {
  df <- data.frame(d = as.Date("2020-01-01") + 0:9, v = 1:10)
  sc <- trained(
    vplot(df) |>
      mark_line(x = d, y = v) |>
      expand_limits(x = as.Date("2019-06-01"))
  )
  expect_lte(sc$x$domain[1], as.numeric(as.Date("2019-06-01")))
})

test_that("expand_limits() applies to every facet panel, also with free scales", {
  df <- data.frame(
    x = 1:6,
    y = c(10, 11, 12, 100, 110, 120),
    g = rep(c("a", "b"), each = 3)
  )
  b <- .build_panels(
    vplot(df) |>
      mark_point(x = x, y = y) |>
      expand_limits(y = 0) |>
      facet_wrap(~g, scales = "free_y")
  )
  lows <- vapply(b$panels, function(pn) pn$y_sc$domain[1], numeric(1))
  highs <- vapply(b$panels, function(pn) pn$y_sc$domain[2], numeric(1))
  expect_true(all(lows <= 0))
  expect_lt(highs[1], 50)
  expect_gt(highs[2], 100)
})

test_that("expand_limits() draws nothing", {
  p <- cars_pts() |> ylim(0, 40)
  expect_identical(
    vellum::vl_scene_svg(vellum::as_vellum_scene(p |> expand_limits(y = 5))),
    vellum::vl_scene_svg(vellum::as_vellum_scene(p))
  )
})

test_that("a scale only expand_limits() maps keys no legend", {
  p <- cars_pts() |> expand_limits(colour = "a")
  expect_true(trained(p)$color$no_guide)
  txt <- drawn_text(vellum::as_vellum_scene(p))$label
  expect_false(any(c("a", "color") %in% txt))
})

test_that("expand_limits() leaves the legend keys, titles and alt text of the drawn layers", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, colour = hp)
  q <- vplot(mtcars) |>
    expand_limits(colour = 0, y = 0) |>
    mark_point(x = wt, y = mpg, colour = hp)
  res <- .resolve_layers(q)
  expect_identical(.key_glyph_for_aes(res, "color"), "point")
  expect_null(trained(q)$color$no_guide)
  titles <- .plot_titles(q)
  expect_identical(titles$text[["y"]], "mpg")
  expect_identical(titles$text[["color"]], "hp")
  expect_identical(plot_alt(q), plot_alt(p))
})

test_that("expand_limits() needs named arguments and ignores none", {
  expect_error(cars_pts() |> expand_limits(0), "named by aesthetic")
  p <- cars_pts()
  expect_identical(length(expand_limits(p)@layers), length(p@layers))
  expect_identical(length(expand_limits(p, y = NULL)@layers), length(p@layers))
})

test_that("expand_limits() recycles its values to the longest", {
  p <- cars_pts() |> expand_limits(x = 0, y = c(0, 50))
  d <- p@layers[[2]]@data
  expect_identical(nrow(d), 2L)
  expect_identical(d$x, c(0, 0))
})

test_that("an expand_limits() value for a facet variable limits it to that panel, without a warning", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~cyl, scales = "free_y")
  expect_no_warning(b <- .build_panels(p |> expand_limits(y = 50, cyl = 4)))
  highs <- vapply(b$panels, function(pn) pn$y_sc$domain[2], numeric(1))
  lvl <- vapply(b$panels, function(pn) as.character(pn$lvl[[1]]), "")
  expect_gt(highs[lvl == "4"], 50)
  expect_true(all(highs[lvl != "4"] < 40))
})

test_that("expand_limits() takes the columns of a data frame", {
  base <- trained(cars_pts() |> expand_limits(x = 0, y = 0))
  sc <- trained(cars_pts() |> expand_limits(data.frame(x = 0, y = 0)))
  expect_equal(sc$y$domain, base$y$domain)
  expect_equal(sc$x$domain, base$x$domain)
})

test_that("expand_limits() names an aesthetic given twice", {
  expect_error(
    cars_pts() |> expand_limits(color = 0, colour = 500),
    "more than one set of values for .*color"
  )
})
