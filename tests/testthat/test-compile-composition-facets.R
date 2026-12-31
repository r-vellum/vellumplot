# A faceted cell whose panel grid does not line up with its neighbours':
# an aligned cell whose panels collapse into one panel area in the
# directions they do not line up, that area lined up with its neighbours'
# panels (`.comp_cell_collapse()`).

fc_plot <- function(x = "wt", y = "mpg", ...) {
  vplot(transform(mtcars, fcyl = factor(cyl))) |>
    mark_point(x = .data[[x]], y = .data[[y]], ...)
}

test_that("a faceted cell whose panel rows differ lines its panel area up with its neighbours' panels", {
  a <- fc_plot() |> labs(title = "a title")
  b <- fc_plot("hp", "disp") |> labs(x = "a longer x-axis title")
  f3 <- fc_plot() |> facet_wrap(~cyl, ncol = 1)
  comp <- hconcat(a, b, f3, width = 9, height = 4)
  expect_identical(.comp_cell_modes(comp), rep("aligned", 3))
  expect_identical(
    .comp_cell_collapse(comp, .comp_cell_modes(comp))[[3]],
    c(col = FALSE, row = TRUE)
  )
  pn <- drawn_panels(vellum::as_vellum_scene(comp))
  # f3's first panel top is a's panel top (its strip above it merged as a
  # track), its last panel bottom a's panel bottom
  expect_near(drawn_cell(pn, 3)[["t"]], drawn_cell(pn, 1)[["t"]], 0.01)
  expect_near(drawn_cell(pn, 3)[["b"]], drawn_cell(pn, 1)[["b"]], 0.01)
  expect_near(
    drawn_cell(pn, 2)[c("t", "b")],
    drawn_cell(pn, 1)[c("t", "b")],
    0.01
  )
  # its three panels share the area less its strips and spacing between
  f <- pn[grepl("^cell-3-panel-", pn$name), ]
  expect_identical(nrow(f), 3L)
  expect_near(f$y1 - f$y0, f$y1[1] - f$y0[1], 0.01)
  expect_true(all(diff(f$y0[order(f$name)]) > 0))
  # in a tie the cell with fewer panel rows stays aligned panel by panel
  expect_identical(
    .comp_cell_collapse(hconcat(f3, a), c("aligned", "aligned"))[[1]],
    c(col = FALSE, row = TRUE)
  )
})

test_that("a faceted cell whose panel columns differ lines its panel area up with the cell above", {
  a <- fc_plot() |> labs(y = "a long y title\nover two lines")
  f <- fc_plot("hp", "disp") |> facet_wrap(~cyl, nrow = 1)
  comp <- vconcat(a, f, width = 6, height = 6)
  expect_identical(
    .comp_cell_collapse(comp, .comp_cell_modes(comp))[[2]],
    c(col = TRUE, row = FALSE)
  )
  pn <- drawn_panels(vellum::as_vellum_scene(comp))
  expect_near(drawn_cell(pn, 2)[["l"]], drawn_cell(pn, 1)[["l"]], 0.01)
  expect_near(drawn_cell(pn, 2)[["r"]], drawn_cell(pn, 1)[["r"]], 0.01)
})

test_that("a collapsed faceted cell with free scales keeps its inner axes inside its panel area", {
  a <- fc_plot() |> labs(title = "a title")
  ff <- fc_plot("wt", "qsec") |> facet_wrap(~cyl, ncol = 1, scales = "free")
  s <- vellum::as_vellum_scene(hconcat(a, ff, width = 8, height = 5))
  pn <- drawn_panels(s)
  expect_near(
    drawn_cell(pn, 2)[c("t", "b")],
    drawn_cell(pn, 1)[c("t", "b")],
    0.01
  )
  # a's x title sits as close to its labels as beside a plain plot: the x
  # labels under ff's last panel merge with a's, its inner ones stay in
  # its panel area
  plain <- vellum::as_vellum_scene(hconcat(
    a,
    fc_plot("wt", "qsec"),
    width = 8,
    height = 5
  ))
  gap <- function(s) {
    tx <- drawn_text(s)
    tx$y0[tx$label == "wt"][1] - drawn_cell(drawn_panels(s), 1)[["b"]]
  }
  expect_near(gap(s), gap(plain), 0.5)
  # (each of ff's panels draws its own x labels)
  tx <- drawn_text(s)
  expect_true(all(c("2.0", "2.75", "4.0") %in% tx$label))
})

test_that("a collapsed faceted grid with free space shares its panel area by its panels' ranges", {
  a <- fc_plot() |> labs(title = "a title")
  fs <- fc_plot("wt", "qsec") |>
    facet_grid(cyl ~ ., scales = "free_y", space = "free_y")
  pn <- drawn_panels(vellum::as_vellum_scene(hconcat(
    a,
    fs,
    width = 8,
    height = 5
  )))
  expect_near(
    drawn_cell(pn, 2)[c("t", "b")],
    drawn_cell(pn, 1)[c("t", "b")],
    0.01
  )
  f <- pn[grepl("^cell-2-panel-", pn$name), ]
  f <- f[order(f$name), ]
  rng <- vapply(
    split(mtcars$qsec, mtcars$cyl),
    function(v) diff(range(v)),
    1
  )
  h <- f$y1 - f$y0
  expect_identical(order(h), unname(order(rng)))
})

test_that("a collapsed faceted cell on a squeezed page goes through the drops and keeps its legend on the page", {
  a <- fc_plot() |> labs(title = "a title", y = "a long y title")
  f3 <- fc_plot(color = fcyl, shape = factor(gear), size = hp) |>
    facet_wrap(~am, ncol = 1) |>
    labs(caption = "a caption")
  for (wh in list(c(6, 4), c(4, 3), c(3, 2), c(2.5, 1.5))) {
    info <- paste(wh, collapse = " x ")
    s <- layout_scene(hconcat(
      a,
      f3,
      width = wh[1],
      height = wh[2],
      guides = "keep"
    ))
    expect_identical(off_page(s, wh[1], wh[2]), character(), info = info)
    pn <- drawn_panels(s)
    expect_near(
      drawn_cell(pn, 2)[c("t", "b")],
      drawn_cell(pn, 1)[c("t", "b")],
      0.01,
      info = info
    )
    # its y tick labels, thinned per panel, do not overlap (ink)
    tx <- drawn_text(s)
    f <- drawn_cell(pn, 2)
    lab <- tx[
      tx$x1 <= f[["l"]] + 0.5 &
        tx$x0 >= drawn_cell(pn, 1)[["r"]] &
        grepl("^[0-9.]+$", tx$label),
      ,
      drop = FALSE
    ]
    lab <- lab[order(lab$ink_y0), , drop = FALSE]
    expect_true(
      all(utils::head(lab$ink_y1, -1L) <= utils::tail(lab$ink_y0, -1L) + 0.5),
      info = info
    )
  }
  # (on the smallest page its caption goes, as the cells' do)
  expect_match(scene_warnings(s), "caption", all = FALSE)
})

test_that("a collapsed faceted cell lines up with a marginal plot beside it", {
  m <- fc_plot("hp", "disp") |> add_marginal(type = "density")
  f3 <- fc_plot() |> facet_wrap(~cyl, ncol = 1)
  comp <- hconcat(m, f3, width = 8, height = 5)
  expect_identical(.comp_cell_modes(comp), c("aligned", "aligned"))
  s <- vellum::as_vellum_scene(comp)
  pn <- drawn_panels(s)
  main <- pn[pn$name == "cell-1-panel-1-1", ]
  expect_near(drawn_cell(pn, 2)[["t"]], main$y0, 0.01)
  expect_near(drawn_cell(pn, 2)[["b"]], main$y1, 0.01)
  expect_identical(off_page(s, 8, 5), character())
})

test_that("per-panel legends of a collapsed faceted cell are drawn by its panels or collected", {
  df <- data.frame(
    x = 1:12,
    y = c(3, 1, 2, 5, 4, 6, 9, 7, 8, 2, 4, 6),
    g = rep(c("a", "b", "c"), each = 4),
    k = c("p", "q", "r", "q", "s", "t", "u", "u", "v", "p", "p", "w")
  )
  fp <- vplot(df) |>
    mark_point(x = x, y = y, color = k) |>
    facet_wrap(~g, ncol = 1) |>
    resolve_scale(color = "independent")
  q <- fc_plot("hp", "qsec")
  for (w in c(14, 6)) {
    s <- suppressMessages(layout_scene(hconcat(
      q,
      fp,
      guides = "keep",
      width = w,
      height = 5
    )))
    expect_identical(off_page(s, w, 5), character(), info = w)
    pn <- drawn_panels(s)
    expect_near(
      drawn_cell(pn, 2)[c("t", "b")],
      drawn_cell(pn, 1)[c("t", "b")],
      0.01
    )
    # every key is drawn, beside its panel or in the cell's legend
    expect_true(all(c("p", "q", "w") %in% drawn_text(s)$label), info = w)
  }
})

test_that("faceted cells side by side whose panel rows differ collapse them though neither lines up with the plot below", {
  g22 <- fc_plot() |> facet_grid(vs ~ am)
  g32 <- fc_plot() |> facet_grid(cyl ~ am)
  p <- fc_plot()
  comp <- concat(g22, g32, p, p, ncol = 2, width = 8, height = 7)
  collapse <- .comp_cell_collapse(comp, .comp_cell_modes(comp))
  expect_identical(collapse[[1]], c(col = TRUE, row = TRUE))
  expect_identical(collapse[[2]], c(col = TRUE, row = TRUE))
  pn <- drawn_panels(vellum::as_vellum_scene(comp))
  expect_near(
    drawn_cell(pn, 2)[c("t", "b")],
    drawn_cell(pn, 1)[c("t", "b")],
    0.01
  )
  # where the cell beside it lines its panel columns up with the plot
  # below, only the cell that does not collapses, in both directions
  w12 <- fc_plot() |> facet_wrap(~am, ncol = 2)
  w31 <- fc_plot() |> facet_wrap(~cyl, ncol = 1)
  comp <- concat(w12, w31, p, p, ncol = 2)
  collapse <- .comp_cell_collapse(comp, .comp_cell_modes(comp))
  expect_identical(collapse[[1]], c(col = TRUE, row = TRUE))
  expect_identical(collapse[[2]], c(col = FALSE, row = FALSE))
})

test_that("a nested composition built again for its box keeps its faceted cell collapsed", {
  d <- data.frame(
    t = as.Date("2000-01-01") + 0:359,
    v = cumsum(sin(1:360)),
    g = rep(c("a", "b", "c"), 120)
  )
  pd <- vplot(d) |> mark_line(x = t, y = v)
  fd <- pd |> facet_wrap(~g, ncol = 1)
  comp <- vconcat(hconcat(pd, fd), fc_plot(), width = 7, height = 7)
  pn <- drawn_panels(vellum::as_vellum_scene(comp))
  # the faceted cell's first panel top and last panel bottom are the
  # plain cell's beside it
  expect_near(
    drawn_cell(pn, 2)[c("t", "b")],
    drawn_cell(pn, 1)[c("t", "b")],
    0.01
  )
})

test_that("a spanning faceted cell with free scales shares its bottom axis labels' track with the cell below its neighbour", {
  p <- fc_plot()
  ff <- fc_plot("wt", "qsec") |> facet_wrap(~cyl, ncol = 1, scales = "free")
  comp <- concat(ff, p, p, design = "AB\nAC", width = 8, height = 7)
  s <- vellum::as_vellum_scene(comp)
  pn <- drawn_panels(s)
  tx <- drawn_text(s)
  title_gap <- function(k) {
    cell <- drawn_cell(pn, k)
    t <- tx[
      tx$label == "wt" &
        tx$x0 > cell[["l"]] &
        tx$x1 < cell[["r"]] &
        tx$y0 > cell[["b"]],
    ]
    min(t$y0) - cell[["b"]]
  }
  expect_near(drawn_cell(pn, 1)[["b"]], drawn_cell(pn, 3)[["b"]], 0.01)
  # the cell below the neighbour hangs its x title as far below its panel
  # as the cells above do: no track left empty for the spanning cell's
  # labels
  expect_near(title_gap(3), title_gap(2), 0.5)
  expect_near(title_gap(1), title_gap(2), 0.5)
})

test_that("a collapsed faceted cell whose strips outgrow its panel area on a small page keeps to its neighbour's panels and the page", {
  p <- fc_plot() |> labs(title = "p")
  g22 <- fc_plot() |> facet_grid(vs ~ am)
  f6 <- fc_plot() |> facet_wrap(~carb, ncol = 1)
  for (wh in list(c(6, 4), c(5, 3), c(4, 2.5), c(3, 2))) {
    for (left in list(p, g22)) {
      s <- suppressMessages(layout_scene(hconcat(
        left,
        f6,
        width = wh[1],
        height = wh[2]
      )))
      info <- paste(wh, collapse = "x")
      expect_identical(off_page(s, wh[1], wh[2]), character(), info = info)
      pn <- drawn_panels(s)
      expect_true(
        all(pn$y0 >= drawn_cell(pn, 1)[["t"]] - 0.01),
        info = info
      )
      expect_true(
        all(pn$y1 <= drawn_cell(pn, 1)[["b"]] + 0.01),
        info = info
      )
    }
  }
  # a 2x2 of mixed facets, one collapsing its panel rows and one its
  # panel columns, on a tiny page
  fw1 <- fc_plot() |>
    facet_wrap(~cyl, ncol = 1) |>
    labs(title = "a fairly long title here")
  fwr <- fc_plot(color = fcyl) |>
    facet_wrap(~cyl, nrow = 1) |>
    theme(legend.position = "bottom")
  comp <- concat(g22, fw1, fwr, fc_plot(), ncol = 2, width = 2.5, height = 1.5)
  s <- suppressMessages(layout_scene(comp))
  expect_identical(off_page(s, 2.5, 1.5), character())
  pn <- drawn_panels(s)
  expect_true(all(
    pn$y1[startsWith(pn$name, "cell-2-")] <= drawn_cell(pn, 1)[["b"]] + 0.01
  ))
  expect_true(all(
    pn$x1[startsWith(pn$name, "cell-3-")] <= drawn_cell(pn, 1)[["r"]] + 0.01
  ))
})

# The gap (px) between the top of each first-row panel of cell `k` of scene
# `s` and the bottom of the filled rect (its strip) right above it.
strip_gaps <- function(s, k) {
  pn <- drawn_panels(s)
  p <- pn[startsWith(pn$name, sprintf("cell-%d-panel-1-", k)), , drop = FALSE]
  nodes <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
  r <- nodes[nodes$kind == "rect" & nodes$has_fill, , drop = FALSE]
  vapply(
    seq_len(nrow(p)),
    function(j) {
      above <- r[
        r$x0 >= p$x0[j] - 0.01 &
          r$x1 <= p$x1[j] + 0.01 &
          r$y1 <= p$y0[j] + 0.01,
        ,
        drop = FALSE
      ]
      p$y0[j] - max(above$y1)
    },
    1
  )
}

test_that("a facet_grid beside a facet_wrap shares one strip track with it", {
  fg <- fc_plot() |> facet_grid(am ~ vs)
  fw <- fc_plot() |> facet_wrap(~gear, nrow = 2)
  s <- layout_scene(hconcat(fg, fw, width = 9, height = 5))
  pn <- drawn_panels(s)
  expect_near(drawn_cell(pn, 1)[["t"]], drawn_cell(pn, 2)[["t"]], 0.01)
  # both cells' strips touch their panels: no second strip row stacked
  # between the grid's strips and its panels
  expect_near(strip_gaps(s, 1), 0, 0.01)
  expect_near(strip_gaps(s, 2), 0, 0.01)
  # so the panels are as tall as those of two facet_wrap()s side by side
  ww <- drawn_panels(layout_scene(hconcat(fw, fw, width = 9, height = 5)))
  h <- function(pn) drawn_cell(pn, 2)[["b"]] - drawn_cell(pn, 2)[["t"]]
  expect_gte(h(pn), h(ww) - 0.01)
  # a spanning grid's strips share the wrap's track in its first row
  sp <- layout_scene(concat(
    fg,
    fw,
    fc_plot(),
    design = "AB\nAC",
    width = 9,
    height = 6
  ))
  pn <- drawn_panels(sp)
  expect_near(drawn_cell(pn, 1)[["t"]], drawn_cell(pn, 2)[["t"]], 0.01)
  expect_near(strip_gaps(sp, 1), 0, 0.01)
  expect_near(strip_gaps(sp, 2), 0, 0.01)
})

test_that("a facet_grid beside a facet_wrap with a tall legend or marginals keeps its strips on its panels and the page", {
  fg <- fc_plot() |> facet_grid(am ~ vs)
  fw <- vplot(transform(mtcars, carb_f = factor(carb))) |>
    mark_point(x = wt, y = mpg, color = carb_f) |>
    facet_wrap(~gear, nrow = 2)
  for (wh in list(c(9, 5), c(6, 3))) {
    s <- suppressMessages(layout_scene(hconcat(
      fg,
      fw,
      width = wh[1],
      height = wh[2]
    )))
    info <- paste(wh, collapse = "x")
    expect_identical(off_page(s, wh[1], wh[2]), character(), info = info)
    pn <- drawn_panels(s)
    expect_near(
      drawn_cell(pn, 1)[["t"]],
      drawn_cell(pn, 2)[["t"]],
      0.01,
      info = info
    )
    expect_near(strip_gaps(s, 1), 0, 0.01, info = info)
  }
  pm <- fc_plot() |> add_marginal(type = "density")
  for (f in list(fg, fw)) {
    s <- suppressMessages(layout_scene(hconcat(pm, f, width = 9, height = 5)))
    expect_identical(off_page(s, 9, 5), character())
    pn <- drawn_panels(s)
    expect_near(drawn_cell(pn, 1)[["t"]], drawn_cell(pn, 2)[["t"]], 0.01)
    expect_near(strip_gaps(s, 2), 0, 0.01)
  }
})

test_that("a cell with marginal plots beside faceted cells keeps its panel and they collapse theirs", {
  fg <- fc_plot() |> facet_grid(am ~ vs)
  fw <- fc_plot() |> facet_wrap(~gear, nrow = 2)
  m <- fc_plot() |> add_marginal()
  mt <- fc_plot() |> add_marginal(sides = "t")
  mr <- fc_plot() |> add_marginal(sides = "r")
  cases <- list(
    list(comp = hconcat(m, fg, fw, width = 9, height = 4), edges = c("t", "b")),
    list(
      comp = hconcat(fg, fw, mt, width = 9, height = 4),
      edges = c("t", "b")
    ),
    list(comp = vconcat(m, fg, fw, width = 5, height = 9), edges = c("l", "r")),
    list(comp = vconcat(fg, mr, fw, width = 5, height = 9), edges = c("l", "r"))
  )
  for (k in seq_along(cases)) {
    comp <- cases[[k]]$comp
    marg <- which(vapply(comp@plots, function(p) !is.null(p@marginal), NA))
    collapse <- .comp_cell_collapse(comp, .comp_cell_modes(comp))
    expect_false(any(collapse[[marg]]), info = k)
    s <- layout_scene(comp)
    expect_identical(
      off_page(s, comp@width, comp@height),
      character(),
      info = k
    )
    pn <- drawn_panels(s)
    e <- cases[[k]]$edges
    for (j in setdiff(1:3, marg)) {
      expect_true(any(collapse[[j]]), info = k)
      expect_near(drawn_cell(pn, j)[e], drawn_cell(pn, marg)[e], 0.01, info = k)
    }
  }
})

test_that("a marginal plot keeps faceted neighbours panel by panel in the direction its marginal adds no track", {
  fg <- fc_plot() |> facet_grid(am ~ vs)
  fw <- fc_plot() |> facet_wrap(~gear, nrow = 2)
  mt <- fc_plot() |> add_marginal(sides = "t")
  mr <- fc_plot() |> add_marginal(sides = "r")
  # the edges (px) of cell `k`'s panel rows (`"y"`) or columns (`"x"`)
  edges <- function(pn, k, xy) {
    p <- pn[startsWith(pn$name, sprintf("cell-%d-panel-", k)), , drop = FALSE]
    lo <- if (xy == "y") p$y0 else p$x0
    hi <- if (xy == "y") p$y1 else p$x1
    sort(unique(round(c(lo, hi), 2)))
  }
  cases <- list(
    hconcat_right = list(hconcat(mr, fg, fw, width = 9, height = 4), "y"),
    vconcat_top_grids = list(vconcat(mt, fg, fg, width = 5, height = 9), "x"),
    vconcat_top = list(vconcat(mt, fg, fw, width = 5, height = 9), "x")
  )
  for (nm in names(cases)) {
    comp <- cases[[nm]][[1]]
    collapse <- .comp_cell_collapse(comp, .comp_cell_modes(comp))
    # the faceted cells keep their panel grids, the marginal plot's panel
    # area gives way
    expect_false(any(collapse[[2]]), info = nm)
    expect_false(any(collapse[[3]]), info = nm)
    pn <- drawn_panels(layout_scene(comp))
    xy <- cases[[nm]][[2]]
    expect_length(edges(pn, 2, xy), 4L)
    expect_near(edges(pn, 2, xy), edges(pn, 3, xy), 0.01, info = nm)
  }
})

test_that("faceted cells' strip labels that do not fit a tiny page are left out with a warning naming them", {
  g <- cars_by_cyl() |> facet_grid(vs ~ am, labeller = label_both)
  wr <- cars_by_cyl() |> facet_wrap(~cyl, labeller = label_both)
  strips <- c("vs: 0", "vs: 1", "am: 0", "am: 1", "cyl: 4", "cyl: 6", "cyl: 8")
  for (wh in list(c(0.8, 0.4), c(1.2, 0.24), c(1.2, 0.6), c(1.6, 0.4))) {
    s <- layout_scene(hconcat(g, wr, width = wh[1], height = wh[2]))
    info <- paste(wh, collapse = " x ")
    expect_identical(off_page(s, wh[1], wh[2]), character(), info = info)
    gone <- setdiff(strips, drawn_text(s)$label)
    told <- any(grepl(
      "left\\s+out.*\\bcell\\s+strip\\s+labels\\b",
      scene_warnings(s)
    ))
    expect_identical(told, length(gone) > 0L, info = info)
  }
})
