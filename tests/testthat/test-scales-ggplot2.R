# The ggplot2-named scale constructors: each trains the same breaks,
# values and colours as its ggplot2 namesake. The comparisons run only where
# ggplot2 is installed.

# Build a ggplot in an environment that cannot see vellumplot: ggplot2 looks
# its default scales up from the plot's environment, and would otherwise find
# vellumplot's `scale_x_continuous()` and friends. Variables of the calling
# test (and `mt`) are copied in. ggplot2 also resolves a scale's guide *name*
# from the search path (where vellumplot's `guide_legend()` masks its own), so
# every legend is replaced by a guide *object*: `guide_none()`, except for
# the aesthetics in `binned`, which get ggplot2's bins guide -- a binned
# scale only settles its "nice" limits when a guide asks for its breaks, so
# without one its values would not be those of the drawn plot.
gg <- function(expr, binned = character()) {
  env <- new.env(parent = baseenv())
  env$mt <- mt
  list2env(as.list(parent.frame()), env)
  aes_names <- c("colour", "fill", "shape", "size", "alpha", "linetype")
  guides <- lapply(aes_names, function(a) {
    if (a %in% binned) ggplot2::guide_bins() else ggplot2::guide_none()
  })
  names(guides) <- aes_names
  eval(substitute(expr), env) + do.call(ggplot2::guides, guides)
}

gg_data <- function(p) ggplot2::layer_data(p)

# The largest perceptual difference (CIEDE2000) between two colour vectors.
# Ramps are blended in Oklab here and in Lab by ggplot2, so colours from a
# ramp match closely rather than exactly.
max_colour_diff <- function(a, b) {
  da <- farver::decode_colour(a)
  db <- farver::decode_colour(b)
  max(vapply(
    seq_len(nrow(da)),
    function(i) {
      farver::compare_colour(
        da[i, , drop = FALSE],
        db[i, , drop = FALSE],
        "rgb",
        method = "cie2000"
      )[1, 1]
    },
    numeric(1)
  ))
}

hex <- function(x) toupper(substr(x, 1, 7))

mt <- transform(mtcars, fcyl = factor(cyl), fam = factor(am))

# --- discrete manual scales --------------------------------------------------

test_that("scale_shape_manual() matches ggplot2, numeric codes included", {
  skip_if_not_installed("ggplot2")
  vals <- c("4" = 16, "6" = 17, "8" = 15)
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, shape = fcyl) |>
    scale_shape_manual(values = vals, labels = c("four", "six", "eight"))
  sc <- train_scales(p)$shape
  g <- gg_data(gg(
    ggplot2::ggplot(mt, ggplot2::aes(wt, mpg, shape = fcyl)) +
      ggplot2::geom_point() +
      ggplot2::scale_shape_manual(values = vals)
  ))
  expect_identical(sc$map(mt$fcyl), .pch_to_shape(g$shape))
  # 15-17 draw without an outline, as in ggplot2
  expect_identical(sc$shapes, paste(c("circle", "triangle", "square"), "bare"))
  expect_identical(
    .guide_labels(list(kind = "shape", sc = sc)),
    c("four", "six", "eight")
  )
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that("scale_shape_manual() honours breaks, limits and na.value", {
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, shape = fcyl) |>
    scale_shape_manual(
      values = c("square", "triangle"),
      limits = c("4", "6"),
      breaks = "6",
      na.value = "cross"
    )
  sc <- train_scales(p)$shape
  expect_identical(sc$levels, "6")
  # unnamed values pair with the breaks: "6" gets the first, "4" none
  expect_identical(sc$map(c("4", "6", "8")), c("cross", "square", "cross"))
  expect_error(
    vplot(mt) |> scale_shape_manual(values = "blob"),
    "Unknown shape"
  )
})

test_that("scale_linetype_manual() matches ggplot2", {
  skip_if_not_installed("ggplot2")
  p <- vplot(mt) |>
    mark_line(x = wt, y = mpg, linetype = fam) |>
    scale_linetype_manual(values = c("1" = "dotted", "0" = "solid"))
  sc <- train_scales(p)$linetype
  g <- gg_data(gg(
    ggplot2::ggplot(mt, ggplot2::aes(wt, mpg, linetype = fam)) +
      ggplot2::geom_point() +
      ggplot2::scale_linetype_manual(values = c("1" = "dotted", "0" = "solid"))
  ))
  expect_identical(sc$map(mt$fam), g$linetype)
  # numeric line types, as ggplot2 takes them
  p2 <- vplot(mt) |>
    mark_line(x = wt, y = mpg, linetype = fam) |>
    scale_linetype_manual(values = c(2, 3))
  expect_identical(train_scales(p2)$linetype$linetypes, c("dashed", "dotted"))
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that("scale_size_manual() matches ggplot2 and does not warn", {
  skip_if_not_installed("ggplot2")
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, size = fcyl) |>
    scale_size_manual(values = c(2, 4, 8))
  expect_no_warning(sc <- train_scales(p)$size)
  g <- gg_data(gg(
    ggplot2::ggplot(mt, ggplot2::aes(wt, mpg, size = fcyl)) +
      ggplot2::geom_point() +
      ggplot2::scale_size_manual(values = c(2, 4, 8))
  ))
  expect_equal(sc$map(mt$fcyl), g$size)
  expect_equal(sc$legend_sizes, c(2, 4, 8))
  expect_error(
    vplot(mt) |> scale_size_manual(values = c("a", "b")),
    "must be numeric"
  )
})

test_that("scale_alpha_manual() matches ggplot2", {
  skip_if_not_installed("ggplot2")
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, alpha = fcyl) |>
    scale_alpha_manual(values = c("8" = 1, "6" = 0.5, "4" = 0.2))
  sc <- train_scales(p)$alpha
  g <- gg_data(gg(
    ggplot2::ggplot(mt, ggplot2::aes(wt, mpg, alpha = fcyl)) +
      ggplot2::geom_point() +
      ggplot2::scale_alpha_manual(values = c("8" = 1, "6" = 0.5, "4" = 0.2))
  ))
  expect_equal(sc$map(mt$fcyl), g$alpha)
  expect_error(
    vplot(mt) |> scale_alpha_manual(values = c(0.5, 2)),
    "must lie in"
  )
})

test_that("the discrete line-width scales match ggplot2", {
  skip_if_not_installed("ggplot2")
  base <- ggplot2::ggplot(mt, ggplot2::aes(wt, mpg, linewidth = fcyl))
  # a factor trains the discrete scale by default, with ggplot2's warning
  p <- vplot(mt) |> mark_line(x = wt, y = mpg, linewidth = fcyl)
  expect_warning(sc <- train_scales(p)$linewidth, "not advised")
  expect_identical(sc$type, "discrete")
  # (in lwd units: ggplot2 spreads its levels over 2 to 6 mm)
  expect_equal(sc$legend_widths, c(1, 2.5, 4))
  # the manual scale sets each level's width, without the warning
  vals <- c("8" = 0.5, "6" = 1, "4" = 3)
  pm <- p |> scale_linewidth_manual(values = vals)
  expect_no_warning(sm <- train_scales(pm)$linewidth)
  gm <- gg_data(gg(
    base + ggplot2::geom_line() + ggplot2::scale_linewidth_manual(values = vals)
  ))
  expect_equal(sort(sm$map(mt$fcyl)), sort(gm$linewidth))
  expect_error(
    vplot(mt) |> scale_linewidth_manual(values = c("a", "b")),
    "must be numeric"
  )
  # the discrete form takes a range; the ordinal form does not warn
  pd <- p |> scale_linewidth_discrete(range = c(1, 3))
  expect_equal(
    suppressWarnings(train_scales(pd))$linewidth$legend_widths,
    c(1, 2, 3)
  )
  expect_no_warning(train_scales(p |> scale_linewidth_ordinal()))
  # the identity scale draws the data's widths, with no legend
  d <- data.frame(x = rep(1:2, 2), y = 1:4, g = c("a", "a", "b", "b"))
  d$w <- c(0.5, 0.5, 2, 2)
  pi <- vplot(d) |>
    mark_line(x = x, y = y, linewidth = w, group = g) |>
    scale_linewidth_identity()
  si <- train_scales(pi)$linewidth
  expect_identical(si$type, "identity")
  expect_equal(si$map(d$w), d$w)
  expect_length(vellumplot:::.legend_guides(train_scales(pi)), 0L)
  # each round-trips through JSON
  for (q in list(pm, pd, pi)) {
    back <- spec_from_json(spec_to_json(q))
    expect_equal(back@scales, q@scales)
  }
})

test_that("scale_alpha_ordinal() / scale_size_ordinal() match ggplot2", {
  skip_if_not_installed("ggplot2")
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, alpha = fcyl, size = fcyl) |>
    scale_alpha_ordinal(range = c(0.1, 1)) |>
    scale_size_ordinal(range = c(2, 6))
  expect_no_warning(sc <- train_scales(p))
  g <- gg_data(gg(
    ggplot2::ggplot(mt, ggplot2::aes(wt, mpg, alpha = fcyl, size = fcyl)) +
      ggplot2::geom_point() +
      ggplot2::scale_alpha_ordinal(range = c(0.1, 1)) +
      ggplot2::scale_size_ordinal(range = c(2, 6))
  ))
  expect_equal(sc$alpha$map(mt$fcyl), g$alpha)
  expect_equal(sc$size$map(mt$fcyl), g$size)
})

test_that("scale_alpha_discrete() / scale_size_discrete() warn like ggplot2", {
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, alpha = fcyl) |>
    scale_alpha_discrete()
  expect_warning(
    sc <- train_scales(p)$alpha,
    class = "vellumplot_discrete_sized_aes"
  )
  expect_equal(sc$legend_alphas, c(0.1, 0.55, 1))
  p2 <- vplot(mt) |>
    mark_point(x = wt, y = mpg, size = fcyl) |>
    scale_size_discrete()
  expect_warning(train_scales(p2), class = "vellumplot_discrete_sized_aes")
})

test_that("scale_color_manual() takes breaks, limits and na.value", {
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, color = fcyl) |>
    scale_color_manual(
      values = c("red", "blue"),
      limits = c("4", "6"),
      breaks = "6",
      labels = function(x) paste("cyl", x),
      na.value = "black"
    )
  sc <- train_scales(p)$color
  expect_identical(sc$levels, "6")
  expect_identical(sc$labels, "cyl 6")
  expect_identical(sc$map(c("4", "6", "8")), c("black", "red", "black"))
})

test_that("unnamed manual values pair with the breaks in order, as in ggplot2", {
  d <- data.frame(x = 1:3, y = 1:3, g = c("a", "b", "c"))
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = g) |>
    scale_color_manual(values = c("red", "blue", "green"), breaks = c("c", "a"))
  sc <- train_scales(p)$color
  expect_identical(sc$map(d$g), c("blue", "grey50", "red"))
  expect_identical(sc$levels, c("c", "a"))
  # every manual scale pairs them alike (with one value per level, which
  # ggplot2 requires of values it pairs with breaks)
  q <- vplot(d) |>
    mark_point(x = x, y = y, fill = g, shape = g, size = g, alpha = g) |>
    mark_line(x = x, y = y, linetype = g) |>
    scale_fill_manual(
      values = c("red", "blue", "green"),
      breaks = c("b", "c")
    ) |>
    scale_shape_manual(
      values = c("square", "triangle", "circle"),
      breaks = c("b", "c")
    ) |>
    scale_size_manual(values = c(2, 4, 6), breaks = c("b", "c")) |>
    scale_alpha_manual(values = c(0.2, 0.4, 0.6), breaks = c("b", "c")) |>
    scale_linetype_manual(
      values = c("dashed", "dotted", "solid"),
      breaks = c("b", "c")
    )
  sq <- train_scales(q)
  expect_identical(sq$fill$map(c("b", "c")), c("red", "blue"))
  expect_identical(sq$shape$map(c("b", "c")), c("square", "triangle"))
  expect_identical(sq$size$map(c("b", "c")), c(2, 4))
  expect_identical(sq$alpha$map(c("b", "c")), c(0.2, 0.4))
  expect_identical(sq$linetype$map(c("b", "c")), c("dashed", "dotted"))
  # more breaks than values leaves a level without a colour, which ggplot2
  # refuses
  more <- vplot(d) |>
    mark_point(x = x, y = y, color = g) |>
    scale_color_manual(values = c("red", "blue"), breaks = c("c", "b", "a"))
  expect_error(train_scales(more), "Not enough colours")
  # named values, and no breaks, are untouched
  named <- vplot(d) |>
    mark_point(x = x, y = y, color = g) |>
    scale_color_manual(
      values = c(a = "red", b = "blue", c = "green"),
      breaks = c("c", "a")
    )
  expect_identical(
    train_scales(named)$color$map(d$g),
    c("red", "blue", "green")
  )

  skip_if_not_installed("ggplot2")
  g <- gg_data(gg(
    ggplot2::ggplot(d, ggplot2::aes(x, y, colour = g)) +
      ggplot2::geom_point() +
      ggplot2::scale_colour_manual(
        values = c("red", "blue", "green"),
        breaks = c("c", "a")
      )
  ))
  expect_identical(g$colour, sc$map(d$g))
})

# --- discrete breaks functions -----------------------------------------------

test_that("a discrete scale calls a breaks function with its levels", {
  d <- data.frame(x = 1:3, y = 1:3, g = c("a", "b", "c"))
  first_two <- function(x) x[1:2]
  p <- vplot(d) |>
    mark_point(x = g, y = y, color = g, shape = g, size = g, alpha = g) |>
    mark_line(x = g, y = y, linetype = g) |>
    scale_x_discrete(breaks = function(x) x[2:3]) |>
    scale_color_hue(breaks = first_two) |>
    scale_shape(breaks = first_two) |>
    scale_size_discrete(breaks = first_two) |>
    scale_alpha_discrete(breaks = first_two) |>
    scale_linetype(breaks = first_two)
  sc <- suppressWarnings(train_scales(p))
  for (aes in c("color", "shape", "size", "alpha", "linetype")) {
    expect_identical(sc[[aes]]$levels, c("a", "b"), label = aes)
  }
  expect_identical(sc$x$breaks, c(2L, 3L))
  expect_identical(sc$x$labels, c("b", "c"))
  # the mapping still covers every level
  expect_length(unique(sc$color$map(d$g)), 3L)
  expect_no_error(suppressWarnings(vellum::as_vellum_scene(p)))
  # a function that returns NULL leaves the legend no keys
  none <- vplot(d) |>
    mark_point(x = x, y = y, color = g) |>
    scale_color_hue(breaks = function(x) NULL)
  expect_length(train_scales(none)$color$levels, 0L)
  expect_no_error(vellum::as_vellum_scene(none))

  skip_if_not_installed("ggplot2")
  b <- ggplot2::ggplot_build(gg(
    ggplot2::ggplot(d, ggplot2::aes(g, y, colour = g)) +
      ggplot2::geom_point() +
      ggplot2::scale_x_discrete(breaks = function(x) x[2:3]) +
      ggplot2::scale_colour_hue(breaks = first_two)
  ))
  expect_identical(
    as.character(b$plot$scales$get_scales("colour")$get_breaks()),
    sc$color$levels
  )
  expect_identical(
    as.character(b$layout$panel_params[[1]]$x$get_breaks()),
    sc$x$labels
  )
})

test_that("an NA break on a discrete axis ticks the NA level, as in ggplot2", {
  d <- data.frame(x = factor(c("a", "b", NA)), y = 1:3)
  sc <- train_scales(
    vplot(d) |>
      mark_point(x = x, y = y) |>
      scale_x_discrete(breaks = c("a", NA))
  )$x
  expect_identical(sc$breaks, c(1L, 3L))
  expect_identical(sc$labels, c("a", "NA"))
  # with labels, one per break in order
  lab <- train_scales(
    vplot(d) |>
      mark_point(x = x, y = y) |>
      scale_x_discrete(breaks = c("a", NA), labels = c("A", "missing"))
  )$x
  expect_identical(lab$labels, c("A", "missing"))
  skip_if_not_installed("ggplot2")
  gd <- ggplot2::get_guide_data(
    ggplot2::ggplot(d, ggplot2::aes(x, y)) +
      ggplot2::geom_point() +
      ggplot2::scale_x_discrete(breaks = c("a", NA)),
    "x"
  )
  expect_identical(nrow(gd), length(sc$breaks))
})

test_that("named discrete breaks label their ticks and keys, as in ggplot2", {
  d <- data.frame(x = c("a", "b", "c"), y = 1:3)
  sc <- train_scales(
    vplot(d) |>
      mark_point(x = x, y = y, color = x, shape = x) |>
      scale_x_discrete(breaks = c(A = "a", C = "c")) |>
      scale_color_discrete(breaks = c(A = "a", C = "c")) |>
      scale_shape(breaks = c(A = "a", "c"))
  )
  expect_identical(sc$x$labels, c("A", "C"))
  expect_identical(sc$color$labels, c("A", "C"))
  # a break with no name gets an empty label
  expect_identical(sc$shape$labels, c("A", ""))
  # given labels win over the names
  lab <- train_scales(
    vplot(d) |>
      mark_point(x = x, y = y) |>
      scale_x_discrete(breaks = c(A = "a", C = "c"), labels = c("p", "q"))
  )$x
  expect_identical(lab$labels, c("p", "q"))
  skip_if_not_installed("ggplot2")
  g <- ggplot2::ggplot(d, ggplot2::aes(x, y, colour = x)) +
    ggplot2::geom_point() +
    ggplot2::scale_x_discrete(breaks = c(A = "a", C = "c")) +
    ggplot2::scale_colour_discrete(breaks = c(A = "a", C = "c"))
  expect_identical(ggplot2::get_guide_data(g, "x")$.label, sc$x$labels)
  expect_identical(ggplot2::get_guide_data(g, "colour")$.label, sc$color$labels)
})

test_that("named continuous and binned breaks label their ticks and keys, as in ggplot2", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp, size = qsec) |>
    scale_x_continuous(breaks = c(two = 2, four = 4, 5)) |>
    scale_y_binned(breaks = c(a = 15, b = 20, c = 25)) |>
    scale_color_continuous(breaks = c(lo = 100, hi = 300)) |>
    scale_size(breaks = c(a = 16, b = 20))
  sc <- train_scales(p)
  # a break with no name gets an empty label
  expect_identical(sc$x$labels, c("two", "four", ""))
  expect_identical(sc$y$labels, c("a", "b", "c"))
  expect_identical(sc$color$legend_labels, c("lo", "hi"))
  expect_identical(sc$size$legend_labels, c("a", "b"))
  # on a log or date axis too; given labels win over the names
  d <- data.frame(t = as.Date("2024-01-01") + 0:30, y = 1:31)
  lg <- train_scales(
    vplot(d) |>
      mark_point(x = t, y = y) |>
      scale_x_date(breaks = c(start = as.Date("2024-01-05"))) |>
      scale_y_log10(breaks = c(ten = 10), labels = "X")
  )
  expect_identical(lg$x$labels, "start")
  expect_identical(lg$y$labels, "X")
  skip_if_not_installed("ggplot2")
  g <- ggplot2::ggplot(
    mtcars,
    ggplot2::aes(wt, mpg, colour = hp, size = qsec)
  ) +
    ggplot2::geom_point() +
    ggplot2::scale_x_continuous(breaks = c(two = 2, four = 4, 5)) +
    ggplot2::scale_y_binned(breaks = c(a = 15, b = 20, c = 25)) +
    ggplot2::scale_colour_continuous(breaks = c(lo = 100, hi = 300)) +
    ggplot2::scale_size(breaks = c(a = 16, b = 20))
  expect_identical(ggplot2::get_guide_data(g, "x")$.label, sc$x$labels)
  expect_identical(ggplot2::get_guide_data(g, "y")$.label, sc$y$labels)
  expect_identical(
    ggplot2::get_guide_data(g, "colour")$.label,
    sc$color$legend_labels
  )
  expect_identical(
    ggplot2::get_guide_data(g, "size")$.label,
    sc$size$legend_labels
  )
})

test_that("a date axis's breaks function returning numbers aborts, as in ggplot2", {
  d <- data.frame(t = as.Date("2024-01-01") + 0:30, y = 1:31)
  p <- vplot(d) |>
    mark_point(x = t, y = y) |>
    scale_x_date(breaks = function(l) as.numeric(l))
  expect_error(
    train_scales(p),
    "breaks.*function\\s+of\\s+the\\s+x\\s+scale\\s+must\\s+return\\s+<Date>"
  )
  dt <- data.frame(
    t = as.POSIXct("2024-01-01", tz = "UTC") + 0:3 * 3600,
    y = 1:4
  )
  q <- vplot(dt) |>
    mark_point(x = t, y = y) |>
    scale_x_datetime(breaks = function(l) as.numeric(l))
  expect_error(train_scales(q), "must\\s+return\\s+<POSIXct>")
  # dates from the function still do
  ok <- vplot(d) |>
    mark_point(x = t, y = y) |>
    scale_x_date(breaks = function(l) seq(l[1], l[2], by = "week"))
  expect_gt(length(train_scales(ok)$x$breaks), 0L)
  skip_if_not_installed("ggplot2")
  expect_error(ggplot2::ggplot_build(
    ggplot2::ggplot(d, ggplot2::aes(t, y)) +
      ggplot2::geom_point() +
      ggplot2::scale_x_date(breaks = function(l) as.numeric(l))
  ))
})

test_that("numeric breaks on a date or date-time scale abort, as in ggplot2", {
  d <- data.frame(t = as.Date("2024-01-01") + 0:30, y = 1:31)
  p <- vplot(d) |> mark_point(x = t, y = y)
  expect_error(
    scale_x_date(p, breaks = c(19725, 19740)),
    "breaks.*scale_x_date\\(\\)`?\\s+must\\s+be\\s+<Date>\\s+values"
  )
  expect_error(
    scale_y_datetime(p, breaks = 1:2),
    "scale_y_datetime\\(\\)`?\\s+must\\s+be\\s+<POSIXct>"
  )
  # dates, date-times and seconds of day still do
  ok <- scale_x_date(p, breaks = as.Date(c("2024-01-05", "2024-01-20")))
  expect_match(train_scales(ok)$x$labels, "^2024")
  expect_no_error(scale_x_datetime(p, breaks = as.POSIXlt("2024-01-05")))
  expect_no_error(scale_x_time(p, breaks = c(3600, 7200)))
  expect_no_error(scale_x_date(p, breaks = NULL))
  # each scale takes breaks of its own class only
  expect_error(scale_x_date(p, breaks = "2024-01-05"), "<Date>")
  expect_error(
    scale_x_date(p, breaks = as.POSIXct("2024-01-05", tz = "UTC")),
    "<Date>"
  )
  expect_error(
    scale_x_datetime(p, breaks = as.Date("2024-01-05")),
    "<POSIXct>"
  )
  skip_if_not_installed("ggplot2")
  expect_error(ggplot2::ggplot_build(
    ggplot2::ggplot(d, ggplot2::aes(t, y)) +
      ggplot2::geom_point() +
      ggplot2::scale_x_date(breaks = c(19725, 19740))
  ))
})

test_that("numeric breaks on a date or date-time colour, fill, size or alpha scale abort", {
  d <- data.frame(t = as.Date("2024-01-01") + 0:30, y = 1:31)
  p <- vplot(d) |> mark_point(x = y, y = y, color = t)
  expect_error(
    scale_colour_date(p, breaks = c(19725, 19740)),
    "scale_color_date\\(\\)`?\\s+must\\s+be\\s+<Date>"
  )
  expect_error(scale_fill_date(p, breaks = 19725), "<Date>")
  for (f in list(
    scale_colour_datetime,
    scale_fill_datetime,
    scale_size_datetime,
    scale_alpha_datetime
  )) {
    expect_error(f(p, breaks = 1:2), "<POSIXct>")
  }
  expect_error(scale_size_date(p, breaks = 1), "<Date>")
  expect_error(scale_alpha_date(p, breaks = 1), "<Date>")
  # breaks of the scale's class still label the legend
  ok <- scale_colour_date(p, breaks = as.Date(c("2024-01-05", "2024-01-20")))
  expect_match(train_scales(ok)$color$legend_labels, "2024")
})

# --- hue / grey / ordinal ----------------------------------------------------

test_that("scale_color_hue() / scale_fill_hue() match ggplot2", {
  skip_if_not_installed("ggplot2")
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, color = fcyl) |>
    scale_color_hue(l = 45, direction = -1)
  g <- gg_data(gg(
    ggplot2::ggplot(mt, ggplot2::aes(wt, mpg, colour = fcyl)) +
      ggplot2::geom_point() +
      ggplot2::scale_colour_hue(l = 45, direction = -1)
  ))
  expect_identical(hex(train_scales(p)$color$map(mt$fcyl)), hex(g$colour))
  pf <- vplot(mt) |>
    mark_point(x = wt, y = mpg, fill = fcyl) |>
    scale_fill_hue()
  expect_identical(train_scales(pf)$fill$colors, scales::pal_hue()(3))
  expect_identical(
    train_scales(
      vplot(mt) |>
        mark_point(x = wt, y = mpg, color = fcyl) |>
        scale_colour_hue()
    )$color$colors,
    scales::pal_hue()(3)
  )
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that("scale_color_grey() / scale_fill_grey() match ggplot2", {
  skip_if_not_installed("ggplot2")
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, fill = fcyl) |>
    scale_fill_grey(start = 0.1, end = 0.9)
  g <- gg_data(gg(
    ggplot2::ggplot(mt, ggplot2::aes(wt, mpg, fill = fcyl)) +
      ggplot2::geom_point() +
      ggplot2::scale_fill_grey(start = 0.1, end = 0.9)
  ))
  expect_identical(hex(train_scales(p)$fill$map(mt$fcyl)), hex(g$fill))
  pc <- vplot(mt) |>
    mark_point(x = wt, y = mpg, color = fcyl) |>
    scale_color_grey()
  expect_identical(train_scales(pc)$color$colors, scales::pal_grey()(3))
  expect_identical(train_scales(pc)$color$na_value, "red")
  expect_error(vplot(mt) |> scale_color_grey(start = 2), "in \\[0, 1\\]")
})

test_that("scale_color_ordinal() / scale_fill_ordinal() match ggplot2", {
  skip_if_not_installed("ggplot2")
  of <- factor(mt$cyl, ordered = TRUE)
  d <- transform(mt, ocyl = of)
  p <- vplot(d) |>
    mark_point(x = wt, y = mpg, color = ocyl) |>
    scale_color_ordinal()
  g <- gg_data(gg(
    ggplot2::ggplot(d, ggplot2::aes(wt, mpg, colour = ocyl)) +
      ggplot2::geom_point() +
      ggplot2::scale_colour_ordinal()
  ))
  expect_lt(max_colour_diff(train_scales(p)$color$map(d$ocyl), g$colour), 10)
  pf <- vplot(d) |>
    mark_point(x = wt, y = mpg, fill = ocyl) |>
    scale_fill_ordinal()
  expect_identical(train_scales(pf)$fill$colors, train_scales(p)$color$colors)
})

# --- binned colour scales -----------------------------------------------------

gg_binned <- function(aes_name, scale) {
  p <- gg(
    ggplot2::ggplot(mt, ggplot2::aes(wt, mpg, colour = hp, fill = hp)) +
      ggplot2::geom_point() +
      scale,
    binned = c("colour", "fill")
  )
  b <- ggplot2::ggplot_build(p)
  sc <- b$plot$scales$get_scales(aes_name)
  list(
    data = ggplot2::layer_data(p),
    breaks = sort(unique(c(sc$get_limits(), sc$get_breaks())))
  )
}

test_that("scale_color_steps2() / scale_fill_steps2() match ggplot2", {
  skip_if_not_installed("ggplot2")
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_steps2(midpoint = 150)
  sc <- train_scales(p)$color
  g <- gg_binned("colour", ggplot2::scale_colour_steps2(midpoint = 150))
  expect_equal(sc$breaks, g$breaks)
  expect_lt(max_colour_diff(sc$map(mt$hp), g$data$colour), 6)
  pf <- vplot(mt) |>
    mark_point(x = wt, y = mpg, fill = hp) |>
    scale_fill_steps2(midpoint = 150, n.breaks = 3)
  gf <- gg_binned(
    "fill",
    ggplot2::scale_fill_steps2(midpoint = 150, n.breaks = 3)
  )
  expect_equal(train_scales(pf)$fill$breaks, gf$breaks)
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that("scale_color_stepsn() / scale_fill_stepsn() match ggplot2", {
  skip_if_not_installed("ggplot2")
  cols <- c("#2166AC", "#F7F7F7", "#B2182B")
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, fill = hp) |>
    scale_fill_stepsn(
      colours = cols,
      limits = c(0, 400),
      breaks = c(100, 200, 300)
    )
  sc <- train_scales(p)$fill
  g <- gg_binned(
    "fill",
    ggplot2::scale_fill_stepsn(
      colours = cols,
      limits = c(0, 400),
      breaks = c(100, 200, 300)
    )
  )
  expect_equal(sc$breaks, c(0, 100, 200, 300, 400))
  expect_equal(sc$breaks, g$breaks)
  expect_lt(max_colour_diff(sc$map(mt$hp), g$data$fill), 6)
  pc <- vplot(mt) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_colour_stepsn(colours = cols)
  expect_equal(
    train_scales(pc)$color$breaks,
    gg_binned("colour", ggplot2::scale_colour_stepsn(colours = cols))$breaks
  )
})

test_that("scale_color_fermenter() / scale_fill_fermenter() match ggplot2", {
  skip_if_not_installed("ggplot2")
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_fermenter(palette = "Greens")
  sc <- train_scales(p)$color
  g <- gg_binned("colour", ggplot2::scale_colour_fermenter(palette = "Greens"))
  expect_equal(sc$breaks, g$breaks)
  expect_identical(hex(sc$map(mt$hp)), hex(g$data$colour))
  pf <- vplot(mt) |>
    mark_point(x = wt, y = mpg, fill = hp) |>
    scale_fill_fermenter(palette = 2, type = "div", direction = 1)
  gf <- gg_binned(
    "fill",
    ggplot2::scale_fill_fermenter(palette = 2, type = "div", direction = 1)
  )
  expect_identical(hex(train_scales(pf)$fill$map(mt$hp)), hex(gf$data$fill))
})

test_that("scale_color_viridis_b() / scale_fill_viridis_b() match ggplot2", {
  skip_if_not_installed("ggplot2")
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_viridis_b()
  sc <- train_scales(p)$color
  g <- gg_binned("colour", ggplot2::scale_colour_viridis_b())
  expect_equal(sc$breaks, g$breaks)
  expect_identical(hex(sc$map(mt$hp)), hex(g$data$colour))
  pf <- vplot(mt) |>
    mark_point(x = wt, y = mpg, fill = hp) |>
    scale_fill_viridis_b(option = "magma", direction = -1)
  gf <- gg_binned(
    "fill",
    ggplot2::scale_fill_viridis_b(option = "magma", direction = -1)
  )
  expect_identical(hex(train_scales(pf)$fill$map(mt$hp)), hex(gf$data$fill))
})

test_that("a spec saved with the old reversed viridis_b palette still draws it", {
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_viridis_b(direction = -1)
  old <- p
  old@scales[[1]]@palette <- "hclrev:Viridis"
  expect_identical(
    train_scales(old)$color$map(mt$hp),
    train_scales(p)$color$map(mt$hp)
  )
  expect_no_error(vellum::as_vellum_scene(old))
})

test_that("the viridis scales take viridisLite's colours for every option, as ggplot2", {
  skip_if_not_installed("ggplot2")
  opts <- c(
    "magma",
    "inferno",
    "plasma",
    "viridis",
    "cividis",
    "rocket",
    "mako",
    "turbo",
    LETTERS[1:8]
  )
  for (opt in opts) {
    p <- vplot(mt) |>
      mark_point(x = wt, y = mpg, color = fcyl) |>
      scale_color_viridis_d(option = opt)
    g <- gg_data(gg(
      ggplot2::ggplot(mt, ggplot2::aes(wt, mpg, colour = fcyl)) +
        ggplot2::geom_point() +
        ggplot2::scale_colour_viridis_d(option = opt)
    ))
    expect_identical(
      hex(train_scales(p)$color$map(mt$fcyl)),
      hex(g$colour),
      info = opt
    )
    # the continuous scale ramps between the same map's colours
    pc <- vplot(mt) |>
      mark_point(x = wt, y = mpg, fill = hp) |>
      scale_fill_viridis_c(option = opt)
    gc <- gg_data(gg(
      ggplot2::ggplot(mt, ggplot2::aes(wt, mpg, fill = hp)) +
        ggplot2::geom_point() +
        ggplot2::scale_fill_viridis_c(option = opt)
    ))
    fc <- train_scales(pc)$fill$map(mt$hp)
    ends <- c(which.min(mt$hp), which.max(mt$hp))
    expect_identical(hex(fc[ends]), hex(gc$fill[ends]), info = opt)
    expect_lt(max_colour_diff(fc, gc$fill), 2)
  }
  # an ordered factor's default is ggplot2's viridis
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, color = factor(cyl, ordered = TRUE))
  expect_identical(
    hex(unname(train_scales(p)$color$colors)),
    hex(viridisLite::viridis(3))
  )
})

test_that("the ggplot2-named binned scales label right-closed classes", {
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_steps2(breaks = c(100, 200))
  sc <- train_scales(p)$color
  # the data extremes bound the outer classes unlabelled, as in ggplot2
  #
  expect_identical(sc$labels, c("\u2264 100", "(100, 200]", "> 200"))
  sl <- train_scales(
    p |> scale_color_steps2(breaks = c(100, 200), show.limits = TRUE)
  )$color
  expect_identical(sl$labels, c("[52, 100]", "(100, 200]", "(200, 335]"))
  # a value on a boundary falls in the class below, as ggplot2's cut(right = TRUE)
  expect_identical(sc$map(100), sc$map(60))
})

# --- size scales ----------------------------------------------------------------

test_that("scale_size_binned() matches ggplot2", {
  skip_if_not_installed("ggplot2")
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, size = hp) |>
    scale_size_binned(range = c(1, 6))
  sc <- train_scales(p)$size
  g <- gg_data(gg(
    ggplot2::ggplot(mt, ggplot2::aes(wt, mpg, size = hp)) +
      ggplot2::geom_point() +
      ggplot2::scale_size_binned(range = c(1, 6)),
    binned = "size"
  ))
  expect_equal(sc$map(mt$hp), g$size)
  expect_length(sc$legend_sizes, 6L)
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that("the default size scale and scale_size() match ggplot2", {
  skip_if_not_installed("ggplot2")
  base <- vplot(mt) |> mark_point(x = wt, y = mpg, size = hp)
  gbase <- ggplot2::ggplot(mt, ggplot2::aes(wt, mpg, size = hp)) +
    ggplot2::geom_point()
  expect_equal(train_scales(base)$size$map(mt$hp), gg_data(gg(gbase))$size)
  expect_equal(
    train_scales(base |> scale_size(range = c(2, 10)))$size$map(mt$hp),
    gg_data(gg(gbase + ggplot2::scale_size(range = c(2, 10))))$size
  )
})

test_that("a discrete size spreads its levels over ggplot2's default range", {
  skip_if_not_installed("ggplot2")
  d <- transform(mt, cyl = factor(cyl, ordered = TRUE))
  p <- vplot(d) |> mark_point(x = wt, y = mpg, size = cyl)
  g <- gg_data(gg(
    ggplot2::ggplot(d, ggplot2::aes(wt, mpg, size = cyl)) +
      ggplot2::geom_point()
  ))
  expect_equal(train_scales(p)$size$map(d$cyl), g$size)
})

test_that("scale_radius() matches ggplot2", {
  skip_if_not_installed("ggplot2")
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, size = hp) |>
    scale_radius()
  g <- gg_data(gg(
    ggplot2::ggplot(mt, ggplot2::aes(wt, mpg, size = hp)) +
      ggplot2::geom_point() +
      ggplot2::scale_radius()
  ))
  expect_equal(train_scales(p)$size$map(mt$hp), g$size)
})

# --- position transform shortcuts ----------------------------------------------

test_that("a continuous or date position scale reads a lone string as its title, as ggplot2", {
  p <- vplot(mt) |> mark_point(x = wt, y = mpg)
  q <- scale_y_continuous(p, "Miles per gallon")
  expect_identical(q@scales[[1]]@name, "Miles per gallon")
  expect_null(q@scales[[1]]@domain)
  q <- scale_x_log10(p, "Weight")
  expect_identical(q@scales[[1]]@name, "Weight")
  expect_identical(q@scales[[1]]@trans, "log10")
  d <- data.frame(day = as.Date("2020-01-01") + 0:9, y = 1:10)
  q <- vplot(d) |> mark_line(x = day, y = y) |> scale_x_date("Day")
  expect_identical(q@scales[[1]]@name, "Day")
  expect_null(q@scales[[1]]@domain)
  # with a name given too, the string is still read as limits, and refused
  expect_error(scale_y_continuous(p, "a", name = "b"), "limits")
  # a discrete scale's one string is its one level
  q <- vplot(mtcars) |> mark_bar(x = factor(cyl)) |> scale_x_discrete("4")
  expect_identical(q@scales[[1]]@domain, "4")
  expect_null(q@scales[[1]]@name)
})

test_that("a continuous colour scale reads a lone string as its legend title, as ggplot2", {
  p <- vplot(mt) |> mark_point(x = wt, y = mpg, colour = hp, fill = hp)
  title_of <- function(q) q@scales[[1]]@name
  q <- scale_colour_continuous(p, "Horsepower")
  expect_identical(title_of(q), "Horsepower")
  expect_null(q@scales[[1]]@palette)
  expect_no_error(vellum::as_vellum_scene(q))
  expect_identical(
    title_of(scale_fill_continuous(p, "Horsepower")),
    "Horsepower"
  )
  q <- scale_colour_gradient(p, "Horsepower")
  expect_identical(title_of(q), "Horsepower")
  expect_identical(
    q@scales[[1]]@palette,
    scale_colour_gradient(p)@scales[[1]]@palette
  )
  expect_identical(title_of(scale_fill_gradient2(p, "HP")), "HP")
  expect_identical(title_of(scale_colour_viridis_c(p, "HP")), "HP")
  expect_identical(title_of(scale_fill_distiller(p, "HP")), "HP")
  e <- scale_colour_continuous(p, expression(alpha))
  expect_identical(
    title_of(e),
    title_of(scale_colour_continuous(p, name = expression(alpha)))
  )
  # a palette name or colour given first stays one
  q <- scale_colour_continuous(p, "Batlow")
  expect_null(title_of(q))
  expect_identical(q@scales[[1]]@palette, "Batlow")
  expect_null(title_of(scale_colour_gradient(p, "red")))
  expect_null(title_of(scale_colour_viridis_c(p, "magma")))
  expect_null(title_of(scale_colour_distiller(p, "Spectral")))
  # with a name given too, the string stays the palette
  q <- scale_colour_continuous(p, "Batlow", name = "HP")
  expect_identical(title_of(q), "HP")
  # and so does one given by name
  q <- scale_colour_continuous(p, palette = "notapalette")
  expect_null(title_of(q))
  expect_identical(q@scales[[1]]@palette, "notapalette")
})

test_that("a gradient's colour typo is refused, not read as the title", {
  p <- vplot(mt) |> mark_point(x = wt, y = mpg, colour = hp, fill = hp)
  # with a second colour by position, the first is `low`
  expect_error(
    scale_colour_gradient(p, "notacolour", "red"),
    "`low` must be one colour"
  )
  expect_error(
    scale_fill_gradient2(p, "notacolour", "white", "red"),
    "`low` must be one colour"
  )
  q <- scale_colour_gradient(p, "red", "blue")
  expect_identical(q@scales[[1]]@palette, c("red", "blue"))
  expect_null(q@scales[[1]]@name)
  # a partial argument name names the argument, as R matches it
  expect_error(scale_colour_gradient(p, lo = "notacolour"), "`low`")
  expect_error(scale_fill_gradient(p, hi = "notacolour"), "`high`")
  # a title first, with named colours, is still the title
  q <- scale_colour_gradient(p, "HP", low = "red", high = "blue")
  expect_identical(q@scales[[1]]@name, "HP")
  expect_identical(q@scales[[1]]@palette, c("red", "blue"))
})

test_that("scale_x_log10() / scale_y_log10() match ggplot2", {
  skip_if_not_installed("ggplot2")
  p <- vplot(mt) |>
    mark_point(x = hp, y = disp) |>
    scale_x_log10() |>
    scale_y_log10()
  sc <- train_scales(p)
  g <- gg_data(gg(
    ggplot2::ggplot(mt, ggplot2::aes(hp, disp)) +
      ggplot2::geom_point() +
      ggplot2::scale_x_log10() +
      ggplot2::scale_y_log10()
  ))
  expect_equal(sc$x$map(mt$hp), g$x)
  expect_equal(sc$y$map(mt$disp), g$y)
})

test_that("scale_x_sqrt() / scale_y_sqrt() match ggplot2", {
  skip_if_not_installed("ggplot2")
  p <- vplot(mt) |>
    mark_point(x = hp, y = disp) |>
    scale_x_sqrt() |>
    scale_y_sqrt()
  sc <- train_scales(p)
  g <- gg_data(gg(
    ggplot2::ggplot(mt, ggplot2::aes(hp, disp)) +
      ggplot2::geom_point() +
      ggplot2::scale_x_sqrt() +
      ggplot2::scale_y_sqrt()
  ))
  expect_equal(sc$x$map(mt$hp), g$x)
  expect_equal(sc$y$map(mt$disp), g$y)
})

test_that("scale_x_reverse() / scale_y_reverse() flip the axis like ggplot2", {
  skip_if_not_installed("ggplot2")
  p <- vplot(mt) |>
    mark_point(x = hp, y = disp) |>
    scale_x_reverse(name = "HP") |>
    scale_y_reverse()
  sc <- train_scales(p)
  b <- ggplot2::ggplot_build(gg(
    ggplot2::ggplot(mt, ggplot2::aes(hp, disp)) +
      ggplot2::geom_point() +
      ggplot2::scale_x_reverse() +
      ggplot2::scale_y_reverse()
  ))
  gx <- b$layout$panel_params[[1]]$x$continuous_range
  # ggplot2 negates the data; vellumplot keeps it and flips the domain
  expect_equal(sc$x$domain, -gx)
  expect_gt(sc$y$domain[1], sc$y$domain[2])
  expect_identical(sc$x$name, "HP")
  expect_identical(
    train_scales(
      vplot(mt) |>
        mark_point(x = hp, y = disp) |>
        scale_x_continuous(transform = "reverse")
    )$x$domain,
    sc$x$domain
  )
})

# --- the older binned scales, aligned with ggplot2 ---------------------

test_that("scale_*_steps() matches ggplot2's breaks and colours", {
  skip_if_not_installed("ggplot2")
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_steps()
  sc <- train_scales(p)$color
  g <- gg_binned("colour", ggplot2::scale_colour_steps())
  expect_equal(sc$breaks, g$breaks)
  expect_identical(hex(sc$map(mt$hp)), hex(g$data$colour))
  pf <- vplot(mt) |>
    mark_point(x = wt, y = mpg, fill = hp) |>
    scale_fill_steps(low = "white", high = "darkred", n.breaks = 3)
  gf <- gg_binned(
    "fill",
    ggplot2::scale_fill_steps(low = "white", high = "darkred", n.breaks = 3)
  )
  expect_equal(train_scales(pf)$fill$breaks, gf$breaks)
  expect_lt(max_colour_diff(train_scales(pf)$fill$map(mt$hp), gf$data$fill), 10)
  expect_identical(scale_colour_steps, scale_color_steps)
})

test_that("scale_*_binned() bins like ggplot2 by default", {
  skip_if_not_installed("ggplot2")
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_binned(palette = c("#132B43", "#56B1F7"))
  sc <- train_scales(p)$color
  g <- gg_binned("colour", ggplot2::scale_colour_binned())
  expect_equal(sc$breaks, g$breaks)
  expect_identical(hex(sc$map(mt$hp)), hex(g$data$colour))
  expect_identical(sc$labels[1:2], c("\u2264 100", "(100, 150]"))
  # the classic classification styles are still there
  q <- train_scales(
    vplot(mt) |>
      mark_point(x = wt, y = mpg, fill = hp) |>
      scale_fill_binned(style = "quantile", n = 4)
  )$fill
  expect_equal(q$breaks, unname(stats::quantile(mt$hp, 0:4 / 4)))
  expect_match(q$labels[1], "^\\[")
})

test_that("scale_*_stepsn() takes the colours' positions in values", {
  skip_if_not_installed("ggplot2")
  cols <- c("#2166AC", "#F7F7F7", "#B2182B")
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_stepsn(colours = cols, values = c(0, 0.3, 1))
  sc <- train_scales(p)$color
  g <- gg_binned(
    "colour",
    ggplot2::scale_colour_stepsn(colours = cols, values = c(0, 0.3, 1))
  )
  expect_equal(sc$breaks, g$breaks)
  expect_lt(max_colour_diff(sc$map(mt$hp), g$data$colour), 6)
  even <- train_scales(
    vplot(mt) |>
      mark_point(x = wt, y = mpg, fill = hp) |>
      scale_fill_stepsn(colours = cols)
  )$fill
  expect_false(identical(even$colors, sc$colors))
  expect_error(
    vplot(mt) |> scale_fill_stepsn(colours = cols, values = c(0, 1)),
    "values"
  )
  expect_error(
    vplot(mt) |> scale_color_stepsn(colours = cols, values = c(0, 0.8, 0.5)),
    "values"
  )
})

test_that("manual size and alpha scales refuse a numeric variable", {
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, size = cyl) |>
    scale_size_manual(values = c(1, 2, 3))
  expect_error(train_scales(p), "Continuous values supplied to a discrete")
  pa <- vplot(mt) |>
    mark_point(x = wt, y = mpg, alpha = cyl) |>
    scale_alpha_manual(values = c(0.2, 0.5, 1))
  expect_error(train_scales(pa), "Continuous values supplied to a discrete")
  if (rlang::is_installed("ggplot2")) {
    expect_error(
      ggplot2::layer_data(gg(
        ggplot2::ggplot(mt, ggplot2::aes(wt, mpg, size = cyl)) +
          ggplot2::geom_point() +
          ggplot2::scale_size_manual(values = c(1, 2, 3))
      )),
      "Continuous value"
    )
  }
  # a factor is what they are for
  ok <- vplot(mt) |>
    mark_point(x = wt, y = mpg, size = fcyl) |>
    scale_size_manual(values = c(1, 2, 3))
  expect_identical(train_scales(ok)$size$legend_sizes, c(1, 2, 3))
})

# ggplot2 looks default scales and guides named by a string up by name along
# the search path, where vellumplot's constructors of the same name mask its
# own. Those constructors hand a call from ggplot2 back to ggplot2.

test_that("ggplot2 plots build with vellumplot's constructors in scope", {
  skip_if_not_installed("ggplot2")
  # The test environment sees vellumplot's exports, as a session with both
  # packages attached does, so ggplot2's lookup finds them here too.
  build <- function(p) {
    grDevices::pdf(NULL)
    on.exit(grDevices::dev.off())
    expect_no_error(ggplot2::ggplot_build(p))
    expect_no_error(ggplot2::ggplotGrob(p))
  }
  gg <- ggplot2::ggplot
  aes <- ggplot2::aes
  build(
    gg(mtcars, aes(wt, mpg, colour = factor(cyl))) +
      ggplot2::geom_point() +
      ggplot2::guides(colour = "legend")
  )
  build(
    gg(mtcars, aes(wt, mpg, colour = hp)) +
      ggplot2::geom_point() +
      ggplot2::scale_colour_continuous(guide = "colourbar")
  )
  build(
    gg(mtcars, aes(wt, mpg, size = qsec, alpha = disp, shape = factor(am))) +
      ggplot2::geom_point()
  )
  build(
    gg(mtcars, aes(factor(cyl), fill = factor(gear))) +
      ggplot2::geom_bar() +
      ggplot2::guides(x = "axis", fill = "none")
  )
  d <- data.frame(
    t = as.Date("2020-01-01") + 0:9,
    v = 1:10,
    o = factor(letters[1:10], ordered = TRUE)
  )
  build(
    gg(d, aes(t, v, colour = o, linewidth = v, group = 1)) +
      ggplot2::geom_line()
  )
  # the default scale is ggplot2's own
  b <- ggplot2::ggplot_build(gg(mtcars, aes(wt, mpg)) + ggplot2::geom_point())
  expect_s3_class(b$layout$panel_scales_x[[1]], "ScaleContinuousPosition")
})

test_that("every constructor ggplot2 can look up by name defers to ggplot2", {
  skip_if_not_installed("ggplot2")
  ns <- getNamespaceExports("vellumplot")
  clash <- intersect(ns, getNamespaceExports("ggplot2"))
  reachable <- c(
    grep(
      "^scale_(x|y|colou?r|fill|alpha|size|shape|linetype|linewidth)_(continuous|discrete|ordinal|date|datetime|time|identity|binned)$",
      clash,
      value = TRUE
    ),
    grep("^guide_", clash, value = TRUE)
  )
  expect_gt(length(reachable), 40L)
  # ggplot2's time scales need hms
  if (!rlang::is_installed("hms")) {
    reachable <- grep("_time$", reachable, value = TRUE, invert = TRUE)
  }
  # call each one from a frame inside ggplot2's namespace, as ggplot2 does
  from_ggplot2 <- new.env(parent = asNamespace("ggplot2"))
  for (nm in reachable) {
    f <- getExportedValue("vellumplot", nm)
    # (ggplot2's discrete size / alpha scales warn about themselves)
    res <- suppressWarnings(eval(quote(f()), list(f = f), from_ggplot2))
    expect_true(inherits(res, "ggproto"), info = nm)
  }
  # called by anyone else, a vellumplot constructor is unchanged
  expect_error(scale_x_continuous(), "plot")
  expect_identical(guide_none(), "none")
  expect_identical(guide_legend()$kind, "legend")
})
