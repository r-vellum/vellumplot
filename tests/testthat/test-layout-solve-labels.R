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
  expect_match(w, "Not enough height", all = FALSE)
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

# Layout follow-ups of the post-refactor probe (sprint 125): a lone legend
# guide that wraps its keys, justified legend rows, a collected legend in an
# aligned composition's drop order, rich / CJK / over-long titles, secondary
# y titles, x titles in narrow boxes, rotated y labels, moved facet_wrap
# axes, tick thinning at every width, secondary labels given back alone,
# nested cells in band drops, the overrun warning's grouping and header,
# aspect-locked drops, and polar labels.

lf_warnings <- function(expr) {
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

lf_scene <- function(x) {
  r <- lf_warnings(suppressMessages(vellum::as_vellum_scene(x)))
  attr(r$value, "lf_warnings") <- r$warnings
  r$value
}

lf_ws <- function(s) attr(s, "lf_warnings")

# The drawn text of a scene with its page box (px): vellum's resolved nodes.
lf_text <- function(s) {
  nodes <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
  tx <- nodes[nodes$kind == "text", , drop = FALSE]
  tx[!is.na(tx$label) & nzchar(tx$label), , drop = FALSE]
}

lf_panels <- function(s) vellum::scene_model(s)$panels

lf_plan <- function(p, page = NULL) {
  ctx <- .compile_ctx()
  old <- .ctx_bind(ctx)
  on.exit(.ctx_bind(old))
  .plan_solve(.plan_build(p, ctx = ctx), page = page)
}

# text drawn past the page (px; 96 px to the inch)
lf_off_page <- function(s, w, h) {
  tx <- lf_text(s)
  tx$label[tx$x0 < -1 | tx$y0 < -1 | tx$x1 > w * 96 + 1 | tx$y1 > h * 96 + 1]
}

# --- text wrapping ------------------------------------------------------------

test_that("md() titles, spaceless CJK and over-long words wrap (VP-342)", {
  p <- vplot(mtcars, width = 3, height = 3) |> mark_point(x = wt, y = mpg)
  titles <- list(
    vellum::md("a **rich** title that is *long enough* to wrap twice or more"),
    "这是一个很长的中文标题没有空格应该换行显示才对的吧这是一个很长的",
    "Pneumonoultramicroscopicsilicovolcanoconiosisxxxxxxxxxx and more"
  )
  for (t in titles) {
    pl <- lf_plan(p |> labs(title = t))
    s <- lf_scene(p |> labs(title = t))
    expect_length(lf_off_page(s, 3, 3), 0L)
    tx <- lf_text(s)
    title <- tx[tx$y0 < 60 & !tx$label %in% c("wt", "mpg"), ]
    expect_lte(max(title$x1), 3 * 96 + 0.5)
    # more than one line tall
    expect_gt(max(title$y1) - min(title$y0), 20)
  }
  rt <- .resolve_theme(.theme_default())
  el <- rt[["plot.title"]]
  # plain text vellum wraps itself is left alone
  expect_identical(
    .prewrap_label("a plain title long enough to wrap", el, 20),
    "a plain title long enough to wrap"
  )
  # a word longer than the line breaks between its characters
  w <- .prewrap_label("Pneumonoultramicroscopic", el, 15)
  expect_match(w, "\n", fixed = TRUE)
  expect_identical(gsub("\n", "", w, fixed = TRUE), "Pneumonoultramicroscopic")
  # CJK breaks between characters, without inserting spaces
  cjk <- "中文标题没有空格应该换行"
  w <- .prewrap_label(cjk, el, 12)
  expect_match(w, "\n", fixed = TRUE)
  expect_identical(gsub("\n", "", w, fixed = TRUE), cjk)
  # a rich label breaks between its runs' words, keeping their styles
  r <- .prewrap_label(vellum::md("one **two three** four five six"), el, 18)
  runs <- attr(r, "runs")
  expect_true(any(vapply(runs, function(x) isTRUE(x$brk), NA)))
  bold <- vapply(runs, function(x) isTRUE(x$bold), NA)
  expect_setequal(
    trimws(vapply(runs[bold], `[[`, "", "text")),
    c("two", "three")
  )
})

test_that("a long secondary y title wraps or is left out like the primary (VP-340)", {
  p <- vplot(mtcars, width = 4, height = 2.4) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(
      sec.axis = dup_axis(name = "A long secondary y title here")
    )
  s <- lf_scene(p)
  expect_length(lf_ws(s), 0L)
  expect_length(lf_off_page(s, 4, 2.4), 0L)
  pl <- lf_plan(p)
  expect_true(is.finite(pl$lay$y2title_wrap_mm))
  # one too long for the panels' height even wrapped is left out, alone
  q <- vplot(mtcars, width = 4, height = 2) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(
      sec.axis = dup_axis(
        name = "A long secondary y title that should wrap on to more lines than three"
      )
    )
  s <- lf_scene(q)
  expect_match(lf_ws(s), "left out the secondary y-axis title")
  expect_match(lf_ws(s), "Not enough height")
  expect_length(lf_off_page(s, 4, 2), 0L)
  # its tick labels stay
  expect_true(all(
    c("20", "30") %in% lf_text(s)$label[duplicated(lf_text(s)$label)]
  ))
})

test_that("an x title wider than a narrow inset wraps or goes (VP-277)", {
  base <- vplot(mtcars, width = 5, height = 4) |> mark_point(x = wt, y = mpg)
  qi <- function(title) {
    vplot(mtcars) |> mark_point(x = hp, y = qsec) |> labs(x = title)
  }
  # a title a little too long wraps inside the inset (short words, so it
  # wraps with any font's metrics)
  p <- inset(
    base,
    qi("Gross horse power of the car"),
    left = 0.4,
    bottom = 0.2,
    right = 0.85,
    top = 0.95
  )
  s <- lf_scene(p)
  expect_length(lf_ws(s), 0L)
  pn <- lf_panels(s)
  box <- pn[grepl("inset-1-plot-background", pn$name), ]
  tx <- lf_text(s)
  t <- tx[grepl("^Gross horse", tx$label), ]
  expect_identical(nrow(t), 1L)
  expect_match(t$label, "\n")
  expect_gte(t$x0, box$px0 - 0.5)
  expect_lte(t$x1, box$px1 + 0.5)
  # one far too long for it takes rows the inset's panel cannot spare: the
  # drop step leaves it out
  p <- inset(
    base,
    qi("Gross horsepower of the engine in hp, measured at the flywheel"),
    left = 0.6,
    bottom = 0.6,
    right = 0.85,
    top = 0.95
  )
  s <- lf_scene(p)
  expect_match(lf_ws(s), "inset x-axis title", fixed = TRUE)
  expect_false(any(grepl("flywheel", lf_text(s)$label)))
  # on a small lone plot, a long title wraps on as many lines as it takes,
  # and a word wider than the room breaks, rather than go
  long <- paste(
    "Gross horsepower of the engine measured at the flywheel under",
    "standard test conditions in the lab, in units of hp"
  )
  word <- "Supercalifragilisticexpialidociousness-of-the-engine-in-horsepower"
  for (t in c(long, word)) {
    p <- vplot(mtcars, width = 3, height = 3) |>
      mark_point(x = wt, y = mpg) |>
      labs(x = t)
    s <- lf_scene(p)
    expect_length(lf_ws(s), 0L)
    tx <- lf_text(s)
    t <- tx[grepl("^(Gross|Super)", tx$label), ]
    expect_identical(nrow(t), 1L)
    expect_match(t$label, "\n")
    expect_length(lf_off_page(s, 3, 3), 0L)
  }
})

# --- axes and facets ----------------------------------------------------------

test_that("rotated y tick labels hang from the ticks (VP-338)", {
  b <- c(w = 40, h = 4)
  r <- .rot_label_reach(b, 0, c("right", "centre"))
  expect_equal(r[["right"]], 0)
  expect_equal(r[["left"]], 40)
  r <- .rot_label_reach(b, 45, c("left", "bottom"))
  expect_equal(r[["right"]], 40 * cos(pi / 4))
  d <- data.frame(
    k = factor(c("short", "a much longer label", "mid label")),
    v = 1:3
  )
  for (hj in c(0, 0.5, 1)) {
    # (points in the middle of the panel only, so its left edge is clear)
    p <- vplot(d, width = 4, height = 3) |>
      mark_point(x = v, y = k) |>
      scale_x_continuous(limits = c(-2, 6)) |>
      theme(axis.text.y = element_text(angle = 45, hjust = hj))
    s <- lf_scene(p)
    pn <- lf_panels(s)
    pn <- pn[pn$name == "panel-1-1", ]
    # rendered: no label's ink reaches into the panel (before, a label
    # anchored at its start ran into it)
    png <- png::readPNG(vellum::scene_png(s))
    x0 <- floor(pn$px0) + 2
    strip <- png[seq(ceiling(pn$py0), floor(pn$py1)), seq(x0, x0 + 8), 1]
    # (the ticks reach a pixel row each: 0.008; a label there, 0.05)
    expect_lt(mean(strip < 0.6), 0.02, label = paste("hjust", hj))
  }
})

test_that("a facet_wrap row's secondary y axis sits beside its last panel (VP-276)", {
  p <- vplot(mtcars, width = 5, height = 4) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(sec.axis = dup_axis()) |>
    facet_wrap(~cyl)
  s <- lf_scene(p)
  pn <- lf_panels(s)
  p21 <- pn[pn$name == "panel-2-1", ]
  p12 <- pn[pn$name == "panel-1-2", ]
  tx <- lf_text(s)
  row2 <- tx[tx$label == "20" & tx$y0 > p21$py0 & tx$y1 < p21$py1, ]
  # the primary axis left of the panel, the secondary right of it
  expect_identical(nrow(row2), 2L)
  sec <- row2[which.max(row2$x0), ]
  expect_lt(sec$x0, p12$px0)
  expect_gte(sec$x0, p21$px1)
})

test_that("an aligned cell's moved facet_wrap axis takes the merged row's height (VP-271)", {
  # (the cell's own x label row is 5 mm; the merged grid's, 12 mm)
  lay <- list(
    xlabels_row = 3L,
    panel_row = 2L,
    heights = vellum::vl_unit(c(10, 20, 5), "mm"),
    widths = vellum::vl_unit(c(10, 20), "mm"),
    y2labels_col = NA_integer_
  )
  gm <- list(rmap = c(1L, 2L, 4L), cmap = c(1L, 2L))
  merged <- vellum::vl_unit(c(10, 20, 1, 12), "mm")
  placed <- .comp_placed_lay(lay, gm, merged)
  # the merged row (12 mm, a neighbour's taller labels), not the cell's 5 mm
  expect_equal(vellum::vl_convert(placed$xlabels_unit, "mm"), 12)
  expect_equal(
    vellum::vl_convert(.comp_placed_lay(lay, gm)$xlabels_unit, "mm"),
    5
  )
  # drawn: an aligned composition with an incomplete facet_wrap cell
  a <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~cyl, ncol = 2)
  comp <- hconcat(a, a, width = 7, height = 5)
  expect_true(.comp_alignable(comp))
  s <- lf_scene(comp)
  expect_true("cell-1-panel-2-1" %in% lf_panels(s)$name)
})

test_that("tick labels that collide thin at every width (VP-273)", {
  # a y axis whose labels need about twice the panel's height: before,
  # labels needing less than four times the panel overprinted
  sc <- list(
    breaks = c(10, 15, 20, 25, 30, 35),
    labels = c("10", "15", "20", "25", "30", "35"),
    domain = c(9, 36)
  )
  el <- .resolve_theme(.theme_default())[["axis.text.y"]]
  keep <- .axis_keep(sc, el, 0, 8, "y", short_mm = 8)
  expect_false(is.null(keep))
  expect_true(any(keep) && !all(keep))
  # labels that fit are all kept (NULL)
  expect_null(.axis_keep(sc, el, 0, 80, "y", short_mm = 80))
  # drawn: the kept labels of a squeezed facet do not overlap
  p <- vplot(mtcars, width = 3, height = 2.4) |>
    mark_point(x = wt, y = mpg) |>
    facet_grid(cyl ~ am)
  s <- lf_scene(p)
  tx <- lf_text(s)
  pn <- lf_panels(s)
  p11 <- pn[pn$name == "panel-1-1", ]
  ylab <- tx[
    tx$x1 <= p11$px0 + 1 &
      tx$y0 >= p11$py0 - 6 &
      tx$y1 <= p11$py1 + 6 &
      grepl("^[0-9]+$", tx$label),
  ]
  ylab <- ylab[order(ylab$y0), ]
  if (nrow(ylab) > 1L) {
    expect_true(all(ylab$y0[-1] >= ylab$y1[-nrow(ylab)] - 0.5))
  }
})

test_that("a secondary axis whose labels thin away keeps its title (VP-280)", {
  lab <- function(b) paste0("label_without_spaces_", b)
  p <- vplot(mtcars, width = 1.3, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(
      labels = lab,
      sec.axis = sec_axis(~ . * 2, name = "twice", labels = lab)
    )
  s <- lf_scene(p)
  expect_match(lf_ws(s), "secondary x tick labels", fixed = TRUE)
  expect_false(grepl("secondary x axis", lf_ws(s), fixed = TRUE))
  tx <- lf_text(s)
  expect_true("twice" %in% tx$label)
  expect_false(any(grepl("label_without_spaces_", tx$label)))
  pl <- suppressWarnings(lf_plan(p))
  expect_true("x_sec_labels" %in% pl$dropped)
  expect_true(isTRUE(pl$hshared$sec$labels_gone))
})

# --- polar --------------------------------------------------------------------

test_that("a small polar inset warns and leaves out its labels (VP-341)", {
  base <- vplot(mtcars, width = 5, height = 4) |> mark_point(x = wt, y = mpg)
  p <- inset(
    base,
    vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_polar(),
    left = 0.7,
    bottom = 0.7,
    right = 0.9,
    top = 0.9
  )
  w <- lf_ws(lf_scene(p))
  expect_match(w, "inset angle and radius labels", all = FALSE)
  # one whose box leaves the panel no room at all warns too: it was an
  # empty box without a word
  p <- inset(
    base,
    vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_polar(),
    left = 0.8,
    bottom = 0.8,
    right = 0.9,
    top = 0.9
  )
  w <- lf_ws(lf_scene(p))
  expect_match(w, "inset angle and radius labels", all = FALSE)
  expect_match(w, "almost no room", all = FALSE)
})

test_that("polar radius labels thin on a small panel (VP-344)", {
  p <- vplot(mtcars, width = 1.4, height = 1.4) |>
    mark_point(x = wt, y = mpg) |>
    coord_polar()
  s <- lf_scene(p)
  tx <- lf_text(s)
  r <- tx[tx$label %in% c("10", "15", "20", "25", "30", "35"), ]
  expect_gt(nrow(r), 0L)
  r <- r[order(r$y0), ]
  # none overlaps the next
  expect_true(all(r$y0[-1] >= r$y1[-nrow(r)] - 0.5))
  # a large panel keeps them all
  q <- p
  q@width <- 5
  q@height <- 5
  tx <- lf_text(lf_scene(q))
  expect_true(all(c("15", "20", "25", "30") %in% tx$label))
})

test_that("polar angle labels pull in only when they would leave the plot (VP-345)", {
  tsc <- list(breaks = c(2, 3, 4, 5), labels = c("2", "3", "4", "5"))
  el <- .resolve_theme(.theme_default())[["axis.text.x"]]
  # (the labels on the spokes up, right, down and left)
  tm <- function(v) pi / 2 - 2 * pi * (v - 2) / 4
  # a square panel with no room beside it pulls them in
  tight <- .polar_rim(tsc, el, tm, c(w = 20, h = 20))
  expect_lt(tight$rlab, 0.92)
  # with room beside the panel (inside the plot) they stay out
  roomy <- .polar_rim(
    tsc,
    el,
    tm,
    c(w = 20, h = 20),
    room = c(10, 10, 10, 10)
  )
  expect_equal(roomy$rlab, 0.92)
  expect_equal(roomy$rmax, 0.8)
  # a lone polar plot on a wide page keeps its rim at 0.8
  p <- vplot(mtcars, width = 6, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    coord_polar()
  pl <- lf_plan(p)
  room <- .lay_panel_room(pl$lay, c(6, 3), pl$rt)
  expect_gt(room[["l"]], 10)
  ctx <- .polar_ctx(
    pl$co,
    pl$built$panels[[1]]$x_sc,
    pl$built$panels[[1]]$y_sc,
    pl$rt,
    .lay_panel_mm(pl$lay, c(6, 3), pl$rt),
    room
  )
  expect_equal(ctx$rmax, 0.8)
})

# Layout follow-ups III (sprint 140): tall wrapped x titles, axis titles
# wrapped in aligned compositions, secondary-axis ticks, the overrun warning
# of aspect-locked cells, nested legends in the band drops, legends that pack
# or go, an independent composition's figure legend, and side legends
# justified up or down.

l3_scene <- function(x) {
  msg <- character()
  s <- withCallingHandlers(
    suppressMessages(vellum::as_vellum_scene(x)),
    warning = function(w) {
      msg <<- c(msg, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  attr(s, "l3_warnings") <- msg
  s
}

l3_ws <- function(s) attr(s, "l3_warnings")

l3_text <- function(s) {
  nodes <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
  tx <- nodes[nodes$kind == "text", , drop = FALSE]
  tx[!is.na(tx$label) & nzchar(tx$label), , drop = FALSE]
}

l3_panel <- function(s, name) {
  pn <- vellum::scene_model(s)$panels
  pn[pn$name == name, , drop = FALSE]
}

# text drawn past the page (px; 96 px to the inch)
l3_off_page <- function(s, w, h) {
  tx <- l3_text(s)
  tx$label[tx$x0 < -1 | tx$y0 < -1 | tx$x1 > w * 96 + 1 | tx$y1 > h * 96 + 1]
}

l3_mm <- function(px) px / 96 * 25.4

# --- x titles -----------------------------------------------------------------

test_that("a wrapped x title taller than the panels goes, with a warning (VP-365)", {
  long <- paste(
    rep(
      paste(
        "Gross horsepower of the engine measured at the flywheel under",
        "standard test conditions"
      ),
      4
    ),
    collapse = " "
  )
  p <- vplot(mtcars, width = 3, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    labs(x = long)
  s <- l3_scene(p)
  expect_match(l3_ws(s), "left out the x-axis title", fixed = TRUE)
  expect_false(any(grepl("^Gross", l3_text(s)$label)))
  # the panel keeps its height (it shrank to a fifth of it before)
  pn <- l3_panel(s, "panel-1-1")
  expect_gt(l3_mm(pn$py1 - pn$py0), 40)
  # a title a few lines long still wraps under the panel (VP-277)
  short <- paste(
    "Gross horsepower of the engine measured at the flywheel under",
    "standard test conditions in the lab, in units of hp"
  )
  s <- l3_scene(labs(p, x = short))
  expect_length(l3_ws(s), 0L)
  t <- l3_text(s)
  expect_match(t$label[grepl("^Gross", t$label)], "\n")
})

test_that("an aligned composition cell wraps its x title (VP-366)", {
  para <- paste(
    "Gross horsepower of the engine measured at the flywheel under",
    "standard test conditions in the lab in units of hp"
  )
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  p <- hconcat(labs(base, x = para), base, base, width = 8, height = 4)
  s <- l3_scene(p)
  expect_length(l3_ws(s), 0L)
  expect_length(l3_off_page(s, 8, 4), 0L)
  t <- l3_text(s)
  t <- t[grepl("^Gross", t$label), ]
  expect_identical(nrow(t), 1L)
  expect_match(t$label, "\n")
  # under its own cell's panel, not its neighbour's
  pn <- l3_panel(s, "cell-1-panel-1-1")
  expect_lte(t$x1, pn$px1 + 1)
  # on a page too short for it, it goes from that cell alone
  p <- hconcat(
    labs(base, x = paste(rep(para, 4), collapse = " ")),
    labs(base, x = "Weight"),
    width = 5,
    height = 2.5
  )
  s <- l3_scene(p)
  expect_match(l3_ws(s), "cell x-axis title", fixed = TRUE)
  expect_true("Weight" %in% l3_text(s)$label)
  expect_false(any(grepl("^Gross", l3_text(s)$label)))
})

# --- secondary axes -----------------------------------------------------------

test_that("an aligned composition cell wraps its secondary y title (VP-359)", {
  para <- paste(
    "Miles per gallon measured on the highway in the standard driving",
    "cycle of the agency"
  )
  b2 <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(sec.axis = dup_axis(name = para))
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  # (tall enough for two or three lines with any font)
  s <- l3_scene(hconcat(b2, base, width = 8, height = 4.5))
  expect_length(l3_ws(s), 0L)
  expect_length(l3_off_page(s, 8, 4.5), 0L)
  t <- l3_text(s)
  t <- t[grepl("^Miles", t$label), ]
  expect_identical(nrow(t), 1L)
  expect_match(t$label, "\n")
})

test_that("secondary axes draw tick marks like the primary ones (VP-362, VP-308)", {
  p <- vplot(mtcars, width = 4, height = 3) |> mark_point(x = wt, y = mpg)
  # the tick segments of the panel, by the edge they start on, each as its
  # signed length into the panel (px)
  ticks <- function(p) {
    s <- vellum::as_vellum_scene(p)
    pn <- l3_panel(s, "panel-1-1")
    svg <- vellum::scene_svg(s)
    pan <- regmatches(
      svg,
      regexpr('<g data-vellum-pan="panel-1-1">.*?<g data-vellum-id', svg)
    )
    d <- regmatches(
      pan,
      gregexpr('<g role="presentation"><path d="[^"]*"', pan)
    )[[1]]
    m <- do.call(
      rbind,
      lapply(sub('.*d="', "", sub('"$', "", d)), function(x) {
        v <- as.numeric(strsplit(gsub("[ML]", " ", x), " +")[[1]][-1])
        matrix(v, ncol = 4, byrow = TRUE)
      })
    )
    near <- function(a, b) abs(a - b) < 0.5
    list(
      bottom = (m[, 2] - m[, 4])[near(m[, 2], pn$py1) & m[, 1] == m[, 3]],
      left = (m[, 3] - m[, 1])[near(m[, 1], pn$px0) & m[, 2] == m[, 4]],
      top = (m[, 4] - m[, 2])[near(m[, 2], pn$py0) & m[, 1] == m[, 3]],
      right = (m[, 1] - m[, 3])[near(m[, 1], pn$px1) & m[, 2] == m[, 4]]
    )
  }
  t0 <- ticks(p)
  expect_length(t0$top, 0L)
  expect_length(t0$right, 0L)
  sec <- p |>
    scale_x_continuous(sec.axis = dup_axis()) |>
    scale_y_continuous(sec.axis = dup_axis(labels = NULL))
  t1 <- ticks(sec)
  # (the ticks of a secondary axis without labels too, as ggplot2 draws them)
  expect_gt(length(t1$top), 0L)
  expect_gt(length(t1$right), 0L)
  # inward, as long as the primary ones: 1.5 mm by default, the theme's
  # `axis.ticks.length` otherwise
  for (tl in c(NA, 4)) {
    q <- if (is.na(tl)) sec else theme(sec, axis.ticks.length = tl)
    t <- ticks(q)
    len <- (if (is.na(tl)) 1.5 else tl) / 25.4 * 96
    for (e in c("bottom", "left", "top", "right")) {
      expect_gt(length(t[[e]]), 0L)
      expect_equal(t[[e]], rep(len, length(t[[e]])), tolerance = 0.01)
    }
  }
  # a theme without ticks draws none there either
  t2 <- ticks(theme(sec, axis.ticks = element_blank()))
  expect_length(c(t2$top, t2$right), 0L)
})

# --- review findings ----------------------------------------------------------

test_that("an aligned cell wraps its y title after its x title (VP-366 review)", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  xt <- paste(
    "Gross horsepower of the engine measured at the flywheel under",
    "standard test conditions in the laboratory, in hp units"
  )
  yt <- "Fuel economy in miles per gallon on the highway driving cycle of the agency"
  p <- hconcat(labs(base, x = xt, y = yt), base, base, width = 8, height = 3)
  s <- l3_scene(p)
  # the y title fits the panels the wrapped x title leaves, or goes
  expect_length(l3_off_page(s, 8, 3), 0L)
  t <- l3_text(s)
  y <- t[grepl("^Fuel", t$label), ]
  if (nrow(y)) {
    pn <- l3_panel(s, "cell-1-panel-1-1")
    expect_gte(y$y0, pn$py0 - 1)
    expect_lte(y$y1, pn$py1 + 1)
  } else {
    expect_match(l3_ws(s), "cell y-axis title", fixed = TRUE)
  }
})
