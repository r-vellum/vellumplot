# Compositions place plot plans. An aligned composition merges its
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
cp_panels <- function(x) {
  vellum::vl_scene_model(vellum::as_vellum_scene(x))$panels
}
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

test_that("the merged track model keeps the cells' solver inputs", {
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

test_that("aligned cells and blocks draw through one drawer", {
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
  # a faceted cell whose panel grid differs is a block: still the one drawer
  as_vellum_scene(hconcat(a, f))
  expect_identical(drawn, c("cell-1", "cell-2"))
  expect_false(exists(".draw_subplot_aligned", asNamespace("vellumplot")))
  expect_false(exists(".plan_aligned_cell", asNamespace("vellumplot")))
  expect_false(exists(".plot_bands", asNamespace("vellumplot")))
})

test_that("marginals draw in an aligned cell, its neighbours aligned", {
  m <- cp_plot() |> add_marginal()
  q <- cp_plot("hp", "qsec")
  svg_of <- function(x) vellum::vl_scene_svg(vellum::as_vellum_scene(x))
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
  # a faceted block (freed) whose plan collects its per-panel legends on
  # its narrow block draws them as one legend of its own, as a lone plot
  # does on that box; the plain cell's legend is the figure's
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
    free(fp),
    q,
    design = list(area(1, 1), area(1, 2)),
    guides = "collect",
    widths = c(1, 2)
  )
  comp@width <- 4.44
  expect_identical(.comp_cell_modes(comp), c("opaque", "aligned"))
  # (on some fonts the narrow block leaves out its y labels)
  expect_message(
    pan <- suppressWarnings(cp_panels(comp)),
    "Collecting the per-panel legends"
  )
  expect_true("legend" %in% pan$name)
  expect_true("cell-1-legend" %in% pan$name)
  # a single panel's per-panel legend joins the collected legend too
  nm <- vellum::vl_node_names(vellum::as_vellum_scene(hconcat(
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
    pan <- vellum::vl_scene_model(scene(x))$panels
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
    n_sketch(vellum::vl_get_node(scene(hconcat(sk, q)), "cell-1-panel-1-1")),
    n_sketch(vellum::vl_get_node(scene(sk), "panel-1-1"))
  )
  # set_mask() / clip_to(): the cell's marks are masked as the lone plot's
  svg <- function(x) vellum::vl_scene_svg(scene(x))
  n_mask <- function(x) lengths(regmatches(svg(x), gregexpr("<mask", svg(x))))
  reg <- data.frame(x = c(2, 4, 4, 2), y = c(15, 15, 30, 30))
  for (m in list(p |> set_mask(), p |> clip_to(reg))) {
    expect_true(.comp_alignable(hconcat(m, q)))
    expect_equal(n_mask(hconcat(m, q)), n_mask(m))
    expect_gt(n_mask(m), 0L)
  }
})

test_that("a marginal cell beside a secondary axis on its side takes a block", {
  m <- cp_plot() |> add_marginal(type = "density")
  q <- cp_plot("hp", "disp") |>
    scale_x_continuous(sec.axis = sec_axis(~ . * 2)) |>
    scale_y_continuous(sec.axis = dup_axis())
  # a top marginal and a secondary x axis in one row, a right marginal and a
  # secondary y axis in one column: the merged grid would float one away
  # from its panel, so the marginal cell takes a block of the grid
  expect_identical(.comp_cell_modes(hconcat(m, q)), c("opaque", "aligned"))
  expect_identical(
    .comp_cell_modes(vconcat(
      cp_plot() |> add_marginal(type = "histogram"),
      cp_plot("hp", "disp") |> scale_y_continuous(sec.axis = dup_axis())
    )),
    c("opaque", "aligned")
  )
  # on other sides they align
  expect_true(.comp_alignable(vconcat(
    m,
    cp_plot("hp", "disp") |> scale_x_continuous(sec.axis = sec_axis(~ . * 2))
  )))
  expect_true(.comp_alignable(hconcat(
    cp_plot() |> add_marginal(sides = "r"),
    cp_plot("hp", "disp") |> scale_x_continuous(sec.axis = sec_axis(~ . * 2))
  )))
  # the marginal cell is laid out on its block as a plot of its own, its
  # marginals with it
  nm <- vellum::vl_node_names(vellum::as_vellum_scene(hconcat(m, q)))
  expect_true(all(
    c("cell-1-plot-background", "cell-1-marginal-top") %in% nm
  ))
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

test_that("a collected legend wraps to the rows it spans, not the page", {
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

# Insets, tables and plots drawn as marks are planned on their own
# box; the grammar lint rules report on compositions and tables per cell;
# faceted cells align when their panel grids line up.

cb_mt <- transform(mtcars, fcyl = factor(cyl), one = "only")
cb_plot <- function(x = "wt", y = "mpg", ...) {
  vplot(cb_mt) |> mark_point(x = .data[[x]], y = .data[[y]], ...)
}
cb_panels <- function(x) {
  vellum::vl_scene_model(vellum::as_vellum_scene(x))$panels
}
cb_row <- function(pan, name) pan[pan$name == name, , drop = FALSE]
cb_names <- function(x) vellum::vl_node_names(vellum::as_vellum_scene(x))

test_that("an inset is laid out on its box", {
  pt <- cb_plot()
  q <- vplot(mtcars) |>
    mark_histogram(x = mpg, bins = 8) |>
    labs(title = "Inset title", x = "mpg value")
  p <- inset(pt, q, left = .6, bottom = .6, right = .95, top = .8)
  # the box (0.35 x 0.2 of the plot) leaves no room for the inset's title
  # and x title: its own overrun handling leaves them out, and warns
  expect_warning(
    pan <- cb_panels(p),
    "Not enough height for the panels"
  )
  inner <- cb_row(pan, "cell-1-inset-1-panel-1-1")
  expect_equal(nrow(inner), 1L)
  # the panel keeps a real share of the box (it collapsed to a sliver when
  # the inset was laid out on its own page and squeezed into the box)
  box <- cb_row(pan, "cell-1-inset-1-plot-background")
  expect_gt(inner$py1 - inner$py0, 0.25 * (box$py1 - box$py0))
  # on a box with room it keeps them
  big <- inset(pt, q, left = .3, bottom = .3, right = .95, top = .95)
  expect_no_warning(nm <- cb_names(big))
  expect_true("cell-1-inset-1-axis-title-x" %in% nm)
})

test_that("an inset's plan is solved on its box", {
  pt <- cb_plot()
  q <- cb_plot("hp", "qsec") |> labs(title = "Inset")
  p <- inset(pt, q, left = .5, bottom = .5, right = 1, top = 1)
  pages <- list()
  solve <- .plan_solve
  local_mocked_bindings(
    .plan_solve = function(build, page = NULL, ...) {
      if (identical(build$scope$path, c("cell-1", "inset-1"))) {
        pages[[length(pages) + 1L]] <<- page
      }
      solve(build, page = page, ...)
    }
  )
  suppressWarnings(vellum::as_vellum_scene(p))
  expect_gte(length(pages), 1L)
  # half the 6 x 4 in figure each way, less nothing: it is the box, not the
  # inset plot's own 6 x 4 in page
  page <- pages[[length(pages)]]
  expect_length(page, 2L)
  expect_lt(page[1], 3.01)
  expect_lt(page[2], 2.01)
})

test_that("a plot drawn as a mark is planned on its box", {
  q <- cb_plot("hp", "qsec") |> labs(title = "Mark title", x = "hp")
  host <- function(w, h) {
    vplot(data.frame(x = c(0, 10), y = c(0, 10))) |>
      mark_point(x = x, y = y) |>
      annotate("grob", x = 5, y = 5, grob = q, width = w, height = h)
  }
  # a roomy box keeps the title; a small one leaves it out, as an inset does
  expect_no_warning(nm <- cb_names(host(90, 60)))
  expect_true("mark-1-axis-title-x" %in% nm)
  expect_warning(cb_names(host(40, 22)), "Not enough height")
  # several small mark plots: one warning for the compile
  three <- vplot(data.frame(x = c(0, 10), y = c(0, 10))) |>
    mark_point(x = x, y = y) |>
    annotate("grob", x = c(2, 5, 8), y = 5, grob = q, width = 40, height = 22)
  w <- character()
  withCallingHandlers(
    cb_names(three),
    warning = function(c) {
      w <<- c(w, conditionMessage(c))
      invokeRestart("muffleWarning")
    }
  )
  expect_length(grep("Not enough height", w), 1L)
})

test_that("an aspect-locked inset keeps the rows its box has room for", {
  pt <- cb_plot()
  wide <- vplot(data.frame(x = c(0, 100), y = c(0, 12))) |>
    mark_point(x = x, y = y) |>
    coord_fixed() |>
    labs(title = "Wide map")
  ins <- inset(pt, wide, left = .5, bottom = .5, right = .98, top = .98)
  # it shrinks to its shape, placed with the rows it kept on its
  # whole box: its title stays. Its panel, locked to a thin strip, gives up
  # the y-axis title to keep `.PANEL_MIN_MM` down (the solve reads the
  # aspect lock), or, where that would hardly grow it (with other
  # fonts' metrics), says it has almost no room; it is never left
  # smaller without a word
  w <- character()
  sc <- withCallingHandlers(
    vellum::as_vellum_scene(ins),
    warning = function(c) {
      w <<- c(w, conditionMessage(c))
      invokeRestart("muffleWarning")
    }
  )
  pan <- vellum::vl_scene_model(sc)$panels
  p1 <- pan[grepl("inset-1-panel-1-1$", pan$name), ]
  side_mm <- min(p1$px1 - p1$px0, p1$py1 - p1$py0) * 25.4 / 96
  if (side_mm < 5) {
    expect_match(
      w,
      "left out the inset y-axis title|almost no room",
      all = FALSE
    )
  }
  expect_true(grepl("Wide map", vellum::vl_scene_svg(sc), fixed = TRUE))
})

test_that("a table's sparklines are planned on their cells", {
  df <- data.frame(name = c("a", "b"))
  df$trend <- list(c(1, 3, 2, 5), c(2, 2, 4, 3))
  vt <- vtable(df, spark = list(trend = "line"))
  pages <- list()
  real_draw <- .draw_plot
  local_mocked_bindings(
    .draw_plot = function(scene, spec, ..., page = NULL) {
      pages[[length(pages) + 1L]] <<- page
      real_draw(scene, spec, ..., page = page)
    }
  )
  vellum::as_vellum_scene(vt)
  expect_length(pages, 2L)
  expect_equal(
    pages[[1]],
    c(vt@col_widths[2] * 0.94, vt@row_heights[2] * 0.78) / 25.4
  )
})

test_that("a vtable is not a composition cell", {
  df <- data.frame(name = c("a", "b"))
  df$trend <- list(c(1, 3, 2, 5), c(2, 2, 4, 3))
  vt <- vtable(df, spark = list(trend = "line"))
  expect_error(hconcat(cb_plot(), vt))
  expect_error(inset(cb_plot(), vt))
})

# ---- lint ---------------------------------------------------------

test_that("grammar lint reports on a composition's cells, named in the node", {
  one <- cb_plot(color = one)
  lots <- vplot(data.frame(x = 1:30, y = 1:30, g = sprintf("g%02d", 1:30))) |>
    mark_point(x = x, y = y, color = g)
  lt <- plot_lint(hconcat(one, lots, guides = "keep"))
  single <- lt[lt$rule == "single_level_scale", ]
  over <- lt[lt$rule == "legend_overflow", ]
  expect_identical(single$node, "cell-1/scale:color")
  expect_match(single$message, "^cell-1: ")
  expect_identical(over$node, "cell-2/scale:color")
  # exclude= matches the cell's node, and nothing else
  lt2 <- plot_lint(
    hconcat(one, lots, guides = "keep"),
    exclude = "cell-1/scale:color"
  )
  expect_false("single_level_scale" %in% lt2$rule)
  expect_true("legend_overflow" %in% lt2$rule)
  # vellumplot#147's report: the default (collecting) composition reports
  # both, as each plot alone does
  rules <- plot_lint(hconcat(one, lots))$rule
  expect_true(all(c("single_level_scale", "legend_overflow") %in% rules))
  # a lone plot keeps its plain node
  expect_identical(
    plot_lint(one, rules = "single_level_scale")$node,
    "scale:color"
  )
})

test_that("a finding several cells share keeps its name per cell", {
  one <- cb_plot(color = one)
  other <- vplot(transform(mtcars, g = "other")) |>
    mark_point(x = wt, y = mpg, color = g)
  lt <- plot_lint(hconcat(one, one, other), rules = "single_level_scale")
  # one row per cell, its node the same whether or not another cell shares
  # it; the shared finding is collapsed in the message
  expect_identical(
    lt$node,
    c("cell-1/scale:color", "cell-2/scale:color", "cell-3/scale:color")
  )
  expect_match(lt$message[1], "^cell-1: .*\\(the same in cell-2\\)$")
  expect_match(lt$message[2], "^cell-2: .*\\(the same in cell-1\\)$")
  expect_false(grepl("the same in", lt$message[3]))
  expect_identical(
    plot_lint(hconcat(one, other), rules = "single_level_scale")$node[1],
    "cell-1/scale:color"
  )
  # excluding one cell leaves the cell that shares its finding, and warns of
  # nothing stale
  expect_no_warning(
    lt <- plot_lint(
      hconcat(one, one),
      rules = "single_level_scale",
      exclude = "cell-1/scale:color"
    )
  )
  expect_identical(lt$node, "cell-2/scale:color")
  # a long list of cells is cut short
  many <- do.call(hconcat, rep(list(one), 6))
  msg <- plot_lint(many, rules = "single_level_scale")$message[1]
  expect_match(msg, "the same in cell-2, cell-3, cell-4 and 2 more\\)$")
})

test_that("insets are linted under their own name, plots drawn as marks not", {
  one <- cb_plot(color = one)
  lots <- vplot(data.frame(x = 1:30, y = 1:30, g = sprintf("g%02d", 1:30))) |>
    mark_point(x = x, y = y, color = g)
  # a one-cell composition (an inset() base) names its plot's findings as
  # the plot alone does; the inset under its own name
  lt <- suppressWarnings(plot_lint(inset(one, lots)))
  expect_identical(lt$node[lt$rule == "single_level_scale"], "scale:color")
  expect_identical(
    lt$node[lt$rule == "legend_overflow"],
    "cell-1-inset-1/scale:color"
  )
  # in a composition of several cells, the base cell is named
  lt <- suppressWarnings(plot_lint(
    hconcat(cb_plot(), inset(cb_plot(), one)),
    rules = "single_level_scale"
  ))
  expect_identical(lt$node, "cell-2-inset-1/scale:color")
  # a plot drawn as a mark is not linted
  host <- cb_plot() |>
    annotate("grob", x = 3, y = 25, grob = one, width = 90, height = 60)
  expect_equal(nrow(plot_lint(host, rules = "single_level_scale")), 0L)
})

test_that("nested, design and inset compositions report their cells", {
  one <- cb_plot(color = one)
  lt <- plot_lint(
    hconcat(cb_plot(), vconcat(cb_plot(), one)),
    rules = "single_level_scale"
  )
  expect_identical(lt$node, "cell-3/scale:color")
  lt <- plot_lint(
    concat(cb_plot(), one, design = list(area(1, 1), area(1, 2))),
    rules = "single_level_scale"
  )
  expect_identical(lt$node, "cell-2/scale:color")
})

test_that("legend_overflow judges the collected legend as a whole", {
  pts <- function(lev) {
    vplot(data.frame(x = seq_along(lev), y = seq_along(lev), g = lev)) |>
      mark_point(x = x, y = y, color = g)
  }
  a <- pts(sprintf("a%02d", 1:15))
  b <- pts(sprintf("b%02d", 1:15))
  # 30 keys in one collected legend, though neither scale has too many
  lt <- plot_lint(hconcat(a, b, guides = "collect"), rules = "legend_overflow")
  expect_identical(lt$node, "legend")
  expect_match(lt$message, "30 keys across 2 guides")
  # kept legends are judged one by one
  expect_equal(
    nrow(plot_lint(hconcat(a, b, guides = "keep"), rules = "legend_overflow")),
    0L
  )
  # a design composition's collected legend too
  lt <- plot_lint(
    concat(a, b, design = list(area(1, 1), area(1, 2)), guides = "collect"),
    rules = "legend_overflow"
  )
  expect_identical(lt$node, "legend")
  # and a nested one's, under its own name
  lt <- plot_lint(
    hconcat(cb_plot(), vconcat(a, b, guides = "collect"), guides = "keep"),
    rules = "legend_overflow"
  )
  expect_identical(lt$node, "comp-1-legend")
})

test_that("grammar lint reports on a table's sparklines", {
  df <- data.frame(name = c("a", "b"))
  df$trend <- list(c(1, 3, 2, 5), c(2, 2, 4, 3))
  one_level <- function(v) {
    vplot(data.frame(x = seq_along(v), y = v, g = "k")) |>
      mark_line(x = x, y = y, color = g)
  }
  vt <- vtable(df, spark = list(trend = one_level))
  # (a full plot in a sparkline's cell leaves out its axes and legend: one
  # warning for the table, naming its sizes; short of height alone with
  # macOS fonts, of width too with the CI runner's)
  expect_warning(
    lt <- plot_lint(vt, rules = "single_level_scale"),
    "Not enough (room|height).*sparkline legend.*row_height"
  )
  expect_identical(lt$node, c("cell-1/scale:color", "cell-2/scale:color"))
  expect_match(lt$message[1], "^cell-1: .*the same in cell-2")
})

test_that("a collected size legend counts its keys", {
  g <- list(kind = "size", sc = list(legend_breaks = 1:5, legend_labels = 1:5))
  expect_identical(.lint_guide_keys(g), 5L)
  expect_identical(
    .lint_guide_keys(list(kind = "color_continuous", sc = list())),
    0L
  )
  b <- .plan_build(
    cb_plot(size = hp),
    scope = .scope_root(),
    ctx = .compile_ctx()
  )
  keys <- vapply(.build_outside_guides(b), .lint_guide_keys, 1L)
  expect_true(all(keys > 0L))
})

# ---- alignment -------------------------------------------------------------

test_that("faceted cells align when their panel grids line up", {
  a <- cb_plot() |> facet_wrap(~am)
  b <- cb_plot("hp", "qsec") |>
    facet_wrap(~vs) |>
    labs(y = "a much longer y title")
  plain <- cb_plot("hp", "qsec")
  # a column of cells with as many panel columns, a row with as many rows
  expect_true(.comp_alignable(vconcat(a, b)))
  expect_true(.comp_alignable(hconcat(a, plain)))
  # with different counts the cell with more panels collapses them into
  # one panel area in that direction, and stays aligned
  collapse <- function(comp) .comp_cell_collapse(comp, .comp_cell_modes(comp))
  expect_identical(.comp_cell_modes(vconcat(a, plain)), c("aligned", "aligned"))
  expect_identical(
    collapse(vconcat(a, plain)),
    list(c(col = TRUE, row = FALSE), c(col = FALSE, row = FALSE))
  )
  expect_identical(
    collapse(hconcat(a, cb_plot() |> facet_grid(gear ~ .))),
    list(c(col = FALSE, row = FALSE), c(col = FALSE, row = TRUE))
  )
  # aspect-locked cells are blocks of the grid, which the others align around
  fixed <- hconcat(plain, plain |> coord_fixed())
  expect_true(.comp_alignable(fixed))
  expect_identical(.comp_cell_modes(fixed), c("aligned", "opaque"))
  expect_identical(
    .comp_cell_modes(hconcat(plain, plain |> coord_polar())),
    c("aligned", "opaque")
  )
  # the aligned faceted cells share their panel columns
  pan <- cb_panels(vconcat(a, b))
  for (p in c("1-1", "1-2")) {
    c1 <- cb_row(pan, paste0("cell-1-panel-", p))
    c2 <- cb_row(pan, paste0("cell-2-panel-", p))
    expect_equal(c1$px0, c2$px0)
    expect_equal(c1$px1, c2$px1)
  }
})

# In an aligned composition each sub-plot's legends sit on the side
# their guide (or the sub-plot's theme) asks for, not always on its right.

cls_mt <- transform(mtcars, fcyl = factor(cyl), fam = factor(am))
cls_panels <- function(x) {
  vellum::vl_scene_model(vellum::as_vellum_scene(x))$panels
}
cls_row <- function(pan, name) pan[pan$name == name, , drop = FALSE]

test_that("a sub-plot's guide positions are honoured when aligned", {
  p1 <- vplot(cls_mt) |>
    mark_point(x = wt, y = mpg, color = fcyl) |>
    guides(color = guide_legend(position = "bottom"))
  p2 <- vplot(cls_mt) |>
    mark_point(x = hp, y = qsec, shape = fam) |>
    guides(shape = guide_legend(position = "left"))
  comp <- wrap_plots(list(p1, p2), guides = "keep")
  expect_true(vellumplot:::.comp_alignable(comp))
  pan <- cls_panels(comp)
  c1 <- cls_row(pan, "cell-1-panel-1-1")
  c2 <- cls_row(pan, "cell-2-panel-1-1")
  bottom <- cls_row(pan, "cell-1-legend-bottom")
  left <- cls_row(pan, "cell-2-legend-left")
  expect_identical(nrow(bottom), 1L)
  expect_identical(nrow(left), 1L)
  # below the first panel, within its columns; left of the second panel
  expect_gt(bottom$y0, c1$y1)
  expect_gte(bottom$x0, c1$px0)
  expect_lte(bottom$x1, c1$px1)
  expect_lt(left$x1, c2$x0)
  expect_gt(left$x0, c1$x1)
  # panels still line up across the row
  expect_equal(c1$py0, c2$py0)
  expect_equal(c1$py1, c2$py1)
  # no legend went to a right band
  expect_false(any(grepl("(^|-)legend$", pan$name)))
})

test_that("a sub-plot's theme legend position is honoured when aligned", {
  top <- vplot(cls_mt) |>
    mark_point(x = wt, y = mpg, color = fcyl) |>
    theme(legend.position = "top")
  plain <- vplot(cls_mt) |> mark_point(x = hp, y = qsec)
  pan <- cls_panels(wrap_plots(list(top, plain), guides = "keep"))
  # scoped by its cell
  leg <- cls_row(pan, "cell-1-legend")
  c1 <- cls_row(pan, "cell-1-panel-1-1")
  expect_identical(nrow(leg), 1L)
  expect_lte(leg$y1, c1$py0 + 1e-6)
  # the cell's plan holds a top legend track and no right one, which the
  # composition merges into its grid
  ids <- vellumplot:::.plan_plot(top, ctx = NULL, solve = FALSE)$tracks$id
  expect_true("legend-top" %in% ids)
  expect_false("legend-right" %in% ids)
})

test_that("collecting pools legends from every side; inside stays put", {
  p1 <- vplot(cls_mt) |>
    mark_point(x = wt, y = mpg, color = fcyl) |>
    guides(color = guide_legend(position = "bottom"))
  p2 <- vplot(cls_mt) |>
    mark_point(x = hp, y = qsec, shape = fam, color = fcyl) |>
    guides(
      shape = guide_legend(position = "left"),
      color = guide_legend(position = "inside")
    )
  plans <- lapply(
    list(p1, p2),
    vellumplot:::.plan_plot,
    ctx = NULL,
    solve = FALSE
  )
  pooled <- vellumplot:::.pool_guides(lapply(plans, function(pl) {
    vellumplot:::.build_outside_guides(pl$build)
  }))
  expect_setequal(
    vapply(pooled, function(g) g$kind, ""),
    c("color_discrete", "shape")
  )
  pan <- cls_panels(wrap_plots(list(p1, p2), guides = "collect"))
  expect_true("legend" %in% pan$name)
  # the inside legend stays with its cell (scoped)
  expect_true("cell-2-legend-inside" %in% pan$name)
  expect_false(any(grepl("legend-(left|bottom)$", pan$name)))
})

test_that("a right-hand legend is drawn as before", {
  p <- vplot(cls_mt) |> mark_point(x = wt, y = mpg, color = fcyl)
  q <- vplot(cls_mt) |> mark_point(x = hp, y = qsec)
  pan <- cls_panels(wrap_plots(list(p, q), guides = "keep"))
  leg <- cls_row(pan, "cell-1-legend")
  c1 <- cls_row(pan, "cell-1-panel-1-1")
  c2 <- cls_row(pan, "cell-2-panel-1-1")
  expect_gt(leg$x0, c1$x1)
  expect_lt(leg$x1, c2$x0)
})

# The collected legend follows the composition theme's legend.position,
# as patchwork's does.
test_that("a collected legend honours the composition's legend.position", {
  p1 <- vplot(cls_mt) |> mark_point(x = wt, y = mpg, color = fcyl)
  p2 <- vplot(cls_mt) |> mark_point(x = hp, y = qsec, color = fcyl)
  at <- function(pos) {
    comp <- wrap_plots(list(p1, p2), guides = "collect")
    if (!is.null(pos)) {
      comp <- theme(comp, legend.position = pos)
    }
    pan <- cls_panels(comp)
    list(
      leg = cls_row(pan, "legend"),
      c1 = cls_row(pan, "cell-1-panel-1-1"),
      c2 = cls_row(pan, "cell-2-panel-1-1")
    )
  }
  right <- at(NULL)
  expect_identical(nrow(right$leg), 1L)
  expect_gt(right$leg$x0, right$c2$x1)
  left <- at("left")
  expect_lt(left$leg$x1, left$c1$x0)
  top <- at("top")
  expect_lte(top$leg$y1, top$c1$py0 + 1e-6)
  expect_gte(top$leg$x0, top$c1$x0)
  expect_lte(top$leg$x1, top$c2$x1)
  bottom <- at("bottom")
  expect_gt(bottom$leg$y0, bottom$c1$y1)
  expect_gte(bottom$leg$x0, bottom$c1$x0)
  expect_lte(bottom$leg$x1, bottom$c2$x1)
  # panels still line up, and a top / bottom legend takes no column
  expect_equal(top$c1$py0, top$c2$py0)
  expect_gt(top$c2$x1, right$c2$x1)
  none <- at("none")
  expect_identical(nrow(none$leg), 0L)
  # the sub-plots' own themes do not move the collected legend (as patchwork)
  sub <- wrap_plots(
    list(p1 |> theme(legend.position = "bottom"), p2),
    guides = "collect"
  )
  pan <- cls_panels(sub)
  expect_gt(cls_row(pan, "legend")$x0, cls_row(pan, "cell-2-panel-1-1")$x1)
})

# A collected legend merges only guides that draw the same -- the
# same aesthetic, palette and key glyph, not just the same title and levels.

gk_n <- function(x, txt) {
  svg <- scene_svg_of(x)
  lengths(regmatches(svg, gregexpr(paste0(">", txt, "<"), svg, fixed = TRUE)))
}
gk_manual <- vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = factor(cyl)) |>
  scale_color_manual(values = c("red", "green", "blue"))
gk_default <- vplot(mtcars) |> mark_point(x = wt, y = hp, color = factor(cyl))
gk_bar <- vplot(mtcars) |> mark_bar(x = factor(gear), fill = factor(cyl))

test_that("a manual palette next to the default palette gives two legends", {
  comp <- hconcat(gk_manual, gk_default, guides = "collect")
  expect_true(vellumplot:::.comp_alignable(comp))
  expect_identical(gk_n(comp, "factor(cyl)"), 2L)
  # beside a block too
  blocked <- concat(
    gk_manual |> facet_wrap(~am, ncol = 1),
    gk_default,
    guides = "collect",
    design = "AB"
  )
  expect_identical(gk_n(blocked, "factor(cyl)"), 2L)
})

test_that("a point colour legend next to a bar fill legend gives two legends", {
  comp <- hconcat(gk_default, gk_bar, guides = "collect")
  expect_identical(gk_n(comp, "factor(cyl)"), 2L)
})

test_that("identical guides still merge into one legend", {
  other <- vplot(mtcars) |> mark_point(x = wt, y = qsec, color = factor(cyl))
  expect_identical(
    gk_n(hconcat(gk_default, other, guides = "collect"), "factor(cyl)"),
    1L
  )
  expect_identical(
    gk_n(hconcat(gk_manual, gk_manual, guides = "collect"), "factor(cyl)"),
    1L
  )
  # and across the two layouts' plans: a faceted cell beside a plain one
  expect_identical(
    gk_n(
      hconcat(gk_default |> facet_wrap(~am), other, guides = "collect"),
      "factor(cyl)"
    ),
    1L
  )
})

test_that("a guide's position does not keep identical guides apart", {
  # the collected legend sits on the composition's side either way
  bottom <- vplot(mtcars) |>
    mark_point(x = wt, y = qsec, color = factor(cyl)) |>
    guides(color = guide_legend(position = "bottom"))
  expect_identical(
    gk_n(hconcat(gk_default, bottom, guides = "collect"), "factor(cyl)"),
    1L
  )
  expect_identical(
    gk_n(
      hconcat(gk_default |> facet_wrap(~am), bottom, guides = "collect"),
      "factor(cyl)"
    ),
    1L
  )
})

test_that("the guide key ignores closures but not palettes or glyphs", {
  plan <- function(p) {
    lay <- vellumplot:::.plan_plot(p, ctx = NULL)$lay
    unlist(lay$legend_groups[vellumplot:::.LEGEND_SIDES], recursive = FALSE)
  }
  key <- function(p) vellumplot:::.guide_key(plan(p)[[1]])
  other <- vplot(mtcars) |> mark_point(x = wt, y = qsec, color = factor(cyl))
  expect_identical(key(gk_default), key(other))
  expect_false(identical(key(gk_default), key(gk_manual)))
  expect_false(identical(key(gk_default), key(gk_bar)))
})

test_that("a composition with a faceted cell collects two different legends", {
  # two distinct collected legends combine their (named) sizes
  comp <- hconcat(
    gk_default |> facet_wrap(~am),
    vplot(mtcars) |> mark_point(x = wt, y = hp, color = factor(gear)),
    guides = "collect"
  )
  expect_no_error(scene_svg_of(comp))
  expect_identical(gk_n(comp, "factor(gear)"), 1L)
})

# Secondary axes in aligned compositions and the rows a too-short
# aligned composition gives up with them.

sec_text <- function(p) {
  x <- unlist(vellum::vl_as_scene_spec(vellum::as_vellum_scene(p)))
  unname(x[grepl("label\\.v[0-9]*$", names(x))])
}

sec_vp_names <- function(p) {
  x <- unlist(vellum::vl_as_scene_spec(vellum::as_vellum_scene(p)))
  unique(unname(x[grepl("vp\\.name\\.v$", names(x))]))
}

sec_panels <- function(p) {
  m <- vellum::vl_scene_model(vellum::as_vellum_scene(p))$panels
  m <- m[grepl("panel-", m$name), , drop = FALSE]
  # (the panel viewports' own extents)
  m <- m[order(m$name), c("name", "px0", "py0", "px1", "py1")]
  names(m) <- c("name", "x0", "y0", "x1", "y1")
  m
}

sec_both <- function() {
  vplot(data.frame(x = 1:3, y = 1:3)) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(sec.axis = dup_axis(name = "TOPX")) |>
    scale_y_continuous(sec.axis = sec_axis(~ . * 10, name = "RIGHTY"))
}
sec_plain <- function() vplot(mtcars) |> mark_point(x = wt, y = mpg)
sec_x <- function() {
  sec_plain() |> scale_x_continuous(sec.axis = dup_axis(name = "TOPX"))
}
sec_y <- function() {
  sec_plain() |> scale_y_continuous(sec.axis = dup_axis(name = "RIGHTY"))
}

test_that("an aligned cell draws its secondary axes and titles", {
  p <- hconcat(sec_both(), sec_plain())
  txt <- sec_text(p)
  expect_true(all(c("TOPX", "RIGHTY") %in% txt))
  # the sec_axis(~ . * 10) labels
  expect_true(all(c("10", "20", "30") %in% txt))
  nm <- sec_vp_names(p)
  # scoped by the cell like its primary axes
  expect_true(any(grepl("^cell-1-axis-x2-[0-9]+$", nm)))
  expect_true(any(grepl("^cell-1-axis-y2-[0-9]+$", nm)))
  expect_true(all(c("cell-1-axis-title-x2", "cell-1-axis-title-y2") %in% nm))
  expect_false(any(grepl("^cell-2-axis-[xy]2", nm)))
  expect_false(any(grepl("^axis-[xy]2", nm)))
})

test_that("cells without a secondary axis stay aligned with one", {
  # a top axis in one cell: the row's panels keep one top and bottom edge
  m <- sec_panels(hconcat(sec_x(), sec_plain()))
  expect_equal(m$y0[1], m$y0[2])
  expect_equal(m$y1[1], m$y1[2])
  # and they sit lower than without the top axis
  m0 <- sec_panels(hconcat(sec_plain(), sec_plain()))
  expect_gt(m$y0[1], m0$y0[1])
  # a right axis in one cell of a column: the panels keep one right edge
  m <- sec_panels(vconcat(sec_y(), sec_plain()))
  expect_equal(m$x0[1], m$x0[2])
  expect_equal(m$x1[1], m$x1[2])
  # a 2 x 2 grid where only some cells have one
  g <- wrap_plots(
    list(sec_both(), sec_plain(), sec_plain(), sec_x()),
    ncol = 2,
    guides = "keep"
  )
  m <- sec_panels(g)
  expect_equal(m$y0[1], m$y0[2])
  expect_equal(m$y0[3], m$y0[4])
  expect_equal(m$x1[1], m$x1[3])
  expect_equal(m$x1[2], m$x1[4])
  expect_identical(sum(sec_text(g) == "TOPX"), 2L)
})

test_that("compositions without secondary axes keep their grid", {
  glo <- function(comp) {
    plans <- vellumplot:::.comp_plans(comp, ctx = NULL)$plans
    rt0 <- vellumplot:::.resolve_theme(vellumplot:::.comp_figure_theme(comp))
    g <- vellumplot:::.composition_grid(plans, comp, rt0)
    g$model <- vellumplot:::.comp_track_model(g, plans, comp)
    g
  }
  sec_ids <- c("axis-x2-labels", "axis-x2-title", "axis-y2-labels")
  g0 <- glo(hconcat(sec_plain(), sec_plain()))
  expect_false(any(sec_ids %in% g0$model$id))
  g1 <- glo(hconcat(sec_x(), sec_plain()))
  expect_length(g1$heights, length(g0$heights) + 2L)
  expect_length(g1$widths, length(g0$widths))
  # both cells share the row's secondary tracks: one merged pair
  expect_identical(sum(g1$model$id == "axis-x2-labels", na.rm = TRUE), 1L)
  expect_identical(sum(g1$model$id == "axis-x2-title", na.rm = TRUE), 1L)
})

test_that("guide_axis() on the primary axis leaves the secondary one plain", {
  p <- hconcat(sec_x() |> guides(x = guide_axis(angle = 45)), sec_plain())
  expect_true("TOPX" %in% sec_text(p))
  # the plain secondary labels keep a one-line row: the panels' top edge is
  # where it is without the primary guide's angle
  lab <- c("aaaaaaaaaa", "bbbbbbbbbb", "cccccccccc", "dddddddddd")
  px <- sec_plain() |>
    scale_x_continuous(sec.axis = sec_axis(~., breaks = 2:5, labels = lab))
  m0 <- sec_panels(hconcat(px, sec_plain()))
  m90 <- sec_panels(hconcat(
    px |> guides(x = guide_axis(angle = 90)),
    sec_plain()
  ))
  expect_equal(m90$y0, m0$y0)
  expect_equal(m90$y0[1], m90$y0[2])
  # and so in a single plot
  top <- function(p) sec_panels(p)$y0
  expect_equal(top(px |> guides(x = guide_axis(angle = 90))), top(px))
})

test_that("custom secondary breaks and labels keep a column aligned", {
  py <- sec_plain() |>
    scale_y_continuous(
      sec.axis = sec_axis(
        ~ . * 0.425,
        name = "km per litre",
        breaks = c(5, 10, 14),
        labels = c("five km/l", "ten km/l", "fourteen km/l")
      )
    )
  p <- vconcat(py, sec_plain(), sec_plain())
  txt <- sec_text(p)
  expect_true(all(
    c("km per litre", "five km/l", "ten km/l", "fourteen km/l") %in% txt
  ))
  m <- sec_panels(p)
  expect_equal(m$x0, rep(m$x0[1], 3))
  expect_equal(m$x1, rep(m$x1[1], 3))
})

test_that("secondary axes reach the widget under cell-scoped names", {
  svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(
    hconcat(sec_both(), sec_plain())
  ))
  for (nm in c(
    "cell-1-axis-x2-3",
    "cell-1-axis-y2-6",
    "cell-1-axis-title-x2",
    "cell-1-axis-title-y2"
  )) {
    expect_match(svg, paste0('data-vellum-panel="', nm, '"'), fixed = TRUE)
  }
  # vellumwidget finds secondary axis groups by this pattern
  # (`AXIS_SEC_RE`, srcts/features/constants.ts)
  groups <- regmatches(svg, gregexpr('data-vellum-panel="[^"]*"', svg))[[1]]
  groups <- sub('^data-vellum-panel="(.*)"$', "\\1", groups)
  expect_setequal(
    groups[grepl("(^|-)axis-[xy]2-", groups)],
    c("cell-1-axis-x2-3", "cell-1-axis-y2-6")
  )
})

test_that("secondary axes survive collected guides and nesting", {
  pc <- sec_plain() |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    scale_y_continuous(sec.axis = sec_axis(~ . * 0.425, name = "km/l"))
  p <- hconcat(
    pc,
    sec_plain() |> mark_point(color = factor(cyl)),
    guides = "collect"
  )
  expect_true("km/l" %in% sec_text(p))
  p <- hconcat(sec_plain(), vconcat(sec_both(), sec_plain()))
  txt <- sec_text(p)
  expect_true(all(c("TOPX", "RIGHTY") %in% txt))
  expect_true(any(grepl("^cell-2-axis-x2-", sec_vp_names(p))))
})

test_that("a faceted cell keeps its secondary axis", {
  pf <- sec_x() |> facet_wrap(~am)
  expect_true("TOPX" %in% sec_text(hconcat(pf, sec_plain())))
})

test_that("an aligned cell rejects a secondary axis a single plot rejects", {
  expect_error(
    sec_text(hconcat(sec_x() |> coord_flip(), sec_plain())),
    "not supported with"
  )
  expect_error(
    sec_text(hconcat(sec_x() |> coord_trans(x = "log10"), sec_plain())),
    "not supported with"
  )
  expect_error(
    sec_text(hconcat(sec_x() |> add_marginal(), sec_plain())),
    "not supported together with"
  )
})

test_that("long secondary x labels wrap in an aligned cell", {
  kw <- paste0("Pneu mono ultra ", letters[1:6], " volcano sis")
  p <- sec_plain() |>
    scale_x_continuous(
      sec.axis = sec_axis(~., breaks = 1:6 * 0.7 + 1, labels = kw)
    )
  comp <- hconcat(p, sec_plain(), width = 6, height = 4)
  labels_of <- function(x) {
    tx <- drawn_text(layout_scene(x))
    tx <- tx[grepl("Pneu", tx$label, fixed = TRUE), , drop = FALSE]
    tx[order(tx$x0), , drop = FALSE]
  }
  walk <- function(x) {
    if (!is.list(x)) {
      return(NULL)
    }
    if (identical(x$class, "grob_text")) {
      return(list(x))
    }
    do.call(c, lapply(x, walk))
  }
  g <- walk(vellum::vl_as_scene_spec(vellum::as_vellum_scene(comp)))
  g <- Filter(function(z) any(grepl("Pneu", unlist(z$label))), g)
  # (a word such as "volcano" is wider than its slot, so the wrapped labels
  # thin rather than overlap, keeping more than one)
  expect_gt(length(g), 1L)
  expect_lte(length(g), 6L)
  expect_true(all(vapply(g, function(z) isTRUE(is.finite(z$width$v)), NA)))
  tx <- labels_of(comp)
  n <- nrow(tx)
  expect_true(n < 2L || all(tx$x0[-1] >= tx$x1[-n] - 0.5))
  # on a page wide enough for the words, every label is kept, wrapped
  wide <- labels_of(hconcat(p, sec_plain(), width = 12, height = 4))
  expect_identical(nrow(wide), 6L)
  expect_true(all(grepl("\n", wide$label)))
  expect_true(all(wide$x0[-1] >= wide$x1[-6] - 0.5))
})

# The long secondary x labels of `sec_wrap_plot()`, wrapped or not.
sec_wrap_plot <- function() {
  kw <- paste0("Pneu mono ultra ", letters[1:6], " volcano sis")
  sec_plain() |>
    scale_x_continuous(
      sec.axis = sec_axis(~., breaks = 1:6 * 0.7 + 1, labels = kw)
    )
}
sec_wrapped <- function(p) {
  walk <- function(x) {
    if (!is.list(x)) {
      return(NULL)
    }
    if (identical(x$class, "grob_text")) {
      return(list(x))
    }
    do.call(c, lapply(x, walk))
  }
  g <- walk(vellum::vl_as_scene_spec(vellum::as_vellum_scene(p)))
  g <- Filter(function(z) any(grepl("Pneu", unlist(z$label))), g)
  vapply(g, function(z) isTRUE(is.finite(z$width$v)), NA)
}

test_that("wrapped secondary end labels get no needless side spacer", {
  # One long top end label that wraps: the panels need only the room the
  # same label needs on the primary axis, in a cell and in a single plot.
  # (Its longest word cannot break, so with a wide font -- Linux CI's, or
  # Verdana -- it still reaches past the panel and a small spacer is right;
  # measured unwrapped, the cell's panel shrank to under half its width.)
  kw <- c(
    "short",
    "short",
    "short",
    "Pneumonoultramicroscopic silicovolcanoconiosis disease name"
  )
  s <- sec_plain() |>
    scale_x_continuous(sec.axis = sec_axis(~., breaks = 2:5, labels = kw))
  q <- sec_plain() |> scale_x_continuous(breaks = 2:5, labels = kw)
  m <- sec_panels(hconcat(sec_plain(), s, width = 6, height = 4))
  mq <- sec_panels(hconcat(sec_plain(), q, width = 6, height = 4))
  m0 <- sec_panels(hconcat(sec_plain(), sec_plain(), width = 6, height = 4))
  expect_equal(m$x1, mq$x1)
  expect_gt(m$x1[2] - m$x0[2], 0.75 * (m0$x1[2] - m0$x0[2]))
  s@width <- 3
  s@height <- 4
  q@width <- 3
  q@height <- 4
  expect_equal(sec_panels(s)$x1, sec_panels(q)$x1)
})

test_that("a too-short composition first un-wraps secondary x labels", {
  # wrapped, the labels leave the panels too short; on one line they fit, so
  # no row is dropped
  p <- hconcat(
    sec_wrap_plot() |> labs(title = "Tt", subtitle = "Ss", caption = "Cc"),
    sec_plain(),
    width = 6,
    height = 3.32
  )
  expect_true(all(sec_wrapped(p)))
  # (the secondary axis has no title, so it keeps no title track)
  p@height <- 2.42
  expect_no_warning(w <- sec_wrapped(p))
  # (on one line the six labels collide on the narrow panel, so they thin
  # like primary labels)
  expect_gte(length(w), 1L)
  expect_lt(length(w), 6L)
  expect_false(any(w))
  expect_true(all(c("Tt", "Ss", "Cc") %in% sec_text(p)))
})

test_that("a too-short aligned composition drops secondary x axes first", {
  a <- sec_x() |> labs(x = "weight")
  p <- hconcat(a, sec_plain() |> labs(x = "weight"), height = 1.02)
  expect_warning(txt <- sec_text(p), "cell\\s+secondary\\s+x\\s+axes")
  expect_false("TOPX" %in% txt)
  expect_true("weight" %in% txt)
  # shorter still: the x-axis titles follow, after the secondary axes
  p@height <- 0.62
  expect_warning(
    txt <- sec_text(p),
    "cell\\s+secondary\\s+x\\s+axes\\s+and\\s+cell\\s+x-axis\\s+titles"
  )
  expect_false(any(c("TOPX", "weight") %in% txt))
  # one that fits keeps them
  p@height <- 4
  expect_no_warning(txt <- sec_text(p))
  expect_true(all(c("TOPX", "weight") %in% txt))
})

test_that("a too-short aligned composition keeps secondary y axes", {
  # as a single plot, which never drops its secondary y axis
  p <- hconcat(sec_y() |> labs(x = "weight"), sec_plain(), height = 0.62)
  expect_warning(txt <- sec_text(p), "cell\\s+x-axis\\s+titles")
  expect_false("weight" %in% txt)
  # (its title, longer than the page is tall, is left out rather than run
  # off the page)
  expect_false("RIGHTY" %in% txt)
  nm <- suppressWarnings(sec_vp_names(p))
  expect_true(any(grepl("^cell-1-axis-y2-", nm)))
})

# An sf sub-plot is aspect-locked and needs projection + graticule, so it
# is a block of the grid, laid out on its box as a lone plot (which projects
# sf correctly).

test_that("an inset over several cells leaves their panels aligned", {
  pa <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  pb <- vplot(mtcars) |> mark_point(x = wt, y = hp * 1000)
  comp <- vconcat(pa, pb) |>
    inset(pb, left = 0.6, right = 0.95, bottom = 0.6, top = 0.95)
  expect_true(.comp_alignable(comp))
  pn <- scene_model_of(comp)$panels
  x0 <- pn$x0[pn$name %in% c("cell-1-panel-1-1", "cell-2-panel-1-1")]
  expect_length(x0, 2L)
  expect_equal(x0[1], x0[2])
  # the inset is drawn, over the figure, under its own scope
  ins <- pn[pn$name == "cell-1-inset-1-panel-1-1", ]
  expect_identical(nrow(ins), 1L)
  expect_gt(ins$x0, max(x0))
  # behind the cells too, and an inset over one plot keeps its own layout
  behind <- vconcat(pa, pb) |> inset(pb, on_top = FALSE)
  expect_true(.comp_alignable(behind))
  expect_true(
    "cell-1-inset-1-panel-1-1" %in% scene_model_of(behind)$panels$name
  )
  expect_false(.comp_alignable(inset(pa, pb)))
})

test_that("a plain composition still uses the aligned path", {
  comp <- concat(
    vplot(mtcars) |> mark_point(x = wt, y = mpg),
    vplot(mtcars) |> mark_point(x = hp, y = mpg)
  )
  expect_true(vellumplot:::.comp_alignable(comp))
})

test_that("an explicit coord_sf sub-plot takes a block of the aligned grid", {
  skip_if_not_installed("sf")
  nc <- sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
  m <- vplot(nc) |> mark_sf() |> coord_sf(crs = 3857, graticule = TRUE)
  s <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  comp <- concat(m, s)
  expect_true(vellumplot:::.comp_alignable(comp))
  expect_identical(vellumplot:::.comp_cell_modes(comp), c("opaque", "aligned"))
  expect_renders(comp)
})

test_that("an sf layer alone (auto-adopted coord) also takes a block", {
  skip_if_not_installed("sf")
  nc <- sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
  m <- vplot(nc) |> mark_sf()
  s <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_identical(
    vellumplot:::.comp_cell_modes(concat(m, s)),
    c("opaque", "aligned")
  )
})

test_that("cells side by side keep their own strip.placement", {
  cell <- function(levels, mult, placement) {
    d <- data.frame(x = 1:4, y = 1:4, f = rep(levels, each = 2))
    vplot(d) |>
      mark_point(x = x, y = y) |>
      scale_x_continuous(sec.axis = sec_axis(~ . * mult)) |>
      facet_wrap(~f) |>
      theme(strip.placement = placement)
  }
  # is the strip above the secondary axis labels (outside), or below them?
  strip_above <- function(tx, strip, label) {
    tx$y0[tx$label == strip][1] < min(tx$y0[tx$label == label])
  }
  for (comp in list(
    hconcat(
      cell(c("p", "q"), 100, "outside"),
      cell(c("r", "s"), 1000, "inside")
    ),
    vconcat(
      cell(c("p", "q"), 100, "outside"),
      cell(c("r", "s"), 1000, "inside")
    )
  )) {
    tx <- drawn_text(vellum::as_vellum_scene(comp, width = 8, height = 6))
    expect_true(strip_above(tx, "p", "200"))
    expect_false(strip_above(tx, "r", "2000"))
  }
})

test_that("long facet strip labels wrap in an aligned composition as they do alone", {
  df <- data.frame(
    x = 1:6,
    y = 1:6,
    g = rep(
      c(
        "A rather long facet label one",
        "Another long facet label two",
        "Third long facet label here"
      ),
      2
    )
  )
  p <- vplot(df, width = 4, height = 3) |>
    mark_point(x = x, y = y) |>
    facet_wrap(~g)
  strips <- function(x) {
    tx <- drawn_text(vellum::as_vellum_scene(x))
    tx$label[grepl("facet|label", tx$label)]
  }
  alone <- strips(p)
  expect_length(alone, 3L)
  expect_true(all(grepl("\n", alone, fixed = TRUE)))
  comp <- hconcat(p, p)
  comp@width <- 8
  comp@height <- 3
  expect_true(.comp_alignable(comp))
  cells <- strips(comp)
  expect_length(cells, 6L)
  expect_true(all(grepl("\n", cells, fixed = TRUE)))
  # the labels start inside the figure
  tx <- drawn_text(vellum::as_vellum_scene(comp))
  expect_true(all(tx$x0[grepl("facet|label", tx$label)] >= 0))
})

test_that("a polar cell is a block of the grid: the other cells stay aligned", {
  a <- cb_plot()
  b <- cb_plot("hp", "disp") |> labs(y = "a much longer y-axis title")
  polar <- vplot(cb_mt) |> mark_bar(x = fcyl) |> coord_polar()
  comp <- vconcat(a, b, polar, width = 6, height = 9)
  expect_identical(.comp_cell_modes(comp), c("aligned", "aligned", "opaque"))
  pan <- cb_panels(comp)
  pa <- cb_row(pan, "cell-1-panel-1-1")
  pb <- cb_row(pan, "cell-2-panel-1-1")
  pp <- cb_row(pan, "cell-3-panel-1-1")
  expect_equal(pa$x0, pb$x0, tolerance = 1e-6)
  expect_equal(pa$x1, pb$x1, tolerance = 1e-6)
  # the polar panel keeps its shape inside its block, the bottom row
  expect_gte(pp$y0, pb$y1)
  expect_lte(pp$y1, 9 * 96)
  expect_gte(pp$x0, 0)
  expect_lte(pp$x1, 6 * 96)
})

test_that("a short fixed-aspect cell gives up no row of its aligned neighbours that frees it nothing", {
  pa <- cb_plot() |> labs(x = "weight (1000 lbs)", title = "cell title")
  fx <- cb_plot() |> labs(title = "fixed")
  # the fixed cell's block spans its composition row, the aligned cell's
  # title and axis rows included: their going gives it nothing, so the
  # aligned cell keeps them as it does beside a plain cell (the fixed cell
  # may still give up its own)
  kept <- function(s) {
    c("cell title", "weight (1000 lbs)") %in% drawn_text(s)$label
  }
  for (h in c(1.1, 1.2, 1.3)) {
    plain <- layout_scene(hconcat(pa, fx, width = 6, height = h))
    fixed <- layout_scene(
      hconcat(pa, fx |> coord_fixed(ratio = 0.5), width = 6, height = h)
    )
    expect_identical(kept(fixed), kept(plain))
  }
})

test_that("a short polar cell keeps its angle labels while the figure caption can go", {
  pa <- cb_plot()
  pol <- vplot(cb_mt) |>
    mark_bar(x = fcyl, fill = factor(gear)) |>
    coord_polar() |>
    labs(title = "polar title")
  w <- lapply(c(1.2, 1.3, 1.4), function(h) {
    comp <- hconcat(pa, pol, width = 6, height = h) |>
      compose_annotation(title = "Figure title", caption = "Figure caption")
    scene_warnings(layout_scene(comp))
  })
  # the polar block's labels need room the figure caption gives: the
  # caption goes first, and the labels stay
  expect_false(any(grepl("angle", unlist(w))))
  expect_true(any(grepl("figure caption", unlist(w))))
})

test_that("a plot_spacer() cell keeps its neighbours aligned and takes no tag", {
  a <- cb_plot()
  b <- cb_plot("hp", "disp") |> labs(x = "a longer x-axis title")
  comp <- hconcat(a, plot_spacer(), b, width = 9, height = 3) |>
    compose_annotation(tag_levels = "A")
  expect_true(.comp_alignable(comp))
  s <- vellum::as_vellum_scene(comp)
  pan <- vellum::vl_scene_model(s)$panels
  pa <- cb_row(pan, "cell-1-panel-1-1")
  pb <- cb_row(pan, "cell-2-panel-1-1")
  expect_equal(pa$y0, pb$y0, tolerance = 1e-6)
  expect_equal(pa$y1, pb$y1, tolerance = 1e-6)
  tx <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
  tags <- tx[tx$kind == "text" & tx$label %in% c("A", "B", "C"), ]
  # the second plot is "B", over its own cell: the spacer took no letter
  expect_setequal(tags$label, c("A", "B"))
  expect_gte(tags$x0[tags$label == "B"], pa$x1)
})

test_that("a nested composition with a plot_spacer() collects its legends into an outer one", {
  polar <- vplot(cb_mt) |> mark_bar(x = fcyl) |> coord_polar()
  inner <- hconcat(cb_plot(), plot_spacer(), cb_plot())
  comp <- hconcat(polar, inner, width = 9, height = 3)
  expect_identical(comp@guides, "collect")
  expect_no_error(vellum::as_vellum_scene(comp))
})

test_that("a ragged wrap_plots() grid aligns its rows and columns", {
  pl <- lapply(c("mpg", "disp", "hp", "qsec", "drat"), function(y) {
    cb_plot("wt", y)
  })
  pl[[2]] <- pl[[2]] |> labs(y = "a much longer y-axis title")
  comp <- wrap_plots(pl, nrow = 2, width = 9, height = 5)
  expect_equal(c(comp@nrow, comp@ncol), c(2, 3))
  expect_true(.comp_alignable(comp))
  pan <- cb_panels(comp)
  p <- lapply(1:5, function(i) cb_row(pan, sprintf("cell-%d-panel-1-1", i)))
  # the cells of each row share their panel tops and bottoms
  for (i in 2:3) {
    expect_equal(p[[i]]$y0, p[[1]]$y0, tolerance = 1e-6)
    expect_equal(p[[i]]$y1, p[[1]]$y1, tolerance = 1e-6)
  }
  expect_equal(p[[5]]$y0, p[[4]]$y0, tolerance = 1e-6)
  # the cells of each column share their panel edges, the longer y title
  # in the second column included
  expect_equal(p[[4]]$x0, p[[1]]$x0, tolerance = 1e-6)
  expect_equal(p[[5]]$x0, p[[2]]$x0, tolerance = 1e-6)
  expect_equal(p[[5]]$x1, p[[2]]$x1, tolerance = 1e-6)
})

test_that("a block's background stays beneath an aligned neighbour's end tick labels", {
  two <- data.frame(
    d = as.Date("2000-01-01") + 0:59,
    v = sin(1:60 / 5),
    h = rep(c("row one", "row two"), 30)
  )
  a <- vplot(two) |> mark_line(x = d, y = v)
  f <- vplot(two) |>
    mark_line(x = d, y = v, color = h) |>
    facet_wrap(~h, ncol = 1)
  for (w in c(5.5, 6.5, 7.5)) {
    comp <- hconcat(a, free(f), width = w, height = 3)
    expect_identical(.comp_cell_modes(comp), c("aligned", "opaque"))
    nodes <- utils::getFromNamespace(".resolved_nodes", "vellum")(
      layout_scene(comp)
    )
    # no filled rect drawn after a text overlaps that text's ink
    tx <- which(nodes$kind == "text" & !is.na(nodes$label))
    fill <- which(nodes$kind == "rect" & nodes$has_fill)
    covered <- vapply(
      tx,
      function(i) {
        later <- fill[fill > i]
        any(
          nodes$ink_x0[later] < nodes$ink_x1[i] - 0.5 &
            nodes$ink_x1[later] > nodes$ink_x0[i] + 0.5 &
            nodes$ink_y0[later] < nodes$ink_y1[i] - 0.5 &
            nodes$ink_y1[later] > nodes$ink_y0[i] + 0.5
        )
      },
      NA
    )
    expect_identical(
      nodes$label[tx][covered],
      character(),
      info = paste(w, "in")
    )
  }
})

test_that("a cell left out of the alignment aligns again once nothing it clashes with stays", {
  fg <- cb_plot() |> facet_grid(am ~ vs)
  p <- cb_plot()
  # the first row's faceted cells leave out the plain cell beside them, then
  # their columns leave them out; the plain cell then clashes with nothing
  # and aligns with the plain cell below it
  comp <- concat(fg, fg, p, p, p, p, ncol = 3, width = 9, height = 5)
  expect_identical(.comp_cell_modes(comp), rep("aligned", 6))
  # (the faceted cells collapse their panels both ways)
  expect_identical(
    .comp_cell_collapse(comp, .comp_cell_modes(comp)),
    c(
      rep(list(c(col = TRUE, row = TRUE)), 2),
      rep(list(c(col = FALSE, row = FALSE)), 4)
    )
  )
  pan <- cb_panels(comp)
  p3 <- cb_row(pan, "cell-3-panel-1-1")
  p6 <- cb_row(pan, "cell-6-panel-1-1")
  expect_equal(p3$x0, p6$x0, tolerance = 1e-6)
  expect_equal(p3$x1, p6$x1, tolerance = 1e-6)
})

test_that("a nested composition is a block beside an aligned plot", {
  pc <- cb_plot(color = fcyl)
  inner <- vconcat(pc, cb_plot("hp", "disp", color = fcyl))
  comp <- hconcat(pc, inner, width = 9, height = 4) |>
    compose_annotation(tag_levels = "A")
  expect_identical(.comp_cell_modes(comp), c("aligned", "opaque"))
  expect_true(.comp_alignable(comp))
  s <- vellum::as_vellum_scene(comp)
  pan <- vellum::vl_scene_model(s)$panels
  pan <- pan[grepl("-panel-", pan$name), ]
  expect_setequal(
    pan$name,
    c("cell-1-panel-1-1", "cell-2-panel-1-1", "cell-3-panel-1-1")
  )
  p1 <- cb_row(pan, "cell-1-panel-1-1")
  inner_pan <- pan[pan$name != "cell-1-panel-1-1", ]
  expect_true(all(inner_pan$x0 >= p1$x1))
  # the nested legend joins the outer collected one: drawn once
  tx <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
  tx <- tx[tx$kind == "text" & !is.na(tx$label), ]
  expect_identical(sum(tx$label == "fcyl"), 1L)
  # tagged as the same composition given as a design
  indep <- concat(pc, inner, design = "AB", width = 9, height = 4) |>
    compose_annotation(tag_levels = "A")
  ti <- utils::getFromNamespace(".resolved_nodes", "vellum")(
    vellum::as_vellum_scene(indep)
  )
  tags <- function(t) sort(t$label[t$kind == "text" & t$label %in% LETTERS])
  expect_identical(tags(tx), tags(ti))
})

test_that("a composition of blocks only is laid out on the grid", {
  polar <- vplot(cb_mt) |> mark_bar(x = fcyl) |> coord_polar()
  comp <- hconcat(polar, plot_spacer(), polar, width = 9, height = 3)
  expect_identical(.comp_cell_modes(comp), c("opaque", "empty", "opaque"))
  expect_true(.comp_alignable(comp))
  # each polar block keeps its panel inside its third of the page
  pan <- vellum::vl_scene_model(vellum::as_vellum_scene(comp))$panels
  pan <- pan[grepl("-panel-1-1$", pan$name), ]
  expect_identical(nrow(pan), 2L)
  expect_lte(max(pan$x1[1]), 9 * 96 / 3 + 0.01)
  expect_gte(min(pan$x0[2]), 2 * 9 * 96 / 3 - 0.01)
})

test_that("a composition of blocks only keeps a collected legend its panels leave room for", {
  mt <- transform(mtcars, cyl_f = factor(cyl))
  pp <- vplot(mt) |>
    mark_point(x = wt, y = mpg, color = cyl_f) |>
    coord_polar()
  x <- hconcat(pp, pp, guides = "collect")
  x@width <- 8
  x@height <- 0.9
  w <- character()
  s <- withCallingHandlers(
    vellum::as_vellum_scene(x),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  expect_no_match(paste(w, collapse = "\n"), "figure\\s+legend")
  tx <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
  expect_true("cyl_f" %in% tx$label[tx$kind == "text"])
  # the legend beside the blocks leaves them the panels they have without it
  panels <- function(s) {
    pan <- vellum::vl_scene_model(s)$panels
    pan <- pan[grepl("-panel-1-1$", pan$name), ]
    pan$y1 - pan$y0
  }
  bare <- hconcat(pp, pp, guides = "collect") |>
    theme(legend.position = "none")
  bare@width <- 8
  bare@height <- 0.9
  expect_near(
    panels(s),
    panels(suppressWarnings(vellum::as_vellum_scene(bare))),
    0.5
  )
})

test_that("a cell wraps its x-axis title to the room a lone plot's has", {
  a <- cb_plot() |>
    labs(x = "a rather long x-axis title that wraps under a narrow panel")
  title_of <- function(x) {
    s <- suppressWarnings(vellum::as_vellum_scene(x))
    tx <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
    tx$label[tx$kind == "text" & grepl("rather", tx$label)]
  }
  # centred under the panels, the title reaches over the tracks beside them
  # in a cell as in a lone plot: with no plot margin, which a lone plot's
  # title reaches into too, the two have the same room and wrap it alike
  for (w in seq(2, 3.5, by = 0.1)) {
    lone <- theme(a, plot.margin = 0)
    lone@width <- w
    lone@height <- 3
    cell <- theme(concat(a, width = w, height = 3), plot.margin = 0)
    expect_identical(title_of(cell), title_of(lone), info = paste(w, "in"))
  }
})

test_that("a cell's wrapped y-axis title stays within its panels' height once its wrap moves the grid", {
  d <- data.frame(
    x = factor(c(
      "a long category label",
      "another long category",
      "a third quite long one",
      "and a fourth long label"
    )),
    y = 1:4
  )
  p <- vplot(d) |>
    mark_bar(x = x, y = y) |>
    labs(y = "a long y-axis title that needs to wrap to the panel height here")
  q <- cb_plot()
  # the wrapped title widens its column, the panel narrows, its x labels
  # wrap to more lines and the panel gets shorter: the title is checked
  # again on that grid
  for (w in c(4, 5, 6)) {
    for (h in seq(1.6, 3, by = 0.2)) {
      s <- suppressWarnings(vellum::as_vellum_scene(
        hconcat(p, q, width = w, height = h)
      ))
      pan <- cb_row(vellum::vl_scene_model(s)$panels, "cell-1-panel-1-1")
      tx <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
      title <- tx[tx$kind == "text" & grepl("y-axis title", tx$label), ]
      if (nrow(title)) {
        expect_lte(
          title$y1 - title$y0,
          pan$y1 - pan$y0 + 0.5,
          label = paste(w, "x", h, "in")
        )
      }
    }
  }
})

test_that("a nested composition's date cells are built again only for their block", {
  two <- data.frame(
    d = as.Date("2000-01-01") + 0:59,
    v = sin(1:60 / 5),
    h = rep(c("a", "b"), 30)
  )
  p <- vplot(two) |> mark_line(x = d, y = v, color = h)
  comp <- hconcat(p, vconcat(p, p, guides = "collect"), width = 9, height = 4)
  builds <- 0L
  build <- .plan_build_new
  local_mocked_bindings(.plan_build_new = function(...) {
    builds <<- builds + 1L
    build(...)
  })
  suppressWarnings(vellum::as_vellum_scene(comp))
  # (once each to collect the legends, once each on the box the figure's
  # legend leaves: the outer cell for its share, the nested ones for their
  # block)
  expect_equal(builds, 6L)
})

test_that("figure bands span the whole figure unless the composition's theme aligns them with the panels", {
  long <- paste(rep("a fairly long figure title", 4), collapse = " ")
  comp <- hconcat(
    cb_plot(color = fcyl) |> labs(y = "a long y-axis title"),
    cb_plot("hp", "disp"),
    guides = "collect",
    width = 6,
    height = 3
  ) |>
    compose_annotation(
      title = long,
      subtitle = "A subtitle",
      caption = "A caption"
    )
  at <- function(s, pattern, side) {
    tx <- drawn_text(s)
    tx[[side]][grepl(pattern, tx$label)]
  }
  margin_px <- 5.5 / 72.27 * 96
  edges <- function(s) {
    pan <- scene_panels(s)
    c(
      left = min(pan$x0[grepl("^cell-1-panel", pan$name)]),
      right = max(pan$x1[grepl("^cell-2-panel", pan$name)])
    )
  }
  # by default, as patchwork's annotation, across the whole figure inside
  # its margin: left of the y axis and past the collected legend; a cell's
  # theme setting "panel" (every plot's default) does not change that
  for (x in list(comp, theme(comp, plot.title.position = "plot"))) {
    s <- layout_scene(x)
    e <- edges(s)
    expect_equal(at(s, "fairly", "x0"), margin_px, tolerance = 0.01)
    expect_lt(at(s, "fairly", "x0"), e[["left"]] - 1)
    expect_near(at(s, "caption", "x1"), 6 * 96 - margin_px, 0.5)
    expect_gt(at(s, "caption", "x1"), e[["right"]] + 1)
  }

  # set to "panel" on the composition, the title and subtitle start at the
  # first panel's left edge, the caption ends at the last panel's right
  # edge, and the title wraps between them
  s <- layout_scene(theme(
    comp,
    plot.title.position = "panel",
    plot.caption.position = "panel"
  ))
  e <- edges(s)
  expect_equal(at(s, "fairly", "x0"), e[["left"]], tolerance = 0.01)
  expect_equal(at(s, "subtitle", "x0"), e[["left"]], tolerance = 0.01)
  expect_near(at(s, "caption", "x1"), e[["right"]], 0.5)
  expect_match(at(s, "fairly", "label"), "\n")
  expect_lte(at(s, "fairly", "x1"), e[["right"]] + 0.01)
  expect_length(off_page(s, 6, 3), 0L)
})

test_that("a figure title aligned with the panels keeps clear of the collected legend beside them", {
  long <- paste(rep("a fairly long figure title", 5), collapse = " ")
  keyed <- function(n) {
    lv <- paste("level", seq_len(n))
    d <- data.frame(x = seq_len(n), y = seq_len(n), f = factor(lv, levels = lv))
    vplot(d) |> mark_point(x = x, y = y, color = f)
  }
  laid <- function(p, w, h, pos) {
    comp <- theme(
      hconcat(p, p, guides = "collect", width = w, height = h) |>
        compose_annotation(
          title = long,
          subtitle = long,
          caption = "a caption"
        ),
      plot.title.position = pos,
      plot.caption.position = pos
    )
    layout_scene(comp)
  }
  keys_of <- function(tx) tx[grepl("^level", tx$label), ]
  for (n in c(3, 8, 14)) {
    for (h in c(2.5, 3.4)) {
      for (w in c(4, 6, 8)) {
        p <- keyed(n)
        info <- paste(n, "keys at", w, "x", h, "in")
        s <- laid(p, w, h, "panel")
        tx <- drawn_text(s)
        k <- keys_of(tx)
        # the legend is kept wherever it is with the bands across the
        # whole figure, which leave it the most room
        kept_plot <- nrow(keys_of(drawn_text(laid(p, w, h, "plot"))))
        expect_identical(nrow(k), kept_plot, label = info)
        expect_true(
          all(k$ink_y0 > -0.5 & k$ink_y1 < h * 96 + 0.5),
          label = info
        )
        bands <- tx[grepl("fairly|a caption", tx$label), ]
        pan <- scene_panels(s)
        pan <- pan[grepl("panel-", pan$name), ]
        for (b in seq_len(nrow(bands))) {
          # inside the panel span ...
          expect_gte(bands$x0[b], min(pan$x0) - 0.5, label = info)
          expect_lte(bands$x1[b], max(pan$x1) + 0.5, label = info)
          # ... and clear of the legend's keys
          hit <- k$ink_x0 < bands$ink_x1[b] &
            k$ink_x1 > bands$ink_x0[b] &
            k$ink_y0 < bands$ink_y1[b] &
            k$ink_y1 > bands$ink_y0[b]
          expect_false(any(hit), label = info)
        }
      }
    }
  }
  # on a page so short that the bands aligned with the panels leave the
  # legend less height than a guide that cannot split needs, the legend
  # keeps the packing the bands across the figure left it
  p <- keyed(3)
  kept_plot <- nrow(keys_of(drawn_text(laid(p, 6, 2, "plot"))))
  if (kept_plot == 0L) {
    skip("the legend goes at 6 x 2 in with these fonts even with \"plot\"")
  }
  expect_identical(nrow(keys_of(drawn_text(laid(p, 6, 2, "panel")))), kept_plot)
})

test_that("a figure title aligned with the panels reaches a block's outer edge", {
  long <- paste(rep("a fairly long figure title", 4), collapse = " ")
  pol <- cb_plot() |> coord_polar()
  margin_px <- 5.5 / 72.27 * 96
  # a block's panel is placed only when it is laid out on its box, so at
  # either end of the grid the bands reach the block's edge, its axes
  # included: here the figure's margin
  for (comp in list(
    hconcat(pol, cb_plot(), width = 6, height = 3),
    vconcat(pol, cb_plot(), width = 4, height = 5)
  )) {
    comp <- theme(
      compose_annotation(comp, title = long, caption = "A caption"),
      plot.title.position = "panel",
      plot.caption.position = "panel"
    )
    expect_identical(.comp_cell_modes(comp), c("opaque", "aligned"))
    s <- layout_scene(comp)
    tx <- drawn_text(s)
    pan <- scene_panels(s)
    polar <- pan[pan$name == "cell-1-panel-1-1", ]
    title <- tx[grepl("fairly", tx$label), ]
    expect_equal(title$x0, margin_px, tolerance = 0.01)
    expect_lte(title$x0, polar$x0 + 0.01)
  }
  # at the right end, the caption ends at the block's edge
  comp <- theme(
    compose_annotation(
      hconcat(cb_plot(), pol, width = 6, height = 3),
      caption = "A caption"
    ),
    plot.caption.position = "panel"
  )
  tx <- drawn_text(layout_scene(comp))
  expect_near(tx$x1[tx$label == "A caption"], 6 * 96 - margin_px, 0.5)
})

test_that("a cell's wrapped x-axis title overlaps no other text and stays on the page", {
  lt <- "a rather long x-axis title that has to wrap under its panel"
  a <- cb_plot(color = fcyl) |> labs(x = lt)
  b <- cb_plot("hp", "disp", color = fcyl) |>
    labs(x = lt, y = "a long y title\nin two lines")
  c <- cb_plot("qsec", "drat") |>
    labs(x = lt) |>
    scale_y_continuous(sec.axis = dup_axis(name = "secondary y"))
  cases <- list(
    function(w) hconcat(a, b, c, width = w, height = 3),
    function(w) {
      theme(
        concat(a, b, c, a, ncol = 2, width = w, height = 5),
        legend.position = "bottom"
      )
    }
  )
  for (k in seq_along(cases)) {
    for (w in c(3.5, 4.5, 5.5)) {
      s <- layout_scene(cases[[k]](w))
      tx <- drawn_text(s)
      inks <- function(i) {
        c(tx$ink_x0[i], tx$ink_x1[i], tx$ink_y0[i], tx$ink_y1[i])
      }
      over <- function(p, q) {
        p[1] < q[2] - 0.5 &&
          q[1] < p[2] - 0.5 &&
          p[3] < q[4] - 0.5 &&
          q[3] < p[4] - 0.5
      }
      titles <- which(grepl("rather", tx$label))
      clash <- as.character(unlist(lapply(titles, function(i) {
        others <- setdiff(seq_len(nrow(tx)), i)
        tx$label[others][vapply(others, function(j) over(inks(i), inks(j)), NA)]
      })))
      info <- paste("case", k, "at", w, "in")
      expect_identical(clash, character(), info = info)
      expect_true(all(tx$ink_x0 > -0.5 & tx$ink_x1 < w * 96 + 0.5), info = info)
    }
  }
})
