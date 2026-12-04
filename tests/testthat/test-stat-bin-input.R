# A bin layer bins one continuous position, as ggplot2's stat_bin() requires
# (VP-327).

test_that("a histogram of a discrete position aborts", {
  m <- mtcars
  m$cyl <- factor(m$cyl)
  expect_error(
    as_vellum_scene(vplot(m) |> mark_histogram(x = cyl)),
    class = "vellumplot_stat_bin_input"
  )
  expect_error(
    as_vellum_scene(vplot(m) |> mark_histogram(y = cyl)),
    class = "vellumplot_stat_bin_input"
  )
  expect_error(
    as_vellum_scene(vplot(m) |> mark_histogram(x = cyl) |> facet_wrap(~am)),
    class = "vellumplot_stat_bin_input"
  )
  expect_snapshot(
    as_vellum_scene(vplot(m) |> mark_histogram(x = cyl)),
    error = TRUE
  )
  expect_snapshot(
    as_vellum_scene(vplot(m) |> mark_histogram(y = cyl)),
    error = TRUE
  )
})

test_that("a histogram with both x and y aborts", {
  expect_error(
    as_vellum_scene(vplot(mtcars) |> mark_histogram(x = mpg, y = wt)),
    class = "vellumplot_stat_bin_input"
  )
  expect_snapshot(
    as_vellum_scene(vplot(mtcars) |> mark_freqpoly(x = mpg, y = wt)),
    error = TRUE
  )
  # a computed y is the stat's own, not a second position
  expect_no_error(
    as_vellum_scene(
      vplot(mtcars) |> mark_histogram(x = mpg, y = after_stat(density))
    )
  )
  expect_no_error(as_vellum_scene(vplot(mtcars) |> mark_histogram(y = mpg)))
})

test_that("ggplot2 rejects the same histograms", {
  skip_if_not_installed("ggplot2")
  m <- mtcars
  m$cyl <- factor(m$cyl)
  aes <- ggplot2::aes
  expect_error(ggplot2::ggplot_build(
    ggplot2::ggplot(m, aes(cyl)) + ggplot2::geom_histogram()
  ))
  expect_error(ggplot2::ggplot_build(
    ggplot2::ggplot(m, aes(mpg, wt)) + ggplot2::geom_histogram()
  ))
})
