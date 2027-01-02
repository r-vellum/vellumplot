#' @include seam.R compile-facet.R
NULL

# vellum's vl_pdf_pages() and vl_render_all() split a single object they are
# given into pages through as_vellum_pages(). A faceted plot becomes one page
# per facet cell; any other plot is one page. The pages stay plots, so where
# vl_render_all() forks its workers each is compiled on its worker. Facet
# pages are named after their cell's label, so vl_render_all(plot, dir)
# writes one file per cell; characters a file name cannot hold become "_",
# an empty label becomes "panel-<k>" and names repeated (ignoring case) get
# "-1", "-2".
#' @rawNamespace S3method(vellum::as_vellum_pages, "vellumplot::PlotSpec", .plot_pages)
.plot_pages <- function(x, ...) {
  if (is.null(x@facet)) {
    return(list(x))
  }
  pages <- .facet_split(x)
  nms <- gsub('[/\\\\:*?"<>|]', "_", names(pages))
  # An empty name is no file name, and two labels may sanitise to the same
  # one, or differ only in case, which a case-insensitive file system (macOS,
  # Windows) takes for one file; each page needs its own file, so it gets a
  # positional name or a numbered suffix.
  blank <- is.na(nms) | !nzchar(nms)
  nms[blank] <- paste0("panel-", which(blank))
  lower <- tolower(nms)
  keys <- make.unique(lower, sep = "-")
  moved <- keys != lower
  nms[moved] <- paste0(
    nms[moved],
    substring(keys[moved], nchar(lower[moved]) + 1L)
  )
  names(pages) <- nms
  pages
}

# Split a faceted PlotSpec into one plot per facet panel: the facet is
# removed, the plot data filtered to that panel's rows, and the panel's label
# used as the title (unless one is already set). The pages are the panels
# the faceted plot draws (`.facet_assign()`) that hold data in at least one
# layer, named after their labels: a cell that only a layer's own data
# reaches is a page, an empty cell of a grid is not. A layer with its own
# data keeps the rows its facet panel would draw (`.layer_panel_idx()`,
# `.graph_panel_edges()`): those matching the facet variables its data
# carries, all of them when it carries none (a reference line). Only a layer
# whose data carries every facet variable places rows in one cell, so only
# its rows (or the plot data's) make a cell a page; a layer repeated across
# cells is drawn on the pages but makes none. Each page trains its own scales.
.facet_split <- function(spec) {
  facet <- spec@facet
  data <- spec@data
  facet_vars <- unique(unlist(lapply(c(facet@rows, facet@cols), .quo_vars)))
  panels <- .facet_assign(spec)$panels
  labels <- vapply(
    panels,
    function(panel) {
      lv <- unlist(panel$lvl, use.names = FALSE)
      paste(lv[nzchar(lv)], collapse = ", ")
    },
    ""
  )
  pages <- lapply(seq_along(panels), function(k) {
    panel <- panels[[k]]
    sub <- spec
    sub@data <- data[panel$idx, , drop = FALSE]
    held <- length(panel$idx) > 0L
    for (i in seq_along(sub@layers)) {
      L <- sub@layers[[i]]
      if (is.null(L@data)) {
        next
      }
      idx <- .layer_panel_idx(facet, L@data, panel)
      idx <- .graph_panel_edges(spec, L, panel, idx)
      sub@layers[[i]]@data <- L@data[idx, , drop = FALSE]
      held <- held || (length(idx) > 0L && all(facet_vars %in% names(L@data)))
    }
    if (!held) {
      return(NULL)
    }
    sub@facet <- NULL
    if (is.null(sub@labels$title) && is.null(sub@labels$subtitle)) {
      sub@labels <- c(sub@labels, list(title = labels[[k]]))
    }
    sub
  })
  keep <- !vapply(pages, is.null, NA)
  stats::setNames(pages[keep], labels[keep])
}
