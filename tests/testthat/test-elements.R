# The per-compile text-metric memo: the spacer solve re-measures the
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
  p <- cars_pts(width = 4, height = 3)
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
  p <- cars_pts(width = 4, height = 3) |>
    scale_x_continuous(
      breaks = 2:5,
      labels = c("A long label one", "Another long label", "Third", "End W")
    )
  svg <- function(x) vellum::vl_scene_svg(vellum::as_vellum_scene(x))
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
  # (its legend leaves the panel no width: the plot drops it)
  expect_warning(vellum::as_vellum_scene(p), "Not enough width")
})

test_that("a font re-registered between compiles is measured anew", {
  skip_on_cran()
  serif <- systemfonts::match_fonts("serif")$path
  mono <- systemfonts::match_fonts("mono")$path
  skip_if(identical(serif, mono), "serif and mono resolve to one file")
  on.exit(systemfonts::clear_registry(), add = TRUE)
  p <- cars_pts(width = 4, height = 3) |>
    scale_x_continuous(
      breaks = 2:5,
      labels = c("A long label one", "Another long label", "Third", "End W")
    ) |>
    theme(text = element_text(family = "ProbeFam"))
  svg <- function(x) vellum::vl_scene_svg(vellum::as_vellum_scene(x))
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

test_that("text height is measured at the element's lineheight", {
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

# Element constructors + helpers.

test_that("element_text aliases color to colour and recycles margin", {
  e <- element_text(color = "red", size = 12, margin = 2)
  expect_identical(e@colour, "red")
  expect_identical(e@size, 12)
  expect_identical(e@margin, rep(2, 4))
  expect_null(element_text()@colour)
})

test_that("element_line / element_rect alias color to colour", {
  expect_identical(element_line(color = "blue")@colour, "blue")
  expect_identical(element_rect(color = "blue", fill = "grey")@colour, "blue")
  expect_identical(element_rect(fill = "grey")@fill, "grey")
})

test_that(".is_blank distinguishes element_blank from elements", {
  expect_true(vellumplot:::.is_blank(element_blank()))
  expect_false(vellumplot:::.is_blank(element_text()))
  expect_false(vellumplot:::.is_blank(element_line()))
})

test_that(".el_sketch handles all element classes (text has no sketch prop)", {
  # a text element carries no `sketch` property -> NULL, not an error
  expect_null(vellumplot:::.el_sketch(element_text(colour = "black")))
  # a line/rect element with no sketch set also resolves to NULL
  expect_null(vellumplot:::.el_sketch(element_line(colour = "black")))
  expect_null(vellumplot:::.el_sketch(element_rect(fill = "grey")))
  # a line element carrying a sketch resolves to it, with the seed offset applied
  ls <- element_line(colour = "black", sketch = vl_sketch(seed = 1))
  res <- vellumplot:::.el_sketch(ls, offset = 2L)
  expect_true(inherits(res, "vellum_sketch"))
  expect_equal(res$seed, ls@sketch$seed + 2)
})

test_that(".merge_element fills NULL child props from the parent", {
  parent <- element_text(colour = "black", size = 11, family = "serif")
  child <- element_text(size = 20)
  m <- vellumplot:::.merge_element(parent, child)
  expect_identical(m@size, 20) # child wins
  expect_identical(m@colour, "black") # inherited
  expect_identical(m@family, "serif") # inherited
})

# Hand-drawn ("sketch") rendering: the vl_sketch() constructor, per-mark / element /
# plot-wide (theme_sketch) attachment, resolution order, and rendering.

# --- constructor + validation -----------------------------------------------

test_that("vl_sketch() re-exports a vellum_sketch with tunable knobs", {
  s <- vl_sketch(roughness = 1.4, fill_style = "crosshatch", seed = 7)
  expect_s3_class(s, "vellum_sketch")
  expect_identical(s$fill_style, "crosshatch")
  expect_equal(s$roughness, 1.4)
  expect_equal(s$seed, 7)
})

test_that(".check_sketch normalises NULL / NA / FALSE / object", {
  expect_null(vellumplot:::.check_sketch(NULL))
  expect_true(is.na(vellumplot:::.check_sketch(NA)))
  expect_true(is.na(vellumplot:::.check_sketch(FALSE)))
  s <- vl_sketch()
  expect_identical(vellumplot:::.check_sketch(s), s)
  expect_error(vellumplot:::.check_sketch("nope"), "sketch")
  expect_error(vellumplot:::.check_sketch(1), "sketch")
})

# --- per-mark attachment -----------------------------------------------------

test_that("sketch = rides a geometry layer", {
  s <- vl_sketch(roughness = 2)
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, sketch = s)
  expect_identical(p@layers[[1]]@sketch, s)

  # NA / FALSE -> forced-crisp marker stored on the layer
  p2 <- vplot(mtcars) |> mark_line(x = wt, y = mpg, sketch = NA)
  expect_true(is.na(p2@layers[[1]]@sketch))

  # default: NULL (inherit)
  p3 <- cars_pts()
  expect_null(p3@layers[[1]]@sketch)
})

test_that("sketch on an unsupported mark (via ...) errors", {
  expect_error(
    vplot(mtcars) |>
      mark_text(x = wt, y = mpg, label = "a", sketch = vl_sketch()),
    "not an aesthetic"
  )
})

test_that("sketch = rides marks whose emitters honour it", {
  s <- vl_sketch(roughness = 2)
  fait <- faithful
  layers <- list(
    vplot(mtcars) |> mark_ecdf(x = mpg, sketch = s),
    vplot(fait) |> mark_contour(x = eruptions, y = waiting, sketch = s),
    vplot(fait) |> mark_contour_filled(x = eruptions, y = waiting, sketch = s),
    vplot(fait) |> mark_dotplot(x = waiting, sketch = s),
    vplot(mtcars) |> mark_qq(sample = mpg, sketch = s),
    vplot(mtcars) |> mark_qq_line(sample = mpg, sketch = s)
  )
  for (p in layers) {
    expect_identical(p@layers[[1]]@sketch, s)
  }
})

test_that("blend = rides pie / donut", {
  df <- data.frame(part = c("a", "b", "c"), n = c(3, 5, 2))
  pie <- vplot(df) |> mark_pie(value = n, fill = part, blend = "multiply")
  donut <- vplot(df) |> mark_donut(value = n, fill = part, blend = "screen")
  expect_identical(pie@layers[[1]]@blend, "multiply")
  expect_identical(donut@layers[[1]]@blend, "screen")
})

# --- element slot ------------------------------------------------------------

test_that("element_line / element_rect carry a validated sketch slot", {
  el <- element_line(sketch = vl_sketch(roughness = 0.5))
  expect_s3_class(el@sketch, "vellum_sketch")
  er <- element_rect(sketch = NA)
  expect_true(is.na(er@sketch))
  expect_null(element_line()@sketch)
  expect_error(element_rect(sketch = "x"), "sketch")
})

test_that(".el_sketch resolves an element to a sketch-or-NULL", {
  expect_null(vellumplot:::.el_sketch(element_line()))
  expect_null(vellumplot:::.el_sketch(element_line(sketch = NA)))
  expect_null(vellumplot:::.el_sketch(element_blank()))
  s <- vellumplot:::.el_sketch(
    element_line(sketch = vl_sketch(seed = 3)),
    offset = 5L
  )
  expect_s3_class(s, "vellum_sketch")
  expect_equal(s$seed, 8) # 3 + offset 5
})

# --- theme_sketch() ----------------------------------------------------------

test_that("theme_sketch() sets a plot-wide default + hand-drawn elements", {
  p <- cars_pts() |> theme_sketch(roughness = 1.2, seed = 4)
  expect_s3_class(vellumplot:::.theme_sketch_default(p), "vellum_sketch")
  expect_equal(vellumplot:::.theme_sketch_default(p)$roughness, 1.2)
  # gridlines / axis lines carry the sketch element slot
  expect_s3_class(p@theme[["panel.grid.major"]]@sketch, "vellum_sketch")
  expect_s3_class(p@theme[["axis.line"]]@sketch, "vellum_sketch")
})

test_that("a plot without theme_sketch has no plot-wide sketch", {
  p <- cars_pts()
  expect_null(vellumplot:::.theme_sketch_default(p))
})

# --- rendering ---------------------------------------------------------------

test_that("a sketched plot renders and differs from the crisp one", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg, size = 5)
  crisp <- render_px(base)
  drawn <- render_px(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, size = 5, sketch = vl_sketch(roughness = 2))
  )
  expect_identical(dim(crisp), dim(drawn))
  # the wobble redistributes ink, so the frames are not identical
  expect_true(mean(abs(crisp - drawn)) > 1e-4)
})

test_that("sketch = NA renders identically to no sketch (forced crisp)", {
  crisp <- render_px(vplot(mtcars) |> mark_point(x = wt, y = mpg, size = 5))
  forced <- render_px(
    vplot(mtcars) |> mark_point(x = wt, y = mpg, size = 5, sketch = NA)
  )
  expect_equal(crisp, forced)
})

test_that("sketch output is deterministic given a seed", {
  p <- function() {
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, size = 4, sketch = vl_sketch(seed = 11))
  }
  expect_equal(render_px(p()), render_px(p()))
})

test_that("theme_sketch renders across PNG / SVG / PDF without error", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    theme_sketch()
  for (ext in c(".png", ".svg", ".pdf")) {
    f <- local_tempfile(fileext = ext)
    expect_no_error(render_plot(p, f))
    expect_true(file.exists(f))
  }
})

test_that("filled marks accept every fill style", {
  df <- data.frame(g = c("a", "b", "c"), n = c(3, 5, 2))
  for (fs in c("solid", "hachure", "crosshatch", "zigzag", "dots")) {
    p <- vplot(df) |>
      mark_bar(x = g, y = n, sketch = vl_sketch(fill_style = fs))
    expect_no_error(render_px(p))
  }
})

test_that("theme_sketch() keeps an axis-free chart axis-free", {
  isb <- vellumplot:::.is_blank
  res <- function(p, slot) {
    vellumplot:::.resolve_slot(slot, p@theme, new.env(parent = emptyenv()))
  }
  # a normal (axis) plot gets the full hand-drawn frame
  p <- cars_pts() |> theme_sketch()
  expect_false(isb(res(p, "panel.grid.major")))
  expect_false(isb(res(p, "axis.line")))
  expect_false(isb(res(p, "axis.text")))
  # a self-contained waffle stays axis-free (no restored grid/axes) but is sketched
  w <- vwaffle(data.frame(cat = rep(c("a", "b"), c(3, 2))), cat) |>
    theme_sketch()
  expect_true(isb(res(w, "panel.grid.major")))
  expect_true(isb(res(w, "axis.line")))
  expect_true(isb(res(w, "axis.text")))
  expect_false(is.null(w@theme[["sketch"]]))
})

test_that("element constructors reject values vellum cannot draw", {
  expect_error(element_line(linewidth = -1), "linewidth", class = "rlang_error")
  expect_error(element_rect(linewidth = -1), "linewidth")
  expect_error(element_text(lineheight = -1), "lineheight")
  expect_error(element_text(size = 0), "size")
  expect_error(element_text(cex = -1), "cex")
  expect_error(element_text(face = "heavy"), "face")
  expect_error(element_line(colour = "not-a-colour"), "not-a-colour")
  expect_error(element_rect(fill = "not-a-colour"), "fill")
  expect_error(element_text(color = list("red")), "colour")
  # the error names the element constructor the value was given to
  expect_snapshot(element_line(colour = "nope"), error = TRUE)
  expect_snapshot(element_text(lineheight = -1), error = TRUE)
})

test_that("element constructors accept every value vellum draws", {
  expect_no_error(element_line(linewidth = 0, colour = NA))
  expect_no_error(element_rect(
    fill = vellum::vl_linear_gradient(c("red", "blue"))
  ))
  expect_no_error(element_rect(fill = "#11223344", colour = "transparent"))
  expect_no_error(element_text(size = rel(0.8), face = 2, lineheight = 0))
  expect_no_error(element_text(face = "bold.italic", cex = 1.2))
})

test_that("theme gpars equal the checked vellum gpars", {
  el_t <- element_text(
    size = 9,
    colour = "grey20",
    face = 2,
    lineheight = 0.9,
    weight = "light",
    family = "serif"
  )
  expect_identical(
    vellumplot:::.el_gpar_text(el_t, features = c(tnum = 1L)),
    vellum::vl_gpar(
      fontsize = 9,
      cex = 1,
      col = "grey20",
      fontfamily = "serif",
      fontface = 2,
      fontweight = 300L,
      lineheight = 0.9,
      features = c(tnum = 1L)
    )
  )
  el_l <- element_line(colour = "red", linewidth = 0.5, linetype = "dashed")
  expect_identical(
    vellumplot:::.el_gpar_tick(el_l),
    vellum::vl_gpar(col = "red", lwd = 0.5, lty = "dashed", lineend = "butt")
  )
  el_r <- element_rect(fill = "white", colour = NA, linewidth = 1)
  expect_identical(
    vellumplot:::.el_gpar_rect(el_r),
    vellum::vl_gpar(fill = "white", col = NA, lwd = 1)
  )
})

test_that("element_rect() takes a hatch as its fill", {
  expect_no_error(element_rect(fill = vellum::vl_hatch()))
})
