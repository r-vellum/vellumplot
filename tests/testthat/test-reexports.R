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
  exports <- getNamespaceExports("vellum")
  old <- setdiff(
    exports,
    c(
      grep("^(new_)?vl_", exports, value = TRUE),
      "as_vellum",
      "as_vellum_pages",
      "as_vellum_scene"
    )
  )
  hits <- character()
  for (f in list.files(src, pattern = "[.]R$", full.names = TRUE)) {
    # The parser's tokens leave out comments and strings, wherever a `#` is.
    pd <- utils::getParseData(parse(f, keep.source = TRUE))
    pd <- pd[pd$terminal, ]
    pd <- pd[order(pd$line1, pd$col1), ]
    prev <- c("", pd$token[-nrow(pd)])
    prev_pkg <- c("", "", pd$text[seq_len(max(nrow(pd) - 2L, 0L))])
    # a bare call (`draw(...)`), or vellum's alias by its namespace
    # (`vellum::draw(...)`, `vellum::style` as a value); not `x$draw()` or
    # another package's function of the same name
    bare <- pd$token == "SYMBOL_FUNCTION_CALL" &
      !prev %in% c("'$'", "'@'", "NS_GET", "NS_GET_INT")
    ns <- pd$token %in%
      c("SYMBOL_FUNCTION_CALL", "SYMBOL") &
      prev %in% c("NS_GET", "NS_GET_INT") &
      prev_pkg == "vellum"
    bad <- pd$text %in% old & (bare | ns)
    hits <- c(
      hits,
      sprintf("%s:%d: %s", basename(f), pd$line1[bad], pd$text[bad])
    )
  }
  expect_identical(hits, character())
})
