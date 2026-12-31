# One plot plan. `.plan_plot()` is the only code that measures a plot;
# `.draw_planned()` draws the plan without measuring. The plan's track model
# names every track of the plot's grid (R/plot-plan.R).

pp_mt <- transform(mtcars, car = rownames(mtcars), fcyl = factor(cyl))
pp_base <- function(...) {
  vplot(pp_mt, ...) |> mark_point(x = wt, y = mpg, color = fcyl)
}
pp_plan <- function(p, ...) .plan_plot(p, ctx = NULL, ...)
# a track's name for these tests: its role, with its number when the role
# has several tracks ("panel-col-2", "gap-row-1"; "axis-y-title")
pp_key <- function(tk) {
  many <- tk$id %in% tk$id[tk$k > 1L]
  ifelse(many, paste0(tk$id, "-", tk$k), tk$id)
}
pp_ids <- function(plan, dir = NULL) {
  tk <- plan$tracks
  key <- pp_key(tk)
  if (!is.null(dir)) {
    key <- key[tk$dir == dir]
  }
  key
}
pp_track <- function(plan, id) {
  tk <- plan$tracks
  tk[pp_key(tk) == id, , drop = FALSE]
}

test_that("every track of the grid is in the model, once, by index", {
  plan <- pp_plan(pp_base() |> labs(title = "T", subtitle = "S", caption = "C"))
  expect_s3_class(plan, "vellumplot_plot_plan")
  tk <- plan$tracks
  expect_identical(sum(tk$dir == "col"), length(plan$lay$widths))
  expect_identical(sum(tk$dir == "row"), length(plan$lay$heights))
  expect_false(anyDuplicated(paste(tk$id, tk$k)) > 0L)
  expect_identical(tk$index[tk$dir == "col"], seq_along(plan$lay$widths))
  expect_identical(
    pp_ids(plan, "col"),
    c("axis-y-title", "axis-y-labels", "panel-col", "legend-right")
  )
  expect_identical(
    pp_ids(plan, "row"),
    c(
      "title",
      "subtitle",
      "panel-row",
      "axis-x-labels",
      "axis-x-title",
      "caption"
    )
  )
  # the role indices of the layout name the same tracks
  expect_identical(pp_track(plan, "title")$index, plan$lay$title_row)
  expect_identical(pp_track(plan, "legend-right")$index, plan$lay$legend_col)
  # measured sizes are the layout's; the panel is flexible
  for (k in seq_len(nrow(tk))) {
    u <- if (tk$dir[k] == "col") plan$lay$widths else plan$lay$heights
    if (is.na(tk$mm[k])) {
      expect_gt(tk$null[k], 0)
    } else {
      expect_equal(tk$mm[k], vellum::vl_convert(u[tk$index[k]], "mm"))
    }
  }
  # drop priorities follow `.DROP_TABLE`; panel rows keep their minimum
  drop <- stats::setNames(tk$drop, pp_key(tk))
  expect_identical(
    unname(drop[c("caption", "subtitle", "title", "axis-x-title")]),
    c(1L, 2L, 3L, 5L)
  )
  expect_identical(unname(drop["axis-x-labels"]), 6L)
  expect_identical(drop[["axis-y-labels"]], 10L)
  expect_true(is.na(drop[["panel-col"]]))
  expect_identical(pp_track(plan, "panel-row")$min_mm, .PANEL_MIN_MM)
  expect_identical(pp_track(plan, "caption")$min_mm, 0)
  expect_true(pp_track(plan, "axis-x-labels")$thin)
  expect_identical(pp_track(plan, "title")$wrap, "band")
})

test_that("facets: one panel track per panel, one gap per gap, strips", {
  wrap <- pp_plan(pp_base() |> facet_wrap(~gear, nrow = 1))
  expect_identical(
    grep("^(panel|gap)-col", pp_ids(wrap, "col"), value = TRUE),
    c("panel-col-1", "gap-col-1", "panel-col-2", "gap-col-2", "panel-col-3")
  )
  expect_true("strip-wrap" %in% pp_ids(wrap, "row"))
  gaps <- wrap$tracks[wrap$tracks$id == "gap-col", ]
  expect_equal(gaps$mm, rep(wrap$rt[["panel.spacing"]], 2))

  grid <- pp_plan(pp_base() |> facet_grid(cyl ~ am))
  rows <- pp_ids(grid, "row")
  expect_identical(
    grep("^(panel|gap)-row", rows, value = TRUE),
    c(
      "panel-row-1",
      "gap-row-1",
      "panel-row-2",
      "gap-row-2",
      "panel-row-3"
    )
  )
  expect_true("strip-col" %in% rows)
  expect_true("strip-row" %in% pp_ids(grid, "col"))
  # a strip track is sized on its own side: column strips in a row track,
  # the rotated row strips in a column track
  expect_identical(pp_track(grid, "strip-col")$dir, "row")
  expect_identical(pp_track(grid, "strip-row")$dir, "col")
  expect_gt(pp_track(grid, "strip-row")$mm, 0)
  # one-line labels: the rotated row strip is as wide as a column strip is
  # tall (not sized by the label's width)
  expect_equal(pp_track(grid, "strip-row")$mm, pp_track(grid, "strip-col")$mm)

  # a free scale's label tracks share the role, numbered by panel column,
  # so a composition matches them with a shared scale's one track
  free <- pp_plan(pp_base() |> facet_wrap(~gear, nrow = 1, scales = "free"))
  ylab <- free$tracks[free$tracks$id == "axis-y-labels", ]
  expect_identical(ylab$k, 1:3)
  expect_identical(ylab$index[1], free$lay$ylabels_col[1])
})

test_that("polar, fixed aspect and flip plans", {
  polar <- pp_plan(pp_base() |> coord_polar())
  expect_true(polar$lay$respect)
  expect_equal(pp_track(polar, "axis-y-labels")$mm, 0)
  expect_equal(pp_track(polar, "axis-x-title")$mm, 0)

  fixed <- pp_plan(pp_base() |> coord_fixed(ratio = 2))
  expect_true(fixed$lay$respect)
  w <- pp_track(fixed, "panel-col")$null
  h <- pp_track(fixed, "panel-row")$null
  xr <- diff(range(fixed$built$scales$x$domain))
  yr <- diff(range(fixed$built$scales$y$domain))
  expect_equal(h / w, 2 * yr / xr)

  flip <- pp_plan(pp_base() |> coord_flip())
  expect_true(flip$flip)
  expect_identical(flip$hshared$aesthetic, "y")
})

test_that("an sf map is planned projected, aspect-locked", {
  skip_if_not_installed("sf")
  nc <- sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
  plan <- pp_plan(vplot(nc) |> mark_sf(fill = AREA))
  expect_identical(plan$co@kind, "sf")
  expect_true(plan$lay$respect)
  expect_true(plan$built$sf_geographic)
  expect_true(all(c("panel-col", "panel-row") %in% plan$tracks$id))
})

test_that("marginal tracks and secondary axes are planned", {
  marg <- pp_plan(pp_base() |> add_marginal())
  expect_true(all(
    c("marginal-top", "gap-marginal-top") %in% pp_ids(marg, "row")
  ))
  expect_true(all(
    c("marginal-right", "gap-marginal-right") %in% pp_ids(marg, "col")
  ))
  expect_equal(pp_track(marg, "marginal-top")$null, 0.15)

  sec <- pp_plan(
    pp_base() |>
      scale_x_continuous(sec.axis = sec_axis(~ . * 2, name = "twice")) |>
      scale_y_continuous(sec.axis = dup_axis())
  )
  rows <- pp_ids(sec, "row")
  cols <- pp_ids(sec, "col")
  expect_true(all(c("axis-x2-title", "axis-x2-labels") %in% rows))
  expect_true(all(c("axis-y2-labels", "axis-y2-title") %in% cols))
  expect_gt(pp_track(sec, "axis-x2-labels")$mm, 0)
  expect_identical(pp_track(sec, "axis-x2-labels")$drop, 4L)
  # an aligned composition's grid reads the secondary-axis tracks off the
  # cell's plan (none left out of the track model)
  secp <- pp_base() |>
    scale_x_continuous(sec.axis = sec_axis(~ . * 2, name = "twice")) |>
    scale_y_continuous(sec.axis = dup_axis())
  comp <- hconcat(secp, pp_base())
  plans <- .comp_plans(comp, ctx = NULL)$plans
  glo <- .composition_grid(plans, comp, .resolve_theme(NULL))
  model <- .comp_track_model(glo, plans, comp)
  mm <- function(id) {
    at <- model[which(model$id == id), ]
    units <- if (at$dir == "col") glo$widths else glo$heights
    vellum::vl_convert(units[at$index], "mm")
  }
  cell <- plans[[1]]
  for (id in c(
    "axis-x2-labels",
    "axis-x2-title",
    "axis-y2-labels",
    "axis-y2-title"
  )) {
    expect_equal(mm(id), pp_track(cell, id)$mm)
  }
  expect_gt(mm("axis-x2-labels"), 0)
})

test_that("insets aligned to the plot are placed by the plan", {
  base <- pp_base() |> labs(title = "T", caption = "C")
  guest <- vplot(pp_mt) |> mark_point(x = hp, y = qsec)
  comp <- inset(base, guest, 0, 0, 1, 1, align_to = "panel")
  ins <- list(
    insets = comp@insets,
    which = 1L,
    box_mm = c(6, 4) * 25.4,
    scopes = list(.scope_root())
  )
  plan <- pp_plan(base, insets = ins)
  at <- plan$insets[[1]]
  expect_identical(at$span$rows, rep(plan$lay$panel_row, 2))
  expect_identical(at$span$cols, rep(plan$lay$panel_col, 2))
  expect_length(at$mm, 2L)
  expect_true(all(at$mm > 0))
})

# Plan `p`, then draw the plan with every plot-level measurer stubbed to an
# error: the SVG must be the plot's own.
pp_draw_stubbed <- function(p) {
  ref <- as_vellum_scene(p)
  ctx <- .compile_ctx()
  old <- .ctx_bind(ctx)
  on.exit(.ctx_bind(old), add = TRUE)
  plan <- .plan_plot(p, ctx = ctx)
  measured <- function(...) stop("measured while drawing")
  local_mocked_bindings(
    .plan_plot = measured,
    .build_panels = measured,
    .build_layout = measured,
    .plan_tracks = measured,
    .panel_mm = measured,
    .lay_panel_mm = measured,
    .panel_extent = measured,
    .solve_overrun = measured,
    .drop_kind = measured,
    .measure_mm = measured,
    .inset_span_mm = measured,
    .track_h = measured,
    .track_w = measured,
    .track_h_band = measured,
    .x_track_h = measured,
    .axis_keep = measured,
    .content_fit = measured,
    .legend_width = measured,
    .legend_height = measured,
    .legend_stack_height = measured,
    .legend_inside_box = measured,
    .legend_pack = measured,
    .legend_fit = measured,
    .legend_columns = measured,
    .legend_rows = measured
  )
  scene <- vellum::vl_scene(
    width = p@width,
    height = p@height,
    dpi = p@dpi,
    bg = "white",
    title = ref@title
  )
  scene <- .draw_planned(scene, plan, describe = TRUE)
  svg <- function(s) {
    f <- withr::local_tempfile(fileext = ".svg")
    vellum::vl_render(s, f)
    readLines(f, warn = FALSE)
  }
  expect_identical(svg(scene), svg(ref))
}

test_that("drawing a plan measures nothing", {
  # the panels are built, the grid laid out and solved, and the boxes that
  # take no track measured once, in the plan
  pp_draw_stubbed(
    pp_base() |>
      facet_wrap(~gear) |>
      labs(title = "A long enough title", caption = "C") |>
      scale_x_continuous(sec.axis = dup_axis())
  )
  # an inside legend box, and one guide inside beside a legend on the right
  pp_draw_stubbed(pp_base() |> theme(legend.position = "inside"))
  pp_draw_stubbed(
    vplot(pp_mt) |>
      mark_point(x = wt, y = mpg, color = fcyl, shape = factor(am)) |>
      guides(shape = guide_legend(position = "inside"))
  )
  inside <- .plan_plot(
    pp_base() |> theme(legend.position = "inside"),
    ctx = NULL
  )
  expect_length(inside$lay$legend_inside_box, 3L)
  expect_s3_class(inside$lay$legend_inside_box$pack, "vellumplot_legend_pack")
  # legends beside, above and below the panels, and per panel, are drawn
  # as the plan packed them
  pp_draw_stubbed(pp_base(height = 2) |> theme(legend.position = "bottom"))
  pp_draw_stubbed(
    vplot(pp_mt) |>
      mark_point(x = wt, y = mpg, color = fcyl) |>
      facet_wrap(~am) |>
      resolve_scale(color = "independent")
  )
})

test_that("a legend's packing sizes its track and is what the plan stores", {
  two <- vplot(pp_mt) |>
    mark_point(x = wt, y = mpg, color = factor(carb), shape = factor(gear))
  plan <- pp_plan(two)
  pack <- plan$lay$legend_packs$right
  expect_s3_class(pack, "vellumplot_legend_pack")
  expect_identical(pack$orient, "vertical")
  expect_length(pack$guides, 2L)
  # the legend's column is exactly as wide as its packed box
  expect_equal(pp_track(plan, "legend-right")$mm, pack$width)
  expect_equal(
    pack$width,
    vellum::vl_convert(
      .legend_width(
        plan$lay$legend_groups$right,
        plan$rt,
        plan$lay$legend_side_avail_h[["right"]]
      ),
      "mm"
    )
  )
  # on a height that holds the taller guide alone, the two guides pack into
  # two columns, each guide in one, and the box widens to hold both
  g <- plan$lay$legend_groups$right
  tall <- max(pack$stacks)
  cols <- .legend_pack(g, plan$rt, "vertical", tall + 0.01)
  expect_length(cols$groups, 2L)
  expect_setequal(unlist(cols$groups), seq_along(cols$guides))
  expect_length(cols$sizes, 2L)
  expect_gt(cols$width, pack$width)
})

test_that("an aligned cell's plan is the same object, kept in step", {
  plan <- pp_plan(pp_base() |> labs(caption = "C"), solve = FALSE)
  expect_s3_class(plan, "vellumplot_plot_plan")
  expect_false(plan$solved)
  expect_true("caption" %in% plan$tracks$id)
  plan$spec@labels["caption"] <- list(NULL)
  plan <- .plan_relayout(plan)
  expect_false("caption" %in% plan$tracks$id)
  expect_identical(
    nrow(plan$tracks),
    length(plan$lay$widths) + length(plan$lay$heights)
  )
  # the composition's merged grid reads the plan's tracks
  merged <- .comp_merge_tracks(list(plan), "col")
  at <- which(merged$id == "axis-y-labels")
  expect_equal(
    vellum::vl_convert(merged$units[[at]], "mm"),
    pp_track(plan, "axis-y-labels")$mm
  )
  rows <- .comp_merge_tracks(list(plan), "row")
  expect_equal(
    vellum::vl_convert(rows$units[[which(rows$id == "caption")]], "mm"),
    0
  )
})

test_that("marginals draw with no keys of their own", {
  keyed <- function(p) {
    m <- vellum::vl_scene_model(as_vellum_scene(p))$elements
    m[!is.na(m$key), , drop = FALSE]
  }
  base <- vplot(pp_mt) |> mark_point(x = wt, y = mpg, data_id = car)
  for (type in c("density", "histogram")) {
    k <- keyed(base |> add_marginal(type = type))
    # only the 32 points carry keys: no marginal curve or bar takes a car's
    expect_setequal(k$key, pp_mt$car)
    expect_identical(nrow(k), 32L)
  }
  # whatever the layer order: a keyed layer last or first
  two <- vplot(pp_mt) |>
    mark_point(x = wt, y = mpg) |>
    mark_point(x = wt, y = mpg, data_id = car, size = 0.5) |>
    add_marginal(type = "histogram")
  expect_setequal(keyed(two)$key, pp_mt$car)
})

test_that("a map rejects a secondary axis", {
  skip_if_not_installed("sf")
  nc <- sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
  map <- vplot(nc) |> mark_sf(fill = AREA)
  expect_snapshot(
    error = TRUE,
    as_vellum_scene(map |> scale_x_continuous(sec.axis = dup_axis()))
  )
  expect_error(
    as_vellum_scene(
      map |> coord_sf(crs = 3857) |> scale_y_continuous(sec.axis = dup_axis())
    ),
    "secondary axis"
  )
  # an sf layer under another coord than the default (which it adopts as
  # coord_sf()) is a map too
  expect_error(
    as_vellum_scene(
      map |> coord_fixed() |> scale_x_continuous(sec.axis = dup_axis())
    ),
    "not supported on a map"
  )
})

test_that("a cell's wrapped x labels are in its track model", {
  long <- function(b) paste("a long tick label that wraps", b)
  p <- pp_base() |> scale_x_continuous(labels = long)
  plan <- pp_plan(p, solve = FALSE)
  glo <- list(
    widths = c(vellum::vl_unit(10, "mm"), vellum::vl_unit(1, "null")),
    heights = c(vellum::vl_unit(1, "null"), vellum::vl_unit(10, "mm")),
    map = list(list(
      panel_col = 2L,
      panel_row = 1L,
      region = list(cols = c(2L, 2L), rows = c(1L, 1L))
    ))
  )
  wrapped <- .comp_wrap_x(list(plan), glo, c(5, 5, 5, 5), c(3, 4))[[1]]
  expect_false(is.null(wrapped$lay$xlabels_h))
  row <- pp_track(wrapped, "axis-x-labels")
  expect_true(row$wrapped)
  expect_equal(row$mm, vellum::vl_convert(wrapped$lay$xlabels_h, "mm"))
  expect_gt(row$mm, pp_track(plan, "axis-x-labels")$mm)
  expect_identical(.lay_heights(wrapped$lay)[row$index], wrapped$lay$xlabels_h)
  # unwrapped again (a figure too short for its rows), the track follows
  back <- .comp_wrap_x(list(wrapped), glo, c(5, 5, 5, 5), c(3, 4), FALSE)[[1]]
  expect_equal(
    pp_track(back, "axis-x-labels")$mm,
    pp_track(plan, "axis-x-labels")$mm
  )
})

test_that("the top and right marginals draw with different sketch seeds", {
  seeds <- list()
  orig <- vellumplot:::.emit_layer
  local_mocked_bindings(
    .emit_layer = function(scene, L, scales, ...) {
      s <- vellumplot:::.mark_sketch(L, scales)
      if (identical(L$mark, "marginal") || !is.null(s)) {
        seeds[[length(seeds) + 1L]] <<- s$seed
      }
      orig(scene, L, scales, ...)
    }
  )
  p <- vplot(pp_mt) |>
    mark_point(x = wt, y = mpg) |>
    add_marginal(type = "density") |>
    theme_sketch()
  as_vellum_scene(p)
  s <- unlist(seeds)
  # the point layer, then the top and the right marginal: three seeds
  expect_length(s, 3L)
  expect_false(anyDuplicated(s) > 0)
})

# How often a compile of `x` builds a plot and solves a plan.
pp_counts <- function(x) {
  n <- c(build = 0L, solve = 0L)
  build <- .plan_build_new
  solve <- .plan_solve_new
  local_mocked_bindings(
    .plan_build_new = function(...) {
      n[["build"]] <<- n[["build"]] + 1L
      build(...)
    },
    .plan_solve_new = function(...) {
      n[["solve"]] <<- n[["solve"]] + 1L
      solve(...)
    }
  )
  suppressWarnings(vellum::as_vellum_scene(x))
  n
}

test_that("a composition builds each of its plots once", {
  p <- pp_base()
  expect_equal(pp_counts(p), c(build = 1L, solve = 1L))
  nested <- vconcat(hconcat(p, p), hconcat(p, p))
  expect_equal(pp_counts(nested)[["build"]], 4L)
  # the figure title is tried against the cells without building them again,
  # and a provisional plan asked for again is not solved again
  titled <- nested |> compose_annotation(title = "Title")
  expect_equal(pp_counts(titled), pp_counts(nested))
  # an inset is a plot of its own
  expect_equal(pp_counts(hconcat(p, p) |> inset(p))[["build"]], 3L)
})

test_that("a composition built once draws as it did built in every pass", {
  p <- pp_base()
  x <- vconcat(hconcat(p, p), hconcat(p, p)) |>
    compose_annotation(title = "Title")
  once <- vellum::vl_scene_svg(vellum::as_vellum_scene(x))
  local_mocked_bindings(
    .ctx_build = function(...) NULL,
    .ctx_solve = function(...) NULL
  )
  expect_identical(vellum::vl_scene_svg(vellum::as_vellum_scene(x)), once)
})

test_that("the track model records what overruns its room even wrapped", {
  p <- vplot(mtcars, width = 3.72, height = 1.52) |>
    mark_point(x = wt, y = mpg) |>
    labs(y = "Fuel economy in miles per US gallon")
  plan <- .plan_solve(.plan_build(p, .scope_root(), NULL), provisional = TRUE)
  tk <- plan$tracks
  expect_identical(pp_track(plan, "axis-y-title")$overrun, "row")
  expect_true(all(is.na(tk$overrun[tk$id != "axis-y-title"])))
  # the solve reads it as the drop kind that leaves that track out
  expect_identical(
    .overrun_kinds(tk),
    structure("y_title", dirs = c(y_title = "row"))
  )
  expect_identical(.overrun_kinds(tk, legends = TRUE), character())
  # a plot that fits records nothing
  fits <- pp_plan(pp_base())
  expect_true(all(is.na(fits$tracks$overrun)))
})

test_that("a secondary y title overruns as its own drop kind", {
  expect_identical(.overrun_kind("axis-y2-title"), "y_sec_title")
  expect_identical(
    .overrun_kind(c("axis-x-title", "legend-left", "legend-top", "gap-row")),
    c("x_title", "legend_cols", "legend_rows", NA)
  )
})

test_that("panel.spacing.x and panel.spacing.y space the columns and the rows", {
  p <- pp_base() |> facet_grid(cyl ~ am)
  gaps <- function(p) {
    tk <- pp_plan(p)$tracks
    list(
      col = unique(tk$mm[tk$id == "gap-col"]),
      row = unique(tk$mm[tk$id == "gap-row"])
    )
  }
  expect_identical(gaps(p), list(col = 1.6, row = 1.6))
  expect_identical(
    gaps(p |> theme(panel.spacing.x = 6)),
    list(col = 6, row = 1.6)
  )
  expect_identical(
    gaps(p |> theme(panel.spacing = 4, panel.spacing.y = 0)),
    list(col = 4, row = 0)
  )
  # NULL unsets one again, which then takes panel.spacing
  expect_identical(
    gaps(p |> theme(panel.spacing.x = 6) |> theme(panel.spacing.x = NULL)),
    list(col = 1.6, row = 1.6)
  )
  expect_error(theme(p, panel.spacing.y = -1), "panel.spacing.y")
})

# The rims each panel of a polar plan draws on the plan's own layout.
pp_polar_rims <- function(plan) {
  page <- c(plan$spec@width, plan$spec@height)
  mm <- .lay_panel_mm(plan$lay, page, plan$rt)
  room <- .lay_panel_room(plan$lay, page, plan$rt)
  bb <- .polar_bbox(plan$co, plan$lay$polar_rmax, plan$lay$polar_reach)
  vapply(
    plan$built$panels,
    function(p) {
      .polar_ctx(plan$co, p$x_sc, p$y_sc, plan$rt, mm, room, bb)$rmax
    },
    0
  )
}
pp_gauge <- function(d, width, height) {
  vplot(d, width = width, height = height) |>
    mark_bar(x = x, y = y, stat = "identity") |>
    coord_radial(start = -pi / 3, end = pi / 3, inner_radius = 0.5)
}
pp_greek <- c("alpha", "bravo", "charlie", "delta", "echo")

test_that("a partial polar arc is shaped for the rim its small panel pulls in", {
  d <- data.frame(x = pp_greek, y = c(3, 5, 2, 4, 6))
  plan <- pp_plan(pp_gauge(d, 1.2, 1.2))
  rim <- plan$lay$polar_rmax
  # (pulled in from 0.8; how far depends on the platform's font metrics)
  expect_lt(rim, .POLAR_RMAX - 0.1)
  # the panel takes the shape of the box around the arc with that rim and
  # its radius labels
  mm <- .lay_panel_mm(plan$lay, c(1.2, 1.2), plan$rt)
  bb <- .polar_bbox(plan$co, rim, plan$lay$polar_reach)
  expect_equal(
    mm[["h"]] / mm[["w"]],
    diff(bb$y) / diff(bb$x),
    tolerance = 1e-6
  )
  # (taller than the box a rim at 0.8 gives)
  bb0 <- .polar_bbox(plan$co)
  expect_gt(diff(bb$y) / diff(bb$x), diff(bb0$y) / diff(bb0$x) + 0.01)
  # and drawn on that box, the panel pulls its rim in to the same radius
  expect_equal(pp_polar_rims(plan), rim, tolerance = 1e-3)

  # with room for its labels the rim stays where it is
  roomy <- pp_plan(pp_gauge(d, 4, 4))
  expect_identical(roomy$lay$polar_rmax, .POLAR_RMAX)
})

test_that("the polar rim solve lays a plot out again at most .POLAR_RIM_PASSES times", {
  d <- data.frame(x = pp_greek, y = c(3, 5, 2, 4, 6))
  plan <- pp_plan(pp_gauge(d, 1.2, 1.2))
  page <- c(1.2, 1.2)
  # the case the cap is for: a partial arc around an inner radius, whose box
  # follows its rim, on a panel small enough to pull its rim in from the
  # default by more than the solve's tolerance
  expect_false(identical(.polar_bbox(plan$co, 0), .polar_bbox(plan$co, 1)))
  expect_lt(plan$lay$polar_rmax, .POLAR_RMAX - 0.1)
  moved <- unlist(.polar_bbox(plan$co, plan$lay$polar_rmax)) -
    unlist(.polar_bbox(plan$co, .POLAR_RMAX))
  expect_gt(max(abs(moved)), .POLAR_RIM_TOL)
  # a layout that never takes the rim it is asked for keeps the box moving,
  # so the solve stops at its cap and returns the last layout
  first <- plan$lay
  first$polar_rmax <- .POLAR_RMAX
  first["polar_reach"] <- list(NULL)
  asked <- numeric()
  lay <- .polar_rim_solve(
    first,
    function(rim, reach) {
      asked <<- c(asked, rim)
      out <- first
      out$pass <- length(asked)
      out
    },
    plan$co,
    plan$built,
    plan$rt,
    page
  )
  expect_length(asked, .POLAR_RIM_PASSES)
  expect_identical(lay$pass, .POLAR_RIM_PASSES)
  # each pass asks for the rim the small panel pulls in to
  expect_true(all(asked < .POLAR_RMAX - 0.1))

  # a layout that takes its rim converges well before the cap
  n <- 0L
  .polar_rim_solve(
    first,
    function(rim, reach) {
      n <<- n + 1L
      out <- first
      out$polar_rmax <- rim
      out["polar_reach"] <- list(reach)
      out
    },
    plan$co,
    plan$built,
    plan$rt,
    page
  )
  expect_lt(n, .POLAR_RIM_PASSES)
})

test_that("faceted polar panels are shaped for the smallest rim among them", {
  d <- data.frame(x = c(letters[1:5], pp_greek), y = c(3, 5, 2, 4, 6))
  d$g <- rep(c("short", "long"), each = 5)
  p <- pp_gauge(d, 2.4, 1.2) |> facet_wrap(~g, scales = "free_x")
  plan <- pp_plan(p)
  rims <- pp_polar_rims(plan)
  expect_equal(plan$lay$polar_rmax, min(rims), tolerance = 1e-3)
  expect_lt(plan$lay$polar_rmax, .POLAR_RMAX - 0.1)
  # the panel with the short labels keeps a wider rim of its own
  expect_gt(max(rims), plan$lay$polar_rmax + 0.1)
})

# --- an inside legend fits the panel area it is placed in ---------------------

# A scatter of 20 points coloured by 20 one-letter levels, titled "grp".
pp_twenty <- function(labels = letters[1:20]) {
  d <- data.frame(x = 1:20, y = 1:20, k = factor(labels, levels = labels))
  vplot(d) |> mark_point(x = x, y = y, color = k) |> labs(color = "grp")
}

# The same with small legend text, so that its legend fits a 3 x 2 in plot
# wrapped, whatever the fonts measure.
pp_twenty_small <- function() {
  pp_twenty() |>
    theme(
      legend.text = element_text(size = 6),
      legend.title = element_text(size = 6)
    )
}

# The ink box (px) of the legend text `labels` drawn in scene `s`.
pp_legend_ink <- function(s, labels) {
  tx <- drawn_text(s)
  tx <- tx[tx$label %in% labels, , drop = FALSE]
  c(
    l = min(tx$ink_x0),
    r = max(tx$ink_x1),
    t = min(tx$ink_y0),
    b = max(tx$ink_y1)
  )
}

# Is the box `ink` (`pp_legend_ink()`) inside the panel area `area`
# (`drawn_cell()`, or the edges of a lone plot's drawn panels)?
pp_expect_inside <- function(ink, area) {
  expect_gte(ink[["l"]], area[["l"]] - 0.5)
  expect_lte(ink[["r"]], area[["r"]] + 0.5)
  expect_gte(ink[["t"]], area[["t"]] - 0.5)
  expect_lte(ink[["b"]], area[["b"]] + 0.5)
}

pp_area <- function(s) {
  pn <- drawn_panels(s)
  c(l = min(pn$x0), r = max(pn$x1), t = min(pn$y0), b = max(pn$y1))
}

test_that("an inside legend taller than its panel wraps its keys into columns inside it", {
  p <- pp_twenty_small() |> theme(legend.position = "inside")
  s <- layout_scene(S7::set_props(p, width = 3, height = 2))
  expect_identical(scene_warnings(s), character())
  labs <- c("grp", letters[1:20])
  expect_setequal(intersect(drawn_text(s)$label, labs), labs)
  pp_expect_inside(pp_legend_ink(s, labs), pp_area(s))
  # (one column of 20 keys would be several times the panel's height)
  ink <- pp_legend_ink(s, letters[1:20])
  expect_gt(ink[["r"]] - ink[["l"]], 3 * (ink[["b"]] - ink[["t"]]) / 4)
})

test_that("a composition cell's inside legend wraps into the cell's panel area", {
  q <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  inner <- pp_twenty_small() |> theme(legend.position = "inside")
  s <- layout_scene(S7::set_props(hconcat(q, inner), width = 6, height = 2))
  expect_identical(scene_warnings(s), character())
  labs <- c("grp", letters[1:20])
  pp_expect_inside(pp_legend_ink(s, labs), drawn_cell(drawn_panels(s), 2))
})

test_that("a faceted plot's inside legend fits the area of all its panels", {
  p <- pp_twenty() |>
    facet_wrap(~ x > 10) |>
    theme(legend.position = "inside")
  s <- layout_scene(S7::set_props(p, width = 4, height = 2.2))
  expect_identical(scene_warnings(s), character())
  labs <- c("grp", letters[1:20])
  area <- pp_area(s)
  ink <- pp_legend_ink(s, labs)
  pp_expect_inside(ink, area)
  # (wider than one panel: it spans the gap between them)
  pn <- drawn_panels(s)
  expect_gt(ink[["r"]] - ink[["l"]], max(pn$x1 - pn$x0))
})

test_that("an inside legend justified past the panel area's edge moves back inside it", {
  d <- transform(pp_mt, n = factor(cyl, labels = c("four", "six", "eight")))
  p <- vplot(d) |> mark_point(x = wt, y = mpg, color = n)
  labs <- c("four", "six", "eight")
  # right/top justification at c(0.95, 0.95) keeps it inside as it is
  s <- layout_scene(
    S7::set_props(
      p |>
        theme(legend.position = c(0.95, 0.95), legend.justification = c(1, 1)),
      width = 4,
      height = 3
    )
  )
  area <- pp_area(s)
  ink <- pp_legend_ink(s, labs)
  pp_expect_inside(ink, area)
  # the left/bottom justification would hang it past the top right corner
  s2 <- layout_scene(
    S7::set_props(
      p |>
        theme(legend.position = c(0.95, 0.95), legend.justification = c(0, 0)),
      width = 4,
      height = 3
    )
  )
  ink2 <- pp_legend_ink(s2, labs)
  pp_expect_inside(ink2, pp_area(s2))
  # (pushed flush with the right and top edges, as far as the right/top
  # justified one sits at 5% in from them)
  expect_gt(ink2[["r"]], ink[["r"]])
  expect_lt(ink2[["t"]], ink[["t"]])
})

test_that("an inside legend too large for its panel area is left out with a warning", {
  long <- sprintf("a rather long level name %02d", 1:20)
  p <- pp_twenty(long) |> theme(legend.position = "inside")
  s <- layout_scene(S7::set_props(p, width = 3, height = 2))
  expect_match(
    scene_warnings(s),
    "Not enough .* for the panels: left out the legend",
    all = FALSE
  )
  expect_length(intersect(drawn_text(s)$label, c("grp", long)), 0L)
  # in a composition cell, as the cells' side legends are
  q <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  s <- layout_scene(S7::set_props(hconcat(q, p), width = 6, height = 2))
  expect_match(scene_warnings(s), "left out the cell legends", all = FALSE)
  expect_length(intersect(drawn_text(s)$label, c("grp", long)), 0L)
})

# Is the scene of `p` the scene drawn with no inside legend fitted?
pp_expect_unfitted <- function(p) {
  svg <- function() {
    vellum::vl_scene_svg(suppressWarnings(vellum::as_vellum_scene(p)))
  }
  fitted <- svg()
  local({
    local_mocked_bindings(.plan_fit_inside = function(plan, area) plan)
    expect_identical(fitted, svg())
  })
}

test_that("an inside legend that fits keeps its size and place", {
  pp_expect_unfitted(pp_base() |> theme(legend.position = "inside"))
  pp_expect_unfitted(
    pp_base() |>
      theme(legend.position = c(0.9, 0.9), legend.justification = c(1, 1))
  )
  pp_expect_unfitted(
    pp_twenty(as.character(1:20)) |>
      theme(legend.position = "inside") |>
      S7::set_props(width = 6, height = 8)
  )
  pp_expect_unfitted(
    hconcat(pp_base(), pp_base() |> theme(legend.position = "inside"))
  )
})

test_that("an inside legend placed outside the panel area is left where it is", {
  out <- function(pos, just, margin) {
    pp_base() |>
      theme(
        legend.position = pos,
        legend.justification = just,
        plot.margin = margin
      )
  }
  pp_expect_unfitted(out(c(1, 0.5), c(0, 0.5), c(2, 21, 2, 2)))
  pp_expect_unfitted(
    out(c(0.5, 1), c(0.5, 0), c(14, 2, 2, 2)) |>
      theme(legend.direction = "horizontal")
  )
  pp_expect_unfitted(out(c(1, 1), c(0, 0), c(20, 30, 2, 2)))
  pp_expect_unfitted(
    hconcat(pp_base(), out(c(1, 0.5), c(0, 0.5), c(2, 21, 2, 2))) |>
      S7::set_props(width = 7, height = 3)
  )
  # (a position off the panel area keeps the legend as it is, even one
  # taller than the panels)
  pp_expect_unfitted(
    pp_twenty() |>
      theme(
        legend.position = c(1.02, 0.5),
        legend.justification = c(0, 0.5),
        plot.margin = c(2, 28, 2, 2)
      ) |>
      S7::set_props(width = 4, height = 2)
  )
})

test_that("a cell that frees its panel's left side fits its inside legend to its panels", {
  d <- data.frame(
    x = 1:12,
    y = paste("a really very long y category label", 1:12 %% 3),
    k = factor(sprintf("v%02d", 1:12))
  )
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = k) |>
    labs(color = "grp") |>
    theme(
      legend.position = "inside",
      legend.text = element_text(size = 6),
      legend.title = element_text(size = 6)
    )
  q <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  comp <- vconcat(q, free(p, type = "panel", side = "l")) |>
    S7::set_props(width = 6, height = 4)
  s <- layout_scene(comp)
  labs <- c("grp", levels(d$k))
  expect_identical(scene_warnings(s), character())
  pp_expect_inside(pp_legend_ink(s, labs), drawn_cell(drawn_panels(s), 2))
  # the room it is fitted to is the panels', without the cell's own y axis
  # beside them
  areas <- list()
  local({
    real <- .plan_fit_inside
    local_mocked_bindings(
      .plan_fit_inside = function(plan, area) {
        areas[[length(areas) + 1L]] <<- area
        real(plan, area)
      }
    )
    suppressWarnings(vellum::as_vellum_scene(comp))
  })
  cell <- drawn_cell(drawn_panels(s), 2)
  expect_near(
    areas[[length(areas)]][["w"]],
    px_mm(cell[["r"]] - cell[["l"]]),
    0.5
  )
})

test_that("an inside legend fits a spanning design area and a collapsed facet cell", {
  q <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  inner <- pp_twenty_small() |> theme(legend.position = "inside")
  labs <- c("grp", letters[1:20])
  s <- layout_scene(
    wrap_plots(list(A = inner, B = q, C = q), design = "AB\nAC") |>
      S7::set_props(width = 6, height = 3)
  )
  expect_identical(scene_warnings(s), character())
  pp_expect_inside(pp_legend_ink(s, labs), drawn_cell(drawn_panels(s), 1))
  # a faceted cell of two panel rows beside a plot of one collapses its rows
  # into one panel area
  f2 <- inner |> facet_wrap(~ x > 10, ncol = 1)
  comp <- hconcat(q, f2) |> S7::set_props(width = 6, height = 3)
  expect_identical(
    .comp_cell_collapse(comp, .comp_cell_modes(comp))[[2]],
    c(col = FALSE, row = TRUE)
  )
  s <- layout_scene(comp)
  expect_identical(scene_warnings(s), character())
  pp_expect_inside(pp_legend_ink(s, labs), drawn_cell(drawn_panels(s), 2))
})

test_that("an inside legend shrinks its keys only when wrapping alone does not fit", {
  plan <- .plan_plot(
    pp_twenty() |> theme(legend.position = "inside"),
    ctx = NULL
  )
  guides <- plan$lay$legend_groups$inside
  rt <- plan$rt
  m <- .legend_metrics(rt)
  wrapped <- function(m, h) .legend_pack(guides, rt, "vertical", h, m = m)
  # (the room a legend fits is its box's less the outer legend margins)
  inner_w <- function(pack) pack$width - m$margin[2] - m$margin[4]
  h <- 40
  big <- wrapped(m, h)
  small_m <- m
  small_m$key <- small_m$key_w <- small_m$key_h <- min(m$key, m$text_h)
  small <- wrapped(small_m, h)
  # (the 4 mm default key is taller than a label line, so shrinking it
  # narrows the legend)
  expect_lt(small$width, big$width)
  roomy <- .legend_inside_fit(guides, rt, c(w = inner_w(big) + 0.1, h = h))
  expect_identical(roomy$box$pack$m$key, m$key)
  tight <- .legend_inside_fit(guides, rt, c(w = inner_w(small) + 0.1, h = h))
  expect_identical(tight$box$pack$m$key, min(m$key, m$text_h))
  expect_lte(tight$box[[1]], small$width + 0.1)
  none <- .legend_inside_fit(guides, rt, c(w = inner_w(small) / 2, h = h))
  expect_null(none$box)
  expect_identical(none$dirs, "col")
})

test_that("an inside legend's outer margin and end key-row gaps may hang over the panels", {
  plan <- .plan_plot(
    pp_twenty() |> theme(legend.position = "inside"),
    ctx = NULL
  )
  guides <- plan$lay$legend_groups$inside
  rt <- plan$rt
  m <- .legend_metrics(rt)
  box <- .legend_inside_box(guides, rt)
  i <- .legend_inside_inset(box)
  # (titled: the half gap hangs below its last key row only)
  expect_identical(i[["t"]], m$margin[1])
  expect_identical(i[["b"]], m$margin[3] + m$row_gap / 2)
  inner <- c(
    w = box[[1]] - i[["l"]] - i[["r"]],
    h = box[[2]] - i[["b"]] - i[["t"]]
  )
  kept <- .legend_inside_fit(guides, rt, inner + 0.001)
  expect_identical(kept$box[1:2], box[1:2])
  # (a little less room than that wraps it)
  wrapped <- .legend_inside_fit(guides, rt, inner - c(0, 1))
  expect_false(identical(wrapped$box[1:2], box[1:2]))
})

test_that("an inside legend that fits only by its empty edges is placed with its ink inside", {
  labs <- c("grp", letters[1:20])
  drawn <- 0L
  for (h in c(1.46, 1.54, 1.62, 1.8, 2)) {
    for (y in c(0, 1)) {
      p <- pp_twenty() |>
        theme(
          legend.position = "inside",
          legend.direction = "horizontal",
          legend.position.inside = c(0.5, y)
        ) |>
        S7::set_props(width = 3, height = h)
      s <- layout_scene(p)
      # (on the shortest pages it may not fit at all, and goes)
      if (length(intersect(drawn_text(s)$label, labs))) {
        drawn <- drawn + 1L
        pp_expect_inside(pp_legend_ink(s, labs), pp_area(s))
      } else {
        expect_match(scene_warnings(s), "left out the legend", all = FALSE)
      }
    }
  }
  expect_gt(drawn, 0L)
})

test_that("an inside legend whose drawn part sits past the panel edge is left where it is", {
  d <- transform(pp_mt, n = factor(cyl, labels = c("four", "six", "eight")))
  pp_expect_unfitted(
    vplot(d) |>
      mark_point(x = wt, y = mpg, color = n) |>
      theme(
        legend.position = c(1, 0.5),
        legend.justification = c(0.1, 0.5),
        plot.margin = c(2, 21, 2, 2)
      )
  )
})

test_that("a cell's inside legend left out is reported once when a date cell beside it is refitted", {
  year <- data.frame(
    d = as.Date("2000-01-01") + seq(0, 360, by = 3),
    v = cos(seq(0, 360, by = 3) / 40)
  )
  dated <- vplot(year) |> mark_line(x = d, y = v)
  long <- sprintf("a rather long level name %02d", 1:20)
  big <- pp_twenty(long) |> theme(legend.position = "inside")
  comp <- hconcat(dated, big, width = 6, height = 2)
  for (stands in c(TRUE, FALSE)) {
    local({
      # (the date cell told its drawn panel is far longer than its fit's,
      # so it is built again and the composition solved a second time)
      local_mocked_bindings(
        .comp_fit_drawn = function(build, drawn) {
          if (identical(build$spec, dated)) c(40, 0)
        },
        .comp_fit_holds = function(build, drawn) stands
      )
      got <- layout_warnings(suppressMessages(vellum::as_vellum_scene(comp)))
      expect_length(grep("left out the cell legends", got$warnings), 1L)
      expect_length(intersect(drawn_text(got$value)$label, long), 0L)
    })
  }
})

# --- a per-panel inside legend fits its own panel -----------------------------

# `pp_twenty()` faceted into four panels with its legend repeated inside
# each panel (`guide_legend(position = "panel")` with an inside position),
# with small legend text so that it fits a small panel wrapped.
pp_panel_inside <- function(labels = letters[1:20], size = 6) {
  pp_twenty(labels) |>
    facet_wrap(~ (x - 1) %% 4) |>
    guides(color = guide_legend(position = "panel")) |>
    theme(
      legend.position = "inside",
      legend.text = element_text(size = size),
      legend.title = element_text(size = size)
    )
}

# For each drawn panel of scene `s`, its box (px), how many of the legend
# texts `labels` have their centre in it, and those texts' ink box.
pp_panel_legend_inks <- function(s, labels) {
  tx <- drawn_text(s)
  tx <- tx[tx$label %in% labels, , drop = FALSE]
  pn <- drawn_panels(s)
  cx <- (tx$ink_x0 + tx$ink_x1) / 2
  cy <- (tx$ink_y0 + tx$ink_y1) / 2
  lapply(seq_len(nrow(pn)), function(j) {
    hit <- cx >= pn$x0[j] & cx <= pn$x1[j] & cy >= pn$y0[j] & cy <= pn$y1[j]
    list(
      panel = c(l = pn$x0[j], r = pn$x1[j], t = pn$y0[j], b = pn$y1[j]),
      n = sum(hit),
      ink = if (any(hit)) {
        c(
          l = min(tx$ink_x0[hit]),
          r = max(tx$ink_x1[hit]),
          t = min(tx$ink_y0[hit]),
          b = max(tx$ink_y1[hit])
        )
      }
    )
  })
}

test_that("a per-panel inside legend wraps to fit its own panel", {
  labs <- c("grp", letters[1:20])
  p <- pp_panel_inside()
  s <- layout_scene(S7::set_props(p, width = 5, height = 4))
  expect_identical(scene_warnings(s), character())
  inks <- pp_panel_legend_inks(s, labs)
  expect_length(inks, 4L)
  # every label of every panel's legend is drawn, inside that panel
  expect_identical(sum(vapply(inks, `[[`, 0L, "n")), 4L * length(labs))
  for (k in inks) {
    expect_identical(k$n, length(labs))
    pp_expect_inside(k$ink, k$panel)
  }
  expect_length(off_page(s, 5, 4), 0L)
})

test_that("a composition cell's per-panel inside legends fit their panels", {
  labs <- c("grp", letters[1:20])
  tall <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    labs(y = "a tall\nneighbour\ntitle")
  s <- layout_scene(
    S7::set_props(hconcat(tall, pp_panel_inside()), width = 7, height = 4)
  )
  expect_identical(scene_warnings(s), character())
  inks <- pp_panel_legend_inks(s, labs)
  inks <- Filter(function(k) k$n > 0L, inks)
  expect_length(inks, 4L)
  for (k in inks) {
    expect_identical(k$n, length(labs))
    pp_expect_inside(k$ink, k$panel)
  }
  expect_length(off_page(s, 7, 4), 0L)
})

test_that("per-panel inside legends too large for their panels are left out with one warning", {
  long <- sprintf("a rather long level name %02d", 1:20)
  p <- pp_panel_inside(long, size = 11)
  s <- layout_scene(S7::set_props(p, width = 3, height = 2.5))
  w <- scene_warnings(s)
  expect_length(grep("left\\s+out\\s+the\\s+legend", w), 1L)
  expect_length(intersect(drawn_text(s)$label, c("grp", long)), 0L)
  expect_length(off_page(s, 3, 2.5), 0L)
})

test_that("inside legends are left out with a warning naming them when the panels have no room", {
  grid <- cars_by_cyl() |> facet_grid(vs ~ am)
  cases <- list(
    per_panel = grid |>
      guides(color = guide_legend(position = "panel")) |>
      theme(legend.position = "inside"),
    faceted = grid |> theme(legend.position = "inside"),
    single = cars_by_cyl() |> theme(legend.position = "inside")
  )
  for (nm in names(cases)) {
    for (wh in list(c(0.6, 0.6), c(0.4, 0.4))) {
      s <- layout_scene(S7::set_props(
        cases[[nm]],
        width = wh[1],
        height = wh[2]
      ))
      info <- paste(nm, wh[1], "in")
      # (the legend's title and the key labels no tick or strip shares)
      legend <- c("cyl_f", "6", "8")
      expect_length(intersect(drawn_text(s)$label, legend), 0L)
      expect_length(intersect(off_page(s, wh[1], wh[2]), legend), 0L)
      w <- scene_warnings(s)
      expect_true(any(grepl("left\\s+out.*\\blegend\\b", w)), info = info)
    }
  }
})

test_that("strip labels that do not fit a tiny page are left out with a warning naming them", {
  cases <- list(
    grid = cars_by_cyl() |> facet_grid(vs ~ am, labeller = label_both),
    wrap = cars_by_cyl() |> facet_wrap(~cyl, labeller = label_both)
  )
  strips <- list(
    grid = c("vs: 0", "vs: 1", "am: 0", "am: 1"),
    wrap = c("cyl: 4", "cyl: 6", "cyl: 8")
  )
  sizes <- c(0.3, 0.4, 0.5, 0.6, 0.8)
  for (nm in names(cases)) {
    for (w in sizes) {
      for (h in sizes) {
        s <- layout_scene(S7::set_props(cases[[nm]], width = w, height = h))
        info <- paste(nm, w, "x", h, "in")
        expect_identical(off_page(s, w, h), character(), info = info)
        gone <- setdiff(strips[[nm]], drawn_text(s)$label)
        told <- any(grepl(
          "left\\s+out.*\\bstrip\\s+labels\\b",
          scene_warnings(s)
        ))
        expect_identical(told, length(gone) > 0L, info = info)
      }
    }
    # (on a page with room, every strip label is drawn and none is named)
    s <- layout_scene(S7::set_props(cases[[nm]], width = 4, height = 3))
    expect_setequal(intersect(drawn_text(s)$label, strips[[nm]]), strips[[nm]])
    expect_false(any(grepl("strip", scene_warnings(s))))
  }
})

test_that("a per-panel inside legend justified past its panel's edge moves back inside it", {
  p <- cars_by_cyl() |>
    guides(color = guide_legend(position = "panel")) |>
    facet_wrap(~am) |>
    theme(legend.position = c(0.95, 0.95), legend.justification = c(0, 0))
  s <- layout_scene(S7::set_props(p, width = 6, height = 4))
  labs <- c("cyl_f", "4", "6", "8")
  tx <- drawn_text(s)
  pn <- drawn_panels(s)
  for (j in seq_len(nrow(pn))) {
    # (the legend texts whose centre lies in this panel, the x tick labels
    # below it left out)
    cx <- (tx$ink_x0 + tx$ink_x1) / 2
    cy <- (tx$ink_y0 + tx$ink_y1) / 2
    hit <- tx$label %in%
      labs &
      cx >= pn$x0[j] &
      cx <= pn$x1[j] &
      cy >= pn$y0[j] &
      cy <= pn$y1[j]
    expect_identical(sort(tx$label[hit]), sort(labs))
  }
  expect_length(off_page(s, 6, 4), 0L)
})

# --- an inside legend's row of guides wraps into rows -------------------------

# Points coloured by four levels and shaped by three, their two legends set
# side by side inside the panels (`legend.box = "horizontal"`). The plots
# below give them a panel area about 31 mm wide (with macOS fonts): about
# three quarters of the guides side by side, half again one guide's width,
# so whatever the fonts measure the row must wrap and each guide fits.
pp_two_guides_row <- function() {
  d <- data.frame(
    x = 1:12,
    y = 1:12,
    k = factor(sprintf("colour %02d", rep(1:4, 3))),
    s = factor(sprintf("shape %02d", rep(1:3, 4)))
  )
  vplot(d) |>
    mark_point(x = x, y = y, color = k, shape = s) |>
    theme(legend.position = "inside", legend.box = "horizontal")
}
pp_two_guides_labels <- c(
  "k",
  "s",
  sprintf("colour %02d", 1:4),
  sprintf("shape %02d", 1:3)
)

test_that("an inside legend's guides side by side wrap into rows inside a narrow plot", {
  labs <- pp_two_guides_labels
  p <- pp_two_guides_row()
  s <- layout_scene(S7::set_props(p, width = 2, height = 3))
  expect_identical(scene_warnings(s), character())
  expect_setequal(intersect(drawn_text(s)$label, labs), labs)
  pp_expect_inside(pp_legend_ink(s, labs), pp_area(s))
  # (the two guides sit one above the other: each guide's labels span less
  # than the panel width, and the colour guide sits wholly above the shape
  # guide)
  colour <- pp_legend_ink(s, c("k", sprintf("colour %02d", 1:4)))
  shape <- pp_legend_ink(s, c("s", sprintf("shape %02d", 1:3)))
  expect_lte(colour[["b"]], shape[["t"]])
  expect_length(off_page(s, 2, 3), 0L)
})

test_that("an inside legend's guides side by side wrap in a composition cell and a faceted plot", {
  labs <- pp_two_guides_labels
  tall <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    labs(y = "a tall\nneighbour\ntitle")
  s <- layout_scene(
    S7::set_props(hconcat(tall, pp_two_guides_row()), width = 4.1, height = 3)
  )
  expect_identical(scene_warnings(s), character())
  expect_setequal(intersect(drawn_text(s)$label, labs), labs)
  pp_expect_inside(pp_legend_ink(s, labs), drawn_cell(drawn_panels(s), 2))
  expect_length(off_page(s, 4.1, 3), 0L)
  f <- pp_two_guides_row() |> facet_wrap(~ x > 6)
  s <- layout_scene(S7::set_props(f, width = 2, height = 3))
  expect_identical(scene_warnings(s), character())
  expect_setequal(intersect(drawn_text(s)$label, labs), labs)
  pp_expect_inside(pp_legend_ink(s, labs), pp_area(s))
  expect_length(off_page(s, 2, 3), 0L)
})
