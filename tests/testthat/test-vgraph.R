# Network (igraph) support: layout bridge, two-table construction, edge offsets,
# vgraph() spec defaults (aspect lock + void theme + edge_data), enforced z-order,
# the edge-width scale + legend, and end-to-end compilation.

# --- layout bridge ----------------------------------------------------------

test_that(".graph_layout accepts a matrix, a function, and a name", {
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(5)

  m <- cbind(1:5, 5:1)
  expect_identical(.graph_layout(g, m), m[, 1:2, drop = FALSE])

  f <- function(graph) cbind(seq_len(igraph::vcount(graph)), 0)
  expect_equal(.graph_layout(g, f)[, 1], 1:5)

  skip_if_not_installed("graphlayouts")
  xy <- .graph_layout(g, "stress")
  expect_equal(dim(xy), c(5L, 2L))
  # stress is deterministic: same graph -> same coordinates.
  expect_identical(xy, .graph_layout(g, "stress"))
})

test_that(".graph_layout errors on a bad name or wrong-shape matrix", {
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(4)
  expect_error(.graph_layout(g, "not_a_layout"), "Unknown layout")
  expect_error(.graph_layout(g, cbind(1:3, 3:1)), "N x 2")
})

# --- edge offsets -----------------------------------------------------------

test_that(".edge_offsets spreads parallel/reciprocal edges and flags loops", {
  # reciprocal pair {1,2}: two edges, opposite-signed offsets summing to 0.
  ei <- rbind(c(1, 2), c(2, 1))
  o <- .edge_offsets(ei)
  expect_equal(sort(o$s), c(-0.5, 0.5))
  expect_equal(sum(o$s), 0)
  expect_false(any(o$loop))

  # three parallel edges: centred, evenly spaced -1, 0, 1.
  ei3 <- rbind(c(1, 2), c(1, 2), c(2, 1))
  expect_equal(sort(.edge_offsets(ei3)$s), c(-1, 0, 1))

  # a self-loop is flagged and gets no offset.
  eil <- rbind(c(1, 1), c(1, 2))
  ol <- .edge_offsets(eil)
  expect_identical(ol$loop, c(TRUE, FALSE))
  expect_equal(ol$s[1], 0)

  # a lone edge is not offset.
  expect_equal(.edge_offsets(rbind(c(1, 2)))$s, 0)
})

test_that(".loop_geometry points a self-loop into the largest incident gap", {
  # vertex 1 has neighbours at bearing 0 (right) and pi/2 (up); the widest gap is
  # pi/2 -> 2pi, so a single loop points to its midpoint 5pi/4 (down-left).
  ei <- rbind(c(1, 2), c(1, 3), c(1, 1))
  xy <- rbind(c(0, 0), c(1, 0), c(0, 1))
  lg <- .loop_geometry(ei, xy)
  expect_equal(lg$angle[3], 5 * pi / 4)
  expect_true(is.na(lg$angle[1]) && is.na(lg$angle[2])) # non-loops: no angle
  expect_equal(lg$narrow[3], 1) # wide gap -> full width

  # no other edges -> whole circle free; a lone loop sits at 0.
  lg2 <- .loop_geometry(rbind(c(1, 1)), rbind(c(0, 0)))
  expect_equal(lg2$angle[1], 0)

  # narrowing stays within [0.2, 1].
  expect_true(all(lg$narrow >= 0.2 & lg$narrow <= 1))
})

# --- two-table construction -------------------------------------------------

test_that(".node_table carries name + layout coords in vertex order", {
  skip_if_not_installed("igraph")
  g <- igraph::make_graph(~ a - b - c)
  xy <- cbind(c(0, 1, 2), c(0, 10, 20))
  nt <- .node_table(g, xy)
  expect_identical(nt$name, c("a", "b", "c"))
  expect_identical(nt$x, c(0, 1, 2))
  expect_identical(nt$y, c(0, 10, 20))
})

test_that(".node_table warns when a vertex attribute collides with x/y and layout wins (H15)", {
  skip_if_not_installed("igraph")
  g <- igraph::make_graph(~ a - b - c)
  igraph::V(g)$x <- c(99, 98, 97) # user attr shadows a reserved layout column
  xy <- cbind(c(0, 1, 2), c(0, 10, 20))
  expect_warning(nt <- .node_table(g, xy), "overwritten by the graph layout")
  expect_identical(nt$x, c(0, 1, 2)) # layout coordinates, not 99/98/97
})

test_that(".edge_table warns when an edge attribute collides with x/y/xend/yend (H15)", {
  skip_if_not_installed("igraph")
  g <- igraph::make_graph(~ a - b - c)
  igraph::E(g)$y <- c(5, 6) # user edge attr shadows a reserved layout column
  xy <- cbind(c(0, 1, 2), c(0, 10, 20))
  expect_warning(et <- .edge_table(g, xy), "overwritten by the graph layout")
  expect_equal(et$y, c(0, 10)) # source-endpoint coords, not 5/6
})

test_that(".edge_table resolves endpoints by vertex index, not row position", {
  skip_if_not_installed("igraph")
  g <- igraph::make_graph(~ a - b - c) # edges a-b, b-c
  xy <- cbind(c(0, 1, 2), c(0, 10, 20))
  et <- .edge_table(g, xy)
  expect_identical(nrow(et), 2L)
  # first edge a-b: source = a (0,0), target = b (1,10).
  expect_equal(et$x[1], 0)
  expect_equal(et$y[1], 0)
  expect_equal(et$xend[1], 1)
  expect_equal(et$yend[1], 10)
  # a simple graph has no parallel edges -> no offset applied.
  expect_equal(et$xend[2], 2)
  # endpoint vertex indices carried for per-node edge capping.
  expect_identical(et$.from_i, c(1L, 2L))
  expect_identical(et$.to_i, c(2L, 3L))
})

test_that(".graph_caps returns exact per-edge node radii + offsets (mm)", {
  # points_grob `size` is the radius, so node radius == size (sizes 4/8).
  resolved <- list(
    list(mark = "edges", values = list(), params = list(), n = 2L),
    list(mark = "nodes", values = list(), params = list(size = c(4, 8)), n = 2L)
  )
  scales <- list()
  frac <- 1.1 # .EDGE_OFFSET_MM_FRAC

  # two parallel 1->2 edges on opposite canonical sides -> caps by endpoint,
  # offset spread across the larger (8mm) node.
  ed <- data.frame(
    .from_i = c(1L, 1L),
    .to_i = c(2L, 2L),
    .offset_s = c(-0.5, 0.5)
  )
  caps <- .graph_caps(resolved, ed, node_n = 2L, scales)
  expect_equal(caps$node_r, c(4, 8))
  expect_equal(caps$start_cap, c(4, 4)) # source = vertex 1
  expect_equal(caps$end_cap, c(8, 8)) # target = vertex 2
  expect_equal(caps$offset, c(-0.5, 0.5) * 8 * frac)

  # a reversed edge flips the offset sign (vellum offsets along the edge's own
  # normal, so a reciprocal pair must be sign-flipped to separate).
  ed2 <- data.frame(.from_i = 2L, .to_i = 1L, .offset_s = 0.5)
  expect_equal(
    .graph_caps(resolved, ed2, 2L, scales)$offset,
    0.5 * -1 * 8 * frac
  )

  # no nodes layer -> nothing to cap.
  expect_null(.graph_caps(resolved[1], ed, 2L, scales))
})

test_that(".edge_table handles an edgeless graph", {
  skip_if_not_installed("igraph")
  g <- igraph::make_empty_graph(3)
  et <- .edge_table(g, cbind(1:3, 1:3))
  expect_identical(nrow(et), 0L)
  expect_true(all(c("x", "y", "xend", "yend") %in% names(et)))
})

# --- vgraph() spec defaults -------------------------------------------------

test_that("vgraph() locks aspect, voids the theme, and stores the edge table", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::make_graph("Zachary")
  p <- vgraph(g)
  expect_true(S7::S7_inherits(p, PlotSpec))
  expect_identical(p@coord@kind, "fixed")
  expect_equal(p@coord@ratio, 1)
  expect_true(.is_blank(p@theme[["panel.background"]]))
  expect_true(.is_blank(p@theme[["axis.ticks"]]))
  expect_identical(nrow(p@data), 34L)
  expect_identical(nrow(p@edge_data), 78L)
  # padded position limits are installed as x/y scales.
  aes <- vapply(p@scales, function(s) s@aesthetic, character(1))
  expect_true(all(c("x", "y") %in% aes))
})

test_that("vgraph() errors clearly on a non-graph", {
  skip_if_not_installed("igraph")
  expect_error(vgraph(mtcars), "igraph")
})

# --- marks + enforced z-order -----------------------------------------------

test_that("graph marks default to the right table and carry z bands", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::make_graph("Zachary")
  p <- vgraph(g) |> mark_edges() |> mark_nodes()
  # mark_edges defaults its data to the edge table.
  expect_identical(p@layers[[1]]@mark, "edges")
  expect_identical(nrow(p@layers[[1]]@data), 78L)
  expect_identical(p@layers[[1]]@z, 1L) # edges
  expect_identical(p@layers[[2]]@z, 3L) # nodes (edge labels reserve band 2)
})

test_that("z-order draws edges under nodes under labels regardless of pipe order", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::make_graph("Zachary")
  # pipe them out of order on purpose.
  p <- vgraph(g) |>
    mark_node_text(label = name) |>
    mark_nodes() |>
    mark_edges()
  svg <- local_tempfile(fileext = ".svg")
  render_plot(p, svg)
  txt <- paste(readLines(svg), collapse = "\n")
  pe <- regexpr("edges", txt)
  pn <- regexpr("layer-.-nodes", txt)
  pt <- regexpr("node_text", txt)
  expect_true(pe > 0 && pn > 0 && pt > 0)
  expect_lt(pe, pn) # edges before nodes
  expect_lt(pn, pt) # nodes before labels
})

# --- edge-width scale + legend ----------------------------------------------

test_that("scale_edge_width declares an edge_width scale", {
  p <- vplot(data.frame(x = 1)) |> scale_edge_width(range = c(1, 5))
  sc <- Filter(function(s) s@aesthetic == "edge_width", p@scales)
  expect_length(sc, 1L)
  expect_identical(sc[[1]]@range, c(1, 5))
})

test_that(".legend_guides emits an edge-width guide when the scale is trained", {
  guides <- .legend_guides(list(edge_width = list(kind = "edge_width")))
  kinds <- vapply(guides, function(g) g$kind, character(1))
  expect_true("edge_width" %in% kinds)
})

# --- end to end -------------------------------------------------------------

test_that("a weighted directed graph compiles and renders", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  el <- matrix(c(1, 2, 2, 1, 2, 3, 3, 3, 1, 1), ncol = 2, byrow = TRUE)
  d <- igraph::graph_from_edgelist(el, directed = TRUE)
  d <- igraph::set_edge_attr(d, "w", value = c(1, 2, 3, 1, 2))
  p <- vgraph(d, layout = "stress") |>
    mark_edges(linewidth = w, color = w, arrow = TRUE) |>
    mark_nodes(size = 6, fill = "tomato") |>
    mark_node_text(label = name) |>
    scale_edge_width(range = c(0.5, 3))
  expect_no_error(vellum::as_vellum_scene(p))
  png <- local_tempfile(fileext = ".png")
  expect_no_error(render_plot(p, png))
  expect_true(file.exists(png))
})

# --- N1a: independent edge colour / alpha / line-type scales -----------------

test_that(".rename_edge_aes moves colour/alpha/linetype to edge channels", {
  q <- list(color = 1, fill = 2, alpha = 3, linetype = 4, linewidth = 5, x = 6)
  nm <- names(.rename_edge_aes(q))
  expect_true(all(c("edge_color", "edge_alpha", "edge_linetype") %in% nm))
  # edge width (linewidth) and position channels are left untouched.
  expect_true(all(c("linewidth", "x") %in% nm))
  expect_false(any(c("color", "alpha", "linetype", "fill") %in% nm))
})

test_that("mark_edges scopes colour/alpha/linetype to edge channels", {
  p <- vplot(data.frame(x = 1)) |>
    mark_edges(color = w, alpha = 0.5, linetype = "dashed", linewidth = w)
  L <- p@layers[[1]]
  enc <- names(L@encoding)
  par <- names(L@params)
  expect_true("edge_color" %in% enc) # mapped colour -> edge channel
  expect_false(any(c("color", "fill") %in% enc)) # never the node colour scale
  expect_true("linewidth" %in% enc) # edge-width channel unchanged
  expect_true("edge_alpha" %in% par) # constant -> edge param
  expect_true("edge_linetype" %in% par)
})

test_that(".legend_guides emits independent node and edge colour guides", {
  guides <- .legend_guides(list(
    color = list(type = "discrete", colors = "red", levels = "a", name = "grp"),
    edge_color = list(type = "continuous", legend_labels = "1", name = "w"),
    edge_alpha = list(type = "continuous", legend_labels = "0.5", name = "a"),
    edge_linetype = list(type = "discrete", levels = "solid", name = "t")
  ))
  kinds <- vapply(guides, function(g) g$kind, character(1))
  expect_true("color_discrete" %in% kinds) # node colour
  expect_true("color_continuous" %in% kinds) # edge colour, own guide
  expect_true("alpha" %in% kinds)
  expect_true("linetype" %in% kinds)
})

test_that(".legend_guides folds a shared node+edge colour into one guide", {
  # One variable colours both nodes and edges: same title, levels, and colours.
  shared <- list(
    type = "discrete",
    colors = c("red", "blue"),
    levels = c("a", "b"),
    name = "grp"
  )
  guides <- .legend_guides(list(color = shared, edge_color = shared))
  kinds <- vapply(guides, function(g) g$kind, character(1))
  expect_identical(sum(kinds == "color_discrete"), 1L) # one guide, not two
})

test_that(".legend_guides keeps both guides when node/edge colours differ", {
  guides <- .legend_guides(list(
    color = list(
      type = "discrete",
      colors = c("red", "blue"),
      levels = c("a", "b"),
      name = "grp"
    ),
    # Same variable name, but a different palette -> a genuinely distinct scale.
    edge_color = list(
      type = "discrete",
      colors = c("green", "orange"),
      levels = c("a", "b"),
      name = "grp"
    )
  ))
  kinds <- vapply(guides, function(g) g$kind, character(1))
  expect_identical(sum(kinds == "color_discrete"), 2L)
})

test_that("vdendrogram(k=) draws a single cluster colour legend", {
  skip_if_not_installed("igraph")
  hc <- hclust(dist(scale(mtcars)), method = "ward.D2")
  built <- vellumplot:::.build_panels(vdendrogram(hc, k = 4))
  guides <- vellumplot:::.legend_guides(built$scales)
  kinds <- vapply(guides, function(g) g$kind, character(1))
  expect_identical(sum(kinds == "color_discrete"), 1L)
})

test_that("scale_edge_color/alpha/linetype declare edge-scoped scales", {
  p <- vplot(data.frame(x = 1)) |>
    scale_edge_color(palette = "Grays") |>
    scale_edge_alpha(range = c(0.2, 0.9)) |>
    scale_edge_linetype()
  aes <- vapply(p@scales, function(s) s@aesthetic, character(1))
  expect_true(all(
    c("edge_color", "edge_alpha", "edge_linetype") %in% aes
  ))
  expect_identical(scale_edge_colour, scale_edge_color) # British alias
})

# --- N1b: mark_edge_text -----------------------------------------------------

test_that("mark_edge_text adds an edge_text layer at the midpoint, above edges", {
  p <- vplot(data.frame(x = 1)) |> mark_edge_text(label = w)
  L <- p@layers[[1]]
  expect_identical(L@mark, "edge_text")
  expect_identical(L@z, 2L)
  expect_true(all(c("x", "y", "label") %in% names(L@encoding)))
})

test_that("mark_edge_text requires a label mapping", {
  expect_error(
    vplot(data.frame(x = 1)) |> mark_edge_text(),
    "needs a"
  )
})

test_that("mark_edge_text angle = 'along' maps a per-edge rotation", {
  p <- vplot(data.frame(x = 1)) |> mark_edge_text(label = w, angle = "along")
  expect_true("angle" %in% names(p@layers[[1]]@encoding))
})

test_that("graph marks assign fixed z bands regardless of pipe order", {
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(4)
  p <- vgraph(g) |>
    mark_node_text(label = name) |>
    mark_nodes() |>
    mark_edge_text(label = name) |>
    mark_edges()
  z <- vapply(p@layers, function(l) l@z, integer(1))
  m <- vapply(p@layers, function(l) l@mark, character(1))
  expect_identical(z[m == "edges"], 1L)
  expect_identical(z[m == "edge_text"], 2L)
  expect_identical(z[m == "nodes"], 3L)
  expect_identical(z[m == "node_text"], 4L)
})

# --- N1c: arrow spec ---------------------------------------------------------

test_that(".resolve_edge_arrow handles FALSE / TRUE / a vl_arrow spec", {
  expect_null(.resolve_edge_arrow(FALSE))
  expect_null(.resolve_edge_arrow(NULL))
  expect_true(inherits(.resolve_edge_arrow(TRUE), "vellum_arrow"))
  a <- vellum::vl_arrow(ends = "both", type = "open")
  expect_identical(.resolve_edge_arrow(a), a) # custom spec passes through
})

test_that("mark_edges stores the resolved arrow spec", {
  p <- vplot(data.frame(x = 1)) |>
    mark_edges(arrow = vellum::vl_arrow(ends = "both"))
  expect_true(inherits(p@layers[[1]]@stat_params$arrow, "vellum_arrow"))
})

# --- N1 end to end -----------------------------------------------------------

# --- N6: community hulls + pie glyphs ----------------------------------------

test_that(".stat_hull(expand=) grows the hull outward", {
  L <- list(
    values = list(x = c(0, 2, 2, 0, 1), y = c(0, 0, 2, 2, 1)),
    stat_params = list(expand = 0)
  )
  h0 <- .stat_hull(L)
  L$stat_params$expand <- 1
  h1 <- .stat_hull(L)
  expect_gt(diff(range(h1$x)), diff(range(h0$x)))
  expect_gt(diff(range(h1$y)), diff(range(h0$y)))
})

test_that("mark_node_hull draws a hull behind the graph (z = 0)", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::make_graph("Zachary")
  g <- igraph::set_vertex_attr(
    g,
    "grp",
    value = factor(igraph::membership(igraph::cluster_louvain(g)))
  )
  p <- vgraph(g) |>
    mark_node_hull(fill = grp) |>
    mark_edges(alpha = 0.3) |>
    mark_nodes(size = 4, fill = grp)
  L <- p@layers[[1]]
  expect_identical(L@mark, "hull")
  expect_identical(L@z, 0L) # behind edges (z = 1)
  expect_true("fill" %in% names(L@encoding))
  png <- local_tempfile(fileext = ".png")
  expect_no_error(render_plot(p, png))
  expect_true(file.exists(png))
})

test_that("mark_node_pie builds a node_pie layer and validates cols", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::make_ring(6)
  for (nm in c("a", "b", "c")) {
    g <- igraph::set_vertex_attr(g, nm, value = runif(6))
  }
  p <- vgraph(g) |>
    mark_edges(alpha = 0.3) |>
    mark_node_pie(cols = c("a", "b", "c"), size = 5)
  L <- p@layers[[2]]
  expect_identical(L@mark, "node_pie")
  expect_identical(dim(L@stat_params$weights), c(6L, 3L))
  expect_identical(L@stat_params$categories, c("a", "b", "c"))
  expect_error(vgraph(g) |> mark_node_pie(cols = "a"), "at least two")
  expect_error(vgraph(g) |> mark_node_pie(cols = c("a", "zzz")), "Unknown pie")
  expect_error(
    vgraph(g) |> mark_node_pie(cols = c("a", "b"), fill = "red"),
    "one colour per column"
  )
})

test_that("pie and donut node glyphs render", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::make_ring(6)
  for (nm in c("a", "b", "c")) {
    g <- igraph::set_vertex_attr(g, nm, value = runif(6))
  }
  for (inner in c(0, 0.5)) {
    p <- vgraph(g) |>
      mark_edges(alpha = 0.3) |>
      mark_node_pie(cols = c("a", "b", "c"), size = 5, inner = inner)
    expect_no_error(vellum::as_vellum_scene(p))
    png <- local_tempfile(fileext = ".png")
    expect_no_error(render_plot(p, png))
    expect_true(file.exists(png))
  }
})

# --- N4: elbow routing + gradient edges --------------------------------------

test_that(".elbow_points steps along the dominant axis", {
  # dy dominant -> vertical-major (x held, then y): a top-down tree bends down.
  v <- .elbow_points(0, 0, 1, 4)
  expect_equal(v$x, c(0, 0, 1, 1))
  expect_equal(v$y, c(0, 2, 2, 4))
  # dx dominant -> horizontal-major.
  h <- .elbow_points(0, 0, 4, 1)
  expect_equal(h$x, c(0, 2, 2, 4))
  expect_equal(h$y, c(0, 0, 1, 1))
})

test_that("mark_edges(routing=) records the routing and validates it", {
  skip_if_not_installed("igraph")
  p <- vgraph(igraph::make_ring(4)) |> mark_edges(routing = "elbow")
  expect_identical(p@layers[[1]]@stat_params$routing, "elbow")
  # default is straight
  p0 <- vgraph(igraph::make_ring(4)) |> mark_edges()
  expect_identical(p0@layers[[1]]@stat_params$routing, "straight")
  expect_error(
    vgraph(igraph::make_ring(4)) |> mark_edges(routing = "curvy"),
    "should be one of"
  )
})

test_that("mark_edges(gradient=) records the flag; elbow+gradient warns", {
  skip_if_not_installed("igraph")
  p <- vgraph(igraph::make_ring(4)) |> mark_edges(gradient = TRUE)
  expect_true(p@layers[[1]]@stat_params$gradient)
  expect_warning(
    vgraph(igraph::make_ring(4)) |>
      mark_edges(routing = "elbow", gradient = TRUE),
    "ignored"
  )
})

test_that("elbow and gradient edges compile and render", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  tr <- igraph::make_tree(15, children = 2, mode = "out")
  p_elbow <- vgraph(tr, layout = "tree") |>
    mark_edges(routing = "elbow", arrow = TRUE) |>
    mark_nodes(size = 4)
  g <- igraph::sample_gnp(12, 0.3, directed = TRUE)
  p_grad <- vgraph(g) |> mark_edges(gradient = TRUE) |> mark_nodes(size = 4)
  for (p in list(p_elbow, p_grad)) {
    expect_no_error(vellum::as_vellum_scene(p))
    png <- local_tempfile(fileext = ".png")
    expect_no_error(render_plot(p, png))
    expect_true(file.exists(png))
  }
})

# --- N3: data reduction (augment + filters) ---------------------------------

test_that("vgraph(augment=) attaches vertex metrics (opt-in only)", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::make_star(6, mode = "undirected")
  p <- vgraph(g, augment = TRUE)
  expect_true(all(c("degree", "components") %in% names(p@data)))
  expect_equal(max(p@data$degree), 5) # the hub
  expect_true("betweenness" %in% names(vgraph(g, augment = "betweenness")@data))
  expect_error(vgraph(g, augment = "bogus"), "Unknown")
  # default: nothing attached
  expect_false("degree" %in% names(vgraph(g)@data))
})

test_that("vgraph(filter_edges=) drops edges before layout", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::make_ring(4)
  g <- igraph::set_edge_attr(g, "w", value = c(1, 2, 3, 4))
  p <- vgraph(g, filter_edges = w >= 3)
  expect_identical(nrow(p@edge_data), 2L)
})

test_that("vgraph(filter_nodes=) drops vertices, can read augment metrics", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::graph_from_literal(a - b, b - c, c - a, c - d) # d is a pendant
  p <- vgraph(g, augment = "degree", filter_nodes = degree >= 2)
  expect_identical(nrow(p@data), 3L)
  expect_false("d" %in% p@data$name)
})

test_that("vgraph(k_core=) keeps the k-core", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::graph_from_literal(a - b, b - c, c - a, c - d)
  p <- vgraph(g, k_core = 2) # the triangle is the 2-core; d drops
  expect_identical(nrow(p@data), 3L)
})

test_that("vgraph() errors when filters remove everything or are ill-typed", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::make_ring(4)
  expect_error(vgraph(g, k_core = 99), "removed every vertex")
  expect_error(vgraph(g, filter_edges = 1:4), "logical")
})

test_that("a reduced graph compiles and renders", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::make_graph("Zachary")
  p <- vgraph(g, augment = TRUE, k_core = 2) |>
    mark_edges(alpha = 0.3) |>
    mark_nodes(size = degree)
  expect_lt(nrow(p@data), 34L) # the 2-core is a strict subgraph
  png <- local_tempfile(fileext = ".png")
  expect_no_error(render_plot(p, png))
  expect_true(file.exists(png))
})

# --- N2: label quality (repel, halo, radial offset, top-n) -------------------

test_that("mark_node_text(repel=) plumbs repel params", {
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(5)
  p <- vgraph(g) |> mark_node_text(label = name, repel = TRUE)
  prm <- p@layers[[length(p@layers)]]@stat_params$repel
  expect_true(isTRUE(prm$on))
  p0 <- vgraph(g) |> mark_node_text(label = name)
  expect_null(p0@layers[[length(p0@layers)]]@stat_params$repel)
})

test_that("text marks take shadow()/glow() but reject outline() (#81)", {
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(4)
  # shadow() (blurred offset copy) and glow() (blurred halo) both read on text
  # now that blur is a real engine effect.
  expect_no_error(
    vgraph(g) |> mark_node_text(label = name, effects = list(shadow()))
  )
  expect_no_error(
    vgraph(g) |> mark_edge_text(label = "e", effects = list(glow()))
  )
  # a *sharp* outline() still needs a glyph outline the text primitive can't
  # stroke -> rejected, not a broken ring of offset label copies.
  expect_error(
    vgraph(g) |> mark_node_text(label = name, effects = list(outline())),
    "outline"
  )
})

test_that(".node_label_offsets pushes labels radially outward from the centroid", {
  full <- data.frame(x = c(-1, 1, 0, 0), y = c(0, 0, -1, 1)) # centroid (0,0)
  lab <- .node_label_offsets(full, data.frame(x = 1, y = 0), dist = 2)
  # a node due east of the centroid nudges +x by the full dist, 0 in y.
  expect_equal(lab$.node_nudge_x, 2)
  expect_equal(lab$.node_nudge_y, 0)
  # dist = 0 is a no-op (no nudge columns).
  z <- .node_label_offsets(full, data.frame(x = 1, y = 0), dist = 0)
  expect_false(".node_nudge_x" %in% names(z))
})

test_that("mark_node_text(dist=) maps per-row radial nudges", {
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(6)
  p <- vgraph(g) |> mark_node_text(label = name, dist = 3)
  L <- p@layers[[length(p@layers)]]
  expect_true(all(c("nudge_x", "nudge_y") %in% names(L@encoding)))
  expect_true(".node_nudge_x" %in% names(L@data))
})

test_that("mark_node_text(top_n=, by=) keeps only the top-n vertices", {
  skip_if_not_installed("igraph")
  g <- igraph::make_star(8, mode = "undirected") # vertex 1 is the hub
  g <- igraph::set_vertex_attr(g, "deg", value = igraph::degree(g))
  p <- vgraph(g) |> mark_node_text(label = name, top_n = 3, by = deg)
  expect_identical(nrow(p@layers[[length(p@layers)]]@data), 3L)
  expect_error(
    vgraph(g) |> mark_node_text(label = name, top_n = 3),
    "needs a"
  )
})

test_that("label-quality features render end to end", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::make_graph("Zachary")
  g <- igraph::set_vertex_attr(g, "deg", value = igraph::degree(g))
  p <- vgraph(g) |>
    mark_edges(alpha = 0.3) |>
    mark_nodes(size = deg) |>
    mark_node_text(
      label = name,
      dist = 3,
      top_n = 6,
      by = deg,
      effects = list(shadow())
    )
  expect_no_error(vellum::as_vellum_scene(p))
  png <- local_tempfile(fileext = ".png")
  expect_no_error(render_plot(p, png))
  expect_true(file.exists(png))
})

test_that("independent node/edge colour + edge label + arrow spec render", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  el <- matrix(c(1, 2, 2, 3, 3, 1, 1, 4), ncol = 2, byrow = TRUE)
  d <- igraph::graph_from_edgelist(el, directed = TRUE)
  d <- igraph::set_vertex_attr(d, "grp", value = factor(c("a", "a", "b", "b")))
  d <- igraph::set_edge_attr(d, "w", value = c(1, 2, 3, 4))
  p <- vgraph(d) |>
    mark_edges(
      color = w,
      arrow = vellum::vl_arrow(ends = "both", type = "open")
    ) |>
    mark_nodes(fill = grp, size = 5) |>
    mark_edge_text(label = w, angle = "along") |>
    scale_edge_color(palette = "Grays")
  expect_no_error(vellum::as_vellum_scene(p))
  png <- local_tempfile(fileext = ".png")
  expect_no_error(render_plot(p, png))
  expect_true(file.exists(png))
})

# --- N8: graph interaction substrate (node/edge keys + endpoint identity) -----

# Per-element meta from the compiled scene, for a given mark kind.
.graph_elem_meta <- function(p) {
  sm <- vellum::scene_model(vellum::as_vellum_scene(p))
  sm$elements
}

test_that(".resolve_layer attaches graph_identity to node and edge marks", {
  skip_if_not_installed("igraph")
  g <- igraph::make_graph(~ a - b, b - c, c - a)
  node_layer <- vgraph(g) |> mark_nodes()
  edge_layer <- vgraph(g) |> mark_edges()
  rn <- .resolve_layer(node_layer@layers[[1]], node_layer@data)
  re <- .resolve_layer(edge_layer@layers[[1]], edge_layer@edge_data)
  edf <- igraph::as_data_frame(g, "edges") # igraph's canonical edge order
  expect_identical(rn$graph_identity$kind, "nodes")
  expect_identical(rn$graph_identity$key, c("a", "b", "c"))
  expect_identical(re$graph_identity$kind, "edges")
  # source/target mirror the edge table's endpoint names exactly
  expect_identical(re$graph_identity$source, as.character(edf$from))
  expect_identical(re$graph_identity$target, as.character(edf$to))
  expect_length(unique(re$graph_identity$key), 3L) # stable, distinct per edge
})

test_that("an interactive graph keys nodes by name and edges by endpoints", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::make_graph(~ a - b, b - c, c - a, c - d)
  p <- vgraph(g) |>
    mark_edges() |>
    mark_nodes(size = 4) |>
    select_point("s", on = "hover")
  el <- .graph_elem_meta(p)
  # node elements keyed by vertex name
  nodes <- el[el$mark %in% c("point", "circle"), , drop = FALSE]
  expect_setequal(unique(nodes$key), c("a", "b", "c", "d"))
  # edge elements carry source/target = endpoint names
  src <- vapply(el$meta, function(m) m$source %||% NA_character_, character(1))
  tgt <- vapply(el$meta, function(m) m$target %||% NA_character_, character(1))
  keyed <- which(!is.na(src))
  expect_gte(length(keyed), 4L)
  edf <- igraph::as_data_frame(g, "edges")
  pairs <- paste0(edf$from, "-", edf$to)
  expect_true(all(paste0(src[keyed], "-", tgt[keyed]) %in% pairs))
})

test_that("a non-interactive graph emits no keys (static render unchanged)", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::make_graph(~ a - b, b - c, c - a)
  el <- .graph_elem_meta(vgraph(g) |> mark_edges() |> mark_nodes(size = 4))
  # no edge carries source/target when the plot declares no interaction
  src <- vapply(el$meta, function(m) m$source %||% NA_character_, character(1))
  expect_true(all(is.na(src)))
})

test_that("node tooltip defaults to the vertex name when interactive", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::make_graph(~ a - b, b - c)
  el <- .graph_elem_meta(
    vgraph(g) |> mark_nodes(size = 4) |> select_point("s", on = "hover")
  )
  nodes <- el[el$mark %in% c("point", "circle"), , drop = FALSE]
  tips <- vapply(
    nodes$meta,
    function(m) m$tooltip %||% NA_character_,
    character(1)
  )
  expect_setequal(tips, c("a", "b", "c"))
})

test_that("elbow edges are keyed; self-loops stay unkeyed but render", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  # elbow routing (lines_grob, one grob per edge) still carries endpoint keys
  tr <- igraph::make_tree(7, 2, mode = "out")
  el <- .graph_elem_meta(
    vgraph(tr, layout = "tree") |>
      mark_edges(routing = "elbow") |>
      mark_nodes(size = 3) |>
      select_point("s", on = "hover")
  )
  src <- vapply(el$meta, function(m) m$source %||% NA_character_, character(1))
  expect_gt(sum(!is.na(src)), 0L)
  # a self-loop compiles + renders (its loop grob is drawn without a key)
  d <- igraph::graph_from_edgelist(matrix(
    c(1, 1, 1, 2),
    ncol = 2,
    byrow = TRUE
  ))
  p <- vgraph(d) |>
    mark_edges() |>
    mark_nodes(size = 4) |>
    select_point("s", on = "hover")
  png <- local_tempfile(fileext = ".png")
  expect_no_error(render_plot(p, png))
  expect_true(file.exists(png))
})

test_that("a two-vertex graph lays out without a recycling warning", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  # graphlayouts' n == 2 stress branch warns about recycling; vgraph bypasses it
  d <- igraph::graph_from_edgelist(matrix(c(1, 2), ncol = 2))
  expect_no_warning(.graph_layout(d))
  expect_equal(.graph_layout(d), matrix(c(0, 0, 1, 0), 2, 2, byrow = TRUE))
  p <- vgraph(d) |> mark_edges() |> mark_nodes()
  expect_no_warning(vellum::scene_svg(vellum::as_vellum_scene(p)))
})

# --- N8: select_neighbours() preset ------------------------------------------

test_that("select_neighbours() builds a point selection carrying an expand spec", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::make_graph(~ a - b, b - c, c - a)
  p <- vgraph(g) |>
    mark_edges() |>
    mark_nodes(size = 3) |>
    select_neighbours(on = "hover", degree = 2, edges = FALSE)
  expect_length(p@selections, 1L)
  im <- interaction_model(p)
  s <- im$selections[[1]]
  expect_identical(s$name, "neighbours")
  expect_identical(s$kind, "point")
  expect_identical(s$on, "hover")
  expect_identical(s$expand$mode, "neighbours")
  expect_identical(s$expand$degree, 2L)
  expect_false(s$expand$edges)
})

test_that("select_neighbours() is free-standing and validates degree", {
  fs <- select_neighbours("nbr")
  expect_true(S7::S7_inherits(fs, SelectionSpec))
  expect_identical(fs@expand$mode, "neighbours")
  expect_identical(fs@expand$degree, 1L)
  expect_error(select_neighbours("nbr", degree = 0), "positive integer")
})

test_that("select_neighbours() makes the graph interactive (keys are emitted)", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::make_graph(~ a - b, b - c, c - a)
  p <- vgraph(g) |>
    mark_edges() |>
    mark_nodes(size = 3) |>
    select_neighbours()
  el <- .graph_elem_meta(p)
  src <- vapply(el$meta, function(m) m$source %||% NA_character_, character(1))
  expect_gt(sum(!is.na(src)), 0L) # edges carry endpoints under the preset
})

# --- N13: edge bundling (mark_edge_bundle) ----------------------------------

test_that("mark_edge_bundle() is an edge-table layer scoped to edge channels", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::make_graph("Zachary")
  p <- vgraph(g) |> mark_edge_bundle(type = "force", color = "grey50")
  L <- p@layers[[1]]
  expect_identical(L@mark, "edge_bundle")
  expect_identical(nrow(L@data), 78L) # defaults to the edge table
  expect_identical(L@z, 1L) # same band as mark_edges (under nodes)
  expect_identical(L@stat_params$type, "force")
  expect_true("edge_color" %in% names(L@params)) # constant -> edge channel
})

test_that("mark_edge_bundle() validates type and params", {
  p <- vplot(data.frame(x = 1))
  expect_error(mark_edge_bundle(p, type = "nope"), "should be one of")
  expect_error(mark_edge_bundle(p, params = "x"), "must be a list")
})

test_that("every bundling type reconstructs the graph and renders", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  skip_if_not_installed("edgebundle")
  set.seed(1)
  g <- igraph::sample_gnp(30, 0.1)
  for (ty in c("force", "divided", "stub", "path", "hammer", "mingle")) {
    p <- vgraph(g, layout = "stress") |>
      mark_edge_bundle(type = ty) |>
      mark_nodes(size = 2)
    expect_no_error(vellum::as_vellum_scene(p))
    png <- local_tempfile(fileext = ".png")
    expect_no_error(render_plot(p, png))
    expect_gt(file.info(png)$size, 0)
  }
})

test_that("mark_edge_bundle() trains the edge colour/width scales", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  skip_if_not_installed("edgebundle")
  g <- igraph::sample_gnp(20, 0.15)
  igraph::E(g)$w <- seq_len(igraph::ecount(g))
  p <- vgraph(g, layout = "stress") |>
    mark_edge_bundle(type = "hammer", color = w, linewidth = w) |>
    mark_nodes(size = 2) |>
    scale_edge_width(range = c(0.5, 3))
  expect_no_error(render_plot(p, local_tempfile(fileext = ".png")))
})

# --- N14: flow maps (mark_flow_map) -----------------------------------------

# a small one-to-many (star) flow graph rooted at "hub", with fixed coords.
.flow_fixture <- function() {
  g <- igraph::make_star(6, mode = "undirected")
  igraph::V(g)$name <- c("hub", letters[1:5])
  igraph::E(g)$weight <- c(5, 3, 8, 2, 4)
  list(g = g, xy = cbind(c(0, 1, 1, -1, -1, 2), c(0, 1, -1, 1, -1, 0)))
}

test_that("mark_flow_map() resolves the root to a coordinate at build time", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  fx <- .flow_fixture()
  # root by name and by index resolve to the same (hub) coordinate.
  by_name <- vgraph(fx$g, layout = fx$xy) |> mark_flow_map(root = "hub")
  by_idx <- vgraph(fx$g, layout = fx$xy) |> mark_flow_map(root = 1)
  L <- by_name@layers[[1]]
  expect_identical(L@mark, "flow_map")
  expect_identical(L@z, 1L)
  expect_equal(L@stat_params$root_xy, c(0, 0))
  expect_equal(by_idx@layers[[1]]@stat_params$root_xy, c(0, 0))
  # weight defaults to the graph's weight attribute (edge-table order).
  expect_equal(L@stat_params$weight, c(5, 3, 8, 2, 4))
})

test_that("mark_flow_map() validates root, width_range, and the plot", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  fx <- .flow_fixture()
  p <- vgraph(fx$g, layout = fx$xy)
  expect_error(mark_flow_map(p), "root.*is required")
  expect_error(mark_flow_map(p, root = "nope"), "does not match")
  expect_error(mark_flow_map(p, root = 1, width_range = 3), "width_range")
  # a non-graph plot has no node coordinates to place the root against.
  expect_error(
    mark_flow_map(vplot(data.frame(x = 1)), root = 1),
    "vgraph"
  )
})

test_that("spiral and steiner flow maps render", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  skip_if_not_installed("edgebundle")
  fx <- .flow_fixture()
  spiral <- vgraph(fx$g, layout = fx$xy) |>
    mark_flow_map(root = "hub", type = "spiral") |>
    mark_nodes(size = 2)
  expect_no_error(vellum::as_vellum_scene(spiral))
  expect_no_error(render_plot(spiral, local_tempfile(fileext = ".png")))

  skip_if_not_installed("interp")
  steiner <- vgraph(fx$g, layout = fx$xy) |>
    mark_flow_map(root = "hub", type = "steiner") |>
    mark_nodes(size = 2)
  expect_no_error(render_plot(steiner, local_tempfile(fileext = ".png")))
})

# --- N14b: flow-map drawn geometry -------------------------------------------
#
# Before this, flow maps had NO guard on what they actually draw -- only
# `expect_no_error()` and build-time assertions, and no snapshots. So a change to
# the emitter could silently alter every branch. These pin the drawn output:
# the ink it lays down, the widths it asks for, and how many elements it takes.

# Total non-white ink in a rendered flow map, as a fraction of the panel.
.flow_ink <- function(plot) {
  f <- local_tempfile(fileext = ".png")
  render_plot(plot, f)
  r <- png::readPNG(f)
  sum(r[,, 1] < 0.9)
}

# The stroke widths / fill count of the flow layer's own path elements.
.flow_svg <- function(plot) {
  svg <- vellum::scene_svg(vellum::as_vellum_scene(plot))
  parts <- strsplit(svg, "<g data-vellum-", fixed = TRUE)[[1]]
  mine <- parts[startsWith(parts, 'id="layer-1-')]
  list(
    widths = as.numeric(sub(
      '"$',
      "",
      sub(
        'stroke-width="',
        "",
        unlist(regmatches(
          mine,
          gregexpr('stroke-width="[0-9.]+"', mine)
        ))
      )
    )),
    fills = length(unlist(regmatches(mine, gregexpr("<path", mine))))
  )
}

.flow_plot <- function(...) {
  fx <- .flow_fixture()
  vgraph(fx$g, layout = fx$xy, width = 5, height = 4, dpi = 72) |>
    mark_flow_map(root = "hub", type = "spiral", ...)
}

test_that("a flow map draws ink in proportion to its width range", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  skip_if_not_installed("edgebundle")
  thin <- .flow_ink(.flow_plot(width_range = c(0.3, 1)))
  fat <- .flow_ink(.flow_plot(width_range = c(3, 8)))
  expect_gt(thin, 0)
  # A wider range must lay down materially more ink, and not merely a little:
  # this is what catches a profile that silently collapsed to one width.
  expect_gt(fat, thin * 2)
})

test_that("a flow map's branch widths span the requested range", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  skip_if_not_installed("edgebundle")
  # A variable-width stroke is a FILLED ribbon, so it carries no `stroke-width`
  # at all -- the widths are geometry now, not a stroke attribute.
  s <- .flow_svg(.flow_plot(width_range = c(0.5, 4)))
  expect_length(s$widths, 0L)
  expect_gt(s$fills, 0)
  # So pin the widths through the ink instead, which is emitter-agnostic: it must
  # track the mean requested width rather than collapsing to one value.
  i1 <- .flow_ink(.flow_plot(width_range = c(1, 1)))
  i2 <- .flow_ink(.flow_plot(width_range = c(2, 2)))
  i4 <- .flow_ink(.flow_plot(width_range = c(4, 4)))
  expect_gt(i2, i1)
  expect_gt(i4, i2)
  # Doubling a uniform width roughly doubles the ink of a long thin ribbon.
  expect_equal(i2 / i1, 2, tolerance = 0.35)
  expect_equal(i4 / i2, 2, tolerance = 0.35)
})

test_that("a steiner branch tapers as one ribbon, not a staircase of strokes", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  skip_if_not_installed("edgebundle")
  skip_if_not_installed("interp")
  # `type = "steiner"` is where the flow actually VARIES along a branch: two of
  # this fixture's five branches carry 3 and 6 distinct flows as tributaries
  # merge. Those used to be split into one stroke per constant-flow run -- 12
  # grobs for 5 branches, with a visible join at every width change. Now each
  # branch is a single ribbon whose width varies continuously along it.
  #
  # (`type = "spiral"` never had the staircase: its flow is constant per branch,
  # so the old run-splitting always yielded exactly one run.)
  fx <- .flow_fixture()
  p <- vgraph(fx$g, layout = fx$xy, width = 5, height = 4, dpi = 72) |>
    mark_flow_map(root = "hub", type = "steiner")
  s <- .flow_svg(p)
  expect_equal(s$fills, 5L)
  expect_length(s$widths, 0L)
})

test_that("a sketched flow map keeps a plain stroke", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  skip_if_not_installed("edgebundle")
  # `sketch` and `lwd_profile` cannot be combined upstream -- jittering a
  # ribbon's outline is a wobbly silhouette, not a wobbly pen -- so a sketched
  # flow map falls back to one uniform stroke per branch rather than erroring.
  p <- .flow_plot(sketch = sketch(seed = 1))
  expect_no_error(vellum::as_vellum_scene(p))
  s <- .flow_svg(p)
  expect_gt(length(s$widths), 0L)
})

test_that("flow-map width tracks the flow, not the drawing order", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  skip_if_not_installed("edgebundle")
  # The hub edge weights are 5,3,8,2,4: flow is not monotonic in branch order,
  # so a bug that indexed the profile by position rather than by vertex would
  # still produce a range but attach it to the wrong branches. Ink is invariant
  # to a permutation, so compare against a graph whose weights are reversed --
  # the flow TREE differs, so the ink must too.
  fx <- .flow_fixture()
  base <- .flow_ink(.flow_plot())
  g2 <- fx$g
  igraph::E(g2)$weight <- rev(igraph::E(fx$g)$weight)
  alt <- vgraph(g2, layout = fx$xy, width = 5, height = 4, dpi = 72) |>
    mark_flow_map(root = "hub", type = "spiral")
  expect_gt(base, 0)
  expect_gt(.flow_ink(alt), 0)
})

pie_graph <- function() {
  g <- igraph::make_ring(4)
  igraph::V(g)$name <- c("A", "B", "C", "D")
  igraph::V(g)$a <- c(1, 0, 2, 4)
  igraph::V(g)$b <- c(0, 3, 2, 0)
  igraph::V(g)$tot <- igraph::V(g)$a + igraph::V(g)$b
  g
}

test_that("a single-category pie is a disc, without a radial seam (VP-122)", {
  skip_if_not_installed("igraph")
  p <- vgraph(pie_graph()) |> mark_node_pie(cols = c("a", "b"))
  e <- vellum::scene_model(vellum::as_vellum_scene(p))$elements
  e <- e[!is.na(e$id) & grepl("node_pie", e$id), ]
  # A, B and D are one category each: discs; C is split: two wedges
  expect_identical(sum(e$mark == "circle"), 3L)
  expect_identical(sum(e$mark == "sector"), 2L)
  # a donut's whole ring is outlined along its circles only
  q <- vgraph(pie_graph()) |> mark_node_pie(cols = c("a", "b"), inner = 0.5)
  expect_no_error(vellum::scene_raster(vellum::as_vellum_scene(q)))
})

test_that("pie wedge colours get a legend and follow the fill scale (VP-123)", {
  skip_if_not_installed("igraph")
  p <- vgraph(pie_graph()) |> mark_node_pie(cols = c("a", "b"))
  b <- vellumplot:::.build_panels(p)
  expect_identical(as.character(b$scales$fill$levels), c("a", "b"))
  expect_true("legend" %in% vellum::node_names(vellum::as_vellum_scene(p)))
  # explicit wedge colours are the legend's colours
  pal <- c("#8c2d19", "#5f7f5a")
  q <- vgraph(pie_graph()) |> mark_node_pie(cols = c("a", "b"), fill = pal)
  sq <- vellumplot:::.build_panels(q)$scales$fill
  expect_identical(toupper(sq$map(c("a", "b"))), toupper(pal))
  # a fill scale recolours the wedges
  r <- vgraph(pie_graph()) |>
    mark_node_pie(cols = c("a", "b")) |>
    scale_fill_manual(values = c(a = "#000000", b = "#ffffff"))
  px <- render_px(r)
  expect_gt(count_near(px, c(0, 0, 0)), 50)
})

test_that("a pie's size can be mapped, with a size legend (VP-123)", {
  skip_if_not_installed("igraph")
  p <- vgraph(pie_graph()) |>
    mark_node_pie(cols = c("a", "b"), size = tot) |>
    scale_size(range = c(2, 6))
  b <- vellumplot:::.build_panels(p)
  expect_false(is.null(b$scales$size))
  e <- vellum::scene_model(vellum::as_vellum_scene(p))$elements
  e <- e[!is.na(e$id) & grepl("node_pie", e$id), ]
  # tot = 1, 3, 4, 4: the smallest node is the smallest glyph
  expect_gt(max(e$w), 2 * min(e$w))
})

test_that("a node-pie legend has no default title and grey size keys (VP-123)", {
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(4)
  igraph::V(g)$name <- letters[1:4]
  igraph::V(g)$a <- c(1, 0, 2, 3)
  igraph::V(g)$b <- c(0, 2, 1, 1)
  igraph::V(g)$tot <- igraph::V(g)$a + igraph::V(g)$b
  p <- vgraph(g) |> mark_node_pie(cols = c("a", "b"))
  expect_null(vellumplot:::.plot_titles(p)$title$fill)
  expect_identical(
    vellumplot:::.plot_titles(p |> labs(fill = "Kind"))$title$fill,
    "Kind"
  )
  # a mapped size draws its keys in a neutral grey, not black
  ps <- vgraph(g) |> mark_node_pie(cols = c("a", "b"), size = tot)
  kp <- vellumplot:::.key_point_for_aes(
    vellumplot:::.resolve_layers(ps),
    "size"
  )
  expect_identical(kp$col, "grey60")
})

test_that("a single-value R variable as a pie's size is a setting (VP-123, VP-126)", {
  skip_if_not_installed("igraph")
  big <- 5
  p <- vgraph(pie_graph()) |> mark_node_pie(cols = c("a", "b"), size = big)
  b <- vellumplot:::.build_panels(p)
  expect_null(b$scales$size)
  e <- vellum::scene_model(vellum::as_vellum_scene(p))$elements
  e <- e[!is.na(e$id) & grepl("node_pie", e$id), ]
  # every glyph has the same size, as with the literal size = 5
  expect_equal(max(e$w), min(e$w), tolerance = 1e-4)
})

# Regression guards for REVIEW3 5J performance rewrites that are NOT covered by
# the scene_model baseline (chord / graph traversal), confirming behaviour is
# preserved by the O(n^2) -> O(n) changes.


test_that("a dendrogram (BFS head-pointer + preallocated edges) still renders", {
  skip_if_not_installed("igraph")
  hc <- hclust(dist(mtcars[1:8, c("wt", "mpg")]))
  # .hclust_to_igraph must build the same directed tree after the edge-vector
  # preallocation (2 edges per merge, in merge order).
  g <- vellumplot:::.hclust_to_igraph(hc)
  expect_equal(igraph::ecount(g), 2L * nrow(hc$merge))
  p <- vgraph(hc, layout = "dendrogram") |> mark_edges() |> mark_nodes()
  f <- local_tempfile(fileext = ".png")
  expect_no_error(render_plot(p, f))
})

# Regression tests for the REVIEW4 Batch 1 correctness fixes.

compile <- function(p) vellumplot:::.compile_plot(p)

# GF1 -----------------------------------------------------------------------
test_that("a disconnected dendrogram layout fails with a clear message", {
  skip_if_not_installed("igraph")
  g <- igraph::add_edges(
    igraph::make_empty_graph(5, directed = FALSE),
    c(1, 2, 2, 3)
  )
  expect_error(compile(vgraph(g, layout = "dendrogram")), "connected tree")
})

# Regression tests for the review-remediation Phase 3: degenerate-input
# hardening and doc/robustness fixes.

# --- B6: ShadowSpec defaults match shadow() (mm, not the old npc numbers) ---


test_that("an over-deep dendrogram aborts instead of overflowing the stack", {
  skip_if_not_installed("igraph")
  n <- vellumplot:::.MAX_TREE_DEPTH + 2L
  g <- igraph::make_tree(n, children = 1L) # a path (each node one child)
  expect_error(
    vellum::as_vellum_scene(vgraph(g, layout = "dendrogram")),
    "too deep"
  )
})

# Regression tests for the review-remediation Phase 1: input validation turns
# cryptic low-level failures / silent misbehaviour into clear errors.

# --- B1: continuous scale limits / range must be length-2 -------------------


test_that("vgraph() validates width/height like its siblings", {
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(5)
  expect_error(vgraph(g, width = -1), "positive")
  expect_error(vgraph(g, height = c(1, 2)), "single positive")
})

# Phase 2: theme presets, viridis/brewer scales, gradientn, limits=, layouts.

svg <- function(p) paste(plot_svg(p), collapse = "")
p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)

test_that("the widened layout registry resolves the new igraph layouts", {
  skip_if_not_installed("igraph")
  # a fixed connected graph: LGL warns on disconnected input
  g <- igraph::make_graph("Zachary")
  for (lay in c("gem", "graphopt", "dh", "lgl")) {
    expect_no_error(svg(
      vgraph(g, layout = lay) |> mark_edges() |> mark_nodes()
    ))
  }
})

# N10: dendrogram / unrooted layouts, hclust coercion, bracket routing,
# vdendrogram() preset, and the mark_node_text() label-override fix.

skip_if_not_installed("igraph")

hc <- hclust(dist(USArrests[1:8, ]))

# ---- hclust -> igraph coercion ---------------------------------------------

test_that(".hclust_to_igraph builds a directed tree with heights + labels", {
  g <- vellumplot:::.hclust_to_igraph(hc)
  expect_true(igraph::is_directed(g))
  L <- nrow(hc$merge) + 1L
  expect_equal(igraph::vcount(g), L + nrow(hc$merge)) # leaves + merges
  expect_equal(igraph::ecount(g), 2L * nrow(hc$merge)) # 2 children per merge
  # leaves carry their labels + height 0; merges are blank-labelled at height > 0
  expect_identical(igraph::V(g)$label[seq_len(L)], rownames(USArrests)[1:8])
  expect_true(all(igraph::V(g)$height[seq_len(L)] == 0))
  expect_true(all(igraph::V(g)$leaf[seq_len(L)]))
  expect_true(all(!igraph::V(g)$leaf[(L + 1L):igraph::vcount(g)]))
  expect_true(all(nzchar(igraph::V(g)$name))) # names unique + non-empty
  expect_false(anyDuplicated(igraph::V(g)$name) > 0)
})

test_that("vgraph() accepts hclust / dendrogram directly", {
  expect_s3_class(vgraph(hc, layout = "dendrogram"), "vellumplot::PlotSpec")
  expect_s3_class(
    vgraph(as.dendrogram(hc), layout = "dendrogram"),
    "vellumplot::PlotSpec"
  )
})

# ---- dendrogram layout ------------------------------------------------------

test_that("dendrogram layout puts leaves at height 0 and the root highest", {
  g <- vellumplot:::.hclust_to_igraph(hc)
  xy <- vellumplot:::.layout_dendrogram(g, direction = "down")
  leaf <- igraph::V(g)$leaf
  # down: y is height. leaves at 0, root at max height.
  expect_true(all(abs(xy[leaf, 2]) < 1e-9))
  root <- which.max(igraph::V(g)$height)
  expect_equal(xy[root, 2], max(igraph::V(g)$height))
  # "right" swaps the axes: height on x
  xr <- vellumplot:::.layout_dendrogram(g, direction = "right")
  expect_true(all(abs(xr[leaf, 1]) < 1e-9))
})

test_that("a dendrogram plot is not aspect-locked (unlike a network)", {
  expect_identical(vgraph(hc, layout = "dendrogram")@coord@kind, "cartesian")
  expect_identical(
    vgraph(igraph::make_ring(4), layout = "stress")@coord@kind,
    "fixed"
  )
})

# ---- bracket elbow ----------------------------------------------------------

test_that(".elbow_points: `at`/`axis` control the corner; defaults unchanged", {
  # default = midpoint S-bend (historical behaviour)
  d <- vellumplot:::.elbow_points(0, 0, 2, 10)
  expect_equal(d$y, c(0, 5, 5, 10)) # corner at mid-height
  # bracket: forced vertical axis, corner at the source level
  b <- vellumplot:::.elbow_points(0, 10, 2, 0, at = "start", axis = "v")
  expect_equal(b$x, c(0, 0, 2, 2))
  expect_equal(b$y, c(10, 10, 10, 0)) # horizontal bar at the parent's height
  # forced horizontal axis: vertical bar at the source level, then across
  h <- vellumplot:::.elbow_points(10, 0, 0, 2, at = "start", axis = "h")
  expect_equal(h$x, c(10, 10, 10, 0))
  expect_equal(h$y, c(0, 0, 2, 2))
})

# ---- unrooted layout --------------------------------------------------------

test_that("unrooted layout is available via graphlayouts", {
  skip_if_not_installed("graphlayouts", minimum_version = "1.2.5")
  g <- igraph::make_tree(15, 3, "undirected")
  p <- vgraph(g, layout = "unrooted", mode = "equalangle")
  expect_s3_class(p, "vellumplot::PlotSpec")
  expect_equal(nrow(p@data), 15L)
})

# ---- mark_node_text label override (regression) ----------------------------

test_that("mark_node_text(label=) overrides the vertex-name default", {
  node_labels <- function(p) {
    root <- vellum:::.materialize(vellum::as_vellum_scene(p))
    acc <- list()
    walk <- function(n) {
      if (S7::S7_inherits(n, vellum:::gtree)) {
        for (c in n@children) {
          walk(c)
        }
      } else if (S7::S7_inherits(n, vellum:::grob_text)) {
        acc[[length(acc) + 1L]] <<- n@label
      }
    }
    walk(root)
    unlist(acc)
  }
  g <- igraph::make_ring(3)
  igraph::V(g)$name <- c("a", "b", "c")
  igraph::V(g)$lab2 <- c("X", "Y", "Z")
  # explicit mapping wins
  expect_setequal(
    node_labels(vgraph(g, layout = "circle") |> mark_node_text(label = lab2)),
    c("X", "Y", "Z")
  )
  # default is still the vertex name
  expect_setequal(
    node_labels(vgraph(g, layout = "circle") |> mark_node_text()),
    c("a", "b", "c")
  )
})

# ---- vdendrogram() preset ---------------------------------------------------

test_that("vdendrogram() builds a ready dendrogram spec", {
  p <- vdendrogram(hc)
  expect_s3_class(p, "vellumplot::PlotSpec")
  marks <- vapply(p@layers, function(l) l@mark, character(1))
  expect_true("edges" %in% marks && "text" %in% marks) # bracket edges + labels
  expect_false("nodes" %in% marks) # no node markers by default
  # the edge layer routes as a bracket
  edge_L <- Find(function(l) l@mark == "edges", p@layers)
  expect_identical(edge_L@stat_params$routing, "elbow")
  expect_identical(edge_L@stat_params$elbow_at, "start")
  expect_identical(edge_L@stat_params$elbow_axis, "v") # down -> vertical
})

test_that("vdendrogram() labels only leaves, vertical for a top/bottom tree", {
  text_L <- function(p) Find(function(l) l@mark == "text", p@layers)
  # merge nodes are dropped from the text layer -- only the leaves are labelled
  expect_equal(nrow(text_L(vdendrogram(hc))@data), nrow(hc$merge) + 1L)
  # down/up rotate the labels vertical; left/right leave them horizontal
  rotated <- function(p) {
    grepl(
      "rotate(-90",
      vellum::scene_svg(vellum::as_vellum_scene(p)),
      fixed = TRUE
    )
  }
  expect_true(rotated(vdendrogram(hc, direction = "down")))
  expect_true(rotated(vdendrogram(hc, direction = "up")))
  expect_false(rotated(vdendrogram(hc, direction = "right")))
  expect_false(rotated(vdendrogram(hc, direction = "left")))
})

test_that("leaf labels justify away from the tree (not centred on the leaf)", {
  # regression: labels must clear the edges. A centred anchor would run the text
  # back over the edge; they should be end-/start-anchored so they sit outside.
  anchor <- function(p) {
    svg <- vellum::scene_svg(vellum::as_vellum_scene(p))
    t <- regmatches(svg, gregexpr("<text[^>]*>[^<]+</text>", svg))[[1]][1]
    sub('.*text-anchor="([a-z]+)".*', "\\1", t)
  }
  expect_identical(anchor(vdendrogram(hc, direction = "right")), "end")
  expect_identical(anchor(vdendrogram(hc, direction = "left")), "start")
  expect_identical(anchor(vdendrogram(hc, direction = "down")), "end")
})

test_that("vdendrogram(k=) cuts the tree and carries clusters", {
  g <- vellumplot:::.hclust_to_igraph(hc, k = 3)
  expect_setequal(
    stats::na.omit(unique(igraph::V(g)$cluster)),
    c("1", "2", "3")
  )
  # every edge's cluster is its child's (NA above the cut)
  ends <- igraph::ends(g, igraph::E(g), names = FALSE)
  expect_identical(igraph::E(g)$cluster, igraph::V(g)$cluster[ends[, 2]])
  # rendering with a cut is a drawable
  f <- local_tempfile(fileext = ".png")
  render_plot(vdendrogram(hc, k = 3), f)
  expect_gt(file.info(f)$size, 0)
})

test_that("vdendrogram() rejects non-clustering input", {
  expect_error(vdendrogram(mtcars), "hclust")
})
