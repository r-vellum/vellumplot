# The per-compile text-metric memo (VP-219): the spacer solve re-measures the
# same labels many times per compile, so plain-string widths/heights and tick
# label boxes are cached for the compile -- and only for the compile.

# Measured with no memo: outside any compile.
unmemoised <- function(code) {
  local_compile_ctx(memo = FALSE)
  code
}

test_that("memoised text metrics equal direct measurement", {
  rt <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())
  el <- rt[["axis.text.x"]]
  labs <- c("alpha", NA, "NA", "", "Wide WWW label", "alpha", "a\nb")
  w0 <- vellumplot:::.el_strwidth(labs, el, features = vellumplot:::.TNUM)
  h0 <- vellumplot:::.el_strheight(labs, el)
  memo <- vellumplot:::.ctx_memo(local_compile_ctx())
  # first call fills the memo, the second reads it back
  for (k in 1:2) {
    expect_identical(
      vellumplot:::.el_strwidth(labs, el, features = vellumplot:::.TNUM),
      w0
    )
    expect_identical(vellumplot:::.el_strheight(labs, el), h0)
  }
  # a missing label is never cached (its key would read as the string "NA")
  keys <- ls(memo, all.names = TRUE)
  expect_length(keys, 2L * length(unique(labs[!is.na(labs)])))
  # a different font, size or feature set is its own entry
  bold <- element_text(face = "bold", size = 9)
  expect_identical(
    vellumplot:::.el_strwidth("Wide WWW label", bold),
    unmemoised(vellumplot:::.el_strwidth("Wide WWW label", bold))
  )
})

test_that("the memo lives only for the compile", {
  p <- vplot(mtcars, width = 4, height = 3) |> mark_point(x = wt, y = mpg)
  seen <- NULL
  orig <- vellumplot:::.el_text_metric
  local_mocked_bindings(
    .el_text_metric = function(...) {
      seen <<- c(seen, is.environment(vellumplot:::.ctx_memo()))
      orig(...)
    }
  )
  vellum::as_vellum_scene(p)
  # active while compiling, gone afterwards (with the compile's context)
  expect_true(length(seen) > 0L && all(seen))
  expect_null(vellumplot:::.ctx_memo())
  # a composition and a table drop it too
  vellum::as_vellum_scene(hconcat(p, p))
  expect_null(vellumplot:::.ctx_memo())
  vellum::as_vellum_scene(vtable(data.frame(a = c("x", "y"))))
  expect_null(vellumplot:::.ctx_memo())
  # ... and so does a compile that fails
  bad <- vplot(mtcars, width = 4, height = 3) |> mark_point(x = wt, y = nope)
  expect_error(vellum::as_vellum_scene(bad))
  expect_null(vellumplot:::.ctx_memo())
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
  long <- strrep("word ", 2100) # > 10,000 bytes
  cjk <- strrep("日本語", 1200)
  el <- element_text(size = 9)
  w0 <- vellumplot:::.el_strwidth(c(long, cjk, "short"), el)
  local({
    memo <- vellumplot:::.ctx_memo(local_compile_ctx())
    for (k in 1:2) {
      expect_identical(
        vellumplot:::.el_strwidth(c(long, cjk, "short"), el),
        w0
      )
    }
    expect_length(ls(memo, all.names = TRUE), 3L)
  })
  p <- vplot(
    data.frame(x = 1:2, y = 1:2, g = c("a", long)),
    width = 5,
    height = 4
  ) |>
    mark_point(x = x, y = y, colour = g)
  # (its legend leaves the panel no width: the plot drops it, VP-239)
  expect_warning(vellum::as_vellum_scene(p), "Not enough width")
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
  rt <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())
  el <- rt[["axis.text.x"]]
  lab <- "Alpha beta gamma\ndelta epsilon"
  direct <- function(e, wrap) {
    unmemoised(vellumplot:::.tick_label_box(lab, e, wrap))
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
  memo <- vellumplot:::.ctx_memo(local_compile_ctx())
  for (k in 1:2) {
    got <- lapply(
      cases,
      function(cs) vellumplot:::.tick_label_box(lab, cs[[1]], cs[[2]])
    )
    expect_identical(got, want)
  }
  keys <- ls(memo, all.names = TRUE)
  expect_length(grep("^tick", keys), length(cases))
  # the wrap width does change the box
  expect_false(identical(want[[1]], want[[2]]))
})

test_that("the memo is closed after an animation render", {
  d <- data.frame(
    s = rep(c("A", "B"), each = 3),
    x = c(1, 2, 3, 3, 2, 1),
    y = 1:3
  )
  a <- vplot(d, width = 3, height = 2, dpi = 50) |>
    mark_point(x = x, y = y) |>
    transition_states(s, wrap = FALSE, state_length = 0)
  a <- suppressWarnings(animate(a, nframes = 3))
  expect_null(vellumplot:::.ctx_memo())
  expect_null(vellumplot:::.ctx_now())
})

test_that("text height is measured at the element's lineheight (VP-337)", {
  lab <- "one\ntwo\nthree"
  tight <- element_text(size = 10, lineheight = 0.9)
  loose <- element_text(size = 10, lineheight = 2)
  h_tight <- unmemoised(vellumplot:::.el_strheight(lab, tight))
  h_loose <- unmemoised(vellumplot:::.el_strheight(lab, loose))
  # what the drawer sets: vl_strheight() at the element's own pitch
  expect_equal(
    h_tight,
    vellum::vl_strheight(lab, fontsize = 10, unit = "mm", lineheight = 0.9)
  )
  expect_equal(
    h_loose,
    vellum::vl_strheight(lab, fontsize = 10, unit = "mm", lineheight = 2)
  )
  expect_gt(h_loose, h_tight)
  # NULL keeps vellum's default pitch
  expect_equal(
    unmemoised(vellumplot:::.el_strheight(lab, element_text(size = 10))),
    vellum::vl_strheight(lab, fontsize = 10, unit = "mm")
  )
  # the lineheight is part of the memo key: same label, two pitches, two entries
  memo <- vellumplot:::.ctx_memo(local_compile_ctx())
  expect_equal(vellumplot:::.el_strheight(lab, tight), h_tight)
  expect_equal(vellumplot:::.el_strheight(lab, loose), h_loose)
  expect_length(ls(memo, all.names = TRUE), 2L)
  # width does not depend on it
  expect_identical(
    unmemoised(vellumplot:::.el_strwidth(lab, tight)),
    unmemoised(vellumplot:::.el_strwidth(lab, loose))
  )
})
