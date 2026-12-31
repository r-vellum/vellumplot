# Rotated x labels, wrapping composition bands, wrapped collected legends,
# side legends clear of the title bands, equal independent cells, long y
# titles, collapsed aspect-locked panels and polar angle labels.

lb_words <- paste0("Pneu mono ultra ", letters[1:8], " volcano sis")
lb_bars <- function(width = 6, height = 4) {
  d <- data.frame(k = factor(lb_words, levels = lb_words), v = 1:8)
  vplot(d, width = width, height = height) |> mark_bar(x = k, y = v)
}

test_that("a rotated box's reach above and below its anchor", {
  b <- c(w = 40, h = 4)
  # 90 degrees, end at the anchor, top at the anchor: hangs below it
  d <- .rot_label_drop(b, 90, c("right", "top"))
  expect_equal(d[["top"]], 0)
  expect_equal(d[["bottom"]], 40)
  expect_equal(d[["h"]], 40)
  # anchored at its start, it reaches above
  d <- .rot_label_drop(b, 90, c("left", "top"))
  expect_equal(d[["top"]], 40)
  expect_equal(d[["bottom"]], 0)
  # 45 degrees: the box's height is w sin + h cos
  d <- .rot_label_drop(b, 45, c("right", "top"))
  expect_equal(d[["h"]], (40 + 4) * sin(pi / 4))
  expect_equal(d[["top"]], 0)
})

test_that("long rotated x labels hang from the ticks, clear of the x title", {
  for (el in list(
    element_text(angle = 90, hjust = 1),
    element_text(angle = 45, hjust = 1),
    element_text(angle = 90, hjust = 1, vjust = 0.5)
  )) {
    s <- layout_scene(lb_bars() |> theme(axis.text.x = el) |> labs(x = "Xname"))
    tx <- drawn_text(s)
    lab <- tx[grepl("ultra", tx$label), ]
    title <- tx[tx$label == "Xname", ]
    pan <- scene_panels(s)
    bottom <- pan$py1[pan$name == "panel-1-1"]
    # the labels start just below the panel's ticks (1.5 mm and a 0.7 mm
    # gap: 8.3 px), where unrotated ones do, and end above the title
    expect_lt(min(lab$y0) - bottom, 9)
    expect_lte(max(lab$y1), min(title$y0) + 0.5)
    # and stay on the page
    expect_gte(min(lab$x0), -0.5)
  }
  # unrotated labels are unchanged by the rotated placement
  s0 <- layout_scene(lb_bars() |> labs(x = "Xname"))
  tx <- drawn_text(s0)
  pan <- scene_panels(s0)
  expect_lt(
    min(tx$y0[grepl("ultra", tx$label)]) - pan$py1[pan$name == "panel-1-1"],
    9
  )
})

test_that("rotated secondary x labels sit on the panel", {
  p <- lb_bars() |>
    theme(axis.text.x = element_text(angle = 90, hjust = 0)) |>
    mark_point(x = k, y = v)
  lab <- function(b) paste("a long tick label", b)
  q <- vplot(mtcars, width = 6, height = 4) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(labels = lab, sec.axis = dup_axis(labels = lab)) |>
    theme(axis.text.x = element_text(angle = 90))
  s <- layout_scene(q)
  tx <- drawn_text(s)
  pan <- scene_panels(s)
  top <- pan$py0[pan$name == "panel-1-1"]
  above <- tx[grepl("long tick", tx$label) & tx$y1 <= top + 0.5, ]
  expect_gt(nrow(above), 0L)
  # the top labels end just above the panel's ticks
  expect_lt(top - max(above$y1), 9)
  expect_gte(min(above$y0), -0.5)
})

test_that("composition figure bands and cell titles wrap to their width", {
  lt <- "A very long figure title that cannot fit on one line of this narrow figure"
  pq <- vplot(mtcars) |> mark_point(x = hp, y = qsec)
  pt <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  widths <- list()
  real <- .draw_band
  local_mocked_bindings(
    .draw_band = function(scene, row, ncol, text, el, default_hjust, ...) {
      widths[[length(widths) + 1L]] <<- list(text = text, ...)
      real(scene, row, ncol, text, el, default_hjust, ...)
    }
  )
  # aligned and independent figure bands, each 3 in wide: they wrap to the
  # figure less its margins
  m <- rep_len(.resolve_theme(.theme_default())[["plot.margin"]], 4L)
  inner <- 3 * 25.4 - m[2] - m[4]
  for (comp in list(
    hconcat(pt, pq, width = 3, height = 3),
    concat(pt, pq, design = list(area(1, 1), area(1, 2)), width = 3, height = 3)
  )) {
    widths <- list()
    layout_scene(compose_annotation(comp, title = lt, caption = "a caption"))
    bw <- widths[[which(vapply(widths, `[[`, "", "text") == lt)]][[2]]
    expect_equal(bw, inner, tolerance = 1e-6)
  }
  # a cell's own title wraps to its column, narrower than the figure
  widths <- list()
  layout_scene(hconcat(pt |> labs(title = lt), pq, width = 4.5, height = 3))
  bw <- widths[[which(vapply(widths, `[[`, "", "text") == lt)]][[2]]
  expect_true(is.finite(bw))
  expect_lt(bw, inner * 4.5 / 3 / 2 + 10)
})

test_that("leaving out a long y title keeps the secondary axis's title", {
  p <- vplot(mtcars, width = 3.72, height = 1.52) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(sec.axis = sec_axis(~ . * 2, name = "SECNAME")) |>
    labs(y = "Fuel economy in miles per US gallon")
  s <- layout_scene(p)
  expect_match(attr(s, "warnings"), "left out the y-axis title\\.")
  tx <- drawn_text(s)$label
  expect_true("SECNAME" %in% tx)
  expect_false(any(grepl("Fuel economy", tx)))
  # in an aligned composition only that cell's title goes, and the warning
  # names one title
  q <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  s <- layout_scene(concat(p, q, ncol = 2, width = 5.72, height = 1.52))
  expect_match(attr(s, "warnings"), "left out the cell y-axis title\\.")
  tx <- drawn_text(s)$label
  expect_true(all(c("SECNAME", "mpg") %in% tx))
  expect_false(any(grepl("Fuel economy", tx)))
})

test_that("a y title longer than the panels wraps or is left out", {
  # two lines fit: it wraps to the panel height
  p <- cars_by_cyl() |> labs(y = "miles per gallon of fuel")
  p@width <- 3.72
  p@height <- 1.92
  r <- layout_warnings(solved_plan(p))
  expect_true(is.finite(r$value$lay$ytitle_wrap_mm))
  expect_length(r$warnings, 0L)
  s <- layout_scene(p)
  tx <- drawn_text(s)
  yt <- tx[grepl("gallon", tx$label), ]
  pan <- scene_panels(s)
  pn <- pan[pan$name == "panel-1-1", ]
  expect_gte(min(yt$y0), pn$py0 - 0.5)
  expect_lte(max(yt$y1), pn$py1 + 0.5)
  # far too long: left out, and said so
  q <- cars_by_cyl() |>
    labs(y = "a very long y axis title that is longer than the panel")
  q@width <- 3.72
  q@height <- 1.32
  w <- layout_warnings(solved_plan(q))$warnings
  expect_match(w, "left out the y-axis title", all = FALSE)
  expect_match(w, "Not enough height", all = FALSE)
  # in an aligned composition only the cell whose title is too long loses it
  comp <- vconcat(
    cars_by_cyl() |> labs(title = "TA"),
    vplot(mtcars) |>
      mark_point(x = hp, y = qsec) |>
      labs(title = "TB", y = "a much longer y title"),
    width = 5.72,
    height = 2.44
  )
  s <- layout_scene(comp)
  tx <- drawn_text(s)
  expect_true("mpg" %in% tx$label)
  expect_false("a much longer y title" %in% tx$label)
  expect_match(attr(s, "warnings"), "y-axis title", all = FALSE)
  # a title that fits is left alone
  ok <- cars_by_cyl()
  ok@width <- 5
  ok@height <- 4
  expect_true(is.na(solved_plan(ok)$lay$ytitle_wrap_mm))
})

test_that("a y title with a word longer than the panels is left out rather than run off the page", {
  # wrapped to the panels' height, a word longer than that keeps its line
  # and runs past both ends of the panels: on a short plot, off the page
  short_plot <- function(w, h, title) {
    p <- vplot(mtcars, width = w, height = h) |>
      mark_point(x = wt, y = mpg) |>
      labs(y = title, caption = "A caption")
    layout_scene(p)
  }
  ink_on_page <- function(s, w, h) {
    tx <- drawn_text(s)
    all(tx$x0 >= 0 & tx$y0 >= 0 & tx$x1 <= w * 96 & tx$y1 <= h * 96)
  }
  for (title in c("Miles\nper\ngallon", "Miles per gallon")) {
    expect_true(ink_on_page(short_plot(4, 1, title), 4, 1))
  }
  # a word far longer than the panels and the rows around them goes, said so
  s <- short_plot(4, 1, "Supercalifragilistic")
  expect_true(ink_on_page(s, 4, 1))
  expect_false("Supercalifragilistic" %in% drawn_text(s)$label)
  expect_match(scene_warnings(s), "left out .*y-axis title", all = FALSE)
  # one that runs past the panels but stays on the page is kept
  s <- short_plot(4, 1.3, "mpg")
  expect_true("mpg" %in% drawn_text(s)$label)
  # the title's own margins are room it may reach into
  s <- layout_scene(
    vplot(mtcars, width = 4, height = 1.4) |>
      mark_point(x = wt, y = mpg) |>
      labs(y = "mmmmmQ") |>
      theme(axis.title.y = element_text(margin = c(8, 2, 0, 0)))
  )
  expect_true(ink_on_page(s, 4, 1.4))
  expect_true("mmmmmQ" %in% drawn_text(s)$label)
  # on a taller plot the title fits its panels and stays
  s <- short_plot(4, 3, "Miles\nper\ngallon")
  expect_true(ink_on_page(s, 4, 3))
  yt <- drawn_text(s)
  yt <- yt[grepl("gallon", yt$label), ]
  expect_equal(nrow(yt), 1L)
  pn <- scene_panel(s, "panel-1-1")
  expect_gte(yt$y0, pn$py0 - 0.5)
  expect_lte(yt$y1, pn$py1 + 0.5)
  expect_length(scene_warnings(s), 0L)
  # a title whose words fit its wrap still wraps
  p <- cars_by_cyl() |> labs(y = "miles per gallon of fuel")
  p@width <- 3.72
  p@height <- 1.92
  expect_true(is.finite(solved_plan(p)$lay$ytitle_wrap_mm))
})

test_that("a composition cell's y title with a word longer than its reach is left out rather than run off the page", {
  long <- "Supercalifragilisticexpialidocious"
  cp <- function(title, ...) {
    vplot(transform(mtcars, fcyl = factor(cyl))) |>
      mark_point(x = wt, y = mpg, ...) |>
      labs(y = title, caption = "A caption")
  }
  cases <- list(
    hconcat = list(hconcat(cp(long), cp("b"), width = 6, height = 1), 6, 1),
    vconcat = list(vconcat(cp("b"), cp(long), width = 4, height = 2), 4, 2),
    spanning = list(
      concat(
        cp(long),
        cp("b"),
        cp("b"),
        design = "AB\nAC",
        width = 6,
        height = 1.2
      ),
      6,
      1.2
    ),
    marginal = list(
      hconcat(add_marginal(cp(long)), cp("b"), width = 6, height = 1.2),
      6,
      1.2
    ),
    side_legend = list(
      hconcat(cp(long, color = fcyl), cp("b"), width = 6, height = 1),
      6,
      1
    )
  )
  for (nm in names(cases)) {
    k <- cases[[nm]]
    s <- layout_scene(k[[1]])
    expect_identical(off_page(s, k[[2]], k[[3]]), character(), info = nm)
    expect_false(long %in% drawn_text(s)$label, info = nm)
    # said so, as for a lone plot
    expect_match(
      scene_warnings(s),
      "left\\s+out[\\s\\S]*y-axis\\s+title",
      perl = TRUE,
      all = FALSE,
      info = nm
    )
  }
  # nested: the nested cell reaches to the page's edges too, so an
  # overlong word goes as in a flat composition
  s <- layout_scene(vconcat(
    cp("b"),
    hconcat(cp("b"), cp(long)),
    width = 6,
    height = 1.5
  ))
  expect_identical(off_page(s, 6, 1.5), character())
  expect_false(long %in% drawn_text(s)$label)
  # a short title that runs past the panels but stays on the page is kept
  s <- layout_scene(hconcat(cp("mpg"), cp("b"), width = 6, height = 1))
  expect_true("mpg" %in% drawn_text(s)$label)
  expect_identical(off_page(s, 6, 1), character())
  # and so is one in a nested composition, which may reach past its block
  # as far as the page's edges
  nested <- list(
    list(
      hconcat(cp("a"), vconcat(cp("b"), cp("mpg")), width = 6, height = 0.8),
      "mpg"
    ),
    list(
      vconcat(
        cp("a"),
        hconcat(cp("b"), cp("Fuelconsumption")),
        width = 6,
        height = 3
      ),
      "Fuelconsumption"
    )
  )
  for (k in nested) {
    s <- layout_scene(k[[1]])
    expect_true(k[[2]] %in% drawn_text(s)$label, info = k[[2]])
    expect_identical(
      off_page(s, k[[1]]@width, k[[1]]@height),
      character(),
      info = k[[2]]
    )
  }
})

test_that("y titles of cells stacked in a column share the height between them", {
  word <- "Fuelconsumption"
  cp <- function(title) {
    vplot(mtcars) |> mark_point(x = wt, y = mpg) |> labs(y = title, x = NULL)
  }
  # the ink boxes of the drawn y titles of scene `s`, top to bottom
  y_titles <- function(s, labels = word) {
    tx <- drawn_text(s)
    tx <- tx[tx$label %in% labels, , drop = FALSE]
    tx[order(tx$y0), , drop = FALSE]
  }
  apart <- function(tx) {
    n <- nrow(tx)
    n < 2L || all(tx$y0[-1] >= tx$y1[-n] - 0.5)
  }
  cases <- list(
    three = list(
      vconcat(cp(word), cp(word), cp(word), width = 4, height = 3),
      4,
      3
    ),
    two_short = list(vconcat(cp(word), cp(word), width = 4, height = 2), 4, 2),
    # (A over C in the first column, B spanning both rows beside them)
    spanning = list(
      concat(
        cp(word),
        cp("b"),
        cp(word),
        design = "AB\nCB",
        width = 6,
        height = 2.5
      ),
      6,
      2.5
    ),
    marginal = list(
      vconcat(add_marginal(cp(word)), cp(word), width = 4, height = 2.5),
      4,
      2.5
    ),
    nested_beside = list(
      hconcat(
        vconcat(cp(word), cp(word), cp(word)),
        cp("b"),
        width = 6,
        height = 3
      ),
      6,
      3
    ),
    # a nested composition above or below a cell: its titles and the
    # cell's share the height between them too
    nested_above = list(
      vconcat(vconcat(cp(word), cp(word)), cp(word), width = 4, height = 3),
      4,
      3
    ),
    nested_below = list(
      vconcat(cp(word), vconcat(cp(word), cp(word)), width = 4, height = 3),
      4,
      3
    )
  )
  for (nm in names(cases)) {
    k <- cases[[nm]]
    s <- layout_scene(k[[1]])
    expect_true(apart(y_titles(s)), info = nm)
    expect_identical(off_page(s, k[[2]], k[[3]]), character(), info = nm)
  }
  # a title that runs past its panels, alone in its column, still reaches
  # as far as the page's edges
  for (h in c(2, 2.5)) {
    s <- layout_scene(vconcat(cp(NULL), cp(word), width = 4, height = h))
    lone <- y_titles(s)
    expect_identical(nrow(lone), 1L)
    expect_identical(off_page(s, 4, h), character())
    expect_lt(lone$y0, drawn_cell(drawn_panels(s), 2)[["t"]])
  }
  # and so does one beside a nested composition whose plots draw no y title
  s <- layout_scene(vconcat(
    vconcat(cp(NULL), cp(NULL)),
    cp(word),
    width = 4,
    height = 2.5
  ))
  expect_identical(nrow(y_titles(s)), 1L)
  # a title left out bounds no other: of three stacked titles too long for
  # a short page, the top one, which nothing else reaches, is kept
  for (h in c(2.1, 2.2)) {
    s <- layout_scene(vconcat(
      cp(word),
      cp(word),
      cp(word),
      width = 4,
      height = h
    ))
    expect_identical(nrow(y_titles(s)), 1L, info = h)
    expect_identical(off_page(s, 4, h), character(), info = h)
  }
  # a short title beside its own panels leaves the height between the
  # cells to its neighbour, whose long word needs more than half of it
  s <- layout_scene(vconcat(cp("mpg"), cp(word), width = 4, height = 2.2))
  both <- y_titles(s, c("mpg", word))
  expect_identical(sort(both$label), sort(c("mpg", word)))
  expect_true(apart(both))
  # titles of a nested composition above a cell whose title fits beside
  # its own panels keep the room the cell does not need (more than half
  # the height between them)
  s <- layout_scene(vconcat(
    vconcat(cp(word), cp(word)),
    cp(word),
    width = 4,
    height = 4.5
  ))
  expect_identical(nrow(y_titles(s)), 2L)
  expect_true(apart(y_titles(s)))
  # titles that fit beside their own panels are all kept
  s <- layout_scene(vconcat(
    cp(word),
    cp(word),
    cp(word),
    width = 4,
    height = 6
  ))
  expect_identical(nrow(y_titles(s)), 3L)
  expect_true(apart(y_titles(s)))
})

test_that("an aspect-locked panel that would collapse frees rows or warns", {
  # the extent of an aspect-locked panel follows the binding direction
  tk <- data.frame(
    id = c("axis", "panel-col", "title", "panel-row"),
    dir = c("col", "col", "row", "row"),
    index = c(1L, 2L, 1L, 2L),
    mm = c(10, NA, 30, NA),
    null = c(0, 1, 0, 6)
  )
  free <- .panel_extent(tk, c(w = 100, h = 40))
  expect_equal(free[["w"]], 90)
  expect_equal(free[["h"]], 10)
  attr(tk, "respect") <- TRUE
  locked <- .panel_extent(tk, c(w = 100, h = 40))
  # one null is 10/6 mm down: the panel is 10/6 mm wide
  expect_equal(locked[["h"]], 10 / 6)
  expect_true(.panel_short(locked[["h"]]))
  expect_false(.panel_short(locked[["w"]]))
  p <- cars_by_cyl() |> coord_fixed() |> labs(title = "T")
  p@width <- 4.72
  p@height <- 1.12
  w <- layout_warnings(solved_plan(p))$warnings
  expect_match(w, "Not enough height", all = FALSE)
  expect_match(w, "almost no room", all = FALSE)
  # a roomy coord_fixed plot drops nothing
  q <- cars_by_cyl() |> coord_fixed()
  q@width <- 5
  q@height <- 5
  expect_length(layout_warnings(solved_plan(q))$warnings, 0L)
})

test_that("polar angle labels get room on a small panel, or go", {
  co <- CoordSpec(kind = "polar", theta = "x")
  b <- .build_panels(vplot(mtcars) |> mark_point(x = hp, y = qsec))
  rt <- .resolve_theme(.theme_default())
  big <- .polar_ctx(co, b$scales$x, b$scales$y, rt, c(w = 80, h = 80))
  expect_identical(c(big$rmax, big$rlab), c(0.8, 0.92))
  small <- .polar_ctx(co, b$scales$x, b$scales$y, rt, c(w = 25, h = 25))
  expect_lt(small$rlab, 0.92)
  expect_lt(small$rmax, small$rlab)
  expect_false(small$rim_drop)
  expect_true(
    .polar_ctx(co, b$scales$x, b$scales$y, rt, c(w = 10, h = 10))$rim_drop
  )
  # the labels keep inside the panel: a plot drawn as a 40 x 40 mm mark
  host <- vplot(mtcars, width = 6, height = 4) |>
    mark_point(x = wt, y = mpg) |>
    annotate(
      "grob",
      x = 3.5,
      y = 27,
      grob = vplot(mtcars) |> mark_point(x = hp, y = qsec) |> coord_polar(),
      width = 40,
      height = 40
    )
  s <- layout_scene(host)
  tx <- drawn_text(s)
  t100 <- tx[tx$label == "100", ]
  expect_gt(nrow(t100), 0L)
  expect_true(all(t100$x1 <= t100$clip_x1 + 0.5))
  # too small even pulled in: left out, and said so
  tiny <- vplot(mtcars, width = 0.72, height = 0.72) |>
    mark_point(x = wt, y = mpg) |>
    coord_polar() |>
    labs(title = "Qtitle")
  w <- attr(layout_scene(tiny), "warnings")
  expect_match(w, "left out the angle (and radius )?labels", all = FALSE)
  # the drop lives in the plan's dropped tracks; the theme stays the user's
  pl <- suppressWarnings(.plan_plot(tiny, ctx = NULL))
  expect_true(.track_dropped(pl$dropped_tracks, "polar-labels"))
  expect_false(.is_blank(pl$rt[["axis.text.x"]]))
  drawn <- drawn_text(suppressWarnings(layout_scene(tiny)))$label
  expect_false(any(drawn %in% c("2", "3", "4")))
})

# A lone legend guide that wraps its keys, justified legend rows, a collected legend in an
# aligned composition's drop order, rich / CJK / over-long titles, secondary
# y titles, x titles in narrow boxes, rotated y labels, moved facet_wrap
# axes, tick thinning at every width, secondary labels given back alone,
# nested cells in band drops, the overrun warning's grouping and header,
# aspect-locked drops, and polar labels.

# --- text wrapping ------------------------------------------------------------

test_that("vl_md() titles, spaceless CJK and over-long words wrap", {
  p <- vplot(mtcars, width = 3, height = 3) |> mark_point(x = wt, y = mpg)
  titles <- list(
    vellum::vl_md(
      "a **rich** title that is *long enough* to wrap twice or more"
    ),
    "这是一个很长的中文标题没有空格应该换行显示才对的吧这是一个很长的",
    "Pneumonoultramicroscopicsilicovolcanoconiosisxxxxxxxxxx and more"
  )
  for (t in titles) {
    pl <- solved_plan(p |> labs(title = t))
    s <- layout_scene(p |> labs(title = t))
    expect_length(off_page(s, 3, 3), 0L)
    tx <- drawn_text(s)
    title <- tx[tx$y0 < 60 & !tx$label %in% c("wt", "mpg"), ]
    expect_lte(max(title$x1), 3 * 96 + 0.5)
    # more than one line tall
    expect_gt(max(title$y1) - min(title$y0), 20)
  }
  rt <- .resolve_theme(.theme_default())
  el <- rt[["plot.title"]]
  # plain text vellum wraps itself is left alone
  expect_identical(
    .prewrap_label("a plain title long enough to wrap", el, 20),
    "a plain title long enough to wrap"
  )
  # a word longer than the line breaks between its characters
  w <- .prewrap_label("Pneumonoultramicroscopic", el, 15)
  expect_match(w, "\n", fixed = TRUE)
  expect_identical(gsub("\n", "", w, fixed = TRUE), "Pneumonoultramicroscopic")
  # CJK breaks between characters, without inserting spaces
  cjk <- "中文标题没有空格应该换行"
  w <- .prewrap_label(cjk, el, 12)
  expect_match(w, "\n", fixed = TRUE)
  expect_identical(gsub("\n", "", w, fixed = TRUE), cjk)
  # a rich label breaks between its runs' words, keeping their styles
  r <- .prewrap_label(vellum::vl_md("one **two three** four five six"), el, 18)
  runs <- attr(r, "runs")
  expect_true(any(vapply(runs, function(x) isTRUE(x$brk), NA)))
  bold <- vapply(runs, function(x) isTRUE(x$bold), NA)
  expect_setequal(
    trimws(vapply(runs[bold], `[[`, "", "text")),
    c("two", "three")
  )
})

test_that("a long secondary y title wraps or is left out like the primary", {
  p <- vplot(mtcars, width = 4, height = 2.4) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(
      sec.axis = dup_axis(name = "A long secondary y title here")
    )
  s <- layout_scene(p)
  expect_length(scene_warnings(s), 0L)
  expect_length(off_page(s, 4, 2.4), 0L)
  pl <- solved_plan(p)
  expect_true(is.finite(pl$lay$y2title_wrap_mm))
  # one too long for the panels' height even wrapped is left out, alone
  q <- vplot(mtcars, width = 4, height = 2) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(
      sec.axis = dup_axis(
        name = "A long secondary y title that should wrap on to more lines than three"
      )
    )
  s <- layout_scene(q)
  expect_match(scene_warnings(s), "left out the secondary y-axis title")
  expect_match(scene_warnings(s), "Not enough height")
  expect_length(off_page(s, 4, 2), 0L)
  # its tick labels stay
  expect_true(all(
    c("20", "30") %in% drawn_text(s)$label[duplicated(drawn_text(s)$label)]
  ))
})

test_that("an x title wider than a narrow inset wraps or goes", {
  base <- vplot(mtcars, width = 5, height = 4) |> mark_point(x = wt, y = mpg)
  qi <- function(title) {
    vplot(mtcars) |> mark_point(x = hp, y = qsec) |> labs(x = title)
  }
  # a title a little too long wraps inside the inset (short words, so it
  # wraps with any font's metrics)
  p <- inset(
    base,
    qi("Gross horse power of the car"),
    left = 0.4,
    bottom = 0.2,
    right = 0.85,
    top = 0.95
  )
  s <- layout_scene(p)
  expect_length(scene_warnings(s), 0L)
  pn <- scene_panels(s)
  box <- pn[grepl("inset-1-plot-background", pn$name), ]
  tx <- drawn_text(s)
  t <- tx[grepl("^Gross horse", tx$label), ]
  expect_identical(nrow(t), 1L)
  expect_match(t$label, "\n")
  expect_gte(t$x0, box$px0 - 0.5)
  expect_lte(t$x1, box$px1 + 0.5)
  # one far too long for it takes rows the inset's panel cannot spare: the
  # drop step leaves it out
  p <- inset(
    base,
    qi("Gross horsepower of the engine in hp, measured at the flywheel"),
    left = 0.6,
    bottom = 0.6,
    right = 0.85,
    top = 0.95
  )
  s <- layout_scene(p)
  expect_match(scene_warnings(s), "inset x-axis title", fixed = TRUE)
  expect_false(any(grepl("flywheel", drawn_text(s)$label)))
  # on a small lone plot, a long title wraps on as many lines as it takes,
  # and a word wider than the room breaks, rather than go
  long <- paste(
    "Gross horsepower of the engine measured at the flywheel under",
    "standard test conditions in the lab, in units of hp"
  )
  word <- "Supercalifragilisticexpialidociousness-of-the-engine-in-horsepower"
  for (t in c(long, word)) {
    p <- vplot(mtcars, width = 3, height = 3) |>
      mark_point(x = wt, y = mpg) |>
      labs(x = t)
    s <- layout_scene(p)
    expect_length(scene_warnings(s), 0L)
    tx <- drawn_text(s)
    t <- tx[grepl("^(Gross|Super)", tx$label), ]
    expect_identical(nrow(t), 1L)
    expect_match(t$label, "\n")
    expect_length(off_page(s, 3, 3), 0L)
  }
})

# --- axes and facets ----------------------------------------------------------

test_that("rotated y tick labels hang from the ticks", {
  b <- c(w = 40, h = 4)
  r <- .rot_label_reach(b, 0, c("right", "centre"))
  expect_equal(r[["right"]], 0)
  expect_equal(r[["left"]], 40)
  r <- .rot_label_reach(b, 45, c("left", "bottom"))
  expect_equal(r[["right"]], 40 * cos(pi / 4))
  d <- data.frame(
    k = factor(c("short", "a much longer label", "mid label")),
    v = 1:3
  )
  for (hj in c(0, 0.5, 1)) {
    # (points in the middle of the panel only, so its left edge is clear)
    p <- vplot(d, width = 4, height = 3) |>
      mark_point(x = v, y = k) |>
      scale_x_continuous(limits = c(-2, 6)) |>
      theme(axis.text.y = element_text(angle = 45, hjust = hj))
    s <- layout_scene(p)
    pn <- scene_panels(s)
    pn <- pn[pn$name == "panel-1-1", ]
    # rendered: no label's ink reaches into the panel (before, a label
    # anchored at its start ran into it)
    png <- png::readPNG(vellum::vl_scene_png(s))
    x0 <- floor(pn$px0) + 2
    strip <- png[seq(ceiling(pn$py0), floor(pn$py1)), seq(x0, x0 + 8), 1]
    # (the ticks reach a pixel row each: 0.008; a label there, 0.05)
    expect_lt(mean(strip < 0.6), 0.02, label = paste("hjust", hj))
  }
})

test_that("a facet_wrap row's secondary y axis sits beside its last panel", {
  p <- vplot(mtcars, width = 5, height = 4) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(sec.axis = dup_axis()) |>
    facet_wrap(~cyl, ncol = 2)
  s <- layout_scene(p)
  pn <- scene_panels(s)
  p21 <- pn[pn$name == "panel-2-1", ]
  p12 <- pn[pn$name == "panel-1-2", ]
  tx <- drawn_text(s)
  row2 <- tx[tx$label == "20" & tx$y0 > p21$py0 & tx$y1 < p21$py1, ]
  # the primary axis left of the panel, the secondary right of it
  expect_identical(nrow(row2), 2L)
  sec <- row2[which.max(row2$x0), ]
  # just past its ticks (1.5 mm and a 0.7 mm gap), under the panel above
  expect_lt(sec$x0, p21$px1 + 2.5 * 96 / 25.4)
  expect_lt(sec$x0, p12$px1)
  expect_gte(sec$x0, p21$px1)
})

test_that("an aligned cell's moved facet_wrap axis takes the merged row's height", {
  # (the cell's own x label row is 5 mm; the merged grid's, 12 mm)
  lay <- list(
    xlabels_row = 3L,
    panel_row = 2L,
    heights = vellum::vl_unit(c(10, 20, 5), "mm"),
    widths = vellum::vl_unit(c(10, 20), "mm"),
    y2labels_col = NA_integer_
  )
  gm <- list(rmap = c(1L, 2L, 4L), cmap = c(1L, 2L))
  merged <- vellum::vl_unit(c(10, 20, 1, 12), "mm")
  placed <- .comp_placed_lay(lay, gm, merged)
  # the merged row (12 mm, a neighbour's taller labels), not the cell's 5 mm
  expect_equal(vellum::vl_convert(placed$xlabels_unit, "mm"), 12)
  expect_equal(
    vellum::vl_convert(.comp_placed_lay(lay, gm)$xlabels_unit, "mm"),
    5
  )
  # drawn: an aligned composition with an incomplete facet_wrap cell
  a <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~cyl, ncol = 2)
  comp <- hconcat(a, a, width = 7, height = 5)
  expect_true(.comp_alignable(comp))
  s <- layout_scene(comp)
  expect_true("cell-1-panel-2-1" %in% scene_panels(s)$name)
})

test_that("tick labels that collide thin at every width", {
  # a y axis whose labels need about twice the panel's height: before,
  # labels needing less than four times the panel overprinted
  sc <- list(
    breaks = c(10, 15, 20, 25, 30, 35),
    labels = c("10", "15", "20", "25", "30", "35"),
    domain = c(9, 36)
  )
  el <- .resolve_theme(.theme_default())[["axis.text.y"]]
  keep <- .axis_keep(sc, el, 0, 8, "y", short_mm = 8)
  expect_false(is.null(keep))
  expect_true(any(keep) && !all(keep))
  # labels that fit are all kept (NULL)
  expect_null(.axis_keep(sc, el, 0, 80, "y", short_mm = 80))
  # drawn: the kept labels of a squeezed facet do not overlap
  p <- vplot(mtcars, width = 2.72, height = 2.12) |>
    mark_point(x = wt, y = mpg) |>
    facet_grid(cyl ~ am)
  s <- layout_scene(p)
  tx <- drawn_text(s)
  pn <- scene_panels(s)
  p11 <- pn[pn$name == "panel-1-1", ]
  ylab <- tx[
    tx$x1 <= p11$px0 + 1 &
      tx$y0 >= p11$py0 - 6 &
      tx$y1 <= p11$py1 + 6 &
      grepl("^[0-9]+$", tx$label),
  ]
  ylab <- ylab[order(ylab$y0), ]
  if (nrow(ylab) > 1L) {
    n <- nrow(ylab)
    expect_true(all(ylab$y0[-1] >= ylab$y1[-n] - 0.5))
  }
})

test_that("x tick labels close enough to be thinned wrap instead", {
  rt <- .resolve_theme(.theme_default())
  el <- rt[["axis.text.x"]]
  labs <- c(
    "North East",
    "South West",
    "Central Region",
    "Far North",
    "Deep South"
  )
  df <- data.frame(g = factor(labs, levels = labs), v = 1:5)
  plot_at <- function(width) {
    vplot(df, width = width, height = 3) |>
      mark_bar(x = g, y = v, stat = "identity")
  }
  sc <- solved_plan(plot_at(8))$built$scales$x
  w <- .tick_widths_mm(labs, el)
  gap <- .tick_gap_mm(el)
  expect_gt(gap, 0)
  # neighbouring ticks are `per`th of the panel apart: the widest pair
  # touches at `touch` and keeps the drawer's gap from `clear` on
  per <- diff(range(sc$domain))
  touch <- max((w[-1] + w[-5]) / 2) * per
  clear <- touch + gap * per
  wraps_at <- logical()
  for (mm in seq(touch - 2, clear + 2, by = 0.1)) {
    wraps <- .any_wrap(.x_wrap_at(sc, rt, mm, Inf))
    # what the drawer does with the labels left on one line
    keep <- .axis_keep(sc, el, 0, mm, "x", short_mm = mm)
    thins <- !is.null(keep) && !all(keep)
    expect_identical(wraps, thins, info = sprintf("panel %.1f mm", mm))
    # and labels the drawer gets on one line are not thinned
    if (!wraps) {
      expect_false(.x_labels_collide(sc, rt, mm))
    }
    wraps_at <- c(wraps_at, wraps)
  }
  # the sweep crosses from wrapped to one line, through the gap
  expect_true(any(wraps_at) && !all(wraps_at))
  # a plot whose panel sits in that band wraps its labels, unthinned
  # (`off`: the page width less the panel width, labels on one line)
  wide <- scene_panel(layout_scene(plot_at(8)), "panel-1-1")
  off <- 8 * 25.4 - px_mm(wide$x1 - wide$x0)
  for (pw in seq(touch + 0.1, clear - 0.1, length.out = 4)) {
    lay <- solved_plan(plot_at((pw + off) / 25.4))$lay
    keep <- lay$x_keep
    expect_true(.any_wrap(lay$xwrap_mm), info = sprintf("panel %.1f mm", pw))
    expect_true(is.null(keep) || all(keep))
  }
})

test_that("x tick labels whose words a wrap cannot break keep one line and thin rather than overprint", {
  kw <- paste0("Pneumonoultra", letters[1:8], "volcanosis")
  p <- vplot(data.frame(k = factor(kw, levels = kw), v = 1:8)) |>
    mark_bar(x = k, y = v)
  # the drawn x tick labels of scene `s`, left to right
  x_labels <- function(s) {
    tx <- drawn_text(s)
    tx <- tx[tx$label %in% kw, , drop = FALSE]
    tx[order(tx$x0), , drop = FALSE]
  }
  scenes <- list(
    lone_2in = {
      q <- p
      q@width <- 2
      q@height <- 2.2
      list(s = layout_scene(q), w = 2, h = 2.2)
    },
    lone_4in = {
      q <- p
      q@width <- 4
      q@height <- 2.2
      list(s = layout_scene(q), w = 4, h = 2.2)
    },
    hconcat = list(
      s = layout_scene(hconcat(p, p, p, width = 6, height = 2.2)),
      w = 6,
      h = 2.2
    )
  )
  for (nm in names(scenes)) {
    sc <- scenes[[nm]]
    xl <- x_labels(sc$s)
    n <- nrow(xl)
    # each kept label on one line, clear of the next one and of the page edge
    if (n > 1L) {
      expect_true(all(xl$x0[-1] >= xl$x1[-n] - 0.5), info = nm)
    }
    expect_identical(off_page(sc$s, sc$w, sc$h), character(), info = nm)
    # not every label is kept: they were thinned
    expect_lt(n, if (nm == "hconcat") 24L else 8L)
  }
  # the solve does not mark them wrapped
  lay <- solved_plan(p, page = c(4, 2.2))$lay
  expect_false(.any_wrap(lay$xwrap_mm))
  # labels whose words can break still wrap
  lay <- solved_plan(lb_bars(4, 2.2))$lay
  expect_true(.any_wrap(lay$xwrap_mm))
})

test_that("wrapped x tick labels with a word wider than their slot thin rather than overprint", {
  kw <- paste0("Pneumonoultramicroscopic disease ", letters[1:8])
  p <- vplot(data.frame(k = factor(kw, levels = kw), v = 1:8)) |>
    mark_bar(x = k, y = v)
  sized <- function(w, h) {
    q <- p
    q@width <- w
    q@height <- h
    q
  }
  # the ink boxes of the drawn x tick labels of scene `s`, left to right
  x_labels <- function(s) {
    tx <- drawn_text(s)
    tx <- tx[grepl("disease", tx$label, fixed = TRUE), , drop = FALSE]
    tx[order(tx$x0), , drop = FALSE]
  }
  scenes <- list(
    lone_3in = list(s = layout_scene(sized(3, 3)), w = 3, h = 3, n = 8L),
    lone_5in = list(s = layout_scene(sized(5, 3)), w = 5, h = 3, n = 8L),
    hconcat = list(
      s = layout_scene(hconcat(p, p, width = 6, height = 3)),
      w = 6,
      h = 3,
      n = 16L
    )
  )
  for (nm in names(scenes)) {
    sc <- scenes[[nm]]
    xl <- x_labels(sc$s)
    n <- nrow(xl)
    expect_gt(n, 0L, label = nm)
    # each kept label clear of the next one and of the page edge
    if (n > 1L) {
      expect_true(all(xl$x0[-1] >= xl$x1[-n] - 0.5), info = nm)
    }
    expect_identical(off_page(sc$s, sc$w, sc$h), character(), info = nm)
    # they were thinned, and still wrap at their spaces
    expect_lt(n, sc$n)
    expect_true(all(grepl("\n", xl$label, fixed = TRUE)), info = nm)
  }
  # in the hconcat(), a label that would reach into the other cell is left
  # out: the left cell's labels end before the right cell's y tick labels
  s <- scenes$hconcat$s
  pn <- drawn_panels(s)
  gap <- c(drawn_cell(pn, 1)[["r"]], drawn_cell(pn, 2)[["l"]])
  tx <- drawn_text(s)
  y_ticks <- tx[grepl("^[0-9]+$", tx$label) & tx$x0 > gap[1] & tx$x1 < gap[2], ]
  expect_gt(nrow(y_ticks), 0L)
  xl <- x_labels(s)
  left <- xl[(xl$x0 + xl$x1) / 2 < mean(gap), , drop = FALSE]
  expect_true(all(left$x1 <= min(y_ticks$x0) + 0.5))
  # wide enough for every label once wrapped (the long word hyphenated),
  # none is left out
  xl <- x_labels(layout_scene(sized(12, 3)))
  expect_identical(nrow(xl), 8L)
  expect_true(all(xl$x0[-1] >= xl$x1[-8] - 0.5))
})

test_that("wrapped secondary x tick labels are measured in their own, larger font", {
  kw <- paste0("Pneumonoultra ", letters[1:6], " volcano")
  sec <- function(w, size) {
    vplot(mtcars, width = w, height = 3) |>
      mark_point(x = wt, y = mpg) |>
      scale_x_continuous(
        sec.axis = sec_axis(~., breaks = 1:6 * 0.7 + 1, labels = kw)
      ) |>
      theme(axis.text.x.top = element_text(size = size))
  }
  for (k in list(c(5, 14), c(6, 18))) {
    s <- layout_scene(sec(k[[1]], k[[2]]))
    tx <- drawn_text(s)
    tx <- tx[grepl("Pneumonoultra", tx$label, fixed = TRUE), , drop = FALSE]
    tx <- tx[order(tx$x0), , drop = FALSE]
    n <- nrow(tx)
    info <- paste(k, collapse = " in, size ")
    expect_gt(n, 1L, label = info)
    expect_lt(n, 6L, label = info)
    expect_true(all(tx$x0[-1] >= tx$x1[-n] - 0.5), info = info)
  }
})

test_that("kept y tick labels of a short facet_grid() do not overlap", {
  el <- .resolve_theme(.theme_default())[["axis.text.y"]]
  em <- .el_gpar_text(el)@fontsize * 25.4 / 72
  # from 2.5 in to 2.8 in tall the six labels' line boxes overlap: the
  # kept ones' glyphs do not
  for (h in c(2.5, 2.6, 2.7, 2.8)) {
    p <- vplot(mtcars, width = 3, height = h) |>
      mark_point(x = wt, y = mpg) |>
      facet_grid(cyl ~ am)
    s <- layout_scene(p)
    tx <- drawn_text(s)
    pn <- scene_panels(s)
    p11 <- pn[pn$name == "panel-1-1", ]
    ylab <- tx[
      tx$x1 <= p11$px0 + 1 &
        tx$y0 >= p11$py0 - 6 &
        tx$y1 <= p11$py1 + 6 &
        grepl("^[0-9]+$", tx$label),
    ]
    expect_gt(nrow(ylab), 1L)
    ylab <- ylab[order(ylab$y0), ]
    centre <- px_mm((ylab$y0 + ylab$y1) / 2)
    glyph <- vapply(
      ylab$label,
      function(l) {
        box <- .tick_label_box(l, el, NA_real_)[["h"]]
        box - em + .GLYPH_EM * em
      },
      0
    )
    n <- length(centre)
    expect_true(all(diff(centre) >= (glyph[-1] + glyph[-n]) / 2 - 1e-6))
  }
})

test_that("kept x tick labels of a faceted scatter plot do not overlap", {
  # (`penguins` ships with R from 4.5.0)
  skip_if(getRversion() < "4.5.0")
  pen <- get("penguins", envir = asNamespace("datasets"))
  pen <- pen[complete.cases(pen), ]
  p <- vplot(pen, width = 7, height = 4.5) |>
    mark_point(
      x = flipper_len,
      y = body_mass,
      color = species,
      size = 1.6
    ) |>
    facet_wrap(~island) |>
    labs(
      title = "Body mass by island",
      x = "flipper length (mm)",
      y = "body mass (g)",
      color = "species"
    )
  s <- layout_scene(p)
  tx <- drawn_text(s)
  pn <- scene_panels(s)
  pn <- pn[startsWith(pn$name, "panel-"), ]
  expect_identical(nrow(pn), 3L)
  el <- .resolve_theme(.theme_default())[["axis.text.x"]]
  em <- .el_gpar_text(el)@fontsize * 25.4 / 72
  for (i in seq_len(nrow(pn))) {
    xlab <- tx[
      grepl("^[0-9]{3}$", tx$label) &
        tx$y0 >= pn$py1[i] - 1 &
        (tx$x0 + tx$x1) / 2 >= pn$px0[i] &
        (tx$x0 + tx$x1) / 2 <= pn$px1[i],
    ]
    expect_gt(nrow(xlab), 1L)
    xlab <- xlab[order(xlab$x0), ]
    # each kept label's measured width, and a word space between neighbours
    w <- vapply(
      xlab$label,
      function(l) {
        vellum::vl_convert(
          vellum::vl_grob_width(.axis_text_grob(l, el, c("centre", "centre"))),
          "mm"
        )
      },
      0
    )
    centre <- px_mm((xlab$x0 + xlab$x1) / 2)
    n <- length(centre)
    need <- (w[-1] + w[-n]) / 2 + .TICK_GAP_EM * em
    expect_true(all(diff(centre) >= need - 1e-6))
  }
})

test_that("thinned tick labels keep every k-th break, from the first", {
  # 21 breaks: the old ends-then-middle rule kept 0 10 25 35 50 ... at
  # uneven steps
  b <- seq(0, 100, by = 5)
  sc <- list(breaks = b, labels = as.character(b), domain = c(0, 100))
  el <- .resolve_theme(.theme_default())[["axis.text.x"]]
  for (w in c(20, 30, 40, 55)) {
    keep <- .axis_keep(sc, el, 0, w, "x", short_mm = w)
    if (is.null(keep)) {
      next
    }
    k <- which(keep)
    expect_gt(length(k), 1L)
    # one step, starting within the first step (the first label, unless
    # starting later keeps more)
    expect_length(unique(diff(k)), 1L)
    expect_lte(k[1], diff(k)[1])
  }
  # the most labels wins; a tie goes to the set holding the first label
  expect_identical(
    .regular_keep(0:6, c(1.5, 1.5, 1.5, 1.5, 3.5, 1.5, 1.5)),
    c(TRUE, FALSE, FALSE, TRUE, FALSE, FALSE, TRUE)
  )
  expect_identical(
    .regular_keep(c(NA, 1, 2, 3, 4), rep(1.5, 5)),
    c(FALSE, TRUE, FALSE, TRUE, FALSE)
  )
  # drawn: a dense x axis keeps labels at one step
  d <- data.frame(x = c(0, 100), y = 1:2)
  p <- vplot(d, width = 2, height = 2) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(breaks = b)
  tx <- drawn_text(layout_scene(p))
  kept <- sort(as.numeric(tx$label[tx$label %in% as.character(b)]))
  kept <- kept[kept %in% b & !kept %in% c(1, 2)]
  expect_gt(length(kept), 1L)
  expect_length(unique(diff(kept)), 1L)
})

test_that("the end tick labels of facet panels side by side keep clear of each other", {
  # (`penguins` ships with R from 4.5.0)
  skip_if(getRversion() < "4.5.0")
  pen <- get("penguins", envir = asNamespace("datasets"))
  pen <- pen[complete.cases(pen), ]
  el <- .resolve_theme(.theme_default())[["axis.text.x"]]
  em <- .el_gpar_text(el)@fontsize * 25.4 / 72
  for (w in c(4, 5, 6, 7)) {
    p <- vplot(pen, width = w, height = 4.5) |>
      mark_point(x = flipper_len, y = body_mass, color = species) |>
      facet_wrap(~island)
    s <- layout_scene(p)
    tx <- drawn_text(s)
    pn <- scene_panels(s)
    pn <- pn[startsWith(pn$name, "panel-"), ]
    pn <- pn[order(pn$px0), ]
    expect_identical(nrow(pn), 3L)
    xlab <- tx[grepl("^[0-9]{3}$", tx$label) & tx$y0 >= max(pn$py1) - 1, ]
    # every panel draws the same labels
    per <- lapply(seq_len(3), function(i) {
      mid <- (xlab$x0 + xlab$x1) / 2
      xlab[mid >= pn$px0[i] & mid <= pn$px1[i], ]
    })
    expect_identical(sort(per[[1]]$label), sort(per[[2]]$label))
    expect_identical(sort(per[[2]]$label), sort(per[[3]]$label))
    for (i in 1:2) {
      gap <- px_mm(min(per[[i + 1]]$x0) - max(per[[i]]$x1))
      expect_gte(gap, .TICK_GAP_EM * em - 0.3)
    }
  }
})

test_that("facet panels with an axis or strip between them keep their end tick labels", {
  # (`penguins` ships with R from 4.5.0)
  skip_if(getRversion() < "4.5.0")
  pen <- get("penguins", envir = asNamespace("datasets"))
  pen <- pen[complete.cases(pen), ]
  # a free y scale draws a y axis between the panels, so the last x label
  # of one panel is far from the first of the next
  p <- vplot(pen, width = 5, height = 4) |>
    mark_point(x = flipper_len, y = body_mass) |>
    facet_wrap(~island, scales = "free_y")
  plan <- solved_plan(p)
  labs <- plan$built$scales$x$labels
  keep <- plan$lay$x_keep %||% rep(TRUE, length(labs))
  expect_true(keep[labs == "230"])
  # y labels at the ends of the panels: facet_wrap() rows have a strip (and
  # with a free x scale an x axis) between them, facet_grid() rows only the
  # panel spacing
  rows <- function(f) {
    q <- vplot(pen, width = 4, height = 5) |>
      mark_point(x = body_mass, y = flipper_len) |>
      scale_y_continuous(
        limits = c(170, 230),
        breaks = c(170, 200, 230),
        expand = c(0, 0)
      ) |>
      f()
    suppressWarnings(solved_plan(q))$lay$y_keep %||% rep(TRUE, 3)
  }
  expect_true(all(rows(function(q) {
    facet_wrap(q, ~island, ncol = 1, scales = "free_x")
  })))
  expect_true(all(rows(function(q) facet_wrap(q, ~island, ncol = 1))))
  expect_identical(
    rows(function(q) facet_grid(q, island ~ .)),
    c(TRUE, TRUE, FALSE)
  )
})

test_that("thinning keeps the largest regular set when labels in it are left out", {
  # every k-th label, by brute force: each step and start, the most labels,
  # then a set holding the first label, then the smaller step
  reference <- function(centre, size) {
    n <- length(centre)
    ok <- is.finite(centre)
    keep <- rep(FALSE, n)
    if (!any(ok)) {
      return(keep)
    }
    lo <- centre - size / 2
    hi <- centre + size / 2
    clear <- function(i) {
      if (length(i) < 2L) {
        return(TRUE)
      }
      hit <- outer(lo[i], hi[i], "<") & outer(hi[i], lo[i], ">")
      diag(hit) <- FALSE
      !any(hit)
    }
    first <- which(ok)[1L]
    best <- integer(0)
    best_first <- FALSE
    for (k in seq_len(n)) {
      for (from in seq_len(k)) {
        i <- seq(from, n, by = k)
        i <- i[ok[i]]
        has_first <- first %in% i
        better <- length(i) > length(best) ||
          (length(i) == length(best) && has_first && !best_first)
        if (better && clear(i)) {
          best <- i
          best_first <- has_first
        }
      }
    }
    keep[best] <- TRUE
    keep
  }
  # labels left out between kept ones put a set's neighbours two or more
  # steps apart
  cases <- list(
    list(
      c(14.9, NA, 45.1, NA, NA, NA, NA, 87.4, NA),
      c(5.2, 3.2, 3.4, 25.6, 15.9, 7.4, 51.8, 9.9, 33.4)
    ),
    list(
      c(86.96, 63.57, 57.23, 31.88, NA, 20.39, NA, NA, 8.92, 5.21, NA, 1.81),
      rep(57.65, 12)
    )
  )
  expect_identical(
    which(.regular_keep(cases[[1]][[1]], cases[[1]][[2]])),
    c(1L, 3L, 8L)
  )
  expect_identical(
    which(.regular_keep(cases[[2]][[1]], cases[[2]][[2]])),
    c(1L, 9L)
  )
  withr::local_seed(42)
  for (r in seq_len(300)) {
    n <- sample(2:14, 1)
    centre <- sort(runif(n, 0, 100))
    if (r %% 2 == 0) {
      centre <- rev(centre)
    }
    centre[runif(n) < 0.3] <- NA
    size <- runif(n, 1, 40)
    expect_identical(.regular_keep(centre, size), reference(centre, size))
  }
})

test_that("thinning a very dense axis stays fast", {
  centre <- seq(0, 100, length.out = 500)
  for (s in c(3.5, 30, 60)) {
    t <- system.time(keep <- .regular_keep(centre, rep(s, 500)))[["elapsed"]]
    expect_lt(t, 0.5)
    expect_length(unique(diff(which(keep))), 1L)
  }
})

test_that("a secondary axis whose labels thin away keeps its title", {
  lab <- function(b) paste0("label_without_spaces_", b)
  p <- vplot(mtcars, width = 1.3, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(
      labels = lab,
      sec.axis = sec_axis(~ . * 2, name = "twice", labels = lab)
    )
  s <- layout_scene(p)
  expect_match(scene_warnings(s), "secondary x tick labels", fixed = TRUE)
  expect_false(grepl("secondary x axis", scene_warnings(s), fixed = TRUE))
  tx <- drawn_text(s)
  expect_true("twice" %in% tx$label)
  expect_false(any(grepl("label_without_spaces_", tx$label)))
  pl <- suppressWarnings(solved_plan(p))
  expect_true("x_sec_labels" %in% pl$dropped)
  expect_true(isTRUE(pl$hshared$sec$labels_gone))
})

# --- polar --------------------------------------------------------------------

test_that("a small polar inset warns and leaves out its labels", {
  base <- vplot(mtcars, width = 5, height = 4) |> mark_point(x = wt, y = mpg)
  p <- inset(
    base,
    vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_polar(),
    left = 0.7,
    bottom = 0.7,
    right = 0.844,
    top = 0.83
  )
  w <- scene_warnings(layout_scene(p))
  expect_match(w, "inset angle and radius labels", all = FALSE)
  # one whose box leaves the panel no room at all warns too: it was an
  # empty box without a word
  p <- inset(
    base,
    vplot(mtcars) |> mark_point(x = wt, y = mpg) |> coord_polar(),
    left = 0.8,
    bottom = 0.8,
    right = 0.844,
    top = 0.83
  )
  w <- scene_warnings(layout_scene(p))
  expect_match(w, "inset angle and radius labels", all = FALSE)
  expect_match(w, "almost no room", all = FALSE)
})

test_that("polar radius labels thin on a small panel by their glyph heights", {
  el <- .resolve_theme(.theme_default())[["axis.text.y"]]
  em <- .el_gpar_text(el)@fontsize * 25.4 / 72
  # the drawn radius labels of a square polar plot `size` inches wide, in
  # order up the spoke
  radius_labels <- function(size) {
    p <- vplot(mtcars, width = size, height = size) |>
      mark_point(x = wt, y = mpg) |>
      coord_polar()
    tx <- drawn_text(layout_scene(p))
    r <- tx[tx$label %in% c("10", "15", "20", "25", "30", "35"), ]
    r[order(r$y0), ]
  }
  # a label's room up the spoke is its glyphs' height, not its line box:
  # what `.polar_radius_keep()` uses
  glyph_mm <- function(label) {
    box <- .tick_label_box(label, el, NA_real_)[["h"]]
    max(box - em + .GLYPH_EM * em, 0)
  }
  # (near the thinning limit the kept labels' line boxes can overlap while
  # their glyphs do not: on macOS fonts, from 1.1 in to 1.5 in)
  for (size in c(1.02, 1.22, 1.42)) {
    r <- radius_labels(size)
    expect_gt(nrow(r), 1L)
    h <- vapply(r$label, glyph_mm, 0)
    centre <- px_mm((r$y0 + r$y1) / 2)
    gap <- diff(centre) - (h[-1] + h[-length(h)]) / 2
    expect_true(all(gap >= -1e-6))
  }
  # the small panel thins some of them; a large panel keeps them all
  tx <- radius_labels(5)
  expect_true(all(c("15", "20", "25", "30") %in% tx$label))
  expect_lt(nrow(radius_labels(1.02)), nrow(tx))
  # three labels spaced between their glyph height and their line box height
  # all stay: the glyphs do not overlap, though the line boxes would
  line_mm <- .tick_label_box("10", el, NA_real_)[["h"]]
  step <- (glyph_mm("10") + line_mm) / 2
  ctx <- list(half_mm = 1, r_map = identity)
  labs <- list("10", "20", "30")
  expect_true(all(.polar_radius_keep(ctx, step * 0:2, labs, el)))
  # spaced closer than their glyph height, the middle one goes
  expect_identical(
    .polar_radius_keep(ctx, 0.9 * glyph_mm("10") * 0:2, labs, el),
    c(TRUE, FALSE, TRUE)
  )
})

test_that("polar angle labels pull in only when they would leave the plot", {
  tsc <- list(breaks = c(2, 3, 4, 5), labels = c("2", "3", "4", "5"))
  el <- .resolve_theme(.theme_default())[["axis.text.x"]]
  # (the labels on the spokes up, right, down and left)
  tm <- function(v) pi / 2 - 2 * pi * (v - 2) / 4
  # a square panel with no room beside it pulls them in
  tight <- .polar_rim(tsc, el, tm, c(w = 20, h = 20))
  expect_lt(tight$rlab, 0.92)
  # with room beside the panel (inside the plot) they stay out
  roomy <- .polar_rim(
    tsc,
    el,
    tm,
    c(w = 20, h = 20),
    room = c(10, 10, 10, 10)
  )
  expect_equal(roomy$rlab, 0.92)
  expect_equal(roomy$rmax, 0.8)
  # a lone polar plot on a wide page keeps its rim at 0.8
  p <- vplot(mtcars, width = 6, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    coord_polar()
  pl <- solved_plan(p)
  room <- .lay_panel_room(pl$lay, c(6, 3), pl$rt)
  expect_gt(room[["l"]], 10)
  ctx <- .polar_ctx(
    pl$co,
    pl$built$panels[[1]]$x_sc,
    pl$built$panels[[1]]$y_sc,
    pl$rt,
    .lay_panel_mm(pl$lay, c(6, 3), pl$rt),
    room
  )
  expect_equal(ctx$rmax, 0.8)
})

# Tall wrapped x titles, axis titles
# wrapped in aligned compositions, secondary-axis ticks, the overrun warning
# of aspect-locked cells, nested legends in the band drops, legends that pack
# or go, an independent composition's figure legend, and side legends
# justified up or down.

# --- x titles -----------------------------------------------------------------

test_that("a wrapped x title taller than the panels goes, with a warning", {
  long <- paste(
    rep(
      paste(
        "Gross horsepower of the engine measured at the flywheel under",
        "standard test conditions"
      ),
      4
    ),
    collapse = " "
  )
  p <- vplot(mtcars, width = 3, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    labs(x = long)
  s <- layout_scene(p)
  expect_match(scene_warnings(s), "left out the x-axis title", fixed = TRUE)
  expect_false(any(grepl("^Gross", drawn_text(s)$label)))
  # the panel keeps its height (it shrank to a fifth of it before)
  pn <- scene_panel(s, "panel-1-1")
  expect_gt(px_mm(pn$py1 - pn$py0), 40)
  # a title a few lines long still wraps under the panel
  short <- paste(
    "Gross horsepower of the engine measured at the flywheel under",
    "standard test conditions in the lab, in units of hp"
  )
  s <- layout_scene(labs(p, x = short))
  expect_length(scene_warnings(s), 0L)
  t <- drawn_text(s)
  expect_match(t$label[grepl("^Gross", t$label)], "\n")
})

test_that("an aligned composition cell wraps its x title", {
  para <- paste(
    "Gross horsepower of the engine measured at the flywheel under",
    "standard test conditions in the lab in units of hp"
  )
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  p <- hconcat(labs(base, x = para), base, base, width = 8, height = 4)
  s <- layout_scene(p)
  expect_length(scene_warnings(s), 0L)
  expect_length(off_page(s, 8, 4), 0L)
  t <- drawn_text(s)
  t <- t[grepl("^Gross", t$label), ]
  expect_identical(nrow(t), 1L)
  expect_match(t$label, "\n")
  # under its own cell's panel, not its neighbour's: it may reach over its
  # own column's tracks beside the panel, but ends before the neighbour's
  # y-axis title and tick labels
  pn <- scene_panel(s, "cell-1-panel-1-1")
  pn2 <- scene_panel(s, "cell-2-panel-1-1")
  tx <- drawn_text(s)
  mid <- (tx$x0 + tx$x1) / 2
  y2 <- tx[mid > pn$px1 & mid < pn2$px0 & !grepl("^Gross", tx$label), ]
  expect_gt(nrow(y2), 0L)
  expect_lte(t$x1, min(y2$x0))
  # on a page too short for it, it goes from that cell alone
  p <- hconcat(
    labs(base, x = paste(rep(para, 4), collapse = " ")),
    labs(base, x = "Weight"),
    width = 5,
    height = 2.5
  )
  s <- layout_scene(p)
  expect_match(scene_warnings(s), "cell x-axis title", fixed = TRUE)
  expect_true("Weight" %in% drawn_text(s)$label)
  expect_false(any(grepl("^Gross", drawn_text(s)$label)))
})

# --- secondary axes -----------------------------------------------------------

test_that("an aligned composition cell wraps its secondary y title", {
  para <- paste(
    "Miles per gallon measured on the highway in the standard driving",
    "cycle of the agency"
  )
  b2 <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(sec.axis = dup_axis(name = para))
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  # (tall enough for two or three lines with any font)
  s <- layout_scene(hconcat(b2, base, width = 8, height = 4.5))
  expect_length(scene_warnings(s), 0L)
  expect_length(off_page(s, 8, 4.5), 0L)
  t <- drawn_text(s)
  t <- t[grepl("^Miles", t$label), ]
  expect_identical(nrow(t), 1L)
  expect_match(t$label, "\n")
})

test_that("secondary axes draw tick marks like the primary ones", {
  p <- vplot(mtcars, width = 4, height = 3) |> mark_point(x = wt, y = mpg)
  # the tick segments of the panel's axes, by the side they tick, each as
  # its signed length out of the panel (px)
  ticks <- function(p) {
    t <- panel_ticks(p)$ticks
    out <- c(
      bottom = 1,
      top = -1,
      left = -1,
      right = 1
    )[t$side] *
      ifelse(t$side %in% c("bottom", "top"), t$y1 - t$y0, t$x1 - t$x0)
    split(out, factor(t$side, c("bottom", "left", "top", "right")))
  }
  t0 <- ticks(p)
  expect_length(t0$top, 0L)
  expect_length(t0$right, 0L)
  sec <- p |>
    scale_x_continuous(sec.axis = dup_axis()) |>
    scale_y_continuous(sec.axis = dup_axis(labels = NULL))
  t1 <- ticks(sec)
  # (the ticks of a secondary axis without labels too, as ggplot2 draws them)
  expect_gt(length(t1$top), 0L)
  expect_gt(length(t1$right), 0L)
  # out of the panel, as long as the primary ones: 1.5 mm by default, the
  # theme's `axis.ticks.length` otherwise
  for (tl in c(NA, 4)) {
    q <- if (is.na(tl)) sec else theme(sec, axis.ticks.length = tl)
    t <- ticks(q)
    len <- (if (is.na(tl)) 1.5 else tl) / 25.4 * 96
    for (e in c("bottom", "left", "top", "right")) {
      expect_gt(length(t[[e]]), 0L)
      expect_equal(unname(t[[e]]), rep(len, length(t[[e]])), tolerance = 0.01)
    }
  }
  # a theme without ticks draws none there either
  t2 <- ticks(theme(sec, axis.ticks = element_blank()))
  expect_length(c(t2$top, t2$right), 0L)
})

# --- y title wrapping in an aligned cell -------------------------------------

test_that("an aligned cell wraps its y title after its x title", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  xt <- paste(
    "Gross horsepower of the engine measured at the flywheel under",
    "standard test conditions in the laboratory, in hp units"
  )
  yt <- "Fuel economy in miles per gallon on the highway driving cycle of the agency"
  p <- hconcat(labs(base, x = xt, y = yt), base, base, width = 8, height = 3)
  s <- layout_scene(p)
  # the y title fits the panels the wrapped x title leaves, or goes
  expect_length(off_page(s, 8, 3), 0L)
  t <- drawn_text(s)
  y <- t[grepl("^Fuel", t$label), ]
  if (nrow(y)) {
    pn <- scene_panel(s, "cell-1-panel-1-1")
    expect_gte(y$y0, pn$py0 - 1)
    expect_lte(y$y1, pn$py1 + 1)
  } else {
    expect_match(scene_warnings(s), "cell y-axis title", fixed = TRUE)
  }
})

test_that("a left-out axis title is kept in the plan, not written into the theme", {
  p <- vplot(mtcars, width = 3.72, height = 1.52) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(sec.axis = sec_axis(~ . * 2, name = "SECNAME")) |>
    labs(y = "Fuel economy in miles per US gallon")
  plan <- suppressWarnings(solved_plan(p))
  expect_true("axis-y-title" %in% plan$dropped_tracks)
  expect_identical(plan$lay$dropped_tracks, plan$dropped_tracks)
  # the theme keeps the user's element, with no hidden key for the
  # secondary title, and no state that is not a theme setting
  expect_false(.is_blank(plan$rt[["axis.title.y"]]))
  expect_false(any(startsWith(names(plan$rt), ".")))
  # the left-out title takes no room
  expect_equal(plan$tracks$mm[plan$tracks$id == "axis-y-title"], 0)
})
