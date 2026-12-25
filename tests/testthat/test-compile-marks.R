# `.elem_meta()` builds the element meta column-wise, as a data
# frame vellum reads one record per row. Read back through
# `vellum::vl_scene_model()`, it must give exactly the records of the old per-row
# build, kept here as the reference.

ref_elem_meta_rows <- function(rows, ctx) {
  lapply(rows, function(i) {
    rec <- list()
    if (!is.null(ctx$tt)) {
      rec$tooltip <- as.character(ctx$tt[[i]])
    }
    if (!is.null(ctx$hg)) {
      rec$hover_group <- as.character(ctx$hg[[i]])
    }
    if (!is.null(ctx$hc)) {
      rec$hover_color <- as.character(ctx$hc[[i]])
    }
    if (!is.null(ctx$sc)) {
      rec$selected_color <- as.character(ctx$sc[[i]])
    }
    if (!is.null(ctx$hr)) {
      rec$href <- as.character(ctx$hr[[i]])
    }
    if (!is.null(ctx$esrc)) {
      rec$source <- as.character(ctx$esrc[[i]])
    }
    if (!is.null(ctx$etgt)) {
      rec$target <- as.character(ctx$etgt[[i]])
    }
    if (!is.null(ctx$lg)) {
      rec$legend <- ctx$lg[[i]]
    }
    if (!is.null(ctx$fv)) {
      rec$filter_value <- ctx$fv[[i]]
    }
    if (!is.null(ctx$cond_tags)) {
      rec$cond <- ctx$cond_tags
      if (!is.null(ctx$cond_rowvals)) {
        rec$cond_value <- lapply(ctx$cond_rowvals, function(v) v[[i]])
      }
    }
    if (!is.null(ctx$filt_tags)) {
      rec$filt <- ctx$filt_tags
    }
    if (!is.null(ctx$join)) {
      rec$join <- as.character(ctx$join[[i]])
    }
    for (a in names(ctx$iv)) {
      v <- ctx$iv[[a]][[i]]
      if (is.character(v)) {
        rec[[paste0("i", a, "d")]] <- v
      } else {
        rec[[paste0("i", a)]] <- v
      }
    }
    rec
  })
}

# The records vellum makes of a columnar meta, via the public scene model.
via_scene_model <- function(df) {
  n <- nrow(df)
  g <- vellum::vl_points_grob(
    seq(0.1, 0.9, length.out = n),
    0.5,
    key = paste0("k", seq_len(n)),
    meta = df
  )
  vellum::vl_scene_model(
    vellum::vl_scene(2, 2) |> vellum::vl_draw(g)
  )$elements$meta
}

test_that("column-wise element meta equals the per-row build", {
  rows <- c(3L, 1L, 2L, 5L)
  ctxs <- list(
    list(
      lg = list("color:a", "color:b", NULL, c("color:a", "shape:x"), "color:c")
    ),
    list(lg = c("color:a", "color:b", "color:a", "color:c", "color:b")),
    list(
      tt = factor(c("p", "q", "r", "s", "t")),
      hg = 1:5,
      lg = list("color:a", NULL, "color:b", "color:b", NULL),
      fv = c(a = 0.1, b = 0.2, c = NA, d = 0.4, e = 0.5),
      cond_tags = c("s1:color", "s2:alpha"),
      filt_tags = "f",
      join = c("j1", "j2", "j3", "j4", "j5")
    ),
    list(
      tt = list("a", NULL, c("x", "y"), 4, "e"),
      hc = rep("red", 5),
      sc = rep("#00ff00", 5),
      hr = paste0("https://example.org/", 1:5),
      esrc = letters[1:5],
      etgt = LETTERS[1:5],
      fv = list(1, NULL, 3, 4, NULL)
    ),
    # the fields whose shape used to need the per-row build
    list(
      tt = letters[1:5],
      cond_tags = c("s1:color", "s2:size"),
      cond_rowvals = list(
        "s1:color" = c("red", "blue", "red", "green", "grey"),
        "s2:size" = list(1, 2, 3, 4, 5)
      ),
      iv = list(
        x = c(0.5, 1.5, NA, 3.5, 4.5),
        xh = 1:5 + 0.5,
        y = c("a", "b", "c", "d", "e")
      )
    )
  )
  for (ctx in ctxs) {
    df <- vellumplot:::.elem_meta_df(rows, ctx)
    expect_s3_class(df, "data.frame")
    expect_identical(nrow(df), length(rows))
    expect_identical(via_scene_model(df), ref_elem_meta_rows(rows, ctx))
  }
})

test_that("plain fields are plain columns, so no record is built per point", {
  ctx <- list(
    tt = paste("pt", 1:5),
    lg = c("color:a", "color:b", "color:a", "color:c", "color:b"),
    fv = c(0.1, 0.2, 0.3, 0.4, 0.5),
    iv = list(x = c(1, 2, 3, 4, 5))
  )
  df <- vellumplot:::.elem_meta_df(1:5, ctx)
  expect_named(df, c("tooltip", "legend", "filter_value", "ix"))
  expect_false(any(vapply(df, is.list, logical(1))))
})

test_that("legend membership lists every series key per element", {
  sc <- list(type = "discrete")
  L <- list(
    n = 3L,
    values = list(color = c("a", "b", "a"), shape = c("x", "y", "z"))
  )
  scales <- list(color = sc, shape = list(type = "discrete"))
  expect_identical(
    vellumplot:::.legend_membership(L, scales),
    list(
      c("color:a", "shape:x"),
      c("color:b", "shape:y"),
      c("color:a", "shape:z")
    )
  )
  L$values$shape <- NULL
  expect_identical(
    vellumplot:::.legend_membership(L, scales),
    c("color:a", "color:b", "color:a")
  )
})

# Per-layer blend modes (vellum vl_viewport(blend=)): a layer composites as one
# isolated group against the backdrop.

test_that("blend defaults to normal and is recorded", {
  expect_identical(
    (cars_pts())@layers[[1]]@blend,
    "normal"
  )
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, blend = "multiply")
  expect_identical(p@layers[[1]]@blend, "multiply")
})

test_that("an unknown blend mode errors at build time", {
  expect_error(
    vplot(mtcars) |> mark_point(x = wt, y = mpg, blend = "glow"),
    "blend"
  )
})

test_that("multiply compositing of two overlapping layers darkens the overlap", {
  # orange (#D55E00) under blue (#0072B2, multiply): overlap -> ~ (0, 0.17, 0)
  p <- vplot(mtcars, width = 4, height = 3) |>
    mark_point(x = wt, y = mpg, size = 9, color = "#D55E00") |>
    mark_point(x = wt, y = mpg, size = 9, color = "#0072B2", blend = "multiply")
  img <- render_px(p)
  blue <- as.numeric(grDevices::col2rgb("#0072B2")) / 255
  orange <- as.numeric(grDevices::col2rgb("#D55E00")) / 255
  mult <- blue * orange
  # the multiplied colour appears, and it is darker than either source
  expect_gt(count_near(img, mult, tol = 0.1), 0)
  expect_equal(count_near(img, blue, tol = 0.05) >= 0, TRUE)
  expect_lt(sum(mult), sum(blue))
  expect_lt(sum(mult), sum(orange))
})

test_that("a normal-blend layer renders like an unwrapped layer (no error)", {
  expect_renders(vplot(mtcars) |> mark_point(x = wt, y = mpg, blend = "normal"))
})

# Interactivity declarations: `tooltip=` / `data_id=` / `hover_group=` on
# any mark flow per-row into the vellum scene as element keys/metadata (SVG
# `data-key` + `vl_scene_model()`), and are inert on a static render.

df <- data.frame(wt = mtcars$wt, mpg = mtcars$mpg, model = rownames(mtcars))
model_of <- function(p) scene_model_of(p)
points_of <- function(p) {
  el <- model_of(p)$elements
  el[el$mark == "point", ]
}
# Data-mark points only. A colour scale also draws legend key glyphs (point
# grobs too): non-interactive by default (NA key), or — when the plot is
# interactive — tagged with a "legend:<aes>:<level>" key. Exclude both.
data_points_of <- function(p) {
  pts <- points_of(p)
  pts <- pts[!is.na(pts$key), , drop = FALSE]
  pts[!grepl("^legend:", pts$key), , drop = FALSE]
}

test_that("data_id becomes a per-element data-key in the SVG", {
  p <- vplot(df) |> mark_point(x = wt, y = mpg, data_id = model)
  svg <- scene_svg_of(p)
  expect_match(svg, "data-key=")
  expect_match(svg, 'data-key="Mazda RX4"', fixed = TRUE)
  expect_match(svg, 'data-key="Valiant"', fixed = TRUE)
})

test_that("tooltip + data_id surface per element in vl_scene_model()", {
  p <- vplot(df) |>
    mark_point(x = wt, y = mpg, tooltip = model, data_id = model)
  el <- data_points_of(p)
  expect_equal(nrow(el), nrow(df))
  expect_setequal(el$key, df$model)
  # meta carries the tooltip aligned to its element
  i <- match("Mazda RX4", el$key)
  expect_equal(el$meta[[i]]$tooltip, "Mazda RX4")
})

test_that("a plot with no interactivity declarations is unchanged (no data-key)", {
  p <- vplot(df) |> mark_point(x = wt, y = mpg)
  expect_no_match(scene_svg_of(p), "data-key")
  # every element carries an NA key (geometry only)
  expect_true(all(is.na(points_of(p)$key)))
})

test_that("tooltip without data_id defaults the key to row identity", {
  # panel, layer and row
  p <- vplot(df) |> mark_point(x = wt, y = mpg, tooltip = model)
  el <- data_points_of(p)
  expect_setequal(el$key, paste0("p1-1:l1:", seq_len(nrow(df))))
  expect_match(scene_svg_of(p), 'data-key="p1-1:l1:1"', fixed = TRUE)
})

test_that("a constant tooltip recycles to every element", {
  p <- vplot(df) |> mark_point(x = wt, y = mpg, data_id = model, tooltip = "hi")
  el <- data_points_of(p)
  expect_true(all(vapply(
    el$meta,
    function(m) identical(m$tooltip, "hi"),
    logical(1)
  )))
})

test_that("data_id keys survive style grouping (colour splits into groups)", {
  p <- vplot(df) |>
    mark_point(x = wt, y = mpg, color = factor(mtcars$cyl), data_id = model)
  el <- data_points_of(p)
  # one element per row, each with its own key, despite multiple style groups
  expect_equal(nrow(el), nrow(df))
  expect_setequal(el$key, df$model)
})

test_that("bars carry per-bar keys", {
  db <- data.frame(cat = c("a", "b", "c"), val = c(3, 1, 2))
  p <- vplot(db) |> mark_bar(x = cat, y = val, data_id = cat, tooltip = val)
  el <- model_of(p)$elements
  bars <- el[el$mark == "rect" & !is.na(el$key), ]
  expect_setequal(bars$key, c("a", "b", "c"))
})

test_that("segments carry per-element keys", {
  ds <- data.frame(
    x = c(0, 1),
    y = c(0, 1),
    xe = c(1, 2),
    ye = c(1, 0),
    id = c("s1", "s2")
  )
  p <- vplot(ds) |>
    mark_segment(x = x, y = y, xend = xe, yend = ye, data_id = id)
  el <- model_of(p)$elements
  segs <- el[el$mark == "segment" & !is.na(el$key), ]
  expect_setequal(segs$key, c("s1", "s2"))
})

test_that("mark_sf carries per-feature keys (polygons) into SVG + scene_model", {
  skip_if_not_installed("sf")
  nc <- sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
  p <- vplot(nc) |> mark_sf(tooltip = CNTY_ID, data_id = CNTY_ID)
  sc <- as_vellum_scene(p)
  expect_match(vellum::vl_scene_svg(sc), "data-key=")
  el <- vellum::vl_scene_model(sc)$elements
  keyed <- el[!is.na(el$key), ]
  # one keyed path element per county
  expect_equal(nrow(keyed), nrow(nc))
  expect_true(all(keyed$mark == "path"))
  expect_setequal(keyed$key, as.character(nc$CNTY_ID))
  # tooltip aligned to the feature
  i <- match(as.character(nc$CNTY_ID[1]), keyed$key)
  expect_equal(keyed$meta[[i]]$tooltip, as.character(nc$CNTY_ID[1]))
})

test_that("per-element hover_color / selected_color resolve into element meta", {
  df <- data.frame(wt = mtcars$wt, mpg = mtcars$mpg, cyl = factor(mtcars$cyl))
  p <- vplot(df) |>
    mark_point(
      x = wt,
      y = mpg,
      data_id = seq_len(nrow(df)),
      hover_color = ifelse(mtcars$cyl == 8, "red", "blue"),
      selected_color = "black"
    )
  el <- data_points_of(p)
  expect_equal(nrow(el), nrow(df))
  # hover_color is data-driven (per row); selected_color is constant (recycled)
  hc <- vapply(
    el$meta,
    function(m) m$hover_color %||% NA_character_,
    character(1)
  )
  expect_setequal(unique(hc), c("red", "blue"))
  expect_true(all(vapply(
    el$meta,
    function(m) identical(m$selected_color, "black"),
    logical(1)
  )))
})

test_that("href resolves into element meta, per row or as a constant", {
  df <- data.frame(x = 1:3, y = 1:3, id = c("a", "b", "c"))
  p <- vplot(df) |>
    mark_point(x = x, y = y, href = paste0("https://example.org/", id))
  el <- data_points_of(p)
  expect_equal(
    vapply(el$meta, function(m) m$href, character(1)),
    paste0("https://example.org/", c("a", "b", "c"))
  )
  # an href alone makes the element interactive, with a default key
  expect_true(all(nzchar(el$key)))
  p2 <- vplot(df) |> mark_point(x = x, y = y, href = "/docs")
  el2 <- data_points_of(p2)
  expect_true(all(vapply(el2$meta, function(m) m$href == "/docs", logical(1))))
  expect_false("href" %in% names(p@layers[[1]]@encoding))
})

test_that("British-spelled hover_colour / selected_colour are reserved, not aesthetics", {
  df <- data.frame(wt = mtcars$wt, mpg = mtcars$mpg, cyl = factor(mtcars$cyl))
  p <- vplot(df) |>
    mark_point(
      x = wt,
      y = mpg,
      data_id = seq_len(nrow(df)),
      hover_colour = ifelse(mtcars$cyl == 8, "red", "blue"),
      selected_colour = "black"
    )
  # The British spellings are pulled into the layer's interactivity slot (under
  # the normalised American names), not leaked into encoding/params as bogus aes.
  layer <- p@layers[[1]]
  expect_true(all(
    c("hover_color", "selected_color") %in% names(layer@interactivity)
  ))
  expect_false(any(
    c("hover_color", "hover_colour", "selected_color", "selected_colour") %in%
      names(layer@encoding)
  ))
  expect_false(any(
    c("hover_color", "hover_colour", "selected_color", "selected_colour") %in%
      names(layer@params)
  ))
  # ...and they resolve into element meta exactly like the American spelling.
  el <- data_points_of(p)
  hc <- vapply(
    el$meta,
    function(m) m$hover_color %||% NA_character_,
    character(1)
  )
  expect_setequal(unique(hc), c("red", "blue"))
})

test_that("a wrong-length interactivity vector is rejected", {
  # length 1 (recycled) and length n (per row) are fine; anything else misaligns.
  expect_no_error(
    as_vellum_scene(vplot(df) |> mark_point(x = wt, y = mpg, tooltip = "hi"))
  )
  expect_error(
    as_vellum_scene(
      vplot(df) |> mark_point(x = wt, y = mpg, tooltip = c("a", "b", "c"))
    ),
    "length 1 or"
  )
})

test_that("interactivity declarations do not perturb the rendered pixels", {
  base <- vplot(df) |> mark_point(x = wt, y = mpg)
  keyed <- vplot(df) |>
    mark_point(x = wt, y = mpg, tooltip = model, data_id = model)
  expect_identical(
    vellum::vl_scene_raster(base),
    vellum::vl_scene_raster(keyed)
  )
})

# --- Legend interaction: discrete legend swatches drive their data series. -----
# When a plot is interactive, discrete colour/shape swatches are tagged with a
# `legend_for = "<aes>:<level>"` key so vellumwidget can project a swatch back onto the
# whole series, and every data mark carries its series membership in `meta$legend`.

legend_df <- data.frame(
  wt = mtcars$wt,
  mpg = mtcars$mpg,
  model = rownames(mtcars),
  cyl = factor(mtcars$cyl)
)
swatches_of <- function(p) {
  el <- model_of(p)$elements
  el[!is.na(el$key) & grepl("^legend:", el$key), ]
}

test_that("discrete colour legend swatches carry legend_for + tooltip", {
  p <- vplot(legend_df) |>
    mark_point(x = wt, y = mpg, color = cyl, data_id = model)
  sw <- swatches_of(p)
  expect_equal(nrow(sw), nlevels(legend_df$cyl))
  lf <- vapply(
    sw$meta,
    function(m) m[["legend_for"]] %||% NA_character_,
    character(1)
  )
  expect_setequal(lf, paste0("color:", levels(legend_df$cyl)))
  # tooltip mirrors the level label; swatches must NOT carry series membership
  tt <- vapply(
    sw$meta,
    function(m) m[["tooltip"]] %||% NA_character_,
    character(1)
  )
  expect_setequal(tt, levels(legend_df$cyl))
  expect_true(all(vapply(
    sw$meta,
    function(m) is.null(m[["legend"]]),
    logical(1)
  )))
})

test_that("data marks carry their colour-series membership in meta$legend", {
  p <- vplot(legend_df) |>
    mark_point(x = wt, y = mpg, color = cyl, data_id = model)
  el <- data_points_of(p)
  expect_equal(nrow(el), nrow(legend_df))
  i <- match("Mazda RX4", el$key) # cyl == 6
  expect_identical(el$meta[[i]][["legend"]], "color:6")
  j <- match("Cadillac Fleetwood", el$key) # cyl == 8
  expect_identical(el$meta[[j]][["legend"]], "color:8")
})

test_that("legend tagging is inert without interactivity declarations", {
  p <- vplot(legend_df) |> mark_point(x = wt, y = mpg, color = cyl)
  expect_no_match(scene_svg_of(p), "legend:")
  expect_equal(nrow(swatches_of(p)), 0L)
  el <- points_of(p)
  expect_true(all(vapply(
    el$meta,
    function(m) is.null(m[["legend"]]),
    logical(1)
  )))
})

test_that("a plot with only a selection keys its swatches and series", {
  # select_point() keys the marks (default keys) without data_id / tooltip;
  # its legend swatches and the marks' series membership follow, so a legend
  # click reaches the series
  p <- vplot(legend_df) |>
    mark_point(x = wt, y = mpg, color = cyl) |>
    select_point("s")
  sw <- swatches_of(p)
  expect_setequal(sw$key, paste0("legend:color:", levels(legend_df$cyl)))
  el <- points_of(p)
  el <- el[!is.na(el$key) & !startsWith(el$key, "legend:"), ]
  expect_equal(nrow(el), nrow(legend_df))
  expect_setequal(
    vapply(el$meta, function(m) m[["legend"]] %||% NA_character_, ""),
    paste0("color:", levels(legend_df$cyl))
  )
})

test_that("a layer keyed by its conditions joins its legend's series", {
  # a cell conditioning on a selection another cell declares: its marks and
  # swatches are keyed by the condition alone, and carry their series, so a
  # click on the collected legend reaches both cells
  cs <- vplot(legend_df) |>
    mark_point(x = wt, y = mpg, color = cyl) |>
    select_point("s")
  cp <- vplot(legend_df) |>
    mark_point(x = wt, y = mpg, color = cyl, alpha = condition("s", 1, 0.2))
  expect_true(vellumplot:::.spec_interactive(cp))
  el <- model_of(hconcat(cs, cp))$elements
  el <- el[!is.na(el$key) & startsWith(el$key, "cell-2:"), ]
  expect_equal(nrow(el), nrow(legend_df))
  expect_true(all(vapply(
    el$meta,
    function(m) !is.null(m[["legend"]]),
    NA
  )))
})

test_that("merged colour+shape legend swatches carry the colour series key", {
  # colour and shape mapped to the same discrete variable -> one merged guide.
  p <- vplot(legend_df) |>
    mark_point(x = wt, y = mpg, color = cyl, shape = cyl, data_id = model)
  guides <- vellumplot:::.legend_guides(build_panels(p)$scales)
  expect_identical(guides[[1]]$kind, "merged")
  sw <- swatches_of(p)
  expect_equal(nrow(sw), nlevels(legend_df$cyl))
  lf <- vapply(
    sw$meta,
    function(m) m[["legend_for"]] %||% NA_character_,
    character(1)
  )
  expect_setequal(lf, paste0("color:", levels(legend_df$cyl)))
  # the reciprocal membership on the data marks joins on the same key (a merged
  # mark carries both its colour and shape series, so the swatch's color: key
  # matches)
  el <- data_points_of(p)
  i <- match("Mazda RX4", el$key) # cyl == 6
  expect_true("color:6" %in% el$meta[[i]][["legend"]])
})

# ---- binned colour legends ------------------------------------------

binned_df <- data.frame(
  wt = mtcars$wt,
  mpg = mtcars$mpg,
  hp = mtcars$hp,
  cyl = factor(mtcars$cyl),
  model = rownames(mtcars)
)
binned_df$hp[3] <- NA
legend_of <- function(meta) {
  vapply(meta, function(m) m[["legend"]] %||% NA_character_, "")
}
legend_for_of <- function(meta) {
  vapply(meta, function(m) m[["legend_for"]] %||% NA_character_, "")
}

# Every data mark joins exactly one swatch key, and the swatch it joins is
# painted in the mark's own colour. A mark with a missing value joins the NA
# key, or (`na_key = FALSE`, a colour bar, which has none) no key.
expect_binned_membership <- function(p, n = nrow(binned_df), na_key = TRUE) {
  el <- model_of(p)$elements
  sw <- el[!is.na(el$key) & startsWith(el$key, "legend:"), ]
  pts <- data_points_of(p)
  expect_equal(nrow(pts), n)
  lg <- legend_of(pts$meta)
  lf <- legend_for_of(sw$meta)
  miss <- pts$key %in% binned_df$model[is.na(binned_df$hp)]
  if (na_key) {
    expect_false(anyNA(lg))
  } else {
    expect_true(all(is.na(lg[miss])))
    expect_false(anyNA(lg[!miss]))
  }
  expect_true(all(lg[!is.na(lg)] %in% lf))
  invisible(list(points = pts, legend = lg, swatches = sw, legend_for = lf))
}

test_that("binned colour marks carry their class's legend key", {
  p <- vplot(binned_df) |>
    mark_point(x = wt, y = mpg, color = hp, data_id = model) |>
    scale_color_binned()
  r <- expect_binned_membership(p, na_key = FALSE)
  key <- function(m) r$legend[match(m, r$points$key)]
  expect_identical(key("Mazda RX4"), "color:(100, 150]") # hp 110
  expect_identical(key("Merc 240D"), "color:\u2264 100") # hp 62
  expect_identical(key("Maserati Bora"), "color:> 300") # hp 335
  # the missing value: the stepped colour bar has no NA key
  expect_identical(key("Datsun 710"), NA_character_)
  # the classes the marks fall in are the ones they are painted in: as many
  # marks per key as ggplot2 bins into each class (findInterval, right-closed)
  hp <- binned_df$hp[!is.na(binned_df$hp)]
  cls <- cut(hp, c(-Inf, 100, 150, 200, 250, 300, Inf))
  expect_equal(
    unname(as.vector(table(r$legend)[c(
      "color:\u2264 100",
      "color:(100, 150]",
      "color:(150, 200]",
      "color:(200, 250]",
      "color:(250, 300]",
      "color:> 300"
    )])),
    unname(as.vector(table(cls)))
  )
})

test_that("binned membership follows a reversed legend and show.limits", {
  base <- vplot(binned_df) |>
    mark_point(x = wt, y = mpg, color = hp, data_id = model)
  # guide_legend() keys the breaks, as ggplot2 4.x: a mark joins the key of
  # the break that closes its class; the class past the last break and a
  # missing value join none
  keyed <- function(p) {
    el <- model_of(p)$elements
    sw <- el[!is.na(el$key) & startsWith(el$key, "legend:"), ]
    pts <- data_points_of(p)
    list(
      points = pts,
      legend = legend_of(pts$meta),
      legend_for = legend_for_of(sw$meta)
    )
  }
  key <- function(r, m) r$legend[match(m, r$points$key)]
  ref <- keyed(base |> scale_color_binned() |> guides(color = guide_legend()))
  expect_identical(ref$legend_for, paste0("color:", seq(100, 300, by = 50)))
  expect_identical(key(ref, "Mazda RX4"), "color:150") # hp 110
  expect_identical(key(ref, "Merc 240D"), "color:100") # hp 62
  expect_identical(key(ref, "Maserati Bora"), NA_character_) # hp 335
  expect_identical(key(ref, "Datsun 710"), NA_character_) # missing
  # under show.limits the keys stay at the breaks, so the marks join the
  # same keys
  lim <- keyed(
    base |>
      scale_color_binned(show.limits = TRUE) |>
      guides(color = guide_legend())
  )
  expect_identical(lim$legend_for, ref$legend_for)
  expect_identical(lim$legend, ref$legend)
  rev_legend <- keyed(
    base |>
      scale_color_binned() |>
      guides(color = guide_legend(reverse = TRUE))
  )
  # reversing the keys leaves every mark in its class
  expect_identical(rev_legend$legend, ref$legend)
  expect_identical(rev(rev_legend$legend_for), ref$legend_for)
  # guide_bins(reverse =, show.limits =): same keys, no NA key
  bins <- vplot(binned_df[!is.na(binned_df$hp), ]) |>
    mark_point(x = wt, y = mpg, color = hp, data_id = model) |>
    scale_color_binned() |>
    guides(color = guide_bins(reverse = TRUE, show.limits = TRUE))
  expect_binned_membership(bins, n = nrow(binned_df) - 1L)
  # the scale's show.limits closes the outer classes: "[50, 100]", "(300, 350]"
  lim <- expect_binned_membership(
    base |> scale_color_binned(show.limits = TRUE),
    na_key = FALSE
  )
  expect_true("color:[50, 100]" %in% lim$legend)
  expect_true("color:(300, 350]" %in% lim$legend)
  expect_false(any(grepl("\u2264|>", lim$legend)))
})

test_that("marks join the closing break of a class two keys share", {
  # a break at the lower limit (52, the smallest hp) falls in the first class,
  # which 100 closes: ggplot2 draws both keys, and the marks join 100
  d <- binned_df[!is.na(binned_df$hp), ]
  for (rev in c(FALSE, TRUE)) {
    p <- vplot(d) |>
      mark_point(x = wt, y = mpg, color = hp, data_id = model) |>
      scale_color_binned(breaks = c(52, 100, 150, 200, 250, 300)) |>
      guides(color = guide_legend(reverse = rev))
    pts <- data_points_of(p)
    lg <- legend_of(pts$meta)
    low <- d$hp[match(pts$key, d$model)] <= 100
    expect_true(all(lg[low] == "color:100"))
    expect_false("color:52" %in% lg)
  }
})

test_that("a stepped colour bar's segments are keyed swatches", {
  for (pos in c("right", "bottom")) {
    for (rev in c(FALSE, TRUE)) {
      p <- vplot(binned_df) |>
        mark_point(x = wt, y = mpg, color = hp, data_id = model) |>
        scale_color_binned() |>
        guides(color = guide_coloursteps(reverse = rev)) |>
        theme(legend.position = pos)
      r <- expect_binned_membership(p, na_key = FALSE)
      # six class segments, each joining its marks, and no NA key
      expect_equal(nrow(r$swatches), 6L)
      expect_setequal(r$legend_for, unique(r$legend[!is.na(r$legend)]))
    }
  }
})

test_that("a binned fill beside a discrete colour legend keys fill:<class>", {
  p <- vplot(binned_df) |>
    mark_point(
      x = wt,
      y = mpg,
      fill = hp,
      color = cyl,
      shape = 21,
      data_id = model
    ) |>
    scale_fill_binned()
  pts <- data_points_of(p)
  i <- match("Mazda RX4", pts$key)
  expect_setequal(pts$meta[[i]][["legend"]], c("color:6", "fill:(100, 150]"))
  sw <- swatches_of(p)
  expect_true("fill:(100, 150]" %in% legend_for_of(sw$meta))
})

test_that("a censored binned mark joins no series without an NA key", {
  d <- binned_df[!is.na(binned_df$hp), ]
  p <- vplot(d) |>
    mark_point(x = wt, y = mpg, color = hp, data_id = model) |>
    scale_color_steps(limits = c(100, 250), oob = "censor")
  pts <- data_points_of(p)
  lg <- legend_of(pts$meta)
  out <- d$hp < 100 | d$hp > 250
  expect_true(all(is.na(lg[match(d$model[out], pts$key)])))
  expect_false(anyNA(lg[match(d$model[!out], pts$key)]))
  expect_false("color:NA" %in% legend_for_of(swatches_of(p)$meta))
  # with a shape legend too, the censored marks keep only their shape key
  q <- vplot(d) |>
    mark_point(x = wt, y = mpg, color = hp, shape = cyl, data_id = model) |>
    scale_color_steps(limits = c(100, 250), oob = "censor")
  pts <- data_points_of(q)
  i <- match("Maserati Bora", pts$key) # hp 335, cyl 8
  expect_identical(pts$meta[[i]][["legend"]], "shape:8")
  # guide_legend()'s keys at the breaks draw no NA key either, with missing
  # data too, so the censored marks join none
  r <- vplot(binned_df) |>
    mark_point(x = wt, y = mpg, color = hp, data_id = model) |>
    scale_color_steps(limits = c(100, 250), oob = "censor") |>
    guides(color = guide_legend())
  pts <- data_points_of(r)
  i <- match("Maserati Bora", pts$key)
  expect_identical(legend_of(pts$meta)[i], NA_character_)
  expect_false("color:NA" %in% legend_for_of(swatches_of(r)$meta))
})

test_that("binned membership is inert on a static plot", {
  p <- vplot(binned_df) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_binned()
  expect_no_match(scene_svg_of(p), "legend:")
  expect_true(all(is.na(legend_of(points_of(p)$meta))))
})

# ---- size, alpha, line width and line type legends --------------------------

# The marks' legend keys and the swatches' keys of plot `p`.
legend_join <- function(p, marks = data_points_of) {
  pts <- marks(p)
  sw <- swatches_of(p)
  list(
    points = pts,
    legend = lapply(pts$meta, function(m) m[["legend"]]),
    legend_for = legend_for_of(sw$meta)
  )
}

# The keyed data marks of any kind (lines, segments), legend swatches left out.
keyed_marks <- function(p) {
  el <- model_of(p)$elements
  el[!is.na(el$key) & !grepl("^legend:", el$key), , drop = FALSE]
}

test_that("discrete size, alpha and line type legends key their series", {
  pt <- function(...) {
    vplot(legend_df) |> mark_point(x = wt, y = mpg, ..., data_id = model)
  }
  for (aes in c("size", "alpha")) {
    p <- suppressWarnings(pt(!!aes := cyl))
    r <- suppressWarnings(legend_join(p))
    expect_setequal(r$legend_for, paste0(aes, ":", levels(legend_df$cyl)))
    expect_identical(
      unlist(r$legend),
      paste0(aes, ":", legend_df$cyl[match(r$points$key, legend_df$model)])
    )
  }
  lt <- vplot(legend_df) |>
    mark_line(x = wt, y = mpg, linetype = cyl, data_id = model)
  r <- legend_join(lt, keyed_marks)
  expect_setequal(r$legend_for, paste0("linetype:", levels(legend_df$cyl)))
  expect_true(all(unlist(r$legend) %in% r$legend_for))
  expect_setequal(unlist(r$legend), r$legend_for)
})

test_that("a binned size legend keys each mark by the bin it falls in", {
  base <- vplot(binned_df) |>
    mark_point(x = wt, y = mpg, size = hp, data_id = model)
  key <- function(r, m) unlist(r$legend[match(m, r$points$key)])
  # (the row with a missing hp warns that it is dropped)
  join <- function(p) suppressWarnings(legend_join(p))
  r <- join(base |> scale_size_binned())
  expect_true(all(unlist(r$legend) %in% r$legend_for))
  expect_identical(key(r, "Mazda RX4"), "size:(100, 150]") # hp 110
  expect_identical(key(r, "Merc 240D"), "size:\u2264 100") # hp 62
  expect_identical(key(r, "Maserati Bora"), "size:> 300") # hp 335
  # a reversed bins legend reverses the keys, not the marks' bins
  rev_bins <- join(
    base |> scale_size_binned() |> guides(size = guide_bins(reverse = TRUE))
  )
  expect_identical(
    rev(rev_bins$legend_for),
    r$legend_for[!grepl(":NA$", r$legend_for)]
  )
  expect_identical(
    rev_bins$legend[!is.na(binned_df$hp)],
    r$legend[!is.na(binned_df$hp)]
  )
  # guide_bins() on a continuous scale bins it at its breaks: "[lo, b1]",
  # then "(b1, b2]", ...; a missing value joins no bin
  cont <- join(base |> guides(size = guide_bins()))
  expect_identical(cont$legend_for[[1]], "size:[52, 100]")
  expect_identical(key(cont, "Mazda RX4"), "size:(100, 150]") # hp 110
  expect_identical(key(cont, "Hornet 4 Drive"), "size:(100, 150]") # hp 110
  expect_identical(key(cont, "Merc 240D"), "size:[52, 100]") # hp 62
  expect_null(key(cont, "Datsun 710")) # hp missing
  expect_true(all(unlist(cont$legend) %in% cont$legend_for))
})

test_that("guide_bins() bins a value by the scale's oob, as it is drawn", {
  d <- binned_df[!is.na(binned_df$hp), ]
  base <- vplot(d) |> mark_point(x = wt, y = mpg, size = hp, data_id = model)
  key <- function(r, m) unlist(r$legend[match(m, r$points$key)])
  # squished onto the limits, the marks past them join the end bins
  sq <- legend_join(
    base |>
      scale_size(limits = c(100, 250), oob = scales::oob_squish) |>
      guides(size = guide_bins())
  )
  ends <- sq$legend_for[c(1, length(sq$legend_for))]
  expect_identical(key(sq, "Merc 240D"), ends[[1]]) # hp 62
  expect_identical(key(sq, "Maserati Bora"), ends[[2]]) # hp 335
  expect_true(all(unlist(sq$legend) %in% sq$legend_for))
  expect_length(unlist(sq$legend), nrow(d))
  # censored (the default), they draw no mark and join no bin
  cen <- suppressWarnings(legend_join(
    base |> scale_size(limits = c(100, 250)) |> guides(size = guide_bins())
  ))
  expect_null(key(cen, "Maserati Bora"))
})

test_that("a size legend's empty NA key is not keyed", {
  d <- data.frame(x = 1:4, y = 1:4, g = factor(c("a", "b", NA, "a")), id = 1:4)
  r <- suppressWarnings(legend_join(
    vplot(d) |> mark_point(x = x, y = y, size = g, data_id = id)
  ))
  expect_setequal(r$legend_for, c("size:a", "size:b"))
  sw <- swatches_of(
    suppressWarnings(
      vplot(d) |> mark_point(x = x, y = y, size = g, data_id = id)
    )
  )
  expect_true(all(is.finite(c(sw$x0, sw$y0, sw$x1, sw$y1))))
})

test_that("a pattern legend keys its series", {
  d <- data.frame(g = c("a", "b", "c"), y = 1:3)
  p <- vplot(d) |> mark_bar(x = g, y = y, pattern = g, data_id = g)
  r <- legend_join(p, keyed_marks)
  expect_setequal(r$legend_for, paste0("pattern:", d$g))
  expect_setequal(unlist(r$legend), r$legend_for)
})

test_that("a line width legend under guide_bins() keys its marks", {
  d <- binned_df[!is.na(binned_df$hp), ]
  p <- vplot(d) |>
    mark_segment(
      x = wt,
      y = mpg,
      xend = wt + 0.1,
      yend = mpg,
      linewidth = hp,
      data_id = model
    ) |>
    guides(linewidth = guide_bins())
  r <- legend_join(p, keyed_marks)
  expect_identical(r$legend_for[[1]], "linewidth:[52, 100]")
  expect_identical(
    unlist(r$legend[match("Merc 240D", r$points$key)]), # hp 62
    "linewidth:[52, 100]"
  )
  expect_true(all(unlist(r$legend) %in% r$legend_for))
})

test_that("a continuous size legend's keys at its breaks key no marks", {
  d <- binned_df[!is.na(binned_df$hp), ]
  r <- legend_join(
    vplot(d) |> mark_point(x = wt, y = mpg, size = hp, data_id = model)
  )
  expect_length(r$legend_for, 0)
  expect_true(all(vapply(r$legend, is.null, logical(1))))
})

test_that("a size legend without a guide keys no marks", {
  p <- vplot(legend_df) |>
    mark_point(x = wt, y = mpg, size = cyl, data_id = model) |>
    guides(size = "none")
  r <- suppressWarnings(legend_join(p))
  expect_true(all(vapply(r$legend, is.null, logical(1))))
})

test_that("a merged size and alpha legend keys the size series", {
  p <- vplot(legend_df) |>
    mark_point(x = wt, y = mpg, size = cyl, alpha = cyl, data_id = model)
  r <- suppressWarnings(legend_join(p))
  expect_setequal(r$legend_for, paste0("size:", levels(legend_df$cyl)))
  i <- match("Mazda RX4", r$points$key) # cyl == 6
  expect_setequal(r$legend[[i]], c("size:6", "alpha:6"))
})

# ---- keyed statistical marks (errorbar / linerange / boxplot) ---------------

ebar <- data.frame(
  g = c("a", "b", "c"),
  y = c(2, 3, 4),
  lo = c(1, 2, 3),
  hi = c(3, 4, 5)
)

test_that("mark_errorbar keys each bar's segments to its datum", {
  p <- vplot(ebar) |> mark_errorbar(x = g, ymin = lo, ymax = hi, data_id = g)
  el <- model_of(p)$elements
  seg <- el[el$mark == "segment" & !is.na(el$key), , drop = FALSE]
  # each error bar draws three keyed segments (the bar + two caps), all sharing
  # the datum's key
  expect_setequal(unique(seg$key), c("a", "b", "c"))
  expect_equal(as.integer(table(seg$key)), c(3L, 3L, 3L))
  expect_match(scene_svg_of(p), 'data-key="b"', fixed = TRUE)
})

test_that("mark_linerange keys one segment per datum (no caps)", {
  p <- vplot(ebar) |> mark_linerange(x = g, ymin = lo, ymax = hi, data_id = g)
  el <- model_of(p)$elements
  seg <- el[el$mark == "segment" & !is.na(el$key), , drop = FALSE]
  expect_setequal(seg$key, c("a", "b", "c"))
})

test_that("errorbar tooltip surfaces per bar in vl_scene_model()", {
  p <- vplot(ebar) |>
    mark_errorbar(x = g, ymin = lo, ymax = hi, data_id = g, tooltip = g)
  el <- model_of(p)$elements
  seg <- el[el$mark == "segment" & !is.na(el$key), , drop = FALSE]
  i <- match("b", seg$key)
  expect_equal(seg$meta[[i]]$tooltip, "b")
})

test_that("a non-interactive errorbar is unchanged (no data-key)", {
  p <- vplot(ebar) |> mark_errorbar(x = g, ymin = lo, ymax = hi)
  expect_no_match(scene_svg_of(p), "data-key")
})

test_that("mark_boxplot keys each box by its category", {
  p <- vplot(mtcars) |> mark_boxplot(x = factor(cyl), y = mpg, data_id = cyl)
  el <- model_of(p)$elements
  # the box rects carry their category as key (data_id is constant per category)
  rects <- el[el$mark == "rect" & !is.na(el$key), , drop = FALSE]
  expect_setequal(rects$key, c("4", "6", "8"))
  expect_match(scene_svg_of(p), "data-key=")
})

# ---- keyed line / area / text / label marks (vellum 0.6.x key support) -------
# Until the engine could key lines, polygons and text, none of these could be
# addressed at all. A line/area is one addressable object (its whole series);
# text and boxed labels are addressable per datum. The rule that governs the row
# count: lines/polygons/text/roundrect report a vl_scene_model() row ONLY when keyed
# (so unkeyed gridlines and axis text never become phantom elements).

line_df <- data.frame(
  x = 1:10,
  y = (1:10)^1.2,
  g = rep(c("a", "b"), 5),
  lab = letters[1:10]
)

test_that("mark_line keys a whole series as one hoverable object", {
  p <- vplot(line_df) |> mark_line(x = x, y = y, data_id = "series-1")
  lines <- model_of(p)$elements
  lines <- lines[lines$mark == "line" & !is.na(lines$key), , drop = FALSE]
  # exactly one keyed line element for the series (not one per vertex)
  expect_equal(nrow(lines), 1L)
  expect_equal(lines$key, "series-1")
  expect_match(scene_svg_of(p), 'data-key="series-1"', fixed = TRUE)
})

test_that("mark_line splits a colour mapping into one keyed line per series", {
  p <- vplot(line_df) |> mark_line(x = x, y = y, color = g, data_id = g)
  lines <- model_of(p)$elements
  lines <- lines[lines$mark == "line" & !is.na(lines$key), , drop = FALSE]
  expect_equal(nrow(lines), 2L)
  expect_setequal(lines$key, c("a", "b"))
})

test_that("mark_area keys its filled band as one polygon", {
  p <- vplot(line_df) |> mark_area(x = x, y = y, data_id = "band")
  poly <- model_of(p)$elements
  poly <- poly[poly$mark == "polygon" & !is.na(poly$key), , drop = FALSE]
  expect_equal(nrow(poly), 1L)
  expect_equal(poly$key, "band")
})

test_that("mark_text keys each data label individually", {
  p <- vplot(line_df) |>
    mark_text(x = x, y = y, label = lab, data_id = lab, tooltip = lab)
  txt <- model_of(p)$elements
  txt <- txt[txt$mark == "text" & !is.na(txt$key), , drop = FALSE]
  expect_equal(nrow(txt), nrow(line_df))
  expect_setequal(txt$key, line_df$lab)
  i <- match("c", txt$key)
  expect_equal(txt$meta[[i]]$tooltip, "c")
})

test_that("mark_label keys each label by its rounded background box", {
  p <- vplot(line_df) |>
    mark_label(x = x, y = y, label = lab, data_id = lab, tooltip = lab)
  el <- model_of(p)$elements
  keyed <- el[!is.na(el$key), , drop = FALSE]
  # one keyed element per label, and it is the background box (the hit target),
  # not the text on top -- so a label is exactly one addressable element
  expect_equal(nrow(keyed), nrow(line_df))
  expect_true(all(keyed$mark == "roundrect"))
  expect_setequal(keyed$key, line_df$lab)
  i <- match("c", keyed$key)
  expect_equal(keyed$meta[[i]]$tooltip, "c")
  expect_match(scene_svg_of(p), 'data-key="c"', fixed = TRUE)
})

test_that("keyed line / area / label are inert without interactivity", {
  expect_no_match(
    scene_svg_of(vplot(line_df) |> mark_line(x = x, y = y)),
    "data-key"
  )
  expect_no_match(
    scene_svg_of(vplot(line_df) |> mark_area(x = x, y = y)),
    "data-key"
  )
  expect_no_match(
    scene_svg_of(vplot(line_df) |> mark_label(x = x, y = y, label = lab)),
    "data-key"
  )
  # and no phantom rows: unkeyed lines/polygons/labels contribute no keyed element
  el <- model_of(vplot(line_df) |> mark_line(x = x, y = y))$elements
  expect_equal(sum(el$mark == "line"), 0L)
})

test_that("mark_interval / mark_halfeye key their interval bars to the datum", {
  # The interval bars are keyed like the slab and centre point, so a bar can
  # be hovered.
  pi <- vplot(mtcars) |> mark_interval(x = factor(cyl), y = mpg, data_id = cyl)
  seg <- model_of(pi)$elements
  seg <- seg[seg$mark == "segment" & !is.na(seg$key), , drop = FALSE]
  expect_gt(nrow(seg), 0L)
  expect_setequal(seg$key, c("4", "6", "8"))

  ph <- vplot(mtcars) |> mark_halfeye(x = factor(cyl), y = mpg, data_id = cyl)
  el <- model_of(ph)$elements
  # slab polygon, interval segments and centre point all carry the category key
  keyed <- el[!is.na(el$key), , drop = FALSE]
  expect_setequal(keyed$key, c("4", "6", "8"))
  expect_true(all(c("polygon", "segment", "point") %in% keyed$mark))
})

test_that("a multi-row mark lists the keys of the rows it draws", {
  d <- data.frame(
    id = paste0("r", 1:30),
    t = rep(1:10, 3),
    y = sin(1:30),
    g = rep(c("a", "b", "c"), each = 10)
  )
  els <- function(p) {
    m <- scene_model_of(p, meta = "columns")
    e <- m$elements
    e[!is.na(e$key) & !startsWith(e$key, "legend:"), , drop = FALSE]
  }
  sk <- function(k, layer = 1L) paste0(k, "\u241fs", layer)
  # a line gets a series key of its own and lists all ten rows
  e <- els(vplot(d) |> mark_line(x = t, y = y, color = g, data_id = id))
  expect_identical(e$key, sk(c("r1", "r11", "r21")))
  expect_identical(
    e$meta$row_keys,
    list(paste0("r", 1:10), paste0("r", 11:20), paste0("r", 21:30))
  )
  expect_false("row_joins" %in% names(e$meta)) # a single plot has no joins
  # a line with no other meta still carries them
  e <- els(vplot(d) |> mark_line(x = t, y = y, group = g, data_id = id))
  expect_identical(names(e$meta), "row_keys")
  expect_identical(e$meta$row_keys[[2]], paste0("r", 11:20))
  # an area series too
  e <- els(vplot(d) |> mark_area(x = t, y = y, fill = g, data_id = id))
  expect_true(all(lengths(e$meta$row_keys) == 10L))
  # one-row-per-element marks carry none
  e <- els(vplot(d) |> mark_point(x = t, y = y, data_id = id))
  expect_false("row_keys" %in% names(e$meta))
  # a data_id constant per series (one distinct key) keeps that key
  e <- els(vplot(d) |> mark_line(x = t, y = y, color = g, data_id = g))
  expect_false("row_keys" %in% names(e$meta))
  expect_identical(e$key, c("a", "b", "c"))
  # a static plot is unchanged: no keys, no meta
  m <- scene_model_of(
    vplot(d) |> mark_line(x = t, y = y, color = g),
    meta = "columns"
  )
  expect_false("row_keys" %in% names(m$elements$meta))
  # a static SVG with series keys stays well-formed XML
  skip_if_not_installed("xml2")
  svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(
    vplot(d) |> mark_line(x = t, y = y, color = g, data_id = id)
  ))
  expect_no_error(xml2::read_xml(svg))
})

test_that("a series key never collides with a point layer's row key", {
  d <- data.frame(
    id = paste0("r", 1:12),
    t = rep(1:6, 2),
    y = 1:12,
    g = rep(c("a", "b"), each = 6)
  )
  for (line_first in c(TRUE, FALSE)) {
    p <- vplot(d)
    p <- if (line_first) {
      p |>
        mark_line(x = t, y = y, color = g, data_id = id) |>
        mark_point(x = t, y = y, color = g, data_id = id)
    } else {
      p |>
        mark_point(x = t, y = y, color = g, data_id = id) |>
        mark_line(x = t, y = y, color = g, data_id = id)
    }
    m <- scene_model_of(p, meta = "columns")
    e <- m$elements[!is.na(m$elements$key), , drop = FALSE]
    e <- e[!startsWith(e$key, "legend:"), , drop = FALSE]
    has <- lengths(e$meta$row_keys) > 0L
    expect_identical(sum(has), 2L)
    expect_identical(sort(e$key[!has]), sort(d$id))
    expect_length(intersect(e$key[has], e$key[!has]), 0L)
    layer <- if (line_first) 1L else 2L
    expect_identical(e$key[has], paste0(c("r1", "r7"), "\u241fs", layer))
  }
})

test_that("row keys leave out rows a line does not draw", {
  s <- data.frame(
    id = paste0("r", 1:6),
    t = 1:6,
    y = c(1, 2, NA, 4, 5, 6)
  )
  m <- suppressWarnings(scene_model_of(
    vplot(s) |> mark_line(x = t, y = y, data_id = id),
    meta = "columns"
  ))
  e <- m$elements[!is.na(m$elements$key), , drop = FALSE]
  expect_false("r3" %in% unlist(e$meta$row_keys))
  expect_setequal(unlist(e$meta$row_keys), c("r1", "r2", "r4", "r5", "r6"))
})

test_that("ids with no pattern above the cap keep the first-row key", {
  n <- vellumplot:::.ROW_KEYS_MAX_RUNS + 1L
  set.seed(1)
  ids <- vapply(
    seq_len(n),
    function(i) paste(sample(letters, 10, TRUE), collapse = ""),
    ""
  )
  d <- data.frame(t = seq_len(n), y = seq_len(n), id = ids)
  m <- scene_model_of(
    vplot(d) |> mark_line(x = t, y = y, data_id = id),
    meta = "columns"
  )
  e <- m$elements[!is.na(m$elements$key), , drop = FALSE]
  expect_identical(e$key, ids[[1]])
  expect_false("row_keys" %in% names(e$meta))
  # shuffled integer ids compress to one run whatever their order
  d$id <- paste0("r", sample(n))
  m <- scene_model_of(
    vplot(d) |> mark_line(x = t, y = y, data_id = id),
    meta = "columns"
  )
  e <- m$elements[!is.na(m$elements$key), , drop = FALSE]
  expect_length(e$meta$row_keys[[1]], n)
  expect_identical(vellumplot:::.key_runs(e$meta$row_keys[[1]]), 1L)
  expect_identical(vellumplot:::.key_runs(c("a", "b", "x1", "x2", "y1")), 4L)
})

test_that("row keys follow a composition cell's key prefix, with joins", {
  d <- data.frame(
    id = paste0("r", 1:6),
    t = rep(1:3, 2),
    y = 1:6,
    g = rep(c("a", "b"), each = 3)
  )
  p <- vplot(d) |> mark_line(x = t, y = y, color = g, data_id = id)
  m <- scene_model_of(hconcat(p, p), meta = "columns")
  e <- m$elements
  keep <- !is.na(e$key) & lengths(e$meta$row_keys) > 0L
  expect_identical(sum(keep), 4L)
  for (i in which(keep)) {
    rk <- e$meta$row_keys[[i]]
    pre <- sub(":.*$", ":", e$key[[i]])
    expect_match(pre, "^cell-[12]:$") # one prefix in every layout
    expect_identical(paste0(rk[[1]], "\u241fs1"), e$key[[i]])
    expect_true(all(startsWith(rk, pre)))
    expect_identical(e$meta$row_joins[[i]], sub("^[^:]*:", "", rk))
  }
})

# Mark emitters honour alpha / linewidth / a mapped size instead of silently
# ignoring them. Each is proven behaviourally — setting the aesthetic must
# change the rendered SVG; if it were dropped the two outputs would be
# byte-identical.

changes_output <- function(with, without) {
  expect_false(identical(svg_text(with), svg_text(without)))
}

d <- data.frame(
  g = rep(c("a", "b"), each = 6),
  x = c(1, 2, 3, 4, 5, 6, 1, 2, 3, 4, 5, 6),
  y = c(2, 4, 3, 6, 5, 7, 1, 3, 2, 5, 4, 6)
)

test_that("mark_boxplot honours alpha", {
  changes_output(
    vplot(d) |> mark_boxplot(x = g, y = y, alpha = 0.3),
    vplot(d) |> mark_boxplot(x = g, y = y)
  )
})

test_that("mark_rule honours alpha", {
  base <- vplot(d) |> mark_point(x = x, y = y)
  changes_output(
    base |> mark_rule(yintercept = 3, alpha = 0.4),
    base |> mark_rule(yintercept = 3)
  )
})

test_that("mark_smooth honours alpha (band) and linewidth (line)", {
  base <- vplot(d) |> mark_point(x = x, y = y)
  changes_output(
    base |>
      mark_smooth(x = x, y = y, alpha = 0.5, method = "loess", formula = y ~ x),
    base |> mark_smooth(x = x, y = y, method = "loess", formula = y ~ x)
  )
  changes_output(
    base |>
      mark_smooth(
        x = x,
        y = y,
        linewidth = 3,
        method = "loess",
        formula = y ~ x
      ),
    base |> mark_smooth(x = x, y = y, method = "loess", formula = y ~ x)
  )
})

test_that("mark_errorbar and mark_linerange honour alpha", {
  eb <- data.frame(x = c("a", "b"), y = c(2, 3), ymin = c(1, 2), ymax = c(3, 4))
  changes_output(
    vplot(eb) |>
      mark_errorbar(x = x, y = y, ymin = ymin, ymax = ymax, alpha = 0.6),
    vplot(eb) |> mark_errorbar(x = x, y = y, ymin = ymin, ymax = ymax)
  )
  changes_output(
    vplot(eb) |>
      mark_linerange(x = x, y = y, ymin = ymin, ymax = ymax, alpha = 0.6),
    vplot(eb) |> mark_linerange(x = x, y = y, ymin = ymin, ymax = ymax)
  )
})

test_that("mark_halfeye honours alpha", {
  di <- data.frame(
    g = rep(c("a", "b"), each = 8),
    y = c(1, 2, 3, 4, 5, 6, 7, 8, 3, 4, 5, 6, 7, 8, 9, 10)
  )
  changes_output(
    vplot(di) |> mark_halfeye(x = g, y = y, alpha = 0.7),
    vplot(di) |> mark_halfeye(x = g, y = y)
  )
})

test_that("text marks honour a mapped size", {
  tt <- data.frame(x = 1:3, y = 1:3, s = c(2, 6, 10), lab = c("a", "b", "c"))
  changes_output(
    vplot(tt) |> mark_text(x = x, y = y, label = lab, size = s),
    vplot(tt) |> mark_text(x = x, y = y, label = lab)
  )
  changes_output(
    vplot(tt) |> mark_label(x = x, y = y, label = lab, size = s),
    vplot(tt) |> mark_label(x = x, y = y, label = lab)
  )
})

test_that("a constant text size still renders", {
  tt <- data.frame(x = 1:3, y = 1:3, lab = c("a", "b", "c"))
  expect_no_error(svg_text(
    vplot(tt) |> mark_text(x = x, y = y, label = lab, size = 14)
  ))
})

test_that("a rug draws a mapped linewidth per tick", {
  d <- data.frame(x = 1:3, w = c(1, 2, 3))
  p <- vplot(d) |> mark_rug(x = x, linewidth = w)
  expect_equal(
    mark_widths(p),
    scales::rescale(d$w, to = c(0.5, 4)),
    tolerance = 1e-6
  )
})
