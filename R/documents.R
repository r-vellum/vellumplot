#' @include seam.R compile-facet.R
NULL

# vellum's vl_pdf_pages() and vl_render_all() split a single object they are
# given into pages through as_vellum_pages(). A faceted plot becomes one page
# per facet cell; any other plot is one page. The pages stay plots, so
# vl_render_all() compiles each on its worker.
#' @rawNamespace S3method(vellum::as_vellum_pages, "vellumplot::PlotSpec", .plot_pages)
.plot_pages <- function(x, ...) {
  if (is.null(x@facet)) {
    return(list(x))
  }
  .facet_split(x)
}

# Split a faceted PlotSpec into one plot per facet cell: the facet is removed,
# the plot data filtered to that cell, and the cell's label used as the title
# (unless one is already set). Reuses the compiler's own facet-key logic, so wrap
# and grid facets split the same way. Each page trains its own scales.
.facet_split <- function(spec) {
  facet <- spec@facet
  data <- spec@data
  quos <- c(facet@rows, facet@cols)
  key <- .facet_key(quos, data)
  levs <- levels(key)
  lapply(levs, function(lev) {
    sub <- spec
    sub@data <- data[!is.na(key) & key == lev, , drop = FALSE]
    sub@facet <- NULL
    if (is.null(sub@labels$title) && is.null(sub@labels$subtitle)) {
      sub@labels <- c(sub@labels, list(title = as.character(lev)))
    }
    sub
  })
}
