# Design areas spanning several rows or columns: aligned cells whose panel
# covers the panel tracks of every row and column they span.

span_a <- function() {
  vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    labs(y = "a long y title\nwith two lines")
}
span_b <- function() vplot(mtcars) |> mark_point(x = hp, y = disp * 1000)

# The box (px) of the scene's panel, axis or legend viewport `name`.
span_box <- function(s, name) {
  b <- scene_panel(s, name)
  expect_identical(nrow(b), 1L, label = name)
  b
}

# The tick labels (drawn texts, px boxes) of the axis whose viewport is box
# `ax` (its tick marks) beside panel box `pan`: on the left (`side = "y"`),
# right-aligned against the ticks along the panel rows, or below (`"x"`),
# hanging from them along the panel columns.
span_tick_labels <- function(s, ax, pan, side) {
  tx <- drawn_text(s)
  cx <- (tx$x0 + tx$x1) / 2
  cy <- (tx$y0 + tx$y1) / 2
  hit <- if (side == "y") {
    tx$x1 >= ax$x0 - 6 &
      tx$x1 <= ax$x0 + 0.5 &
      cy >= pan$y0 - 1 &
      cy <= pan$y1 + 1
  } else {
    tx$y0 >= ax$y1 - 0.5 &
      tx$y0 <= ax$y1 + 6 &
      cx >= pan$x0 - 1 &
      cx <= pan$x1 + 1
  }
  tx[hit, , drop = FALSE]
}

test_that("a plot spanning design rows and columns aligns its panel with theirs", {
  pc <- vplot(mtcars) |>
    mark_point(x = hp, y = qsec) |>
    labs(x = "two-line\nx title")
  comp <- concat(
    span_b(),
    pc,
    span_a(),
    design = "AAB\nCCB",
    width = 7,
    height = 5
  )
  expect_identical(.comp_cell_modes(comp), rep("aligned", 3))
  s <- layout_scene(comp)
  a <- span_box(s, "cell-1-panel-1-1")
  b <- span_box(s, "cell-2-panel-1-1")
  cc <- span_box(s, "cell-3-panel-1-1")
  # B spans both rows: its panel runs from A's top to C's bottom, though its
  # own two-line x title is taller than C's
  expect_near(b$y0, a$y0, 0.05)
  expect_near(b$y1, cc$y1, 0.05)
  # A and C span the first two columns, C's long y title widening them
  expect_near(a$x0, cc$x0, 0.05)
  expect_near(a$x1, cc$x1, 0.05)
  expect_lt(a$x1, b$x0)
})

test_that("a plot spanning a design row's columns runs from the first panel to the last", {
  s <- layout_scene(concat(
    span_a(),
    span_b(),
    span_b(),
    design = "AB\nCC",
    width = 7,
    height = 5
  ))
  a <- span_box(s, "cell-1-panel-1-1")
  b <- span_box(s, "cell-2-panel-1-1")
  cc <- span_box(s, "cell-3-panel-1-1")
  expect_near(cc$x0, a$x0, 0.05)
  expect_near(cc$x1, b$x1, 0.05)
  # the axis between A and B lies inside C's panel
  expect_lt(cc$x0, b$x0 - 20)
})

test_that("a faceted plot spanning columns spreads its panels over them", {
  pf <- vplot(mtcars) |> mark_point(x = hp, y = disp) |> facet_wrap(~cyl)
  comp <- concat(
    span_a(),
    span_b(),
    pf,
    design = "AB\nCC",
    width = 7,
    height = 5
  )
  expect_identical(.comp_cell_modes(comp), rep("aligned", 3))
  s <- layout_scene(comp)
  a <- span_box(s, "cell-1-panel-1-1")
  b <- span_box(s, "cell-2-panel-1-1")
  f1 <- span_box(s, "cell-3-panel-1-1")
  f2 <- span_box(s, "cell-3-panel-1-2")
  f3 <- span_box(s, "cell-3-panel-1-3")
  expect_near(f1$x0, a$x0, 0.05)
  expect_near(f3$x1, b$x1, 0.05)
  # three panels of one width, the spacing between them inside the span
  expect_near(f2$x1 - f2$x0, f1$x1 - f1$x0, 0.05)
  expect_near(f3$x1 - f3$x0, f1$x1 - f1$x0, 0.05)
  expect_gt(f2$x0, f1$x1)
  expect_gt(f3$x0, f2$x1)
})

test_that("a spanning plot on a squeezed page thins its labels, keeps its legend by its panel and wraps its title to its reserve", {
  pl <- vplot(transform(mtcars, cyl_f = factor(cyl))) |>
    mark_point(x = hp, y = disp * 1000, color = cyl_f) |>
    labs(
      title = "A spanning plot with a long title that wraps",
      caption = "a caption"
    )
  for (design in c("AB\nAC", "AB\nCC")) {
    plots <- if (design == "AB\nAC") {
      list(pl, span_b(), span_b())
    } else {
      list(span_a(), span_b(), pl)
    }
    k <- if (design == "AB\nAC") 1L else 3L
    comp <- do.call(
      concat,
      c(plots, list(design = design, guides = "keep", width = 6, height = 2.2))
    )
    s <- layout_scene(comp)
    pan <- span_box(s, sprintf("cell-%d-panel-1-1", k))
    # its y tick labels thin as its neighbours' do: none overlaps another
    pn <- scene_panels(s)
    ax <- pn[grepl(sprintf("^cell-%d-axis-y-[0-9]+$", k), pn$name), ]
    expect_identical(nrow(ax), 1L)
    labs <- span_tick_labels(s, ax, pan, "y")
    labs <- labs[order(labs$y0), , drop = FALSE]
    expect_gte(nrow(labs), 1L)
    if (nrow(labs) > 1L) {
      expect_true(all(labs$y0[-1] >= labs$y1[-nrow(labs)] - 0.5), info = design)
    }
    # its legend lies beside its own panel rows
    leg <- span_box(s, sprintf("cell-%d-legend", k))
    mid <- (leg$y0 + leg$y1) / 2
    expect_gte(mid, pan$y0, label = paste(design, "legend centre"))
    expect_lte(mid, pan$y1, label = paste(design, "legend centre"))
    expect_gt(leg$x0, pan$x1)
    # its title, where it is kept, is drawn in the rows the grid reserved
    # for it: above its panel, inside the page
    tx <- drawn_text(s)
    title <- tx[grepl("spanning plot", tx$label), , drop = FALSE]
    if (nrow(title)) {
      expect_lte(max(title$y1), pan$y0 + 0.5)
      expect_gte(min(title$y0), -0.5)
    }
  }
})

test_that("a spanning plot with a date axis fits its breaks to its whole panel", {
  d <- data.frame(
    day = seq(as.Date("2020-01-01"), by = "week", length.out = 60),
    v = cumsum(sin(1:60))
  )
  pd <- vplot(d) |>
    mark_line(x = day, y = v) |>
    scale_x_date(date_labels = "%d %B %Y")
  s <- layout_scene(concat(
    pd,
    span_b(),
    pd,
    design = "AB\nCC",
    width = 6,
    height = 4
  ))
  pn <- scene_panels(s)
  labels_in <- function(k) {
    ax <- pn[grepl(sprintf("^cell-%d-axis-x-[0-9]+$", k), pn$name), ]
    pan <- span_box(s, sprintf("cell-%d-panel-1-1", k))
    labs <- span_tick_labels(s, ax, pan, "x")
    labs[order(labs$x0), , drop = FALSE]
  }
  one <- labels_in(1L)
  wide <- labels_in(3L)
  # the date breaks fit the spanning panel, not one column's share
  expect_gt(nrow(wide), nrow(one))
  expect_true(all(wide$x0[-1] >= wide$x1[-nrow(wide)] - 0.5))
  expect_lte(max(wide$x1), 6 * 96 + 0.5)
})

test_that("an inset aligned to a spanning plot's panel lies on its whole panel", {
  pc <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
  comp <- concat(
    span_a(),
    span_b(),
    inset(span_b(), pc, align_to = "panel", left = 0, right = 1),
    design = "AB\nCC",
    width = 7,
    height = 5
  )
  s <- layout_scene(comp)
  cc <- span_box(s, "cell-3-panel-1-1")
  ins <- span_box(s, "cell-3-inset-1-plot-background")
  expect_near(ins$x0, cc$x0, 0.5)
  expect_near(ins$x1, cc$x1, 0.5)
})

test_that("a spanning plot's tall legend stays on the page", {
  leg <- vplot(transform(mtcars, f = factor(cyl), g = factor(gear))) |>
    mark_point(x = wt, y = mpg, color = f, shape = g, size = hp)
  for (h in c(4, 3, 2.5)) {
    s <- layout_scene(concat(
      span_b(),
      span_b(),
      leg,
      design = "AB\nCC",
      guides = "keep",
      width = 6,
      height = h
    ))
    expect_identical(off_page(s, 6, h), character(), info = h)
    pn <- scene_panels(s)
    l <- pn[pn$name == "cell-3-legend", , drop = FALSE]
    if (nrow(l)) {
      expect_gte(l$y0, -0.5)
      expect_lte(l$y1, h * 96 + 0.5)
    }
  }
})

test_that("a spanning plot that keeps its aspect, is freed or has marginals takes a block", {
  polar <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_polar()
  expect_identical(
    .comp_cell_modes(concat(span_a(), span_b(), polar, design = "AB\nCC")),
    c("aligned", "aligned", "opaque")
  )
  expect_identical(
    .comp_cell_modes(concat(
      span_a(),
      span_b(),
      free(span_b(), type = "label"),
      design = "AB\nCC"
    )),
    c("aligned", "aligned", "opaque")
  )
  # (a marginal's flexible track beside the panel is not the grid's to share)
  marg <- span_a() |> add_marginal()
  comp <- concat(marg, span_b(), span_b(), design = "AB\nAC")
  expect_identical(.comp_cell_modes(comp), c("opaque", "aligned", "aligned"))
  # the plots beside it still align with each other
  s <- layout_scene(S7::set_props(comp, width = 6, height = 4))
  b <- span_box(s, "cell-2-panel-1-1")
  cc <- span_box(s, "cell-3-panel-1-1")
  expect_near(b$x0, cc$x0, 0.05)
  expect_near(b$x1, cc$x1, 0.05)
})

test_that("spanning and collapsed cells name their axes by the grid's tracks, as their neighbours do", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  axes <- function(comp, k, xy) {
    pn <- scene_panels(layout_scene(comp))
    re <- sprintf("^cell-%d-axis-%s-([0-9]+)$", k, xy)
    as.integer(sub(re, "\\1", grep(re, pn$name, value = TRUE)))
  }
  # a cell spanning two rows: its y axis is named by its first panel row,
  # the row of the cell beside its top
  rows <- concat(a, a, a, design = "AB\nAC", width = 6, height = 4)
  expect_identical(axes(rows, 1, "y"), axes(rows, 2, "y"))
  # spanning two columns: its x axis by the column of the cell below its
  # left end
  cols <- concat(a, a, a, design = "AA\nBC", width = 6, height = 4)
  expect_identical(axes(cols, 1, "x"), axes(cols, 2, "x"))
  # a faceted cell whose panel rows collapse: its first panel row is the
  # plain cell's, the panel rows inside its panel area are numbered past
  # the grid's tracks, each its own
  fw <- a |> facet_wrap(~cyl, ncol = 1)
  comp <- hconcat(a, fw, width = 8, height = 4)
  ys <- axes(comp, 2, "y")
  expect_length(ys, 3L)
  expect_true(axes(comp, 1, "y") %in% ys)
  expect_false(anyDuplicated(ys) > 0L)
})

test_that("a collected legend beside a spanning cell weighs only the panel tracks it spans against its width", {
  d <- data.frame(
    x = 1:30,
    y = 1:30,
    f = factor(sprintf("level %02d long name", 1:30))
  )
  a <- vplot(d) |> mark_point(x = x, y = y, color = f)
  b <- vplot(d) |> mark_point(x = x, y = y)
  gone <- function(comp) {
    any(grepl(
      "figure\\s+legend",
      scene_warnings(layout_scene(comp)),
      perl = TRUE
    ))
  }
  # the spanning cell's panel lies over the gap and the axis tracks of the
  # column it spans into, which do not shrink as the legend widens: the
  # legend goes on the same pages as beside cells of one column each,
  # whose panel tracks are the same
  for (w in seq(9, 12, by = 0.25)) {
    expect_identical(
      gone(concat(
        a,
        b,
        b,
        b,
        design = "AAB\nCDB",
        guides = "collect",
        width = w,
        height = 2.5
      )),
      gone(concat(
        a,
        b,
        b,
        b,
        b,
        design = "ABC\nDEC",
        guides = "collect",
        width = w,
        height = 2.5
      )),
      info = w
    )
  }
})
