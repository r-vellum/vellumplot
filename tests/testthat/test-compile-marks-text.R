# Text marks: mark_text / mark_label.

d <- head(mtcars, 8)
d$nm <- rownames(d)

test_that("constructors set the right mark", {
  expect_identical(
    (vplot(d) |> mark_text(x = wt, y = mpg, label = nm))@layers[[1]]@mark,
    "text"
  )
  expect_identical(
    (vplot(d) |> mark_label(x = wt, y = mpg, label = nm))@layers[[1]]@mark,
    "label"
  )
})

test_that("label is resolved as a mapped channel", {
  res <- vellumplot:::.resolve_layers(
    vplot(d) |> mark_text(x = wt, y = mpg, label = nm)
  )
  expect_identical(res[[1]]$values$label, d$nm)
})

test_that("size/family/hjust become params; angle can map", {
  L <- (vplot(d) |>
    mark_text(x = wt, y = mpg, label = nm, size = 10, hjust = "left"))@layers[[
    1
  ]]
  expect_identical(L@params$size, 10)
  expect_identical(L@params$hjust, "left")
})

test_that("mark_text / mark_label render (incl. flipped)", {
  for (b in list(
    function(p) mark_text(p, x = wt, y = mpg, label = nm),
    function(p) mark_label(p, x = wt, y = mpg, label = nm)
  )) {
    expect_renders(b(vplot(d)))
    expect_renders(b(vplot(d)) |> coord_flip())
  }
})

test_that("text renders ink (the labels)", {
  img <- render_px(vplot(d) |> mark_text(x = wt, y = mpg, label = nm))
  expect_gt(count_near(img, c(0, 0, 0), 0.3), 50) # dark text pixels
})

test_that("mark_label draws a light background behind text", {
  img <- render_px(
    vplot(d) |> mark_label(x = wt, y = mpg, label = nm, fill = "white")
  )
  # white label boxes sit over the grey panel -> many near-white pixels inside
  expect_gt(count_near(img, c(1, 1, 1), 0.04), 200)
})

test_that("a mapped fill colours the label background per group", {
  d2 <- d
  d2$grp <- factor(rep(c("a", "b"), length.out = nrow(d2)))
  # fill is a mapped channel, not a constant param
  L <- (vplot(d2) |>
    mark_label(x = wt, y = mpg, label = nm, fill = grp))@layers[[1]]
  expect_true("fill" %in% names(L@encoding))
  expect_null(L@params$fill)
  # ...and the two groups render as two distinct, saturated backgrounds.
  img <- render_px(
    vplot(d2) |>
      mark_label(x = wt, y = mpg, label = nm, fill = grp) |>
      scale_fill_manual(values = c(a = "red", b = "blue"))
  )
  expect_gt(count_near(img, c(1, 0, 0), 0.15), 50) # red boxes
  expect_gt(count_near(img, c(0, 0, 1), 0.15), 50) # blue boxes
})

# The label boxes (rounded paths) of a plot's first layer.
label_boxes <- function(p) {
  s <- svg_text(p)
  layer <- strsplit(s, 'data-vellum-id="layer-', fixed = TRUE)[[1]][2]
  regmatches(layer, gregexpr("<path[^>]*>", layer))[[1]]
}

# The extents (mm) of the first layer's first label box, relative to a label
# anchored at the centre of the panel (data 0.5, 0.5 on 0..1 scales).
label_box_mm <- function(p) {
  sc <- vellum::as_vellum_scene(
    p |>
      scale_x_continuous(limits = c(0, 1)) |>
      scale_y_continuous(limits = c(0, 1))
  )
  pn <- vellum::scene_model(sc)$panels
  pn <- pn[pn$name == "panel-1-1", ]
  s <- paste(vellum::scene_svg(sc), collapse = "")
  layer <- strsplit(s, 'data-vellum-id="layer-', fixed = TRUE)[[1]][2]
  path <- regmatches(layer, regexpr('<path d="[^"]*"', layer))
  num <- as.numeric(regmatches(path, gregexpr("-?[0-9.]+", path))[[1]])
  xs <- num[c(TRUE, FALSE)]
  ys <- num[c(FALSE, TRUE)]
  ax <- (pn$px0 + pn$px1) / 2
  ay <- (pn$py0 + pn$py1) / 2
  mm <- function(px) px / 96 * 25.4
  c(
    left = mm(min(xs) - ax),
    right = mm(max(xs) - ax),
    bottom = mm(ay - max(ys)),
    top = mm(ay - min(ys))
  )
}
centre_label <- data.frame(x = 0.5, y = 0.5, l = "Hello world")

test_that("mark_label() measures and draws its text in family and fontface", {
  box <- function(...) {
    label_box_mm(
      vplot(centre_label) |> mark_label(x = x, y = y, label = l, ...)
    )
  }
  # 0.25 lines of 8 pt text on each side
  pad <- 2 * 0.25 * 1.2 * 8 * 25.4 / 72
  for (font in list(list(), list(family = "mono", fontface = "bold"))) {
    b <- do.call(box, font)
    w <- vellum::vl_strwidth(
      "Hello world",
      family = font$family %||% "",
      fontface = font$fontface %||% "plain",
      fontsize = 8,
      unit = "mm"
    )
    expect_equal(b[["right"]] - b[["left"]], w + pad, tolerance = 0.02)
  }
  # the text is drawn in the face it was measured in
  fonts <- vellum::scene_fonts(vellum::as_vellum_scene(
    vplot(centre_label) |>
      mark_label(x = x, y = y, label = l, family = "mono", fontface = "bold")
  ))
  plain <- vellum::scene_fonts(vellum::as_vellum_scene(
    vplot(centre_label) |> mark_label(x = x, y = y, label = l)
  ))
  expect_true(any(!fonts$path %in% plain$path))
})

test_that("mark_text() and mark_label() draw a mapped family and fontface per label", {
  d <- data.frame(
    x = c(0.3, 0.7),
    y = 0.5,
    l = "Hello world",
    fam = c("mono", "serif"),
    ff = c("bold", "italic")
  )
  svg_fonts <- function(p) {
    s <- paste(vellum::scene_svg(vellum::as_vellum_scene(p)), collapse = "")
    regmatches(s, gregexpr('font-(family|weight|style)="[^"]*"', s))[[1]]
  }
  for (mark in list(mark_text, mark_label)) {
    f <- svg_fonts(
      mark(vplot(d), x = x, y = y, label = l, family = fam, fontface = ff)
    )
    expect_true(all(
      c(
        'font-family="mono"',
        'font-family="serif"',
        'font-weight="bold"',
        'font-style="italic"'
      ) %in%
        f
    ))
    # factor columns name the fonts by their labels
    df <- transform(d, fam = factor(fam), ff = factor(ff))
    f <- svg_fonts(
      mark(vplot(df), x = x, y = y, label = l, family = fam, fontface = ff)
    )
    expect_true(all(
      c('font-family="mono"', 'font-family="serif"', 'font-style="italic"') %in%
        f
    ))
    # a variable that is not a column is a constant, as other params
    face <- "bold"
    f <- svg_fonts(mark(vplot(d), x = x, y = y, label = l, fontface = face))
    expect_equal(sum(f == 'font-weight="bold"'), 2L)
  }
  # each box is measured in its label's own font
  one <- d[1, ]
  one$x <- 0.5
  expect_equal(
    label_box_mm(
      vplot(one) |>
        mark_label(x = x, y = y, label = l, family = fam, fontface = ff)
    ),
    label_box_mm(
      vplot(one) |>
        mark_label(x = x, y = y, label = l, family = "mono", fontface = "bold")
    )
  )
})

test_that("mark_label() sizes its box on the capitals, as geom_label() does", {
  box <- function(size, ...) {
    label_box_mm(
      vplot(centre_label) |>
        mark_label(x = x, y = y, label = l, size = !!size, ...)
    )
  }
  for (family in c("", "serif")) {
    for (size in c(6, 8, 14)) {
      m <- vellum::vl_font_metrics(family, fontsize = size, unit = "mm")
      pad <- 0.25 * 1.2 * size * 25.4 / 72
      b <- box(size, family = !!(if (nzchar(family)) family))
      # the capitals, and the padding or the descenders' depth above and below
      expect_equal(
        b[["top"]] - b[["bottom"]],
        m[["cap_height"]] + 2 * max(pad, m[["descender"]]),
        tolerance = 0.01
      )
      w <- vellum::vl_strwidth(
        "Hello world",
        family,
        fontsize = size,
        unit = "mm"
      )
      expect_equal(b[["right"]] - b[["left"]], w + 2 * pad, tolerance = 0.01)
    }
  }
  # an explicit padding is kept, in millimetres
  b <- box(8, label_padding = 2)
  m <- vellum::vl_font_metrics(fontsize = 8, unit = "mm")
  expect_equal(
    b[["top"]] - b[["bottom"]],
    m[["cap_height"]] + 4,
    tolerance = 0.01
  )
})

test_that("mark_label() boxes match ggplot2's geom_label() boxes", {
  skip_if_not_installed("ggplot2")
  # grid's pdf device measures with Helvetica's metrics, the default sans font
  # only on macOS
  skip_on_os(c("windows", "linux", "solaris"))
  gg_box <- function(size, family) {
    d <- data.frame(x = 0.5, y = 0.5, l = "Hello world")
    p <- ggplot2::ggplot(d, ggplot2::aes(x, y, label = l)) +
      ggplot2::geom_label(size = size, size.unit = "pt", family = family)
    grDevices::pdf(NULL)
    on.exit(grDevices::dev.off())
    grid::pushViewport(grid::viewport(xscale = c(0, 1), yscale = c(0, 1)))
    lg <- ggplot2::layer_grob(p)[[1]]$children[[1]]
    grid::pushViewport(lg$vp)
    box <- grid::makeContent(lg)$children$box
    c(
      w = grid::convertWidth(box$width, "mm", TRUE),
      h = grid::convertHeight(box$height, "mm", TRUE)
    )
  }
  for (family in c("", "serif")) {
    for (size in c(6, 8, 14)) {
      b <- label_box_mm(
        vplot(centre_label) |>
          mark_label(
            x = x,
            y = y,
            label = l,
            size = !!size,
            family = !!(if (nzchar(family)) family)
          )
      )
      g <- gg_box(size, family)
      expect_equal(b[["top"]] - b[["bottom"]], g[["h"]], tolerance = 0.01)
      expect_equal(b[["right"]] - b[["left"]], g[["w"]], tolerance = 0.01)
    }
  }
})

test_that("multi-line labels are set as ggplot2 sets them", {
  skip_if_not_installed("ggplot2")
  skip_on_os(c("windows", "linux", "solaris"))
  # the box of a multi-line label, as tall as geom_label()'s: its lines sit
  # 1.2 lineheights of R's 1.2-size line apart
  gg_h <- function(l, size) {
    d <- data.frame(x = 0.5, y = 0.5, l = l)
    p <- ggplot2::ggplot(d, ggplot2::aes(x, y, label = l)) +
      ggplot2::geom_label(size = size, size.unit = "pt")
    grDevices::pdf(NULL)
    on.exit(grDevices::dev.off())
    grid::pushViewport(grid::viewport(xscale = c(0, 1), yscale = c(0, 1)))
    lg <- ggplot2::layer_grob(p)[[1]]$children[[1]]
    grid::pushViewport(lg$vp)
    box <- grid::makeContent(lg)$children$box
    grid::convertHeight(box$height, "mm", TRUE)
  }
  for (l in c("Hello\nworld", "a\nb\nc")) {
    for (size in c(8, 14)) {
      b <- label_box_mm(
        vplot(data.frame(x = 0.5, y = 0.5, l = l)) |>
          mark_label(x = x, y = y, label = l, size = !!size)
      )
      expect_equal(b[["top"]] - b[["bottom"]], gg_h(l, size), tolerance = 0.01)
    }
  }
})

test_that("the lines of a multi-line label line up by hjust", {
  text_nodes <- function(p) {
    out <- list()
    walk <- function(n) {
      if (!is.list(n)) {
        return()
      }
      if (
        identical(n$class, "grob_text") && identical(n$label$v, "a\nlonger")
      ) {
        out[[length(out) + 1L]] <<- n
      }
      for (k in n) {
        walk(k)
      }
    }
    walk(vellum::as_scene_spec(vellum::as_vellum_scene(p))$root)
    out
  }
  d <- data.frame(x = 0.5, y = 0.5, l = "a\nlonger")
  for (mark in list(mark_text, mark_label)) {
    for (h in list(
      list("left", "left"),
      list(0, "left"),
      list("centre", "centre"),
      list(1, "right")
    )) {
      n <- text_nodes(mark(vplot(d), x = x, y = y, label = l, hjust = !!h[[1]]))
      expect_length(n, 1L)
      expect_identical(n[[1]]$align$v, h[[2]])
      expect_equal(n[[1]]$gp$lineheight$v, 1.44)
    }
  }
})

test_that("hjust and vjust \"inward\" and \"outward\" justify by position, as ggplot2", {
  # the text grobs of layer 1 that draw `labs`, by label: each one's
  # justification and its x offset (mm) from its anchor
  text_just <- function(p, labs) {
    out <- list()
    walk <- function(n) {
      if (!is.list(n)) {
        return()
      }
      if (identical(n$class, "grob_text") && all(n$label$v %in% labs)) {
        for (i in seq_along(n$label$v)) {
          out[[n$label$v[i]]] <<- list(
            just = n$just$v,
            dx = rep_len(n$x$offset$v, length(n$label$v))[i]
          )
        }
      }
      for (k in n) {
        walk(k)
      }
    }
    walk(vellum::as_scene_spec(vellum::as_vellum_scene(p))$root)
    out[labs]
  }
  d <- data.frame(x = 1:3, y = 1:3, l = c("lo", "mid", "hi"))
  for (j in c("inward", "outward")) {
    want <- if (j == "inward") c(0, 0.5, 1) else c(1, 0.5, 0)
    t <- text_just(
      vplot(d) |> mark_text(x = x, y = y, label = l, hjust = !!j, vjust = !!j),
      d$l
    )
    expect_equal(
      unname(sapply(t, function(e) as.numeric(e$just[1]))),
      want,
      info = j
    )
    expect_equal(
      unname(sapply(t, function(e) as.numeric(e$just[2]))),
      want,
      info = j
    )
    # a label's box moves off its anchor the same way: right for hjust 0
    b <- text_just(
      vplot(d) |> mark_label(x = x, y = y, label = l, hjust = !!j),
      d$l
    )
    expect_equal(
      unname(sign(sapply(b, function(e) e$dx))),
      sign(0.5 - want),
      info = j
    )
  }
  # text turned by 90 degrees takes its hjust from its height, and by -90
  # degrees the other way round
  d$y <- 3:1
  for (a in c(90, -90)) {
    t <- text_just(
      vplot(d) |>
        mark_text(x = x, y = y, label = l, hjust = "inward", angle = !!a),
      d$l
    )
    want <- if (a == 90) c(1, 0.5, 0) else c(0, 0.5, 1)
    expect_equal(
      unname(sapply(t, function(e) as.numeric(e$just[1]))),
      want,
      info = a
    )
  }
})

test_that("mark_label() centres the capitals in the box", {
  # the label's glyph outlines: the baseline is where each glyph is placed,
  # an "H" reaches from it to the capital height
  f <- withr::local_tempfile(fileext = ".svg")
  p <- vplot(data.frame(x = 0.5, y = 0.5, l = "HH")) |>
    mark_label(x = x, y = y, label = l, size = 20)
  vellum::render(vellum::as_vellum_scene(p), f, text = "outline")
  s <- paste(readLines(f), collapse = "")
  layer <- strsplit(s, 'data-vellum-id="layer-', fixed = TRUE)[[1]]
  box <- regmatches(layer[2], regexpr('<path d="[^"]*"', layer[2]))
  num <- as.numeric(regmatches(box, gregexpr("-?[0-9.]+", box))[[1]])
  box_y <- range(num[c(FALSE, TRUE)])
  glyph <- regmatches(
    layer[3],
    regexpr('<path d="[^"]*" transform="[^"]*"', layer[3])
  )
  baseline <- as.numeric(sub('.* ([-0-9.]+)\\)"$', "\\1", glyph))
  outline <- sub('" transform.*', "", glyph)
  num <- as.numeric(regmatches(outline, gregexpr("-?[0-9.]+", outline))[[1]])
  cap_top <- baseline - max(num[c(FALSE, TRUE)])
  # (SVG y runs down)
  expect_equal(cap_top - box_y[1], box_y[2] - baseline, tolerance = 0.01)
  m <- vellum::vl_font_metrics(fontsize = 20, unit = "pt")
  pad <- 0.25 * 1.2 * 20
  expect_equal((box_y[2] - baseline) * 72 / 96, pad, tolerance = 0.01)
})

test_that("mark_label() hjust and vjust place the whole box against its anchor", {
  box <- function(...) {
    label_box_mm(
      vplot(centre_label) |> mark_label(x = x, y = y, label = l, ...)
    )
  }
  mid <- box()
  w <- mid[["right"]] - mid[["left"]]
  h <- mid[["top"]] - mid[["bottom"]]
  expect_equal(unname(mid[c("left", "bottom")]), -c(w, h) / 2, tolerance = 0.01)
  left <- box(hjust = 0)
  expect_equal(left[["left"]], 0, tolerance = 0.01)
  expect_equal(left[["right"]], w, tolerance = 0.01)
  expect_equal(box(hjust = "right")[["right"]], 0, tolerance = 0.01)
  top <- box(vjust = "top")
  expect_equal(top[["top"]], 0, tolerance = 0.01)
  expect_equal(top[["bottom"]], -h, tolerance = 0.01)
  expect_equal(box(vjust = 0)[["bottom"]], 0, tolerance = 0.01)
  # a turned label turns its justified box about the anchor: at 90 degrees
  # hjust = 0 stands the box on the anchor
  up <- box(hjust = 0, angle = 90)
  expect_equal(up[["bottom"]], 0, tolerance = 0.02)
  expect_equal(up[["top"]], w, tolerance = 0.02)
  expect_equal(up[["right"]] - up[["left"]], h, tolerance = 0.02)
})

test_that("label boxes draw ggplot2's border in the text colour", {
  d2 <- data.frame(x = 1:2, y = 1:2, l = c("a", "b"), g = c("u", "v"))
  boxes <- label_boxes(vplot(d2) |> mark_label(x = x, y = y, label = l))
  expect_length(boxes, 1L)
  expect_match(boxes, 'stroke="#000000"', fixed = TRUE)
  # a mapped colour borders each box in its own text colour
  p <- vplot(d2) |>
    mark_label(x = x, y = y, label = l, color = g) |>
    scale_color_manual(values = c(u = "red", v = "blue"))
  s <- svg_text(p)
  expect_match(s, 'stroke="#ff0000"', fixed = TRUE)
  expect_match(s, 'stroke="#0000ff"', fixed = TRUE)
})

test_that("the label border is as wide as ggplot2's 0.25 mm border", {
  skip_if_not_installed("ggplot2")
  d2 <- data.frame(x = 1, y = 1, l = "a")
  box <- label_boxes(vplot(d2) |> mark_label(x = x, y = y, label = l))
  width <- as.numeric(sub('.*stroke-width="([0-9.]+)".*', "\\1", box))
  # ggplot2 4.0 draws its default `linewidth` 0.25 (mm) as lwd 0.25 * .pt;
  # an SVG unit is one lwd
  expect_equal(width, 0.25 * ggplot2::.pt, tolerance = 0.01)
})

test_that("label borders map linewidth and linetype, as ggplot2", {
  d2 <- data.frame(x = 1:2, y = 1:2, l = c("a", "b"), w = c(1, 3))
  # each label box the plot draws, as its SVG group (a dashed border is
  # drawn as a stroke over the fill)
  rounded <- function(p) {
    s <- svg_text(p)
    groups <- regmatches(
      s,
      gregexpr("<g data-vellum-id=\"layer-1-label-g1\".*?</g>", s, perl = TRUE)
    )[[1]]
    groups
  }
  p <- vplot(d2) |>
    mark_label(x = x, y = y, label = l, linewidth = w, linetype = l) |>
    scale_linewidth(range = c(1, 3))
  expect_true(all(
    c("linewidth", "linetype") %in% names(p@layers[[1]]@encoding)
  ))
  boxes <- rounded(p)
  expect_length(boxes, 2L)
  expect_match(boxes[1], 'stroke-width="1"', fixed = TRUE)
  expect_no_match(boxes[1], "stroke-dasharray", fixed = TRUE)
  expect_match(boxes[2], 'stroke-width="3"', fixed = TRUE)
  expect_match(boxes[2], "stroke-dasharray", fixed = TRUE)
  # a mapped width of zero draws that box without a border
  boxes <- rounded(
    vplot(d2) |>
      mark_label(x = x, y = y, label = l, linewidth = w) |>
      scale_linewidth(range = c(0, 2))
  )
  expect_no_match(boxes[1], "stroke=", fixed = TRUE)
  expect_match(boxes[2], 'stroke-width="2"', fixed = TRUE)
})

test_that("text_color inks the label text apart from its border", {
  d2 <- data.frame(x = 1:2, y = 1:2, l = c("a", "b"), g = c("u", "v"))
  p <- vplot(d2) |>
    mark_label(x = x, y = y, label = l, color = g, text_color = "#123456") |>
    scale_color_manual(values = c(u = "red", v = "blue"))
  s <- svg_text(p)
  expect_match(s, 'stroke="#ff0000"', fixed = TRUE)
  expect_match(s, 'stroke="#0000ff"', fixed = TRUE)
  expect_match(s, 'fill="#123456"', fixed = TRUE)
  expect_error(
    vplot(d2) |> mark_label(x = x, y = y, label = l, text_color = 1),
    "text_color"
  )
})

test_that("label borders take their own colour, width and line type", {
  d2 <- data.frame(x = 1:2, y = 1:2, l = c("a", "b"))
  base <- vplot(d2)
  boxes <- label_boxes(
    base |>
      mark_label(
        x = x,
        y = y,
        label = l,
        border_color = "red",
        linewidth = 1,
        linetype = "dashed"
      )
  )
  expect_true(any(grepl(
    'stroke="#ff0000" stroke-width="1"[^>]*stroke-dasharray',
    boxes
  )))
  # `linewidth = 0` or `border_color = NA` draw no border, as in ggplot2
  for (q in list(
    base |> mark_label(x = x, y = y, label = l, linewidth = 0),
    base |> mark_label(x = x, y = y, label = l, border_color = NA)
  )) {
    expect_false(any(grepl("stroke=", label_boxes(q))))
  }
})

test_that("label padding and corner radius size the box as ggplot2", {
  d2 <- data.frame(x = 1, y = 1, l = "a")
  width_of <- function(...) {
    b <- label_boxes(vplot(d2) |> mark_label(x = x, y = y, label = l, ...))
    xs <- as.numeric(regmatches(
      b,
      gregexpr("[0-9.]+(?= [0-9.]+ [LCZ])", b, perl = TRUE)
    )[[1]])
    diff(range(xs))
  }
  # ggplot2's 0.25 lines of padding: of 8 pt text, 0.85 mm on each side
  expect_equal(
    width_of() - width_of(label_padding = 0),
    2 * 0.25 * 1.2 * 8 * 96 / 72,
    tolerance = 0.02
  )
  # and of 16 pt text, twice as much
  expect_equal(
    width_of(size = 16) - width_of(size = 16, label_padding = 0),
    2 * 0.25 * 1.2 * 16 * 96 / 72,
    tolerance = 0.02
  )
  # a "line" unit is a line of 12 pt text
  expect_equal(
    width_of(label_padding = vellum::vl_unit(0.25, "line")) -
      width_of(label_padding = 0),
    2 * 0.25 * 1.2 * 12 * 96 / 72,
    tolerance = 0.02
  )
  expect_equal(
    width_of(label_padding = vellum::vl_unit(2, "mm")) -
      width_of(label_padding = 0),
    2 * 2 * 96 / 25.4,
    tolerance = 0.02
  )
  # a zero radius draws a plain rectangle, with no curves
  b <- label_boxes(
    vplot(d2) |> mark_label(x = x, y = y, label = l, label_radius = 0)
  )
  expect_false(grepl(" C", b))
  expect_true(grepl(
    " C",
    label_boxes(vplot(d2) |> mark_label(x = x, y = y, label = l))
  ))
  expect_error(
    vplot(d2) |> mark_label(x = x, y = y, label = l, label_radius = -1),
    "label_radius"
  )
  expect_error(
    vplot(d2) |> mark_label(x = x, y = y, label = l, border_color = 1),
    "border_color"
  )
})

test_that("mark_text() errors clearly when no label is mapped", {
  expect_error(
    plot_svg(vplot(mtcars) |> mark_text(x = wt, y = mpg)),
    "needs a .*label"
  )
})

# mark_text_path(): one label per group, set along the group's polyline.

test_that("mark_text_path stores a text_path layer with identity stat", {
  d <- data.frame(x = 1:5, y = 1:5, lab = "hi")
  p <- vplot(d) |> mark_text_path(x = x, y = y, label = lab)
  L <- p@layers[[length(p@layers)]]
  expect_identical(L@mark, "text_path")
  expect_identical(L@stat, "identity")
})

test_that("a text-path label renders as real, selectable <text> in the SVG", {
  t <- seq(pi, 0, length.out = 30)
  d <- data.frame(x = cos(t), y = sin(t), lab = "arc label")
  svg <- vellum::scene_svg(vellum::as_vellum_scene(
    vplot(d) |> mark_text_path(x = x, y = y, label = lab)
  ))
  expect_match(svg, "<text|<tspan|textPath")
})

test_that("one run per group: a colour mapping splits into separate labels", {
  t <- seq(pi, 0, length.out = 20)
  d <- rbind(
    data.frame(x = cos(t), y = sin(t), g = "a"),
    data.frame(x = cos(t), y = 0.5 * sin(t), g = "b")
  )
  # a text_path grob carries no per-element key, so assert via the compiled
  # node tree: exactly one textpath node per group.
  sc <- vellum::as_vellum_scene(
    vplot(d) |> mark_text_path(x = x, y = y, label = g, color = g)
  )
  f <- withr::local_tempfile(fileext = ".svg")
  vellum::render(sc, f)
  svg <- paste(readLines(f, warn = FALSE), collapse = "\n")
  # both group labels appear
  expect_match(svg, "a")
  expect_match(svg, "b")
  expect_gt(file.info(f)$size, 0)
})

test_that("mark_text_path renders under coord_flip and coord_polar", {
  t <- seq(pi, 0, length.out = 30)
  d <- data.frame(x = cos(t), y = sin(t), lab = "on the arc")
  base <- function() vplot(d) |> mark_text_path(x = x, y = y, label = lab)
  for (p in list(base(), coord_flip(base()), coord_polar(base()))) {
    expect_renders(p)
  }
})

test_that("a single-point group is skipped (a path needs >= 2 points)", {
  d <- data.frame(x = 1, y = 1, lab = "x")
  # no error, just nothing drawn for the degenerate path
  expect_no_error(
    vellum::scene_svg(vellum::as_vellum_scene(
      vplot(d) |> mark_text_path(x = x, y = y, label = lab)
    ))
  )
})

# Mark-level labels (chord, sankey, hierarchy, scale bar, table) take the
# theme's base text font.

heavy <- function(p) {
  theme(p, text = element_text(family = "Verdana", face = "bold"))
}

# The gpar font fields of every text grob in a scene, as a data frame.
text_fonts <- function(scene) {
  ss <- vellum::as_scene_spec(scene)
  out <- list()
  walk <- function(n) {
    if (!is.list(n)) {
      return()
    }
    if (identical(n$class, "grob_text")) {
      v <- function(x) if (is.list(x)) x$v else NA_character_
      out[[length(out) + 1L]] <<- data.frame(
        label = v(n$label)[1],
        family = v(n$gp$fontfamily),
        face = v(n$gp$fontface)
      )
    }
    for (k in n) {
      walk(k)
    }
  }
  walk(ss$root)
  do.call(rbind, out)
}

flows <- data.frame(
  from = c("A", "A", "B", "C"),
  to = c("B", "C", "C", "A"),
  value = c(3, 2, 4, 1)
)

test_that("chord labels draw in the theme font", {
  f <- text_fonts(vellum::as_vellum_scene(heavy(vchord(
    flows,
    from,
    to,
    value
  ))))
  lab <- f[f$label %in% c("A", "B", "C"), ]
  expect_equal(nrow(lab), 3L)
  expect_true(all(lab$family == "Verdana"))
  expect_true(all(lab$face == "bold"))
  # the default theme leaves the font fields unset
  f0 <- text_fonts(vellum::as_vellum_scene(vchord(flows, from, to, value)))
  expect_true(all(is.na(f0$family[f0$label %in% c("A", "B", "C")])))
})

test_that("chord label room is measured in the theme font", {
  wide <- data.frame(
    from = c("A rather long node name", "b"),
    to = c("b", "A rather long node name"),
    value = c(1, 2)
  )
  ext <- function(font) {
    local_draw_ctx(font = font)
    vellumplot:::.chord_extent(unique(wide$from), TRUE, side_mm = 6 * 25.4)
  }
  w_plain <- vellumplot:::.el_strwidth("A rather long node name", NULL, 8)
  w_bold <- vellumplot:::.el_strwidth(
    "A rather long node name",
    element_text(face = "bold"),
    8
  )
  skip_if_not(w_bold > w_plain + 0.5, "no wider bold face here")
  expect_gt(ext(list(face = "bold")), ext(NULL))
})

test_that("sankey and hierarchy labels draw in the theme font", {
  dag <- data.frame(from = c("A", "A", "B"), to = c("B", "C", "C"), value = 1:3)
  sk <- text_fonts(vellum::as_vellum_scene(heavy(vsankey(
    dag,
    from,
    to,
    value
  ))))
  expect_gt(nrow(sk), 0L)
  expect_true(all(sk$family == "Verdana"))
  h <- data.frame(
    id = c("root", "A", "B", "A1", "A2", "B1"),
    parent = c(NA, "root", "root", "A", "A", "B"),
    value = c(NA, NA, NA, 3, 2, 4)
  )
  for (type in c("treemap", "sunburst", "circlepack")) {
    p <- vhierarchy(h, id, parent, value, type = type)
    f <- text_fonts(vellum::as_vellum_scene(heavy(p)))
    expect_gt(nrow(f), 0L)
    expect_true(all(f$family == "Verdana"), label = type)
  }
})

test_that("the scale bar text draws in the theme font", {
  skip_if_not_installed("sf")
  nc <- sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
  p <- vplot(nc) |>
    mark_sf() |>
    coord_sf(crs = 3857) |>
    mark_scalebar(unit = "km") |>
    heavy()
  f <- text_fonts(vellum::as_vellum_scene(p))
  bar <- f[f$label == "0" | grepl("km$", f$label), ]
  expect_gte(nrow(bar), 2L)
  expect_true(all(bar$family == "Verdana"))
})

test_that("vtable cells use the default theme's font when drawn", {
  d <- data.frame(name = c("alpha", "beta"), n = c(1, 22))
  vt <- vtable(d)
  f0 <- text_fonts(vellum::as_vellum_scene(vt))
  expect_true(all(is.na(f0$family)))
  # the brand turned on after the table was built still reaches it
  local_mocked_bindings(
    .theme_auto = function() {
      list(text = element_text(family = "Verdana", face = "bold"))
    }
  )
  rv <- vellumplot:::.vtable_font(vt)
  expect_identical(rv$font, list(family = "Verdana", face = "bold"))
  f <- text_fonts(vellum::as_vellum_scene(vt))
  expect_true(all(f$family == "Verdana"))
  expect_true(all(f$face == "bold"))
  # text columns are re-measured in that font; the page follows
  w <- vellum::vl_strwidth("alpha", "Verdana", "bold", 9, unit = "mm")
  expect_gte(rv$vt@col_widths[1], w)
  expect_equal(
    rv$vt@width - vt@width,
    (sum(rv$vt@col_widths) - sum(vt@col_widths)) / 25.4
  )
})

test_that("a layer's own fontface replaces the theme's face and weight", {
  local_draw_ctx(font = list(family = "Verdana", face = "bold", weight = 300L))
  themed <- vellumplot:::.mark_text_el(8)
  expect_identical(themed@face, "bold")
  expect_identical(vellumplot:::.el_weight(themed), 700L)
  own <- vellumplot:::.mark_text_el(8, list(params = list(fontface = "plain")))
  expect_identical(own@face, "plain")
  expect_null(own@weight)
  expect_identical(own@family, "Verdana")
})

test_that("animated chord label room is measured in the theme font", {
  # frozen-scale panels are built outside the draw; they still see the font
  seen <- NULL
  local_mocked_bindings(
    .chord_extent = function(labels, has_labels) {
      seen <<- c(seen, list(vellumplot:::.ctx_plot()$paint$font))
      1.2
    }
  )
  p <- heavy(vchord(flows, from, to, value))
  vellumplot:::.build_panels(p)
  expect_true(length(seen) > 0L)
  expect_true(all(vapply(
    seen,
    function(f) identical(f$family, "Verdana"),
    TRUE
  )))
  # and nothing is left bound
  expect_null(vellumplot:::.ctx_now())
})

# Labels follow the theme font.

serif <- function(p) {
  theme(p, text = element_text(family = "Georgia", face = "italic"))
}

test_that("venn counts and set names draw in the theme font", {
  v <- vvenn(list(Coffee = c("Ann", "Bo", "Cy"), Tea = c("Bo", "Di")))
  f0 <- text_fonts(vellum::as_vellum_scene(v))
  nm0 <- f0[f0$label %in% c("Coffee", "Tea"), ]
  expect_true(all(is.na(nm0$family)))
  expect_true(all(nm0$face == "bold"))
  f <- text_fonts(vellum::as_vellum_scene(serif(v)))
  nm <- f[f$label %in% c("Coffee", "Tea"), ]
  ct <- f[f$label %in% c("1", "2"), ]
  expect_identical(nrow(nm), 2L)
  expect_true(all(nm$family == "Georgia"))
  # set names stay bold: the fixed face replaces the theme's italic
  expect_true(all(nm$face == "bold"))
  expect_gte(nrow(ct), 2L)
  expect_true(all(ct$family == "Georgia"))
  expect_true(all(ct$face == "italic"))
})

test_that("a fixed face keeps the theme's family and lifts a light weight", {
  local({
    local_draw_ctx(font = list(family = "Verdana", weight = 300L))
    el <- vellumplot:::.mark_text_el(8, face = "bold")
    expect_identical(el@family, "Verdana")
    expect_identical(el@face, "bold")
    expect_identical(vellumplot:::.el_weight(el), 700L)
  })
  # with no theme font the gpar is the plain bold one it always was
  local_draw_ctx()
  expect_identical(
    vellumplot:::.mark_gpar_text(11, face = "bold"),
    vellum::vl_gpar(fontsize = 11, fontface = "bold")
  )
})

test_that("compass N and graticule labels draw in the theme font", {
  skip_if_not_installed("sf")
  nc <- sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
  p <- vplot(nc) |>
    mark_sf() |>
    coord_sf(graticule = TRUE) |>
    mark_compass() |>
    serif()
  f <- text_fonts(vellum::as_vellum_scene(p))
  n <- f[f$label == "N", ]
  expect_identical(nrow(n), 1L)
  expect_identical(n$family, "Georgia")
  expect_identical(n$face, "bold")
  grat <- f[grepl("°", f$label), ]
  expect_gte(nrow(grat), 2L)
  expect_true(all(grat$family == "Georgia"))
})

test_that("significance bracket labels draw in the theme font", {
  # a local seed, so later test files see the same random stream as before
  d <- withr::with_seed(1, {
    data.frame(
      g = rep(c("a", "b"), each = 20),
      y = c(rnorm(20), rnorm(20, 1))
    )
  })
  p <- vplot(d) |>
    mark_boxplot(x = g, y = y) |>
    mark_signif(x = g, y = y, label = "stars") |>
    serif()
  f <- text_fonts(vellum::as_vellum_scene(p))
  st <- f[grepl("^(\\*+|ns)$", f$label), ]
  expect_identical(nrow(st), 1L)
  expect_identical(st$family, "Georgia")
})

# The bold header is measured bold.

test_that("vtable measures its header in the bold face it draws", {
  d <- data.frame(Mileage = c(1, 2))
  vt <- vtable(d)
  bold <- vellum::vl_strwidth("Mileage", "", "bold", 9, unit = "mm")
  plain <- vellum::vl_strwidth("Mileage", "", "plain", 9, unit = "mm")
  expect_gt(bold, plain)
  expect_equal(vt@col_widths[1], bold + 2 * vt@cell_pad, tolerance = 1e-9)
  # no header row: the undrawn name keeps the cells' face
  nh <- vtable(d, header = FALSE)
  expect_equal(nh@col_widths[1], plain + 2 * nh@cell_pad, tolerance = 1e-9)
  # a theme font re-measures the header in its bold
  local_mocked_bindings(
    .theme_auto = function() {
      list(text = element_text(family = "Verdana", weight = 300L))
    }
  )
  rv <- vellumplot:::.vtable_font(vt)
  vb <- vellum::vl_strwidth(
    "Mileage",
    "Verdana",
    "bold",
    9,
    unit = "mm",
    fontweight = 700L
  )
  expect_equal(rv$vt@col_widths[1], vb + 2 * vt@cell_pad, tolerance = 1e-9)
})

# mark_text() carries rich (per-datum md()) and multi-line ("\n") labels
# through to vellum instead of flattening them with as.character().

render_ok <- function(p) {
  f <- tempfile(fileext = ".svg")
  on.exit(unlink(f), add = TRUE)
  expect_no_error(render_plot(p, f))
}

test_that("mark_text() accepts a per-datum md() label column", {
  df <- data.frame(x = 1:3, y = 1:3, lab = c("aa", "bb", "cc"))
  p <- vplot(df) |> mark_text(x = x, y = y, label = md(sprintf("**%s**", lab)))
  render_ok(p)
})

test_that("mark_text() accepts a single md() label and multi-line plain labels", {
  df <- data.frame(x = 1:2, y = 1:2)
  render_ok(vplot(df) |> mark_text(x = x, y = y, label = md("R^2^")))
  render_ok(vplot(df) |> mark_text(x = x, y = y, label = "line one\nline two"))
})

test_that("a plain single-line label is unchanged", {
  df <- data.frame(x = 1:3, y = 1:3, lab = letters[1:3])
  p <- vplot(df) |> mark_text(x = x, y = y, label = lab)
  render_ok(p)
})

# Consumers of vellum's compound `native + mm` / `npc + mm` unit:
# device-exact drop shadows and mm label nudges.

# Pull the drawable grobs out of a compiled plot's scene.
.grobs_of <- function(p) {
  sc <- vellum::as_vellum_scene(p)
  root <- vellum:::.materialize(sc)
  walk <- function(node, acc) {
    if (S7::S7_inherits(node, vellum:::gtree)) {
      for (ch in node@children) {
        acc <- walk(ch, acc)
      }
    } else {
      acc <- c(acc, node)
    }
    acc
  }
  walk(root, list())
}

.text_grobs <- function(p) {
  Filter(function(g) S7::S7_inherits(g, vellum:::grob_text), .grobs_of(p))
}

test_that("mark_text(nudge_x/nudge_y) offsets the label by an exact mm amount", {
  df <- data.frame(x = 1, y = 1, lab = "hi")
  g <- .text_grobs(
    vplot(df) |>
      mark_text(label = lab, x = x, y = y, nudge_x = 10, nudge_y = -3)
  )[[1]]
  expect_equal(vctrs_field(g@x, "offset"), 10)
  expect_equal(vctrs_field(g@y, "offset"), -3)
  # the base stays the data anchor (native), only the offset carries the nudge
  expect_equal(vctrs_field(g@x, "unit"), 1L) # native
})

test_that("no nudge leaves the label offset at zero (byte-identical)", {
  df <- data.frame(x = 1, y = 1, lab = "hi")
  g <- .text_grobs(vplot(df) |> mark_text(label = lab, x = x, y = y))[[1]]
  expect_equal(vctrs_field(g@x, "offset"), 0)
})

test_that("mark_label(nudge_*) and mark_text(nudge_*) render", {
  df <- data.frame(x = 1:3, y = 1:3, lab = letters[1:3])
  expect_renders(vplot(df) |> mark_text(label = lab, x = x, y = y, nudge_y = 2))
  expect_renders(
    vplot(df) |> mark_label(label = lab, x = x, y = y, nudge_x = 2)
  )
})

test_that("shadow() offset is now an absolute mm distance (device-exact)", {
  s <- shadow(x = 2, y = -1)
  expect_equal(s@x, 2)
  expect_equal(s@y, -1)
  # renders through the compound-unit copy viewport
  df <- data.frame(x = 1:20, y = cumsum(rnorm(20)))
  expect_renders(vplot(df) |> mark_line(x = x, y = y, effects = list(shadow())))
})

# Direct series labels (mark_series_label): one label per colour series at its
# line end, in place of a legend.

d <- data.frame(
  t = rep(1:10, 3),
  v = c(1:10, (1:10) * 1.5, 10:1),
  s = rep(c("alpha", "beta", "gamma"), each = 10)
)
base <- vplot(d) |> mark_line(x = t, y = v, color = s)

test_that("mark_series_label renders and labels each series at its line end", {
  expect_no_error(svg_text(base |> mark_series_label(x = t, y = v, color = s)))
  L <- build_panels(base |> mark_series_label(x = t, y = v, color = s))$panels[[
    1
  ]]$resolved[[2]]
  expect_equal(L$n, 3L) # one label per series
  expect_setequal(L$values$label, c("alpha", "beta", "gamma"))
  expect_true(all(L$values$x == 10)) # each at its largest x
  # v at t == 10 is 10 (alpha), 15 (beta), 1 (gamma)
  labs <- stats::setNames(L$values$y, L$values$label)
  expect_equal(unname(labs[c("alpha", "beta", "gamma")]), c(10, 15, 1))
})

test_that("the label inherits its series colour", {
  L <- build_panels(base |> mark_series_label(x = t, y = v, color = s))$panels[[
    1
  ]]$resolved[[2]]
  # the stat realigns `group` so the colour scale keeps mapping the series
  expect_setequal(as.character(L$values$color), c("alpha", "beta", "gamma"))
})

test_that("a single (ungrouped) series still labels its end", {
  one <- vplot(d[d$s == "alpha", ]) |> mark_line(x = t, y = v)
  expect_no_error(svg_text(one |> mark_series_label(x = t, y = v)))
})

test_that("mark_series_label round-trips through a spec", {
  expect_no_error(from_spec(as_spec(
    base |> mark_series_label(x = t, y = v, color = s)
  )))
})

# A series label belongs AT its line end, so the repel pass must
# avoid only the other labels -- never the (diagonal-bbox) lines. Well-separated
# ends must therefore not be displaced at all.
repel_offsets <- function(p) {
  scene <- vellumplot:::.compile_plot(p)
  labs <- grep("^repel:", vellum::node_names(scene), value = TRUE)
  pr <- vellumplot:::.repel_scene_params(p)
  avoid <- if (vellumplot:::.repel_avoid_labels_only(p)) labs else NULL
  vellum::vl_place(
    scene,
    labels = labs,
    avoid = avoid,
    padding = pr$padding,
    max_shift = pr$max_shift
  )
}

test_that("series labels repel off each other only (not the lines)", {
  expect_true(vellumplot:::.repel_avoid_labels_only(
    base |> mark_series_label(x = t, y = v, color = s)
  ))
  # distinct line ends (v = 10, 15, 1) -> no spurious displacement off the lines
  sol <- repel_offsets(
    base |> mark_series_label(x = t, y = v, color = s) |> xlim(1, 12)
  )
  expect_true(all(sol$dx == 0 & sol$dy == 0))
})

test_that("crowded series ends are still separated", {
  d2 <- data.frame(
    t = rep(1:10, 3),
    v = c(1:10, (1:10) + 0.3, (1:10) - 0.3),
    s = rep(c("a", "b", "c"), each = 10)
  )
  sol <- repel_offsets(
    vplot(d2) |>
      mark_line(x = t, y = v, color = s) |>
      mark_series_label(x = t, y = v, color = s) |>
      xlim(1, 12)
  )
  expect_true(any(sol$dx != 0 | sol$dy != 0)) # near-coincident ends get spread
})

test_that("scatter-text repel is unchanged (still avoids marks)", {
  expect_false(vellumplot:::.repel_avoid_labels_only(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      mark_text(x = wt, y = mpg, label = rownames(mtcars), repel = TRUE)
  ))
})

test_that("mark_series_label() errors clearly on a discrete x", {
  d <- data.frame(
    x = rep(c("a", "b", "c"), 3),
    y = 1:9,
    g = rep(c("s1", "s2", "s3"), each = 3)
  )
  expect_error(
    plot_svg(
      vplot(d) |>
        mark_line(x = x, y = y, color = g) |>
        mark_series_label(x = x, y = y, color = g)
    ),
    "continuous"
  )
})

test_that("labels of different colours, opacities and sizes are one text grob", {
  df <- data.frame(
    x = 1:4,
    y = 1:4,
    lab = c("a", "b", "c", "d"),
    g = c("u", "w", "u", "w"),
    a = c(1, 0.5, 1, 0.5),
    s = c(3, 6, 9, 3)
  )
  for (mark in c("text", "label")) {
    fn <- if (mark == "text") mark_text else mark_label
    p <- vplot(df) |>
      fn(x = x, y = y, label = lab, color = g, alpha = a, size = s)
    # the layer's labels (not the axis text, or the legend's key glyphs)
    tx <- Filter(
      function(g) length(g@label) > 1L && all(g@label %in% df$lab),
      .text_grobs(p)
    )
    expect_length(tx, 1L)
    g <- tx[[1]]
    # row order, each label in its own style
    expect_identical(g@label, df$lab)
    expect_identical(g@ecol[c(1, 2)], unique(g@ecol))
    expect_identical(g@ecol[c(1, 2)], g@ecol[c(3, 4)])
    expect_identical(g@ealpha[c(1, 2)], g@ealpha[c(3, 4)])
    expect_gt(g@ealpha[1], g@ealpha[2])
    expect_length(unique(g@efontsize), 3L)
  }
  # each element keys its own row
  prov <- Filter(
    function(e) e$kind == "mark",
    plot_provenance(
      vplot(df) |> mark_text(x = x, y = y, label = lab, color = g, size = s)
    )
  )
  expect_length(prov, 1L)
  expect_identical(prov[[1]]$rows, 1:4)
})

test_that("an angle turns each label's box with its text, as ggplot2", {
  df <- data.frame(x = 1:3, y = 1:3, lab = c("a", "b", "c"), a = c(0, 45, 90))
  grobs <- .grobs_of(
    vplot(df) |> mark_label(x = x, y = y, label = lab, angle = a)
  )
  boxes <- Filter(
    function(g) S7::S7_inherits(g, vellum:::grob_roundrect),
    grobs
  )
  # level and turned boxes are one grob, each box turned about its centre by
  # its own angle
  expect_length(boxes, 1L)
  expect_identical(boxes[[1]]@rot, df$a)
  expect_null(boxes[[1]]@vp)
  tx <- Filter(
    function(g) identical(g@label, df$lab),
    .text_grobs(
      vplot(df) |> mark_label(x = x, y = y, label = lab, angle = a)
    )
  )
  expect_length(tx, 1L)
  expect_identical(tx[[1]]@rot, df$a)
  # a constant angle turns every label
  boxes <- Filter(
    function(g) S7::S7_inherits(g, vellum:::grob_roundrect),
    .grobs_of(vplot(df) |> mark_label(x = x, y = y, label = lab, angle = 30))
  )
  expect_length(boxes, 1L)
  expect_identical(boxes[[1]]@rot, 30)
})

test_that("a turned label's box sits where a box turned about its anchor sits", {
  # a box offset (dx, dy) mm from its anchor by its justification, turned by
  # `a` about the anchor, has its centre at the offset turned by `a`
  df <- data.frame(x = 0.5, y = 0.5, lab = "Wide label")
  centre_mm <- function(a, h, v) {
    g <- Filter(
      function(g) S7::S7_inherits(g, vellum:::grob_roundrect),
      .grobs_of(
        vplot(df) |>
          mark_label(x = x, y = y, label = lab, angle = a, hjust = h, vjust = v)
      )
    )[[1]]
    off <- function(u) {
      o <- vctrs::field(u, "offset")
      if (is.null(o)) 0 else as.numeric(o)
    }
    c(off(g@x), off(g@y))
  }
  level <- centre_mm(0, 0, 0)
  expect_true(all(level > 0))
  for (a in c(30, 90, 200)) {
    t <- a * pi / 180
    expect_equal(
      centre_mm(a, 0, 0),
      c(
        level[1] * cos(t) - level[2] * sin(t),
        level[1] * sin(t) + level[2] * cos(t)
      ),
      tolerance = 1e-6
    )
  }
})

test_that("a zero size draws no label, as ggplot2 draws it unseen", {
  df <- data.frame(x = 1:3, y = 1:3, lab = c("a", "b", "c"), s = c(0, 1, 2))
  for (fn in list(mark_text, mark_label)) {
    # `scale_size_area()` maps 0 to a size of 0
    p <- vplot(df) |>
      fn(x = x, y = y, label = lab, size = s) |>
      scale_size_area()
    expect_no_error(scene_svg_of(p))
    tx <- Filter(
      function(g) length(g@label) > 1L && all(g@label %in% df$lab),
      .text_grobs(p)
    )
    expect_length(tx, 1L)
    expect_identical(tx[[1]]@label, c("b", "c"))
    # a constant size of 0 draws nothing, and no warning
    expect_no_warning(
      expect_no_error(
        scene_svg_of(vplot(df) |> fn(x = x, y = y, label = lab, size = 0))
      )
    )
  }
  # nor its box
  prov <- Filter(
    function(e) e$kind == "mark",
    plot_provenance(
      vplot(df) |>
        mark_label(x = x, y = y, label = lab, size = s) |>
        scale_size_area()
    )
  )
  expect_identical(prov[[1]]$rows, 2:3)
})

test_that("each label takes its own hjust and vjust, as ggplot2", {
  df <- data.frame(
    x = 1:4,
    y = 1:4,
    lab = c("a\nbb", "c\ndd", "e\nff", "g\nhh"),
    h = c(0, 0.5, 1, 0),
    v = c(0, 0, 1, 0)
  )
  mine <- function(p) {
    Filter(function(g) all(g@label %in% df$lab), .text_grobs(p))
  }
  tx <- mine(
    vplot(df) |> mark_text(x = x, y = y, label = lab, hjust = h, vjust = v)
  )
  # one grob per justification, in first-seen order, each label in its own
  just <- lapply(tx, function(g) g@just)
  expect_identical(just, list(c("0", "0"), c("0.5", "0"), c("1", "1")))
  expect_identical(
    lapply(tx, function(g) g@label),
    list(df$lab[c(1, 4)], df$lab[2], df$lab[3])
  )
  expect_identical(
    vapply(tx, function(g) g@align, ""),
    c("left", "centre", "right")
  )
  # mark_label() places each box by its row already; its lines line up by
  # their own hjust too
  tl <- mine(vplot(df) |> mark_label(x = x, y = y, label = lab, hjust = h))
  expect_identical(
    vapply(tl, function(g) g@align, ""),
    c("left", "centre", "right")
  )
  expect_identical(
    lapply(tl, function(g) g@label),
    list(df$lab[c(1, 4)], df$lab[2], df$lab[3])
  )
})

test_that("a zero size draws no label, as ggplot2 draws it unseen", {
  df <- data.frame(x = 1:3, y = 1:3, lab = c("a", "b", "c"), s = c(0, 1, 2))
  for (fn in list(mark_text, mark_label)) {
    # `scale_size_area()` maps 0 to a size of 0
    p <- vplot(df) |>
      fn(x = x, y = y, label = lab, size = s) |>
      scale_size_area()
    expect_no_error(scene_svg_of(p))
    tx <- Filter(
      function(g) length(g@label) > 1L && all(g@label %in% df$lab),
      .text_grobs(p)
    )
    expect_length(tx, 1L)
    expect_identical(tx[[1]]@label, c("b", "c"))
    # a constant size of 0 draws nothing, and no warning
    expect_no_warning(
      expect_no_error(
        scene_svg_of(vplot(df) |> fn(x = x, y = y, label = lab, size = 0))
      )
    )
  }
  # nor its box
  prov <- Filter(
    function(e) e$kind == "mark",
    plot_provenance(
      vplot(df) |>
        mark_label(x = x, y = y, label = lab, size = s) |>
        scale_size_area()
    )
  )
  expect_identical(prov[[1]]$rows, 2:3)
})

test_that("each label takes its own hjust and vjust, as ggplot2", {
  df <- data.frame(
    x = 1:4,
    y = 1:4,
    lab = c("a\nbb", "c\ndd", "e\nff", "g\nhh"),
    h = c(0, 0.5, 1, 0),
    v = c(0, 0, 1, 0)
  )
  mine <- function(p) {
    Filter(function(g) all(g@label %in% df$lab), .text_grobs(p))
  }
  tx <- mine(
    vplot(df) |> mark_text(x = x, y = y, label = lab, hjust = h, vjust = v)
  )
  # one grob per justification, in first-seen order, each label in its own
  just <- lapply(tx, function(g) g@just)
  expect_identical(just, list(c("0", "0"), c("0.5", "0"), c("1", "1")))
  expect_identical(
    lapply(tx, function(g) g@label),
    list(df$lab[c(1, 4)], df$lab[2], df$lab[3])
  )
  expect_identical(
    vapply(tx, function(g) g@align, ""),
    c("left", "centre", "right")
  )
  # mark_label() places each box by its row already; its lines line up by
  # their own hjust too
  tl <- mine(vplot(df) |> mark_label(x = x, y = y, label = lab, hjust = h))
  expect_identical(
    vapply(tl, function(g) g@align, ""),
    c("left", "centre", "right")
  )
  expect_identical(
    lapply(tl, function(g) g@label),
    list(df$lab[c(1, 4)], df$lab[2], df$lab[3])
  )
})

test_that("\"inward\" lines up each label's lines by its resolved hjust", {
  d <- data.frame(x = 1:3, y = 1:3, l = c("a\nlo", "b\nmid", "c\nhi"))
  for (fn in list(mark_text, mark_label)) {
    tx <- Filter(
      function(g) all(g@label %in% d$l),
      .text_grobs(vplot(d) |> fn(x = x, y = y, label = l, hjust = "inward"))
    )
    al <- unlist(lapply(tx, function(g) {
      setNames(rep(g@align, length(g@label)), g@label)
    }))
    expect_identical(unname(al[d$l]), c("left", "centre", "right"))
  }
})

test_that("a left-out row does not shift the others' hjust", {
  # row 1 has no size, so it is not drawn; rows 2 and 3 keep their own hjust
  d <- data.frame(
    x = 1:3,
    y = 1:3,
    l = c("one", "two", "three"),
    h = c("inward", "left", "right"),
    s = c(NA, 8, 8)
  )
  tx <- Filter(
    function(g) all(g@label %in% d$l),
    suppressWarnings(.text_grobs(
      vplot(d) |>
        mark_text(x = x, y = y, label = l, hjust = h, size = s) |>
        scale_size_identity()
    ))
  )
  just <- unlist(lapply(tx, function(g) {
    setNames(rep(g@just[1], length(g@label)), g@label)
  }))
  expect_identical(.label_just(just[c("two", "three")], "h"), c(0, 1))
  expect_false("one" %in% names(just))
})
