# spec_to_vegalite() / spec_from_vegalite(): Vega-Lite points: shapes, bordered points and sizes.

test_that("a named shape palette exports only the levels it gives a shape", {
  d <- data.frame(x = 1:4, y = 1:4, g = c("a", "b", "c", NA))
  p <- vplot(d) |>
    mark_point(x = x, y = y, shape = g) |>
    scale_shape_manual(values = c(b = 2, a = 1))
  sc <- suppressWarnings(spec_to_vegalite(p))$encoding$shape$scale
  # (and a null level for the missing value)
  expect_identical(sc$domain, c("b", "a", NA))
  expect_length(unlist(sc$range), 3L)
  expect_false(any(grepl("grey|#", unlist(sc$range))))
})

test_that("point shapes export as shapes Vega can draw", {
  vega <- c(
    "circle",
    "square",
    "cross",
    "diamond",
    "triangle-up",
    "triangle-down",
    "triangle-right",
    "triangle-left",
    "stroke",
    "arrow",
    "wedge",
    "triangle"
  )
  drawable <- function(x) x %in% vega | grepl("^M", x)
  d <- data.frame(x = 1:3, y = 1:3, g = c("a", "b", "c"))
  # a solid point is filled, as vellumplot draws it; Vega-Lite's point
  # mark is hollow unless told otherwise
  vl <- spec_to_vegalite(vplot(d) |> mark_point(x = x, y = y))
  expect_true(vl$mark$filled)
  # an open shape is the hollow mark with its marker, by name or pch code
  for (open in list("circle open", 1)) {
    vl <- spec_to_vegalite(vplot(d) |> mark_point(x = x, y = y, shape = open))
    expect_false(vl$mark$filled)
    expect_identical(vl$encoding$shape$value, "circle")
  }
  vl <- spec_to_vegalite(
    vplot(d) |> mark_point(x = x, y = y, shape = "triangle_down open")
  )
  expect_identical(vl$encoding$shape$value, "triangle-down")
  # open and solid shapes in one scale: the mark stays filled and the open
  # ones are outlines drawn as paths
  p <- vplot(d) |>
    mark_point(x = x, y = y, shape = g) |>
    scale_shape_manual(values = c("circle open", "square", "triangle open"))
  vl <- spec_to_vegalite(p)
  rng <- unlist(vl$encoding$shape$scale$range)
  expect_true(vl$mark$filled)
  expect_true(all(drawable(rng)))
  expect_identical(rng[2], "square")
  expect_match(rng[c(1, 3)], "^M.*Z.*M.*Z$")
  # every built-in marker has a Vega shape
  shapes <- unique(.SHAPE_VALID)
  dd <- data.frame(x = seq_along(shapes), y = 1, g = shapes)
  vl <- spec_to_vegalite(
    vplot(dd) |>
      mark_point(x = x, y = y, shape = g) |>
      scale_shape_manual(values = stats::setNames(shapes, shapes))
  )
  expect_true(all(drawable(unlist(vl$encoding$shape$scale$range))))
  # the default shapes are written in vellumplot's order, keeping the sort
  d$g <- factor(d$g, levels = c("c", "b", "a"))
  enc <- spec_to_vegalite(
    vplot(d) |> mark_point(x = x, y = y, shape = g)
  )$encoding$shape
  expect_identical(unlist(enc$scale$domain), c("c", "b", "a"))
  expect_identical(
    unlist(enc$scale$range),
    c("circle", "square", "triangle-up")
  )
  expect_identical(enc$sort, c("c", "b", "a"))
  # the open line and star markers among filled ones are outlines too
  p <- vplot(data.frame(x = 1:4, y = 1, g = c("a", "b", "c", "d"))) |>
    mark_point(x = x, y = y, shape = g) |>
    scale_shape_manual(
      values = c("star open", "plus open", "cross open", "circle")
    )
  rng <- unlist(spec_to_vegalite(p)$encoding$shape$scale$range)
  expect_true(all(grepl("^M", rng[1:3])))
  expect_false(any(rng[1:3] %in% unname(.VL_SHAPE)))
  expect_match(rng[1], "Z.*M.*Z$")
  # a logical writes its domain as booleans, which match its values
  b <- data.frame(x = 1:4, y = 1:4, b = c(TRUE, FALSE, TRUE, FALSE))
  sc <- spec_to_vegalite(
    vplot(b) |> mark_point(x = x, y = y, shape = b)
  )$encoding$shape$scale
  expect_identical(sc$domain, c(FALSE, TRUE))
  sc <- spec_to_vegalite(
    vplot(b) |>
      mark_point(x = x, y = y, shape = b) |>
      scale_shape_manual(values = c("triangle", "square"))
  )$encoding$shape$scale
  expect_identical(sc$domain, c(FALSE, TRUE))
  expect_identical(unlist(sc$range), c("triangle-up", "square"))
  # a missing value is a null level keyed "NA": an empty path, as
  # vellumplot draws no such point, or the scale's na.value
  b$b[2] <- NA
  enc <- suppressWarnings(spec_to_vegalite(
    vplot(b) |> mark_point(x = x, y = y, shape = b)
  ))$encoding$shape
  expect_identical(enc$scale$domain, c(FALSE, TRUE, NA))
  expect_identical(unlist(enc$scale$range)[3], "M0,0Z")
  expect_match(enc$legend$labelExpr, "'NA'")
  enc <- spec_to_vegalite(
    vplot(b) |>
      mark_point(x = x, y = y, shape = b) |>
      scale_shape(na.value = "square")
  )$encoding$shape
  expect_identical(unlist(enc$scale$range)[3], "square")
})

test_that("a bordered point exports its fill and outline as fill and stroke", {
  d <- data.frame(x = 1:3, y = 1:3, f = c("a", "b", "c"))
  p <- vplot(d) |> mark_point(x = x, y = y, fill = f, shape = 21, color = "red")
  vl <- spec_to_vegalite(p)
  expect_identical(vl$encoding$fill$field, "f")
  expect_identical(vl$encoding$stroke, list(value = "#FF0000"))
  expect_null(vl$encoding$color)
  expect_true(vl$mark$filled)
  # the outline is black, and the inside empty, unless given
  plain <- spec_to_vegalite(
    vplot(d) |> mark_point(x = x, y = y, shape = 22)
  )$encoding
  expect_identical(plain$stroke, list(value = "black"))
  expect_identical(plain$fill, list(value = "transparent"))
  # a shape scale of bordered shapes, with a mapped outline
  mapped <- spec_to_vegalite(
    vplot(d) |>
      mark_point(x = x, y = y, shape = f, color = f, fill = "white") |>
      scale_shape_manual(values = c(21, 22, 24))
  )$encoding
  expect_identical(mapped$stroke$field, "f")
  expect_identical(mapped$fill, list(value = "#FFFFFF"))
  # a solid point keeps the colour channel
  solid <- spec_to_vegalite(vplot(d) |> mark_point(x = x, y = y, fill = f))
  expect_identical(solid$encoding$color$field, "f")
  # on import, fill and stroke read back as a bordered point
  back <- spec_from_vegalite(vl)
  expect_identical(back@layers[[1]]@params$shape, "circle filled")
  expect_identical(back@layers[[1]]@params$color, "#FF0000")
  expect_identical(spec_to_vegalite(back), vl)
})

test_that("point sizes export as the areas vellumplot draws", {
  d <- data.frame(x = 1:3, y = 1:3, v = c(1, 2, 3), g = c("a", "b", "c"))
  # Vega's size is the area of the symbol's bounding box in px^2: a circle
  # of radius 6 mm (22.68 px at 96 px to the inch) has size 45.35^2
  area <- function(r_mm) (2 * r_mm * 96 / 25.4)^2
  const <- spec_to_vegalite(vplot(d) |> mark_point(x = x, y = y, size = 6))
  expect_equal(const$encoding$size$value, area(6))
  # pch 20 is drawn at 2/3 the size of pch 19
  small <- spec_to_vegalite(
    vplot(d) |> mark_point(x = x, y = y, size = 6, shape = 20)
  )
  expect_equal(small$encoding$size$value, area(4))
  # a mapped size writes the radii its scale draws, as areas
  p <- vplot(d) |> mark_point(x = x, y = y, size = v)
  sc <- spec_to_vegalite(p)$encoding$size$scale
  r <- train_scales(p)$size$map(sc$domain)
  expect_equal(range(sc$domain), c(1, 3))
  expect_equal(sc$range, area(r))
  manual <- vplot(d) |>
    mark_point(x = x, y = y, size = g) |>
    scale_size_manual(values = c(1, 2, 3))
  sc <- spec_to_vegalite(manual)$encoding$size$scale
  expect_identical(sc$domain, c("a", "b", "c"))
  expect_equal(sc$range, area(1:3))
  # the sizes read back in mm
  for (q in list(
    vplot(d) |> mark_point(x = x, y = y, size = 6),
    p,
    manual
  )) {
    vl <- spec_to_vegalite(q)
    expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
  }
  expect_equal(
    spec_from_vegalite(const)@layers[[1]]@params$size,
    6
  )
  # a bordered square or triangle, drawn at R's size for it, reads back at
  # the size given, and exports the same area again
  for (pch in c(22, 24)) {
    bordered <- vplot(d) |>
      mark_point(x = x, y = y, size = 4, shape = pch, fill = "red")
    vl <- spec_to_vegalite(bordered)
    back <- spec_from_vegalite(vl)
    expect_equal(back@layers[[1]]@params$size, 4, info = pch)
    expect_equal(
      spec_to_vegalite(back)$encoding$size$value,
      vl$encoding$size$value,
      info = pch
    )
  }
  back <- spec_from_vegalite(spec_to_vegalite(p))
  expect_equal(back@scales[[3]]@range, c(1, 6))
  expect_identical(back@scales[[3]]@type, "continuous")
})

test_that("a date or time size scale exports its domain in epoch milliseconds", {
  d <- data.frame(
    x = 1:3,
    y = 1:3,
    day = as.Date("2020-01-01") + c(0, 10, 20),
    at = as.POSIXct("2020-01-01", tz = "UTC") + 3600 * c(0, 5, 10),
    tod = .new_hms(3600 * c(0, 5, 10))
  )
  ends <- list(
    day = c(1577836800000, 1579564800000),
    at = c(1577836800000, 1577872800000),
    tod = c(0, 36000000)
  )
  for (v in names(ends)) {
    p <- vplot(d) |> mark_point(x = x, y = y, size = !!rlang::sym(v))
    vl <- spec_to_vegalite(p)
    dom <- vl$encoding$size$scale$domain
    expect_identical(vl$encoding$size$type, "temporal", info = v)
    expect_length(dom, 9L)
    expect_equal(dom[c(1, 9)], ends[[v]], info = v)
    # it reads back as the scale it came from, drawing the same sizes
    back <- spec_from_vegalite(vl)
    sc <- Filter(function(s) identical(s@aesthetic, "size"), back@scales)[[1]]
    expect_s3_class(back@data[[v]], class(d[[v]])[1])
    expect_identical(
      sc@type,
      c(day = "date", at = "datetime", tod = "time")[[v]],
      info = v
    )
    expect_equal(
      train_scales(back)$size$map(d[[v]]),
      train_scales(p)$size$map(d[[v]]),
      info = v
    )
    expect_identical(spec_to_vegalite(back), vl, info = v)
  }
})

test_that("a date or time size legend exports the keys and labels vellumplot draws", {
  d <- data.frame(
    x = 1:6,
    y = 1:6,
    day = as.Date("2020-01-01") + 8 * (0:5),
    at = as.POSIXct("2020-01-01", tz = "UTC") + 3600 * (0:5),
    tod = .new_hms(3600 * (0:5))
  )
  keys <- list(
    day = list(year = 2020L, month = 1L, date = 6L, utc = TRUE),
    at = list(
      year = 2020L,
      month = 1L,
      date = 1L,
      hours = 0L,
      minutes = 0L,
      seconds = 0,
      milliseconds = 0,
      utc = TRUE
    ),
    tod = list(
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
  for (v in names(keys)) {
    p <- vplot(d) |> mark_point(x = x, y = y, size = !!rlang::sym(v))
    drawn <- train_scales(p)$size[c("legend_breaks", "legend_labels")]
    size <- spec_to_vegalite(p)$encoding$size
    # Vega-Lite would pick its own keys and label them "%b %d, %Y" (three
    # keys reading "Jan 01, 2020" for hourly data): the legend lists
    # vellumplot's keys, in UTC, with the format of its labels
    expect_identical(size$scale$type, "utc", info = v)
    expect_length(size$legend$values, length(drawn$legend_breaks))
    expect_identical(size$legend$values[[1]], keys[[v]], info = v)
    expect_identical(
      size$legend$format,
      c(day = "%b %d", at = "%H:%M", tod = "%H:%M:%S")[[v]],
      info = v
    )
    # it reads back as the breaks it came from, drawing the same legend
    vl <- spec_to_vegalite(p)
    back <- spec_from_vegalite(vl)
    expect_identical(
      train_scales(back)$size[c("legend_breaks", "legend_labels")],
      drawn,
      info = v
    )
    expect_identical(spec_to_vegalite(back), vl, info = v)
  }
  # a hidden legend stays hidden
  hidden <- vplot(d) |>
    mark_point(x = x, y = y, size = at) |>
    scale_size(breaks = NULL)
  expect_null(spec_to_vegalite(hidden)$encoding$size$legend)
})

test_that("a scale_radius() reads back from Vega-Lite as a radius scale", {
  d <- data.frame(x = 1:3, y = 1:3, v = c(1, 2, 3))
  p <- vplot(d) |>
    mark_point(x = x, y = y, size = v) |>
    scale_radius(range = c(1, 4))
  back <- spec_from_vegalite(spec_to_vegalite(p))
  sc <- Filter(function(s) identical(s@aesthetic, "size"), back@scales)[[1]]
  expect_identical(sc@type, "radius")
  expect_equal(sc@range, c(1, 4))
  expect_equal(
    train_scales(back)$size$map(d$v),
    train_scales(p)$size$map(d$v)
  )
})

test_that("a Vega-Lite size scale imports its stops and draws Vega-Lite's sizes", {
  d <- data.frame(x = 1:5, y = 1:5, v = c(0, 1.3, 2.6, 7.1, 10))
  # stops on vellumplot's own curves read back as those scales, drawing the
  # sizes of the plot they came from
  for (p in list(
    vplot(d) |> mark_point(x = x, y = y, size = v),
    vplot(d) |>
      mark_point(x = x, y = y, size = v) |>
      scale_size(range = c(2, 9), limits = c(-5, 20)),
    vplot(d) |> mark_point(x = x, y = y, size = v) |> scale_radius()
  )) {
    back <- spec_from_vegalite(spec_to_vegalite(p))
    size <- Filter(function(s) identical(s@aesthetic, "size"), back@scales)[[1]]
    expect_null(size@palette)
    expect_equal(
      train_scales(back)$size$map(d$v),
      train_scales(p)$size$map(d$v)
    )
  }
  # other evenly spaced stops, here linear in area, are kept: the imported
  # scale interpolates the area between them, as Vega-Lite does
  vl <- spec_to_vegalite(vplot(d) |> mark_point(x = x, y = y, size = v))
  sc <- vl$encoding$size$scale
  sc$range <- seq(sc$range[1], sc$range[9], length.out = 9)
  vl$encoding$size$scale <- sc
  back <- spec_from_vegalite(vl)
  size <- Filter(function(s) identical(s@aesthetic, "size"), back@scales)[[1]]
  expect_length(size@palette, 9L)
  expect_equal(size@domain, c(0, 10))
  vega <- .vl_point_radius(stats::approx(sc$domain, sc$range, d$v)$y)
  expect_equal(train_scales(back)$size$map(d$v), vega)
  # which exports the same stops, and keeps them through spec JSON
  expect_equal(spec_to_vegalite(back), vl)
  json <- spec_from_json(spec_to_json(back))
  expect_identical(
    train_scales(json)$size$map(d$v),
    train_scales(back)$size$map(d$v)
  )
  # stops that are not evenly spaced keep the domain's ends only
  vl$encoding$size$scale$domain[2] <- 0.5
  sz <- spec_from_vegalite(vl)@scales
  size <- Filter(function(s) identical(s@aesthetic, "size"), sz)[[1]]
  expect_null(size@palette)
  expect_equal(size@domain, c(0, 10))
})

test_that("a discrete size draws each level and missing values as vellumplot does", {
  d <- data.frame(x = 1:4, y = 1:4, s = c("p", "q", "r", NA))
  p <- vplot(d) |> mark_point(x = x, y = y, size = s)
  sz <- suppressWarnings(spec_to_vegalite(p))$encoding$size
  # an ordinal scale gives each level its area; Vega-Lite's default point
  # scale would spread them evenly between the ends
  expect_identical(sz$scale$type, "ordinal")
  tr <- suppressWarnings(.build_panels(p))$scales$size
  expect_equal(
    sz$scale$range,
    c(.vl_point_area(tr$map(c("p", "q", "r"))), 0)
  )
  # missing values are a null level at no size, as vellumplot draws no
  # such point, keyed "NA"
  expect_identical(sz$scale$domain, c("p", "q", "r", NA))
  expect_identical(sz$legend$labelExpr, .VL_NA_LABEL)
  # a na.value draws them at its size, and reads back as the na.value
  na4 <- p |> scale_size_discrete(na.value = 4)
  sz <- suppressWarnings(spec_to_vegalite(na4))$encoding$size
  expect_equal(sz$scale$range[4], .vl_point_area(4))
  back <- suppressWarnings(spec_from_vegalite(spec_to_vegalite(na4)))
  sc <- back@scales[[length(back@scales)]]
  expect_equal(sc@na_value, 4)
  expect_identical(sc@domain, c("p", "q", "r", NA))
  expect_equal(
    suppressWarnings(.build_panels(back))$scales$size$map(c("q", NA)),
    suppressWarnings(.build_panels(na4))$scales$size$map(c("q", NA))
  )
  # no na.value reads back as none
  back <- suppressWarnings(spec_from_vegalite(spec_to_vegalite(p)))
  expect_identical(back@scales[[length(back@scales)]]@na_value, NA_real_)
})

test_that("a bordered point draws a missing continuous fill in na.value", {
  d <- data.frame(
    x = 1:4,
    y = 1:4,
    v = c(1, NA, 3, 4),
    g = c("a", "a", "b", "b")
  )
  p <- vplot(d) |>
    mark_point(x = x, y = y, fill = v, shape = 21, color = "black")
  vl <- spec_to_vegalite(p)
  # the fill channel carries the condition; Vega draws the row in grey50
  expect_identical(vl$mark$invalid, "show")
  expect_identical(
    vl$encoding$fill$condition,
    list(test = "!isValid(datum['v'])", value = "#7F7F7F")
  )
  expect_identical(vl$encoding$stroke, list(value = "#000000"))
  # a mapped outline with missing values likewise, on the stroke
  out <- vplot(d) |>
    mark_point(x = x, y = y, color = v, shape = 21, fill = "white") |>
    scale_color_continuous(na.value = "red")
  expect_identical(
    spec_to_vegalite(out)$encoding$stroke$condition$value,
    "#FF0000"
  )
  # independent colour scales resolve on the channels the points use
  q <- vplot(d) |>
    mark_point(x = x, y = y, fill = v, color = g, shape = 21) |>
    facet_wrap(~g) |>
    resolve_scale(fill = "independent", color = "independent")
  res <- spec_to_vegalite(q)$resolve
  expect_identical(
    res$scale,
    list(fill = "independent", stroke = "independent")
  )
  expect_identical(
    spec_from_vegalite(spec_to_vegalite(q))@resolve[c("fill", "color")],
    list(fill = "independent", color = "independent")
  )
})

test_that("an integer constant exports as a plain number and round-trips", {
  d <- data.frame(x = 1:3, y = c(2, 5, 3))
  p <- vplot(d) |> mark_point(x = x, y = y, size = 2L)
  vl <- spec_to_vegalite(p)
  expect_identical(
    vl$encoding$size$value,
    spec_to_vegalite(
      vplot(d) |> mark_point(x = x, y = y, size = 2)
    )$encoding$size$value
  )
  validate <- vegalite_validator()
  expect_true(validate(spec_to_vegalite(p, json = TRUE)))
  q <- spec_from_vegalite(spec_to_vegalite(p, json = TRUE))
  expect_equal(q@layers[[1]]@params$size, 2)
})

test_that("a constant NA imports back as an NA constant", {
  d <- data.frame(x = 1:3, y = c(2, 5, 3))
  p <- vplot(d) |> mark_point(x = x, y = y, color = NA)
  q <- spec_from_vegalite(spec_to_vegalite(p, json = TRUE))
  expect_identical(q@layers[[1]]@params$color, NA)
  # also from the R list, where the value is NA rather than null
  q <- spec_from_vegalite(spec_to_vegalite(p))
  expect_identical(q@layers[[1]]@params$color, NA)
})

test_that("a dodge of points or text is an offset along the discrete axis", {
  d <- data.frame(
    g = rep(c("a", "b"), 3),
    h = rep(c("u", "v", "w"), each = 2),
    v = 1:6
  )
  dodged <- function(...) {
    vplot(d) |> mark_point(..., color = h, position = position_dodge(0.9))
  }
  vl <- expect_no_warning(spec_to_vegalite(dodged(x = g, y = v)))
  expect_identical(vl$encoding$xOffset, list(field = "h", type = "nominal"))
  # up a discrete y, the first group lowest
  vl <- suppressWarnings(spec_to_vegalite(dodged(x = v, y = g)))
  expect_identical(vl$encoding$yOffset$field, "h")
  expect_true(vl$encoding$yOffset$scale$reverse)
  # Vega-Lite offsets only on a discrete axis
  expect_warning(
    vl <- spec_to_vegalite(dodged(x = v, y = v)),
    "only on a discrete axis"
  )
  expect_null(vl$encoding$xOffset)
  # a point dodged with no width is not moved, so it gets no offset
  vl <- suppressWarnings(spec_to_vegalite(
    vplot(d) |> mark_point(x = g, y = v, color = h, position = "dodge")
  ))
  expect_null(vl$encoding$xOffset)
  vl <- suppressWarnings(spec_to_vegalite(
    vplot(d) |>
      mark_text(
        x = g,
        y = v,
        label = h,
        color = h,
        position = position_dodge(0.9)
      )
  ))
  expect_identical(vl$encoding$xOffset$field, "h")
})

test_that("a dodge offsets only by a discrete grouping channel, not the label", {
  mt <- transform(mtcars, cyl = factor(cyl), am = factor(am))
  # a continuous colour groups nothing: one mark per band, no offset
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(mt) |>
      mark_point(x = cyl, y = mpg, color = hp, position = position_dodge(0.9))
  ))
  expect_null(vl$encoding$xOffset)
  # a text mark's label does not group it
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(mt) |>
      mark_text(x = cyl, y = mpg, label = am, position = position_dodge(0.9))
  ))
  expect_null(vl$encoding$xOffset)
  # beside a continuous size, the discrete colour is the one offset, with
  # no note about a second field; the default width spans the band
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(mt) |>
      mark_point(
        x = cyl,
        y = mpg,
        color = am,
        size = hp,
        position = position_dodge(0.9)
      )
  ))
  expect_identical(vl$encoding$xOffset, list(field = "am", type = "nominal"))
})

test_that("an offset on a point reads back as a dodge across the band", {
  d <- data.frame(
    g = rep(c("a", "b"), 2),
    h = rep(c("u", "v"), each = 2),
    v = 1:4
  )
  vl <- suppressWarnings(spec_to_vegalite(
    vplot(d) |>
      mark_point(x = g, y = v, color = h, position = position_dodge(0.9))
  ))
  p <- expect_no_warning(spec_from_vegalite(vl, data = d))
  L <- p@layers[[1]]
  expect_identical(L@position, "dodge")
  expect_identical(L@stat_params$dodge_width, 0.9)
  validate <- vegalite_validator()
  expect_true(validate(suppressWarnings(spec_to_vegalite(
    vplot(d) |>
      mark_point(x = g, y = v, color = h, position = position_dodge(0.9)),
    json = TRUE
  ))))
})
