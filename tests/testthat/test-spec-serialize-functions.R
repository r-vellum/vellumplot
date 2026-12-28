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

test_that("a global function masking a stats name is refused, and the name still means stats", {
  d <- transform(mtcars, cyl = factor(cyl))
  assign("median", function(x, ...) 42, envir = globalenv())
  withr::defer(rm("median", envir = globalenv()))
  # the global function is not stats::median, so it is not written as "median"
  masked <- get("median", envir = globalenv())
  p <- vplot(d) |> mark_summary(x = cyl, y = mpg, fun = masked)
  expect_error(spec_to_json(p), "`fun`", class = "vellumplot_unserializable")
  # stats::median is written by its name, and reads back computing with it
  p <- vplot(d) |> mark_summary(x = cyl, y = mpg, fun = stats::median)
  q <- spec_from_json(spec_to_json(p))
  expect_identical(q@layers[[1]]@stat_params$fun, "median")
  expect_equal(drawn_values(q), drawn_values(p))
  expect_false(any(drawn_values(q)$y == 42))
})

test_that("only base R and the stats exports name a stat's function", {
  expect_identical(.base_stats_fun("median"), stats::median)
  expect_identical(.base_stats_fun("max"), base::max)
  # a function stats keeps to itself is not one of its names
  expect_null(.base_stats_fun("Pillai"))
  p <- vplot(mtcars) |>
    mark_summary(x = cyl, y = mpg, fun = get("Pillai", asNamespace("stats")))
  expect_error(spec_to_json(p), "`fun`", class = "vellumplot_unserializable")
  # and its name does not find it when the stat computes
  expect_error(
    drawn_values(
      vplot(mtcars) |> mark_summary(x = cyl, y = mpg, fun = "Pillai")
    ),
    "Pillai"
  )
})
