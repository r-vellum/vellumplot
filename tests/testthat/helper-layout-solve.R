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

# The scene model's panel rows: `x0..y1` is the extent of a panel's
# elements, which reaches past the panel where a mark pokes out of its clip
# (a point on an edge facet panel); `px0..py1` is the panel viewport's box.

# The panel boxes (px) of every panel of scene `s` as drawn, by name: each
# panel's background, the largest filled rect inside its elements' extent in
# the scene model, or that extent where the panel draws none. In `x0..y1`,
# so tests that read the extent's columns read the drawn box instead. A
# panel's name is its scope (`cell-<k>-`, `inset-<j>-`) then
# `panel-<row>-<col>`; the per-panel legends' `legend-panel-<row>-<col>`
# viewports are not panels.
drawn_panels <- function(s) {
  pn <- scene_panels(s)
  is_panel <- grepl("^((cell|inset)-[0-9]+-)*panel-[0-9]+-[0-9]+$", pn$name)
  pn <- pn[is_panel, , drop = FALSE]
  nodes <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
  r <- nodes[nodes$kind == "rect" & nodes$has_fill, , drop = FALSE]
  for (j in seq_len(nrow(pn))) {
    hit <- r[
      r$x0 >= pn$x0[j] - 0.01 &
        r$x1 <= pn$x1[j] + 0.01 &
        r$y0 >= pn$y0[j] - 0.01 &
        r$y1 <= pn$y1[j] + 0.01,
      ,
      drop = FALSE
    ]
    if (nrow(hit)) {
      hit <- hit[which.max((hit$x1 - hit$x0) * (hit$y1 - hit$y0)), ]
      pn[j, c("x0", "x1", "y0", "y1")] <- hit[, c("x0", "x1", "y0", "y1")]
    }
  }
  pn[order(pn$name), , drop = FALSE]
}

# The edges (px) of the drawn panels `pn` (`drawn_panels()`) of composition
# cell `k`, first panel to last.
drawn_cell <- function(pn, k) {
  p <- pn[startsWith(pn$name, sprintf("cell-%d-panel-", k)), , drop = FALSE]
  c(l = min(p$x0), r = max(p$x1), t = min(p$y0), b = max(p$y1))
}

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
