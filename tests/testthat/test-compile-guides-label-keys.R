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

test_that("label key cells grow to hold their boxes", {
  d <- data.frame(x = 1:3, y = 1:3, l = c("u", "v", "w"))
  # the y extent (px) of each legend key box: the last three rounded boxes
  # drawn (the plot's own label boxes come first)
  key_spans <- function(p) {
    s <- scene_svg_of(p)
    paths <- regmatches(s, gregexpr('<path d="M[^"]*C[^"]*"', s))[[1]]
    spans <- lapply(utils::tail(paths, 3L), function(b) {
      nums <- as.numeric(regmatches(b, gregexpr("-?[0-9.]+", b))[[1]])
      range(nums[c(FALSE, TRUE)])
    })
    spans[order(vapply(spans, `[`, numeric(1), 1L))]
  }
  for (p in list(
    vplot(d) |> mark_label(x = x, y = y, label = l, color = l),
    vplot(d) |> mark_label(x = x, y = y, label = l, color = l, size = 14),
    vplot(d) |>
      mark_label(
        x = x,
        y = y,
        label = l,
        color = l,
        size = 24,
        label_padding = 3
      )
  )) {
    spans <- key_spans(p)
    # each box ends before the next one starts
    expect_lt(spans[[1]][2], spans[[2]][1])
    expect_lt(spans[[2]][2], spans[[3]][1])
  }
  # the key cell holds the box and a gap
  kl <- list(size = 24, padding = 3)
  g <- list(
    kind = "color_discrete",
    sc = list(key_glyph = "label", key_style = list(label = kl))
  )
  expect_gte(
    .guide_key_d(g, list(key = 4)),
    max(.label_key_mm(kl)) + .LABEL_KEY_GAP_MM
  )
})

test_that("text_color inks the label key's letter apart from its border", {
  d <- data.frame(x = 1:2, y = 1:2, l = c("u", "v"))
  p <- vplot(d) |>
    mark_label(x = x, y = y, label = l, color = l, text_color = "#123456")
  kl <- .key_style_for_aes(.resolve_layers(p), "color")$label
  g <- .label_key_grob("#ff0000", kl)
  expect_identical(g[[1]]@gp@col, "#ff0000")
  expect_identical(g[[2]]@gp@col, "#123456")
  expect_match(label_keys_svg(p), 'fill="#123456"[^>]*>a</text>')
})
