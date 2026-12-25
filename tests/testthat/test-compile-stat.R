# Data-space statistical transforms (bin, count, smooth) + after_stat().

test_that("mark_histogram() records a bin stat", {
  p <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
  L <- p@layers[[1]]
  expect_identical(L@mark, "bar")
  expect_identical(L@stat, "bin")
  expect_equal(L@stat_params$bins, 8)
})

test_that("after_stat() marks a stage-2 channel", {
  p <- vplot(mtcars) |> mark_histogram(x = mpg, y = after_stat(density))
  ch <- p@layers[[1]]@encoding$y
  expect_true(ch@after)
  expect_identical(rlang::as_label(rlang::quo_get_expr(ch@expr)), "density")
})

test_that("the bin stat counts all rows across bins", {
  p <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_equal(length(r$values$x), 8) # one row per bin
  expect_equal(sum(r$values$y), nrow(mtcars)) # counts cover every row
})

test_that("after_stat(density) integrates to ~1 over bin widths", {
  p <- vplot(mtcars) |>
    mark_histogram(x = mpg, bins = 10, y = after_stat(density))
  r <- vellumplot:::.resolve_layers(p)[[1]]
  width <- diff(sort(r$values$x))[1]
  expect_equal(sum(r$values$y) * width, 1, tolerance = 0.02)
})

test_that("the bin stat carries the bin width into the layer (bars touch)", {
  p <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_false(is.null(r$values$width))
  # the propagated width equals the spacing between adjacent bin centres, so
  # histogram bars meet edge-to-edge rather than leaving a 10% gap
  expect_equal(r$values$width[1], diff(sort(r$values$x))[1], tolerance = 1e-8)
})

test_that("grouped histogram density integrates to 1 per group", {
  set.seed(1)
  df <- data.frame(
    v = c(rnorm(200), rnorm(80) + 5), # unequal group sizes
    g = factor(rep(c("a", "b"), c(200, 80)))
  )
  # position = "identity" so y stays the per-group density (stacking would sum
  # the groups' densities per bin and hide the normalisation).
  r <- vellumplot:::.resolve_layers(
    vplot(df) |>
      mark_histogram(
        x = v,
        fill = g,
        y = after_stat(density),
        bins = 12,
        position = "identity"
      )
  )[[1]]
  grp <- as.character(r$values$fill)
  dens <- r$values$y
  w <- r$values$width
  for (gi in unique(grp)) {
    sel <- grp == gi
    expect_equal(sum(dens[sel]) * w[sel][1], 1, tolerance = 0.02)
  }
})

test_that("binning stats drop the layer with one warning on all-NA input", {
  na_df <- data.frame(v = rep(NA_real_, 5), w = rep(NA_real_, 5))
  drops <- function(p) {
    r <- suppressWarnings(vellumplot:::.resolve_layers(p))[[1]]
    expect_identical(r$n, 0L)
    # the "Removed 5 rows" warning says why; no second "layer is dropped"
    w <- NULL
    withCallingHandlers(
      vellumplot:::.resolve_layers(p),
      warning = function(cnd) {
        w <<- c(w, list(cnd))
        invokeRestart("muffleWarning")
      }
    )
    expect_length(w, 1L)
    expect_s3_class(w[[1]], "vellumplot_nonfinite_rows")
  }
  drops(vplot(na_df) |> mark_histogram(x = v))
  drops(vplot(na_df) |> mark_bin2d(x = v, y = w))
  drops(vplot(na_df) |> mark_hex(x = v, y = w))
})

test_that("the count stat preserves a custom factor level order on x", {
  d <- data.frame(
    g = factor(c("hi", "lo", "mid"), levels = c("lo", "mid", "hi"))
  )
  p <- vplot(d) |> mark_bar(x = g)
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_s3_class(r$values$x, "factor")
  expect_equal(levels(r$values$x), c("lo", "mid", "hi"))
})

test_that("the count stat tallies rows per category", {
  d <- data.frame(g = c("a", "a", "b"))
  p <- vplot(d) |> mark_bar(x = g)
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_setequal(r$values$x, c("a", "b"))
  expect_equal(r$values$y[match("a", r$values$x)], 2)
})

test_that("the smooth stat fits a dense line with a ribbon", {
  p <- vplot(mtcars) |>
    mark_smooth(x = wt, y = mpg, method = "lm", formula = y ~ x)
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_equal(r$n, 80) # dense prediction grid
  expect_false(is.null(r$values$ymin))
  expect_true(all(r$values$ymin <= r$values$y & r$values$y <= r$values$ymax))
  # fitted y replaces the raw response (negative slope for wt vs mpg)
  expect_lt(r$values$y[80], r$values$y[1])
})

test_that("smooth respects se = FALSE", {
  p <- vplot(mtcars) |>
    mark_smooth(x = wt, y = mpg, se = FALSE, method = "loess", formula = y ~ x)
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_null(r$values$ymin)
})

test_that("the y axis covers the smooth ribbon extent", {
  p <- vplot(mtcars) |>
    mark_smooth(x = wt, y = mpg, method = "loess", formula = y ~ x)
  sc <- vellumplot:::.build_panels(p)$scales
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_lte(sc$y$domain[1], min(r$values$ymin))
  expect_gte(sc$y$domain[2], max(r$values$ymax))
})

test_that("after_stat without a stat is an error", {
  expect_error(
    vellum::as_vellum_scene(
      vplot(mtcars) |> mark_point(x = wt, y = after_stat(count))
    ),
    "after_stat"
  )
})

test_that("an unknown smoothing method errors", {
  expect_error(
    vellum::as_vellum_scene(
      vplot(mtcars) |> mark_smooth(x = wt, y = mpg, method = "bogus")
    ),
    "method"
  )
})

test_that("loess smoothing fits a dense line with a ribbon", {
  p <- vplot(mtcars) |>
    mark_smooth(x = wt, y = mpg, method = "loess", formula = y ~ x)
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_equal(r$n, 80)
  expect_false(is.null(r$values$ymin))
  expect_true(all(r$values$ymin <= r$values$y & r$values$y <= r$values$ymax))
})

test_that("auto smoothing resolves to loess for a small group", {
  # auto (< 1000 points) == loess: same fitted line as an explicit loess.
  auto <- quiet_smooth(vellumplot:::.resolve_layers(
    vplot(mtcars) |> mark_smooth(x = wt, y = mpg)
  ))[[1]]
  loess <- vellumplot:::.resolve_layers(
    vplot(mtcars) |>
      mark_smooth(x = wt, y = mpg, method = "loess", formula = y ~ x)
  )[[1]]
  expect_equal(auto$values$y, loess$values$y)
})

test_that("auto smoothing fits every group with the method of the largest group", {
  skip_if_not_installed("mgcv")
  set.seed(1)
  d <- data.frame(
    x = c(seq(0, 1, length.out = 1000), seq(0, 1, length.out = 40)),
    g = rep(c("big", "small"), c(1000, 40))
  )
  d$y <- sin(d$x * 6) + rnorm(nrow(d), sd = 0.3)
  fit <- function(method) {
    r <- suppressMessages(vellumplot:::.resolve_layers(
      vplot(d) |> mark_smooth(x = x, y = y, color = g, method = method)
    ))[[1]]
    r$values$y[r$values$color == "small"]
  }
  # 1000 rows in the largest group: gam for the small group too
  expect_equal(fit("auto"), fit("gam"))
  expect_false(isTRUE(all.equal(fit("auto"), fit("loess"))))
})

test_that("auto smoothing chooses one method over all facet panels", {
  skip_if_not_installed("mgcv")
  d <- data.frame(
    x = c(seq(0, 1, length.out = 1000), seq(0, 1, length.out = 40)),
    f = rep(c("big", "small"), c(1000, 40))
  )
  d$y <- cos(d$x * 5)
  small_fit <- function(method) {
    p <- vplot(d) |>
      mark_smooth(x = x, y = y, method = method, se = FALSE) |>
      facet_wrap(~f)
    b <- vellumplot:::.build_panels(p)
    b$panels[[2]]$resolved[[1]]$values$y
  }
  expect_message(auto <- small_fit("auto"), "method = 'gam'")
  expect_equal(auto, quiet_smooth(small_fit("gam")))
})

test_that("smoothing says once which method and formula it chose", {
  msgs <- collect_messages(vellum::as_vellum_scene(
    vplot(iris) |>
      mark_smooth(x = Sepal.Length, y = Sepal.Width, color = Species) |>
      facet_wrap(~Species)
  ))
  expect_identical(
    msgs,
    "`mark_smooth()` using method = 'loess' and formula = 'y ~ x'"
  )
  # a formula given is not repeated back
  expect_message(
    vellum::as_vellum_scene(
      vplot(mtcars) |> mark_smooth(x = wt, y = mpg, formula = y ~ x)
    ),
    "method = 'loess'$"
  )
  # a method given without a formula names the default formula, as ggplot2
  # does, once over the panels
  expect_identical(
    collect_messages(vellum::as_vellum_scene(
      vplot(mtcars) |>
        mark_smooth(x = wt, y = mpg, method = "lm") |>
        facet_wrap(~am)
    )),
    "`mark_smooth()` using formula = 'y ~ x'"
  )
  # with both given there is nothing to say
  expect_no_message(
    vellum::as_vellum_scene(
      vplot(mtcars) |>
        mark_smooth(x = wt, y = mpg, method = "lm", formula = y ~ x)
    )
  )
})

test_that("auto smoothing counts rows with a missing position in a group", {
  skip_if_not_installed("mgcv")
  # 990 finite rows and 20 missing ones: 1010 rows, so gam, as in ggplot2
  set.seed(3)
  d <- data.frame(x = c(runif(990), rep(NA, 20)), y = rnorm(1010))
  expect_message(
    suppressWarnings(vellum::as_vellum_scene(
      vplot(d) |> mark_smooth(x = x, y = y)
    )),
    "method = 'gam'"
  )
})

test_that("gam smoothing falls back to lm with a message when mgcv is missing", {
  is_installed <- rlang::is_installed
  local_mocked_bindings(
    is_installed = function(pkg, ...) {
      !identical(pkg, "mgcv") && is_installed(pkg, ...)
    },
    .package = "rlang"
  )
  fallback <- paste0(
    "The `method` was set to \"gam\", but mgcv is not installed.\n",
    "! Falling back to `method = \"lm\"`.\n",
    "i Install mgcv or change the `method` argument to resolve this issue."
  )
  plain <- function(m) cli::ansi_strip(gsub("\u2139", "i", m))
  lm_fit <- resolve1(
    vplot(mtcars) |>
      mark_smooth(x = wt, y = mpg, method = "lm", formula = y ~ x)
  )
  # asked for, once over the facet panels
  p <- vplot(mtcars) |> mark_smooth(x = wt, y = mpg, method = "gam")
  msgs <- collect_messages(vellum::as_vellum_scene(p |> facet_wrap(~am)))
  expect_identical(
    plain(msgs),
    c(fallback, "`mark_smooth()` using formula = 'y ~ x'")
  )
  gam <- suppressMessages(resolve1(p))
  expect_equal(gam$values$y, lm_fit$values$y)
  # chosen by "auto" for a group of 1,000 rows or more
  set.seed(1)
  d <- data.frame(x = runif(1000))
  d$y <- d$x + rnorm(1000, sd = 0.1)
  msgs <- collect_messages(vellum::as_vellum_scene(
    vplot(d) |> mark_smooth(x = x, y = y)
  ))
  expect_identical(
    plain(msgs),
    c(fallback, "`mark_smooth()` using method = 'gam' and formula = 'y ~ x'")
  )
  auto <- suppressMessages(resolve1(vplot(d) |> mark_smooth(x = x, y = y)))
  lm_d <- resolve1(
    vplot(d) |> mark_smooth(x = x, y = y, method = "lm", formula = y ~ x)
  )
  expect_equal(auto$values$y, lm_d$values$y)
})

test_that("glm smoothing back-transforms a logistic fit into (0, 1)", {
  skip_if_not_installed("MASS")
  withr::with_seed(1, {
    d <- data.frame(x = runif(120, 0, 10))
    d$y <- rbinom(120, 1, stats::plogis(d$x - 5))
  })
  p <- vplot(d) |>
    mark_smooth(
      x = x,
      y = y,
      method = "glm",
      method.args = list(family = binomial()),
      formula = y ~ x
    )
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_true(all(r$values$y > 0 & r$values$y < 1))
  expect_true(all(r$values$ymin >= 0 & r$values$ymax <= 1))
  expect_lt(r$values$y[1], r$values$y[80]) # increasing
})

test_that("gam smoothing needs mgcv and fits a smooth", {
  skip_if_not_installed("mgcv")
  p <- vplot(mtcars) |>
    mark_smooth(x = wt, y = mpg, method = "gam", formula = y ~ s(x, bs = "cs"))
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_equal(r$n, 80)
  expect_false(is.null(r$values$ymin))
})

test_that("gam smoothing fits by REML with a shrinkage spline, as ggplot2 does", {
  skip_if_not_installed("mgcv")
  # (the default gam formula is part of what this checks)
  r <- quiet_smooth(vellumplot:::.resolve_layers(
    vplot(mtcars) |> mark_smooth(x = wt, y = mpg, method = "gam", se = FALSE)
  ))[[1]]
  fit <- mgcv::gam(
    mpg ~ s(wt, bs = "cs"),
    data = mtcars,
    method = "REML"
  )
  nd <- data.frame(wt = seq(min(mtcars$wt), max(mtcars$wt), length.out = 80))
  expect_equal(r$values$y, unname(as.numeric(predict(fit, nd))))
  # an explicit fitting method in `method.args` still wins
  gcv <- quiet_smooth(vellumplot:::.resolve_layers(
    vplot(mtcars) |>
      mark_smooth(
        x = wt,
        y = mpg,
        method = "gam",
        se = FALSE,
        method.args = list(method = "GCV.Cp")
      )
  ))[[1]]
  fit_gcv <- mgcv::gam(mpg ~ s(wt, bs = "cs"), data = mtcars)
  expect_equal(gcv$values$y, unname(as.numeric(predict(fit_gcv, nd))))
})

test_that("quantile regression draws a line only, one tau per layer", {
  skip_if_not_installed("quantreg")
  p <- vplot(mtcars) |>
    mark_smooth(
      x = wt,
      y = mpg,
      method = "rq",
      method.args = list(tau = 0.9),
      formula = y ~ x
    )
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_equal(r$n, 80)
  expect_null(r$values$ymin) # no confidence ribbon for rq
  expect_error(
    vellum::as_vellum_scene(
      vplot(mtcars) |>
        mark_smooth(
          x = wt,
          y = mpg,
          method = "rq",
          method.args = list(tau = c(0.1, 0.9)),
          formula = y ~ x
        )
    ),
    "single"
  )
})

test_that("a smooth group the model cannot fit is skipped with a warning", {
  d <- data.frame(
    x = c(1:10, 1, 2),
    y = c(sin(1:10), 1, 2),
    g = rep(c("a", "b"), c(10, 2))
  )
  w <- character()
  r <- withCallingHandlers(
    vellumplot:::.resolve_layers(
      vplot(d) |>
        mark_smooth(x = x, y = y, color = g, method = "loess", formula = y ~ x)
    )[[1]],
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  expect_match(w, "Skipping b: the fit failed", all = FALSE)
  # the group that fits is still drawn
  expect_equal(r$n, 80)
  expect_setequal(as.character(unique(r$values$color)), "a")
})

test_that("statistical marks render", {
  f1 <- local_tempfile(fileext = ".png")
  render_plot(vplot(mtcars) |> mark_histogram(x = mpg, bins = 10), f1)
  expect_gt(file.info(f1)$size, 0)
  f2 <- local_tempfile(fileext = ".png")
  render_plot(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      mark_smooth(x = wt, y = mpg, method = "loess", formula = y ~ x),
    f2
  )
  expect_gt(file.info(f2)$size, 0)
})

test_that("an empty facet cell does not crash an after_stat mark (renders blank)", {
  # facet_grid with a missing a x b combination leaves an empty cell; the stat
  # short-circuits to an empty layer, and its after_stat channels (count/n/...)
  # must not be evaluated against the column-less frame.
  set.seed(1)
  d <- data.frame(
    x = rnorm(60),
    y = rnorm(60),
    a = rep(c("p", "q"), 30),
    b = rep(c("m", "n", "o"), each = 20)
  )
  d <- d[!(d$a == "p" & d$b == "o"), ] # drop the p x o cell
  expect_no_error(plot_svg(
    vplot(d) |> mark_bin2d(x = x, y = y) |> facet_grid(a ~ b)
  ))
  expect_no_error(plot_svg(
    vplot(d) |> mark_count(x = x, y = y) |> facet_grid(a ~ b)
  ))
  expect_no_error(plot_svg(
    vplot(d) |> mark_hex(x = x, y = y) |> facet_grid(a ~ b)
  ))
  # an explicit after_stat() on a histogram in an empty cell is fine too
  expect_no_error(plot_svg(
    vplot(d) |>
      mark_histogram(x = x, y = after_stat(density)) |>
      facet_grid(a ~ b)
  ))
})

# Stat parameter validation and stat edge cases.

test_that("bad stat parameters fail in the constructor, naming the argument", {
  p <- vplot(mtcars)
  expect_error(mark_histogram(p, x = mpg, bins = 0), "`bins`")
  expect_error(mark_histogram(p, x = mpg, bins = 2.5), "whole number")
  expect_error(mark_hex(p, x = wt, y = mpg, bins = -3), "`bins`")
  expect_error(mark_bin2d(p, x = wt, y = mpg, bins = NA), "`bins`")
  expect_error(mark_dotplot(p, x = mpg, binwidth = -1), "`binwidth`")
  expect_error(mark_dotplot(p, x = mpg, binwidth = 0), "positive")
  expect_error(mark_density(p, x = mpg, adjust = 0), "`adjust`")
  expect_error(mark_violin(p, x = cyl, y = mpg, adjust = -1), "`adjust`")
  expect_error(mark_ridgeline(p, x = mpg, y = cyl, height = 0), "`height`")
  expect_error(mark_smooth(p, x = wt, y = mpg, level = 2), "`level`")
  expect_error(mark_smooth(p, x = wt, y = mpg, level = 0), "between 0 and 1")
  expect_error(mark_smooth(p, x = wt, y = mpg, span = 0), "`span`")
  expect_error(mark_ellipse(p, x = wt, y = mpg, level = 1.5), "`level`")
  expect_error(mark_contour(p, x = wt, y = mpg, bins = 0), "`bins`")
  expect_error(mark_histogram(p, x = mpg, bins = "a"), "a string")
  # the error is reported from the constructor the user called
  err <- tryCatch(mark_histogram(p, x = mpg, bins = 0), error = identity)
  expect_match(format(conditionCall(err)), "mark_histogram")
})

test_that("valid stat parameters still pass", {
  p <- vplot(mtcars)
  expect_no_error(mark_histogram(p, x = mpg, bins = 5))
  expect_no_error(mark_dotplot(p, x = mpg, binwidth = NULL))
  expect_no_error(mark_ellipse(p, x = wt, y = mpg, type = "euclid", level = 3))
  expect_no_error(mark_smooth(p, x = wt, y = mpg, level = 0.9))
})

test_that("an ungrouped layer with too few points warns and is dropped", {
  p <- vplot(data.frame(x = 1, y = 2)) |>
    mark_point(x = x, y = y) |>
    mark_density(x = x)
  expect_warning(vellum::as_vellum_scene(p), "at least 2")
  m <- suppressWarnings(vellum::vl_scene_model(vellum::as_vellum_scene(p)))
  # the point layer still draws
  expect_true("point" %in% m$elements$mark)
  # a smooth through one x value is dropped the same way
  q <- vplot(data.frame(x = c(1, 1), y = 1:2)) |>
    mark_smooth(x = x, y = y, method = "loess", formula = y ~ x)
  expect_warning(vellum::as_vellum_scene(q), class = "vellumplot_stat_dropped")
})

test_that("a plot of zero rows draws an empty panel", {
  expect_no_error(vellum::as_vellum_scene(
    vplot(mtcars[0, ]) |> mark_histogram(x = mpg)
  ))
  expect_no_error(vellum::as_vellum_scene(
    vplot(mtcars[0, ]) |> mark_density(x = mpg)
  ))
})

test_that("a plot with no y at all names the missing axis", {
  expect_error(
    vellum::as_vellum_scene(vplot(mtcars) |> mark_point(x = mpg)),
    "No layer maps"
  )
})

test_that("mark_rug() works on one axis alone", {
  m <- vellum::vl_scene_model(vellum::as_vellum_scene(
    vplot(mtcars) |> mark_rug(x = mpg)
  ))
  # one tick per row
  expect_gte(sum(m$elements$mark == "segment"), nrow(mtcars))
  expect_no_error(vellum::as_vellum_scene(vplot(mtcars) |> mark_rug(y = mpg)))
})

test_that("stats report rows left out for a non-finite input", {
  d <- data.frame(x = c(1, 2, Inf, 3, -Inf))
  expect_warning(
    vellum::as_vellum_scene(vplot(d) |> mark_histogram(x = x, bins = 3)),
    "Removed 2 rows containing non-finite values"
  )
  r <- suppressWarnings(
    vellumplot:::.resolve_layers(vplot(d) |> mark_histogram(x = x, bins = 3))
  )[[1]]
  expect_equal(sum(r$values$y), 3)
  expect_warning(
    vellum::as_vellum_scene(vplot(d) |> mark_density(x = x)),
    class = "vellumplot_nonfinite_rows"
  )
})

# Small stat mismatches against ggplot2.

test_that("mark_count()'s prop is the share of the point's group", {
  r <- vellumplot:::.resolve_layers(
    vplot(mtcars) |>
      mark_count(x = cyl, y = gear, color = factor(am), size = after_stat(prop))
  )[[1]]
  sums <- as.vector(tapply(r$values$size, as.character(r$values$color), sum))
  expect_equal(sums, c(1, 1))
  # ungrouped: the share of the whole layer
  r1 <- vellumplot:::.resolve_layers(
    vplot(mtcars) |> mark_count(x = cyl, y = gear, size = after_stat(prop))
  )[[1]]
  expect_equal(sum(r1$values$size), 1)
})

test_that("mark_count() without x or y names the missing aesthetic", {
  d <- data.frame(g = c("a", "a", "b"), v = 1:3)
  for (p in list(
    vplot(d) |> mark_count(x = g),
    vplot(d) |> mark_count(y = g)
  )) {
    expect_error(
      .build_panels(p),
      class = "vellumplot_stat_sum_input"
    )
  }
  expect_snapshot(.build_panels(vplot(d) |> mark_count(x = g)), error = TRUE)
})

test_that("mark_count() messages name mark_count()", {
  d <- data.frame(x = c(1, 1, 2, NA), y = c(1, 1, 2, 3), w = letters[1:4])
  expect_warning(
    plot_svg(vplot(d) |> mark_count(x = x, y = y)),
    "mark_count()",
    fixed = TRUE
  )
  expect_error(
    .build_panels(vplot(d) |> mark_count(x = x, y = y, weight = w)),
    "mark_count()",
    fixed = TRUE
  )
})

test_that("the count stat computes prop, with density kept as an alias", {
  p <- vplot(mtcars) |> mark_bar(x = factor(cyl), y = after_stat(prop))
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_equal(r$values$y, as.numeric(table(mtcars$cyl)) / nrow(mtcars))
  q <- vplot(mtcars) |> mark_bar(x = factor(cyl), y = after_stat(density))
  expect_equal(vellumplot:::.resolve_layers(q)[[1]]$values$y, r$values$y)
  # grouped: each group sums to 1
  g <- vplot(mtcars) |>
    mark_bar(
      x = factor(cyl),
      y = after_stat(prop),
      fill = factor(am),
      position = "identity"
    )
  rg <- vellumplot:::.resolve_layers(g)[[1]]
  expect_equal(
    as.vector(tapply(rg$values$y, as.character(rg$values$fill), sum)),
    c(1, 1)
  )
})

test_that("mark_density() refuses both x and y, as ggplot2", {
  expect_snapshot(
    build_panels(vplot(mtcars) |> mark_density(x = mpg, y = hp)),
    error = TRUE
  )
  # a y read from the stat is not a second position
  expect_no_error(
    build_panels(
      vplot(mtcars) |> mark_density(x = mpg, y = after_stat(density))
    )
  )
})

test_that("mark_density() is evaluated over the data range, as ggplot2's", {
  r <- vellumplot:::.resolve_layers(vplot(mtcars) |> mark_density(x = mpg))[[1]]
  expect_equal(range(r$values$x), range(mtcars$mpg))
  ref <- stats::density(
    mtcars$mpg,
    from = min(mtcars$mpg),
    to = max(mtcars$mpg)
  )
  expect_equal(r$values$y, ref$y)
  # grouped: every group spans the layer's range ...
  g <- vellumplot:::.resolve_layers(
    vplot(mtcars) |> mark_density(x = mpg, fill = factor(cyl))
  )[[1]]
  for (lev in c("4", "6", "8")) {
    sel <- as.character(g$values$fill) == lev
    expect_equal(range(g$values$x[sel]), range(mtcars$mpg))
  }
  # ... unless trim = TRUE, which ends each at its own data
  t <- vellumplot:::.resolve_layers(
    vplot(mtcars) |> mark_density(x = mpg, fill = factor(cyl), trim = TRUE)
  )[[1]]
  sel <- as.character(t$values$fill) == "6"
  expect_equal(range(t$values$x[sel]), range(mtcars$mpg[mtcars$cyl == 6]))
})

test_that("mark_density() computes count and scaled, as ggplot2's", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(v = c(mtcars$mpg, 40), g = c(mtcars$am, 1))
  ours <- function(y) {
    resolve1(vplot(d) |> mark_density(x = v, fill = factor(g), y = !!y))$values
  }
  theirs <- ggplot2::layer_data(
    ggplot2::ggplot(d, ggplot2::aes(v, fill = factor(g))) +
      ggplot2::geom_density()
  )
  for (v in c("count", "scaled")) {
    expect_equal(
      as.numeric(ours(rlang::expr(after_stat(!!rlang::sym(v))))$y),
      theirs[[v]],
      tolerance = 1e-6
    )
  }
})

test_that("mark_density() computes ndensity, wdensity and n, as ggplot2's", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(
    v = c(mtcars$mpg, 40),
    g = c(mtcars$am, 1),
    w = c(mtcars$wt, 2)
  )
  vars <- c("density", "count", "scaled", "ndensity", "wdensity", "n")
  for (weighted in c(FALSE, TRUE)) {
    ours <- function(y) {
      p <- if (weighted) {
        vplot(d) |> mark_density(x = v, fill = factor(g), weight = w, y = !!y)
      } else {
        vplot(d) |> mark_density(x = v, fill = factor(g), y = !!y)
      }
      resolve1(p)$values
    }
    m <- if (weighted) {
      ggplot2::aes(v, fill = factor(g), weight = w)
    } else {
      ggplot2::aes(v, fill = factor(g))
    }
    theirs <- ggplot2::layer_data(
      ggplot2::ggplot(d, m) + ggplot2::geom_density()
    )
    for (v in vars) {
      expect_equal(
        as.numeric(ours(rlang::expr(after_stat(!!rlang::sym(v))))$y),
        as.numeric(theirs[[v]]),
        tolerance = 1e-6,
        info = paste(v, if (weighted) "weighted")
      )
    }
  }
})

test_that("mark_hull(expand =) grows every hull by the same margin", {
  # a long thin hull and a small square, in a layer spanning 0..10 each way
  d <- data.frame(
    x = c(0, 10, 10, 0, 4, 5, 5, 4),
    y = c(0, 0, 0.2, 0.2, 9, 9, 10, 10),
    g = rep(c("thin", "square"), each = 4)
  )
  r <- vellumplot:::.resolve_layers(
    vplot(d) |> mark_hull(x = x, y = y, color = g, expand = 0.1)
  )[[1]]
  for (lev in c("thin", "square")) {
    sel <- as.character(r$values$color) == lev
    src <- d[d$g == lev, ]
    # 10% of the 10-unit span on each side
    expect_equal(min(r$values$x[sel]), min(src$x) - 1, tolerance = 1e-6)
    expect_equal(max(r$values$x[sel]), max(src$x) + 1, tolerance = 1e-6)
    expect_equal(min(r$values$y[sel]), min(src$y) - 1, tolerance = 1e-6)
    expect_equal(max(r$values$y[sel]), max(src$y) + 1, tolerance = 1e-6)
  }
  # every outline point is the margin away from the tight hull
  sel <- as.character(r$values$color) == "square"
  cx <- pmin(pmax(r$values$x[sel], 4), 5)
  cy <- pmin(pmax(r$values$y[sel], 9), 10)
  dist <- sqrt((r$values$x[sel] - cx)^2 + (r$values$y[sel] - cy)^2)
  expect_equal(dist, rep(1, length(dist)), tolerance = 1e-6)
})

# Rows dropped by stats and discrete limits, empty log axes, and weights.

# Path marks and discrete limits ---------------------------------------------

test_that("path marks drop rows outside discrete limits and count them", {
  d <- data.frame(g = c("a", "b", "c", "a"), v = c(1, 2, 10, 3))
  for (m in c("mark_line", "mark_area", "mark_step", "mark_path")) {
    f <- get(m)
    p <- vplot(d) |>
      f(x = g, y = v, group = 1) |>
      scale_x_discrete(limits = c("a", "b"))
    w <- collect_warnings(b <- vellumplot:::.build_panels(p))
    expect_length(w, 1L)
    expect_match(
      w,
      "Removed 1 row containing missing values or values outside the scale range"
    )
    # the row outside the limits trains no y range
    expect_lt(max(b$scales$y$domain), 10)
    rep <- spec_diagnose(p)$report
    expect_identical(rep$limits, 1L)
  }
})

test_that("a path breaks at a row outside discrete limits", {
  d <- data.frame(t = c("a", "b", "c", "d"), v = c(1, 2, 10, 3))
  p <- vplot(d) |>
    mark_path(x = t, y = v) |>
    scale_x_discrete(limits = c("a", "b", "d"))
  b <- suppressWarnings(vellumplot:::.build_panels(p))
  L <- b$panels[[1]]$resolved[[1]]
  expect_true(is.na(L$values$y[3]))
  expect_identical(L$values$y[-3], c(1, 2, 3))
})

# Numeric columns on an explicit discrete axis -------------------------------

test_that("a numeric column on an explicit discrete axis is discrete", {
  p <- vplot(mtcars) |>
    mark_point(x = cyl, y = mpg) |>
    scale_x_discrete(limits = c("4", "6"))
  w <- collect_warnings(b <- vellumplot:::.build_panels(p))
  expect_identical(b$scales$x$type, "discrete")
  expect_identical(b$scales$x$labels, c("4", "6"))
  expect_match(w, "Removed 14 rows", fixed = TRUE)
  expect_identical(spec_diagnose(p)$report$limits, 14L)

  p <- vplot(data.frame(x = c(10, 2, 1), y = 1:3)) |>
    mark_point(x = x, y = y) |>
    scale_x_discrete()
  b <- vellumplot:::.build_panels(p)
  expect_identical(b$scales$x$type, "discrete")
  # numeric order, not text order
  expect_identical(b$scales$x$labels, c("1", "2", "10"))
})

test_that("a missing number on a discrete axis gets the NA band", {
  p <- vplot(data.frame(x = c(1, NA, 2), y = 1:3)) |>
    mark_point(x = x, y = y) |>
    scale_x_discrete()
  w <- collect_warnings(b <- vellumplot:::.build_panels(p))
  expect_length(w, 0L)
  expect_identical(b$scales$x$labels, c("1", "2", "NA"))
})

test_that("a stat that reads x as numbers keeps it numeric", {
  p <- vplot(mtcars) |>
    mark_histogram(x = mpg, bins = 5) |>
    scale_x_discrete()
  b <- vellumplot:::.build_panels(p)
  expect_equal(sum(b$panels[[1]]$resolved[[1]]$values$y), 32)
})

# Empty or zero-width log ranges ---------------------------------------------

test_that("an empty or zero-width log range draws an empty panel", {
  p <- vplot(data.frame(x = rep(0, 10))) |>
    mark_histogram(x = x) |>
    scale_x_log10()
  b <- suppressWarnings(vellumplot:::.build_panels(p))
  expect_true(all(is.finite(b$scales$x$domain)))
  expect_equal(b$scales$x$data_range, 10^c(-0.5, 0.5))
  expect_no_error(suppressWarnings(vellum::as_vellum_scene(p)))

  p <- vplot(data.frame(x = 0.2, y = 1)) |>
    mark_point(x = x, y = y) |>
    scale_x_log10()
  b <- vellumplot:::.build_panels(p)
  expect_equal(log10(b$scales$x$data_range), log10(0.2) + c(-0.5, 0.5))

  p <- vplot(data.frame(x = c(-1, -2), y = 1)) |>
    mark_point(x = x, y = y) |>
    scale_x_sqrt()
  b <- suppressWarnings(vellumplot:::.build_panels(p))
  expect_equal(b$scales$x$data_range, c(0, 1))
})

test_that("a zero-width linear range keeps its one-unit window", {
  p <- vplot(data.frame(x = c(3, 3), y = 1)) |> mark_point(x = x, y = y)
  b <- vellumplot:::.build_panels(p)
  expect_equal(b$scales$x$data_range, c(2.5, 3.5))
})

# Non-finite stat rows -------------------------------------------------------

test_that("stat non-finite rows warn once per layer across panels", {
  d <- data.frame(x = c(NA, 1:9, NA, 2:10), f = rep(c("a", "b"), c(10, 10)))
  d$x[c(3, 13)] <- 0
  p <- vplot(d) |>
    mark_histogram(x = x, bins = 5) |>
    facet_wrap(~f) |>
    scale_x_log10()
  w <- collect_warnings(vellum::as_vellum_scene(p))
  expect_identical(
    w,
    "Removed 4 rows containing missing or non-finite values, or values outside the scale range (layer 1, `mark_histogram()`)."
  )
  p <- vplot(d) |> mark_density(x = x) |> facet_wrap(~f)
  w <- collect_warnings(vellum::as_vellum_scene(p))
  expect_identical(
    w,
    "Removed 2 rows containing non-finite values (layer 1, `mark_density()`)."
  )
})

test_that("the merged warning carries both classes and its counts", {
  p <- vplot(data.frame(x = c(0, 1, 2, NA))) |>
    mark_density(x = x) |>
    scale_x_log10()
  cnd <- NULL
  withCallingHandlers(
    vellum::as_vellum_scene(p),
    vellumplot_nonfinite_rows = function(c) {
      cnd <<- c
      invokeRestart("muffleWarning")
    }
  )
  expect_s3_class(cnd, "vellumplot_missing_rows")
  # the density reads log10(x), so the 0 is a non-finite input as the NA is
  expect_identical(cnd$n_nonfinite, 2L)
  expect_identical(cnd$n_rows, 2L)
})

test_that("a stat run outside the compile still warns itself", {
  L <- vellumplot:::.resolve_layer(
    vplot(data.frame(x = c(1, 2, Inf))) |>
      mark_density(x = x) |>
      (\(p) p@layers[[1]])(),
    data.frame(x = c(1, 2, Inf)),
    NULL
  )
  expect_warning(
    vellumplot:::.apply_stat(L),
    class = "vellumplot_nonfinite_rows"
  )
})

# Explicit histogram breaks --------------------------------------------------

test_that("rows outside explicit histogram breaks warn and are diagnosed", {
  set.seed(1)
  d <- data.frame(x = c(0.5, 0.7, exp(runif(198, 0.1, 6.5))))
  p <- vplot(d) |> mark_histogram(x = x, breaks = c(1, 10, 100, 1000))
  w <- collect_warnings(b <- vellumplot:::.build_panels(p))
  expect_identical(
    w,
    "Removed 2 rows containing values outside the bin breaks (layer 1, `mark_histogram()`)."
  )
  expect_equal(sum(b$panels[[1]]$resolved[[1]]$values$y), 198)
  rep <- spec_diagnose(p)$report
  expect_identical(rep$stat, 2L)
  expect_identical(rep$dropped, 2L)
  # on a log axis too
  w <- collect_warnings(vellumplot:::.build_panels(p |> scale_x_log10()))
  expect_match(w, "Removed 2 rows containing values outside the bin breaks")
})

# Weighted bin, count and density --------------------------------------------

test_that("weight is respected by bin, count and density", {
  d <- data.frame(x = c(1, 2, 2, 3, 3, 3), w = c(10, 1, 1, 1, 1, 1))
  yv <- function(p) {
    vellumplot:::.build_panels(p)$panels[[1]]$resolved[[1]]$values$y
  }
  expect_equal(
    yv(vplot(d) |> mark_histogram(x = x, weight = w, bins = 3)),
    c(10, 2, 3)
  )
  expect_equal(
    yv(vplot(d) |> mark_freqpoly(x = x, weight = w, bins = 3)),
    c(0, 10, 2, 3, 0)
  )
  expect_equal(yv(vplot(d) |> mark_bar(x = x, weight = w)), c(10, 2, 3))
  # grouped counts
  d$g <- c("a", "a", "b", "b", "a", "b")
  b <- vellumplot:::.build_panels(
    vplot(d) |> mark_bar(x = x, weight = w, fill = g, position = "dodge")
  )
  L <- b$panels[[1]]$resolved[[1]]
  expect_equal(sum(L$values$y), sum(d$w))
  # density: weights normalised per group, as ggplot2
  dens <- yv(vplot(d) |> mark_density(x = x, weight = w))
  ref <- stats::density(
    d$x,
    weights = d$w / sum(d$w),
    bw = stats::bw.nrd0(d$x),
    from = 1,
    to = 3
  )
  expect_equal(dens, ref$y)
})

test_that("a missing weight counts as 0 and weight stays out of scales", {
  d <- data.frame(x = c(1, 1, 2), w = c(2, NA, 5), g = c("a", "b", "a"))
  b <- vellumplot:::.build_panels(vplot(d) |> mark_bar(x = x, weight = w))
  L <- b$panels[[1]]$resolved[[1]]
  expect_equal(L$values$y, c(2, 5))
  expect_null(L$values$weight)
  expect_false("weight" %in% names(b$scales))
  expect_error(
    vellumplot:::.build_panels(vplot(d) |> mark_histogram(x = x, weight = g)),
    "must be numeric"
  )
})

# Discrete axes, weights, merged warnings, empty log axes ---------------------

test_that("one layer that needs numbers keeps the shared axis continuous", {
  p <- vplot(mtcars) |>
    mark_point(x = cyl, y = mpg) |>
    mark_smooth(x = cyl, y = mpg, method = "lm", formula = y ~ x) |>
    scale_x_discrete()
  b <- vellumplot:::.build_panels(p)
  expect_identical(b$scales$x$type, "continuous")
  expect_true(is.numeric(b$panels[[1]]$resolved[[1]]$values$x))

  p <- vplot(mtcars) |>
    mark_histogram(x = cyl) |>
    mark_point(x = cyl, y = 1) |>
    scale_x_discrete()
  b <- vellumplot:::.build_panels(p)
  expect_identical(b$scales$x$type, "continuous")

  # a polygon draws its own geometry from the numbers
  d <- data.frame(x = c(1, 2, 3), y = c(1, 3, 1))
  for (p in list(
    vplot(d) |> mark_polygon(x = x, y = y) |> scale_x_discrete(),
    vplot(d) |>
      mark_point(x = x, y = y) |>
      mark_polygon(x = x, y = y) |>
      scale_x_discrete()
  )) {
    expect_identical(vellumplot:::.build_panels(p)$scales$x$type, "continuous")
  }

  # every layer can take categories: discrete
  p <- vplot(mtcars) |>
    mark_point(x = cyl, y = mpg) |>
    mark_line(x = cyl, y = mpg) |>
    scale_x_discrete()
  expect_identical(vellumplot:::.build_panels(p)$scales$x$type, "discrete")
})

test_that("numeric discrete limits name levels as text", {
  p <- vplot(mtcars) |>
    mark_point(x = cyl, y = mpg) |>
    scale_x_discrete(limits = c(4, 6))
  w <- collect_warnings(b <- vellumplot:::.build_panels(p))
  expect_identical(b$scales$x$labels, c("4", "6"))
  expect_match(w, "Removed 14 rows", fixed = TRUE)
  expect_identical(spec_diagnose(p)$report$limits, 14L)
  # a factor column too
  p <- vplot(transform(mtcars, f = factor(cyl))) |>
    mark_point(x = f, y = mpg) |>
    scale_x_discrete(limits = c(4, 6))
  w <- collect_warnings(b <- vellumplot:::.build_panels(p))
  expect_identical(b$scales$x$labels, c("4", "6"))
  expect_match(w, "Removed 14 rows", fixed = TRUE)
})

test_that("a labelling function gets numeric levels as numbers", {
  d <- data.frame(x = c(0.1, 0.25, NA), y = 1:3)
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    scale_x_discrete(labels = scales::label_percent())
  b <- vellumplot:::.build_panels(p)
  expect_identical(b$scales$x$labels, c("10%", "25%", "NA"))
  # text levels still reach it as text
  p <- vplot(data.frame(x = c("a", "b"), y = 1:2)) |>
    mark_point(x = x, y = y) |>
    scale_x_discrete(labels = toupper)
  expect_identical(vellumplot:::.build_panels(p)$scales$x$labels, c("A", "B"))
})

test_that("weights are validated", {
  d <- data.frame(
    x = c(1, 2, 3, 4),
    w = c(1, Inf, 1, 1),
    g = c("a", "a", "b", "b")
  )
  expect_error(
    vellumplot:::.build_panels(vplot(d) |> mark_histogram(x = x, weight = w)),
    "`mark_histogram\\(\\)`: weight must be finite"
  )
  d$w <- c(1, NaN, 1, 1)
  expect_error(
    vellumplot:::.build_panels(vplot(d) |> mark_bar(x = g, weight = w)),
    "must be finite"
  )
  d$w <- c(1, -1, 1, 1)
  w <- collect_warnings(
    b <- vellumplot:::.build_panels(vplot(d) |> mark_density(x = x, weight = w))
  )
  expect_match(w, "needs non-negative weight", all = FALSE)
  expect_length(b$panels[[1]]$resolved[[1]]$values$y, 0L)
  d$w <- c(0, 0, 1, 1)
  w <- collect_warnings(vellumplot:::.build_panels(
    vplot(d) |> mark_density(x = x, weight = w, fill = g)
  ))
  expect_match(w, "Skipping a: its weights sum to 0", all = FALSE)
  d$w <- 0
  w <- collect_warnings(vellumplot:::.build_panels(
    vplot(d) |> mark_density(x = x, weight = w)
  ))
  expect_match(w, "the weights sum to 0", all = FALSE)
})

test_that("a weighted count works with after_stat()", {
  d <- data.frame(w = c(5, 1, 2), g = c("a", "b", "c"))
  b <- vellumplot:::.build_panels(
    vplot(d) |> mark_bar(x = g, weight = w, y = after_stat(prop))
  )
  expect_equal(b$panels[[1]]$resolved[[1]]$values$y, c(5, 1, 2) / 8)
})

test_that("the merged warning reads naturally for every mix of reasons", {
  msg <- function(...) {
    tryCatch(
      vellumplot:::.warn_removed_rows(..., i = 1L, mark = "histogram"),
      warning = conditionMessage
    )
  }
  # missing values are named with the censored ones, as ggplot2 names them
  expect_match(
    msg(2L, 0L),
    "containing missing values or values outside the scale range (",
    fixed = TRUE
  )
  expect_match(
    msg(2L, 1L),
    "containing missing values or values outside the scale range (",
    fixed = TRUE
  )
  expect_match(
    msg(3L, 1L, n_nonfinite = 1L),
    "containing missing or non-finite values, or values outside the scale range (",
    fixed = TRUE
  )
  expect_match(
    msg(2L, 0L, n_nonfinite = 1L, n_breaks = 1L),
    "containing non-finite values or values outside the bin breaks (",
    fixed = TRUE
  )
  expect_match(
    msg(2L, 1L, n_breaks = 1L),
    "containing missing values, or values outside the scale range or the bin breaks (",
    fixed = TRUE
  )
})

test_that("an animation sums the merged counts per layer", {
  d <- data.frame(
    x = c(0, 0, NA, Inf, 1:16),
    t = rep(1:4, 5)
  )
  p <- vplot(d) |>
    mark_histogram(x = x, breaks = c(2, 5, 10)) |>
    transition_states(t)
  w <- character()
  cls <- list()
  withCallingHandlers(
    animate(p, nframes = 4),
    warning = function(c) {
      w <<- c(w, conditionMessage(c))
      cls[[length(cls) + 1L]] <<- c
      invokeRestart("muffleWarning")
    }
  )
  rr <- Filter(function(c) inherits(c, "vellumplot_missing_rows"), cls)
  expect_length(rr, 1L)
  expect_identical(rr[[1]]$n_nonfinite, 1L)
  expect_identical(rr[[1]]$n_rows, 11L)
  expect_identical(rr[[1]]$n_breaks, 9L)
  expect_match(
    conditionMessage(rr[[1]]),
    "missing or non-finite values, or values outside the scale range or the bin breaks",
    fixed = TRUE
  )
  tl <- vellumplot:::.removed_rows_tally()
  tl$collect(vellumplot:::.warn_removed_rows(
    5L,
    1L,
    1L,
    "histogram",
    n_nonfinite = 2L,
    n_breaks = 1L
  ))
  tot <- tl$totals(function(i) sum)[["1"]]
  expect_identical(tot$nonfinite, 2L)
  expect_identical(tot$breaks, 1L)
})

test_that("an empty log axis works with free-scale facets", {
  f <- data.frame(x = c(0, 0, 10, 100, 1000), g = c("a", "a", "b", "b", "b"))
  p <- vplot(f) |>
    mark_histogram(x = x) |>
    scale_x_log10() |>
    facet_wrap(~g, scales = "free_x")
  b <- suppressWarnings(vellumplot:::.build_panels(p))
  doms <- lapply(b$panels, function(P) P$x_sc$domain)
  expect_true(all(is.finite(unlist(doms))))
  expect_no_error(suppressWarnings(vellum::as_vellum_scene(p)))
  # a single value on a log axis spans one decade around it
  p <- vplot(data.frame(x = 100, y = 1)) |>
    mark_point(x = x, y = y) |>
    scale_x_log10()
  expect_equal(
    vellumplot:::.build_panels(p)$scales$x$data_range,
    10^c(1.5, 2.5)
  )
})

test_that("the placeholder fallback returns data units", {
  tr <- list(
    transform = function(x) exp(x),
    inverse = function(x) log(x)
  )
  # exp(800) overflows: the window on the positive side of 0 round-trips
  r <- vellumplot:::.placeholder_range(c(800, 800), tr)
  expect_equal(r, log(c(0.5, 1.5)))
  # with no window that round-trips, the plain one in data units
  tr <- list(transform = function(x) x * NaN, inverse = function(x) x)
  r <- vellumplot:::.placeholder_range(c(800, 800), tr)
  expect_equal(r, c(-0.5, 0.5))
})

# mark_line(window=): rolling / cumulative / offset transforms.

test_that("no window leaves the line as an identity stat", {
  L <- (vplot(mtcars) |> mark_line(x = wt, y = mpg))@layers[[1]]
  expect_identical(L@stat, "identity")
})

test_that("a window op sets the window stat", {
  L <- (vplot(mtcars) |> mark_line(x = wt, y = mpg, window = "mean"))@layers[[
    1
  ]]
  expect_identical(L@stat, "window")
  expect_identical(L@stat_params$op, "mean")
  expect_identical(L@stat_params$align, "right")
})

test_that("a trailing mean smooths the series and keeps every x (partial edges)", {
  d <- data.frame(x = 1:30, y = c(1:15, 15:1) + rep(c(-1, 1), 15))
  raw <- d$y
  r <- resolve1(
    vplot(d) |> mark_line(x = x, y = y, window = list(op = "mean", k = 5))
  )
  expect_equal(r$n, 30) # partial = TRUE fills the edges, so no rows dropped
  expect_equal(r$values$x, d$x)
  # the moving average is smoother: smaller successive differences
  expect_lt(stats::sd(diff(r$values$y)), stats::sd(diff(raw)))
})

test_that("a non-partial window drops the incomplete leading edge", {
  d <- data.frame(x = 1:10, y = 1:10)
  r <- resolve1(
    vplot(d) |>
      mark_line(
        x = x,
        y = y,
        window = list(op = "mean", k = 4, partial = FALSE)
      )
  )
  # first 3 rows have < k points and are dropped
  expect_equal(r$n, 7)
  expect_equal(min(r$values$x), 4)
})

test_that("cumsum accumulates and preserves length", {
  d <- data.frame(x = 1:5, y = c(1, 2, 3, 4, 5))
  r <- resolve1(vplot(d) |> mark_line(x = x, y = y, window = "cumsum"))
  expect_equal(r$values$y, cumsum(d$y))
})

test_that("lag shifts by k and drops the undefined head", {
  d <- data.frame(x = 1:5, y = c(10, 20, 30, 40, 50))
  r <- resolve1(
    vplot(d) |> mark_line(x = x, y = y, window = list(op = "lag", k = 1))
  )
  # y[i] becomes previous y; the first (NA) row is dropped
  expect_equal(r$n, 4)
  expect_equal(r$values$y, c(10, 20, 30, 40))
  expect_equal(r$values$x, c(2, 3, 4, 5))
})

test_that("the window runs per group, ordered by x", {
  d <- data.frame(
    x = c(3, 1, 2, 3, 1, 2),
    y = c(30, 10, 20, 300, 100, 200),
    g = rep(c("a", "b"), each = 3)
  )
  r <- resolve1(
    vplot(d) |>
      mark_line(x = x, y = y, color = g, window = "cumsum")
  )
  # within group a (ordered x = 1,2,3): cumsum(10,20,30) = 10,30,60
  a <- r$values$y[as.character(r$values$color) == "a"]
  expect_equal(sort(a), c(10, 30, 60))
})

test_that("an unknown window op errors clearly", {
  expect_error(
    vplot(mtcars) |> mark_line(x = wt, y = mpg, window = "bogus"),
    "op"
  )
  expect_error(
    vplot(mtcars) |>
      mark_line(x = wt, y = mpg, window = list(op = "mean", align = "x")),
    "align"
  )
})

test_that("a windowed line renders", {
  d <- data.frame(x = 1:50, y = sin(1:50 / 5))
  expect_renders(
    vplot(d) |> mark_line(x = x, y = y, window = list(op = "mean", k = 5))
  )
})

# Group summary regions: mark_ellipse() and mark_hull().

test_that("mark_ellipse records an ellipse stat with its params", {
  p <- vplot(mtcars) |>
    mark_ellipse(x = wt, y = mpg, type = "norm", level = 0.9)
  L <- p@layers[[1]]
  expect_identical(L@mark, "ellipse")
  expect_identical(L@stat, "ellipse")
  expect_identical(L@stat_params$type, "norm")
  expect_equal(L@stat_params$level, 0.9)
})

test_that("an ellipse is a closed dense polygon, one piece per group", {
  p <- vplot(iris) |>
    mark_ellipse(x = Sepal.Length, y = Sepal.Width, color = Species)
  r <- vellumplot:::.resolve_layers(p)[[1]]
  # 51 segments + 1 closing vertex, per group
  expect_equal(r$n, 52 * 3)
  expect_equal(length(unique(r$values$.piece)), 3)
  expect_setequal(as.character(unique(r$values$color)), levels(iris$Species))
})

test_that("the ellipse extends the position domain beyond the raw points", {
  p <- vplot(mtcars) |> mark_ellipse(x = wt, y = mpg)
  sc <- vellumplot:::.build_panels(p)$scales
  r <- vellumplot:::.resolve_layers(p)[[1]]
  # the trained domain covers the whole ellipse boundary (which is what is
  # drawn), and the boundary bulges past the raw data on its lower side
  expect_lte(sc$x$domain[1], min(r$values$x))
  expect_gte(sc$x$domain[2], max(r$values$x))
  expect_lt(min(r$values$x), min(mtcars$wt))
})

test_that("ellipse types t / norm / euclid all fit", {
  for (ty in c("t", "norm", "euclid")) {
    r <- vellumplot:::.resolve_layers(
      vplot(mtcars) |> mark_ellipse(x = wt, y = mpg, type = ty)
    )[[1]]
    expect_equal(r$n, 52)
    expect_true(all(is.finite(r$values$x) & is.finite(r$values$y)))
  }
})

test_that("an unknown ellipse type errors", {
  expect_error(
    vellumplot:::.resolve_layers(
      vplot(mtcars) |> mark_ellipse(x = wt, y = mpg, type = "bogus")
    ),
    "type"
  )
})

test_that("a convex hull's vertices are a subset of the input points", {
  p <- vplot(mtcars) |> mark_hull(x = wt, y = mpg)
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_true(all(r$values$x %in% mtcars$wt))
  expect_true(all(r$values$y %in% mtcars$mpg))
  # every hull point sits on the boundary of the data range
  expect_equal(max(r$values$x), max(mtcars$wt))
  expect_equal(min(r$values$x), min(mtcars$wt))
})

test_that("a grouped hull yields one piece per group", {
  p <- vplot(iris) |>
    mark_hull(x = Sepal.Length, y = Sepal.Width, color = Species)
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_equal(length(unique(r$values$.piece)), 3)
})

test_that("regions need at least 3 points: too few drops the layer", {
  p <- vplot(data.frame(x = 1:2, y = 1:2)) |> mark_hull(x = x, y = y)
  expect_warning(vellumplot:::.resolve_layers(p), "3 points")
  r <- suppressWarnings(vellumplot:::.resolve_layers(p))[[1]]
  expect_identical(r$n, 0L)
})

test_that("mark_ellipse / mark_hull need x and y", {
  expect_error(
    vellumplot:::.resolve_layers(vplot(mtcars) |> mark_ellipse(x = wt)),
    "both"
  )
})

test_that("regions render", {
  expect_renders(
    vplot(iris) |>
      mark_point(x = Sepal.Length, y = Sepal.Width, color = Species) |>
      mark_ellipse(x = Sepal.Length, y = Sepal.Width, color = Species) |>
      mark_hull(x = Sepal.Length, y = Sepal.Width, fill = Species)
  )
})

# mark_bar() + discrete position scale, size scale + size legend,
# and stacked legends.

test_that("a bar with no y counts rows per category", {
  d <- data.frame(g = factor(c("a", "a", "a", "b", "c", "c")))
  p <- vplot(d) |> mark_bar(x = g)
  r <- vellumplot:::.resolve_layers(p)[[1]]
  # count keeps x as a factor so a custom level order survives downstream
  expect_equal(as.character(r$values$x), c("a", "b", "c"))
  expect_equal(r$values$y, c(3, 1, 2))
  sc <- vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p))
  expect_identical(sc$y$name, "count")
})

test_that("a bar with no y counts per unique x value (stat = count)", {
  p <- vplot(data.frame(x = c(1, 1, 2, 3))) |> mark_bar(x = x)
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_setequal(as.numeric(r$values$x), c(1, 2, 3))
  expect_equal(r$values$y[match("1", as.character(r$values$x))], 2)
})

# The stat-based marks: mark_density_2d() / mark_density_2d_filled(),
# mark_quantile(), and horizontal error bars (orientation on mark_errorbar()).

test_that("mark_quantile() matches ggplot2's geom_quantile()", {
  skip_if_not_installed("quantreg")
  p <- vplot(mtcars) |>
    mark_quantile(x = disp, y = mpg, quantiles = c(0.1, 0.9))
  v <- vellumplot:::.resolve_layers(p)[[1]]$values
  # ggplot2::layer_data(ggplot(mtcars, aes(disp, mpg)) +
  #   geom_quantile(quantiles = c(0.1, 0.9)))$y[c(1, 100, 101, 200)]
  expect_equal(
    v$y[c(1, 100, 101, 200)],
    c(22.00712, 9.49122, 32.77014, 13.24532),
    tolerance = 1e-6
  )
  expect_equal(range(v$x), range(mtcars$disp))
  expect_length(provenance_of(p, "line"), 2L)
  # one line per (group, quantile)
  g <- vplot(mtcars) |> mark_quantile(x = disp, y = mpg, color = factor(am))
  expect_length(provenance_of(g, "line"), 6L)
  # after_stat(quantile) maps
  q <- vplot(mtcars) |>
    mark_quantile(x = disp, y = mpg, linetype = after_stat(factor(quantile)))
  expect_no_error(vellum::as_vellum_scene(q))
  expect_error(mark_quantile(vplot(mtcars), quantiles = 1.5), "quantiles")
  expect_error(mark_quantile(vplot(mtcars), formula = "y ~ x"), "formula")
})

# --- a stat realigns both colour and fill ----------------------------------

test_that(".merge_stat realigns both colour and fill to the aggregated groups", {
  L <- list(
    after = list(),
    types = list(),
    values = list(
      x = 1:3,
      color = c("a", "a", "b"),
      fill = c("a", "a", "b")
    )
  )
  sdf <- data.frame(x = c("a", "b"), y = c(1.5, 3), group = c("a", "b"))
  out <- vellumplot:::.merge_stat(L, sdf)
  expect_equal(out$values$color, sdf$group)
  expect_equal(out$values$fill, sdf$group)
})

# --- aggregate drops NA-summary categories with a warning, consistently ------

test_that("mark_bar(stat) drops NA-summary categories with a warning", {
  d <- data.frame(cat = c("a", "a", "b", "b", "c"), y = c(1, 2, 3, NA, 5))
  L <- list(
    values = list(x = d$cat, y = d$y),
    stat_params = list(fun = "mean"),
    n = nrow(d)
  )
  expect_warning(
    out <- vellumplot:::.stat_aggregate(L),
    "missing summary value"
  )
  # "b" (mean of 3, NA -> NA) dropped; "a" and "c" kept.
  expect_equal(as.character(out$x), c("a", "c"))
})

test_that("grouped and ungrouped aggregate treat NA identically", {
  d <- data.frame(
    cat = c("a", "a", "b", "b"),
    y = c(1, 2, 3, NA),
    g = c("x", "x", "x", "x")
  )
  ung <- list(
    values = list(x = d$cat, y = d$y),
    stat_params = list(fun = "mean"),
    n = nrow(d)
  )
  grp <- list(
    values = list(x = d$cat, y = d$y, color = d$g),
    stat_params = list(fun = "mean"),
    n = nrow(d)
  )
  suppressWarnings({
    u <- vellumplot:::.stat_aggregate(ung)
    g <- vellumplot:::.stat_aggregate(grp)
  })
  # both feed `fun` the NA -> both drop "b"; the surviving x categories match.
  expect_equal(as.character(u$x), as.character(g$x))
  expect_equal(as.character(u$x), "a")
})

test_that("mark_summary() leaves out an unused factor level without a warning", {
  d <- data.frame(
    g = factor(c("a", "a", "b", "b"), levels = c("a", "b", "c")),
    y = c(1, 3, 2, 6),
    f = c("p", "p", "p", "q")
  )
  p <- vplot(d) |> mark_summary(x = g, y = y)
  expect_no_warning(plot_svg(p))
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_equal(as.character(r$values$x), c("a", "b"))
  expect_equal(r$values$y, c(2, 4))
  # nor a level a facet panel does not hold
  expect_no_warning(plot_svg(p |> facet_wrap(~f)))
})

test_that("mark_summary() keeps a numeric, date or time x on a continuous axis", {
  p <- vplot(mtcars) |>
    mark_summary(x = cyl, y = mpg, fun.data = "mean_se") |>
    mark_summary(x = cyl, y = mpg)
  b <- vellumplot:::.build_panels(p)
  expect_identical(b$scales$x$type, "continuous")
  expect_identical(b$panels[[1]]$resolved[[2]]$values$x, c(4, 6, 8))
  expect_identical(
    b$panels[[1]]$resolved[[1]]$values$x,
    b$panels[[1]]$resolved[[2]]$values$x
  )
  d <- data.frame(
    t = as.Date("2020-01-01") + rep(0:2, each = 3),
    y = 1:9,
    g = rep(c("a", "b", "c"), 3)
  )
  r <- vellumplot:::.resolve_layers(vplot(d) |> mark_summary(x = t, y = y))[[1]]
  expect_identical(r$values$x, unique(d$t))
  expect_equal(r$values$y, c(2, 5, 8))
  # grouped too
  r <- vellumplot:::.resolve_layers(
    vplot(d) |> mark_summary(x = t, y = y, colour = g)
  )[[1]]
  expect_s3_class(r$values$x, "Date")
})

test_that("mark_summary() passes `fun.args` to `fun`", {
  r <- vellumplot:::.resolve_layers(
    vplot(mtcars) |>
      mark_summary(x = factor(cyl), y = mpg, fun.args = list(trim = 0.2))
  )[[1]]
  expect_equal(
    r$values$y,
    as.vector(tapply(mtcars$mpg, mtcars$cyl, mean, trim = 0.2))
  )
})

# --- a grouping aesthetic shorter than the data is recycled -----------------

test_that(".group_key recycles a constant grouping to the row count", {
  L <- list(values = list(x = c(1, 2, 3), color = "red"), n = 3)
  expect_length(vellumplot:::.group_key(L), 3L)
  # an already-full-length group is untouched
  L2 <- list(values = list(x = 1:3, fill = c("a", "b", "c")), n = 3)
  expect_equal(vellumplot:::.group_key(L2), c("a", "b", "c"))
})

test_that(".merge_stat keeps an after_stat() mapping on x", {
  L <- list(
    values = list(),
    types = list(),
    after = list(x = rlang::quo(count * 2))
  )
  sdf <- data.frame(x = c(1, 2, 3), count = c(10, 20, 30))
  merged <- vellumplot:::.merge_stat(L, sdf)
  # x is the after_stat expression, not clobbered by sdf$x.
  expect_identical(merged$values$x, c(20, 40, 60))
})

# --- a rolling window needs a positive integer k ----------------------------

test_that("window stats reject a non-positive / non-integer k", {
  d <- data.frame(x = 1:6, y = c(1, 3, 2, 5, 4, 6))
  win <- function(k) {
    vellum::as_vellum_scene(
      vplot(d) |> mark_line(x = x, y = y, window = list(op = "mean", k = k))
    )
  }
  expect_error(win(0), "positive integer")
  expect_error(win(-2), "positive integer")
  expect_error(win(2.5), "positive integer")
  expect_no_error(win(3))
})

test_that("signif p-value labels use two significant digits without padding", {
  expect_identical(.signif_label(0.0123, "p"), "p = 0.012")
  expect_identical(.signif_label(0.53, "p"), "p = 0.53")
  expect_identical(.signif_label(1, "p"), "p = 1")
  expect_identical(.signif_label(4.07e-42, "p"), "p < 2.22e-16")
  expect_identical(.signif_label(3.2e-10, "p"), "p = 3.2e-10")
})

test_that("a signif p-value of 0 or below machine precision reads as a bound", {
  expect_identical(.signif_label(0, "p"), "p < 2.22e-16")
  expect_identical(.signif_label(1e-300, "p"), "p < 2.22e-16")
  expect_identical(.signif_label(0, "stars"), "****")
})

test_that("a signif p-value never rounds onto or across a star threshold", {
  # each case: p, its label, its stars
  cases <- list(
    list(0.0499999, "p = 0.0499999", "*"),
    list(0.04996, "p = 0.04996", "*"),
    list(0.0495, "p = 0.0495", "*"),
    list(0.05, "p = 0.05", "ns"),
    list(0.0500001, "p = 0.05", "ns"),
    list(0.0099999, "p = 0.0099999", "**"),
    list(0.01, "p = 0.01", "*"),
    list(0.000999999, "p = 0.000999999", "***"),
    list(0.001, "p = 0.001", "**"),
    list(9.99999e-05, "p = 9.99999e-05", "****"),
    list(1e-04, "p = 0.0001", "***"),
    list(0.0499999999999999, "p = 0.0499999999999999", "*")
  )
  for (k in cases) {
    expect_identical(.signif_label(k[[1]], "p"), k[[2]], info = k[[1]])
    expect_identical(.signif_label(k[[1]], "stars"), k[[3]], info = k[[1]])
  }
  # the value shown is on the same side of every threshold as p
  thr <- c(1e-4, 1e-3, 1e-2, 0.05)
  for (t0 in thr) {
    for (p in t0 * (1 + c(-1e-9, -1e-6, -1e-3, 0, 1e-6, 1e-3))) {
      shown <- as.numeric(sub("p = ", "", .signif_label(p, "p")))
      expect_identical(shown < thr, p < thr, info = p)
    }
  }
})
