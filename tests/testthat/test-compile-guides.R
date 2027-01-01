# guide_axis(): staggered, rotated and thinned tick labels, minor ticks,
# a capped axis line, and guides(x = "none").

cars <- data.frame(model = rownames(mtcars), mpg = mtcars$mpg)
bars <- function() vplot(cars) |> mark_bar(x = model, y = mpg)

# The laid-out geometry (track sizes) of a plot, captured from the compile.
layout_of <- function(p) {
  lay <- NULL
  orig <- vellumplot:::.build_layout
  testthat::with_mocked_bindings(
    vellum::as_vellum_scene(p),
    .build_layout = function(...) {
      lay <<- orig(...)
      lay
    },
    .package = "vellumplot"
  )
  lay
}
# Height (mm) of the x tick-label row and width (mm) of the y label gutter.
x_row_mm <- function(p) {
  lay <- layout_of(p)
  vellum::vl_convert(lay$heights[lay$xlabels_row[1]], "mm")
}
y_col_mm <- function(p) {
  lay <- layout_of(p)
  vellum::vl_convert(lay$widths[lay$ylabels_col[1]], "mm")
}
# The tick labels the axis drawer places (label, anchor, rotation): the
# `.axis_text_grob()` calls positioned at a native break (measurement calls are
# not).
axis_text <- function(p, axis = "x") {
  calls <- list()
  orig <- vellumplot:::.axis_text_grob
  testthat::with_mocked_bindings(
    vellum::as_vellum_scene(p),
    .axis_text_grob = function(
      label,
      el,
      just,
      x = vellum::vl_unit(0.5, "npc"),
      y = vellum::vl_unit(0.5, "npc"),
      rot = 0,
      wrap_mm = NA_real_
    ) {
      along <- if (axis == "x") x else y
      if (grepl("native", format(along), fixed = TRUE)) {
        calls[[length(calls) + 1L]] <<- data.frame(
          label = label,
          pos = as.numeric(sub("native", "", format(along))),
          off = format(if (axis == "x") y else x),
          rot = rot
        )
      }
      orig(label, el, just, x = x, y = y, rot = rot, wrap_mm = wrap_mm)
    },
    .package = "vellumplot"
  )
  if (length(calls)) do.call(rbind, calls) else data.frame()
}

test_that("guide_axis() validates and records its options", {
  g <- guide_axis(n.dodge = 2, angle = 45, check.overlap = TRUE, cap = TRUE)
  expect_identical(g$kind, "axis")
  expect_identical(g$n.dodge, 2L)
  expect_identical(g$cap, "both")
  expect_identical(guide_axis(cap = FALSE)$cap, "none")
  expect_error(guide_axis(n.dodge = 0), "n.dodge")
  expect_error(guide_axis(angle = "a"), "angle")
  expect_error(guide_axis(cap = "middle"), "cap")
  expect_error(
    vplot(mtcars) |> scale_x_continuous(guide = guide_legend()),
    "guide"
  )
})

test_that("guides(x =) and scale_*(guide =) reach the trained scale", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    guides(x = guide_axis(n.dodge = 2, title = "Weight"))
  sc <- vellumplot:::.build_panels(p)$scales
  expect_identical(sc$x$axis_guide$n.dodge, 2L)
  expect_identical(sc$x$name, "Weight")
  q <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(guide = guide_axis(minor.ticks = TRUE))
  expect_true(vellumplot:::.build_panels(q)$scales$y$axis_guide$minor.ticks)
  # a later scale declaration keeps a guide set with guides()
  r <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    guides(x = guide_axis(angle = 30)) |>
    scale_x_continuous(limits = c(0, 6))
  expect_identical(vellumplot:::.build_panels(r)$scales$x$axis_guide$angle, 30)
})

test_that("n.dodge staggers the labels and the gutter grows to fit", {
  short <- vplot(data.frame(k = letters[1:5], v = 1:5)) |>
    mark_bar(x = k, y = v)
  one <- x_row_mm(short)
  two <- x_row_mm(short |> guides(x = guide_axis(n.dodge = 2)))
  expect_gt(two, one * 1.4)
  tx <- axis_text(bars() |> guides(x = guide_axis(n.dodge = 2)))
  expect_identical(nrow(tx), 32L)
  # two distinct rows, alternating
  expect_length(unique(tx$off), 2L)
  expect_false(tx$off[1] == tx$off[2])
  expect_identical(tx$off[1], tx$off[3])
  # y dodging widens the left gutter
  pts <- vplot(cars) |> mark_point(y = model, x = mpg)
  expect_gt(
    y_col_mm(pts |> guides(y = guide_axis(n.dodge = 2))),
    y_col_mm(pts) * 1.4
  )
})

test_that("angle rotates the labels and the row fits the rotated extent", {
  flat <- x_row_mm(bars() |> guides(x = guide_axis(angle = 0)))
  slanted <- x_row_mm(bars() |> guides(x = guide_axis(angle = 45)))
  vertical <- x_row_mm(bars() |> guides(x = guide_axis(angle = 90)))
  expect_gt(slanted, flat)
  expect_gt(vertical, slanted)
  tx <- axis_text(bars() |> guides(x = guide_axis(angle = 90)))
  expect_true(all(tx$rot == 90))
})

test_that("check.overlap keeps the first, last and middle labels", {
  expect_equal(vellumplot:::.axis_label_priority(5), c(1, 5, 3, 2, 4))
  keep <- vellumplot:::.overlap_keep(1:5, rep(1.5, 5))
  expect_identical(keep, c(TRUE, FALSE, TRUE, FALSE, TRUE))
  tx <- axis_text(bars() |> guides(x = guide_axis(check.overlap = TRUE)))
  expect_lt(nrow(tx), 32L)
  expect_gt(nrow(tx), 2L)
  # the first and last labels always survive
  expect_true(all(c("AMC Javelin", "Volvo 142E") %in% tx$label))
  # y too
  ty <- axis_text(
    vplot(cars) |>
      mark_point(y = model, x = mpg) |>
      guides(y = guide_axis(check.overlap = TRUE)),
    "y"
  )
  expect_lt(nrow(ty), 32L)
})

test_that("minor ticks, a capped axis line and guides(x = 'none')", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> theme_classic()
  segs <- function(p) {
    el <- vellum::vl_scene_model(vellum::as_vellum_scene(p))$elements
    el[el$mark == "segment", ]
  }
  n0 <- nrow(segs(base))
  n1 <- nrow(segs(base |> guides(y = guide_axis(minor.ticks = TRUE))))
  expect_gt(n1, n0)
  # the capped x axis line spans the outermost breaks, not the panel
  line_w <- function(p) {
    s <- segs(p)
    s <- s[startsWith(s$panel, "axis-x-"), ]
    max(s$w)
  }
  expect_lt(line_w(base |> guides(x = guide_axis(cap = "both"))), line_w(base))
  none <- base |> guides(x = "none")
  expect_identical(nrow(axis_text(none)), 0L)
  expect_lt(x_row_mm(none), x_row_mm(base))
})

test_that("a capped line with minor ticks reaches the outermost minor tick", {
  # As ggplot2 does: the cap takes in the minor ticks, so none hangs past the
  # line's end.
  sc <- list(breaks = c(2, 3, 4, 5), domain = c(1.3, 5.6))
  seg <- c(0, 1, 1, 1)
  u <- vellumplot:::.axis_line_seg(seg, sc, "both", FALSE, minor = TRUE)
  expect_equal(vctrs_field(u[[1]], "value"), 1.5)
  expect_equal(vctrs_field(u[[3]], "value"), 5.5)
  # Without minor ticks it stops at the end breaks, as before.
  u0 <- vellumplot:::.axis_line_seg(seg, sc, "both", FALSE)
  expect_equal(vctrs_field(u0[[1]], "value"), 2)
  expect_equal(vctrs_field(u0[[3]], "value"), 5)
  # A minor tick outside the domain is not drawn, so the cap ignores it.
  sc2 <- list(breaks = c(2, 3, 4, 5), domain = c(1.8, 5.2))
  u2 <- vellumplot:::.axis_line_seg(seg, sc2, "upper", FALSE, minor = TRUE)
  expect_equal(vctrs_field(u2[[3]], "value"), 5)
  # End to end: the capped x line widens to take in the minor ticks.
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> theme_classic()
  line_w <- function(p) {
    el <- vellum::vl_scene_model(vellum::as_vellum_scene(p))$elements
    s <- el[el$mark == "segment" & startsWith(el$panel, "axis-x-"), ]
    max(s$w)
  }
  expect_gt(
    line_w(base |> guides(x = guide_axis(cap = "both", minor.ticks = TRUE))),
    line_w(base |> guides(x = guide_axis(cap = "both")))
  )
})

test_that("wrapped tick labels reserve the height of the tallest wrap", {
  # (eight car names, which wrap: among all 32 a one-word name such as
  # "Valiant" is wider than its tick's share, which no wrap narrows, so
  # those keep one line and thin)
  b8 <- vplot(cars[1:8, ]) |> mark_bar(x = model, y = mpg)
  lay <- layout_of(b8)
  expect_true(vellumplot:::.any_wrap(lay$xwrap_mm))
  el <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())[[
    "axis.text.x"
  ]]
  h <- function(l, w) {
    vellum::vl_convert(
      vellum::vl_grob_height(vellumplot:::.axis_text_grob(
        l,
        el,
        c("centre", "top"),
        wrap_mm = w
      )),
      "mm"
    )
  }
  sc <- vellumplot:::.build_panels(b8)$scales$x
  tallest <- max(mapply(h, sc$labels, lay$xwrap_mm))
  row_mm <- vellum::vl_convert(lay$heights[lay$xlabels_row[1]], "mm")
  expect_gte(row_mm, tallest)
})

test_that("guide_axis_logticks() draws long, mid and short log10 ticks", {
  d <- data.frame(x = c(1, 1000), y = 1:2)
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(trans = "log10", guide = guide_axis_logticks())
  sc <- vellumplot:::.build_panels(p)$scales$x
  expect_false(is.null(sc$axis_guide$logticks))
  t <- vellumplot:::.log_ticks(sc, sc$axis_guide$logticks)
  # every 1..9 x 10^k inside the (expanded) domain
  v <- as.vector(outer(1:9, 10^(-1:3)))
  expect_equal(10^t$pos, v[v >= 10^sc$domain[1] & v <= 10^sc$domain[2]])
  expect_equal(t$len[10^t$pos %in% c(1, 10, 100, 1000)], rep(2.25, 4))
  expect_equal(unique(t$len[round(10^t$pos) %in% c(5, 50, 500)]), 1.5)
  expect_equal(unique(t$len[round(10^t$pos) %in% c(2, 30, 700)]), 0.75)
  # pre-transformed data
  q <- vplot(data.frame(x = log10(c(1, 1000)), y = 1:2)) |>
    mark_point(x = x, y = y) |>
    guides(x = guide_axis_logticks(prescale.base = 10))
  sq <- vellumplot:::.build_panels(q)$scales$x
  tq <- vellumplot:::.log_ticks(sq, sq$axis_guide$logticks)
  expect_true(all(c(1, 10, 100, 1000) %in% round(10^tq$pos, 6)))
  expect_no_error(vellum::as_vellum_scene(p))
  expect_error(guide_axis_logticks(long = -1), "long")
  expect_error(guide_axis_logticks(prescale.base = 1), "prescale")
})

test_that("guide_axis_logticks() on a secondary axis places its ticks in the secondary's units", {
  d <- data.frame(x = c(1, 1000), y = 1:2)
  base <- vplot(d) |> mark_point(x = x, y = y)
  # a log10 axis with a secondary axis three times its values: the long
  # ticks sit at secondary 1, 10, 100, ..., i.e. primary 1/3, 10/3, ...
  p <- base |>
    scale_x_continuous(trans = "log10", sec.axis = sec_axis(~ . * 3)) |>
    guides(x.sec = guide_axis_logticks())
  sec <- vellumplot:::.build_panels(p)$scales$x$sec
  t <- vellumplot:::.log_ticks(sec, sec$axis_guide$logticks)
  at <- 3 * 10^t$pos
  long <- at[t$len == 2.25]
  expect_equal(long, c(10, 100, 1000), tolerance = 1e-4)
  expect_equal(round(at[t$len == 1.5]), c(5, 50, 500))
  expect_true(all(abs(at - round(at, -floor(log10(at)))) < 1e-3 * at))
  # a linear primary with a log secondary (`prescale.base`): secondary
  # log10 values 0..3 take their ticks at 10^k
  q <- base |>
    scale_x_continuous(sec.axis = sec_axis(~ log10(.))) |>
    guides(x.sec = guide_axis_logticks(prescale.base = 10))
  sq <- vellumplot:::.build_panels(q)$scales$x$sec
  tq <- vellumplot:::.log_ticks(sq, sq$axis_guide$logticks)
  expect_equal(tq$pos[tq$len == 2.25], c(1, 10, 100, 1000), tolerance = 1e-3)
  # the right gutter makes room for the long ticks, as the primary's does
  plain <- base |>
    scale_x_continuous(trans = "log10", sec.axis = sec_axis(~ . * 3))
  room <- function(p) {
    sc <- vellumplot:::.build_panels(p)$scales$x
    vellumplot:::.axis_tick_room(plot_theme(p), "x.top", sc$sec, sec = TRUE)
  }
  expect_equal(room(p), 2.25 * room(plain))
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that("date, datetime, time and binned position scales take guide =", {
  days <- data.frame(day = as.Date("2020-01-01") + 0:364, y = sin(1:365 / 30))
  base <- vplot(days) |> mark_line(x = day, y = y)
  p <- base |>
    scale_x_date(
      date_breaks = "1 month",
      date_labels = "%B",
      guide = guide_axis(n.dodge = 2, title = "Day")
    )
  sc <- vellumplot:::.build_panels(p)$scales
  expect_identical(sc$x$axis_guide$n.dodge, 2L)
  expect_identical(sc$x$name, "Day")
  tx <- axis_text(p)
  expect_length(unique(tx$off), 2L)
  expect_gt(x_row_mm(p), x_row_mm(base) * 1.4)

  stamps <- data.frame(
    t = as.POSIXct("2020-01-01", tz = "UTC") + 3600 * 0:47,
    y = 1:48
  )
  q <- vplot(stamps) |>
    mark_point(x = t, y = y) |>
    scale_x_datetime(guide = guide_axis(angle = 90))
  expect_true(all(axis_text(q)$rot == 90))
  r <- vplot(stamps) |>
    mark_point(y = t, x = y) |>
    scale_y_datetime(guide = "none")
  expect_identical(nrow(axis_text(r, "y")), 0L)

  tod <- data.frame(t = as.difftime(seq(0, 86400, by = 3600), units = "secs"))
  tod$y <- seq_along(tod$t)
  s <- vplot(tod) |>
    mark_point(x = t, y = y) |>
    scale_x_time(guide = guide_axis(angle = 45))
  expect_identical(vellumplot:::.build_panels(s)$scales$x$axis_guide$angle, 45)

  b <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_binned(n = 6, guide = guide_axis(angle = 90)) |>
    scale_y_binned(guide = guide_axis(minor.ticks = TRUE))
  sb <- vellumplot:::.build_panels(b)$scales
  expect_identical(sb$x$axis_guide$angle, 90)
  expect_true(sb$y$axis_guide$minor.ticks)
  expect_true(all(axis_text(b)$rot == 90))
  expect_error(scale_x_date(base, guide = guide_legend()), "guide")
  expect_error(scale_y_binned(base, guide = "legend"), "guide")
})

test_that("check.overlap thins free facet scales, fixed aspect and marginals", {
  labs <- sprintf("category %02d", 1:30)
  df <- data.frame(
    g = rep(c("a", "b"), each = 30),
    lab = rep(labs, 2),
    y = rep(1:30, 2)
  )
  # free scales: each panel's axis is thinned on its own
  free <- vplot(df) |>
    mark_point(x = lab, y = y) |>
    facet_wrap(~g, scales = "free_x") |>
    guides(x = guide_axis(check.overlap = TRUE))
  lay <- layout_of(free)
  expect_null(lay$x_keep)
  expect_length(lay$x_keep_panels, 2L)
  for (k in lay$x_keep_panels) {
    expect_lt(sum(k), 30L)
    expect_true(k[1] && k[30])
  }
  tx <- axis_text(free)
  expect_lt(nrow(tx), 60L)
  expect_gt(nrow(tx), 4L)
  # free y too
  fy <- vplot(df) |>
    mark_point(y = lab, x = y) |>
    facet_wrap(~g, scales = "free_y") |>
    guides(y = guide_axis(check.overlap = TRUE)) |>
    theme(axis.text.y = element_text(size = 30))
  expect_true(all(vapply(layout_of(fy)$y_keep_panels, sum, 1) < 30))

  # fixed aspect: the panel's mm width comes from the aspect-locked track
  one <- df[df$g == "a", ]
  fixed <- vplot(one) |>
    mark_point(x = lab, y = y) |>
    coord_fixed() |>
    guides(x = guide_axis(check.overlap = TRUE))
  k <- layout_of(fixed)$x_keep
  expect_length(k, 30L)
  expect_lt(sum(k), 30L)
  # a square panel is narrower than the free-aspect one, so it keeps fewer
  wide <- vplot(one) |>
    mark_point(x = lab, y = y) |>
    guides(x = guide_axis(check.overlap = TRUE))
  expect_lt(sum(k), sum(layout_of(wide)$x_keep))

  # marginal plots
  marg <- vplot(one) |>
    mark_point(x = y, y = y) |>
    add_marginal(sides = "tr") |>
    scale_x_continuous(breaks = 1:30, labels = labs) |>
    guides(x = guide_axis(check.overlap = TRUE))
  km <- layout_of(marg)$x_keep
  expect_length(km, 30L)
  expect_lt(sum(km), 30L)
})

test_that(".panel_mm() reads a unit vector as it reads the same tracks as a list", {
  u <- c(
    vellum::vl_unit(10, "mm"),
    vellum::vl_unit(0.2, "in"),
    vellum::vl_unit(1.5, "null"),
    vellum::vl_unit(7, "pt"),
    vellum::vl_unit(2, "null")
  )
  as_list <- function(x) lapply(seq_along(x), function(i) x[i])
  rt <- list(plot.margin = c(3, 4, 5, 6))
  for (respect in c(FALSE, TRUE)) {
    expect_identical(
      vellumplot:::.panel_mm(u, u[2:3], 5, 3, rt, respect),
      vellumplot:::.panel_mm(as_list(u), as_list(u[2:3]), 5, 3, rt, respect)
    )
  }
  # fixed tracks past the page leave no panel, unless `overflow` asks for it
  big <- c(vellum::vl_unit(500, "mm"), vellum::vl_unit(1, "null"))
  expect_true(is.na(vellumplot:::.panel_mm(big, u, 5, 3, rt)[["w"]]))
  expect_lt(
    vellumplot:::.panel_mm(big, u, 5, 3, rt, overflow = TRUE)[["w"]],
    0
  )
  # a track that does not convert to mm leaves the size unknown
  npc <- c(vellum::vl_unit(0.5, "npc"), vellum::vl_unit(1, "null"))
  expect_true(is.na(vellumplot:::.panel_mm(npc, u, 5, 3, rt)[["w"]]))
})

test_that(".panel_mm() shares the free space by null weight and respects aspect", {
  u <- list(vellum::vl_unit(10, "mm"), vellum::vl_unit(1, "null"))
  rt <- list(plot.margin = 0)
  mm <- vellumplot:::.panel_mm(u, u, 110 / 25.4, 60 / 25.4, rt)
  expect_equal(unname(mm), c(100, 50))
  mm <- vellumplot:::.panel_mm(u, u, 110 / 25.4, 60 / 25.4, rt, respect = TRUE)
  expect_equal(unname(mm), c(50, 50))
  w <- list(vellum::vl_unit(1, "null"), vellum::vl_unit(3, "null"))
  expect_equal(
    unname(vellumplot:::.panel_mm(w, u, 100 / 25.4, 60 / 25.4, rt)[["w"]]),
    25
  )
  expect_identical(vellumplot:::.null_weight(vellum::vl_unit(2.5, "null")), 2.5)
  expect_identical(vellumplot:::.null_weight(vellum::vl_unit(2, "mm")), 0)
})

# The wrap budget an `.axis_text_grob()` call positioned at a break got (the
# drawn labels, not measurement calls), by axis viewport.
drawn_wrap <- function(p) {
  out <- numeric(0)
  orig <- vellumplot:::.axis_text_grob
  testthat::with_mocked_bindings(
    vellum::as_vellum_scene(p),
    .axis_text_grob = function(
      label,
      el,
      just,
      x = vellum::vl_unit(0.5, "npc"),
      y = vellum::vl_unit(0.5, "npc"),
      rot = 0,
      wrap_mm = NA_real_
    ) {
      if (grepl("native", format(x), fixed = TRUE)) {
        out <<- c(out, wrap_mm)
      }
      orig(label, el, just, x = x, y = y, rot = rot, wrap_mm = wrap_mm)
    },
    .package = "vellumplot"
  )
  out
}

test_that("labels wrap only when neighbours collide, keeping a gap", {
  kw <- paste0("Pneu mono ultra micro scopi ", letters[1:12], "vol cano")
  d <- data.frame(k = factor(kw, levels = kw), v = 1:12)
  p <- vplot(d, width = 8, height = 4) |> mark_bar(x = k, y = v)
  lay <- layout_of(p)
  # one budget per label: the distance between two ticks less the gap
  expect_length(lay$xwrap_mm, 12L)
  expect_true(all(is.finite(lay$xwrap_mm)))
  sc <- vellumplot:::.build_panels(p)$scales$x
  rt <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())
  panel_mm <- vellumplot:::.lay_panel_mm(lay, c(8, 4), rt)[["w"]]
  step <- panel_mm / abs(diff(range(sc$domain)))
  expect_near(lay$xwrap_mm, step - vellumplot:::.TICK_WRAP_GAP_MM, 0.01)
  # numbers cannot break, so they do not wrap
  q <- vplot(data.frame(x = c(1e6, 5e6), y = 1:2), width = 2.5, height = 2) |>
    mark_point(x = x, y = y)
  expect_false(vellumplot:::.any_wrap(layout_of(q)$xwrap_mm))
  # labels that do not collide stay as they are, even where a label is wider
  # than the panel width over the tick count (the old budget)
  dates <- vplot(
    data.frame(
      t = seq(as.Date("2020-01-01"), by = "month", length.out = 24),
      y = 1:24
    ),
    width = 4.3
  ) |>
    mark_line(x = t, y = y)
  expect_false(vellumplot:::.any_wrap(layout_of(dates)$xwrap_mm))
  # with uneven breaks only the colliding labels wrap, each to its own
  # neighbour distance
  u <- vplot(data.frame(x = c(0, 100), y = 1:2), width = 5) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(
      breaks = c(0, 2, 50, 100),
      labels = c("zero point", "two units", "fifty units", "one hundred units")
    )
  w <- layout_of(u)$xwrap_mm
  expect_true(all(is.finite(w[1:2])))
  expect_true(all(is.na(w[3:4])))
})

test_that("secondary x axes and composition cells wrap their labels", {
  labs3 <- c(
    "A long label for tick one",
    "Another long label two",
    "Third long label"
  )
  p <- vplot(data.frame(x = 1:3, y = 1:3), width = 2.72, height = 2.72) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(breaks = 1:3, labels = labs3, sec.axis = dup_axis())
  lay <- layout_of(p)
  expect_true(vellumplot:::.any_wrap(lay$x2wrap_mm))
  w <- drawn_wrap(p)
  expect_length(w, 6L)
  expect_true(all(is.finite(w)))
  # the secondary row grows to its wrapped labels, like the primary one
  expect_near(
    vellum::vl_convert(lay$heights[lay$x2labels_row], "mm"),
    vellum::vl_convert(lay$heights[lay$xlabels_row[1]], "mm"),
    0.1
  )
  # an aligned composition's cells wrap to their own panel width
  kw <- paste0("Pneu mono ultra micro scopi ", letters[1:6], "vol cano")
  b <- vplot(
    data.frame(k = factor(kw, levels = kw), v = 1:6),
    width = 4,
    height = 3
  ) |>
    mark_bar(x = k, y = v)
  wc <- drawn_wrap(hconcat(b, b))
  expect_length(wc, 12L)
  expect_true(all(is.finite(wc)))
  # labels that fit stay on one line
  f <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_true(all(is.na(drawn_wrap(hconcat(f, f)))))
})

test_that("a composition cell is laid out on its cell's size, not the plot's own", {
  lab <- paste("A rather long facet label number", 1:3)
  p <- vplot(data.frame(x = 1:3, y = 1:3, g = lab), width = 9, height = 1) |>
    mark_point(x = x, y = y) |>
    facet_wrap(~g)
  pages <- list()
  orig <- vellumplot:::.build_layout
  testthat::with_mocked_bindings(
    vellum::as_vellum_scene(hconcat(p, p, width = 8, height = 3)),
    .build_layout = function(..., page_height = NULL, page_width = NULL) {
      pages[[length(pages) + 1L]] <<- c(page_width %||% NA, page_height %||% NA)
      orig(..., page_height = page_height, page_width = page_width)
    },
    .package = "vellumplot"
  )
  pages <- do.call(rbind, pages)
  pages <- pages[!is.na(pages[, 1]), , drop = FALSE]
  expect_true(all(pages[, 1] == 4))
  # (the cell's height, not the plot's own 1 in)
  expect_true(all(pages[, 2] > 2 & pages[, 2] <= 3))
  # a 1 in tall plot in a 5 in tall cell keeps its tick labels
  big <- wrap_plots(
    list(
      vplot(mtcars, height = 1) |>
        mark_point(x = wt, y = mpg) |>
        facet_wrap(~cyl),
      vplot(mtcars) |> mark_point(x = wt, y = mpg)
    ),
    ncol = 1,
    height = 10
  )
  expect_gt(length(axis_text(big, "y")$label), 6L)
})

test_that("tick labels thin only on a squeezed panel", {
  # six facet rows on a short page squeeze the panels away: their y labels
  # piled up on one spot; now none is drawn
  short <- vplot(mtcars, width = 4, height = 1.6) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~carb, ncol = 1)
  # (it gives up its x rows first, but still has no room)
  lay <- suppressWarnings(layout_of(short))
  expect_false(any(lay$y_keep))
  expect_length(suppressWarnings(axis_text(short, "y")$label), 0L)
  # ordinary dense axes whose labels collide thin by the overlap rule too
  # (labels needing up to four times the panel must not overprint)
  dense <- vplot(mtcars, width = 4, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(breaks = seq(10, 35, 0.5))
  keep <- layout_of(dense)$y_keep
  expect_true(any(keep) && !all(keep))
  lv <- paste0("Cat", sprintf("%02d", 1:40))
  d40 <- data.frame(k = factor(lv, lv), v = 1:40)
  keep <- layout_of(vplot(d40) |> mark_bar(x = k, y = v))$x_keep
  expect_true(any(keep) && !all(keep))
  # big labels with room to spare are all kept, without a mask
  big <- vplot(mtcars, height = 6) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~cyl) |>
    theme_gray(base_size = 24)
  expect_null(layout_of(big)$y_keep)
  # y labels whose glyphs do not overlap are all kept; ones whose glyphs
  # overlap thin, however little. Measured with the labels' own glyph
  # height, so it holds with any font
  el <- .resolve_theme(.theme_default())[["axis.text.y"]]
  em <- .el_gpar_text(el)@fontsize * 25.4 / 72
  box <- vellum::vl_convert(
    vellum::vl_grob_height(.axis_text_grob("20", el, c("centre", "centre"))),
    "mm"
  )
  glyph <- box - em + .GLYPH_EM * em
  sc <- list(breaks = 1:5, labels = as.character(1:5 * 10), domain = c(0, 6))
  # (centres `share` times a glyph apart, on a panel of six of those)
  step <- glyph
  keep_at <- function(share) {
    .axis_keep(sc, el, 0, NA_real_, "y", short_mm = 6 * step * share)
  }
  expect_null(keep_at(1.01))
  # glyphs that overlap by a hundredth thin
  k <- keep_at(0.99)
  expect_true(any(k) && !all(k))
  # x labels: advance widths that overlap by a tenth, as a wide font sets
  # three-digit labels on a facet, thin rather than overprint
  elx <- .resolve_theme(.theme_default())[["axis.text.x"]]
  w <- vellum::vl_convert(
    vellum::vl_grob_width(.axis_text_grob("170", elx, c("centre", "centre"))),
    "mm"
  )
  scx <- list(
    breaks = 1:7,
    labels = as.character(16:22 * 10 + 10),
    domain = c(0, 8)
  )
  k <- .axis_keep(scx, elx, 0, NA_real_, "x", short_mm = 8 * 0.9 * w)
  expect_true(any(k) && !all(k))
  expect_null(.axis_keep(
    scx,
    elx,
    0,
    NA_real_,
    "x",
    short_mm = 8 * (w + .TICK_GAP_EM * em) * 1.01
  ))
  # side by side, x labels closer than a word space thin even where they
  # do not overlap
  k <- .axis_keep(
    scx,
    elx,
    0,
    NA_real_,
    "x",
    short_mm = 8 * (w + .TICK_GAP_EM * em / 2)
  )
  expect_true(any(k) && !all(k))
  k <- keep_at(0.6)
  expect_true(any(k) && !all(k))
  # big labels that overlap thin
  touch <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~cyl, ncol = 2) |>
    theme_gray(base_size = 30)
  keep <- layout_of(touch)$y_keep
  expect_true(any(keep) && !all(keep))
  # a lone label is never dropped, however narrow its panel
  d <- data.frame(q = paste0("2019-Q", 1:12), g = 1:12, v = 1:12)
  one <- vplot(d, width = 6, height = 3) |>
    mark_point(x = q, y = v) |>
    facet_wrap(~g, nrow = 1, scales = "free_x")
  expect_length(axis_text(one, "x")$label, 12L)
  # labels that fit are all kept, without a mask
  ok <- layout_of(vplot(mtcars) |> mark_point(x = wt, y = mpg))
  expect_null(ok$y_keep)
  expect_null(ok$x_keep)
})

test_that("an aligned composition thins a squeezed cell's labels", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  # (the cells give up their x rows first, and keep a sliver)
  comp <- wrap_plots(rep(list(p), 8), ncol = 1, height = 0.72)
  expect_warning(
    expect_length(axis_text(comp, "y")$label, 0L),
    "cell x tick labels"
  )
  # squeezed but not away, they thin
  comp <- wrap_plots(rep(list(p), 8), ncol = 1, height = 1.22)
  expect_warning(n <- length(axis_text(comp, "y")$label), "x tick labels")
  expect_gt(n, 0L)
  expect_lt(n, 8L * length(axis_text(p, "y")$label))
  # a roomy one keeps them all
  expect_gt(length(axis_text(hconcat(p, p), "y")$label), 6L)
})

# A colour bar's end labels are centred on their ticks, so they overhang the
# bar by half a text line: the legend title must not sit in that overhang, and
# on a horizontal bar no two labels may collide.

# Device-px boxes of every text element drawn in the legend panel. vellum's
# `tiny_text` lint reports each text element with its box; a huge legibility
# floor makes it flag (and so list) all of them.
legend_text_boxes <- function(p) {
  sc <- vellum::as_vellum_scene(p)
  pan <- vellum::vl_scene_model(sc)$panels
  lg <- pan[pan$name == "legend", ]
  expect_equal(nrow(lg), 1L)
  r <- vellum::vl_lint(
    sc,
    rules = "tiny_text",
    min_text_pt = 1e4,
    min_text_px = 1e4
  )
  inside <- r$x0 >= lg$px0 - 0.5 &
    r$x1 <= lg$px1 + 0.5 &
    r$y0 >= lg$py0 - 0.5 &
    r$y1 <= lg$py1 + 0.5
  as.data.frame(r)[inside, c("x0", "y0", "x1", "y1")]
}

# Number of pairs of legend text boxes that intersect.
n_intersecting <- function(b) {
  n <- 0L
  for (i in seq_len(nrow(b) - 1L)) {
    for (j in (i + 1L):nrow(b)) {
      if (
        b$x0[i] < b$x1[j] &&
          b$x0[j] < b$x1[i] &&
          b$y0[i] < b$y1[j] &&
          b$y0[j] < b$y1[i]
      ) {
        n <- n + 1L
      }
    }
  }
  n
}

base <- vplot(pressure) |>
  mark_line(x = temperature, y = pressure, color = pressure)
steps <- base |>
  scale_color_binned() |>
  guides(color = guide_coloursteps())

test_that("the colourbar title clears the top tick label (vertical)", {
  b <- legend_text_boxes(base)
  expect_equal(nrow(b), 5L) # the title + 4 break labels
  b <- b[order(b$y0), ]
  # Title box ends above the top ("800") label's box.
  expect_lte(b$y1[1], b$y0[2])
  expect_equal(n_intersecting(b), 0L)
  left <- base |> guides(color = guide_colourbar(label.position = "left"))
  expect_equal(n_intersecting(legend_text_boxes(left)), 0L)
  tall <- base |> guides(color = guide_colourbar(barheight = 15))
  expect_equal(n_intersecting(legend_text_boxes(tall)), 0L)
})

test_that("the bottom label clears the NA key's label", {
  d <- transform(pressure, z = replace(pressure, 3, NA))
  p <- vplot(d) |> mark_point(x = temperature, y = pressure, color = z)
  expect_equal(n_intersecting(legend_text_boxes(p)), 0L)
})

test_that("guide_coloursteps() labels clear the title (vertical)", {
  b <- legend_text_boxes(steps)
  b <- b[order(b$y0), ]
  expect_lte(b$y1[1], b$y0[2])
  expect_equal(n_intersecting(b), 0L)
})

test_that("horizontal colour bars keep title and labels apart", {
  h <- legend_text_boxes(base |> theme(legend.position = "bottom"))
  expect_gte(nrow(h), 5L)
  expect_equal(n_intersecting(h), 0L)
  hs <- legend_text_boxes(steps |> theme(legend.position = "bottom"))
  expect_equal(n_intersecting(hs), 0L)
})

test_that("a horizontal stepped bar centres its end labels on the bar ends", {
  wide <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp * 100) |>
    scale_color_binned(labels = scales::label_comma(), show.limits = TRUE) |>
    guides(color = guide_coloursteps()) |>
    theme(legend.position = "bottom")
  b <- legend_text_boxes(wide)
  b <- b[order(b$x0), ]
  b <- b[b$y0 > min(b$y0) + 1, ] # the labels, below the title
  expect_equal(n_intersecting(b), 0L)
  # the labels are spaced evenly, centre to centre, the end ones included
  # (the end labels used to be pulled in over the bar)
  cx <- (b$x0 + b$x1) / 2
  expect_equal(diff(range(diff(cx))), 0, tolerance = 0.5)
  # a barwidth too short for every label thins them, keeping the ends
  short <- wide |>
    guides(color = guide_coloursteps(barwidth = 30))
  bs <- legend_text_boxes(short)
  bs <- bs[bs$y0 > min(bs$y0) + 1, ]
  expect_equal(n_intersecting(bs), 0L)
  expect_lt(nrow(bs), nrow(b))
  g <- list(sc = vellumplot:::.build_panels(short)$scales$color)
  sh <- vellumplot:::.steps_h_geom(
    g,
    vellumplot:::.legend_metrics(vellumplot:::.resolve_theme(
      vellumplot:::.theme_default()
    ))
  )
  expect_true(sh$show[1] && sh$show[length(sh$show)])
})

test_that("a horizontal stepped bar too long for the page shortens and thins its labels", {
  d <- data.frame(x = 1:200, y = 1:200, v = seq(1000, 2e6, length.out = 200))
  p <- vplot(d, width = 6, height = 4) |>
    mark_point(x = x, y = y, color = v) |>
    scale_color_steps(n.breaks = 12, labels = scales::label_comma()) |>
    guides(color = guide_coloursteps()) |>
    theme(legend.position = "bottom")
  s <- layout_scene(p)
  # the legend stays, inside the page, rather than being left out
  expect_false(any(grepl("left out the legend", scene_warnings(s))))
  expect_length(off_page(s, 6, 4), 0L)
  b <- legend_text_boxes(p)
  expect_gt(nrow(b), 2L)
  expect_equal(n_intersecting(b), 0L)
  lg <- scene_panel(s, "legend")
  expect_lte(lg$px1 - lg$px0, 6 * 96 + 0.5)
  # the bar ends keep their labels: the first and last boundaries
  labs <- drawn_text(s)$label
  expect_true(all(c("200,000", "1,800,000") %in% labs))
})

# Facet strip text is clipped to its strip, and label_wrap_gen()
# strips reserve their lines.

long_lab <- "A facet label far longer than its panel is wide, WWWWWWWW"

# The scene-spec node whose viewport is named `name`.
find_vp <- function(node, name) {
  if (!is.list(node)) {
    return(NULL)
  }
  nm <- node$vp$name
  if (is.list(nm)) {
    nm <- nm$v
  }
  if (identical(nm, name)) {
    return(node)
  }
  for (k in node) {
    hit <- find_vp(k, name)
    if (!is.null(hit)) {
      return(hit)
    }
  }
  NULL
}

# Classes of the grobs below a node that sit in a clipping viewport.
clipped_classes <- function(node, clipped = FALSE) {
  if (!is.list(node)) {
    return(character(0))
  }
  here <- clipped || isTRUE(node$vp$clip)
  out <- if (here && is.character(node$class)) node$class else character(0)
  for (k in node$children$items) {
    out <- c(out, clipped_classes(k, here))
  }
  out
}

test_that("strip text is clipped to its strip; the background is not", {
  d <- data.frame(x = 1:4, y = 1:4, g = rep(c(long_lab, "short"), 2))
  p <- vplot(d, width = 4, height = 3) |>
    mark_point(x = x, y = y) |>
    facet_wrap(~g)
  ss <- vellum::vl_as_scene_spec(vellum::as_vellum_scene(p))
  for (nm in c("strip-1-1", "strip-1-2")) {
    strip <- find_vp(ss$root, nm)
    expect_false(is.null(strip))
    expect_false(isTRUE(strip$vp$clip))
    cls <- clipped_classes(strip)
    expect_true("grob_text" %in% cls)
    expect_false("grob_rect" %in% cls)
  }
})

test_that("grid row and column strips clip their text too", {
  p <- vplot(mtcars, width = 4, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    facet_grid(am ~ cyl)
  ss <- vellum::vl_as_scene_spec(vellum::as_vellum_scene(p))
  for (nm in c("strip-col-1", "strip-row-1")) {
    expect_true("grob_text" %in% clipped_classes(find_vp(ss$root, nm)))
  }
})

test_that("label_wrap_gen() strips reserve every wrapped line", {
  d <- data.frame(x = 1:4, y = 1:4, g = rep(c(long_lab, "short"), 2))
  base <- vplot(d, width = 4, height = 3) |> mark_point(x = x, y = y)
  strip_h <- function(p) {
    pl <- vellumplot:::.build_panels(p)
    rt <- plot_theme(p)
    lay <- vellumplot:::.build_layout(pl, list(), p@labels, rt)
    vellum::vl_convert(lay$heights[lay$wrapstrip_row[1]], "mm")
  }
  one <- strip_h(base |> facet_wrap(~g))
  wrapped <- base |> facet_wrap(~g, labeller = label_wrap_gen(20))
  n <- length(strwrap(long_lab, 20))
  expect_gt(n, 2L)
  rt <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())
  line_h <- vellumplot:::.el_strheight("Ag", rt[["strip.text"]])
  expect_gte(strip_h(wrapped), one + (n - 1) * line_h * 0.9)
  expect_no_error(vellum::as_vellum_scene(wrapped))
})

# theme(strip.clip =) opts out of the clipping.

clip_plot <- function(...) {
  d <- data.frame(x = 1:4, y = 1:4, g = rep(c(long_lab, "short"), 2))
  vplot(d, width = 4, height = 3) |>
    mark_point(x = x, y = y) |>
    facet_wrap(~g) |>
    (\(q) if (...length()) theme(q, ...) else q)()
}

strip_clips_text <- function(p, nm = "strip-1-1") {
  ss <- vellum::vl_as_scene_spec(vellum::as_vellum_scene(p))
  "grob_text" %in% clipped_classes(find_vp(ss$root, nm))
}

test_that("strip.clip = 'off' lets strip text overflow; 'on' clips", {
  expect_false(strip_clips_text(clip_plot(strip.clip = "off")))
  expect_true(strip_clips_text(clip_plot(strip.clip = "on")))
  expect_true(strip_clips_text(clip_plot(strip.clip = "inherit")))
  p <- vplot(mtcars, width = 4, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    facet_grid(am ~ cyl) |>
    theme(strip.clip = "off")
  expect_false(strip_clips_text(p, "strip-col-1"))
  expect_false(strip_clips_text(p, "strip-row-1"))
})

test_that("the default 'inherit' draws exactly what an unset theme does", {
  d <- data.frame(x = 1:4, y = 1:4, g = rep(c(long_lab, "short"), 2))
  p <- vplot(d, width = 4, height = 3) |>
    mark_point(x = x, y = y) |>
    facet_wrap(~g)
  svg <- function(q) vellum::vl_as_scene_spec(vellum::as_vellum_scene(q))
  expect_identical(svg(theme(p, strip.clip = "inherit")), svg(p))
  expect_identical(
    vellumplot:::.resolve_theme(NULL)[["strip.clip"]],
    "inherit"
  )
})

test_that("an unknown strip.clip value errors clearly", {
  expect_error(clip_plot(strip.clip = "maybe"), "strip.clip")
  expect_error(clip_plot(strip.clip = TRUE), "must be one of")
  expect_error(clip_plot(strip.clip = c("on", "off")), "must be one of")
})

test_that("strip.clip round-trips through as_spec() and JSON", {
  for (p in list(
    clip_plot(strip.clip = "off"),
    theme_minimal(clip_plot()) |> theme(strip.clip = "off")
  )) {
    clip_of <- function(q) {
      vellumplot:::.resolve_theme(q@theme)[["strip.clip"]]
    }
    expect_identical(clip_of(from_spec(as_spec(p))), "off")
    back <- spec_from_json(spec_to_json(p))
    expect_identical(clip_of(back), "off")
    expect_false(strip_clips_text(back))
  }
})

test_that("a spec carrying an unknown strip.clip fails on read", {
  s <- as_spec(clip_plot(strip.clip = "off"))
  s$theme$settings$strip.clip <- "sometimes"
  expect_error(from_spec(s), "strip.clip")
})

# A plain strip label wider than its strip wraps to it.

test_that("a long strip label wraps to its strip and the strip grows", {
  strip_h <- function(p) {
    pl <- vellumplot:::.build_panels(p)
    rt <- plot_theme(p)
    lay <- vellumplot:::.build_layout(
      pl,
      list(),
      p@labels,
      rt,
      page_width = p@width,
      page_height = p@height
    )
    vellum::vl_convert(lay$heights[lay$wrapstrip_row[1]], "mm")
  }
  mk <- function(lab) {
    d <- data.frame(x = 1:4, y = 1:4, f = c(lab, "b", "c", "d"))
    vplot(d, width = 5, height = 3) |>
      mark_point(x = x, y = y) |>
      facet_wrap(~f, nrow = 1)
  }
  short <- mk("a")
  words <- mk("A rather long facet label with several words")
  word <- mk("Antidisestablishmentarianismus")
  expect_gt(strip_h(words), strip_h(short))
  expect_gt(strip_h(word), strip_h(short))
  for (p in list(words, word)) {
    sc <- vellum::as_vellum_scene(p)
    expect_identical(nrow(vellum::vl_lint(sc, rules = "truncated")), 0L)
  }
  # an overlong word is hyphenated, as a wrapped tick label's is
  ss <- vellum::vl_as_scene_spec(vellum::as_vellum_scene(word))
  labs <- character()
  walk <- function(node) {
    if (identical(node$class, "grob_text")) {
      v <- node$label
      if (is.list(v) && !is.null(v$v)) {
        v <- v$v
      }
      labs <<- c(labs, unlist(v))
    }
    for (ch in node) {
      if (is.list(ch)) walk(ch)
    }
  }
  walk(find_vp(ss$root, "strip-1-1"))
  expect_true(any(grepl("^Antidis[a-z]*-\n", labs)))
  # strip.clip = "off" keeps the label on one line, overflowing
  expect_identical(
    strip_h(theme(words, strip.clip = "off")),
    strip_h(short)
  )
  # labels that fit keep the single-line strip exactly
  expect_identical(strip_h(mk("fits")), strip_h(short))
})

test_that("grid column strips wrap too", {
  d <- transform(
    mtcars,
    g = ifelse(
      am == 1,
      "Manual gearbox, a label too long",
      "Automatic gearbox, also too long"
    )
  )
  p <- vplot(d, width = 3.5, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    facet_grid(cyl ~ g)
  sc <- vellum::as_vellum_scene(p)
  expect_identical(nrow(vellum::vl_lint(sc, rules = "truncated")), 0L)
})

test_that("wrapped strips respect free y gutters and a height cap", {
  lng <- c("A rather long facet label with several words", "b", "c", "d")
  d <- data.frame(x = 1:4, y = 1:4, g = factor(lng, levels = lng))
  # free y scales give each panel its own y gutter: the wrap width leaves it
  p <- vplot(d, width = 5, height = 5) |>
    mark_point(x = x, y = y) |>
    facet_wrap(~g, nrow = 1, scales = "free_y")
  sc <- vellum::as_vellum_scene(p)
  expect_identical(nrow(vellum::vl_lint(sc, rules = "truncated")), 0L)
  # strips that would take too much of the page stay on one line
  lab <- paste(
    "Panel",
    1:10,
    "has a really quite long descriptive facet strip label"
  )
  d2 <- data.frame(x = 1, y = 1, g = factor(lab, levels = lab))
  p2 <- vplot(d2, width = 5, height = 2.5) |>
    mark_point(x = x, y = y) |>
    facet_wrap(~g, nrow = 1)
  pl <- vellumplot:::.build_panels(p2)
  rt <- plot_theme(p2)
  lay <- vellumplot:::.build_layout(
    pl,
    list(),
    p2@labels,
    rt,
    page_width = p2@width,
    page_height = p2@height
  )
  expect_true(is.na(lay$strip_wrap_mm))
  strip_mm <- vellum::vl_convert(lay$heights[lay$wrapstrip_row[1]], "mm")
  expect_lt(strip_mm, 0.25 * 2.5 * 25.4)
})

# Axis tick-label rotation (axis.text angle) and wrapping/auto-fit of long
# labels to their per-tick width.

# Bottom edge of the grey panel as a fraction of image height: the last row that
# is *mostly* grey panel. A taller x-label band (rotated or wrapped labels) pushes
# the panel up, so this fraction shrinks.
panel_floor_bar <- function(p) {
  img <- render_px(p)
  grey <- abs(img[,, 1] - img[,, 2]) < 0.03 &
    img[,, 1] > 0.85 &
    img[,, 1] < 0.97
  rows <- which(rowMeans(grey) > 0.4)
  rows[length(rows)] / dim(img)[1]
}

longcats <- data.frame(
  cat = c(
    "Central metropolitan area",
    "Isolated island group",
    "Northern region",
    "Southeastern district",
    "Western rural counties"
  ),
  val = c(9, 6, 8, 5, 4)
)
shortcats <- data.frame(
  cat = c("A", "B", "C", "D", "E"),
  val = c(9, 6, 8, 5, 4)
)
medcats <- data.frame(
  cat = c("alpha", "bravo", "charlie", "delta", "echo"),
  val = c(9, 6, 8, 5, 4)
)

# ---- unit: rotation plumbing -----------------------------------------------

test_that(".el_rot reads an angle and is blank-safe", {
  expect_identical(vellumplot:::.el_rot(element_text(angle = 45)), 45)
  expect_identical(vellumplot:::.el_rot(element_text()), 0)
  # element_blank() carries no `angle` property; it must read as unrotated.
  expect_identical(vellumplot:::.el_rot(element_blank()), 0)
})

test_that("rotated tick labels anchor the end of the run at the tick", {
  geom <- list(just = c("centre", "top"))
  el <- element_text()
  # unrotated keeps the track's fixed anchor (byte-identical path)
  expect_identical(
    vellumplot:::.axis_text_just(geom, el, 0),
    c("centre", "top")
  )
  # a positive slant hangs down-left (right/top); a negative one down-right
  expect_identical(
    vellumplot:::.axis_text_just(geom, el, 45),
    c("right", "top")
  )
  expect_identical(
    vellumplot:::.axis_text_just(geom, el, -45),
    c("left", "top")
  )
  # an explicit hjust/vjust wins over the default
  expect_identical(
    vellumplot:::.axis_text_just(
      geom,
      element_text(hjust = 0, vjust = 0.5),
      90
    ),
    c("left", "centre")
  )
})

# ---- unit: wrapping stacks a long label ------------------------------------

test_that("a wrap width stacks a long label into more vertical space", {
  el <- element_text(size = 9)
  mm <- function(g) vellum::vl_convert(vellum::vl_grob_height(g), "mm")
  tall <- vellumplot:::.axis_text_grob(
    "Central metropolitan area",
    el,
    c("centre", "top"),
    wrap_mm = 18
  )
  flat <- vellumplot:::.axis_text_grob(
    "Central metropolitan area",
    el,
    c("centre", "top"),
    wrap_mm = NA_real_
  )
  expect_gt(mm(tall), mm(flat))
})

# ---- integration: rotation + wrapping reserve height -----------------------

test_that("axis.text.x angle rotates labels and reserves row height", {
  base <- vplot(medcats, width = 6, height = 4) |> mark_bar(x = cat, y = val)
  rotated <- base |> theme(axis.text.x = element_text(angle = 90))
  # vertical labels make the x-label band taller, so the panel floor rises
  expect_lt(panel_floor_bar(rotated), panel_floor_bar(base))
})

test_that("long discrete x labels wrap and reserve more height than short ones", {
  long <- vplot(longcats, width = 6, height = 4) |> mark_bar(x = cat, y = val)
  short <- vplot(shortcats, width = 6, height = 4) |> mark_bar(x = cat, y = val)
  # wrapped multi-line labels push the panel up relative to single-char labels
  expect_lt(panel_floor_bar(long), panel_floor_bar(short))
})

test_that("rotated and wrapped axes render without error", {
  long <- vplot(longcats, width = 6, height = 4) |> mark_bar(x = cat, y = val)
  expect_no_error(vellum::as_vellum_scene(long))
  expect_no_error(vellum::as_vellum_scene(
    long |> theme(axis.text.x = element_text(angle = 45))
  ))
  # y-axis rotation and a faceted (free-x) case exercise the fallback paths
  expect_no_error(vellum::as_vellum_scene(
    long |> theme(axis.text.y = element_text(angle = 45))
  ))
})

# NA legend keys for mapped size / shape aesthetics. A missing shape draws no
# point, as in ggplot2.

resolved_one <- function(aes, values) {
  list(list(mark = "point", values = stats::setNames(list(values), aes)))
}

test_that("NA in a shape aesthetic removes its points and keeps an NA key", {
  df <- data.frame(x = 1:6, y = 1:6, g = c("a", "b", "a", "b", NA, NA))
  p <- vplot(df) |> mark_point(x = x, y = y, shape = g)
  f <- local_tempfile(fileext = ".svg")
  # the two NA rows draw no point, with ggplot2's warning
  expect_warning(render_plot(p, f), class = "vellumplot_missing_rows")

  sc <- .train_shape(p, resolved_one("shape", df$g))
  expect_true(isTRUE(sc$na))
  expect_identical(
    .guide_labels(list(kind = "shape", sc = sc)),
    c("a", "b", "NA")
  )
})

test_that("a continuous size shows no NA key; a discrete one with na.value does", {
  df <- data.frame(x = 1:6, y = 1:6, s = c(1, 2, 3, 4, NA, NA))
  p <- vplot(df) |> mark_point(x = x, y = y, size = s)
  f <- local_tempfile(fileext = ".svg")
  # the two NA rows draw no point, with ggplot2's warning
  expect_warning(render_plot(p, f), class = "vellumplot_missing_rows")
  expect_false(any(grepl(">NA<", readLines(f, warn = FALSE), fixed = TRUE)))
  # ... so, as in ggplot2, the legend has no NA key to describe them
  sc <- .train_size(p, resolved_one("size", df$s))
  expect_false(isTRUE(sc$na))
  expect_false("NA" %in% .guide_labels(list(kind = "size", sc = sc)))

  dg <- data.frame(x = 1:4, y = 1:4, g = c("a", "b", NA, "a"))
  pg <- vplot(dg) |>
    mark_point(x = x, y = y, size = g) |>
    scale_size_manual(values = c(a = 2, b = 4), na.value = 1)
  sg <- .train_size(pg, resolved_one("size", dg$g))
  expect_identical(tail(.guide_labels(list(kind = "size", sc = sg)), 1L), "NA")
  # without na.value the NA level draws nothing, and its key is empty, as
  # ggplot2's is
  pn <- vplot(dg) |>
    mark_point(x = x, y = y, size = g) |>
    scale_size_manual(values = c(a = 2, b = 4))
  sn <- .train_size(pn, resolved_one("size", dg$g))
  expect_identical(tail(.guide_labels(list(kind = "size", sc = sn)), 1L), "NA")
  expect_identical(sn$na_key_value, 0)
})

# The legend of each discrete aesthetic over data with a missing value, as
# ggplot2 4.0.3 draws it (`get_guide_data()`): an NA key by default, none
# when explicit limits or breaks leave NA out, one when they name it.
na_key_plot <- function(aes) {
  d <- data.frame(x = 1:4, y = 1:4, g = c("a", "b", NA, "a"))
  p <- vplot(d)
  if (aes == "linetype") {
    mark_line(p, x = x, y = y, linetype = g, group = 1)
  } else {
    mark_point(p, x = x, y = y, !!rlang::sym(aes) := g)
  }
}

na_key_scale <- list(
  color = scale_color_hue,
  fill = scale_fill_hue,
  shape = scale_shape,
  alpha = scale_alpha_discrete,
  size = scale_size_discrete,
  linetype = scale_linetype
)

legend_has_na <- function(p) {
  f <- withr::local_tempfile(fileext = ".svg")
  suppressWarnings(render_plot(p, f))
  any(grepl(">NA<", readLines(f, warn = FALSE), fixed = TRUE))
}

test_that("every discrete legend keys NA unless its limits or breaks leave it out", {
  for (aes in names(na_key_scale)) {
    p <- na_key_plot(aes)
    sc <- na_key_scale[[aes]]
    expect_true(legend_has_na(p), info = aes)
    expect_false(legend_has_na(sc(p, limits = c("a", "b"))), info = aes)
    expect_false(legend_has_na(sc(p, breaks = "a")), info = aes)
    expect_true(legend_has_na(sc(p, breaks = c("a", NA))), info = aes)
    # limits that name NA keep the NA key after the levels, with no blank
    # key for an NA level, as ggplot2's a, b, NA
    lim <- suppressWarnings(train_scales(sc(p, limits = c("a", "b", NA))))
    g <- Filter(
      function(g) identical(g$key, aes),
      .legend_guides(lim)
    )[[1]]
    expect_identical(.guide_labels(g), c("a", "b", "NA"), info = aes)
  }
})

test_that("an NA key draws what the NA rows draw", {
  sc <- suppressWarnings(train_scales(na_key_plot("alpha")))
  # an NA opacity leaves the point opaque
  expect_identical(sc$alpha$na_key_value, 1)
  # a line with no line type is not drawn; `na.value` gives it one
  sc <- train_scales(na_key_plot("linetype"))
  expect_identical(sc$linetype$na_key_value, "blank")
  dashed <- train_scales(
    na_key_plot("linetype") |> scale_linetype(na.value = "dashed")
  )
  expect_identical(dashed$linetype$na_key_value, "dashed")
  g <- list(kind = "linetype", sc = sc$linetype)
  expect_identical(.guide_labels(g), c("a", "b", "NA"))
  m <- list(key = 5)
  expect_identical(.key_grob(g, 3L, m)@gp@lty, "blank")
})

test_that("a size NA key draws the size `na.value` gives the NA rows", {
  p <- na_key_plot("size") |>
    scale_size_manual(values = c(a = 6, b = 2), na.value = 6)
  g <- list(kind = "size", sc = train_scales(p)$size)
  m <- list(key = 5)
  expect_identical(g$sc$na_key_value, 6)
  # the NA key is the same marker as level a's, both drawn at size 6
  expect_equal(.key_grob(g, 3L, m), .key_grob(g, 1L, m))
})

test_that("a colour and a size legend of one variable merge with their NA key", {
  d <- data.frame(x = 1:4, y = 1:4, g = c("a", "b", NA, "a"))
  p <- vplot(d) |> mark_point(x = x, y = y, color = g, size = g)
  guides <- .legend_guides(suppressWarnings(train_scales(p)))
  expect_length(guides, 1L)
  expect_identical(guides[[1]]$sc$labels, c("a", "b", "NA"))
  # the missing size draws no point in the NA row
  expect_identical(guides[[1]]$sc$sizes_mm[[3]], 0)
})

test_that("a colour bar, smooth or stepped, or keys at the breaks draw no NA key, as ggplot2's", {
  df <- data.frame(x = 1:6, y = 1:6, z = c(1, 2, 3, 4, NA, NA))
  labels_of <- function(p) drawn_text(layout_scene(p))$label
  base <- vplot(df) |> mark_point(x = x, y = y, color = z)
  for (p in list(
    base,
    theme(base, legend.position = "bottom"),
    scale_color_binned(base),
    theme(scale_color_binned(base), legend.position = "bottom")
  )) {
    expect_false("NA" %in% labels_of(p))
  }
  # the missing points are still drawn, in na.value
  expect_identical(
    train_scales(base)$color$map(NA),
    train_scales(base)$color$na_value
  )
  # nor do guide_legend()'s keys at the breaks of a binned or continuous
  # scale
  expect_false(
    "NA" %in%
      labels_of(base |> scale_color_binned() |> guides(color = guide_legend()))
  )
  expect_false("NA" %in% labels_of(base |> guides(color = guide_legend())))
})

test_that("no NA key when the aesthetic has no missing values (additive)", {
  df <- data.frame(
    x = 1:4,
    y = 1:4,
    g = c("a", "b", "a", "b"),
    s = c(1, 2, 3, 4)
  )
  ps <- vplot(df) |> mark_point(x = x, y = y, shape = g)
  sc_sh <- .train_shape(ps, resolved_one("shape", df$g))
  expect_false(isTRUE(sc_sh$na))
  expect_false("NA" %in% .guide_labels(list(kind = "shape", sc = sc_sh)))

  sc_sz <- .train_size(ps, resolved_one("size", df$s))
  expect_false(isTRUE(sc_sz$na))
  expect_false("NA" %in% .guide_labels(list(kind = "size", sc = sc_sz)))
})

# A missing mapped size must not draw a NaN-sized marker (a NaN path in SVG, a
# crash in PDF). It is left out, with ggplot2's "Removed n rows" warning.
point_count <- function(p) {
  m <- vellum::vl_scene_model(suppressWarnings(vellum::as_vellum_scene(p)))
  sum(m$elements$mark == "point" & grepl("^panel-", m$elements$panel))
}

test_that("rows with a missing size draw no point and warn", {
  df <- data.frame(x = 1:6, y = 1:6, s = c(1, 2, 3, 4, NA, NA))
  p <- vplot(df) |> mark_point(x = x, y = y, size = s)
  expect_warning(
    vellum::as_vellum_scene(p),
    "Removed 2 rows containing missing values or values outside the scale range (layer 1, `mark_point()`).",
    fixed = TRUE,
    class = "vellumplot_missing_rows"
  )
  expect_identical(point_count(p), 4L)
  f <- local_tempfile(fileext = ".svg")
  suppressWarnings(render_plot(p, f))
  expect_false(any(grepl("NaN", readLines(f, warn = FALSE), fixed = TRUE)))
  # the warning is summed over panels: one per layer
  pf <- p |> facet_wrap(~ x > 3)
  w <- collect_warnings(vellum::as_vellum_scene(pf), "vellumplot_missing_rows")
  expect_length(w, 1L)
  expect_match(w, "Removed 2 rows", fixed = TRUE)
})

test_that("a size censored by the scale limits warns too", {
  df <- data.frame(x = 1:4, y = 1:4, s = c(1, 2, 3, 10))
  p <- vplot(df) |>
    mark_point(x = x, y = y, size = s) |>
    scale_size(limits = c(1, 5), oob = "censor")
  expect_warning(
    vellum::as_vellum_scene(p),
    "Removed 1 row containing missing values or values outside the scale range (layer 1, `mark_point()`).",
    fixed = TRUE,
    class = "vellumplot_missing_rows"
  )
})

test_that("a discrete size with na.value still draws its NA rows", {
  df <- data.frame(x = 1:4, y = 1:4, g = c("a", "b", NA, "a"))
  p <- vplot(df) |>
    mark_point(x = x, y = y, size = g) |>
    scale_size_manual(values = c(a = 2, b = 4), na.value = 1)
  expect_no_warning(
    vellum::as_vellum_scene(p),
    class = "vellumplot_missing_rows"
  )
  expect_identical(point_count(p), 4L)
  # without one the NA row has no size, so it is left out
  q <- vplot(df) |>
    mark_point(x = x, y = y, size = g) |>
    scale_size_manual(values = c(a = 2, b = 4))
  expect_warning(
    vellum::as_vellum_scene(q),
    "Removed 1 row containing",
    class = "vellumplot_missing_rows"
  )
})

test_that("no warning without missing sizes", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, size = hp)
  expect_no_warning(
    vellum::as_vellum_scene(p),
    class = "vellumplot_missing_rows"
  )
})

# Every "Removed n rows" warning a compile raises, muffled.
missing_row_warnings <- function(expr) {
  collect_warnings(expr, "vellumplot_missing_rows")
}

test_that("a missing position and a missing size give one warning", {
  d <- mtcars
  d$hp[c(3, 7)] <- NA
  d$wt[1] <- NA
  w <- missing_row_warnings(
    vellum::as_vellum_scene(vplot(d) |> mark_point(x = wt, y = mpg, size = hp))
  )
  expect_identical(
    w,
    "Removed 3 rows containing missing values or values outside the scale range (layer 1, `mark_point()`)."
  )
})

test_that("every mark that maps size leaves out a missing size", {
  df <- data.frame(
    x = 1:4,
    y = c(1, 3, 2, 4),
    s = c(1, NA, 3, 4),
    lab = c("a", "b", "c", "d")
  )
  base <- vplot(df)
  marks <- list(
    text = base |> mark_text(x = x, y = y, label = lab, size = s),
    label = base |> mark_label(x = x, y = y, label = lab, size = s),
    pointrange = base |>
      mark_pointrange(x = x, y = y, ymin = y - 1, ymax = y + 1, size = s)
  )
  for (nm in names(marks)) {
    w <- missing_row_warnings(sc <- vellum::as_vellum_scene(marks[[nm]]))
    expect_length(w, 1L)
    expect_match(w, "Removed 1 row containing missing values", fixed = TRUE)
    f <- local_tempfile(fileext = ".pdf")
    expect_no_error(vellum::vl_render(sc, f))
  }
  # a point-range leaves out the whole row: range and point
  m <- vellum::vl_scene_model(suppressWarnings(
    vellum::as_vellum_scene(marks$pointrange)
  ))
  el <- m$elements[grepl("^panel-", m$elements$panel), ]
  expect_identical(sum(el$mark == "point"), 3L)
})

test_that("a constant missing size warns rather than drawing nothing silently", {
  w <- missing_row_warnings(
    vellum::as_vellum_scene(
      vplot(head(mtcars)) |> mark_point(x = wt, y = mpg, size = NA)
    )
  )
  expect_identical(
    w,
    "Removed 6 rows containing missing values or values outside the scale range (layer 1, `mark_point()`)."
  )
})

test_that("a node with a missing size keeps the edges drawn", {
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(5)
  igraph::V(g)$w <- c(1, NA, 3, 4, 5)
  p <- vgraph(g, layout = "circle") |>
    mark_edges(arrow = TRUE) |>
    mark_nodes(size = w)
  w <- missing_row_warnings(sc <- vellum::as_vellum_scene(p))
  expect_match(w, "Removed 1 row containing missing values", fixed = TRUE)
  m <- vellum::vl_scene_model(sc)
  el <- m$elements[grepl("^panel-", m$elements$panel), ]
  expect_identical(sum(el$mark == "point"), 4L)
  # every edge is still drawn, with finite geometry
  edges <- el[el$mark != "point", ]
  expect_gte(nrow(edges), 5L)
  expect_true(all(is.finite(c(edges$x0, edges$y0, edges$x1, edges$y1))))
})

test_that("sf point features and text paths leave out a missing size", {
  skip_if_not_installed("sf")
  pts <- sf::st_sf(
    s = c(1, NA, 3),
    geometry = sf::st_sfc(
      sf::st_point(c(0, 0)),
      sf::st_point(c(1, 1)),
      sf::st_point(c(2, 0))
    )
  )
  w <- missing_row_warnings(
    sc <- vellum::as_vellum_scene(vplot(pts) |> mark_sf(size = s))
  )
  expect_match(w, "Removed 1 row containing missing values", fixed = TRUE)
  m <- vellum::vl_scene_model(sc)
  expect_identical(
    sum(m$elements$mark == "point" & grepl("^panel-", m$elements$panel)),
    2L
  )

  d <- data.frame(
    x = 1:10,
    y = sin(1:10),
    g = rep(c("a", "b"), each = 5),
    s = rep(c(NA, 3), each = 5)
  )
  p <- vplot(d) |> mark_text_path(x = x, y = y, group = g, label = g, size = s)
  w <- missing_row_warnings(sc <- vellum::as_vellum_scene(p))
  expect_match(w, "Removed 5 rows containing missing values", fixed = TRUE)
  expect_no_error(vellum::vl_render(sc, local_tempfile(fileext = ".pdf")))
})

test_that("secondary-axis ticks take the axis.ticks.x.top and axis.ticks.y.right elements", {
  p <- vplot(mtcars, width = 4, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(sec.axis = dup_axis()) |>
    scale_y_continuous(sec.axis = dup_axis())
  ticks <- function(p) panel_ticks(p)$ticks
  t0 <- ticks(p)
  expect_setequal(unique(t0$side), c("bottom", "left", "top", "right"))
  expect_length(unique(t0$col), 1L)
  # one side styled, one removed; the primary ticks keep the inherited style
  t1 <- ticks(theme(
    p,
    axis.ticks.x.top = element_line(colour = "red"),
    axis.ticks.y.right = element_blank()
  ))
  expect_false("right" %in% t1$side)
  expect_identical(unique(t1$col[t1$side == "top"]), "#ff0000")
  expect_true(all(t1$col[t1$side != "top"] == t0$col[1]))
  # the side elements inherit from axis.ticks.x / axis.ticks.y, and the
  # primary axes have their own: axis.ticks.x.bottom, axis.ticks.y.left
  t2 <- ticks(theme(
    p,
    axis.ticks.x = element_line(colour = "blue"),
    axis.ticks.y.left = element_blank()
  ))
  expect_false("left" %in% t2$side)
  expect_identical(
    unique(t2$col[t2$side %in% c("top", "bottom")]),
    "#0000ff"
  )
  expect_identical(unique(t2$col[t2$side == "right"]), t0$col[1])
})

test_that("dup_axis() repeats the minor ticks of its scale's own guide", {
  # ggplot2's dup_axis() derives its guide from the scale's `guide`; a guide
  # set with guides() styles the primary axis only, and sec_axis() derives none
  q <- function(sec) {
    vplot(mtcars, width = 4, height = 3) |>
      mark_point(x = wt, y = mpg) |>
      scale_x_continuous(sec.axis = sec, guide = guide_axis(minor.ticks = TRUE))
  }
  # how many kinds of tick (major, minor: their lengths) a side draws
  kinds <- function(p, side) {
    t <- panel_ticks(p)$ticks
    length(unique(t$mm[t$side == side]))
  }
  # bottom: major and minor ticks either way; top: both for dup_axis()
  expect_identical(kinds(q(dup_axis()), "top"), 2L)
  expect_identical(kinds(q(sec_axis(~.)), "top"), 1L)
  expect_identical(kinds(q(dup_axis()), "bottom"), 2L)
  expect_identical(kinds(q(sec_axis(~.)), "bottom"), 2L)
  via_guides <- vplot(mtcars, width = 4, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(sec.axis = dup_axis()) |>
    guides(x = guide_axis(minor.ticks = TRUE))
  expect_identical(kinds(via_guides, "top"), 1L)
  expect_identical(kinds(via_guides, "bottom"), 2L)
  # guides() replaces the primary's guide; the top axis keeps the scale's
  replaced <- q(dup_axis()) |> guides(x = guide_axis())
  expect_identical(kinds(replaced, "top"), 2L)
  expect_identical(kinds(replaced, "bottom"), 1L)
  # the mirrored minor ticks take the top axis's tick style
  styled <- q(dup_axis()) |>
    theme(
      axis.ticks.x.top = element_line(colour = "red"),
      axis.ticks.x.bottom = element_line(colour = "blue")
    )
  t <- panel_ticks(styled)$ticks
  expect_identical(unique(t$col[t$side == "top"]), "#ff0000")
  expect_identical(unique(t$col[t$side == "bottom"]), "#0000ff")
})
