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

test_that("a line-width or line-type legend of labels keys bordered boxes", {
  d <- data.frame(x = 1:3, y = 1:3, l = c("u", "v", "w"), w = c(1, 2, 3))
  p <- vplot(d) |>
    mark_label(x = x, y = y, label = l, linewidth = w, linetype = l) |>
    scale_linewidth(range = c(1, 3))
  scales <- .train_scales(p, .resolve_layers(p))
  expect_false(is.null(scales$linewidth$key_label))
  expect_false(is.null(scales$linetype$key_label))
  legend <- label_keys_svg(p)
  # every key of both legends is a boxed "a", not a line
  n_keys <- length(scales$linewidth$legend_widths) + 3L
  expect_length(gregexpr(">a</text>", legend)[[1]], n_keys)
  boxes <- regmatches(legend, gregexpr('<path d="M[^"]*C[^>]*>', legend))[[1]]
  boxes <- grep("stroke-width=", boxes, value = TRUE)
  widths <- as.numeric(sub('.*stroke-width="([0-9.]+)".*', "\\1", boxes))
  expect_true(all(c(1, 3) %in% widths))
  expect_true(any(grepl("stroke-dasharray", boxes, fixed = TRUE)))
})

test_that("a size legend of labels keys boxes with the label's size", {
  d <- data.frame(x = 1:3, y = 1:3, l = c("u", "v", "w"), s = c(6, 9, 12))
  p <- vplot(d) |> mark_label(x = x, y = y, label = l, size = s)
  sc <- .train_scales(p, .resolve_layers(p))$size
  legend <- label_keys_svg(p)
  keys <- regmatches(legend, gregexpr("<text[^>]*>a</text>", legend))[[1]]
  sizes <- as.numeric(sub('.*font-size="([0-9.]+)".*', "\\1", keys))
  # each key's "a" at its own font size (px, pt * 96 / 72), and no circles
  expect_equal(sizes, sc$legend_sizes * 96 / 72, tolerance = 1e-6)
  expect_no_match(legend, "<circle", fixed = TRUE)
  # the key cell holds the largest box
  g <- list(
    kind = "size",
    sc = list(legend_sizes = c(6, 12), key_label = list(size = 8))
  )
  expect_equal(
    .guide_key_d(g, list(key = 4)),
    max(.label_key_mm(list(size = 12))) + .LABEL_KEY_GAP_MM
  )
})

test_that("a constant angle turns the label key with its label", {
  d <- data.frame(x = 1:2, y = 1:2, l = c("u", "v"))
  p <- vplot(d) |> mark_label(x = x, y = y, label = l, color = l, angle = 30)
  kl <- .key_style_for_aes(.resolve_layers(p), "color")$label
  expect_identical(kl$angle, 30)
  g <- .label_key_grob("#ff0000", kl)
  expect_identical(g[[2]]@rot, 30)
  expect_identical(g[[1]]@vp@angle, 30)
  # a turned key takes the room of its turned box
  level <- .label_key_mm(list(size = 8))
  turned <- .label_key_mm(list(size = 8, angle = 30))
  expect_gt(turned[2], level[2])
  expect_match(label_keys_svg(p), "rotate(-30", fixed = TRUE)
})

test_that("label keys are sized as ggplot2 sizes its label keys", {
  skip_if_not_installed("ggplot2")
  # grid's pdf device measures with Helvetica's metrics, the default sans font
  # only on macOS
  skip_on_os(c("windows", "linux", "solaris"))
  gg_key <- function(size, family) {
    grDevices::pdf(NULL)
    on.exit(grDevices::dev.off())
    g <- ggplot2::draw_key_label(
      list(size = size / ggplot2::.pt, family = family, colour = "black"),
      list(),
      1
    )
    box <- g$children$box
    c(
      grid::convertWidth(box$width, "mm", TRUE),
      grid::convertHeight(box$height, "mm", TRUE)
    )
  }
  d <- data.frame(x = 1:2, y = 1:2, l = c("u", "v"))
  for (family in c("", "serif")) {
    for (size in c(6, 14)) {
      p <- vplot(d) |>
        mark_label(
          x = x,
          y = y,
          label = l,
          color = l,
          size = !!size,
          family = !!(if (nzchar(family)) family)
        )
      kl <- .key_style_for_aes(.resolve_layers(p), "color")$label
      expect_equal(.label_key_mm(kl), gg_key(size, family), tolerance = 0.01)
      g <- .label_key_grob("black", kl)
      expect_equal(
        c(
          vellum::vl_convert(g[[1]]@width, "mm"),
          vellum::vl_convert(g[[1]]@height, "mm")
        ),
        gg_key(size, family),
        tolerance = 0.01
      )
      # the "a" is drawn in the layer's font
      expect_identical(g[[2]]@gp@fontfamily, if (nzchar(family)) family)
    }
  }
})

test_that("a label key takes a factor family or fontface column of one value", {
  d <- data.frame(
    x = 1:2,
    y = 1:2,
    l = c("u", "v"),
    fam = factor("serif"),
    ff = factor("bold")
  )
  p <- vplot(d) |>
    mark_label(x = x, y = y, label = l, color = l, family = fam, fontface = ff)
  kl <- .key_style_for_aes(.resolve_layers(p), "color")$label
  expect_identical(kl$family, "serif")
  expect_identical(kl$fontface, "bold")
  expect_no_error(vellum::as_vellum_scene(p))
})
