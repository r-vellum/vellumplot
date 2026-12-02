# Axis gutters and strips measure every candidate label in the element font
# (VP-136); rotated title bands and the tag reserve their rotated extent
# (VP-137).

mm <- function(u) vellum::vl_convert(u, "mm")

lay_of <- function(p) {
  pl <- vellumplot:::.build_panels(p)
  rt <- vellumplot:::.resolve_theme(vellumplot:::.theme_of(p))
  list(
    lay = vellumplot:::.build_layout(
      pl,
      vellumplot:::.legend_guides(pl$scales),
      p@labels,
      rt
    ),
    rt = rt
  )
}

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

test_that("the y tick gutter fits the widest label (VP-136)", {
  d <- data.frame(x = 1:2, y = c("1111111", "WWWW"))
  p <- vplot(d) |> mark_point(x = x, y = y)
  r <- lay_of(p)
  el <- r$rt[["axis.text.y"]]
  w <- vellumplot:::.el_strwidth(c("1111111", "WWWW"), el)
  skip_if_not(w[2] > w[1], "WWWW is not wider than 1111111 in this font")
  drawn <- mm(vellum::grobwidth(
    vellumplot:::.axis_text_grob("WWWW", el, c("right", "centre"))
  ))
  expect_gte(mm(r$lay$widths[r$lay$ylabels_col]), drawn)
})

test_that("rich strips pick the tallest label in the strip font (VP-136)", {
  el <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())[[
    "strip.text"
  ]]
  tall <- vellum::md("a\n\nb\n\nc")
  probe <- vellumplot:::.strip_probe(list(vellum::md("**a**"), tall), el)
  expect_identical(probe, tall)
  # plain labels still probe by line count
  expect_identical(
    vellumplot:::.strip_probe(list(vellum::md("a"), "x\ny\nz"), el),
    "Ag\nAg\nAg"
  )
})

test_that("a rotated plot tag reserves its rotated height (VP-137)", {
  tag <- "A tag that is long"
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    labs(tag = tag)
  flat <- lay_of(p)
  up <- lay_of(theme(p, plot.tag = element_text(angle = 90)))
  el <- up$rt[["plot.tag"]]
  w <- vellumplot:::.el_strwidth(tag, el)
  h_flat <- mm(flat$lay$heights[flat$lay$tag_row])
  h_up <- mm(up$lay$heights[up$lay$tag_row])
  expect_gt(h_up, h_flat)
  expect_gte(h_up, w)
})

test_that("rotated composition title bands reserve their rotated height (VP-137)", {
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
  r <- lay_of(p)
  el <- r$rt[["axis.text.y"]]
  tall <- mm(vellum::grobwidth(
    vellumplot:::.el_txt("Alpha\nBeta\nGamma", el, 90)
  ))
  expect_gte(mm(r$lay$widths[r$lay$ylabels_col]), tall)
})

test_that("dodged multi-line x labels keep their stagger", {
  d <- data.frame(
    x = c("Alpha\nBeta\nGamma", "WWWWWWW", "Delta\nEps\nZeta", "WWWWWW2"),
    y = 1:4
  )
  p <- vplot(d, width = 5, height = 3) |>
    mark_point(x = x, y = y) |>
    scale_x_discrete(guide = guide_axis(n.dodge = 2))
  ss <- vellum::as_scene_spec(vellum::as_vellum_scene(p))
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
  h3 <- mm(vellum::grobheight(
    vellumplot:::.axis_text_grob("Alpha\nBeta\nGamma", el, c("centre", "top"))
  ))
  lay <- lay_of(p)
  row_h <- mm(lay$lay$heights[lay$lay$xlabels_row[1]])
  expect_gte(row_h, 2 * h3)
  expect_false(identical(ys[["Alpha\nBeta\nGamma"]], ys[["WWWWWWW"]]))
})

test_that("composition auto-tags get a track above each row (VP-142)", {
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

test_that("a composition tag no longer overlaps its panel (VP-142)", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  comp <- hconcat(a, a) |>
    compose_annotation(tag_levels = "A") |>
    theme(plot.tag = element_text(size = 20))
  sm <- vellum::scene_model(vellum::as_vellum_scene(comp))
  pan <- sm$panels[grepl("panel-", sm$panels$name), , drop = FALSE]
  plain <- vellum::scene_model(vellum::as_vellum_scene(hconcat(a, a)))$panels
  plain <- plain[grepl("panel-", plain$name), , drop = FALSE]
  # the panels moved down by the tag band
  expect_true(all(pan$py0 > plain$py0 + 5))
})

test_that("a non-aligned composition draws its tags too (VP-145)", {
  faceted <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> facet_wrap(~cyl)
  bar <- vplot(mtcars) |> mark_bar(x = factor(gear))
  comp <- concat(faceted, bar, plot_spacer(), bar, ncol = 2) |>
    compose_annotation(tag_levels = "a", tag_suffix = ")")
  expect_false(vellumplot:::.comp_alignable(comp))
  sc <- vellum::as_vellum_scene(comp)
  svg <- vellum::scene_svg(sc)
  # one tag per drawn cell, the spacer skipped
  for (tg in c("a)", "b)", "c)")) {
    expect_match(svg, paste0(">", tg, "<"), fixed = TRUE)
  }
  expect_no_match(svg, ">d)<", fixed = TRUE)
  # each row of cells gets its own band: the panels sit below the tags
  sm <- vellum::scene_model(sc)
  pan <- sm$panels[grepl("panel-", sm$panels$name), , drop = FALSE]
  plain <- vellum::scene_model(vellum::as_vellum_scene(
    concat(faceted, bar, plot_spacer(), bar, ncol = 2)
  ))$panels
  plain <- plain[grepl("panel-", plain$name), , drop = FALSE]
  expect_identical(nrow(pan), nrow(plain))
  expect_true(all(pan$py0 > plain$py0))
  # a blank tag element takes no band and draws nothing
  blank <- comp |> theme(plot.tag = element_blank())
  expect_no_match(
    vellum::scene_svg(vellum::as_vellum_scene(blank)),
    ">a)<",
    fixed = TRUE
  )
})
