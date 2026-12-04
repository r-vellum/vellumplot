# Horizontal histograms and frequency polygons, counts as text, and labels
# and points stacked or dodged along horizontal bars (VP-226, VP-293). The
# reference values come from ggplot2::layer_data() on the same data
# (ggplot2 4.0.3); on a transformed axis ggplot2 reports transformed units.

hb_layer <- function(p, i = 1L) suppressWarnings(.resolve_layers(p))[[i]]
hb_vals <- function(p, i = 1L) hb_layer(p, i)$values

hb_d <- function() {
  data.frame(
    g = rep(c("a", "b", "c"), each = 2),
    h = rep(c("p", "q"), 3),
    v = c(1, 2, 3, 4, 2, 5)
  )
}

test_that("a histogram or frequency polygon of y bins along y (VP-226)", {
  orient <- function(p) .bar_orient(hb_layer(p))
  expect_identical(orient(vplot(mtcars) |> mark_histogram(y = hp)), "y")
  expect_identical(orient(vplot(mtcars) |> mark_freqpoly(y = hp)), "y")
  expect_identical(orient(vplot(mtcars) |> mark_histogram(x = hp)), "x")
  expect_identical(
    orient(vplot(mtcars) |> mark_histogram(y = hp, orientation = "y")),
    "y"
  )
  # an inferred orientation leaves the spec as it was
  expect_null(
    (vplot(mtcars) |> mark_histogram(y = hp))@layers[[
      1
    ]]@stat_params$orientation
  )
  # an orientation naming the unmapped axis has nothing to bin
  expect_error(
    hb_layer(vplot(mtcars) |> mark_histogram(x = hp, orientation = "y")),
    "orientation = \"y\".*needs .*y.*only .*x"
  )
  expect_error(
    hb_layer(vplot(mtcars) |> mark_freqpoly(y = hp, orientation = "x")),
    "mark_freqpoly"
  )
  expect_error(mark_histogram(vplot(mtcars), y = hp, orientation = "z"))
})

test_that("horizontal histograms bin as ggplot2 on transformed y (VP-226)", {
  base <- vplot(mtcars) |> mark_histogram(y = hp, bins = 6)
  h <- hb_vals(base)
  expect_equal(h$x, c(5, 12, 8, 5, 1, 1))
  expect_equal(h$ymin, c(23.7, 80.3, 136.9, 193.5, 250.1, 306.7))
  expect_equal(h$ymax, c(80.3, 136.9, 193.5, 250.1, 306.7, 363.3))
  expect_equal(h$xmin, rep(0, 6))
  # log10: equal bins on the log axis
  l <- hb_vals(base |> scale_y_log10())
  expect_equal(l$x, c(2, 3, 12, 8, 6, 1))
  expect_equal(
    log10(l$ymin),
    c(1.635099, 1.796907, 1.958716, 2.120524, 2.282332, 2.444141),
    tolerance = 1e-6
  )
  expect_equal(log10(l$ymax[6]), 2.605949, tolerance = 1e-6)
  # the bin width stays in transformed units
  expect_equal(l$width, rep(0.1618083, 6), tolerance = 1e-6)
  s <- hb_vals(base |> scale_y_sqrt())
  expect_equal(s$x, c(5, 9, 5, 8, 4, 1))
  expect_equal(
    sqrt(s$ymin),
    c(6.101912, 8.320293, 10.53867, 12.75705, 14.97543, 17.19381),
    tolerance = 1e-6
  )
  # reversed: the same bins, mirrored, each range in order
  r <- hb_vals(base |> scale_y_reverse())
  expect_equal(sort(r$x), sort(c(1, 1, 5, 8, 12, 5)))
  expect_equal(sort(r$ymin), c(23.7, 80.3, 136.9, 193.5, 250.1, 306.7))
  expect_true(all(r$ymin < r$ymax))
  # a transformed count axis leaves the bins and counts alone
  for (sc in list(scale_x_sqrt, scale_x_reverse)) {
    t <- hb_vals(base |> sc())
    expect_equal(t$x, h$x)
    expect_equal(t$ymin, h$ymin)
  }
})

test_that("grouped horizontal histograms stack along x (VP-226)", {
  h <- hb_vals(
    vplot(mtcars) |>
      mark_histogram(y = hp, fill = factor(am), bins = 4) |>
      scale_y_log10()
  )
  key <- order(as.character(h$fill), h$ymin)
  expect_equal(h$xmin[key], c(4, 6, 1, 2, 0, 0, 0, 0))
  expect_equal(h$xmax[key], c(5, 12, 13, 2, 4, 6, 1, 2))
  expect_equal(
    log10(h$ymin[key]),
    rep(c(1.581163, 1.850844, 2.120524, 2.390205), 2),
    tolerance = 1e-6
  )
})

test_that("a horizontal frequency polygon runs through the bins in y order", {
  p <- vplot(mtcars) |> mark_freqpoly(y = hp, bins = 5) |> scale_y_log10()
  f <- hb_vals(p)
  expect_equal(f$x, c(0, 3, 6, 10, 12, 1, 0))
  expect_equal(
    log10(f$y),
    c(1.513743, 1.716003, 1.918264, 2.120524, 2.322784, 2.525045, 2.727305),
    tolerance = 1e-6
  )
  # drawn as one line in y order, not in count order: its vertices climb
  svg <- vellum::scene_svg(as_vellum_scene(p))
  d <- regmatches(
    svg,
    regexpr('layer-1-line-g1"[^>]*><path d="[^"]+', svg)
  )
  xy <- scan(text = gsub("[ML]", " ", sub(".*d=\"", "", d)), quiet = TRUE)
  dev_y <- xy[c(FALSE, TRUE)]
  expect_length(dev_y, 7L)
  expect_true(all(diff(dev_y) < 0))
})

test_that("x = after_stat(density) draws horizontal densities (VP-226)", {
  h <- hb_vals(
    vplot(mtcars) |>
      mark_histogram(y = hp, x = after_stat(density), bins = 5) |>
      scale_y_log10()
  )
  expect_equal(
    h$x,
    c(0.4635115, 0.9270229, 1.545038, 1.854046, 0.1545038),
    tolerance = 1e-6
  )
})

test_that("horizontal histograms bin per panel on free facet scales", {
  b <- suppressWarnings(.build_panels(
    vplot(mtcars) |>
      mark_histogram(y = hp, bins = 4) |>
      facet_wrap(~am, scales = "free") |>
      scale_y_log10()
  ))
  p1 <- b$panels[[1]]$resolved[[1]]$values
  p2 <- b$panels[[2]]$resolved[[1]]$values
  expect_equal(p1$x, c(1, 6, 7, 5))
  expect_equal(p2$x, c(4, 6, 1, 2))
  expect_equal(
    log10(p1$ymin),
    c(1.692929, 1.891854, 2.090779, 2.289704),
    tolerance = 1e-6
  )
  expect_equal(
    log10(p2$ymin),
    c(1.581163, 1.850844, 2.120524, 2.390205),
    tolerance = 1e-6
  )
})

test_that("rows a log y cannot show are counted once (VP-226)", {
  d <- data.frame(y = c(0, 1, 10, 100, 1000, 0, 0, 2, 20, 200, NA, Inf))
  for (mk in c(mark_histogram, mark_freqpoly)) {
    p <- vplot(d) |> mk(y = y, bins = 4) |> scale_y_log10()
    w <- character(0)
    withCallingHandlers(
      as_vellum_scene(p),
      warning = function(cnd) {
        w <<- c(w, conditionMessage(cnd))
        invokeRestart("muffleWarning")
      }
    )
    expect_length(w, 1L)
    expect_match(w, "Removed 5 rows")
    expect_identical(hb_layer(p)$stat_dropped, c(1L, 6L, 7L, 11L, 12L))
    rep <- spec_diagnose(p)$report
    expect_equal(rep$transform, 3L)
    expect_equal(rep$dropped, 5L)
  }
})

test_that("a horizontal histogram titles x 'count' and starts it at zero", {
  p <- vplot(mtcars) |> mark_histogram(y = hp, bins = 6)
  b <- suppressWarnings(.build_panels(p))
  t <- .plot_titles(p, b$panels[[1]]$resolved)
  expect_identical(t$title$x, "count")
  expect_identical(t$title$y, "hp")
  expect_true(.needs_zero(b$panels[[1]]$resolved, "x"))
  expect_false(.needs_zero(b$panels[[1]]$resolved, "y"))
  # from the spec alone too, and for a frequency polygon
  expect_true(.counts_on(p, "x"))
  expect_false(.counts_on(p, "y"))
  f <- vplot(mtcars) |> mark_freqpoly(y = hp)
  expect_true(.counts_on(f, "x"))
  expect_false(.counts_on(f, "y"))
  expect_true(.counts_on(vplot(mtcars) |> mark_histogram(x = hp), "y"))
})

test_that("a horizontal histogram under coord_polar() is a radial chart", {
  p <- vplot(mtcars) |> mark_histogram(y = hp, bins = 6) |> coord_polar()
  s <- as_vellum_scene(p)
  el <- vellum::scene_model(s)$elements
  expect_true(any(!is.na(el$id) & startsWith(el$id, "layer-1")))
  expect_identical(sum(el$mark == "sector", na.rm = TRUE), 6L)
  # as ggplot2: the counts sweep theta (the x scale), the bins set the rings
  L <- hb_layer(p)
  expect_identical(.bar_orient(L), "y")
  expect_equal(range(L$values$x), c(1, 12))
})

test_that("text counts rows per category, in either orientation (VP-226)", {
  v <- hb_vals(
    vplot(mtcars) |>
      mark_text(x = factor(cyl), label = after_stat(count), stat = "count")
  )
  expect_equal(v$y, c(11, 7, 14))
  expect_equal(v$label, c(11, 7, 14))
  h <- hb_layer(
    vplot(mtcars) |>
      mark_text(y = factor(cyl), label = after_stat(count), stat = "count")
  )
  expect_identical(h$stat_params$orientation, "y")
  expect_equal(h$values$x, c(11, 7, 14))
  expect_identical(as.character(h$values$y), c("4", "6", "8"))
  # centred on each stacked segment of a horizontal count bar, as ggplot2
  s <- hb_vals(
    vplot(mtcars) |>
      mark_label(
        y = factor(cyl),
        group = factor(am),
        label = after_stat(count),
        stat = "count",
        position = position_stack(vjust = 0.5)
      )
  )
  key <- order(as.character(s$group), as.character(s$y))
  expect_equal(s$x[key], c(9.5, 5, 8, 4, 1.5, 1))
  expect_equal(s$label[key], c(3, 4, 12, 8, 3, 2))
  expect_error(mark_text(vplot(mtcars), x = cyl, stat = "bin"), "stat")
  # the count axis reads "count"
  expect_true(
    .counts_on(
      vplot(mtcars) |>
        mark_text(y = factor(cyl), label = after_stat(count), stat = "count"),
      "x"
    )
  )
})

test_that("text, labels and points stack along horizontal bars (VP-293)", {
  d <- hb_d()
  st <- function(mk, pos) {
    hb_vals(vplot(d) |> mk(y = g, x = v, label = v, group = h, position = pos))
  }
  w <- character(0)
  withCallingHandlers(
    top <- st(mark_text, "stack"),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  expect_length(w, 0L)
  expect_equal(top$x, c(3, 2, 7, 4, 7, 5))
  expect_identical(top$y, d$g)
  expect_equal(
    st(mark_label, position_stack(vjust = 0.5))$x,
    c(2.5, 1, 5.5, 2, 6, 2.5)
  )
  expect_equal(
    st(mark_text, position_fill(vjust = 0.5))$x,
    c(0.8333333, 0.3333333, 0.7857143, 0.2857143, 0.8571429, 0.3571429),
    tolerance = 1e-6
  )
  pt <- hb_vals(
    vplot(d) |> mark_point(y = g, x = v, group = h, position = "stack")
  )
  expect_equal(pt$x, c(3, 2, 7, 4, 7, 5))
  # on the ends of the stacked bars they annotate
  bars <- hb_vals(vplot(d) |> mark_bar(y = g, x = v, fill = h))
  expect_equal(bars$xmax, top$x)
  # vertical stacking is unchanged
  vt <- hb_vals(
    vplot(d) |>
      mark_text(x = g, y = v, label = v, group = h, position = "stack")
  )
  expect_equal(vt$y, c(3, 2, 7, 4, 7, 5))
  # a nudge still moves along its own axis
  nd <- hb_vals(
    vplot(d) |>
      mark_point(y = g, x = v, position = position_nudge(x = 1))
  )
  expect_equal(nd$x, d$v + 1)
})

test_that("text, labels and points dodge along horizontal bars (VP-293)", {
  d <- hb_d()[-6, ]
  for (mk in c(mark_text, mark_label)) {
    # text has no width of its own: dodge across a bar's (VP-327)
    for (pos in list(
      position_dodge(width = 0.9),
      position_dodge2(width = 0.9)
    )) {
      p <- vplot(d) |> mk(y = g, x = v, label = v, group = h, position = pos)
      b <- .build_panels(p)
      pn <- .position_native(b$panels[[1]]$resolved[[1]], b$scales)
      # ggplot2: position_dodge(0.9) along the discrete y
      expect_equal(pn$L$values$y, c(0.775, 1.225, 1.775, 2.225, 3))
      expect_equal(pn$L$values$x, d$v)
    }
  }
  # points: the same centres, read from the drawn scene against a reference
  # layer at the category centres
  p <- vplot(d) |>
    mark_point(
      y = g,
      x = v,
      group = h,
      position = position_dodge(width = 0.9)
    ) |>
    mark_point(y = g, x = 0, data = data.frame(g = c("a", "b", "c")))
  el <- vellum::scene_model(as_vellum_scene(p))$elements
  el <- el[!is.na(el$id), ]
  # device y grows downwards: "a", the first category, is the lowest
  ref <- sort(unique(el$y[startsWith(el$id, "layer-2")]), decreasing = TRUE)
  pts <- el[startsWith(el$id, "layer-1"), ]
  step <- ref[1] - ref[2]
  got <- sort(round(1 + (ref[1] - pts$y) / step, 4))
  expect_equal(got, c(0.775, 1.225, 1.775, 2.225, 3))
  expect_identical(.dodge_axis(hb_layer(p)), "y")
  # dodged text over dodged horizontal bars lands on the bar centres
  bp <- vplot(d) |> mark_bar(y = g, x = v, fill = h, position = "dodge")
  bb <- .build_panels(bp)
  Lb <- bb$panels[[1]]$resolved[[1]]
  g <- .bar_geometry(
    Lb,
    bb$scales$y$map(Lb$values$y),
    bb$scales$y$band_width,
    Lb$n
  )
  expect_equal(g$x, c(0.775, 1.225, 1.775, 2.225, 3))
})

# Device positions of layer `i`'s elements in category units along y, from a
# reference point layer (`ref`) at the category centres a, b, c.
hb_y_units <- function(p, i, ref) {
  el <- vellum::scene_model(as_vellum_scene(p))$elements
  el <- el[!is.na(el$id), ]
  # device y grows downwards: "a", the first category, is the lowest
  r <- sort(unique(el$y[startsWith(el$id, paste0("layer-", ref))]), TRUE)
  e <- el[startsWith(el$id, paste0("layer-", i)), ]
  list(el = e, y = 1 + (r[1] - e$y) / (r[1] - r[2]), step = r[1] - r[2])
}

test_that("horizontal cross-bars draw along x and dodge along y (VP-293)", {
  d <- hb_d()
  p <- vplot(d) |>
    mark_crossbar(
      y = g,
      x = v,
      xmin = v - 1,
      xmax = v + 1,
      group = h,
      position = "dodge"
    ) |>
    mark_point(y = g, x = 0, data = data.frame(g = c("a", "b", "c")))
  expect_identical(.dodge_axis(hb_layer(p)), "y")
  u <- hb_y_units(p, 1, 2)
  box <- u$el[u$el$mark == "rect", ]
  # ggplot2 geom_crossbar(orientation = "y", position_dodge(0.9)): boxes
  # centred at 0.775, 1.225, ... and 0.45 high, 2 wide
  expect_equal(
    sort(round(u$y[u$el$mark == "rect"], 4)),
    c(0.775, 1.225, 1.775, 2.225, 2.775, 3.225)
  )
  expect_equal(unique(round(box$h / u$step, 4)), 0.45)
  expect_true(all(box$w > box$h))
  # text dodged beside it lands on the same centres
  b <- .build_panels(
    vplot(d) |>
      mark_text(
        y = g,
        x = v,
        label = v,
        group = h,
        position = position_dodge(width = 0.9)
      )
  )
  pn <- .position_native(b$panels[[1]]$resolved[[1]], b$scales)
  expect_equal(pn$L$values$y, c(0.775, 1.225, 1.775, 2.225, 2.775, 3.225))
  # a vertical cross-bar still dodges along x
  v <- hb_layer(
    vplot(d) |>
      mark_crossbar(x = g, y = v, ymin = v - 1, ymax = v + 1, group = h)
  )
  expect_identical(.dodge_axis(v), "x")
})

test_that("jitterdodge follows a discrete y, as ggplot2 (VP-293)", {
  d <- hb_d()
  p <- vplot(d) |>
    mark_point(
      y = g,
      x = v,
      color = h,
      position = position_jitterdodge(
        jitter.width = 0,
        jitter.height = 0,
        seed = 1
      )
    ) |>
    mark_point(y = g, x = 0, data = data.frame(g = c("a", "b", "c")))
  u <- hb_y_units(p, 1, 2)
  # ggplot2 layer_data(): dodged along y by 0.75, x untouched
  expect_equal(
    sort(round(u$y, 4)),
    c(0.8125, 1.1875, 1.8125, 2.1875, 2.8125, 3.1875)
  )
  # the default jitter runs along y too, never along the values
  q <- vplot(d) |>
    mark_point(
      y = g,
      x = v,
      color = h,
      position = position_jitterdodge(seed = 1)
    ) |>
    mark_point(y = g, x = 0, data = data.frame(g = c("a", "b", "c")))
  el <- vellum::scene_model(as_vellum_scene(q))$elements
  el <- el[!is.na(el$id), ]
  xs <- el$x[startsWith(el$id, "layer-1")]
  # equal values share a device x (no horizontal jitter): five values, five xs
  expect_length(unique(round(xs, 4)), length(unique(d$v)))
})

test_that("horizontal histograms export to Vega-Lite and back (VP-226)", {
  enc <- function(p) suppressWarnings(spec_to_vegalite(p))$encoding
  e <- enc(vplot(mtcars) |> mark_histogram(y = mpg, bins = 6))
  expect_identical(e$y$field, "mpg")
  expect_true(isTRUE(e$y$bin))
  expect_identical(e$x, list(aggregate = "count"))
  f <- enc(vplot(mtcars) |> mark_freqpoly(y = mpg))
  expect_true(isTRUE(f$y$bin))
  expect_identical(f$x$aggregate, "count")
  # the vertical export is unchanged
  v <- enc(vplot(mtcars) |> mark_histogram(x = mpg))
  expect_true(isTRUE(v$x$bin))
  expect_identical(v$y, list(aggregate = "count"))
  # a density has no Vega-Lite aggregate: said, and the counts exported
  expect_warning(
    d <- spec_to_vegalite(
      vplot(mtcars) |> mark_histogram(y = mpg, x = after_stat(density))
    ),
    "after_stat\\(density\\)"
  )
  expect_true(isTRUE(d$encoding$y$bin))
  expect_identical(d$encoding$x, list(aggregate = "count"))
  # the round trip draws the same horizontal histogram
  r <- spec_from_vegalite(spec_to_vegalite(
    vplot(mtcars) |> mark_histogram(y = mpg)
  ))
  L <- hb_layer(r)
  expect_identical(.bar_orient(L), "y")
  expect_equal(sum(L$values$x), nrow(mtcars))
})

test_that("the spec schema takes orientation and a count text", {
  skip_if_not_installed("jsonvalidate")
  validator <- getExportedValue("jsonvalidate", "json_validator")
  v <- validator(spec_schema(as = "path"), engine = "ajv")
  p <- vplot(mtcars) |>
    mark_histogram(y = mpg, orientation = "y") |>
    mark_text(y = mpg, label = after_stat(count), stat = "count")
  expect_true(v(spec_to_json(p)))
  sch <- spec_schema(as = "list")
  sp <- sch$`$defs`$layer$properties$stat_params$properties
  expect_true("orientation" %in% names(sp))
  expect_match(sch$`$defs`$layer$properties$stat$description, "count")
})

test_that("a horizontal histogram on a sqrt y clamps like a vertical one", {
  d <- data.frame(v = c(0, 0, 1, 4, 9, 16, 25, 2, 3))
  vt <- hb_vals(vplot(d) |> mark_histogram(x = v, bins = 4) |> scale_x_sqrt())
  hz <- hb_vals(vplot(d) |> mark_histogram(y = v, bins = 4) |> scale_y_sqrt())
  expect_equal(hz$x, vt$y)
  expect_equal(hz$ymin, vt$xmin)
  expect_equal(hz$ymax, vt$xmax)
  expect_equal(hz$ymin[1], 0)
})
