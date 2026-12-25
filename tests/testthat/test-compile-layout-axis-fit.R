# The panel length the date-break fit lays the plot out for
# (`.axis_fit_panel_mm()`), against the panel the plot draws.

drawn_panel_w <- function(p) {
  el <- vellum::vl_scene_model(vellum::as_vellum_scene(p))$elements
  pn <- el[el$mark == "rect" & grepl("^panel-1-1", el$panel), ]
  max(pn$w) / 96 * 25.4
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
    expect_identical(
      vellumplot:::.build_panels(p)$scales$x$labels,
      c("Jan", "Feb", "Mar"),
      info = paste(w, "in")
    )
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
    expect_equal(fitted, drawn_panel_w(p), tolerance = 1e-3)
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
    expect_identical(
      vellumplot:::.build_panels(p)$scales$y$labels,
      c("Jan 01", "Jan 15", "Feb 01", "Feb 15", "Mar 01"),
      info = paste(ht, "in")
    )
  }
})

test_that("vertical date breaks fit beside a legend under a caption spanning the plot", {
  groups <- transform(
    two_months,
    g = rep(c("a fairly long group", "b"), each = 30)
  )
  for (ht in c(1.7, 1.8)) {
    # (the caption wraps to the plot's width, legend column included)
    p <- vplot(groups, width = 3.2, height = ht) |>
      mark_line(x = v, y = d, color = g) |>
      labs(
        caption = "A long caption that wraps to two lines when the legend column is taken off the box"
      ) |>
      theme(plot.caption.position = "plot")
    expect_identical(
      vellumplot:::.build_panels(p)$scales$y$labels,
      c("Jan 01", "Jan 15", "Feb 01", "Feb 15", "Mar 01"),
      info = paste(ht, "in")
    )
  }
})
