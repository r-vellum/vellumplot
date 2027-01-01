# The violin density stat (`.stat_ydensity()`) and `after_stat()` on violins.

# The density of `v` at `at`, as the violin stat estimates a trimmed violin.
trimmed_density_at <- function(v, at) {
  d <- stats::density(v, from = min(v), to = max(v))
  stats::approx(d$x, d$y, xout = at)$y
}

test_that("a violin layer stores the identity stat and computes its own", {
  p <- vplot(mtcars) |> mark_violin(x = factor(cyl), y = mpg)
  expect_identical(p@layers[[1]]@stat, "identity")
  expect_identical(.mark_stat("violin"), "ydensity")
  # no layer names it, so a spec naming it is refused when it is read
  expect_false("ydensity" %in% .stat_names())
  v <- layer_values(p)
  expect_identical(v$x, factor(mtcars$cyl))
  expect_identical(v$y, mtcars$mpg)
})

test_that("the violin stat gives each row its violin's density there", {
  p <- vplot(mtcars) |>
    mark_violin(
      x = factor(cyl),
      y = mpg,
      color = after_stat(density),
      alpha = after_stat(n),
      tooltip = after_stat(count)
    )
  L <- resolve1(p)
  v <- L$values
  expect_identical(length(v$color), nrow(mtcars))
  for (g in c("4", "6", "8")) {
    rows <- which(mtcars$cyl == g)
    expect_equal(
      v$color[rows],
      trimmed_density_at(mtcars$mpg[rows], mtcars$mpg[rows])
    )
    expect_equal(v$alpha[rows], rep(length(rows), length(rows)))
    expect_equal(L$meta$tooltip[rows], v$color[rows] * length(rows))
  }
})

test_that("violinwidth follows the layer's scale", {
  d <- data.frame(
    g = rep(c("a", "b"), c(20, 40)),
    y = c(seq(0, 1, length.out = 20), seq(0, 4, length.out = 40))
  )
  vals <- function(scale) {
    layer_values(
      vplot(d) |>
        mark_violin(
          x = g,
          y = y,
          scale = scale,
          color = after_stat(violinwidth),
          alpha = after_stat(scaled),
          fill = after_stat(width)
        )
    )
  }
  w <- vals("width")
  expect_equal(w$color, w$alpha)
  expect_equal(unique(w$fill), 0.8)
  a <- vals("area")
  dens <- c(
    trimmed_density_at(d$y[1:20], d$y[1:20]),
    trimmed_density_at(d$y[21:60], d$y[21:60])
  )
  peak <- max(
    stats::density(d$y[1:20], from = 0, to = 1)$y,
    stats::density(d$y[21:60], from = 0, to = 4)$y
  )
  expect_equal(a$color, dens / peak)
  # "count" also weighs each violin by its number of values
  cnt <- vals("count")
  expect_equal(cnt$color, a$color * rep(c(20, 40), c(20, 40)) / 40)
})

test_that("violin after_stat() densities are per unit of a log axis", {
  p <- vplot(mtcars) |>
    mark_violin(x = factor(cyl), y = mpg, color = after_stat(density)) |>
    scale_y_log10()
  v <- layer_values(p)
  rows <- which(mtcars$cyl == 4)
  lv <- log10(mtcars$mpg[rows])
  expect_equal(v$color[rows], trimmed_density_at(lv, lv))
})

test_that("after_stat() cannot replace a violin's positions", {
  expect_error(
    build_panels(
      vplot(mtcars) |> mark_violin(x = factor(cyl), y = after_stat(density))
    ),
    "cannot take `after_stat\\(\\)` on y"
  )
  expect_error(
    build_panels(
      vplot(mtcars) |>
        mark_violin(x = factor(cyl), y = mpg, fill = after_stat(middle))
    ),
    class = "vellumplot_unknown_stat_variable"
  )
})

test_that("an after_stat() fill does not split a violin", {
  drawn <- function(p) {
    n <- 0L
    density_polygon <- .density_polygon
    local_mocked_bindings(
      .density_polygon = function(...) {
        n <<- n + 1L
        density_polygon(...)
      }
    )
    scene_model_of(p)
    n
  }
  expect_identical(
    drawn(
      vplot(mtcars) |>
        mark_violin(x = factor(cyl), y = mpg, fill = after_stat(density))
    ),
    3L
  )
})

test_that("each violin's density is estimated once per compile", {
  calls <- 0L
  density_of <- .density_of
  local_mocked_bindings(
    .density_of = function(...) {
      calls <<- calls + 1L
      density_of(...)
    }
  )
  scene_model_of(
    vplot(mtcars) |>
      mark_violin(x = factor(cyl), y = mpg, fill = factor(am)) |>
      scale_y_log10()
  )
  # three categories, two sub-groups each
  expect_identical(calls, 6L)
})

test_that("a squished violin is drawn from the values its scale maps", {
  d <- data.frame(g = rep("a", 6), y = c(1, 2, 3, 4, 5, 50))
  calls <- 0L
  density_of <- .density_of
  local_mocked_bindings(
    .density_of = function(v, ...) {
      calls <<- calls + 1L
      density_of(v, ...)
    }
  )
  p <- vplot(d) |>
    mark_violin(x = g, y = y) |>
    scale_y_continuous(limits = c(0, 10), oob = scales::oob_squish)
  scene_model_of(p)
  # the stat's density, and again from the squished values
  expect_identical(calls, 2L)
})

test_that("a violin's after_stat() channel survives a JSON round trip", {
  p <- vplot(mtcars) |>
    mark_violin(x = factor(cyl), y = mpg, fill = after_stat(n))
  p2 <- spec_from_json(spec_to_json(p), data = mtcars)
  expect_identical(p2@layers[[1]]@stat, "identity")
  expect_equal(layer_values(p2)$fill, layer_values(p)$fill)
})

# The violin layer of `p` as its panel draws it, refitted against its
# trained scales.
drawn_violin <- function(p, panel = 1L) {
  build_panels(p)$panels[[panel]]$resolved[[1]]
}

test_that("a squished violin's tooltip reads the density it draws", {
  d <- data.frame(g = "a", y = c(1, 2, 3, 4, 5, 50))
  L <- drawn_violin(
    vplot(d) |>
      mark_violin(x = g, y = y, tooltip = after_stat(density)) |>
      scale_y_continuous(limits = c(0, 10), oob = scales::oob_squish)
  )
  v <- pmin(d$y, 10)
  expect_equal(L$meta$tooltip, trimmed_density_at(v, v))
})

test_that("a violin's after_stat(n) counts a value on the panel edge", {
  d <- data.frame(g = rep(c("a", "b"), c(7, 5)), y = c(1:6, Inf, 1:5))
  p <- vplot(d) |> mark_violin(x = g, y = y, fill = after_stat(n))
  L <- drawn_violin(p)
  # the infinite value is drawn on the panel edge, so its violin holds 7
  expect_equal(L$values$fill, rep(c(7, 5), c(7, 5)))
  # the legend covers what the violins draw, so no violin is drawn in the
  # missing-value colour
  sc <- build_panels(p)$scales$fill
  expect_equal(sc$range, c(5, 7))
  expect_false(sc$map(7) == sc$na_value)
})

test_that("a squished violin's violinwidth is shared again over the panel", {
  d <- data.frame(
    g = rep(c("a", "b"), each = 6),
    y = c(1, 2, 3, 4, 5, 50, 1, 2, 3, 4, 5, 6)
  )
  L <- drawn_violin(
    vplot(d) |>
      mark_violin(x = g, y = y, color = after_stat(violinwidth)) |>
      scale_y_continuous(limits = c(0, 10), oob = scales::oob_squish)
  )
  v <- pmin(d$y, 10)
  da <- stats::density(v[1:6], from = 1, to = 10)
  db <- stats::density(v[7:12], from = 1, to = 6)
  peak <- max(da$y, db$y)
  expect_equal(
    L$values$color,
    c(
      stats::approx(da$x, da$y, xout = v[1:6])$y,
      stats::approx(db$x, db$y, xout = v[7:12])$y
    ) /
      peak
  )
})

test_that("an after_stat() group does not split a violin", {
  n <- 0L
  density_polygon <- .density_polygon
  local_mocked_bindings(
    .density_polygon = function(...) {
      n <<- n + 1L
      density_polygon(...)
    }
  )
  scene_model_of(
    vplot(mtcars) |>
      mark_violin(x = factor(cyl), y = mpg, group = after_stat(density))
  )
  expect_identical(n, 3L)
})

test_that("the Vega-Lite export leaves a violin's after_stat() channels out", {
  p <- vplot(mtcars) |>
    mark_violin(
      x = factor(cyl),
      y = mpg,
      color = after_stat(n),
      tooltip = after_stat(density)
    )
  w <- character()
  vl <- withCallingHandlers(
    suppressMessages(spec_to_vegalite(p)),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  json <- jsonlite::toJSON(vl, auto_unbox = TRUE)
  expect_false(grepl('"field":"n"', json, fixed = TRUE))
  expect_false(grepl("density", json, fixed = TRUE))
  expect_match(paste(w, collapse = "\n"), "after_stat\\(n\\)")
})
