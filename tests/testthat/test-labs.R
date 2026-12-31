# ---- spec storage ----------------------------------------------------------

test_that("labs() stores plot-level labels", {
  p <- cars_pts() |> labs(title = "T", subtitle = "S", caption = "C", tag = "A")
  expect_identical(p@labels$title, "T")
  expect_identical(p@labels$subtitle, "S")
  expect_identical(p@labels$caption, "C")
  expect_identical(p@labels$tag, "A")
})

test_that("repeated labs() calls merge, last value winning", {
  p <- cars_pts() |>
    labs(title = "a") |>
    labs(subtitle = "b") |>
    labs(title = "c")
  expect_identical(p@labels$title, "c")
  expect_identical(p@labels$subtitle, "b")
})

test_that("colour folds into the color key; fill keeps its own", {
  p1 <- cars_pts() |> labs(colour = "X")
  p2 <- cars_pts() |> labs(fill = "X")
  expect_identical(p1@labels$color, "X")
  expect_identical(p2@labels$fill, "X")
  expect_null(p2@labels$color)
  expect_null(p1@labels$colour)
  expect_null(p1@labels$fill)
})

test_that("labs() validates its inputs", {
  expect_error(labs(1, title = "x"), "PlotSpec")
  p <- cars_pts()
  expect_error(labs(p, foo = "x"))
})

# ---- title-override wiring & precedence -------------------------------------

test_that("labs() axis/legend overrides reach the trained scales", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    labs(x = "Weight", y = "Miles/gal", color = "Power")
  sc <- vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p))
  expect_identical(sc$x$name, "Weight")
  expect_identical(sc$y$name, "Miles/gal")
  expect_identical(sc$color$name, "Power")
})

test_that("labs(fill =) titles the fill scale, not the colour scale", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp, fill = hp) |>
    labs(fill = "Power")
  sc <- vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p))
  expect_identical(sc$fill$name, "Power")
  expect_identical(sc$color$name, "hp")
})

test_that("scale_*(name =) takes precedence over labs()", {
  p <- cars_pts() |>
    scale_x_continuous(name = "FromScale") |>
    labs(x = "FromLabs")
  sc <- vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p))
  expect_identical(sc$x$name, "FromScale")
})

test_that("labs(y =) overrides the bar 'count' default title", {
  base <- vplot(mtcars) |> mark_bar(x = factor(cyl))
  sc0 <- vellumplot:::.train_scales(base, vellumplot:::.resolve_layers(base))
  expect_identical(sc0$y$name, "count")

  withlab <- base |> labs(y = "Frequency")
  sc1 <- vellumplot:::.train_scales(
    withlab,
    vellumplot:::.resolve_layers(withlab)
  )
  expect_identical(sc1$y$name, "Frequency")
})

test_that("a density titles its density axis 'density', as ggplot2", {
  title <- function(p, aes) build_panels(p)$scales[[aes]]$name
  expect_identical(
    title(vplot(mtcars) |> mark_density(x = mpg), "y"),
    "density"
  )
  # along y, the density is on x
  expect_identical(
    title(vplot(mtcars) |> mark_density(y = mpg), "x"),
    "density"
  )
  expect_identical(title(vplot(mtcars) |> mark_density(y = mpg), "y"), "mpg")
  # labs() still wins
  expect_identical(
    title(vplot(mtcars) |> mark_density(x = mpg) |> labs(y = "d"), "y"),
    "d"
  )
  expect_match(
    plot_alt(vplot(mtcars) |> mark_density(x = mpg)),
    "plots density"
  )
})

# ---- layout bands ----------------------------------------------------------

test_that("absent labels add no band tracks", {
  p <- cars_pts()
  lay <- vellumplot:::.build_layout(
    build_panels(p),
    list(),
    p@labels
  )
  expect_true(is.na(lay$title_row))
  expect_true(is.na(lay$subtitle_row))
  expect_true(is.na(lay$caption_row))
  expect_true(is.na(lay$tag_row))
  expect_identical(lay$ncol_total, length(lay$widths))
})

test_that("present labels add bands that span the full width", {
  p <- cars_pts() |> labs(title = "T", caption = "C")
  lay <- vellumplot:::.build_layout(
    build_panels(p),
    list(),
    p@labels
  )
  expect_false(is.na(lay$title_row))
  expect_false(is.na(lay$caption_row))
  expect_true(is.na(lay$subtitle_row))
  # the title band sits above every panel row; caption below
  expect_lt(lay$title_row, min(lay$panel_row))
  expect_gt(lay$caption_row, max(lay$panel_row))
})

test_that("a tag sits in its own row above the title", {
  p <- cars_pts() |> labs(title = "T", tag = "A")
  lay <- vellumplot:::.build_layout(
    build_panels(p),
    list(),
    p@labels
  )
  expect_false(is.na(lay$tag_row))
  expect_lt(lay$tag_row, lay$title_row)
  expect_lt(lay$title_row, min(lay$panel_row))
})

# ---- rendering -------------------------------------------------------------

test_that("a title renders ink in the top band", {
  p <- cars_pts() |> labs(title = "A Title")
  img <- render_px(p)
  expect_true(has_ink(img, rows = c(0, 0.08), cols = c(0, 0.6)))
})

test_that("a caption renders ink in the bottom band", {
  p <- cars_pts() |> labs(caption = "a caption")
  img <- render_px(p)
  # caption sits in the bottom band, just above the plot.margin
  expect_true(has_ink(img, rows = c(0.85, 0.92), cols = c(0.4, 1)))
})

test_that("faceted plots with labs render", {
  expect_renders(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, color = hp) |>
      facet_wrap(~cyl) |>
      labs(title = "T", x = "Weight", color = "Power")
  )
})

test_that("concat carries per-plot labs", {
  a <- cars_pts() |> labs(title = "A")
  b <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8) |> labs(title = "B")
  expect_renders(hconcat(a, b))
})

# ---- box text: long title/subtitle/caption wrap to the page width ----------

# First row (top-down fraction) carrying any near-black ink across the width --
# the top of the drawn content (axis labels, ticks, points). A band that wraps
# to more lines reserves more height and pushes this down.
first_ink_row <- function(img, thresh = 0.3) {
  ink <- apply(img[,, 1:3, drop = FALSE] <= thresh, c(1, 2), all)
  which(apply(ink, 1, any))[1] / dim(img)[1]
}

test_that("a long subtitle wraps and reserves height (pushes content down)", {
  long <- paste(rep("wrap", 60), collapse = " ")
  base <- cars_pts(width = 6, height = 4)
  short_top <- first_ink_row(render_px(base |> labs(subtitle = "short")))
  long_top <- first_ink_row(render_px(base |> labs(subtitle = long)))
  # the wrapped (multi-line) subtitle reserves noticeably more vertical space
  expect_gt(long_top, short_top + 0.05)
})

test_that("a long caption wraps upward, reserving height below the panel", {
  long <- paste(rep("wrap", 60), collapse = " ")
  base <- cars_pts(width = 6, height = 4)
  # a long caption itself inks low, so measure the panel's grey floor: its
  # bottom edge rises when the caption band grows. Detect it as the last
  # *mostly-grey* row (the full-width panel band) rather than sampling one
  # column -- sparse caption text overlapping a single column varies with the
  # rendering font and gave a false floor low in the image.
  panel_floor <- function(sub) {
    img <- render_px(base |> labs(caption = sub))
    grey <- abs(img[,, 1] - img[,, 2]) < 0.03 &
      img[,, 1] > 0.85 &
      img[,, 1] < 0.97
    rows <- which(rowMeans(grey) > 0.5)
    rows[length(rows)] / dim(img)[1]
  }
  expect_lt(panel_floor(long), panel_floor("short") - 0.03)
})

test_that("labs(x = NULL) blanks the axis title; an unpassed arg is untouched", {
  p <- cars_pts()
  expect_identical(labs(p, x = NULL)@labels$x, "") # explicit NULL -> blank
  expect_identical(labs(p, x = "")@labels$x, "") # "" also blanks
  expect_identical(labs(p, x = "Weight")@labels$x, "Weight")
  expect_null(labs(p, y = "MPG")@labels$x) # x not passed -> not set
  expect_identical(labs(p, colour = NULL)@labels$color, "") # alias, explicit NULL
})

test_that("a NULL or empty title, subtitle, caption or tag keeps no band, as no labs() does", {
  p <- vplot(mtcars, width = 4, height = 2) |> mark_point(x = wt, y = mpg)
  box <- function(q) {
    pn <- drawn_panels(layout_scene(q))
    unlist(pn[, c("x0", "x1", "y0", "y1")])
  }
  none <- box(p)
  for (nm in c("title", "subtitle", "caption", "tag")) {
    for (v in list(NULL, "", character(0), c(a = ""), c("", ""))) {
      q <- do.call(labs, stats::setNames(list(p, v), c("plot", nm)))
      expect_near(box(q), none, 0.01, info = paste(nm, deparse(v)))
    }
    # an explicit NULL removes a label set before
    set <- do.call(labs, stats::setNames(list(p, "A label"), c("plot", nm)))
    unset <- do.call(labs, stats::setNames(list(set, NULL), c("plot", nm)))
    expect_null(unset@labels[[nm]], info = nm)
    expect_near(box(unset), none, 0.01, info = nm)
  }
  # likewise in a composition cell and for the figure's own bands
  comp <- hconcat(p, p, width = 8, height = 2)
  cell <- hconcat(
    p,
    p |> labs(caption = NULL, title = ""),
    width = 8,
    height = 2
  )
  fig <- compose_annotation(comp, title = "", caption = "")
  expect_near(box(cell), box(comp), 0.01)
  expect_near(box(fig), box(comp), 0.01)
})

test_that("a NULL or empty axis title keeps no track, as a blank axis title element does", {
  p <- vplot(mtcars, width = 4, height = 3) |> mark_point(x = wt, y = mpg)
  box <- function(q) {
    pn <- drawn_panels(layout_scene(q))
    unlist(pn[, c("x0", "x1", "y0", "y1")])
  }
  blank_x <- box(p |> theme(axis.title.x = element_blank()))
  blank_y <- box(p |> theme(axis.title.y = element_blank()))
  for (v in list(NULL, "", character(0), c(a = ""), c("", ""))) {
    expect_near(box(labs(p, x = v)), blank_x, 0.01, info = deparse(v))
    expect_near(box(labs(p, y = v)), blank_y, 0.01, info = deparse(v))
    expect_near(
      box(scale_x_continuous(p, name = v)),
      blank_x,
      0.01,
      info = deparse(v)
    )
  }
  # the panel grows into the room a title took
  expect_gt(blank_x[["y1"]], box(p)[["y1"]])
  expect_lt(blank_y[["x0"]], box(p)[["x0"]])

  # secondary axes: a NULL or empty name keeps no room for its title
  p2 <- p |>
    scale_x_continuous(sec.axis = sec_axis(~ . * 2, name = "top")) |>
    scale_y_continuous(sec.axis = dup_axis(name = "right"))
  blank_2 <- box(
    p2 |>
      theme(
        axis.title.x.top = element_blank(),
        axis.title.y.right = element_blank()
      )
  )
  for (v in list(NULL, "", character(0), c(a = ""), c("", ""))) {
    q <- p |>
      scale_x_continuous(sec.axis = sec_axis(~ . * 2, name = v)) |>
      scale_y_continuous(sec.axis = dup_axis(name = v))
    expect_near(box(q), blank_2, 0.01, info = deparse(v))
  }

  # likewise in composition cells
  comp <- function(a) vconcat(a, p, width = 4, height = 5)
  blank_cell <- box(comp(p |> theme(axis.title.x = element_blank())))
  for (v in list(NULL, "", character(0), c(a = ""), c("", ""))) {
    expect_near(box(comp(labs(p, x = v))), blank_cell, 0.01, info = deparse(v))
  }
})

test_that("an NA axis title keeps its track, as in ggplot2", {
  p <- vplot(mtcars, width = 4, height = 3) |> mark_point(x = wt, y = mpg)
  box <- function(q) {
    pn <- drawn_panels(layout_scene(q))
    unlist(pn[, c("x0", "x1", "y0", "y1")])
  }
  for (v in list(NA, NA_character_)) {
    expect_near(box(labs(p, x = v)), box(p), 0.01, info = deparse(v))
  }
})

test_that("labs() typesets a plotmath expression via vl_plotmath()", {
  p <- cars_pts() |>
    labs(x = expression(alpha^2), y = quote(beta[i]), title = "Plain")
  expect_s3_class(p@labels$x, "vellum::vellum_label")
  expect_identical(p@labels$x@tex, vellum::vl_plotmath(expression(alpha^2))@tex)
  expect_identical(p@labels$y@tex, vellum::vl_plotmath(expression(beta[i]))@tex)
  expect_identical(p@labels$title, "Plain")
  # The drawn axis title is the typeset label, not the deparsed source.
  svg <- plot_svg(p)
  # The alt text, <title> and <desc> read a plain rendering, not TeX source.
  expect_false(grepl("\\alpha", svg, fixed = TRUE))
  expect_match(plot_alt(p), "\u03b1^2 (horizontal axis)", fixed = TRUE)
  expect_match(plot_alt(p), "\u03b2_i (vertical axis)", fixed = TRUE)
  t <- plot_svg(p |> labs(title = expression(paste("Effect of ", mu))))
  expect_match(t, "<title[^>]*>Effect of \u03bc</title>")
})

test_that("labs() refuses an expression for alt and warns on a long one", {
  b <- cars_pts()
  expect_error(labs(b, alt = expression(alpha)), "must be plain text")
  expect_warning(
    p <- labs(b, x = expression(a, b)),
    "uses only the first element"
  )
  expect_identical(p@labels$x@text, "a")
  expect_error(
    spec_to_json(labs(b, x = expression(alpha))),
    "plotmath"
  )
})

test_that(".plotmath_plain() reads common plotmath", {
  pp <- vellumplot:::.plotmath_plain
  expect_identical(pp(quote(alpha^2)), "\u03b1^2")
  expect_identical(pp(quote(beta[i])), "\u03b2_i")
  expect_identical(pp(quote(R^2 == 0.75)), "R^2 = 0.75")
  expect_identical(pp(quote(list(a, b))), "a, b")
  expect_identical(pp(quote(hat(mu) * "/s")), "\u03bc\u0302/s")
  expect_identical(pp(quote(frac(1, 2))), "1/2")
  expect_identical(pp(quote(-x)), "-x")
})

test_that(".plotmath_plain() keeps the meaning of functions and symbols", {
  pp <- vellumplot:::.plotmath_plain
  # roots, accents and other functions keep their meaning
  expect_identical(pp(quote(sqrt(x))), "\u221ax")
  expect_identical(pp(quote(sqrt(x + 1))), "\u221a(x + 1)")
  expect_identical(pp(quote(sqrt(x, 3))), "\u221bx")
  expect_identical(pp(quote(bar(x))), "x\u0304")
  expect_identical(pp(quote(hat(beta))), "\u03b2\u0302")
  expect_identical(pp(quote(tilde(y))), "y\u0303")
  # on a script only the base takes the accent, and never a non-letter
  expect_identical(pp(quote(hat(beta[1]))), "\u03b2\u0302_1")
  expect_identical(pp(quote(tilde(x^2))), "x\u0303^2")
  expect_identical(pp(quote(bar(x + 1))), "x\u0304 + 1\u0304")
  expect_identical(pp(quote(f(x))), "f(x)")
  expect_identical(pp(quote(log(y, 10))), "log(y, 10)")
  expect_identical(pp(quote(abs(x))), "|x|")
  # styling still drops out
  expect_identical(pp(quote(bold(x) * italic(y))), "xy")
  # symbols read as their characters
  expect_identical(pp(quote(degree * C)), "\u00b0C")
  expect_identical(pp(quote(infinity)), "\u221e")
  expect_identical(pp(quote(paste("Temp (", degree, "C)"))), "Temp (\u00b0C)")
  # `~` and `~~` are spaces
  expect_identical(pp(quote(a ~ b)), "a b")
  expect_identical(pp(quote(a ~ ~b)), "a b")
  # operators read as their signs
  expect_identical(pp(quote(x %+-% y)), "x \u00b1 y")
  expect_identical(pp(quote(x %*% y)), "x\u00d7y")
  expect_identical(pp(quote(x <= y)), "x \u2264 y")
  expect_identical(pp(quote(x != y)), "x \u2260 y")
  expect_identical(pp(quote(x %->% y)), "x \u2192 y")
  # the reading reaches the alt text
  p <- cars_pts() |>
    labs(x = expression(sqrt(bar(x))), y = expression(degree * C))
  alt <- plot_alt(p)
  expect_match(alt, "\u221ax\u0304", fixed = TRUE)
  expect_match(alt, "\u00b0C", fixed = TRUE)
})

test_that(".plotmath_plain() reads braces, compound fractions and n-th roots", {
  pp <- vellumplot:::.plotmath_plain
  # braces group without showing; a grouped script longer than one character
  # is parenthesised
  expect_identical(pp(str2lang("x^{2}")), "x^2")
  expect_identical(pp(str2lang("x^{a + b}")), "x^(a + b)")
  expect_identical(pp(str2lang("beta[{ij}]")), "\u03b2_(ij)")
  expect_identical(pp(str2lang("{a} * b")), "ab")
  # a compound numerator or denominator is parenthesised
  expect_identical(pp(quote(frac(a + b, c))), "(a + b)/c")
  expect_identical(pp(quote(frac(1, 2 * pi))), "1/(2\u03c0)")
  expect_identical(pp(quote(over(x, y))), "x/y")
  # but not a plain number, nor an operand already in parentheses
  expect_identical(pp(quote(frac(10, 2))), "10/2")
  expect_identical(pp(quote(frac(-1.5, 20))), "-1.5/20")
  expect_identical(pp(quote(frac((a + b), c))), "(a + b)/c")
  # a fraction as a base is parenthesised, and a factor after it kept apart
  expect_identical(pp(quote(frac(a + b, c)^2)), "((a + b)/c)^2")
  expect_identical(pp(quote(frac(1, 2) * x)), "1/2 x")
  expect_identical(pp(quote(x * frac(1, 2))), "x 1/2")
  # an n-th root carries its index as a superscript
  expect_identical(pp(quote(sqrt(x, n))), "\u207f\u221ax")
  expect_identical(pp(quote(sqrt(x + 1, 5))), "\u2075\u221a(x + 1)")
  expect_identical(pp(quote(sqrt(x, 3))), "\u221bx")
  expect_identical(pp(quote(sqrt(x, q))), "(q)\u221ax")
})

# A scale name or guide title given as an expression is typeset as labs()
# typesets one, not drawn as its source text.
test_that("scale names and guide titles typeset plotmath", {
  b <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  p <- b |> scale_x_continuous(name = expression(alpha^2))
  nm <- p@scales[[1]]@name
  expect_s3_class(nm, "vellum::vellum_label")
  expect_identical(nm@tex, vellum::vl_plotmath(expression(alpha^2))@tex)
  expect_identical(nm@text, "\u03b1^2")
  expect_match(plot_alt(p), "\u03b1^2 (horizontal axis)", fixed = TRUE)
  # A quoted call too, and the guide title by guides() or the scale's guide.
  q <- b |> scale_y_continuous(name = quote(beta[i]))
  expect_identical(q@scales[[1]]@name@text, "\u03b2_i")
  g <- b |> guides(color = guide_legend(title = expression(gamma)))
  expect_s3_class(g@scales[[1]]@guide$title, "vellum::vellum_label")
  g2 <- b |>
    scale_x_continuous(guide = guide_axis(title = quote(gamma^2)))
  expect_identical(g2@scales[[1]]@guide$title@text, "\u03b3^2")
  a <- b |> guides(x = guide_axis(title = quote(delta)))
  expect_identical(a@scales[[1]]@guide$title@text, "\u03b4")
  s <- sec_axis(~ . * 2, name = expression(mu))
  expect_identical(s@name@text, "\u03bc")
  # The drawn title is the typeset label, not the source text.
  svg <- plot_svg(p |> guides(color = guide_legend(title = expression(gamma))))
  expect_false(grepl("alpha^2", svg, fixed = TRUE))
  expect_false(grepl(">gamma<", svg, fixed = TRUE))
  # Plain names are untouched; only the first element of an expression draws.
  expect_identical(
    (b |> scale_x_continuous(name = "Weight"))@scales[[1]]@name,
    "Weight"
  )
  expect_warning(
    w <- b |> scale_x_continuous(name = expression(a, b)),
    "first element"
  )
  expect_identical(w@scales[[1]]@name@text, "a")
})

# A vl_tex() title must not leak its TeX source into the alt text and the SVG's
# <title>/<desc>; they read it as plain text.
test_that("vl_tex() titles read as plain text in alt text and SVG", {
  p <- cars_pts() |>
    labs(
      title = vl_tex("\\alpha^{2} + \\frac{a}{b}"),
      x = vl_tex("\\mathrm{wt}\\ (10^3\\,\\mathrm{lb})"),
      y = vl_md("Fit $\\hat{y} = \\beta_{0}$ **now**")
    )
  alt <- plot_alt(p)
  expect_match(alt, "wt (10^3 lb) (horizontal axis)", fixed = TRUE)
  expect_match(alt, "Fit y = \u03b2_0 now (vertical axis)", fixed = TRUE)
  svg <- plot_svg(p)
  expect_match(svg, ">\u03b1^2 + a/b</title>", fixed = TRUE)
  expect_false(grepl("\\alpha", svg, fixed = TRUE))
  expect_false(grepl("\\mathrm", svg, fixed = TRUE))
  # vl_plotmath() labels read the same way.
  q <- cars_pts() |> labs(x = vl_plotmath("alpha^2"))
  expect_match(plot_alt(q), "\u03b1^2 (horizontal axis)", fixed = TRUE)
})

test_that(".tex_plain() reads common TeX", {
  tp <- vellumplot:::.tex_plain
  expect_identical(tp("\\alpha^{2}"), "\u03b1^2")
  expect_identical(tp("\\beta_{i}"), "\u03b2_i")
  expect_identical(tp("x^{ab}"), "x^(ab)")
  expect_identical(tp("\\frac{1}{n}"), "1/n")
  expect_identical(tp("\\frac{x+1}{2}"), "(x+1)/2")
  expect_identical(tp("\\sqrt{x}"), "\u221a(x)")
  expect_identical(tp("\\hat{y} = \\bar{x}"), "y = x")
  expect_identical(tp("a \\leq b \\times c"), "a \u2264 b \u00d7 c")
  expect_identical(tp("\\int_0^\\infty"), "\u222b_0^\u221e")
  expect_identical(tp("\\text{mean}\\,x"), "mean x")
  expect_identical(tp("\\{x\\}"), "{x}")
  expect_identical(tp("E = mc^2"), "E = mc^2")
  expect_identical(tp("\\left( a \\right)"), "( a )")
  expect_identical(tp("\\unknown x"), "unknown x")
  # Nested arguments keep their structure.
  expect_identical(tp("\\frac{\\alpha}{x^{2}}"), "\u03b1/(x^2)")
  expect_identical(tp("\\sqrt{x^{2}+1}"), "\u221a(x^2+1)")
  expect_identical(tp("\\sqrt[3]{x}"), "\u221b(x)")
  expect_identical(tp("\\sqrt[n]{x}"), "\u207f\u221a(x)")
  expect_identical(tp("a \\\\ b"), "a b")
})

test_that("vl_md() titles keep a literal or escaped $ as text", {
  rp <- vellumplot:::.rich_plain
  expect_identical(
    rp(vl_md("Costs from $5 to $10 per **unit**")),
    "Costs from $5 to $10 per unit"
  )
  expect_identical(rp(vl_md("Price \\$5 and $\\beta$")), "Price $5 and \u03b2")
  expect_identical(
    rp(vl_md("Growth $\\alpha^{2}$ in *2020*")),
    "Growth \u03b1^2 in 2020"
  )
  p <- cars_pts() |> labs(title = vl_md("Costs from $5 to $10 per **unit**"))
  expect_match(
    plot_svg(p),
    ">Costs from $5 to $10 per unit</title>",
    fixed = TRUE
  )
})

# Math labels (vl_tex(), vl_plotmath(), vl_md() with $...$) through every place a plot
# draws text. The typesetting is vellum's; these tests check that
# vellumplot passes the labels through un-coerced and that the plain-text seams
# (alt text, tooltips) carry the TeX source.

text_labels <- function(p) {
  s <- vellum::as_vellum_scene(p)
  nodes <- as.data.frame(vellum:::.scene_to_backend(s)$lint_table())
  nodes$label[nodes$kind == "text"]
}

d <- data.frame(
  x = 1:4,
  y = 1:4,
  g = rep(c("a", "b"), 2),
  f = rep(c("alpha[1]", "sqrt(beta)"), each = 2),
  lab = c("x^2", "hat(y)", "frac(1, n)", "bar(x)")
)

test_that("vl_tex() and vl_plotmath() are re-exported from vellum", {
  expect_identical(vl_tex, vellum::vl_tex)
  expect_identical(vl_plotmath, vellum::vl_plotmath)
})

test_that("math titles, axis and legend names draw as math", {
  p <- vplot(d) |>
    mark_point(x = x, y = y, colour = g) |>
    labs(
      title = vl_md("mass $m_e$ in **kg**"),
      subtitle = vl_tex("\\frac{a}{b}"),
      caption = vl_plotmath("sum(x[i], i==1, n)"),
      x = vl_tex("x_i"),
      y = vl_tex("\\sqrt{y}"),
      colour = vl_tex("\\beta_g")
    )
  labs <- text_labels(p)
  for (src in c(
    "mass $m_e$ in kg",
    "\\frac{a}{b}",
    "x_i",
    "\\sqrt{y}",
    "\\beta_g"
  )) {
    expect_true(src %in% labs, label = src)
  }
  expect_no_error(render_px(p))
})

test_that("a discrete legend takes a list of rich labels", {
  p <- vplot(d) |>
    mark_point(x = x, y = y, colour = g) |>
    scale_colour_discrete(labels = list(vl_tex("\\alpha"), "plain"))
  labs <- text_labels(p)
  expect_true("\\alpha" %in% labs)
  expect_true("plain" %in% labs)
  expect_false("<object>" %in% labs)
  # Named by level, too: unnamed levels keep their name.
  p2 <- vplot(d) |>
    mark_point(x = x, y = y, colour = g) |>
    scale_colour_discrete(labels = list(b = vl_tex("\\frac{1}{2}")))
  expect_true(all(c("a", "\\frac{1}{2}") %in% text_labels(p2)))
  # The legend measures the formula, not a placeholder string.
  expect_gt(vellumplot:::.mm_tw(list(vl_tex("\\frac{1}{2}xxxxxxxx")), 10), 0)
})

test_that("manual scales take a list of rich labels", {
  p <- vplot(d) |>
    mark_point(x = x, y = y, colour = g, shape = g) |>
    scale_colour_manual(
      values = c("red", "blue"),
      labels = list(vl_tex("\\sigma = 1"), "plain")
    ) |>
    scale_shape_manual(
      values = c(16, 17),
      labels = list(vl_tex("\\sigma = 1"), "plain")
    )
  labs <- text_labels(p)
  expect_true("\\sigma = 1" %in% labs)
  expect_true("plain" %in% labs)
  expect_false("<object>" %in% labs)
  expect_no_error(render_px(p))
  expect_error(
    vplot(d) |> scale_colour_manual(values = "red", labels = list(1, 2)),
    "list of labels"
  )
})

test_that("legend swatch tooltips carry the label's text", {
  d$id <- seq_len(nrow(d))
  p <- vplot(d) |>
    mark_point(x = x, y = y, colour = g, data_id = id) |>
    scale_colour_discrete(labels = list(vl_tex("\\alpha"), "b*c*"))
  el <- scene_model_of(p)$elements
  sw <- el[!is.na(el$key) & grepl("^legend:", el$key), ]
  tt <- vapply(sw$meta, function(m) m[["tooltip"]] %||% NA_character_, "")
  expect_setequal(tt, c("\\alpha", "b*c*"))
})

test_that("plain strings beside rich labels are drawn literally", {
  lits <- c("b*c*", "under_score_x_", "$x$ cost", "**no**")
  p <- vplot(d) |>
    mark_point(x = x, y = y, colour = g) |>
    scale_colour_discrete(labels = list(vl_tex("\\alpha"), lits[1]))
  expect_true("b*c*" %in% text_labels(p))
  for (x in lits) {
    labs <- list(vl_tex("\\alpha"), x)
    expect_equal(
      vellumplot:::.mm_tw(labs, 10),
      max(
        vellumplot:::.mm_tw(vl_tex("\\alpha"), 10),
        vellumplot:::.mm_tw(x, 10)
      ),
      tolerance = 1e-6
    )
  }
  # NA and "" entries draw nothing and do not fail.
  p <- vplot(d) |>
    mark_point(x = x, y = y, colour = g) |>
    scale_colour_discrete(labels = list(vl_tex("\\alpha"), NA))
  expect_no_error(render_px(p))
  d3 <- data.frame(x = 1:3, y = 1:3, g = c("a", "b", "c"))
  p <- vplot(d3) |>
    mark_point(x = x, y = y, colour = g) |>
    scale_colour_discrete(labels = list(vl_tex("\\alpha"), NA, ""))
  expect_no_error(render_px(p))
})

test_that("mixed rich / plain label lists draw every label in text marks", {
  d3 <- data.frame(x = 1:3, y = 1:3)
  p <- vplot(d3) |>
    mark_text(x = x, y = y, label = list(vl_tex("\\beta"), "b", vl_md("*c*")))
  labs <- text_labels(p)
  expect_true(all(c("\\beta", "b", "c") %in% labs))
  expect_false(any(grepl("object", labs)))
  p <- vplot(d3) |>
    mark_point(x = x, y = y) |>
    annotate("text", x = 1:2, y = 2, label = list(vl_tex("\\beta"), "plain"))
  labs <- text_labels(p)
  expect_true(all(c("\\beta", "plain") %in% labs))
  expect_false(any(grepl("object", labs)))
})

test_that("mark_label(parse = TRUE) draws nothing for an NA label", {
  d3 <- data.frame(x = 1:3, y = 1:3, f = c("alpha", NA, "beta"))
  p <- vplot(d3) |> mark_label(x = x, y = y, label = f, parse = TRUE)
  kinds <- function(p) {
    s <- vellum:::.scene_to_backend(vellum::as_vellum_scene(p))
    as.data.frame(s$lint_table())$kind
  }
  # Two background boxes for the two labels, none for the NA row.
  expect_equal(sum(kinds(p) == "roundrect"), 2L)
  labs <- text_labels(p)
  expect_true(all(c("\\alpha", "\\beta") %in% labs))
  expect_false("" %in% labs)
})

test_that("mark_text() and mark_label() parse plotmath with parse = TRUE", {
  p <- vplot(d) |> mark_text(x = x, y = y, label = lab, parse = TRUE)
  labs <- text_labels(p)
  expect_true(all(c("x^{2}", "\\hat{y}", "\\frac{1}{n}", "\\bar{x}") %in% labs))
  p <- vplot(d) |> mark_label(x = x, y = y, label = lab, parse = TRUE)
  expect_true("\\frac{1}{n}" %in% text_labels(p))
  expect_no_error(render_px(p))
  # Without parse the strings are drawn as they are.
  p <- vplot(d) |> mark_text(x = x, y = y, label = lab)
  expect_true("frac(1, n)" %in% text_labels(p))
  expect_error(
    vplot(d) |> mark_text(x = x, y = y, label = lab, parse = "yes"),
    "parse"
  )
})

test_that("mark_label() takes rich labels, one or one per row", {
  p <- vplot(d) |>
    mark_label(x = x, y = y, label = vl_tex(c("a_1", "b_2", "c_3", "d_4")))
  expect_true(all(c("a_1", "d_4") %in% text_labels(p)))
  p <- vplot(d) |> mark_label(x = x, y = y, label = vl_tex("\\pi"))
  expect_equal(sum(text_labels(p) == "\\pi"), 4L)
})

test_that("annotate() takes a rich label", {
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    annotate("text", x = 2, y = 3, label = vl_tex("\\int_0^1 f")) |>
    annotate("label", x = 3, y = 2, label = vl_md("$\\Delta t$ small"))
  labs <- text_labels(p)
  expect_true("\\int_0^1 f" %in% labs)
  expect_true("$\\Delta t$ small" %in% labs)
})

test_that("label_parsed() typesets facet strips as plotmath", {
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    facet_wrap(~f, labeller = label_parsed)
  labs <- text_labels(p)
  expect_true(all(c("\\alpha_{1}", "\\sqrt{\\beta}") %in% labs))
  expect_no_error(render_px(p))
  # A grid with two variables on one side stacks them, or joins them as
  # plotmath's list() with multi_line = FALSE.
  d2 <- transform(d, h = rep(c("x[1]", "x[2]"), 2))
  p <- vplot(d2) |>
    mark_point(x = x, y = y) |>
    facet_grid(f + h ~ ., labeller = label_parsed)
  expect_no_error(render_px(p))
  # Stacked lines never overlap: the strip's box is at least the two line
  # boxes plus TeX's lineskip (0.1 em).
  h <- function(l) vellum::vl_strheight(l, fontsize = 10, unit = "pt")
  st <- vellumplot:::.stack_strip_lines(
    list(vl_plotmath("frac(1, n)"), vl_plotmath("beta"))
  )
  expect_gte(
    h(st),
    h(vl_md("$\\frac{1}{n}$")) + h(vl_md("$\\beta$")) + 1 - 1e-6
  )
  d4 <- data.frame(x = 1:2, y = 1:2, g = "frac(1, n)", h = "beta")
  p <- vplot(d4) |>
    mark_point(x = x, y = y) |>
    facet_wrap(~ g + h, labeller = label_parsed)
  expect_no_error(render_px(p))
  # A `$` in a value survives the stacking.
  d5 <- data.frame(x = 1:2, y = 1:2, g = c("'a$'", "'$'"), h = "beta")
  p <- vplot(d5) |>
    mark_point(x = x, y = y) |>
    facet_wrap(~ g + h, labeller = label_parsed)
  labs <- text_labels(p)
  expect_true(any(grepl("a\\$", labs, fixed = TRUE)))
  expect_no_error(render_px(p))
  out <- label_parsed(data.frame(a = "alpha", b = "beta"), multi_line = FALSE)
  expect_equal(out[[1]][[1]]@tex, "\\alpha, \\beta")
  # It survives the spec.
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    facet_wrap(~f, labeller = label_parsed)
  back <- from_spec(as_spec(p))
  expect_true("\\alpha_{1}" %in% text_labels(back))
})

test_that("alt text and the accessible name use the labels' source", {
  p <- vplot(d) |>
    mark_point(x = x, y = y, colour = g) |>
    labs(
      title = vl_tex("E = mc^2"),
      x = vl_tex("x_i"),
      colour = vl_md("*group*")
    )
  expect_equal(vellumplot:::.alt_name(p@labels), "E = mc^2")
  alt <- vellumplot:::.plot_alt(p)
  expect_match(alt, "x_i", fixed = TRUE)
  expect_match(alt, "colour shows group", fixed = TRUE)
})

# Rich-text (vl_md()) labels in titles, axis names, and legend names. The drawing
# path is vellum's; these tests assert vellumplot threads the vl_md() object through
# without coercing it to a string and that layout/print stay sound.

test_that("vl_md() is re-exported and yields a rich-text label", {
  lab <- vl_md("**bold** ^2^")
  expect_false(is.character(lab))
  expect_true(inherits(lab, "vellum::vellum_md_label"))
})

test_that("scale_*(name = vl_md()) reaches the trained scale un-coerced", {
  p <- cars_pts() |> scale_x_continuous(name = vl_md("*weight*"))
  sc <- vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p))
  expect_false(is.character(sc$x$name))
  expect_true(inherits(sc$x$name, "vellum::vellum_md_label"))
})

test_that("labs(title = vl_md()) reaches spec@labels un-coerced", {
  p <- cars_pts() |> labs(title = vl_md("**Fuel** economy"))
  expect_false(is.character(p@labels$title))
  expect_true(inherits(p@labels$title, "vellum::vellum_md_label"))
})

test_that("a rich title renders ink in the top band", {
  p <- cars_pts() |> labs(title = vl_md("**A** rich title"))
  img <- render_px(p)
  expect_true(has_ink(img, rows = c(0, 0.08), cols = c(0, 0.6)))
})

test_that("a rich axis title renders the plot without error", {
  p <- cars_pts() |> labs(y = vl_md("Efficiency (mi gal^-1^)"))
  expect_no_error(render_px(p))
})

test_that("legend width is finite/positive with a rich legend name", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    labs(color = vl_md("*cylinders*"))
  built <- build_panels(p)
  guides <- vellumplot:::.legend_guides(built$scales)
  rt <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())
  w <- vellumplot:::.legend_width(guides, rt)
  expect_true(vctrs_field(w, "value") > 0)
  expect_no_error(vellumplot:::.build_layout(built, guides, p@labels, rt))
})

test_that(".mm_tw_any() measures a rich vl_md() title (not zero)", {
  # A rich vl_md() title must not measure as 0mm (as.character() on the md
  # object throws), or the legend reserves no room for it and the drawn title
  # clips. It measures via vl_strwidth()'s rich path.
  fs <- 11
  w <- vellumplot:::.mm_tw_any(vl_md("Power (hp m^2^)"), fs)
  expect_gt(w, 0)
  # Close to the plain-text width (superscript is the only markup); certainly not
  # the near-zero the old bug produced.
  expect_gt(w, vellumplot:::.mm_tw("Power", fs))
})

test_that("a wide rich legend title widens the legend column", {
  narrow <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    labs(color = vl_md("*c*"))
  wide <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    labs(color = vl_md("Power (hp m^2^) per unit **mass**"))
  rt <- vellumplot:::.resolve_theme(vellumplot:::.theme_default())
  lw <- function(p) {
    built <- build_panels(p)
    guides <- vellumplot:::.legend_guides(built$scales)
    vctrs_field(vellumplot:::.legend_width(guides, rt), "value")
  }
  expect_gt(lw(wide), lw(narrow))
})

test_that("summary()/print() tolerate rich labels", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_x_continuous(name = vl_md("*x*")) |>
    labs(title = vl_md("**T**"), color = vl_md("_c_"))
  expect_no_error(capture.output(summary(p)))
  expect_no_error(capture.output(print(p)))
})

test_that("plain-string titles still render ink (fast path unchanged)", {
  p <- cars_pts() |> labs(title = "A Plain Title")
  img <- render_px(p)
  expect_true(has_ink(img, rows = c(0, 0.08), cols = c(0, 0.6)))
})
