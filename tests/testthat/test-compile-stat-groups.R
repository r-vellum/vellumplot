# The `group` aesthetic and the one grouping key (`.group_key()`) every stat,
# position and connected mark derives series from.

# Provenance entries (one per emitted grob) of the given mark type.
# The first layer's values after its stat and position ran.

grp_df <- data.frame(
  t = rep(1:5, 3),
  y = c(1:5, 5:1, rep(3, 5)),
  id = rep(c("a", "b", "c"), each = 5)
)

test_that(".group_key: explicit group wins, continuous colour never groups", {
  gk <- vellumplot:::.group_key
  L <- list(values = list(group = c("a", "b"), color = c("x", "y")), n = 2)
  expect_equal(gk(L), c("a", "b"))
  # a continuous colour is skipped in favour of a discrete fill
  L <- list(values = list(color = c(1.5, 2.5), fill = c("p", "q")), n = 2)
  expect_equal(gk(L), c("p", "q"))
  L <- list(values = list(color = c(1.5, 2.5)), n = 2)
  expect_null(gk(L))
  # a factor is discrete even when its labels look numeric
  L <- list(values = list(color = factor(c(4, 6))), n = 2)
  expect_equal(as.character(gk(L)), c("4", "6"))
  # a constant `group = 1` makes the whole layer one group
  L <- list(values = list(color = c("x", "y")), params = list(group = 1), n = 2)
  expect_equal(gk(L), c(1, 1))
})

test_that("mark_line(group =) draws one polyline per group", {
  p <- vplot(grp_df) |> mark_line(x = t, y = y, group = id)
  lines <- provenance_of(p, "line")
  expect_length(lines, 3L)
  # each polyline keys exactly its own group's rows, in x order
  expect_equal(lapply(lines, `[[`, "rows"), list(1:5, 6:10, 11:15))
  # ungrouped it is one zig-zag through every row, as before
  expect_length(
    provenance_of(vplot(grp_df) |> mark_line(x = t, y = y), "line"),
    1L
  )
})

test_that("group splits step, area, ribbon and text_path series", {
  expect_length(
    provenance_of(vplot(grp_df) |> mark_step(x = t, y = y, group = id), "step"),
    3L
  )
  expect_length(
    provenance_of(
      vplot(grp_df) |>
        mark_area(x = t, y = y, group = id, position = "identity"),
      "area"
    ),
    3L
  )
  expect_length(
    provenance_of(
      vplot(grp_df) |>
        mark_ribbon(x = t, ymin = y - 1, ymax = y + 1, group = id),
      "ribbon"
    ),
    3L
  )
  d <- transform(grp_df, lab = "path label")
  expect_length(
    provenance_of(
      vplot(d) |> mark_text_path(x = t, y = y, label = lab, group = id),
      "text_path"
    ),
    3L
  )
})

test_that("a discrete colour varying within a group still splits it by style", {
  d <- transform(grp_df, half = rep(rep(c("u", "v"), c(3, 2)), 3))
  p <- vplot(d) |> mark_line(x = t, y = y, group = id, color = half)
  expect_length(provenance_of(p, "line"), 6L)
})

test_that("a continuous colour keeps a line connected, coloured per segment", {
  p <- vplot(pressure) |>
    mark_line(x = temperature, y = pressure, color = pressure)
  lines <- provenance_of(p, "line")
  # one connected series: a single segments grob over every consecutive pair,
  # not one invisible single-point series per quantised colour
  expect_length(lines, 1L)
  expect_length(lines[[1]]$rows, nrow(pressure) - 1L)
  svg <- vellum::vl_scene_svg(as_vellum_scene(p))
  strokes <- unique(regmatches(svg, gregexpr('stroke="#[0-9A-Fa-f]{6}', svg))[[
    1
  ]])
  expect_gt(length(strokes), 5L)
  # the same holds for a step
  st <- provenance_of(
    vplot(pressure) |>
      mark_step(x = temperature, y = pressure, color = pressure),
    "step"
  )
  expect_length(st, 1L)
})

test_that("a continuous colour constant within each group draws one path per group", {
  # contour-like data: one level per line. Each line is one plain
  # polyline in its level's colour, not a segment record per vertex pair.
  d <- data.frame(
    t = rep(1:5, 3),
    y = c(1:5, 2:6, 3:7),
    id = rep(c("a", "b", "c"), each = 5),
    level = rep(c(10, 20, 30), each = 5)
  )
  for (mk in c("path", "line", "step")) {
    mark_fn <- switch(mk, path = mark_path, line = mark_line, step = mark_step)
    p <- mark_fn(vplot(d), x = t, y = y, group = id, color = level)
    # mark_path() is a line mark that keeps data order
    lines <- provenance_of(p, if (mk == "step") "step" else "line")
    expect_length(lines, 3L)
    expect_equal(lengths(lapply(lines, `[[`, "rows")), rep(5L, 3))
    svg <- vellum::vl_scene_svg(as_vellum_scene(p))
    strokes <- unique(regmatches(
      svg,
      gregexpr('stroke="#[0-9A-Fa-f]{6}', svg)
    )[[
      1
    ]])
    expect_gte(length(strokes), 3L)
  }
  # one varying group still colours per segment; the constant ones stay whole
  d2 <- transform(d, level = replace(level, 1:5, c(1, 2, 3, 4, 5)))
  lines <- provenance_of(
    vplot(d2) |> mark_path(x = t, y = y, group = id, color = level),
    "line"
  )
  expect_equal(sort(lengths(lapply(lines, `[[`, "rows"))), c(4L, 5L, 5L))
})

test_that("stats run per group and keep each group's own colour", {
  p <- vplot(grp_df) |>
    mark_smooth(
      x = t,
      y = y,
      group = id,
      method = "lm",
      se = FALSE,
      formula = y ~ x
    )
  expect_length(provenance_of(p, "smooth"), 3L)
  # group = id, colour = a per-id treatment shared by two ids: three fits, each
  # painted by its own treatment, not by the id label
  d <- transform(grp_df, trt = rep(c("ctl", "drug", "drug"), each = 5))
  L <- layer_values(
    vplot(d) |>
      mark_smooth(
        x = t,
        y = y,
        group = id,
        color = trt,
        method = "lm",
        formula = y ~ x
      )
  )
  expect_setequal(unique(as.character(L$color)), c("ctl", "drug"))
  per_group <- tapply(as.character(L$color), as.character(L$group), unique)
  expect_equal(as.vector(per_group), c("ctl", "drug", "drug"))
  # `group = 1` pools a coloured layer into one fit; the colour, which varies
  # within that one group, has no single value for the fit and is dropped
  p1 <- vplot(iris) |>
    mark_smooth(
      x = Sepal.Length,
      y = Sepal.Width,
      color = Species,
      group = 1,
      method = "lm",
      se = FALSE,
      formula = y ~ x
    )
  expect_warning(
    expect_length(provenance_of(p1, "smooth"), 1L),
    "Dropped.*color"
  )
})

test_that("position = 'stack' stacks by group", {
  d <- data.frame(
    x = c("a", "a", "b", "b"),
    y = c(1, 2, 3, 4),
    g = c(1, 2, 1, 2)
  )
  L <- layer_values(vplot(d) |> mark_bar(x = x, y = y, group = factor(g)))
  # ggplot2 order: the last group at the bottom, the first on top
  expect_equal(L$ymax, c(3, 2, 7, 4))
})

# A layer groups by the interaction of all its discrete grouping aesthetics,
# as ggplot2's add_group() does.

cars <- function() {
  d <- mtcars
  d$cyl <- factor(d$cyl)
  d$gear <- factor(d$gear)
  d$am <- factor(d$am)
  d$vs <- factor(d$vs)
  d
}

quiet_layer <- function(p) {
  expect_no_warning(L <- .resolve_layers(p)[[1]])
  L
}

test_that("a single discrete aesthetic is the key unchanged", {
  d <- cars()
  L <- .resolve_layer(
    (vplot(d) |> mark_point(x = wt, y = mpg, color = gear))@layers[[1]],
    d,
    NULL
  )
  expect_identical(.group_key(L), d$gear)
  # the same variable on two aesthetics splits nothing further
  L <- .resolve_layer(
    (vplot(d) |>
      mark_point(x = wt, y = mpg, color = gear, fill = gear))@layers[[
      1
    ]],
    d,
    NULL
  )
  expect_identical(.group_key(L), d$gear)
  # a continuous colour never groups
  L <- .resolve_layer(
    (vplot(d) |> mark_point(x = wt, y = mpg, color = hp, shape = am))@layers[[
      1
    ]],
    d,
    NULL
  )
  expect_identical(.group_key(L), d$am)
})

test_that("the interaction runs in mapping order, first slowest", {
  k <- .interaction_key(list(
    fill = factor(c("b", "a", "b", "a"), levels = c("b", "a")),
    color = c("y", "x", "x", "y")
  ))
  expect_identical(levels(k), c("b:x", "b:y", "a:x", "a:y"))
  expect_identical(as.character(k), c("b:y", "a:x", "b:x", "a:y"))
  # a leading constant gives way; a missing category is a group of its own
  expect_identical(
    .interaction_key(list(rep("k", 3), c("a", "b", "a"))),
    c(
      "a",
      "b",
      "a"
    )
  )
  k <- .interaction_key(list(c("a", "a", "b"), c("x", NA, "x")))
  expect_identical(levels(k), c("a:x", "a:NA", "b:x"))
})

test_that("bars count, stack and keep both aesthetics per (fill, color) pair", {
  d <- cars()
  L <- quiet_layer(vplot(d) |> mark_bar(x = cyl, fill = gear, color = am))
  expect_equal(L$n, 10L)
  expect_false(is.null(L$values$fill))
  expect_false(is.null(L$values$color))
  tab <- as.data.frame(table(d$cyl, d$gear, d$am))
  tab <- tab[tab$Freq > 0, ]
  h <- L$values$ymax - L$values$ymin
  got <- paste(L$values$x, L$values$fill, L$values$color, h)
  expect_setequal(got, paste(tab$Var1, tab$Var2, tab$Var3, tab$Freq))
  # stacked: each x's spans tile [0, total] without overlap
  for (x in levels(d$cyl)) {
    i <- which(L$values$x == x)
    o <- i[order(L$values$ymin[i])]
    expect_equal(L$values$ymin[o][-1], L$values$ymax[o][-length(o)])
    expect_equal(max(L$values$ymax[i]), sum(d$cyl == x))
  }
})

test_that("stacks and dodges match ggplot2's layer_data()", {
  skip_if_not_installed("ggplot2")
  d <- cars()
  L <- quiet_layer(vplot(d) |> mark_bar(x = cyl, fill = gear, color = am))
  g <- ggplot2::layer_data(
    ggplot2::ggplot(d, ggplot2::aes(cyl, fill = gear, colour = am)) +
      ggplot2::geom_bar()
  )
  v <- data.frame(x = as.integer(L$values$x), ymin = L$values$ymin)
  v <- v[order(v$x, v$ymin), ]
  g <- g[order(g$x, g$ymin), ]
  expect_equal(v$ymin, g$ymin)
  expect_equal(length(unique(.group_key(L))), 4L)

  # dodge: one slot per pair present at an x
  L <- quiet_layer(
    vplot(d) |> mark_bar(x = cyl, fill = gear, color = am, position = "dodge")
  )
  dd <- .dodge_offsets(as.numeric(L$values$x), .group_key(L), 0.9)
  at4 <- as.integer(L$values$x) == 1L
  expect_equal(sort(dd$offset[at4]), c(-0.3375, -0.1125, 0.1125, 0.3375))
})

test_that("boxplots dodge one box per (fill, color) pair, as ggplot2", {
  d <- cars()
  p <- vplot(d) |> mark_boxplot(x = cyl, y = mpg, fill = am, color = vs)
  L <- quiet_layer(p)
  sc <- list(x = list(map = function(v) match(as.character(v), levels(d$cyl))))
  cells <- .by_category(L, sc, "x", span = 0.75)
  centres <- vapply(cells, `[[`, numeric(1), "centre")
  # ggplot2::layer_data(ggplot(d, aes(cyl, mpg, fill = am, colour = vs)) +
  #   geom_boxplot())$x
  expect_equal(centres, c(0.75, 1, 1.25, 1.8125, 2.1875, 2.8125, 3.1875))
})

test_that("densities and fits run per pair, and draw one series each", {
  d <- cars()
  L <- quiet_layer(vplot(d) |> mark_density(x = mpg, color = am, linetype = vs))
  expect_equal(length(unique(.group_key(L))), 4L)
  expect_equal(L$n, 4L * 512L)

  L <- quiet_layer(
    vplot(d) |>
      mark_smooth(
        x = wt,
        y = mpg,
        color = am,
        linetype = vs,
        method = "lm",
        formula = y ~ x
      )
  )
  expect_false(is.null(L$values$linetype))
  # a smooth styles its ribbon by colour only; the key still keeps the four
  # fits apart
  col <- as.character(L$values$color)
  groups <- .series_groups(L, L$n, list(col = col))
  expect_length(groups, 4L)
  expect_true(all(vapply(
    groups,
    function(i) length(unique(as.character(.group_key(L))[i])) == 1L,
    logical(1)
  )))
})

# --- alpha, size and linewidth group too -----------------------------

test_that("a discrete alpha, size or linewidth groups a layer", {
  d <- cars()
  plots <- list(
    alpha = vplot(d) |> mark_line(x = wt, y = mpg, color = cyl, alpha = am),
    size = vplot(d) |> mark_point(x = wt, y = mpg, color = cyl, size = am),
    linewidth = vplot(d) |>
      mark_line(x = wt, y = mpg, color = cyl, linewidth = am)
  )
  for (aes in names(plots)) {
    k <- .group_key(suppressWarnings(.resolve_layers(plots[[aes]])[[1]]))
    expect_identical(length(unique(k)), 6L, info = aes)
    expect_identical(levels(k)[1:2], c("4:0", "4:1"), info = aes)
  }
  # a continuous one does not
  L <- quiet_layer(vplot(d) |> mark_line(x = wt, y = mpg, alpha = hp))
  expect_null(.group_key(L))
})

test_that("alpha / size / linewidth groups match ggplot2's layer_data()", {
  skip_if_not_installed("ggplot2")
  d <- cars()
  aes <- ggplot2::aes
  gg_group <- function(p) {
    as.vector(suppressWarnings(ggplot2::layer_data(p)$group))
  }
  vp_group <- function(p) {
    k <- .group_key(suppressWarnings(.resolve_layers(p)[[1]]))
    as.integer(if (is.factor(k)) k else factor(k))
  }
  # lines (geom_path keeps row order)
  expect_identical(
    vp_group(
      vplot(d) |>
        mark_line(x = wt, y = mpg, color = cyl, alpha = am, linewidth = vs)
    ),
    gg_group(
      ggplot2::ggplot(
        d,
        aes(wt, mpg, colour = cyl, alpha = am, linewidth = vs)
      ) +
        ggplot2::geom_path()
    )
  )
  # boxplots: one box per (x, fill, alpha) present, with ggplot2's medians
  L <- suppressWarnings(
    .resolve_layers(
      vplot(d) |> mark_boxplot(x = cyl, y = mpg, fill = gear, alpha = am)
    )[[1]]
  )
  med <- tapply(L$values$y, paste(L$values$x, .group_key(L)), stats::median)
  ld <- suppressWarnings(ggplot2::layer_data(
    ggplot2::ggplot(d, aes(cyl, mpg, fill = gear, alpha = am)) +
      ggplot2::geom_boxplot()
  ))
  expect_equal(sort(as.vector(med)), sort(ld$middle))
  # smooths: one fit per (colour, linewidth) pair
  L <- suppressWarnings(
    .resolve_layers(
      vplot(d) |>
        mark_smooth(
          x = wt,
          y = mpg,
          color = vs,
          linewidth = am,
          method = "lm",
          formula = y ~ x
        )
    )[[1]]
  )
  ld <- suppressWarnings(ggplot2::layer_data(
    ggplot2::ggplot(d, aes(wt, mpg, colour = vs, linewidth = am)) +
      ggplot2::geom_smooth(method = "lm", formula = y ~ x)
  ))
  ends <- function(y, g) {
    sort(round(unlist(tapply(y, g, function(v) v[c(1, length(v))])), 6))
  }
  expect_identical(length(unique(.group_key(L))), length(unique(ld$group)))
  expect_equal(
    unname(ends(L$values$y, .group_key(L))),
    unname(ends(ld$y, ld$group))
  )
})

test_that("outlier labels judge outliers per colour group, styled by alpha", {
  d <- data.frame(
    x = 1:24,
    y = c(rep(1, 11), 50, rep(5, 11), 90),
    g = rep(c("a", "b"), each = 12),
    s = rep(c(rep("small", 11), "big"), 2)
  )
  L <- quiet_layer(
    vplot(d) |> mark_outlier_label(x = x, y = y, color = g, size = s)
  )
  expect_equal(L$values$y, c(50, 90))
  expect_equal(as.character(L$values$size), c("big", "big"))
})

# Stats that change the row count or order keep every carried aesthetic aligned
# with their output rows (never `rep_len`-recycled from the input order).

stat_values <- function(p) vellumplot:::.resolve_layers(p)[[1]]$values

test_that("a dot plot colours each dot by its own row", {
  d <- data.frame(x = c(5, 1, 3, 2, 4), g = c("a", "b", "a", "b", "a"))
  v <- stat_values(vplot(d) |> mark_dotplot(x = x, color = g, binwidth = 1))
  expect_equal(as.character(v$color[v$x == min(v$x)]), "b")
  # every dot carries its own observation's group, in the sorted order
  expect_equal(
    as.character(v$color[order(v$x)]),
    d$g[order(d$x)]
  )
})

test_that("hex and 2-D bins are counted per group, coloured by it", {
  set.seed(1)
  d <- data.frame(
    x = c(rnorm(50, 0), rnorm(50, 5)),
    y = c(rnorm(50, 0), rnorm(50, 5)),
    g = rep(c("lo", "hi"), each = 50)
  )
  for (mk in c(mark_hex, mark_bin2d)) {
    v <- stat_values(
      vplot(d) |>
        mk(x = x, y = y, color = g, alpha = after_stat(count), bins = 5)
    )
    expect_length(v$color, length(v$x))
    # the "lo" cloud sits near the origin, the "hi" one near (5, 5)
    expect_true(all(v$x[v$color == "lo"] < 3.5))
    expect_true(all(v$x[v$color == "hi"] > 1.5))
    # counts add up per group
    expect_equal(sum(v$alpha[v$color == "lo"]), 50)
  }
})

test_that("mark_contour(color =) estimates one density per group", {
  skip_if_not_installed("MASS")
  pooled <- stat_values(
    vplot(iris) |> mark_contour(x = Sepal.Length, y = Sepal.Width)
  )
  grouped <- stat_values(
    vplot(iris) |>
      mark_contour(x = Sepal.Length, y = Sepal.Width, color = Species)
  )
  expect_setequal(as.character(unique(grouped$color)), levels(iris$Species))
  expect_length(grouped$color, length(grouped$x))
  # each species' rings stay inside (roughly) that species' own range
  for (sp in levels(iris$Species)) {
    sub <- iris$Sepal.Length[iris$Species == sp]
    gx <- grouped$x[grouped$color == sp]
    expect_lt(min(gx), max(sub))
    expect_gt(max(gx), min(sub))
  }
  # no ring is shared between species
  piece_sp <- tapply(as.character(grouped$color), grouped$.piece, unique)
  expect_true(all(lengths(piece_sp) == 1L))
  expect_false(identical(pooled$x, grouped$x))
})

test_that("row-filtering stats carry aesthetics by row", {
  d <- data.frame(
    x = 1:12,
    y = c(rep(1, 11), 50),
    s = c(rep("small", 11), "big")
  )
  v <- stat_values(
    vplot(d) |> mark_outlier_label(x = x, y = y, size = 4, alpha = s)
  )
  expect_equal(v$alpha, "big")
})

test_that("an aesthetic varying within a group is dropped with a warning", {
  expect_warning(
    v <- stat_values(
      vplot(mtcars) |>
        mark_smooth(x = wt, y = mpg, color = hp, method = "lm", formula = y ~ x)
    ),
    "Dropped.*color"
  )
  expect_null(v$color)
  # one constant within each group survives, aligned to the fitted rows
  d <- data.frame(
    x = rep(1:5, 2),
    y = c(1:5, 5:1),
    g = rep(c("a", "b"), each = 5),
    w = rep(c(0.3, 0.9), each = 5)
  )
  v <- stat_values(
    vplot(d) |>
      mark_smooth(
        x = x,
        y = y,
        color = g,
        alpha = w,
        method = "lm",
        formula = y ~ x
      )
  )
  expect_equal(
    c(tapply(v$alpha, as.character(v$color), unique)),
    c(a = 0.3, b = 0.9)
  )
})

test_that(".merge_stat aborts on a carried aesthetic it cannot align", {
  L <- list(
    values = list(x = 1:4, color = c("a", "b", "c", "d")),
    types = list(),
    after = list(),
    params = list(),
    n = 4L
  )
  # a stat that returns fewer rows with neither `group` nor `.rows`, while the
  # colour is unrealignable (it is not of input length), trips the guard
  L$values$color <- c("a", "b", "c")
  expect_error(
    vellumplot:::.merge_stat(L, data.frame(x = 1:2, y = 1:2), "fake"),
    class = "rlang_error",
    regexp = "fake.*color"
  )
})

# Per-row interactivity (tooltip / data_id / hover_group) and provenance after a
# stat that changes the rows. A row-preserving stat (dot plot, outlier, window,
# count) reorders or filters rows and records `.rows`; a summarising stat (bin,
# hex, density) has no single input row per output row.

tooltips <- function(el) {
  vapply(el$meta, function(m) m$tooltip %||% NA_character_, character(1))
}

# --- keys and values follow each element's own rows ------------------------

test_that("a dot plot's keys and tooltips follow each dot's own row", {
  # descending input: the stat sorts the dots ascending, reversing the rows
  d <- data.frame(v = c(5, 4, 3, 2, 1), id = c("a", "b", "c", "d", "e"))
  el <- keyed_elements(
    vplot(d) |>
      mark_dotplot(
        x = v,
        data_id = id,
        tooltip = paste("row", id),
        binwidth = 1
      )
  )
  el <- el[order(el$x), , drop = FALSE]
  # left to right the dots are v = 1..5, i.e. rows e, d, c, b, a
  expect_identical(el$key, c("e", "d", "c", "b", "a"))
  expect_identical(tooltips(el), paste("row", el$key))
})

test_that("an outlier callout keys only its surviving rows", {
  d <- data.frame(x = 1:12, y = c(1:10, 100, -100), id = letters[1:12])
  L <- vellumplot:::.apply_stat(vellumplot:::.resolve_layer(
    (vplot(d) |>
      mark_outlier_label(x = x, y = y, data_id = id, tooltip = id))@layers[[1]],
    d,
    NULL
  ))
  expect_identical(L$meta$data_id, c("k", "l"))
  expect_identical(L$meta$tooltip, c("k", "l"))
})

test_that("bin2d/hex cells never carry per-row keys", {
  # one point per bin: as many cells as rows, which used to slip past the length
  # guard and key each cell with an unrelated row
  d <- data.frame(
    x = c(4, 1, 3, 2),
    y = c(4, 1, 3, 2),
    id = c("d", "a", "c", "b")
  )
  expect_warning(
    el <- keyed_elements(
      vplot(d) |> mark_bin2d(x = x, y = y, data_id = id, tooltip = id, bins = 4)
    ),
    "drops `data_id` and `tooltip`"
  )
  expect_equal(nrow(el), 0L)
  expect_warning(
    el <- keyed_elements(
      vplot(d) |> mark_hex(x = x, y = y, data_id = id, bins = 4)
    ),
    "drops `data_id`"
  )
  expect_equal(nrow(el), 0L)
  # a constant tooltip still reaches every cell, keyed by cell index
  el <- keyed_elements(
    vplot(d) |> mark_bin2d(x = x, y = y, tooltip = "a bin", bins = 4)
  )
  expect_equal(nrow(el), 4L)
  expect_identical(sort(el$key), paste0("p1-1:l1:", 1:4))
  expect_true(all(tooltips(el) == "a bin"))
})

test_that("a summarising stat keeps values constant within each group", {
  set.seed(31)
  d <- data.frame(
    v = c(stats::rnorm(30), stats::rnorm(30, 3)),
    g = rep(c("p", "q"), each = 30)
  )
  L <- vellumplot:::.apply_stat(vellumplot:::.resolve_layer(
    (vplot(d) |>
      mark_density(x = v, fill = g, data_id = g, tooltip = g))@layers[[1]],
    d,
    NULL
  ))
  expect_length(L$meta$data_id, L$n)
  expect_identical(L$meta$data_id, as.character(L$values$fill))
  expect_identical(as.character(L$meta$tooltip), as.character(L$values$fill))
  # a per-row value varies within a group: no single value, so it is dropped
  L2 <- vellumplot:::.apply_stat(vellumplot:::.resolve_layer(
    (vplot(d) |>
      mark_density(x = v, fill = g, data_id = g, tooltip = v))@layers[[1]],
    d,
    NULL
  ))
  expect_null(L2$meta$tooltip)
  expect_identical(L2$meta$data_id, as.character(L2$values$fill))
})

test_that("a data_id that varies within an element is dropped with a warning, keeping the rest", {
  set.seed(33)
  d <- data.frame(
    v = c(stats::rnorm(30), stats::rnorm(30, 3)),
    g = rep(c("p", "q"), each = 30),
    id = paste0("r", 1:60)
  )
  p <- vplot(d) |>
    mark_density(x = v, fill = g, data_id = id, tooltip = g) |>
    facet_wrap(~g)
  w <- collect_warnings(el <- keyed_elements(p))
  # one warning for the layer, however many panels
  expect_length(w, 1L)
  expect_match(w, "`mark_density()` drops `data_id` (layer 1)", fixed = TRUE)
  expect_match(w, "default key", fixed = TRUE)
  # the per-group tooltip still reaches each curve, under a default key
  expect_setequal(tooltips(el), c("p", "q"))
  expect_true(all(grepl("^p1-[12]:l1:", el$key)))
  # a value that can be kept warns nothing
  expect_no_warning(keyed_elements(
    vplot(d) |> mark_density(x = v, fill = g, data_id = g, tooltip = g)
  ))
})

test_that("a data_id constant within each bar or bin keys it, with no warning", {
  mt <- mtcars
  for (p in list(
    vplot(mt) |> mark_bar(x = factor(cyl), data_id = factor(cyl)),
    vplot(mt) |> mark_bar(y = factor(cyl), data_id = cyl),
    vplot(mt) |> mark_histogram(x = cyl, data_id = cyl, bins = 3)
  )) {
    expect_no_warning(el <- keyed_elements(p))
    expect_setequal(el$key, c("4", "6", "8"))
  }
  # within each bar of a fill group too
  expect_no_warning(
    el <- keyed_elements(
      vplot(mt) |>
        mark_bar(x = factor(cyl), fill = factor(am), data_id = paste(cyl, am))
    )
  )
  expect_length(el$key, 6L)
  # on a log axis each bin keeps its key, as the stat binned it
  d2 <- data.frame(
    x = c(1, 2, 10, 20, 100, 200),
    b = rep(c("a", "b", "c"), each = 2)
  )
  for (p in list(
    vplot(d2) |>
      mark_histogram(
        x = x,
        breaks = c(0.5, 5, 50, 500),
        data_id = b,
        tooltip = after_stat(count)
      ) |>
      scale_x_log10(),
    vplot(d2) |>
      mark_histogram(x = x, bins = 3, boundary = 0, data_id = b) |>
      scale_x_log10()
  )) {
    expect_no_warning(el <- keyed_elements(p))
    expect_setequal(el$key, c("a", "b", "c"))
  }
  # a squished row is compared within the bin it is counted in
  d3 <- data.frame(x = c(-5, 0.5, 1.5, 2.5), id = c("z", "a", "b", "c"))
  expect_warning(
    keyed_elements(
      vplot(d3) |>
        mark_histogram(x = x, breaks = 0:3, data_id = id) |>
        scale_x_continuous(limits = c(0, 3), oob = scales::squish)
    ),
    "drops `data_id`"
  )
  # a per-row id spans a bin: dropped, and with nothing else declared, no
  # default key is promised
  w <- collect_warnings(
    el <- keyed_elements(
      vplot(mt) |> mark_histogram(x = mpg, data_id = rownames(mt), bins = 3)
    )
  )
  expect_match(w, "drops `data_id`")
  expect_no_match(w, "default key")
  expect_equal(nrow(el), 0L)
})

# --- dot-plot and count provenance -----------------------------------------

set.seed(32)
dots <- data.frame(
  v = round(stats::rnorm(40), 1),
  g = rep(c("p", "q"), 20),
  f = rep(c("A", "B"), each = 20)
)

test_that("dot-plot provenance names every source row it draws", {
  prov <- plot_provenance(vplot(dots) |> mark_dotplot(x = v, fill = g))
  expect_length(prov, 1L) # one point grob, its fill per dot
  expect_setequal(prov[[1]]$rows, seq_len(nrow(dots)))
})

test_that("faceted dot-plot provenance maps to the plot data's rows", {
  prov <- plot_provenance(
    vplot(dots) |> mark_dotplot(x = v, fill = g) |> facet_wrap(~f)
  )
  expect_length(prov, 2L) # one point grob per panel
  for (e in prov) {
    expect_length(unique(dots$f[e$rows]), 1L)
    expect_length(e$rows, 20L)
  }
  expect_setequal(unlist(lapply(prov, `[[`, "rows")), seq_len(nrow(dots)))
})

test_that("layer-data dot-plot provenance keys the layer's own rows", {
  prov <- plot_provenance(
    vplot(data.frame(a = 1, b = 1)) |>
      mark_point(x = a, y = b) |>
      mark_dotplot(data = dots, x = v, fill = g)
  )
  dp <- Filter(function(e) identical(e$source, "layer:2"), prov)
  expect_length(dp, 1L)
  expect_setequal(dp[[1]]$rows, seq_len(nrow(dots)))
})

test_that("a count layer names every coincident row it merges", {
  d <- data.frame(
    x = c(1, 1, 2, 1),
    y = c(1, 1, 2, 1),
    g = c("a", "a", "b", "a")
  )
  prov <- plot_provenance(vplot(d) |> mark_count(x = x, y = y, color = g))
  # one grob for the layer, each bubble in its own colour
  expect_length(prov, 1L)
  expect_setequal(prov[[1]]$rows, 1:4)
})

test_that("an unused factor level forms no group and warns nothing", {
  d <- data.frame(
    x = c(1, 2, 3, 5, 2, 4, 6, 7),
    y = c(2, 1, 4, 3, 5, 2, 6, 4),
    g = factor(rep(c("a", "b"), 4), levels = c("a", "b", "c"))
  )
  plots <- list(
    vplot(d) |> mark_density(x = x, fill = g),
    vplot(d) |>
      mark_smooth(x = x, y = y, color = g, method = "lm", formula = y ~ x),
    vplot(d) |> mark_ecdf(x = x, color = g),
    vplot(d) |> mark_qq(sample = x, color = g)
  )
  for (p in plots) {
    expect_no_warning(plot_svg(p))
  }
  # the two used levels are still drawn
  v <- layer_values(plots[[1]])
  expect_setequal(as.character(unique(v$fill)), c("a", "b"))
})

test_that("a number mapped to colour that is also the group keeps its continuous scale through a grouped stat", {
  sm <- vplot(mtcars) |>
    mark_smooth(
      x = wt,
      y = mpg,
      color = cyl,
      group = cyl,
      method = "lm",
      formula = y ~ x
    )
  expect_no_warning(expect_no_message(sc <- train_scales(sm)))
  expect_identical(sc$color$type, "continuous")
  expect_equal(sc$color$range, c(4, 8))
  # each fit keeps its group's number
  v <- layer_values(sm)
  expect_setequal(unique(v$color), c(4, 6, 8))
})

test_that("a grouped ECDF holds each group's rows once, and each step names its group's rows", {
  set.seed(3)
  d <- data.frame(x = rnorm(300), g = sample(c("a", "b", "c"), 300, TRUE))
  p <- vplot(d) |> mark_ecdf(x = x, color = g)
  r <- vellumplot:::.resolve_layers(p)[[1]]
  er <- r$stat_map$element_rows
  # one entry per output row, but the rows are stored once per group
  expect_identical(vellumplot:::.element_rows_n(er), r$n)
  expect_identical(sum(lengths(er$rows)), nrow(d))
  prov <- attr(vellum::as_vellum_scene(p), "vellumplot_provenance")
  expect_length(prov, 3L)
  for (e in prov) {
    rows <- e$element_rows %||% e$rows
    expect_length(unique(d$g[rows]), 1L)
    expect_identical(rows, which(d$g == d$g[rows[1]]))
  }
})

test_that("stacked ECDF areas over different ranges still name each group's rows", {
  set.seed(5)
  d <- data.frame(
    x = c(rnorm(40), rnorm(40, 3)),
    g = rep(c("a", "b"), each = 40)
  )
  # the groups step at different x, so stacking re-grids them
  p <- vplot(d) |>
    mark_area(x = x, fill = g, stat = "ecdf", position = "stack")
  prov <- attr(vellum::as_vellum_scene(p), "vellumplot_provenance")
  expect_length(prov, 2L)
  for (e in prov) {
    rows <- e$element_rows %||% e$rows
    expect_identical(rows, which(d$g == d$g[rows[1]]))
  }
})
