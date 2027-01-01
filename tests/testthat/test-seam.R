# Compile-level tests: the spec compiles to a vellum scene and trains sensible
# scales (no pixel inspection here).

test_that("as_vellum_scene() returns a vellum scene", {
  p <- cars_pts()
  sc <- vellum::as_vellum_scene(p)
  expect_true(inherits(sc, "vellum::vellum_scene"))
})

test_that("render_plot() writes a PNG; vl_render() dispatches through the seam", {
  p <- cars_pts()
  f1 <- local_tempfile(fileext = ".png")
  render_plot(p, f1)
  expect_true(file.exists(f1) && file.info(f1)$size > 0)

  f2 <- local_tempfile(fileext = ".png")
  vellum::vl_render(p, f2)
  expect_true(file.exists(f2) && file.info(f2)$size > 0)
})

test_that("render_plot() writes the size it is given, in its units", {
  skip_if_not_installed("png")
  p <- cars_pts()
  f <- local_tempfile(fileext = ".png")
  png_dim <- function() dim(png::readPNG(f))[2:1]
  render_plot(p, f, width = 10, height = 5, units = "cm", dpi = 254)
  expect_identical(png_dim(), c(1000L, 500L))
  render_plot(p, f, width = 50, height = 25, units = "mm", dpi = 254)
  expect_identical(png_dim(), c(500L, 250L))
  render_plot(p, f, width = 300, height = 200, units = "px", dpi = 100)
  expect_identical(png_dim(), c(300L, 200L))
  # pixels count at the plot's own dpi when none is given
  render_plot(cars_pts(dpi = 50), f, width = 300, height = 200, units = "px")
  expect_identical(png_dim(), c(300L, 200L))
  # one dimension keeps the plot's other one (6 x 4 in at 96 dpi)
  render_plot(p, f, width = 3)
  expect_identical(png_dim(), c(288L, 384L))
  # scale multiplies the pixels and keeps the layout
  render_plot(p, f, width = 3, height = 2, scale = 2)
  expect_identical(png_dim(), c(576L, 384L))
  # a vector file takes the size too
  g <- local_tempfile(fileext = ".svg")
  render_plot(p, g, width = 3, height = 2)
  expect_identical(
    readChar(g, file.size(g), useBytes = TRUE),
    plot_svg(p, width = 3, height = 2)
  )
  # a composition and a table count pixels at their own dpi too
  comp <- concat(cars_pts(), cars_pts())
  comp@dpi <- 300
  render_plot(comp, f, width = 1200, height = 600, units = "px")
  expect_identical(png_dim(), c(1200L, 600L))
  tab <- vtable(head(mtcars, 3))
  tab@dpi <- 150
  render_plot(tab, f, width = 600, height = 300, units = "px")
  expect_identical(png_dim(), c(600L, 300L))
  expect_error(render_plot(p, f, width = 0), "width")
  expect_error(render_plot(p, f, units = "pt"), "units")
  expect_error(render_plot(p, f, scale = -1), "scale")
})

test_that("render_plot() warns that scale does nothing for a vector or HTML file", {
  p <- cars_pts(width = 2, height = 1)
  expect_warning(
    render_plot(p, local_tempfile(fileext = ".pdf"), scale = 2),
    "no effect"
  )
  expect_no_warning(render_plot(p, local_tempfile(fileext = ".pdf")))
  expect_no_warning(
    render_plot(p, local_tempfile(fileext = ".svg"), scale = 2)
  )
})

test_that("render_plot() and plot_svg() warn that a still of a plot with a transition draws every state", {
  d <- data.frame(t = rep(1:2, each = 2), g = rep(c("a", "b"), 2), v = 1:4)
  anim <- vplot(d) |> mark_bar(x = g, y = v) |> transition_states(t)
  for (ext in c(".png", ".svg", ".pdf")) {
    w <- testthat::capture_warnings(
      render_plot(anim, local_tempfile(fileext = ext))
    )
    expect_length(w, 1L)
    expect_match(w, "transition")
  }
  expect_warning(plot_svg(anim), class = "vellumplot_still_transition")
  expect_warning(plot_svg(free(anim)), class = "vellumplot_still_transition")
  # the warning can be muffled by its class
  expect_no_warning(withCallingHandlers(
    plot_svg(anim),
    vellumplot_still_transition = function(w) invokeRestart("muffleWarning")
  ))
  p <- vplot(d) |> mark_bar(x = g, y = v)
  expect_no_warning(render_plot(p, local_tempfile(fileext = ".png")))
  expect_no_warning(plot_svg(p))
  # a composition with a transition plot among its cells warns as well
  w <- testthat::capture_warnings(plot_svg(hconcat(free(anim), p)))
  expect_length(w, 1L)
  expect_match(w, "plot in this composition")
  expect_no_warning(plot_svg(hconcat(p, p)))
})

test_that("render_plot() and plot_data_uri() take what plot_svg() takes", {
  sc <- vellum::vl_scene(2, 1) |> vellum::vl_draw(vellum::vl_rect_grob())
  f <- local_tempfile(fileext = ".png")
  expect_identical(render_plot(sc, f), f)
  expect_identical(readBin(f, "raw", 4)[2:4], charToRaw("PNG"))
  expect_identical(render_plot(grid::rectGrob(), f), f)
  expect_match(plot_data_uri(sc, "png"), "^data:image/png;base64,")
  p <- cars_pts()
  g <- local_tempfile(fileext = ".svg")
  render_plot(free(p), g)
  h <- local_tempfile(fileext = ".svg")
  render_plot(p, h)
  expect_identical(readLines(g, warn = FALSE), readLines(h, warn = FALSE))
  expect_error(render_plot(sc, f, width = 3), "size a <PlotSpec>")
  expect_snapshot(error = TRUE, render_plot(list(), f))
  skip_if_not_installed("ggplot2")
  gg <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point()
  expect_identical(render_plot(gg, f), f)
  expect_match(plot_data_uri(gg, "png"), "^data:image/png;base64,")
})

test_that("render_plot() warns that an HTML file ignores cvd, text and dpi", {
  p <- cars_pts()
  f <- local_tempfile(fileext = ".html")
  local_mocked_bindings(.render_widget = function(plot, path) invisible(path))
  expect_snapshot(
    render_plot(p, f, cvd = "protanopia", text = "outline", dpi = 300)
  )
  expect_no_warning(render_plot(p, f))
  # `dpi` converts a size in pixels, so it is not ignored then
  expect_no_warning(render_plot(p, f, width = 600, units = "px", dpi = 150))
  # with no size in pixels to convert it is ignored
  expect_warning(
    render_plot(p, f, units = "px", dpi = 100),
    "ignores\\s+`dpi`"
  )
})

test_that("render_plot() declines video and animated WebP for any plot", {
  p <- cars_pts()
  for (ext in c(".mp4", ".webm", ".mov")) {
    expect_error(render_plot(p, local_tempfile(fileext = ext)), "ffmpeg")
    expect_error(
      render_plot(
        transition_states(p, cyl),
        local_tempfile(fileext = ext)
      ),
      "ffmpeg"
    )
  }
  expect_error(
    render_plot(transition_states(p, cyl), local_tempfile(fileext = ".webp")),
    "magick"
  )
})

test_that("render_plot() declines a still plot as WebP and suggests a PNG", {
  expect_snapshot(
    render_plot(cars_pts(), "plot.webp"),
    error = TRUE
  )
})

test_that("render_plot() writes a TIFF and a JPEG", {
  p <- cars_pts(width = 2, height = 1)
  f <- local_tempfile(fileext = ".tiff")
  render_plot(p, f, dpi = 50)
  expect_identical(rawToChar(readBin(f, "raw", 2)), "II")
  jpg <- local_tempfile(fileext = ".jpg")
  render_plot(p, jpg, dpi = 50)
  b <- readBin(jpg, "raw", file.size(jpg))
  expect_identical(b[1:3], as.raw(c(0xFF, 0xD8, 0xFF)))
  expect_identical(rawToChar(b[7:10]), "JFIF")
  # `quality` reaches the encoder: a lower one is a smaller file
  small <- local_tempfile(fileext = ".jpeg")
  render_plot(p, small, dpi = 50, quality = 20)
  expect_lt(file.size(small), file.size(jpg))
  expect_error(
    render_plot(p, local_tempfile(fileext = ".gif")),
    "for an animation"
  )
})

test_that("render_plot() checks a JPEG quality before it compiles the plot", {
  p <- cars_pts(width = 2, height = 1)
  f <- local_tempfile(fileext = ".jpg")
  compiled <- FALSE
  local_mocked_bindings(
    .compile_plot = function(...) {
      compiled <<- TRUE
      stop("compiled")
    }
  )
  for (q in list(0, 101, 50.5, NA, "high")) {
    cnd <- expect_error(
      render_plot(p, f, quality = q),
      "must be a whole number from 1 to 100"
    )
    expect_identical(cnd$call[[1]], quote(render_plot))
  }
  expect_false(compiled)
})

test_that("render_plot() words a bad JPEG quality as vl_render() does", {
  p <- cars_pts(width = 2, height = 1)
  f <- local_tempfile(fileext = ".jpg")
  scene <- vellum::vl_scene(width = 1, height = 1)
  for (q in list(c(1, 2), 0, "high")) {
    ours <- conditionMessage(expect_error(render_plot(p, f, quality = q)))
    theirs <- conditionMessage(expect_error(vellum::vl_render(
      scene,
      f,
      quality = q
    )))
    expect_identical(ours, theirs)
  }
})

test_that("render_plot() ignores the quality for formats other than JPEG", {
  p <- cars_pts(width = 2, height = 1)
  expect_no_error(
    render_plot(p, local_tempfile(fileext = ".png"), dpi = 50, quality = 0)
  )
})

test_that("render_plot() writes an HTML file of the plot's widget", {
  skip_if_not_installed("vellumwidget")
  p <- cars_pts(width = 3, height = 2) |>
    mark_point(x = wt, y = mpg, tooltip = cyl)
  dir <- withr::local_tempdir()
  f <- file.path(dir, "p.html")
  local_mocked_bindings(.pandoc_available = function() FALSE)
  expect_message(render_plot(p, f), "_files")
  expect_true(file.exists(f))
  expect_true(dir.exists(file.path(dir, "p_files")))
  expect_match(
    paste(readLines(f, warn = FALSE), collapse = "\n"),
    "vellumwidget",
    fixed = TRUE
  )
})

test_that("render_plot() writes a self-contained HTML file when pandoc is available", {
  skip_if_not_installed("vellumwidget")
  skip_if_not(vellumplot:::.pandoc_available())
  dir <- withr::local_tempdir()
  f <- file.path(dir, "p.html")
  render_plot(cars_pts(width = 3, height = 2), f)
  expect_true(file.exists(f))
  expect_identical(list.files(dir), "p.html")
})

test_that("render_plot() says an HTML file needs vellumwidget", {
  local_mocked_bindings(.has_vellumwidget = function() FALSE)
  expect_error(
    render_plot(cars_pts(), local_tempfile(fileext = ".html")),
    "vellumwidget"
  )
})

test_that("each render_plot() and plot_svg() of a plot in a missing font warns once", {
  fam <- "VellumplotNoSuchFamily"
  p <- cars_pts() |>
    labs(title = "Title") |>
    theme(text = element_text(family = fam))
  n_warnings <- function(expr) {
    w <- collect_warnings(expr)
    if (length(w)) {
      expect_match(w, fam)
    }
    length(w)
  }
  f <- local_tempfile(fileext = ".png")
  # the layout measures text in the font before vellum draws it: still one
  # warning per render, the first included
  for (i in 1:2) {
    expect_identical(n_warnings(render_plot(p, f)), 1L)
    expect_identical(n_warnings(plot_svg(p)), 1L)
  }
  expect_invisible(suppressWarnings(render_plot(p, f)))
})

test_that("an empty plot (no layers) errors clearly", {
  expect_error(vellum::as_vellum_scene(vplot(mtcars)), "Nothing to draw")
})

test_that("continuous position scales train range + expansion + breaks", {
  p <- cars_pts()
  sc <- vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p))
  rng <- range(mtcars$wt)
  # expanded domain brackets the data range by ~5% each side
  expect_lt(sc$x$domain[1], rng[1])
  expect_gt(sc$x$domain[2], rng[2])
  expect_equal(
    sc$x$domain,
    scales::expand_range(rng, mul = 0.05),
    tolerance = 1e-8
  )
  # breaks lie within the data range
  expect_true(all(sc$x$breaks >= rng[1] & sc$x$breaks <= rng[2]))
  expect_identical(sc$x$name, "wt")
})

test_that("scales are trained across all layers", {
  p <- vplot(data.frame(a = 1:3, b = 1:3)) |>
    mark_point(x = a, y = b) |>
    mark_point(x = I(a + 100), y = b)
  sc <- vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p))
  expect_gt(sc$x$domain[2], 100)
})

test_that("a continuous colour scale quantizes to <=256 style groups", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_continuous()
  sc <- vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p))
  expect_identical(sc$color$type, "continuous")
  many <- sc$color$map(seq(min(mtcars$hp), max(mtcars$hp), length.out = 1000))
  expect_lte(length(unique(many)), 256)
})

test_that("a discrete colour scale maps each level to a distinct colour", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  sc <- vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p))
  expect_identical(sc$color$type, "discrete")
  expect_length(sc$color$levels, 3)
  expect_length(unique(sc$color$colors), 3)
})

# The `scales` panel-meta convention: vellumplot attaches a per-axis scale
# descriptor to each cartesian data panel's viewport `meta`, surfaced by vellum as
# `vl_scene_model()$panels$meta[[i]]$scales` and read by a host (vellumwidget) to map
# device pixels back to data values. See `.panel_scales_meta()` / `.axis_scale_desc()`.

# The scales descriptor of the "panel-1-1" data panel, or NULL.
panel_scales <- function(p) {
  m <- scene_model_of(p)$panels
  i <- which(m$name == "panel-1-1")
  if (!length(i)) {
    return(NULL)
  }
  m$meta[[i]]$scales
}

test_that("a continuous cartesian panel carries x/y scale descriptors", {
  df <- data.frame(wt = mtcars$wt, mpg = mtcars$mpg)
  s <- panel_scales(vplot(df) |> mark_point(x = wt, y = mpg))
  expect_true(isTRUE(s$cartesian))
  expect_equal(s$x$type, "continuous")
  expect_equal(s$x$transform, "identity")
  expect_false(s$x$discrete)
  # data range is the (untransformed) data extent; native is the 5%-expanded domain
  expect_equal(c(s$x$data_lo, s$x$data_hi), range(df$wt))
  expect_true(s$x$native_lo < min(df$wt) && s$x$native_hi > max(df$wt))
  expect_null(s$x$time_unit)
  expect_equal(s$y$type, "continuous")
})

test_that("a log10 axis reports transform='log10' with a native (log) domain", {
  s <- panel_scales(
    vplot(data.frame(a = c(1, 10, 100, 1000), y = 1:4)) |>
      mark_point(x = a, y = y) |>
      scale_x_continuous(transform = "log10")
  )
  expect_equal(s$x$type, "continuous")
  expect_equal(s$x$transform, "log10")
  # native domain is in log space (~log10(1)=0 to log10(1000)=3, expanded)
  expect_true(s$x$native_lo < 0.5 && s$x$native_hi > 2.5)
})

test_that("a Date axis reports type='date' + time_unit='day' with epoch-day values", {
  df <- data.frame(d = as.Date("2020-01-01") + c(0, 100, 200, 300), y = 1:4)
  s <- panel_scales(vplot(df) |> mark_point(x = d, y = y))
  expect_equal(s$x$type, "date")
  expect_equal(s$x$time_unit, "day")
  # values are as.numeric(Date) = days since 1970
  expect_true(s$x$data_lo == as.numeric(min(df$d)))
})

test_that("a date axis reports the minor breaks and interval of its date_minor_breaks", {
  df <- data.frame(d = as.Date("2020-01-01") + c(0, 20, 40, 60), y = 1:4)
  p <- vplot(df) |> mark_point(x = d, y = y)
  # none without it: a host draws them midway between the breaks
  s <- panel_scales(p)
  expect_null(s$x$minor_interval)
  expect_null(s$x$minor_breaks)
  s <- panel_scales(p |> scale_x_date(date_minor_breaks = "1 week"))
  expect_identical(s$x$minor_interval, "1 week")
  expect_identical(
    as.numeric(s$x$minor_breaks),
    as.numeric(
      build_panels(
        p |> scale_x_date(date_minor_breaks = "1 week")
      )$scales$x$minor_breaks
    )
  )
  # a week apart, where they do not fall on a major break
  expect_true(all(diff(as.numeric(s$x$minor_breaks)) %% 7 == 0))
})

test_that("a POSIXct axis reports type='datetime' + time_unit='second'", {
  df <- data.frame(
    t = as.POSIXct("2020-01-01 00:00", tz = "UTC") + c(0, 3600, 7200),
    y = 1:3
  )
  s <- panel_scales(vplot(df) |> mark_point(x = t, y = y))
  expect_equal(s$x$type, "datetime")
  expect_equal(s$x$time_unit, "second")
})

test_that("a discrete axis reports type='discrete' with band width and level labels", {
  s <- panel_scales(
    vplot(data.frame(g = factor(c("a", "b", "c")), y = 1:3)) |>
      mark_point(x = g, y = y)
  )
  expect_equal(s$x$type, "discrete")
  expect_true(s$x$discrete)
  expect_equal(s$x$band_width, 1)
  expect_equal(s$x$labels, c("a", "b", "c"))
})

# --- continuous colorbar filter metadata (interactive visualMap) ---

test_that("a continuous colour scale attaches per-mark filter_value + a colorbar descriptor", {
  df <- data.frame(
    x = 1:5,
    y = 1:5,
    z = c(10, 20, 30, 40, 50),
    id = letters[1:5]
  )
  m <- scene_model_of(
    vplot(df) |> mark_point(x = x, y = y, color = z, data_id = id)
  )
  e <- m$elements
  # per-mark value on the continuous colour scale
  i <- which(e$key == "c")
  expect_equal(e$meta[[i]]$filter_value, 30)
  # a colorbar descriptor rides on the gradient-bar rect (unkeyed), with its bbox
  cb_i <- which(vapply(e$meta, function(md) !is.null(md$colorbar), logical(1)))
  expect_length(cb_i, 1L)
  cb <- e$meta[[cb_i]]$colorbar
  expect_equal(cb$aesthetic, "color")
  expect_equal(c(cb$lo, cb$hi), range(df$z))
  expect_true(cb$orientation %in% c("v", "h"))
  expect_true(e$x1[cb_i] > e$x0[cb_i] && e$y1[cb_i] > e$y0[cb_i]) # a real rect
})

test_that("a discrete colour scale attaches no colorbar descriptor / filter_value", {
  df <- data.frame(
    x = 1:3,
    y = 1:3,
    g = factor(c("a", "b", "c")),
    id = letters[1:3]
  )
  m <- scene_model_of(
    vplot(df) |> mark_point(x = x, y = y, color = g, data_id = id)
  )
  e <- m$elements
  has_cb <- any(vapply(e$meta, function(md) !is.null(md$colorbar), logical(1)))
  has_fv <- any(vapply(
    e$meta,
    function(md) !is.null(md$filter_value),
    logical(1)
  ))
  expect_false(has_cb)
  expect_false(has_fv)
})

# --- pannable data panels + gridline role tags (axis-aware zoom groundwork) ---

test_that("a cartesian data panel is emitted pannable, with gridlines tagged role=grid", {
  df <- data.frame(x = 1:5, y = 1:5)
  svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(
    vplot(df) |> mark_point(x = x, y = y)
  ))
  expect_match(svg, 'data-vellum-pan="panel-1-1"', fixed = TRUE) # inner pan group
  expect_match(svg, 'data-vellum-panel="panel-1-1"[^>]*clip-path=') # clip on outer group
  expect_match(svg, 'role="grid"', fixed = TRUE) # gridlines taggable/hideable
})

test_that("a map draws no minor gridlines, as ggplot2's coord_sf()", {
  skip_if_not_installed("sf")
  nc <- sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
  red <- function(p) {
    p <- p |> theme(panel.grid.minor = element_line(colour = "#FF0000"))
    svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(p))
    grepl("#FF0000", svg, ignore.case = TRUE)
  }
  expect_true(red(vplot(mtcars) |> mark_point(x = wt, y = mpg)))
  expect_false(red(vplot(nc) |> mark_sf()))
  expect_false(red(vplot(nc) |> mark_sf() |> coord_sf(crs = 3857)))
  # a host re-ticking the axes keeps them off too
  grid <- panel_scales(vplot(nc) |> mark_sf())$x$grid
  expect_false(grid$minor)
  expect_true(grid$major)
})

test_that("a polar panel is not pannable (linear pan/zoom wouldn't be axis-aware)", {
  df <- data.frame(g = factor(c("a", "b", "c")), n = c(3, 5, 2))
  svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(
    vplot(df) |> mark_bar(x = g, y = n) |> coord_polar()
  ))
  expect_no_match(svg, 'data-vellum-pan="', fixed = TRUE)
})

# Layout introspection: structural viewports carry stable names (so vellum's
# vl_why_size()/vl_render(debug=) work on a compiled plot), and geom layers carry a
# per-layer SVG id.

test_that("structural viewports are named and resolvable via why_size", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    facet_wrap(~cyl, ncol = 3) |>
    labs(title = "t")
  scene <- vellum::as_vellum_scene(p)
  for (nm in c(
    "plot",
    "panel-area",
    "panel-1-1",
    "panel-1-3",
    "axis-title-x",
    "axis-title-y",
    "legend",
    "strip-1-1"
  )) {
    w <- vellum::vl_why_size(scene, nm)
    expect_s3_class(w, "vellum_why_size")
    expect_gt(w$width_mm, 0)
    expect_gt(w$height_mm, 0)
  }
})

test_that("facet_grid strips are named by row/col", {
  p <- cars_pts() |> facet_grid(am ~ cyl)
  scene <- vellum::as_vellum_scene(p)
  expect_gt(vellum::vl_why_size(scene, "strip-col-1")$width_mm, 0)
  expect_gt(vellum::vl_why_size(scene, "strip-row-1")$height_mm, 0)
})

test_that("free facet_grid scales draw one axis per row and column on the outer edge, as ggplot2", {
  axes <- function(p) {
    grep(
      "^axis-[xy]-",
      vellum::vl_node_names(vellum::as_vellum_scene(p)),
      value = TRUE
    )
  }
  # ggplot2 draws axis-l-1/2 and axis-b-1/2/3 only, each from its own scale
  free <- axes(cars_pts() |> facet_grid(am ~ cyl, scales = "free"))
  fixed <- axes(cars_pts() |> facet_grid(am ~ cyl))
  expect_length(grep("^axis-y-[0-9]+$", free), 2L)
  expect_length(grep("^axis-x-[0-9]+$", free), 3L)
  expect_setequal(free, fixed)
  # facet_wrap still gives every free panel its own axis
  wrap <- axes(cars_pts() |> facet_wrap(~cyl, scales = "free"))
  expect_length(grep("^axis-y-[0-9]+-[0-9]+$", wrap), 3L)
})

test_that("free facet_grid scales draw a secondary axis per row and column from its own scale, as ggplot2", {
  p <- cars_pts() |>
    facet_grid(rows = vars(vs), cols = vars(am), scales = "free") |>
    scale_y_continuous(sec.axis = sec_axis(~ . * 2, name = "dbl")) |>
    scale_x_continuous(sec.axis = dup_axis())
  nodes <- vellum::vl_node_names(vellum::as_vellum_scene(p))
  expect_length(grep("^axis-y2-[0-9]+$", nodes), 2L)
  expect_length(grep("^axis-x2-[0-9]+$", nodes), 2L)
  # each row's secondary labels come from that row's scale: the top row
  # (mpg 15-26) reads 30-50 doubled, the bottom one (18-34) up to 60
  b <- build_panels(p)
  row_sec <- function(r) {
    Filter(function(q) q$r == r, b$panels)[[1]]$y_sc$sec$labels
  }
  expect_false(identical(row_sec(1L), row_sec(2L)))
  drawn <- svg_labels(p)
  expect_true(all(c(row_sec(1L), row_sec(2L)) %in% drawn))
  # guides(y.sec = ) alone draws the duplicate there too, without a warning
  q <- cars_pts() |>
    facet_grid(rows = vars(vs), scales = "free_y") |>
    guides(y.sec = guide_axis())
  expect_no_warning(nodes <- vellum::vl_node_names(vellum::as_vellum_scene(q)))
  expect_length(grep("^axis-y2-[0-9]+$", nodes), 2L)
})

test_that("a secondary axis with free facet_wrap scales still aborts", {
  p <- cars_pts() |>
    facet_wrap(~cyl, scales = "free_y") |>
    scale_y_continuous(sec.axis = dup_axis())
  expect_error(vellum::as_vellum_scene(p), "facet_grid")
  q <- cars_pts() |>
    facet_wrap(~cyl, scales = "free_y") |>
    guides(y.sec = guide_axis())
  expect_warning(vellum::as_vellum_scene(q), "facet_wrap")
})

test_that("vl_render(debug = TRUE) draws the layout overlay", {
  p <- cars_pts()
  f <- local_tempfile(fileext = ".png")
  expect_no_error(vellum::vl_render(
    vellum::as_vellum_scene(p),
    f,
    debug = TRUE
  ))
  expect_gt(file.info(f)$size, 0)
})

test_that("each geom layer carries a per-layer data-vellum-id in SVG", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    mark_smooth(x = wt, y = mpg, method = "loess", formula = y ~ x)
  f <- local_tempfile(fileext = ".svg")
  render_plot(p, f)
  svg <- paste(readLines(f), collapse = "")
  expect_match(svg, "layer-1-point")
  expect_match(svg, "layer-2-smooth")
})

test_that("the layer id is stamped without disturbing raster output", {
  # A plain render still works; id/role is additive metadata only.
  p <- vplot(mtcars) |> mark_bar(x = factor(cyl), fill = factor(cyl))
  expect_renders(p)
})

# Pixel tests: probe the rendered raster (via vellum::vl_scene_raster()). These
# confirm marks land where the trained scales map them and that colour encodings
# actually paint.

test_that("the panel has a grey background", {
  p <- cars_pts()
  img <- render_px(p)
  # grey92 background should cover a large share of the panel area
  expect_gt(count_near(img, c(0.92, 0.92, 0.92)), 0.1 * prod(dim(img)[1:2]))
})

test_that("points land where the scales map them (orientation + y-up)", {
  df <- data.frame(x = c(0, 10), y = c(0, 10))
  p <- vplot(df, width = 4, height = 3) |> mark_point(x = x, y = y, size = 6)
  img <- render_px(p)
  # (10,10) -> top-right of the panel; (0,0) -> bottom-left. Probe panel-interior
  # regions, clear of the axis-label gutters.
  pt_tr <- count_ink(img, rows = c(0.02, 0.18), cols = c(0.86, 0.98))
  pt_bl <- count_ink(img, rows = c(0.70, 0.84), cols = c(0.16, 0.30))
  # each point lands in its corner (a y-flip would put (10,10) bottom-right)
  expect_gt(pt_tr, 0)
  expect_gt(pt_bl, 0)
  # the opposite interior corners carry only stray ink, far below a solid point.
  # Relative (not exact-empty): robust to platform font-metric / anti-aliasing
  # differences that nudge a label or gridline pixel into the region.
  expect_lt(
    count_ink(img, rows = c(0.08, 0.25), cols = c(0.20, 0.36)),
    pt_tr / 2
  )
  expect_lt(
    count_ink(img, rows = c(0.55, 0.72), cols = c(0.80, 0.96)),
    pt_bl / 2
  )
})

test_that("a discrete colour encoding paints each category colour", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  sc <- vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p))
  img <- render_px(p)
  for (hex in sc$color$colors) {
    rgb <- as.numeric(grDevices::col2rgb(hex)) / 255
    expect_gt(count_near(img, rgb, tol = 0.08), 0)
  }
})

test_that("a continuous colour encoding produces a range of hues", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_continuous()
  img <- render_px(p)
  r <- img[,, 1]
  g <- img[,, 2]
  b <- img[,, 3]
  # saturated pixels (not white / grey / black): meaningful channel spread
  sat <- pmax(r, g, b) - pmin(r, g, b) > 0.12
  keys <- unique(paste(round(r[sat], 1), round(g[sat], 1), round(b[sat], 1)))
  expect_gt(length(keys), 8)
})

# Structural scene snapshots: a refactor-safety net. Each snapshot pins the
# platform-stable structure of a reference plot (element counts per mark, panel
# names, data-space scale ranges) via `scene_digest()` (see helper.R). A
# behaviour-preserving refactor must leave these byte-identical; a diff here on a
# refactor PR is a behaviour change to explain, not a snapshot to bless blindly.
#
# Reference plots use only base-package data and hard-dependency marks (no
# Suggests), so they always run — never skip — and the snapshot always applies.

test_that("scatter with a discrete colour legend and a line overlay", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    mark_line(x = wt, y = mpg)
  expect_snapshot(scene_digest(p))
})

test_that("bar chart (count stat)", {
  p <- vplot(mtcars) |> mark_bar(x = factor(cyl))
  expect_snapshot(scene_digest(p))
})

test_that("histogram", {
  p <- vplot(mtcars) |> mark_histogram(x = mpg)
  expect_snapshot(scene_digest(p))
})

test_that("boxplot grouped by a discrete x", {
  p <- vplot(mtcars) |> mark_boxplot(x = factor(cyl), y = mpg)
  expect_snapshot(scene_digest(p))
})

test_that("loess smooth over a scatter", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_smooth(x = wt, y = mpg, method = "loess", formula = y ~ x)
  expect_snapshot(scene_digest(p))
})

test_that("facet_wrap over a discrete variable", {
  p <- cars_pts() |> facet_wrap(~cyl)
  expect_snapshot(scene_digest(p))
})

# Cross-layer contract: vellumplot compiles to vellum's scene, and depends on the
# shape of `vl_scene_model()` and the SVG `data-vellum-id` attribute. These tests
# assert that dependency explicitly, so a schema change in vellum (caught by the
# nightly run against vellum's `main`) fails loudly here rather than as an
# incidental interactivity-test failure. The contract is specified in vellum's
# `vignette("scene-contract")`.

df <- data.frame(wt = mtcars$wt, mpg = mtcars$mpg, model = rownames(mtcars))

test_that("vl_scene_model() exposes the element columns vellumplot reads", {
  p <- vplot(df) |>
    mark_point(x = wt, y = mpg, tooltip = model, data_id = model)
  m <- scene_model_of(p)

  # vellum >= 0.18.0.9000 adds `panel_instance`; either shape is fine
  expect_named(
    m$elements[setdiff(names(m$elements), "panel_instance")],
    c(
      "key",
      "mark",
      "id",
      "name",
      "panel",
      "x0",
      "y0",
      "x1",
      "y1",
      "x",
      "y",
      "w",
      "h",
      "meta"
    )
  )
  # the specific columns vellumplot's interactivity path reads
  expect_true(all(c("mark", "key", "meta") %in% names(m$elements)))
  expect_type(m$elements$meta, "list")
})

test_that("vellumplot emits marks in vellum's documented `mark` vocabulary", {
  vocab <- c(
    "rect",
    "point",
    "circle",
    "hexagon",
    "sector",
    "segment",
    "path",
    "line",
    "polygon"
  )

  # a scatter -> point elements
  mp <- scene_model_of(
    vplot(df) |> mark_point(x = wt, y = mpg, data_id = model)
  )$elements
  expect_true(all(mp$mark %in% vocab))
  expect_true("point" %in% mp$mark)

  # bars -> rect elements
  mb <- scene_model_of(
    vplot(data.frame(g = c("a", "b", "c"), y = c(1, 2, 3))) |>
      mark_bar(x = g, y = y, data_id = g)
  )$elements
  expect_true(all(mb$mark %in% vocab))
  expect_true("rect" %in% mb$mark)
})

test_that("provenance id joins to the SVG data-vellum-id (the documented join key)", {
  p <- vplot(df) |>
    mark_point(x = wt, y = mpg, tooltip = model, data_id = model)
  sc <- vellum::as_vellum_scene(p)

  prov <- attr(sc, "vellumplot_provenance")
  expect_gt(length(prov), 0L)
  ids <- vapply(prov, function(r) r$id, character(1))

  # every provenance id surfaces as a data-vellum-id in the SVG ...
  svg <- vellum::vl_scene_svg(sc)
  for (id in ids) {
    expect_match(svg, paste0('data-vellum-id="', id, '"'), fixed = TRUE)
  }
  # ... and as an `id` in the scene_model element table.
  model_ids <- unique(stats::na.omit(vellum::vl_scene_model(sc)$elements$id))
  expect_true(all(ids %in% model_ids))
})

# Panel clipping is decided per-layer, so a
# single boundary-mark annotation (grob/sparkline) no longer disables clipping
# for the whole panel. Boundary marks draw in an unclipped sibling overlay.

test_that("a mixed plot clips the panel and overlays only the boundary mark", {
  set.seed(1)
  mixed <- cars_pts() |>
    annotate("sparkline", x = 4, y = 30, values = cumsum(rnorm(20)))
  plain <- cars_pts()

  sc_mixed <- vellum::as_vellum_scene(mixed)
  sc_plain <- vellum::as_vellum_scene(plain)

  # The boundary annotation gets its own unclipped sibling viewport (so the
  # ordinary points still clip to the panel), which a plain plot never creates.
  expect_no_error(vellum::vl_why_size(sc_mixed, "panel-1-1-overlay"))
  expect_error(vellum::vl_why_size(sc_plain, "panel-1-1-overlay"))

  # The plot still renders and both marks are present.
  expect_renders(mixed)
})

test_that("a pure graph plot stays fully unclipped (no overlay split, unchanged)", {
  skip_if_not_installed("igraph")
  g <- igraph::make_ring(6)
  p <- vgraph(g) |> mark_edges() |> mark_nodes()
  sc <- vellum::as_vellum_scene(p)
  # All layers are boundary marks, so the panel itself is unclipped and there is
  # no overlay split -- byte-identical to the previous behaviour.
  expect_error(vellum::vl_why_size(sc, "panel-1-1-overlay"))
})

test_that("the panel border lies outside the group a widget pans, clipped to the panel", {
  skip_if_not_installed("xml2")
  frame_of <- function(p) {
    doc <- xml2::read_xml(vellum::vl_scene_svg(vellum::as_vellum_scene(p)))
    xml2::xml_ns_strip(doc)
    list(
      in_pan = xml2::xml_find_all(
        doc,
        "//g[@data-vellum-pan]//path[@stroke='#333333' and @fill='none']"
      ),
      clipped = xml2::xml_find_all(
        doc,
        "//g[@clip-path and not(@data-vellum-panel)]/path[@stroke='#333333' and @fill='none']"
      )
    )
  }
  # one frame per panel, none of them in a pan group
  f <- frame_of(cars_pts() |> theme_bw())
  expect_length(f$in_pan, 0L)
  expect_length(f$clipped, 1L)
  f <- frame_of(cars_pts() |> facet_wrap(~cyl) |> theme_bw())
  expect_length(f$in_pan, 0L)
  expect_length(f$clipped, 3L)
  # a theme with no border draws no frame viewport
  svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(cars_pts()))
  expect_no_match(
    svg,
    "<g clip-path=\"[^\"]*\"><path[^>]*fill=\"none\"[^>]*/></g>"
  )
})

test_that("a masked panel keeps its border inside the panel, masked with the marks", {
  skip_if_not_installed("xml2")
  tri <- data.frame(x = c(2, 5, 3.5), y = c(12, 12, 32))
  b <- cars_pts() |> theme_bw()
  for (p in list(
    set_mask(b, feather = 0.5),
    clip_to(b, tri),
    clip_to(b, tri, invert = TRUE)
  )) {
    sc <- vellum::as_vellum_scene(p)
    doc <- xml2::read_xml(vellum::vl_scene_svg(sc))
    xml2::xml_ns_strip(doc)
    frame <- "//path[@stroke='#333333' and @fill='none']"
    # the frame is drawn in the masked panel viewport, as before the frame
    # left the pan group, so the mask covers it as it covers the marks
    expect_length(
      xml2::xml_find_all(
        doc,
        paste0("//g[@data-vellum-panel='panel-1-1']", frame)
      ),
      1L
    )
  }
})

test_that("the scene model's panel box is the drawn panel background, not its marks' extent", {
  skip_on_cran()
  pt <- function(x = "wt", y = "mpg") {
    vplot(transform(mtcars, fcyl = factor(cyl))) |>
      mark_point(x = .data[[x]], y = .data[[y]])
  }
  a <- pt() |> labs(title = "a title")
  b <- pt("hp", "disp") |> labs(x = "a longer x-axis title")
  plots <- list(
    # edge panels whose points reach past the panel into the strip gap
    wrap = S7::set_props(
      pt() |> facet_wrap(~gear, ncol = 1),
      width = 3,
      height = 2
    ),
    # strips on top and right
    grid = S7::set_props(
      pt() |> facet_grid(am ~ cyl),
      width = 4,
      height = 3
    ),
    small_cell = hconcat(
      pt(),
      pt("hp", "disp") |> labs(x = "a long x title\nover two lines"),
      pt("qsec", "drat"),
      width = 5,
      height = 1.6
    ),
    collapsed = hconcat(
      a,
      b,
      pt() |> facet_wrap(~cyl, ncol = 1),
      width = 9,
      height = 4
    ),
    span = concat(
      pt("hp", "qsec"),
      pt("disp", "drat"),
      pt() |>
        facet_wrap(~gear, scales = "free_y") |>
        labs(caption = "A caption"),
      design = "AB\nCC",
      width = 6,
      height = 5
    )
  )
  for (nm in names(plots)) {
    s <- suppressWarnings(vellum::as_vellum_scene(plots[[nm]]))
    pn <- scene_panels(s)
    pn <- pn[grepl("(^|-)panel-[0-9]+-[0-9]+$", pn$name), , drop = FALSE]
    pn <- pn[order(pn$name), , drop = FALSE]
    drawn <- drawn_panels(s)
    expect_identical(pn$name, drawn$name, info = nm)
    expect_near(
      pn[, c("px0", "py0", "px1", "py1")],
      drawn[, c("x0", "y0", "x1", "y1")],
      0.5,
      info = nm
    )
  }
})

test_that("render_plot() writes a free() plot as the plot it wraps", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  for (ext in c(".png", ".svg", ".html")) {
    f <- withr::local_tempfile(fileext = ext)
    g <- withr::local_tempfile(fileext = ext)
    # an HTML widget has no dpi (and warns that it ignores one)
    dpi <- if (ext != ".html") 50
    render_plot(free(p), f, dpi = dpi)
    render_plot(p, g, dpi = dpi)
    expect_identical(file.size(f), file.size(g), info = ext)
  }
})
