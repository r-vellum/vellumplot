# Bind a bare plot draw context (R/context.R) in a fresh compile context for
# the rest of the calling test (or function): its paint has default mark
# colours `geom` and text font `font`, its layout the panel size `panel_mm`.
# Returns the context.
local_draw_ctx <- function(
  geom = NULL,
  font = NULL,
  panel_mm = NULL,
  env = parent.frame()
) {
  ctx <- vellumplot:::.plot_ctx(vellumplot:::.compile_ctx())
  ctx$paint <- list(geom = geom, ground = NULL, font = font)
  vellumplot:::.ctx_set_panel_mm(ctx, panel_mm)
  old <- vellumplot:::.ctx_bind(ctx)
  withr::defer(vellumplot:::.ctx_bind(old), envir = env)
  ctx
}

# Bind a fresh compile context (R/context.R) for the rest of the calling test,
# with a text-metric memo (`memo = TRUE`) or without. Returns the context.
local_compile_ctx <- function(memo = TRUE, env = parent.frame()) {
  cc <- vellumplot:::.compile_ctx(memo = memo)
  old <- vellumplot:::.ctx_bind(cc)
  withr::defer(vellumplot:::.ctx_bind(old), envir = env)
  cc
}
