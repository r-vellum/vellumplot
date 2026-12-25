# Colour bars (guide_colourbar(), guide_coloursteps()) drawn beside the
# panels and above or below them by one drawer each.

cbar_base <- vplot(pressure) |>
  mark_line(x = temperature, y = pressure, color = pressure)

# The y extent (px) of the bar's labels and of its gradient rect.
cbar_rows <- function(p) {
  s <- vellum::as_vellum_scene(p)
  tx <- drawn_text(s)
  lab <- tx[tx$label %in% c("200", "400", "600", "800") & tx$y0 > 300, ]
  svg <- vellum::vl_scene_svg(s)
  bar <- regmatches(svg, regexpr('<path d="[^"]*"[^>]*fill="url[^>]*>', svg))
  h <- as.numeric(sub('.*L0 ([0-9.]+) Z".*', "\\1", bar))
  y0 <- as.numeric(sub(".*matrix\\(1 0 0 1 [0-9.]+ ([0-9.]+)\\).*", "\\1", bar))
  list(lab = range(c(lab$y0, lab$y1)), bar = c(y0, y0 + h))
}

test_that("a horizontal colour bar puts its labels above it with label.position = 'top'", {
  p <- cbar_base |> theme(legend.position = "bottom")
  below <- cbar_rows(p)
  expect_gte(below$lab[1], below$bar[2] - 0.5)
  above <- cbar_rows(
    p |> guides(color = guide_colourbar(label.position = "top"))
  )
  expect_lte(above$lab[2], above$bar[1] + 0.5)
  # the label row and the bar swap places: the labels move up by the bar's
  # thickness, the bar down by the label row's height
  expect_equal(diff(above$bar), diff(below$bar))
  expect_equal(below$lab[1] - above$lab[1], diff(below$bar), tolerance = 0.01)
  expect_gt(above$bar[1], below$bar[1])
})

test_that("a horizontal stepped bar puts its labels above it with label.position = 'top'", {
  p <- cbar_base |>
    scale_color_binned() |>
    theme(legend.position = "bottom")
  y_of <- function(q) {
    tx <- drawn_text(vellum::as_vellum_scene(q))
    tx$y0[tx$label %in% c("200", "400", "600") & tx$y0 > 300]
  }
  below <- y_of(p |> guides(color = guide_coloursteps()))
  above <- y_of(p |> guides(color = guide_coloursteps(label.position = "top")))
  # (up by the bar's thickness)
  expect_equal(unique(round(below - above, 3)), round(6 * 96 / 25.4, 3))
})

test_that("a label.position across the bar's direction is an error, as in ggplot2", {
  expect_snapshot(error = TRUE, {
    vellum::as_vellum_scene(
      cbar_base |> guides(color = guide_colourbar(label.position = "top"))
    )
    vellum::as_vellum_scene(
      cbar_base |>
        theme(legend.position = "bottom") |>
        guides(color = guide_colourbar(label.position = "left"))
    )
    vellum::as_vellum_scene(
      cbar_base |>
        scale_color_binned() |>
        guides(color = guide_coloursteps(label.position = "bottom"))
    )
  })
  expect_error(
    vellum::as_vellum_scene(
      cbar_base |> guides(color = guide_colourbar(label.position = "top"))
    ),
    class = "vellumplot_error_label_position"
  )
  expect_error(guide_colourbar(label.position = "diagonal"), "label.position")
  # (unset, the side is the default of the bar's direction)
  expect_null(guide_colourbar()$label_position)
})

test_that("a horizontal colour bar with its labels on top ticks it from the top", {
  tick_ys <- function(p) {
    svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(p))
    d <- regmatches(
      svg,
      gregexpr('d="M[^"]*" fill="none" stroke="#ff0000"', svg)
    )[[1]]
    nums <- lapply(regmatches(d, gregexpr("[0-9.]+", d)), as.numeric)
    vapply(nums, function(v) c(v[2], v[4]), numeric(2))
  }
  p <- cbar_base |> theme(legend.position = "bottom")
  red <- function(pos) {
    guides(
      p,
      color = guide_colourbar(label.position = pos, ticks.colour = "red")
    )
  }
  top <- cbar_rows(red("top"))
  ty <- tick_ys(red("top"))
  # every tick starts on the bar's top edge and reaches down into it
  expect_gt(ncol(ty), 1L)
  expect_equal(
    unique(round(ty[1, ], 1)),
    round(top$bar[1], 1),
    tolerance = 0.01
  )
  expect_true(all(ty[2, ] > ty[1, ]))
  expect_true(all(ty[2, ] < top$bar[2]))
  # below, they reach up from its bottom edge
  bottom <- cbar_rows(red("bottom"))
  by <- tick_ys(red("bottom"))
  expect_equal(
    unique(round(by[1, ], 1)),
    round(bottom$bar[2], 1),
    tolerance = 0.01
  )
  expect_true(all(by[2, ] < by[1, ]))
})

test_that("a collected legend packs a label.position across its bars at the default side", {
  a <- cbar_base |>
    theme(legend.position = "bottom") |>
    guides(color = guide_colourbar(label.position = "top"))
  # (alone, the plot's horizontal bar takes it)
  expect_no_error(vellum::as_vellum_scene(a))
  b <- vplot(pressure) |>
    mark_point(x = temperature, y = pressure, color = pressure)
  # collected beside the cells, the bar is vertical: no error, default side
  expect_no_error(vellum::as_vellum_scene(concat(a, b)))
})

test_that("the label.position error names a guide's own position and suggests a direction", {
  expect_snapshot(error = TRUE, {
    vellum::as_vellum_scene(
      cbar_base |>
        theme(legend.position = "bottom") |>
        guides(
          color = guide_colourbar(label.position = "top", position = "right")
        )
    )
    vellum::as_vellum_scene(
      cbar_base |>
        theme(legend.position = "inside") |>
        guides(color = guide_colourbar(label.position = "bottom"))
    )
  })
})
