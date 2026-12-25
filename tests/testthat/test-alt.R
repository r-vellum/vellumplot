# Alt text: vellumplot authors an accessible name (plot title) + text alternative
# (plot_alt) and wires them into the compiled scene's title/desc, so every
# compiled plot is an accessible SVG. See R/alt.R.

test_that("plot_alt() auto-describes chart type, mappings, and n", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  alt <- plot_alt(p)
  expect_match(alt, "scatter plot", fixed = TRUE)
  expect_match(alt, "wt", fixed = TRUE) # x mapping
  expect_match(alt, "mpg", fixed = TRUE) # y mapping
  expect_match(alt, "colour shows hp", fixed = TRUE) # colour mapping
  expect_match(alt, "32 observations", fixed = TRUE) # nrow(mtcars)
})

test_that("labs(alt=) overrides the auto description", {
  manual <- "Heavier cars get fewer miles per gallon."
  p <- cars_pts() |> labs(alt = manual)
  expect_identical(plot_alt(p), manual)
})

test_that("axis-title overrides from labs() flow into the alt text", {
  p <- cars_pts() |> labs(x = "Weight (1000 lbs)", y = "Miles per gallon")
  alt <- plot_alt(p)
  expect_match(alt, "Weight (1000 lbs)", fixed = TRUE)
  expect_match(alt, "Miles per gallon", fixed = TRUE)
})

test_that("multiple marks are all named", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_smooth(x = wt, y = mpg)
  alt <- plot_alt(p)
  expect_match(alt, "scatter plot", fixed = TRUE)
  expect_match(alt, "smoothed-trend plot", fixed = TRUE)
})

test_that("the alt text of combined marks gives each mark its article", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_text(x = wt, y = mpg, label = cyl)
  expect_match(
    plot_alt(p),
    "^A plot combining a scatter plot and a text-label plot\\."
  )
  p3 <- p |> mark_area(x = wt, y = mpg)
  expect_match(
    plot_alt(p3),
    "a text-label plot, and an area chart.",
    fixed = TRUE
  )
})

test_that("a dot plot is described by its bins and stacks, not a count axis", {
  # ggplot2's geom_dotplot() bins mtcars$mpg into 16 bins, the tallest 5
  # dots high
  p <- vplot(mtcars) |> mark_dotplot(x = mpg)
  alt <- plot_alt(p)
  expect_match(alt, "^A dot plot\\.")
  expect_match(
    alt,
    "binned by mpg (horizontal axis) in 16 bins, the tallest stack 5 dots high",
    fixed = TRUE
  )
  expect_no_match(alt, "scatter|count")
  # the rendered SVG carries the same description
  svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(p))
  expect_match(svg, alt, fixed = TRUE)
  # under coord_flip() the bins run up the vertical axis
  expect_match(
    plot_alt(coord_flip(p)),
    "binned by mpg (vertical axis) in 16 bins",
    fixed = TRUE
  )
  # a faceted plot counts its bins over all its panels
  expect_match(
    plot_alt(facet_wrap(p, ~am)),
    "bins across the panels, the tallest stack",
    fixed = TRUE
  )
})

test_that("a dot plot under other layers keeps its bins and stacks sentence", {
  dots <- "binned by mpg (horizontal axis) in 16 bins, the tallest stack 5"
  # a reference line over the dots: the dot plot is the first layer
  alt <- plot_alt(
    vplot(mtcars) |> mark_dotplot(x = mpg) |> mark_rule(xintercept = 20)
  )
  expect_match(alt, dots, fixed = TRUE)
  expect_no_match(alt, "count")
  # an annotation layer drawn first does not count as the main layer
  p <- vplot(mtcars) |>
    mark_text(x = 20, y = 0.5, label = "mean") |>
    mark_dotplot(x = mpg)
  p@layers[[1]]@annotation <- TRUE
  expect_match(plot_alt(p), "It stacks dots binned by .* in 16 bins")
  # a scatter plot under a dot plot is the main layer
  alt <- plot_alt(
    vplot(mtcars) |> mark_point(x = mpg, y = wt) |> mark_dotplot(x = mpg)
  )
  expect_match(alt, "It plots wt (vertical axis) against mpg", fixed = TRUE)
})

test_that("faceting is reported", {
  p <- cars_pts() |> facet_wrap(~cyl)
  expect_match(plot_alt(p), "Faceted by cyl", fixed = TRUE)
})

test_that("grid faceting keeps rows and columns distinct in the alt text", {
  p <- cars_pts() |> facet_grid(cyl ~ am)
  expect_match(plot_alt(p), "Faceted by rows cyl, columns am", fixed = TRUE)
})

test_that("a compiled plot carries title (name) and alt (desc) in its SVG", {
  p <- cars_pts() |>
    labs(
      title = "Fuel economy",
      alt = "Weight versus fuel economy for 32 cars."
    )
  svg <- vellum::vl_scene_svg(as_vellum_scene(p))
  expect_match(svg, 'role="img"', fixed = TRUE)
  expect_match(svg, "<title", fixed = TRUE)
  expect_match(svg, "Fuel economy", fixed = TRUE)
  expect_match(svg, "<desc", fixed = TRUE)
  expect_match(svg, "Weight versus fuel economy for 32 cars.", fixed = TRUE)
})

test_that("an untitled plot still gets an auto description (accessible by default)", {
  p <- cars_pts()
  svg <- vellum::vl_scene_svg(as_vellum_scene(p))
  # no plot title -> no accessible name, but the auto alt is always present
  expect_no_match(svg, "<title", fixed = TRUE)
  expect_match(svg, "<desc", fixed = TRUE)
  expect_match(svg, "scatter plot", fixed = TRUE)
})

test_that("plot_alt() summarises a composition", {
  p1 <- cars_pts()
  p2 <- vplot(mtcars) |> mark_bar(x = cyl)
  alt <- plot_alt(hconcat(p1, p2))
  expect_match(alt, "composition of 2 plots", fixed = TRUE)
})

test_that("plot_alt() errors on a non-plot", {
  expect_error(plot_alt(mtcars), "PlotSpec")
})

test_that("auto-alt reports node/edge counts for a graph, not x/y axes", {
  skip_if_not_installed("igraph")
  skip_if_not_installed("graphlayouts")
  g <- igraph::make_ring(5)
  p <- vgraph(g) |> mark_edges() |> mark_nodes()
  alt <- plot_alt(p)
  expect_match(alt, "network graph", fixed = TRUE)
  expect_match(alt, "5 nodes and 5 edges", fixed = TRUE)
  expect_no_match(alt, "vertical axis", fixed = TRUE) # no meaningless x/y prose
  expect_no_match(alt, "observations", fixed = TRUE) # node count already stated
})

test_that("auto-alt mirrors scale_*(name=) in the axis title", {
  p <- cars_pts() |> scale_x_continuous(name = "Weight (tons)")
  expect_match(plot_alt(p), "Weight (tons)", fixed = TRUE)
})

test_that("auto-alt names the implicit count axis for a count bar", {
  p <- vplot(mtcars) |> mark_bar(x = factor(cyl))
  alt <- plot_alt(p)
  expect_match(alt, "count", fixed = TRUE)
  expect_match(alt, "factor(cyl)", fixed = TRUE)
})

test_that("auto-alt names the drawn axes under coord_flip()", {
  # coord_flip() draws the x scale up the side and y along the bottom, so the
  # description must say so -- it reads the same titles record as the axes.
  p <- cars_pts() |> coord_flip()
  alt <- plot_alt(p)
  expect_match(
    alt,
    "It plots wt (vertical axis) against mpg (horizontal axis)",
    fixed = TRUE
  )

  # The compiled scene's description agrees with the drawn axis titles.
  scene <- vellum::as_vellum_scene(p)
  expect_match(scene@desc, "wt (vertical axis)", fixed = TRUE)

  # A flipped count bar puts the implicit "count" axis along the bottom.
  bars <- vplot(mtcars) |>
    mark_bar(x = factor(cyl)) |>
    coord_flip()
  expect_match(
    plot_alt(bars),
    "It plots factor(cyl) (vertical axis) against count (horizontal axis)",
    fixed = TRUE
  )
})

test_that("auto-alt and the legend share one title, a lone fill included", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, fill = factor(cyl)) |>
    labs(fill = "Cylinders")
  expect_match(plot_alt(p), "colour shows Cylinders", fixed = TRUE)
  built <- build_panels(p)
  expect_identical(built$scales$fill$name, "Cylinders")
  expect_identical(built$titles$text[["fill"]], "Cylinders")
})

test_that("the titles record resolves scale name > labs > mapping", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    labs(x = "Weight", color = "from labs") |>
    scale_color_discrete(name = "from scale")
  tt <- vellumplot:::.plot_titles(p)
  expect_identical(tt$title[["x"]], "Weight")
  expect_identical(tt$title[["y"]], "mpg")
  expect_identical(tt$title[["color"]], "from scale")
  expect_identical(tt$default[["color"]], "from labs")
  expect_null(tt$text[["size"]]) # unmapped, unnamed
  expect_identical(c(tt$h, tt$v), c("x", "y"))
  expect_identical(c(tt$flip), FALSE)
})

test_that("plot_alt() names a guide's own title", {
  bc <- vplot(transform(mtcars, cyl = factor(cyl))) |>
    mark_point(x = wt, y = mpg, color = cyl)
  alt <- plot_alt(bc |> guides(colour = guide_legend(title = "MyTitle")))
  expect_match(alt, "colour shows MyTitle", fixed = TRUE)
  # over a scale name too, as the legend draws it
  alt <- plot_alt(
    bc |>
      scale_colour_discrete(name = "Name") |>
      guides(colour = guide_legend(title = "Guide"))
  )
  expect_match(alt, "colour shows Guide", fixed = TRUE)
  # a rich guide title by its plain text
  alt <- plot_alt(bc |> guides(colour = guide_legend(title = expression(beta))))
  expect_match(alt, "colour shows \u03b2", fixed = TRUE)
  # an axis guide's title
  alt <- plot_alt(bc |> guides(x = guide_axis(title = "Weight")))
  expect_match(alt, "against Weight", fixed = TRUE)
})

# The accessibility arc: CVD-simulated render, plot_lint(), pattern_hatch(),
# tagged-PDF furniture roles, and font pinning in the reproducibility manifest.

# ---- tagged-PDF furniture roles ---------------------------------------------

test_that("furniture carries decorative roles (PDF artifacts, not read aloud)", {
  svg <- scene_svg_of(cars_pts())
  # ticks + panel/plot backgrounds are role="presentation"; gridlines role="grid"
  # (both are treated as decorative by the PDF backend)
  expect_match(svg, 'role="presentation"')
  expect_match(svg, 'role="grid"')
})

# All `/Alt(...)` strings in a rendered PDF, as text. A PDF is binary, so scan the
# raw bytes (rawToChar on the whole file fails on embedded nuls / locale-invalid
# bytes); the structure entries here are not in compressed streams.
pdf_alts <- function(f) {
  pdf <- readBin(f, "raw", file.info(f)$size)
  hits <- grepRaw("/Alt(", pdf, fixed = TRUE, all = TRUE)
  vapply(
    hits,
    function(at) {
      tail <- pdf[at:min(length(pdf), at + 400L)]
      close <- grepRaw(")", tail, fixed = TRUE, all = FALSE)
      rawToChar(tail[seq_len(close)])
    },
    character(1)
  )
}

test_that("marks are artifacts: no internal id/repel handle is read aloud", {
  # Issue #145: every mark used to be tagged as its own PDF Figure whose
  # /Alt was its provenance id (or, for a repel label, its vl_place handle name),
  # so a screen reader announced "layer-1-line-g1", "repel:panel-1-1:2:0", ....
  # Marks now carry role = "presentation" (artifacts), leaving a single Figure
  # that carries the plot_alt() description.
  set.seed(1)
  d <- data.frame(
    x = rep(1:10, 3),
    y = c(1:10, (1:10) * 1.3, 10:1),
    g = rep(c("a", "b", "c"), each = 10),
    lab = rep(paste("pt", 1:10), 3)
  )
  p <- vplot(d) |>
    mark_line(x = x, y = y, color = g, data_id = g) |>
    mark_text(x = x, y = y, label = lab, repel = TRUE)
  f <- tempfile(fileext = ".pdf")
  render_plot(p, f)
  alts <- pdf_alts(f)

  # exactly one Figure Alt, and it is the plot description (not an internal id).
  # (`pdf_alts()` truncates at the first ")", and plot_alt() contains
  # "(vertical axis)", so match the paren-free head of the description.)
  expect_length(alts, 1L)
  alt_head <- trimws(sub("\\(.*", "", plot_alt(p)))
  expect_true(grepl(alt_head, alts[[1]], fixed = TRUE))
  # none of the internal identifiers surface
  expect_false(any(grepl("layer-", alts, fixed = TRUE)))
  expect_false(any(grepl("repel:", alts, fixed = TRUE)))
  expect_false(any(grepl("repelbg:", alts, fixed = TRUE)))
})

test_that("plot_alt() names each mark by its constructor, with the right article", {
  d <- mtcars
  d$g <- factor(d$cyl)
  pie <- data.frame(n = c(3, 5), part = c("a", "b"))
  first <- function(p) sub("\\. .*$", ".", plot_alt(p))
  cases <- list(
    "A scatter plot." = vplot(d) |> mark_point(x = wt, y = mpg),
    "An area chart." = vplot(d) |> mark_area(x = wt, y = mpg),
    "A density plot." = vplot(d) |> mark_density(x = mpg),
    "A histogram." = vplot(d) |> mark_histogram(x = mpg),
    "A frequency polygon." = vplot(d) |> mark_freqpoly(x = mpg),
    "A pie chart." = vplot(pie) |> mark_pie(value = n, fill = part),
    "A Q-Q plot." = vplot(d) |> mark_qq(sample = mpg),
    "An ECDF plot." = vplot(d) |> mark_ecdf(x = mpg),
    "A dot plot." = vplot(d) |> mark_dotplot(x = mpg),
    "A half-eye plot." = vplot(d) |> mark_halfeye(x = g, y = mpg),
    "A raincloud plot." = vplot(d) |> mark_raincloud(x = g, y = mpg),
    "A donut chart." = lapply(list(vplot(pie)), mark_donut, value = n)[[1]],
    "An interval plot." = vplot(d) |> mark_interval(x = g, y = mpg),
    "A function plot." = vplot(d) |> mark_function(fun = sin),
    "A filled 2-D density plot." = vplot(d) |>
      mark_density_2d_filled(x = wt, y = mpg),
    "An error-bar plot." = vplot(d) |>
      mark_errorbar(x = g, ymin = mpg - 1, ymax = mpg + 1),
    "A waffle chart." = vwaffle(pie, category = part, value = n),
    "A treemap." = vhierarchy(
      data.frame(id = c("r", "a", "b"), parent = c(NA, "r", "r"), value = 0:2),
      id = id,
      parent = parent,
      value = value,
      type = "treemap"
    )
  )
  for (want in names(cases)) {
    expect_identical(first(cases[[want]]), want)
  }
})

test_that("a pie's or donut's alt text describes its value and slices, not its axes", {
  d <- data.frame(n = c(3, 5, 2), part = c("a", "b", "c"))
  expect_identical(
    plot_alt(vplot(d) |> mark_pie(value = n, fill = part)),
    "A pie chart. Its slices show the share of n for each part. Based on 3 observations."
  )
  donut <- plot_alt(
    vplot(d) |>
      mark_donut(value = n, fill = part) |>
      labs(y = "Count", fill = "Part")
  )
  expect_match(
    donut,
    "Its slices show the share of Count for each Part.",
    fixed = TRUE
  )
  expect_no_match(donut, "axis|factor\\(1\\)")
  expect_match(
    plot_alt(vplot(d) |> mark_pie(value = n)),
    "Its slices show the share of n.",
    fixed = TRUE
  )
  # a colour beside the fill that splits the slices is still named
  expect_match(
    plot_alt(vplot(d) |> mark_pie(value = n, fill = part, color = n)),
    "for each part, where colour shows n.",
    fixed = TRUE
  )
})

test_that("only a fill or a discrete colour names a pie's slices", {
  d <- data.frame(n = c(3, 5, 2), part = c("a", "b", "c"))
  expect_match(
    plot_alt(vplot(d) |> mark_pie(value = n, color = part)),
    "Its slices show the share of n for each part.",
    fixed = TRUE
  )
  # a continuous colour shades the slices but does not name them
  cont <- plot_alt(vplot(d) |> mark_pie(value = n, color = n))
  expect_match(
    cont,
    "Its slices show the share of n, where colour shows n.",
    fixed = TRUE
  )
  expect_no_match(cont, "for each", fixed = TRUE)
})

test_that("text drawn over a pie keeps the pie's alt text", {
  d <- data.frame(n = c(3, 5, 2), part = c("a", "b", "c"))
  alt <- plot_alt(
    vplot(d) |>
      mark_pie(value = n, fill = part) |>
      mark_text(x = factor(1), y = n, label = n, position = "stack")
  )
  expect_match(
    alt,
    "Its slices show the share of n for each part.",
    fixed = TRUE
  )
  expect_no_match(alt, "axis|factor\\(1\\)")
})

test_that("the alt text article follows the sound of the phrase", {
  expect_identical(.with_article("area chart"), "an area chart")
  expect_identical(.with_article("ECDF plot"), "an ECDF plot")
  expect_identical(.with_article("Q-Q plot"), "a Q-Q plot")
  expect_identical(.with_article("heatmap"), "a heatmap")
  expect_identical(.with_article("Sankey diagram"), "a Sankey diagram")
  expect_identical(.with_article("compass"), "a compass")
  expect_identical(
    .with_article("significance brackets"),
    "significance brackets"
  )
})

test_that("every registered mark has an alt phrase", {
  for (spec in .mark_registry()) {
    expect_false(is.null(spec$phrase), label = spec$id)
  }
})

test_that("plot_alt() gives a plural phrase no article", {
  d <- mtcars
  d$g <- factor(d$cyl)
  p <- vplot(d) |> mark_signif(x = g, y = mpg, comparisons = list(c("4", "6")))
  expect_match(plot_alt(p), "^Significance brackets\\.")
})
