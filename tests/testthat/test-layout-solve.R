# The one layout solve (R-20, R/layout-solve.R): its order, the drop table it
# reads, and the items it absorbed.

ls_warning <- function(expr) {
  msg <- NULL
  withCallingHandlers(
    expr,
    warning = function(w) {
      msg <<- c(msg, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  msg
}

ls_plan <- function(p, page = NULL, scope = .scope_root(), box = NULL) {
  ctx <- .compile_ctx()
  old <- .ctx_bind(ctx)
  on.exit(.ctx_bind(old))
  b <- .plan_build(p, scope = scope, ctx = ctx)
  .plan_solve(b, page = page, box = box)
}

ls_titled <- function(width = 4, height = 1.6) {
  vplot(mtcars, width = width, height = height) |>
    mark_point(x = wt, y = mpg) |>
    labs(
      title = "Title",
      subtitle = "Subtitle",
      caption = "Caption",
      x = "Weight"
    )
}

test_that("the drop table lists each track once, rows before columns", {
  # (a give-back kind is part of the kind before it, VP-280)
  back <- vapply(.DROP_TABLE, function(d) isTRUE(d$give_back), NA)
  expect_identical(
    names(.DROP_TABLE)[back],
    c("x_sec_labels", "y_sec_labels", "y_sec_title")
  )
  tbl <- .DROP_TABLE[!back]
  tracks <- unlist(lapply(tbl, `[[`, "tracks"))
  expect_false(anyDuplicated(tracks) > 0L)
  expect_true(all(
    unlist(lapply(.DROP_TABLE[back], `[[`, "tracks")) %in% tracks
  ))
  dirs <- vapply(tbl, `[[`, "", "dir")
  expect_identical(
    names(tbl)[dirs == "row"],
    c(
      "caption",
      "subtitle",
      "title",
      "x_sec",
      "x_title",
      "x_labels",
      "legend_rows"
    )
  )
  expect_identical(
    names(tbl)[dirs == "col"],
    c("y_sec", "y_title", "y_labels", "legend_cols")
  )
  # the track model's drop priority is the table's order
  expect_identical(
    .track_drop(c("caption", "title", "axis-x-labels")),
    c(1L, 3L, 6L)
  )
  expect_identical(.track_drop("legend-right"), 11L)
  expect_true(is.na(.track_drop("strip-wrap")))
})

test_that("a plot drops in the order the drop table gives (VP-260)", {
  plan <- suppressWarnings(ls_plan(ls_titled(height = 1.2)))
  expect_identical(plan$dropped[1:3], c("caption", "subtitle", "title"))
  # the order is the one table's: reorder it and the drops follow
  swapped <- .DROP_TABLE[c(
    "title",
    "subtitle",
    "caption",
    setdiff(names(.DROP_TABLE), c("caption", "subtitle", "title"))
  )]
  local_mocked_bindings(.DROP_TABLE = swapped)
  plan <- suppressWarnings(ls_plan(ls_titled(height = 1.2)))
  expect_identical(plan$dropped[1:3], c("title", "subtitle", "caption"))
})

test_that("the solve keeps long x labels on one line before it drops (wrap, then drop)", {
  kw <- paste0("Pneu mono ultra ", letters[1:8], " volcano sis")
  dd <- data.frame(k = factor(kw, levels = kw), v = seq_along(kw))
  p <- vplot(dd, width = 4, height = 3) |> mark_bar(x = k, y = v)
  # wraps on a roomy page
  expect_true(.any_wrap(ls_plan(p)$lay$xwrap_mm))
  # on a short page it first stops wrapping, and drops only what is still
  # needed: here nothing
  q <- p |>
    labs(title = "A title", subtitle = "A subtitle", caption = "A caption") |>
    theme(plot.title = element_text(size = 30))
  q@height <- 2.4
  plan <- ls_plan(q)
  expect_false(.any_wrap(plan$lay$xwrap_mm))
  expect_false(plan$wrap_x)
  expect_length(plan$dropped, 0L)
  q@height <- 3
  expect_true(ls_plan(q)$wrap_x)
})

test_that("the overrun solve tries unwrapping, then the steps, in order", {
  calls <- character()
  lay0 <- list(n = 0L)
  steps <- function(st) {
    lapply(c("a", "b", "c"), function(k) {
      list(
        kind = k,
        dir = "row",
        label = k,
        select = function(tk) tk$id == k,
        apply = function(st) {
          calls <<- c(calls, paste0("apply-", k))
          st$gone <- c(st$gone, k)
          st
        }
      )
    })
  }
  tk_of <- function(gone) {
    ids <- c("a", "b", "c", "panel-row")
    mm <- c(10, 10, 10, NA)
    mm[ids %in% gone] <- 0
    data.frame(
      id = ids,
      dir = "row",
      index = 1:4,
      mm = mm,
      null = c(0, 0, 0, 1)
    )
  }
  res <- .solve_overrun(
    lay0,
    list(wrapped = TRUE, gone = character()),
    layout = function(st) {
      calls <<- c(calls, "layout")
      list(gone = st$gone, wrapped = st$wrapped)
    },
    tracks = function(lay) {
      tk <- tk_of(lay$gone)
      # wrapped labels take 6 mm more
      if (isTRUE(lay$wrapped)) {
        tk$mm[1] <- 16
      }
      rbind(
        tk,
        data.frame(id = "panel-col", dir = "col", index = 1, mm = NA, null = 1)
      )
    },
    room = c(w = 100, h = 28),
    unwrap = function(st, lay) {
      if (isTRUE(st$wrapped)) {
        calls <<- c(calls, "unwrap")
        st$wrapped <- FALSE
        st
      }
    },
    steps = steps
  )
  # 28 mm less 30 of fixed rows (36 wrapped): unwrap, then the arithmetic
  # takes "a" (panel 8 mm) in one go, and the layout is placed once more
  expect_identical(calls[1], "unwrap")
  expect_identical(calls, c("unwrap", "layout", "apply-a", "layout"))
  expect_identical(res$dropped, "a")
  expect_false(res$still)
  # (and 13 mm of room needs two steps at once)
  calls <- character()
  res <- .solve_overrun(
    list(gone = character()),
    list(wrapped = FALSE, gone = character()),
    layout = function(st) list(gone = st$gone),
    tracks = function(lay) {
      rbind(
        tk_of(lay$gone),
        data.frame(id = "panel-col", dir = "col", index = 1, mm = NA, null = 1)
      )
    },
    room = c(w = 100, h = 13),
    unwrap = function(st, lay) NULL,
    steps = steps
  )
  expect_identical(res$dropped, c("a", "b", "c"))
  expect_identical(calls, c("apply-a", "apply-b", "apply-c"))
})

test_that("drops are decided over the measured tracks: one layout more (VP-270)", {
  n <- 0L
  real <- .build_layout
  local_mocked_bindings(.build_layout = function(...) {
    n <<- n + 1L
    real(...)
  })
  # three rows go at once: the plot is laid out twice, not four times
  plan <- suppressWarnings(ls_plan(ls_titled(height = 1.2)))
  expect_gte(length(plan$dropped), 3L)
  expect_identical(n, 2L)
})

test_that("text is measured once per compile (VP-270)", {
  el <- .resolve_theme(.theme_default())[["plot.title"]]
  ctx <- .compile_ctx()
  old <- .ctx_bind(ctx)
  on.exit(.ctx_bind(old))
  a <- .track_h(el, "A title", 2)
  n <- length(ls(.ctx_memo(), all.names = TRUE))
  b <- .track_h(el, "A title", 2)
  expect_identical(length(ls(.ctx_memo(), all.names = TRUE)), n)
  expect_identical(vellum::vl_convert(a, "mm"), vellum::vl_convert(b, "mm"))
  # the same as measuring outside a compile
  .ctx_bind(NULL)
  expect_equal(
    vellum::vl_convert(.track_h(el, "A title", 2), "mm"),
    vellum::vl_convert(a, "mm")
  )
})

test_that("a short plot drops its bottom legend last (VP-239)", {
  p <- vplot(mtcars, width = 4, height = 1) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    theme(legend.position = "bottom")
  w <- ls_warning(plan <- ls_plan(p))
  expect_identical(utils::tail(plan$dropped, 1), "legend_rows")
  expect_true(all(c("x_title", "x_labels") %in% plan$dropped))
  expect_match(w, "x tick labels, and legend")
  expect_length(plan$lay$legend_groups$bottom, 0L)
})

test_that("a narrow plot drops its y rows, then its legend (VP-239)", {
  p <- vplot(mtcars, width = 1.2, height = 3) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    labs(y = "Miles per gallon")
  w <- ls_warning(plan <- ls_plan(p))
  expect_identical(plan$dropped[1], "y_title")
  expect_match(w, "^Not enough width for the panels")
  expect_match(w, "Make the plot \\(or its composition cell\\) wider")
  ext <- .panel_extent(plan$tracks, c(w = 1.2 * 25.4 - 11, h = 3 * 25.4 - 11))
  expect_gte(ext[["w"]], .PANEL_MIN_MM)
  # under coord_flip() they are the vertical axis's
  expect_match(
    ls_warning(ls_plan(p |> coord_flip())),
    "vertical axis title"
  )
})

test_that("the overrun warning names the box the plot is drawn into (VP-267)", {
  q <- vplot(mtcars) |>
    mark_point(x = hp, y = qsec) |>
    labs(title = "Inset title", x = "Horsepower")
  pt <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  w <- ls_warning(vellum::as_vellum_scene(
    inset(pt, q, left = .6, bottom = .6, right = .95, top = .8)
  ))
  expect_length(w, 1L)
  expect_match(w, "left out the inset title")
  expect_match(w, "Make the inset (taller|larger) to keep them")
  expect_no_match(w, "composition cell")
  m <- pt |> annotate("grob", x = 2, y = 30, grob = q, width = 50, height = 35)
  w <- ls_warning(vellum::as_vellum_scene(m))
  expect_match(w, "left out the mark plot title")
  expect_match(w, "plot drawn as a mark taller")
  expect_identical(.overrun_box(.scope_inset(1, 1)), "inset")
  expect_identical(.overrun_box(.scope_mark(.scope_root(), 1)), "mark")
  expect_identical(.overrun_box(.scope_cell(NULL, 2)), "cell")
  expect_identical(.overrun_box(.scope_root()), "plot")
  # a lone plot keeps its wording
  w <- ls_warning(vellum::as_vellum_scene(ls_titled(height = 1.4)))
  expect_match(
    w,
    "Make the plot \\(or its composition cell\\) taller to keep them"
  )
  # several boxes: one warning, each told
  expect_match(
    ls_warning(.warn_overrun_drops(
      "title",
      where = c("plot:row", "inset:row", "inset:col")
    )),
    "plot \\(or its composition cell\\) taller, or the inset larger, to keep"
  )
})

test_that("a fixed-aspect inset whose frame overruns its box one way shrinks the other (VP-269)", {
  # frame 25 x 30 mm, a panel 311 x 9.24 null: the box is too short for the
  # frame, so the panel gets nothing and the box shrinks to the frame's width
  cf <- c(25, 30, 311, 9.24)
  expect_equal(.fit_box(cf, 60, 20), c(w = 25, h = 20))
  expect_equal(.fit_box(cf, 20, 60), c(w = 20, h = 30))
  expect_null(.fit_box(cf, 20, 20))
  # a box that holds the frame fits the panel as before
  expect_equal(
    .fit_box(cf, 60, 60),
    c(w = 25 + 35 / 311 * 311, h = 30 + 35 / 311 * 9.24)
  )
  pt <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  wide <- vplot(data.frame(x = c(0, 300), y = c(0, 1))) |>
    mark_point(x = x, y = y) |>
    coord_fixed() |>
    labs(title = "A title")
  s <- suppressWarnings(vellum::as_vellum_scene(
    inset(pt, wide, left = .8, bottom = .8, right = .98, top = .98)
  ))
  m <- vellum::scene_model(s)$panels
  bg <- m[m$name == "cell-1-inset-1-plot-background", ]
  panel <- m[m$name == "cell-1-panel-1-1", ]
  # the inset's box is narrower than the 18% of the panel it was given
  expect_lt(bg$x1 - bg$x0, 0.18 * (panel$x1 - panel$x0))
})

# --- compositions and the remaining items (R-20 b) ---------------------------

ls_long <- function(b) {
  paste("an extremely long tick label that has to wrap at", b)
}

ls_sec <- function(x = "wt", y = "mpg") {
  vplot(mtcars) |>
    mark_point(x = .data[[x]], y = .data[[y]]) |>
    scale_x_continuous(
      labels = ls_long,
      sec.axis = sec_axis(~ . * 2, name = "twice", labels = ls_long)
    )
}

test_that("an aligned composition drops in the drop table's order, figure bands first", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    labs(title = "Cell title", caption = "Cell caption")
  comp <- vconcat(p, p, height = 2.2, width = 4) |>
    compose_annotation(title = "Fig title", caption = "Fig caption")
  w <- ls_warning(vellum::as_vellum_scene(comp))
  expect_length(w, 1L)
  expect_match(w, "left out the figure caption, cell captions")
  # the order is the table's: reorder it and the drops follow
  swapped <- .DROP_TABLE[c(
    "title",
    "subtitle",
    "caption",
    setdiff(names(.DROP_TABLE), c("caption", "subtitle", "title"))
  )]
  local_mocked_bindings(.DROP_TABLE = swapped)
  expect_match(
    ls_warning(vellum::as_vellum_scene(comp)),
    "left out the figure title, cell titles"
  )
})

test_that("an independent composition drops its figure bands first (VP-240)", {
  pt <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    labs(title = "Cell title", caption = "Cell caption")
  pi <- vplot(mtcars) |>
    mark_point(x = hp, y = qsec) |>
    theme(aspect.ratio = 1)
  comp <- concat(
    pt,
    pi,
    design = list(area(1, 1), area(1, 2)),
    height = 1.6,
    width = 6
  ) |>
    compose_annotation(title = "Fig title", caption = "Fig caption")
  w <- ls_warning(vellum::as_vellum_scene(comp))
  expect_length(w, 1L)
  # (the figure's bands first; whether the cells give up rows too depends
  # on the fonts)
  expect_match(
    w,
    "^Not enough height for the panels: left out the figure caption(,| and) figure title"
  )
})

test_that("thinned x labels keep inside the room beside their panel (VP-237)", {
  kw <- paste0("Pneu mono ultra ", letters[1:8], " volcano sis")
  dd <- data.frame(
    k = factor(kw, levels = kw),
    v = seq_along(kw),
    g = rep(c("a", "b"), 4)
  )
  p <- vplot(dd, width = 6, height = 1.8) |>
    mark_bar(x = k, y = v) |>
    facet_wrap(~g)
  plan <- suppressWarnings(ls_plan(p))
  sc <- plan$built$scales$x
  el <- plan$rt[["axis.text.x"]]
  # beside the plot's edge the end-tick spacer holds the end labels; with no
  # room beside the panel they are left out
  expect_identical(
    .axis_keep(sc, el, 0, 60, "x", 60),
    c(TRUE, rep(FALSE, 6), TRUE)
  )
  keep <- .axis_keep(sc, el, 0, 60, "x", 60, room = c(0, 0))
  expect_false(keep[1])
  expect_false(keep[8])
  expect_true(any(keep))
  # two facet panels side by side: half the panel spacing between them, so
  # the shared scale's end labels go
  expect_false(plan$lay$x_keep[1])
  expect_false(plan$lay$x_keep[8])
})

test_that("secondary axis labels thin like the primary ones (VP-249)", {
  # 21 secondary labels on a panel far narrower than they need
  p <- vplot(mtcars, width = 1.4, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(
      sec.axis = sec_axis(~ . * 1000, breaks = seq(1000, 6000, by = 250))
    )
  plan <- suppressWarnings(ls_plan(p))
  expect_false("x_sec" %in% plan$dropped)
  expect_false(is.null(plan$lay$x2_keep))
  expect_true(any(plan$lay$x2_keep))
  expect_false(all(plan$lay$x2_keep))
})

test_that("long labels kept on one line thin in nested aligned cells (VP-258)", {
  nested <- function(w, h) {
    hconcat(
      vconcat(ls_sec("wt", "mpg"), ls_sec("hp", "qsec")),
      vconcat(ls_sec("disp", "drat"), ls_sec("qsec", "hp")),
      width = w,
      height = h
    )
  }
  plans <- NULL
  real <- .comp_tick_keep
  local_mocked_bindings(.comp_tick_keep = function(...) {
    plans <<- real(...)
    plans
  })
  # on a roomy page every label is drawn, wrapped
  suppressWarnings(vellum::as_vellum_scene(nested(30, 30)))
  expect_true(all(vapply(plans, function(pl) is.null(pl$lay$x_keep), NA)))
  # on a 10 x 3 in page they no longer wrap: every cell's primary and
  # secondary labels thin (by the overlap rule, inside the cell), the nested
  # left cells too, rather than overprint
  suppressWarnings(vellum::as_vellum_scene(nested(10, 3)))
  for (pl in plans) {
    expect_false(.any_wrap(pl$lay$xwrap_mm))
    expect_true(any(pl$lay$x_keep) && !all(pl$lay$x_keep))
    expect_true(any(pl$lay$x2_keep) && !all(pl$lay$x2_keep))
  }
  # on a 7 x 3 in page no label fits beside its cell: the label rows are
  # given back, and the warning says so, rather than keep empty rows
  w <- ls_warning(vellum::as_vellum_scene(nested(7, 3)))
  # (the secondary axes keep their titles, VP-280)
  expect_match(w, "cell secondary x tick labels and cell x\\s+tick labels")
  for (pl in plans) {
    expect_true(.is_blank(pl$rt[["axis.text.x"]]))
  }
})

test_that("an axis whose labels all thin away gives its label row back", {
  kw <- paste0("Pneu mono ultra ", letters[1:8], " volcano sis")
  dd <- data.frame(
    k = factor(kw, levels = kw),
    v = seq_along(kw),
    g = rep(c("a", "b"), 4)
  )
  p <- vplot(dd, width = 5, height = 1.8) |>
    mark_bar(x = k, y = v) |>
    facet_wrap(~g)
  w <- ls_warning(plan <- ls_plan(p))
  expect_identical(plan$dropped, "x_labels")
  expect_match(w, "left out the x tick labels")
  expect_false("axis-x-labels" %in% plan$tracks$id[plan$tracks$mm > 0])
  # a secondary axis on panels too short for it goes, title and all (a
  # drop for room; one whose labels only thin away keeps its title, VP-280,
  # test-layout-followups.R)
  q <- ls_sec() |> facet_wrap(~cyl)
  q@width <- 7
  q@height <- 2.2
  plan <- suppressWarnings(ls_plan(q))
  expect_true("x_sec" %in% plan$dropped)
  # the kinds the thinning left out altogether, read off the keep masks
  tk <- data.frame(
    id = c("axis-x-labels", "axis-y-labels", "axis-x2-labels"),
    mm = c(5, 5, 0)
  )
  lay <- list(x_keep = c(FALSE, FALSE), y_keep = c(TRUE, FALSE))
  expect_identical(
    .keeps_emptied(lay, tk),
    c(
      x_labels = "empty",
      y_labels = "shown",
      x_sec_labels = "none",
      y_sec_labels = "none"
    )
  )
  lay <- list(x_keep_panels = list(c(FALSE, FALSE), c(FALSE, TRUE)))
  expect_identical(.keeps_emptied(lay, tk)[["x_labels"]], "shown")
})

test_that("the collected legend wraps into columns when it overruns (VP-265)", {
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
  m <- transform(mtcars, fcyl = factor(cyl))
  q <- vplot(m) |> mark_point(x = hp, y = qsec, color = fcyl)
  comp <- concat(
    fp,
    q,
    design = list(area(1, 1), area(1, 2)),
    guides = "collect",
    widths = c(1, 2),
    width = 5
  )
  s <- suppressMessages(suppressWarnings(vellum::as_vellum_scene(comp)))
  pan <- vellum::scene_model(s)$panels
  lg <- pan[pan$name == "legend", ]
  # the legend keeps inside its box (it ran off the bottom before)
  expect_lte(lg$y1, lg$py1)
  expect_gte(lg$y0, lg$py0)
})

test_that("a cell with a marginal wraps its x labels as a lone plot does (VP-266)", {
  kw <- paste0("Pneu mono ultra ", letters[1:6], " volcano sis")
  dd <- data.frame(x = seq_along(kw), y = seq_along(kw))
  lab <- function(b) paste("a long tick label number", b)
  m <- vplot(dd) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(labels = lab) |>
    add_marginal()
  wrapped <- NULL
  real <- .comp_wrap_x
  local_mocked_bindings(.comp_wrap_x = function(...) {
    out <- real(...)
    wrapped <<- vapply(out, function(pl) .any_wrap(pl$lay$xwrap_mm), NA)
    out
  })
  lone <- ls_plan(m)
  suppressWarnings(vellum::as_vellum_scene(hconcat(m, m)))
  expect_identical(wrapped, rep(.any_wrap(lone$lay$xwrap_mm), 2L))
})

test_that("an incomplete facet_wrap column draws its x axis under its last panel (VP-268)", {
  m3 <- transform(mtcars, g3 = factor(cyl))
  w3 <- vplot(m3) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~g3, ncol = 2)
  at <- list()
  real <- .draw_x_axis
  local_mocked_bindings(.draw_x_axis = function(..., at = NULL) {
    at[[length(at) + 1L]] <<- at
    real(..., at = at)
  })
  vellum::as_vellum_scene(w3)
  # the complete column at the grid bottom; the incomplete one (a single
  # panel) in its own viewport under that panel
  moved <- Filter(Negate(is.null), at)
  expect_identical(moved, list(c(1L, 1L)))
  expect_gt(length(at), length(moved))
  at <- list()
  vellum::as_vellum_scene(vconcat(w3, w3))
  expect_identical(sum(!vapply(at, is.null, NA)), 2L)
})

test_that("a compile that errors does not warn for the rows it dropped", {
  p <- ls_titled(height = 1.2)
  local_mocked_bindings(.comp_tick_keep = function(...) stop("boom"))
  w <- character()
  withCallingHandlers(
    expect_error(vellum::as_vellum_scene(vconcat(p, p)), "boom"),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  expect_length(w, 0L)
})

test_that("an extreme-aspect inset shrinks its box and gives back its empty label rows (VP-269)", {
  pt <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  box_of <- function(d) {
    q <- vplot(d) |> mark_point(x = x, y = y) |> coord_fixed()
    w <- ls_warning(
      s <- vellum::as_vellum_scene(
        inset(pt, q, left = .5, bottom = .5, right = .95, top = .95)
      )
    )
    m <- vellum::scene_model(s)$panels
    panel <- m[m$name == "cell-1-panel-1-1", ]
    bg <- m[m$name == "cell-1-inset-1-plot-background", ]
    list(
      w = w,
      share = c(
        w = (bg$x1 - bg$x0) / (0.45 * (panel$x1 - panel$x0)),
        h = (bg$y1 - bg$y0) / (0.45 * (panel$y1 - panel$y0))
      )
    )
  }
  # a tall aspect: the box keeps its height and narrows to the frame; the
  # sliver of a panel gives up the x rows it cannot show (the solve reads
  # the aspect lock, VP-287)
  tall <- box_of(data.frame(x = c(0, 1), y = c(0, 40)))
  expect_lt(tall$share[["w"]], 0.5)
  expect_match(tall$w, "inset x tick labels", all = FALSE)
  # a wide one: the box keeps its width and shortens; the y tick labels go
  wide <- box_of(data.frame(x = c(0, 40), y = c(0, 1)))
  expect_lt(wide$share[["h"]], 0.75)
  expect_match(wide$w, "inset y tick labels", all = FALSE)
})
