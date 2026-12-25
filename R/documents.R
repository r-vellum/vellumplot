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
# (unless one is already set). The pages are named after their cells. A layer
# with its own data keeps the rows its facet panel would draw
# (`.layer_panel_idx()`, `.graph_panel_edges()`): those matching the facet
# variables its data carries, all of them when it carries none (a reference
# line). Reuses the compiler's own facet-key logic, so wrap and grid facets
# split the same way. Each page trains its own scales.
.facet_split <- function(spec) {
  facet <- spec@facet
  data <- spec@data
  quos <- c(facet@rows, facet@cols)
  key <- .facet_key(quos, data)
  levs <- levels(key)
  own <- any(vapply(spec@layers, function(L) !is.null(L@data), NA))
  panels <- if (own) .facet_assign(spec)$panels
  pages <- lapply(levs, function(lev) {
    sub <- spec
    rows <- which(!is.na(key) & key == lev)
    sub@data <- data[rows, , drop = FALSE]
    # the facet panel holding the page's rows
    panel <- if (own && length(rows)) {
      Find(function(p) rows[1] %in% p$idx, panels)
    }
    if (!is.null(panel)) {
      for (i in seq_along(sub@layers)) {
        L <- sub@layers[[i]]
        if (is.null(L@data)) {
          next
        }
        idx <- .layer_panel_idx(facet, L@data, panel)
        idx <- .graph_panel_edges(spec, L, panel, idx)
        sub@layers[[i]]@data <- L@data[idx, , drop = FALSE]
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
