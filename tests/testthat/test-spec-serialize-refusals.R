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
