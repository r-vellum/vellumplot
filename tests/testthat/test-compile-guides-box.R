# How the legends of one side stack (`theme(legend.box = )`) and where each
# sits across the stack (`legend.box.just`).

box_base <- vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = hp, shape = factor(cyl))

# The page box (px) of each legend title of `p`.
title_at <- function(p) {
  tx <- drawn_text(vellum::as_vellum_scene(p))
  tx <- tx[tx$label %in% c("hp", "factor(cyl)"), ]
  split(tx[c("x0", "y0")], tx$label)
}

legend_pack_of <- function(p, side) {
  solved_plan(p, page = c(6, 4))$lay$legend_packs[[side]]
}

test_that("theme(legend.box = ) and legend.box.just are checked", {
  expect_no_error(theme(box_base, legend.box = NULL, legend.box.just = NULL))
  expect_no_error(theme(box_base, legend.box.just = c("left", "top")))
  expect_snapshot(error = TRUE, {
    theme(box_base, legend.box = "diagonal")
    theme(box_base, legend.box.just = "middle")
  })
})

test_that("legend.box = 'horizontal' sets the legends beside the panels in a row", {
  at <- title_at(box_base)
  expect_gt(at[["factor(cyl)"]]$y0, at$hp$y0)
  p <- box_base |> theme(legend.box = "horizontal")
  pk <- legend_pack_of(p, "right")
  expect_identical(pk$orient, "horizontal")
  # (each legend keeps the direction of its place)
  expect_identical(
    vapply(pk$guides, function(g) g$dir, ""),
    c("vertical", "vertical")
  )
  at <- title_at(p)
  expect_equal(at[["factor(cyl)"]]$y0, at$hp$y0, tolerance = 0.01)
  expect_gt(at[["factor(cyl)"]]$x0, at$hp$x0)
  # the legend is as wide as the two side by side
  ws <- vapply(pk$guides, vellumplot:::.guide_w_mm, 0, m = pk$m)
  expect_equal(
    pk$width,
    sum(ws) + pk$m$spacing + pk$m$margin[2] + pk$m$margin[4],
    tolerance = 1e-6
  )
})

test_that("legend.box = 'vertical' stacks the legends below the panels, left-aligned and centred as a block", {
  p <- box_base |> theme(legend.position = "bottom", legend.box = "vertical")
  pk <- legend_pack_of(p, "bottom")
  expect_identical(pk$orient, "vertical")
  at <- title_at(p)
  expect_equal(at[["factor(cyl)"]]$x0, at$hp$x0, tolerance = 0.01)
  expect_gt(at[["factor(cyl)"]]$y0, at$hp$y0)
  # the block sits centred under the panel
  pan <- panels_of(p)[1, ]
  inner_w <- pk$width - pk$m$margin[2] - pk$m$margin[4]
  centre <- (pan$x0 + pan$x1) / 2
  expect_lt(abs(at$hp$x0 + inner_w / 2 * 96 / 25.4 - centre), 0.5)
})

test_that("legend.box.just = 'right' sets the narrower legend flush right in its column", {
  p <- box_base |> theme(legend.box.just = "right")
  pk <- legend_pack_of(p, "right")
  ws <- vapply(pk$guides, vellumplot:::.guide_w_mm, 0, m = pk$m)
  narrow <- which.min(ws)
  lab <- c("hp", "factor(cyl)")[narrow]
  moved <- title_at(p)[[lab]]$x0 - title_at(box_base)[[lab]]$x0
  expect_equal(moved, (max(ws) - ws[narrow]) * 96 / 25.4, tolerance = 0.01)
})

test_that("legend.box.just = 'bottom' sets the shorter legend at the foot of its row", {
  p <- box_base |> theme(legend.position = "top")
  q <- p |> theme(legend.box.just = "bottom")
  pk <- legend_pack_of(q, "top")
  hs <- vapply(pk$guides, vellumplot:::.guide_h_mm, 0, m = pk$m)
  short <- which.min(hs)
  lab <- c("hp", "factor(cyl)")[short]
  moved <- title_at(q)[[lab]]$y0 - title_at(p)[[lab]]$y0
  expect_equal(moved, (max(hs) - hs[short]) * 96 / 25.4, tolerance = 0.01)
})
