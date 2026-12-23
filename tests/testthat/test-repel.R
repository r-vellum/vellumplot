# Label repulsion (mark_text / mark_label repel = TRUE): the engine placement
# solver applied as a single post-compile pass. Coordinate-agnostic -- faceted,
# polar and warped panels are solved together, no per-panel restriction.

# The moved label boxes of a compiled repel spec, in device px. `vl_place()` on
# the already-placed scene returns each label's box at its final position (the
# residual displacement is ~0), which is what these tests inspect.
repel_boxes <- function(spec) {
  sc <- vellum::as_vellum_scene(spec)
  labs <- grep("^repel:", vellum::node_names(sc), value = TRUE)
  vellum::vl_place(sc, labels = labs)
}

n_segments <- function(spec) {
  el <- vellum::scene_model(vellum::as_vellum_scene(spec))$elements
  sum(el$mark == "segment")
}

# Count overlapping pairs among a set of device-px boxes.
overlapping_pairs <- function(b) {
  if (nrow(b) < 2L) {
    return(0L)
  }
  p <- utils::combn(nrow(b), 2L)
  sum(apply(p, 2, function(ij) {
    i <- ij[1]
    j <- ij[2]
    !(b$x1[i] <= b$x0[j] |
      b$x0[i] >= b$x1[j] |
      b$y1[i] <= b$y0[j] |
      b$y0[i] >= b$y1[j])
  }))
}

test_that("repel = TRUE records the repel flag; FALSE records none", {
  on <- (vplot(mtcars) |>
    mark_text(x = wt, y = mpg, label = "a", repel = TRUE))@layers[[1]]
  expect_true(isTRUE(on@stat_params$repel$on))
  off <- (vplot(mtcars) |>
    mark_text(x = wt, y = mpg, label = "a"))@layers[[1]]
  expect_null(off@stat_params$repel)
})

test_that("co-located labels are separated by the solver", {
  # five labels on the exact same point must not stay stacked, at the
  # default page and in fonts wider or narrower than the default
  d <- data.frame(x = rep(2, 5), y = rep(3, 5), lab = paste0("lab", 1:5))
  for (fam in c("sans", "serif", "mono")) {
    for (size in list(c(6, 4), c(5.72, 3.72))) {
      expect_no_warning(
        b <- repel_boxes(
          vplot(d, width = size[1], height = size[2]) |>
            mark_point(x = x, y = y) |>
            mark_text(x = x, y = y, label = lab, repel = TRUE, family = fam)
        )
      )
      expect_equal(nrow(b), 5L)
      expect_equal(overlapping_pairs(b), 0L)
    }
  }
})

test_that("repelled labels that stay overlapping warn", {
  # forty labels on one point of a small page cannot all come clear
  d <- data.frame(x = rep(2, 40), y = rep(3, 40), lab = paste0("lab", 1:40))
  p <- vplot(d, width = 2, height = 2) |>
    mark_point(x = x, y = y) |>
    mark_text(x = x, y = y, label = lab, repel = TRUE)
  expect_warning(
    vellum::as_vellum_scene(p),
    "repelled labels still overlap",
    class = "vellumplot_repel_unresolved"
  )
})

test_that("fifty crowded state names come clear of each other", {
  # a crowd the travel budget alone leaves overlapping: the solve reaches
  # further until the labels clear each other (a few pixels' touch aside)
  d <- data.frame(
    state = rownames(USArrests),
    murder = USArrests$Murder,
    assault = USArrests$Assault
  )
  p <- vplot(d, width = 7, height = 4.8) |>
    mark_point(x = assault, y = murder, size = 1.8) |>
    mark_text(x = assault, y = murder, label = state, size = 7, repel = TRUE) |>
    xlim(20, 380)
  sc <- suppressWarnings(vellum::as_vellum_scene(p))
  labs <- grep("^repel:", vellum::node_names(sc), value = TRUE)
  b <- vellum::vl_place(sc, labels = labs)
  expect_equal(nrow(b), 50L)
  expect_identical(.repel_overlapping(b, tol = 3), 0L)
})

test_that("the overlap warning counts only labels whose boxes still overlap", {
  d <- cbind(mtcars, car = rownames(mtcars))
  p <- vplot(d, width = 7, height = 5) |>
    mark_point(x = wt, y = mpg) |>
    mark_text(x = wt, y = mpg, label = car, repel = TRUE)
  msgs <- character()
  sc <- withCallingHandlers(
    vellum::as_vellum_scene(p),
    vellumplot_repel_unresolved = function(w) {
      msgs[[length(msgs) + 1L]] <<- conditionMessage(w)
      invokeRestart("muffleWarning")
    }
  )
  labs <- grep("^repel:", vellum::node_names(sc), value = TRUE)
  n <- .repel_overlapping(vellum::vl_place(sc, labels = labs))
  if (n == 0L) {
    expect_length(msgs, 0L)
  } else {
    expect_length(msgs, 1L)
    expect_match(msgs, paste0("^", n, " repelled labels? still overlap"))
    # (the cars crowd the page, but most of them come clear)
    expect_lt(n, nrow(d) / 2)
  }
  # with room, none overlap and nothing is said
  expect_no_warning(vellum::as_vellum_scene(
    vplot(d, width = 10, height = 7) |>
      mark_point(x = wt, y = mpg) |>
      mark_text(x = wt, y = mpg, label = car, repel = TRUE)
  ))
  # boxes that only touch do not count
  b <- data.frame(x0 = c(0, 10), x1 = c(10, 20), y0 = 0, y1 = 5)
  expect_identical(.repel_overlapping(b), 0L)
  b$x0[2] <- 8
  expect_identical(.repel_overlapping(b), 2L)
})

test_that("repel is deterministic (same spec compiles to the same placement)", {
  d <- data.frame(x = rep(1, 5), y = rep(1, 5), lab = letters[1:5])
  sp <- vplot(d) |>
    mark_point(x = x, y = y) |>
    mark_text(x = x, y = y, label = lab, repel = TRUE)
  a <- repel_boxes(sp)
  b <- repel_boxes(sp)
  expect_equal(a$x0, b$x0)
  expect_equal(a$y0, b$y0)
})

test_that("moved labels get leader lines", {
  d <- data.frame(x = rep(1, 6), y = rep(1, 6), lab = paste0("x", 1:6))
  base <- vplot(d) |>
    mark_point(x = x, y = y) |>
    mark_text(x = x, y = y, label = lab)
  repelled <- vplot(d) |>
    mark_point(x = x, y = y) |>
    mark_text(x = x, y = y, label = lab, repel = TRUE)
  # the co-located labels all move, so each contributes a leader segment
  expect_gt(n_segments(repelled), n_segments(base))
})

test_that("displaced labels stay within the panel", {
  set.seed(1)
  d <- data.frame(x = rnorm(20), y = rnorm(20), lab = paste0("p", 1:20))
  sp <- vplot(d, width = 6, height = 5) |>
    mark_point(x = x, y = y) |>
    mark_text(x = x, y = y, label = lab, repel = TRUE, size = 4)
  sc <- vellum::as_vellum_scene(sp)
  m <- vellum::scene_model(sc)
  panel <- m$panels[grepl("^panel-", m$panels$name), , drop = FALSE][1, ]
  labs <- grep("^repel:", vellum::node_names(sc), value = TRUE)
  b <- vellum::vl_place(sc, labels = labs)
  # every label box centre lies inside the panel rect (a small tolerance for the
  # label that is pinned at the panel edge)
  cx <- (b$x0 + b$x1) / 2
  cy <- (b$y0 + b$y1) / 2
  tol <- 2
  expect_true(all(cx >= panel$x0 - tol & cx <= panel$x1 + tol))
  expect_true(all(cy >= panel$y0 - tol & cy <= panel$y1 + tol))
})

test_that("repel works under facets (previously an error)", {
  d <- data.frame(
    x = 1:6,
    y = 1:6,
    lab = letters[1:6],
    g = rep(c("a", "b"), 3)
  )
  sp <- vplot(d) |>
    mark_point(x = x, y = y) |>
    mark_text(x = x, y = y, label = lab, repel = TRUE) |>
    facet_wrap(~g)
  expect_no_error(sc <- vellum::as_vellum_scene(sp))
  # labels are named per panel, so both facet panels carry their own repel nodes
  labs <- grep("^repel:", vellum::node_names(sc), value = TRUE)
  panels <- unique(sub("^repel:([^:]+):.*$", "\\1", labs))
  expect_gte(length(panels), 2L)
})

test_that("repel works under coord_polar (previously an error)", {
  d <- data.frame(x = rep(2, 5), y = rep(3, 5), lab = paste0("p", 1:5))
  sp <- vplot(d, width = 6, height = 6) |>
    mark_point(x = x, y = y) |>
    mark_text(x = x, y = y, label = lab, repel = TRUE) |>
    coord_polar()
  expect_renders(sp)
})

test_that("repelled text and label marks render", {
  set.seed(1)
  d <- data.frame(x = rnorm(12), y = rnorm(12), lab = paste0("i", 1:12))
  expect_renders(
    vplot(d) |>
      mark_point(x = x, y = y) |>
      mark_text(x = x, y = y, label = lab, repel = TRUE)
  )
  expect_renders(
    vplot(d) |>
      mark_point(x = x, y = y) |>
      mark_label(x = x, y = y, label = lab, repel = TRUE)
  )
})

test_that("repel survives NA positions and labels", {
  d <- data.frame(
    x = c(1, 1.02, 1.04, NA, 2, 3),
    y = c(1, 1, 1, 2, NA, 3),
    lab = c("aaaa", "bbbb", NA, "dddd", "eeee", "ffff")
  )
  # Missing positions are removed (with a warning) when the layer resolves; a
  # missing label is dropped by the repel emitter itself.
  quiet <- function(expr) {
    withCallingHandlers(
      expr,
      warning = function(w) {
        if (grepl("missing values", conditionMessage(w))) {
          invokeRestart("muffleWarning")
        }
      }
    )
  }
  for (mk in c(mark_text, mark_label)) {
    p <- vplot(d) |>
      mark_point(x = x, y = y) |>
      mk(x = x, y = y, label = lab, repel = TRUE)
    f <- local_tempfile(fileext = ".png")
    expect_no_error(quiet(render_plot(p, f)))
    # the incomplete rows are dropped before emitting; the rest are placed
    b <- quiet(repel_boxes(p))
    expect_identical(nrow(b), 3L)
    expect_identical(overlapping_pairs(b), 0L)
  }
})

test_that("solved offsets are scattered onto the node by index", {
  sc <- vellum::vl_scene(width = 4, height = 3)
  sc <- vellum::draw(
    sc,
    vellum::text_grob(
      c("a", "b", "c"),
      vellum::vl_unit(c(10, 20, 30), "mm"),
      vellum::vl_unit(c(10, 20, 30), "mm"),
      name = "repel:p:1:0"
    )
  )
  # the solver reported elements 1 and 3 only (it skipped element 2)
  out <- .repel_move_node(
    sc,
    "repel:p:1:0",
    dx = c(1, 3),
    dy = c(-1, -3),
    present = vellum::node_names(sc),
    index = c(1L, 3L)
  )
  node <- vellum::get_node(out, "repel:p:1:0")
  expect_length(node@x, 3L)
  ref <- vellum::get_node(sc, "repel:p:1:0")
  expect_identical(format(node@x[2]), format(ref@x[2])) # untouched
  expect_false(identical(format(node@x[3]), format(ref@x[3])))
})

# A repelled node label's leader must not run over the node glyph to the
# vertex centre, or a single-colour pie looks as if it had a radial line. The
# leader stops at the glyph's rim (plus the 0.4 mm gap edges leave).

leader_graph <- function() {
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(5)
  igraph::V(g)$name <- c(
    "Aaaaaaaa",
    "Bbbbbbbbb",
    "Cccccccc",
    "Ddddddd",
    "Eeeeeeee"
  )
  igraph::V(g)$a <- c(1, 0, 2, 3, 1)
  igraph::V(g)$b <- c(0, 4, 1, 1, 1)
  vgraph(g, width = 3, height = 3) |> mark_edges()
}

# leaders (drawn at the scene root, outside any panel) and how far each one's
# start lies from the nearest vertex centre, in mm. The model gives a segment's
# bounding box, so its start is the box corner nearest a vertex.
leader_starts_mm <- function(p, centres) {
  s <- vellum::as_vellum_scene(p)
  m <- vellum::scene_model(s)$elements
  seg <- m[m$mark == "segment" & is.na(m$panel), ]
  px <- s@dpi / 25.4
  vapply(
    seq_len(nrow(seg)),
    function(i) {
      cx <- c(seg$x0[i], seg$x1[i])
      cy <- c(seg$y0[i], seg$y1[i])
      d <- outer(seq_len(nrow(centres)), 1:4, function(k, j) {
        sqrt(
          (centres$x[k] - cx[(j - 1) %% 2 + 1])^2 +
            (centres$y[k] - cy[(j - 1) %/% 2 + 1])^2
        )
      })
      min(d) / px
    },
    numeric(1)
  )
}

point_centres <- function(p) {
  m <- vellum::scene_model(vellum::as_vellum_scene(p))$elements
  pt <- m[m$mark == "point", ]
  data.frame(x = (pt$x0 + pt$x1) / 2, y = (pt$y0 + pt$y1) / 2)
}

test_that("a repelled label's leader stops at a node marker's rim", {
  p <- leader_graph() |>
    mark_nodes(size = 4) |>
    mark_node_text(repel = TRUE, size = 14)
  d <- leader_starts_mm(p, point_centres(p))
  expect_gt(length(d), 0L)
  expect_equal(d, rep(4.4, length(d)), tolerance = 1e-3)
})

test_that("a repelled label's leader stops at a node pie's rim", {
  # a tiny marker under each pie only to locate the vertices (the pie's fill
  # legend narrows the panel)
  p <- leader_graph() |>
    mark_node_pie(cols = c("a", "b"), size = 5) |>
    mark_nodes(size = 0.01) |>
    mark_node_text(repel = TRUE, size = 14)
  centres <- point_centres(p)
  d <- leader_starts_mm(p, centres)
  expect_gt(length(d), 0L)
  expect_equal(d, rep(5.4, length(d)), tolerance = 1e-3)
})

test_that("leaders of labels with no glyph under them still start at the anchor", {
  p <- leader_graph() |> mark_node_text(repel = TRUE, size = 14)
  ref <- leader_graph() |>
    mark_nodes(size = 0.001) |>
    mark_node_text(repel = TRUE, size = 14)
  d <- leader_starts_mm(p, point_centres(ref))
  expect_true(all(d < 0.01))
})

test_that("repelled labels keep the plot's provenance, at their moved boxes", {
  df <- data.frame(
    x = c(1, 1.02, 1.04, 3),
    y = c(1, 1, 1.01, 2),
    lab = c("aaa", "bbb", "ccc", "d")
  )
  base <- vplot(df) |> mark_point(x = x, y = y)
  # a tooltip keys the labels, so scene_model() lists each one's box
  p <- base |> mark_text(x = x, y = y, label = lab, tooltip = lab, repel = TRUE)
  prov <- plot_provenance(p)
  expect_setequal(vapply(prov, `[[`, "", "mark"), c("point", "text"))
  pe <- provenance_join(p, level = "element")
  tx <- pe[pe$mark == "text", ]
  expect_identical(tx$rows, as.list(1:4))
  # each label's box is where the repel moved it
  el <- vellum::scene_model(vellum::as_vellum_scene(p))$elements
  el <- el[el$id %in% tx$id, ]
  expect_equal(tx$x0, el$x0)
  expect_equal(tx$y0, el$y0)
  still <- base |> mark_text(x = x, y = y, label = lab, tooltip = lab)
  st <- provenance_join(still, level = "element")
  st <- st[st$mark == "text", ]
  expect_true(any(abs(tx$x - st$x) + abs(tx$y - st$y) > 1))
  # a host's click-to-source payload has both layers
  pay <- provenance_payload(inspect_source(p))
  expect_setequal(
    vapply(pay$elements, `[[`, "", "id"),
    vapply(prov, `[[`, "", "id")
  )
})

test_that("direct series labels keep the plot's provenance", {
  df <- data.frame(
    t = rep(1:5, 2),
    v = c(1:5, (1:5) + 0.1),
    s = rep(c("a", "b"), each = 5)
  )
  p <- vplot(df) |>
    mark_line(x = t, y = v, color = s) |>
    mark_series_label(x = t, y = v, color = s)
  marks <- vapply(plot_provenance(p), `[[`, "", "mark")
  expect_true("line" %in% marks)
  expect_gt(nrow(provenance_join(p)), 1L)
})
