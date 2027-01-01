# An area or ribbon splits into runs at a missing value and leaves a gap there,
# as a line does, rather than dipping to the baseline (stacked) or joining
# across it with a malformed polygon (identity, ribbon). Each series stays one
# element: a polygon, or a path with one sub-path per run. The missing rows
# count once in the "Removed n rows" warning.

# The provenance rows of each `mark` element (one per series).
band_rows <- function(p, mark) {
  prov <- suppressWarnings(plot_provenance(p))
  recs <- Filter(function(e) e$mark == mark && e$kind == "mark", prov)
  lapply(recs, function(e) sort(e$rows))
}

# The fill elements of the scene: per polygon or path, its number of runs
# (sub-paths) and its vertex count.
band_shapes <- function(p) {
  s <- vellum::vl_as_scene_spec(suppressWarnings(vellum::as_vellum_scene(p)))
  val <- function(x) if (is.list(x) && !is.null(x$v)) x$v else x
  out <- list()
  walk <- function(node) {
    if (identical(node$class, "grob_polygon")) {
      out[[length(out) + 1L]] <<- c(
        runs = 1,
        n = length(unlist(val(node$x$value)))
      )
    } else if (identical(node$class, "grob_path")) {
      nper <- unlist(val(node$nper))
      out[[length(out) + 1L]] <<- c(runs = length(nper), n = sum(nper))
    }
    for (ch in node) {
      if (is.list(ch)) walk(ch)
    }
  }
  walk(s$root)
  do.call(rbind, out)
}

d1 <- data.frame(x = 1:7, y = c(1, 2, 3, NA, 3, 4, 2))

test_that("a stacked area leaves a gap at a missing height", {
  p <- vplot(d1) |> mark_area(x = x, y = y)
  # one element, two runs: 1:3 and 5:7 (each closed down to the baseline)
  expect_identical(band_rows(p, "area"), list(c(1:3, 5:7)))
  expect_equal(unname(band_shapes(p)[, "runs"]), 2)
  expect_warning(
    vellum::as_vellum_scene(p),
    "Removed 1 row containing missing values or values outside the scale range (layer 1, `mark_area()`)",
    fixed = TRUE
  )
})

test_that("an identity area and a ribbon leave a gap too", {
  p <- vplot(d1) |> mark_area(x = x, y = y, position = "identity")
  expect_identical(band_rows(p, "area"), list(c(1:3, 5:7)))
  expect_equal(unname(band_shapes(p)[, "runs"]), 2)
  r <- vplot(d1) |> mark_ribbon(x = x, ymin = 0, ymax = y)
  expect_identical(band_rows(r, "ribbon"), list(c(1:3, 5:7)))
  expect_warning(
    vellum::as_vellum_scene(r),
    "Removed 1 row containing missing values or values outside the scale range (layer 1, `mark_ribbon()`)",
    fixed = TRUE
  )
  # A missing lower bound breaks a ribbon the same way.
  d2 <- data.frame(x = 1:6, lo = c(0, 0, NA, 0, 0, 0), hi = 2)
  r2 <- vplot(d2) |> mark_ribbon(x = x, ymin = lo, ymax = hi)
  expect_identical(band_rows(r2, "ribbon"), list(c(1:2, 4:6)))
  expect_equal(unname(band_shapes(r2)[, "runs"]), 2)
})

test_that("an outlined area strokes one broken line per series", {
  p <- vplot(d1) |> mark_area(x = x, y = y, fill = "grey", color = "black")
  prov <- suppressWarnings(plot_provenance(p))
  expect_length(Filter(function(e) e$mark == "area", prov), 2L) # fill + line
})

stack_values <- function(p) {
  L <- suppressWarnings(vellumplot:::.resolve_layers(p))[[1]]
  data.frame(
    x = L$values$x,
    g = as.character(L$values$fill),
    ymin = L$values$ymin,
    ymax = L$values$ymax
  )
}

test_that("a missing height is interpolated as the baseline of the groups above", {
  # "a" is stacked on top of "b" (the last level is at the bottom).
  d <- data.frame(
    x = rep(1:5, 2),
    y = c(1, 2, NA, 2, 1, 1, 2, 3, 2, 1),
    g = rep(c("a", "b"), each = 5)
  )
  v <- stack_values(vplot(d) |> mark_area(x = x, y = y, fill = g))
  # The gappy top group is not drawn at x = 3; "b" below is untouched.
  expect_true(is.na(v$ymax[v$g == "a" & v$x == 3]))
  expect_equal(v$ymax[v$g == "b"], c(1, 2, 3, 2, 1))
  # Now the lower group has the gap: "a" keeps its place on b's height
  # interpolated between its neighbours (2 and 4) instead of dropping to the
  # axis.
  d$y <- c(1, 2, 3, 2, 1, 1, 2, NA, 4, 1)
  v <- stack_values(vplot(d) |> mark_area(x = x, y = y, fill = g))
  expect_true(is.na(v$ymax[v$g == "b" & v$x == 3]))
  expect_equal(v$ymin[v$g == "a" & v$x == 3], 3) # b: (2 + 4) / 2
  expect_equal(v$ymax[v$g == "a" & v$x == 3], 6)
  # Under fill the interpolated height is part of the total: no spike to 100%.
  v <- stack_values(
    vplot(d) |> mark_area(x = x, y = y, fill = g, position = "fill")
  )
  expect_equal(v$ymin[v$g == "a" & v$x == 3], 0.5)
  expect_equal(v$ymax[v$g == "a" & v$x == 3], 1)
  # Only the gappy group breaks.
  rows <- band_rows(vplot(d) |> mark_area(x = x, y = y, fill = g), "area")
  expect_length(rows, 2L)
})

test_that("a missing height at a series end breaks the groups above it", {
  # No neighbour to interpolate from, so the stack above is unknown there.
  d <- data.frame(
    x = rep(1:4, 2),
    y = c(1, 1, 1, 1, NA, 2, 2, 2),
    g = rep(c("a", "b"), each = 4)
  )
  v <- stack_values(vplot(d) |> mark_area(x = x, y = y, fill = g))
  expect_true(is.na(v$ymax[v$g == "b" & v$x == 1]))
  expect_true(is.na(v$ymax[v$g == "a" & v$x == 1]))
  expect_equal(v$ymin[v$g == "a" & v$x == 2], 2)
  # Only "b"'s own row is missing data; "a" breaks without a warning row.
  rep <- spec_diagnose(vplot(d) |> mark_area(x = x, y = y, fill = g))$report
  expect_identical(rep$missing, 1L)
})

test_that("interpolating groups onto a shared x grid never fills the gap", {
  d3 <- data.frame(
    x = c(1:5, 1.5, 2.5, 3.5, 4.5),
    y = c(1, 2, NA, 2, 1, 1, 1, 1, 1),
    g = rep(c("a", "b"), c(5, 4))
  )
  L3 <- suppressWarnings(vellumplot:::.resolve_layers(
    vplot(d3) |> mark_area(x = x, y = y, fill = g)
  ))[[1]]
  a3 <- as.character(L3$values$fill) == "a" & !is.na(L3$values$ymax)
  expect_false(any(L3$values$x[a3] > 2 & L3$values$x[a3] < 4))
})

test_that("an infinite height is not a gap and not a missing row", {
  d <- data.frame(x = 1:5, y = c(1, 2, Inf, 2, 1))
  p <- vplot(d) |> mark_area(x = x, y = y, position = "identity")
  expect_identical(spec_diagnose(p)$report$missing, 0L)
  expect_identical(band_rows(p, "area"), list(1:5))
})

test_that("the missing rows count once in spec_diagnose() and the warning", {
  p <- vplot(d1) |> mark_area(x = x, y = y)
  rep <- spec_diagnose(p)$report
  expect_identical(rep$missing[rep$layer == 1L], 1L)
  w <- collect_warnings(vellum::as_vellum_scene(p))
  expect_length(grep("Removed", w), 1L)
})

test_that("an area without missing values is one polygon, as before", {
  p <- vplot(data.frame(x = 1:4, y = 1:4)) |> mark_area(x = x, y = y)
  expect_identical(band_rows(p, "area"), list(1:4))
  expect_equal(unname(band_shapes(p)[, "runs"]), 1)
  expect_no_warning(vellum::as_vellum_scene(p))
})

test_that("an animated area keeps one element when a state has a gap", {
  # Before, the gap split the series into two polygons: mid-transition the
  # whole area morphed into its first run (its corners lifting off the
  # baseline) and the second run faded in as a new element.
  d <- data.frame(
    x = rep(1:7, 2),
    y = c(1, 2, 3, 3, 3, 4, 2, 1, 2, 3, NA, 3, 4, 2),
    s = rep(c("s1", "s2"), each = 7)
  )
  p <- vplot(d, width = 3, height = 2, dpi = 50) |>
    mark_area(x = x, y = y) |>
    transition_states(s, wrap = FALSE)
  a <- suppressWarnings(animate(p, nframes = 6))
  pr <- vellum::vl_tween_pairing(a@scenes)
  expect_identical(pr$entered, 0L)
  expect_identical(pr$exited, 0L)
  # The area switches whole at the midpoint: a frame before it is the first
  # keyframe's picture, one after it the second's.
  px <- function(frac) {
    vellum:::.tween_frame(a@scenes[[1]], a@scenes[[2]], frac)$rgba()
  }
  expect_identical(px(0.4), px(0))
  expect_identical(px(0.6), px(1))
  expect_false(identical(px(0), px(1)))
})

# A ribbon over `y` from `xmin` to `xmax` is a horizontal band, with the same
# gaps at missing values.
test_that("a ribbon with xmin/xmax and no ymin/ymax is horizontal", {
  dh <- data.frame(y = 1:7, lo = 0, hi = c(1, 2, 3, NA, 3, 4, 2))
  p <- vplot(dh) |> mark_ribbon(y = y, xmin = lo, xmax = hi)
  expect_warning(
    vellum::as_vellum_scene(p),
    "Removed 1 row containing missing values or values outside the scale range (layer 1, `mark_ribbon()`)",
    fixed = TRUE
  )
  expect_identical(band_rows(p, "ribbon"), list(c(1:3, 5:7)))
  expect_equal(unname(band_shapes(p)[, "runs"]), 2)
  # Without the gap, the band is the vertical ribbon of the swapped data
  # turned on its side: the same polygon with x and y exchanged.
  dv <- data.frame(y = 1:4, lo = c(0, 1, 0, 1), hi = c(2, 3, 3, 2))
  h <- vplot(dv) |> mark_ribbon(y = y, xmin = lo, xmax = hi)
  v <- vplot(dv) |> mark_ribbon(x = y, ymin = lo, ymax = hi)
  poly <- function(p) {
    s <- vellum::vl_as_scene_spec(vellum::as_vellum_scene(p))
    val <- function(x) if (is.list(x) && !is.null(x$v)) x$v else x
    out <- NULL
    walk <- function(node) {
      if (identical(node$class, "grob_polygon")) {
        out <<- list(
          x = unlist(val(node$x$value)),
          y = unlist(val(node$y$value))
        )
      }
      for (ch in node) {
        if (is.list(ch)) walk(ch)
      }
    }
    walk(s$root)
    out
  }
  ph <- poly(h)
  pv <- poly(v)
  expect_length(ph$x, 8L)
  expect_equal(ph$x, pv$y)
  expect_equal(ph$y, pv$x)
  # Grouped horizontal ribbons draw one band per group.
  dg <- rbind(
    transform(dv, g = "a"),
    transform(dv, lo = lo + 4, hi = hi + 4, g = "b")
  )
  g <- vplot(dg) |> mark_ribbon(y = y, xmin = lo, xmax = hi, fill = g)
  expect_identical(band_rows(g, "ribbon"), list(1:4, 5:8))
})

# A line, path or step with a missing value leaves a gap and counts
# the row in the "Removed n rows" warning, as spec_diagnose() reports it.
test_that("lines, paths and steps count their gap rows in the warning", {
  for (mk in list(mark_line, mark_path, mark_step)) {
    p <- vplot(d1) |> mk(x = x, y = y)
    rep <- spec_diagnose(p)$report
    expect_identical(rep$missing[rep$layer == 1L], 1L)
    w <- collect_warnings(vellum::as_vellum_scene(p))
    expect_length(grep("Removed 1 row containing missing values", w), 1L)
  }
  # A line with no missing value gives no warning.
  expect_no_warning(vellum::as_vellum_scene(
    vplot(data.frame(x = 1:3, y = 1:3)) |> mark_line(x = x, y = y)
  ))
})

test_that("a ribbon checks its ranges and titles a horizontal x axis", {
  dv <- data.frame(y = 1:4, lo = c(0, 1, 0, 1), hi = c(2, 3, 3, 2))
  b <- vplot(dv)
  expect_error(
    b |> mark_ribbon(y = y, xmin = lo, xmax = hi, ymin = lo, ymax = hi),
    "takes one range"
  )
  expect_error(b |> mark_ribbon(y = y, xmin = lo), "needs both")
  expect_error(b |> mark_ribbon(x = y, ymax = hi), "needs both")
  expect_error(b |> mark_ribbon(x = y, y = hi), "needs a range")
  expect_error(
    b |> mark_ribbon(y = y, xmin = lo, xmax = hi, orientation = "x"),
    "doesn't match"
  )
  h <- b |> mark_ribbon(y = y, xmin = lo, xmax = hi, orientation = "y")
  expect_identical(h@layers[[1]]@stat_params$orientation, "y")
  # The x axis is titled by xmin, as in ggplot2, and the alt text says so.
  expect_identical(vellumplot:::.plot_titles(h)$title[["x"]], "lo")
  expect_match(plot_alt(h), "lo (horizontal axis)", fixed = TRUE)
})

test_that("mark_path()'s warning names mark_path()", {
  expect_warning(
    vellum::as_vellum_scene(vplot(d1) |> mark_path(x = x, y = y)),
    "`mark_path()`",
    fixed = TRUE
  )
})

# A filled connected mark (area / ribbon) is one polygon per series, and a
# polygon takes one fill. A continuous fill varying along a series used to split
# the band into one sliver polygon per vertex; it now errors, as in ggplot2. A
# continuous value constant within each series is legitimate and still draws.

compile <- function(p) vellum::as_vellum_scene(p)
polygons <- function(p) {
  el <- vellum::vl_scene_model(compile(p))$elements
  el[el$mark == "polygon", ]
}

d <- data.frame(x = 1:10, y = (1:10)^1.3, lo = 0, v = 1:10)
d2 <- data.frame(
  x = rep(1:5, 2),
  lo = 0,
  hi = c(1:5, 2:6),
  id = rep(c("a", "b"), each = 5),
  v = rep(c(1, 2), each = 5)
)

test_that("a continuous fill varying along an area or ribbon errors", {
  expect_snapshot(error = TRUE, {
    compile(vplot(d) |> mark_area(x = x, y = y, fill = v))
    compile(vplot(d) |> mark_ribbon(x = x, ymin = lo, ymax = y, fill = v))
  })
  # `color` paints an area's fill too, so it is refused the same way.
  expect_error(
    compile(vplot(d) |> mark_area(x = x, y = y, color = v)),
    "can't vary color continuously"
  )
  # A mapped continuous alpha is one opacity per polygon as well.
  expect_error(
    compile(vplot(d) |> mark_area(x = x, y = y, alpha = v)),
    "can't vary alpha continuously"
  )
  # Varying within one of several groups still errors.
  d3 <- transform(d2, v = c(1, 1, 1, 1, 1, 2:6))
  expect_error(
    compile(
      vplot(d3) |>
        mark_ribbon(x = x, ymin = lo, ymax = hi, fill = v, group = id)
    ),
    "mark_ribbon"
  )
})

test_that("a continuous fill constant within each group draws one band per group", {
  p <- vplot(d2) |>
    mark_ribbon(
      x = x,
      ymin = lo,
      ymax = hi,
      fill = v,
      group = id,
      data_id = id
    )
  expect_no_error(compile(p))
  expect_identical(polygons(p)$key, c("a", "b"))
  pa <- vplot(d2) |>
    mark_area(x = x, y = hi, fill = v, group = id, position = "identity")
  expect_no_error(compile(pa))
  # One continuous value over the whole layer is also fine.
  one <- vplot(transform(d, v = 5)) |>
    mark_area(x = x, y = y, fill = v, data_id = "all")
  expect_identical(nrow(polygons(one)), 1L)
})

test_that("discrete fills and constant fills are unaffected", {
  p <- vplot(d2) |>
    mark_ribbon(x = x, ymin = lo, ymax = hi, fill = id, data_id = id)
  expect_identical(polygons(p)$key, c("a", "b"))
  expect_no_error(compile(
    vplot(d) |> mark_area(x = x, y = y, fill = "steelblue")
  ))
  expect_no_error(compile(vplot(d) |> mark_area(x = x, y = y, alpha = 0.5)))
})

test_that("violins and ridgelines never split on a continuous fill", {
  # Unlike areas before #204, the density marks draw one polygon per category
  # cell (`.by_category()`), whatever the fill does within it -- so a fill that
  # varies along the cell cannot shatter the shape into slivers.
  set.seed(1)
  dd <- data.frame(
    g = rep(c("a", "b"), each = 30),
    y = stats::rnorm(60),
    z = stats::runif(60)
  )
  # Provenance records one entry per emitted grob.
  grobs <- function(p, mark) {
    pr <- attr(compile(p), "vellumplot_provenance")
    Filter(function(e) identical(e$mark, mark), pr)
  }
  # (the varying fill itself is dropped with a warning)
  expect_length(
    suppressWarnings(
      grobs(vplot(dd) |> mark_violin(x = g, y = y, fill = z), "violin")
    ),
    2L
  )
  expect_length(
    suppressWarnings(
      quiet_ridges(grobs(
        vplot(dd) |> mark_ridgeline(x = y, y = g, fill = z),
        "ridgeline"
      ))
    ),
    2L
  )
})

test_that("a fill varying within a violin or ridge is dropped, as ggplot2 does", {
  set.seed(1)
  dd <- data.frame(
    g = rep(c("a", "b"), each = 30),
    y = stats::rnorm(60),
    z = stats::runif(60),
    m = rep(c(1, 5), each = 30)
  )
  expect_warning(
    r <- .resolve_layers(
      vplot(dd) |> mark_violin(x = g, y = y, fill = z)
    )[[1]],
    class = "vellumplot_dropped_aes"
  )
  expect_null(r$values$fill)
  # no colour scale (and so no gradient legend) is trained for it
  p <- vplot(dd) |> mark_ridgeline(x = y, y = g, fill = z)
  sc <- suppressWarnings(
    .train_scales(p, .resolve_layers(p))
  )
  expect_null(sc$color)
  # a horizontal violin checks its cells along y
  expect_warning(
    .resolve_layers(
      vplot(dd) |> mark_violin(x = y, y = g, alpha = z)
    ),
    "alpha"
  )
  # a continuous fill constant within each category is kept, with its legend
  expect_no_warning(
    .resolve_layers(vplot(dd) |> mark_violin(x = g, y = y, fill = m))
  )
  r2 <- .resolve_layers(vplot(dd) |> mark_violin(x = g, y = y, fill = m))[[1]]
  expect_equal(unique(r2$values$fill), c(1, 5))
})

# mark_density() stays filled (ggplot2's geom_density() is unfilled), so
# its fill takes a default alpha of 0.8: one curve reads lighter, and
# overlapping groups show through. A set or mapped alpha wins; the outline
# stays opaque.

# The polygons (fills) and lines (outlines) inside the layer groups, with
# their gpar alpha (NA when unset, i.e. opaque).
da_parts <- function(p) {
  s <- vellum::vl_as_scene_spec(vellum::as_vellum_scene(p))
  out <- list(fill = numeric(), line = numeric())
  val <- function(x) if (is.list(x)) x$v else x
  grab <- function(node, inside) {
    id <- val(node$id)
    if (is.character(id) && length(id) == 1L && grepl("^layer-", id)) {
      inside <- TRUE
    }
    cls <- val(node$class)
    if (inside && is.character(cls) && is.list(node$gp)) {
      a <- val(node$gp$alpha)
      a <- if (is.null(a)) NA_real_ else as.numeric(a)
      if (identical(cls, "grob_polygon")) {
        out$fill <<- c(out$fill, a)
      } else if (identical(cls, "grob_lines")) {
        out$line <<- c(out$line, a)
      }
    }
    for (ch in node) {
      if (is.list(ch)) grab(ch, inside)
    }
  }
  grab(s$root, FALSE)
  out
}

test_that("a density's fill defaults to alpha 0.8", {
  one <- vplot(mtcars) |> mark_density(x = mpg)
  grp <- vplot(mtcars) |> mark_density(x = mpg, fill = factor(cyl))
  for (th in list(identity, theme_dark, theme_cyberpunk)) {
    expect_identical(da_parts(th(one))$fill, 0.8)
    expect_identical(da_parts(th(grp))$fill, rep(0.8, 3))
  }
})

test_that("the density outline stays opaque", {
  p <- vplot(mtcars) |>
    mark_density(x = mpg, fill = factor(cyl), color = "black")
  parts <- da_parts(p)
  expect_identical(parts$fill, rep(0.8, 3))
  expect_length(parts$line, 3L)
  expect_true(all(is.na(parts$line)))
})

test_that("a set or mapped alpha wins over the density default", {
  expect_identical(
    da_parts(vplot(mtcars) |> mark_density(x = mpg, alpha = 1))$fill,
    1
  )
  expect_identical(
    da_parts(vplot(mtcars) |> mark_density(x = mpg, alpha = 0.3))$fill,
    0.3
  )
  m <- suppressWarnings(da_parts(
    vplot(mtcars) |>
      mark_density(x = mpg, fill = factor(cyl), alpha = factor(cyl))
  ))
  expect_false(any(m$fill == 0.8))
  expect_length(unique(m$fill), 3L)
  # an explicit alpha still reaches the outline, as before
  o <- da_parts(
    vplot(mtcars) |>
      mark_density(x = mpg, fill = factor(cyl), color = "black", alpha = 0.5)
  )
  expect_identical(o$line, rep(0.5, 3))
})

test_that("other filled bands keep their opaque default", {
  d <- data.frame(x = 1:5, y = c(2, 3, 1, 4, 2))
  expect_true(all(is.na(da_parts(vplot(d) |> mark_area(x = x, y = y))$fill)))
  expect_true(all(is.na(
    da_parts(vplot(d) |> mark_ribbon(x = x, ymin = y - 1, ymax = y + 1))$fill
  )))
})

# Geometry marks: area / ribbon / step.

d <- data.frame(
  x = 1:10,
  y = c(3, 5, 4, 7, 6, 8, 7, 9, 8, 10),
  lo = c(1, 3, 2, 5, 4, 6, 5, 7, 6, 8),
  hi = c(5, 7, 6, 9, 8, 10, 9, 11, 10, 12)
)

test_that("constructors set the right mark", {
  expect_identical(
    (vplot(d) |> mark_area(x = x, y = y))@layers[[1]]@mark,
    "area"
  )
  expect_identical(
    (vplot(d) |> mark_ribbon(x = x, ymin = lo, ymax = hi))@layers[[1]]@mark,
    "ribbon"
  )
  expect_identical(
    (vplot(d) |> mark_step(x = x, y = y))@layers[[1]]@mark,
    "step"
  )
})

test_that("area forces the y axis through zero", {
  sc <- train_scales(vplot(d) |> mark_area(x = x, y = y))
  expect_lte(sc$y$domain[1], 0)
})

test_that(".clamp_baseline pins a non-finite baseline to the domain floor", {
  expect_equal(vellumplot:::.clamp_baseline(c(-Inf, 1, 2), c(0, 3)), c(0, 1, 2))
  expect_equal(vellumplot:::.clamp_baseline(c(NaN, 1), c(1, 5)), c(1, 1))
  # a reversed (decreasing) domain clamps to its numeric min, not domain[1]
  expect_equal(vellumplot:::.clamp_baseline(c(-Inf, 2), c(4, 1)), c(1, 2))
})

test_that("a log-y area draws finite geometry from the axis floor", {
  dp <- data.frame(x = 1:5, y = c(1, 10, 100, 1000, 10000))
  # the baseline 0 maps to -Inf on log10; without the clamp the polygon is degenerate
  expect_no_error(render_px(
    vplot(dp) |>
      mark_area(x = x, y = y) |>
      scale_y_continuous(transform = "log10")
  ))
  img <- render_px(
    vplot(dp) |>
      mark_area(x = x, y = y, fill = "black") |>
      scale_y_continuous(transform = "log10")
  )
  expect_true(has_ink(img, rows = c(0.3, 0.9), cols = c(0.55, 0.9)))
})

test_that("ribbon pools ymin/ymax into the y domain", {
  sc <- train_scales(vplot(d) |> mark_ribbon(x = x, ymin = lo, ymax = hi))
  expect_lte(sc$y$domain[1], min(d$lo))
  expect_gte(sc$y$domain[2], max(d$hi))
})

test_that("area / ribbon / step render (incl. flipped)", {
  builds <- list(
    function(p) mark_area(p, x = x, y = y),
    function(p) mark_ribbon(p, x = x, ymin = lo, ymax = hi),
    function(p) mark_step(p, x = x, y = y),
    function(p) mark_step(p, x = x, y = y, direction = "vh")
  )
  for (b in builds) {
    expect_renders(b(vplot(d)))
    expect_renders(b(vplot(d)) |> coord_flip())
  }
})

test_that("area fills below the curve (ink near the baseline)", {
  img <- render_px(vplot(d) |> mark_area(x = x, y = y, fill = "black"))
  # the lower-left region (above baseline, under the rising curve) is filled
  expect_true(has_ink(img, rows = c(0.6, 0.9), cols = c(0.2, 0.5)))
})

test_that("grouped ribbon (per colour) renders", {
  g <- rbind(
    cbind(d, grp = "a"),
    cbind(transform(d, lo = lo + 2, hi = hi + 2), grp = "b")
  )
  expect_renders(
    vplot(g) |> mark_ribbon(x = x, ymin = lo, ymax = hi, fill = grp)
  )
})

test_that("area and ribbon share .emit_band and honour a per-group fill", {
  g <- rbind(
    cbind(d, grp = "a"),
    cbind(transform(d, y = y + 3, lo = lo + 3, hi = hi + 3), grp = "b")
  )
  # both marks draw one band per group -> two distinct fills in the render
  rib <- render_px(
    vplot(g) |>
      mark_ribbon(x = x, ymin = lo, ymax = hi, fill = grp) |>
      scale_fill_manual(values = c(a = "red", b = "blue"))
  )
  expect_gt(count_near(rib, c(1, 0, 0), 0.15), 50)
  expect_gt(count_near(rib, c(0, 0, 1), 0.15), 50)
  ar <- render_px(
    vplot(g) |>
      mark_area(x = x, y = y, fill = grp, position = "identity") |>
      scale_fill_manual(values = c(a = "red", b = "blue"))
  )
  expect_gt(count_near(ar, c(1, 0, 0), 0.15), 50)
  expect_gt(count_near(ar, c(0, 0, 1), 0.15), 50)
})

# An `x` / `y` given to `mark_rule()` means `xintercept` / `yintercept`, so
# `mark_rule(x = 0)` draws its rule instead of keeping `x` as a position
# nothing draws (with the axis titled "0").

base <- vplot(mtcars) |> mark_point(x = wt, y = mpg)

test_that("mark_rule(x =, y =) draws the same rules as the intercepts", {
  expect_identical(
    scene_digest(base |> mark_rule(x = 3) |> mark_rule(y = 20)),
    scene_digest(
      base |> mark_rule(xintercept = 3) |> mark_rule(yintercept = 20)
    )
  )
  # A mapped `y` gives one rule per row, as a mapped `yintercept` does.
  h <- data.frame(m = c(15, 25))
  expect_identical(
    scene_digest(base |> mark_rule(y = m, data = h)),
    scene_digest(base |> mark_rule(yintercept = m, data = h))
  )
})

test_that("mark_rule(x = 0) draws a line and keeps the axis title", {
  p <- vplot(mtcars) |>
    mark_rule(x = 0) |>
    mark_point(x = wt - 3, y = mpg)
  expect_named(p@layers[[1]]@params, "xintercept")
  expect_identical(vellumplot:::.plot_titles(p)$title[["x"]], "wt - 3")
  segs <- Filter(
    function(e) e$mark == "rule" && e$kind == "mark",
    plot_provenance(p)
  )
  expect_length(segs, 1L)
})

test_that("x given alongside xintercept is dropped with a warning", {
  expect_warning(
    p <- vplot(mtcars) |> mark_rule(x = wt, xintercept = 3),
    "ignores `x` when `xintercept` is given"
  )
  expect_named(p@layers[[1]]@params, "xintercept")
  expect_length(p@layers[[1]]@encoding, 0L)
})

test_that("from_spec() and Vega-Lite rules read x as the intercept", {
  nrule <- function(p) {
    prov <- suppressWarnings(plot_provenance(p))
    length(Filter(function(e) e$mark == "rule" && e$kind == "mark", prov))
  }
  spec <- list(
    layers = list(
      list(
        mark = "point",
        encoding = list(x = list(field = "wt"), y = list(field = "mpg"))
      ),
      list(mark = "rule", encoding = list(x = list(expr = "3")))
    )
  )
  p <- from_spec(spec, data = mtcars)
  expect_named(c(p@layers[[2]]@encoding, p@layers[[2]]@params), "xintercept")
  expect_identical(nrule(p), 1L)
  skip_if_not_installed("jsonlite")
  vl <- list(
    data = list(values = lapply(1:3, function(i) list(a = i, b = i))),
    layer = list(
      list(
        mark = "point",
        encoding = list(
          x = list(field = "a", type = "quantitative"),
          y = list(field = "b", type = "quantitative")
        )
      ),
      list(
        mark = "rule",
        encoding = list(x = list(field = "a", type = "quantitative"))
      )
    )
  )
  p3 <- spec_from_vegalite(as.character(jsonlite::toJSON(
    vl,
    auto_unbox = TRUE
  )))
  expect_identical(nrule(p3), 1L)
})

test_that("a rule with a second position is left alone", {
  ri <- vellumplot:::.rule_intercepts(
    "rule",
    list(x = 1, xmax = 2),
    list()
  )
  expect_named(ri$encoding, c("x", "xmax"))
  ri2 <- vellumplot:::.rule_intercepts("point", list(x = 1), list())
  expect_named(ri2$encoding, "x")
})

# A plot of rules alone does not error "No layer maps y"; the axis the rules
# span is drawn empty, as for a rug alone.
test_that("rules alone draw over an empty cross axis", {
  d <- data.frame(v = c(1, 3, 4))
  p <- vplot(d) |> mark_rule(x = v)
  expect_no_error(sc <- vellum::as_vellum_scene(p))
  segs <- Filter(
    function(e) e$mark == "rule" && e$kind == "mark",
    plot_provenance(p)
  )
  expect_length(segs, 1L)
  built <- vellumplot:::.build_panels(p)
  expect_length(built$scales$y$breaks, 0L)
  expect_null(built$scales$y$name)
  expect_equal(range(built$scales$x$breaks), c(1, 4))
  # The same for horizontal rules, and for constant intercepts.
  expect_no_error(vellum::as_vellum_scene(vplot(d) |> mark_rule(y = v)))
  expect_no_error(vellum::as_vellum_scene(
    vplot(d) |> mark_rule(xintercept = 2)
  ))
  # Faceted, with free scales too.
  df <- data.frame(v = c(1, 3, 4), f = c("a", "b", "b"))
  expect_no_error(vellum::as_vellum_scene(
    vplot(df) |> mark_rule(x = v) |> facet_wrap(~f, scales = "free")
  ))
  # Another layer with no y still asks for one.
  expect_error(
    vellum::as_vellum_scene(
      vplot(df) |> mark_rule(x = v) |> mark_point(x = v)
    ),
    "No layer maps"
  )
  # The empty axis keeps the user's limits and title.
  lim <- vellumplot:::.build_panels(
    vplot(d) |>
      mark_rule(x = v) |>
      scale_y_continuous(limits = c(0, 10)) |>
      labs(y = "Level")
  )$scales$y
  expect_gt(length(lim$breaks), 0L)
  expect_identical(lim$name, "Level")
  # A plot with no position at all still asks for one.
  expect_error(
    vellum::as_vellum_scene(vplot(d) |> mark_point()),
    "No layer maps"
  )
})

# mark_rule() under coord_polar() / coord_radial() draws in the polar panel,
# not as cartesian segments in data units, which fall outside the [-1, 1]
# polar panel and are clipped away.

polar_rule_base <- function() {
  d <- data.frame(m = 1:12, v = c(3, 4, 6, 8, 9, 11, 12, 11, 9, 7, 5, 3))
  vplot(d) |>
    mark_bar(x = m, y = v, fill = "grey80") |>
    theme(panel.background = element_rect(fill = "white"))
}

red_px <- function(p) count_near(render_px(p), c(1, 0, 0), tol = 0.15)

test_that("a constant-y rule draws a circle under coord_polar()", {
  p <- polar_rule_base() |>
    mark_rule(yintercept = 6, color = "red", linewidth = 2) |>
    coord_polar()
  expect_gt(red_px(p), 200)
  # it is a closed ring around the centre: red on both sides of the panel
  img <- render_px(p)
  mid <- dim(img)[2] / 2
  red <- abs(img[,, 1] - 1) < 0.15 & img[,, 2] < 0.15 & img[,, 3] < 0.15
  cols <- which(colSums(red) > 0)
  expect_true(any(cols < mid) && any(cols > mid))
})

test_that("a constant-x rule draws a spoke under coord_polar()", {
  p <- polar_rule_base() |>
    mark_rule(xintercept = 4, color = "red", linewidth = 2) |>
    coord_polar()
  n <- red_px(p)
  expect_gt(n, 50)
  # a spoke is far smaller than a ring
  ring <- red_px(
    polar_rule_base() |>
      mark_rule(yintercept = 6, color = "red", linewidth = 2) |>
      coord_polar()
  )
  expect_lt(n, ring)
})

test_that("rules follow coord_radial()'s partial sweep and theta = 'y'", {
  half <- polar_rule_base() |>
    mark_rule(yintercept = 8, color = "red", linewidth = 2) |>
    coord_radial(start = -pi / 2, end = pi / 2, inner_radius = 0.3)
  img <- render_px(half)
  red <- abs(img[,, 1] - 1) < 0.15 & img[,, 2] < 0.15 & img[,, 3] < 0.15
  expect_gt(sum(red), 100)
  # an arc over the top half only: half as tall as it is wide
  rows <- which(rowSums(red) > 0)
  cols <- which(colSums(red) > 0)
  expect_lt(diff(range(rows)), 0.6 * diff(range(cols)))

  ty <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = "grey50") |>
    mark_rule(yintercept = 20, color = "red", linewidth = 2) |>
    coord_polar(theta = "y")
  expect_gt(red_px(ty), 50)
})

test_that("an intercept outside its scale's domain draws nothing", {
  p <- polar_rule_base() |>
    mark_rule(yintercept = 6, color = "red") |>
    coord_polar() |>
    scale_y_continuous(limits = c(0, 12))
  q <- polar_rule_base() |>
    mark_rule(yintercept = 60, color = "red") |>
    coord_polar() |>
    scale_y_continuous(limits = c(0, 12))
  expect_gt(red_px(p), 0)
  # removed with a warning, as ggplot2 censors it
  expect_warning(
    expect_equal(red_px(q), 0),
    "Removed 1 row containing missing values or values outside the scale range",
    fixed = TRUE
  )
})

# linetype on stroked marks (#30): segment / linerange / rule / errorbar / rug /
# edges / contour previously ignored linetype and always drew solid.

# A dashed line has gaps, so it lays down materially fewer near-black ink pixels
# along its path than the same line drawn solid. Probe a thin horizontal band
# over a full-width horizontal line and compare the two.
# The line at y = 5 (mid data range) lands near row 0.42 of the image once the
# axis gutters are accounted for; probe a band straddling it, clear of the
# white corner points.
horizontal_ink <- function(p) {
  img <- render_px(p)
  count_ink(img, rows = c(0.38, 0.47), cols = c(0.25, 0.75))
}

test_that("mark_segment honours linetype (dashed paints fewer pixels) (#30)", {
  base <- vplot(
    data.frame(x = c(0, 10), y = c(0, 10)),
    width = 4,
    height = 3
  ) |>
    mark_point(x = x, y = y, color = "white")
  solid <- horizontal_ink(
    base |>
      annotate(
        "segment",
        x = 0,
        xend = 10,
        y = 5,
        yend = 5,
        color = "black",
        linewidth = 1.5
      )
  )
  dashed <- horizontal_ink(
    base |>
      annotate(
        "segment",
        x = 0,
        xend = 10,
        y = 5,
        yend = 5,
        color = "black",
        linewidth = 1.5,
        linetype = "dashed"
      )
  )
  expect_gt(solid, 0)
  expect_gt(dashed, 0) # still drawn
  expect_lt(dashed, solid * 0.85) # but with gaps
})

test_that("mark_rule honours linetype (dashed paints fewer pixels) (#30)", {
  base <- vplot(
    data.frame(x = c(0, 10), y = c(0, 10)),
    width = 4,
    height = 3
  ) |>
    mark_point(x = x, y = y, color = "white")
  solid <- horizontal_ink(
    base |> mark_rule(yintercept = 5, color = "black", linewidth = 1.5)
  )
  dashed <- horizontal_ink(
    base |>
      mark_rule(
        yintercept = 5,
        color = "black",
        linewidth = 1.5,
        linetype = "dashed"
      )
  )
  expect_gt(solid, 0)
  expect_gt(dashed, 0)
  expect_lt(dashed, solid * 0.85)
})

test_that("a mapped linetype splits a segment layer into per-type groups (#30)", {
  d <- data.frame(
    x = c(0, 0),
    xend = c(10, 10),
    y = c(3, 7),
    yend = c(3, 7),
    g = c("a", "b")
  )
  p <- vplot(d) |>
    mark_segment(x = x, y = y, xend = xend, yend = yend, linetype = g)
  b <- vellumplot:::.build_panels(p)
  # the linetype scale trains and earns a legend guide
  expect_false(is.null(b$scales$linetype))
  guides <- vellumplot:::.legend_guides(b$scales)
  expect_true(any(vapply(
    guides,
    function(gd) gd$kind == "linetype",
    logical(1)
  )))
})

test_that("every touched stroked mark renders with a linetype set (#30)", {
  df <- data.frame(
    x = 1:6,
    y = 1:6,
    ymin = (1:6) - 1,
    ymax = (1:6) + 1
  )
  expect_no_error(render_px(
    vplot(df) |>
      mark_linerange(x = x, ymin = ymin, ymax = ymax, linetype = "dashed")
  ))
  expect_no_error(render_px(
    vplot(df) |>
      mark_errorbar(x = x, ymin = ymin, ymax = ymax, linetype = "dotted")
  ))
  expect_no_error(render_px(
    vplot(df) |>
      mark_point(x = x, y = y) |>
      mark_rug(x = x, linetype = "dashed")
  ))

  skip_if_not_installed("igraph")
  g <- igraph::make_ring(5)
  expect_no_error(render_px(
    vgraph(g) |> mark_edges(linetype = "dashed") |> mark_nodes()
  ))

  skip_if_not_installed("MASS")
  expect_no_error(render_px(
    vplot(faithful) |>
      mark_contour(x = eruptions, y = waiting, linetype = "dashed")
  ))
})

test_that("a mapped colour / alpha styles each rule, not just the first", {
  r <- data.frame(yi = c(1, 2, 3), xi = c(1, 2, 3), g = c("a", "b", "a"))
  rule_grobs <- function(p) {
    pr <- attr(vellum::as_vellum_scene(p), "vellumplot_provenance")
    Filter(function(e) identical(e$mark, "rule"), pr)
  }
  base <- vplot(data.frame(x = 0:4, y = 0:4)) |> mark_point(x = x, y = y)
  # one grob drawing every row in order, each rule in its own colour
  h <- rule_grobs(base |> mark_rule(data = r, yintercept = yi, color = g))
  expect_length(h, 1L)
  expect_equal(h[[1]]$rows, 1:3)
  # a mapped alpha rides along per rule too
  v <- rule_grobs(base |> mark_rule(data = r, xintercept = xi, alpha = xi))
  expect_length(v, 1L)
  expect_equal(v[[1]]$rows, 1:3)
  # a constant style stays one batched grob
  expect_length(
    rule_grobs(base |> mark_rule(data = r, yintercept = yi, color = "red")),
    1L
  )
  # and the colours drawn are the two the legend shows
  p <- base |> mark_rule(data = r, yintercept = yi, color = g)
  cols <- character()
  real_draw <- .draw
  local_mocked_bindings(
    .draw = function(scene, grob, rows = NULL) {
      if (inherits(grob, "vellum::grob_segments")) {
        cols <<- c(cols, grob@ecol %||% grob@gp@col)
      }
      real_draw(scene, grob, rows)
    },
    .package = "vellumplot"
  )
  vellum::as_vellum_scene(p)
  sc <- vellumplot:::.build_panels(p)$scales$color
  expect_setequal(unique(cols), sc$map(c("a", "b")))
})

test_that("a single-colour segment layer keeps its colour in the gpar", {
  d <- data.frame(x = 1:4, y = 1:4, xe = 2:5, ye = 2:5)
  real_draw <- .draw
  seen <- list()
  local_mocked_bindings(
    .draw = function(scene, grob, rows = NULL) {
      if (inherits(grob, "vellum::grob_segments")) {
        seen[[length(seen) + 1L]] <<- list(ecol = grob@ecol, col = grob@gp@col)
      }
      real_draw(scene, grob, rows)
    },
    .package = "vellumplot"
  )
  base <- vplot(d)
  plots <- list(
    base |> mark_segment(x = x, y = y, xend = xe, yend = ye, color = "red"),
    base |> mark_point(x = x, y = y) |> mark_rule(yintercept = 2:3),
    base |> mark_point(x = x, y = y) |> mark_rug(x = x, y = y)
  )
  for (p in plots) {
    seen <- list()
    vellum::as_vellum_scene(p)
    expect_gt(length(seen), 0L)
    for (e in seen) {
      expect_null(e$ecol)
      expect_length(e$col, 1L)
    }
  }
})

# A mapped `linewidth` on a line / step: one tapered stroke per series, via
# `vl_lines_grob(lwd_profile = <one width per vertex>)` (#165), falling back to one
# constant width per segment (`vl_segments_grob(lwd = <vector>)`) where a profile
# can't express the series. On a segment: one width per element.

df <- data.frame(
  x = 1:6,
  y = c(1, 3, 2, 5, 4, 6),
  w = c(1, 2, 3, 4, 5, 6),
  grp = rep(c("a", "b"), each = 3)
)

# The grobs a mark layer hands to `.draw()`, with the layer rows each records,
# captured while the plot compiles. Lets a test read a ribbon's `lwd_profile`
# (a filled outline in SVG, so it has no `stroke-width` to parse).
drawn_grobs <- function(plot) {
  got <- list()
  real_draw <- .draw
  testthat::local_mocked_bindings(
    .draw = function(scene, grob, rows = NULL) {
      got[[length(got) + 1L]] <<- list(grob = grob, rows = rows)
      real_draw(scene, grob, rows)
    },
    .package = "vellumplot"
  )
  vellum::as_vellum_scene(plot)
  got
}

# The `lwd_profile` ribbons among them.
profiles <- function(plot) {
  g <- drawn_grobs(plot)
  Filter(
    function(e) {
      S7::prop_exists(e$grob, "lwd_profile") && !is.null(e$grob@lwd_profile)
    },
    g
  )
}

# The SVG with its per-render element-id counter normalised away, so two
# compiles of the same plot compare equal.
stable_svg <- function(plot) gsub("vl[0-9]+-", "vl-", scene_svg_of(plot))

test_that("a mapped linewidth trains a linewidth scale with a legend", {
  p <- vplot(df) |> mark_line(x = x, y = y, linewidth = w)
  b <- vellumplot:::.build_panels(p)
  expect_identical(b$scales$linewidth$type, "continuous")
  # the data range spans the default output range, in lwd units
  expect_equal(b$scales$linewidth$map(range(df$w)), c(0.5, 4))
  # the edge-width scale is untouched: a line is not an edge
  expect_null(b$scales$edge_width)
  guides <- vellumplot:::.legend_guides(b$scales)
  expect_true(any(vapply(
    guides,
    function(g) g$kind == "linewidth",
    logical(1)
  )))
})

test_that("scale_linewidth() sets the output range, limits, breaks and name", {
  p <- vplot(df) |>
    mark_line(x = x, y = y, linewidth = w) |>
    scale_linewidth(
      range = c(1, 10),
      limits = c(0, 10),
      breaks = c(2, 8),
      name = "weight"
    )
  sc <- vellumplot:::.build_panels(p)$scales$linewidth
  expect_equal(sc$map(c(0, 10)), c(1, 10))
  expect_equal(sc$legend_breaks, c(2, 8))
  expect_identical(sc$name, "weight")
  expect_identical(scale_linewidth_continuous, scale_linewidth)
})

test_that("a mapped linewidth draws one tapered stroke, one width per vertex", {
  p <- vplot(df) |> mark_line(x = x, y = y, linewidth = w)
  pr <- profiles(p)
  expect_length(pr, 1L)
  g <- pr[[1]]$grob
  # the profile IS the width: lwd 1, one multiplier per vertex (values 1..6
  # rescale to 0.5..4), and no per-segment batch alongside it
  expect_identical(g@gp@lwd, 1)
  expect_equal(
    g@lwd_profile,
    scales::rescale(df$w, to = c(0.5, 4)),
    tolerance = 1e-6
  )
  expect_identical(pr[[1]]$rows, seq_len(nrow(df)))
  # in SVG it is one filled outline, not a per-segment batch of strokes
  parts <- strsplit(scene_svg_of(p), "<g data-vellum-", fixed = TRUE)[[1]]
  mine <- parts[startsWith(parts, 'id="layer-1-')]
  expect_identical(sum(lengths(regmatches(mine, gregexpr("<path", mine)))), 1L)
  expect_length(mark_widths(p), 0L)
})

test_that("a tapered stroke is one element per series in vl_scene_model()", {
  d <- data.frame(
    x = rep(1:5, 2),
    y = c(1:5, 5:1),
    w = c(1:5, 5:1),
    g = rep(c("a", "b"), each = 5)
  )
  p <- vplot(d) |>
    mark_line(x = x, y = y, linewidth = w, color = g, data_id = g)
  sc <- vellum::as_vellum_scene(p)
  el <- vellum::vl_scene_model(sc)$elements
  mine <- el[!is.na(el$key) & el$key %in% c("a", "b"), ]
  expect_identical(sort(mine$key), c("a", "b"))
  expect_true(all(mine$mark == "line"))
  geo <- vellum::vl_element_geometry(sc)
  geo <- geo[!is.na(geo$key) & geo$key %in% c("a", "b"), ]
  # each series is one polyline through its own five vertices
  expect_identical(as.vector(table(geo$key)), c(5L, 5L))
})

test_that("a constant linewidth still emits one lines_grob, byte for byte", {
  base <- vplot(df) |> mark_line(x = x, y = y)
  wide <- vplot(df) |> mark_line(x = x, y = y, linewidth = 3)
  # one path for the whole polyline, not a degenerate per-segment batch
  expect_length(mark_widths(base), 1L)
  expect_length(mark_widths(wide), 1L)
  # and the drawn output is unchanged from before per-segment widths existed
  expect_identical(
    stable_svg(base),
    stable_svg(vplot(df) |> mark_line(x = x, y = y))
  )
})

test_that("a mapped linewidth splits per style group and keeps x order", {
  d <- df[c(3, 1, 2, 6, 4, 5), ]
  p <- vplot(d) |> mark_line(x = x, y = y, color = grp, linewidth = w)
  pr <- profiles(p)
  # one ribbon per group, its vertices (and their widths) in x order
  expect_length(pr, 2L)
  mapped <- scales::rescale(df$w, to = c(0.5, 4))
  expect_equal(pr[[1]]$grob@lwd_profile, mapped[1:3], tolerance = 1e-6)
  expect_equal(pr[[2]]$grob@lwd_profile, mapped[4:6], tolerance = 1e-6)
  expect_identical(d$x[pr[[1]]$rows], 1:3)
})

test_that("the segment fallback keeps the endpoint-mean width per span", {
  # A sketched line can't be a filled ribbon, so it keeps one segment per
  # span, each at the mean of its two endpoint widths.
  p <- vplot(df) |>
    mark_line(x = x, y = y, linewidth = w) |>
    theme_sketch()
  expect_length(profiles(p), 0L)
  w <- mark_widths(p)
  expect_length(w, nrow(df) - 1L)
  mapped <- scales::rescale(df$w, to = c(0.5, 4))
  expect_equal(w, (mapped[-6] + mapped[-1]) / 2, tolerance = 1e-6)
})

test_that("a dashed line with a mapped linewidth is one tapered, dashed ribbon", {
  p <- vplot(df) |>
    mark_line(x = x, y = y, linewidth = w, color = grp, linetype = "dashed")
  pr <- profiles(p)
  expect_length(pr, 2L)
  mapped <- scales::rescale(df$w, to = c(0.5, 4))
  expect_equal(pr[[1]]$grob@lwd_profile, mapped[1:3], tolerance = 1e-6)
  expect_identical(as.character(pr[[1]]$grob@gp@lty), "dashed")
  # drawn as filled dashes, no stroked segments
  expect_length(mark_widths(p), 0L)
})

test_that("a blank line with a mapped linewidth draws nothing", {
  raster <- function(...) {
    p <- vplot(df) |>
      mark_line(x = x, y = y, linewidth = w, ...) |>
      theme(legend.position = "none")
    vellum::vl_scene_raster(vellum::as_vellum_scene(p))
  }
  # the same picture as the line drawn fully transparent
  expect_identical(raster(linetype = "blank"), raster(alpha = 0))
  expect_false(identical(raster(linetype = "solid"), raster(alpha = 0)))
})

test_that("a continuous colour keeps per-segment colour and width", {
  p <- vplot(df) |> mark_line(x = x, y = y, linewidth = w, color = y)
  expect_length(profiles(p), 0L)
  expect_length(mark_widths(p), nrow(df) - 1L)
})

# The stroke colours of the mark layer's own paths, in draw order (see
# `mark_widths()`).
mark_strokes <- function(plot, layer = "layer-1") {
  parts <- strsplit(scene_svg_of(plot), "<g data-vellum-", fixed = TRUE)[[1]]
  mine <- parts[startsWith(parts, paste0('id="', layer, "-"))]
  s <- regmatches(mine, gregexpr('stroke="#[0-9a-fA-F]+"', mine))
  toupper(sub('"$', "", sub('stroke="', "", unlist(s))))
}

test_that("a continuous colour colours each segment from the vertex it starts at, as ggplot2", {
  d <- data.frame(x = 1:4, y = c(1, 3, 2, 4), v = c(1, 2, 4, 3))
  colour <- function(p) .build_panels(p)$scales$color$map
  p <- vplot(d) |> mark_line(x = x, y = y, color = v)
  expect_identical(mark_strokes(p), toupper(colour(p)(d$v[1:3])))
  # with a mapped linewidth too
  pw <- vplot(d) |> mark_line(x = x, y = y, color = v, linewidth = v)
  expect_identical(mark_strokes(pw), toupper(colour(pw)(d$v[1:3])))
  # a path keeps its data order
  dp <- d[c(3, 1, 4, 2), ]
  pp <- vplot(dp) |> mark_path(x = x, y = y, color = v)
  expect_identical(mark_strokes(pp), toupper(colour(pp)(dp$v[1:3])))
})

test_that("a segment starting at a censored interior row is not drawn, as ggplot2", {
  d <- data.frame(x = 1:4, y = 1:4, v = c(1, 9, 2, 3))
  p <- vplot(d) |>
    mark_line(x = x, y = y, color = v) |>
    scale_color_gradient(limits = c(0, 5), na.value = NA)
  map <- .build_panels(p)$scales$color$map
  # the segment from x = 2 to 3 starts at the censored row
  expect_identical(mark_strokes(p), toupper(map(c(1, 2))))
  expect_length(mark_widths(p), 2L)
  # the default na.value draws it grey instead
  pg <- vplot(d) |>
    mark_line(x = x, y = y, color = v) |>
    scale_color_gradient(limits = c(0, 5))
  expect_identical(mark_strokes(pg), toupper(c(map(1), "#7F7F7F", map(2))))
})

test_that("mark_step() colours each tread and riser as ggplot2's stairs", {
  d <- data.frame(x = 1:3, y = c(1, 3, 2), v = c(1, 2, 4))
  step <- function(direction) {
    vplot(d) |> mark_step(x = x, y = y, color = v, direction = direction)
  }
  map <- .build_panels(step("hv"))$scales$color$map
  # hv: tread 1, riser to 2, tread 2, riser to 3 -- a riser takes the datum
  # it rises to
  expect_identical(mark_strokes(step("hv")), toupper(map(d$v[c(1, 2, 2, 3)])))
  # vh: riser 1, tread 1, riser 2, tread 2 -- a riser and the tread after it
  # take the datum the riser leaves
  expect_identical(mark_strokes(step("vh")), toupper(map(d$v[c(1, 1, 2, 2)])))
  # each segment reports the row its colour comes from, so a tooltip agrees
  seg_rows <- function(p) {
    g <- Filter(function(g) length(g$rows) == 4L, drawn_grobs(p))
    expect_length(g, 1L)
    g[[1]]$rows
  }
  expect_identical(seg_rows(step("hv")), c(1L, 2L, 2L, 3L))
  expect_identical(seg_rows(step("vh")), c(1L, 1L, 2L, 2L))
})

test_that("mark_step() builds each direction's stairs as ggplot2's stairstep()", {
  skip_if_not_installed("ggplot2")
  # two extra columns keep `stairstep()` from dropping them to a vector
  d <- data.frame(x = c(1, 2, 4, 7), y = c(1, 3, 2, 5), id = 1:4, k = 0)
  for (dir in c("hv", "vh", "mid")) {
    gg <- ggplot2:::stairstep(d, dir)
    st <- vellumplot:::.stair_path(d$x, d$y, dir)
    expect_equal(st$x, gg$x, info = dir)
    expect_equal(st$y, gg$y, info = dir)
    expect_identical(st$row, gg$id, info = dir)
  }
})

test_that("mark_step(direction = \"mid\") rises halfway between x values", {
  d <- data.frame(x = c(1, 3, 4), y = c(1, 3, 2), v = c(1, 2, 4))
  p <- vplot(d) |> mark_step(x = x, y = y, color = v, direction = "mid")
  map <- .build_panels(p)$scales$color$map
  # ggplot2's stairstep() carries rows 1, 1, 1, 2, 2, 3 on the six vertices,
  # so the five segments take rows 1, 1, 1, 2, 2
  expect_identical(mark_strokes(p), toupper(map(d$v[c(1, 1, 1, 2, 2)])))
  g <- Filter(function(g) length(g$rows) == 5L, drawn_grobs(p))
  expect_length(g, 1L)
  expect_identical(g[[1]]$rows, c(1L, 1L, 1L, 2L, 2L))
  expect_renders(vplot(d) |> mark_step(x = x, y = y, direction = "mid"))
})

test_that("mark_step() refuses a direction other than hv, vh or mid", {
  expect_snapshot(
    vplot(d) |> mark_step(x = x, y = y, direction = "diag"),
    error = TRUE
  )
})

test_that("mark_segment() takes a mapped linewidth per element", {
  d <- data.frame(x = 1:4, y = 1:4, xend = 2:5, yend = 2:5, w = c(1, 2, 3, 4))
  p <- vplot(d) |>
    mark_segment(x = x, y = y, xend = xend, yend = yend, linewidth = w)
  expect_equal(
    mark_widths(p),
    scales::rescale(d$w, to = c(0.5, 4)),
    tolerance = 1e-6
  )
})

test_that("mark_step() holds width along each tread and blends across each riser", {
  d <- data.frame(x = 1:3, y = c(1, 2, 3), w = c(1, 2, 3))
  p <- vplot(d) |> mark_step(x = x, y = y, linewidth = w)
  mapped <- scales::rescale(d$w, to = c(0.5, 4))
  pr <- profiles(p)
  expect_length(pr, 1L)
  # hv vertices: (1,1) (2,1) (2,2) (3,2) (3,3) -- each tread runs at its own
  # datum's width, each riser tapers from one to the next
  expect_equal(
    pr[[1]]$grob@lwd_profile,
    mapped[c(1, 1, 2, 2, 3)],
    tolerance = 1e-6
  )
})

test_that("a mapped linewidth survives flip, polar and a sketch", {
  p <- vplot(df) |> mark_line(x = x, y = y, linewidth = w)
  mapped <- scales::rescale(df$w, to = c(0.5, 4))
  pf <- profiles(p |> coord_flip())
  expect_length(pf, 1L)
  expect_equal(pf[[1]]$grob@lwd_profile, mapped, tolerance = 1e-6)
  # polar munches the series into arcs; the profile is resampled onto the extra
  # vertices, so it stays one ribbon spanning the same width range
  pp <- profiles(p |> coord_polar())
  expect_length(pp, 1L)
  wp <- pp[[1]]$grob@lwd_profile
  expect_gt(length(wp), nrow(df))
  expect_equal(range(wp), range(mapped), tolerance = 1e-6)
  # vellum refuses sketch + profile, so a sketched line keeps the segments
  ps <- p |> theme_sketch()
  expect_length(profiles(ps), 0L)
  expect_length(mark_widths(ps), nrow(df) - 1L)
})

test_that("a glow effect widens the mapped widths, not a single constant", {
  plain <- profiles(vplot(df) |> mark_line(x = x, y = y, linewidth = w))
  both <- profiles(
    vplot(df) |>
      mark_line(x = x, y = y, linewidth = w, effects = list(glow()))
  )
  # the halo copy is drawn first, under the mark, which is unchanged
  expect_length(plain, 1L)
  expect_length(both, 2L)
  pw <- plain[[1]]$grob@lwd_profile
  halo <- both[[1]]$grob@lwd_profile
  expect_equal(both[[2]]$grob@lwd_profile, pw)
  # each halo vertex is its own width plus one shared widening -- not a single
  # constant width that would swallow the taper
  expect_true(all(halo > pw))
  expect_equal(diff(halo), diff(pw), tolerance = 1e-6)
})

test_that("mapped edge width and mapped line width train separately", {
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(5)
  g <- igraph::set_edge_attr(g, "ew", value = seq_len(igraph::ecount(g)))
  b <- vellumplot:::.build_panels(
    vgraph(g, layout = "circle") |> mark_edges(linewidth = ew) |> mark_nodes()
  )
  expect_identical(b$scales$edge_width$type, "continuous")
  expect_null(b$scales$linewidth)
})

test_that("a missing width thins its segments instead of erasing them", {
  # `w[2]` is missing: the two segments meeting at vertex 2 must still draw,
  # each taking the width of the endpoint that IS known -- a non-finite lwd
  # would otherwise reach the backend as width 0 and vanish silently.
  d <- data.frame(x = 1:4, y = c(1, 2, 1, 2), w = c(0, NA, 10, 0))
  p <- vplot(d) |>
    mark_line(x = x, y = y, linewidth = w) |>
    scale_linewidth(range = c(1, 11))
  # a missing width can't ride a profile: the series keeps the segments
  expect_length(profiles(p), 0L)
  w <- mark_widths(p)
  expect_length(w, 3L) # no segment dropped
  # vertices map to 1, NA, 11, 1 -> seg1 from v1 alone, seg2 from v3 alone,
  # seg3 the ordinary mean of 11 and 1
  expect_equal(w, c(1, 11, 6), tolerance = 1e-6)
})

test_that("a missing width costs no ink", {
  d <- data.frame(
    x = 1:5,
    y = rep(c(1, 2), length.out = 5),
    w = c(5, NA, 5, 5, 5)
  )
  # every span still draws: the missing width costs only its own contribution
  gap <- vplot(d) |> mark_line(x = x, y = y, linewidth = w)
  expect_length(mark_widths(gap), nrow(d) - 1L)
})

test_that("a segment missing a width at both ends is dropped, keeping provenance", {
  d <- data.frame(
    x = 1:5,
    y = rep(c(1, 2), length.out = 5),
    w = c(5, NA, NA, 5, 5)
  )
  p <- vplot(d) |> mark_line(x = x, y = y, linewidth = w)
  # 4 spans, but the middle one has no known width at either end
  expect_length(mark_widths(p), 3L)
  b <- vellumplot:::.build_panels(p)
  sc <- b$scales
  r <- vellumplot:::.resolve_layers(p)
  wv <- vellumplot:::.mapped_linewidth(r[[1]], sc, 5)
  s <- vellumplot:::.seg_widths_path(sc, d$x, d$y, wv)
  expect_identical(s$row, c(1L, 3L, 4L)) # the dropped span leaves no stale row
})

test_that("an all-missing width draws nothing rather than an invisible batch", {
  d <- data.frame(x = 1:4, y = c(1, 2, 1, 2), w = rep(NA_real_, 4))
  p <- vplot(d) |> mark_line(x = x, y = y, linewidth = w)
  # every row is removed, with a warning, as ggplot2 removes them
  expect_warning(
    expect_length(mark_widths(p), 0L),
    "Removed 4 rows containing missing values",
    fixed = TRUE
  )
})

test_that("guides()/lims() on `linewidth` address the line-width scale", {
  skip_if_not_installed("igraph")
  # The split means `linewidth` no longer canonicalises to `edge_width`: a
  # graph's edges are addressed as `edge_width`. Locked so the redirection (and
  # the documented migration) cannot regress unnoticed.
  expect_identical(vellumplot:::.canonical_lim_aes("linewidth"), "linewidth")
  g <- igraph::make_ring(5)
  g <- igraph::set_edge_attr(g, "ew", value = seq_len(igraph::ecount(g)))
  base <- function() {
    vgraph(g, layout = "circle") |> mark_edges(linewidth = ew) |> mark_nodes()
  }
  # `edge_width` reaches the edge scale's domain; `linewidth` does not touch it
  b_edge <- vellumplot:::.build_panels(base() |> lims(edge_width = c(0, 40)))
  expect_equal(b_edge$scales$edge_width$range, c(0, 40))
  b_line <- vellumplot:::.build_panels(base() |> lims(linewidth = c(0, 40)))
  expect_false(isTRUE(all.equal(b_line$scales$edge_width$range, c(0, 40))))
})

# Bars on a continuous x axis train the scale on their edges, not only their
# centres, so the end bars are not clipped, as in ggplot2.

.xdomain <- function(p) vellumplot:::.build_panels(p)$scales$x$domain

test_that("bar edges widen a continuous x domain like ggplot2", {
  d <- data.frame(x = 1:4, y = c(3, 5, 2, 4))
  # edges 0.55..4.45, plus ggplot2's default 5% expansion of 3.9
  expect_equal(.xdomain(vplot(d) |> mark_bar(x = x, y = y)), c(0.355, 4.645))
  # a stat's own width (unequal spacing: 90% of the smallest gap)
  d2 <- data.frame(x = c(1, 1.5, 4), y = 1:3)
  expect_equal(
    .xdomain(vplot(d2) |> mark_bar(x = x, y = y)),
    c(0.775, 4.225) + c(-1, 1) * 0.05 * 3.45
  )
  # coord_flip trains the same data-x domain
  expect_equal(
    .xdomain(vplot(d) |> mark_bar(x = x, y = y) |> coord_flip()),
    c(0.355, 4.645)
  )
  # a reversed axis stays reversed
  expect_equal(
    .xdomain(vplot(d) |> mark_bar(x = x, y = y) |> scale_x_reverse()),
    c(4.645, 0.355)
  )
})

test_that("dodged bars and date bars widen the domain too", {
  dg <- data.frame(x = rep(1:3, 2), y = 1:6, g = rep(c("a", "b"), each = 3))
  expect_equal(
    .xdomain(vplot(dg) |> mark_bar(x = x, y = y, fill = g, position = "dodge")),
    c(0.55, 3.45) + c(-1, 1) * 0.05 * 2.9
  )
  dt <- data.frame(t = as.Date("2024-01-01") + c(0, 10, 20), y = 1:3)
  dom <- .xdomain(vplot(dt) |> mark_bar(x = t, y = y))
  t0 <- as.numeric(as.Date("2024-01-01"))
  expect_equal(dom, t0 + c(-4.5, 24.5) + c(-1, 1) * 0.05 * 29)
})

test_that("explicit limits, discrete axes and other marks are unchanged", {
  d <- data.frame(x = 1:4, y = c(3, 5, 2, 4))
  expect_equal(
    .xdomain(vplot(d) |> mark_bar(x = x, y = y) |> xlim(0, 5)),
    c(-0.25, 5.25)
  )
  expect_equal(.xdomain(vplot(d) |> mark_point(x = x, y = y)), c(0.85, 4.15))
  dd <- data.frame(x = c("a", "b"), y = 1:2)
  # a discrete axis already pads half a band each side
  expect_equal(.xdomain(vplot(dd) |> mark_bar(x = x, y = y)), c(0.5, 2.5))
})

# The drawn bars of panel 1, in scene units, ordered left to right.
.bar_rects <- function(p) {
  el <- vellum::vl_scene_model(vellum::as_vellum_scene(p))$elements
  r <- el[el$mark == "rect" & el$panel == "panel-1-1", ]
  r <- r[-which.max(r$w * r$h), ] # the panel background
  r[order(r$x), ]
}

test_that("mark_bar(width =) sizes the bars in data units, like ggplot2", {
  d <- data.frame(x = c(10, 20, 40), y = c(3, 5, 2))
  p <- vplot(d) |> mark_bar(x = x, y = y, width = 4)
  # ggplot2: geom_col(width = 4) spans 8..42, then the 5% expansion of 34
  expect_equal(.xdomain(p), c(8, 42) + c(-1, 1) * 0.05 * 34)
  r <- .bar_rects(p)
  per_unit <- diff(r$x[1:2]) / 10
  expect_equal(r$w / per_unit, rep(4, 3))
  # flipped and reversed axes train the same extent
  expect_equal(.xdomain(p |> coord_flip()), c(6.3, 43.7))
  expect_equal(.xdomain(p |> scale_x_reverse()), c(43.7, 6.3))
  # a categorical axis: the width is a fraction of the unit band
  dc <- data.frame(x = c("a", "b"), y = 1:2)
  rc <- .bar_rects(vplot(dc) |> mark_bar(x = x, y = y, width = 0.5))
  expect_equal(rc$w / diff(rc$x), c(0.5, 0.5))
})

test_that("a dodged bar width trains the extent ggplot2 draws", {
  dd <- data.frame(
    x = c(1, 2, 4, 1, 2),
    y = 1:5,
    g = c("a", "a", "a", "b", "b")
  )
  # ggplot2 layer_data(): bars span 0.8..4.2 (the lone bar at 4 keeps 0.4)
  p <- vplot(dd) |>
    mark_bar(x = x, y = y, fill = g, position = "dodge", width = 0.4)
  expect_equal(.xdomain(p), c(0.8, 4.2) + c(-1, 1) * 0.05 * 3.4)
  r <- .bar_rects(p)
  per_unit <- diff(r$x[c(1, 3)]) # the two "a" bars at x = 1 and 2
  expect_equal(r$w / per_unit, c(0.2, 0.2, 0.2, 0.2, 0.4))
  # a wider dodge span spreads the slots: 0.7..4.2, as position_dodge(0.8)
  p2 <- vplot(dd) |>
    mark_bar(
      x = x,
      y = y,
      fill = g,
      position = position_dodge(width = 0.8),
      width = 0.4
    )
  expect_equal(.xdomain(p2), c(0.7, 4.2) + c(-1, 1) * 0.05 * 3.5)
})

test_that("a date bar width is in days", {
  dt <- data.frame(t = as.Date("2024-01-01") + c(0, 30, 60), y = 1:3)
  dom <- .xdomain(vplot(dt) |> mark_bar(x = t, y = y, width = 10))
  t0 <- as.numeric(as.Date("2024-01-01"))
  expect_equal(dom, t0 + c(-5, 65) + c(-1, 1) * 0.05 * 70)
})

test_that("mark_bar() with a discrete y draws horizontal bars", {
  scene <- function(p) vellum::as_vellum_scene(p)
  # a horizontal count (no x) failed deep in the stacking; a numeric or date x
  # drew zero-height bars. Both now draw horizontal bars (test-compile-stat-orientation.R)
  expect_no_error(scene(vplot(mtcars) |> mark_bar(y = factor(cyl))))
  expect_no_error(scene(vplot(mtcars) |> mark_bar(y = factor(cyl), x = mpg)))
  expect_no_error(
    scene(
      vplot(data.frame(d = as.Date("2024-01-01") + 0:1, g = c("a", "b"))) |>
        mark_bar(x = d, y = g)
    )
  )
  expect_no_error(
    scene(vplot(mtcars) |> mark_bar(x = factor(cyl)) |> coord_flip())
  )
})

# mark_bar() + discrete position scale, size scale + size legend,
# and stacked legends.

bar_df <- data.frame(
  cat = factor(c("a", "b", "c")),
  val = c(3, 1, 2)
)

test_that("a bar chart renders with bars on a zero baseline", {
  p <- vplot(bar_df, width = 4, height = 3) |> mark_bar(x = cat, y = val)
  img <- render_px(p)
  # the grey panel is broken up by the default bar fill ("grey35")
  fill <- as.numeric(grDevices::col2rgb("grey35")) / 255
  expect_gt(count_near(img, fill, tol = 0.05), 0.03 * prod(dim(img)[1:2]))
})

test_that("a sqrt-scaled area renders", {
  d <- data.frame(x = 1:5, y = c(1, 4, 9, 16, 25))
  p <- vplot(d) |>
    mark_area(x = x, y = y) |>
    scale_y_continuous(transform = "sqrt")
  expect_renders(p)
})

test_that("a pie (theta = value) renders with a constant/short x", {
  d <- data.frame(cat = c("a", "b", "c"), val = c(3, 5, 2))
  expect_no_error(compile_plot(vplot(d) |> mark_pie(value = val, fill = cat)))
  expect_no_error(compile_plot(vplot(d) |> mark_donut(value = val, fill = cat)))
})

test_that("overlapping points of different colours paint in row order", {
  d <- data.frame(x = c(1, 2, 2), y = 1, g = c("a", "b", "a"))
  p <- vplot(d) |> mark_point(x = x, y = y, color = g, size = 6)
  s <- vellum::as_vellum_scene(p)
  # one grob for the layer, its points in row order
  pr <- attr(s, "vellumplot_provenance")
  pts <- Filter(function(e) identical(e$mark, "point"), pr)
  expect_length(pts, 1L)
  expect_equal(pts[[1]]$rows, 1:3)
  # the third row (a) is drawn last, on the second (b), as in ggplot2
  svg <- vellum::vl_scene_svg(s)
  layer <- regmatches(
    svg,
    regexpr('data-vellum-id="layer-1-point[^>]*>.*?</g>', svg, perl = TRUE)
  )
  fills <- regmatches(
    layer,
    gregexpr('(?<=fill=")#[0-9a-f]{6}', layer, perl = TRUE)
  )[[1]]
  sc <- vellumplot:::.build_panels(p)$scales$color
  hex <- function(x) {
    tolower(grDevices::rgb(t(grDevices::col2rgb(x)), maxColorValue = 255))
  }
  expect_equal(fills, hex(sc$map(c("a", "b", "a"))))
})

test_that("rows of different opacities paint in row order, as in ggplot2", {
  df <- data.frame(
    x = c(1, 2, 3),
    y = c(1, 3, 2),
    a = c(1, 0.4, 1),
    id = c("r1", "r2", "r3")
  )
  painted <- function(p) {
    el <- vellum::vl_scene_model(vellum::as_vellum_scene(p))$elements
    el$key[el$key %in% df$id]
  }
  expect_identical(
    painted(vplot(df) |> mark_point(x = x, y = y, alpha = a, data_id = id)),
    df$id
  )
  expect_identical(
    painted(
      vplot(df) |>
        mark_bar(x = x, y = y, alpha = a, data_id = id, stat = "identity")
    ),
    df$id
  )
  expect_identical(
    painted(
      vplot(df) |>
        mark_segment(
          x = x,
          y = y,
          xend = x + 1,
          yend = y,
          alpha = a,
          data_id = id
        )
    ),
    df$id
  )
})

test_that("mark_dotplot() dashes its dots' outlines with a linetype, as geom_dotplot()", {
  d <- data.frame(v = c(1, 1, 2.5, 4), g = c("a", "a", "b", "b"))
  # a constant line type is a parameter of the dots, not an unknown one
  expect_no_warning(
    p <- vplot(d) |>
      mark_dotplot(x = v, linetype = "dashed", fill = "white", binwidth = 1)
  )
  expect_identical(p@layers[[1]]@params$linetype, "dashed")
  svg <- plot_svg(p)
  expect_length(gregexpr("stroke-dasharray", svg)[[1]], 4L)
  # a mapped one trains a linetype scale and dashes the dots of its level
  expect_no_warning(
    q <- vplot(d) |> mark_dotplot(x = v, linetype = g, binwidth = 1)
  )
  expect_false(is.null(.build_panels(q)$scales$linetype))
  # two dots of "b" in the panel and one dashed key in the legend
  expect_length(gregexpr("stroke-dasharray", plot_svg(q))[[1]], 3L)
  # the dots stay one grob that paints them in row order, each with its own
  # line type, so overlapping dots layer as geom_dotplot()'s do
  g <- Filter(
    function(e) inherits(e$grob, "vellum::grob_points"),
    drawn_grobs(q)
  )
  expect_length(g, 1L)
  rows <- g[[1]]$rows
  expect_identical(rows, sort(rows))
  lty <- vapply(g[[1]]$grob@elty, paste, "", collapse = " ")
  expect_length(lty, length(rows))
  grp <- d$g[rows]
  expect_true(all(lty[grp == "a"] == lty[grp == "a"][1]))
  expect_true(all(lty[grp == "b"] != lty[grp == "a"][1]))
  # a point layer still ignores a line type
  expect_warning(
    vplot(d) |> mark_point(x = v, y = v, linetype = "dashed"),
    "Ignoring unknown parameters"
  )
})

test_that("mark_area() draws its line type on the outline", {
  d <- data.frame(
    x = rep(1:3, 2),
    y = c(1, 2, 3, 2, 3, 1),
    g = rep(c("p", "q"), each = 3)
  )
  a <- vplot(d[1:3, ]) |>
    mark_area(
      x = x,
      y = y,
      linetype = "dotted",
      fill = "white",
      color = "black"
    )
  lines <- Filter(
    function(e) inherits(e$grob, "vellum::grob_lines"),
    drawn_grobs(a)
  )
  expect_identical(lines[[1]]$grob@gp@lty, "dotted")
  # a mapped line type outlines each series in its own
  b <- vplot(d) |>
    mark_area(x = x, y = y, linetype = g, fill = g, color = "black")
  lines <- Filter(
    function(e) inherits(e$grob, "vellum::grob_lines"),
    drawn_grobs(b)
  )
  lty <- vapply(lines, function(e) e$grob@gp@lty, "")
  expect_length(unique(lty), 2L)
})
