# Layout measures text in the theme element's own font.

test_that(".el_strwidth() measures in the element's family, face, weight and cex", {
  el <- element_text(size = 10, face = "bold", weight = 900, cex = 1.2)
  expect_equal(
    vellumplot:::.el_strwidth("Horsepower", el),
    vellum::vl_strwidth(
      "Horsepower",
      "",
      "bold",
      10,
      cex = 1.2,
      unit = "mm",
      fontweight = 900
    )
  )
  # NULL / blank elements measure the default family, plain
  expect_equal(
    vellumplot:::.el_strwidth("Horsepower", NULL, 10),
    vellum::vl_strwidth("Horsepower", "", "plain", 10, unit = "mm")
  )
  expect_equal(
    vellumplot:::.el_strheight("Ag", element_blank(), 10),
    vellum::vl_strheight("Ag", "", "plain", 10, unit = "mm")
  )
})

bold_is_wider <- function(s, fs) {
  vellum::vl_strwidth(s, "", "bold", fs, unit = "mm") >
    vellum::vl_strwidth(s, "", "plain", fs, unit = "mm") + 0.5
}

test_that("the legend column fits a bold legend font", {
  lab <- "A long legend label WWWW"
  skip_if_not(
    bold_is_wider(lab, 9),
    "no wider bold face for the default family"
  )
  d <- data.frame(x = 1:2, y = 1:2, g = c(lab, "b"))
  p <- vplot(d) |> mark_point(x = x, y = y, color = g)
  width_of <- function(p) {
    pl <- vellumplot:::.build_panels(p)
    g <- vellumplot:::.legend_guides(pl$scales)
    rt <- vellumplot:::.resolve_theme(p@theme)
    vellum::vl_convert(vellumplot:::.legend_width(g, rt), "mm")
  }
  plain <- width_of(p)
  bold <- width_of(theme(p, legend.text = element_text(face = "bold")))
  grow <- vellum::vl_strwidth(lab, "", "bold", 9, unit = "mm") -
    vellum::vl_strwidth(lab, "", "plain", 9, unit = "mm")
  expect_equal(bold - plain, grow, tolerance = 1e-6)
  # a numeric weight counts as well as a face
  heavy <- width_of(theme(p, legend.text = element_text(weight = 900)))
  expect_gt(heavy, plain)
  # the legend metrics carry the elements they measure in
  m <- vellumplot:::.legend_metrics(vellumplot:::.resolve_theme(
    theme(p, legend.title = element_text(face = "bold"))@theme
  ))
  expect_identical(m$title_el@face, "bold")
})

test_that("axis title and tick-label gutters fit a bold font", {
  lab <- "Toyota Corolla WWW"
  skip_if_not(
    bold_is_wider(lab, 9),
    "no wider bold face for the default family"
  )
  plain <- element_text(size = 9)
  bold <- element_text(size = 9, face = "bold")
  mm <- function(u) vellum::vl_convert(u, "mm")
  expect_gt(
    mm(vellumplot:::.track_w_axis(bold, lab, 1.4)),
    mm(vellumplot:::.track_w_axis(plain, lab, 1.4)) + 0.5
  )
  # a rotated y title's gutter is its height: the heavier face's line
  expect_gte(
    mm(vellumplot:::.track_w(bold, lab, 1.4, rot = 90)),
    mm(vellumplot:::.track_w(plain, lab, 1.4, rot = 90))
  )
  expect_gt(
    mm(vellumplot:::.track_w(bold, lab, 1.4)),
    mm(vellumplot:::.track_w(plain, lab, 1.4)) + 0.5
  )
  # the default font measures exactly as before
  expect_equal(
    mm(vellumplot:::.track_w(plain, lab, 1.4)),
    mm(vellum::vl_grob_width(vellumplot:::.txt(lab, 9))) + 1.4
  )
})

# A font whose default digits are proportional, so tabular figures (`tnum`,
# which axis labels draw with) change their width. NULL when none is installed.
proportional_digit_family <- function() {
  for (f in c("Graphik", "Skia", "Canela Text", "Kefa", "Baloo 2")) {
    w <- vellum::vl_strwidth("1111111", f, "plain", 11, unit = "mm")
    wt <- vellum::vl_strwidth(
      "1111111",
      f,
      "plain",
      11,
      unit = "mm",
      features = c(tnum = 1L)
    )
    if (abs(wt - w) > 0.5) {
      return(f)
    }
  }
  NULL
}

test_that("secondary axis gutters measure tick labels as drawn, tnum included", {
  fam <- proportional_digit_family()
  skip_if(is.null(fam), "no font with proportional digits installed")
  mm <- function(u) vellum::vl_convert(u, "mm")
  d <- data.frame(x = c(1111111, 1200000), y = c(1111111, 1200000))
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    scale_y_continuous(sec.axis = dup_axis()) |>
    scale_x_continuous(sec.axis = dup_axis()) |>
    guides(x = guide_axis(angle = 90)) |>
    theme(text = element_text(family = fam))
  pl <- vellumplot:::.build_panels(p)
  rt <- vellumplot:::.resolve_theme(p@theme)
  lay <- vellumplot:::.build_layout(
    pl,
    vellumplot:::.legend_guides(pl$scales),
    p@labels,
    rt
  )
  w <- function(i) mm(lay$widths[i])
  h <- function(i) mm(lay$heights[i])
  # a dup_axis() mirrors the primary labels: same gutter on both sides
  expect_equal(w(lay$y2labels_col), w(lay$ylabels_col), tolerance = 1e-6)
  # ... though the secondary x labels keep the plain guide, so their row is
  # the primary's without `guide_axis(angle = 90)`
  p0 <- vplot(d) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(sec.axis = dup_axis()) |>
    theme(text = element_text(family = fam))
  pl0 <- vellumplot:::.build_panels(p0)
  lay0 <- vellumplot:::.build_layout(
    pl0,
    vellumplot:::.legend_guides(pl0$scales),
    p0@labels,
    rt
  )
  expect_equal(
    h(lay$x2labels_row),
    mm(lay0$heights[lay0$xlabels_row]),
    tolerance = 1e-6
  )
  expect_lt(h(lay$x2labels_row), h(lay$xlabels_row))
  # and the y gutter holds the widest label drawn with tabular figures
  el <- rt[["axis.text.y"]]
  lab <- vellumplot:::.widest(pl$scales$y$labels %||% "1200000", el)
  drawn <- mm(vellum::vl_grob_width(
    vellumplot:::.axis_text_grob(lab, el, c("left", "centre"))
  ))
  expect_gte(w(lay$y2labels_col), drawn)
})

# Axis gutters and strips measure every candidate label in the element font;
# rotated title bands and the tag reserve their rotated extent.

mm <- function(u) vellum::vl_convert(u, "mm")

test_that("top strips sit inside a secondary x axis unless strip.placement is outside, as ggplot2", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(sec.axis = dup_axis(name = "sec"))
  rows <- function(q) {
    pl <- vellumplot:::.build_panels(q)
    lay <- vellumplot:::.build_layout(
      pl,
      list(),
      q@labels,
      vellumplot:::.resolve_theme(q@theme)
    )
    strip <- if (is.na(lay$colstrip_row)) {
      lay$wrapstrip_row[1]
    } else {
      lay$colstrip_row
    }
    order(c(
      title = lay$x2title_row,
      labels = lay$x2labels_row,
      strip = strip,
      panel = lay$panel_row[1]
    ))
  }
  inside <- c(1L, 2L, 3L, 4L) # title, labels, strip, panel
  outside <- c(1L, 3L, 2L, 4L) # title, strip, labels, panel
  # ggplot2 4.0.3 stacks a facet_grid() as panel, strip, axis, title
  expect_identical(rows(p |> facet_grid(cols = vars(cyl))), inside)
  expect_identical(
    rows(
      p |> facet_grid(cols = vars(cyl)) |> theme(strip.placement = "outside")
    ),
    outside
  )
  expect_identical(rows(p |> facet_wrap(~cyl)), inside)
  expect_identical(
    rows(p |> facet_wrap(~cyl) |> theme(strip.placement = "outside")),
    outside
  )
  expect_error(theme(p, strip.placement = "top"), "strip.placement")
  q <- p |> facet_wrap(~cyl) |> theme(strip.placement = "outside")
  expect_identical(
    plot_theme(spec_from_json(spec_to_json(q)))[["strip.placement"]],
    "outside"
  )
})

test_that("right strips sit inside a secondary y axis unless strip.placement is outside, as ggplot2", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(sec.axis = dup_axis(name = "sec")) |>
    facet_grid(rows = vars(cyl))
  cols <- function(q) {
    pl <- vellumplot:::.build_panels(q)
    lay <- vellumplot:::.build_layout(
      pl,
      list(),
      q@labels,
      vellumplot:::.resolve_theme(q@theme)
    )
    names(sort(c(
      panel = lay$panel_col[1],
      strip = lay$rowstrip_col,
      labels = lay$y2labels_col,
      title = lay$y2title_col
    )))
  }
  # ggplot2 4.0.3: panel, strip, axis, title inside; panel, axis, strip,
  # title outside
  expect_identical(cols(p), c("panel", "strip", "labels", "title"))
  expect_identical(
    cols(p |> theme(strip.placement = "outside")),
    c("panel", "labels", "strip", "title")
  )
})

test_that("strip.placement and strip.clip name their values in the error", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_error(
    theme(p, strip.placement = "top"),
    "\"inside\" or \"outside\""
  )
  expect_error(
    theme(p, strip.clip = "maybe"),
    "\"inherit\", \"on\", or \"off\""
  )
})

test_that(".widest() picks the widest label, not the one with most characters", {
  el <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())[[
    "axis.text.y"
  ]]
  w <- vellumplot:::.el_strwidth(c("1111111", "WWWW"), el)
  skip_if_not(w[2] > w[1], "WWWW is not wider than 1111111 in this font")
  expect_identical(vellumplot:::.widest(c("1111111", "WWWW"), el), "WWWW")
  expect_identical(vellumplot:::.widest(character(0), el), "0")
  expect_identical(vellumplot:::.widest(c("", "ab"), el), "ab")
  # an unrotated x row also measures the label with the most lines
  expect_setequal(
    vellumplot:::.axis_probe(c("WWWW", "a\nb"), el),
    c("WWWW", "a\nb")
  )
})

test_that("free facet_grid scales take one tick label column and row, as fixed ones do", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  lay <- lay_of(p |> facet_grid(am ~ cyl, scales = "free"), guides = TRUE)
  expect_length(unique(lay$ylabels_col), 1L)
  expect_length(unique(lay$xlabels_row), 1L)
  # a free facet_wrap gives each panel column / row its own
  lay <- lay_of(
    p |> facet_wrap(~carb, ncol = 3, scales = "free"),
    guides = TRUE
  )
  expect_length(unique(lay$ylabels_col), 3L)
  expect_length(unique(lay$xlabels_row), 2L)
})

test_that("a secondary axis's guide angle and n.dodge size its gutter, as a primary axis's", {
  p <- vplot(mtcars, width = 5, height = 4) |>
    mark_point(x = hp * 1000, y = mpg)
  h <- function(q) {
    lay <- lay_of(q, guides = TRUE)
    mm(lay$heights[lay$x2labels_row])
  }
  w <- function(q) {
    lay <- lay_of(q, guides = TRUE)
    mm(lay$widths[lay$y2labels_col])
  }
  plain <- p |>
    scale_x_continuous(sec.axis = dup_axis()) |>
    scale_y_continuous(sec.axis = dup_axis())
  # long labels turned upright take a taller row
  expect_gt(
    h(plain |> guides(x.sec = guide_axis(angle = 90))),
    h(plain) + 3
  )
  # staggered over two columns, the labels take about twice the width
  expect_gt(
    w(plain |> guides(y.sec = guide_axis(n.dodge = 2))),
    1.5 * w(plain) - 2
  )
  # guide_none() leaves no room for labels or ticks
  expect_equal(h(plain |> guides(x.sec = "none")), 0)
  expect_equal(w(plain |> guides(y.sec = "none")), 0)
})

test_that("the y tick gutter fits the widest label", {
  d <- data.frame(x = 1:2, y = c("1111111", "WWWW"))
  p <- vplot(d) |> mark_point(x = x, y = y)
  lay <- lay_of(p, guides = TRUE)
  el <- plot_theme(p)[["axis.text.y"]]
  w <- vellumplot:::.el_strwidth(c("1111111", "WWWW"), el)
  skip_if_not(w[2] > w[1], "WWWW is not wider than 1111111 in this font")
  drawn <- mm(vellum::vl_grob_width(
    vellumplot:::.axis_text_grob("WWWW", el, c("right", "centre"))
  ))
  expect_gte(mm(lay$widths[lay$ylabels_col]), drawn)
})

test_that("rich strips pick the tallest label in the strip font", {
  el <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())[[
    "strip.text"
  ]]
  tall <- vellum::vl_md("a\n\nb\n\nc")
  probe <- vellumplot:::.strip_probe(list(vellum::vl_md("**a**"), tall), el)
  expect_identical(probe, tall)
  # plain labels still probe by line count
  expect_identical(
    vellumplot:::.strip_probe(list(vellum::vl_md("a"), "x\ny\nz"), el),
    "Ag\nAg\nAg"
  )
})

test_that("a rotated plot tag reserves its rotated height", {
  tag <- "A tag that is long"
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    labs(tag = tag)
  flat <- lay_of(p, guides = TRUE)
  p_up <- theme(p, plot.tag = element_text(angle = 90))
  up <- lay_of(p_up, guides = TRUE)
  el <- plot_theme(p_up)[["plot.tag"]]
  w <- vellumplot:::.el_strwidth(tag, el)
  h_flat <- mm(flat$heights[flat$tag_row])
  h_up <- mm(up$heights[up$tag_row])
  expect_gt(h_up, h_flat)
  expect_gte(h_up, w)
})

test_that("rotated composition title bands reserve their rotated height", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  b <- vplot(mtcars) |> mark_point(x = hp, y = mpg)
  title <- "A figure title"
  comp <- hconcat(a, b) |> compose_annotation(title = title)
  plans <- vellumplot:::.comp_plans(comp, ctx = NULL)$plans
  grid_h <- function(rt0) {
    glo <- vellumplot:::.composition_grid(plans, comp, rt0)
    mm(glo$heights[glo$figtitle_row])
  }
  th <- vellumplot:::.theme_default()
  flat <- grid_h(vellumplot:::.resolve_theme(th))
  th$plot.title <- element_text(size = 14, angle = 90)
  rt_up <- vellumplot:::.resolve_theme(th)
  up <- grid_h(rt_up)
  expect_gt(up, flat)
  expect_gte(up, vellumplot:::.el_strwidth(title, rt_up[["plot.title"]]))
})

test_that("a rotated multi-line y label sets the gutter by its line count", {
  d <- data.frame(x = 1:2, y = c("Alpha\nBeta\nGamma", "WWWWWWWWWW"))
  p <- vplot(d, width = 4, height = 3) |>
    mark_point(x = x, y = y) |>
    theme(axis.text.y = element_text(angle = 90))
  lay <- lay_of(p, guides = TRUE)
  el <- plot_theme(p)[["axis.text.y"]]
  tall <- mm(vellum::vl_grob_width(
    vellumplot:::.el_txt("Alpha\nBeta\nGamma", el, 90)
  ))
  expect_gte(mm(lay$widths[lay$ylabels_col]), tall)
})

test_that("dodged multi-line x labels keep their stagger", {
  d <- data.frame(
    x = c("Alpha\nBeta\nGamma", "WWWWWWW", "Delta\nEps\nZeta", "WWWWWW2"),
    y = 1:4
  )
  p <- vplot(d, width = 5, height = 3) |>
    mark_point(x = x, y = y) |>
    scale_x_discrete(guide = guide_axis(n.dodge = 2))
  ss <- vellum::vl_as_scene_spec(vellum::as_vellum_scene(p))
  ys <- list()
  walk <- function(n) {
    if (!is.list(n)) {
      return()
    }
    if (identical(n$class, "grob_text")) {
      lab <- n$label$v[1]
      if (lab %in% d$x) ys[[lab]] <<- n$y
    }
    for (k in n) {
      walk(k)
    }
  }
  walk(ss$root)
  # the second row sits a full three-line label below the first
  el <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())[[
    "axis.text.x"
  ]]
  h3 <- mm(vellum::vl_grob_height(
    vellumplot:::.axis_text_grob("Alpha\nBeta\nGamma", el, c("centre", "top"))
  ))
  lay <- lay_of(p, guides = TRUE)
  row_h <- mm(lay$heights[lay$xlabels_row[1]])
  expect_gte(row_h, 2 * h3)
  expect_false(identical(ys[["Alpha\nBeta\nGamma"]], ys[["WWWWWWW"]]))
})

test_that("composition auto-tags get a track above each row", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  b <- vplot(mtcars) |> mark_point(x = hp, y = mpg)
  comp <- concat(a, b, a, ncol = 2) |>
    compose_annotation(tag_levels = "A", tag_prefix = "Panel ")
  plans <- vellumplot:::.comp_plans(comp, ctx = NULL)$plans
  th <- vellumplot:::.theme_default()
  glo_of <- function(th) {
    rt0 <- vellumplot:::.resolve_theme(th)
    list(g = vellumplot:::.composition_grid(plans, comp, rt0), rt = rt0)
  }
  flat <- glo_of(th)
  g <- flat$g
  expect_identical(g$tags, c("Panel A", "Panel B", "Panel C"))
  rows <- vapply(g$map, `[[`, integer(1), "ctag_row")
  # one band per row of cells, just above the row's own tag track
  expect_identical(rows[1], rows[2])
  expect_false(rows[3] == rows[1])
  tk <- vellumplot:::.comp_track_model(g, plans, comp)
  tag_row <- function(r) {
    tk$index[tk$dir == "row" & tk$block == r & tk$id == "tag"]
  }
  expect_identical(rows + 1L, c(tag_row(1L), tag_row(1L), tag_row(2L)))
  el <- flat$rt[["plot.tag"]]
  expect_gte(mm(g$heights[rows[1]]), vellumplot:::.el_strheight("Panel A", el))
  # rotated, the band is as tall as the rotated tag
  th$plot.tag <- element_text(size = 14, angle = 90)
  up <- glo_of(th)
  h_up <- mm(up$g$heights[rows[1]])
  expect_gt(h_up, mm(g$heights[rows[1]]))
  expect_gte(h_up, vellumplot:::.el_strwidth("Panel A", up$rt[["plot.tag"]]))
  # a blank tag element takes no track
  th$plot.tag <- element_blank()
  none <- glo_of(th)$g
  expect_null(none$tags)
  expect_true(all(is.na(vapply(none$map, `[[`, integer(1), "ctag_row"))))
})

test_that("a composition tag no longer overlaps its panel", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  comp <- hconcat(a, a) |>
    compose_annotation(tag_levels = "A") |>
    theme(plot.tag = element_text(size = 20))
  sm <- vellum::vl_scene_model(vellum::as_vellum_scene(comp))
  pan <- sm$panels[grepl("panel-", sm$panels$name), , drop = FALSE]
  plain <- vellum::vl_scene_model(vellum::as_vellum_scene(hconcat(a, a)))$panels
  plain <- plain[grepl("panel-", plain$name), , drop = FALSE]
  # the panels moved down by the tag band
  expect_true(all(pan$py0 > plain$py0 + 5))
})

test_that("a non-aligned composition draws its tags too", {
  # (three panel rows beside one: the panel grids do not line up)
  faceted <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~cyl, ncol = 1)
  bar <- vplot(mtcars) |> mark_bar(x = factor(gear))
  comp <- concat(faceted, bar, plot_spacer(), bar, ncol = 2) |>
    compose_annotation(tag_levels = "a", tag_suffix = ")")
  expect_false(vellumplot:::.comp_alignable(comp))
  sc <- vellum::as_vellum_scene(comp)
  svg <- vellum::vl_scene_svg(sc)
  # one tag per drawn cell, the spacer skipped
  for (tg in c("a)", "b)", "c)")) {
    expect_match(svg, paste0(">", tg, "<"), fixed = TRUE)
  }
  expect_no_match(svg, ">d)<", fixed = TRUE)
  # each row of cells gets its own band: the panels sit below the tags
  sm <- vellum::vl_scene_model(sc)
  pan <- sm$panels[grepl("panel-", sm$panels$name), , drop = FALSE]
  plain <- vellum::vl_scene_model(vellum::as_vellum_scene(
    concat(faceted, bar, plot_spacer(), bar, ncol = 2)
  ))$panels
  plain <- plain[grepl("panel-", plain$name), , drop = FALSE]
  expect_identical(nrow(pan), nrow(plain))
  expect_true(all(pan$py0 > plain$py0))
  # a blank tag element takes no band and draws nothing
  blank <- comp |> theme(plot.tag = element_blank())
  expect_no_match(
    vellum::vl_scene_svg(vellum::as_vellum_scene(blank)),
    ">a)<",
    fixed = TRUE
  )
})

# End tick labels that hang past the panel get room when the plot margin
# cannot hold them.

edge_plot <- function(margin) {
  vplot(mtcars, width = 4, height = 2.5) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(limits = c(1, 6), breaks = 1:6, expand = c(0, 0)) |>
    scale_y_continuous(
      limits = c(10, 35),
      breaks = c(10, 20, 35),
      expand = c(0, 0)
    ) |>
    theme(plot.margin = margin, axis.title.y = element_blank())
}

test_that("a zero margin gets a spacer for the top and right end labels", {
  lay <- lay_of(edge_plot(0), page = TRUE)
  rt <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())
  half_h <- mm(vellum::vl_grob_height(
    vellumplot:::.axis_text_grob(
      "35",
      rt[["axis.text.y"]],
      c("right", "centre")
    )
  )) /
    2
  half_w <- mm(vellum::vl_grob_width(
    vellumplot:::.axis_text_grob("6", rt[["axis.text.x"]], c("centre", "top"))
  )) /
    2
  # the panel moved down / in by one spacer track
  expect_identical(lay$panel_row, 2L)
  expect_equal(mm(lay$heights[1]), half_h, tolerance = 1e-6)
  n <- length(lay$widths)
  expect_equal(mm(lay$widths[n]), half_w, tolerance = 1e-6)
  # every other index followed the shift
  expect_identical(lay$xlabels_row, 3L)
  expect_identical(lay$nrow_total, length(lay$heights))
  expect_no_error(vellum::as_vellum_scene(edge_plot(0)))
})

test_that("the default margin absorbs the overhang: no spacer", {
  lay <- lay_of(edge_plot(5.5), page = TRUE)
  plain <- lay_of(
    vplot(mtcars, width = 4, height = 2.5) |>
      mark_point(x = wt, y = mpg) |>
      theme(axis.title.y = element_blank()),
    page = TRUE
  )
  expect_identical(lay$panel_row, plain$panel_row)
  expect_identical(length(lay$widths), length(plain$widths))
  expect_identical(length(lay$heights), length(plain$heights))
})

test_that("an end break inside the panel needs less room", {
  # hp's top break, 300, sits well below its padded top, 349
  p <- vplot(mtcars, width = 4, height = 2.5) |>
    mark_point(x = wt, y = hp) |>
    theme(plot.margin = 0, axis.title.y = element_blank())
  lay <- lay_of(p, page = TRUE)
  # default expansion keeps the top break well clear of the edge
  expect_identical(lay$panel_row, 1L)
})

test_that(".shift_tracks() leaves NA and unused zero indices alone", {
  lay <- list(
    panel_row = c(2L, 4L),
    wrapstrip_row = c(0L, 0L),
    tag_row = NA_integer_,
    panel_col = 3L,
    legend_cols = c(left = NA_integer_, right = 5L)
  )
  out <- vellumplot:::.shift_tracks(lay, 1L, 1L)
  expect_identical(out$panel_row, c(3L, 5L))
  expect_identical(out$wrapstrip_row, c(0L, 0L))
  expect_identical(out$tag_row, NA_integer_)
  expect_identical(out$panel_col, 4L)
  expect_identical(out$legend_cols, c(left = NA_integer_, right = 6L))
})

test_that("coord_trans places the end breaks where the warped axis draws them", {
  d <- data.frame(x = c(1, 10, 100, 1000), y = 1:4)
  p <- vplot(d, width = 5, height = 3) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(
      breaks = c(1, 10, 100, 900),
      labels = c("1", "10", "100", "900000"),
      expand = c(0, 0)
    ) |>
    theme(plot.margin = 0)
  right_spacer <- function(q) {
    pl <- vellumplot:::.build_panels(q)
    rt <- plot_theme(q)
    lay <- vellumplot:::.build_layout(
      pl,
      list(),
      q@labels,
      rt,
      coord = vellumplot:::.coord_of(q),
      page_width = q@width,
      page_height = q@height
    )
    n <- length(lay$widths)
    if (n > max(lay$panel_col)) mm(lay$widths[n]) else 0
  }
  # untransformed, 900 sits a tenth of the panel in from the edge: no spacer
  expect_identical(right_spacer(p), 0)
  # on a log10 axis it sits almost at the edge, so "900000" needs room
  expect_gt(right_spacer(coord_trans(p, x = "log10")), 0)
})

# Opposite sides solved together, budgets refreshed, composition cells.

conv_mm <- function(u) {
  vapply(
    seq_along(u),
    function(i) tryCatch(mm(u[i]), error = function(e) NA_real_),
    numeric(1)
  )
}

test_that("top and bottom spacers are solved together: no residual clip", {
  p <- vplot(mtcars, width = 4, height = 1.6) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(
      limits = c(10, 35),
      breaks = c(10, 20, 30, 35),
      expand = c(0.02, 0)
    ) |>
    theme(
      plot.margin = 0,
      axis.text.x = element_blank(),
      axis.ticks.x = element_blank(),
      axis.title = element_blank(),
      axis.text.y = element_text(size = 30)
    )
  pl <- vellumplot:::.build_panels(p)
  rt <- plot_theme(p)
  lay <- lay_of(p, page = TRUE)
  h <- conv_mm(lay$heights)
  n <- length(h)
  expect_identical(lay$panel_row, 2L)
  expect_gt(h[1], 0)
  expect_gt(h[n], 0)
  panel <- p@height * 25.4 - sum(h, na.rm = TRUE)
  ex <- vellumplot:::.end_tick_extent(
    pl$scales$y,
    rt[["axis.text.y"]],
    0,
    c("right", "centre"),
    "y"
  )
  # each end label fits in its spacer plus the end gap of the shrunk panel
  expect_lte(ex$e[1] - (h[n] + ex$g[1] * panel), 1e-3)
  expect_lte(ex$e[2] - (h[1] + ex$g[2] * panel), 1e-3)
})

test_that(".solve_overhang() grows monotonically and stops when settled", {
  calls <- 0L
  s <- vellumplot:::.solve_overhang(function(s) {
    calls <<- calls + 1L
    # each side needs 2 mm plus a tenth of the opposite side's spacer
    c(t = 2 + 0.1 * s[["b"]], r = 0, b = 2 + 0.1 * s[["t"]], l = 0)
  })
  # iterated until no side grows by more than 1e-3 mm
  expect_equal(s[["t"]], 2 / 0.9, tolerance = 1e-3)
  expect_lte(calls, 6L)
  one <- 0L
  vellumplot:::.solve_overhang(function(s) {
    one <<- one + 1L
    c(t = 1, r = 0, b = 0, l = 0)
  })
  expect_identical(one, 2L)
})

test_that("a left / right spacer narrows the x wrap budget", {
  p <- vplot(data.frame(x = 1:4, y = 1:4), width = 3.2, height = 2.5) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(
      breaks = 1:4,
      labels = c(
        "A long label one",
        "Another long label",
        "Third long label here",
        "End label WWWWWW"
      ),
      expand = c(0.02, 0)
    ) |>
    theme(
      plot.margin = 0,
      axis.text.y = element_blank(),
      axis.ticks.y = element_blank(),
      axis.title = element_blank()
    )
  lay <- lay_of(p, page = TRUE)
  w <- conv_mm(lay$widths)
  spacers <- w[1] + w[length(w)]
  expect_gt(spacers, 0)
  # the distance between two ticks (the limits expanded by 2% a side) less
  # the gap wrapped labels keep
  # (evenly spaced ticks: every wrapped label gets the same budget)
  expect_equal(
    unique(round(lay$xwrap_mm[is.finite(lay$xwrap_mm)], 9)),
    (p@width * 25.4 - spacers) / (3 * 1.04) - vellumplot:::.TICK_WRAP_GAP_MM,
    tolerance = 1e-6
  )
})

test_that("an aligned composition gives edge cells their end-tick room", {
  edge <- function(q) {
    q |>
      scale_y_continuous(
        limits = c(10, 35),
        breaks = c(10, 20, 35),
        expand = c(0, 0)
      )
  }
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> edge()
  b <- vplot(mtcars) |>
    mark_point(x = hp, y = mpg) |>
    scale_x_continuous(
      limits = c(50, 350),
      breaks = c(50, 200, 350),
      expand = c(0, 0)
    )
  panels <- function(x) {
    p <- vellum::vl_scene_model(vellum::as_vellum_scene(x))$panels
    p[grepl("panel-", p$name), , drop = FALSE]
  }
  tight <- hconcat(a, b) |> theme(plot.margin = 0)
  pc <- panels(tight)
  # the top y label and the last x label get room at the page edge
  expect_gt(min(pc$py0), 1)
  expect_gt(tight@width * tight@dpi - max(pc$px1), 1)
  # the default margin holds them: the layout is unchanged
  loose <- panels(hconcat(a, b))
  plo <- panels(hconcat(
    vplot(mtcars) |> mark_point(x = wt, y = mpg),
    vplot(mtcars) |> mark_point(x = hp, y = mpg)
  ))
  expect_equal(min(loose$py0), min(plo$py0), tolerance = 1e-6)
})

test_that("an uncomputable need keeps the spacers found so far", {
  s <- vellumplot:::.solve_overhang(function(s) {
    if (s[["t"]] > 0) {
      c(t = NA, r = NA, b = NA, l = NA)
    } else {
      c(t = 3, r = 0, b = 1, l = 0)
    }
  })
  expect_identical(s, c(t = 3, r = 0, b = 1, l = 0))
})

test_that("spacers that eat the page never error", {
  p <- vplot(mtcars, width = 3, height = 0.75) |>
    mark_point(x = wt, y = mpg) |>
    theme(plot.margin = 0, axis.text = element_text(size = 30))
  # (too short for its rows, it drops some and warns)
  expect_no_error(suppressWarnings(vellum::as_vellum_scene(p)))
  # a compact sweep of small pages, big text and facets at zero margin
  for (fac in c("none", "wrap", "grid")) {
    for (h in c(0.6, 0.9)) {
      for (sz in c(30, 45)) {
        q <- vplot(mtcars, width = 1.5, height = h) |>
          mark_point(x = wt, y = mpg) |>
          theme(plot.margin = 0, axis.text = element_text(size = sz))
        q <- switch(
          fac,
          none = q,
          wrap = facet_wrap(q, ~am),
          grid = facet_grid(q, am ~ vs)
        )
        expect_no_error(suppressWarnings(vellum::as_vellum_scene(q)))
      }
    }
  }
  tiny <- hconcat(
    vplot(mtcars) |> mark_point(x = wt, y = mpg),
    vplot(mtcars) |> mark_point(x = hp, y = mpg),
    width = 2,
    height = 0.6
  ) |>
    theme(plot.margin = 0, axis.text = element_text(size = 40))
  expect_no_error(suppressWarnings(vellum::as_vellum_scene(tiny)))
})

test_that("end breaks well inside the panel converge with no residual clip", {
  # end breaks a third of the way in (g ~ 0.36): each side's spacer shrinks
  # the panel and so the other side's end gap a lot; a fixed 3-pass cap left
  # ~0.2 mm clipped here
  p <- vplot(mtcars, width = 4, height = 1.4) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(
      limits = c(10, 35),
      breaks = c(19, 26),
      expand = c(0, 0)
    ) |>
    theme(
      plot.margin = 0,
      axis.text.x = element_blank(),
      axis.ticks.x = element_blank(),
      axis.title = element_blank(),
      axis.text.y = element_text(size = 80)
    )
  pl <- vellumplot:::.build_panels(p)
  rt <- plot_theme(p)
  lay <- lay_of(p, page = TRUE)
  h <- conv_mm(lay$heights)
  n <- length(h)
  # both spacers present and a real panel left (text widths vary by platform)
  expect_identical(lay$panel_row, 2L)
  panel <- p@height * 25.4 - sum(h, na.rm = TRUE)
  expect_gt(panel, 3)
  ex <- vellumplot:::.end_tick_extent(
    pl$scales$y,
    rt[["axis.text.y"]],
    0,
    c("right", "centre"),
    "y"
  )
  expect_gt(ex$g[1], 0.3)
  expect_lte(ex$e[1] - (h[n] + ex$g[1] * panel), 2e-3)
  expect_lte(ex$e[2] - (h[1] + ex$g[2] * panel), 2e-3)
})

# A spacer that narrowed the wrap budget shrinks back to what the
# wrapped end labels need.

test_that(".solve_overhang() shrinks to the need when it falls as it grows", {
  # a wrap-like need: the bigger the spacer, the narrower the labels
  need <- function(s) c(t = 0, r = 10 - 0.5 * s[["r"]], b = 0, l = 0)
  s <- vellumplot:::.solve_overhang(need)
  # the fixed point s = 10 - s / 2 (to 0.05 mm, from above), not the first
  # pass's 10
  expect_gte(s[["r"]], 20 / 3 - 1e-3)
  expect_lte(s[["r"]], 20 / 3 + 0.05)
  expect_lte(need(s)[["r"]], s[["r"]] + 1e-3)
  # two sides sharing one budget: the tight side grows a little so the other
  # can shrink a lot (each needs 8 - (l + r) / 4, and the first pass leaves
  # r far above it)
  calls <- 0L
  shared <- function(s) {
    calls <<- calls + 1L
    lr <- s[["l"]] + s[["r"]]
    c(
      t = 0,
      r = if (lr == 0) 9 else 8 - lr / 4,
      b = 0,
      l = if (lr == 0) 4 else 8 - lr / 4
    )
  }
  s2 <- vellumplot:::.solve_overhang(shared)
  expect_equal(s2[["l"]], 16 / 3, tolerance = 0.05)
  expect_equal(s2[["r"]], 16 / 3, tolerance = 0.05)
  expect_true(all(shared(s2) <= s2 + 1e-3))
  expect_lte(calls, 12L)
  # a need the shrunk spacer covers outright is taken as it is
  step <- function(s) c(t = 0, r = if (s[["r"]] > 0) 3 else 5, b = 0, l = 0)
  expect_identical(vellumplot:::.solve_overhang(step)[["r"]], 3)
})

test_that("wrapped end labels get the spacer they need, no more", {
  p <- vplot(data.frame(x = 1:4, y = 1:4), width = 3.2, height = 2.5) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(
      breaks = 1:4,
      labels = c(
        "A long label one",
        "Another long label",
        "Third long label here",
        "End label WWWWWW"
      ),
      expand = c(0.02, 0)
    ) |>
    theme(
      plot.margin = 0,
      axis.text.y = element_blank(),
      axis.ticks.y = element_blank(),
      axis.title = element_blank()
    )
  lay <- lay_of(p, page = TRUE)
  w <- conv_mm(lay$widths)
  r <- w[length(w)]
  panel <- p@width * 25.4 - w[1] - r
  pl <- vellumplot:::.build_panels(p)
  rt <- plot_theme(p)
  ex <- vellumplot:::.end_tick_extent(
    pl$scales$x,
    rt[["axis.text.x"]],
    0,
    c("centre", "top"),
    "x",
    wrap_mm = lay$xwrap_mm
  )
  # the last label, wrapped at the final budget, fits its spacer plus the end
  # gap exactly: not clipped, and not ~2 mm over (as the first pass left it)
  expect_equal(ex$e[2], r + ex$g[2] * panel, tolerance = 1e-2)
})

test_that("long end labels at both ends share the wrap budget", {
  labs <- c(
    "A long label one",
    "Another long label",
    "Third long label here",
    "End label WWWWWW"
  )
  # The slack each end label leaves at its side of the page (mm): the tracks
  # outside the panel and the end gap, less how far the label reaches.
  slack_at <- function(width) {
    p <- vplot(data.frame(x = 1:4, y = 1:4), width = width, height = 2.5) |>
      mark_point(x = x, y = y) |>
      scale_x_continuous(breaks = 1:4, labels = labs, expand = c(0, 0)) |>
      theme(
        plot.margin = 0,
        axis.text.y = element_blank(),
        axis.ticks.y = element_blank(),
        axis.title = element_blank()
      )
    lay <- lay_of(p, page = TRUE)
    w <- conv_mm(lay$widths)
    pc <- lay$panel_col[1]
    l <- sum(w[seq_len(pc - 1L)], na.rm = TRUE)
    r <- sum(w[-seq_len(pc)], na.rm = TRUE)
    pl <- vellumplot:::.build_panels(p)
    rt <- plot_theme(p)
    panel <- p@width * 25.4 - sum(w, na.rm = TRUE)
    ex <- vellumplot:::.end_tick_extent(
      pl$scales$x,
      rt[["axis.text.x"]],
      0,
      c("centre", "top"),
      "x",
      wrap_mm = lay$xwrap_mm
    )
    c(l + ex$g[1] * panel - ex$e[1], r + ex$g[2] * panel - ex$e[2])
  }
  # Over a sweep of widths (so the test does not hang on one font's metrics):
  # the end labels always fit, and the spacers are mostly tight (a
  # grow-then-shrink-down search would leave r ~2.3 mm over here, and the
  # shared offset up to ~3 mm over where an end label's wrap switches).
  # Where keeping a label wrapped pins the spacers' total (wider panels
  # unwrap it, and its single line needs more), the spare room is left on
  # both sides: no spacer fits exactly there.
  sl <- vapply(seq(3.6, 5.6, by = 0.1), slack_at, numeric(2))
  expect_true(all(sl >= -1e-2))
  expect_gte(mean(apply(sl <= 0.1, 2, all)), 0.8)
})

# An end label whose wrap flips near the solution. A model of the
# geometry, with no glyph widths: an x axis with end breaks at the panel
# edges, whose first and last labels reach half their width past them, and
# wrap (to a narrower width) once the panel is narrower than a threshold.
overhang_model <- function(
  page,
  wide = c(22.6, 32.1),
  wrapped = c(16.4, 18),
  wrap_below = c(72, 90)
) {
  function(s) {
    panel <- page - s[["l"]] - s[["r"]]
    reach <- ifelse(panel < wrap_below, wrapped, wide) / 2
    c(t = 0, r = reach[2], b = 0, l = reach[1])
  }
}

# The smallest total spacer that covers both ends (each end's need depends
# only on the panel width, so only on the total).
overhang_min_total <- function(need, page) {
  tot <- seq(0, 60, by = 1e-3)
  ok <- vapply(
    tot,
    function(t) {
      n <- need(c(t = 0, r = t / 2, b = 0, l = t / 2))
      n[["l"]] + n[["r"]] <= t
    },
    NA
  )
  tot[which(ok)[1]]
}

test_that(".solve_overhang() shrinks the side a wrap flip held up", {
  # The grown spacers wrap both end labels; the shared offset search then
  # lands where the first label is single-line again and covers its need
  # with the last label still wrapped, leaving r ~3 mm over.
  need <- overhang_model(96)
  s <- vellumplot:::.solve_overhang(need)
  expect_true(all(need(s) <= s + 1e-3))
  expect_equal(s[["l"]], 11.3, tolerance = 0.06)
  expect_equal(s[["r"]], 9, tolerance = 0.06)
  # Here one side must grow for the other to shrink: dropping r alone
  # unwraps the first label, so l takes its single line and r its wrapped one.
  need94 <- overhang_model(94)
  s94 <- vellumplot:::.solve_overhang(need94)
  expect_true(all(need94(s94) <= s94 + 1e-3))
  expect_equal(sum(s94), overhang_min_total(need94, 94), tolerance = 0.1)
})

test_that("an infinite shortfall in the offset search bisects", {
  # A side not in play (t) starts needing room at a trial offset, so the
  # shortfall there is infinite; false position gave NaN spacers.
  step <- function(p, th, lv, g) max(0, lv[findInterval(p, th) + 1] - g * p)
  need <- function(s) {
    if (anyNA(s)) {
      stop("need() called with NaN spacers")
    }
    pan <- 187.47 - s[["l"]] - s[["r"]]
    pv <- 79.84 - s[["t"]] - s[["b"]]
    c(
      t = step(pv, c(111.4, 155.6), c(3.41, 16.83, 23.02), 0.0602),
      r = step(pan, c(165.0, 169.5), c(1.33, 16.77, 19.27), 0),
      b = step(pv, numeric(0), 17.24, 0.00547),
      l = step(
        pan,
        c(27.59, 52.89, 198.38),
        c(6.61, 8.53, 12.81, 23.40),
        0.0465
      )
    )
  }
  s <- vellumplot:::.solve_overhang(need)
  expect_false(anyNA(s))
  expect_true(all(need(s) <= s + 1e-3))
})

test_that("end-label spacers are tight across a page sweep", {
  # Never clipped, and no more in total than the smallest covering total
  # (to the search's 0.05 mm per side), at every page width: the wraps flip
  # at different widths across the sweep.
  for (page in seq(60, 140, by = 2)) {
    need <- overhang_model(page)
    s <- vellumplot:::.solve_overhang(need)
    expect_true(all(need(s) <= s + 1e-3), label = paste("covers at", page))
    expect_lte(
      sum(s) - overhang_min_total(need, page),
      0.1,
      label = paste("total over the minimum at", page)
    )
  }
  # a different flip order: the first label wraps at the wider panel
  for (page in seq(60, 140, by = 4)) {
    need <- overhang_model(page, c(30, 20), c(12, 15), c(95, 70))
    s <- vellumplot:::.solve_overhang(need)
    expect_true(all(need(s) <= s + 1e-3), label = paste("covers at", page))
    expect_lte(sum(s) - overhang_min_total(need, page), 0.1)
  }
})

test_that("a wrapped end label reaches half its widest line", {
  rt <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())
  el <- rt[["axis.text.x"]]
  lab <- "last break here wrapped"
  wrap <- 25
  lw <- vellumplot:::.wrapped_line_mm(lab, el, wrap)
  # greedy wrap: "last break here" / "wrapped"
  expect_equal(
    lw,
    vellumplot:::.el_strwidth(
      "last break here",
      el,
      features = vellumplot:::.TNUM
    )
  )
  expect_lt(lw, wrap)
  # Not wrapped, or not a plain string: nothing to measure.
  expect_true(is.na(vellumplot:::.wrapped_line_mm(lab, el, NA_real_)))
  expect_true(is.na(vellumplot:::.wrapped_line_mm(NA_character_, el, wrap)))
  # A word wider than the box is broken to fit it, when it can be
  # in three lines; else it keeps a line of its own, as vellum wraps it.
  long <- "Antidisestablishmentarianism x"
  expect_lte(vellumplot:::.wrapped_line_mm(long, el, 25), 25)
  expect_equal(
    vellumplot:::.wrapped_line_mm(long, el, 5),
    vellumplot:::.el_strwidth(
      "Antidisestablishmentarianism",
      el,
      features = vellumplot:::.TNUM
    )
  )
  sc <- list(breaks = c(1, 10), labels = c("first", lab), domain = c(1, 10))
  ex <- vellumplot:::.end_tick_extent(
    sc,
    el,
    0,
    c("centre", "top"),
    "x",
    wrap_mm = wrap
  )
  expect_equal(ex$e[2], lw / 2)
  # A word wider than the box is broken to fit it, so it reaches no further
  # than half the box; one too long for three lines in the box
  # reserves its full width, past the box, as before.
  big <- "Supercalifragilisticexpialidocious"
  sc2 <- list(breaks = c(1, 10), labels = c("first", big), domain = c(1, 10))
  ex2 <- vellumplot:::.end_tick_extent(
    sc2,
    el,
    0,
    c("centre", "top"),
    "x",
    wrap_mm = 30
  )
  expect_lte(ex2$e[2], 30 / 2)
  ex3 <- vellumplot:::.end_tick_extent(
    sc2,
    el,
    0,
    c("centre", "top"),
    "x",
    wrap_mm = 10
  )
  expect_equal(
    ex3$e[2],
    vellumplot:::.el_strwidth(big, el, features = vellumplot:::.TNUM) / 2,
    tolerance = 1e-6
  )
  # Unwrapped, the reach is half the label as before.
  ex0 <- vellumplot:::.end_tick_extent(sc, el, 0, c("centre", "top"), "x")
  expect_equal(
    ex0$e[2],
    vellumplot:::.el_strwidth(lab, el, features = vellumplot:::.TNUM) / 2,
    tolerance = 1e-3
  )
})

# A word wider than its wrap box must not run into the neighbouring tick's
# label. It is broken across lines (at its own hyphen, else between letters
# with a hyphen added) so every piece fits the box.
test_that("an overlong word in a wrapped tick label is hyphenated", {
  rt <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())
  el <- rt[["axis.text.x"]]
  w <- function(x) {
    vellumplot:::.el_strwidth(x, el, features = vellumplot:::.TNUM)
  }
  hy <- function(x, mm) vellumplot:::.hyphenate_label(x, el, mm)
  gutter <- vellumplot:::.HYPHEN_GUTTER_MM
  big <- "Antidisestablishment of the old regime"
  out <- hy(big, 20)
  first <- strsplit(out, " ")[[1]][1]
  pieces <- strsplit(first, "\n")[[1]]
  expect_gt(length(pieces), 1L)
  expect_lte(length(pieces), vellumplot:::.HYPHEN_MAX_LINES)
  expect_true(endsWith(pieces[1], "-"))
  # the pieces put back together are the word, each fits the box less the
  # gutter, and each keeps at least .HYPHEN_MIN letters
  expect_identical(gsub("-\n", "", first), "Antidisestablishment")
  expect_true(all(w(pieces) <= 20 - gutter))
  expect_true(all(nchar(sub("-$", "", pieces)) >= vellumplot:::.HYPHEN_MIN))
  # the rest of the label is left to the word wrap
  expect_match(out, " of the old regime$")
  # An existing hyphen is the preferred break.
  hw <- hy("Counter-revolutionaries", w("Counter-revolution") + gutter)
  expect_identical(hw, "Counter-\nrevolutionaries")
  # A word that needs more than three lines in the box is left whole, as
  # before, rather than stacked into a tower of fragments.
  long <- "Pneumonoultramicroscopicsilicovolcanoconiosis"
  expect_identical(hy(long, 12), long)
  # Greek and Cyrillic break; CJK, Arabic, Hebrew, numbers and codes don't.
  expect_match(
    hy(
      "\u042d\u043b\u0435\u043a\u0442\u0440\u043e\u044d\u043d\u0446\u0435\u0444\u0430\u043b\u043e\u0433\u0440\u0430\u0444\u0438\u044f",
      25
    ),
    "-\n",
    fixed = TRUE
  )
  cjk <- "\u56fd\u969b\u6a19\u6e96\u5316\u6a5f\u69cb\u59d4\u54e1\u4f1a\u7dcf\u4f1a\u8b70\u4e8b\u9332"
  expect_identical(hy(cjk, 20), cjk)
  heb <- "\u05d1\u05d9\u05ea\u05d4\u05e1\u05e4\u05e8\u05d4\u05d2\u05d1\u05d5\u05d4\u05dc\u05de\u05d3\u05e2\u05d9\u05d4\u05e8\u05d5\u05d7"
  expect_identical(hy(heb, 20), heb)
  expect_identical(hy("1000000000", 3), "1000000000")
  expect_identical(hy("ABC123XYZ789", 3), "ABC123XYZ789")
  # A decomposed accent breaks like the composed one and stays on its letter.
  nfc <- "\u00e9l\u00e9vationpr\u00e9sidentielle"
  nfd <- "e\u0301le\u0301vationpre\u0301sidentielle"
  hc <- hy(nfc, 20)
  hd <- hy(nfd, 20)
  expect_match(hc, "-\n", fixed = TRUE)
  expect_match(hd, "-\n", fixed = TRUE)
  expect_false(grepl("\n\u0301", hd, fixed = TRUE))
  # Labels whose words fit are unchanged; so are NA and rich labels.
  expect_identical(hy("North region sales", 12), "North region sales")
  expect_identical(hy(NA_character_, 3), NA_character_)
  m <- vl_md("**Supercalifragilistic**")
  expect_identical(hy(m, 3), m)
})

test_that("wrapped tick labels with an overlong word no longer overlap", {
  d <- data.frame(
    k = c("Antidisestablishment of the old regime", "b", "c", "d", "e", "f"),
    v = 1:6
  )
  p <- vplot(d, width = 4, height = 3) |> mark_bar(x = k, y = v)
  s <- vellum::vl_as_scene_spec(vellum::as_vellum_scene(p))
  labs <- character()
  walk <- function(node) {
    if (identical(node$class, "grob_text")) {
      v <- node$label
      if (is.list(v) && !is.null(v$v)) {
        v <- v$v
      }
      labs <<- c(labs, unlist(v))
    }
    for (ch in node) {
      if (is.list(ch)) walk(ch)
    }
  }
  walk(s$root)
  expect_true(any(grepl("^Antidis[a-z]*-\n", labs)))
  # A label that fits draws as before.
  d2 <- data.frame(k = c("North region sales", "South region", "East"), v = 1:3)
  p2 <- vplot(d2, width = 3, height = 3) |> mark_bar(x = k, y = v)
  s2 <- vellum::vl_as_scene_spec(vellum::as_vellum_scene(p2))
  labs <- character()
  walk(s2$root)
  expect_false(any(grepl("-\n", labs)))
})

test_that("wrapped tick labels hang from the panel, clear of the axis title", {
  k <- paste0(
    "Pneu mono ultra micro scopi csili ",
    letters[1:8],
    "vol cano conio sis"
  )
  d <- data.frame(k = factor(k, levels = k), v = seq_along(k))
  for (sz in c(8.8, 11)) {
    # (tall enough that the 11 pt labels' ~45 mm wrapped row stays well under
    # the wrap cap, half the page height, whatever the fonts' metrics)
    p <- vplot(d, width = 6, height = 6) |>
      mark_bar(x = k, y = v) |>
      theme(axis.text.x = element_text(size = sz))
    lay <- lay_of(p, page = TRUE)
    expect_true(vellumplot:::.any_wrap(lay$xwrap_mm))
    row_mm <- vellum::vl_convert(lay$heights[lay$xlabels_row[1]], "mm")
    rt <- plot_theme(p)
    el <- rt[["axis.text.x"]]
    h <- function(l, wrap = NA_real_) {
      g <- vellumplot:::.axis_text_grob(
        l,
        el,
        c("centre", "top"),
        wrap_mm = wrap
      )
      vellum::vl_convert(vellum::vl_grob_height(g), "mm")
    }
    tall <- max(mapply(h, k, lay$xwrap_mm))
    one <- max(vapply(k, h, numeric(1)))
    base_mm <- one + rt[["axis.ticks.length"]] + vellumplot:::.PAD_MM
    # the labels hang from the unwrapped anchor, so their last line ends
    # inside the row; at 0.82 npc of the row they ran past it into the title
    expect_lte(0.18 * base_mm + tall, row_mm + 1e-6)
    expect_gt(0.18 * row_mm + tall, row_mm)
  }
})

# Each data panel's mm per data unit along x and y, and its width and height.
panel_units <- function(p) {
  m <- vellum::vl_scene_model(vellum::as_vellum_scene(p))
  pn <- m$panels[grepl("^panel-", m$panels$name), ]
  data.frame(
    name = pn$name,
    w = pn$px1 - pn$px0,
    h = pn$py1 - pn$py0,
    per_x = (pn$px1 - pn$px0) / (pn$xscale_hi - pn$xscale_lo),
    per_y = (pn$py1 - pn$py0) / (pn$yscale_hi - pn$yscale_lo)
  )
}

test_that("facet_grid(space = \"free\") sizes panels by their scale ranges, as ggplot2", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  free <- panel_units(
    p |> facet_grid(am ~ cyl, scales = "free", space = "free")
  )
  # one data unit takes the same room in every panel
  expect_equal(free$per_x, rep(free$per_x[1], 6), tolerance = 1e-6)
  expect_equal(free$per_y, rep(free$per_y[1], 6), tolerance = 1e-6)
  # the fixed default keeps equal panels
  fixed <- panel_units(p |> facet_grid(am ~ cyl, scales = "free"))
  expect_equal(fixed$w, rep(fixed$w[1], 6), tolerance = 1e-6)
  # free_x frees only the widths
  fx <- panel_units(
    p |> facet_grid(am ~ cyl, scales = "free", space = "free_x")
  )
  expect_equal(fx$per_x, rep(fx$per_x[1], 6), tolerance = 1e-6)
  expect_equal(fx$h, rep(fx$h[1], 6), tolerance = 1e-6)
  # discrete axes: a column with more categories is wider
  m <- transform(mtcars, gear = factor(gear), carb = factor(carb))
  d <- panel_units(
    vplot(m) |>
      mark_point(x = carb, y = mpg) |>
      facet_grid(. ~ am, scales = "free_x", space = "free_x")
  )
  # (am = 0 has four carb levels, am = 1 five)
  expect_equal(d$w[2] / d$w[1], 5 / 4, tolerance = 1e-6)
  skip_if_not_installed("ggplot2")
  g <- ggplot2::ggplotGrob(
    ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
      ggplot2::geom_point() +
      ggplot2::facet_grid(am ~ cyl, scales = "free", space = "free")
  )
  gw <- as.numeric(g$widths[unique(g$layout$l[grepl("^panel", g$layout$name)])])
  expect_equal(free$w[1:3] / sum(free$w[1:3]), gw / sum(gw), tolerance = 1e-6)
})

test_that("facet_grid(space =) refuses a fixed aspect ratio and a polar coord", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    facet_grid(am ~ cyl, scales = "free", space = "free")
  expect_error(
    vellum::as_vellum_scene(p |> theme(aspect.ratio = 1)),
    "fixed aspect ratio"
  )
  expect_error(vellum::as_vellum_scene(p |> coord_polar()), "coord_polar")
})

test_that("facet_grid(space =) under coord_flip() sizes panels by the flipped scales, as ggplot2", {
  skip_if_not_installed("ggplot2")
  for (sp in c("free_x", "free_y", "free")) {
    u <- panel_units(
      vplot(mtcars) |>
        mark_point(x = wt, y = mpg) |>
        facet_grid(am ~ cyl, scales = "free", space = sp) |>
        coord_flip()
    )
    u <- u[order(u$name), ]
    g <- ggplot2::ggplotGrob(
      ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
        ggplot2::geom_point() +
        ggplot2::facet_grid(am ~ cyl, scales = "free", space = sp) +
        ggplot2::coord_flip()
    )
    pl <- g$layout[grepl("^panel", g$layout$name), ]
    gw <- as.numeric(g$widths[sort(unique(pl$l))])
    gh <- as.numeric(g$heights[sort(unique(pl$t))])
    # (panels in row-major order: the first row's three, then the second's)
    w <- u$w[1:3]
    h <- u$h[c(1, 4)]
    expect_equal(w / sum(w), gw / sum(gw), tolerance = 1e-6, info = sp)
    expect_equal(h / sum(h), gh / sum(gh), tolerance = 1e-6, info = sp)
  }
})

test_that("a bottom nested size legend wraps into rows like a plain size legend", {
  # Below the panels nested bubbles draw as a row of plain size keys, so they
  # wrap into rows wherever the plain legend does, rather than being left out.
  for (w in c(5, 6, 7)) {
    base <- vplot(mtcars, width = w, height = 4) |>
      mark_point(x = wt, y = mpg, size = hp) |>
      scale_size(range = c(2, 12)) |>
      theme(legend.position = "bottom")
    plain <- layout_scene(base)
    nested <- layout_scene(base |> guides(size = guide_legend(nested = TRUE)))
    expect_true("hp" %in% drawn_text(plain)$label)
    expect_identical(scene_warnings(nested), scene_warnings(plain))
    keys <- c("hp", "100", "150", "200", "250", "300")
    at <- function(s) {
      tx <- drawn_text(s)
      tx[tx$label %in% keys, c("label", "x0", "y0")]
    }
    expect_equal(at(nested), at(plain), ignore_attr = TRUE)
  }
})

test_that("tick labels measured together match each label's drawn grob", {
  labs <- c(
    as.character(0:40),
    format(as.Date("2000-01-01") + 0:20, "%b %d %Y"),
    "",
    "a much longer label with spaces",
    "1,234.5"
  )
  els <- list(
    .element_text(size = 11),
    .element_text(size = 13, face = "bold"),
    .element_text(size = 7, family = "serif", face = "italic"),
    .element_text(size = 9, family = "mono", cex = 1.3)
  )
  for (el in els) {
    for (rot in c(0, 45, 90)) {
      for (axis in c("x", "y")) {
        one_by_one <- vapply(
          labs,
          function(l) {
            g <- .axis_text_grob(l, el, c("centre", "centre"), rot = rot)
            vellum::vl_convert(
              if (axis == "x") {
                vellum::vl_grob_width(g)
              } else {
                vellum::vl_grob_height(g)
              },
              "mm"
            )
          },
          numeric(1),
          USE.NAMES = FALSE
        )
        expect_identical(
          .axis_label_extents(labs, el, rot, axis),
          one_by_one,
          info = paste(el@family, rot, axis)
        )
      }
    }
  }
  # labels the batch does not cover are measured one by one
  el <- els[[1]]
  expect_null(.axis_label_extents(c("a", "two\nlines"), el, 0, "x"))
  expect_null(.axis_label_extents(c("a", NA), el, 0, "x"))
  expect_null(.axis_label_extents(1:3, el, 0, "x"))
})

test_that("a wrapped vl_md() title keeps a formula with spaces as one run", {
  rt <- .resolve_theme(.theme_default())
  el <- rt[["plot.title"]]
  r <- .prewrap_label(vellum::vl_md("with $\\mu = 0$ and more words"), el, 25)
  runs <- attr(r, "runs")
  math <- Filter(function(x) !is.null(x$math), runs)
  expect_length(math, 1L)
  expect_identical(math[[1]]$math, "\\mu = 0")
  expect_identical(math[[1]]$text, "$\\mu = 0$")
  # a formula wider than the line keeps its line rather than breaking
  r <- .prewrap_label(vellum::vl_md("$a + b + c + d + e + f$"), el, 5)
  math <- Filter(function(x) !is.null(x$math), attr(r, "runs"))
  expect_length(math, 1L)
})

test_that("a plot title with inline math draws the formula once", {
  p <- vplot(data.frame(x = 1:3, y = 1:3)) |>
    mark_point(x = x, y = y) |>
    labs(title = vl_md("with $\\mu = 0$"))
  svg <- plot_svg(p)
  # "with" is four text glyphs; mu, the equals sign and the zero are three math
  # glyphs, all drawn as outlines in the title's group
  title <- regmatches(
    svg,
    regexpr("<g fill=\"#1a1a1a\".*?</g>", svg, perl = TRUE)
  )
  expect_length(title, 1L)
  expect_identical(lengths(regmatches(title, gregexpr("<path", title))), 7L)
})

test_that("an aspect-locked panel is sized in its aspect, as it is drawn", {
  wide <- data.frame(x = c(0, 10), y = c(0, 5))
  plots <- list(
    fixed = vplot(wide) |> mark_point(x = x, y = y) |> coord_fixed(),
    half = vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      coord_radial(start = -pi / 2, end = pi / 2),
    ratio = cars_pts() |> theme(aspect.ratio = 0.5)
  )
  for (p in plots) {
    for (page in list(c(6, 4), c(4, 6))) {
      p@width <- page[1]
      p@height <- page[2]
      pm <- solved_plan(p)$ctx$layout$panel_mm
      pan <- scene_panel(layout_scene(p), "panel-1-1")
      expect_equal(
        unname(pm[c("w", "h")]),
        px_mm(c(pan$px1 - pan$px0, pan$py1 - pan$py0)),
        tolerance = 1e-3
      )
    }
  }
  # coord_fixed() on x 0-10, y 0-5: twice as wide as tall
  p <- plots$fixed
  p@width <- 6
  p@height <- 4
  pm <- solved_plan(p)$ctx$layout$panel_mm
  expect_equal(pm[["w"]] / pm[["h"]], 2, tolerance = 1e-6)
})
