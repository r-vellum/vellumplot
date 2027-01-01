# Binned position scales: scale_x_binned() / scale_y_binned() bin a continuous
# axis (ticks at boundaries, data at bin centres).

test_that("scale_x/y_binned() declare a binned position scale", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> scale_x_binned(n = 6)
  sc <- Filter(function(s) s@aesthetic == "x", p@scales)
  expect_length(sc, 1L)
  expect_identical(sc[[1]]@type, "binned")
  expect_identical(sc[[1]]@n, 6)
})

test_that("a binned position scale ticks at boundaries and maps to bin centres", {
  sc <- .train_position_binned(
    "x",
    mtcars$wt,
    ScaleSpec(
      aesthetic = "x",
      type = "binned",
      style = "equal",
      n = 5,
      show_limits = TRUE
    ),
    "wt"
  )
  expect_identical(sc$type, "binned")
  expect_false(sc$discrete)
  expect_length(sc$breaks, 6L) # n+1 boundaries
  expect_equal(sc$band_width, diff(sc$breaks)[1]) # equal bins -> uniform width
  # a value in the first bin maps to that bin's centre
  b <- sc$breaks
  expect_equal(sc$map(b[1] + 1e-6), (b[1] + b[2]) / 2)
  # the top edge lands in the last bin (rightmost.closed)
  expect_equal(sc$map(max(b)), (b[length(b) - 1] + b[length(b)]) / 2)
})

test_that("explicit breaks override style/n", {
  sc <- .train_position_binned(
    "x",
    1:100,
    ScaleSpec(aesthetic = "x", type = "binned", breaks = c(0, 25, 50, 100)),
    "x"
  )
  # framed by range(data, breaks) = 0..100, whose ends are both breaks
  expect_equal(sc$breaks, c(0, 25, 50, 100))
  expect_equal(sc$map(10), 12.5)
})

test_that("binned position scales tick their outer limits only under show.limits", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  # as in ggplot2: the outer bin edges (1.5 and 5.5) bound the bins but get no
  # tick or label by default
  x <- build_panels(p |> scale_x_binned())$scales$x
  expect_equal(x$breaks, seq(2, 5, by = 0.5))
  expect_identical(x$labels, format(seq(2, 5, by = 0.5), trim = TRUE))
  expect_equal(x$data_range, c(1.5, 5.5))
  expect_equal(x$map(1.6), 1.75)
  shown <- build_panels(p |> scale_x_binned(show.limits = TRUE))$scales$x
  expect_equal(shown$breaks, seq(1.5, 5.5, by = 0.5))
  expect_identical(shown$labels, format(seq(1.5, 5.5, by = 0.5), trim = TRUE))
  # the y axis too, with labels given for the shown breaks only
  y <- build_panels(
    p |> scale_y_binned(n = 4, labels = c("a", "b", "c", "d"))
  )$scales$y
  expect_equal(y$breaks, c(15, 20, 25, 30))
  expect_identical(y$labels, c("a", "b", "c", "d"))
  # explicit breaks are framed by the data range (1.513 to 5.424), which is
  # ticked only under show.limits, as in ggplot2
  ub <- build_panels(p |> scale_x_binned(breaks = c(2, 3, 4)))$scales$x
  expect_equal(ub$breaks, c(2, 3, 4))
  expect_equal(ub$data_range, range(mtcars$wt))
  expect_equal(ub$map(1.6), mean(c(min(mtcars$wt), 2)))
  ubl <- build_panels(
    p |> scale_x_binned(breaks = c(2, 3, 4), show.limits = TRUE)
  )$scales$x
  expect_equal(ubl$breaks, c(min(mtcars$wt), 2, 3, 4, max(mtcars$wt)))
  # breaks beyond the data widen the limits to range(data, breaks) and keep
  # their ticks, as ggplot2 4.0 does
  gg <- function(b) {
    x <- build_panels(p |> scale_x_binned(breaks = b))$scales$x
    list(breaks = x$breaks, centres = sort(unique(x$map(mtcars$wt))))
  }
  expect_equal(gg(c(1, 3, 6)), list(breaks = c(1, 3, 6), centres = c(2, 4.5)))
  expect_equal(
    gg(c(1, 3, max(mtcars$wt), 6))$breaks,
    c(1, 3, max(mtcars$wt), 6)
  )
  expect_equal(gg(c(1, 2, 3, 4))$breaks, 1:4)
  expect_equal(gg(c(0, 10)), list(breaks = c(0, 10), centres = 5))
  expect_equal(gg(0:6)$breaks, 0:6)
  wide <- build_panels(p |> scale_x_binned(breaks = c(1, 3, 6)))$scales$x
  expect_equal(wide$domain, c(0.75, 6.25))
  top <- build_panels(
    p |> scale_x_binned(breaks = c(1, 2, 3, 4), show.limits = TRUE)
  )$scales$x
  expect_equal(top$breaks, c(1, 2, 3, 4, max(mtcars$wt)))
  expect_error(scale_x_binned(p, show.limits = NA), "show.limits")
})

test_that("binned position renders points", {
  f <- tempfile(fileext = ".svg")
  on.exit(unlink(f), add = TRUE)
  expect_no_error(render_plot(
    vplot(mtcars) |> mark_point(x = wt, y = mpg) |> scale_x_binned(n = 6),
    f
  ))
})

test_that("a counting mark_bar() on a binned x counts each bin, as ggplot2's", {
  skip_if_not_installed("ggplot2")
  p <- vplot(mtcars) |> mark_bar(x = wt) |> scale_x_binned(n = 6)
  g <- ggplot2::ggplot(mtcars, ggplot2::aes(wt)) +
    ggplot2::geom_bar() +
    ggplot2::scale_x_binned(n.breaks = 6)
  expect_equal(d2_rects(p), d2_gg_rects(g))
  # the axis ticks the weights' bin edges, as with an explicit length
  sc <- build_panels(p)$scales$x
  explicit <- build_panels(
    vplot(mtcars) |> mark_bar(x = wt, y = 1) |> scale_x_binned(n = 6)
  )$scales$x
  expect_equal(sc$breaks, explicit$breaks)
  expect_equal(sc$domain, explicit$domain)
  expect_true(all(sc$breaks >= min(mtcars$wt) & sc$breaks <= max(mtcars$wt)))
})

test_that("a value on a bin edge counts in the lower bin, as ggplot2's", {
  skip_if_not_installed("ggplot2")
  brks <- c(100, 150, 200, 250)
  p <- vplot(mtcars) |> mark_bar(x = hp) |> scale_x_binned(breaks = brks)
  g <- ggplot2::ggplot(mtcars, ggplot2::aes(hp)) +
    ggplot2::geom_bar() +
    ggplot2::scale_x_binned(breaks = brks)
  expect_equal(d2_rects(p), d2_gg_rects(g))
  expect_equal(d2_rects(p)$ymax, c(9, 10, 6, 5, 2))
  sc <- build_panels(p)$scales$x
  # a point on an edge sits in the bin below it too
  expect_equal(sc$map(100), sc$map(99))
  expect_equal(sc$map(150), sc$map(100.5))
})

test_that("a counting bar fills 90% of its own bin, the wider outer bins too, as ggplot2's", {
  skip_if_not_installed("ggplot2")
  brks <- c(100, 200, 300)
  p <- vplot(mtcars) |> mark_bar(x = hp) |> scale_x_binned(breaks = brks)
  g <- ggplot2::ggplot(mtcars, ggplot2::aes(hp)) +
    ggplot2::geom_bar() +
    ggplot2::scale_x_binned(breaks = brks)
  r <- d2_rects(p)
  expect_equal(r, d2_gg_rects(g))
  # the outer bins run to the data's limits: 52..100 and 300..335
  expect_equal(r$xmax - r$xmin, 0.9 * c(48, 100, 100, 35))
  # grouped and stacked, and horizontal on a binned y, alike
  pg <- vplot(mtcars) |>
    mark_bar(x = hp, fill = factor(am)) |>
    scale_x_binned(breaks = brks)
  gg <- ggplot2::ggplot(mtcars, ggplot2::aes(hp, fill = factor(am))) +
    ggplot2::geom_bar() +
    ggplot2::scale_x_binned(breaks = brks)
  expect_equal(d2_rects(pg), d2_gg_rects(gg))
  ph <- vplot(mtcars) |> mark_bar(y = hp) |> scale_y_binned(breaks = brks)
  v <- build_panels(ph)$panels[[1]]$resolved[[1]]$values
  expect_equal(sort(v$width), sort(0.9 * c(48, 100, 100, 35)))
})

test_that("a counting bar on bins with non-dyadic edges keeps every bar, at 90% of its bin", {
  set.seed(1)
  d <- data.frame(v = runif(50))
  for (b in list(c(0.1, 0.2, 0.3, 0.7), c(1 / 3, 2 / 3), seq(0.1, 0.9, 0.1))) {
    p <- vplot(d) |> mark_bar(x = v) |> scale_x_binned(breaks = b)
    v <- build_panels(p)$panels[[1]]$resolved[[1]]$values
    edges <- c(min(d$v), b, max(d$v))
    expect_false(anyNA(v$width))
    expect_equal(sort(v$width), sort(0.9 * diff(edges)), tolerance = 1e-9)
    expect_equal(nrow(d2_rects(p)), length(b) + 1L)
  }
})

test_that("a counting bar's bins on a binned x hold every row", {
  p <- vplot(mtcars) |> mark_bar(x = hp) |> scale_x_binned()
  v <- build_panels(p)$panels[[1]]$resolved[[1]]$values
  expect_equal(sum(v$y), nrow(mtcars))
  expect_false(anyDuplicated(v$x) > 0)
  # grouped bars count each group's rows per bin
  p <- vplot(mtcars) |> mark_bar(x = hp, fill = factor(am)) |> scale_x_binned()
  v <- build_panels(p)$panels[[1]]$resolved[[1]]$values
  expect_equal(sum(v$ymax - v$ymin), nrow(mtcars))
  expect_lte(length(unique(v$x)), length(build_panels(p)$scales$x$breaks) + 1L)
})

test_that("a counting horizontal bar on a binned y counts each bin", {
  p <- vplot(mtcars) |> mark_bar(y = hp) |> scale_y_binned()
  b <- build_panels(p)
  v <- b$panels[[1]]$resolved[[1]]$values
  expect_equal(sum(v$x), nrow(mtcars))
  expect_true(all(b$scales$y$breaks > min(mtcars$hp)))
})

test_that("facetted counting bars on a binned x share the bins", {
  p <- vplot(mtcars) |>
    mark_bar(x = hp) |>
    scale_x_binned() |>
    facet_wrap(~am)
  b <- build_panels(p)
  totals <- vapply(
    b$panels,
    function(pn) sum(pn$resolved[[1]]$values$y),
    numeric(1)
  )
  expect_equal(sum(totals), nrow(mtcars))
  centres <- unique(unlist(lapply(b$panels, function(pn) {
    pn$resolved[[1]]$values$x
  })))
  expect_true(all(b$scales$x$map(centres) == centres))
})

# scale_*_steps aliases for the binned colour scales.

test_that("scale_color_steps / scale_fill_steps are ggplot2's two-colour scales", {
  expect_identical(scale_colour_steps, scale_color_steps)
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  expect_no_error(plot_svg(scale_color_steps(p, low = "white", n.breaks = 4)))
})

d <- data.frame(x = 1:10, y = 1:10, g = rep(c("a", "b"), 5))

test_that("binned scales validate n and style up front", {
  base <- vplot(d) |> mark_point(x = x, y = y)
  expect_error(base |> scale_x_binned(n = -2), "positive integer")
  expect_error(base |> scale_x_binned(n = c(3, 4)), "positive integer")
  expect_error(
    base |> scale_x_binned(style = c("pretty", "equal")),
    "single string"
  )
  expect_no_error(base |> scale_x_binned(n = 5))
})

test_that("binned 'pretty' breaks bracket the data extremes", {
  brks <- vellumplot:::.binned_breaks(c(2, 15, 38), n = 4, style = "pretty")
  expect_lte(min(brks), 2) # a cut at/below the minimum
  expect_gte(max(brks), 38) # a cut at/above the maximum
  # Every data value lands inside a class (findInterval within [1, k]).
  k <- length(brks) - 1L
  idx <- findInterval(c(2, 15, 38), brks, rightmost.closed = TRUE)
  expect_true(all(idx >= 1L & idx <= k))
})

test_that("binned colour scales draw colour steps by default, as in ggplot2", {
  d <- data.frame(x = 1:10, y = 1:10, v = c(NA, 2:10 * 10))
  base <- vplot(d) |> mark_point(x = x, y = y, color = v)
  for (p in list(
    scale_color_binned(base),
    scale_color_steps(base),
    scale_color_fermenter(base),
    scale_color_viridis_b(base),
    scale_color_binned(base, style = "quantile", n = 4)
  )) {
    expect_identical(guide_kinds(p), "color_steps")
  }
  # labelled at the boundaries, as ggplot2's guide_coloursteps() labels 40,
  # 60 and 80 for scale_colour_binned() here
  expect_identical(
    drawn_text(layout_scene(scale_color_binned(base)))$label |>
      intersect(c("40", "60", "80", "(40, 60]")),
    c("40", "60", "80")
  )
  # guide_legend() draws one key per break, labelled as the break, as
  # ggplot2 4.x does (its guide data for scale_colour_binned() here keys 40,
  # 60 and 80); labels, one per break, keep the stepped bar
  expect_identical(
    guide_kinds(base |> scale_color_binned() |> guides(color = guide_legend())),
    "color_discrete"
  )
  keyed <- base |> scale_color_binned() |> guides(color = guide_legend())
  expect_identical(
    drawn_text(layout_scene(keyed))$label |>
      intersect(c("40", "60", "80", "(40, 60]")),
    c("40", "60", "80")
  )
  expect_identical(
    guide_kinds(
      scale_color_binned(base, breaks = c(40, 60), labels = c("lo", "hi"))
    ),
    "color_steps"
  )
})

test_that("a binned colour and fill scale of one variable draw one stepped bar", {
  d <- data.frame(x = 1:10, y = 1:10, v = 1:10 * 10)
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = v, fill = v) |>
    scale_color_binned() |>
    scale_fill_binned()
  expect_identical(guide_kinds(p), "color_steps")
  # a different palette keeps them apart
  expect_identical(
    guide_kinds(scale_fill_viridis_b(p)),
    c("color_steps", "color_steps")
  )
})

test_that("binned colour scales take na.value, grey50 by default, with na_value as an alias", {
  withr::local_options(lifecycle_verbosity = "warning")
  d <- data.frame(x = 1:4, y = 1:4, v = c(10, 20, NA, 40))
  base <- vplot(d) |> mark_point(x = x, y = y, color = v)
  na_of <- function(p) train_scales(p)$color$map(NA)
  expect_identical(na_of(base |> scale_color_binned()), "grey50")
  expect_identical(na_of(base |> scale_color_binned(na.value = "red")), "red")
  expect_warning(
    old <- base |> scale_color_binned(na_value = "blue"),
    "na\\.value"
  )
  expect_identical(na_of(old), "blue")
  bar <- vplot(d) |> mark_bar(x = x, y = y, fill = v)
  expect_identical(
    train_scales(bar |> scale_fill_binned(na.value = "red"))$fill$map(NA),
    "red"
  )
})
