# mark_edge_bundle()'s legend key is a line, at the bundle's opacity.

test_that("an edge bundle's colour key is a line at its default alpha", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  set.seed(1)
  g <- igraph::sample_gnp(20, 0.15)
  igraph::E(g)$k <- rep(c("a", "b"), length.out = igraph::ecount(g))
  key <- function(p) {
    s <- vellumplot:::.build_panels(p)$scales$edge_color
    list(glyph = s$key_glyph, alpha = s$key_alpha)
  }
  p <- vgraph(g, layout = "stress") |> mark_edge_bundle(color = k)
  expect_identical(key(p), list(glyph = "line", alpha = list(alpha = 0.3)))
  # a constant alpha wins over the default
  p2 <- vgraph(g, layout = "stress") |> mark_edge_bundle(color = k, alpha = 0.8)
  expect_identical(key(p2)$alpha, list(alpha = 0.8))
  # plain edges keep a full-opacity line key
  p3 <- vgraph(g, layout = "stress") |> mark_edges(color = k)
  expect_identical(key(p3), list(glyph = "line", alpha = NULL))
})

# An interactive mark_flow_map() keys its branches, so flows get hover,
# tooltips and selection. A branch reaching a vertex the root has an edge to
# keys by that edge ("<edge key>\u241eflow", apart from the edge's own
# mark_edges() key), carries the edge's endpoints (node keys) and the edge key
# as `join`. A branch merging several flows keys as "flow\u241e<root>\u241eb<k>"
# with no endpoints or join.

flow_star_graph <- function() {
  g <- igraph::make_star(5, mode = "undirected")
  igraph::V(g)$name <- paste0("v", 1:5)
  igraph::V(g)$grp <- c("a", "a", "a", "b", "b")
  igraph::E(g)$w <- c(10, 20, 30, 40)
  g
}

flow_meta <- function(el, field) {
  vapply(el$meta, function(m) m[[field]] %||% NA_character_, character(1))
}

flow_keyed_elements <- function(p) {
  el <- vellum::vl_scene_model(as_vellum_scene(p))$elements
  el[!is.na(el$key), , drop = FALSE]
}

flow_map_plot <- function(...) {
  vgraph(flow_star_graph(), layout = "stress") |>
    mark_edges() |>
    mark_flow_map(root = "v1", weight = w, ...) |>
    mark_nodes(size = 3) |>
    select_neighbours()
}

test_that("flow branches key by the edge they carry", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("edgebundle")
  el <- flow_keyed_elements(flow_map_plot())
  expect_false(anyDuplicated(el$key) > 0)
  seg <- el[el$mark == "segment", ]
  pts <- el[el$mark == "point", ]
  fl <- el[el$mark == "line", ]
  by_edge <- fl[endsWith(fl$key, "\u241eflow"), ]
  # one branch per destination, keyed apart from its edge's mark_edges() key
  expect_identical(nrow(by_edge), 4L)
  expect_setequal(by_edge$key, paste0(seg$key, "\u241eflow"))
  expect_setequal(flow_meta(by_edge, "join"), seg$key)
  src <- flow_meta(by_edge, "source")
  tgt <- flow_meta(by_edge, "target")
  expect_true(all(src == "v1"))
  expect_setequal(tgt, paste0("v", 2:5))
  expect_true(all(c(src, tgt) %in% pts$key))
  # the default tooltip names the flow
  tt <- flow_meta(by_edge, "tooltip")
  expect_identical(
    sort(tt),
    paste0("v1 \u2192 v", 2:5, ": ", c(10, 20, 30, 40))
  )
})

test_that("a branch merging flows keys apart, with no endpoints or join", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("edgebundle")
  el <- flow_keyed_elements(flow_map_plot())
  fl <- el[el$mark == "line", ]
  merged <- fl[!endsWith(fl$key, "\u241eflow"), ]
  expect_gt(nrow(merged), 0L)
  expect_true(all(grepl("^flow\u241ev1\u241eb[0-9]+$", merged$key)))
  expect_true(all(is.na(flow_meta(merged, "source"))))
  expect_true(all(is.na(flow_meta(merged, "target"))))
  expect_true(all(is.na(flow_meta(merged, "join"))))
  expect_true(all(startsWith(flow_meta(merged, "tooltip"), "v1 \u2192 ")))
})

test_that("a steiner flow map keys each destination path by its edge", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("edgebundle")
  skip_if_not_installed("interp")
  el <- suppressWarnings(flow_keyed_elements(flow_map_plot(type = "steiner")))
  expect_false(anyDuplicated(el$key) > 0)
  fl <- el[el$mark == "line", ]
  seg <- el[el$mark == "segment", ]
  expect_setequal(fl$key, paste0(seg$key, "\u241eflow"))
})

test_that("a declared tooltip reaches the branches that carry an edge", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("edgebundle")
  el <- flow_keyed_elements(flow_map_plot(tooltip = paste("w =", w)))
  fl <- el[el$mark == "line" & endsWith(el$key, "\u241eflow"), ]
  expect_setequal(flow_meta(fl, "tooltip"), paste("w =", c(10, 20, 30, 40)))
})

test_that("faceted flow branches key per panel and link to their edge", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("edgebundle")
  el <- flow_keyed_elements(flow_map_plot() |> facet_wrap(~grp))
  expect_false(anyDuplicated(el$key) > 0)
  fl <- el[el$mark == "line", ]
  pts <- el[el$mark == "point", ]
  # only the root's panel draws a flow: to v2 and v3
  expect_true(all(startsWith(fl$key, "p1-1:")))
  by_edge <- fl[endsWith(fl$key, "\u241eflow"), ]
  expect_identical(nrow(by_edge), 2L)
  src <- flow_meta(by_edge, "source")
  tgt <- flow_meta(by_edge, "target")
  expect_true(all(c(src, tgt) %in% pts$key))
  expect_true(all(startsWith(c(src, tgt), "p1-1:")))
  # the join is the bare edge key, as the faceted edge's own join
  seg <- el[el$mark == "segment", ]
  expect_setequal(flow_meta(by_edge, "join"), flow_meta(seg, "join"))
})

test_that("a composition prefixes every flow key", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("edgebundle")
  p <- flow_map_plot()
  el <- flow_keyed_elements(hconcat(p, p))
  expect_false(anyDuplicated(el$key) > 0)
  fl <- el[el$mark == "line", ]
  pts <- el[el$mark == "point", ]
  # aspect-locked graph cells take the cell-by-cell layout
  expect_true(all(startsWith(fl$key, "cell-")))
  ends <- c(flow_meta(fl, "source"), flow_meta(fl, "target"))
  ends <- ends[!is.na(ends)]
  expect_gt(length(ends), 0L)
  expect_true(all(ends %in% pts$key))
})

test_that("a static flow map stays unkeyed", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("edgebundle")
  p <- vgraph(flow_star_graph(), layout = "stress") |>
    mark_flow_map(root = "v1", weight = w)
  el <- vellum::vl_scene_model(as_vellum_scene(p))$elements
  expect_true(all(is.na(el$key)))
})

test_that("a trunk's tooltip names the destinations it carries", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("edgebundle")
  el <- flow_keyed_elements(flow_map_plot())
  fl <- el[el$mark == "line", ]
  merged <- fl[!endsWith(fl$key, "\u241eflow"), ]
  tt <- flow_meta(merged, "tooltip")
  expect_false(any(grepl("…", tt, fixed = TRUE)))
  # "v1 -> v2, v3: 30": the listed destinations' flows add up to the trunk's;
  # past three, the rest are counted ("v1 -> v2, v3, v4 + 1 more: 100")
  w <- c(v2 = 10, v3 = 20, v4 = 30, v5 = 40)
  m <- regmatches(
    tt,
    regexec("^v1 → (.+?)( \\+ ([0-9]+) more)?: ([0-9.]+)$", tt)
  )
  expect_true(all(lengths(m) == 5L))
  for (x in m) {
    dests <- strsplit(x[2], ", ", fixed = TRUE)[[1]]
    expect_true(all(dests %in% names(w)))
    if (nzchar(x[3])) {
      expect_length(dests, 3L)
      expect_equal(as.numeric(x[5]), sum(w)) # the root's trunk: every flow
      expect_equal(as.integer(x[4]), length(w) - 3L)
    } else {
      expect_gte(length(dests), 2L)
      expect_equal(sum(w[dests]), as.numeric(x[5]))
    }
  }
})

test_that("flow destinations follow the branch links, truncated past three", {
  # branch 1: a trunk from branch point P up to the root; branches 2-3 end at
  # P (vertices 2, 3); branch 4 a vertex (5) straight to the root
  fm <- data.frame(
    x = c(1, 0, 2, 1, 1, 1, 3, 0),
    y = c(1, 0, 2, 1, 0, 1, 3, 0),
    leaf = c(NA, NA, 2L, 2L, 3L, 3L, 5L, 5L)
  )
  br <- list(1:2, 3:4, 5:6, 7:8)
  d <- vellumplot:::.flow_branch_dests(fm, br, root_i = 1L)
  expect_equal(d, list(c(2L, 3L), 2L, 3L, 5L))
  lab <- vellumplot:::.flow_dest_label
  expect_identical(lab(c("v3", "v5", "v8")), "v3, v5, v8")
  expect_identical(lab(paste0("v", 1:5)), "v1, v2, v3 + 2 more")
  expect_identical(lab(character()), "…")
})

test_that("an interactive flow map's static SVG is well-formed XML", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("edgebundle")
  # Graph keys used to carry U+0001, which XML does not allow, so the SVG of
  # an interactive graph (edges and flow branches keyed) did not parse.
  plots <- list(flow_map_plot(), flow_map_plot() |> facet_wrap(~grp))
  for (k in seq_along(plots)) {
    p <- plots[[k]]
    f <- withr::local_tempfile(fileext = ".svg")
    render_plot(p, f)
    svg <- readLines(f, warn = FALSE, encoding = "UTF-8")
    expect_false(any(grepl("\001", svg, fixed = TRUE, useBytes = TRUE)))
    doc <- xml2::read_xml(f)
    ids <- xml2::xml_attr(
      xml2::xml_find_all(doc, "//*[@data-key]"),
      "data-key"
    )
    expect_true(any(endsWith(ids, "\u241eflow")))
    # no U+241F, where the widget cuts a key it shows or reports
    expect_false(any(grepl("\u241f", ids, fixed = TRUE)))
    if (k == 1L) {
      expect_true(any(grepl("flow\u241ev1\u241eb", ids, fixed = TRUE)))
    }
  }
})

# Edges stop at the rim of a node pie, as they do at a node marker, so
# an arrowhead into a pie is not hidden under it.

edge_caps <- function(p) {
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

directed_pie_ring <- function() {
  g <- igraph::make_ring(4, directed = TRUE)
  igraph::V(g)$a <- c(1, 2, 3, 4)
  igraph::V(g)$b <- c(4, 3, 2, 1)
  g
}

test_that(".graph_caps takes the larger of a node marker and a pie", {
  resolved <- list(
    list(mark = "edges", values = list(), params = list(), n = 1L),
    list(mark = "nodes", values = list(), params = list(size = 2), n = 2L),
    list(
      mark = "node_pie",
      values = list(),
      params = list(size = c(5, 1)),
      stat_params = list(),
      n = 2L
    )
  )
  ed <- data.frame(.from_i = 1L, .to_i = 2L)
  caps <- .graph_caps(resolved, ed, node_n = 2L, list())
  expect_equal(caps$node_r, c(5, 2))
  expect_equal(caps$start_cap, 5)
  expect_equal(caps$end_cap, 2)
})

test_that("edges into node pies stop at the pie rim", {
  skip_if_not_installed("igraph")
  p <- vgraph(directed_pie_ring()) |>
    mark_edges(arrow = TRUE) |>
    mark_node_pie(cols = c("a", "b"), size = 5)
  caps <- edge_caps(p)
  expect_false(is.null(caps))
  # the cap is the pie radius plus the 0.4 mm gap edges leave at a node
  expect_true(all(abs(caps - 5.4) < 1e-6))
})

test_that("a pie over a smaller node marker caps at the pie", {
  skip_if_not_installed("igraph")
  p <- vgraph(directed_pie_ring()) |>
    mark_edges() |>
    mark_nodes(size = 2) |>
    mark_node_pie(cols = c("a", "b"), size = 4)
  expect_true(all(abs(edge_caps(p) - 4.4) < 1e-6))
  # a marker larger than the pie still wins
  p2 <- vgraph(directed_pie_ring()) |>
    mark_edges() |>
    mark_nodes(size = 6) |>
    mark_node_pie(cols = c("a", "b"), size = 4)
  expect_true(all(abs(edge_caps(p2) - 6.4) < 1e-6))
})

# The edge rows a mark draws, from the scene's provenance.
edge_rows_drawn <- function(p, mark) {
  pr <- attr(vellum::as_vellum_scene(p), "vellumplot_provenance")
  sort(unique(unlist(lapply(
    Filter(function(e) identical(e$mark, mark), pr),
    function(e) e$rows
  ))))
}

test_that("a self-loop whose width the edge-width scale censors is not drawn", {
  skip_if_not_installed("igraph")
  g <- igraph::make_graph(c(1, 2, 2, 3, 3, 3), directed = FALSE)
  igraph::E(g)$w <- c(1, 2, 9)
  base <- vgraph(g, layout = "circle") |> mark_edges(linewidth = w)
  expect_identical(
    edge_rows_drawn(base |> scale_edge_width(limits = c(0, 5)), "edges"),
    1:2
  )
  expect_identical(
    edge_rows_drawn(
      base |> scale_edge_width(limits = c(0, 5), oob = "squish"),
      "edges"
    ),
    1:3
  )
})

test_that("a bundled edge whose width the edge-width scale censors draws no trunk", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  skip_if_not_installed("edgebundle")
  set.seed(1)
  g <- igraph::sample_gnp(20, 0.2)
  m <- igraph::ecount(g)
  igraph::E(g)$w <- c(9, rep(1, m - 1))
  base <- vgraph(g, layout = "stress") |>
    mark_edge_bundle(type = "force", linewidth = w)
  kept <- edge_rows_drawn(
    base |> scale_edge_width(limits = c(0, 5)),
    "edge_bundle"
  )
  all <- edge_rows_drawn(
    base |> scale_edge_width(limits = c(0, 5), oob = "squish"),
    "edge_bundle"
  )
  expect_true(1L %in% all)
  expect_identical(kept, setdiff(all, 1L))
})
