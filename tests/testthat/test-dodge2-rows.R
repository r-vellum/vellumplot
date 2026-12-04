# position_dodge2() slots every row, not every group (VP-325), and a dodge of
# a mark with no width of its own needs one (VP-327), as in ggplot2 4.0.3.

# The data-unit edges of layer 1's rects in the first panel, sorted.
d2_rects <- function(p) {
  m <- vellum::scene_model(vellum::as_vellum_scene(p))
  pn <- m$panels[m$panels$name == "panel-1-1", ]
  el <- m$elements
  r <- el[
    el$mark == "rect" &
      el$panel == "panel-1-1" &
      !is.na(el$id) &
      startsWith(el$id, "layer-1"),
  ]
  fx <- function(v) {
    pn$xscale_lo +
      (v - pn$px0) / (pn$px1 - pn$px0) * (pn$xscale_hi - pn$xscale_lo)
  }
  fy <- function(v) {
    pn$yscale_lo +
      (pn$py1 - v) / (pn$py1 - pn$py0) * (pn$yscale_hi - pn$yscale_lo)
  }
  out <- round(
    data.frame(
      xmin = fx(r$x0),
      xmax = fx(r$x1),
      ymin = fy(r$y1),
      ymax = fy(r$y0)
    ),
    4
  )
  out <- out[do.call(order, out), ]
  rownames(out) <- NULL
  out
}

d2_gg_rects <- function(g) {
  d <- ggplot2::layer_data(g)
  out <- round(
    data.frame(xmin = d$xmin, xmax = d$xmax, ymin = d$ymin, ymax = d$ymax),
    4
  )
  out <- out[do.call(order, out), ]
  rownames(out) <- NULL
  out
}

# just the edges along x (box plots: the box, not ggplot2's whiskers, on y)
d2_x <- function(r) {
  r <- unique(r[c("xmin", "xmax")])
  r <- r[do.call(order, r), ]
  rownames(r) <- NULL
  r
}

d2_y <- function(r) {
  r <- unique(r[c("ymin", "ymax")])
  r <- r[do.call(order, r), ]
  rownames(r) <- NULL
  r
}

# the draw-time positions (native) and widths of a mark that dodges in the
# generic step (error bars, text)
d2_native <- function(p) {
  ns <- asNamespace("vellumplot")
  b <- suppressWarnings(ns$.build_panels(p))
  pp <- b$panels[[1]]
  L <- pp$resolved[[1]]
  sc <- b$scales
  sc$x <- pp$x_sc
  sc$y <- pp$y_sc
  pn <- ns$.position_native(L, sc)
  out <- data.frame(
    x = round(rep_len(pn$scales$x$map(pn$L$values$x), L$n), 4),
    w = round(rep_len(pn$L$values$width %||% NA_real_, L$n), 4)
  )
  out[do.call(order, out), ]
}

d2_gg_native <- function(g) {
  d <- suppressWarnings(ggplot2::layer_data(g))
  w <- if (is.null(d$xmax)) NA_real_ else d$xmax - d$xmin
  out <- data.frame(x = round(as.numeric(d$x), 4), w = round(w, 4))
  out[do.call(order, out), ]
}

d2_data <- function() {
  data.frame(
    x = factor(rep(c("a", "b"), each = 4)),
    g = factor(rep(c("p", "p", "q", "q"), 2)),
    y = c(1, 2, 3, 4, 2, 3, 1, 5),
    w = c(0.4, 0.8, 0.4, 0.8, 0.9, 0.9, 0.3, 0.3)
  )
}

test_that("dodge2 gives every row its own slot (VP-325)", {
  d <- d2_data()
  r <- d2_rects(
    vplot(d) |> mark_bar(x = x, y = y, fill = g, position = "dodge2")
  )
  # two rows per group at each x: four slots of 0.225, padded to 0.2025
  expect_equal(r$xmax - r$xmin, rep(0.2025, 8), tolerance = 1e-3)
  expect_equal(
    sort((r$xmin + r$xmax) / 2),
    c(0.6625, 0.8875, 1.1125, 1.3375, 1.6625, 1.8875, 2.1125, 2.3375),
    tolerance = 1e-3
  )
  skip_if_not_installed("ggplot2")
  aes <- ggplot2::aes
  cases <- list(
    vertical = list(
      vplot(d) |> mark_bar(x = x, y = y, fill = g, position = "dodge2"),
      ggplot2::ggplot(d, aes(x, y, fill = g)) +
        ggplot2::geom_col(position = "dodge2")
    ),
    horizontal = list(
      vplot(d) |> mark_bar(y = x, x = y, fill = g, position = "dodge2"),
      ggplot2::ggplot(d, aes(y, x, fill = g)) +
        ggplot2::geom_col(position = "dodge2")
    ),
    padding = list(
      vplot(d) |>
        mark_bar(
          x = x,
          y = y,
          fill = g,
          position = position_dodge2(padding = 0.3)
        ),
      ggplot2::ggplot(d, aes(x, y, fill = g)) +
        ggplot2::geom_col(position = ggplot2::position_dodge2(padding = 0.3))
    ),
    # a mapped width: each row's slot is its own width over the rows there
    varwidth = list(
      vplot(d) |>
        mark_bar(x = x, y = y, fill = g, width = w, position = "dodge2"),
      ggplot2::ggplot(d, aes(x, y, fill = g, width = w)) +
        ggplot2::geom_col(position = "dodge2")
    ),
    # nothing to dodge: no padding, the bars keep their full width
    lone = list(
      vplot(d[c(1, 5), ]) |> mark_bar(x = x, y = y, position = "dodge2"),
      ggplot2::ggplot(d[c(1, 5), ], aes(x, y)) +
        ggplot2::geom_col(position = "dodge2")
    )
  )
  for (nm in names(cases)) {
    expect_equal(
      d2_rects(cases[[nm]][[1]]),
      d2_gg_rects(cases[[nm]][[2]]),
      tolerance = 1e-3,
      info = nm
    )
  }
})

test_that("dodge2 boxes pad only when a category holds several (VP-325)", {
  skip_if_not_installed("ggplot2")
  m <- mtcars
  m$cyl <- factor(m$cyl)
  m$gear <- factor(m$gear)
  aes <- ggplot2::aes
  gb <- ggplot2::geom_boxplot
  cases <- list(
    by_gear = list(
      vplot(m) |> mark_boxplot(x = cyl, y = mpg, fill = gear),
      ggplot2::ggplot(m, aes(cyl, mpg, fill = gear)) + gb()
    ),
    # one box per category: full width, as ggplot2
    fill_is_x = list(
      vplot(m) |> mark_boxplot(x = cyl, y = mpg, fill = cyl),
      ggplot2::ggplot(m, aes(cyl, mpg, fill = cyl)) + gb()
    ),
    padding = list(
      vplot(m) |>
        mark_boxplot(
          x = cyl,
          y = mpg,
          fill = gear,
          position = position_dodge2(padding = 0.4)
        ),
      ggplot2::ggplot(m, aes(cyl, mpg, fill = gear)) +
        gb(position = ggplot2::position_dodge2(padding = 0.4))
    )
  )
  for (nm in names(cases)) {
    expect_equal(
      d2_x(d2_rects(cases[[nm]][[1]])),
      d2_x(d2_gg_rects(cases[[nm]][[2]])),
      tolerance = 1e-3,
      info = nm
    )
  }
  expect_equal(
    d2_y(d2_rects(vplot(m) |> mark_boxplot(y = cyl, x = mpg, fill = cyl))),
    d2_y(d2_gg_rects(ggplot2::ggplot(m, aes(mpg, cyl, fill = cyl)) + gb())),
    tolerance = 1e-3
  )
  # a count bar whose fill is its own category has nothing to dodge
  expect_equal(
    d2_rects(vplot(m) |> mark_bar(x = cyl, fill = cyl, position = "dodge2")),
    d2_gg_rects(
      ggplot2::ggplot(m, aes(cyl, fill = cyl)) +
        ggplot2::geom_bar(position = "dodge2")
    ),
    tolerance = 1e-3
  )
})

test_that("dodged error bars split their own width, per row under dodge2", {
  skip_if_not_installed("ggplot2")
  d <- d2_data()
  aes <- ggplot2::aes
  ge <- ggplot2::geom_errorbar
  # dodge2: one slot per row (VP-325)
  expect_equal(
    d2_native(
      vplot(d) |>
        mark_errorbar(
          x = x,
          ymin = y - 1,
          ymax = y + 1,
          color = g,
          position = "dodge2"
        )
    ),
    d2_gg_native(
      ggplot2::ggplot(d, aes(x, ymin = y - 1, ymax = y + 1, colour = g)) +
        ge(position = "dodge2")
    ),
    ignore_attr = TRUE
  )
  # dodge with no width: the groups share the bars' own width (VP-327)
  expect_equal(
    d2_native(
      vplot(d) |>
        mark_errorbar(
          x = x,
          ymin = y - 1,
          ymax = y + 1,
          color = g,
          width = 0.2,
          position = "dodge"
        )
    ),
    d2_gg_native(
      ggplot2::ggplot(d, aes(x, ymin = y - 1, ymax = y + 1, colour = g)) +
        ge(width = 0.2, position = "dodge")
    ),
    ignore_attr = TRUE
  )
})

test_that("a dodge without a width leaves width-less marks put (VP-327)", {
  m <- mtcars
  m$cyl <- factor(m$cyl)
  m$gear <- factor(m$gear)
  for (pos in c("dodge", "dodge2")) {
    expect_warning(
      p <- vplot(m) |>
        mark_point(x = cyl, y = mpg, color = gear, position = pos),
      class = "vellumplot_dodge_width"
    )
    expect_warning(
      vplot(m) |> mark_point(x = cyl, y = mpg, color = gear, position = pos),
      paste0("position_", pos, "(width = ...)"),
      fixed = TRUE
    )
    el <- vellum::scene_model(as_vellum_scene(p))$elements
    el <- el[!is.na(el$id) & startsWith(el$id, "layer-1"), ]
    # every point of a category on one x
    expect_length(unique(round(el$x, 6)), 3L)
  }
  d <- d2_data()
  for (mk in c("text", "label", "linerange", "pointrange")) {
    lay <- switch(
      mk,
      text = function(p, pos) {
        mark_text(p, x = x, y = y, label = g, color = g, position = pos)
      },
      label = function(p, pos) {
        mark_label(p, x = x, y = y, label = g, color = g, position = pos)
      },
      linerange = function(p, pos) {
        mark_linerange(
          p,
          x = x,
          ymin = y - 1,
          ymax = y + 1,
          color = g,
          position = pos
        )
      },
      pointrange = function(p, pos) {
        mark_pointrange(
          p,
          x = x,
          y = y,
          ymin = y - 1,
          ymax = y + 1,
          color = g,
          position = pos
        )
      }
    )
    expect_warning(
      p <- lay(vplot(d), "dodge"),
      class = "vellumplot_dodge_width",
      info = mk
    )
    expect_equal(sort(unique(d2_native(p)$x)), c(1, 2), info = mk)
    # with a width it dodges, without a warning
    expect_no_warning(
      p <- lay(vplot(d), position_dodge(width = 0.8))
    )
    expect_length(unique(d2_native(p)$x), 4L)
  }
  # error bars and bars have a width of their own: no warning
  expect_no_warning(
    vplot(d) |>
      mark_errorbar(
        x = x,
        ymin = y - 1,
        ymax = y + 1,
        color = g,
        position = "dodge"
      )
  )
})

test_that("dodged points and text match ggplot2's layer_data()", {
  skip_if_not_installed("ggplot2")
  m <- mtcars
  m$cyl <- factor(m$cyl)
  m$gear <- factor(m$gear)
  aes <- ggplot2::aes
  pts <- function(p, axis = "x") {
    mm <- vellum::scene_model(as_vellum_scene(p))
    pn <- mm$panels[mm$panels$name == "panel-1-1", ]
    el <- mm$elements
    el <- el[!is.na(el$id) & startsWith(el$id, "layer-1-"), ]
    v <- if (axis == "x") {
      pn$xscale_lo +
        (el$x - pn$px0) / (pn$px1 - pn$px0) * (pn$xscale_hi - pn$xscale_lo)
    } else {
      pn$yscale_lo +
        (pn$py1 - el$y) / (pn$py1 - pn$py0) * (pn$yscale_hi - pn$yscale_lo)
    }
    sort(round(v, 3))
  }
  gpts <- function(g, axis = "x") {
    sort(round(as.numeric(suppressWarnings(ggplot2::layer_data(g))[[axis]]), 3))
  }
  gp <- ggplot2::geom_point
  # dodge2 with a width: one slot per point, as ggplot2 (VP-325)
  expect_equal(
    pts(
      vplot(m) |>
        mark_point(
          x = cyl,
          y = mpg,
          color = gear,
          position = position_dodge2(width = 0.6)
        )
    ),
    gpts(
      ggplot2::ggplot(m, aes(cyl, mpg, colour = gear)) +
        gp(position = ggplot2::position_dodge2(width = 0.6))
    )
  )
  expect_equal(
    pts(
      vplot(m) |>
        mark_point(
          y = cyl,
          x = mpg,
          color = gear,
          position = position_dodge2(width = 0.6)
        ),
      "y"
    ),
    gpts(
      ggplot2::ggplot(m, aes(mpg, cyl, colour = gear)) +
        gp(position = ggplot2::position_dodge2(width = 0.6)),
      "y"
    )
  )
  # no width: they stay on their category (VP-327)
  expect_equal(
    suppressWarnings(pts(
      vplot(m) |> mark_point(x = cyl, y = mpg, color = gear, position = "dodge")
    )),
    gpts(
      ggplot2::ggplot(m, aes(cyl, mpg, colour = gear)) + gp(position = "dodge")
    )
  )
  d <- d2_data()
  expect_equal(
    d2_native(
      vplot(d) |>
        mark_text(
          x = x,
          y = y,
          label = y,
          color = g,
          position = position_dodge2(width = 0.8)
        )
    )$x,
    d2_gg_native(
      ggplot2::ggplot(d, aes(x, y, label = y, colour = g)) +
        ggplot2::geom_text(position = ggplot2::position_dodge2(width = 0.8))
    )$x,
    ignore_attr = TRUE
  )
})

test_that("position_dodge2() takes a width", {
  expect_null(position_dodge2()$dodge_width)
  expect_identical(position_dodge2(width = 0.5)$dodge_width, 0.5)
  expect_identical(position_dodge2(0.2)$dodge2_padding, 0.2)
})

test_that("a bar with a missing length keeps its dodge slot, as ggplot2", {
  skip_if_not_installed("ggplot2")
  d <- d2_data()
  d$y[2] <- NA
  aes <- ggplot2::aes
  for (pos in c("dodge2", "dodge")) {
    v <- suppressWarnings(d2_rects(
      vplot(d) |> mark_bar(x = x, y = y, fill = g, position = pos)
    ))
    g <- suppressWarnings(d2_gg_rects(
      ggplot2::ggplot(d, aes(x, y, fill = g)) +
        ggplot2::geom_col(position = pos)
    ))
    v <- v[stats::complete.cases(v), ]
    g <- g[stats::complete.cases(g), ]
    rownames(v) <- rownames(g) <- NULL
    expect_equal(v, g, tolerance = 1e-3, info = pos)
  }
  # horizontal too
  v <- suppressWarnings(d2_rects(
    vplot(d) |> mark_bar(y = x, x = y, fill = g, position = "dodge2")
  ))
  g <- suppressWarnings(d2_gg_rects(
    ggplot2::ggplot(d, aes(y, x, fill = g)) +
      ggplot2::geom_col(position = "dodge2")
  ))
  v <- v[stats::complete.cases(v), ]
  g <- g[stats::complete.cases(g), ]
  rownames(v) <- rownames(g) <- NULL
  expect_equal(v, g, tolerance = 1e-3)
})

test_that("grouped violins dodge without a gap by default, as ggplot2", {
  skip_if_not_installed("ggplot2")
  m <- mtcars
  m$cyl <- factor(m$cyl)
  m$am <- factor(m$am)
  p <- vplot(m) |> mark_violin(x = cyl, y = mpg, fill = am)
  expect_identical(p@layers[[1]]@position, "dodge")
  b <- .build_panels(p)
  L <- b$panels[[1]]$resolved[[1]]
  cells <- .by_category(L, b$scales, "x", span = 0.9)
  v <- data.frame(
    x = vapply(cells, function(cl) cl$centre, 1),
    w = vapply(cells, function(cl) 0.9 * cl$share, 1)
  )
  g <- ggplot2::layer_data(
    ggplot2::ggplot(m, ggplot2::aes(cyl, mpg, fill = am)) +
      ggplot2::geom_violin()
  )
  g <- unique(data.frame(x = as.numeric(g$x), w = g$xmax - g$xmin))
  expect_equal(v[order(v$x), ], g[order(g$x), ], ignore_attr = TRUE)
})
