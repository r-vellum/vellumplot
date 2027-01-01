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

test_that("the bundled JSON Schema accepts what spec_to_json() writes", {
  skip_if_not_installed("jsonlite")
  skip_if_not_installed("jsonvalidate")
  validator <- getExportedValue("jsonvalidate", "json_validator")
  v <- validator(spec_schema(as = "path"), engine = "ajv")
  d <- data.frame(
    x = c(-1.2, 0.3, 0.8, 1.5, -0.4, 2.1),
    y = c(0.5, -0.7, 1.1, 0.2, 1.9, -1.3),
    g = c("a", "b", "c", "a", "b", "c"),
    dt = as.Date("2020-01-01") + 0:5,
    t = as.POSIXct("2020-01-01 10:00:00", tz = "UTC") + (0:5) * 3600
  )
  plots <- list(
    point = vplot(d) |> mark_point(x = x, y = y, color = g),
    date = vplot(d) |>
      mark_line(x = dt, y = y) |>
      scale_x_date(date_breaks = "1 day"),
    datetime = vplot(d) |> mark_line(x = t, y = y),
    histogram = vplot(d) |> mark_histogram(x = x, bins = 3),
    facet = vplot(d) |> mark_point(x = x, y = y) |> facet_grid(rows = vars(g)),
    polar = vplot(d) |> mark_bar(x = g) |> coord_polar(),
    theme = vplot(d) |>
      mark_point(x = x, y = y) |>
      labs(title = "T") |>
      theme_minimal(),
    log = vplot(d) |> mark_point(x = x, y = abs(y)) |> scale_y_log10(),
    manual = vplot(d) |>
      mark_point(x = x, y = y, color = g) |>
      scale_color_manual(values = c(a = "red", b = "blue", c = "green")),
    annotate = vplot(d) |>
      mark_point(x = x, y = y) |>
      annotate("text", x = 0, y = 0, label = "hi"),
    colourbar_guide = vplot(d) |>
      mark_point(x = x, y = y, color = y) |>
      guides(color = guide_colorbar(reverse = TRUE)),
    legend_guide = vplot(d) |>
      mark_point(x = x, y = y, color = g) |>
      guides(color = guide_legend(reverse = TRUE)),
    axis_guide = vplot(d) |>
      mark_point(x = x, y = y) |>
      guides(x = guide_axis(n.dodge = 2)),
    expression = vplot(d) |> mark_point(x = log(abs(x)), y = y)
  )
  for (nm in names(plots)) {
    json <- suppressWarnings(spec_to_json(plots[[nm]]))
    expect_true(v(json), label = nm)
  }
})

test_that("a scale that only carries a guide is written without a type and reads back", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(x = 1:3, y = c(2, 5, 3))
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = y) |>
    guides(color = guide_colorbar(reverse = TRUE))
  rec <- as_spec(p)$scales[[1]]
  expect_identical(rec$aesthetic, "color")
  expect_false("type" %in% names(rec))
  back <- spec_from_json(spec_to_json(p))
  expect_identical(back@scales[[1]]@type, "")
  expect_identical(plot_svg(back), plot_svg(p))
})

test_that("an older spec with an empty scale type validates and reads back", {
  skip_if_not_installed("jsonlite")
  skip_if_not_installed("jsonvalidate")
  validator <- getExportedValue("jsonvalidate", "json_validator")
  v <- validator(spec_schema(as = "path"), engine = "ajv")
  d <- data.frame(x = 1:3, y = c(2, 5, 3))
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = y) |>
    guides(color = guide_colorbar(reverse = TRUE))
  spec <- as_spec(p)
  spec$scales[[1]] <- c(spec$scales[[1]][1], type = "", spec$scales[[1]][-1])
  json <- jsonlite::toJSON(spec, auto_unbox = TRUE, null = "null", digits = NA)
  expect_true(v(json))
  back <- spec_from_json(json)
  expect_identical(back@scales[[1]]@type, "")
  expect_identical(plot_svg(back), plot_svg(p))
  # any other unknown type is still refused
  bad <- sub('"type":""', '"type":"bogus"', json, fixed = TRUE)
  expect_false(v(bad))
})
