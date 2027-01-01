# coord_cartesian(): view-window zoom (clip, not drop).

test_that("coord_cartesian(xlim=) zooms the trained x domain", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    coord_cartesian(xlim = c(2, 4))
  x <- train_scales(p)$x
  # 5% expansion around c(2, 4)
  expect_equal(x$domain, scales::expand_range(c(2, 4), mul = 0.05))
  expect_true(all(x$breaks >= 2 & x$breaks <= 4))
})

test_that("zoom clips but does not drop data, and renders", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    coord_cartesian(ylim = c(20, 30))
  # all rows still resolve (no filtering)
  res <- vellumplot:::.resolve_layers(p)
  expect_identical(res[[1]]$n, nrow(mtcars))
  expect_renders(p)
})

test_that("coord limits take precedence over scale limits", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(limits = c(0, 6)) |>
    coord_cartesian(xlim = c(2, 4))
  expect_equal(
    train_scales(p)$x$domain,
    scales::expand_range(c(2, 4), mul = 0.05)
  )
})

test_that("coord_cartesian without limits is a no-op vs default", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  same <- base |> coord_cartesian()
  expect_equal(train_scales(base)$x$domain, train_scales(same)$x$domain)
})

test_that("coord_cartesian(expand = FALSE) ends the axes on the data, as ggplot2", {
  dom <- function(p) {
    sc <- build_panels(p)$scales
    list(x = sc$x$domain, y = sc$y$domain)
  }
  d <- data.frame(x = c(1, 5), y = c(10, 30))
  pts <- vplot(d) |> mark_point(x = x, y = y)
  # ggplot2 4.0.3 panel ranges
  expect_equal(
    dom(pts |> coord_cartesian(expand = FALSE)),
    list(x = c(1, 5), y = c(10, 30))
  )
  expect_equal(
    dom(pts |> coord_cartesian(xlim = c(0, 10), expand = FALSE))$x,
    c(0, 10)
  )
  # a scale's own expand is dropped too
  expect_equal(
    dom(
      pts |>
        scale_x_continuous(expand = c(0.5, 0)) |>
        coord_cartesian(expand = FALSE)
    )$x,
    c(1, 5)
  )
  # a discrete axis runs from its first level to its last, or to the bars
  d4 <- data.frame(x = letters[1:4], y = 1:4)
  expect_equal(
    dom(
      vplot(d4) |> mark_point(x = x, y = y) |> coord_cartesian(expand = FALSE)
    )$x,
    c(1, 4)
  )
  expect_equal(
    dom(
      vplot(d4) |>
        mark_point(x = x, y = y) |>
        coord_cartesian(xlim = c(2, 3), expand = FALSE)
    )$x,
    c(2, 3)
  )
  bars <- vplot(d4[1:3, ]) |> mark_bar(x = x, y = y)
  expect_equal(
    dom(bars |> coord_cartesian(expand = FALSE)),
    list(x = c(0.55, 3.45), y = c(0, 3))
  )
  expect_renders(pts |> coord_cartesian(expand = FALSE))
})

test_that("an NA coord limit on a discrete axis ends at the bars, as ggplot2", {
  d <- data.frame(g = c("a", "b", "c"), n = c(3, 5, 2))
  xdom <- function(xlim) {
    p <- vplot(d) |>
      mark_bar(x = g, y = n) |>
      coord_cartesian(xlim = xlim, expand = FALSE)
    build_panels(p)$scales$x$domain
  }
  # ggplot2 4.0.3 panel ranges: the NA end is the outer edge of the end bar
  expect_equal(xdom(c(NA, 2.5)), c(0.55, 2.5))
  expect_equal(xdom(c(1.5, NA)), c(1.5, 3.45))
})

test_that("coord_cartesian(expand =) picks the panel sides, as ggplot2", {
  dom <- function(p) {
    sc <- build_panels(p)$scales
    list(x = sc$x$domain, y = sc$y$domain)
  }
  d <- data.frame(x = c(1, 5), y = c(10, 30))
  pts <- vplot(d) |> mark_point(x = x, y = y)
  # ggplot2 4.0.3 panel ranges
  expect_equal(
    dom(pts |> coord_cartesian(expand = c(top = FALSE))),
    list(x = c(0.8, 5.2), y = c(9, 30))
  )
  expect_equal(
    dom(pts |> coord_cartesian(expand = c(FALSE, TRUE, TRUE, FALSE))),
    list(x = c(1, 5.2), y = c(9, 30))
  )
  # the sides are the panel's: under coord_flip() x runs up the side
  expect_equal(
    dom(pts |> coord_flip(expand = c(top = FALSE))),
    list(x = c(0.8, 5), y = c(9, 31))
  )
  expect_equal(
    dom(pts |> coord_flip(expand = c(left = FALSE))),
    list(x = c(0.8, 5.2), y = c(10, 31))
  )
  # a reversed axis starts at the left
  expect_equal(
    dom(
      pts |> scale_x_reverse() |> coord_cartesian(expand = c(left = FALSE))
    )$x,
    c(5, 0.8)
  )
  expect_equal(
    dom(pts |> coord_fixed(expand = c(bottom = FALSE)))$y,
    c(10, 31)
  )
  # every side padded is the default
  expect_null(
    (pts |> coord_cartesian(expand = c(TRUE, TRUE)))@coord@expand_sides
  )
})

test_that("coord_cartesian(expand =) refuses what is not a side flag", {
  pts <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_error(coord_cartesian(pts, expand = NA), "expand")
  expect_error(coord_cartesian(pts, expand = "no"), "expand")
  expect_error(coord_cartesian(pts, expand = rep(TRUE, 5)), "at most 4")
  expect_error(coord_cartesian(pts, expand = c(up = FALSE)), "up")
  expect_identical(
    coord_cartesian(pts, expand = 0)@coord@expand_sides,
    rep(FALSE, 4)
  )
})

test_that("faceted plots render under a zoom, coord_flip() and coord_polar()", {
  pts <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> facet_wrap(~cyl)
  expect_renders(pts |> coord_cartesian(xlim = c(2, 4)))
  expect_renders(pts |> coord_flip())
  expect_renders(
    vplot(mtcars) |>
      mark_bar(x = factor(cyl)) |>
      facet_wrap(~am) |>
      coord_polar(theta = "x")
  )
})

# coord_fixed()/coord_equal() + theme(aspect.ratio=): aspect lock via vellum's
# vl_grid_layout(respect=).

# Numeric value of the i-th track in a vellum unit vector.
trackval <- function(u, i) vctrs_field(u, "value")[i]

test_that("coord_fixed sets respect and weights the panel by the data ranges", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_fixed()
  l <- lay_of(p, coord = TRUE)
  expect_true(l$respect)
  # default coord (no fixed) leaves respect off
  expect_false(
    lay_of(vplot(mtcars) |> mark_point(x = wt, y = mpg), coord = TRUE)$respect
  )
})

test_that("coord_equal is coord_fixed(ratio = 1)", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_fixed()
  b <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_equal()
  expect_identical(a@coord@kind, "fixed")
  expect_identical(b@coord@kind, "fixed")
  expect_equal(b@coord@ratio, 1)
})

test_that("the panel null-weight ratio encodes ratio * yrange : xrange", {
  built <- vellumplot:::.build_panels(
    vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_fixed(ratio = 2)
  )
  sx <- built$scales$x$domain
  sy <- built$scales$y$domain
  rt <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())
  l <- vellumplot:::.build_layout(
    built,
    list(),
    list(),
    rt,
    FALSE,
    vellumplot:::.coord_of(
      vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_fixed(ratio = 2)
    )
  )
  # the single panel column/row carry weights xr and ratio*yr
  wcol <- trackval(l$widths, l$panel_col[1])
  hrow <- trackval(l$heights, l$panel_row[1])
  expect_equal(wcol, abs(diff(sx)), tolerance = 1e-6)
  expect_equal(hrow, 2 * abs(diff(sy)), tolerance = 1e-6)
})

test_that("theme(aspect.ratio=) locks aspect without coord_fixed", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    theme(aspect.ratio = 0.5)
  l <- lay_of(p, coord = TRUE)
  expect_true(l$respect)
  expect_equal(trackval(l$heights, l$panel_row[1]), 0.5, tolerance = 1e-6)
  expect_equal(trackval(l$widths, l$panel_col[1]), 1, tolerance = 1e-6)
})

test_that("coord_fixed renders (incl. a custom ratio and faceting)", {
  for (p in list(
    vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_fixed(),
    vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_fixed(ratio = 0.1),
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      facet_wrap(~cyl) |>
      coord_fixed()
  )) {
    expect_renders(p)
  }
})

# coord_flip(): swap the x and y axes at render time.

# Near-black ink count in a fractional region of a rendered image.
ink_in <- function(img, rows, cols) {
  H <- dim(img)[1]
  W <- dim(img)[2]
  rr <- seq(max(1, floor(rows[1] * H)), min(H, ceiling(rows[2] * H)))
  cc <- seq(max(1, floor(cols[1] * W)), min(W, ceiling(cols[2] * W)))
  sub <- img[rr, cc, 1:3, drop = FALSE]
  sum(rowSums(sub <= 0.4, dims = 2) == 3)
}

test_that("coord_flip leaves the trained scales unchanged", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  pf <- p |> coord_flip()
  expect_equal(train_scales(p)$x$domain, train_scales(pf)$x$domain)
  expect_equal(train_scales(p)$y$domain, train_scales(pf)$y$domain)
})

test_that("flipped bars extend horizontally, not vertically", {
  up <- render_px(vplot(mtcars) |> mark_bar(x = factor(cyl)))
  fl <- render_px(vplot(mtcars) |> mark_bar(x = factor(cyl)) |> coord_flip())
  # Upright bars fill columns (vertical extent); flipped bars fill rows.
  # In the bottom-left quadrant the flipped chart has a long horizontal bar
  # (ink spanning far to the right) absent in the upright chart's far-right-low
  # region near the axis. Compare ink along a low horizontal strip vs a left
  # vertical strip.
  # Flipped: a horizontal strip near the bottom is mostly bar ink.
  expect_gt(ink_in(fl, rows = c(0.75, 0.9), cols = c(0.1, 0.8)), 0)
  # Upright: that same low-wide strip is mostly empty panel (bars are columns),
  # so flipped has strictly more ink there.
  expect_gt(
    ink_in(fl, rows = c(0.75, 0.9), cols = c(0.1, 0.8)),
    ink_in(up, rows = c(0.75, 0.9), cols = c(0.1, 0.8))
  )
})

test_that("flip swaps which scale drives each axis title", {
  # bottom-axis title becomes the y-scale's name, left becomes the x-scale's.
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    labs(x = "WEIGHT", y = "MILES")
  f <- local_tempfile(fileext = ".svg")
  render_plot(p |> coord_flip(), f)
  svg <- paste(readLines(f), collapse = "\n")
  expect_true(grepl("WEIGHT", svg))
  expect_true(grepl("MILES", svg))
})

test_that("flipped point/line/smooth/rule render", {
  for (build in list(
    function(x) x |> mark_point(x = wt, y = mpg),
    function(x) x |> mark_line(x = wt, y = mpg),
    function(x) {
      x |>
        mark_point(x = wt, y = mpg) |>
        mark_smooth(x = wt, y = mpg, method = "loess", formula = y ~ x)
    },
    function(x) x |> mark_point(x = wt, y = mpg) |> mark_rule(xintercept = 3)
  )) {
    expect_renders(build(vplot(mtcars)) |> coord_flip())
  }
})

# coord_polar(): bars -> wedges (pie / rose), a square aspect-locked panel with
# collapsed gutters, and concentric/radial gridlines + labels drawn in-panel.

lay_polar <- function(p) {
  built <- vellumplot:::.build_panels(p)
  rt <- plot_theme(p)
  vellumplot:::.build_layout(
    built,
    list(),
    p@labels,
    rt,
    FALSE,
    vellumplot:::.coord_of(p)
  )
}
# ---- spec-level ------------------------------------------------------------

test_that("coord_polar sets the polar coord with sane defaults", {
  p <- vplot(mtcars) |> mark_bar(x = factor(cyl)) |> coord_polar()
  expect_identical(p@coord@kind, "polar")
  expect_identical(p@coord@theta, "x")
  expect_equal(p@coord@start, 0)
  expect_equal(p@coord@direction, 1)
})

test_that("coord_polar validates theta and direction", {
  p <- vplot(mtcars) |> mark_bar(x = factor(cyl))
  expect_error(coord_polar(p, theta = "z"))
  expect_error(coord_polar(p, direction = 2))
})

test_that("a polar layout is square (respect) with collapsed axis gutters", {
  p <- vplot(mtcars) |> mark_bar(x = factor(cyl)) |> coord_polar()
  l <- lay_polar(p)
  expect_true(l$respect)
  # the y-title and x-title tracks collapse to zero width/height
  expect_equal(trackval(l$widths, l$ytitle_col), 0)
  expect_equal(trackval(l$heights, l$xtitle_row), 0)
})

test_that("print shows the polar coord parameters", {
  p <- vplot(mtcars) |>
    mark_bar(x = factor(cyl)) |>
    coord_polar(theta = "x", direction = -1)
  # Capture the cli spec tree stream-agnostically: cli routes cli_*() output to
  # stdout unless stdout is sunk, so a fixed capture.output(type="message") only
  # catches it in some run modes. cli_fmt() captures it regardless (as test-vplot.R).
  out <- paste(cli::cli_fmt(summary(p)), collapse = " ")
  expect_match(out, "polar")
  expect_match(out, "theta=x")
})

# ---- rendering -------------------------------------------------------------

test_that("a pie (stacked bar, theta = y) renders slices in the matching fills", {
  df <- data.frame(cat = c("a", "b"), n = c(1, 1))
  p <- vplot(df) |>
    mark_bar(x = factor(1), y = n, fill = cat, position = "stack") |>
    coord_polar(theta = "y")
  img <- render_px(p)
  # two equal slices -> the two default qualitative fills appear in ~equal area
  pal <- vellumplot:::.qual_palette(2)
  hex2rgb <- function(h) grDevices::col2rgb(h)[, 1] / 255
  a <- count_near(img, hex2rgb(pal[1]))
  b <- count_near(img, hex2rgb(pal[2]))
  expect_gt(a, 1000)
  expect_gt(b, 1000)
  expect_lt(abs(a - b) / max(a, b), 0.25)
})

test_that("a rose (categorical bar, theta = x) renders and is centred ink", {
  p <- vplot(mtcars) |> mark_bar(x = factor(cyl)) |> coord_polar(theta = "x")
  img <- render_px(p)
  # wedge fill (default grey35) near the panel centre; thresh above 0.35 so the
  # mid-grey counts as ink
  expect_true(has_ink(
    img,
    rows = c(0.45, 0.6),
    cols = c(0.35, 0.55),
    thresh = 0.5
  ))
})

test_that("polar gridlines draw circles (ink off the cardinal axes)", {
  # a faint major-grid circle should put non-background ink on the diagonal,
  # which a square/box grid would not.
  p <- vplot(mtcars) |> mark_bar(x = factor(cyl)) |> coord_polar(theta = "x")
  img <- render_px(p)
  expect_true(has_ink(
    img,
    rows = c(0.2, 0.45),
    cols = c(0.2, 0.4),
    thresh = 0.97
  ))
})

test_that("a polar line is densified into a smooth arc (curve, not chord)", {
  # a single segment spanning a quarter turn at constant radius: the arc bulges
  # out to that radius mid-way, where a straight chord would cut well inside.
  d <- data.frame(a = c(0, 1), r = c(1, 1))
  p <- vplot(d) |>
    mark_line(x = a, y = r) |>
    scale_x_continuous(limits = c(0, 4)) |>
    coord_polar(theta = "x")
  xy <- vellumplot:::.polar_munch(
    list(
      polar = vellumplot:::.polar_ctx(
        p@coord,
        list(domain = c(0, 4)),
        list(domain = c(0, 1))
      )
    ),
    c(0, 1),
    c(1, 1)
  )
  # densification inserts intermediate vertices
  expect_gt(length(xy$x), 2)
  expect_no_error(render_px(p))
})

# The polar context of a plot's first panel.
polar_ctx_of <- function(p) {
  b <- vellumplot:::.build_panels(p)
  vellumplot:::.polar_ctx(
    vellumplot:::.coord_of(p),
    b$panels[[1]]$x_sc,
    b$panels[[1]]$y_sc
  )
}

test_that("coord_polar() spans its angle and radius axes over their data range", {
  d <- data.frame(a = 1:4, r = 1:4)
  base <- vplot(d) |> mark_point(x = a, y = r)
  ctx <- polar_ctx_of(base |> coord_polar())
  expect_equal(ctx$theta_dom, c(1, 4))
  expect_equal(ctx$r_dom, c(1, 4))
  # the ends of the angle range meet at the start angle
  ang <- ctx$theta_map(c(1, 4))
  expect_equal(cos(ang[1]), cos(ang[2]))
  expect_equal(sin(ang[1]), sin(ang[2]))
  # and the breaks there share one label, as ggplot2 prints them
  expect_identical(ctx$theta_sc$labels, c("2", "3", "1/4"))
  expect_equal(ctx$theta_sc$breaks, c(2, 3, 4))
  # theta = "y" too
  ty <- polar_ctx_of(base |> coord_polar(theta = "y"))
  expect_equal(ty$theta_dom, c(1, 4))
  expect_equal(ty$r_dom, c(1, 4))
  # a single value keeps a window around it, with no doubled labels
  one <- polar_ctx_of(
    vplot(data.frame(a = 5, r = 1:2)) |>
      mark_point(x = a, y = r) |>
      coord_polar()
  )
  expect_false(any(grepl("/", one$theta_sc$labels)))
})

test_that("coord_polar() draws bars from the centre to the rim, as ggplot2", {
  d <- data.frame(g = c("a", "b", "c"), v = c(1, 2, 3))
  # a rose: the radius runs from 0 to the longest bar, which reaches the rim
  rose <- polar_sectors(vplot(d) |> mark_bar(x = g, y = v) |> coord_polar())
  ctx <- polar_ctx_of(vplot(d) |> mark_bar(x = g, y = v) |> coord_polar())
  expect_equal(ctx$r_dom, c(0, 3))
  expect_equal(rose$r0, rep(0, 3))
  expect_equal(rose$r1, ctx$rmax * c(1, 2, 3) / 3)
  # a bullseye: the discrete radius spans the rings, centre to rim
  eye <- polar_sectors(
    vplot(d) |> mark_bar(x = g, y = v) |> coord_polar(theta = "y")
  )
  expect_equal(min(eye$r0), 0)
  expect_equal(max(eye$r1), ctx$rmax)
})

test_that("coord_polar() spans a discrete radius over its bars, as ggplot2", {
  d <- data.frame(g = c("a", "b", "c"), n = c(3, 5, 2))
  base <- vplot(d) |> mark_bar(x = g, y = n)
  # ggplot2's panel_params: r.range c(0.55, 3.45), the bars 0.9 wide
  ctx <- polar_ctx_of(base |> coord_polar(theta = "y"))
  expect_equal(ctx$r_dom, c(0.55, 3.45))
  # the rings keep ggplot2's gaps: each 0.9 of a band of 2.9
  eye <- polar_sectors(base |> coord_polar(theta = "y"))
  expect_equal(eye$r1 - eye$r0, rep(ctx$rmax * 0.9 / 2.9, 3))
  # a count, a set width and a point layer span as ggplot2's radius does
  r_of <- function(p) polar_ctx_of(p |> coord_polar(theta = "y"))$r_dom
  expect_equal(r_of(vplot(d) |> mark_bar(x = g)), c(0.55, 3.45))
  expect_equal(r_of(vplot(d) |> mark_bar(x = g, y = n, width = 1)), c(0.5, 3.5))
  expect_equal(
    r_of(vplot(d) |> mark_bar(x = g, y = n, width = 0.5)),
    c(0.75, 3.25)
  )
  expect_equal(r_of(vplot(d) |> mark_point(x = g, y = n)), c(1, 3))
  # the wedges of a rose still fill their band on the angle
  rose <- polar_sectors(base |> coord_polar())
  expect_equal(sum(rose$theta1 - rose$theta0), 2 * pi)
})

test_that("a pie from one bar at a constant x fills the disc", {
  d <- data.frame(g = c("a", "b", "c"), n = c(3, 5, 2))
  p <- vplot(d) |> mark_bar(x = 1, y = n, fill = g) |> coord_polar(theta = "y")
  pie <- polar_sectors(p)
  ctx <- polar_ctx_of(p)
  expect_equal(pie$r0, rep(0, 3))
  expect_equal(pie$r1, rep(ctx$rmax, 3))
  expect_equal(sum(pie$theta1 - pie$theta0), 2 * pi)
  expect_equal(sort(pie$theta1 - pie$theta0), 2 * pi * c(2, 3, 5) / 10)
})

test_that("polar bars on a continuous x train the axis on their drawn width", {
  d <- data.frame(x = c(1, 2, 3), v = c(1, 2, 3))
  base <- vplot(d) |> mark_bar(x = x, y = v)
  # on the angle, the full-width wedges tile exactly one turn
  rose <- polar_sectors(base |> coord_polar())
  expect_equal(polar_ctx_of(base |> coord_polar())$theta_dom, c(0.5, 3.5))
  expect_equal(sum(rose$theta1 - rose$theta0), 2 * pi)
  # on the radius, the rings run from the centre to the rim
  p <- base |> coord_polar(theta = "y")
  rings <- polar_sectors(p)
  ctx <- polar_ctx_of(p)
  # (rings 90% of their band wide, as ggplot2's bars)
  expect_equal(ctx$r_dom, c(0.55, 3.45))
  expect_equal(range(c(rings$r0, rings$r1)), c(0, ctx$rmax))
})

test_that("a set expand and coord_radial() keep the axis padding", {
  d <- data.frame(a = 1:4, r = 1:4)
  base <- vplot(d) |> mark_point(x = a, y = r)
  radial <- polar_ctx_of(base |> coord_radial())
  expect_equal(radial$theta_dom, c(0.85, 4.15))
  expect_equal(radial$r_dom, c(0.85, 4.15))
  expect_equal(
    polar_ctx_of(
      base |> scale_x_continuous(expand = c(0.1, 0)) |> coord_polar()
    )$theta_dom,
    c(0.7, 4.3)
  )
  # a discrete angle axis keeps its half band each side
  ctx <- polar_ctx_of(
    vplot(mtcars) |> mark_bar(x = factor(cyl)) |> coord_polar()
  )
  expect_equal(ctx$theta_dom, c(0.5, 3.5))
})

test_that("coord_radial() pads a discrete axis by 0.6 of a band, as ggplot2", {
  d <- data.frame(g = c("a", "b", "c"), n = c(3, 5, 2))
  base <- vplot(d) |> mark_bar(x = g, y = n)
  # a rose: each wedge takes 1 / 3.2 of the turn, the first starting 0.1 / 3.2
  # past the start angle, as ggplot2's theta range of [0.4, 3.6]
  rose <- base |> coord_radial()
  expect_equal(polar_ctx_of(rose)$theta_dom, c(0.4, 3.6))
  wedges <- polar_sectors(rose)
  expect_equal(abs(wedges$theta1 - wedges$theta0), rep(2 * pi / 3.2, 3))
  expect_equal(
    pi / 2 - max(wedges$theta0[1], wedges$theta1[1]),
    2 * pi * 0.1 / 3.2
  )
  # a discrete radius (rings) likewise
  rings <- polar_ctx_of(base |> coord_radial(theta = "y"))
  expect_equal(rings$r_dom, c(0.4, 3.6))
  # bars measured in levels along a discrete radius still reach down to 0
  lev <- data.frame(g = c("a", "b", "c"), h = c("x", "y", "y"))
  low <- polar_ctx_of(
    vplot(lev) |> mark_bar(x = h, y = g) |> coord_radial()
  )
  expect_equal(low$r_dom, c(0, 3.6))
  # coord_polar() keeps the half band, as ggplot2's does
  expect_equal(polar_ctx_of(base |> coord_polar())$theta_dom, c(0.5, 3.5))
})

test_that("coord_radial(expand = FALSE) spans the data, as ggplot2", {
  d <- data.frame(a = c(1, 2, 4), r = c(1, 3, 2))
  base <- vplot(d) |> mark_point(x = a, y = r)
  # ggplot2's theta.range and r.range are both the data range
  ctx <- polar_ctx_of(base |> coord_radial(expand = FALSE))
  expect_equal(ctx$theta_dom, c(1, 4))
  expect_equal(ctx$r_dom, c(1, 3))
  expect_equal(
    polar_ctx_of(base |> coord_radial(expand = FALSE, end = pi))$theta_dom,
    c(1, 4)
  )
  # bars on a discrete angle fill the turn; the rings reach the centre
  g <- data.frame(g = c("a", "b", "c"), n = c(3, 5, 2))
  bars <- vplot(g) |> mark_bar(x = g, y = n)
  ctx <- polar_ctx_of(bars |> coord_radial(expand = FALSE))
  expect_equal(ctx$theta_dom, c(0.5, 3.5))
  expect_equal(ctx$r_dom[1], 0)
  expect_error(base |> coord_radial(expand = NA), "TRUE.*FALSE")
  # a scale's own expand gives way too, as ggplot2's theta.range [1, 4]
  # and r.range [1, 3] show; coord_polar() keeps it, as ggplot2's does
  own <- base |>
    scale_x_continuous(expand = c(0.2, 0)) |>
    scale_y_continuous(expand = c(0, 1))
  tight <- polar_ctx_of(own |> coord_radial(expand = FALSE))
  expect_equal(tight$theta_dom, c(1, 4))
  expect_equal(tight$r_dom, c(1, 3))
  polar <- polar_ctx_of(own |> coord_polar())
  expect_equal(polar$theta_dom, c(0.4, 4.6))
  expect_equal(polar$r_dom, c(0, 4))
  expect_equal(
    polar_ctx_of(own |> coord_radial())$theta_dom,
    c(0.4, 4.6)
  )
  # the setting survives a spec round trip
  back <- spec_from_json(spec_to_json(own |> coord_radial(expand = FALSE)))
  expect_false(back@coord@expand)
  expect_equal(polar_ctx_of(back)$theta_dom, c(1, 4))
  skip_if_not_installed("ggplot2")
  b <- ggplot2::ggplot_build(
    ggplot2::ggplot(d, ggplot2::aes(a, r)) +
      ggplot2::geom_point() +
      ggplot2::scale_x_continuous(expand = ggplot2::expansion(mult = 0.2)) +
      ggplot2::scale_y_continuous(expand = ggplot2::expansion(add = 1)) +
      ggplot2::coord_radial(expand = FALSE)
  )$layout$panel_params[[1]]
  expect_equal(tight$theta_dom, b$theta.range)
  expect_equal(tight$r_dom, b$r.range)
})

test_that("a pie under coord_radial() stays closed and fills the disc", {
  d <- data.frame(g = c("a", "b", "c"), n = c(3, 5, 2))
  stacked <- vplot(d) |>
    mark_bar(x = "", y = n, fill = g) |>
    coord_radial(theta = "y")
  pie <- vplot(d) |>
    mark_pie(value = n, fill = g) |>
    coord_radial(theta = "y")
  tight <- vplot(d) |>
    mark_pie(value = n, fill = g) |>
    coord_radial(theta = "y", expand = FALSE)
  for (p in list(stacked, pie, tight)) {
    s <- polar_sectors(p)
    ctx <- polar_ctx_of(p)
    expect_equal(abs(sum(s$theta1 - s$theta0)), 2 * pi)
    expect_equal(s$r0, rep(0, 3))
    expect_equal(s$r1, rep(ctx$rmax, 3))
  }
})

test_that("coord_radial()'s padding survives a spec round trip", {
  p <- vplot(data.frame(a = 1:4, r = 1:4)) |>
    mark_point(x = a, y = r) |>
    coord_radial()
  back <- spec_from_json(spec_to_json(p))
  expect_true(back@coord@expand)
  expect_false(
    spec_from_json(spec_to_json(p |> coord_polar()))@coord@expand
  )
})

test_that("a polar spec saved without `expand` keeps its padded axes", {
  p <- vplot(data.frame(a = 1:4, r = 1:4)) |>
    mark_point(x = a, y = r) |>
    coord_polar()
  # a full circle, as coord_polar() saved it before coords recorded `expand`
  old <- sub(',\\s*"expand": false', "", spec_to_json(p))
  expect_false(grepl('"expand"', old))
  back <- spec_from_json(old)
  expect_true(back@coord@expand)
  expect_equal(polar_ctx_of(back)$theta_dom, c(0.85, 4.15))
  # a partial arc or a hole as well
  ir <- vellumplot:::.coord_to_ir(
    (p |> coord_radial(inner_radius = 0.3, end = pi))@coord
  )
  ir$expand <- NULL
  expect_true(vellumplot:::.coord_from_ir(ir)@expand)
})

test_that("polar points render (mapped to angle/radius)", {
  d <- data.frame(a = 0:3, r = c(1, 2, 3, 4))
  p <- vplot(d) |>
    mark_point(x = a, y = r, size = 4) |>
    coord_polar(theta = "x")
  img <- render_px(p)
  # default black points -> several near-black pixels somewhere in the panel
  expect_gt(count_near(img, c(0, 0, 0)), 20)
})

test_that("a mapped fill still produces a legend column in polar", {
  df <- data.frame(cat = c("a", "b", "c"), n = c(2, 3, 4))
  p <- vplot(df) |>
    mark_bar(x = factor(1), y = n, fill = cat, position = "stack") |>
    coord_polar(theta = "y")
  l <- lay_polar(p)
  built <- vellumplot:::.build_panels(p)
  guides <- vellumplot:::.legend_guides(built$scales)
  expect_true(length(guides) > 0)
})

# coord_trans(): a nonlinear *display* remap. The scale trains normally (breaks at
# data values); coord_trans warps only where things are drawn, keeping the axis
# labels at their original data values. Distinct from scale_*(trans=).

test_that("coord_trans() renders point + line under a log-y display", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_line(x = wt, y = mpg) |>
    coord_trans(y = "log10")
  expect_no_error(svg_file_of(p))
})

test_that("a bar/area is rejected under a nonlinear coord_trans y", {
  # A zero-baseline mark has no defined baseline on a log axis; refuse it with a
  # clear message rather than aborting deep in the domain guard.
  db <- data.frame(g = c("a", "b", "c"), n = c(100, 200, 300))
  expect_error(
    svg_file_of(
      vplot(db) |> mark_bar(x = g, y = n) |> coord_trans(y = "log10")
    ),
    "zero baseline"
  )
  expect_error(
    svg_file_of(
      vplot(db) |>
        mark_area(x = seq_along(g), y = n) |>
        coord_trans(y = "log10")
    ),
    "zero baseline"
  )
  # an x-only warp leaves the y baseline linear, so bars are still allowed
  expect_no_error(
    svg_file_of(
      vplot(db) |> mark_bar(x = seq_along(g), y = n) |> coord_trans(x = "sqrt")
    )
  )
})

test_that("coord_trans() pads an axis in the transformed space, as ggplot2", {
  d <- data.frame(x = c(1234, 5000, 98765), y = 1:3)
  p <- vplot(d) |> mark_point(x = x, y = y) |> coord_trans(x = "log10")
  sc <- .build_panels(p)$scales$x
  # 5% of the log10 range each side: ggplot2 draws log10 2.997 to 5.090
  expect_equal(log10(sc$domain), c(2.996, 5.090), tolerance = 1e-3)
  expect_identical(sc$labels, c("30000", "60000", "90000", "120000"))
  expect_no_error(vellum::as_vellum_scene(p))
  # an additive expansion is in transformed units too
  q <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(expand = c(0, 2)) |>
    coord_trans(y = "log10")
  expect_equal(
    log10(.build_panels(q)$scales$y$domain),
    log10(c(10.4, 33.9)) + c(-2, 2),
    tolerance = 1e-6
  )
  # padding that the transform cannot map back stays on the data
  z <- vplot(data.frame(x = c(0, 1, 100), y = 1:3)) |>
    mark_point(x = x, y = y) |>
    coord_trans(x = "sqrt")
  expect_equal(sqrt(.build_panels(z)$scales$x$domain), c(0, 10.5))
})

test_that("coord_trans() warps the minor breaks with the axis, as ggplot2", {
  # ggplot2 4.0.3: the minor breaks sit between the majors in data space and
  # move with the transform, a date axis's `date_minor_breaks` too
  minor_of <- function(p, aes, f) {
    sc <- .warp_scale(.build_panels(p)$scales[[aes]], f)
    .minor_in_domain(sc)
  }
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_trans(y = "sqrt")
  expect_equal(minor_of(p, "y", sqrt), sqrt(c(12.5, 17.5, 22.5, 27.5, 32.5)))
  d <- data.frame(t = as.Date("2020-01-01") + c(0, 40, 100, 300), v = 1:4)
  p <- vplot(d) |>
    mark_point(x = t, y = v) |>
    scale_x_date(date_minor_breaks = "1 month") |>
    coord_trans(x = "sqrt")
  months <- as.Date(paste0("2020-", c(2, 3, 5, 6, 8, 9, 11), "-01"))
  expect_equal(minor_of(p, "x", sqrt), sqrt(as.numeric(months)))
})

test_that("coord_trans() rejects a 'reverse' transform", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_error(coord_trans(p, y = "reverse"), "reverse")
  expect_error(coord_trans(p, x = "reverse"), "reverse")
  # a scales::transform object named "reverse" is caught too
  expect_error(coord_trans(p, y = scales::transform_reverse()), "reverse")
})

test_that("coord_trans() takes any scales transform name, as its object", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_identical(
    svg_file_of(p |> coord_trans(y = "log2")),
    svg_file_of(p |> coord_trans(y = scales::transform_log2()))
  )
})

test_that("coord_trans(expand = FALSE) ends the axes on the data, as ggplot2", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  sc <- .build_panels(p |> coord_trans(y = "log10", expand = FALSE))$scales
  expect_equal(sc$y$domain, range(mtcars$mpg))
  expect_equal(sc$x$domain, range(mtcars$wt))
  # sides as coord_cartesian() names them: only the bottom loses its padding
  sc <- .build_panels(
    p |> coord_trans(y = "log10", expand = c(bottom = FALSE))
  )$scales
  expect_equal(sc$y$domain[1], min(mtcars$mpg))
  expect_gt(sc$y$domain[2], max(mtcars$mpg))
  expect_lt(sc$x$domain[1], min(mtcars$wt))
  expect_error(coord_trans(p, expand = "no"), "expand")
  expect_no_error(
    vellum::as_vellum_scene(p |> coord_trans(y = "log10", expand = FALSE))
  )
})

test_that(".warp_scale warps break/domain positions but keeps labels", {
  sc <- trained_scale(
    "x",
    "continuous",
    map = identity,
    discrete = FALSE,
    data_range = c(1, 100),
    domain = c(1, 100),
    breaks = c(1, 10, 100),
    labels = c("1", "10", "100")
  )
  w <- .warp_scale(sc, log10)
  expect_equal(w$breaks, log10(c(1, 10, 100))) # positions warped
  expect_equal(w$domain, log10(c(1, 100)))
  expect_identical(w$labels, c("1", "10", "100")) # labels unchanged (still data values)
})

test_that("nonlinear axes densify straight polylines; linear axes do not", {
  nonlin <- list(
    trans = list(x_map = identity, y_map = log10, x_lin = TRUE, y_lin = FALSE)
  )
  d <- .trans_munch(nonlin, c(1, 100), c(1, 100))
  expect_gt(length(d$x), 2L) # a straight data segment becomes a curve
  lin <- list(
    trans = list(x_map = identity, y_map = identity, x_lin = TRUE, y_lin = TRUE)
  )
  d0 <- .trans_munch(lin, c(1, 100), c(1, 100))
  expect_equal(d0$x, c(1, 100)) # identity: no spurious densification
})

test_that("an identity coord_trans is byte-for-byte the plain plot (additive)", {
  plain <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  ident <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    coord_trans(x = "identity", y = "identity")
  expect_identical(svg_file_of(ident), svg_file_of(plain))
})

test_that("coord_trans errors clearly on unsupported marks and out-of-domain data", {
  expect_error(
    svg_file_of(
      vplot(mtcars) |>
        mark_boxplot(x = factor(cyl), y = mpg) |>
        coord_trans(y = "log10")
    ),
    "does not yet support"
  )
  expect_error(
    svg_file_of(
      vplot(data.frame(x = 1:3, y = c(-1, 0, 1))) |>
        mark_point(x = x, y = y) |>
        coord_trans(y = "log10")
    ),
    "transform"
  )
  expect_error(
    vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_trans(y = "nope"),
    "Unknown"
  )
})

# coord_radial() (partial arc + donut) and scale_size_area() (area-proportional).

sm_xy <- function(p) {
  e <- vellum::vl_scene_model(vellum::as_vellum_scene(p))$elements
  e[, c("x", "y")]
}

test_that("coord_radial sets the polar coord with end + inner_radius", {
  co <- (vplot(mtcars) |>
    mark_bar(x = factor(cyl)) |>
    coord_radial(theta = "x", end = pi, inner_radius = 0.3))@coord
  expect_identical(co@kind, "polar")
  expect_equal(co@end, pi)
  expect_equal(co@rmin, 0.3)
})

test_that("coord_radial() with defaults is coord_polar() with padded axes", {
  # (a discrete axis pads further, `.radial_pad_discrete()`)
  pts <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_equal(
    sm_xy(pts |> coord_radial(theta = "x")),
    sm_xy(
      pts |>
        scale_x_continuous(expand = c(0.05, 0)) |>
        scale_y_continuous(expand = c(0.05, 0)) |>
        coord_polar(theta = "x")
    )
  )
  base <- vplot(mtcars) |> mark_bar(x = factor(cyl))
  expect_false(isTRUE(all.equal(
    sm_xy(base |> coord_radial(theta = "x")),
    sm_xy(base |> coord_polar(theta = "x"))
  )))
})

test_that("a partial arc changes the geometry", {
  base <- vplot(mtcars) |> mark_bar(x = factor(cyl))
  full <- sm_xy(base |> coord_radial(theta = "x"))
  half <- sm_xy(
    base |> coord_radial(theta = "x", start = -pi / 2, end = pi / 2)
  )
  expect_false(isTRUE(all.equal(full, half)))
})

test_that("a partial arc's panel is the box around it, as ggplot2's", {
  co <- function(start, end, r = 0.3) {
    (vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      coord_radial(start = start, end = end, inner_radius = r))@coord
  }
  box <- function(start, end) unlist(vellumplot:::.polar_bbox(co(start, end)))
  # ggplot2 4.0.3 `polar_bbox(arc, inner_radius = c(0.3, 1) * 0.4)`, from
  # its [0, 1] panel to the polar panel's native [-1, 1]
  expect_equal(box(pi / 2, pi), c(x1 = -0.1, x2 = 1, y1 = -1, y2 = 0.1))
  expect_equal(box(-pi / 2, pi / 2), c(x1 = -1, x2 = 1, y1 = -0.1, y2 = 1))
  expect_equal(
    box(0, pi / 3),
    c(x1 = -0.1, x2 = sin(pi / 3), y1 = 0.02, y2 = 1)
  )
  # an end before the start sweeps on past a full turn: 6 o'clock round to
  # 3 o'clock passes every side
  expect_equal(vellumplot:::.polar_arc(co(pi, pi / 2)), c(-pi, pi / 2))
  expect_equal(box(pi, pi / 2), c(x1 = -1, x2 = 1, y1 = -1, y2 = 1))
  # the panel takes the box's shape and native extent
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    coord_radial(start = -pi / 2, end = pi / 2)
  pn <- scene_model_of(p)$panels
  pn <- pn[pn$name == "panel-1-1", ]
  expect_equal(c(pn$xscale_lo, pn$xscale_hi), c(-1, 1))
  expect_equal(c(pn$yscale_lo, pn$yscale_hi), c(-0.1, 1))
  expect_equal(
    (pn$px1 - pn$px0) / abs(pn$py1 - pn$py0),
    2 / 1.1,
    tolerance = 0.01
  )
})

test_that("a partial arc's radius axis runs along its start spoke, as ggplot2's", {
  ax <- function(start, end, reverse = "none") {
    p <- vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      coord_radial(start = start, end = end, reverse = reverse)
    ax <- vellumplot:::.polar_r_axis(polar_ctx_of(p))
    ax$dx <- round(ax$dx, 9)
    ax$dy <- round(ax$dy, 9)
    ax$nx <- round(ax$nx, 9)
    ax$ny <- round(ax$ny, 9)
    ax
  }
  # 3 o'clock round to 6: along the spoke to the right, labels above it
  expect_equal(
    ax(pi / 2, pi),
    list(dx = 1, dy = 0, nx = 0, ny = 1, just = c("centre", "bottom"))
  )
  # 9 o'clock over the top to 3: along the spoke to the left, labels below
  expect_equal(
    ax(-pi / 2, pi / 2),
    list(dx = -1, dy = 0, nx = 0, ny = -1, just = c("centre", "top"))
  )
  # reversed, 3 o'clock back to 12: the axis runs along the 3 o'clock
  # spoke, now the arc's start, with its labels below
  expect_equal(
    ax(0, pi / 2, reverse = "theta"),
    list(dx = 1, dy = 0, nx = 0, ny = -1, just = c("centre", "top"))
  )
  # a full turn keeps its radius axis up the top-centre spoke
  full <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_radial()
  expect_false(polar_ctx_of(full)$partial)
  expect_identical(polar_ctx_of(full)$bbox, list(x = c(-1, 1), y = c(-1, 1)))
})

test_that("coord_radial(reverse =) reverses the angle and radius, as ggplot2 4", {
  d <- data.frame(g = factor(c("a", "b", "c", "d")), n = 1:4)
  base <- vplot(d) |> mark_point(x = g, y = n)
  # each level's angle, in degrees clockwise from twelve o'clock
  degrees <- function(p) {
    ctx <- polar_ctx_of(p)
    round(((pi / 2 - ctx$theta_map(1:4)) %% (2 * pi)) * 180 / pi, 1)
  }
  # ggplot2 4.0.3's angles
  expect_equal(degrees(base |> coord_radial()), c(51.4, 137.1, 222.9, 308.6))
  expect_equal(
    degrees(base |> coord_radial(reverse = "theta")),
    c(308.6, 222.9, 137.1, 51.4)
  )
  expect_equal(
    degrees(base |> coord_radial(start = pi / 4, reverse = "theta")),
    c(353.6, 267.9, 182.1, 96.4)
  )
  # a partial arc runs back from its end, over the same box
  half <- base |> coord_radial(start = -pi / 2, end = pi / 2, reverse = "theta")
  expect_equal(degrees(half), c(64.3, 21.4, 338.6, 295.7))
  expect_equal(polar_ctx_of(half)$bbox, list(x = c(-1, 1), y = c(-0.1, 1)))
  # the radius's high end at the inner radius
  ctx <- polar_ctx_of(base |> coord_radial(reverse = "r", inner_radius = 0.2))
  expect_equal(ctx$r_map(ctx$r_dom), c(ctx$rmax, ctx$rmin))
  ctx <- polar_ctx_of(base |> coord_radial(reverse = "thetar"))
  expect_equal(ctx$r_map(ctx$r_dom), c(ctx$rmax, ctx$rmin))
  expect_error(coord_radial(base, reverse = "x"), "reverse")
  # kept in a spec
  q <- base |> coord_radial(reverse = "thetar")
  expect_identical(
    spec_from_json(spec_to_json(q))@coord@reverse,
    "thetar"
  )
  expect_null(.coord_to_ir(coord_radial(base)@coord)$reverse)
})

test_that("coord_radial(direction = ) warns and reverses the angle, as ggplot2 4", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  rlang::local_options(lifecycle_verbosity = "warning")
  expect_warning(
    co <- coord_radial(base, direction = -1)@coord,
    "deprecated",
    class = "lifecycle_warning_deprecated"
  )
  expect_identical(co@reverse, "theta")
  expect_identical(co@direction, 1)
  expect_warning(
    co <- coord_radial(base, direction = -1, reverse = "r")@coord,
    "deprecated"
  )
  expect_identical(co@reverse, "thetar")
  # any given direction reverses the angle, 1 included, and a reversed
  # radius with it stays reversed; ggplot2 4 reads "thetar" as "theta"
  expect_warning(
    co <- coord_radial(base, direction = 1)@coord,
    "As in ggplot2 4.0.0"
  )
  expect_identical(co@reverse, "theta")
  expect_warning(
    co <- coord_radial(base, direction = 1, reverse = "r")@coord,
    "deprecated"
  )
  expect_identical(co@reverse, "thetar")
  expect_warning(
    co <- coord_radial(base, direction = -1, reverse = "thetar")@coord,
    "deprecated"
  )
  expect_identical(co@reverse, "theta")
})

test_that("a coord refuses a reverse outside none, theta, r and thetar", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    coord_radial(reverse = "theta")
  json <- spec_to_json(p)
  bad <- sub('"reverse": "theta"', '"reverse": "bogus"', json, fixed = TRUE)
  expect_false(identical(bad, json))
  expect_error(spec_from_json(bad), "must be one of")
  expect_error(CoordSpec(kind = "polar", reverse = "bogus"), "not \"bogus\"")
  expect_error(
    coord_radial(vplot(mtcars), reverse = "bogus"),
    "must be one of"
  )
})

test_that("inner_radius must be in [0, 1)", {
  expect_error(
    vplot(mtcars) |>
      mark_bar(x = factor(cyl)) |>
      coord_radial(inner_radius = 1),
    "inner_radius"
  )
  expect_error(
    vplot(mtcars) |>
      mark_bar(x = factor(cyl)) |>
      coord_radial(inner_radius = -0.2),
    "inner_radius"
  )
})

test_that("scale_size_area maps value to area with 0 at 0", {
  sc <- vellumplot:::.build_panels(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, size = hp) |>
      scale_size_area(max_size = 10)
  )$scales
  hi <- max(mtcars$hp)
  expect_equal(sc$size$map(0), 0)
  expect_equal(sc$size$map(hi), 10)
  # area (size^2) is proportional to the value: size(v)^2 / v is constant
  s1 <- sc$size$map(0.25 * hi)
  s2 <- sc$size$map(hi)
  expect_equal(s1^2 / (0.25 * hi), s2^2 / hi, tolerance = 1e-8)
  # and 25% of the max value is half the max radius
  expect_equal(s1, 5, tolerance = 1e-8)
})

test_that("scale_size_area defaults to max_size 6", {
  sc <- vellumplot:::.build_panels(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, size = hp) |>
      scale_size_area()
  )$scales
  expect_equal(sc$size$map(max(mtcars$hp)), 6)
})

test_that("coord_radial and scale_size_area render", {
  expect_renders(
    vplot(mtcars) |>
      mark_bar(x = factor(cyl)) |>
      coord_radial(inner_radius = 0.4)
  )
  expect_renders(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, size = hp) |>
      scale_size_area(max_size = 10)
  )
})

# coord_flip() and reversed position scales: nudges follow the data axes
# and boxes on a reversed axis are drawn.

.text_offsets <- function(p) {
  sc <- vellum::as_vellum_scene(p)
  walk <- function(node, acc) {
    if (S7::S7_inherits(node, vellum:::gtree)) {
      for (ch in node@children) {
        acc <- walk(ch, acc)
      }
    } else if (S7::S7_inherits(node, vellum:::grob_text)) {
      acc <- c(acc, list(node))
    }
    acc
  }
  g <- walk(vellum:::.materialize(sc), list())
  # the data labels are the single-character ones (axis labels are numbers)
  g <- Filter(function(t) all(t@label %in% letters), g)[[1]]
  c(x = vctrs_field(g@x, "offset")[1], y = vctrs_field(g@y, "offset")[1])
}

test_that("nudge_x / nudge_y follow the data axes under coord_flip()", {
  d <- data.frame(k = c("a", "b"), x = 1:2, y = c(3, 5))
  base <- vplot(d) |> mark_point(x = x, y = y)
  # unflipped: nudge_y moves up
  expect_equal(
    .text_offsets(base |> mark_text(x = x, y = y, label = k, nudge_y = 3)),
    c(x = 0, y = 3)
  )
  # flipped: data y runs horizontally, so nudge_y moves right ...
  expect_equal(
    .text_offsets(
      base |> mark_text(x = x, y = y, label = k, nudge_y = 3) |> coord_flip()
    ),
    c(x = 3, y = 0)
  )
  # ... and nudge_x moves up
  expect_equal(
    .text_offsets(
      base |> mark_text(x = x, y = y, label = k, nudge_x = 4) |> coord_flip()
    ),
    c(x = 0, y = 4)
  )
})

test_that("a positive nudge points toward larger values on a reversed axis", {
  d <- data.frame(k = c("a", "b"), x = 1:2, y = c(3, 5))
  p <- vplot(d) |>
    mark_text(x = x, y = y, label = k, nudge_y = 4, nudge_x = 2) |>
    scale_y_reverse()
  expect_equal(.text_offsets(p), c(x = 2, y = -4))
  # flipped and reversed: data x runs vertically and is reversed
  p <- vplot(d) |>
    mark_text(x = x, y = y, label = k, nudge_x = 2) |>
    coord_flip() |>
    scale_x_reverse()
  expect_equal(.text_offsets(p), c(x = 0, y = -2))
})

# How many boxes painted in the marker fill reach the drawn SVG. vellum's
# element table records a box's geometry even when the renderer drops it, so
# count what is painted: a box with a negative device size used to be skipped.
.MARK <- "#123456"
.n_painted <- function(p) {
  s <- paste(plot_svg(p), collapse = "")
  lengths(regmatches(
    s,
    gregexpr(paste0('fill="', .MARK, '"'), s, fixed = TRUE)
  ))
}

test_that("bars draw on a reversed axis, flipped or not", {
  d <- data.frame(x = 1:4, y = c(3, 5, 2, 4))
  dd <- data.frame(x = c("a", "b", "c", "d"), y = c(3, 5, 2, 4))
  b <- vplot(d) |> mark_bar(x = x, y = y, fill = "#123456")
  # one painted path per bar group; the unreversed chart is the reference
  ref <- .n_painted(b)
  expect_gt(ref, 0L)
  cases <- list(
    b |> scale_x_reverse(),
    b |> scale_y_reverse(),
    b |> coord_flip() |> scale_x_reverse(),
    b |> coord_flip() |> scale_y_reverse(),
    b |> xlim(5, 0),
    vplot(dd) |>
      mark_bar(x = x, y = y, fill = "#123456") |>
      coord_flip() |>
      scale_y_reverse()
  )
  for (p in cases) {
    expect_equal(.n_painted(p), ref)
  }
})

test_that("histograms, tiles and boxplots draw on a reversed axis", {
  d <- data.frame(g = rep(1:3, each = 10), v = c(1:10, 3:12, 5:14))
  pairs <- list(
    list(
      vplot(d) |> mark_histogram(x = v, bins = 5, fill = "#123456"),
      scale_x_reverse
    ),
    list(
      vplot(d) |> mark_tile(x = g, y = v, fill = "#123456"),
      scale_y_reverse
    ),
    list(
      vplot(d) |> mark_boxplot(x = factor(g), y = v, fill = "#123456"),
      scale_y_reverse
    )
  )
  for (pr in pairs) {
    n <- .n_painted(pr[[1]])
    expect_gt(n, 0L)
    expect_equal(.n_painted(pr[[2]](pr[[1]])), n)
  }
})

# --- coord limit validation --------------------------------------------------

test_that("coord constructors reject a malformed xlim/ylim early", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_error(coord_cartesian(p, xlim = c(1, 2, 3)), "length-2")
  expect_error(coord_flip(p, ylim = c(1, 2, 3)), "length-2")
  expect_error(coord_fixed(p, xlim = 5), "length-2")
  expect_error(coord_sf(p, xlim = c(1, 2, 3)), "length-2")
  # NULL and length-2 still pass.
  expect_no_error(coord_cartesian(p, xlim = c(0, 6), ylim = NULL))
})

# --- scale/coord/stat robustness --------------------------------------------

test_that("coord_polar/coord_radial reject a non-scalar direction cleanly", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_error(coord_polar(p, direction = c(1, -1)), "direction")
  expect_error(
    suppressWarnings(coord_radial(p, direction = c(1, -1))),
    "direction"
  )
  expect_no_error(coord_polar(p, direction = -1))
})

d <- data.frame(x = 1:10, y = 1:10, g = rep(c("a", "b"), 5))

# Coord scalar validation ---------------------------------------------------
test_that("coord scalars reject non-scalar / non-finite values", {
  expect_error(coord_fixed(vplot(d), ratio = c(1, 2)), "single positive finite")
  expect_error(coord_fixed(vplot(d), ratio = -1), "single positive finite")
  expect_error(coord_polar(vplot(d), start = c(0, 1)), "single finite")
  expect_error(coord_radial(vplot(d), end = c(0, 1)), "single finite")
  expect_no_error(coord_radial(vplot(d), start = pi / 2, end = pi))
})

test_that("descending coord limits reverse the axis domain", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    coord_cartesian(xlim = c(4, 2))
  dom <- build_panels(p)$scales$x$domain
  expect_gt(dom[1], dom[2])
})

# --- a degenerate (single-value) position domain does not collapse ----------

panel_px_w <- function(p) {
  m <- vellum::vl_scene_model(vellum::as_vellum_scene(p))
  pan <- m$panels[m$panels$name == "panel-1-1", ]
  pan$px1 - pan$px0
}

test_that("a single distinct x/y under coord_fixed keeps a finite panel", {
  px <- panel_px_w(
    vplot(data.frame(x = c(1, 1, 1), y = c(1, 2, 3))) |>
      mark_point(x = x, y = y) |>
      coord_fixed()
  )
  expect_true(is.finite(px) && px > 0)

  py <- panel_px_w(
    vplot(data.frame(x = c(1, 2, 3), y = c(5, 5, 5))) |>
      mark_point(x = x, y = y) |>
      coord_fixed()
  )
  expect_true(is.finite(py) && py > 0)
})
