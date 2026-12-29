# The one layout solve (R/layout-solve.R): its order, the drop table it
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
  # (a give-back kind is part of the kind before it)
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

test_that("a plot drops in the order the drop table gives", {
  plan <- suppressWarnings(solved_plan(ls_titled(width = 3.72, height = 0.92)))
  expect_identical(plan$dropped[1:3], c("caption", "subtitle", "title"))
  # the order is the one table's: reorder it and the drops follow
  swapped <- .DROP_TABLE[c(
    "title",
    "subtitle",
    "caption",
    setdiff(names(.DROP_TABLE), c("caption", "subtitle", "title"))
  )]
  local_mocked_bindings(.DROP_TABLE = swapped)
  plan <- suppressWarnings(solved_plan(ls_titled(width = 3.72, height = 0.92)))
  expect_identical(plan$dropped[1:3], c("title", "subtitle", "caption"))
})

test_that("the solve keeps long x labels on one line before it drops (wrap, then drop)", {
  kw <- paste0("Pneu mono ultra ", letters[1:8], " volcano sis")
  dd <- data.frame(k = factor(kw, levels = kw), v = seq_along(kw))
  p <- vplot(dd, width = 3.72, height = 2.72) |> mark_bar(x = k, y = v)
  # wraps on a roomy page
  expect_true(.any_wrap(solved_plan(p)$lay$xwrap_mm))
  # on a short page it first stops wrapping, and drops only what is still
  # needed: here nothing
  q <- p |>
    labs(title = "A title", subtitle = "A subtitle", caption = "A caption") |>
    theme(plot.title = element_text(size = 30))
  q@height <- 2.3
  plan <- solved_plan(q)
  expect_false(.any_wrap(plan$lay$xwrap_mm))
  expect_false(plan$wrap_x)
  expect_length(plan$dropped, 0L)
  q@height <- 2.72
  expect_true(solved_plan(q)$wrap_x)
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

test_that("the overrun solve gives back a drop that a later one made unneeded", {
  # rows "a" (5 mm) and "b" (10 mm) go before the legend "L" (15 mm across);
  # row "w" (a wrapped strip) takes 20 mm beside the legend and 5 mm without
  # it, which the arithmetic cannot know
  steps <- function(st) {
    kinds <- setdiff(c("a", "b", "L"), st$gone)
    lapply(kinds, function(k) {
      list(
        kind = k,
        dir = if (k == "L") "col" else "row",
        label = k,
        select = function(tk) tk$id == k,
        apply = function(st) {
          st$gone <- c(st$gone, k)
          st
        }
      )
    })
  }
  tracks <- function(lay) {
    mm <- c(a = 5, b = 10, w = if ("L" %in% lay$gone) 5 else 20, L = 15)
    mm[names(mm) %in% lay$gone] <- 0
    data.frame(
      id = c("a", "b", "w", "panel-row", "L", "panel-col"),
      dir = c("row", "row", "row", "row", "col", "col"),
      index = c(1:4, 1:2),
      mm = c(mm[c("a", "b", "w")], NA, mm[["L"]], NA),
      null = c(0, 0, 0, 1, 0, 1)
    )
  }
  solve <- function(emptied = function(lay) character()) {
    laid <- 0L
    res <- .solve_overrun(
      list(gone = character()),
      list(gone = character()),
      layout = function(st) {
        laid <<- laid + 1L
        list(gone = st$gone)
      },
      tracks = tracks,
      room = c(w = 18, h = 30),
      unwrap = function(st, lay) NULL,
      steps = steps,
      emptied = emptied
    )
    res$laid <- laid
    res
  }
  # 30 mm less 35 of rows and 18 less 15 across: the loop takes all three;
  # without the legend the strip takes 5 mm, so "b" and then "a" fit again
  res <- solve()
  expect_identical(res$dropped, "L")
  expect_identical(res$kinds, "L")
  expect_identical(res$dirs, "col")
  expect_identical(res$lay, list(gone = "L"))
  expect_false(res$still)
  # one layout for the loop, one per drop given back; the legend, which the
  # arithmetic shows cannot come back, lays out nothing
  expect_identical(res$laid, 3L)
  # a drop whose return would thin tick labels away stays out
  res <- solve(function(lay) if ("b" %in% lay$gone) character() else "x")
  expect_identical(res$dropped, c("b", "L"))
  expect_identical(res$lay, list(gone = c("b", "L")))
})

test_that("a short block the track model cannot see into takes its direction's steps one at a time", {
  steps <- function(st) {
    lapply(setdiff(c("a", "b", "c"), st$gone), function(k) {
      list(
        kind = k,
        dir = "row",
        label = k,
        select = function(tk) tk$id == k,
        apply = function(st) {
          st$gone <- c(st$gone, k)
          st
        }
      )
    })
  }
  tk <- data.frame(
    id = c("a", "b", "c", "panel-row", "panel-col"),
    dir = c("row", "row", "row", "row", "col"),
    index = c(1:4, 1L),
    mm = c(10, 10, 10, NA, NA),
    null = c(0, 0, 0, 1, 1)
  )
  # the panels have room; a block stays short until two rows outside it
  # have gone ("b" and "c": row "a" lies beside the block and frees
  # nothing for it)
  res <- .solve_overrun(
    list(gone = character()),
    list(gone = character()),
    layout = function(st) list(gone = st$gone),
    tracks = function(lay) tk,
    room = c(w = 100, h = 100),
    unwrap = function(st, lay) NULL,
    steps = steps,
    blocks = function(lay, dir, kind) {
      grew <- sum(lay$gone %in% c("b", "c"))
      if (dir == "row" && grew < 2L) c(`1` = 50 + 10 * grew) else numeric()
    }
  )
  expect_identical(res$dropped, c("b", "c"))
  expect_false("a" %in% res$kinds)
  expect_false(res$still)
})

test_that("a block's drop step takes on the layout its probe laid out", {
  steps <- function(st) {
    lapply(setdiff(c("a", "b", "c"), st$gone), function(k) {
      list(
        kind = k,
        dir = "row",
        label = k,
        select = function(tk) tk$id == k,
        apply = function(st) {
          st$gone <- c(st$gone, k)
          st
        }
      )
    })
  }
  tk <- data.frame(
    id = c("a", "b", "c", "panel-row", "panel-col"),
    dir = c("row", "row", "row", "row", "col"),
    index = c(1:4, 1L),
    mm = c(10, 10, 10, NA, NA),
    null = c(0, 0, 0, 1, 1)
  )
  laid <- list()
  res <- .solve_overrun(
    list(gone = character()),
    list(gone = character()),
    layout = function(st) {
      laid[[length(laid) + 1L]] <<- st$gone
      list(gone = st$gone)
    },
    tracks = function(lay) tk,
    room = c(w = 100, h = 100),
    unwrap = function(st, lay) NULL,
    steps = steps,
    blocks = function(lay, dir, kind) {
      grew <- sum(lay$gone %in% c("b", "c"))
      if (dir == "row" && grew < 2L) c(`1` = 50 + 10 * grew) else numeric()
    }
  )
  expect_identical(res$dropped, c("b", "c"))
  # only the probes lay the plot out: "a" (no growth), then "b"; then "a"
  # again and "c". Taking "b" and "c" lays out nothing more.
  expect_identical(laid, list("a", "b", c("b", "a"), c("b", "c")))
  # and the layout taken on is the one the final state gives
  expect_identical(res$lay, list(gone = c("b", "c")))
})

test_that("drops are decided over the measured tracks: one layout more", {
  n <- 0L
  real <- .build_layout
  local_mocked_bindings(.build_layout = function(...) {
    n <<- n + 1L
    real(...)
  })
  # three rows go at once: the plot is laid out twice, not four times
  plan <- suppressWarnings(solved_plan(ls_titled(width = 3.72, height = 0.92)))
  expect_gte(length(plan$dropped), 3L)
  expect_identical(n, 2L)
})

test_that("text is measured once per compile", {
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

test_that("a short plot drops its bottom legend last", {
  p <- vplot(mtcars, width = 3.72, height = 0.72) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    theme(legend.position = "bottom")
  w <- gsub("\\s+", " ", ls_warning(plan <- solved_plan(p)))
  expect_identical(utils::tail(plan$dropped, 1), "legend_rows")
  expect_true("x_title" %in% plan$dropped)
  # the warning names what is left out in the end, and nothing else (the
  # x tick labels, left out before the legend, come back once it is gone)
  for (k in c("x_title", "x_labels", "legend_rows")) {
    expect_identical(
      grepl(.overrun_label(k), w, fixed = TRUE),
      k %in% plan$dropped,
      info = k
    )
  }
  expect_length(plan$lay$legend_groups$bottom, 0L)
})

test_that("a narrow plot drops its legend and keeps the y rows that fit without it", {
  p <- vplot(mtcars, width = 0.92, height = 2.72) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    labs(y = "Miles per gallon")
  w <- ls_warning(plan <- solved_plan(p))
  # the y-axis title and tick labels go first, then the legend; without the
  # legend they fit again and come back
  expect_identical(plan$dropped, "legend_cols")
  expect_match(w, "^Not enough width for the panels")
  expect_match(w, "Make the plot \\(or its composition cell\\) wider")
  # the page less the default plot margins
  margin_mm <- 2 * 5.5 * 25.4 / 72.27
  ext <- .panel_extent(
    plan$tracks,
    c(w = 0.92 * 25.4 - margin_mm, h = 2.72 * 25.4 - margin_mm)
  )
  expect_gte(ext[["w"]], .PANEL_MIN_MM)
  # under coord_flip() the y rows are the vertical axis's
  q <- vplot(mtcars, width = 0.6, height = 2.72) |>
    mark_point(x = wt, y = mpg) |>
    labs(y = "Miles per gallon")
  expect_match(
    ls_warning(solved_plan(q |> coord_flip())),
    "vertical axis title"
  )
})

test_that("the overrun warning names the box the plot is drawn into", {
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
  m <- pt |> annotate("grob", x = 2, y = 30, grob = q, width = 50, height = 24)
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

test_that("a fixed-aspect inset whose frame overruns its box one way shrinks the other", {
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
  m <- vellum::vl_scene_model(s)$panels
  bg <- m[m$name == "cell-1-inset-1-plot-background", ]
  panel <- m[m$name == "cell-1-panel-1-1", ]
  # the inset's box is narrower than the 18% of the panel it was given
  expect_lt(bg$x1 - bg$x0, 0.18 * (panel$x1 - panel$x0))
})

# --- compositions and the remaining items ------------------------------------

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
  comp <- vconcat(p, p, height = 1.64, width = 3.72) |>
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

test_that("a design composition drops its figure caption first", {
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
    height = 1.32,
    width = 5.44
  ) |>
    compose_annotation(title = "Fig title", caption = "Fig caption")
  w <- ls_warning(vellum::as_vellum_scene(comp))
  expect_length(w, 1L)
  # (the figure's caption first, its title before the cells' titles;
  # whether the cells give up their captions too depends on the fonts)
  expect_match(
    w,
    "^Not enough height for the panels: left out the figure caption"
  )
  expect_match(w, "figure\\s+title")
  expect_no_match(w, "cell\\s+titles")
})

test_that("thinned x labels keep inside the room beside their panel", {
  kw <- paste0("Pneu mono ultra ", letters[1:8], " volcano sis")
  dd <- data.frame(
    k = factor(kw, levels = kw),
    v = seq_along(kw),
    g = rep(c("a", "b"), 4)
  )
  p <- vplot(dd, width = 6, height = 1.8) |>
    mark_bar(x = k, y = v) |>
    facet_wrap(~g)
  plan <- suppressWarnings(solved_plan(p))
  sc <- plan$built$scales$x
  el <- plan$rt[["axis.text.x"]]
  # beside the plot's edge the end-tick spacer holds the end labels, and
  # every k-th label is kept (which ones depends on the fonts); with no room
  # beside the panel the end labels are left out
  k <- which(.axis_keep(sc, el, 0, 60, "x", 60))
  expect_gt(length(k), 1L)
  expect_length(unique(diff(k)), 1L)
  keep <- .axis_keep(sc, el, 0, 60, "x", 60, room = c(0, 0))
  expect_false(keep[1])
  expect_false(keep[8])
  expect_true(any(keep))
  # two facet panels side by side: half the panel spacing between them, so
  # the shared scale's end labels go
  expect_false(plan$lay$x_keep[1])
  expect_false(plan$lay$x_keep[8])
})

test_that("secondary axis labels thin like the primary ones", {
  # 21 secondary labels on a panel far narrower than they need
  p <- vplot(mtcars, width = 1.4, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(
      sec.axis = sec_axis(~ . * 1000, breaks = seq(1000, 6000, by = 250))
    )
  plan <- suppressWarnings(solved_plan(p))
  expect_false("x_sec" %in% plan$dropped)
  expect_false(is.null(plan$lay$x2_keep))
  expect_true(any(plan$lay$x2_keep))
  expect_false(all(plan$lay$x2_keep))
})

test_that("long labels kept on one line thin in nested aligned cells", {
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
  # (the secondary axes keep their titles)
  expect_match(
    w,
    "cell secondary x tick labels \\(with their ticks\\) and cell x\\s+tick labels"
  )
  for (pl in plans) {
    expect_true(.track_dropped(pl$dropped_tracks, "axis-x-labels"))
    # (the theme stays the user's: the drop lives in the plan)
    expect_false(.is_blank(pl$rt[["axis.text.x"]]))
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
  w <- ls_warning(plan <- solved_plan(p))
  expect_identical(plan$dropped, "x_labels")
  expect_match(w, "left out the x tick labels")
  expect_false("axis-x-labels" %in% plan$tracks$id[plan$tracks$mm > 0])
  # a secondary axis on panels too short for it goes, title and all (a
  # drop for room; one whose labels only thin away keeps its title, see
  # test-layout-solve-labels.R)
  q <- ls_sec() |> facet_wrap(~cyl, ncol = 2)
  q@width <- 6.72
  q@height <- 1.92
  plan <- suppressWarnings(solved_plan(q))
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

test_that("the collected legend wraps into columns when it overruns", {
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
  pan <- vellum::vl_scene_model(s)$panels
  lg <- pan[pan$name == "legend", ]
  # the legend keeps inside its box (it ran off the bottom before)
  expect_lte(lg$y1, lg$py1)
  expect_gte(lg$y0, lg$py0)
})

test_that("a cell with a marginal wraps its x labels as a lone plot does", {
  kw <- paste0("Pneu mono ultra ", letters[1:6], " volcano sis")
  dd <- data.frame(x = seq_along(kw), y = seq_along(kw))
  lab <- function(b) paste("a long tick label number", b)
  # (a break per point, so the labels crowd the axis)
  m <- vplot(dd) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(breaks = seq_along(kw), labels = lab) |>
    add_marginal()
  wrapped <- NULL
  real <- .comp_wrap_x
  local_mocked_bindings(.comp_wrap_x = function(...) {
    out <- real(...)
    wrapped <<- vapply(out, function(pl) .any_wrap(pl$lay$xwrap_mm), NA)
    out
  })
  lone <- solved_plan(m)
  suppressWarnings(vellum::as_vellum_scene(hconcat(m, m)))
  expect_identical(wrapped, rep(.any_wrap(lone$lay$xwrap_mm), 2L))
})

test_that("an incomplete facet_wrap column draws its x axis under its last panel", {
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

test_that("an extreme-aspect inset shrinks its box and gives back its empty label rows", {
  pt <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  box_of <- function(d) {
    q <- vplot(d) |> mark_point(x = x, y = y) |> coord_fixed()
    w <- ls_warning(
      s <- vellum::as_vellum_scene(
        inset(pt, q, left = .5, bottom = .5, right = .95, top = .95)
      )
    )
    m <- vellum::vl_scene_model(s)$panels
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
  # the aspect lock)
  tall <- box_of(data.frame(x = c(0, 1), y = c(0, 40)))
  expect_lt(tall$share[["w"]], 0.5)
  expect_match(tall$w, "inset x tick labels", all = FALSE)
  # a wide one: the box keeps its width and shortens; the y tick labels go
  wide <- box_of(data.frame(x = c(0, 40), y = c(0, 1)))
  expect_lt(wide$share[["h"]], 0.75)
  expect_match(wide$w, "inset y tick labels", all = FALSE)
})

# Nested compositions laid out on their cell's box, and the optional
# rows a too-short plot or composition gives up.

scene_text <- function(p) {
  x <- unlist(vellum::vl_as_scene_spec(vellum::as_vellum_scene(p)))
  unname(x[grepl("label\\.v[0-9]*$", names(x))])
}

# For each long x tick label in a plot's scene, whether it is drawn wrapped
# (a text grob given a wrap width).
ticks_wrapped <- function(p) {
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
  unname(vapply(g, function(z) isTRUE(is.finite(z$width$v)), NA))
}

long_bars <- function(width = 4, height = 3) {
  kw <- paste0("Pneu mono ultra ", letters[1:8], " volcano sis")
  dd <- data.frame(k = factor(kw, levels = kw), v = seq_along(kw))
  vplot(dd, width = width, height = height) |> mark_bar(x = k, y = v)
}

panel_heights <- function(p) {
  m <- vellum::vl_scene_model(vellum::as_vellum_scene(p))$panels
  m <- m[grepl("panel-", m$name), , drop = FALSE]
  stats::setNames(m$y1 - m$y0, m$name)
}

test_that("a nested aligned composition wraps its long x labels", {
  b <- long_bars()
  p <- hconcat(vconcat(b, b), b)
  p@height <- 6
  wrapped <- ticks_wrapped(p)
  expect_length(wrapped, 24L)
  # every cell's labels wrap now, the nested ones too
  expect_true(all(wrapped))
})

test_that("labels too tall to wrap stay on one line, not sliver panels", {
  b <- long_bars()
  p <- hconcat(vconcat(b, b), b)
  # wrapped, the nested cells' labels would take most of their row: they stay
  # on one line and thin, and the panels keep their height
  wrapped <- ticks_wrapped(p)
  # (the nested cells keep their thinned labels on one line, how many
  # depending on the fonts; the right-hand cell still wraps its eight)
  expect_gt(sum(!wrapped), 0L)
  expect_lte(sum(!wrapped), 8L)
  expect_identical(sum(wrapped), 8L)
  h <- panel_heights(p)
  expect_true(all(h[c("cell-1-panel-1-1", "cell-2-panel-1-1")] > 50))
  # a single plot of a normal size still wraps them (the cap is loose)
  expect_true(all(ticks_wrapped(b)))
  expect_true(all(ticks_wrapped(hconcat(b, b))))
  # a short single plot keeps them on one line too
  expect_false(any(ticks_wrapped(long_bars(height = 1.5))))
})

test_that("a nested independent composition is laid out on its cell", {
  b <- long_bars()
  p <- hconcat(vconcat(b, b |> facet_wrap(~ v > 4)), b)
  # the nested cells are laid out on their own box, not on their plot's
  # 4 x 3 in page, so their wrapped labels do not squeeze the panels away;
  # the narrow nested cells leave out their x tick labels instead
  expect_warning(h <- panel_heights(p), "left out the cell x tick labels")
  expect_length(h, 4L)
  expect_true(all(h > 20))
  # a nested figure too short for its cells' rows drops them
  q <- hconcat(vconcat(b, b |> facet_wrap(~ v > 4)), b)
  q@height <- 1.6
  w <- character()
  withCallingHandlers(
    scene_text(q),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  expect_true(any(grepl("cell x tick labels", w)))
  # one warning for the whole composition, not one per cell
  expect_length(w, 1L)
})

test_that("a plot that fits keeps every row and does not warn", {
  p <- vplot(mtcars, width = 4, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    labs(title = "A title", subtitle = "sub", caption = "cap", x = "weight")
  expect_no_warning(txt <- scene_text(p))
  expect_true(all(c("A title", "sub", "cap", "weight") %in% txt))
})

test_that("a too-short plot drops optional rows until its panel fits", {
  p <- vplot(mtcars, width = 4, height = 1) |>
    mark_point(x = wt, y = mpg) |>
    labs(title = "A title", subtitle = "sub", caption = "cap", x = "weight")
  w <- gsub("\\s+", " ", ls_warning(txt <- scene_text(p)))
  expect_match(w, "Not enough height for the panels: left out the")
  # what the warning names is not drawn, and every band it does not name is
  named <- c(
    cap = grepl("caption", w),
    sub = grepl("subtitle", w),
    `A title` = grepl("(^|[^b])title", w)
  )
  expect_true(any(named))
  expect_identical(names(named) %in% txt, !unname(named))
  # the rows go in order: the caption first, the tick labels last
  st <- list(
    spec = p,
    built = vellumplot:::.build_panels(p),
    rt = plot_theme(p),
    guides = list()
  )
  steps <- vellumplot:::.plot_drop_steps(st, FALSE, FALSE)
  expect_identical(
    vapply(steps, `[[`, "", "kind"),
    c(
      "caption",
      "subtitle",
      "title",
      "x_title",
      "x_labels",
      "y_title",
      "y_labels"
    )
  )
})

test_that("the drop stops once the panel has height", {
  p <- vplot(mtcars, width = 4, height = 1.4) |>
    mark_point(x = wt, y = mpg) |>
    labs(title = "A title", subtitle = "sub", caption = "cap", x = "weight")
  w <- character()
  txt <- withCallingHandlers(
    scene_text(p),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  expect_length(w, 1L)
  expect_match(w, "taller")
  # some rows survive: the x title and tick labels outlast the bands
  expect_true("weight" %in% txt)
  expect_false("cap" %in% txt)
})

test_that("a secondary x axis goes before the x-axis title", {
  p <- vplot(mtcars, width = 4, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(sec.axis = sec_axis(~ . * 2, name = "double")) |>
    labs(x = "weight")
  st <- list(
    spec = p,
    built = vellumplot:::.build_panels(p),
    rt = plot_theme(p),
    guides = list()
  )
  steps <- vellumplot:::.plot_drop_steps(st, FALSE, FALSE)
  # (the secondary labels alone are only given back)
  steps <- Filter(function(s) !isTRUE(s$give_back), steps)
  expect_identical(steps[[1]]$kind, "x_sec")
  expect_identical(steps[[2]]$kind, "x_title")
  d <- steps[[1]]$apply(st)
  expect_null(d$built$scales$x$sec)
  expect_identical(
    vellumplot:::.plot_drop_steps(d, FALSE, FALSE)[[1]]$kind,
    "x_title"
  )
})

test_that("strips and the tag are never dropped", {
  p <- vplot(mtcars, width = 4, height = 1.6) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~carb, ncol = 1) |>
    labs(title = "A title", tag = "A")
  expect_warning(txt <- scene_text(p), "still have almost no room")
  expect_true("A" %in% txt)
  expect_false("A title" %in% txt)
  expect_true(any(c("1", "2", "3", "4", "6", "8") %in% txt))
})

test_that("a too-short aligned composition drops rows too", {
  a <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    labs(caption = "cell cap", x = "weight")
  p <- hconcat(a, a) |>
    compose_annotation(title = "Figure", caption = "fig cap")
  p@height <- 1.1
  w <- gsub("\\s+", " ", ls_warning(txt <- scene_text(p)))
  expect_match(w, "left out the figure caption")
  expect_false("fig cap" %in% txt)
  # the cell captions, which go before the figure title, are drawn when the
  # warning does not name them
  expect_identical("cell cap" %in% txt, !grepl("cell captions", w))
  # a figure that fits keeps them
  p@height <- 4
  expect_no_warning(txt <- scene_text(p))
  expect_true(all(c("fig cap", "cell cap", "Figure") %in% txt))
})

test_that("a sparkline under a full theme keeps its axes blank", {
  themes <- list(
    theme_gray,
    theme_minimal,
    theme_bw,
    theme_classic,
    theme_void,
    theme_light,
    theme_dark,
    theme_linedraw,
    theme_sketch,
    theme_cyberpunk
  )
  sparks <- list(
    vsparkline(c(3, 5, 2, 8, 6, 9, 4)),
    vsparkline(c(3, 5, 2, 8, 6, 9, 4), type = "bar"),
    vsparkline(c(1, -1, 2, -3, 1, 1, -2), type = "winloss")
  )
  for (sp in sparks) {
    for (th in themes) {
      expect_no_warning(vellum::as_vellum_scene(th(sp)))
    }
  }
  # in a table too
  df <- data.frame(id = c("a", "b"))
  df$v <- list(c(1, 3, 2, 5), c(4, 2, 3, 1))
  for (th in themes) {
    tb <- vtable(df, spark = list(v = function(x) th(vsparkline(x))))
    expect_no_warning(vellum::as_vellum_scene(tb))
  }
})

# The warnings an expression raises, muffled.
warnings_of <- function(expr) {
  w <- character()
  withCallingHandlers(
    expr,
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  w
}

test_that("long x labels stop wrapping before any band goes", {
  bt <- long_bars(width = 3.72) |>
    labs(title = "A fairly long title", subtitle = "sub", caption = "cap")
  short <- bt
  short@height <- 2.02
  # wrapped, the labels would leave the panel too short: they go back to
  # one line, and the caption stays
  expect_length(warnings_of(txt <- scene_text(short)), 0L)
  expect_true("cap" %in% txt)
  expect_false(any(ticks_wrapped(short)))
  # with room, they wrap
  tall <- bt
  tall@height <- 2.72
  expect_true(all(ticks_wrapped(tall)))
  # the same in an aligned composition
  hc <- hconcat(short, short)
  hc@width <- 7.44
  hc@height <- 2.02
  expect_length(warnings_of(txt <- scene_text(hc)), 0L)
  expect_true("cap" %in% txt)
})

test_that("panels keep a minimum height, and taller plots drop fewer rows", {
  p <- vplot(mtcars, width = 4) |>
    mark_point(x = wt, y = mpg) |>
    labs(title = "A title", subtitle = "sub", caption = "cap", x = "weight")
  n_dropped <- function(h) {
    p@height <- h
    plan <- suppressWarnings(solved_plan(p))
    sum(
      c("caption", "subtitle", "title", "x_title", "x_labels") %in%
        plan$dropped
    )
  }
  hs <- seq(0.7, 2, by = 0.05)
  n <- vapply(hs, n_dropped, integer(1))
  expect_true(any(n > 0L))
  expect_true(all(diff(n) <= 0L))
  # where rows were left to drop, the panel got at least the minimum
  for (h in hs[n > 0L & n < 5L]) {
    p@height <- h
    ph <- suppressWarnings(panel_heights(p))
    expect_gte(min(ph) * 25.4 / 96, vellumplot:::.PANEL_MIN_MM - 1e-6)
  }
})

test_that("coord_flip names the horizontal axis rows it drops", {
  p <- vplot(mtcars, width = 3.72, height = 0.62) |>
    mark_point(x = wt, y = mpg) |>
    coord_flip() |>
    labs(y = "miles")
  w <- warnings_of(scene_text(p))
  expect_match(w, "horizontal axis title")
  expect_false(grepl("x-axis", w))
})

test_that("an independent composition drops figure bands, warning once", {
  pt <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  p <- hconcat(pt |> labs(caption = "cc"), pt |> facet_wrap(~am)) |>
    compose_annotation(title = "FIG", caption = "FCAP")
  p@width <- 6
  p@height <- 0.9
  w <- warnings_of(txt <- scene_text(p))
  expect_length(w, 1L)
  expect_match(w, "figure caption")
  expect_false("FCAP" %in% txt)
  # a box with no room left is a zero box: drawn, not an error
  p@height <- 0.3
  expect_no_error(suppressWarnings(scene_text(p)))
})

test_that("an animation warns once, not once per keyframe", {
  d <- data.frame(x = rep(1:5, 4), y = seq_len(20), s = rep(1:4, each = 5))
  p <- vplot(d, width = 4, height = 0.9) |>
    mark_point(x = x, y = y) |>
    labs(title = "T", caption = "C", x = "X") |>
    transition_states(s)
  w <- warnings_of(animate(p, nframes = 8, fps = 4))
  expect_length(w, 1L)
})

test_that("a sparkline keeps axis styling its user asked for", {
  v <- c(1, 3, 2, 5, 4, 6)
  big <- vsparkline(v, width = 80, height = 40)
  styled <- big |> theme(axis.text.y = element_text())
  expect_true(any(c("2", "4", "6") %in% scene_text(styled)))
  expect_true(any(
    c("2", "4", "6") %in%
      scene_text(theme_bw(big) |> theme(axis.text.y = element_text()))
  ))
  # without it, the theme's axes stay blank, its grid and background drawn
  bw <- unlist(vellum::vl_as_scene_spec(vellum::as_vellum_scene(theme_bw(big))))
  expect_true("grey90" %in% bw) # panel grid
  expect_true("white" %in% bw) # panel background
  expect_false(any(c("2", "4", "6") %in% scene_text(theme_bw(big))))
  # a layer added to a sparkline keeps it a sparkline: no axes, no warning
  sp <- vsparkline(v)
  mixed <- theme_bw(sp) |> mark_point(x = .i, y = .v)
  expect_no_warning(txt <- scene_text(mixed))
  expect_false(".v" %in% txt)
})

# A lone legend guide that wraps its keys, justified legend rows, a collected
# legend in an aligned composition's drop order, rich / CJK / over-long titles,
# secondary y titles, x titles in narrow boxes, rotated y labels, moved
# facet_wrap axes, tick thinning at every width, secondary labels given back
# alone, nested cells in band drops, the overrun warning's grouping and header,
# aspect-locked drops, and polar labels.

# --- drops and warnings -------------------------------------------------------

test_that("nested composition cells count in their parent's band drops", {
  d <- transform(mtcars, cyl_f = factor(cyl))
  pt <- function() vplot(d) |> mark_point(x = wt, y = mpg, color = cyl_f)
  for (p in list(
    hconcat(vconcat(pt(), pt()), vconcat(pt(), pt()), width = 5, height = 1.9),
    concat(
      vconcat(pt(), pt()),
      vconcat(pt(), pt()),
      design = list(area(1, 1), area(1, 2)),
      width = 5,
      height = 1.9
    )
  )) {
    p <- p |> compose_annotation(title = "FIGT", subtitle = "FIGS")
    s <- layout_scene(p)
    # the figure's subtitle goes before the nested cells' axis titles,
    # which they keep
    w <- scene_warnings(s)
    expect_match(w, "left out the figure subtitle")
    expect_no_match(w, "axis titles")
    txt <- drawn_text(s)$label
    expect_false("FIGS" %in% txt)
    expect_identical(sum(txt == "wt"), 4L)
  }
})

test_that("a warning over several boxes groups each box's rows", {
  expect_identical(
    .overrun_group(c(
      "cell y-axis titles",
      "inset title",
      "inset x tick labels",
      "cell y tick labels"
    )),
    c(
      "cell y-axis titles",
      "cell y tick labels",
      "inset title",
      "inset x tick labels"
    )
  )
  # a composition's bands stay in the drop order with its cells' rows
  x <- c("figure caption", "cell captions", "figure title")
  expect_identical(.overrun_group(x), x)
})

test_that("y tick labels thinned away say the panels ran short of height", {
  p <- vplot(mtcars, width = 4, height = 1.6) |>
    mark_point(x = wt, y = mpg) |>
    facet_grid(cyl ~ .) |>
    theme(axis.text.y = element_text(size = 30))
  s <- layout_scene(p)
  expect_match(
    scene_warnings(s),
    "Not enough height for the panels: left out .*y tick labels"
  )
  expect_identical(.EMPTIED_DIR[["y_labels"]], "row")
  expect_identical(.EMPTIED_DIR[["x_labels"]], "col")
})

test_that("an aspect-locked panel skips drops that hardly grow it", {
  # a panel locked twenty times wider than tall, on a page whose width
  # binds: its y title and tick labels freed a few millimetres of a 70 mm
  # wide panel, growing its height by a sixth; they stay now
  d <- data.frame(x = c(0, 160), y = c(0, 8))
  p <- vplot(d, width = 3, height = 3) |>
    mark_point(x = x, y = y) |>
    coord_fixed() |>
    labs(y = "Value")
  s <- layout_scene(p)
  expect_true("Value" %in% drawn_text(s)$label)
  expect_false(any(grepl("left out", scene_warnings(s))))
  expect_match(scene_warnings(s), "almost no room")
  expect_match(scene_warnings(s), "would hardly grow them")
  # a locked panel that the drops do grow still drops, as before: a
  # `coord_fixed()` plot of wt against mpg gives up its title and x title
  # to grow across from 3.4 to 5.6 mm
  q <- vplot(mtcars, width = 2.72, height = 1.72) |>
    mark_point(x = wt, y = mpg) |>
    coord_fixed() |>
    labs(x = "Weight", title = "T")
  s <- layout_scene(q)
  expect_match(scene_warnings(s), "left out the title and x-axis title")
  pn <- scene_panels(s)
  p1 <- pn[pn$name == "panel-1-1", ]
  expect_gt(p1$px1 - p1$px0, 5 / 25.4 * 96)
  # and so does a collapsing one: 25 locked facets keep a panel
  d25 <- data.frame(
    x = rep(1:3, 25),
    y = rep(1:3, 25),
    g = rep(sprintf("g%02d", 1:25), each = 3)
  )
  q <- vplot(d25, width = 4, height = 2) |>
    mark_point(x = x, y = y) |>
    facet_wrap(~g, ncol = 5) |>
    coord_fixed()
  s <- layout_scene(q)
  expect_match(scene_warnings(s), "left out the x-axis title")
  pn <- scene_panels(s)
  p1 <- pn[pn$name == "panel-1-1", ]
  expect_gt(p1$px1 - p1$px0, 0)
  # the arithmetic: the shortest side before and after all of a direction's
  # drops
  tk <- data.frame(
    id = c("axis", "panel-col", "title", "panel-row"),
    dir = c("col", "col", "row", "row"),
    index = c(1L, 2L, 1L, 2L),
    mm = c(10, NA, 0.8, NA),
    null = c(0, 1, 0, 1)
  )
  attr(tk, "respect") <- TRUE
  steps <- list(list(
    kind = "title",
    dir = "row",
    label = "title",
    select = function(t) t$id == "title"
  ))
  pnl <- c(col = "panel-col", row = "panel-row")
  # 3.8 mm grows to 4.6 mm: by 21 %, skipped
  take <- .solve_drops(tk, c(w = 100, h = 4.6), steps, pnl)
  expect_length(take, 0L)
  expect_identical(attr(take, "skipped"), "row")
  # 3.5 mm grows to 6.5 mm: taken
  tk$mm[3] <- 3
  expect_length(.solve_drops(tk, c(w = 100, h = 6.5), steps, pnl), 1L)
  # 1.7 mm is collapsing: taken however little it grows
  tk$mm[3] <- 0.3
  expect_length(.solve_drops(tk, c(w = 100, h = 2), steps, pnl), 1L)
})

# Tall wrapped x titles, axis titles wrapped in aligned compositions,
# secondary-axis ticks, the overrun warning of aspect-locked cells, nested
# legends in the band drops, legends that pack or go, an independent
# composition's figure legend, and side legends justified up or down.

# --- warnings and measures ----------------------------------------------------

test_that("aspect-locked cells that skip their drops warn once", {
  d <- data.frame(x = c(0, 160), y = c(0, 8))
  a <- vplot(d) |>
    mark_point(x = x, y = y) |>
    coord_fixed() |>
    labs(y = "Value")
  s <- layout_scene(hconcat(a, a, width = 6, height = 3))
  expect_length(scene_warnings(s), 1L)
  expect_match(scene_warnings(s), "almost no room")
  expect_match(scene_warnings(s), "would hardly grow them")
})

test_that("the overrun record turns what the layout measured into short directions", {
  rec <- vellumplot:::.overrun_record
  fit <- function(...) {
    utils::modifyList(
      list(
        legends = structure(
          c(left = FALSE, right = FALSE, top = FALSE, bottom = FALSE),
          wide = character(),
          cols = FALSE,
          rows = FALSE
        ),
        panel_legends_squeeze = FALSE,
        panel_legend_side = "right",
        xtitle_overrun = FALSE,
        xtitle_h = NA_real_,
        panel_h = NA_real_,
        ytitle_over = FALSE,
        y2title_over = FALSE
      ),
      list(...)
    )
  }
  legends <- function(over, wide = character()) {
    x <- c(left = FALSE, right = FALSE, top = FALSE, bottom = FALSE)
    x[over] <- TRUE
    structure(
      x,
      wide = wide,
      cols = any(x[c("left", "right")]),
      rows = any(x[c("top", "bottom")])
    )
  }
  expect_identical(rec(NULL), character())
  expect_identical(rec(fit()), character())
  # per-panel legends squeezing the panels, by the side they sit on
  expect_identical(
    rec(fit(panel_legends_squeeze = TRUE, panel_legend_side = "right")),
    c("legend-panel-col" = "col")
  )
  expect_identical(
    rec(fit(panel_legends_squeeze = TRUE, panel_legend_side = "bottom")),
    c("legend-panel-row" = "row")
  )
  # an x title too long for its room, or too tall wrapped
  expect_identical(
    rec(fit(xtitle_overrun = TRUE)),
    c("axis-x-title" = "col")
  )
  expect_identical(
    rec(fit(xtitle_h = 30, panel_h = 20)),
    c("axis-x-title" = "row")
  )
  expect_identical(rec(fit(xtitle_h = 10, panel_h = 20)), character())
  expect_identical(rec(fit(xtitle_h = 30)), character())
  # (too tall counts only once no side legend goes)
  expect_identical(
    rec(fit(xtitle_h = 30, panel_h = 20, legends = legends("left"))),
    c("legend-left" = "row")
  )
  # legends beside the panels: short of height, or of width when they go
  # for their width; above or below them: short of width
  expect_identical(
    rec(fit(legends = legends("right", wide = "right"))),
    c("legend-right" = "col")
  )
  expect_identical(
    rec(fit(legends = legends(c("top", "bottom")))),
    c("legend-top" = "col", "legend-bottom" = "col")
  )
  # y titles too long for the panels' height
  expect_identical(
    rec(fit(ytitle_over = TRUE, y2title_over = TRUE)),
    c("axis-y-title" = "row", "axis-y2-title" = "row")
  )
})
