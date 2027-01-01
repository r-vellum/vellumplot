# On the filled marks a `color` given alongside a `fill` outlines the
# shapes (ggplot2's semantics), while a lone `color` still fills them.

# The fill / stroke hex colours used inside the first layer's mark group(s).
fo_layer_paint <- function(p) {
  s <- quiet_ridges(svg_text(p))
  # the layer groups (`data-vellum-id="layer-1-..."`) up to the panel close
  parts <- strsplit(s, 'data-vellum-id="layer-', fixed = TRUE)[[1]][-1]
  body <- paste(sub("</g></g>.*", "", parts), collapse = " ")
  grab <- function(attr) {
    m <- regmatches(
      body,
      gregexpr(paste0(attr, '="#[0-9A-Fa-f]{6}"'), body)
    )[[1]]
    unique(tolower(gsub(paste0(attr, '="|"'), "", m)))
  }
  list(fill = grab("fill"), stroke = grab("stroke"))
}

set.seed(46)
fo_d <- data.frame(
  x = rnorm(120),
  y = rnorm(120),
  g = rep(c("a", "b"), 60)
)
fo_cnt <- data.frame(k = c("a", "b", "c"), n = c(3, 5, 2))
fo_ts <- data.frame(x = 1:8, y = c(3, 4, 2, 5, 6, 4, 5, 7))
fo_ts$lo <- fo_ts$y - 1
fo_ts$hi <- fo_ts$y + 1
fo_tl <- expand.grid(x = 1:3, y = 1:3)
fo_cb <- data.frame(x = c("a", "b"), y = c(2, 3), lo = c(1, 2), hi = c(3, 4))

fo_cases <- list(
  bar = function(...) vplot(fo_cnt) |> mark_bar(x = k, y = n, ...),
  histogram = function(...) vplot(fo_d) |> mark_histogram(x = x, ...),
  area = function(...) vplot(fo_ts) |> mark_area(x = x, y = y, ...),
  ribbon = function(...) {
    vplot(fo_ts) |> mark_ribbon(x = x, ymin = lo, ymax = hi, ...)
  },
  density = function(...) vplot(fo_d) |> mark_density(x = x, ...),
  tile = function(...) vplot(fo_tl) |> mark_tile(x = x, y = y, ...),
  hex = function(...) vplot(fo_d) |> mark_hex(x = x, y = y, bins = 5, ...),
  bin2d = function(...) vplot(fo_d) |> mark_bin2d(x = x, y = y, bins = 5, ...),
  contour_filled = function(...) {
    vplot(fo_d) |> mark_contour_filled(x = x, y = y, bins = 4, n = 25, ...)
  },
  density_2d_filled = function(...) {
    vplot(fo_d) |> mark_density_2d_filled(x = x, y = y, bins = 4, n = 25, ...)
  },
  crossbar = function(...) {
    vplot(fo_cb) |> mark_crossbar(x = x, y = y, ymin = lo, ymax = hi, ...)
  },
  dotplot = function(...) vplot(fo_d[1:30, ]) |> mark_dotplot(x = x, ...),
  pie = function(...) vplot(fo_cnt) |> mark_pie(value = n, ...),
  donut = function(...) vplot(fo_cnt) |> mark_donut(value = n, ...),
  boxplot = function(...) vplot(fo_d) |> mark_boxplot(x = g, y = y, ...),
  violin = function(...) vplot(fo_d) |> mark_violin(x = g, y = y, ...),
  ridgeline = function(...) vplot(fo_d) |> mark_ridgeline(x = x, y = g, ...),
  polygon = function(...) {
    vplot(data.frame(x = c(0, 1, 1), y = c(0, 0, 1))) |>
      mark_polygon(x = x, y = y, ...)
  },
  rect = function(...) {
    vplot(fo_cb) |> mark_rect(xmin = lo, xmax = hi, ymin = 0, ymax = y, ...)
  }
)

test_that("a color given with a fill outlines every filled mark", {
  for (nm in names(fo_cases)) {
    pt <- fo_layer_paint(fo_cases[[nm]](fill = "#00ff00", color = "#ff0000"))
    expect_true("#00ff00" %in% pt$fill, info = paste(nm, "fills with fill"))
    expect_true("#ff0000" %in% pt$stroke, info = paste(nm, "strokes color"))
    expect_false("#00ff00" %in% pt$stroke, info = paste(nm, "fill not stroke"))
  }
})

test_that("fill = NA leaves every filled mark hollow, as ggplot2", {
  for (nm in names(fo_cases)) {
    pt <- fo_layer_paint(fo_cases[[nm]](fill = NA, color = "#ff0000"))
    expect_identical(pt$fill, character(), info = paste(nm, "draws no fill"))
    expect_true("#ff0000" %in% pt$stroke, info = paste(nm, "strokes color"))
  }
})

test_that("fill = NA with no color draws no fill, as ggplot2", {
  # hollow dots keep the default black outline
  dots <- fo_layer_paint(fo_cases$dotplot(fill = NA))
  expect_length(dots$fill, 0L)
  expect_identical(dots$stroke, "#000000")
  # filled bands and raster cells are left empty
  bands <- fo_layer_paint(
    vplot(fo_d) |> mark_density_2d_filled(x = x, y = y, fill = NA)
  )
  expect_length(bands$fill, 0L)
  cells <- fo_layer_paint(vplot(fo_tl) |> mark_raster(x = x, y = y, fill = NA))
  expect_length(cells$fill, 0L)
  # a half-eye's slab is hollow; its interval keeps its ink
  s <- svg_text(vplot(fo_d) |> mark_halfeye(x = g, y = y, fill = NA))
  paths <- regmatches(s, gregexpr("<path[^>]*>", s))[[1]]
  expect_false(any(grepl('fill="#4d4d4d"', paths, ignore.case = TRUE)))
  expect_true(any(grepl('stroke="#4d4d4d"', paths, ignore.case = TRUE)))
})

test_that("fill = NA on points keeps their ink and empties a bordered shape", {
  pts <- function(...) vplot(fo_ts) |> mark_point(x = x, y = y, ...)
  # a solid circle has no fill to drop: it draws in the default black
  expect_identical(fo_layer_paint(pts(fill = NA))$fill, "#000000")
  bordered <- fo_layer_paint(pts(fill = NA, shape = 21))
  expect_length(bordered$fill, 0L)
  expect_identical(bordered$stroke, "#000000")
})

test_that("the histogram of the bug report draws filled, white-edged bars", {
  pt <- fo_layer_paint(
    vplot(fo_d) |> mark_histogram(x = x, fill = "#3182bd", color = "white")
  )
  expect_identical(pt$fill, "#3182bd")
  expect_identical(pt$stroke, "#ffffff")
})

test_that("a lone color outlines the count and level fills, as ggplot2", {
  for (nm in c("hex", "bin2d", "contour_filled", "density_2d_filled")) {
    plain <- fo_layer_paint(fo_cases[[nm]]())
    pt <- fo_layer_paint(fo_cases[[nm]](color = "#ff0000"))
    expect_identical(pt$fill, plain$fill, info = paste(nm, "keeps its fill"))
    expect_gt(length(pt$fill), 1L)
    expect_identical(pt$stroke, "#ff0000", info = paste(nm, "strokes color"))
  }
  # a filled band's outline is ggplot2's 0.5 border
  s <- svg_text(fo_cases$contour_filled(color = "#ff0000"))
  expect_match(s, 'stroke="#ff0000" stroke-width="0.5"', fixed = TRUE)
})

test_that("count-filled cells and level-filled bands draw no outline by default", {
  for (nm in c("hex", "bin2d", "contour_filled", "density_2d_filled")) {
    expect_length(fo_layer_paint(fo_cases[[nm]]())$stroke, 0L)
    # and `fill = NA` alone draws nothing at all, as ggplot2's colour NA
    expect_identical(
      fo_layer_paint(fo_cases[[nm]](fill = NA)),
      list(fill = character(), stroke = character()),
      info = nm
    )
  }
})

test_that("a constant color outlines the fill legend keys of filled bands", {
  s <- svg_text(fo_cases$density_2d_filled(fill = g, color = "#ff0000"))
  leg <- sub('.*data-vellum-panel="legend', "", s)
  keys <- regmatches(leg, gregexpr("<path[^>]*/>", leg))[[1]]
  expect_identical(sum(grepl('stroke="#ff0000"', keys)), 2L)
})

test_that("a lone color still fills the filled marks (back-compat)", {
  # the marks where colour has always filled (not the outline-only box plot,
  # violin and ridgeline, nor hex, bin2d and the filled contours, whose fill
  # defaults to the count or level)
  keep <- c(
    "bar",
    "histogram",
    "area",
    "ribbon",
    "density",
    "tile",
    "dotplot",
    "pie",
    "donut",
    "polygon",
    "rect"
  )
  for (nm in keep) {
    pt <- fo_layer_paint(fo_cases[[nm]](color = "#ff0000"))
    expect_true("#ff0000" %in% pt$fill, info = paste(nm, "fills with color"))
  }
  # no outline is added to a bar given only a colour
  pt <- fo_layer_paint(fo_cases$bar(color = "#ff0000"))
  expect_length(pt$stroke, 0L)
})

test_that("a lone fill draws no outline on bars, areas and tiles", {
  for (nm in c("bar", "area", "tile", "pie")) {
    pt <- fo_layer_paint(fo_cases[[nm]](fill = "#00ff00"))
    expect_identical(pt$fill, "#00ff00", info = nm)
    expect_length(pt$stroke, 0L)
  }
})

test_that("an area outlines its top only, a ribbon both edges", {
  count_lines <- function(p) {
    s <- svg_text(p)
    lengths(regmatches(s, gregexpr('fill="none" stroke="#ff0000"', s)))
  }
  expect_identical(
    count_lines(fo_cases$area(fill = "#00ff00", color = "#ff0000")),
    1L
  )
  expect_identical(
    count_lines(fo_cases$ribbon(fill = "#00ff00", color = "#ff0000")),
    2L
  )
})

test_that("a mapped fill with a constant color outlines each bar", {
  pt <- fo_layer_paint(
    vplot(fo_cnt) |> mark_bar(x = k, y = n, fill = k, color = "#ff0000")
  )
  expect_length(setdiff(pt$fill, "#ff0000"), 3L)
  expect_identical(pt$stroke, "#ff0000")
})

test_that("a mapped color with a constant fill outlines in the mapped colour", {
  pt <- fo_layer_paint(
    vplot(fo_cnt) |> mark_bar(x = k, y = n, color = k, fill = "#00ff00")
  )
  expect_identical(pt$fill, "#00ff00")
  expect_length(pt$stroke, 3L)
})

test_that("a mapped fill and a mapped color stroke and fill separately", {
  d <- data.frame(k = c("a", "b"), n = c(1, 2), h = c("x", "x"))
  p <- vplot(d) |> mark_bar(x = k, y = n, fill = k, color = h)
  pt <- fo_layer_paint(p)
  # the bars are filled by k's two colours, stroked by h's one colour -- from
  # separate scales, so h's single level takes the palette's first colour
  expect_length(pt$stroke, 1L)
  expect_length(pt$fill, 2L)
  expect_identical(pt$stroke, pt$fill[[1]])
})

test_that("legend keys show the constant outline / fill of a filled mark", {
  legend_paths <- function(p) {
    s <- svg_text(p)
    leg <- sub('.*data-vellum-panel="legend', "", s)
    regmatches(leg, gregexpr("<path[^>]*/>", leg))[[1]]
  }
  # mapped fill + constant colour: filled swatches with a white edge
  k1 <- legend_paths(
    vplot(fo_cnt) |> mark_bar(x = k, y = n, fill = k, color = "white")
  )
  expect_identical(sum(grepl('stroke="#ffffff"', k1)), 3L)
  # mapped colour + constant fill: white boxes outlined in the mapped colour
  k2 <- legend_paths(
    vplot(fo_cnt) |> mark_bar(x = k, y = n, color = k, fill = "white")
  )
  expect_identical(sum(grepl('^<path[^>]*fill="#ffffff"', k2)), 3L)
  expect_identical(sum(grepl('stroke="#', k2)), 3L)
  # a lone mapped colour still draws plain filled squares
  k3 <- legend_paths(vplot(fo_cnt) |> mark_bar(x = k, y = n, color = k))
  expect_false(any(grepl("stroke=", k3)))
})

test_that("key style resolves from the first filled layer", {
  rl <- function(p) vellumplot:::.resolve_layers(p)
  ks <- vellumplot:::.key_style_for_aes
  expect_identical(
    ks(
      rl(vplot(fo_cnt) |> mark_bar(x = k, y = n, fill = k, color = "red")),
      "fill"
    ),
    list(col = "red")
  )
  expect_identical(
    ks(
      rl(vplot(fo_cnt) |> mark_bar(x = k, y = n, color = k, fill = "red")),
      "color"
    ),
    list(fill = "red")
  )
  expect_null(ks(rl(vplot(fo_cnt) |> mark_bar(x = k, y = n, fill = k)), "fill"))
  expect_null(
    ks(
      rl(vplot(fo_cnt) |> mark_point(x = k, y = n, color = k, fill = "red")),
      "color"
    )
  )
})

# ggplot2's numeric shape codes draw as ggplot2 draws them -- the open
# codes 0-14 as an outline in the point colour, the solid 15-20 filled with
# it, and the bordered 21-25 with `fill` inside a `color` outline -- in the
# plot and in the legend keys.

# Colours as the pch tests compare them, "NA" for none.
pch_colour <- function(v) {
  v <- as.character(v %||% NA)
  v[is.na(v)] <- "NA"
  v
}

# Every grob_points of a plot: its shapes, fill and outline, and whether it
# sits inside a legend.
pch_points <- function(p) {
  s <- vellum::vl_as_scene_spec(vellum::as_vellum_scene(p))
  val <- function(x) if (is.list(x)) x$v else x
  out <- list()
  walk <- function(node, inside) {
    nm <- val(node$name)
    if (is.character(nm) && length(nm) == 1L && grepl("legend", nm)) {
      inside <- TRUE
    }
    if (identical(node$class, "grob_points")) {
      # one row per distinct shape, fill and outline, whether the grob
      # takes its colours per point or in its gpar
      out[[length(out) + 1L]] <<- unique(data.frame(
        legend = inside,
        shape = as.character(val(node$shape)),
        fill = pch_colour(val(node$efill) %||% val(node$gp$fill)),
        col = pch_colour(val(node$ecol) %||% val(node$gp$col))
      ))
    }
    for (ch in node) {
      if (is.list(ch)) walk(ch, inside)
    }
  }
  walk(s$root, FALSE)
  do.call(rbind, out)
}

mt3 <- transform(mtcars, fcyl = factor(cyl), fam = factor(am))

test_that("pch codes map to open, solid and bordered markers", {
  expect_identical(
    .pch_to_shape(c(0, 1, 2, 5, 6)),
    c(
      "square open",
      "circle open",
      "triangle open",
      "diamond open",
      "triangle_down open"
    )
  )
  # R draws 15-18 without an outline and 20 at 2/3 the size of 19
  expect_identical(
    .pch_to_shape(c(15, 16, 17, 18, 19, 20)),
    c(
      paste(c("square", "circle", "triangle", "diamond"), "bare"),
      "circle",
      "circle small"
    )
  )
  expect_identical(
    .pch_to_shape(21:25),
    paste(
      c("circle", "square", "diamond", "triangle", "triangle_down"),
      "filled"
    )
  )
  expect_identical(.pch_to_shape(c(3, 4)), c("plus open", "cross open"))
  expect_identical(
    .shape_parts(c("circle open", "square", "star filled", "M0 0"))$style,
    c("open", "solid", "filled", "solid")
  )
  expect_identical(
    .shape_parts(c("circle open", "M0 0"))$marker,
    c("circle", "M0 0")
  )
})

test_that("a per-element style shared by every element collapses to its one value", {
  expect_identical(.one_or_all(rep("#112233", 5)), "#112233")
  expect_identical(
    .one_or_all(c("red", "red", "blue")),
    c("red", "red", "blue")
  )
  expect_identical(.one_or_all(rep(0.5, 3)), 0.5)
  # a missing value counts as one value, as unique() counts it
  expect_identical(.one_or_all(rep(NA_character_, 3)), NA_character_)
  expect_identical(.one_or_all(c("red", NA)), c("red", NA))
  expect_identical(.one_or_all(c(NA, "red")), c(NA, "red"))
  # a classed vector compares by its values too
  f <- factor(c("a", "a"))
  expect_identical(.one_or_all(f), f[1L])
  expect_identical(.one_or_all(NULL), NULL)
  expect_identical(.one_or_all("red"), "red")
})

test_that("shape parts of repeated and missing shapes follow each row", {
  sh <- factor(c("square bare", "circle open", NA, "square bare", "M0 0"))
  sp <- .shape_parts(rep(sh, 3))
  expect_identical(
    sp$style,
    rep(c("bare", "open", "solid", "bare", "solid"), 3)
  )
  expect_identical(
    sp$marker,
    rep(c("square", "circle", NA, "square", "M0 0"), 3)
  )
})

test_that("open shapes draw stroke-only, in the plot and the shape legend", {
  p <- vplot(mt3) |>
    mark_point(x = wt, y = mpg, shape = fam) |>
    scale_shape_manual(values = c(1, 0))
  pts <- pch_points(p)
  marks <- pts[!pts$legend, ]
  expect_setequal(marks$shape, c("circle", "square"))
  expect_true(all(marks$fill == "NA"))
  keys <- pts[pts$legend, ]
  expect_setequal(keys$shape, c("circle", "square"))
  expect_true(all(keys$fill == "NA"))
  expect_true(all(keys$col != "NA"))
})

test_that("a constant pch shape draws (it drew nothing) and keys the colour legend", {
  p <- vplot(mt3) |> mark_point(x = wt, y = mpg, color = fcyl, shape = 1)
  pts <- pch_points(p)
  marks <- pts[!pts$legend, ]
  expect_identical(nrow(marks), 3L) # one group per colour
  expect_true(all(marks$shape == "circle" & marks$fill == "NA"))
  keys <- pts[pts$legend, ]
  expect_identical(nrow(keys), 3L)
  expect_true(all(keys$fill == "NA"))
  # each key's outline is its level's colour, as the marks are
  expect_setequal(keys$col, marks$col)
})

test_that("bordered shapes fill with `fill` inside a `color` outline", {
  p <- vplot(mt3) |> mark_point(x = wt, y = mpg, fill = fcyl, shape = 21)
  pts <- pch_points(p)
  marks <- pts[!pts$legend, ]
  expect_true(all(marks$col == "black"))
  expect_identical(length(unique(marks$fill)), 3L)
  keys <- pts[pts$legend, ]
  expect_true(all(keys$col == "black"))
  expect_setequal(keys$fill, marks$fill)
  # with no fill a bordered shape is unfilled, as in ggplot2
  q <- pch_points(vplot(mt3) |> mark_point(x = wt, y = mpg, shape = 21))
  expect_identical(q$fill, "NA")
  # a constant fill and colour
  r <- pch_points(
    vplot(mt3) |>
      mark_point(x = wt, y = mpg, shape = 24, fill = "orange", color = "navy")
  )
  expect_identical(r$shape, "triangle")
  expect_identical(c(r$fill, r$col), c("orange", "navy"))
})

test_that("solid codes and named shapes draw as before", {
  # (16 has no outline; 19 fills and outlines in one colour)
  p <- vplot(mt3) |> mark_point(x = wt, y = mpg, color = fcyl, shape = 19)
  pts <- pch_points(p)
  marks <- pts[!pts$legend, ]
  expect_true(all(marks$fill == marks$col))
  expect_true(all(pts$shape == "circle"))
  q <- pch_points(
    vplot(mt3) |>
      mark_point(x = wt, y = mpg, shape = fcyl) |>
      scale_shape_manual(values = c("circle open", "square", "triangle filled"))
  )
  marks <- q[!q$legend, ]
  # the solid square fills; the open circle and the unfilled bordered
  # triangle share the no-fill group
  expect_identical(marks$fill[marks$shape == "square"], "black")
  expect_true(all(marks$fill[marks$shape %in% c("circle", "triangle")] == "NA"))
})

test_that("an identity shape scale reads pch codes", {
  d <- data.frame(x = 1:3, y = 1:3, s = c(1, 16, 21))
  pts <- pch_points(
    vplot(d) |> mark_point(x = x, y = y, shape = s) |> scale_shape_identity()
  )
  expect_true(all(pts$shape == "circle"))
  # 1 and 21 (no fill) unfilled, 16 solid
  expect_setequal(pts$fill, c("NA", "black"))
})

test_that("override.aes shape codes draw as the plot does", {
  p <- vplot(mt3) |>
    mark_point(x = wt, y = mpg, color = fcyl) |>
    guides(color = guide_legend(override.aes = list(shape = 0)))
  keys <- pch_points(p)
  keys <- keys[keys$legend, ]
  expect_true(all(keys$shape == "square" & keys$fill == "NA"))
})

# ggplot2's solid pch codes differ in outline and size -- R draws 15-18
# without a border (so 16 is slightly smaller than 19) and 20, the bullet, at
# 2/3 the size of 19 -- in the plot and in the legend keys.
# Colour and size legend keys draw a layer's constant shape, whatever it is,
# not only an open or bordered one.

# Every grob_points of a plot: shape, outline, size (mm), and whether it sits
# inside a legend.
pch_pts <- function(p) {
  s <- vellum::vl_as_scene_spec(vellum::as_vellum_scene(p))
  val <- function(x) if (is.list(x)) x$v else x
  out <- list()
  walk <- function(node, inside) {
    nm <- val(node$name)
    if (is.character(nm) && length(nm) == 1L && grepl("legend", nm)) {
      inside <- TRUE
    }
    if (identical(node$class, "grob_points")) {
      out[[length(out) + 1L]] <<- data.frame(
        legend = inside,
        shape = as.character(val(node$shape)),
        col = pch_colour(val(node$ecol) %||% val(node$gp$col)),
        size = val(node$size$value)
      )
    }
    for (ch in node) {
      if (is.list(ch)) walk(ch, inside)
    }
  }
  walk(s$root, FALSE)
  do.call(rbind, out)
}

pd <- data.frame(x = 1:6, y = 1, s = c(15, 16, 17, 18, 19, 20))

test_that("pch 15-18 draw without an outline, 20 at 2/3 the size of 19", {
  p <- vplot(pd) |>
    mark_point(x = x, y = y, shape = s, size = 3) |>
    scale_shape_identity()
  pts <- pch_pts(p)
  pts <- pts[!pts$legend, ]
  pts <- pts[order(pts$shape, pts$size), ]
  bare <- pts[pts$col == "NA", ]
  expect_setequal(bare$shape, c("square", "circle", "triangle", "diamond"))
  # the triangle (17) at R's size for it
  expect_equal(
    bare$size[order(bare$shape)],
    3 * c(1, 1, 1, sqrt(4 * pi / (3 * sqrt(3))))
  )
  solid <- pts[pts$col != "NA", ]
  expect_identical(solid$shape, c("circle", "circle"))
  expect_equal(sort(solid$size), c(2, 3))
})

test_that("a constant pch 16 / 20 draws as in ggplot2", {
  p16 <- pch_pts(vplot(pd) |> mark_point(x = x, y = y, shape = 16))
  expect_true(all(p16$col == "NA"))
  p20 <- pch_pts(vplot(pd) |> mark_point(x = x, y = y, shape = 20, size = 1.5))
  expect_equal(unique(p20$size), 1)
  expect_true(all(p20$col != "NA"))
})

test_that("shape legend keys draw pch 16 and 20 as the plot does", {
  d <- data.frame(x = 1:4, y = 1:4, g = c("a", "a", "b", "b"))
  p <- vplot(d) |>
    mark_point(x = x, y = y, shape = g) |>
    scale_shape_manual(values = c(a = 19, b = 20))
  keys <- pch_pts(p)
  keys <- keys[keys$legend, ]
  expect_identical(nrow(keys), 2L)
  expect_equal(keys$size[2] / keys$size[1], 2 / 3)
  p <- vplot(d) |>
    mark_point(x = x, y = y, shape = g) |>
    scale_shape_manual(values = c(a = 16, b = 15))
  keys <- pch_pts(p)
  keys <- keys[keys$legend, ]
  expect_true(all(keys$col == "NA"))
})

test_that("colour and size keys draw a constant solid shape", {
  mt <- transform(mtcars, fcyl = factor(cyl))
  p <- vplot(mt) |> mark_point(x = wt, y = mpg, color = fcyl, shape = "square")
  keys <- pch_pts(p)
  keys <- keys[keys$legend, ]
  expect_identical(nrow(keys), 3L)
  expect_true(all(keys$shape == "square"))
  p <- vplot(mt) |> mark_point(x = wt, y = mpg, size = hp, shape = "triangle")
  keys <- pch_pts(p)
  keys <- keys[keys$legend, ]
  expect_gt(nrow(keys), 1L)
  expect_true(all(keys$shape == "triangle"))
  # a pch code keys as it draws: 17 is a triangle without an outline, 20 a
  # small circle
  p <- vplot(mt) |> mark_point(x = wt, y = mpg, color = fcyl, shape = 17)
  keys <- pch_pts(p)
  keys <- keys[keys$legend, ]
  expect_true(all(keys$shape == "triangle" & keys$col == "NA"))
  k19 <- pch_pts(
    vplot(mt) |> mark_point(x = wt, y = mpg, color = fcyl, shape = 19)
  )
  k20 <- pch_pts(
    vplot(mt) |> mark_point(x = wt, y = mpg, color = fcyl, shape = 20)
  )
  expect_equal(k20$size[k20$legend] / k19$size[k19$legend], rep(2 / 3, 3))
})

test_that("a constant SVG icon shape leaves the colour keys as circles", {
  mt <- transform(mtcars, fcyl = factor(cyl))
  p <- vplot(mt) |>
    mark_point(
      x = wt,
      y = mpg,
      color = fcyl,
      shape = "M12 2l3 7h7l-5.5 4.5 2 7-6.5-4.5-6.5 4.5 2-7L2 9h7z"
    )
  keys <- pch_pts(p)
  keys <- keys[keys$legend, ]
  expect_identical(nrow(keys), 3L)
  expect_true(all(keys$shape == "circle"))
})

test_that("size and shape keys take a layer's constant colour", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, size = hp, color = "red")
  keys <- pch_pts(p)
  keys <- keys[keys$legend, ]
  expect_gt(nrow(keys), 1L)
  expect_true(all(keys$col == "red"))
  mt <- transform(mtcars, fcyl = factor(cyl))
  p <- vplot(mt) |> mark_point(x = wt, y = mpg, shape = fcyl, color = "red")
  keys <- pch_pts(p)
  keys <- keys[keys$legend, ]
  expect_identical(nrow(keys), 3L)
  expect_true(all(keys$col == "red"))
  # no constant colour: the keys keep the default
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, size = hp)
  keys <- pch_pts(p)
  expect_false(any(keys$col[keys$legend] == "red"))
})

# Point keys default to the points' colour (black), as ggplot2 keys
# them, in every key path -- size, shape and merged size + shape legends.
test_that("size and shape keys default to the points' black", {
  mt <- transform(mtcars, fcyl = factor(cyl))
  key_cols <- function(p) {
    k <- pch_pts(p)
    k$col[k$legend]
  }
  expect_true(all(
    key_cols(vplot(mt) |> mark_point(x = wt, y = mpg, size = hp)) == "black"
  ))
  expect_true(all(
    key_cols(vplot(mt) |> mark_point(x = wt, y = mpg, shape = fcyl)) == "black"
  ))
  merged <- function(...) {
    suppressWarnings(pch_pts(
      vplot(mt) |> mark_point(x = wt, y = mpg, size = fcyl, shape = fcyl, ...)
    ))
  }
  k <- merged()
  k <- k[k$legend, ]
  expect_identical(nrow(k), 3L)
  expect_true(all(k$col %in% c("black", "NA")))
  # a merged size + shape legend takes the layer's constant colour too
  k <- merged(color = "tomato")
  k <- k[k$legend, ]
  expect_identical(nrow(k), 3L)
  expect_true(all(k$col %in% c("tomato", "NA")))
  # a constant fill colours the points (`.aes_colour()`), and so the keys
  k <- pch_pts(
    vplot(mt) |> mark_point(x = wt, y = mpg, size = hp, fill = "steelblue")
  )
  expect_true(all(k$col == "steelblue"))
})

test_that("point keys follow the theme's ink", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, size = hp) |>
    theme(geom = element_geom(ink = "navy"))
  k <- pch_pts(p)
  expect_true(all(k$col == "navy"))
})

# R's graphics engine sizes its symbols from one radius r -- the
# circle's radius and the squares' (0, 15) half side, as vellum's markers --
# but draws triangles with circumradius TRC0 r, the open diamond with
# half-diagonal sqrt(2) r, the bordered diamond DMDC r, the bordered square
# with half side SQRC r, and the plus and cross sqrt(2) times vellum's.
test_that("pch codes draw at R's per-symbol sizes", {
  trc0 <- sqrt(4 * pi / (3 * sqrt(3)))
  want <- c(
    "0" = 1,
    "1" = 1,
    "2" = trc0,
    "3" = sqrt(2),
    "4" = sqrt(2),
    "5" = sqrt(2),
    "6" = trc0,
    "15" = 1,
    "16" = 1,
    "17" = trc0,
    "18" = 1,
    "19" = 1,
    "20" = 2 / 3,
    "21" = 1,
    "22" = sqrt(pi / 4),
    "23" = sqrt(pi / 4) * sqrt(2),
    "24" = trc0,
    "25" = trc0
  )
  for (code in names(want)) {
    pts <- pch_pts(
      vplot(data.frame(x = 1, y = 1)) |>
        mark_point(x = x, y = y, shape = !!as.numeric(code), size = 2)
    )
    expect_equal(unique(pts$size), 2 * want[[code]], info = code)
  }
  # the plus and cross are line glyphs drawn by name
  expect_identical(
    unique(
      pch_pts(
        vplot(data.frame(x = 1, y = 1)) |> mark_point(x = x, y = y, shape = 3)
      )$shape
    ),
    "plus"
  )
})

test_that("named markers keep their size; pch keys scale as the points", {
  one <- data.frame(x = 1, y = 1)
  for (nm in c("triangle", "diamond", "square", "plus", "cross")) {
    pts <- pch_pts(
      vplot(one) |> mark_point(x = x, y = y, shape = !!nm, size = 2)
    )
    expect_equal(unique(pts$size), 2, info = nm)
  }
  d <- data.frame(x = 1:2, y = 1:2, g = c("a", "b"))
  keys <- pch_pts(
    vplot(d) |>
      mark_point(x = x, y = y, shape = g) |>
      scale_shape_manual(values = c(a = 21, b = 24))
  )
  keys <- keys[keys$legend, ]
  expect_equal(
    keys$size[keys$shape == "triangle"] / keys$size[keys$shape == "circle"],
    sqrt(4 * pi / (3 * sqrt(3)))
  )
})

# pch 8 draws R's asterisk (a plus over a cross, at pch 3 and 4's
# sizes) and pch 11 two overlaid triangles with R's vertices, stroke-only, in
# the plot and the legend keys -- not an open star.
test_that("pch 8 draws a plus over a cross, pch 11 two overlaid triangles", {
  expect_identical(
    unname(vellumplot:::.pch_to_shape(c(8, 11))),
    c("asterisk open", "triangles open")
  )
  p <- vplot(data.frame(x = 1:2, y = 1, s = c(8, 11))) |>
    mark_point(x = x, y = y, shape = s, size = 2) |>
    scale_shape_identity()
  s <- vellum::vl_as_scene_spec(vellum::as_vellum_scene(p))
  val <- function(x) if (is.list(x)) x$v else x
  pts <- list()
  paths <- list()
  walk <- function(node) {
    if (identical(node$class, "grob_points")) {
      pts[[length(pts) + 1L]] <<- node
    }
    if (identical(node$class, "grob_path")) {
      paths[[length(paths) + 1L]] <<- node
    }
    for (ch in node) {
      if (is.list(ch)) walk(ch)
    }
  }
  walk(s$root)
  shapes <- vapply(pts, function(n) as.character(val(n$shape))[1], "")
  expect_setequal(shapes, c("plus", "cross"))
  expect_equal(
    unique(vapply(pts, function(n) val(n$size$value)[1], 1)),
    2 * sqrt(2)
  )
  expect_false("star" %in% shapes)
  expect_length(paths, 1L)
  expect_true(
    is.na(val(paths[[1]]$gp$fill)) || is.null(val(paths[[1]]$gp$fill))
  )
})

test_that(".marker_grobs() places pch 11's vertices as R does", {
  g <- vellumplot:::.marker_grobs(
    vellum::vl_unit(0.5, "npc"),
    vellum::vl_unit(0.5, "npc"),
    1,
    "triangles"
  )
  expect_length(g, 1L)
  path <- g[[1]]$grob
  trc0 <- sqrt(4 * pi / (3 * sqrt(3)))
  # npc centre, mm offsets
  yo <- vctrs::field(path@y, "offset")
  xo <- vctrs::field(path@x, "offset")
  # apexes at +-TRC0 r, bases at +-0.75 TRC0 r, half width TRC1 r
  expect_equal(range(yo), c(-trc0, trc0))
  expect_equal(sort(unique(abs(yo))), trc0 * c(0.75, 1))
  expect_equal(max(xo), trc0 * sqrt(3) / 2)
  # pch 8 / 11 legend keys draw the composite markers
  mt <- transform(mtcars, fcyl = factor(cyl))
  k <- vellumplot:::.key_marker_grob(2, "asterisk", NULL, vellum::vl_gpar())
  expect_length(k, 2L)
  expect_no_error(vellum::as_vellum_scene(
    vplot(mt) |>
      mark_point(x = wt, y = mpg, shape = fcyl) |>
      scale_shape_manual(values = c(8, 11, 2))
  ))
})

test_that("pch 7, 9, 10, 12, 13 and 14 overlay their two glyphs as R does", {
  parts <- function(code) {
    sh <- vellumplot:::.shape_parts(vellumplot:::.pch_to_shape(code))
    expect_identical(sh$style, "open")
    g <- vellumplot:::.marker_grobs(
      vellum::vl_unit(0.5, "npc"),
      vellum::vl_unit(0.5, "npc"),
      1,
      sh$marker
    )
    vapply(
      g,
      function(p) {
        gr <- p$grob
        if (any(grepl("grob_path", class(gr)))) {
          "path"
        } else {
          sprintf("%s %.4f", gr@shape, vctrs::field(gr@size, "value"))
        }
      },
      ""
    )
  }
  r2 <- sprintf("%.4f", sqrt(2))
  expect_identical(parts(7), c("square 1.0000", paste("cross", r2)))
  expect_identical(parts(9), c(paste("diamond", r2), paste("plus", r2)))
  expect_identical(parts(10), c("circle 1.0000", "plus 1.0000"))
  expect_identical(parts(12), c("square 1.0000", "plus 1.0000"))
  expect_identical(parts(13), c("circle 1.0000", paste("cross", r2)))
  expect_identical(parts(14), c("square 1.0000", "path"))
})

test_that("pch 11 and 14 draw one triangle path per point in row order, each in its own style", {
  col <- c("red", "blue", "red", "green")
  alpha <- c(NA, 0.5, 0.5, NA)
  g <- vellumplot:::.marker_grobs(
    vellum::vl_unit(1:4, "native"),
    vellum::vl_unit(4:1, "native"),
    c(1, 2, 1, 3),
    rep("triangles", 4),
    col = col,
    alpha = alpha
  )
  expect_length(g, 4L)
  expect_identical(vapply(g, `[[`, 1L, "i"), 1:4)
  trc0 <- sqrt(4 * pi / (3 * sqrt(3)))
  for (k in 1:4) {
    path <- g[[k]]$grob
    expect_identical(path@gp@col, col[k])
    expect_identical(path@gp@alpha, if (is.na(alpha[k])) NULL else alpha[k])
    expect_identical(vctrs::field(path@x, "value")[1], as.double(k))
    # each point's offsets scale with its own size
    expect_equal(
      max(abs(vctrs::field(path@y, "offset"))),
      trc0 * c(1, 2, 1, 3)[k]
    )
  }
  # pch 14's triangle sits on the square's base; the square stays one grob
  h <- vellumplot:::.marker_grobs(
    vellum::vl_unit(1:3, "native"),
    vellum::vl_unit(rep(1, 3), "native"),
    1,
    rep("square_triangle", 3),
    col = c("red", "red", "blue")
  )
  expect_length(h, 4L)
  expect_identical(vapply(h[-1], `[[`, 1L, "i"), 1:3)
})

# A mapped `shape` whose values are SVG paths is still a mapping (the
# levels cycle through the shape palette), but it warns, pointing to the
# literal-string form and scale_shape_identity().

star <- "M12 2l3 7h7l-5.5 4.5 2 7-6.5-4.5-6.5 4.5 2-7L2 9h7z"
sd <- data.frame(x = 1:3, y = 1:3, s = c(star, "M0 0 L10 0 L5 8 Z", star))
scene_of <- function(p) vellum::as_vellum_scene(p)

test_that(".looks_like_svg_shape() recognises path data and .svg files", {
  f <- vellumplot:::.looks_like_svg_shape
  expect_identical(
    f(c(star, "m10,20 l5 5z", "M-1.5e2-3 h4", "icon.SVG")),
    rep(TRUE, 4)
  )
  expect_identical(
    f(c("M 3", "Male", "M", "circle", "M1 2 x", NA)),
    rep(FALSE, 6)
  )
})

test_that("mapping a column of SVG paths warns once and keeps the mapping", {
  expect_warning(
    sc <- scene_of(vplot(sd) |> mark_point(x = x, y = y, shape = s)),
    class = "vellumplot_shape_svg_mapped"
  )
  w <- 0L
  withCallingHandlers(
    scene_of(vplot(sd) |> mark_point(x = x, y = y, shape = s)),
    vellumplot_shape_svg_mapped = function(cnd) {
      w <<- w + 1L
      invokeRestart("muffleWarning")
    }
  )
  expect_identical(w, 1L)
  # the levels still map to palette markers, with a two-key shape legend
  p <- vplot(sd) |> mark_point(x = x, y = y, shape = s)
  sh <- suppressWarnings(
    vellumplot:::.train_shape(p, vellumplot:::.resolve_layers(p))
  )
  expect_length(sh$levels, 2L)
})

test_that("an environment variable holding one path is that shape", {
  # a non-column symbol with one value is a setting, like the literal string
  p <- star
  expect_no_warning(
    a <- scene_of(vplot(sd) |> mark_point(x = x, y = y, shape = p))
  )
  b <- scene_of(
    vplot(sd) |>
      mark_point(
        x = x,
        y = y,
        shape = "M12 2l3 7h7l-5.5 4.5 2 7-6.5-4.5-6.5 4.5 2-7L2 9h7z"
      )
  )
  expect_identical(vellum::vl_scene_svg(a), vellum::vl_scene_svg(b))
  # forcing the mapping with .env$ keeps the SVG-path mapping warning
  expect_warning(
    scene_of(vplot(sd) |> mark_point(x = x, y = y, shape = .env$p)),
    "literal string"
  )
})

test_that("the literal string, scale_shape_identity() and plain levels don't warn", {
  expect_no_warning(scene_of(
    vplot(sd) |> mark_point(x = x, y = y, shape = "M0 0 L10 0 L5 8 Z")
  ))
  expect_no_warning(scene_of(
    vplot(sd) |> mark_point(x = x, y = y, shape = s) |> scale_shape_identity()
  ))
  mt <- transform(mtcars, fcyl = factor(cyl))
  expect_no_warning(scene_of(
    vplot(mt) |> mark_point(x = wt, y = mpg, shape = fcyl)
  ))
})

# SVG icon markers: shape = a path `d` string or a `.svg` file, drawn as crisp
# vector markers via vellum's vl_svg_grob() instead of a built-in points_grob shape.

star <- "M12 2l3 7h7l-5.5 4.5 2 7-6.5-4.5-6.5 4.5 2-7L2 9h7z"
heart <- "M12 21s-7-4.35-9.5-8.5C1 9 2.5 5 6 5c2 0 3.5 1.5 4 2.5C10.5 6.5 12 5 14 5c3.5 0 5 4 3.5 7.5C19 16.65 12 21 12 21z"

n_paths <- function(p) lengths(gregexpr("<path", scene_svg_of(p)))

test_that(".shape_svg_d distinguishes built-in markers from SVG icons", {
  expect_true(all(is.na(vellumplot:::.shape_svg_d(c(
    "circle",
    "square",
    "star"
  )))))
  expect_identical(vellumplot:::.shape_svg_d(star), star)
})

test_that("a literal `d` shape is a constant that draws a vector path per point", {
  d <- data.frame(x = 1:5, y = 1:5)
  base <- n_paths(vplot(d) |> mark_point(x = x, y = y)) # built-in circles: no icon paths
  # `!!` injects the string; a bare `shape = star` would be a mapping.
  icons <- n_paths(vplot(d) |> mark_point(x = x, y = y, shape = !!star))
  expect_gt(icons, base) # icons are drawn as <path>
})

test_that("a literal-`d` constant shape trains no scale or legend", {
  # a literal string is a constant param (a bare symbol like `shape = star`
  # would be a mapping, exactly as `color = somevar` is)
  d <- data.frame(x = 1:3, y = 1:3)
  svg <- scene_svg_of(
    vplot(d) |> mark_point(x = x, y = y, shape = "M0 0 L10 0 L5 10 Z")
  )
  expect_no_match(svg, "legend")
})

test_that("mark_point with an SVG shape does not perturb vl_scene_model()", {
  # a keyed multi-sub-path svg path is not yet wired for interactivity, but it
  # must never break vl_scene_model() when a layer is otherwise interactive.
  d <- data.frame(x = 1:3, y = 1:3, g = c("a", "b", "c"))
  p <- vplot(d) |> mark_point(x = x, y = y, shape = !!star, data_id = g)
  expect_no_error(vellum::vl_scene_model(vellum::as_vellum_scene(p)))
})

test_that("scale_shape maps a variable to SVG icons, with an icon legend", {
  d <- data.frame(x = 1:6, y = 1:6, g = rep(c("a", "b"), 3))
  p <- vplot(d) |>
    mark_point(x = x, y = y, shape = g) |>
    scale_shape(values = c(a = star, b = heart))
  expect_no_error(vellum::as_vellum_scene(p))
  # two distinct icons across marks + legend keys -> several <path> elements
  expect_gt(n_paths(p), 6L)
})

test_that("scale_shape still rejects a genuine bad shape name", {
  expect_error(
    scale_shape(
      vplot(mtcars) |> mark_point(x = wt, y = mpg, shape = factor(cyl)),
      values = c("circle", "notashape")
    ),
    "Unknown shape"
  )
})

test_that("a .svg file shape is read and drawn", {
  skip_if_not_installed("xml2")
  f <- withr::local_tempfile(fileext = ".svg")
  writeLines(sprintf('<svg viewBox="0 0 24 24"><path d="%s"/></svg>', star), f)
  d <- data.frame(x = 1:3, y = 1:3)
  expect_no_error(vellum::as_vellum_scene(
    vplot(d) |> mark_point(x = x, y = y, shape = !!f)
  ))
  expect_gt(n_paths(vplot(d) |> mark_point(x = x, y = y, shape = !!f)), 0L)
})

test_that("a .svg file shape is sized by the file's viewBox", {
  skip_if_not_installed("xml2")
  icon_file <- function(viewbox) {
    f <- withr::local_tempfile(fileext = ".svg", .local_envir = parent.frame())
    writeLines(
      sprintf('<svg viewBox="%s"><path d="%s"/></svg>', viewbox, star),
      f
    )
    f
  }
  small <- icon_file("0 0 48 48")
  full <- icon_file("0 0 24 24")
  d <- data.frame(x = 1:3, y = 1:3)
  svg_of <- function(f) {
    scene_svg_of(vplot(d) |> mark_point(x = x, y = y, shape = !!f))
  }
  # The star fills a 24 box; in a 48 box it inks a quarter of the icon's area.
  expect_false(identical(svg_of(small), svg_of(full)))
  expect_equal(vellumplot:::.shape_svg(small)$viewbox[[1]], c(0, 0, 48, 48))
})

test_that("a .svg file shape with an empty viewBox is sized by its ink", {
  skip_if_not_installed("xml2")
  f <- withr::local_tempfile(fileext = ".svg")
  writeLines(sprintf('<svg viewBox="0 0 0 0"><path d="%s"/></svg>', star), f)
  expect_null(vellumplot:::.shape_svg(f)$viewbox[[1]])
  d <- data.frame(x = 1:3, y = 1:3)
  expect_no_error(vellum::as_vellum_scene(
    vplot(d) |> mark_point(x = x, y = y, shape = !!f)
  ))
})

test_that("a .svg file shape with other shapes warns once for all its points", {
  skip_if_not_installed("xml2")
  f <- withr::local_tempfile(fileext = ".svg")
  writeLines(
    sprintf(
      '<svg viewBox="0 0 24 24"><path d="%s"/><circle cx="12" cy="12" r="2"/></svg>',
      star
    ),
    f
  )
  d <- data.frame(x = 1:20, y = 1:20)
  n <- 0L
  withCallingHandlers(
    vellum::as_vellum_scene(vplot(d) |> mark_point(x = x, y = y, shape = !!f)),
    warning = function(w) {
      n <<- n + 1L
      invokeRestart("muffleWarning")
    }
  )
  expect_identical(n, 1L)
})

test_that("a .svg file shape without path data is an error", {
  skip_if_not_installed("xml2")
  f <- withr::local_tempfile(fileext = ".svg")
  writeLines('<svg viewBox="0 0 24 24"><circle r="4"/></svg>', f)
  expect_error(vellumplot:::.shape_svg_d(f), "has no")
  # a path inside a comment is not path data
  writeLines(
    '<svg viewBox="0 0 24 24"><!-- <path d="M0 0 L1 1"/> --></svg>',
    f
  )
  expect_error(vellumplot:::.shape_svg_d(f), "has no")
})

test_that("built-in shapes are unchanged (no <path> markers, no error)", {
  d <- data.frame(
    x = 1:5,
    y = 1:5,
    g = factor(rep(c("a", "b", "c"), length.out = 5))
  )
  expect_no_error(vellum::as_vellum_scene(
    vplot(d) |>
      mark_point(x = x, y = y, shape = g) |>
      scale_shape(values = c("circle", "triangle", "square"))
  ))
})

# The style-grouping rule (mirrors vellum's per-element gpar split): rows are
# grouped by gpar-borne aesthetics only; geometry-borne ones do not force a
# split.

test_that(".style_groups splits by gpar-borne fields", {
  # three distinct colours -> three groups
  g <- vellumplot:::.style_groups(3, list(col = c("a", "a", "b")))
  expect_length(g, 2)
  expect_setequal(unlist(g), 1:3)
})

test_that("no gpar-borne fields means a single group", {
  expect_length(vellumplot:::.style_groups(5, list()), 1)
})

test_that("size and shape do NOT force a style split", {
  # all one colour, but varying size/shape -> still one group
  g <- vellumplot:::.style_groups(4, list(col = rep("red", 4)))
  expect_length(g, 1)
})

test_that("alpha forces a split", {
  g <- vellumplot:::.style_groups(
    3,
    list(col = rep("red", 3), alpha = c(1, 1, 0.5))
  )
  expect_length(g, 2)
})

test_that("series of connected marks and sf features still check their colour and opacity", {
  d <- data.frame(x = rep(1:3, 2), y = 1:6, g = rep(1:2, each = 3))
  scene <- function(p) vellum::as_vellum_scene(p)
  expect_error(
    scene(vplot(d) |> mark_line(x = x, y = y, group = g, alpha = 2)),
    "alpha`?\\s+must\\s+be\\s+(a\\s+number\\s+)?in"
  )
  expect_error(
    scene(
      vplot(d) |>
        mark_line(
          x = x,
          y = y,
          group = g,
          color = I(factor(rep(c("red", "blue"), 3)))
        )
    ),
    "must be a colour"
  )
  expect_error(
    scene(
      vplot(d) |> mark_line(x = x, y = y, group = g, color = I("notacolour"))
    ),
    "invalid colour"
  )
  expect_error(
    scene(vplot(d) |> mark_polygon(x = x, y = y, group = g, alpha = 2)),
    "alpha`?\\s+must\\s+be\\s+(a\\s+number\\s+)?in"
  )
  skip_if_not_installed("sf")
  cells <- sf::st_make_grid(
    sf::st_as_sfc(sf::st_bbox(c(xmin = 0, ymin = 0, xmax = 2, ymax = 1))),
    n = c(2, 1)
  )
  s <- sf::st_sf(k = c("a", "b"), geometry = cells)
  expect_error(
    scene(vplot(s) |> mark_sf(fill = I("notacolour"))),
    "invalid colour"
  )
})

test_that(".bound_native tolerates NA bounds without an NA-subscript error", {
  sc <- list(domain = c(0, 10), map = function(x) x)
  expect_no_error(out <- vellumplot:::.bound_native(c(-Inf, NA, 5, Inf), sc))
  expect_identical(out[1], 0) # -Inf -> lower bound
  expect_identical(out[4], 10) # +Inf -> upper bound
  expect_true(is.na(out[2])) # NA stays NA (row is dropped downstream)
  expect_identical(out[3], 5) # finite value mapped through
})

test_that("explicit-group series split the same whether a style is given per row or once", {
  d <- data.frame(
    x = rep(1:4, 6),
    y = seq_len(24),
    g = rep(1:6, each = 4)
  )
  L <- vellumplot:::.resolve_layers(
    vplot(d) |> mark_line(x = x, y = y, group = g)
  )[[1]]
  one <- .series_groups(L, L$n, list(col = "black", alpha = 1))
  per_row <- .series_groups(
    L,
    L$n,
    list(col = rep("black", L$n), alpha = rep(1, L$n))
  )
  expect_identical(per_row, one)
  expect_length(one, 6L)
  # a style that varies within a series still breaks it into runs
  runs <- .series_groups(L, L$n, list(col = rep(c("red", "blue"), 12)))
  expect_length(runs, 12L)
  expect_true(all(lengths(runs) == 2L))
})
