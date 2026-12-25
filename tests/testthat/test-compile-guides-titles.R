# Legend titles: a blank `legend.title` leaves every legend's title out.

test_that("a blank legend.title leaves the title out and keeps the keys", {
  plots <- list(
    discrete = vplot(mtcars) |>
      mark_point(x = wt, y = mpg, color = factor(cyl)),
    bar = vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp),
    steps = vplot(mtcars) |>
      mark_point(x = wt, y = mpg, color = hp) |>
      scale_color_binned()
  )
  for (pos in c("right", "bottom")) {
    for (p in plots) {
      titled <- p |> theme(legend.position = pos)
      blank <- titled |> theme(legend.title = element_blank())
      tx <- drawn_text(vellum::as_vellum_scene(blank))
      expect_false(any(tx$label %in% c("factor(cyl)", "hp")))
      ref <- drawn_text(vellum::as_vellum_scene(titled))
      expect_identical(nrow(tx), nrow(ref) - 1L)
    }
  }
  # in a composition's collected legend too
  comp <- hconcat(plots$discrete, plots$discrete) |>
    theme(legend.title = element_blank())
  tx <- drawn_text(vellum::as_vellum_scene(comp))
  expect_false("factor(cyl)" %in% tx$label)
  expect_true("4" %in% tx$label)
})
