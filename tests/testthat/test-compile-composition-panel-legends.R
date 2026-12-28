# Per-panel legends (`position = "panel"`) of an aligned composition's
# faceted cells, laid out on the cells' share of the page.

pl_cell_df <- data.frame(
  x = 1:12,
  y = c(3, 1, 2, 5, 4, 6, 9, 7, 8, 2, 4, 6),
  g = rep(c("a", "b", "c", "d"), each = 3),
  k = c("p", "q", "r", "q", "s", "t", "u", "u", "v", "p", "p", "w")
)
# (one panel row, so the cell aligns with a plain plot beside it)
pl_cell_facets <- function() {
  vplot(pl_cell_df) |>
    mark_point(x = x, y = y, color = k) |>
    facet_wrap(~g, ncol = 4) |>
    resolve_scale(color = "independent")
}

# The narrowest panel of cell 1 (mm) and the names of the legends drawn.
pl_cell_drawn <- function(comp) {
  pn <- vellum::vl_scene_model(vellum::as_vellum_scene(comp))$panels
  cell <- pn[grepl("^cell-1-panel", pn$name), , drop = FALSE]
  list(
    panel_w = min(cell$x1 - cell$x0) / 96 * 25.4,
    legends = pn$name[grepl("legend", pn$name)]
  )
}

test_that("per-panel legends that would squeeze an aligned cell's panels are collected into its legend", {
  fp <- pl_cell_facets()
  q <- vplot(mtcars) |> mark_point(x = hp, y = qsec)
  comp <- hconcat(fp, q, guides = "keep", width = 6, height = 3)
  expect_true(all(.comp_cell_modes(comp) == "aligned"))
  expect_message(d <- pl_cell_drawn(comp), "Collecting the per-panel legends")
  expect_false(any(grepl("^cell-1-legend-panel", d$legends)))
  expect_true(any(grepl("^cell-1-legend", d$legends)))
  # on a page wide enough for them they stay beside their panels, which
  # keep the width a lone plot asks for
  wide <- hconcat(fp, q, guides = "keep", width = 14, height = 3)
  expect_no_message(d <- pl_cell_drawn(wide))
  expect_true(any(grepl("^cell-1-legend-panel", d$legends)))
  expect_gte(d$panel_w, vellumplot:::.PANEL_LEGEND_MIN_MM)
})

test_that("per-panel legends an aligned cell collects join the figure's legend when it collects", {
  fp <- pl_cell_facets()
  q <- vplot(mtcars) |> mark_point(x = hp, y = qsec, color = factor(cyl))
  comp <- hconcat(fp, q, width = 6, height = 3)
  expect_message(d <- pl_cell_drawn(comp), "Collecting the per-panel legends")
  expect_false(any(grepl("^cell-1-legend", d$legends)))
  expect_true("legend" %in% d$legends)
  # the figure's legend titles them by panel
  tx <- drawn_text(layout_scene(comp))
  expect_true(all(paste0("k (", c("a", "b", "c", "d"), ")") %in% tx$label))
})

test_that("per-panel legends an aligned cell collects are left out when the cell is still too small for them", {
  fp <- pl_cell_facets()
  q <- vplot(mtcars) |> mark_point(x = hp, y = qsec)
  for (pos in c("bottom", "right")) {
    for (guides in c("keep", "collect")) {
      info <- paste(pos, guides)
      s <- suppressMessages(layout_scene(hconcat(
        theme(fp, legend.position = pos),
        q,
        guides = guides,
        width = 3,
        height = 1.6
      )))
      tx <- drawn_text(s)
      expect_identical(
        tx$label[
          tx$ink_x0 < -0.5 |
            tx$ink_x1 > 3 * 96 + 0.5 |
            tx$ink_y0 < -0.5 |
            tx$ink_y1 > 1.6 * 96 + 0.5
        ],
        character(),
        label = info
      )
      # the collected legend goes, and the compile says so
      expect_false(any(grepl("^k \\(", tx$label)), label = info)
      expect_true(
        any(grepl("legend", scene_warnings(s), fixed = TRUE)),
        label = info
      )
    }
  }
})
