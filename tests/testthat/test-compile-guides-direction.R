# A legend's own direction (`direction =` on the legend guides,
# `theme(legend.direction = )`), apart from the box its side stacks the
# legends in.

dir_base <- vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = hp, shape = factor(cyl))

# The drawn colour bar of `p`: its scene-model row (px box) and its
# orientation ("v" or "h").
bar_of <- function(p) {
  e <- scene_model_of(p)$elements
  bar <- e[vapply(e$meta, function(m) !is.null(m$colorbar), NA), ]
  list(w = bar$w, h = bar$h, orientation = bar$meta[[1]]$colorbar$orientation)
}

# The directions the guides on `side` of `p` are laid out in.
dirs_of <- function(p, side = "right") {
  pk <- solved_plan(p, page = c(6, 4))$lay$legend_packs[[side]]
  vapply(pk$guides, function(g) g$dir, "")
}

test_that("the legend guides take a direction and check it", {
  expect_identical(
    guide_legend(direction = "horizontal")$direction,
    "horizontal"
  )
  expect_identical(
    guide_colourbar(direction = "vertical")$direction,
    "vertical"
  )
  expect_identical(guide_colorbar(direction = "vertical")$direction, "vertical")
  expect_identical(
    guide_coloursteps(direction = "horizontal")$direction,
    "horizontal"
  )
  expect_identical(guide_bins(direction = "horizontal")$direction, "horizontal")
  expect_null(guide_legend()$direction)
  expect_snapshot(error = TRUE, {
    guide_legend(direction = "up")
    guide_colourbar(direction = c("horizontal", "vertical"))
  })
})

test_that("a colour bar beside the panels runs right with direction = 'horizontal'", {
  vert <- bar_of(dir_base)
  expect_identical(vert$orientation, "v")
  p <- dir_base |> guides(color = guide_colourbar(direction = "horizontal"))
  bar <- bar_of(p)
  expect_identical(bar$orientation, "h")
  expect_gt(bar$w, bar$h)
  # (the shape legend beside it keeps the side's direction)
  expect_identical(dirs_of(p), c("horizontal", "vertical"))
})

test_that("a colour bar below the panels runs up with direction = 'vertical'", {
  p <- dir_base |> theme(legend.position = "bottom")
  expect_identical(bar_of(p)$orientation, "h")
  q <- p |> guides(color = guide_colourbar(direction = "vertical"))
  bar <- bar_of(q)
  expect_identical(bar$orientation, "v")
  expect_gt(bar$h, bar$w)
  expect_identical(dirs_of(q, "bottom"), c("vertical", "horizontal"))
})

test_that("theme(legend.direction = ) sets every legend's direction, a guide's own direction outranks it", {
  p <- dir_base |> theme(legend.direction = "horizontal")
  expect_identical(dirs_of(p), c("horizontal", "horizontal"))
  expect_identical(bar_of(p)$orientation, "h")
  q <- p |> guides(shape = guide_legend(direction = "vertical"))
  expect_identical(dirs_of(q), c("horizontal", "vertical"))
  r <- dir_base |>
    theme(legend.position = "top", legend.direction = "vertical")
  expect_identical(dirs_of(r, "top"), c("vertical", "vertical"))
  # an inside legend follows it too
  s <- dir_base |>
    theme(legend.position = "inside", legend.direction = "horizontal")
  expect_identical(bar_of(s)$orientation, "h")
})

test_that("theme(legend.direction = ) takes horizontal, vertical or NULL", {
  expect_no_error(theme(dir_base, legend.direction = NULL))
  expect_snapshot(error = TRUE, theme(dir_base, legend.direction = "up"))
})

test_that("a guide laid out across its row of legends sits at the row's top", {
  p <- dir_base |>
    theme(legend.position = "bottom") |>
    guides(color = guide_colourbar(direction = "vertical"))
  tx <- drawn_text(vellum::as_vellum_scene(p))
  top <- function(lab) tx$y0[tx$label == lab]
  expect_equal(top("hp"), top("factor(cyl)"), tolerance = 0.01)
  # and the row is as tall as the vertical bar's legend
  pk <- solved_plan(p, page = c(6, 4))$lay$legend_packs$bottom
  expect_equal(
    pk$sizes,
    vellumplot:::.guide_h_mm(pk$guides[[1]], pk$m),
    tolerance = 1e-6
  )
})

test_that("a guide laid out across its column of legends sits at the column's left", {
  p <- dir_base |> guides(color = guide_colourbar(direction = "horizontal"))
  tx <- drawn_text(vellum::as_vellum_scene(p))
  left <- function(lab) tx$x0[tx$label == lab]
  expect_equal(left("hp"), left("factor(cyl)"), tolerance = 0.01)
})

test_that("a colour bar's label.position is checked against its own direction", {
  # a side of the bar it was given is fine wherever the legend sits
  expect_no_error(vellum::as_vellum_scene(
    dir_base |>
      guides(
        color = guide_colourbar(
          direction = "horizontal",
          label.position = "top"
        )
      )
  ))
  expect_snapshot(error = TRUE, {
    vellum::as_vellum_scene(
      dir_base |>
        guides(
          color = guide_colourbar(
            direction = "horizontal",
            label.position = "left"
          )
        )
    )
    vellum::as_vellum_scene(
      dir_base |>
        theme(legend.direction = "horizontal") |>
        guides(color = guide_colourbar(label.position = "right"))
    )
  })
})

test_that("a horizontal guide beside the panels wraps its keys into rows and keeps the panel on the page", {
  # (ten keys: one row is wider than the legend may take, rows of five, as
  # it is judged, are not)
  lv <- paste("level", 1:10)
  d <- data.frame(x = 1:10, y = 1:10, f = factor(lv, levels = lv))
  p <- vplot(d, width = 8, height = 4) |>
    mark_point(x = x, y = y, colour = f) |>
    theme(legend.position = "left", legend.direction = "horizontal")
  s <- layout_scene(p)
  expect_length(scene_warnings(s), 0L)
  pan <- panels_of(p)[1, ]
  expect_lte(pan$px1, 8 * 96 + 0.01)
  pk <- solved_plan(p, page = c(8, 4))$lay$legend_packs$left
  expect_gt(pk$guides[[1]]$key_rows, 1L)
  # no wider than two thirds of the page inside its margins
  pm <- vellumplot:::.resolve_theme(p@theme)[["plot.margin"]]
  expect_lte(pk$width, 2 / 3 * (8 * 25.4 - pm[2] - pm[4]) + 0.01)
  # on the right, the legend keeps clear of the panel
  q <- p |> theme(legend.position = "right")
  tx <- drawn_text(vellum::as_vellum_scene(q))
  expect_gte(min(tx$x0[tx$label == "f"]), panels_of(q)[1, ]$px1)
})

test_that("a long horizontal legend beside the panels wraps rather than drops", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, colour = factor(paste("category", carb))) |>
    theme(legend.position = "left", legend.direction = "horizontal")
  s <- layout_scene(p)
  tx <- drawn_text(s)
  expect_true(all(paste("category", c(1, 2, 3, 4, 6, 8)) %in% tx$label))
  expect_lte(panels_of(p)[1, ]$px1, 6 * 96 + 0.01)
  expect_gte(panels_of(p)[1, ]$px0, max(tx$x1[grepl("category", tx$label)]))
})

# `p` at `w` x `h` inches: its first panel's box (px) and whether a legend
# was drawn, with the layout's warnings.
laid_out <- function(p, w, h) {
  p@width <- w
  p@height <- h
  s <- layout_scene(p)
  pn <- vellum::vl_scene_model(s)$panels
  list(
    panel = pn[pn$name == "panel-1-1", ],
    legend = any(pn$name == "legend"),
    warnings = scene_warnings(s)
  )
}

test_that("a wide horizontal legend beside the panels squeezes them, and goes when they have no room", {
  big <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, size = hp) |>
    scale_size(range = c(1, 8)) |>
    theme(legend.position = "left", legend.direction = "horizontal")
  # (kept from the width where its keys in one row take at most two thirds
  # of the width it shares with the panel)
  r <- laid_out(big, 10, 4)
  expect_true(r$legend)
  expect_lte(r$panel$px1, 10 * 96 + 0.01)
  for (side in c("left", "right")) {
    small <- vplot(mtcars) |>
      mark_point(x = wt, y = mpg, size = hp) |>
      theme(legend.position = side, legend.direction = "horizontal")
    # (on a short page it may go for its height first, with some fonts)
    r <- laid_out(small, 3, 2)
    expect_false(r$legend)
    expect_lte(r$panel$px1, 3 * 96 + 0.01)
  }
  # two keys with labels each wider than the page, on a tall page: only its
  # width can fail, on any font
  long <- data.frame(
    x = 1:2,
    y = 1:2,
    k = paste(c("first", "second"), strrep("a very long legend label ", 5))
  )
  for (side in c("left", "right")) {
    wide <- vplot(long) |>
      mark_point(x = x, y = y, color = k) |>
      theme(legend.position = side, legend.direction = "horizontal")
    r <- laid_out(wide, 3, 6)
    expect_false(r$legend)
    expect_match(r$warnings, "Not enough width", all = FALSE)
    expect_lte(r$panel$px1, 3 * 96 + 0.01)
  }
})

test_that("a tall vertical legend above or below the panels goes when its key columns do not fit", {
  d <- data.frame(x = 1:32, y = 1:32, k = factor(1:32))
  for (side in c("top", "bottom")) {
    p <- vplot(d) |>
      mark_point(x = x, y = y, color = k) |>
      theme(legend.position = side, legend.direction = "vertical")
    r <- laid_out(p, 3, 2)
    expect_false(r$legend)
    expect_gte(r$panel$py0, 0)
    expect_lte(r$panel$py1, 2 * 96 + 0.01)
  }
})
