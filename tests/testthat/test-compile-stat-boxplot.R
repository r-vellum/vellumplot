# The box plot stat (`.stat_boxplot()`) and `after_stat()` on box plots.

test_that("a box plot layer stores the identity stat and computes its own", {
  p <- vplot(mtcars) |> mark_boxplot(x = factor(cyl), y = mpg)
  expect_identical(p@layers[[1]]@stat, "identity")
  expect_identical(.mark_stat("boxplot"), "boxplot")
  expect_null(.mark_stat("point"))
  # no layer names it, so a spec naming it is refused when it is read
  expect_false("boxplot" %in% .stat_names())
  v <- layer_values(p)
  expect_identical(v$x, factor(mtcars$cyl))
  expect_identical(v$y, mtcars$mpg)
})

test_that("the box plot stat computes ggplot2's stat_boxplot() summary", {
  p <- vplot(mtcars) |>
    mark_boxplot(
      x = factor(cyl),
      y = mpg,
      color = after_stat(middle),
      alpha = after_stat(notchlower)
    )
  v <- layer_values(p)
  first <- match(c("4", "6", "8"), as.character(mtcars$cyl))
  # ggplot2 4.0.3: layer_data(ggplot(mtcars, aes(factor(cyl), mpg)) +
  #   geom_boxplot())
  expect_equal(v$color[first], c(26, 19.7, 15.2))
  expect_equal(
    v$alpha[first],
    c(22.37945, 18.29662, 14.41880),
    tolerance = 1e-6
  )
  # every row carries its box's summary
  expect_identical(length(v$color), nrow(mtcars))
  expect_equal(
    v$color,
    c(`4` = 26, `6` = 19.7, `8` = 15.2)[as.character(mtcars$cyl)],
    ignore_attr = TRUE
  )
})

test_that("the box plot stat flags each outlier row and counts each box", {
  d <- data.frame(g = rep(c("a", "b"), each = 6), y = c(1:5, 40, 1:6))
  v <- layer_values(
    vplot(d) |>
      mark_boxplot(
        x = g,
        y = y,
        color = after_stat(outlier),
        alpha = after_stat(n)
      )
  )
  expect_identical(v$color, c(rep(FALSE, 5), TRUE, rep(FALSE, 6)))
  expect_equal(v$alpha, rep(6, 12))
  # a weighted box counts its total weight, as ggplot2's does
  skip_if_not_installed("quantreg")
  d$w <- rep(1:2, 6)
  v <- layer_values(
    vplot(d) |>
      mark_boxplot(x = g, y = y, weight = w, alpha = after_stat(n))
  )
  expect_equal(v$alpha, rep(9, 12))
})

test_that("a horizontal box plot's stat names its columns for x", {
  p <- vplot(mtcars) |>
    mark_boxplot(x = mpg, y = factor(cyl), fill = after_stat(xmiddle))
  v <- layer_values(p)
  expect_equal(unique(v$fill), c(19.7, 26, 15.2))
  expect_error(
    build_panels(
      vplot(mtcars) |>
        mark_boxplot(x = mpg, y = factor(cyl), fill = after_stat(middle))
    ),
    class = "vellumplot_unknown_stat_variable"
  )
})

test_that("box plot after_stat() values are in data units on a log axis", {
  p <- vplot(mtcars) |>
    mark_boxplot(x = factor(cyl), y = mpg, fill = after_stat(middle)) |>
    scale_y_log10()
  v <- layer_values(p)
  # ggplot2 gives the same box in log10 units (1.414973 for "4")
  expect_equal(unique(v$fill), c(19.7, 26, 15.2))
  # the drawn box is the stat's, in native units
  expect_equal(unique(v$.box_med), log10(c(19.7, 26, 15.2)))
})

test_that("a tooltip reads the box plot stat", {
  v <- resolve1(
    vplot(mtcars) |>
      mark_boxplot(x = factor(cyl), y = mpg, tooltip = after_stat(upper))
  )
  expect_equal(unique(v$meta$tooltip), c(21, 30.4, 16.25))
  expect_error(
    build_panels(
      vplot(mtcars) |>
        mark_boxplot(x = factor(cyl), y = mpg, tooltip = after_stat(count))
    ),
    "does not compute"
  )
})

test_that("after_stat() cannot replace a box plot's positions", {
  expect_error(
    build_panels(
      vplot(mtcars) |> mark_boxplot(x = factor(cyl), y = after_stat(middle))
    ),
    "cannot take `after_stat\\(\\)` on y"
  )
})

test_that("a box plot's after_stat() channel survives a JSON round trip", {
  p <- vplot(mtcars) |>
    mark_boxplot(x = factor(cyl), y = mpg, fill = after_stat(middle))
  p2 <- spec_from_json(spec_to_json(p), data = mtcars)
  expect_identical(p2@layers[[1]]@stat, "identity")
  expect_equal(layer_values(p2)$fill, layer_values(p)$fill)
})

# The summaries the boxes of `p` are drawn from (`.box_cell_stats()`), each
# with the layer's tooltip and colour at the box's first row.
drawn_box_summaries <- function(p) {
  seen <- list()
  box_cell_stats <- .box_cell_stats
  local_mocked_bindings(
    .box_cell_stats = function(L, sel, sel_fin, yy, w, use_stat) {
      r <- box_cell_stats(L, sel, sel_fin, yy, w, use_stat)
      seen[[length(seen) + 1L]] <<- list(
        middle = r$q[2],
        tooltip = L$meta$tooltip[sel[1]],
        color = L$values$color[sel[1]],
        use_stat = use_stat
      )
      r
    }
  )
  suppressWarnings(vellum::as_vellum_scene(p))
  seen
}

test_that("an after_stat() colour does not split a box", {
  d <- data.frame(g = rep(c("a", "b"), each = 6), y = c(1:5, 40, 1:6))
  boxes <- drawn_box_summaries(
    vplot(d) |> mark_boxplot(x = g, y = y, color = after_stat(outlier))
  )
  # one box per category, as without the colour
  expect_length(boxes, 2L)
  expect_equal(vapply(boxes, `[[`, 1, "middle"), c(3.5, 3.5))
})

test_that("after_stat() reads the summary a binned box plot draws", {
  set.seed(3)
  d <- data.frame(x = stats::rlnorm(200, 2, 1), g = rep(c("a", "b"), 100))
  p <- vplot(d) |>
    mark_boxplot(
      x = g,
      y = x,
      tooltip = after_stat(middle),
      color = after_stat(middle)
    ) |>
    scale_y_binned()
  boxes <- drawn_box_summaries(p)
  expect_length(boxes, 2L)
  for (b in boxes) {
    # the box of the values snapped to their bin centres (the median of
    # "a" is 5, a bin centre, where the data's own is 9.04)
    expect_true(b$use_stat)
    expect_equal(b$tooltip, b$middle)
    expect_equal(b$color, b$middle)
  }
  expect_equal(boxes[[1]]$middle, 5)
})

test_that("box plot after_stat() values stay inside the transform's domain", {
  d <- data.frame(g = "a", y = c(0, 0, 0.01, 1, 4, 9, 25))
  v <- layer_values(
    vplot(d) |>
      mark_boxplot(x = g, y = y, color = after_stat(notchlower)) |>
      scale_y_sqrt()
  )
  # the lower notch reaches below sqrt(0): it is held at 0, not squared back
  # above the box
  expect_equal(unique(v$color), 0)
})

test_that("box plot after_stat() values on a date axis are dates", {
  d <- data.frame(
    g = rep(c("a", "b"), each = 5),
    t = as.Date("2024-01-01") + c(1:5, 11:15)
  )
  v <- resolve1(
    vplot(d) |> mark_boxplot(x = g, y = t, tooltip = after_stat(middle))
  )
  expect_s3_class(v$meta$tooltip, "Date")
  expect_equal(unique(v$meta$tooltip), as.Date(c("2024-01-04", "2024-01-14")))
})

# The fills the boxes of `p` are drawn in, one per box (`.dist_paint()` at
# each box's first row), and the plot's trained fill scale.
drawn_box_fills <- function(p) {
  fills <- character()
  dist_paint <- .dist_paint
  box_cell_stats <- .box_cell_stats
  paint <- NULL
  local_mocked_bindings(
    .dist_paint = function(...) {
      paint <<- dist_paint(...)
      paint
    },
    .box_cell_stats = function(L, sel, ...) {
      fills[[length(fills) + 1L]] <<- paint$fill[sel[1]]
      box_cell_stats(L, sel, ...)
    }
  )
  suppressWarnings(vellum::as_vellum_scene(p))
  list(
    fills = fills,
    scale = suppressWarnings(build_panels(p))$scales$fill
  )
}

test_that("a squished box plot's after_stat() fill is drawn and keyed", {
  d <- data.frame(g = rep(c("a", "b"), each = 6), y = c(1:5, 100, 1:5, 30))
  p <- vplot(d) |>
    mark_boxplot(x = g, y = y, fill = after_stat(ymax)) |>
    scale_y_continuous(limits = c(0, 4), oob = scales::oob_squish)
  r <- drawn_box_fills(p)
  # both upper whiskers end on the squished limit, 4
  expect_length(r$fills, 2L)
  expect_false(anyNA(r$fills))
  expect_identical(r$fills, rep(r$scale$map(4), 2))
  expect_true(4 %in% r$scale$legend_breaks)
  expect_false(5 %in% r$scale$legend_breaks)
})

test_that("a binned box plot's after_stat() fill is drawn and keyed", {
  set.seed(1)
  d <- data.frame(g = rep(c("a", "b", "c"), each = 10), y = runif(30, 0, 9))
  p <- vplot(d) |>
    mark_boxplot(x = g, y = y, fill = after_stat(factor(middle))) |>
    scale_y_binned(breaks = c(3, 6))
  r <- drawn_box_fills(p)
  expect_length(r$fills, 3L)
  expect_false(anyNA(r$fills))
  # the medians of the values snapped to the bin centres
  expect_identical(r$scale$levels[1], "4.5")
  expect_equal(
    as.numeric(r$scale$levels),
    c(4.5, (4.5 + 7.463577) / 2),
    tolerance = 1e-6
  )
  expect_identical(
    r$fills,
    unname(r$scale$map(r$scale$levels[c(1, 2, 1)]))
  )
})

test_that("a refitted box plot's legends train once, with one set of warnings", {
  d <- data.frame(
    g = rep(c("a", "b"), each = 6),
    y = c(1:5, 100, 1:5, 30),
    f = rep(c("u", "v"), 6)
  )
  warnings_of <- function(p) {
    w <- character()
    withCallingHandlers(
      vellum::as_vellum_scene(p),
      warning = function(cnd) {
        w <<- c(w, conditionMessage(cnd))
        invokeRestart("muffleWarning")
      }
    )
    w
  }
  base <- vplot(d) |>
    mark_point(x = g, y = y, size = f) |>
    scale_y_continuous(limits = c(0, 4), oob = scales::oob_squish)
  plain <- warnings_of(base |> mark_boxplot(x = g, y = y))
  refit <- warnings_of(
    base |> mark_boxplot(x = g, y = y, fill = after_stat(ymax))
  )
  expect_identical(sum(grepl("discrete variable", refit)), 1L)
  expect_identical(refit, plain)
})

test_that("every keyframe box of a binned animation takes a legend colour", {
  set.seed(3)
  d <- data.frame(
    s = rep(1:2, each = 30),
    g = rep(rep(c("a", "b", "c"), each = 10), 2),
    y = c(stats::runif(30, 0, 5), stats::runif(30, 4, 9))
  )
  p <- vplot(d) |>
    mark_boxplot(x = g, y = y, fill = after_stat(middle)) |>
    scale_y_binned() |>
    transition_states(s)
  keyframes <- list()
  build_panels <- .build_panels
  local_mocked_bindings(
    .build_panels = function(spec, frozen_scales = NULL, ...) {
      r <- build_panels(spec, frozen_scales = frozen_scales, ...)
      if (!is.null(frozen_scales)) {
        keyframes[[length(keyframes) + 1L]] <<- r
      }
      r
    }
  )
  suppressWarnings(animate(p, nframes = 4))
  expect_gte(length(keyframes), 2L)
  for (k in keyframes) {
    sc <- k$scales$fill
    v <- k$panels[[1]]$resolved[[1]]$values$fill
    rng <- range(sc$range)
    # every box's median lies inside the frozen legend's range
    expect_true(all(v >= rng[1] & v <= rng[2]))
    expect_false(any(sc$map(v) == sc$na_value))
  }
})
