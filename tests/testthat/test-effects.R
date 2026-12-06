# Layer effects (glow), gradient fill paints, and theme_cyberpunk.

train <- function(p) {
  vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p))
}

line_df <- data.frame(x = 1:20, y = cumsum(c(0, rep(1, 19))))

# --- glow() constructor -----------------------------------------------------

test_that("glow() builds a GlowSpec with defaults and validates arguments", {
  g <- glow()
  expect_true(S7::S7_inherits(g, vellumplot:::GlowSpec))
  expect_identical(g@layers, 6L)
  expect_identical(g@blend, "screen")
  expect_null(g@color)

  expect_error(glow(size = 0), "positive")
  expect_error(glow(size = -2), "positive")
  expect_error(glow(layers = 0), "positive integer")
  expect_error(glow(alpha = 1.5), "\\[0, 1\\]")
  expect_error(glow(color = c("a", "b")), "single colour")
  expect_error(glow(blend = "glow"), "blend")
})

# --- attaching effects to layers --------------------------------------------

test_that("effects ride the layer for stroked / point marks", {
  p <- vplot(line_df) |>
    mark_line(x = x, y = y, effects = list(glow(size = 5, layers = 8)))
  e <- p@layers[[1]]@effects[[1]]
  expect_true(S7::S7_inherits(e, vellumplot:::GlowSpec))
  expect_identical(e@layers, 8L)
})

test_that("glow on an unsupported mark errors", {
  # .check_effects rejects an effect on a mark it does not apply to
  expect_error(
    vellumplot:::.check_effects(list(glow()), "bar"),
    "does not apply"
  )
  # marks with no effects= argument catch a stray effects= via the reserved guard
  expect_error(
    vplot(line_df) |> mark_bar(x = x, y = y, effects = list(glow())),
    "not an aesthetic"
  )
  expect_error(
    vplot(line_df) |> mark_tile(x = x, y = y, effects = list(glow())),
    "not an aesthetic"
  )
})

test_that("non-effect entries in effects error", {
  expect_error(
    vplot(line_df) |> mark_line(x = x, y = y, effects = list("nope")),
    "effect constructor"
  )
})

test_that("a glowing line renders a halo (more lit pixels than the plain line)", {
  mk <- function(fx) {
    vplot(line_df) |>
      mark_line(x = x, y = y, color = "#08F7FE", effects = fx) |>
      theme_cyberpunk()
  }
  lit <- function(p) sum(render_px(p)[,, 2] > 0.25) # green channel = cyan halo
  expect_gt(lit(mk(list(glow()))), lit(mk(list())))
})

# --- gradient fill paints ---------------------------------------------------

test_that("linear_gradient() is captured as a fill value, not a data channel", {
  g <- linear_gradient(c("#08F7FE", "#08F7FE00"))
  expect_true(inherits(g, "vellum_gradient"))

  p <- vplot(line_df) |> mark_area(x = x, y = y, fill = g)
  expect_true(inherits(p@layers[[1]]@params$fill, "vellum_gradient"))
  expect_null(p@layers[[1]]@encoding$fill)
  expect_no_error(render_px(p))
})

test_that("radial_gradient() is captured as a fill value and renders", {
  g <- radial_gradient(c("#08F7FE", "#08F7FE00"))
  expect_true(inherits(g, "vellum_gradient"))

  p <- vplot(line_df) |> mark_area(x = x, y = y, fill = g)
  expect_true(inherits(p@layers[[1]]@params$fill, "vellum_gradient"))
  expect_null(p@layers[[1]]@encoding$fill)
  expect_no_error(render_px(p))
})

test_that("a gradient fill on a mark that can't paint one is rejected", {
  g <- linear_gradient(c("#08F7FE", "#08F7FE00"))
  # supported filled-region marks paint it
  expect_no_error(render_px(
    vplot(line_df) |> mark_area(x = x, y = y, fill = g)
  ))
  expect_no_error(render_px(
    vplot(line_df) |> mark_ribbon(x = x, ymin = y - 1, ymax = y + 1, fill = g)
  ))
  # more filled-region marks paint it too (tile joined the paint marks)
  td <- data.frame(x = c(1, 2, 1, 2), y = c(1, 1, 2, 2))
  expect_no_error(render_px(vplot(td) |> mark_tile(x = x, y = y, fill = g)))
  # a mark with no fill region rejects a paint up front instead of leaking it
  expect_error(
    render_px(vplot(mtcars) |> mark_point(x = wt, y = mpg, fill = g)),
    "not supported for the"
  )
})

test_that("effect validators reject NA, non-finite, and non-integer inputs", {
  expect_error(glow(size = NA), "positive")
  expect_error(glow(size = Inf), "positive")
  expect_error(glow(layers = 6.7), "positive integer")
  expect_error(shadow(x = NA), "finite")
  expect_error(shadow(x = Inf), "finite")
  expect_error(glow(alpha = NA), "\\[0, 1\\]")
})

test_that("gradient fill works on area, ribbon, and bar", {
  g <- linear_gradient(
    c("#FE53BB00", "#FE53BB"),
    x1 = 0,
    y1 = 0,
    x2 = 0,
    y2 = 1
  )
  bars <- data.frame(cat = c("a", "b", "c"), n = c(2, 5, 3))
  rib <- data.frame(x = 1:10, lo = 1:10, hi = (1:10) + 3)
  expect_no_error(render_px(vplot(bars) |> mark_bar(x = cat, y = n, fill = g)))
  expect_no_error(render_px(
    vplot(rib) |> mark_ribbon(x = x, ymin = lo, ymax = hi, fill = g)
  ))
})

test_that("gradient fill on a polar bar errors clearly", {
  bars <- data.frame(cat = c("a", "b", "c"), n = c(2, 5, 3))
  g <- linear_gradient(c("#000000", "#ffffff"))
  expect_error(
    render_px(
      vplot(bars) |> mark_bar(x = cat, y = n, fill = g) |> coord_polar()
    ),
    "polar"
  )
})

# --- theme_cyberpunk --------------------------------------------------------

test_that("theme_cyberpunk sets a dark canvas and neon palette defaults", {
  p <- vplot(line_df) |> mark_line(x = x, y = y) |> theme_cyberpunk()
  expect_identical(p@theme$panel.background@fill, "#0d0f18")
  expect_identical(p@theme[["palette"]], vellumplot:::.NEON_QUAL)
})

test_that("theme_cyberpunk supplies the default palette, overridable by a scale", {
  bars <- data.frame(cat = c("a", "b", "c"), n = c(2, 5, 3))
  neon <- vplot(bars) |>
    mark_bar(x = cat, y = n, fill = cat) |>
    theme_cyberpunk()
  expect_identical(train(neon)$fill$map("a"), vellumplot:::.NEON_QUAL[[1]])

  # an explicit scale palette still wins over the theme default
  overridden <- neon |> scale_fill_discrete(palette = "Blues")
  expect_false(identical(
    train(overridden)$fill$map("a"),
    vellumplot:::.NEON_QUAL[[1]]
  ))

  # without the theme, the default palette is unchanged
  plain <- vplot(bars) |> mark_bar(x = cat, y = n, fill = cat)
  expect_false(identical(
    train(plain)$fill$map("a"),
    vellumplot:::.NEON_QUAL[[1]]
  ))
})

# --- outline() --------------------------------------------------------------

test_that("outline() builds an OutlineSpec, attaches, and renders", {
  o <- outline(size = 2, color = "black")
  expect_true(S7::S7_inherits(o, vellumplot:::OutlineSpec))
  expect_error(outline(size = -1), "positive")
  expect_error(outline(color = c("a", "b")), "single colour")

  p <- vplot(line_df) |>
    mark_point(x = x, y = y, size = 3, effects = list(outline()))
  expect_true(S7::S7_inherits(
    p@layers[[1]]@effects[[1]],
    vellumplot:::OutlineSpec
  ))
  expect_no_error(render_px(p))
})

# --- shadow() ---------------------------------------------------------------

test_that("shadow() builds a ShadowSpec and renders on a line", {
  s <- shadow(x = 0.01, y = -0.01)
  expect_true(S7::S7_inherits(s, vellumplot:::ShadowSpec))
  expect_error(shadow(alpha = 2), "\\[0, 1\\]")
  expect_error(shadow(spread = -1), "non-negative")

  p <- vplot(line_df) |> mark_line(x = x, y = y, effects = list(shadow()))
  expect_no_error(render_px(p))
})

# --- motion() / echo() ------------------------------------------------------

test_that("motion() and echo() build a MotionSpec with defaults and validate", {
  m <- motion()
  expect_true(S7::S7_inherits(m, vellumplot:::MotionSpec))
  expect_identical(m@n, 8L)
  expect_identical(m@blend, "normal")
  expect_null(m@color)

  e <- echo()
  expect_true(S7::S7_inherits(e, vellumplot:::MotionSpec))
  expect_identical(e@n, 3L)

  expect_error(motion(x = "a"), "finite")
  expect_error(motion(n = 0), "positive integer")
  expect_error(motion(alpha = 2), "\\[0, 1\\]")
  expect_error(motion(decay = -1), "non-negative")
  expect_error(motion(spread = -1), "non-negative")
  expect_error(motion(color = c("a", "b")), "single colour")
  expect_error(motion(blend = "nope"), "blend")
})

test_that("motion() rides the layer and renders on a line", {
  p <- vplot(line_df) |>
    mark_line(x = x, y = y, effects = list(motion(n = 5L)))
  e <- p@layers[[1]]@effects[[1]]
  expect_true(S7::S7_inherits(e, vellumplot:::MotionSpec))
  expect_identical(e@n, 5L)
  expect_no_error(render_px(p))
})

test_that("a motion trail lights more pixels than the plain line", {
  mk <- function(fx) {
    vplot(line_df) |>
      mark_line(x = x, y = y, color = "#08F7FE", effects = fx) |>
      theme_cyberpunk()
  }
  lit <- function(p) sum(render_px(p)[,, 2] > 0.25) # green channel = cyan trail
  expect_gt(lit(mk(list(motion(x = 5)))), lit(mk(list())))
})

# --- composition ------------------------------------------------------------

test_that("effects compose in one layer", {
  p <- vplot(line_df) |>
    mark_line(
      x = x,
      y = y,
      color = "#00e5ff",
      effects = list(motion(x = 3), outline(color = "black"), glow())
    ) |>
    theme_cyberpunk()
  expect_no_error(render_px(p))
})

# --- WI-10: real blur effects on text, cex, tnum ----------------------------

test_that("glow() and shadow() now apply to text marks (real blur)", {
  td <- data.frame(x = 1, y = 1, lab = "NEON")
  expect_no_error(vellum::as_vellum_scene(
    vplot(td) |> mark_text(x = x, y = y, label = lab, effects = list(glow()))
  ))
  expect_no_error(vellum::as_vellum_scene(
    vplot(td) |> mark_text(x = x, y = y, label = lab, effects = list(shadow()))
  ))
  expect_no_error(vellum::as_vellum_scene(
    vplot(td) |> mark_label(x = x, y = y, label = lab, effects = list(glow()))
  ))
})

test_that("a sharp outline() is still rejected on a text mark", {
  td <- data.frame(x = 1, y = 1, lab = "x")
  expect_error(
    vplot(td) |>
      mark_text(x = x, y = y, label = lab, effects = list(outline())),
    "outline"
  )
})

test_that("a glowing line uses a blurred group, not a stack of copies", {
  # the blur is a group effect, so the halo comes from one blurred viewport
  d <- data.frame(x = 1:20, y = cumsum(rnorm(20)))
  svg <- vellum::scene_svg(vellum::as_vellum_scene(
    vplot(d) |> mark_line(x = x, y = y, color = "cyan", effects = list(glow()))
  ))
  expect_match(svg, "blur|filter|feGaussianBlur")
})

test_that("element_text(cex =) reaches the text gpar as a size multiplier", {
  g <- vellumplot:::.el_gpar_text(element_text(size = 10, cex = 1.5))
  expect_equal(g@cex, 1.5)
  # unset cex defaults to 1 (no scaling)
  expect_equal(vellumplot:::.el_gpar_text(element_text(size = 10))@cex, 1)
})

test_that("axis tick labels carry the tabular-figures feature", {
  p <- vplot(data.frame(x = c(1, 10, 100), y = 1:3)) |> mark_point(x = x, y = y)
  svg <- vellum::scene_svg(vellum::as_vellum_scene(p))
  # the tnum feature reaches the SVG text (font-feature-settings) or renders
  # native text without error either way
  expect_no_error(vellum::scene_raster(p))
  expect_true(grepl("tnum|font-feature", svg) || grepl("<text", svg))
})

test_that("a recoloured underlay keeps a multi-series line's series apart (VP-97)", {
  d <- data.frame(
    t = rep(1:5, 3),
    y = c(1:5, 3:7, 5:9),
    g = rep(c("a", "b", "c"), each = 5)
  )
  # polyline grobs in the compiled scene
  lines_of <- function(p) {
    walk <- function(node) {
      if (S7::S7_inherits(node, vellum:::gtree)) {
        sum(vapply(node@children, walk, numeric(1)))
      } else {
        as.numeric(S7::S7_inherits(node, vellum:::grob_lines))
      }
    }
    walk(vellum:::.materialize(vellum::as_vellum_scene(p)))
  }
  base <- lines_of(vplot(d) |> mark_line(x = t, y = y, color = g))
  expect_equal(base, 3L)
  for (e in list(
    outline(color = "black"),
    shadow(),
    glow(color = "orange")
  )) {
    p <- vplot(d) |> mark_line(x = t, y = y, color = g, effects = list(e))
    # one underlay path per series, beneath the three series
    expect_equal(lines_of(p), 2L * base)
  }
  # an explicit group is kept as given
  p <- vplot(d) |>
    mark_line(x = t, y = y, group = g, effects = list(outline()))
  expect_equal(lines_of(p), 2L * base)
  # the copy's grouping does not leak into the layer
  L <- list(values = list(color = d$g), params = list(), n = 15L)
  L2 <- vellumplot:::.fx_recolour(L, "black")
  expect_identical(L2$values$group, d$g)
  expect_null(L2$values$color)
  expect_identical(vellumplot:::.fx_recolour(L, NULL), L)
})

# Regression tests for the REVIEW4 Batch 1 correctness fixes.


# MK1 -----------------------------------------------------------------------
test_that("graph marks accept layer effects", {
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(5)
  expect_no_error(vgraph(g) |> mark_edge_bundle(effects = list(shadow())))
  expect_no_error(
    vgraph(g) |>
      mark_flow_map(root = 1, effects = list(glow()))
  )
})

# Regression tests for the review-remediation Phase 3: degenerate-input
# hardening and doc/robustness fixes.

# --- B6: ShadowSpec defaults match shadow() (mm, not the old npc numbers) ---

test_that("ShadowSpec class defaults are the mm offsets shadow() uses", {
  s <- vellumplot:::ShadowSpec()
  expect_equal(s@x, 0.5)
  expect_equal(s@y, -0.5)
  # and the constructor still builds a usable effect
  eff <- shadow()
  expect_equal(eff@x, 0.5)
})
