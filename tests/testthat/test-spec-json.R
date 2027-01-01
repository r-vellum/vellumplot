test_that("spec_to_json() writes Inf, -Inf and NaN as strings and reads them back as numbers", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(x = c(1, Inf, -Inf, NaN, NA, 0.1 + 0.2), y = 1:6)
  json <- spec_to_json(vplot(d) |> mark_point(x = x, y = y))
  expect_match(json, '"Inf"', fixed = TRUE)
  expect_match(json, '"-Inf"', fixed = TRUE)
  expect_match(json, '"NaN"', fixed = TRUE)
  back <- suppressWarnings(spec_from_json(json))@data$x
  expect_identical(back, d$x)
  expect_identical(is.nan(back), is.nan(d$x))
})

test_that("a JSON round-trip keeps infinite scale and coord limits", {
  skip_if_not_installed("jsonlite")
  for (p in list(
    cars_pts() |> scale_x_continuous(limits = c(-Inf, 4)),
    cars_pts() |> scale_y_continuous(limits = c(15, Inf)),
    cars_pts() |> coord_cartesian(xlim = c(-Inf, 4))
  )) {
    p2 <- spec_from_json(spec_to_json(p))
    expect_identical(p2@scales, p@scales)
    expect_identical(p2@coord, p@coord)
    expect_identical(
      suppressWarnings(rt_svg(p2)),
      suppressWarnings(rt_svg(p))
    )
  }
})

test_that("a JSON round-trip keeps infinite data values on the panel edge", {
  skip_if_not_installed("jsonlite")
  p <- vplot(data.frame(x = c(1, 2, Inf, 4), y = 1:4)) |>
    mark_point(x = x, y = y)
  p2 <- expect_no_warning(spec_from_json(spec_to_json(p)))
  expect_identical(p2@data$x, c(1, 2, Inf, 4))
  expect_identical(rt_svg(p2), rt_svg(p))
})

test_that("an annotate() rect and a rule at infinite positions round-trip through JSON", {
  skip_if_not_installed("jsonlite")
  shade <- cars_pts() |>
    annotate(
      "rect",
      xmin = -Inf,
      xmax = 3,
      ymin = -Inf,
      ymax = Inf,
      alpha = 0.2
    )
  rule <- cars_pts() |> mark_rule(y = Inf)
  text <- cars_pts() |>
    annotate("text", x = Inf, y = Inf, label = "Inf", hjust = 1, vjust = 1)
  for (p in list(shade, rule, text)) {
    p2 <- expect_no_error(spec_from_json(spec_to_json(p)))
    expect_identical(rt_svg(p2), rt_svg(p))
  }
  # a text label "Inf" stays text
  back <- spec_from_json(spec_to_json(text))
  expect_identical(back@layers[[2]]@data$label, "Inf")
})

test_that("a spec with infinite values validates against the spec schema", {
  skip_if_not_installed("jsonvalidate")
  validator <- getExportedValue("jsonvalidate", "json_validator")
  v <- validator(spec_schema(as = "path"), engine = "ajv")
  p <- vplot(data.frame(x = c(1, Inf), y = c(NaN, 2))) |>
    mark_point(x = x, y = y) |>
    annotate("rect", xmin = -Inf, xmax = 1, ymin = -Inf, ymax = Inf) |>
    scale_x_continuous(limits = c(-Inf, 4))
  expect_true(v(spec_to_json(p)))
})
