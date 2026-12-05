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
  expect_true(any(grepl("cell x tick labels", w)))
  # one warning for the whole composition, not one per cell
  expect_length(w, 1L)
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
  st <- list(
    spec = p,
    built = vellumplot:::.build_panels(p),
    rt = vellumplot:::.resolve_theme(vellumplot:::.theme_of(p)),
    guides = list()
  )
  steps <- vellumplot:::.plot_drop_steps(st, FALSE, FALSE)
  expect_identical(
    vapply(steps, `[[`, "", "kind"),
    c(
      "caption",
      "subtitle",
      "title",
      "x_title",
      "x_labels",
      "y_title",
      "y_labels"
    )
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
  st <- list(
    spec = p,
    built = vellumplot:::.build_panels(p),
    rt = vellumplot:::.resolve_theme(vellumplot:::.theme_of(p)),
    guides = list()
  )
  steps <- vellumplot:::.plot_drop_steps(st, FALSE, FALSE)
  # (the secondary labels alone are only given back, VP-280)
  steps <- Filter(function(s) !isTRUE(s$give_back), steps)
  expect_identical(steps[[1]]$kind, "x_sec")
  expect_identical(steps[[2]]$kind, "x_title")
  d <- steps[[1]]$apply(st)
  expect_null(d$built$scales$x$sec)
  expect_identical(
    vellumplot:::.plot_drop_steps(d, FALSE, FALSE)[[1]]$kind,
    "x_title"
  )
})

test_that("strips and the tag are never dropped (VP-197)", {
  p <- vplot(mtcars, width = 4, height = 1.6) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~carb, ncol = 1) |>
    labs(title = "A title", tag = "A")
  expect_warning(txt <- scene_text(p), "still have almost no room")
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
  expect_warning(txt <- scene_text(p), "figure caption, cell captions")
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

# The warnings an expression raises, muffled.
warnings_of <- function(expr) {
  w <- character()
  withCallingHandlers(
    expr,
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  w
}

test_that("long x labels stop wrapping before any band goes (VP-197)", {
  bt <- long_bars() |>
    labs(title = "A fairly long title", subtitle = "sub", caption = "cap")
  short <- bt
  short@height <- 2.3
  # wrapped, the labels would leave the panel too short: they go back to
  # one line, and the caption stays
  expect_length(warnings_of(txt <- scene_text(short)), 0L)
  expect_true("cap" %in% txt)
  expect_false(any(ticks_wrapped(short)))
  # with room, they wrap
  tall <- bt
  tall@height <- 3
  expect_true(all(ticks_wrapped(tall)))
  # the same in an aligned composition
  hc <- hconcat(short, short)
  hc@width <- 8
  hc@height <- 2.3
  expect_length(warnings_of(txt <- scene_text(hc)), 0L)
  expect_true("cap" %in% txt)
})

test_that("panels keep a minimum height, and taller plots drop fewer rows (VP-197)", {
  p <- vplot(mtcars, width = 4) |>
    mark_point(x = wt, y = mpg) |>
    labs(title = "A title", subtitle = "sub", caption = "cap", x = "weight")
  n_dropped <- function(h) {
    p@height <- h
    w <- warnings_of(scene_text(p))
    if (!length(w)) {
      return(0L)
    }
    sum(vapply(
      c("caption", "subtitle", "title", "x-axis title", "x tick labels"),
      function(k) grepl(k, w, fixed = TRUE),
      NA
    ))
  }
  hs <- seq(0.7, 2, by = 0.05)
  n <- vapply(hs, n_dropped, integer(1))
  expect_true(any(n > 0L))
  expect_true(all(diff(n) <= 0L))
  # where rows were left to drop, the panel got at least the minimum
  for (h in hs[n > 0L & n < 5L]) {
    p@height <- h
    ph <- suppressWarnings(panel_heights(p))
    expect_gte(min(ph) * 25.4 / 96, vellumplot:::.PANEL_MIN_MM - 1e-6)
  }
})

test_that("coord_flip names the horizontal axis rows it drops (VP-197)", {
  p <- vplot(mtcars, width = 4, height = 0.9) |>
    mark_point(x = wt, y = mpg) |>
    coord_flip() |>
    labs(y = "miles")
  w <- warnings_of(scene_text(p))
  expect_match(w, "horizontal axis title")
  expect_false(grepl("x-axis", w))
})

test_that("an independent composition drops figure bands, warning once (VP-197)", {
  pt <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  p <- hconcat(pt |> labs(caption = "cc"), pt |> facet_wrap(~am)) |>
    compose_annotation(title = "FIG", caption = "FCAP")
  p@width <- 6
  p@height <- 0.9
  w <- warnings_of(txt <- scene_text(p))
  expect_length(w, 1L)
  expect_match(w, "figure caption")
  expect_false("FCAP" %in% txt)
  # a box with no room left is a zero box: drawn, not an error
  p@height <- 0.3
  expect_no_error(suppressWarnings(scene_text(p)))
})

test_that("an animation warns once, not once per keyframe (VP-197)", {
  d <- data.frame(x = rep(1:5, 4), y = seq_len(20), s = rep(1:4, each = 5))
  p <- vplot(d, width = 4, height = 0.9) |>
    mark_point(x = x, y = y) |>
    labs(title = "T", caption = "C", x = "X") |>
    transition_states(s)
  w <- warnings_of(animate(p, nframes = 8, fps = 4))
  expect_length(w, 1L)
})

test_that("a sparkline keeps axis styling its user asked for (VP-197)", {
  v <- c(1, 3, 2, 5, 4, 6)
  big <- vsparkline(v, width = 80, height = 40)
  styled <- big |> theme(axis.text.y = element_text())
  expect_true(any(c("2", "4", "6") %in% scene_text(styled)))
  expect_true(any(
    c("2", "4", "6") %in%
      scene_text(theme_bw(big) |> theme(axis.text.y = element_text()))
  ))
  # without it, the theme's axes stay blank, its grid and background drawn
  bw <- unlist(vellum::as_scene_spec(vellum::as_vellum_scene(theme_bw(big))))
  expect_true("grey90" %in% bw) # panel grid
  expect_true("white" %in% bw) # panel background
  expect_false(any(c("2", "4", "6") %in% scene_text(theme_bw(big))))
  # a layer added to a sparkline keeps it a sparkline: no axes, no warning
  sp <- vsparkline(v)
  mixed <- theme_bw(sp) |> mark_point(x = .i, y = .v)
  expect_no_warning(txt <- scene_text(mixed))
  expect_false(".v" %in% txt)
})
