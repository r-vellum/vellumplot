# VP-175: a collected legend merges only guides that draw the same -- the
# same aesthetic, palette and key glyph, not just the same title and levels.

gk_svg <- function(x) vellum::scene_svg(vellum::as_vellum_scene(x))
gk_n <- function(x, txt) {
  svg <- gk_svg(x)
  lengths(regmatches(svg, gregexpr(paste0(">", txt, "<"), svg, fixed = TRUE)))
}
gk_manual <- vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = factor(cyl)) |>
  scale_color_manual(values = c("red", "green", "blue"))
gk_default <- vplot(mtcars) |> mark_point(x = wt, y = hp, color = factor(cyl))
gk_bar <- vplot(mtcars) |> mark_bar(x = factor(gear), fill = factor(cyl))

test_that("a manual palette next to the default palette gives two legends", {
  comp <- hconcat(gk_manual, gk_default, guides = "collect")
  expect_true(vellumplot:::.comp_alignable(comp))
  expect_identical(gk_n(comp, "factor(cyl)"), 2L)
  # laid out cell by cell too
  indep <- hconcat(
    gk_manual |> facet_wrap(~am, ncol = 1),
    gk_default,
    guides = "collect"
  )
  expect_false(vellumplot:::.comp_alignable(indep))
  expect_identical(gk_n(indep, "factor(cyl)"), 2L)
})

test_that("a point colour legend next to a bar fill legend gives two legends", {
  comp <- hconcat(gk_default, gk_bar, guides = "collect")
  expect_identical(gk_n(comp, "factor(cyl)"), 2L)
})

test_that("identical guides still merge into one legend", {
  other <- vplot(mtcars) |> mark_point(x = wt, y = qsec, color = factor(cyl))
  expect_identical(
    gk_n(hconcat(gk_default, other, guides = "collect"), "factor(cyl)"),
    1L
  )
  expect_identical(
    gk_n(hconcat(gk_manual, gk_manual, guides = "collect"), "factor(cyl)"),
    1L
  )
  # and across the two layouts' plans: a faceted cell beside a plain one
  expect_identical(
    gk_n(
      hconcat(gk_default |> facet_wrap(~am), other, guides = "collect"),
      "factor(cyl)"
    ),
    1L
  )
})

test_that("a guide's position does not keep identical guides apart", {
  # the collected legend sits on the composition's side either way
  bottom <- vplot(mtcars) |>
    mark_point(x = wt, y = qsec, color = factor(cyl)) |>
    guides(color = guide_legend(position = "bottom"))
  expect_identical(
    gk_n(hconcat(gk_default, bottom, guides = "collect"), "factor(cyl)"),
    1L
  )
  expect_identical(
    gk_n(
      hconcat(gk_default |> facet_wrap(~am), bottom, guides = "collect"),
      "factor(cyl)"
    ),
    1L
  )
})

test_that("the guide key ignores closures but not palettes or glyphs", {
  plan <- function(p) {
    lay <- vellumplot:::.plan_plot(p, ctx = NULL)$lay
    unlist(lay$legend_groups[vellumplot:::.LEGEND_SIDES], recursive = FALSE)
  }
  key <- function(p) vellumplot:::.guide_key(plan(p)[[1]])
  other <- vplot(mtcars) |> mark_point(x = wt, y = qsec, color = factor(cyl))
  expect_identical(key(gk_default), key(other))
  expect_false(identical(key(gk_default), key(gk_manual)))
  expect_false(identical(key(gk_default), key(gk_bar)))
})

test_that("a cell-by-cell layout collects two different legends (VP-175)", {
  # Before, two distinct collected legends in an independent layout failed to
  # combine their (named) sizes.
  comp <- hconcat(
    gk_default |> facet_wrap(~am),
    vplot(mtcars) |> mark_point(x = wt, y = hp, color = factor(gear)),
    guides = "collect"
  )
  expect_no_error(gk_svg(comp))
  expect_identical(gk_n(comp, "factor(gear)"), 1L)
})
