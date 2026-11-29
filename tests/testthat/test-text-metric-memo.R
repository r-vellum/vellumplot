# The per-compile text-metric memo (VP-219): the spacer solve re-measures the
# same labels many times per compile, so plain-string widths/heights and tick
# label boxes are cached for the compile -- and only for the compile.

memo_ctx <- function() vellumplot:::.mark_ctx

test_that("memoised text metrics equal direct measurement", {
  ctx <- memo_ctx()
  rt <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())
  el <- rt[["axis.text.x"]]
  labs <- c("alpha", NA, "NA", "", "Wide WWW label", "alpha", "a\nb")
  ctx$text_memo <- NULL
  w0 <- vellumplot:::.el_strwidth(labs, el, features = vellumplot:::.TNUM)
  h0 <- vellumplot:::.el_strheight(labs, el)
  ctx$text_memo <- new.env(parent = emptyenv())
  on.exit(ctx$text_memo <- NULL, add = TRUE)
  # first call fills the memo, the second reads it back
  for (k in 1:2) {
    expect_identical(
      vellumplot:::.el_strwidth(labs, el, features = vellumplot:::.TNUM),
      w0
    )
    expect_identical(vellumplot:::.el_strheight(labs, el), h0)
  }
  # a missing label is never cached (its key would read as the string "NA")
  keys <- ls(ctx$text_memo, all.names = TRUE)
  expect_length(keys, 2L * length(unique(labs[!is.na(labs)])))
  # a different font, size or feature set is its own entry
  bold <- element_text(face = "bold", size = 9)
  expect_identical(
    vellumplot:::.el_strwidth("Wide WWW label", bold),
    {
      ctx$text_memo <- NULL
      w <- vellumplot:::.el_strwidth("Wide WWW label", bold)
      ctx$text_memo <- new.env(parent = emptyenv())
      w
    }
  )
})

test_that("the memo lives only for the compile", {
  ctx <- memo_ctx()
  p <- vplot(mtcars, width = 4, height = 3) |> mark_point(x = wt, y = mpg)
  seen <- NULL
  orig <- vellumplot:::.el_text_metric
  local_mocked_bindings(
    .el_text_metric = function(...) {
      seen <<- c(seen, is.environment(ctx$text_memo))
      orig(...)
    }
  )
  vellum::as_vellum_scene(p)
  # active while compiling, closed afterwards
  expect_true(length(seen) > 0L && all(seen))
  expect_null(ctx$text_memo)
  # a composition and a table close it too
  vellum::as_vellum_scene(hconcat(p, p))
  expect_null(ctx$text_memo)
  vellum::as_vellum_scene(vtable(data.frame(a = c("x", "y"))))
  expect_null(ctx$text_memo)
  # ... and so does a compile that fails
  bad <- vplot(mtcars, width = 4, height = 3) |> mark_point(x = wt, y = nope)
  expect_error(vellum::as_vellum_scene(bad))
  expect_null(ctx$text_memo)
})

test_that("a theme font change between compiles is measured anew", {
  p <- vplot(mtcars, width = 4, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(
      breaks = 2:5,
      labels = c("A long label one", "Another long label", "Third", "End W")
    )
  svg <- function(x) vellum::scene_svg(vellum::as_vellum_scene(x))
  a <- svg(p)
  serif <- svg(theme(p, text = element_text(family = "serif", face = "bold")))
  expect_false(identical(a, serif))
  expect_identical(svg(p), a)
})
