# The half-eye slab stat (`.stat_slab()`) and `after_stat()` on half-eyes.

slab_data <- function() {
  set.seed(4)
  data.frame(
    g = rep(c("a", "b"), c(50, 100)),
    v = stats::rnorm(150, rep(c(0, 2), c(50, 100)), rep(c(1, 0.5), c(50, 100)))
  )
}

test_that("a half-eye layer stores the identity stat and computes its own", {
  p <- vplot(slab_data()) |> mark_halfeye(x = g, y = v)
  expect_identical(p@layers[[1]]@stat, "identity")
  expect_identical(.mark_stat("halfeye"), "slab")
  expect_false("slab" %in% .stat_names())
})

test_that("the slab stat gives each row its slab's density there", {
  d <- slab_data()
  v <- layer_values(
    vplot(d) |>
      mark_halfeye(
        x = g,
        y = v,
        color = after_stat(density),
        alpha = after_stat(scaled),
        fill = after_stat(n)
      )
  )
  for (g in c("a", "b")) {
    rows <- which(d$g == g)
    dens <- stats::density(d$v[rows])
    at <- stats::approx(dens$x, dens$y, xout = d$v[rows])$y
    expect_equal(v$color[rows], at)
    expect_equal(v$alpha[rows], at / max(dens$y))
    expect_equal(v$fill[rows], rep(length(rows), length(rows)))
  }
})

test_that("half-eye densities are per unit of a log axis", {
  d <- slab_data()
  d$v <- exp(d$v)
  v <- layer_values(
    vplot(d) |>
      mark_halfeye(x = g, y = v, color = after_stat(density)) |>
      scale_y_log10()
  )
  rows <- which(d$g == "a")
  lv <- log10(d$v[rows])
  dens <- stats::density(lv)
  expect_equal(v$color[rows], stats::approx(dens$x, dens$y, xout = lv)$y)
})

test_that("each slab's density is estimated once per compile", {
  calls <- 0L
  density_of <- .density_of
  local_mocked_bindings(
    .density_of = function(...) {
      calls <<- calls + 1L
      density_of(...)
    }
  )
  # the axis footprint, the layer's shared peak and the drawing all read
  # the stat's densities
  scene_model_of(
    vplot(slab_data()) |>
      mark_halfeye(x = g, y = v, fill = after_stat(scaled)) |>
      facet_wrap(~g)
  )
  expect_identical(calls, 2L)
})

test_that("a slab with too few values has no after_stat() density", {
  d <- data.frame(g = c("a", "b", "b", "b"), v = c(1, 1, 2, 3))
  v <- suppressWarnings(layer_values(
    vplot(d) |> mark_halfeye(x = g, y = v, color = after_stat(density))
  ))
  expect_true(is.na(v$color[1]))
  expect_true(all(is.finite(v$color[2:4])))
})
