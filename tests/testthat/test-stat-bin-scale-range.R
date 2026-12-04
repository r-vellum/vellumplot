# The bin stats lay their breaks over the trained range of the panel's
# position scale, as ggplot2 does from `scale$dimension()` (VP-303, VP-321):
# shared across fixed facets, widened by other layers, set by the scale's
# limits (out-of-limits rows censored), in the axis transform's space. The
# expected values are ggplot2 4.0.3's `layer_data()`, compared live where
# ggplot2 is installed.

sr_built <- function(p) suppressWarnings(.build_panels(p))

# Every panel's rows of layer `layer` of a vellumplot spec, with `PANEL`.
sr_vp <- function(p, layer = 1L) {
  bp <- sr_built(p)
  do.call(
    rbind,
    lapply(seq_along(bp$panels), function(i) {
      v <- bp$panels[[i]]$resolved[[layer]]$values
      n <- max(lengths(v))
      v <- lapply(v[lengths(v) == n], function(z) {
        if (is.factor(z)) as.character(z) else z
      })
      d <- as.data.frame(v)
      d$PANEL <- i
      d
    })
  )
}

sr_gg <- function(p, layer = 1L) {
  suppressWarnings(suppressMessages(ggplot2::layer_data(p, layer)))
}

# One row per bin: panel, centre, count, edges along `axis`, sorted. A
# vellumplot histogram's count is its bar height (`ymax - ymin`; along x
# when horizontal), a frequency polygon's its `y`.
sr_bins <- function(panel, centre, count, lo, hi, group = 0) {
  out <- data.frame(
    panel = as.integer(panel),
    group = as.character(group),
    centre = centre,
    count = as.numeric(count),
    lo = pmin(lo, hi),
    hi = pmax(lo, hi)
  )
  out <- out[order(out$panel, out$group, out$centre), , drop = FALSE]
  rownames(out) <- NULL
  out
}
sr_vp_bins <- function(v, axis = "x", group = 0) {
  if (axis == "x") {
    sr_bins(v$PANEL, v$x, v$ymax - v$ymin, v$xmin, v$xmax, group)
  } else {
    sr_bins(v$PANEL, v$y, v$xmax - v$xmin, v$ymin, v$ymax, group)
  }
}
sr_gg_bins <- function(g, axis = "x", tf = identity, group = 0) {
  if (axis == "x") {
    sr_bins(g$PANEL, tf(g$x), g$count, tf(g$xmin), tf(g$xmax), group)
  } else {
    sr_bins(g$PANEL, tf(g$y), g$count, tf(g$ymin), tf(g$ymax), group)
  }
}
# ggplot2 censors the edges (and on a reversed axis the centre) of a bar
# hanging past the limits to NA when it maps the stat output; those compare
# as the vellumplot ones.
sr_expect_bins <- function(vb, gb) {
  expect_equal(nrow(vb), nrow(gb))
  for (nm in c("centre", "lo", "hi")) {
    na <- is.na(gb[[nm]])
    gb[[nm]][na] <- vb[[nm]][na]
  }
  expect_equal(vb, gb, tolerance = 1e-6)
}

sr_data <- function() {
  set.seed(1)
  data.frame(
    v = c(stats::rnorm(60, 10, 2), stats::rnorm(60, 20, 5)),
    a = rep(c("a", "b"), each = 60),
    b = rep(c("u", "w", "z"), 40),
    g = rep(c("g1", "g2"), 60),
    w = stats::runif(120)
  )
}

test_that("histogram bins are shared across fixed facets (VP-303)", {
  d <- data.frame(x = c(1, 2, 2, 3, 3, 3, 5, 6), f = rep(c("p", "q"), each = 4))
  v <- sr_vp(vplot(d) |> mark_histogram(x = x, bins = 3) |> facet_wrap(~f))
  # ggplot2: 3, 1, 0 and 0, 2, 2 at x = 1, 3.5, 6 in both panels
  expect_equal(v$x, rep(c(1, 3.5, 6), 2))
  expect_equal(v$y, c(3, 1, 0, 0, 2, 2))
  # a free x keeps each panel's own range: 1, 2, 1 and 2, 1, 1
  f <- sr_vp(
    vplot(d) |>
      mark_histogram(x = x, bins = 3) |>
      facet_wrap(~f, scales = "free_x")
  )
  expect_equal(f$y, c(1, 2, 1, 2, 1, 1))
  expect_equal(f$x[1:3], c(1, 2, 3))
  # a free y leaves x fixed
  fy <- sr_vp(
    vplot(d) |>
      mark_histogram(x = x, bins = 3) |>
      facet_wrap(~f, scales = "free_y")
  )
  expect_equal(fy$y, v$y)
})

test_that("facet and layer ranges match ggplot2 (VP-303)", {
  skip_if_not_installed("ggplot2")
  m <- sr_data()
  gg <- ggplot2::ggplot(m, ggplot2::aes(v))
  vp <- vplot(m)
  cases <- list(
    list(
      gg + ggplot2::geom_histogram(bins = 6) + ggplot2::facet_grid(b ~ a),
      vp |> mark_histogram(x = v, bins = 6) |> facet_grid(b ~ a)
    ),
    list(
      gg +
        ggplot2::geom_histogram(bins = 6) +
        ggplot2::facet_grid(b ~ a, scales = "free_x"),
      vp |>
        mark_histogram(x = v, bins = 6) |>
        facet_grid(b ~ a, scales = "free_x")
    ),
    # a second layer widens the scale, so the bins
    list(
      gg +
        ggplot2::geom_histogram(bins = 10) +
        ggplot2::geom_point(
          ggplot2::aes(v, 0),
          data = data.frame(v = c(-5, 45))
        ),
      vp |>
        mark_histogram(x = v, bins = 10) |>
        mark_point(x = v, y = 0, data = data.frame(v = c(-5, 45)))
    ),
    # so does a rule's intercept
    list(
      gg +
        ggplot2::geom_histogram(bins = 10) +
        ggplot2::geom_vline(xintercept = 50),
      vp |> mark_histogram(x = v, bins = 10) |> mark_rule(xintercept = 50)
    ),
    list(
      gg + ggplot2::geom_histogram(binwidth = 2) + ggplot2::facet_wrap(~a),
      vp |> mark_histogram(x = v, binwidth = 2) |> facet_wrap(~a)
    ),
    list(
      ggplot2::ggplot(m, ggplot2::aes(v, weight = w)) +
        ggplot2::geom_histogram(bins = 7) +
        ggplot2::facet_wrap(~a),
      vp |> mark_histogram(x = v, weight = w, bins = 7) |> facet_wrap(~a)
    )
  )
  for (cs in cases) {
    sr_expect_bins(sr_vp_bins(sr_vp(cs[[2]])), sr_gg_bins(sr_gg(cs[[1]])))
  }
})

test_that("groups, stacks and frequency polygons share the range (VP-303)", {
  skip_if_not_installed("ggplot2")
  m <- sr_data()
  g <- sr_gg(
    ggplot2::ggplot(m, ggplot2::aes(v, fill = g)) +
      ggplot2::geom_histogram(bins = 7) +
      ggplot2::facet_wrap(~a)
  )
  v <- sr_vp(
    vplot(m) |> mark_histogram(x = v, fill = g, bins = 7) |> facet_wrap(~a)
  )
  grp <- c("g1", "g2")
  sr_expect_bins(
    sr_vp_bins(v, group = v$fill),
    sr_gg_bins(g, group = grp[g$group])
  )
  g <- sr_gg(
    ggplot2::ggplot(m, ggplot2::aes(v, colour = g)) +
      ggplot2::geom_freqpoly(bins = 7) +
      ggplot2::facet_wrap(~a)
  )
  v <- sr_vp(
    vplot(m) |> mark_freqpoly(x = v, color = g, bins = 7) |> facet_wrap(~a)
  )
  expect_equal(
    sr_bins(v$PANEL, v$x, v$y, v$x, v$x, v$color),
    sr_bins(g$PANEL, g$x, g$count, g$x, g$x, grp[g$group]),
    tolerance = 1e-6
  )
})

test_that("a horizontal histogram bins over the y scale (VP-303)", {
  skip_if_not_installed("ggplot2")
  m <- sr_data()
  gg <- ggplot2::ggplot(m, ggplot2::aes(y = v)) +
    ggplot2::geom_histogram(bins = 7)
  vp <- vplot(m) |> mark_histogram(y = v, bins = 7)
  sr_expect_bins(
    sr_vp_bins(sr_vp(vp |> facet_wrap(~a)), "y"),
    sr_gg_bins(sr_gg(gg + ggplot2::facet_wrap(~a)), "y")
  )
  sr_expect_bins(
    sr_vp_bins(sr_vp(vp |> scale_y_continuous(limits = c(5, 30))), "y"),
    sr_gg_bins(sr_gg(gg + ggplot2::scale_y_continuous(limits = c(5, 30))), "y")
  )
})

test_that("scale limits set the bins and censor the rows outside (VP-321)", {
  skip_if_not_installed("ggplot2")
  m <- sr_data()
  gg <- ggplot2::ggplot(m, ggplot2::aes(v))
  for (lim in list(c(0, 40), c(12, 25), c(12, NA))) {
    sr_expect_bins(
      sr_vp_bins(sr_vp(
        vplot(m) |>
          mark_histogram(x = v, bins = 10) |>
          scale_x_continuous(limits = lim)
      )),
      sr_gg_bins(sr_gg(
        gg +
          ggplot2::geom_histogram(bins = 10) +
          ggplot2::scale_x_continuous(limits = lim)
      ))
    )
  }
  # ggplot2 censors the 65 rows outside c(12, 25) before its stat
  p <- vplot(m) |>
    mark_histogram(x = v, bins = 10) |>
    scale_x_continuous(limits = c(12, 25))
  expect_warning(
    .build_panels(p),
    "Removed 65 rows containing missing values or values outside the scale range"
  )
  rep <- spec_diagnose(p)$report
  expect_equal(rep$limits[1], 65L)
  expect_equal(rep$oob[1], 0L)
  # squish bins them at the limits; keep keeps them (some fall outside the
  # bins), as ggplot2's oob_squish / oob_keep
  for (oob in c("squish", "keep")) {
    v <- sr_vp(
      vplot(m) |>
        mark_histogram(x = v, bins = 10) |>
        scale_x_continuous(limits = c(12, 25), oob = oob)
    )
    g <- sr_gg(
      gg +
        ggplot2::geom_histogram(bins = 10) +
        ggplot2::scale_x_continuous(
          limits = c(12, 25),
          oob = if (oob == "squish") scales::oob_squish else scales::oob_keep
        )
    )
    expect_equal(v$x, g$x, tolerance = 1e-6)
    expect_equal(v$y, g$count)
  }
  # a frequency polygon (a line) keeping them says how many fell outside
  expect_warning(
    .build_panels(
      vplot(m) |>
        mark_freqpoly(x = v, bins = 10) |>
        scale_x_continuous(limits = c(12, 25), oob = "keep")
    ),
    "outside the bin breaks"
  )
})

test_that("the range follows the axis transform (VP-303, VP-321)", {
  skip_if_not_installed("ggplot2")
  m <- sr_data()
  inv <- list(
    log10 = function(z) 10^z,
    sqrt = function(z) z^2,
    reverse = function(z) -z
  )
  for (tr in names(inv)) {
    v <- sr_vp(
      vplot(m) |>
        mark_histogram(x = v, bins = 6) |>
        facet_wrap(~a) |>
        scale_x_continuous(trans = tr)
    )
    g <- sr_gg(
      ggplot2::ggplot(m, ggplot2::aes(v)) +
        ggplot2::geom_histogram(bins = 6) +
        ggplot2::facet_wrap(~a) +
        ggplot2::scale_x_continuous(transform = tr)
    )
    sr_expect_bins(sr_vp_bins(v), sr_gg_bins(g, tf = inv[[tr]]))
    v <- sr_vp(
      vplot(m) |>
        mark_histogram(x = v, bins = 6) |>
        scale_x_continuous(limits = c(8, 30), trans = tr)
    )
    g <- sr_gg(
      ggplot2::ggplot(m, ggplot2::aes(v)) +
        ggplot2::geom_histogram(bins = 6) +
        ggplot2::scale_x_continuous(limits = c(8, 30), transform = tr)
    )
    sr_expect_bins(sr_vp_bins(v), sr_gg_bins(g, tf = inv[[tr]]))
  }
})

test_that("bin2d breaks come from the trained scales (VP-321)", {
  skip_if_not_installed("ggplot2")
  set.seed(2)
  dd <- data.frame(
    x = c(stats::rnorm(40), stats::rnorm(40, 3, 2)),
    y = c(stats::rnorm(40), stats::rnorm(40, 2)),
    f = rep(c("p", "q"), each = 40),
    w = 1:80
  )
  cells <- function(panel, xmin, xmax, ymin, ymax, count) {
    out <- data.frame(
      panel = as.integer(panel),
      xmin = xmin,
      xmax = xmax,
      ymin = ymin,
      ymax = ymax,
      count = as.numeric(count)
    )
    out <- out[do.call(order, unname(as.list(out))), , drop = FALSE]
    rownames(out) <- NULL
    out
  }
  vc <- function(v) cells(v$PANEL, v$xmin, v$xmax, v$ymin, v$ymax, v$fill)
  gc <- function(g) cells(g$PANEL, g$xmin, g$xmax, g$ymin, g$ymax, g$count)
  gg <- ggplot2::ggplot(dd, ggplot2::aes(x, y))
  vp <- vplot(dd)
  pts <- data.frame(x = c(-8, 12), y = c(-6, 9))
  cases <- list(
    list(
      gg + ggplot2::geom_bin_2d(bins = 8) + ggplot2::facet_wrap(~f),
      vp |> mark_bin2d(x = x, y = y, bins = 8) |> facet_wrap(~f)
    ),
    list(
      gg +
        ggplot2::geom_bin_2d(bins = 8) +
        ggplot2::facet_wrap(~f, scales = "free"),
      vp |>
        mark_bin2d(x = x, y = y, bins = 8) |>
        facet_wrap(~f, scales = "free")
    ),
    list(
      gg + ggplot2::geom_bin_2d(bins = 8) + ggplot2::geom_point(data = pts),
      vp |>
        mark_bin2d(x = x, y = y, bins = 8) |>
        mark_point(x = x, y = y, data = pts)
    ),
    list(
      ggplot2::ggplot(dd, ggplot2::aes(x, y, weight = w)) +
        ggplot2::geom_bin_2d(bins = 6) +
        ggplot2::facet_wrap(~f),
      vp |> mark_bin2d(x = x, y = y, weight = w, bins = 6) |> facet_wrap(~f)
    )
  )
  for (cs in cases) {
    expect_equal(vc(sr_vp(cs[[2]])), gc(sr_gg(cs[[1]])), tolerance = 1e-6)
  }
  # x limits: the cells over the limits, the rows outside censored (and the
  # rows of every x still train y, as ggplot2 trains before it censors)
  p <- vp |>
    mark_bin2d(x = x, y = y, bins = 8) |>
    scale_x_continuous(limits = c(-1, 4))
  v <- vc(sr_vp(p))
  g <- gc(sr_gg(
    gg +
      ggplot2::geom_bin_2d(bins = 8) +
      ggplot2::scale_x_continuous(limits = c(-1, 4))
  ))
  expect_equal(sum(v$count), sum(g$count))
  inside <- v$xmin >= -1 & v$xmax <= 4
  expect_equal(
    v[inside, ],
    g[stats::complete.cases(g), ],
    ignore_attr = TRUE,
    tolerance = 1e-6
  )
  n_out <- sum(dd$x < -1 | dd$x > 4)
  expect_warning(
    .build_panels(p),
    paste(
      "Removed",
      n_out,
      "rows containing missing values or values outside the scale range"
    )
  )
})

test_that("bins with a boundary on the range follow bin_breaks_bins() (VP-319)", {
  r <- data.frame(x = c(0, 1, 2, 3, 4, 5, 6, 10))
  bins_of <- function(...) {
    .resolve_layers(vplot(r) |> mark_histogram(x = x, ...))[[1]]$values
  }
  # ggplot2: an end of the range on the boundary grid makes the width
  # range / bins, so five bins 2 wide
  b <- bins_of(bins = 5, boundary = 0)
  expect_equal(b$xmin, c(0, 2, 4, 6, 8))
  expect_equal(b$y, c(3, 2, 2, 0, 1))
  b <- bins_of(bins = 5, boundary = 2.5)
  expect_equal(b$xmin, c(-1.5, 0.5, 2.5, 4.5, 6.5, 8.5))
  expect_equal(b$y, c(1, 2, 2, 2, 0, 1))
  # off the grid, the width stays range / (bins - 1)
  b <- bins_of(bins = 5, boundary = 1)
  expect_equal(unique(round(b$width, 8)), 2.5)
  skip_if_not_installed("ggplot2")
  for (bd in c(0, 1, 2.5, 4)) {
    g <- sr_gg(
      ggplot2::ggplot(r, ggplot2::aes(x)) +
        ggplot2::geom_histogram(bins = 5, boundary = bd)
    )
    v <- bins_of(bins = 5, boundary = bd)
    expect_equal(v$xmin, g$xmin)
    expect_equal(v$y, g$count)
  }
})

test_that("the counts are tabulated as before (VP-256)", {
  # integer bin codes and tabulate() give the factor / table counts, with
  # a missing group left out and an unused group level kept
  x <- c(0.5, 1.5, 1.5, 2.5, 2.5, 2.5, NA, 3)
  br <- c(0, 1, 2, 3)
  expect_identical(
    .bin_index(x, br),
    cut(
      x,
      br + c(-1e-8, rep(1e-8, 3)),
      right = TRUE,
      include.lowest = TRUE,
      labels = FALSE
    )
  )
  d <- data.frame(
    v = c(1, 2, 2, 3, 3, 3, 4),
    g = factor(c("a", "b", NA, "a", "b", "a", "a"), levels = c("a", "b", "c"))
  )
  r <- suppressWarnings(
    .resolve_layers(vplot(d) |> mark_histogram(x = v, fill = g, bins = 4))
  )[[1]]$values
  cnt <- r$ymax - r$ymin
  expect_equal(cnt[r$fill == "a"], c(1, 0, 2, 1))
  expect_equal(cnt[r$fill == "b"], c(0, 1, 1, 0))
})

test_that("spec_diagnose() counts the stat's rows over the shared range", {
  d <- data.frame(x = c(1, 2, 2, 3, 3, 3, 5, 6), f = rep(c("p", "q"), each = 4))
  p <- vplot(d) |>
    mark_histogram(x = x, breaks = c(0, 2, 4)) |>
    facet_wrap(~f)
  # explicit breaks leave 5 and 6 out in every panel
  expect_equal(.stat_dropped_rows(p)[[1]], c(7L, 8L))
})

test_that("partial limits on a reversed axis open on ggplot2's side", {
  skip_if_not_installed("ggplot2")
  m <- sr_data()
  # c(40, NA) on a reversed axis is open below 40 (ggplot2 fills the NA end
  # from the trained range in transformed space), c(NA, 5) above 5: no row
  # is censored, where both used to empty the histogram
  for (lim in list(c(40, NA), c(NA, 5))) {
    p <- vplot(m) |>
      mark_histogram(x = v, bins = 6) |>
      scale_x_reverse(limits = lim)
    expect_no_warning(.build_panels(p))
    expect_equal(spec_diagnose(p)$report$limits[1], 0L)
    g <- sr_gg(
      ggplot2::ggplot(m, ggplot2::aes(v)) +
        ggplot2::geom_histogram(bins = 6) +
        ggplot2::scale_x_reverse(limits = lim)
    )
    neg <- function(z) -z
    sr_expect_bins(sr_vp_bins(sr_vp(p)), sr_gg_bins(g, tf = neg))
  }
  # a reversed c(30, NA) still censors the rows above 30
  p <- vplot(m) |>
    mark_histogram(x = v, bins = 6) |>
    scale_x_reverse(limits = c(30, NA))
  expect_warning(
    .build_panels(p),
    paste("Removed", sum(m$v > 30), "rows")
  )
})

test_that("an identity layer carries no stat range", {
  d <- data.frame(x = c(1, 2, 2, 3, 3, 3, 5, 6), f = rep(c("p", "q"), each = 4))
  bp <- sr_built(
    vplot(d) |>
      mark_histogram(x = x, bins = 3) |>
      mark_point(x = x, y = 1) |>
      facet_wrap(~f)
  )
  for (p in bp$panels) {
    expect_null(p$resolved[[1]]$stat_range)
    expect_null(p$resolved[[2]]$stat_range)
  }
})

test_that("an animation's keyframes bin over every state's range", {
  d <- data.frame(x = c(1, 2, 2, 3, 3, 3, 5, 6), s = rep(c("p", "q"), each = 4))
  base <- vplot(d) |> mark_histogram(x = x, bins = 3)
  fr <- sr_built(base)$scales
  attr(fr, "bin_range") <- .frozen_bin_range(base)
  expect_equal(attr(fr, "bin_range"), list(x = c(1, 6)))
  state <- vplot(d[d$s == "p", ]) |> mark_histogram(x = x, bins = 3)
  v <- suppressWarnings(.build_panels(state, frozen_scales = fr))
  v <- v$panels[[1]]$resolved[[1]]$values
  expect_equal(v$x, c(1, 3.5, 6))
  expect_equal(v$y, c(3, 1, 0))
  expect_null(.frozen_bin_range(vplot(d) |> mark_point(x = x, y = 1)))
})

test_that("the million-bin guard names the mark", {
  d <- data.frame(x = c(0, 1e7), y = c(0, 1))
  expect_error(
    .build_panels(
      vplot(d) |> mark_histogram(x = x, binwidth = 1)
    ),
    "mark_histogram"
  )
  expect_error(
    .bin2d_breaks(c(0, 1), 2e6),
    "mark_bin2d"
  )
})
