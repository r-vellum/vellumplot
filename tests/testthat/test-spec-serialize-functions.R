test_that("a stat's base R or stats function serialises by its name and reads back", {
  d <- transform(mtcars, cyl = factor(cyl))
  p <- vplot(d) |> mark_summary(x = cyl, y = mpg, fun = median)
  q <- spec_from_json(spec_to_json(p))
  expect_identical(q@layers[[1]]@stat_params$fun, "median")
  expect_equal(drawn_values(q), drawn_values(p))
  p <- vplot(d) |> mark_summary(x = cyl, y = mpg, fun.min = min, fun.max = max)
  q <- spec_from_json(spec_to_json(p))
  expect_identical(q@layers[[1]]@stat_params$fun.min, "min")
  expect_identical(q@layers[[1]]@stat_params$fun.max, "max")
  expect_equal(drawn_values(q), drawn_values(p))
  p <- vplot(mtcars) |> mark_qq(sample = mpg, distribution = stats::qexp)
  q <- spec_from_json(spec_to_json(p))
  expect_identical(q@layers[[1]]@stat_params$distribution, "qexp")
})

test_that("a stat's function that is not base R or stats is refused, naming the argument", {
  d <- transform(mtcars, cyl = factor(cyl))
  p <- vplot(d) |> mark_summary(x = cyl, y = mpg, fun = function(v) mean(v))
  expect_error(
    spec_to_json(p),
    "stat_params\\$fun",
    class = "vellumplot_unserializable"
  )
  expect_error(
    spec_to_json(p),
    "`fun` is a function that is not one of base R or stats"
  )
  p <- vplot(d) |>
    mark_point(x = cyl, y = mpg, stat = "summary", fun.max = function(v) max(v))
  expect_error(
    spec_to_json(p),
    "`fun.max`",
    class = "vellumplot_unserializable"
  )
})
