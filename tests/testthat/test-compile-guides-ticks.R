# Axis ticks: the length and element of each side's major and minor ticks.

test_that("each axis side draws its ticks at its own length, as ggplot2's theme elements", {
  p <- vplot(mtcars, width = 4, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(
      sec.axis = dup_axis(),
      guide = guide_axis(minor.ticks = TRUE)
    ) |>
    scale_y_continuous(
      sec.axis = dup_axis(),
      guide = guide_axis(minor.ticks = TRUE)
    ) |>
    theme(
      axis.ticks.length = 2,
      axis.ticks.length.x.bottom = 4,
      axis.ticks.length.y.right = 3,
      axis.minor.ticks.length.x.top = rel(0.5),
      axis.minor.ticks.length.y = 1,
      axis.minor.ticks.x.bottom = element_line(colour = "red")
    )
  tk <- panel_ticks(p)$ticks
  lens <- function(side) sort(unique(tk$mm[tk$side == side]))
  # major, then minor: three quarters of the side's major length by default
  expect_equal(lens("bottom"), c(3, 4), tolerance = 0.01)
  # rel(0.5) scales the inherited rel(0.75) of the top's 2 mm: 0.5 x 0.75 x 2
  expect_equal(lens("top"), c(0.75, 2), tolerance = 0.01)
  # an absolute minor length holds whatever the major length
  expect_equal(lens("left"), c(1, 2), tolerance = 0.01)
  expect_equal(lens("right"), c(1, 3), tolerance = 0.01)
  # the minor ticks take their own element, inheriting from their side's
  bottom <- tk[tk$side == "bottom", ]
  expect_identical(unique(bottom$col[bottom$mm == 3]), "#ff0000")
  expect_false("#ff0000" %in% bottom$col[bottom$mm == 4])
  expect_false("#ff0000" %in% tk$col[tk$side != "bottom"])
})

test_that("blanking a side's minor tick element keeps its major ticks", {
  p <- vplot(mtcars, width = 4, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(guide = guide_axis(minor.ticks = TRUE)) |>
    theme(axis.minor.ticks.x.bottom = element_blank())
  tk <- panel_ticks(p)$ticks
  expect_identical(unique(tk$mm[tk$side == "bottom"]), 1.5)
})

test_that("the layout makes room for each axis side's own tick length", {
  q <- function(...) {
    vplot(mtcars, width = 4, height = 3) |>
      mark_point(x = wt, y = mpg) |>
      scale_x_continuous(sec.axis = dup_axis()) |>
      scale_y_continuous(sec.axis = dup_axis()) |>
      theme(...)
  }
  base <- panel_ticks(q(axis.ticks.length = 1.5))$panel
  mm <- function(px) px * 25.4 / 96
  # 4.5 mm more than the default 1.5 mm on one side moves that edge only
  for (side in c("x.bottom", "x.top", "y.left", "y.right")) {
    args <- stats::setNames(list(6), paste0("axis.ticks.length.", side))
    got <- do.call(q, args)
    box <- panel_ticks(got)$panel
    i <- switch(side, x.bottom = 4, x.top = 2, y.left = 1, y.right = 3)
    expect_equal(abs(mm(box[i] - base[i])), 4.5, tolerance = 0.01, info = side)
    expect_equal(box[-i], base[-i], tolerance = 1e-6, info = side)
  }
})

test_that("minor ticks longer than the major ones get their room, as ggplot2's", {
  # ggplot2's axis guide measures the longer of its major and minor ticks
  q <- function(minor = TRUE, ...) {
    vplot(mtcars, width = 4, height = 3) |>
      mark_point(x = wt, y = mpg) |>
      scale_x_continuous(
        sec.axis = dup_axis(),
        guide = guide_axis(minor.ticks = minor)
      ) |>
      theme(axis.ticks.length = 1.5, ...)
  }
  mm <- function(px) px * 25.4 / 96
  base <- panel_ticks(q())$panel
  # the default minor ticks (0.75) are shorter: nothing moves without them
  expect_equal(panel_ticks(q(minor = FALSE))$panel, base, tolerance = 1e-6)
  # rel(3) replaces the default rel(0.75): 4.5 mm minor ticks, 3 mm more
  # than the 1.5 mm major ones, at the bottom and at the top, where the
  # dup_axis() mirrors them (ggplot2's axis row grows by the same 3 mm)
  long <- panel_ticks(q(axis.minor.ticks.length = rel(3)))$panel
  expect_equal(mm(base[4] - long[4]), 3, tolerance = 0.01)
  expect_equal(mm(long[2] - base[2]), 3, tolerance = 0.01)
  expect_equal(long[c(1, 3)], base[c(1, 3)], tolerance = 1e-6)
  # an axis without minor ticks keeps its room, whatever their length
  plain <- panel_ticks(
    q(minor = FALSE, axis.minor.ticks.length = rel(3))
  )$panel
  expect_equal(plain, base, tolerance = 1e-6)
})

test_that("a composition's cells make room for their longer minor ticks", {
  cell <- function(...) {
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      guides(x = guide_axis(minor.ticks = TRUE)) |>
      theme(axis.ticks.length = 1.5, ...)
  }
  # the bottom edge (px) of each cell's panel
  bottoms <- function(comp) {
    svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(comp))
    d <- regmatches(
      svg,
      gregexpr('data-vellum-pan="cell-[0-9]+-panel-1-1"><path d="[^"]*"', svg)
    )[[1]]
    vapply(
      d,
      function(x) {
        v <- as.numeric(strsplit(trimws(gsub(".*d=\"|[MLZ\"]", " ", x)), " +")[[
          1
        ]])
        max(v[c(2, 4, 6, 8)])
      },
      numeric(1),
      USE.NAMES = FALSE
    )
  }
  base <- bottoms(concat(cell(), cell(), width = 6, height = 3))
  long <- bottoms(concat(
    cell(axis.minor.ticks.length = rel(3)),
    cell(axis.minor.ticks.length = rel(3)),
    width = 6,
    height = 3
  ))
  expect_length(base, 2L)
  expect_equal((base - long) * 25.4 / 96, c(3, 3), tolerance = 0.01)
})

test_that("ticks point out of the panel and the labels sit past them, as ggplot2's", {
  p <- vplot(mtcars, width = 4, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(sec.axis = dup_axis()) |>
    scale_y_continuous(sec.axis = dup_axis()) |>
    theme(axis.ticks.length = 3)
  pt <- panel_ticks(p)
  t <- pt$ticks
  box <- pt$panel
  mm <- function(px) px * 25.4 / 96
  # from the panel edge, 3 mm out of the panel on every side
  b <- t[t$side == "bottom", ]
  expect_true(all(abs(b$y0 - box[4]) < 0.5 & b$y1 > b$y0))
  l <- t[t$side == "left", ]
  expect_true(all(abs(l$x0 - box[1]) < 0.5 & l$x1 < l$x0))
  tp <- t[t$side == "top", ]
  expect_true(all(abs(tp$y0 - box[2]) < 0.5 & tp$y1 < tp$y0))
  r <- t[t$side == "right", ]
  expect_true(all(abs(r$x0 - box[3]) < 0.5 & r$x1 > r$x0))
  expect_equal(unique(t$mm), 3, tolerance = 0.01)
  # every tick label clears the end of its ticks
  txt <- drawn_text(layout_scene(p))
  num <- suppressWarnings(!is.na(as.numeric(txt$label)))
  txt <- txt[num, ]
  below <- txt[txt$y0 > box[4], ]
  left <- txt[txt$x1 < box[1], ]
  above <- txt[txt$y1 < box[2], ]
  right <- txt[txt$x0 > box[3], ]
  expect_gt(nrow(below) * nrow(left) * nrow(above) * nrow(right), 0)
  expect_true(all(below$y0 >= max(b$y1)))
  expect_true(all(left$x1 <= min(l$x1)))
  expect_true(all(above$y1 <= min(tp$y1)))
  expect_true(all(right$x0 >= max(r$x1)))
})

test_that("facet panels inside the grid draw no ticks, as ggplot2's", {
  p <- vplot(mtcars, width = 5, height = 4) |>
    mark_point(x = wt, y = mpg) |>
    facet_grid(am ~ vs)
  svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(p))
  chunks <- strsplit(svg, '<g data-vellum-panel="', fixed = TRUE)[[1]]
  ticked <- chunks[grepl(
    '<g role="presentation"><path d="M[^"]*" fill="none" stroke',
    chunks
  )]
  # one x axis per column and one y axis per row draw ticks, no panel does
  nm <- sub('".*', "", ticked)
  expect_length(nm, 4L)
  expect_identical(sum(grepl("^axis-x-[0-9]+$", nm)), 2L)
  expect_identical(sum(grepl("^axis-y-[0-9]+$", nm)), 2L)
})

test_that("blank ticks take no room and blank labels keep the ticks' room, as ggplot2's", {
  q <- function(...) {
    vplot(mtcars, width = 4, height = 3) |>
      mark_point(x = wt, y = mpg) |>
      theme(axis.ticks.length = 2, ...)
  }
  mm <- function(px) px * 25.4 / 96
  base <- panel_ticks(q())$panel
  # no ticks: the axes lose the 2 mm of their ticks
  bare <- panel_ticks(q(axis.ticks = element_blank()))
  expect_null(bare$ticks)
  expect_equal(mm(bare$panel[4] - base[4]), 2, tolerance = 0.01)
  expect_equal(mm(base[1] - bare$panel[1]), 2, tolerance = 0.01)
  # one side only, whatever its own length
  one <- panel_ticks(q(
    axis.ticks.x.bottom = element_blank(),
    axis.ticks.length.x.bottom = 5
  ))$panel
  expect_equal(mm(one[4] - base[4]), 2, tolerance = 0.01)
  expect_equal(one[1], base[1], tolerance = 1e-6)
  # no labels: the axes keep the room of their ticks, which still draw
  nolab <- panel_ticks(q(axis.text = element_blank()))
  expect_setequal(unique(nolab$ticks$side), c("bottom", "left"))
  s <- vellum::vl_scene_model(vellum::as_vellum_scene(q(
    axis.text = element_blank()
  )))
  ax <- s$panels[s$panels$name == "axis-x-3", ]
  expect_equal(mm(ax$py1 - ax$py0), 2, tolerance = 0.01)
  ay <- s$panels[s$panels$name == "axis-y-1", ]
  expect_equal(mm(ay$px1 - ay$px0), 2, tolerance = 0.01)
})

test_that("guide_axis_logticks() makes room for its long ticks, as ggplot2's", {
  q <- function(guide) {
    vplot(data.frame(x = 10^(0:3), y = 1:4), width = 4, height = 3) |>
      mark_point(x = x, y = y) |>
      scale_x_log10(guide = guide) |>
      theme(axis.ticks.length = 1)
  }
  mm <- function(px) px * 25.4 / 96
  plain <- panel_ticks(q(guide_axis()))
  logt <- panel_ticks(q(guide_axis_logticks()))
  # the long ticks are 2.25 x the tick length: 1.25 mm more room than 1 mm
  expect_equal(max(logt$ticks$mm[logt$ticks$side == "bottom"]), 2.25)
  expect_equal(mm(plain$panel[4] - logt$panel[4]), 1.25, tolerance = 0.01)
  long3 <- panel_ticks(q(guide_axis_logticks(long = 3)))$panel
  expect_equal(mm(plain$panel[4] - long3[4]), 2, tolerance = 0.01)
})

test_that("negative tick lengths point into the panel and zero lengths draw nothing, as ggplot2's", {
  q <- function(...) {
    vplot(mtcars, width = 4, height = 3) |>
      mark_point(x = wt, y = mpg) |>
      theme(...)
  }
  mm <- function(px) px * 25.4 / 96
  none <- panel_ticks(q(axis.ticks = element_blank()))$panel
  inward <- panel_ticks(q(axis.ticks.length = -2))
  # into the panel, taking no room from the gutter
  b <- inward$ticks[inward$ticks$side == "bottom", ]
  expect_true(all(b$y1 < b$y0))
  expect_equal(unique(b$mm), 2, tolerance = 0.01)
  l <- inward$ticks[inward$ticks$side == "left", ]
  expect_true(all(l$x1 > l$x0))
  expect_equal(inward$panel, none, tolerance = 1e-6)
  # a per-side negative length too
  side <- panel_ticks(q(axis.ticks.length.y.left = -1))$ticks
  expect_true(all(side$x1[side$side == "left"] > side$x0[side$side == "left"]))
  expect_true(all(
    side$y1[side$side == "bottom"] > side$y0[side$side == "bottom"]
  ))
  # zero: no ticks (no dots from their round caps) and no room
  zero <- panel_ticks(q(axis.ticks.length = 0))
  expect_null(zero$ticks)
  expect_equal(zero$panel, none, tolerance = 1e-6)
})

test_that("polar panels draw radius ticks up the spoke, the labels past them, as ggplot2's r axis", {
  p <- vplot(mtcars, width = 4, height = 4) |>
    mark_point(x = wt, y = mpg) |>
    theme(axis.ticks = element_line(colour = "red"), axis.ticks.length = 2)
  # the red tick segments, one c(x0, y0, x1, y1) (px) per tick
  ticks <- function(q) {
    svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(q))
    d <- regmatches(
      svg,
      gregexpr('<path d="[^"]*"[^>]*stroke="#ff0000"', svg)
    )[[1]]
    seg <- unlist(regmatches(d, gregexpr("M[-0-9. ]+L[-0-9. ]+", d)))
    lapply(regmatches(seg, gregexpr("-?[0-9.]+", seg)), as.numeric)
  }
  # one tick per radius break: coord_polar()'s unpadded radius has 15-30,
  # coord_radial()'s padded one 10-35, as in ggplot2
  cases <- list(
    list(q = p |> coord_polar(), labs = c("15", "20", "25", "30")),
    list(q = p |> coord_radial(), labs = c("10", "15", "20", "25", "30", "35"))
  )
  for (cs in cases) {
    q <- cs$q
    n <- length(cs$labs)
    tk <- ticks(q)
    expect_length(tk, n)
    # horizontal, from the spoke out to the right, where the labels are
    expect_true(all(vapply(tk, function(v) abs(v[2] - v[4]) < 1e-6, TRUE)))
    len_mm <- vapply(tk, function(v) v[3] - v[1], 0) * 25.4 / 96
    expect_equal(len_mm, rep(2, n), tolerance = 0.01)
    txt <- drawn_text(layout_scene(q))
    r_labs <- txt[txt$label %in% cs$labs, ]
    expect_true(all(r_labs$x0 > max(vapply(tk, `[`, 0, 3))))
  }
  # a blank tick element draws none
  expect_length(
    ticks(p |> coord_polar() |> theme(axis.ticks = element_blank())),
    0L
  )
})

test_that("a secondary axis draws the minor ticks and hides by its own guide, as ggplot2's", {
  p <- vplot(mtcars, width = 4, height = 3) |> mark_point(x = wt, y = mpg)
  kinds <- function(q, side) {
    t <- panel_ticks(q)$ticks
    length(unique(t$mm[t$side == side]))
  }
  minor <- guide_axis(minor.ticks = TRUE)
  q <- p |> scale_x_continuous(sec.axis = sec_axis(~ . * 2, guide = minor))
  expect_identical(kinds(q, "top"), 2L)
  expect_identical(kinds(q, "bottom"), 1L)
  q <- p |>
    scale_y_continuous(sec.axis = sec_axis(~ . * 2)) |>
    guides(y.sec = minor)
  expect_identical(kinds(q, "right"), 2L)
  expect_identical(kinds(q, "left"), 1L)
  # "none": no ticks and no labels on that side, the title kept
  q <- p |>
    scale_x_continuous(sec.axis = sec_axis(~ . * 2, name = "twice")) |>
    guides(x.sec = "none")
  expect_identical(kinds(q, "top"), 0L)
  txt <- drawn_text(layout_scene(q))
  box <- panel_ticks(q)$panel
  above <- txt[txt$y1 < box[2], ]
  expect_identical(above$label, "twice")
})

test_that("ticks end flush at their length with butt caps, as ggplot2's", {
  caps <- function(p) {
    svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(p))
    m <- regmatches(
      svg,
      gregexpr('stroke="#ff0000"[^/]*stroke-linecap="[a-z]+"', svg)
    )[[1]]
    unique(sub('.*stroke-linecap="([a-z]+)"', "\\1", m))
  }
  red <- element_line(colour = "red")
  p <- vplot(mtcars, width = 4, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(
      sec.axis = dup_axis(),
      guide = guide_axis(minor.ticks = TRUE)
    )
  expect_identical(caps(p |> theme(axis.ticks = red)), "butt")
  # the radius ticks of a polar panel too
  polar <- vplot(mtcars, width = 4, height = 3) |>
    mark_point(x = wt, y = mpg) |>
    coord_polar() |>
    theme(axis.ticks = red)
  expect_identical(caps(polar), "butt")
  # a lineend the element sets wins
  expect_identical(
    caps(
      p |> theme(axis.ticks = element_line(colour = "red", lineend = "round"))
    ),
    "round"
  )
})
