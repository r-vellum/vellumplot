# spec_to_vegalite() / spec_from_vegalite(): Vega-Lite rules and their intercepts.

test_that("a date, date-time or several intercepts export as rules Vega-Lite draws", {
  validate <- vegalite_validator()
  d <- data.frame(
    day = as.Date("2020-01-01") + 0:4,
    t = as.POSIXct("2020-01-01", tz = "UTC") + 3600 * 0:4,
    y = 1:5
  )
  # a date or date-time intercept is a DateTime datum
  on_date <- vplot(d) |>
    mark_point(x = day, y = y) |>
    mark_rule(xintercept = as.Date("2020-01-03"))
  vl <- expect_no_warning(spec_to_vegalite(on_date))
  expect_identical(
    vl$layer[[2]]$encoding,
    list(
      x = list(datum = list(year = 2020L, month = 1L, date = 3L, utc = TRUE))
    )
  )
  expect_true(validate(spec_to_vegalite(on_date, json = TRUE)))
  on_time <- vplot(d) |>
    mark_point(x = t, y = y) |>
    mark_rule(xintercept = as.POSIXct("2020-01-01 02:30", tz = "UTC"))
  vl <- expect_no_warning(spec_to_vegalite(on_time))
  expect_identical(vl$layer[[2]]$encoding$x$datum$hours, 2L)
  expect_identical(vl$layer[[2]]$encoding$x$datum$minutes, 30L)
  expect_true(validate(spec_to_vegalite(on_time, json = TRUE)))
  # several intercepts are rows of the layer's own data
  several <- vplot(d) |>
    mark_point(x = y, y = y) |>
    mark_rule(yintercept = c(2, 4))
  vl <- expect_no_warning(spec_to_vegalite(several))
  expect_identical(
    vl$layer[[2]]$data,
    list(values = list(list(yintercept = 2), list(yintercept = 4)))
  )
  expect_identical(
    vl$layer[[2]]$encoding,
    list(y = list(field = "yintercept", type = "quantitative"))
  )
  expect_true(validate(spec_to_vegalite(several, json = TRUE)))
  dates <- vplot(d) |>
    mark_point(x = day, y = y) |>
    mark_rule(xintercept = as.Date(c("2020-01-02", "2020-01-04")))
  vl <- spec_to_vegalite(dates)
  expect_identical(
    vl$layer[[2]]$data$values[[2]],
    list(xintercept = "2020-01-04")
  )
  expect_identical(vl$layer[[2]]$encoding$x$type, "temporal")
  # a rule alone keeps its rows on its layer and the plot's data at the top
  alone <- vplot(d) |> mark_rule(yintercept = c(2, 4))
  vl <- spec_to_vegalite(alone)
  expect_length(vl$data$values, 5L)
  expect_identical(
    vl$layer[[1]]$data$values,
    list(list(yintercept = 2), list(yintercept = 4))
  )
  expect_true(validate(spec_to_vegalite(alone, json = TRUE)))
  # they read back as the same intercepts
  for (p in list(on_date, several, dates, alone)) {
    vl <- spec_to_vegalite(p)
    back <- expect_no_warning(spec_from_vegalite(vl))
    k <- length(p@layers)
    expect_identical(as_spec(back)$layers[[k]], as_spec(p)$layers[[k]])
    expect_identical(spec_to_vegalite(back), vl)
  }
  # a date-time as its seconds, which re-exports the same
  vl <- spec_to_vegalite(on_time)
  back <- spec_from_vegalite(vl)
  expect_identical(
    back@layers[[2]]@params,
    list(xintercept = as.numeric(as.POSIXct("2020-01-01 02:30", tz = "UTC")))
  )
  expect_identical(spec_to_vegalite(back), vl)
  # several date-times read back as their seconds, and re-export the same
  times <- vplot(d) |>
    mark_point(x = t, y = y) |>
    mark_rule(
      xintercept = as.POSIXct(
        c("2020-01-01 01:30", "2020-01-01 03:00"),
        tz = "UTC"
      )
    )
  vl <- spec_to_vegalite(times)
  back <- expect_no_warning(spec_from_vegalite(vl))
  expect_identical(
    as_spec(back)$layers[[2]]$encoding$xintercept,
    list(expr = "c(1577842200, 1577847600)")
  )
  expect_identical(spec_to_vegalite(back), vl)
  # an intercept mapped to a column is reported, not written as rows that
  # would lose the layer's other mapped channels
  mapped <- vplot(data.frame(a = 1:3, b = c(2, 5, 3), g = c("p", "q", "r"))) |>
    mark_point(x = a, y = b) |>
    mark_rule(xintercept = a, color = g)
  expect_warning(vl <- spec_to_vegalite(mapped), "encoding 'xintercept'")
  expect_null(vl$layer[[2]]$data)
  expect_null(vl$layer[[2]]$encoding$x)
  # a faceted plot reports several intercepts, and writes no empty array
  faceted <- several |> facet_wrap(~y)
  expect_warning(vl <- spec_to_vegalite(faceted), "rule 'yintercept'")
  expect_true(validate(
    spec_to_vegalite(faceted, json = TRUE) |> suppressWarnings()
  ))
})

test_that("a rule's temporal datum imports as a date intercept", {
  vl <- list(
    data = list(
      values = list(
        list(day = "2020-01-01", y = 1),
        list(day = "2020-01-05", y = 2)
      )
    ),
    layer = list(
      list(
        mark = "point",
        encoding = list(
          x = list(field = "day", type = "temporal"),
          y = list(field = "y", type = "quantitative")
        )
      ),
      list(mark = "rule", encoding = list(x = list(datum = "2020-01-03")))
    )
  )
  back <- expect_no_warning(spec_from_vegalite(vl))
  expect_identical(
    as_spec(back)$layers[[2]]$encoding$xintercept,
    list(expr = "as.Date(\"2020-01-03\")")
  )
  # a DateTime too
  vl$layer[[2]]$encoding$x$datum <- list(year = 2020, month = 1, date = 3)
  back <- expect_no_warning(spec_from_vegalite(vl))
  expect_identical(
    as_spec(back)$layers[[2]]$encoding$xintercept,
    list(expr = "as.Date(\"2020-01-03\")")
  )
  # anything else is reported, not drawn as text
  vl$layer[[2]]$encoding$x$datum <- TRUE
  expect_warning(back <- spec_from_vegalite(vl), "rule x")
  expect_length(back@layers[[2]]@params, 0L)
  expect_null(back@layers[[2]]@encoding$xintercept)
})

test_that("a rule at a constant intercept exports as a datum and imports back", {
  validate <- vegalite_validator()
  d <- data.frame(a = c(1, 2, 3), b = c(2, 5, 3))
  base <- vplot(d) |> mark_point(x = a, y = b)
  # the intercept in the data's units, where a `value` would be pixels
  h <- base |> mark_rule(y = 3)
  vl <- expect_no_warning(spec_to_vegalite(h))
  expect_identical(vl$layer[[2]]$encoding, list(y = list(datum = 3)))
  expect_true(validate(spec_to_vegalite(h, json = TRUE)))
  v <- base |> mark_rule(xintercept = 2, color = "red")
  vl <- spec_to_vegalite(v)
  expect_identical(vl$layer[[2]]$encoding$x, list(datum = 2))
  expect_true(validate(spec_to_vegalite(v, json = TRUE)))
  # the datum reads back as the intercept
  back <- spec_from_vegalite(spec_to_vegalite(h))
  expect_identical(back@layers[[2]]@params, list(yintercept = 3))
  back <- spec_from_vegalite(spec_to_vegalite(v))
  expect_identical(back@layers[[2]]@params$xintercept, 2)
  for (p in list(h, v)) {
    vl <- spec_to_vegalite(p)
    expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
  }
  # Vega-Lite draws a rule with an x and a y datum as a point: the
  # horizontal line is kept and the vertical one reported
  both <- base |> mark_rule(y = 3, x = 2)
  expect_warning(vl <- spec_to_vegalite(both), "rule 'xintercept'")
  expect_identical(vl$layer[[2]]$encoding, list(y = list(datum = 3)))
})

test_that("a rule at a datum takes one row of its own, as it draws once", {
  validate <- vegalite_validator()
  d <- data.frame(a = c(1, 2, 3), b = c(2, 5, 3))
  p <- vplot(d) |>
    mark_point(x = a, y = b) |>
    mark_rule(yintercept = 3, alpha = 0.3)
  vl <- spec_to_vegalite(p)
  # Vega-Lite would draw it once per row of the view's data, three times
  # over at alpha 0.3
  expect_identical(
    vl$layer[[2]]$data,
    list(values = list(setNames(list(), character())))
  )
  expect_true(validate(spec_to_vegalite(p, json = TRUE)))
  back <- spec_from_vegalite(spec_to_vegalite(p, json = TRUE))
  expect_identical(back@layers[[2]]@params, list(yintercept = 3, alpha = 0.3))
  expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
  # a rule alone keeps the plot's data at the top and the row on its layer
  alone <- vplot(d) |> mark_rule(yintercept = 3)
  vl <- spec_to_vegalite(alone)
  expect_identical(
    vl$layer[[1]]$data,
    list(values = list(setNames(list(), character())))
  )
  expect_true(validate(spec_to_vegalite(alone, json = TRUE)))
  back <- spec_from_vegalite(vl)
  expect_equal(back@data, d)
  expect_identical(back@layers[[1]]@params, list(yintercept = 3))
  expect_identical(spec_to_vegalite(back), vl)
})

test_that("a layer added to an imported rule-only plot draws the plot's data", {
  d <- data.frame(a = c(1, 2, 3), b = c(2, 5, 3))
  rules <- list(
    vplot(d) |> mark_rule(yintercept = 3),
    vplot(d) |> mark_rule(yintercept = c(2, 4))
  )
  for (p in rules) {
    back <- spec_from_vegalite(spec_to_vegalite(p, json = TRUE))
    expect_equal(back@data, d)
    expect_identical(as_spec(back)$layers[[1]], as_spec(p)$layers[[1]])
    built <- back |> mark_point(x = a, y = b)
    expect_equal(built@data, d)
    expect_no_error(scene_model_of(built))
  }
})

test_that("a missing intercept is left out, the others export", {
  d <- data.frame(a = c(1, 2, 3), b = c(2, 5, 3))
  p <- vplot(d) |>
    mark_point(x = a, y = b) |>
    mark_rule(yintercept = c(2, NA, 4))
  # (vellumplot warns that it removed the row; nothing is reported dropped)
  vl <- suppressWarnings(
    expect_no_warning(spec_to_vegalite(p), message = "dropped")
  )
  expect_identical(
    vl$layer[[2]]$data,
    list(values = list(list(yintercept = 2), list(yintercept = 4)))
  )
})

test_that("an intercept from a variable outside the data exports as a datum", {
  d <- data.frame(a = c(1, 2, 3), b = c(2, 5, 3))
  h <- 3
  p <- vplot(d) |> mark_point(x = a, y = b) |> mark_rule(y = h)
  vl <- expect_no_warning(spec_to_vegalite(p))
  expect_identical(vl$layer[[2]]$encoding, list(y = list(datum = 3)))
  # a column of the data is still a mapping, reported
  p <- vplot(d) |> mark_point(x = a, y = b) |> mark_rule(y = b)
  expect_warning(spec_to_vegalite(p), "encoding 'yintercept'")
})

test_that("a rule's date-time text with no zone imports as local time", {
  withr::local_timezone("Europe/Zurich")
  rule <- function(datum, scale = NULL) {
    y <- list(datum = datum)
    y$scale <- scale
    spec_from_vegalite(list(mark = "rule", encoding = list(y = y)))
  }
  local <- as.numeric(as.POSIXct("2020-03-01 12:00", tz = "Europe/Zurich"))
  utc <- as.numeric(as.POSIXct("2020-03-01 12:00", tz = "UTC"))
  expect_identical(
    rule("2020-03-01T12:00:00")@layers[[1]]@params$yintercept,
    local
  )
  expect_identical(
    rule("2020-03-01T12:00:00Z")@layers[[1]]@params$yintercept,
    utc
  )
  expect_identical(
    rule("2020-03-01T12:00:00", list(type = "utc"))@layers[[
      1
    ]]@params$yintercept,
    utc
  )
  # rows of the layer's own data too
  vl <- list(
    data = list(values = list(list(t = "2020-03-01T12:00:00"))),
    mark = "rule",
    encoding = list(y = list(field = "t", type = "temporal"))
  )
  expect_identical(
    as_spec(spec_from_vegalite(vl))$layers[[1]]$encoding$yintercept$expr,
    paste0("c(", local, ")")
  )
})

test_that("temporal axis values that are not dates are reported", {
  vl <- list(
    data = list(
      values = list(
        list(a = "2020-01-01", b = 2),
        list(a = "2020-03-01", b = 3)
      )
    ),
    mark = "point",
    encoding = list(
      x = list(
        field = "a",
        type = "temporal",
        axis = list(values = list("soon", "2020-02-01"))
      ),
      y = list(field = "b", type = "quantitative")
    )
  )
  expect_warning(spec_from_vegalite(vl), "axis.values of temporal field 'a'")
})

test_that("an intercept on a discrete axis exports at its band and imports back", {
  df <- data.frame(g = factor(c("a", "b", "c")), y = c(3, 5, 2))
  base <- vplot(df) |> mark_bar(x = g, y = y)
  vl <- spec_to_vegalite(base |> mark_rule(xintercept = 2))
  expect_identical(vl$layer[[2]]$encoding$x$datum, "b")
  back <- spec_from_vegalite(vl)
  expect_identical(back@layers[[2]]@params$xintercept, "b")
  # several intercepts are rows of their levels
  vl <- spec_to_vegalite(base |> mark_rule(xintercept = c(1, 3)))
  rule <- vl$layer[[2]]
  expect_identical(rule$encoding$x$type, "nominal")
  expect_identical(
    vapply(rule$data$values, function(r) r$xintercept, ""),
    c("a", "c")
  )
  back <- spec_from_vegalite(vl)
  expect_identical(
    vellumplot:::.build_panels(back)$scales$x$levels,
    c("a", "b", "c")
  )
  # one between or past the bands is exported, and reported as drawn
  # differently, not dropped
  w <- tryCatch(
    spec_to_vegalite(base |> mark_rule(xintercept = 2.5)),
    warning = conditionMessage
  )
  expect_match(w, "Vega-Lite draws 1 exported feature differently")
  expect_no_match(w, "dropped")
  expect_warning(
    spec_to_vegalite(base |> mark_rule(xintercept = 2.5)),
    "rule 'xintercept' between the bands of a discrete axis \\(Vega-Lite draws it in a band of its own\\)"
  )
  expect_warning(
    spec_to_vegalite(base |> mark_rule(xintercept = 5)),
    "rule 'xintercept' past the last band of a discrete axis"
  )
})

test_that("a constant past the last band of a discrete axis is reported as such", {
  df <- data.frame(g = factor(c("a", "b", "c")), y = c(3, 5, 2))
  base <- vplot(df) |> mark_bar(x = g, y = y)
  expect_warning(
    vl <- spec_to_vegalite(base |> mark_text(x = 5, y = 2, label = "z")),
    "constant x past the last band of a discrete axis \\(Vega-Lite draws it in a band of its own\\)"
  )
  expect_identical(vl$layer[[2]]$encoding$x$datum, "5")
  expect_warning(
    spec_to_vegalite(base |> mark_text(x = 0, y = 2, label = "z")),
    "constant x before the first band"
  )
  expect_no_warning(
    vl <- spec_to_vegalite(base |> mark_text(x = 3, y = 2, label = "z"))
  )
  expect_identical(vl$layer[[2]]$encoding$x$datum, "c")
})

test_that("a rule's text datum is a category only on an axis of categories", {
  rule <- function(type) {
    list(
      data = list(values = list(list(a = "u", b = 2), list(a = "v", b = 3))),
      layer = list(
        list(
          mark = "point",
          encoding = list(
            x = list(field = "a", type = type),
            y = list(field = "b", type = "quantitative")
          )
        ),
        list(mark = "rule", encoding = list(x = list(datum = "v")))
      )
    )
  }
  expect_no_warning(p <- spec_from_vegalite(rule("nominal")))
  expect_identical(p@layers[[2]]@params$xintercept, "v")
  q <- rule("quantitative")
  q$data$values <- list(list(a = 1, b = 2), list(a = 2, b = 3))
  expect_warning(
    spec_from_vegalite(q),
    "rule x \\(not a number, date or date-time\\)"
  )
})
