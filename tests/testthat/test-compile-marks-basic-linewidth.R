# A mapped linewidth drawn per element (bars, rules) or per group (polygons,
# bands, smooths, contours), as ggplot2 draws its `layer_data()` linewidth:
# each width is the linewidth scale's map of the row's value, the one the
# legend keys draw.

lw <- data.frame(
  x = 1:3,
  y = c(2, 4, 3),
  w = c(1, 2, 3),
  g = c("a", "b", "c")
)
lw_mapped <- scales::rescale(lw$w, to = c(0.5, 4))

test_that("bars and rules draw a mapped linewidth per element", {
  bars <- vplot(lw) |>
    mark_bar(x = g, y = y, color = "black", fill = "grey", linewidth = w)
  expect_equal(mark_widths(bars), lw_mapped, tolerance = 1e-6)
  # the legend's key for 2 is drawn at the width of the bar for 2
  sc <- .build_panels(bars)$scales$linewidth
  expect_equal(sc$legend_widths[sc$legend_breaks == 2], lw_mapped[2])
  hline <- vplot(lw) |> mark_rule(yintercept = y, linewidth = w)
  expect_equal(mark_widths(hline), lw_mapped, tolerance = 1e-6)
  vline <- vplot(lw) |> mark_rule(xintercept = x, linewidth = w)
  expect_equal(mark_widths(vline), lw_mapped, tolerance = 1e-6)
  # a pie's wedges too
  pie <- vplot(lw) |>
    mark_bar(x = 1, y = y, fill = g, color = "black", linewidth = w) |>
    coord_polar(theta = "y")
  expect_equal(mark_widths(pie), lw_mapped, tolerance = 1e-6)
})

test_that("polygons, hulls and bands draw a mapped linewidth per group", {
  pd <- data.frame(
    x = c(0, 1, 1, 2, 3, 3, 4, 5, 5),
    y = c(0, 0, 1, 0, 0, 1, 0, 0, 1),
    id = rep(1:3, each = 3),
    w = rep(lw$w, each = 3)
  )
  poly <- vplot(pd) |>
    mark_polygon(
      x = x,
      y = y,
      group = id,
      color = "black",
      fill = "grey",
      linewidth = w
    )
  expect_equal(mark_widths(poly), lw_mapped, tolerance = 1e-6)
  hull <- vplot(pd) |> mark_hull(x = x, y = y, group = id, linewidth = w)
  expect_equal(mark_widths(hull), lw_mapped, tolerance = 1e-6)
  bd <- data.frame(
    x = rep(1:3, 3),
    y = c(1, 2, 1, 2, 3, 2, 3, 4, 3),
    g = rep(c("a", "b", "c"), each = 3),
    w = rep(lw$w, each = 3)
  )
  area <- vplot(bd) |>
    mark_area(
      x = x,
      y = y,
      fill = g,
      color = "black",
      linewidth = w,
      position = "identity"
    )
  expect_equal(mark_widths(area), lw_mapped, tolerance = 1e-6)
  # a ribbon strokes both boundaries
  ribbon <- vplot(bd) |>
    mark_ribbon(
      x = x,
      ymin = y - 1,
      ymax = y,
      fill = g,
      color = "black",
      linewidth = w
    )
  expect_equal(mark_widths(ribbon), rep(lw_mapped, each = 2), tolerance = 1e-6)
})

test_that("a band refuses a linewidth that varies along one area, as ggplot2", {
  bd <- data.frame(x = 1:3, y = c(1, 2, 1), w = c(1, 2, 3))
  expect_error(
    mark_widths(
      vplot(bd) |> mark_area(x = x, y = y, color = "black", linewidth = w)
    ),
    "can't vary linewidth continuously along one area"
  )
})

test_that("smooths and contours draw a mapped linewidth per line", {
  sm <- vplot(mtcars) |>
    mark_smooth(
      x = wt,
      y = mpg,
      linewidth = am,
      group = am,
      method = "lm",
      formula = y ~ x
    )
  expect_equal(
    mark_widths(sm),
    c(0.5, 4),
    tolerance = 1e-6
  )
  ct <- vplot(faithful) |>
    mark_density_2d(x = eruptions, y = waiting, linewidth = after_stat(level))
  w <- mark_widths(ct)
  expect_gt(length(unique(w)), 3L)
  expect_equal(range(w), c(0.5, 4), tolerance = 1e-6)
})

test_that("a missing mapped linewidth strokes no outline and keeps the fill", {
  d <- data.frame(
    x = 1:3,
    y = c(2, 4, 3),
    w = c(1, NA, 3),
    g = c("a", "b", "c")
  )
  bars <- vplot(d) |>
    mark_bar(x = g, y = y, color = "black", fill = "grey", linewidth = w)
  expect_no_warning(svg <- scene_svg_of(bars))
  # all three bars keep their fill (the legend's keys left out)
  svg <- sub('data-vellum-panel="legend.*', "", svg)
  expect_equal(lengths(gregexpr('fill="#bebebe"', svg, fixed = TRUE)), 3L)
  # the other bars keep their widths
  expect_equal(mark_widths(bars), c(0.5, 4), tolerance = 1e-6)
})

test_that("a polygon whose linewidth varies by vertex draws once at its first row's width", {
  d <- data.frame(x = c(0, 1, 1, 0), y = c(0, 0, 1, 1), w = 1:4)
  p <- vplot(d) |>
    mark_polygon(x = x, y = y, linewidth = w, color = "black", fill = "grey")
  svg <- sub('data-vellum-panel="legend.*', "", scene_svg_of(p))
  expect_equal(lengths(gregexpr('fill="#bebebe"', svg, fixed = TRUE)), 1L)
  expect_equal(mark_widths(p), 0.5, tolerance = 1e-6)
})
