# Helpers for the layout-solve tests (test-layout-solve*.R): compile a scene
# while collecting its warnings, and read back what was drawn.

# Evaluate `expr`, muffling and collecting its warnings.
layout_warnings <- function(expr) {
  msg <- character()
  val <- withCallingHandlers(
    expr,
    warning = function(w) {
      msg <<- c(msg, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  list(value = val, warnings = msg)
}

# Compile `x` to a scene; its warnings ride along as attribute "warnings".
layout_scene <- function(x) {
  r <- layout_warnings(suppressMessages(vellum::as_vellum_scene(x)))
  attr(r$value, "warnings") <- r$warnings
  r$value
}

scene_warnings <- function(s) attr(s, "warnings")

# The drawn text of a scene with its page box (px): vellum's resolved nodes.
drawn_text <- function(s) {
  nodes <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
  tx <- nodes[nodes$kind == "text", , drop = FALSE]
  tx[!is.na(tx$label) & nzchar(tx$label), , drop = FALSE]
}

scene_panels <- function(s) vellum::vl_scene_model(s)$panels

scene_panel <- function(s, name) {
  pn <- scene_panels(s)
  pn[pn$name == name, , drop = FALSE]
}

# Labels of the text drawn past a `w` x `h` inch page (px; 96 px to the inch).
off_page <- function(s, w, h) {
  tx <- drawn_text(s)
  tx$label[tx$x0 < -1 | tx$y0 < -1 | tx$x1 > w * 96 + 1 | tx$y1 > h * 96 + 1]
}

px_mm <- function(px) px / 96 * 25.4

# The solved plan of plot `p` on `page` (or on `box`), in a fresh compile
# context.
solved_plan <- function(
  p,
  page = NULL,
  scope = vellumplot:::.scope_root(),
  box = NULL
) {
  ctx <- vellumplot:::.compile_ctx()
  old <- vellumplot:::.ctx_bind(ctx)
  on.exit(vellumplot:::.ctx_bind(old))
  b <- vellumplot:::.plan_build(p, scope = scope, ctx = ctx)
  vellumplot:::.plan_solve(b, page = page, box = box)
}

# mtcars points coloured by a factor of cyl (a three-key legend).
cars_by_cyl <- function() {
  vplot(transform(mtcars, cyl_f = factor(cyl))) |>
    mark_point(x = wt, y = mpg, color = cyl_f)
}
