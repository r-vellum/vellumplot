# Missing values follow ggplot2 -- a missing category is a trailing "NA"
# level, a missing facet value a trailing "NA" panel, and a row missing a
# continuous position is removed with one warning per layer.

drawn_rows <- function(p) {
  pr <- attr(vellum::as_vellum_scene(p), "vellumplot_provenance")
  sort(unique(unlist(lapply(pr, function(e) e$rows))))
}

test_that("a discrete position keeps NA as a trailing level", {
  df <- data.frame(g = c("b", NA, "a", "b"), y = 1:4)
  b <- .build_panels(vplot(df) |> mark_point(x = g, y = y))
  sc <- b$scales$x
  expect_identical(sc$labels, c("a", "b", "NA"))
  expect_identical(sc$map(c("a", NA, "b")), c(1L, 3L, 2L))
  # every row is drawn, the NA one included
  expect_identical(drawn_rows(vplot(df) |> mark_point(x = g, y = y)), 1:4)
})

test_that("a factor position appends NA after its declared levels", {
  df <- data.frame(
    g = factor(c("lo", NA, "hi"), levels = c("lo", "hi")),
    y = 1:3
  )
  b <- .build_panels(vplot(df) |> mark_point(x = g, y = y))
  expect_identical(b$scales$x$labels, c("lo", "hi", "NA"))
})

test_that("explicit discrete limits decide what is shown, NA not added", {
  df <- data.frame(g = c("b", NA, "a"), y = 1:3)
  # the NA row is outside the limits: removed with the usual warning
  expect_warning(
    b <- .build_panels(
      vplot(df) |>
        mark_point(x = g, y = y) |>
        scale_x_discrete(limits = c("a", "b"))
    ),
    "Removed 1 row"
  )
  expect_identical(b$scales$x$labels, c("a", "b"))
})

test_that("rows outside discrete limits are removed and counted", {
  d <- data.frame(g = c("a", "b", "c", "a"), v = c(1, 2, 10, 3))
  p <- vplot(d) |>
    mark_point(x = g, y = v) |>
    scale_x_discrete(limits = c("a", "b"))
  expect_warning(
    b <- .build_panels(p),
    "Removed 1 row .*outside the scale range"
  )
  # removed before training: the y range leaves the dropped row out
  expect_lt(max(b$scales$y$domain), 10)
  expect_identical(suppressWarnings(drawn_rows(p)), c(1L, 2L, 4L))
  r <- spec_diagnose(p)$report
  expect_identical(c(r$limits, r$dropped, r$oob), c(1L, 1L, 0L))
  # a count bar never counts the rows outside the limits
  pb <- vplot(d) |> mark_bar(x = g) |> scale_x_discrete(limits = c("b", "c"))
  expect_warning(bb <- .build_panels(pb), "Removed 2 rows")
  expect_equal(sort(as.numeric(bb$panels[[1]]$resolved[[1]]$values$y)), c(1, 1))
  expect_identical(spec_diagnose(pb)$report$limits, 2L)
  # limits naming every level drop nothing
  expect_no_warning(
    .build_panels(
      vplot(d) |>
        mark_point(x = g, y = v) |>
        scale_x_discrete(limits = c("a", "b", "c"))
    )
  )
})

test_that("mark_bar counts missing categories as an NA bar", {
  df <- data.frame(g = c("a", NA, "b", NA, "a", "a"))
  b <- .build_panels(vplot(df) |> mark_bar(x = g))
  L <- b$panels[[1]]$resolved[[1]]
  expect_identical(b$scales$x$labels, c("a", "b", "NA"))
  expect_identical(as.numeric(L$values$y[is.na(L$values$x)]), 2)
})

test_that("a missing colour category gets the NA legend key in na_value", {
  df <- data.frame(x = 1:3, y = 1:3, g = c("a", NA, "b"))
  b <- .build_panels(vplot(df) |> mark_point(x = x, y = y, color = g))
  sc <- b$scales$color
  expect_identical(sc$levels, c("a", "b"))
  expect_true(sc$na)
  expect_identical(sc$map(NA), sc$na_value)
})

test_that("an explicit NA factor level keeps its place on a discrete axis", {
  df <- data.frame(
    g = factor(c("b", NA, "a"), levels = c("b", NA, "a"), exclude = NULL),
    y = 1:3
  )
  p <- vplot(df) |> mark_point(x = g, y = y)
  sc <- .build_panels(p)$scales$x
  # the NA level sits second, labelled "NA", as ggplot2 draws it
  expect_identical(sc$labels, c("b", "NA", "a"))
  expect_identical(sc$map(df$g), 1:3)
  expect_identical(sc$domain, c(0.5, 3.5))
  expect_identical(drawn_rows(p), 1:3)
  expect_match(svg_text(p), ">NA</text>", fixed = TRUE)
  # a bar counts the NA level at its place too
  b <- .build_panels(vplot(df) |> mark_bar(x = g))
  L <- b$panels[[1]]$resolved[[1]]
  expect_identical(b$scales$x$labels, c("b", "NA", "a"))
  expect_identical(levels(L$values$x), c("b", NA, "a"))
  expect_identical(as.numeric(L$values$y), c(1, 1, 1))
})

test_that("NA inside discrete position limits is a band at its place", {
  df <- data.frame(g = c("a", NA, "b"), y = 1:3)
  p <- vplot(df) |>
    mark_point(x = y, y = g) |>
    scale_y_discrete(limits = c("b", NA, "a"))
  sc <- expect_no_warning(.build_panels(p))$scales$y
  expect_identical(sc$labels, c("b", "NA", "a"))
  expect_identical(sc$map(df$g), c(3L, 2L, 1L))
  expect_identical(drawn_rows(p), 1:3)
})

test_that("an explicit NA colour level is a legend key at its place in na_value", {
  df <- data.frame(
    g = factor(c("b", NA, "a"), levels = c("b", NA, "a"), exclude = NULL),
    v = 1:3
  )
  sc <- .build_panels(
    vplot(df) |> mark_point(x = v, y = v, color = g)
  )$scales$color
  expect_identical(sc$levels, c("b", NA, "a"))
  expect_identical(sc$labels, c("b", "NA", "a"))
  # the palette spans the other levels, as in ggplot2; no trailing NA key
  expect_identical(sc$colors[c(1, 3)], .qual_palette(2))
  expect_identical(sc$colors[2], sc$na_value)
  expect_identical(sc$map(df$g), sc$colors)
  expect_false(sc$na)
  # NA inside the limits of a manual scale: the same, the values going to
  # the other levels in order
  d2 <- data.frame(g = c("a", NA, "b"), v = 1:3)
  sc <- .build_panels(
    vplot(d2) |>
      mark_point(x = v, y = v, color = g) |>
      scale_color_manual(
        values = c("red", "blue"),
        limits = c("b", NA, "a"),
        na.value = "grey50"
      )
  )$scales$color
  expect_identical(sc$labels, c("b", "NA", "a"))
  expect_identical(sc$colors, c("red", "grey50", "blue"))
  expect_false(sc$na)
  # a shape keeps the NA level as a key with no shape, as ggplot2 does
  expect_warning(
    sh <- .build_panels(
      vplot(df) |> mark_point(x = v, y = v, shape = g)
    )$scales$shape,
    "Removed 1 row"
  )
  expect_identical(sh$labels, c("b", "NA", "a"))
  expect_identical(sh$shapes, c(.SHAPE_PALETTE[1:2], NA)[c(1, 3, 2)])
})

test_that("NA at the end of discrete limits keeps the NA key, as ggplot2 does", {
  fill_of <- function(d, scale) {
    p <- vplot(d) |> mark_bar(x = g, y = v, fill = g)
    .build_panels(scale(p))$scales$fill
  }
  na_level <- data.frame(
    g = factor(c("a", NA, "b", "a"), levels = c("a", NA, "b"), exclude = NULL),
    v = 1:4
  )
  limited <- function(p) {
    scale_fill_manual(p, values = c("red", "blue"), limits = c("a", "b", NA))
  }
  # an explicit NA level with limits ending in NA: the trailing NA key
  sc <- fill_of(na_level, limited)
  expect_identical(sc$levels, c("a", "b"))
  expect_true(sc$na)
  # limits naming NA key it on data with no missing values too
  sc <- fill_of(data.frame(g = c("a", "b"), v = 1:2), limited)
  expect_true(sc$na)
  # a named manual palette keeps an explicit NA level at its place
  sc <- fill_of(
    na_level,
    function(p) scale_fill_manual(p, values = c(a = "red", b = "blue"))
  )
  expect_identical(sc$levels, c("a", NA, "b"))
  expect_identical(sc$colors, c("red", "grey50", "blue"))
  expect_false(sc$na)
})

test_that("a missing facet value gets its own trailing panel", {
  m <- mtcars
  m$cyl[c(1, 5, 9)] <- NA
  p <- vplot(m) |> mark_point(x = wt, y = mpg) |> facet_wrap(~cyl)
  b <- .build_panels(p)
  expect_identical(b$fa$wrap_labels, c("4", "6", "8", "NA"))
  n <- vapply(b$panels, function(p) p$resolved[[1]]$n, integer(1))
  expect_identical(sum(n), 32L)
  expect_identical(n[[4]], 3L)
  # a grid puts NA last on each dimension
  g <- .facet_assign(
    vplot(m) |> mark_point(x = wt, y = mpg) |> facet_grid(am ~ cyl)
  )
  expect_identical(g$col_labels, c("4", "6", "8", "NA"))
  expect_identical(g$row_labels, c("0", "1"))
})

test_that("a category whose every row is missing a value keeps its place on the axis", {
  levels_of <- function(p) {
    b <- suppressWarnings(.build_panels(p))
    b$scales$x$labels
  }
  d <- data.frame(x = c("a", "b", "c"), y = c(1, NA, 3))
  expect_identical(
    levels_of(vplot(d) |> mark_point(x = x, y = y)),
    c("a", "b", "c")
  )
  expect_identical(
    levels_of(vplot(d) |> mark_bar(x = x, y = y)),
    c("a", "b", "c")
  )
  # a factor keeps its level order
  f <- data.frame(
    x = factor(c("c", "b", "a"), levels = c("c", "b", "a")),
    y = c(1, NA, 3)
  )
  expect_identical(
    levels_of(vplot(f) |> mark_point(x = x, y = y)),
    c("c", "b", "a")
  )
  # and so does a category whose rows a y limit censors, as ggplot2 trains
  # its scales before it censors
  o <- data.frame(x = c("a", "b", "c"), y = c(1, 9, 3))
  expect_identical(
    levels_of(
      vplot(o) |>
        mark_point(x = x, y = y) |>
        scale_y_continuous(limits = c(0, 4))
    ),
    c("a", "b", "c")
  )
  # a stat layer too: an all-missing box plot leaves an empty slot
  bx <- data.frame(
    x = rep(c("a", "b", "c"), each = 3),
    y = c(1:3, rep(NA, 3), 4:6)
  )
  expect_identical(
    levels_of(vplot(bx) |> mark_boxplot(x = x, y = y)),
    c("a", "b", "c")
  )
  skip_if_not_installed("ggplot2")
  gl <- function(g) suppressWarnings(ggplot2::layer_scales(g)$x$get_limits())
  aes <- ggplot2::aes
  expect_identical(
    gl(ggplot2::ggplot(d, aes(x, y)) + ggplot2::geom_point()),
    c("a", "b", "c")
  )
  expect_identical(
    gl(ggplot2::ggplot(bx, aes(x, y)) + ggplot2::geom_boxplot()),
    c("a", "b", "c")
  )
})

test_that("a missing continuous position is removed with one warning per layer", {
  df <- data.frame(
    x = c(1, NA, 3, 4, NA, 6),
    y = c(1, 2, 3, NA, 5, 6),
    f = rep(c("a", "b"), 3)
  )
  p <- vplot(df) |> mark_point(x = x, y = y) |> facet_wrap(~f)
  w <- character()
  rows <- withCallingHandlers(
    drawn_rows(p),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  expect_length(w, 1L) # summed over both panels
  expect_match(w, "Removed 3 rows containing missing values", fixed = TRUE)
  # provenance does not count the removed rows as drawn
  expect_identical(rows, c(1L, 3L, 6L))
})

test_that("a line keeps its missing rows as a gap, counted in the warning", {
  # The row is not drawn, so it counts in "Removed n rows", as
  # spec_diagnose() counts it.
  df <- data.frame(x = 1:5, y = c(1, 2, NA, 4, 5))
  expect_warning(
    vellum::as_vellum_scene(vplot(df) |> mark_line(x = x, y = y)),
    "Removed 1 row containing missing values"
  )
})

test_that("spec_diagnose counts the removed rows the compile removes", {
  df <- data.frame(x = c(1, NA, 3), y = 1:3, g = c("a", NA, "b"))
  # the report counts the row; the compile warning is not repeated
  p <- vplot(df) |> mark_point(x = x, y = y, color = g)
  expect_no_warning(spec_diagnose(p))
  expect_identical(spec_diagnose(p)$report$missing, 1L)
  expect_warning(
    vellum::as_vellum_scene(vplot(df) |> mark_point(x = x, y = y)),
    "Removed 1 row"
  )
})

test_that("rows a transform or a censoring scale hides count in the warning", {
  # spec_diagnose() reported them, but no "Removed n rows" warning fired.
  # The rows stay in the data, so the drawing is unchanged.
  removed <- function(p) {
    w <- collect_warnings(vellum::as_vellum_scene(p))
    w[grepl("^Removed", w)]
  }
  wording <- "Removed 1 row containing missing values or values outside the scale range"
  d0 <- data.frame(x = 1:4, y = c(0, 1, 10, 100))
  for (mk in list(mark_point, mark_line)) {
    p <- vplot(d0) |> mk(x = x, y = y) |> scale_y_log10()
    expect_match(removed(p), wording, fixed = TRUE)
    expect_identical(spec_diagnose(p)$report$transform, 1L)
  }
  d <- data.frame(x = 1:4, y = c(1, 5, 10, 2))
  # a censoring line keeps its row as a gap, so it is not removed before
  # the stat, but it is not drawn: it counts once
  p <- vplot(d) |>
    mark_line(x = x, y = y) |>
    scale_y_continuous(limits = c(0, 6), oob = "censor")
  expect_match(removed(p), wording, fixed = TRUE)
  expect_identical(spec_diagnose(p)$report$limits, 1L)
  # the default oob censors the same way
  for (mk in list(mark_point, mark_line, mark_bar)) {
    p <- vplot(d) |>
      mk(x = x, y = y) |>
      scale_y_continuous(limits = c(0, 6))
    expect_match(removed(p), wording, fixed = TRUE)
  }
  # under "keep" a row past the limits is drawn where it falls, the limits
  # expanded and the panel clipping it: no warning, as ggplot2's oob_keep;
  # nor does squish, which draws it on the edge
  for (oob in list("keep", "squish")) {
    for (mk in list(mark_point, mark_line, mark_bar)) {
      p <- vplot(d) |>
        mk(x = x, y = y) |>
        scale_y_continuous(limits = c(0, 6), oob = oob)
      expect_length(removed(p), 0L)
    }
  }
  # a stat layer reports its own drops: not counted twice
  p <- vplot(data.frame(x = c(0, 1, 10, 100))) |>
    mark_histogram(x = x, bins = 3) |>
    scale_x_log10()
  expect_lte(length(removed(p)), 1L)
})

test_that("spec_diagnose() reports kept out-of-limit positions as oob, not dropped", {
  # Under "keep" a row past the limits is drawn where it falls and the panel
  # clips it, and it does not warn: the report counts it in `oob`, like a
  # squished one, and only a censored row (the default) as dropped.
  d <- data.frame(x = c(1, 2, 3, 4, 5.1), y = 1:5)
  rep_of <- function(oob) {
    p <- vplot(d) |>
      mark_point(x = x, y = y) |>
      scale_x_continuous(limits = c(0, 5), oob = oob)
    spec_diagnose(p)$report
  }
  for (oob in list("keep", "squish")) {
    r <- rep_of(oob)
    expect_identical(r$limits, 0L)
    expect_identical(r$dropped, 0L)
    expect_identical(r$oob, 1L)
  }
  for (oob in list(NULL, "censor")) {
    r <- rep_of(oob)
    expect_identical(r$limits, 1L)
    expect_identical(r$oob, 0L)
  }
  # a bar past a y limit and a row both missing and out of range count once
  b <- vplot(data.frame(k = c("a", "b", "c"), v = c(2, 4, 10))) |>
    mark_bar(x = k, y = v) |>
    scale_y_continuous(limits = c(0, 5), oob = "keep")
  expect_identical(spec_diagnose(b)$report$oob, 1L)
  expect_identical(spec_diagnose(b)$report$dropped, 0L)
  expect_identical(
    spec_diagnose(b |> scale_y_continuous(limits = c(0, 5)))$report$limits,
    1L
  )
  dn <- data.frame(x = c(1, NA, 3, 10), y = c(1, 2, NA, 4))
  r <- spec_diagnose(
    vplot(dn) |>
      mark_point(x = x, y = y) |>
      scale_x_continuous(limits = c(0, 5), oob = "keep")
  )$report
  expect_identical(c(r$missing, r$limits, r$oob), c(2L, 0L, 1L))
})

test_that("stat layers warn about the rows spec_diagnose() counts", {
  warnings_of <- function(p) {
    collect_warnings(vellum::as_vellum_scene(p))
  }
  set.seed(1)
  h <- data.frame(
    x = c(0, 0, 0, stats::rlnorm(30)),
    y = c(0, stats::rlnorm(32))
  )
  cases <- list(
    vplot(h) |> mark_histogram(x = x) |> scale_x_log10(),
    vplot(h) |> mark_density(x = x) |> scale_x_log10(),
    vplot(h) |> mark_freqpoly(x = x) |> scale_x_log10(),
    vplot(h) |> mark_ecdf(x = x) |> scale_x_log10(),
    vplot(h) |>
      mark_smooth(x = x, y = y, method = "loess", formula = y ~ x) |>
      scale_y_log10(),
    vplot(h) |> mark_hex(x = x, y = y) |> scale_x_log10(),
    # an Inf the stat drops (its own warning) and a 0 the axis cannot map
    vplot(data.frame(x = c(0, Inf, 1:20))) |>
      mark_histogram(x = x) |>
      scale_x_log10(),
    # a censored row on a stat line, kept as a gap
    vplot(data.frame(x = c(1:20, 100))) |>
      mark_freqpoly(x = x) |>
      scale_x_continuous(limits = c(0, 50), oob = "censor")
  )
  for (p in cases) {
    w <- warnings_of(p)
    expect_identical(
      removed_count(w),
      suppressWarnings(spec_diagnose(p))$report$dropped
    )
    # base R's "NaNs produced" from the transform no longer leaks
    expect_false(any(grepl("NaNs produced", w, fixed = TRUE)))
  }
  # the warning names the constructor the layer came from
  w <- warnings_of(cases[[1]])
  expect_match(w, "mark_histogram()", fixed = TRUE, all = FALSE)
  expect_match(
    warnings_of(cases[[3]]),
    "mark_freqpoly()",
    fixed = TRUE,
    all = FALSE
  )
  # a row the stat leaves out itself (a group too small for a density) is
  # not counted again; a row the axis cannot map is the stat's non-finite
  # input (it estimates on the log axis), counted once
  d <- data.frame(x = c(4, 1, 2, 3, 5), g = c("lone", "a", "a", "a", "a"))
  w <- warnings_of(
    vplot(d) |> mark_density(x = x, color = g) |> scale_x_log10()
  )
  expect_false(any(grepl("^Removed", w)))
  expect_match(w, "Skipping lone", fixed = TRUE, all = FALSE)
  d$x[1] <- 0
  w <- warnings_of(
    vplot(d) |> mark_density(x = x, color = g) |> scale_x_log10()
  )
  expect_identical(
    grep("^Removed", w, value = TRUE),
    "Removed 1 row containing non-finite values (layer 1, `mark_density()`)."
  )
})

test_that("stat warnings name the 2-D density constructors", {
  L <- function(mark, sp) vellumplot:::.stat_constructor("density_2d", mark, sp)
  expect_identical(L("contour", list(bins = 10)), "mark_contour")
  expect_identical(
    L("contour_filled", list(filled = TRUE)),
    "mark_contour_filled"
  )
  expect_identical(
    L("contour", list(contour_var = "density")),
    "mark_density_2d"
  )
  expect_identical(
    L("contour_filled", list(contour_var = "density", filled = TRUE)),
    "mark_density_2d_filled"
  )
  p <- vplot(faithful) |> mark_density_2d(x = eruptions, y = waiting)
  expect_identical(vellumplot:::.layer_fn_mark(p@layers[[1]]), "density_2d")
})
