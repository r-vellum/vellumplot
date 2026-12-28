# --- a layer's own data in the spec ------------------------------------------

test_that("a layer's own data round-trips through JSON and draws the same plot", {
  skip_if_not_installed("jsonlite")
  plots <- list(
    expand_limits = cars_pts() |> expand_limits(x = 0, y = c(0, 50)),
    expand_facet = cars_pts() |>
      facet_wrap(~cyl) |>
      expand_limits(x = 0, cyl = 4),
    annotate = cars_pts() |>
      annotate("text", x = 4, y = 30, label = "note") |>
      annotate("rect", xmin = 2, xmax = 3, ymin = 10, ymax = 20, alpha = 0.2) |>
      annotate("segment", x = 1, y = 12, xend = 2, yend = 14),
    layer_data = cars_pts() |>
      mark_point(x = wt, y = mpg, data = head(mtcars), colour = "red"),
    dated = vplot(data.frame(t = as.Date("2020-01-01") + 0:4, y = 1:5)) |>
      mark_line(x = t, y = y) |>
      expand_limits(x = as.Date("2019-12-01"))
  )
  for (nm in names(plots)) {
    p <- plots[[nm]]
    back <- spec_from_json(spec_to_json(p))
    expect_identical(rt_svg(back), rt_svg(p), label = nm)
  }
  # the annotation flag survives, so the axes keep the data layer's titles
  back <- spec_from_json(spec_to_json(plots$annotate))
  expect_true(all(vapply(back@layers[-1], function(L) L@annotation, NA)))
  expect_identical(back@layers[[2]]@data, plots$annotate@layers[[2]]@data)
})

test_that("a spec read from JSON checks a layer's fields against its own data", {
  skip_if_not_installed("jsonlite")
  spec <- as_spec(cars_pts() |> annotate("text", x = 4, y = 30, label = "a"))
  # the annotation's columns are its own, not the plot's
  expect_no_error(from_spec(spec))
  spec$layers[[2]]$encoding$label$field <- "wt"
  expect_error(from_spec(spec), class = "vellumplot_unsafe_spec")
})

test_that("a spec read from JSON refuses malformed layer data, naming the field", {
  skip_if_not_installed("jsonlite")
  spec <- as_spec(cars_pts() |> annotate("text", x = 4, y = 30, label = "a"))
  bad <- function(data, field) {
    s <- spec
    s$layers[[2]]$data <- data
    for (trusted in c(FALSE, TRUE)) {
      err <- expect_error(
        from_spec(s, trusted = trusted),
        class = "vellumplot_bad_spec"
      )
      expect_identical(err$field, field)
    }
    err
  }
  bad("foo", "layers[[2]]$data")
  bad(list(values = "foo"), "layers[[2]]$data$values")
  bad(list(values = list(1, 2)), "layers[[2]]$data$values")
  bad(list(values = list(x = list(list(1, 2)))), "layers[[2]]$data$values")
  err <- bad(
    list(values = list(x = c(1, 2), y = 3, label = "a")),
    "layers[[2]]$data$values"
  )
  expect_match(conditionMessage(err), "same length")
  # a record with no inline values says the layer's data is missing
  err <- bad(list(name = "layer2", hash = "abc"), "layers[[2]]$data")
  expect_match(conditionMessage(err), "layer's data is missing")
})

test_that("a spec read from JSON counts a layer's rows from its columns", {
  skip_if_not_installed("jsonlite")
  spec <- as_spec(
    cars_pts() |>
      annotate("text", x = c(4, 5), y = 30, label = c("a", "b"))
  )
  # a claimed row count does not decide how many per-row nudges fit
  spec$layers[[2]]$data$nrow <- 3L
  spec$layers[[2]]$params$nudge_x <- c(0.1, 0.2, 0.3)
  expect_error(from_spec(spec), class = "vellumplot_unsafe_spec")
  spec$layers[[2]]$params$nudge_x <- c(0.1, 0.2)
  expect_no_error(from_spec(spec))
})

test_that("a layer's data with no columns round-trips through JSON with its rows", {
  skip_if_not_installed("jsonlite")
  no_cols <- data.frame(a = 1:3)[, 0, drop = FALSE]
  p <- cars_pts() |> mark_rule(y = 20, data = no_cols)
  back <- spec_from_json(spec_to_json(p))
  expect_identical(back@layers[[2]]@data, no_cols)
  expect_identical(rt_svg(back), rt_svg(p))
  # a layer of no rows and no columns too
  p0 <- cars_pts() |> mark_rule(y = 20, data = data.frame())
  back <- spec_from_json(spec_to_json(p0))
  expect_identical(dim(back@layers[[2]]@data), c(0L, 0L))
  # a record written without its row count reads back with no rows, as it
  # always did
  spec <- as_spec(p)
  spec$layers[[2]]$data$nrow <- NULL
  expect_identical(dim(from_spec(spec)@layers[[2]]@data), c(0L, 0L))
  # a given row count must be a whole number up to the inline limit
  spec <- as_spec(p)
  for (n in list(-1, 2.5, "3", 1e9)) {
    s <- spec
    s$layers[[2]]$data["nrow"] <- list(n)
    err <- expect_error(from_spec(s), class = "vellumplot_bad_spec")
    expect_identical(err$field, "layers[[2]]$data$nrow")
  }
  # a larger frame of no columns is refused when it is written, saying why
  big <- cars_pts() |>
    mark_rule(y = 20, data = data.frame(a = seq_len(6000))[, 0, drop = FALSE])
  expect_error(
    spec_to_json(big),
    "up to 5000 rows",
    class = "vellumplot_unserializable"
  )
})
