# spec_to_vegalite() / spec_from_vegalite(): stats as Vega-Lite bins, aggregates and transforms: histograms, frequency polygons, ECDFs, densities and summaries.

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
    wt$transform[[2]]$joinaggregate[[1]],
    list(op = "sum", field = "w", as = "vellumplot_ecdf_total")
  )
  # a missing weight counts as 0, as in vellumplot: its row stays
  expect_false(any(vapply(
    wt$transform,
    function(t) {
      is.list(t$filter) && identical(t$filter$field, "w")
    },
    NA
  )))
  # a group whose weights sum to 0, which vellumplot skips, draws nothing
  expect_identical(
    wt$transform[[3]]$filter,
    "datum['vellumplot_ecdf_total'] > 0"
  )
  zero <- vplot(data.frame(
    x = 1:4,
    w = c(0, 0, 1, 1),
    g = c("u", "u", "v", "v")
  )) |>
    mark_ecdf(x = x, weight = w, color = g)
  # the build warns that it skips the group, as when it draws
  zl <- suppressWarnings(spec_to_vegalite(zero))
  expect_identical(kinds(zl)[3:4], c("filter", "window"))
  back <- spec_from_vegalite(zl)
  expect_identical(suppressWarnings(spec_to_vegalite(back)), zl)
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

test_that("a density or ECDF axis exports with the plot's title for it and reads it back", {
  d <- data.frame(x = c(1, 2, 2, 3, 5), g = c("u", "u", "v", "v", "v"))
  title_of <- function(p, aes = "y") spec_to_vegalite(p)$encoding[[aes]]$title
  # untitled: the computed name
  expect_identical(title_of(vplot(d) |> mark_density(x = x)), "density")
  expect_identical(title_of(vplot(d) |> mark_ecdf(x = x)), "ecdf")
  # titled by labs() or by the scale's name
  expect_identical(
    title_of(vplot(d) |> mark_density(x = x) |> labs(y = "Share")),
    "Share"
  )
  expect_identical(
    title_of(
      vplot(d) |>
        mark_density(x = x) |>
        scale_y_continuous(name = "Estimate")
    ),
    "Estimate"
  )
  expect_identical(
    title_of(vplot(d) |> mark_ecdf(x = x) |> labs(y = "Cumulative")),
    "Cumulative"
  )
  # along y the computed axis is x
  expect_identical(
    title_of(vplot(d) |> mark_ecdf(y = x) |> labs(x = "Cumulative"), "x"),
    "Cumulative"
  )
  # a blank title draws none
  vl <- spec_to_vegalite(vplot(d) |> mark_density(x = x) |> labs(y = NULL))
  expect_true("title" %in% names(vl$encoding$y))
  expect_null(vl$encoding$y$title)
  # an ECDF's title reads back as its axis name, and exports the same
  for (p in list(
    vplot(d) |> mark_ecdf(x = x) |> labs(y = "Cumulative"),
    vplot(d) |> mark_ecdf(y = x, colour = g) |> labs(x = "Cumulative"),
    vplot(d) |> mark_ecdf(x = x) |> labs(y = NULL),
    vplot(d) |> mark_ecdf(x = x)
  )) {
    vl <- spec_to_vegalite(p)
    back <- expect_no_warning(spec_from_vegalite(vl))
    expect_identical(
      .plot_titles(back)$title[c("x", "y")],
      .plot_titles(p)$title[c("x", "y")]
    )
    expect_identical(spec_to_vegalite(back), vl)
  }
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

test_that("a horizontal density exports its transform and reads back", {
  d <- data.frame(
    len = c(1, 2, 2.5, 3, 5, 1.5, 4, 4.5),
    g = rep(c("u", "v"), 4)
  )
  for (p in list(
    vplot(d) |> mark_density(y = len),
    vplot(d) |> mark_density(y = len, fill = g),
    vplot(d) |> mark_density(y = len, x = after_stat(density))
  )) {
    vl <- expect_no_warning(spec_to_vegalite(p))
    expect_identical(vl$transform[[1]]$density, "len")
    expect_identical(vl$encoding$y$field, "len")
    expect_identical(vl$encoding$x$field, "density")
    expect_identical(vl$mark$orient, "horizontal")
    expect_true(vegalite_validator()(spec_to_vegalite(p, json = TRUE)))
    back <- expect_no_warning(spec_from_vegalite(spec_to_vegalite(
      p,
      json = TRUE
    )))
    expect_identical(back@layers[[1]]@stat, "density")
    expect_identical(plot_svg(back), plot_svg(p))
  }
})

test_that("a density export reads back as the density stat", {
  d <- data.frame(
    len = c(1, 2, 2.5, 3, 5, 1.5, 4, 4.5),
    g = rep(c("u", "v"), 4),
    h = rep(c("p", "q"), each = 4)
  )
  for (p in list(
    vplot(d) |> mark_density(x = len),
    vplot(d) |> mark_density(x = len, bw = 0.5),
    vplot(d) |> mark_density(x = len, fill = g),
    vplot(d) |> mark_density(x = len, fill = g, position = "stack"),
    vplot(d) |> mark_density(x = len, fill = g, position = "fill"),
    vplot(d) |> mark_line(x = len, colour = g, stat = "density"),
    vplot(d) |> mark_density(x = len) |> labs(y = "Share"),
    vplot(d) |> mark_density(x = len) |> labs(y = NULL),
    vplot(d) |> mark_density(x = len, colour = g) |> facet_wrap(vars(h)),
    vplot(d) |> mark_density(x = len) |> mark_rug(x = len),
    vplot(d) |> mark_density(x = log(len))
  )) {
    # (an expression channel is reported by the export)
    vl <- suppressWarnings(spec_to_vegalite(p, json = TRUE))
    back <- expect_no_warning(spec_from_vegalite(vl))
    density_layer <- back@layers[[1]]
    expect_identical(density_layer@stat, "density")
    expect_false("y" %in% names(density_layer@encoding))
    expect_identical(plot_svg(back), plot_svg(p))
  }
})

test_that("a density transform of another shape reads as the density stat, reporting what it drops", {
  vl <- list(
    data = list(values = lapply(c(1, 2, 2.5, 4), function(v) list(a = v))),
    transform = list(list(density = "a", counts = TRUE)),
    mark = "area",
    encoding = list(
      x = list(field = "value", type = "quantitative"),
      y = list(field = "density", type = "quantitative")
    )
  )
  expect_warning(back <- spec_from_vegalite(vl), "density\\s+counts")
  expect_identical(back@layers[[1]]@stat, "density")
  expect_identical(
    rlang::as_label(rlang::quo_get_expr(back@layers[[1]]@encoding$x@expr)),
    "a"
  )
})

test_that("a negative or non-numeric density bandwidth is reported and left to the default", {
  for (bw in list(-1, "wide")) {
    vl <- list(
      data = list(values = lapply(c(1, 2, 2.5, 4), function(v) list(a = v))),
      transform = list(list(density = "a", bandwidth = bw)),
      mark = "area",
      encoding = list(
        x = list(field = "value", type = "quantitative"),
        y = list(field = "density", type = "quantitative")
      )
    )
    expect_warning(back <- spec_from_vegalite(vl), "density\\s+bandwidth")
    expect_identical(back@layers[[1]]@stat, "density")
    expect_null(back@layers[[1]]@stat_params$bw)
  }
})
