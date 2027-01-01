date_df <- function() {
  data.frame(
    x = 1:5,
    y = 1:5,
    day = as.Date("2020-01-01") + c(0, 40, 100, 200, 300),
    at = as.POSIXct("2020-01-01", tz = "UTC") + 3600 * c(0, 5, 10, 20, 30)
  )
}

test_that("scale_colour_date() takes date_breaks and date_labels for its legend", {
  p <- vplot(date_df()) |>
    mark_point(x = x, y = y, color = day) |>
    scale_colour_date(date_breaks = "2 months", date_labels = "%b %Y")
  sc <- train_scales(p)$color
  expect_identical(sc$type, "continuous")
  expect_identical(
    sc$legend_labels,
    c("Jan 2020", "Mar 2020", "May 2020", "Jul 2020", "Sep 2020")
  )
  expect_equal(
    sc$legend_breaks,
    as.numeric(as.Date(c(
      "2020-01-01",
      "2020-03-01",
      "2020-05-01",
      "2020-07-01",
      "2020-09-01"
    )))
  )
})

test_that("scale_colour_date() ramps from low to high over Date limits", {
  d <- date_df()
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = day) |>
    scale_colour_date()
  sc <- train_scales(p)$color
  ends <- sc$map(range(d$day))
  expect_identical(toupper(ends), c("#132B43", "#56B1F7"))
  lim <- as.Date(c("2019-12-01", "2021-01-01"))
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = day) |>
    scale_colour_date(limits = lim, low = "white", high = "black")
  sc <- train_scales(p)$color
  expect_equal(sc$range, as.numeric(lim))
  expect_identical(toupper(sc$map(lim)), c("#FFFFFF", "#000000"))
  # a date outside the limits takes na.value, as in ggplot2
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = day) |>
    scale_colour_date(
      limits = as.Date(c("2020-02-01", "2020-12-31")),
      na.value = "red"
    )
  expect_identical(train_scales(p)$color$map(d$day[1]), "red")
})

test_that("scale_colour_datetime() labels its legend with date_labels", {
  p <- vplot(date_df()) |>
    mark_point(x = x, y = y, color = at) |>
    scale_colour_datetime(date_breaks = "6 hours", date_labels = "%H:%M")
  sc <- train_scales(p)$color
  expect_identical(
    sc$legend_labels,
    c("00:00", "06:00", "12:00", "18:00", "00:00", "06:00")
  )
  expect_identical(sc$time_unit, "second")
})

test_that("scale_fill_date() and scale_fill_datetime() set the fill scale", {
  d <- date_df()
  p <- vplot(d) |>
    mark_point(x = x, y = y, fill = day, shape = 21) |>
    scale_fill_date(date_labels = "%d/%m", breaks = as.Date("2020-06-01"))
  sc <- train_scales(p)$fill
  expect_identical(sc$legend_labels, "01/06")
  p <- vplot(d) |>
    mark_point(x = x, y = y, fill = at, shape = 21) |>
    scale_fill_datetime(low = "black", high = "white")
  expect_identical(
    toupper(train_scales(p)$fill$map(range(d$at))),
    c("#000000", "#FFFFFF")
  )
})

test_that("scale_size_date() and scale_alpha_date() map dates onto their range", {
  d <- date_df()
  p <- vplot(d) |>
    mark_point(x = x, y = y, size = day) |>
    scale_size_date(range = c(1, 3), date_labels = "%Y-%m")
  sc <- train_scales(p)$size
  expect_equal(sc$map(range(d$day)), c(1, 3))
  expect_identical(
    sc$legend_labels,
    c("2020-01", "2020-04", "2020-07", "2020-10")
  )
  p <- vplot(d) |>
    mark_point(x = x, y = y, alpha = at) |>
    scale_alpha_datetime(date_breaks = "12 hours", date_labels = "%H")
  sc <- train_scales(p)$alpha
  expect_equal(sc$map(range(d$at)), c(0.1, 1))
  expect_identical(sc$legend_labels, c("00", "12", "00"))
  p <- vplot(d) |>
    mark_point(x = x, y = y, size = at) |>
    scale_size_datetime(limits = range(d$at) + c(0, 3600 * 10))
  expect_equal(
    train_scales(p)$size$range,
    as.numeric(range(d$at)) + c(0, 36000)
  )
  p <- vplot(d) |>
    mark_point(x = x, y = y, alpha = day) |>
    scale_alpha_date(range = c(0.5, 1), name = "When")
  sc <- train_scales(p)$alpha
  expect_equal(sc$map(range(d$day)), c(0.5, 1))
  expect_identical(sc$name, "When")
})

test_that("the date scales check their limits and range", {
  p <- vplot(date_df())
  expect_error(scale_colour_date(p, limits = c(1, 2)), "Date")
  expect_error(
    scale_colour_datetime(p, limits = as.Date(c("2020-01-01", "2020-02-01"))),
    "POSIXct"
  )
  expect_error(
    scale_fill_date(p, limits = as.Date("2020-01-01")),
    "two"
  )
  expect_error(scale_alpha_date(p, range = c(0, 2)), "<= 1")
  expect_error(scale_size_datetime(p, range = c("a", "b")), "numeric")
  # and their break interval, by the class they map
  expect_error(
    scale_colour_date(p, date_breaks = "1 fortnight"),
    "date_breaks.*1 fortnight"
  )
  expect_error(scale_fill_date(p, date_breaks = "6 hours"), "6 hours")
  expect_no_error(scale_fill_datetime(p, date_breaks = "6 hours"))
})

test_that("an NA end of a date scale's limits comes from the data", {
  d <- date_df()
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = day) |>
    scale_colour_date(limits = as.Date(c(NA, "2020-12-31")))
  sc <- train_scales(p)$color
  expect_equal(sc$range, as.numeric(c(min(d$day), as.Date("2020-12-31"))))
  p <- vplot(d) |>
    mark_point(x = x, y = y, size = at) |>
    scale_size_datetime(
      limits = as.POSIXct(c("2020-01-01 02:00", NA), tz = "UTC")
    )
  sc <- train_scales(p)$size
  expect_equal(
    sc$range,
    as.numeric(c(as.POSIXct("2020-01-01 02:00", tz = "UTC"), max(d$at)))
  )
})

test_that("POSIXlt limits on a date-time scale act as the same POSIXct limits", {
  at <- as.POSIXct(c("2024-01-01 06:00", "2024-01-01 18:00"), tz = "Asia/Tokyo")
  d <- data.frame(t = at, y = 1:2)
  lt <- as.POSIXlt(c("2024-01-01 00:00", "2024-01-02 00:00"), tz = "Asia/Tokyo")
  axis <- function(lim) {
    train_scales(
      vplot(d) |> mark_point(x = t, y = y) |> scale_x_datetime(limits = lim)
    )$x
  }
  expect_equal(axis(lt)$domain, axis(as.POSIXct(lt))$domain)
  expect_equal(axis(lt)$labels, axis(as.POSIXct(lt))$labels)
  colour <- function(lim) {
    train_scales(
      vplot(d) |>
        mark_point(x = y, y = y, color = t) |>
        scale_colour_datetime(limits = lim)
    )$color
  }
  expect_equal(colour(lt)$range, as.numeric(as.POSIXct(lt)))
  expect_equal(colour(lt)$time_zone, "Asia/Tokyo")
})

test_that("a date scale refuses data of another class, as ggplot2 does", {
  d <- date_df()
  expect_error(
    train_scales(
      vplot(d) |> mark_point(x = x, y = y, color = y) |> scale_colour_date()
    ),
    "Date"
  )
  expect_error(
    train_scales(
      vplot(d) |>
        mark_point(x = x, y = y, color = day) |>
        scale_colour_datetime()
    ),
    "POSIXct"
  )
  expect_error(
    train_scales(
      vplot(d) |> mark_point(x = x, y = y, alpha = y) |> scale_alpha_date()
    ),
    "Date"
  )
  expect_error(
    train_scales(
      vplot(d) |> mark_point(x = x, y = y, size = day) |> scale_size_datetime()
    ),
    "POSIXct"
  )
})

test_that("scale_color_date() and scale_color_datetime() are the colour forms", {
  expect_identical(scale_color_date, scale_colour_date)
  expect_identical(scale_color_datetime, scale_colour_datetime)
})

test_that("a date colour scale survives the JSON round trip", {
  p <- vplot(date_df()) |>
    mark_point(x = x, y = y, color = day) |>
    scale_colour_date(date_breaks = "3 months", date_labels = "%b")
  json <- spec_to_json(p)
  back <- spec_from_json(json, data = date_df())
  expect_identical(
    train_scales(back)$color$legend_labels,
    train_scales(p)$color$legend_labels
  )
})

test_that("the spec schema takes a date colour scale and a date axis", {
  skip_if_not_installed("jsonvalidate")
  validator <- getExportedValue("jsonvalidate", "json_validator")
  v <- validator(spec_schema(as = "path"), engine = "ajv")
  p <- vplot(date_df()) |>
    mark_point(x = day, y = y, color = day) |>
    scale_colour_date() |>
    scale_x_date()
  expect_true(v(spec_to_json(p)))
})

test_that("the date colour scales match ggplot2's breaks and labels", {
  skip_if_not_installed("ggplot2")
  d <- date_df()
  gg_labels <- function(p, aes) {
    s <- ggplot2::ggplot_build(p)$plot$scales$get_scales(aes)
    lim <- s$get_limits()
    br <- s$get_breaks()
    keep <- !is.na(br) & br >= lim[1] & br <= lim[2]
    s$get_labels()[keep]
  }
  g <- ggplot2::ggplot(d, ggplot2::aes(x, y, colour = day)) +
    ggplot2::geom_point() +
    ggplot2::scale_colour_date(date_breaks = "2 months", date_labels = "%b %Y")
  v <- vplot(d) |>
    mark_point(x = x, y = y, color = day) |>
    scale_colour_date(date_breaks = "2 months", date_labels = "%b %Y")
  expect_identical(train_scales(v)$color$legend_labels, gg_labels(g, "colour"))
  g <- ggplot2::ggplot(d, ggplot2::aes(x, y, colour = at)) +
    ggplot2::geom_point() +
    ggplot2::scale_colour_datetime(
      date_breaks = "6 hours",
      date_labels = "%H:%M"
    )
  v <- vplot(d) |>
    mark_point(x = x, y = y, color = at) |>
    scale_colour_datetime(date_breaks = "6 hours", date_labels = "%H:%M")
  expect_identical(train_scales(v)$color$legend_labels, gg_labels(g, "colour"))
})
