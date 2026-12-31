# The panel length the date-break fit lays the plot out for
# (`.axis_fit_panel_mm()`), against the panel the plot draws. Which breaks
# fit a length depends on the platform's font metrics, so the tests compare
# the breaks the fit picks with those picked for the length drawn on the
# same platform, not with fixed labels.

# The drawn length (mm) of the first panel: its width (`horiz`) or height.
drawn_panel_mm <- function(p, horiz) {
  el <- suppressWarnings(
    vellum::vl_scene_model(vellum::as_vellum_scene(p))$elements
  )
  pn <- el[el$mark == "rect" & grepl("^panel-1-1", el$panel), ]
  (if (horiz) max(pn$w) else max(pn$h)) / 96 * 25.4
}

# The date labels of plot `p` (on x when `horiz`, else y) as the fit picks
# them, with the panel length (mm) it fits them to, and as picked for the
# panel length the plot draws.
fit_and_drawn_labels <- function(p, horiz) {
  aes <- if (horiz) "x" else "y"
  labels <- function() {
    suppressWarnings(vellumplot:::.build_panels(p))$scales[[aes]]$labels
  }
  fit <- .axis_fit_panel_mm
  len <- NULL
  local_mocked_bindings(.axis_fit_panel_mm = function(...) {
    len <<- fit(...)
    len
  })
  fitted <- labels()
  drawn <- drawn_panel_mm(p, horiz)
  local_mocked_bindings(.axis_fit_panel_mm = function(...) drawn)
  list(fitted = fitted, len = len, drawn = labels(), drawn_len = drawn)
}

# The fit picks the breaks the drawn panel's length gives, fitting them to
# a length within 0.1 mm of it. Both lengths come from the same text
# measurements on the same machine (the fit runs the layout solve on a
# provisional layout), so they agree to rounding whatever the fonts; 0.1 mm
# (0.4 px) is far less than a date label needs to come or go.
expect_fit_drawn <- function(p, horiz, info = NULL) {
  got <- fit_and_drawn_labels(p, horiz)
  expect_near(got$len, got$drawn_len, 0.1, info = info)
  expect_identical(got$fitted, got$drawn, info = info)
}

two_months <- data.frame(
  d = as.Date("2000-01-01") + 0:59,
  v = sin(1:60 / 5),
  h = rep(c("row one", "row two"), 30)
)

test_that("date breaks fit the panel left beside row strips and a secondary axis", {
  for (w in c(2.75, 3, 3.25, 3.5)) {
    p <- vplot(two_months, width = w, height = 3) |>
      mark_line(x = d, y = v) |>
      facet_grid(rows = vars(h)) |>
      scale_y_continuous(
        sec.axis = sec_axis(~ . * 1000, name = "a secondary title")
      )
    expect_fit_drawn(p, TRUE, info = paste(w, "in"))
  }
})

test_that("the date-break fit lays out the panel the plot draws", {
  base <- vplot(two_months, width = 3, height = 3) |> mark_line(x = d, y = v)
  sec <- function(p) {
    p |>
      scale_y_continuous(
        sec.axis = sec_axis(~ . * 1000, name = "a secondary title")
      )
  }
  plots <- list(
    # (a legend beside the panels takes a column of its own)
    vplot(two_months, width = 5, height = 3) |>
      mark_line(x = d, y = v, color = h),
    base |> facet_grid(rows = vars(h)),
    sec(base),
    sec(base) |> facet_grid(rows = vars(h))
  )
  for (p in plots) {
    b <- vellumplot:::.build_panels(p)
    ctx <- vellumplot:::.axis_fit_ctx(p, b$scales, list(title = list()))
    fitted <- vellumplot:::.axis_fit_panel_mm(p, plot_theme(p), TRUE, ctx)
    expect_equal(fitted, drawn_panel_mm(p, TRUE), tolerance = 1e-3)
  }
})

test_that("date breaks of a coord_fixed() plot fit its locked panel", {
  # (60 days to 2 units at 60: the panel is twice as tall as wide, so its
  # height sets its width, well short of the plot's)
  locked <- vplot(two_months) |>
    mark_line(x = d, y = v) |>
    coord_fixed(ratio = 60)
  for (w in c(3, 4, 5, 6)) {
    p <- locked
    p@width <- w
    p@height <- 3
    got <- fit_and_drawn_labels(p, TRUE)
    expect_lt(got$drawn_len, w * 25.4 / 2)
    expect_equal(
      got$len,
      got$drawn_len,
      tolerance = 0.01,
      info = paste(w, "in")
    )
    expect_identical(got$fitted, got$drawn, info = paste(w, "in"))
  }
  # in a composition, a fixed cell is laid out in a block of its own
  pn <- vplot(two_months) |> mark_line(x = d, y = v)
  labels_for <- function(len) {
    local_mocked_bindings(.axis_fit_panel_mm = function(...) len)
    as.character(
      suppressWarnings(vellumplot:::.build_panels(locked))$scales$x$labels
    )
  }
  for (w in c(4, 6, 8)) {
    s <- suppressWarnings(vellum::as_vellum_scene(
      hconcat(pn, locked, width = w, height = 3)
    ))
    pnl <- vellum::vl_scene_model(s)$panels
    pp <- pnl[pnl$name == "cell-2-panel-1-1", ]
    tx <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
    tx <- tx[tx$kind == "text" & !is.na(tx$label), ]
    mid <- (tx$x0 + tx$x1) / 2
    drawn <- tx$label[
      tx$y0 >= pp$y1 & mid >= pp$x0 - 1 & mid <= pp$x1 + 1 & tx$label != "d"
    ]
    wmm <- (pp$x1 - pp$x0) / 96 * 25.4
    # (a width whose breaks change within 2 mm is left out, so a font's
    # metrics cannot tip it)
    if (identical(labels_for(wmm - 2), labels_for(wmm + 2))) {
      expect_identical(drawn, labels_for(wmm), info = paste(w, "in"))
    }
  }
})

test_that("the date-break fit takes the end-tick spacer of the labels it tries", {
  # (no plot margin: the end labels hang past the panel into a spacer)
  bare <- vplot(two_months, height = 3) |>
    mark_line(x = d, y = v) |>
    scale_x_date(date_labels = "%d %B") |>
    theme(plot.margin = 0)
  for (w in c(3, 4, 5)) {
    p <- bare
    p@width <- w
    b <- vellumplot:::.build_panels(p)
    x <- b$scales$x
    ctx <- vellumplot:::.axis_fit_ctx(p, b$scales, list(title = list()))
    fitted <- vellumplot:::.axis_fit_panel_mm(
      p,
      plot_theme(p),
      TRUE,
      ctx,
      x$domain,
      as.numeric(x$breaks),
      x$labels
    )
    drawn <- drawn_panel_mm(p, TRUE)
    expect_equal(fitted, drawn, tolerance = 1e-3, info = paste(w, "in"))
    # (a stand-in label without breaks takes no spacer)
    stand_in <- vellumplot:::.axis_fit_panel_mm(p, plot_theme(p), TRUE, ctx)
    expect_gt(stand_in, drawn + 1)
  }
})

test_that("vertical date breaks fit beside a tall row of turned x labels", {
  turned <- transform(two_months, big = seq_along(d) * 123457)
  labels_for <- function(q, len) {
    local_mocked_bindings(.axis_fit_panel_mm = function(...) len)
    suppressWarnings(vellumplot:::.build_panels(q))$scales$y$labels
  }
  # (heights of whole pixels at 96 dpi, as the scene rounds its page)
  for (ht in c(1.5, 1.625, 1.75, 2.5)) {
    p <- vplot(turned, width = 4, height = ht) |>
      mark_line(x = big, y = d) |>
      theme(axis.text.x = element_text(angle = 90))
    b <- vellumplot:::.build_panels(p)
    ctx <- vellumplot:::.axis_fit_ctx(p, b$scales, list(title = list()))
    y <- b$scales$y
    fitted <- vellumplot:::.axis_fit_panel_mm(
      p,
      plot_theme(p),
      FALSE,
      ctx,
      y$domain,
      as.numeric(y$breaks),
      y$labels
    )
    drawn <- drawn_panel_mm(p, FALSE)
    expect_equal(fitted, drawn, tolerance = 1e-3, info = paste(ht, "in"))
    # (a height whose breaks change within 2 mm is left to the length check)
    if (identical(labels_for(p, drawn - 2), labels_for(p, drawn + 2))) {
      expect_identical(y$labels, labels_for(p, drawn), info = paste(ht, "in"))
    }
  }
})

test_that("date breaks fit a panel whose y tick labels the layout solve gives back", {
  # (60 days to 2 units at 1: the panel is too flat for its y labels,
  # which thin away and give their gutter back to a wider panel)
  flat <- vplot(two_months, height = 3) |>
    mark_line(x = d, y = v) |>
    coord_fixed(ratio = 1)
  for (w in c(2.5, 3, 3.5, 4)) {
    p <- flat
    p@width <- w
    expect_fit_drawn(p, TRUE, info = paste(w, "in"))
  }
  # in a composition, as a block of its own
  pn <- vplot(two_months) |> mark_line(x = d, y = v)
  labels_for <- function(len) {
    local_mocked_bindings(.axis_fit_panel_mm = function(...) len)
    as.character(
      suppressWarnings(vellumplot:::.build_panels(flat))$scales$x$labels
    )
  }
  for (w in c(2.5, 3, 5.5, 6)) {
    s <- suppressWarnings(vellum::as_vellum_scene(
      hconcat(pn, flat, width = w, height = 3)
    ))
    pnl <- vellum::vl_scene_model(s)$panels
    pp <- pnl[pnl$name == "cell-2-panel-1-1", ]
    tx <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
    tx <- tx[tx$kind == "text" & !is.na(tx$label), ]
    mid <- (tx$x0 + tx$x1) / 2
    drawn <- tx$label[
      tx$y0 >= pp$y1 & mid >= pp$x0 - 1 & mid <= pp$x1 + 1 & tx$label != "d"
    ]
    wmm <- (pp$x1 - pp$x0) / 96 * 25.4
    # (a width whose breaks change within 2 mm is left out)
    if (identical(labels_for(wmm - 2), labels_for(wmm + 2))) {
      expect_identical(drawn, labels_for(wmm), info = paste(w, "in"))
    }
  }
})

test_that("date breaks fit a panel narrower than 10 mm at its own size", {
  turned <- transform(two_months, big = seq_along(d) * 123457)
  checked <- 0L
  for (ht in c(0.9, 1, 1.25)) {
    p <- vplot(turned, width = 4, height = ht) |>
      mark_line(x = big, y = d) |>
      theme(axis.text.x = element_text(angle = 90))
    got <- fit_and_drawn_labels(p, FALSE)
    # (how small the panel is depends on the fonts: a height whose panel
    # is not under 10 mm checks nothing new)
    if (got$drawn_len >= 10) {
      next
    }
    checked <- checked + 1L
    expect_equal(
      got$len,
      got$drawn_len,
      tolerance = 1e-3,
      info = paste(ht, "in")
    )
  }
  if (!checked) {
    skip("no panel under 10 mm with these fonts")
  }
})

test_that("a coord_fixed() plot with dates down the panels, or on both axes, draws", {
  both <- transform(two_months, e = rev(d))
  down <- vplot(two_months, width = 4, height = 3) |>
    mark_line(x = v, y = d) |>
    coord_fixed(ratio = 1 / 60)
  expect_no_error(vellum::as_vellum_scene(down))
  dates <- vplot(both, width = 4, height = 3) |>
    mark_line(x = d, y = e) |>
    coord_fixed()
  expect_no_error(vellum::as_vellum_scene(dates))
})

test_that("vertical date breaks fit a panel whose long title the layout leaves out", {
  groups <- transform(
    two_months,
    g = rep(c("a fairly long group", "b"), each = 30)
  )
  for (ht in c(1.6, 2, 2.4)) {
    # (the title wraps to the panels' width beside the legend, too tall to
    # keep: the plot is drawn without it)
    p <- vplot(groups, width = 3.2, height = ht) |>
      mark_line(x = v, y = d, color = g) |>
      labs(
        title = "A long title that wraps to two lines when the legend column is taken off"
      )
    expect_fit_drawn(p, FALSE, info = paste(ht, "in"))
  }
})

test_that("vertical date breaks fit beside a legend under a caption spanning the plot", {
  groups <- transform(
    two_months,
    g = rep(c("a fairly long group", "b"), each = 30)
  )
  for (ht in c(1.6, 1.8, 2.2)) {
    # (the caption wraps to the plot's width, legend column included)
    p <- vplot(groups, width = 3.2, height = ht) |>
      mark_line(x = v, y = d, color = g) |>
      labs(
        caption = "A long caption that wraps to two lines when the legend column is taken off the box"
      ) |>
      theme(plot.caption.position = "plot")
    expect_fit_drawn(p, FALSE, info = paste(ht, "in"))
  }
})

test_that("date breaks fit a panel whose legend the layout leaves out", {
  keyed <- transform(
    two_months,
    k = paste("a rather long legend key", rep(1:30, 2))
  )
  # (a legend too wide for the page goes first; the panel takes its room)
  beside <- vplot(keyed, width = 2.2, height = 1.4) |>
    mark_line(x = d, y = v, color = k)
  expect_fit_drawn(beside, TRUE)
  # (a legend below, too tall with the x axis, goes after the axis title
  # and labels, and the panel takes all of their room)
  keyed$k <- paste0("key", rep(1:30, 2))
  below <- vplot(keyed, width = 3, height = 2.5) |>
    mark_line(x = v, y = d, color = k) |>
    theme(legend.position = "bottom")
  expect_fit_drawn(below, FALSE)
})

test_that("date breaks in a composition's cells fit the panel its bands and collected legend leave them", {
  p <- vplot(two_months) |> mark_line(x = d, y = v, color = h)
  pn <- vplot(two_months) |> mark_line(x = d, y = v)
  labels_for <- function(q, len) {
    local_mocked_bindings(.axis_fit_panel_mm = function(...) len)
    as.character(
      suppressWarnings(vellumplot:::.build_panels(q))$scales$x$labels
    )
  }
  # each case: the composition at width `w`, the cell whose breaks are
  # checked, the plot drawn there, and whether its width is matched exactly
  cases <- list(
    aligned = list(
      function(w) hconcat(p, p, width = w, height = 3),
      1L,
      p,
      TRUE
    ),
    independent = list(
      function(w) concat(p, p, design = "AB", width = w, height = 3),
      1L,
      p,
      FALSE
    ),
    freed = list(
      function(w) hconcat(pn, free(p), width = w, height = 3),
      2L,
      p,
      FALSE
    ),
    facet_block = list(
      function(w) {
        hconcat(pn, p |> facet_wrap(~h, ncol = 1), width = w, height = 3)
      },
      2L,
      p |> facet_wrap(~h, ncol = 1),
      FALSE
    ),
    nested_collect = list(
      function(w) {
        hconcat(pn, vconcat(p, p, guides = "collect"), width = w, height = 4)
      },
      2L,
      p,
      FALSE
    )
  )
  fit <- .axis_fit_panel_mm
  changed <- 0L
  for (case in names(cases)) {
    cs <- cases[[case]]
    checked <- 0L
    for (w in seq(3.5, 7, by = 0.5)) {
      comp <- cs[[1]](w) |> compose_annotation(title = "A figure title")
      lens <- numeric()
      local_mocked_bindings(
        .axis_fit_panel_mm = function(spec, rt, horiz, ...) {
          len <- fit(spec, rt, horiz, ...)
          if (horiz) {
            lens <<- c(lens, len)
          }
          len
        }
      )
      s <- suppressWarnings(vellum::as_vellum_scene(comp))
      pn_ <- vellum::vl_scene_model(s)$panels
      k <- cs[[2]]
      pp <- pn_[pn_$name == sprintf("cell-%d-panel-1-1", k), ]
      ax <- pn_[grepl(sprintf("^cell-%d-axis-x", k), pn_$name), ][1, ]
      tx <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
      tx <- tx[tx$kind == "text" & !is.na(tx$label), ]
      mid <- (tx$x0 + tx$x1) / 2
      drawn <- tx$label[
        tx$y0 >= ax$y1 - 1 &
          tx$y0 <= ax$y1 + 20 &
          mid >= pp$x0 - 20 &
          mid <= pp$x1 + 20 &
          tx$label != "d"
      ]
      wmm <- (pp$x1 - pp$x0) / 96 * 25.4
      want <- labels_for(cs[[3]], wmm)
      # (a cell placed apart from the aligned grid has its panel estimated
      # to within about 2 mm: a width whose breaks change within that is
      # left out, so a font's metrics cannot tip it)
      if (
        !cs[[4]] &&
          !identical(labels_for(cs[[3]], wmm - 2), labels_for(cs[[3]], wmm + 2))
      ) {
        next
      }
      # (on a panel too narrow for any candidate the fit keeps the first and
      # last labels, as it would on a panel of no width, and the drawer may
      # thin those to one: its thinning, not the fit, which font metrics
      # decide)
      if (
        identical(want, labels_for(cs[[3]], 0.1)) &&
          length(drawn) < length(want) &&
          all(drawn %in% want)
      ) {
        next
      }
      checked <- checked + 1L
      # the drawn breaks are those the panel's drawn width gives
      expect_identical(drawn, want, info = paste(case, w, "in"))
      # the first build fits the cell with its own legend beside it; where
      # that picks other breaks, the second build is the one drawn
      if (
        identical(case, "aligned") &&
          !identical(labels_for(p, lens[[1]]), drawn)
      ) {
        changed <- changed + 1L
      }
    }
    expect_gt(checked, 0L, label = paste(case, "widths checked"))
  }
  expect_gt(changed, 0L)
})

test_that("date breaks in aligned cells fit the panel share the grid gives them under widths", {
  wide <- vplot(two_months) |>
    mark_line(x = d, y = v * 1e6) |>
    labs(y = "a long\ny title")
  narrow <- vplot(two_months) |> mark_line(x = d, y = v)
  labels_for <- function(q, len) {
    local_mocked_bindings(.axis_fit_panel_mm = function(...) len)
    as.character(
      suppressWarnings(vellumplot:::.build_panels(q))$scales$x$labels
    )
  }
  # each case: the composition at width `w` and the plots of its cells
  cases <- list(
    wide_first = list(
      function(w) {
        hconcat(wide, narrow, widths = c(1, 3), width = w, height = 3)
      },
      list(wide, narrow)
    ),
    wide_last = list(
      function(w) {
        hconcat(narrow, wide, widths = c(1, 3), width = w, height = 3)
      },
      list(narrow, wide)
    ),
    design = list(
      function(w) {
        concat(
          wide,
          narrow,
          design = "AB",
          widths = c(1, 3),
          width = w,
          height = 3
        )
      },
      list(wide, narrow)
    )
  )
  for (case in names(cases)) {
    cs <- cases[[case]]
    checked <- 0L
    for (w in seq(4, 8, by = 0.5)) {
      s <- suppressWarnings(vellum::as_vellum_scene(cs[[1]](w)))
      pn_ <- vellum::vl_scene_model(s)$panels
      tx <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
      tx <- tx[tx$kind == "text" & !is.na(tx$label), ]
      mid <- (tx$x0 + tx$x1) / 2
      for (k in 1:2) {
        pp <- pn_[pn_$name == sprintf("cell-%d-panel-1-1", k), ]
        drawn <- tx$label[
          tx$y0 >= pp$y1 &
            tx$y0 <= pp$y1 + 10 &
            mid >= pp$x0 - 20 &
            mid <= pp$x1 + 20
        ]
        wmm <- (pp$x1 - pp$x0) / 96 * 25.4
        want <- labels_for(cs[[2]][[k]], wmm)
        info <- paste(case, w, "in, cell", k)
        # (the end labels of a candidate take an end-tick spacer that the
        # drawn labels may not: a width whose breaks change within 2 mm is
        # left out, so a font's metrics cannot tip it, as is one too
        # narrow for any candidate, where the drawer's thinning decides)
        if (
          !identical(
            labels_for(cs[[2]][[k]], wmm - 2),
            labels_for(cs[[2]][[k]], wmm + 2)
          ) ||
            identical(want, labels_for(cs[[2]][[k]], 0.1))
        ) {
          next
        }
        checked <- checked + 1L
        # the drawn breaks are those the panel's drawn width gives
        expect_identical(drawn, want, info = info)
      }
    }
    expect_gt(checked, 0L, label = paste(case, "widths checked"))
  }
})

test_that("a cell whose date breaks hold on its grid panel is built once", {
  narrow <- vplot(two_months) |> mark_line(x = d, y = v)
  wide <- vplot(two_months) |>
    mark_line(x = d, y = v * 1e6) |>
    labs(y = "a long\ny title")
  builds_of <- function(comp) {
    n <- 0L
    build <- .plan_build
    local_mocked_bindings(.plan_build = function(...) {
      n <<- n + 1L
      build(...)
    })
    suppressWarnings(vellum::as_vellum_scene(comp))
    n
  }
  # (two cells alike: the grid gives each the panel it was fitted to)
  expect_identical(
    builds_of(hconcat(narrow, narrow, width = 6, height = 3)),
    2L
  )
  # a cell fitted to another panel than the grid gives it is built again
  # where its breaks change there, on the box it was first fitted to
  terms <- .comp_fit_terms
  shifted <- list()
  local_mocked_bindings(.comp_fit_terms = function(...) {
    out <- terms(...)
    if (!is.null(out$shift)) {
      shifted[[length(shifted) + 1L]] <<- out$shift
    }
    out
  })
  expect_gt(builds_of(hconcat(wide, narrow, width = 6, height = 3)), 2L)
  expect_gt(length(shifted), 0L)
})

test_that("a cell built again for other fit terms warns once", {
  d <- data.frame(
    t = as.Date("2000-01-01") + 0:59,
    v = c(NA, sin(2:60 / 5)),
    g = "a group"
  )
  p <- vplot(d) |> mark_line(x = t, y = v)
  wide <- vplot(d) |> mark_line(x = t, y = v * 1e6, color = g)
  removed <- function(comp) {
    got <- character()
    withCallingHandlers(
      vellum::as_vellum_scene(comp),
      warning = function(w) {
        got <<- c(got, conditionMessage(w))
        invokeRestart("muffleWarning")
      }
    )
    length(grep("^Removed", got))
  }
  # an aligned cell built again for its grid panel, a block built again
  # for its block, and a freed cell built again once the legend is
  # collected: each cell warns once, as its first build did
  expect_identical(removed(hconcat(p, wide, width = 5, height = 3)), 2L)
  expect_identical(
    removed(hconcat(
      p,
      wide |> coord_fixed(ratio = 1e-7),
      width = 5,
      height = 3
    )),
    2L
  )
  expect_identical(
    removed(hconcat(p, free(wide), width = 5, height = 3, guides = "collect")),
    2L
  )
})

test_that("date breaks for facet columns draw no fewer labels than the densest set that fits a panel", {
  # The breaks and labels the fit picks for plot `p`, and whether it found
  # them to fit whole; `pair = FALSE` picks them without the end pair of
  # neighbouring panels, as each panel alone takes them; `len` fits them
  # to that panel length (mm).
  picked <- function(p, pair = TRUE, len = NULL) {
    out <- NULL
    pick <- .pretty_time_breaks
    local_mocked_bindings(
      .pretty_time_breaks = function(
        rng,
        raw,
        domain,
        dlabels = NULL,
        fit = NULL
      ) {
        r <- pick(rng, raw, domain, dlabels, fit)
        if (!is.null(fit)) {
          ok <- fit(as.numeric(r$breaks), r$labels, domain)
          out <<- list(
            breaks = r$breaks,
            labels = as.character(r$labels),
            fits = isTRUE(ok)
          )
        }
        r
      }
    )
    if (!pair) {
      local_mocked_bindings(.axis_fit_pair_spacing = function(...) NA_real_)
    }
    if (!is.null(len)) {
      local_mocked_bindings(.axis_fit_panel_mm = function(...) len)
    }
    suppressWarnings(vellumplot:::.build_panels(p))
    out
  }
  # each panel column's drawn x labels, and the first panel's width (mm)
  drawn <- function(p) {
    s <- suppressWarnings(vellum::as_vellum_scene(p))
    pn <- vellum::vl_scene_model(s)$panels
    tx <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
    tx <- tx[tx$kind == "text" & !is.na(tx$label), ]
    mid <- (tx$x0 + tx$x1) / 2
    cols <- pn[grepl("^panel-1-[0-9]+$", pn$name), ]
    labels <- lapply(seq_len(nrow(cols)), function(i) {
      q <- cols[i, ]
      at <- tx$y0 >= q$y1 & tx$y0 <= q$y1 + 10 & mid >= q$x0 & mid <= q$x1
      tx$label[at][order(tx$x0[at])]
    })
    list(labels = labels, w = (cols$x1[1] - cols$x0[1]) / 96 * 25.4)
  }
  three <- data.frame(
    d = rep(as.Date("2000-01-01") + 0:59, 3),
    v = sin(1:180 / 5),
    h = rep(c("a", "b", "c"), each = 60)
  )
  weeks <- seq(as.Date("2000-01-01"), by = "week", length.out = 156)
  years <- data.frame(
    d = rep(weeks, 2),
    v = sin(1:312 / 10),
    g = rep(c("a", "b"), each = 156),
    k = rep(c("x", "y"), 156)
  )
  scenes <- list(
    two = function(w) {
      vplot(two_months, width = w, height = 3) |>
        mark_line(x = d, y = v) |>
        facet_grid(cols = vars(h))
    },
    three = function(w) {
      vplot(three, width = w, height = 3) |>
        mark_line(x = d, y = v) |>
        facet_grid(cols = vars(h))
    },
    years = function(w) {
      vplot(years, width = w, height = 3) |>
        mark_line(x = d, y = v, color = k) |>
        facet_grid(cols = vars(g))
    }
  )
  whole <- 0L
  for (nm in names(scenes)) {
    for (w in seq(3, 10, by = 1)) {
      p <- scenes[[nm]](w)
      got <- picked(p)
      d <- drawn(p)
      info <- paste(nm, w, "in")
      # (a width whose pick changes within half a millimetre of the drawn
      # panel is left out, so a font's metrics cannot tip it)
      if (
        !identical(picked(p, len = d$w - 0.5), picked(p, len = d$w + 0.5)) ||
          !identical(
            picked(p, FALSE, d$w - 0.5)$labels,
            picked(p, FALSE, d$w + 0.5)$labels
          )
      ) {
        next
      }
      # labels the fit found to fit whole are all drawn, in every column
      if (got$fits) {
        whole <- whole + 1L
        for (k in seq_along(d$labels)) {
          expect_identical(d$labels[[k]], got$labels, info = info)
        }
      }
      # and no column draws fewer labels than the densest set that fits a
      # panel alone, drawn with its last label left out where it must be
      alone <- picked(p, FALSE)
      q <- p |>
        scale_x_date(breaks = alone$breaks, labels = alone$labels)
      d0 <- drawn(q)
      for (k in seq_along(d$labels)) {
        expect_gte(length(d$labels[[k]]), length(d0$labels[[k]]), label = info)
      }
    }
  }
  expect_gt(whole, 0L)
})

# The provisional layouts the date-break fit lays out while `expr` runs.
fit_layouts <- function(expr) {
  n <- 0L
  inside <- FALSE
  fit <- .axis_fit_panel_mm
  solve <- .solve_plot_overrun
  local_mocked_bindings(
    .axis_fit_panel_mm = function(...) {
      was <- inside
      inside <<- TRUE
      on.exit(inside <<- was)
      fit(...)
    },
    .solve_plot_overrun = function(...) {
      if (inside) {
        n <<- n + 1L
      }
      solve(...)
    }
  )
  suppressWarnings(force(expr))
  n
}

test_that("the date-break fit's cache tells panels apart by what their layout reads", {
  rt <- plot_theme(vplot(two_months))
  painted <- plot_theme(
    vplot(two_months) |>
      theme(
        axis.text.x = element_text(colour = "red"),
        panel.background = element_rect(fill = "black"),
        panel.grid.major = element_blank()
      )
  )
  expect_identical(
    vellumplot:::.fit_theme_key(rt),
    vellumplot:::.fit_theme_key(painted)
  )
  bigger <- plot_theme(
    vplot(two_months) |> theme(axis.text.x = element_text(size = 14))
  )
  expect_false(identical(
    vellumplot:::.fit_theme_key(rt),
    vellumplot:::.fit_theme_key(bigger)
  ))
  # (the plot's rows are not read, its labels are)
  a <- vplot(two_months) |> mark_line(x = d, y = v)
  b <- vplot(two_months[1:30, ]) |> mark_line(x = d, y = v)
  expect_identical(
    vellumplot:::.fit_spec_key(a),
    vellumplot:::.fit_spec_key(b)
  )
  expect_false(identical(
    vellumplot:::.fit_spec_key(a),
    vellumplot:::.fit_spec_key(a |> labs(title = "A title"))
  ))
})

test_that("an auto legend's probes lay out no date-break fit of their own", {
  p <- vplot(two_months, width = 5, height = 3) |>
    mark_line(x = d, y = v, color = h) |>
    theme(legend.position = "auto")
  placed <- vellumplot:::.resolve_auto_legend(p)
  expect_false(identical(plot_theme(placed)[["legend.position"]], "auto"))
  expect_identical(
    fit_layouts(vellum::as_vellum_scene(p)),
    fit_layouts(vellum::as_vellum_scene(placed))
  )
})

test_that("an animation fits its date breaks to its frozen scales alone", {
  states <- do.call(
    rbind,
    lapply(1:6, function(k) {
      transform(two_months, st = k, v = v * (1 + k / 10))
    })
  )
  base <- vplot(states, width = 5, height = 3) |> mark_line(x = d, y = v)
  anim <- base |> transition_states(st)
  # (as many as the plot of every state drawn once, not one per state)
  expect_lte(
    fit_layouts(animate(anim, nframes = 6)),
    fit_layouts(vellum::as_vellum_scene(base))
  )
})

test_that("the pooled scale of a free date axis is not fitted", {
  days <- data.frame(
    d = rep(as.Date("2000-01-01") + 0:59, 4),
    v = sin(1:240 / 9),
    g = rep(letters[1:4], each = 60)
  )
  days$d[days$g == "b"] <- days$d[days$g == "b"] + 1
  p <- vplot(days, width = 6, height = 4) |>
    mark_line(x = d, y = v) |>
    facet_wrap(~g, scales = "free_x")
  domains <- list()
  fit <- .axis_fit_panel_mm
  local_mocked_bindings(
    .axis_fit_panel_mm = function(
      spec,
      rt,
      horiz,
      ctx = NULL,
      domain = NULL,
      ...
    ) {
      domains[[length(domains) + 1L]] <<- domain
      fit(spec, rt, horiz, ctx, domain, ...)
    }
  )
  b <- suppressWarnings(vellumplot:::.build_panels(p))
  panel_domains <- lapply(b$panels, function(q) q$x_sc$domain)
  expect_gt(length(domains), 0L)
  for (d in domains) {
    expect_true(any(vapply(panel_domains, identical, NA, d)))
  }
})

# A year of dates every third day, and plots of it with a wide y axis and
# a plain one, for the composition refits after the solve.
refit_year <- data.frame(
  d = as.Date("2000-01-01") + seq(0, 360, by = 3),
  v = cos(seq(0, 360, by = 3) / 40)
)

# The x labels under each panel of scene `s` whose name matches `cell`
# (one list per panel: labels, their left and right edges, px) and the
# panels' widths (mm).
refit_x_labels <- function(s, cell) {
  pn <- vellum::vl_scene_model(s)$panels
  pn <- pn[grepl(cell, pn$name), , drop = FALSE]
  tx <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
  tx <- tx[tx$kind == "text" & !is.na(tx$label), ]
  mid <- (tx$x0 + tx$x1) / 2
  lapply(seq_len(nrow(pn)), function(j) {
    on <- tx$y0 >= pn$y1[j] &
      tx$y0 <= pn$y1[j] + 14 &
      mid >= pn$x0[j] - 1 &
      mid <= pn$x1[j] + 1
    l <- tx[on, , drop = FALSE]
    l <- l[order(l$x0), , drop = FALSE]
    list(
      n = nrow(l),
      x0 = l$x0,
      x1 = l$x1,
      w = (pn$x1[j] - pn$x0[j]) / 96 * 25.4
    )
  })
}

test_that("a date cell whose drawn panel holds denser breaks than its fit draws them, as a lone plot of that panel does", {
  skip_on_cran()
  wide <- vplot(refit_year) |> mark_line(x = d, y = v * 1e5)
  plain <- vplot(refit_year) |> mark_line(x = d, y = v)
  holds <- vellumplot:::.comp_fit_holds
  # the composition at width `w`, and whether the plain cell was built
  # again after the solve and that solve stood
  at <- function(w) {
    kept <- FALSE
    local_mocked_bindings(.comp_fit_holds = function(build, drawn) {
      r <- holds(build, drawn)
      kept <<- kept || (r && identical(build$spec, plain))
      r
    })
    s <- suppressWarnings(vellum::as_vellum_scene(
      hconcat(wide, plain, width = w, height = 3)
    ))
    list(s = s, kept = kept)
  }
  count <- function(s) refit_x_labels(s, "^cell-2-panel-1-1$")[[1]]$n
  # The refit runs near a width where the plain cell's breaks change,
  # which this machine's font metrics place: found on a coarse sweep,
  # then searched finely around each change.
  coarse <- seq(5.5, 7.5, by = 0.1)
  n <- vapply(coarse, function(w) count(at(w)$s), 1L)
  fine <- unique(unlist(lapply(which(diff(n) != 0), function(j) {
    seq(coarse[j] - 0.1, coarse[j + 1] + 0.1, by = 0.01)
  })))
  expect_gt(length(fine), 0L)
  stood <- 0L
  first_fit <- function(w) {
    local_mocked_bindings(.comp_fit_drawn = function(build, drawn) NULL)
    count(suppressWarnings(vellum::as_vellum_scene(
      hconcat(wide, plain, width = w, height = 3)
    )))
  }
  for (w in fine) {
    r <- at(w)
    if (!r$kept) {
      next
    }
    stood <- stood + 1L
    # the plain cell, built again for its drawn panel, draws denser breaks
    # than its first fit gave it there, and none of them collide
    got <- refit_x_labels(r$s, "^cell-2-panel-1-1$")[[1]]
    expect_gt(got$n, first_fit(w), label = paste("labels at", w, "in"))
    if (got$n > 1L) {
      expect_true(all(got$x0[-1] - got$x1[-got$n] >= 0), info = paste(w))
    }
  }
  # near a width where its breaks change, a rebuild stands somewhere
  expect_gt(stood, 0L)
})

test_that("a faceted date cell is asked about one panel's length, so its labels do not collide", {
  skip_on_cran()
  yr3 <- rbind(
    transform(refit_year, g = "a"),
    transform(refit_year, g = "b"),
    transform(refit_year, g = "c")
  )
  wide <- vplot(refit_year) |> mark_line(x = d, y = v * 1e5)
  fw <- function(...) {
    vplot(yr3) |> mark_line(x = d, y = v) |> facet_wrap(~g, ...)
  }
  cases <- list(
    list(fw(ncol = 3), 6),
    list(fw(ncol = 2), 7),
    # a faceted cell whose panels collapse beside a plain one
    list(fw(ncol = 1), 6)
  )
  for (j in seq_along(cases)) {
    cs <- cases[[j]]
    info <- paste("case", j, "at", cs[[2]], "in")
    s <- suppressWarnings(vellum::as_vellum_scene(
      hconcat(wide, cs[[1]], width = cs[[2]], height = 3)
    ))
    panels <- refit_x_labels(s, "^cell-2-panel-")
    for (p in panels) {
      if (p$n > 1L) {
        expect_true(all(p$x0[-1] - p$x1[-p$n] >= 0), info = info)
      }
    }
  }
  # a 3-column wrap draws the labels a lone wrap with panels that wide does
  s <- suppressWarnings(vellum::as_vellum_scene(
    hconcat(wide, fw(ncol = 3), width = 6, height = 3)
  ))
  first <- refit_x_labels(s, "^cell-2-panel-1-1$")[[1]]
  q <- fw(ncol = 3)
  want <- local({
    w <- first$w * 3 / 25.4 + 1.5
    for (it in 1:6) {
      q@width <- w
      q@height <- 3
      r <- refit_x_labels(
        suppressWarnings(vellum::as_vellum_scene(q)),
        "^panel-1-1$"
      )[[1]]
      if (abs(r$w - first$w) < 0.05) {
        break
      }
      w <- w + 3 * (first$w - r$w) / 25.4
    }
    expect_lt(abs(r$w - first$w), 0.05)
    r$n
  })
  expect_identical(first$n, want)
})

test_that("a date cell's fit asks for other breaks on a drawn panel past its threshold, and they hold only on a panel that long", {
  wide <- vplot(refit_year) |> mark_line(x = d, y = v * 1e5)
  plain <- vplot(refit_year) |> mark_line(x = d, y = v)
  # the plain cell's build as the composition asks about it
  seen <- NULL
  asked <- vellumplot:::.comp_fit_drawn
  local_mocked_bindings(.comp_fit_drawn = function(build, drawn) {
    if (identical(build$spec, plain)) {
      seen <<- list(build = build, drawn = drawn)
    }
    asked(build, drawn)
  })
  suppressWarnings(vellum::as_vellum_scene(
    hconcat(wide, plain, width = 6, height = 3)
  ))
  expect_false(is.null(seen))
  b <- seen$build
  p <- b$ctx$fit_read$picks$x
  prev <- vellumplot:::.ctx_bind(b$ctx)
  fitted <- p$panel()
  # the least extra length (mm) on which its fit picks other breaks
  step <- seq(0.5, 60, by = 0.25)
  changes <- vapply(
    step,
    function(d) {
      !identical(as.numeric(p$again(c(d, 0))$breaks), as.numeric(p$breaks))
    },
    NA
  )
  vellumplot:::.ctx_bind(prev)
  expect_true(any(changes))
  past <- step[which(changes)[1]]
  drawn <- seen$drawn
  # a drawn panel just past that length asks for a shift of its excess,
  # one short of it asks for none
  d <- .comp_fit_drawn(b, replace(drawn, 1, fitted + past + 0.1))
  expect_false(is.null(d))
  expect_near(d[[1]], past + 0.1, 0.01)
  expect_null(.comp_fit_drawn(b, replace(drawn, 1, fitted + 0.25)))
  # its breaks hold on a panel as long as the one it was fitted to, not
  # on one a millimetre shorter
  expect_true(.comp_fit_holds(b, replace(drawn, 1, fitted)))
  expect_false(.comp_fit_holds(b, replace(drawn, 1, fitted - 1)))
})

test_that("a date cell asked again after the solve is drawn from its rebuild when that solve stands", {
  wide <- vplot(refit_year) |> mark_line(x = d, y = v * 1e5)
  plain <- vplot(refit_year) |> mark_line(x = d, y = v)
  comp <- hconcat(wide, plain, width = 6, height = 3)
  count <- function(s) refit_x_labels(s, "^cell-2-panel-1-1$")[[1]]$n
  as_fitted <- count(suppressWarnings(vellum::as_vellum_scene(comp)))
  # the plain cell told that its panel is far longer than its fit's
  shifted <- function(stands) {
    local_mocked_bindings(
      .comp_fit_drawn = function(build, drawn) {
        if (identical(build$spec, plain)) c(40, 0)
      },
      .comp_fit_holds = function(build, drawn) stands
    )
    count(suppressWarnings(vellum::as_vellum_scene(comp)))
  }
  # rebuilt for a longer panel, it draws denser breaks when the second
  # solve stands, and its first breaks when it does not
  expect_gt(shifted(TRUE), as_fitted)
  expect_identical(shifted(FALSE), as_fitted)
})

test_that("a date cell's rebuild after the solve warns with the solve that stands", {
  ctx <- list(overrun = NULL)
  run <- function(plans) {
    warning(paste("solve of", plans[[1]]$tag))
    list(glo = list(map = list(list())), m = c(0, 0, 0, 0), plans = plans)
  }
  redo <- function(drawn) {
    warning("only the rebuild")
    structure(list(list(tag = "rebuild", build = NULL)), again = 1L)
  }
  warned <- function(stands) {
    local_mocked_bindings(
      .comp_null_mm = function(...) c(w = 1, h = 1),
      .comp_grid_mm = function(...) NULL,
      .comp_cell_panel_mm = function(...) c(w = 10, h = 10),
      .comp_refit_panel_one = function(...) TRUE,
      .comp_fit_holds = function(build, drawn) stands
    )
    got <- character()
    out <- withCallingHandlers(
      .comp_solve_refit(run, list(list(tag = "first")), redo, c(6, 3), ctx),
      warning = function(w) {
        got <<- c(got, conditionMessage(w))
        invokeRestart("muffleWarning")
      }
    )
    list(got = got, tag = out$plans[[1]]$tag)
  }
  second <- warned(TRUE)
  expect_identical(second$tag, "rebuild")
  expect_identical(second$got, c("only the rebuild", "solve of rebuild"))
  first <- warned(FALSE)
  expect_identical(first$tag, "first")
  expect_identical(first$got, "solve of first")
})

test_that("a date cell built again after the solve warns only for what its first build did not", {
  year <- data.frame(
    d = as.Date("2000-01-01") + seq(0, 360, by = 3),
    v = c(NA, cos(seq(3, 360, by = 3) / 40))
  )
  wide <- vplot(year) |> mark_line(x = d, y = v * 1e5)
  plain <- vplot(year) |> mark_line(x = d, y = v)
  got <- character()
  withCallingHandlers(
    vellum::as_vellum_scene(hconcat(wide, plain, width = 6.5, height = 3)),
    warning = function(w) {
      got <<- c(got, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  # each cell's removed row is reported once, however often it is built
  expect_length(grep("^Removed", got), 2L)
})

test_that("a faceted date cell beside plain cells picks its breaks for the panel it draws", {
  skip_on_cran()
  yr3 <- rbind(
    transform(refit_year, g = "a"),
    transform(refit_year, g = "b"),
    transform(refit_year, g = "c")
  )
  plain <- vplot(refit_year) |> mark_line(x = d, y = v)
  faceted <- list(
    wrap = vplot(yr3) |> mark_line(x = d, y = v) |> facet_wrap(~g, nrow = 1),
    grid = vplot(yr3) |> mark_line(x = d, y = v) |> facet_grid(cols = vars(g))
  )
  solve_refit <- vellumplot:::.comp_solve_refit
  checked <- 0L
  for (kind in names(faceted)) {
    fc <- faceted[[kind]]
    for (w in seq(5, 9, by = 0.5)) {
      # the plans the composition is drawn from
      final <- NULL
      local_mocked_bindings(
        .comp_solve_refit = function(...) {
          final <<- solve_refit(...)
          final
        }
      )
      s <- suppressWarnings(vellum::as_vellum_scene(
        hconcat(plain, plain, fc, width = w, height = 3)
      ))
      expect_false(is.null(final))
      pn <- drawn_panels(s)
      pn <- pn[grepl("^cell-3-panel-", pn$name), , drop = FALSE]
      drawn <- (pn$x1[1] - pn$x0[1]) / 96 * 25.4
      b <- final$plans[[3]]$build
      p <- b$ctx$fit_read$picks$x
      expect_false(is.null(p))
      prev <- vellumplot:::.ctx_bind(b$ctx)
      fitted <- p$panel()
      breaks_at <- function(len) {
        as.numeric(p$again(c(len - fitted, 0))$breaks)
      }
      # (a width whose breaks change within a millimetre of the drawn
      # panel is left out, so a font's metrics cannot tip it)
      steady <- identical(breaks_at(drawn - 1), breaks_at(drawn + 1))
      at_drawn <- breaks_at(drawn)
      vellumplot:::.ctx_bind(prev)
      if (!steady) {
        next
      }
      checked <- checked + 1L
      # the cell draws the breaks a fit to its drawn panel picks
      expect_identical(
        as.numeric(p$breaks),
        at_drawn,
        info = paste(kind, w, "in")
      )
    }
  }
  expect_gt(checked, 0L)
})

test_that("a faceted date cell with panels sized by their ranges fits its widest panel", {
  skip_on_cran()
  start <- min(refit_year$d)
  ranged <- rbind(
    transform(refit_year, g = "a"),
    transform(refit_year[refit_year$d <= start + 117, ], g = "b"),
    transform(refit_year[refit_year$d <= start + 57, ], g = "c")
  )
  plain <- vplot(refit_year) |> mark_line(x = d, y = v)
  cases <- list(
    x = hconcat(
      plain,
      plain,
      vplot(ranged) |>
        mark_line(x = d, y = v) |>
        facet_grid(cols = vars(g), scales = "free_x", space = "free_x"),
      width = 10,
      height = 3
    ),
    y = vconcat(
      plain,
      plain,
      vplot(ranged) |>
        mark_line(x = v, y = d) |>
        facet_grid(rows = vars(g), scales = "free_y", space = "free_y"),
      width = 4,
      height = 10
    )
  )
  solve_refit <- vellumplot:::.comp_solve_refit
  for (aes in names(cases)) {
    final <- NULL
    local_mocked_bindings(
      .comp_solve_refit = function(...) {
        final <<- solve_refit(...)
        final
      }
    )
    s <- suppressWarnings(vellum::as_vellum_scene(cases[[aes]]))
    pn <- drawn_panels(s)
    pn <- pn[startsWith(pn$name, "cell-3-panel-"), , drop = FALSE]
    len <- if (aes == "x") pn$x1 - pn$x0 else pn$y1 - pn$y0
    # (the panels are drawn by their ranges; the fit measures the longest)
    expect_true(max(len) > 2 * stats::median(len), info = aes)
    drawn <- max(len) / 96 * 25.4
    b <- final$plans[[3]]$build
    p <- b$ctx$fit_read$picks[[aes]]
    expect_false(is.null(p), info = aes)
    prev <- vellumplot:::.ctx_bind(b$ctx)
    fitted <- p$panel()
    d <- c(0, 0)
    d[[p$side]] <- drawn - fitted
    at_drawn <- as.numeric(p$again(d)$breaks)
    vellumplot:::.ctx_bind(prev)
    # the cell draws the breaks a fit to its longest drawn panel picks
    expect_identical(as.numeric(p$breaks), at_drawn, info = aes)
    if (aes == "x") {
      # (rebuilt for the grid's panel: fitted to the panel it draws)
      expect_near(fitted, drawn, 1)
    }
  }
})
