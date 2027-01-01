# spec_to_vegalite() / spec_from_vegalite(): the spec as a whole, JSON output, tooltips, transforms, layer data and nudges.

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

test_that("a layer's own data exports as that layer's inline data", {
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
  p <- spec_from_vegalite(vl)
  out <- expect_no_warning(spec_to_vegalite(p))
  expect_identical(out$data, vl$data)
  expect_null(out$layer[[1]]$data)
  expect_identical(out$layer[[2]]$data, vl$layer[[2]]$data)
  back <- expect_no_warning(spec_from_vegalite(out))
  expect_identical(back@layers[[2]]@data, p@layers[[2]]@data)
  expect_identical(back@data, p@data)
  # a single layer with data of its own, beside no plot data, is the view's
  one <- list(
    layer = list(c(vl$layer[[2]][c("data", "mark")], list(encoding = enc)))
  )
  out <- expect_no_warning(spec_to_vegalite(spec_from_vegalite(one)))
  expect_identical(out$data, vl$layer[[2]]$data)
  # data past the inline size limit is named, as the plot's is
  big <- data.frame(a = 1:3000, b = 1:3000)
  p <- vplot(data.frame(a = 1, b = 1)) |>
    mark_point(x = a, y = b) |>
    mark_line(data = big, x = a, y = b)
  out <- expect_no_warning(spec_to_vegalite(p))
  expect_identical(out$layer[[2]]$data, list(name = "layer2"))
})

test_that("a layer's own data exports to a valid Vega-Lite spec", {
  validate <- vegalite_validator()
  p <- vplot(data.frame(a = 1:2, b = c(2, 4))) |>
    mark_point(x = a, y = b) |>
    mark_text(
      data = data.frame(a = 1.5, b = 3, lab = "hi"),
      x = a,
      y = b,
      label = lab
    )
  expect_true(validate(spec_to_vegalite(p, json = TRUE)))
})

test_that("a faceted layer's own data is reported dropped on export", {
  p <- vplot(data.frame(a = 1:2, b = 1:2, g = c("u", "v"))) |>
    mark_point(x = a, y = b) |>
    mark_point(data = data.frame(a = 1, b = 1, g = "u"), x = a, y = b) |>
    facet_wrap(~g)
  expect_warning(spec_to_vegalite(p), "layer data \\(in a faceted view\\)")
})

test_that("spec_to_vegalite can emit JSON", {
  skip_if_not_installed("jsonlite")
  p <- cars_pts()
  json <- spec_to_vegalite(p, json = TRUE)
  expect_match(json, "vega-lite")
})

test_that("annotation layers export the axis titles vellumplot draws", {
  # a plot of annotations alone draws no axis titles: Vega-Lite would title
  # its axes with the fields, "x" and "y"
  p <- vplot(data.frame()) |>
    annotate("text", x = 1:3, y = 1:3, label = c("a", "b", "c"))
  vl <- spec_to_vegalite(p)
  expect_true("title" %in% names(vl$encoding$x))
  expect_null(vl$encoding$x$title)
  expect_null(vl$encoding$y$title)
  # beside a data layer they take its titles, where Vega-Lite would merge
  # the fields ("wt, x")
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    annotate("text", x = 3, y = 20, label = "a")
  vl <- spec_to_vegalite(p)
  expect_null(vl$layer[[1]]$encoding$x$title)
  expect_identical(vl$layer[[2]]$encoding$x$title, "wt")
  expect_identical(vl$layer[[2]]$encoding$y$title, "mpg")
  # a title the user gives stays
  p <- vplot(data.frame()) |>
    annotate("text", x = 1, y = 1, label = "a") |>
    labs(x = "given")
  vl <- spec_to_vegalite(p)
  expect_identical(vl$encoding$x$title, "given")
  expect_null(vl$encoding$y$title)
})

test_that("the plot title exports framed as plot.title.position aligns it", {
  d <- data.frame(a = 1:2, b = 1:2)
  p <- vplot(d) |> mark_point(x = a, y = b) |> labs(title = "Hi")
  vl <- spec_to_vegalite(p)
  expect_identical(vl$title, list(text = "Hi", frame = "group"))
  # (an unthemed plot aligns its title with the panel)
  pos <- function(p) .theme_of(p)[["plot.title.position"]] %||% "panel"
  expect_identical(pos(spec_from_vegalite(vl)), "panel")
  # aligned with the whole plot, it is framed by the view's bounds
  p <- p |> theme(plot.title.position = "plot")
  vl <- spec_to_vegalite(p)
  expect_identical(vl$title, list(text = "Hi", frame = "bounds"))
  expect_identical(pos(spec_from_vegalite(vl)), "plot")
  # a plain title takes the frame Vega-Lite gives it: a single view's group,
  # a faceted view's bounds
  vl$title <- "Hi"
  back <- spec_from_vegalite(vl)
  expect_identical(back@labels$title, "Hi")
  expect_identical(pos(back), "panel")
  vl <- spec_to_vegalite(
    vplot(cbind(d, g = c("u", "v"))) |>
      mark_point(x = a, y = b) |>
      facet_wrap(~g)
  )
  vl$title <- "Hi"
  expect_identical(pos(spec_from_vegalite(vl)), "plot")
})

test_that("a framed title exports to a valid Vega-Lite spec", {
  validate <- vegalite_validator()
  p <- vplot(data.frame(a = 1:2, b = 1:2)) |>
    mark_point(x = a, y = b) |>
    labs(title = "Hi") |>
    theme(plot.title.position = "plot")
  expect_true(validate(spec_to_vegalite(p, json = TRUE)))
})

test_that("a subtitle exports as the title's subtitle and reads back", {
  p <- vplot(data.frame(a = 1:2, b = 1:2)) |> mark_point(x = a, y = b)
  vl <- expect_no_warning(spec_to_vegalite(
    p |> labs(title = "T", subtitle = "S")
  ))
  expect_identical(
    vl$title[c("text", "subtitle")],
    list(text = "T", subtitle = "S")
  )
  back <- spec_from_vegalite(vl)
  expect_identical(
    back@labels[c("title", "subtitle")],
    list(title = "T", subtitle = "S")
  )
  # a subtitle alone sits under a blank title text: Vega draws no title,
  # subtitle included, when the text is empty
  only <- expect_no_warning(spec_to_vegalite(p |> labs(subtitle = "S")))
  expect_identical(
    only$title[c("text", "subtitle")],
    list(text = " ", subtitle = "S")
  )
  expect_true(nzchar(only$title$text))
  # which reads back as no title
  expect_identical(spec_from_vegalite(only)@labels, list(subtitle = "S"))
  plotted <- p |> labs(subtitle = "S") |> theme(plot.title.position = "plot")
  back <- spec_from_vegalite(spec_to_vegalite(plotted))
  expect_identical(back@labels, list(subtitle = "S"))
  expect_identical(
    spec_to_vegalite(back)$title,
    spec_to_vegalite(plotted)$title
  )
  # a title or subtitle given as an array of lines reads as one label
  vl <- spec_to_vegalite(p)
  vl$title <- list(text = list("T1", "T2"), subtitle = list("a", "b"))
  expect_identical(
    spec_from_vegalite(vl)@labels,
    list(title = "T1\nT2", subtitle = "a\nb")
  )
  validate <- vegalite_validator()
  expect_true(validate(spec_to_vegalite(
    p |> labs(subtitle = "S"),
    json = TRUE
  )))
})

test_that("a caption or tag is reported as dropped, as Vega-Lite has no place for it", {
  p <- vplot(data.frame(a = 1:2, b = 1:2)) |> mark_point(x = a, y = b)
  expect_warning(
    vl <- spec_to_vegalite(p |> labs(title = "T", caption = "Source")),
    "caption"
  )
  expect_identical(vl$title$text, "T")
  expect_warning(spec_to_vegalite(p |> labs(tag = "A")), "tag")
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
        scale_y_continuous(transform = "reverse")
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
    r <- suppressMessages(spec_to_vegalite(p)),
    "already used"
  )
})

test_that("a layer's href exports as Vega-Lite's href channel and reads back", {
  d <- data.frame(
    x = 1:3,
    y = c(2, 4, 3),
    url = c("https://a.org", "https://b.org", "/c")
  )
  link <- function(p) rlang::quo_get_expr(p@layers[[1]]@interactivity$href)
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(d) |> mark_point(x = x, y = y, href = url)
  ))
  expect_identical(vl$encoding$href, list(field = "url", type = "nominal"))
  back <- expect_no_warning(spec_from_vegalite(vl))
  expect_identical(link(back), quote(url))
  expect_identical(spec_to_vegalite(back), vl)
  # one link for every mark
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(d) |> mark_point(x = x, y = y, href = "https://r-project.org")
  ))
  expect_identical(vl$encoding$href, list(value = "https://r-project.org"))
  expect_identical(link(spec_from_vegalite(vl)), "https://r-project.org")
  # an expression has no Vega-Lite channel
  expect_warning(
    vl <- spec_to_vegalite(
      vplot(d) |> mark_point(x = x, y = y, href = paste0("https://x.org/", x))
    ),
    "href expression"
  )
  expect_null(vl$encoding$href)
  # an aggregated layer keeps a link constant within each element, and
  # drops one that varies there, as vellumplot does, so the field does not
  # split the aggregate into an element per link
  agg <- data.frame(
    cls = c("a", "a", "b", "b", "b"),
    url = paste0("https://x.org/", 1:5),
    site = c("https://a.org", "https://a.org", rep("https://b.org", 3)),
    v = c(1, 1.2, 3, 3.1, 3.3)
  )
  expect_warning(
    vl <- spec_to_vegalite(vplot(agg) |> mark_bar(x = cls, href = url)),
    "href (varies within an aggregated element)",
    fixed = TRUE
  )
  expect_null(vl$encoding$href)
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(agg) |> mark_bar(x = cls, href = site)
  ))
  expect_identical(vl$encoding$href$field, "site")
  expect_warning(
    vl <- spec_to_vegalite(
      vplot(agg) |> mark_histogram(x = v, href = url, binwidth = 1)
    ),
    "href (varies within an aggregated element)",
    fixed = TRUE
  )
  expect_null(vl$encoding$href)
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(agg) |> mark_histogram(x = v, href = "https://a.org", binwidth = 1)
  ))
  expect_identical(vl$encoding$href, list(value = "https://a.org"))
  # an href field does not split a stacked bar
  vl <- spec_to_vegalite(
    vplot(d) |> mark_bar(x = x, y = y, href = url)
  )
  expect_null(vl$encoding$detail)
  validate <- vegalite_validator()
  expect_true(validate(spec_to_vegalite(
    vplot(d) |> mark_point(x = x, y = y, href = url),
    json = TRUE
  )))
})

test_that("a conditional href imports its default branch and reports the condition", {
  vl <- list(
    data = list(
      values = list(
        list(a = 1, b = 2, u = "https://a.org"),
        list(a = 2, b = 3, u = "https://b.org")
      )
    ),
    params = list(list(name = "pick", select = "point")),
    mark = "point",
    encoding = list(
      x = list(field = "a", type = "quantitative"),
      y = list(field = "b", type = "quantitative"),
      href = list(
        condition = list(param = "pick", field = "u"),
        value = "https://default.org"
      )
    )
  )
  w <- character()
  p <- withCallingHandlers(
    spec_from_vegalite(vl),
    warning = function(c) {
      w <<- c(w, conditionMessage(c))
      invokeRestart("muffleWarning")
    }
  )
  expect_true(any(grepl("href condition", w, fixed = TRUE)))
  expect_identical(
    rlang::quo_get_expr(p@layers[[1]]@interactivity$href),
    "https://default.org"
  )
})

test_that("a conditional tooltip imports its default definition and reports the condition", {
  vl <- list(
    data = list(values = list(list(a = 1, b = 2), list(a = 2, b = 3))),
    params = list(list(name = "pick", select = "point")),
    mark = "point",
    encoding = list(
      x = list(field = "a", type = "quantitative"),
      y = list(field = "b", type = "quantitative"),
      tooltip = list(condition = list(param = "pick", field = "b"), field = "a")
    )
  )
  expect_warning(p <- spec_from_vegalite(vl), "tooltip condition")
  expect_identical(
    rlang::quo_get_expr(p@layers[[1]]@interactivity$tooltip),
    quote(a)
  )
})

test_that("a layered view's own encoding, its link and tooltip included, reaches every layer", {
  vl <- list(
    data = list(
      values = list(
        list(a = 1, b = 2, u = "https://a.org"),
        list(a = 2, b = 3, u = "https://b.org")
      )
    ),
    encoding = list(
      x = list(field = "a", type = "quantitative"),
      y = list(field = "b", type = "quantitative"),
      href = list(field = "u"),
      tooltip = list(field = "b", type = "quantitative")
    ),
    layer = list(
      list(mark = "point"),
      # a layer's own channel wins over the view's
      list(mark = "line", encoding = list(tooltip = list(field = "a")))
    )
  )
  expect_no_warning(p <- spec_from_vegalite(vl))
  expect_length(p@layers, 2L)
  for (L in p@layers) {
    expect_named(L@encoding, c("x", "y"), ignore.order = TRUE)
    expect_identical(rlang::quo_get_expr(L@interactivity$href), quote(u))
  }
  tips <- lapply(p@layers, function(L) {
    rlang::quo_get_expr(L@interactivity$tooltip)
  })
  expect_identical(tips, list(quote(b), quote(a)))
})

test_that("a box plot's link is kept when constant per box and dropped when it varies within one", {
  d <- data.frame(
    cls = rep(c("a", "b"), each = 4),
    y = c(1:4, 3:6),
    url = paste0("https://x.org/", 1:8),
    site = rep(c("https://a.org", "https://b.org"), each = 4)
  )
  # Vega-Lite's box plot aggregates: a varying field would draw a box per link
  expect_warning(
    vl <- spec_to_vegalite(
      vplot(d) |> mark_boxplot(x = cls, y = y, href = url)
    ),
    "href (varies within an aggregated element)",
    fixed = TRUE
  )
  expect_null(vl$encoding$href)
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(d) |> mark_boxplot(x = cls, y = y, href = site)
  ))
  expect_identical(vl$encoding$href$field, "site")
  # the boxes of a group split by fill are their own boxes
  d$g <- rep(c("u", "v"), 4)
  d$link <- paste(d$cls, d$g)
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(d) |> mark_boxplot(x = cls, y = y, fill = g, href = link)
  ))
  expect_identical(vl$encoding$href$field, "link")
  # a violin exports as points, one per row, which keep their links
  vl <- suppressWarnings(spec_to_vegalite(
    vplot(d) |> mark_violin(x = cls, y = y, href = url)
  ))
  expect_identical(vl$encoding$href$field, "url")
})

test_that("a frequency polygon keeps a link constant per line through its aggregate", {
  d <- data.frame(
    v = c(1.2, 1.4, 2.3, 4.1, 4.6, 5.2),
    k = rep(c("p", "q"), each = 3),
    site = rep(c("https://p.org", "https://q.org"), each = 3),
    url = paste0("https://x.org/", 1:6)
  )
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(d) |> mark_freqpoly(x = v, color = k, href = site, binwidth = 1)
  ))
  expect_identical(vl$encoding$href$field, "site")
  expect_identical(
    vl$transform[[2]]$groupby,
    list("vellumplot_freqpoly_bin", "k", "site")
  )
  expect_identical(vl$transform[[4]]$groupby, list("k", "site"))
  expect_warning(
    vl <- spec_to_vegalite(
      vplot(d) |> mark_freqpoly(x = v, color = k, href = url, binwidth = 1)
    ),
    "href (varies within an aggregated element)",
    fixed = TRUE
  )
  expect_null(vl$encoding$href)
  expect_identical(vl$transform[[4]]$groupby, list("k"))
})

test_that("a frequency polygon drops a link or tooltip that varies along its line", {
  # constant within each bin but not along each line: vellumplot keeps one
  # per bin, but in Vega-Lite the field would split each line into one per
  # value
  d <- data.frame(
    v = c(1.1, 1.9, 2.1, 3.2, 1.2, 2.2, 2.3, 3.1),
    k = rep(c("p", "q"), each = 4)
  )
  d$u <- paste0("https://x.org/bin", round(d$v))
  d$site <- rep(c("https://a.org", "https://b.org"), 4)
  expect_warning(
    vl <- spec_to_vegalite(
      vplot(d) |> mark_freqpoly(x = v, color = k, href = u, binwidth = 1)
    ),
    "href (varies within an aggregated element)",
    fixed = TRUE
  )
  expect_null(vl$encoding$href)
  expect_identical(vl$transform[[4]]$groupby, list("k"))
  expect_warning(
    vl <- spec_to_vegalite(
      vplot(d) |> mark_freqpoly(x = v, color = k, tooltip = u, binwidth = 1)
    ),
    "tooltip (varies within an aggregated element)",
    fixed = TRUE
  )
  expect_null(vl$encoding$tooltip)
  # one line with no group: any link that varies splits it
  expect_warning(
    spec_to_vegalite(
      vplot(d) |> mark_freqpoly(x = v, href = site, binwidth = 1)
    ),
    "href (varies within an aggregated element)",
    fixed = TRUE
  )
})

test_that("a missing link counts as a value within a box or a bin with rows", {
  b <- data.frame(
    g = rep(c("a", "b"), each = 4),
    y = c(1:4, 3:6),
    h = rep(c("https://a.org", "https://b.org"), each = 4)
  )
  b$h[2] <- NA
  expect_warning(
    vl <- spec_to_vegalite(vplot(b) |> mark_boxplot(x = g, y = y, href = h)),
    "href (varies within an aggregated element)",
    fixed = TRUE
  )
  expect_null(vl$encoding$href)
  # a bin of the line whose only row has no link: Vega-Lite would split it
  fp <- data.frame(
    v = c(1.1, 1.2, 2.1, 3.2, 1.2, 2.2, 2.3, 3.1),
    k = rep(c("p", "q"), each = 4)
  )
  fp$u <- paste0("https://x.org/", fp$k)
  fp$u[3] <- NA
  expect_warning(
    vl <- spec_to_vegalite(
      vplot(fp) |> mark_freqpoly(x = v, color = k, href = u, binwidth = 1)
    ),
    "href (varies within an aggregated element)",
    fixed = TRUE
  )
  expect_null(vl$encoding$href)
  # the empty bins that pad the line have no link and do not count
  fp$u <- paste0("https://x.org/", fp$k)
  vl <- expect_no_warning(spec_to_vegalite(
    vplot(fp) |> mark_freqpoly(x = v, color = k, href = u, binwidth = 1)
  ))
  expect_identical(vl$encoding$href$field, "u")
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
  # one shift per row, equal on every row, is that one shift
  same <- vplot(d) |>
    mark_point(x = a, y = b, position = position_nudge(x = rep(0.5, 3)))
  vl <- expect_no_warning(spec_to_vegalite(same))
  expect_identical(vl$encoding$x$field, "vellumplot_nudge_x")
  expect_match(vl$transform[[1]]$calculate, "+ 0.5", fixed = TRUE)
  back <- expect_no_warning(spec_from_vegalite(vl))
  expect_identical(back@layers[[1]]@stat_params$nudge_x, 0.5)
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

test_that("a text nudge the same on every row exports when the data is not inline", {
  n <- 2000
  d <- data.frame(a = seq_len(n), b = seq_len(n), g = "p")
  p <- vplot(d) |> mark_text(x = a, y = b, label = g, nudge_y = rep(2, n))
  vl <- expect_no_warning(spec_to_vegalite(p))
  expect_identical(vl$data, list(name = "data"))
  expect_equal(vl$mark$dy, -2 * 96 / 25.4)
})

test_that("an untrusted layer with data of its own is refused under its own number", {
  pts <- function(y) {
    list(
      x = list(field = "a", type = "quantitative"),
      y = list(field = y, type = "quantitative")
    )
  }
  vl <- list(
    data = list(values = list(list(a = 1, b = 2))),
    layer = list(
      list(mark = "point", encoding = pts("b")),
      list(
        data = list(values = list(list(a = 1, b = 3))),
        mark = "point",
        encoding = pts("zz")
      ),
      list(mark = "point", encoding = pts("b"))
    )
  )
  expect_error(
    spec_from_vegalite(vl),
    "layers[[2]]$encoding$y$field",
    fixed = TRUE,
    class = "vellumplot_unsafe_spec"
  )
  # a layer after it is named by its place in the view too
  vl$layer[[2]]$encoding <- pts("b")
  vl$layer[[3]]$encoding <- pts("zz")
  expect_error(
    spec_from_vegalite(vl),
    "layers[[3]]$encoding$y$field",
    fixed = TRUE,
    class = "vellumplot_unsafe_spec"
  )
})

test_that("a layer with no rows of its own imports as an empty layer", {
  enc <- list(
    x = list(field = "a", type = "quantitative"),
    y = list(field = "b", type = "quantitative")
  )
  vl <- list(
    data = list(values = list(list(a = 1, b = 2), list(a = 2, b = 4))),
    layer = list(
      list(mark = "point", encoding = enc),
      list(data = list(values = list()), mark = "line", encoding = enc)
    )
  )
  # Vega-Lite draws nothing of the line
  p <- expect_no_warning(spec_from_vegalite(vl))
  expect_identical(nrow(p@layers[[2]]@data), 0L)
  expect_identical(names(p@layers[[2]]@data), c("a", "b"))
  expect_no_error(vellum::as_vellum_scene(p))
  expect_identical(spec_to_vegalite(p)$layer[[2]]$data, list(values = list()))
})

test_that("a blank plot title exports no title", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  for (q in list(p, p |> labs(title = NULL), p |> labs(title = ""))) {
    vl <- spec_to_vegalite(q)
    expect_false("title" %in% names(vl))
    expect_no_match(spec_to_vegalite(q, json = TRUE), '"title"')
  }
  expect_identical(spec_to_vegalite(p |> labs(title = "T"))$title$text, "T")
})

test_that("a missing label exports as a blank one, as vellumplot draws none", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  vl <- expect_no_warning(
    spec_to_vegalite(p |> labs(title = NA, subtitle = NA, x = NA))
  )
  expect_identical(
    vl,
    spec_to_vegalite(p |> labs(title = NULL, subtitle = NULL, x = NULL))
  )
  expect_false("title" %in% names(vl))
  expect_true("title" %in% names(vl$encoding$x))
  expect_null(vl$encoding$x$title)
})

test_that("the import reads the config's axis, legend and title text into the theme", {
  vl <- list(
    data = list(
      values = list(
        list(a = 1, b = 2, c = "u"),
        list(a = 2, b = 3, c = "v")
      )
    ),
    mark = "point",
    encoding = list(
      x = list(field = "a", type = "quantitative"),
      y = list(field = "b", type = "quantitative"),
      color = list(field = "c", type = "nominal")
    ),
    title = "Hello",
    config = list(
      axis = list(labelFontSize = 16, titleColor = "steelblue", grid = FALSE),
      axisY = list(labelColor = "rgb(0, 128, 0)"),
      legend = list(titleFontSize = 20),
      title = list(fontSize = 24, color = "#f00", anchor = "start"),
      background = "#eee",
      # Altair's view defaults on every spec: not reported
      view = list(continuousWidth = 300, stroke = NULL)
    )
  )
  expect_warning(
    p <- spec_from_vegalite(vl),
    "config \\(axis.grid, title.anchor, background\\)"
  )
  rt <- vellumplot:::.resolve_theme(vellumplot:::.theme_of(p))
  # px at 96 to the inch, as points
  expect_equal(rt[["axis.text.x"]]@size, 12)
  expect_identical(rt[["axis.title.x"]]@colour, "#4682B4")
  expect_identical(rt[["axis.text.y"]]@colour, "#008000")
  expect_equal(rt[["legend.title"]]@size, 15)
  expect_equal(rt[["plot.title"]]@size, 18)
  expect_identical(rt[["plot.title"]]@colour, "#FF0000")
  expect_no_error(vellum::as_vellum_scene(p))
  # a value it cannot read is reported with the keys it ignores
  vl$config <- list(axis = list(labelFontSize = "big"))
  expect_warning(spec_from_vegalite(vl), "config \\(axis.labelFontSize\\)")
})

test_that("the export writes the theme's axis, legend and title text as config, which reads back", {
  vl <- list(
    data = list(
      values = list(
        list(a = 1, b = 2, c = "u"),
        list(a = 2, b = 3, c = "v")
      )
    ),
    mark = "point",
    encoding = list(
      x = list(field = "a", type = "quantitative"),
      y = list(field = "b", type = "quantitative"),
      color = list(field = "c", type = "nominal")
    ),
    title = "Hello",
    config = list(
      axis = list(labelFontSize = 16, titleColor = "steelblue"),
      axisY = list(labelColor = "rgb(0, 128, 0)"),
      legend = list(titleFontSize = 20, labelColor = "gray"),
      title = list(fontSize = 24, color = "#f00", subtitleFontSize = 18)
    )
  )
  p <- expect_no_warning(spec_from_vegalite(vl))
  out <- expect_no_warning(spec_to_vegalite(p))
  # each axis on its own block, in px at 96 to the inch
  expect_equal(out$config$axisX$labelFontSize, 16)
  expect_equal(out$config$axisY$labelFontSize, 16)
  expect_identical(out$config$axisX$titleColor, "#4682B4")
  expect_identical(out$config$axisY$labelColor, "#008000")
  expect_equal(out$config$legend$titleFontSize, 20)
  expect_identical(out$config$title$color, "#FF0000")
  expect_null(out$config$axis)
  # import, export and import again: the same theme
  text_of <- function(q) {
    rt <- vellumplot:::.resolve_theme(vellumplot:::.theme_of(q))
    els <- c(
      "axis.text.x",
      "axis.text.y",
      "axis.title.x",
      "axis.title.y",
      "legend.text",
      "legend.title",
      "plot.title",
      "plot.subtitle"
    )
    lapply(stats::setNames(els, els), function(el) {
      list(
        size = rt[[el]]@size,
        colour = vellumplot:::.vl_css_colours(rt[[el]]@colour)
      )
    })
  }
  back <- expect_no_warning(spec_from_vegalite(out))
  expect_equal(text_of(back), text_of(p))
  expect_identical(spec_to_vegalite(back)$config, out$config)
  validate <- vegalite_validator()
  expect_true(validate(spec_to_vegalite(p, json = TRUE)))
})

test_that("the export writes only the theme text that differs from the theme a read plot starts from", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_null(spec_to_vegalite(p)$config)
  expect_null(spec_to_vegalite(p |> theme_minimal())$config)
  q <- p |>
    theme_minimal() |>
    theme(plot.title = element_text(size = 21, colour = "grey30")) |>
    labs(title = "T")
  vl <- expect_no_warning(spec_to_vegalite(q))
  expect_identical(
    vl$config,
    list(title = list(fontSize = 28, color = "#4D4D4D"))
  )
  # a text setting config has no key for is still reported, and the size
  # set beside it goes in the config
  expect_warning(
    vl <- spec_to_vegalite(
      p |> theme(axis.text = element_text(size = 12, family = "serif"))
    ),
    "Dropped custom theme elements (axis.text)",
    fixed = TRUE
  )
  expect_equal(vl$config$axisX$labelFontSize, 16)
  expect_equal(vl$config$axisY$labelFontSize, 16)
})

test_that("a base text size or colour the config carries is not reported as dropped", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  vl <- expect_no_warning(spec_to_vegalite(p |> theme_minimal(base_size = 16)))
  # every text size the config has a key for is written
  expect_named(vl$config, c("axisX", "axisY", "legend", "title"))
  expect_gt(vl$config$axisX$labelFontSize, 16)
  expect_no_warning(spec_to_vegalite(
    p |> theme(text = element_text(size = 16, colour = "red"))
  ))
  # a faceted plot's strip labels, which config has no key for, take the
  # base size, so it is still reported; so does a caption (which is itself
  # reported as dropped)
  expect_warning(
    spec_to_vegalite(p |> facet_wrap(~cyl) |> theme_minimal(base_size = 16)),
    "Dropped custom theme elements (text)",
    fixed = TRUE
  )
  w <- character()
  withCallingHandlers(
    spec_to_vegalite(
      p |> labs(caption = "Source") |> theme_minimal(base_size = 16)
    ),
    warning = function(c) {
      w <<- c(w, conditionMessage(c))
      invokeRestart("muffleWarning")
    }
  )
  expect_true(any(grepl(
    "Dropped custom theme elements (text)",
    w,
    fixed = TRUE
  )))
  expect_true(any(grepl("export dropped", w) & grepl("caption", w)))
  # a base font family has no config key, so it is still reported
  expect_warning(
    spec_to_vegalite(p |> theme_minimal(base_size = 16, base_family = "serif")),
    "Dropped custom theme elements (text)",
    fixed = TRUE
  )
})

test_that("strip text with its own size and colour does not report the base text as dropped", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> facet_wrap(~cyl)
  base <- element_text(size = 16, colour = "grey20")
  # the strips set both, so the base size and colour reach no text outside
  # the config: only the strip styling is lost
  w <- character()
  withCallingHandlers(
    spec_to_vegalite(
      p |>
        theme(text = base, strip.text = element_text(size = 9, colour = "blue"))
    ),
    warning = function(c) {
      w <<- c(w, conditionMessage(c))
      invokeRestart("muffleWarning")
    }
  )
  expect_match(w, "Dropped custom theme elements (strip.text)", fixed = TRUE)
  # strips that take the base size still report it
  expect_warning(
    spec_to_vegalite(p |> theme(text = base)),
    "Dropped custom theme elements (text)",
    fixed = TRUE
  )
})

test_that("strips read their side's text element when the export reports the base text", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  base <- element_text(size = 16, colour = "grey20")
  own <- element_text(size = 9, colour = "blue")
  dropped <- function(q) {
    w <- character()
    withCallingHandlers(
      spec_to_vegalite(q),
      warning = function(c) {
        w <<- c(w, conditionMessage(c))
        invokeRestart("muffleWarning")
      }
    )
    w <- grep("Dropped custom theme elements", w, value = TRUE)
    w <- sub(".*Dropped custom theme elements \\(([^)]*)\\).*", "\\1", w)
    sort(unlist(strsplit(w, ",? and |, ")))
  }
  # wrap strips draw with strip.text.x: set there, the base text reaches no
  # text outside the config, and only the strip styling is lost
  expect_identical(
    dropped(p |> facet_wrap(~cyl) |> theme(text = base, strip.text.x = own)),
    "strip.text.x"
  )
  # strip.text.y styles no wrap strip, so the base text still shows there
  expect_true(
    "text" %in%
      dropped(p |> facet_wrap(~cyl) |> theme(text = base, strip.text.y = own))
  )
  # a grid's row strips draw with strip.text.y
  grid <- p |> facet_grid(am ~ cyl)
  expect_true(
    "text" %in% dropped(grid |> theme(text = base, strip.text.x = own))
  )
  expect_identical(
    dropped(grid |> theme(text = base, strip.text.x = own, strip.text.y = own)),
    c("strip.text.x", "strip.text.y")
  )
  expect_identical(
    dropped(facet_grid(p, am ~ .) |> theme(text = base, strip.text.y = own)),
    "strip.text.y"
  )
})

test_that("a per-side axis element is reported dropped, not written to the axis config", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    theme(
      axis.text.x.bottom = element_text(colour = "red"),
      axis.title.y.left = element_text(size = 20)
    )
  vl <- expect_warning(spec_to_vegalite(p), "Dropped custom theme elements")
  expect_null(vl$config$axisX$labelColor)
  expect_null(vl$config$axisY$titleFontSize)
  # the whole axis's element is still written
  q <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    theme(axis.text.x = element_text(colour = "red"))
  expect_identical(
    expect_no_warning(spec_to_vegalite(q))$config$axisX$labelColor,
    "#FF0000"
  )
})

test_that("a channel on a field a dropped transform makes is dropped, naming the transform", {
  view <- function(transform, encoding, mark = "point") {
    list(
      data = list(
        values = list(list(a = 1, b = 2, c = 3), list(a = 2, b = 3, c = 1))
      ),
      transform = transform,
      mark = mark,
      encoding = encoding
    )
  }
  q <- function(field) list(field = field, type = "quantitative")
  w <- expect_warning(
    back <- spec_from_vegalite(view(
      list(list(calculate = "datum.a * 2", as = "a2")),
      list(x = q("a2"), y = q("b"), color = q("a"))
    )),
    "transform\\s+'calculate'"
  )
  expect_match(
    conditionMessage(w),
    "channel\\s+'x'\\s+\\(field\\s+'a2'\\s+made\\s+by\\s+transform\\s+'calculate'\\)"
  )
  expect_named(back@layers[[1]]@encoding, c("y", "color"), ignore.order = TRUE)
  # fold's default key and value
  w <- expect_warning(
    back <- spec_from_vegalite(view(
      list(list(fold = list("b", "c"))),
      list(x = list(field = "key", type = "nominal"), y = q("value")),
      mark = "bar"
    ))
  )
  expect_match(
    conditionMessage(w),
    "field\\s+'key'\\s+made\\s+by\\s+transform\\s+'fold'"
  )
  expect_match(
    conditionMessage(w),
    "field\\s+'value'\\s+made\\s+by\\s+transform\\s+'fold'"
  )
  expect_length(back@layers[[1]]@encoding, 0L)
  # fold's outputs named by an array `as`
  w <- expect_warning(
    back <- spec_from_vegalite(view(
      list(list(fold = list("b", "c"), as = list("k", "v"))),
      list(x = list(field = "k", type = "nominal"), y = q("v")),
      mark = "bar"
    ))
  )
  expect_match(
    conditionMessage(w),
    "field\\s+'k'\\s+made\\s+by\\s+transform\\s+'fold'"
  )
  expect_match(
    conditionMessage(w),
    "field\\s+'v'\\s+made\\s+by\\s+transform\\s+'fold'"
  )
  # a window's and an aggregate's outputs
  w <- expect_warning(spec_from_vegalite(view(
    list(list(window = list(list(op = "rank", as = "r")))),
    list(x = q("r"), y = q("b"))
  )))
  expect_match(
    conditionMessage(w),
    "field\\s+'r'\\s+made\\s+by\\s+transform\\s+'window'"
  )
  # a transform that writes over a column the data has leaves its channel
  back <- suppressWarnings(spec_from_vegalite(view(
    list(list(calculate = "datum.a * 2", as = "a")),
    list(x = q("a"), y = q("b"))
  )))
  expect_named(back@layers[[1]]@encoding, c("x", "y"), ignore.order = TRUE)
})

test_that("a channel on a field a layered view's transform makes is dropped in each layer", {
  vl <- list(
    data = list(values = list(list(a = 1, b = 2), list(a = 2, b = 3))),
    transform = list(list(calculate = "datum.a * 2", as = "a2")),
    layer = list(
      list(
        mark = "point",
        encoding = list(
          x = list(field = "a", type = "quantitative"),
          y = list(field = "a2", type = "quantitative")
        )
      ),
      list(
        mark = "line",
        encoding = list(
          x = list(field = "a", type = "quantitative"),
          y = list(field = "b", type = "quantitative")
        )
      )
    )
  )
  w <- expect_warning(back <- spec_from_vegalite(vl))
  expect_match(conditionMessage(w), "channel\\s+'y'\\s+\\(field\\s+'a2'")
  expect_named(back@layers[[1]]@encoding, "x")
  expect_named(back@layers[[2]]@encoding, c("x", "y"), ignore.order = TRUE)
})

test_that("a concatenated, repeated or markless Vega-Lite view is refused as not supported", {
  one <- list(
    data = list(values = list(list(a = 1, b = 2))),
    mark = "point",
    encoding = list(
      x = list(field = "a", type = "quantitative"),
      y = list(field = "b", type = "quantitative")
    )
  )
  for (key in c("hconcat", "vconcat", "concat")) {
    vl <- stats::setNames(list(list(one, one)), key)
    expect_error(
      spec_from_vegalite(vl),
      paste0("A\\s+", key, "\\s+view is not supported"),
      class = "vellumplot_vl_unsupported"
    )
  }
  expect_error(
    spec_from_vegalite(list(
      data = one$data,
      `repeat` = list("a", "b"),
      spec = one[c("mark", "encoding")]
    )),
    "A\\s+repeat\\s+view",
    class = "vellumplot_vl_unsupported"
  )
  expect_error(
    spec_from_vegalite(one[c("data", "encoding")]),
    "neither\\s+a\\s+mark\\s+nor\\s+a\\s+layer",
    class = "vellumplot_vl_unsupported"
  )
})

test_that("a field the data does not have is reported as missing, not as code", {
  vl <- list(
    data = list(values = list(list(a = 1, b = 2))),
    mark = "point",
    encoding = list(
      x = list(field = "a.b", type = "quantitative"),
      y = list(field = "b", type = "quantitative")
    )
  )
  err <- expect_error(
    spec_from_vegalite(vl),
    class = "vellumplot_missing_field"
  )
  msg <- conditionMessage(err)
  expect_match(
    msg,
    "names\\s+a\\s+column\\s+the\\s+data\\s+does\\s+not\\s+have"
  )
  expect_match(msg, "`a\\.b`\\s+is\\s+not\\s+a\\s+column\\s+of\\s+the\\s+data")
  expect_no_match(msg, "trusted")
  expect_no_match(msg, "Refusing")
})
