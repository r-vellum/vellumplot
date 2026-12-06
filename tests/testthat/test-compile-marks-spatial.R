# G7: datashaded density marks.

test_that("mark_datashade() records a datashade layer", {
  p <- vplot(data.frame(x = 1:3, y = 1:3)) |> mark_datashade(x = x, y = y)
  L <- p@layers[[1]]
  expect_identical(L@mark, "datashade")
  expect_equal(L@stat_params$how, "eq_hist")
})

test_that("mark_point(auto = TRUE) records the auto flag", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, auto = TRUE)
  expect_true(p@layers[[1]]@stat_params$auto)
})

test_that("a datashade layer still trains position scales from the data", {
  d <- data.frame(x = c(0, 10), y = c(-5, 5))
  p <- vplot(d) |> mark_datashade(x = x, y = y)
  sc <- vellumplot:::.build_panels(p)$scales
  expect_lt(sc$x$domain[1], 0)
  expect_gt(sc$x$domain[2], 10)
})

test_that("datashade renders, and auto falls back to markers below the threshold", {
  set.seed(1)
  n <- 20000
  df <- data.frame(x = rnorm(n), y = rnorm(n))
  f1 <- local_tempfile(fileext = ".png")
  render_plot(vplot(df) |> mark_datashade(x = x, y = y), f1)
  expect_gt(file.info(f1)$size, 0)
  # small data with auto = TRUE just draws normal points (no error)
  f2 <- local_tempfile(fileext = ".png")
  render_plot(vplot(mtcars) |> mark_point(x = wt, y = mpg, auto = TRUE), f2)
  expect_gt(file.info(f2)$size, 0)
})

test_that("mark_datashade(blend=) wires the layer blend (per-category overlay)", {
  set.seed(1)
  n <- 5000
  df <- data.frame(x = rnorm(n), y = rnorm(n), g = sample(c("a", "b"), n, TRUE))
  p <- vplot(df) |>
    mark_datashade(
      x = x,
      y = y,
      data = subset(df, g == "a"),
      colors = c("black", "#e41a1c"),
      blend = "screen"
    ) |>
    mark_datashade(
      x = x,
      y = y,
      data = subset(df, g == "b"),
      colors = c("black", "#377eb8"),
      blend = "screen"
    )
  expect_identical(
    vapply(p@layers, function(L) L@blend, ""),
    c("screen", "screen")
  )
  f <- local_tempfile(fileext = ".png")
  expect_no_error(render_plot(p, f))
})

test_that("datashade feeds training only a coordinate range, keeps full coords for the emitter", {
  set.seed(1)
  n <- 1000
  df <- data.frame(x = rnorm(n), y = rnorm(n))
  p <- vplot(df) |> mark_datashade(x = x, y = y)
  L <- vellumplot:::.resolve_layers(p)[[1]]
  # training sees a 2-value range, not the full cloud...
  expect_length(L$values$x, 2L)
  expect_equal(L$values$x, range(df$x))
  # ...while the emitter still has every point
  expect_length(L$ds$x, n)
})

test_that("user scale limits short-circuit the position scan (no data-derived range)", {
  df <- data.frame(x = c(0, 100), y = c(0, 100))
  p <- vplot(df) |>
    mark_datashade(x = x, y = y) |>
    scale_x_continuous(limits = c(-10, 200))
  b <- vellumplot:::.build_panels(p)
  # domain comes from the user limits (expanded), not the data range
  expect_lt(b$scales$x$domain[1], 0)
  expect_gt(b$scales$x$domain[2], 100)
})

# --- categorical (count_cat) shading via a mapped colour aesthetic --------------

test_that("mark_datashade(color=) keeps the full category vector for the emitter, trains only levels", {
  set.seed(1)
  n <- 1000
  df <- data.frame(
    x = rnorm(n),
    y = rnorm(n),
    g = sample(c("a", "b", "c"), n, TRUE)
  )
  L <- vellumplot:::.resolve_layers(
    vplot(df) |> mark_datashade(x = x, y = y, color = g)
  )[[1]]
  # full-length category kept for aggregation...
  expect_length(L$ds$cat, n)
  # ...but colour training sees only the unique levels, never the full cloud
  expect_setequal(L$values$color, c("a", "b", "c"))
  expect_length(L$values$color, 3L)
})

test_that("mark_datashade(color=) trains a discrete colour scale with a square-key legend", {
  set.seed(1)
  n <- 2000
  df <- data.frame(x = rnorm(n), y = rnorm(n), g = sample(c("a", "b"), n, TRUE))
  b <- vellumplot:::.build_panels(
    vplot(df) |> mark_datashade(x = x, y = y, color = g)
  )
  expect_identical(b$scales$color$type, "discrete")
  expect_setequal(b$scales$color$levels, c("a", "b"))
  expect_identical(b$scales$color$key_glyph, "square")
})

test_that("categorical datashade renders (one raster + legend), fill= also works", {
  set.seed(1)
  n <- 5000
  df <- data.frame(
    x = c(rnorm(n, -2, 0.3), rnorm(n, 2, 0.3)),
    y = c(rnorm(n, -2, 0.3), rnorm(n, 2, 0.3)),
    g = rep(c("a", "b"), each = n)
  )
  f1 <- local_tempfile(fileext = ".png")
  expect_no_error(render_plot(
    vplot(df) |> mark_datashade(x = x, y = y, color = g),
    f1
  ))
  expect_gt(file.info(f1)$size, 0)
  # fill maps to the same colour scale
  f2 <- local_tempfile(fileext = ".png")
  expect_no_error(render_plot(
    vplot(df) |> mark_datashade(x = x, y = y, fill = g),
    f2
  ))
  expect_gt(file.info(f2)$size, 0)
})

test_that("span / clip are recorded and passed through without error", {
  set.seed(1)
  n <- 5000
  df <- data.frame(x = rnorm(n), y = rnorm(n))
  p <- vplot(df) |> mark_datashade(x = x, y = y, clip = c(0.02, 0.98))
  expect_equal(p@layers[[1]]@stat_params$clip, c(0.02, 0.98))
  f <- local_tempfile(fileext = ".png")
  expect_no_error(render_plot(p, f))
  expect_no_error(render_plot(
    vplot(df) |> mark_datashade(x = x, y = y, span = c(1, 20)),
    f
  ))
})

# --- spread control -------------------------------------------------------------

test_that("mark_datashade(spread=) is recorded and passed through", {
  set.seed(1)
  n <- 5000
  df <- data.frame(x = rnorm(n), y = rnorm(n))
  p <- vplot(df) |> mark_datashade(x = x, y = y, spread = 2)
  expect_equal(p@layers[[1]]@stat_params$spread, 2)
  # default is NULL (raw, unspread output)
  p0 <- vplot(df) |> mark_datashade(x = x, y = y)
  expect_null(p0@layers[[1]]@stat_params$spread)
  # both a fixed radius and "auto" render without error
  f <- local_tempfile(fileext = ".png")
  expect_no_error(render_plot(p, f))
  expect_no_error(render_plot(
    vplot(df) |> mark_datashade(x = x, y = y, spread = "auto"),
    f
  ))
})

# --- auto datashade fallback for lines / segments / edges -----------------------

test_that("auto = TRUE records the flag on line / step / segment / edges", {
  d <- data.frame(x = 1:3, y = 1:3, xend = 4:6, yend = 4:6)
  expect_true(
    (vplot(d) |> mark_line(x = x, y = y, auto = TRUE))@layers[[
      1
    ]]@stat_params$auto
  )
  expect_true(
    (vplot(d) |> mark_step(x = x, y = y, auto = TRUE))@layers[[
      1
    ]]@stat_params$auto
  )
  expect_true(
    (vplot(d) |>
      mark_segment(
        x = x,
        y = y,
        xend = xend,
        yend = yend,
        auto = TRUE
      ))@layers[[1]]@stat_params$auto
  )
  expect_true(
    (vplot(d) |> mark_edges(auto = TRUE))@layers[[1]]@stat_params$auto
  )
  # default is FALSE (the vector path)
  expect_false(
    (vplot(d) |> mark_line(x = x, y = y))@layers[[1]]@stat_params$auto
  )
})

test_that("dense lines / steps datashade above the threshold, draw vectors below it", {
  set.seed(1)
  k <- 60
  m <- 1000 # 60k vertices > .DATASHADE_AUTO (50k)
  d <- data.frame(
    t = rep(seq_len(m), k),
    y = as.vector(apply(matrix(rnorm(k * m), m, k), 2, cumsum)),
    s = rep(seq_len(k), each = m)
  )
  f <- local_tempfile(fileext = ".png")
  render_plot(vplot(d) |> mark_line(x = t, y = y, color = s, auto = TRUE), f)
  expect_gt(file.info(f)$size, 0)
  fs <- local_tempfile(fileext = ".png")
  render_plot(vplot(d) |> mark_step(x = t, y = y, color = s, auto = TRUE), fs)
  expect_gt(file.info(fs)$size, 0)
  # below the threshold, auto = TRUE just draws the ordinary vector line
  fb <- local_tempfile(fileext = ".png")
  render_plot(
    vplot(head(d, 1000)) |> mark_line(x = t, y = y, color = s, auto = TRUE),
    fb
  )
  expect_gt(file.info(fb)$size, 0)
})

test_that("dense segments datashade above the threshold", {
  set.seed(1)
  n <- 60000
  e <- data.frame(x = rnorm(n), y = rnorm(n), xend = rnorm(n), yend = rnorm(n))
  f <- local_tempfile(fileext = ".png")
  render_plot(
    vplot(e) |>
      mark_segment(x = x, y = y, xend = xend, yend = yend, auto = TRUE),
    f
  )
  expect_gt(file.info(f)$size, 0)
})

test_that("the auto fallback is skipped under a warped coordinate system", {
  set.seed(1)
  k <- 60
  m <- 1000
  d <- data.frame(
    t = rep(seq_len(m), k),
    y = as.vector(apply(matrix(rnorm(k * m), m, k), 2, cumsum)),
    s = rep(seq_len(k), each = m)
  )
  # coord_polar / coord_trans refuse raster/datashade marks; the guard must fall
  # back to the vector line rather than error.
  f <- local_tempfile(fileext = ".png")
  expect_no_error(
    render_plot(
      vplot(d) |>
        mark_line(x = t, y = y, color = s, auto = TRUE) |>
        coord_polar(),
      f
    )
  )
  expect_gt(file.info(f)$size, 0)
})

# Hexbin: stat hexbin + mark_hex (uses vellum's hexagon_grob).

resolve1 <- function(p) vellumplot:::.resolve_layers(p)[[1]]

set.seed(1)
d <- data.frame(x = rnorm(2000), y = rnorm(2000))

test_that("mark_hex sets mark/stat and a default count fill", {
  L <- (vplot(d) |> mark_hex(x = x, y = y))@layers[[1]]
  expect_identical(L@mark, "hex")
  expect_identical(L@stat, "hexbin")
  # default fill = after_stat(count)
  expect_true("fill" %in% names(L@encoding))
  expect_true(L@encoding[["fill"]]@after)
})

test_that("a British `colour =` suppresses the default count fill (H12)", {
  # A user-supplied colour (either spelling) must switch off the auto-injected
  # `fill = after_stat(count)` so the two do not conflict.
  dg <- data.frame(
    x = d$x,
    y = d$y,
    g = rep(letters[1:2], length.out = nrow(d))
  )
  L <- (vplot(dg) |> mark_hex(x = x, y = y, colour = g))@layers[[1]]
  expect_false("fill" %in% names(L@encoding))
  expect_true("color" %in% names(L@encoding)) # normalised from `colour`
})

test_that("stat hexbin bins to occupied hexes with count + radius", {
  r <- resolve1(vplot(d) |> mark_hex(x = x, y = y, bins = 25))
  expect_gt(r$n, 0)
  expect_lt(r$n, nrow(d)) # binning reduces the row count
  expect_true(is.numeric(r$values$fill)) # count
  expect_equal(sum(r$values$fill), nrow(d)) # every point counted once
  expect_true(is.numeric(r$values$width) && r$values$width[1] > 0) # hex radius
  # `height` (y-data extent) lets the emitter tile hexes at any panel aspect.
  expect_true(is.numeric(r$values$height) && r$values$height[1] > 0)
})

test_that(".hex_round preserves the axial constraint and is integer", {
  q <- c(0.2, 1.7, -0.6)
  r <- c(-0.1, 0.4, 2.2)
  out <- vellumplot:::.hex_round(q, r)
  expect_true(all(out$q == round(out$q)))
  expect_true(all(out$r == round(out$r)))
})

test_that("mark_hex renders (default and coord_fixed)", {
  f <- local_tempfile(fileext = ".png")
  render_plot(vplot(d) |> mark_hex(x = x, y = y, bins = 20), f)
  expect_gt(file.info(f)$size, 0)
  f2 <- local_tempfile(fileext = ".png")
  render_plot(
    vplot(d) |> mark_hex(x = x, y = y, bins = 20) |> coord_fixed(),
    f2
  )
  expect_gt(file.info(f2)$size, 0)
})

test_that("hexbin fills the central region with ink", {
  img <- render_px(vplot(d) |> mark_hex(x = x, y = y, bins = 20))
  expect_true(has_ink(
    img,
    rows = c(0.35, 0.65),
    cols = c(0.35, 0.65),
    thresh = 0.85
  ))
})

# Images (flags/logos) drawn at data points via mark_image().

# A real, non-square fixture ships with magick (used for aspect-ratio checks).
img <- system.file("images", "building.jpg", package = "magick")
d <- data.frame(x = 1:3, y = c(2, 1, 3), src = rep(img, 3))

test_that("constructor sets mark and carries src/size", {
  L <- (vplot(d) |> mark_image(x = x, y = y, src = src, size = 8))@layers[[1]]
  expect_identical(L@mark, "image")
  expect_true("src" %in% names(L@encoding))
})

test_that("a bare literal src is a constant param, a column is a channel", {
  const <- (vplot(d) |> mark_image(x = x, y = y, src = "logo.png"))@layers[[1]]
  expect_identical(const@params$src, "logo.png")
  expect_false("src" %in% names(const@encoding))

  mapped <- (vplot(d) |> mark_image(x = x, y = y, src = src))@layers[[1]]
  expect_true("src" %in% names(mapped@encoding))
})

test_that("src resolves as a per-row column", {
  r <- vellumplot:::.resolve_layers(
    vplot(d) |> mark_image(x = x, y = y, src = src)
  )[[1]]
  expect_length(r$values$src, 3)
  expect_identical(r$n, 3L)
})

test_that("mapped src, constant src, and coord_flip all render", {
  skip_if_not_installed("magick")
  plots <- list(
    vplot(d) |> mark_image(x = x, y = y, src = src),
    vplot(d) |> mark_image(x = x, y = y, src = img), # constant image
    vplot(d) |>
      mark_image(x = x, y = y, src = src) |>
      coord_flip()
  )
  for (p in plots) {
    f <- local_tempfile(fileext = ".png")
    render_plot(p, f)
    expect_gt(file.info(f)$size, 0)
  }
})

test_that("mark_image renders to SVG (image element embedded)", {
  skip_if_not_installed("magick")
  f <- local_tempfile(fileext = ".svg")
  render_plot(vplot(d) |> mark_image(x = x, y = y, src = src, size = 12), f)
  expect_gt(file.info(f)$size, 0)
})

test_that(".read_image returns pixel dims and an as.raster-able object", {
  skip_if_not_installed("magick")
  im <- vellumplot:::.read_image(img)
  expect_true(im$iw > 0 && im$ih > 0)
  expect_s3_class(grDevices::as.raster(im$raster), "raster")
})

test_that(".read_image errors on a missing or empty path", {
  skip_if_not_installed("magick")
  expect_error(vellumplot:::.read_image("no-such-file.png"), "not found")
  expect_error(vellumplot:::.read_image(""), "non-empty")
})

test_that("mark_image rejects a sketch aesthetic", {
  expect_error(
    vplot(d) |> mark_image(x = x, y = y, src = src, sketch = "wobbly"),
    "not an aesthetic"
  )
})

# Heatmaps + 2-D bin / 1-D density.

train <- function(p) {
  vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p))
}
resolve1 <- function(p) vellumplot:::.resolve_layers(p)[[1]]

d <- expand.grid(x = 1:6, y = 1:6)
d$z <- d$x * d$y

test_that("constructors set mark/stat", {
  expect_identical(
    (vplot(d) |> mark_tile(x = x, y = y, fill = z))@layers[[1]]@mark,
    "tile"
  )
  expect_identical(
    (vplot(d) |> mark_raster(x = x, y = y, fill = z))@layers[[1]]@mark,
    "raster"
  )
  bl <- (vplot(faithful) |> mark_bin2d(x = waiting, y = eruptions))@layers[[1]]
  expect_identical(bl@mark, "tile")
  expect_identical(bl@stat, "bin2d")
  dl <- (vplot(mtcars) |> mark_density(x = mpg))@layers[[1]]
  expect_identical(dl@mark, "area")
  expect_identical(dl@stat, "density")
})

test_that("a British `colour =` suppresses the default count fill on bin2d (H12)", {
  fg <- data.frame(
    waiting = faithful$waiting,
    eruptions = faithful$eruptions,
    g = rep(letters[1:2], length.out = nrow(faithful))
  )
  L <- (vplot(fg) |>
    mark_bin2d(x = waiting, y = eruptions, colour = g))@layers[[1]]
  expect_false("fill" %in% names(L@encoding))
  expect_true("color" %in% names(L@encoding))
})

test_that("stat bin2d produces non-empty cells with count + width/height", {
  r <- resolve1(
    vplot(faithful) |> mark_bin2d(x = waiting, y = eruptions, bins = 10)
  )
  expect_gt(r$n, 0)
  expect_true(is.numeric(r$values$fill)) # after_stat(count)
  expect_true(!is.null(r$values$width) && !is.null(r$values$height))
})

test_that("stat density produces a dense (x, y) curve, y >= 0", {
  r <- resolve1(vplot(mtcars) |> mark_density(x = mpg))
  expect_gt(r$n, 50)
  expect_true(all(r$values$y >= 0))
})

test_that("density forces the y axis through zero", {
  sc <- train(vplot(mtcars) |> mark_density(x = mpg))
  expect_lte(sc$y$domain[1], 0)
})

test_that("tile / raster / bin2d / density render (tile/bin2d also flipped)", {
  renders <- list(
    function() vplot(d) |> mark_tile(x = x, y = y, fill = z),
    function() vplot(d) |> mark_raster(x = x, y = y, fill = z),
    function() vplot(faithful) |> mark_bin2d(x = waiting, y = eruptions),
    function() vplot(mtcars) |> mark_density(x = mpg),
    function() vplot(d) |> mark_tile(x = x, y = y, fill = z) |> coord_flip(),
    function() {
      vplot(faithful) |> mark_bin2d(x = waiting, y = eruptions) |> coord_flip()
    }
  )
  for (mk in renders) {
    f <- local_tempfile(fileext = ".png")
    render_plot(mk(), f)
    expect_gt(file.info(f)$size, 0)
  }
})

test_that("mark_raster errors on an irregular grid and under coord_flip", {
  irreg <- vplot(mtcars) |> mark_raster(x = wt, y = mpg, fill = hp)
  expect_error(
    render_plot(irreg, local_tempfile(fileext = ".png")),
    "regular grid"
  )
  expect_error(
    render_plot(
      vplot(d) |> mark_raster(x = x, y = y, fill = z) |> coord_flip(),
      local_tempfile(fileext = ".png")
    ),
    "coord_flip"
  )
})

test_that("mark_raster rejects a duplicated cell with a compensating gap (H27)", {
  # Right row count (36) but cell (1,1) duplicated and (2,1) missing: the
  # count-only check would pass and leave a transparent hole.
  dd <- d
  dd$x[dd$x == 2 & dd$y == 1] <- 1 # (2,1) -> a second (1,1)
  expect_error(
    render_plot(
      vplot(dd) |> mark_raster(x = x, y = y, fill = z),
      local_tempfile(fileext = ".png")
    ),
    "regular grid"
  )
})

test_that("tile heatmap fills the panel with coloured cells", {
  img <- render_px(vplot(d) |> mark_tile(x = x, y = y, fill = z))
  # very little grey panel remains (tiles cover it)
  panel <- count_near(img, c(0.92, 0.92, 0.92))
  expect_lt(panel, 0.2 * prod(dim(img)[1:2]))
})

test_that("mark_raster() rejects categorical and irregular grids with a clear message", {
  # a categorical axis has no cell width -> clear error, not `'min' not meaningful`
  df_cat <- expand.grid(x = c("a", "b", "c"), y = 1:3)
  df_cat$z <- seq_len(9)
  expect_error(
    plot_svg(vplot(df_cat) |> mark_raster(x = x, y = y, fill = z)),
    "numeric.*date.*mark_tile"
  )
  # an irregularly-spaced complete grid would silently misplace cells -> error
  df_irr <- expand.grid(x = c(1, 2, 4), y = c(1, 2, 4))
  df_irr$z <- seq_len(9)
  expect_error(
    plot_svg(vplot(df_irr) |> mark_raster(x = x, y = y, fill = z)),
    "evenly-spaced"
  )
  # a regular numeric grid and a regular date grid both render
  df_reg <- expand.grid(x = 1:3, y = 1:3)
  df_reg$z <- seq_len(9)
  expect_no_error(plot_svg(
    vplot(df_reg) |> mark_raster(x = x, y = y, fill = z)
  ))
  df_date <- expand.grid(x = as.Date("2020-01-01") + 0:2, y = 1:3)
  df_date$z <- seq_len(9)
  expect_no_error(plot_svg(
    vplot(df_date) |> mark_raster(x = x, y = y, fill = z)
  ))
})

# Tiles and rasters on a continuous axis train on their edges, so the end
# cells are not clipped (VP-99), as ggplot2 does.

.domains <- function(p) {
  s <- vellumplot:::.build_panels(p)$scales
  list(x = s$x$domain, y = s$y$domain)
}
.exp5 <- function(r) r + c(-1, 1) * 0.05 * diff(r)

test_that("tile edges widen continuous x and y like ggplot2 (VP-99)", {
  d <- data.frame(x = c(10, 20, 40), y = c(3, 5, 2))
  # ggplot2 layer_scales(): x 5..45, y 1.5..5.5 (resolution 10 and 1)
  expect_equal(
    .domains(vplot(d) |> mark_tile(x = x, y = y)),
    list(x = .exp5(c(5, 45)), y = .exp5(c(1.5, 5.5)))
  )
  # an explicit width / height (data units)
  expect_equal(
    .domains(vplot(d) |> mark_tile(x = x, y = y, width = 4, height = 0.5)),
    list(x = .exp5(c(8, 42)), y = .exp5(c(1.75, 5.25)))
  )
  tl <- expand.grid(x = c(0.5, 1.5, 3), y = c(10, 20, 30))
  p <- vplot(tl) |> mark_tile(x = x, y = y)
  expect_equal(.domains(p), list(x = .exp5(c(0, 3.5)), y = .exp5(c(5, 35))))
  # reversed and flipped axes keep the extent (and the reversal)
  expect_equal(
    .domains(p |> scale_x_reverse() |> scale_y_reverse()),
    list(x = rev(.exp5(c(0, 3.5))), y = rev(.exp5(c(5, 35))))
  )
  expect_equal(.domains(p |> coord_flip()), .domains(p))
})

test_that("raster cells widen the domain, and limits still win (VP-99)", {
  g <- expand.grid(x = 1:5, y = 1:5)
  expect_equal(
    .domains(vplot(g) |> mark_raster(x = x, y = y)),
    list(x = .exp5(c(0.5, 5.5)), y = .exp5(c(0.5, 5.5)))
  )
  expect_equal(
    .domains(vplot(g) |> mark_tile(x = x, y = y) |> xlim(1, 5))$x,
    .exp5(c(1, 5))
  )
  # a categorical axis already pads half a band
  dc <- data.frame(x = c("a", "b"), y = c(1, 2))
  expect_equal(.domains(vplot(dc) |> mark_tile(x = x, y = y))$x, c(0.5, 2.5))
})

test_that("a constant tile width is drawn (VP-99)", {
  d <- data.frame(x = c(10, 20, 40), y = c(1, 1, 1))
  el <- vellum::scene_model(
    vellum::as_vellum_scene(vplot(d) |> mark_tile(x = x, y = y, width = 4))
  )$elements
  r <- el[el$mark == "rect" & el$panel == "panel-1-1", ]
  r <- r[-which.max(r$w * r$h), ]
  r <- r[order(r$x), ]
  expect_equal(r$w / (diff(r$x[1:2]) / 10), rep(4, 3))
})

test_that("date tiles keep a date axis (VP-99)", {
  d <- data.frame(t = as.Date("2024-01-01") + c(0, 10, 20), y = 1)
  dom <- .domains(vplot(d) |> mark_tile(x = t, y = y))$x
  t0 <- as.numeric(as.Date("2024-01-01"))
  expect_equal(dom, t0 + .exp5(c(-5, 25)))
})

# Regression tests for the review-remediation Phase 2: silent wrong-output
# correctness fixes.

# --- B2: mark_point(auto=) must not datashade under a warped coord ----------

marks_of <- function(p) {
  m <- vellum::scene_model(vellum::as_vellum_scene(p))
  table(m$elements$mark)
}

test_that("auto point datashades under cartesian but not under polar/trans", {
  n <- vellumplot:::.DATASHADE_AUTO + 5000L
  df <- data.frame(x = runif(n), y = runif(n))

  # cartesian: the datashade fallback fires -> the cloud becomes a raster, so no
  # per-point "point" elements are emitted.
  cart <- marks_of(vplot(df) |> mark_point(x = x, y = y, auto = TRUE))
  expect_false("point" %in% names(cart))

  # polar: datashade bins in linear space and would misplace, so the guard skips
  # it and the vector path draws every point.
  pol <- marks_of(
    vplot(df) |> mark_point(x = x, y = y, auto = TRUE) |> coord_polar()
  )
  expect_equal(unname(pol["point"]), n)

  # coord_trans is warped too -> vector path. (Strictly-positive data so the
  # log10 transform's domain is satisfied.)
  dfp <- data.frame(x = runif(n, 1, 10), y = runif(n, 1, 10))
  tr <- marks_of(
    vplot(dfp) |>
      mark_point(x = x, y = y, auto = TRUE) |>
      coord_trans(x = "log10")
  )
  expect_equal(unname(tr["point"]), n)
})

# Regression tests for REVIEW3 Batch 5 (opportunistic correctness/robustness).

# --- 5A: guides(fill=) alias match + coord limit validation ------------------


test_that("mark_hex honours a mapped alpha via the trained scale", {
  set.seed(1)
  d <- data.frame(x = rnorm(200), y = rnorm(200))
  p <- vplot(d) |> mark_hex(x = x, y = y, alpha = after_stat(count))
  f <- local_tempfile(fileext = ".png")
  expect_no_error(render_plot(p, f))
})
