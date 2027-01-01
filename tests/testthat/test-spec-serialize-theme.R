# A theme in a spec: the preset, the arguments it was built with, and its
# scalar settings.

test_that("a preset's base_size and base_family survive a spec round trip", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(x = 1:3, y = c(2, 5, 3))
  base <- vplot(d) |> mark_point(x = x, y = y) |> labs(title = "T")
  for (p in list(
    base |> theme_minimal(base_size = 16),
    base |> theme_bw(base_family = "serif"),
    base |>
      theme_cyberpunk(base_size = 8, base_family = "mono") |>
      theme(legend.position = "top")
  )) {
    expect_no_warning(json <- spec_to_json(p))
    back <- spec_from_json(json)
    expect_identical(
      attr(back@theme, "vp_preset_args"),
      attr(p@theme, "vp_preset_args")
    )
    expect_identical(plot_svg(back), plot_svg(p))
  }
})

test_that("a preset with default arguments writes no preset_args", {
  d <- data.frame(x = 1:3, y = c(2, 5, 3))
  for (p in list(
    vplot(d) |> mark_point(x = x, y = y) |> theme_minimal(),
    vplot(d) |> mark_point(x = x, y = y) |> theme_gray(base_size = 11),
    vplot(d) |> mark_point(x = x, y = y) |> theme(legend.position = "top")
  )) {
    expect_false("preset_args" %in% names(as_spec(p)$theme))
  }
})

test_that("a spec without preset_args reads the preset with its defaults", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(x = 1:3, y = c(2, 5, 3))
  p <- vplot(d) |> mark_point(x = x, y = y) |> theme_minimal(base_size = 16)
  spec <- as_spec(p)
  spec$theme$preset_args <- NULL
  back <- from_spec(spec)
  expect_null(attr(back@theme, "vp_preset_args"))
  expect_identical(
    plot_svg(back),
    plot_svg(vplot(d) |> mark_point(x = x, y = y) |> theme_minimal())
  )
})

test_that("a custom element on a preset with a base_size still warns, naming it", {
  d <- data.frame(x = 1:3, y = c(2, 5, 3))
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    theme_minimal(base_size = 16) |>
    theme(plot.title = element_text(colour = "red"))
  expect_warning(spec_to_json(p), "plot\\.title")
})

test_that("bad preset_args in a spec are refused, naming the field", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(x = 1:3, y = c(2, 5, 3))
  p <- vplot(d) |> mark_point(x = x, y = y) |> theme_minimal(base_size = 16)
  edited <- function(args) {
    x <- jsonlite::fromJSON(spec_to_json(p), simplifyVector = FALSE)
    x$theme$preset_args <- args
    jsonlite::toJSON(x, auto_unbox = TRUE, null = "null")
  }
  for (args in list(
    list(base_size = "16"),
    list(base_size = -1),
    list(base_size = c(1, 2)),
    list(base_family = 3),
    list(base_size = 1e-300),
    list(base_size = 1e5),
    list(base_family = strrep("a", 201)),
    list(base_size = 16, rm = "-rf")
  )) {
    expect_error(
      spec_from_json(edited(args)),
      "theme\\$preset_args",
      class = "vellumplot_unsafe_spec"
    )
  }
  expect_error(
    spec_from_json(edited(list(base_size = -1)), trusted = TRUE),
    "base_size",
    class = "vellumplot_bad_spec"
  )
})

test_that("preset_args a spec could not read back are refused on write", {
  d <- data.frame(x = 1:3, y = c(2, 5, 3))
  base <- vplot(d) |> mark_point(x = x, y = y)
  # arguments set on the theme other than through its constructor
  with_args <- function(args) {
    p <- base |> theme_minimal(base_size = 16)
    attr(p@theme, "vp_preset_args") <- args
    p
  }
  for (p in list(
    with_args(list(base_size = c(10, 12))),
    with_args(list(base_family = c("serif", "sans"))),
    base |> theme_minimal(base_size = 0.5),
    base |> theme_bw(base_family = strrep("a", 201))
  )) {
    expect_error(
      as_spec(p),
      "theme\\$preset_args",
      class = "vellumplot_unserializable"
    )
  }
  # the bounds themselves are written and read back
  p <- base |> theme_bw(base_size = 1, base_family = strrep("a", 200))
  expect_identical(
    attr(from_spec(as_spec(p))@theme, "vp_preset_args"),
    attr(p@theme, "vp_preset_args")
  )
})

test_that("preset_args validate against the bundled JSON Schema", {
  skip_if_not_installed("jsonlite")
  skip_if_not_installed("jsonvalidate")
  validator <- getExportedValue("jsonvalidate", "json_validator")
  v <- validator(spec_schema(as = "path"), engine = "ajv")
  d <- data.frame(x = 1:3, y = c(2, 5, 3))
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    theme_linedraw(base_size = 14, base_family = "serif")
  expect_true(v(spec_to_json(p)))
})
