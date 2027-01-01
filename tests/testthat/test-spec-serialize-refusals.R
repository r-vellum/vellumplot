test_that("a refusal deep in the spec writer names as_spec() as its call", {
  gradient <- vplot(mtcars) |>
    mark_bar(
      x = factor(cyl),
      fill = vellum::vl_linear_gradient(c("steelblue", "white"))
    )
  sec <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(sec.axis = sec_axis(function(x) x * 2))
  d <- transform(mtcars, cyl = factor(cyl))
  closure <- vplot(d) |> mark_summary(x = cyl, y = mpg, fun = function(v) v)
  expect_snapshot(error = TRUE, {
    as_spec(gradient)
    as_spec(sec)
    as_spec(closure)
  })
  cnd <- expect_error(as_spec(gradient), class = "vellumplot_unserializable")
  expect_identical(conditionCall(cnd)[[1]], quote(as_spec))
})

test_that("as_spec() lets go of its call once it returns or fails", {
  gradient <- vplot(mtcars) |>
    mark_bar(
      x = factor(cyl),
      fill = vellum::vl_linear_gradient(c("red", "blue"))
    )
  expect_error(as_spec(gradient), class = "vellumplot_unserializable")
  expect_null(.spec_state$call)
  as_spec(vplot(mtcars) |> mark_point(x = wt, y = mpg))
  expect_null(.spec_state$call)
})

test_that("spec export errors name the exported function the user called", {
  skip_if_not_installed("jsonlite")
  gradient <- vplot(mtcars) |>
    mark_bar(
      x = factor(cyl),
      fill = vellum::vl_linear_gradient(c("steelblue", "white"))
    )
  called <- function(expr) {
    cnd <- expect_error(expr)
    conditionCall(cnd)[[1]]
  }
  expect_identical(called(spec_to_json(gradient)), quote(spec_to_json))
  expect_identical(called(spec_to_vegalite(gradient)), quote(spec_to_vegalite))
  expect_identical(called(spec_to_json(42)), quote(spec_to_json))
  expect_identical(called(spec_to_vegalite(42)), quote(spec_to_vegalite))
  expect_identical(called(as_spec(42)), quote(as_spec))
  expect_error(
    spec_to_json(42),
    "must\\s+be\\s+a\\s+<PlotSpec>,\\s+not\\s+a\\s+number"
  )
  # and let go of it once they return or fail
  expect_null(.spec_state$call)
  spec_to_json(vplot(mtcars) |> mark_point(x = wt, y = mpg))
  expect_null(.spec_state$call)
})
