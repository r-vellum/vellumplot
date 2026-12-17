# Bars under coord_polar() and coord_radial() draw as sectors (wedges).

polar_bar_data <- data.frame(g = c("a", "b", "c"), v = c(1, 2, 3))

test_that("polar bars fill their band by default", {
  w <- polar_sectors(
    vplot(polar_bar_data) |> mark_bar(x = g, y = v) |> coord_polar()
  )
  expect_equal(w$theta1 - w$theta0, rep(2 * pi / 3, 3))
})

test_that("a constant mark_bar(width =) narrows polar bars", {
  # coord_radial() pads the discrete angle 0.6 of a band each side, so its
  # turn spans 3.2 bands
  turns <- list(list(coord_polar, 3), list(coord_radial, 3.2))
  for (co in turns) {
    w <- polar_sectors(
      vplot(polar_bar_data) |> mark_bar(x = g, y = v, width = 0.9) |> co[[1]]()
    )
    expect_equal(w$theta1 - w$theta0, rep(0.9 * 2 * pi / co[[2]], 3))
  }
})

test_that("a constant width sets the rings when the bars run round, as ggplot2", {
  ring <- function(p) {
    w <- polar_sectors(p)
    rim <- max(w$r1)
    round(cbind(w$r0, w$r1) / rim, 6)
  }
  # a bullseye: ggplot2's rings sit at 0-0.2, 0.4-0.6 and 0.8-1 of the rim
  expect_equal(
    ring(
      vplot(polar_bar_data) |>
        mark_bar(x = g, y = v, width = 0.5) |>
        coord_polar(theta = "y")
    ),
    cbind(c(0, 0.4, 0.8), c(0.2, 0.6, 1))
  )
  # a pie still fills the disc, as in ggplot2: the radius spans the bar
  pie <- ring(
    vplot(polar_bar_data) |>
      mark_bar(x = "", y = v, fill = g, width = 0.5) |>
      coord_polar(theta = "y")
  )
  expect_equal(pie, cbind(rep(0, 3), rep(1, 3)))
})

dodge_bar_data <- data.frame(
  g = rep(c("a", "b", "c"), each = 2),
  h = rep(c("u", "v"), 3),
  v = 1:6
)

test_that("dodged polar bars split their band side by side", {
  w <- polar_sectors(
    vplot(dodge_bar_data) |>
      mark_bar(x = g, y = v, fill = h, position = "dodge") |>
      coord_polar()
  )
  # each of the six bars sweeps half its category's third of the circle,
  # and no two bars overlap
  expect_equal(w$theta1 - w$theta0, rep(pi / 3, 6))
  expect_length(unique(round(w$theta0, 6)), 6L)
  # mark_bar(width = 0.9) splits 90% of the band, as ggplot2 does
  w9 <- polar_sectors(
    vplot(dodge_bar_data) |>
      mark_bar(x = g, y = v, fill = h, position = "dodge", width = 0.9) |>
      coord_radial()
  )
  expect_equal(w9$theta1 - w9$theta0, rep(0.45 * 2 * pi / 3.2, 6))
})

test_that("dodged polar bars split their ring when the length runs round", {
  w <- polar_sectors(
    vplot(dodge_bar_data) |>
      mark_bar(x = g, y = v, fill = h, position = "dodge") |>
      coord_polar(theta = "y")
  )
  # six rings of equal width, one per bar: each half of its category's 90%,
  # on a radius from 0.55 to 3.45, as in ggplot2
  expect_equal(w$r1 - w$r0, rep(0.8 * 0.45 / 2.9, 6))
  expect_length(unique(round(w$r0, 6)), 6L)
  # each bar sweeps its own value on the theta scale, not a share of its
  # category's total; the bars are drawn in row order
  sweep <- w$theta1 - w$theta0
  expect_equal(sweep / sweep[1], 1:6)
})

test_that("polar bars measured in levels run from 0 to their level", {
  d <- data.frame(g = c("p", "q", "r"), lv = c("lo", "mid", "hi"))
  # the length on the radius: rings from the centre, as ggplot2's r range
  # runs from 0 to the last level
  p <- vplot(d) |> mark_bar(x = g, y = lv) |> coord_polar()
  expect_no_warning(rose <- polar_sectors(p))
  rim <- max(rose$r1)
  expect_equal(rose$r0, rep(0, 3))
  expect_equal(rose$r1 / rim, c(2, 3, 1) / 3)
  # the length on the angle: each bar sweeps from the start to its level
  w <- polar_sectors(
    vplot(d) |> mark_bar(x = g, y = lv) |> coord_polar(theta = "y")
  )
  expect_equal(w$theta1 - w$theta0, 2 * pi * c(2, 3, 1) / 3.5)
  # points on a discrete radius sit on rings, the first level at the centre
  pts <- vplot(d) |> mark_point(x = g, y = lv) |> coord_polar()
  expect_no_warning(vellum::as_vellum_scene(pts))
  b <- vellumplot:::.build_panels(pts)
  expect_equal(b$panels[[1]]$y_sc$domain, c(1, 3))
})

test_that("unstacked polar bars sweep their value on the theta scale", {
  d <- data.frame(g = c("a", "b", "c"), v = c(1, 2, 4))
  for (pos in c("identity", "nudge")) {
    w <- polar_sectors(
      vplot(d) |>
        mark_bar(x = g, y = v, position = pos) |>
        coord_polar(theta = "y")
    )
    # the angle shows the value: the longest bar closes the circle, the
    # others sweep their share of it, as ggplot2 maps them through y
    expect_equal(w$theta1 - w$theta0, 2 * pi * c(1, 2, 4) / 4)
  }
  # stacked slices of a pie still close the circle
  pie <- polar_sectors(
    vplot(d) |> mark_bar(x = "", y = v, fill = g) |> coord_polar(theta = "y")
  )
  expect_equal(sum(pie$theta1 - pie$theta0), 2 * pi)
})

test_that("polar bar lengths follow a transformed length scale", {
  d <- data.frame(g = c("a", "b", "c"), v = c(1, 4, 9))
  # on the radius: ggplot2's outer radii are sqrt(v) / 3 of the rim
  rose <- polar_sectors(
    vplot(d) |> mark_bar(x = g, y = v) |> scale_y_sqrt() |> coord_polar()
  )
  expect_equal(rose$r0, rep(0, 3))
  expect_equal(rose$r1 / max(rose$r1), c(1, 2, 3) / 3)
  # on the angle: each unstacked bar sweeps sqrt(v) / 3 of the turn
  for (pos in c("identity", "nudge")) {
    w <- polar_sectors(
      vplot(d) |>
        mark_bar(x = g, y = v, position = pos) |>
        scale_y_sqrt() |>
        coord_polar(theta = "y")
    )
    expect_equal(w$theta1 - w$theta0, 2 * pi * c(1, 2, 3) / 3)
  }
  dodged <- polar_sectors(
    vplot(dodge_bar_data) |>
      mark_bar(x = g, y = v, fill = h, position = "dodge") |>
      scale_y_sqrt() |>
      coord_polar(theta = "y")
  )
  expect_equal(
    dodged$theta1 - dodged$theta0,
    2 * pi * sqrt(1:6) / sqrt(6)
  )
})

test_that("stacked polar bars sweep their total on the theta scale", {
  sweep <- function(p) {
    w <- polar_sectors(p)
    (w$theta1 - w$theta0) / (2 * pi)
  }
  # a radial bar chart: each ring sweeps its share of the longest bar
  d <- data.frame(g = c("a", "b", "c"), v = c(1, 2, 4))
  expect_equal(
    sweep(vplot(d) |> mark_bar(x = g, y = v) |> coord_polar(theta = "y")),
    c(1, 2, 4) / 4
  )
  # a bullseye with unequal totals: the smaller ring stops short of the
  # circle, as in ggplot2
  b <- data.frame(
    g = rep(c("a", "b"), each = 2),
    h = rep(c("u", "w"), 2),
    v = c(1, 2, 3, 4)
  )
  expect_equal(
    sort(sweep(
      vplot(b) |> mark_bar(x = g, y = v, fill = h) |> coord_polar(theta = "y")
    )),
    c(1, 2, 3, 4) / 7
  )
  # under coord_radial() the rings follow the padded theta scale, as in
  # ggplot2: the longest bar stops short of the circle by the padding, and
  # the stacked bars sweep what unstacked ones do
  for (end in list(NULL, pi / 2)) {
    radial <- function(pos) {
      vplot(d) |>
        mark_bar(x = g, y = v, position = pos) |>
        coord_radial(theta = "y", start = -pi / 2, end = end)
    }
    full <- if (is.null(end)) 2 * pi else pi
    w <- polar_sectors(radial("stack"))
    expect_equal((w$theta1 - w$theta0) / full, c(1, 2, 4) / 4.4)
    expect_equal(polar_sectors(radial("identity")), w)
  }
})

test_that("polar bars follow a reversed scale, as ggplot2", {
  d <- data.frame(g = c("a", "b", "c"), v = c(1, 2, 4))
  # a reversed radius: the bars run in from the rim, ggplot2's inner radii
  # 0.75, 0.5 and 0 of it
  rose <- polar_sectors(
    vplot(d) |> mark_bar(x = g, y = v) |> scale_y_reverse() |> coord_polar()
  )
  rim <- max(rose$r1)
  expect_equal(rose$r0 / rim, c(0.75, 0.5, 0))
  expect_equal(rose$r1 / rim, rep(1, 3))
  # under coord_radial() the radius keeps its padding at both ends
  radial <- polar_sectors(
    vplot(d) |> mark_bar(x = g, y = v) |> scale_y_reverse() |> coord_radial()
  )
  expect_equal(radial$r0 / max(radial$r1), (0.2 + c(0.75, 0.5, 0) * 4) / 4.2)
  # a reversed angle: a pie still closes, its slices sized by their values
  p <- data.frame(g = c("a", "b"), v = c(1, 2))
  for (co in list(coord_polar, coord_radial)) {
    w <- polar_sectors(
      vplot(p) |>
        mark_bar(x = "", y = v, fill = g) |>
        scale_y_reverse() |>
        co(theta = "y")
    )
    expect_equal(w$theta1 - w$theta0, 2 * pi * c(1, 2) / 3)
  }
})

test_that("a pie closes the circle under coord_polar() and coord_radial()", {
  d <- data.frame(g = c("a", "b", "c"), n = c(3, 5, 2))
  for (co in list(coord_polar, coord_radial)) {
    w <- polar_sectors(
      vplot(d) |> mark_bar(x = "", y = n, fill = g) |> co(theta = "y")
    )
    expect_equal(w$theta1 - w$theta0, 2 * pi * c(3, 5, 2) / 10)
  }
})

test_that("mark_pie() and mark_donut() close the circle in every facet panel", {
  d <- data.frame(
    f = rep(c("p", "q"), each = 3),
    g = rep(c("a", "b", "c"), 2),
    n = c(3, 5, 2, 1, 1, 2)
  )
  share <- c(3, 5, 2, 1, 1, 2) / rep(c(10, 4), each = 3)
  for (pie in list(
    vplot(d) |> mark_pie(value = n, fill = g),
    vplot(d) |> mark_donut(value = n, fill = g),
    vplot(d) |> coord_radial(theta = "y") |> mark_pie(value = n, fill = g)
  )) {
    w <- polar_sectors(pie |> facet_wrap(~f))
    expect_equal((w$theta1 - w$theta0) / (2 * pi), share)
  }
  # a stacked bar pie under coord_polar() shares the facets' theta scale, as
  # in ggplot2: the smaller total stops short of the circle
  w <- polar_sectors(
    vplot(d) |>
      mark_bar(x = "", y = n, fill = g) |>
      coord_polar(theta = "y") |>
      facet_wrap(~f)
  )
  expect_equal((w$theta1 - w$theta0) / (2 * pi), c(3, 5, 2, 1, 1, 2) / 10)
})
