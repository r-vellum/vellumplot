# Y-axis titles of composition cells stacked in a column: which are kept,
# and that the kept ones keep clear of each other and of the tick labels.

ytitle_word <- "Fuelconsumption"

ytitle_cell <- function(title) {
  vplot(mtcars) |> mark_point(x = wt, y = mpg) |> labs(y = title, x = NULL)
}

# The ink boxes (px) of the drawn y titles `labels` of scene `s`, top to
# bottom.
ytitle_boxes <- function(s, labels = ytitle_word) {
  tx <- drawn_text(s)
  tx <- tx[tx$label %in% labels, , drop = FALSE]
  tx[order(tx$y0), , drop = FALSE]
}

# Do the drawn y titles of scene `s` keep clear of each other and of every
# other drawn text, tick labels included?
ytitles_clear <- function(s, labels = ytitle_word) {
  tt <- ytitle_boxes(s, labels)
  tx <- drawn_text(s)
  hits <- vapply(
    seq_len(nrow(tt)),
    function(i) {
      o <- tx[-which(tx$x0 == tt$x0[i] & tx$y0 == tt$y0[i])[1], , drop = FALSE]
      sum(
        o$x0 < tt$x1[i] - 0.5 &
          o$x1 > tt$x0[i] + 0.5 &
          o$y0 < tt$y1[i] - 0.5 &
          o$y1 > tt$y0[i] + 0.5
      )
    },
    0
  )
  all(hits == 0)
}

test_that("a long column of stacked y titles keeps every title that fits beside the others", {
  column <- function(n, h) {
    cells <- lapply(seq_len(n), function(i) ytitle_cell(ytitle_word))
    do.call(vconcat, c(cells, list(width = 4, height = h)))
  }
  # (dropped front to back, each of these keeps a single title, though
  # every other one fits)
  for (k in list(c(4, 4), c(5, 4), c(5, 5))) {
    s <- layout_scene(column(k[1], k[2]))
    info <- paste(k, collapse = " x ")
    expect_gte(nrow(ytitle_boxes(s)), 2L, label = paste("titles kept at", info))
    expect_true(ytitles_clear(s), info = info)
    expect_identical(off_page(s, 4, k[2]), character(), info = info)
  }
  # titles that fit beside their own panels are all kept
  s <- layout_scene(column(4, 6))
  expect_identical(nrow(ytitle_boxes(s)), 4L)
  expect_true(ytitles_clear(s))
})

test_that("y titles stacked across nested compositions keep clear of each other and of the tick labels", {
  a <- function() ytitle_cell(ytitle_word)
  cases <- list(
    two_levels = function(h) {
      vconcat(vconcat(a(), a()), a(), width = 4, height = h)
    },
    nested_below = function(h) {
      vconcat(a(), vconcat(a(), a()), width = 4, height = h)
    },
    three_levels = function(h) {
      vconcat(vconcat(vconcat(a(), a()), a()), a(), width = 4, height = h)
    },
    two_nests = function(h) {
      vconcat(vconcat(a(), a()), vconcat(a(), a()), width = 4, height = h)
    },
    # (a nested column beside a flat one)
    mixed = function(h) {
      hconcat(
        vconcat(vconcat(a(), a()), a()),
        vconcat(a(), a(), a()),
        width = 6,
        height = h
      )
    },
    # (an untitled cell under a nested composition: its tick labels sit
    # where a title track would be)
    untitled_below = function(h) {
      vconcat(vconcat(a(), a()), ytitle_cell(NULL), width = 4, height = h)
    }
  )
  for (nm in names(cases)) {
    for (h in c(2.6, 3, 4)) {
      s <- layout_scene(cases[[nm]](h))
      info <- paste(nm, h)
      w <- if (nm == "mixed") 6 else 4
      expect_true(ytitles_clear(s), info = info)
      expect_identical(off_page(s, w, h), character(), info = info)
    }
  }
  # (no title at all would count as clear: on a page with room each keeps
  # titles)
  keeps <- list(
    two_levels = c(4, 2L),
    nested_below = c(4, 2L),
    three_levels = c(4, 1L),
    two_nests = c(4.4, 2L),
    mixed = c(4, 2L),
    untitled_below = c(5, 1L)
  )
  for (nm in names(keeps)) {
    k <- keeps[[nm]]
    s <- layout_scene(cases[[nm]](k[[1]]))
    expect_gte(
      nrow(ytitle_boxes(s)),
      k[[2]],
      label = paste("titles kept in", nm, "at", k[[1]])
    )
    expect_true(ytitles_clear(s), info = nm)
  }
  # on a tall page every title fits beside its own panels and is kept
  s <- layout_scene(cases$two_levels(8))
  expect_identical(nrow(ytitle_boxes(s)), 3L)
  expect_true(ytitles_clear(s))
})
