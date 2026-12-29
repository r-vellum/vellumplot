# spec_to_vegalite() / spec_from_vegalite(): Vega-Lite marks, their colours and styles, histograms, box plots and pies.

test_that("a basic plot maps to a Vega-Lite single view", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = cyl)
  vl <- spec_to_vegalite(p)
  expect_identical(vl$mark$type, "point")
  expect_identical(vl$encoding$x$field, "wt")
  expect_identical(vl$encoding$y$field, "mpg")
  # fill/color aesthetic collapses to the Vega-Lite `color` channel
  expect_identical(vl$encoding$color$field, "cyl")
})

test_that("a mark exports the stroke width and opacity vellumplot draws it with", {
  d <- data.frame(a = c(1, 2, 3), b = c(2, 5, 3))
  # Vega-Lite draws a point at opacity 0.7 with a 2 px outline, a line 2 px
  # wide; vellumplot draws them opaque, 1 px and 1.5 px
  m <- spec_to_vegalite(vplot(d) |> mark_point(x = a, y = b))$mark
  expect_identical(m$opacity, 1)
  expect_identical(m$strokeWidth, 1)
  m <- spec_to_vegalite(vplot(d) |> mark_line(x = a, y = b))$mark
  expect_identical(m$strokeWidth, 1.5)
  expect_null(m$opacity)
  # a rug's ticks take the width as their thickness
  m <- spec_to_vegalite(vplot(d) |> mark_rug(x = a))$mark
  expect_identical(
    m[c("thickness", "opacity")],
    list(thickness = 0.5, opacity = 1)
  )
  # a constant linewidth is the stroke width; a constant alpha stays the
  # opacity encoding, so the mark sets none
  vl <- spec_to_vegalite(
    vplot(d) |> mark_line(x = a, y = b, linewidth = 3)
  )
  expect_identical(vl$mark$strokeWidth, 3)
  vl <- spec_to_vegalite(vplot(d) |> mark_point(x = a, y = b, alpha = 0.4))
  expect_null(vl$mark$opacity)
  expect_identical(vl$encoding$opacity$value, 0.4)
  # the import reads a width other than the default back as `linewidth`,
  # and leaves the default alone
  back <- spec_from_vegalite(
    spec_to_vegalite(vplot(d) |> mark_line(x = a, y = b, linewidth = 3))
  )
  expect_identical(back@layers[[1]]@params$linewidth, 3)
  back <- spec_from_vegalite(spec_to_vegalite(vplot(d) |> mark_rug(x = a)))
  expect_null(back@layers[[1]]@params$linewidth)
  expect_null(back@layers[[1]]@params$alpha)
  # a hand-written mark opacity is the layer's alpha
  back <- spec_from_vegalite(list(
    data = list(values = list(list(a = 1, b = 2))),
    mark = list(type = "point", opacity = 0.5),
    encoding = list(
      x = list(field = "a", type = "quantitative"),
      y = list(field = "b", type = "quantitative")
    )
  ))
  expect_identical(back@layers[[1]]@params$alpha, 0.5)
})

test_that("a step mark exports the interpolation of its direction", {
  d <- data.frame(a = c(1, 2, 3), b = c(2, 5, 3))
  interp <- function(direction) {
    spec_to_vegalite(
      vplot(d) |> mark_step(x = a, y = b, direction = direction)
    )$mark$interpolate
  }
  expect_identical(interp("hv"), "step-after")
  expect_identical(interp("vh"), "step-before")
  expect_identical(interp("mid"), "step")
})

test_that("a line with a step interpolation imports as a step mark", {
  d <- data.frame(a = c(1, 2, 3), b = c(2, 5, 3))
  for (direction in c("hv", "vh", "mid")) {
    p <- vplot(d) |> mark_step(x = a, y = b, direction = direction)
    back <- expect_no_warning(spec_from_vegalite(spec_to_vegalite(p)))
    expect_identical(back@layers[[1]]@mark, "step")
    expect_identical(back@layers[[1]]@stat_params$direction, direction)
    expect_identical(spec_to_vegalite(back), spec_to_vegalite(p))
  }
  # a line with any other interpolation stays a line
  vl <- list(
    data = list(values = list(list(a = 1, b = 2), list(a = 2, b = 5))),
    mark = list(type = "line", interpolate = "linear"),
    encoding = list(
      x = list(field = "a", type = "quantitative"),
      y = list(field = "b", type = "quantitative")
    )
  )
  expect_identical(spec_from_vegalite(vl)@layers[[1]]@mark, "line")
})

test_that("a curved interpolation or points over a line are reported on import", {
  view <- function(mark) {
    list(
      data = list(values = list(list(a = 1, b = 2), list(a = 2, b = 5))),
      mark = mark,
      encoding = list(
        x = list(field = "a", type = "quantitative"),
        y = list(field = "b", type = "quantitative")
      )
    )
  }
  expect_warning(
    p <- spec_from_vegalite(view(list(
      type = "line",
      interpolate = "monotone"
    ))),
    "interpolate 'monotone'"
  )
  expect_identical(p@layers[[1]]@mark, "line")
  expect_warning(
    spec_from_vegalite(view(list(type = "line", point = TRUE))),
    "mark property 'point' \\(drawn over the line\\)"
  )
  expect_warning(
    spec_from_vegalite(view(list(
      type = "area",
      interpolate = "basis",
      line = TRUE
    ))),
    "interpolate 'basis' and mark property 'line'"
  )
  # an empty object draws the overlay with its defaults
  expect_warning(
    spec_from_vegalite(view(list(
      type = "area",
      line = setNames(list(), character())
    ))),
    "mark property 'line' \\(drawn over the area\\)"
  )
  # as does one the spec's config sets for every line, unless the mark
  # turns it off
  cfg <- function(mark) {
    v <- view(mark)
    v$config <- list(line = list(point = TRUE))
    v
  }
  expect_warning(
    spec_from_vegalite(cfg("line")),
    "mark property 'point' \\(drawn over the line\\)"
  )
  expect_no_warning(spec_from_vegalite(cfg(list(type = "line", point = FALSE))))
  # transparent points draw nothing, and a step is a step mark
  expect_no_warning(
    spec_from_vegalite(view(list(type = "line", point = "transparent")))
  )
  expect_no_warning(
    spec_from_vegalite(view(list(type = "line", interpolate = "step-after")))
  )
})

test_that("an overlay set for a mark that draws none is not reported as one", {
  vl <- list(
    data = list(values = list(list(a = 1, b = 2), list(a = 2, b = 5))),
    mark = list(type = "point", point = TRUE),
    encoding = list(
      x = list(field = "a", type = "quantitative"),
      y = list(field = "b", type = "quantitative")
    ),
    config = list(point = list(point = TRUE))
  )
  w <- tryCatch(spec_from_vegalite(vl), warning = conditionMessage)
  expect_no_match(w, "drawn over")
  # the config key is reported as one the import does not read
  expect_match(w, "config \\(point\\)")
})

test_that("a mark exports the colour vellumplot draws it with by default", {
  d <- data.frame(a = c(1, 2, 3), b = c(2, 5, 3), g = c("u", "v", "w"))
  # Vega-Lite draws every mark in its blue (#4c78a8); vellumplot draws
  # points and lines black, bars grey35 and areas grey20
  colour_of <- function(p) spec_to_vegalite(p)$mark$color
  expect_identical(colour_of(vplot(d) |> mark_point(x = a, y = b)), "#000000")
  expect_identical(colour_of(vplot(d) |> mark_line(x = a, y = b)), "#000000")
  expect_identical(colour_of(vplot(d) |> mark_bar(x = g, y = b)), "#595959")
  expect_identical(colour_of(vplot(d) |> mark_area(x = a, y = b)), "#333333")
  expect_identical(colour_of(vplot(d) |> mark_tile(x = a, y = g)), "#333333")
  expect_identical(
    colour_of(vplot(d) |> mark_text(x = a, y = b, label = g)),
    "#000000"
  )
  # a box plot's parts: white boxes, grey20 whiskers, median and outliers
  m <- spec_to_vegalite(vplot(d) |> mark_boxplot(x = g, y = b))$mark
  expect_identical(m$box, list(fill = "#FFFFFF", stroke = "#333333"))
  expect_identical(m$rule$color, "#333333")
  expect_identical(m$outliers, list(color = "#333333", filled = TRUE))
  # a theme's ink and paper recolour the defaults, as they do when drawn
  p <- vplot(d) |>
    mark_bar(x = g, y = b) |>
    theme(geom = element_geom(ink = "navy", paper = "white"))
  expect_identical(suppressWarnings(colour_of(p)), "#5959AC")
  # a mapped or constant colour is the encoding's, and the mark has none
  expect_null(colour_of(vplot(d) |> mark_bar(x = g, y = b, fill = g)))
  expect_null(colour_of(vplot(d) |> mark_point(x = a, y = b, color = "red")))
  expect_null(
    spec_to_vegalite(vplot(d) |> mark_boxplot(x = g, y = b, fill = g))$mark$box
  )
  # the import leaves the default colour alone
  back <- spec_from_vegalite(spec_to_vegalite(
    vplot(d) |> mark_bar(x = g, y = b)
  ))
  expect_null(back@layers[[1]]@params$fill)
  expect_null(back@layers[[1]]@params$color)
})

test_that("a Vega-Lite mark colour imports as a constant colour", {
  d <- list(
    list(a = 1, b = 2, g = "u"),
    list(a = 2, b = 3, g = "v")
  )
  vl_of <- function(mark, enc = list()) {
    list(
      data = list(values = d),
      mark = mark,
      encoding = c(
        list(
          x = list(field = "a", type = "quantitative"),
          y = list(field = "b", type = "quantitative")
        ),
        enc
      )
    )
  }
  params_of <- function(mark, enc = list()) {
    p <- expect_no_warning(spec_from_vegalite(vl_of(mark, enc)))
    p@layers[[1]]@params
  }
  # `color` paints a stroked mark's stroke and a filled mark's fill, as hex
  expect_identical(
    params_of(list(type = "point", color = "red")),
    list(color = "#FF0000")
  )
  expect_identical(
    params_of(list(type = "line", color = "red"))$color,
    "#FF0000"
  )
  bar <- params_of(list(type = "bar", color = "red"))
  expect_identical(bar$fill, "#FF0000")
  expect_null(bar$color)
  expect_identical(
    params_of(list(type = "area", color = "red"))$fill,
    "#FF0000"
  )
  # `fill` and `stroke` outrank it; a stroke is a bar's outline
  bar <- params_of(list(type = "bar", color = "red", stroke = "blue"))
  expect_identical(
    bar[c("color", "fill")],
    list(color = "#0000FF", fill = "#FF0000")
  )
  bar <- params_of(list(type = "bar", color = "red", fill = "green"))
  # CSS green, not R's
  expect_identical(bar$fill, "#008000")
  pt <- params_of(list(type = "point", fill = "green", stroke = "blue"))
  expect_identical(
    pt[c("fill", "color")],
    list(fill = "#008000", color = "#0000FF")
  )
  # a colour encoding outranks the mark's colour
  mapped <- params_of(
    list(type = "point", color = "red"),
    list(color = list(field = "g", type = "nominal"))
  )
  expect_null(mapped$color)
  valued <- params_of(
    list(type = "point", color = "red"),
    list(color = list(value = "blue"))
  )
  expect_identical(valued$color, "#0000FF")
  # a mark's fill or stroke beside a mapped colour would draw what
  # Vega-Lite does not, and is reported
  expect_warning(
    p <- spec_from_vegalite(vl_of(
      list(type = "bar", fill = "red"),
      list(color = list(field = "g", type = "nominal"))
    )),
    "mark.fill"
  )
  expect_null(p@layers[[1]]@params$fill)
  # it draws: the imported plot builds with the colour
  p <- spec_from_vegalite(vl_of(list(type = "point", color = "red")))
  expect_identical(spec_to_vegalite(p)$encoding$color, list(value = "#FF0000"))
})

test_that("a filled mark with a fill exports its outline colour as stroke", {
  d <- data.frame(a = c(1, 2, 3), b = c(2, 5, 3), g = c("u", "v", "w"))
  # Vega-Lite fills a bar with its colour: beside a fill, the outline is
  # its stroke, not a second colour dropped
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(d) |> mark_bar(x = g, y = b, fill = "red", color = "blue")
  ))
  expect_identical(vl$encoding$color, list(value = "#FF0000"))
  expect_identical(vl$encoding$stroke, list(value = "#0000FF"))
  vl <- spec_to_vegalite(
    vplot(d) |> mark_tile(x = a, y = g, fill = b, color = "white")
  )
  expect_identical(vl$encoding$color$field, "b")
  expect_identical(vl$encoding$stroke, list(value = "#FFFFFF"))
  # a colour alone fills the mark in both, and stays Vega-Lite's colour
  for (q in list(
    vplot(d) |> mark_bar(x = g, y = b, color = g),
    vplot(d) |> mark_bar(x = g, y = b, color = "blue"),
    vplot(d) |> mark_histogram(x = a, color = g, bins = 2),
    vplot(d) |> mark_area(x = a, y = b, color = "blue"),
    vplot(d) |> mark_tile(x = a, y = g, color = b),
    vplot(d) |> mark_raster(x = a, y = b, color = b)
  )) {
    vl <- suppressWarnings(spec_to_vegalite(q))
    expect_false(is.null(vl$encoding$color))
    expect_null(vl$encoding$stroke)
    expect_null(vl$mark$fill)
  }
  # each reads back drawing what it drew: a colour alone as the fill it is
  for (q in list(
    vplot(d) |> mark_bar(x = g, y = b, fill = "red", color = "blue"),
    vplot(d) |> mark_bar(x = g, y = b, fill = g, color = "black"),
    vplot(d) |> mark_bar(x = g, y = b, color = g),
    vplot(d) |> mark_area(x = a, y = b, color = "blue")
  )) {
    out <- spec_to_vegalite(q)
    back <- expect_no_warning(spec_from_vegalite(out))
    expect_identical(spec_to_vegalite(back), out)
  }
  back <- spec_from_vegalite(spec_to_vegalite(
    vplot(d) |> mark_bar(x = g, y = b, color = g)
  ))
  expect_identical(names(back@layers[[1]]@encoding), c("x", "y", "fill"))
})

test_that("fill = NA exports as a transparent fill, never a null colour", {
  d <- data.frame(a = c(1, 2, 3), b = c(2, 5, 3), g = c("u", "v", "w"))
  for (q in list(
    vplot(d) |> mark_bar(x = g, y = b, fill = NA, color = "black"),
    vplot(d) |> mark_area(x = a, y = b, fill = NA, color = "black")
  )) {
    vl <- expect_no_warning(spec_to_vegalite(q))
    expect_identical(vl$encoding$color, list(value = "transparent"))
    expect_identical(vl$encoding$stroke, list(value = "#000000"))
    # and reads back hollow
    back <- spec_from_vegalite(vl)
    expect_identical(back@layers[[1]]@params$fill, "transparent")
  }
  # a bordered point empties its inside; a solid one has no fill to export
  vl <- spec_to_vegalite(
    vplot(d) |> mark_point(x = a, y = b, fill = NA, shape = 21)
  )
  expect_identical(vl$encoding$fill, list(value = "transparent"))
  vl <- spec_to_vegalite(vplot(d) |> mark_point(x = a, y = b, fill = NA))
  expect_null(vl$encoding$color)
  expect_null(vl$encoding$fill)
})

test_that("a Vega-Lite colour encoding imports as the fill of a filled mark", {
  d <- list(list(a = 1, b = 2, g = "u"), list(a = 2, b = 3, g = "v"))
  vl_of <- function(mark, enc) {
    list(
      data = list(values = d),
      mark = mark,
      encoding = c(
        list(
          x = list(field = "a", type = "quantitative"),
          y = list(field = "b", type = "quantitative")
        ),
        enc
      )
    )
  }
  layer_of <- function(mark, enc) {
    spec_from_vegalite(vl_of(mark, enc))@layers[[1]]
  }
  colour <- list(color = list(field = "g", type = "nominal"))
  stroke <- list(stroke = list(field = "g", type = "nominal"))
  # Vega-Lite fills a bar, area, rect or arc with its colour: vellumplot's
  # fill
  for (m in c("bar", "area", "rect", "arc")) {
    expect_identical(
      names(layer_of(m, colour)@encoding),
      c("x", "y", "fill"),
      info = m
    )
  }
  expect_identical(
    layer_of("bar", list(color = list(value = "red")))@params,
    list(fill = "#FF0000")
  )
  # its stroke is the outline
  L <- layer_of("bar", c(colour, list(stroke = list(field = "a"))))
  expect_identical(names(L@encoding), c("x", "y", "fill", "color"))
  # and the mark's own stroke beside the colour encoding too
  L <- expect_no_warning(layer_of(list(type = "bar", stroke = "blue"), colour))
  expect_identical(L@params$color, "#0000FF")
  # an outline alone keeps a fill, which vellumplot would draw in the
  # outline's colour: the mark's own, else Vega-Lite's default blue
  L <- layer_of("bar", stroke)
  expect_identical(names(L@encoding), c("x", "y", "color"))
  expect_identical(L@params$fill, "#4c78a8")
  L <- layer_of(list(type = "bar", fill = "#595959"), stroke)
  expect_identical(L@params$fill, "#595959")
  L <- layer_of(list(type = "bar", color = "red"), stroke)
  expect_identical(L@params$fill, "#FF0000")
  # a hollow bar strokes with its colour and fills with nothing
  L <- layer_of(list(type = "bar", filled = FALSE), colour)
  expect_identical(names(L@encoding), c("x", "y", "color"))
  expect_identical(L@params$fill, "transparent")
  L <- layer_of(list(type = "bar", filled = FALSE, color = "red"), list())
  expect_identical(L@params, list(color = "#FF0000", fill = "transparent"))
  # a stroked mark keeps its colour as its colour
  expect_identical(
    names(layer_of("line", colour)@encoding),
    c("x", "y", "color")
  )
  # beside a fill encoding Vega-Lite's colour paints nothing, reported
  expect_warning(
    L <- layer_of(
      "bar",
      c(colour, list(fill = list(field = "g", type = "nominal")))
    ),
    "channel 'color'"
  )
  expect_identical(names(L@encoding), c("x", "y", "fill"))
})

test_that("Vega-Lite's CSS colours import as colours R draws", {
  css <- c(
    teal = "#008080",
    aqua = "#00FFFF",
    rebeccapurple = "#663399",
    gray = "#808080",
    "rgb(255, 0, 0)" = "#FF0000",
    "rgb(100% 0% 0% / 50%)" = "#FF000080",
    "rgba(0,0,255,0.5)" = "#0000FF80",
    "hsl(120, 100%, 25%)" = "#008000",
    "hsla(0deg 100% 50% / 1)" = "#FF0000",
    "#f00" = "#FF0000",
    "#0f08" = "#00FF0088",
    "#336699" = "#336699",
    transparent = "transparent"
  )
  expect_identical(.vl_colour_from_css(names(css)), unname(css))
  expect_identical(
    .vl_colour_from_css(c("nocolour", "rgb(1, 2)", "hsl(x, 1%, 1%)", NA)),
    rep(NA_character_, 4)
  )
  d <- list(list(a = 1, b = 2, g = "u"), list(a = 2, b = 3, g = "v"))
  bar <- function(mark, enc = list()) {
    list(
      data = list(values = d),
      mark = mark,
      encoding = c(
        list(
          x = list(field = "g", type = "nominal"),
          y = list(field = "b", type = "quantitative")
        ),
        enc
      )
    )
  }
  # each path a colour arrives by draws: the mark, a value and a range
  for (vl in list(
    bar(list(type = "bar", color = "teal")),
    bar("bar", list(color = list(value = "teal"))),
    bar(
      "bar",
      list(
        color = list(
          field = "g",
          type = "nominal",
          scale = list(range = c("teal", "rgb(10, 20, 30)"))
        )
      )
    )
  )) {
    p <- spec_from_vegalite(vl)
    expect_no_error(.build_panels(p))
  }
  # one that is no colour is left out, and reported
  expect_warning(
    p <- spec_from_vegalite(bar(list(type = "bar", color = "nocolour"))),
    "nocolour"
  )
  expect_null(p@layers[[1]]@params$fill)
  expect_warning(
    p <- spec_from_vegalite(bar("bar", list(color = list(value = "nocolour")))),
    "nocolour"
  )
  expect_null(p@layers[[1]]@params$color)
})

test_that("histogram bins read back from Vega-Lite export the same numbers", {
  # bins of a count, not a width, have edges whose differences and sums
  # differ in their last bits: read back as a `binwidth` and `boundary`,
  # they must still export the same extent and step
  d <- data.frame(
    x = c(-1.37, 0.12, 0.5, 2.05, 3.3, 3.31, 4.9),
    day = as.Date("2020-01-01") + c(0, 3, 5, 9, 12, 20, 33),
    t = as.POSIXct("2020-01-01", tz = "UTC") +
      c(0, 7, 13, 55, 98, 120, 377) *
        1013
  )
  for (p in list(
    vplot(d) |> mark_histogram(x = x, bins = 7),
    vplot(d) |> mark_histogram(x = x, binwidth = 0.3),
    vplot(d) |> mark_histogram(x = day, bins = 6),
    vplot(d) |> mark_histogram(x = t, bins = 9)
  )) {
    vl <- spec_to_vegalite(p)
    bin <- vl$encoding$x$bin
    # the extent spans a whole number of steps
    n <- (bin$extent[2] - bin$extent[1]) / bin$step
    expect_equal(n, round(n))
    expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
  }
  # a temporal field's bins in whole milliseconds
  bin <- spec_to_vegalite(
    vplot(d) |> mark_histogram(x = t, bins = 9)
  )$encoding$x$bin
  expect_identical(bin$step, round(bin$step))
  expect_identical(bin$extent, round(bin$extent))
})

test_that("histogram maps to bar + bin + count", {
  p <- vplot(mtcars) |> mark_histogram(x = mpg)
  vl <- spec_to_vegalite(p)
  expect_identical(vl$mark$type, "bar")
  expect_true(is.list(vl$encoding$x$bin))
  expect_identical(vl$encoding$y$aggregate, "count")
})

test_that("a histogram exports the bins vellumplot draws", {
  d <- data.frame(a = c(1.3, 2.7, 3.1, 4.4, 5.9, 7.2, 8.8, 9.1))
  bins_of <- function(p, aes = "x") {
    v <- .build_panels(p)$panels[[1]]$resolved[[1]]$values
    lo <- v[[paste0(aes, "min")]]
    c(as.numeric(lo), max(as.numeric(v[[paste0(aes, "max")]])))
  }
  # Vega-Lite would pick about ten bins with rounded edges of its own: the
  # export writes vellumplot's outer edges and width
  p <- vplot(d) |> mark_histogram(x = a, bins = 5)
  bin <- spec_to_vegalite(p)$encoding$x$bin
  e <- bins_of(p)
  expect_equal(unlist(bin$extent), range(e))
  expect_equal(bin$step, diff(e)[1])
  expect_false(bin$nice)
  # a horizontal histogram and binwidth / boundary too
  h <- vplot(d) |> mark_histogram(y = a, bins = 5)
  expect_equal(unlist(spec_to_vegalite(h)$encoding$y$bin$extent), range(e))
  p2 <- vplot(d) |> mark_histogram(x = a, binwidth = 2, boundary = 0)
  expect_identical(
    spec_to_vegalite(p2)$encoding$x$bin,
    list(extent = c(0, 10), step = 2, nice = FALSE)
  )
  # a temporal field bins in epoch milliseconds
  dd <- data.frame(day = as.Date("2020-01-01") + c(0, 3, 9, 14, 20, 21, 30))
  pd <- vplot(dd) |> mark_histogram(x = day, bins = 4)
  bin <- spec_to_vegalite(pd)$encoding$x$bin
  expect_equal(bin$step, diff(bins_of(pd))[1] * 86400000)
  dt <- data.frame(
    at = as.POSIXct("2020-01-01", tz = "UTC") + 3600 * c(0, 1.5, 3, 7, 7.2, 12)
  )
  pt <- vplot(dt) |> mark_histogram(x = at, bins = 4)
  bin <- spec_to_vegalite(pt)$encoding$x$bin
  expect_equal(bin$step, diff(bins_of(pt))[1] * 1000)
  # each reads back as a histogram of the same bins and counts
  for (q in list(p, h, p2, pd, pt)) {
    vl <- spec_to_vegalite(q)
    back <- expect_no_warning(spec_from_vegalite(vl))
    aes <- if (identical(q, h)) "y" else "x"
    expect_equal(bins_of(back, aes), bins_of(q, aes))
    expect_identical(
      .build_panels(back)$panels[[1]]$resolved[[1]]$values$count,
      .build_panels(q)$panels[[1]]$resolved[[1]]$values$count
    )
    expect_identical(spec_to_vegalite(back), vl)
  }
  # a stacked histogram has a bar per bin and group, on the same bins
  stacked <- vplot(transform(d, h = rep(c("u", "v"), 4))) |>
    mark_histogram(x = a, fill = h, bins = 6)
  vl <- expect_no_warning(spec_to_vegalite(stacked))
  e <- unique(bins_of(stacked))
  expect_equal(unlist(vl$encoding$x$bin$extent), range(e))
  expect_equal(vl$encoding$x$bin$step, diff(sort(e))[1])
  # Vega-Lite's bins are closed on the left, and so are imported ones: a
  # histogram closed on the left keeps its counts, values on an edge too
  edge <- data.frame(a = c(0, 1, 2, 2, 3))
  left <- vplot(edge) |>
    mark_histogram(x = a, binwidth = 1, boundary = 0, closed = "left")
  back <- spec_from_vegalite(spec_to_vegalite(left))
  expect_identical(back@layers[[1]]@stat_params$closed, "left")
  expect_identical(
    .build_panels(back)$panels[[1]]$resolved[[1]]$values$count,
    .build_panels(left)$panels[[1]]$resolved[[1]]$values$count
  )
  # bins Vega-Lite cannot take keep its own, reported
  expect_warning(
    vl <- spec_to_vegalite(
      vplot(d) |> mark_histogram(x = a, breaks = c(0, 1, 5, 10))
    ),
    "histogram bins (uneven breaks)",
    fixed = TRUE
  )
  expect_true(vl$encoding$x$bin)
  expect_warning(
    vl <- spec_to_vegalite(
      vplot(d) |> mark_histogram(x = a, bins = 5) |> scale_x_log10()
    ),
    "histogram bins (on a transformed axis)",
    fixed = TRUE
  )
  expect_true(vl$encoding$x$bin)
  free <- vplot(transform(d, g = rep(c("p", "q"), each = 4))) |>
    mark_histogram(x = a, bins = 3) |>
    facet_wrap(~g, scales = "free_x")
  expect_warning(
    vl <- spec_to_vegalite(free),
    "histogram bins (per facet panel)",
    fixed = TRUE
  )
  expect_true(vl$spec$encoding$x$bin)
  # Vega-Lite's bins are closed on the left: a value on an inner edge of
  # bins closed on the right is reported
  edge <- data.frame(a = c(0, 1, 2, 2, 3))
  expect_warning(
    spec_to_vegalite(
      vplot(edge) |> mark_histogram(x = a, binwidth = 1, boundary = 0)
    ),
    "closed on the right",
    fixed = TRUE
  )
  expect_no_warning(spec_to_vegalite(
    vplot(edge) |>
      mark_histogram(x = a, binwidth = 1, boundary = 0, closed = "left")
  ))
})

test_that("a frequency polygon exports the bins vellumplot draws", {
  d <- data.frame(
    x = c(1, 2, 2, 3, 3, 4, 5, 6),
    g = rep(c("u", "v"), 4),
    day = as.Date("2020-01-01") + 3 * c(1, 2, 2, 3, 3, 4, 5, 6)
  )
  bin <- list(extent = c(0.5, 6.5), step = 1, nice = FALSE)
  for (p in list(
    vplot(d) |> mark_freqpoly(x = x, binwidth = 1),
    vplot(d) |> mark_freqpoly(x = x, binwidth = 1, color = g)
  )) {
    vl <- expect_no_warning(spec_to_vegalite(p))
    expect_identical(vl$transform[[1]]$bin, bin)
    expect_identical(
      vl$encoding$x[c("field", "type")],
      list(
        field = "x",
        type = "quantitative"
      )
    )
    expect_identical(vl$encoding$y$field, "count")
    back <- spec_from_vegalite(vl)
    expect_true(back@layers[[1]]@stat_params$pad)
    expect_identical(spec_to_vegalite(back), vl)
  }
  vl <- spec_to_vegalite(vplot(d) |> mark_freqpoly(y = x, binwidth = 1))
  expect_identical(vl$transform[[1]]$bin, bin)
  expect_identical(vl$encoding$x$field, "count")
  # a vertical line joins its bins in their order, not its counts'
  expect_identical(vl$encoding$order, list(field = "x", type = "quantitative"))
  expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
  # a date's bins in epoch milliseconds, on the channel
  vl <- spec_to_vegalite(vplot(d) |> mark_freqpoly(x = day, binwidth = 3))
  expect_identical(vl$encoding$x$bin$step, 3 * 86400000)
  expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
  validate <- vegalite_validator()
  expect_true(validate(spec_to_vegalite(
    vplot(d) |> mark_freqpoly(x = x, binwidth = 1, color = g),
    json = TRUE
  )))
})

test_that("a frequency polygon's empty bins export at zero", {
  d <- data.frame(v = c(1, 1, 2, 5, 5, 6), f = c("a", "b", "a", "b", "a", "b"))
  vl <- spec_to_vegalite(vplot(d) |> mark_freqpoly(x = v, binwidth = 1))
  tr <- vl$transform
  expect_identical(
    vapply(tr, function(t) names(t)[1], ""),
    c("bin", "aggregate", "calculate", "impute", "calculate")
  )
  # every bin number from the padding bin before the first to the one after
  # the last is imputed as a count of 0
  expect_identical(tr[[4]]$keyvals, list(start = -1L, stop = 7L, step = 1L))
  expect_identical(tr[[4]]$value, 0L)
  expect_identical(tr[[5]]$as, "v")
  # a facet's panels count their bins apart
  vl <- spec_to_vegalite(
    vplot(d) |> mark_freqpoly(x = v, binwidth = 1) |> facet_wrap(~f)
  )
  expect_identical(
    vl$transform[[2]]$groupby,
    list(
      "vellumplot_freqpoly_bin",
      "f"
    )
  )
  expect_identical(vl$transform[[4]]$groupby, list("f"))
  expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
  # a weight is summed
  w <- spec_to_vegalite(
    vplot(cbind(d, w = 1:6)) |> mark_freqpoly(x = v, weight = w, binwidth = 1)
  )
  expect_identical(
    w$transform[[2]]$aggregate,
    list(list(op = "sum", field = "w", as = "count"))
  )
  # fields with a dot are escaped in the groups, as in a channel
  dot <- data.frame(my.v = d$v, my.g = d$f)
  vl <- spec_to_vegalite(
    vplot(dot) |> mark_freqpoly(x = my.v, color = my.g, binwidth = 1)
  )
  expect_identical(
    vl$transform[[2]]$groupby,
    list(
      "vellumplot_freqpoly_bin",
      "my\\.g"
    )
  )
  expect_identical(vl$transform[[4]]$groupby, list("my\\.g"))
  expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
  # over dates the bins stay on the channel, and an empty one is reported
  dd <- data.frame(day = as.Date("2020-01-01") + c(1, 1, 2, 5, 5, 6))
  expect_warning(
    spec_to_vegalite(vplot(dd) |> mark_freqpoly(x = day, binwidth = 1)),
    "frequency polygon over dates"
  )
  # an empty bin is one inside a group's own line: the padding bins where
  # one group's line ends and the next one's starts are not
  dg <- data.frame(
    day = as.Date("2020-01-01") + c(1, 2, 3, 1, 2, 3),
    g = rep(c("a", "b"), each = 3)
  )
  expect_no_warning(spec_to_vegalite(
    vplot(dg) |> mark_freqpoly(x = day, color = g, binwidth = 1)
  ))
})

test_that("mark_ecdf() exports as the transforms that compute its steps", {
  d <- data.frame(
    x = c(1, 2, 2, 3, 4, 4, 5, 6),
    g = rep(c("u", "v"), each = 4),
    w = 1:8
  )
  kinds <- function(vl) vapply(vl$transform, function(t) names(t)[1], "")
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(d) |> mark_ecdf(x = x, color = g)
  ))
  expect_identical(
    kinds(vl),
    c(
      "filter",
      "joinaggregate",
      "window",
      "calculate",
      "joinaggregate",
      "calculate",
      "flatten",
      "calculate",
      "calculate",
      "window"
    )
  )
  # a running count over each group's sorted values, ties included, over
  # the group's size
  win <- vl$transform[[3]]
  expect_identical(
    win$window[[1]],
    list(op = "count", as = "vellumplot_ecdf_upto")
  )
  expect_identical(win$sort, list(list(field = "x", order = "ascending")))
  expect_identical(win$groupby, list("g"))
  expect_identical(vl$mark$interpolate, "step-after")
  expect_identical(
    vl$encoding$y[c("field", "type")],
    list(field = "ecdf", type = "quantitative")
  )
  expect_identical(vl$encoding$order$field, "vellumplot_ecdf_order")
  # the padding reaches the layer's extent, per panel on a free axis
  expect_null(vl$transform[[5]]$groupby)
  free <- spec_to_vegalite(
    vplot(d) |> mark_ecdf(x = x) |> facet_wrap(~g, scales = "free_x")
  )
  expect_identical(free$transform[[5]]$groupby, list("g"))
  # a weight is summed; along y the step rises vertically first; unpadded,
  # no padding rows are added
  wt <- spec_to_vegalite(vplot(d) |> mark_ecdf(x = x, weight = w))
  expect_identical(
    wt$transform[[3]]$joinaggregate[[1]],
    list(op = "sum", field = "w", as = "vellumplot_ecdf_total")
  )
  fl <- spec_to_vegalite(vplot(d) |> mark_ecdf(y = x, pad = FALSE))
  expect_identical(fl$mark$interpolate, "step-before")
  expect_identical(fl$encoding$x$field, "ecdf")
  expect_false("flatten" %in% kinds(fl))
  # each reads back as the same ECDF
  for (q in list(vl, free, wt, fl)) {
    back <- expect_no_warning(spec_from_vegalite(q))
    expect_identical(back@layers[[1]]@stat, "ecdf")
    expect_identical(spec_to_vegalite(back), q)
  }
  # a field the computed ones would overwrite keeps the stat reported
  expect_warning(
    spec_to_vegalite(vplot(data.frame(ecdf = 1:3)) |> mark_ecdf(x = ecdf)),
    "stat 'ecdf'",
    fixed = TRUE
  )
  validate <- vegalite_validator()
  for (p in list(
    vplot(d) |> mark_ecdf(x = x, color = g),
    vplot(d) |> mark_ecdf(y = x, weight = w) |> facet_wrap(~g)
  )) {
    expect_true(validate(spec_to_vegalite(p, json = TRUE)))
  }
})

test_that("a weighted frequency polygon round-trips with its weight", {
  d <- data.frame(v = c(1.2, 1.4, 2.3, 5.1, 5.6, 6.2), w = 1:6)
  counts <- function(p) {
    RL <- suppressWarnings(.build_panels(p))$panels[[1]]$resolved[[1]]
    RL$values[c("x", "y")]
  }
  for (p in list(
    vplot(d) |> mark_freqpoly(x = v, weight = w, binwidth = 1),
    vplot(d) |> mark_freqpoly(y = v, weight = w, binwidth = 1)
  )) {
    vl <- spec_to_vegalite(p)
    back <- spec_from_vegalite(vl, data = d)
    expect_true("weight" %in% names(back@layers[[1]]@encoding))
    expect_identical(spec_to_vegalite(back), vl)
    expect_equal(counts(back), counts(p))
  }
})

test_that("a line with a binned colour does not import as a weighted frequency polygon", {
  d <- data.frame(x = 1:4, w = c(1, 2, 3, 4), c = c(1, 5, 9, 13))
  vl <- list(
    mark = "line",
    encoding = list(
      x = list(field = "x", type = "quantitative"),
      y = list(aggregate = "sum", field = "w", type = "quantitative"),
      color = list(field = "c", type = "quantitative", bin = TRUE)
    )
  )
  back <- spec_from_vegalite(vl, data = d)
  expect_false("weight" %in% names(back@layers[[1]]@encoding))
})

test_that("a frequency polygon's tooltip of its count keeps the empty bins", {
  d <- data.frame(v = c(1.2, 1.4, 2.3, 4.1, 4.6, 5.2))
  vl <- suppressWarnings(spec_to_vegalite(
    vplot(d) |> mark_freqpoly(x = v, binwidth = 1, tooltip = after_stat(count))
  ))
  # the count is the aggregate's output, not a group
  expect_identical(vl$transform[[2]]$groupby, list("vellumplot_freqpoly_bin"))
  expect_identical(
    vl$transform[[4]]$keyvals,
    list(start = -1L, stop = 6L, step = 1L)
  )
  expect_identical(vl$encoding$tooltip[[1]]$field, "count")
})

test_that("a counted bar or histogram drops a tooltip that varies within a bar", {
  d <- data.frame(
    v = c(1.2, 1.4, 2.3, 4.1, 4.6, 5.2),
    g = c("a", "a", "b", "b", "c", "c"),
    k = c("p", "p", "q", "q", "r", "r"),
    u = letters[1:6]
  )
  for (p in list(
    vplot(d) |> mark_bar(x = g, tooltip = u),
    vplot(d) |> mark_histogram(x = v, binwidth = 1, tooltip = u)
  )) {
    expect_warning(
      vl <- spec_to_vegalite(p),
      "tooltip (varies within an aggregated element)",
      fixed = TRUE
    )
    expect_null(vl$encoding$tooltip)
  }
  # constant within each bar: kept
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(d) |> mark_bar(x = g, tooltip = k)
  ))
  expect_identical(vl$encoding$tooltip$field, "k")
})

test_that("a frequency polygon's tooltip is dropped when it varies within a line and kept when constant", {
  d <- data.frame(
    v = c(1.2, 1.4, 2.3, 4.1, 4.6, 5.2),
    g = c("a", "b", "c", "a", "b", "c"),
    k = rep(c("p", "q"), each = 3)
  )
  # varying: Vega-Lite would group by it and draw one zig-zag line
  expect_warning(
    vl <- spec_to_vegalite(
      vplot(d) |> mark_freqpoly(x = v, tooltip = g, binwidth = 1)
    ),
    "tooltip \\(varies within an aggregated element\\)"
  )
  expect_null(vl$encoding$tooltip)
  expect_identical(vl$transform[[2]]$groupby, list("vellumplot_freqpoly_bin"))
  expect_null(vl$transform[[4]]$groupby)
  # constant within each line: it joins the groups, so its value survives
  # the aggregate
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(d) |> mark_freqpoly(x = v, color = k, tooltip = k, binwidth = 1)
  ))
  expect_identical(vl$encoding$tooltip$field, "k")
  expect_identical(
    vl$transform[[2]]$groupby,
    list("vellumplot_freqpoly_bin", "k")
  )
  expect_identical(vl$transform[[4]]$groupby, list("k"))
  expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
})

test_that("a box plot with a fill alone keeps its grey20 outlines in Vega-Lite", {
  d <- data.frame(g = rep(c("a", "b"), each = 5), v = c(1:5, 3:7))
  for (p in list(
    vplot(d) |> mark_boxplot(x = g, y = v, fill = g),
    vplot(d) |> mark_boxplot(x = g, y = v, fill = "red")
  )) {
    vl <- expect_no_warning(spec_to_vegalite(p))
    # Vega-Lite would draw no outline and a white median
    expect_identical(vl$encoding$stroke, list(value = "#333333"))
    expect_identical(vl$mark$median, list(color = "transparent"))
    # the outliers are solid grey20 dots, where Vega-Lite would draw rings
    # and drop the colour encoding
    expect_identical(vl$mark$outliers, list(filled = TRUE, fill = "#333333"))
    # the outline reads back as the box plot's own colour
    back <- expect_no_warning(spec_from_vegalite(vl))
    expect_false("color" %in% names(back@layers[[1]]@params))
    expect_identical(spec_to_vegalite(back), vl)
  }
  # a box plot with neither keeps its white boxes outlined in grey20 as
  # mark properties, with no stroke encoding
  plain <- spec_to_vegalite(vplot(d) |> mark_boxplot(x = g, y = v))
  expect_null(plain$encoding$stroke)
  expect_identical(plain$mark$median, list(color = "#333333"))
  validate <- vegalite_validator()
  expect_true(validate(spec_to_vegalite(p, json = TRUE)))
})

test_that("a box plot sets its groups side by side on the offset channel", {
  d <- data.frame(
    g = rep(c("a", "b"), each = 6),
    f = rep(c("u", "v"), 6),
    v = c(1:6, 3:8)
  )
  # vellumplot sets a box plot's groups side by side at any position;
  # Vega-Lite's boxplot does so on xOffset, as a bar does
  for (pos in c("identity", "dodge2")) {
    vl <- spec_to_vegalite(
      vplot(d) |> mark_boxplot(x = g, y = v, fill = f, position = pos)
    )
    expect_identical(vl$encoding$xOffset, list(field = "f", type = "nominal"))
  }
  # up a discrete y, its first group lowest
  vl <- spec_to_vegalite(vplot(d) |> mark_boxplot(x = v, y = g, fill = f))
  expect_identical(vl$encoding$yOffset$field, "f")
  expect_true(vl$encoding$yOffset$scale$reverse)
  # one box per band (filled by the band's own field) is not offset
  vl <- spec_to_vegalite(vplot(d) |> mark_boxplot(x = g, y = v, fill = g))
  expect_null(vl$encoding$xOffset)
  validate <- vegalite_validator()
  expect_true(validate(spec_to_vegalite(
    vplot(d) |> mark_boxplot(x = g, y = v, fill = f),
    json = TRUE
  )))
})

test_that("a box plot whose outliers Vega-Lite fills in another colour is reported", {
  d <- data.frame(
    g = rep(c("a", "b"), each = 5),
    h = rep(c("u", "v"), 5),
    v = c(1:5, 3:7, 20)[1:10]
  )
  # vellumplot draws the outliers in the colour; Vega-Lite fills them in
  # the fill
  for (q in list(
    vplot(d) |> mark_boxplot(x = g, y = v, fill = g, color = h),
    vplot(d) |> mark_boxplot(x = g, y = v, fill = "white", color = g)
  )) {
    expect_warning(spec_to_vegalite(q), "box plot outlier colour")
  }
  # one field on both, or a constant colour, fills them in the colour
  for (q in list(
    vplot(d) |> mark_boxplot(x = g, y = v, fill = g, color = g),
    vplot(d) |> mark_boxplot(x = g, y = v, fill = g, color = "black"),
    vplot(d) |> mark_boxplot(x = g, y = v, color = g)
  )) {
    expect_no_warning(spec_to_vegalite(q))
  }
})

test_that("a jittered position is reported", {
  d <- data.frame(a = c(1, 2, 3), b = c(2, 5, 3))
  for (pos in list("jitter", position_jitter(width = 0.2, seed = 1))) {
    expect_warning(
      vl <- spec_to_vegalite(
        vplot(d) |> mark_point(x = a, y = b, position = pos)
      ),
      "position 'jitter'"
    )
    expect_identical(vl$encoding$x$field, "a")
  }
})

test_that("a sina spread is reported", {
  d <- data.frame(g = rep(c("a", "b"), each = 3), v = c(1:3, 2:4))
  expect_warning(
    spec_to_vegalite(
      vplot(d) |> mark_point(x = g, y = v, position = position_sina())
    ),
    "position 'sina'"
  )
})

test_that("a box plot with a colour and no fill exports white boxes outlined in it", {
  d <- data.frame(g = rep(c("a", "b"), each = 5), v = c(1:5, 3:7))
  p <- vplot(d) |> mark_boxplot(x = g, y = v, color = g)
  vl <- spec_to_vegalite(p)
  # Vega-Lite fills the boxes with a colour encoding: the boxes' white fill
  # outranks it, and the colour maps to the outlines, whiskers and median
  # through `stroke`, which draws no second legend
  expect_identical(vl$mark$box, list(fill = "#FFFFFF"))
  expect_identical(vl$mark$median, list(color = "transparent"))
  expect_identical(vl$mark$outliers, list(filled = TRUE))
  expect_identical(vl$encoding$stroke$field, "g")
  expect_true("legend" %in% names(vl$encoding$stroke))
  expect_null(vl$encoding$stroke$legend)
  expect_identical(vl$encoding$color$field, "g")
  # a constant colour too
  red <- spec_to_vegalite(vplot(d) |> mark_boxplot(x = g, y = v, color = "red"))
  expect_identical(red$mark$box, list(fill = "#FFFFFF"))
  expect_identical(red$encoding$stroke, list(value = "#FF0000"))
  # a fill, mapped or set, fills the boxes as vellumplot does, and the
  # colour outlines them
  # (Vega-Lite fills the outliers grey80 beside the constant fill, which is
  # reported)
  out <- expect_no_warning(spec_to_vegalite(
    vplot(d) |> mark_boxplot(x = g, y = v, color = g, fill = g)
  ))
  expect_null(out$mark$box)
  expect_identical(out$encoding$stroke$field, "g")
  expect_warning(
    out <- spec_to_vegalite(
      vplot(d) |> mark_boxplot(x = g, y = v, color = g, fill = "grey80")
    ),
    "box plot outlier colour"
  )
  expect_null(out$mark$box)
  expect_identical(out$encoding$stroke$field, "g")
  # beside a fill, the colour of the outlines, whiskers and median is the
  # stroke, and reads back as the colour
  # (the outliers of a mapped colour beside a constant fill are reported)
  outlier_note <- c(FALSE, FALSE, TRUE)
  qs <- list(
    vplot(d) |> mark_boxplot(x = g, y = v, fill = "red", color = "blue"),
    vplot(d) |> mark_boxplot(x = g, y = v, fill = g, color = "black"),
    vplot(d) |> mark_boxplot(x = g, y = v, fill = "white", color = g)
  )
  for (k in seq_along(qs)) {
    q <- qs[[k]]
    if (outlier_note[k]) {
      expect_warning(
        out <- spec_to_vegalite(q),
        "box plot outlier colour"
      )
    } else {
      out <- expect_no_warning(spec_to_vegalite(q))
    }
    expect_null(out$mark$box)
    expect_false(is.null(out$encoding$stroke))
    # the median is a line in the stroke, not Vega-Lite's white tick
    expect_identical(out$mark$median, list(color = "transparent"))
    # the outliers are filled, in a constant stroke where there is one
    expect_true(out$mark$outliers$filled)
    expect_identical(
      out$mark$outliers[["fill"]],
      out$encoding$stroke[["value"]]
    )
    back <- expect_no_warning(spec_from_vegalite(out))
    if (outlier_note[k]) {
      expect_warning(
        out2 <- spec_to_vegalite(back),
        "box plot outlier colour"
      )
    } else {
      out2 <- expect_no_warning(spec_to_vegalite(back))
    }
    expect_identical(out2, out)
  }
  out <- spec_to_vegalite(
    vplot(d) |> mark_boxplot(x = g, y = v, fill = "red", color = "blue")
  )
  expect_identical(out$encoding$color, list(value = "#FF0000"))
  expect_identical(out$encoding$stroke, list(value = "#0000FF"))
  back <- spec_from_vegalite(out)
  expect_identical(
    back@layers[[1]]@params[c("fill", "color")],
    list(fill = "#FF0000", color = "#0000FF")
  )
  out <- spec_to_vegalite(
    vplot(d) |> mark_boxplot(x = g, y = v, fill = g, color = "black")
  )
  expect_identical(out$encoding$color$field, "g")
  expect_identical(out$encoding$stroke, list(value = "#000000"))
  # the import reads it back as the colour it came from
  back <- spec_from_vegalite(vl)
  expect_identical(names(back@layers[[1]]@encoding), c("x", "y", "color"))
  expect_identical(spec_to_vegalite(back), vl)
  # a Vega-Lite box plot's colour fills its boxes: vellumplot's fill, so a
  # filled box plot round-trips filled
  for (q in list(
    vplot(d) |> mark_boxplot(x = g, y = v, fill = g),
    vplot(d) |> mark_boxplot(x = g, y = v, fill = "grey80")
  )) {
    out <- spec_to_vegalite(q)
    back <- spec_from_vegalite(out)
    expect_null(back@layers[[1]]@encoding$color)
    expect_null(back@layers[[1]]@params$color)
    expect_identical(spec_to_vegalite(back), out)
  }
  hand <- list(
    data = list(values = list(list(g = "a", v = 1), list(g = "b", v = 2))),
    mark = "boxplot",
    encoding = list(
      x = list(field = "g", type = "nominal"),
      y = list(field = "v", type = "quantitative"),
      color = list(field = "g", type = "nominal")
    )
  )
  expect_identical(
    names(spec_from_vegalite(hand)@layers[[1]]@encoding),
    c("x", "y", "fill")
  )
})

test_that("a histogram's top value stays in its last bin in Vega", {
  # 1.05 - 1 is a little over 0.05, so Vega would count two bins between
  # 1 and 1.05 and put 1.05 in the second, past the end
  p <- vplot(data.frame(x = c(1, 1.05))) |> mark_histogram(x = x, bins = 1)
  bin <- spec_to_vegalite(p)$encoding$x$bin
  expect_identical(bin$step, 0.05)
  expect_identical(bin$extent[[1]], 1)
  n <- ceiling((bin$extent[[2]] - bin$extent[[1]]) / bin$step)
  expect_identical(n, 1)
  expect_gte(bin$extent[[1]] + n * bin$step, 1.05)
  # the axis still ends at the top edge, and the import leaves that out
  vl <- spec_to_vegalite(p)
  expect_identical(vl$encoding$x$scale$domain, c(1, 1.05))
  back <- spec_from_vegalite(vl)
  expect_length(back@scales, 0L)
  expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
})

test_that("a count on a mark other than a bar still imports as binned", {
  vl <- list(
    mark = "point",
    encoding = list(
      x = list(field = "mpg", type = "quantitative"),
      y = list(aggregate = "count")
    )
  )
  expect_identical(
    spec_from_vegalite(vl, data = mtcars)@layers[[1]]@stat,
    "bin"
  )
})

test_that("a pie or donut exports as a Vega-Lite arc and imports back", {
  d <- data.frame(part = c("a", "b", "c"), n = c(3, 5, 2))
  svg_of <- function(p) {
    gsub("vl[0-9a-f]{8}", "", vellum::vl_scene_svg(as_vellum_scene(p)))
  }
  # the values stack on theta (its range runs backwards, so the first level
  # ends at twelve o'clock, as vellumplot draws it), the fill is the colour,
  # and the polar coordinate needs no note
  p <- vplot(d) |> mark_pie(value = n, fill = part)
  vl <- expect_no_warning(spec_to_vegalite(p))
  expect_identical(vl$mark$type, "arc")
  expect_identical(vl$encoding$theta$field, "n")
  expect_identical(vl$encoding$theta$type, "quantitative")
  expect_equal(vl$encoding$theta$scale$range, c(2 * pi, 0))
  expect_identical(vl$encoding$color$field, "part")
  expect_null(vl$encoding$x)
  expect_null(vl$mark$innerRadius)
  # it reads back as the pie it came from
  back <- expect_no_warning(spec_from_vegalite(vl))
  expect_identical(spec_to_vegalite(back), vl)
  expect_identical(svg_of(back), svg_of(p))
  expect_identical(back@coord@kind, "polar")
  # a donut's hole, an outline, a start and a direction, and levels in an
  # order of their own, which stack in that order
  f <- transform(d, part = factor(part, levels = c("c", "a", "b")))
  for (q in list(
    vplot(d) |> mark_donut(value = n, fill = part, inner_radius = 0.4),
    vplot(d) |> mark_pie(value = n, fill = part, color = "white"),
    vplot(d) |>
      mark_pie(value = n, fill = part) |>
      coord_polar(theta = "y", start = pi / 2, direction = -1),
    vplot(f) |> mark_pie(value = n, fill = part)
  )) {
    vl <- expect_no_warning(spec_to_vegalite(q))
    back <- expect_no_warning(spec_from_vegalite(vl))
    expect_identical(spec_to_vegalite(back), vl)
    expect_identical(svg_of(back), svg_of(q))
  }
  donut <- spec_to_vegalite(
    vplot(d) |> mark_donut(value = n, fill = part, inner_radius = 0.4)
  )
  expect_identical(
    donut$mark$innerRadius,
    list(expr = "0.4 * min(width, height) / 2")
  )
  # a Vega-Lite arc of its own stacks the first level clockwise from twelve
  # o'clock: vellumplot's pie the other way round
  hand <- list(
    data = list(
      values = list(
        list(part = "a", n = 3),
        list(part = "b", n = 5)
      )
    ),
    mark = "arc",
    encoding = list(
      theta = list(field = "n", type = "quantitative"),
      color = list(field = "part", type = "nominal")
    )
  )
  back <- expect_no_warning(spec_from_vegalite(hand))
  expect_identical(back@coord@direction, -1)
  expect_true(isTRUE(back@layers[[1]]@stat_params$pie))
  ordered <- spec_to_vegalite(vplot(f) |> mark_pie(value = n, fill = part))
  expect_identical(ordered$encoding$order$field, "vellumplot_pie_order")
  expect_identical(
    ordered$transform[[1]],
    list(
      calculate = "indexof(['c','a','b'], datum['part'])",
      as = "vellumplot_pie_order"
    )
  )
})

test_that("a Vega-Lite arc draws each slice where vellumplot draws it", {
  # each slice's middle, in degrees clockwise from twelve o'clock, as
  # vellumplot draws it (from its SVG paths) and as Vega-Lite would: its
  # stack (in the order field's order, else the field's ascending order)
  # spread over the theta scale's range
  drawn <- function(p) {
    svg <- vellum::vl_scene_svg(as_vellum_scene(p))
    # the slices, not the legend's keys
    svg <- strsplit(svg, 'data-vellum-panel="legend"', fixed = TRUE)[[1]][1]
    paths <- regmatches(
      svg,
      gregexpr('<path d="[^"]*" fill="#[0-9a-f]{6}"', svg)
    )[[1]]
    lv <- .build_panels(p)$scales$fill
    col <- stats::setNames(as.character(lv$levels), tolower(lv$colors))
    out <- numeric()
    for (pth in paths) {
      fill <- sub('.*fill="(#[0-9a-f]{6})"', "\\1", pth)
      if (!fill %in% names(col)) {
        next
      }
      num <- as.numeric(regmatches(pth, gregexpr("-?[0-9.]+", pth))[[1]])
      xy <- matrix(
        num[seq_len(length(num) - length(num) %% 2)],
        ncol = 2,
        byrow = TRUE
      )
      key <- paste(xy[, 1], xy[, 2])
      ctr <- xy[match(names(which.max(table(key))), key), ]
      rim <- xy[key != paste(ctr[1], ctr[2]), , drop = FALSE]
      th <- atan2(rim[, 1] - ctr[1], -(rim[, 2] - ctr[2]))
      out[col[[fill]]] <- atan2(mean(sin(th)), mean(cos(th)))
    }
    (out * 180 / pi) %% 360
  }
  vega_lite <- function(vl, data) {
    lv <- if (!is.null(vl$encoding$order)) {
      levels(factor(data$part))
    } else {
      sort(unique(as.character(data$part)))
    }
    v <- tapply(data$n, as.character(data$part), sum)[lv]
    rg <- vl$encoding$theta$scale$range %||% c(0, 2 * pi)
    at <- function(x) rg[1] + diff(rg) * x / sum(v)
    mid <- (at(cumsum(v) - v) + at(cumsum(v))) / 2
    stats::setNames((mid * 180 / pi) %% 360, lv)
  }
  d <- data.frame(part = c("a", "b", "c"), n = c(3, 5, 2))
  f <- transform(d, part = factor(part, levels = c("c", "a", "b")))
  for (data in list(d, f)) {
    for (start in c(0, pi / 2, -pi / 3)) {
      for (direction in c(1, -1)) {
        p <- vplot(data) |>
          mark_pie(value = n, fill = part) |>
          coord_polar(theta = "y", start = start, direction = direction)
        got <- drawn(p)
        want <- vega_lite(spec_to_vegalite(p), data)
        gap <- abs(((got[names(want)] - want) + 180) %% 360 - 180)
        # (the rim's points are not evenly spaced, so the measured middle
        # is a few degrees off; a misplaced slice is tens of degrees off)
        expect_true(all(gap < 5), info = paste(start, direction))
      }
    }
  }
})

test_that("a Vega-Lite arc's aggregate and radius import as a pie can draw them", {
  rows <- list(
    list(part = "a", n = 1),
    list(part = "a", n = 2),
    list(part = "b", n = 5)
  )
  arc <- function(theta, mark = "arc") {
    list(
      data = list(values = rows),
      mark = mark,
      encoding = list(
        theta = theta,
        color = list(field = "part", type = "nominal")
      )
    )
  }
  # a sum over each colour is the values stacked, which draw the same pie
  back <- expect_no_warning(spec_from_vegalite(arc(
    list(field = "n", type = "quantitative", aggregate = "sum")
  )))
  expect_identical(as_spec(back)$layers[[1]]$encoding$y$field, "n")
  expect_no_error(vellum::vl_scene_svg(as_vellum_scene(back)))
  # another aggregate has no column of values to draw
  expect_error(
    spec_from_vegalite(arc(list(aggregate = "count", type = "quantitative"))),
    "a count aggregate"
  )
  # a hole in pixels is its share of the radius, half the view's shorter
  # side (Vega-Lite's default view is 200 px square)
  holed <- arc(
    list(field = "n", type = "quantitative"),
    list(type = "arc", innerRadius = 40)
  )
  back <- expect_no_warning(spec_from_vegalite(holed))
  expect_identical(back@coord@rmin, 0.4)
  sized <- c(holed, list(width = 400, height = 250))
  expect_identical(spec_from_vegalite(sized)@coord@rmin, 40 / 125)
  # one as wide as the circle has no hole to draw: reported
  holed$mark$innerRadius <- 100
  expect_warning(spec_from_vegalite(holed), "mark.innerRadius", fixed = TRUE)
})

test_that("a box plot's after_stat() channels are left out of Vega-Lite with a note", {
  p <- vplot(mtcars) |>
    mark_boxplot(
      x = factor(cyl),
      y = mpg,
      fill = after_stat(middle),
      tooltip = after_stat(n)
    )
  expect_warning(
    v <- spec_to_vegalite(p),
    "encoding 'fill' \\(after_stat\\(middle\\)\\).*tooltip \\(after_stat\\(n\\)\\)"
  )
  expect_null(v$encoding$color)
  expect_null(v$encoding$fill)
  expect_null(v$encoding$tooltip)
})

test_that("a box plot's after_stat() fill paints no part of its Vega-Lite box", {
  base <- vplot(mtcars) |>
    mark_boxplot(x = factor(cyl), y = mpg, color = factor(am))
  with_fill <- vplot(mtcars) |>
    mark_boxplot(
      x = factor(cyl),
      y = mpg,
      color = factor(am),
      fill = after_stat(middle)
    )
  v0 <- suppressWarnings(spec_to_vegalite(base))
  w <- character()
  v1 <- withCallingHandlers(
    spec_to_vegalite(with_fill),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  expect_identical(v1$mark, v0$mark)
  expect_identical(v1$encoding, v0$encoding)
  expect_false(any(grepl("outlier colour", w)))
})

test_that("density, summary and count stats export as Vega-Lite transforms and aggregates", {
  d <- transform(mtcars, cyl = factor(cyl))
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(d) |> mark_line(x = mpg, colour = cyl, stat = "density", bw = 2)
  ))
  expect_identical(
    vl$transform[[1]],
    list(
      density = "mpg",
      groupby = list("cyl"),
      bandwidth = 2,
      as = list("mpg", "density")
    )
  )
  expect_identical(vl$encoding$y$field, "density")
  vl <- expect_no_warning(spec_to_vegalite(vplot(d) |> mark_density(x = mpg)))
  expect_identical(vl$transform[[1]]$density, "mpg")
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(d) |> mark_point(x = cyl, y = mpg, stat = "summary", fun = "median")
  ))
  expect_identical(vl$encoding$y$aggregate, "median")
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(d) |> mark_summary(x = cyl, y = mpg, fun = "mean")
  ))
  expect_identical(vl$encoding$y$aggregate, "mean")
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(d) |> mark_errorbar(x = cyl, y = mpg, stat = "summary")
  ))
  expect_identical(vl$mark$extent, "stderr")
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(d) |> mark_text(x = cyl, stat = "count", label = after_stat(count))
  ))
  expect_identical(vl$encoding$y$aggregate, "count")
  expect_identical(vl$encoding$text$aggregate, "count")
  # a summary Vega-Lite has no aggregate for is reported
  expect_warning(
    spec_to_vegalite(
      vplot(d) |> mark_point(x = cyl, y = mpg, stat = "summary", fun = "IQR")
    ),
    "stat 'summary'"
  )
  validate <- vegalite_validator()
  expect_true(validate(spec_to_vegalite(
    vplot(d) |> mark_line(x = mpg, colour = cyl, stat = "density"),
    json = TRUE
  )))
  expect_true(validate(spec_to_vegalite(
    vplot(d) |> mark_errorbar(x = cyl, y = mpg, stat = "summary"),
    json = TRUE
  )))
})

test_that("a summary function exports to Vega-Lite by name, its arguments reported as dropped", {
  d <- transform(mtcars, cyl = factor(cyl))
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(d) |> mark_summary(x = cyl, y = mpg, fun = median)
  ))
  expect_identical(vl$encoding$y$aggregate, "median")
  # Vega-Lite has no trimmed mean: the aggregate is a plain mean, and says so
  expect_warning(
    vl <- spec_to_vegalite(
      vplot(d) |> mark_summary(x = cyl, y = mpg, fun.args = list(trim = 0.2))
    ),
    "fun.args 'trim' of stat 'aggregate'"
  )
  expect_identical(vl$encoding$y$aggregate, "mean")
  # its aggregates skip missing values, as `na.rm = TRUE` does
  expect_no_warning(spec_to_vegalite(
    vplot(d) |> mark_summary(x = cyl, y = mpg, fun.args = list(na.rm = TRUE))
  ))
})

test_that("a grouped or faceted density exports per group and facet, unstacked", {
  d <- transform(mtcars, cyl = factor(cyl), am = factor(am))
  vl <- spec_to_vegalite(vplot(d) |> mark_density(x = mpg, fill = cyl))
  expect_identical(vl$transform[[1]]$groupby, list("cyl"))
  expect_true("stack" %in% names(vl$encoding$y))
  expect_null(vl$encoding$y$stack)
  vl <- spec_to_vegalite(
    vplot(d) |>
      mark_area(x = mpg, fill = cyl, stat = "density", position = "stack")
  )
  expect_false("stack" %in% names(vl$encoding$y))
  vl <- spec_to_vegalite(
    vplot(d) |>
      mark_line(x = mpg, colour = cyl, stat = "density") |>
      facet_wrap(~am)
  )
  expect_setequal(unlist(vl$transform[[1]]$groupby), c("cyl", "am"))
  validate <- vegalite_validator()
  expect_true(validate(spec_to_vegalite(
    vplot(d) |> mark_density(x = mpg, fill = cyl) |> facet_wrap(~am),
    json = TRUE
  )))
})

test_that("an annotate() rect exports as a Vega-Lite rect layer with its own data", {
  p <- cars_pts() |>
    annotate("rect", xmin = 2, xmax = 3, ymin = 10, ymax = 20, alpha = 0.2)
  vl <- expect_no_warning(spec_to_vegalite(p))
  rect <- vl$layer[[2]]
  expect_identical(rect$mark$type, "rect")
  expect_identical(rect$data$values[[1]]$xmin, 2)
  expect_identical(rect$encoding$x$field, "xmin")
  expect_identical(rect$encoding$x2$field, "xmax")
  expect_identical(rect$encoding$y2$field, "ymax")
  # it trains the shared x and y as the points do: off zero
  expect_false(rect$encoding$x$scale$zero)
  expect_false(rect$encoding$y$scale$zero)
  validate <- vegalite_validator()
  expect_true(validate(spec_to_vegalite(p, json = TRUE)))
})
