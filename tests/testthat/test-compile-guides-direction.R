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
