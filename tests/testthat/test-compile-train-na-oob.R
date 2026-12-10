# Missing values follow ggplot2 -- a missing category is a trailing "NA"
# level, a missing facet value a trailing "NA" panel, and a row missing a
# continuous position is removed with one warning per layer.

prov_rows <- function(p) {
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
  expect_identical(prov_rows(vplot(df) |> mark_point(x = g, y = y)), 1:4)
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
  expect_identical(suppressWarnings(prov_rows(p)), c(1L, 2L, 4L))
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
  b <- .build_panels(
    vplot(df) |> mark_point(x = x, y = y, color = g)
  )
  sc <- b$scales$color
  expect_identical(sc$levels, c("a", "b"))
  expect_true(sc$na)
  expect_identical(sc$map(NA), sc$na_value)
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
  w <- character(0)
  rows <- withCallingHandlers(
    prov_rows(p),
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
    w <- character(0)
    withCallingHandlers(
      vellum::as_vellum_scene(p),
      warning = function(cnd) {
        w <<- c(w, conditionMessage(cnd))
        invokeRestart("muffleWarning")
      }
    )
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
    w <- character(0)
    withCallingHandlers(
      vellum::as_vellum_scene(p),
      warning = function(cnd) {
        w <<- c(w, conditionMessage(cnd))
        invokeRestart("muffleWarning")
      }
    )
    w
  }
  # the rows the warnings count: "Removed n row(s)" from each warning
  removed_n <- function(w) {
    sum(as.integer(sub(
      "^Removed (\\d+) rows?.*$",
      "\\1",
      grep("^Removed \\d+", w, value = TRUE)
    )))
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
      removed_n(w),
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

# A position scale's default `oob` censors, as in ggplot2: every
# layer drops the values outside the limits with the one "Removed n rows"
# warning. Partial limits are filled in the transformed space, and
# the dot plot, hex and marginal histogram stats follow the scale range.
# Expected values are ggplot2 4.0.3's, compared
# live where ggplot2 is installed.

oc_warnings <- function(p) {
  w <- character()
  withCallingHandlers(
    .build_panels(p),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  w
}

oc_removed <- function(p) {
  w <- oc_warnings(p)
  m <- regmatches(w, regexpr("(?<=Removed )[0-9]+(?= rows?)", w, perl = TRUE))
  sum(as.integer(m))
}

oc_svg <- function(p) {
  suppressWarnings(vellum::scene_svg(vellum::as_vellum_scene(p)))
}

oc_count <- function(svg, pattern) {
  lengths(regmatches(svg, gregexpr(pattern, svg)))
}

test_that("the default oob censors every layer, as ggplot2", {
  d <- data.frame(
    x = c(1, 2, 3, 4, 5),
    y = c(1, 2, 3, 6, 2),
    g = c("a", "a", "b", "b", "b")
  )
  cases <- list(
    point = vplot(d) |> mark_point(x = x, y = y),
    line = vplot(d) |> mark_line(x = x, y = y),
    area = vplot(d) |> mark_area(x = x, y = y),
    text = vplot(d) |> mark_text(x = x, y = y, label = g),
    bar = vplot(d) |> mark_bar(x = x, y = y),
    tile = vplot(d) |> mark_tile(x = x, y = y),
    boxplot = vplot(d) |> mark_boxplot(x = g, y = y),
    smooth = vplot(d) |>
      mark_smooth(x = x, y = y, method = "lm", formula = y ~ x)
  )
  for (nm in names(cases)) {
    p <- cases[[nm]] |> scale_y_continuous(limits = c(0, 4))
    w <- oc_warnings(p)
    expect_length(w, 1L)
    expect_match(
      w,
      "Removed 1 row containing missing values or values outside the scale range",
      fixed = TRUE,
      info = nm
    )
    expect_identical(spec_diagnose(p)$report$limits, 1L, info = nm)
    # keep and squish drop nothing
    for (oob in c("keep", "squish")) {
      expect_length(
        oc_warnings(
          cases[[nm]] |> scale_y_continuous(limits = c(0, 4), oob = oob)
        ),
        0L
      )
    }
  }
  # the point is gone from the drawing, and from the boxplot's summary
  sc <- function(p) oc_count(oc_svg(p), "<circle")
  expect_equal(
    sc(cases$point |> scale_y_continuous(limits = c(0, 4))),
    sc(cases$point) - 1L
  )
  b <- suppressWarnings(.build_panels(
    cases$boxplot |> scale_y_continuous(limits = c(0, 4))
  ))
  expect_equal(b$panels[[1]]$resolved[[1]]$n, 4L)
  # the rows are gone; the trained scale's map itself never censors, so
  # what a mark computes a hair past a limit still draws
  map <- function(oob = NULL) {
    sp <- cases$point |> scale_y_continuous(limits = c(0, 4), oob = oob)
    suppressWarnings(.build_panels(sp))$scales$y$map
  }
  expect_equal(map()(c(2, 6)), c(2, 6))
  expect_equal(map(scales::oob_keep)(c(2, 6)), c(2, 6))
  # xlim() / lims() set the same limits
  expect_equal(oc_removed(cases$point |> ylim(0, 4)), 1L)
  expect_equal(oc_removed(cases$point |> lims(x = c(2, 5))), 1L)
})

test_that("the warning fires as ggplot2's does", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(x = c(1:9, 10), y = c(1, 2, 3, 6, 2, 3, 1, 2, 3, 2))
  set.seed(1)
  n <- data.frame(y = stats::rnorm(100, 2, 1))
  gg_removed <- function(g) {
    w <- character()
    withCallingHandlers(
      ggplot2::ggplotGrob(g),
      warning = function(cnd) {
        w <<- c(w, conditionMessage(cnd))
        invokeRestart("muffleWarning")
      },
      message = function(cnd) invokeRestart("muffleMessage")
    )
    m <- regmatches(w, regexpr("(?<=Removed )[0-9]+(?= rows?)", w, perl = TRUE))
    sum(as.integer(m))
  }
  ylim_gg <- ggplot2::scale_y_continuous(limits = c(0, 4))
  pairs <- list(
    point = list(
      vplot(d) |> mark_point(x = x, y = y),
      ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_point()
    ),
    bar = list(
      vplot(d) |> mark_bar(x = x, y = y),
      ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_col()
    ),
    # bars the stat makes taller than the limits
    histogram = list(
      vplot(n) |> mark_histogram(x = y, bins = 10),
      ggplot2::ggplot(n, ggplot2::aes(y)) + ggplot2::geom_histogram(bins = 10)
    )
  )
  for (nm in names(pairs)) {
    lim <- if (nm == "histogram") c(0, 10) else c(0, 4)
    expect_equal(
      oc_removed(pairs[[nm]][[1]] |> scale_y_continuous(limits = lim)),
      gg_removed(
        pairs[[nm]][[2]] + ggplot2::scale_y_continuous(limits = lim)
      ),
      info = nm
    )
  }
})

test_that("bars past the limits after the stat or a stack are left out", {
  set.seed(1)
  n <- data.frame(y = stats::rnorm(100, 2, 1))
  h <- vplot(n) |> mark_histogram(x = y, bins = 10)
  counts <- suppressWarnings(.build_panels(h))$panels[[1]]$resolved[[
    1
  ]]$values$y
  hy <- h |> scale_y_continuous(limits = c(0, 10))
  expect_warning(
    .build_panels(hy),
    paste("Removed", sum(counts > 10), "rows"),
    fixed = TRUE
  )
  svg <- oc_svg(hy)
  # no rect with a missing bound reaches the SVG
  expect_false(grepl("NaN", svg, fixed = TRUE))
  expect_equal(
    oc_count(svg, "fill=\"#595959\""),
    oc_count(oc_svg(h), "fill=\"#595959\"") - sum(counts > 10)
  )
  expect_identical(spec_diagnose(hy)$report$limits, sum(counts > 10))
  # a stack whose top passes the limit
  d <- data.frame(g = c("a", "a", "b", "b"), k = c("p", "q", "p", "q"))
  d$y <- c(1, 2.5, 2, 3)
  st <- vplot(d) |>
    mark_bar(x = g, y = y, fill = k) |>
    scale_y_continuous(limits = c(0, 4))
  expect_equal(oc_removed(st), 1L)
  expect_false(grepl("NaN", oc_svg(st), fixed = TRUE))
  # a bar whose baseline (0) is below the limits, as ggplot2's geom_col()
  base <- vplot(data.frame(g = c("a", "b"), y = c(2, 3))) |>
    mark_bar(x = g, y = y) |>
    scale_y_continuous(limits = c(1, 4))
  expect_equal(oc_removed(base), 2L)
  # on a log axis a bar starts at 1 (0 on the log axis), as in ggplot2:
  # limits above 1 censor it, limits below keep it
  lg <- vplot(data.frame(g = c("a", "b"), y = c(20, 300))) |>
    mark_bar(x = g, y = y)
  expect_equal(oc_removed(lg |> scale_y_log10(limits = c(10, 1000))), 2L)
  expect_length(oc_warnings(lg |> scale_y_log10(limits = c(0.5, 1000))), 0L)
  # a histogram's end bins hanging past the x limits stay
  hx <- h |> scale_x_continuous(limits = c(0, 4))
  hv <- suppressWarnings(.build_panels(hx))$panels[[1]]$resolved[[1]]$values
  expect_false(anyNA(hv$xmin))
  expect_lt(min(hv$xmin), 0)
})

test_that("a dodged bar beyond the limit is censored, keeping its slot", {
  d <- data.frame(
    g = c("a", "a", "b", "b"),
    k = c("p", "q", "p", "q"),
    y = c(1, 5, 2, 3)
  )
  p <- vplot(d) |> mark_bar(x = g, y = y, fill = k, position = "dodge")
  lim <- p |> scale_y_continuous(limits = c(0, 4))
  expect_equal(oc_removed(lim), 1L)
  bars <- function(p) {
    b <- suppressWarnings(.build_panels(p))
    b$panels[[1]]$resolved[[1]]
  }
  # the three bars left keep their dodged places
  rects <- function(p) {
    svg <- oc_svg(p)
    m <- regmatches(
      svg,
      gregexpr(
        "<path d=\"M[0-9.]+ [0-9.]+ L[^\"]+Z\" fill=\"#[0-9a-f]{6}\"",
        svg
      )
    )[[1]]
    m[!grepl("#ffffff|#ebebeb", m)]
  }
  expect_length(rects(lim), length(rects(p)) - 1L)
  x_of <- function(r) as.numeric(sub("^<path d=\"M([0-9.]+) .*", "\\1", r))
  expect_true(all(x_of(rects(lim)) %in% x_of(rects(p))))
})

test_that("bars censored after the position adjustment keep their dodge slots, as ggplot2", {
  skip_if_not_installed("ggplot2")
  aes <- ggplot2::aes
  m <- transform(mtcars, cyl = factor(cyl), gear = factor(gear))
  drawn <- function(r) {
    r <- r[stats::complete.cases(r), ]
    rownames(r) <- NULL
    r
  }
  # a count taller than the limit goes; its neighbour keeps its slot
  expect_equal(
    drawn(suppressWarnings(d2_rects(
      vplot(m) |>
        mark_bar(x = cyl, fill = gear, position = "dodge") |>
        scale_y_continuous(limits = c(0, 10))
    ))),
    drawn(suppressWarnings(d2_gg_rects(
      ggplot2::ggplot(m, aes(cyl, fill = gear)) +
        ggplot2::geom_bar(position = "dodge") +
        ggplot2::scale_y_continuous(limits = c(0, 10))
    ))),
    tolerance = 1e-3
  )
  # a dodged bar whose edge reaches past a continuous x limit goes too
  d <- data.frame(
    x = c(1, 1, 2, 2),
    g = c("p", "q", "p", "q"),
    y = c(1, 3, 2, 3)
  )
  for (pos in c("dodge", "dodge2")) {
    p <- vplot(d) |>
      mark_bar(x = x, y = y, fill = g, position = pos) |>
      scale_x_continuous(limits = c(0.5, 2.2))
    expect_equal(oc_removed(p), 1L, info = pos)
    expect_equal(
      drawn(suppressWarnings(d2_rects(p))),
      drawn(suppressWarnings(d2_gg_rects(
        ggplot2::ggplot(d, aes(x, y, fill = g)) +
          ggplot2::geom_col(position = pos) +
          ggplot2::scale_x_continuous(limits = c(0.5, 2.2))
      ))),
      tolerance = 1e-3,
      info = pos
    )
  }
})

test_that("elements left after an edge is censored keep their widths, as ggplot2", {
  skip_if_not_installed("ggplot2")
  aes <- ggplot2::aes
  drawn <- function(r) {
    r <- r[stats::complete.cases(r), ]
    rownames(r) <- NULL
    r
  }
  d <- data.frame(x = c(1, 1.5, 3), y = 1:3)
  lim <- c(0.9, 3.5)
  expect_equal(
    drawn(suppressWarnings(d2_rects(
      vplot(d) |> mark_bar(x = x, y = y) |> scale_x_continuous(limits = lim)
    ))),
    drawn(suppressWarnings(d2_gg_rects(
      ggplot2::ggplot(d, aes(x, y)) +
        ggplot2::geom_col() +
        ggplot2::scale_x_continuous(limits = lim)
    ))),
    tolerance = 1e-3
  )
  expect_equal(
    drawn(suppressWarnings(d2_rects(
      vplot(d) |> mark_tile(x = x, y = y) |> scale_x_continuous(limits = lim)
    ))),
    drawn(suppressWarnings(d2_gg_rects(
      ggplot2::ggplot(d, aes(x, y)) +
        ggplot2::geom_tile() +
        ggplot2::scale_x_continuous(limits = lim)
    ))),
    tolerance = 1e-3
  )
  cb <- transform(d, lo = y - 0.5, hi = y + 0.5)
  expect_equal(
    d2_x(drawn(suppressWarnings(d2_rects(
      vplot(cb) |>
        mark_crossbar(x = x, y = y, ymin = lo, ymax = hi) |>
        scale_x_continuous(limits = lim)
    )))),
    d2_x(drawn(suppressWarnings(d2_gg_rects(
      ggplot2::ggplot(cb, aes(x, y, ymin = lo, ymax = hi)) +
        ggplot2::geom_crossbar() +
        ggplot2::scale_x_continuous(limits = lim)
    )))),
    tolerance = 1e-3
  )
})

test_that("an error bar whose cap reaches past a limit is kept rather than removed", {
  d <- data.frame(x = 1:3, lo = c(0.5, 1.5, 2.5), hi = c(1.5, 2.5, 3.5))
  p <- vplot(d) |>
    mark_errorbar(x = x, ymin = lo, ymax = hi) |>
    scale_x_continuous(limits = c(0.8, 3.5))
  expect_length(oc_warnings(p), 0L)
  b <- .build_panels(p)
  expect_false(anyNA(b$panels[[1]]$resolved[[1]]$values$x))
})

test_that("coord limits zoom without censoring", {
  d <- data.frame(x = 1:5, y = c(1, 2, 3, 6, 2))
  p <- vplot(d) |> mark_point(x = x, y = y)
  expect_length(oc_warnings(p |> coord_cartesian(ylim = c(0, 4))), 0L)
  b <- vplot(data.frame(g = c("a", "b"), v = c(1:9, 100))) |>
    mark_boxplot(x = g, y = v)
  # the boxplot still summarises every row
  bb <- .build_panels(b |> coord_cartesian(ylim = c(0, 10)))
  expect_equal(bb$panels[[1]]$resolved[[1]]$n, 10L)
  # scale limits under a coord zoom censor at the scale's limits only
  both <- p |>
    scale_y_continuous(limits = c(0, 5)) |>
    coord_cartesian(ylim = c(0, 3))
  expect_equal(oc_removed(both), 1L)
  expect_equal(
    suppressWarnings(.build_panels(both))$panels[[1]]$resolved[[1]]$n,
    4L
  )
})

test_that("partial limits on a reversed axis are filled in its own space", {
  d <- data.frame(x = c(5, 10, 20, 30), y = 1:4)
  dom <- function(lim) {
    p <- vplot(d) |> mark_point(x = x, y = y) |> scale_x_reverse(limits = lim)
    suppressWarnings(.build_panels(p))$scales$x$domain
  }
  # c(40, NA) reaches down to the smallest value, drawn reversed
  expect_equal(dom(c(40, NA)), rev(scales::expand_range(c(5, 40), mul = 0.05)))
  # c(NA, 10) up to the largest; the rows below 10 are censored
  expect_equal(dom(c(NA, 10)), rev(scales::expand_range(c(10, 30), mul = 0.05)))
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    scale_x_reverse(limits = c(NA, 10))
  expect_equal(oc_removed(p), 1L)
  expect_equal(
    oc_removed(
      vplot(d) |>
        mark_point(x = x, y = y) |>
        scale_x_reverse(limits = c(40, NA))
    ),
    0L
  )
  # an increasing transform fills as before
  lg <- vplot(d) |>
    mark_point(x = x, y = y) |>
    scale_x_log10(limits = c(NA, 100))
  expect_equal(
    suppressWarnings(.build_panels(lg))$scales$x$domain,
    scales::expand_range(log10(c(5, 100)), mul = 0.05)
  )
  skip_if_not_installed("ggplot2")
  for (lim in list(c(40, NA), c(NA, 10))) {
    g <- ggplot2::ggplot(d, ggplot2::aes(x, y)) +
      ggplot2::geom_point() +
      ggplot2::scale_x_reverse(limits = lim)
    b <- suppressWarnings(ggplot2::ggplot_build(g))
    expect_equal(dom(lim), -b$layout$panel_params[[1]]$x.range)
  }
})

test_that("mark_dotplot() bins over the scale range", {
  d <- data.frame(v = c(1, 1.5, 2, 3, 4))
  # the dot centres sit on a grid of bin width `bw` from the smallest value
  on_grid <- function(p, bw) {
    x <- suppressWarnings(.build_panels(p))$panels[[1]]$resolved[[1]]$values$x
    k <- (x - min(d$v)) / bw - 0.5
    isTRUE(all(abs(k - round(k)) < 1e-8))
  }
  # on its own: a 30th of the data range
  expect_true(on_grid(vplot(d) |> mark_dotplot(x = v), 3 / 30))
  # a rule at 30 widens the range to 1..30, as ggplot2's scale dimension
  wide <- vplot(d) |> mark_dotplot(x = v) |> mark_rule(x = 30)
  expect_true(on_grid(wide, 29 / 30))
  expect_false(on_grid(wide, 3 / 30))
  # the scale's limits set it
  expect_true(on_grid(
    vplot(d) |> mark_dotplot(x = v) |> scale_x_continuous(limits = c(0, 6)),
    6 / 30
  ))
  # an explicit binwidth wins
  expect_true(on_grid(
    vplot(d) |> mark_dotplot(x = v, binwidth = 0.25) |> mark_rule(x = 30),
    0.25
  ))
  skip_if_not_installed("ggplot2")
  g <- ggplot2::ggplot(d, ggplot2::aes(v)) +
    ggplot2::geom_dotplot() +
    ggplot2::geom_vline(xintercept = 30)
  gd <- suppressMessages(ggplot2::layer_data(g))
  expect_equal(unique(gd$binwidth), 29 / 30)
})

test_that("mark_hex() sizes its cells from the scale range", {
  set.seed(1)
  d <- data.frame(x = stats::runif(50), y = stats::runif(50))
  r_of <- function(p) {
    unique(
      suppressWarnings(.build_panels(p))$panels[[1]]$resolved[[1]]$values$width
    )
  }
  own <- r_of(vplot(d) |> mark_hex(x = x, y = y, bins = 10))
  expect_equal(own, diff(range(d$x)) / 15)
  wide <- r_of(
    vplot(d) |>
      mark_hex(x = x, y = y, bins = 10) |>
      scale_x_continuous(limits = c(0, 3))
  )
  expect_equal(wide, 3 / 15)
  # another layer widens the range too
  more <- r_of(
    vplot(d) |>
      mark_hex(x = x, y = y, bins = 10) |>
      mark_rule(x = 2)
  )
  expect_equal(more, (2 - min(d$x)) / 15)
})

test_that("a marginal histogram bins over the panel's range", {
  d <- data.frame(x = c(1, 2, 2.5, 3, 4), y = c(1, 2, 3, 4, 5))
  marg <- function(p) {
    bp <- .build_panels(p)
    src <- .marginal_source(bp$panels[[1]]$resolved)
    .marg_layer(
      list(x = src$x),
      p@marginal,
      range = bp$panels[[1]]$bin_range$x
    )$L$values
  }
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(limits = c(0, 10)) |>
    add_marginal(type = "histogram", bins = 10L)
  v <- marg(p)
  # the bins span the limits, as a mark_histogram() in the panel does
  h <- vplot(d) |>
    mark_histogram(x = x, bins = 10L) |>
    scale_x_continuous(limits = c(0, 10))
  hv <- suppressWarnings(.build_panels(h))$panels[[1]]$resolved[[1]]$values
  expect_equal(v$xmin, hv$xmin)
  expect_equal(v$xmax, hv$xmax)
  expect_equal(v$y, hv$y)
  expect_equal(range(c(v$xmin, v$xmax)), range(c(hv$xmin, hv$xmax)))
  # without limits a second layer widens it
  p2 <- vplot(d) |>
    mark_point(x = x, y = y) |>
    mark_rule(x = 9) |>
    add_marginal(type = "histogram", bins = 10L)
  expect_equal(.build_panels(p2)$panels[[1]]$bin_range$x, c(1, 9))
  # and the drawing uses it
  expect_no_error(oc_svg(p))
})

# --- the drawing: censoring happens once, on the data -----

oc_fill <- function(svg) oc_count(svg, "fill=\"#595959\"")
oc_paths <- function(svg) oc_count(svg, "<path")
oc_drawn <- function(p, keep) {
  list(
    w = oc_warnings(p),
    svg = oc_svg(p),
    keep = oc_svg(keep)
  )
}

test_that("a raster with limits draws, censoring the cells outside", {
  rd <- transform(expand.grid(x = 1:5, y = 1:5), z = x * y)
  base <- vplot(rd) |> mark_raster(x = x, y = y, fill = z)
  # every cell inside: the cells' half-width past the limits still draws
  p <- base |> xlim(1, 5)
  expect_length(oc_warnings(p), 0L)
  expect_no_error(svg <- oc_svg(p))
  expect_false(grepl("NaN", svg, fixed = TRUE))
  # the 10 cells outside 2..4 are removed, with the warning
  p2 <- base |> xlim(2, 4)
  expect_equal(oc_removed(p2), 10L)
  expect_no_error(oc_svg(p2))
  expect_equal(
    suppressWarnings(.build_panels(p2))$panels[[1]]$resolved[[1]]$n,
    15L
  )
})

test_that("bins and cells a hair past the limits are drawn", {
  mt <- mtcars
  # the last bin centre is 33.900000000000006
  h <- vplot(mt) |> mark_histogram(x = mpg, bins = 10)
  d <- oc_drawn(
    h |> xlim(range(mt$mpg)),
    h |> scale_x_continuous(limits = range(mt$mpg), oob = "keep")
  )
  expect_length(d$w, 0L)
  expect_equal(oc_fill(d$svg), oc_fill(d$keep))
  expect_equal(oc_fill(d$svg), 9L) # the 9 non-empty bins
  expect_identical(
    spec_diagnose(h |> xlim(range(mt$mpg)))$report$dropped,
    0L
  )
  # explicit breaks: both end bins hang past c(12, 33) and both are drawn
  hb <- vplot(mt) |>
    mark_histogram(x = mpg, breaks = c(5, 15, 25, 35)) |>
    xlim(12, 33)
  expect_equal(oc_fill(oc_svg(hb)), 3L)
  # a hex lattice over limits that hold every point
  set.seed(3)
  hx <- data.frame(x = stats::runif(3000, 0, 10), y = stats::runif(3000, 0, 10))
  hp <- vplot(hx) |> mark_hex(x = x, y = y, bins = 10)
  d <- oc_drawn(
    hp |> xlim(0, 10) |> ylim(0, 10),
    hp |>
      scale_x_continuous(limits = c(0, 10), oob = "keep") |>
      scale_y_continuous(limits = c(0, 10), oob = "keep")
  )
  expect_length(d$w, 0L)
  expect_equal(oc_paths(d$svg), oc_paths(d$keep))
  # filled contours whose vertices overshoot the limits by roundoff
  cf <- vplot(faithful) |> mark_contour_filled(x = eruptions, y = waiting)
  lim <- range(faithful$eruptions)
  d <- oc_drawn(
    cf |> xlim(lim),
    cf |> scale_x_continuous(limits = lim, oob = "keep")
  )
  expect_length(d$w, 0L)
  expect_equal(oc_paths(d$svg), oc_paths(d$keep))
  # a dot plot's dots on the limits
  dp <- vplot(mt) |> mark_dotplot(x = mpg) |> xlim(range(mt$mpg))
  expect_length(oc_warnings(dp), 0L)
  expect_equal(oc_count(oc_svg(dp), "<circle"), 32L)
})

test_that("a path's censored rows are gaps in the drawing", {
  d <- data.frame(x = 1:6, y = c(1, 2, 6, 2, 1, 2))
  p <- vplot(d) |> mark_line(x = x, y = y) |> ylim(0, 4)
  expect_equal(oc_removed(p), 1L)
  L <- suppressWarnings(.build_panels(p))$panels[[1]]$resolved[[1]]
  expect_equal(L$values$y, c(1, 2, NA, 2, 1, 2))
  # the censored row still trains x
  expect_equal(range(L$values$x), c(1, 6))
  expect_false(grepl("NaN", oc_svg(p), fixed = TRUE))
})

test_that("rows censored after the stat get their own warning", {
  mt <- mtcars
  p <- vplot(mt) |>
    mark_histogram(x = mpg, bins = 10) |>
    xlim(15, 30) |>
    ylim(0, 4)
  w <- oc_warnings(p)
  expect_length(w, 2L)
  expect_match(
    w[1],
    "Removed 9 rows containing missing values or values outside the scale range"
  )
  expect_match(
    w[2],
    "Removed 2 rows containing values outside the scale range after the stat"
  )
  expect_identical(spec_diagnose(p)$report$limits, 11L)
  # an animation gives each warning once per layer
  # (a stack whose top passes the limit in each state)
  d <- data.frame(
    x = rep(c(1, 1, 2), 2),
    k = rep(c("p", "q", "p"), 2),
    y = c(2, 3, 1, 3, 3, 1),
    s = rep(c("a", "b"), each = 3)
  )
  a <- vplot(d) |>
    mark_bar(x = x, y = y, fill = k) |>
    ylim(0, 4) |>
    transition_states(s)
  aw <- character()
  withCallingHandlers(
    animate(a, nframes = 4),
    warning = function(cnd) {
      aw <<- c(aw, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  expect_length(grep("after the stat", aw), 1L)
})

test_that("a marginal histogram is drawn over the panel's range", {
  mt <- mtcars
  marg_bars <- function(p) {
    svg <- xml2::read_xml(oc_svg(p))
    g <- xml2::xml_find_all(
      svg,
      "//*[@data-vellum-panel='marginal-top']//*[local-name()='path']"
    )
    length(g)
  }
  p <- vplot(mt) |>
    mark_point(x = mpg, y = wt) |>
    scale_x_continuous(limits = c(0, 60)) |>
    add_marginal(type = "histogram", bins = 10L, sides = "t")
  # bins 60 / 9 wide hold mpg in 4 bins; over mpg's own range there are 9
  h <- vplot(mt) |>
    mark_histogram(x = mpg, bins = 10L) |>
    scale_x_continuous(limits = c(0, 60))
  hy <- suppressWarnings(.build_panels(h))$panels[[1]]$resolved[[1]]$values$y
  expect_equal(marg_bars(p), sum(hy > 0))
  expect_equal(marg_bars(p), 4L)
  # limits on the data's range keep the last bin (centre 33.900000000000006)
  pr <- vplot(mt) |>
    mark_point(x = mpg, y = wt) |>
    xlim(range(mt$mpg)) |>
    add_marginal(type = "histogram", bins = 10L, sides = "t")
  expect_equal(marg_bars(pr), 9L)
})

test_that("a distribution mark with every row censored warns once", {
  d <- data.frame(g = c("a", "b", "a"), y = c(1, 2, 3))
  for (p in list(
    vplot(d) |> mark_violin(x = g, y = y) |> ylim(10, 20),
    vplot(d) |> mark_ridgeline(x = y, y = g) |> xlim(10, 20),
    vplot(d) |> mark_halfeye(x = g, y = y) |> ylim(10, 20)
  )) {
    w <- character()
    withCallingHandlers(
      oc_svg(p),
      warning = function(cnd) {
        w <<- c(w, conditionMessage(cnd))
        invokeRestart("muffleWarning")
      }
    )
    w2 <- oc_warnings(p)
    expect_length(w2, 1L)
    expect_match(w2, "Removed 3 rows")
  }
})

test_that("the roundoff tolerance scales with the limits' range", {
  # a range below 1 gets no absolute floor
  tiny <- vplot(data.frame(x = 1:3, y = c(1e-12, 2e-12, 5e-12))) |>
    mark_point(x = x, y = y) |>
    ylim(0, 3e-12)
  expect_equal(oc_removed(tiny), 1L)
  # a one-sided date-time limit: the range is filled from the data, not
  # taken from the size of the limit (~1.7e9 s)
  lim <- as.POSIXct("2024-01-01 12:00:00", tz = "UTC")
  dt <- data.frame(t = lim + c(-1, 0, 60, 3600), y = 1:4)
  p <- vplot(dt) |>
    mark_point(x = t, y = y) |>
    scale_x_datetime(limits = c(lim, NA))
  expect_equal(oc_removed(p), 1L)
  skip_if_not_installed("ggplot2")
  g <- ggplot2::ggplot(dt, ggplot2::aes(t, y)) +
    ggplot2::geom_point() +
    ggplot2::scale_x_datetime(limits = c(lim, NA))
  w <- character()
  withCallingHandlers(
    ggplot2::ggplotGrob(g),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  expect_match(w, "Removed 1 row", all = FALSE)
})

# The non-position scales censor by default too, as ggplot2's
# `continuous_scale()` does: a colour or fill outside `limits` takes
# `na.value`, a size or linewidth outside them draws nothing (the row is
# removed with the warning), and an alpha outside them is missing, which
# draws the mark opaque, as ggplot2 does.

test_that("non-position scales censor values outside their limits", {
  d <- data.frame(x = 1:5, y = 1:5, v = c(1, 2, 3, 4, 10))
  removed <- "Removed 1 row containing missing values or values outside the scale range"
  scale_of <- function(p, aes) suppressWarnings(.build_panels(p))$scales[[aes]]

  size <- vplot(d) |>
    mark_point(x = x, y = y, size = v) |>
    scale_size(limits = c(0, 5))
  expect_identical(
    oc_warnings(size),
    paste0(removed, " (layer 1, `mark_point()`).")
  )
  expect_true(is.na(scale_of(size, "size")$map(10)))
  expect_identical(spec_diagnose(size)$report$limits, 1L)

  col <- vplot(d) |>
    mark_point(x = x, y = y, color = v) |>
    scale_color_gradient(limits = c(0, 5), na.value = "#ff0000")
  expect_length(oc_warnings(col), 0L)
  expect_identical(scale_of(col, "color")$map(10), "#ff0000")
  fill <- vplot(d) |>
    mark_bar(x = x, y = y, fill = v) |>
    scale_fill_viridis_c(limits = c(0, 5), na.value = "#ff0000")
  expect_identical(scale_of(fill, "fill")$map(c(1, 10))[2], "#ff0000")

  alpha <- vplot(d) |>
    mark_point(x = x, y = y, alpha = v) |>
    scale_alpha(limits = c(0, 5))
  expect_length(oc_warnings(alpha), 0L)
  expect_true(is.na(scale_of(alpha, "alpha")$map(10)))
  svg <- oc_svg(alpha)
  expect_identical(
    oc_count(
      svg,
      "<circle[^>]*cy=\"[0-9.]+\" r=\"3.78\" fill=\"#000000\" stroke"
    ),
    1L
  )

  seg <- vplot(d) |>
    mark_segment(x = x, y = y, xend = x + 1, yend = y, linewidth = v) |>
    scale_linewidth(limits = c(0, 5))
  expect_identical(
    oc_warnings(seg),
    paste0(removed, " (layer 1, `mark_segment()`).")
  )
  expect_true(is.na(scale_of(seg, "linewidth")$map(10)))

  # `oob = "keep"` and `"squish"` draw every row, without a warning
  for (oob in c("keep", "squish")) {
    expect_length(
      oc_warnings(
        vplot(d) |>
          mark_point(x = x, y = y, size = v) |>
          scale_size(limits = c(0, 5), oob = oob)
      ),
      0L
    )
    expect_length(
      oc_warnings(
        vplot(d) |>
          mark_segment(x = x, y = y, xend = x + 1, yend = y, linewidth = v) |>
          scale_linewidth(limits = c(0, 5), oob = oob)
      ),
      0L
    )
  }
  # binned scales still squish
  expect_length(
    oc_warnings(
      vplot(d) |>
        mark_point(x = x, y = y, size = v) |>
        scale_size_binned(limits = c(0, 5))
    ),
    0L
  )
})

test_that("a line drops a censored linewidth at its ends only", {
  line <- function(v) {
    vplot(data.frame(x = 1:5, y = 1:5, v = v)) |>
      mark_line(x = x, y = y, linewidth = v) |>
      scale_linewidth(limits = c(0, 5))
  }
  # the last row is removed, as ggplot2 removes it
  expect_match(
    oc_warnings(line(c(1, 2, 3, 4, 10))),
    "Removed 1 row",
    fixed = TRUE
  )
  # an interior row is kept, as a gap in the width
  expect_length(oc_warnings(line(c(1, 2, 10, 4, 3))), 0L)
  # the removed end is not drawn: the line stops at the fourth point
  four <- vplot(data.frame(x = 1:4, y = 1:4, v = 1:4)) |>
    mark_line(x = x, y = y, linewidth = v) |>
    scale_linewidth(limits = c(0, 5))
  paths <- function(p) {
    svg <- oc_svg(p |> xlim(0, 6) |> ylim(0, 6))
    regmatches(svg, gregexpr(" d=\"[^\"]*\"", svg))[[1]]
  }
  expect_identical(paths(line(c(1, 2, 3, 4, 10))), paths(four))
  expect_false(identical(paths(line(c(1, 2, 3, 4, 4))), paths(four)))
})

test_that("non-position censoring matches ggplot2's removed rows", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(x = 1:6, y = 1:6, v = c(1, 2, 10, 4, 3, 12))
  gg_removed <- function(g) {
    w <- character()
    withCallingHandlers(
      ggplot2::ggplotGrob(g),
      warning = function(cnd) {
        w <<- c(w, conditionMessage(cnd))
        invokeRestart("muffleWarning")
      }
    )
    m <- regmatches(w, regexpr("(?<=Removed )[0-9]+(?= rows?)", w, perl = TRUE))
    sum(as.integer(m))
  }
  gg <- ggplot2::ggplot(d, ggplot2::aes(x, y))
  pairs <- list(
    size = list(
      vplot(d) |>
        mark_point(x = x, y = y, size = v) |>
        scale_size(limits = c(0, 5)),
      gg +
        ggplot2::geom_point(ggplot2::aes(size = v)) +
        ggplot2::scale_size(limits = c(0, 5))
    ),
    alpha = list(
      vplot(d) |>
        mark_point(x = x, y = y, alpha = v) |>
        scale_alpha(limits = c(0, 5)),
      gg +
        ggplot2::geom_point(ggplot2::aes(alpha = v)) +
        ggplot2::scale_alpha(limits = c(0, 5))
    ),
    segment = list(
      vplot(d) |>
        mark_segment(x = x, y = y, xend = x + 1, yend = y, linewidth = v) |>
        scale_linewidth(limits = c(0, 5)),
      gg +
        ggplot2::geom_segment(ggplot2::aes(
          xend = x + 1,
          yend = y,
          linewidth = v
        )) +
        ggplot2::scale_linewidth(limits = c(0, 5))
    ),
    line = list(
      vplot(d) |>
        mark_line(x = x, y = y, linewidth = v) |>
        scale_linewidth(limits = c(0, 5)),
      gg +
        ggplot2::geom_line(ggplot2::aes(linewidth = v)) +
        ggplot2::scale_linewidth(limits = c(0, 5))
    )
  )
  for (nm in names(pairs)) {
    expect_equal(
      oc_removed(pairs[[nm]][[1]]),
      gg_removed(pairs[[nm]][[2]]),
      info = nm
    )
  }
})

test_that("a rule outside the limits is removed with the warning", {
  d <- data.frame(x = 1:5, y = c(1, 2, 3, 6, 2))
  base <- vplot(d) |> mark_point(x = x, y = y)
  removed <- "Removed 1 row containing missing values or values outside the scale range (layer 2, `mark_rule()`)."
  expect_identical(
    oc_warnings(base |> mark_rule(y = c(2, 10)) |> ylim(0, 8)),
    removed
  )
  expect_identical(
    oc_warnings(base |> mark_rule(x = 10) |> xlim(0, 8)),
    removed
  )
  # a mapped intercept counts its row
  r <- data.frame(v = c(2, 4, 12))
  mapped <- base |> mark_rule(yintercept = v, data = r) |> ylim(0, 8)
  expect_identical(oc_warnings(mapped), removed)
  expect_identical(spec_diagnose(mapped)$report$limits, c(0L, 1L))
  # a rule repeated in every facet panel counts in each, as ggplot2's does
  fr <- data.frame(x = 1:4, y = 1:4, g = c("a", "a", "b", "b"))
  faceted <- vplot(fr) |>
    mark_point(x = x, y = y) |>
    mark_rule(yintercept = v, data = r) |>
    facet_wrap(~g) |>
    ylim(0, 8)
  expect_identical(
    oc_warnings(faceted),
    sub("1 row", "2 rows", removed, fixed = TRUE)
  )
  expect_identical(spec_diagnose(faceted)$report$limits, c(0L, 2L))
  # the rule is not drawn
  keys <- function(p) {
    el <- vellum::scene_model(vellum::as_vellum_scene(suppressWarnings(
      p
    )))$elements
    sum(el$mark == "segment")
  }
  expect_identical(
    suppressWarnings(keys(base |> mark_rule(y = c(2, 10)) |> ylim(0, 8))),
    suppressWarnings(keys(base |> mark_rule(y = 2) |> ylim(0, 8)))
  )
  # inside the limits, or kept / squished: no warning
  expect_length(oc_warnings(base |> mark_rule(y = 3) |> ylim(0, 8)), 0L)
  expect_length(
    oc_warnings(
      base |>
        mark_rule(y = 10) |>
        scale_y_continuous(limits = c(0, 8), oob = "keep")
    ),
    0L
  )
  # ggplot2 does not censor an abline or a polygon: neither warns
  expect_length(
    oc_warnings(base |> mark_abline(intercept = 100, slope = 1) |> ylim(0, 8)),
    0L
  )
  poly <- data.frame(
    x = c(1, 2, 1.5, 6, 7, 6.5),
    y = c(1, 1, 2, 6, 6, 7),
    id = rep(1:2, each = 3)
  )
  expect_length(
    oc_warnings(
      vplot(poly) |>
        mark_polygon(x = x, y = y, group = id) |>
        xlim(0, 5) |>
        ylim(0, 5)
    ),
    0L
  )
  skip_if_not_installed("ggplot2")
  w <- character()
  withCallingHandlers(
    ggplot2::ggplotGrob(
      ggplot2::ggplot(d, ggplot2::aes(x, y)) +
        ggplot2::geom_point() +
        ggplot2::geom_hline(yintercept = c(2, 10)) +
        ggplot2::ylim(0, 8)
    ),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  expect_match(w, "Removed 1 row", fixed = TRUE)
})

test_that("edge-width and edge-alpha scales censor values outside their limits, as ggraph", {
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(5)
  igraph::E(g)$w <- c(1, 2, 3, 8, 4)
  base <- vgraph(g, layout = "circle")
  scale_of <- function(p, aes) .build_panels(p)$scales[[aes]]
  edges_drawn <- function(p) {
    pr <- attr(vellum::as_vellum_scene(p), "vellumplot_provenance")
    sum(vapply(
      Filter(function(e) identical(e$mark, "edges"), pr),
      function(e) length(e$rows),
      integer(1)
    ))
  }

  width <- base |>
    mark_edges(linewidth = w) |>
    scale_edge_width(limits = c(0, 5))
  expect_true(is.na(scale_of(width, "edge_width")$map(8)))
  # the censored edge is not drawn, and (as in ggraph) not warned about
  expect_length(oc_warnings(width), 0L)
  expect_identical(edges_drawn(width), 4L)
  expect_identical(
    edges_drawn(
      base |>
        mark_edges(linewidth = w) |>
        scale_edge_width(limits = c(0, 5), oob = "squish")
    ),
    5L
  )

  alpha <- base |>
    mark_edges(alpha = w) |>
    scale_edge_alpha(limits = c(0, 5))
  expect_true(is.na(scale_of(alpha, "edge_alpha")$map(8)))
  # a censored alpha draws the edge opaque
  expect_length(oc_warnings(alpha), 0L)
  expect_identical(edges_drawn(alpha), 5L)
  expect_identical(oc_count(oc_svg(alpha), "stroke-opacity"), 4L)
})

test_that("a colour scale with na.value = NA removes the points and line ends it hides, as ggplot2", {
  d <- data.frame(x = 1:6, y = 1:6, v = c(1, 2, 10, 4, 3, NA))
  hidden <- function(mk, sc) {
    vplot(d) |>
      mk(x = x, y = y, color = v) |>
      sc(limits = c(0, 5), na.value = NA)
  }
  # a point is removed for its censored and its missing colour
  pt <- hidden(mark_point, scale_color_gradient)
  expect_identical(
    oc_warnings(pt),
    "Removed 2 rows containing missing values or values outside the scale range (layer 1, `mark_point()`)."
  )
  expect_identical(oc_count(oc_svg(pt), "<circle"), 4L)
  rep <- spec_diagnose(pt)$report
  expect_identical(c(rep$missing, rep$limits), c(1L, 1L))
  expect_identical(oc_removed(hidden(mark_point, scale_color_continuous)), 2L)
  # a line or step only at its ends: the interior censored row stays
  expect_identical(oc_removed(hidden(mark_line, scale_color_gradient)), 1L)
  expect_identical(oc_removed(hidden(mark_step, scale_color_gradient)), 1L)
  # the default na.value draws the rows grey, without a warning
  expect_length(
    oc_warnings(
      vplot(d) |>
        mark_point(x = x, y = y, color = v) |>
        scale_color_gradient(limits = c(0, 5))
    ),
    0L
  )
  # a segment and a bar need no colour, as in ggplot2
  expect_length(
    oc_warnings(
      vplot(d) |>
        mark_segment(x = x, y = y, xend = x + 1, yend = y, color = v) |>
        scale_color_gradient(limits = c(0, 5), na.value = NA)
    ),
    0L
  )
  expect_length(
    oc_warnings(
      vplot(d) |>
        mark_bar(x = x, y = y, fill = v) |>
        scale_fill_gradient(limits = c(0, 5), na.value = NA)
    ),
    0L
  )
  skip_if_not_installed("ggplot2")
  gg_removed <- function(geom) {
    w <- character()
    withCallingHandlers(
      ggplot2::ggplotGrob(
        ggplot2::ggplot(d, ggplot2::aes(x, y, colour = v)) +
          geom +
          ggplot2::scale_colour_gradient(limits = c(0, 5), na.value = NA)
      ),
      warning = function(cnd) {
        w <<- c(w, conditionMessage(cnd))
        invokeRestart("muffleWarning")
      }
    )
    m <- regmatches(w, regexpr("(?<=Removed )[0-9]+(?= rows?)", w, perl = TRUE))
    sum(as.integer(m))
  }
  expect_identical(oc_removed(pt), gg_removed(ggplot2::geom_point()))
  expect_identical(
    oc_removed(hidden(mark_line, scale_color_gradient)),
    gg_removed(ggplot2::geom_line())
  )
  expect_identical(
    oc_removed(hidden(mark_step, scale_color_gradient)),
    gg_removed(ggplot2::geom_step())
  )
})

test_that("a line or step drops a removed end row before it is drawn, as ggplot2", {
  # every drawn path or segment, on fixed axes and without the legend (whose
  # NA key comes and goes with the removed row) so the plots compare
  geometry <- function(p) {
    svg <- oc_svg(
      p |> xlim(0, 5) |> ylim(0, 5) |> theme(legend.position = "none")
    )
    regmatches(svg, gregexpr(" d=\"[^\"]*\"", svg))[[1]]
  }
  colour_step <- function(d, direction = "hv") {
    vplot(d) |>
      mark_step(x = x, y = y, color = v, direction = direction) |>
      scale_color_gradient(limits = c(0, 5), na.value = NA)
  }
  width_step <- function(d, direction = "hv") {
    vplot(d) |>
      mark_step(x = x, y = y, linewidth = v, direction = direction) |>
      scale_linewidth(limits = c(0, 5))
  }
  last_na <- data.frame(x = 1:4, y = 1:4, v = c(1, 2, 3, NA))
  first_na <- data.frame(x = 1:4, y = 1:4, v = c(NA, 2, 3, 4))
  for (dir in c("hv", "vh")) {
    for (step in list(colour_step, width_step)) {
      # the step ends at (3, 3): no tread or riser reaches the removed row
      expect_identical(
        geometry(step(last_na, dir)),
        geometry(step(last_na[1:3, ], dir)),
        info = dir
      )
      expect_identical(
        geometry(step(first_na, dir)),
        geometry(step(first_na[2:4, ], dir)),
        info = dir
      )
    }
  }
  # a line whose first row is removed still draws the rest
  colour_line <- function(d) {
    vplot(d) |>
      mark_line(x = x, y = y, color = v) |>
      scale_color_gradient(limits = c(0, 5), na.value = NA)
  }
  expect_identical(
    geometry(colour_line(first_na)),
    geometry(colour_line(first_na[2:4, ]))
  )
  expect_identical(oc_removed(colour_step(last_na)), 1L)
  expect_identical(oc_removed(width_step(first_na, "vh")), 1L)
})

test_that("a line whose colour holds constant over the rows left after a removed end is one path", {
  colour_line <- function(d) {
    vplot(d) |>
      mark_line(x = x, y = y, color = v) |>
      scale_color_gradient(limits = c(0, 5), na.value = NA) |>
      xlim(0, 5) |>
      ylim(0, 5) |>
      theme(legend.position = "none")
  }
  # a missing or censored end row; the plot of the rows left draws one path
  cases <- list(
    list(v = c(NA, 2, 2, 2), kept = 2:4),
    list(v = c(2, 2, 2, NA), kept = 1:3),
    list(v = c(9, 2, 2, 9), kept = 2:3)
  )
  # every drawn path element, with its stroke
  paths <- function(p) {
    svg <- oc_svg(p)
    regmatches(svg, gregexpr("<path [^>]*>", svg))[[1]]
  }
  for (case in cases) {
    d <- data.frame(x = 1:4, y = c(1, 3, 2, 4), v = case$v)
    expect_identical(
      paths(colour_line(d)),
      paths(colour_line(d[case$kept, ])),
      info = toString(case$v)
    )
  }
})

test_that("a dot plot's dots draw whatever their colour, without a warning", {
  d <- data.frame(x = c(1, 1, 2, 3, 3, 3), g = c(1, 1, 2, 9, 9, 9))
  p <- vplot(d) |>
    mark_dotplot(x = x, color = g) |>
    scale_color_gradient(limits = c(0, 5), na.value = NA)
  expect_length(oc_warnings(p), 0L)
  expect_identical(spec_diagnose(p)$report$dropped, 0L)
})

test_that("a missing rule intercept is removed with the warning, as ggplot2", {
  d <- data.frame(x = 1:4, y = 1:4, g = c("a", "a", "b", "b"))
  base <- vplot(d) |> mark_point(x = x, y = y)
  removed <- "Removed 1 row containing missing values or values outside the scale range (layer 2, `mark_rule()`)."
  constant <- base |> mark_rule(y = c(NA, 3))
  expect_identical(oc_warnings(constant), removed)
  expect_identical(oc_warnings(base |> mark_rule(x = c(NA, 3))), removed)
  expect_identical(spec_diagnose(constant)$report$missing, c(0L, 1L))
  # a mapped intercept counts its rows
  r <- data.frame(v = c(NA, 2, NA))
  mapped <- base |> mark_rule(yintercept = v, data = r)
  expect_identical(oc_removed(mapped), 2L)
  expect_identical(spec_diagnose(mapped)$report$missing, c(0L, 2L))
  # a constant rule repeated in every facet panel counts in each
  expect_identical(oc_removed(constant |> facet_wrap(~g)), 2L)
  skip_if_not_installed("ggplot2")
  gg_removed <- function(g) {
    w <- character()
    withCallingHandlers(
      ggplot2::ggplotGrob(g),
      warning = function(cnd) {
        w <<- c(w, conditionMessage(cnd))
        invokeRestart("muffleWarning")
      }
    )
    m <- regmatches(w, regexpr("(?<=Removed )[0-9]+(?= rows?)", w, perl = TRUE))
    sum(as.integer(m))
  }
  gg <- ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_point()
  expect_identical(
    oc_removed(constant),
    gg_removed(gg + ggplot2::geom_hline(yintercept = c(NA, 3)))
  )
  expect_identical(
    oc_removed(constant |> facet_wrap(~g)),
    gg_removed(
      gg + ggplot2::geom_hline(yintercept = c(NA, 3)) + ggplot2::facet_wrap(~g)
    )
  )
})

test_that("an abline missing its slope or intercept is removed with the warning, as ggplot2", {
  d <- data.frame(x = 1:4, y = 1:4, g = c("a", "a", "b", "b"))
  base <- vplot(d) |> mark_point(x = x, y = y)
  na_intercept <- base |> mark_abline(intercept = c(NA, 3))
  expect_identical(
    oc_warnings(na_intercept),
    "Removed 1 row containing missing values or values outside the scale range (layer 2, `mark_abline()`)."
  )
  expect_identical(spec_diagnose(na_intercept)$report$missing, c(0L, 1L))
  # only the line with both a slope and an intercept is drawn
  expect_identical(
    oc_svg(na_intercept),
    oc_svg(base |> mark_abline(intercept = 3))
  )
  # a row missing both counts once; a missing slope counts too
  expect_identical(
    oc_removed(
      base |> mark_abline(slope = c(NA, 1, NA), intercept = c(NA, 0, 1))
    ),
    2L
  )
  # a constant abline repeated in every facet panel counts in each
  expect_identical(oc_removed(na_intercept |> facet_wrap(~g)), 2L)
  expect_length(oc_warnings(base |> mark_abline(intercept = c(1, 3))), 0L)
  skip_if_not_installed("ggplot2")
  gg_removed <- function(g) {
    w <- character()
    withCallingHandlers(
      ggplot2::ggplotGrob(g),
      warning = function(cnd) {
        w <<- c(w, conditionMessage(cnd))
        invokeRestart("muffleWarning")
      }
    )
    m <- regmatches(w, regexpr("(?<=Removed )[0-9]+(?= rows?)", w, perl = TRUE))
    sum(as.integer(m))
  }
  gg <- ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_point()
  expect_identical(
    oc_removed(na_intercept),
    gg_removed(gg + ggplot2::geom_abline(intercept = c(NA, 3)))
  )
  expect_identical(
    oc_removed(na_intercept |> facet_wrap(~g)),
    gg_removed(
      gg + ggplot2::geom_abline(intercept = c(NA, 3)) + ggplot2::facet_wrap(~g)
    )
  )
})

test_that("rows missing a position are worded as in ggplot2", {
  d <- data.frame(x = c(1, 2, NA), y = 1:3)
  expect_identical(
    oc_warnings(vplot(d) |> mark_point(x = x, y = y)),
    "Removed 1 row containing missing values or values outside the scale range (layer 1, `mark_point()`)."
  )
})

test_that("a reversed scale stays reversed for either limit order", {
  d <- data.frame(x = c(5, 10, 20, 30), y = 1:4)
  dom <- function(lim) {
    p <- vplot(d) |> mark_point(x = x, y = y) |> scale_x_reverse(limits = lim)
    suppressWarnings(.build_panels(p))$scales$x$domain
  }
  want <- rev(scales::expand_range(c(5, 40), mul = 0.05))
  expect_equal(dom(c(5, 40)), want)
  expect_equal(dom(c(40, 5)), want)
  skip_if_not_installed("ggplot2")
  b <- ggplot2::ggplot_build(
    ggplot2::ggplot(d, ggplot2::aes(x, y)) +
      ggplot2::geom_point() +
      ggplot2::scale_x_reverse(limits = c(40, 5))
  )
  expect_equal(dom(c(40, 5)), -b$layout$panel_params[[1]]$x.range)
})
