# The polar wedges a plot draws: one row per sector, its angles (radians)
# and its inner and outer radii (panel-native), in drawing order.
polar_sectors <- function(p) {
  s <- vellum::vl_as_scene_spec(vellum::as_vellum_scene(p))
  val <- function(x) if (is.list(x) && !is.null(x$v)) x$v else x
  num <- function(x) {
    unlist(val(if (is.list(x) && !is.null(x$value)) x$value else x))
  }
  out <- list()
  walk <- function(node) {
    if (identical(node$class, "grob_sector")) {
      out[[length(out) + 1L]] <<- data.frame(
        theta0 = num(node$theta0),
        theta1 = num(node$theta1),
        r0 = num(node$r0),
        r1 = num(node$r1)
      )
    }
    for (ch in node) {
      if (is.list(ch)) walk(ch)
    }
  }
  walk(s$root)
  do.call(rbind, out)
}
