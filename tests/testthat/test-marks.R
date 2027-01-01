# The ggplot2-equivalent geometry marks: mark_rect(), mark_polygon(),
# mark_path(), mark_curve() and mark_spoke().

data_keys <- function(p) {
  el <- vellum::vl_scene_model(vellum::as_vellum_scene(p))$elements
  k <- el$key[!is.na(el$key)]
  k[!startsWith(k, "legend:")]
}

recs <- data.frame(
  start = c(1, 4, 7),
  end = c(3, 5, 10),
  party = c("A", "B", "A"),
  id = c("r1", "r2", "r3")
)

test_that("mark_rect() is a layer mark with corner bounds", {
  p <- vplot(recs) |>
    mark_rect(xmin = start, xmax = end, ymin = 0, ymax = 1, fill = party)
  expect_identical(p@layers[[1]]@mark, "rect")
  # a literal bound is a coordinate (a value, not a style param) and trains y
  v <- layer_values(p)
  expect_equal(v$ymin, 0)
  sc <- vellumplot:::.build_panels(p)$scales
  expect_true(sc$y$domain[1] <= 0 && sc$y$domain[2] >= 1)
  expect_true(sc$x$domain[1] <= 1 && sc$x$domain[2] >= 10)
  expect_length(provenance_of(p, "rect"), 1L) # one rect grob, a fill per rect
  # interactive keys, one per rectangle
  k <- vplot(recs) |>
    mark_rect(xmin = start, xmax = end, ymin = 0, ymax = 1, data_id = id)
  expect_setequal(data_keys(k), recs$id)
})

test_that("mark_summary(geom = ) draws the summaries with the named mark", {
  d <- transform(mtcars, cyl = factor(cyl))
  values_of <- function(p) .build_panels(p)$panels[[1]]$resolved[[1]]$values
  means <- as.vector(tapply(d$mpg, d$cyl, mean))
  p <- vplot(d) |> mark_summary(x = cyl, y = mpg, geom = "line", group = 1)
  expect_identical(p@layers[[1]]@mark, "line")
  expect_identical(p@layers[[1]]@stat, "aggregate")
  expect_equal(values_of(p)$y, means)
  p <- vplot(d) |> mark_summary(x = cyl, y = mpg, geom = "bar")
  expect_identical(p@layers[[1]]@mark, "bar")
  expect_equal(values_of(p)$y, means)
  # a range mark with no summary given draws the mean and its standard error
  p <- vplot(d) |>
    mark_summary(x = cyl, y = mpg, geom = "errorbar", width = 0.2)
  expect_identical(p@layers[[1]]@mark, "errorbar")
  expect_identical(p@layers[[1]]@stat_params$fun.data, "mean_se")
  se <- as.vector(tapply(d$mpg, d$cyl, function(v) sd(v) / sqrt(length(v))))
  expect_equal(values_of(p)$ymax, means + se)
  p <- vplot(d) |>
    mark_summary(
      x = cyl,
      y = mpg,
      geom = "crossbar",
      fun.min = min,
      fun.max = max
    )
  expect_identical(p@layers[[1]]@mark, "crossbar")
  expect_equal(values_of(p)$ymin, as.vector(tapply(d$mpg, d$cyl, min)))
  # the default stays points, or points with ranges
  expect_identical(
    (vplot(d) |> mark_summary(x = cyl, y = mpg))@layers[[1]]@mark,
    "point"
  )
  expect_identical(
    (vplot(d) |> mark_summary(x = cyl, y = mpg, fun.data = "mean_se"))@layers[[
      1
    ]]@mark,
    "pointrange"
  )
})

test_that("mark_summary(geom = ) refuses a range mark given only a point", {
  expect_error(
    vplot(mtcars) |>
      mark_summary(x = factor(cyl), y = mpg, geom = "ribbon", fun = median),
    "needs a range",
    class = "vellumplot_summary_geom"
  )
  expect_error(
    vplot(mtcars) |> mark_summary(x = factor(cyl), y = mpg, geom = "tile"),
    "`geom` must be one of"
  )
})

test_that("mark_summary() with its default and with `geom` round-trips through JSON", {
  d <- transform(mtcars, cyl = factor(cyl))
  plots <- list(
    vplot(d) |> mark_summary(x = cyl, y = mpg),
    vplot(d) |> mark_summary(x = cyl, y = mpg, geom = "line", group = 1),
    vplot(d) |> mark_summary(x = cyl, y = mpg, geom = "errorbar")
  )
  for (p in plots) {
    back <- spec_from_json(spec_to_json(p), data = d)
    expect_identical(back@layers[[1]]@mark, p@layers[[1]]@mark)
    expect_identical(spec_to_json(back), spec_to_json(p))
    expect_identical(scene_digest(back), scene_digest(p))
  }
})

test_that("mark_rect() outlines with color when a fill is given", {
  fo <- function(...) {
    p <- vplot(recs) |>
      mark_rect(xmin = start, xmax = end, ymin = 0, ymax = 1, ...)
    L <- vellumplot:::.resolve_layers(p)[[1]]
    L$n <- 3L
    vellumplot:::.fill_and_outline(L, list(), "grey35")
  }
  expect_identical(fo()$fill, rep("grey35", 3))
  expect_true(all(is.na(fo()$col)))
  both <- fo(fill = "white", color = "red")
  expect_identical(both$fill, rep("white", 3))
  expect_identical(both$col, rep("red", 3))
  # a colour alone fills, as on the other filled marks
  only <- fo(color = "red")
  expect_identical(only$fill, rep("red", 3))
  expect_true(all(is.na(only$col)))
  expect_no_error(vellum::as_vellum_scene(
    vplot(recs) |>
      mark_rect(
        xmin = start,
        xmax = end,
        ymin = 0,
        ymax = 1,
        fill = party,
        color = "black"
      ) |>
      facet_wrap(~party)
  ))
})

test_that("a literal xend / ymin trains its axis (not a style param)", {
  p <- vplot(data.frame(x = 1, y = 1)) |>
    mark_segment(x = x, y = y, xend = 5, yend = 3)
  expect_equal(layer_values(p)$xend, 5)
  sc <- vellumplot:::.build_panels(p)$scales
  expect_gte(sc$x$domain[2], 5)
})

tri <- data.frame(
  id = rep(c("a", "b"), each = 3),
  x = c(0, 1, 0.5, 2, 3, 2.5),
  y = c(0, 0, 1, 0, 0, 1)
)

test_that("mark_polygon() draws one shape per group", {
  p <- vplot(tri) |> mark_polygon(x = x, y = y, group = id)
  pr <- provenance_of(p, "polygon")
  expect_length(pr, 2L)
  expect_identical(lapply(pr, `[[`, "rows"), list(1:3, 4:6))
  # a mapped fill groups too, and keys each polygon by its rows
  q <- vplot(tri) |> mark_polygon(x = x, y = y, fill = id, data_id = id)
  expect_length(provenance_of(q, "polygon"), 2L)
  expect_setequal(unique(data_keys(q)), c("a", "b"))
  expect_no_error(vellum::as_vellum_scene(
    vplot(tri) |> mark_polygon(x = x, y = y, fill = id) |> facet_wrap(~id)
  ))
  expect_no_error(vellum::as_vellum_scene(
    vplot(tri) |> mark_polygon(x = x, y = y, group = id) |> coord_polar()
  ))
})

test_that("mark_polygon() cuts holes with subgroup", {
  sq <- data.frame(
    x = c(0, 4, 4, 0, 1, 3, 3, 1),
    y = c(0, 0, 4, 4, 1, 1, 3, 3),
    ring = rep(1:2, each = 4)
  )
  p <- vplot(sq) |> mark_polygon(x = x, y = y, subgroup = ring)
  expect_length(provenance_of(p, "polygon"), 1L) # one path, two rings
  img <- render_px(p)
  # the centre of the hole shows the panel, the frame is the dark fill
  H <- dim(img)[1]
  W <- dim(img)[2]
  mid <- img[round(H * 0.45), round(W * 0.55), 1:3]
  expect_gt(mean(mid), 0.5)
})

test_that("ring-grouped paths group their rings by path_id", {
  # `vl_path_grob(id =)` with one value per point still groups rings, but `id` is
  # now the semantic id; vellumplot must not lean on that fallback.
  local_mocked_bindings(
    .deprecated_path_id = function(env) {
      stop("vl_path_grob() got rings as `id`")
    },
    .package = "vellum"
  )
  sq <- data.frame(
    x = c(0, 4, 4, 0, 1, 3, 3, 1),
    y = c(0, 0, 4, 4, 1, 1, 3, 3),
    ring = rep(1:2, each = 4)
  )
  holed <- vplot(sq) |> mark_polygon(x = x, y = y, subgroup = ring)
  gappy <- vplot(data.frame(x = 1:5, y = c(1, 2, NA, 2, 1))) |>
    mark_area(x = x, y = y)
  venn <- vvenn(list(A = c("a", "b"), B = c("b", "c")))
  for (p in list(holed, gappy, venn)) {
    expect_no_error(suppressWarnings(vellum::as_vellum_scene(p)))
  }
})

test_that("mark_path() keeps the data order; mark_line() sorts by x", {
  d <- data.frame(x = c(3, 1, 2), y = c(1, 2, 3))
  path <- provenance_of(vplot(d) |> mark_path(x = x, y = y), "line")
  line <- provenance_of(vplot(d) |> mark_line(x = x, y = y), "line")
  expect_identical(path[[1]]$rows, 1:3)
  expect_identical(line[[1]]$rows, c(2L, 3L, 1L))
  p <- vplot(rbind(d, d)) |>
    mark_path(x = x, y = y, group = rep(1:2, each = 3))
  expect_length(provenance_of(p, "line"), 2L)
})

test_that(".curve_points() bends like grid's curveGrob()", {
  cp <- vellumplot:::.curve_points
  # curvature 1 is a half circle on the chord
  s <- cp(0, 0, 2, 0, 1)
  expect_equal(range(s$x), c(0, 2))
  expect_equal(max(abs(s$y)), 1, tolerance = 1e-3)
  # positive curvature bends to the right of the direction of travel
  expect_lt(min(cp(0, 0, 2, 0, 0.5)$y), 0)
  expect_gt(max(cp(0, 0, 2, 0, -0.5)$y), 0)
  # the sagitta is curvature x half-chord
  expect_equal(max(abs(cp(0, 0, 2, 0, 0.5)$y)), 0.5, tolerance = 1e-3)
  # angle < 90 moves the apex towards the start
  a <- cp(0, 0, 2, 0, 0.5, angle = 45)
  expect_lt(a$x[which.min(a$y)], 1)
  # zero curvature is the straight segment
  expect_identical(cp(0, 0, 2, 1, 0), list(x = c(0, 2), y = c(0, 1)))
})

test_that("mark_curve() draws one curve per row and validates its arguments", {
  d <- data.frame(x = c(1, 1), y = c(1, 3), xend = c(5, 5), yend = c(4, 1))
  p <- vplot(d) |> mark_curve(x = x, y = y, xend = xend, yend = yend)
  expect_identical(p@layers[[1]]@mark, "segment")
  expect_identical(p@layers[[1]]@stat_params$curvature, 0.5)
  pr <- provenance_of(p, "segment")
  expect_length(pr, 2L)
  expect_identical(lapply(pr, `[[`, "rows"), list(1L, 2L))
  expect_error(mark_curve(vplot(d), curvature = NA), "curvature")
  expect_error(mark_curve(vplot(d), angle = 180), "angle")
  expect_no_error(vellum::as_vellum_scene(
    vplot(d) |>
      mark_curve(x = x, y = y, xend = xend, yend = yend, color = factor(x)) |>
      coord_polar()
  ))
})

test_that("mark_spoke() matches ggplot2's geom_spoke() end points", {
  d <- data.frame(
    x = c(1, 2, 3),
    y = c(1, 2, 1),
    a = c(0, pi / 2, pi / 4),
    r = c(1, 0.5, 2)
  )
  v <- layer_values(vplot(d) |> mark_spoke(x = x, y = y, angle = a, radius = r))
  # ggplot2::layer_data(ggplot(d, aes(x, y, angle = a, radius = r)) + geom_spoke())
  expect_equal(v$xend, c(2, 2, 4.414214), tolerance = 1e-6)
  expect_equal(v$yend, c(1, 2.5, 2.414214), tolerance = 1e-6)
  expect_null(v$angle)
  # a constant radius works too
  w <- layer_values(vplot(d) |> mark_spoke(x = x, y = y, angle = a, radius = 1))
  expect_equal(w$xend, d$x + cos(d$a))
  expect_error(mark_spoke(vplot(d), x = x, y = y), "angle")
})

test_that("the new marks round-trip through the spec serializer", {
  d <- data.frame(x = c(1, 1), y = c(1, 3), xend = c(5, 5), yend = c(4, 1))
  for (p in list(
    vplot(tri) |> mark_polygon(x = x, y = y, group = id, fill = id),
    vplot(tri) |> mark_path(x = x, y = y),
    vplot(d) |>
      mark_curve(x = x, y = y, xend = xend, yend = yend, curvature = -0.3),
    vplot(d) |> mark_spoke(x = x, y = y, angle = 1, radius = 0.5),
    vplot(recs) |> mark_rect(xmin = start, xmax = end, ymin = 0, ymax = 1)
  )) {
    s <- as_spec(p)
    p2 <- from_spec(s)
    expect_identical(as_spec(p2), s)
    expect_identical(p2@layers[[1]]@stat_params, p@layers[[1]]@stat_params)
    expect_no_error(vellum::as_vellum_scene(p2))
  }
})

# Reference / summary / count marks.

d <- data.frame(x = 1:20, y = (1:20) + c(-1, 1))
pr <- data.frame(
  g = c("a", "b", "c"),
  y = c(2, 4, 3),
  lo = c(1, 3, 2),
  hi = c(3, 5, 4)
)

test_that("mark_abline draws sloped reference lines and round-trips", {
  base <- vplot(d) |> mark_point(x = x, y = y)
  expect_no_error(compile_plot(base |> mark_abline(slope = 1, intercept = 0)))
  expect_no_error(compile_plot(
    base |> mark_abline(slope = c(1, -1), intercept = 0)
  ))
  expect_no_error(from_spec(as_spec(
    base |> mark_abline(slope = 2, intercept = 1)
  )))
})

test_that("mark_function draws y = f(x) over the panel", {
  base <- vplot(d) |> mark_point(x = x, y = y)
  expect_no_error(compile_plot(base |> mark_function(fun = function(x) x)))
  expect_no_error(compile_plot(base |> mark_function(fun = sqrt, n = 51)))
  expect_error(vplot(d) |> mark_function(), "needs a .*fun")
})

test_that("mark_pointrange and mark_crossbar draw identity summaries", {
  expect_no_error(compile_plot(
    vplot(pr) |> mark_pointrange(x = g, y = y, ymin = lo, ymax = hi)
  ))
  expect_no_error(compile_plot(
    vplot(pr) |> mark_crossbar(x = g, y = y, ymin = lo, ymax = hi)
  ))
  expect_no_error(from_spec(as_spec(
    vplot(pr) |> mark_pointrange(x = g, y = y, ymin = lo, ymax = hi)
  )))
})

test_that("mark_count collapses coincident points and sizes by overlap", {
  cc <- data.frame(x = c(1, 1, 1, 2, 2), y = c(1, 1, 1, 2, 2))
  resolved <- vellumplot:::.build_panels(vplot(cc) |> mark_count(x = x, y = y))
  L <- resolved$panels[[1]]$resolved[[1]]
  # two unique points, counts 3 and 2
  expect_setequal(L$values$size, c(3, 2))
  expect_no_error(from_spec(as_spec(vplot(cc) |> mark_count(x = x, y = y))))
})

# A constant `if_true` in `condition()` is a setting, not a mapping: no
# scale, no legend, drawn at its value; a mapped `if_true` still gets its scale.

# The scene without the interactivity meta (`keys` / `meta`), which a
# selection adds to the conditioned layer only.
cc_scene <- function(p) {
  strip <- function(x) {
    if (!is.list(x)) {
      return(x)
    }
    x[c("keys", "meta")] <- NULL
    lapply(x, strip)
  }
  strip(vellum::vl_as_scene_spec(vellum::as_vellum_scene(p)))
}

cc_point_meta <- function(p) {
  m <- vellum::vl_scene_model(vellum::as_vellum_scene(p), meta = "columns")
  el <- m$elements
  keep <- !is.na(el$key) & el$mark == "point"
  list(cond = el$meta$cond[keep], cond_value = el$meta$cond_value[keep])
}

has_legend <- function(p) {
  m <- vellum::vl_scene_model(vellum::as_vellum_scene(p), meta = "columns")
  any(m$panels$name == "legend")
}

test_that("a constant alpha if_true adds no alpha legend and draws at its value", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, alpha = condition("s", 1, 0.2)) |>
    select_point("s")
  expect_false(has_legend(p))
  plain <- vplot(mtcars) |> mark_point(x = wt, y = mpg, alpha = 1)
  expect_identical(cc_scene(p), cc_scene(plain))
})

test_that("a constant alpha if_true next to a mapped colour keeps only the colour legend", {
  p <- vplot(mtcars) |>
    mark_point(
      x = wt,
      y = mpg,
      color = factor(cyl),
      alpha = condition("s", 0.6, 0.2)
    ) |>
    select_point("s")
  plain <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), alpha = 0.6)
  expect_identical(cc_scene(p), cc_scene(plain))
})

test_that("constant colour, fill and size if_true values are settings too", {
  cases <- list(
    color = list(
      vplot(mtcars) |>
        mark_point(x = wt, y = mpg, color = condition("s", "red", "grey80")),
      vplot(mtcars) |> mark_point(x = wt, y = mpg, color = "red")
    ),
    fill = list(
      vplot(mtcars) |>
        mark_bar(x = factor(cyl), fill = condition("s", "steelblue")),
      vplot(mtcars) |> mark_bar(x = factor(cyl), fill = "steelblue")
    ),
    size = list(
      vplot(mtcars) |>
        mark_point(x = wt, y = mpg, size = condition("s", 4, 1)),
      vplot(mtcars) |> mark_point(x = wt, y = mpg, size = 4)
    ),
    # a computed constant (no data column) counts as a constant
    rgb = list(
      vplot(mtcars) |>
        mark_point(x = wt, y = mpg, color = condition("s", rgb(1, 0, 0))),
      vplot(mtcars) |> mark_point(x = wt, y = mpg, color = "#FF0000")
    )
  )
  for (nm in names(cases)) {
    cnd <- cases[[nm]][[1]] |> select_point("s")
    expect_false(has_legend(cnd), label = nm)
    expect_identical(cc_scene(cnd), cc_scene(cases[[nm]][[2]]), label = nm)
  }
})

test_that("a mapped if_true still trains its scale and legend", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, alpha = condition("s", hp, 0.2)) |>
    select_point("s")
  plain <- vplot(mtcars) |> mark_point(x = wt, y = mpg, alpha = hp)
  expect_true(has_legend(p))
  expect_identical(cc_scene(p), cc_scene(plain))
  q <- vplot(mtcars) |>
    mark_point(
      x = wt,
      y = mpg,
      color = condition("s", factor(cyl), "grey80")
    ) |>
    select_point("s")
  expect_identical(
    cc_scene(q),
    cc_scene(vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl)))
  )
})

test_that("a constant if_true keeps the condition for the host", {
  d <- mtcars
  d$id <- rownames(d)
  d$af <- ifelse(d$am == 1, 0.1, 0.5)
  p <- vplot(d) |>
    mark_point(x = wt, y = mpg, data_id = id, alpha = condition("s", 1, af)) |>
    select_point("s")
  im <- interaction_model(p)
  expect_length(im$conditions, 1L)
  expect_identical(im$conditions[[1]]$aes, "alpha")
  expect_identical(im$conditions[[1]]$tag, "s:alpha")
  meta <- cc_point_meta(p)
  expect_true(all(vapply(meta$cond, identical, logical(1), "s:alpha")))
  # the per-row if_false numbers are carried as they are
  expect_equal(
    vapply(meta$cond_value, function(e) e[["s:alpha"]], numeric(1)),
    d$af
  )
  # a constant if_false on a constant if_true is the plot-level value
  q <- vplot(d) |>
    mark_point(x = wt, y = mpg, data_id = id, alpha = condition("s", 1, 0.2)) |>
    select_point("s")
  expect_equal(interaction_model(q)$conditions[[1]]$if_false, 0.2)
})

test_that("a constant if_true survives a spec round trip", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, alpha = condition("s", 1, 0.2)) |>
    select_point("s")
  # (a declared selection is not serializable yet: round-trip the layer)
  p@selections <- list()
  q <- spec_from_json(spec_to_json(p), data = mtcars)
  expect_false(has_legend(q))
  expect_identical(cc_scene(q), cc_scene(p))
})

# A bare symbol in a mark argument that is not a column of the layer's
# data and holds a single value is a setting (like the literal it holds), not a
# mapping: no scale, no legend. A non-column symbol holding a longer vector
# still maps; `I(x)` forces a setting, `.env$x` forces a mapping.

color_scale <- function(p) vellumplot:::.build_panels(p)$scales$color

test_that("a single-value R variable is a setting, not a mapping", {
  ink <- "#aa3311"
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = ink)
  expect_null(color_scale(p))
  expect_false(has_legend(p))
  # drawn in that colour, as the literal would be
  lit <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = "#aa3311")
  expect_identical(
    vellum::vl_scene_raster(vellum::as_vellum_scene(p)),
    vellum::vl_scene_raster(vellum::as_vellum_scene(lit))
  )
  # numbers too: size / alpha / linewidth
  big <- 3
  half <- 0.5
  q <- vplot(mtcars) |> mark_point(x = wt, y = mpg, size = big, alpha = half)
  b <- vellumplot:::.build_panels(q)
  expect_null(b$scales$size)
  expect_null(b$scales$alpha)
})

test_that("a column wins over an R variable of the same name", {
  cyl <- "red"
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = cyl)
  expect_false(is.null(color_scale(p)))
  expect_true(has_legend(p))
})

test_that("a longer R vector still maps", {
  grp <- rep(c("a", "b"), 16)
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = grp)
  expect_identical(color_scale(p)$levels, c("a", "b"))
})

test_that("the column check uses the layer's own data", {
  ink <- "#112233"
  extra <- data.frame(u = 1:3, v = 3:1)
  # `ink` is a column of the plot data but not of the layer's own data
  d <- transform(mtcars, ink = factor(cyl))
  p <- vplot(d) |>
    mark_point(x = wt, y = mpg, color = ink) |>
    mark_line(x = u, y = v, color = ink, data = extra)
  b <- vellumplot:::.build_panels(p)
  # the point layer maps the column; the line layer takes the constant
  expect_identical(b$scales$color$levels, c("4", "6", "8"))
  L2 <- b$panels[[1]]$resolved[[2]]
  expect_identical(L2$params$color, "#112233")
})

test_that("I() forces a setting and .env$ forces a mapping", {
  ink <- "Observed"
  set <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = I("#aa3311"))
  expect_null(color_scale(set))
  mapped <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = .env$ink)
  sc <- color_scale(mapped)
  expect_identical(sc$levels, "Observed")
  expect_identical(sc$name, "ink") # the pronoun is left out of the title
  expect_true(has_legend(mapped))
  # `!!` injects the value: a setting, as before
  col <- "#aa3311"
  expect_null(color_scale(
    vplot(mtcars) |> mark_point(x = wt, y = mpg, color = !!col)
  ))
})

test_that("a condition() whose if_true is a single-value variable is a setting", {
  ink <- "#aa3311"
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = condition("pick", ink, "grey80")) |>
    add_selection(select_point("pick"))
  expect_null(color_scale(p))
  expect_false(has_legend(p))
})

test_that("faceted and graph layers settle per layer", {
  ink <- "#aa3311"
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = ink) |>
    facet_wrap(~am)
  expect_false(has_legend(p))
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(5)
  ec <- "#336699"
  gp <- vgraph(g) |> mark_edges(edge_color = ec) |> mark_nodes()
  expect_null(vellumplot:::.build_panels(gp)$scales$edge_color)
})

test_that("an animation keeps the setting in every frame", {
  ink <- "#aa3311"
  d <- data.frame(
    s = rep(c("A", "B"), each = 3),
    x = c(1, 2, 3, 3, 2, 1),
    y = 1:3
  )
  a <- suppressWarnings(animate(
    vplot(d, width = 3, height = 2, dpi = 50) |>
      mark_point(x = x, y = y, color = ink, size = 3) |>
      transition_states(s, wrap = FALSE, state_length = 0),
    nframes = 5
  ))
  expect_false("legend" %in% vellum::vl_node_names(a@scenes[[1]]))
  # a mid-transition frame draws its points in the constant colour
  skip_if_not_installed("png")
  dir <- local_tempfile()
  dir.create(dir)
  vellumplot:::.anim_render(a, dir, "frames")
  fr <- png::readPNG(sort(list.files(dir, full.names = TRUE))[[3]])
  expect_gt(count_near(fr, c(0xaa, 0x33, 0x11) / 255, tol = 0.05), 10)
})

test_that("a spec round trip keeps the constant's value", {
  p <- local({
    ink <- "#aa3311"
    vplot(mtcars) |> mark_point(x = wt, y = mpg, color = ink)
  })
  ir <- as_spec(p)
  expect_identical(ir$layers[[1]]$params$color, "#aa3311")
  expect_null(ir$layers[[1]]$encoding$color)
  back <- from_spec(ir, data = mtcars)
  expect_null(color_scale(back))
  vl <- spec_to_vegalite(p)
  expect_identical(vl$encoding$color$value, "#aa3311")
})

# mark_pie() / mark_donut(): stacked-bar + coord_polar(theta = "y") shortcuts,
# plus area/ribbon densification under polar.

df <- data.frame(part = c("a", "b", "c", "d"), n = c(3, 5, 2, 4))

test_that("mark_pie appends a stacked bar and sets a polar coord", {
  p <- vplot(df) |> mark_pie(value = n, fill = part)
  expect_length(p@layers, 1)
  L <- p@layers[[1]]
  expect_identical(L@mark, "bar")
  expect_identical(L@position, "stack")
  # value -> y, a constant single-band x, fill mapped
  expect_true("y" %in% names(L@encoding))
  expect_true("x" %in% names(L@encoding))
  expect_true("fill" %in% names(L@encoding))
  expect_identical(p@coord@kind, "polar")
  expect_identical(p@coord@theta, "y")
  expect_equal(p@coord@rmin, 0)
})

test_that("mark_donut sets the inner-hole radius", {
  p <- vplot(df) |> mark_donut(value = n, fill = part, inner_radius = 0.6)
  expect_identical(p@coord@kind, "polar")
  expect_equal(p@coord@rmin, 0.6)
  expect_error(vplot(df) |> mark_donut(value = n, inner_radius = 1.5))
})

test_that("mark_pie and mark_donut without a value abort naming `value`", {
  expect_snapshot(error = TRUE, {
    vplot(mtcars) |> mark_pie(fill = factor(cyl))
  })
  expect_snapshot(error = TRUE, {
    vplot(mtcars) |> mark_donut(value = NULL, fill = factor(cyl))
  })
  expect_error(
    vplot(mtcars) |> mark_pie(value = NULL, fill = factor(cyl)),
    class = "rlang_error",
    regexp = "value"
  )
})

test_that("mark_pie errors on a conflicting non-polar coord", {
  expect_error(
    vplot(df) |> coord_cartesian() |> mark_pie(value = n, fill = part),
    "polar"
  )
})

test_that("mark_pie keeps an existing polar coord (e.g. start/direction)", {
  p <- vplot(df) |>
    coord_polar(theta = "y", direction = -1) |>
    mark_pie(value = n, fill = part)
  expect_equal(p@coord@direction, -1)
})

test_that("mark_pie renders slices in the matching fills", {
  p <- vplot(df) |> mark_pie(value = n, fill = part)
  img <- render_px(p)
  pal <- vellumplot:::.qual_palette(4)
  hex2rgb <- function(h) grDevices::col2rgb(h)[, 1] / 255
  for (i in seq_len(4)) {
    expect_gt(count_near(img, hex2rgb(pal[i])), 300)
  }
})

test_that("mark_donut leaves an un-filled hole at the centre", {
  # the innermost radius is empty: far fewer slice-fill pixels in a central box
  # than the equivalent pie.
  pie <- vplot(df) |> mark_pie(value = n, fill = part)
  donut <- vplot(df) |> mark_donut(value = n, fill = part, inner_radius = 0.6)
  box <- function(img) {
    H <- dim(img)[1]
    W <- dim(img)[2]
    img[
      seq(floor(0.45 * H), ceiling(0.55 * H)),
      seq(floor(0.3 * W), ceiling(0.5 * W)),
      1:3,
      drop = FALSE
    ]
  }
  pal <- vellumplot:::.qual_palette(4)
  hex2rgb <- function(h) grDevices::col2rgb(h)[, 1] / 255
  fillpx <- function(sub) {
    sum(vapply(
      seq_len(4),
      function(i) {
        rgb <- hex2rgb(pal[i])
        sum(
          abs(sub[,, 1] - rgb[1]) < 0.06 &
            abs(sub[,, 2] - rgb[2]) < 0.06 &
            abs(sub[,, 3] - rgb[3]) < 0.06
        )
      },
      numeric(1)
    ))
  }
  expect_lt(fillpx(box(render_px(donut))), fillpx(box(render_px(pie))))
})

test_that("polar area and ribbon render (densified bands)", {
  set.seed(1)
  d2 <- data.frame(a = 0:11, lo = runif(12, 1, 2))
  d2$hi <- d2$lo + runif(12, 2, 3)
  expect_no_error(render_px(
    vplot(d2) |>
      mark_ribbon(x = a, ymin = lo, ymax = hi) |>
      coord_polar(theta = "x")
  ))
  expect_no_error(render_px(
    vplot(d2) |> mark_area(x = a, y = hi) |> coord_polar(theta = "x")
  ))
})

# mark_bar() + discrete position scale, size scale + size legend,
# and stacked legends.

bar_df <- data.frame(
  cat = factor(c("a", "b", "c")),
  val = c(3, 1, 2)
)

test_that("mark_bar() appends a bar layer", {
  p <- vplot(bar_df) |> mark_bar(x = cat, y = val)
  expect_length(p@layers, 1)
  expect_identical(p@layers[[1]]@mark, "bar")
})

test_that("mark_datashade validates `how` at construction", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_error(mark_datashade(p, x = wt, y = mpg, how = "bogus"))
  expect_no_error(mark_datashade(p, x = wt, y = mpg, how = "log"))
})

d <- data.frame(x = 1:10, y = 1:10, g = rep(c("a", "b"), 5))

test_that("mark_rug validates sides and a rolling window validates k", {
  expect_error(vplot(d) |> mark_rug(x = x, sides = "z"), "must be a string")
  expect_no_error(vplot(d) |> mark_rug(x = x, sides = "tblr"))
  expect_error(
    vplot(d) |> mark_line(x = x, y = y, window = list(op = "mean", k = -3)),
    "positive integer"
  )
})

# --- a computed-constant if_false is carried; a column is not ---------------

conds <- function(p) interaction_model(p)$conditions

test_that("a negative-literal / computed-constant if_false is a constant", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = condition("s", factor(cyl), -0.5)) |>
    select_point("s")
  expect_equal(conds(p)[[1]]$if_false, -0.5)

  p2 <- vplot(mtcars) |>
    mark_point(
      x = wt,
      y = mpg,
      color = condition("s", factor(cyl), grey(0.5))
    ) |>
    select_point("s")
  expect_equal(conds(p2)[[1]]$if_false, grey(0.5))
})

test_that("a per-row column if_false is NOT treated as a constant", {
  d <- data.frame(x = 1:4, y = 1:4, g = c("a", "b", "a", "b"), col = "grey")
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = condition("s", g, col)) |>
    select_point("s")
  expect_null(conds(p)[[1]]$if_false)
})

test_that("an unnamed argument in a mark's dots errors naming the mark and its position", {
  expect_snapshot(error = TRUE, {
    vplot(mtcars) |> mark_point(x = wt, y = mpg, 3)
    vplot(mtcars) |> mark_line(wt, mpg)
  })
  expect_error(
    vplot(mtcars) |> mark_smooth(x = wt, y = mpg, "lm"),
    class = "rlang_error",
    regexp = "`...` of `mark_smooth()` must be named",
    fixed = TRUE
  )
  # marks built on another constructor name themselves, and a mark that
  # rewrites its dots checks them first
  d <- data.frame(x = 1:5, y = 1:5)
  named <- function(fn) paste0("`...` of `", fn, "()` must be named")
  expect_error(
    vplot(d) |> mark_spoke(x = x, y = y, angle = 1, radius = 0.1, 3),
    named("mark_spoke"),
    fixed = TRUE
  )
  expect_error(
    vplot(d) |> mark_density_2d(x = x, y = y, 3),
    named("mark_density_2d"),
    fixed = TRUE
  )
  expect_error(
    vplot(d) |> mark_density_2d_filled(x = x, y = y, 3),
    named("mark_density_2d_filled"),
    fixed = TRUE
  )
  expect_error(
    vplot(d) |> mark_raincloud(x, y, 3),
    named("mark_raincloud"),
    fixed = TRUE
  )
  # a pie counts the arguments of its own `...`, after `value` and `fill`
  expect_error(
    vplot(mtcars) |> mark_pie(mpg, factor(cyl), 3),
    "position 1 (`3`)",
    fixed = TRUE
  )
})

test_that("an argument no mark reads is ignored with ggplot2's warning", {
  expect_warning(
    p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, colr = cyl),
    "Ignoring unknown aesthetics: colr",
    class = "vellumplot_unknown_args"
  )
  expect_named(p@layers[[1]]@encoding, c("x", "y"))
  expect_warning(
    p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, stroke = 2),
    "Ignoring unknown parameters: `stroke`",
    fixed = TRUE
  )
  expect_null(p@layers[[1]]@params$stroke)
  # valid pass-through arguments stay silent, in either spelling
  expect_no_warning(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, colour = cyl, alpha = 0.5, group = 1) |>
      mark_text(x = wt, y = mpg, label = cyl, hjust = 0, family = "serif") |>
      mark_histogram(x = mpg, weight = cyl) |>
      mark_segment(x = wt, y = mpg, xend = wt, yend = 0, tooltip = cyl)
  )
  # ggplot2's `stat = "identity"` is what a bar with a `y` does already
  expect_no_warning(
    vplot(mtcars) |> mark_bar(x = factor(cyl), y = mpg, stat = "identity")
  )
  expect_no_warning(vplot(mtcars) |> mark_bar(x = factor(cyl), stat = "count"))
  # each mark's own stat, by its vellumplot or ggplot2 name
  expect_no_warning(
    vplot(mtcars) |>
      mark_histogram(x = mpg, stat = "bin") |>
      mark_density(x = mpg, stat = "density") |>
      mark_hex(x = wt, y = mpg, stat = "binhex") |>
      mark_violin(x = factor(cyl), y = mpg, stat = "ydensity")
  )
  # ggplot2-only layer arguments warn with a hint
  w <- collect_warnings(
    vplot(mtcars) |> mark_point(x = wt, y = mpg, na.rm = TRUE)
  )
  expect_match(w, "unknown parameters: `na.rm`", fixed = TRUE)
  expect_match(w, "reports missing values itself", fixed = TRUE)
  # a count of a bar given both positions has nothing to count along
  expect_error(
    vplot(mtcars) |> mark_bar(x = factor(cyl), y = mpg, stat = "count"),
    "counts rows along one position",
    class = "vellumplot_stat_mark"
  )
})

test_that("a British `colour =` keeps mark_count()'s size default", {
  p <- vplot(mtcars) |> mark_count(x = cyl, y = gear, colour = "red")
  L <- p@layers[[1]]
  expect_true(L@encoding[["size"]]@after)
})

test_that("a text nudge is one value or one per row", {
  p <- vplot(mtcars)
  expect_error(
    mark_text(p, x = wt, y = mpg, label = cyl, nudge_x = c(1, 2, 3)),
    "`nudge_x` must be length 1 or the number of rows \\(32\\), not 3"
  )
  expect_error(
    mark_label(p, x = wt, y = mpg, label = cyl, nudge_y = 1:2),
    "`nudge_y`"
  )
  q <- mark_text(p, x = wt, y = mpg, label = cyl, nudge_x = seq_len(32) / 10)
  expect_no_error(vellum::as_vellum_scene(q))
})

test_that("a per-row text nudge stays with its rows in animation states, pages and reveals", {
  labs <- paste0("L", 1:6)
  d <- data.frame(
    x = 1:6,
    y = 1:6,
    g = c("u", "u", "v", "v", "u", "v"),
    t = c(3, 1, 2, 6, 5, 4),
    lab = labs
  )
  nudge <- c(0, 2, 4, 6, 8, 10)
  label_y <- function(s) {
    nd <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
    tx <- nd[nd$kind == "text" & nd$label %in% labs, ]
    tx <- tx[!duplicated(tx$label), ]
    stats::setNames(tx$y0, tx$label)
  }
  # the mm each drawn label moved up, against the same scene un-nudged
  moved <- function(plain, nudged) {
    a <- label_y(plain)
    b <- label_y(nudged)
    round((a[names(b)] - b) / 96 * 25.4, 6)
  }
  text <- function(p, n) mark_text(p, x = x, y = y, label = lab, nudge_y = n)
  want <- stats::setNames(nudge, labs)
  states <- function(n) {
    animate(text(vplot(d), n) |> transition_states(g), nframes = 4)@scenes
  }
  s1 <- states(nudge)
  s0 <- states(0)
  for (k in seq_along(s1)) {
    m <- moved(s0[[k]], s1[[k]])
    expect_equal(m, want[names(m)])
  }
  pages <- function(n) .facet_split(text(vplot(d) |> facet_wrap(~g), n))
  p1 <- pages(nudge)
  p0 <- pages(0)
  for (k in seq_along(p1)) {
    m <- moved(
      vellum::as_vellum_scene(p0[[k]]),
      vellum::as_vellum_scene(p1[[k]])
    )
    expect_equal(m, want[names(m)])
  }
  # rows revealed out of data order
  reveal <- function(n) {
    animate(text(vplot(d), n) |> transition_reveal(t), nframes = 3)@scenes
  }
  r1 <- reveal(nudge)
  r0 <- reveal(0)
  m <- moved(r0[[2]], r1[[2]])
  expect_identical(sort(names(m)), c("L1", "L2", "L3"))
  expect_equal(m, want[names(m)])
})

test_that("a per-row nudge's hidden column stays out of provenance, summaries and Vega-Lite data", {
  d <- data.frame(x = 1:6, y = 1:6, lab = paste0("L", 1:6))
  p <- vplot(d) |>
    mark_text(x = x, y = y, label = lab, nudge_y = c(0, 2, 4, 6, 8, 10))
  pl <- provenance_payload(p, values = TRUE)
  expect_identical(unlist(pl$fields), names(d))
  expect_identical(unlist(pl$sources$plot$fields), names(d))
  expect_identical(names(pl$data[[1]]), names(d))
  out <- cli::cli_fmt(summary(p))
  expect_match(out, "6x3 (3 columns)", fixed = TRUE, all = FALSE)
  expect_match(paste(out, collapse = " "), "nudge_y = 0, 2, 4, 6, 8, 10")
  expect_no_match(paste(out, collapse = " "), "vellumplot_nudge")
  expect_identical(names(spec_to_vegalite(p)$data$values[[1]]), names(d))
  # an untrusted spec may name only a hidden nudge column
  json <- spec_to_json(p)
  bad <- gsub(
    '"nudge_y_col": ".vellumplot_nudge_y_1"',
    '"nudge_y_col": "lab"',
    json,
    fixed = TRUE
  )
  expect_false(identical(bad, json))
  expect_error(spec_from_json(bad), "hidden nudge column")
})

test_that("an aesthetic a mark does not draw warns and trains no scale", {
  d <- mtcars
  cases <- list(
    linetype = function() {
      vplot(d) |> mark_point(x = wt, y = mpg, linetype = factor(cyl))
    },
    shape = function() {
      vplot(d) |> mark_bar(x = factor(cyl), shape = factor(gear))
    },
    fill = function() {
      vplot(d) |> mark_text(x = wt, y = mpg, label = cyl, fill = factor(cyl))
    },
    size = function() {
      vplot(d) |> mark_tile(x = factor(cyl), y = factor(gear), size = hp)
    }
  )
  for (aes in names(cases)) {
    expect_warning(
      p <- cases[[aes]](),
      paste0("Ignoring unknown aesthetics: ", aes),
      class = "vellumplot_unknown_args"
    )
    # kept in the layer, as ggplot2 keeps it, but trains no scale
    expect_true(aes %in% names(p@layers[[1]]@encoding))
    expect_null(.build_panels(p)$scales[[aes]])
  }
  # a constant one is an unknown parameter, as in ggplot2
  expect_warning(
    vplot(d) |> mark_text(x = wt, y = mpg, label = cyl, fill = "red"),
    "Ignoring unknown parameters"
  )
})

test_that("the aesthetics a mark draws, ggplot2's and vellumplot's own, are kept", {
  d <- mtcars
  expect_no_warning(
    vplot(d) |>
      mark_bar(x = factor(cyl), fill = factor(gear), pattern = factor(am))
  )
  expect_no_warning(
    vplot(d) |> mark_boxplot(x = factor(cyl), y = mpg, size = 2, shape = 1)
  )
  expect_no_warning(
    vplot(d) |> mark_label(x = wt, y = mpg, label = cyl, fill = factor(cyl))
  )
  expect_no_warning(
    vplot(d) |> mark_line(x = wt, y = mpg, linetype = factor(am))
  )
})

test_that("an aesthetic a mark does not draw still groups its rows, as in ggplot2", {
  expect_warning(
    p <- vplot(mtcars) |> mark_line(x = wt, y = mpg, shape = factor(cyl)),
    "Ignoring unknown aesthetics: shape"
  )
  L <- .resolve_layers(p)[[1]]
  expect_length(unique(.group_key(L)), 3L)
})

test_that("a constant alpha outside [0, 1] aborts when the layer is added", {
  for (a in list(-1, -0.5, 2)) {
    expect_error(
      vplot(mtcars) |> mark_bar(x = factor(cyl), alpha = !!a),
      "alpha`\\s+must\\s+be\\s+a\\s+number\\s+in\\s+\\[0,\\s+1\\]"
    )
  }
  # written as literals, as a user types them
  expect_error(
    vplot(mtcars) |> mark_bar(x = factor(cyl), alpha = -1),
    "must\\s+be\\s+a\\s+number",
    class = "rlang_error"
  )
  expect_error(
    vplot(mtcars) |> mark_tile(x = cyl, y = gear, alpha = -1),
    "must\\s+be\\s+a\\s+number"
  )
  expect_error(
    vplot(mtcars) |> mark_tile(x = cyl, y = gear, alpha = "a"),
    "must\\s+be\\s+a\\s+number"
  )
  # the ends and NA (the mark's default) are opacities
  expect_no_error(vplot(mtcars) |> mark_bar(x = factor(cyl), alpha = 0))
  expect_no_error(vplot(mtcars) |> mark_bar(x = factor(cyl), alpha = NA))
  expect_no_error(vplot(mtcars) |> mark_tile(x = cyl, y = gear, alpha = 1))
})

test_that("a negative number is a constant setting, as a positive one is", {
  p <- vplot(mtcars) |>
    mark_text(x = wt, y = mpg, label = cyl, hjust = -0.2, angle = -45)
  L <- p@layers[[1]]
  expect_identical(L@params$hjust, -0.2)
  expect_identical(L@params$angle, -45)
  expect_false(any(c("hjust", "angle") %in% names(L@encoding)))
  # a negative position stays a coordinate, as `y = 0` does
  L <- (vplot(mtcars) |> mark_point(x = wt, y = -1))@layers[[1]]
  expect_true("y" %in% names(L@encoding))
})
