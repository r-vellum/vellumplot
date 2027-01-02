# Emitted-scene provenance: the row-key / scale-ref metadata schema (DESIGN §4).
# `plot_provenance()` is the public accessor; these tests keep the schema
# populated and correct, and pin the row-key refinement of the emitters.

test_that("plot_provenance() is exported and returns the record schema", {
  expect_true("plot_provenance" %in% getNamespaceExports("vellumplot"))
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  prov <- plot_provenance(p)
  expect_type(prov, "list")
  expect_setequal(
    names(prov[[1]]),
    c(
      "id",
      "layer",
      "mark",
      "kind",
      "panel",
      "channels",
      "rows",
      "source",
      "n_elements"
    )
  )
  # one point per row: the element rows are `rows` as they stand
  expect_identical(prov[[1]]$n_elements, nrow(mtcars))
})

test_that("refined emitters carry per-row keys, not the whole layer", {
  df <- data.frame(
    x = c(1, 2, 3, 1, 2, 3),
    y = c(1, 2, 3, 2, 3, 4),
    g = rep(c("a", "b"), each = 3)
  )
  # two lines (one per colour group): each record's rows are its group's rows,
  # covering the layer exactly once between them (not the whole layer each).
  prov <- plot_provenance(vplot(df) |> mark_line(x = x, y = y, color = g))
  lines <- Filter(function(e) e$mark == "line" && e$kind == "mark", prov)
  expect_length(lines, 2L)
  expect_false(any(vapply(
    lines,
    function(e) length(e$rows) == nrow(df),
    logical(1)
  )))
  expect_setequal(sort(unlist(lapply(lines, `[[`, "rows"))), seq_len(nrow(df)))

  # an area mark refines the same way
  aprov <- plot_provenance(vplot(df) |> mark_area(x = x, y = y, fill = g))
  areas <- Filter(function(e) e$mark == "area" && e$kind == "mark", aprov)
  expect_setequal(sort(unlist(lapply(areas, `[[`, "rows"))), seq_len(nrow(df)))
})

test_that("every emitted mark grob gets a provenance record with a stable id", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    mark_smooth(x = wt, y = mpg, method = "loess", formula = y ~ x)
  prov <- plot_provenance(p)
  expect_gt(length(prov), 0)
  ids <- vapply(prov, `[[`, character(1), "id")
  # ids are unique (the join key) and stable (prefixed by layer-<i>-<mark>).
  expect_equal(length(unique(ids)), length(ids))
  expect_true(all(grepl("^layer-\\d+-\\w+-g\\d+$", ids)))
  expect_true(any(grepl("^layer-1-point", ids)))
  expect_true(any(grepl("^layer-2-smooth", ids)))
})

test_that("the grob id matches the SVG data-vellum-id (the join key holds)", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  prov <- plot_provenance(p)
  id <- prov[[1]]$id
  f <- local_tempfile(fileext = ".svg")
  render_plot(p, f)
  svg <- paste(readLines(f), collapse = "")
  expect_match(svg, id, fixed = TRUE)
})

test_that("channels carry the scale-ref for each mapped aesthetic", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl), size = hp)
  e <- plot_provenance(p)[[1]]
  expect_setequal(names(e$channels), c("x", "y", "color", "size"))
  expect_equal(e$channels$x$scale, "x")
  expect_equal(e$channels$x$type, "continuous")
  expect_equal(e$channels$color$scale, "color")
  expect_equal(e$channels$color$type, "discrete")
})

test_that("channels carry alpha, linetype, linewidth and pattern scale-refs", {
  df <- data.frame(
    x = rep(1:4, 2),
    y = c(1:4, 4:1),
    g = rep(c("a", "b"), each = 4),
    w = rep(c(1, 3), each = 4)
  )
  e <- plot_provenance(
    vplot(df) |> mark_line(x = x, y = y, linetype = g, linewidth = w)
  )[[1]]
  expect_equal(e$channels$linetype$scale, "linetype")
  expect_equal(e$channels$linetype$type, "linetype")
  # a line reads the line-width scale, not the edge-width one
  expect_equal(e$channels$linewidth$scale, "linewidth")

  e <- plot_provenance(
    vplot(mtcars) |> mark_point(x = wt, y = mpg, alpha = hp)
  )[[1]]
  expect_equal(e$channels$alpha$scale, "alpha")

  e <- plot_provenance(
    vplot(mtcars) |>
      mark_tile(x = factor(cyl), y = factor(gear), pattern = factor(am))
  )[[1]]
  expect_equal(e$channels$pattern$scale, "pattern")
})

test_that("every consumer reads the one aesthetic registry", {
  reg <- vellumplot:::.AES_REGISTRY
  # the trainer trains exactly the registered scales, in registry order
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  sc <- vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p))
  expect_identical(names(sc), names(reg))
  # every legend row names a trainer, and every trainer exists
  for (e in reg) {
    if (!is.null(e$guide)) {
      expect_false(is.null(e$trainer))
    }
    if (!is.null(e$trainer)) {
      expect_true(is.function(vellumplot:::.aes_trainer(e)))
    }
  }
  # channel routing: fill has its own scale; linewidth splits by mark
  expect_identical(
    vellumplot:::.aes_scale_for_channel("fill", "point"),
    "fill"
  )
  expect_identical(
    vellumplot:::.aes_scale_for_channel("linewidth", "edges"),
    "edge_width"
  )
  expect_identical(
    vellumplot:::.aes_scale_for_channel("linewidth", "line"),
    "linewidth"
  )
})

test_that("legend merge rules come from the registry", {
  # the keyed legends join ggplot2's title-and-keys merge
  merging <- names(Filter(
    function(e) isTRUE(e$legend_merge),
    .AES_REGISTRY
  ))
  expect_setequal(
    merging,
    c("color", "fill", "size", "shape", "linewidth", "alpha", "linetype")
  )
  # the edge colour guide folds into the node one on the registry's fields
  col <- list(type = "discrete", name = "g", levels = c("a", "b"), colors = 1:2)
  edge <- col
  expect_true(.aes_can_merge(edge, col, "edge_color", "color"))
  edge$levels <- c("a", "c")
  expect_false(.aes_can_merge(edge, col, "edge_color", "color"))
  # no registered partner, no fold
  expect_false(.aes_can_merge(col, edge, "color", "edge_color"))
})

test_that("row-keys partition the layer across style groups", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  prov <- plot_provenance(p)
  pts <- Filter(function(e) e$mark == "point" && e$kind == "mark", prov)
  rows <- sort(unlist(lapply(pts, `[[`, "rows")))
  # each input row appears in exactly one style group
  expect_equal(rows, seq_len(nrow(mtcars)))
})

test_that("faceting yields unique ids and per-panel keys", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> facet_wrap(~cyl)
  prov <- plot_provenance(p)
  ids <- vapply(prov, `[[`, character(1), "id")
  expect_equal(length(unique(ids)), length(ids))
  panels <- unique(vapply(prov, `[[`, character(1), "panel"))
  expect_true(all(grepl("^panel-\\d+-\\d+$", panels)))
  expect_gt(length(panels), 1)
})

test_that("composition accumulates provenance across sub-plots", {
  p <- (vplot(mtcars) |> mark_point(x = wt, y = mpg)) |>
    concat(vplot(mtcars) |> mark_point(x = hp, y = mpg))
  prov <- plot_provenance(p)
  ids <- vapply(prov, `[[`, character(1), "id")
  expect_equal(length(unique(ids)), length(ids))
  expect_setequal(
    unique(vapply(prov, `[[`, character(1), "panel")),
    c("cell-1", "cell-2")
  )
})

test_that("a block names its panels per cell", {
  a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  # (the faceted cell, whose panel grid differs, is a block; the plain
  # one aligns and records its cell)
  prov <- plot_provenance(concat(a, a |> facet_grid(am ~ vs), design = "AB"))
  expect_setequal(
    unique(vapply(prov, `[[`, character(1), "panel")),
    c(
      "cell-1",
      "cell-2-panel-1-1",
      "cell-2-panel-1-2",
      "cell-2-panel-2-1",
      "cell-2-panel-2-2"
    )
  )
})

test_that("repel label names stay unique across composition cells", {
  d <- data.frame(x = 1:6, y = c(2, 3, 1, 5, 4, 6), l = letters[1:6])
  rp <- vplot(d) |> mark_text(x = x, y = y, label = l, repel = TRUE)
  names_of <- function(x) {
    grep(
      "^repel:",
      vellum::vl_node_names(vellum::as_vellum_scene(x)),
      value = TRUE
    )
  }
  for (comp in list(hconcat(rp, rp), hconcat(rp, rp |> coord_fixed()))) {
    nm <- names_of(comp)
    expect_length(nm, 2L)
    expect_false(anyDuplicated(nm) > 0L)
    expect_true(all(grepl("^repel:cell-[12][:-]", nm)))
  }
})

test_that("effect underlay copies are tagged kind = 'effect'", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, effects = list(glow()))
  prov <- plot_provenance(p)
  kinds <- vapply(prov, `[[`, character(1), "kind")
  expect_true(any(kinds == "effect")) # the glow copies
  expect_equal(sum(kinds == "mark"), 1L) # the single crisp core
})

test_that("provenance records are serializable (plain data, no closures)", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  prov <- plot_provenance(p)
  # round-trips through serialize(): fails if any leaf is an environment/closure
  expect_identical(unserialize(serialize(prov, NULL)), prov)
})

# --- row keys refer to the source table, not the panel subset ----------------

# "<panel>|<rows>" for every mark record, in emission order.
panel_row_keys <- function(p) {
  vapply(
    Filter(function(e) e$kind == "mark", plot_provenance(p)),
    function(e) paste0(e$panel, "|", paste(e$rows, collapse = ",")),
    character(1)
  )
}

test_that("facet_wrap row keys are rows of the plot data, per panel", {
  d <- data.frame(x = 1:6, y = 1:6, f = rep(c("a", "b"), each = 3))
  p <- vplot(d) |> mark_point(x = x, y = y) |> facet_wrap(~f)
  expect_identical(panel_row_keys(p), c("panel-1-1|1,2,3", "panel-1-2|4,5,6"))
  expect_true(all(vapply(plot_provenance(p), `[[`, "", "source") == "plot"))
})

test_that("facet_grid row keys are rows of the plot data, per panel", {
  d <- data.frame(
    x = 1:8,
    y = 1:8,
    r = rep(c("p", "q"), each = 4),
    c = rep(c("u", "v"), times = 4)
  )
  p <- vplot(d) |> mark_point(x = x, y = y) |> facet_grid(r ~ c)
  expect_identical(
    panel_row_keys(p),
    c("panel-1-1|1,3", "panel-1-2|2,4", "panel-2-1|5,7", "panel-2-2|6,8")
  )
})

test_that("grouped emitters under facets key each group's original rows", {
  d <- data.frame(
    x = 1:8,
    y = c(1, 3, 2, 4, 1, 3, 2, 4),
    g = rep(c("a", "b"), times = 4),
    f = rep(c("p", "q"), each = 4)
  )
  p <- vplot(d) |> mark_line(x = x, y = y, color = g) |> facet_wrap(~f)
  prov <- Filter(function(e) e$kind == "mark", plot_provenance(p))
  for (e in prov) {
    # every row in a line belongs to one colour group and to this panel's facet
    expect_length(unique(d$g[e$rows]), 1L)
    expect_length(unique(d$f[e$rows]), 1L)
  }
  expect_setequal(unlist(lapply(prov, `[[`, "rows")), seq_len(nrow(d)))
})

test_that("an aggregating stat keys the whole panel subset under facets", {
  p <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 5) |> facet_wrap(~am)
  prov <- Filter(function(e) e$kind == "mark", plot_provenance(p))
  by_panel <- split(prov, vapply(prov, `[[`, "", "panel"))
  expect_setequal(by_panel[["panel-1-1"]][[1]]$rows, which(mtcars$am == 0))
  expect_setequal(by_panel[["panel-1-2"]][[1]]$rows, which(mtcars$am == 1))
  for (e in prov) {
    expect_identical(e$source, "plot")
  }
})

test_that("a layer's own data keys rows of that data and says so", {
  d <- data.frame(x = 1:6, y = 1:6)
  ld <- data.frame(x = c(1.5, 2.5, 3.5), y = c(5, 4, 3), g = c("a", "b", "a"))
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    mark_point(data = ld, x = x, y = y, color = g)
  prov <- plot_provenance(p)
  l2 <- Filter(function(e) e$layer == 2L, prov)
  expect_true(all(vapply(l2, `[[`, "", "source") == "layer:2"))
  # one grob for the layer, its points in the layer data's row order
  expect_length(l2, 1L)
  expect_identical(l2[[1]]$rows, 1:3)
  l1 <- Filter(function(e) e$layer == 1L, prov)
  expect_identical(l1[[1]]$source, "plot")
})

test_that("faceted layer data keys rows of that data, per panel", {
  d <- data.frame(x = 1:4, y = 1:4, f = rep(c("a", "b"), each = 2))
  ld <- data.frame(x = c(2, 3, 2.5), y = c(2, 3, 1), f = c("b", "a", "b"))
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    mark_point(data = ld, x = x, y = y) |>
    facet_wrap(~f)
  l2 <- Filter(function(e) e$layer == 2L, plot_provenance(p))
  rows <- stats::setNames(
    lapply(l2, `[[`, "rows"),
    vapply(l2, `[[`, "", "panel")
  )
  expect_identical(rows[["panel-1-1"]], 2L)
  expect_identical(rows[["panel-1-2"]], c(1L, 3L))
})

test_that("NA rows do not shift the keys of the rows after them", {
  d <- data.frame(
    x = c(1, NA, 3, 4, 5, 6),
    y = c(1, 2, 3, NA, 5, 6),
    g = c("a", NA, "b", "a", NA, "b"),
    f = rep(c("p", "q"), each = 3)
  )
  p <- vplot(d) |> mark_point(x = x, y = y, color = g) |> facet_wrap(~f)
  # rows 2 and 4 miss a position: removed, so no element keys them
  expect_warning(
    prov <- Filter(function(e) e$kind == "mark", plot_provenance(p)),
    "Removed 2 rows"
  )
  for (e in prov) {
    # each panel's grob keys only that panel's rows
    expect_length(unique(d$f[e$rows]), 1L)
  }
  q <- Filter(function(e) e$panel == "panel-1-2", prov)
  expect_setequal(unlist(lapply(q, `[[`, "rows")), 5:6)
  expect_false(any(c(2L, 4L) %in% unlist(lapply(prov, `[[`, "rows"))))
})

test_that("z-reordered layers still name their own data by spec position", {
  d <- data.frame(x = 1:3, y = 1:3)
  ld <- data.frame(x = c(1.5, 2.5), y = c(2, 1))
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    mark_point(data = ld, x = x, y = y)
  p@layers[[1]]@z <- 1L # draw the plot-data layer last
  prov <- plot_provenance(p)
  srcs <- unique(vapply(prov, `[[`, "", "source"))
  expect_setequal(srcs, c("plot", "layer:2"))
  ld_rows <- unlist(lapply(
    Filter(function(e) e$source == "layer:2", prov),
    `[[`,
    "rows"
  ))
  expect_setequal(ld_rows, 1:2)
})

test_that("provenance_payload() ships the table each element's rows refer to", {
  d <- data.frame(x = 1:4, y = 1:4, f = rep(c("a", "b"), each = 2))
  ld <- data.frame(x = c(2.5, 3.5), y = c(1, 2), lab = c("p", "q"))
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    mark_point(data = ld, x = x, y = y)
  pl <- provenance_payload(p, values = TRUE)
  srcs <- vapply(pl$elements, `[[`, "", "source")
  expect_setequal(srcs, c("plot", "layer:2"))
  expect_setequal(names(pl$sources), c("plot", "layer:2"))
  expect_identical(unlist(pl$sources[["layer:2"]]$fields), names(ld))
  expect_length(pl$sources[["layer:2"]]$data, nrow(ld))
  expect_identical(pl$sources[["layer:2"]]$data[[2]]$lab, "q")
  expect_length(pl$sources$plot$data, nrow(d))
  # the top-level `fields` / `data` stay the plot data for existing hosts
  expect_identical(unlist(pl$fields), names(d))
  expect_length(pl$data, nrow(d))
  # every element's rows index its own source table
  for (e in pl$elements) {
    n <- length(pl$sources[[e$source]]$data)
    expect_true(all(e$rows >= 1L & e$rows <= n))
  }
  # without values, sources carry fields only
  pl0 <- provenance_payload(p)
  expect_null(pl0$sources[["layer:2"]]$data)
  expect_null(pl0$data)
})

test_that("provenance_payload_from_scene() gives the payload of the scene it is handed, compiling nothing", {
  d <- data.frame(
    x = 1:4,
    y = 1:4,
    f = factor(c("a", "b", "a", "b")),
    when = as.Date("2024-01-01") + 0:3
  )
  ld <- data.frame(x = c(2.5, 3.5), y = c(1, 2), lab = c("p", "q"))
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = f) |>
    mark_point(data = ld, x = x, y = y)
  scene <- vellum::as_vellum_scene(p)
  compile <- .plot_scene
  n <- 0L
  local_mocked_bindings(.plot_scene = function(...) {
    n <<- n + 1L
    compile(...)
  })
  pl <- provenance_payload_from_scene(p, scene, values = TRUE)
  expect_identical(n, 0L)
  expect_identical(pl, provenance_payload(p, values = TRUE))
  expect_identical(n, 1L)
  # each row is a record of one-element columns, as a one-row slice gives
  expect_identical(
    pl$data,
    lapply(seq_len(nrow(d)), function(i) as.list(d[i, , drop = FALSE]))
  )
  expect_identical(pl$sources$plot$data, pl$data)
})

test_that("provenance_payload_from_scene() refuses a scene that is no vellum scene", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_error(
    provenance_payload_from_scene(p, 42),
    "must\\s+be\\s+a\\s+vellum\\s+scene,\\s+not\\s+a\\s+number"
  )
  expect_error(provenance_payload_from_scene(p, p), "as_vellum_scene")
})

# Feature 3: consuming provenance (provenance_join) + reproducibility manifest.

test_that("provenance_join ties elements to source rows and geometry", {
  df <- data.frame(wt = mtcars$wt, mpg = mtcars$mpg, cyl = factor(mtcars$cyl))
  p <- vplot(df) |> mark_point(x = wt, y = mpg, color = cyl)
  pj <- provenance_join(p)
  expect_s3_class(pj, "data.frame")
  expect_true(all(c("id", "mark", "rows", "x0", "y0", "n_rows") %in% names(pj)))
  expect_true(all(pj$mark == "point"))
  # the colour rides along per point: one grob draws every row
  expect_identical(nrow(pj), 1L)
  expect_type(pj$rows, "list")
  expect_identical(sum(pj$n_rows), nrow(df))
  # geometry is populated from scene_model
  expect_false(any(is.na(pj$x0)))
})

# Each record's element rows, as a list of one integer vector per element.
elements_of <- function(prov) {
  lapply(prov, .record_element_list)
}

test_that("each point of a colour-mapped scatter keys its own row", {
  df <- data.frame(
    x = 1:40,
    y = (1:40) %% 7,
    g = rep(c("a", "b", "c", "d"), 10)
  )
  p <- vplot(df) |> mark_point(x = x, y = y, color = g)
  prov <- plot_provenance(p)
  expect_length(prov, 1L)
  expect_identical(prov[[1]]$n_elements, 40L)
  expect_null(prov[[1]]$element_rows)
  expect_null(prov[[1]]$element_offsets)
  expect_identical(elements_of(prov)[[1]], as.list(1:40))
  pe <- provenance_join(p, level = "element")
  expect_identical(nrow(pe), 40L)
  expect_identical(pe$element, 1:40)
  expect_true(all(pe$n_rows == 1L))
  expect_false(anyNA(pe$x0))
  # each element's box is its own point, not the layer's
  expect_lt(max(pe$w), max(provenance_join(p)$w))
})

test_that("an unkeyed label has its own box at the element level", {
  df <- data.frame(x = 1:3, y = c(2, 5, 3), lab = c("a", "bb", "ccc"))
  p <- vplot(df) |>
    mark_point(x = x, y = y) |>
    mark_text(x = x, y = y, label = lab)
  pe <- provenance_join(p, level = "element")
  tx <- pe[pe$mark == "text", ]
  expect_identical(tx$element, 1:3)
  expect_identical(tx$rows, list(1L, 2L, 3L))
  expect_false(anyNA(tx[, c("x0", "y0", "x1", "y1", "x", "y", "w", "h")]))
  expect_true(all(is.na(tx$key)))
  # each label sits on its own point, and the longer label is wider
  pt <- pe[pe$mark == "point", ]
  expect_near(tx$x, pt$x, 0.5)
  expect_true(all(diff(tx$w) > 0))
  # the grob row bounds its labels
  pg <- provenance_join(p)
  tg <- pg[pg$mark == "text", ]
  expect_equal(tg$x0, min(tx$x0))
  expect_equal(tg$x1, max(tx$x1))
  # and so in each cell of a composition
  pc <- provenance_join(hconcat(p, p), level = "element")
  expect_identical(sum(pc$mark == "text"), 6L)
  expect_false(anyNA(pc$x0))
})

test_that("a label's text names only the rows of the labels it draws", {
  df <- data.frame(x = 1:4, y = 1:4, s = c(3, 0, 4, 5), l = letters[1:4])
  p <- vplot(df) |>
    mark_label(x = x, y = y, label = l, size = s) |>
    scale_size_identity()
  prov <- Filter(function(e) e$mark == "label", plot_provenance(p))
  expect_length(prov, 2L)
  # the box and the text each draw rows 1, 3 and 4: the zero-size label
  # draws neither
  for (e in prov) {
    expect_identical(e$rows, c(1L, 3L, 4L))
  }
  # the box is the label's one keyed element; the text stays unkeyed
  sm <- scene_model_of(
    vplot(transform(df, id = l)) |>
      mark_label(x = x, y = y, label = l, size = s, data_id = id) |>
      scale_size_identity()
  )
  expect_setequal(sm$elements$key[!is.na(sm$elements$key)], c("a", "c", "d"))
})

test_that("an unkeyed line has its box, and its static render is unchanged", {
  df <- data.frame(x = 1:4, y = c(1, 3, 2, 4), g = rep(c("a", "b"), each = 2))
  p <- vplot(df) |> mark_line(x = x, y = y, color = g)
  pe <- provenance_join(p, level = "element")
  expect_identical(nrow(pe), 2L)
  expect_false(anyNA(pe$x0))
  expect_true(all(is.na(pe$key)))
  # the stand-in keys live only in provenance_join()'s own compile
  svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(p))
  expect_false(grepl("data-key", svg, fixed = TRUE))
  # and as_vellum_scene() takes no argument that would turn them on
  for (x in list(p, hconcat(p, p))) {
    svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(x, element_keys = TRUE))
    expect_false(grepl("data-key", svg, fixed = TRUE))
  }
})

test_that("a counted bar keys the rows it counts, stacked or dodged", {
  df <- data.frame(
    g = rep(c("a", "b", "c", "d"), 10),
    h = rep(c("u", "w"), each = 20)
  )
  for (pos in c("stack", "dodge")) {
    p <- vplot(df) |> mark_bar(x = g, fill = h, position = pos)
    el <- elements_of(plot_provenance(p))[[1]]
    expect_length(el, 8L)
    for (r in el) {
      expect_length(r, 5L)
      expect_length(unique(paste(df$g[r], df$h[r])), 1L)
    }
    expect_setequal(unlist(el), seq_len(nrow(df)))
  }
})

test_that("an identity bar, a tile and a segment each key one row", {
  df <- data.frame(x = 1:6, y = c(3, 1, 2, 5, 4, 6), g = rep(c("a", "b"), 3))
  for (p in list(
    vplot(df) |> mark_bar(x = x, y = y, fill = g, stat = "identity"),
    vplot(df) |> mark_tile(x = x, y = g, fill = y),
    vplot(df) |>
      mark_segment(x = x, y = y, xend = x + 1, yend = y, color = g),
    vplot(df) |> mark_text(x = x, y = y, label = g, color = g)
  )) {
    el <- unlist(elements_of(plot_provenance(p)), recursive = FALSE)
    expect_setequal(unlist(el), 1:6)
    expect_true(all(lengths(el) == 1L))
  }
})

test_that("a line, area or grouped summary keys the rows of its group", {
  set.seed(1)
  df <- data.frame(
    x = 1:40,
    v = rnorm(40),
    g = rep(c("a", "b", "c", "d"), 10),
    h = rep(c("u", "w"), each = 20)
  )
  check <- function(p, by) {
    prov <- suppressMessages(plot_provenance(p))
    # one element standing for several rows (a boxplot's outliers are points,
    # one row each)
    els <- Filter(
      function(el) length(el) == 1L && length(el[[1]]) > 1L,
      elements_of(prov)
    )
    expect_gt(length(els), 0L)
    for (el in els) {
      r <- el[[1]]
      expect_length(unique(df[[by]][r]), 1L)
      expect_identical(length(r), sum(df[[by]] == df[[by]][r[1]]))
    }
  }
  check(vplot(df) |> mark_line(x = x, y = v, color = g), "g")
  check(vplot(df) |> mark_area(x = x, y = v, fill = g), "g")
  check(vplot(df) |> mark_density(x = v, color = h), "h")
  check(vplot(df) |> mark_violin(x = g, y = v), "g")
  check(vplot(df) |> mark_smooth(x = x, y = v, color = h), "h")
  # a box and its whiskers stand for the rows of their category
  check(vplot(df) |> mark_boxplot(x = g, y = v), "g")
})

test_that("a line names only the rows it draws a vertex for", {
  df <- data.frame(x = 1:6, y = c(1, NA, 3, 4, 5, 6), g = rep(c("a", "b"), 3))
  for (p in list(
    vplot(df) |> mark_line(x = x, y = y, color = g),
    vplot(df) |> mark_area(x = x, y = y, fill = g)
  )) {
    prov <- suppressWarnings(plot_provenance(p))
    el <- unlist(elements_of(prov), recursive = FALSE)
    expect_false(2L %in% unlist(el))
    expect_setequal(unlist(el), c(1L, 3:6))
  }
})

test_that("a fitted smooth names its group's rows but stays unkeyed", {
  set.seed(4)
  df <- data.frame(x = 1:30, y = rnorm(30), g = rep(c("a", "b"), 15))
  p <- vplot(df) |>
    mark_point(x = x, y = y, color = g) |>
    mark_smooth(x = x, y = y, color = g) |>
    select_point("pick")
  s <- suppressMessages(vellum::as_vellum_scene(p))
  sm <- vellum::vl_scene_model(s)$elements
  expect_false(any(grepl("smooth", sm$id[!is.na(sm$key)])))
  prov <- Filter(
    function(e) e$mark == "smooth",
    attr(s, "vellumplot_provenance")
  )
  for (el in elements_of(prov)) {
    expect_length(unique(df$g[el[[1]]]), 1L)
  }
})

test_that("a histogram bin and a hex key the rows they count", {
  set.seed(2)
  df <- data.frame(x = rnorm(60), y = rnorm(60))
  el <- elements_of(plot_provenance(
    vplot(df) |> mark_histogram(x = x, bins = 6)
  ))[[1]]
  expect_setequal(unlist(el), 1:60)
  for (r in el[lengths(el) > 0L]) {
    expect_lte(diff(range(df$x[r])), diff(range(df$x)) / 5)
  }
  hex <- plot_provenance(vplot(df) |> mark_hex(x = x, y = y, bins = 5))
  el <- unlist(elements_of(hex), recursive = FALSE)
  expect_setequal(unlist(el), 1:60)
  expect_true(any(lengths(el) > 1L))
})

test_that("element rows are rows of the source table under facets", {
  df <- data.frame(
    x = 1:12,
    y = 1:12,
    g = rep(c("a", "b", "c"), 4),
    f = rep(c("p", "q"), each = 6)
  )
  p <- vplot(df) |> mark_point(x = x, y = y, color = g) |> facet_wrap(~f)
  for (e in plot_provenance(p)) {
    expect_identical(unlist(.record_element_list(e)), e$rows)
  }
  pb <- vplot(df) |> mark_bar(x = g) |> facet_wrap(~f)
  for (e in plot_provenance(pb)) {
    for (r in .record_element_list(e)) {
      expect_length(unique(paste(df$g[r], df$f[r])), 1L)
    }
  }
})

test_that("an ungrouped summary has no per-element rows", {
  set.seed(3)
  df <- data.frame(x = 1:30, y = rnorm(30))
  p <- vplot(df) |> mark_smooth(x = x, y = y)
  prov <- suppressMessages(plot_provenance(p))
  expect_true(all(vapply(prov, function(e) is.null(e$n_elements), NA)))
  pe <- suppressMessages(provenance_join(p, level = "element"))
  expect_true(all(is.na(pe$element)))
  expect_true(all(pe$n_rows == 30L))
})

test_that("inspect_source() keys the marks of a plot with nothing else interactive", {
  df <- data.frame(x = 1:8, y = 1:8, g = rep(c("a", "b"), 4))
  p <- vplot(df) |> mark_point(x = x, y = y, color = g)
  expect_true(all(is.na(provenance_join(p, level = "element")$key)))
  ps <- inspect_source(p)
  pe <- provenance_join(ps, level = "element")
  expect_false(anyNA(pe$key))
  expect_identical(anyDuplicated(pe$key), 0L)
  # keyed for click-to-source only: the records say so, and the legend's
  # swatches stay unkeyed
  expect_true(all(vapply(
    plot_provenance(ps),
    function(e) isTRUE(e$source_keys),
    NA
  )))
  expect_true(provenance_payload(ps)$elements[[1]]$source_keys)
  sm <- vellum::vl_scene_model(vellum::as_vellum_scene(ps))$elements
  expect_true(all(is.na(sm$key) | !is.na(sm$id)))
})

test_that("inspect_source() leaves an otherwise interactive plot's keys alone", {
  df <- data.frame(x = 1:8, y = 1:8, g = rep(c("a", "b"), 4))
  base <- vplot(df) |>
    mark_point(x = x, y = y, color = g, tooltip = g) |>
    mark_line(x = x, y = y)
  ps <- inspect_source(base)
  expect_false(any(vapply(
    plot_provenance(ps),
    function(e) isTRUE(e$source_keys),
    NA
  )))
  keys <- function(p) {
    vellum::vl_scene_model(vellum::as_vellum_scene(p))$elements$key
  }
  expect_identical(keys(ps), keys(base))
  sel <- vplot(df) |>
    mark_point(x = x, y = y, color = g) |>
    select_point("pick")
  expect_identical(keys(inspect_source(sel)), keys(sel))
})

test_that("in a composition only a source-only cell's grobs are flagged", {
  df <- data.frame(wt = mtcars$wt, mpg = mtcars$mpg, cyl = factor(mtcars$cyl))
  a <- vplot(df) |> mark_point(x = wt, y = mpg, color = cyl) |> inspect_source()
  bs <- vplot(df) |> mark_bar(x = cyl, fill = cyl) |> select_point("s")
  bt <- vplot(df) |> mark_point(x = wt, y = mpg, tooltip = cyl)
  flagged <- function(p) {
    prov <- plot_provenance(p)
    ids <- vapply(prov, `[[`, "", "id")
    stats::setNames(vapply(prov, function(e) isTRUE(e$source_keys), NA), ids)
  }
  keys <- function(p) {
    vellum::vl_scene_model(vellum::as_vellum_scene(p))$elements$key
  }
  plain_a <- vplot(df) |> mark_point(x = wt, y = mpg, color = cyl)
  for (pair in list(
    list(a, bs, plain_a, bs),
    list(bs, a, bs, plain_a),
    list(a, bt, plain_a, bt)
  )) {
    comp <- hconcat(pair[[1]], pair[[2]])
    f <- flagged(comp)
    expect_true(any(f))
    expect_false(all(f))
    # the interactive cell keys its marks exactly as without the source cell
    k <- keys(comp)
    ref <- keys(hconcat(pair[[3]], pair[[4]]))
    expect_identical(k[!is.na(ref)], ref[!is.na(ref)])
  }
})

test_that("provenance_payload() ships each element's rows compactly", {
  df <- data.frame(g = rep(c("a", "b", "c"), 4), x = 1:12, y = 1:12)
  pts <- provenance_payload(vplot(df) |> mark_point(x = x, y = y, color = g))
  e <- pts$elements[[1]]
  expect_identical(e$n_elements, 12L)
  expect_null(e$element_rows)
  expect_null(e$element_offsets)
  bars <- provenance_payload(vplot(df) |> mark_bar(x = g))
  e <- bars$elements[[1]]
  expect_identical(e$n_elements, 3L)
  expect_identical(e$element_offsets, c(0L, 4L, 8L, 12L))
  for (i in 1:3) {
    r <- e$element_rows[(e$element_offsets[i] + 1L):e$element_offsets[i + 1L]]
    expect_length(unique(df$g[r]), 1L)
  }
})

test_that("provenance_join() checks its level", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_error(provenance_join(p, level = "row"), class = "rlang_error")
  empty <- provenance_join(vplot(mtcars), level = "element")
  expect_identical(nrow(empty), 0L)
  expect_true(all(c("element", "key", "rows") %in% names(empty)))
})

test_that("provenance_join is empty for a plot with no mark grobs", {
  p <- vplot(mtcars)
  expect_identical(nrow(provenance_join(p)), 0L)
})

test_that("plot_manifest fingerprints data and spec", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  m <- plot_manifest(p)
  expect_identical(m$data$nrow, 32L)
  expect_true(nzchar(m$spec_hash))
  expect_gte(m$n_elements, 1)
  # a data change moves the data hash
  p2 <- vplot(mtcars[1:10, ]) |> mark_point(x = wt, y = mpg)
  expect_false(identical(plot_manifest(p2)$data$hash, m$data$hash))
})

test_that("plot_manifest() of a free() plot is its plot's, and other input is refused", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_identical(plot_manifest(free(p)), plot_manifest(p))
  expect_error(
    plot_manifest(concat(p, p)),
    "must\\s+be\\s+a\\s+<PlotSpec>.*composition\\s+has\\s+no\\s+manifest"
  )
  expect_error(plot_manifest(42), "must\\s+be\\s+a\\s+<PlotSpec>")
})

test_that("plot_svg(manifest=TRUE) embeds a manifest that plot_verify reads", {
  skip_if_not_installed("jsonlite")
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  svg <- plot_svg(p, manifest = TRUE)
  expect_match(svg, "vellumplot-manifest:")
  v <- plot_verify(svg, mtcars)
  expect_true(v$ok)
  # a different dataset fails verification
  expect_false(plot_verify(svg, mtcars[1:5, ])$ok)
})

test_that("plot_svg(manifest = TRUE) warns that a composition or table embeds none", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_warning(
    svg <- plot_svg(hconcat(p, p), manifest = TRUE),
    "manifest`?\\s+is\\s+ignored.*PlotComposition"
  )
  expect_no_match(svg, "vellumplot-manifest:", fixed = TRUE)
  expect_warning(
    svg <- plot_svg(vtable(head(mtcars)), manifest = TRUE),
    "manifest`?\\s+is\\s+ignored"
  )
  expect_no_match(svg, "vellumplot-manifest:", fixed = TRUE)
  expect_no_warning(plot_svg(hconcat(p, p)))
  expect_no_warning(svg <- plot_svg(free(p), manifest = TRUE))
  expect_match(svg, "vellumplot-manifest:", fixed = TRUE)
})

test_that("plot_svg(manifest = TRUE) compiles the plot once and embeds plot_manifest()", {
  skip_if_not_installed("jsonlite")
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  compile <- .plot_scene
  n <- 0L
  local_mocked_bindings(.plot_scene = function(...) {
    n <<- n + 1L
    compile(...)
  })
  svg <- plot_svg(p, manifest = TRUE)
  expect_identical(n, 1L)
  m <- plot_manifest(p)
  expect_identical(n, 2L)
  enc <- sub(".*vellumplot-manifest: ([^ ]+) -->.*", "\\1", svg)
  embedded <- jsonlite::fromJSON(rawToChar(jsonlite::base64_dec(enc)))
  expect_identical(embedded$n_elements, m$n_elements)
  expect_identical(embedded$spec_hash, m$spec_hash)
  expect_identical(embedded$data$hash, m$data$hash)
})

test_that("plots whose data has a column the spec cannot write keep distinct spec hashes", {
  d <- data.frame(x = c(1, 2, 3), y = c(2, 5, 3))
  d$r <- as.roman(1:3)
  expect_error(
    as_spec(vplot(d) |> mark_point(x = x, y = y)),
    class = "vellumplot_unserializable"
  )
  plain <- plot_manifest(vplot(d) |> mark_point(x = x, y = y))$spec_hash
  titled <- plot_manifest(
    vplot(d) |> mark_point(x = x, y = y) |> labs(title = "other")
  )$spec_hash
  expect_false(identical(plain, titled))
  # the refusal is back on after the manifest
  expect_error(
    as_spec(vplot(d) |> mark_point(x = x, y = y)),
    class = "vellumplot_unserializable"
  )
})

test_that("a plot read back from JSON verifies against data with character row names", {
  skip_if_not_installed("jsonlite")
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  back <- spec_from_json(spec_to_json(p))
  expect_identical(rownames(back@data), rownames(mtcars))
  svg <- plot_svg(back, manifest = TRUE)
  expect_true(plot_verify(svg, mtcars)$data_ok)
  # integer row names are not written: they are only the row count
  d <- data.frame(x = 1:3, y = c(2, 4, 3))
  expect_null(as_spec(vplot(d) |> mark_point(x = x, y = y))$data$row_names)
  expect_true(
    plot_verify(
      plot_svg(
        spec_from_json(spec_to_json(vplot(d) |> mark_point(x = x, y = y))),
        manifest = TRUE
      ),
      d
    )$data_ok
  )
})

test_that("a manifest lists the user's columns, not the hidden nudge ones", {
  d <- data.frame(a = c(1, 2, 3), b = c(2, 5, 3), g = c("p", "q", "r"))
  p <- vplot(d) |>
    mark_point(x = a, y = b, position = position_nudge(x = c(0.1, 0.2, 0.3))) |>
    mark_text(x = a, y = b, label = g, nudge_y = c(1, 2, 3))
  m <- plot_manifest(p)
  expect_identical(m$data$columns, list("a", "b", "g"))
  expect_identical(m$data$nrow, 3L)
})

test_that("a plot with per-row nudges verifies against its data", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(a = c(1, 2, 3), b = c(2, 5, 3), g = c("p", "q", "r"))
  p <- vplot(d) |>
    mark_point(x = a, y = b, position = position_nudge(x = c(0.1, 0.2, 0.3))) |>
    mark_text(x = a, y = b, label = g, nudge_y = c(1, 2, 3))
  svg <- plot_svg(p, manifest = TRUE)
  expect_true(plot_verify(svg, d)$data_ok)
  expect_false(plot_verify(svg, d[c(2, 1, 3), ])$data_ok)
  d2 <- d
  d2$b[2] <- 6
  expect_false(plot_verify(svg, d2)$data_ok)
  # the order of a data frame's attributes does not move its hash
  d3 <- d
  attributes(d3) <- rev(attributes(d))
  expect_true(plot_verify(svg, d3)$data_ok)
})

test_that("the data hash is the same for text in latin1 and UTF-8", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(a = 1:2, b = c(2, 4), g = c("caf\u00e9", "na\u00efve"))
  latin <- d
  latin$g <- iconv(d$g, "UTF-8", "latin1")
  latin$f <- factor(latin$g)
  d$f <- factor(d$g)
  expect_identical(Encoding(latin$g), c("latin1", "latin1"))
  p <- vplot(d) |> mark_text(x = a, y = b, label = g)
  svg <- plot_svg(p, manifest = TRUE)
  expect_true(plot_verify(svg, latin)$data_ok)
  expect_identical(
    vellumplot:::.manifest_data_hash(latin),
    vellumplot:::.manifest_data_hash(d)
  )
})

test_that("a manifest in the first format verifies with the hash it was written with", {
  skip_if_not_installed("jsonlite")
  manifest <- list(
    version = "1",
    data = list(hash = rlang::hash(list(names(mtcars), mtcars)), nrow = 32L),
    spec_hash = "x",
    n_elements = 1L,
    fonts = NULL
  )
  json <- jsonlite::toJSON(manifest, auto_unbox = TRUE, null = "null")
  enc <- gsub("\\s", "", jsonlite::base64_enc(json))
  for (payload in c(enc, json)) {
    svg <- paste0("<svg><!-- vellumplot-manifest: ", payload, " --></svg>")
    expect_true(plot_verify(svg, mtcars)$ok)
    expect_false(plot_verify(svg, mtcars[1:5, ])$ok)
  }
})

test_that("plot_verify errors when no manifest is present", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  svg <- plot_svg(p, manifest = FALSE)
  expect_error(plot_verify(svg, mtcars), "manifest")
})

# The accessibility arc: CVD-simulated render, plot_lint(), pattern_hatch(),
# tagged-PDF furniture roles, and font pinning in the reproducibility manifest.

# ---- font pinning in the manifest -------------------------------------------

test_that("plot_manifest() records the resolved fonts", {
  m <- plot_manifest(vplot(mtcars) |> mark_point(x = wt, y = mpg))
  expect_true(!is.null(m$fonts) && nrow(m$fonts) > 0)
  expect_true(all(c("path", "index", "glyphs") %in% names(m$fonts)))
})

test_that("plot_verify() reports a font mismatch distinctly from a data mismatch", {
  skip_if_not_installed("jsonlite")
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  svg <- plot_svg(p, manifest = TRUE)
  # same machine, same data: everything matches
  v <- plot_verify(svg, mtcars)
  expect_true(v$ok)
  expect_true(v$data_ok)
  expect_true(v$fonts_ok)
  # wrong data: data_ok fails, fonts_ok stays TRUE -> a distinct cause
  v2 <- plot_verify(svg, mtcars[1:5, ])
  expect_false(v2$ok)
  expect_false(v2$data_ok)
  expect_true(v2$fonts_ok)
})

test_that("a manifest round-trips through an SVG even with `--` in a column name", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(`a--b` = 1:3, y = 4:6, check.names = FALSE)
  p <- vplot(d) |> mark_point(x = y, y = y)
  svg <- plot_svg(p, manifest = TRUE)
  v <- plot_verify(svg, d)
  expect_true(v$ok)
})

test_that("a layer whose rows differ in opacity or line type keys each row", {
  df <- data.frame(
    x = 1:6,
    y = c(3, 1, 2, 5, 4, 6),
    a = c(0.3, 1, 0.3, 1, 0.6, 0.6),
    g = rep(c("a", "b", "c"), 2)
  )
  # Each layer draws one grob (a point range two: its ranges, then its
  # points), whose elements key the rows in row order; an error bar draws
  # three segments per row: bars, lower caps, upper caps.
  check <- function(p, rows, grobs = 1L) {
    prov <- Filter(function(e) e$kind == "mark", plot_provenance(p))
    expect_length(prov, grobs)
    for (el in elements_of(prov)) {
      expect_identical(unlist(el), rows)
    }
  }
  check(vplot(df) |> mark_point(x = x, y = y, alpha = a), 1:6)
  check(
    vplot(df) |>
      mark_pointrange(x = x, y = y, ymin = y - 1, ymax = y + 1, alpha = a),
    1:6,
    grobs = 2L
  )
  check(vplot(df) |> mark_bar(x = x, y = y, alpha = a, stat = "identity"), 1:6)
  check(
    vplot(df) |>
      mark_segment(
        x = x,
        y = y,
        xend = x + 1,
        yend = y,
        alpha = a,
        linetype = g
      ),
    1:6
  )
  check(
    vplot(df) |> mark_errorbar(x = x, ymin = y - 1, ymax = y + 1, linetype = g),
    rep(1:6, 3)
  )
  check(vplot(df) |> mark_rug(x = x, alpha = a, linetype = g), 1:6)
})

test_that("a layer's own data is named by its place in the spec when layers draw sorted by z", {
  d <- data.frame(x = 1:3, y = 1:3)
  ld <- data.frame(x = c(1.5, 2.5), y = c(2, 1))
  # the nodes (z = 3) draw after the points, but are the spec's first layer
  p <- vplot(d) |>
    mark_nodes(data = ld, x = x, y = y) |>
    mark_point(x = x, y = y)
  srcs <- unique(vapply(plot_provenance(p), `[[`, "", "source"))
  expect_setequal(srcs, c("plot", "layer:1"))
  expect_setequal(names(provenance_payload(p)$sources), c("plot", "layer:1"))
})
