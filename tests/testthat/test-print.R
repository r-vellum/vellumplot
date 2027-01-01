# plot_data_uri() + adaptive knit_print.

p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))

test_that("adaptive knit_print emits inline SVG for HTML output", {
  skip_if_not_installed("knitr")
  testthat::local_mocked_bindings(
    is_html_output = function(...) TRUE,
    .package = "knitr"
  )
  out <- vellumplot:::.knit_print_plot(p)
  expect_s3_class(out, "knit_asis")
  expect_match(as.character(out), "<svg")
})

test_that("adaptive knit_print falls back to the device render otherwise", {
  skip_if_not_installed("knitr")
  testthat::local_mocked_bindings(
    is_html_output = function(...) FALSE,
    .package = "knitr"
  )
  pdf(NULL)
  on.exit(dev.off())
  expect_no_error(vellumplot:::.knit_print_plot(p))
})

test_that("printing or knitting a plot with a transition warns once that the still draws every state", {
  skip_if_not_installed("knitr")
  d <- data.frame(t = rep(1:2, each = 2), g = rep(c("a", "b"), 2), v = 1:4)
  anim <- vplot(d) |> mark_bar(x = g, y = v) |> transition_states(t)
  pdf(NULL)
  on.exit(dev.off())
  w <- testthat::capture_warnings(print(anim))
  expect_length(w, 1L)
  expect_snapshot(writeLines(w))
  expect_warning(print(p), NA)
  testthat::local_mocked_bindings(
    is_html_output = function(...) TRUE,
    .package = "knitr"
  )
  w <- testthat::capture_warnings(vellumplot:::.knit_print_plot(anim))
  expect_length(w, 1L)
  expect_warning(
    vellumplot:::.knit_print_plot(anim),
    class = "vellumplot_still_transition"
  )
  expect_warning(vellumplot:::.knit_print_plot(p), NA)
})

# Print `x` into a `w1` x `h1` inch device, then replay it in a `w2` x `h2`
# one (a resized Plots pane). Returns what vellum::vl_display() was given and the
# scenes its compile callback made.
print_resized <- function(x, w1, h1, w2, h2) {
  calls <- list()
  scenes <- list()
  real <- vellum::vl_display
  testthat::local_mocked_bindings(
    vl_display = function(scene, ..., compile = NULL) {
      calls[[length(calls) + 1L]] <<- list(
        scene = !missing(scene),
        compile = !is.null(compile)
      )
      if (is.null(compile)) {
        return(real(scene))
      }
      real(compile = function(width, height) {
        s <- compile(width, height)
        scenes[[length(scenes) + 1L]] <<- s
        s
      })
    },
    .package = "vellum"
  )
  f <- withr::local_tempfile(fileext = ".png")
  grDevices::png(f, w1, h1, units = "in", res = 72)
  grDevices::dev.control(displaylist = "enable")
  suppressWarnings(print(x))
  rec <- grDevices::recordPlot()
  grDevices::dev.off()
  grDevices::png(f, w2, h2, units = "in", res = 72)
  suppressWarnings(grDevices::replayPlot(rec))
  grDevices::dev.off()
  list(calls = calls, scenes = scenes)
}

long_bars <- function(...) {
  d <- data.frame(
    x = c(
      "A rather long category label",
      "Another long category label",
      "Third very long category name"
    ),
    y = c(3, 5, 2)
  )
  vplot(d, ...) |> mark_bar(x = x, y = y)
}

scene_labels <- function(s) {
  nodes <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
  nodes$label[nodes$kind == "text" & !is.na(nodes$label)]
}

test_that("print() lays a plot out again for each size the device takes", {
  r <- print_resized(long_bars(), 6, 4, 3, 3)
  expect_length(r$scenes, 2L)
  # the category labels' line breaks: in the narrow pane they wrap onto
  # more lines instead of overlapping (how many depends on the font)
  breaks <- function(s) {
    lab <- scene_labels(s)
    lab <- lab[grepl("^(A rather|Another|Third)", lab)]
    sum(lengths(regmatches(lab, gregexpr("\n", lab))))
  }
  expect_gt(breaks(r$scenes[[2]]), breaks(r$scenes[[1]]))
  expect_equal(
    vapply(
      r$scenes,
      function(s) utils::getFromNamespace(".to_inches", "vellum")(s@width),
      numeric(1)
    ),
    c(6, 3)
  )
})

test_that("print() with no device still compiles the plot, so its errors show", {
  while (grDevices::dev.cur() > 1L) {
    grDevices::dev.off()
  }
  bad <- vplot(mtcars) |> mark_point(x = wt, y = nonexistent_col)
  expect_error(print(bad))
  expect_error(print(hconcat(bad, bad)))
  expect_equal(unname(grDevices::dev.cur()), 1L)
})

test_that("print() keeps the size a plot was given", {
  r <- print_resized(long_bars(width = 6, height = 4), 6, 4, 3, 3)
  expect_equal(r$calls, list(list(scene = TRUE, compile = FALSE)))
  expect_length(r$scenes, 0L)
})

test_that("print() of a composition follows the device", {
  r <- print_resized(hconcat(long_bars(), long_bars()), 8, 4, 5, 3)
  expect_equal(r$calls, list(list(scene = FALSE, compile = TRUE)))
  expect_length(r$scenes, 2L)
})

# Knit `x` to HTML with the chunk options in `...`, under the
# document defaults `doc` (`knitr::opts_chunk`). As knitr does, a `fig.asp`
# (the chunk's, else the document's) sets the chunk's `fig.height`.
knit_html <- function(x, ..., doc = list()) {
  testthat::local_mocked_bindings(
    is_html_output = function(...) TRUE,
    .package = "knitr"
  )
  old_doc <- knitr::opts_chunk$get()
  old <- knitr::opts_current$get()
  on.exit(knitr::opts_chunk$restore(old_doc), add = TRUE)
  on.exit(knitr::opts_current$restore(old), add = TRUE)
  if (length(doc)) {
    do.call(knitr::opts_chunk$set, doc)
  }
  opts <- utils::modifyList(knitr::opts_chunk$get(), list(...))
  if (is.numeric(opts$fig.asp)) {
    opts$fig.height <- opts$fig.width * opts$fig.asp
  }
  do.call(knitr::opts_current$set, opts)
  as.character(vellumplot:::.knit_print_plot(x))
}
svg_root <- function(svg) regmatches(svg, regexpr("<svg[^>]*>", svg))

test_that("a plot without its own size takes the chunk's fig-width / fig-height", {
  skip_if_not_installed("knitr")
  # no fig size in the chunk: it fills the column, as before
  root <- svg_root(knit_html(p))
  expect_match(root, 'width="100%" height="100%"', fixed = TRUE)
  expect_no_match(root, "style=")
  expect_match(root, 'viewBox="0 0 576 384"', fixed = TRUE)
  # fig-width 3 and fig-height 2: laid out at 3 x 2 in, and no wider than that
  root <- svg_root(knit_html(p, fig.width = 3, fig.height = 2))
  expect_match(root, 'viewBox="0 0 288 192"', fixed = TRUE)
  expect_match(root, 'style="max-width:288px"', fixed = TRUE)
  expect_match(root, 'width="100%" height="100%"', fixed = TRUE)
  # only fig-width: the height stays the plot's own
  root <- svg_root(knit_html(p, fig.width = 8))
  expect_match(root, 'viewBox="0 0 768 384"', fixed = TRUE)
  expect_match(root, 'style="max-width:768px"', fixed = TRUE)
  # only fig-height: laid out taller, no width cap
  root <- svg_root(knit_html(p, fig.height = 6))
  expect_match(root, 'viewBox="0 0 576 576"', fixed = TRUE)
  expect_no_match(root, "style=")
  # a composition of unsized plots counts as unsized too
  comp <- hconcat(p, p)
  root <- svg_root(knit_html(comp, fig.width = 9, fig.height = 3))
  expect_match(root, 'viewBox="0 0 864 288"', fixed = TRUE)
  # a dimension given to vplot() keeps its value; the other follows the chunk
  wide <- vplot(mtcars, width = 5) |> mark_point(x = wt, y = mpg)
  root <- svg_root(knit_html(wide, fig.width = 3, fig.height = 2))
  expect_match(root, 'viewBox="0 0 480 192"', fixed = TRUE)
  expect_no_match(root, "max-width")
})

test_that("fig.asp sets the height from the width", {
  skip_if_not_installed("knitr")
  # a document-wide fig.asp leaves unsized plots alone
  root <- svg_root(knit_html(p, doc = list(fig.asp = 0.618)))
  expect_match(root, 'viewBox="0 0 576 384"', fixed = TRUE)
  expect_no_match(root, "style=")
  # ... until a chunk sets the width: the document's aspect then applies
  root <- svg_root(knit_html(p, fig.width = 5, doc = list(fig.asp = 0.5)))
  expect_match(root, 'viewBox="0 0 480 240"', fixed = TRUE)
  # a chunk fig.asp alone: the plot's own width times the aspect
  root <- svg_root(knit_html(p, fig.asp = 0.5))
  expect_match(root, 'viewBox="0 0 576 288"', fixed = TRUE)
  expect_no_match(root, "style=")
  # chunk fig.asp with fig.width
  # (an inch tall, the plot drops its x-axis title and warns)
  root <- suppressWarnings(svg_root(knit_html(
    p,
    fig.width = 4,
    fig.asp = 0.25
  )))
  expect_match(root, 'viewBox="0 0 384 96"', fixed = TRUE)
  expect_match(root, 'style="max-width:384px"', fixed = TRUE)
})

test_that("the width cap is in CSS pixels at any dpi", {
  skip_if_not_installed("knitr")
  hi <- vplot(mtcars, dpi = 300) |> mark_point(x = wt, y = mpg)
  root <- svg_root(knit_html(hi, fig.width = 4))
  expect_match(root, 'style="max-width:384px"', fixed = TRUE)
})

test_that("out.width becomes the figure's CSS width", {
  skip_if_not_installed("knitr")
  root <- svg_root(knit_html(p, out.width = "50%"))
  expect_match(root, 'style="width:50%"', fixed = TRUE)
  root <- svg_root(knit_html(p, out.width = "50%", fig.width = 3))
  expect_match(root, 'style="width:50%;max-width:288px"', fixed = TRUE)
  # also for a plot with its own size
  sized <- vplot(mtcars, width = 5, height = 2) |> mark_point(x = wt, y = mpg)
  root <- svg_root(knit_html(sized, out.width = 300))
  expect_match(root, 'style="width:300px"', fixed = TRUE)
  # knitr's own fill-in under fig.retina (fig.width * dpi) is not the author's
  root <- svg_root(knit_html(p, fig.retina = 2, dpi = 192, out.width = 7 * 96))
  expect_no_match(root, "style=")
})

test_that("a plot with its own size ignores the chunk's fig size", {
  skip_if_not_installed("knitr")
  sized <- vplot(mtcars, width = 5, height = 2) |> mark_point(x = wt, y = mpg)
  root <- svg_root(knit_html(sized, fig.width = 3, fig.height = 3))
  expect_match(root, 'viewBox="0 0 480 192"', fixed = TRUE)
  expect_no_match(root, "style=")
  # a size given as the default values still counts as given
  six <- vplot(mtcars, width = 6, height = 4) |> mark_point(x = wt, y = mpg)
  root <- svg_root(knit_html(six, fig.width = 3))
  expect_match(root, 'viewBox="0 0 576 384"', fixed = TRUE)
  expect_no_match(root, "style=")
  comp <- hconcat(p, p, width = 10, height = 3)
  root <- svg_root(knit_html(comp, fig.width = 3))
  expect_match(root, 'viewBox="0 0 960 288"', fixed = TRUE)
  expect_no_match(root, "style=")
  # a composition of sized plots is sized
  root <- svg_root(knit_html(hconcat(six, six), fig.width = 3))
  expect_match(root, 'viewBox="0 0 1152 384"', fixed = TRUE)
  # a chunk value equal to the document default sets nothing
  root <- svg_root(knit_html(p, fig.width = knitr::opts_chunk$get("fig.width")))
  expect_no_match(root, "style=")
})

test_that("summary() names a constant paint by the call that builds it", {
  d <- data.frame(g = c("a", "b"), n = c(1, 2))
  # wide enough that a long call stays on one line
  withr::local_options(cli.width = 200)
  layer_line <- function(fill) {
    out <- cli::cli_fmt(summary(
      vplot(d) |> mark_bar(x = g, y = n, fill = fill)
    ))
    grep("mark_bar", out, value = TRUE)
  }
  expect_match(
    layer_line(pattern_hatch(angle = 30)),
    "[fill = pattern_hatch(angle = 30)]",
    fixed = TRUE
  )
  expect_match(
    layer_line(pattern_stripe()),
    "[fill = pattern_stripe()]",
    fixed = TRUE
  )
  expect_match(
    layer_line(pattern_dot(color = "red", size = 2)),
    "[fill = pattern_dot(color = \"red\", size = 2)]",
    fixed = TRUE
  )
  expect_match(
    layer_line(vl_linear_gradient(c("red", "blue"))),
    "[fill = vl_linear_gradient(c(\"red\", \"blue\"))]",
    fixed = TRUE
  )
  expect_match(
    layer_line(vl_radial_gradient(c("white", "black"))),
    "[fill = vl_radial_gradient(c(\"white\", \"black\"))]",
    fixed = TRUE
  )
  # a gradient shows every argument that differs from its default
  expect_match(
    layer_line(vl_linear_gradient(
      c("red", "blue"),
      stops = c(0, 0.3),
      x2 = 0,
      y2 = 1,
      extend = "reflect"
    )),
    paste0(
      "[fill = vl_linear_gradient(c(\"red\", \"blue\"), stops = c(0, 0.3), ",
      "x2 = 0, y2 = 1, extend = \"reflect\")]"
    ),
    fixed = TRUE
  )
  expect_match(
    layer_line(vl_radial_gradient(
      c("red", "white", "blue"),
      fx = 0.2,
      fr = 0.1
    )),
    "[fill = vl_radial_gradient(c(\"red\", \"white\", \"blue\"), fx = 0.2, fr = 0.1)]",
    fixed = TRUE
  )
  expect_match(
    layer_line(vl_radial_gradient(c("red", "blue"), cx = 0.3)),
    "[fill = vl_radial_gradient(c(\"red\", \"blue\"), cx = 0.3)]",
    fixed = TRUE
  )
  # a hatch or pattern built in vellum has no recipe: its own constructor
  expect_match(
    layer_line(vellum::vl_hatch(angle = 0)),
    "[fill = vl_hatch(angle = 0)]",
    fixed = TRUE
  )
  tile <- list(vellum::vl_rect_grob(gp = vellum::vl_gpar(fill = "red")))
  expect_match(
    layer_line(vellum::vl_pattern(tile, width = 2, height = 2)),
    "[fill = vl_pattern()]",
    fixed = TRUE
  )
  # a plain colour is unchanged
  out <- cli::cli_fmt(summary(vplot(d) |> mark_bar(x = g, y = n, fill = "red")))
  expect_match(
    grep("mark_bar", out, value = TRUE),
    "[fill = red]",
    fixed = TRUE
  )
})

test_that("one plot knitted twice to HTML writes different SVG ids each time", {
  skip_if_not_installed("knitr")
  q <- p |> labs(title = "Fuel use")
  ids <- function(svg) {
    regmatches(svg, gregexpr('(?<![-\\w])id="[^"]+"', svg, perl = TRUE))[[1]]
  }
  a <- ids(knit_html(q))
  b <- ids(knit_html(q))
  # the title, description and clip ids are all there, and none repeats
  expect_true(any(grepl('-t"$', a)))
  expect_true(any(grepl('-d"$', a)))
  expect_true(any(grepl('-c0"$', a)))
  expect_length(intersect(a, b), 0L)
  # plot_svg() keeps ids derived from the content, so it stays reproducible
  expect_identical(plot_svg(q), plot_svg(q))
})

test_that("SVG ids name the chunk, so a cached chunk and a re-knit keep them distinct and stable", {
  skip_if_not_installed("knitr")
  dir <- withr::local_tempdir()
  rmd <- file.path(dir, "doc.Rmd")
  writeLines(
    c(
      "```{r setup, include = FALSE}",
      "p <- vellumplot::vplot(mtcars) |>",
      "  vellumplot::mark_point(x = wt, y = mpg) |>",
      "  vellumplot::labs(title = 'A')",
      "```",
      "```{r a, cache = TRUE}",
      "p",
      "p",
      "```",
      "```{r b}",
      "p",
      "```"
    ),
    rmd
  )
  testthat::local_mocked_bindings(
    is_html_output = function(...) TRUE,
    .package = "knitr"
  )
  knit_ids <- function() {
    withr::with_dir(dir, knitr::knit("doc.Rmd", "doc.md", quiet = TRUE))
    md <- readLines(file.path(dir, "doc.md"))
    unlist(regmatches(md, gregexpr('id="[^"]+-t"', md)))
  }
  first <- knit_ids() # chunk `a` runs and is cached
  second <- knit_ids() # chunk `a` replays from the cache
  expect_identical(first, c('id="vp-a-1-t"', 'id="vp-a-2-t"', 'id="vp-b-1-t"'))
  expect_identical(second, first)
})

test_that("a child document knitted inside a chunk continues its parent's SVG ids", {
  skip_if_not_installed("knitr")
  dir <- withr::local_tempdir()
  writeLines(c("```{r c1}", "p", "```"), file.path(dir, "child.Rmd"))
  writeLines(c("```{r c2}", "p", "```"), file.path(dir, "child2.Rmd"))
  writeLines(
    c(
      "```{r setup, include = FALSE}",
      "p <- vellumplot::vplot(mtcars) |>",
      "  vellumplot::mark_point(x = wt, y = mpg) |>",
      "  vellumplot::labs(title = 'A')",
      "```",
      "```{r x, results = 'asis'}",
      "p",
      "cat(knitr::knit_child('child.Rmd', quiet = TRUE))",
      "p",
      "```",
      "```{r y, child = 'child2.Rmd'}",
      "```",
      "```{r z}",
      "p",
      "```"
    ),
    file.path(dir, "parent.Rmd")
  )
  testthat::local_mocked_bindings(
    is_html_output = function(...) TRUE,
    .package = "knitr"
  )
  knit_ids <- function() {
    withr::with_dir(dir, knitr::knit("parent.Rmd", "parent.md", quiet = TRUE))
    md <- readLines(file.path(dir, "parent.md"))
    unlist(regmatches(md, gregexpr('id="[^"]+-t"', md)))
  }
  ids <- knit_ids()
  expect_setequal(
    ids,
    sprintf('id="vp-%s-t"', c("x-1", "c1-1", "x-2", "c2-1", "z-1"))
  )
  expect_false(anyDuplicated(ids) > 0)
  expect_identical(knit_ids(), ids)
})

test_that("chunk labels that are not ids as they stand keep apart in SVG ids", {
  expect_identical(.knit_id_label("fig-a"), "fig-a")
  odd <- vapply(c("fig a", "fig.a", "fig\u00e4"), .knit_id_label, "")
  expect_false(anyDuplicated(odd) > 0)
  expect_true(all(grepl("^[A-Za-z0-9_-]+$", odd)))
  expect_null(.knit_id_label(NULL))
})

test_that("summary() names each layer by the function that added it", {
  out <- cli::cli_fmt(summary(
    vplot(mtcars) |>
      mark_density(x = mpg) |>
      mark_qq(sample = mpg) |>
      mark_ecdf(x = mpg) |>
      mark_histogram(x = mpg)
  ))
  expect_true(any(grepl("mark_density(x = mpg)", out, fixed = TRUE)))
  expect_true(any(grepl("mark_qq(sample = mpg)", out, fixed = TRUE)))
  expect_true(any(grepl("mark_ecdf(x = mpg)", out, fixed = TRUE)))
  expect_true(any(grepl("mark_histogram(x = mpg)", out, fixed = TRUE)))
  pie <- vplot(data.frame(n = c(3, 5), part = c("a", "b"))) |>
    mark_pie(value = n, fill = part)
  expect_true(any(grepl("mark_pie(", cli::cli_fmt(summary(pie)), fixed = TRUE)))
})

test_that("summary() prints a facet grid with one margin as a valid formula", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  rows <- cli::cli_fmt(summary(p |> facet_grid(rows = vars(cyl))))
  expect_true(any(grepl("facet: grid(cyl ~ .)", rows, fixed = TRUE)))
  cols <- cli::cli_fmt(summary(p |> facet_grid(cols = vars(am, vs))))
  expect_true(any(grepl("facet: grid(. ~ am + vs)", cols, fixed = TRUE)))
})

test_that("summary() prints a constructor's own arguments", {
  pie <- data.frame(n = c(3, 5), part = c("a", "b"))
  out <- cli::cli_fmt(summary(vplot(pie) |> mark_pie(value = n, fill = part)))
  expect_true(any(grepl("mark_pie(value = n, fill = part)", out, fixed = TRUE)))
  expect_false(any(grepl("factor(1)", out, fixed = TRUE)))
  out <- cli::cli_fmt(summary(
    vplot(pie) |> mark_donut(value = n, fill = part, inner_radius = 0.6)
  ))
  expect_true(any(grepl(
    "mark_donut(value = n, fill = part)",
    out,
    fixed = TRUE
  )))
  # a raincloud is the one call that added its two layers
  d <- data.frame(g = rep(c("a", "b"), each = 10), v = 1:20)
  out <- cli::cli_fmt(summary(
    vplot(d) |>
      mark_raincloud(x = g, y = v) |>
      mark_raincloud(x = g, y = v, width = 0.2, color = g) |>
      mark_point(x = g, y = v)
  ))
  items <- grep("^\\W*mark_", out, value = TRUE)
  expect_length(items, 3L)
  expect_true(endsWith(items[1], "mark_raincloud(x = g, y = v)"))
  expect_match(
    items[2],
    "mark_raincloud(x = g, y = v, color = g) [width = 0.2]",
    fixed = TRUE
  )
  expect_match(items[3], "mark_point(x = g, y = v)", fixed = TRUE)
})

test_that("summary() prints braces in a layer, scale or label as they are", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    annotate("text", x = 3, y = 30, label = "{hi}") |>
    scale_x_continuous(name = "weight {t}") |>
    labs(title = "mpg {all}")
  out <- cli::cli_fmt(summary(p))
  expect_true(any(grepl("{own data}", out, fixed = TRUE)))
  expect_true(any(grepl("name=weight {t}", out, fixed = TRUE)))
  expect_true(any(grepl("title: mpg {all}", out, fixed = TRUE)))
})

test_that("a layer constructor called anonymously records itself", {
  pie <- data.frame(n = c(3, 5), part = c("a", "b"))
  p <- lapply(list(vplot(pie)), mark_donut, value = n, fill = part)[[1]]
  expect_identical(p@layers[[1]]@constructor, "mark_donut")
  p <- lapply(list(vplot(pie)), mark_pie, value = n, fill = part)[[1]]
  expect_identical(p@layers[[1]]@constructor, "mark_pie")
  d <- data.frame(g = rep(c("a", "b"), each = 10), v = 1:20)
  p <- vplot(d) |> mark_raincloud(x = g, y = v)
  expect_identical(
    vapply(p@layers, function(l) l@constructor, ""),
    c("mark_raincloud", "mark_raincloud")
  )
})

test_that("a layer records only a layer constructor, and only the package's own", {
  d <- data.frame(x = 1:3, y = c(2, 4, 3))
  # a constructor passed in under another name inside another export
  cc <- vconcat(
    (function(f) f(vplot(d), x = x, y = y))(mark_line),
    vplot(d) |> mark_point(x = x, y = y)
  )
  layer <- cc@plots[[1]]@layers[[1]]
  expect_identical(layer@constructor, "mark_line")
  # a user function named like an export
  theme_minimal <- function(p) {
    do.call(mark_point, list(p, x = quote(x), y = quote(y)))
  }
  expect_identical(
    theme_minimal(vplot(d))@layers[[1]]@constructor,
    "mark_point"
  )
  mark_line <- function(p) vellumplot::mark_area(p, x = x, y = y)
  expect_identical(mark_line(vplot(d))@layers[[1]]@constructor, "mark_area")
})

test_that("an interactive plot knits to vellumwidget's widget in HTML", {
  skip_if_not_installed("knitr")
  skip_if_not_installed("vellumwidget")
  testthat::local_mocked_bindings(
    is_html_output = function(...) TRUE,
    .package = "knitr"
  )
  # knitr prints a widget as HTML only in an HTML document
  old <- knitr::opts_knit$get("rmarkdown.pandoc.to")
  knitr::opts_knit$set(rmarkdown.pandoc.to = "html")
  withr::defer(knitr::opts_knit$set(rmarkdown.pandoc.to = old))
  tip <- vplot(mtcars) |> mark_point(x = wt, y = mpg, tooltip = cyl)
  out <- vellumplot:::.knit_print_plot(tip)
  expect_s3_class(out, "knit_asis")
  expect_match(as.character(out), "vellumwidget html-widget", fixed = TRUE)
  expect_false(grepl("^<svg", as.character(out)))
  # a selection or a filter makes a plot interactive too
  sel <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    select_point("pick")
  expect_match(
    as.character(vellumplot:::.knit_print_plot(sel)),
    "html-widget",
    fixed = TRUE
  )
  # a composition with one interactive cell
  comp <- concat(p, tip)
  expect_match(
    as.character(vellumplot:::.knit_print_plot(comp)),
    "html-widget",
    fixed = TRUE
  )
  # a static plot stays inline SVG
  expect_match(as.character(vellumplot:::.knit_print_plot(p)), "^<svg")
  # a chunk that asks for the widget gets it under a session option against
  withr::local_options(vellumplot.knit_widget = FALSE)
  expect_match(
    knit_html(tip, vellumplot.knit_widget = TRUE),
    "html-widget",
    fixed = TRUE
  )
})

test_that("the vellumplot.knit_widget option and chunk option keep the inline SVG", {
  skip_if_not_installed("knitr")
  tip <- vplot(mtcars) |> mark_point(x = wt, y = mpg, data_id = cyl)
  local_mocked_bindings(.knit_widget_installed = function() TRUE)
  expect_match(knit_html(tip, vellumplot.knit_widget = FALSE), "^<svg")
  withr::local_options(vellumplot.knit_widget = FALSE)
  expect_match(knit_html(tip), "^<svg")
})

test_that("an interactive plot knits as inline SVG to a markdown target", {
  skip_if_not_installed("knitr")
  tip <- vplot(mtcars) |> mark_point(x = wt, y = mpg, tooltip = cyl)
  local_mocked_bindings(.knit_widget_installed = function() TRUE)
  # github_document: knitr counts gfm as HTML unless it is excluded
  testthat::local_mocked_bindings(
    is_html_output = function(fmt = "gfm", excludes = NULL) {
      !fmt %in% excludes
    },
    .package = "knitr"
  )
  expect_false(vellumplot:::.knit_widget_wanted(tip))
  expect_match(as.character(vellumplot:::.knit_print_plot(tip)), "^<svg")
})

test_that("an interactive plot knits as inline SVG without vellumwidget", {
  skip_if_not_installed("knitr")
  tip <- vplot(mtcars) |> mark_point(x = wt, y = mpg, tooltip = cyl)
  local_mocked_bindings(.knit_widget_installed = function() FALSE)
  expect_match(knit_html(tip), "^<svg")
})

test_that("knitted widgets take the knit's SVG id prefix, so copies keep apart ids", {
  skip_if_not_installed("knitr")
  skip_if_not_installed("vellumwidget")
  skip_if_not(.widget_takes_id_prefix())
  old <- knitr::opts_knit$get("rmarkdown.pandoc.to")
  knitr::opts_knit$set(rmarkdown.pandoc.to = "html")
  withr::defer(knitr::opts_knit$set(rmarkdown.pandoc.to = old))
  tip <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, tooltip = cyl) |>
    labs(title = "A")
  title_ids <- function(html) {
    regmatches(html, gregexpr('id=\\\\"[^"\\\\]+-t\\\\"', html))[[1]]
  }
  one <- knit_html(tip, label = "wid")
  two <- knit_html(tip, label = "wid")
  expect_match(one, "html-widget", fixed = TRUE)
  expect_length(title_ids(one), 1L)
  expect_match(title_ids(one), "vp-wid-[0-9]+-t")
  expect_false(identical(title_ids(one), title_ids(two)))
})

test_that("a knitted widget leaves its ids to an older vellumwidget", {
  skip_if_not_installed("knitr")
  skip_if_not_installed("vellumwidget")
  args <- NULL
  local_mocked_bindings(.widget_takes_id_prefix = function() FALSE)
  local_mocked_bindings(
    as_widget = function(x, ...) {
      args <<- list(...)
      knitr::asis_output("widget")
    },
    .package = "vellumwidget"
  )
  knit_html(vplot(mtcars) |> mark_point(x = wt, y = mpg, tooltip = cyl))
  expect_false("render" %in% names(args))
})

test_that("a knitted widget is laid out at the chunk's figure size", {
  skip_if_not_installed("knitr")
  skip_if_not_installed("vellumwidget")
  seen <- NULL
  seen_width <- NULL
  local_mocked_bindings(
    as_widget = function(x, width = NULL, ...) {
      seen <<- x
      seen_width <<- width
      knitr::asis_output("widget")
    },
    .package = "vellumwidget"
  )
  tip <- vplot(mtcars) |> mark_point(x = wt, y = mpg, tooltip = cyl)
  knit_html(tip, fig.width = 3, fig.height = 2)
  expect_identical(c(seen@width, seen@height), c(3, 2))
  expect_null(seen_width)
  # a chunk's out-width sizes the widget
  knit_html(tip, out.width = "50%")
  expect_identical(seen_width, "50%")
  # a plot given a size keeps it
  knit_html(
    vplot(mtcars, width = 5, height = 4) |>
      mark_point(x = wt, y = mpg, tooltip = cyl),
    fig.width = 3,
    fig.height = 2
  )
  expect_identical(c(seen@width, seen@height), c(5, 4))
})
