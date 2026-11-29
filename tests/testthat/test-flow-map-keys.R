# VP-71: an interactive mark_flow_map() keys its branches, so flows get hover,
# tooltips and selection. A branch reaching a vertex the root has an edge to
# keys by that edge ("<edge key>\u241eflow", apart from the edge's own
# mark_edges() key), carries the edge's endpoints (node keys) and the edge key
# as `join`. A branch merging several flows keys as "flow\u241e<root>\u241eb<k>"
# with no endpoints or join.

vp71_graph <- function() {
  g <- igraph::make_star(5, mode = "undirected")
  igraph::V(g)$name <- paste0("v", 1:5)
  igraph::V(g)$grp <- c("a", "a", "a", "b", "b")
  igraph::E(g)$w <- c(10, 20, 30, 40)
  g
}

vp71_meta <- function(el, field) {
  vapply(el$meta, function(m) m[[field]] %||% NA_character_, character(1))
}

vp71_elements <- function(p) {
  el <- vellum::scene_model(as_vellum_scene(p))$elements
  el[!is.na(el$key), , drop = FALSE]
}

vp71_plot <- function(...) {
  vgraph(vp71_graph(), layout = "stress") |>
    mark_edges() |>
    mark_flow_map(root = "v1", weight = w, ...) |>
    mark_nodes(size = 3) |>
    select_neighbours()
}

test_that("flow branches key by the edge they carry", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("edgebundle")
  el <- vp71_elements(vp71_plot())
  expect_false(anyDuplicated(el$key) > 0)
  seg <- el[el$mark == "segment", ]
  pts <- el[el$mark == "point", ]
  fl <- el[el$mark == "line", ]
  by_edge <- fl[endsWith(fl$key, "\u241eflow"), ]
  # one branch per destination, keyed apart from its edge's mark_edges() key
  expect_identical(nrow(by_edge), 4L)
  expect_setequal(by_edge$key, paste0(seg$key, "\u241eflow"))
  expect_setequal(vp71_meta(by_edge, "join"), seg$key)
  src <- vp71_meta(by_edge, "source")
  tgt <- vp71_meta(by_edge, "target")
  expect_true(all(src == "v1"))
  expect_setequal(tgt, paste0("v", 2:5))
  expect_true(all(c(src, tgt) %in% pts$key))
  # the default tooltip names the flow
  tt <- vp71_meta(by_edge, "tooltip")
  expect_identical(
    sort(tt),
    paste0("v1 \u2192 v", 2:5, ": ", c(10, 20, 30, 40))
  )
})

test_that("a branch merging flows keys apart, with no endpoints or join", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("edgebundle")
  el <- vp71_elements(vp71_plot())
  fl <- el[el$mark == "line", ]
  merged <- fl[!endsWith(fl$key, "\u241eflow"), ]
  expect_gt(nrow(merged), 0L)
  expect_true(all(grepl("^flow\u241ev1\u241eb[0-9]+$", merged$key)))
  expect_true(all(is.na(vp71_meta(merged, "source"))))
  expect_true(all(is.na(vp71_meta(merged, "target"))))
  expect_true(all(is.na(vp71_meta(merged, "join"))))
  expect_true(all(startsWith(vp71_meta(merged, "tooltip"), "v1 \u2192 ")))
})

test_that("a steiner flow map keys each destination path by its edge", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("edgebundle")
  skip_if_not_installed("interp")
  el <- suppressWarnings(vp71_elements(vp71_plot(type = "steiner")))
  expect_false(anyDuplicated(el$key) > 0)
  fl <- el[el$mark == "line", ]
  seg <- el[el$mark == "segment", ]
  expect_setequal(fl$key, paste0(seg$key, "\u241eflow"))
})

test_that("a declared tooltip reaches the branches that carry an edge", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("edgebundle")
  el <- vp71_elements(vp71_plot(tooltip = paste("w =", w)))
  fl <- el[el$mark == "line" & endsWith(el$key, "\u241eflow"), ]
  expect_setequal(vp71_meta(fl, "tooltip"), paste("w =", c(10, 20, 30, 40)))
})

test_that("faceted flow branches key per panel and link to their edge", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("edgebundle")
  el <- vp71_elements(vp71_plot() |> facet_wrap(~grp))
  expect_false(anyDuplicated(el$key) > 0)
  fl <- el[el$mark == "line", ]
  pts <- el[el$mark == "point", ]
  # only the root's panel draws a flow: to v2 and v3
  expect_true(all(startsWith(fl$key, "p1-1:")))
  by_edge <- fl[endsWith(fl$key, "\u241eflow"), ]
  expect_identical(nrow(by_edge), 2L)
  src <- vp71_meta(by_edge, "source")
  tgt <- vp71_meta(by_edge, "target")
  expect_true(all(c(src, tgt) %in% pts$key))
  expect_true(all(startsWith(c(src, tgt), "p1-1:")))
  # the join is the bare edge key, as the faceted edge's own join
  seg <- el[el$mark == "segment", ]
  expect_setequal(vp71_meta(by_edge, "join"), vp71_meta(seg, "join"))
})

test_that("a composition prefixes every flow key", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("edgebundle")
  p <- vp71_plot()
  el <- vp71_elements(hconcat(p, p))
  expect_false(anyDuplicated(el$key) > 0)
  fl <- el[el$mark == "line", ]
  pts <- el[el$mark == "point", ]
  # aspect-locked graph cells take the cell-by-cell layout (VP-154)
  expect_true(all(startsWith(fl$key, "cell-")))
  ends <- c(vp71_meta(fl, "source"), vp71_meta(fl, "target"))
  ends <- ends[!is.na(ends)]
  expect_gt(length(ends), 0L)
  expect_true(all(ends %in% pts$key))
})

test_that("a static flow map stays unkeyed", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("edgebundle")
  p <- vgraph(vp71_graph(), layout = "stress") |>
    mark_flow_map(root = "v1", weight = w)
  el <- vellum::scene_model(as_vellum_scene(p))$elements
  expect_true(all(is.na(el$key)))
})

test_that("a trunk's tooltip names the destinations it carries (VP-74)", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("edgebundle")
  el <- vp71_elements(vp71_plot())
  fl <- el[el$mark == "line", ]
  merged <- fl[!endsWith(fl$key, "\u241eflow"), ]
  tt <- vp71_meta(merged, "tooltip")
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

test_that("an interactive flow map's static SVG is well-formed XML (VP-181)", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("edgebundle")
  # Graph keys used to carry U+0001, which XML does not allow, so the SVG of
  # an interactive graph (edges and flow branches keyed) did not parse.
  plots <- list(vp71_plot(), vp71_plot() |> facet_wrap(~grp))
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
