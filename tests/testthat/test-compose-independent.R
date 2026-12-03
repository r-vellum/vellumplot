# Compositions laid out cell by cell (the independent path) and the
# hconcat() / vconcat() sizing arguments.

svg_of <- function(x) vellum::scene_svg(vellum::as_vellum_scene(x))
n_text <- function(svg, txt) {
  lengths(regmatches(
    svg,
    gregexpr(paste0(">", txt, "</text>"), svg, fixed = TRUE)
  ))
}
panels_of <- function(x) {
  sm <- vellum::scene_model(vellum::as_vellum_scene(x))
  sm$panels[grepl("panel-", sm$panels$name), , drop = FALSE]
}

test_that("vconcat() takes heights and hconcat() takes widths (VP-151)", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  b <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 10)
  v <- vconcat(a, b, heights = c(3, 1))
  expect_identical(v@nrow, 2)
  expect_identical(v@ncol, 1)
  expect_identical(v@heights, c(3, 1))
  h <- hconcat(a, b, widths = c(2, 1))
  expect_identical(h@ncol, 2)
  expect_identical(h@widths, c(2, 1))
  # the page size goes to the composition, not into the grid
  s <- hconcat(a, b, width = 8, height = 3, dpi = 120)
  expect_identical(c(s@ncol, s@width, s@height, s@dpi), c(2, 8, 3, 120))
  expect_identical(vconcat(a, b, width = 5)@nrow, 2)
  # the panels follow the weights
  pan <- panels_of(v)
  ht <- pan$py1 - pan$py0
  expect_gt(ht[1] / ht[2], 2)
})

test_that("hconcat() / vconcat() reject non-plots and foreign arguments (VP-151)", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_error(hconcat(a, a, heights = c(3, 1)), "does not take")
  expect_error(vconcat(a, a, widths = c(3, 1)), "does not take")
  expect_error(vconcat(a, a, ncol = 2), "does not take")
  expect_error(vconcat(a, c(3, 1)), "Argument 2")
  expect_error(hconcat(a, "x"), "Argument 2")
})

test_that("concat() errors name the function the user called (VP-151 review)", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  call_of <- function(expr) {
    deparse(conditionCall(tryCatch(expr, error = function(e) e)))[1]
  }
  expect_match(call_of(hconcat(a, a, dpi = -1)), "^hconcat\\(")
  expect_match(call_of(vconcat(a, 3)), "^vconcat\\(")
  expect_match(
    call_of(wrap_plots(list(a, a), design = "AB\nA")),
    "^wrap_plots\\("
  )
  expect_match(call_of(concat(a, a, width = 0)), "^concat\\(")
  # the plots are not spliced into the call
  expect_lt(nchar(call_of(hconcat(a, a, dpi = -1))), 60)
})

test_that("widths and heights must be positive weights, one or one per track (VP-151 review)", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_error(concat(a, a, ncol = 2, widths = "a"), "positive numbers")
  expect_error(concat(a, a, ncol = 2, widths = c(1, NA)), "positive numbers")
  expect_error(concat(a, a, ncol = 2, widths = c(1, -1)), "positive numbers")
  expect_error(concat(a, a, ncol = 2, widths = c(1, Inf)), "positive numbers")
  expect_error(hconcat(a, a, widths = c(1, 2, 3)), "one per column")
  expect_error(vconcat(a, a, heights = c(1, 2, 3)), "one per row")
  expect_error(
    wrap_plots(list(a, a), ncol = 1, heights = numeric(0)),
    "positive"
  )
  expect_identical(concat(a, a, ncol = 2, widths = 2L)@widths, 2)
  expect_identical(vconcat(a, a, heights = c(3, 1))@heights, c(3, 1))
})

test_that("a non-aligned composition draws its title, subtitle and caption (VP-152)", {
  p3 <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 10)
  faceted <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~am, ncol = 1)
  plain <- concat(faceted, p3, ncol = 2)
  comp <- plain |>
    compose_annotation(
      title = "FIGTITLE",
      subtitle = "FIGSUB",
      caption = "FIGCAP",
      tag_levels = "A"
    )
  expect_false(vellumplot:::.comp_alignable(comp))
  svg <- svg_of(comp)
  for (txt in c("FIGTITLE", "FIGSUB", "FIGCAP", "A", "B")) {
    expect_identical(n_text(svg, txt), 1L, label = txt)
  }
  # the bands push the cells down and up
  pan <- panels_of(comp)
  base <- panels_of(plain)
  expect_identical(nrow(pan), nrow(base))
  expect_true(all(pan$py0 > base$py0 + 5))
  expect_lt(max(pan$py1), max(base$py1))
  # no annotation, no change
  expect_identical(
    vellum::scene_svg(vellum::as_vellum_scene(plain)),
    vellum::scene_svg(vellum::as_vellum_scene(concat(faceted, p3, ncol = 2)))
  )
})

test_that("a composition holding a nested one draws both titles (VP-152)", {
  p1 <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  p3 <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 10)
  inner <- concat(p1, p1, ncol = 2) |> compose_annotation(title = "INNER")
  outer <- concat(inner, p3, ncol = 1) |> compose_annotation(title = "OUTER")
  expect_false(vellumplot:::.comp_alignable(outer))
  svg <- svg_of(outer)
  expect_identical(n_text(svg, "OUTER"), 1L)
  expect_identical(n_text(svg, "INNER"), 1L)
  # a non-alignable nested composition draws its own title too
  fac <- p1 |> facet_wrap(~am)
  inner2 <- concat(fac, p3, ncol = 2) |> compose_annotation(caption = "INCAP")
  svg2 <- svg_of(concat(inner2, p3, ncol = 1))
  expect_identical(n_text(svg2, "INCAP"), 1L)
})

test_that("a non-aligned composition collects identical legends (VP-152)", {
  pc <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  fac <- pc |> facet_wrap(~am, ncol = 1)
  comp <- concat(fac, pc, ncol = 2)
  expect_false(vellumplot:::.comp_alignable(comp))
  expect_identical(n_text(svg_of(comp), "factor(cyl)"), 1L)
  keep <- concat(fac, pc, ncol = 2, guides = "keep")
  expect_identical(n_text(svg_of(keep), "factor(cyl)"), 2L)
  # the collected legend follows the composition's legend.position ...
  bottom <- comp |> theme(legend.position = "bottom")
  expect_identical(n_text(svg_of(bottom), "factor(cyl)"), 1L)
  pb <- panels_of(bottom)
  pr <- panels_of(comp)
  # ... a row under the cells (wider, shorter panels than a right column)
  expect_gt(max(pb$px1), max(pr$px1))
  expect_lt(max(pb$py1), max(pr$py1))
  # and "none" drops it
  none <- comp |> theme(legend.position = "none")
  expect_identical(n_text(svg_of(none), "factor(cyl)"), 0L)
})

test_that("legends inside a panel or beside each facet panel stay put (VP-152)", {
  pc <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  fac <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(gear)) |>
    facet_wrap(~am) |>
    resolve_scale(color = "independent")
  comp <- concat(fac, pc, ncol = 2)
  svg <- svg_of(comp)
  # the per-panel legends stay beside their panels, one per facet panel
  expect_identical(n_text(svg, "factor(gear)"), 2L)
  expect_identical(n_text(svg, "factor(cyl)"), 1L)
  col <- vellumplot:::.comp_collect_independent(
    comp,
    vellumplot:::.resolve_theme(vellumplot:::.theme_default()),
    ctx = NULL
  )
  expect_length(col$figguides, 1L)
  # the faceted cell gives up nothing; the plain one its colour legend.
  # Both keep the build their legends were decided from, which they draw
  # (R-19).
  expect_null(vellumplot:::.place_cell(col$place, 1L)$collected)
  expect_length(vellumplot:::.place_cell(col$place, 2L)$collected, 1L)
  expect_s3_class(
    vellumplot:::.place_cell(col$place, 1L)$build,
    "vellumplot_plot_build"
  )
})

test_that("a cell with inside and outside legends gives up only the outside ones (VP-152)", {
  pc <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  fac <- pc |> facet_wrap(~am)
  mix <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), size = hp) |>
    guides(size = guide_legend(position = "inside"))
  svg <- svg_of(concat(fac, mix, ncol = 2))
  # one collected colour legend, the size legend still inside its panel
  expect_identical(n_text(svg, "factor(cyl)"), 1L)
  expect_identical(n_text(svg, "hp"), 1L)
  # as in the aligned layout
  al <- svg_of(concat(pc, mix, ncol = 2))
  expect_identical(n_text(al, "factor(cyl)"), 1L)
  expect_identical(n_text(al, "hp"), 1L)
})

test_that("the collected legend keys its swatches for interactive cells (VP-152)", {
  d <- mtcars
  d$id <- rownames(d)
  a <- vplot(d) |>
    mark_point(x = wt, y = mpg, data_id = id, color = factor(cyl)) |>
    select_point("s")
  b <- vplot(d) |>
    mark_point(x = hp, y = qsec, data_id = id, color = factor(cyl))
  swatches <- function(x) {
    el <- vellum::scene_model(vellum::as_vellum_scene(x))$elements
    sort(el$key[!is.na(el$key) & startsWith(el$key, "legend:color:")])
  }
  want <- paste0("legend:color:", c(4, 6, 8))
  # independent (a faceted cell) and aligned layouts alike, one per level
  expect_identical(swatches(hconcat(a |> facet_wrap(~am), b)), want)
  expect_identical(swatches(hconcat(a, b)), want)
  # a non-interactive figure keys none
  plain <- vplot(d) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  expect_length(swatches(hconcat(plain |> facet_wrap(~am), plain)), 0L)
})

test_that("a figure band takes the cells' margin on its side (VP-152 review)", {
  p1 <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  gap <- function(design) {
    base <- concat(p1, p1, ncol = 2, design = design)
    comp <- base |> compose_annotation(title = "Title", caption = "cap")
    b <- panels_of(base)
    t <- panels_of(comp)
    c(top = t$py0[1] - b$py0[1], bottom = b$py1[1] - t$py1[1])
  }
  aligned <- gap(NULL)
  indep <- gap("AB")
  expect_false(vellumplot:::.comp_alignable(concat(p1, p1, design = "AB")))
  # the bands cost the same room in both layouts (to within a pixel)
  expect_equal(indep, aligned, tolerance = 1.5 / 50)
})

test_that("a nested composition next to a figure band drops its margin there (VP-168)", {
  p1 <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  p3 <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 10)
  ann <- function(x) compose_annotation(x, title = "Title", caption = "cap")
  edges <- function(first, last) {
    top <- panels_of(ann(concat(first, p3, ncol = 1)))
    bottom <- panels_of(ann(concat(p3, last, ncol = 1)))
    c(top = min(top$py0), bottom = max(bottom$py1))
  }
  # a plot cell there: the band's margin row alone separates it
  ref <- edges(p1, p1)
  # an aligned nested composition, and one laid out cell by cell
  aligned <- concat(p1, p1, ncol = 2)
  indep <- concat(p1, p1 |> facet_wrap(~am, ncol = 1), ncol = 2)
  expect_true(vellumplot:::.comp_alignable(aligned))
  expect_false(vellumplot:::.comp_alignable(indep))
  expect_equal(edges(aligned, aligned), ref, tolerance = 1.5 / 600)
  expect_equal(edges(indep, indep), ref, tolerance = 1.5 / 600)
  # with a title of its own, the nested composition drops its outer margin
  # row above that title: it starts where the plot cell's title band would
  titled <- indep |> compose_annotation(title = "inner")
  plain <- edges(indep, indep)
  got <- edges(titled, titled)
  # its title band only (about 29 px; with its margin row too, 50 px)
  expect_lt(got[["top"]] - plain[["top"]], 40)
  expect_equal(got[["bottom"]], plain[["bottom"]], tolerance = 1.5 / 600)
})

test_that("aligned compositions leave fixed-aspect cells unstretched (VP-154)", {
  sets <- list(A = 1:10, B = 5:15)
  v <- vvenn(sets)
  expect_false(vellumplot:::.comp_alignable(hconcat(v, v)))
  pan <- panels_of(hconcat(v, v, height = 3))
  w <- pan$px1 - pan$px0
  h <- pan$py1 - pan$py0
  expect_equal(w, h, tolerance = 0.01)
  # coord_fixed() and a theme aspect.ratio lock the aspect too
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_true(vellumplot:::.comp_alignable(hconcat(a, a)))
  expect_false(vellumplot:::.comp_alignable(hconcat(a, a |> coord_fixed())))
  sq <- a |> theme(aspect.ratio = 1)
  expect_false(vellumplot:::.comp_alignable(hconcat(a, sq)))
  pan <- panels_of(hconcat(a, sq, height = 3))
  expect_equal(
    pan$px1[2] - pan$px0[2],
    pan$py1[2] - pan$py0[2],
    tolerance = 0.01
  )
})

test_that("a single-plot composition keeps its legend in its cell (VP-152)", {
  pc <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  mini <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
  comp <- inset(pc, mini, left = 0.5, bottom = 0.5, right = 1, top = 1)
  col <- vellumplot:::.comp_collect_independent(
    comp,
    vellumplot:::.resolve_theme(vellumplot:::.theme_default()),
    ctx = NULL
  )
  expect_length(col$figguides, 0L)
  expect_length(Filter(Negate(is.null), col$place$cells), 0L)
})

test_that("the collected legend sits as far from the cells in both layouts (VP-183)", {
  p1 <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  pc <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  pc2 <- pc |> facet_wrap(~am)
  # the gap between cell 1's panel (the same plot in both layouts) and the
  # nearest legend element on `side`. Below, the x axis sits between them,
  # so compare the bottom cell's panel edge (the same plot, on the same page)
  gap <- function(x, side) {
    s <- vellum::scene_model(vellum::as_vellum_scene(
      x |> theme(legend.position = side)
    ))
    pn <- s$panels[grepl("panel", s$panels$name), ]
    p <- pn[startsWith(pn$name, "cell-1"), ]
    e <- s$elements
    switch(
      side,
      top = min(p$py0) - max(e$y1[e$y1 <= min(pn$py0) + 1e-6]),
      left = min(p$px0) - max(e$x1[e$x1 <= min(pn$px0) + 1e-6]),
      right = min(e$x0[e$x0 >= max(pn$px1) - 1e-6]) - max(p$px1),
      bottom = -max(pn$py1[startsWith(pn$name, "cell-2")])
    )
  }
  for (side in c("top", "bottom", "left", "right")) {
    # below, p1 is the bottom cell, next to the legend
    aligned <- if (side == "bottom") {
      concat(pc, p1, ncol = 1)
    } else {
      concat(p1, pc, ncol = 1)
    }
    indep <- if (side == "bottom") {
      concat(pc2, p1, ncol = 1)
    } else {
      concat(p1, pc2, ncol = 1)
    }
    expect_false(vellumplot:::.comp_alignable(indep))
    expect_equal(gap(indep, side), gap(aligned, side), tolerance = 1e-6)
  }
})

test_that("two legends of one series share their swatch keys (VP-184)", {
  d <- mtcars
  d$id <- rownames(d)
  a <- vplot(d) |>
    mark_point(x = wt, y = mpg, data_id = id, color = factor(cyl)) |>
    select_point("s")
  # (the outer composition keeps its guides, so each nested one draws its
  # own collected legend, VP-194)
  el <- vellum::scene_model(vellum::as_vellum_scene(
    vconcat(
      hconcat(a, a, guides = "collect"),
      hconcat(a, a, guides = "collect"),
      guides = "keep"
    )
  ))$elements
  sw <- el[!is.na(el$key) & startsWith(el$key, "legend:"), ]
  # one swatch per level in each nested composition's legend, keyed by the
  # series, so a host drives both legends as one
  expect_identical(
    sort(sw$key),
    sort(rep(paste0("legend:color:", c(4, 6, 8)), 2))
  )
  expect_identical(
    vapply(sw$meta, function(m) m$legend_for, ""),
    sub("^legend:", "", sw$key)
  )
})

test_that("a collecting composition takes its nested ones' legends (VP-194)", {
  pc <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  ps <- vplot(mtcars) |> mark_point(x = wt, y = mpg, shape = factor(gear))
  titles <- function(x) {
    js <- as.character(jsonlite::toJSON(
      vellum::as_scene_spec(vellum::as_vellum_scene(x)),
      auto_unbox = TRUE
    ))
    c(
      cyl = lengths(regmatches(js, gregexpr("factor(cyl)", js, fixed = TRUE))),
      gear = lengths(regmatches(js, gregexpr("factor(gear)", js, fixed = TRUE)))
    )
  }
  # independent nested (a facet), aligned nested, and one nested deeper:
  # one legend, the outer one; before, the nested composition drew its own
  # identical one too
  expect_equal(
    titles(vconcat(hconcat(pc, pc |> facet_wrap(~am)), pc))[["cyl"]],
    1L
  )
  expect_equal(
    titles(vconcat(hconcat(pc, pc), pc |> facet_wrap(~am)))[["cyl"]],
    1L
  )
  expect_equal(
    titles(vconcat(hconcat(vconcat(pc, ps), pc |> facet_wrap(~am)), pc)),
    c(cyl = 1L, gear = 1L)
  )
  # the pooled legend holds the nested composition's guides too
  expect_equal(
    titles(vconcat(hconcat(pc, ps |> facet_wrap(~am)), pc)),
    c(cyl = 1L, gear = 1L)
  )
  # a nested composition keeping its guides keeps them (two cells' legends,
  # plus the outer cell's, collected)
  expect_equal(
    titles(vconcat(hconcat(pc, pc |> facet_wrap(~am), guides = "keep"), pc))[[
      "cyl"
    ]],
    3L
  )
  # a nested composition dropping its legend (`legend.position = "none"`)
  # gives up no guides: they do not come back in the outer legend
  expect_equal(
    titles(vconcat(
      theme(hconcat(pc, pc |> facet_wrap(~am)), legend.position = "none"),
      ps
    )),
    c(cyl = 0L, gear = 1L)
  )
  expect_equal(
    titles(vconcat(theme(hconcat(pc, ps), legend.position = "none"), pc)),
    c(cyl = 1L, gear = 0L)
  )
  # an outer composition keeping its guides leaves the nested one its own
  expect_equal(
    titles(vconcat(hconcat(pc, pc |> facet_wrap(~am)), pc, guides = "keep"))[[
      "cyl"
    ]],
    2L
  )
})

test_that("a nested single-plot inset gives its legend up (VP-205)", {
  pc <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  ps <- vplot(mtcars) |> mark_point(x = wt, y = mpg, shape = factor(gear))
  titles <- function(x) {
    js <- as.character(jsonlite::toJSON(
      # (the default inset box is too narrow for its y axis, VP-239)
      vellum::as_scene_spec(suppressWarnings(vellum::as_vellum_scene(x))),
      auto_unbox = TRUE
    ))
    c(
      cyl = lengths(regmatches(js, gregexpr("factor(cyl)", js, fixed = TRUE))),
      gear = lengths(regmatches(js, gregexpr("factor(gear)", js, fixed = TRUE)))
    )
  }
  # one cyl legend (the outer one); before, the inset's base kept its own
  expect_equal(
    titles(vconcat(inset(pc, ps), pc |> facet_wrap(~am)))[["cyl"]],
    1L
  )
  expect_equal(titles(hconcat(inset(pc, ps), pc))[["cyl"]], 1L)
  # the inset plot keeps its own legend (on a box wide enough for it: on
  # the default box it leaves the legend out on some fonts, VP-239)
  expect_equal(
    titles(vconcat(
      inset(pc, ps, left = 0.3, bottom = 0.3),
      pc |> facet_wrap(~am)
    ))[["gear"]],
    1L
  )
  up <- vellumplot:::.comp_collect_up(inset(pc, ps), ctx = NULL)
  expect_true(up$place$up)
  expect_length(up$guides, 1L)
  expect_gt(length(vellumplot:::.place_cell(up$place, 1L)$collected), 0L)
  # an outer composition keeping its guides leaves it its legend
  expect_equal(
    titles(vconcat(
      inset(pc, ps),
      pc |> facet_wrap(~am),
      guides = "keep"
    ))[["cyl"]],
    2L
  )
})

test_that("a collected nested composition is planned once (VP-194)", {
  pc <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  # aligned: the plans made to pool its legend are kept for drawing it
  up <- vellumplot:::.comp_collect_up(hconcat(pc, pc), ctx = NULL)
  expect_true(up$place$up)
  expect_length(up$place$plans, 2L)
  # independent: its cells are placed once; drawing it collects nothing more
  comp <- hconcat(pc, pc |> facet_wrap(~am, ncol = 1))
  up <- vellumplot:::.comp_collect_up(comp, ctx = NULL)
  expect_true(all(vapply(
    seq_along(comp@plots),
    function(i) length(vellumplot:::.place_cell(up$place, i)$collected) > 0L,
    NA
  )))
  again <- vellumplot:::.comp_collect_independent(
    comp,
    list(),
    place = up$place,
    ctx = NULL
  )
  expect_identical(again$place, up$place)
  expect_length(again$figguides, 0L)
})
