# Where the title, subtitle and caption bands sit across the plot's columns
# (`plot.title.position`, `plot.caption.position`).

# mtcars points coloured by cylinders on a 6 x 4 inch page, with every band.
banded <- function() {
  vplot(transform(mtcars, cyl_f = factor(cyl)), width = 6, height = 4) |>
    mark_point(x = wt, y = mpg, color = cyl_f) |>
    labs(title = "A title", subtitle = "A subtitle", caption = "A caption")
}

# The page coordinate (px) `side` of the drawn text `lab` in scene `s`.
text_at <- function(s, lab, side) {
  tx <- drawn_text(s)
  tx[[side]][tx$label == lab]
}

test_that("the title, subtitle and caption align with the panels by default", {
  # ggplot2 4.x: plot.title.position and plot.caption.position "panel"
  s <- layout_scene(banded())
  pan <- scene_panel(s, "panel-1-1")
  expect_equal(text_at(s, "A title", "x0"), pan$x0, tolerance = 0.01)
  expect_equal(text_at(s, "A subtitle", "x0"), pan$x0, tolerance = 0.01)
  expect_equal(text_at(s, "A caption", "x1"), pan$x1, tolerance = 0.01)
})

test_that("plot.title.position = \"plot\" aligns the title with the plot", {
  p <- theme(banded(), plot.title.position = "plot")
  s <- layout_scene(p)
  pan <- scene_panel(s, "panel-1-1")
  # flush with the 5.5 mm plot margin, left of the y axis
  margin_px <- 5.5 / 25.4 * 96
  expect_equal(text_at(s, "A title", "x0"), margin_px, tolerance = 0.01)
  expect_equal(text_at(s, "A subtitle", "x0"), margin_px, tolerance = 0.01)
  # the caption keeps to the panels (plot.caption.position)
  expect_equal(text_at(s, "A caption", "x1"), pan$x1, tolerance = 0.01)
  s <- layout_scene(theme(p, plot.caption.position = "plot"))
  expect_equal(
    text_at(s, "A caption", "x1"),
    6 * 96 - margin_px,
    tolerance = 0.01
  )
})

test_that("a title aligned with the panels wraps to their width", {
  long <- paste(rep("a fairly long title", 6), collapse = " ")
  s <- layout_scene(labs(banded(), title = long))
  pan <- scene_panel(s, "panel-1-1")
  tx <- drawn_text(s)
  title <- tx[grepl("fairly", tx$label), ]
  expect_match(title$label, "\n")
  expect_gte(title$x0, pan$x0 - 0.01)
  expect_lte(title$x1, pan$x1 + 0.01)
})

test_that("a composition cell's title aligns with the cell's panels", {
  a <- cars_by_cyl() |> labs(title = "Cell A", caption = "cap A")
  b <- cars_pts() |> labs(title = "Cell B")
  s <- layout_scene(hconcat(a, b))
  pn <- scene_panels(s)
  p1 <- pn[pn$name == "cell-1-panel-1-1", ]
  p2 <- pn[pn$name == "cell-2-panel-1-1", ]
  expect_equal(text_at(s, "Cell A", "x0"), p1$x0, tolerance = 0.01)
  expect_equal(text_at(s, "cap A", "x1"), p1$x1, tolerance = 0.01)
  expect_equal(text_at(s, "Cell B", "x0"), p2$x0, tolerance = 0.01)
})

test_that("the tag sits flush with the plot margin", {
  s <- layout_scene(labs(banded(), tag = "A"))
  margin_px <- 5.5 / 25.4 * 96
  expect_equal(text_at(s, "A", "x0"), margin_px, tolerance = 0.01)
  # the title keeps to the panels beside it
  pan <- scene_panel(s, "panel-1-1")
  expect_equal(text_at(s, "A title", "x0"), pan$x0, tolerance = 0.01)
})

test_that("a composition's title, caption and tags sit flush with its edges", {
  a <- cars_pts()
  b <- vplot(mtcars) |> mark_point(x = hp, y = mpg)
  cmp <- hconcat(a, b) |>
    compose_annotation(
      title = "Comp title",
      subtitle = "Comp sub",
      caption = "Comp cap",
      tag_levels = "A"
    )
  s <- layout_scene(cmp)
  margin_px <- 5.5 / 25.4 * 96
  page_px <- vellum::vl_convert(attr(s, "width"), "in") * 96
  # the title and subtitle flush left at the page margin, the caption
  # flush right
  expect_equal(text_at(s, "Comp title", "x0"), margin_px, tolerance = 0.01)
  expect_equal(text_at(s, "Comp sub", "x0"), margin_px, tolerance = 0.01)
  expect_equal(
    text_at(s, "Comp cap", "x1"),
    page_px - margin_px,
    tolerance = 0.01
  )
  # each tag flush with its cell's left edge: the first at the page margin,
  # both the same distance left of their cell's y axis
  pn <- scene_panels(s)
  axis_x0 <- function(cell) {
    pn$x0[grepl(paste0("^cell-", cell, "-axis-y"), pn$name)]
  }
  expect_equal(text_at(s, "A", "x0"), margin_px, tolerance = 0.01)
  expect_equal(
    axis_x0(2) - text_at(s, "B", "x0"),
    axis_x0(1) - text_at(s, "A", "x0"),
    tolerance = 0.01
  )
})
