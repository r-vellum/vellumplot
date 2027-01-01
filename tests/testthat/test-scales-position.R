# Position scales: discrete limits, transforms, explicit breaks, limits,
# limits functions, date scales and secondary axes.

test_that("scale_x_discrete(limits=) reorders / subsets levels", {
  p <- vplot(mtcars) |>
    mark_bar(x = factor(cyl)) |>
    scale_x_discrete(limits = c("8", "4", "6"))
  x <- train_scales(p)$x
  expect_identical(x$labels, c("8", "4", "6"))
  expect_identical(x$map("8"), 1L)
  expect_identical(x$map("6"), 3L)
})

test_that("scale_y_discrete(limits=) reorders / subsets levels on the y axis", {
  p <- vplot(mtcars) |>
    mark_point(x = mpg, y = factor(cyl)) |>
    scale_y_discrete(limits = c("8", "4", "6"))
  y <- train_scales(p)$y
  expect_identical(y$labels, c("8", "4", "6"))
  expect_identical(y$map("8"), 1L)
  expect_identical(y$map("6"), 3L)
})

test_that("a function as discrete limits takes the trained levels, as ggplot2", {
  d <- data.frame(g = factor(c("a", "b", "c"), levels = c("a", "b", "c", "z")))
  x <- train_scales(
    vplot(d) |> mark_bar(x = g) |> scale_x_discrete(limits = rev)
  )$x
  # the unused level "z" is dropped before the function sees the levels
  expect_identical(x$labels, c("c", "b", "a"))
  expect_identical(x$map("c"), 1L)
  expect_identical(x$map("a"), 3L)
  y <- train_scales(
    vplot(d) |>
      mark_point(x = 1, y = g) |>
      scale_y_discrete(limits = rev, drop = FALSE)
  )$y
  expect_identical(y$labels, c("z", "c", "b", "a"))
  # ggplot2 trains a missing value as the last level, so `rev` puts its
  # band first
  dn <- data.frame(g = c("a", "b", NA), v = 1:3)
  xn <- train_scales(
    vplot(dn) |> mark_point(x = g, y = v) |> scale_x_discrete(limits = rev)
  )$x
  expect_identical(xn$labels, c("NA", "b", "a"))
  expect_identical(xn$map(c("a", NA)), c(3L, 1L))
  # a function that keeps some levels shows only those
  xs <- train_scales(
    vplot(dn) |>
      mark_point(x = g, y = v) |>
      scale_x_discrete(limits = function(l) l[-1])
  )$x
  expect_identical(xs$labels, c("b", "NA"))
  # the plot draws
  f <- withr::local_tempfile(fileext = ".svg")
  expect_no_error(render_plot(
    vplot(dn) |> mark_point(x = g, y = v) |> scale_x_discrete(limits = rev),
    f
  ))
})

test_that("rows outside a discrete limits function's levels are removed with a warning", {
  d <- data.frame(g = c("a", "b", "b", NA), v = 1:4)
  keep_b <- function(l) setdiff(l, "b")
  for (add in list(
    function(p) mark_point(p, x = g, y = v),
    function(p) mark_bar(p, x = g, y = v, stat = "identity"),
    function(p) mark_line(p, x = g, y = v)
  )) {
    p <- add(vplot(d)) |> scale_x_discrete(limits = keep_b)
    expect_warning(
      build_panels(p),
      "Removed 2 rows containing missing values or values outside the scale range"
    )
  }
  # the missing values keep their band when the function keeps them, and are
  # counted with the others when it drops them
  p <- vplot(d) |>
    mark_point(x = g, y = v) |>
    scale_x_discrete(limits = function(l) setdiff(l, c("b", NA)))
  expect_warning(build_panels(p), "Removed 3 rows")
  # a free axis takes each panel's levels
  d2 <- data.frame(
    g = c("a", "b", "c", "a", "b", "d"),
    f = rep(c("u", "w"), each = 3),
    v = 1:6
  )
  p <- vplot(d2) |>
    mark_point(x = g, y = v) |>
    facet_wrap(~f, scales = "free_x") |>
    scale_x_discrete(limits = function(l) l[-1])
  expect_warning(build_panels(p), "Removed 2 rows")
  # a function that keeps every level removes nothing
  expect_no_warning(build_panels(
    vplot(d2) |> mark_point(x = g, y = v) |> scale_x_discrete(limits = rev)
  ))
})

test_that("a discrete limits function must return levels", {
  d <- data.frame(g = c("a", "b"))
  p <- vplot(d) |>
    mark_bar(x = g) |>
    scale_x_discrete(limits = function(l) list(l))
  expect_error(train_scales(p), "must return a vector of levels")
})

test_that("default continuous labels don't group thousands (#27)", {
  # A 4-digit continuous variable (years, IDs) must render as "2010", not the
  # grouped "2 010" scales inserts by default.
  df <- data.frame(year = 2007:2025, n = seq_along(2007:2025))
  p <- vplot(df) |> mark_line(x = year, y = n)
  x <- train_scales(p)$x
  expect_true("2010" %in% x$labels)
  expect_false(any(grepl("[[:space:],]", x$labels)))
})

test_that("trans is a soft-deprecated alias of transform", {
  withr::local_options(lifecycle_verbosity = "warning")
  by_transform <- train_scales(
    cars_pts() |> scale_y_continuous(transform = "log10")
  )$y
  expect_warning(
    by_trans <- train_scales(
      cars_pts() |> scale_y_continuous(trans = "log10")
    )$y,
    "transform"
  )
  expect_identical(by_trans$transform, by_transform$transform)
  expect_identical(by_trans$labels, by_transform$labels)
  expect_warning(scale_x_continuous(cars_pts(), trans = "sqrt"), "transform")
  # the shortcuts set the transform without a warning
  expect_no_warning(scale_x_log10(cars_pts()))
})

test_that("transform = 'sqrt' transforms the map and is continuous", {
  p <- cars_pts() |> scale_y_continuous(transform = "sqrt")
  y <- train_scales(p)$y
  expect_equal(y$map(16), 4)
  expect_false(y$discrete)
})

test_that("transform = 'symlog' is symmetric, linear through zero, log in the tails", {
  p <- vplot(data.frame(x = c(-100, -1, 0, 1, 100), y = 1:5)) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(transform = "symlog")
  x <- train_scales(p)$x
  # sign(x) * log10(1 + |x|): zero stays put, and it is odd-symmetric
  expect_equal(x$map(0), 0)
  expect_equal(x$map(9), -x$map(-9))
  # compresses the tails: 100 is far less than 100x the position of 1
  expect_lt(x$map(100) / x$map(1), 10)
  expect_false(x$discrete)
})

test_that("symlog breaks sit at zero and signed powers of ten within range", {
  expect_equal(
    vellumplot:::.symlog_breaks(c(-100, 100)),
    c(-100, -10, -1, 0, 1, 10, 100)
  )
  expect_equal(vellumplot:::.symlog_breaks(c(0, 500)), c(0, 1, 10, 100))
})

test_that("a symlog axis reports its transform in the panel scales descriptor", {
  s <- scene_model_of(
    vplot(data.frame(x = c(-10, 0, 10), y = 1:3)) |>
      mark_point(x = x, y = y) |>
      scale_x_continuous(transform = "symlog")
  )$panels
  i <- match("panel-1-1", s$name)
  expect_equal(s$meta[[i]]$scales$x$transform, "symlog")
})

test_that("trans='reverse' flips the axis via a decreasing domain", {
  p <- cars_pts() |> scale_x_continuous(transform = "reverse")
  x <- train_scales(p)$x
  # The data mapping stays identity; the domain decreases so the axis reverses
  # (negating the data too would double-flip and cancel out).
  expect_equal(x$map(3), 3)
  expect_gt(x$domain[1], x$domain[2])
})

test_that("segment endpoints (yend) and a literal baseline both train the axis", {
  # A segment-only plot must derive its y-domain from both the baseline (`y = 0`,
  # a positional literal) and the endpoint (`yend`); otherwise the domain
  # collapses onto 0 and the sticks render off-panel.
  d <- data.frame(i = 1:4, v = c(2, 5, 9, 12))
  p <- vplot(d) |> mark_segment(x = i, y = 0, xend = i, yend = v)
  y <- train_scales(p)$y
  expect_lte(y$domain[1], 0)
  expect_gte(y$domain[2], 12)
})

test_that("an unknown transform errors", {
  p <- cars_pts() |> scale_x_continuous(transform = "wobble")
  expect_error(train_scales(p), "transform")
})

test_that("a scales transform name works as its transform object", {
  d <- data.frame(x = c(0.5, 1, 2, 3), y = 1:4)
  p <- vplot(d) |> mark_point(x = x, y = y)
  for (nm in c("exp", "reciprocal", "log", "log2", "log1p", "pseudo_log")) {
    by_name <- train_scales(p |> scale_x_continuous(transform = nm))$x
    by_obj <- train_scales(
      p |> scale_x_continuous(transform = scales::as.transform(nm))
    )$x
    expect_equal(by_name$map(d$x), by_obj$map(d$x), info = nm)
    expect_equal(by_name$domain, by_obj$domain, info = nm)
    expect_equal(by_name$breaks, by_obj$breaks, info = nm)
    expect_identical(by_name$labels, by_obj$labels, info = nm)
    expect_identical(by_name$transform, by_obj$transform, info = nm)
  }
  # the y axis and the plotted scene too
  s <- scene_model_of(p |> scale_y_continuous(transform = "reciprocal"))$panels
  i <- match("panel-1-1", s$name)
  expect_equal(s$meta[[i]]$scales$y$transform, "reciprocal")
})

test_that("a decreasing transform runs its axis as ggplot2 does", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(x = c(0.5, 3), y = 1:2)
  p <- vplot(d) |> mark_point(x = x, y = y)
  x <- train_scales(p |> scale_x_continuous(transform = "reciprocal"))$x
  g <- ggplot2::ggplot_build(
    ggplot2::ggplot(d, ggplot2::aes(x, y)) +
      ggplot2::geom_point() +
      ggplot2::scale_x_continuous(transform = "reciprocal")
  )
  expect_equal(x$domain, g$layout$panel_params[[1]]$x.range)
  # so x = 0.5 (1/x = 2) is drawn right of x = 3
  expect_gt(x$map(0.5), x$map(3))
  # the transform object too
  xo <- train_scales(
    p |> scale_x_continuous(transform = scales::transform_reciprocal())
  )$x
  expect_equal(xo$domain, x$domain)
  # limits given high-to-low still reverse the axis, and "reverse" still
  # reverses it
  lim <- train_scales(
    p |> scale_x_continuous(transform = "reciprocal", limits = c(3, 0.5))
  )$x
  expect_gt(lim$domain[1], lim$domain[2])
  desc <- train_scales(p |> scale_x_continuous(limits = c(3, 0.5)))$x
  expect_gt(desc$domain[1], desc$domain[2])
  for (rv in list("reverse", scales::transform_reverse())) {
    r <- train_scales(p |> scale_x_continuous(transform = rv))$x
    expect_gt(r$domain[1], r$domain[2])
  }
})

test_that("explicit position breaks/labels are honoured", {
  p <- cars_pts() |>
    scale_x_continuous(breaks = c(2, 4), labels = c("two", "four"))
  x <- train_scales(p)$x
  expect_equal(x$breaks, c(2, 4))
  expect_identical(x$labels, c("two", "four"))
})

test_that("log10 transform is preserved (breaks within range, log-mapped)", {
  d <- data.frame(x = c(1, 10, 100, 1000), y = 1:4)
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(transform = "log10")
  x <- train_scales(p)$x
  expect_equal(x$map(100), 2) # log10(100)
  expect_true(all(x$breaks >= log10(1) - 1e-9 & x$breaks <= log10(1000) + 1e-9))
})

test_that("scale_x/y_continuous(expand=) controls axis padding and round-trips", {
  dom <- function(p, aes = "x") {
    build_panels(p)$scales[[aes]]$domain
  }
  p <- cars_pts()
  # default keeps ~5% breathing room beyond the data
  expect_gt(diff(dom(p)), diff(range(mtcars$wt)))
  # expand = c(0, 0) clamps exactly to the data range
  expect_equal(dom(p |> scale_x_continuous(expand = c(0, 0))), range(mtcars$wt))
  # additive term pads in data units
  expect_equal(
    dom(p |> scale_x_continuous(expand = c(0, 1))),
    range(mtcars$wt) + c(-1, 1)
  )
  # round-trips through a spec
  q <- from_spec(as_spec(p |> scale_y_continuous(expand = c(0, 0))))
  expect_equal(q@scales[[1]]@expand, c(0, 0))
  # invalid values are rejected up front
  expect_error(scale_x_continuous(p, expand = -1), "non-negative")
  expect_error(scale_x_continuous(p, expand = c(1, 2, 3)), "length 1 or 2")
})

# lims()/xlim()/ylim(): shortcuts that declare a scale carrying only its limits.

test_that("xlim()/ylim() set a continuous position window", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> xlim(0, 6)
  b <- vellumplot:::.build_panels(p)
  # expanded 5% around c(0, 6)
  expect_equal(b$scales$x$domain, scales::expand_range(c(0, 6), mul = 0.05))

  p2 <- cars_pts() |> ylim(10, 35)
  b2 <- build_panels(p2)
  expect_equal(b2$scales$y$domain, scales::expand_range(c(10, 35), mul = 0.05))
})

test_that("lims() dispatches per named aesthetic", {
  p <- cars_pts() |> lims(x = c(0, 6), y = c(10, 35))
  b <- build_panels(p)
  expect_equal(b$scales$x$domain, scales::expand_range(c(0, 6), mul = 0.05))
  expect_equal(b$scales$y$domain, scales::expand_range(c(10, 35), mul = 0.05))
})

test_that("a character xlim sets discrete levels (order/subset)", {
  df <- data.frame(g = c("a", "b", "c"), y = c(1, 2, 3))
  p <- vplot(df) |> mark_bar(x = g, y = y) |> xlim("c", "a")
  # the "b" row is outside the levels: removed with a warning
  expect_warning(b <- build_panels(p), "Removed 1 row")
  expect_equal(b$scales$x$labels, c("c", "a"))
})

test_that("a descending continuous limit reverses the axis", {
  p <- cars_pts() |> xlim(6, 0)
  b <- build_panels(p)
  expect_gt(b$scales$x$domain[1], b$scales$x$domain[2])
})

test_that("a bar's zero baseline does not un-reverse a descending user limit", {
  # mark_bar forces include_zero; range(c(rng, 0)) used to sort ascending and
  # cancel the reverse. Explicit limits must win, order preserved.
  df <- data.frame(g = c("a", "b", "c"), y = c(3, 1, 2))
  p <- vplot(df) |> mark_bar(x = g, y = y) |> ylim(10, 0)
  b <- build_panels(p)
  expect_gt(b$scales$y$domain[1], b$scales$y$domain[2]) # stays descending
})

test_that("continuous limits must be length 2, and lims args must be named", {
  expect_error(
    cars_pts() |> xlim(1, 2, 3),
    "length-2"
  )
  expect_error(
    cars_pts() |> lims(c(0, 1)),
    "named"
  )
})

test_that("a plot with limits still renders", {
  expect_renders(vplot(mtcars) |> mark_point(x = wt, y = mpg) |> xlim(0, 6))
})

# Input validation turns cryptic low-level failures / silent misbehaviour
# into clear errors.

# --- continuous scale limits / range must be length-2 -------------------

test_that("scale_x/y_continuous(limits=) rejects a non-length-2 vector", {
  p <- cars_pts()
  expect_error(
    scale_x_continuous(p, limits = c(1, 2, 3)),
    "length-2"
  )
  expect_error(
    scale_y_continuous(p, limits = 5),
    "length-2"
  )
})

test_that("scale_x/y_continuous(limits=) must be numbers, NA or a function", {
  p <- cars_pts()
  expect_snapshot(error = TRUE, {
    scale_x_continuous(p, limits = c("a", "b"))
    scale_y_continuous(p, limits = as.Date(c("2020-01-01", "2020-02-01")))
  })
  # an NA end, or both, is taken from the data
  expect_equal(
    train_scales(scale_x_continuous(p, limits = c(NA, 10)))$x$data_range,
    c(min(mtcars$wt), 10)
  )
  expect_equal(
    train_scales(scale_x_continuous(p, limits = c(NA, NA)))$x$data_range,
    range(mtcars$wt)
  )
})

test_that("a function as continuous limits maps the trained range", {
  p <- cars_pts()
  seen <- NULL
  x <- build_panels(
    scale_x_continuous(p, limits = function(r) {
      seen <<- r
      c(0, r[2] * 2)
    })
  )$scales$x
  expect_equal(seen, range(mtcars$wt))
  expect_equal(x$data_range, c(0, max(mtcars$wt) * 2))
  # the range a stat trains: a histogram's counts on y
  h <- vplot(data.frame(v = c(1, 1, 2, 3))) |>
    mark_histogram(x = v, binwidth = 1) |>
    scale_y_continuous(limits = function(r) c(0, r[2] + 1))
  expect_equal(build_panels(h)$scales$y$data_range, c(0, 3))
  # on a transformed axis it sees and returns data units
  y <- build_panels(
    scale_y_log10(p, limits = function(r) c(r[1] / 10, r[2]))
  )$scales$y
  expect_equal(y$data_range, c(min(mtcars$mpg) / 10, max(mtcars$mpg)))
  expect_snapshot(
    build_panels(scale_x_continuous(p, limits = function(r) "a")),
    error = TRUE
  )
  # the scales trained outside a panel build (an animation's frozen scales)
  # call it too
  expect_equal(
    train_scales(scale_x_continuous(p, limits = function(r) {
      c(0, 10)
    }))$x$data_range,
    c(0, 10)
  )
})

test_that("a function as limits maps each free panel's own range, as ggplot2", {
  seen <- list()
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~cyl, scales = "free_x") |>
    scale_x_continuous(limits = function(r) {
      seen[[length(seen) + 1L]] <<- r
      c(0, r[2])
    })
  panels <- build_panels(p)$panels
  by_cyl <- lapply(split(mtcars$wt, mtcars$cyl), range)
  for (i in seq_along(panels)) {
    expect_equal(panels[[i]]$x_sc$data_range, c(0, by_cyl[[i]][2]))
  }
  for (r in by_cyl) {
    expect_true(any(vapply(seen, function(s) isTRUE(all.equal(s, r)), NA)))
  }
  # a histogram bins each panel over its own limits
  h <- vplot(mtcars) |>
    mark_histogram(x = wt, bins = 5) |>
    facet_wrap(~cyl, scales = "free_x") |>
    scale_x_continuous(limits = function(r) r + c(-1, 1))
  bins <- lapply(build_panels(h)$panels, function(p) as.numeric(p$bin_range$x))
  expect_equal(bins, unname(lapply(by_cyl, function(r) r + c(-1, 1))))
})

test_that("a function as limits drops each free panel's rows outside them before the stat, as ggplot2", {
  skip_if_not_installed("ggplot2")
  lf <- function(r) c(r[1] + 1, r[2])
  for (facet in c("wrap", "grid")) {
    p <- vplot(mtcars) |> mark_density(x = mpg)
    g <- ggplot2::ggplot(mtcars, ggplot2::aes(mpg)) + ggplot2::geom_density()
    if (facet == "wrap") {
      p <- facet_wrap(p, ~cyl, scales = "free_x")
      g <- g + ggplot2::facet_wrap(~cyl, scales = "free_x")
    } else {
      p <- facet_grid(p, am ~ cyl, scales = "free_x")
      g <- g + ggplot2::facet_grid(am ~ cyl, scales = "free_x")
    }
    p <- scale_x_continuous(p, limits = lf)
    g <- g + ggplot2::scale_x_continuous(limits = lf)
    # the rows below each panel's limits are removed, and counted
    expect_warning(
      panels <- build_panels(p)$panels,
      "Removed 6 rows"
    )
    theirs <- suppressWarnings(ggplot2::layer_data(g))
    for (i in seq_along(panels)) {
      expect_equal(
        panels[[i]]$resolved[[1]]$values$y,
        theirs$y[theirs$PANEL == i],
        tolerance = 1e-6,
        info = paste(facet, "panel", i)
      )
    }
  }
})

test_that("a function as limits drops the rows outside its limits for the data range before the stat, as ggplot2", {
  skip_if_not_installed("ggplot2")
  seen <- list()
  lf <- function(r) {
    seen[[length(seen) + 1L]] <<- r
    c(r[1] + 2, r[2])
  }
  facets <- list(
    none = list(identity, NULL),
    wrap = list(
      function(p) facet_wrap(p, ~cyl, scales = "free_x"),
      ggplot2::facet_wrap(~cyl, scales = "free_x")
    ),
    grid = list(
      function(p) facet_grid(p, am ~ cyl, scales = "free_x"),
      ggplot2::facet_grid(am ~ cyl, scales = "free_x")
    )
  )
  for (nm in names(facets)) {
    seen <- list()
    p <- vplot(mtcars) |>
      mark_smooth(x = wt, y = mpg, method = "lm", formula = y ~ x) |>
      facets[[nm]][[1]]() |>
      scale_y_continuous(limits = lf)
    built <- suppressWarnings(build_panels(p))
    # first on mpg's own range, which removes the rows below 12.4 before the
    # fit
    expect_equal(seen[[1]], range(mtcars$mpg), info = nm)
    g <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
      ggplot2::geom_smooth(method = "lm", formula = y ~ x) +
      facets[[nm]][[2]] +
      ggplot2::scale_y_continuous(limits = lf)
    gb <- suppressWarnings(ggplot2::ggplot_build(g))
    # then on the fitted range, for the axis
    expect_equal(
      built$scales$y$data_range,
      gb$layout$panel_scales_y[[1]]$get_limits(),
      tolerance = 1e-6,
      info = nm
    )
    theirs <- gb$data[[1]]
    for (i in seq_along(built$panels)) {
      expect_equal(
        built$panels[[i]]$resolved[[1]]$values$y,
        theirs$y[theirs$PANEL == i],
        tolerance = 1e-6,
        info = paste(nm, "panel", i)
      )
    }
  }
})

test_that("a function as limits removes the elements outside its final limits after the stat, as ggplot2", {
  skip_if_not_installed("ggplot2")
  # the drawn elements and the "after the stat" count of a plot
  ours <- function(p) {
    w <- character()
    b <- withCallingHandlers(
      build_panels(p),
      warning = function(x) {
        w <<- c(w, conditionMessage(x))
        invokeRestart("muffleWarning")
      }
    )
    drawn <- sum(vapply(
      b$panels,
      function(pn) sum(!is.na(pn$resolved[[1]]$values$y)),
      integer(1)
    ))
    late <- regmatches(
      w,
      regexpr(
        "[0-9]+(?= rows? containing values outside the scale range after)",
        w,
        perl = TRUE
      )
    )
    list(drawn = drawn, late = as.integer(late %||% 0L))
  }
  theirs <- function(g) {
    d <- suppressWarnings(ggplot2::layer_data(g))
    y <- if ("ymax" %in% names(d)) d$ymax else d$y
    sum(is.finite(d$x) & is.finite(y))
  }
  half <- function(r) c(0, r[2] / 2)
  lf <- function(r) c(r[1] + 2, r[2])
  free <- function(p) facet_wrap(p, ~cyl, scales = "free_x")
  gfree <- ggplot2::facet_wrap(~cyl, scales = "free_x")
  cases <- list(
    histogram = list(
      vplot(mtcars) |> mark_histogram(x = mpg, bins = 8),
      ggplot2::ggplot(mtcars, ggplot2::aes(mpg)) +
        ggplot2::geom_histogram(bins = 8),
      half,
      3L
    ),
    points = list(
      vplot(mtcars) |> mark_point(x = wt, y = mpg),
      ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point(),
      lf,
      6L
    )
  )
  for (nm in names(cases)) {
    cs <- cases[[nm]]
    for (facet in c("fixed", "free")) {
      p <- cs[[1]]
      g <- cs[[2]]
      if (facet == "free") {
        p <- free(p)
        g <- g + gfree
      }
      got <- ours(scale_y_continuous(p, limits = cs[[3]]))
      want <- theirs(g + ggplot2::scale_y_continuous(limits = cs[[3]]))
      info <- paste(nm, facet)
      expect_identical(got$drawn, want, info = info)
      if (facet == "fixed") {
        expect_identical(got$late, cs[[4]], info = info)
      }
    }
  }
})

test_that("a limits function on a reversed scale sees its range high to low, as ggplot2", {
  seen <- NULL
  b <- build_panels(
    vplot(mtcars) |>
      mark_point(x = mpg, y = wt) |>
      scale_x_reverse(limits = function(r) {
        seen <<- r
        c(r[1] + 1, r[2])
      })
  )
  expect_identical(seen, rev(range(mtcars$mpg)))
  expect_equal(b$scales$x$data_range, c(10.4, 34.9))
})

test_that("summary() shows a function as limits", {
  withr::local_options(cli.width = 200)
  out <- cli::cli_fmt(summary(
    cars_pts() |> scale_x_continuous(limits = function(r) r)
  ))
  expect_match(out, "domain[<function>]", fixed = TRUE, all = FALSE)
})

test_that("date and time position scales reject limits that are not two values of their class", {
  p <- cars_pts()
  # a single limit, or three, gives the continuous scales' error
  expect_error(
    scale_x_time(p, limits = .new_hms(5)),
    "length-2",
    class = "rlang_error"
  )
  expect_error(
    scale_y_date(p, limits = as.Date("2020-01-01")),
    "length-2",
    class = "rlang_error"
  )
  expect_error(
    scale_x_datetime(p, limits = Sys.time() + 1:3),
    "length-2",
    class = "rlang_error"
  )
  # limits of another class, as ggplot2's date transforms refuse them
  expect_error(
    scale_x_date(p, limits = c("2020-01-01", "2020-02-01")),
    "<Date>"
  )
  expect_error(
    scale_x_datetime(p, limits = as.Date(c("2020-01-01", "2020-02-01"))),
    "<POSIXct>"
  )
  expect_error(scale_y_time(p, limits = Sys.Date() + 0:1), "times of day")
  # an NA end, and seconds on a time scale, are limits
  expect_no_error(scale_x_date(p, limits = as.Date(c("2020-01-01", NA))))
  expect_no_error(scale_x_date(p, limits = c(NA, NA)))
  expect_no_error(scale_x_time(p, limits = c(0, 3600)))
  # date-times on a time scale are their seconds since 1970, as in ggplot2
  d <- data.frame(t = .new_hms(c(3600, 30000)), v = 1:2)
  lim <- as.POSIXct(c("1970-01-01 01:00", "1970-01-01 10:00"), tz = "UTC")
  x <- .build_panels(
    vplot(d) |> mark_point(x = t, y = v) |> scale_x_time(limits = lim)
  )$scales$x
  expect_identical(x$labels[c(1, length(x$labels))], c("02:00:00", "10:00:00"))
})

test_that("date_minor_breaks steps the minor breaks of date and time axes", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(day = as.Date("2020-01-01") + 0:120, y = 1)
  p <- vplot(d) |>
    mark_line(x = day, y = y) |>
    scale_x_date(date_breaks = "1 month", date_minor_breaks = "1 week")
  x <- build_panels(p)$scales$x
  g <- ggplot2::ggplot_build(
    ggplot2::ggplot(d, ggplot2::aes(day, y)) +
      ggplot2::geom_line() +
      ggplot2::scale_x_date(
        date_breaks = "1 month",
        date_minor_breaks = "1 week"
      )
  )
  expect_equal(
    x$minor_breaks,
    as.numeric(g$layout$panel_params[[1]]$x$get_breaks_minor())
  )
  # the minor ticks of guide_axis(minor.ticks = TRUE) follow them
  expect_equal(.minor_in_domain(x), x$minor_breaks)
  # a minor break at a major one is left to the major gridline
  y <- build_panels(
    vplot(d) |>
      mark_point(x = y, y = day) |>
      scale_y_date(date_breaks = "1 month", date_minor_breaks = "1 day")
  )$scales$y
  expect_false(any(y$minor_breaks %in% y$breaks))
  days <- seq(ceiling(min(y$domain)), floor(max(y$domain)))
  expect_setequal(c(y$minor_breaks, y$breaks), days)
  # times of day step by it too
  t <- data.frame(t = .new_hms(c(3600, 30000)), y = 1:2)
  x <- build_panels(
    vplot(t) |>
      mark_point(x = t, y = y) |>
      scale_x_time(date_breaks = "2 hours", date_minor_breaks = "1 hour")
  )$scales$x
  expect_identical(x$minor_breaks, 3600 * c(1, 3, 5, 7))
  # without it, minor breaks sit midway between the breaks
  expect_null(build_panels(cars_pts())$scales$x$minor_breaks)
  # it round-trips through the JSON spec
  back <- spec_from_json(spec_to_json(p))
  expect_identical(.scale_for(back, "x")@date_minor_breaks, "1 week")
  expect_error(
    scale_x_datetime(p, date_minor_breaks = 7),
    "must be a single interval string"
  )
})

test_that("a date scale refuses an interval it cannot step by when it is built", {
  d <- data.frame(day = as.Date("2020-01-01") + 0:100, y = 1:101)
  p <- vplot(d) |> mark_line(x = day, y = y)
  expect_snapshot(error = TRUE, {
    scale_x_date(p, date_breaks = "1 fortnight")
    scale_y_date(p, date_minor_breaks = "6 hours")
    scale_x_datetime(p, date_breaks = "1 DSTday")
    scale_x_time(p, date_minor_breaks = "x mins")
    scale_x_date(p, date_breaks = 14)
    scale_x_time(p, date_breaks = 14)
  })
  # every unit the axes step by is accepted
  for (w in c("2 days", "1 week", "3 months", "10 years")) {
    expect_no_error(scale_x_date(p, date_breaks = w, date_minor_breaks = w))
  }
  for (w in c("30 secs", "15 mins", "6 hours", "1 day", "1 month")) {
    expect_no_error(scale_x_datetime(p, date_breaks = w))
    expect_no_error(scale_x_time(p, date_breaks = w))
  }
})

test_that("valid length-2 continuous limits still work", {
  p <- cars_pts() |> scale_x_continuous(limits = c(0, 6))
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that("scale_size/alpha/edge_width limits and range are validated", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, size = hp)
  expect_error(scale_size(p, limits = 5), "length-2")
  expect_error(scale_size(p, range = c(1, 2, 3)), "length-2")
  expect_error(scale_size(p, limits = c("a", "b")), "must be numeric")
  expect_error(scale_alpha(p, range = 0.5), "length-2")
  expect_error(scale_edge_width(p, limits = 1), "length-2")
  expect_error(scale_edge_alpha(p, range = c(1, 2, 3)), "length-2")
})

test_that("scale_size_area validates limits and max_size", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, size = hp)
  expect_error(scale_size_area(p, limits = c(1, 2, 3)), "length-2")
  expect_error(scale_size_area(p, max_size = c(1, 2)), "single positive")
  expect_error(scale_size_area(p, max_size = -1), "single positive")
})

test_that("the shortcut path (xlim) already-validated behaviour is unchanged", {
  p <- cars_pts()
  expect_error(xlim(p, 1, 2, 3), "length-2")
})

test_that("sec_axis(guide = ) and dup_axis(guide = ) take a guide_axis() or \"none\"", {
  expect_identical(
    sec_axis(~ . * 2, guide = guide_axis(angle = 90))@own_guide$angle,
    90
  )
  expect_identical(dup_axis(guide = guide_none())@own_guide, "none")
  expect_identical(dup_axis(guide = "none")@own_guide, "none")
  # the default (waiver()) and NULL leave the guide to be derived
  expect_null(sec_axis(~ . * 2, guide = waiver())@own_guide)
  expect_null(dup_axis(guide = NULL)@own_guide)
  expect_error(sec_axis(~ . * 2, guide = guide_legend()), "guide_axis")
  # it wins over the guide a dup_axis() derives from its scale
  sc <- train_scales(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      scale_x_continuous(
        guide = guide_axis(minor.ticks = TRUE),
        sec.axis = dup_axis(guide = guide_axis(angle = 45))
      )
  )$x
  expect_identical(sc$sec$axis_guide$angle, 45)
  expect_false(isTRUE(sc$sec$axis_guide$minor.ticks))
  expect_true(sc$axis_guide$minor.ticks)
})
