# The ridgeline density stat (`.stat_density_ridges()`) and `after_stat()` on
# ridgelines.

ridge_data <- function() {
  set.seed(2)
  data.frame(
    g = rep(c("a", "b", "c"), c(30, 60, 90)),
    v = stats::rnorm(180, rep(1:3, c(30, 60, 90)))
  )
}

test_that("a ridgeline layer stores the identity stat and computes its own", {
  p <- vplot(ridge_data()) |> mark_ridgeline(x = v, y = g)
  expect_identical(p@layers[[1]]@stat, "identity")
  expect_identical(.mark_stat("ridgeline"), "density_ridges")
  expect_false("density_ridges" %in% .stat_names())
})

test_that("the ridgeline stat gives each row its ridge's density there", {
  d <- ridge_data()
  L <- suppressMessages(resolve1(
    vplot(d) |>
      mark_ridgeline(
        x = v,
        y = g,
        color = after_stat(density),
        alpha = after_stat(scaled),
        fill = after_stat(n),
        tooltip = after_stat(count)
      )
  ))
  v <- L$values
  # the ridges share one bandwidth and one range, as ggridges draws them
  bws <- vapply(split(d$v, d$g), stats::bw.nrd0, numeric(1))
  bw <- mean(bws)
  rng <- range(d$v) + c(-3, 3) * bw
  for (g in c("a", "b", "c")) {
    rows <- which(d$g == g)
    dens <- stats::density(d$v[rows], bw = bw, from = rng[1], to = rng[2])
    at <- stats::approx(dens$x, dens$y, xout = d$v[rows])$y
    expect_equal(v$color[rows], at)
    expect_equal(v$alpha[rows], at / max(dens$y))
    expect_equal(v$fill[rows], rep(length(rows), length(rows)))
    expect_equal(L$meta$tooltip[rows], at * length(rows))
  }
  expect_equal(attr(L$dist_dens, "bw"), bw)
})

test_that("a ridgeline announces its bandwidth once per panel", {
  msgs <- character()
  withCallingHandlers(
    scene_model_of(
      vplot(ridge_data()) |>
        mark_ridgeline(x = v, y = g, fill = after_stat(density))
    ),
    message = function(m) {
      msgs <<- c(msgs, conditionMessage(m))
      invokeRestart("muffleMessage")
    }
  )
  expect_length(grep("Picking joint bandwidth", msgs), 1L)
})

test_that("each ridge's density is estimated once per compile", {
  calls <- 0L
  density_of <- .density_of
  local_mocked_bindings(
    .density_of = function(...) {
      calls <<- calls + 1L
      density_of(...)
    }
  )
  d <- ridge_data()
  d$v <- d$v + 10
  suppressMessages(scene_model_of(
    vplot(d) |> mark_ridgeline(x = v, y = g) |> scale_x_sqrt()
  ))
  expect_identical(calls, 3L)
})

test_that("after_stat() cannot replace a ridgeline's positions", {
  expect_error(
    build_panels(
      vplot(ridge_data()) |> mark_ridgeline(x = after_stat(density), y = g)
    ),
    "cannot take `after_stat\\(\\)` on x"
  )
})

test_that("ndensity is an alias of scaled on a ridgeline", {
  v <- suppressMessages(layer_values(
    vplot(ridge_data()) |>
      mark_ridgeline(
        x = v,
        y = g,
        color = after_stat(ndensity),
        alpha = after_stat(scaled)
      )
  ))
  expect_equal(v$color, v$alpha)
})

test_that("a squished ridgeline's tooltip reads the density it draws", {
  d <- ridge_data()
  p <- vplot(d) |>
    mark_ridgeline(x = v, y = g, tooltip = after_stat(density)) |>
    scale_x_continuous(limits = c(0, 3), oob = scales::oob_squish)
  L <- suppressMessages(build_panels(p))$panels[[1]]$resolved[[1]]
  x <- pmin(pmax(d$v, 0), 3)
  bw <- mean(vapply(split(x, d$g), stats::bw.nrd0, numeric(1)))
  rng <- range(x) + c(-3, 3) * bw
  rows <- which(d$g == "b")
  dens <- stats::density(x[rows], bw = bw, from = rng[1], to = rng[2])
  expect_equal(
    L$meta$tooltip[rows],
    stats::approx(dens$x, dens$y, xout = x[rows])$y
  )
})

test_that("the Vega-Lite export leaves a ridgeline's after_stat() out", {
  p <- vplot(ridge_data()) |> mark_ridgeline(x = v, y = g, fill = after_stat(n))
  vl <- suppressWarnings(spec_to_vegalite(p))
  expect_false(grepl(
    '"field":"n"',
    jsonlite::toJSON(vl, auto_unbox = TRUE),
    fixed = TRUE
  ))
})
