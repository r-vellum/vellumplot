# A cell whose panel area holds its own tracks (a collapsed faceted cell's
# strips and axes, a partly freed cell's axis): the grid grows that area to
# hold them and its panels' floor, out of the other panels down to their
# floors, and the layout solve counts what it cannot give
# (`.comp_grow_regions()`, `.comp_floor_tracks()`).

rg_plot <- function(x = "wt", y = "mpg") {
  vplot(mtcars) |> mark_point(x = .data[[x]], y = .data[[y]])
}
rg_f3 <- function() {
  rg_plot() |> facet_wrap(~cyl, ncol = 1)
}
rg_long <- function() {
  rg_plot("hp", "disp") |>
    labs(y = "a rather long y axis title\nover two lines")
}
# (the least panel size, px)
rg_min_px <- .PANEL_MIN_MM / 25.4 * 96

# The panels of cell `k` of drawn panels `pn`, top to bottom.
rg_panels <- function(pn, k) {
  p <- pn[startsWith(pn$name, sprintf("cell-%d-panel-", k)), , drop = FALSE]
  p[order(p$y0, p$x0), , drop = FALSE]
}

# The height (px) of cell `k`'s panel area in drawn panels `pn`.
rg_height <- function(pn, k) {
  d <- drawn_cell(pn, k)
  d[["b"]] - d[["t"]]
}

test_that("a collapsed faceted cell takes room from the other row's panels before its rows go or its strips shrink", {
  a <- rg_plot()
  pb <- rg_plot("hp", "disp") |> labs(y = "two-line\ny title")
  p <- rg_plot("qsec", "drat")
  gaps <- function(pn) {
    f <- rg_panels(pn, 2)
    f$y0[-1] - f$y1[-nrow(f)]
  }
  roomy <- drawn_panels(layout_scene(
    concat(a, rg_f3(), pb, p, ncol = 2, width = 6, height = 6)
  ))
  for (h in c(3, 2.5, 2)) {
    s <- layout_scene(concat(
      a,
      rg_f3(),
      pb,
      p,
      ncol = 2,
      width = 6,
      height = h
    ))
    pn <- drawn_panels(s)
    info <- paste(h, "in")
    # its strips and spacing between its panels keep their size, and each
    # of its panels keeps the least panel size
    expect_near(gaps(pn), gaps(roomy), 0.5, info = info)
    expect_true(
      all(rg_panels(pn, 2)$y1 - rg_panels(pn, 2)$y0 >= rg_min_px - 0.2),
      info = info
    )
    # the other row gives it room down to its own floor, and its area
    # still lines up with its neighbour's panel
    expect_gte(rg_height(pn, 3), rg_min_px - 0.2)
    expect_near(
      drawn_cell(pn, 2)[c("t", "b")],
      drawn_cell(pn, 1)[c("t", "b")],
      0.01
    )
    expect_length(off_page(s, 6, h), 0L)
  }
  # where the other row can give all it needs, no row goes
  s <- layout_scene(concat(a, rg_f3(), pb, p, ncol = 2, width = 6, height = 3))
  expect_length(scene_warnings(s), 0L)
})

# (guards the y titles of the rows that give room: they rewrap to the
# shorter rows or go, rather than run off the page)
test_that("a collapsed faceted cell that grows leaves the rows that shrink with their titles on the page", {
  a <- rg_plot()
  pb <- rg_plot("hp", "disp") |> labs(y = "two-line\ny title")
  p <- rg_plot("qsec", "drat")
  for (h in c(2, 1.75, 1.5)) {
    s <- layout_scene(concat(
      a,
      rg_f3(),
      pb,
      p,
      ncol = 2,
      width = 6,
      height = h
    ))
    # the y title of the row that gave room wraps to it or goes, and no
    # text runs off the page
    expect_identical(off_page(s, 6, h), character(), info = paste(h, "in"))
  }
})

test_that("the panels a collapsed cell takes room from keep the ratio of their heights", {
  a <- rg_plot()
  p <- rg_plot("qsec", "drat")
  # the rows' weights scaled alike, and page heights where the collapsed
  # row grows past its share
  cases <- list(
    list(heights = c(1, 3, 1), h = c(4, 3, 2.5, 2, 1.75)),
    list(heights = c(2, 6, 2), h = c(4, 2.5, 2)),
    list(heights = c(0.5, 1.5, 0.5), h = c(4, 2.5, 2))
  )
  for (cs in cases) {
    for (h in cs$h) {
      s <- layout_scene(concat(
        a,
        rg_f3(),
        a,
        p,
        a,
        p,
        ncol = 2,
        heights = cs$heights,
        width = 5,
        height = h
      ))
      pn <- drawn_panels(s)
      info <- paste(paste(cs$heights, collapse = ":"), h, "in")
      # the rows of weights 3 and 1 keep that ratio, and the lighter one
      # its floor
      expect_near(rg_height(pn, 3) / rg_height(pn, 5), 3, 0.03, info = info)
      expect_gte(rg_height(pn, 5), rg_min_px - 0.2)
      # the collapsed row grew: it is taller than the row of its own
      # weight, and unless the solve reports the panels still short each
      # of its panels keeps the floor
      expect_gt(rg_height(pn, 1), rg_height(pn, 5) + 5)
      still <- grepl("still\\s+have", paste(scene_warnings(s), collapse = " "))
      if (!still) {
        expect_true(
          all(rg_panels(pn, 2)$y1 - rg_panels(pn, 2)$y0 >= rg_min_px - 0.2),
          info = info
        )
      }
      expect_length(off_page(s, 5, h), 0L)
    }
  }
})

test_that("a collapsed cell whose panels differ in height gives its smallest panel the floor", {
  a <- rg_plot()
  p <- rg_plot("qsec", "drat")
  fs <- rg_plot() |>
    facet_grid(rows = vars(cyl), scales = "free_y", space = "free_y")
  for (h in c(3, 2.5)) {
    s <- layout_scene(concat(a, fs, a, p, ncol = 2, width = 6, height = h))
    pn <- drawn_panels(s)
    f <- rg_panels(pn, 2)
    # its panels keep their unequal heights, the smallest at the floor
    expect_gt(max(f$y1 - f$y0), min(f$y1 - f$y0) + 1, label = paste(h, "in"))
    expect_gte(min(f$y1 - f$y0), rg_min_px - 0.2)
    expect_length(off_page(s, 6, h), 0L)
  }
})

test_that("a panel area that holds its own tracks never shrinks on a larger page that drops the same", {
  a <- rg_plot()
  pb <- rg_plot("hp", "disp") |> labs(y = "two-line\ny title")
  p <- rg_plot("qsec", "drat")
  # `size(s)` of each scene of `comp(x)` over `xs`: no smaller on a larger
  # page whose drops are the same (dropping more frees room, so a smaller
  # page that drops more may give more)
  sweep <- function(xs, comp, size) {
    got <- lapply(xs, function(x) {
      s <- layout_scene(comp(x))
      list(size = size(s), drops = paste(scene_warnings(s), collapse = " "))
    })
    sizes <- vapply(got, `[[`, 1, "size")
    drops <- vapply(got, `[[`, "", "drops")
    same <- drops[-1] == drops[-length(drops)]
    expect_true(any(same))
    # (within the pixel snapping of the drawn boxes)
    expect_true(
      all(diff(sizes)[same] >= -1),
      info = paste(round(sizes), collapse = " ")
    )
    sizes
  }
  hs <- seq(1.5, 4, by = 0.125)
  # a collapsed cell's panel area
  sweep(
    hs,
    function(h) concat(a, rg_f3(), pb, p, ncol = 2, width = 6, height = h),
    function(s) rg_height(drawn_panels(s), 2)
  )
  # (which grows past the other row's panels, of the same weight, on the
  # shorter pages of the sweep)
  pn <- drawn_panels(layout_scene(
    concat(a, rg_f3(), pb, p, ncol = 2, width = 6, height = 3)
  ))
  expect_gt(rg_height(pn, 2), rg_height(pn, 3) + 20)
  # a spanning cell's
  sweep(
    hs,
    function(h) {
      concat(rg_f3(), a, p, a, p, design = "AB\nAC\nDE", width = 6, height = h)
    },
    function(s) rg_height(drawn_panels(s), 1)
  )
  # (its rows, which B and C share, grow past the third row of the same
  # weight)
  pn <- drawn_panels(layout_scene(
    concat(rg_f3(), a, p, a, p, design = "AB\nAC\nDE", width = 6, height = 2.5)
  ))
  expect_gt(rg_height(pn, 2), rg_height(pn, 4) + 3)
  # a partly freed cell's panel with its own axis in it, from the page's
  # left margin to its panel's right edge
  sweep(
    seq(2, 6, by = 0.25),
    function(w) {
      hconcat(free(rg_long(), side = "l"), a, p, width = w, height = 3)
    },
    function(s) drawn_cell(drawn_panels(s), 1)[["r"]]
  )
})

test_that("a plot freed on the left of a narrow composition keeps its tick labels", {
  a <- rg_plot()
  for (w in c(1.2, 1.4)) {
    s <- layout_scene(vconcat(
      a,
      free(rg_long(), side = "l"),
      width = w,
      height = 2.5
    ))
    info <- paste(w, "in")
    # its own axis takes its room in its panel area, which the drops see:
    # the titles go, its tick labels stay
    expect_no_match(
      paste(scene_warnings(s), collapse = " "),
      "tick\\s+labels",
      info = info
    )
    pn <- drawn_panels(s)
    b <- drawn_cell(pn, 2)
    tx <- drawn_text(s)
    left <- tx[tx$x1 <= b[["l"]] & tx$y0 >= b[["t"]] & tx$y1 <= b[["b"]], ]
    expect_gt(nrow(left), 0L)
    expect_gte(b[["r"]] - b[["l"]], rg_min_px - 0.2)
    expect_length(off_page(s, w, 2.5), 0L)
  }
})

test_that("a plot freed on the left takes its axis out of its own panel area, not its neighbour's", {
  a <- rg_plot()
  p <- rg_plot("qsec", "drat")
  for (wh in list(c(8, 6), c(6, 4))) {
    w <- wh[1]
    h <- wh[2]
    pn <- drawn_panels(layout_scene(
      vconcat(a, free(rg_long(), side = "l"), width = w, height = h)
    ))
    alone <- drawn_panels(layout_scene(vconcat(a, a, width = w, height = h)))
    info <- paste(w, "x", h, "in")
    # a's panel stays where it is beside a cell like itself; b's starts
    # right of it, past b's own wider axis, and both end together
    expect_near(
      drawn_cell(pn, 1)[["l"]],
      drawn_cell(alone, 1)[["l"]],
      0.01,
      info = info
    )
    expect_gt(drawn_cell(pn, 2)[["l"]], drawn_cell(pn, 1)[["l"]] + 5)
    expect_near(
      drawn_cell(pn, 2)[["r"]],
      drawn_cell(pn, 1)[["r"]],
      0.01,
      info = info
    )
  }
  # side by side, its axis comes out of its own column: its panel is
  # narrower than its neighbours', which keep theirs equal
  pn <- drawn_panels(layout_scene(
    hconcat(a, free(rg_long(), side = "l"), p, width = 8, height = 4)
  ))
  wd <- function(k) drawn_cell(pn, k)[["r"]] - drawn_cell(pn, k)[["l"]]
  expect_near(wd(3), wd(1), 0.01)
  expect_lt(wd(2), wd(1) - 5)
  expect_near(
    drawn_cell(pn, 2)[c("t", "b")],
    drawn_cell(pn, 1)[c("t", "b")],
    0.01
  )
})

test_that("a plot freed on the left beside plain plots keeps its panel above the floor while theirs can give room", {
  a <- rg_plot()
  p <- rg_plot("qsec", "drat")
  for (w in c(2.5, 3, 4, 6)) {
    s <- layout_scene(
      hconcat(a, free(rg_long(), side = "l"), p, width = w, height = 3)
    )
    pn <- drawn_panels(s)
    wd <- function(k) drawn_cell(pn, k)[["r"]] - drawn_cell(pn, k)[["l"]]
    info <- paste(w, "in")
    # its tops and bottoms match theirs; its panel keeps the floor, and
    # the plain panels stay equal to each other
    expect_near(
      drawn_cell(pn, 2)[c("t", "b")],
      drawn_cell(pn, 1)[c("t", "b")],
      0.01,
      info = info
    )
    expect_gte(wd(2), rg_min_px - 0.2)
    expect_near(wd(3), wd(1), 0.01, info = info)
    expect_length(off_page(s, w, 3), 0L)
  }
})

test_that("a freed plot's panel grows with the page from its floor, its share coming down to its neighbours'", {
  a <- rg_plot()
  p <- rg_plot("qsec", "drat")
  ws <- seq(2.6, 8, by = 0.2)
  got <- lapply(ws, function(w) {
    s <- layout_scene(
      hconcat(free(rg_long(), side = "l"), a, p, width = w, height = 3)
    )
    pn <- drawn_panels(s)
    d <- function(k) drawn_cell(pn, k)
    # (the freed cell's share: its panel and the axis inside its area,
    # from the page's left margin, against a plain neighbour's panel)
    list(
      size = c(
        panel = d(1)[["r"]] - d(1)[["l"]],
        share = d(1)[["r"]],
        other = d(2)[["r"]] - d(2)[["l"]]
      ),
      drops = paste(scene_warnings(s), collapse = " ")
    )
  })
  # (the pages that drop nothing, as the widest: a narrower one that drops
  # a title frees room, which may give the freed panel more)
  drops <- vapply(got, `[[`, "", "drops")
  keep <- drops == drops[length(drops)]
  expect_lte(ws[which(keep)[1]], 3.4)
  ws <- ws[keep]
  sz <- vapply(got[keep], `[[`, c(panel = 0, share = 0, other = 0), "size")
  info <- paste(round(sz["panel", ]), collapse = " ")
  # its panel never shrinks on a wider page, nor goes under its floor, and
  # it grows well before its share of the width alone would hold its axis
  expect_true(all(diff(sz["panel", ]) >= -1), info = info)
  expect_true(all(sz["panel", ] >= rg_min_px - 0.2), info = info)
  later <- which(ws >= ws[1] + 0.8)[1]
  expect_gt(sz["panel", later], sz["panel", 1] + 10)
  # its share comes down towards the neighbour's panel as the page widens
  ratio <- sz["share", ] / sz["other", ]
  expect_true(all(diff(ratio) <= 0.02), info = info)
  expect_lt(ratio[length(ratio)], ratio[1])
})

test_that("a nested composition with a freed plot keeps its tick labels and gets no panel area of its own", {
  a <- rg_plot()
  p <- rg_plot("qsec", "drat")
  for (w in c(2.6, 3, 3.5)) {
    s <- layout_scene(
      hconcat(
        vconcat(a, free(rg_long(), side = "l")),
        p,
        width = w,
        height = 2.5
      )
    )
    info <- paste(w, "in")
    expect_no_match(
      paste(scene_warnings(s), collapse = " "),
      "tick\\s+labels",
      info = info
    )
    pn <- drawn_panels(s)
    for (k in 1:3) {
      d <- drawn_cell(pn, k)
      expect_gte(d[["r"]] - d[["l"]], rg_min_px - 0.2)
    }
    expect_length(off_page(s, w, 2.5), 0L)
  }
  # on narrower pages it may drop less than it did, but nothing runs off
  # the page and its panels keep some width
  for (wh in list(c(2, 4), c(1.5, 3))) {
    s <- layout_scene(hconcat(
      vconcat(a, free(rg_long(), side = "l")),
      p,
      width = wh[1],
      height = wh[2]
    ))
    expect_identical(off_page(s, wh[1], wh[2]), character())
    pn <- drawn_panels(s)
    expect_true(all(pn$x1 > pn$x0 & pn$y1 > pn$y0))
  }
  # neither a nested composition nor a block asks the grid for room
  comp <- hconcat(
    vconcat(a, free(rg_long(), side = "l")),
    rg_plot() |> coord_fixed(),
    free(rg_long(), side = "l"),
    width = 6,
    height = 3
  )
  ctx <- .compile_ctx()
  old <- .ctx_bind(ctx)
  on.exit(.ctx_bind(old))
  cp <- .comp_plans(comp, ctx = ctx)
  glo <- .composition_grid(
    cp$plans,
    comp,
    .resolve_theme(.comp_figure_theme(comp))
  )
  cells <- vapply(
    .comp_region_floors(glo$widths, glo$map, "col"),
    `[[`,
    1L,
    "cell"
  )
  expect_identical(cells, 3L)
  expect_length(.comp_region_floors(glo$heights, glo$map, "row"), 0L)
})

# (guards the cells the growth reaches into but does not size: a marginal
# plot's tracks, a spanning area's alignment and a tall legend beside a
# grown panel area keep to the page; no mutant of the growth itself is
# expected to show here)
test_that("compositions with marginal plots, spanning areas and tall side legends keep to the page", {
  a <- rg_plot()
  pb <- rg_plot("hp", "disp") |> labs(y = "two-line\ny title")
  p <- rg_plot("qsec", "drat")
  leg <- vplot(transform(mtcars, g = factor(rep(1:16, 2)))) |>
    mark_point(x = wt, y = mpg, color = g)
  f3leg <- vplot(transform(mtcars, g = factor(rep(1:16, 2)))) |>
    mark_point(x = wt, y = mpg, color = g) |>
    facet_wrap(~cyl, ncol = 1)
  cases <- list(
    marginal = function() {
      concat(add_marginal(a, type = "density"), rg_f3(), pb, p, ncol = 2)
    },
    span = function() concat(rg_f3(), a, p, design = "AB\nAC"),
    span_freed = function() {
      concat(free(rg_long(), side = "l"), a, p, design = "AB\nAC")
    },
    tall_legend = function() hconcat(free(leg, side = "l"), a),
    tall_legend_collapsed = function() concat(a, f3leg, pb, p, ncol = 2)
  )
  for (nm in names(cases)) {
    for (wh in list(c(8, 6), c(6, 4), c(4, 3), c(6, 2), c(3, 2.5))) {
      x <- cases[[nm]]()
      x@width <- wh[1]
      x@height <- wh[2]
      s <- layout_scene(x)
      info <- paste(nm, wh[1], "x", wh[2], "in")
      expect_identical(off_page(s, wh[1], wh[2]), character(), info = info)
      pn <- drawn_panels(s)
      pn <- pn[!grepl("legend", pn$name), , drop = FALSE]
      expect_true(all(pn$x1 > pn$x0 & pn$y1 > pn$y0), info = info)
    }
  }
  # a spanning area lines up with the panels it spans on every page
  for (h in c(6, 3, 2)) {
    pn <- drawn_panels(layout_scene(
      concat(rg_f3(), a, p, design = "AB\nAC", width = 6, height = h)
    ))
    expect_near(drawn_cell(pn, 1)[["t"]], drawn_cell(pn, 2)[["t"]], 0.01)
    expect_near(drawn_cell(pn, 1)[["b"]], drawn_cell(pn, 3)[["b"]], 0.01)
  }
})

test_that("a freed or collapsed cell keeps its inside legend in its panel area while the other panels can give room", {
  a <- rg_plot()
  p <- rg_plot("qsec", "drat")
  pb <- rg_plot("hp", "disp") |> labs(y = "two-line\ny title")
  keyed <- vplot(transform(mtcars, g = factor(cyl))) |>
    mark_point(x = wt, y = mpg, color = g) |>
    theme(legend.position = "inside")
  lin <- keyed |> labs(y = "long\ny title")
  fin <- keyed |> facet_wrap(~am, ncol = 1)
  cases <- list(
    list(hconcat(a, free(lin, side = "l"), p, guides = "keep"), 3, 2.5, 2),
    list(hconcat(a, free(lin, side = "l"), p, guides = "keep"), 3.5, 2.5, 2),
    list(concat(a, fin, pb, p, ncol = 2, guides = "keep"), 2.5, 2, 2)
  )
  for (cs in cases) {
    x <- cs[[1]]
    x@width <- cs[[2]]
    x@height <- cs[[3]]
    s <- layout_scene(x)
    info <- paste(cs[[2]], "x", cs[[3]], "in")
    expect_no_match(
      paste(scene_warnings(s), collapse = " "),
      "legend",
      info = info
    )
    # its title and keys are drawn inside the cell's panel area
    d <- drawn_cell(drawn_panels(s), cs[[4]])
    tx <- drawn_text(s)
    keys <- tx[
      tx$label %in%
        c("g", "4", "6", "8") &
        tx$x0 >= d[["l"]] - 0.5 &
        tx$x1 <= d[["r"]] + 0.5 &
        tx$y0 >= d[["t"]] - 0.5 &
        tx$y1 <= d[["b"]] + 0.5,
      ,
      drop = FALSE
    ]
    expect_setequal(keys$label, c("g", "4", "6", "8"))
    expect_length(off_page(s, cs[[2]], cs[[3]]), 0L)
  }
})

test_that("a panel area grows where its share of the grid falls short of its need, and with the page past it", {
  units <- c(
    vellum::vl_unit(5, "mm"),
    vellum::vl_unit(1, "null"),
    vellum::vl_unit(3, "mm"),
    vellum::vl_unit(1, "null"),
    vellum::vl_unit(5, "mm")
  )
  floors <- list(list(cell = 1L, idx = 2L, need = 40))
  # (the content is 13 mm of fixed tracks and the flexible room)
  share <- function(u, avail) {
    p <- .unit_parts(u)
    room <- avail - sum(p$mm[p$weight == 0])
    p$weight * room / sum(p$weight)
  }
  # its share holds its need with room to spare: the tracks are as they
  # were
  expect_identical(.comp_grow_regions(units, floors, c(2L, 4L), 200), units)
  # its share falls short: it takes its need, and past the other track's
  # floor grows at half that track's rate
  for (avail in c(63, 120)) {
    got <- share(.comp_grow_regions(units, floors, c(2L, 4L), avail), avail)
    expect_gt(got[4], .PANEL_MIN_MM)
    expect_near(
      got[2] - 40,
      .REGION_GROW_SHARE * (got[4] - .PANEL_MIN_MM),
      1e-4
    )
    expect_near(sum(got), avail - 13, 1e-4)
  }
  # the other track stops at its floor; the area takes what is left
  got <- share(.comp_grow_regions(units, floors, c(2L, 4L), 40), 40)
  expect_near(got[c(2, 4)], c(27 - .PANEL_MIN_MM, .PANEL_MIN_MM), 1e-6)
  # nothing to take from: unchanged
  expect_identical(.comp_grow_regions(units, floors, c(2L, 4L), Inf), units)
  both <- list(list(cell = 1L, idx = c(2L, 4L), need = 40))
  expect_identical(.comp_grow_regions(units, both, c(2L, 4L), 40), units)
  # a larger content never gives the area less
  area <- vapply(
    seq(20, 140, by = 5),
    function(avail) {
      share(.comp_grow_regions(units, floors, c(2L, 4L), avail), avail)[2]
    },
    1
  )
  # (the weights keep about seven digits)
  expect_true(all(diff(area) >= -1e-4))
  # and once its need holds, its share comes down towards the other
  # track's as the content grows, reaching it
  ratio <- vapply(
    seq(60, 200, by = 5),
    function(avail) {
      got <- share(.comp_grow_regions(units, floors, c(2L, 4L), avail), avail)
      got[2] / got[4]
    },
    1
  )
  expect_true(all(diff(ratio) <= 1e-4))
  expect_near(ratio[length(ratio)], 1, 1e-4)
})
