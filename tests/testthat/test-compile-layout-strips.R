# Facet strips of aspect-locked and polar layouts, whose panel width is
# known only once the grid is placed.

long_strip_facets <- function(w, h, coord) {
  d <- data.frame(
    x = c(letters[1:5], "alpha", "bravo", "charlie", "delta", "echo"),
    y = c(3, 5, 2, 4, 6),
    g = rep(
      c(
        "a rather long strip label for the short panel",
        "another long strip label, long labels"
      ),
      each = 5
    )
  )
  p <- vplot(d, width = w, height = h) |>
    mark_bar(x = x, y = y, stat = "identity")
  switch(
    coord,
    radial = p |>
      facet_wrap(~g, scales = "free_x") |>
      coord_radial(start = -pi / 3, end = pi / 3, inner_radius = 0.5),
    polar = p |> facet_wrap(~g, scales = "free_x") |> coord_polar(),
    fixed = p |> facet_wrap(~g) |> coord_fixed(),
    aspect = p |> facet_wrap(~g) |> theme(aspect.ratio = 1)
  )
}

test_that("polar and aspect-locked facets wrap long strip labels inside their strips and the page", {
  for (coord in c("radial", "polar", "fixed", "aspect")) {
    for (w in c(2.4, 3.6)) {
      s <- layout_scene(long_strip_facets(w, 4, coord))
      tx <- drawn_text(s)
      tx <- tx[grepl("long", tx$label), , drop = FALSE]
      info <- sprintf("%s at %g x 4 in", coord, w)
      expect_identical(nrow(tx), 2L, info = info)
      # each label's ink stays inside the strip that clips it ...
      expect_true(all(tx$ink_x0 >= tx$clip_x0 - 1), info = info)
      expect_true(all(tx$ink_x1 <= tx$clip_x1 + 1), info = info)
      # ... and on the page
      expect_length(off_page(s, w, 4), 0L)
      expect_true(all(tx$ink_x0 >= -1 & tx$ink_x1 <= w * 96 + 1), info = info)
    }
  }
})

test_that("taller wrapped strips leave a locked panel wide enough for the wrap", {
  # A panel short of height narrows as its strips grow; the labels wrap to
  # the column the final layout gives them, or keep one line, never wider.
  cases <- list(
    list(p = long_strip_facets(2.4, 2.6, "radial"), page = c(2.4, 2.6)),
    list(p = long_strip_facets(2.4, 3, "radial"), page = c(2.4, 3)),
    list(
      p = long_strip_facets(2.4, 4, "radial"),
      page = c(2.4, 4),
      wraps = TRUE
    )
  )
  for (h in c(2.4, 2.6, 2.8, 3.2)) {
    tall <- long_strip_facets(3, h, "fixed")
    tall@coord@ratio <- 3
    cases <- c(cases, list(list(p = tall, page = c(3, h))))
  }
  for (cs in cases) {
    lay <- solved_plan(cs$p)$lay
    wrap <- lay$strip_wrap_mm
    pm <- vellumplot:::.lay_panel_mm(lay, cs$page, plot_theme(cs$p))
    per_null <- attr(pm, "per_null")[["w"]]
    col_mm <- min(vapply(
      lay$panel_col,
      function(k) vellumplot:::.null_weight(lay$widths[k]),
      numeric(1)
    )) *
      per_null
    info <- sprintf("%s at %g x %g in", cs$p@coord@kind, cs$page[1], cs$page[2])
    # (strips too tall for their share of a short page stay on one line)
    if (isTRUE(cs$wraps)) {
      expect_true(is.finite(wrap), info = info)
    }
    if (is.finite(wrap)) {
      expect_true(wrap <= col_mm + 0.01, info = info)
    }
  }
})

test_that("strips of a locked layout keep one line when their labels fit", {
  p <- vplot(mtcars, width = 4, height = 4) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~cyl) |>
    coord_fixed()
  expect_true(is.na(solved_plan(p)$lay$strip_wrap_mm))
})
