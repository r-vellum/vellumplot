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

lf_plan_cell <- function(q) {
  ctx <- .compile_ctx()
  old <- .ctx_bind(ctx)
  on.exit(.ctx_bind(old))
  .plan_plot(q, ctx = ctx, solve = FALSE)
}

# text drawn past the page (px; 96 px to the inch)
lf_off_page <- function(s, w, h) {
  tx <- lf_text(s)
  tx$label[tx$x0 < -1 | tx$y0 < -1 | tx$x1 > w * 96 + 1 | tx$y1 > h * 96 + 1]
}

lf_keys <- function(n, prefix = "level") {
  lv <- paste0(prefix, seq_len(n))
  data.frame(x = seq_len(n), y = seq_len(n), f = factor(lv, levels = lv))
}

# --- legends ------------------------------------------------------------------

test_that("one guide taller than its page splits its keys into columns (VP-278, VP-339)", {
  p <- vplot(lf_keys(36), width = 5, height = 3) |>
    mark_point(x = x, y = y, color = f)
  s <- lf_scene(p)
  expect_length(lf_off_page(s, 5, 3), 0L)
  expect_length(lf_ws(s), 0L)
  tx <- lf_text(s)
  lab <- tx[grepl("^level", tx$label), ]
  expect_identical(nrow(lab), 36L)
  # several key columns, top to bottom then across
  expect_gt(length(unique(round(lab$x0))), 1L)
  l1 <- lab[lab$label == "level1", ]
  l2 <- lab[lab$label == "level2", ]
  expect_equal(l1$x0, l2$x0)
  expect_gt(l2$y0, l1$y0)
  # one row of keys along the bottom wraps into rows as well
  s <- lf_scene(p |> theme(legend.position = "bottom"))
  expect_length(lf_off_page(s, 5, 3), 0L)
  lab <- lf_text(s)
  lab <- lab[grepl("^level", lab$label), ]
  expect_gt(length(unique(round(lab$y0))), 1L)
  # the reserved size is the drawn one
  rt <- .resolve_theme(.theme_default())
  m <- .legend_metrics(rt)
  g <- .facet_legend_guides(.build_panels(p))
  fit <- .legend_fit_v(g, m, 60)
  expect_identical(
    fit[[1]]$key_cols,
    as.integer(ceiling(
      36 /
        floor(
          (60 - m$title_h - m$title_gap) /
            (max(.guide_key_d(g[[1]], m), m$text_h) + m$row_gap)
        )
    ))
  )
  expect_lte(.guide_height_mm(fit[[1]], m), 60)
  # a guide that fits keeps one column
  expect_null(.legend_fit_v(g, m, 500)[[1]]$key_cols)
})

test_that("the multi-guide probe cases keep their legends on the page (VP-339)", {
  d <- transform(mtcars, cyl_f = factor(cyl))
  p <- vplot(d, width = 4, height = 1.5) |>
    mark_point(x = wt, y = mpg, color = cyl_f, size = hp) |>
    labs(title = "Qtitle")
  s <- lf_scene(p)
  expect_length(lf_off_page(s, 4, 1.5), 0L)
  manyleg <- function(i, n = 15) {
    vplot(lf_keys(n, letters[i])) |> mark_point(x = x, y = y, color = f)
  }
  for (pos in c("bottom", "top", "left")) {
    q <- manyleg(2) |>
      theme(legend.position = pos) |>
      labs(title = "Qtitle", x = "Xname")
    q@width <- 4
    q@height <- 1.6
    s <- lf_scene(q)
    expect_length(lf_off_page(s, 4, 1.6), 0L)
  }
})

test_that("a legend that cannot fit even split is left out with a warning (VP-339)", {
  d <- data.frame(x = 1:2, y = 1:2, f = c(strrep("verylonglabel", 8), "b"))
  p <- vplot(d, width = 3, height = 3) |>
    mark_point(x = x, y = y, color = f) |>
    theme(legend.position = "bottom")
  s <- lf_scene(p)
  expect_match(lf_ws(s), "Not enough width for the panels: left out the legend")
  expect_false("b" %in% lf_text(s)$label)
})

test_that("legend.justification places a legend row along its row (VP-343)", {
  base <- vplot(transform(mtcars, cyl = factor(cyl)), width = 5, height = 3) |>
    mark_point(x = wt, y = mpg, color = cyl) |>
    theme(legend.position = "bottom")
  left_of <- function(p) {
    s <- lf_scene(p)
    tx <- lf_text(s)
    min(tx$x0[tx$label %in% c("4", "6", "8") & tx$y0 > 200])
  }
  pn <- lf_panels(lf_scene(base))
  pn <- pn[pn$name == "panel-1-1", ]
  centre <- left_of(base)
  left <- left_of(base |> theme(legend.justification = "left"))
  right <- left_of(base |> theme(legend.justification = "right"))
  expect_lt(left, centre)
  expect_gt(right, centre)
  # flush with the panels' left edge
  expect_lt(left - pn$px0, 30)
  rt <- .resolve_theme(.theme_default())
  rt[["legend.justification"]] <- c(1, 0)
  expect_identical(.legend_row_just(rt), 1)
})

test_that("an aligned composition's collected legend is in the drop order (VP-272)", {
  mk <- function(i) {
    vplot(lf_keys(6, letters[i])) |> mark_point(x = x, y = y, color = f)
  }
  p <- hconcat(mk(1), mk(2), guides = "collect", width = 4, height = 1.3)
  s <- lf_scene(p)
  expect_match(lf_ws(s), "figure legend", fixed = TRUE)
  expect_false(any(grepl("^[ab][0-9]$", lf_text(s)$label)))
  # the figure's legend goes before the cells' legends beside them, after
  # every axis kind of its direction
  st <- list(
    comp = p,
    plans = lapply(p@plots, lf_plan_cell),
    figguides = list(list(kind = "x"))
  )
  kinds <- vapply(
    .comp_drop_steps(st, .resolve_theme(.theme_default())),
    `[[`,
    "",
    "kind"
  )
  expect_true("fig_legend_cols" %in% kinds)
  expect_lt(match("y_labels", kinds), match("fig_legend_cols", kinds))
  expect_identical(.overrun_label("fig_legend_cols"), "figure legend")
  # a roomy figure keeps it
  p@width <- 7
  p@height <- 4
  s <- lf_scene(p)
  expect_length(lf_ws(s), 0L)
  expect_true(all(c("a1", "b6") %in% lf_text(s)$label))
})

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

# --- drops and warnings -------------------------------------------------------

test_that("nested composition cells count in an independent figure's band drops (VP-275)", {
  d <- transform(mtcars, cyl_f = factor(cyl))
  pt <- function() vplot(d) |> mark_point(x = wt, y = mpg, color = cyl_f)
  for (p in list(
    hconcat(vconcat(pt(), pt()), vconcat(pt(), pt()), width = 5, height = 1.9),
    concat(
      vconcat(pt(), pt()),
      vconcat(pt(), pt()),
      design = list(area(1, 1), area(1, 2)),
      width = 5,
      height = 1.9
    )
  )) {
    p <- p |> compose_annotation(title = "FIGT", subtitle = "FIGS")
    s <- lf_scene(p)
    # the figure bands go before the cells' own rows (VP-240)
    expect_match(lf_ws(s), "figure subtitle and figure\\s+title")
    expect_false(any(c("FIGT", "FIGS") %in% lf_text(s)$label))
  }
})

test_that("a warning over several boxes groups each box's rows (VP-274)", {
  expect_identical(
    .overrun_group(c(
      "cell y-axis titles",
      "inset title",
      "inset x tick labels",
      "cell y tick labels"
    )),
    c(
      "cell y-axis titles",
      "cell y tick labels",
      "inset title",
      "inset x tick labels"
    )
  )
  # a composition's bands stay in the drop order with its cells' rows
  x <- c("figure caption", "cell captions", "figure title")
  expect_identical(.overrun_group(x), x)
})

test_that("y tick labels thinned away say the panels ran short of height (VP-279)", {
  p <- vplot(mtcars, width = 4, height = 1.6) |>
    mark_point(x = wt, y = mpg) |>
    facet_grid(cyl ~ .) |>
    theme(axis.text.y = element_text(size = 30))
  s <- lf_scene(p)
  expect_match(
    lf_ws(s),
    "Not enough height for the panels: left out .*y tick labels"
  )
  expect_identical(.EMPTIED_DIR[["y_labels"]], "row")
  expect_identical(.EMPTIED_DIR[["x_labels"]], "col")
})

test_that("an aspect-locked panel skips drops that hardly grow it (VP-346)", {
  # a panel locked twenty times wider than tall, on a page whose width
  # binds: its y title and tick labels freed a few millimetres of a 70 mm
  # wide panel, growing its height by a sixth; they stay now
  d <- data.frame(x = c(0, 160), y = c(0, 8))
  p <- vplot(d, width = 3, height = 3) |>
    mark_point(x = x, y = y) |>
    coord_fixed() |>
    labs(y = "Value")
  s <- lf_scene(p)
  expect_true("Value" %in% lf_text(s)$label)
  expect_false(any(grepl("left out", lf_ws(s))))
  expect_match(lf_ws(s), "almost no room")
  expect_match(lf_ws(s), "would hardly grow them")
  # a locked panel that the drops do grow still drops, as before: a
  # `coord_fixed()` plot of wt against mpg gives up its title and x title
  # to grow across from 3.4 to 5.6 mm
  q <- vplot(mtcars, width = 3, height = 2) |>
    mark_point(x = wt, y = mpg) |>
    coord_fixed() |>
    labs(x = "Weight", title = "T")
  s <- lf_scene(q)
  expect_match(lf_ws(s), "left out the title and x-axis title")
  pn <- lf_panels(s)
  p1 <- pn[pn$name == "panel-1-1", ]
  expect_gt(p1$px1 - p1$px0, 5 / 25.4 * 96)
  # and so does a collapsing one: 25 locked facets keep a panel
  d25 <- data.frame(
    x = rep(1:3, 25),
    y = rep(1:3, 25),
    g = rep(sprintf("g%02d", 1:25), each = 3)
  )
  q <- vplot(d25, width = 4, height = 2) |>
    mark_point(x = x, y = y) |>
    facet_wrap(~g, ncol = 5) |>
    coord_fixed()
  s <- lf_scene(q)
  expect_match(lf_ws(s), "left out the x-axis title")
  pn <- lf_panels(s)
  p1 <- pn[pn$name == "panel-1-1", ]
  expect_gt(p1$px1 - p1$px0, 1)
  # the arithmetic: the shortest side before and after all of a direction's
  # drops
  tk <- data.frame(
    id = c("axis", "panel-col", "title", "panel-row"),
    dir = c("col", "col", "row", "row"),
    index = c(1L, 2L, 1L, 2L),
    mm = c(10, NA, 0.8, NA),
    null = c(0, 1, 0, 1)
  )
  attr(tk, "respect") <- TRUE
  steps <- list(list(
    kind = "title",
    dir = "row",
    label = "title",
    select = function(t) t$id == "title"
  ))
  pnl <- c(col = "panel-col", row = "panel-row")
  # 3.8 mm grows to 4.6 mm: by 21 %, skipped
  take <- .solve_drops(tk, c(w = 100, h = 4.6), steps, pnl)
  expect_length(take, 0L)
  expect_identical(attr(take, "skipped"), "row")
  # 3.5 mm grows to 6.5 mm: taken
  tk$mm[3] <- 3
  expect_length(.solve_drops(tk, c(w = 100, h = 6.5), steps, pnl), 1L)
  # 1.7 mm is collapsing: taken however little it grows
  tk$mm[3] <- 0.3
  expect_length(.solve_drops(tk, c(w = 100, h = 2), steps, pnl), 1L)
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
