#' @include seam.R compile-facet.R
NULL

# vellum's vl_pdf_pages() and vl_render_all() split a single object they are
# given into pages through as_vellum_pages(). A faceted plot becomes one page
# per facet cell; any other plot is one page. The pages stay plots, so where
# vl_render_all() forks its workers each is compiled on its worker. Facet
# pages are named after their cell's label, so vl_render_all(plot, dir)
# writes one file per cell; characters a file name cannot hold become "_".
#' @rawNamespace S3method(vellum::as_vellum_pages, "vellumplot::PlotSpec", .plot_pages)
.plot_pages <- function(x, ...) {
  if (is.null(x@facet)) {
    return(list(x))
  }
  pages <- .facet_split(x)
  names(pages) <- gsub('[/\\\\:*?"<>|]', "_", names(pages))
  pages
}

# Split a faceted PlotSpec into one plot per facet cell: the facet is removed,
# the plot data filtered to that cell, and the cell's label used as the title
# (unless one is already set). A layer with its own data is filtered to the
# cell too when its data carries the facet variables, as the facet panels
# take its rows; one without them (a reference line) is drawn on every page. The pages are named after their cells. Reuses
# the compiler's own facet-key logic, so wrap and grid facets split the same
# way. Each page trains its own scales.
.facet_split <- function(spec) {
  facet <- spec@facet
  data <- spec@data
  quos <- c(facet@rows, facet@cols)
  key <- .facet_key(quos, data)
  levs <- levels(key)
  layer_keys <- lapply(spec@layers, function(L) {
    if (is.data.frame(L@data)) {
      tryCatch(as.character(.facet_key(quos, L@data)), error = function(e) NULL)
    }
  })
  pages <- lapply(levs, function(lev) {
    sub <- spec
    sub@data <- data[!is.na(key) & key == lev, , drop = FALSE]
    for (i in seq_along(sub@layers)) {
      lk <- layer_keys[[i]]
      if (!is.null(lk)) {
        sub@layers[[i]]@data <- sub@layers[[i]]@data[
          which(lk == lev),
          ,
          drop = FALSE
        ]
      }
    }
    sub@facet <- NULL
    if (is.null(sub@labels$title) && is.null(sub@labels$subtitle)) {
      sub@labels <- c(sub@labels, list(title = as.character(lev)))
    }
    sub
  })
  stats::setNames(pages, levs)
}
