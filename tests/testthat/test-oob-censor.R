# A position scale's default `oob` censors, as in ggplot2 (VP-336): every
# layer drops the values outside the limits with the one "Removed n rows"
# warning. Partial limits are filled in the transformed space (VP-335), and
# the dot plot, hex and marginal histogram stats follow the scale range
# (VP-332, VP-333, VP-334). Expected values are ggplot2 4.0.3's, compared
# live where ggplot2 is installed.

oc_warnings <- function(p) {
  w <- character()
  withCallingHandlers(
    .build_panels(p),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  w
}

oc_removed <- function(p) {
  w <- oc_warnings(p)
  m <- regmatches(w, regexpr("(?<=Removed )[0-9]+(?= rows?)", w, perl = TRUE))
  sum(as.integer(m))
}

oc_svg <- function(p) {
  suppressWarnings(vellum::scene_svg(vellum::as_vellum_scene(p)))
}

oc_count <- function(svg, pattern) {
  lengths(regmatches(svg, gregexpr(pattern, svg)))
}

test_that("the default oob censors every layer, as ggplot2 (VP-336)", {
  d <- data.frame(
    x = c(1, 2, 3, 4, 5),
    y = c(1, 2, 3, 6, 2),
    g = c("a", "a", "b", "b", "b")
  )
  cases <- list(
    point = vplot(d) |> mark_point(x = x, y = y),
    line = vplot(d) |> mark_line(x = x, y = y),
    area = vplot(d) |> mark_area(x = x, y = y),
    text = vplot(d) |> mark_text(x = x, y = y, label = g),
    bar = vplot(d) |> mark_bar(x = x, y = y),
    tile = vplot(d) |> mark_tile(x = x, y = y),
    boxplot = vplot(d) |> mark_boxplot(x = g, y = y),
    smooth = vplot(d) |> mark_smooth(x = x, y = y, method = "lm")
  )
  for (nm in names(cases)) {
    p <- cases[[nm]] |> scale_y_continuous(limits = c(0, 4))
    w <- oc_warnings(p)
    expect_length(w, 1L)
    expect_match(
      w,
      "Removed 1 row containing missing values or values outside the scale range",
      fixed = TRUE,
      info = nm
    )
    expect_identical(spec_diagnose(p)$report$limits, 1L, info = nm)
    # keep and squish drop nothing
    for (oob in c("keep", "squish")) {
      expect_length(
        oc_warnings(
          cases[[nm]] |> scale_y_continuous(limits = c(0, 4), oob = oob)
        ),
        0L
      )
    }
  }
  # the point is gone from the drawing, and from the boxplot's summary
  sc <- function(p) oc_count(oc_svg(p), "<circle")
  expect_equal(
    sc(cases$point |> scale_y_continuous(limits = c(0, 4))),
    sc(cases$point) - 1L
  )
  b <- suppressWarnings(.build_panels(
    cases$boxplot |> scale_y_continuous(limits = c(0, 4))
  ))
  expect_equal(b$panels[[1]]$resolved[[1]]$n, 4L)
  # the rows are gone; the trained scale's map itself never censors, so
  # what a mark computes a hair past a limit still draws
  map <- function(oob = NULL) {
    sp <- cases$point |> scale_y_continuous(limits = c(0, 4), oob = oob)
    suppressWarnings(.build_panels(sp))$scales$y$map
  }
  expect_equal(map()(c(2, 6)), c(2, 6))
  expect_equal(map(scales::oob_keep)(c(2, 6)), c(2, 6))
  # xlim() / lims() set the same limits
  expect_equal(oc_removed(cases$point |> ylim(0, 4)), 1L)
  expect_equal(oc_removed(cases$point |> lims(x = c(2, 5))), 1L)
})

test_that("the warning fires as ggplot2's does (VP-336)", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(x = c(1:9, 10), y = c(1, 2, 3, 6, 2, 3, 1, 2, 3, 2))
  set.seed(1)
  n <- data.frame(y = stats::rnorm(100, 2, 1))
  gg_removed <- function(g) {
    w <- character()
    withCallingHandlers(
      ggplot2::ggplotGrob(g),
      warning = function(cnd) {
        w <<- c(w, conditionMessage(cnd))
        invokeRestart("muffleWarning")
      },
      message = function(cnd) invokeRestart("muffleMessage")
    )
    m <- regmatches(w, regexpr("(?<=Removed )[0-9]+(?= rows?)", w, perl = TRUE))
    sum(as.integer(m))
  }
  ylim_gg <- ggplot2::scale_y_continuous(limits = c(0, 4))
  pairs <- list(
    point = list(
      vplot(d) |> mark_point(x = x, y = y),
      ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_point()
    ),
    bar = list(
      vplot(d) |> mark_bar(x = x, y = y),
      ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_col()
    ),
    # bars the stat makes taller than the limits
    histogram = list(
      vplot(n) |> mark_histogram(x = y, bins = 10),
      ggplot2::ggplot(n, ggplot2::aes(y)) + ggplot2::geom_histogram(bins = 10)
    )
  )
  for (nm in names(pairs)) {
    lim <- if (nm == "histogram") c(0, 10) else c(0, 4)
    expect_equal(
      oc_removed(pairs[[nm]][[1]] |> scale_y_continuous(limits = lim)),
      gg_removed(
        pairs[[nm]][[2]] + ggplot2::scale_y_continuous(limits = lim)
      ),
      info = nm
    )
  }
})

test_that("bars past the limits after the stat or a stack are left out (VP-336)", {
  set.seed(1)
  n <- data.frame(y = stats::rnorm(100, 2, 1))
  h <- vplot(n) |> mark_histogram(x = y, bins = 10)
  counts <- suppressWarnings(.build_panels(h))$panels[[1]]$resolved[[
    1
  ]]$values$y
  hy <- h |> scale_y_continuous(limits = c(0, 10))
  expect_warning(
    .build_panels(hy),
    paste("Removed", sum(counts > 10), "rows"),
    fixed = TRUE
  )
  svg <- oc_svg(hy)
  # no rect with a missing bound reaches the SVG
  expect_false(grepl("NaN", svg, fixed = TRUE))
  expect_equal(
    oc_count(svg, "fill=\"#595959\""),
    oc_count(oc_svg(h), "fill=\"#595959\"") - sum(counts > 10)
  )
  expect_identical(spec_diagnose(hy)$report$limits, sum(counts > 10))
  # a stack whose top passes the limit
  d <- data.frame(g = c("a", "a", "b", "b"), k = c("p", "q", "p", "q"))
  d$y <- c(1, 2.5, 2, 3)
  st <- vplot(d) |>
    mark_bar(x = g, y = y, fill = k) |>
    scale_y_continuous(limits = c(0, 4))
  expect_equal(oc_removed(st), 1L)
  expect_false(grepl("NaN", oc_svg(st), fixed = TRUE))
  # a bar whose baseline (0) is below the limits, as ggplot2's geom_col()
  base <- vplot(data.frame(g = c("a", "b"), y = c(2, 3))) |>
    mark_bar(x = g, y = y) |>
    scale_y_continuous(limits = c(1, 4))
  expect_equal(oc_removed(base), 2L)
  # on a log axis a bar starts at 1 (0 on the log axis), as in ggplot2:
  # limits above 1 censor it, limits below keep it
  lg <- vplot(data.frame(g = c("a", "b"), y = c(20, 300))) |>
    mark_bar(x = g, y = y)
  expect_equal(oc_removed(lg |> scale_y_log10(limits = c(10, 1000))), 2L)
  expect_length(oc_warnings(lg |> scale_y_log10(limits = c(0.5, 1000))), 0L)
  # a histogram's end bins hanging past the x limits stay (VP-321)
  hx <- h |> scale_x_continuous(limits = c(0, 4))
  hv <- suppressWarnings(.build_panels(hx))$panels[[1]]$resolved[[1]]$values
  expect_false(anyNA(hv$xmin))
  expect_lt(min(hv$xmin), 0)
})

test_that("a dodged bar beyond the limit is censored, keeping its slot (VP-357)", {
  d <- data.frame(
    g = c("a", "a", "b", "b"),
    k = c("p", "q", "p", "q"),
    y = c(1, 5, 2, 3)
  )
  p <- vplot(d) |> mark_bar(x = g, y = y, fill = k, position = "dodge")
  lim <- p |> scale_y_continuous(limits = c(0, 4))
  expect_equal(oc_removed(lim), 1L)
  bars <- function(p) {
    b <- suppressWarnings(.build_panels(p))
    b$panels[[1]]$resolved[[1]]
  }
  # the three bars left keep their dodged places
  rects <- function(p) {
    svg <- oc_svg(p)
    m <- regmatches(
      svg,
      gregexpr(
        "<path d=\"M[0-9.]+ [0-9.]+ L[^\"]+Z\" fill=\"#[0-9a-f]{6}\"",
        svg
      )
    )[[1]]
    m[!grepl("#ffffff|#ebebeb", m)]
  }
  expect_length(rects(lim), length(rects(p)) - 1L)
  x_of <- function(r) as.numeric(sub("^<path d=\"M([0-9.]+) .*", "\\1", r))
  expect_true(all(x_of(rects(lim)) %in% x_of(rects(p))))
})

test_that("coord limits zoom without censoring (VP-336)", {
  d <- data.frame(x = 1:5, y = c(1, 2, 3, 6, 2))
  p <- vplot(d) |> mark_point(x = x, y = y)
  expect_length(oc_warnings(p |> coord_cartesian(ylim = c(0, 4))), 0L)
  b <- vplot(data.frame(g = c("a", "b"), v = c(1:9, 100))) |>
    mark_boxplot(x = g, y = v)
  # the boxplot still summarises every row
  bb <- .build_panels(b |> coord_cartesian(ylim = c(0, 10)))
  expect_equal(bb$panels[[1]]$resolved[[1]]$n, 10L)
  # scale limits under a coord zoom censor at the scale's limits only
  both <- p |>
    scale_y_continuous(limits = c(0, 5)) |>
    coord_cartesian(ylim = c(0, 3))
  expect_equal(oc_removed(both), 1L)
  expect_equal(
    suppressWarnings(.build_panels(both))$panels[[1]]$resolved[[1]]$n,
    4L
  )
})

test_that("partial limits on a reversed axis are filled in its own space (VP-335)", {
  d <- data.frame(x = c(5, 10, 20, 30), y = 1:4)
  dom <- function(lim) {
    p <- vplot(d) |> mark_point(x = x, y = y) |> scale_x_reverse(limits = lim)
    suppressWarnings(.build_panels(p))$scales$x$domain
  }
  # c(40, NA) reaches down to the smallest value, drawn reversed
  expect_equal(dom(c(40, NA)), rev(scales::expand_range(c(5, 40), mul = 0.05)))
  # c(NA, 10) up to the largest; the rows below 10 are censored
  expect_equal(dom(c(NA, 10)), rev(scales::expand_range(c(10, 30), mul = 0.05)))
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    scale_x_reverse(limits = c(NA, 10))
  expect_equal(oc_removed(p), 1L)
  expect_equal(
    oc_removed(
      vplot(d) |>
        mark_point(x = x, y = y) |>
        scale_x_reverse(limits = c(40, NA))
    ),
    0L
  )
  # an increasing transform fills as before
  lg <- vplot(d) |>
    mark_point(x = x, y = y) |>
    scale_x_log10(limits = c(NA, 100))
  expect_equal(
    suppressWarnings(.build_panels(lg))$scales$x$domain,
    scales::expand_range(log10(c(5, 100)), mul = 0.05)
  )
  skip_if_not_installed("ggplot2")
  for (lim in list(c(40, NA), c(NA, 10))) {
    g <- ggplot2::ggplot(d, ggplot2::aes(x, y)) +
      ggplot2::geom_point() +
      ggplot2::scale_x_reverse(limits = lim)
    b <- suppressWarnings(ggplot2::ggplot_build(g))
    expect_equal(dom(lim), -b$layout$panel_params[[1]]$x.range)
  }
})

test_that("mark_dotplot() bins over the scale range (VP-332)", {
  d <- data.frame(v = c(1, 1.5, 2, 3, 4))
  # the dot centres sit on a grid of bin width `bw` from the smallest value
  on_grid <- function(p, bw) {
    x <- suppressWarnings(.build_panels(p))$panels[[1]]$resolved[[1]]$values$x
    k <- (x - min(d$v)) / bw - 0.5
    isTRUE(all(abs(k - round(k)) < 1e-8))
  }
  # on its own: a 30th of the data range
  expect_true(on_grid(vplot(d) |> mark_dotplot(x = v), 3 / 30))
  # a rule at 30 widens the range to 1..30, as ggplot2's scale dimension
  wide <- vplot(d) |> mark_dotplot(x = v) |> mark_rule(x = 30)
  expect_true(on_grid(wide, 29 / 30))
  expect_false(on_grid(wide, 3 / 30))
  # the scale's limits set it
  expect_true(on_grid(
    vplot(d) |> mark_dotplot(x = v) |> scale_x_continuous(limits = c(0, 6)),
    6 / 30
  ))
  # an explicit binwidth wins
  expect_true(on_grid(
    vplot(d) |> mark_dotplot(x = v, binwidth = 0.25) |> mark_rule(x = 30),
    0.25
  ))
  skip_if_not_installed("ggplot2")
  g <- ggplot2::ggplot(d, ggplot2::aes(v)) +
    ggplot2::geom_dotplot() +
    ggplot2::geom_vline(xintercept = 30)
  gd <- suppressMessages(ggplot2::layer_data(g))
  expect_equal(unique(gd$binwidth), 29 / 30)
})

test_that("mark_hex() sizes its cells from the scale range (VP-333)", {
  set.seed(1)
  d <- data.frame(x = stats::runif(50), y = stats::runif(50))
  r_of <- function(p) {
    unique(
      suppressWarnings(.build_panels(p))$panels[[1]]$resolved[[1]]$values$width
    )
  }
  own <- r_of(vplot(d) |> mark_hex(x = x, y = y, bins = 10))
  expect_equal(own, diff(range(d$x)) / 15)
  wide <- r_of(
    vplot(d) |>
      mark_hex(x = x, y = y, bins = 10) |>
      scale_x_continuous(limits = c(0, 3))
  )
  expect_equal(wide, 3 / 15)
  # another layer widens the range too
  more <- r_of(
    vplot(d) |>
      mark_hex(x = x, y = y, bins = 10) |>
      mark_rule(x = 2)
  )
  expect_equal(more, (2 - min(d$x)) / 15)
})

test_that("a marginal histogram bins over the panel's range (VP-334)", {
  d <- data.frame(x = c(1, 2, 2.5, 3, 4), y = c(1, 2, 3, 4, 5))
  marg <- function(p) {
    bp <- .build_panels(p)
    src <- .marginal_source(bp$panels[[1]]$resolved)
    .marg_layer(
      list(x = src$x),
      p@marginal,
      range = bp$panels[[1]]$bin_range$x
    )$L$values
  }
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(limits = c(0, 10)) |>
    add_marginal(type = "histogram", bins = 10L)
  v <- marg(p)
  # the bins span the limits, as a mark_histogram() in the panel does
  h <- vplot(d) |>
    mark_histogram(x = x, bins = 10L) |>
    scale_x_continuous(limits = c(0, 10))
  hv <- suppressWarnings(.build_panels(h))$panels[[1]]$resolved[[1]]$values
  expect_equal(v$xmin, hv$xmin)
  expect_equal(v$xmax, hv$xmax)
  expect_equal(v$y, hv$y)
  expect_equal(range(c(v$xmin, v$xmax)), range(c(hv$xmin, hv$xmax)))
  # without limits a second layer widens it
  p2 <- vplot(d) |>
    mark_point(x = x, y = y) |>
    mark_rule(x = 9) |>
    add_marginal(type = "histogram", bins = 10L)
  expect_equal(.build_panels(p2)$panels[[1]]$bin_range$x, c(1, 9))
  # and the drawing uses it
  expect_no_error(oc_svg(p))
})

# --- the drawing: censoring happens once, on the data (VP-336 review) -----

oc_fill <- function(svg) oc_count(svg, "fill=\"#595959\"")
oc_paths <- function(svg) oc_count(svg, "<path")
oc_drawn <- function(p, keep) {
  list(
    w = oc_warnings(p),
    svg = oc_svg(p),
    keep = oc_svg(keep)
  )
}

test_that("a raster with limits draws, censoring the cells outside (VP-336)", {
  rd <- transform(expand.grid(x = 1:5, y = 1:5), z = x * y)
  base <- vplot(rd) |> mark_raster(x = x, y = y, fill = z)
  # every cell inside: the cells' half-width past the limits still draws
  p <- base |> xlim(1, 5)
  expect_length(oc_warnings(p), 0L)
  expect_no_error(svg <- oc_svg(p))
  expect_false(grepl("NaN", svg, fixed = TRUE))
  # the 10 cells outside 2..4 are removed, with the warning
  p2 <- base |> xlim(2, 4)
  expect_equal(oc_removed(p2), 10L)
  expect_no_error(oc_svg(p2))
  expect_equal(
    suppressWarnings(.build_panels(p2))$panels[[1]]$resolved[[1]]$n,
    15L
  )
})

test_that("bins and cells a hair past the limits are drawn (VP-336)", {
  mt <- mtcars
  # the last bin centre is 33.900000000000006
  h <- vplot(mt) |> mark_histogram(x = mpg, bins = 10)
  d <- oc_drawn(
    h |> xlim(range(mt$mpg)),
    h |> scale_x_continuous(limits = range(mt$mpg), oob = "keep")
  )
  expect_length(d$w, 0L)
  expect_equal(oc_fill(d$svg), oc_fill(d$keep))
  expect_equal(oc_fill(d$svg), 9L) # the 9 non-empty bins
  expect_identical(
    spec_diagnose(h |> xlim(range(mt$mpg)))$report$dropped,
    0L
  )
  # explicit breaks: both end bins hang past c(12, 33) and both are drawn
  hb <- vplot(mt) |>
    mark_histogram(x = mpg, breaks = c(5, 15, 25, 35)) |>
    xlim(12, 33)
  expect_equal(oc_fill(oc_svg(hb)), 3L)
  # a hex lattice over limits that hold every point
  set.seed(3)
  hx <- data.frame(x = stats::runif(3000, 0, 10), y = stats::runif(3000, 0, 10))
  hp <- vplot(hx) |> mark_hex(x = x, y = y, bins = 10)
  d <- oc_drawn(
    hp |> xlim(0, 10) |> ylim(0, 10),
    hp |>
      scale_x_continuous(limits = c(0, 10), oob = "keep") |>
      scale_y_continuous(limits = c(0, 10), oob = "keep")
  )
  expect_length(d$w, 0L)
  expect_equal(oc_paths(d$svg), oc_paths(d$keep))
  # filled contours whose vertices overshoot the limits by roundoff
  cf <- vplot(faithful) |> mark_contour_filled(x = eruptions, y = waiting)
  lim <- range(faithful$eruptions)
  d <- oc_drawn(
    cf |> xlim(lim),
    cf |> scale_x_continuous(limits = lim, oob = "keep")
  )
  expect_length(d$w, 0L)
  expect_equal(oc_paths(d$svg), oc_paths(d$keep))
  # a dot plot's dots on the limits
  dp <- vplot(mt) |> mark_dotplot(x = mpg) |> xlim(range(mt$mpg))
  expect_length(oc_warnings(dp), 0L)
  expect_equal(oc_count(oc_svg(dp), "<circle"), 32L)
})

test_that("a path's censored rows are gaps in the drawing (VP-336)", {
  d <- data.frame(x = 1:6, y = c(1, 2, 6, 2, 1, 2))
  p <- vplot(d) |> mark_line(x = x, y = y) |> ylim(0, 4)
  expect_equal(oc_removed(p), 1L)
  L <- suppressWarnings(.build_panels(p))$panels[[1]]$resolved[[1]]
  expect_equal(L$values$y, c(1, 2, NA, 2, 1, 2))
  # the censored row still trains x
  expect_equal(range(L$values$x), c(1, 6))
  expect_false(grepl("NaN", oc_svg(p), fixed = TRUE))
})

test_that("rows censored after the stat get their own warning (VP-336)", {
  mt <- mtcars
  p <- vplot(mt) |>
    mark_histogram(x = mpg, bins = 10) |>
    xlim(15, 30) |>
    ylim(0, 4)
  w <- oc_warnings(p)
  expect_length(w, 2L)
  expect_match(
    w[1],
    "Removed 9 rows containing missing values or values outside the scale range"
  )
  expect_match(
    w[2],
    "Removed 2 rows containing values outside the scale range after the stat"
  )
  expect_identical(spec_diagnose(p)$report$limits, 11L)
  # an animation gives each warning once per layer
  # (a stack whose top passes the limit in each state)
  d <- data.frame(
    x = rep(c(1, 1, 2), 2),
    k = rep(c("p", "q", "p"), 2),
    y = c(2, 3, 1, 3, 3, 1),
    s = rep(c("a", "b"), each = 3)
  )
  a <- vplot(d) |>
    mark_bar(x = x, y = y, fill = k) |>
    ylim(0, 4) |>
    transition_states(s)
  aw <- character()
  withCallingHandlers(
    animate(a, nframes = 4),
    warning = function(cnd) {
      aw <<- c(aw, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  expect_length(grep("after the stat", aw), 1L)
})

test_that("a marginal histogram is drawn over the panel's range (VP-334)", {
  mt <- mtcars
  marg_bars <- function(p) {
    svg <- xml2::read_xml(oc_svg(p))
    g <- xml2::xml_find_all(
      svg,
      "//*[@data-vellum-panel='marginal-top']//*[local-name()='path']"
    )
    length(g)
  }
  p <- vplot(mt) |>
    mark_point(x = mpg, y = wt) |>
    scale_x_continuous(limits = c(0, 60)) |>
    add_marginal(type = "histogram", bins = 10L, sides = "t")
  # bins 60 / 9 wide hold mpg in 4 bins; over mpg's own range there are 9
  h <- vplot(mt) |>
    mark_histogram(x = mpg, bins = 10L) |>
    scale_x_continuous(limits = c(0, 60))
  hy <- suppressWarnings(.build_panels(h))$panels[[1]]$resolved[[1]]$values$y
  expect_equal(marg_bars(p), sum(hy > 0))
  expect_equal(marg_bars(p), 4L)
  # limits on the data's range keep the last bin (centre 33.900000000000006)
  pr <- vplot(mt) |>
    mark_point(x = mpg, y = wt) |>
    xlim(range(mt$mpg)) |>
    add_marginal(type = "histogram", bins = 10L, sides = "t")
  expect_equal(marg_bars(pr), 9L)
})

test_that("a distribution mark with every row censored warns once (VP-336)", {
  d <- data.frame(g = c("a", "b", "a"), y = c(1, 2, 3))
  for (p in list(
    vplot(d) |> mark_violin(x = g, y = y) |> ylim(10, 20),
    vplot(d) |> mark_ridgeline(x = y, y = g) |> xlim(10, 20),
    vplot(d) |> mark_halfeye(x = g, y = y) |> ylim(10, 20)
  )) {
    w <- character()
    withCallingHandlers(
      oc_svg(p),
      warning = function(cnd) {
        w <<- c(w, conditionMessage(cnd))
        invokeRestart("muffleWarning")
      }
    )
    w2 <- oc_warnings(p)
    expect_length(w2, 1L)
    expect_match(w2, "Removed 3 rows")
  }
})

test_that("the roundoff tolerance scales with the limits' range (VP-336)", {
  # a range below 1 gets no absolute floor
  tiny <- vplot(data.frame(x = 1:3, y = c(1e-12, 2e-12, 5e-12))) |>
    mark_point(x = x, y = y) |>
    ylim(0, 3e-12)
  expect_equal(oc_removed(tiny), 1L)
  # a one-sided date-time limit: the range is filled from the data, not
  # taken from the size of the limit (~1.7e9 s)
  lim <- as.POSIXct("2024-01-01 12:00:00", tz = "UTC")
  dt <- data.frame(t = lim + c(-1, 0, 60, 3600), y = 1:4)
  p <- vplot(dt) |>
    mark_point(x = t, y = y) |>
    scale_x_datetime(limits = c(lim, NA))
  expect_equal(oc_removed(p), 1L)
  skip_if_not_installed("ggplot2")
  g <- ggplot2::ggplot(dt, ggplot2::aes(t, y)) +
    ggplot2::geom_point() +
    ggplot2::scale_x_datetime(limits = c(lim, NA))
  w <- character()
  withCallingHandlers(
    ggplot2::ggplotGrob(g),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  expect_match(w, "Removed 1 row", all = FALSE)
})
