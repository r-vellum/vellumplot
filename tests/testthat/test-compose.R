# Patchwork-style composition: alignment, guide collection, annotation/tagging,
# layout control, nesting, design/spanning, spacers and insets.

p_xy <- function(x = wt, y = mpg, ...) {
  vplot(mtcars) |> mark_point(x = {{ x }}, y = {{ y }}, ...)
}

test_that("a simple grid of single-panel plots is alignable", {
  a <- p_xy(wt, mpg)
  b <- p_xy(hp, mpg)
  expect_true(vellumplot:::.comp_alignable(hconcat(a, b)))
  # faceted / polar / nested fall back to the independent path
  fac <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~cyl)
  expect_false(vellumplot:::.comp_alignable(hconcat(a, fac)))
  expect_false(vellumplot:::.comp_alignable(hconcat(a, vconcat(a, b))))
})

test_that("panels sit on shared null tracks (so they align)", {
  # wide vs narrow y labels must not break alignment
  big <- transform(mtcars, mpg = mpg * 1e5)
  a <- vplot(big) |> mark_point(x = wt, y = mpg)
  b <- p_xy(hp, drat)
  comp <- hconcat(a, b)
  plans <- vellumplot:::.comp_plans(comp, ctx = NULL)$plans
  rt0 <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())
  glo <- vellumplot:::.composition_grid(plans, comp, rt0)
  rows <- vapply(glo$map, function(m) m$panel_row, integer(1))
  expect_equal(length(unique(rows)), 1L) # both panels in one row
  cols <- vapply(glo$map, function(m) m$panel_col, integer(1))
  expect_equal(length(unique(cols)), 2L) # distinct columns
})

test_that("identical legends collapse to one; keep leaves them per-plot", {
  a <- p_xy(wt, mpg, color = cyl)
  b <- p_xy(hp, mpg, color = cyl)
  rt0 <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())
  cc <- vellumplot:::.comp_plans(hconcat(a, b), ctx = NULL)
  expect_length(cc$guides, 1L)
  gc <- vellumplot:::.composition_grid(cc$plans, hconcat(a, b), rt0, cc$guides)
  expect_length(gc$figguides, 1L)
  expect_false(is.na(gc$figlegend_col))

  keep <- hconcat(a, b, guides = "keep")
  ck <- vellumplot:::.comp_plans(keep, ctx = NULL)
  expect_length(ck$guides, 0L)
  gk <- vellumplot:::.composition_grid(ck$plans, keep, rt0, ck$guides)
  expect_length(gk$figguides, 0L)
})

test_that("distinct legends are not collapsed", {
  a <- p_xy(wt, mpg, color = cyl)
  b <- p_xy(hp, mpg, color = gear)
  rt0 <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())
  cc <- vellumplot:::.comp_plans(hconcat(a, b), ctx = NULL)
  g <- vellumplot:::.composition_grid(cc$plans, hconcat(a, b), rt0, cc$guides)
  expect_length(g$figguides, 2L)
})

test_that("compose_annotation sets figure labels and tag spec", {
  a <- p_xy()
  b <- p_xy(hp, mpg)
  comp <- hconcat(a, b) |>
    compose_annotation(
      title = "T",
      subtitle = "S",
      caption = "C",
      tag_levels = "A"
    )
  expect_equal(comp@labels$title, "T")
  expect_equal(comp@labels$caption, "C")
  expect_equal(comp@tag$levels, "A")
  expect_error(compose_annotation(a, title = "x"), "PlotComposition")
})

test_that("auto-tag formatting covers the styles", {
  fmt <- function(n, lvl, ...) {
    vellumplot:::.format_tags(n, list(levels = lvl, ...))
  }
  expect_equal(fmt(3, "A"), c("A", "B", "C"))
  expect_equal(fmt(3, "a"), c("a", "b", "c"))
  expect_equal(fmt(3, "1"), c("1", "2", "3"))
  expect_equal(fmt(2, "i"), c("i", "ii"))
  expect_equal(fmt(2, "A", prefix = "(", suffix = ")"), c("(A)", "(B)"))
})

test_that("alphabetic auto-tags continue past 26 sub-plots (H28)", {
  fmt <- function(n, lvl) vellumplot:::.format_tags(n, list(levels = lvl))
  up <- fmt(28, "A")
  expect_identical(up[26:28], c("Z", "AA", "AB")) # no NA past 26
  expect_false(anyNA(up))
  lo <- fmt(27, "a")
  expect_identical(lo[26:27], c("z", "aa"))
})

test_that("widths/heights and byrow are stored and recycled", {
  a <- p_xy()
  comp <- concat(a, a, a, a, ncol = 2, widths = c(2, 1), byrow = FALSE)
  expect_equal(comp@widths, c(2, 1))
  expect_false(comp@byrow)
  expect_equal(vellumplot:::.size_weights(c(2, 1), 2), c(2, 1))
  expect_equal(vellumplot:::.size_weights(NULL, 3), c(1, 1, 1))
})

test_that("byrow controls cell order", {
  comp <- concat(p_xy(), p_xy(), p_xy(), p_xy(), ncol = 2, byrow = FALSE)
  # plot 2 should be row 2 col 1 when filling by column
  expect_equal(vellumplot:::.comp_cell(2, comp), list(r = 2L, c = 1L))
  comp2 <- concat(p_xy(), p_xy(), p_xy(), p_xy(), ncol = 2, byrow = TRUE)
  expect_equal(vellumplot:::.comp_cell(2, comp2), list(r = 1L, c = 2L))
})

test_that("design strings and area() lists parse to spanning areas", {
  d <- vellumplot:::.parse_design("AA\nBC", 3)
  expect_length(d, 3L)
  expect_equal(d[[1]], area(1, 1, 1, 2)) # A spans top row
  expect_equal(d[[2]], area(2, 1, 2, 1)) # B bottom-left
  expect_equal(d[[3]], area(2, 2, 2, 2)) # C bottom-right
  comp <- concat(p_xy(), p_xy(), p_xy(), design = "AA\nBC")
  expect_equal(c(comp@nrow, comp@ncol), c(2, 2))
})

test_that("malformed design geometry is rejected", {
  # area() requires t <= b and l <= r
  expect_error(area(2, 1, 1, 1), "t <= b")
  expect_error(area(1, 3, 1, 2), "l <= r")
  # a non-rectangular (L-shaped) letter can't be a spanning area
  expect_error(vellumplot:::.parse_design("AA\nA#", 1), "solid rectangle")
  # a valid solid rectangle still parses
  expect_length(vellumplot:::.parse_design("AA\nAA", 1), 1L)
})

test_that("plot_spacer and inset build the right objects", {
  expect_true(S7::S7_inherits(plot_spacer(), vellumplot:::Spacer))
  a <- p_xy()
  b <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
  ins <- inset(a, b, left = 0.5, bottom = 0.5)
  expect_true(S7::S7_inherits(ins, vellumplot:::PlotComposition))
  expect_length(ins@insets, 1L)
  expect_equal(ins@insets[[1]]$left, 0.5)
  expect_error(inset(a, b), NA) # default inset position is fine
})

test_that("theme() sets a composition's figure-level theme (H57)", {
  a <- p_xy(wt, mpg)
  b <- p_xy(hp, mpg)
  base <- hconcat(a, b) |> compose_annotation(title = "Fig")
  themed <- base |>
    theme(plot.title = element_text(size = 28, colour = "red"))
  # stored as the composition's own theme; the default (base) is untouched
  expect_false(is.null(themed@theme))
  expect_null(base@theme)
  # and the figure title band actually renders differently
  raster <- function(x) vellum::scene_raster(as_vellum_scene(x))
  expect_false(identical(raster(base), raster(themed)))
})

test_that("the full feature set renders without error", {
  a <- p_xy(wt, mpg, color = cyl)
  b <- p_xy(hp, mpg, color = cyl)
  c <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
  d <- p_xy(drat, qsec)
  render_ok <- function(x) {
    f <- local_tempfile(fileext = ".png")
    render_plot(x, f)
    expect_gt(file.info(f)$size, 0)
  }
  render_ok(hconcat(a, b)) # collected legend + alignment
  render_ok(
    concat(a, b, c, d, ncol = 2) |>
      compose_annotation(title = "fig", tag_levels = "A")
  )
  render_ok(concat(a, b, c, design = "AA\nBC")) # spanning
  render_ok(concat(a, plot_spacer(), plot_spacer(), b, ncol = 2)) # spacers
  render_ok(inset(a, c)) # inset
  render_ok(hconcat(a, vconcat(b, d))) # nesting (independent fallback)
  render_ok(wrap_plots(list(a, b, d), ncol = 3))
})

test_that("non-plot inputs are rejected with a clear error", {
  expect_error(concat(mtcars), "PlotSpec")
  expect_error(concat(p_xy(), 42), "Argument 2")
})

test_that("an aligned composition keeps the plot margin around its grid", {
  # VP-50: the first row's panels touched the top edge (py0 = 0) and the last
  # column's the right edge; the theme's plot.margin now frames the figure as
  # it frames a single plot.
  panels <- function(x) {
    p <- vellum::scene_model(vellum::as_vellum_scene(x))$panels
    p[grepl("panel-", p$name), , drop = FALSE]
  }
  p1 <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  single <- panels(p1)
  page_w <- p1@width * p1@dpi
  for (cmp in list(vconcat(p1, p1), hconcat(p1, p1))) {
    pc <- panels(cmp)
    expect_equal(min(pc$py0), single$py0, tolerance = 1e-4)
    expect_equal(
      cmp@width * cmp@dpi - max(pc$px1),
      page_w - single$px1,
      tolerance = 1e-4
    )
  }
})

test_that("a panel's meta says which gridlines it draws (VW-66)", {
  grid_meta <- function(x) {
    m <- vellum::scene_model(vellum::as_vellum_scene(x))$panels
    m$meta[grepl("panel-1-1$", m$name)]
  }
  a <- p_xy(wt, mpg)
  b <- p_xy(hp, mpg) |>
    theme(panel.grid = element_blank())
  c <- p_xy(hp, mpg) |>
    theme(
      panel.grid.minor.x = element_blank(),
      panel.grid.major.y = element_blank()
    )
  m <- grid_meta(hconcat(a, b, c))
  expect_identical(m[[1]]$scales$x$grid, list(major = TRUE, minor = TRUE))
  expect_identical(m[[2]]$scales$x$grid, list(major = FALSE, minor = FALSE))
  expect_identical(m[[2]]$scales$y$grid, list(major = FALSE, minor = FALSE))
  expect_identical(m[[3]]$scales$x$grid, list(major = TRUE, minor = FALSE))
  expect_identical(m[[3]]$scales$y$grid, list(major = FALSE, minor = TRUE))
  # a single plot too; a discrete axis has no minor gridlines
  d <- vplot(mtcars) |> mark_bar(x = factor(cyl), y = mpg, stat = "summary")
  s <- grid_meta(d)[[1]]$scales
  expect_false(s$x$grid$minor)
  expect_true(s$y$grid$minor)
})

test_that("an aligned composition draws each sub-plot's title, subtitle and caption (VP-119)", {
  # The aligned grid reserved rows for a cell's labs() bands but never drew
  # them, leaving a blank band where the title should be.
  svg_texts <- function(x) {
    s <- plot_svg(x)
    m <- regmatches(s, gregexpr("<text[^>]*>[^<]*</text>", s))[[1]]
    sub("^<text[^>]*>([^<]*)</text>$", "\\1", m)
  }
  a <- p_xy(wt, mpg) |>
    labs(title = "Alpha title", subtitle = "alpha sub", caption = "alpha cap")
  b <- p_xy(hp, mpg) |> labs(title = "Beta title")
  comp <- hconcat(a, b)
  expect_true(vellumplot:::.comp_alignable(comp))
  txt <- svg_texts(comp)
  expect_true(all(
    c("Alpha title", "alpha sub", "alpha cap", "Beta title") %in% txt
  ))
  # each title sits above its own panel, left-aligned to its own cell
  m <- vellum::scene_model(vellum::as_vellum_scene(comp))$panels
  s <- plot_svg(comp)
  title_x <- function(lbl) {
    t <- regmatches(s, regexpr(sprintf("<text[^>]*>%s</text>", lbl), s))
    x <- as.numeric(sub('.* x="([0-9.]+)".*', "\\1", t))
    tx <- as.numeric(sub(".*matrix\\(1 0 0 1 ([0-9.]+) .*", "\\1", t))
    x + tx
  }
  right_panel <- m[m$name == "cell-2-panel-1-1", ]
  expect_lt(title_x("Alpha title"), right_panel$px0)
  expect_gt(title_x("Beta title"), m$px1[m$name == "cell-1-panel-1-1"])
  # a figure-level title is still drawn alongside them
  txt2 <- svg_texts(comp |> compose_annotation(title = "Figure"))
  expect_true(all(c("Figure", "Alpha title", "Beta title") %in% txt2))
})
