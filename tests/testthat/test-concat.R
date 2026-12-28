# Patchwork-style composition: alignment, guide collection, annotation/tagging,
# layout control, nesting, design/spanning, spacers and insets.

p_xy <- function(x = wt, y = mpg, ...) {
  vplot(mtcars) |> mark_point(x = {{ x }}, y = {{ y }}, ...)
}

test_that("a simple grid of single-panel plots is alignable", {
  a <- p_xy(wt, mpg)
  b <- p_xy(hp, mpg)
  expect_true(vellumplot:::.comp_alignable(hconcat(a, b)))
  # a faceted cell whose panel rows differ and a nested composition take
  # blocks of the grid; a design falls back to the independent path
  fac <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~cyl, ncol = 2)
  expect_identical(
    vellumplot:::.comp_cell_modes(hconcat(a, fac)),
    c("aligned", "opaque")
  )
  expect_identical(
    vellumplot:::.comp_cell_modes(hconcat(a, vconcat(a, b))),
    c("aligned", "opaque")
  )
  expect_false(vellumplot:::.comp_alignable(concat(a, b, design = "AB")))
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

test_that("alphabetic auto-tags continue past 26 sub-plots", {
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

test_that("theme() sets a composition's figure-level theme", {
  a <- p_xy(wt, mpg)
  b <- p_xy(hp, mpg)
  base <- hconcat(a, b) |> compose_annotation(title = "Fig")
  themed <- base |>
    theme(plot.title = element_text(size = 28, colour = "red"))
  # stored as the composition's own theme; the default (base) is untouched
  expect_false(is.null(themed@theme))
  expect_null(base@theme)
  # and the figure title band actually renders differently
  raster <- function(x) vellum::vl_scene_raster(as_vellum_scene(x))
  expect_false(identical(raster(base), raster(themed)))
})

test_that("the full feature set renders without error", {
  a <- p_xy(wt, mpg, color = cyl)
  b <- p_xy(hp, mpg, color = cyl)
  c <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
  d <- p_xy(drat, qsec)
  render_ok <- function(x) {
    expect_renders(x)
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
  # The first row's panels must not touch the top edge (py0 = 0) nor the last
  # column's the right edge: the theme's plot.margin frames the figure as it
  # frames a single plot.
  panels <- function(x) {
    p <- vellum::vl_scene_model(vellum::as_vellum_scene(x))$panels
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

test_that("a panel's meta says which gridlines it draws", {
  grid_meta <- function(x) {
    m <- vellum::vl_scene_model(vellum::as_vellum_scene(x))$panels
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
  d <- vplot(mtcars) |> mark_bar(x = factor(cyl), y = mpg)
  s <- grid_meta(d)[[1]]$scales
  expect_false(s$x$grid$minor)
  expect_true(s$y$grid$minor)
})

test_that("an aligned composition draws each sub-plot's title, subtitle and caption", {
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
  m <- vellum::vl_scene_model(vellum::as_vellum_scene(comp))$panels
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

# Compositions laid out cell by cell (the independent path) and the
# hconcat() / vconcat() sizing arguments.

n_text <- function(svg, txt) {
  lengths(regmatches(
    svg,
    gregexpr(paste0(">", txt, "</text>"), svg, fixed = TRUE)
  ))
}

test_that("vconcat() takes heights and hconcat() takes widths", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  b <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 10)
  v <- vconcat(a, b, heights = c(3, 1))
  expect_identical(v@nrow, 2)
  expect_identical(v@ncol, 1)
  expect_identical(v@heights, c(3, 1))
  h <- hconcat(a, b, widths = c(2, 1))
  expect_identical(h@ncol, 2)
  expect_identical(h@widths, c(2, 1))
  # the page size goes to the composition, not into the grid
  s <- hconcat(a, b, width = 8, height = 3, dpi = 120)
  expect_identical(c(s@ncol, s@width, s@height, s@dpi), c(2, 8, 3, 120))
  expect_identical(vconcat(a, b, width = 5)@nrow, 2)
  # the panels follow the weights
  pan <- panels_of(v)
  ht <- pan$py1 - pan$py0
  expect_gt(ht[1] / ht[2], 2)
})

test_that("hconcat() / vconcat() reject non-plots and foreign arguments", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_error(hconcat(a, a, heights = c(3, 1)), "does not take")
  expect_error(vconcat(a, a, widths = c(3, 1)), "does not take")
  expect_error(vconcat(a, a, ncol = 2), "does not take")
  expect_error(vconcat(a, c(3, 1)), "Argument 2")
  expect_error(hconcat(a, "x"), "Argument 2")
})

test_that("concat() errors name the function the user called", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  call_of <- function(expr) {
    deparse(conditionCall(tryCatch(expr, error = function(e) e)))[1]
  }
  expect_match(call_of(hconcat(a, a, dpi = -1)), "^hconcat\\(")
  expect_match(call_of(vconcat(a, 3)), "^vconcat\\(")
  expect_match(
    call_of(wrap_plots(list(a, a), design = "AB\nA")),
    "^wrap_plots\\("
  )
  expect_match(call_of(concat(a, a, width = 0)), "^concat\\(")
  # the plots are not spliced into the call
  expect_lt(nchar(call_of(hconcat(a, a, dpi = -1))), 60)
})

test_that("widths and heights must be positive weights, one or one per track", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_error(concat(a, a, ncol = 2, widths = "a"), "positive numbers")
  expect_error(concat(a, a, ncol = 2, widths = c(1, NA)), "positive numbers")
  expect_error(concat(a, a, ncol = 2, widths = c(1, -1)), "positive numbers")
  expect_error(concat(a, a, ncol = 2, widths = c(1, Inf)), "positive numbers")
  expect_error(hconcat(a, a, widths = c(1, 2, 3)), "one per column")
  expect_error(vconcat(a, a, heights = c(1, 2, 3)), "one per row")
  expect_error(
    wrap_plots(list(a, a), ncol = 1, heights = numeric(0)),
    "positive"
  )
  expect_identical(concat(a, a, ncol = 2, widths = 2L)@widths, 2)
  expect_identical(vconcat(a, a, heights = c(3, 1))@heights, c(3, 1))
})

test_that("a non-aligned composition draws its title, subtitle and caption", {
  p3 <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 10)
  faceted <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~am, ncol = 1)
  plain <- concat(faceted, p3, design = "AB")
  comp <- plain |>
    compose_annotation(
      title = "FIGTITLE",
      subtitle = "FIGSUB",
      caption = "FIGCAP",
      tag_levels = "A"
    )
  expect_false(vellumplot:::.comp_alignable(comp))
  svg <- scene_svg_of(comp)
  for (txt in c("FIGTITLE", "FIGSUB", "FIGCAP", "A", "B")) {
    expect_identical(n_text(svg, txt), 1L, label = txt)
  }
  # the bands push the cells down and up
  pan <- panels_of(comp)
  base <- panels_of(plain)
  expect_identical(nrow(pan), nrow(base))
  expect_true(all(pan$py0 > base$py0 + 5))
  expect_lt(max(pan$py1), max(base$py1))
  # no annotation, no change
  expect_identical(
    vellum::vl_scene_svg(vellum::as_vellum_scene(plain)),
    vellum::vl_scene_svg(vellum::as_vellum_scene(
      concat(faceted, p3, design = "AB")
    ))
  )
})

test_that("a composition holding a nested one draws both titles", {
  p1 <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  p3 <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 10)
  inner <- concat(p1, p1, ncol = 2) |> compose_annotation(title = "INNER")
  outer <- concat(inner, p3, ncol = 1) |> compose_annotation(title = "OUTER")
  expect_identical(vellumplot:::.comp_cell_modes(outer), c("opaque", "aligned"))
  svg <- scene_svg_of(outer)
  expect_identical(n_text(svg, "OUTER"), 1L)
  expect_identical(n_text(svg, "INNER"), 1L)
  # a non-alignable nested composition draws its own title too
  fac <- p1 |> facet_wrap(~am)
  inner2 <- concat(fac, p3, design = "AB") |>
    compose_annotation(caption = "INCAP")
  expect_false(vellumplot:::.comp_alignable(inner2))
  svg2 <- scene_svg_of(concat(inner2, p3, ncol = 1))
  expect_identical(n_text(svg2, "INCAP"), 1L)
})

test_that("a non-aligned composition collects identical legends", {
  pc <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  fac <- pc |> facet_wrap(~am, ncol = 1)
  comp <- concat(fac, pc, design = "AB")
  expect_false(vellumplot:::.comp_alignable(comp))
  expect_identical(n_text(scene_svg_of(comp), "factor(cyl)"), 1L)
  keep <- concat(fac, pc, design = "AB", guides = "keep")
  expect_identical(n_text(scene_svg_of(keep), "factor(cyl)"), 2L)
  # the collected legend follows the composition's legend.position ...
  bottom <- comp |> theme(legend.position = "bottom")
  expect_identical(n_text(scene_svg_of(bottom), "factor(cyl)"), 1L)
  pb <- panels_of(bottom)
  pr <- panels_of(comp)
  # ... a row under the cells (wider, shorter panels than a right column)
  expect_gt(max(pb$px1), max(pr$px1))
  expect_lt(max(pb$py1), max(pr$py1))
  # and "none" drops it
  none <- comp |> theme(legend.position = "none")
  expect_identical(n_text(scene_svg_of(none), "factor(cyl)"), 0L)
})

test_that("legends inside a panel or beside each facet panel stay put", {
  pc <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  fac <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(gear)) |>
    facet_wrap(~am) |>
    resolve_scale(color = "independent")
  comp <- concat(fac, pc, ncol = 2)
  svg <- scene_svg_of(comp)
  # the per-panel legends stay beside their panels, one per facet panel
  expect_identical(n_text(svg, "factor(gear)"), 2L)
  expect_identical(n_text(svg, "factor(cyl)"), 1L)
  col <- vellumplot:::.comp_collect_independent(
    comp,
    vellumplot:::.resolve_theme(vellumplot:::.theme_default()),
    ctx = NULL
  )
  expect_length(col$figguides, 1L)
  # the faceted cell gives up nothing; the plain one its colour legend.
  # Both keep the build their legends were decided from, which they draw.
  expect_null(vellumplot:::.place_cell(col$place, 1L)$collected)
  expect_length(vellumplot:::.place_cell(col$place, 2L)$collected, 1L)
  expect_s3_class(
    vellumplot:::.place_cell(col$place, 1L)$build,
    "vellumplot_plot_build"
  )
})

test_that("a cell with inside and outside legends gives up only the outside ones", {
  pc <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  fac <- pc |> facet_wrap(~am)
  mix <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), size = hp) |>
    guides(size = guide_legend(position = "inside"))
  svg <- scene_svg_of(concat(fac, mix, ncol = 2))
  # one collected colour legend, the size legend still inside its panel
  expect_identical(n_text(svg, "factor(cyl)"), 1L)
  expect_identical(n_text(svg, "hp"), 1L)
  # as in the aligned layout
  al <- scene_svg_of(concat(pc, mix, ncol = 2))
  expect_identical(n_text(al, "factor(cyl)"), 1L)
  expect_identical(n_text(al, "hp"), 1L)
})

test_that("the collected legend keys its swatches for interactive cells", {
  d <- mtcars
  d$id <- rownames(d)
  a <- vplot(d) |>
    mark_point(x = wt, y = mpg, data_id = id, color = factor(cyl)) |>
    select_point("s")
  b <- vplot(d) |>
    mark_point(x = hp, y = qsec, data_id = id, color = factor(cyl))
  swatches <- function(x) {
    el <- vellum::vl_scene_model(vellum::as_vellum_scene(x))$elements
    sort(el$key[!is.na(el$key) & startsWith(el$key, "legend:color:")])
  }
  want <- paste0("legend:color:", c(4, 6, 8))
  # independent (a faceted cell) and aligned layouts alike, one per level
  expect_identical(swatches(hconcat(a |> facet_wrap(~am), b)), want)
  expect_identical(swatches(hconcat(a, b)), want)
  # a non-interactive figure keys none
  plain <- vplot(d) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  expect_length(swatches(hconcat(plain |> facet_wrap(~am), plain)), 0L)
})

test_that("a figure band takes the cells' margin on its side", {
  # (breaks clear of the panel's top edge, whose tick label would overhang it)
  p1 <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(breaks = c(15, 20, 25, 30))
  gap <- function(design) {
    base <- concat(p1, p1, ncol = 2, design = design)
    comp <- base |> compose_annotation(title = "Title", caption = "cap")
    b <- panels_of(base)
    t <- panels_of(comp)
    c(top = t$py0[1] - b$py0[1], bottom = b$py1[1] - t$py1[1])
  }
  aligned <- gap(NULL)
  indep <- gap("AB")
  expect_false(vellumplot:::.comp_alignable(concat(p1, p1, design = "AB")))
  # the bands cost the same room in both layouts (to within a pixel)
  expect_equal(indep, aligned, tolerance = 1.5 / 50)
})

test_that("a nested composition next to a figure band drops its margin there", {
  # (breaks clear of the panel's top edge, whose tick label would overhang it)
  p1 <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(breaks = c(15, 20, 25, 30))
  p3 <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 10)
  ann <- function(x) compose_annotation(x, title = "Title", caption = "cap")
  edges <- function(first, last) {
    top <- panels_of(ann(concat(first, p3, ncol = 1)))
    bottom <- panels_of(ann(concat(p3, last, ncol = 1)))
    c(top = min(top$py0), bottom = max(bottom$py1))
  }
  # a plot cell there: the band's margin row alone separates it
  ref <- edges(p1, p1)
  # an aligned nested composition, and one laid out cell by cell
  aligned <- concat(p1, p1, ncol = 2)
  indep <- concat(p1, p1 |> facet_wrap(~am, ncol = 1), design = "AB")
  expect_true(vellumplot:::.comp_alignable(aligned))
  expect_false(vellumplot:::.comp_alignable(indep))
  expect_equal(edges(aligned, aligned), ref, tolerance = 1.5 / 600)
  expect_equal(edges(indep, indep), ref, tolerance = 1.5 / 600)
  # with a title of its own, the nested composition drops its outer margin
  # row above that title: it starts where the plot cell's title band would
  titled <- indep |> compose_annotation(title = "inner")
  plain <- edges(indep, indep)
  got <- edges(titled, titled)
  # its title band only (about 29 px; with its margin row too, 50 px)
  expect_lt(got[["top"]] - plain[["top"]], 40)
  expect_equal(got[["bottom"]], plain[["bottom"]], tolerance = 1.5 / 600)
})

test_that("end tick labels overhang into a figure band alike in every layout", {
  # (the top and bottom breaks sit on the panel's edges: their labels
  # overhang them)
  p1 <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(
      breaks = c(10, 20, 30, 35),
      limits = c(10, 35),
      expand = c(0, 0)
    )
  p3 <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 10)
  ann <- function(x) compose_annotation(x, title = "Title", caption = "cap")
  top <- function(x) min(panels_of(ann(x))$py0)
  # a plot cell: the same panel top in an aligned and an independent row
  expect_equal(
    top(concat(p1, p1, ncol = 2, design = "AB")),
    top(concat(p1, p1, ncol = 2)),
    tolerance = 0.5 / 50
  )
  # a nested composition next to its parent's band, aligned or laid out
  # cell by cell, as a plot cell there
  ref <- top(concat(p1, p3, ncol = 1))
  aligned <- concat(p1, p1, ncol = 2)
  indep <- concat(p1, p1 |> facet_wrap(~am, ncol = 1), ncol = 2)
  expect_equal(top(concat(aligned, p3, ncol = 1)), ref, tolerance = 0.5 / 50)
  expect_equal(top(concat(indep, p3, ncol = 1)), ref, tolerance = 0.5 / 50)
})

test_that("aligned compositions leave fixed-aspect cells unstretched", {
  sets <- list(A = 1:10, B = 5:15)
  v <- vvenn(sets)
  expect_false(vellumplot:::.comp_alignable(hconcat(v, v)))
  pan <- panels_of(hconcat(v, v, height = 3))
  w <- pan$px1 - pan$px0
  h <- pan$py1 - pan$py0
  expect_equal(w, h, tolerance = 0.01)
  # coord_fixed() and a theme aspect.ratio lock the aspect too
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_true(vellumplot:::.comp_alignable(hconcat(a, a)))
  expect_identical(
    vellumplot:::.comp_cell_modes(hconcat(a, a |> coord_fixed())),
    c("aligned", "opaque")
  )
  sq <- a |> theme(aspect.ratio = 1)
  expect_identical(
    vellumplot:::.comp_cell_modes(hconcat(a, sq)),
    c("aligned", "opaque")
  )
  pan <- panels_of(hconcat(a, sq, height = 3))
  pan <- pan[pan$name == "cell-2-panel-1-1", ]
  expect_equal(pan$px1 - pan$px0, pan$py1 - pan$py0, tolerance = 0.01)
})

test_that("a single-plot composition keeps its legend in its cell", {
  pc <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  mini <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
  comp <- inset(pc, mini, left = 0.5, bottom = 0.5, right = 1, top = 1)
  col <- vellumplot:::.comp_collect_independent(
    comp,
    vellumplot:::.resolve_theme(vellumplot:::.theme_default()),
    ctx = NULL
  )
  expect_length(col$figguides, 0L)
  expect_length(Filter(Negate(is.null), col$place$cells), 0L)
})

test_that("the collected legend sits as far from the cells in both layouts", {
  # (breaks clear of the panel's top edge, whose tick label would overhang it)
  p1 <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(breaks = c(15, 20, 25, 30))
  pc <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    scale_y_continuous(breaks = c(15, 20, 25, 30))
  pc2 <- pc |> facet_wrap(~am)
  # the gap between cell 1's panel (the same plot in both layouts) and the
  # nearest legend element on `side`. Below, the x axis sits between them,
  # so compare the bottom cell's panel edge (the same plot, on the same page)
  gap <- function(x, side) {
    s <- vellum::vl_scene_model(vellum::as_vellum_scene(
      x |> theme(legend.position = side)
    ))
    pn <- s$panels[grepl("panel", s$panels$name), ]
    p <- pn[startsWith(pn$name, "cell-1"), ]
    e <- s$elements
    switch(
      side,
      top = min(p$py0) - max(e$y1[e$y1 <= min(pn$py0) + 1e-6]),
      left = min(p$px0) - max(e$x1[e$x1 <= min(pn$px0) + 1e-6]),
      right = min(e$x0[e$x0 >= max(pn$px1) - 1e-6]) - max(p$px1),
      bottom = -max(pn$py1[startsWith(pn$name, "cell-2")])
    )
  }
  for (side in c("top", "bottom", "left", "right")) {
    # below, p1 is the bottom cell, next to the legend
    aligned <- if (side == "bottom") {
      concat(pc, p1, ncol = 1)
    } else {
      concat(p1, pc, ncol = 1)
    }
    indep <- if (side == "bottom") {
      concat(pc2, p1, design = "A\nB")
    } else {
      concat(p1, pc2, design = "A\nB")
    }
    expect_false(vellumplot:::.comp_alignable(indep))
    # text metrics, and so the two gaps, can differ by a few 1e-5 mm between
    # systemfonts and textshaping versions; 1e-3 mm is far below anything
    # visible
    expect_lt(abs(gap(indep, side) - gap(aligned, side)), 1e-3)
  }
})

test_that("two legends of one series share their swatch keys", {
  d <- mtcars
  d$id <- rownames(d)
  a <- vplot(d) |>
    mark_point(x = wt, y = mpg, data_id = id, color = factor(cyl)) |>
    select_point("s")
  # (the outer composition keeps its guides, so each nested one draws its
  # own collected legend)
  el <- vellum::vl_scene_model(vellum::as_vellum_scene(
    vconcat(
      hconcat(a, a, guides = "collect"),
      hconcat(a, a, guides = "collect"),
      guides = "keep"
    )
  ))$elements
  sw <- el[!is.na(el$key) & startsWith(el$key, "legend:"), ]
  # one swatch per level in each nested composition's legend, keyed by the
  # series, so a host drives both legends as one
  expect_identical(
    sort(sw$key),
    sort(rep(paste0("legend:color:", c(4, 6, 8)), 2))
  )
  expect_identical(
    vapply(sw$meta, function(m) m$legend_for, ""),
    sub("^legend:", "", sw$key)
  )
})

test_that("a collecting composition takes its nested ones' legends", {
  pc <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  ps <- vplot(mtcars) |> mark_point(x = wt, y = mpg, shape = factor(gear))
  titles <- function(x) {
    js <- as.character(jsonlite::toJSON(
      vellum::vl_as_scene_spec(vellum::as_vellum_scene(x)),
      auto_unbox = TRUE
    ))
    c(
      cyl = lengths(regmatches(js, gregexpr("factor(cyl)", js, fixed = TRUE))),
      gear = lengths(regmatches(js, gregexpr("factor(gear)", js, fixed = TRUE)))
    )
  }
  # independent nested (a facet), aligned nested, and one nested deeper:
  # one legend, the outer one; before, the nested composition drew its own
  # identical one too
  expect_equal(
    titles(vconcat(hconcat(pc, pc |> facet_wrap(~am)), pc))[["cyl"]],
    1L
  )
  expect_equal(
    titles(vconcat(hconcat(pc, pc), pc |> facet_wrap(~am)))[["cyl"]],
    1L
  )
  expect_equal(
    titles(vconcat(hconcat(vconcat(pc, ps), pc |> facet_wrap(~am)), pc)),
    c(cyl = 1L, gear = 1L)
  )
  # the pooled legend holds the nested composition's guides too
  expect_equal(
    titles(vconcat(hconcat(pc, ps |> facet_wrap(~am)), pc)),
    c(cyl = 1L, gear = 1L)
  )
  # a nested composition keeping its guides keeps them (two cells' legends,
  # plus the outer cell's, collected)
  expect_equal(
    titles(vconcat(hconcat(pc, pc |> facet_wrap(~am), guides = "keep"), pc))[[
      "cyl"
    ]],
    3L
  )
  # a nested composition dropping its legend (`legend.position = "none"`)
  # gives up no guides: they do not come back in the outer legend
  expect_equal(
    titles(vconcat(
      theme(hconcat(pc, pc |> facet_wrap(~am)), legend.position = "none"),
      ps
    )),
    c(cyl = 0L, gear = 1L)
  )
  expect_equal(
    titles(vconcat(theme(hconcat(pc, ps), legend.position = "none"), pc)),
    c(cyl = 1L, gear = 0L)
  )
  # an outer composition keeping its guides leaves the nested one its own
  expect_equal(
    titles(vconcat(hconcat(pc, pc |> facet_wrap(~am)), pc, guides = "keep"))[[
      "cyl"
    ]],
    2L
  )
})

test_that("a nested single-plot inset gives its legend up", {
  pc <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  ps <- vplot(mtcars) |> mark_point(x = wt, y = mpg, shape = factor(gear))
  titles <- function(x) {
    js <- as.character(jsonlite::toJSON(
      # (the default inset box is too narrow for its y axis)
      vellum::vl_as_scene_spec(suppressWarnings(vellum::as_vellum_scene(x))),
      auto_unbox = TRUE
    ))
    c(
      cyl = lengths(regmatches(js, gregexpr("factor(cyl)", js, fixed = TRUE))),
      gear = lengths(regmatches(js, gregexpr("factor(gear)", js, fixed = TRUE)))
    )
  }
  # one cyl legend (the outer one); before, the inset's base kept its own
  expect_equal(
    titles(vconcat(inset(pc, ps), pc |> facet_wrap(~am)))[["cyl"]],
    1L
  )
  expect_equal(titles(hconcat(inset(pc, ps), pc))[["cyl"]], 1L)
  # the inset plot keeps its own legend (on a box wide enough for it: on
  # the default box it leaves the legend out on some fonts)
  expect_equal(
    titles(vconcat(
      inset(pc, ps, left = 0.3, bottom = 0.3),
      pc |> facet_wrap(~am)
    ))[["gear"]],
    1L
  )
  up <- vellumplot:::.comp_collect_up(inset(pc, ps), ctx = NULL)
  expect_true(up$place$up)
  expect_length(up$guides, 1L)
  expect_gt(length(vellumplot:::.place_cell(up$place, 1L)$collected), 0L)
  # an outer composition keeping its guides leaves it its legend
  expect_equal(
    titles(vconcat(
      inset(pc, ps),
      pc |> facet_wrap(~am),
      guides = "keep"
    ))[["cyl"]],
    2L
  )
})

test_that("a collected nested composition is planned once", {
  pc <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  # aligned: the plans made to pool its legend are kept for drawing it
  up <- vellumplot:::.comp_collect_up(hconcat(pc, pc), ctx = NULL)
  expect_true(up$place$up)
  expect_length(up$place$plans, 2L)
  # independent: its cells are placed once; drawing it collects nothing more
  comp <- concat(pc, pc |> facet_wrap(~am, ncol = 1), design = "AB")
  up <- vellumplot:::.comp_collect_up(comp, ctx = NULL)
  expect_true(all(vapply(
    seq_along(comp@plots),
    function(i) length(vellumplot:::.place_cell(up$place, i)$collected) > 0L,
    NA
  )))
  again <- vellumplot:::.comp_collect_independent(
    comp,
    list(),
    place = up$place,
    ctx = NULL
  )
  expect_identical(again$place, up$place)
  expect_length(again$figguides, 0L)
})

# inset(align_to =) sets what an inset's fractions are of: "panel" (the
# default) measures them in the base plot's panel area, "plot" in the plot
# without its title / subtitle / caption, and "full" in the whole cell.

align_base <- function() {
  vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    labs(title = "Title", subtitle = "Subtitle", caption = "Caption")
}
align_guest <- function() {
  vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
}

# the inset's box in device px (x0, x1, y0, y1; y down): the guest's
# plot.background rect, which fills its viewport (drawn after the base plot's,
# or before it for an inset behind the plot); scoped by cell / inset
# ("cell-1-inset-1-plot-background")
inset_box_px <- function(s, behind = FALSE) {
  m <- vellum::vl_scene_model(s)$elements
  r <- m[m$mark == "rect" & grepl("(^|-)plot-background$", m$panel), ]
  r <- r[if (behind) 1L else nrow(r), ]
  c(x0 = r$x0, x1 = r$x1, y0 = r$y0, y1 = r$y1)
}
model_box <- function(s, name) {
  m <- vellum::vl_scene_model(s)$panels
  r <- m[m$name == name, ]
  c(x0 = r$px0, x1 = r$px1, y0 = r$py0, y1 = r$py1)
}

test_that("align_to = 'panel' (the default) spans the base panel", {
  base <- align_base()
  pan <- model_box(vellum::as_vellum_scene(base), "panel-1-1")
  s <- vellum::as_vellum_scene(
    inset(base, align_guest(), left = 0, bottom = 0, right = 1, top = 1)
  )
  expect_equal(inset_box_px(s), pan, tolerance = 1e-3)
  # fractions are of the panel: the right half, top quarter
  # (a quarter-high inset leaves out its x title with a warning)
  s2 <- suppressWarnings(vellum::as_vellum_scene(
    inset(base, align_guest(), left = 0.5, bottom = 0.75, right = 1, top = 1)
  ))
  b <- inset_box_px(s2)
  w <- pan[["x1"]] - pan[["x0"]]
  h <- pan[["y1"]] - pan[["y0"]]
  expect_equal(b[["x0"]], pan[["x0"]] + 0.5 * w, tolerance = 1e-3)
  expect_equal(b[["x1"]], pan[["x1"]], tolerance = 1e-3)
  expect_equal(b[["y0"]], pan[["y0"]], tolerance = 1e-3)
  expect_equal(b[["y1"]], pan[["y0"]] + 0.25 * h, tolerance = 1e-3)
})

test_that("align_to = 'plot' leaves out the title, subtitle and caption", {
  base <- align_base()
  s0 <- vellum::as_vellum_scene(base)
  s <- vellum::as_vellum_scene(
    inset(base, align_guest(), 0, 0, 1, 1, align_to = "plot")
  )
  b <- inset_box_px(s)
  px <- s@dpi / 25.4
  m <- 5.5 * 25.4 / 72.27 * px # theme_grey plot.margin, 5.5 pt
  # full width inside the margin, legend included
  expect_equal(b[["x0"]], m, tolerance = 1e-3)
  expect_equal(b[["x1"]], 6 * s@dpi - m, tolerance = 1e-3)
  expect_gte(b[["x1"]], model_box(s0, "legend")[["x1"]] - 0.01)
  # below the subtitle and above the caption, axes included
  # below the subtitle band and above the caption band
  lay <- .plan_plot(base, ctx = NULL)$lay
  band <- function(i) vellum::vl_convert(lay$heights[i], "mm") * px
  expect_equal(
    b[["y0"]],
    m + band(lay$title_row) + band(lay$subtitle_row),
    tolerance = 1e-3
  )
  expect_equal(
    b[["y1"]],
    4 * s@dpi - m - band(lay$caption_row),
    tolerance = 1e-3
  )
  pan <- model_box(s0, "panel-1-1")
  expect_lt(b[["x0"]], pan[["x0"]])
  expect_gt(b[["y1"]], pan[["y1"]])
})

test_that("align_to = 'full' spans the whole base cell", {
  s <- vellum::as_vellum_scene(
    inset(align_base(), align_guest(), 0, 0, 1, 1, align_to = "full")
  )
  expect_equal(
    unname(inset_box_px(s)),
    c(0, 6 * s@dpi, 0, 4 * s@dpi),
    tolerance = 1e-3
  )
})

test_that("align_to = 'panel' spans every panel of a faceted plot", {
  base <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~cyl, ncol = 2)
  m <- vellum::vl_scene_model(vellum::as_vellum_scene(base))$panels
  pn <- m[grepl("^panel-", m$name), ]
  s <- vellum::as_vellum_scene(inset(base, align_guest(), 0, 0, 1, 1))
  expect_equal(
    unname(inset_box_px(s)),
    c(min(pn$px0), max(pn$px1), min(pn$py0), max(pn$py1)),
    tolerance = 1e-3
  )
})

test_that("an inset behind the base plot is aligned too", {
  base <- align_base()
  pan <- model_box(vellum::as_vellum_scene(base), "panel-1-1")
  s <- vellum::as_vellum_scene(
    inset(base, align_guest(), 0, 0, 1, 1, on_top = FALSE)
  )
  expect_equal(inset_box_px(s, behind = TRUE), pan, tolerance = 1e-3)
})

test_that("a fixed-aspect inset fits inside the panel area", {
  tall <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    coord_fixed(ratio = 0.5) |>
    theme_void()
  base <- align_base()
  pan <- model_box(vellum::as_vellum_scene(base), "panel-1-1")
  s <- vellum::as_vellum_scene(inset(base, tall, 0.5, 0, 1, 1))
  b <- inset_box_px(s)
  # tall content in a wide box: the full panel height, narrowed from the left
  expect_equal(b[["y0"]], pan[["y0"]], tolerance = 1e-3)
  expect_equal(b[["y1"]], pan[["y1"]], tolerance = 1e-3)
  expect_equal(b[["x1"]], pan[["x1"]], tolerance = 1e-3)
  expect_lt(b[["x1"]] - b[["x0"]], 0.5 * (pan[["x1"]] - pan[["x0"]]))
})

test_that("a composition of several plots places insets in the whole figure", {
  comp <- hconcat(align_base(), align_guest())
  s <- vellum::as_vellum_scene(inset(comp, align_guest(), 0, 0, 0.5, 0.5))
  b <- inset_box_px(s)
  expect_equal(
    unname(b),
    c(
      0,
      0.5 * comp@width * s@dpi,
      0.5 * comp@height * s@dpi,
      comp@height * s@dpi
    ),
    tolerance = 1e-3
  )
})

# A fixed-aspect plot placed with inset() / vellum::vl_scene_inset() shrinks the
# inset box to the plot's own shape, rather than keeping the full box and
# framing its letterboxed panel with empty bands.

inset_panel <- function(x) {
  m <- vellum::vl_scene_model(vellum::as_vellum_scene(x))$panels
  # the inset's panel, named with its scope
  m[m$name == "cell-1-inset-1-panel-1-1", ]
}

test_that("an aspect-locked plot declares its content box for vl_scene_inset()", {
  fixed <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    coord_fixed(ratio = 0.2)
  cf <- attr(vellum::as_vellum_scene(fixed), "vellum_content_fit")
  expect_length(cf, 4L)
  expect_true(all(is.finite(cf)))
  # the null weights are the panel's data spans (x-range : ratio * y-range)
  expect_gt(cf[3], 0)
  expect_gt(cf[4], 0)
  free <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_null(attr(vellum::as_vellum_scene(free), "vellum_content_fit"))
})

test_that("inset() fits a fixed-aspect plot to its box, keeping the near edges", {
  base <- vplot(mtcars) |> mark_point(x = hp, y = qsec)
  # a wide box for a tall plot: the box narrows, keeping its right edge
  tall <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    coord_fixed(ratio = 0.5) |>
    theme(
      axis.text = element_blank(),
      axis.title = element_blank(),
      axis.ticks = element_blank()
    )
  comp <- inset(
    base,
    tall,
    left = 0.3,
    bottom = 0.5,
    right = 0.98,
    top = 0.98,
    align_to = "full"
  )
  s <- vellum::as_vellum_scene(comp)
  dpi <- s@dpi
  W <- 6 * dpi
  H <- 4 * dpi
  margin_px <- 5.5 / 25.4 * dpi
  p <- inset_panel(comp)
  # the panel reaches the box's right edge less the plot margin ...
  expect_equal(p$px1, 0.98 * W - margin_px, tolerance = 1.5)
  # ... and fills the box's height, so its aspect is the locked one
  expect_equal(p$py0, (1 - 0.98) * H + margin_px, tolerance = 1.5)
  asp <- (p$px1 - p$px0) / (p$py1 - p$py0)
  dx <- diff(range(p$xscale_lo, p$xscale_hi))
  dy <- diff(range(p$yscale_lo, p$yscale_hi))
  expect_equal(asp, dx / (0.5 * dy), tolerance = 0.01)
  # a free-aspect inset keeps the whole box
  free <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  q <- inset_panel(inset(
    base,
    free,
    left = 0.3,
    bottom = 0.5,
    right = 0.98,
    top = 0.98,
    align_to = "full"
  ))
  expect_gt(q$px1 - q$px0, 2 * (p$px1 - p$px0))
})

test_that("inset() fits a coord_sf() map and passes a shadow on", {
  skip_if_not_installed("sf")
  nc <- sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
  map <- vplot(nc) |> mark_sf() |> coord_sf() |> theme_void()
  base <- vplot(mtcars) |> mark_point(x = hp, y = qsec)
  comp <- inset(
    base,
    map,
    left = 0.5,
    bottom = 0.5,
    right = 0.98,
    top = 0.98,
    align_to = "full",
    shadow = vellum::vl_shadow(dx = 2, dy = 2, blur = 4)
  )
  s <- vellum::as_vellum_scene(comp)
  box <- vellum::vl_why_size(s, "cell-1-inset-1")
  # NC is wide: the box keeps its full width (0.48 * 6 in) and gets shorter
  expect_equal(box$width_mm, 0.48 * 6 * 25.4, tolerance = 0.01)
  expect_lt(box$height_mm, 0.48 * 4 * 25.4 - 5)
  expect_no_error(vellum::vl_scene_raster(s))
})

test_that("vellum::vl_scene_inset() fits a fixed-aspect vellumplot guest", {
  skip_if_not("fit" %in% names(formals(vellum::vl_scene_inset)))
  host <- vellum::vl_scene(6, 4)
  guest <- vplot(mtcars, width = 1.72, height = 1.72) |>
    mark_point(x = wt, y = mpg) |>
    coord_fixed(ratio = 0.02)
  # the 0.02 lock squeezes the guest's panel to a sliver: the solve reads the
  # lock and warns
  expect_warning(
    s <- vellum::vl_scene_inset(
      host,
      guest,
      x = 0.5,
      y = 0.5,
      width = 0.5,
      height = 0.5
    ),
    "almost no room"
  )
  vp <- vellum:::.node_children(vellum:::.materialize(s))[[1]]@vp
  npc <- function(u) vctrs_field(u, "value")
  # wide content (x-range 3.9 vs 0.02 * 23.5): the region keeps its width only
  expect_equal(npc(vp@width), 0.5)
  expect_lt(npc(vp@height), 0.5)
})

# Themes + concat composition.

test_that("hconcat/vconcat/concat build a composition grid", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  b <- vplot(mtcars) |> mark_point(x = hp, y = mpg)
  h <- hconcat(a, b)
  expect_true(S7::S7_inherits(h, vellumplot:::PlotComposition))
  expect_equal(c(h@nrow, h@ncol), c(1, 2))
  expect_equal(c(vconcat(a, b)@nrow, vconcat(a, b)@ncol), c(2, 1))
  g <- concat(a, b, a, ncol = 2)
  expect_equal(c(g@nrow, g@ncol), c(2, 2)) # 3 plots wrap to 2x2
})

test_that("concat() and wrap_plots() default to patchwork's grid", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  dims <- function(n) {
    g <- wrap_plots(rep(list(a), n))
    c(g@nrow, g@ncol)
  }
  # patchwork 1.3.2: wrap_plots() of n plots, rows x columns
  expected <- list(
    c(1, 1),
    c(1, 2),
    c(1, 3),
    c(2, 2),
    c(2, 3),
    c(2, 3),
    c(3, 3),
    c(3, 3),
    c(3, 3),
    c(3, 4),
    c(3, 4),
    c(3, 4)
  )
  for (n in seq_along(expected)) {
    expect_equal(dims(n), expected[[n]], info = paste(n, "plots"))
  }
  g <- concat(a, a, a)
  expect_equal(c(g@nrow, g@ncol), c(1, 3))
})

test_that("composition page size scales with the grid", {
  a <- vplot(mtcars, width = 4, height = 3) |> mark_point(x = wt, y = mpg)
  h <- hconcat(a, a)
  expect_equal(h@width, 8)
  expect_equal(h@height, 3)
})

test_that("a composition renders and render_plot rejects non-plots", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  b <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
  expect_renders(hconcat(a, b))
  expect_error(render_plot(mtcars, f), "PlotSpec")
})

# Serialization / interop robustness.

test_that("wrap_plots splices a named list positionally", {
  ps <- list(
    ncol = vplot(mtcars) |> mark_point(x = wt, y = mpg),
    a = vplot(mtcars) |> mark_point(x = hp, y = mpg)
  )
  # The element named "ncol" must be a sub-plot, not bound to the ncol argument.
  comp <- wrap_plots(ps, ncol = 1)
  expect_length(comp@plots, 2L)
})

test_that("a design list with a malformed area errors clearly", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  b <- vplot(mtcars) |> mark_point(x = hp, y = mpg)
  expect_error(
    concat(a, b, design = list(area(1, 1, 1, 1), list(t = 1, l = 1))),
    "area"
  )
})

# Composition nesting, insets and design layout guards.

test_that("a composition nesting a faceted sub-plot renders all panels", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  fac <- a |> facet_wrap(~cyl)
  comp <- hconcat(a, vconcat(a, fac))
  expect_identical(vellumplot:::.comp_cell_modes(comp), c("aligned", "opaque"))
  expect_renders(comp)
})

test_that("an inset drawn below the base still renders", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  b <- vplot(mtcars) |> mark_point(x = hp, y = mpg)
  expect_renders(inset(a, b, on_top = FALSE))
})

test_that("ragged and mis-counted design layouts error clearly", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  b <- vplot(mtcars) |> mark_point(x = hp, y = mpg)
  expect_error(concat(a, b, design = "AAB\nCC"), "same width")
  expect_error(concat(a, b, design = "AB\nCD"), "one area per plot")
})

# Input validation turns cryptic low-level failures / silent misbehaviour
# into clear errors.

# --- area() rejects non-numeric / non-integer cell indices -------------

test_that("area() gives a clear error for a non-numeric cell index", {
  expect_error(area("a", 1), "positive integer")
  expect_error(area(1, 1, b = 2.5), "positive integer")
  expect_error(area(0, 1), "positive integer")
})

test_that("valid area() still builds", {
  expect_equal(area(1, 1, 2, 3), list(t = 1, l = 1, b = 2, r = 3))
})

test_that("a collected nested size legend below the cells keeps to the page as a plain one does", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, size = hp) |>
    scale_size(range = c(2, 12))
  nested <- p |> guides(size = guide_legend(nested = TRUE))
  for (w in c(3, 5)) {
    comp <- function(a) {
      hconcat(a, a, guides = "collect", width = w, height = 4) |>
        theme(legend.position = "bottom")
    }
    s_plain <- layout_scene(comp(p))
    s_nested <- layout_scene(comp(nested))
    expect_length(off_page(s_nested, w, 4), 0L)
    # drawn below the cells as plain size keys, it wraps, fits or goes as
    # the plain legend does
    expect_identical(
      "hp" %in% drawn_text(s_nested)$label,
      "hp" %in% drawn_text(s_plain)$label
    )
  }
})

test_that("compose_annotation(alt =) sets the composition's alt text", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  b <- vplot(mtcars) |> mark_point(x = hp, y = mpg)
  txt <- "Two scatter plots: mpg falls with weight and with power."
  comp <- hconcat(a, b) |> compose_annotation(title = "Fuel", alt = txt)
  expect_identical(plot_alt(comp), txt)
  svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(comp))
  expect_match(svg, paste0("<desc[^>]*>", txt, "</desc>"))
  # the title it was given with still draws; a later call keeps the alt text
  expect_identical(comp@labels$title, "Fuel")
  later <- comp |> compose_annotation(caption = "Source: mtcars")
  expect_identical(plot_alt(later), txt)
  # without one, the generated summary stands
  expect_match(plot_alt(hconcat(a, b)), "composition of 2 plots", fixed = TRUE)
  expect_snapshot(error = TRUE, {
    compose_annotation(hconcat(a, b), alt = c("a", "b"))
    compose_annotation(hconcat(a, b), alt = quote(x^2))
  })
})

test_that("only a plot that may draw a date or time axis counts as one for its breaks' fit", {
  days <- data.frame(
    d = as.Date("2000-01-01") + 0:9,
    t = as.POSIXct("2000-01-01", tz = "UTC") + 0:9 * 3600,
    v = 1:10,
    g = letters[1:10]
  )
  may <- vellumplot:::.may_time_axis
  expect_false(may(vplot(days) |> mark_point(x = v, y = v)))
  expect_false(may(vplot(days) |> mark_bar(x = g, y = v)))
  expect_true(may(vplot(days) |> mark_line(x = d, y = v)))
  expect_true(may(vplot(days) |> mark_line(x = v, y = t)))
  # (an expression is not known before the plot is built)
  expect_true(may(vplot(days) |> mark_line(x = as.Date(v), y = v)))
  expect_true(
    may(vplot(days) |> mark_point(x = v, y = v) |> scale_x_date())
  )
  # a layer's own data counts, and a constant date
  expect_true(
    may(
      vplot(days) |>
        mark_point(x = v, y = v) |>
        mark_line(data = days, x = d, y = v)
    )
  )
  expect_true(
    may(
      vplot(days) |>
        mark_point(x = v, y = v) |>
        mark_rule(xintercept = as.Date("2000-01-05"))
    )
  )
})

test_that("an aligned composition fits its cells' date breaks to the panel width its grid gives them", {
  days <- data.frame(d = as.Date("2000-01-01") + 0:59, v = sin(1:60 / 5))
  p <- vplot(days) |> mark_line(x = d, y = v)
  labels_for <- function(len) {
    local_mocked_bindings(.axis_fit_panel_mm = function(...) len)
    as.character(
      suppressWarnings(vellumplot:::.build_panels(p))$scales$x$labels
    )
  }
  fit <- .axis_fit_panel_mm
  checked <- 0L
  for (comp_of in list(
    function(w) hconcat(p, p, p, width = w, height = 3),
    function(w) hconcat(p, p, p, p, width = w, height = 3),
    function(w) {
      concat(p, p, p, p, ncol = 2, width = w, height = 4) |>
        compose_annotation(title = "A figure title")
    }
  )) {
    for (w in c(3, 3.75, 4.5, 5, 6)) {
      lens <- numeric()
      local_mocked_bindings(
        .axis_fit_panel_mm = function(spec, rt, horiz, ...) {
          len <- fit(spec, rt, horiz, ...)
          if (horiz) {
            lens <<- c(lens, len)
          }
          len
        }
      )
      s <- suppressWarnings(vellum::as_vellum_scene(comp_of(w)))
      pn <- vellum::vl_scene_model(s)$panels
      pp <- pn[pn$name == "cell-1-panel-1-1", ]
      ax <- pn[grepl("^cell-1-axis-x", pn$name), ][1, ]
      wmm <- (pp$x1 - pp$x0) / 96 * 25.4
      # (a cell squeezed so far that its grid gives up tracks a lone plot
      # keeps is fitted on the lone plot's terms)
      if (wmm < 12) {
        next
      }
      checked <- checked + 1L
      # the cell is fitted to the panel width the grid draws: between the
      # width laid out with a stand-in label and with the end labels it
      # draws (whose spacer the grid may share with the cell beside it), to
      # within a quarter of a millimetre
      expect_gt(wmm, min(lens) - 0.25, label = paste(w, "in"))
      expect_lt(wmm, max(lens) + 0.25, label = paste(w, "in"))
      tx <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
      tx <- tx[tx$kind == "text" & !is.na(tx$label), ]
      mid <- (tx$x0 + tx$x1) / 2
      drawn <- tx$label[
        tx$y0 >= ax$y1 - 1 &
          tx$y0 <= ax$y1 + 10 &
          mid >= pp$x0 &
          mid <= pp$x1 &
          tx$label != "d"
      ]
      # (a width whose breaks change within a millimetre is left out, so a
      # font's metrics cannot tip it)
      if (identical(labels_for(wmm - 1), labels_for(wmm + 1))) {
        expect_identical(drawn, labels_for(wmm), info = paste(w, "in"))
      }
    }
  }
  expect_gt(checked, 0L)
})
