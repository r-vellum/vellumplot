# Plots as pages of vellum's multi-page PDF and batch renders, through the
# as_vellum_pages() method.

p1 <- cars_pts()
p2 <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)

# The page tree's /Count is the number of pages.
pdf_page_count <- function(bytes) {
  for (n in 20:1) {
    if (length(grepRaw(sprintf("/Count %d/", n), bytes, fixed = TRUE))) {
      return(n)
    }
  }
  NA_integer_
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
  expect_equal(vapply(pages, function(p) p@labels$title, ""), c("4", "6", "8"))
  # data is filtered per page, facet dropped
  expect_equal(vapply(pages, function(p) nrow(p@data), 0L), c(11L, 7L, 14L))
  expect_true(all(vapply(pages, function(p) is.null(p@facet), logical(1))))
  expect_identical(pdf_page_count(vl_pdf_pages(faceted)), 3L)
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

test_that("the document functions are vellum's, under both names", {
  for (nm in c("vl_pdf_pages", "vl_render_all", "pdf_pages", "render_all")) {
    expect_identical(
      getExportedValue("vellumplot", nm),
      getExportedValue("vellum", nm)
    )
  }
})
