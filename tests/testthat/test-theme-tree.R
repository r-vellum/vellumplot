# The theme resolver: inheritance, override, and blank propagation.

resolved_theme <- function(theme) vellumplot:::.resolve_theme(theme)
gray <- function() vellumplot:::.theme_gray_complete()

test_that("leaves inherit through the element tree", {
  rt <- resolved_theme(gray())
  # axis.title.x -> axis.title -> title -> text (size 11, colour black)
  expect_identical(rt[["axis.title.x"]]@size, 11)
  expect_identical(rt[["axis.title.x"]]@colour, "black")
  # panel.grid.major.x -> panel.grid -> line (white, lwd 1)
  expect_identical(rt[["panel.grid.major.x"]]@colour, "white")
  expect_identical(rt[["panel.grid.major.x"]]@linewidth, 1)
})

test_that("an intermediate override reaches both child leaves but keeps siblings", {
  th <- vellumplot:::.merge_theme(
    gray(),
    list(axis.title = element_text(size = 20))
  )
  rt <- resolved_theme(th)
  expect_identical(rt[["axis.title.x"]]@size, 20)
  expect_identical(rt[["axis.title.y"]]@size, 20)
  expect_identical(rt[["axis.title.x"]]@colour, "black") # colour still inherited
  expect_identical(rt[["axis.text.x"]]@size, 9) # sibling untouched
})

test_that("element_blank on a leaf short-circuits only that leaf", {
  th <- vellumplot:::.merge_theme(
    gray(),
    list(panel.grid.minor = element_blank())
  )
  rt <- resolved_theme(th)
  expect_true(vellumplot:::.is_blank(rt[["panel.grid.minor.x"]]))
  expect_false(vellumplot:::.is_blank(rt[["panel.grid.major.x"]]))
})

test_that("element_blank on an intermediate propagates to all descendants", {
  th <- vellumplot:::.merge_theme(gray(), list(panel.grid = element_blank()))
  rt <- resolved_theme(th)
  expect_true(vellumplot:::.is_blank(rt[["panel.grid.major.x"]]))
  expect_true(vellumplot:::.is_blank(rt[["panel.grid.minor.y"]]))
})

test_that("a theme() element under a blank parent is drawn, as in ggplot2", {
  p <- cars_pts() |>
    theme_void() |>
    theme(axis.text.x = element_text(colour = "red"))
  rt <- resolved_theme(p@theme)
  # drawn, with its unset properties from the nearest non-blank ancestor
  # (axis.text is blank in theme_void, so text: base size 11)
  expect_false(vellumplot:::.is_blank(rt[["axis.text.x"]]))
  expect_identical(rt[["axis.text.x"]]@colour, "red")
  expect_identical(rt[["axis.text.x"]]@size, 11)
  # the sibling the user did not set stays blank
  expect_true(vellumplot:::.is_blank(rt[["axis.text.y"]]))
  # and the labels reach the scene
  sc <- vellum::as_vellum_scene(p)
  expect_true(any(grepl("#ff0000", vellum::vl_scene_svg(sc), fixed = TRUE)))
})

test_that("a preset's own children stay blank under a blank parent", {
  # theme_classic / theme_void blank panel.grid; the gray base's
  # panel.grid.minor element must not resurface
  for (preset in list(theme_classic, theme_void)) {
    rt <- resolved_theme(preset(vplot(mtcars))@theme)
    expect_true(vellumplot:::.is_blank(rt[["panel.grid.minor.x"]]))
  }
  # a theme() element set blank again is blank
  p <- vplot(mtcars) |>
    theme_void() |>
    theme(axis.text.x = element_text(colour = "red")) |>
    theme(axis.text.x = element_blank())
  expect_true(vellumplot:::.is_blank(resolved_theme(p@theme)[["axis.text.x"]]))
})

test_that("presets resolve every drawn leaf to blank or the right element", {
  cls <- list(
    text = vellumplot:::.element_text,
    line = vellumplot:::.element_line,
    rect = vellumplot:::.element_rect
  )
  for (preset in list(
    theme_gray,
    theme_minimal,
    theme_bw,
    theme_classic,
    theme_void
  )) {
    p <- preset(cars_pts())
    rt <- resolved_theme(p@theme)
    for (slot in vellumplot:::.DRAWN_LEAVES) {
      el <- rt[[slot]]
      ok <- vellumplot:::.is_blank(el) ||
        S7::S7_inherits(el, cls[[vellumplot:::.slot_root(slot)]])
      expect_true(ok, info = paste(slot, "must be blank or its element class"))
    }
    # the key drawn text/line/rect properties are actually populated in gray
    if (identical(preset, theme_gray)) {
      expect_identical(rt[["axis.text.x"]]@size, 9)
      expect_identical(rt[["panel.grid.major.x"]]@colour, "white")
      expect_identical(rt[["panel.background"]]@fill, "grey92")
    }
  }
})

# Text size cascades through the tree via rel().
text_sizes <- function(rt) {
  leaves <- c(
    "plot.title",
    "plot.subtitle",
    "plot.caption",
    "plot.tag",
    "axis.title.x",
    "axis.title.y",
    "legend.title",
    "axis.text.x",
    "axis.text.y",
    "legend.text",
    "strip.text"
  )
  vapply(leaves, function(s) rt[[s]]@size, numeric(1))
}

test_that("default text sizes are unchanged by the rel() cascade", {
  expect_identical(
    text_sizes(resolved_theme(gray())),
    c(
      plot.title = 14,
      plot.subtitle = 11,
      plot.caption = 9,
      plot.tag = 12,
      axis.title.x = 11,
      axis.title.y = 11,
      legend.title = 10,
      axis.text.x = 9,
      axis.text.y = 9,
      legend.text = 9,
      strip.text = 9
    )
  )
})

test_that("theme(text = size) scales every text element", {
  p <- cars_pts() |> theme(text = element_text(size = 22))
  sz <- text_sizes(resolved_theme(p@theme))
  expect_equal(sz, text_sizes(resolved_theme(gray())) * 2)
})

test_that("base_size scales a complete theme", {
  for (preset in list(theme_gray, theme_minimal, theme_bw, theme_cyberpunk)) {
    p <- cars_pts() |> preset(base_size = 22)
    expect_equal(
      text_sizes(resolved_theme(p@theme)),
      text_sizes(resolved_theme(gray())) * 2
    )
  }
  p <- cars_pts() |> theme_bw(base_family = "serif")
  expect_identical(resolved_theme(p@theme)[["axis.text.x"]]@family, "serif")
  expect_snapshot(error = TRUE, theme_gray(vplot(mtcars), base_size = -1))
})

test_that("rel() resolves against the parent element", {
  p <- cars_pts() |>
    theme(
      text = element_text(size = 20),
      axis.text = element_text(size = rel(0.5)),
      axis.text.x = element_text(size = rel(2))
    )
  rt <- resolved_theme(p@theme)
  expect_equal(rt[["axis.text.y"]]@size, 10)
  expect_equal(rt[["axis.text.x"]]@size, 20) # rel(2) of axis.text's 10
  expect_equal(rt[["plot.title"]]@size, 20 * 14 / 11) # title still cascades
  # rel() over an absolute size scales it
  p2 <- cars_pts() |> theme(text = element_text(size = rel(2)))
  expect_equal(resolved_theme(p2@theme)[["axis.title.x"]]@size, 22)
  expect_s3_class(rel(1.5), "rel")
  expect_snapshot(error = TRUE, rel("a"))
})

test_that("a rel() line width resolves against the parent element's width", {
  p <- cars_pts() |>
    theme(
      panel.grid.major = element_line(linewidth = 3),
      panel.grid.major.x = element_line(linewidth = rel(0.5))
    )
  rt <- resolved_theme(p@theme)
  expect_equal(rt[["panel.grid.major.x"]]@linewidth, 1.5)
  expect_equal(rt[["panel.grid.major.y"]]@linewidth, 3)
  expect_false(inherits(rt[["panel.grid.major.x"]]@linewidth, "rel"))
  # over an absolute width in the base theme it scales that width
  rt <- resolved_theme(
    (cars_pts() |> theme(line = element_line(linewidth = rel(2))))@theme
  )
  expect_equal(rt[["panel.grid.major.x"]]@linewidth, 2)
  rt <- resolved_theme(
    (theme_bw(cars_pts()) |>
      theme(panel.border = element_rect(linewidth = rel(2))))@theme
  )
  expect_equal(rt[["panel.border"]]@linewidth, 2)
  # with no width above it, it scales the width of an unset line
  rt <- resolved_theme(
    (cars_pts() |>
      theme(
        panel.border = element_rect(colour = "black", linewidth = rel(3))
      ))@theme
  )
  expect_equal(rt[["panel.border"]]@linewidth, 3)
  expect_false(inherits(rt[["panel.border"]]@linewidth, "rel"))
})

test_that("a rel() line width is drawn at its resolved width", {
  p <- cars_pts() |>
    theme(
      panel.grid.major = element_line(linewidth = 3),
      panel.grid.major.x = element_line(linewidth = rel(0.5))
    )
  svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(p))
  widths <- regmatches(svg, gregexpr('stroke-width="[0-9.]+"', svg))[[1]]
  expect_true('stroke-width="1.5"' %in% widths)
  expect_true('stroke-width="3"' %in% widths)
})

test_that("a text colour still inherits where no preset colour is set", {
  p <- cars_pts() |> theme(text = element_text(colour = "red"))
  rt <- resolved_theme(p@theme)
  expect_identical(rt[["axis.title.x"]]@colour, "red")
  expect_identical(rt[["legend.title"]]@colour, "red")
})

test_that("theme_void() has no plot margin, as in ggplot2", {
  p <- cars_pts() |> theme_void()
  expect_equal(resolved_theme(p@theme)[["plot.margin"]], c(0, 0, 0, 0))
  # so the panel fills the page edge to edge
  m <- scene_model_of(p)$panels
  pan <- m[m$name == "panel-1-1", ]
  expect_equal(c(pan$px0, pan$py0), c(0, 0), tolerance = 1e-6)
  expect_equal(c(pan$px1, pan$py1), c(6, 4) * 96, tolerance = 1e-6)
  # a margin set on top still wins
  q <- p |> theme(plot.margin = c(2, 2, 2, 2))
  expect_equal(resolved_theme(q@theme)[["plot.margin"]], c(2, 2, 2, 2))
})

# A theme's default mark colours (`theme(geom = element_geom())`), so a
# dark theme draws unmapped marks in a light ink.

# The distinct stroke / fill colours drawn inside the plot's layer groups
# (`layer-*`), read off the compiled scene's values.
geom_paints <- function(p) {
  s <- vellum::vl_as_scene_spec(vellum::as_vellum_scene(p))
  out <- list(col = character(), fill = character())
  grab <- function(node, inside) {
    id <- node$id
    if (is.list(id)) {
      id <- id$v
    }
    if (is.character(id) && length(id) == 1L && grepl("^layer-", id)) {
      inside <- TRUE
    }
    if (inside && is.list(node$gp)) {
      for (k in c("col", "fill")) {
        v <- node$gp[[k]]
        if (is.list(v)) {
          v <- v$v
        }
        if (is.character(v)) {
          out[[k]] <<- c(out[[k]], v)
        }
      }
    }
    for (ch in node) {
      if (is.list(ch)) grab(ch, inside)
    }
  }
  grab(s$root, FALSE)
  lapply(out, function(v) unique(tolower(v)))
}

# Every stroke / fill colour anywhere in the scene (legend keys included).
scene_paints <- function(p) {
  s <- unlist(vellum::vl_as_scene_spec(vellum::as_vellum_scene(p)))
  unique(tolower(s[grepl("gp\\.(col|fill)(\\.v)?$", names(s))]))
}

geom_pt <- cars_pts()
geom_bar <- vplot(mtcars) |> mark_bar(x = factor(cyl))
cp_ink <- "#c7d0f0"
cp_paper <- "#0d0f18"

test_that("element_geom() builds and validates a geom element", {
  g <- element_geom(ink = "white", paper = "black", color = "red")
  expect_true(S7::S7_inherits(g, vellumplot:::.element_geom))
  expect_identical(g@ink, "white")
  expect_identical(g@colour, "red")
  expect_null(g@accent)
  expect_error(element_geom(ink = "not-a-colour"), "single colour")
  expect_error(element_geom(paper = c("red", "blue")), "single colour")
  expect_error(theme(geom_pt, geom = element_line()), "element_geom")
})

test_that("theme(geom =) merges onto the theme's geom element", {
  p <- geom_pt |>
    theme(geom = element_geom(ink = "red")) |>
    theme(geom = element_geom(paper = "navy"))
  th <- vellumplot:::.theme_of(p)
  expect_identical(th$geom@ink, "red")
  expect_identical(th$geom@paper, "navy")
})

test_that("light themes keep the built-in mark colours", {
  expect_identical(geom_paints(geom_pt)$col, "black")
  expect_identical(geom_paints(geom_bar)$fill, "grey35")
  box <- vplot(mtcars) |> mark_boxplot(x = factor(cyl), y = mpg)
  expect_true("white" %in% geom_paints(box)$fill)
  sm <- geom_pt |>
    mark_smooth(x = wt, y = mpg, method = "loess", formula = y ~ x)
  expect_true("#3366cc" %in% geom_paints(sm)$col)
  for (th in list(theme_minimal, theme_bw, theme_classic, theme_dark)) {
    expect_identical(geom_paints(th(geom_pt))$col, "black")
    expect_identical(geom_paints(th(geom_bar))$fill, "grey35")
  }
  # the default sketch paper / ink do not recolour the marks
  expect_identical(geom_paints(theme_sketch(geom_pt))$col, "black")
})

test_that("theme_cyberpunk() draws unmapped marks in its light ink", {
  expect_identical(geom_paints(theme_cyberpunk(geom_pt))$col, cp_ink)
  # bars: ggplot2's col_mix(ink, paper, 0.35)
  expect_identical(
    geom_paints(theme_cyberpunk(geom_bar))$fill,
    tolower(vellumplot:::.col_mix(cp_ink, cp_paper, 0.35))
  )
  sm <- geom_pt |>
    mark_smooth(x = wt, y = mpg, method = "loess", formula = y ~ x) |>
    theme_cyberpunk()
  expect_true("#08f7fe" %in% geom_paints(sm)$col)
  # text in ink; a label's background in paper
  lab <- vplot(head(mtcars)) |>
    mark_label(x = wt, y = mpg, label = cyl) |>
    theme_cyberpunk()
  pt <- geom_paints(lab)
  expect_true(cp_ink %in% pt$col)
  expect_true(cp_paper %in% pt$fill)
  box <- vplot(mtcars) |>
    mark_boxplot(x = factor(cyl), y = mpg) |>
    theme_cyberpunk()
  expect_false("white" %in% geom_paints(box)$fill)
})

test_that("constants and mapped scales win over the theme's defaults", {
  red <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = "red") |>
    theme_cyberpunk()
  expect_identical(geom_paints(red)$col, "red")
  filled <- vplot(mtcars) |>
    mark_bar(x = factor(cyl), fill = "steelblue") |>
    theme_cyberpunk()
  expect_identical(geom_paints(filled)$fill, "steelblue")
  mapped <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    theme_cyberpunk()
  cols <- geom_paints(mapped)$col
  expect_false(cp_ink %in% cols)
  expect_true(all(cols %in% tolower(vellumplot:::.NEON_QUAL)))
})

test_that("element_geom(colour =, fill =) override every unmapped default", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    mark_bar(x = factor(cyl)) |>
    theme(geom = element_geom(colour = "orange", fill = "purple"))
  pt <- geom_paints(p)
  expect_true("orange" %in% pt$col)
  expect_true("purple" %in% pt$fill)
  expect_false("grey35" %in% pt$fill)
  # accent alone recolours smooths, leaving the rest as is
  sm <- geom_pt |>
    mark_smooth(x = wt, y = mpg, method = "loess", formula = y ~ x) |>
    theme(geom = element_geom(accent = "darkgreen"))
  sp <- geom_paints(sm)
  expect_true(all(c("black", "darkgreen") %in% sp$col))
  expect_false("#3366cc" %in% sp$col)
})

test_that("a custom theme_sketch() ink and paper colour the marks", {
  p <- theme_sketch(geom_pt, ink = "#eeeeee", paper = "#222222")
  expect_identical(geom_paints(p)$col, "#eeeeee")
})

test_that("legend keys of unmapped colour follow the theme", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, size = hp) |>
    theme_cyberpunk()
  # point keys take the points' default, the theme's ink
  expect_true(tolower(cp_ink) %in% scene_paints(p))
  expect_false("grey35" %in% scene_paints(p))
})

test_that("an aligned composition colours each cell by its own theme", {
  comp <- wrap_plots(list(geom_pt, theme_cyberpunk(geom_pt)))
  paints <- scene_paints(comp)
  expect_true(all(c("black", cp_ink) %in% paints))
})

test_that(".col_mix() matches ggplot2's col_mix()", {
  expect_identical(vellumplot:::.col_mix("black", "white", 0.35), "#595959")
  expect_identical(vellumplot:::.col_mix("black", "white", 0), "black")
  expect_identical(vellumplot:::.col_mix("black", "white", 1), "white")
})

# Areas, ribbons, densities, tiles and rasters fill with ggplot2's
# col_mix(ink, paper, 0.2), not grey50 (theme_dark's panel colour).
band_df <- data.frame(x = 1:5, y = c(1, 3, 2, 4, 3))
tile_grid <- expand.grid(x = 1:3, y = 1:3)
unfilled_plots <- list(
  area = vplot(band_df) |> mark_area(x = x, y = y),
  ribbon = vplot(band_df) |> mark_ribbon(x = x, ymin = y - 1, ymax = y + 1),
  density = vplot(mtcars) |> mark_density(x = mpg),
  tile = vplot(tile_grid) |> mark_tile(x = x, y = y)
)

test_that("unmapped bands and tiles fill with col_mix(ink, paper, 0.2)", {
  for (nm in names(unfilled_plots)) {
    p <- unfilled_plots[[nm]]
    expect_identical(geom_paints(p)$fill, "grey20", info = nm)
    # theme_dark keeps black ink, so the fill stays clear of its grey50 panel
    expect_identical(geom_paints(theme_dark(p))$fill, "grey20", info = nm)
    expect_identical(
      geom_paints(theme_cyberpunk(p))$fill,
      tolower(vellumplot:::.col_mix(cp_ink, cp_paper, 0.2)),
      info = nm
    )
  }
  ras <- vplot(tile_grid) |> mark_raster(x = x, y = y)
  ras_vals <- unlist(vellum::vl_as_scene_spec(vellum::as_vellum_scene(ras)))
  expect_true("grey20" %in% ras_vals)
  expect_false("grey50" %in% ras_vals)
})

test_that("default band and tile fills match ggplot2's layer_data()", {
  skip_if_not_installed("ggplot2", "4.0.0")
  hex <- function(x) {
    m <- grDevices::col2rgb(x)
    sprintf("#%02X%02X%02X", m[1], m[2], m[3])
  }
  gg <- list(
    area = ggplot2::geom_area(ggplot2::aes(x, y), data = band_df),
    ribbon = ggplot2::geom_ribbon(
      ggplot2::aes(x, ymin = y - 1, ymax = y + 1),
      data = band_df
    ),
    tile = ggplot2::geom_tile(ggplot2::aes(x, y), data = tile_grid)
  )
  for (nm in names(gg)) {
    for (th in list(ggplot2::theme_grey(), ggplot2::theme_dark())) {
      ld <- ggplot2::layer_data(ggplot2::ggplot() + gg[[nm]] + th)
      expect_identical(
        hex(unique(ld$fill)),
        hex(geom_paints(unfilled_plots[[nm]])$fill),
        info = nm
      )
    }
  }
})

# Drawn defaults outside the data marks (legend NA keys, sparklines,
# hierarchy / chord chrome, graph pies and label leaders, the outline effect)
# follow the theme's ink / paper / accent; light themes draw them as before.

chrome_paints <- function(p) {
  s <- unlist(vellum::vl_as_scene_spec(vellum::as_vellum_scene(p)))
  unique(tolower(s[grepl("gp\\.(col|fill)(\\.v)?$", names(s))]))
}
ck_ink <- "#c7d0f0"
ck_paper <- "#0d0f18"
ck_accent <- "#08f7fe"
ck_mix <- function(amount) {
  tolower(vellumplot:::.col_mix(ck_ink, ck_paper, amount))
}

test_that(".geom_paint() neutral and accent roles", {
  local_geom <- function(g, code) {
    local_draw_ctx(geom = g)
    code
  }
  g <- list(ink = "white", paper = "black", accent = "cyan", colour = "red")
  expect_identical(local_geom(g, vellumplot:::.geom_paint("grey30")), "red")
  expect_identical(
    local_geom(g, vellumplot:::.geom_paint("grey30", "neutral")),
    vellumplot:::.col_mix("white", "black", 0.3)
  )
  expect_identical(
    local_geom(g, vellumplot:::.geom_paint("firebrick", "accent")),
    "cyan"
  )
  expect_identical(
    local_geom(
      list(ink = "white"),
      vellumplot:::.geom_paint("firebrick", "accent")
    ),
    "firebrick"
  )
  expect_identical(
    local_geom(NULL, vellumplot:::.geom_paint_as("#7f7f7f", "grey50")),
    "#7f7f7f"
  )
})

test_that("a shape legend's NA key draws no glyph in any theme", {
  d <- mtcars
  d$cyl[c(2, 7)] <- NA
  # the missing shapes are not drawn, so their key is blank: no neutral
  # glyph in the default theme's greys or in another theme's ink mix
  p <- vplot(d) |>
    mark_point(x = wt, y = mpg, shape = factor(cyl))
  expect_false(any(
    c("grey70", "grey50") %in% suppressWarnings(chrome_paints(p))
  ))
  cp <- suppressWarnings(chrome_paints(theme_cyberpunk(p)))
  expect_false(any(c(ck_mix(0.7), ck_mix(0.5)) %in% cp))
})

test_that("sparklines take the theme's ink mix and accent", {
  # (a full theme gives a sparkline axis rows its few mm cannot hold: it
  # drops them and warns)
  local_mocked_bindings(.warn_overrun_drops = function(...) NULL)
  sp <- vsparkline(c(3, 5, 2, 8, 6, 9, 4))
  expect_true(all(c("grey30", "firebrick") %in% chrome_paints(sp)))
  cp <- chrome_paints(theme_cyberpunk(sp))
  expect_true(all(c(ck_mix(0.3), ck_accent) %in% cp))
  expect_false(any(c("grey30", "firebrick") %in% cp))
  wl <- vsparkline(c(1, -1, 2, -3), type = "winloss")
  expect_true(all(c("#2c7fb8", "#d7301f") %in% chrome_paints(wl)))
  cp <- chrome_paints(theme_cyberpunk(wl))
  expect_true(all(c(ck_accent, "#d7301f") %in% cp))
  # explicit colours still win
  red <- vsparkline(c(1, 3, 2), color = "red", point_color = "blue")
  expect_true(all(c("red", "blue") %in% chrome_paints(theme_cyberpunk(red))))
  # an annotated sparkline follows its host plot's theme
  host <- cars_pts() |>
    annotate("sparkline", x = 4, y = 30, values = c(1, 3, 2, 5, 4))
  expect_true("grey30" %in% chrome_paints(host))
  expect_true(ck_mix(0.3) %in% chrome_paints(theme_cyberpunk(host)))
})

test_that("hierarchy and chord chrome follow the theme", {
  h <- data.frame(
    id = c("root", "A", "B", "A1", "A2", "B1"),
    parent = c(NA, "root", "root", "A", "A", "B"),
    value = c(NA, NA, NA, 3, 2, 4)
  )
  sun <- vhierarchy(h, id, parent, value, root_label = TRUE)
  expect_true(all(c("white", "black") %in% chrome_paints(sun)))
  cp <- chrome_paints(theme_cyberpunk(sun))
  # (labels inside the cells keep their black / white contrast ink)
  expect_true(all(c(ck_paper, ck_ink) %in% cp))
  tree <- vhierarchy(h, id, parent, value, type = "treemap")
  expect_true(ck_paper %in% chrome_paints(theme_cyberpunk(tree)))
  # branch shades fade toward the paper, not white, on a dark theme
  fills <- function(p) {
    s <- unlist(vellum::vl_as_scene_spec(vellum::as_vellum_scene(p)))
    tolower(s[grepl("fill(\\.v)?[0-9]*$", names(s))])
  }
  lum <- function(cols) colSums(grDevices::col2rgb(cols))
  light <- setdiff(fills(tree), c("white", "grey92", "chr"))
  dark <- setdiff(fills(theme_cyberpunk(tree)), c(ck_paper, "#161b2e", "chr"))
  expect_gt(mean(lum(light)), mean(lum(dark)))
  m <- matrix(
    c(0, 3, 2, 3, 0, 4, 2, 4, 0),
    3,
    dimnames = list(c("a", "b", "c"), c("a", "b", "c"))
  )
  ch <- vchord(m)
  expect_true(all(c("white", "black") %in% chrome_paints(ch)))
  expect_true(all(c(ck_paper, ck_ink) %in% chrome_paints(theme_cyberpunk(ch))))
})

test_that("outline() defaults to the theme's paper", {
  expect_null(outline()@color)
  expect_identical(outline(color = "black")@color, "black")
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, size = 3, effects = list(outline()))
  expect_true("white" %in% chrome_paints(p))
  expect_true(ck_paper %in% chrome_paints(theme_cyberpunk(p)))
  # and round-trips through the spec without a colour
  rt <- spec_from_json(spec_to_json(p))
  expect_null(rt@layers[[1]]@effects[[1]]@color)
})

test_that("graph pie borders and label leaders follow the theme", {
  g <- igraph::make_ring(6)
  igraph::V(g)$a <- 1:6
  igraph::V(g)$b <- 6:1
  pie <- vgraph(g) |> mark_edges() |> mark_node_pie(cols = c("a", "b"))
  expect_true("white" %in% chrome_paints(pie))
  expect_true(ck_paper %in% chrome_paints(theme_cyberpunk(pie)))
  rp <- vplot(head(mtcars, 12)) |>
    mark_point(x = wt, y = mpg) |>
    mark_text(x = wt, y = mpg, label = cyl, repel = TRUE)
  expect_true("grey50" %in% chrome_paints(rp))
  cp <- chrome_paints(theme_cyberpunk(rp))
  expect_true(ck_mix(0.5) %in% cp)
  expect_false("grey50" %in% cp)
})

test_that("tick lengths inherit per side as ggplot2's, rel() scaling the inherited length", {
  # the expected lengths are ggplot2 4.0.3's calc_element() for the same theme
  side_lengths <- function(...) {
    rt <- resolved_theme(vellumplot:::.merge_theme(gray(), list(...)))
    sides <- c("x.bottom", "x.top", "y.left", "y.right")
    list(
      major = vapply(
        sides,
        function(s) rt[[paste0("axis.ticks.length.", s)]],
        numeric(1)
      ),
      minor = vapply(
        sides,
        function(s) rt[[paste0("axis.minor.ticks.length.", s)]],
        numeric(1)
      )
    )
  }
  # the defaults: every side 1.5 mm, minor ticks three quarters of it
  d <- side_lengths()
  expect_equal(unname(d$major), rep(1.5, 4))
  expect_equal(unname(d$minor), rep(1.125, 4))
  got <- side_lengths(
    axis.ticks.length = 2,
    axis.ticks.length.x = 3,
    axis.ticks.length.y.right = 4,
    axis.minor.ticks.length.x.bottom = rel(0.5),
    axis.minor.ticks.length.y = 1,
    axis.minor.ticks.length.y.right = rel(2)
  )
  expect_equal(unname(got$major), c(3, 3, 2, 4))
  # a minor length first takes the minor chain, then its side's major length
  expect_equal(unname(got$minor), c(1.125, 2.25, 1, 2))
  got <- side_lengths(
    axis.ticks.length = 2,
    axis.minor.ticks.length = rel(2),
    axis.minor.ticks.length.x = rel(0.5),
    axis.ticks.length.y.left = rel(2)
  )
  expect_equal(unname(got$major), c(2, 2, 4, 2))
  expect_equal(unname(got$minor), c(2, 2, 8, 4))
})

test_that("minor tick elements inherit from their side's tick element", {
  th <- vellumplot:::.merge_theme(
    gray(),
    list(
      axis.ticks.x.top = element_line(colour = "red"),
      axis.minor.ticks.y.left = element_line(linewidth = 3)
    )
  )
  rt <- resolved_theme(th)
  expect_identical(rt[["axis.minor.ticks.x.top"]]@colour, "red")
  expect_identical(rt[["axis.minor.ticks.x.bottom"]]@colour, "grey20")
  expect_identical(rt[["axis.minor.ticks.y.left"]]@linewidth, 3)
  expect_identical(
    rt[["axis.minor.ticks.y.right"]]@linewidth,
    rt[["axis.ticks.y.right"]]@linewidth
  )
})

test_that("theme() checks plot.title.position and plot.caption.position", {
  expect_error(
    theme(cars_pts(), plot.title.position = "left"),
    "plot.title.position"
  )
  expect_error(
    theme(cars_pts(), plot.caption.position = 1),
    "plot.caption.position"
  )
  q <- theme(cars_pts(), plot.title.position = "plot")
  expect_identical(
    plot_theme(spec_from_json(spec_to_json(q)))[["plot.title.position"]],
    "plot"
  )
  bad <- sub('"plot"', '"left"', spec_to_json(q), fixed = TRUE)
  expect_error(spec_from_json(bad), "plot.title.position")
})

test_that("a theme resolved again comes back the same, and a changed one anew", {
  resolve_new <- vellumplot:::.resolve_theme_new
  th <- gray()
  first <- resolved_theme(th)
  expect_identical(resolved_theme(th), first)
  expect_identical(first, resolve_new(th))
  big <- vellumplot:::.merge_theme(th, list(text = element_text(size = 20)))
  expect_identical(resolved_theme(big), resolve_new(big))
  expect_identical(resolved_theme(big)[["axis.title.x"]]@size, 20)
  # the first theme is still kept, and still right
  expect_identical(resolved_theme(th), first)
  # the default theme is built once
  expect_identical(vellumplot:::.theme_default(), gray())
})

test_that("tick labels, axis titles and axis lines have an element per side", {
  rt <- resolved_theme(
    (theme_gray(cars_pts()) |>
      theme(
        axis.text.x = element_text(colour = "blue"),
        axis.text.x.top = element_text(face = "bold"),
        axis.title.y.right = element_text(colour = "red"),
        axis.line.x.bottom = element_line(colour = "green")
      ))@theme
  )
  # each side inherits from its axis's element
  expect_identical(rt[["axis.text.x.top"]]@colour, "blue")
  expect_identical(rt[["axis.text.x.top"]]@face, "bold")
  expect_identical(rt[["axis.text.x"]]@colour, "blue")
  expect_null(rt[["axis.text.x"]]@face)
  expect_identical(rt[["axis.title.y.right"]]@colour, "red")
  expect_false(identical(rt[["axis.title.y"]]@colour, "red"))
  # the primary side is what the primary axis draws with
  expect_identical(rt[["axis.line.x"]]@colour, "green")
  expect_true(.is_blank(rt[["axis.line.x.top"]]))
  # a secondary side mirrors its axis's margin unless it sets its own
  expect_identical(rt[["axis.title.x.top"]]@margin, rt[["axis.title.x"]]@margin)
  rt <- resolved_theme(
    .merge_theme(
      .theme_default(),
      list(
        axis.title.y = element_text(margin = c(0, 4, 0, 1)),
        axis.text.x.top = element_text(margin = c(0, 0, 3, 0))
      )
    )
  )
  expect_identical(rt[["axis.title.y.right"]]@margin, c(0, 1, 0, 4))
  expect_identical(rt[["axis.title.y.left"]]@margin, c(0, 4, 0, 1))
  expect_identical(rt[["axis.text.x.top"]]@margin, c(0, 0, 3, 0))
  expect_identical(rt[["axis.text.x"]]@margin, .TEXT_MARGINS$axis.text.x)
})

test_that("a side under a blank axis element takes its default margin", {
  rt <- resolved_theme(
    (theme_gray(cars_pts()) |>
      theme(
        axis.text.x = element_blank(),
        axis.text.x.top = element_text(colour = "red"),
        axis.title.y = element_blank(),
        axis.title.y.right = element_text(colour = "red")
      ))@theme
  )
  expect_true(.is_blank(rt[["axis.text.x"]]))
  expect_identical(
    rt[["axis.text.x.top"]]@margin,
    .TEXT_MARGINS$axis.text.x[c(3, 2, 1, 4)]
  )
  expect_identical(
    rt[["axis.title.y.right"]]@margin,
    .TEXT_MARGINS$axis.title.y[c(1, 4, 3, 2)]
  )
})

test_that("the strips of each direction have their own elements under strip.text", {
  rt <- resolved_theme(
    .merge_theme(
      .theme_default(),
      list(
        strip.text = element_text(colour = "blue"),
        strip.text.x = element_text(face = "bold"),
        strip.background.y = element_rect(fill = "gold")
      )
    )
  )
  expect_identical(rt[["strip.text.x"]]@colour, "blue")
  expect_identical(rt[["strip.text.x"]]@face, "bold")
  expect_identical(rt[["strip.text.y"]]@colour, "blue")
  expect_identical(rt[["strip.text.y"]]@angle, 90)
  expect_identical(rt[["strip.background.y"]]@fill, "gold")
  expect_identical(rt[["strip.background.x"]]@fill, "grey85")
  # a strip.text margin reaches both directions unless one sets its own
  rt <- resolved_theme(
    .merge_theme(
      .theme_default(),
      list(
        strip.text = element_text(margin = c(3, 3, 3, 3)),
        strip.text.y = element_text(margin = c(1, 2, 1, 2))
      )
    )
  )
  expect_identical(rt[["strip.text.x"]]@margin, c(3, 3, 3, 3))
  expect_identical(rt[["strip.text.y"]]@margin, c(1, 2, 1, 2))
  # blanking strip.text blanks both
  rt <- resolved_theme(
    (theme_gray(cars_pts()) |> theme(strip.text = element_blank()))@theme
  )
  expect_true(
    .is_blank(rt[["strip.text.x"]]) && .is_blank(rt[["strip.text.y"]])
  )
})
