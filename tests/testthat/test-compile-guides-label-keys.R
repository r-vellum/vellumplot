# Legend keys of `mark_label()` layers.

label_keys_svg <- function(p) {
  s <- scene_svg_of(p)
  # the legend: everything after the panel's layers
  sub("^.*data-vellum-id=\"layer-[^\"]*\"", "", s)
}

test_that("a label layer keys its legend with a boxed glyph, as ggplot2", {
  d <- data.frame(x = 1:2, y = 1:2, l = c("u", "v"))
  p <- vplot(d) |>
    mark_label(x = x, y = y, label = l, color = l) |>
    scale_color_manual(values = c(u = "red", v = "blue"))
  resolved <- .resolve_layers(p)
  expect_identical(.key_glyph_for_aes(resolved, "color"), "label")
  kl <- .key_style_for_aes(resolved, "color")$label
  # a colour key inks the "a" and the border, in a white box
  g <- .label_key_grob("#ff0000", kl)
  expect_length(g, 2L)
  expect_true(S7::S7_inherits(g[[1]], vellum:::grob_roundrect))
  expect_identical(g[[1]]@gp@col, "#ff0000")
  expect_identical(g[[1]]@gp@fill, "white")
  expect_identical(g[[2]]@label, "a")
  expect_identical(g[[2]]@gp@col, "#ff0000")
  legend <- label_keys_svg(p)
  expect_match(legend, ">a</text>")
  expect_match(legend, 'stroke="#0000ff"', fixed = TRUE)
})

test_that("a fill legend of labels fills the key box", {
  d <- data.frame(x = 1:2, y = 1:2, l = c("u", "v"))
  p <- vplot(d) |>
    mark_label(x = x, y = y, label = l, fill = l, color = "navy")
  kl <- .key_style_for_aes(.resolve_layers(p), "fill")$label
  g <- .label_key_grob("#00ff00", kl)
  expect_identical(g[[1]]@gp@fill, "#00ff00")
  expect_identical(g[[1]]@gp@col, "navy")
  expect_identical(g[[2]]@gp@col, "navy")
})

test_that("label keys take the layer's border settings", {
  d <- data.frame(x = 1:2, y = 1:2, l = c("u", "v"))
  key <- function(...) {
    p <- vplot(d) |> mark_label(x = x, y = y, label = l, color = l, ...)
    .label_key_grob(
      "#ff0000",
      .key_style_for_aes(.resolve_layers(p), "color")$label
    )[[1]]
  }
  expect_true(is.na(key(border_color = NA)@gp@col))
  expect_true(is.na(key(linewidth = 0)@gp@col))
  expect_identical(key(border_color = "grey50")@gp@col, "grey50")
  expect_identical(key(linewidth = 2)@gp@lwd, 2)
})

test_that("labels beside bars on one legend keep the square key", {
  d <- data.frame(x = c("u", "v"), y = 1:2)
  p <- vplot(d) |>
    mark_bar(x = x, y = y, fill = x, stat = "identity") |>
    mark_label(x = x, y = y, label = x, fill = x)
  expect_identical(.key_glyph_for_aes(.resolve_layers(p), "fill"), "square")
})
