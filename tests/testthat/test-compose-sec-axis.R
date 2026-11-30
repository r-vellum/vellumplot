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
    plans <- lapply(comp@plots, vellumplot:::.plan_plot)
    rt0 <- vellumplot:::.resolve_theme(vellumplot:::.comp_figure_theme(comp))
    vellumplot:::.composition_grid(plans, comp, FALSE, rt0)
  }
  g0 <- glo(hconcat(sec_plain(), sec_plain()))
  expect_true(all(is.na(vapply(g0$map, `[[`, NA_integer_, "x2labels_row"))))
  expect_true(all(is.na(vapply(g0$map, `[[`, NA_integer_, "y2labels_col"))))
  g1 <- glo(hconcat(sec_x(), sec_plain()))
  expect_length(g1$heights, length(g0$heights) + 2L)
  expect_length(g1$widths, length(g0$widths))
  # both cells share the row's secondary tracks
  expect_identical(g1$map[[1]]$x2labels_row, g1$map[[2]]$x2labels_row)
})

test_that("guide_axis() on the primary axis leaves the secondary one plain (VP-199)", {
  p <- hconcat(sec_x() |> guides(x = guide_axis(angle = 45)), sec_plain())
  expect_true("TOPX" %in% sec_text(p))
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

test_that("a too-short aligned composition drops secondary x axes first (VP-243)", {
  a <- sec_x() |> labs(x = "weight")
  p <- hconcat(a, sec_plain() |> labs(x = "weight"), height = 1.3)
  expect_warning(txt <- sec_text(p), "cell secondary x axes")
  expect_false("TOPX" %in% txt)
  expect_true("weight" %in% txt)
  # shorter still: the x-axis titles follow, after the secondary axes
  p@height <- 0.9
  expect_warning(
    txt <- sec_text(p),
    "cell secondary x axes and cell x-axis titles"
  )
  expect_false(any(c("TOPX", "weight") %in% txt))
  # one that fits keeps them
  p@height <- 4
  expect_no_warning(txt <- sec_text(p))
  expect_true(all(c("TOPX", "weight") %in% txt))
})
