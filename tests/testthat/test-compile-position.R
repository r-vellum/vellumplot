# Position adjustments (stack / fill / dodge / jitter).

mt <- transform(mtcars, cyl = factor(cyl), am = factor(am))

test_that("bars stack by default", {
  expect_identical(
    (vplot(mt) |> mark_bar(x = cyl, fill = am))@layers[[1]]@position,
    "stack"
  )
})

test_that("stacking assigns non-overlapping [ymin, ymax] spans summing to the group total", {
  p <- vplot(mt) |> mark_bar(x = cyl, fill = am)
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_false(is.null(r$values$ymin))
  # within each x the spans tile [0, total] with no gaps/overlap
  x <- as.character(r$values$x)
  for (xi in unique(x)) {
    rows <- which(x == xi)
    lo <- sort(r$values$ymin[rows])
    hi <- sort(r$values$ymax[rows])
    expect_equal(lo[1], 0)
    expect_equal(hi, c(lo[-1], max(hi))) # each ymax meets the next ymin
    expect_equal(max(hi), sum(table(mt$cyl, mt$am)[xi, ])) # = count in that x
  }
})

test_that("position = 'fill' normalises each x group to 1", {
  p <- vplot(mt) |> mark_bar(x = cyl, fill = am, position = "fill")
  r <- vellumplot:::.resolve_layers(p)[[1]]
  x <- as.character(r$values$x)
  tops <- vapply(
    unique(x),
    function(xi) max(r$values$ymax[x == xi]),
    numeric(1)
  )
  expect_equal(unname(tops), rep(1, length(tops)))
})

test_that("an ungrouped bar gets a 0..y span", {
  p <- vplot(data.frame(g = factor(c("a", "a", "b")))) |> mark_bar(x = g)
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_equal(r$values$ymin, c(0, 0))
  expect_equal(r$values$ymax, r$values$y)
})

test_that("stacked totals drive the y domain", {
  p <- vplot(mt) |> mark_bar(x = cyl, fill = am)
  sc <- vellumplot:::.build_panels(p)$scales
  expect_gte(sc$y$domain[2], max(table(mt$cyl)))
})

test_that("dodge and jitter are recorded and render", {
  expect_identical(
    (vplot(mt) |> mark_bar(x = cyl, fill = am, position = "dodge"))@layers[[
      1
    ]]@position,
    "dodge"
  )
  for (pos in c("dodge", "fill", "stack")) {
    expect_renders(vplot(mt) |> mark_bar(x = cyl, fill = am, position = pos))
  }
  expect_renders(vplot(mt) |> mark_point(x = cyl, y = mpg, position = "jitter"))
})

# --- Area stacking --------------------------------------------------
# mark_area() with a mapped fill stacks into a band by default, mirroring bars.

area_df <- data.frame(
  x = rep(1:4, times = 2),
  y = c(1, 2, 3, 4, 2, 1, 2, 1),
  g = factor(rep(c("a", "b"), each = 4))
)

test_that("mark_area() stacks by default", {
  expect_identical(
    (vplot(area_df) |> mark_area(x = x, y = y, fill = g))@layers[[1]]@position,
    "stack"
  )
})

test_that("stacked areas get non-overlapping [ymin, ymax] spans summing to the group total", {
  p <- vplot(area_df) |> mark_area(x = x, y = y, fill = g)
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_false(is.null(r$values$ymin))
  x <- as.character(r$values$x)
  for (xi in unique(x)) {
    rows <- which(x == xi)
    lo <- sort(r$values$ymin[rows])
    hi <- sort(r$values$ymax[rows])
    expect_equal(lo[1], 0)
    expect_equal(hi, c(lo[-1], max(hi))) # spans tile with no gap/overlap
    expect_equal(max(hi), sum(area_df$y[area_df$x == as.numeric(xi)]))
  }
})

test_that("area position = 'fill' normalises each x to 1", {
  p <- vplot(area_df) |> mark_area(x = x, y = y, fill = g, position = "fill")
  r <- vellumplot:::.resolve_layers(p)[[1]]
  x <- as.character(r$values$x)
  tops <- vapply(
    unique(x),
    function(xi) max(r$values$ymax[x == xi]),
    numeric(1)
  )
  expect_equal(unname(tops), rep(1, length(tops)))
})

test_that("an area with no fill mapping is unaffected by the stack default", {
  # One row per x and no group -> ymin = 0, ymax = y. (Rows sharing an x stack
  # even when ungrouped, as in ggplot2; see the signed-stack tests.)
  p <- vplot(area_df[area_df$g == "a", ]) |> mark_area(x = x, y = y)
  r <- vellumplot:::.resolve_layers(p)[[1]]
  expect_equal(r$values$ymin, rep(0, r$n))
  expect_equal(r$values$ymax, r$values$y)
})

test_that("stacked / filled / identity areas render", {
  for (pos in c("stack", "fill", "identity")) {
    expect_renders(
      vplot(area_df) |> mark_area(x = x, y = y, fill = g, position = pos)
    )
  }
})

test_that("a jitter seed makes the rendering reproducible", {
  p <- vplot(mt) |> mark_point(x = cyl, y = mpg, position = "jitter", seed = 42)
  a <- render_px(p)
  b <- render_px(p)
  expect_identical(a, b)
})

test_that("a jitter seed leaves the caller's RNG stream untouched", {
  p <- vplot(mt) |> mark_point(x = cyl, y = mpg, position = "jitter", seed = 1)
  set.seed(99)
  before <- runif(3)
  set.seed(99)
  render_px(p)
  after <- runif(3)
  expect_identical(before, after)
})

test_that("stack/dodge order follow factor levels, not alphabetical", {
  d <- data.frame(
    x = "p",
    g = factor(c("hi", "lo", "mid"), levels = c("lo", "mid", "hi"))
  )
  p <- vplot(d) |> mark_bar(x = x, fill = g)
  r <- vellumplot:::.resolve_layers(p)[[1]]
  # As ggplot2: the first level on top, the last at the bottom (legend order
  # read top-down), so bottom-to-top runs hi, mid, lo.
  ord <- order(r$values$ymin)
  expect_equal(as.character(r$values$fill)[ord], c("hi", "mid", "lo"))
})

# --- signed stacks, ungrouped duplicates, mismatched-x areas -----------------

stack_of <- function(p) {
  r <- vellumplot:::.resolve_layers(p)[[1]]
  as.data.frame(r$values[c("x", "y", "ymin", "ymax")])
}

test_that("positive and negative heights stack separately", {
  d <- data.frame(x = "a", y = c(2, -1, 3))
  s <- stack_of(vplot(d) |> mark_bar(x = x, y = y))
  expect_equal(s$ymin, c(0, -1, 2))
  expect_equal(s$ymax, c(2, 0, 5))
  # grouped too: negatives pile downward in the same group order
  d <- data.frame(
    x = "a",
    y = c(2, -1, 3, -2),
    g = factor(c("p", "p", "q", "q"))
  )
  s <- stack_of(vplot(d) |> mark_bar(x = x, y = y, fill = g))
  expect_equal(s$ymin, c(3, -3, 0, -2))
  expect_equal(s$ymax, c(5, -2, 3, 0))
})

test_that("position_fill() fills [0, 1] and [-1, 0] by sign", {
  d <- data.frame(
    x = "a",
    y = c(2, -1, 3, -2),
    g = factor(c("p", "p", "q", "q"))
  )
  s <- stack_of(vplot(d) |> mark_bar(x = x, y = y, fill = g, position = "fill"))
  expect_equal(range(s$ymin, s$ymax), c(-1, 1))
  expect_equal(s$ymax - s$ymin, c(0.4, 1 / 3, 0.6, 2 / 3))
})

test_that("ungrouped rows sharing an x stack in data order", {
  d <- data.frame(x = c("a", "a", "b"), y = c(1, 2, 4))
  s <- stack_of(vplot(d) |> mark_bar(x = x, y = y))
  expect_equal(s$ymin, c(0, 1, 0))
  expect_equal(s$ymax, c(1, 3, 4))
})

test_that("a continuous fill does not group, so its bars stack as ggplot2's", {
  d <- data.frame(
    x = c("a", "a", "b", "b", "b", "a"),
    y = c(1, 2, 3, 6, 2, -1),
    v = c(1, 2, 3, 4, 5, 6)
  )
  for (pos in c("stack", "fill")) {
    s <- stack_of(vplot(d) |> mark_bar(x = x, y = y, fill = v, position = pos))
    # in data order within each x, negative heights apart
    want <- if (pos == "stack") {
      list(ymin = c(0, 1, 0, 3, 9, -1), ymax = c(1, 3, 3, 9, 11, 0))
    } else {
      list(
        ymin = c(0, 1 / 3, 0, 3 / 11, 9 / 11, -1),
        ymax = c(1 / 3, 1, 3 / 11, 9 / 11, 1, 0)
      )
    }
    expect_equal(s$ymin, want$ymin, info = pos)
    expect_equal(s$ymax, want$ymax, info = pos)
    skip_if_not_installed("ggplot2")
    g <- ggplot2::layer_data(
      ggplot2::ggplot(d, ggplot2::aes(x, y, fill = v)) +
        ggplot2::geom_col(position = pos)
    )
    expect_equal(s$ymin, g$ymin, info = pos)
    expect_equal(s$ymax, g$ymax, info = pos)
  }
})

test_that("a stacked label sits inside its signed span", {
  d <- data.frame(x = "a", y = c(2, -1), lab = c("u", "d"))
  r <- vellumplot:::.resolve_layers(
    vplot(d) |>
      mark_text(x = x, y = y, label = lab, position = position_stack(0.5))
  )[[1]]
  expect_equal(r$values$y, c(1, -0.5))
})

test_that("areas at different x are interpolated onto the union and stack", {
  d <- data.frame(
    x = c(1, 2, 3, 1.5, 2.5),
    y = c(1, 2, 3, 4, 4),
    g = factor(c("a", "a", "a", "b", "b"))
  )
  r <- vellumplot:::.resolve_layers(
    vplot(d) |> mark_area(x = x, y = y, fill = g, tooltip = y)
  )[[1]]
  v <- as.data.frame(r$values[c("x", "y", "fill", "ymin", "ymax")])
  # a (first level) sits on b at every x where b exists
  a <- v[v$fill == "a", ]
  b <- v[v$fill == "b", ]
  at <- function(df, xx) df[abs(df$x - xx) < 1e-9, ]
  expect_equal(at(a, 2)$ymin, at(b, 2)$ymax)
  expect_equal(at(b, 2)$ymax, 4) # b interpolated at a's x
  expect_equal(at(a, 1.5)$ymin, 4)
  expect_equal(at(a, 1.5)$ymax, 4 + 1.5) # a interpolated at b's x
  expect_equal(at(a, 1)$ymin, 0) # outside b's range: on the baseline
  # b drops to zero just outside its edges
  expect_true(all(b$y[b$x < 1.5 | b$x > 2.5] == 0))
  # every added row is keyed back to source rows, and styles follow the group
  expect_length(r$stat_map$members, r$n)
  expect_true(all(lengths(r$values[c("x", "y", "fill")]) == r$n))
  expect_length(r$meta$data_id, r$n)
})

test_that("areas sharing their x values are not re-gridded", {
  r <- vellumplot:::.resolve_layers(
    vplot(area_df) |> mark_area(x = x, y = y, fill = g)
  )[[1]]
  expect_equal(r$n, nrow(area_df))
  expect_null(r$stat_map)
})

test_that("mismatched-x date areas keep their date x", {
  d <- data.frame(
    x = as.Date("2024-01-01") + c(0, 2, 4, 1, 3),
    y = 1,
    g = factor(c("a", "a", "a", "b", "b"))
  )
  r <- vellumplot:::.resolve_layers(
    vplot(d) |> mark_area(x = x, y = y, fill = g)
  )[[1]]
  expect_s3_class(r$values$x, "Date")
  expect_gt(r$n, nrow(d))
  expect_renders(vplot(d) |> mark_area(x = x, y = y, fill = g))
})

# Positions on every mark: the shared dodge math, the generic draw-time step,
# the unsupported-position error, and grouped distribution marks.

# Element centres (device x) of one layer's grobs, from the scene model.
layer_x <- function(p, prefix, mark) {
  el <- vellum::vl_scene_model(as_vellum_scene(p))$elements
  el <- el[!is.na(el$id) & startsWith(el$id, prefix) & el$mark == mark, ]
  round(el$x, 3)
}

summ <- data.frame(
  cat = rep(c("a", "b"), each = 2),
  g = rep(c("x", "y"), 2),
  m = c(3, 5, 4, 2),
  se = c(0.5, 0.4, 0.6, 0.3)
)

test_that("dodged error bars sit over dodged bars", {
  p <- vplot(summ) |>
    mark_bar(x = cat, y = m, fill = g, position = "dodge") |>
    mark_errorbar(
      x = cat,
      ymin = m - se,
      ymax = m + se,
      group = g,
      # as in ggplot2, a narrow cap dodges across its own width unless given
      # the bars'
      position = position_dodge(width = 0.9),
      width = 0.3
    )
  bars <- layer_x(p, "layer-1-bar", "rect")
  bars_x <- sort(unique(bars))
  err <- sort(unique(layer_x(p, "layer-2-errorbar", "segment")))
  expect_length(bars_x, 4L)
  expect_equal(err, bars_x)
  # the same for the other range marks
  for (mk in c(mark_linerange, mark_pointrange)) {
    q <- vplot(summ) |>
      mark_bar(x = cat, y = m, fill = g, position = "dodge") |>
      mk(
        x = cat,
        y = m,
        ymin = m - se,
        ymax = m + se,
        color = g,
        position = position_dodge(width = 0.9)
      )
    el <- vellum::vl_scene_model(as_vellum_scene(q))$elements
    el <- el[!is.na(el$id) & startsWith(el$id, "layer-2-"), ]
    expect_true(all(round(el$x, 3) %in% bars_x))
  }
})

test_that("horizontal range marks dodge along y, their category axis", {
  # native positions after the draw-time step: each category's two groups sit
  # a quarter of the bar width either side of it; the value axis is untouched
  native <- function(p) {
    L <- vellumplot:::.resolve_layers(p)[[1]]
    sc <- vellumplot:::.build_panels(p)$scales
    vellumplot:::.position_native(L, sc)
  }
  for (mk in c(mark_errorbar, mark_linerange, mark_pointrange)) {
    p <- vplot(summ) |>
      mk(
        y = cat,
        x = m,
        xmin = m - se,
        xmax = m + se,
        color = g,
        orientation = "y",
        # a line / point range has no width of its own
        position = position_dodge(width = 0.9)
      )
    out <- native(p)
    expect_equal(out$L$values$y, c(0.775, 1.225, 1.775, 2.225))
    expect_equal(out$L$values$xmin, summ$m - summ$se)
    expect_equal(out$L$values$xmax, summ$m + summ$se)
    expect_identical(
      out$scales$x$map,
      vellumplot:::.build_panels(p)$scales$x$map
    )
  }
  # the drawn bars: four distinct y positions, and a cap narrowed to its slot
  p <- vplot(summ) |>
    mark_errorbar(
      y = cat,
      xmin = m - se,
      xmax = m + se,
      group = g,
      orientation = "y",
      position = position_dodge(width = 0.9),
      width = 0.3
    )
  el <- vellum::vl_scene_model(as_vellum_scene(p))$elements
  el <- el[!is.na(el$id) & startsWith(el$id, "layer-1-errorbar"), ]
  bar <- el[el$h == 0, ]
  cap <- el[el$w == 0, ]
  expect_length(unique(round(bar$y, 3)), 4L)
  # with the box plot's dodge width, the same centres as a horizontal dodged
  # box plot
  raw <- data.frame(
    cat = rep(summ$cat, each = 5),
    g = rep(summ$g, each = 5),
    v = rep(summ$m, each = 5) + rep(-2:2, 4) * 0.1
  )
  bx <- vplot(raw) |>
    mark_boxplot(y = cat, x = v, fill = g, position = "dodge")
  q <- vplot(raw) |>
    mark_errorbar(
      y = cat,
      xmin = v - 1,
      xmax = v + 1,
      group = g,
      orientation = "y",
      position = position_dodge(width = 0.75)
    )
  dy <- function(p) {
    L <- vellumplot:::.resolve_layers(p)[[1]]
    sc <- vellumplot:::.build_panels(p)$scales
    list(L = L, sc = sc)
  }
  b <- dy(bx)
  cells <- vellumplot:::.by_category(b$L, b$sc, "y", span = 0.75)
  centres <- sort(unique(vapply(cells, function(cl) cl$centre, 1)))
  expect_equal(sort(unique(native(q)$L$values$y)), centres)
  # each cap fits inside its slot
  expect_true(all(cap$h < min(diff(sort(unique(bar$y))))))
})

test_that("text stacks onto stacked bars, at position_stack(vjust =)", {
  base <- vplot(summ) |> mark_bar(x = cat, y = m, fill = g)
  top <- vellumplot:::.resolve_layers(
    base |> mark_text(x = cat, y = m, label = m, group = g, position = "stack")
  )[[2]]
  # ggplot2 order: the last group (y) at the bottom, the first (x) on top
  expect_equal(top$values$y, c(8, 5, 6, 2))
  mid <- vellumplot:::.resolve_layers(
    base |>
      mark_text(
        x = cat,
        y = m,
        label = m,
        group = g,
        position = position_stack(vjust = 0.5)
      )
  )[[2]]
  expect_equal(mid$values$y, c(6.5, 2.5, 4, 1))
  # fill normalises the stack to 1, like the bars
  # a text does not draw fill; as in ggplot2 it warns, yet still groups
  expect_warning(
    fl <- vellumplot:::.resolve_layers(
      vplot(summ) |>
        mark_text(x = cat, y = m, label = m, fill = g, position = "fill")
    )[[1]],
    "Ignoring unknown aesthetics: fill"
  )
  expect_equal(fl$values$y, c(1, 5 / 8, 1, 2 / 6))
})

test_that("text and labels dodge with the bars they annotate", {
  for (mk in c(mark_text, mark_label)) {
    p <- vplot(summ) |>
      mark_bar(x = cat, y = m, fill = g, position = "dodge") |>
      mk(
        x = cat,
        y = m,
        label = m,
        group = g,
        position = position_dodge(width = 0.9)
      )
    r <- vellumplot:::.resolve_layers(p)
    sc <- vellumplot:::.train_scales(p, r)
    pn <- vellumplot:::.position_native(r[[2]], sc)
    band <- sc$x$band_width
    # the generic step moves x onto the bar slots: +/- a quarter of the bar
    # width (90% of the band) for 2 groups
    expect_equal(
      pn$L$values$x,
      sc$x$map(summ$cat) + c(-1, 1, -1, 1) * 0.9 * band / 4
    )
    # and hands the emitter an identity x map over the shifted positions
    expect_equal(pn$scales$x$map(pn$L$values$x), pn$L$values$x)
  }
})

test_that("every mark constructor takes `position` as a formal argument", {
  ns <- asNamespace("vellumplot")
  marks <- grep("^mark_", getNamespaceExports("vellumplot"), value = TRUE)
  # decorations use `position` for a panel corner; composites forward `...`
  marks <- setdiff(
    marks,
    c(
      "mark_scalebar",
      "mark_compass",
      "mark_raincloud",
      "mark_pie",
      "mark_donut",
      "mark_chord",
      "mark_hierarchy",
      "mark_sankey"
    )
  )
  has <- vapply(
    marks,
    function(f) "position" %in% names(formals(get(f, ns))),
    logical(1)
  )
  expect_true(all(has), info = paste(marks[!has], collapse = ", "))
})

test_that("a position a mark does not support is an error naming the mark", {
  expect_error(
    vplot(summ) |> mark_line(x = cat, y = m, position = "dodge"),
    class = "rlang_error",
    regexp = "mark_line.*does not support.*dodge"
  )
  expect_snapshot(
    error = TRUE,
    vplot(summ) |>
      mark_errorbar(x = cat, ymin = m, ymax = m, position = "stack")
  )
  expect_snapshot(
    error = TRUE,
    vplot(summ) |> mark_text(x = cat, y = m, label = m, position = "dodgy")
  )
  # identity and nudge are accepted everywhere
  expect_no_error(vplot(summ) |> mark_rule(y = m, position = "identity"))
  expect_no_error(
    vplot(summ) |>
      mark_segment(x = 1, y = m, xend = 2, yend = m, position = "nudge")
  )
})

test_that("grouped box plots draw one dodged box per sub-group", {
  p <- vplot(mtcars) |>
    mark_boxplot(x = factor(cyl), y = mpg, fill = factor(am))
  boxes <- layer_x(p, "layer-1-boxplot", "rect")
  expect_length(boxes, 6L)
  # each box keys exactly its (cyl, am) cell's rows
  pr <- provenance_of(p, "boxplot")
  cells <- split(
    seq_len(nrow(mtcars)),
    list(mtcars$am, mtcars$cyl),
    drop = TRUE
  )
  keyed <- unique(lapply(pr, function(e) sort(e$rows)))
  expect_true(all(vapply(
    cells,
    function(r) any(vapply(keyed, identical, logical(1), sort(r))),
    logical(1)
  )))
  # violins and slab-intervals split the same way
  pv <- vplot(mtcars) |>
    mark_violin(x = factor(cyl), y = mpg, fill = factor(am))
  expect_length(provenance_of(pv, "violin"), 6L)
  # a ridgeline overlays its sub-groups on the shared baseline
  pr2 <- vplot(mtcars) |>
    mark_ridgeline(x = mpg, y = factor(cyl), fill = factor(am))
  expect_length(quiet_ridges(provenance_of(pr2, "ridgeline")), 6L)
})

test_that("box plots use ggplot2 colour semantics: color strokes, fill fills", {
  paint <- function(p) {
    r <- vellumplot:::.resolve_layers(p)
    sc <- vellumplot:::.train_scales(p, r)
    vellumplot:::.dist_paint(r[[1]], sc, "white")
  }
  col_only <- paint(
    vplot(mtcars) |> mark_boxplot(x = factor(cyl), y = mpg, color = factor(am))
  )
  expect_true(all(col_only$fill == "white"))
  expect_length(unique(col_only$col), 2L)
  fill_only <- paint(
    vplot(mtcars) |> mark_boxplot(x = factor(cyl), y = mpg, fill = factor(am))
  )
  expect_length(unique(fill_only$fill), 2L)
  expect_true(all(fill_only$col == "grey20"))
  # a colour-only box plot's legend key is an outlined box
  r <- vellumplot:::.resolve_layers(
    vplot(mtcars) |> mark_boxplot(x = factor(cyl), y = mpg, color = factor(am))
  )
  expect_identical(vellumplot:::.key_glyph_for_aes(r, "color"), "outline")
})

# --- dodge by the groups present at each x ---------------------------

# Data-space centres and widths of layer 1's `mark` elements: a reference point
# layer at the three cyl categories turns device x into category units.
dodge_geom <- function(p, mark) {
  p <- p |>
    mark_point(x = cyl, y = 0, data = data.frame(cyl = factor(c(4, 6, 8))))
  el <- vellum::vl_scene_model(as_vellum_scene(p))$elements
  el <- el[!is.na(el$id), ]
  ref <- sort(unique(el$x[startsWith(el$id, "layer-2")]))
  s <- ref[2] - ref[1]
  g <- el[startsWith(el$id, "layer-1") & el$mark == mark, ]
  out <- unique(round(data.frame(x = 1 + (g$x - ref[1]) / s, w = g$w / s), 4))
  out[order(out$x), ]
}

dodge_cars <- function() {
  d <- mtcars
  d$cyl <- factor(d$cyl)
  d$gear <- factor(d$gear)
  d
}

test_that("dodged bars split the width between the groups present at an x", {
  d <- dodge_cars()
  # cyl = 8 has no gear-4 cars: two wider bars, centred (ggplot2's layer_data)
  g <- dodge_geom(
    vplot(d) |> mark_bar(x = cyl, fill = gear, position = "dodge"),
    "rect"
  )
  expect_equal(g$x, c(0.7, 1, 1.3, 1.7, 2, 2.3, 2.775, 3.225))
  expect_equal(g$w, c(rep(0.3, 6), 0.45, 0.45))
  # preserve = "single": every bar one group wide, packed from the left
  g <- dodge_geom(
    vplot(d) |>
      mark_bar(
        x = cyl,
        fill = gear,
        position = position_dodge(preserve = "single")
      ),
    "rect"
  )
  expect_equal(g$x, c(0.7, 1, 1.3, 1.7, 2, 2.3, 2.7, 3))
  expect_equal(g$w, rep(0.3, 8))
})

test_that("dodged boxes and points follow the groups present, as ggplot2", {
  d <- dodge_cars()
  g <- dodge_geom(
    vplot(d) |> mark_boxplot(x = cyl, y = mpg, fill = gear, position = "dodge"),
    "rect"
  )
  expect_equal(g$x, c(0.75, 1, 1.25, 1.75, 2, 2.25, 2.8125, 3.1875))
  expect_equal(g$w, c(rep(0.25, 6), 0.375, 0.375))
  g <- dodge_geom(
    vplot(d) |>
      mark_point(
        x = cyl,
        y = mpg,
        color = gear,
        position = position_dodge(width = 0.75)
      ),
    "point"
  )
  expect_equal(
    sort(unique(g$x)),
    c(0.75, 1, 1.25, 1.75, 2, 2.25, 2.8125, 3.1875)
  )
  g <- dodge_geom(
    vplot(d) |>
      mark_point(
        x = cyl,
        y = mpg,
        color = gear,
        position = position_jitterdodge(jitter.width = 0)
      ),
    "point"
  )
  expect_equal(
    sort(unique(g$x)),
    c(0.75, 1, 1.25, 1.75, 2, 2.25, 2.8125, 3.1875)
  )
})

test_that("dodge geometry matches ggplot2's layer_data()", {
  skip_if_not_installed("ggplot2")
  d <- dodge_cars()
  gg <- function(p) {
    ld <- ggplot2::layer_data(p)
    out <- unique(round(data.frame(x = ld$x, w = ld$xmax - ld$xmin), 4))
    out[order(out$x), ]
  }
  aes <- ggplot2::aes
  for (pres in c("total", "single")) {
    v <- dodge_geom(
      vplot(d) |>
        mark_bar(
          x = cyl,
          fill = gear,
          position = position_dodge(preserve = pres)
        ),
      "rect"
    )
    g <- gg(
      ggplot2::ggplot(d, aes(cyl, fill = gear)) +
        ggplot2::geom_bar(position = ggplot2::position_dodge(preserve = pres))
    )
    expect_equal(v, g, ignore_attr = TRUE, info = pres)
    v <- dodge_geom(
      vplot(d) |>
        mark_boxplot(
          x = cyl,
          y = mpg,
          fill = gear,
          position = position_dodge(preserve = pres)
        ),
      "rect"
    )
    g <- gg(
      ggplot2::ggplot(d, aes(cyl, mpg, fill = gear)) +
        ggplot2::geom_boxplot(
          position = ggplot2::position_dodge(preserve = pres)
        )
    )
    expect_equal(v, g, ignore_attr = TRUE, info = pres)
  }
  v <- dodge_geom(
    vplot(d) |> mark_bar(x = cyl, fill = gear, position = "dodge2"),
    "rect"
  )
  g <- gg(
    ggplot2::ggplot(d, aes(cyl, fill = gear)) +
      ggplot2::geom_bar(position = "dodge2")
  )
  expect_equal(v, g, ignore_attr = TRUE)
})

test_that("position_dodge() checks `preserve`", {
  expect_identical(position_dodge()$dodge_preserve, "total")
  expect_error(position_dodge(preserve = "all"), "preserve")
})

# ggplot2 counts preserve = "single" groups over the whole layer.
# Native (data-unit) xmin / xmax of a faceted plot's rects, per panel.
facet_rects <- function(p) {
  m <- vellum::vl_scene_model(as_vellum_scene(p))
  e <- m$elements
  e <- e[!is.na(e$id) & startsWith(e$id, "layer-1") & e$mark == "rect", ]
  do.call(
    rbind,
    lapply(split(e, e$panel), function(r) {
      pn <- m$panels[m$panels$name == r$panel[1], ]
      f <- function(px) {
        pn$xscale_lo +
          (px - pn$x0) / (pn$x1 - pn$x0) * (pn$xscale_hi - pn$xscale_lo)
      }
      data.frame(
        panel = r$panel,
        xmin = round(f(r$x0), 4),
        xmax = round(f(r$x1), 4)
      )
    })
  )
}

test_that("preserve = 'single' sizes slots from the fullest x of every panel", {
  d <- dodge_cars()
  d$vs <- factor(d$vs)
  p <- vplot(d) |>
    mark_bar(
      x = cyl,
      fill = gear,
      position = position_dodge(preserve = "single")
    ) |>
    facet_wrap(~vs)
  r <- facet_rects(p)
  # vs = 1 has three gears at cyl 4, so every bar in both panels is 0.9 / 3
  expect_equal(unique(round(r$xmax - r$xmin, 4)), 0.3)
  # panel 1 (vs = 0): cyl 6 holds gears 4 and 5, packed from the left
  p1 <- r[r$panel == "panel-1-1", ]
  expect_equal(sort(p1$xmin), c(0.55, 1.55, 1.85, 2.55, 2.85))
  skip_if_not_installed("ggplot2")
  ld <- ggplot2::layer_data(
    ggplot2::ggplot(d, ggplot2::aes(cyl, fill = gear)) +
      ggplot2::geom_bar(
        position = ggplot2::position_dodge(preserve = "single")
      ) +
      ggplot2::facet_wrap(~vs)
  )
  g <- ld[order(ld$PANEL, ld$xmin), c("xmin", "xmax")]
  v <- r[order(r$panel, r$xmin), c("xmin", "xmax")]
  expect_equal(v, g, ignore_attr = TRUE)
})

test_that("jitterdodge jitters 0.4 * resolution / (groups + 2), not vertically", {
  set.seed(3)
  n <- 600
  d <- data.frame(
    x = factor(sample(c("a", "b", "c"), n, TRUE)),
    g = factor(sample(c("p", "q", "r"), n, TRUE)),
    y = round(runif(n) * 10)
  )
  p <- vplot(d) |> mark_point(x = x, y = y, color = g, position = "jitterdodge")
  m <- vellum::vl_scene_model(as_vellum_scene(p))
  e <- m$elements
  e <- e[!is.na(e$id) & startsWith(e$id, "layer-1") & e$mark == "point", ]
  pn <- m$panels[m$panels$name == "panel-1-1", ]
  fx <- function(px) {
    pn$xscale_lo +
      (px - pn$x0) / (pn$x1 - pn$x0) * (pn$xscale_hi - pn$xscale_lo)
  }
  # distance from the nearest dodged slot centre (3 slots of 0.25 per x)
  x <- fx(e$x)
  base <- round(x)
  centre <- base + (floor((x - base + 0.375) / 0.25) + 0.5) * 0.25 - 0.375
  amp <- max(abs(x - centre))
  expect_lte(amp, 0.4 / 5 + 1e-6)
  expect_gt(amp, 0.4 / 5 * 0.9)
  # no vertical jitter: every point keeps its data row's height
  expect_identical(length(unique(round(e$y, 3))), length(unique(d$y)))
})

# position_dodge2() slots every row, not every group, and a dodge of
# a mark with no width of its own needs one, as in ggplot2 4.0.3.

# the draw-time positions (native) and widths of a mark that dodges in the
# generic step (error bars, text)
d2_native <- function(p) {
  ns <- asNamespace("vellumplot")
  b <- suppressWarnings(ns$.build_panels(p))
  pp <- b$panels[[1]]
  L <- pp$resolved[[1]]
  sc <- b$scales
  sc$x <- pp$x_sc
  sc$y <- pp$y_sc
  pn <- ns$.position_native(L, sc)
  out <- data.frame(
    x = round(rep_len(pn$scales$x$map(pn$L$values$x), L$n), 4),
    w = round(rep_len(pn$L$values$width %||% NA_real_, L$n), 4)
  )
  out[do.call(order, out), ]
}

d2_gg_native <- function(g) {
  d <- suppressWarnings(ggplot2::layer_data(g))
  w <- if (is.null(d$xmax)) NA_real_ else d$xmax - d$xmin
  out <- data.frame(x = round(as.numeric(d$x), 4), w = round(w, 4))
  out[do.call(order, out), ]
}

d2_data <- function() {
  data.frame(
    x = factor(rep(c("a", "b"), each = 4)),
    g = factor(rep(c("p", "p", "q", "q"), 2)),
    y = c(1, 2, 3, 4, 2, 3, 1, 5),
    w = c(0.4, 0.8, 0.4, 0.8, 0.9, 0.9, 0.3, 0.3)
  )
}

test_that("dodge2 gives every row its own slot", {
  d <- d2_data()
  r <- d2_rects(
    vplot(d) |> mark_bar(x = x, y = y, fill = g, position = "dodge2")
  )
  # two rows per group at each x: four slots of 0.225, padded to 0.2025
  expect_equal(r$xmax - r$xmin, rep(0.2025, 8), tolerance = 1e-3)
  expect_equal(
    sort((r$xmin + r$xmax) / 2),
    c(0.6625, 0.8875, 1.1125, 1.3375, 1.6625, 1.8875, 2.1125, 2.3375),
    tolerance = 1e-3
  )
  skip_if_not_installed("ggplot2")
  aes <- ggplot2::aes
  cases <- list(
    vertical = list(
      vplot(d) |> mark_bar(x = x, y = y, fill = g, position = "dodge2"),
      ggplot2::ggplot(d, aes(x, y, fill = g)) +
        ggplot2::geom_col(position = "dodge2")
    ),
    horizontal = list(
      vplot(d) |> mark_bar(y = x, x = y, fill = g, position = "dodge2"),
      ggplot2::ggplot(d, aes(y, x, fill = g)) +
        ggplot2::geom_col(position = "dodge2")
    ),
    padding = list(
      vplot(d) |>
        mark_bar(
          x = x,
          y = y,
          fill = g,
          position = position_dodge2(padding = 0.3)
        ),
      ggplot2::ggplot(d, aes(x, y, fill = g)) +
        ggplot2::geom_col(position = ggplot2::position_dodge2(padding = 0.3))
    ),
    # a mapped width: each row's slot is its own width over the rows there
    varwidth = list(
      vplot(d) |>
        mark_bar(x = x, y = y, fill = g, width = w, position = "dodge2"),
      ggplot2::ggplot(d, aes(x, y, fill = g, width = w)) +
        ggplot2::geom_col(position = "dodge2")
    ),
    # nothing to dodge: no padding, the bars keep their full width
    lone = list(
      vplot(d[c(1, 5), ]) |> mark_bar(x = x, y = y, position = "dodge2"),
      ggplot2::ggplot(d[c(1, 5), ], aes(x, y)) +
        ggplot2::geom_col(position = "dodge2")
    )
  )
  for (nm in names(cases)) {
    expect_equal(
      d2_rects(cases[[nm]][[1]]),
      d2_gg_rects(cases[[nm]][[2]]),
      tolerance = 1e-3,
      info = nm
    )
  }
})

test_that("dodge2 boxes pad only when a category holds several", {
  skip_if_not_installed("ggplot2")
  m <- mtcars
  m$cyl <- factor(m$cyl)
  m$gear <- factor(m$gear)
  aes <- ggplot2::aes
  gb <- ggplot2::geom_boxplot
  cases <- list(
    by_gear = list(
      vplot(m) |> mark_boxplot(x = cyl, y = mpg, fill = gear),
      ggplot2::ggplot(m, aes(cyl, mpg, fill = gear)) + gb()
    ),
    # one box per category: full width, as ggplot2
    fill_is_x = list(
      vplot(m) |> mark_boxplot(x = cyl, y = mpg, fill = cyl),
      ggplot2::ggplot(m, aes(cyl, mpg, fill = cyl)) + gb()
    ),
    padding = list(
      vplot(m) |>
        mark_boxplot(
          x = cyl,
          y = mpg,
          fill = gear,
          position = position_dodge2(padding = 0.4)
        ),
      ggplot2::ggplot(m, aes(cyl, mpg, fill = gear)) +
        gb(position = ggplot2::position_dodge2(padding = 0.4))
    )
  )
  for (nm in names(cases)) {
    expect_equal(
      d2_x(d2_rects(cases[[nm]][[1]])),
      d2_x(d2_gg_rects(cases[[nm]][[2]])),
      tolerance = 1e-3,
      info = nm
    )
  }
  expect_equal(
    d2_y(d2_rects(vplot(m) |> mark_boxplot(y = cyl, x = mpg, fill = cyl))),
    d2_y(d2_gg_rects(ggplot2::ggplot(m, aes(mpg, cyl, fill = cyl)) + gb())),
    tolerance = 1e-3
  )
  # a count bar whose fill is its own category has nothing to dodge
  expect_equal(
    d2_rects(vplot(m) |> mark_bar(x = cyl, fill = cyl, position = "dodge2")),
    d2_gg_rects(
      ggplot2::ggplot(m, aes(cyl, fill = cyl)) +
        ggplot2::geom_bar(position = "dodge2")
    ),
    tolerance = 1e-3
  )
})

test_that("dodged error bars split their own width, per row under dodge2", {
  skip_if_not_installed("ggplot2")
  d <- d2_data()
  aes <- ggplot2::aes
  ge <- ggplot2::geom_errorbar
  # dodge2: one slot per row
  expect_equal(
    d2_native(
      vplot(d) |>
        mark_errorbar(
          x = x,
          ymin = y - 1,
          ymax = y + 1,
          color = g,
          position = "dodge2"
        )
    ),
    d2_gg_native(
      ggplot2::ggplot(d, aes(x, ymin = y - 1, ymax = y + 1, colour = g)) +
        ge(position = "dodge2")
    ),
    ignore_attr = TRUE
  )
  # dodge with no width: the groups share the bars' own width
  expect_equal(
    d2_native(
      vplot(d) |>
        mark_errorbar(
          x = x,
          ymin = y - 1,
          ymax = y + 1,
          color = g,
          width = 0.2,
          position = "dodge"
        )
    ),
    d2_gg_native(
      ggplot2::ggplot(d, aes(x, ymin = y - 1, ymax = y + 1, colour = g)) +
        ge(width = 0.2, position = "dodge")
    ),
    ignore_attr = TRUE
  )
})

test_that("a dodge without a width leaves width-less marks put", {
  m <- mtcars
  m$cyl <- factor(m$cyl)
  m$gear <- factor(m$gear)
  for (pos in c("dodge", "dodge2")) {
    expect_warning(
      p <- vplot(m) |>
        mark_point(x = cyl, y = mpg, color = gear, position = pos),
      class = "vellumplot_dodge_width"
    )
    expect_warning(
      vplot(m) |> mark_point(x = cyl, y = mpg, color = gear, position = pos),
      paste0("position_", pos, "(width = ...)"),
      fixed = TRUE
    )
    el <- vellum::vl_scene_model(as_vellum_scene(p))$elements
    el <- el[!is.na(el$id) & startsWith(el$id, "layer-1"), ]
    # every point of a category on one x
    expect_length(unique(round(el$x, 6)), 3L)
  }
  d <- d2_data()
  for (mk in c("text", "label", "linerange", "pointrange")) {
    lay <- switch(
      mk,
      text = function(p, pos) {
        mark_text(p, x = x, y = y, label = g, color = g, position = pos)
      },
      label = function(p, pos) {
        mark_label(p, x = x, y = y, label = g, color = g, position = pos)
      },
      linerange = function(p, pos) {
        mark_linerange(
          p,
          x = x,
          ymin = y - 1,
          ymax = y + 1,
          color = g,
          position = pos
        )
      },
      pointrange = function(p, pos) {
        mark_pointrange(
          p,
          x = x,
          y = y,
          ymin = y - 1,
          ymax = y + 1,
          color = g,
          position = pos
        )
      }
    )
    expect_warning(
      p <- lay(vplot(d), "dodge"),
      class = "vellumplot_dodge_width",
      info = mk
    )
    expect_equal(sort(unique(d2_native(p)$x)), c(1, 2), info = mk)
    # with a width it dodges, without a warning
    expect_no_warning(
      p <- lay(vplot(d), position_dodge(width = 0.8))
    )
    expect_length(unique(d2_native(p)$x), 4L)
  }
  # error bars and bars have a width of their own: no warning
  expect_no_warning(
    vplot(d) |>
      mark_errorbar(
        x = x,
        ymin = y - 1,
        ymax = y + 1,
        color = g,
        position = "dodge"
      )
  )
})

test_that("dodged points and text match ggplot2's layer_data()", {
  skip_if_not_installed("ggplot2")
  m <- mtcars
  m$cyl <- factor(m$cyl)
  m$gear <- factor(m$gear)
  aes <- ggplot2::aes
  pts <- function(p, axis = "x") {
    mm <- vellum::vl_scene_model(as_vellum_scene(p))
    pn <- mm$panels[mm$panels$name == "panel-1-1", ]
    el <- mm$elements
    el <- el[!is.na(el$id) & startsWith(el$id, "layer-1-"), ]
    v <- if (axis == "x") {
      pn$xscale_lo +
        (el$x - pn$px0) / (pn$px1 - pn$px0) * (pn$xscale_hi - pn$xscale_lo)
    } else {
      pn$yscale_lo +
        (pn$py1 - el$y) / (pn$py1 - pn$py0) * (pn$yscale_hi - pn$yscale_lo)
    }
    sort(round(v, 3))
  }
  gpts <- function(g, axis = "x") {
    sort(round(as.numeric(suppressWarnings(ggplot2::layer_data(g))[[axis]]), 3))
  }
  gp <- ggplot2::geom_point
  # dodge2 with a width: one slot per point, as ggplot2
  expect_equal(
    pts(
      vplot(m) |>
        mark_point(
          x = cyl,
          y = mpg,
          color = gear,
          position = position_dodge2(width = 0.6)
        )
    ),
    gpts(
      ggplot2::ggplot(m, aes(cyl, mpg, colour = gear)) +
        gp(position = ggplot2::position_dodge2(width = 0.6))
    )
  )
  expect_equal(
    pts(
      vplot(m) |>
        mark_point(
          y = cyl,
          x = mpg,
          color = gear,
          position = position_dodge2(width = 0.6)
        ),
      "y"
    ),
    gpts(
      ggplot2::ggplot(m, aes(mpg, cyl, colour = gear)) +
        gp(position = ggplot2::position_dodge2(width = 0.6)),
      "y"
    )
  )
  # no width: they stay on their category
  expect_equal(
    suppressWarnings(pts(
      vplot(m) |> mark_point(x = cyl, y = mpg, color = gear, position = "dodge")
    )),
    gpts(
      ggplot2::ggplot(m, aes(cyl, mpg, colour = gear)) + gp(position = "dodge")
    )
  )
  d <- d2_data()
  expect_equal(
    d2_native(
      vplot(d) |>
        mark_text(
          x = x,
          y = y,
          label = y,
          color = g,
          position = position_dodge2(width = 0.8)
        )
    )$x,
    d2_gg_native(
      ggplot2::ggplot(d, aes(x, y, label = y, colour = g)) +
        ggplot2::geom_text(position = ggplot2::position_dodge2(width = 0.8))
    )$x,
    ignore_attr = TRUE
  )
})

test_that("position_dodge2() takes a width", {
  expect_null(position_dodge2()$dodge_width)
  expect_identical(position_dodge2(width = 0.5)$dodge_width, 0.5)
  expect_identical(position_dodge2(width = 0.2)$dodge_width, 0.2)
  expect_identical(position_dodge2(padding = 0.2)$dodge2_padding, 0.2)
})

test_that("a bar with a missing length keeps its dodge slot, as ggplot2", {
  skip_if_not_installed("ggplot2")
  d <- d2_data()
  d$y[2] <- NA
  aes <- ggplot2::aes
  for (pos in c("dodge2", "dodge")) {
    v <- suppressWarnings(d2_rects(
      vplot(d) |> mark_bar(x = x, y = y, fill = g, position = pos)
    ))
    g <- suppressWarnings(d2_gg_rects(
      ggplot2::ggplot(d, aes(x, y, fill = g)) +
        ggplot2::geom_col(position = pos)
    ))
    v <- v[stats::complete.cases(v), ]
    g <- g[stats::complete.cases(g), ]
    rownames(v) <- rownames(g) <- NULL
    expect_equal(v, g, tolerance = 1e-3, info = pos)
  }
  # horizontal too
  v <- suppressWarnings(d2_rects(
    vplot(d) |> mark_bar(y = x, x = y, fill = g, position = "dodge2")
  ))
  g <- suppressWarnings(d2_gg_rects(
    ggplot2::ggplot(d, aes(y, x, fill = g)) +
      ggplot2::geom_col(position = "dodge2")
  ))
  v <- v[stats::complete.cases(v), ]
  g <- g[stats::complete.cases(g), ]
  rownames(v) <- rownames(g) <- NULL
  expect_equal(v, g, tolerance = 1e-3)
})

test_that("grouped violins dodge without a gap by default, as ggplot2", {
  skip_if_not_installed("ggplot2")
  m <- mtcars
  m$cyl <- factor(m$cyl)
  m$am <- factor(m$am)
  p <- vplot(m) |> mark_violin(x = cyl, y = mpg, fill = am)
  expect_identical(p@layers[[1]]@position, "dodge")
  b <- .build_panels(p)
  L <- b$panels[[1]]$resolved[[1]]
  cells <- .by_category(L, b$scales, "x", span = 0.9)
  v <- data.frame(
    x = vapply(cells, function(cl) cl$centre, 1),
    w = vapply(cells, function(cl) 0.9 * cl$share, 1)
  )
  g <- ggplot2::layer_data(
    ggplot2::ggplot(m, ggplot2::aes(cyl, mpg, fill = am)) +
      ggplot2::geom_violin()
  )
  g <- unique(data.frame(x = as.numeric(g$x), w = g$xmax - g$xmin))
  expect_equal(v[order(v$x), ], g[order(g$x), ], ignore_attr = TRUE)
})

# Stacks follow the group key, whichever aesthetic defines it.

us_exp <- function() {
  u <- datasets::USPersonalExpenditure
  data.frame(
    category = factor(rep(rownames(u), ncol(u)), levels = rownames(u)),
    year = factor(rep(colnames(u), each = nrow(u))),
    value = as.vector(u)
  )
}

# Bottom-to-top category order of the stack at the first year.
stack_order <- function(p) {
  r <- .resolve_layers(p)[[1]]
  first <- r$values$x == levels(r$values$x)[1]
  key <- r$values$pattern %||% r$values$linetype %||% r$values$fill
  as.character(key[first][order(r$values$ymin[first])])
}

test_that("a stack grouped by pattern runs in legend order, like fill", {
  d <- us_exp()
  by_fill <- stack_order(
    vplot(d) |> mark_bar(x = year, y = value, fill = category)
  )
  by_pattern <- stack_order(
    vplot(d) |> mark_bar(x = year, y = value, pattern = category)
  )
  # first level on top, as ggplot2
  expect_identical(by_fill, rev(levels(d$category)))
  expect_identical(by_pattern, by_fill)
})

test_that("pattern, linetype and shape group a layer without color or fill", {
  d <- data.frame(x = 1:4, g = c("a", "b", "a", "b"))
  # each on a mark that draws it
  marks <- list(pattern = mark_bar, linetype = mark_line, shape = mark_point)
  for (aes in names(marks)) {
    L <- .resolve_layers(
      vplot(d) |> marks[[aes]](x = x, y = x, !!rlang::sym(aes) := g)
    )[[1]]
    expect_identical(as.character(.group_key(L)), d$g)
  }
  # with color too, the key is their interaction
  L <- .resolve_layers(
    vplot(d) |> mark_point(x = x, y = x, color = x > 2, shape = g)
  )[[1]]
  expect_identical(
    as.character(.group_key(L)),
    c("FALSE:a", "FALSE:b", "TRUE:a", "TRUE:b")
  )
})

# A stack on a transformed value axis adds the transformed heights and maps
# the ends back, as ggplot2 4.0.3 does.

st_data <- function() {
  data.frame(
    g = rep(c("a", "b", "c"), each = 2),
    h = rep(c("p", "q"), 3),
    v = c(10, 100, 3, 30, 5, 2)
  )
}

# the stacked [min, max] spans of layer 1 along `axis`, in data units, sorted
st_spans <- function(p, axis = "y") {
  L <- .resolve_layers(p)[[1]]
  lo <- L$values[[paste0(axis, "min")]]
  hi <- L$values[[paste0(axis, "max")]]
  out <- round(data.frame(lo = pmin(lo, hi), hi = pmax(lo, hi)), 4)
  out <- out[do.call(order, out), ]
  rownames(out) <- NULL
  out
}

# ggplot2's spans along `axis`, mapped back from its transformed space by `inv`
st_gg_spans <- function(g, axis, inv) {
  d <- ggplot2::layer_data(g)
  lo <- inv(d[[paste0(axis, "min")]])
  hi <- inv(d[[paste0(axis, "max")]])
  out <- round(data.frame(lo = pmin(lo, hi), hi = pmax(lo, hi)), 4)
  out <- out[do.call(order, out), ]
  rownames(out) <- NULL
  out
}

test_that("bars stack in log space", {
  d <- st_data()
  s <- st_spans(
    vplot(d) |> mark_bar(x = g, y = v, fill = h) |> scale_y_log10()
  )
  # g = a: q (100) at the bottom, from 1 (log 0) to 100; p (10) on top adds
  # one decade, to 1000
  expect_equal(
    s[s$hi %in% c(100, 1000), ],
    data.frame(lo = c(1, 100), hi = c(100, 1000)),
    ignore_attr = TRUE
  )
})

test_that("stacks on log, sqrt and reversed axes match ggplot2", {
  skip_if_not_installed("ggplot2")
  d <- st_data()
  aes <- ggplot2::aes
  v_sc <- list(log = scale_y_log10, sqrt = scale_y_sqrt, rev = scale_y_reverse)
  h_sc <- list(log = scale_x_log10, sqrt = scale_x_sqrt, rev = scale_x_reverse)
  g_vsc <- list(
    log = ggplot2::scale_y_log10,
    sqrt = ggplot2::scale_y_sqrt,
    rev = ggplot2::scale_y_reverse
  )
  g_hsc <- list(
    log = ggplot2::scale_x_log10,
    sqrt = ggplot2::scale_x_sqrt,
    rev = ggplot2::scale_x_reverse
  )
  inv <- list(
    log = function(v) 10^v,
    sqrt = function(v) v^2,
    rev = function(v) -v
  )
  for (tr in names(v_sc)) {
    for (pos in c("stack", "fill")) {
      info <- paste(tr, pos)
      expect_equal(
        st_spans(
          vplot(d) |>
            mark_bar(x = g, y = v, fill = h, position = pos) |>
            v_sc[[tr]]()
        ),
        st_gg_spans(
          ggplot2::ggplot(d, aes(g, v, fill = h)) +
            ggplot2::geom_col(position = pos) +
            g_vsc[[tr]](),
          "y",
          inv[[tr]]
        ),
        tolerance = 1e-3,
        info = paste("vertical", info)
      )
      expect_equal(
        st_spans(
          vplot(d) |>
            mark_bar(y = g, x = v, fill = h, position = pos) |>
            h_sc[[tr]](),
          "x"
        ),
        st_gg_spans(
          ggplot2::ggplot(d, aes(v, g, fill = h)) +
            ggplot2::geom_col(position = pos) +
            g_hsc[[tr]](),
          "x",
          inv[[tr]]
        ),
        tolerance = 1e-3,
        info = paste("horizontal", info)
      )
    }
  }
  # stat output stacks there too: counts and a histogram's bins
  m <- mtcars
  m$cyl <- factor(m$cyl)
  m$gear <- factor(m$gear)
  expect_equal(
    st_spans(vplot(m) |> mark_bar(x = cyl, fill = gear) |> scale_y_log10()),
    st_gg_spans(
      ggplot2::ggplot(m, aes(cyl, fill = gear)) +
        ggplot2::geom_bar() +
        ggplot2::scale_y_log10(),
      "y",
      inv$log
    ),
    tolerance = 1e-3
  )
  expect_equal(
    st_spans(
      vplot(m) |>
        mark_histogram(x = mpg, fill = gear, bins = 5) |>
        scale_y_sqrt()
    ),
    st_gg_spans(
      ggplot2::ggplot(m, aes(mpg, fill = gear)) +
        ggplot2::geom_histogram(bins = 5) +
        ggplot2::scale_y_sqrt(),
      "y",
      inv$sqrt
    ),
    tolerance = 1e-3
  )
})

test_that("stacked text sits in its log-space span", {
  skip_if_not_installed("ggplot2")
  d <- st_data()
  L <- .resolve_layers(
    vplot(d) |>
      mark_text(
        x = g,
        y = v,
        label = v,
        group = h,
        position = position_stack(vjust = 0.5)
      ) |>
      scale_y_log10()
  )[[1]]
  g <- ggplot2::layer_data(
    ggplot2::ggplot(d, ggplot2::aes(g, v, label = v, group = h)) +
      ggplot2::geom_text(position = ggplot2::position_stack(vjust = 0.5)) +
      ggplot2::scale_y_log10()
  )
  expect_equal(sort(L$values$y), sort(10^g$y), tolerance = 1e-6)
})

test_that("a histogram on a transformed count axis draws", {
  # the count axis has no data values to train the bins' range on
  for (sc in list(scale_y_log10, scale_y_sqrt)) {
    expect_s3_class(
      as_vellum_scene(
        vplot(mtcars) |> mark_histogram(x = mpg, bins = 5) |> sc()
      ),
      "vellum::vellum_scene"
    )
  }
})

test_that("a height a log axis cannot map is left out, and counted", {
  d <- data.frame(
    g = c("a", "a", "b", "b", "c"),
    h = c("p", "q", "p", "q", "p"),
    v = c(10, -2, 0, 5, 3)
  )
  p <- vplot(d) |> mark_bar(x = g, y = v, fill = h) |> scale_y_log10()
  expect_warning(L <- .build_panels(p), "Removed 2 rows")
  r <- L$panels[[1]]$resolved[[1]]
  # the negative and the zero bar stack as nothing and are not drawn
  expect_true(all(is.na(r$values$ymin[2:3])))
  expect_equal(r$values$ymin[c(1, 4, 5)], c(1, 1, 1))
  expect_equal(r$values$ymax[c(1, 4, 5)], c(10, 5, 3))
})

test_that("position stack tolerates an NA height", {
  df <- data.frame(
    x = c("a", "a", "b", "b"),
    y = c(1, NA, 2, 3),
    g = c("p", "q", "p", "q")
  )
  expect_warning(
    svg_text(vplot(df) |> mark_bar(x = x, y = y, fill = g)),
    "Removed 1 row"
  )
})

# Each layer-1 rect's left edge (data units) and group number, for checking
# which group lands where, sorted by edge. The bars are one grob that paints
# them in the stat's row order, so a group is numbered by the order its fill
# first appears in the SVG.
d2_group_edges <- function(p) {
  scene <- vellum::as_vellum_scene(p)
  m <- vellum::vl_scene_model(scene)
  svg <- vellum::vl_scene_svg(scene)
  layer <- regmatches(
    svg,
    regexpr('<g data-vellum-id="layer-1-[^"]*"[^>]*>.*?</g>', svg, perl = TRUE)
  )
  fills <- regmatches(layer, gregexpr('fill="#[0-9a-f]+"', layer))[[1]]
  pn <- m$panels[m$panels$name == "panel-1-1", ]
  el <- m$elements
  r <- el[
    el$mark == "rect" &
      el$panel == "panel-1-1" &
      !is.na(el$id) &
      startsWith(el$id, "layer-1"),
  ]
  x <- pn$xscale_lo +
    (r$x0 - pn$px0) / (pn$px1 - pn$px0) * (pn$xscale_hi - pn$xscale_lo)
  out <- data.frame(
    xmin = round(x, 4),
    group = match(fills, unique(fills))
  )
  out <- out[order(out$xmin), ]
  rownames(out) <- NULL
  out
}

# ggplot2's groups also split by a discrete x, so number them by fill
# legend key instead
d2_gg_group_edges <- function(g) {
  d <- ggplot2::layer_data(g)
  keys <- ggplot2::get_guide_data(g, "fill")
  out <- data.frame(xmin = round(d$xmin, 4), group = match(d$fill, keys$fill))
  out <- out[order(out$xmin), ]
  rownames(out) <- NULL
  out
}

test_that("position_dodge2(reverse = TRUE) dodges the groups in reverse, as ggplot2", {
  skip_if_not_installed("ggplot2")
  m <- transform(mtcars, cyl = factor(cyl), gear = factor(gear))
  aes <- ggplot2::aes
  for (rev in c(FALSE, TRUE)) {
    expect_equal(
      d2_group_edges(
        vplot(m) |>
          mark_bar(
            x = cyl,
            fill = gear,
            position = position_dodge2(reverse = rev)
          )
      ),
      d2_gg_group_edges(
        ggplot2::ggplot(m, aes(cyl, fill = gear)) +
          ggplot2::geom_bar(position = ggplot2::position_dodge2(reverse = rev))
      ),
      tolerance = 1e-3,
      info = paste("reverse:", rev)
    )
  }
})

test_that("position_stack(reverse = TRUE) and position_fill(reverse = TRUE) stack the first group at the bottom", {
  d <- us_exp()
  for (pos in list(
    position_stack(reverse = TRUE),
    position_fill(reverse = TRUE)
  )) {
    expect_identical(
      stack_order(
        vplot(d) |>
          mark_bar(x = year, y = value, fill = category, position = pos)
      ),
      levels(d$category)
    )
  }
  skip_if_not_installed("ggplot2")
  m <- transform(mtcars, cyl = factor(cyl), gear = factor(gear))
  aes <- ggplot2::aes
  expect_equal(
    d2_rects(
      vplot(m) |>
        mark_bar(x = cyl, fill = gear, position = position_fill(reverse = TRUE))
    ),
    d2_gg_rects(
      ggplot2::ggplot(m, aes(cyl, fill = gear)) +
        ggplot2::geom_bar(position = ggplot2::position_fill(reverse = TRUE))
    ),
    tolerance = 1e-3
  )
})

test_that("position_dodge2(preserve = \"single\") keeps every slot one element wide, as ggplot2", {
  skip_if_not_installed("ggplot2")
  m <- transform(mtcars, cyl = factor(cyl), gear = factor(gear))
  aes <- ggplot2::aes
  single <- ggplot2::position_dodge2(preserve = "single")
  expect_equal(
    d2_rects(
      vplot(m) |>
        mark_bar(
          x = cyl,
          fill = gear,
          position = position_dodge2(preserve = "single")
        )
    ),
    d2_gg_rects(
      ggplot2::ggplot(m, aes(cyl, fill = gear)) +
        ggplot2::geom_bar(position = single)
    ),
    tolerance = 1e-3
  )
  expect_equal(
    d2_x(d2_rects(
      vplot(m) |>
        mark_boxplot(
          x = cyl,
          y = mpg,
          fill = gear,
          position = position_dodge2(preserve = "single")
        )
    )),
    d2_x(d2_gg_rects(
      ggplot2::ggplot(m, aes(cyl, mpg, fill = gear)) +
        ggplot2::geom_boxplot(position = single)
    )),
    tolerance = 1e-3
  )
  # counted over every facet panel, as ggplot2: the first panel (vs = 0) has
  # at most two bars at an x, the second three, so both get slots a third wide
  f <- vplot(m) |>
    mark_bar(
      x = cyl,
      fill = gear,
      position = position_dodge2(preserve = "single")
    ) |>
    facet_wrap(~vs)
  r <- d2_rects(f)
  expect_equal(unique(round(r$xmax - r$xmin, 3)), round(0.9 / 3 * 0.9, 3))
})

test_that("dodge2 groups elements by overlapping extents, as ggplot2", {
  skip_if_not_installed("ggplot2")
  # on a continuous x, bars at 1 and 1.3 overlap and dodge together; the
  # bars at 3 share an x
  d <- data.frame(
    x = c(1, 1.3, 3, 3),
    w = c(0.8, 0.4, 0.5, 0.5),
    g = factor(c("a", "b", "a", "b")),
    y = c(1, 2, 3, 4)
  )
  aes <- ggplot2::aes
  expect_equal(
    d2_rects(
      vplot(d) |>
        mark_bar(x = x, y = y, fill = g, width = w, position = "dodge2")
    ),
    d2_gg_rects(
      ggplot2::ggplot(d, aes(x, y, fill = g, width = w)) +
        ggplot2::geom_col(position = "dodge2")
    ),
    tolerance = 1e-3
  )
  # elements that only touch do not dodge
  o <- .dodge2_offsets(c(1, 2), NULL, 1)
  expect_equal(o$offset, c(0, 0))
  expect_equal(o$width, c(1, 1))
})

test_that("a missing group stacks at the bottom, as ggplot2", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(
    x = c("a", "a", "a", "b", "b"),
    f = c("p", NA, "q", "p", NA),
    n = c(1, 2, 3, 4, 5)
  )
  for (rev in c(FALSE, TRUE)) {
    r <- resolve1(
      vplot(d) |>
        mark_bar(
          x = x,
          y = n,
          fill = f,
          position = position_stack(reverse = rev)
        )
    )
    gd <- ggplot2::layer_data(
      ggplot2::ggplot(d, ggplot2::aes(x, n, fill = f)) +
        ggplot2::geom_col(position = ggplot2::position_stack(reverse = rev))
    )
    expect_equal(r$values$ymin, gd$ymin, info = rev)
    expect_equal(r$values$ymax, gd$ymax, info = rev)
  }
  # under fill too
  r <- resolve1(vplot(d) |> mark_bar(x = x, y = n, fill = f, position = "fill"))
  expect_equal(r$values$ymin[d$x == "a"], c(5, 0, 2) / 6)
})

test_that("a missing group dodges rightmost, as ggplot2", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(
    x = rep(c("a", "b"), each = 3),
    f = c("p", NA, "q"),
    n = 1:6
  )
  for (pos in c("dodge", "dodge2")) {
    expect_equal(
      d2_rects(vplot(d) |> mark_bar(x = x, y = n, fill = f, position = pos)),
      d2_gg_rects(
        ggplot2::ggplot(d, ggplot2::aes(x, n, fill = f)) +
          ggplot2::geom_col(position = pos)
      ),
      info = pos
    )
  }
})

test_that("position = 'fill' leaves out the rows beside an infinite height, with a warning", {
  d <- data.frame(
    x = c("a", "a", "b", "b"),
    y = c(1, Inf, 2, 3),
    g = c("u", "v", "u", "v")
  )
  p <- vplot(d) |> mark_bar(x = x, y = y, fill = g, position = "fill")
  expect_warning(
    v <- drawn_values(p),
    "Removed\\s+2\\s+rows\\s+containing\\s+non-finite",
    class = "vellumplot_nonfinite_rows"
  )
  # the stack at "a" has no proportions; the one at "b" is untouched
  expect_true(all(is.na(c(v$ymin[1:2], v$ymax[1:2]))))
  expect_equal(v$ymin[3:4], c(0.6, 0))
  expect_equal(v$ymax[3:4], c(1, 0.6))
  # as ggplot2 leaves them out
  skip_if_not_installed("ggplot2")
  g <- ggplot2::ggplot(d, ggplot2::aes(x, y, fill = g)) +
    ggplot2::geom_col(position = "fill")
  gd <- ggplot2::layer_data(g)
  expect_identical(is.na(v$ymax), is.na(gd$ymax))
})

test_that("mark_area(position = 'fill') leaves out only an infinite row and interpolates its series, as ggplot2", {
  d <- data.frame(
    x = c(1, 1, 2, 2, 3, 3),
    g = c("a", "b", "a", "b", "a", "b"),
    y = c(1, 2, Inf, 3, 2, 2)
  )
  p <- vplot(d) |> mark_area(x = x, y = y, fill = g, position = "fill")
  expect_warning(
    v <- drawn_values(p),
    "Removed\\s+1\\s+row\\s+containing\\s+non-finite",
    class = "vellumplot_nonfinite_rows"
  )
  v <- as.data.frame(v[c("x", "ymin", "ymax")])
  # "a" at x = 2 is interpolated to 1.5 beside "b"'s 3
  at2 <- v[v$x == 2, ]
  expect_identical(nrow(at2), 2L)
  expect_equal(sort(c(at2$ymin, at2$ymax)), c(0, 2 / 3, 2 / 3, 1))
  expect_false(anyNA(v))
  skip_if_not_installed("ggplot2")
  gd <- suppressWarnings(ggplot2::layer_data(
    ggplot2::ggplot(d, ggplot2::aes(x, y, fill = g)) +
      ggplot2::geom_area(position = "fill")
  ))
  gd <- gd[gd$x %in% 1:3, ]
  key <- function(z) z[order(z$x, z$ymin), c("x", "ymin", "ymax")]
  expect_equal(key(v), key(gd), ignore_attr = TRUE)
})

test_that("an infinite negative height under position = 'fill' leaves out its side of the axis only", {
  d <- data.frame(
    x = c("a", "a", "b", "b"),
    y = c(1, -Inf, 2, 3),
    g = c("u", "v", "u", "v")
  )
  p <- vplot(d) |> mark_bar(x = x, y = y, fill = g, position = "fill")
  expect_warning(v <- drawn_values(p), "Removed\\s+1\\s+row")
  expect_equal(c(v$ymin[1], v$ymax[1]), c(0, 1))
  expect_true(is.na(v$ymax[2]))
  # a located mark under fill leaves its row out alike
  lab <- vplot(d) |> mark_text(x = x, y = y, label = g, position = "fill")
  expect_warning(v <- drawn_values(lab), "Removed\\s+1\\s+row")
  expect_identical(is.na(v$y), c(FALSE, TRUE, FALSE, FALSE))
})

test_that("under position = 'fill', text stacked below an infinite height sits at 0, as in ggplot2", {
  d <- data.frame(
    x = c(1, 1, 2, 2, 3, 3),
    g = c("a", "b", "a", "b", "a", "b"),
    y = c(1, 2, Inf, 3, 2, 2)
  )
  # "b" stacks at the bottom, below the infinite "a" at x = 2
  for (vj in c(1, 0.5)) {
    p <- vplot(d) |>
      mark_text(
        x = x,
        y = y,
        label = g,
        group = g,
        position = position_fill(vjust = vj)
      )
    expect_warning(v <- drawn_values(p), "Removed\\s+1\\s+row")
    expect_true(is.na(v$y[3]))
    expect_identical(v$y[4], 0)
    skip_if_not_installed("ggplot2")
    gd <- suppressWarnings(ggplot2::layer_data(
      ggplot2::ggplot(d, ggplot2::aes(x, y, label = g, group = g)) +
        ggplot2::geom_text(position = ggplot2::position_fill(vjust = vj))
    ))
    expect_equal(v$y, gd$y, info = vj)
  }
  # the rows stacked above an infinite height have no place
  up <- transform(d, y = c(1, 2, 3, Inf, 2, 2))
  expect_warning(
    v <- drawn_values(
      vplot(up) |>
        mark_text(x = x, y = y, label = g, group = g, position = "fill")
    ),
    "Removed\\s+2\\s+rows"
  )
  expect_true(all(is.na(v$y[3:4])))
})
