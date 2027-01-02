# vsparkline(): compact, axis-free word-sized charts.

test_that("vsparkline() returns a chrome-free single-layer PlotSpec", {
  p <- vsparkline(1:10)
  expect_s3_class(p, "vellumplot::PlotSpec")
  expect_length(p@layers, 1L)
  expect_identical(p@layers[[1]]@mark, "sparkline")
  expect_identical(p@coord@kind, "cartesian")
  # sized in inches from the mm default (20 x 6 mm)
  expect_equal(p@width, 20 / 25.4)
  expect_equal(p@height, 6 / 25.4)
})

test_that("the sparkline type and options ride on stat_params", {
  sp <- vsparkline(1:5, type = "winloss", win_color = "navy")@layers[[
    1
  ]]@stat_params
  expect_identical(sp$type, "winloss")
  expect_identical(sp$win_color, "navy")
})

test_that("vsparkline() validates its inputs", {
  expect_error(vsparkline(1), "length >= 2")
  expect_error(vsparkline(c(NA, NA)), "length >= 2")
  expect_error(vsparkline(1:5, type = "nope"), "must be one of")
  expect_error(vsparkline(1:5, units = "furlong"), "units")
})

test_that(".spark_inches converts units", {
  expect_equal(vellumplot:::.spark_inches(25.4, "mm"), 1)
  expect_equal(vellumplot:::.spark_inches(2.54, "cm"), 1)
  expect_equal(vellumplot:::.spark_inches(72, "pt"), 1)
  expect_equal(vellumplot:::.spark_inches(3, "in"), 3)
})

test_that("all sparkline shapes and point modes render", {
  set.seed(1)
  plots <- list(
    vsparkline(cumsum(rnorm(20))),
    vsparkline(cumsum(rnorm(20)), points = "last"),
    vsparkline(cumsum(rnorm(20)), points = "none"),
    vsparkline(rpois(15, 5), type = "bar", color = "steelblue"),
    vsparkline(sample(c(-1, 1), 20, replace = TRUE), type = "winloss")
  )
  for (p in plots) {
    expect_no_error(vellum::as_vellum_scene(p))
    expect_renders(p)
  }
})

test_that("a sparkline panel is drawn unclipped (boundary dots survive)", {
  # the max/min dots sit on the domain edge; with clipping they'd be sliced. Render
  # a case whose max is a lone peak and assert the firebrick dot is fully present
  # near the top of the box (a clipped dot would lose its top half / pixels).
  skip_if_not_installed("png")
  p <- vsparkline(
    c(1, 1, 1, 9, 1, 1),
    point_size = 3,
    point_color = "red",
    width = 40,
    height = 20
  )
  f <- local_tempfile(fileext = ".png")
  render_plot(p, f, dpi = 150)
  img <- png::readPNG(f)
  # red channel high, green/blue low = the firebrick dot
  red <- img[,, 1] > 0.6 & img[,, 2] < 0.3 & img[,, 3] < 0.3
  expect_gt(sum(red), 20L) # a solid dot's worth of red pixels present
  # and some of it is in the top 15% of rows (the peak dot, undipped)
  top <- red[seq_len(ceiling(0.15 * nrow(red))), ]
  expect_gt(sum(top), 0L)
})

test_that("an endpoint dot is not cropped at the box's horizontal edge", {
  # the max is the LAST value, so its dot sits on the right edge of the box.
  # a horizontal plot margin reserves the dot radius so the dot stays whole.
  skip_if_not_installed("png")
  p <- vsparkline(
    c(1, 1, 1, 1, 1, 9),
    point_size = 3,
    point_color = "red",
    width = 40,
    height = 20
  )
  f <- local_tempfile(fileext = ".png")
  render_plot(p, f, dpi = 150)
  img <- png::readPNG(f)
  red <- img[,, 1] > 0.6 & img[,, 2] < 0.3 & img[,, 3] < 0.3
  # the rightmost red pixels should be inside the box, not slammed against the
  # last column (a cropped dot would spill to / be sliced at the final columns).
  cols_with_red <- which(colSums(red) > 0)
  expect_gt(length(cols_with_red), 0L)
  expect_lt(max(cols_with_red), ncol(red)) # not touching the very last column
})

test_that("point_size is a diameter: a bigger value draws a bigger dot", {
  skip_if_not_installed("png")
  count_red <- function(ps) {
    p <- vsparkline(
      c(1, 1, 9, 1, 1),
      point_size = ps,
      point_color = "red",
      width = 40,
      height = 20
    )
    f <- local_tempfile(fileext = ".png")
    render_plot(p, f, dpi = 150)
    img <- png::readPNG(f)
    sum(img[,, 1] > 0.6 & img[,, 2] < 0.3 & img[,, 3] < 0.3)
  }
  # area scales with diameter^2; 4mm dot has ~4x the pixels of a 2mm dot.
  expect_gt(count_red(4), count_red(2) * 2)
})

test_that("a complete theme keeps the sparkline's end-dot margin", {
  sp <- vsparkline(c(3, 1, 4, 1, 5, 9, 2, 6))
  margin <- function(p) {
    plot_theme(p)[["plot.margin"]]
  }
  own <- margin(sp)
  expect_gt(own[2], 0)
  # theme_bw()'s 5.5 pt (1.9 mm) margin would squeeze the 6 mm box and clip
  # the dots
  expect_identical(margin(theme_bw(sp)), own)
  expect_identical(margin(theme_minimal(sp)), own)
  # the axes stay blank too
  expect_true(vellumplot:::.is_blank(
    vellumplot:::.theme_of(theme_bw(sp))$axis.text.x
  ))
  # a margin set with theme() wins
  expect_identical(
    margin(theme(theme_bw(sp), plot.margin = c(1, 2, 3, 4))),
    c(1, 2, 3, 4)
  )
  expect_equal(rep_len(margin(theme(sp, plot.margin = 0)), 4L), rep(0, 4))
})

# --- mark-emitter robustness ------------------------------------------------

test_that("a bar sparkline with an NA in the series still draws its bars", {
  # Only the NA bar drops: max(rawy) without na.rm would make `top` NA, every
  # bar height NA, and the sparkline blank.
  spk <- vsparkline(c(3, 1, NA, 5, 2), type = "bar")
  expect_renders(spk)
  px <- render_px(spk)
  # bars are drawn in grey30 -> some clearly non-white pixels exist.
  expect_gt(mean(px[,, 1] < 0.6), 0)
})

test_that("a sparkline's alt text describes its values, not its data columns", {
  p <- vsparkline(cumsum(c(1, 3, -2, 4, 5)))
  expect_identical(
    plot_alt(p),
    "Sparkline of 5 values from 1 to 11, last 11."
  )
  expect_identical(p@labels$x, "index")
  expect_identical(p@labels$y, "value")
  svg <- plot_svg(p)
  expect_match(svg, "Sparkline of 5 values", fixed = TRUE)
  expect_no_match(svg, ".v (vertical axis)", fixed = TRUE)
  expect_no_match(plot_alt(vsparkline(1:3, type = "bar")), "\\.[iv]\\b")
})

test_that("a sparkline's alt text skips missing values and can be replaced", {
  expect_identical(
    plot_alt(vsparkline(c(NA, 2.5, 7, NA, 3))),
    "Sparkline of 3 values from 2.5 to 7, last 3."
  )
  p <- labs(vsparkline(1:4), alt = "Sales rise every quarter.")
  expect_identical(plot_alt(p), "Sales rise every quarter.")
})
