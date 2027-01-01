# Generalized guide list: colour, size, shape.

test_that("minor breaks step the first gap past each end, as ggplot2", {
  # scales::regular_minor_breaks(): midpoints, then the first gap past each
  # outer break, at its midpoint and at its end
  mb <- vellumplot:::.minor_breaks(c(0, 1, 10))
  expect_equal(mb, c(-1, -0.5, 0.5, 5.5, 10.5, 11))
  expect_equal(vellumplot:::.minor_breaks(c(2, 4)), c(0, 1, 3, 5, 6))
  expect_length(vellumplot:::.minor_breaks(3), 0)
})

test_that("a sqrt or log axis places its minor breaks as ggplot2", {
  # ggplot2 4.0.3 (layer minor breaks inside the panel range, majors left
  # out): on a sqrt axis over 1 to 100, a minor line a full first gap below
  # the lowest break
  minor_of <- function(p) {
    round(
      vellumplot:::.minor_in_domain(
        build_panels(p)$scales$y
      ),
      4
    )
  }
  d <- data.frame(x = 1:2, y = c(1, 100))
  expect_equal(
    minor_of(vplot(d) |> mark_point(x = x, y = y) |> scale_y_sqrt()),
    c(2.9289, 3.9645, 6.0355, 7.8657, 9.3301)
  )
  d <- data.frame(x = 1:2, y = c(10, 35))
  expect_equal(
    minor_of(vplot(d) |> mark_point(x = x, y = y) |> scale_y_log10()),
    c(1.1505, 1.3891)
  )
})

test_that("guides are built per mapped channel in colour/size/shape order", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp, size = disp, shape = factor(cyl))
  expect_identical(guide_kinds(p), c("color_continuous", "size", "shape"))
})

test_that("only mapped channels produce guides", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, shape = factor(cyl))
  expect_identical(guide_kinds(p), "shape")
  p0 <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_length(guide_kinds(p0), 0)
})

test_that("a plot with three guides renders", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp, size = disp, shape = factor(cyl))
  expect_renders(p)
})

test_that(".legend_width handles a shape guide without error", {
  built <- vellumplot:::.build_panels(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, color = hp, shape = factor(carb))
  )
  rt <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())
  guides <- vellumplot:::.legend_guides(built$scales)
  expect_length(guides, 2)
  expect_silent(vellumplot:::.legend_width(guides, rt))
})

test_that("legend.position = none drops all guides", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp, shape = factor(cyl)) |>
    theme(legend.position = "none")
  built <- vellumplot:::.build_panels(p)
  lay <- vellumplot:::.build_layout(
    built,
    vellumplot:::.legend_guides(built$scales),
    p@labels,
    vellumplot:::.resolve_theme(p@theme)
  )
  expect_true(is.na(lay$legend_col))
  expect_true(is.na(lay$legend_row))
})

# Layout placement of the legend for each side.
layout_for <- function(pos) {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), size = disp) |>
    theme(legend.position = pos)
  built <- vellumplot:::.build_panels(p)
  vellumplot:::.build_layout(
    built,
    vellumplot:::.legend_guides(built$scales),
    p@labels,
    vellumplot:::.resolve_theme(p@theme)
  )
}

test_that("right/left take a legend column, not a row", {
  for (pos in c("right", "left")) {
    lay <- layout_for(pos)
    expect_false(is.na(lay$legend_col))
    expect_true(is.na(lay$legend_row))
  }
  # left places the legend before the y-title column; right after the panels.
  expect_lt(layout_for("left")$legend_col, layout_for("left")$ytitle_col)
  expect_gt(layout_for("right")$legend_col, layout_for("right")$panel_col[1])
})

test_that("top/bottom take a legend row, not a column", {
  for (pos in c("top", "bottom")) {
    lay <- layout_for(pos)
    expect_true(is.na(lay$legend_col))
    expect_false(is.na(lay$legend_row))
  }
  expect_lt(layout_for("top")$legend_row, layout_for("top")$panel_row[1])
  expect_gt(layout_for("bottom")$legend_row, layout_for("bottom")$panel_row[1])
})

test_that("each legend position renders", {
  for (pos in c("right", "left", "top", "bottom")) {
    p <- vplot(mtcars) |>
      mark_point(x = wt, y = mpg, color = hp, size = disp) |>
      theme(legend.position = pos)
    expect_renders(p)
  }
})

test_that("legend.position rejects unknown values", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_error(theme(p, legend.position = "middle"), "legend.position")
})

test_that("the colour key glyph matches the mark that maps colour", {
  pt <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  expect_identical(train_scales(pt)$color$key_glyph, "point")

  ln <- vplot(mtcars) |> mark_line(x = wt, y = mpg, color = factor(cyl))
  expect_identical(train_scales(ln)$color$key_glyph, "line")

  df <- data.frame(g = c("a", "b"), h = c(1, 2), k = c("x", "y"))
  br <- vplot(df) |> mark_bar(x = g, y = h, fill = k)
  expect_identical(train_scales(br)$fill$key_glyph, "square")
})

test_that("colour + shape on one variable merge into a single guide", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), shape = factor(cyl))
  expect_identical(guide_kinds(p), "merged")
  # the merged pseudo-scale carries aligned per-key style vectors
  g <- vellumplot:::.legend_guides(train_scales(p))[[1]]$sc
  expect_length(g$fills, length(g$labels))
  expect_length(g$shapes, length(g$labels))
  expect_null(g$sizes_mm)
})

test_that("continuous colour + size on one variable merge into a single guide", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp, size = hp)
  expect_identical(guide_kinds(p), "merged")
  g <- vellumplot:::.legend_guides(train_scales(p))[[1]]$sc
  expect_length(g$sizes_mm, length(g$labels))
  expect_length(g$fills, length(g$labels))
})

test_that("distinct scale names keep colour and its partner separate", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), shape = factor(cyl)) |>
    scale_shape(name = "Cylinders")
  expect_identical(guide_kinds(p), c("color_discrete", "shape"))
})

test_that("different variables do not merge", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), shape = factor(gear))
  expect_identical(guide_kinds(p), c("color_discrete", "shape"))
})

test_that("same title but different variables keep colour and size apart", {
  # Two variables under one labs() title: the size breaks are not the colour
  # breaks, so a merged legend would paint the size keys in the wrong colours.
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp, size = disp) |>
    labs(color = "Engine", size = "Engine")
  expect_identical(guide_kinds(p), c("color_continuous", "size"))
})

test_that("colour + linetype on one variable merge into one line legend", {
  d <- data.frame(
    t = rep(1:5, 3),
    v = c(1:5, 2:6, 3:7),
    g = rep(c("a", "b", "c"), each = 5)
  )
  p <- vplot(d) |> mark_line(x = t, y = v, color = g, linetype = g)
  expect_identical(guide_kinds(p), "merged")
  g <- .legend_guides(train_scales(p))[[1]]$sc
  expect_identical(g$glyph, "line")
  expect_identical(g$linetypes, c("solid", "dashed", "dotted"))
  expect_length(g$cols, 3)
  expect_identical(g$series_aes, "color")
  expect_renders(p)
})

test_that("any discrete legends sharing title and keys merge", {
  d <- data.frame(
    t = rep(1:5, 2),
    v = c(1:5, 2:6),
    g = rep(c("a", "b"), each = 5)
  )
  # shape + linetype, no colour: a line-and-point key
  p <- vplot(d) |>
    mark_line(x = t, y = v, linetype = g) |>
    mark_point(x = t, y = v, shape = g)
  expect_identical(guide_kinds(p), "merged")
  sc <- .legend_guides(train_scales(p))[[1]]$sc
  expect_identical(sc$glyph, "line+point")
  expect_identical(sc$series_aes, "shape")
  expect_renders(p)
  # the same title over different keys keeps them apart, as in ggplot2
  d$h <- rep(c("x", "y"), 5)
  p2 <- vplot(d) |>
    mark_line(x = t, y = v, linetype = h) |>
    mark_point(x = t, y = v, shape = g) |>
    scale_linetype(name = "group") |>
    scale_shape(name = "group")
  expect_identical(guide_kinds(p2), c("shape", "linetype"))
})

test_that("a merged legend still renders in every position", {
  for (pos in c("right", "left", "top", "bottom")) {
    p <- vplot(mtcars) |>
      mark_point(x = wt, y = mpg, color = factor(cyl), shape = factor(cyl)) |>
      theme(legend.position = pos)
    expect_renders(p)
  }
})

# --- multi-column legend wrapping (#80) --------------------------------------

test_that(".legend_columns wraps guides to fit the available height", {
  m <- .legend_metrics(.resolve_theme(.theme_default()))
  mkg <- function(k) {
    list(
      kind = "size",
      sc = list(
        legend_labels = as.character(seq_len(k)),
        legend_sizes = seq_len(k)
      )
    )
  }
  guides <- replicate(4, mkg(4), simplify = FALSE)
  gh <- .guide_height_mm(guides[[1]], m)
  # Inf height (the default / composition / horizontal paths) keeps one column.
  expect_length(.legend_columns(guides, m, Inf), 1L)
  # A height fitting ~2 guides wraps four guides into two columns.
  cols <- .legend_columns(guides, m, avail_h = gh * 2 + m$spacing + 0.5)
  expect_length(cols, 2L)
  expect_identical(sort(unlist(cols)), 1:4)
})

test_that("many legends stay on-canvas by wrapping into columns (#80)", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::make_graph("Zachary")
  g <- igraph::set_vertex_attr(g, "grp", value = factor(igraph::degree(g) %% 4))
  g <- igraph::set_vertex_attr(g, "deg", value = igraph::degree(g))
  g <- igraph::set_edge_attr(g, "w", value = seq_len(igraph::ecount(g)))
  # four legends (fill, size, edge colour, edge width) on a short figure
  p <- vgraph(g, width = 6, height = 4) |>
    mark_edges(color = w, linewidth = w) |>
    mark_nodes(fill = grp, size = deg) |>
    scale_edge_color(palette = "Grays") |>
    scale_edge_width(range = c(0.3, 2.5)) |>
    scale_size(range = c(2, 9))
  f <- local_tempfile(fileext = ".svg")
  render_plot(p, f)
  svg <- paste(readLines(f), collapse = "\n")
  height_px <- as.numeric(sub(
    '.*<svg[^>]* height="([0-9.]+)".*',
    "\\1",
    regmatches(svg, regexpr("<svg[^>]*>", svg))
  ))
  # every legend-title y (x/y within its translate) must sit inside the canvas
  titles <- regmatches(
    svg,
    gregexpr(
      '<text x="[0-9.]+" y="[0-9.]+"[^>]*transform="matrix\\([^)]*\\)"[^>]*>(grp|deg|w)</text>',
      svg
    )
  )[[1]]
  expect_gte(length(titles), 4L) # all four legends are emitted
  ys <- vapply(
    titles,
    function(t) {
      y <- as.numeric(sub('.* y="([0-9.]+)".*', "\\1", t))
      ty <- as.numeric(sub(
        ".*matrix\\(1 0 0 1 [0-9.-]+ ([0-9.-]+)\\).*",
        "\\1",
        t
      ))
      y + ty
    },
    numeric(1)
  )
  expect_true(all(ys >= 0 & ys <= height_px)) # none clipped off top/bottom
})

# guides(): per-scale legend control (guide = "none" / guide_legend()).

df <- data.frame(wt = mtcars$wt, mpg = mtcars$mpg, cyl = factor(mtcars$cyl))

test_that("guides(color = 'none') drops the colour legend", {
  p <- vplot(df) |>
    mark_point(x = wt, y = mpg, color = cyl) |>
    guides(color = "none")
  expect_length(
    vellumplot:::.legend_guides(vellumplot:::.build_panels(p)$scales),
    0L
  )
})

test_that("guide_none() hides a legend even when no scale is declared", {
  p <- vplot(df) |>
    mark_point(x = wt, y = mpg, color = cyl) |>
    guides(color = guide_none())
  expect_length(
    vellumplot:::.legend_guides(vellumplot:::.build_panels(p)$scales),
    0L
  )
  # the colour mapping still applies (marks are still coloured)
  b <- vellumplot:::.build_panels(p)
  expect_false(is.null(b$scales$color))
})

test_that("guide_legend(reverse=) reverses the key order only", {
  p <- vplot(df) |>
    mark_point(x = wt, y = mpg, color = cyl) |>
    guides(color = guide_legend(reverse = TRUE))
  b <- vellumplot:::.build_panels(p)
  expect_identical(b$scales$color$levels, rev(c("4", "6", "8")))
  # the data -> colour mapping is unchanged (still maps "4" to its trained colour)
  base <- vellumplot:::.build_panels(
    vplot(df) |> mark_point(x = wt, y = mpg, color = cyl)
  )
  expect_identical(b$scales$color$map("4"), base$scales$color$map("4"))
})

test_that("guide_legend(reverse=) flips a continuous colourbar", {
  dc <- data.frame(wt = mtcars$wt, mpg = mtcars$mpg, hp = mtcars$hp)
  p <- vplot(dc) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    guides(color = guide_legend(reverse = TRUE))
  b <- vellumplot:::.build_panels(p)
  # the drawer flag is set; value<->label pairing is untouched (no array reverse)
  expect_true(isTRUE(b$scales$color$reverse_bar))
  # and the bar actually renders reversed (previously an invisible no-op)
  base <- vplot(dc) |> mark_point(x = wt, y = mpg, color = hp)
  expect_false(identical(
    vellum::vl_scene_raster(p),
    vellum::vl_scene_raster(base)
  ))
})

test_that("guide_legend(reverse=) on a binned colour scale keeps breaks aligned", {
  dc <- data.frame(wt = mtcars$wt, mpg = mtcars$mpg, hp = mtcars$hp)
  p <- vplot(dc) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_binned() |>
    guides(color = guide_legend(reverse = TRUE))
  sc <- vellumplot:::.build_panels(p)$scales$color
  # n colours/labels, n+1 boundaries: breaks are NOT reversed into a desync
  expect_equal(length(sc$breaks), length(sc$colors) + 1L)
  base <- vplot(dc) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_binned()
  bc <- vellumplot:::.build_panels(base)$scales$color
  expect_identical(sc$colors, rev(bc$colors)) # swatches reversed
  expect_identical(sc$breaks, bc$breaks) # boundaries unchanged
})

test_that("guide_legend(reverse=) keeps each label with its own key on every legend kind", {
  d <- data.frame(
    x = 1:6,
    y = 1:6,
    g = factor(rep(c("a", "b", "c"), 2)),
    v = c(1, 5, 9, 2, 6, 10)
  )
  # each key's label and glyph, as the forward and reversed legends pair them
  pairs <- function(p, aes, glyph, labels = "labels") {
    fwd <- vellumplot:::.build_panels(p)$scales[[aes]]
    rev <- vellumplot:::.build_panels(
      do.call(
        guides,
        c(
          list(p),
          rlang::set_names(
            list(guide_legend(reverse = TRUE)),
            aes
          )
        )
      )
    )$scales[[aes]]
    expect_identical(rev$levels, rev(fwd$levels))
    list(
      fwd = paste(fwd[[labels]], fwd[[glyph]]),
      rev = paste(rev[[labels]], rev[[glyph]])
    )
  }
  relabel <- c("A", "B", "C")
  kinds <- list(
    color = list(mark_point(vplot(d), x = x, y = y, color = g), "colors"),
    shape = list(
      mark_point(vplot(d), x = x, y = y, shape = g) |>
        scale_shape(labels = relabel),
      "shapes"
    ),
    linetype = list(
      mark_line(vplot(d), x = x, y = y, linetype = g) |>
        scale_linetype(labels = relabel),
      "linetypes"
    ),
    size = list(
      mark_point(vplot(d), x = x, y = y, size = g) |>
        scale_size_discrete(labels = relabel),
      "legend_sizes",
      "legend_labels"
    ),
    alpha = list(
      mark_point(vplot(d), x = x, y = y, alpha = v),
      "legend_alphas",
      "legend_labels"
    )
  )
  for (aes in names(kinds)) {
    k <- kinds[[aes]]
    pr <- suppressWarnings(pairs(
      k[[1]],
      aes,
      k[[2]],
      if (length(k) > 2L) k[[3]] else "labels"
    ))
    expect_identical(pr$rev, rev(pr$fwd), label = aes)
  }
})

test_that("reversed colour and shape legends of one variable still merge", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), shape = factor(cyl)) |>
    guides(
      color = guide_legend(reverse = TRUE),
      shape = guide_legend(reverse = TRUE)
    )
  expect_identical(guide_kinds(p), "merged")
  g <- vellumplot:::.legend_guides(train_scales(p))[[1]]$sc
  expect_identical(g$labels, c("8", "6", "4"))
})

test_that("guide_legend(title=) overrides the legend title", {
  p <- vplot(df) |>
    mark_point(x = wt, y = mpg, color = cyl) |>
    guides(color = guide_legend(title = "Cylinders"))
  expect_identical(vellumplot:::.build_panels(p)$scales$color$name, "Cylinders")
})

test_that("guides() applies to size/shape/alpha/linetype and requires named args", {
  p <- vplot(df) |>
    mark_point(x = wt, y = mpg, size = mpg) |>
    guides(size = "none")
  expect_length(
    vellumplot:::.legend_guides(vellumplot:::.build_panels(p)$scales),
    0L
  )
  expect_error(
    vplot(df) |> mark_point(x = wt, y = mpg) |> guides("none"),
    "named"
  )
})

test_that("guided plots render", {
  p <- vplot(df) |>
    mark_point(x = wt, y = mpg, color = cyl) |>
    guides(color = guide_legend(reverse = TRUE))
  expect_renders(p)
})

test_that("guide_legend(override.aes=) forces key aesthetics without touching marks", {
  base <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), alpha = 0.15, size = 0.6)
  p <- base |>
    guides(color = guide_legend(override.aes = list(size = 5, alpha = 1)))
  b <- vellumplot:::.build_panels(p)
  # the override rides the trained scale for the key drawers to read
  expect_equal(b$scales$color$override_aes, list(size = 5, alpha = 1))
  # the marks are unaffected: the data alpha/size are unchanged
  expect_null(
    base |> (\(x) vellumplot:::.build_panels(x)$scales$color$override_aes)()
  )
  # renders for colour, fill, and size legends
  expect_no_error(plot_svg(p))
  expect_no_error(plot_svg(
    vplot(mtcars) |>
      mark_boxplot(x = factor(cyl), y = mpg, fill = factor(cyl)) |>
      guides(fill = guide_legend(override.aes = list(alpha = 0.5)))
  ))
  expect_no_error(plot_svg(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, size = hp) |>
      guides(size = guide_legend(override.aes = list(color = "steelblue")))
  ))
})

test_that("an override size grows the key cell so large keys do not overflow", {
  m <- list(key = 4)
  g_plain <- list(kind = "color_discrete", sc = list())
  g_big <- list(
    kind = "color_discrete",
    sc = list(override_aes = list(size = 5))
  )
  expect_equal(vellumplot:::.guide_key_d(g_plain, m), 4) # default
  expect_equal(vellumplot:::.guide_key_d(g_big, m), 10) # 2 * size
})

test_that("override.aes validates and canonicalises the British spelling", {
  expect_error(guide_legend(override.aes = list(5)), "named list")
  expect_error(guide_legend(override.aes = 5), "named list")
  g <- guide_legend(override.aes = list(colour = "red"))
  expect_identical(names(g[["override.aes"]]), "color")
})

test_that("override.aes round-trips through a spec", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    guides(color = guide_legend(override.aes = list(size = 5, alpha = 1)))
  q <- from_spec(as_spec(p))
  gd <- Filter(function(s) !is.null(s@guide), q@scales)[[1]]@guide
  expect_equal(gd[["override.aes"]], list(size = 5, alpha = 1))
})

test_that("guide_colourbar() carries bar geometry + tick/label options", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  p <- base |>
    guides(
      color = guide_colourbar(
        barwidth = 8,
        barheight = 60,
        ticks = FALSE,
        ticks.colour = "black",
        label.position = "left"
      )
    )
  cl <- vellumplot:::.build_panels(p)$scales$color
  expect_equal(cl$bar_width, 8)
  expect_equal(cl$bar_height, 60)
  expect_false(cl$bar_ticks)
  expect_identical(cl$bar_ticks_colour, "black")
  expect_identical(cl$bar_label_pos, "left")
  expect_no_error(plot_svg(p))
  # a horizontal colour bar still renders (honours thickness + ticks)
  expect_no_error(plot_svg(
    base |>
      guides(color = guide_colourbar(barheight = 6, ticks = FALSE)) |>
      theme(legend.position = "bottom")
  ))
})

test_that("barwidth/barheight resize the colour-bar measurement", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  g_def <- list(kind = "color_continuous", sc = list(legend_labels = 1:5))
  g_big <- list(
    kind = "color_continuous",
    sc = list(legend_labels = 1:5, bar_width = 20, bar_height = 90)
  )
  m <- vellumplot:::.legend_metrics(vellumplot:::.resolve_theme(
    vellumplot:::.theme_of(base)
  ))
  # barheight fixes the bar length; barwidth widens the reserved column
  expect_equal(vellumplot:::.bar_len_mm(g_big, m), 90)
  expect_gt(
    vellumplot:::.guide_col_width(g_big, m),
    vellumplot:::.guide_col_width(g_def, m)
  )
})

test_that("guide_colourbar(n.breaks =) re-derives the bar's ticks", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  ticks <- function(p) vellumplot:::.build_panels(p)$scales$color$legend_breaks
  auto <- ticks(base)
  few <- ticks(base |> guides(color = guide_colourbar(n.breaks = 3)))
  many <- ticks(base |> guides(color = guide_colourbar(n.breaks = 10)))
  # A target, not a promise -- so assert the ordering, not the exact counts.
  expect_lt(length(few), length(auto))
  expect_gt(length(many), length(auto))
  # Re-derived, not thinned: a higher count is its own round-number set over the
  # range (60, 90, ...), not a superset of the automatic one -- which thinning
  # could never produce, and which is the point of asking `scales` again.
  expect_false(all(many %in% auto))
  # Every tick still lands inside the bar's range, whatever the count.
  rng <- vellumplot:::.build_panels(base)$scales$color$range
  for (t in list(few, many)) {
    expect_true(all(t >= rng[1] - 1e-9 & t <= rng[2] + 1e-9))
  }
  # The floor of two never yields a bar with no labels at all.
  expect_gt(
    length(ticks(base |> guides(color = guide_colourbar(n.breaks = 2)))),
    0L
  )
  # The labels follow the breaks; a stale pairing would show as a length mismatch.
  cl <- vellumplot:::.build_panels(
    base |> guides(color = guide_colourbar(n.breaks = 3))
  )$scales$color
  expect_length(cl$legend_labels, length(cl$legend_breaks))
  expect_no_error(plot_svg(
    base |>
      guides(
        color = guide_colourbar(n.breaks = 4)
      )
  ))
})

test_that("an explicit breaks= outranks n.breaks", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  ticks <- function(p) vellumplot:::.build_panels(p)$scales$color$legend_breaks
  b <- c(100, 200, 300)
  # Both spellings of "which values get a tick" win over a count: `breaks=` names
  # them, and `labels=` is paired index-wise with whatever `breaks=` resolved to.
  expect_equal(
    ticks(
      base |>
        scale_color_continuous(breaks = b) |>
        guides(color = guide_colourbar(n.breaks = 9))
    ),
    b
  )
  # `labels=` alone is paired index-wise with the automatic breaks, so it pins
  # them just as firmly: re-deriving would silently mislabel the bar. The pairing
  # happens BEFORE the off-range breaks are dropped, so the labels are one per
  # derived break, not one per drawn tick.
  rng <- vellumplot:::.build_panels(base)$scales$color$range
  lab <- paste0(scales::breaks_extended()(rng), "hp")
  auto <- ticks(base)
  cl <- vellumplot:::.build_panels(
    base |>
      scale_color_continuous(labels = lab) |>
      guides(color = guide_colourbar(n.breaks = 9))
  )$scales$color
  expect_equal(cl$legend_breaks, auto)
  expect_identical(cl$legend_labels, lab[lab %in% paste0(auto, "hp")])
})

test_that("n.breaks is ignored where a bar has no derived ticks", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  # A binned colour scale's ticks are its bin boundaries, not a derived break
  # set; asking for a count there is a no-op rather than an error.
  b <- base |> scale_color_binned(n = 4)
  expect_equal(
    vellumplot:::.build_panels(
      b |> guides(color = guide_colourbar(n.breaks = 9))
    )$scales$color$breaks,
    vellumplot:::.build_panels(b)$scales$color$breaks
  )
  expect_no_error(plot_svg(
    b |> guides(color = guide_coloursteps()) # takes no n.breaks at all
  ))
  expect_false("n.breaks" %in% names(formals(guide_coloursteps)))
})

test_that("n.breaks is validated", {
  expect_error(guide_colourbar(n.breaks = 1), "whole number")
  expect_error(guide_colourbar(n.breaks = 3.5), "whole number")
  expect_error(guide_colourbar(n.breaks = c(3, 4)), "whole number")
  expect_error(guide_colourbar(n.breaks = "many"), "whole number")
  expect_null(guide_colourbar()$n_breaks)
  expect_identical(guide_colourbar(n.breaks = 5)$n_breaks, 5L)
})

test_that("guide_colourbar() validates and round-trips", {
  expect_error(guide_colourbar(barwidth = -1), "positive")
  expect_error(guide_colourbar(barheight = c(1, 2)), "positive")
  expect_error(guide_colourbar(label.position = "sideways"), "label.position")
  expect_identical(guide_colorbar, guide_colourbar) # US alias
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    guides(color = guide_colourbar(barwidth = 8, ticks = FALSE))
  gd <- Filter(function(s) !is.null(s@guide), from_spec(as_spec(p))@scales)[[
    1
  ]]@guide
  expect_identical(gd$kind, "colourbar")
  expect_equal(gd$bar_width, 8)
  expect_false(gd$ticks)
})

test_that("guide_coloursteps() renders a binned scale as a segmented bar", {
  b <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_binned()
  p <- b |> guides(color = guide_coloursteps(barheight = 50))
  cl <- vellumplot:::.build_panels(p)$scales$color
  expect_true(isTRUE(cl$stepped)) # flagged for the stepped drawer
  expect_equal(cl$bar_height, 50)
  # routed to the stepped-bar guide, not the discrete swatches
  guides_list <- vellumplot:::.legend_guides(
    vellumplot:::.build_panels(p)$scales
  )
  expect_identical(guides_list[[1]]$kind, "color_steps")
  # the bar labels the numeric bin boundaries (breaks), not the interval strings
  # (the outer limits unlabelled, as ggplot2's show.limits = FALSE)
  expect_equal(
    vellumplot:::.guide_labels(guides_list[[1]]),
    replace(.steps_break_labels(cl), c(1, length(cl$breaks)), "")
  )
  expect_no_error(plot_svg(p)) # vertical
  expect_no_error(plot_svg(p |> theme(legend.position = "bottom"))) # horizontal
  expect_identical(guide_colorsteps, guide_coloursteps) # US alias
})

test_that("guide_legend() keys a binned or continuous colour scale at its breaks, as ggplot2", {
  d <- transform(mtcars, hp = replace(hp, 1, NA))
  base <- vplot(d) |> mark_point(x = wt, y = mpg, color = hp)
  keys <- function(p) {
    g <- vellumplot:::.legend_guides(train_scales(p))
    expect_length(g, 1L)
    expect_identical(g[[1]]$kind, "color_discrete")
    g[[1]]$sc
  }
  map <- function(p, x) train_scales(p)$color$map(x)
  # ggplot2 4.x (get_guide_data()): keys 100 to 300 in the colour of the
  # class each break closes, and no NA key
  binned <- base |> scale_color_binned() |> guides(color = guide_legend())
  sc <- keys(binned)
  brk <- seq(100, 300, by = 50)
  expect_identical(sc$labels, as.character(brk))
  expect_identical(sc$colors, map(binned, brk))
  expect_false(sc$na)
  # show.limits labels the limits on the bar, but the keys stay at the
  # breaks, as ggplot2's (no key at 50 or 350)
  sc <- keys(
    base |>
      scale_color_binned(show.limits = TRUE) |>
      guides(color = guide_legend())
  )
  expect_identical(sc$labels, as.character(brk))
  # a break at a limit is keyed, as ggplot2 keys it
  sc <- keys(
    base |>
      scale_color_binned(breaks = c(52, 100, 200, 335)) |>
      guides(color = guide_legend())
  )
  expect_identical(sc$labels, c("52", "100", "200", "335"))
  # a continuous scale: keys at its breaks, not a colour bar
  cont <- base |> guides(color = guide_legend())
  sc <- keys(cont)
  expect_identical(sc$labels, as.character(brk))
  expect_identical(sc$colors, map(cont, brk))
  expect_false(sc$na)
  # reversed, the keys run the other way
  sc <- keys(base |> guides(color = guide_legend(reverse = TRUE)))
  expect_identical(sc$labels, as.character(rev(brk)))
  # beside a size legend keyed at the same breaks, one legend, as in ggplot2
  both <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp, size = hp) |>
    guides(color = guide_legend())
  expect_identical(guide_kinds(both), "merged")
  # drawn: five keys, labelled at the breaks
  for (p in list(binned, cont)) {
    labs <- drawn_text(layout_scene(p))$label
    expect_true(all(as.character(brk) %in% labs))
    expect_false(any(c("NA", "(100, 150]") %in% labs))
  }
})

test_that("guide_coloursteps() round-trips", {
  b <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_binned()
  gd <- Filter(
    function(s) !is.null(s@guide),
    from_spec(as_spec(
      b |> guides(color = guide_coloursteps(ticks = TRUE))
    ))@scales
  )[[1]]@guide
  expect_identical(gd$kind, "coloursteps")
  expect_true(gd$ticks)
})

test_that("guide_coloursteps() draws a continuous scale as steps between its breaks", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  steps <- function(q) {
    gl <- vellumplot:::.legend_guides(vellumplot:::.build_panels(q)$scales)
    expect_length(gl, 1L)
    expect_identical(gl[[1]]$kind, "color_steps")
    gl[[1]]$sc
  }
  expect_no_warning(sc <- steps(p |> guides(color = guide_coloursteps())))
  # as ggplot2: the limits 52 and 335 and the breaks bound the steps, each
  # in the colour the scale maps at its midpoint
  expect_identical(sc$breaks, c(52, 100, 150, 200, 250, 300, 335))
  cont <- vellumplot:::.build_panels(p)$scales$color
  expect_identical(
    sc$colors,
    unname(cont$map(c(76, 125, 175, 225, 275, 317.5)))
  )
  sl <- vellumplot:::.steps_labels(sc)
  expect_identical(sl$labs[sl$shown], c("100", "150", "200", "250", "300"))
  lim <- steps(p |> guides(color = guide_coloursteps(show.limits = TRUE)))
  sl <- vellumplot:::.steps_labels(lim)
  expect_identical(
    sl$labs[sl$shown],
    c("52", "100", "150", "200", "250", "300", "335")
  )
  # the marks keep their continuous colours
  b <- vellumplot:::.build_panels(p |> guides(color = guide_coloursteps()))
  expect_identical(b$scales$color$type, "continuous")
  expect_no_error(plot_svg(
    p |> guides(color = guide_coloursteps(reverse = TRUE))
  ))
})

test_that("guide_legend(nested = TRUE) draws a size scale as concentric circles", {
  # wide enough for the horizontal legend row to fit (and be drawn)
  base <- vplot(mtcars, width = 8) |>
    mark_point(x = wt, y = mpg, size = hp) |>
    scale_size(range = c(2, 12))
  p <- base |> guides(size = guide_legend(nested = TRUE))
  cl <- vellumplot:::.build_panels(p)$scales$size
  expect_true(isTRUE(cl$nested))
  # routed to the bubble drawer, not the stacked size keys
  gl <- vellumplot:::.legend_guides(vellumplot:::.build_panels(p)$scales)
  expect_identical(gl[[1]]$kind, "size_nested")
  expect_no_error(plot_svg(p)) # vertical (nested circles)
  expect_no_error(plot_svg(p |> theme(legend.position = "bottom"))) # horizontal (stacked fallback)
  # round-trips; nested is off by default
  gd <- Filter(function(s) !is.null(s@guide), from_spec(as_spec(p))@scales)[[
    1
  ]]@guide
  expect_true(isTRUE(gd$nested))
  expect_false(isTRUE(guide_legend()$nested))
})

test_that("guides handle coloursteps reverse, horizontal measurement, NA, label.position", {
  b <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_binned()
  # coloursteps(reverse=TRUE) flips colours AND breaks together (no desync)
  cl0 <- vellumplot:::.build_panels(b)$scales$color
  cl <- vellumplot:::.build_panels(
    b |> guides(color = guide_coloursteps(reverse = TRUE))
  )$scales$color
  expect_identical(cl$colors, rev(cl0$colors))
  expect_identical(cl$breaks, rev(cl0$breaks))
  # horizontal coloursteps + horizontal colourbar(barheight/barwidth) render
  expect_no_error(plot_svg(
    b |>
      guides(color = guide_coloursteps()) |>
      theme(legend.position = "bottom")
  ))
  cbar <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  expect_no_error(plot_svg(
    cbar |>
      guides(color = guide_colourbar(barheight = 12, barwidth = 80)) |>
      theme(legend.position = "bottom")
  ))
  # a binned colour with NA renders under coloursteps (NA swatch), v + h
  d <- mtcars
  d$hp[c(1, 5, 10)] <- NA
  bn <- vplot(d) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_binned() |>
    guides(color = guide_coloursteps())
  expect_no_error(plot_svg(bn))
  expect_no_error(plot_svg(bn |> theme(legend.position = "bottom")))
  # label.position: right/left of a vertical bar, top/bottom of a horizontal one
  expect_no_error(guide_colourbar(label.position = "top"))
  expect_no_error(guide_colourbar(label.position = "left"))
})

test_that("override.aes survives a merged colour+shape guide", {
  set.seed(1)
  d <- data.frame(x = rnorm(20), y = rnorm(20), g = rep(c("a", "b"), 10))
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = g, shape = g) |>
    guides(color = guide_legend(override.aes = list(size = 6)))
  gl <- vellumplot:::.legend_guides(vellumplot:::.build_panels(p)$scales)
  expect_identical(gl[[1]]$kind, "merged")
  expect_equal(gl[[1]]$sc$override_aes, list(size = 6))
})

test_that("guide_coloursteps() labels each break on its own", {
  sc <- list(breaks = c(0.0002, 0.066, 2.32, 193, 806))
  expect_identical(
    .steps_break_labels(sc),
    c("0.0002", "0.066", "2.32", "193", "806")
  )
  # equal-interval breaks keep their plain values
  expect_identical(
    .steps_break_labels(list(breaks = c(0, 25, 50, 75, 100))),
    c("0", "25", "50", "75", "100")
  )
  # more digits only where two labels would read the same
  expect_identical(
    .steps_break_labels(list(breaks = c(1.2341, 1.2349, 2))),
    c("1.234", "1.235", "2")
  )
  # no big mark or scientific notation, as on the colourbar
  expect_identical(
    .steps_break_labels(list(breaks = c(1, 1e6))),
    c("1", "1000000")
  )
})

# A guide's own `position =`: overrides theme(legend.position) for
# that legend only, as ggplot2 3.5's `guide_legend(position =)` does.

pos_plot <- vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = factor(cyl), size = hp)

pos_layout <- function(p) {
  built <- vellumplot:::.build_panels(p)
  vellumplot:::.build_layout(
    built,
    vellumplot:::.facet_legend_guides(built),
    p@labels,
    vellumplot:::.resolve_theme(p@theme)
  )
}
panel_names <- function(p) {
  vellum::vl_scene_model(vellum::as_vellum_scene(p))$panels$name
}

test_that("every legend guide constructor takes and checks position", {
  expect_null(guide_legend()$position)
  expect_identical(guide_legend(position = "bottom")$position, "bottom")
  expect_identical(guide_colourbar(position = "top")$position, "top")
  expect_identical(guide_colorbar(position = "left")$position, "left")
  expect_identical(guide_coloursteps(position = "inside")$position, "inside")
  expect_identical(guide_bins(position = "bottom")$position, "bottom")
  expect_identical(guide_bivariate(position = "left")$position, "left")
  expect_error(guide_legend(position = "middle"), "position")
  expect_error(guide_colourbar(position = c("top", "left")), "position")
  expect_error(guide_bins(position = 1), "position")
})

test_that("the ggplot2 guard stays first: ggplot2 still gets its own guides", {
  skip_if_not_installed("ggplot2")
  from_ggplot2 <- new.env(parent = asNamespace("ggplot2"))
  for (nm in c(
    "guide_legend",
    "guide_colourbar",
    "guide_coloursteps",
    "guide_bins"
  )) {
    f <- getExportedValue("vellumplot", nm)
    res <- eval(quote(f()), list(f = f), from_ggplot2)
    expect_true(inherits(res, "ggproto"), info = nm)
  }
})

test_that("a guide's position overrides the theme for that legend only", {
  lay <- pos_layout(
    pos_plot |> guides(color = guide_legend(position = "bottom"))
  )
  g <- lay$legend_groups
  expect_length(g$right, 1L)
  expect_length(g$bottom, 1L)
  expect_identical(g$bottom[[1]]$sc$name, "factor(cyl)")
  expect_false(is.na(lay$legend_cols[["right"]]))
  expect_false(is.na(lay$legend_rows[["bottom"]]))
  expect_gt(lay$legend_rows[["bottom"]], lay$panel_row[1])
  # the right legend stays the theme's "legend"; the other is named by side
  nms <- panel_names(
    pos_plot |> guides(color = guide_legend(position = "bottom"))
  )
  expect_true(all(c("legend", "legend-bottom") %in% nms))
})

test_that("legends can use all four sides and the inside at once", {
  p <- vplot(mtcars) |>
    mark_point(
      x = wt,
      y = mpg,
      color = factor(cyl),
      size = hp,
      shape = factor(am)
    ) |>
    mark_line(x = wt, y = mpg, linetype = factor(gear), alpha = qsec) |>
    guides(
      color = guide_legend(position = "left"),
      size = guide_legend(position = "top"),
      shape = guide_legend(position = "bottom"),
      alpha = guide_legend(position = "inside")
    )
  lay <- pos_layout(p)
  expect_lt(lay$legend_cols[["left"]], lay$ytitle_col)
  expect_gt(lay$legend_cols[["right"]], lay$panel_col[1])
  expect_lt(lay$legend_rows[["top"]], lay$panel_row[1])
  expect_gt(lay$legend_rows[["bottom"]], lay$panel_row[1])
  expect_false(is.null(lay$legend_inside))
  nms <- panel_names(p)
  expect_true(all(
    c(
      "legend",
      "legend-left",
      "legend-top",
      "legend-bottom",
      "legend-inside"
    ) %in%
      nms
  ))
})

test_that("an inside guide uses legend.position.inside whatever the theme", {
  p <- pos_plot |>
    theme(legend.position = "bottom", legend.position.inside = c(0.9, 0.9)) |>
    guides(size = guide_legend(position = "inside"))
  lay <- pos_layout(p)
  expect_identical(lay$legend_inside$pos, c(0.9, 0.9))
  expect_length(lay$legend_groups$inside, 1L)
  expect_length(lay$legend_groups$bottom, 1L)
  expect_true(is.na(lay$legend_col))
})

test_that("legend.position = 'none' hides even a positioned guide", {
  p <- pos_plot |>
    theme(legend.position = "none") |>
    guides(color = guide_legend(position = "bottom"))
  lay <- pos_layout(p)
  expect_true(is.na(lay$legend_col))
  expect_true(is.na(lay$legend_row))
  expect_null(lay$legend_inside)
})

test_that("a guide at the theme's own position changes nothing", {
  svg <- function(p) vellum::vl_scene_svg(vellum::as_vellum_scene(p))
  expect_identical(
    svg(pos_plot |> guides(color = guide_legend(position = "right"))),
    svg(pos_plot)
  )
})

test_that("legends of one variable only merge at the same position", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), shape = factor(cyl))
  n_guides <- function(p) {
    length(vellumplot:::.facet_legend_guides(vellumplot:::.build_panels(p)))
  }
  expect_identical(n_guides(p), 1L)
  expect_identical(
    n_guides(p |> guides(color = guide_legend(position = "bottom"))),
    2L
  )
  merged <- p |>
    guides(
      color = guide_legend(position = "bottom"),
      shape = guide_legend(position = "bottom")
    )
  g <- vellumplot:::.facet_legend_guides(vellumplot:::.build_panels(merged))
  expect_length(g, 1L)
  expect_identical(vellumplot:::.guide_position(g[[1]]), "bottom")
})

test_that("colour bars, bins and steps honour position", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  lay <- pos_layout(p |> guides(color = guide_colourbar(position = "top")))
  expect_length(lay$legend_groups$top, 1L)
  lay <- pos_layout(
    p |>
      scale_color_binned() |>
      guides(color = guide_coloursteps(position = "left"))
  )
  expect_length(lay$legend_groups$left, 1L)
  lay <- pos_layout(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, size = hp) |>
      scale_size_binned() |>
      guides(size = guide_bins(position = "bottom"))
  )
  expect_length(lay$legend_groups$bottom, 1L)
  expect_no_error(vellum::as_vellum_scene(
    p |> guides(color = guide_colourbar(position = "bottom"))
  ))
})

test_that("a guide position round-trips through the spec", {
  skip_if_not_installed("jsonlite")
  p <- pos_plot |>
    guides(
      color = guide_legend(position = "bottom"),
      size = guide_legend(position = "inside")
    )
  p2 <- spec_from_json(spec_to_json(p))
  expect_identical(
    vellumplot:::.scale_for(p2, "color")@guide$position,
    "bottom"
  )
  norm <- function(s) gsub("vl[0-9]+", "vl", s)
  svg <- function(p) vellum::vl_scene_svg(vellum::as_vellum_scene(p))
  expect_identical(norm(svg(p2)), norm(svg(p)))
})

# Legends beside each facet panel: `position = "panel"`, the default
# of a non-position scale resolved "independent".

pl_df <- data.frame(
  x = 1:12,
  y = c(3, 1, 2, 5, 4, 6, 9, 7, 8, 2, 4, 6),
  g = rep(c("a", "b", "c", "d"), each = 3),
  h = rep(c("top", "bottom"), each = 6),
  k = c("p", "q", "r", "q", "s", "t", "u", "u", "v", "p", "p", "w"),
  v = c(1, 2, 3, 10, 20, 30, 100, 200, 300, 4, 5, 6)
)
pl_wrap <- vplot(pl_df) |>
  mark_point(x = x, y = y, color = k) |>
  facet_wrap(~g, ncol = 2) |>
  resolve_scale(color = "independent")

pl_layout <- function(p) {
  built <- vellumplot:::.build_panels(p)
  vellumplot:::.build_layout(
    built,
    vellumplot:::.facet_legend_guides(built),
    p@labels,
    vellumplot:::.resolve_theme(p@theme)
  )
}
pl_panels <- function(p) {
  vellum::vl_scene_model(vellum::as_vellum_scene(p))$panels
}

test_that("guide constructors accept position = 'panel'", {
  expect_identical(guide_legend(position = "panel")$position, "panel")
  expect_identical(guide_colourbar(position = "panel")$position, "panel")
  expect_identical(guide_bins(position = "panel")$position, "panel")
})

test_that("an independent scale's legends sit right of each panel column", {
  lay <- pl_layout(pl_wrap)
  pl <- lay$panel_legends
  expect_identical(pl$side, "right")
  expect_length(pl$guides, 4L)
  expect_true(all(lengths(pl$guides) == 1L))
  # one track per panel column, right after that column's panel
  expect_identical(pl$cols, lay$panel_col + 1L)
  expect_true(all(is.na(pl$rows)))
  # nothing goes to the shared legend area
  expect_true(is.na(lay$legend_col))
  nms <- pl_panels(pl_wrap)$name
  expect_true(all(
    c(
      "legend-panel-1-1",
      "legend-panel-1-2",
      "legend-panel-2-1",
      "legend-panel-2-2"
    ) %in%
      nms
  ))
  expect_false("legend" %in% nms)
})

test_that("a column track is as wide as its widest panel legend", {
  lay <- pl_layout(pl_wrap)
  built <- vellumplot:::.build_panels(pl_wrap)
  rt <- vellumplot:::.resolve_theme(pl_wrap@theme)
  w <- function(i) {
    vellum::vl_convert(
      vellumplot:::.legend_width(lay$panel_legends$guides[[i]], rt),
      "mm"
    )
  }
  # panels 1, 3 are column 1; 2, 4 column 2
  col1 <- vellum::vl_convert(lay$widths[lay$panel_legends$cols[1]], "mm")
  expect_equal(col1, max(w(1), w(3)))
})

test_that("the theme's legend.position picks the side of panel legends", {
  side_of <- function(pos) {
    pl_layout(pl_wrap |> theme(legend.position = pos))$panel_legends
  }
  left <- pl_layout(pl_wrap |> theme(legend.position = "left"))
  expect_identical(left$panel_legends$side, "left")
  expect_lt(left$panel_legends$cols[1], left$ytitle_col)
  expect_lt(left$panel_legends$cols[2], left$panel_col[2])
  top <- pl_layout(pl_wrap |> theme(legend.position = "top"))
  expect_true(all(top$panel_legends$rows < top$panel_row))
  expect_true(all(is.na(top$panel_legends$cols)))
  bottom <- pl_layout(pl_wrap |> theme(legend.position = "bottom"))
  expect_gt(bottom$panel_legends$rows[1], bottom$panel_row[1])
  expect_lt(bottom$panel_legends$rows[1], bottom$panel_row[2])
  # the last row's legends sit below the x-axis title
  expect_gt(bottom$panel_legends$rows[2], bottom$xtitle_row)
  inside <- side_of("inside")
  expect_identical(inside$side, "inside")
  expect_false(is.null(inside$inside))
  expect_true(all(is.na(inside$cols)) && all(is.na(inside$rows)))
  # (tall enough for legend rows above / below both panel rows)
  tall <- pl_wrap
  tall@height <- 7
  for (pos in c("left", "top", "bottom", "inside")) {
    expect_no_message(expect_no_error(vellum::as_vellum_scene(
      tall |> theme(legend.position = pos)
    )))
  }
  # "none" hides them too
  expect_null(
    pl_layout(pl_wrap |> theme(legend.position = "none"))$panel_legends
  )
})

test_that("facet_grid gets per-column and per-row legend tracks", {
  p <- vplot(pl_df) |>
    mark_point(x = x, y = y, color = k) |>
    facet_grid(h ~ g) |>
    resolve_scale(color = "independent")
  lay <- pl_layout(p)
  cols <- lay$panel_legends$cols
  expect_false(anyNA(cols))
  # the last column's legends sit outside the row strips
  expect_gt(cols[length(cols)], lay$rowstrip_col)
  lay_b <- pl_layout(p |> theme(legend.position = "bottom"))
  expect_false(anyNA(lay_b$panel_legends$rows))
  # (wide enough for four panels beside their legends, and tall enough for a
  # legend row above each panel row)
  p@width <- 10
  p@height <- 7
  expect_no_message(vellum::as_vellum_scene(p))
  expect_no_message(vellum::as_vellum_scene(
    p |> theme(legend.position = "top")
  ))
})

test_that("shared and per-panel legends mix", {
  p <- vplot(pl_df) |>
    mark_point(x = x, y = y, color = v, size = v) |>
    facet_wrap(~g) |>
    resolve_scale(color = "independent")
  lay <- pl_layout(p)
  expect_length(lay$legend_groups$right, 1L) # the shared size legend
  expect_identical(lay$legend_groups$right[[1]]$kind, "size")
  expect_true(all(lengths(lay$panel_legends$guides) == 1L))
  nms <- pl_panels(p)$name
  expect_true("legend" %in% nms)
  expect_true("legend-panel-1-1" %in% nms)
})

test_that("a shared scale placed 'panel' repeats its legend beside every panel", {
  p <- vplot(pl_df) |>
    mark_point(x = x, y = y, color = k, size = v) |>
    facet_wrap(~g) |>
    guides(size = guide_legend(position = "panel"))
  lay <- pl_layout(p)
  expect_true(all(lengths(lay$panel_legends$guides) == 1L))
  expect_identical(lay$panel_legends$guides[[2]][[1]]$kind, "size")
  expect_length(lay$legend_groups$right, 1L) # the colour legend
  # an unfaceted plot: beside its single panel
  q <- vplot(pl_df) |>
    mark_point(x = x, y = y, color = k) |>
    guides(color = guide_legend(position = "panel"))
  lq <- pl_layout(q)
  expect_identical(lq$panel_legends$cols, lq$panel_col + 1L)
  expect_no_error(vellum::as_vellum_scene(q))
})

test_that("a panel with no values gets no legend; a column with none no track", {
  d <- data.frame(
    x = 1:6,
    y = 1:6,
    g = rep(c("a", "b"), each = 3),
    k = c("p", "q", "r", NA, NA, NA)
  )
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    mark_point(data = d[d$g == "a", ], x = x, y = y, color = k) |>
    facet_wrap(~g) |>
    resolve_scale(color = "independent")
  lay <- pl_layout(p)
  expect_identical(lengths(lay$panel_legends$guides), c(1L, 0L))
  expect_false(is.na(lay$panel_legends$cols[1]))
  expect_true(is.na(lay$panel_legends$cols[2]))
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that("legend keys repeat per panel as before", {
  keys <- function(p) {
    el <- vellum::vl_scene_model(vellum::as_vellum_scene(p))$elements
    k <- el$key[!is.na(el$key)]
    sort(k[grepl("^legend:", k)])
  }
  keyed <- vplot(pl_df) |>
    mark_point(x = x, y = y, color = k, data_id = paste0("r", x)) |>
    facet_wrap(~g) |>
    resolve_scale(color = "independent")
  collected <- keyed |> guides(color = guide_legend(position = "right"))
  expect_gt(length(keys(keyed)), 0L)
  expect_identical(keys(keyed), keys(collected))
})

test_that("legend.justification aligns per-panel legends along the panel", {
  p <- pl_wrap |> theme(legend.justification = "top")
  pan <- pl_panels(p)
  pan_c <- pl_panels(pl_wrap)
  # the legend cell is the same; only its content moves
  a <- pan[pan$name == "legend-panel-1-1", ]
  b <- pan_c[pan_c$name == "legend-panel-1-1", ]
  expect_equal(a$py0, b$py0)
  expect_identical(
    vellumplot:::.build_layout(
      vellumplot:::.build_panels(p),
      vellumplot:::.facet_legend_guides(vellumplot:::.build_panels(p)),
      p@labels,
      vellumplot:::.resolve_theme(p@theme)
    )$panel_legends$just,
    c(0.5, 1)
  )
  expect_false(identical(
    vellum::vl_scene_svg(vellum::as_vellum_scene(p)),
    vellum::vl_scene_svg(vellum::as_vellum_scene(pl_wrap))
  ))
})

test_that("position = 'panel' round-trips through the spec", {
  skip_if_not_installed("jsonlite")
  p <- pl_wrap |>
    mark_point(x = x, y = y, size = v) |>
    guides(size = guide_legend(position = "panel"))
  p2 <- spec_from_json(spec_to_json(p))
  expect_identical(vellumplot:::.scale_for(p2, "size")@guide$position, "panel")
  norm <- function(s) gsub("vl[0-9]+", "vl", s)
  svg <- function(p) vellum::vl_scene_svg(vellum::as_vellum_scene(p))
  expect_identical(norm(svg(p2)), norm(svg(p)))
})

test_that("a faceted plot with panel legends still composes", {
  a <- pl_wrap
  b <- vplot(pl_df) |>
    mark_point(x = x, y = y, color = k) |>
    guides(color = guide_legend(position = "panel"))
  expect_no_error(vellum::as_vellum_scene(hconcat(a, b)))
  expect_no_error(vellum::as_vellum_scene(hconcat(b, b, guides = "keep")))
})

test_that("a layout built outside a render measures legends at the theme size", {
  # an unthemed plot's NULL @theme resolves the default theme, so legend text
  # has a size and a finite, positive width (not one measured at no size)
  rt <- vellumplot:::.resolve_theme(NULL)
  expect_identical(
    rt,
    vellumplot:::.resolve_theme(vellumplot:::.theme_default())
  )
  m <- vellumplot:::.legend_metrics(rt)
  expect_true(is.numeric(m$text_fs) && m$text_fs > 0)
  w <- vellum::vl_convert(
    vellumplot:::.legend_width(
      pl_layout(pl_wrap)$panel_legends$guides[[1]],
      rt
    ),
    "mm"
  )
  expect_true(is.finite(w) && w > 0 && w < 100)
})

test_that("per-panel legends that would squeeze the panels are collected", {
  narrow <- pl_wrap
  narrow@width <- 2.5
  expect_message(
    nms <- pl_panels(narrow)$name,
    "Collecting the per-panel legends"
  )
  # one plot legend, titled by panel, instead of a legend beside each panel
  expect_true("legend" %in% nms)
  expect_false(any(startsWith(nms, "legend-panel-")))
  built <- vellumplot:::.build_panels(narrow)
  guides <- vellumplot:::.facet_legend_guides(built, collect = TRUE)
  titles <- vapply(guides, function(g) g$sc$name, "")
  expect_setequal(titles, paste0("k (", c("a", "b", "c", "d"), ")"))
  expect_true(all(vapply(guides, function(g) is.null(g$panel), NA)))
  # a page wide enough keeps them beside the panels, without a message
  wide <- pl_wrap
  wide@width <- 9
  expect_no_message(nms <- pl_panels(wide)$name)
  expect_true("legend-panel-1-1" %in% nms)
  # a shared scale's legend repeated beside every panel collapses to one
  shared <- vplot(pl_df) |>
    mark_point(x = x, y = y, color = k) |>
    facet_wrap(~g, ncol = 4) |>
    guides(color = guide_legend(position = "panel"))
  shared@width <- 3
  expect_message(nms <- pl_panels(shared)$name, "per-panel legends")
  expect_identical(sum(startsWith(nms, "legend")), 1L)
})

test_that("per-panel legends above / below that would squeeze panel heights are collected", {
  low <- pl_wrap |> theme(legend.position = "bottom")
  low@height <- 2.5
  expect_message(
    nms <- pl_panels(low)$name,
    "shorter than"
  )
  expect_true("legend" %in% nms)
  expect_false(any(startsWith(nms, "legend-panel-")))
  # the collected legend sits below the panels, as the theme asks
  pan <- suppressMessages(pl_panels(low))
  leg <- pan[pan$name == "legend", ]
  panels <- pan[startsWith(pan$name, "panel-"), ]
  expect_gt(leg$y0, max(panels$y1))
  # a tall enough page keeps them under each panel row, without a message
  tall <- low
  tall@height <- 6
  expect_no_message(nms <- pl_panels(tall)$name)
  expect_true("legend-panel-1-1" %in% nms)
  # the width check is unchanged: a narrow page with bottom legends is not
  # squeezed sideways
  narrow <- low
  narrow@height <- 6
  narrow@width <- 3
  expect_no_message(pl_panels(narrow))
})

# mark_bar() + discrete position scale, size scale + size legend,
# and stacked legends.

test_that("colour + size produce two stacked legend guides", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = qsec, size = hp)
  sc <- vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p))
  guides <- vellumplot:::.legend_guides(sc)
  expect_length(guides, 2)
  expect_identical(
    vapply(guides, function(g) g$kind, character(1)),
    c("color_continuous", "size")
  )
})

# --- guides(fill=) alias match ----------------------------------------------

test_that("guides(fill=) updates the manual fill scale instead of shadowing it", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_fill_manual(values = c("red", "green", "blue")) |>
    guides(fill = guide_legend(reverse = TRUE))
  # One color/fill scale (the manual one, now carrying the guide) -- not two,
  # where an empty guide-only "color" scale would shadow the palette.
  cf <- Filter(function(s) s@aesthetic %in% c("color", "fill"), p@scales)
  expect_length(cf, 1L)
  expect_identical(cf[[1]]@palette, c("red", "green", "blue"))
  expect_false(is.null(cf[[1]]@guide))
})

test_that("guides(color=) still hides a color legend (alias match keeps working)", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    scale_color_manual(values = c("red", "green", "blue")) |>
    guides(color = "none")
  cf <- Filter(function(s) s@aesthetic %in% c("color", "fill"), p@scales)
  expect_length(cf, 1L)
  expect_identical(cf[[1]]@guide, "none")
  expect_identical(cf[[1]]@palette, c("red", "green", "blue"))
})

test_that("guides(x.sec = , y.sec = ) set the secondary axes' guides, as ggplot2", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(sec.axis = sec_axis(~ . * 2)) |>
    scale_y_continuous(sec.axis = dup_axis())
  expect_no_warning(
    q <- guides(
      p,
      x.sec = guide_axis(angle = 45),
      y.sec = "none",
      color = "none"
    )
  )
  sc <- train_scales(q)
  expect_identical(sc$x$sec$axis_guide$angle, 45)
  expect_identical(sc$y$sec$axis_guide$kind, "none")
  # the primary axes keep theirs, and no stray scale holds the secondary ones
  expect_null(sc$x$axis_guide)
  aes <- vapply(q@scales, function(s) s@aesthetic, "")
  expect_false(any(c("x.sec", "y.sec") %in% aes))
  expect_identical(
    Filter(function(s) s@aesthetic == "color", q@scales)[[1]]@guide,
    "none"
  )
  expect_false(identical(svg_file_of(q), svg_file_of(p)))
  # guides() wins over sec_axis(guide = ), as in ggplot2, whichever comes first
  r <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    guides(x.sec = guide_axis(angle = 90)) |>
    scale_x_continuous(
      sec.axis = sec_axis(~ . * 2, guide = guide_axis(angle = 30))
    )
  expect_identical(train_scales(r)$x$sec$axis_guide$angle, 90)
  # guide_none() and "axis" are taken as in guides(x = )
  expect_identical(
    train_scales(guides(p, x.sec = guide_none()))$x$sec$axis_guide$kind,
    "none"
  )
  expect_identical(
    train_scales(guides(p, x.sec = "axis"))$x$sec$axis_guide$kind,
    "axis"
  )
  # a guide's title names the secondary axis
  expect_identical(
    train_scales(guides(p, x.sec = guide_axis(title = "top")))$x$sec$name,
    "top"
  )
  expect_error(guides(p, x.sec = guide_legend()), "guide_axis")
})

test_that("guides(x.sec = ) on a scale without sec.axis duplicates the axis, untitled, as ggplot2", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  q <- guides(p, x.sec = guide_axis(angle = 90))
  sc <- train_scales(q)$x
  expect_identical(sc$sec$breaks, sc$breaks)
  expect_identical(sc$sec$labels, sc$labels)
  expect_null(sc$sec$name)
  expect_identical(sc$sec$axis_guide$angle, 90)
  # "none" alone draws nothing more
  expect_null(train_scales(guides(p, x.sec = "none"))$x$sec)
  # where no secondary axis can be drawn, it warns and draws the plot
  # without one, rather than abort as for an explicit sec.axis
  expect_warning(
    vellum::as_vellum_scene(
      q |> facet_wrap(~cyl, scales = "free_x")
    ),
    "with free `facet_wrap\\(\\)` scales"
  )
  expect_no_warning(
    vellum::as_vellum_scene(q |> facet_wrap(~cyl, scales = "free_y"))
  )
  expect_warning(
    vellum::as_vellum_scene(q |> coord_polar()),
    "with `coord_polar\\(\\)`"
  )
  # coord_radial() is named as written
  expect_warning(
    vellum::as_vellum_scene(q |> coord_radial()),
    "with `coord_radial\\(\\)`"
  )
  expect_error(
    vellum::as_vellum_scene(
      p |> scale_x_continuous(sec.axis = dup_axis()) |> coord_polar()
    ),
    "not supported"
  )
  # a discrete axis takes the duplicate too, as in ggplot2
  d <- vplot(mtcars) |> mark_point(x = factor(cyl), y = mpg)
  expect_no_warning(vellum::as_vellum_scene(guides(d, x.sec = guide_axis())))
  expect_identical(
    train_scales(guides(d, x.sec = guide_axis()))$x$sec$labels,
    c("4", "6", "8")
  )
})

test_that("a guide named by a string is the guide its guide_*() function builds", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  guide_of <- function(plot) plot@scales[[length(plot@scales)]]@guide
  expect_identical(guide_of(guides(p, colour = "legend")), guide_legend())
  expect_identical(guide_of(guides(p, color = "colorbar")), guide_colourbar())
  expect_identical(
    guide_of(guides(p, color = "colorsteps")),
    guide_coloursteps()
  )
  expect_identical(guide_of(guides(p, color = "bins")), guide_bins())
  expect_identical(guide_of(guides(p, x = "axis")), guide_axis())
  expect_identical(guide_of(guides(p, color = "none")), "none")
  # a continuous colour scale under "legend" draws one key per break
  keyed <- vellumplot:::.build_panels(guides(p, color = "legend"))
  expect_false(is.null(keyed$scales$color$keyed))
  bar <- vellumplot:::.build_panels(p)
  expect_null(bar$scales$color$keyed)
})

test_that("a position scale takes its axis guide as the string \"axis\"", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(guide = "axis")
  expect_identical(
    vellumplot:::.build_panels(p)$scales$x$axis_guide$kind,
    "axis"
  )
  expect_error(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      scale_x_continuous(guide = "legend"),
    "must be"
  )
})

test_that("an unknown guide string is an error naming the valid ones", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  expect_error(guides(p, color = "circles"), "names no guide")
  expect_error(guides(p, color = "circles"), "colourbar")
})

test_that("a guide that cannot draw its aesthetic warns and draws none", {
  # ggplot2 4.0.3 warns "`guide_legend()` cannot be used for x" and the
  # like, and replaces the guide with guide_none(): no axis, no legend
  d <- data.frame(h = c(1, 3), a = 1:2, g = c("u", "v"))
  p <- vplot(d) |> mark_point(x = h, y = a, color = g)
  for (guide in list("legend", guide_legend(), "bins")) {
    expect_warning(
      q <- p |> guides(x = guide),
      "cannot be used for x.*no axis"
    )
    expect_identical(build_panels(q)$scales$x$axis_guide$kind, "none")
  }
  # a legend guide warns when its scale is built, as ggplot2 checks it
  for (guide in list("axis", guide_axis())) {
    q <- expect_no_warning(p |> guides(colour = guide))
    expect_warning(
      kinds <- guide_kinds(q),
      "`guide_axis\\(\\)` cannot be used for colour.*no legend"
    )
    expect_length(kinds, 0)
  }
  ps <- vplot(d) |> mark_point(x = h, y = a, size = h)
  for (guide in list("colourbar", guide_coloursteps(), guide_bivariate())) {
    q <- ps |> guides(size = guide)
    expect_warning(kinds <- guide_kinds(q), "cannot be used for size")
    expect_length(kinds, 0)
  }
  # a guide for an aesthetic the plot does not map stays silent
  expect_no_warning(guide_kinds(p |> guides(size = "colourbar")))
  # guides that fit stay silent
  expect_no_warning(
    guide_kinds(p |> guides(x = guide_axis(angle = 45), colour = "legend"))
  )
  expect_no_warning(guide_kinds(
    vplot(d) |> mark_point(x = h, y = a, fill = h) |> guides(fill = "colourbar")
  ))
})

test_that("a colour bar on a discrete colour scale warns and draws no legend", {
  # ggplot2 4.0.3 warns "`guide_colourbar()` needs continuous scales." and
  # draws no legend
  d <- data.frame(h = c(1, 3), a = 1:2, g = c("u", "v"))
  p <- vplot(d) |> mark_point(x = h, y = a, color = g)
  for (guide in list("colourbar", guide_colourbar(), guide_coloursteps())) {
    q <- p |> guides(colour = guide)
    expect_warning(
      kinds <- guide_kinds(q),
      "needs a continuous .*colour is discrete"
    )
    expect_length(kinds, 0)
  }
  # a continuous colour takes either without a word
  pc <- vplot(d) |> mark_point(x = h, y = a, color = h)
  expect_no_warning(guide_kinds(pc |> guides(colour = "colourbar")))
  expect_no_warning(guide_kinds(pc |> guides(colour = "coloursteps")))
})
