test_that("every stat record names functions that exist", {
  ns <- asNamespace("vellumplot")
  for (spec in .stat_registry()) {
    expect_true(is.function(spec$compute), label = spec$id)
    if (!is.null(spec$fn)) {
      expect_true(exists(spec$fn, envir = ns), label = spec$fn)
    }
  }
  expect_identical(
    names(.stat_registry()),
    unname(vapply(.stat_registry(), function(s) s$id, ""))
  )
})

test_that("every schema default passes its own check", {
  for (spec in .stat_registry()) {
    for (nm in names(spec$params)) {
      p <- spec$params[[nm]]
      if (!is.null(p$default) && !is.null(p$check)) {
        expect_no_error(p$check(p$default, nm, NULL))
      }
    }
  }
})

test_that("schema checks reject invalid parameter values", {
  bins <- .stat_spec("bin")$params$bins
  expect_error(bins$check(0, "bins", NULL), "whole number")
  bw <- .stat_spec("density")$params$bw
  expect_error(bw$check("nope", "bw", NULL), "bw")
  level <- .stat_spec("smooth")$params$level
  expect_error(level$check(2, "level", NULL), "between 0 and 1")
})

# The constructor formals a stat schema mirrors: their defaults must agree,
# so a spec without the parameter computes as the constructor would.
test_that("constructor defaults agree with the stat schemas", {
  mirrors <- list(
    mark_histogram = "bin",
    mark_freqpoly = "bin",
    mark_density = "density",
    mark_smooth = "smooth",
    mark_quantile = "quantile",
    mark_ellipse = "ellipse",
    mark_hull = "hull",
    mark_bin2d = "bin2d",
    mark_hex = "hexbin",
    mark_contour = "density_2d",
    mark_contour_filled = "density_2d",
    mark_signif = "signif",
    mark_outlier_label = "outlier",
    mark_qq = "qq",
    mark_qq_line = "qq_line",
    mark_violin = "density",
    mark_ridgeline = "density",
    mark_halfeye = "density"
  )
  checked <- 0L
  for (fn in names(mirrors)) {
    fmls <- formals(get(fn, envir = asNamespace("vellumplot")))
    params <- .stat_spec(mirrors[[fn]])$params
    for (nm in intersect(names(fmls), names(params))) {
      default <- params[[nm]]$default
      mark <- sub("^mark_", "", fn)
      default <- .DENSITY_MARK_DEFAULTS[[mark]][[nm]] %||% default
      formal <- fmls[[nm]]
      if (is.null(default) || is.symbol(formal) || is.null(formal)) {
        next
      }
      value <- eval(formal, baseenv())
      # a choice formal (`closed = c("right", "left")`) defaults to its first
      if (is.character(value) && length(value) > length(default)) {
        value <- value[[1]]
      }
      expect_equal(
        value,
        default,
        ignore_attr = TRUE,
        label = paste0(fn, "(", nm, ")")
      )
      checked <- checked + 1L
    }
  }
  expect_gt(checked, 15L)
})

test_that("stats compute the variables the registry lists", {
  d <- mtcars
  plots <- list(
    bin = vplot(d) |> mark_histogram(x = mpg),
    density = vplot(d) |> mark_density(x = mpg),
    count = vplot(d) |> mark_bar(x = factor(cyl), y = after_stat(count)),
    ecdf = vplot(d) |> mark_ecdf(x = mpg),
    qq = vplot(d) |> mark_qq(sample = mpg)
  )
  merge <- .merge_stat
  for (st in names(plots)) {
    computed <- .stat_spec(st)$computed
    seen <- NULL
    local_mocked_bindings(
      .merge_stat = function(L, sdf, stat = L$stat) {
        if (identical(stat, st)) {
          seen <<- union(seen, names(sdf))
        }
        merge(L, sdf, stat)
      }
    )
    plot_svg(plots[[st]])
    expect_true(all(computed %in% seen), label = st)
  }
})

test_that("a stat parameter read falls back to the schema default", {
  L <- list(stat = "smooth", stat_params = list())
  expect_identical(.stat_param(L, "span"), 0.75)
  L$stat_params$span <- 0.3
  expect_identical(.stat_param(L, "span"), 0.3)
  expect_identical(.density_param(list(stat_params = list()), "bw"), "nrd0")
  violin <- list(mark = "violin", stat_params = list())
  expect_true(.density_param(violin, "trim"))
  expect_null(.stat_spec("identity"))
})

test_that("a cartesian mark draws a stat named in its `...`", {
  d <- transform(mtcars, cyl = factor(cyl))
  p <- vplot(d) |>
    mark_density(x = mpg) |>
    mark_line(x = mpg, stat = "density")
  expect_identical(p@layers[[2]]@stat, "density")
  expect_equal(drawn_values(p, 2)[c("x", "y")], drawn_values(p, 1)[c("x", "y")])
  # the stat's parameters come from `...` and never read as aesthetics
  p <- expect_no_warning(
    vplot(d) |> mark_area(x = mpg, stat = "bin", bins = 5)
  )
  expect_identical(p@layers[[1]]@stat_params$bins, 5)
  expect_length(drawn_values(p)$y, 5L)
  p <- vplot(d) |> mark_point(x = cyl, y = mpg, stat = "summary", fun = median)
  expect_equal(
    drawn_values(p)$y,
    as.vector(tapply(d$mpg, d$cyl, median))
  )
  # a ggplot2 name, and `after_stat()` reading the borrowed stat's output
  p <- vplot(d) |>
    mark_tile(x = wt, y = mpg, stat = "bin_2d", fill = after_stat(count))
  expect_identical(p@layers[[1]]@stat, "bin2d")
  expect_equal(sum(drawn_values(p)$fill), nrow(d))
  p <- vplot(d) |>
    mark_text(x = cyl, stat = "count", label = after_stat(count))
  expect_identical(as.integer(drawn_values(p)$label), c(11L, 7L, 14L))
  p <- vplot(d) |>
    mark_label(x = mpg, stat = "bin", bins = 4, label = after_stat(count))
  expect_identical(p@layers[[1]]@stat, "bin")
  expect_identical(sum(as.integer(drawn_values(p)$label)), nrow(d))
})

test_that("the summary stat on a mark defaults to the mean and its standard error", {
  d <- transform(mtcars, cyl = factor(cyl))
  p <- vplot(d) |> mark_errorbar(x = cyl, y = mpg, stat = "summary")
  expect_identical(p@layers[[1]]@stat_params$fun.data, "mean_se")
  v <- drawn_values(p)
  m <- tapply(d$mpg, d$cyl, mean)
  se <- tapply(d$mpg, d$cyl, function(v) stats::sd(v) / sqrt(length(v)))
  expect_equal(v$ymin, as.vector(m - se))
  expect_equal(v$ymax, as.vector(m + se))
})

test_that("a stat on a mark given only y computes along y", {
  p <- vplot(mtcars) |> mark_line(y = mpg, stat = "density")
  v <- drawn_values(p)
  expect_equal(range(v$y), range(mtcars$mpg))
  expect_true(all(v$x >= 0))
})

test_that("a stat a mark cannot draw is an error naming what is missing", {
  d <- transform(mtcars, cyl = factor(cyl))
  expect_error(
    vplot(d) |> mark_errorbar(x = cyl, y = mpg, stat = "aggregate"),
    "needs ymin and ymax",
    class = "vellumplot_stat_mark"
  )
  expect_error(
    vplot(d) |> mark_point(x = cyl, y = mpg, stat = "boxplot"),
    "draws only through `mark_boxplot()`",
    fixed = TRUE,
    class = "vellumplot_stat_mark"
  )
  expect_error(
    vplot(d) |> mark_point(x = cyl, y = mpg, stat = "ydensity"),
    class = "vellumplot_stat_mark"
  )
  expect_error(
    vplot(d) |> mark_text(x = cyl, y = mpg, label = cyl, stat = "signif"),
    class = "vellumplot_stat_mark"
  )
  expect_error(
    vplot(d) |> mark_point(x = cyl, y = mpg, stat = "nope"),
    "has no stat",
    class = "vellumplot_stat_mark"
  )
  expect_error(
    vplot(d) |> mark_histogram(x = mpg, stat = "density"),
    "computes its own stat",
    class = "vellumplot_stat_mark"
  )
  expect_error(
    vplot(d) |>
      mark_rect(xmin = wt, xmax = wt, ymin = 0, ymax = mpg, stat = "count"),
    "cannot take",
    class = "vellumplot_stat_mark"
  )
  expect_error(
    vplot(d) |> mark_text(x = mpg, stat = 1),
    "single string"
  )
})

test_that("a stat on a mark round-trips through JSON", {
  d <- transform(mtcars, cyl = factor(cyl))
  plots <- list(
    vplot(d) |> mark_line(x = mpg, stat = "density", bw = 2),
    vplot(d) |> mark_errorbar(x = cyl, y = mpg, stat = "summary"),
    vplot(d) |> mark_point(x = cyl, y = mpg, stat = "summary", fun = "median"),
    vplot(d) |> mark_text(x = cyl, stat = "count", label = after_stat(count))
  )
  for (p in plots) {
    back <- spec_from_json(spec_to_json(p), data = d)
    expect_identical(back@layers[[1]]@mark, p@layers[[1]]@mark)
    expect_identical(back@layers[[1]]@stat, p@layers[[1]]@stat)
    expect_identical(spec_to_json(back), spec_to_json(p))
    expect_identical(scene_digest(back), scene_digest(p))
  }
})

test_that("mark_ribbon() draws the range a stat computes", {
  d <- transform(mtcars, cyl = factor(cyl))
  p <- vplot(d) |> mark_ribbon(x = cyl, y = mpg, stat = "summary", group = 1)
  v <- drawn_values(p)
  m <- tapply(d$mpg, d$cyl, mean)
  se <- tapply(d$mpg, d$cyl, function(v) stats::sd(v) / sqrt(length(v)))
  expect_equal(v$ymin, as.vector(m - se))
  p <- vplot(mtcars) |>
    mark_ribbon(x = wt, y = mpg, stat = "smooth", method = "lm")
  v <- drawn_values(p)
  expect_true(all(v$ymin < v$ymax))
  expect_no_error(plot_svg(p))
  # without a stat it still needs its range
  expect_error(vplot(d) |> mark_ribbon(x = wt, y = mpg), "needs a range")
})

test_that("an after_stat() position maps no data under a borrowed count", {
  d <- transform(mtcars, cyl = factor(cyl))
  p <- expect_no_warning(
    vplot(d) |> mark_bar(x = cyl, y = after_stat(prop), stat = "count")
  )
  expect_equal(sum(drawn_values(p)$y), 1)
  p <- expect_no_warning(
    vplot(d) |> mark_point(x = cyl, y = after_stat(prop), stat = "count")
  )
  expect_identical(p@layers[[1]]@stat, "count")
  expect_equal(sum(drawn_values(p)$y), 1)
  expect_no_error(plot_svg(p))
})

test_that("a borrowed density or count stat titles the computed axis", {
  titles <- function(p) .plot_titles(p)$title
  expect_identical(
    titles(vplot(mtcars) |> mark_line(x = mpg, stat = "density"))$y,
    "density"
  )
  expect_identical(
    titles(vplot(mtcars) |> mark_point(y = mpg, stat = "density"))$x,
    "density"
  )
  expect_identical(
    titles(vplot(mtcars) |> mark_point(x = factor(cyl), stat = "count"))$y,
    "count"
  )
})

test_that("a range mark under a summary that gives no range is an error", {
  d <- transform(mtcars, cyl = factor(cyl))
  expect_error(
    vplot(d) |> mark_errorbar(x = cyl, y = mpg, stat = "summary", fun = median),
    "draws a range",
    class = "vellumplot_stat_mark"
  )
  expect_no_error(
    vplot(d) |>
      mark_errorbar(
        x = cyl,
        y = mpg,
        stat = "summary",
        fun = median,
        fun.min = min,
        fun.max = max
      )
  )
  # a point needs no range
  expect_no_error(
    vplot(d) |> mark_point(x = cyl, y = mpg, stat = "summary", fun = median)
  )
})

test_that("a stat serving one constructor, or one not a string, is refused with a hint", {
  expect_error(
    vplot(mtcars) |> mark_line(x = wt, y = mpg, stat = "window"),
    "mark_line(window = )",
    fixed = TRUE,
    class = "vellumplot_stat_mark"
  )
  expect_error(
    vplot(mtcars) |> mark_point(x = wt, y = mpg, stat = c("count", "bin")),
    "must be a single string",
    class = "vellumplot_stat_mark"
  )
})

test_that("a stat taken through `stat =` names the stat, not another constructor, in its messages", {
  d <- data.frame(g = c("a", "b", "a"), v = c(1, 2, 3))
  expect_error(
    .build_panels(vplot(d) |> mark_bar(x = g, stat = "bin")),
    "The bin stat requires a continuous x aesthetic"
  )
  expect_error(
    .build_panels(vplot(d) |> mark_line(x = v, y = v, stat = "density")),
    "The density stat must only have"
  )
  expect_warning(
    .build_panels(vplot(d[1:2, ]) |> mark_path(x = v, y = v, stat = "ellipse")),
    "The ellipse stat needs at least 3 points"
  )
  expect_warning(
    suppressMessages(
      .build_panels(vplot(d[1, ]) |> mark_line(x = v, y = v, stat = "smooth"))
    ),
    "The smooth stat needs at least 2 distinct x values"
  )
  # the stat's own constructor is still named
  expect_error(
    .build_panels(vplot(d) |> mark_histogram(x = g)),
    "`mark_histogram()` requires",
    fixed = TRUE
  )
  expect_error(
    .build_panels(vplot(d) |> mark_freqpoly(x = g)),
    "`mark_freqpoly()` requires",
    fixed = TRUE
  )
})
