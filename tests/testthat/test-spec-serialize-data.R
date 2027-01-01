test_that("a difftime column round-trips through JSON with its units", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(g = c("a", "b", "c"))
  d$t <- as.difftime(c(1.5, 2, 3), units = "hours")
  p <- vplot(d) |> mark_point(x = g, y = t)
  spec <- as_spec(p)
  expect_identical(spec$data$value_types$t, "difftime")
  expect_identical(spec$data$value_units$t, "hours")
  back <- spec_from_json(spec_to_json(p))
  expect_identical(back@data$t, d$t)
  expect_identical(rt_svg(back), rt_svg(p))
})

test_that("a spec refuses duration units difftime() does not take", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(g = "a")
  d$t <- as.difftime(1, units = "mins")
  spec <- as_spec(vplot(d) |> mark_point(x = g, y = t))
  spec$data$value_units$t <- "fortnights"
  expect_error(from_spec(spec), "value_units", class = "vellumplot_bad_spec")
})

test_that("a data column of a class the spec cannot write is refused, naming it", {
  skip_if_not_installed("jsonlite")
  cols <- list(
    units = structure(c(1, 2), class = "units"),
    roman = as.roman(1:2),
    complex = complex(real = 1:2, imaginary = 0)
  )
  for (nm in names(cols)) {
    d <- data.frame(y = 1:2)
    d$x <- cols[[nm]]
    err <- expect_error(
      spec_to_json(vplot(d) |> mark_point(x = y, y = y)),
      class = "vellumplot_unserializable",
      label = nm
    )
    expect_match(conditionMessage(err), "data$values$x", fixed = TRUE)
  }
  # a layer's own data names its layer
  d <- data.frame(y = 1:2)
  d$x <- as.roman(1:2)
  err <- expect_error(
    as_spec(cars_pts() |> mark_point(data = d, x = y, y = y)),
    class = "vellumplot_unserializable"
  )
  expect_match(conditionMessage(err), "layers[[2]]$data$values$x", fixed = TRUE)
  # a plain AsIs column is still written
  d <- data.frame(x = I(c(1, 2)), y = 1:2)
  expect_no_error(spec_to_json(vplot(d) |> mark_point(x = x, y = y)))
})
