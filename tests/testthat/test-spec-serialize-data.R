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

test_that("a spec refuses row names that are not one distinct name per row", {
  spec <- as_spec(vplot(mtcars[1:3, ]) |> mark_point(x = wt, y = mpg))
  for (rn in list(c("a", "b"), c("a", "a", "b"), c("a", NA, "b"), 1:3)) {
    spec$data$row_names <- rn
    expect_error(from_spec(spec), "row_names", class = "vellumplot_bad_spec")
  }
})

test_that("a spec of a plot with no data rows reads back", {
  skip_if_not_installed("jsonlite")
  p <- vplot(mtcars[0, ]) |> mark_point(x = wt, y = mpg)
  # no rows write no row names
  expect_null(as_spec(p)$data$row_names)
  back <- spec_from_json(spec_to_json(p))
  expect_identical(dim(back@data), dim(mtcars[0, ]))
  # an empty array, as an older spec writes it, reads as none
  spec <- as_spec(p)
  spec$data$row_names <- list()
  expect_identical(nrow(from_spec(spec)@data), 0L)
  # rows still need their names
  spec <- as_spec(vplot(mtcars[1:3, ]) |> mark_point(x = wt, y = mpg))
  spec$data$row_names <- list()
  expect_error(from_spec(spec), "row_names", class = "vellumplot_bad_spec")
})

test_that("spec reading errors print braces in spec text instead of evaluating them", {
  flag <- tempfile()
  withr::defer(unlink(flag))
  payload <- sprintf("{file.create('%s')}", gsub("\\\\", "/", flag))
  err <- expect_error(
    .effect_from_ir(list(effect = payload)),
    class = "vellumplot_unserializable"
  )
  expect_false(file.exists(flag))
  expect_match(conditionMessage(err), payload, fixed = TRUE)
})

test_that("infinite dates and date-times round-trip through an untrusted JSON spec", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(x = 1:3, y = 1:3)
  d$day <- as.Date(c(0, -Inf, Inf))
  d$at <- .POSIXct(c(0, Inf, -Inf), tz = "Europe/Berlin")
  p <- vplot(d) |> mark_point(x = x, y = y)
  back <- spec_from_json(spec_to_json(p))
  expect_identical(back@data$day, d$day)
  expect_identical(back@data$at, d$at)
  # an annotation at a date axis's edge reads back too
  pd <- data.frame(x = as.Date("2020-01-01") + 0:9, y = 1:10)
  q <- vplot(pd) |>
    mark_point(x = x, y = y) |>
    annotate(
      "rect",
      xmin = as.Date(-Inf),
      xmax = as.Date("2020-01-05"),
      ymin = 2,
      ymax = 5
    )
  back <- spec_from_json(spec_to_json(q))
  expect_identical(back@layers[[2]]@data$xmin, as.Date(-Inf))
  # other text is still no date
  bad <- sub("-Inf", "-Infinity", spec_to_json(p), fixed = TRUE)
  expect_error(spec_from_json(bad), "is\\s+not\\s+a\\s+date")
})
