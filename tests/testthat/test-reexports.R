reexported <- c(
  vl_md = "md",
  vl_tex = "tex",
  vl_plotmath = "plotmath",
  vl_linear_gradient = "linear_gradient",
  vl_radial_gradient = "radial_gradient",
  vl_sketch = "sketch",
  vl_pdf_pages = "pdf_pages",
  vl_render_all = "render_all"
)

test_that("vellum's helpers are re-exported as vellum's own objects", {
  exports <- getNamespaceExports("vellumplot")
  for (new in names(reexported)) {
    expect_true(new %in% exports, label = new)
    expect_identical(
      getExportedValue("vellumplot", new),
      getExportedValue("vellum", new)
    )
  }
})

test_that("vellum's old helper names stay re-exported while vellum has them", {
  exports <- getNamespaceExports("vellumplot")
  for (old in reexported) {
    expect_true(old %in% exports, label = old)
    expect_identical(
      getExportedValue("vellumplot", old),
      getExportedValue("vellum", old)
    )
  }
})

test_that("an old helper name called from a script names its replacement", {
  rlang::local_options(lifecycle_verbosity = "warning")
  md_alias <- getExportedValue("vellumplot", "md")
  expect_warning(
    evalq(
      md_alias("**a**"),
      list2env(list(md_alias = md_alias), parent = globalenv())
    ),
    "vl_md"
  )
})

test_that("vellumplot's code calls no deprecated vellum alias", {
  # vellum's old names stay silent when another package calls them, so a
  # call left in R/ would go unnoticed until vellum removes the alias.
  src <- test_path("..", "..", "R")
  skip_if_not(dir.exists(src), "package sources are not available")
  old <- setdiff(
    getNamespaceExports("vellum"),
    c(
      grep("^(new_)?vl_", getNamespaceExports("vellum"), value = TRUE),
      "as_vellum",
      "as_vellum_pages",
      "as_vellum_scene"
    )
  )
  pattern <- paste0(
    "(?<![\\w.$@:'\"`])(",
    paste(old, collapse = "|"),
    ")\\(|",
    "vellum:::?(",
    paste(old, collapse = "|"),
    ")\\b"
  )
  hits <- character()
  for (f in list.files(src, pattern = "[.]R$", full.names = TRUE)) {
    lines <- readLines(f, warn = FALSE)
    code <- sub("#.*$", "", lines)
    bad <- grep(pattern, code, perl = TRUE)
    hits <- c(hits, sprintf("%s:%d: %s", basename(f), bad, trimws(lines[bad])))
  }
  expect_identical(hits, character())
})
