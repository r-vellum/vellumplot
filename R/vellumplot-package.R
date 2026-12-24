#' @keywords internal
"_PACKAGE"

#' @importFrom rlang enquos eval_tidy quo_is_null quo_get_expr `%||%`
#' @importFrom vellum vl_scene vl_push vl_pop vl_draw vl_viewport vl_grid_layout
#' @importFrom vellum vl_unit vl_gpar vl_points_grob vl_lines_grob
#' @importFrom vellum vl_segments_grob vl_rect_grob vl_text_grob vl_grob_width
#' @importFrom vellum vl_grob_height vl_render as_vellum_scene
NULL

# Names that appear only inside data-masked / after_stat() expressions
# (mark_bin2d/mark_hex default `fill = after_stat(count)`, annotate()'s inline
# `width`/`height`), so R CMD check cannot see them bound.
utils::globalVariables(c(
  "count",
  "width",
  "height",
  # vsparkline() maps its internal index / value columns via NSE
  ".i",
  ".v",
  # network marks read igraph node/edge columns via NSE
  "x",
  "y",
  "xend",
  "yend",
  "name",
  "level",
  # vdendrogram() maps these dendrogram node/edge columns via NSE
  "label",
  "cluster",
  # per-row radial label offsets attached by mark_node_text(dist=)
  ".node_nudge_x",
  ".node_nudge_y"
))
