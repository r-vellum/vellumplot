# Nested compositions laid out on their cell's box (VP-195), and the optional
# rows a too-short plot or composition gives up (VP-197).

scene_text <- function(p) {
  x <- unlist(vellum::as_scene_spec(vellum::as_vellum_scene(p)))
  unname(x[grepl("label\\.v[0-9]*$", names(x))])
}

# For each long x tick label in a plot's scene, whether it is drawn wrapped
# (a text grob given a wrap width).
ticks_wrapped <- function(p) {
  walk <- function(x) {
    if (!is.list(x)) {
      return(NULL)
    }
    if (identical(x$class, "grob_text")) {
      return(list(x))
    }
    do.call(c, lapply(x, walk))
  }
  g <- walk(vellum::as_scene_spec(vellum::as_vellum_scene(p)))
  g <- Filter(function(z) any(grepl("Pneu", unlist(z$label))), g)
  unname(vapply(g, function(z) isTRUE(is.finite(z$width$v)), NA))
}

long_bars <- function(width = 4, height = 3) {
  kw <- paste0("Pneu mono ultra ", letters[1:8], " volcano sis")
  dd <- data.frame(k = factor(kw, levels = kw), v = seq_along(kw))
  vplot(dd, width = width, height = height) |> mark_bar(x = k, y = v)
}

panel_heights <- function(p) {
  m <- vellum::scene_model(vellum::as_vellum_scene(p))$panels
  m <- m[grepl("panel-", m$name), , drop = FALSE]
  stats::setNames(m$y1 - m$y0, m$name)
}

test_that("a nested aligned composition wraps its long x labels (VP-195)", {
  b <- long_bars()
  p <- hconcat(vconcat(b, b), b)
  p@height <- 6
  wrapped <- ticks_wrapped(p)
  expect_length(wrapped, 24L)
  # every cell's labels wrap now, the nested ones too
  expect_true(all(wrapped))
})

test_that("labels too tall to wrap stay on one line, not sliver panels (VP-195)", {
  b <- long_bars()
  p <- hconcat(vconcat(b, b), b)
  # wrapped, the nested cells' labels would take most of their row: they stay
  # on one line and thin (VP-189), and the panels keep their height
  wrapped <- ticks_wrapped(p)
  # (the nested cells keep two thinned labels each; the right-hand cell
  # still wraps its eight)
  expect_identical(sum(!wrapped), 4L)
  expect_identical(sum(wrapped), 8L)
  h <- panel_heights(p)
  expect_true(all(h[c("cell-1-panel-1-1", "cell-2-panel-1-1")] > 50))
  # a single plot of a normal size still wraps them (the cap is loose)
  expect_true(all(ticks_wrapped(b)))
  expect_true(all(ticks_wrapped(hconcat(b, b))))
  # a short single plot keeps them on one line too
  expect_false(any(ticks_wrapped(long_bars(height = 1.5))))
})

test_that("a nested independent composition is laid out on its cell (VP-195)", {
  b <- long_bars()
  p <- hconcat(vconcat(b, b |> facet_wrap(~ v > 4)), b)
  # the nested cells are laid out on their own box, not on their plot's
  # 4 x 3 in page: before, their wrapped labels squeezed the panels away
  h <- panel_heights(p)
  expect_length(h, 4L)
  expect_true(all(h > 20))
  # a nested figure too short for its cells' rows drops them (VP-197)
  q <- hconcat(vconcat(b, b |> facet_wrap(~ v > 4)), b)
  q@height <- 1.6
  w <- character()
  withCallingHandlers(
    scene_text(q),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  expect_true(any(grepl("x tick labels", w)))
})

test_that("a plot that fits keeps every row and does not warn", {
  p <- vplot(mtcars, width = 4, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    labs(title = "A title", subtitle = "sub", caption = "cap", x = "weight")
  expect_no_warning(txt <- scene_text(p))
  expect_true(all(c("A title", "sub", "cap", "weight") %in% txt))
})

test_that("a too-short plot drops optional rows until its panel fits (VP-197)", {
  p <- vplot(mtcars, width = 4, height = 1) |>
    mark_point(x = wt, y = mpg) |>
    labs(title = "A title", subtitle = "sub", caption = "cap", x = "weight")
  expect_warning(txt <- scene_text(p), "left out the caption")
  expect_false("cap" %in% txt)
  # the rows go in order: the caption first, the tick labels last
  rt <- vellumplot:::.resolve_theme(vellumplot:::.theme_of(p))
  built <- vellumplot:::.build_panels(p)
  d <- vellumplot:::.drop_overrun_row(p, built, rt, FALSE, FALSE)
  seen <- character()
  while (!is.null(d)) {
    seen <- c(seen, d$dropped)
    d <- vellumplot:::.drop_overrun_row(d$spec, d$built, d$rt, FALSE, FALSE)
  }
  expect_identical(
    seen,
    c("caption", "subtitle", "title", "x-axis title", "x tick labels")
  )
})

test_that("the drop stops once the panel has height (VP-197)", {
  p <- vplot(mtcars, width = 4, height = 1.4) |>
    mark_point(x = wt, y = mpg) |>
    labs(title = "A title", subtitle = "sub", caption = "cap", x = "weight")
  w <- character()
  txt <- withCallingHandlers(
    scene_text(p),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  expect_length(w, 1L)
  expect_match(w, "taller")
  # some rows survive: the x title and tick labels outlast the bands
  expect_true("weight" %in% txt)
  expect_false("cap" %in% txt)
})

test_that("a secondary x axis goes before the x-axis title (VP-197)", {
  p <- vplot(mtcars, width = 4, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(sec.axis = sec_axis(~ . * 2, name = "double")) |>
    labs(x = "weight")
  rt <- vellumplot:::.resolve_theme(vellumplot:::.theme_of(p))
  built <- vellumplot:::.build_panels(p)
  d <- vellumplot:::.drop_overrun_row(p, built, rt, FALSE, FALSE)
  expect_identical(d$dropped, "secondary x axis")
  expect_null(d$built$scales$x$sec)
  expect_identical(
    vellumplot:::.drop_overrun_row(d$spec, d$built, d$rt, FALSE, FALSE)$dropped,
    "x-axis title"
  )
})

test_that("strips and the tag are never dropped (VP-197)", {
  p <- vplot(mtcars, width = 4, height = 1.6) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~carb, ncol = 1) |>
    labs(title = "A title", tag = "A")
  expect_warning(txt <- scene_text(p), "still have no room")
  expect_true("A" %in% txt)
  expect_false("A title" %in% txt)
  expect_true(any(c("1", "2", "3", "4", "6", "8") %in% txt))
})

test_that("a too-short aligned composition drops rows too (VP-197)", {
  a <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    labs(caption = "cell cap", x = "weight")
  p <- hconcat(a, a) |>
    compose_annotation(title = "Figure", caption = "fig cap")
  p@height <- 1.1
  expect_warning(txt <- scene_text(p), "figure caption")
  expect_false("fig cap" %in% txt)
  # a figure that fits keeps them
  p@height <- 4
  expect_no_warning(txt <- scene_text(p))
  expect_true(all(c("fig cap", "cell cap", "Figure") %in% txt))
})

test_that("a sparkline under a full theme keeps its axes blank (VP-197)", {
  themes <- list(
    theme_gray,
    theme_minimal,
    theme_bw,
    theme_classic,
    theme_void,
    theme_light,
    theme_dark,
    theme_linedraw,
    theme_sketch,
    theme_cyberpunk
  )
  sparks <- list(
    vsparkline(c(3, 5, 2, 8, 6, 9, 4)),
    vsparkline(c(3, 5, 2, 8, 6, 9, 4), type = "bar"),
    vsparkline(c(1, -1, 2, -3, 1, 1, -2), type = "winloss")
  )
  for (sp in sparks) {
    for (th in themes) {
      expect_no_warning(vellum::as_vellum_scene(th(sp)))
    }
  }
  # in a table too
  df <- data.frame(id = c("a", "b"))
  df$v <- list(c(1, 3, 2, 5), c(4, 2, 3, 1))
  for (th in themes) {
    tb <- vtable(df, spark = list(v = function(x) th(vsparkline(x))))
    expect_no_warning(vellum::as_vellum_scene(tb))
  }
})
