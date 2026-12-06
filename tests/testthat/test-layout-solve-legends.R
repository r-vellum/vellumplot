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
lb_keys <- function(i, n = 8) {
  d <- data.frame(x = 1:n, y = 1:n, f = factor(paste0(letters[i], 1:n)))
  vplot(d) |> mark_point(x = x, y = y, color = f)
}
lb_cars <- function() {
  vplot(transform(mtcars, cyl_f = factor(cyl))) |>
    mark_point(x = wt, y = mpg, color = cyl_f)
}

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

test_that("a nested composition is measured without the legend it collects (VP-364)", {
  d <- data.frame(x = 1:12, y = 1:12, f = factor(paste0("level", 1:12)))
  a <- vplot(d) |>
    mark_point(x = x, y = y, color = f) |>
    theme(legend.position = "bottom")
  inner <- vconcat(a, a, guides = "collect")
  p <- concat(
    inner,
    a,
    design = list(area(1, 1, 1, 1), area(1, 2, 1, 2)),
    width = 7,
    height = 5,
    guides = "collect"
  ) |>
    compose_annotation(title = "Figure title")
  s <- l3_scene(p)
  expect_length(l3_ws(s), 0L)
  expect_true("Figure title" %in% l3_text(s)$label)
})

test_that("stacked aligned cells' legends pack or go rather than overlap (VP-364)", {
  d <- data.frame(
    x = 1:12,
    y = 1:12,
    f = factor(paste0("level", 1:3))[rep(1:3, 4)]
  )
  a <- vplot(d) |> mark_point(x = x, y = y, color = f)
  # two stacked cells' legends, each taller than its cell, no longer run
  # into each other: they pack into key columns (or go)
  s <- l3_scene(vconcat(a, a, width = 4, height = 1.6, guides = "keep"))
  t <- l3_text(s)
  f <- sort(t$y0[t$label == "f"])
  lev <- t[grepl("^level", t$label), ]
  if (length(f) == 2L) {
    expect_true(all(lev$y1[lev$y0 < f[2]] <= f[2] + 0.5))
  } else {
    expect_match(l3_ws(s), "cell legend", fixed = TRUE)
  }
  expect_length(l3_off_page(s, 4, 1.6), 0L)
  # a legend whose neighbour below draws none may reach past its own cell,
  # as before
  b <- vplot(d) |> mark_point(x = x, y = y)
  s <- l3_scene(vconcat(a, b, width = 4, height = 2, guides = "keep"))
  expect_length(l3_ws(s), 0L)
  expect_identical(sum(grepl("^level", l3_text(s)$label)), 3L)
  # with the room for it, it stays in one column
  s <- l3_scene(vconcat(a, a, width = 4, height = 5, guides = "keep"))
  expect_length(l3_ws(s), 0L)
  t <- l3_text(s)
  expect_identical(sum(t$label == "level1"), 2L)
})

# --- legends ------------------------------------------------------------------

test_that("a legend split into key columns wider than the panels goes (VP-367)", {
  d <- data.frame(
    x = 1:12,
    y = 1:12,
    f = factor(paste0("category ", LETTERS[1:12]))
  )
  p <- vplot(d, width = 5, height = 1.5) |> mark_point(x = x, y = y, color = f)
  s <- l3_scene(p)
  expect_match(l3_ws(s), "left out the legend", fixed = TRUE)
  pn <- l3_panel(s, "panel-1-1")
  expect_gt(l3_mm(pn$px1 - pn$px0), 80)
  # one whose columns leave the panels the most of the width keeps them
  # (VP-339)
  s <- l3_scene(
    vplot(d, width = 6, height = 2) |> mark_point(x = x, y = y, color = f)
  )
  expect_length(l3_ws(s), 0L)
  expect_identical(sum(grepl("^category", l3_text(s)$label)), 12L)
})

test_that("an independent composition's figure legend goes when it overruns (VP-360)", {
  d <- data.frame(x = 1:150, y = 1:150, f = factor(sprintf("lev%03d", 1:150)))
  a <- vplot(d) |> mark_point(x = x, y = y, color = f)
  for (pos in c("right", "bottom")) {
    p <- concat(
      a,
      a,
      design = list(area(1, 1, 1, 1), area(1, 2, 1, 2)),
      guides = "collect",
      width = 6,
      height = 2.5
    ) |>
      theme(legend.position = pos)
    s <- l3_scene(p)
    expect_match(l3_ws(s), "figure legend", fixed = TRUE)
    expect_length(l3_off_page(s, 6, 2.5), 0L)
    expect_false(any(grepl("^lev", l3_text(s)$label)))
  }
  # a figure legend that fits wraps into columns and stays (VP-339)
  d <- data.frame(x = 1:36, y = 1:36, f = factor(sprintf("level%02d", 1:36)))
  a <- vplot(d) |> mark_point(x = x, y = y, color = f)
  s <- l3_scene(concat(
    a,
    a,
    design = list(area(1, 1, 1, 1), area(1, 2, 1, 2)),
    guides = "collect",
    width = 7,
    height = 3
  ))
  expect_length(l3_ws(s), 0L)
  expect_identical(sum(grepl("^level", l3_text(s)$label)), 36L)
})

test_that("a side legend honours a vertical legend.justification (VP-361)", {
  p <- vplot(mtcars, width = 5, height = 4) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    labs(title = "A title", color = "Cylinders")
  at <- function(j) {
    s <- l3_scene(theme(p, legend.justification = j))
    t <- l3_text(s)
    list(
      top = t$y0[t$label == "Cylinders"],
      bottom = t$y1[t$label == "8"],
      panel = l3_panel(s, "panel-1-1")
    )
  }
  top <- at("top")
  mid <- at("center")
  bot <- at("bottom")
  expect_lt(top$top, mid$top - 10)
  expect_gt(bot$bottom, mid$bottom + 10)
  # it keeps to the panels, clear of the title band (VP-284)
  expect_gte(top$top, top$panel$py0 - 1)
  expect_lte(bot$bottom, bot$panel$py1 + 1)
  expect_equal(at(c(0, 1))$top, top$top)
})

test_that("a legend that goes leaves the x title it has room for (VP-367 review)", {
  d <- data.frame(
    x = 1:12,
    y = 1:12,
    f = factor(paste0("category ", LETTERS[1:12]))
  )
  xt <- paste(
    "Gross horsepower of the engine measured at the flywheel under",
    "standard test conditions in the laboratory"
  )
  p <- vplot(d, width = 5, height = 1.5) |>
    mark_point(x = x, y = y, color = f) |>
    labs(x = xt)
  s <- l3_scene(p)
  expect_match(l3_ws(s), "left out the legend", fixed = TRUE)
  expect_false(grepl("x-axis title", l3_ws(s), fixed = TRUE))
  expect_true(any(grepl("^Gross", l3_text(s)$label)))
})

test_that("an aligned cell's legend is justified only when it fits (VP-361 review)", {
  at <- function(n, j) {
    lv <- sprintf("lv%02d", seq_len(n))
    d <- data.frame(x = 1:12, y = 1:12, f = factor(lv)[rep_len(seq_len(n), 12)])
    a <- vplot(d) |> mark_point(x = x, y = y, color = f) |> labs(color = "Cyl")
    p <- hconcat(
      theme(a, legend.justification = j),
      theme(a, legend.position = "none"),
      width = 7,
      height = 2.6,
      guides = "keep"
    ) |>
      compose_annotation(title = "Figure title")
    s <- l3_scene(p)
    t <- l3_text(s)
    list(
      top = t$y0[t$label == "Cyl"],
      off = l3_off_page(s, 7, 2.6),
      panel = l3_panel(s, "cell-1-panel-1-1")
    )
  }
  # a short legend moves up or down beside the panel rows
  top <- at(4, "top")
  bot <- at(4, "bottom")
  expect_lt(top$top, bot$top - 10)
  expect_gte(top$top, top$panel$py0 - 1)
  # one taller than them stays centred, on the page
  for (j in c("top", "bottom")) {
    tall <- at(12, j)
    expect_equal(tall$top, at(12, "center")$top)
    expect_length(tall$off, 0L)
  }
})
