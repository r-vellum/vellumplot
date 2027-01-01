# Default element keys (an interactive plot with no data_id) must be
# unique across facet panels. They used to be row positions within each panel's
# layer, so they repeated: hovering or brushing in one panel lit up the marks
# sharing those positions in every other panel.
#
# Every default key names its panel, layer and row --
# "p<r>-<c>:l<layer>:<row>" -- in single-panel plots too, so default keys never
# collide across panels or layers; composition cells prefix it with their id.

.fk_keyed <- function(p) {
  el <- scene_model_of(p)$elements
  el[!is.na(el$key), , drop = FALSE]
}

.fk_join <- function(el) {
  vapply(el$meta, function(m) m$join %||% NA_character_, character(1))
}

test_that("default keys are unique across facet_wrap panels", {
  p <- cars_pts() |>
    facet_wrap(~cyl) |>
    select_point("s")
  el <- .fk_keyed(p)
  expect_equal(nrow(el), nrow(mtcars))
  expect_false(anyDuplicated(el$key) > 0L)
  # "p<r>-<c>:l<layer>:<source row>", and the source row rides along as `join`
  expect_true(all(grepl("^p\\d+-\\d+:l1:\\d+$", el$key)))
  expect_setequal(.fk_join(el), as.character(seq_len(nrow(mtcars))))
  expect_identical(sub("^.*:", "", el$key), .fk_join(el))
})

test_that("default keys are unique across facet_grid panels", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = condition("s", "red", "grey")) |>
    facet_grid(am ~ gear) |>
    select_point("s")
  el <- .fk_keyed(p)
  expect_gte(nrow(el), nrow(mtcars))
  expect_false(anyDuplicated(el$key) > 0L)
})

test_that("a layer repeated in every panel still gets unique keys", {
  # the second layer's data has no facet column, so every panel draws all of it
  ref <- data.frame(wt = c(2, 4), mpg = c(15, 30))
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_point(data = ref, x = wt, y = mpg, color = "red") |>
    facet_wrap(~cyl) |>
    select_point("s")
  el <- .fk_keyed(p)
  ref_el <- el[el$id != el$id[[1L]] & grepl("layer-2", el$id), , drop = FALSE]
  expect_equal(nrow(ref_el), 2L * 3L)
  expect_false(anyDuplicated(ref_el$key) > 0L)
  # ... while the same reference row keeps one join id in every panel
  expect_setequal(.fk_join(ref_el), c("1", "2"))
})

test_that("a single-panel plot keys by panel, layer and row, with no join", {
  p <- cars_pts() |> select_point("s")
  el <- .fk_keyed(p)
  expect_identical(el$key, paste0("p1-1:l1:", seq_len(nrow(mtcars))))
  expect_true(all(is.na(.fk_join(el))))
})

test_that("a declared data_id is used as given in a faceted plot", {
  df <- data.frame(wt = mtcars$wt, mpg = mtcars$mpg, cyl = mtcars$cyl)
  df$model <- rownames(mtcars)
  p <- vplot(df) |>
    mark_point(x = wt, y = mpg, data_id = model) |>
    facet_wrap(~cyl)
  el <- .fk_keyed(p)
  expect_setequal(el$key, df$model)
  expect_true(all(is.na(.fk_join(el))))
})

test_that("an aggregated layer in facets gets unique keys without a join", {
  p <- vplot(mtcars) |>
    mark_bar(x = factor(gear), stat = "count") |>
    facet_wrap(~am) |>
    select_point("s")
  el <- .fk_keyed(p)
  skip_if(nrow(el) == 0L, "bars not keyed")
  expect_false(anyDuplicated(el$key) > 0L)
  expect_true(all(is.na(.fk_join(el))))
})

test_that("faceted composition cells prefix their keys with the cell id", {
  # Each faceted cell names its panels `panel-r-c`, so without the cell
  # id two cells shared "panel-1-1:3" and a hover in one lit up the other.
  fp <- cars_pts() |>
    facet_wrap(~am) |>
    select_point("s")
  el <- .fk_keyed(hconcat(fp, fp))
  expect_equal(nrow(el), 2L * nrow(mtcars))
  expect_false(anyDuplicated(el$key) > 0L)
  expect_true(all(grepl("^cell-[12]:p1-[12]:l1:\\d+$", el$key)))
  # the source row is still the join, shared by both cells
  expect_identical(sub("^.*:", "", el$key), .fk_join(el))
  expect_setequal(
    .fk_join(el)[startsWith(el$key, "cell-2:")],
    as.character(seq_len(nrow(mtcars)))
  )
})

test_that("an unaligned single-panel cell next to a faceted one is prefixed too", {
  sp <- vplot(mtcars) |> mark_point(x = wt, y = mpg, tooltip = cyl)
  fp <- sp |> facet_wrap(~am)
  el <- .fk_keyed(hconcat(sp, fp))
  el <- el[!grepl("^legend:", el$key), , drop = FALSE]
  one <- el[startsWith(el$key, "cell-1:"), , drop = FALSE]
  expect_equal(nrow(one), nrow(mtcars))
  expect_identical(one$key, paste0("cell-1:p1-1:l1:", .fk_join(one)))
  expect_true(all(startsWith(el$key, "cell-")))
})

test_that("a lone faceted plot's keys are unchanged by the cell prefix", {
  fp <- cars_pts() |>
    facet_wrap(~am) |>
    select_point("s")
  el <- .fk_keyed(fp)
  expect_true(all(grepl("^p1-[12]:l1:\\d+$", el$key)))
})

test_that("default keys never equal another layer's user data_id", {
  # A default key always carries panel and layer, so it cannot look like a
  # plain user id: a line keyed by its first row, "1", would share the key of
  # the point whose data_id is 1, and a host would select both together.
  ts <- data.frame(t = 1:5, v = c(2, 4, 3, 5, 1))
  for (p in list(
    vplot(ts) |>
      mark_line(x = t, y = v) |>
      mark_point(x = t, y = v, data_id = t) |>
      select_point("s"),
    vplot(ts) |>
      mark_line(x = t, y = v, tooltip = "line") |>
      mark_point(x = t, y = v, data_id = t)
  )) {
    el <- .fk_keyed(p)
    line <- el$key[el$mark == "line"]
    pts <- el$key[el$mark == "point"]
    expect_identical(pts, as.character(ts$t)) # user ids as given
    # a series key of its own: its first row's + "\u241fs<layer>"
    expect_identical(line, "p1-1:l1:1\u241fs1")
    expect_length(intersect(line, pts), 0L)
  }
})

test_that("two default-keyed layers never share a key", {
  # a line series' key is its first row, so "1"/"4" used to equal point keys and
  # selecting a point selected a line too
  df <- data.frame(
    t = rep(1:3, 2),
    v = c(1, 3, 2, 2, 1, 3),
    g = rep(c("a", "b"), each = 3)
  )
  el <- .fk_keyed(
    vplot(df) |>
      mark_line(x = t, y = v, color = g) |>
      mark_point(x = t, y = v) |>
      select_point("s")
  )
  el <- el[!grepl("^legend:", el$key), , drop = FALSE]
  line <- el$key[el$mark == "line"]
  pts <- el$key[el$mark == "point"]
  expect_identical(line, paste0(c("p1-1:l1:1", "p1-1:l1:4"), "\u241fs1"))
  expect_identical(pts, paste0("p1-1:l2:", 1:6))
  expect_length(intersect(line, pts), 0L)
  # a tooltip-only second layer too
  el <- .fk_keyed(
    vplot(df) |>
      mark_line(x = t, y = v) |>
      mark_point(x = t, y = v, tooltip = v)
  )
  expect_identical(el$key[el$mark == "point"], paste0("p1-1:l2:", 1:6))
})

test_that("an explicit data_id shared by two layers still links them", {
  df <- data.frame(
    t = rep(1:3, 2),
    v = c(1, 3, 2, 2, 1, 3),
    g = rep(c("a", "b"), each = 3)
  )
  el <- .fk_keyed(
    vplot(df) |>
      mark_line(x = t, y = v, color = g, data_id = g) |>
      mark_point(x = t, y = v, data_id = g) |>
      select_point("s")
  )
  el <- el[!grepl("^legend:", el$key), , drop = FALSE]
  expect_identical(el$key[el$mark == "line"], c("a", "b"))
  expect_identical(el$key[el$mark == "point"], df$g)
})

test_that("tooltip-only default keys are unique across facet panels", {
  # `meta$default_id` keys used to be row positions per panel, repeating
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, tooltip = cyl) |>
    facet_wrap(~am)
  el <- .fk_keyed(p)
  el <- el[!grepl("^legend:", el$key), , drop = FALSE]
  expect_equal(nrow(el), nrow(mtcars))
  expect_false(anyDuplicated(el$key) > 0L)
  expect_true(all(grepl("^p1-[12]:l1:\\d+$", el$key)))
  expect_setequal(.fk_join(el), as.character(seq_len(nrow(mtcars))))
  # also after a summarising stat
  p <- vplot(mtcars) |>
    mark_bar(x = factor(gear), stat = "count", tooltip = "n") |>
    facet_wrap(~am)
  el <- .fk_keyed(p)
  expect_gt(nrow(el), 0L)
  expect_false(anyDuplicated(el$key) > 0L)
  expect_true(all(grepl("^p1-[12]:l1:\\d+$", el$key)))
})

test_that("aligned composition cells prefix the default key, row as join", {
  sp <- cars_pts() |> select_point("s")
  el <- .fk_keyed(hconcat(sp, sp))
  expect_equal(nrow(el), 2L * nrow(mtcars))
  expect_false(anyDuplicated(el$key) > 0L)
  expect_identical(
    el$key,
    paste0("cell-", rep(1:2, each = 32), ":p1-1:l1:", 1:32)
  )
  expect_identical(.fk_join(el), as.character(rep(1:32, 2)))
})

test_that("aligned and cell-by-cell cells share one key prefix", {
  sp <- cars_pts() |> select_point("s")
  # the same plot, aligned and (beside a faceted cell) laid out cell by cell
  al <- .fk_keyed(hconcat(sp, sp))
  cb <- .fk_keyed(hconcat(sp, sp |> facet_wrap(~am)))
  pre <- function(el) unique(sub(":.*", "", el$key))
  expect_identical(pre(al), c("cell-1", "cell-2"))
  expect_identical(pre(cb), c("cell-1", "cell-2"))
  expect_identical(
    al$key[startsWith(al$key, "cell-1:")],
    cb$key[startsWith(cb$key, "cell-1:")]
  )
})

test_that("two aligned compositions nested in one keep their keys apart", {
  sp <- cars_pts() |> select_point("s")
  # the outer layout is cell by cell (a title band); each inner one is aligned
  comp <- vconcat(hconcat(sp, sp), hconcat(sp, sp)) |>
    compose_annotation(title = "nested")
  el <- .fk_keyed(comp)
  expect_equal(nrow(el), 4L * nrow(mtcars))
  # before, both inner compositions numbered their cells subplot-1, subplot-2
  expect_false(anyDuplicated(el$key) > 0L)
  expect_identical(
    unique(sub(":.*", "", el$key)),
    paste0("cell-", 1:4)
  )
})

test_that("annotate() layers stay unkeyed under a plot-level selection", {
  el <- .fk_keyed(
    cars_pts() |>
      annotate("text", x = 3, y = 30, label = "note") |>
      select_point("s")
  )
  expect_identical(unique(el$mark), "point")
  expect_identical(el$key, paste0("p1-1:l1:", seq_len(nrow(mtcars))))
})

# A faceted graph keys each panel's copy of a node / edge uniquely, its
# edge endpoints with the same prefix, and keeps the vertex name as `join`.
test_that("faceted graph keys are unique per panel and still link", {
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(6)
  igraph::V(g)$name <- paste0("v", 1:6)
  igraph::V(g)$grp <- rep(c("a", "b"), each = 3)
  p <- vgraph(g) |>
    mark_edges() |>
    mark_nodes(size = 3) |>
    select_neighbours() |>
    facet_wrap(~grp)
  el <- scene_model_of(p)$elements
  keyed <- el[!is.na(el$key), ]
  expect_false(anyDuplicated(keyed$key) > 0)
  pts <- keyed[keyed$mark == "point", ]
  expect_true(all(grepl("^p1-[12]:v[1-6]$", pts$key)))
  seg <- keyed[keyed$mark == "segment", ]
  src <- vapply(seg$meta, function(m) m$source %||% NA_character_, "")
  # each edge's endpoints carry its own panel's prefix
  expect_identical(sub(":.*", "", src), sub(":.*", "", seg$key))
  joins <- vapply(pts$meta, function(m) m$join %||% NA_character_, "")
  expect_identical(joins, sub("^p1-[12]:", "", pts$key))
  # an unfaceted graph keeps the bare vertex names
  q <- vgraph(g) |> mark_edges() |> mark_nodes() |> select_neighbours()
  el <- scene_model_of(q)$elements
  expect_setequal(el$key[!is.na(el$key) & el$mark == "point"], paste0("v", 1:6))
})

test_that("a composition prefixes graph edge endpoints like its node keys", {
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(4)
  igraph::V(g)$name <- paste0("v", 1:4)
  p <- vgraph(g) |> mark_edges() |> mark_nodes() |> select_neighbours()
  el <- scene_model_of(hconcat(p, p))$elements
  pts <- el[!is.na(el$key) & el$mark == "point", ]
  seg <- el[!is.na(el$key) & el$mark == "segment", ]
  src <- vapply(seg$meta, function(m) m$source %||% NA_character_, "")
  tgt <- vapply(seg$meta, function(m) m$target %||% NA_character_, "")
  expect_true(all(c(src, tgt) %in% pts$key))
  # a graph locks its aspect, so its cells take the cell-by-cell layout,
  # whose keys carry the cell id
  expect_true(all(startsWith(src, "cell-")))
})

# A faceted graph draws, in each panel, only the edges whose two
# endpoints are both among that panel's nodes, as ggraph's facet_nodes() does.
test_that("a vertex facet keeps only the panel's own edges", {
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(6)
  igraph::V(g)$name <- paste0("v", 1:6)
  igraph::V(g)$grp <- rep(c("a", "b"), each = 3)
  p <- vgraph(g) |>
    mark_edges() |>
    mark_nodes(size = 3) |>
    select_neighbours() |>
    facet_wrap(~grp)
  el <- scene_model_of(p)$elements
  seg <- el[!is.na(el$key) & el$mark == "segment", ]
  pts <- el[!is.na(el$key) & el$mark == "point", ]
  # v3-v4 and v6-v1 cross the two groups, so neither panel draws them
  expect_setequal(
    seg$key,
    c(
      "p1-1:v1\u241ev2\u241e1",
      "p1-1:v2\u241ev3\u241e2",
      "p1-2:v4\u241ev5\u241e4",
      "p1-2:v5\u241ev6\u241e5"
    )
  )
  src <- vapply(seg$meta, function(m) m$source %||% NA_character_, "")
  tgt <- vapply(seg$meta, function(m) m$target %||% NA_character_, "")
  expect_true(all(c(src, tgt) %in% pts$key))
  expect_false(anyDuplicated(c(seg$key, pts$key)) > 0)
  # the static render draws the same edges: 2 per panel
  st <- scene_model_of(
    vgraph(g) |> mark_edges() |> mark_nodes() |> facet_wrap(~grp)
  )$elements
  expect_identical(sum(st$mark == "segment"), 4L)
})

test_that("an unfaceted graph still draws every edge", {
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(6)
  igraph::V(g)$grp <- rep(c("a", "b"), 3)
  el <- scene_model_of(vgraph(g) |> mark_edges() |> mark_nodes())$elements
  expect_identical(sum(el$mark == "segment"), 6L)
})

test_that("a faceted graph caps each kept edge at its own endpoints", {
  skip_if_not_installed("igraph")
  caps <- function(p) {
    out <- list()
    walk <- function(x) {
      if (is.list(x)) {
        if (!is.null(x$start_cap)) {
          out[[length(out) + 1L]] <<- rbind(
            x$start_cap$value$v,
            x$end_cap$value$v
          )
        }
        lapply(x, walk)
      }
      invisible()
    }
    walk(vellum::vl_as_scene_spec(as_vellum_scene(p)))
    do.call(cbind, out)
  }
  g <- igraph::make_ring(6)
  igraph::V(g)$name <- paste0("v", 1:6)
  igraph::V(g)$grp <- rep(c("a", "b"), each = 3)
  igraph::V(g)$deg <- c(1, 4, 2, 3, 5, 2)
  p <- vgraph(g) |> mark_edges() |> mark_nodes(size = deg)
  whole <- caps(p)
  # the panels keep ring edges 1, 2 (group a) and 4, 5 (group b); the shared
  # size scale gives each the caps it has in the unfaceted plot
  expect_identical(caps(p |> facet_wrap(~grp)), whole[, c(1, 2, 4, 5)])
})

# A faceted flow map keeps the panel's own edges too, with their own
# weights; a panel without the root draws no flow.
faceted_flow_graph <- function() {
  g <- igraph::make_star(9, mode = "undirected")
  # edges 9-12: v2-v3, v4-v5, v6-v7, v8-v9; edge 13 (v1-v6) crosses the groups
  g <- igraph::add_edges(g, c(2, 3, 4, 5, 6, 7, 8, 9, 1, 6))
  igraph::V(g)$name <- paste0("v", 1:9)
  igraph::V(g)$grp <- rep(c("a", "b"), c(5, 4))
  igraph::E(g)$w <- 10 * seq_len(igraph::ecount(g))
  g
}

# The flow layer's lines_grob count per panel.
panel_lines <- function(p) {
  s <- vellum::vl_as_scene_spec(as_vellum_scene(p))
  val <- function(x) if (is.list(x)) x$v else x
  out <- character()
  walk <- function(node, panel) {
    nm <- val(node$name)
    if (is.character(nm) && length(nm) == 1L && grepl("^panel-", nm)) {
      panel <- nm
    }
    if (identical(node$class, "grob_lines")) {
      out[length(out) + 1L] <<- panel
    }
    for (ch in node) {
      if (is.list(ch)) walk(ch, panel)
    }
  }
  walk(s$root, NA_character_)
  table(out)
}

test_that("a vertex facet keeps a flow map's own edges and weights", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("edgebundle")
  g <- faceted_flow_graph()
  p <- vgraph(g, layout = "stress") |>
    mark_flow_map(root = "v1", weight = w) |>
    facet_wrap(~grp)
  b <- build_panels(p)
  L <- lapply(b$panels, function(pn) pn$resolved[[1]])
  # group a: the star edges to v2..v5, v2-v3 and v4-v5; group b: v6-v7, v8-v9
  expect_identical(L[[1]]$source$rows, c(1:4, 9L, 10L))
  expect_identical(L[[2]]$source$rows, 11:12)
  expect_identical(
    vellumplot:::.flow_map_weights(L[[1]]),
    10 * c(1:4, 9, 10)
  )
  expect_identical(vellumplot:::.flow_map_weights(L[[2]]), 10 * (11:12))
  # only the root's panel draws a flow
  n <- panel_lines(p)
  expect_identical(names(n), "panel-1-1")
  expect_gt(n[["panel-1-1"]], 0L)
})

test_that("a constant flow weight recycles to a panel's edges", {
  skip_if_not_installed("igraph")
  g <- faceted_flow_graph()
  g <- igraph::delete_edge_attr(g, "w")
  p <- vgraph(g, layout = "stress") |>
    mark_flow_map(root = "v1") |>
    facet_wrap(~grp)
  L <- build_panels(p)$panels[[1]]$resolved[[1]]
  expect_identical(vellumplot:::.flow_map_weights(L), rep(1, 6))
})

test_that("a faceted flow map leaves the widget keys unique and linked", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("edgebundle")
  g <- faceted_flow_graph()
  p <- vgraph(g, layout = "stress") |>
    mark_edges() |>
    mark_flow_map(root = "v1", weight = w) |>
    mark_nodes(size = 3) |>
    select_neighbours() |>
    facet_wrap(~grp)
  el <- scene_model_of(p)$elements
  el <- el[!is.na(el$key), ]
  expect_false(anyDuplicated(el$key) > 0)
  seg <- el[el$mark == "segment", ]
  pts <- el[el$mark == "point", ]
  expect_identical(nrow(seg), 8L)
  src <- vapply(seg$meta, function(m) m$source %||% NA_character_, "")
  tgt <- vapply(seg$meta, function(m) m$target %||% NA_character_, "")
  expect_true(all(c(src, tgt) %in% pts$key))
})

# `.facet_key_vals()`, `.facet_assign()` and `.style_groups()` work per
# distinct value instead of per row. The per-row versions they replaced are
# kept here as references; the results must be identical.

ref_facet_key_vals <- function(vals, na_level = TRUE) {
  if (length(vals) == 1 && is.factor(vals[[1]])) {
    f <- droplevels(vals[[1]])
    if (!anyNA(f) || !na_level) {
      return(f)
    }
    chr <- as.character(f)
    chr[is.na(chr)] <- "NA"
    return(factor(chr, levels = unique(c(levels(f), "NA"))))
  }
  parts <- lapply(vals, .facet_chr)
  combined <- do.call(paste, c(parts, sep = ", "))
  if (!na_level) {
    combined[Reduce(`|`, lapply(vals, is.na))] <- NA_character_
  }
  ord <- do.call(
    order,
    lapply(vals, function(v) if (is.factor(v)) as.integer(v) else v)
  )
  lv <- unique(combined[ord])
  factor(combined, levels = lv[!is.na(lv)])
}

ref_style_groups <- function(n, fields) {
  fields <- fields[!vapply(fields, is.null, logical(1))]
  if (
    !length(fields) ||
      all(vapply(fields, function(v) length(unique(v)) <= 1L, logical(1)))
  ) {
    return(list(seq_len(n)))
  }
  codes <- lapply(fields, function(v) {
    v <- rep_len(v, n)
    match(v, unique(v))
  })
  unname(split(seq_len(n), do.call(paste, c(codes, sep = "\036"))))
}

facet_values <- function(n) {
  list(
    chr = sample(c("b", "a", "NA", NA, "é", "B"), n, TRUE),
    dbl = sample(c(10, 2, 1, NA, NaN, -0, 0, 0.1 + 0.2, 0.3), n, TRUE),
    fct = factor(sample(c("z", "y", NA), n, TRUE), levels = c("z", "y", "x")),
    lgl = sample(c(TRUE, FALSE, NA), n, TRUE),
    date = as.Date("2020-01-01") + sample(c(0, 5, NA), n, TRUE),
    int = sample(c(3L, 1L, 20L), n, TRUE)
  )
}

test_that(".facet_key_vals() matches the per-row reference", {
  set.seed(11)
  for (n in c(0, 1, 7, 300)) {
    v <- facet_values(n)
    combos <- c(
      lapply(names(v), function(a) v[a]),
      list(v[c("chr", "dbl")], v[c("fct", "int")], v[c("dbl", "date", "lgl")])
    )
    for (vals in combos) {
      for (nl in c(TRUE, FALSE)) {
        expect_identical(
          .facet_key_vals(unname(vals), nl),
          ref_facet_key_vals(unname(vals), nl)
        )
      }
    }
  }
})

test_that(".style_groups() matches the per-row reference", {
  set.seed(12)
  for (n in c(1, 9, 500)) {
    v <- facet_values(n)
    cases <- list(
      list(col = v$chr),
      list(col = v$chr, alpha = v$dbl),
      list(col = v$fct, alpha = 0.5, lwd = v$int),
      list(col = "red", alpha = NULL),
      list(fill = v$lgl, col = v$date, lty = v$chr),
      # 12 codes: "10" sorts before "2" in the code strings
      list(col = sample(sprintf("c%02d", 1:12), n, TRUE), alpha = v$int)
    )
    for (fields in cases) {
      expect_identical(.style_groups(n, fields), ref_style_groups(n, fields))
    }
  }
})

test_that(".facet_assign() rows per panel match a per-panel which()", {
  set.seed(13)
  d <- data.frame(
    x = rnorm(400),
    y = rnorm(400),
    a = sample(c("p", "q", NA), 400, TRUE),
    b = sample(c(2, 10, 1), 400, TRUE)
  )
  check <- function(p) {
    fa <- .facet_assign(p)
    keys <- .facet_keys(p@facet, p@data)
    for (pn in fa$panels) {
      want <- if (fa$type == "wrap") {
        which(as.character(keys$wrap) == pn$lvl$wrap)
      } else {
        which(
          as.character(keys$r) == pn$lvl$r & as.character(keys$c) == pn$lvl$c
        )
      }
      expect_identical(pn$idx, want)
    }
    # every row lands in exactly one panel
    expect_setequal(
      unlist(lapply(fa$panels, `[[`, "idx")),
      seq_len(nrow(p@data))
    )
  }
  check(vplot(d) |> mark_point(x = x, y = y) |> facet_wrap(~a))
  check(vplot(d) |> mark_point(x = x, y = y) |> facet_wrap(~ a + b))
  check(vplot(d) |> mark_point(x = x, y = y) |> facet_grid(a ~ b))
  check(vplot(d) |> mark_point(x = x, y = y) |> facet_grid(. ~ b))
  check(vplot(d) |> mark_point(x = x, y = y) |> facet_grid(a ~ .))
  # A level only a layer's own data has gets an empty panel.
  extra <- data.frame(x = 0, y = 0, a = "zz", b = 2)
  fa <- .facet_assign(
    vplot(d) |>
      mark_point(x = x, y = y) |>
      mark_point(data = extra, x = x, y = y) |>
      facet_wrap(~a)
  )
  lv <- vapply(fa$panels, function(pn) pn$lvl$wrap, "")
  expect_true("zz" %in% lv)
  expect_identical(fa$panels[[match("zz", lv)]]$idx, integer(0))
})

# --- .layer_panel_idx falls back only when the facet var is absent ----------

test_that("a layer whose data lacks the facet variable draws on every panel", {
  p <- cars_pts() |>
    facet_wrap(~cyl) |>
    mark_rule(yintercept = 20, data = data.frame(yintercept = 20))
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that(".layer_panel_idx still subsets when the facet variable is present", {
  facet <- facet_wrap(cars_pts(), ~cyl)@facet
  panel <- list(lvl = list(wrap = "4"))
  idx <- vellumplot:::.layer_panel_idx(facet, mtcars, panel)
  expect_equal(idx, which(mtcars$cyl == 4))
})

test_that("facet_wrap() lays out panels in the grid ggplot2 draws", {
  dims <- function(n, ...) {
    d <- data.frame(x = 1, y = 1, f = factor(seq_len(n)))
    fa <- vellumplot:::.facet_assign(
      vplot(d) |> mark_point(x = x, y = y) |> facet_wrap(~f, ...)
    )
    c(fa$R, fa$C)
  }
  # three panels lie in one row, not a 2 x 2 grid with one empty cell
  expect_identical(dims(3), c(1L, 3L))
  # ggplot2 4.0.3, ggplot2:::wrap_dims(n) for n = 1, ..., 20
  expected <- list(
    c(1, 1),
    c(1, 2),
    c(1, 3),
    c(2, 2),
    c(2, 3),
    c(2, 3),
    c(3, 3),
    c(3, 3),
    c(3, 3),
    c(3, 4),
    c(3, 4),
    c(3, 4),
    c(4, 4),
    c(4, 4),
    c(4, 4),
    c(4, 4),
    c(4, 5),
    c(4, 5),
    c(4, 5),
    c(4, 5)
  )
  for (n in seq_along(expected)) {
    expect_equal(dims(n), expected[[n]], info = paste(n, "panels"))
  }
  # a given ncol or nrow still decides
  expect_identical(dims(3, ncol = 2), c(2L, 2L))
  expect_identical(dims(3, nrow = 3), c(3L, 1L))
  # the columns and rows no panel reaches are dropped: ggplot2 4.0.3 draws
  # these panel grids (rows, columns)
  expect_identical(dims(2, ncol = 3), c(1L, 2L))
  expect_identical(dims(2, ncol = 5), c(1L, 2L))
  expect_identical(dims(2, nrow = 3), c(2L, 1L))
  expect_identical(dims(2, ncol = 3, nrow = 3), c(1L, 2L))
  expect_identical(dims(5, ncol = 4), c(2L, 4L))
  # both given must hold every panel, as ggplot2's wrap_dims() checks
  expect_identical(dims(6, ncol = 3, nrow = 3), c(2L, 3L))
  expect_identical(dims(4, ncol = 2, nrow = 2), c(2L, 2L))
  expect_error(dims(6, ncol = 2, nrow = 2), "Need 6 panels.*only provide 4")
})

test_that("a structurally-empty facet_grid cell renders instead of aborting", {
  df <- data.frame(
    v = rnorm(60),
    r = rep(c("A", "B"), 30),
    c = rep(c("x", "y", "z"), each = 20)
  )
  df <- df[!(df$r == "B" & df$c == "x"), ] # leave the (B, x) cell empty
  p <- vplot(df) |> mark_histogram(x = v) |> facet_grid(r ~ c)
  expect_no_error(compile_plot(p))
})

test_that("an NA facet value gets its own trailing panel", {
  df <- data.frame(x = 1:6, y = 1:6, f = c("a", "b", "a", "b", NA, "a"))
  fa <- vellumplot:::.facet_assign(
    vplot(df) |> mark_point(x = x, y = y) |> facet_wrap(~f)
  )
  levs <- unlist(lapply(fa$panels, function(p) p$lvl), use.names = FALSE)
  expect_identical(levs, c("a", "b", "NA"))
  expect_identical(fa$panels[[3]]$idx, 5L)
})

# Each panel's horizontal and vertical scale range (lo, hi), in panel order.
.panel_ranges <- function(p) {
  pn <- scene_model_of(p)$panels
  pn <- pn[grepl("^panel-", pn$name), ]
  pn <- pn[order(pn$name), ]
  unname(as.matrix(pn[, c("xscale_lo", "xscale_hi", "yscale_lo", "yscale_hi")]))
}

test_that("free facet scales under coord_flip() free the axis as drawn, as ggplot2", {
  skip_if_not_installed("ggplot2")
  gg_ranges <- function(facet) {
    b <- ggplot2::ggplot_build(
      ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
        ggplot2::geom_point() +
        facet +
        ggplot2::coord_flip()
    )
    do.call(
      rbind,
      lapply(b$layout$panel_params, function(pp) c(pp$x.range, pp$y.range))
    )
  }
  base <- cars_pts()
  for (sc in c("free_x", "free_y", "free")) {
    wrap <- .panel_ranges(base |> facet_wrap(~cyl, scales = sc) |> coord_flip())
    expect_equal(
      wrap,
      gg_ranges(ggplot2::facet_wrap(~cyl, scales = sc)),
      tolerance = 1e-6,
      info = paste("wrap", sc)
    )
    grid <- .panel_ranges(
      base |> facet_grid(am ~ cyl, scales = sc) |> coord_flip()
    )
    expect_equal(
      grid,
      gg_ranges(ggplot2::facet_grid(am ~ cyl, scales = sc)),
      tolerance = 1e-6,
      info = paste("grid", sc)
    )
  }
  # free_x frees the horizontal axis, which shows mpg: the vertical wt axis
  # stays shared
  fx <- .panel_ranges(
    base |> facet_wrap(~cyl, scales = "free_x") |> coord_flip()
  )
  expect_equal(fx[, 3], rep(fx[1, 3], 3))
  expect_gt(length(unique(round(fx[, 1], 6))), 1L)
})

test_that("bins stay shared when free_x frees the count axis under coord_flip()", {
  b <- .build_panels(
    vplot(mtcars) |>
      mark_histogram(x = mpg, bins = 5) |>
      facet_grid(. ~ cyl, scales = "free_x") |>
      coord_flip()
  )
  breaks <- lapply(b$panels, function(p) {
    v <- p$resolved[[1]]$values
    sort(unique(c(v$xmin, v$xmax)))
  })
  expect_equal(breaks[[2]], breaks[[1]])
  expect_equal(breaks[[3]], breaks[[1]])
  skip_if_not_installed("ggplot2")
  gd <- ggplot2::layer_data(
    ggplot2::ggplot(mtcars, ggplot2::aes(mpg)) +
      ggplot2::geom_histogram(bins = 5) +
      ggplot2::facet_grid(. ~ cyl, scales = "free_x") +
      ggplot2::coord_flip()
  )
  expect_equal(breaks[[1]], sort(unique(c(gd$xmin, gd$xmax))), tolerance = 1e-6)
})

test_that("bins follow each panel when free_y frees the binned axis under coord_flip()", {
  b <- .build_panels(
    vplot(mtcars) |>
      mark_histogram(x = mpg, bins = 5) |>
      facet_wrap(~cyl, scales = "free_y") |>
      coord_flip()
  )
  breaks <- lapply(b$panels, function(p) {
    v <- p$resolved[[1]]$values
    sort(unique(c(v$xmin, v$xmax)))
  })
  # each panel bins over its own mpg range
  expect_false(isTRUE(all.equal(breaks[[1]], breaks[[2]])))
  skip_if_not_installed("ggplot2")
  gd <- ggplot2::layer_data(
    ggplot2::ggplot(mtcars, ggplot2::aes(mpg)) +
      ggplot2::geom_histogram(bins = 5) +
      ggplot2::facet_wrap(~cyl, scales = "free_y") +
      ggplot2::coord_flip()
  )
  for (k in 1:3) {
    g <- gd[gd$PANEL == k, ]
    expect_equal(
      breaks[[k]],
      sort(unique(c(g$xmin, g$xmax))),
      tolerance = 1e-6,
      info = k
    )
  }
})

# The y values of the first layer in each panel of `p`.
panel_ys <- function(p) {
  lapply(.build_panels(p)$panels, function(pn) pn$resolved[[1]]$values$y)
}

test_that("an aggregating mapping is evaluated on the whole data, not per panel", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg - mean(mpg))
  wrap <- vapply(panel_ys(base |> facet_wrap(~cyl)), mean, numeric(1))
  grid <- vapply(
    panel_ys(base |> facet_grid(am ~ cyl, scales = "free")),
    mean,
    numeric(1)
  )
  skip_if_not_installed("ggplot2")
  gp <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg - mean(mpg))) +
    ggplot2::geom_point()
  gw <- ggplot2::layer_data(gp + ggplot2::facet_wrap(~cyl))
  gg <- ggplot2::layer_data(
    gp + ggplot2::facet_grid(am ~ cyl, scales = "free")
  )
  expect_equal(wrap, as.numeric(tapply(gw$y, gw$PANEL, mean)))
  expect_equal(grid, as.numeric(tapply(gg$y, gg$PANEL, mean)))
})

test_that("a binning mapping gives one set of bins across the panels", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = cut(hp, 3)) |>
    facet_wrap(~cyl)
  lv <- .build_panels(p)$scales$color$levels
  expect_identical(
    as.character(lv),
    c("(51.7,146]", "(146,241]", "(241,335]")
  )
})

test_that("a mapping is evaluated once per build, whatever the panel count", {
  calls <- 0L
  centre <- function(v) {
    calls <<- calls + 1L
    v - mean(v)
  }
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = centre(mpg)) |>
    facet_wrap(~cyl)
  .build_panels(p)
  expect_identical(calls, 1L)
})

test_that("a per-panel stat runs on the values mapped over the whole data", {
  p <- vplot(mtcars) |>
    mark_histogram(x = mpg - mean(mpg), bins = 5) |>
    facet_wrap(~am)
  b <- .build_panels(p)
  skip_if_not_installed("ggplot2")
  gd <- ggplot2::layer_data(
    ggplot2::ggplot(mtcars, ggplot2::aes(mpg - mean(mpg))) +
      ggplot2::geom_histogram(bins = 5) +
      ggplot2::facet_wrap(~am)
  )
  for (k in 1:2) {
    v <- b$panels[[k]]$resolved[[1]]$values
    g <- gd[gd$PANEL == k, ]
    expect_equal(v$xmin, g$xmin, tolerance = 1e-6, info = k)
    expect_equal(v$y, g$count, info = k)
  }
})

test_that("a layer's own data is mapped on its whole data too", {
  own <- transform(mtcars, g = cyl)
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg - mean(mpg), data = own) |>
    facet_wrap(~cyl)
  ys <- vapply(panel_ys(p), mean, numeric(1))
  expect_equal(
    ys,
    as.numeric(tapply(mtcars$mpg - mean(mtcars$mpg), mtcars$cyl, mean))
  )
})

test_that("a one-column matrix mapping such as scale() is evaluated on the whole data", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = scale(mpg)) |> facet_wrap(~cyl)
  ys <- vapply(panel_ys(p), mean, numeric(1))
  skip_if_not_installed("ggplot2")
  gd <- ggplot2::layer_data(
    ggplot2::ggplot(mtcars, ggplot2::aes(wt, scale(mpg))) +
      ggplot2::geom_point() +
      ggplot2::facet_wrap(~cyl)
  )
  expect_equal(ys, as.numeric(tapply(gd$y, gd$PANEL, mean)))
  expect_equal(ys, c(1.091, -0.058, -0.828), tolerance = 1e-3)
})

test_that("an injected per-row vector is split with the rows across panels", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = !!mtcars$mpg) |>
    facet_wrap(~cyl)
  ys <- panel_ys(p)
  expect_identical(lengths(ys), as.integer(table(mtcars$cyl)))
  expect_equal(ys[[1]], mtcars$mpg[mtcars$cyl == 4])
})

test_that("a stat that drops its layer in one panel names that panel", {
  d <- data.frame(
    x = c(1:10, 1, 1),
    y = c(1:10, 2, 3),
    f = c(rep("a", 10), "b", "b")
  )
  p <- vplot(d) |>
    mark_smooth(x = x, y = y, method = "lm", formula = y ~ x) |>
    facet_wrap(~f)
  w <- testthat::capture_warnings(vellum::as_vellum_scene(p))
  expect_length(grep("dropped", w), 1L)
  expect_match(w, "dropped from panel \"b\"", all = FALSE)
  expect_no_match(w, "The layer is dropped\\.$")
  # a layer no panel draws is dropped, as before
  q <- vplot(d[11:12, ]) |>
    mark_smooth(x = x, y = y, method = "lm", formula = y ~ x) |>
    facet_wrap(~f)
  expect_warning(
    vellum::as_vellum_scene(q),
    "The layer is dropped.",
    fixed = TRUE,
    class = "vellumplot_stat_dropped"
  )
})

test_that("a text nudge given per row moves each row by its own amount in every panel", {
  d <- data.frame(
    x = 1:4,
    y = 1:4,
    f = c("a", "b", "a", "b"),
    lab = letters[1:4]
  )
  label_y <- function(p) {
    nd <- utils::getFromNamespace(".resolved_nodes", "vellum")(
      vellum::as_vellum_scene(p)
    )
    tx <- nd[nd$kind == "text" & nd$label %in% d$lab, ]
    # (the strip labels "a" and "b" come after the marks' text)
    tx <- tx[!duplicated(tx$label), ]
    stats::setNames(tx$y0, tx$label)[d$lab]
  }
  base <- vplot(d) |> facet_wrap(~f)
  plain <- label_y(base |> mark_text(x = x, y = y, label = lab))
  nudged <- label_y(
    base |> mark_text(x = x, y = y, label = lab, nudge_y = c(0, 10, 20, 30))
  )
  # 0, 10, 20 and 30 mm up, at 96 px to the inch
  expect_equal(unname(plain - nudged), c(0, 10, 20, 30) / 25.4 * 96)
  # and so after a round trip through JSON, read as untrusted
  p <- base |> mark_text(x = x, y = y, label = lab, nudge_y = c(0, 10, 20, 30))
  expect_equal(label_y(spec_from_json(spec_to_json(p))), nudged)
})

test_that("a facetted plot with no rows draws one empty panel, as unfacetted", {
  empty <- mtcars[0, ]
  base <- vplot(empty) |> mark_point(x = wt, y = mpg)
  want <- panels_of(base)$name
  for (p in list(facet_wrap(base, ~cyl), facet_grid(base, cyl ~ am))) {
    expect_no_error(s <- vellum::as_vellum_scene(p))
    expect_identical(panels_of(p)$name, want)
    m <- vellum::vl_scene_model(s)
    expect_false(any(m$elements$mark == "circle"))
  }
})

test_that("a facet takes its panels from a layer's own rows when the plot data has none", {
  p <- vplot(mtcars[0, ]) |>
    mark_point(x = wt, y = mpg, data = mtcars) |>
    facet_wrap(~cyl)
  expect_length(.facet_assign(p)$panels, 3L)
})

test_that("a facet with no values draws one empty panel though a layer's data has rows", {
  empty <- mtcars[0, ]
  base <- vplot(empty) |>
    mark_point(x = wt, y = mpg) |>
    mark_text(x = 3, y = 20, label = "hi", data = data.frame(z = 1))
  want <- panels_of(base)$name
  for (p in list(facet_wrap(base, ~cyl), facet_grid(base, cyl ~ am))) {
    expect_no_error(vellum::as_vellum_scene(p))
    expect_identical(panels_of(p)$name, want)
  }
})

test_that("a facet on a missing variable errors on empty data as with rows", {
  for (d in list(mtcars, mtcars[0, ])) {
    p <- vplot(d) |> mark_point(x = wt, y = mpg) |> facet_wrap(~nonexistent)
    expect_error(vellum::as_vellum_scene(p), "nonexistent")
  }
})
