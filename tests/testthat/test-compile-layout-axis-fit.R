# The panel length the date-break fit lays the plot out for
# (`.axis_fit_panel_mm()`), against the panel the plot draws. Which breaks
# fit a length depends on the platform's font metrics, so the tests compare
# the breaks the fit picks with those picked for the length drawn on the
# same platform, not with fixed labels.

# The drawn length (mm) of the first panel: its width (`horiz`) or height.
drawn_panel_mm <- function(p, horiz) {
  el <- suppressWarnings(
    vellum::vl_scene_model(vellum::as_vellum_scene(p))$elements
  )
  pn <- el[el$mark == "rect" & grepl("^panel-1-1", el$panel), ]
  (if (horiz) max(pn$w) else max(pn$h)) / 96 * 25.4
}

# The date labels of plot `p` (on x when `horiz`, else y) as the fit picks
# them, with the panel length (mm) it fits them to, and as picked for the
# panel length the plot draws.
fit_and_drawn_labels <- function(p, horiz) {
  aes <- if (horiz) "x" else "y"
  labels <- function() {
    suppressWarnings(vellumplot:::.build_panels(p))$scales[[aes]]$labels
  }
  fit <- .axis_fit_panel_mm
  len <- NULL
  local_mocked_bindings(.axis_fit_panel_mm = function(...) {
    len <<- fit(...)
    len
  })
  fitted <- labels()
  drawn <- drawn_panel_mm(p, horiz)
  local_mocked_bindings(.axis_fit_panel_mm = function(...) drawn)
  list(fitted = fitted, len = len, drawn = labels(), drawn_len = drawn)
}

# The fit picks the breaks the drawn panel's length gives, fitting them to
# a length within half a millimetre of it.
expect_fit_drawn <- function(p, horiz, info = NULL) {
  got <- fit_and_drawn_labels(p, horiz)
  expect_equal(got$len, got$drawn_len, tolerance = 0.5, info = info)
  expect_identical(got$fitted, got$drawn, info = info)
}

two_months <- data.frame(
  d = as.Date("2000-01-01") + 0:59,
  v = sin(1:60 / 5),
  h = rep(c("row one", "row two"), 30)
)

test_that("date breaks fit the panel left beside row strips and a secondary axis", {
  for (w in c(2.75, 3, 3.25, 3.5)) {
    p <- vplot(two_months, width = w, height = 3) |>
      mark_line(x = d, y = v) |>
      facet_grid(rows = vars(h)) |>
      scale_y_continuous(
        sec.axis = sec_axis(~ . * 1000, name = "a secondary title")
      )
    expect_fit_drawn(p, TRUE, info = paste(w, "in"))
  }
})

test_that("the date-break fit lays out the panel the plot draws", {
  base <- vplot(two_months, width = 3, height = 3) |> mark_line(x = d, y = v)
  sec <- function(p) {
    p |>
      scale_y_continuous(
        sec.axis = sec_axis(~ . * 1000, name = "a secondary title")
      )
  }
  plots <- list(
    # (a legend beside the panels takes a column of its own)
    vplot(two_months, width = 5, height = 3) |>
      mark_line(x = d, y = v, color = h),
    base |> facet_grid(rows = vars(h)),
    sec(base),
    sec(base) |> facet_grid(rows = vars(h))
  )
  for (p in plots) {
    b <- vellumplot:::.build_panels(p)
    ctx <- vellumplot:::.axis_fit_ctx(p, b$scales, list(title = list()))
    fitted <- vellumplot:::.axis_fit_panel_mm(p, plot_theme(p), TRUE, ctx)
    expect_equal(fitted, drawn_panel_mm(p, TRUE), tolerance = 1e-3)
  }
})

test_that("vertical date breaks fit a panel whose long title the layout leaves out", {
  groups <- transform(
    two_months,
    g = rep(c("a fairly long group", "b"), each = 30)
  )
  for (ht in c(1.6, 2, 2.4)) {
    # (the title wraps to the panels' width beside the legend, too tall to
    # keep: the plot is drawn without it)
    p <- vplot(groups, width = 3.2, height = ht) |>
      mark_line(x = v, y = d, color = g) |>
      labs(
        title = "A long title that wraps to two lines when the legend column is taken off"
      )
    expect_fit_drawn(p, FALSE, info = paste(ht, "in"))
  }
})

test_that("vertical date breaks fit beside a legend under a caption spanning the plot", {
  groups <- transform(
    two_months,
    g = rep(c("a fairly long group", "b"), each = 30)
  )
  for (ht in c(1.6, 1.8, 2.2)) {
    # (the caption wraps to the plot's width, legend column included)
    p <- vplot(groups, width = 3.2, height = ht) |>
      mark_line(x = v, y = d, color = g) |>
      labs(
        caption = "A long caption that wraps to two lines when the legend column is taken off the box"
      ) |>
      theme(plot.caption.position = "plot")
    expect_fit_drawn(p, FALSE, info = paste(ht, "in"))
  }
})

test_that("date breaks fit a panel whose legend the layout leaves out", {
  keyed <- transform(
    two_months,
    k = paste("a rather long legend key", rep(1:30, 2))
  )
  # (a legend too wide for the page goes first; the panel takes its room)
  beside <- vplot(keyed, width = 2.2, height = 1.4) |>
    mark_line(x = d, y = v, color = k)
  expect_fit_drawn(beside, TRUE)
  # (a legend below, too tall with the x axis, goes after the axis title
  # and labels, and the panel takes all of their room)
  keyed$k <- paste0("key", rep(1:30, 2))
  below <- vplot(keyed, width = 3, height = 2.5) |>
    mark_line(x = v, y = d, color = k) |>
    theme(legend.position = "bottom")
  expect_fit_drawn(below, FALSE)
})
