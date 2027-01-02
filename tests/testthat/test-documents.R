# Plots as pages of vellum's multi-page PDF and batch renders, through the
# as_vellum_pages() method.

p1 <- cars_pts()
p2 <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)

# The number of page objects in a PDF (`/Type /Page`, not the `/Pages` tree).
pdf_page_count <- function(bytes) {
  text <- rawToChar(bytes[bytes != 0 & bytes < 128])
  sum(gregexpr("/Type\\s*/Page(?![A-Za-z])", text, perl = TRUE)[[1]] > 0)
}

# ---- vl_pdf_pages ----------------------------------------------------------

test_that("vl_pdf_pages() writes a multi-page PDF from a list of plots", {
  f <- withr::local_tempfile(fileext = ".pdf")
  expect_identical(vl_pdf_pages(list(p1, p2), f), f)
  expect_gt(file.info(f)$size, 0)
  raw <- readBin(f, "raw", 5L)
  expect_identical(rawToChar(raw), "%PDF-") # a real PDF
})

test_that("a faceted plot splits into one page per facet cell", {
  faceted <- cars_pts() |> facet_wrap(~cyl)
  pages <- vellum::as_vellum_pages(faceted)
  expect_length(pages, 3L) # cyl 4/6/8
  expect_equal(
    unname(vapply(pages, function(p) p@labels$title, "")),
    c("4", "6", "8")
  )
  # data is filtered per page, facet dropped
  expect_equal(
    unname(vapply(pages, function(p) nrow(p@data), 0L)),
    c(11L, 7L, 14L)
  )
  expect_true(all(vapply(pages, function(p) is.null(p@facet), logical(1))))
  expect_identical(pdf_page_count(vl_pdf_pages(faceted)), 3L)
})

test_that("facet pages filter a layer's own data by the facet variables", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_point(x = wt, y = mpg, color = "red", data = ~ subset(.x, cyl == 4)) |>
    mark_rule(yintercept = 20, data = data.frame(z = 1)) |>
    facet_wrap(~gear)
  pages <- vellum::as_vellum_pages(p)
  expect_named(pages, c("3", "4", "5"))
  # the four-cylinder cars of each gear, as the facet panels draw them
  expect_equal(
    unname(vapply(pages, function(q) nrow(q@layers[[2]]@data), 0L)),
    c(1L, 8L, 2L)
  )
  # a layer without the facet variable is drawn on every page
  expect_equal(
    unname(vapply(pages, function(q) nrow(q@layers[[3]]@data), 0L)),
    c(1L, 1L, 1L)
  )
  d <- withr::local_tempdir()
  vl_render_all(p, d, workers = 1L)
  expect_true(all(file.exists(file.path(d, c("3.png", "4.png", "5.png")))))
})

test_that("facet pages keep a layer's rows as its facet panels do", {
  # a layer carrying one of a grid's two variables is split by that one
  own <- data.frame(am = c(0, 1, 1), wt = 2:4, mpg = 20:22)
  grid <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_point(x = wt, y = mpg, data = own) |>
    facet_grid(am ~ gear)
  pages <- vellum::as_vellum_pages(grid)
  expect_named(pages, c("0, 3", "0, 4", "1, 4", "1, 5"))
  expect_equal(
    unname(vapply(pages, function(q) nrow(q@layers[[2]]@data), 0L)),
    c(1L, 1L, 2L, 2L)
  )
  # a variable outside the data, named like a facet variable, filters nothing
  gear <- c(3, 4)
  rule <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_rule(yintercept = 20, data = data.frame(z = 1:5)) |>
    facet_wrap(~gear)
  expect_equal(
    unname(vapply(
      vellum::as_vellum_pages(rule),
      function(q) nrow(q@layers[[2]]@data),
      0L
    )),
    c(5L, 5L, 5L)
  )
})

test_that("a facet cell that only a layer's data reaches is a page", {
  extra <- data.frame(gear = 6, wt = 3, mpg = 25)
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_point(x = wt, y = mpg, color = "red", data = extra) |>
    facet_wrap(~gear)
  # the faceted plot draws a panel for gear 6
  expect_length(.facet_assign(p)$panels, 4L)
  pages <- vellum::as_vellum_pages(p)
  expect_named(pages, c("3", "4", "5", "6"))
  expect_equal(
    unname(vapply(pages, function(q) nrow(q@data), 0L)),
    c(15L, 12L, 5L, 0L)
  )
  expect_equal(
    unname(vapply(pages, function(q) nrow(q@layers[[2]]@data), 0L)),
    c(0L, 0L, 0L, 1L)
  )
  expect_identical(pages[["6"]]@labels$title, "6")
  d <- withr::local_tempdir()
  vl_render_all(p, d, workers = 1L)
  expect_true(all(file.exists(file.path(d, paste0(3:6, ".png")))))
})

test_that("a grid cell empty in every layer is no page", {
  # no car has am = 0 and gear = 5, or am = 1 and gear = 3; the faceted plot
  # draws those cells empty, and a reference line without the facet
  # variables reaches every cell without making one a page
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_rule(yintercept = 20, data = data.frame(z = 1)) |>
    facet_grid(am ~ gear)
  expect_length(.facet_assign(p)$panels, 6L)
  pages <- vellum::as_vellum_pages(p)
  expect_named(pages, c("0, 3", "0, 4", "1, 4", "1, 5"))
  # a layer's own row in an otherwise empty cell makes it a page
  q <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_point(
      x = wt,
      y = mpg,
      data = data.frame(am = 0, gear = 5, wt = 3, mpg = 20)
    ) |>
    facet_grid(am ~ gear)
  expect_named(
    vellum::as_vellum_pages(q),
    c("0, 3", "0, 4", "0, 5", "1, 4", "1, 5")
  )
})

test_that("the facet pages of a graph keep only each page's own edges", {
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(6)
  igraph::V(g)$name <- paste0("v", 1:6)
  igraph::V(g)$grp <- rep(c("a", "b"), each = 3)
  p <- vgraph(g) |> mark_edges() |> mark_nodes() |> facet_wrap(~grp)
  segs <- vapply(
    vellum::as_vellum_pages(p),
    function(q) {
      el <- vellum::vl_scene_model(vellum::as_vellum_scene(q))$elements
      sum(el$mark == "segment")
    },
    0L
  )
  # v3-v4 and v6-v1 cross the two groups, as on the faceted panels
  expect_equal(unname(segs), c(2L, 2L))
})

test_that("an unfaceted plot is one page, and a faceted plot in a list too", {
  expect_identical(vellum::as_vellum_pages(p1), list(p1))
  faceted <- cars_pts() |> facet_wrap(~cyl)
  expect_identical(pdf_page_count(vl_pdf_pages(p1)), 1L)
  expect_identical(pdf_page_count(vl_pdf_pages(list(faceted, p2))), 2L)
})

test_that("plots and vellum scenes share one document", {
  sc <- vellum::vl_scene(3, 2, dpi = 72)
  expect_identical(pdf_page_count(vl_pdf_pages(list(p1, sc))), 2L)
})

# ---- vl_render_all ---------------------------------------------------------

test_that("vl_render_all() writes one file per plot", {
  d <- withr::local_tempdir()
  paths <- c(file.path(d, "a.png"), file.path(d, "b.png"))
  vl_render_all(list(p1, p2), paths, workers = 1L)
  expect_true(all(file.exists(paths)))
  expect_true(all(file.info(paths)$size > 0))
})

test_that("vl_render_all() accepts a named list + a directory shortcut", {
  d <- withr::local_tempdir()
  vl_render_all(list(scatter = p1, hist = p2), d, workers = 1L)
  expect_true(file.exists(file.path(d, "scatter.png")))
  expect_true(file.exists(file.path(d, "hist.png")))
})

test_that("vl_render_all() output is byte-identical to render_plot() per plot", {
  d <- withr::local_tempdir()
  batch <- file.path(d, "batch.png")
  one <- file.path(d, "one.png")
  vl_render_all(list(p1), batch, workers = 1L)
  render_plot(p1, one)
  expect_identical(
    readBin(batch, "raw", file.info(batch)$size),
    readBin(one, "raw", file.info(one)$size)
  )
})

test_that("vl_render_all() writes a faceted plot as one file per facet cell", {
  d <- withr::local_tempdir()
  paths <- file.path(d, paste0("cyl", c(4, 6, 8), ".png"))
  vl_render_all(cars_pts() |> facet_wrap(~cyl), paths, workers = 1L)
  expect_true(all(file.exists(paths)))
})

test_that("facet pages are named after their cells, so a directory takes them", {
  faceted <- cars_pts() |> facet_wrap(~cyl)
  expect_named(vellum::as_vellum_pages(faceted), c("4", "6", "8"))
  d <- withr::local_tempdir()
  vl_render_all(faceted, d, workers = 1L)
  expect_true(all(file.exists(file.path(d, c("4.png", "6.png", "8.png")))))
  odd <- vplot(data.frame(x = 1:2, y = 1:2, g = c("a/b", "c:d"))) |>
    mark_point(x = x, y = y) |>
    facet_wrap(~g)
  expect_named(vellum::as_vellum_pages(odd), c("a_b", "c_d"))
})

test_that("facet pages with colliding or empty labels each get their own file", {
  d <- data.frame(
    x = 1:10,
    y = 1:10,
    g = c("a/b", "a/b", "a_b", "a_b", "", "", "A", "A", "a", "a")
  )
  p <- vplot(d) |> mark_point(x = x, y = y) |> facet_wrap(~g)
  pages <- vellum::as_vellum_pages(p)
  expect_length(pages, 5L)
  # unique even on a case-insensitive file system
  expect_false(anyDuplicated(tolower(names(pages))) > 0L)
  expect_true(all(nzchar(names(pages))))
  expect_setequal(
    tolower(names(pages)),
    c("panel-1", "a_b", "a_b-1", "a", "a-1")
  )
  expect_true(all(c("a_b", "a_b-1") %in% names(pages)))
  expect_true(any(c("A", "A-1") %in% names(pages)))
  dir <- withr::local_tempdir()
  paths <- vl_render_all(p, dir, workers = 1L)
  expect_false(anyDuplicated(tolower(paths)) > 0L)
  expect_length(list.files(dir), 5L)
  expect_setequal(basename(paths), list.files(dir))
})

test_that("the document functions are vellum's, under both names", {
  for (nm in c("vl_pdf_pages", "vl_render_all", "pdf_pages", "render_all")) {
    expect_identical(
      getExportedValue("vellumplot", nm),
      getExportedValue("vellum", nm)
    )
  }
})
