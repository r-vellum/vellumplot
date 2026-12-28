# Legends an aligned composition's cells keep for themselves
# (`guides = "keep"`), laid out on the cells' share of the page.

# Pairs of drawn text boxes (px) whose ink overlaps.
ink_overlaps <- function(tx) {
  n <- nrow(tx)
  hits <- 0L
  for (i in seq_len(n)) {
    for (j in seq_len(n)) {
      if (
        i < j &&
          tx$ink_x0[i] < tx$ink_x1[j] - 0.5 &&
          tx$ink_x0[j] < tx$ink_x1[i] - 0.5 &&
          tx$ink_y0[i] < tx$ink_y1[j] - 0.5 &&
          tx$ink_y0[j] < tx$ink_y1[i] - 0.5
      ) {
        hits <- hits + 1L
      }
    }
  }
  hits
}

test_that("a kept legend above or below a cell wraps its keys to the cell's width", {
  df <- data.frame(
    x = 1:16,
    y = 1:16,
    g = rep(paste0("level", letters[1:8]), 2)
  )
  p <- vplot(df) |> mark_point(x = x, y = y, color = g)
  for (pos in c("bottom", "top")) {
    q <- theme(p, legend.position = pos)
    for (n in 2:3) {
      for (w in c(3, 4.5, 6, 8)) {
        info <- paste(pos, n, w)
        s <- layout_scene(do.call(
          hconcat,
          c(rep(list(q), n), list(guides = "keep", width = w, height = 3.2))
        ))
        tx <- drawn_text(s)
        expect_identical(
          tx$label[tx$ink_x0 < -0.5 | tx$ink_x1 > w * 96 + 0.5],
          character(),
          label = info
        )
        keys <- tx[startsWith(tx$label, "level"), , drop = FALSE]
        expect_identical(ink_overlaps(keys), 0L, label = info)
        # every cell keeps its legend, or each one goes and the compile
        # says so
        if (nrow(keys) == 0L) {
          expect_true(
            any(grepl("legends", scene_warnings(s), fixed = TRUE)),
            label = info
          )
        } else {
          expect_identical(nrow(keys), 8L * n, label = info)
        }
      }
    }
  }
  # (a cell as wide as a lone plot that keeps its legend keeps it too)
  s <- layout_scene(hconcat(
    theme(p, legend.position = "bottom"),
    theme(p, legend.position = "bottom"),
    guides = "keep",
    width = 8,
    height = 3.2
  ))
  expect_identical(sum(startsWith(drawn_text(s)$label, "level")), 16L)
})
