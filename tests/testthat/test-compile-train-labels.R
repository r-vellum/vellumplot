# Scale labels: `labels` on the continuous size / alpha / linewidth scales,
# label functions on binned scales and plotmath labels.

pts <- vplot(mtcars) |>
  mark_point(x = wt, y = mpg, size = hp, alpha = qsec)

test_that("scale_size(), scale_size_area() and scale_alpha() take labels", {
  sz <- build_panels(
    pts |> scale_size(labels = scales::label_dollar())
  )$scales$size
  expect_identical(sz$legend_labels, scales::label_dollar()(sz$legend_breaks))

  area <- build_panels(
    pts |> scale_size_area(breaks = c(100, 200, 300), labels = c("a", "b", "c"))
  )$scales$size
  expect_identical(area$legend_labels, c("a", "b", "c"))

  al <- build_panels(
    pts |> scale_alpha(labels = scales::label_number(suffix = " s"))
  )$scales$alpha
  expect_true(all(endsWith(al$legend_labels, " s")))

  rad <- build_panels(
    pts |> scale_radius(labels = scales::label_comma())
  )$scales$size
  expect_length(rad$legend_labels, length(rad$legend_breaks))
})

test_that("scale_linewidth() takes labels", {
  p <- vplot(mtcars) |>
    mark_line(x = wt, y = mpg, linewidth = hp) |>
    scale_linewidth(labels = function(b) paste(b, "hp"))
  lw <- build_panels(p)$scales$linewidth
  expect_identical(lw$legend_labels, paste(lw$legend_breaks, "hp"))
})

test_that("the range scales refuse labels of the wrong kind", {
  expect_error(scale_size(pts, labels = mean ~ x), "labels")
  # a vector must still match the breaks
  expect_error(
    build_panels(pts |> scale_size(breaks = c(100, 200), labels = "a")),
    "one entry per break"
  )
  expect_error(
    build_panels(pts |> scale_size_area(breaks = c(100, 200), labels = "a")),
    "one entry per break"
  )
  expect_error(
    build_panels(
      pts |> scale_alpha(breaks = c(16, 18, 20), labels = c("a", "b"))
    ),
    "one entry per break"
  )
  expect_error(
    build_panels(
      vplot(mtcars) |>
        mark_line(x = wt, y = mpg, linewidth = hp) |>
        scale_linewidth(breaks = c(100, 200), labels = "a")
    ),
    "one entry per break"
  )
})

test_that("factor labels and NA from a labelling function", {
  sz <- build_panels(
    pts |> scale_size(breaks = c(100, 200), labels = factor(c("lo", "hi")))
  )$scales$size
  expect_identical(sz$legend_labels, c("lo", "hi"))
  # a missing label is drawn blank, as in ggplot2
  na <- build_panels(
    pts |> scale_size(labels = function(b) ifelse(b > 200, NA, b))
  )$scales$size
  expect_identical(na$legend_labels[na$legend_breaks > 200], c("", ""))
  rich <- build_panels(
    pts |>
      scale_size(
        breaks = c(100, 200),
        labels = function(b) list(vl_tex("\\alpha"), NA)
      )
  )$scales$size
  expect_identical(rich$legend_labels[[2]], "")
})

test_that("binned colour scales apply a label function to the boundaries", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp * 100)
  sc <- build_panels(
    p |> scale_color_binned(labels = scales::label_comma(), show.limits = TRUE)
  )$scales$color
  expect_identical(sc$labels[1:2], c("[5,000, 10,000]", "(10,000, 15,000]"))
  expect_identical(sc$bin_labels, scales::label_comma()(sc$breaks))

  st <- build_panels(
    p |> scale_color_steps(labels = scales::label_comma(), show.limits = TRUE)
  )$scales$color
  expect_identical(st$labels, sc$labels)

  # a classic style closes classes on the left
  q <- build_panels(
    p |>
      scale_color_binned(style = "equal", n = 2, labels = function(b) b / 100)
  )$scales$color
  expect_match(q$labels[1], "^\\[52, ")
  expect_match(q$labels[2], "\\]$")

  # a function must give one label per break
  expect_error(
    build_panels(p |> scale_color_binned(labels = function(b) "x")),
    "one entry per break"
  )
})

test_that("binned colour scales take one label per break, as ggplot2 does", {
  d <- data.frame(x = 1:100, y = 1:100)
  p <- vplot(d) |> mark_point(x = x, y = y, color = y)
  sc <- build_panels(
    p |> scale_color_steps(breaks = c(40, 70), labels = c("forty", "seventy"))
  )$scales$color
  # the stepped bar labels the two breaks; its unlabelled ends are the limits
  expect_identical(sc$bin_labels[sc$bin_shown], c("forty", "seventy"))
  expect_identical(
    sc$labels,
    c("\u2264 forty", "(forty, seventy]", "> seventy")
  )
  expect_identical(
    guide_kinds(
      p |> scale_color_steps(breaks = c(40, 70), labels = c("forty", "seventy"))
    ),
    "color_steps"
  )
  # a label function gets the breaks, and the limits only when shown
  seen <- NULL
  f <- function(b) {
    seen <<- b
    paste0("<", b)
  }
  build_panels(p |> scale_color_steps(breaks = c(40, 70), labels = f))
  expect_identical(seen, c(40, 70))
  build_panels(
    p |> scale_color_steps(breaks = c(40, 70), labels = f, show.limits = TRUE)
  )
  expect_identical(seen, c(1, 40, 70, 100))
  # a vector names the breaks alone: show.limits is ignored, as in ggplot2
  expect_warning(
    sc <- build_panels(
      p |>
        scale_color_steps(
          breaks = c(40, 70),
          labels = c("forty", "seventy"),
          show.limits = TRUE
        )
    )$scales$color,
    class = "vellumplot_show_limits_ignored"
  )
  expect_identical(sc$bin_shown, c(FALSE, TRUE, TRUE, FALSE))
  expect_error(
    build_panels(
      p |> scale_color_steps(breaks = c(40, 70), labels = c("a", "b", "c"))
    ),
    "Got 3 labels for 2 breaks"
  )
})

test_that("binned default labels avoid scientific notation", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp * 100)
  sc <- build_panels(p |> scale_color_binned())$scales$color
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
  ub <- build_panels(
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
  ul <- build_panels(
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
  qs <- build_panels(q)$scales$color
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
    sc <- build_panels(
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
  x <- build_panels(
    cars_pts() |> scale_x_continuous(breaks = 2:4, labels = c("a", NA, "c"))
  )$scales$x
  expect_identical(x$labels, c("a", "", "c"))
  d <- build_panels(
    vplot(mtcars) |>
      mark_point(x = factor(cyl), y = mpg) |>
      scale_x_discrete(labels = c(`4` = "four", `6` = NA))
  )$scales$x
  expect_identical(d$labels, c("four", "", "8"))
})

test_that("scale_size_binned() applies a label function", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, size = hp * 100) |>
    scale_size_binned(labels = scales::label_comma(), show.limits = TRUE)
  sz <- build_panels(p)$scales$size
  expect_identical(sz$legend_labels[1], "[5,000, 10,000]")
  expect_identical(sz$bin_labels, scales::label_comma()(sz$bin_breaks))
})

test_that("stepped and bins legends label boundaries with the function", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp * 100) |>
    scale_color_binned(labels = scales::label_comma(), show.limits = TRUE)
  steps <- build_panels(p |> guides(color = guide_coloursteps()))$scales$color
  expect_identical(
    vellumplot:::.steps_break_labels(steps),
    scales::label_comma()(steps$breaks)
  )
  rev <- build_panels(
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
  sw <- build_panels(
    p |> guides(color = guide_legend(reverse = TRUE))
  )$scales$color
  expect_identical(sw$bin_labels, scales::label_comma()(sw$breaks))
  expect_identical(sw$labels, rev(build_panels(p)$scales$color$labels))

  bins <- build_panels(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, size = hp * 100) |>
      scale_size_binned(labels = scales::label_comma()) |>
      guides(size = guide_bins(reverse = TRUE))
  )$scales$size
  # the label function labels the breaks; the unlabelled limits at the ends
  # keep their plain format
  inner <- seq_along(bins$bin_breaks)[-c(1, length(bins$bin_breaks))]
  expect_identical(
    vellumplot:::.bins_labels(bins)[inner],
    scales::label_comma()(bins$bin_breaks[inner])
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

test_that("plotmath labels are typeset as math", {
  d <- data.frame(x = 10^(1:6), y = 1:6)
  base <- vplot(d) |> mark_point(x = x, y = y)
  x <- build_panels(
    base |> scale_x_log10(labels = scales::label_math())
  )$scales$x
  expect_true(all(vapply(x$labels, inherits, NA, "vellum::vellum_tex_label")))
  # (the first break, as ggplot2's over the padded range, is 100)
  expect_identical(x$labels[[1]]@text, "10^100")

  y <- build_panels(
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

  # numbers stay text; an expression vl_plotmath() cannot typeset is deparsed
  z <- build_panels(
    base |>
      scale_y_continuous(breaks = 1:2, labels = expression(5, symbol("a")))
  )$scales$y
  expect_identical(z$labels, c("5", "symbol(\"a\")"))

  # legends take plotmath too, and the plot draws
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, size = hp) |>
    scale_size(breaks = c(100, 200), labels = expression(10^2, 2 %*% 10^2))
  sz <- build_panels(p)$scales$size
  expect_true(inherits(sz$legend_labels[[2]], "vellum::vellum_tex_label"))
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that("plotmath labels on discrete and manual scales", {
  p <- vplot(mtcars) |>
    mark_point(
      x = factor(cyl),
      y = mpg,
      color = factor(gear),
      shape = factor(am)
    )
  is_tex <- function(l) inherits(l, "vellum::vellum_tex_label")
  # from a labelling function
  x <- build_panels(
    p |> scale_x_discrete(labels = function(l) parse(text = paste0(l, "^2")))
  )$scales$x
  expect_true(all(vapply(x$labels, is_tex, NA)))
  expect_identical(x$labels[[1]]@text, "4^2")
  # a vector named by level: unnamed levels keep their text
  nm <- build_panels(
    p |> scale_x_discrete(labels = c(`4` = expression(alpha)))
  )$scales$x
  expect_true(is_tex(nm$labels[[1]]))
  expect_identical(nm$labels[2:3], list("6", "8"))
  # literal expression() vectors on discrete, manual, hue and shape scales
  ex <- expression(a^1, b[2], gamma)
  expect_true(all(vapply(
    build_panels(p |> scale_x_discrete(labels = ex))$scales$x$labels,
    is_tex,
    NA
  )))
  man <- build_panels(
    p |> scale_color_manual(values = c("red", "blue", "green"), labels = ex)
  )$scales$color
  expect_true(all(vapply(man$labels, is_tex, NA)))
  # a vector named by level on a manual scale
  nmm <- build_panels(
    p |>
      scale_color_manual(
        values = c("red", "blue", "green"),
        labels = c(`4` = expression(beta^2))
      )
  )$scales$color
  expect_true(is_tex(nmm$labels[[2]]))
  expect_identical(nmm$labels[c(1, 3)], list("3", "5"))
  expect_identical(nmm$labels[[2]]@text, "\u03b2^2")
  hue <- build_panels(p |> scale_color_hue(labels = ex))$scales$color
  expect_true(all(vapply(hue$labels, is_tex, NA)))
  sh <- build_panels(
    p |> scale_shape_manual(values = c(1, 2), labels = ex[1:2])
  )$scales$shape
  expect_true(all(vapply(sh$labels, is_tex, NA)))
  expect_no_error(vellum::as_vellum_scene(
    p |> scale_x_discrete(labels = ex) |> scale_color_hue(labels = ex)
  ))
})

test_that("math axis labels reach the panel meta as plain text", {
  d <- data.frame(x = 10^(1:6), y = 1:6)
  x <- build_panels(
    vplot(d) |>
      mark_point(x = x, y = y) |>
      scale_x_log10(labels = scales::label_math())
  )$scales$x
  desc <- vellumplot:::.axis_scale_desc(x)
  expect_type(desc$labels, "character")
  expect_identical(desc$labels[1], "10^100")
  dx <- build_panels(
    vplot(mtcars) |>
      mark_point(x = factor(cyl), y = mpg) |>
      scale_x_discrete(labels = expression(a^1, b[2], gamma))
  )$scales$x
  dd <- vellumplot:::.axis_scale_desc(dx)
  expect_identical(dd$labels, c("a^1", "b_2", "\u03b3"))
  expect_identical(dd$levels, c("4", "6", "8"))
})

test_that("labels = waiver() gives the default labels on every scale", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp, size = qsec)
  def <- build_panels(p)$scales
  w <- build_panels(
    p |>
      scale_x_continuous(labels = waiver()) |>
      scale_y_continuous(labels = ggplot2::waiver()) |>
      scale_color_continuous(labels = waiver()) |>
      scale_size(labels = waiver())
  )$scales
  expect_identical(w$x$labels, def$x$labels)
  expect_identical(w$y$labels, def$y$labels)
  expect_identical(w$color$legend_labels, def$color$legend_labels)
  expect_identical(w$size$legend_labels, def$size$legend_labels)
  # discrete, binned, date and manual scales and the secondary axis too
  d <- vplot(mtcars) |> mark_point(x = factor(cyl), y = mpg, color = factor(am))
  expect_identical(
    build_panels(d |> scale_x_discrete(labels = waiver()))$scales$x$labels,
    c("4", "6", "8")
  )
  expect_identical(
    build_panels(
      d |> scale_color_manual(values = c("red", "blue"), labels = waiver())
    )$scales$color$labels %||%
      c("0", "1"),
    c("0", "1")
  )
  b <- build_panels(p |> scale_color_binned(labels = waiver()))$scales$color
  expect_identical(
    b$labels,
    build_panels(p |> scale_color_binned())$scales$color$labels
  )
  dt <- vplot(data.frame(d = as.Date("2020-01-01") + 0:99, v = 1:100)) |>
    mark_line(x = d, y = v)
  expect_identical(
    build_panels(dt |> scale_x_date(labels = waiver()))$scales$x$labels,
    build_panels(dt)$scales$x$labels
  )
  s <- build_panels(
    p |> scale_y_continuous(sec.axis = sec_axis(~ . * 2, labels = waiver()))
  )$scales$y
  expect_true(all(nzchar(s$sec$labels)))
  expect_s3_class(waiver(), "waiver")
})

test_that("labels = NULL hides the labels, keeping ticks and keys", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp, size = qsec)
  sc <- build_panels(
    p |>
      scale_x_continuous(labels = NULL) |>
      scale_color_continuous(labels = NULL) |>
      scale_size(labels = NULL)
  )$scales
  # the breaks stay, their labels are blank
  expect_gt(length(sc$x$breaks), 0)
  expect_true(all(sc$x$labels == ""))
  expect_length(sc$x$labels, length(sc$x$breaks))
  expect_true(all(sc$color$legend_labels == ""))
  expect_true(all(sc$size$legend_labels == ""))
  # discrete position and legend scales
  d <- vplot(mtcars) |> mark_point(x = factor(cyl), y = mpg, color = factor(am))
  ds <- build_panels(
    d |> scale_x_discrete(labels = NULL) |> scale_color_hue(labels = NULL)
  )$scales
  expect_identical(ds$x$labels, c("", "", ""))
  expect_identical(ds$color$labels, c("", ""))
  # a binned scale keeps its classes (one key each), unlabelled
  b <- build_panels(p |> scale_color_binned(labels = NULL))$scales$color
  expect_false(anyDuplicated(b$levels) > 0)
  expect_true(all(b$labels == ""))
  expect_true(all(b$bin_labels == ""))
  bs <- build_panels(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, size = hp) |>
      scale_size_binned(labels = NULL)
  )$scales$size
  expect_true(all(bs$legend_labels == ""))
  # a secondary axis
  s <- build_panels(
    p |> scale_y_continuous(sec.axis = dup_axis(labels = NULL))
  )$scales$y
  expect_true(all(s$sec$labels == ""))
  # the hidden marker survives a JSON round trip
  q <- p |> scale_x_continuous(labels = NULL)
  r <- spec_from_json(spec_to_json(q))
  expect_true(all(build_panels(r)$scales$x$labels == ""))
})

test_that("hidden tick labels give up their gutter", {
  rt <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())
  el <- rt[["axis.text.x"]]
  # all-blank labels measure as the ticks alone, an empty axis keeps a floor
  expect_identical(vellumplot:::.axis_probe(c("", ""), el), "")
  expect_identical(vellumplot:::.axis_probe(character(), el), "0")
  expect_equal(
    vellum::vl_convert(vellumplot:::.track_h_axis(el, "", 2), "mm"),
    2
  )
  expect_equal(
    vellum::vl_convert(vellumplot:::.track_w_axis(el, c("", ""), 2), "mm"),
    2
  )
})

test_that("plotmath boundary labels are typeset on stepped and bins guides", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_binned(labels = scales::label_math(10^.x))
  sc <- build_panels(p)$scales$color
  expect_true(vellumplot:::.is_rich_list(sc$bin_labels))
  expect_identical(
    sc$bin_labels[[2]]@text,
    paste0("10^", sc$breaks[2])
  )
  # the class (interval) labels stay text
  expect_type(sc$labels, "character")
  expect_match(sc$labels[2], "10^", fixed = TRUE)
  for (g in list(guide_coloursteps(), guide_bins())) {
    s <- as_vellum_scene(p |> guides(color = g))
    svg <- vellum::vl_scene_svg(s)
    # typeset: the exponent is a separate, raised run, not "10^100" as text
    expect_false(grepl("10^100", svg, fixed = TRUE))
  }
})

test_that("binned scales label only user breaks unless show.limits", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  steps <- function(q) {
    sc <- build_panels(q |> guides(color = guide_coloursteps()))$scales$color
    sl <- vellumplot:::.steps_labels(sc)
    sl$labs[sl$shown]
  }
  # as ggplot2: 100 | 200 | 300
  ub <- p |> scale_color_steps(breaks = c(100, 200, 300))
  expect_identical(steps(ub), c("100", "200", "300"))
  # the data extremes still bound the outer classes, open in the class legend
  sc <- build_panels(ub)$scales$color
  expect_identical(sc$breaks, c(52, 100, 200, 300, 335))
  expect_identical(sc$labels[c(1, 4)], c("\u2264 100", "> 300"))
  # show.limits = TRUE (scale or guide): 52 | 100 | 200 | 300 | 335
  sl <- p |> scale_color_steps(breaks = c(100, 200, 300), show.limits = TRUE)
  expect_identical(steps(sl), c("52", "100", "200", "300", "335"))
  expect_identical(build_panels(sl)$scales$color$labels[1], "[52, 100]")
  gl <- build_panels(
    ub |> guides(color = guide_coloursteps(show.limits = TRUE))
  )$scales$color
  expect_true(all(gl$bin_shown))
  # a break on a limit keeps its label: 52 | 200 | 300
  expect_identical(
    steps(p |> scale_color_steps(breaks = c(52, 200, 300))),
    c("52", "200", "300")
  )
  # guide_bins() follows the scale's show.limits unless it says otherwise
  bins <- function(q) build_panels(q)$scales$color$bins_limits
  expect_false(bins(ub |> guides(color = guide_bins())))
  expect_true(bins(sl |> guides(color = guide_bins())))
  expect_false(bins(sl |> guides(color = guide_bins(show.limits = FALSE))))
  # computed classes hide their (rounded) outer boundaries too, as ggplot2:
  # 100 | 150 | 200 | 250 | 300, and 50 | ... | 350 with show.limits
  expect_identical(
    steps(p |> scale_color_steps()),
    c("100", "150", "200", "250", "300")
  )
  expect_identical(
    steps(p |> scale_color_steps(show.limits = TRUE)),
    c("50", "100", "150", "200", "250", "300", "350")
  )
  expect_identical(
    steps(p |> scale_color_steps(n.breaks = 3)),
    c("100", "200", "300")
  )
  expect_identical(
    steps(p |> scale_color_steps(n.breaks = 3, show.limits = TRUE)),
    c("0", "100", "200", "300", "400")
  )
  # a computed break on a user limit keeps its label
  expect_identical(
    steps(p |> scale_color_steps(limits = c(0, 400))),
    c("0", "100", "200", "300", "400")
  )
  expect_identical(
    steps(p |> scale_color_binned()),
    c("100", "150", "200", "250", "300")
  )
  expect_identical(
    build_panels(p |> scale_color_steps())$scales$color$labels[c(1, 6)],
    c("\u2264 100", "> 300")
  )
  # the classic styles label every boundary
  q <- build_panels(
    p |>
      scale_color_binned(style = "quantile", n = 4) |>
      guides(color = guide_coloursteps())
  )$scales$color
  expect_true(all(q$bin_shown))
  # reversed bar: the shown flags follow the labels
  rv <- build_panels(
    ub |> guides(color = guide_coloursteps(reverse = TRUE))
  )$scales$color
  expect_identical(rv$bin_shown, c(FALSE, TRUE, TRUE, TRUE, FALSE))
  expect_error(scale_color_steps(p, show.limits = NA), "show.limits")
  expect_error(guide_coloursteps(show.limits = "yes"), "show.limits")
  # scale_size_binned() and the classic binned scales take it too
  sz <- build_panels(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, size = hp) |>
      scale_size_binned(breaks = c(100, 200, 300))
  )$scales$size
  expect_identical(sz$bin_shown, c(FALSE, TRUE, TRUE, TRUE, FALSE))
  # serializes
  expect_true(
    spec_from_json(spec_to_json(sl))@scales[[1]]@show_limits
  )
})

test_that("dup_axis(labels = waiver()) formats its own labels", {
  p <- cars_pts()
  sec <- function(q) build_panels(q)$scales$x$sec$labels
  # an explicit waiver(): default labels, though the primary hides its own
  expect_identical(
    sec(
      p |>
        scale_x_continuous(
          labels = NULL,
          sec.axis = dup_axis(labels = waiver())
        )
    ),
    c("2", "3", "4", "5")
  )
  # not given: the primary's labels, hidden or formatted (ggplot2's derive())
  expect_identical(
    sec(p |> scale_x_continuous(labels = NULL, sec.axis = dup_axis())),
    rep("", 4)
  )
  expect_identical(
    sec(
      p |>
        scale_x_continuous(
          labels = scales::label_dollar(),
          sec.axis = dup_axis()
        )
    ),
    c("$2", "$3", "$4", "$5")
  )
  expect_identical(
    sec(
      p |>
        scale_x_continuous(
          labels = scales::label_dollar(),
          sec.axis = dup_axis(labels = waiver())
        )
    ),
    c("2", "3", "4", "5")
  )
})

test_that("labels = NULL hides the NA key's label too", {
  d <- data.frame(x = 1:3, y = 1:3, g = c("a", NA, "b"), v = c(1, NA, 3))
  na_text <- function(q) {
    svg <- vellum::vl_scene_svg(as_vellum_scene(q))
    lengths(regmatches(svg, gregexpr(">NA<", svg)))
  }
  b <- vplot(d)
  expect_identical(na_text(b |> mark_point(x = x, y = y, color = g)), 1L)
  expect_identical(
    na_text(
      b |>
        mark_point(x = x, y = y, color = g) |>
        scale_color_discrete(labels = NULL)
    ),
    0L
  )
  expect_identical(
    na_text(
      b |>
        mark_point(x = x, y = y, color = v) |>
        scale_color_binned(labels = NULL)
    ),
    0L
  )
  expect_identical(
    na_text(
      b |>
        mark_point(x = x, y = y, color = v) |>
        scale_color_binned(labels = NULL) |>
        guides(color = guide_coloursteps())
    ),
    0L
  )
  expect_identical(
    na_text(
      b |>
        mark_point(x = x, y = y, color = v) |>
        scale_color_continuous(labels = NULL)
    ),
    0L
  )
})

test_that("the spec schema takes hidden labels and show_limits", {
  skip_if_not_installed("jsonvalidate")
  validator <- getExportedValue("jsonvalidate", "json_validator")
  v <- validator(spec_schema(as = "path"), engine = "ajv")
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_x_continuous(labels = NULL) |>
    scale_color_steps(breaks = c(100, 200, 300), show.limits = TRUE)
  expect_true(v(spec_to_json(p)))
})

test_that("default labels switch to scientific notation for huge and tiny values", {
  lab <- function(x, scale = identity) {
    p <- vplot(data.frame(x = x, y = seq_along(x))) |> mark_point(x = x, y = y)
    build_panels(scale(p))$scales$x$labels
  }
  # a log axis around 1e300 does not spell out 300 digits
  huge <- lab(1e300, scale_x_log10)
  expect_true(all(nchar(huge) < 10))
  expect_match(huge, "e\\+", all = TRUE)
  expect_match(
    lab(c(1e299, 1e300), scale_x_log10),
    "^[1-9]e\\+(299|300)$",
    all = TRUE
  )
  expect_identical(
    lab(c(1e20, 5e20)),
    c("1e+20", "2e+20", "3e+20", "4e+20", "5e+20")
  )
  # tiny values neither collapse to "0" nor run to a dozen zeros
  expect_identical(
    lab(c(1e-12, 5e-12)),
    c("1e-12", "2e-12", "3e-12", "4e-12", "5e-12")
  )
  expect_identical(
    lab(c(1e-12, 1e-9), scale_x_log10),
    c("1e-12", "1e-11", "1e-10", "1e-09")
  )
  # a log axis labels as ggplot2 4.0.3: plain digits while they are no
  # wider than scientific notation
  expect_identical(
    lab(c(1, 1e6), scale_x_log10),
    c("1e+01", "1e+03", "1e+05")
  )
  expect_identical(lab(c(1, 1000), scale_x_log10), c("1", "10", "100", "1000"))
  expect_identical(
    lab(c(1234, 98765), scale_x_log10),
    c("1e+03", "1e+04", "1e+05")
  )
  expect_identical(lab(c(1e-6, 5e-6))[1], "0.000001")
  expect_identical(lab(c(2007, 2025))[1], "2010")
})

test_that("a time of day axis breaks and labels as clock times", {
  d <- data.frame(t = .new_hms(c(10000, 20000, 30000)), y = 1:3)
  # with or without scale_x_time(), as ggplot2 labels hms
  for (p in list(
    vplot(d) |> mark_point(x = t, y = y),
    vplot(d) |> mark_point(x = t, y = y) |> scale_x_time()
  )) {
    x <- .build_panels(p)$scales$x
    expect_identical(x$time_unit, "second")
    # ggplot2's breaks over the padded range
    expect_identical(x$breaks, 5400 * 2:5)
    expect_identical(
      x$labels,
      c("03:00:00", "04:30:00", "06:00:00", "07:30:00")
    )
  }
  # seconds on scale_x_time() are times of day too
  secs <- vplot(transform(d, t = as.numeric(t))) |>
    mark_point(x = t, y = y) |>
    scale_x_time()
  expect_identical(.build_panels(secs)$scales$x$labels[1], "03:00:00")
  # date_labels formats them, explicit breaks label as clock times
  p <- vplot(d) |>
    mark_point(x = t, y = y) |>
    scale_x_time(date_labels = "%H:%M")
  expect_identical(.build_panels(p)$scales$x$labels[1:2], c("03:00", "04:30"))
  p <- vplot(d) |>
    mark_point(x = t, y = y) |>
    scale_x_time(breaks = .new_hms(c(14400, 21600)))
  expect_identical(
    .build_panels(p)$scales$x$labels,
    c("04:00:00", "06:00:00")
  )
  # a short span breaks at round seconds
  short <- data.frame(t = .new_hms(c(0, 50, 100)), y = 1:3)
  expect_identical(
    .build_panels(vplot(short) |> mark_point(x = t, y = y))$scales$x$labels[2],
    "00:00:20"
  )
})

test_that("date and time breaks span the padded axis range, as ggplot2's", {
  skip_if_not_installed("ggplot2")
  gg_breaks <- function(g) {
    b <- ggplot2::ggplot_build(g)$layout$panel_params[[1]]$x$breaks
    as.numeric(b[!is.na(b)])
  }
  t <- as.POSIXct("2024-01-01", tz = "UTC") + 3600 * 0:23
  d <- data.frame(t = t, y = seq_along(t))
  x <- build_panels(
    vplot(d) |>
      mark_line(x = t, y = y) |>
      scale_x_datetime(date_breaks = "4 hours")
  )$scales$x
  expect_equal(
    x$breaks,
    gg_breaks(
      ggplot2::ggplot(d, ggplot2::aes(t, y)) +
        ggplot2::geom_line() +
        ggplot2::scale_x_datetime(date_breaks = "4 hours")
    )
  )
  # pretty breaks too: January 2020 and 2021 lie in the padding
  d <- data.frame(day = as.Date("2020-01-10") + 0:340, y = 1)
  x <- build_panels(vplot(d) |> mark_line(x = day, y = y))$scales$x
  expect_identical(x$labels[c(1, length(x$labels))], c("Jan 2020", "Jan 2021"))
  expect_true(all(x$breaks >= min(x$domain) & x$breaks <= max(x$domain)))
  expect_true(any(x$breaks < x$data_range[1]))
})

test_that("scale_x_time(date_breaks = ) steps times of day by its interval", {
  d <- data.frame(t = .new_hms(c(1000, 20000, 30000)), y = 1:3)
  x <- .build_panels(
    vplot(d) |> mark_point(x = t, y = y) |> scale_x_time(date_breaks = "90 min")
  )$scales$x
  # from midnight, in the padding before the first time, as ggplot2's
  expect_identical(x$breaks, 5400 * 0:5)
  expect_identical(x$labels[1:2], c("00:00:00", "01:30:00"))
  # with date_labels, on seconds, and on y within limits
  x <- .build_panels(
    vplot(transform(d, t = as.numeric(t))) |>
      mark_point(x = t, y = y) |>
      scale_x_time(date_breaks = "2 hours", date_labels = "%H:%M")
  )$scales$x
  expect_identical(x$labels, c("00:00", "02:00", "04:00", "06:00", "08:00"))
  y <- .build_panels(
    vplot(d) |>
      mark_point(x = y, y = t) |>
      scale_y_time(date_breaks = "3 hours", limits = .new_hms(c(0, 43200)))
  )$scales$y
  expect_identical(y$breaks, 10800 * 0:4)
  # a labelling function sees times of day
  seen <- NULL
  .build_panels(
    vplot(d) |>
      mark_point(x = t, y = y) |>
      scale_x_time(date_breaks = "4 hours", labels = function(b) {
        seen <<- b
        format(b)
      })
  )
  expect_s3_class(seen, "hms")
  # a time colour scale's legend steps by it too
  p <- vplot(d) |> mark_point(x = y, y = y, color = t)
  p@scales <- list(
    ScaleSpec(aesthetic = "color", type = "time", date_breaks = "3 hours")
  )
  expect_identical(
    .build_panels(p)$scales$color$legend_labels,
    c("03:00:00", "06:00:00")
  )
})

test_that("a colour over times of day trains a continuous scale with clock-time keys", {
  d <- data.frame(t = .new_hms(c(10000, 20000, 30000)), y = 1:3)
  for (aes in c("color", "size")) {
    p <- vplot(d) |> mark_point(x = y, y = y, !!aes := t)
    sc <- .build_panels(p)$scales[[aes]]
    expect_identical(sc$type, "continuous")
    expect_identical(sc$legend_labels[1], "03:00:00")
  }
  # a time scale from a spec maps times of day, and nothing else
  p <- vplot(d) |> mark_point(x = y, y = y, color = t)
  p@scales <- list(ScaleSpec(aesthetic = "color", type = "time"))
  expect_identical(.build_panels(p)$scales$color$type, "continuous")
  p@data$t <- as.numeric(p@data$t)
  expect_error(.build_panels(p), "hms")
})

test_that("times of day print as hms prints them", {
  expect_identical(
    .format_time(.new_hms(c(-30, 1.5, 90000, NA))),
    c("-00:00:30", "00:00:01.5", "25:00:00", NA)
  )
  expect_identical(.format_time(.new_hms(5400), "%H:%M"), "01:30")
})

test_that("a date interval far finer than the range keeps at most 1000 breaks, with a warning", {
  d <- data.frame(
    t = as.POSIXct("2020-01-01", tz = "UTC") + c(0, 3 * 86400),
    y = 1:2,
    day = as.Date("2020-01-01") + c(0, 3000)
  )
  p <- vplot(d) |>
    mark_point(x = t, y = y) |>
    scale_x_datetime(date_breaks = "1 sec", date_minor_breaks = "1 sec")
  expect_warning(
    expect_warning(sc <- train_scales(p)$x, "date_breaks.*one in every 286"),
    "date_minor_breaks"
  )
  expect_lte(length(sc$breaks), 1000L)
  expect_lte(length(sc$minor_breaks), 1000L)
  expect_equal(unique(diff(sc$breaks)), 286)
  # a spec read from JSON, trusted or not, is capped the same way
  p <- vplot(data.frame(
    t = as.POSIXct("2020-01-01", tz = "UTC") + c(0, 30 * 86400),
    y = 1:2
  )) |>
    mark_point(x = t, y = y) |>
    scale_x_datetime(date_breaks = "1 hour")
  j <- sub("1 hour", "1 min", spec_to_json(p), fixed = TRUE)
  for (trusted in c(TRUE, FALSE)) {
    q <- spec_from_json(j, trusted = trusted)
    expect_warning(sc <- train_scales(q)$x, "date_breaks.*1 min")
    expect_lte(length(sc$breaks), 1000L)
  }
  # a legend's date breaks too
  p <- vplot(d) |>
    mark_point(x = y, y = y, color = day) |>
    scale_colour_date(date_breaks = "1 day")
  expect_warning(train_scales(p), "date_breaks.*1 day")
  # an ordinary interval is left alone
  p <- vplot(d) |>
    mark_point(x = t, y = y) |>
    scale_x_datetime(date_breaks = "6 hours")
  expect_no_warning(sc <- train_scales(p)$x)
  expect_equal(unique(diff(sc$breaks)), 6 * 3600)
})

test_that("a fixed date interval is thinned to every k-th break without building them all", {
  for (tz in c("UTC", "America/New_York")) {
    r <- as.POSIXct(c("2020-03-07 03:17:21", "2020-03-10 11:00:00"), tz = tz)
    for (w in c("1 sec", "1 min", "1 hour")) {
      full <- scales::breaks_width(w)(r)
      if (length(full) > 1000L) {
        full <- full[seq(1L, length(full), by = ceiling(length(full) / 1000))]
        expect_warning(
          b <- .width_breaks(w, r, "date_breaks"),
          "one in every"
        )
      } else {
        expect_no_warning(b <- .width_breaks(w, r, "date_breaks"))
      }
      expect_identical(as.numeric(b), as.numeric(full), info = paste(tz, w))
      expect_identical(attr(b, "tzone"), tz)
    }
  }
  d <- as.Date(c("1900-02-03", "2020-06-07"))
  full <- scales::breaks_width("1 day")(d)
  full <- full[seq(1L, length(full), by = ceiling(length(full) / 1000))]
  expect_warning(b <- .width_breaks("1 day", d, "date_breaks"), "every 44")
  expect_identical(as.numeric(b), as.numeric(full))
  expect_s3_class(b, "Date")
  # a month interval, of no fixed length, is built and then thinned
  expect_warning(
    b <- .width_breaks("1 month", d, "date_breaks"),
    "1,446 breaks"
  )
  expect_lte(length(b), 1000L)
  # exactly 1,000 breaks, whose top end is on a grid of its own, are all kept
  r <- as.POSIXct(
    c("2016-03-01 05:53:09", "2073-08-13 05:59:05"),
    tz = "America/St_Johns"
  )
  expect_length(scales::breaks_width("3 weeks")(r), 1000L)
  expect_no_warning(b <- .width_breaks("3 weeks", r, "date_breaks"))
  expect_identical(b, scales::breaks_width("3 weeks")(r))
  p <- vplot(data.frame(t = r, v = 1:2)) |>
    mark_line(x = t, y = v) |>
    scale_x_datetime(date_breaks = "3 weeks") |>
    coord_cartesian(expand = FALSE) |>
    theme(axis.text.x = element_blank())
  expect_no_warning(vellum::as_vellum_scene(p))
  # an ordinary interval is built as it is
  expect_no_warning(b <- .width_breaks("1 year", d, "date_breaks"))
  expect_identical(b, scales::breaks_width("1 year")(d))
})

test_that("a thinned date interval warns once per drawn axis, counting its breaks", {
  t0 <- as.POSIXct("2020-01-01", tz = "UTC")
  quiet_x <- function(p) p |> theme(axis.text.x = element_blank())
  warnings_of <- function(expr) {
    out <- character()
    withCallingHandlers(expr, warning = function(w) {
      out <<- c(out, conditionMessage(w))
      invokeRestart("muffleWarning")
    })
    out
  }
  # one plot: one warning, naming the breaks the axis draws
  d <- data.frame(t = t0 + c(0, 3 * 86400), y = 1:2)
  p <- quiet_x(
    vplot(d) |>
      mark_point(x = t, y = y) |>
      scale_x_datetime(date_breaks = "1 min")
  )
  w <- warnings_of(vellum::as_vellum_scene(p))
  expect_length(w, 1L)
  drawn <- length(suppressWarnings(train_scales(p))$x$breaks)
  expect_match(w, paste0("one in every 5 \\(", drawn, "\\)"))
  # free facets: one per panel, none for the pooled scale no panel draws
  d2 <- data.frame(
    t = t0 + c(0, 86400, 2 * 86400, 4 * 86400),
    y = 1:4,
    g = c("a", "a", "b", "b")
  )
  pf <- quiet_x(
    vplot(d2) |>
      mark_point(x = t, y = y) |>
      scale_x_datetime(date_breaks = "1 min") |>
      facet_wrap(~g, scales = "free_x")
  )
  w <- warnings_of(vellum::as_vellum_scene(pf))
  expect_length(w, 2L)
  # (the pooled scale spans four days, 5,761 breaks)
  expect_false(any(grepl("5,7", w, fixed = TRUE)))
  # an animation: one, for the frozen scale every keyframe draws
  d3 <- data.frame(
    t = t0 + c(0, 3 * 86400, 0, 3 * 86400),
    y = 1:4,
    s = c(1, 1, 2, 2)
  )
  pa <- quiet_x(
    vplot(d3) |>
      mark_point(x = t, y = y) |>
      scale_x_datetime(date_breaks = "1 min") |>
      transition_states(s)
  )
  expect_length(warnings_of(animate(pa, nframes = 4)), 1L)
})
