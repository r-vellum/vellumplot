# Bars under coord_polar() and coord_radial() draw as sectors (wedges).

polar_bar_data <- data.frame(g = c("a", "b", "c"), v = c(1, 2, 3))

test_that("polar bars fill their band by default", {
  w <- polar_sectors(
    vplot(polar_bar_data) |> mark_bar(x = g, y = v) |> coord_polar()
  )
  expect_equal(w$theta1 - w$theta0, rep(2 * pi / 3, 3))
})

test_that("a constant mark_bar(width =) narrows polar bars", {
  for (co in list(coord_polar, coord_radial)) {
    w <- polar_sectors(
      vplot(polar_bar_data) |> mark_bar(x = g, y = v, width = 0.9) |> co()
    )
    expect_equal(w$theta1 - w$theta0, rep(0.9 * 2 * pi / 3, 3))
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
