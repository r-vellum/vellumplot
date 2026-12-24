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
