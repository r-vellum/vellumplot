# The legend keys of filled marks take the layer alpha, as ggplot2's
# draw_key_rect() / draw_key_polygon() do. A density's default fill alpha
# reaches the key's fill and leaves its outline opaque; a set alpha
# reaches fill and outline alike, as the mark draws them.

# The legend's key rects (fill, col, alpha) in drawing order: every grob_rect
# inside the legend viewport but the key boxes behind the glyphs.
ka_rects <- function(p) {
  s <- vellum::vl_as_scene_spec(vellum::as_vellum_scene(p))
  val <- function(x) if (is.list(x)) x$v else x
  out <- list()
  walk <- function(node, inside) {
    nm <- val(node$name)
    if (identical(nm, "legend-key-box")) {
      return()
    }
    if (is.character(nm) && length(nm) == 1L && grepl("legend", nm)) {
      inside <- TRUE
    }
    if (inside && identical(node$class, "grob_rect") && is.list(node$gp)) {
      g <- node$gp
      a <- val(g$alpha)
      out[[length(out) + 1L]] <<- data.frame(
        fill = format(val(g$fill) %||% NA),
        col = format(val(g$col) %||% NA),
        alpha = if (is.null(a)) NA_real_ else as.numeric(a)
      )
    }
    for (ch in node) {
      if (is.list(ch)) walk(ch, inside)
    }
  }
  walk(s$root, FALSE)
  do.call(rbind, out)
}

ka_strip <- data.frame(x = 1:10, y = 1:10, g = rep(c("a", "b"), 5))

test_that("data_id keys are written as vellum writes a grob's keys", {
  d <- data.frame(x = c(1e5, 100001, 0.1 + 0.2, -2e6), y = 1:4)
  p <- vplot(d) |> mark_point(x = x, y = y, data_id = x)
  svg <- plot_svg(p)
  keys <- regmatches(svg, gregexpr('data-key="[^"]*"', svg))[[1]]
  expect_identical(
    keys,
    sprintf('data-key="%s"', c("100000", "100001", "0.3", "-2000000"))
  )
  expect_identical(
    .key_text(c(1e5, 1e20, 0.5, NA, Inf)),
    c("100000", "1e+20", "0.5", NA, "Inf")
  )
  expect_identical(.key_text(c(1L, 100000L)), c("1", "100000"))
})

test_that("density keys take the default fill alpha", {
  for (th in list(identity, theme_dark)) {
    k <- ka_rects(th(
      vplot(mtcars) |> mark_density(x = mpg, fill = factor(cyl))
    ))
    expect_identical(k$alpha, rep(0.8, 3))
  }
})

test_that("density keys take a set alpha", {
  k <- ka_rects(
    vplot(mtcars) |> mark_density(x = mpg, fill = factor(cyl), alpha = 0.3)
  )
  expect_identical(k$alpha, rep(0.3, 3))
})

test_that("a density key's outline stays opaque under the default alpha", {
  k <- ka_rects(
    vplot(mtcars) |> mark_density(x = mpg, fill = factor(cyl), color = "black")
  )
  # each key is a see-through fill under an opaque outline
  expect_identical(nrow(k), 6L)
  expect_identical(k$alpha[c(1, 3, 5)], rep(0.8, 3))
  expect_true(all(k$col[c(1, 3, 5)] == "NA"))
  expect_true(all(is.na(k$alpha[c(2, 4, 6)])))
  expect_true(all(k$fill[c(2, 4, 6)] == "NA"))
  expect_true(all(k$col[c(2, 4, 6)] == "black"))
  # a merged fill + colour legend does the same
  m <- ka_rects(
    vplot(mtcars) |>
      mark_density(x = mpg, fill = factor(cyl), color = factor(cyl))
  )
  expect_identical(m$alpha, rep(c(0.8, NA), 3))
})

test_that("a set alpha reaches the key's outline, as it does the mark's", {
  k <- ka_rects(
    vplot(mtcars) |>
      mark_density(x = mpg, fill = factor(cyl), color = "black", alpha = 0.5)
  )
  expect_identical(nrow(k), 3L)
  expect_identical(k$alpha, rep(0.5, 3))
  expect_true(all(k$col == "black"))
})

test_that("area-like marks pass a set alpha to their keys", {
  cases <- list(
    area = vplot(ka_strip) |> mark_area(x = x, y = y, fill = g, alpha = 0.4),
    ribbon = vplot(ka_strip) |>
      mark_ribbon(x = x, ymin = y - 1, ymax = y + 1, fill = g, alpha = 0.4),
    bar = vplot(transform(mtcars, g = factor(cyl))) |>
      mark_bar(x = factor(gear), fill = g, alpha = 0.4),
    tile = vplot(expand.grid(x = 1:2, y = 1:2)) |>
      mark_tile(x = x, y = y, fill = factor(x), alpha = 0.4),
    boxplot = vplot(ka_strip) |>
      mark_boxplot(x = g, y = y, fill = g, alpha = 0.4)
  )
  for (nm in names(cases)) {
    k <- ka_rects(cases[[nm]])
    expect_true(nrow(k) >= 2L, label = nm)
    expect_true(all(k$alpha == 0.4), label = nm)
  }
  # a colour-outlined violin key (an outlined box) too
  v <- ka_rects(
    vplot(ka_strip) |> mark_violin(x = g, y = y, color = g, alpha = 0.4)
  )
  expect_true(all(v$alpha == 0.4))
})

test_that("keys stay opaque without an alpha", {
  k <- ka_rects(vplot(ka_strip) |> mark_area(x = x, y = y, fill = g))
  expect_true(all(is.na(k$alpha)))
  k <- ka_rects(
    vplot(ka_strip) |> mark_area(x = x, y = y, fill = g, color = "black")
  )
  expect_identical(nrow(k), 2L)
  expect_true(all(is.na(k$alpha)))
})

test_that("a mapped alpha keeps its own legend and the fill keys opaque", {
  # alpha mapped to another variable: its legend draws the alphas, the fill
  # keys stay opaque (ggplot2 does the same)
  p <- suppressWarnings(
    vplot(mtcars) |>
      mark_density(x = mpg, fill = factor(cyl), alpha = factor(am))
  )
  k <- suppressWarnings(ka_rects(p))
  expect_identical(nrow(k), 3L)
  expect_true(all(is.na(k$alpha)))
  sc <- suppressWarnings(
    vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p))
  )
  expect_false(is.null(sc$alpha))
  # alpha mapped to the fill variable merges into one legend of alphas
  m <- suppressWarnings(ka_rects(
    vplot(mtcars) |>
      mark_density(x = mpg, fill = factor(cyl), alpha = factor(cyl))
  ))
  expect_length(unique(m$alpha), 3L)
  expect_false(any(m$alpha == 0.8))
})

test_that("override.aes alpha still wins", {
  k <- ka_rects(
    vplot(mtcars) |>
      mark_density(x = mpg, fill = factor(cyl)) |>
      guides(fill = guide_legend(override.aes = list(alpha = 1)))
  )
  expect_identical(k$alpha, rep(1, 3))
})

# Point and line keys take a constant layer alpha too, as ggplot2's
# draw_key_point() / draw_key_path() do.

# The legend's key grobs of `class` (alpha, col) in drawing order.
ka_keys <- function(p, class = c("grob_points", "grob_segments")) {
  s <- vellum::vl_as_scene_spec(vellum::as_vellum_scene(p))
  val <- function(x) if (is.list(x)) x$v else x
  out <- list()
  walk <- function(node, inside) {
    nm <- val(node$name)
    if (is.character(nm) && length(nm) == 1L && grepl("legend", nm)) {
      inside <- TRUE
    }
    if (inside && isTRUE(node$class %in% class) && is.list(node$gp)) {
      a <- val(node$gp$alpha)
      out[[length(out) + 1L]] <<- data.frame(
        class = node$class,
        alpha = if (is.null(a)) NA_real_ else as.numeric(a)
      )
    }
    for (ch in node) {
      if (is.list(ch)) walk(ch, inside)
    }
  }
  walk(s$root, FALSE)
  do.call(rbind, out)
}

ka_df <- data.frame(
  x = 1:6,
  y = c(2, 4, 3, 5, 4, 6),
  g = rep(c("a", "b"), 3),
  s = 1:6
)

test_that("point and line keys take a set alpha", {
  cases <- list(
    point = vplot(ka_df) |> mark_point(x = x, y = y, color = g, alpha = 0.4),
    line = vplot(ka_df) |> mark_line(x = x, y = y, color = g, alpha = 0.4),
    step = vplot(ka_df) |> mark_step(x = x, y = y, color = g, alpha = 0.4),
    segment = vplot(ka_df) |>
      mark_segment(
        x = x,
        y = y,
        xend = x + 1,
        yend = y,
        color = g,
        alpha = 0.4
      ),
    size = vplot(ka_df) |> mark_point(x = x, y = y, size = s, alpha = 0.4),
    shape = vplot(ka_df) |> mark_point(x = x, y = y, shape = g, alpha = 0.4),
    linetype = vplot(ka_df) |>
      mark_line(x = x, y = y, linetype = g, alpha = 0.4),
    linewidth = vplot(ka_df) |>
      mark_line(x = x, y = y, linewidth = s, alpha = 0.4),
    merged = vplot(ka_df) |>
      mark_point(x = x, y = y, color = g, shape = g, alpha = 0.4)
  )
  for (nm in names(cases)) {
    k <- ka_keys(cases[[nm]])
    expect_true(nrow(k) >= 2L, label = nm)
    expect_true(all(k$alpha == 0.4), label = nm)
  }
})

test_that("graph edge and node keys take their layer alpha", {
  g <- igraph::make_ring(6)
  igraph::E(g)$k <- rep(c("a", "b"), 3)
  igraph::V(g)$k <- rep(c("u", "v"), 3)
  e <- ka_keys(
    vgraph(g) |> mark_edges(edge_color = k, edge_alpha = 0.4) |> mark_nodes(),
    "grob_segments"
  )
  expect_identical(e$alpha, rep(0.4, 2))
  n <- ka_keys(
    vgraph(g) |> mark_edges() |> mark_nodes(color = k, alpha = 0.5),
    "grob_points"
  )
  expect_identical(n$alpha, rep(0.5, 2))
})

test_that("point and line keys stay opaque without a set alpha", {
  k <- ka_keys(vplot(ka_df) |> mark_point(x = x, y = y, color = g))
  expect_true(all(is.na(k$alpha)))
  # a smooth's alpha is its band's: the fitted line, the key, stays opaque
  k <- ka_keys(
    vplot(ka_df) |>
      mark_smooth(
        x = x,
        y = y,
        color = g,
        alpha = 0.4,
        method = "lm",
        formula = y ~ x
      )
  )
  expect_true(all(is.na(k$alpha)))
})

test_that("the key takes the alpha of the layer that draws its glyph", {
  # a point key reads the point layer, not an opaque line listed first
  k <- ka_keys(
    vplot(ka_df) |>
      mark_line(x = x, y = y, color = g) |>
      mark_point(x = x, y = y, color = g, alpha = 0.4)
  )
  expect_true(all(k$alpha == 0.4))
  # and an opaque point layer keeps the key opaque beside a see-through bar
  k <- ka_keys(
    vplot(ka_df) |>
      mark_bar(x = g, y = y, fill = g, alpha = 0.3) |>
      mark_point(x = g, y = y, fill = g)
  )
  expect_true(all(is.na(k$alpha)))
})

test_that("a mapped alpha keeps its own legend and the point keys opaque", {
  p <- vplot(ka_df) |> mark_point(x = x, y = y, color = g, alpha = s)
  sc <- vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p))
  expect_false(is.null(sc$alpha))
  expect_null(sc$color$key_alpha)
  expect_length(unique(ka_keys(p, "grob_points")$alpha), 7L)
})

test_that("override.aes alpha still wins over a set alpha", {
  k <- ka_keys(
    vplot(ka_df) |>
      mark_point(x = x, y = y, color = g, alpha = 0.4) |>
      guides(color = guide_legend(override.aes = list(alpha = 1)))
  )
  expect_true(all(k$alpha == 1))
  k <- ka_keys(
    vplot(ka_df) |>
      mark_point(x = x, y = y, size = s, alpha = 0.4) |>
      guides(size = guide_legend(override.aes = list(alpha = 0.9)))
  )
  expect_true(all(k$alpha == 0.9))
})

# Point legend keys take the layer's constant point size (with its
# shape's size factor), capped at half the key side; a size legend keeps its
# mapped sizes.
# A point key is no smaller than the theme's `legend.key.point.min`
# (default 1 mm, an unsized point's radius), so tiny points keep readable keys.
# Line, line-width, line-only merged and alpha keys draw in their
# layer's ink -- its constant colour, else its default (black, the theme's
# ink) -- not grey35 / grey20.

# The legend's point and segment grobs: class, shape, fill, outline, size (mm).
legend_keys <- function(p) {
  s <- vellum::vl_as_scene_spec(vellum::as_vellum_scene(p))
  val <- function(x) if (is.list(x)) x$v else x
  out <- list()
  walk <- function(node, inside) {
    nm <- val(node$name)
    if (is.character(nm) && length(nm) == 1L && grepl("legend", nm)) {
      inside <- TRUE
    }
    if (inside && isTRUE(node$class %in% c("grob_points", "grob_segments"))) {
      out[[length(out) + 1L]] <<- data.frame(
        class = node$class,
        shape = as.character(val(node$shape) %||% NA)[1],
        fill = format(val(node$gp$fill) %||% NA)[1],
        col = format(val(node$gp$col) %||% NA)[1],
        size = val(node$size$value)[1] %||% NA_real_
      )
    }
    for (ch in node) {
      if (is.list(ch)) walk(ch, inside)
    }
  }
  walk(s$root, FALSE)
  do.call(rbind, out)
}

mt <- transform(mtcars, fcyl = factor(cyl))
ec <- data.frame(
  x = rep(1:10, 2),
  y = c(1:10, 10:1),
  g = rep(c("a", "b"), each = 10)
)

test_that("shape and colour keys take the layer's constant point size", {
  k <- legend_keys(
    vplot(mt) |>
      mark_point(x = wt, y = mpg, shape = fcyl, size = 1) |>
      scale_shape_manual(values = c(16, 17, 15))
  )
  # pch 16, 17 (at R's size for it), 15
  expect_equal(
    k$size,
    c(1, sqrt(4 * pi / (3 * sqrt(3))), 1)
  )
  k <- legend_keys(
    vplot(mt) |> mark_point(x = wt, y = mpg, color = fcyl, size = 1.2)
  )
  expect_equal(unique(k$size), 1.2)
})

test_that("a large constant point size is capped at half the key side", {
  k <- legend_keys(
    vplot(mt) |> mark_point(x = wt, y = mpg, color = fcyl, size = 6)
  )
  expect_equal(unique(k$size), 2)
  # no constant size: half the key side, as before
  k <- legend_keys(vplot(mt) |> mark_point(x = wt, y = mpg, color = fcyl))
  expect_equal(unique(k$size), 2)
})

test_that("a merged colour + shape legend takes the constant point size", {
  k <- legend_keys(
    vplot(mt) |>
      mark_point(x = wt, y = mpg, color = fcyl, shape = fcyl, size = 1)
  )
  expect_equal(k$size[k$shape == "circle"], 1)
})

test_that("a size legend keeps its mapped sizes", {
  base <- legend_keys(vplot(mt) |> mark_point(x = wt, y = mpg, size = hp))
  k <- legend_keys(
    vplot(mt) |> mark_point(x = wt, y = mpg, size = hp, shape = 17)
  )
  expect_equal(k$size, base$size * sqrt(4 * pi / (3 * sqrt(3))))
  expect_gt(length(unique(k$size)), 1)
})

test_that("line keys draw in the layer's ink, not grey35", {
  lt <- legend_keys(vplot(ec) |> mark_line(x = x, y = y, linetype = g))
  expect_identical(unique(lt$col), "black")
  lw <- legend_keys(
    vplot(ec) |> mark_line(x = x, y = y, group = g, linewidth = y)
  )
  expect_identical(unique(lw$col), "black")
  # the layer's constant colour
  red <- legend_keys(
    vplot(ec) |> mark_line(x = x, y = y, linetype = g, color = "red")
  )
  expect_identical(unique(red$col), "red")
  # a line-only merged legend
  mg <- suppressWarnings(legend_keys(
    vplot(ec) |> mark_line(x = x, y = y, linetype = g, alpha = g)
  ))
  expect_identical(unique(mg$col), "black")
})

test_that("line keys take the theme's ink", {
  lt <- legend_keys(
    vplot(ec) |> mark_line(x = x, y = y, linetype = g) |> theme_cyberpunk()
  )
  # theme_cyberpunk()'s ink, as its lines are drawn
  expect_identical(unique(tolower(lt$col)), "#c7d0f0")
})

test_that("alpha keys of a point layer take its colour and size", {
  k <- legend_keys(vplot(mt) |> mark_point(x = wt, y = mpg, alpha = hp))
  expect_identical(unique(k$fill), "black")
  k <- legend_keys(
    vplot(mt) |>
      mark_point(x = wt, y = mpg, alpha = hp, color = "navy", size = 1.5)
  )
  expect_identical(unique(k$fill), "navy")
  expect_equal(unique(k$size), 1.5)
  # a bar layer keeps the neutral grey
  k <- legend_keys(
    vplot(mt) |> mark_bar(x = fcyl, y = mpg, alpha = hp, stat = "identity")
  )
  expect_identical(unique(k$fill), "grey20")
})

test_that("SVG icon shape keys keep the key size, whatever the layer size", {
  icons <- c(
    a = "M0 0 L10 0 L10 10 Z",
    b = "M0 0 L10 10 L0 10 Z",
    c = "M5 0 L10 10 L0 10 Z"
  )
  p <- suppressWarnings(
    vplot(mt) |>
      mark_point(x = wt, y = mpg, shape = fcyl, size = 1.5) |>
      scale_shape_manual(values = unname(icons))
  )
  expect_no_error(vellum::as_vellum_scene(p))
  half <- vellumplot:::.key_point_size(
    list(size = 1.5),
    list(key = 4),
    icons[[1]]
  )
  expect_equal(half, 2)
  expect_equal(
    vellumplot:::.key_point_size(list(size = 1.5), list(key = 4), "circle"),
    1.5
  )
})

test_that("a tiny constant point size keys at the minimum key size", {
  # colour keys
  k <- legend_keys(
    vplot(mt) |> mark_point(x = wt, y = mpg, color = fcyl, size = 0.4)
  )
  expect_equal(unique(k$size), 1)
  # shape keys keep their shape's size factor on top of the minimum
  k <- legend_keys(
    vplot(mt) |>
      mark_point(x = wt, y = mpg, shape = fcyl, size = 0.3) |>
      scale_shape_manual(values = c(16, 17, 15))
  )
  expect_equal(k$size, c(1, sqrt(4 * pi / (3 * sqrt(3))), 1))
  # merged colour + shape keys
  k <- legend_keys(
    vplot(mt) |>
      mark_point(x = wt, y = mpg, color = fcyl, shape = fcyl, size = 0.5)
  )
  expect_equal(k$size[k$shape == "circle"], 1)
  # alpha keys
  k <- legend_keys(
    vplot(mt) |> mark_point(x = wt, y = mpg, alpha = hp, size = 0.2)
  )
  expect_equal(unique(k$size), 1)
})

test_that("sizes above the minimum key unchanged", {
  k <- legend_keys(
    vplot(mt) |> mark_point(x = wt, y = mpg, color = fcyl, size = 1)
  )
  expect_equal(unique(k$size), 1)
  k <- legend_keys(
    vplot(mt) |> mark_point(x = wt, y = mpg, color = fcyl, size = 1.8)
  )
  expect_equal(unique(k$size), 1.8)
  # the cap at half the key side still holds
  k <- legend_keys(
    vplot(mt) |> mark_point(x = wt, y = mpg, color = fcyl, size = 5)
  )
  expect_equal(unique(k$size), 2)
})

test_that("a size legend keeps tiny mapped sizes below the minimum", {
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, size = hp) |>
    scale_size(range = c(0.1, 0.6))
  k <- legend_keys(p)
  expect_gt(length(unique(k$size)), 1)
  expect_true(all(k$size < 1))
  # a raised minimum leaves them alone too
  k2 <- legend_keys(p |> theme(legend.key.point.min = 1.5))
  expect_equal(k2$size, k$size)
  # as does an override.aes size on a colour key
  k <- legend_keys(
    vplot(mt) |>
      mark_point(x = wt, y = mpg, color = fcyl, size = 0.3) |>
      guides(color = guide_legend(override.aes = list(size = 0.5)))
  )
  expect_equal(unique(k$size), 0.5)
})

test_that("legend.key.point.min is themeable and validated", {
  p <- vplot(mt) |> mark_point(x = wt, y = mpg, color = fcyl, size = 0.4)
  k <- legend_keys(p |> theme(legend.key.point.min = 1.6))
  expect_equal(unique(k$size), 1.6)
  # 0 restores the layer's own size
  k <- legend_keys(p |> theme(legend.key.point.min = 0))
  expect_equal(unique(k$size), 0.4)
  # a minimum past the key keeps to half the key side
  k <- legend_keys(p |> theme(legend.key.point.min = 5))
  expect_equal(unique(k$size), 2)
  # no constant size: half the key side, whatever the minimum
  k <- legend_keys(
    vplot(mt) |>
      mark_point(x = wt, y = mpg, color = fcyl) |>
      theme(legend.key.point.min = 0.5)
  )
  expect_equal(unique(k$size), 2)
  expect_error(theme(p, legend.key.point.min = -1), "legend.key.point.min")
  expect_error(theme(p, legend.key.point.min = "big"), "legend.key.point.min")
})

# Per-layer data: a layer overrides the plot data.

hi <- mtcars[which.max(mtcars$mpg), , drop = FALSE]

test_that("a layer resolves against its own data", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_point(data = hi, x = wt, y = mpg)
  r <- vellumplot:::.resolve_layers(p)
  expect_identical(r[[1]]$n, nrow(mtcars))
  expect_identical(r[[2]]$n, 1L)
  expect_identical(r[[2]]$values$x, hi$wt)
})

test_that("layer data must be a data frame", {
  expect_error(
    vplot(mtcars) |> mark_point(x = wt, y = mpg, data = 1:3),
    "data frame"
  )
})

test_that("layer data given as a function or formula applies to the plot data", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_point(x = wt, y = mpg, color = "red", data = ~ subset(.x, cyl == 4))
  expect_identical(p@layers[[2]]@data, subset(mtcars, cyl == 4))
  r <- vellumplot:::.resolve_layers(p)
  expect_identical(r[[2]]$n, sum(mtcars$cyl == 4))
  f <- vplot(mtcars) |>
    mark_text(x = wt, y = mpg, label = cyl, data = function(d) head(d, 3))
  expect_identical(f@layers[[1]]@data, head(mtcars, 3))
  expect_no_error(vellum::as_vellum_scene(p))
  expect_error(
    vplot(mtcars) |> mark_point(x = wt, y = mpg, data = ~ nrow(.x)),
    "must return a data frame"
  )
  expect_error(
    vplot(mtcars) |> mark_point(x = wt, y = mpg, data = y ~ x),
    "one-sided formula"
  )
})

test_that("an own-data layer expands the shared scales", {
  far <- data.frame(wt = 99, mpg = 0)
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_point(data = far, x = wt, y = mpg)
  sc <- train_scales(p)
  expect_gte(sc$x$domain[2], 99)
  expect_lte(sc$y$domain[1], 0)
})

test_that("under faceting, own-data WITH the facet var is subset per panel", {
  d2 <- data.frame(wt = c(2, 3, 4), mpg = c(30, 20, 15), cyl = c(4, 6, 8))
  p <- cars_pts() |>
    facet_wrap(~cyl) |>
    mark_point(data = d2, x = wt, y = mpg, color = "red")
  built <- build_panels(p)
  ns <- vapply(built$panels, function(pp) pp$resolved[[2]]$n, integer(1))
  expect_identical(ns, c(1L, 1L, 1L))
})

test_that("under faceting, own-data WITHOUT the facet var draws on every panel", {
  d3 <- data.frame(wt = 4, mpg = 30) # no cyl
  p <- cars_pts() |>
    facet_wrap(~cyl) |>
    mark_text(data = d3, x = wt, y = mpg, label = "*")
  built <- build_panels(p)
  ns <- vapply(built$panels, function(pp) pp$resolved[[2]]$n, integer(1))
  expect_true(all(ns == 1L))
})

test_that("two layers with different data both render", {
  expect_renders(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      mark_point(data = hi, x = wt, y = mpg, color = "red", size = 4)
  )
})

test_that("the layer print marks an own-data layer", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, data = hi)
  expect_match(
    vellumplot:::.format_layer(p@layers[[1]]),
    "own data",
    fixed = TRUE
  )
})

test_that("pooling a factor and a character keeps every category", {
  expect_setequal(
    vellumplot:::.cat_levels(list(factor(c("a", "b")), c("a", "b", "c"))),
    c("a", "b", "c")
  )
})

test_that("numeric categories drawn discretely order numerically", {
  expect_identical(
    vellumplot:::.cat_levels(c(1, 2, 10, 10, 2)),
    c("1", "2", "10")
  )
})

test_that("a mapping of neither length 1 nor the row count aborts, as in ggplot2", {
  expect_snapshot(error = TRUE, {
    vellum::as_vellum_scene(
      vplot(mtcars) |> mark_point(x = wt, y = c(1, 2, 3))
    )
  })
  # under facets too, where each panel would otherwise recycle it
  expect_error(
    vellum::as_vellum_scene(
      vplot(mtcars) |> mark_point(x = wt, y = 1:11) |> facet_wrap(~cyl)
    ),
    class = "vellumplot_error_mapping_length"
  )
  # length 1 and the row count are fine, and so is a constant vector of
  # reference lines, as ggplot2's `geom_hline(yintercept = c(15, 25))`
  expect_no_error(vellum::as_vellum_scene(
    vplot(mtcars) |> mark_point(x = wt, y = mean(mpg)) |> facet_wrap(~cyl)
  ))
  expect_no_error(vellum::as_vellum_scene(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      mark_rule(yintercept = c(15, 25))
  ))
})

test_that("a layer resolves numbers as categories only through its resolve context", {
  d <- data.frame(x = c(3, 1, 2), y = 1:3)
  p <- vplot(d) |> mark_point(x = x, y = y) |> scale_x_discrete()
  layer <- p@layers[[1]]
  ctx <- vellumplot:::.resolve_ctx(p, layer)
  expect_identical(ctx$discrete_pos, "x")
  expect_identical(
    vellumplot:::.resolve_layer(layer, d, ctx)$values$x,
    c("3", "1", "2")
  )
  expect_true(is.numeric(vellumplot:::.resolve_layer(layer, d, NULL)$values$x))
  # a continuous axis passes no discrete channels
  p2 <- vplot(d) |> mark_point(x = x, y = y)
  expect_null(vellumplot:::.resolve_ctx(p2, p2@layers[[1]])$discrete_pos)
})

test_that("a POSIXlt column trains a date-time scale in its own time zone", {
  d <- data.frame(y = 1:3)
  d$t <- strptime(
    c("2024-01-01 00:00", "2024-01-01 01:00", "2024-01-01 02:00"),
    "%Y-%m-%d %H:%M",
    tz = "UTC"
  )
  expect_s3_class(d$t, "POSIXlt")
  ct <- d
  ct$t <- as.POSIXct(d$t)
  lt_x <- build_panels(vplot(d) |> mark_line(x = t, y = y))$scales$x
  ct_x <- build_panels(vplot(ct) |> mark_line(x = t, y = y))$scales$x
  expect_identical(lt_x$type, "continuous")
  expect_identical(lt_x$time_unit, "second")
  expect_identical(lt_x$labels, ct_x$labels)
  expect_equal(lt_x$breaks, ct_x$breaks)
  # a computed POSIXlt mapping and a POSIXlt colour do the same
  computed <- build_panels(
    vplot(ct) |> mark_line(x = as.POSIXlt(t), y = y)
  )$scales$x
  expect_identical(computed$labels, ct_x$labels)
  col <- build_panels(vplot(d) |> mark_point(x = y, y = y, color = t))
  expect_identical(col$scales$color$type, "continuous")
  expect_identical(col$scales$color$time_zone, "UTC")
  expect_renders(vplot(d) |> mark_line(x = t, y = y))
})

test_that("the resolved layers of a counting bar on a binned scale count per bin", {
  d <- data.frame(x = c(0.25, 1.3, 1.7, 2.2, 4.6, 4.8, 7.1, 9.9))
  p <- vplot(d) |> mark_bar(x = x) |> scale_x_binned()
  r <- resolve1(p)
  drawn <- .build_panels(p)$panels[[1]]$resolved[[1]]$values
  expect_identical(r$values$x, drawn$x)
  expect_identical(r$values$y, drawn$y)
  expect_equal(sum(r$values$y), nrow(d))
})
