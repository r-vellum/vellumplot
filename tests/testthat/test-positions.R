# Parameterised position adjustments: nudge / dodge(width) / dodge2 /
# jitter(width,height) / jitterdodge.

test_that("position_*() constructors carry their type + params", {
  expect_s3_class(position_nudge(1, 2), "vellumplot_position")
  expect_identical(position_dodge(0.5)$type, "dodge")
  expect_identical(position_dodge2(padding = 0.2)$dodge2_padding, 0.2)
  expect_identical(position_jitter(0.1, seed = 3)$seed, 3)
})

test_that(".normalize_position splits strings and objects", {
  a <- vellumplot:::.normalize_position("dodge")
  expect_identical(a$type, "dodge")
  expect_length(a$args, 0)
  b <- vellumplot:::.normalize_position(position_nudge(x = 1, y = 2))
  expect_identical(b$type, "nudge")
  expect_identical(b$args$nudge_x, 1)
  expect_identical(b$args$nudge_y, 2)
  expect_error(vellumplot:::.normalize_position(42), "string or")
})

test_that("nudge shifts numeric x/y and leaves a discrete axis alone", {
  r <- resolve1(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg, position = position_nudge(x = 0.2, y = -1))
  )
  expect_equal(r$values$x, mtcars$wt + 0.2)
  expect_equal(r$values$y, mtcars$mpg - 1)
  # discrete x keeps its values: the shift is applied once it is mapped
  d <- data.frame(g = c("a", "b", "c"), y = 1:3)
  rd <- resolve1(
    vplot(d) |>
      mark_bar(x = g, y = y, position = position_nudge(y = 5))
  )
  expect_true(is.character(rd$values$x) || is.factor(rd$values$x))
})

test_that("nudge moves points, text and error bars along a discrete axis, as ggplot2", {
  d <- data.frame(
    g = c("a", "b", "c"),
    n = c(3, 5, 2),
    lab = c("P", "Q", "R"),
    lo = c(2, 4, 1),
    hi = c(4, 6, 3)
  )
  nudged <- position_nudge(x = 1)
  dom <- function(p) build_panels(p)$scales$x$domain
  # drawn x positions in data units
  drawn_x <- function(p, mark) {
    s <- vellum::as_vellum_scene(p)
    pn <- scene_panel(s, "panel-1-1")
    fx <- function(v) {
      pn$xscale_lo +
        (v - pn$px0) / (pn$px1 - pn$px0) * (pn$xscale_hi - pn$xscale_lo)
    }
    if (identical(mark, "text")) {
      tx <- drawn_text(s)
      tx <- tx[tx$label %in% d$lab, ]
      return(round(fx((tx$x0 + tx$x1) / 2), 3))
    }
    el <- vellum::vl_scene_model(s)$elements
    el <- el[
      el$mark == mark &
        el$panel %in% "panel-1-1" &
        startsWith(ifelse(is.na(el$id), "", el$id), "layer-1"),
    ]
    at <- if (identical(mark, "point")) el$x else c(el$x0, el$x1)
    sort(unique(round(fx(at), 3)))
  }
  pts <- vplot(d) |> mark_point(x = g, y = n, position = nudged)
  # ggplot2 4.0.3: the points at 2, 3, 4 and the axis 0.4 to 4
  expect_equal(drawn_x(pts, "point"), c(2, 3, 4), tolerance = 0.02)
  expect_equal(dom(pts), c(0.5, 4))
  txt <- vplot(d) |> mark_text(x = g, y = n, label = lab, position = nudged)
  expect_equal(drawn_x(txt, "text"), c(2, 3, 4), tolerance = 1e-3)
  expect_equal(dom(txt), c(0.5, 4))
  # error bar caps at 1.55 to 2.45 and so on; the axis reaches 4.45
  eb <- vplot(d) |>
    mark_errorbar(x = g, ymin = lo, ymax = hi, position = nudged)
  expect_equal(
    drawn_x(eb, "segment"),
    sort(c(2:4, 2:4 - 0.45, 2:4 + 0.45))
  )
  expect_equal(dom(eb), c(0.5, 4.45))
})

test_that("marks that lay out their own positions move when nudged along a discrete axis, as ggplot2", {
  d <- data.frame(g = factor(rep(c("a", "b", "c"), each = 5)), n = 1:15)
  build <- function(nm, by) {
    f <- get(paste0("mark_", nm))
    if (identical(nm, "ridgeline")) {
      return(f(vplot(d), y = g, x = n, position = position_nudge(y = by)))
    }
    f(vplot(d), x = g, y = n, position = position_nudge(x = by))
  }
  # the middle of the layer's drawn shapes along the category axis, in
  # data units
  drawn_mid <- function(p, aes) {
    s <- suppressWarnings(vellum::as_vellum_scene(p))
    pn <- scene_panel(s, "panel-1-1")
    nd <- utils::getFromNamespace(".resolved_nodes", "vellum")(s)
    nd <- nd[startsWith(ifelse(is.na(nd$id), "", nd$id), "layer-1"), ]
    if (identical(aes, "x")) {
      v <- (nd$x0 + nd$x1) / 2
      lo <- pn$xscale_lo
      hi <- pn$xscale_hi
      mean(lo + (v - pn$px0) / (pn$px1 - pn$px0) * (hi - lo))
    } else {
      v <- (nd$y0 + nd$y1) / 2
      lo <- pn$yscale_lo
      hi <- pn$yscale_hi
      mean(lo + (pn$py1 - v) / (pn$py1 - pn$py0) * (hi - lo))
    }
  }
  dom <- function(p, aes) suppressWarnings(build_panels(p))$scales[[aes]]$domain
  for (nm in c(
    "boxplot",
    "violin",
    "halfeye",
    "interval",
    "raincloud",
    "ridgeline",
    "signif"
  )) {
    aes <- if (identical(nm, "ridgeline")) "y" else "x"
    expect_equal(
      drawn_mid(build(nm, 0.3), aes) - drawn_mid(build(nm, 0), aes),
      0.3,
      tolerance = 1e-3,
      info = nm
    )
  }
  # the axis widens to the shifted marks: a box plot's to its boxes' edges,
  # as ggplot2 4.0.3's (3 + 0.3 + 0.375)
  expect_equal(dom(build("boxplot", 0.3), "x")[2], 3.675)
  # and a violin's to its shapes' edges (0.4 of a band each side)
  expect_equal(dom(build("violin", 0.3), "x")[2], 3.7)
  for (nm in c("halfeye", "ridgeline")) {
    aes <- if (identical(nm, "ridgeline")) "y" else "x"
    expect_equal(
      dom(build(nm, 0.3), aes)[2] - dom(build(nm, 0), aes)[2],
      0.3,
      info = nm
    )
  }
})

test_that("nudge shifts bars along a discrete axis and widens it, as ggplot2", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(g = c("a", "b", "c"), n = 1:3)
  dom <- function(p, aes) build_panels(p)$scales[[aes]]$domain
  p <- vplot(d) |>
    mark_bar(x = g, y = n, position = position_nudge(x = 0.4))
  g <- ggplot2::ggplot(d, ggplot2::aes(g, n)) +
    ggplot2::geom_col(position = ggplot2::position_nudge(x = 0.4))
  expect_equal(d2_x(d2_rects(p)), d2_x(d2_gg_rects(g)))
  # ggplot2 4.0.3 widens the axis to the last bar's edge, 3.85
  expect_equal(dom(p, "x")[2], 3.85)
  # a horizontal bar takes `y = ` along its discrete y axis
  ph <- vplot(d) |>
    mark_bar(y = g, x = n, position = position_nudge(y = 0.4))
  gh <- ggplot2::ggplot(d, ggplot2::aes(n, g)) +
    ggplot2::geom_col(position = ggplot2::position_nudge(y = 0.4))
  expect_equal(d2_y(d2_rects(ph)), d2_y(d2_gg_rects(gh)))
  expect_equal(dom(ph, "y")[2], 3.85)
  # and `x = ` along its lengths, not its category axis
  rh <- resolve1(
    vplot(d) |> mark_bar(y = g, x = n, position = position_nudge(x = 0.4))
  )
  expect_equal(rh$values$x, d$n + 0.4)
  expect_identical(rh$values$y, d$g)
})

test_that("nudge takes one shift per row, as ggplot2", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(g = c("a", "b"), n = c(1, 2), f = c("u", "v"))
  # on a continuous axis
  r <- resolve1(
    vplot(d) |> mark_point(x = n, y = n, position = position_nudge(x = c(1, 2)))
  )
  gd <- ggplot2::layer_data(
    ggplot2::ggplot(d, ggplot2::aes(n, n)) +
      ggplot2::geom_point(position = ggplot2::position_nudge(x = c(1, 2)))
  )
  expect_equal(r$values$x, gd$x)
  # bars along their discrete axis and their length, and the axis they reach
  p <- vplot(d) |>
    mark_bar(
      x = g,
      y = n,
      position = position_nudge(x = c(0.1, 0.3), y = c(1, 2))
    )
  g <- ggplot2::ggplot(d, ggplot2::aes(g, n)) +
    ggplot2::geom_col(
      position = ggplot2::position_nudge(x = c(0.1, 0.3), y = c(1, 2))
    )
  expect_equal(d2_rects(p), d2_gg_rects(g))
  expect_equal(build_panels(p)$scales$x$domain[2], 2.75)
  # each shift stays with its row in a facet panel
  pf <- vplot(d) |>
    mark_point(x = n, y = n, position = position_nudge(y = c(10, 20))) |>
    facet_wrap(~f)
  ys <- vapply(
    build_panels(pf)$panels,
    function(pn) pn$resolved[[1]]$values$y,
    numeric(1)
  )
  expect_equal(ys, c(11, 22))
  # and through a spec round trip
  q <- from_spec(as_spec(
    vplot(d) |> mark_point(x = n, y = n, position = position_nudge(x = c(1, 2)))
  ))
  expect_equal(resolve1(q)$values$x, gd$x)
})

test_that("bars nudged per row along their length leave zero off the axis, as ggplot2", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(g = c("a", "b"), n = c(1, 2))
  dom <- function(p) build_panels(p)$scales$y$domain
  per_row <- vplot(d) |>
    mark_bar(x = g, y = n, position = position_nudge(y = c(5, 5)))
  one <- vplot(d) |> mark_bar(x = g, y = n, position = position_nudge(y = 5))
  gg <- ggplot2::ggplot_build(
    ggplot2::ggplot(d, ggplot2::aes(g, n)) +
      ggplot2::geom_col(position = ggplot2::position_nudge(y = c(5, 5)))
  )
  expect_equal(dom(per_row), gg$layout$panel_params[[1]]$y.range)
  expect_equal(dom(per_row), dom(one))
})

test_that("a spec naming a missing per-row nudge column draws unshifted", {
  d <- data.frame(n = c(1, 2))
  s <- as_spec(
    vplot(d) |> mark_point(x = n, y = n, position = position_nudge(x = c(1, 2)))
  )
  s$layers[[1]]$stat_params$nudge_x_col <- ".vellumplot_position_nudge_x_9"
  expect_warning(p <- from_spec(s), "loses its per-row nudge")
  expect_equal(resolve1(p)$values$x, d$n)
})

test_that("nudge refuses one shift per row where rows are not drawn one each", {
  d <- data.frame(g = c("a", "b"), n = c(1, 2))
  expect_error(
    mark_point(
      vplot(d),
      x = n,
      y = n,
      position = position_nudge(y = c(1, 2, 3))
    ),
    "one per row of the data \\(2\\)"
  )
  expect_error(
    mark_boxplot(
      vplot(d),
      x = g,
      y = n,
      position = position_nudge(x = c(1, 2))
    ),
    "must be one number"
  )
  # a stat that makes new rows has no row to give each shift to
  expect_error(
    build_panels(
      vplot(d) |>
        mark_text(
          x = g,
          label = "n",
          stat = "count",
          position = position_nudge(y = c(1, 2))
        )
    ),
    "needs `stat = \"identity\"`"
  )
})

test_that("nudge moves both ends of a bar along its length, as ggplot2", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(g = c("a", "b", "c"), n = c(3, 5, 2))
  dom <- function(p, aes) build_panels(p)$scales[[aes]]$domain
  p <- vplot(d) |> mark_bar(x = g, y = n, position = position_nudge(y = 1))
  g <- ggplot2::ggplot(d, ggplot2::aes(g, n)) +
    ggplot2::geom_col(position = ggplot2::position_nudge(y = 1))
  expect_equal(d2_y(d2_rects(p)), d2_y(d2_gg_rects(g)))
  # ggplot2 4.0.3 trains the axis on 1 to 6, without zero
  expect_equal(dom(p, "y"), c(0.75, 6.25))
  ph <- vplot(d) |> mark_bar(y = g, x = n, position = position_nudge(x = 1))
  gh <- ggplot2::ggplot(d, ggplot2::aes(n, g)) +
    ggplot2::geom_col(position = ggplot2::position_nudge(x = 1))
  expect_equal(d2_x(d2_rects(ph)), d2_x(d2_gg_rects(gh)))
  expect_equal(dom(ph, "x"), c(0.75, 6.25))
  # a bar beside it that is not nudged still reaches zero
  both <- p |> mark_bar(x = g, y = n)
  expect_equal(dom(both, "y"), c(-0.3, 6.3))
})

test_that("nudge shifts in the axis's transformed units, as ggplot2", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(x = c(1, 2, 3), y = c(10, 100, 1000), g = c("a", "b", "c"))
  gg <- function(g) suppressWarnings(ggplot2::layer_data(g))
  # ggplot2 4.0.3: y at 2, 3, 4 in log10 units
  pts <- resolve1(
    vplot(d) |>
      mark_point(x = x, y = y, position = position_nudge(y = 1)) |>
      scale_y_log10()
  )
  gp <- gg(
    ggplot2::ggplot(d, ggplot2::aes(x, y)) +
      ggplot2::geom_point(position = ggplot2::position_nudge(y = 1)) +
      ggplot2::scale_y_log10()
  )
  expect_equal(log10(pts$values$y), gp$y)
  txt <- resolve1(
    vplot(d) |>
      mark_text(x = x, y = y, label = g, position = position_nudge(y = 0.5)) |>
      scale_y_log10()
  )
  expect_equal(log10(txt$values$y), c(1.5, 2.5, 3.5))
  # a segment's both ends, in square-root units
  s <- data.frame(x = c(4, 9), y = 1:2, xend = c(16, 25), yend = 3:4)
  seg <- resolve1(
    vplot(s) |>
      mark_segment(
        x = x,
        y = y,
        xend = xend,
        yend = yend,
        position = position_nudge(x = 1)
      ) |>
      scale_x_sqrt()
  )
  gs <- gg(
    ggplot2::ggplot(s, ggplot2::aes(x, y, xend = xend, yend = yend)) +
      ggplot2::geom_segment(position = ggplot2::position_nudge(x = 1)) +
      ggplot2::scale_x_sqrt()
  )
  expect_equal(sqrt(seg$values$x), gs$x)
  expect_equal(sqrt(seg$values$xend), gs$xend)
  # on a reversed axis a positive nudge still moves up
  rev <- resolve1(
    vplot(d) |>
      mark_point(x = x, y = y, position = position_nudge(y = 1)) |>
      scale_y_reverse()
  )
  expect_equal(rev$values$y, d$y - 1)
})

test_that("a bar nudged along a log axis moves its base from 1, as ggplot2", {
  skip_if_not_installed("ggplot2")
  d <- data.frame(g = c("a", "b", "c"), n = c(10, 100, 1000))
  for (by in c(1, -1)) {
    p <- vplot(d) |>
      mark_bar(x = g, y = n, position = position_nudge(y = by)) |>
      scale_y_log10()
    g <- ggplot2::ggplot(d, ggplot2::aes(g, n)) +
      ggplot2::geom_col(position = ggplot2::position_nudge(y = by)) +
      ggplot2::scale_y_log10()
    expect_equal(resolve1(p)$values$ymin, rep(10^by, 3))
    expect_equal(d2_y(d2_rects(p)), d2_y(d2_gg_rects(g)))
  }
})

test_that("a nudge past a square-root axis's origin stops at zero", {
  d <- data.frame(x = 1:2, y = c(0.25, 4))
  r <- resolve1(
    vplot(d) |>
      mark_point(x = x, y = y, position = position_nudge(y = -1)) |>
      scale_y_sqrt()
  )
  expect_equal(r$values$y, c(0, 1))
  # a value the axis cannot show stays as it is and is not drawn
  z <- data.frame(x = 1:2, y = c(0, 10))
  pz <- vplot(z) |>
    mark_point(x = x, y = y, position = position_nudge(y = 1)) |>
    scale_y_log10()
  expect_equal(resolve1(pz)$values$y, c(0, 100))
  expect_warning(vellum::as_vellum_scene(pz), "Removed 1 row")
})

test_that("dodge2 fills the band by the groups present at each x", {
  # x = 1 has one group; x = 2 has two — so x=1's bar is wider and centred.
  d2 <- vellumplot:::.dodge_offsets(
    x = c(1, 2, 2),
    grp = c("x", "x", "y"),
    span = rep(0.9, 3)
  )
  expect_equal(d2$offset[1], 0) # lone group stays centred on the tick
  expect_equal(d2$share[1], 1) # and fills the whole band
  # the paired group splits the band in two, symmetric about the tick
  expect_equal(d2$share[2:3], c(0.5, 0.5))
  expect_equal(d2$offset[2] + d2$offset[3], 0)
  # preserve = "single" keeps every slot one group wide, packed from the left,
  # so x = 1's lone group is off-centre (ggplot2's pos_dodge(n = 2))
  d1 <- vellumplot:::.dodge_offsets(
    c(1, 2, 2),
    c("x", "x", "y"),
    0.9,
    preserve = "single"
  )
  expect_equal(d1$offset, c(-0.225, -0.225, 0.225))
  expect_equal(d1$share, rep(0.5, 3))
})

test_that("dodge width widens the group span", {
  bars <- data.frame(
    cat = rep(c("a", "b"), each = 2),
    g = rep(c("x", "y"), 2),
    n = c(2, 3, 4, 1)
  )
  narrow <- vellum::as_vellum_scene(
    vplot(bars) |>
      mark_bar(x = cat, y = n, fill = g, position = position_dodge(width = 0.3))
  )
  wide <- vellum::as_vellum_scene(
    vplot(bars) |>
      mark_bar(x = cat, y = n, fill = g, position = position_dodge(width = 0.9))
  )
  expect_s3_class(narrow, "vellum::vellum_scene")
  expect_s3_class(wide, "vellum::vellum_scene")
})

test_that("jitterdodge offsets by group and is reproducible", {
  d <- data.frame(
    cat = rep(c("a", "b"), each = 10),
    g = rep(c("x", "y"), 10),
    v = seq_len(20)
  )
  p <- vplot(d) |>
    mark_point(
      x = cat,
      y = v,
      color = g,
      position = position_jitterdodge(seed = 1)
    )
  s1 <- vellum::vl_scene_model(vellum::as_vellum_scene(p))$elements
  s2 <- vellum::vl_scene_model(vellum::as_vellum_scene(p))$elements
  # same seed -> identical element geometry
  expect_equal(s1$x, s2$x)
})

test_that("plain string positions still resolve", {
  d <- data.frame(g = rep(c("a", "b"), each = 5), v = 1:10)
  expect_no_error(vellum::as_vellum_scene(
    vplot(d) |> mark_point(x = factor(g), y = v, position = "jitter")
  ))
  bars <- data.frame(cat = c("a", "a"), g = c("x", "y"), n = c(1, 2))
  expect_no_error(vellum::as_vellum_scene(
    vplot(bars) |> mark_bar(x = cat, y = n, fill = g, position = "dodge")
  ))
})

test_that("the parameterised positions render", {
  set.seed(1)
  d <- data.frame(
    cat = rep(c("a", "b", "c"), each = 8),
    g = rep(c("x", "y"), 12),
    v = rnorm(24)
  )
  expect_renders(
    vplot(d) |>
      mark_point(
        x = cat,
        y = v,
        color = g,
        position = position_jitterdodge(seed = 1)
      )
  )
})

test_that("position_dodge2() takes ggplot2's arguments in ggplot2's order", {
  expect_named(
    formals(position_dodge2),
    c("width", "preserve", "padding", "reverse")
  )
  # the first positional argument is the width, as in ggplot2
  p <- position_dodge2(0.2)
  expect_identical(p$dodge_width, 0.2)
  expect_identical(p$dodge2_padding, 0.1)
  expect_identical(
    position_dodge2(preserve = "single")$dodge_preserve,
    "single"
  )
  expect_true(position_dodge2(reverse = TRUE)$position_reverse)
  expect_error(position_dodge2(preserve = "one"), "preserve")
  expect_error(position_dodge2(reverse = NA), "reverse")
})

test_that("position_stack() and position_fill() take reverse", {
  expect_named(formals(position_stack), c("vjust", "reverse"))
  expect_named(formals(position_fill), c("vjust", "reverse"))
  expect_true(position_stack(reverse = TRUE)$position_reverse)
  expect_true(position_fill(reverse = TRUE)$position_reverse)
  expect_null(position_stack()$position_reverse)
  expect_error(position_stack(reverse = "yes"), "reverse")
})
