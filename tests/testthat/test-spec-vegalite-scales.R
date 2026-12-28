# spec_to_vegalite() / spec_from_vegalite(): Vega-Lite scales: titles, limits, breaks and colours.

test_that("a colour scale folds into the encoding (range + title)", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = gear) |>
    scale_color_manual(values = c("red", "green", "blue"), name = "Gears")
  vl <- spec_to_vegalite(p)
  expect_identical(
    vl$encoding$color$scale$range,
    c("#FF0000", "#00FF00", "#0000FF")
  )
  expect_identical(vl$encoding$color$title, "Gears")
})

test_that("labs() titles export as the channels' titles", {
  d <- data.frame(a = c(1, 2, 3), b = c(2, 5, 3), g = c("u", "v", "u"))
  p <- vplot(d) |>
    mark_point(x = a, y = b, color = g) |>
    labs(x = "Width", colour = "Group", y = "ignored") |>
    scale_y_continuous(name = "Height")
  vl <- spec_to_vegalite(p)
  # a scale's name outranks labs(), as in the plot
  expect_identical(vl$encoding$x$title, "Width")
  expect_identical(vl$encoding$y$title, "Height")
  expect_identical(vl$encoding$color$title, "Group")
  expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
  # a counted axis takes its labs() title
  bars <- spec_to_vegalite(vplot(d) |> mark_bar(x = g) |> labs(y = "n"))
  expect_identical(bars$encoding$y, list(aggregate = "count", title = "n"))
  # an escaped field keeps the title it is given, not its name
  d2 <- data.frame(Sepal.Length = 1:3, y = 1:3)
  vl <- spec_to_vegalite(
    vplot(d2) |> mark_point(x = Sepal.Length, y = y) |> labs(x = "Length")
  )
  expect_identical(vl$encoding$x$title, "Length")
  expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
  # a blank title draws none: a null title, not Vega-Lite's field name
  for (blank in list(
    vplot(d) |> mark_point(x = a, y = b) |> labs(x = NULL),
    vplot(d2) |> mark_point(x = Sepal.Length, y = y) |> labs(x = NULL)
  )) {
    vl <- spec_to_vegalite(blank)
    expect_true("title" %in% names(vl$encoding$x))
    expect_null(vl$encoding$x$title)
    expect_match(spec_to_vegalite(blank, json = TRUE), '"title": null')
    expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
  }
})

test_that("a quantitative channel with axis values or a title alone imports no limits", {
  rows <- list(list(a = 1, b = 2), list(a = 3, b = 4))
  view <- function(x) {
    list(
      data = list(values = rows),
      mark = "point",
      encoding = list(x = x, y = list(field = "b", type = "quantitative"))
    )
  }
  # the axis values are the scale's breaks, however many, and an untrusted
  # spec reads them
  back <- spec_from_vegalite(view(list(
    field = "a",
    type = "quantitative",
    axis = list(values = c(1, 2, 3))
  )))
  expect_null(back@scales[[1]]@domain)
  expect_identical(back@scales[[1]]@breaks, c(1, 2, 3))
  back <- spec_from_vegalite(view(list(
    field = "a",
    type = "quantitative",
    title = "A"
  )))
  expect_null(back@scales[[1]]@domain)
  expect_identical(back@scales[[1]]@name, "A")
})

test_that("an open numeric limit exports only its finite end", {
  d <- data.frame(a = c(1, 2, 3), b = c(2, 5, 3))
  p <- vplot(d) |>
    mark_point(x = a, y = b) |>
    scale_x_continuous(limits = c(0.5, NA)) |>
    scale_y_continuous(limits = c(NA, 10))
  vl <- spec_to_vegalite(p)
  # Vega reads a null in `domain` as zero; the open end follows the data,
  # which leaves zero out
  expect_identical(vl$encoding$x$scale, list(domainMin = 0.5, zero = FALSE))
  expect_identical(vl$encoding$y$scale, list(domainMax = 10, zero = FALSE))
  expect_no_match(spec_to_vegalite(p, json = TRUE), "null")
  # the import reads the open end back as NA
  back <- spec_from_vegalite(vl)
  dom <- lapply(back@scales, function(s) s@domain)
  names(dom) <- vapply(back@scales, function(s) s@aesthetic, "")
  expect_identical(dom$x, c(0.5, NA))
  expect_identical(dom$y, c(NA, 10))
  expect_identical(spec_to_vegalite(back), vl)
  # a scale other than x or y has no open end: one end alone imports none
  one <- spec_from_vegalite(list(
    data = list(values = list(list(a = 1, b = 2), list(a = 2, b = 3))),
    mark = "point",
    encoding = list(
      x = list(field = "a", type = "quantitative"),
      y = list(field = "b", type = "quantitative"),
      size = list(
        field = "b",
        type = "quantitative",
        scale = list(domainMin = 0)
      )
    )
  ))
  expect_null(one@scales[[1]]@domain)
  expect_no_error(plot_svg(one))
})

test_that("a position scale that leaves zero out exports scale.zero = false", {
  pt <- cars_pts()
  enc <- spec_to_vegalite(pt)$encoding
  expect_false(enc$x$scale$zero)
  expect_false(enc$y$scale$zero)

  # a bar reaches zero, so Vega-Lite's default already matches
  bar <- vplot(data.frame(g = c("a", "b"), v = c(3, 5))) |>
    mark_bar(x = g, y = v)
  enc <- spec_to_vegalite(bar)$encoding
  expect_null(enc$y$scale$zero)
  expect_null(enc$x$scale$zero)

  # data spanning zero needs nothing either
  sp <- vplot(data.frame(a = c(-1, 2), b = c(-3, 4))) |>
    mark_point(x = a, y = b)
  expect_null(spec_to_vegalite(sp)$encoding$x$scale$zero)

  # an explicit domain is already honoured by Vega-Lite
  lim <- pt |> scale_x_continuous(limits = c(1, 6))
  enc <- spec_to_vegalite(lim)$encoding
  expect_null(enc$x$scale$zero)
  expect_equal(unlist(enc$x$scale$domain), c(1, 6))
})

test_that("a scale's explicit breaks export as its axis or legend values", {
  d <- data.frame(
    b = c(2, 5, 3),
    g = c("u", "v", "w"),
    t = as.Date("2020-01-01") + 0:2
  )
  p <- vplot(d) |>
    mark_point(x = t, y = b, color = g) |>
    scale_x_date(breaks = as.Date("2020-01-02")) |>
    scale_y_continuous(breaks = c(2, 4)) |>
    scale_color_discrete(breaks = c("v", "w"))
  vl <- spec_to_vegalite(p)
  expect_identical(vl$encoding$y$axis$values, c(2, 4))
  # a date as a DateTime object in UTC
  expect_identical(
    vl$encoding$x$axis$values,
    list(list(year = 2020L, month = 1L, date = 2L, utc = TRUE))
  )
  expect_identical(vl$encoding$color$legend$values, c("v", "w"))
  # one break is still an array
  json <- spec_to_vegalite(
    vplot(d) |> mark_point(x = b, y = b) |> scale_x_continuous(breaks = 3),
    json = TRUE
  )
  expect_match(json, '"values": [3]', fixed = TRUE)
  # hidden breaks keep their empty axis
  none <- spec_to_vegalite(
    vplot(d) |> mark_point(x = b, y = b) |> scale_x_continuous(breaks = NULL)
  )
  expect_identical(none$encoding$x$axis$values, list())
  # the import reads them back as the scales' breaks
  back <- spec_from_vegalite(vl)
  brk <- lapply(back@scales, function(s) s@breaks)
  names(brk) <- vapply(back@scales, function(s) s@aesthetic, "")
  expect_identical(brk$x, as.Date("2020-01-02"))
  expect_identical(brk$y, c(2, 4))
  expect_identical(brk$color, c("v", "w"))
  expect_identical(spec_to_vegalite(back), vl)
})

test_that("a hidden guide exports a null legend and imports back", {
  d <- data.frame(x = 1:3, y = 1:3, g = c("a", "b", "c"), v = c(1, 5, 9))
  plots <- list(
    vplot(d) |> mark_point(x = x, y = y, color = g) |> guides(color = "none"),
    vplot(d) |> mark_point(x = x, y = y, color = v) |> guides(color = "none"),
    vplot(d) |>
      mark_point(x = x, y = y, size = v, shape = g) |>
      guides(size = "none", shape = "none"),
    # a box plot outlined in its colour copies it to a stroke with no legend
    vplot(data.frame(g = rep(c("a", "b"), each = 5), v = c(1:5, 3:7))) |>
      mark_boxplot(x = g, y = v, color = g) |>
      guides(color = "none")
  )
  for (p in plots) {
    vl <- spec_to_vegalite(p)
    legends <- vl$encoding[setdiff(names(vl$encoding), c("x", "y"))]
    for (def in legends) {
      expect_true("legend" %in% names(def))
      expect_null(def$legend)
    }
    # a null legend reads back as a hidden guide
    back <- spec_from_vegalite(vl)
    guides <- vapply(back@scales, function(s) s@guide %||% "", "")
    expect_true(any(guides == "none"))
    expect_identical(spec_to_vegalite(back), vl)
  }
  # the colours stay those vellumplot draws
  expect_identical(
    spec_to_vegalite(plots[[1]])$encoding$color$scale$range,
    spec_to_vegalite(
      vplot(d) |> mark_point(x = x, y = y, color = g)
    )$encoding$color$scale$range
  )
  validate <- vegalite_validator()
  for (p in plots) {
    expect_true(validate(spec_to_vegalite(p, json = TRUE)))
  }
})

test_that("Vega-Lite pairs a named palette with its levels", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(g = c("a", "b", "c"), n = c(1, 2, 3))
  p <- vplot(d) |>
    mark_bar(x = g, y = n, fill = g) |>
    scale_fill_manual(values = c(c = "red", a = "blue", b = "green"))
  sc <- spec_to_vegalite(p)$encoding$fill$scale %||%
    spec_to_vegalite(p)$encoding$color$scale
  # the levels in the legend's order (the data's), each with its colour
  expect_identical(unlist(sc$domain), c("a", "b", "c"))
  expect_identical(unlist(sc$range), c("#0000FF", "#00FF00", "#FF0000"))
  # the scale's limits stay the domain, in their order; a level with no
  # colour, or an NA one, is the scale's na.value (grey50 by default), as
  # vellumplot draws it, written as hex
  d2 <- data.frame(g = factor(c("a", "b", "c"), levels = c("c", "b", "a")))
  lim <- vplot(transform(d2, y = 1:3)) |>
    mark_bar(x = g, y = y, fill = g) |>
    scale_fill_manual(
      values = c(c = "red", a = NA, b = "green"),
      limits = c("a", "b", "c", "z")
    )
  vl <- spec_to_vegalite(lim)
  sc <- vl$encoding$fill$scale %||% vl$encoding$color$scale
  expect_identical(unlist(sc$domain), c("a", "b", "c", "z"))
  expect_identical(
    unlist(sc$range),
    c("#7F7F7F", "#00FF00", "#FF0000", "#7F7F7F")
  )
  # the scale's na.value takes grey50's place
  vl <- spec_to_vegalite(
    lim |>
      scale_fill_manual(
        values = c(c = "red", a = NA, b = "green"),
        limits = c("a", "b", "c", "z"),
        na.value = "black"
      )
  )
  sc <- vl$encoding$fill$scale %||% vl$encoding$color$scale
  expect_identical(
    unlist(sc$range),
    c("#000000", "#00FF00", "#FF0000", "#000000")
  )
  # `na.value = NA` draws nothing: a transparent colour, never a null one
  vl <- spec_to_vegalite(
    lim |>
      scale_fill_manual(
        values = c(c = "red", a = NA, b = "green"),
        limits = c("a", "b", "c", "z"),
        na.value = NA
      )
  )
  sc <- vl$encoding$fill$scale %||% vl$encoding$color$scale
  expect_identical(
    unlist(sc$range),
    c("transparent", "#00FF00", "#FF0000", "transparent")
  )
})

test_that("Vega-Lite pairs an unnamed palette with the levels in order", {
  d <- data.frame(
    x = 1:3,
    y = 1:3,
    g = factor(c("b", "a", "c"), levels = c("c", "b", "a"))
  )
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = g) |>
    scale_color_manual(values = c("red", "green", "blue"))
  sc <- spec_to_vegalite(p)$encoding$color$scale
  # the colours go to the levels in the scale's order, as vellumplot draws
  # them, rather than to Vega-Lite's sorted domain
  expect_identical(unlist(sc$domain), c("c", "b", "a"))
  expect_identical(unlist(sc$range), c("#FF0000", "#00FF00", "#0000FF"))
  # unnamed values pair with `breaks`, as in ggplot2: a level no break
  # names is drawn in na.value, and stays out of the legend
  h <- data.frame(x = 1:6, y = 1:6, h = c("a", "b", "c", "a", "b", "b"))
  enc <- spec_to_vegalite(
    vplot(h) |>
      mark_point(x = x, y = y, color = h) |>
      scale_color_manual(
        values = c("red", "blue", "green"),
        breaks = c("c", "a")
      )
  )$encoding$color
  expect_identical(unlist(enc$scale$domain), c("c", "a", "b"))
  expect_identical(unlist(enc$scale$range), c("#FF0000", "#0000FF", "#7F7F7F"))
  expect_identical(unlist(enc$legend$values), c("c", "a"))
  # a palette name resolves to the colours vellumplot draws
  tr <- build_panels(p |> scale_color_discrete(palette = "Set 2"))$scales$color
  sc <- spec_to_vegalite(
    p |> scale_color_discrete(palette = "Set 2")
  )$encoding$color$scale
  expect_identical(unlist(sc$domain), c("c", "b", "a"))
  expect_identical(unlist(sc$range), .vl_css_colours(tr$colors))
  # a logical keeps its booleans in the domain, so they match the field's
  # values
  k <- data.frame(x = 1:3, y = 1:3, k = c(TRUE, FALSE, TRUE))
  sc <- spec_to_vegalite(
    vplot(k) |>
      mark_point(x = x, y = y, color = k) |>
      scale_color_manual(values = c("red", "green"))
  )$encoding$color$scale
  expect_identical(sc$domain, c(FALSE, TRUE))
})

test_that("a discrete colour with no palette exports the colours vellumplot draws", {
  d <- data.frame(x = 1:4, y = 1:4, g = c("b", "a", "c", "a"))
  p <- vplot(d) |> mark_point(x = x, y = y, color = g)
  trained <- .build_panels(p)$scales$color
  enc <- spec_to_vegalite(p)$encoding$color
  # Vega-Lite would draw its own categorical palette
  expect_identical(enc$scale$domain, c("a", "b", "c"))
  expect_identical(enc$scale$range, .vl_css_colours(trained$colors))
  expect_null(enc$legend)
  # a fill and an ordered factor (vellumplot's sequential palette) too
  fill <- spec_to_vegalite(
    vplot(d) |> mark_bar(x = g, y = y, fill = g)
  )$encoding$color
  expect_identical(fill$scale$range, enc$scale$range)
  d$o <- factor(d$g, levels = c("c", "b", "a"), ordered = TRUE)
  p <- vplot(d) |> mark_point(x = x, y = y, color = o)
  ord <- spec_to_vegalite(p)$encoding$color
  expect_identical(ord$type, "ordinal")
  expect_identical(ord$scale$domain, c("c", "b", "a"))
  expect_identical(
    ord$scale$range,
    .vl_css_colours(.build_panels(p)$scales$color$colors)
  )
  # Vega-Lite stacks and orders a legend by the sort, so the levels' order
  # is the colour's sort too
  expect_identical(ord$sort, c("c", "b", "a"))
  bars <- vplot(transform(d, f = factor(g, levels = c("c", "a", "b")))) |>
    mark_bar(x = x, y = y, fill = f)
  vl <- spec_to_vegalite(bars)
  expect_identical(vl$encoding$color$sort, c("c", "a", "b"))
  back <- spec_from_vegalite(vl)
  expect_identical(levels(back@data$f), c("c", "a", "b"))
  # the import reads them back as a palette that draws the same colours
  back <- spec_from_vegalite(spec_to_vegalite(p))
  expect_identical(
    .build_panels(back)$scales$color$colors,
    .build_panels(p)$scales$color$colors
  )
  expect_identical(spec_to_vegalite(back), spec_to_vegalite(p))
})

test_that("Vega-Lite draws missing values in na.value with an NA legend key", {
  d <- data.frame(x = 1:4, y = 1:4, g = c("a", NA, "b", "a"))
  enc <- spec_to_vegalite(
    vplot(d) |> mark_point(x = x, y = y, color = g)
  )$encoding$color
  tr <- build_panels(
    vplot(d) |> mark_point(x = x, y = y, color = g)
  )$scales$color
  # null is the last level of the domain, coloured grey50
  expect_identical(enc$scale$domain, c("a", "b", NA))
  expect_identical(
    unlist(enc$scale$range),
    .vl_css_colours(c(tr$colors, "grey50"))
  )
  expect_match(enc$legend$labelExpr, "null")
  expect_match(enc$legend$labelExpr, "'NA'")
  # a fill, a palette and the scale's na.value
  p <- vplot(d) |>
    mark_bar(x = g, y = y, fill = g) |>
    scale_fill_manual(values = c("red", "blue"), na.value = "black")
  enc <- spec_to_vegalite(p)$encoding$color
  expect_identical(enc$scale$domain, c("a", "b", NA))
  expect_identical(unlist(enc$scale$range), c("#FF0000", "#0000FF", "#000000"))
  # a named palette
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = g) |>
    scale_color_manual(values = c(b = "blue", a = "red"), na.value = NA)
  # (vellumplot removes the point it cannot draw, with a warning)
  enc <- suppressWarnings(spec_to_vegalite(p))$encoding$color
  expect_identical(enc$scale$domain, c("a", "b", NA))
  expect_identical(
    unlist(enc$scale$range),
    c("#FF0000", "#0000FF", "transparent")
  )
  # the JSON writes null, not "NA"
  json <- spec_to_vegalite(
    vplot(d) |> mark_point(x = x, y = y, color = g),
    json = TRUE
  )
  vl <- jsonlite::fromJSON(json, simplifyVector = FALSE)
  expect_null(vl$encoding$color$scale$domain[[3]])
  expect_length(vl$encoding$color$scale$domain, 3L)
  # the export imports back: null is the scale's na.value, not a level, and
  # the plot exports the same scale again
  d6 <- data.frame(x = 1:6, y = 1:6, g = c("a", "b", "c", "a", NA, "b"))
  p <- vplot(d6) |>
    mark_point(x = x, y = y, color = g) |>
    scale_color_manual(values = c("red", "green", "blue"), na.value = "black")
  vl1 <- spec_to_vegalite(p)
  back <- spec_from_vegalite(spec_to_vegalite(p, json = TRUE))
  sc <- Filter(
    function(s) identical(s$aesthetic, "color"),
    as_spec(back)$scales
  )[[1]]
  expect_identical(sc$domain, c("a", "b", "c", NA))
  expect_identical(sc$na_value, "#000000")
  # the missing values keep their legend key
  expect_true(train_scales(back)$color$na)
  expect_true(
    train_scales(spec_from_vegalite(spec_to_vegalite(
      vplot(d6) |> mark_point(x = x, y = y, color = g)
    )))$color$na
  )
  expect_match(plot_svg(back), ">NA<")
  vl2 <- spec_to_vegalite(back)
  expect_identical(
    vl2$encoding$color$scale$domain,
    vl1$encoding$color$scale$domain
  )
  expect_identical(
    vl2$encoding$color$scale$range,
    vl1$encoding$color$scale$range
  )
  # na.value = NA comes back as NA
  # (vellumplot removes the point it cannot draw, with a warning)
  json <- suppressWarnings(spec_to_vegalite(
    p |> scale_color_manual(values = c("red", "green", "blue"), na.value = NA),
    json = TRUE
  ))
  back <- spec_from_vegalite(json)
  sc <- Filter(
    function(s) identical(s$aesthetic, "color"),
    as_spec(back)$scales
  )[[1]]
  expect_true(is.na(sc$na_value))
  # no missing values, no null
  enc <- spec_to_vegalite(
    vplot(d[-2, ]) |> mark_point(x = x, y = y, color = g)
  )$encoding$color
  expect_false(anyNA(enc$scale$domain))
  expect_length(enc$scale$range, length(enc$scale$domain))
  expect_null(enc$legend)
})

test_that("Vega-Lite keeps the levels a named palette leaves out of its legend", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(x = 1:4, y = 1:4, g = c("a", "b", "c", NA))
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = g) |>
    scale_color_manual(values = c(b = "blue", a = "red"), na.value = "black")
  enc <- spec_to_vegalite(p)$encoding$color
  # c is drawn in na.value rather than taking the next colour of the range,
  # and the legend lists only the named levels and the missing values
  expect_identical(enc$scale$domain, c("a", "b", "c", NA))
  expect_identical(
    enc$scale$range,
    c("#FF0000", "#0000FF", "#000000", "#000000")
  )
  expect_identical(enc$legend$values, list(expr = "['a','b',null]"))
  # every level named: no legend values
  all_named <- p |>
    scale_color_manual(values = c(b = "blue", a = "red", c = "green"))
  expect_null(spec_to_vegalite(all_named)$encoding$color$legend$values)
  all_named <- vplot(d[-4, ]) |>
    mark_point(x = x, y = y, color = g) |>
    scale_color_manual(values = c(b = "blue", a = "red", c = "green"))
  expect_null(spec_to_vegalite(all_named)$encoding$color$legend)
})

test_that("a one-level named palette exports its domain and range as arrays", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(x = 1:3, y = 1:3, g = c("u", "u", NA))
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = g) |>
    scale_color_manual(values = c(u = "red"))
  vl <- jsonlite::fromJSON(
    spec_to_vegalite(p, json = TRUE),
    simplifyVector = FALSE
  )
  sc <- vl$encoding$color$scale
  expect_identical(sc$domain, list("u", NULL))
  expect_identical(sc$range, list("#FF0000", "#7F7F7F"))
  # with no missing values, the one level alone
  vl <- jsonlite::fromJSON(
    spec_to_vegalite(
      vplot(d[1:2, ]) |>
        mark_point(x = x, y = y, color = g) |>
        scale_color_manual(values = c(u = "red")),
      json = TRUE
    ),
    simplifyVector = FALSE
  )
  expect_identical(vl$encoding$color$scale$domain, list("u"))
  expect_identical(vl$encoding$color$scale$range, list("#FF0000"))
  # so does a one-level limit
  lim <- vplot(d[1:2, ]) |>
    mark_point(x = x, y = y, color = g) |>
    scale_color_manual(values = "red", limits = "u")
  vl <- jsonlite::fromJSON(
    spec_to_vegalite(lim, json = TRUE),
    simplifyVector = FALSE
  )
  expect_identical(vl$encoding$color$scale$domain, list("u"))
})

test_that("an exported colour range holds only CSS colours", {
  d <- data.frame(x = 1:4, y = 1:4, g = c("a", "b", "c", NA))
  css <- "^(#[0-9A-F]{6}([0-9A-F]{2})?|transparent)$"
  # R's own colour names ("grey80", "red3") are no CSS colours, nor is the
  # grey50 that fills a level the palette does not name
  named <- vplot(d) |>
    mark_point(x = x, y = y, color = g) |>
    scale_color_manual(values = c(a = "grey80", b = "red3"))
  rng <- unlist(spec_to_vegalite(named)$encoding$color$scale$range)
  expect_identical(rng, c("#CCCCCC", "#CD0000", "#7F7F7F", "#7F7F7F"))
  plain <- vplot(d) |>
    mark_point(x = x, y = y, color = g) |>
    scale_color_manual(values = c("grey80", "red3", "#00FF0080"))
  rng <- unlist(spec_to_vegalite(plain)$encoding$color$scale$range)
  expect_true(all(grepl(css, rng)))
  expect_identical(rng[3], "#00FF0080")
})

test_that("a constant colour exports as hex", {
  d <- data.frame(x = 1:3, y = 1:3)
  # Vega draws an R colour name it does not know ("grey40") black
  vl <- spec_to_vegalite(vplot(d) |> mark_point(x = x, y = y, color = "grey40"))
  expect_identical(vl$encoding$color$value, "#666666")
  # hex stays as written
  vl <- spec_to_vegalite(vplot(d) |> mark_bar(x = x, y = y, fill = "#ff000080"))
  expect_identical(vl$encoding$color$value, "#ff000080")
  # a bordered point's fill and outline
  vl <- spec_to_vegalite(
    vplot(d) |>
      mark_point(x = x, y = y, shape = 21, fill = "steelblue4", color = "red")
  )
  expect_identical(vl$encoding$fill$value, "#36648B")
  expect_identical(vl$encoding$stroke$value, "#FF0000")
})

test_that("an identity colour exports a null scale and imports back", {
  d <- data.frame(x = 1:3, y = 1:3, c = c("red", "blue", "#00FF00"))
  plots <- list(
    vplot(d) |> mark_point(x = x, y = y, color = c) |> scale_color_identity(),
    vplot(d) |> mark_bar(x = x, y = y, fill = c) |> scale_fill_identity()
  )
  for (p in plots) {
    # Vega-Lite draws the field's values as colours, where a scale would
    # map them onto its own palette
    vl <- expect_no_warning(spec_to_vegalite(p))
    expect_true("scale" %in% names(vl$encoding$color))
    expect_null(vl$encoding$color$scale)
    back <- spec_from_vegalite(vl)
    rec <- Filter(function(s) s@aesthetic %in% c("color", "fill"), back@scales)
    expect_identical(rec[[1]]@type, "identity")
    expect_identical(spec_to_vegalite(back), vl)
  }
  # an R colour CSS does not know is reported
  d$c[1] <- "grey40"
  expect_warning(
    spec_to_vegalite(
      vplot(d) |> mark_point(x = x, y = y, color = c) |> scale_color_identity()
    ),
    "not CSS colours"
  )
  validate <- vegalite_validator()
  for (p in plots) {
    json <- spec_to_vegalite(p, json = TRUE)
    expect_true(validate(json))
    expect_identical(
      spec_to_vegalite(spec_from_vegalite(json), json = TRUE),
      json
    )
  }
})

test_that("a diverging colour exports its midpoint as domainMid", {
  d <- data.frame(x = 1:4, y = 1:4, v = c(-2, 5, 3, 1))
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = v) |>
    scale_color_gradient2(midpoint = 1)
  sc <- spec_to_vegalite(p)$encoding$color$scale
  # the middle colour sits on the midpoint, not the middle of the data
  expect_identical(sc$domainMid, 1)
  expect_identical(sc$interpolate, "rgb")
  expect_identical(unlist(sc$range), c("#832424", "#FFFFFF", "#3A3A98"))
  # the import reads it back as the scale's midpoint
  back <- spec_from_vegalite(spec_to_vegalite(p))
  expect_identical(back@scales[[length(back@scales)]]@midpoint, 1)
  expect_identical(spec_to_vegalite(back), spec_to_vegalite(p))
  # the schema takes it
  validate <- vegalite_validator()
  expect_true(validate(spec_to_vegalite(p, json = TRUE)))
})

test_that("a continuous colour exports the gradient vellumplot draws", {
  d <- data.frame(x = 1:4, y = 1:4, v = c(-2, 5, 3, 1))
  p <- vplot(d) |> mark_point(x = x, y = y, color = v)
  sc <- spec_to_vegalite(p)$encoding$color$scale
  rng <- unlist(sc$range)
  # 17 colours along vellumplot's ramp, blended in RGB, not Vega-Lite's
  # blues
  tr <- .build_panels(p)$scales$color
  expect_length(rng, 17L)
  expect_identical(sc$interpolate, "rgb")
  expect_identical(rng[c(1, 17)], tr$map(c(-2, 5)))
  expect_true(all(grepl("^#[0-9A-F]{6}$", rng)))
  # a named palette too
  vir <- spec_to_vegalite(p |> scale_color_viridis_c())$encoding$color$scale
  expect_identical(
    unlist(vir$range)[c(1, 17)],
    .build_panels(p |> scale_color_viridis_c())$scales$color$map(c(-2, 5))
  )
  # the colours read back as the scale's palette
  back <- spec_from_vegalite(spec_to_vegalite(p))
  expect_identical(
    .build_panels(back)$scales$color$map(c(-2, 5)),
    tr$map(c(-2, 5))
  )
  # a palette the scale gives is written as it is
  two <- p |> scale_color_gradient(low = "white", high = "black")
  expect_identical(
    unlist(spec_to_vegalite(two)$encoding$color$scale$range),
    c("#FFFFFF", "#000000")
  )
})

test_that("a binned colour exports the bins and colours vellumplot draws", {
  d <- data.frame(x = 1:4, y = 1:4, v = c(1, 4, 9, 2))
  plots <- list(
    vplot(d) |> mark_point(x = x, y = y, color = v) |> scale_color_binned(),
    vplot(d) |> mark_point(x = x, y = y, color = v) |> scale_color_steps(),
    vplot(d) |> mark_bar(x = x, y = y, fill = v) |> scale_fill_binned()
  )
  for (p in plots) {
    vl <- expect_no_warning(spec_to_vegalite(p))
    sc <- vl$encoding$color$scale
    tr <- .build_panels(p)$scales
    tr <- tr$color %||% tr$fill
    # a threshold scale: the inner breaks, and a colour per bin, where a
    # linear scale would blend them (or Vega-Lite pick its own)
    expect_identical(sc$type, "threshold")
    expect_identical(sc$domain, tr$breaks[-c(1, length(tr$breaks))])
    expect_identical(sc$range, .vl_css_colours(tr$colors))
    # Vega-Lite reads it back as a binned scale on those breaks
    back <- spec_from_vegalite(vl)
    rec <- Filter(function(s) s@aesthetic %in% c("color", "fill"), back@scales)
    expect_identical(rec[[1]]@type, "binned")
    expect_identical(rec[[1]]@breaks, sc$domain)
  }
  # Vega-Lite's thresholds are closed on the left: a value on a break takes
  # the next colour there, reported
  on_break <- vplot(transform(d, v = c(1, 5, 9, 2))) |>
    mark_point(x = x, y = y, color = v) |>
    scale_color_binned()
  expect_warning(spec_to_vegalite(on_break), "values on a break")
  validate <- vegalite_validator()
  for (p in plots) {
    expect_true(validate(spec_to_vegalite(p, json = TRUE)))
  }
})

test_that("a binned colour's bin colours round-trip through Vega-Lite", {
  d <- data.frame(x = 1:6, y = 1:6, v = c(1, 2.5, 4, 6, 7.5, 9))
  p <- vplot(d) |> mark_point(x = x, y = y, color = v) |> scale_color_binned()
  vl <- suppressWarnings(spec_to_vegalite(p, json = TRUE))
  back <- suppressWarnings(spec_from_vegalite(vl))
  # the threshold range is the colour of each bin, not a palette sampled
  # again at the bins
  rec <- Filter(function(s) s@aesthetic == "color", back@scales)[[1]]
  expect_null(rec@palette)
  expect_identical(
    .build_panels(back)$scales$color$colors,
    .build_panels(p)$scales$color$colors
  )
  expect_identical(
    suppressWarnings(spec_to_vegalite(back))$encoding$color$scale,
    suppressWarnings(spec_to_vegalite(p))$encoding$color$scale
  )
})

test_that("a continuous colour draws its missing values in na.value", {
  d <- data.frame(x = c(1, 2, 3, NA), y = 1:4, v = c(1, NA, 3, 4))
  p <- vplot(d) |> mark_point(x = x, y = y, color = v)
  vl <- suppressWarnings(spec_to_vegalite(p))
  # Vega-Lite would leave the row out: the mark shows it, in na.value
  expect_identical(vl$mark$invalid, "show")
  expect_identical(
    vl$encoding$color$condition,
    list(test = "!isValid(datum['v'])", value = "#7F7F7F")
  )
  # a missing position is still left out, as vellumplot removes it
  expect_identical(
    vl$transform,
    list(
      list(filter = list(field = "x", valid = TRUE)),
      list(filter = list(field = "y", valid = TRUE))
    )
  )
  # the scale's na.value, on fill too, and in each layer
  red <- vplot(d) |>
    mark_point(x = y, y = y, fill = v) |>
    mark_line(x = y, y = y) |>
    scale_fill_continuous(na.value = "red")
  vl <- spec_to_vegalite(red)
  expect_identical(vl$layer[[1]]$encoding$color$condition$value, "#FF0000")
  expect_null(vl$layer[[2]]$mark$invalid)
  # with no missing colour the export is as before
  full <- spec_to_vegalite(vplot(d) |> mark_point(x = y, y = y, color = y))
  expect_null(full$mark$invalid)
  expect_null(full$encoding$color$condition)
  expect_null(full$transform)
})

test_that("a piecewise Vega-Lite domain is dropped on import, with a note", {
  vl <- list(
    data = list(values = list(list(a = 1, b = 2), list(a = 3, b = 4))),
    mark = "point",
    encoding = list(
      x = list(field = "a", type = "quantitative"),
      y = list(field = "b", type = "quantitative"),
      color = list(
        field = "b",
        type = "quantitative",
        scale = list(
          domain = list(0, 3, 5),
          range = list("blue", "white", "red")
        )
      )
    )
  )
  expect_warning(p <- spec_from_vegalite(vl), "scale.domain of 3 values")
  colour <- Filter(function(s) identical(s@aesthetic, "color"), p@scales)[[1]]
  expect_null(colour@domain)
  expect_no_error(.build_panels(p))
})

test_that("a point size scale's stops are not taken for a piecewise domain", {
  p <- vplot(data.frame(x = 1:3, y = 1:3, v = 1:3)) |>
    mark_point(x = x, y = y, size = v) |>
    scale_size(range = c(1, 6), limits = c(0, 10))
  back <- expect_no_warning(spec_from_vegalite(spec_to_vegalite(p)))
  expect_equal(
    train_scales(back)$size$map(1:3),
    train_scales(p)$size$map(1:3)
  )
})

test_that("limits given as a function export as the limits they give", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(limits = function(r) c(0, r[2] + 1))
  expect_no_warning(vl <- spec_to_vegalite(p))
  expect_equal(vl$encoding$x$scale$domain, c(0, max(mtcars$wt) + 1))
  # limits that differ by panel are reported and left out
  expect_warning(
    vl <- spec_to_vegalite(p |> facet_wrap(~cyl, scales = "free_x")),
    "limits function \\(x, limits differ by panel\\)"
  )
  expect_null(vl$spec$encoding$x$scale$domain)
})

test_that("a discrete scale's limits function exports the levels it gives", {
  df <- data.frame(g = factor(c("a", "b", "c")), y = c(3, 5, 2))
  p <- vplot(df) |> mark_bar(x = g, y = y) |> scale_x_discrete(limits = rev)
  expect_no_warning(vl <- spec_to_vegalite(p))
  expect_identical(vl$encoding$x$scale$domain, c("c", "b", "a"))
})

test_that("a discrete limits function exports the missing values' level as null", {
  d <- data.frame(g = c("a", "b", NA), y = c(3, 5, 2))
  p <- vplot(d) |> mark_bar(x = g, y = y) |> scale_x_discrete(limits = rev)
  expect_no_warning(vl <- spec_to_vegalite(p))
  expect_identical(vl$encoding$x$scale$domain, c(NA, "b", "a"))
  skip_if_not_installed("jsonlite")
  json <- jsonlite::fromJSON(
    spec_to_vegalite(p, json = TRUE),
    simplifyVector = FALSE
  )
  expect_identical(json$encoding$x$scale$domain, list(NULL, "b", "a"))
  p <- vplot(d) |>
    mark_bar(x = g, y = y) |>
    scale_x_discrete(limits = function(l) setdiff(l, "b"))
  # the removed rows are reported once, as for vector limits
  w <- collect_warnings(vl <- spec_to_vegalite(p))
  expect_length(w, 1L)
  expect_match(w, "Removed 1 row containing missing values")
  expect_identical(vl$encoding$x$scale$domain, c("a", NA))
  # on a free axis too
  d2 <- data.frame(
    g = c("a", "b", "c", "a", "b", "d"),
    f = rep(c("u", "w"), each = 3),
    v = 1:6
  )
  w <- collect_warnings(spec_to_vegalite(
    vplot(d2) |>
      mark_point(x = g, y = v) |>
      facet_wrap(~f, scales = "free_x") |>
      scale_x_discrete(limits = function(l) l[-1])
  ))
  expect_identical(sum(grepl("^Removed", w)), 1L)
})

test_that("an imported position domain keeps the missing values' level where it stands", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(g = c("a", "b", NA), y = c(3, 5, 2))
  p <- vplot(d) |> mark_bar(x = g, y = y) |> scale_x_discrete(limits = rev)
  json <- spec_to_vegalite(p, json = TRUE)
  back <- spec_from_vegalite(json)
  x <- Filter(function(s) identical(s@aesthetic, "x"), back@scales)[[1]]
  expect_identical(x@domain, c(NA, "b", "a"))
  expect_identical(.build_panels(back)$scales$x$levels, c(NA, "b", "a"))
  # and exports it there again
  expect_identical(
    spec_to_vegalite(back)$encoding$x$scale$domain,
    c(NA, "b", "a")
  )
  # a colour domain's null stays the last level, its legend key last
  vl <- list(
    data = list(values = list(list(g = "a"), list(g = "b"), list(g = NULL))),
    mark = "point",
    encoding = list(
      color = list(
        field = "g",
        type = "nominal",
        scale = list(domain = list(NULL, "b", "a"))
      )
    )
  )
  col <- Filter(
    function(s) identical(s@aesthetic, "color"),
    spec_from_vegalite(vl)@scales
  )[[1]]
  expect_identical(col@domain, c("b", "a", NA))
})

test_that("an imported domain holds one missing values' level however often null repeats", {
  vl <- list(
    data = list(values = list(list(x = 1, g = "a"), list(x = 2, g = NULL))),
    mark = "point",
    encoding = list(
      x = list(field = "x", type = "quantitative"),
      y = list(
        field = "g",
        type = "nominal",
        scale = list(domain = list(NULL, NULL, "a"))
      ),
      color = list(
        field = "g",
        type = "nominal",
        scale = list(
          domain = list(NULL, NULL, "a"),
          range = list("#7F7F7F", "#7F7F7F", "#FF0000")
        )
      )
    )
  )
  sc <- spec_from_vegalite(vl)@scales
  by_aes <- function(a) Filter(function(s) identical(s@aesthetic, a), sc)[[1]]
  expect_equal(sum(is.na(by_aes("y")@domain)), 1L)
  expect_identical(by_aes("color")@domain, c("a", NA))
  expect_identical(by_aes("color")@na_value, "#7F7F7F")
})

test_that("limits that hold NA export one null level, its legend key where the limits put it", {
  d <- data.frame(x = 1:4, y = 1:4, g = c("a", "b", NA, "a"))
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = g) |>
    scale_color_manual(
      values = c(a = "red", b = "blue"),
      limits = c(NA, "b", "a")
    )
  col <- spec_to_vegalite(p)$encoding$color
  expect_identical(col$scale$domain, c(NA, "b", "a"))
  expect_length(col$scale$range, 3L)
  # the legend lists the domain, null first, labelled as vellumplot draws it
  expect_null(col$legend$values)
  expect_match(col$legend$labelExpr, "'NA'", fixed = TRUE)
  skip_if_not_installed("jsonlite")
  expect_no_error(spec_from_vegalite(spec_to_vegalite(p, json = TRUE)))
})

test_that("expand_limits() exports as scale domains that extend the data's", {
  p <- cars_pts() |> expand_limits(x = 0, y = c(0, 50))
  vl <- expect_no_warning(spec_to_vegalite(p))
  # no layer of its own: the point layer is the whole view
  expect_identical(vl$mark$type, "point")
  expect_identical(vl$encoding$x$scale$domain, list(unionWith = list(0)))
  expect_identical(vl$encoding$y$scale$domain, list(unionWith = list(0, 50)))
  # the domain reaches zero, so the scale need not be kept off it
  expect_null(vl$encoding$y$scale$zero)
  validate <- vegalite_validator()
  expect_true(validate(spec_to_vegalite(p, json = TRUE)))

  # a date extends as a date-time; an aesthetic other than x and y is reported
  d <- data.frame(t = as.Date("2020-01-01") + 0:4, y = 1:5)
  p_date <- vplot(d) |>
    mark_line(x = t, y = y) |>
    expand_limits(x = as.Date("2019-06-01"), colour = "a")
  expect_warning(
    vl <- spec_to_vegalite(p_date),
    "expand_limits\\(\\) on 'color'"
  )
  ext <- vl$encoding$x$scale$domain$unionWith[[1]]
  expect_identical(c(ext$year, ext$month, ext$date), c(2019L, 6L, 1L))
  expect_false(vl$encoding$y$scale$zero)
})

test_that("expand_limits() by a facet variable warns that the export widens every panel", {
  validate <- vegalite_validator()
  p <- cars_pts() |> facet_wrap(~cyl) |> expand_limits(y = 100, cyl = 4)
  expect_warning(
    vl <- spec_to_vegalite(p),
    "expand_limits\\(\\) by facet variable 'cyl'"
  )
  # one shared domain: every panel reaches 100
  expect_identical(vl$spec$encoding$y$scale$domain, list(unionWith = list(100)))
  expect_true(validate(suppressWarnings(spec_to_vegalite(p, json = TRUE))))
  # without a facet variable the domain is the same, and nothing is said
  p_all <- cars_pts() |> facet_wrap(~cyl) |> expand_limits(y = 100)
  vl_all <- expect_no_warning(spec_to_vegalite(p_all))
  expect_identical(
    vl_all$spec$encoding$y$scale$domain,
    vl$spec$encoding$y$scale$domain
  )
})

test_that("expand_limits() exports only the finite values its scale can take", {
  validate <- vegalite_validator()
  # a missing value extends nothing, and an aesthetic left with none is not
  # extended at all
  p <- cars_pts() |> expand_limits(x = c(0, NA), y = NA_real_)
  vl <- expect_no_warning(spec_to_vegalite(p))
  expect_identical(vl$encoding$x$scale$domain, list(unionWith = list(0)))
  expect_null(vl$encoding$y$scale$domain)
  expect_true(validate(spec_to_vegalite(p, json = TRUE)))
  # a log scale takes no value <= 0, a sqrt scale none < 0
  p_log <- cars_pts() |>
    expand_limits(x = c(0, 1), y = c(-1, 0, 5)) |>
    scale_x_log10() |>
    scale_y_sqrt()
  vl <- spec_to_vegalite(p_log)
  expect_identical(vl$encoding$x$scale$domain, list(unionWith = list(1)))
  expect_identical(vl$encoding$y$scale$domain, list(unionWith = list(0, 5)))
  expect_true(validate(spec_to_vegalite(p_log, json = TRUE)))
  p_none <- cars_pts() |> expand_limits(x = 0) |> scale_x_log10()
  vl <- expect_no_warning(spec_to_vegalite(p_none))
  expect_null(vl$encoding$x$scale$domain)
  expect_identical(vl$mark$type, "point")
})
