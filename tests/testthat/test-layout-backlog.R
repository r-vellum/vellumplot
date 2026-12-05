# Layout items the post-refactor probe found (VP-281 to VP-288): rotated x
# labels, wrapping composition bands, wrapped collected legends, side
# legends clear of the title bands, equal independent cells, long y titles,
# collapsed aspect-locked panels and polar angle labels.

lb_warnings <- function(expr) {
  msg <- character()
  val <- withCallingHandlers(
    expr,
    warning = function(w) {
      msg <<- c(msg, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  list(value = val, warnings = msg)
}

lb_scene <- function(x) {
  r <- lb_warnings(suppressMessages(vellum::as_vellum_scene(x)))
  attr(r$value, "lb_warnings") <- r$warnings
  r$value
}

# The drawn text of a scene with its page box (px): vellum's resolved nodes.
lb_text <- function(s) {
  nodes <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
  tx <- nodes[nodes$kind == "text", , drop = FALSE]
  tx[!is.na(tx$label) & nzchar(tx$label), , drop = FALSE]
}

lb_panels <- function(s) vellum::scene_model(s)$panels

lb_plan <- function(p, page = NULL) {
  ctx <- .compile_ctx()
  old <- .ctx_bind(ctx)
  on.exit(.ctx_bind(old))
  .plan_solve(.plan_build(p, ctx = ctx), page = page)
}

lb_words <- paste0("Pneu mono ultra ", letters[1:8], " volcano sis")
lb_bars <- function(width = 6, height = 4) {
  d <- data.frame(k = factor(lb_words, levels = lb_words), v = 1:8)
  vplot(d, width = width, height = height) |> mark_bar(x = k, y = v)
}
lb_keys <- function(i, n = 8) {
  d <- data.frame(x = 1:n, y = 1:n, f = factor(paste0(letters[i], 1:n)))
  vplot(d) |> mark_point(x = x, y = y, color = f)
}
lb_cars <- function() {
  vplot(transform(mtcars, cyl_f = factor(cyl))) |>
    mark_point(x = wt, y = mpg, color = cyl_f)
}

test_that("a rotated box's reach above and below its anchor (VP-281)", {
  b <- c(w = 40, h = 4)
  # 90 degrees, end at the anchor, top at the anchor: hangs below it
  d <- .rot_label_drop(b, 90, c("right", "top"))
  expect_equal(d[["top"]], 0)
  expect_equal(d[["bottom"]], 40)
  expect_equal(d[["h"]], 40)
  # anchored at its start, it reaches above
  d <- .rot_label_drop(b, 90, c("left", "top"))
  expect_equal(d[["top"]], 40)
  expect_equal(d[["bottom"]], 0)
  # 45 degrees: the box's height is w sin + h cos
  d <- .rot_label_drop(b, 45, c("right", "top"))
  expect_equal(d[["h"]], (40 + 4) * sin(pi / 4))
  expect_equal(d[["top"]], 0)
})

test_that("long rotated x labels hang from the ticks, clear of the x title (VP-281)", {
  for (el in list(
    element_text(angle = 90, hjust = 1),
    element_text(angle = 45, hjust = 1),
    element_text(angle = 90, hjust = 1, vjust = 0.5)
  )) {
    s <- lb_scene(lb_bars() |> theme(axis.text.x = el) |> labs(x = "Xname"))
    tx <- lb_text(s)
    lab <- tx[grepl("ultra", tx$label), ]
    title <- tx[tx$label == "Xname", ]
    pan <- lb_panels(s)
    bottom <- pan$py1[pan$name == "panel-1-1"]
    # the labels start just below the panel, where unrotated ones do (they
    # sat a fifth of the tall row lower before), and end above the title
    expect_lt(min(lab$y0) - bottom, 8)
    expect_lte(max(lab$y1), min(title$y0) + 0.5)
    # and stay on the page
    expect_gte(min(lab$x0), -0.5)
  }
  # unrotated labels are unchanged by the rotated placement
  s0 <- lb_scene(lb_bars() |> labs(x = "Xname"))
  tx <- lb_text(s0)
  pan <- lb_panels(s0)
  expect_lt(
    min(tx$y0[grepl("ultra", tx$label)]) - pan$py1[pan$name == "panel-1-1"],
    8
  )
})

test_that("rotated secondary x labels sit on the panel (VP-281)", {
  p <- lb_bars() |>
    theme(axis.text.x = element_text(angle = 90, hjust = 0)) |>
    mark_point(x = k, y = v)
  lab <- function(b) paste("a long tick label", b)
  q <- vplot(mtcars, width = 6, height = 4) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(labels = lab, sec.axis = dup_axis(labels = lab)) |>
    theme(axis.text.x = element_text(angle = 90))
  s <- lb_scene(q)
  tx <- lb_text(s)
  pan <- lb_panels(s)
  top <- pan$py0[pan$name == "panel-1-1"]
  above <- tx[grepl("long tick", tx$label) & tx$y1 <= top + 0.5, ]
  expect_gt(nrow(above), 0L)
  # the top labels end just above the panel
  expect_lt(top - max(above$y1), 8)
  expect_gte(min(above$y0), -0.5)
})

test_that("composition figure bands and cell titles wrap to their width (VP-282)", {
  lt <- "A very long figure title that cannot fit on one line of this narrow figure"
  pq <- vplot(mtcars) |> mark_point(x = hp, y = qsec)
  pt <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  widths <- list()
  real <- .draw_band
  local_mocked_bindings(
    .draw_band = function(scene, row, ncol, text, el, default_hjust, ...) {
      widths[[length(widths) + 1L]] <<- list(text = text, ...)
      real(scene, row, ncol, text, el, default_hjust, ...)
    }
  )
  # aligned and independent figure bands, each 3 in wide: they wrap to the
  # figure less its margins
  m <- rep_len(.resolve_theme(.theme_default())[["plot.margin"]], 4L)
  inner <- 3 * 25.4 - m[2] - m[4]
  for (comp in list(
    hconcat(pt, pq, width = 3, height = 3),
    concat(pt, pq, design = list(area(1, 1), area(1, 2)), width = 3, height = 3)
  )) {
    widths <- list()
    lb_scene(compose_annotation(comp, title = lt, caption = "a caption"))
    bw <- widths[[which(vapply(widths, `[[`, "", "text") == lt)]][[2]]
    expect_equal(bw, inner, tolerance = 1e-6)
  }
  # a cell's own title wraps to its column, narrower than the figure
  widths <- list()
  lb_scene(hconcat(pt |> labs(title = lt), pq, width = 4.5, height = 3))
  bw <- widths[[which(vapply(widths, `[[`, "", "text") == lt)]][[2]]
  expect_true(is.finite(bw))
  expect_lt(bw, inner * 4.5 / 3 / 2 + 10)
})

test_that("a collected bottom legend wider than the figure wraps into rows (VP-283)", {
  for (comp in list(
    hconcat(
      lb_keys(1),
      lb_keys(2),
      guides = "collect",
      width = 5,
      height = 2.4
    ),
    concat(
      lb_keys(1),
      lb_keys(2),
      design = list(area(1, 1), area(1, 2)),
      guides = "collect",
      width = 5,
      height = 2.5
    )
  )) {
    s <- lb_scene(comp |> theme(legend.position = "bottom"))
    pan <- lb_panels(s)
    lg <- pan[pan$name == "legend", ]
    # on the page (it ran off both edges before), and two rows tall
    expect_gte(lg$x0, -0.5)
    expect_lte(lg$x1, 5 * 96 + 0.5)
    tx <- lb_text(s)
    ys <- unique(round(tx$y0[tx$label %in% c("a1", "b1")]))
    expect_length(ys, 2L)
  }
  # a lone plot's bottom legend of several guides wraps the same way
  p <- vplot(mtcars, width = 2.5, height = 3) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), shape = factor(gear)) |>
    theme(legend.position = "bottom")
  s <- lb_scene(p)
  lg <- lb_panels(s)
  lg <- lg[lg$name == "legend", ]
  expect_gte(lg$x0, -0.5)
  expect_lte(lg$x1, 2.5 * 96 + 0.5)
  tx <- lb_text(s)
  expect_gt(
    min(tx$y0[tx$label == "factor(gear)"]),
    max(tx$y1[tx$label == "factor(cyl)"]) - 0.5
  )
  # a legend that fits keeps one row
  expect_length(
    .legend_rows(list(1, 2), list(spacing = 1), Inf),
    1L
  )
})

test_that("a side legend taller than the panels stays out of the title band (VP-284)", {
  p <- lb_cars() |>
    labs(title = "Right aligned title") |>
    theme(plot.title = element_text(hjust = 1))
  p@width <- 4
  p@height <- 1.5
  pl <- lb_plan(p)
  # the title band steps off the legend column and wraps to what is left
  expect_identical(pl$lay$band_ncol, pl$lay$ncol_total - 1L)
  expect_lt(pl$lay$band_w, 4 * 25.4 - 10)
  s <- lb_scene(p)
  tx <- lb_text(s)
  title <- tx[tx$label == "Right aligned title", ]
  lg <- lb_panels(s)
  lg <- lg[lg$name == "legend", ]
  expect_lte(title$x1, lg$px0 + 0.5)
  # two guides wrap into columns clear of the title band instead
  q <- vplot(mtcars, width = 4, height = 2) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), shape = factor(gear)) |>
    labs(title = "Qtitle") |>
    theme(plot.title = element_text(hjust = 1))
  pl <- lb_plan(q)
  expect_null(pl$lay$band_ncol)
  expect_lt(
    pl$lay$legend_side_avail_h[["right"]],
    pl$lay$legend_avail_h
  )
  # a left-aligned title that does not reach the legend's column leaves it
  # alone
  q2 <- vplot(mtcars, width = 4, height = 2) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), shape = factor(gear)) |>
    labs(title = "Qtitle")
  pl <- lb_plan(q2)
  expect_identical(
    pl$lay$legend_side_avail_h[["right"]],
    pl$lay$legend_avail_h
  )
  # a roomy plot keeps the bands across the whole width
  r <- lb_cars() |> labs(title = "Qtitle")
  r@width <- 5
  r@height <- 4
  expect_null(lb_plan(r)$lay$band_ncol)
})

test_that("identical independent cells beside a collected legend get identical panels (VP-285)", {
  des <- list(area(1, 1), area(1, 2), area(1, 3))
  for (w in c(6, 2.5)) {
    s <- lb_scene(concat(
      lb_cars(),
      lb_cars(),
      lb_cars(),
      design = des,
      width = w,
      height = 3
    ))
    pan <- lb_panels(s)
    pan <- pan[grepl("panel-1-1$", pan$name), ]
    expect_equal(nrow(pan), 3L)
    expect_equal(
      max(pan$px1 - pan$px0) - min(pan$px1 - pan$px0),
      0,
      tolerance = 0.01
    )
  }
  # the legend stays `panel.spacing` from the last panel, drawn over the
  # last cell's margin; on the left too
  s <- lb_scene(
    concat(lb_cars(), lb_cars(), design = des[1:2], width = 5, height = 3) |>
      theme(legend.position = "left")
  )
  pan <- lb_panels(s)
  cells <- pan[grepl("panel-1-1$", pan$name), ]
  expect_equal(
    cells$px1[1] - cells$px0[1],
    cells$px1[2] - cells$px0[2],
    tolerance = 0.01
  )
})

test_that("leaving out a long y title keeps the secondary axis's title (VP-286)", {
  p <- vplot(mtcars, width = 4, height = 1.8) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(sec.axis = sec_axis(~ . * 2, name = "SECNAME")) |>
    labs(y = "Fuel economy in miles per US gallon")
  s <- lb_scene(p)
  expect_match(attr(s, "lb_warnings"), "left out the y-axis title\\.")
  tx <- lb_text(s)$label
  expect_true("SECNAME" %in% tx)
  expect_false(any(grepl("Fuel economy", tx)))
  # in an aligned composition only that cell's title goes, and the warning
  # names one title
  q <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  s <- lb_scene(concat(p, q, ncol = 2, width = 6, height = 1.8))
  expect_match(attr(s, "lb_warnings"), "left out the cell y-axis title\\.")
  tx <- lb_text(s)$label
  expect_true(all(c("SECNAME", "mpg") %in% tx))
  expect_false(any(grepl("Fuel economy", tx)))
})

test_that("a nested composition beside a collected legend stays aligned with the plot cells (VP-285)", {
  inner <- concat(lb_cars(), lb_cars(), ncol = 2) |>
    compose_annotation(title = "By cylinders")
  edge <- function(x, side) {
    pan <- lb_panels(lb_scene(x))
    pan <- pan[grepl("panel-1-1$", pan$name), ]
    pan[[side]]
  }
  # stacked: the nested composition and the plot below end at one x
  px1 <- edge(concat(inner, lb_cars(), ncol = 1, width = 7, height = 6), "px1")
  expect_equal(px1[[2]], px1[[3]], tolerance = 0.01)
  px0 <- edge(
    concat(inner, lb_cars(), ncol = 1, width = 7, height = 6) |>
      theme(legend.position = "left"),
    "px0"
  )
  expect_equal(px0[[1]], px0[[3]], tolerance = 0.01)
  # side by side: the nested composition next to the legend keeps the panel
  # width of the plot cell
  des <- list(area(1, 1), area(1, 2))
  for (x in list(
    concat(lb_cars(), vconcat(lb_cars(), lb_cars()), design = des),
    concat(vconcat(lb_cars(), lb_cars()), lb_cars(), design = des)
  )) {
    x@width <- 6
    x@height <- 3.5
    pan <- lb_panels(lb_scene(x))
    pan <- pan[grepl("panel-1-1$", pan$name), ]
    w <- pan$px1 - pan$px0
    expect_equal(max(w) - min(w), 0, tolerance = 0.01)
  }
})

test_that("a y title longer than the panels wraps or is left out (VP-286)", {
  # two lines fit: it wraps to the panel height
  p <- lb_cars() |> labs(y = "miles per gallon of fuel")
  p@width <- 4
  p@height <- 2.2
  r <- lb_warnings(lb_plan(p))
  expect_true(is.finite(r$value$lay$ytitle_wrap_mm))
  expect_length(r$warnings, 0L)
  s <- lb_scene(p)
  tx <- lb_text(s)
  yt <- tx[grepl("gallon", tx$label), ]
  pan <- lb_panels(s)
  pn <- pan[pan$name == "panel-1-1", ]
  expect_gte(min(yt$y0), pn$py0 - 0.5)
  expect_lte(max(yt$y1), pn$py1 + 0.5)
  # far too long: left out, and said so
  q <- lb_cars() |>
    labs(y = "a very long y axis title that is longer than the panel")
  q@width <- 4
  q@height <- 1.6
  w <- lb_warnings(lb_plan(q))$warnings
  expect_match(w, "left out the y-axis title", all = FALSE)
  expect_match(w, "Not enough height", all = FALSE)
  # in an aligned composition only the cell whose title is too long loses it
  comp <- vconcat(
    lb_cars() |> labs(title = "TA"),
    vplot(mtcars) |>
      mark_point(x = hp, y = qsec) |>
      labs(title = "TB", y = "a much longer y title"),
    width = 6,
    height = 3
  )
  s <- lb_scene(comp)
  tx <- lb_text(s)
  expect_true("mpg" %in% tx$label)
  expect_false("a much longer y title" %in% tx$label)
  expect_match(attr(s, "lb_warnings"), "y-axis title", all = FALSE)
  # a title that fits is left alone
  ok <- lb_cars()
  ok@width <- 5
  ok@height <- 4
  expect_true(is.na(lb_plan(ok)$lay$ytitle_wrap_mm))
})

test_that("an aspect-locked panel that would collapse frees rows or warns (VP-287)", {
  # the extent of an aspect-locked panel follows the binding direction
  tk <- data.frame(
    id = c("axis", "panel-col", "title", "panel-row"),
    dir = c("col", "col", "row", "row"),
    index = c(1L, 2L, 1L, 2L),
    mm = c(10, NA, 30, NA),
    null = c(0, 1, 0, 6)
  )
  free <- .panel_extent(tk, c(w = 100, h = 40))
  expect_equal(free[["w"]], 90)
  expect_equal(free[["h"]], 10)
  attr(tk, "respect") <- TRUE
  locked <- .panel_extent(tk, c(w = 100, h = 40))
  # one null is 10/6 mm down: the panel is 10/6 mm wide
  expect_equal(locked[["h"]], 10 / 6)
  expect_true(.panel_short(locked[["h"]]))
  expect_false(.panel_short(locked[["w"]]))
  p <- lb_cars() |> coord_fixed() |> labs(title = "T")
  p@width <- 5
  p@height <- 1.4
  w <- lb_warnings(lb_plan(p))$warnings
  # (the panel is locked 6:1, so the height drops are skipped, VP-346; its x
  # tick labels may thin away, which reports width)
  expect_match(w, "Not enough (height|width)", all = FALSE)
  expect_match(w, "almost no room", all = FALSE)
  # a roomy coord_fixed plot drops nothing
  q <- lb_cars() |> coord_fixed()
  q@width <- 5
  q@height <- 5
  expect_length(lb_warnings(lb_plan(q))$warnings, 0L)
})

test_that("polar angle labels get room on a small panel, or go (VP-288)", {
  co <- CoordSpec(kind = "polar", theta = "x")
  b <- .build_panels(vplot(mtcars) |> mark_point(x = hp, y = qsec))
  rt <- .resolve_theme(.theme_default())
  big <- .polar_ctx(co, b$scales$x, b$scales$y, rt, c(w = 80, h = 80))
  expect_identical(c(big$rmax, big$rlab), c(0.8, 0.92))
  small <- .polar_ctx(co, b$scales$x, b$scales$y, rt, c(w = 25, h = 25))
  expect_lt(small$rlab, 0.92)
  expect_lt(small$rmax, small$rlab)
  expect_false(small$rim_drop)
  expect_true(
    .polar_ctx(co, b$scales$x, b$scales$y, rt, c(w = 10, h = 10))$rim_drop
  )
  # the labels keep inside the panel: a plot drawn as a 40 x 40 mm mark
  host <- vplot(mtcars, width = 6, height = 4) |>
    mark_point(x = wt, y = mpg) |>
    annotate(
      "grob",
      x = 3.5,
      y = 27,
      grob = vplot(mtcars) |> mark_point(x = hp, y = qsec) |> coord_polar(),
      width = 40,
      height = 40
    )
  s <- lb_scene(host)
  tx <- lb_text(s)
  t100 <- tx[tx$label == "100", ]
  expect_gt(nrow(t100), 0L)
  expect_true(all(t100$x1 <= t100$clip_x1 + 0.5))
  # too small even pulled in: left out, and said so
  tiny <- vplot(mtcars, width = 1, height = 1) |>
    mark_point(x = wt, y = mpg) |>
    coord_polar() |>
    labs(title = "Qtitle")
  w <- attr(lb_scene(tiny), "lb_warnings")
  expect_match(w, "left out the angle (and radius )?labels", all = FALSE)
})
