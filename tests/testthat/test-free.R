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
  expect_identical(free(a, "label")@settings[["l"]], "label")
  expect_identical(free(a, "space", "b")@settings, c(b = "space"))
  expect_error(free(a, "bogus"), "must be one of")
  expect_error(free(a, side = "x"), "letters t, r, b and l")
  expect_error(free(a, side = c("t", "b")), "letters t, r, b and l")
  # a panel freed on some sides only cannot be placed yet
  expect_error(hconcat(a, free(a, side = "tb")), "some sides only")
  # sides freed over several calls combine
  lr <- free(free(a, side = "tb"), side = "lr")
  expect_setequal(names(lr@settings), c("t", "r", "b", "l"))
  expect_identical(.comp_cell_modes(hconcat(a, lr)), c("aligned", "opaque"))
  # a side freed twice is overwritten, with a warning, whatever the types
  expect_warning(free(free(a), side = "t"), "Overwriting free settings for t")
  expect_warning(
    st <- free(free(a, "label", "l"), "space", "lb")@settings,
    "Overwriting free settings for l"
  )
  expect_identical(st[c("l", "b")], c(l = "space", b = "space"))
  # disjoint sides of different types combine; a panel freed on some
  # sides only still cannot be placed
  mixed <- free(free(a, "label", "lr"), "space", "tb")
  expect_setequal(names(mixed@settings), c("t", "r", "b", "l"))
  expect_identical(.comp_cell_modes(hconcat(a, mixed)), c("aligned", "aligned"))
  expect_error(
    hconcat(a, free(free(a, "label", "lr"), "panel", "tb")),
    "some sides only"
  )
})

# The drawn text labelled `label` in scene `s` (its page box, px).
fr_text <- function(s, label) {
  tx <- drawn_text(s)
  tx[tx$label == label, , drop = FALSE]
}

test_that("a cell freed with type label draws its axis title beside its own tick labels", {
  a <- fr_plot()
  b <- vplot(mtcars) |>
    mark_point(x = hp, y = disp * 1000) |>
    labs(y = "displacement")
  aligned <- vellum::as_vellum_scene(vconcat(a, b, width = 5, height = 5))
  freed <- vellum::as_vellum_scene(
    vconcat(free(a, "label", "l"), b, width = 5, height = 5)
  )
  # the panels stay aligned
  pn <- scene_panels(freed)
  expect_equal(
    pn$x0[pn$name == "cell-1-panel-1-1"],
    pn$x0[pn$name == "cell-2-panel-1-1"]
  )
  expect_equal(scene_panels(aligned)$x0, pn$x0)
  # aligned, a's title sits at the outer edge of the track b's wide
  # labels widen; freed, it sits as close to a's labels as b's title to
  # b's
  gap <- function(s, title, label) {
    min(fr_text(s, label)$x0) - fr_text(s, title)$x1
  }
  expect_gt(
    gap(aligned, "mpg", "10"),
    gap(aligned, "displacement", "100000") + 5
  )
  # (to within a px: both gaps are the title margin, whatever the fonts)
  expect_lt(
    abs(gap(freed, "mpg", "10") - gap(freed, "displacement", "100000")),
    1
  )
  # the other cell's title does not move
  expect_equal(
    fr_text(freed, "displacement")$x0,
    fr_text(aligned, "displacement")$x0
  )
})

test_that("a cell freed with type label on the bottom draws its x title beside its labels", {
  a <- fr_plot() |> labs(x = "weight")
  b <- vplot(mtcars) |>
    mark_point(x = hp, y = disp) |>
    theme(axis.text.x = element_text(angle = 90))
  aligned <- vellum::as_vellum_scene(hconcat(a, b, width = 6, height = 4))
  freed <- vellum::as_vellum_scene(
    hconcat(free(a, "label", "b"), b, width = 6, height = 4)
  )
  pn <- scene_panels(freed)
  expect_equal(
    pn$y1[pn$name == "cell-1-panel-1-1"],
    pn$y1[pn$name == "cell-2-panel-1-1"]
  )
  gap <- function(s) fr_text(s, "weight")$y0 - max(fr_text(s, "3")$y1)
  expect_gt(gap(aligned), gap(freed) + 5)
  expect_gt(gap(freed), 0)
})

test_that("an axis freed with type space takes no room in its neighbours' tracks", {
  a <- fr_plot()
  b <- vplot(mtcars) |>
    mark_point(x = hp, y = disp * 1000) |>
    labs(y = "displacement")
  left <- function(x) {
    pn <- scene_panels(vellum::as_vellum_scene(x))
    pn$x0[grepl("-panel-1-1$", pn$name)]
  }
  # b's wide labels set both panels' edge; freed, a's narrower ones do,
  # and the panels stay aligned
  aligned <- left(vconcat(a, b, width = 5, height = 5))
  spaced <- left(vconcat(a, free(b, "space", "l"), width = 5, height = 5))
  expect_equal(spaced[1], spaced[2])
  expect_lt(spaced[1], aligned[1] - 5)
  expect_equal(spaced[1], left(vconcat(a, a, width = 5, height = 5))[1])
  # b's labels keep their place beside its panel, reaching past the track
  s <- vellum::as_vellum_scene(
    vconcat(a, free(b, "space", "l"), width = 5, height = 5)
  )
  lab <- fr_text(s, "400000")
  lone <- vellum::as_vellum_scene(b)
  own_gap <- scene_panels(lone)$x0[2] - fr_text(lone, "400000")$x1
  expect_lt(abs((spaced[2] - lab$x1) - own_gap), 1)
  # past the track its neighbour sizes: its left edge is left of a's labels
  expect_lt(lab$x0, min(fr_text(s, "10")$x0))
})

test_that("an x axis freed with type space takes no room under its neighbour", {
  a <- fr_plot()
  b <- vplot(mtcars) |>
    mark_point(x = hp, y = disp) |>
    theme(axis.text.x = element_text(angle = 90))
  bottom <- function(x) {
    pn <- scene_panels(vellum::as_vellum_scene(x))
    pn$y1[grepl("-panel-1-1$", pn$name)]
  }
  # b's rotated labels set both panels' bottom edge; freed, a's do
  aligned <- bottom(hconcat(a, b, width = 6, height = 4))
  spaced <- bottom(hconcat(a, free(b, "space", "b"), width = 6, height = 4))
  expect_equal(spaced[1], spaced[2])
  expect_gt(spaced[1], aligned[1] + 5)
  expect_equal(spaced[1], bottom(hconcat(a, a, width = 6, height = 4))[1])
})

test_that("a cell freed with type label on the right and top draws its titles beside its labels", {
  sec <- function(p) {
    p |>
      scale_x_continuous(sec.axis = sec_axis(~ . * 2, name = "top")) |>
      scale_y_continuous(sec.axis = sec_axis(~ . * 2, name = "right"))
  }
  a <- sec(fr_plot())
  # b's secondary labels are much wider (right) and rotated taller (top)
  b <- vplot(mtcars) |>
    mark_point(x = hp, y = disp) |>
    scale_x_continuous(sec.axis = sec_axis(~ . * 1000, name = "top2")) |>
    scale_y_continuous(sec.axis = sec_axis(~ . * 1000, name = "right2")) |>
    theme(axis.text.x.top = element_text(angle = 90))
  draw <- function(x) vellum::as_vellum_scene(x)
  # right: a over b, so they share the right-hand tracks
  aligned <- draw(vconcat(a, b, width = 5, height = 6))
  freed <- draw(vconcat(free(a, "label", "r"), b, width = 5, height = 6))
  rgap <- function(s, title, panel) {
    fr_text(s, title)$x0 - scene_panels(s)$x1[scene_panels(s)$name == panel]
  }
  expect_gt(
    rgap(aligned, "right", "cell-1-panel-1-1"),
    rgap(freed, "right", "cell-1-panel-1-1") + 5
  )
  # (the freed title stays right of the panel, past its own labels)
  expect_gt(rgap(freed, "right", "cell-1-panel-1-1"), 5)
  # top: a beside b, so they share the tracks above the panels
  aligned <- draw(hconcat(a, b, width = 8, height = 4))
  freed <- draw(hconcat(free(a, "label", "t"), b, width = 8, height = 4))
  tgap <- function(s, title, panel) {
    scene_panels(s)$y0[scene_panels(s)$name == panel] - fr_text(s, title)$y1
  }
  expect_gt(
    tgap(aligned, "top", "cell-1-panel-1-1"),
    tgap(freed, "top", "cell-1-panel-1-1") + 5
  )
  expect_gt(tgap(freed, "top", "cell-1-panel-1-1"), 5)
})

test_that("free(type = \"label\") or \"space\" leaves blocks and designs as they are", {
  a <- fr_plot()
  fixed <- a |> coord_fixed()
  svg <- function(x) vellum::vl_scene_svg(vellum::as_vellum_scene(x))
  expect_identical(
    svg(hconcat(a, free(fixed, "label"))),
    svg(hconcat(a, fixed))
  )
  expect_identical(
    svg(concat(a, free(a, "space"), design = "AB")),
    svg(concat(a, a, design = "AB"))
  )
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
