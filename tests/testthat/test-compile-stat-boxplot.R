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

test_that("a box plot draws the stat's summary unless its scale moves values", {
  used <- logical()
  box_cell_stats <- .box_cell_stats
  local_mocked_bindings(
    .box_cell_stats = function(L, sel, sel_fin, yy, w, use_stat) {
      used[[length(used) + 1L]] <<- use_stat
      box_cell_stats(L, sel, sel_fin, yy, w, use_stat)
    }
  )
  p <- vplot(mtcars) |> mark_boxplot(x = factor(cyl), y = mpg)
  vellum::as_vellum_scene(p)
  vellum::as_vellum_scene(p |> scale_y_log10())
  vellum::as_vellum_scene(p |> scale_y_reverse())
  expect_identical(used, rep(TRUE, 9))
  # a binned axis snaps the values to its bin centres, which the stat does
  # not know: the box is of the snapped values
  used <- logical()
  vellum::as_vellum_scene(p |> scale_y_binned())
  expect_identical(used, rep(FALSE, 3))
})

test_that("a box plot's after_stat() channel survives a JSON round trip", {
  p <- vplot(mtcars) |>
    mark_boxplot(x = factor(cyl), y = mpg, fill = after_stat(middle))
  p2 <- spec_from_json(spec_to_json(p), data = mtcars)
  expect_identical(p2@layers[[1]]@stat, "identity")
  expect_equal(layer_values(p2)$fill, layer_values(p)$fill)
})
