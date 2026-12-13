# Feature 2: Vega-Lite interoperability (spec_to_vegalite / spec_from_vegalite).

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

test_that("histogram maps to bar + bin + count", {
  p <- vplot(mtcars) |> mark_histogram(x = mpg)
  vl <- spec_to_vegalite(p)
  expect_identical(vl$mark$type, "bar")
  expect_true(isTRUE(vl$encoding$x$bin))
  expect_identical(vl$encoding$y$aggregate, "count")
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
  expect_identical(enc$color$sort, c("y", "x"))
  expect_identical(enc$shape$sort, c("y", "x"))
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
  # a sort order rather than an array leaves the column alone
  vl$encoding$x$sort <- "descending"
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

test_that("facet_wrap maps to the Vega-Lite facet operator", {
  p <- cars_pts() |> facet_wrap(~cyl, ncol = 2L)
  vl <- spec_to_vegalite(p)
  expect_identical(vl$facet$field, "cyl")
  expect_identical(vl$columns, 2L)
  expect_identical(vl$spec$mark$type, "point")
})

test_that("a facet exports its panel order as the Vega-Lite sort", {
  d <- data.frame(
    x = 1:4,
    y = 1:4,
    f = factor(c("b", "c", "a", NA), levels = c("c", "b", "a"))
  )
  vl <- spec_to_vegalite(vplot(d) |> mark_point(x = x, y = y) |> facet_wrap(~f))
  expect_identical(vl$facet$sort, c("c", "b", "a"))
  vl <- spec_to_vegalite(
    vplot(d) |> mark_point(x = x, y = y) |> facet_grid(f ~ .)
  )
  expect_identical(vl$facet$row$sort, c("c", "b", "a"))
  # the panel of the missing values is headed "NA", where Vega would write
  # "null"
  expect_match(vl$facet$row$header$labelExpr, "'NA'")
  # panels already in Vega-Lite's ascending order need no sort
  d$f <- c("b", "c", "a", "a")
  vl <- spec_to_vegalite(vplot(d) |> mark_point(x = x, y = y) |> facet_wrap(~f))
  expect_null(vl$facet$sort)
  expect_null(vl$facet$header)
  # ascending panels with missing values still need the array, which keeps
  # the NA panel last
  d$f <- factor(c("a", "b", NA, "a"))
  vl <- spec_to_vegalite(vplot(d) |> mark_point(x = x, y = y) |> facet_wrap(~f))
  expect_identical(vl$facet$sort, c("a", "b"))
  d$f <- c("a", "b", NA, "a")
  vl <- spec_to_vegalite(vplot(d) |> mark_point(x = x, y = y) |> facet_wrap(~f))
  expect_identical(vl$facet$sort, c("a", "b"))
  # a logical facet: booleans, labelled as R prints them
  d$f <- c(TRUE, FALSE, NA, TRUE)
  vl <- spec_to_vegalite(vplot(d) |> mark_point(x = x, y = y) |> facet_wrap(~f))
  expect_identical(vl$facet$sort, c(FALSE, TRUE))
  expect_match(vl$facet$header$labelExpr, "'TRUE'")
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

test_that("free facet scales and resolve_scale() export as Vega-Lite resolve", {
  skip_if_not_installed("jsonlite")
  mt <- mtcars
  mt$gear <- factor(mt$gear)
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, color = gear) |>
    facet_wrap(~cyl, scales = "free_y") |>
    resolve_scale(color = "independent")
  vl <- spec_to_vegalite(p)
  # hand-written expectation (validated against the Vega-Lite v5 schema)
  expected <- jsonlite::fromJSON(
    '{
      "scale": {"y": "independent", "color": "independent"},
      "axis": {"y": "independent"},
      "legend": {"color": "independent"}
    }',
    simplifyVector = FALSE
  )
  expect_identical(vl$resolve, expected)
  # the resolve sits on the facet operator, beside `facet` / `spec`
  expect_null(vl$spec$resolve)
  js <- jsonlite::fromJSON(
    spec_to_vegalite(p, json = TRUE),
    simplifyVector = FALSE
  )
  expect_identical(js$resolve, expected)

  # every mapped aesthetic, a grid facet, free x and y; fill shares `color`
  q <- vplot(mt) |>
    mark_point(x = wt, y = mpg, size = hp, shape = gear, alpha = qsec) |>
    facet_grid(am ~ cyl, scales = "free") |>
    resolve_scale(
      size = "independent",
      shape = "independent",
      alpha = "independent",
      fill = "independent"
    )
  r <- spec_to_vegalite(q)$resolve
  expect_setequal(
    names(r$scale),
    c("x", "y", "size", "shape", "opacity", "color")
  )
  expect_true(all(unlist(r$scale) == "independent"))
  expect_setequal(names(r$axis), c("x", "y"))
  expect_setequal(names(r$legend), c("size", "shape", "opacity", "color"))

  # shared (the default) adds nothing; a single panel has no facet, so no resolve
  expect_null(
    spec_to_vegalite(
      vplot(mt) |> mark_point(x = wt, y = mpg) |> facet_wrap(~cyl)
    )$resolve
  )
  expect_null(
    spec_to_vegalite(
      vplot(mt) |>
        mark_point(x = wt, y = mpg) |>
        resolve_scale(y = "independent")
    )$resolve
  )
})

test_that("a facet-level Vega-Lite resolve imports as the resolve lattice", {
  skip_if_not_installed("jsonlite")
  vl <- '{
    "data": {"values": [
      {"a": 1, "b": 2, "g": "x", "f": "p"},
      {"a": 2, "b": 5, "g": "y", "f": "q"},
      {"a": 3, "b": 4, "g": "x", "f": "q"}
    ]},
    "facet": {"field": "f", "type": "nominal"},
    "spec": {
      "mark": "point",
      "encoding": {
        "x": {"field": "a", "type": "quantitative"},
        "y": {"field": "b", "type": "quantitative"},
        "color": {"field": "g", "type": "nominal"}
      }
    },
    "resolve": {
      "scale": {"x": "independent", "color": "independent", "opacity": "shared"},
      "axis": {"x": "independent"},
      "legend": {"color": "independent"}
    }
  }'
  p <- spec_from_vegalite(vl)
  expect_identical(p@resolve, list(x = "independent", color = "independent"))
  expect_no_error(vellum::as_vellum_scene(p))
  # and round-trips through the exporter
  back <- spec_to_vegalite(p)$resolve
  expect_identical(back$scale, list(x = "independent", color = "independent"))

  # an independent guide over a shared scale is reported, not imported
  vl2 <- sub(
    '"axis": {"x": "independent"}',
    '"axis": {"x": "independent", "y": "independent"}',
    vl,
    fixed = TRUE
  )
  expect_warning(p2 <- spec_from_vegalite(vl2), "over a shared scale")
  expect_null(p2@resolve$y)

  # a resolve between layers (no facet) is a dual axis: reported
  layered <- '{
    "data": {"values": [{"a": 1, "b": 2, "c": 3}]},
    "layer": [
      {"mark": "point", "encoding": {"x": {"field": "a"}, "y": {"field": "b"}}},
      {"mark": "line", "encoding": {"x": {"field": "a"}, "y": {"field": "c"}}}
    ],
    "resolve": {"scale": {"y": "independent"}}
  }'
  expect_warning(p3 <- spec_from_vegalite(layered), "between layers")
  expect_length(p3@resolve, 0L)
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

# Vega-Lite channel collisions ----------------------------------------------
test_that("a Vega-Lite channel collision is reported, not silently dropped", {
  # color and fill both map onto the one Vega-Lite "color" channel.
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), fill = factor(gear))
  expect_warning(
    r <- spec_to_vegalite(p),
    "already used"
  )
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
  # Vega-Lite also takes a temporal field as epoch milliseconds
  hand <- spec_from_vegalite(list(
    data = list(values = list(list(t = 0, v = 1), list(t = 864e5, v = 2))),
    mark = "line",
    encoding = list(
      x = list(field = "t", type = "temporal"),
      y = list(field = "v", type = "quantitative")
    )
  ))
  expect_equal(
    hand@data$t,
    as.POSIXct(c("1970-01-01", "1970-01-02"), tz = "UTC")
  )
})

test_that("a temporal field's UTC offset is applied on import", {
  read <- function(t) {
    spec_from_vegalite(list(
      data = list(
        values = lapply(seq_along(t), function(i) {
          list(t = t[[i]], v = i)
        })
      ),
      mark = "point",
      encoding = list(
        x = list(field = "t", type = "temporal"),
        y = list(field = "v", type = "quantitative")
      )
    ))@data$t
  }
  utc <- function(x) as.POSIXct(x, tz = "UTC")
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

test_that("an exported spec validates against the Vega-Lite schema", {
  skip_on_cran()
  skip_if_not(rlang::is_installed("jsonvalidate"), "jsonvalidate not installed")
  # the Vega-Lite 5.23.0 schema, as https://vega.github.io/schema/vega-lite/v5.json
  # serves it, kept here so the test runs offline
  schema <- withr::local_tempfile(fileext = ".json")
  writeLines(
    readLines(gzfile(test_path("fixtures", "vega-lite-v5.json.gz"))),
    schema
  )
  json_validator <- getExportedValue("jsonvalidate", "json_validator")
  validate <- suppressWarnings(json_validator(schema, engine = "ajv"))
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
    vplot(transform(d, g = c("u", NA, "v"))) |>
      mark_point(x = a, y = b, size = g),
    vplot(d) |> mark_histogram(x = a, bins = 3),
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
  expect_null(enc$scale)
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
  skip_if_not_installed("jsonvalidate")
  schema <- withr::local_tempfile(fileext = ".json")
  writeLines(
    readLines(gzfile(test_path("fixtures", "vega-lite-v5.json.gz"))),
    schema
  )
  json_validator <- getExportedValue("jsonvalidate", "json_validator")
  validate <- suppressWarnings(json_validator(schema, engine = "ajv"))
  expect_true(validate(spec_to_vegalite(p, json = TRUE)))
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
  expect_identical(legend_format(zoned, "ny"), "%H:%M")
  expect_identical(legend_format(zoned, "tokyo"), "%b")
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
      )
    )
  )
  x <- spec_from_vegalite(vl)@scales[[1]]
  expect_equal(as.numeric(x@domain), as.numeric(at))
  # the schema takes the ends
  skip_if_not(rlang::is_installed("jsonvalidate"), "jsonvalidate not installed")
  schema <- withr::local_tempfile(fileext = ".json")
  writeLines(
    readLines(gzfile(test_path("fixtures", "vega-lite-v5.json.gz"))),
    schema
  )
  validate <- suppressWarnings(getExportedValue(
    "jsonvalidate",
    "json_validator"
  )(
    schema,
    engine = "ajv"
  ))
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
  # a discrete channel over times of day reads them as hms prints them
  disc <- suppressWarnings(spec_to_vegalite(
    vplot(d) |> mark_point(x = b, y = b, color = t)
  ))
  expect_identical(disc$data$values[[2]]$t, "05:30:00")
  expect_identical(disc$encoding$color$type, "nominal")
  # the schema takes the temporal domain
  skip_if_not_installed("jsonvalidate")
  schema <- withr::local_tempfile(fileext = ".json")
  writeLines(
    readLines(gzfile(test_path("fixtures", "vega-lite-v5.json.gz"))),
    schema
  )
  json_validator <- getExportedValue("jsonvalidate", "json_validator")
  validate <- suppressWarnings(json_validator(schema, engine = "ajv"))
  expect_true(validate(spec_to_vegalite(p, json = TRUE)))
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
  expect_equal(back@scales[[3]]@range, c(1, 4))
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
