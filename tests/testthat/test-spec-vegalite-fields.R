# spec_to_vegalite() / spec_from_vegalite(): Vega-Lite field types, level order, missing-value labels, dates and times, and escaped field names.

test_that("factor levels export as the Vega-Lite sort order", {
  d <- data.frame(
    g = factor(c("a", "b", "c"), levels = c("c", "a", "b")),
    n = 1:3,
    s = factor(c("x", "y", "x"), levels = c("y", "x"))
  )
  enc <- spec_to_vegalite(
    vplot(d) |> mark_point(x = g, y = n, color = s, shape = s)
  )$encoding
  expect_identical(enc$x$sort, c("c", "a", "b"))
  expect_identical(enc$shape$sort, c("y", "x"))
  # a colour's levels are its domain too, paired with its colours
  expect_identical(enc$color$sort, c("y", "x"))
  expect_identical(enc$color$scale$domain, c("y", "x"))
  # an unused level is dropped, as the trained scale drops it
  d$g <- factor(d$g, levels = c("z", "c", "a", "b"))
  enc <- spec_to_vegalite(vplot(d) |> mark_bar(x = g, y = n))$encoding
  expect_identical(enc$x$sort, c("c", "a", "b"))
  # levels already in Vega-Lite's ascending order need no sort
  d$g <- factor(c("a", "b", "c"))
  expect_null(
    spec_to_vegalite(vplot(d) |> mark_bar(x = g, y = n))$encoding$x$sort
  )
  # a scale's limits are the domain, which fixes the order already
  p <- vplot(d) |>
    mark_bar(x = g, y = n) |>
    scale_x_discrete(limits = c("b", "a", "c"))
  enc <- spec_to_vegalite(p)$encoding
  expect_null(enc$x$sort)
  expect_identical(unlist(enc$x$scale$domain), c("b", "a", "c"))
  # numbers drawn as categories keep their numeric order unwritten
  k <- data.frame(k = c(10, 4, 6), n = 1:3)
  p <- vplot(k) |> mark_point(x = k, y = n) |> scale_x_discrete()
  expect_null(spec_to_vegalite(p)$encoding$x$sort)
})

test_that("a discrete axis with missing values leaves NA out of its sort", {
  d <- data.frame(
    g = factor(c("b", NA, "a"), levels = c("b", "a")),
    n = 1:3
  )
  enc <- spec_to_vegalite(vplot(d) |> mark_point(x = g, y = n))$encoding
  # Vega-Lite places the values a sort array leaves out after it, so the
  # missing values keep their place at the end
  expect_identical(enc$x$sort, c("b", "a"))
  # and labels them "NA", where Vega would write "null"
  expect_match(enc$x$axis$labelExpr, "null")
  expect_match(enc$x$axis$labelExpr, "'NA'")
  expect_null(
    spec_to_vegalite(vplot(d[-2, ]) |> mark_point(x = g, y = n))$encoding$x$axis
  )
  # levels already ascending still need the array, as Vega would put null
  # first without one
  s <- data.frame(s = c("p", "q", "p", "q", NA, "p"), y = 1:6)
  enc <- spec_to_vegalite(vplot(s) |> mark_point(x = s, y = y))$encoding
  expect_identical(enc$x$sort, c("p", "q"))
  # a logical: booleans in the array, and labelled as R prints them
  b <- data.frame(b = c(TRUE, FALSE, NA, TRUE), y = 1:4)
  enc <- spec_to_vegalite(
    vplot(b) |> mark_point(x = b, y = y) |> scale_x_discrete()
  )$encoding
  expect_identical(enc$x$sort, c(FALSE, TRUE))
  expect_match(enc$x$axis$labelExpr, "'TRUE'")
  expect_match(enc$x$axis$labelExpr, "'FALSE'")
  expect_match(enc$x$axis$labelExpr, "'NA'")
})

test_that("an imported discrete axis keeps its NA label and order on export", {
  d <- data.frame(g = c("b", NA, "a"), y = 1:3)
  vl <- spec_to_vegalite(
    vplot(transform(d, g = factor(g, levels = c("b", "a")))) |>
      mark_point(x = g, y = y)
  )
  # the import types the channel; its export still labels the missing
  # values "NA" and sorts them last
  back <- spec_to_vegalite(spec_from_vegalite(vl))
  expect_identical(back$encoding$x$axis$labelExpr, .VL_NA_LABEL)
  expect_identical(back$encoding$x$sort, c("b", "a"))
  expect_identical(back, vl)
})

test_that("a logical colour or shape legend labels its keys as R prints them", {
  b <- data.frame(x = 1:4, y = 1:4, b = c(TRUE, FALSE, TRUE, FALSE))
  enc <- spec_to_vegalite(
    vplot(b) |> mark_point(x = x, y = y, color = b, shape = b)
  )$encoding
  for (ch in c("color", "shape")) {
    expect_match(enc[[ch]]$legend$labelExpr, "'TRUE'")
    expect_match(enc[[ch]]$legend$labelExpr, "'FALSE'")
  }
  # with missing values, the same expression labels the null key "NA" (the
  # point with no shape is removed)
  b$b[2] <- NA
  enc <- suppressWarnings(spec_to_vegalite(
    vplot(b) |> mark_point(x = x, y = y, color = b, shape = b)
  ))$encoding
  for (ch in c("color", "shape")) {
    expect_match(enc[[ch]]$legend$labelExpr, "'TRUE'")
    expect_match(enc[[ch]]$legend$labelExpr, "'NA'")
  }
  # text keeps Vega's own labels apart from NA
  d <- data.frame(x = 1:3, y = 1:3, g = c("a", NA, "b"))
  enc <- spec_to_vegalite(
    vplot(d) |> mark_point(x = x, y = y, color = g)
  )$encoding
  expect_identical(enc$color$legend$labelExpr, .VL_NA_LABEL)
})

test_that("a discrete x imports in the order Vega-Lite sorts it", {
  vl <- list(
    data = list(
      values = list(
        list(a = "c", b = 1),
        list(a = "a", b = 2),
        list(a = "d", b = 3)
      )
    ),
    mark = "point",
    encoding = list(
      x = list(field = "a", type = "nominal", sort = "descending"),
      y = list(field = "b", type = "quantitative")
    )
  )
  x_levels <- function(vl) {
    p <- spec_from_vegalite(vl)
    build_panels(p)$scales$x$levels
  }
  # (orders read from Vega-Lite 5's compiled scale domains)
  expect_identical(x_levels(vl), c("d", "c", "a"))
  # an order with no field is the data's order
  vl$encoding$x$sort <- list(order = "descending")
  expect_identical(x_levels(vl), c("c", "a", "d"))
  # a null comes first in ascending order, the default, and last in
  # descending order
  vl$data$values[[2]]$a <- NULL
  vl$encoding$x$sort <- NULL
  expect_identical(x_levels(vl), c(NA, "c", "d"))
  vl$encoding$x$sort <- "descending"
  expect_identical(x_levels(vl), c("d", "c", NA))
  # a sort by another field is reported
  vl$encoding$x$sort <- list(field = "b", order = "descending")
  expect_warning(spec_from_vegalite(vl), "sort of discrete x 'a'")
  # a null comes first on another channel reading the field too; a
  # descending field another channel reads keeps its order, reported
  vl$encoding$x$sort <- NULL
  vl$encoding$color <- list(field = "a", type = "nominal")
  p <- expect_no_warning(spec_from_vegalite(vl))
  expect_identical(build_panels(p)$scales$x$levels, c(NA, "c", "d"))
  vl$encoding$x$sort <- "descending"
  expect_warning(
    spec_from_vegalite(vl),
    "the order of discrete x 'a' \\(its field is on another channel\\)"
  )
})

test_that("layers that sort a discrete x differently sort it ascending, reported", {
  x <- function(...) list(x = list(field = "a", type = "nominal", ...))
  y <- list(y = list(field = "b", type = "quantitative"))
  vl <- list(
    data = list(
      values = list(
        list(a = "c", b = 1),
        list(a = "a", b = 2),
        list(a = "d", b = 3)
      )
    ),
    layer = list(
      list(mark = "point", encoding = c(x(sort = "descending"), y)),
      list(mark = "tick", encoding = c(x(), y))
    )
  )
  x_levels <- function(vl) build_panels(spec_from_vegalite(vl))$scales$x$levels
  # (orders read from Vega-Lite 5's compiled scale domains)
  expect_warning(
    expect_identical(x_levels(vl), c("a", "c", "d")),
    "conflicting sorts of discrete x 'a'"
  )
  # a sort given as "ascending" is the default, no conflict
  vl$layer[[1]]$encoding <- c(x(sort = "ascending"), y)
  expect_no_warning(expect_identical(x_levels(vl), c("a", "c", "d")))
  # a null sort leaves the order to the other layer's
  vl$layer[[1]]$encoding <- c(x(sort = "descending"), y)
  vl$layer[[2]]$encoding <- c(
    list(x = list(field = "a", type = "nominal", sort = NULL)),
    y
  )
  expect_no_warning(expect_identical(x_levels(vl), c("d", "c", "a")))
})

test_that("a facet sorted by an order with no field sorts its panels ascending", {
  vl <- list(
    data = list(
      values = list(
        list(a = 1, g = "c"),
        list(a = 2, g = "a"),
        list(a = 3, g = "d")
      )
    ),
    facet = list(
      field = "g",
      type = "nominal",
      sort = list(order = "descending")
    ),
    spec = list(
      mark = "point",
      encoding = list(x = list(field = "a", type = "quantitative"))
    )
  )
  # (Vega-Lite 5 draws the panels a, c, d)
  p <- spec_from_vegalite(vl)
  expect_type(p@data$g, "character")
})

test_that("a discrete y sorted by an order with no field keeps the data's order", {
  vl <- list(
    data = list(
      values = list(
        list(a = "c", b = 1),
        list(a = "a", b = 2),
        list(a = "d", b = 3)
      )
    ),
    mark = "point",
    encoding = list(
      y = list(
        field = "a",
        type = "nominal",
        sort = list(order = "descending")
      ),
      x = list(field = "b", type = "quantitative")
    )
  )
  p <- expect_no_warning(spec_from_vegalite(vl))
  # top down c, a, d as Vega-Lite draws it: bottom up d, a, c
  expect_identical(build_panels(p)$scales$y$levels, c("d", "a", "c"))
})

test_that("spec_from_vegalite() reads a sort array back as the level order", {
  vl <- list(
    data = list(
      values = list(
        list(g = "a", n = 1, s = "x"),
        list(g = "b", n = 2, s = "y"),
        list(g = "c", n = 3, s = "x"),
        list(g = "d", n = 4, s = "y")
      )
    ),
    mark = "point",
    encoding = list(
      x = list(field = "g", type = "nominal", sort = list("c", "a", "b")),
      y = list(field = "n", type = "quantitative"),
      color = list(field = "s", type = "ordinal", sort = list("y", "x"))
    )
  )
  p <- spec_from_vegalite(vl)
  # values the array leaves out follow it, as Vega-Lite draws them
  expect_identical(levels(p@data$g), c("c", "a", "b", "d"))
  expect_true(is.ordered(p@data$s))
  expect_identical(levels(p@data$s), c("y", "x"))
  expect_identical(build_panels(p)$scales$x$levels, c("c", "a", "b", "d"))
  # an ascending sort order leaves the column alone
  vl$encoding$x$sort <- "ascending"
  expect_type(spec_from_vegalite(vl)@data$g, "character")
  # the export's level order comes back
  d <- data.frame(
    g = factor(c("a", "b", "c"), levels = c("c", "a", "b")),
    n = 1:3
  )
  back <- spec_from_vegalite(
    spec_to_vegalite(vplot(d) |> mark_point(x = g, y = n), json = TRUE)
  )
  expect_identical(levels(back@data$g), c("c", "a", "b"))
  # a facet's sort array orders its panels
  fv <- list(
    data = list(values = list(list(f = "a", n = 1), list(f = "b", n = 2))),
    facet = list(field = "f", type = "nominal", sort = list("b", "a")),
    spec = list(
      mark = "point",
      encoding = list(
        x = list(field = "n", type = "quantitative"),
        y = list(field = "n", type = "quantitative")
      )
    )
  )
  expect_identical(levels(spec_from_vegalite(fv)@data$f), c("b", "a"))
  fv$facet <- NULL
  fv$facet$row <- list(field = "f", sort = list("b", "a"))
  expect_identical(levels(spec_from_vegalite(fv)@data$f), c("b", "a"))
})

test_that("a sort array leaves a field another channel reads as numbers alone", {
  vl <- list(
    data = list(values = list(list(a = 3), list(a = 1), list(a = 2))),
    mark = "point",
    encoding = list(
      x = list(field = "a", type = "nominal", sort = list(3, 1, 2)),
      y = list(field = "a", type = "quantitative")
    )
  )
  p <- spec_from_vegalite(vl)
  expect_type(p@data$a, "double")
  expect_identical(build_panels(p)$scales$y$type, "continuous")
})

test_that("spec_to_vegalite() types each field from its trained scale", {
  d <- data.frame(
    a = c(1, 2, 3),
    b = c(2, 5, 3),
    g = c("u", "v", "u"),
    o = factor(c("lo", "hi", "lo"), levels = c("lo", "hi"), ordered = TRUE),
    day = as.Date("2020-01-01") + 0:2
  )
  enc <- spec_to_vegalite(
    vplot(d) |> mark_point(x = a, y = b, color = g, shape = o, size = a)
  )$encoding
  types <- vapply(enc, function(e) e$type, character(1))
  expect_mapequal(
    types,
    c(
      x = "quantitative",
      y = "quantitative",
      color = "nominal",
      shape = "ordinal",
      size = "quantitative"
    )
  )
  # a date axis is temporal; numbers on a discrete scale are nominal
  enc <- spec_to_vegalite(vplot(d) |> mark_line(x = day, y = b))$encoding
  expect_identical(enc$x$type, "temporal")
  enc <- spec_to_vegalite(
    vplot(d) |> mark_point(x = a, y = b) |> scale_x_discrete()
  )$encoding
  expect_identical(enc$x$type, "nominal")
  # an identity scale's colours are categories
  d$col <- c("red", "blue", "red")
  enc <- spec_to_vegalite(
    vplot(d) |> mark_point(x = a, y = b, color = col) |> scale_color_identity()
  )$encoding
  expect_identical(enc$color$type, "nominal")
  # a count carries no field and needs no type; x2 takes the type of x
  enc <- spec_to_vegalite(vplot(d) |> mark_bar(x = g))$encoding
  expect_identical(enc$x$type, "nominal")
  expect_null(enc$y$type)
  enc <- suppressWarnings(spec_to_vegalite(
    vplot(d) |> mark_rect(xmin = a, xmax = b, ymin = a, ymax = b)
  ))$encoding
  expect_identical(enc$x$type, "quantitative")
  expect_null(enc$x2$type)
})

test_that("spec_from_vegalite() reads a temporal field back as dates", {
  d <- data.frame(
    day = as.Date("2020-01-01") + 0:2,
    at = as.POSIXct("2020-01-01 10:30:00", tz = "UTC") + c(0, 3600, 7200),
    v = c(2, 5, 3)
  )
  p <- vplot(d) |> mark_line(x = day, y = v) |> mark_point(x = at, y = v)
  vl <- spec_to_vegalite(p)
  # a date-time is written as ISO 8601 in UTC, which browsers parse alike
  expect_identical(vl$data$values[[1]]$at, "2020-01-01T10:30:00.000Z")
  back <- spec_from_vegalite(vl)
  expect_s3_class(back@data$day, "Date")
  expect_equal(back@data$day, d$day)
  expect_equal(as.numeric(back@data$at), as.numeric(d$at))
  expect_identical(spec_to_vegalite(back), vl)
  # Vega-Lite also takes a temporal field as epoch milliseconds, labelled
  # in local time on a local scale
  hand <- spec_from_vegalite(list(
    data = list(values = list(list(t = 0, v = 1), list(t = 864e5, v = 2))),
    mark = "line",
    encoding = list(
      x = list(field = "t", type = "temporal"),
      y = list(field = "v", type = "quantitative")
    )
  ))
  expect_identical(as.numeric(hand@data$t), c(0, 86400))
  expect_identical(attr(hand@data$t, "tzone"), "")
})

test_that("a date-time on a local Vega-Lite scale imports in local time", {
  withr::local_timezone("America/New_York")
  at <- as.POSIXct(c("2020-01-01 10:00", "2020-01-01 16:00"))
  p <- vplot(data.frame(at = at, v = 1:2)) |>
    mark_line(x = at, y = v) |>
    scale_x_datetime(limits = at)
  vl <- spec_to_vegalite(p)
  expect_null(vl$encoding$x$scale$type)
  back <- spec_from_vegalite(vl)
  # the session's zone, so the clock times read as exported
  expect_identical(back@data$at, at)
  expect_identical(back@scales[[1]]@domain, at)
  expect_identical(spec_to_vegalite(back), vl)
  # a DateTime without `utc: true` is a local clock time, one with it UTC
  dt <- function(hours, utc = NULL) {
    c(list(year = 2020, month = 1, date = 1, hours = hours), utc = utc)
  }
  read <- function(scale) {
    spec_from_vegalite(list(
      data = list(values = list(list(at = "2020-01-01T12:00:00", v = 1))),
      mark = "point",
      encoding = list(
        x = list(field = "at", type = "temporal", scale = scale),
        y = list(field = "v", type = "quantitative")
      )
    ))
  }
  local <- read(list(domain = list(dt(9), dt(17, utc = TRUE))))
  expect_identical(
    local@scales[[1]]@domain,
    as.POSIXct(c("2020-01-01 09:00", "2020-01-01 12:00"))
  )
  expect_identical(local@data$at, as.POSIXct("2020-01-01 12:00"))
  # on a utc scale the same objects read as UTC date-times
  utc <- read(list(type = "utc", domain = list(dt(9), dt(17, utc = TRUE))))
  expect_identical(
    utc@scales[[1]]@domain,
    as.POSIXct(c("2020-01-01 14:00", "2020-01-01 17:00"), tz = "UTC")
  )
  expect_identical(utc@data$at, as.POSIXct("2020-01-01 12:00", tz = "UTC"))
  # 24:00 is the next midnight
  end <- read(list(domain = list(dt(0), dt(24))))@scales[[1]]@domain
  expect_identical(end[2], as.POSIXct("2020-01-02 00:00"))
})

test_that("a local clock time the zone skips or repeats reads as a browser reads it", {
  withr::local_timezone("Europe/Berlin")
  read <- function(t, scale = NULL) {
    spec_from_vegalite(list(
      data = list(
        values = lapply(seq_along(t), function(i) list(t = t[[i]], v = i))
      ),
      mark = "line",
      encoding = list(
        x = list(field = "t", type = "temporal", scale = scale),
        y = list(field = "v", type = "quantitative")
      )
    ))
  }
  utc <- function(x) format(x, "%Y-%m-%d %H:%M", tz = "UTC")
  # 28 March 2021 skips 02:00-03:00: a time in the gap moves forward by the
  # hour, as JavaScript's Date does, and the column stays date-times
  p <- read(c(
    "2021-03-28T01:00:00",
    "2021-03-28T02:00:00",
    "2021-03-28T02:30:00",
    "2021-03-28T03:00:00"
  ))
  expect_s3_class(p@data$t, "POSIXct")
  expect_identical(
    utc(p@data$t),
    c(
      "2021-03-28 00:00",
      "2021-03-28 01:00",
      "2021-03-28 01:30",
      "2021-03-28 01:00"
    )
  )
  # 31 October 2021 passes 02:30 twice: the earlier instant, in summer time
  p <- read(c("2021-10-31T02:30:00", "2021-11-01T10:00:00"))
  expect_identical(utc(p@data$t[1]), "2021-10-31 00:30")
  # a DateTime in the gap too
  dt <- list(year = 2021, month = 3, date = 28, hours = 2, minutes = 30)
  p <- read(
    c("2021-03-27T10:00:00", "2021-03-29T10:00:00"),
    scale = list(
      domain = list(dt, list(year = 2021, month = 3, date = 30, hours = 0))
    )
  )
  expect_identical(utc(p@scales[[1]]@domain[1]), "2021-03-28 01:30")
})

test_that("a local clock time with fractional seconds keeps its day's offset", {
  withr::local_timezone("Europe/Berlin")
  # on the day summer time starts, after the change, before it, and in the
  # skipped hour: exactly the offset in force, whatever the fraction (read
  # from the clock text, which keeps six digits, it came out a microsecond
  # off, and the first in the wrong hour)
  wall <- as.numeric(as.POSIXct(
    c("1994-03-27 15:26:11", "1994-03-27 01:59:59", "1994-03-27 02:30:00"),
    tz = "UTC"
  )) +
    c(0.573326335, 0.5, 0.25)
  got <- .vl_local_instant(wall)
  expect_equal(got - wall, c(-7200, -3600, -3600), tolerance = 0)
  # a column read back as local date-times keeps the fraction
  p <- spec_from_vegalite(list(
    data = list(values = list(list(t = "1994-03-27T15:26:11.717", v = 1))),
    mark = "point",
    encoding = list(
      x = list(field = "t", type = "temporal"),
      y = list(field = "v", type = "quantitative")
    )
  ))
  expect_identical(
    format(p@data$t, "%Y-%m-%d %H:%M:%OS3", tz = "UTC"),
    "1994-03-27 13:26:11.717"
  )
})

test_that("local clock times resolve together as each resolves alone", {
  utc <- function(x) format(.POSIXct(x, tz = "UTC"), "%Y-%m-%d %H:%M:%S")
  # a gap, a repeated time and an ordinary one, with a missing value among
  # them, in zones that change by an hour or by half an hour, north and
  # south of the equator
  cases <- list(
    "Europe/Berlin" = c(
      "2021-03-28 02:30:00",
      "2021-10-31 02:30:00",
      "2021-06-01 12:00:00"
    ),
    "America/New_York" = c(
      "2021-03-14 02:15:00",
      "2021-11-07 01:30:00",
      "2021-01-15 23:59:59"
    ),
    "Australia/Lord_Howe" = c(
      "2021-10-03 02:15:00",
      "2021-04-04 01:45:00",
      "2021-07-01 08:00:00"
    )
  )
  want <- list(
    "Europe/Berlin" = c(
      "2021-03-28 01:30:00",
      "2021-10-31 00:30:00",
      "2021-06-01 10:00:00"
    ),
    "America/New_York" = c(
      "2021-03-14 07:15:00",
      "2021-11-07 05:30:00",
      "2021-01-16 04:59:59"
    ),
    "Australia/Lord_Howe" = c(
      "2021-10-02 15:45:00",
      "2021-04-03 14:45:00",
      "2021-06-30 21:30:00"
    )
  )
  for (zone in names(cases)) {
    withr::local_timezone(zone)
    wall <- as.numeric(as.POSIXct(cases[[zone]], tz = "UTC"))
    wall <- c(wall[1:2], NA, wall[3])
    got <- .vl_local_instant(wall)
    expect_identical(utc(got), c(want[[zone]][1:2], NA, want[[zone]][3]))
    expect_identical(got, vapply(wall, .vl_local_instant, numeric(1)))
    # the zone's offsets read from the clock where the platform gives none
    expect_identical(
      .vl_zone_offset(got[!is.na(got)]),
      .vl_zone_offset(got[!is.na(got)], gmtoff = FALSE)
    )
  }
})

test_that("a temporal field's UTC offset is applied on import", {
  read <- function(t, scale = list(type = "utc")) {
    spec_from_vegalite(list(
      data = list(
        values = lapply(seq_along(t), function(i) {
          list(t = t[[i]], v = i)
        })
      ),
      mark = "point",
      encoding = list(
        x = list(field = "t", type = "temporal", scale = scale),
        y = list(field = "v", type = "quantitative")
      )
    ))@data$t
  }
  utc <- function(x) as.POSIXct(x, tz = "UTC")
  # on a local scale the same instants, in the session's zone, and a
  # date-time with no offset in local time, as a browser reads it
  withr::local_timezone("Asia/Kolkata")
  expect_identical(
    read(
      c("2020-01-01T10:00:00+01:00", "2020-01-01T10:00:00"),
      scale = NULL
    ),
    as.POSIXct(c("2020-01-01 14:30:00", "2020-01-01 10:00:00"), tz = "")
  )
  expect_equal(
    read(c(
      "2020-01-01T10:00:00+01:00",
      "2020-01-01T10:00:00-05:00",
      "2020-01-01T10:00:00Z",
      "2020-01-01T10:00:00"
    )),
    utc(c(
      "2020-01-01 09:00:00",
      "2020-01-01 15:00:00",
      "2020-01-01 10:00:00",
      "2020-01-01 10:00:00"
    ))
  )
  expect_equal(read("2020-01-01T10:00+0530"), utc("2020-01-01 04:30:00"))
  # a partial date, or a date among date-times, stays text rather than
  # being read wrongly
  expect_identical(read(c("2020-01", "2020-02")), c("2020-01", "2020-02"))
  expect_identical(
    read(c("2020-01-01", "2020-01-01T10:00:00Z")),
    c("2020-01-01", "2020-01-01T10:00:00Z")
  )
})

test_that("a nominal or ordinal field over numbers imports as discrete", {
  vl <- list(
    data = list(values = list(list(a = 1, b = 2), list(a = 3, b = 5))),
    mark = "point",
    encoding = list(
      x = list(field = "a", type = "ordinal"),
      y = list(field = "b", type = "quantitative"),
      color = list(field = "a", type = "nominal")
    )
  )
  sc <- .build_panels(spec_from_vegalite(vl))$scales
  expect_true(sc$x$discrete)
  expect_false(sc$y$discrete)
  expect_identical(sc$color$type, "discrete")
})

test_that("a date on colour exports as a temporal field", {
  d <- data.frame(
    x = 1:3,
    y = 1:3,
    day = as.Date("2020-01-01") + c(0, 30, 60),
    at = as.POSIXct("2020-01-01", tz = "UTC") + 3600 * (0:2)
  )
  vl <- spec_to_vegalite(vplot(d) |> mark_point(x = x, y = y, color = day))
  expect_identical(vl$encoding$color$type, "temporal")
  vl <- spec_to_vegalite(vplot(d) |> mark_point(x = x, y = y, fill = at))
  expect_identical(vl$encoding$color$type, "temporal")
})

test_that("a date legend exports the format vellumplot labels it with", {
  d <- data.frame(
    x = 1:5,
    y = 1:5,
    day = as.Date("2020-01-01") + c(0, 30, 60, 90, 120),
    at = as.POSIXct("2020-01-01", tz = "UTC") + 3600 * (0:4)
  )
  # hourly data: Vega-Lite's default "%b %d, %Y" would label every key alike.
  # The format goes on the legend with the default (time) format type, and
  # the scale reads the UTC date-times in UTC; this is the structure that
  # renders 00:00, 01:00, ... in vega 5.33 (a "utc" formatType is dropped)
  enc <- spec_to_vegalite(
    vplot(d) |> mark_point(x = x, y = y, color = at)
  )$encoding$color
  expect_identical(enc$legend, list(format = "%H:%M"))
  expect_identical(enc$scale$type, "utc")
  expect_identical(enc$type, "temporal")
  legend_format <- function(df, var) {
    p <- vplot(df) |> mark_point(x = x, y = y, color = !!rlang::sym(var))
    spec_to_vegalite(p)$encoding$color$legend$format
  }
  expect_identical(legend_format(d, "day"), "%b")
  # the breaks are matched in the scale's own zone
  zoned <- data.frame(
    x = 1:5,
    y = 1:5,
    ny = as.POSIXct("2020-01-01", tz = "America/New_York") + 3600 * (0:4),
    tokyo = seq(
      as.POSIXct("2020-01-01", tz = "Asia/Tokyo"),
      by = "month",
      length.out = 5
    )
  )
  expect_identical(suppressWarnings(legend_format(zoned, "ny")), "%H:%M")
  expect_identical(suppressWarnings(legend_format(zoned, "tokyo")), "%b")
  # pretty()'s year-month and seconds labels
  spans <- data.frame(
    x = 1:2,
    y = 1:2,
    months = as.Date("2020-01-01") + c(0, 730),
    secs = as.POSIXct("2020-01-01", tz = "UTC") + c(0, 20)
  )
  expect_identical(legend_format(spans, "months"), "%Y-%m")
  expect_identical(legend_format(spans, "secs"), "%S")
  # hidden breaks keep their hidden legend
  hidden <- vplot(d) |>
    mark_point(x = x, y = y, color = at) |>
    scale_color_continuous(breaks = NULL)
  enc <- spec_to_vegalite(hidden)$encoding$color
  expect_true("legend" %in% names(enc))
  expect_null(enc$legend)
})

test_that("a date-time legend keeps the zone rule of a date-time axis", {
  withr::local_timezone("Europe/Berlin")
  hours <- function(tz) as.POSIXct("2020-01-01", tz = tz) + 3600 * (0:5)
  d <- data.frame(
    x = 1:6,
    y = 1:6,
    at = hours(""),
    berlin = hours("Europe/Berlin")
  )
  for (aes in c("color", "size")) {
    vlc <- aes
    # the session's zone keeps Vega-Lite's local scale, which labels the
    # keys in the viewer's zone, as an axis's; Vega-Lite picks the keys
    p <- vplot(d) |> mark_point(x = x, y = y, !!rlang::sym(aes) := at)
    vl <- expect_no_warning(spec_to_vegalite(p))
    enc <- vl$encoding[[vlc]]
    expect_null(enc$scale$type, info = aes)
    expect_identical(enc$legend$format, "%H:%M", info = aes)
    expect_null(enc$legend$values, info = aes)
    back <- spec_from_vegalite(vl)
    expect_identical(spec_to_vegalite(back), vl, info = aes)
    # a named zone is labelled in UTC, and reported
    p <- vplot(d) |> mark_point(x = x, y = y, !!rlang::sym(aes) := berlin)
    expect_warning(
      vl <- spec_to_vegalite(p),
      "time zone 'Europe/Berlin' (",
      fixed = TRUE
    )
    enc <- vl$encoding[[vlc]]
    expect_identical(enc$scale$type, "utc", info = aes)
    expect_identical(enc$legend$format, "%H:%M", info = aes)
    expect_null(enc$legend$values, info = aes)
  }
})

test_that("a date axis exports on a utc scale with the format vellumplot labels it with", {
  d <- data.frame(
    day = as.Date("2020-01-01") + c(0, 10, 20),
    at = as.POSIXct("2020-01-01", tz = "UTC") + 3600 * c(0, 6, 12),
    y = 1:3
  )
  # the values are written in UTC; a Vega-Lite time scale would label them
  # in the viewer's zone (UTC midnight reads "01 AM" in Berlin)
  enc <- spec_to_vegalite(vplot(d) |> mark_line(x = day, y = y))$encoding
  expect_identical(enc$x$scale, list(type = "utc"))
  expect_identical(enc$x$axis$format, "%b %d")
  enc <- spec_to_vegalite(vplot(d) |> mark_line(x = y, y = at))$encoding
  expect_identical(enc$y$scale, list(type = "utc"))
  expect_identical(enc$y$axis$format, "%H:%M")
  # a date-time in the session's zone keeps the viewer's local time scale
  local <- transform(d, at = as.POSIXct("2020-01-01") + 3600 * c(0, 6, 12))
  enc <- spec_to_vegalite(vplot(local) |> mark_line(x = at, y = y))$encoding
  expect_null(enc$x$scale$type)
  expect_identical(enc$x$axis$format, "%H:%M")
  # Vega-Lite has no named zone: one is labelled in UTC, and reported
  ny <- transform(
    d,
    at = as.POSIXct("2020-01-01", tz = "America/New_York") + 3600 * c(0, 6, 12)
  )
  expect_warning(
    enc <- spec_to_vegalite(vplot(ny) |> mark_line(x = at, y = y))$encoding,
    "America/New_York"
  )
  expect_identical(enc$x$scale$type, "utc")
  # explicit breaks keep their own labels' format; a hidden axis gets none
  p <- vplot(d) |>
    mark_line(x = day, y = y) |>
    scale_x_date(breaks = as.Date(c("2020-01-01", "2020-01-15")))
  expect_identical(spec_to_vegalite(p)$encoding$x$axis$format, "%Y-%m-%d")
  p <- vplot(d) |> mark_line(x = day, y = y) |> scale_x_date(breaks = NULL)
  expect_null(spec_to_vegalite(p)$encoding$x$axis$format)
  # the import reads the axis back as dates
  back <- spec_from_vegalite(spec_to_vegalite(
    vplot(d) |> mark_line(x = day, y = y)
  ))
  expect_s3_class(back@data$day, "Date")
  expect_identical(
    .build_panels(back)$scales$x$labels,
    .build_panels(vplot(d) |> mark_line(x = day, y = y))$scales$x$labels
  )
})

test_that("a quarterly date axis exports its month-and-year labels and round-trips", {
  d <- data.frame(day = as.Date("2020-02-10") + c(0, 120, 250, 330))
  p <- vplot(d) |> mark_histogram(x = day, bins = 4)
  # pretty() labels breaks three months apart "Apr 2020", which Vega-Lite
  # would label "April" and "2021" without the format
  expect_match(
    .label_text(.build_panels(p)$scales$x$labels),
    "^(Jan|Apr|Jul|Oct) 202[01]$"
  )
  vl <- spec_to_vegalite(p)
  expect_identical(vl$encoding$x$axis$format, "%b %Y")
  expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
})

test_that("date_minor_breaks is reported, as Vega-Lite draws no minor gridlines", {
  d <- data.frame(day = as.Date("2020-01-01") + 0:40, v = 1:41)
  p <- vplot(d) |> mark_line(x = day, y = v)
  expect_no_warning(spec_to_vegalite(p))
  expect_warning(
    vl <- spec_to_vegalite(p |> scale_x_date(date_minor_breaks = "1 week")),
    "date_minor_breaks '1 week' (x, no minor gridlines in Vega-Lite)",
    fixed = TRUE
  )
  # the axis is written as without it
  expect_identical(vl, spec_to_vegalite(p))
})

test_that("minor_breaks is reported, but minor_breaks = NULL is not", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_warning(
    vl <- spec_to_vegalite(p |> scale_x_continuous(minor_breaks = c(2.5, 3.5))),
    "minor_breaks (x, no minor gridlines in Vega-Lite)",
    fixed = TRUE
  )
  expect_identical(vl, spec_to_vegalite(p))
  # Vega-Lite draws no minor gridlines either, so nothing is lost
  vl <- expect_no_warning(
    spec_to_vegalite(p |> scale_x_continuous(minor_breaks = NULL))
  )
  expect_identical(vl, spec_to_vegalite(p))
})

test_that("a date axis exports the ticks and the date_labels vellumplot draws", {
  d <- data.frame(day = as.Date("2020-01-01") + 0:40, v = 1:41)
  p <- vplot(d) |>
    mark_line(x = day, y = v) |>
    scale_x_date(date_breaks = "1 week", date_labels = "%d %b")
  axis <- spec_to_vegalite(p)$encoding$x$axis
  # weeks start on a Monday (30 December 2019, in the padding before the
  # data), where Vega-Lite's own ticks fall on Sundays
  expect_identical(
    axis$values[[1]],
    list(year = 2019L, month = 12L, date = 30L, utc = TRUE)
  )
  expect_length(axis$values, 7L)
  expect_identical(axis$format, "%d %b")
  # the import reads them back as breaks and labels, so they draw the same
  back <- spec_from_vegalite(spec_to_vegalite(p))
  drawn <- function(p) .build_panels(p)$scales$x[c("breaks", "labels")]
  expect_identical(drawn(back), drawn(p))
  expect_identical(spec_to_vegalite(back), spec_to_vegalite(p))
  # strftime conversions d3 spells otherwise are translated, and one it
  # lacks drops the format, reported
  fmt_of <- function(f) {
    spec_to_vegalite(
      vplot(d) |> mark_line(x = day, y = v) |> scale_x_date(date_labels = f)
    )$encoding$x$axis$format
  }
  expect_identical(fmt_of("%F"), "%Y-%m-%d")
  expect_identical(fmt_of("%e %h"), "%e %b")
  expect_identical(fmt_of("100%% %Y"), "100%% %Y")
  expect_warning(f <- fmt_of("%C"), "date_labels '%C'")
  expect_null(f)
  # the padding flags d3 shares with strftime pass through, any other flag
  # is reported whole
  expect_identical(fmt_of("%-d %b"), "%-d %b")
  expect_identical(fmt_of("%_d %0e %-m/%-y"), "%_d %0e %-m/%-y")
  expect_identical(fmt_of("%-k:%M %-l"), "%-H:%M %-I")
  expect_warning(f <- fmt_of("%^b"), "date_labels '%^b'", fixed = TRUE)
  expect_null(f)
  # (glibc's strftime draws `%-T` as `%T`, whose labels a format of
  # vellumplot's labels may then stand in for)
  expect_warning(f <- fmt_of("%-T"), "date_labels '%-T'", fixed = TRUE)
  expect_false(identical(f, "%-T"))
  # the locale's formats, which d3 writes in its own en-US form, too (a
  # format of vellumplot's labels may stand in)
  for (code in c("%c", "%x", "%X")) {
    expect_warning(f <- fmt_of(code), code, fixed = TRUE)
    expect_false(identical(f, code))
  }
  # the import takes d3's padded forms and offset, and reports one strftime
  # has no portable form of
  read_fmt <- function(f) {
    vl <- spec_to_vegalite(vplot(d) |> mark_line(x = day, y = v))
    vl$encoding$x$axis$format <- f
    sc <- spec_from_vegalite(vl)@scales
    Filter(function(s) identical(s@aesthetic, "x"), sc)[[1]]@date_labels
  }
  expect_identical(read_fmt("%_d %b %_H %Z %0m"), "%e %b %k %z %m")
  expect_warning(f <- read_fmt("%-d %b"), "%-d", fixed = TRUE)
  expect_null(f)
  expect_warning(f <- read_fmt("%x"), "%x", fixed = TRUE)
  expect_null(f)
  # a date-time axis in UTC too; one in the session's zone, which Vega-Lite
  # labels in the viewer's, or in a named zone, keeps Vega-Lite's ticks
  at <- as.POSIXct("2020-01-01", tz = "UTC") + 3600 * 0:30
  p <- vplot(data.frame(at = at, v = 1:31)) |> mark_line(x = at, y = v)
  axis <- spec_to_vegalite(p)$encoding$x$axis
  expect_identical(
    axis$values[[1]][c("year", "month", "date", "hours", "minutes")],
    list(year = 2020L, month = 1L, date = 1L, hours = 0L, minutes = 0L)
  )
  back <- spec_from_vegalite(spec_to_vegalite(p))
  expect_identical(drawn(back)$labels, drawn(p)$labels)
  local <- vplot(data.frame(
    at = as.POSIXct("2020-01-01") + 3600 * 0:30,
    v = 1:31
  )) |>
    mark_line(x = at, y = v)
  expect_null(spec_to_vegalite(local)$encoding$x$axis$values)
  ny <- vplot(data.frame(
    at = as.POSIXct("2020-01-01", tz = "America/New_York") + 3600 * 0:30,
    v = 1:31
  )) |>
    mark_line(x = at, y = v)
  expect_null(suppressWarnings(spec_to_vegalite(ny))$encoding$x$axis$values)
  # given breaks and a hidden axis keep theirs
  given <- vplot(d) |>
    mark_line(x = day, y = v) |>
    scale_x_date(breaks = as.Date("2020-01-15"))
  expect_identical(
    spec_to_vegalite(given)$encoding$x$axis$values,
    list(list(year = 2020L, month = 1L, date = 15L, utc = TRUE))
  )
  hidden <- vplot(d) |> mark_line(x = day, y = v) |> scale_x_date(breaks = NULL)
  expect_identical(spec_to_vegalite(hidden)$encoding$x$axis$values, list())
})

test_that("date limits export as a temporal domain and import as dates", {
  d <- data.frame(day = as.Date("2020-01-01") + c(0, 10, 20), y = c(1, 3, 2))
  lim <- as.Date(c("2019-12-15", "2020-02-01"))
  p <- vplot(d) |>
    mark_point(x = day, y = y, color = day) |>
    scale_x_date(limits = lim) |>
    scale_colour_date(limits = lim)
  vl <- spec_to_vegalite(p)
  expect_identical(vl$encoding$x$scale$domain, c("2019-12-15", "2020-02-01"))
  expect_identical(
    vl$encoding$color$scale$domain,
    c("2019-12-15", "2020-02-01")
  )
  back <- spec_from_vegalite(vl)
  x <- Filter(function(s) identical(s@aesthetic, "x"), back@scales)[[1]]
  expect_identical(x@domain, lim)
  expect_identical(x@type, "date")

  at <- as.POSIXct(c("2020-01-01 00:00", "2020-01-02 00:00"), tz = "UTC")
  times <- vplot(data.frame(t = at[1] + 3600 * 1:3, y = 1:3)) |>
    mark_point(x = t, y = y) |>
    scale_x_datetime(limits = at)
  vl <- spec_to_vegalite(times)
  expect_identical(
    vl$encoding$x$scale$domain,
    c("2020-01-01T00:00:00.000Z", "2020-01-02T00:00:00.000Z")
  )
  x <- spec_from_vegalite(vl)@scales[[1]]
  expect_equal(as.numeric(x@domain), as.numeric(at))
  expect_s3_class(x@domain, "POSIXct")
})

test_that("a temporal domain of DateTime objects imports, with months by name", {
  vl <- list(
    data = list(
      values = list(
        list(a = "2020-01-01", b = 2),
        list(a = "2020-02-01", b = 4)
      )
    ),
    mark = "point",
    encoding = list(
      x = list(
        field = "a",
        type = "temporal",
        scale = list(
          domain = list(
            list(year = 2019, month = "Dec", date = 1),
            list(year = 2020, month = "march", date = 1)
          )
        )
      ),
      y = list(field = "b", type = "quantitative")
    )
  )
  x <- spec_from_vegalite(vl)@scales[[1]]
  expect_identical(x@type, "date")
  expect_identical(x@domain, as.Date(c("2019-12-01", "2020-03-01")))
  # one end alone, by name or number
  vl$encoding$x$scale <- list(domainMin = list(year = 2020, month = "Mar"))
  x <- spec_from_vegalite(vl)@scales[[1]]
  expect_identical(x@domain, as.Date(c("2020-03-01", NA)))
  # a month of no known name is refused, not read as January, as are parts
  # that are not whole numbers in their range, or no day of the calendar
  for (end in list(
    list(year = 2020, month = "Marz"),
    list(year = 2020, month = 2.5),
    list(year = 2020.5),
    list(year = 2020, month = 13),
    list(year = 2020, month = 2, date = 30),
    list(year = 2020, hours = -1)
  )) {
    vl$encoding$x$scale <- list(domainMin = end)
    expect_error(spec_from_vegalite(vl), class = "vellumplot_bad_spec")
  }
  # a domain of text that is no date is dropped, with a note
  vl$encoding$x$scale <- list(domain = list("soon", "later"))
  expect_warning(p <- spec_from_vegalite(vl), "not read as dates")
  expect_no_error(.build_panels(p))
})

test_that("an open date limit exports only its finite end", {
  d <- data.frame(day = as.Date("2020-01-01") + c(0, 10, 20), y = c(1, 3, 2))
  p <- vplot(d) |>
    mark_point(x = day, y = y, color = day) |>
    scale_x_date(limits = as.Date(c("2019-12-15", NA))) |>
    scale_colour_date(limits = as.Date(c(NA, "2020-02-01")))
  vl <- spec_to_vegalite(p)
  # a null in `domain` collapses Vega's domain onto the other end, so the
  # finite end is written alone, as a UTC DateTime
  expect_null(vl$encoding$x$scale[["domain"]])
  expect_identical(
    vl$encoding$x$scale$domainMin,
    list(year = 2019L, month = 12L, date = 15L, utc = TRUE)
  )
  expect_null(vl$encoding$color$scale[["domain"]])
  expect_identical(
    vl$encoding$color$scale$domainMax,
    list(year = 2020L, month = 2L, date = 1L, utc = TRUE)
  )
  back <- spec_from_vegalite(vl)
  x <- Filter(function(s) identical(s@aesthetic, "x"), back@scales)[[1]]
  expect_identical(x@domain, as.Date(c("2019-12-15", NA)))
  expect_identical(
    spec_to_vegalite(back)$encoding$x$scale,
    vl$encoding$x$scale
  )
  # a date-time keeps its clock time, to the millisecond
  at <- as.POSIXct(c(NA, "2020-01-01 12:00:00.250"), tz = "UTC")
  times <- vplot(data.frame(t = at[2] - 3600 * 1:3, y = 1:3)) |>
    mark_point(x = t, y = y) |>
    scale_x_datetime(limits = at)
  vl <- spec_to_vegalite(times)
  expect_identical(
    vl$encoding$x$scale,
    list(
      domainMax = list(
        year = 2020L,
        month = 1L,
        date = 1L,
        hours = 12L,
        minutes = 0L,
        seconds = 0,
        milliseconds = 250,
        utc = TRUE
      ),
      type = "utc"
    )
  )
  x <- spec_from_vegalite(vl)@scales[[1]]
  expect_equal(as.numeric(x@domain), as.numeric(at))
  # the schema takes the ends
  validate <- vegalite_validator()
  expect_true(suppressWarnings(validate(spec_to_vegalite(p, json = TRUE))))
  expect_true(suppressWarnings(validate(spec_to_vegalite(times, json = TRUE))))
})

test_that("a time of day exports as a temporal field labelled with its clock time", {
  skip_if_not_installed("hms")
  d <- data.frame(
    t = hms::hms(hours = c(1, 5, NA), minutes = c(0, 30, 0)),
    b = c(2, 5, 3)
  )
  p <- vplot(d) |>
    mark_point(x = t, y = b) |>
    scale_x_time(limits = hms::hms(hours = c(0, 12)))
  vl <- spec_to_vegalite(p)
  # a date-time on 1 January 1970 UTC, read in UTC and labelled HH:MM:SS
  expect_identical(vl$data$values[[2]]$t, "1970-01-01T05:30:00.000Z")
  expect_true(is.na(vl$data$values[[3]]$t))
  x <- vl$encoding$x
  expect_identical(x$type, "temporal")
  expect_identical(x$scale$type, "utc")
  expect_identical(x$axis$format, "%H:%M:%S")
  expect_identical(
    unlist(x$scale$domain),
    c("1970-01-01T00:00:00.000Z", "1970-01-01T12:00:00.000Z")
  )
  # Vega-Lite takes no `zero` on a utc scale
  plain <- spec_to_vegalite(vplot(d) |> mark_point(x = t, y = b))
  expect_null(plain$encoding$x$scale$zero)
  # the import reads it back as times of day on a time scale
  back <- spec_from_vegalite(vl)
  expect_identical(back@data$t, d$t)
  expect_identical(back@scales[[1]]@type, "time")
  expect_identical(back@scales[[1]]@domain, hms::hms(hours = c(0, 12)))
  expect_identical(spec_to_vegalite(back), vl)
  expect_identical(spec_to_vegalite(spec_from_vegalite(plain)), plain)
  # breaks and limits up to 24:00:00 read back as times of day, labelled as
  # the plot labels them
  day <- vplot(d) |>
    mark_point(x = t, y = b) |>
    scale_x_time(
      limits = hms::hms(hours = c(0, 24)),
      breaks = hms::hms(hours = c(0, 6, 12, 24))
    )
  back <- spec_from_vegalite(spec_to_vegalite(day))
  expect_identical(back@scales[[1]]@breaks, hms::hms(hours = c(0, 6, 12, 24)))
  expect_identical(
    .build_panels(back)$scales$x$labels,
    c("00:00:00", "06:00:00", "12:00:00", "24:00:00")
  )
  expect_identical(
    .build_panels(back)$scales$x$labels,
    .build_panels(day)$scales$x$labels
  )
  # a time past 24 hours reads back as a date-time, its scale not a time one
  late <- data.frame(t = hms::hms(hours = c(1, 30)), b = 1:2)
  back <- spec_from_vegalite(
    spec_to_vegalite(vplot(late) |> mark_point(x = t, y = b))
  )
  expect_s3_class(back@data$t, "POSIXct")
  expect_false(any(vapply(back@scales, function(s) s@type == "time", NA)))
  # a colour over times of day is continuous, a clock-time legend on a utc
  # scale
  cont <- spec_to_vegalite(vplot(d) |> mark_point(x = b, y = b, color = t))
  expect_identical(cont$encoding$color$type, "temporal")
  expect_identical(cont$encoding$color$scale$type, "utc")
  expect_identical(cont$encoding$color$legend, list(format = "%H:%M:%S"))
  expect_identical(cont$data$values[[2]]$t, "1970-01-01T05:30:00.000Z")
  # a discrete one reads them as hms prints them
  disc <- suppressWarnings(spec_to_vegalite(
    vplot(d) |>
      mark_point(x = b, y = b, color = t) |>
      scale_color_discrete()
  ))
  expect_identical(disc$data$values[[2]]$t, "05:30:00")
  expect_identical(disc$encoding$color$type, "nominal")
  # the schema takes the temporal domain
  validate <- vegalite_validator()
  expect_true(validate(spec_to_vegalite(p, json = TRUE)))
})

test_that("a time-of-day axis exports the ticks vellumplot draws", {
  skip_if_not_installed("hms")
  d <- data.frame(t = hms::hms(hours = c(1, 8, 15, 22)), b = 1:4)
  p <- vplot(d) |>
    mark_point(x = t, y = b) |>
    scale_x_time(date_breaks = "6 hours")
  axis <- spec_to_vegalite(p)$encoding$x$axis
  # the ticks as DateTime objects on 1 January 1970 UTC, as the values are
  # written, where Vega-Lite would pick its own
  expect_identical(
    axis$values[[1]],
    list(
      year = 1970L,
      month = 1L,
      date = 1L,
      hours = 0L,
      minutes = 0L,
      seconds = 0,
      milliseconds = 0,
      utc = TRUE
    )
  )
  # 00:00 to 18:00, the first in the padding before the data, as ggplot2's
  expect_length(axis$values, 4L)
  expect_identical(axis$format, "%H:%M:%S")
  # the default breaks too
  plain <- spec_to_vegalite(vplot(d) |> mark_point(x = t, y = b))
  expect_length(
    plain$encoding$x$axis$values,
    length(.build_panels(vplot(d) |> mark_point(x = t, y = b))$scales$x$breaks)
  )
  # the import reads them back as breaks and labels, so they draw the same
  back <- spec_from_vegalite(spec_to_vegalite(p))
  drawn <- function(p) .build_panels(p)$scales$x[c("breaks", "labels")]
  expect_identical(drawn(back), drawn(p))
  expect_identical(spec_to_vegalite(back), spec_to_vegalite(p))
  # panels that train their own scale keep Vega-Lite's ticks
  free <- spec_to_vegalite(
    vplot(transform(d, g = c("u", "u", "v", "v"))) |>
      mark_point(x = t, y = b) |>
      facet_wrap(~g, scales = "free_x")
  )
  expect_null(free$spec$encoding$x$axis$values)
})

test_that("field names with dots or brackets are escaped for Vega-Lite", {
  # Vega-Lite reads `Sepal.Length` as the property `Length` of `Sepal` and
  # draws no point; `Sepal\\.Length` is the column. The title is the name
  # as it is, where Vega-Lite would print the escapes.
  p <- vplot(iris) |>
    mark_point(x = Sepal.Length, y = Petal.Width, color = Species)
  vl <- spec_to_vegalite(p)
  expect_identical(vl$encoding$x$field, "Sepal\\.Length")
  expect_identical(vl$encoding$x$title, "Sepal.Length")
  expect_identical(vl$encoding$y$field, "Petal\\.Width")
  expect_identical(vl$encoding$y$title, "Petal.Width")
  # a plain name keeps Vega-Lite's own title
  expect_identical(vl$encoding$color$field, "Species")
  expect_null(vl$encoding$color$title)
  # the inline rows keep the column names as they are
  expect_true("Sepal.Length" %in% names(vl$data$values[[1]]))
  # a scale's name stays the title
  named <- spec_to_vegalite(p |> scale_x_continuous(name = "Sepal length"))
  expect_identical(named$encoding$x$title, "Sepal length")
  # brackets too, and an expression names the column as it is
  d <- data.frame(`a[1]` = 1:3, `b.c` = c(2, NA, 4), check.names = FALSE)
  q <- vplot(d) |> mark_point(x = `a[1]`, y = `a[1]`, color = b.c)
  vl <- spec_to_vegalite(q)
  expect_identical(vl$encoding$x$field, "a\\[1\\]")
  expect_identical(vl$encoding$x$title, "a[1]")
  expect_identical(vl$encoding$color$condition$test, "!isValid(datum['b.c'])")
  # the import reads the names back, without the titles
  for (r in list(p, q)) {
    vl <- spec_to_vegalite(r)
    back <- spec_from_vegalite(vl)
    expect_identical(spec_to_vegalite(back), vl)
  }
  back <- spec_from_vegalite(spec_to_vegalite(p))
  expect_identical(
    rlang::as_label(back@layers[[1]]@encoding$x@expr),
    "Sepal.Length"
  )
  expect_false(any(vapply(back@scales, function(s) !is.null(s@name), NA)))
})

test_that("a dotted discrete field keeps its level order in Vega-Lite", {
  d <- data.frame(
    g.x = factor(c("p", "q", "p", NA), levels = c("q", "p")),
    y = c(1, 2, 3, 4),
    h = 1:4
  )
  # Vega-Lite's sort array breaks on an escaped field, so the levels are
  # the scale's domain, the missing values last, and the colours follow
  enc <- spec_to_vegalite(
    vplot(d) |> mark_point(x = g.x, y = y, color = g.x)
  )$encoding
  expect_null(enc$x$sort)
  expect_identical(enc$x$scale$domain, c("q", "p", NA))
  expect_identical(enc$color$scale$domain, c("q", "p", NA))
  tr <- train_scales(vplot(d) |> mark_point(x = g.x, y = y, color = g.x))
  expect_identical(
    unlist(enc$color$scale$range)[1:2],
    .vl_css_colours(tr$color$colors)
  )
  # a facet on it facets on a plain copy of the column, which sorts, titled
  # with the column's name; the import facets on the column again
  f <- vplot(d) |> mark_point(x = h, y = y) |> facet_wrap(~g.x)
  vl <- spec_to_vegalite(f)
  expect_identical(
    vl$transform,
    list(list(calculate = "datum['g.x']", as = "vellumplot_facet_1"))
  )
  expect_identical(vl$facet$field, "vellumplot_facet_1")
  expect_identical(vl$facet$title, "g.x")
  expect_identical(vl$facet$sort, c("q", "p"))
  back <- spec_from_vegalite(vl)
  expect_identical(levels(back@data$g.x), c("q", "p"))
  expect_identical(spec_to_vegalite(back), vl)
})

test_that("a datum channel on a mark imports as a constant on its scale", {
  vl <- list(
    data = list(values = list(list(a = 1, lab = "u"), list(a = 2, lab = "v"))),
    mark = "text",
    encoding = list(
      x = list(field = "a", type = "quantitative"),
      y = list(datum = 3),
      text = list(field = "lab", type = "nominal")
    )
  )
  p <- expect_no_warning(spec_from_vegalite(vl))
  expect_identical(rlang::quo_get_expr(p@layers[[1]]@encoding$y@expr), 3)
  expect_identical(.resolve_layers(p)[[1]]$values$y, 3)
  expect_no_error(vellum::as_vellum_scene(p))
  # it exports as the datum it was
  out <- expect_no_warning(spec_to_vegalite(p))
  # an axis set only by the datum starts where vellumplot's does, not at 0
  expect_identical(
    out$encoding$y,
    list(datum = 3, type = "quantitative", scale = list(zero = FALSE))
  )
  # a date is a date on a date scale, text a level on a discrete one
  vl$encoding$y <- list(datum = list(year = 2020, month = 1, date = 5))
  vl$encoding$x <- list(datum = "b")
  p <- expect_no_warning(spec_from_vegalite(vl))
  rl <- .resolve_layers(p)[[1]]
  expect_s3_class(rl$values$y, "Date")
  expect_identical(rl$values$x, "b")
  out <- expect_no_warning(spec_to_vegalite(p))
  expect_identical(out$encoding$x, list(datum = "b", type = "nominal"))
  expect_identical(
    out$encoding$y$datum[c("year", "month", "date")],
    list(
      year = 2020L,
      month = 1L,
      date = 5L
    )
  )
  # a text datum is the constant label
  vl$encoding$text <- list(datum = "hi")
  p <- expect_no_warning(spec_from_vegalite(vl))
  expect_identical(p@layers[[1]]@params$label, "hi")
  # a date-time datum is reported
  vl$encoding$y <- list(datum = "2020-01-05T10:00:00")
  expect_warning(spec_from_vegalite(vl), "datum of channel 'y'")
})

test_that("a constant on a discrete axis exports as a datum of the scale's type", {
  d <- data.frame(a = 1:2, g = c("p", "q"), lab = c("u", "v"))
  p <- vplot(d) |>
    mark_point(x = g, y = a) |>
    mark_text(x = 1, y = a, label = lab)
  vl <- spec_to_vegalite(p)
  # a number is a band position: band 1 is the level "p", as vellumplot
  # draws it
  expect_identical(
    vl$layer[[2]]$encoding$x,
    list(datum = "p", type = "nominal")
  )
})

test_that("a number on a discrete axis adds its band where Vega-Lite places it", {
  view <- function(layers) {
    list(
      data = list(
        values = list(
          list(a = 1, g = "p", lab = "u"),
          list(a = 2, g = "q", lab = "v")
        )
      ),
      layer = layers
    )
  }
  points <- list(
    mark = "point",
    encoding = list(
      x = list(field = "g", type = "nominal"),
      y = list(field = "a", type = "quantitative")
    )
  )
  text <- list(
    mark = "text",
    encoding = list(
      x = list(datum = 1, type = "nominal"),
      y = list(field = "a", type = "quantitative"),
      text = list(field = "lab")
    )
  )
  levels_of <- function(vl) {
    p <- expect_no_warning(spec_from_vegalite(vl))
    .build_panels(p)$scales$x$levels
  }
  # Vega-Lite sorts no number among text: after the bands of the layer above
  expect_identical(levels_of(view(list(points, text))), c("p", "q", "1"))
  # and before those of a layer below
  expect_identical(levels_of(view(list(text, points))), c("1", "p", "q"))
  # a field of numbers as text sorts with it
  vl <- view(list(points, text))
  vl$data$values[[1]]$g <- "5"
  vl$data$values[[2]]$g <- "0"
  expect_identical(levels_of(vl), c("0", "1", "5"))
})

test_that("a number on a discrete y adds its band where Vega-Lite places it", {
  view <- function(layers, g = c("p", "q")) {
    list(
      data = list(
        values = list(
          list(a = 1, g = g[1], lab = "u"),
          list(a = 2, g = g[2], lab = "v")
        )
      ),
      layer = layers
    )
  }
  points <- list(
    mark = "point",
    encoding = list(
      y = list(field = "g", type = "nominal"),
      x = list(field = "a", type = "quantitative")
    )
  )
  text <- list(
    mark = "text",
    encoding = list(
      y = list(datum = 1, type = "nominal"),
      x = list(field = "a", type = "quantitative"),
      text = list(field = "lab")
    )
  )
  # vellumplot's levels run up from the bottom; Vega-Lite's domain down from
  # the top
  top_down <- function(vl) {
    p <- expect_no_warning(spec_from_vegalite(vl))
    rev(.build_panels(p)$scales$y$levels)
  }
  # after the layer above: last, at the bottom (Vega-Lite: p, q, 1)
  expect_identical(top_down(view(list(points, text))), c("p", "q", "1"))
  # before the layer below: first, on top (Vega-Lite: 1, p, q)
  expect_identical(top_down(view(list(text, points))), c("1", "p", "q"))
  # among numbers written as text (Vega-Lite: 0, 1, 5)
  expect_identical(
    top_down(view(list(points, text), g = c("5", "0"))),
    c("0", "1", "5")
  )
})

test_that("a datum channel exports to a valid Vega-Lite spec", {
  validate <- vegalite_validator()
  d <- data.frame(a = 1:2, lab = c("u", "v"))
  p <- vplot(d) |> mark_text(x = a, y = 3, label = lab)
  expect_true(validate(spec_to_vegalite(p, json = TRUE)))
  p <- vplot(d) |> mark_point(x = "b", y = as.Date("2020-01-05"))
  expect_true(validate(spec_to_vegalite(p, json = TRUE)))
})

test_that("an expression channel exports as a data column of its values", {
  d <- data.frame(
    dt = as.Date("2020-01-01") + 0:5,
    y = c(-1.5, 2, -0.5, 3, -2.5, 1),
    g = c("a", "b", "a", "b", "a", "b")
  )
  p <- vplot(d) |> mark_area(x = dt, y = abs(y))
  # named in a message of its own, not among the dropped features
  expect_no_warning(
    expect_message(
      vl <- spec_to_vegalite(p),
      "expression\\s+channel\\s+as\\s+a\\s+data\\s+column.*abs\\(y\\)",
      class = "vellumplot_vl_as_values"
    )
  )
  expect_identical(vl$encoding$y$field, "abs(y)")
  expect_identical(
    vapply(vl$data$values, function(r) r[["abs(y)"]], numeric(1)),
    abs(d$y)
  )
  # the export reads back and draws as the plot does
  back <- suppressMessages(spec_from_vegalite(spec_to_vegalite(p, json = TRUE)))
  expect_identical(plot_svg(back), plot_svg(p))
})

test_that("an expression channel on a layer's own data goes in that layer's data", {
  d <- data.frame(x = 1:4, y = c(2, 4, 3, 5))
  d2 <- data.frame(x = 1:3, y = c(1, 2, 3))
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    mark_line(data = d2, x = x, y = y * 2)
  vl <- suppressMessages(spec_to_vegalite(p))
  expect_identical(vl$layer[[2]]$encoding$y$field, "y * 2")
  expect_identical(
    vapply(vl$layer[[2]]$data$values, function(r) r[["y * 2"]], numeric(1)),
    d2$y * 2
  )
  expect_false("y * 2" %in% names(vl$data$values[[1]]))
})

test_that("an expression channel whose name needs escaping exports escaped", {
  d <- data.frame(x = 1:3, y = c(2, 4, 3))
  vl <- suppressMessages(spec_to_vegalite(
    vplot(d) |> mark_point(x = x * 2.5, y = y)
  ))
  expect_identical(vl$encoding$x$field, "x * 2\\.5")
  expect_identical(
    vapply(vl$data$values, function(r) r[["x * 2.5"]], numeric(1)),
    d$x * 2.5
  )
})

test_that("a constant channel and an after_stat() channel are not written as columns", {
  d <- data.frame(x = c(1, 2, 2, 3, 3, 3))
  vl <- suppressWarnings(spec_to_vegalite(
    vplot(d) |> mark_point(x = x, y = 3)
  ))
  expect_identical(vl$encoding$y$datum, 3)
  expect_named(vl$data$values[[1]], "x")
  vl <- suppressWarnings(spec_to_vegalite(
    vplot(d) |> mark_histogram(x = x, y = after_stat(count), bins = 3)
  ))
  expect_named(vl$data$values[[1]], "x")
})

test_that("a binned expression channel bins its values", {
  d <- data.frame(x = c(1, 2, 4, 8, 16, 32))
  vl <- suppressMessages(spec_to_vegalite(
    vplot(d) |> mark_histogram(x = log2(x), bins = 3)
  ))
  expect_identical(vl$encoding$x$field, "log2(x)")
  expect_false(is.null(vl$encoding$x$bin))
  expect_identical(
    vapply(vl$data$values, function(r) r[["log2(x)"]], numeric(1)),
    log2(d$x)
  )
})
