# Discrete position axes: the range they span.

test_that("bars wider than their band widen a discrete Cartesian axis, as ggplot2", {
  d <- data.frame(
    g = rep(c("a", "b", "c"), 2),
    h = rep(c("u", "v"), each = 3),
    n = c(3, 5, 2, 4, 1, 2)
  )
  dom <- function(p, aes = "x") build_panels(p)$scales[[aes]]$domain
  # ggplot2 4.0.3: geom_col(width = 1.4) spans 0.3 to 3.7
  expect_equal(
    dom(vplot(d) |> mark_bar(x = g, y = n, width = 1.4)),
    c(0.3, 3.7)
  )
  expect_equal(
    dom(
      vplot(d) |>
        mark_bar(x = g, y = n, fill = h, position = "dodge", width = 1.4)
    ),
    c(0.3, 3.7)
  )
  expect_equal(
    dom(vplot(d) |> mark_bar(y = g, x = n, width = 1.4), "y"),
    c(0.3, 3.7)
  )
  expect_equal(
    dom(
      vplot(d) |>
        mark_bar(x = g, y = n, width = 1.4) |>
        facet_wrap(~h, scales = "free_x")
    ),
    c(0.3, 3.7)
  )
  # bars inside their band keep the half band past the outer levels
  expect_equal(dom(vplot(d) |> mark_bar(x = g, y = n)), c(0.5, 3.5))
  expect_equal(
    dom(vplot(d) |> mark_bar(x = g, y = n, width = 0.5)),
    c(0.5, 3.5)
  )
  # coordinate limits still win
  expect_equal(
    dom(
      vplot(d) |>
        mark_bar(x = g, y = n, width = 1.4) |>
        coord_cartesian(xlim = c(1, 3))
    ),
    c(0.5, 3.5)
  )
})

test_that("tiles wider than their band widen a discrete axis, as ggplot2", {
  d <- data.frame(g = c("a", "b", "c"), h = c("u", "v", "w"))
  dom <- function(p, aes = "x") build_panels(p)$scales[[aes]]$domain
  # ggplot2 4.0.3: geom_tile(width = 1.4) spans 0.3 to 3.7
  expect_equal(
    dom(vplot(d) |> mark_tile(x = g, y = h, width = 1.4)),
    c(0.3, 3.7)
  )
  expect_equal(
    dom(vplot(d) |> mark_tile(x = g, y = h, height = 1.4), "y"),
    c(0.3, 3.7)
  )
  # the other axis keeps its half band
  expect_equal(
    dom(vplot(d) |> mark_tile(x = g, y = h, width = 1.4), "y"),
    c(0.5, 3.5)
  )
  # tiles inside their band keep the half band past the outer levels
  expect_equal(dom(vplot(d) |> mark_tile(x = g, y = h)), c(0.5, 3.5))
  expect_equal(
    dom(vplot(d) |> mark_tile(x = g, y = h, width = 0.5)),
    c(0.5, 3.5)
  )
})

test_that("an ordered factor takes the viridis palette by default", {
  d <- data.frame(
    x = 1:3,
    y = 1:3,
    g = factor(c("a", "b", "c"), ordered = TRUE)
  )
  p <- vplot(d) |> mark_point(x = x, y = y, color = g)
  sc <- .train_scales(p, .resolve_layers(p))$color
  expect_identical(sc$colors, substr(viridisLite::viridis(3), 1, 7))
  # a guide alone keeps the default (a reversed legend lists it backwards)
  for (guide in list(guide_legend(reverse = TRUE), "none")) {
    pg <- vplot(d) |>
      mark_point(x = x, y = y, color = g) |>
      guides(color = guide)
    expect_setequal(
      .train_scales(pg, .resolve_layers(pg))$color$colors,
      substr(viridisLite::viridis(3), 1, 7)
    )
  }
  # an explicit discrete scale keeps the qualitative palette, and so does an
  # unordered factor
  qual <- .discrete_colours(NULL, c("a", "b", "c"))
  p2 <- vplot(d) |>
    mark_point(x = x, y = y, color = g) |>
    scale_color_discrete()
  expect_identical(.train_scales(p2, .resolve_layers(p2))$color$colors, qual)
  p3 <- vplot(d) |>
    mark_point(x = x, y = y, fill = g) |>
    scale_fill_discrete()
  expect_identical(.train_scales(p3, .resolve_layers(p3))$fill$colors, qual)
  d$g <- factor(d$g, ordered = FALSE)
  p <- vplot(d) |> mark_point(x = x, y = y, color = g)
  sc <- .train_scales(p, .resolve_layers(p))$color
  expect_identical(sc$colors, qual)
})

test_that("a number among categories is a band position on a discrete axis", {
  # ggplot2 4.0.3: geom_point(aes(g, a)) + geom_text(aes(x = 1, ...)) keeps
  # a discrete x labelled a, b, c and draws the text at the first level
  axis_of <- function(p) build_panels(p)$scales$x
  point_x <- function(p) {
    el <- vellum::scene_model(vellum::as_vellum_scene(p))$elements
    round(el$x[el$mark == "point"], 3)
  }
  for (g in list(factor(c("a", "b", "c")), c("a", "b", "c"))) {
    d <- data.frame(g = g, a = 1:3)
    pt <- function(p) mark_point(p, x = g, y = a)
    one <- function(p) mark_point(p, x = 1, y = a)
    # either layer order
    for (p in list(pt(one(vplot(d))), one(pt(vplot(d))))) {
      sc <- axis_of(p)
      expect_true(sc$discrete)
      expect_identical(sc$levels, c("a", "b", "c"))
      expect_identical(unlist(sc$labels), c("a", "b", "c"))
      expect_equal(sc$domain, c(0.5, 3.5))
      # the constant points share the first level's column
      x <- point_x(p)
      expect_length(unique(x), 3)
      expect_identical(as.vector(table(x)), c(4L, 1L, 1L))
      vl <- spec_to_vegalite(p)
      expect_identical(
        unique(vapply(vl$layer, function(l) l$encoding$x$type, "")),
        "nominal"
      )
    }
  }
  d <- data.frame(g = factor(c("a", "b")), a = 1:2)
  # an intercept between two levels, and a position past the last one that
  # widens the axis
  p <- vplot(d) |>
    mark_point(x = g, y = a) |>
    mark_rule(xintercept = 1.5) |>
    mark_text(x = 4, y = 1, label = "z")
  sc <- axis_of(p)
  expect_true(sc$discrete)
  expect_equal(sc$domain, c(0.5, 4.5))
  expect_equal(sc$map(c(1.5, 4)), c(1.5, 4))
  expect_equal(sc$map(factor(c("b", "a"))), c(2, 1))
  # a continuous scale the user asked for keeps the factor's codes
  pc <- vplot(d) |>
    mark_point(x = g, y = a) |>
    mark_text(x = 1, y = a, label = "z") |>
    scale_x_continuous()
  expect_false(isTRUE(axis_of(pc)$discrete))
})
