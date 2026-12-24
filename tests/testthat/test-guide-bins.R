# guide_bins(): binned legends with the bin boundaries on an axis.

# The legend text labels drawn (in order), from the SVG (axis labels blanked).
legend_texts <- function(p) {
  p <- p |>
    theme(axis.text.x = element_blank(), axis.text.y = element_blank())
  s <- plot_svg(p)
  m <- regmatches(s, gregexpr("<text[^>]*>[^<]*</text>", s))[[1]]
  m <- m[grepl('font-size="12"', m, fixed = TRUE)]
  sub("^<text[^>]*>([^<]*)</text>$", "\\1", m)
}

sized <- function() {
  vplot(mtcars) |>
    mark_point(x = wt, y = mpg, size = hp) |>
    scale_size_binned()
}

test_that("guide_bins() validates and records its options", {
  g <- guide_bins(show.limits = TRUE, reverse = TRUE, title = "HP")
  expect_identical(g$kind, "bins")
  expect_true(g$show.limits)
  expect_true(g$reverse)
  expect_true(g$axis)
  expect_error(guide_bins(show.limits = NA), "show.limits")
  expect_error(guide_bins(axis = "yes"), "axis")
})

test_that("a binned size scale under guide_bins() keys its bins", {
  p <- sized() |> guides(size = guide_bins(title = "Power"))
  sc <- vellumplot:::.build_panels(p)$scales$size
  expect_true(sc$bins)
  expect_false(sc$bins_limits)
  expect_identical(sc$name, "Power")
  k <- length(sc$legend_sizes)
  expect_length(sc$bin_breaks, k + 1L)
  expect_false(is.unsorted(sc$bin_breaks))
  # the drawn labels are the inner boundaries, not interval strings
  labs <- legend_texts(p)
  inner <- vellumplot:::.steps_break_labels(list(breaks = sc$bin_breaks))
  inner <- inner[-c(1L, k + 1L)]
  expect_identical(labs, inner)
  expect_false(any(grepl("[", labs, fixed = TRUE)))
  # never merged into another legend
  gl <- vellumplot:::.legend_guides(vellumplot:::.build_panels(p)$scales)
  expect_length(gl, 1L)
  expect_identical(gl[[1]]$kind, "size")
})

test_that("show.limits labels the outer limits; reverse flips the keys", {
  p <- sized() |> guides(size = guide_bins(show.limits = TRUE))
  sc <- vellumplot:::.build_panels(p)$scales$size
  labs <- legend_texts(p)
  expect_length(labs, length(sc$bin_breaks))
  r <- sized() |> guides(size = guide_bins(reverse = TRUE))
  sr <- vellumplot:::.build_panels(r)$scales$size
  expect_identical(sr$bin_breaks, rev(sc$bin_breaks))
  expect_identical(sr$legend_sizes, rev(sc$legend_sizes))
  expect_identical(
    legend_texts(r),
    rev(legend_texts(sized() |> guides(size = guide_bins())))
  )
})

test_that("binned colour scales take guide_bins() too", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = qsec) |>
    scale_color_binned(n = 4) |>
    guides(color = guide_bins(show.limits = TRUE))
  sc <- vellumplot:::.build_panels(p)$scales$color
  expect_true(sc$bins)
  expect_equal(sc$bin_breaks, sort(as.numeric(sc$breaks)))
  expect_length(legend_texts(p), length(sc$breaks))
  # and the fill scale, with its square swatches
  f <- vplot(data.frame(x = 1:6, y = 1, v = c(1, 3, 5, 7, 9, 11))) |>
    mark_tile(x = x, y = y, fill = v) |>
    scale_fill_binned(breaks = c(0, 4, 8, 12)) |>
    guides(fill = guide_bins())
  sf <- vellumplot:::.build_panels(f)$scales$fill
  expect_true(sf$bins)
  # ggplot2's binning (#254): the outer edges are the data limits, 1 and 11,
  # so the user's 0 and 12 fall outside and only 4 and 8 are labelled
  expect_equal(sf$bin_breaks, c(1, 4, 8, 11))
  expect_identical(legend_texts(f), c("4", "8"))
})

test_that("bins legends lay out vertically and horizontally", {
  m <- vellumplot:::.legend_metrics(vellumplot:::.resolve_theme(vellumplot:::.theme_default()))
  p <- sized() |> guides(size = guide_bins())
  sc <- vellumplot:::.build_panels(p)$scales$size
  g <- list(kind = "size", sc = sc, key = "size")
  v <- vellumplot:::.bins_geom(g, m)
  h <- vellumplot:::.bins_geom(g, m, horizontal = TRUE)
  k <- length(sc$legend_sizes)
  # keys stacked edge to edge (no row gap), the title above
  expect_equal(v$height, v$th + k * v$pitch)
  expect_equal(vellumplot:::.guide_height_mm(g, m), v$height)
  expect_equal(vellumplot:::.guide_width_mm(g, m), h$width)
  expect_gt(h$width, v$width)
  # show.limits adds headroom for the end labels
  gl <- g
  gl$sc$bins_limits <- TRUE
  expect_gt(vellumplot:::.bins_geom(gl, m)$height, v$height)
  # bottom legend renders, labels drawn once each
  b <- p |> theme(legend.position = "bottom")
  expect_no_error(vellum::as_vellum_scene(b))
  expect_identical(legend_texts(b), legend_texts(p))
  # without the axis: no axis line, labels kept
  a <- sized() |> guides(size = guide_bins(axis = FALSE))
  expect_identical(legend_texts(a), legend_texts(p))
  seg <- function(p) {
    el <- vellum::vl_scene_model(vellum::as_vellum_scene(p))$elements
    sum(el$mark == "segment", na.rm = TRUE)
  }
  expect_lt(seg(a), seg(p))
})

test_that("guide_bins() bins a continuous scale at its breaks, as ggplot2", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  mids <- c(76, 125, 175, 225, 275, 317.5)
  bounds <- c(52, 100, 150, 200, 250, 300, 335)
  for (aes in c("size", "alpha")) {
    q <- p |>
      mark_point(x = wt, y = mpg, !!!rlang::set_names(list(quote(hp)), aes))
    plain <- vellumplot:::.build_panels(q)$scales[[aes]]
    q <- do.call(guides, c(list(q), rlang::set_names(list(guide_bins()), aes)))
    expect_no_warning(sc <- vellumplot:::.build_panels(q)$scales[[aes]])
    expect_true(sc$bins)
    expect_equal(sc$bin_breaks, bounds)
    field <- if (aes == "size") "legend_sizes" else "legend_alphas"
    expect_equal(sc[[field]], plain$map(mids))
    # the marks keep their continuous mapping
    expect_identical(sc$type, "continuous")
    expect_identical(legend_texts(q), c("100", "150", "200", "250", "300"))
  }
  col <- p |>
    mark_point(x = wt, y = mpg, color = hp) |>
    guides(color = guide_bins(reverse = TRUE))
  expect_no_warning(sc <- vellumplot:::.build_panels(col)$scales$color)
  expect_equal(sc$bin_breaks, rev(bounds))
  expect_identical(sc$keyed$colors, rev(unname(sc$map(mids))))
  gl <- vellumplot:::.legend_guides(vellumplot:::.build_panels(col)$scales)
  expect_identical(gl[[1]]$kind, "color_discrete")
  expect_true(gl[[1]]$sc$bins)
  expect_identical(
    legend_texts(col),
    c("300", "250", "200", "150", "100")
  )
})

test_that("guide_bins() on a discrete scale warns and keeps its legend", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    guides(color = guide_bins())
  expect_warning(
    sc <- vellumplot:::.build_panels(p)$scales$color,
    "needs a binned or continuous scale"
  )
  expect_null(sc$bins)
})

test_that("guide_bins() survives the spec round trip", {
  p <- sized() |> guides(size = guide_bins(show.limits = TRUE))
  q <- from_spec(as_spec(p))
  gd <- Filter(function(s) !is.null(s@guide), q@scales)[[1]]@guide
  expect_identical(gd$kind, "bins")
  expect_true(gd$show.limits)
})

test_that("a continuous scale's bins carry its labels, limits included, as ggplot2", {
  skip_if_not_installed("ggplot2")
  # the labels drawn, as ggplot2's guide data gives them with the outer ones
  # only where it draws them
  drawn <- function(p, aes = "color") {
    sc <- vellumplot:::.build_panels(p)$scales[[aes]]
    if (isTRUE(sc$stepped)) {
      sl <- vellumplot:::.steps_labels(vellumplot:::.continuous_as_steps(sc))
      return(sl$labs[sl$shown])
    }
    vellumplot:::.bins_labels(sc)[vellumplot:::.bins_shown(sc) + 1L]
  }
  gg <- function(g, aes = "colour") {
    l <- ggplot2::get_guide_data(g, aes)$.label
    as.character(l[!is.na(l)])
  }
  hp <- function(x) paste0(x, "hp")
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  g <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg, colour = hp)) +
    ggplot2::geom_point()
  # a labelling function labels the limits too
  q <- p |>
    scale_color_continuous(labels = hp) |>
    guides(color = guide_bins(show.limits = TRUE))
  expect_identical(
    drawn(q),
    gg(
      g +
        ggplot2::scale_colour_continuous(labels = hp) +
        ggplot2::guides(colour = ggplot2::guide_bins(show.limits = TRUE))
    )
  )
  expect_identical(
    legend_texts(q),
    c("52hp", "100hp", "150hp", "200hp", "250hp", "300hp", "335hp")
  )
  # fixed labels give the limits none
  expect_identical(
    drawn(
      p |>
        scale_color_continuous(
          breaks = c(100, 200, 300),
          labels = c("a", "b", "c")
        ) |>
        guides(color = guide_bins(show.limits = TRUE))
    ),
    c("a", "b", "c")
  )
  # a break on a limit keeps its label without show.limits
  on <- c(52, 200, 335)
  gon <- gg(
    g +
      ggplot2::scale_colour_continuous(breaks = on) +
      ggplot2::guides(colour = ggplot2::guide_bins())
  )
  expect_identical(
    drawn(
      p |> scale_color_continuous(breaks = on) |> guides(color = guide_bins())
    ),
    gon
  )
  expect_identical(
    drawn(
      p |>
        scale_color_continuous(breaks = on) |>
        guides(color = guide_coloursteps())
    ),
    gon
  )
  # a date scale labels its limits as dates
  d <- data.frame(x = 1:31, day = as.Date("2020-01-01") + 0:30)
  gd <- ggplot2::ggplot(d, ggplot2::aes(x, x, colour = day, size = day)) +
    ggplot2::geom_point()
  want <- gg(
    gd + ggplot2::guides(colour = ggplot2::guide_bins(show.limits = TRUE))
  )
  vd <- vplot(d) |> mark_point(x = x, y = x, color = day)
  expect_identical(
    drawn(vd |> guides(color = guide_bins(show.limits = TRUE))),
    want
  )
  expect_identical(
    drawn(vd |> guides(color = guide_coloursteps(show.limits = TRUE))),
    want
  )
  expect_identical(
    drawn(
      vplot(d) |>
        mark_point(x = x, y = x, size = day) |>
        guides(size = guide_bins(show.limits = TRUE)),
      "size"
    ),
    gg(
      gd + ggplot2::guides(size = ggplot2::guide_bins(show.limits = TRUE)),
      "size"
    )
  )
})
