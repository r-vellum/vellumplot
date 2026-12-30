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
  # a plot freed on some sides only stays aligned; a composition cannot
  expect_identical(
    .comp_cell_modes(hconcat(a, free(a, side = "tb"))),
    c("aligned", "aligned")
  )
  expect_error(
    hconcat(a, free(vconcat(a, a), side = "tb")),
    "only applies to plots"
  )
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
  # disjoint sides of different types combine, a panel freed on some
  # sides among them
  mixed <- free(free(a, "label", "lr"), "space", "tb")
  expect_setequal(names(mixed@settings), c("t", "r", "b", "l"))
  expect_identical(.comp_cell_modes(hconcat(a, mixed)), c("aligned", "aligned"))
  expect_identical(
    .comp_cell_modes(hconcat(a, free(free(a, "label", "lr"), "panel", "tb"))),
    c("aligned", "aligned")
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

test_that("free(type = \"label\") or \"space\" leaves a block as it is", {
  a <- fr_plot()
  fixed <- a |> coord_fixed()
  svg <- function(x) vellum::vl_scene_svg(vellum::as_vellum_scene(x))
  expect_identical(
    svg(hconcat(a, free(fixed, "label"))),
    svg(hconcat(a, fixed))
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

# The panel boxes (px) of the first panel of each cell of scene `s`, by
# cell number.
fr_cells <- function(s) {
  pn <- scene_panels(s)
  pn <- pn[grepl("^cell-[0-9]+-panel-1-1$", pn$name), , drop = FALSE]
  pn[order(as.integer(sub("^cell-([0-9]+)-.*$", "\\1", pn$name))), ]
}

test_that("a plot freed with type panel on the left keeps its other sides aligned", {
  a <- fr_plot() |> labs(y = "a long y title\nover two lines")
  b <- fr_plot("hp", "disp")
  comp <- vconcat(a, free(b, side = "l"), width = 6, height = 6)
  expect_identical(.comp_cell_modes(comp), c("aligned", "aligned"))
  freed <- fr_cells(vellum::as_vellum_scene(comp))
  aligned <- fr_cells(vellum::as_vellum_scene(
    vconcat(a, b, width = 6, height = 6)
  ))
  # aligned, a's wide title sets both left edges
  expect_near(aligned$x0[2], aligned$x0[1], 0.01)
  # freed on the left, b's panel starts next to its own narrower axis,
  # left of a's, and its right edge stays a's
  expect_lt(freed$x0[2], freed$x0[1] - 5)
  expect_near(freed$x1[2], freed$x1[1], 0.01)
  # a no longer makes room for b's labels
  expect_lte(freed$x0[1], aligned$x0[1] + 0.01)
  # (b's own axis title still fits left of its panel, on the page)
  s <- vellum::as_vellum_scene(comp)
  expect_length(off_page(s, 6, 6), 0L)
  expect_lt(fr_text(s, "disp")$x1, freed$x0[2])
})

test_that("a plot freed with type panel on the left with the wider axis keeps its panel as wide as its neighbour's", {
  a <- fr_plot()
  b <- fr_plot("hp", "disp") |>
    labs(y = "a rather long y axis title\nover two lines")
  for (w in c(10, 6)) {
    s <- layout_scene(vconcat(a, free(b, side = "l"), width = w, height = 6))
    pn <- drawn_panels(s)
    info <- paste(w, "in")
    # its own axis is wider than a's: the column takes the room for it, so
    # both panels keep one width and both edges
    expect_near(drawn_cell(pn, 2)[["l"]], drawn_cell(pn, 1)[["l"]], 0.01, info)
    expect_near(drawn_cell(pn, 2)[["r"]], drawn_cell(pn, 1)[["r"]], 0.01, info)
    expect_length(off_page(s, w, 6), 0L)
    # its axis title sits left of its own labels, on the page
    tx <- drawn_text(s)
    title <- tx[grepl("over two lines", tx$label, fixed = TRUE), ]
    expect_identical(nrow(title), 1L)
    expect_lt(title$x1, drawn_cell(pn, 2)[["l"]])
    expect_gte(title$x0, 0)
  }
  # side by side, the freed cell's column takes the room for its axis from
  # the panels of both, which stay equal
  pn <- drawn_panels(layout_scene(
    hconcat(a, free(b, side = "l"), width = 9, height = 4)
  ))
  width <- function(k) drawn_cell(pn, k)[["r"]] - drawn_cell(pn, k)[["l"]]
  expect_near(width(2), width(1), 0.01)
  # a spanning area freed on the left keeps its panel as wide as those of
  # the column beside it
  pn <- drawn_panels(layout_scene(concat(
    free(b, side = "l"),
    a,
    fr_plot("qsec", "drat"),
    design = "AB\nAC",
    width = 9,
    height = 6
  )))
  expect_near(width(1), width(2), 0.01)
  expect_near(width(3), width(2), 0.01)
})

test_that("a plot freed with type panel on the left keeps its legend and axis on a small page", {
  a <- fr_plot() |> add_marginal(type = "density")
  b <- vplot(transform(mtcars, carb_f = factor(carb))) |>
    mark_point(x = hp, y = disp, colour = carb_f) |>
    labs(y = "a rather long y axis title\nover two lines")
  for (wh in list(c(8, 6), c(5, 4), c(3, 2.5))) {
    s <- suppressMessages(layout_scene(vconcat(
      a,
      free(b, side = "l"),
      width = wh[1],
      height = wh[2]
    )))
    expect_length(off_page(s, wh[1], wh[2]), 0L)
    pn <- drawn_panels(s)
    expect_true(all(pn$x1 - pn$x0 > 0), info = paste(wh, collapse = "x"))
  }
})

test_that("a plot freed with type panel on the top and bottom keeps its left and right aligned", {
  a <- fr_plot() |>
    labs(title = "a title", x = "a two-line\nx title")
  b <- fr_plot("hp", "disp")
  comp <- hconcat(a, free(b, side = "tb"), width = 8, height = 4)
  freed <- fr_cells(vellum::as_vellum_scene(comp))
  aligned <- fr_cells(vellum::as_vellum_scene(
    hconcat(a, b, width = 8, height = 4)
  ))
  expect_near(aligned$y0[2], aligned$y0[1], 0.01)
  expect_near(aligned$y1[2], aligned$y1[1], 0.01)
  # freed, b's panel takes the room a's title and its taller x title
  # need above and below
  expect_lt(freed$y0[2], freed$y0[1] - 5)
  expect_gt(freed$y1[2], freed$y1[1] + 5)
  # its left and right edges are as they are aligned
  expect_near(freed$x0, aligned$x0, 0.5)
  expect_near(freed$x1, aligned$x1, 0.5)
})

test_that("a plot freed with type panel on one side and type label on another combines both", {
  a <- fr_plot() |> labs(y = "a long y title\nover two lines")
  b <- vplot(mtcars) |>
    mark_point(x = hp, y = disp) |>
    labs(x = "horsepower") |>
    theme(axis.text.x = element_text(angle = 90))
  c <- fr_plot() |> labs(x = "weight")
  comp <- hconcat(
    a,
    free(free(c, "label", "b"), "panel", "l"),
    b,
    width = 9,
    height = 4
  )
  expect_identical(.comp_cell_modes(comp), rep("aligned", 3))
  s <- vellum::as_vellum_scene(comp)
  pn <- fr_cells(s)
  # the bottoms stay aligned, set by b's rotated labels
  expect_near(pn$y1[2], pn$y1[3], 0.01)
  # c's x title sits by its own labels, not under b's taller ones
  gap <- fr_text(s, "weight")$y0 - max(fr_text(s, "3")$y1)
  expect_gt(gap, 0)
  expect_lt(gap, fr_text(s, "horsepower")$y0 - pn$y1[3] - 5)
  # alone in its column, its column takes the room its own axis needs, so
  # its panel is as wide as b's
  expect_near(pn$x1[2] - pn$x0[2], pn$x1[3] - pn$x0[3], 0.01)
})

test_that("a plot freed with type panel on some sides squeezes through the drops on a small page", {
  a <- fr_plot() |> labs(y = "a long y title")
  b <- vplot(mtcars) |>
    mark_point(x = hp, y = disp, colour = factor(cyl), shape = factor(gear)) |>
    labs(title = "a title for b\nover two lines", caption = "a caption")
  for (wh in list(c(6, 4), c(4, 2.5), c(3, 2), c(2, 1.5))) {
    s <- layout_scene(vconcat(
      a,
      free(b, side = "lt"),
      width = wh[1],
      height = wh[2],
      guides = "keep"
    ))
    expect_length(off_page(s, wh[1], wh[2]), 0L)
    pn <- fr_cells(s)
    expect_near(pn$x1[2], pn$x1[1], 0.01)
    # (its panel keeps some height: the drops see its own title and
    # caption, which its region holds)
    expect_gt(pn$y1[2] - pn$y0[2], 0)
  }
  # on the smallest page its title goes, as the cells' do
  expect_match(scene_warnings(s), "cell titles")
})

test_that("a plot with marginals freed with type panel on some sides takes a block", {
  a <- fr_plot()
  m <- fr_plot("hp", "disp") |> add_marginal(type = "density")
  comp <- vconcat(a, free(m, side = "l"), width = 5, height = 6)
  expect_identical(.comp_cell_modes(comp), c("aligned", "opaque"))
  expect_length(off_page(vellum::as_vellum_scene(comp), 5, 6), 0L)
})

test_that("a spanning plot freed with type panel on some sides aligns on the others", {
  a <- fr_plot() |> labs(y = "a long y title\nover two lines")
  b <- fr_plot("hp", "disp")
  comp <- concat(
    a,
    b,
    free(b, side = "l"),
    design = "AB\nCC",
    width = 7,
    height = 5
  )
  expect_identical(.comp_cell_modes(comp), rep("aligned", 3))
  pn <- fr_cells(vellum::as_vellum_scene(comp))
  # C's right edge is B's, its left edge its own, left of A's
  expect_near(pn$x1[3], pn$x1[2], 0.01)
  expect_lt(pn$x0[3], pn$x0[1] - 5)
})

test_that("a faceted plot freed with type panel on some sides keeps its panels equal", {
  a <- fr_plot()
  f2 <- fr_plot("hp", "disp") |> facet_wrap(~am)
  f3 <- fr_plot("hp", "disp") |> facet_wrap(~gear)
  f3col <- fr_plot("hp", "disp") |> facet_wrap(~gear, ncol = 1)
  size <- function(pn, k, what) {
    p <- pn[grepl(sprintf("^cell-%d-", k), pn$name), , drop = FALSE]
    if (what == "w") p$x1 - p$x0 else p$y1 - p$y0
  }
  # freed on the left beside a plain plot: its panels stay equal to each
  # other and level with the plain plot's
  pn <- drawn_panels(vellum::as_vellum_scene(
    hconcat(free(f2, side = "l"), a, width = 9, height = 4)
  ))
  expect_near(size(pn, 1, "w"), size(pn, 1, "w")[1], 0.01)
  expect_near(
    pn$y0[grepl("^cell-1-", pn$name)],
    pn$y0[pn$name == "cell-2-panel-1-1"],
    0.01
  )
  # freed on the right beside the same plot: all six panels as wide and as
  # tall, its right edge at the page's own
  pn <- drawn_panels(vellum::as_vellum_scene(
    hconcat(f3, free(f3, side = "r"), width = 9, height = 4)
  ))
  expect_near(size(pn, 2, "w"), size(pn, 1, "w")[1], 0.01)
  expect_near(size(pn, 2, "h"), size(pn, 1, "h")[1], 0.01)
  # freed on the bottom under the same plot: its panels stay equal to each
  # other and as wide as the ones above, and its panel area is as tall as
  # the one above, its own x axis below it in room its row takes for it
  s <- vellum::as_vellum_scene(
    vconcat(f3col, free(f3col, side = "b"), width = 5, height = 7)
  )
  pn <- drawn_panels(s)
  expect_near(size(pn, 2, "h"), size(pn, 2, "h")[1], 0.01)
  expect_near(size(pn, 2, "w"), size(pn, 1, "w")[1], 0.01)
  area <- function(k) {
    p <- pn[grepl(sprintf("^cell-%d-", k), pn$name), , drop = FALSE]
    c(t = min(p$y0), b = max(p$y1))
  }
  expect_near(
    area(2)[["b"]] - area(2)[["t"]],
    area(1)[["b"]] - area(1)[["t"]],
    0.01
  )
  tx <- drawn_text(s)
  expect_gt(
    min(tx$y0[tx$label == "hp" & tx$y0 > area(2)[["b"]]]),
    area(2)[["b"]]
  )
  expect_length(off_page(s, 5, 7), 0L)
})

test_that("a freed plot's x title and bottom legend stay on the page", {
  a <- fr_plot()
  bx <- fr_plot("hp", "disp") |>
    labs(
      x = "a rather long x axis title that needs wrapping somewhere",
      y = "a long y axis title\nin two lines"
    )
  mt <- mtcars
  mt$car <- substr(rownames(mtcars), 1, 9)
  bl <- vplot(mt[1:12, ]) |>
    mark_point(x = hp, y = disp, colour = car) |>
    labs(y = "a long y axis title\nin two lines") |>
    theme(legend.position = "bottom")
  for (w in c(4, 5, 6)) {
    s <- layout_scene(hconcat(a, free(bx, side = "l"), width = w, height = 3))
    expect_identical(off_page(s, w, 3), character(), info = w)
    s <- layout_scene(hconcat(
      a,
      free(bl, side = "l"),
      width = w,
      height = 4,
      guides = "keep"
    ))
    expect_identical(off_page(s, w, 4), character(), info = w)
  }
})
