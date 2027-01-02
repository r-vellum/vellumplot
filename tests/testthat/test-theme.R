# theme() / set_theme() public API + layout honouring.

resolve_of <- function(p) vellumplot:::.resolve_theme(p@theme)

test_that("theme() merges element-wise onto the current theme", {
  p <- cars_pts() |>
    theme_bw() |>
    theme(axis.title = element_text(size = 20))
  rt <- resolve_of(p)
  expect_identical(rt[["axis.title.x"]]@size, 20)
  expect_identical(rt[["axis.title.x"]]@colour, "black") # kept from preset
  # bw gridline colour untouched by the title override
  expect_identical(rt[["panel.grid.major.x"]]@colour, "grey90")
})

test_that("a bare element_line() axis line inherits black from line, as ggplot2", {
  rt <- plot_theme(cars_pts() |> theme(axis.line = element_line()))
  expect_identical(rt[["axis.line.x"]]@colour, "black")
  expect_identical(rt[["axis.line.y"]]@colour, "black")
  # the default grid stays white
  expect_identical(rt[["panel.grid.major.x"]]@colour, "white")
  expect_identical(rt[["panel.grid.minor.y"]]@colour, "white")
  # a colour set on line reaches the axis line but not the grid, as in ggplot2
  rt <- plot_theme(
    cars_pts() |>
      theme(line = element_line(colour = "red"), axis.line = element_line())
  )
  expect_identical(rt[["axis.line.x"]]@colour, "red")
  expect_identical(rt[["panel.grid.major.x"]]@colour, "white")
})

test_that("theme_cyberpunk() draws a bare axis line in its light foreground", {
  rt <- plot_theme(
    cars_pts() |> theme_cyberpunk() |> theme(axis.line = element_line())
  )
  expect_identical(rt[["axis.line.x"]]@colour, "#c7d0f0")
  # its grid keeps its own dim colours
  expect_identical(rt[["panel.grid.major.x"]]@colour, "#2b3350")
})

test_that("theme() accumulates across chained calls", {
  p <- cars_pts() |>
    theme(plot.title = element_text(size = 30)) |>
    theme(legend.position = "none")
  rt <- resolve_of(p)
  expect_identical(rt[["plot.title"]]@size, 30)
  expect_identical(rt[["legend.position"]], "none")
})

test_that("theme() names compositions among what it takes", {
  expect_error(
    theme(mtcars, text = element_text(size = 3)),
    "a table from `vtable()` or a composition",
    fixed = TRUE
  )
  # the complete themes take no composition, and do not name one
  expect_error(
    theme_minimal(mtcars),
    "or a table from `vtable()`.",
    fixed = TRUE
  )
})

test_that("theme() rejects unknown names and wrong element classes", {
  base <- cars_pts()
  expect_error(theme(base, not.a.slot = element_text()), "Unknown")
  expect_error(theme(base, panel.grid = element_text()), "panel.grid")
})

test_that("set_theme() maps the legacy 4 keys onto element slots", {
  p <- cars_pts() |> set_theme(panel_bg = "ivory", label_col = "navy")
  rt <- resolve_of(p)
  expect_identical(rt[["panel.background"]]@fill, "ivory")
  expect_identical(rt[["axis.text.x"]]@colour, "navy")
  expect_identical(rt[["legend.text"]]@colour, "navy")
})

test_that("set_theme() legacy NA maps to element_blank", {
  p <- cars_pts() |> set_theme(panel_bg = NA, grid_col = NA)
  rt <- resolve_of(p)
  expect_true(vellumplot:::.is_blank(rt[["panel.background"]]))
  expect_true(vellumplot:::.is_blank(rt[["panel.grid.major.x"]]))
})

test_that("a blank text element collapses its gutter track to zero", {
  zero <- vellumplot:::.track_w(element_blank(), "a label", 1.4)
  sized <- vellumplot:::.track_w(element_text(size = 11), "a label", 1.4)
  expect_identical(zero, vellum::vl_unit(0, "mm"))
  expect_false(identical(zero, sized))
})

test_that("legend.position = none drops the legend column", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    theme(legend.position = "none")
  lay <- vellumplot:::.build_layout(
    build_panels(p),
    vellumplot:::.legend_guides(build_panels(p)$scales),
    p@labels,
    vellumplot:::.resolve_theme(p@theme)
  )
  expect_true(is.na(lay$legend_col))
})

test_that("legend.key.size / legend.spacing / legend.margin resolve and validate", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  rt <- resolve_of(p)
  expect_identical(rt[["legend.key.size"]], 4)
  expect_identical(rt[["legend.spacing"]], 3.5)
  expect_identical(rt[["legend.margin"]], c(2, 2, 2, 2))

  rt2 <- resolve_of(p |> theme(legend.key.size = 8, legend.margin = 3))
  expect_identical(rt2[["legend.key.size"]], 8)
  # a length-1 margin recycles to four sides in the metrics
  m <- vellumplot:::.legend_metrics(rt2)
  expect_identical(m$margin, c(3, 3, 3, 3))

  expect_error(theme(p, legend.key.size = -1), "legend.key.size")
  expect_error(theme(p, legend.spacing = "big"), "legend.spacing")
  expect_error(theme(p, legend.margin = c(1, 2)), "legend.margin")
})

test_that("layout settings are validated at theme() construction", {
  p <- cars_pts()
  # panel.spacing: a single non-negative finite number; axis.ticks.length: a
  # single finite number
  expect_error(theme(p, panel.spacing = c(1, 2)), "panel.spacing")
  expect_error(theme(p, axis.ticks.length = NA), "axis.ticks.length")
  expect_error(theme(p, panel.spacing = Inf), "panel.spacing")
  # plot.margin: 1 or 4 non-negative numbers
  expect_error(theme(p, plot.margin = c(1, 2, 3)), "plot.margin")
  expect_error(theme(p, plot.margin = -1), "plot.margin")
  # aspect.ratio: NULL or a single positive number
  expect_error(theme(p, aspect.ratio = -2), "aspect.ratio")
  expect_error(theme(p, aspect.ratio = c(1, 2)), "aspect.ratio")
  # valid values still construct (and NULL aspect.ratio is allowed)
  expect_no_error(theme(
    p,
    panel.spacing = 2,
    plot.margin = c(1, 2, 3, 4),
    axis.ticks.length = 0,
    aspect.ratio = 1.5
  ))
  expect_no_error(theme(p, aspect.ratio = NULL))
})

test_that("theme() takes lengths as absolute grid units, converted to mm", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  rt <- resolve_of(theme(
    p,
    plot.margin = grid::unit(c(1, 1, 1, 1), "cm"),
    legend.margin = grid::unit(c(2, 4, 2, 4), "mm"),
    legend.key.size = grid::unit(1, "cm"),
    panel.spacing = grid::unit(72.27, "pt"),
    axis.ticks.length = grid::unit(0.5, "cm")
  ))
  expect_equal(rt[["plot.margin"]], c(10, 10, 10, 10))
  expect_equal(rt[["legend.margin"]], c(2, 4, 2, 4))
  expect_equal(rt[["legend.key.size"]], 10)
  expect_equal(rt[["panel.spacing"]], 25.4)
  expect_equal(rt[["axis.ticks.length"]], 5)
  # a relative unit has no length in mm
  expect_error(
    theme(p, plot.margin = grid::unit(1, "npc")),
    "plot.margin.*absolute\\s+units"
  )
  expect_error(
    theme(p, panel.spacing = grid::unit(1, "lines")),
    "number\\s+of\\s+mm"
  )
  # the unit still has to be the right length
  expect_error(
    theme(p, legend.key.size = grid::unit(c(1, 2), "cm")),
    "legend.key.size"
  )
})

test_that("theme() takes a ggplot2::margin() as a plot or legend margin", {
  skip_if_not_installed("ggplot2")
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  rt <- resolve_of(theme(
    p,
    plot.margin = ggplot2::margin(1, 2, 3, 4, "cm"),
    legend.margin = ggplot2::margin(5.5, 5.5, 5.5, 5.5)
  ))
  expect_equal(rt[["plot.margin"]], c(10, 20, 30, 40))
  expect_equal(rt[["legend.margin"]], rep(5.5 * 25.4 / 72.27, 4))
  expect_no_error(render_plot(
    theme(p, plot.margin = ggplot2::margin(1, 1, 1, 1, "cm")),
    tempfile(fileext = ".svg")
  ))
})

test_that("theme() takes a sum of absolute units as a length", {
  p <- cars_pts()
  rt <- resolve_of(theme(
    p,
    legend.key.size = grid::unit(1, "cm") + grid::unit(2, "mm"),
    axis.ticks.length = max(grid::unit(1, "mm"), grid::unit(2, "mm")),
    plot.margin = grid::unit(rep(1, 4), "cm") - grid::unit(5, "mm")
  ))
  expect_equal(rt[["legend.key.size"]], 12)
  expect_equal(rt[["axis.ticks.length"]], 2)
  expect_equal(rt[["plot.margin"]], rep(5, 4))
  # a relative unit in the sum has no length in mm
  expect_error(
    theme(p, legend.key.size = grid::unit(1, "npc") + grid::unit(2, "mm")),
    "absolute\\s+units.*npc"
  )
})

test_that("a sum of units leaves an open device as it was, with no extra page", {
  p <- cars_pts()
  f <- withr::local_tempfile(fileext = ".pdf")
  grDevices::pdf(f, compress = FALSE)
  dev <- grDevices::dev.cur()
  theme(p, legend.key.size = grid::unit(1, "cm") + grid::unit(2, "mm"))
  expect_identical(grDevices::dev.cur(), dev)
  grDevices::dev.off()
  pages <- grep("/Type /Page\\b", readLines(f, warn = FALSE), useBytes = TRUE)
  # nothing was drawn on it, so it has no page
  expect_length(pages, 0L)
})

test_that("a margin with NA sides keeps the margin it is laid over, as ggplot2::margin_part() does", {
  p <- cars_pts()
  base <- resolve_of(p)[["plot.margin"]]
  rt <- resolve_of(theme(p, plot.margin = c(NA, NA, NA, 20)))
  expect_equal(rt[["plot.margin"]], c(base[1:3], 20))
  # over a complete theme, and over an earlier margin
  q <- p |> theme_bw() |> theme(legend.margin = c(1, 2, 3, 4))
  q <- theme(q, legend.margin = c(NA, 9, NA, NA))
  expect_equal(resolve_of(q)[["legend.margin"]], c(1, 9, 3, 4))
  expect_error(theme(p, plot.margin = c(NA, -1, NA, NA)), "plot.margin")
  skip_if_not_installed("ggplot2")
  rt <- resolve_of(theme(p, plot.margin = ggplot2::margin_part(l = 20)))
  expect_equal(rt[["plot.margin"]], c(base[1:3], 20 * 25.4 / 72.27))
  expect_no_error(render_plot(
    theme(p, plot.margin = ggplot2::margin_part(t = 10)),
    tempfile(fileext = ".svg")
  ))
})

test_that("theme_light() and theme_dark() draw the grid at half and a quarter of the line, as ggplot2", {
  p <- cars_pts()
  gray <- resolve_of(theme_gray(p))
  for (f in list(theme_light, theme_dark)) {
    rt <- resolve_of(f(p))
    expect_equal(
      rt[["panel.grid.major.x"]]@linewidth,
      gray[["panel.grid.major.x"]]@linewidth / 2
    )
    expect_equal(
      rt[["panel.grid.minor.x"]]@linewidth,
      rt[["panel.grid.major.x"]]@linewidth / 2
    )
  }
})

test_that("theme_light(), theme_dark() and theme_linedraw() draw ticks at half the line width, as ggplot2", {
  p <- cars_pts()
  gray <- resolve_of(theme_gray(p))
  for (f in list(theme_light, theme_dark, theme_linedraw)) {
    rt <- resolve_of(f(p))
    for (el in c("axis.ticks.x.bottom", "axis.ticks.y.left")) {
      expect_equal(rt[[el]]@linewidth, gray[[el]]@linewidth / 2)
    }
  }
})

test_that("a legend.key element draws a box behind each key, its outline included", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  keyed <- function(q) {
    svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(q))
    lengths(regmatches(
      svg,
      gregexpr('fill="#ffff00" stroke="#ff0000"', svg, fixed = TRUE)
    ))
  }
  q <- theme(
    p,
    legend.key = element_rect(fill = "#FFFF00", colour = "#FF0000")
  )
  # one box per level
  expect_identical(keyed(q), 3L)
})

test_that("legend keys take the panel background in the complete themes, as in ggplot2", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  key_fill <- function(q) {
    k <- resolve_of(q)[["legend.key"]]
    if (vellumplot:::.is_blank(k)) NA_character_ else k@fill
  }
  expect_identical(key_fill(theme_gray(p)), "grey92")
  expect_identical(key_fill(theme_bw(p)), "white")
  expect_identical(key_fill(theme_dark(p)), "grey50")
  expect_identical(key_fill(theme_classic(p)), "white")
  # no panel background, no key box
  expect_identical(key_fill(theme_minimal(p)), NA_character_)
  expect_identical(key_fill(theme_void(p)), NA_character_)
  # a panel background set with theme() colours the keys too
  expect_identical(
    key_fill(theme(p, panel.background = element_rect(fill = "red"))),
    "red"
  )
  # a box per level behind the keys of the default theme
  svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(p))
  expect_identical(
    lengths(regmatches(svg, gregexpr('fill="#ebebeb"', svg, fixed = TRUE))) -
      1L,
    3L
  )
})

test_that("per-side tick lengths take a number of mm or rel()", {
  p <- cars_pts()
  # a negative length points the ticks into the panel, as in ggplot2
  expect_no_error(theme(p, axis.ticks.length.x.bottom = -1))
  expect_no_error(theme(p, axis.ticks.length = -1))
  expect_error(
    theme(p, axis.ticks.length.x.bottom = Inf),
    "axis.ticks.length.x.bottom"
  )
  expect_error(theme(p, axis.minor.ticks.length = "a"), "axis.minor.ticks")
  expect_error(theme(p, axis.ticks.length.y = c(1, 2)), "axis.ticks.length.y")
  # the root length has no parent for rel() to scale
  expect_error(theme(p, axis.ticks.length = rel(2)), "axis.ticks.length")
  expect_no_error(theme(
    p,
    axis.ticks.length.x = 2,
    axis.ticks.length.y.right = rel(2),
    axis.minor.ticks.length = 0.5,
    axis.minor.ticks.length.x.top = rel(0.5)
  ))
  expect_error(
    theme(p, axis.minor.ticks.x.bottom = element_text()),
    "element_line"
  )
})

test_that("theme() with a NULL tick length makes the side inherit again", {
  side <- function(p) {
    vellumplot:::.resolve_theme(p@theme)[["axis.ticks.length.x.bottom"]]
  }
  for (base in list(cars_pts(), theme_bw(cars_pts()))) {
    p <- theme(base, axis.ticks.length = 2, axis.ticks.length.x = 5)
    expect_identical(side(p), 5)
    expect_identical(side(theme(p, axis.ticks.length.x = NULL)), 2)
  }
})

test_that("a bigger legend.key.size widens the reserved legend column", {
  # a one-letter title, so the key column (not the title) sets the legend width;
  # "factor(cyl)" is wider than the keys + labels with Linux fonts
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    labs(color = "c")
  g <- vellumplot:::.legend_guides(build_panels(p)$scales)
  small <- vellumplot:::.legend_width(g, resolve_of(p))
  big <- vellumplot:::.legend_width(
    g,
    resolve_of(p |> theme(legend.key.size = 12))
  )
  expect_true(big > small)
})

# Defaults falling back to grey50 would disappear into theme_dark()'s grey50
# panel. A hex or waffle fill that close to the panel takes the
# area fill col_mix(ink, paper, 0.2); light themes keep grey50. The colourbar
# frame follows the theme's ink and paper.

# Every fill value in the compiled scene (gpar fills and per-shape fills).
dd_fills <- function(p) {
  s <- unlist(vellum::vl_as_scene_spec(vellum::as_vellum_scene(p)))
  tolower(s[grepl("fill(\\.v[0-9]*)?$", names(s)) & !grepl("_t$", names(s))])
}

# Every stroke value in the compiled scene.
dd_cols <- function(p) {
  s <- unlist(vellum::vl_as_scene_spec(vellum::as_vellum_scene(p)))
  tolower(s[grepl("gp\\.col(\\.v)?$", names(s))])
}

dd_hex <- vplot(mtcars) |> mark_hex(x = wt, y = mpg, fill = NULL, bins = 5)
dd_ink <- "#c7d0f0"
dd_paper <- "#0d0f18"

test_that("an unfilled mark_hex() stays visible on theme_dark()", {
  # light themes: ggplot2's grey50, as before
  for (th in list(identity, theme_gray, theme_bw, theme_minimal)) {
    f <- dd_fills(th(dd_hex))
    expect_true("grey50" %in% f)
    expect_false("grey20" %in% f)
  }
  # theme_dark: the panel is grey50, so the hexes take grey20
  f <- dd_fills(theme_dark(dd_hex))
  expect_true("grey20" %in% f)
  expect_identical(sum(f == "grey50"), 1L) # the panel background alone
  # theme_cyberpunk: its mid grey already stands off the dark panel
  f <- dd_fills(theme_cyberpunk(dd_hex))
  expect_true(tolower(vellumplot:::.col_mix(dd_ink, dd_paper, 0.5)) %in% f)
})

test_that("an explicit or themed hex fill still wins on theme_dark()", {
  p <- vplot(mtcars) |> mark_hex(x = wt, y = mpg, fill = "grey50", bins = 5)
  expect_gt(sum(dd_fills(theme_dark(p)) == "grey50"), 1L)
  q <- theme_dark(dd_hex) |> theme(geom = element_geom(fill = "grey52"))
  expect_true("grey52" %in% dd_fills(q))
  expect_false("grey20" %in% dd_fills(q))
})

test_that("the waffle's fallback fill stays visible on theme_dark()", {
  # vwaffle() always maps fill; the grey is drawn only without a fill scale
  bare <- vellumplot:::.add_layer(
    vellumplot::PlotSpec(data = data.frame(k = factor(rep("a", 4)))),
    "waffle",
    rlang::quos(),
    const_params = list(rows = 2L, flip = FALSE, pad = 0.1)
  )
  expect_true("grey50" %in% dd_fills(bare))
  expect_false("grey20" %in% dd_fills(bare))
  f <- dd_fills(theme_dark(bare))
  expect_true("grey20" %in% f)
  # a mapped waffle draws its palette on either theme
  w <- vwaffle(data.frame(k = c("a", "b"), n = c(3, 7)), k, n)
  expect_identical(
    setdiff(dd_fills(theme_dark(w)), "grey50"),
    setdiff(dd_fills(theme_gray(w)), c("grey92", "grey50"))
  )
})

test_that("the colourbar frame follows the theme's ink and paper", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  b <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    guides(color = guide_coloursteps())
  for (q in list(p, b)) {
    # light: grey50 as before
    expect_true("grey50" %in% dd_cols(q))
    # cyberpunk: no hard-coded grey50 left in the scene
    expect_false("grey50" %in% dd_cols(theme_cyberpunk(q)))
    expect_true(
      tolower(vellumplot:::.col_mix(dd_ink, dd_paper, 0.5)) %in%
        dd_cols(theme_cyberpunk(q))
    )
  }
})

test_that(".contrast_ratio() matches the WCAG formula", {
  expect_equal(vellumplot:::.contrast_ratio("black", "white"), 21)
  expect_equal(vellumplot:::.contrast_ratio("grey50", "grey50"), 1)
})

# Commit-2 new ink: ticks, axis lines, minor gridlines. Each element controls
# pixels iff blanking it changes the rendered image.

diff_px <- function(p1, p2) {
  sum(vellum::vl_scene_raster(p1) != vellum::vl_scene_raster(p2))
}

test_that("axis ticks draw ink (gray has ticks)", {
  expect_gt(
    diff_px(cars_pts(), cars_pts() |> theme(axis.ticks = element_blank())),
    0
  )
})

test_that("minor gridlines draw ink", {
  expect_gt(
    diff_px(
      cars_pts(),
      cars_pts() |> theme(panel.grid.minor = element_blank())
    ),
    0
  )
})

test_that("blanking major gridlines removes ink", {
  expect_gt(
    diff_px(
      cars_pts(),
      cars_pts() |> theme(panel.grid.major = element_blank())
    ),
    0
  )
})

test_that("axis lines draw ink (theme_classic)", {
  cl <- cars_pts() |> theme_classic()
  expect_gt(diff_px(cl, cl |> theme(axis.line = element_blank())), 0)
})

test_that("theme_void removes the panel background", {
  img_gray <- render_px(cars_pts())
  img_void <- render_px(cars_pts() |> theme_void())
  # the grey92 panel fill is gone under void
  expect_gt(count_near(img_gray, c(0.92, 0.92, 0.92)), 1000)
  expect_lt(count_near(img_void, c(0.92, 0.92, 0.92)), 1000)
})

# Themes + concat composition.

test_that("themes set the visual settings", {
  rt0 <- plot_theme(vplot(mtcars))
  expect_identical(rt0[["panel.background"]]@fill, "grey92")
  p <- cars_pts() |> theme_minimal()
  rt <- vellumplot:::.resolve_theme(p@theme)
  expect_true(vellumplot:::.is_blank(rt[["panel.background"]]))
  expect_identical(rt[["panel.grid.major.x"]]@colour, "grey92")
  p2 <- cars_pts() |> theme_bw()
  rt2 <- vellumplot:::.resolve_theme(p2@theme)
  expect_identical(rt2[["panel.background"]]@fill, "white")
})

test_that("set_theme() overrides on top of the current theme", {
  p <- cars_pts() |>
    theme_bw() |>
    set_theme(panel_bg = "ivory")
  rt <- vellumplot:::.resolve_theme(p@theme)
  expect_identical(rt[["panel.background"]]@fill, "ivory")
  # untouched theme_bw gridline value
  expect_identical(rt[["panel.grid.major.x"]]@colour, "grey90")
})

test_that("themed plots render", {
  for (thm in list(theme_minimal, theme_bw, theme_gray)) {
    expect_renders(thm(cars_pts()))
  }
})

# Theme presets, viridis/brewer scales, gradientn, limits=, layouts.

p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
pd <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))

test_that("new theme presets render and round-trip", {
  for (f in list(theme_light, theme_dark, theme_linedraw)) {
    expect_no_error(svg_text(f(pd)))
    expect_no_error(suppressWarnings(from_spec(as_spec(f(pd)))))
  }
})

d <- data.frame(x = 1:10, y = 1:10, g = rep(c("a", "b"), 5))

test_that("an element override on a preset warns; a pristine preset does not", {
  over <- vplot(d) |>
    mark_point(x = x, y = y) |>
    theme_minimal() |>
    theme(axis.text = element_text(color = "red"))
  expect_warning(as_spec(over), "Dropped custom theme elements")

  expect_no_warning(as_spec(
    vplot(d) |> mark_point(x = x, y = y) |> theme_minimal()
  ))
})

# The panel border, drawn over the marks.

border_paths <- function(p) {
  svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(p))
  regmatches(
    svg,
    gregexpr('<path d="M[^"]* Z" fill="none" stroke="#[0-9a-f]{6}"[^>]*>', svg)
  )[[1]]
}

test_that("theme_bw(), theme_light() and theme_linedraw() frame their panels", {
  base <- vplot(mtcars, width = 3, height = 3) |> mark_point(x = wt, y = mpg)
  expect_length(border_paths(base), 0L)
  expect_length(border_paths(theme_classic(base)), 0L)
  frames <- c(bw = "#333333", light = "#b3b3b3", linedraw = "#000000")
  themes <- list(bw = theme_bw, light = theme_light, linedraw = theme_linedraw)
  for (nm in names(themes)) {
    b <- border_paths(themes[[nm]](base))
    expect_length(b, 1L)
    expect_match(b, paste0('stroke="', frames[[nm]], '"'))
  }
  # theme_bw() outlines its strips too, as ggplot2's does
  rt <- .resolve_theme(theme_bw(base)@theme)
  expect_identical(rt[["strip.background"]]@colour, "grey20")
})

test_that("panel.border draws over the marks, its fill ignored", {
  p <- vplot(mtcars, width = 3, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~am) |>
    theme(panel.border = element_rect(colour = "red", fill = "blue"))
  b <- border_paths(p)
  # one per panel, unfilled
  expect_length(b, 2L)
  expect_match(b, 'stroke="#ff0000"')
  s <- vellum::as_vellum_scene(p)
  svg <- vellum::vl_scene_svg(s)
  expect_no_match(svg, 'fill="#0000ff"')
  # after the panel's points
  expect_gt(regexpr('stroke="#ff0000"', svg), regexpr("<circle|<use", svg))
  # theme(panel.border = element_blank()) takes a preset's frame away
  expect_length(
    border_paths(theme_bw(p) |> theme(panel.border = element_blank())),
    0L
  )
})

test_that("panel.border is clipped to the panel with boundary marks too", {
  inset <- vplot(mtcars) |> mark_point(x = hp, y = qsec)
  base <- vplot(mtcars, width = 4, height = 3) |> mark_point(x = wt, y = mpg)
  mixed <- base |>
    annotate("grob", x = 3, y = 25, grob = inset, width = 30, height = 30) |>
    theme_bw()
  graph_only <- vplot(mtcars, width = 4, height = 3) |>
    annotate("grob", x = 3, y = 25, grob = inset, width = 30, height = 30) |>
    theme_bw()
  for (p in list(theme_bw(base), mixed, graph_only)) {
    s <- vellum::as_vellum_scene(p)
    svg <- vellum::vl_scene_svg(s)
    b <- border_paths(p)
    expect_gte(length(b), 1L)
    # the frame's group is clipped (its stroke cut at the panel's edge)
    at <- regexpr(b[[1]], svg, fixed = TRUE)
    before <- substr(svg, 1, at)
    opened <- regmatches(before, gregexpr("<g[^>]*>|</g>", before))[[1]]
    stack <- character()
    for (tag in opened) {
      if (tag == "</g>") {
        stack <- utils::head(stack, -1)
      } else {
        stack <- c(stack, tag)
      }
    }
    expect_true(any(grepl("clip-path", stack)))
  }
})

test_that("every preset draws its minor grid no wider than its major grid", {
  p <- cars_pts()
  presets <- list(
    theme_gray,
    theme_bw,
    theme_minimal,
    theme_light,
    theme_dark,
    theme_linedraw,
    theme_cyberpunk,
    theme_sketch
  )
  for (f in presets) {
    rt <- resolve_of(f(p))
    for (ax in c("x", "y")) {
      major <- rt[[paste0("panel.grid.major.", ax)]]@linewidth
      minor <- rt[[paste0("panel.grid.minor.", ax)]]@linewidth
      expect_lte(minor, major)
    }
  }
  # theme_linedraw() draws ggplot2's hairlines: a tenth and a twentieth of
  # the line width
  rt <- resolve_of(theme_linedraw(p))
  expect_equal(rt[["panel.grid.major.x"]]@linewidth, 0.1)
  expect_equal(rt[["panel.grid.minor.x"]]@linewidth, 0.05)
})

test_that("the minor grid is half the width of the grid it inherits", {
  p <- theme_gray(cars_pts())
  rt <- resolve_of(theme(p, line = element_line(linewidth = 0.3)))
  expect_equal(rt[["panel.grid.minor.y"]]@linewidth, 0.15)
  rt <- resolve_of(theme(p, panel.grid = element_line(linewidth = 2)))
  expect_equal(rt[["panel.grid.major.y"]]@linewidth, 2)
  expect_equal(rt[["panel.grid.minor.y"]]@linewidth, 1)
  rt <- resolve_of(theme(
    theme_linedraw(p),
    panel.grid = element_line(linewidth = 2)
  ))
  expect_equal(rt[["panel.grid.minor.y"]]@linewidth, 0.1)
})
