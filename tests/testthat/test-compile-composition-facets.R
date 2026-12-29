# A faceted cell whose panel grid does not line up with its neighbours':
# an aligned cell whose panels collapse into one panel area in the
# directions they do not line up, that area lined up with its neighbours'
# panels (`.comp_cell_collapse()`).

fc_plot <- function(x = "wt", y = "mpg", ...) {
  vplot(transform(mtcars, fcyl = factor(cyl))) |>
    mark_point(x = .data[[x]], y = .data[[y]], ...)
}

# The panel boxes (px) of scene `s` as drawn: each named panel's
# background, the largest filled rect inside the panel's model box.
fc_panels <- function(s) {
  pn <- scene_panels(s)
  pn <- pn[grepl("^cell-[0-9]+-panel-[0-9]+-[0-9]+$", pn$name), , drop = FALSE]
  nodes <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
  r <- nodes[nodes$kind == "rect" & nodes$has_fill, , drop = FALSE]
  out <- lapply(seq_len(nrow(pn)), function(k) {
    hit <- r[
      r$x0 >= pn$x0[k] - 0.01 &
        r$x1 <= pn$x1[k] + 0.01 &
        r$y0 >= pn$y0[k] - 0.01 &
        r$y1 <= pn$y1[k] + 0.01,
      ,
      drop = FALSE
    ]
    hit <- hit[which.max((hit$x1 - hit$x0) * (hit$y1 - hit$y0)), ]
    data.frame(
      name = pn$name[k],
      x0 = hit$x0,
      x1 = hit$x1,
      y0 = hit$y0,
      y1 = hit$y1
    )
  })
  do.call(rbind, out)
}

# The drawn panel boxes of cell `k`: its first and last panel's edges.
fc_cell <- function(pn, k) {
  p <- pn[grepl(sprintf("^cell-%d-panel-", k), pn$name), , drop = FALSE]
  c(l = min(p$x0), r = max(p$x1), t = min(p$y0), b = max(p$y1))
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
  pn <- fc_panels(vellum::as_vellum_scene(comp))
  # f3's first panel top is a's panel top (its strip above it merged as a
  # track), its last panel bottom a's panel bottom
  expect_near(fc_cell(pn, 3)[["t"]], fc_cell(pn, 1)[["t"]], 0.01)
  expect_near(fc_cell(pn, 3)[["b"]], fc_cell(pn, 1)[["b"]], 0.01)
  expect_near(fc_cell(pn, 2)[c("t", "b")], fc_cell(pn, 1)[c("t", "b")], 0.01)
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
  pn <- fc_panels(vellum::as_vellum_scene(comp))
  expect_near(fc_cell(pn, 2)[["l"]], fc_cell(pn, 1)[["l"]], 0.01)
  expect_near(fc_cell(pn, 2)[["r"]], fc_cell(pn, 1)[["r"]], 0.01)
})

test_that("a collapsed faceted cell with free scales keeps its inner axes inside its panel area", {
  a <- fc_plot() |> labs(title = "a title")
  ff <- fc_plot("wt", "qsec") |> facet_wrap(~cyl, ncol = 1, scales = "free")
  s <- vellum::as_vellum_scene(hconcat(a, ff, width = 8, height = 5))
  pn <- fc_panels(s)
  expect_near(fc_cell(pn, 2)[c("t", "b")], fc_cell(pn, 1)[c("t", "b")], 0.01)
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
    tx$y0[tx$label == "wt"][1] - fc_cell(fc_panels(s), 1)[["b"]]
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
  pn <- fc_panels(vellum::as_vellum_scene(hconcat(
    a,
    fs,
    width = 8,
    height = 5
  )))
  expect_near(fc_cell(pn, 2)[c("t", "b")], fc_cell(pn, 1)[c("t", "b")], 0.01)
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
    pn <- fc_panels(s)
    expect_near(
      fc_cell(pn, 2)[c("t", "b")],
      fc_cell(pn, 1)[c("t", "b")],
      0.01,
      info = info
    )
    # its y tick labels, thinned per panel, do not overlap (ink)
    tx <- drawn_text(s)
    f <- fc_cell(pn, 2)
    lab <- tx[
      tx$x1 <= f[["l"]] + 0.5 &
        tx$x0 >= fc_cell(pn, 1)[["r"]] &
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
  pn <- fc_panels(s)
  main <- pn[pn$name == "cell-1-panel-1-1", ]
  expect_near(fc_cell(pn, 2)[["t"]], main$y0, 0.01)
  expect_near(fc_cell(pn, 2)[["b"]], main$y1, 0.01)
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
    pn <- fc_panels(s)
    expect_near(fc_cell(pn, 2)[c("t", "b")], fc_cell(pn, 1)[c("t", "b")], 0.01)
    # every key is drawn, beside its panel or in the cell's legend
    expect_true(all(c("p", "q", "w") %in% drawn_text(s)$label), info = w)
  }
})
