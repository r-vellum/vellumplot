# A cross-bar's `width` is in data units, as an error bar's caps
# and a bar's width are, and as in ggplot2's geom_crossbar(),
# defaulting to 90% of the band, so cross-bars line up with bars and error
# bars, dodged or not, on a discrete or a continuous x.

# The boxes (centre x, width; native units) of a plot's cross-bars.
cb_boxes <- function(p) {
  s <- vellum::vl_as_scene_spec(vellum::as_vellum_scene(p))
  val <- function(x) if (is.list(x)) x$v else x
  out <- list()
  walk <- function(node) {
    id <- val(node$id)
    if (
      identical(node$class, "grob_rect") &&
        is.character(id) &&
        grepl("crossbar", id)
    ) {
      out[[length(out) + 1L]] <<- data.frame(
        x = val(node$x$value),
        w = val(node$width$value)
      )
    }
    for (ch in node) {
      if (is.list(ch)) walk(ch)
    }
  }
  walk(s$root)
  do.call(rbind, out)
}

cb <- data.frame(x = c(10, 20, 30), y = c(2, 4, 3))
cb$lo <- cb$y - 1
cb$hi <- cb$y + 1

test_that("crossbar width is in data units on a continuous x", {
  b <- cb_boxes(
    vplot(cb) |> mark_crossbar(x = x, y = y, ymin = lo, ymax = hi, width = 4)
  )
  expect_equal(b$w, rep(4, 3))
  expect_equal(b$x, c(10, 20, 30))
  # the default is 90% of the resolution, a default bar's width
  b <- cb_boxes(vplot(cb) |> mark_crossbar(x = x, y = y, ymin = lo, ymax = hi))
  expect_equal(b$w, rep(9, 3))
})

test_that("crossbar width defaults to 90% of a discrete band", {
  d <- data.frame(g = c("a", "b"), y = 1:2, lo = 0:1, hi = 2:3)
  b <- cb_boxes(vplot(d) |> mark_crossbar(x = g, y = y, ymin = lo, ymax = hi))
  expect_equal(b$w, rep(0.9, 2))
  b <- cb_boxes(
    vplot(d) |> mark_crossbar(x = g, y = y, ymin = lo, ymax = hi, width = 0.5)
  )
  expect_equal(b$w, rep(0.5, 2))
})

test_that("the boxes train the continuous axis, as bars do", {
  p <- vplot(cb) |>
    mark_crossbar(x = x, y = y, ymin = lo, ymax = hi, width = 8)
  dom <- vellumplot:::.build_panels(p)$scales$x$domain
  expect_lte(dom[1], 6)
  expect_gte(dom[2], 34)
})

test_that("dodged cross-bars line up with dodged bars", {
  d <- data.frame(
    x = rep(c(1, 2, 4), 2),
    y = c(3, 5, 2, 4, 1, 3),
    g = rep(c("a", "b"), each = 3)
  )
  d$lo <- d$y - 0.5
  d$hi <- d$y + 0.5
  d$f <- factor(d$x)
  for (xx in c("x", "f")) {
    p <- vplot(d) |>
      mark_crossbar(
        x = .data[[xx]],
        y = y,
        ymin = lo,
        ymax = hi,
        group = g,
        position = "dodge"
      )
    b <- cb_boxes(p)
    b <- b[order(b$x), ]
    expect_equal(b$w, rep(0.45, 6), info = xx)
    pos <- if (xx == "x") c(1, 2, 4) else 1:3
    expect_equal(b$x, sort(c(pos - 0.225, pos + 0.225)), info = xx)
  }
})

test_that("the middle line is 2.5 times the box outline, as in ggplot2", {
  s <- vellum::vl_as_scene_spec(vellum::as_vellum_scene(
    vplot(cb) |> mark_crossbar(x = x, y = y, ymin = lo, ymax = hi)
  ))
  val <- function(x) if (is.list(x)) x$v else x
  lwd <- list()
  walk <- function(node) {
    id <- val(node$id)
    if (is.character(id) && grepl("crossbar", id) && !is.null(node$gp)) {
      lwd[[node$class]] <<- c(lwd[[node$class]], val(node$gp$lwd))
    }
    for (ch in node) {
      if (is.list(ch)) walk(ch)
    }
  }
  walk(s$root)
  expect_equal(unique(lwd$grob_segments), 2.5 * unique(lwd$grob_rect))
})

# An error bar's `width` is in data units, as `mark_bar(width =)` is and as
# in ggplot2's geom_errorbar(), defaulting to 90% of the
# band, so bars and their error bars line up, dodged or not, on a discrete or
# a continuous x.

# The cap segments (x0, x1, native units) of a plot's error bars.
eb_caps <- function(p) {
  s <- vellum::vl_as_scene_spec(vellum::as_vellum_scene(p))
  val <- function(x) if (is.list(x)) x$v else x
  out <- list()
  walk <- function(node) {
    id <- val(node$id)
    if (
      identical(node$class, "grob_segments") &&
        is.character(id) &&
        grepl("errorbar", id)
    ) {
      x0 <- val(node$x0$value)
      x1 <- val(node$x1$value)
      cap <- x0 != x1
      out[[length(out) + 1L]] <<- data.frame(x0 = x0[cap], x1 = x1[cap])
    }
    for (ch in node) {
      if (is.list(ch)) walk(ch)
    }
  }
  walk(s$root)
  out <- do.call(rbind, out)
  out[!duplicated(out), ]
}

eb <- data.frame(x = c(10, 20, 30), y = c(2, 4, 3))
eb$lo <- eb$y - 1
eb$hi <- eb$y + 1

test_that("errorbar width is in data units on a continuous x", {
  caps <- eb_caps(
    vplot(eb) |> mark_errorbar(x = x, ymin = lo, ymax = hi, width = 4)
  )
  expect_equal(caps$x1 - caps$x0, rep(4, 3))
  expect_equal((caps$x0 + caps$x1) / 2, c(10, 20, 30))
  # the default is 90% of the resolution, a default bar's width
  caps <- eb_caps(vplot(eb) |> mark_errorbar(x = x, ymin = lo, ymax = hi))
  expect_equal(caps$x1 - caps$x0, rep(9, 3))
})

test_that("the caps train the continuous axis, as bars do", {
  p <- vplot(eb) |> mark_errorbar(x = x, ymin = lo, ymax = hi, width = 8)
  dom <- vellumplot:::.build_panels(p)$scales$x$domain
  expect_lte(dom[1], 6)
  expect_gte(dom[2], 34)
})

test_that("dodged error bars line up with dodged bars", {
  d <- data.frame(
    x = rep(c(1, 2, 4), 2),
    y = c(3, 5, 2, 4, 1, 3),
    g = rep(c("a", "b"), each = 3)
  )
  d$lo <- d$y - 0.5
  d$hi <- d$y + 0.5
  d$f <- factor(d$x)
  for (xx in c("x", "f")) {
    p <- vplot(d) |>
      mark_bar(x = .data[[xx]], y = y, fill = g, position = "dodge") |>
      mark_errorbar(
        x = .data[[xx]],
        ymin = lo,
        ymax = hi,
        group = g,
        position = "dodge"
      )
    caps <- eb_caps(p)
    caps <- caps[order(caps$x0), ]
    # bars: 0.9 wide per x, two per x, so each is 0.45 wide; the caps span them
    expect_equal(caps$x1 - caps$x0, rep(0.45, 6), info = xx)
    pos <- if (xx == "x") c(1, 2, 4) else 1:3
    expect_equal(
      (caps$x0 + caps$x1) / 2,
      sort(c(pos - 0.225, pos + 0.225)),
      info = xx
    )
  }
  # a narrower cap keeps its slot's centre and shares its width
  p <- vplot(d) |>
    mark_bar(x = f, y = y, fill = g, position = "dodge") |>
    mark_errorbar(
      x = f,
      ymin = lo,
      ymax = hi,
      group = g,
      position = "dodge",
      width = 0.3
    )
  caps <- eb_caps(p)
  expect_equal(caps$x1 - caps$x0, rep(0.15, 6))
})

test_that("bar and error-bar geometry agree at the defaults", {
  L <- list(
    values = list(g = c("a", "b", "a", "b")),
    params = list(),
    stat_params = list(),
    position = "dodge",
    n = 4L,
    mark = "errorbar"
  )
  xp <- c(1, 1, 2, 2)
  local_mocked_bindings(.group_key = function(L) L$values$g)
  b <- vellumplot:::.bar_geometry(L, xp, 1, 4L)
  e <- vellumplot:::.errorbar_geometry(L, xp, 1, 4L)
  expect_equal(e, b)
})

# The stat-based marks mark_density_2d() / mark_density_2d_filled(),
# mark_quantile(), and horizontal error bars (orientation on mark_errorbar()).

test_that("error bars with xmin/xmax are horizontal (geom_errorbarh)", {
  est <- data.frame(
    term = c("a", "b", "c"),
    est = c(0, 0.8, 1.7),
    lo = c(-1, 0.2, 1),
    hi = c(1, 1.5, 2.4)
  )
  p <- vplot(est) |> mark_errorbar(y = term, xmin = lo, xmax = hi)
  L <- vellumplot:::.resolve_layers(p)[[1]]
  expect_identical(vellumplot:::.range_orient(L), "y")
  el <- vellum::vl_scene_model(vellum::as_vellum_scene(p))$elements
  bars <- el[grepl("errorbar", el$id) & el$mark == "segment", ]
  # 3 horizontal bars + 6 vertical caps
  expect_identical(sum(bars$h < 1e-6 & bars$w > 0), 3L)
  expect_identical(sum(bars$w < 1e-6 & bars$h > 0), 6L)
  # vertical stays the default; orientation forces either
  v <- vplot(est) |> mark_errorbar(x = term, ymin = lo, ymax = hi)
  expect_identical(
    vellumplot:::.range_orient(vellumplot:::.resolve_layers(v)[[1]]),
    "x"
  )
  expect_error(mark_errorbar(vplot(est), orientation = "z"), "orientation")
  for (q in list(
    vplot(est) |> mark_linerange(y = term, xmin = lo, xmax = hi),
    vplot(est) |> mark_pointrange(y = term, x = est, xmin = lo, xmax = hi)
  )) {
    expect_identical(
      vellumplot:::.range_orient(vellumplot:::.resolve_layers(q)[[1]]),
      "y"
    )
    expect_no_error(vellum::as_vellum_scene(q))
  }
})

# Mapped error bar cap widths.

test_that("mark_errorbar honours a mapped cap width without misplacing caps", {
  d <- data.frame(
    x = c("a", "b"),
    lo = c(1, 2),
    hi = c(3, 4),
    w = c(0.2, 0.8)
  )
  p <- vplot(d) |> mark_errorbar(x = x, ymin = lo, ymax = hi, width = w)
  expect_renders(p)
})

test_that("error bars, ranges and cross-bars draw a mapped linewidth per element", {
  d <- data.frame(x = 1:3, y = c(2, 4, 3), w = c(1, 2, 3))
  mapped <- scales::rescale(d$w, to = c(0.5, 4))
  eb <- vplot(d) |>
    mark_errorbar(x = x, ymin = y - 1, ymax = y + 1, linewidth = w)
  # each bar's stem and caps
  expect_equal(unique(mark_widths(eb)), mapped, tolerance = 1e-6)
  lr <- vplot(d) |>
    mark_linerange(x = x, ymin = y - 1, ymax = y + 1, linewidth = w)
  expect_equal(mark_widths(lr), mapped, tolerance = 1e-6)
  # a cross-bar's middle line is 2.5 times its box's outline
  cb <- vplot(d) |>
    mark_crossbar(x = x, y = y, ymin = y - 1, ymax = y + 1, linewidth = w)
  expect_equal(
    mark_widths(cb),
    as.vector(rbind(mapped, 2.5 * mapped)),
    tolerance = 1e-6
  )
  # and a constant one sets both
  cc <- vplot(d) |>
    mark_crossbar(x = x, y = y, ymin = y - 1, ymax = y + 1, linewidth = 2)
  expect_equal(unique(mark_widths(cc)), c(2, 5))
})
