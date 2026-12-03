# R-19: compositions place plot plans. An aligned composition merges its
# cells' track models by id into one grid (`.composition_grid()`), and every
# cell, aligned or not, draws through the plot drawer (`.draw_planned()`).

cp_mt <- transform(mtcars, car = rownames(mtcars), fcyl = factor(cyl))
cp_plot <- function(x = "wt", y = "mpg", ...) {
  vplot(cp_mt) |> mark_point(x = .data[[x]], y = .data[[y]], ...)
}
cp_plans <- function(comp) {
  .comp_plans(comp, .comp_scope(comp), .compile_ctx())$plans
}
cp_grid <- function(comp) {
  plans <- cp_plans(comp)
  rt0 <- .resolve_theme(.comp_figure_theme(comp))
  list(plans = plans, glo = .composition_grid(plans, comp, rt0))
}
cp_mm <- function(u) vellum::vl_convert(u, "mm")
# the merged track (id, k) of composition column / row `b`
cp_merged <- function(g, dir, b, id, k = 1L) {
  tk <- .comp_track_model(g$glo, g$plans, g$comp)
  tk[tk$dir == dir & tk$block == b & tk$id == id & tk$k == k, , drop = FALSE]
}
cp_size <- function(g, dir, b, id, k = 1L) {
  at <- cp_merged(g, dir, b, id, k)$index
  units <- if (dir == "col") g$glo$widths else g$glo$heights
  cp_mm(units[at])
}
cp_own <- function(plan, id, k = 1L) {
  tk <- plan$tracks
  tk$mm[tk$id == id & tk$k == k]
}
cp_panels <- function(x) vellum::scene_model(vellum::as_vellum_scene(x))$panels
cp_row <- function(pan, name) pan[pan$name == name, , drop = FALSE]

test_that("a merged track is the largest of its cells' (rows and columns)", {
  narrow <- cp_plot("wt", "mpg")
  wide <- cp_plot("wt", "disp") |> labs(y = "a much longer y-axis title")
  tall <- cp_plot("wt", "mpg") |> labs(x = "x\nover\nthree lines")
  # a column: the widths of its cells merge
  comp <- vconcat(narrow, wide)
  g <- cp_grid(comp)
  g$comp <- comp
  for (id in c("axis-y-labels", "axis-y-title")) {
    own <- vapply(g$plans, cp_own, 0, id = id)
    expect_equal(cp_size(g, "col", 1L, id), max(own))
  }
  expect_gt(
    cp_own(g$plans[[2]], "axis-y-labels"),
    cp_own(g$plans[[1]], "axis-y-labels")
  )
  # a row: the heights of its cells merge
  comp <- hconcat(narrow, tall)
  g <- cp_grid(comp)
  g$comp <- comp
  own <- vapply(g$plans, cp_own, 0, id = "axis-x-title")
  expect_gt(own[2], own[1])
  expect_equal(cp_size(g, "row", 1L, "axis-x-title"), max(own))
  # and the panels line up
  pan <- cp_panels(comp)
  expect_equal(
    cp_row(pan, "cell-1-panel-1-1")$py1,
    cp_row(pan, "cell-2-panel-1-1")$py1
  )
})

test_that("a track only some cells have is padded for the others", {
  left <- cp_plot(color = fcyl) |>
    guides(color = guide_legend(position = "left"))
  plain <- cp_plot("hp", "qsec")
  comp <- vconcat(left, plain, guides = "keep")
  g <- cp_grid(comp)
  g$comp <- comp
  expect_true("legend-left" %in% g$plans[[1]]$tracks$id)
  expect_false("legend-left" %in% g$plans[[2]]$tracks$id)
  # one merged left-legend track, as wide as the first cell's legend
  expect_equal(
    cp_size(g, "col", 1L, "legend-left"),
    cp_own(g$plans[[1]], "legend-left")
  )
  # the second cell is placed past the empty track, so the panels align
  m1 <- g$glo$map[[1]]
  m2 <- g$glo$map[[2]]
  expect_identical(m1$panel_col, m2$panel_col)
  pan <- cp_panels(comp)
  expect_equal(
    cp_row(pan, "cell-1-panel-1-1")$px0,
    cp_row(pan, "cell-2-panel-1-1")$px0
  )
  # the tracks every block keeps exist even when no cell has them (empty)
  expect_identical(cp_size(g, "row", 1L, "caption"), 0)
  expect_identical(cp_size(g, "col", 1L, "legend-right"), 0)
})

test_that("each cell's tracks map onto the merged grid in order", {
  a <- cp_plot() |> labs(title = "T")
  b <- cp_plot("hp", "qsec") |>
    scale_y_continuous(sec.axis = dup_axis())
  comp <- hconcat(a, b)
  g <- cp_grid(comp)
  for (i in 1:2) {
    gm <- g$glo$map[[i]]
    expect_length(gm$cmap, length(g$plans[[i]]$lay$widths))
    expect_length(gm$rmap, length(g$plans[[i]]$lay$heights))
    expect_false(is.unsorted(gm$cmap, strictly = TRUE))
    expect_false(is.unsorted(gm$rmap, strictly = TRUE))
  }
  # both cells' panel rows are one merged track
  expect_identical(g$glo$map[[1]]$panel_row, g$glo$map[[2]]$panel_row)
  # a secondary y axis is merged after the panel column it belongs to
  tk <- .comp_track_model(g$glo, g$plans, comp)
  col2 <- tk[tk$dir == "col" & tk$block == 2L, ]
  expect_identical(
    col2$id,
    c(
      "axis-y-title",
      "axis-y-labels",
      "panel-col",
      "axis-y2-labels",
      "axis-y2-title",
      "legend-right"
    )
  )
})

test_that("the merged track model keeps the solver inputs of R-20", {
  long <- function(b) paste("a long tick label", b)
  a <- cp_plot() |> labs(caption = "C")
  b <- cp_plot("hp", "qsec") |> scale_x_continuous(labels = long)
  comp <- hconcat(a, b)
  g <- cp_grid(comp)
  tk <- .comp_track_model(g$glo, g$plans, comp)
  row <- tk[tk$dir == "row", ]
  expect_identical(row$drop[row$id == "caption"], 1L)
  expect_identical(row$drop[row$id == "axis-x-labels"], 6L)
  expect_identical(row$wrap[row$id == "axis-x-labels"], "x-labels")
  expect_true(row$thin[row$id == "axis-x-labels"])
  expect_identical(row$min_mm[row$id == "panel-row"], .PANEL_MIN_MM)
  nat <- vapply(
    g$plans,
    function(pl) {
      tk <- pl$tracks
      tk$natural_mm[tk$id == "axis-x-labels"]
    },
    0
  )
  expect_equal(row$natural_mm[row$id == "axis-x-labels"], max(nat))
})

test_that("aligned and independent cells draw through one drawer", {
  drawn <- character()
  real <- .draw_planned
  local_mocked_bindings(
    .draw_planned = function(scene, plan, ...) {
      drawn <<- c(drawn, .scope_name(plan$scope) %||% "")
      real(scene, plan, ...)
    }
  )
  a <- cp_plot()
  f <- cp_plot("hp", "qsec") |> facet_wrap(~am)
  as_vellum_scene(hconcat(a, a))
  expect_identical(drawn, c("cell-1", "cell-2"))
  drawn <- character()
  # a faceted cell takes the independent layout: still the one drawer
  as_vellum_scene(hconcat(a, f))
  expect_identical(drawn, c("cell-1", "cell-2"))
  expect_false(exists(".draw_subplot_aligned", asNamespace("vellumplot")))
  expect_false(exists(".plan_aligned_cell", asNamespace("vellumplot")))
  expect_false(exists(".plot_bands", asNamespace("vellumplot")))
})

test_that("marginals draw in an aligned cell, its neighbours aligned (VP-245)", {
  m <- cp_plot() |> add_marginal()
  q <- cp_plot("hp", "qsec")
  svg_of <- function(x) vellum::scene_svg(vellum::as_vellum_scene(x))
  comp <- hconcat(m, q)
  expect_true(.comp_alignable(comp))
  # the marginals are drawn into their tracks (they used to vanish)
  svg <- svg_of(comp)
  expect_match(svg, "cell-1-marginal-top", fixed = TRUE)
  expect_match(svg, "cell-1-marginal-right", fixed = TRUE)
  # the second cell gets an empty marginal-top row: its panel lines up
  pan <- cp_panels(comp)
  c1 <- cp_row(pan, "cell-1-panel-1-1")
  c2 <- cp_row(pan, "cell-2-panel-1-1")
  expect_equal(c1$py0, c2$py0)
  expect_equal(c1$py1, c2$py1)
  g <- cp_grid(comp)
  g$comp <- comp
  expect_gt(cp_merged(g, "row", 1L, "marginal-top")$index, 0)
  expect_identical(g$glo$map[[1]]$panel_row, g$glo$map[[2]]$panel_row)
  # in a column, the marginal-right column pads the cell below
  comp <- vconcat(m, q)
  expect_match(svg_of(comp), "cell-1-marginal-right", fixed = TRUE)
  pan <- cp_panels(comp)
  c1 <- cp_row(pan, "cell-1-panel-1-1")
  c2 <- cp_row(pan, "cell-2-panel-1-1")
  expect_equal(c1$px0, c2$px0)
  expect_equal(c1$px1, c2$px1)
})

test_that("a collected legend comes from the plans the cells draw from", {
  # aligned: a cell's plan leaves out the guides it gave up
  a <- cp_plot(color = fcyl)
  b <- cp_plot("hp", "qsec", color = fcyl)
  cp <- .comp_plans(
    hconcat(a, b, guides = "collect"),
    .comp_scope(hconcat(a, b)),
    .compile_ctx()
  )
  expect_length(cp$guides, 1L)
  for (pl in cp$plans) {
    expect_false("legend-right" %in% pl$tracks$id)
    lg <- .plan_legend_groups(pl)
    expect_length(unlist(lg[.LEGEND_SIDES], recursive = FALSE), 0L)
  }
  # they are the legends the cell's plan places outside: what a build
  # places on no box is what its plan reads (every side, inside, a single
  # panel's per-panel legend, none)
  plots <- list(
    cp_plot(color = fcyl),
    cp_plot(color = fcyl) |> theme(legend.position = "left"),
    cp_plot(color = fcyl, shape = factor(am)) |>
      guides(shape = guide_legend(position = "bottom")),
    cp_plot(color = fcyl) |> theme(legend.position = "inside"),
    cp_plot(color = fcyl) |> guides(color = guide_legend(position = "panel")),
    cp_plot(color = fcyl) |>
      guides(color = guide_legend(position = "panel")) |>
      theme(legend.position = "top"),
    cp_plot(color = fcyl) |> theme(legend.position = "none")
  )
  for (p in plots) {
    plan <- .plan_plot(p, ctx = NULL, solve = FALSE)
    lg <- .plan_legend_groups(plan)
    expect_identical(
      vapply(.build_outside_guides(plan$build), .guide_key, ""),
      unname(vapply(
        unlist(lg[.LEGEND_SIDES], recursive = FALSE),
        .guide_key,
        ""
      ))
    )
  }
  # independent: per-panel legends a narrow cell's plan collects into its
  # own legend (VP-59) are pooled into the figure's, not drawn in the cell
  df <- data.frame(
    x = 1:12,
    y = c(3, 1, 2, 5, 4, 6, 9, 7, 8, 2, 4, 6),
    g = rep(c("a", "b", "c", "d"), each = 3),
    k = c("p", "q", "r", "q", "s", "t", "u", "u", "v", "p", "p", "w")
  )
  fp <- vplot(df) |>
    mark_point(x = x, y = y, color = k) |>
    facet_wrap(~g, ncol = 2) |>
    resolve_scale(color = "independent")
  q <- cp_plot("hp", "qsec", color = fcyl)
  comp <- concat(
    fp,
    q,
    design = list(area(1, 1), area(1, 2)),
    guides = "collect",
    widths = c(1, 2)
  )
  comp@width <- 5
  # (the collected legend wraps into two columns, VP-265, and the narrower
  # cell leaves out its y title)
  expect_message(
    expect_warning(pan <- cp_panels(comp), "left out the cell y-axis titles"),
    "Collecting the per-panel legends"
  )
  expect_true("legend" %in% pan$name)
  expect_false(any(grepl("^cell-1-legend", pan$name)))
  # on a wider figure the cell's box squeezes the per-panel legends only once
  # the collected legend takes its share: the cell is solved again on that
  # box, and its legend still joins the figure's
  comp@widths <- c(1, 1)
  comp@width <- 8
  expect_message(
    pan <- cp_panels(comp),
    "Collecting the per-panel legends"
  )
  expect_true("legend" %in% pan$name)
  expect_false(any(grepl("^cell-1-legend", pan$name)))
  # a single panel's per-panel legend joins the collected legend too
  nm <- vellum::node_names(vellum::as_vellum_scene(hconcat(
    cp_plot(color = fcyl) |> guides(color = guide_legend(position = "panel")),
    cp_plot(color = fcyl) |> facet_wrap(~am),
    guides = "collect"
  )))
  expect_true("legend" %in% nm)
  expect_false(any(grepl("^cell-1-legend", nm)))
})

test_that("an aligned cell draws as a lone plot does (one drawer)", {
  p <- cp_plot()
  q <- cp_plot("hp", "qsec")
  scene <- function(x) vellum::as_vellum_scene(x)
  panel <- function(x, name) {
    pan <- vellum::scene_model(scene(x))$panels
    pan[pan$name == name, , drop = FALSE]
  }
  # coord_trans(): the cell's panel is on the transformed scale (main drew
  # it linear)
  tr <- p |> coord_trans(y = "log10")
  expect_true(.comp_alignable(hconcat(tr, q)))
  expect_equal(
    panel(hconcat(tr, q), "cell-1-panel-1-1")$yscale_lo,
    panel(tr, "panel-1-1")$yscale_lo
  )
  # theme_sketch(): the cell's panel is sketched as the lone plot's is
  n_sketch <- function(g) {
    own <- "sketch" %in% S7::prop_names(g) && !is.null(g@sketch)
    kids <- if ("children" %in% S7::prop_names(g)) g@children else list()
    own + sum(vapply(kids, n_sketch, 1))
  }
  sk <- p |> theme_sketch()
  expect_equal(
    n_sketch(vellum::get_node(scene(hconcat(sk, q)), "cell-1-panel-1-1")),
    n_sketch(vellum::get_node(scene(sk), "panel-1-1"))
  )
  # set_mask() / clip_to(): the cell's marks are masked as the lone plot's
  svg <- function(x) vellum::scene_svg(scene(x))
  n_mask <- function(x) lengths(regmatches(svg(x), gregexpr("<mask", svg(x))))
  reg <- data.frame(x = c(2, 4, 4, 2), y = c(15, 15, 30, 30))
  for (m in list(p |> set_mask(), p |> clip_to(reg))) {
    expect_true(.comp_alignable(hconcat(m, q)))
    expect_equal(n_mask(hconcat(m, q)), n_mask(m))
    expect_gt(n_mask(m), 0L)
  }
})

test_that("a marginal and a secondary axis on one side do not align", {
  m <- cp_plot() |> add_marginal(type = "density")
  q <- cp_plot("hp", "disp") |>
    scale_x_continuous(sec.axis = sec_axis(~ . * 2)) |>
    scale_y_continuous(sec.axis = dup_axis())
  # a top marginal and a secondary x axis in one row, a right marginal and a
  # secondary y axis in one column: the merged grid would float one away
  # from its panel, so the composition takes the independent layout
  expect_false(.comp_alignable(hconcat(m, q)))
  expect_false(.comp_alignable(vconcat(
    cp_plot() |> add_marginal(type = "histogram"),
    cp_plot("hp", "disp") |> scale_y_continuous(sec.axis = dup_axis())
  )))
  # on other sides they align
  expect_true(.comp_alignable(vconcat(
    m,
    cp_plot("hp", "disp") |> scale_x_continuous(sec.axis = sec_axis(~ . * 2))
  )))
  expect_true(.comp_alignable(hconcat(
    cp_plot() |> add_marginal(sides = "r"),
    cp_plot("hp", "disp") |> scale_x_continuous(sec.axis = sec_axis(~ . * 2))
  )))
  # drawn in cells of their own (each with its own frame)
  nm <- vellum::node_names(vellum::as_vellum_scene(hconcat(m, q)))
  expect_true(all(c("cell-1-plot", "cell-2-plot") %in% nm))
})

test_that("an aligned marginal cell's legend spans its panel and marginal", {
  m <- cp_plot(color = fcyl) |> add_marginal(type = "density")
  comp <- hconcat(m, cp_plot("hp", "qsec"), guides = "keep")
  expect_true(.comp_alignable(comp))
  g <- cp_grid(comp)
  lay <- .comp_placed_lay(g$plans[[1]]$lay, g$glo$map[[1]])
  expect_identical(lay$legend_span, range(lay$panel_row, lay$marg_top_row))
  expect_lt(lay$legend_span[1], min(lay$panel_row))
})

test_that("a collected legend wraps to the rows it spans, not the page (VP-265)", {
  keys <- function(i, n = 5) {
    d <- data.frame(x = 1:n, y = 1:n, f = factor(paste0(letters[i], 1:n)))
    vplot(d) |> mark_point(x = x, y = y, color = f)
  }
  titled <- function(x) {
    compose_annotation(
      x,
      title = "Figure title",
      subtitle = "A subtitle",
      caption = "cap"
    )
  }
  inside <- function(comp) {
    pan <- cp_panels(comp)
    lg <- pan[pan$name == "legend", ]
    lg$y0 >= lg$py0 - 0.5 && lg$y1 <= lg$py1 + 0.5
  }
  # three guides of five keys: two stacked fit the page, not the rows
  # between the figure's title and caption, so they take three columns
  expect_true(inside(titled(hconcat(
    keys(1),
    keys(2),
    keys(3),
    guides = "collect",
    width = 6,
    height = 3
  ))))
  expect_true(inside(titled(concat(
    keys(1),
    keys(2),
    keys(3),
    design = list(area(1, 1), area(1, 2), area(2, 1, 2, 2)),
    guides = "collect",
    width = 6,
    height = 3
  ))))
})
