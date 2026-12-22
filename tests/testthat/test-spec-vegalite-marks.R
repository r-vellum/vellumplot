# spec_to_vegalite() / spec_from_vegalite(): Vega-Lite marks, bars and histograms, JSON output and the spec as a whole.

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
  # the padding bins at each end hold no data, so Vega-Lite, binning the
  # rows, has none to draw: the bins between them are exported
  for (p in list(
    vplot(d) |> mark_freqpoly(x = x, binwidth = 1),
    vplot(d) |> mark_freqpoly(x = x, binwidth = 1, color = g)
  )) {
    vl <- expect_no_warning(spec_to_vegalite(p))
    expect_identical(vl$encoding$x$bin, bin)
    expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
  }
  vl <- spec_to_vegalite(vplot(d) |> mark_freqpoly(y = x, binwidth = 1))
  expect_identical(vl$encoding$y$bin, bin)
  expect_identical(vl$encoding$x, list(aggregate = "count"))
  # a date's bins in epoch milliseconds
  vl <- spec_to_vegalite(vplot(d) |> mark_freqpoly(x = day, binwidth = 3))
  expect_identical(vl$encoding$x$bin$step, 3 * 86400000)
  expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
  validate <- vegalite_validator()
  expect_true(validate(spec_to_vegalite(
    vplot(d) |> mark_freqpoly(x = x, binwidth = 1),
    json = TRUE
  )))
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

test_that("a counted bar chart exports its count and orientation", {
  vl <- spec_to_vegalite(vplot(mtcars) |> mark_bar(x = cyl))
  expect_identical(vl$encoding$x$field, "cyl")
  expect_identical(vl$encoding$y$aggregate, "count")
  expect_null(vl$mark$orient)
  # mark_bar(y = ) counts along x, in horizontal bars
  vl <- spec_to_vegalite(vplot(mtcars) |> mark_bar(y = cyl))
  expect_identical(vl$encoding$y$field, "cyl")
  expect_identical(vl$encoding$x$aggregate, "count")
  expect_identical(vl$mark$orient, "horizontal")
})

test_that("bars along a discrete y export as horizontal", {
  d <- data.frame(g = c("a", "b"), v = c(3, 4))
  vl <- spec_to_vegalite(vplot(d) |> mark_bar(y = g, x = v))
  expect_identical(vl$mark$orient, "horizontal")
  expect_identical(vl$encoding$x$field, "v")
  expect_null(vl$encoding$x$aggregate)
  expect_null(spec_to_vegalite(vplot(d) |> mark_bar(x = g, y = v))$mark$orient)
})

test_that("stacked bars and areas export the level order vellumplot stacks in", {
  d <- data.frame(
    g = rep(c("a", "b"), each = 3),
    x = rep(1:3, 2),
    f = factor(rep(c("p", "q", "r"), 2), levels = c("q", "r", "p")),
    n = 1:6
  )
  # Vega-Lite stacks bars and areas in descending order of the field, which
  # puts the first level on top only when the levels ascend: levels in
  # another order stack by their position, the first on top
  order <- list(
    field = "vellumplot_stack_order",
    type = "quantitative",
    sort = "descending"
  )
  calc <- list(list(
    calculate = "indexof(['q','r','p'], datum['f'])",
    as = "vellumplot_stack_order"
  ))
  for (p in list(
    vplot(d) |> mark_bar(x = g, y = n, fill = f),
    vplot(d) |> mark_bar(y = g, x = n, fill = f),
    vplot(d) |> mark_area(x = x, y = n, fill = f)
  )) {
    vl <- spec_to_vegalite(p)
    expect_identical(vl$encoding$order, order)
    expect_identical(vl$transform, calc)
  }
  # levels already ascending, and bars that do not stack, need no order
  asc <- transform(d, f = as.character(f))
  for (p in list(
    vplot(asc) |> mark_bar(x = g, y = n, fill = f),
    vplot(d) |> mark_bar(x = g, y = n, fill = f, position = "dodge")
  )) {
    vl <- spec_to_vegalite(p)
    expect_null(vl$encoding$order)
    expect_null(vl$transform)
  }
  # the import leaves the computed order out
  vl <- spec_to_vegalite(vplot(d) |> mark_bar(x = g, y = n, fill = f))
  back <- expect_no_warning(spec_from_vegalite(vl))
  expect_identical(names(back@layers[[1]]@encoding), c("x", "y", "fill"))
  validate <- vegalite_validator()
  expect_true(validate(spec_to_vegalite(
    vplot(d) |> mark_bar(x = g, y = n, fill = f),
    json = TRUE
  )))
})

test_that("a reversed stack sorts its stacking order ascending", {
  d <- data.frame(
    g = rep(c("a", "b"), each = 2),
    f = rep(c("u", "v"), 2),
    n = 1:4
  )
  calc <- list(list(
    calculate = "indexof(['u','v'], datum['f'])",
    as = "vellumplot_stack_order"
  ))
  # the first level at the bottom: Vega-Lite stacks ascending orders from
  # the baseline, so even ascending levels need the computed order
  for (pos in list(
    position_stack(reverse = TRUE),
    position_fill(reverse = TRUE)
  )) {
    p <- vplot(d) |> mark_bar(x = g, y = n, fill = f, position = pos)
    vl <- spec_to_vegalite(p)
    expect_identical(
      vl$encoding$order,
      list(field = "vellumplot_stack_order", type = "quantitative")
    )
    expect_identical(vl$transform, calc)
    back <- expect_no_warning(spec_from_vegalite(vl))
    expect_true(back@layers[[1]]@stat_params$position_reverse)
    expect_identical(back@layers[[1]]@position, pos$type)
    expect_identical(spec_to_vegalite(back), vl)
  }
  # levels in another order keep their position, sorted the same way
  rev <- vplot(transform(d, f = factor(f, levels = c("v", "u")))) |>
    mark_bar(x = g, y = n, fill = f, position = position_stack(reverse = TRUE))
  vl <- spec_to_vegalite(rev)
  expect_null(vl$encoding$order$sort)
  expect_match(vl$transform[[1]]$calculate, "['v','u']", fixed = TRUE)
  expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
})

test_that("a missing fill group is last in the stacking order", {
  d <- data.frame(
    g = rep(c("a", "b"), each = 3),
    f = rep(c("u", "v", NA), 2),
    n = 1:6
  )
  # vellumplot stacks a missing group at the bottom (on top of a reversed
  # stack), which the computed order makes the last level, where indexof()
  # would make it -1
  calc <- paste0(
    "isValid(datum['f']) ? indexof(['u','v'], datum['f']) : 2"
  )
  for (pos in list("stack", position_stack(reverse = TRUE))) {
    vl <- spec_to_vegalite(
      vplot(d) |> mark_bar(x = g, y = n, fill = f, position = pos)
    )
    expect_identical(vl$transform[[1]]$calculate, calc)
    expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
  }
})

test_that("stacked levels in another order round-trip through Vega-Lite", {
  d <- data.frame(
    g = rep(c("a", "b"), each = 3),
    f = factor(rep(c("p", "q", "r"), 2), levels = c("q", "r", "p")),
    n = 1:6
  )
  vl <- spec_to_vegalite(vplot(d) |> mark_bar(x = g, y = n, fill = f))
  back <- spec_from_vegalite(vl)
  expect_identical(back@layers[[1]]@position, "stack")
  expect_identical(spec_to_vegalite(back), vl)
})

test_that("ungrouped bars sharing a band keep their position through Vega-Lite", {
  d <- data.frame(x = c("a", "a", "b"), y = c(1, 2, 3))
  # vellumplot stacks them by default, as Vega-Lite does, so the export
  # writes no stack and the import reads it back as a stack
  stacked <- vplot(d) |> mark_bar(x = x, y = y)
  vl <- spec_to_vegalite(stacked)
  expect_false("stack" %in% names(vl$encoding$y))
  expect_identical(spec_from_vegalite(vl)@layers[[1]]@position, "stack")
  # overlapping ones say so
  overlap <- vplot(d) |> mark_bar(x = x, y = y, position = "identity")
  vl <- spec_to_vegalite(overlap)
  expect_true("stack" %in% names(vl$encoding$y))
  expect_null(vl$encoding$y$stack)
  expect_identical(
    as_spec(spec_from_vegalite(vl))$layers[[1]]$position,
    as_spec(overlap)$layers[[1]]$position
  )
  # a count has one bar per band: nothing to stack, and nothing written
  vl <- spec_to_vegalite(vplot(d) |> mark_bar(x = x, position = "identity"))
  expect_identical(vl$encoding$y, list(aggregate = "count"))
})

test_that("a discrete y runs up from its first level, its dodge groups too", {
  d <- data.frame(g = c("a", "b", "a"), h = c("p", "p", "q"), v = c(1, 2, 3))
  vl <- spec_to_vegalite(
    vplot(d) |> mark_bar(y = g, x = v, fill = h, position = "dodge")
  )
  # Vega-Lite runs a band scale down from the top
  expect_true(vl$encoding$y$scale$reverse)
  expect_true(vl$encoding$yOffset$scale$reverse)
  expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
  # a discrete x is left as it is
  vl <- spec_to_vegalite(vplot(d) |> mark_bar(x = g, y = v))
  expect_null(vl$encoding$x$scale$reverse)
  validate <- vegalite_validator()
  expect_true(validate(spec_to_vegalite(
    vplot(d) |> mark_bar(y = g, x = v, fill = h, position = "dodge"),
    json = TRUE
  )))
})

test_that("a discrete y with no reverse imports top down, as Vega-Lite draws it", {
  # the y labels of a rendered plot, top down, panel by panel (left first)
  top_down <- function(p, levs = c("a", "b", "c", "d", "NA")) {
    svg <- plot_svg(p)
    tags <- regmatches(svg, gregexpr("<text[^>]*>[^<]*</text>", svg))[[1]]
    lab <- sub("<text[^>]*>([^<]*)</text>", "\\1", tags)
    num <- function(a) {
      as.numeric(sub(paste0('.* ', a, '="([-0-9.]+)".*'), "\\1", tags))
    }
    tx <- as.numeric(sub(".*matrix\\(1 0 0 1 ([-0-9.]+) .*", "\\1", tags))
    x <- num("x") + ifelse(is.na(tx), 0, tx)
    keep <- lab %in% levs
    lab[keep][order(round(x[keep]), num("y")[keep])]
  }
  vals <- list(
    list(g = "a", v = 1, f = "p"),
    list(g = "b", v = 2, f = "p"),
    list(g = "c", v = 3, f = "q"),
    list(g = "d", v = 4, f = "q")
  )
  vl <- list(
    data = list(values = vals),
    mark = "bar",
    encoding = list(
      y = list(field = "g", type = "nominal"),
      x = list(field = "v", type = "quantitative")
    )
  )
  # (the orders below are the ones Vega-Lite 5 draws these specs in)
  back <- expect_no_warning(spec_from_vegalite(vl))
  expect_identical(levels(back@data$g), c("d", "c", "b", "a"))
  expect_identical(top_down(back), c("a", "b", "c", "d"))
  # an ascending sort is the default; a descending one runs d to a
  asc <- vl
  asc$encoding$y$sort <- "ascending"
  expect_identical(top_down(spec_from_vegalite(asc)), c("a", "b", "c", "d"))
  desc <- vl
  desc$encoding$y$sort <- "descending"
  expect_identical(top_down(spec_from_vegalite(desc)), c("d", "c", "b", "a"))
  # a sort array is the order from the top
  arr <- vl
  arr$encoding$y$sort <- list("b", "a", "d", "c")
  expect_identical(top_down(spec_from_vegalite(arr)), c("b", "a", "d", "c"))
  # a one-value array puts that value on top; the values an array leaves
  # out follow in the data's order, as Vega-Lite sorts them
  one <- vl
  one$encoding$y$sort <- list("c")
  one$data$values <- vals[c(4, 2, 3, 1)]
  expect_identical(top_down(spec_from_vegalite(one)), c("c", "d", "b", "a"))
  one$encoding$y$sort <- "c"
  expect_identical(
    top_down(expect_no_warning(spec_from_vegalite(one))),
    c("c", "d", "b", "a")
  )
  arr$encoding$y$sort <- list("c", "a")
  arr$data$values <- vals[c(4, 2, 3, 1)]
  expect_identical(top_down(spec_from_vegalite(arr)), c("c", "a", "d", "b"))
  # a null sort is the data's order
  unsorted <- vl
  unsorted$data$values <- vals[c(2, 4, 1, 3)]
  unsorted$encoding$y["sort"] <- list(NULL)
  expect_identical(
    top_down(expect_no_warning(spec_from_vegalite(unsorted))),
    c("b", "d", "a", "c")
  )
  # two fields on y in two layers share one order over both
  two <- list(
    data = list(
      values = list(
        list(g = "b", h = "d", v = 1),
        list(g = "a", h = "c", v = 2)
      )
    ),
    layer = list(
      list(
        mark = "point",
        encoding = list(
          y = list(field = "g", type = "nominal"),
          x = list(field = "v", type = "quantitative")
        )
      ),
      list(
        mark = "point",
        encoding = list(
          y = list(field = "h", type = "nominal"),
          x = list(field = "v", type = "quantitative")
        )
      )
    )
  )
  expect_identical(top_down(spec_from_vegalite(two)), c("a", "b", "c", "d"))
  # a sort by another channel cannot be followed: reported, not reversed
  by_x <- vl
  by_x$encoding$y$sort <- "-x"
  expect_warning(back <- spec_from_vegalite(by_x), "sort of discrete y 'g'")
  expect_false(is.factor(back@data$g))
  # the scale's domain is the order from the top, as the y limits
  dom <- vl
  dom$encoding$y$scale <- list(domain = list("c", "a", "b", "d"))
  back <- spec_from_vegalite(dom)
  y <- Filter(function(s) identical(s$aesthetic, "y"), as_spec(back)$scales)
  expect_identical(y[[1]]$domain, c("d", "b", "a", "c"))
  expect_identical(top_down(back), c("c", "a", "b", "d"))
  # a null category keeps its band, on top, where Vega-Lite draws it
  nul <- vl
  nul$data$values[[2]]["g"] <- list(NULL)
  expect_identical(top_down(spec_from_vegalite(nul)), c("NA", "a", "c", "d"))
  # an independent y keeps each panel's own levels, top down
  free <- list(
    data = list(values = vals),
    facet = list(field = "f", type = "nominal"),
    spec = vl[c("mark", "encoding")],
    resolve = list(scale = list(y = "independent"))
  )
  expect_identical(
    top_down(spec_from_vegalite(free)),
    c("a", "b", "c", "d")
  )
  # a field on another channel too keeps that channel's order: the y
  # limits reverse instead
  coloured <- vl
  coloured$encoding$color <- list(field = "g", type = "nominal")
  back <- spec_from_vegalite(coloured)
  expect_false(is.factor(back@data$g))
  y <- Filter(function(s) identical(s$aesthetic, "y"), as_spec(back)$scales)
  expect_identical(y[[1]]$domain, c("d", "c", "b", "a"))
  # a reversed one, as the export writes it, keeps its order
  rev_y <- vl
  rev_y$encoding$y$scale <- list(reverse = TRUE)
  back <- spec_from_vegalite(rev_y)
  expect_false(is.factor(back@data$g))
  expect_identical(top_down(back), c("d", "c", "b", "a"))
})

test_that("a bar or area position exports as the stack of its value channel", {
  d <- data.frame(
    g = rep(c("a", "b"), each = 2),
    f = rep(c("u", "v"), 2),
    x = rep(1:2, each = 2),
    n = 1:4
  )
  bars <- function(position, ...) {
    vplot(d) |> mark_bar(x = g, y = n, fill = f, position = position, ...)
  }
  # a stack is Vega-Lite's default for grouped bars
  vl <- spec_to_vegalite(bars("stack"))
  expect_false("stack" %in% names(vl$encoding$y))
  # a fill stack normalises each stack to 1
  vl <- spec_to_vegalite(bars("fill"))
  expect_identical(vl$encoding$y$stack, "normalize")
  # overlapping bars do not stack
  vl <- spec_to_vegalite(bars("identity"))
  expect_true("stack" %in% names(vl$encoding$y))
  expect_null(vl$encoding$y$stack)
  expect_null(vl$encoding$xOffset)
  # dodged bars sit side by side in the band, in the fill's level order
  vl <- spec_to_vegalite(bars("dodge"))
  expect_true("stack" %in% names(vl$encoding$y))
  expect_null(vl$encoding$y$stack)
  expect_identical(vl$encoding$xOffset, list(field = "f", type = "nominal"))
  vl <- spec_to_vegalite(
    vplot(transform(d, f = factor(f, levels = c("v", "u")))) |>
      mark_bar(x = g, y = n, fill = f, position = "dodge")
  )
  expect_identical(vl$encoding$xOffset$sort, c("v", "u"))
  # a horizontal bar dodges on y
  vl <- spec_to_vegalite(
    vplot(d) |> mark_bar(y = g, x = n, fill = f, position = "dodge")
  )
  expect_null(vl$encoding$x$stack)
  expect_identical(vl$encoding$yOffset$field, "f")
  # a counted bar's stack is on its count, an area's on y
  vl <- spec_to_vegalite(
    vplot(d) |> mark_bar(x = g, fill = f, position = "fill")
  )
  expect_identical(
    vl$encoding$y,
    list(aggregate = "count", stack = "normalize")
  )
  vl <- spec_to_vegalite(
    vplot(d) |> mark_area(x = x, y = n, fill = f, position = "identity")
  )
  expect_true("stack" %in% names(vl$encoding$y))
  # ungrouped bars sharing a band overlap, where Vega-Lite would stack them
  vl <- spec_to_vegalite(vplot(d) |> mark_bar(x = g, y = n, position = "dodge"))
  expect_true("stack" %in% names(vl$encoding$y))
  expect_null(vl$encoding$y$stack)
  expect_null(vl$encoding$xOffset)
  # Vega-Lite offsets only on a discrete axis, and has no dodge width
  expect_warning(
    vl <- spec_to_vegalite(
      vplot(d) |> mark_bar(x = x, y = n, fill = f, position = "dodge")
    ),
    "position 'dodge'"
  )
  expect_null(vl$encoding$xOffset)
  expect_null(vl$encoding$y$stack)
  expect_warning(
    spec_to_vegalite(bars(position_dodge(width = 0.5))),
    "width"
  )
  # groups of another channel than the colour offset by it
  vl <- suppressWarnings(spec_to_vegalite(
    vplot(d) |> mark_bar(x = g, y = n, alpha = f, position = "dodge")
  ))
  expect_identical(vl$encoding$xOffset$field, "f")
  validate <- vegalite_validator()
  for (pos in c("stack", "fill", "identity", "dodge")) {
    expect_true(validate(spec_to_vegalite(bars(pos), json = TRUE)))
  }
})

test_that("a bar or area position imports from its stack and round-trips", {
  d <- data.frame(
    g = rep(c("a", "b"), each = 2),
    f = rep(c("u", "v"), 2),
    x = rep(1:2, each = 2),
    n = 1:4
  )
  plots <- list(
    stack = vplot(d) |> mark_bar(x = g, y = n, fill = f),
    fill = vplot(d) |> mark_bar(x = g, y = n, fill = f, position = "fill"),
    identity = vplot(d) |>
      mark_bar(x = g, y = n, fill = f, position = "identity"),
    dodge = vplot(d) |> mark_bar(x = g, y = n, fill = f, position = "dodge"),
    dodge = vplot(d) |> mark_bar(y = g, x = n, fill = f, position = "dodge"),
    fill = vplot(d) |> mark_area(x = x, y = n, fill = f, position = "fill"),
    identity = vplot(d) |>
      mark_area(x = x, y = n, fill = f, position = "identity")
  )
  for (i in seq_along(plots)) {
    vl <- spec_to_vegalite(plots[[i]])
    back <- expect_no_warning(spec_from_vegalite(vl))
    expect_identical(back@layers[[1]]@position, names(plots)[i])
    # the offset is the dodge, not a channel of its own
    expect_setequal(names(back@layers[[1]]@encoding), c("x", "y", "fill"))
    expect_identical(spec_to_vegalite(back), vl)
  }
  # Vega-Lite stacks grouped bars and areas with no stack, so they import
  # stacked; a stack Vega-Lite centres is reported
  vl <- list(
    data = list(values = list(list(g = "a", f = "u", n = 1))),
    mark = "bar",
    encoding = list(
      x = list(field = "g", type = "nominal"),
      y = list(field = "n", type = "quantitative", stack = "center"),
      color = list(field = "f", type = "nominal")
    )
  )
  expect_warning(back <- spec_from_vegalite(vl), "stack 'center'")
  expect_identical(back@layers[[1]]@position, "stack")
  vl$encoding$y$stack <- NULL
  expect_identical(spec_from_vegalite(vl)@layers[[1]]@position, "stack")
})

test_that("a counted bar chart round-trips through Vega-Lite", {
  for (p in list(
    vplot(mtcars) |> mark_bar(x = cyl),
    vplot(mtcars) |> mark_bar(y = cyl)
  )) {
    back <- spec_from_vegalite(spec_to_vegalite(p), data = mtcars)
    L <- back@layers[[1]]
    expect_identical(L@stat, "identity")
    expect_identical(names(L@encoding), names(p@layers[[1]]@encoding))
    expect_equal(d2_rects(back), d2_rects(p))
  }
  # a histogram's count still implies its bins
  h <- spec_from_vegalite(
    spec_to_vegalite(vplot(mtcars) |> mark_histogram(y = mpg)),
    data = mtcars
  )
  expect_identical(h@layers[[1]]@stat, "bin")
})

test_that("a Vega-Lite bar's orient imports as its orientation", {
  # two numeric axes: only `orient` says the bars run horizontal
  d <- data.frame(a = c(1, 2, 3), b = c(4, 6, 5))
  p <- vplot(d) |> mark_bar(x = b, y = a, orientation = "y")
  vl <- spec_to_vegalite(p)
  expect_identical(vl$mark$orient, "horizontal")
  back <- spec_from_vegalite(vl)
  expect_identical(back@layers[[1]]@stat_params$orientation, "y")
  expect_equal(d2_rects(back), d2_rects(p))
  expect_identical(spec_to_vegalite(back)$mark, vl$mark)
  # an explicit vertical orient keeps bars along a discrete y upright
  g <- data.frame(g = c("u", "v"), v = c(3, 4))
  back <- spec_from_vegalite(
    list(
      mark = list(type = "bar", orient = "vertical"),
      encoding = list(
        x = list(field = "v", type = "quantitative"),
        y = list(field = "g", type = "nominal")
      )
    ),
    data = g
  )
  expect_identical(back@layers[[1]]@stat_params$orientation, "x")
})

test_that("a Vega-Lite orient yields to an aggregate or pre-binned channel", {
  # Vega-Lite ignores `orient` when an aggregate on one axis (or a "binned"
  # field) fixes the direction, so the bars stay vertical here
  g <- data.frame(g = c("u", "v", "u"), w = c(1, 2, 3))
  counted <- list(
    mark = list(type = "bar", orient = "horizontal"),
    encoding = list(
      x = list(field = "g", type = "nominal"),
      y = list(aggregate = "count")
    )
  )
  back <- spec_from_vegalite(counted, data = g)
  expect_null(back@layers[[1]]@stat_params$orientation)
  expect_equal(d2_rects(back), d2_rects(vplot(g) |> mark_bar(x = g)))
  summed <- counted
  summed$encoding$y <- list(aggregate = "sum", field = "w")
  back <- spec_from_vegalite(summed, data = g)
  expect_null(back@layers[[1]]@stat_params$orientation)
  hist <- list(
    mark = list(type = "bar", orient = "horizontal"),
    encoding = list(
      x = list(field = "mpg", type = "quantitative", bin = TRUE),
      y = list(aggregate = "count")
    )
  )
  back <- spec_from_vegalite(hist, data = mtcars)
  expect_null(back@layers[[1]]@stat_params$orientation)
  # a pre-binned x fixes vertical bars too
  d <- data.frame(a = c(1, 2, 3), b = c(4, 6, 5))
  prebinned <- list(
    mark = list(type = "bar", orient = "horizontal"),
    encoding = list(
      x = list(field = "a", type = "quantitative", bin = "binned"),
      y = list(field = "b", type = "quantitative")
    )
  )
  back <- suppressWarnings(spec_from_vegalite(prebinned, data = d))
  expect_null(back@layers[[1]]@stat_params$orientation)
  # the mirror case: an aggregate on x makes the bars horizontal whatever
  # orient says
  mirrored <- list(
    mark = list(type = "bar", orient = "vertical"),
    encoding = list(
      y = list(field = "g", type = "nominal"),
      x = list(aggregate = "sum", field = "w")
    )
  )
  back <- spec_from_vegalite(mirrored, data = g)
  expect_false(identical(back@layers[[1]]@stat_params$orientation, "x"))
})

test_that("a weighted bar chart exports and imports a sum", {
  d <- data.frame(g = c("a", "b", "a"), w = c(1, 2, 3))
  p <- vplot(d) |> mark_bar(x = g, weight = w)
  expect_no_warning(vl <- spec_to_vegalite(p))
  expect_identical(vl$encoding$y, list(aggregate = "sum", field = "w"))
  back <- spec_from_vegalite(vl, data = d)
  expect_identical(names(back@layers[[1]]@encoding), c("x", "weight"))
  expect_equal(d2_rects(back), d2_rects(p))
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

test_that("round-trip preserves marks and field encodings", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = cyl) |>
    mark_line(x = wt, y = mpg)
  vl <- spec_to_vegalite(p)
  p2 <- spec_from_vegalite(vl, data = mtcars)
  s2 <- as_spec(p2)
  expect_length(s2$layers, 2)
  expect_identical(s2$layers[[1]]$mark, "point")
  expect_identical(s2$layers[[2]]$mark, "line")
  expect_identical(s2$layers[[1]]$encoding$x$field, "wt")
  expect_identical(s2$layers[[1]]$encoding$color$field, "cyl")
})

test_that("importing a hand-written Vega-Lite spec yields a compilable plot", {
  skip_if_not_installed("jsonlite")
  vl <- '{
    "$schema": "https://vega.github.io/schema/vega-lite/v5.json",
    "data": {"values": [
      {"a": 1, "b": 2, "g": "x"},
      {"a": 2, "b": 5, "g": "y"},
      {"a": 3, "b": 4, "g": "x"}
    ]},
    "mark": "point",
    "encoding": {
      "x": {"field": "a", "type": "quantitative"},
      "y": {"field": "b", "type": "quantitative"},
      "color": {"field": "g", "type": "nominal"}
    }
  }'
  p <- spec_from_vegalite(vl)
  expect_s7_class(p, PlotSpec)
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that("unmappable features are reported, not silently dropped", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, effects = list(glow())) |>
    coord_polar()
  expect_warning(spec_to_vegalite(p), "dropped")
})

test_that("a Vega-Lite view transform the import does not apply is reported", {
  rows <- list(list(a = 1, b = 2), list(a = 2, b = 4), list(a = 3, b = 1))
  enc <- list(
    x = list(field = "a", type = "quantitative"),
    y = list(field = "b", type = "quantitative")
  )
  # on a single view, a layered view, a layer and a facet
  views <- list(
    list(
      data = list(values = rows),
      transform = list(list(filter = "datum.a > 1")),
      mark = "point",
      encoding = enc
    ),
    list(
      data = list(values = rows),
      transform = list(list(calculate = "datum.a * 2", as = "a2")),
      layer = list(list(mark = "point", encoding = enc))
    ),
    list(
      data = list(values = rows),
      layer = list(list(
        transform = list(list(filter = "datum.a > 1")),
        mark = "point",
        encoding = enc
      ))
    ),
    list(
      data = list(values = lapply(rows, function(r) c(r, f = "u"))),
      transform = list(list(calculate = "datum.a * 2", as = "a2")),
      facet = list(field = "f", type = "nominal"),
      spec = list(mark = "point", encoding = enc)
    )
  )
  for (vl in views) {
    expect_warning(
      p <- spec_from_vegalite(vl),
      "transform '(filter|calculate)'"
    )
    expect_identical(nrow(p@data), 3L)
  }
  # the transforms the export writes read back without a note: a stacking
  # order and a filter of invalid values
  d <- data.frame(
    g = c("a", "a", "b", "b"),
    h = factor(c("u", "v", "u", "v"), levels = c("v", "u")),
    v = c(1, 2, 3, NA),
    w = c(1, 2, 3, 4)
  )
  for (p in list(
    vplot(d) |> mark_bar(x = g, y = w, fill = h),
    vplot(d) |> mark_point(x = w, y = v, color = v)
  )) {
    vl <- suppressWarnings(spec_to_vegalite(p))
    expect_false(is.null(vl$transform))
    expect_no_warning(spec_from_vegalite(vl))
  }
})

test_that("a Vega-Lite layer's own inline data imports as the layer's data", {
  enc <- list(
    x = list(field = "a", type = "quantitative"),
    y = list(field = "b", type = "quantitative")
  )
  vl <- list(
    data = list(values = list(list(a = 1, b = 2), list(a = 2, b = 4))),
    layer = list(
      list(mark = "point", encoding = enc),
      list(
        data = list(values = list(list(a = 1.5, b = 3, lab = "hi"))),
        mark = "text",
        encoding = c(enc, list(text = list(field = "lab", type = "nominal")))
      )
    )
  )
  p <- expect_no_warning(spec_from_vegalite(vl))
  expect_null(p@layers[[1]]@data)
  expect_identical(
    p@layers[[2]]@data,
    data.frame(a = 1.5, b = 3, lab = "hi")
  )
  expect_identical(nrow(p@data), 2L)
  expect_no_error(vellum::as_vellum_scene(p))
  # a view with no data of its own draws its layers' rows
  vl$data <- NULL
  vl$layer[[1]]$data <- list(values = list(list(a = 1, b = 2)))
  p <- expect_no_warning(spec_from_vegalite(vl))
  expect_identical(p@layers[[1]]@data, data.frame(a = 1, b = 2))
  expect_no_error(vellum::as_vellum_scene(p))
  # rows given by name are not there to read
  vl$layer[[1]]$data <- list(name = "table")
  expect_warning(
    spec_from_vegalite(vl, data = data.frame(a = 1, b = 2)),
    "layer data \\(not inline values\\)"
  )
})

test_that("spec_to_vegalite can emit JSON", {
  skip_if_not_installed("jsonlite")
  p <- cars_pts()
  json <- spec_to_vegalite(p, json = TRUE)
  expect_match(json, "vega-lite")
})

test_that("spec_to_vegalite(json = TRUE) writes numbers in full and NA as null", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(a = c(pi, 2, NA), b = c(1 / 3, 1e5, 2))
  # the missing row warns as it is removed from the trained scales
  vl <- suppressWarnings(
    spec_to_vegalite(vplot(d) |> mark_point(x = a, y = b), json = TRUE)
  )
  back <- jsonlite::fromJSON(vl, simplifyVector = FALSE)
  rows <- back$data$values
  expect_identical(rows[[1]]$a, pi)
  expect_identical(rows[[1]]$b, 1 / 3)
  expect_equal(rows[[2]]$b, 1e5)
  expect_null(rows[[3]]$a)
})

test_that("spec_to_vegalite() degrades gracefully (never crashes) off the happy path", {
  df <- data.frame(x = 1:6, y = 1:6, g = rep(c("a", "b"), 3))
  # an unmapped mark, aesthetic, and scale transform each warn + drop, not crash
  expect_warning(
    vl <- quiet_smooth(spec_to_vegalite(
      vplot(mtcars) |> mark_smooth(x = wt, y = mpg)
    )),
    "dropped"
  )
  expect_equal(vl$mark$type, "point") # unmapped mark falls back to point
  expect_warning(
    spec_to_vegalite(vplot(df) |> mark_line(x = x, y = y, linetype = g)),
    "linetype"
  )
  expect_warning(
    spec_to_vegalite(
      vplot(df) |>
        mark_point(x = x, y = y) |>
        scale_y_continuous(trans = "reverse")
    ),
    "transform"
  )
  # happy path is unchanged (no warning)
  expect_no_warning(spec_to_vegalite(
    vplot(df) |> mark_point(x = x, y = y, color = g)
  ))
  # import likewise degrades an unmapped mark/channel rather than aborting
  vl_in <- list(
    mark = list(type = "trail"),
    encoding = list(
      x = list(field = "a", type = "quantitative"),
      theta = list(field = "b")
    ),
    data = list(values = list(list(a = 1, b = 2)))
  )
  expect_warning(spec_from_vegalite(vl_in), "trail|theta")
})

test_that("a pie or donut exports as a Vega-Lite arc and imports back", {
  d <- data.frame(part = c("a", "b", "c"), n = c(3, 5, 2))
  svg_of <- function(p) {
    gsub("vl[0-9a-f]{8}", "", vellum::scene_svg(as_vellum_scene(p)))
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
    svg <- vellum::scene_svg(as_vellum_scene(p))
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
  expect_no_error(vellum::scene_svg(as_vellum_scene(back)))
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

test_that("the tooltip channel imports and exports", {
  base <- '{"data": {"values": [{"a": 1, "b": 3, "n": "x"}, {"a": 2, "b": 5, "n": "y"}]},
    "mark": "point",
    "encoding": {"x": {"field": "a", "type": "quantitative"},
                 "y": {"field": "b", "type": "quantitative"}, TT}}'
  with_tt <- function(tt) sub("TT", tt, base, fixed = TRUE)
  tip <- function(p) rlang::quo_get_expr(p@layers[[1]]@interactivity$tooltip)

  # one field: that column
  p1 <- expect_silent(spec_from_vegalite(with_tt('"tooltip": {"field": "n"}')))
  expect_identical(tip(p1), quote(n))

  # an array: a "title: value" line per field
  p2 <- spec_from_vegalite(with_tt(
    '"tooltip": [{"field": "n", "title": "Name"}, {"field": "b"}]'
  ))
  expect_identical(tip(p2), quote(paste0("Name: ", n, "\n", "b: ", b)))

  # `true`: every encoded field
  p3 <- spec_from_vegalite(with_tt('"tooltip": true'))
  expect_identical(tip(p3), quote(paste0("a: ", a, "\n", "b: ", b)))

  # a constant
  p4 <- spec_from_vegalite(with_tt('"tooltip": {"value": "hi"}'))
  expect_identical(tip(p4), "hi")

  # the imported plot renders, and its tooltip goes back out as it came in,
  # each field typed
  expect_no_error(vellum::as_vellum_scene(p2))
  expect_identical(
    spec_to_vegalite(p2)$encoding$tooltip,
    list(
      list(field = "n", title = "Name", type = "nominal"),
      list(field = "b", type = "quantitative")
    )
  )
  expect_true(spec_to_vegalite(p3)$encoding$tooltip)

  # a vellumplot tooltip exports: a column as is, an expression as its fields
  pt <- vplot(mtcars) |> mark_point(x = wt, y = mpg, tooltip = mpg)
  expect_identical(
    spec_to_vegalite(pt)$encoding$tooltip,
    list(field = "mpg", type = "quantitative")
  )
  pe <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, tooltip = paste(cyl, gear))
  expect_warning(vl <- spec_to_vegalite(pe), "tooltip expression")
  expect_identical(
    vl$encoding$tooltip,
    list(
      list(field = "cyl", type = "quantitative"),
      list(field = "gear", type = "quantitative")
    )
  )
})

test_that("VL inline data rebuilds a column whose first row is missing/NA", {
  skip_if_not_installed("jsonlite")
  vl <- list(
    mark = "point",
    encoding = list(x = list(field = "a"), y = list(field = "b")),
    data = list(
      values = list(
        list(b = 10), # row 1 has no "a"
        list(a = 2, b = 20),
        list(a = 3, b = 30)
      )
    )
  )
  spec <- spec_from_vegalite(vl)
  # "a" is numeric c(NA, 2, 3), not a vapply type error keyed off row 1.
  expect_type(spec@data$a, "double")
  expect_equal(spec@data$a, c(NA, 2, 3))
})

test_that("a Vega-Lite channel collision is reported, not silently dropped", {
  # color and fill both map onto the one Vega-Lite "color" channel.
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), fill = factor(gear))
  expect_warning(
    r <- spec_to_vegalite(p),
    "already used"
  )
})

test_that("an exported tooltip types its fields", {
  d <- data.frame(a = c(1, 2), g = c("u", "v"), b = c(3, 4))
  vl <- spec_to_vegalite(vplot(d) |> mark_point(x = a, y = b, tooltip = g))
  expect_identical(vl$encoding$tooltip, list(field = "g", type = "nominal"))
  vl <- suppressWarnings(spec_to_vegalite(
    vplot(d) |> mark_point(x = a, y = b, tooltip = paste(g, a))
  ))
  expect_identical(
    vl$encoding$tooltip,
    list(
      list(field = "g", type = "nominal"),
      list(field = "a", type = "quantitative")
    )
  )
})

test_that("an exported spec validates against the Vega-Lite schema", {
  skip_on_cran()
  validate <- vegalite_validator()
  d <- data.frame(
    a = c(1, 2, 3),
    b = c(2, 5, 3),
    g = c("u", "v", "u"),
    day = as.Date("2020-01-01") + 0:2
  )
  plots <- list(
    vplot(d) |> mark_point(x = a, y = b, color = g) |> labs(title = "t"),
    vplot(d) |>
      mark_point(x = a, y = b, shape = g) |>
      scale_shape_manual(values = c("circle open", "star")),
    vplot(d) |> mark_point(x = a, y = b, shape = "diamond open"),
    vplot(d) |> mark_line(x = day, y = b),
    vplot(d) |>
      mark_line(x = day, y = b, color = g) |>
      scale_x_date(breaks = as.Date("2020-01-02")) |>
      scale_y_continuous(breaks = 3) |>
      scale_color_discrete(breaks = "u"),
    vplot(d) |> mark_point(x = a, y = b, color = day),
    vplot(transform(d, g = c("u", NA, "v"))) |>
      mark_point(x = a, y = b, color = g) |>
      scale_color_manual(values = c(u = "red")),
    vplot(transform(d, g = c("u", NA, "v"))) |>
      mark_point(x = a, y = b, color = g) |>
      scale_color_manual(values = c("red", "blue")),
    vplot(d) |> mark_bar(y = g),
    vplot(d) |> mark_pie(value = b, fill = g),
    vplot(d) |> mark_donut(value = b, fill = g, color = "white"),
    vplot(d) |> mark_boxplot(x = g, y = b),
    vplot(d) |> mark_boxplot(x = g, y = b, color = g),
    vplot(d) |> mark_boxplot(x = g, y = b, fill = g, color = "black"),
    vplot(d) |> mark_boxplot(x = g, y = b, fill = "grey80", color = g),
    vplot(transform(d, g = c("u", NA, "v"))) |>
      mark_point(x = a, y = b, size = g),
    vplot(d) |> mark_histogram(x = a, bins = 3),
    # a binned date, which Vega-Lite bins in epoch milliseconds
    vplot(d) |> mark_histogram(x = day, bins = 3),
    vplot(transform(d, a = c(1, NA, 3))) |>
      mark_point(x = b, y = day, color = a),
    vplot(d) |> mark_point(x = a, y = b) |> facet_wrap(~g, scales = "free"),
    vplot(transform(d, g = factor(g, levels = c("v", "u")))) |>
      mark_point(x = g, y = b) |>
      facet_wrap(~g)
  )
  for (p in plots) {
    expect_true(suppressWarnings(validate(spec_to_vegalite(p, json = TRUE))))
  }
})

test_that("a position_nudge() shift exports as a calculate on a continuous axis", {
  validate <- vegalite_validator()
  d <- data.frame(a = c(1, 2, 3), b.c = c(2, 5, 3), g = c("p", "q", "r"))
  p <- vplot(d) |>
    mark_point(x = a, y = b.c, position = position_nudge(x = 0.5, y = -1))
  vl <- expect_no_warning(spec_to_vegalite(p))
  expect_identical(
    vl$transform,
    list(
      list(
        calculate = "isValid(datum['a']) ? datum['a'] + 0.5 : null",
        as = "vellumplot_nudge_x"
      ),
      list(
        calculate = "isValid(datum['b.c']) ? datum['b.c'] + -1 : null",
        as = "vellumplot_nudge_y"
      )
    )
  )
  expect_identical(vl$encoding$x$field, "vellumplot_nudge_x")
  expect_identical(vl$encoding$x$title, "a")
  expect_identical(vl$encoding$y$title, "b.c")
  expect_true(validate(spec_to_vegalite(p, json = TRUE)))
  # it reads back as the shift, and re-exports the same
  back <- expect_no_warning(spec_from_vegalite(spec_to_vegalite(
    p,
    json = TRUE
  )))
  expect_identical(back@layers[[1]]@position, "nudge")
  expect_identical(
    as_spec(back)$layers[[1]]$stat_params,
    list(nudge_x = 0.5, nudge_y = -1)
  )
  expect_identical(as_spec(back)$layers[[1]]$encoding$x$field, "a")
  expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
  # in a layered plot the shift is the layer's own
  layered <- vplot(d) |>
    mark_point(x = a, y = b.c) |>
    mark_text(x = a, y = b.c, label = g, position = position_nudge(y = 0.25))
  vl <- expect_no_warning(spec_to_vegalite(layered))
  expect_null(vl$transform)
  expect_null(vl$layer[[1]]$transform)
  expect_identical(
    vl$layer[[2]]$transform,
    list(list(
      calculate = "isValid(datum['b.c']) ? datum['b.c'] + 0.25 : null",
      as = "vellumplot_nudge_y"
    ))
  )
  expect_true(validate(spec_to_vegalite(layered, json = TRUE)))
  expect_identical(spec_to_vegalite(spec_from_vegalite(vl)), vl)
})

test_that("a nudged missing value stays missing, and a faceted nudge reads back", {
  d <- data.frame(a = c(1, NA, 3), b = c(2, 5, 3), g = c("p", "p", "q"))
  p <- vplot(d) |>
    mark_point(x = a, y = b, position = position_nudge(x = 0.5))
  # (vellumplot removes the row with no x; Vega-Lite drops its null too,
  # where `null + 0.5` would draw it at 0.5)
  vl <- suppressWarnings(spec_to_vegalite(p))
  expect_match(vl$transform[[1]]$calculate, "^isValid\\(datum\\['a'\\]\\) \\?")
  expect_match(vl$transform[[1]]$calculate, ": null$")
  # a faceted single view keeps the transform at the top level, outside its
  # inner spec
  faceted <- p |> facet_wrap(~g)
  vl <- suppressWarnings(spec_to_vegalite(faceted))
  expect_identical(vl$spec$encoding$x$field, "vellumplot_nudge_x")
  for (json in c(FALSE, TRUE)) {
    back <- expect_no_warning(spec_from_vegalite(
      suppressWarnings(spec_to_vegalite(faceted, json = json))
    ))
    expect_identical(back@layers[[1]]@position, "nudge")
    expect_identical(back@layers[[1]]@stat_params$nudge_x, 0.5)
    expect_identical(as_spec(back)$layers[[1]]$encoding$x$field, "a")
  }
  expect_identical(
    suppressWarnings(spec_to_vegalite(spec_from_vegalite(vl))),
    vl
  )
})

test_that("a position_nudge() shift Vega-Lite cannot draw is reported", {
  # the copy's name is taken by a column, which it would overwrite
  taken <- data.frame(a = 1:3, b = 1:3, vellumplot_nudge_x = 4:6)
  expect_warning(
    vl <- spec_to_vegalite(
      vplot(taken) |>
        mark_point(x = a, y = b, position = position_nudge(x = 1))
    ),
    "a column is named 'vellumplot_nudge_x'"
  )
  expect_identical(vl$encoding$x$field, "a")
  expect_null(vl$transform)
  # in data too big to write inline too
  big <- data.frame(a = seq_len(3000), b = 1, vellumplot_nudge_x = 1)
  expect_warning(
    vl <- spec_to_vegalite(
      vplot(big) |> mark_point(x = a, y = b, position = position_nudge(x = 1))
    ),
    "a column is named 'vellumplot_nudge_x'"
  )
  expect_null(vl$data$values)
  expect_null(vl$transform)
  d <- data.frame(a = c(1, 2, 3), b = c(2, 5, 3), g = c("p", "q", "r"))
  per_row <- vplot(d) |>
    mark_point(x = a, y = b, position = position_nudge(x = c(0.1, 0.2, 0.3)))
  expect_warning(
    vl <- spec_to_vegalite(per_row),
    "position_nudge\\(\\) x \\(one shift per row\\)"
  )
  expect_identical(vl$encoding$x$field, "a")
  discrete <- vplot(d) |>
    mark_point(x = g, y = b, position = position_nudge(x = 0.2))
  expect_warning(spec_to_vegalite(discrete), "position_nudge\\(\\) x")
  logged <- vplot(d) |>
    mark_point(x = a, y = b, position = position_nudge(x = 0.2)) |>
    scale_x_log10()
  expect_warning(spec_to_vegalite(logged), "position_nudge\\(\\) x")
  bars <- vplot(d) |>
    mark_bar(x = g, y = b, position = position_nudge(y = 1))
  expect_warning(spec_to_vegalite(bars), "position_nudge\\(\\) y")
})

test_that("a text mark's nudge exports as its dx and dy in pixels and imports back", {
  d <- data.frame(a = c(1, 2, 3), b = c(2, 5, 3), g = c("p", "q", "r"))
  # 96 px to the inch; Vega's dy runs down, a nudge_y up
  vl <- spec_to_vegalite(
    vplot(d) |> mark_text(x = a, y = b, label = g, nudge_x = -1, nudge_y = 2)
  )
  expect_equal(vl$mark$dx, -96 / 25.4)
  expect_equal(vl$mark$dy, -2 * 96 / 25.4)
  back <- expect_no_warning(spec_from_vegalite(vl))
  expect_identical(back@layers[[1]]@params$nudge_x, -1)
  expect_identical(back@layers[[1]]@params$nudge_y, 2)
  expect_identical(
    spec_to_vegalite(back)$mark[c("dx", "dy")],
    vl$mark[c("dx", "dy")]
  )
  # a label exports its nudge too; no nudge writes neither property
  vl <- spec_to_vegalite(
    vplot(d) |> mark_label(x = a, y = b, label = g, nudge_y = 1)
  )
  expect_equal(vl$mark$dy, -96 / 25.4)
  expect_null(vl$mark$dx)
  vl <- spec_to_vegalite(vplot(d) |> mark_text(x = a, y = b, label = g))
  expect_null(vl$mark$dx)
  expect_null(vl$mark$dy)
})

test_that("a text nudge that differs by row is reported, one the same on every row exports", {
  d <- data.frame(a = c(1, 2, 3), b = c(2, 5, 3), g = c("p", "q", "r"))
  p <- vplot(d) |>
    mark_text(
      x = a,
      y = b,
      label = g,
      nudge_x = c(1, 2, 3),
      nudge_y = c(2, 2, 2)
    )
  expect_warning(vl <- spec_to_vegalite(p), "nudge_x \\(one per row\\)")
  expect_null(vl$mark$dx)
  expect_equal(vl$mark$dy, -2 * 96 / 25.4)
  # a dx Vega-Lite computes is reported on import
  vl$mark$dx <- list(expr = "datum.a")
  expect_warning(spec_from_vegalite(vl), "mark dx")
})
