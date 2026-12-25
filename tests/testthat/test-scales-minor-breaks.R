# `minor_breaks` on the position scales, compared with ggplot2's minor
# gridlines (`panel_params`, less those on a major break, as its grid draws
# them).

minor_of <- function(p, aes = "x") {
  sc <- vellumplot:::.build_panels(p)$scales[[aes]]
  vellumplot:::.minor_in_domain(sc)
}

pts <- function() vplot(mtcars) |> mark_point(x = wt, y = mpg)

test_that("minor_breaks = waiver() keeps the minor breaks midway between breaks", {
  expect_equal(
    minor_of(pts() |> scale_x_continuous(minor_breaks = waiver())),
    minor_of(pts())
  )
  expect_equal(minor_of(pts()), c(1.5, 2.5, 3.5, 4.5, 5.5))
})

test_that("minor_breaks = NULL draws no minor gridlines", {
  p <- pts() |> scale_x_continuous(minor_breaks = NULL)
  expect_length(minor_of(p), 0L)
  sc <- vellumplot:::.build_panels(p)$scales$x
  expect_identical(sc$minor_breaks, numeric(0))
  # the major breaks are untouched
  expect_identical(sc$labels, vellumplot:::.build_panels(pts())$scales$x$labels)
  red <- function(q) {
    q <- q |> theme(panel.grid.minor = element_line(colour = "#FF0000"))
    grepl("#FF0000", plot_svg(q), ignore.case = TRUE)
  }
  expect_true(red(pts()))
  expect_false(red(
    pts() |>
      scale_x_continuous(minor_breaks = NULL) |>
      scale_y_continuous(minor_breaks = NULL)
  ))
})

test_that("minor_breaks as values keeps those inside the axis and off the breaks", {
  # x is padded to about 1.32 to 5.62: 1.25 and 7 are outside, 2 is a break
  p <- pts() |> scale_x_continuous(minor_breaks = c(0, 1.25, 2, 2.2, 7))
  expect_equal(minor_of(p), 2.2)
  # in data units on a transformed axis
  q <- pts() |> scale_y_log10(minor_breaks = c(12, 18, 25, 32))
  expect_equal(minor_of(q, "y"), log10(c(12, 18, 25, 32)))
})

test_that("with breaks = NULL, minor breaks give way to no major break", {
  # 2, 3, 4 and 5 are where the default breaks would be; none is drawn, so
  # every minor break inside the axis stays, as in ggplot2
  mb <- c(1.25, 2, 2.2, 3, 4.5, 5, 7)
  p <- pts() |> scale_x_continuous(breaks = NULL, minor_breaks = mb)
  expect_equal(minor_of(p), c(2, 2.2, 3, 4.5, 5))
  sc <- vellumplot:::.build_panels(p)$scales$x
  expect_length(sc$breaks, 0L)
  # a function with two arguments gets no breaks
  f2 <- function(lims, breaks) c(2, 3, breaks)
  expect_equal(
    minor_of(pts() |> scale_x_continuous(breaks = NULL, minor_breaks = f2)),
    c(2, 3)
  )
  # the minor gridlines are drawn
  q <- p |>
    scale_y_continuous(minor_breaks = NULL) |>
    theme(panel.grid.minor = element_line(colour = "#FF0000"))
  expect_true(grepl("#FF0000", plot_svg(q), ignore.case = TRUE))
  # on a date axis too, for minor_breaks and date_minor_breaks
  d <- data.frame(day = as.Date("2020-01-01") + 0:120, y = 1:121)
  dp <- vplot(d) |> mark_line(x = day, y = y)
  first <- as.Date(c("2020-02-01", "2020-03-01"))
  expect_equal(
    minor_of(dp |> scale_x_date(breaks = NULL, minor_breaks = first)),
    as.numeric(first)
  )
  monthly <- minor_of(
    dp |> scale_x_date(breaks = NULL, date_minor_breaks = "1 month")
  )
  expect_true(all(as.numeric(first) %in% monthly))
  if (requireNamespace("ggplot2", quietly = TRUE)) {
    gp <- ggplot2::ggplot_build(
      ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
        ggplot2::geom_point() +
        ggplot2::scale_x_continuous(breaks = NULL, minor_breaks = mb)
    )$layout$panel_params[[1]]$x
    expect_equal(minor_of(p), gp$minor_breaks[!is.na(gp$minor_breaks)])
  }
})

test_that("minor_breaks as a function is given the limits, and the breaks with two arguments", {
  seen <- NULL
  f <- function(lims) {
    seen <<- lims
    seq(floor(lims[1]), ceiling(lims[2]), by = 0.25)
  }
  p <- pts() |> scale_x_continuous(minor_breaks = f)
  m <- minor_of(p)
  # the padded limits, in data units
  dom <- vellumplot:::.build_panels(p)$scales$x$domain
  expect_equal(seen, dom)
  expect_equal(m, setdiff(seq(1.5, 5.5, by = 0.25), 2:5))
  f2 <- function(lims, breaks) breaks + 0.1
  expect_equal(
    minor_of(pts() |> scale_x_continuous(minor_breaks = f2)),
    c(2.1, 3.1, 4.1, 5.1)
  )
  # a sqrt axis gives and takes data units
  s <- pts() |> scale_y_sqrt(minor_breaks = scales::breaks_width(2))
  expect_equal(minor_of(s, "y")^2, c(12, 14, 16, 18, 22, 24, 26, 28, 32, 34))
})

test_that("the date scales take minor_breaks too", {
  d <- data.frame(day = as.Date("2020-01-01") + 0:120, y = 1:121)
  p <- vplot(d) |> mark_line(x = day, y = y)
  mb <- as.Date(c("2020-01-15", "2020-02-15", "2020-03-15"))
  expect_equal(
    minor_of(p |> scale_x_date(minor_breaks = mb)),
    as.numeric(mb)
  )
  seen <- NULL
  f <- function(lims) {
    seen <<- lims
    scales::breaks_width("1 week")(lims)
  }
  m <- minor_of(p |> scale_x_date(minor_breaks = f))
  expect_s3_class(seen, "Date")
  expect_true(all(diff(m) %% 7 == 0))
  expect_length(minor_of(p |> scale_x_date(minor_breaks = NULL)), 0L)
  # date_minor_breaks wins, as in ggplot2
  both <- p |>
    scale_x_date(date_minor_breaks = "1 week", minor_breaks = mb)
  expect_identical(
    minor_of(both),
    minor_of(p |> scale_x_date(date_minor_breaks = "1 week"))
  )
})

test_that("minor_breaks matches ggplot2's minor gridlines", {
  skip_if_not_installed("ggplot2")
  gmin <- function(g, aes = "x") {
    pp <- ggplot2::ggplot_build(g)$layout$panel_params[[1]][[aes]]
    m <- pp$minor_breaks
    b <- pp$breaks
    setdiff(m[!is.na(m)], b[!is.na(b)])
  }
  g <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point()
  f <- function(lims) seq(floor(lims[1]), ceiling(lims[2]), by = 0.25)
  for (mb in list(NULL, c(0, 1.25, 2, 2.2, 7), f)) {
    expect_equal(
      minor_of(pts() |> scale_x_continuous(minor_breaks = mb)),
      gmin(g + ggplot2::scale_x_continuous(minor_breaks = mb))
    )
  }
})

test_that("minor_breaks is checked", {
  expect_error(
    pts() |> scale_x_continuous(minor_breaks = NA),
    "not `NA`"
  )
  expect_error(
    pts() |> scale_x_continuous(minor_breaks = "a"),
    "minor_breaks"
  )
})

test_that("minor_breaks round-trips through the spec, but not as a function", {
  p <- pts() |> scale_x_continuous(minor_breaks = c(2.5, 3.5))
  x_of <- function(q) Filter(function(s) s@aesthetic == "x", q@scales)[[1]]
  expect_identical(
    x_of(spec_from_json(spec_to_json(p)))@minor_breaks,
    c(2.5, 3.5)
  )
  none <- pts() |> scale_x_continuous(minor_breaks = NULL)
  expect_false(x_of(spec_from_json(spec_to_json(none)))@minor_breaks)
  d <- data.frame(day = as.Date("2020-01-01") + 0:120, y = 1:121)
  mb <- as.Date(c("2020-01-15", "2020-02-15"))
  dp <- vplot(d) |> mark_line(x = day, y = y) |> scale_x_date(minor_breaks = mb)
  expect_identical(x_of(spec_from_json(spec_to_json(dp)))@minor_breaks, mb)
  fp <- pts() |> scale_x_continuous(minor_breaks = function(l) 1:6)
  expect_error(spec_to_json(fp), "minor_breaks")
  # Vega-Lite draws no minor gridlines: reported and left out
  expect_warning(spec_to_vegalite(fp), "minor_breaks")
})

test_that("a scale's hidden breaks stay marked hidden when the scale is rebuilt", {
  sc <- ScaleSpec(aesthetic = "x", type = "continuous", breaks = FALSE)
  computed <- .breaks_computed(sc)
  expect_null(computed@breaks)
  expect_true(computed@breaks_hidden)
  # the mark stays through a property change and when the scale is built
  # again from its properties
  expect_true(S7::set_props(computed, name = "x")@breaks_hidden)
  computed <- do.call(ScaleSpec, S7::props(computed))
  expect_true(computed@breaks_hidden)
  expect_identical(.drawn_majors(c(1, 2), computed), numeric(0))
  expect_false(.breaks_computed(ScaleSpec(aesthetic = "x"))@breaks_hidden)
  # the marker is not serialised
  p <- pts() |> scale_x_continuous(breaks = NULL)
  expect_false(grepl("breaks_hidden", spec_to_json(p), fixed = TRUE))
})
