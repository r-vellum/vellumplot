# Text margins (`element_text(margin =)`, mm, t / r / b / l) on the titles,
# axis titles, tick labels, legend titles and labels and strip text: the
# room around their text.

mg_panel <- function(p) {
  pn <- panels_of(p)
  pn[pn$name == "panel-1-1", c("x0", "y0", "x1", "y1")]
}
mg_base <- function() {
  vplot(mtcars, width = 5, height = 4) |>
    mark_point(x = wt, y = mpg) |>
    labs(title = "A title", subtitle = "A subtitle", caption = "A caption")
}

test_that("the default text margins are the room the layout always gave", {
  rt <- .resolve_theme(.theme_default())
  for (nm in names(.TEXT_MARGINS)) {
    expect_identical(rt[[nm]]@margin, .TEXT_MARGINS[[nm]])
  }
  expect_identical(.margin_v(rt[["plot.title"]]), 2 * .PAD_MM)
  expect_identical(.margin_v(rt[["axis.title.x"]]), .PAD_MM)
  expect_identical(.margin_h(rt[["axis.title.y"]]), .PAD_MM)
  expect_identical(.margin_h(rt[["strip.text"]]), 2 * .PAD_MM)
  expect_identical(.margin_v(rt[["axis.text.x"]]), .PAD_MM)
  expect_identical(.margin_h(rt[["axis.text.y"]]), .PAD_MM)
})

test_that("title and axis title margins take room from the panel", {
  p <- mg_base()
  base <- mg_panel(p)
  # (px at 96 dpi: 1 mm is 96 / 25.4 px)
  px <- 96 / 25.4
  # 10 mm more above and below the title: the panel starts 20 mm lower
  tall <- mg_panel(
    p |> theme(plot.title = element_text(margin = c(10 + 1.4, 0, 10 + 1.4, 0)))
  )
  expect_equal(tall$y0 - base$y0, 20 * px, tolerance = 1e-6)
  expect_equal(tall$y1, base$y1, tolerance = 1e-6)
  # 5 mm more above the x title: the panel ends 5 mm higher
  xt <- mg_panel(
    p |> theme(axis.title.x = element_text(margin = c(5.7, 0, 0.7, 0)))
  )
  expect_equal(base$y1 - xt$y1, 5 * px, tolerance = 1e-6)
  # 6 mm more beside the y title: the panel starts 6 mm further right
  yt <- mg_panel(
    p |> theme(axis.title.y = element_text(margin = c(0, 6.7, 0, 0.7)))
  )
  expect_equal(yt$x0 - base$x0, 6 * px, tolerance = 1e-6)
})

test_that("unequal margins move a title off the centre of its track", {
  p <- mg_base()
  y_of <- function(p, label) {
    tx <- drawn_text(vellum::as_vellum_scene(p))
    tx$y0[tx$label == label][1]
  }
  px <- 96 / 25.4
  # the same room (4 mm in all), the text 1.5 mm higher in it
  up <- p |> theme(plot.caption = element_text(margin = c(0.5, 0, 3.5, 0)))
  eq <- p |> theme(plot.caption = element_text(margin = c(2, 0, 2, 0)))
  expect_equal(
    y_of(eq, "A caption") - y_of(up, "A caption"),
    1.5 * px,
    tolerance = 1e-6
  )
  expect_equal(mg_panel(up), mg_panel(eq))
})

test_that("a margin set on a parent element does not reach the leaves, as in ggplot2", {
  p <- mg_base()
  expect_equal(
    mg_panel(p |> theme(axis.title = element_text(margin = c(20, 20, 20, 20)))),
    mg_panel(p)
  )
})

test_that("strip text margins size the strips and the width labels wrap to", {
  p <- vplot(mtcars, width = 5, height = 4) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~cyl)
  strip_h <- function(p) {
    tk <- .plan_plot(p, ctx = NULL)$tracks
    tk$mm[tk$id == "strip-wrap"][1]
  }
  expect_equal(
    strip_h(
      p |> theme(strip.text = element_text(margin = c(4.4, 1.4, 4.4, 1.4)))
    ) -
      strip_h(p),
    6
  )
})

test_that("a secondary axis title mirrors its axis's margins", {
  el <- element_text(margin = c(1, 2, 3, 4))
  expect_identical(.mirror_margin(el, "v")@margin, c(3, 2, 1, 4))
  expect_identical(.mirror_margin(el, "h")@margin, c(1, 4, 3, 2))
  expect_identical(.margin_shift(el), c(1, 1))
  expect_identical(.el_margin(element_blank()), c(0, 0, 0, 0))
})

test_that("a row strip's width takes its left and right margins", {
  p <- vplot(mtcars, width = 5, height = 4) |>
    mark_point(x = wt, y = mpg) |>
    facet_grid(rows = vars(cyl))
  strip_w <- function(p) {
    tk <- .plan_plot(p, ctx = NULL)$tracks
    tk$mm[tk$id == "strip-row"][1]
  }
  # 20 mm more left and right, none more above and below
  wide <- p |>
    theme(strip.text = element_text(margin = c(1.4, 11.4, 1.4, 11.4)))
  expect_equal(strip_w(wide) - strip_w(p), 20)
  tall <- p |>
    theme(strip.text = element_text(margin = c(11.4, 1.4, 11.4, 1.4)))
  expect_equal(strip_w(tall), strip_w(p))
})

test_that("a margin is millimetres, or a ggplot2 margin() converted from points", {
  expect_identical(element_text(margin = 2)@margin, c(2, 2, 2, 2))
  expect_identical(element_text(margin = c(1, 2))@margin, c(1, 2, 1, 2))
  pt <- 25.4 / 72.27
  u <- structure(
    grid::unit(c(20, 0, 10, 0), "pt"),
    class = c("margin", class(grid::unit(1, "pt")))
  )
  expect_equal(element_text(margin = u)@margin, c(20, 0, 10, 0) * pt)
  expect_equal(element_text(margin = grid::unit(1, "cm"))@margin, rep(10, 4))
  expect_snapshot(error = TRUE, {
    element_text(margin = "a")
    element_text(margin = -1)
    element_text(margin = 1:3)
    element_text(margin = grid::unit(1, "npc"))
    element_text(margin = grid::unit(-1, "pt"))
  })
})

test_that("strip labels wrap to the panel width less the strip margins", {
  labs <- "A rather long facet label that has to wrap"
  rt <- .resolve_theme(.theme_default())
  expect_equal(.strip_wrap_fit(labs, rt, 30, Inf), 30 - 2 * .PAD_MM)
  rt[["strip.text.x"]]@margin <- c(1, 5, 1, 4)
  expect_equal(.strip_wrap_fit(labs, rt, 30, Inf), 21)
  # and the wrapped strip is as tall as its lines and its top and bottom
  h1 <- .strip_wrapped_h(labs, rt[["strip.text.x"]], 21)
  rt[["strip.text.x"]]@margin <- c(6, 5, 6, 4)
  expect_equal(.strip_wrapped_h(labs, rt[["strip.text.x"]], 21) - h1, 10)
})

test_that("an x title wraps to its room less its own left and right margins", {
  name <- "A rather long x axis title that has to wrap across the panel width"
  el <- .resolve_theme(.theme_default())[["axis.title.x"]]
  expect_equal(.xtitle_fit(name, el, 60)$wrap, 60)
  el@margin <- c(1, 10, 1, 5)
  expect_equal(.xtitle_fit(name, el, 60)$wrap, 45)
  # and laid out, a plot's title wraps 12 mm short of the room at each end
  wrap_of <- function(m) {
    p <- vplot(mtcars, width = 4, height = 4) |>
      mark_point(x = wt, y = mpg) |>
      labs(x = name) |>
      theme(axis.title.x = element_text(margin = c(1, m, 1, m)))
    .plan_plot(p, ctx = NULL)$lay$xtitle_wrap_mm
  }
  expect_equal(wrap_of(0) - wrap_of(12), 24)
  # in an aligned composition cell too, which wraps it as the lone plot
  # does in the cell's share of the page (without a plot margin, which the
  # lone plot's title may reach into and a cell's not)
  q <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    labs(x = name) |>
    theme(
      axis.title.x = element_text(margin = c(1, 12, 1, 12)),
      plot.margin = 0
    )
  title_of <- function(x) {
    tx <- drawn_text(vellum::as_vellum_scene(x))
    tx$label[startsWith(tx$label, "A rather")]
  }
  lone <- q
  lone@width <- 4
  lone@height <- 3
  expect_identical(
    title_of(theme(vconcat(q, q, width = 4, height = 6), plot.margin = 0)),
    rep(title_of(lone), 2)
  )
  expect_match(title_of(lone), "\n")
})

test_that("a y title wraps to the panel height less its own top and bottom margins", {
  name <- "A long y axis title that has to wrap along the panel height"
  wrap_of <- function(m) {
    p <- vplot(mtcars, width = 4, height = 3) |>
      mark_point(x = wt, y = mpg) |>
      labs(y = name) |>
      theme(axis.title.y = element_text(margin = c(m, 1, m, 1)))
    .plan_plot(p, ctx = NULL)$lay$ytitle_wrap_mm
  }
  expect_equal(wrap_of(0) - wrap_of(8), 16)
})

test_that("a title's side margin that keeps it off the legend column keeps it full width", {
  d <- data.frame(x = 1:16, y = 1:16, g = factor(sprintf("level %02d", 1:16)))
  title_x1 <- function(r) {
    p <- vplot(d, width = 6, height = 3) |>
      mark_point(x = x, y = y, colour = g) |>
      labs(title = "Short title") |>
      theme(
        plot.title.position = "plot",
        plot.title = element_text(hjust = 1, margin = c(1.4, r, 1.4, 0))
      )
    tx <- drawn_text(vellum::as_vellum_scene(p))
    tx$x1[tx$label == "Short title"]
  }
  px <- 96 / 25.4
  # (flush right, the title reaches the legend column and steps off it; 70
  # mm in from the right, it clears the legend and spans the page)
  page_right <- 6 * 96 - 5.5 / 72.27 * 96
  expect_lt(title_x1(0), page_right - 30 * px)
  expect_near(title_x1(70), page_right - 70 * px, 0.5)
})

test_that("an aligned cell's y title goes when its margins take all of its rows", {
  long <- "A long y axis title that has to wrap along the panels"
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    labs(y = long) |>
    scale_y_continuous(
      sec.axis = sec_axis(~ . * 2, name = paste(long, "again"))
    )
  drawn <- function(m) {
    q <- p |> theme(axis.title.y = element_text(margin = c(m, 1, m, 1)))
    s <- layout_scene(hconcat(q, q, width = 6, height = 2.5))
    list(
      n = sum(startsWith(drawn_text(s)$label, "A long")),
      warnings = scene_warnings(s)
    )
  }
  n <- vapply(c(0, 8, 30), function(m) drawn(m)$n, 0L)
  # wider margins never bring a title back
  expect_identical(n, sort(n, decreasing = TRUE))
  expect_identical(n[3], 0L)
  expect_match(drawn(30)$warnings, "cell y-axis titles", fixed = TRUE)
})

test_that("an NA margin side keeps the element's own default margin", {
  skip_if_not_installed("ggplot2", "3.5.2")
  el <- element_text(margin = ggplot2::margin_part(t = 20))
  expect_equal(el@margin, c(20 * 25.4 / 72.27, NA, NA, NA))
  rt <- .resolve_theme((vplot(mtcars) |> theme(axis.title.x = el))@theme)
  def <- .TEXT_MARGINS[["axis.title.x"]]
  expect_equal(rt[["axis.title.x"]]@margin, c(20 * 25.4 / 72.27, def[2:4]))
  expect_identical(.el_margin(element_text(margin = c(1, NA))), c(1, 0, 1, 0))
})

test_that("an NA text margin side keeps the margin an earlier theme() call set", {
  skip_if_not_installed("ggplot2", "3.5.2")
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    theme(axis.title.x = element_text(margin = c(1, 2, 3, 4)))
  q <- theme(
    p,
    axis.title.x = element_text(margin = ggplot2::margin_part(t = 20))
  )
  rt <- .resolve_theme(q@theme)
  expect_equal(rt[["axis.title.x"]]@margin, c(20 * 25.4 / 72.27, 2, 3, 4))
  # over a complete theme too
  r <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    theme_bw() |>
    theme(plot.title = element_text(margin = c(1, 2, 3, 4))) |>
    theme(plot.title = element_text(margin = c(NA, NA, 9, NA)))
  expect_equal(.resolve_theme(r@theme)[["plot.title"]]@margin, c(1, 2, 9, 4))
})

test_that("tick label margins take room from the panel and set the gap from the ticks", {
  p <- mg_base()
  base <- mg_panel(p)
  px <- 96 / 25.4
  # 5 mm more between the x ticks and their labels: the panel ends 5 mm
  # higher, and the labels sit 5 mm further below it
  xm <- p |> theme(axis.text.x = element_text(margin = c(5.7, 0, 0.7, 0)))
  expect_equal(base$y1 - mg_panel(xm)$y1, 5 * px, tolerance = 1e-4)
  lab_y <- function(p) {
    tx <- drawn_text(vellum::as_vellum_scene(p))
    pn <- mg_panel(p)
    tx$y0[tx$label == "3"][1] - pn$y1
  }
  expect_equal(lab_y(xm) - lab_y(p), 5 * px, tolerance = 1e-4)
  # 4 mm more beside the y labels: the panel starts 4 mm further right
  ym <- p |> theme(axis.text.y = element_text(margin = c(0, 0.7, 0, 4.7)))
  expect_equal(mg_panel(ym)$x0 - base$x0, 4 * px, tolerance = 1e-4)
  # (a margin set on axis.text does not reach the leaves, as in ggplot2)
  expect_equal(
    mg_panel(p |> theme(axis.text = element_text(margin = c(9, 9, 9, 9)))),
    base
  )
})

test_that("a secondary axis's tick labels mirror the primary's margins", {
  p <- vplot(mtcars, width = 5, height = 4) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(sec.axis = dup_axis())
  px <- 96 / 25.4
  top_gap <- function(p) {
    tx <- drawn_text(vellum::as_vellum_scene(p))
    pn <- mg_panel(p)
    pn$y0 - max(tx$y1[tx$label == "3"])
  }
  wide <- p |> theme(axis.text.x = element_text(margin = c(3.7, 0, 0.7, 0)))
  expect_equal(top_gap(wide) - top_gap(p), 3 * px, tolerance = 1e-4)
})

test_that("legend title and label margins set their gaps from the keys", {
  p <- vplot(mtcars, width = 5, height = 4) |>
    mark_point(x = wt, y = mpg, colour = factor(cyl))
  m0 <- .legend_metrics(.resolve_theme(.theme_of(p)))
  expect_identical(c(m0$title_gap, m0$lab_gap), c(1.2, 1.6))
  expect_identical(m0$text_margin, rep(1.6, 4))
  q <- p |>
    theme(
      legend.title = element_text(margin = c(0, 0, 4, 0)),
      legend.text = element_text(margin = c(0, 0, 0, 3))
    )
  m1 <- .legend_metrics(.resolve_theme(.theme_of(q)))
  expect_identical(c(m1$title_gap, m1$lab_gap), c(4, 3))
  px <- 96 / 25.4
  x_of <- function(p, label) {
    tx <- drawn_text(vellum::as_vellum_scene(p))
    tx$x0[tx$label == label][1]
  }
  y_of <- function(p, label) {
    tx <- drawn_text(vellum::as_vellum_scene(p))
    tx$y0[tx$label == label][1]
  }
  # the labels sit 1.4 mm further from their keys, the keys 2.8 mm further
  # below the title
  expect_equal(
    (x_of(q, "6") - x_of(q, "factor(cyl)")) -
      (x_of(p, "6") - x_of(p, "factor(cyl)")),
    1.4 * px,
    tolerance = 1e-3
  )
  expect_equal(
    (y_of(q, "6") - y_of(q, "factor(cyl)")) -
      (y_of(p, "6") - y_of(p, "factor(cyl)")),
    2.8 * px,
    tolerance = 1e-3
  )
})

test_that("a secondary axis's elements style it alone", {
  p <- vplot(mtcars, width = 5, height = 4) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(sec.axis = dup_axis()) |>
    scale_y_continuous(sec.axis = dup_axis())
  q <- p |>
    theme(
      axis.text.x.top = element_text(colour = "red"),
      axis.title.y.right = element_text(margin = c(0, 0.7, 0, 5.7))
    )
  pn <- mg_panel(q)
  svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(q))
  red <- regmatches(svg, gregexpr('<text[^>]*fill="#ff0000"[^>]*>[^<]*', svg))[[
    1
  ]]
  # the four top labels, and no other text
  expect_identical(sub(".*>", "", red), c("2", "3", "4", "5"))
  # 5 mm more left of the right y title: the panel ends 5 mm further left
  px <- 96 / 25.4
  expect_equal(mg_panel(p)$x1 - pn$x1, 5 * px, tolerance = 1e-4)
  expect_equal(mg_panel(p)$x0, pn$x0, tolerance = 1e-4)
})

test_that("a legend label's gap is its margin on the side facing the key", {
  m <- list(lab_gap = 4, text_margin = c(1, 2, 3, 4))
  expect_identical(.lab_gap(m), 4)
  expect_identical(.lab_gap(m, before = TRUE), 2)
  expect_identical(.lab_gap(m, horizontal = TRUE), 1)
  expect_identical(.lab_gap(m, before = TRUE, horizontal = TRUE), 3)
  # a wide left margin on a bottom colour bar leaves the label spacing
  # along the bar alone: the legend still fits a small plot
  p <- vplot(pressure, width = 3.2, height = 2.6) |>
    mark_line(x = temperature, y = pressure, color = pressure) |>
    theme(
      legend.position = "bottom",
      legend.text = element_text(margin = c(1.6, 1.6, 1.6, 6))
    )
  s <- vellum::as_vellum_scene(p)
  expect_false(any(grepl("legend", attr(s, "warnings") %||% character())))
  expect_no_warning(vellum::as_vellum_scene(p))
  tx <- drawn_text(s)
  expect_true(any(
    tx$label %in% c("200", "400", "600", "800")[-1] & tx$y0 > 150
  ))
  # under the bar, the labels' top margin is their gap from it
  y_lab <- function(q) {
    tx <- drawn_text(vellum::as_vellum_scene(q))
    max(tx$y0[tx$label == "400"]) - max(tx$y0[tx$label == "pressure"])
  }
  low <- p |>
    theme(legend.text = element_text(margin = c(4.6, 1.6, 1.6, 1.6)))
  expect_equal(y_lab(low) - y_lab(p), 3 * 96 / 25.4, tolerance = 1e-3)
})

test_that("row and column strips take their own elements", {
  p <- vplot(mtcars, width = 5, height = 4) |>
    mark_point(x = wt, y = mpg) |>
    facet_grid(rows = vars(cyl), cols = vars(am))
  tracks <- function(p) {
    tk <- .plan_plot(p, ctx = NULL)$tracks
    c(
      col = tk$mm[tk$id == "strip-col"][1],
      row = tk$mm[tk$id == "strip-row"][1]
    )
  }
  base <- tracks(p)
  # a column strip margin leaves the row strips as they are
  m <- tracks(
    p |> theme(strip.text.x = element_text(margin = c(6.4, 1.4, 6.4, 1.4)))
  )
  expect_equal(m[["col"]] - base[["col"]], 10)
  expect_equal(m[["row"]], base[["row"]])
  # a level row strip is as wide as its widest label
  d <- transform(mtcars, cyl = paste("cylinders", cyl))
  level <- vplot(d, width = 5, height = 4) |>
    mark_point(x = wt, y = mpg) |>
    facet_grid(rows = vars(cyl), cols = vars(am)) |>
    theme(strip.text.y = element_text(angle = 0))
  expect_gt(tracks(level)[["row"]], base[["row"]] + 5)
  tx <- drawn_text(vellum::as_vellum_scene(level))
  row_lab <- tx[tx$label == "cylinders 4", ]
  expect_lt(row_lab$y1 - row_lab$y0, row_lab$x1 - row_lab$x0)
  # the row strips' background alone
  svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(
    p |> theme(strip.background.y = element_rect(fill = "gold"))
  ))
  expect_length(gregexpr('fill="#ffd700"', svg)[[1]], 3L)
})

test_that("strip.text.x's angle turns the column strips, which grow to fit", {
  d <- transform(mtcars, am = ifelse(am == 1, "manual gearbox", "automatic"))
  p <- vplot(d, width = 5, height = 4) |>
    mark_point(x = wt, y = mpg) |>
    facet_grid(cols = vars(am))
  strip_h <- function(p) {
    tk <- .plan_plot(p, ctx = NULL)$tracks
    tk$mm[tk$id == "strip-col"][1]
  }
  up <- p |> theme(strip.text.x = element_text(angle = 90))
  expect_gt(strip_h(up), strip_h(p) + 10)
  tx <- drawn_text(vellum::as_vellum_scene(up))
  lab <- tx[tx$label == "manual gearbox", ]
  expect_gt(lab$y1 - lab$y0, lab$x1 - lab$x0)
})

test_that("an NA strip margin side fills from strip.text's margin", {
  rt <- .resolve_theme(
    .merge_theme(
      .theme_default(),
      list(
        strip.text = element_text(margin = c(3, 3, 3, 3)),
        strip.text.x = element_text(margin = c(NA, 1, NA, 1))
      )
    )
  )
  expect_identical(rt[["strip.text.x"]]@margin, c(3, 1, 3, 1))
})

test_that("a plot's legend margins leave its wrapped strips and x tick labels alone", {
  # the wrap caps are shares of the page height less the plot margins, as
  # a composition cell's are shares of its row; no legend is drawn, so a
  # plot with wide legend margins wraps exactly as one with the default
  d <- data.frame(
    x = rep(
      c(
        "a fairly long category name",
        "another long category label",
        "third long category here",
        "and a fourth long one"
      ),
      2
    ),
    y = 1:8,
    f = rep(
      c(
        "a facet label that is long enough to need wrapping in its strip",
        "short"
      ),
      each = 4
    )
  )
  p <- vplot(d, width = 3) |>
    mark_bar(x = x, y = y, stat = "identity") |>
    facet_wrap(~f)
  labels_of <- function(q) sort(drawn_text(layout_scene(q))$label)
  for (h in seq(1.5, 3, by = 0.1)) {
    q <- p
    q@height <- h
    expect_identical(
      labels_of(q |> theme(legend.margin = c(15, 2, 15, 2))),
      labels_of(q),
      info = paste(h, "in")
    )
  }
})
