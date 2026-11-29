# Scale labels: `labels` on the continuous size / alpha / linewidth scales
# (VP-211), label functions on binned scales (VP-216) and plotmath labels
# (VP-218).

build <- function(p) vellumplot:::.build_panels(p)
pts <- vplot(mtcars) |>
  mark_point(x = wt, y = mpg, size = hp, alpha = qsec)

test_that("scale_size(), scale_size_area() and scale_alpha() take labels", {
  sz <- build(pts |> scale_size(labels = scales::label_dollar()))$scales$size
  expect_identical(sz$legend_labels, scales::label_dollar()(sz$legend_breaks))

  area <- build(
    pts |> scale_size_area(breaks = c(100, 200, 300), labels = c("a", "b", "c"))
  )$scales$size
  expect_identical(area$legend_labels, c("a", "b", "c"))

  al <- build(
    pts |> scale_alpha(labels = scales::label_number(suffix = " s"))
  )$scales$alpha
  expect_true(all(endsWith(al$legend_labels, " s")))

  rad <- build(pts |> scale_radius(labels = scales::label_comma()))$scales$size
  expect_length(rad$legend_labels, length(rad$legend_breaks))
})

test_that("scale_linewidth() takes labels", {
  p <- vplot(mtcars) |>
    mark_line(x = wt, y = mpg, linewidth = hp) |>
    scale_linewidth(labels = function(b) paste(b, "hp"))
  lw <- build(p)$scales$linewidth
  expect_identical(lw$legend_labels, paste(lw$legend_breaks, "hp"))
})

test_that("the range scales refuse labels of the wrong kind", {
  expect_error(scale_size(pts, labels = mean ~ x), "labels")
  # a vector must still match the breaks
  expect_error(
    build(pts |> scale_size(breaks = c(100, 200), labels = "a")),
    "one entry per break"
  )
  expect_error(
    build(pts |> scale_size_area(breaks = c(100, 200), labels = "a")),
    "one entry per break"
  )
  expect_error(
    build(pts |> scale_alpha(breaks = c(16, 18, 20), labels = c("a", "b"))),
    "one entry per break"
  )
  expect_error(
    build(
      vplot(mtcars) |>
        mark_line(x = wt, y = mpg, linewidth = hp) |>
        scale_linewidth(breaks = c(100, 200), labels = "a")
    ),
    "one entry per break"
  )
})

test_that("factor labels and NA from a labelling function", {
  sz <- build(
    pts |> scale_size(breaks = c(100, 200), labels = factor(c("lo", "hi")))
  )$scales$size
  expect_identical(sz$legend_labels, c("lo", "hi"))
  # a missing label is drawn blank, as in ggplot2
  na <- build(
    pts |> scale_size(labels = function(b) ifelse(b > 200, NA, b))
  )$scales$size
  expect_identical(na$legend_labels[na$legend_breaks > 200], c("", ""))
  rich <- build(
    pts |>
      scale_size(
        breaks = c(100, 200),
        labels = function(b) list(tex("\\alpha"), NA)
      )
  )$scales$size
  expect_identical(rich$legend_labels[[2]], "")
})

test_that("binned colour scales apply a label function to the boundaries", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp * 100)
  sc <- build(
    p |> scale_color_binned(labels = scales::label_comma())
  )$scales$color
  expect_identical(sc$labels[1:2], c("[5,000, 10,000]", "(10,000, 15,000]"))
  expect_identical(sc$bin_labels, scales::label_comma()(sc$breaks))

  st <- build(
    p |> scale_color_steps(labels = scales::label_comma())
  )$scales$color
  expect_identical(st$labels, sc$labels)

  # a classic style closes classes on the left
  q <- build(
    p |>
      scale_color_binned(style = "equal", n = 2, labels = function(b) b / 100)
  )$scales$color
  expect_match(q$labels[1], "^\\[52, ")
  expect_match(q$labels[2], "\\]$")

  # a function must give one label per boundary
  expect_error(
    build(p |> scale_color_binned(labels = function(b) "x")),
    "one label per boundary"
  )
})

test_that("binned default labels avoid scientific notation", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp * 100)
  sc <- build(p |> scale_color_binned())$scales$color
  expect_false(any(grepl("e+", sc$labels, fixed = TRUE)))
  expect_identical(sc$labels[2], "(10000, 15000]")
  expect_null(sc$bin_labels)
  # computed boundaries keep four significant digits, written out from 1e4
  # (main printed "1.235e+04"), with more digits only to tell two apart
  expect_identical(
    vellumplot:::.interval_labels(c(0, 12345.6, 2e5)),
    c("[0, 12350)", "[12350, 200000]")
  )
  expect_identical(
    vellumplot:::.interval_labels(c(1000, 1000.4, 1001)),
    c("[1000, 1000.4)", "[1000.4, 1001]")
  )
  expect_identical(
    vellumplot:::.interval_labels(c(0.12345, 0.5)),
    "[0.1235, 0.5]"
  )
  # very large and very small boundaries stay scientific
  expect_identical(
    vellumplot:::.interval_labels(c(-1e-5, 0, 1e15)),
    c("[-1e-05, 0)", "[0, 1e+15]")
  )
})

test_that("user breaks are labelled exactly, computed ones as before", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = wt)
  # decimal user breaks keep every digit (3.697 sits in "[3.695, 4.22)")
  ub <- build(
    p |>
      scale_color_binned(
        style = "quantile",
        breaks = c(1.5, 3.075, 3.695, 4.22, 5.5)
      )
  )$scales$color
  expect_identical(
    ub$labels,
    c("[1.5, 3.075)", "[3.075, 3.695)", "[3.695, 4.22)", "[4.22, 5.5]")
  )
  expect_identical(ub$bin_labels, c("1.5", "3.075", "3.695", "4.22", "5.5"))
  # extended style: user breaks exact, the data-range extremes computed
  ul <- build(
    p |>
      scale_color_steps(breaks = c(3.075, 3.695, 4.22)) |>
      guides(color = guide_coloursteps())
  )$scales$color
  expect_identical(ul$bin_labels[2:4], c("3.075", "3.695", "4.22"))
  expect_identical(
    ul$bin_labels[c(1, 5)],
    vellumplot:::.steps_break_labels(list(breaks = ul$breaks))[c(1, 5)]
  )
  expect_identical(vellumplot:::.steps_break_labels(ul), ul$bin_labels)
  expect_match(ul$labels[2], "^\\(3.075, 3.695\\]$")
  # quantile (computed) breaks: four digits in the class labels, the stepped
  # bar formatting them as on main (three digits, no bin_labels)
  q <- p |>
    scale_color_binned(style = "quantile", n = 3) |>
    guides(color = guide_coloursteps())
  qs <- build(q)$scales$color
  expect_null(qs$bin_labels)
  expect_identical(
    qs$labels,
    vellumplot:::.interval_labels(qs$breaks, right = FALSE)
  )
  expect_identical(
    vellumplot:::.steps_break_labels(qs),
    vapply(
      qs$breaks,
      function(x) format(x, digits = 3, scientific = FALSE, trim = TRUE),
      ""
    )
  )
  # default (nice) boundaries read as on main (formatC "g", four digits)
  # wherever main was not scientific
  for (v in list(mtcars$mpg, mtcars$hp, faithful$waiting, mtcars$wt)) {
    sc <- build(
      vplot(data.frame(x = seq_along(v), v = v)) |>
        mark_point(x = x, y = v, color = v) |>
        scale_color_binned()
    )$scales$color
    old <- trimws(formatC(sc$breaks, format = "g", digits = 4))
    keep <- !grepl("e", old)
    expect_identical(
      vellumplot:::.format_bin_breaks(sc$breaks)[keep],
      old[keep]
    )
  }
})

test_that("missing labels in a literal vector are blank", {
  x <- build(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      scale_x_continuous(breaks = 2:4, labels = c("a", NA, "c"))
  )$scales$x
  expect_identical(x$labels, c("a", "", "c"))
  d <- build(
    vplot(mtcars) |>
      mark_point(x = factor(cyl), y = mpg) |>
      scale_x_discrete(labels = c(`4` = "four", `6` = NA))
  )$scales$x
  expect_identical(d$labels, c("four", "", "8"))
})

test_that("scale_size_binned() applies a label function", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, size = hp * 100) |>
    scale_size_binned(labels = scales::label_comma())
  sz <- build(p)$scales$size
  expect_identical(sz$legend_labels[1], "[5,000, 10,000]")
  expect_identical(sz$bin_labels, scales::label_comma()(sz$bin_breaks))
})

test_that("stepped and bins legends label boundaries with the function", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp * 100) |>
    scale_color_binned(labels = scales::label_comma())
  steps <- build(p |> guides(color = guide_coloursteps()))$scales$color
  expect_identical(
    vellumplot:::.steps_break_labels(steps),
    scales::label_comma()(steps$breaks)
  )
  rev <- build(
    p |> guides(color = guide_coloursteps(reverse = TRUE))
  )$scales$color
  expect_identical(rev$bin_labels, rev(steps$bin_labels))

  # a reversed horizontal stepped bar draws its boundary labels high to low
  h <- p |>
    guides(color = guide_coloursteps(reverse = TRUE)) |>
    theme(legend.position = "bottom")
  nodes <- as.data.frame(
    vellum:::.scene_to_backend(vellum::as_vellum_scene(h))$lint_table()
  )
  txt <- nodes[nodes$kind == "text" & grepl(",", nodes$label), ]
  expect_identical(
    txt$label[order(txt$x0)],
    rev(scales::label_comma()(steps$breaks))
  )

  # a reversed swatch legend keeps the boundary labels in boundary order
  sw <- build(p |> guides(color = guide_legend(reverse = TRUE)))$scales$color
  expect_identical(sw$bin_labels, scales::label_comma()(sw$breaks))
  expect_identical(sw$labels, rev(build(p)$scales$color$labels))

  bins <- build(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, size = hp * 100) |>
      scale_size_binned(labels = scales::label_comma()) |>
      guides(size = guide_bins(reverse = TRUE))
  )$scales$size
  expect_identical(
    vellumplot:::.bins_labels(bins),
    scales::label_comma()(bins$bin_breaks)
  )
  expect_true(bins$bin_breaks[1] > bins$bin_breaks[2])
  for (q in list(
    p |> guides(color = guide_coloursteps()),
    p |>
      guides(color = guide_coloursteps()) |>
      theme(legend.position = "bottom")
  )) {
    expect_no_error(vellum::as_vellum_scene(q))
  }
})

test_that("plotmath labels are typeset as math (VP-218)", {
  d <- data.frame(x = 10^(1:6), y = 1:6)
  base <- vplot(d) |> mark_point(x = x, y = y)
  x <- build(base |> scale_x_log10(labels = scales::label_math()))$scales$x
  expect_true(all(vapply(x$labels, inherits, NA, "vellum::vellum_tex_label")))
  expect_identical(x$labels[[1]]@text, "10^10")

  y <- build(
    base |>
      scale_y_continuous(
        breaks = 1:4,
        labels = expression(alpha^2, beta[i], 3 %*% 10^4, paste("a", b))
      )
  )$scales$y
  expect_identical(
    vapply(y$labels, function(l) l@text, ""),
    c("\u03b1^2", "\u03b2_i", "3\u00d710^4", "ab")
  )

  # numbers stay text; an expression plotmath() cannot typeset is deparsed
  z <- build(
    base |>
      scale_y_continuous(breaks = 1:2, labels = expression(5, symbol("a")))
  )$scales$y
  expect_identical(z$labels, c("5", "symbol(\"a\")"))

  # legends take plotmath too, and the plot draws
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, size = hp) |>
    scale_size(breaks = c(100, 200), labels = expression(10^2, 2 %*% 10^2))
  sz <- build(p)$scales$size
  expect_true(inherits(sz$legend_labels[[2]], "vellum::vellum_tex_label"))
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that("plotmath labels on discrete and manual scales (VP-218)", {
  p <- vplot(mtcars) |>
    mark_point(
      x = factor(cyl),
      y = mpg,
      color = factor(gear),
      shape = factor(am)
    )
  is_tex <- function(l) inherits(l, "vellum::vellum_tex_label")
  # from a labelling function
  x <- build(
    p |> scale_x_discrete(labels = function(l) parse(text = paste0(l, "^2")))
  )$scales$x
  expect_true(all(vapply(x$labels, is_tex, NA)))
  expect_identical(x$labels[[1]]@text, "4^2")
  # a vector named by level: unnamed levels keep their text
  nm <- build(
    p |> scale_x_discrete(labels = c(`4` = expression(alpha)))
  )$scales$x
  expect_true(is_tex(nm$labels[[1]]))
  expect_identical(nm$labels[2:3], list("6", "8"))
  # literal expression() vectors on discrete, manual, hue and shape scales
  ex <- expression(a^1, b[2], gamma)
  expect_true(all(vapply(
    build(p |> scale_x_discrete(labels = ex))$scales$x$labels,
    is_tex,
    NA
  )))
  man <- build(
    p |> scale_color_manual(values = c("red", "blue", "green"), labels = ex)
  )$scales$color
  expect_true(all(vapply(man$labels, is_tex, NA)))
  # a vector named by level on a manual scale
  nmm <- build(
    p |>
      scale_color_manual(
        values = c("red", "blue", "green"),
        labels = c(`4` = expression(beta^2))
      )
  )$scales$color
  expect_true(is_tex(nmm$labels[[2]]))
  expect_identical(nmm$labels[c(1, 3)], list("3", "5"))
  expect_identical(nmm$labels[[2]]@text, "\u03b2^2")
  hue <- build(p |> scale_color_hue(labels = ex))$scales$color
  expect_true(all(vapply(hue$labels, is_tex, NA)))
  sh <- build(
    p |> scale_shape_manual(values = c(1, 2), labels = ex[1:2])
  )$scales$shape
  expect_true(all(vapply(sh$labels, is_tex, NA)))
  expect_no_error(vellum::as_vellum_scene(
    p |> scale_x_discrete(labels = ex) |> scale_color_hue(labels = ex)
  ))
})

test_that("math axis labels reach the panel meta as plain text", {
  d <- data.frame(x = 10^(1:6), y = 1:6)
  x <- build(
    vplot(d) |>
      mark_point(x = x, y = y) |>
      scale_x_log10(labels = scales::label_math())
  )$scales$x
  desc <- vellumplot:::.axis_scale_desc(x)
  expect_type(desc$labels, "character")
  expect_identical(desc$labels[1], "10^10")
  dx <- build(
    vplot(mtcars) |>
      mark_point(x = factor(cyl), y = mpg) |>
      scale_x_discrete(labels = expression(a^1, b[2], gamma))
  )$scales$x
  dd <- vellumplot:::.axis_scale_desc(dx)
  expect_identical(dd$labels, c("a^1", "b_2", "\u03b3"))
  expect_identical(dd$levels, c("4", "6", "8"))
})
