# The resolve lattice and faceting.

test_that("facet_wrap()/facet_grid() reject facets that name no variable", {
  p <- cars_pts()
  expect_error(facet_wrap(p, 1), "formula, `vars\\(\\)` or a character")
  expect_error(facet_wrap(p, NA_character_), "character vector")
  expect_error(facet_grid(p, list(1)), "`rows` must be")
  expect_error(facet_grid(p, facets = list(1)), "`facets` must be")
  expect_error(facet_grid(p, cols = 2), "`cols` must be")
  expect_error(facet_grid(p, "gear", facets = am ~ cyl), "not both")
  expect_error(facet_grid(p, am ~ cyl, cols = "gear"), "not both")
})

nonsyntactic_df <- function() {
  data.frame(
    x = 1:6,
    y = 1:6,
    `my var` = rep(c("a", "b"), 3),
    `a-b` = rep(c("p", "q", "r"), 2),
    a = 10,
    b = 1,
    check.names = FALSE
  )
}

facet_labels <- function(p) {
  fa <- vellumplot:::.facet_assign(p)
  if (identical(p@facet@type, "wrap")) {
    fa$wrap_labels
  } else {
    list(rows = fa$row_labels, cols = fa$col_labels)
  }
}

test_that("facet_wrap() takes non-syntactic column names in every form", {
  skip_if_not_installed("ggplot2")
  p <- vplot(nonsyntactic_df()) |> mark_point(x = x, y = y)
  for (f in list(
    ~`a-b`,
    "~ `a-b`",
    "a-b",
    vars(`a-b`),
    ggplot2::vars(`a-b`)
  )) {
    expect_identical(facet_labels(facet_wrap(p, f)), c("p", "q", "r"))
  }
  expect_identical(facet_labels(facet_wrap(p, "my var")), c("a", "b"))
  expect_length(facet_labels(facet_wrap(p, c("my var", "a-b"))), 6L)
})

test_that("a character facet names a column; a formula or vars() is code", {
  p <- vplot(nonsyntactic_df()) |> mark_point(x = x, y = y)
  # `a - b` is 9 in every row, so the expression gives one panel
  expect_identical(facet_labels(facet_wrap(p, ~ a - b)), "9")
  expect_identical(facet_labels(facet_wrap(p, vars(a - b))), "9")
  expect_identical(facet_labels(facet_wrap(p, "a-b")), c("p", "q", "r"))
})

test_that("facet_grid() takes rows and cols as vars() or column names", {
  p <- vplot(nonsyntactic_df()) |> mark_point(x = x, y = y)
  want <- list(rows = c("a", "b"), cols = c("p", "q", "r"))
  expect_identical(facet_labels(facet_grid(p, `my var` ~ `a-b`)), want)
  expect_identical(facet_labels(facet_grid(p, "`my var` ~ `a-b`")), want)
  expect_identical(
    facet_labels(facet_grid(p, rows = vars(`my var`), cols = vars(`a-b`))),
    want
  )
  expect_identical(
    facet_labels(facet_grid(p, rows = "my var", cols = "a-b")),
    want
  )
  # positionally, as in ggplot2: rows, then cols
  expect_identical(
    facet_labels(facet_grid(p, vars(`my var`), vars(`a-b`))),
    want
  )
  expect_identical(facet_labels(facet_grid(p, facets = `my var` ~ `a-b`)), want)
  # vars() alone gives the rows; a one-sided formula the columns
  expect_identical(facet_labels(facet_grid(p, vars(`my var`)))$rows, want$rows)
  expect_identical(facet_labels(facet_grid(p, ~`a-b`))$cols, want$cols)
  expect_length(facet_grid(p, ~`a-b`)@facet@rows, 0L)
})

test_that("a name given in vars() labels the strips", {
  p <- vplot(nonsyntactic_df()) |>
    mark_point(x = x, y = y) |>
    facet_wrap(vars(Group = `my var`), labeller = label_both)
  svg <- svg_text(p)
  expect_match(svg, "Group: a", fixed = TRUE)
  expect_match(svg, "Group: b", fixed = TRUE)
})

test_that("vars() matches ggplot2's", {
  skip_if_not_installed("ggplot2")
  expect_identical(vars(cyl, `my var`), ggplot2::vars(cyl, `my var`))
})

test_that("a facet on a non-syntactic column round-trips through JSON", {
  p <- vplot(nonsyntactic_df()) |>
    mark_point(x = x, y = y) |>
    facet_grid(`my var` ~ `a-b`)
  back <- spec_from_json(spec_to_json(p))
  expect_identical(
    facet_labels(back),
    list(rows = c("a", "b"), cols = c("p", "q", "r"))
  )
})

test_that("the names given in vars() round-trip through JSON", {
  p <- vplot(nonsyntactic_df()) |>
    mark_point(x = x, y = y) |>
    facet_wrap(vars(Group = `my var`), labeller = label_both)
  back <- spec_from_json(spec_to_json(p))
  expect_identical(names(back@facet@cols), "Group")
  expect_match(svg_text(back), "Group: a", fixed = TRUE)
  # unnamed variables write no names
  plain <- vplot(nonsyntactic_df()) |>
    mark_point(x = x, y = y) |>
    facet_grid(vars(`my var`), vars(Kind = `a-b`))
  ir <- as_spec(plain)$facet
  expect_null(ir$row_names)
  expect_identical(unlist(ir$col_names), "Kind")
  expect_identical(
    names(spec_from_json(spec_to_json(plain))@facet@cols),
    "Kind"
  )
})

test_that(".layer_panel_idx matches a layer's own data and falls back when the facet var is absent", {
  d <- data.frame(x = 1:4, y = 1:4, g = factor(c("a", "b", "a", "b")))
  p <- vplot(d) |> mark_point(x = x, y = y) |> facet_wrap(~g)
  fa <- vellumplot:::.facet_assign(p)
  panel_a <- Filter(function(pn) identical(pn$lvl$wrap, "a"), fa$panels)[[1]]
  # a layer whose own data carries the facet var -> only its matching rows
  ld <- data.frame(x = 10:12, y = 1:3, g = factor(c("a", "b", "a")))
  expect_identical(
    vellumplot:::.layer_panel_idx(p@facet, ld, panel_a),
    c(1L, 3L)
  )
  # data lacking the facet var -> every row (the layer draws on every panel)
  nod <- data.frame(x = 1:3, y = 1:3)
  expect_identical(
    vellumplot:::.layer_panel_idx(p@facet, nod, panel_a),
    1:3
  )
})

test_that("numeric facets order numerically, not lexicographically", {
  d <- data.frame(x = 1:6, y = 1:6, f = c(2, 10, 1, 2, 10, 1))
  p <- vplot(d) |> mark_point(x = x, y = y) |> facet_wrap(~f)
  fa <- vellumplot:::.facet_assign(p)
  expect_identical(fa$wrap_labels, c("1", "2", "10")) # not "1","10","2"
})

test_that("multi-variable grid facets order by each variable's type", {
  d <- data.frame(
    x = 1:4,
    y = 1:4,
    r = c(2, 10, 2, 10),
    cc = factor(c("b", "a", "b", "a"), levels = c("b", "a"))
  )
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    facet_grid(r ~ cc)
  fa <- vellumplot:::.facet_assign(p)
  expect_identical(fa$row_labels, c("2", "10")) # numeric rows numerically
  expect_identical(fa$col_labels, c("b", "a")) # cols follow factor level order
})

test_that("facet_wrap() records a wrap FacetSpec", {
  p <- cars_pts() |> facet_wrap(~cyl)
  expect_true(S7::S7_inherits(p@facet, vellumplot:::FacetSpec))
  expect_identical(p@facet@type, "wrap")
})

test_that("scales='free' sets the resolve lattice to independent", {
  p <- cars_pts() |> facet_wrap(~cyl, scales = "free")
  expect_identical(vellumplot:::.resolve_for(p, "x"), "independent")
  expect_identical(vellumplot:::.resolve_for(p, "y"), "independent")
  p2 <- cars_pts() |> facet_wrap(~cyl, scales = "free_x")
  expect_identical(vellumplot:::.resolve_for(p2, "x"), "independent")
  expect_identical(vellumplot:::.resolve_for(p2, "y"), "shared")
})

test_that("resolve_scale() sets resolutions and defaults to shared", {
  p <- cars_pts()
  expect_identical(vellumplot:::.resolve_for(p, "y"), "shared")
  p <- resolve_scale(p, y = "independent")
  expect_identical(vellumplot:::.resolve_for(p, "y"), "independent")
  expect_error(resolve_scale(p, y = "nonsense"))
})

test_that("resolve_scale() rejects unknown aesthetics", {
  p <- cars_pts()
  expect_error(resolve_scale(p, label = "independent"), "aesthetic")
  expect_error(resolve_scale(p, Y = "shared"), "aesthetic")
})

test_that("facet_wrap() builds one panel per level on a wrapped grid", {
  p <- cars_pts() |> facet_wrap(~cyl, ncol = 2)
  built <- build_panels(p)
  expect_length(built$panels, 3) # cyl in {4,6,8}
  expect_equal(built$fa$C, 2)
  expect_equal(built$fa$R, 2)
  # every row went into exactly one panel
  expect_equal(
    sum(vapply(built$panels, function(q) length(q$idx), integer(1))),
    nrow(mtcars)
  )
})

test_that("facet_grid() builds an R x C panel grid", {
  p <- cars_pts() |> facet_grid(am ~ cyl)
  built <- build_panels(p)
  expect_equal(built$fa$R, 2) # am in {0,1}
  expect_equal(built$fa$C, 3) # cyl in {4,6,8}
  expect_length(built$panels, 6)
})

test_that("shared scales give every panel the same domain; free gives different", {
  shared <- build_panels(cars_pts() |> facet_wrap(~cyl))
  dom <- lapply(shared$panels, function(p) p$x_sc$domain)
  expect_true(all(vapply(
    dom,
    function(d) isTRUE(all.equal(d, dom[[1]])),
    logical(1)
  )))

  free <- build_panels(cars_pts() |> facet_wrap(~cyl, scales = "free_x"))
  fdom <- lapply(free$panels, function(p) p$x_sc$domain)
  expect_false(isTRUE(all.equal(fdom[[1]], fdom[[2]])))
})

test_that("faceted plots render to a PNG", {
  expect_renders(
    vplot(mtcars) |> mark_point(x = wt, y = mpg) |> facet_wrap(~cyl)
  )

  expect_renders(
    vplot(mtcars) |> mark_point(x = wt, y = mpg) |> facet_grid(am ~ cyl)
  )
})

test_that("a single-panel plot is a 1x1 grid", {
  built <- build_panels(cars_pts())
  expect_equal(built$fa$R, 1)
  expect_equal(built$fa$C, 1)
  expect_length(built$panels, 1)
})

test_that("a discrete colour scale keeps every level when the faceting variable is also the colour (#145)", {
  # facet_wrap(~cyl) evaluates factor(cyl) per panel, so each panel's resolved
  # layer carries a factor with only its own level; pooling must still recover
  # every level -- not collapse to the first panel's, greying out the rest.
  built <- build_panels(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, color = factor(cyl)) |>
      facet_wrap(~cyl)
  )
  cs <- built$scales$color
  expect_equal(cs$levels, c("4", "6", "8"))
  expect_length(cs$colors, 3L)
  expect_false(anyNA(cs$colors))

  # identical to the unfaceted training (same levels, same colours)
  unfaceted <- build_panels(
    vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  )$scales$color
  expect_equal(cs$levels, unfaceted$levels)
  expect_equal(cs$colors, unfaceted$colors)
})

# A layer's own data is split on whichever facet variables it carries,
# and facet levels are the union over the plot data and every layer's data.

test_that("a layer with only some facet variables draws in its own row", {
  ann <- data.frame(am = c(0, 1), wt = 4, mpg = 30, lab = c("auto", "manual"))
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_text(data = ann, x = wt, y = mpg, label = lab) |>
    facet_grid(am ~ cyl)
  b <- .build_panels(p)
  # one label per panel: am = 0 in row 1, am = 1 in row 2, across all columns
  labs <- vapply(
    b$panels,
    function(pn) paste(pn$resolved[[2]]$values$label, collapse = "|"),
    character(1)
  )
  rows <- vapply(b$panels, function(pn) pn$r, integer(1))
  expect_identical(labs[rows == 1L], rep("auto", 3))
  expect_identical(labs[rows == 2L], rep("manual", 3))
})

test_that("a layer with only some wrap variables repeats across the rest", {
  ann <- data.frame(am = 1, wt = 4, mpg = 30)
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_point(data = ann, x = wt, y = mpg) |>
    facet_wrap(~ cyl + am)
  b <- .build_panels(p)
  n <- vapply(b$panels, function(pn) pn$resolved[[2]]$n, integer(1))
  expect_identical(b$fa$wrap_labels[n == 1L], c("4, 1", "6, 1", "8, 1"))
  expect_true(all(n[!grepl(", 1$", b$fa$wrap_labels)] == 0L))
})

test_that("a facet level only a layer's data has gets its own panel", {
  extra <- data.frame(cyl = c(5, 10), wt = 3, mpg = 20)
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_point(data = extra, x = wt, y = mpg) |>
    facet_wrap(~cyl)
  b <- .build_panels(p)
  # pooled levels sort numerically, as one table's would
  expect_identical(b$fa$wrap_labels, c("4", "5", "6", "8", "10"))
  n1 <- vapply(b$panels, function(pn) pn$resolved[[1]]$n, integer(1))
  n2 <- vapply(b$panels, function(pn) pn$resolved[[2]]$n, integer(1))
  expect_identical(n1, c(11L, 0L, 7L, 14L, 0L))
  expect_identical(n2, c(0L, 1L, 0L, 0L, 1L))
  expect_no_error(vellum::as_vellum_scene(p))
  # a grid unions each dimension on its own
  g <- .facet_assign(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      mark_point(
        data = data.frame(am = 2, wt = 3, mpg = 20),
        x = wt,
        y = mpg
      ) |>
      facet_grid(am ~ cyl)
  )
  expect_identical(g$row_labels, c("0", "1", "2"))
  expect_identical(g$col_labels, c("4", "6", "8"))
})

test_that("factor facet levels union across tables in level order", {
  d <- data.frame(
    x = 1:2,
    y = 1:2,
    g = factor(c("b", "a"), levels = c("b", "a"))
  )
  ld <- data.frame(x = 1, y = 1, g = factor("c", levels = c("c", "b")))
  fa <- .facet_assign(
    vplot(d) |>
      mark_point(x = x, y = y) |>
      mark_point(data = ld, x = x, y = y) |>
      facet_wrap(~g)
  )
  expect_identical(fa$wrap_labels, c("b", "a", "c"))
})

# Free discrete scales keep only the categories a panel (wrap), column
# or row (grid) uses, in the scale's level order, as ggplot2 4.0.3 does.
test_that("free discrete facet scales drop the categories a panel lacks", {
  skip_if_not_installed("ggplot2")
  set.seed(2)
  d <- data.frame(
    g = factor(
      sample(c("a", "b", "c", "d", "e"), 40, TRUE),
      levels = c("e", "d", "c", "b", "a", "z")
    ),
    v = stats::runif(40),
    f = sample(c("F1", "F2", "F3"), 40, TRUE),
    r = sample(c("R1", "R2"), 40, TRUE)
  )
  d <- d[
    !(d$f == "F1" & d$g %in% c("a", "b")) &
      !(d$f == "F2" & d$g == "e") &
      !(d$r == "R2" & d$g == "c"),
  ]
  vl <- function(p) {
    b <- suppressWarnings(.build_panels(p))
    lapply(b$panels, function(pp) {
      list(x = as.character(pp$x_sc$levels), y = as.character(pp$y_sc$levels))
    })
  }
  gl <- function(g) {
    b <- ggplot2::ggplot_build(g)
    lapply(b$layout$panel_params, function(pp) {
      lim <- function(s) as.character(if (s$is_discrete()) s$get_limits())
      list(x = lim(pp$x), y = lim(pp$y))
    })
  }
  aes <- ggplot2::aes
  for (sc in c("free", "free_x", "free_y", "fixed")) {
    expect_identical(
      vl(vplot(d) |> mark_point(x = g, y = v) |> facet_wrap(~f, scales = sc)),
      gl(
        ggplot2::ggplot(d, aes(g, v)) +
          ggplot2::geom_point() +
          ggplot2::facet_wrap(~f, scales = sc)
      ),
      info = paste("wrap", sc)
    )
    expect_identical(
      vl(
        vplot(d) |> mark_point(y = g, x = v) |> facet_grid(r ~ f, scales = sc)
      ),
      gl(
        ggplot2::ggplot(d, aes(v, g)) +
          ggplot2::geom_point() +
          ggplot2::facet_grid(r ~ f, scales = sc)
      ),
      info = paste("grid", sc)
    )
    expect_identical(
      vl(vplot(d) |> mark_bar(x = g) |> facet_grid(r ~ f, scales = sc)),
      gl(
        ggplot2::ggplot(d, aes(g)) +
          ggplot2::geom_bar() +
          ggplot2::facet_grid(r ~ f, scales = sc)
      ),
      info = paste("grid bar", sc)
    )
  }
})

# Independent non-position scales across facet panels:
# `resolve_scale(color = "independent")` trains the colour scale per panel and
# gives each panel its own legend, drawn beside the panel unless its
# guide asks for another position.

df <- data.frame(
  x = 1:9,
  y = c(3, 1, 2, 5, 4, 6, 9, 7, 8),
  g = rep(c("a", "b", "c"), each = 3),
  k = c("p", "q", "r", "q", "s", "t", "u", "u", "v"),
  v = c(1, 2, 3, 10, 20, 30, 100, 200, 300)
)
base <- vplot(df) |>
  mark_point(x = x, y = y, color = k) |>
  facet_wrap(~g)
test_that("resolve_scale() accepts non-position aesthetics and aliases", {
  p <- resolve_scale(base, colour = "independent", size = "independent")
  expect_identical(vellumplot:::.resolve_for(p, "color"), "independent")
  expect_identical(vellumplot:::.resolve_for(p, "size"), "independent")
  expect_identical(
    vellumplot:::.resolve_for(
      resolve_scale(base, fill = "independent"),
      "fill"
    ),
    "independent"
  )
  expect_identical(vellumplot:::.resolve_for(base, "color"), "shared")
  expect_error(resolve_scale(base, color = "free"))
})

test_that("the default (shared) colour scale is unchanged", {
  built <- build_panels(base)
  expect_identical(built$independent, character(0))
  expect_null(built$panels[[1]]$aes_sc)
  expect_identical(
    vellumplot:::.facet_legend_guides(built),
    vellumplot:::.legend_guides(built$scales)
  )
  # an explicit "shared" draws the same SVG as the default
  expect_identical(
    scene_svg_of(resolve_scale(base, color = "shared")),
    scene_svg_of(base)
  )
})

test_that("an independent colour scale trains per panel", {
  p <- resolve_scale(base, color = "independent")
  built <- build_panels(p)
  expect_identical(built$independent, "color")
  lv <- lapply(built$panels, function(q) q$aes_sc$color$levels)
  expect_identical(lv, list(c("p", "q", "r"), c("q", "s", "t"), c("u", "v")))
  # the shared scale is still trained on the pooled data
  expect_length(built$scales$color$levels, 7)
  # each panel's first level takes the palette's first colour
  first <- vapply(
    built$panels,
    function(q) q$aes_sc$color$colors[[1]],
    character(1)
  )
  expect_length(unique(first), 1)
  expect_identical(
    built$panels[[3]]$aes_sc$color$map("u"),
    built$panels[[1]]$aes_sc$color$map("p")
  )
})

test_that("each panel gets its own legend, beside its panel", {
  p <- resolve_scale(base, color = "independent")
  guides <- vellumplot:::.facet_legend_guides(build_panels(p))
  titles <- vapply(guides, function(g) g$sc$name, character(1))
  expect_identical(titles, c("k", "k", "k"))
  expect_identical(vapply(guides, function(g) g$panel, 1L), 1:3)
  svg <- scene_svg_of(p)
  expect_no_match(svg, "k (a)", fixed = TRUE)
})

test_that("a collected per-panel legend is titled with its strip", {
  p <- resolve_scale(base, color = "independent") |>
    guides(color = guide_legend(position = "right"))
  guides <- vellumplot:::.facet_legend_guides(build_panels(p))
  titles <- vapply(guides, function(g) g$sc$name, character(1))
  expect_identical(titles, c("k (a)", "k (b)", "k (c)"))
  expect_true(all(vapply(guides, function(g) is.null(g$panel), TRUE)))
  svg <- scene_svg_of(p)
  expect_match(svg, "k (a)", fixed = TRUE)
  expect_match(svg, "k (c)", fixed = TRUE)
})

test_that("shared and independent legends coexist; labellers title them", {
  p <- vplot(df) |>
    mark_point(x = x, y = y, color = v, size = v) |>
    facet_wrap(~g, labeller = label_both) |>
    resolve_scale(color = "independent") |>
    guides(color = guide_colourbar(position = "right"))
  guides <- vellumplot:::.facet_legend_guides(build_panels(p))
  titles <- vapply(guides, function(g) g$sc$name, character(1))
  expect_identical(titles, c("v", "v (g: a)", "v (g: b)", "v (g: c)"))
  # colour + size independent and of one variable merge within each panel
  p2 <- vplot(df) |>
    mark_point(x = x, y = y, color = k, shape = k) |>
    facet_wrap(~g) |>
    resolve_scale(color = "independent", shape = "independent")
  g2 <- vellumplot:::.facet_legend_guides(build_panels(p2))
  expect_length(g2, 3)
})

test_that("grid panels are titled by their column and row strips", {
  d2 <- rbind(df, transform(df, y = y + 1, k = paste0(k, "2")))
  d2$h <- rep(c("top", "bottom"), each = nrow(df))
  p <- vplot(d2) |>
    mark_point(x = x, y = y, color = k) |>
    facet_grid(h ~ g) |>
    resolve_scale(color = "independent") |>
    guides(color = guide_legend(position = "bottom"))
  guides <- vellumplot:::.facet_legend_guides(build_panels(p))
  titles <- vapply(guides, function(g) g$sc$name, character(1))
  expect_length(titles, 6)
  expect_true("k (a, top)" %in% titles)
  expect_no_error(scene_svg_of(p))
})

test_that("guides(color = 'none') hides the per-panel legends too", {
  p <- resolve_scale(base, color = "independent") |> guides(color = "none")
  guides <- vellumplot:::.facet_legend_guides(build_panels(p))
  expect_length(guides, 0)
})

test_that("a single panel or an unfaceted plot ignores the resolution", {
  p <- vplot(df) |>
    mark_point(x = x, y = y, color = k) |>
    resolve_scale(color = "independent")
  expect_identical(build_panels(p)$independent, character(0))
  expect_identical(
    scene_svg_of(p),
    scene_svg_of(vplot(df) |> mark_point(x = x, y = y, color = k))
  )
})

test_that("mark keys are unchanged by an independent colour scale", {
  keyed <- vplot(df) |>
    mark_point(x = x, y = y, color = k, data_id = paste0("r", x)) |>
    facet_wrap(~g)
  marks_of <- function(p) {
    el <- scene_model_of(p)$elements
    k <- el$key[!is.na(el$key)]
    sort(k[!grepl("^legend:", k)])
  }
  expect_identical(
    marks_of(resolve_scale(keyed, color = "independent")),
    marks_of(keyed)
  )
})

test_that("an independent resolution round-trips through the spec", {
  skip_if_not_installed("jsonlite")
  p <- resolve_scale(base, color = "independent")
  p2 <- spec_from_json(spec_to_json(p))
  expect_identical(vellumplot:::.resolve_for(p2, "color"), "independent")
  norm <- function(s) gsub("vl[0-9]+", "vl", s)
  expect_identical(norm(scene_svg_of(p2)), norm(scene_svg_of(p)))
})

test_that("resolve_scale requires named arguments", {
  p <- cars_pts() |> facet_wrap(~cyl)
  expect_error(resolve_scale(p, "independent"), "must be named")
})

test_that("facet_grid() records its space", {
  p <- cars_pts()
  expect_identical((p |> facet_grid(am ~ cyl))@facet@space, "fixed")
  expect_identical(
    (p |> facet_grid(am ~ cyl, scales = "free", space = "free"))@facet@space,
    "free"
  )
  expect_error(p |> facet_grid(am ~ cyl, space = "loose"), "must be one of")
})

test_that("facet and resolve_scale() choices name the argument and suggest a close value", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_error(
    facet_wrap(p, ~cyl, scales = "Free"),
    "`scales` must be one of.*Did you mean \"free\"",
    class = "rlang_error"
  )
  expect_error(
    resolve_scale(p, color = "indep"),
    "`color` must be one of",
    class = "rlang_error"
  )
})
