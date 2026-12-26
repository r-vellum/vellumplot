fr_plot <- function(x = "wt", y = "mpg") {
  vplot(mtcars) |> mark_point(x = .data[[x]], y = .data[[y]])
}
fr_left <- function(x) {
  pn <- vellum::vl_scene_model(vellum::as_vellum_scene(x))$panels
  pn <- pn[grepl("-panel-1-1$", pn$name), ]
  stats::setNames(pn$x0, pn$name)
}

test_that("a freed cell leaves the alignment while its neighbours keep theirs", {
  a <- fr_plot()
  b <- vplot(mtcars) |>
    mark_point(x = hp, y = disp * 1000) |>
    labs(y = "displacement (a long title)")
  c <- fr_plot("qsec", "drat")
  aligned <- fr_left(vconcat(a, b, c))
  freed <- fr_left(vconcat(a, free(b), c))
  # aligned, b's long y labels set every cell's panel edge
  expect_equal(aligned[[1]], aligned[[2]], tolerance = 1e-6)
  expect_equal(aligned[[3]], aligned[[2]], tolerance = 1e-6)
  # freed, a and c line up with each other, left of b's panel
  expect_equal(
    freed[["cell-1-panel-1-1"]],
    freed[["cell-3-panel-1-1"]],
    tolerance = 1e-6
  )
  expect_lt(freed[["cell-1-panel-1-1"]], freed[["cell-2-panel-1-1"]] - 5)
  expect_identical(
    .comp_cell_modes(vconcat(a, free(b), c)),
    c("aligned", "opaque", "aligned")
  )
})

test_that("a freed composition is one block of the grid", {
  a <- fr_plot()
  comp <- hconcat(a, free(vconcat(a, fr_plot("hp", "disp"))))
  expect_identical(.comp_cell_modes(comp), c("aligned", "opaque"))
  expect_true(S7::S7_inherits(comp@plots[[2]], PlotComposition))
})

test_that("a freed cell drawn on its own is its plot", {
  a <- fr_plot()
  expect_identical(
    vellum::vl_scene_svg(vellum::as_vellum_scene(free(a))),
    vellum::vl_scene_svg(vellum::as_vellum_scene(a))
  )
})

test_that("free() checks its plot, type and sides", {
  a <- fr_plot()
  expect_error(free(1), "plot or a composition")
  expect_error(free(a, "label"), "not supported yet")
  expect_error(free(a, "space"), "not supported yet")
  expect_error(free(a, "bogus"), "must be one of")
  expect_error(free(a, side = "x"), "letters t, r, b and l")
  expect_error(free(a, side = c("t", "b")), "letters t, r, b and l")
  # a panel freed on some sides only cannot be placed yet
  expect_error(hconcat(a, free(a, side = "tb")), "some sides only")
  # sides freed over several calls combine
  lr <- free(free(a, side = "tb"), side = "lr")
  expect_setequal(names(lr@settings), c("t", "r", "b", "l"))
  expect_identical(.comp_cell_modes(hconcat(a, lr)), c("aligned", "opaque"))
  # a side freed twice is overwritten, with a warning
  expect_warning(free(free(a), side = "t"), "Overwriting free settings for t")
})

test_that("free() leaves a spacer as it is", {
  expect_true(S7::S7_inherits(free(plot_spacer()), Spacer))
})

test_that("a freed plot is its plot where cells are not aligned", {
  a <- fr_plot()
  q <- fr_plot("hp", "disp")
  # an inset
  expect_identical(
    vellum::vl_scene_svg(vellum::as_vellum_scene(inset(a, free(q)))),
    vellum::vl_scene_svg(vellum::as_vellum_scene(inset(a, q)))
  )
  # its spec and provenance
  expect_identical(as_spec(free(a)), as_spec(a))
  skip_if_not_installed("jsonlite")
  expect_identical(spec_to_json(free(a)), spec_to_json(a))
  expect_identical(
    length(plot_provenance(free(a))),
    length(plot_provenance(a))
  )
})
