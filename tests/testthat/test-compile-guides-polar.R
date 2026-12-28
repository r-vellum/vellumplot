# The axes of polar panels: the radius labels along a partial arc's start
# spoke and the angle labels around the rim, on small panels.

polar_gauge <- function(width, height = width, kind = "gauge") {
  d <- data.frame(
    x = c("alpha", "bravo", "charlie", "delta", "echo"),
    y = c(3, 5, 2, 4, 6)
  )
  p <- vplot(d, width = width, height = height) |>
    mark_bar(x = x, y = y, stat = "identity")
  switch(
    kind,
    gauge = coord_radial(p, start = -pi / 3, end = pi / 3, inner_radius = 0.5),
    half = coord_radial(p, start = -pi / 2, end = pi / 2),
    full = coord_polar(p)
  )
}

# Does scene `s` leave its polar labels out, its panel too small for them?
# (where that happens depends on the platform's fonts)
polar_labels_gone <- function(s) {
  any(grepl("left out.*angle", scene_warnings(s)))
}

polar_labels <- function(s) {
  tx <- drawn_text(s)
  radius <- grepl("^[0-9]+$", tx$label)
  list(radius = tx[radius, , drop = FALSE], angle = tx[!radius, , drop = FALSE])
}

test_that("a partial arc keeps its radius labels inside its panel", {
  for (kind in c("gauge", "half")) {
    for (w in c(1.2, 1.6, 2, 2.6, 4)) {
      s <- layout_scene(polar_gauge(w, kind = kind))
      info <- sprintf("%s at %g in", kind, w)
      if (polar_labels_gone(s)) {
        next
      }
      r <- polar_labels(s)$radius
      expect_true(nrow(r) > 0L, info = info)
      # each label's ink lies inside the panel that clips it
      expect_true(all(r$ink_x0 >= r$clip_x0 - 0.5), info = info)
      expect_true(all(r$ink_x1 <= r$clip_x1 + 0.5), info = info)
      expect_true(all(r$ink_y0 >= r$clip_y0 - 0.5), info = info)
      expect_true(all(r$ink_y1 <= r$clip_y1 + 0.5), info = info)
    }
  }
})

test_that("a partial arc's box takes in its radius labels and keeps its rim", {
  # the layout shapes the panel to the box around the arc and the labels'
  # reach, and the labels drawn on that box reach no further
  plan <- solved_plan(polar_gauge(1.6))
  reach <- plan$lay$polar_reach
  expect_false(is.null(reach))
  bb <- vellumplot:::.polar_bbox(plan$co, plan$lay$polar_rmax, reach)
  bb0 <- vellumplot:::.polar_bbox(plan$co, plan$lay$polar_rmax)
  expect_lt(bb$y[1], bb0$y[1])
  # a full turn draws its radius labels up the top spoke, inside the disc
  full <- solved_plan(polar_gauge(1.6, kind = "full"))
  expect_null(full$lay$polar_reach)
})

test_that("a small polar panel thins angle labels that would overlap", {
  overlaps <- function(a) {
    n <- nrow(a)
    hit <- 0L
    if (n < 2L) {
      return(hit)
    }
    for (i in seq_len(n - 1L)) {
      for (j in seq(i + 1L, n)) {
        ox <- min(a$ink_x1[c(i, j)]) - max(a$ink_x0[c(i, j)])
        oy <- min(a$ink_y1[c(i, j)]) - max(a$ink_y0[c(i, j)])
        hit <- hit + (ox > 0.5 && oy > 0.5)
      }
    }
    hit
  }
  for (kind in c("gauge", "half")) {
    for (w in c(1.2, 1.4, 1.6, 2)) {
      s <- layout_scene(polar_gauge(w, kind = kind))
      info <- sprintf("%s at %g in", kind, w)
      if (polar_labels_gone(s)) {
        next
      }
      a <- polar_labels(s)$angle
      expect_identical(overlaps(a), 0L, info = info)
      # the first and last labels are kept first, as on a Cartesian axis
      expect_true(all(c("alpha", "echo") %in% a$label), info = info)
    }
  }
  # with room for them every label is drawn
  a <- polar_labels(layout_scene(polar_gauge(4)))$angle
  expect_setequal(a$label, c("alpha", "bravo", "charlie", "delta", "echo"))
})

test_that("radius labels along a level spoke thin by their width", {
  # with theta on y the start spoke of a half circle lies level, so the
  # labels stand side by side along it
  d <- data.frame(
    x = c("alpha", "bravo", "charlie", "delta", "echo"),
    y = c(3, 5, 2, 4, 6)
  )
  for (w in c(1.6, 2.4, 4)) {
    p <- vplot(d, width = w, height = w) |>
      mark_bar(x = x, y = y, stat = "identity") |>
      coord_radial(theta = "y", start = -pi / 2, end = pi / 2)
    s <- layout_scene(p)
    info <- sprintf("%g in", w)
    if (polar_labels_gone(s)) {
      next
    }
    tx <- drawn_text(s)
    r <- tx[tx$label %in% c("alpha", "bravo", "charlie", "delta", "echo"), ]
    expect_true(nrow(r) > 1L, info = info)
    r <- r[order(r$ink_x0), ]
    expect_true(all(r$ink_x0[-1] >= r$ink_x1[-nrow(r)] - 0.5), info = info)
  }
})
