# 2-D density / contour: mark_contour() (lines) and mark_contour_filled() (bands),
# tracing a KDE field (MASS) or a supplied z surface with the engine's
# vl_contour(). A density field needs MASS; the tracing itself needs no isoband.

skip_if_no_contour <- function() {
  skip_if_not_installed("MASS")
}

test_that("mark_contour / mark_contour_filled declare contour layers", {
  p <- vplot(faithful) |> mark_contour(x = eruptions, y = waiting)
  L <- p@layers[[length(p@layers)]]
  expect_identical(L@mark, "contour")
  expect_identical(L@stat, "density_2d")
  expect_true("color" %in% names(L@encoding)) # default color = after_stat(level)

  pf <- vplot(faithful) |> mark_contour_filled(x = eruptions, y = waiting)
  Lf <- pf@layers[[length(pf@layers)]]
  expect_identical(Lf@mark, "contour_filled")
  expect_true(isTRUE(Lf@stat_params$filled))
  expect_true("fill" %in% names(Lf@encoding))
})

test_that(".stat_density_2d yields grouped ordered vertices (lines and bands)", {
  skip_if_no_contour()
  L <- list(
    values = list(x = faithful$eruptions, y = faithful$waiting),
    stat_params = list(bins = 6, n = 50),
    after = list(),
    types = list()
  )
  sdf <- .stat_density_2d(L)
  expect_setequal(names(sdf), c("x", "y", "level", ".piece", ".ring"))
  expect_gt(nrow(sdf), 0L)
  expect_gt(length(unique(sdf$.piece)), 1L) # multiple traced pieces
  expect_true(all(is.na(sdf$.ring))) # lines carry no ring id

  Lf <- L
  Lf$stat_params$filled <- TRUE
  bf <- .stat_density_2d(Lf)
  # filled rings carry a ring id (1); pieces are ordered by level ascending so
  # inner levels paint last (painter's order)
  expect_true(all(bf$.ring == 1L))
  piece_level <- tapply(bf$level, bf$.piece, `[`, 1L)
  expect_false(is.unsorted(piece_level))
})

test_that(".close_contour_ring closes an open contour along the domain boundary", {
  # An open contour entering the bottom edge and leaving the right edge of the
  # unit square: walking clockwise from the right-edge exit back to the
  # bottom-edge entry passes the bottom-right corner, so (1, 0) is appended.
  ex <- c(0.5, 0.8, 1.0)
  ey <- c(0.0, 0.3, 0.5)
  r <- .close_contour_ring(ex, ey, xlim = c(0, 1), ylim = c(0, 1))
  expect_equal(r$x, c(ex, 1))
  expect_equal(r$y, c(ey, 0))

  # A contour whose endpoints are NOT on the boundary keeps its straight close
  # (no corners injected) -- the defensive fallback.
  r2 <- .close_contour_ring(c(0.2, 0.5), c(0.2, 0.5), c(0, 1), c(0, 1))
  expect_equal(r2$x, c(0.2, 0.5))
  expect_equal(r2$y, c(0.2, 0.5))

  # A boundary arc that spans two corners injects them in clockwise order.
  # Entry on the top edge, exit on the bottom edge (both at x = 0.3): walking
  # clockwise from the bottom exit passes the bottom-left then top-left corner.
  r3 <- .close_contour_ring(c(0.3, 0.3), c(1, 0), c(0, 1), c(0, 1))
  expect_equal(tail(r3$x, 2), c(0, 0)) # BL then TL, both x = 0
  expect_equal(tail(r3$y, 2), c(0, 1)) # BL y = 0, TL y = 1
})

test_that("filled density bands close along the grid edge (no straight-chord wedges)", {
  skip_if_no_contour()
  # faithful's low-level contours exit the KDE grid. Closing them with a chord
  # left triangular wedges across the panel; closing them along the boundary
  # guessed the wrong side for the band spanning both modes and flooded the
  # panel. Padding the field closes every band on the grid edge itself, so a
  # corner whose density is below the lowest level stays uncovered.
  Lf <- list(
    values = list(x = faithful$eruptions, y = faithful$waiting),
    stat_params = list(filled = TRUE),
    after = list(),
    types = list()
  )
  bf <- .stat_density_2d(Lf)
  kd <- MASS::kde2d(faithful$eruptions, faithful$waiting, n = 100)
  expect_equal(range(bf$x), range(kd$x), tolerance = 1e-6)
  expect_equal(range(bf$y), range(kd$y), tolerance = 1e-6)
  # the first inner level (the lowest band covers everything)
  first <- sort(unique(bf$level_low))[2]
  lowest <- bf[bf$level_low == first, ]
  expect_lt(kd$z[1, 100], first) # the top-left corner is below it
  near <- abs(lowest$x - min(kd$x)) < 0.05 & abs(lowest$y - max(kd$y)) < 1
  expect_false(any(near))
  # the band runs along the bottom-left edge, where the density is high
  expect_true(any(abs(lowest$x - min(kd$x)) < 1e-6))
})

test_that("filled contours paint ggplot2's lowest band over the whole grid", {
  skip_if_no_contour()
  # ggplot2's (0, b1] band covers the field below the first inner level, so
  # the whole data grid is painted
  Lf <- list(
    values = list(x = faithful$eruptions, y = faithful$waiting),
    stat_params = list(filled = TRUE),
    after = list(),
    types = list()
  )
  bf <- .stat_density_2d(Lf)
  kd <- MASS::kde2d(faithful$eruptions, faithful$waiting, n = 100)
  levs <- sort(unique(bf$level_low))
  expect_identical(levs[1], 0)
  # the same 13 bands (lower bounds) as ggplot2's geom_density_2d_filled()
  expect_equal(levs, seq(0, 0.024, by = 0.002))
  base <- bf[bf$level_low == 0, ]
  expect_length(unique(base$.piece), 1L)
  expect_equal(range(base$x), range(kd$x), tolerance = 1e-5)
  expect_equal(range(base$y), range(kd$y), tolerance = 1e-5)
  # painted first, under the inner bands
  expect_identical(base$.piece[1], min(bf$.piece))
  # line contours keep only the inner levels
  Ll <- Lf
  Ll$stat_params$filled <- FALSE
  expect_false(0 %in% .stat_density_2d(Ll)$level)

  # a z surface whose minimum sits exactly on a break: the band still covers
  # every cell, and explicit breaks below the minimum bound the lowest band;
  # the last break, with none above it, only bounds the top band
  g <- expand.grid(x = 1:20, y = 1:20)
  g$z <- with(g, (x - 1) * (y - 1))
  Lz <- list(
    values = list(x = g$x, y = g$y, z = g$z),
    stat_params = list(filled = TRUE, breaks = c(-50, 0, 100, 200)),
    after = list(),
    types = list()
  )
  bz <- .stat_density_2d(Lz)
  expect_identical(sort(unique(bz$level_low)), c(0, 100))
  b0 <- bz[bz$level_low == 0, ]
  expect_equal(range(b0$x), c(1, 20), tolerance = 1e-5)
  expect_equal(range(b0$y), c(1, 20), tolerance = 1e-5)
})

test_that("a z surface is contoured in the right orientation (not transposed)", {
  # z increases with x only, so an iso-line at level L is the VERTICAL line
  # x == L (y free). A transposed field would trace a horizontal line instead --
  # the exact bug that reflected every contour across the diagonal.
  g <- expand.grid(x = 1:20, y = 1:20)
  g$z <- g$x # depends on x alone
  L <- list(
    values = list(x = g$x, y = g$y, z = g$z),
    stat_params = list(breaks = c(5, 10, 15)),
    after = list(),
    types = list()
  )
  sdf <- .stat_density_2d(L)
  # each traced piece hugs a single x (its level) and sweeps the full y range
  for (b in c(5, 10, 15)) {
    xs <- sdf$x[abs(sdf$level - b) < 1e-6]
    ys <- sdf$y[abs(sdf$level - b) < 1e-6]
    expect_equal(mean(xs), b, tolerance = 0.5)
    expect_gt(diff(range(ys)), 15) # spans y, not pinned to one row
  }
})

test_that("contour marks render and are coloured by level", {
  skip_if_no_contour()
  distinct_strokes <- function(p) {
    f <- local_tempfile(fileext = ".svg")
    render_plot(p, f)
    s <- paste(readLines(f), collapse = "")
    length(unique(unlist(regmatches(
      s,
      gregexpr('stroke="#[0-9a-fA-F]{6}"', s)
    ))))
  }
  expect_gt(
    distinct_strokes(
      vplot(faithful) |> mark_contour(x = eruptions, y = waiting, bins = 8)
    ),
    1L
  )

  f <- local_tempfile(fileext = ".svg")
  expect_no_error(render_plot(
    vplot(faithful) |> mark_contour_filled(x = eruptions, y = waiting),
    f
  ))
})

test_that("a z surface leaves out grid positions a log axis cannot show", {
  skip_if_no_contour()
  g <- expand.grid(x = -5:5, y = 1:10)
  g$z <- with(g, x * y)
  for (mk in list(mark_contour, mark_contour_filled)) {
    p <- vplot(g) |> mk(x = x, y = y, z = z) |> scale_x_log10()
    expect_warning(plot_svg(p), "Removed 60 rows")
    # the positive half of the grid is still contoured
    r <- suppressWarnings(vellumplot:::.resolve_layers(p))[[1]]
    expect_gt(r$n, 0)
    expect_true(all(is.finite(r$values$x)))
  }
  # a surface with no position the axis can show draws nothing
  neg <- expand.grid(x = -5:-1, y = 1:5)
  neg$z <- with(neg, x + y)
  expect_no_error(suppressWarnings(plot_svg(
    vplot(neg) |> mark_contour(x = x, y = y, z = z) |> scale_x_log10()
  )))
})

test_that("a z surface is contoured when x/y form a regular grid", {
  skip_if_no_contour()
  g <- expand.grid(x = 1:15, y = 1:15)
  g$z <- with(g, sin(x / 3) + cos(y / 3))
  f <- local_tempfile(fileext = ".svg")
  expect_no_error(render_plot(vplot(g) |> mark_contour(x = x, y = y, z = z), f))
  # a non-grid z is a clear error, not a silent misdraw
  expect_error(
    render_plot(
      vplot(data.frame(x = 1:5, y = 1:5, z = 1:5)) |>
        mark_contour(x = x, y = y, z = z),
      local_tempfile(fileext = ".svg")
    ),
    "regular grid"
  )
  # right row count but a duplicated (x,y) cell + a compensating gap
  skip_if_no_contour()
  g2 <- expand.grid(x = 1:5, y = 1:5)
  g2$z <- with(g2, x + y)
  g2$x[g2$x == 2 & g2$y == 1] <- 1 # (2,1) -> a second (1,1)
  expect_error(
    render_plot(
      vplot(g2) |> mark_contour(x = x, y = y, z = z),
      local_tempfile(fileext = ".svg")
    ),
    "regular grid"
  )
})

test_that("the after_stat default channel yields to an explicit mapping", {
  # contour_filled defaults fill = after_stat(level); an explicit fill wins.
  enc <- function(p) p@layers[[1]]@encoding
  auto <- vplot(faithful) |> mark_contour_filled(x = eruptions, y = waiting)
  expect_true("fill" %in% names(enc(auto)))
  set <- vplot(faithful) |>
    mark_contour_filled(x = eruptions, y = waiting, fill = "grey")
  # an explicit constant fill is a param, not an after_stat encoding
  expect_false("fill" %in% names(enc(set)))
  # contour defaults color = after_stat(level)
  cl <- vplot(faithful) |> mark_contour(x = eruptions, y = waiting)
  expect_true("color" %in% names(enc(cl)))
})

# The stat-based marks mark_density_2d() / mark_density_2d_filled(),
# mark_quantile(), and horizontal error bars (orientation on mark_errorbar()).

test_that("mark_density_2d() traces ggplot2's geom_density_2d() contours", {
  skip_if_not_installed("MASS")
  p <- vplot(faithful) |> mark_density_2d(x = eruptions, y = waiting)
  L <- p@layers[[1]]
  expect_identical(L@mark, "contour")
  expect_identical(L@stat, "density_2d")
  # not coloured by level by default (ggplot2 draws one colour)
  expect_null(L@encoding$color)
  v <- vellumplot:::.resolve_layers(p)[[1]]$values
  # ggplot2::layer_data(ggplot(faithful, aes(eruptions, waiting)) +
  #   geom_density_2d()): 21 pieces, 2112 vertices, levels 0.002..0.024
  expect_length(unique(v$.piece), 21L)
  expect_length(v$x, 2112L)
  lv <- vellumplot:::.resolve_layers(
    vplot(faithful) |>
      mark_density_2d(x = eruptions, y = waiting, color = after_stat(level))
  )[[1]]$values$color
  expect_equal(sort(unique(lv)), seq(0.002, 0.024, by = 0.002))
})

test_that("contour_var, adjust and h follow ggplot2", {
  skip_if_not_installed("MASS")
  lv <- vellumplot:::.resolve_layers(
    vplot(faithful) |>
      mark_density_2d(
        x = eruptions,
        y = waiting,
        contour_var = "count",
        adjust = c(0.5, 1),
        color = after_stat(level)
      )
  )[[1]]
  # ggplot2: levels 1..8, 15 pieces, 1475 vertices
  expect_equal(sort(unique(lv$values$color)), 1:8)
  expect_length(unique(lv$values$.piece), 15L)
  expect_length(lv$values$x, 1475L)
  nd <- vellumplot:::.resolve_layers(
    vplot(faithful) |>
      mark_density_2d(
        x = eruptions,
        y = waiting,
        contour_var = "ndensity",
        color = after_stat(level)
      )
  )[[1]]$values$color
  expect_lt(max(nd), 1)
  # an explicit bandwidth equal to the default changes nothing
  h <- c(
    MASS::bandwidth.nrd(faithful$eruptions),
    MASS::bandwidth.nrd(faithful$waiting)
  )
  a <- vellumplot:::.resolve_layers(
    vplot(faithful) |> mark_density_2d(x = eruptions, y = waiting)
  )[[1]]$values
  b <- vellumplot:::.resolve_layers(
    vplot(faithful) |> mark_density_2d(x = eruptions, y = waiting, h = h)
  )[[1]]$values
  expect_identical(a$x, b$x)
  expect_error(
    mark_density_2d(vplot(faithful), contour_var = "foo"),
    "contour_var"
  )
  expect_error(mark_density_2d(vplot(faithful), adjust = c(1, 2, 3)), "adjust")
  expect_error(mark_density_2d(vplot(faithful), h = -1), "h")
})

test_that("grouped 2-D densities estimate one field per group", {
  skip_if_not_installed("MASS")
  v <- vellumplot:::.resolve_layers(
    vplot(iris) |>
      mark_density_2d(x = Sepal.Length, y = Sepal.Width, color = Species)
  )[[1]]$values
  # ggplot2 (colour = Species): 15 (group, piece) lines, 1914 vertices
  expect_length(unique(v$.piece), 15L)
  expect_length(v$x, 1914L)
  expect_no_error(vellum::as_vellum_scene(
    vplot(iris) |>
      mark_density_2d(x = Sepal.Length, y = Sepal.Width, color = Species) |>
      facet_wrap(~Species)
  ))
})

test_that("filled 2-D density bands close inside the data grid", {
  skip_if_not_installed("MASS")
  p <- vplot(faithful) |> mark_density_2d_filled(x = eruptions, y = waiting)
  expect_identical(p@layers[[1]]@mark, "contour_filled")
  v <- vellumplot:::.resolve_layers(p)[[1]]$values
  # within the data range (the padded border is not drawn)
  expect_equal(range(v$x), range(faithful$eruptions), tolerance = 1e-4)
  expect_equal(range(v$y), range(faithful$waiting), tolerance = 1e-4)
  # the empty top-left corner (eruptions 1.8, waiting 90) is painted by
  # ggplot2's lowest band, (0, b1], in the darkest colour -- not left as the
  # light panel background
  img <- render_px(p)
  expect_lt(
    mean(img[round(dim(img)[1] * 0.12), round(dim(img)[2] * 0.2), 1:3]),
    0.3
  )
})

test_that("filled contour levels are ggplot2's ordered interval labels", {
  skip_if_no_contour()
  Lf <- list(
    values = list(x = faithful$eruptions, y = faithful$waiting),
    stat_params = list(filled = TRUE),
    after = list(),
    types = list()
  )
  bf <- .stat_density_2d(Lf)
  expect_true(is.ordered(bf$level))
  lows <- seq(0, 0.024, by = 0.002)
  expect_identical(
    levels(bf$level),
    sprintf("(%.3f, %.3f]", lows, lows + 0.002)
  )
  # the top band has an upper bound: the break above the field's maximum
  expect_equal(max(bf$level_high), 0.026)
  expect_equal(bf$level_mid, (bf$level_low + bf$level_high) / 2)
  expect_equal(bf$nlevel, bf$level_high / 0.026)
  expect_identical(
    as.character(bf$level),
    sprintf("(%.3f, %.3f]", bf$level_low, bf$level_high)
  )
  # a binwidth grid reaches past the maximum, so its top band is bounded too
  Lf$stat_params$binwidth <- 0.005
  bw <- .stat_density_2d(Lf)
  expect_equal(max(bw$level_high), 0.03)
  expect_identical(levels(bw$level)[1], "(0.000, 0.005]")
})

test_that("the field above the last of the given breaks stays unfilled", {
  skip_if_no_contour()
  g <- expand.grid(x = 1:20, y = 1:20)
  g$z <- with(g, (x - 1) * (y - 1))
  Lz <- list(
    values = list(x = g$x, y = g$y, z = g$z),
    stat_params = list(filled = TRUE, breaks = c(100, 200)),
    after = list(),
    types = list()
  )
  bz <- .stat_density_2d(Lz)
  expect_identical(levels(bz$level), "(100, 200]")
  # one band, its rings: the region above 100 and, as a hole, above 200
  expect_length(unique(bz$.piece), 1L)
  expect_identical(sort(unique(bz$.ring)), 1:2)
  hole <- bz[bz$.ring == 2, ]
  expect_gt(min((hole$x - 1) * (hole$y - 1)), 199)
})

test_that("mark_contour_filled() keys its bands on a discrete fill scale", {
  skip_if_no_contour()
  p <- vplot(ggplot2::faithfuld) |>
    mark_contour_filled(x = waiting, y = eruptions, z = density)
  sc <- .train_scales(p, .resolve_layers(p))$fill
  expect_identical(sc$type, "discrete")
  expect_identical(sc$levels[1], "(0.000, 0.005]")
  expect_length(unique(sc$colors), length(sc$levels))
  # the band numbers on a continuous scale say why they look wrong
  p2 <- p |> scale_fill_viridis_c()
  expect_warning(
    .train_scales(p2, .resolve_layers(p2)),
    class = "vellumplot_discrete_on_continuous"
  )
  # a number maps as before
  p3 <- vplot(ggplot2::faithfuld) |>
    mark_contour_filled(
      x = waiting,
      y = eruptions,
      z = density,
      fill = after_stat(level_mid)
    ) |>
    scale_fill_viridis_c()
  expect_no_warning(.train_scales(p3, .resolve_layers(p3)))
})
