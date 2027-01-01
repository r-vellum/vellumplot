# Rotated x labels, wrapping composition bands, wrapped collected legends,
# side legends clear of the title bands, equal independent cells, long y
# titles, collapsed aspect-locked panels and polar angle labels.

lb_keys <- function(i, n = 8) {
  d <- data.frame(x = 1:n, y = 1:n, f = factor(paste0(letters[i], 1:n)))
  vplot(d) |> mark_point(x = x, y = y, color = f)
}

test_that("a collected bottom legend wider than the figure wraps into rows", {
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
    s <- layout_scene(comp |> theme(legend.position = "bottom"))
    pan <- scene_panels(s)
    lg <- pan[pan$name == "legend", ]
    # on the page (it ran off both edges before), and two rows tall
    expect_gte(lg$x0, -0.5)
    expect_lte(lg$x1, 5 * 96 + 0.5)
    tx <- drawn_text(s)
    ys <- unique(round(tx$y0[tx$label %in% c("a1", "b1")]))
    expect_length(ys, 2L)
  }
  # a lone plot's bottom legend of several guides wraps the same way
  p <- vplot(mtcars, width = 2.5, height = 3) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), shape = factor(gear)) |>
    theme(legend.position = "bottom")
  s <- layout_scene(p)
  lg <- scene_panels(s)
  lg <- lg[lg$name == "legend", ]
  expect_gte(lg$x0, -0.5)
  expect_lte(lg$x1, 2.5 * 96 + 0.5)
  tx <- drawn_text(s)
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

test_that("a side legend taller than the panels stays out of the title band", {
  # (a title across the whole plot, `plot.title.position = "plot"`)
  p <- cars_by_cyl() |>
    labs(title = "Right aligned title") |>
    theme(
      plot.title = element_text(hjust = 1),
      plot.title.position = "plot"
    )
  p@width <- 4
  p@height <- 1.5
  pl <- solved_plan(p)
  # the title band steps off the legend column and wraps to what is left
  expect_identical(pl$lay$band_ncol, pl$lay$ncol_total - 1L)
  expect_lt(pl$lay$band_w, 4 * 25.4 - 10)
  s <- layout_scene(p)
  tx <- drawn_text(s)
  title <- tx[tx$label == "Right aligned title", ]
  lg <- scene_panels(s)
  lg <- lg[lg$name == "legend", ]
  expect_lte(title$x1, lg$px0 + 0.5)
  # two guides wrap into columns clear of the title band instead
  q <- vplot(mtcars, width = 4, height = 2) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), shape = factor(gear)) |>
    labs(title = "Qtitle") |>
    theme(
      plot.title = element_text(hjust = 1),
      plot.title.position = "plot"
    )
  pl <- solved_plan(q)
  expect_null(pl$lay$band_ncol)
  expect_lt(
    pl$lay$legend_side_avail_h[["right"]],
    pl$lay$legend_avail_h
  )
  # a title aligned with the panels (the default) never reaches the
  # legend's column
  pl <- solved_plan(theme(q, plot.title.position = "panel"))
  expect_identical(
    pl$lay$legend_side_avail_h[["right"]],
    pl$lay$legend_avail_h
  )
  # nor does a left-aligned title across the plot that ends before it
  q2 <- vplot(mtcars, width = 4, height = 2) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), shape = factor(gear)) |>
    labs(title = "Qtitle") |>
    theme(plot.title.position = "plot")
  pl <- solved_plan(q2)
  expect_identical(
    pl$lay$legend_side_avail_h[["right"]],
    pl$lay$legend_avail_h
  )
  # a roomy plot keeps the bands across the whole width
  r <- cars_by_cyl() |> labs(title = "Qtitle")
  r@width <- 5
  r@height <- 4
  expect_null(solved_plan(r)$lay$band_ncol)
})

test_that("identical independent cells beside a collected legend get identical panels", {
  des <- list(area(1, 1), area(1, 2), area(1, 3))
  for (w in c(6, 2.5)) {
    s <- layout_scene(concat(
      cars_by_cyl(),
      cars_by_cyl(),
      cars_by_cyl(),
      design = des,
      width = w,
      height = 3
    ))
    pan <- scene_panels(s)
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
  s <- layout_scene(
    concat(
      cars_by_cyl(),
      cars_by_cyl(),
      design = des[1:2],
      width = 5,
      height = 3
    ) |>
      theme(legend.position = "left")
  )
  pan <- scene_panels(s)
  cells <- pan[grepl("panel-1-1$", pan$name), ]
  expect_near(cells$px1[1] - cells$px0[1], cells$px1[2] - cells$px0[2], 0.5)
})

test_that("a nested composition beside a collected legend stays aligned with the plot cells", {
  inner <- concat(cars_by_cyl(), cars_by_cyl(), ncol = 2) |>
    compose_annotation(title = "By cylinders")
  edge <- function(x, side) {
    pan <- scene_panels(layout_scene(x))
    pan <- pan[grepl("panel-1-1$", pan$name), ]
    pan[[side]]
  }
  # stacked: the nested composition and the plot below end at one x
  px1 <- edge(
    concat(inner, cars_by_cyl(), ncol = 1, width = 7, height = 6),
    "px1"
  )
  expect_near(px1[[2]], px1[[3]], 0.5)
  px0 <- edge(
    concat(inner, cars_by_cyl(), ncol = 1, width = 7, height = 6) |>
      theme(legend.position = "left"),
    "px0"
  )
  expect_near(px0[[1]], px0[[3]], 0.5)
  # side by side: a design places the nested composition and the plot
  # cell as the same cells in a row do
  des <- list(area(1, 1), area(1, 2))
  panels_of <- function(x) {
    x@width <- 6
    x@height <- 3.5
    pan <- scene_panels(layout_scene(x))
    pan <- pan[grepl("panel-1-1$", pan$name), ]
    pan[order(pan$name), c("px0", "px1", "py0", "py1")]
  }
  nest <- function() vconcat(cars_by_cyl(), cars_by_cyl())
  expect_near(
    panels_of(concat(cars_by_cyl(), nest(), design = des)),
    panels_of(hconcat(cars_by_cyl(), nest())),
    0.5
  )
  expect_near(
    panels_of(concat(nest(), cars_by_cyl(), design = des)),
    panels_of(hconcat(nest(), cars_by_cyl())),
    0.5
  )
})

# A lone legend guide that wraps its keys, justified legend rows, a collected legend in an
# aligned composition's drop order, rich / CJK / over-long titles, secondary
# y titles, x titles in narrow boxes, rotated y labels, moved facet_wrap
# axes, tick thinning at every width, secondary labels given back alone,
# nested cells in band drops, the overrun warning's grouping and header,
# aspect-locked drops, and polar labels.

lf_plan_cell <- function(q) {
  ctx <- .compile_ctx()
  old <- .ctx_bind(ctx)
  on.exit(.ctx_bind(old))
  .plan_plot(q, ctx = ctx, solve = FALSE)
}

lf_keys <- function(n, prefix = "level") {
  lv <- paste0(prefix, seq_len(n))
  data.frame(x = seq_len(n), y = seq_len(n), f = factor(lv, levels = lv))
}

test_that("an aligned cell's legend stays on the page", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  # a legend taller than its cell's panel rows, centred on them, would run
  # past the page's top edge: it moves down into the room its column has,
  # clear of the cell below's legend
  for (h in c(1.7, 1.9, 2.1)) {
    s <- layout_scene(vconcat(a, a, width = 4, height = h, guides = "keep"))
    expect_length(scene_warnings(s), 0L)
    expect_length(off_page(s, 4, h), 0L)
    t <- drawn_text(s)
    x0 <- min(t$x0[t$label == "factor(cyl)"])
    lab <- t[t$label %in% c("factor(cyl)", "4", "6", "8") & t$x0 >= x0, ]
    title <- sort(lab$y0[lab$label == "factor(cyl)"])
    expect_length(title, 2L)
    expect_true(all(lab$y1[lab$y0 < title[2]] <= title[2] + 0.5))
  }
  # one with no room even moved goes with a warning; the other stays on
  # the page
  s <- layout_scene(vconcat(a, a, width = 4, height = 0.9, guides = "keep"))
  expect_match(scene_warnings(s), "cell legends", fixed = TRUE)
  expect_length(off_page(s, 4, 0.9), 0L)
})

test_that("a cell's kept legend stays out of the figure's title, subtitle and caption", {
  title <- "A long figure title that spans the figure"
  subtitle <- "A subtitle that is long as well, long"
  caption <- "A caption"
  for (n in c(6, 8, 10)) {
    for (h in c(2.2, 2.5, 2.8, 3.2, 3.6)) {
      for (with_caption in c(FALSE, TRUE)) {
        comp <- compose_annotation(
          hconcat(
            lb_keys(1, n),
            lb_keys(2, n),
            guides = "keep",
            width = 4,
            height = h
          ),
          title = title,
          subtitle = subtitle,
          caption = if (with_caption) caption
        )
        s <- layout_scene(comp)
        info <- sprintf("%d keys at 4 x %g in", n, h)
        t <- drawn_text(s)
        above <- t[t$label %in% c(title, subtitle), ]
        below <- t[t$label == caption, ]
        keys <- t[grepl("^[ab][0-9]", t$label) | t$label == "f", ]
        expect_identical(nrow(above), 2L, info = info)
        # every legend text sits below the subtitle and above the caption
        expect_true(all(keys$ink_y0 >= max(above$ink_y1) - 0.5), info = info)
        if (nrow(below)) {
          expect_true(all(keys$ink_y1 <= min(below$ink_y0) + 0.5), info = info)
        }
        expect_length(off_page(s, 4, h), 0L)
      }
    }
  }
})

test_that("aligned and design compositions pack a collected legend alike", {
  key_x <- function(s) {
    t <- drawn_text(s)
    sort(unique(round(t$x0[grepl("^c[0-9]", t$label)], 1)))
  }
  for (n in c(12, 20, 40)) {
    d <- data.frame(x = 1:n, y = 1:n, g = factor(sprintf("c%02d", 1:n)))
    a <- vplot(d) |>
      mark_point(x = x, y = y, color = g) |>
      labs(title = "cell title")
    al <- layout_scene(hconcat(a, a, width = 6, height = 3))
    de <- layout_scene(concat(a, a, design = "AB", width = 6, height = 3))
    # the same key columns at the same places
    expect_identical(key_x(al), key_x(de))
    expect_length(off_page(al, 6, 3), 0L)
  }
})

# --- legends ------------------------------------------------------------------

test_that("one guide taller than its page splits its keys into columns", {
  p <- vplot(lf_keys(36), width = 5, height = 3) |>
    mark_point(x = x, y = y, color = f)
  s <- layout_scene(p)
  expect_length(off_page(s, 5, 3), 0L)
  expect_length(scene_warnings(s), 0L)
  tx <- drawn_text(s)
  lab <- tx[grepl("^level", tx$label), ]
  expect_identical(nrow(lab), 36L)
  # several key columns, top to bottom then across
  expect_gt(length(unique(round(lab$x0))), 1L)
  l1 <- lab[lab$label == "level1", ]
  l2 <- lab[lab$label == "level2", ]
  expect_equal(l1$x0, l2$x0)
  expect_gt(l2$y0, l1$y0)
  # one row of keys along the bottom wraps into rows as well
  s <- layout_scene(p |> theme(legend.position = "bottom"))
  expect_length(off_page(s, 5, 3), 0L)
  lab <- drawn_text(s)
  lab <- lab[grepl("^level", lab$label), ]
  expect_gt(length(unique(round(lab$y0))), 1L)
  # the reserved size is the drawn one
  rt <- .resolve_theme(.theme_default())
  m <- .legend_metrics(rt)
  g <- .facet_legend_guides(.build_panels(p))
  fit <- .legend_fit(g, m, 60)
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
  expect_null(.legend_fit(g, m, 500)[[1]]$key_cols)
})

test_that("the multi-guide probe cases keep their legends on the page", {
  d <- transform(mtcars, cyl_f = factor(cyl))
  p <- vplot(d, width = 4, height = 1.5) |>
    mark_point(x = wt, y = mpg, color = cyl_f, size = hp) |>
    labs(title = "Qtitle")
  s <- layout_scene(p)
  expect_length(off_page(s, 4, 1.5), 0L)
  manyleg <- function(i, n = 15) {
    vplot(lf_keys(n, letters[i])) |> mark_point(x = x, y = y, color = f)
  }
  for (pos in c("bottom", "top", "left")) {
    q <- manyleg(2) |>
      theme(legend.position = pos) |>
      labs(title = "Qtitle", x = "Xname")
    q@width <- 4
    q@height <- 1.6
    s <- layout_scene(q)
    expect_length(off_page(s, 4, 1.6), 0L)
  }
})

test_that("a bottom legend on a narrow page puts as many keys in a row as the plot's width holds", {
  d <- data.frame(x = 1:8, y = 1:8, g = paste0("level", letters[1:8]))
  p <- vplot(d, width = 2, height = 3.2) |>
    mark_point(x = x, y = y, color = g) |>
    theme(legend.position = "bottom")
  s <- layout_scene(p)
  expect_length(scene_warnings(s), 0L)
  tx <- drawn_text(s)
  keys <- tx[grepl("^level", tx$label), ]
  expect_identical(nrow(keys), 8L)
  # a few short keys share a row, rather than one key per row
  expect_lt(length(unique(round(keys$y0))), 8L)
  # the legend moves along its row to stay on the page
  expect_gte(min(tx$ink_x0), -0.5)
  expect_lte(max(tx$ink_x1), 2 * 96 + 0.5)
  # no two keys' labels overlap
  ov <- outer(keys$x0, keys$x1, "<") &
    outer(keys$x1, keys$x0, ">") &
    outer(keys$y0, keys$y1, "<") &
    outer(keys$y1, keys$y0, ">")
  diag(ov) <- FALSE
  expect_false(any(ov))
  # one that fits centred under the panels stays centred under them
  p@width <- 6
  wide <- layout_scene(p)
  tx <- drawn_text(wide)
  keys <- tx[grepl("^level", tx$label), ]
  pn <- scene_panel(wide, "panel-1-1")
  key_mid <- (min(keys$x0) + max(keys$x1)) / 2
  expect_lt(abs(key_mid - (pn$px0 + pn$px1) / 2), 15)
})

test_that("a legend above or below the panels stays on the page at any justification", {
  d <- mtcars
  d$many <- factor(rep(paste0("lv", 1:16), length.out = 32))
  base <- vplot(d, width = 5, height = 3) |>
    mark_point(x = wt, y = mpg, color = many)
  plots <- list(
    plain = base,
    title = labs(base, color = "a rather long title for the colour legend"),
    facets = base |>
      facet_wrap(~am) |>
      scale_y_continuous(sec.axis = dup_axis()),
    ytitle = labs(base, y = "a y title\nin two lines")
  )
  for (nm in names(plots)) {
    for (w in c(3, 5)) {
      for (pos in c("bottom", "top")) {
        for (just in list("left", "right", c(0.75, 0.5))) {
          p <- plots[[nm]] |>
            theme(legend.position = pos, legend.justification = just)
          p@width <- w
          s <- layout_scene(p)
          tx <- drawn_text(s)
          info <- paste(nm, w, pos, paste(just, collapse = ","))
          expect_identical(
            tx$label[tx$ink_x0 < -0.5 | tx$ink_x1 > w * 96 + 0.5],
            character(),
            label = info
          )
        }
      }
    }
  }
})

test_that("a legend that cannot fit even split is left out with a warning", {
  d <- data.frame(x = 1:2, y = 1:2, f = c(strrep("verylonglabel", 8), "b"))
  p <- vplot(d, width = 3, height = 3) |>
    mark_point(x = x, y = y, color = f) |>
    theme(legend.position = "bottom")
  s <- layout_scene(p)
  expect_match(
    scene_warnings(s),
    "Not enough width for the panels: left out the legend"
  )
  expect_false("b" %in% drawn_text(s)$label)
})

test_that("legend.justification places a legend row along its row", {
  base <- vplot(transform(mtcars, cyl = factor(cyl)), width = 5, height = 3) |>
    mark_point(x = wt, y = mpg, color = cyl) |>
    theme(legend.position = "bottom")
  left_of <- function(p) {
    s <- layout_scene(p)
    tx <- drawn_text(s)
    min(tx$x0[tx$label %in% c("4", "6", "8") & tx$y0 > 200])
  }
  pn <- scene_panels(layout_scene(base))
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

test_that("an aligned composition's collected legend is in the drop order", {
  mk <- function(i) {
    vplot(lf_keys(6, letters[i])) |> mark_point(x = x, y = y, color = f)
  }
  p <- hconcat(mk(1), mk(2), guides = "collect", width = 4, height = 1.1)
  s <- layout_scene(p)
  expect_match(scene_warnings(s), "figure legend", fixed = TRUE)
  expect_false(any(grepl("^[ab][0-9]$", drawn_text(s)$label)))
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
  s <- layout_scene(p)
  expect_length(scene_warnings(s), 0L)
  expect_true(all(c("a1", "b6") %in% drawn_text(s)$label))
})

# Tall wrapped x titles, axis titles
# wrapped in aligned compositions, secondary-axis ticks, the overrun warning
# of aspect-locked cells, nested legends in the band drops, legends that pack
# or go, an independent composition's figure legend, and side legends
# justified up or down.

test_that("a nested composition is measured without the legend it collects", {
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
  s <- layout_scene(p)
  expect_length(scene_warnings(s), 0L)
  expect_true("Figure title" %in% drawn_text(s)$label)
})

test_that("stacked aligned cells' legends pack or go rather than overlap", {
  d <- data.frame(
    x = 1:12,
    y = 1:12,
    f = factor(paste0("level", 1:3))[rep(1:3, 4)]
  )
  a <- vplot(d) |> mark_point(x = x, y = y, color = f)
  # two stacked cells' legends, each taller than its cell, no longer run
  # into each other: they pack into key columns (or go)
  s <- layout_scene(vconcat(a, a, width = 3.72, height = 1.32, guides = "keep"))
  t <- drawn_text(s)
  f <- sort(t$y0[t$label == "f"])
  lev <- t[grepl("^level", t$label), ]
  if (length(f) == 2L) {
    expect_true(all(lev$y1[lev$y0 < f[2]] <= f[2] + 0.5))
  } else {
    expect_match(scene_warnings(s), "cell legend", fixed = TRUE)
  }
  expect_length(off_page(s, 3.72, 1.32), 0L)
  # a legend whose neighbour below draws none may reach past its own cell,
  # moved down to stay on the page
  b <- vplot(d) |> mark_point(x = x, y = y)
  s <- layout_scene(vconcat(a, b, width = 4, height = 2, guides = "keep"))
  expect_length(scene_warnings(s), 0L)
  expect_identical(sum(grepl("^level", drawn_text(s)$label)), 3L)
  expect_length(off_page(s, 4, 2), 0L)
  # with the room for it, it stays in one column
  s <- layout_scene(vconcat(a, a, width = 4, height = 5, guides = "keep"))
  expect_length(scene_warnings(s), 0L)
  t <- drawn_text(s)
  expect_identical(sum(t$label == "level1"), 2L)
})

test_that("identical side legends stacked in a column are kept or left out alike", {
  d <- data.frame(x = 1:8, y = 1:8, g = factor(sprintf("c%02d label", 1:8)))
  a <- vplot(d) |> mark_point(x = x, y = y, color = g)
  s <- layout_scene(vconcat(a, a, width = 3, height = 4, guides = "keep"))
  t <- drawn_text(s)
  # neither cell keeps its legend, rather than the second alone
  expect_identical(sum(t$label == "c01 label"), 0L)
  expect_match(scene_warnings(s), "cell legends", fixed = TRUE)
  # an unequal pair keeps what fits: the tall cell keeps its legend on its
  # own room, the short one leaves its own out
  s <- layout_scene(
    vconcat(a, a, heights = c(3, 1), width = 3, height = 4, guides = "keep")
  )
  t <- drawn_text(s)
  expect_identical(sum(t$label == "c01 label"), 1L)
  expect_lt(t$y0[t$label == "c01 label"], 2 * 96)
  # a cell with another legend keeps it once its neighbour's is left out
  b <- vplot(d) |> mark_point(x = x, y = y, color = factor(x))
  s <- layout_scene(vconcat(a, b, width = 3, height = 4, guides = "keep"))
  expect_identical(sum(drawn_text(s)$label == "factor(x)"), 1L)
})

# --- legends ------------------------------------------------------------------

test_that("a legend split into key columns wider than the panels goes", {
  d <- data.frame(
    x = 1:12,
    y = 1:12,
    f = factor(paste0("category ", LETTERS[1:12]))
  )
  p <- vplot(d, width = 5, height = 1.5) |> mark_point(x = x, y = y, color = f)
  s <- layout_scene(p)
  expect_match(scene_warnings(s), "left out the legend", fixed = TRUE)
  pn <- scene_panel(s, "panel-1-1")
  expect_gt(px_mm(pn$px1 - pn$px0), 80)
  # one whose columns leave the panels the most of the width keeps them
  #
  s <- layout_scene(
    vplot(d, width = 6, height = 2) |> mark_point(x = x, y = y, color = f)
  )
  expect_length(scene_warnings(s), 0L)
  expect_identical(sum(grepl("^category", drawn_text(s)$label)), 12L)
})

test_that("an aligned composition's collected legend that cannot fit even wrapped goes before the cells' axis rows", {
  d <- data.frame(x = 1:80, y = 1:80, f = factor(sprintf("lev%02d long", 1:80)))
  a <- vplot(d) |> mark_point(x = x, y = y, color = f)
  p <- hconcat(a, a, guides = "collect", width = 6, height = 2)
  s <- layout_scene(p)
  w <- scene_warnings(s)
  expect_match(w, "figure legend", fixed = TRUE)
  # as a lone plot's: the legend goes first, so the cells keep the axis
  # titles and tick labels it alone was crowding out
  expect_no_match(w, "y-axis titles|y tick labels")
  expect_false(any(grepl("^lev", drawn_text(s)$label)))
  expect_length(off_page(s, 6, 2), 0L)
  one <- a
  one@width <- 3
  one@height <- 2
  lone <- layout_scene(one)
  expect_no_match(scene_warnings(lone), "y-axis title|y tick labels")
})

test_that("an aligned composition's collected legend that would squeeze its cells' panels goes before their axis rows", {
  d <- data.frame(
    x = 1:30,
    y = 1:30,
    f = factor(sprintf("level %02d long name", 1:30))
  )
  a <- vplot(d) |> mark_point(x = x, y = y, color = f)
  # split into key columns it fits the height, but the columns take most of
  # the width beside the panels: it goes, as a lone plot's does
  s <- layout_scene(hconcat(a, a, guides = "collect", width = 8, height = 2.5))
  w <- scene_warnings(s)
  expect_match(w, "figure legend", fixed = TRUE)
  expect_no_match(w, "y-axis titles|y tick labels")
  expect_false(any(grepl("^level", drawn_text(s)$label)))
  # with the height for one column it stays
  s <- layout_scene(hconcat(a, a, guides = "collect", width = 8, height = 8))
  expect_length(scene_warnings(s), 0L)
  expect_identical(sum(grepl("^level", drawn_text(s)$label)), 30L)
})

test_that("a composition's collected legend splits its keys into columns below the cells as a lone plot's does", {
  a <- vplot(lf_keys(26)) |>
    mark_point(x = x, y = y, color = f) |>
    theme(legend.position = "bottom", legend.direction = "vertical")
  aligned <- hconcat(a, a, guides = "collect", width = 8, height = 4)
  # (a design takes the independent layout)
  indep <- concat(
    a,
    a,
    design = list(area(1, 1, 1, 1), area(1, 2, 1, 2)),
    guides = "collect",
    width = 8,
    height = 4
  )
  for (p in list(aligned, indep)) {
    # (the collected legend follows the composition's theme)
    s <- layout_scene(
      p |> theme(legend.position = "bottom", legend.direction = "vertical")
    )
    expect_length(scene_warnings(s), 0L)
    tx <- drawn_text(s)
    keys <- tx[grepl("^level", tx$label), ]
    expect_identical(nrow(keys), 26L)
    # in several columns, all below the panels and on the page
    expect_gt(length(unique(round(keys$x0))), 1L)
    pan <- scene_panels(s)
    pan <- pan[grepl("-panel-", pan$name), ]
    expect_gte(min(keys$y0), max(pan$y1) - 0.5)
    expect_length(off_page(s, 8, 4), 0L)
  }
})

test_that("an independent composition's figure legend goes when it overruns", {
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
    s <- layout_scene(p)
    expect_match(scene_warnings(s), "figure legend", fixed = TRUE)
    expect_length(off_page(s, 6, 2.5), 0L)
    expect_false(any(grepl("^lev", drawn_text(s)$label)))
  }
  # a figure legend that fits wraps into columns and stays
  d <- data.frame(x = 1:36, y = 1:36, f = factor(sprintf("level%02d", 1:36)))
  a <- vplot(d) |> mark_point(x = x, y = y, color = f)
  s <- layout_scene(concat(
    a,
    a,
    design = list(area(1, 1, 1, 1), area(1, 2, 1, 2)),
    guides = "collect",
    width = 7,
    height = 3
  ))
  expect_length(scene_warnings(s), 0L)
  expect_identical(sum(grepl("^level", drawn_text(s)$label)), 36L)
})

test_that("a side legend honours a vertical legend.justification", {
  p <- vplot(mtcars, width = 5, height = 4) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    labs(title = "A title", color = "Cylinders")
  at <- function(j) {
    s <- layout_scene(theme(p, legend.justification = j))
    t <- drawn_text(s)
    list(
      top = t$y0[t$label == "Cylinders"],
      bottom = t$y1[t$label == "8"],
      panel = scene_panel(s, "panel-1-1")
    )
  }
  top <- at("top")
  mid <- at("center")
  bot <- at("bottom")
  expect_lt(top$top, mid$top - 10)
  expect_gt(bot$bottom, mid$bottom + 10)
  # it keeps to the panels, clear of the title band
  expect_gte(top$top, top$panel$py0 - 1)
  expect_lte(bot$bottom, bot$panel$py1 + 1)
  expect_equal(at(c(0, 1))$top, top$top)
})

test_that("a legend that goes leaves the x title it has room for", {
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
  s <- layout_scene(p)
  expect_match(scene_warnings(s), "left out the legend", fixed = TRUE)
  expect_false(grepl("x-axis title", scene_warnings(s), fixed = TRUE))
  expect_true(any(grepl("^Gross", drawn_text(s)$label)))
})

test_that("an aligned cell's legend is justified only when it fits", {
  at <- function(n, j) {
    lv <- sprintf("lv%02d", seq_len(n))
    d <- data.frame(x = 1:12, y = 1:12, f = factor(lv)[rep_len(seq_len(n), 12)])
    a <- vplot(d) |> mark_point(x = x, y = y, color = f) |> labs(color = "Cyl")
    p <- hconcat(
      theme(a, legend.justification = j),
      theme(a, legend.position = "none"),
      width = 6.72,
      height = 2.32,
      guides = "keep"
    ) |>
      compose_annotation(title = "Figure title")
    s <- layout_scene(p)
    t <- drawn_text(s)
    list(
      top = t$y0[t$label == "Cyl"],
      off = off_page(s, 6.72, 2.32),
      panel = scene_panel(s, "cell-1-panel-1-1")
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

test_that("a horizontal guide beside the panels is kept from one page width on", {
  b <- vplot(lf_keys(26)) |>
    mark_point(x = x, y = y, color = f) |>
    theme(legend.direction = "horizontal")
  horiz <- function(p) theme(p, legend.direction = "horizontal")
  cases <- list(
    lone = function(w) {
      p <- b
      p@width <- w
      p@height <- 3
      p
    },
    aligned = function(w) {
      horiz(hconcat(b, b, guides = "collect", width = w, height = 3))
    },
    independent = function(w) {
      horiz(concat(
        b,
        b,
        design = list(area(1, 1, 1, 1), area(1, 2, 1, 2)),
        guides = "collect",
        width = w,
        height = 3
      ))
    }
  )
  widths <- seq(4, 9, by = 0.25)
  for (nm in names(cases)) {
    kept <- vapply(
      widths,
      function(w) {
        tx <- drawn_text(layout_scene(cases[[nm]](w)))
        any(grepl("^level", tx$label))
      },
      NA
    )
    # dropped below some width, kept from it on: at most one change, and
    # never from kept to dropped
    expect_lte(sum(diff(kept) != 0), 1L, label = nm)
    expect_false(any(diff(kept) < 0), label = nm)
    # (and 9 in leaves a 26-key guide in rows of five its share)
    expect_true(kept[[length(kept)]], label = nm)
  }
})

test_that("an aligned cell wraps a horizontal guide beside its panels into rows that fit its share of the page", {
  b <- vplot(lf_keys(26)) |>
    mark_point(x = x, y = y, color = f) |>
    theme(legend.direction = "horizontal")
  s <- layout_scene(hconcat(b, b, guides = "keep", width = 16, height = 3))
  tx <- drawn_text(s)
  keys <- tx[grepl("^level", tx$label), ]
  # both cells keep their legends, the keys in several rows
  expect_identical(nrow(keys), 52L)
  expect_gt(length(unique(round(keys$y0))), 1L)
  expect_length(off_page(s, 16, 3), 0L)
  # each legend stays left of the next cell's panel
  pan <- scene_panels(s)
  p2 <- pan[pan$name == "cell-2-panel-1-1", ]
  first <- keys[keys$x1 < p2$x0, ]
  expect_identical(nrow(first), 26L)
})

test_that("a legend that goes for width gives back the y axis it crowded out", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    labs(color = strrep("legend ", 15))
  s <- layout_scene(p)
  w <- scene_warnings(s)
  expect_match(w, "left\\s+out\\s+the\\s+legend")
  expect_no_match(w, "y-axis\\s+title|y\\s+tick\\s+labels")
  tx <- drawn_text(s)$label
  expect_true("mpg" %in% tx)
  expect_true(any(tx %in% c("15", "20", "25", "30", "35")))
  # as without the legend at all
  none <- layout_scene(p |> theme(legend.position = "none"))
  expect_length(scene_warnings(none), 0L)
  expect_equal(
    drawn_panels(s)[, c("x0", "x1", "y0", "y1")],
    drawn_panels(none)[, c("x0", "x1", "y0", "y1")],
    ignore_attr = TRUE
  )
})

test_that("a collected legend that goes for height gives back the cells' x axes", {
  d30 <- data.frame(x = 1:30, y = 1:30, g = factor(sprintf("group %02d", 1:30)))
  a <- vplot(d30) |> mark_point(x = x, y = y, color = g)
  for (wh in list(c(2, 3), c(4, 2), c(6, 1.5))) {
    comp <- hconcat(a, a, width = wh[1], height = wh[2]) |>
      theme(legend.position = "bottom")
    w <- scene_warnings(layout_scene(comp))
    expect_match(w, "legend", info = toString(wh))
    expect_no_match(
      w,
      "x-axis\\s+title|x\\s+tick\\s+labels",
      info = toString(wh)
    )
  }
})

test_that("axis rows come back after a legend goes only while the panels stay readable", {
  d30 <- data.frame(x = 1:30, y = 1:30, g = factor(sprintf("group %02d", 1:30)))
  min_mm <- vellumplot:::.PANEL_MIN_MM
  for (wh in list(c(6, 1.5), c(4, 1.5), c(3, 2), c(2, 1.5))) {
    p <- vplot(d30, width = wh[1], height = wh[2]) |>
      mark_point(x = x, y = y, color = g) |>
      theme(legend.position = "bottom")
    s <- layout_scene(p)
    pn <- drawn_panels(s)
    expect_gte(min(px_mm(pn$y1 - pn$y0)), min_mm - 1e-6)
    expect_gte(min(px_mm(pn$x1 - pn$x0)), min_mm - 1e-6)
    # what the warning still names is really left out
    w <- scene_warnings(s)
    if (!any(grepl("x tick labels", w, fixed = TRUE))) {
      expect_true(any(drawn_text(s)$label %in% c("10", "20", "30")))
    }
  }
  # pages so narrow that the y axis would squeeze the panels under the
  # minimum once the legend has gone: it stays out, and the warning says so
  b <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    labs(color = strrep("legend ", 15))
  narrow <- list(
    plot = S7::set_props(b, width = 0.7, height = 1),
    cells = hconcat(b, b, width = 1.5, height = 1)
  )
  for (nm in names(narrow)) {
    s <- layout_scene(narrow[[nm]])
    pn <- drawn_panels(s)
    expect_gte(min(px_mm(pn$x1 - pn$x0)), min_mm - 1e-6)
    expect_gte(min(px_mm(pn$y1 - pn$y0)), min_mm - 1e-6)
    w <- scene_warnings(s)
    tx <- drawn_text(s)$label
    if (!any(grepl("y-axis\\s+title", w))) {
      expect_true("mpg" %in% tx, info = nm)
    } else {
      expect_false("mpg" %in% tx, info = nm)
    }
    if (!any(grepl("y\\s+tick\\s+labels", w))) {
      expect_true(any(tx %in% c("15", "20", "25", "30", "35")), info = nm)
    }
  }
})

test_that("an axis row that comes back after a legend goes leaves out no title it had room for", {
  # the y rows would narrow the panels until the long x title no longer
  # fits even wrapped: they stay out and the x title is drawn
  p <- vplot(mtcars, width = 3, height = 2) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    labs(
      color = strrep("legend ", 15),
      title = strrep("Title ", 20),
      x = strrep("x title ", 10),
      y = strrep("y title ", 10)
    )
  s <- layout_scene(p)
  expect_no_match(scene_warnings(s), "x-axis\\s+title")
  expect_true(any(startsWith(drawn_text(s)$label, "x title")))
})

test_that("an axis row that comes back after a figure legend goes takes no room from a nested composition's axes", {
  b <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    labs(color = strrep("legend ", 15))
  for (wh in list(c(1, 1), c(1.5, 1), c(1.5, 4))) {
    s <- layout_scene(hconcat(b, vconcat(b, b), width = wh[1], height = wh[2]))
    axes <- grep("axis-y-[0-9]+$", scene_panels(s)$name, value = TRUE)
    # the plot cell's y axis comes back only where the nested cells keep
    # theirs
    if (any(startsWith(axes, "cell-1-"))) {
      expect_true(
        any(startsWith(axes, "cell-2-")) && any(startsWith(axes, "cell-3-")),
        info = toString(wh)
      )
    }
    pn <- drawn_panels(s)
    expect_gte(min(px_mm(pn$x1 - pn$x0)), vellumplot:::.PANEL_MIN_MM - 1e-6)
  }
})
