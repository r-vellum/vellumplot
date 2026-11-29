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

test_that("a label too long for a variable name is memoised by its hash", {
  ctx <- memo_ctx()
  long <- strrep("word ", 2100) # > 10,000 bytes
  cjk <- strrep("日本語", 1200)
  el <- element_text(size = 9)
  ctx$text_memo <- NULL
  w0 <- vellumplot:::.el_strwidth(c(long, cjk, "short"), el)
  ctx$text_memo <- new.env(parent = emptyenv())
  on.exit(ctx$text_memo <- NULL, add = TRUE)
  for (k in 1:2) {
    expect_identical(vellumplot:::.el_strwidth(c(long, cjk, "short"), el), w0)
  }
  expect_length(ls(ctx$text_memo, all.names = TRUE), 3L)
  p <- vplot(
    data.frame(x = 1:2, y = 1:2, g = c("a", long)),
    width = 5,
    height = 4
  ) |>
    mark_point(x = x, y = y, colour = g)
  ctx$text_memo <- NULL
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that("a font re-registered between compiles is measured anew", {
  skip_on_cran()
  serif <- systemfonts::match_fonts("serif")$path
  mono <- systemfonts::match_fonts("mono")$path
  skip_if(identical(serif, mono), "serif and mono resolve to one file")
  on.exit(systemfonts::clear_registry(), add = TRUE)
  p <- vplot(mtcars, width = 4, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(
      breaks = 2:5,
      labels = c("A long label one", "Another long label", "Third", "End W")
    ) |>
    theme(text = element_text(family = "ProbeFam"))
  svg <- function(x) vellum::scene_svg(vellum::as_vellum_scene(x))
  systemfonts::clear_registry()
  systemfonts::register_font("ProbeFam", plain = serif)
  a <- svg(p)
  systemfonts::clear_registry()
  systemfonts::register_font("ProbeFam", plain = mono)
  b <- svg(p)
  expect_false(identical(a, b))
})

test_that("tick label boxes are keyed on every element property", {
  ctx <- memo_ctx()
  rt <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())
  el <- rt[["axis.text.x"]]
  lab <- "Alpha beta gamma\ndelta epsilon"
  direct <- function(e, wrap) {
    ctx$text_memo <- NULL
    vellumplot:::.tick_label_box(lab, e, wrap)
  }
  tall <- vellumplot:::.merge_element(el, element_text(lineheight = 2))
  turned <- vellumplot:::.merge_element(el, element_text(angle = 45))
  cases <- list(
    list(el, NA_real_),
    list(el, 15),
    list(el, 30),
    list(tall, 15),
    list(turned, 15)
  )
  want <- lapply(cases, function(cs) direct(cs[[1]], cs[[2]]))
  ctx$text_memo <- new.env(parent = emptyenv())
  on.exit(ctx$text_memo <- NULL, add = TRUE)
  for (k in 1:2) {
    got <- lapply(
      cases,
      function(cs) vellumplot:::.tick_label_box(lab, cs[[1]], cs[[2]])
    )
    expect_identical(got, want)
  }
  keys <- ls(ctx$text_memo, all.names = TRUE)
  expect_length(grep("^tick", keys), length(cases))
  # the wrap width does change the box
  expect_false(identical(want[[1]], want[[2]]))
})

test_that("the memo is closed after an animation render", {
  ctx <- memo_ctx()
  d <- data.frame(
    s = rep(c("A", "B"), each = 3),
    x = c(1, 2, 3, 3, 2, 1),
    y = 1:3
  )
  a <- vplot(d, width = 3, height = 2, dpi = 50) |>
    mark_point(x = x, y = y) |>
    transition_states(s, wrap = FALSE, state_length = 0)
  a <- suppressWarnings(animate(a, nframes = 3))
  expect_null(ctx$text_memo)
})
