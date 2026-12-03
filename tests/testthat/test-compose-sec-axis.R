# Secondary axes in aligned compositions (VP-199) and the rows a too-short
# aligned composition gives up with them (VP-243).

sec_text <- function(p) {
  x <- unlist(vellum::as_scene_spec(vellum::as_vellum_scene(p)))
  unname(x[grepl("label\\.v[0-9]*$", names(x))])
}

sec_vp_names <- function(p) {
  x <- unlist(vellum::as_scene_spec(vellum::as_vellum_scene(p)))
  unique(unname(x[grepl("vp\\.name\\.v$", names(x))]))
}

sec_panels <- function(p) {
  m <- vellum::scene_model(vellum::as_vellum_scene(p))$panels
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

test_that("an aligned cell draws its secondary axes and titles (VP-199)", {
  p <- hconcat(sec_both(), sec_plain())
  txt <- sec_text(p)
  expect_true(all(c("TOPX", "RIGHTY") %in% txt))
  # the sec_axis(~ . * 10) labels
  expect_true(all(c("10", "20", "30") %in% txt))
  nm <- sec_vp_names(p)
  # scoped by the cell like its primary axes (VP-204)
  expect_true(any(grepl("^cell-1-axis-x2-[0-9]+$", nm)))
  expect_true(any(grepl("^cell-1-axis-y2-[0-9]+$", nm)))
  expect_true(all(c("cell-1-axis-title-x2", "cell-1-axis-title-y2") %in% nm))
  expect_false(any(grepl("^cell-2-axis-[xy]2", nm)))
  expect_false(any(grepl("^axis-[xy]2", nm)))
})

test_that("cells without a secondary axis stay aligned with one (VP-199)", {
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

test_that("compositions without secondary axes keep their grid (VP-199)", {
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

test_that("guide_axis() on the primary axis leaves the secondary one plain (VP-199)", {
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

test_that("custom secondary breaks and labels keep a column aligned (VP-199)", {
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

test_that("secondary axes reach the widget under cell-scoped names (VP-199)", {
  svg <- vellum::scene_svg(vellum::as_vellum_scene(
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

test_that("secondary axes survive collected guides and nesting (VP-199)", {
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

test_that("a faceted cell keeps its secondary axis (VP-199)", {
  pf <- sec_x() |> facet_wrap(~am)
  expect_true("TOPX" %in% sec_text(hconcat(pf, sec_plain())))
})

test_that("an aligned cell rejects a secondary axis a single plot rejects (VP-199)", {
  expect_error(
    sec_text(hconcat(sec_x() |> coord_flip(), sec_plain())),
    "only supported with the default Cartesian"
  )
  expect_error(
    sec_text(hconcat(sec_x() |> coord_trans(x = "log10"), sec_plain())),
    "only supported with the default Cartesian"
  )
  expect_error(
    sec_text(hconcat(sec_x() |> add_marginal(), sec_plain())),
    "not supported together with"
  )
})

test_that("long secondary x labels wrap in an aligned cell (VP-199)", {
  kw <- paste0("Pneu mono ultra ", letters[1:6], " volcano sis")
  p <- sec_plain() |>
    scale_x_continuous(
      sec.axis = sec_axis(~., breaks = 1:6 * 0.7 + 1, labels = kw)
    )
  comp <- hconcat(p, sec_plain(), width = 6, height = 4)
  walk <- function(x) {
    if (!is.list(x)) {
      return(NULL)
    }
    if (identical(x$class, "grob_text")) {
      return(list(x))
    }
    do.call(c, lapply(x, walk))
  }
  g <- walk(vellum::as_scene_spec(vellum::as_vellum_scene(comp)))
  g <- Filter(function(z) any(grepl("Pneu", unlist(z$label))), g)
  expect_length(g, 6L)
  expect_true(all(vapply(g, function(z) isTRUE(is.finite(z$width$v)), NA)))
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
  g <- walk(vellum::as_scene_spec(vellum::as_vellum_scene(p)))
  g <- Filter(function(z) any(grepl("Pneu", unlist(z$label))), g)
  vapply(g, function(z) isTRUE(is.finite(z$width$v)), NA)
}

test_that("wrapped secondary end labels get no needless side spacer (VP-199)", {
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

test_that("a too-short composition first un-wraps secondary x labels (VP-199)", {
  # wrapped, the labels leave the panels too short; on one line they fit, so
  # no row is dropped
  p <- hconcat(
    sec_wrap_plot() |> labs(title = "Tt", subtitle = "Ss", caption = "Cc"),
    sec_plain(),
    width = 6,
    height = 3.6
  )
  expect_true(all(sec_wrapped(p)))
  p@height <- 2.8
  expect_no_warning(w <- sec_wrapped(p))
  # (on one line the six labels collide on the narrow panel, so they thin
  # like primary labels, VP-249)
  expect_gte(length(w), 1L)
  expect_lt(length(w), 6L)
  expect_false(any(w))
  expect_true(all(c("Tt", "Ss", "Cc") %in% sec_text(p)))
})

test_that("a too-short aligned composition drops secondary x axes first (VP-243)", {
  a <- sec_x() |> labs(x = "weight")
  p <- hconcat(a, sec_plain() |> labs(x = "weight"), height = 1.3)
  expect_warning(txt <- sec_text(p), "cell\\s+secondary\\s+x\\s+axes")
  expect_false("TOPX" %in% txt)
  expect_true("weight" %in% txt)
  # shorter still: the x-axis titles follow, after the secondary axes
  p@height <- 0.9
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

test_that("a too-short aligned composition keeps secondary y axes (VP-243)", {
  # as a single plot, which never drops its secondary y axis
  p <- hconcat(sec_y() |> labs(x = "weight"), sec_plain(), height = 0.9)
  expect_warning(txt <- sec_text(p), "cell\\s+x-axis\\s+titles")
  expect_false("weight" %in% txt)
  expect_true("RIGHTY" %in% txt)
  nm <- suppressWarnings(sec_vp_names(p))
  expect_true(any(grepl("^cell-1-axis-y2-", nm)))
})
