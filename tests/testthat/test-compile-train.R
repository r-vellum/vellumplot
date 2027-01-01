# Date/time position scales: Date/POSIXct axes work by class detection; the
# scale_*_date/datetime/time constructors add configurable breaks/labels.

test_that("a Date column gets a date axis with no scale declared", {
  df <- data.frame(
    day = as.Date("2020-01-01") + seq(0, 364, by = 7),
    y = seq_len(53)
  )
  b <- vellumplot:::.build_panels(vplot(df) |> mark_line(x = day, y = y))
  # labels are formatted dates, not raw numbers: a year of data reads by
  # month, as pretty() and ggplot2 label it
  expect_true(any(grepl("Jan", b$scales$x$labels)))
  expect_length(b$scales$x$breaks, length(b$scales$x$labels))
})

test_that("scale_x_date() honours date_breaks and date_labels", {
  df <- data.frame(
    day = as.Date("2020-01-01") + seq(0, 364, by = 7),
    y = seq_len(53)
  )
  p <- vplot(df) |>
    mark_line(x = day, y = y) |>
    scale_x_date(date_breaks = "3 months", date_labels = "%b %Y")
  b <- vellumplot:::.build_panels(p)
  # stepped from the start of the padded range, as ggplot2's breaks_width()
  expect_equal(
    b$scales$x$labels,
    c("Mar 2020", "Jun 2020", "Sep 2020", "Dec 2020")
  )
})

test_that("scale_x_datetime() formats POSIXct labels", {
  df <- data.frame(
    t = as.POSIXct("2020-01-01", tz = "UTC") +
      seq(0, 3600 * 24 * 10, by = 3600 * 24),
    y = seq_len(11)
  )
  p <- vplot(df) |>
    mark_line(x = t, y = y) |>
    scale_x_datetime(date_labels = "%d %b")
  b <- vellumplot:::.build_panels(p)
  expect_true(all(grepl("Jan", b$scales$x$labels)))
})

test_that("date scales render", {
  df <- data.frame(day = as.Date("2020-01-01") + 0:364, y = seq_len(365))
  expect_renders(
    vplot(df) |>
      mark_line(x = day, y = y) |>
      scale_x_date(date_breaks = "2 months")
  )
})

test_that("date breaks span the limits, not just the data", {
  df <- data.frame(
    day = seq(as.Date("2020-03-01"), as.Date("2020-03-31"), by = "day"),
    y = 1:31
  )
  p <- vplot(df) |>
    mark_line(x = day, y = y) |>
    scale_x_date(limits = as.Date(c("2019-01-01", "2022-12-31")))
  b <- .build_panels(p)
  br <- as.Date(b$scales$x$breaks)
  # yearly ticks across the whole limits window, not weekly ticks in March 2020
  expect_gte(length(br), 3)
  expect_lte(length(br), 10)
  expect_lt(min(br), as.Date("2020-01-01"))
  expect_gt(max(br), as.Date("2021-01-01"))
})

test_that("an all-NA Date column renders a bare axis", {
  df <- data.frame(day = as.Date(c(NA, NA)), y = 1:2)
  p <- vplot(df) |> mark_point(x = day, y = y)
  # The rows have no x, so they are removed with the missing-rows warning.
  expect_warning(b <- .build_panels(p), "Removed 2 rows")
  expect_length(b$scales$x$breaks, 0)
  expect_length(b$scales$x$labels, 0)
  f <- withr::local_tempfile(fileext = ".png")
  expect_warning(render_plot(p, f), "Removed 2 rows")
  expect_true(file.exists(f))
})

# Date axes choose their breaks by the available width, so the labels do not
# overlap, and label them as pretty() / ggplot2 do.

.xlab <- function(p) vellumplot:::.build_panels(p)$scales$x$labels

ten_years <- data.frame(
  date = seq(as.Date("2000-01-01"), as.Date("2009-12-31"), length.out = 60),
  v = 1:60
)

test_that("a multi-year axis labels years, not full dates", {
  lab <- .xlab(vplot(ten_years) |> mark_line(x = date, y = v))
  expect_true(all(grepl("^[0-9]{4}$", lab)))
  expect_gte(length(lab), 3L)
})

test_that("fewer breaks on a narrower plot; sparser never denser", {
  # long labels force thinning; the estimate is generous on either platform
  p <- function(w) {
    vplot(ten_years, width = w) |>
      mark_line(x = date, y = v) |>
      scale_x_date(date_labels = "%d %B %Y")
  }
  wide <- .xlab(p(12))
  narrow <- .xlab(p(2.5))
  expect_lt(length(narrow), length(wide))
  expect_gte(length(narrow), 1L)
  # the plot's width is shared among facet columns
  d2 <- rbind(transform(ten_years, g = "a"), transform(ten_years, g = "b"))
  one <- .xlab(
    vplot(d2, width = 6) |>
      mark_line(x = date, y = v) |>
      scale_x_date(date_labels = "%d %B %Y")
  )
  two <- .xlab(
    vplot(d2, width = 6) |>
      mark_line(x = date, y = v) |>
      facet_wrap(~g) |>
      scale_x_date(date_labels = "%d %B %Y")
  )
  expect_lte(length(two), length(one))
})

test_that("the label fit compares tick spacing with measured label width", {
  spec <- vplot(ten_years, width = 4) |> mark_line(x = date, y = v)
  fit <- vellumplot:::.axis_label_fit(spec, "x")
  # two ticks a whole panel apart always fit; ten wide labels in a few mm not
  expect_true(fit(c(0, 10), c("a", "b"), c(0, 10)))
  expect_false(fit(0:9, rep("a very long label", 10), c(0, 9)))
  # polar coordinates are not thinned
  expect_null(vellumplot:::.axis_label_fit(coord_polar(spec), "x"))
})

test_that("explicit date_breaks and breaks are kept as given", {
  p <- vplot(ten_years, width = 2) |>
    mark_line(x = date, y = v) |>
    scale_x_date(date_breaks = "1 year", date_labels = "%Y")
  # 2000 to 2010, the last in the padding after the data
  expect_length(.xlab(p), 11L)
})

test_that("under coord_flip() the date axis is fitted vertically", {
  # (padded, the axis spans 1 January to 30 June)
  m <- data.frame(
    date = seq(as.Date("2024-01-09"), as.Date("2024-06-22"), by = "day")
  )
  m$v <- seq_len(nrow(m))
  lab <- .xlab(vplot(m) |> mark_line(x = date, y = v) |> coord_flip())
  expect_equal(lab, c("Jan", "Feb", "Mar", "Apr", "May", "Jun"))
})

# The date-break fit reads the axis guide's angle and n.dodge and
# estimates the panel as the layout sizes it, legends included.
# Assertions are on the chosen breaks, with margins wide enough for the text
# metrics to differ between platforms.

.xlabels <- function(p) vellumplot:::.build_panels(p)$scales$x$labels

# (padded, the axis spans 00:00 to 16:30)
hr <- data.frame(
  t = seq(
    as.POSIXct("2024-03-01 00:45", tz = "UTC"),
    by = "10 min",
    length.out = 91
  ),
  v = cos(seq_len(91) / 8)
)
hours <- function(width = 2.22) {
  vplot(hr, width = width, height = 2.22) |> mark_line(x = t, y = v)
}

test_that("rotated and dodged labels allow denser date breaks", {
  three_hourly <- c("00:00", "03:00", "06:00", "09:00", "12:00", "15:00")
  # horizontal: "00:00" labels 3 hours apart do not fit 2.2 inches
  expect_lt(length(.xlabels(hours())), 6L)
  # rotated, they need only their line height
  expect_identical(
    .xlabels(hours() |> guides(x = guide_axis(angle = 90))),
    three_hourly
  )
  # at 45 degrees they need their line height times sqrt(2); a little wider
  # so the margin covers platform text metrics, horizontal still too narrow
  expect_lt(length(.xlabels(hours(2.42))), 6L)
  expect_identical(
    .xlabels(hours(2.42) |> guides(x = guide_axis(angle = 45))),
    three_hourly
  )
  # staggered over two rows, neighbours in a row are two breaks apart
  expect_identical(
    .xlabels(hours() |> guides(x = guide_axis(n.dodge = 2))),
    three_hourly
  )
})

test_that("a wide legend narrows the panel the date labels must fit", {
  m <- data.frame(
    d = seq(as.Date("2024-01-09"), as.Date("2024-06-22"), by = "day")
  )
  m$v <- sin(seq_len(nrow(m)) / 9)
  m$g <- rep(c("a rather long legend label", "b"), length.out = nrow(m))
  p <- vplot(m, width = 4, height = 2.5) |> mark_line(x = d, y = v)
  expect_length(.xlabels(p), 6L) # monthly
  # the legend leaves about an inch of panel: monthly labels would collide
  expect_lt(length(.xlabels(p |> mark_line(x = d, y = v, color = g))), 6L)
  # ... unless the legend goes below
  expect_length(
    .xlabels(
      p |>
        mark_line(x = d, y = v, color = g) |>
        theme(legend.position = "bottom")
    ),
    6L
  )
})

test_that("date breaks are fitted to the composition cell a plot is drawn in", {
  d <- data.frame(t = as.Date("2020-01-01") + 0:730, y = sin(0:730 / 20))
  years <- function(s) {
    tx <- drawn_text(s)$label
    sort(unique(tx[grepl("^20[0-9]{2}", tx)]))
  }
  alone <- years(layout_scene(
    vplot(d, width = 2, height = 2) |> mark_line(x = t, y = y)
  ))
  expect_identical(alone, c("2020", "2021", "2022"))
  # each cell of a 6 inch row of three is about 2 inches wide, whatever the
  # size of the plot it holds
  p <- vplot(d) |> mark_line(x = t, y = y)
  expect_identical(
    years(layout_scene(hconcat(p, p, p, width = 6, height = 2))),
    alone
  )
  # and so in a nested row
  expect_identical(
    years(layout_scene(
      vconcat(hconcat(p, p, p), p |> theme_void(), width = 6, height = 4)
    )),
    alone
  )
})

test_that("label clearance follows the rotation", {
  clr <- vellumplot:::.label_clearance_mm
  expect_equal(clr(10, 3, 0, TRUE), 11)
  expect_equal(clr(10, 3, 90, TRUE), 4)
  expect_equal(clr(10, 3, 45, TRUE), 4 * sqrt(2))
  # a vertical axis: horizontal text needs its height, rotated its width
  expect_equal(clr(10, 3, 0, FALSE), 4)
  expect_equal(clr(10, 3, 90, FALSE), 11)
})

test_that("a date axis keeps two labels when no breaks fit", {
  d <- data.frame(
    d = rep(
      seq(as.Date("2000-01-01"), as.Date("2019-12-31"), length.out = 80),
      2
    ),
    g = rep(c("a long legend label", "b"), each = 80)
  )
  d$v <- sin(seq_len(160) / 7) + rep(c(0, 2), each = 80)
  p <- vplot(d, width = 3, height = 2.5) |> mark_line(x = d, y = v, color = g)
  lab <- .xlabels(p)
  expect_gte(length(lab), 2L)
  expect_identical(lab[1], "2000")
  # the fallback directly: a fit that never passes keeps the first and last
  rng <- as.numeric(as.Date(c("2000-01-01", "2019-12-31")))
  out <- vellumplot:::.pretty_time_breaks(
    rng,
    as.Date("2000-01-01"),
    rng,
    fit = function(...) FALSE
  )
  expect_identical(out$labels, c("2000", "2010"))
  # without a fit the densest breaks stay
  one <- vellumplot:::.pretty_time_breaks(rng, as.Date("2000-01-01"), rng)
  expect_identical(one$labels, c("2000", "2005", "2010", "2015"))
})

test_that("each neighbour pair needs only its mean label width", {
  wmm <- function(l) {
    vellum::vl_convert(vellum::vl_grob_width(vellumplot:::.txt(l, 8.8)), "mm")
  }
  labs <- c("i", "WWWWWW", "i")
  wn <- wmm("i")
  ww <- wmm("WWWWWW")
  gap <- vellumplot:::.LABEL_GAP_MM
  fits <- function(len, ...) {
    vellumplot:::.labels_fit(
      0:2,
      labs,
      c(0, 2),
      len,
      element_text(size = 8.8),
      0,
      TRUE,
      ...
    )
  }
  # neighbours one unit apart: a pair needs (wn + ww) / 2 + gap, not ww + gap
  pair <- (wn + ww) / 2 + gap
  expect_lt(pair + 0.5, ww + gap) # the widest-label rule would refuse this
  expect_true(fits(2 * (pair + 0.25)))
  expect_false(fits(2 * (pair - 0.25)))
  # order does not matter
  expect_true(vellumplot:::.labels_fit(
    c(2, 0, 1),
    labs[c(3, 1, 2)],
    c(0, 2),
    2 * (pair + 0.25),
    element_text(size = 8.8),
    0,
    TRUE
  ))
  # dodged over two rows, the narrow labels are the row neighbours
  expect_true(fits(2 * (wn + gap) / 2 + 0.5, n_dodge = 2L))
  # one label per row: nothing to collide
  expect_true(fits(0.1, n_dodge = 3L))
})

test_that("a sparser date candidate keeps its denser neighbour's short labels", {
  rng <- as.numeric(as.Date(c("2022-12-20", "2023-07-15")))
  proto <- as.Date("2023-01-01")
  # pretty(x, 2) labels its six-monthly breaks "2023-01 2023-07"; they are
  # breaks of the three-monthly "Jan Apr Jul" too, so they read "Jan Jul"
  never <- vellumplot:::.pretty_time_breaks(
    rng,
    proto,
    rng,
    fit = function(...) FALSE
  )
  expect_identical(never$labels, c("Jan", "Jul"))
  seen <- list()
  sparse <- vellumplot:::.pretty_time_breaks(
    rng,
    proto,
    rng,
    fit = function(b, l, d) {
      seen[[length(seen) + 1L]] <<- l
      length(b) < 3L
    }
  )
  expect_identical(sparse$labels, c("Jan", "Jul"))
  # the short labels are tried first; pretty()'s own are not needed
  expect_false(any(vapply(seen, function(l) "2023-01" %in% l, TRUE)))
  # a candidate whose own labels are shorter keeps them ("2023 2024", not the
  # six-monthly "2023-01 2024-01")
  rng2 <- as.numeric(as.Date(c("2022-12-20", "2024-01-15")))
  yrs <- vellumplot:::.pretty_time_breaks(
    rng2,
    proto,
    rng2,
    fit = function(b, l, d) length(b) < 3L
  )
  expect_identical(yrs$labels, c("2023", "2024"))
  # labels that would repeat ("Jan Jul Jan") are not used
  rng3 <- as.numeric(as.Date(c("2022-12-20", "2024-01-15")))
  out3 <- vellumplot:::.pretty_time_breaks(
    rng3,
    proto,
    rng3,
    fit = function(b, l, d) length(b) <= 3L
  )
  expect_false(anyDuplicated(out3$labels) > 0)
})

test_that("date breaks that fit but for the end pair of neighbouring panels compete by the labels drawn", {
  rng <- as.numeric(as.Date(c("2000-01-01", "2000-03-02")))
  proto <- as.Date("2000-01-01")
  # Each candidate of more than three breaks fits its panel but loses its
  # last label to the next panel's first (`drawn` of them are drawn); one
  # of at most three fits whole.
  pick <- function(drawn) {
    vellumplot:::.pretty_time_breaks(
      rng,
      proto,
      rng,
      fit = function(b, l, d) {
        if (length(b) <= 3L) {
          TRUE
        } else {
          structure(FALSE, within = TRUE, drawn = drawn(b))
        }
      }
    )
  }
  # a denser set drawing more labels, less its last, is kept
  dense <- pick(function(b) length(b) - 1L)
  expect_gt(length(dense$breaks) - 1L, 3L)
  # one drawing as many as the set that fits whole gives way to it
  tie <- pick(function(b) 3L)
  expect_lte(length(tie$breaks), 3L)
  expect_null(attr(tie, "drawn"))
  expect_null(attr(dense, "drawn"))
  # with no set fitting whole, the densest that fits but for its end pair
  # is kept
  first <- NULL
  out <- vellumplot:::.pretty_time_breaks(
    rng,
    proto,
    rng,
    fit = function(b, l, d) {
      first <<- first %||% l
      structure(FALSE, within = TRUE, drawn = length(b) - 1L)
    }
  )
  expect_identical(out$labels, first)
  # with no set fitting even its panel, the first and last breaks are kept
  none <- vellumplot:::.pretty_time_breaks(
    rng,
    proto,
    rng,
    fit = function(...) FALSE
  )
  expect_length(none$breaks, 2L)
})

test_that("a narrow date axis draws the short sparse labels", {
  d <- data.frame(x = seq(as.Date("2022-12-20"), as.Date("2023-07-15"), "day"))
  d$y <- seq_len(nrow(d))
  p <- vplot(d, width = 1, height = 2) |> mark_line(x = x, y = y)
  expect_identical(.xlabels(p), c("Jan", "Jul"))
})

# Discrete legend scales drop unused factor levels by default, as ggplot2 does,
# and `drop = FALSE` keeps them.

.legend_levels <- function(p, aes = "color") {
  vellumplot:::.build_panels(p)$scales[[aes]]$levels
}
.legend_colours <- function(p, aes = "color") {
  s <- vellumplot:::.build_panels(p)$scales[[aes]]
  stats::setNames(s$colors, s$levels)
}

d <- data.frame(
  x = 1:4,
  y = 1:4,
  g = factor(c("a", "c", "a", "c"), levels = c("a", "b", "c", "d")),
  f = c("p", "p", "q", "q")
)

test_that("unused factor levels get no legend key", {
  p <- vplot(d) |> mark_point(x = x, y = y, color = g)
  expect_equal(.legend_levels(p), c("a", "c"))
  expect_equal(
    .legend_levels(vplot(d) |> mark_bar(x = x, y = y, fill = g), "fill"),
    c("a", "c")
  )
  expect_equal(
    .legend_levels(vplot(d) |> mark_point(x = x, y = y, shape = g), "shape"),
    c("a", "c")
  )
})

test_that("colours go to the remaining levels, as in ggplot2", {
  # ggplot2's hue palette for two levels
  p <- vplot(d) |> mark_point(x = x, y = y, color = g) |> scale_color_hue()
  expect_equal(unname(.legend_colours(p)), c("#F8766D", "#00BFC4"))
  # the default palette: the first two colours, not the 1st and 3rd of four
  all4 <- .legend_colours(
    vplot(d) |>
      mark_point(x = x, y = y, color = g) |>
      scale_color_discrete(drop = FALSE)
  )
  two <- .legend_colours(vplot(d) |> mark_point(x = x, y = y, color = g))
  expect_equal(unname(two), unname(all4[1:2]))
})

test_that("a named manual palette draws unmatched and NA levels in na.value", {
  d <- data.frame(x = 1:4, y = 1:4, g = c("a", "b", "c", NA))
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = g) |>
    scale_color_manual(values = c(a = "red", b = "blue"), na.value = "black")
  sc <- train_scales(p)$color
  expect_identical(sc$map(d$g), c("red", "blue", "black", "black"))
  expect_false("c" %in% sc$levels)
  # a level named with an NA colour is drawn in na.value too
  p <- vplot(d) |>
    mark_point(x = x, y = y, fill = g) |>
    scale_fill_manual(
      values = c(a = "red", b = NA, c = "green"),
      na.value = "orange"
    )
  expect_identical(
    train_scales(p)$fill$map(d$g),
    c("red", "orange", "green", "orange")
  )
})

test_that("a named manual palette keeps only the levels it names in the legend", {
  d <- data.frame(x = 1:4, y = 1:4, g = c("a", "b", "c", NA))
  manual <- list(
    color = function(p) {
      scale_color_manual(p, values = c(b = "blue", a = "red"))
    },
    fill = function(p) scale_fill_manual(p, values = c(b = "blue", a = "red")),
    shape = function(p) scale_shape_manual(p, values = c(b = 2, a = 1)),
    linetype = function(p) {
      scale_linetype_manual(p, values = c(b = "dashed", a = "dotted"))
    },
    size = function(p) scale_size_manual(p, values = c(b = 4, a = 2)),
    alpha = function(p) scale_alpha_manual(p, values = c(b = 0.4, a = 0.2))
  )
  for (aes in names(manual)) {
    # a point does not draw a line type; a line does
    mark <- if (identical(aes, "linetype")) mark_line else mark_point
    p <- vplot(d) |>
      mark(x = x, y = y, !!rlang::sym(aes) := g) |>
      manual[[aes]]()
    sc <- suppressWarnings(train_scales(p))[[aes]]
    # in the data's order, as ggplot2's limits are; c has no legend key
    expect_identical(sc$levels, c("a", "b"), info = aes)
  }
  # an NA key stays when the data has NA, as in ggplot2; c is drawn in
  # na.value
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = g) |>
    scale_color_manual(values = c(a = "red", b = "blue"), na.value = "black")
  sc <- train_scales(p)$color
  expect_true(sc$na)
  expect_identical(sc$map(d$g), c("red", "blue", "black", "black"))
  expect_identical(sc$colors, c("red", "blue"))
  # explicit limits and breaks still win
  lim <- p |>
    scale_color_manual(values = c(a = "red", b = "blue"), limits = c("c", "a"))
  expect_identical(train_scales(lim)$color$levels, c("c", "a"))
  brk <- p |>
    scale_color_manual(values = c(a = "red", b = "blue"), breaks = "b")
  expect_identical(train_scales(brk)$color$levels, "b")
  # an unnamed palette keeps every level
  plain <- p |> scale_color_manual(values = c("red", "blue", "green"))
  expect_identical(train_scales(plain)$color$levels, c("a", "b", "c"))
  # a palette that names only some values is a named one: its unnamed
  # values go unused, as in ggplot2
  partly <- p |> scale_color_manual(values = c(b = "blue", "red", "green"))
  sc <- train_scales(partly)$color
  expect_identical(sc$levels, "b")
  expect_true(sc$na)
  expect_identical(sc$map(d$g), c("grey50", "blue", "grey50", "grey50"))
  shaped <- vplot(d) |>
    mark_point(x = x, y = y, shape = g) |>
    scale_shape_manual(values = c(c = 1, 16, 17))
  expect_identical(train_scales(shaped)$shape$levels, "c")
  # names the data never uses: no legend keys, and ggplot2's warning unless
  # the data has missing values (whose NA key ggplot2's limits keep)
  none <- p |> scale_color_manual(values = c(u = "red", v = "blue"))
  sc <- expect_no_warning(train_scales(none))$color
  expect_identical(sc$levels, character(0))
  complete <- vplot(d[1:3, ]) |>
    mark_point(x = x, y = y, color = g) |>
    scale_color_manual(values = c(u = "red", v = "blue"))
  expect_warning(
    train_scales(complete),
    class = "vellumplot_manual_no_shared_levels"
  )
})

test_that("a level with no line type, size or opacity draws no mark", {
  d <- data.frame(
    x = c(1:3, 1:3),
    y = c(1:3, 2:4),
    g = rep(c("a", "b", "c"), 2)
  )
  draws <- function(p) {
    expect_no_error(suppressWarnings(
      vellum::vl_scene_svg(vellum::as_vellum_scene(p))
    ))
  }
  # a partly named palette leaves a and c without a line type
  lt <- vplot(d) |>
    mark_line(x = x, y = y, linetype = g) |>
    scale_linetype_manual(values = c(b = "dashed", "solid", "dotted"))
  draws(lt)
  expect_identical(
    train_scales(lt)$linetype$map(c("a", "b", NA)),
    c("blank", "dashed", "blank")
  )
  # missing values in the data, with the default scale or na.value = NA
  na <- transform(d, g = c("a", "b", NA, "a", "b", NA))
  draws(vplot(na) |> mark_line(x = x, y = y, linetype = g))
  draws(
    vplot(na) |>
      mark_line(x = x, y = y, linetype = g) |>
      scale_linetype_manual(values = c("solid", "dashed"), na.value = NA)
  )
  # limits naming levels the palette gives no size: no point, and an empty
  # legend key
  sized <- vplot(d) |>
    mark_point(x = x, y = y, size = g) |>
    scale_size_manual(values = c(b = 5, 1, 2), limits = c("a", "b", "c"))
  draws(sized)
  sc <- train_scales(sized)$size
  expect_identical(sc$levels, c("a", "b", "c"))
  expect_true(is.na(sc$map("a")))
  faded <- vplot(d) |>
    mark_point(x = x, y = y, alpha = g) |>
    scale_alpha_manual(values = c(b = 0.5, 1), limits = c("a", "b", "c"))
  draws(faded)
  # the point with no size has an empty key; the point with no opacity is
  # drawn opaque, and so is its key
  expect_identical(sc$legend_sizes[c(1, 3)], c(0, 0))
  expect_identical(train_scales(faded)$alpha$legend_alphas, c(1, 0.5, 1))
})

test_that("drop = FALSE keeps every level; limits win", {
  for (p in list(
    vplot(d) |>
      mark_point(x = x, y = y, color = g) |>
      scale_color_discrete(drop = FALSE),
    vplot(d) |>
      mark_point(x = x, y = y, color = g) |>
      scale_color_manual(
        values = c("red", "blue", "green", "black"),
        drop = FALSE
      ),
    vplot(d) |>
      mark_point(x = x, y = y, color = g) |>
      scale_color_viridis_d(drop = FALSE)
  )) {
    expect_equal(.legend_levels(p), c("a", "b", "c", "d"))
  }
  p <- vplot(d) |>
    mark_point(x = x, y = y, shape = g) |>
    scale_shape(drop = FALSE)
  expect_equal(.legend_levels(p, "shape"), c("a", "b", "c", "d"))
  # explicit limits decide the levels
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = g) |>
    scale_color_manual(
      values = c("red", "blue", "green"),
      limits = c("a", "b", "c")
    )
  expect_equal(.legend_levels(p), c("a", "b", "c"))
  expect_error(scale_color_discrete(vplot(d), drop = NA), "drop")
})

test_that("a level used in only some facet panels stays", {
  d2 <- d
  d2$g <- factor(c("b", "c", "a", "a"), levels = c("a", "b", "c", "d"))
  p <- vplot(d2) |> mark_point(x = x, y = y, color = g) |> facet_wrap(~f)
  expect_equal(.legend_levels(p), c("a", "b", "c"))
})

test_that("the discrete size and alpha scales take drop =", {
  sz <- function(p) vellumplot:::.build_panels(p)$scales$size
  al <- function(p) vellumplot:::.build_panels(p)$scales$alpha
  ps <- vplot(d) |> mark_point(x = x, y = y, size = g)
  pa <- vplot(d) |> mark_point(x = x, y = y, alpha = g)
  expect_equal(suppressWarnings(sz(ps))$levels, c("a", "c"))
  expect_equal(suppressWarnings(al(pa))$levels, c("a", "c"))
  keep <- c("a", "b", "c", "d")
  for (f in list(scale_size_discrete, scale_size_ordinal)) {
    s <- suppressWarnings(sz(f(ps, drop = FALSE)))
    expect_equal(s$levels, keep)
    expect_length(s$legend_sizes, 4)
    expect_equal(suppressWarnings(sz(f(ps)))$levels, c("a", "c"))
  }
  s <- sz(scale_size_manual(ps, values = 1:4, drop = FALSE))
  expect_equal(s$levels, keep)
  for (f in list(scale_alpha_discrete, scale_alpha_ordinal)) {
    s <- suppressWarnings(al(f(pa, drop = FALSE)))
    expect_equal(s$levels, keep)
    expect_length(s$legend_alphas, 4)
  }
  s <- al(scale_alpha_manual(pa, values = c(0.2, 0.4, 0.6, 0.8), drop = FALSE))
  expect_equal(s$levels, keep)
  expect_error(scale_size_discrete(ps, drop = NA), "drop")
})

# Secondary axes (sec_axis()/dup_axis()): a second set of ticks/labels on the
# opposite edge, a 1:1 monotonic transform of the primary axis. v1 scope:
# continuous position scales, default Cartesian coords, shared facet scales.

# --- constructors -----------------------------------------------------------

test_that("sec_axis()/dup_axis() build a SecAxisSpec and attach via sec.axis", {
  s <- sec_axis(~ . * 2, name = "twice")
  expect_true(S7::S7_inherits(s, vellumplot:::SecAxisSpec))
  expect_false(s@dup)
  expect_true(dup_axis()@dup)

  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(sec.axis = s)
  xs <- Filter(function(sc) sc@aesthetic == "x", p@scales)[[1]]
  expect_true(S7::S7_inherits(xs@sec_axis, vellumplot:::SecAxisSpec))
})

test_that(".as_sec_fun accepts a formula, function, or transform object; rejects junk", {
  expect_type(vellumplot:::.as_sec_fun(~ . * 3), "closure")
  expect_type(vellumplot:::.as_sec_fun(function(x) x + 1), "closure")
  expect_type(vellumplot:::.as_sec_fun(scales::transform_log10()), "closure")
  expect_error(vellumplot:::.as_sec_fun("nope"), "formula")
})

test_that(".check_sec_axis rejects a non-SecAxisSpec sec.axis", {
  expect_error(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      scale_x_continuous(sec.axis = "oops"),
    "sec_axis"
  )
})

# --- training: the correctness core -----------------------------------------

test_that("sec_axis(~ . * 2) places doubled labels at primary-native positions", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(sec.axis = sec_axis(~ . * 2, name = "double"))
  sec <- train_scales(p)$x$sec
  expect_false(is.null(sec))
  expect_equal(sec$name, "double")
  # each label is twice the wt value at its native break position
  expect_equal(as.numeric(sec$labels), 2 * sec$breaks)
})

test_that("dup_axis() reuses the primary breaks and labels exactly", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_y_continuous(sec.axis = dup_axis())
  ty <- train_scales(p)$y
  expect_identical(ty$sec$breaks, ty$breaks)
  expect_identical(ty$sec$labels, ty$labels)
})

test_that("dup_axis() repeats the primary axis title, as ggplot2's derive()", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  sec_name <- function(p) train_scales(p)$y$sec$name
  # the mapped expression, a scale name, labs() and an axis guide's title
  expect_identical(
    sec_name(base |> scale_y_continuous(sec.axis = dup_axis())),
    "mpg"
  )
  expect_identical(
    sec_name(
      base |> scale_y_continuous(name = "MPG", sec.axis = dup_axis(~ . * 2))
    ),
    "MPG"
  )
  expect_identical(
    sec_name(
      base |> scale_y_continuous(sec.axis = dup_axis()) |> labs(y = "Foo")
    ),
    "Foo"
  )
  expect_identical(
    sec_name(
      base |>
        scale_y_continuous(sec.axis = dup_axis()) |>
        guides(y = guide_axis(title = "G"))
    ),
    "G"
  )
  # sec_axis() takes it when asked; `name = NULL` and the default sec_axis()
  # draw none
  expect_identical(
    sec_name(
      base |> scale_y_continuous(sec.axis = sec_axis(~., name = derive()))
    ),
    "mpg"
  )
  expect_null(sec_name(
    base |> scale_y_continuous(sec.axis = dup_axis(name = NULL))
  ))
  expect_null(sec_name(
    base |> scale_y_continuous(sec.axis = sec_axis(~ . * 2))
  ))
  # the secondary guide's own title wins over the derived one
  expect_identical(
    sec_name(
      base |>
        scale_y_continuous(sec.axis = dup_axis()) |>
        guides(y.sec = guide_axis(title = "S"))
    ),
    "S"
  )
  # a duplicate asked for by guides(y.sec = ) alone has no title, as in ggplot2
  expect_null(sec_name(base |> guides(y.sec = guide_axis())))
})

test_that("a discrete scale draws a duplicate secondary axis, as ggplot2", {
  d <- data.frame(g = c("a", "b", "c"), n = c(3, 5, 2))
  base <- vplot(d) |> mark_bar(x = g, y = n)
  sec_of <- function(p) train_scales(p)$x$sec
  # guides(x.sec = ) and dup_axis(): the primary's breaks and labels
  for (p in list(
    base |> guides(x.sec = guide_axis()),
    base |> scale_x_discrete(sec.axis = dup_axis())
  )) {
    s <- sec_of(p)
    expect_identical(s$labels, c("a", "b", "c"))
    expect_equal(s$breaks, 1:3)
    expect_true(s$discrete)
  }
  # labels relabel the breaks; breaks name levels; a function gets them
  expect_identical(
    sec_of(
      base |> scale_x_discrete(sec.axis = dup_axis(labels = c("A", "B", "C")))
    )$labels,
    c("A", "B", "C")
  )
  s <- sec_of(
    base |>
      scale_x_discrete(
        sec.axis = dup_axis(breaks = c("a", "c"), labels = toupper)
      )
  )
  expect_equal(s$breaks, c(1, 3))
  expect_identical(s$labels, c("A", "C"))
  # only the identity: ggplot2 aborts too
  expect_error(
    sec_of(base |> scale_x_discrete(sec.axis = sec_axis(~ . * 2))),
    "must be a duplicate"
  )
  expect_no_error(
    vellum::as_vellum_scene(base |> scale_x_discrete(sec.axis = dup_axis()))
  )
})

test_that("a date or time scale draws a secondary axis, duplicate or transformed, as ggplot2", {
  d <- data.frame(dt = as.Date("2020-01-01") + c(0, 100, 300), n = 1:3)
  base <- vplot(d) |> mark_point(x = dt, y = n)
  sc_of <- function(p) train_scales(p)$x
  for (p in list(
    base |> guides(x.sec = guide_axis()),
    base |> scale_x_date(sec.axis = dup_axis())
  )) {
    s <- sc_of(p)
    expect_identical(s$sec$labels, s$labels)
    expect_identical(s$sec$breaks, s$breaks)
  }
  # a labelling function gets the break dates
  s <- sc_of(
    base |>
      scale_x_date(sec.axis = dup_axis(labels = scales::label_date("%d/%m")))
  )
  expect_identical(s$sec$labels, format(as.Date(s$breaks), "%d/%m"))
  # a transform maps the dates: a year on, the 2021 breaks sit where their
  # 2020 dates are
  s <- sc_of(base |> scale_x_date(sec.axis = sec_axis(~ . + 365)))
  expect_equal(
    s$sec$breaks + 365,
    as.numeric(as.Date(c(
      "2021-01-01",
      "2021-04-01",
      "2021-07-01",
      "2021-10-01"
    )))
  )
  # a date-time two hours on, and a time of day
  d2 <- data.frame(
    t = as.POSIXct("2020-01-01", tz = "UTC") + c(0, 5, 20) * 3600,
    n = 1:3
  )
  s <- sc_of(
    vplot(d2) |>
      mark_point(x = t, y = n) |>
      scale_x_datetime(sec.axis = sec_axis(~ . + 7200))
  )
  at <- .POSIXct(s$sec$breaks + 7200, tz = "UTC")
  expect_identical(format(at, "%M:%S"), rep("00:00", length(at)))
  expect_identical(s$sec$labels, format(at, "%b %d %H:%M"))
  d3 <- data.frame(t = vellumplot:::.new_hms(c(3600, 7200, 30000)), n = 1:3)
  s <- sc_of(
    vplot(d3) |>
      mark_point(x = t, y = n) |>
      scale_x_time(sec.axis = sec_axis(~ . + 1800))
  )
  expect_identical(s$sec$labels, c("03:00:00", "06:00:00", "09:00:00"))
  expect_equal(s$sec$breaks, c(3, 6, 9) * 3600 - 1800)
  expect_no_error(
    vellum::as_vellum_scene(
      base |> scale_x_date(sec.axis = sec_axis(~ . + 365))
    )
  )
})

test_that("a scales::transform_*() object drives the secondary axis", {
  p <- vplot(data.frame(x = 1:100, y = 1:100)) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(sec.axis = sec_axis(scales::transform_sqrt()))
  sec <- train_scales(p)$x$sec
  expect_false(is.null(sec))
  expect_true(length(sec$breaks) > 0)
})

test_that("a user breaks/labels override on the secondary axis is honoured", {
  p <- vplot(data.frame(x = 0:100, y = 0:100)) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(
      sec.axis = sec_axis(
        ~ . / 100,
        breaks = c(0.25, 0.5, 0.75),
        labels = c("lo", "mid", "hi")
      )
    )
  sec <- train_scales(p)$x$sec
  expect_identical(sec$labels, c("lo", "mid", "hi"))
  # sec breaks 0.25/0.5/0.75 map back to native x positions 25/50/75
  expect_equal(sec$breaks, c(25, 50, 75), tolerance = 0.5)
})

test_that("a breaks function on the secondary axis gets the secondary range", {
  seen <- NULL
  every50 <- function(r) {
    seen <<- r
    seq(ceiling(r[1] / 50) * 50, r[2], by = 50)
  }
  p <- vplot(data.frame(x = 0:100, y = 0:100)) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(sec.axis = sec_axis(~ . * 2, breaks = every50))
  sec <- train_scales(p)$x$sec
  # called with the range in secondary units, which covers the doubled data
  expect_lte(seen[1], 0)
  expect_gte(seen[2], 200)
  expect_identical(sec$labels, c("0", "50", "100", "150", "200"))
  expect_equal(sec$breaks, c(0, 25, 50, 75, 100), tolerance = 1e-6)
  skip_if_not_installed("scales")
  p2 <- vplot(data.frame(x = 0:100, y = 0:100)) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(
      sec.axis = sec_axis(~ . * 2, breaks = scales::breaks_width(50))
    )
  expect_identical(train_scales(p2)$x$sec$labels, sec$labels)
})

test_that("a secondary breaks function returning no numbers aborts naming the scale", {
  p <- vplot(data.frame(x = 0:100, y = 0:100)) |>
    mark_point(x = x, y = y) |>
    scale_y_continuous(sec.axis = sec_axis(~ . * 2, breaks = function(r) "a"))
  expect_error(
    train_scales(p),
    "breaks.*function\\s+of\\s+the\\s+y\\s+scale\\s+must\\s+return\\s+numbers"
  )
})

test_that("a secondary axis labels its breaks with the primary's digits rule", {
  d <- data.frame(x = c(1e-3, 1e7), y = 1:2)
  x <- train_scales(
    vplot(d) |>
      mark_point(x = x, y = y) |>
      scale_x_log10(sec.axis = sec_axis(~ . * 1))
  )$x
  # (ggplot2 4.0.3's breaks over the padded range, and its labels)
  expect_identical(x$labels, c("1e-01", "1e+02", "1e+05"))
  expect_identical(x$sec$labels, x$labels)
})

test_that("a secondary axis on a log10 scale gets log breaks, placed exactly", {
  # kg on the primary, lb on top: as in ggplot2 the secondary's breaks come
  # from the primary transform (powers of ten), not a linear pretty().
  d <- data.frame(x = c(0.005, 6000), y = 1:2)
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(
      transform = "log10",
      sec.axis = sec_axis(~ . * 2.20462, name = "lb")
    )
  sec <- train_scales(p)$x$sec
  lab <- as.numeric(sec$labels)
  expect_true(length(lab) >= 3)
  expect_true(all(abs(log10(lab) - round(log10(lab))) < 1e-9))
  # each label sits where the primary axis reads label / 2.20462 kg
  expect_equal(sec$breaks, log10(lab / 2.20462), tolerance = 1e-4)
})

test_that("a transformed continuous scale refuses dates, as ggplot2", {
  d <- data.frame(day = as.Date("2020-01-01") + 0:99, y = 1:100)
  expect_snapshot(error = TRUE, {
    build_panels(vplot(d) |> mark_point(x = day, y = y) |> scale_x_reverse())
    build_panels(
      vplot(d) |>
        mark_point(x = y, y = as.POSIXct(day)) |>
        scale_y_log10()
    )
  })
  # a histogram is refused before its stat bins (and drops) every row
  expect_no_warning(expect_error(
    build_panels(vplot(d) |> mark_histogram(x = day) |> scale_x_reverse()),
    "descending"
  ))
  # an identity transform is fine, and descending date limits reverse
  expect_no_error(
    build_panels(vplot(d) |> mark_point(x = day, y = y) |> scale_x_continuous())
  )
  x <- build_panels(
    vplot(d) |>
      mark_histogram(x = day, bins = 10) |>
      scale_x_date(limits = as.Date(c("2020-04-09", "2020-01-01")))
  )$scales$x
  expect_gt(x$domain[1], x$domain[2])
})

test_that("a non-monotonic secondary transform aborts with ggplot2's message", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(sec.axis = sec_axis(~ .^2 - 6 * .))
  expect_error(
    train_scales(p),
    "Transformation for secondary axes must be strictly monotonic",
    fixed = TRUE
  )
})

test_that("a secondary transform with no value over part of the range aborts, as in ggplot2", {
  d <- data.frame(x = 1:61, y = 40:100)
  q <- function(f) {
    vplot(d) |> mark_point(x = x, y = y) |> scale_y_continuous(sec.axis = f)
  }
  for (f in list(sec_axis(~ sqrt(. - 50)), sec_axis(~ log10(. - 50)))) {
    err <- expect_error(train_scales(q(f)), class = "rlang_error")
    msg <- cli::ansi_strip(conditionMessage(err))
    expect_match(msg, "must be strictly monotonic", fixed = TRUE)
    expect_match(msg, "gives no value over part of the range", fixed = TRUE)
  }
  # set breaks do not help: the axis still has no value below 50
  expect_error(
    train_scales(q(sec_axis(~ sqrt(. - 50), breaks = c(4, 6)))),
    "strictly monotonic"
  )
  # over a range where it is defined, the same transform draws
  ok <- vplot(data.frame(x = 1:41, y = 60:100)) |>
    mark_point(x = x, y = y) |>
    scale_y_continuous(sec.axis = sec_axis(~ sqrt(. - 50)))
  expect_gt(length(train_scales(ok)$y$sec$breaks), 0L)
})

test_that("a secondary axis outside a log primary's domain asks for its breaks", {
  d <- data.frame(x = 1:5, y = c(1, 10, 100, 1000, 10000))
  p <- vplot(d) |> mark_point(x = x, y = y) |> scale_y_log10()
  err <- expect_error(
    train_scales(p |> scale_y_log10(sec.axis = sec_axis(~ -.))),
    class = "rlang_error"
  )
  msg <- cli::ansi_strip(conditionMessage(err))
  expect_match(msg, "default breaks of the y secondary axis", fixed = TRUE)
  expect_match(msg, "sec_axis(breaks = )", fixed = TRUE)
  # with its breaks set, the axis draws
  sec <- train_scales(
    p |> scale_y_log10(sec.axis = sec_axis(~ -., breaks = -c(10, 100, 1000)))
  )$y$sec
  expect_identical(as.numeric(sec$labels), -c(10, 100, 1000))
})

# --- additivity: the no-sec path is unchanged -------------------------------

test_that("a plot without a secondary axis has no $sec and renders unchanged", {
  plain <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_null(train_scales(plain)$x$sec)
  expect_null(train_scales(plain)$y$sec)
  # a dup_axis(guide-off) equivalent is not asserted here; instead pin that the
  # default render is byte-stable against itself (the feature is inert when off).
  expect_identical(
    svg_file_of(plain),
    svg_file_of(vplot(mtcars) |> mark_point(x = wt, y = mpg))
  )
})

# --- rendering: ink lands on the opposite edge ------------------------------

test_that("a secondary x-axis draws ink in the top gutter (absent without it)", {
  base <- vplot(data.frame(t = 0:100, y = 0:100)) |> mark_line(x = t, y = y)
  with_sec <- base |>
    scale_x_continuous(sec.axis = sec_axis(~ . * 1.8 + 32, name = "F"))
  top <- c(0, 0.08)
  expect_gt(count_ink(render_px(with_sec), top, c(0.1, 0.9)), 5)
  expect_lt(count_ink(render_px(base), top, c(0.1, 0.9)), 5)
})

test_that("a secondary y-axis (dup) draws ink in the right gutter", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  with_sec <- base |> scale_y_continuous(sec.axis = dup_axis())
  right <- c(0.92, 1)
  expect_gt(count_ink(render_px(with_sec), c(0.1, 0.9), right), 5)
})

test_that("a faceted shared-scale plot with a secondary axis renders", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~cyl) |>
    scale_x_continuous(sec.axis = sec_axis(~ . * 2))
  expect_no_error(svg_file_of(p))
})

# --- guardrails: unsupported combinations error clearly ---------------------

test_that("sec.axis errors under coord_flip / coord_polar / coord_trans", {
  base <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(sec.axis = dup_axis())
  expect_error(svg_file_of(base |> coord_flip()), "with `coord_flip\\(\\)`")
  expect_error(
    svg_file_of(base |> coord_trans(y = "log10")),
    "with `coord_trans\\(\\)`"
  )
  pol <- vplot(mtcars) |>
    mark_bar(x = factor(cyl)) |>
    scale_y_continuous(sec.axis = dup_axis()) |>
    coord_polar()
  expect_error(svg_file_of(pol), "coord_polar")
})

test_that("sec.axis errors with free facet scales on the sec'd dimension", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    facet_wrap(~cyl, scales = "free_x") |>
    scale_x_continuous(sec.axis = dup_axis())
  expect_error(svg_file_of(p), "shared")
})

test_that("sec.axis errors together with add_marginal()", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(sec.axis = dup_axis()) |>
    add_marginal()
  expect_error(svg_file_of(p), "add_marginal")
})

# --- composition: secondary axis is dropped, but must not crash --------------

test_that("a composition of a sec-bearing subplot renders without error", {
  a <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(sec.axis = dup_axis())
  b <- vplot(mtcars) |> mark_point(x = wt, y = hp)
  expect_no_error(svg_file_of(hconcat(a, b)))
})

test_that("secondary breaks are kept on the range the primary breaks are", {
  # wt runs from 1.513 to 5.424, padded to 1.317 and 5.62: a break at 1.5
  # lies in the padding and 6 past it. Both axes keep the breaks inside the
  # padded range, as ggplot2, so the secondary axis keeps 1.5 exactly as the
  # primary does.
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(
      breaks = c(1.5, 2, 3, 4, 5, 6),
      sec.axis = dup_axis(breaks = c(1.5, 2, 3, 4, 5, 6))
    )
  x <- train_scales(p)$x
  expect_identical(x$labels, c("1.5", "2.0", "3.0", "4.0", "5.0"))
  expect_equal(x$sec$breaks, x$breaks)
  expect_identical(x$sec$labels, x$labels)
  # a transformed secondary axis: its break in the padding's image
  # (2 * 1.317 < 3) is kept, the one past it (12 > 2 * 5.62) dropped
  s <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(sec.axis = sec_axis(~ . * 2, breaks = c(3, 4, 12)))
  expect_equal(train_scales(s)$x$sec$labels, c("3", "4"))
})

# ggplot2 parity for scales and legends.

# --- discrete zoom, colour scale checks, infinite and missing values -------

test_that("coord_cartesian(xlim) zooms a discrete axis in level positions", {
  d <- data.frame(g = letters[1:5], v = 1:5)
  p <- vplot(d) |>
    mark_bar(x = g, y = v, stat = "identity") |>
    coord_cartesian(xlim = c(2, 4))
  x <- build_panels(p)$scales$x
  expect_equal(x$domain, c(1.5, 4.5))
  expect_identical(x$labels, c("b", "c", "d"))
  expect_identical(x$levels, letters[1:5])
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that("a discrete colour scale on a numeric variable errors", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    scale_color_manual(values = c("red", "blue"))
  expect_error(build_panels(p), "Continuous values supplied to a discrete")
  p2 <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    scale_color_manual(values = c("red", "blue", "green"))
  expect_no_error(build_panels(p2))
})

test_that("infinite positions sit on the panel edge", {
  d <- data.frame(x = c(1, 2, 3, Inf, -Inf), y = c(1, 2, 3, 2, Inf))
  sc <- build_panels(vplot(d) |> mark_point(x = x, y = y))$scales
  dom <- sc$x$domain
  expect_equal(sc$x$map(c(Inf, -Inf)), c(max(dom), min(dom)))
  expect_equal(sc$y$map(Inf), max(sc$y$domain))
  # the data range ignores them
  expect_equal(sc$x$data_range, c(1, 3))
  # a reversed axis mirrors them: Inf is on the left, where the (descending)
  # domain starts, as under ggplot2's scale_x_reverse()
  rv <- build_panels(
    vplot(d) |>
      mark_point(x = x, y = y) |>
      scale_x_continuous(transform = "reverse")
  )$scales$x
  expect_equal(rv$map(Inf), rv$domain[1])
  # a value a transform cannot show (0 on log10) is still dropped, not moved,
  # and counts in the removed-rows warning
  expect_warning(
    lg <- build_panels(
      vplot(data.frame(x = c(0, 1, 10), y = 1:3)) |>
        mark_point(x = x, y = y) |>
        scale_x_continuous(transform = "log10")
    )$scales$x,
    "Removed 1 row"
  )
  expect_false(is.finite(lg$map(0)))
})

test_that("infinite times of day and durations sit on the panel edge", {
  skip_if_not_installed("hms")
  # an ECDF's padding rows are at -Inf and Inf on a time-of-day axis too
  d <- data.frame(
    t = hms::hms(c(3600, 7200, 7200, 9000)),
    dd = as.difftime(c(1, 3, 3, 5), units = "days")
  )
  for (p in list(
    vplot(d) |> mark_ecdf(x = t),
    vplot(d) |> mark_ecdf(x = dd)
  )) {
    s <- vellum::as_vellum_scene(p)
    n <- vellum:::.resolved_nodes(s)
    n <- n[n$kind == "lines", , drop = FALSE]
    pan <- vellum::vl_scene_model(s)$panels
    pan <- pan[grepl("^panel-", pan$name), , drop = FALSE]
    expect_equal(min(n$x0), min(pan$px0), tolerance = 1e-6)
    expect_equal(max(n$x1), max(pan$px1), tolerance = 1e-6)
  }
})

test_that("an infinite position a log or sqrt axis cannot map sits on the panel edge", {
  # an ECDF's -Inf padding row has no log or square root: it still starts
  # the step at the panel's edge
  d <- data.frame(v = c(1, 10, 100))
  edges <- function(p) {
    s <- vellum::as_vellum_scene(p)
    n <- vellum:::.resolved_nodes(s)
    n <- n[n$kind == "lines", , drop = FALSE]
    pan <- vellum::vl_scene_model(s)$panels
    pan <- pan[grepl("^panel-", pan$name), , drop = FALSE]
    list(n = n, pan = pan)
  }
  for (p in list(
    vplot(d) |> mark_ecdf(x = v) |> scale_x_log10(),
    vplot(d) |> mark_ecdf(x = v) |> scale_x_sqrt()
  )) {
    e <- edges(p)
    expect_equal(min(e$n$x0), min(e$pan$px0), tolerance = 1e-6)
    expect_equal(max(e$n$x1), max(e$pan$px1), tolerance = 1e-6)
  }
  e <- edges(vplot(d) |> mark_ecdf(y = v) |> scale_y_log10())
  expect_equal(max(e$n$y1), max(e$pan$py1), tolerance = 1e-6)
  expect_equal(min(e$n$y0), min(e$pan$py0), tolerance = 1e-6)
  # the map itself: -Inf goes to the low end, Inf to the high end
  sc <- build_panels(
    vplot(d) |> mark_point(x = v, y = v) |> scale_x_log10()
  )$scales
  expect_equal(sc$x$map(c(-Inf, Inf)), range(sc$x$domain))
})

test_that("an infinite position on an axis of negative values sits on its own edge", {
  # the high edge of an all-negative axis is below 0, and Inf stays there
  sc <- build_panels(
    vplot(data.frame(v = -(1:3))) |> mark_point(x = v, y = v)
  )$scales
  expect_equal(sc$x$map(c(-Inf, Inf)), range(sc$x$domain))
  expect_equal(sc$y$map(c(-Inf, Inf)), range(sc$y$domain))
  sc <- build_panels(
    vplot(data.frame(v = -(1:3))) |>
      mark_point(x = v, y = v) |>
      scale_x_reverse()
  )$scales
  # (a reversed axis keeps its domain in data units: Inf is at its largest)
  expect_equal(sc$x$map(c(-Inf, Inf)), range(sc$x$domain))
})

test_that("an infinite position on a reciprocal axis sits on the panel edge its direction gives", {
  # the reciprocal maps both infinities to 0: a decreasing axis on positive
  # data puts Inf on the left edge and -Inf on the right, as ggplot2's
  # stat_ecdf() pads its step to the ends of the transformed axis
  rec <- scales::transform_reciprocal()
  d <- data.frame(v = c(0.5, 1, 2, 4))
  sc <- build_panels(
    vplot(d) |> mark_ecdf(x = v) |> scale_x_continuous(transform = rec)
  )$scales
  expect_equal(sc$x$map(c(Inf, -Inf)), range(sc$x$domain))
  # a single value reads the direction around it, whatever the padding
  # around it reaches: the step starts at 0 on the left and ends at 1 on the
  # right, as ggplot2 draws it
  for (v in c(2, 3, 10)) {
    b <- build_panels(
      vplot(data.frame(v = v)) |>
        mark_ecdf(x = v) |>
        scale_x_continuous(transform = rec)
    )
    expect_equal(b$scales$x$map(c(Inf, -Inf)), range(b$scales$x$domain))
    val <- b$panels[[1]]$resolved[[1]]$values
    at <- b$scales$x$map(val$x)
    expect_equal(val$y[which.min(at)], 0)
    expect_equal(val$y[which.max(at)], 1)
  }
  # on negative data the reciprocal decreases too
  sc <- build_panels(
    vplot(data.frame(v = -c(0.5, 1, 2))) |>
      mark_ecdf(x = v) |>
      scale_x_continuous(transform = rec)
  )$scales
  expect_equal(sc$x$map(c(Inf, -Inf)), range(sc$x$domain))
  # the drawn step runs from the left panel edge to the right one, at 0 on
  # the left and 1 on the right
  s <- vellum::as_vellum_scene(
    vplot(d) |> mark_ecdf(x = v) |> scale_x_continuous(transform = rec)
  )
  n <- vellum:::.resolved_nodes(s)
  n <- n[n$kind == "lines", , drop = FALSE]
  pan <- vellum::vl_scene_model(s)$panels
  pan <- pan[grepl("^panel-", pan$name), , drop = FALSE]
  expect_equal(min(n$x0), min(pan$px0), tolerance = 1e-6)
  expect_equal(max(n$x1), max(pan$px1), tolerance = 1e-6)
  skip_if_not_installed("ggplot2")
  g <- ggplot2::layer_data(
    ggplot2::ggplot(d, ggplot2::aes(v)) +
      ggplot2::stat_ecdf() +
      ggplot2::scale_x_continuous(transform = "reciprocal")
  )
  # ggplot2 pads in transformed units: y = 0 at -Inf (the left edge), y = 1
  # at Inf (the right edge); vellumplot's data-unit padding lands there too
  p <- vplot(d) |> mark_ecdf(x = v) |> scale_x_continuous(transform = rec)
  b <- build_panels(p)
  v <- b$panels[[1]]$resolved[[1]]$values
  at <- b$scales$x$map(v$x)
  dom <- range(b$scales$x$domain)
  expect_equal(v$y[at == dom[1]], g$y[g$x == -Inf])
  expect_equal(v$y[at == dom[2]], g$y[g$x == Inf])
})

test_that("an all-missing continuous aesthetic draws no legend", {
  d <- data.frame(x = 1:3, y = 1:3, z = NA_real_)
  # (no row has a size, so none draws, with a warning)
  b <- suppressWarnings(
    build_panels(vplot(d) |> mark_point(x = x, y = y, color = z, size = z)),
    classes = "vellumplot_missing_rows"
  )
  expect_true(b$scales$color$no_guide)
  expect_true(b$scales$size$no_guide)
  expect_length(.legend_guides(b$scales), 0L)
  # with limits there is something to show
  b2 <- build_panels(
    vplot(d) |>
      mark_point(x = x, y = y, color = z) |>
      scale_color_continuous(limits = c(0, 10))
  )
  expect_length(.legend_guides(b2$scales), 1L)
})

# --- discrete position scales ----------------------------------------------

test_that("scale_x_discrete() takes breaks, labels and drop", {
  d <- data.frame(
    g = factor(c("a", "b", "c"), levels = c("a", "b", "c", "z")),
    v = 1:3
  )
  base <- vplot(d) |> mark_point(x = g, y = v)
  # unused levels drop by default, as in ggplot2
  expect_identical(build_panels(base)$scales$x$levels, c("a", "b", "c"))
  kept <- build_panels(base |> scale_x_discrete(drop = FALSE))$scales$x
  expect_identical(kept$levels, c("a", "b", "c", "z"))
  # breaks pick the ticks
  br <- build_panels(base |> scale_x_discrete(breaks = c("a", "c")))$scales$x
  expect_equal(br$breaks, c(1, 3))
  expect_identical(br$labels, c("a", "c"))
  # labels: a vector, a named vector, or a function
  lab <- build_panels(
    base |> scale_x_discrete(labels = c("A", "B", "C"))
  )$scales$x
  expect_identical(lab$labels, c("A", "B", "C"))
  nm <- build_panels(base |> scale_x_discrete(labels = c(b = "Bee")))$scales$x
  expect_identical(nm$labels, c("a", "Bee", "c"))
  fn <- build_panels(base |> scale_x_discrete(labels = toupper))$scales$x
  expect_identical(fn$labels, c("A", "B", "C"))
  both <- build_panels(
    base |> scale_x_discrete(breaks = c("a", "c"), labels = c("first", "last"))
  )$scales$x
  expect_identical(both$labels, c("first", "last"))
  expect_error(
    build_panels(base |> scale_x_discrete(labels = c("A", "B"))),
    "one entry per break"
  )
  expect_error(scale_y_discrete(base, drop = NA), "drop")
})

test_that("discrete labels pair with their breaks in the order the breaks are given", {
  d <- data.frame(g = c("a", "b", "c"), v = 1:3)
  base <- vplot(d) |> mark_point(x = g, y = v)
  rev_br <- build_panels(
    base |>
      scale_x_discrete(breaks = c("c", "b", "a"), labels = c("C", "B", "A"))
  )$scales$x
  expect_equal(rev_br$breaks, c(1, 2, 3))
  expect_identical(rev_br$labels, c("A", "B", "C"))
  two <- build_panels(
    base |> scale_x_discrete(breaks = c("c", "a"), labels = c("last", "first"))
  )$scales$x
  expect_equal(two$breaks, c(1, 3))
  expect_identical(two$labels, c("first", "last"))
  expect_error(
    build_panels(base |> scale_x_discrete(breaks = c("c", "a"), labels = "x")),
    "one entry per break"
  )
})

test_that("a discrete break that is not a level is dropped with its label", {
  d <- data.frame(g = c("a", "b", "c"), v = 1:3)
  axis <- build_panels(
    vplot(d) |>
      mark_point(x = g, y = v) |>
      scale_x_discrete(breaks = c("a", "zz", "c"), labels = c("A", "Z", "C"))
  )$scales$x
  expect_equal(axis$breaks, c(1, 3))
  expect_identical(axis$labels, c("A", "C"))
  legend <- build_panels(
    vplot(d) |>
      mark_point(x = v, y = v, color = g) |>
      scale_color_discrete(
        breaks = c("c", "zz", "a"),
        labels = c("C", "Z", "A")
      )
  )$scales$color
  expect_identical(legend$levels, c("c", "a"))
  expect_identical(legend$labels, c("C", "A"))
})

test_that("a labels function is applied to the break values", {
  d <- data.frame(x = 1:10 / 10, y = 1:10)
  base <- vplot(d) |> mark_point(x = x, y = y, color = y)
  pct <- build_panels(
    base |> scale_x_continuous(labels = scales::label_percent())
  )
  expect_identical(pct$scales$x$labels, c("25%", "50%", "75%", "100%"))
  # only the in-range breaks reach the function
  seen <- NULL
  fn <- function(b) {
    seen <<- b
    paste0(b, "!")
  }
  y <- build_panels(base |> scale_y_continuous(labels = fn))$scales$y
  expect_identical(seen, y$breaks)
  expect_identical(y$labels, paste0(y$breaks, "!"))
  log <- build_panels(
    base |> scale_y_log10(labels = function(b) paste0("~", b))
  )
  expect_true(all(startsWith(log$scales$y$labels, "~")))
  col <- build_panels(
    base |> scale_color_continuous(labels = function(b) paste0(b, "u"))
  )
  expect_identical(
    col$scales$color$legend_labels,
    paste0(col$scales$color$legend_breaks, "u")
  )
  dd <- data.frame(d = seq(as.Date("2024-03-01"), by = "day", length.out = 10))
  dt <- build_panels(
    vplot(dd) |>
      mark_point(x = d, y = 1) |>
      scale_x_date(labels = function(b) format(b, "%d/%m"))
  )$scales$x
  expect_true(all(grepl("^\\d{2}/03$", dt$labels)))
  # no in-range break: no labels, the function is not called
  sl <- build_panels(
    vplot(mtcars) |>
      mark_point(x = wt, y = mpg) |>
      scale_y_continuous(breaks = 1000, labels = function(b) paste0(b, "u"))
  )$scales$y
  expect_length(sl$breaks, 0L)
  expect_identical(sl$labels, character(0))
  # a function must still give one label per break
  expect_error(
    build_panels(base |> scale_x_continuous(labels = function(b) "a")),
    "one entry per break"
  )
  # binned legends apply a function to the class boundaries
  bl <- build_panels(
    base |> scale_color_binned(labels = function(b) paste0(b, "u"))
  )$scales$color
  # the outer classes are open: "<= 100u" ... "> 300u"
  k <- length(bl$labels)
  expect_true(all(grepl("^[[(]\\S+u, \\S+u[])]$", bl$labels[-c(1, k)])))
  expect_match(bl$labels[c(1, k)], "^(\u2264|>) \\S+u$")
})

# --- oob -------------------------------------------------------------------

test_that("oob censors, squishes or keeps out-of-limits positions", {
  base <- vplot(data.frame(x = c(1, 5, 10), y = 1:3)) |>
    mark_point(x = x, y = y)
  map_x <- function(oob) {
    # (censoring warns about the removed rows; tested below)
    suppressWarnings(
      build_panels(base |> scale_x_continuous(limits = c(2, 8), oob = oob)),
      classes = "vellumplot_missing_rows"
    )$scales$x$map
  }
  # censoring removes the rows (below); the map itself never censors, so a
  # mark's own geometry a hair past a limit still draws
  expect_equal(map_x("censor")(c(1, 5, 10)), c(1, 5, 10))
  expect_equal(map_x("squish")(c(1, 5, 10)), c(2, 5, 8))
  expect_equal(map_x("keep")(c(1, 5, 10)), c(1, 5, 10))
  expect_equal(map_x(scales::oob_squish)(c(1, 5, 10)), c(2, 5, 8))
  # the default censors them, as ggplot2: the rows go, the map
  # stays whole
  expect_equal(map_x(NULL)(c(1, 5, 10)), c(1, 5, 10))
  expect_warning(
    .build_panels(base |> scale_x_continuous(limits = c(2, 8))),
    "Removed 2 rows"
  )
  # a censoring function moves nothing in the map either
  expect_equal(map_x(scales::oob_censor_any)(c(1, 5, 10)), c(1, 5, 10))
  # Inf is never out of bounds: it still goes to the edge
  dom <- suppressWarnings(
    build_panels(base |> scale_x_continuous(limits = c(2, 8)))
  )$scales$x$domain
  expect_equal(map_x("censor")(Inf), max(dom))
  expect_equal(map_x(NULL)(Inf), max(dom))
  expect_error(scale_x_continuous(base, oob = "clip"), "oob")
  censored <- base |> scale_x_continuous(limits = c(2, 8), oob = "censor")
  expect_warning(
    vellum::as_vellum_scene(censored),
    "Removed 2 rows containing missing values or values outside the scale range (layer 1, `mark_point()`)",
    fixed = TRUE
  )
})

test_that("censored positions count into the one removed-rows warning", {
  d <- data.frame(x = c(1, 5, 10, NA), y = c(1, 2, 3, 4))
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    scale_x_continuous(limits = c(2, 8), oob = "censor")
  w <- character()
  b <- withCallingHandlers(
    .build_panels(p),
    warning = function(cnd) {
      w <<- c(w, conditionMessage(cnd))
      invokeRestart("muffleWarning")
    }
  )
  # one warning, counting the missing row and the two censored ones
  expect_length(w, 1L)
  expect_match(w, "Removed 3 rows containing missing values or values outside")
  # the censored rows are gone before the stat, as in ggplot2
  expect_equal(b$panels[[1]]$resolved[[1]]$n, 1L)
  # a censoring function counts too; squish and keep drop nothing
  fun <- vplot(d[1:3, ]) |>
    mark_point(x = x, y = y) |>
    scale_y_continuous(limits = c(0, 2.5), oob = scales::oob_censor)
  expect_warning(.build_panels(fun), "Removed 1 row containing")
  for (oob in c("squish", "keep")) {
    expect_no_warning(
      .build_panels(
        vplot(d[1:3, ]) |>
          mark_point(x = x, y = y) |>
          scale_x_continuous(limits = c(2, 8), oob = oob)
      )
    )
  }
  # without limits nothing is out of bounds
  expect_no_warning(
    .build_panels(
      vplot(d[1:3, ]) |>
        mark_point(x = x, y = y) |>
        scale_x_continuous(oob = "censor")
    )
  )
  # a stat layer summarises only the rows inside the limits
  bx <- vplot(data.frame(g = "a", v = c(1:9, 100))) |>
    mark_boxplot(x = g, y = v) |>
    scale_y_continuous(limits = c(0, 50), oob = "censor")
  expect_warning(bb <- .build_panels(bx), "Removed 1 row")
  expect_equal(max(bb$panels[[1]]$resolved[[1]]$values$y), 9)
})

test_that("a size scale with stops in its palette interpolates area between them", {
  d <- data.frame(x = 1:3, y = 1:3, v = c(0, 5, 10))
  p <- vplot(d) |>
    mark_point(x = x, y = y, size = v) |>
    scale_size(limits = c(0, 10))
  p@scales[[1]]@palette <- c(1, 2, 4)
  map <- train_scales(p)$size$map
  # each stop draws its own size, and between two the area is interpolated
  expect_identical(map(c(0, 5, 10)), c(1, 2, 4))
  expect_equal(map(2.5), sqrt((1^2 + 2^2) / 2))
  expect_equal(map(7.5), sqrt((2^2 + 4^2) / 2))
  # outside the limits nothing is drawn, as the scale censors
  expect_true(is.na(map(11)))
})

test_that("oob on colour and size scales", {
  d <- data.frame(x = 1:3, y = 1:3, v = c(0, 5, 10))
  col <- function(oob) {
    build_panels(
      vplot(d) |>
        mark_point(x = x, y = y, color = v) |>
        scale_color_continuous(
          limits = c(2, 8),
          oob = oob,
          palette = c("black", "white")
        )
    )$scales$color
  }
  cc <- col("censor")
  expect_identical(cc$map(0), cc$na_value)
  sq <- col("squish")
  expect_identical(sq$map(0), sq$map(2))
  # (censored sizes draw no point, with a warning)
  sz <- function(oob) {
    suppressWarnings(
      build_panels(
        vplot(d) |>
          mark_point(x = x, y = y, size = v) |>
          scale_size(limits = c(2, 8), range = c(1, 4), oob = oob)
      ),
      classes = "vellumplot_missing_rows"
    )$scales$size
  }
  expect_true(is.na(sz("censor")$map(0)))
  expect_equal(sz("squish")$map(10), 4)
  # extrapolated on the area scale: 10 is 4/3 of the way through c(2, 8)
  expect_equal(sz("keep")$map(10), 1 + 3 * sqrt(4 / 3))
  expect_true(is.na(sz(NULL)$map(10))) # the default censors, as ggplot2
})

test_that("the named continuous colour scales take limits and oob", {
  d <- data.frame(x = 1:3, y = 1:3, v = c(0, 5, 10))
  ctors <- list(
    gradient = function(p, ...) scale_color_gradient(p, ...),
    gradient2 = function(p, ...) scale_fill_gradient2(p, midpoint = 5, ...),
    gradientn = function(p, ...) {
      scale_colour_gradientn(p, colours = c("red", "white", "blue"), ...)
    },
    viridis_c = function(p, ...) scale_fill_viridis_c(p, ...),
    distiller = function(p, ...) scale_color_distiller(p, ...)
  )
  for (nm in names(ctors)) {
    # a fill scale sets the fill scale only
    aes <- if (nm %in% c("gradient2", "viridis_c")) "fill" else "color"
    sc <- function(...) {
      p <- vplot(d) |> mark_point(x = x, y = y, color = v, fill = v)
      build_panels(ctors[[nm]](p, ...))$scales[[aes]]
    }
    # the default is unchanged: no limits, the data range, nothing out of bounds
    expect_equal(sc()$range, c(0, 10), info = nm)
    cens <- sc(limits = c(2, 8), oob = "censor", na.value = "magenta")
    expect_equal(cens$range, c(2, 8), info = nm)
    expect_identical(cens$map(c(0, 10)), c("magenta", "magenta"), info = nm)
    sq <- sc(limits = c(2, 8), oob = "squish")
    expect_identical(sq$map(0), sq$map(2), info = nm)
    # NULL oob censors, as in ggplot2: out-of-range values take `na.value`
    expect_identical(
      sc(limits = c(2, 8), na.value = "magenta")$map(10),
      "magenta",
      info = nm
    )
  }
  expect_error(
    vplot(d) |> scale_color_gradient(oob = "clip"),
    "oob"
  )
  expect_error(
    vplot(d) |> scale_color_gradient(limits = 1),
    "limits"
  )
})

test_that("oob round-trips through the spec serializer", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    scale_x_continuous(limits = c(2, 4), oob = scales::oob_squish) |>
    scale_y_discrete(drop = FALSE)
  s <- p@scales[[1]]
  expect_identical(s@oob, "squish")
  expect_identical(.scale_from_ir(.scale_to_ir(s))@oob, "squish")
})

# --- inside legends --------------------------------------------------------

test_that("legend.position = 'inside' / c(x, y) places the legend over the panels", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  rt <- function(p) .resolve_theme(p@theme)
  inside <- base |>
    theme(legend.position = "inside", legend.justification = c(1, 1))
  expect_equal(.legend_inside(rt(inside)), list(pos = c(1, 1), just = c(1, 1)))
  old <- base |> theme(legend.position = c(0.1, 0.9))
  expect_equal(
    .legend_inside(rt(old)),
    list(pos = c(0.1, 0.9), just = c(0.1, 0.9))
  )
  words <- base |>
    theme(
      legend.position = "inside",
      legend.position.inside = c(0.5, 0.5),
      legend.justification = c("left", "top")
    )
  expect_equal(
    .legend_inside(rt(words)),
    list(pos = c(0.5, 0.5), just = c(0, 1))
  )
  expect_null(.legend_inside(rt(base)))
  # the legend takes no track: the panel is as wide as with no legend
  svg <- plot_svg(inside)
  expect_match(svg, "legend-inside", fixed = TRUE)
  expect_error(theme(base, legend.position = c(2, NA)), "legend.position")
  expect_error(theme(base, legend.justification = "middle"), "justification")
})

test_that("each composition cell honours its own legend position", {
  mt <- transform(mtcars, fcyl = factor(cyl), fam = factor(am))
  inside <- function(p, at) {
    theme(p, legend.position = "inside", legend.position.inside = at)
  }
  p1 <- vplot(mt) |>
    mark_point(x = wt, y = mpg, color = fcyl) |>
    inside(c(1, 1))
  p2 <- vplot(mt) |>
    mark_point(x = hp, y = qsec, color = fam) |>
    inside(c(0, 0))
  p3 <- vplot(mt) |> mark_point(x = disp, y = mpg, shape = fam)
  p4 <- vplot(mt) |>
    mark_point(x = drat, y = mpg, color = fcyl) |>
    theme(legend.position = "none")
  plans <- lapply(list(p1, p2, p3, p4), .plan_plot, ctx = NULL, solve = FALSE)
  mode <- function(plan) {
    lg <- .plan_legend_groups(plan)
    if (length(lg$inside)) {
      "inside"
    } else if (any(lengths(lg[.LEGEND_SIDES]) > 0L)) {
      "side"
    } else {
      "none"
    }
  }
  expect_identical(
    vapply(plans, mode, ""),
    c("inside", "inside", "side", "none")
  )
  # only an outside legend takes a right-side track
  right <- vapply(plans, function(pl) "legend-right" %in% pl$tracks$id, NA)
  expect_identical(right, c(FALSE, FALSE, TRUE, FALSE))
  # collecting pools only the outside legends; inside ones stay in their cell
  pooled <- .pool_guides(lapply(plans, function(pl) {
    .build_outside_guides(pl$build)
  }))
  expect_length(pooled, 1L)
  expect_identical(pooled[[1]]$kind, "shape")
  count_inside <- function(svg) {
    lengths(regmatches(
      svg,
      gregexpr("legend-inside", svg, fixed = TRUE)
    ))
  }
  for (guides in c("keep", "collect")) {
    comp <- wrap_plots(list(p1, p2, p3, p4), ncol = 2, guides = guides)
    expect_identical(count_inside(plot_svg(comp)), 2L, info = guides)
  }
})

# mark_bar() + discrete position scale, size scale + size legend,
# and stacked legends.

bar_df <- data.frame(
  cat = factor(c("a", "b", "c")),
  val = c(3, 1, 2)
)

test_that("a discrete position scale maps levels to bands", {
  p <- vplot(bar_df) |> mark_bar(x = cat, y = val)
  sc <- vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p))
  expect_true(sc$x$discrete)
  expect_equal(sc$x$domain, c(0.5, 3.5))
  expect_identical(sc$x$labels, c("a", "b", "c"))
  expect_equal(sc$x$map(c("a", "c")), c(1, 3))
})

test_that("bars force the y axis to include zero", {
  p <- vplot(bar_df) |> mark_bar(x = cat, y = val)
  sc <- vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p))
  expect_lte(sc$y$domain[1], 0)
})

test_that("a mapped size trains a size scale and is used by points", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, size = hp)
  sc <- vellumplot:::.train_scales(p, vellumplot:::.resolve_layers(p))
  expect_false(is.null(sc$size))
  rng <- range(mtcars$hp)
  expect_equal(sc$size$map(rng), vellumplot:::.SIZE_RANGE)
})

test_that("a log-scaled bar drops the 0 baseline instead of erroring", {
  d <- data.frame(x = c("a", "b", "c"), y = c(10, 100, 1000))
  p <- vplot(d) |>
    mark_bar(x = x, y = y) |>
    scale_y_continuous(transform = "log10")
  expect_renders(p)
  ysc <- build_panels(p)$scales$y
  expect_true(all(is.finite(ysc$domain)))
})

test_that("numeric axes compute their breaks over the padded range, as ggplot2", {
  # mpg runs from 10.4 to 33.9, padded to 9.2 and 35.1: ggplot2 labels 10
  # and 35 in the padding
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  expect_identical(
    train_scales(p)$y$labels,
    c("10", "15", "20", "25", "30", "35")
  )
  # explicit breaks in the padding are kept, past it dropped
  q <- p |> scale_y_continuous(breaks = c(5, 10, 35, 40))
  expect_identical(train_scales(q)$y$labels, c("10", "35"))
  # a transformed axis maps its padded range back through the inverse
  d <- data.frame(x = c(0.3, 2, 9, 47), y = 1:4)
  r <- vplot(d) |> mark_point(x = x, y = y)
  expect_identical(train_scales(r)$x$labels, c("0", "10", "20", "30", "40"))
  expect_identical(
    train_scales(r |> scale_x_continuous(transform = "sqrt"))$x$labels,
    c("10", "20", "30", "40", "50")
  )
  # no padding, no breaks beyond the data
  expect_identical(
    train_scales(p |> scale_y_continuous(expand = c(0, 0)))$y$labels,
    c("15", "20", "25", "30")
  )
  # coord_polar() drops the padding and computes its breaks over the data
  pol <- build_panels(p |> coord_polar())$scales$y
  expect_identical(pol$labels, c("15", "20", "25", "30"))
})

test_that("a sqrt axis padded below zero computes its breaks from 0, as ggplot2", {
  # sqrt(4) to sqrt(9000) pads to about -2.6 to 99.5; ggplot2 squishes the
  # padding below zero onto 0 and breaks 0 to 9900, so 0 is drawn
  d <- data.frame(x = 1:5, y = c(4, 100, 1000, 5000, 9000))
  p <- vplot(d) |> mark_point(x = x, y = y)
  sc <- train_scales(p |> scale_y_sqrt())$y
  expect_identical(sc$labels, c("0", "2500", "5000", "7500"))
  expect_equal(sc$breaks, sqrt(c(0, 2500, 5000, 7500)))
  expect_identical(
    train_scales(p |> scale_y_continuous(transform = "sqrt"))$y$labels,
    c("0", "2500", "5000", "7500")
  )
  expect_identical(
    train_scales(
      p |> scale_y_continuous(transform = scales::transform_sqrt())
    )$y$labels,
    c("0", "2500", "5000", "7500")
  )
  # coord_trans() keeps such an end on the data, as ggplot2's does
  ct <- build_panels(p |> coord_trans(y = "sqrt"))$scales$y
  expect_identical(ct$labels, c("2500", "5000", "7500"))
})

test_that("an axis computes its breaks over the bare range where a coord drops its padding, as ggplot2", {
  # y runs from 5.3 to 28.3: ggplot2 breaks the bare range in steps of 5,
  # where the padded range (4.15 to 29.45) would step by 10
  d <- data.frame(x = c(1234, 50000, 98765), y = c(5.3, 12, 28.3))
  p <- vplot(d) |> mark_point(x = x, y = y)
  y_labels <- function(q) build_panels(q)$scales$y$labels
  bare <- c("10", "15", "20", "25")
  expect_identical(y_labels(p |> coord_cartesian(expand = FALSE)), bare)
  expect_identical(y_labels(p |> coord_fixed(expand = FALSE)), bare)
  expect_identical(
    build_panels(p |> coord_flip(expand = FALSE))$scales$y$labels,
    bare
  )
  # an end that keeps its padding keeps it for the breaks too: 5 lies in
  # the padding below the data
  expect_identical(
    y_labels(p |> coord_cartesian(expand = c(top = FALSE, left = FALSE))),
    c("5", "10", "15", "20", "25")
  )
  # the ends follow the drawn sides on a reversed axis
  expect_identical(
    y_labels(
      p |> scale_y_reverse() |> coord_cartesian(expand = c(top = FALSE))
    ),
    bare
  )
  expect_identical(
    y_labels(p |> scale_y_log10() |> coord_cartesian(expand = FALSE)),
    c("7", "10", "20")
  )
  # a secondary axis breaks the range the primary does
  sec <- build_panels(
    p |>
      scale_y_continuous(sec.axis = sec_axis(~ . * 10)) |>
      coord_cartesian(expand = FALSE)
  )$scales$y$sec
  expect_identical(sec$labels, c("100", "150", "200", "250"))
  # a date axis breaks its bare range too
  dd <- data.frame(
    x = as.Date(c("2020-01-20", "2020-06-01", "2021-11-10")),
    y = d$y
  )
  q <- build_panels(
    vplot(dd) |> mark_point(x = x, y = y) |> coord_cartesian(expand = FALSE)
  )$scales
  expect_equal(
    q$x$breaks,
    as.numeric(as.Date(c("2020-07-01", "2021-01-01", "2021-07-01")))
  )
  expect_identical(q$y$labels, bare)
})

test_that("a break at either end of the data range is kept on log2, log10 and sqrt axes", {
  # The break generators build values by arithmetic, so a break meant to equal
  # a data end can miss it by a rounding error: 0.3 as data is
  # 0.29999999999999999, the log10 and sqrt breaks give 0.30000000000000004.
  # log2 breaks are powers of two, exact either way.
  ends <- list(
    log10 = list(min = c(5e-6, 5e-5), max = c(0.03, 0.3)),
    log2 = list(min = c(1, 64), max = c(1, 64)),
    sqrt = list(min = c(1e-5, 3e-5), max = c(0.03, 0.3))
  )
  for (tn in names(ends)) {
    tr <- scales::as.transform(tn)
    for (side in c("min", "max")) {
      x <- ends[[tn]][[side]]
      end <- if (side == "min") min(x) else max(x)
      what <- paste(tn, side, end)
      # the break generator offers the end point ...
      expect_true(any(abs(tr$breaks(x) / end - 1) < 1e-12), label = what)
      # ... and the axis keeps it (unpadded, so the end is the range's)
      p <- vplot(data.frame(x = x, y = 1:2)) |>
        mark_point(x = x, y = y) |>
        scale_x_continuous(transform = tn, expand = c(0, 0))
      xsc <- build_panels(p)$scales$x
      expect_true(
        any(abs(xsc$breaks - tr$transform(end)) < 1e-9),
        label = paste(what, "kept")
      )
    }
  }
})

test_that("a secondary axis keeps a break at either end of the data range, labelled like the primary", {
  # a break the range filter keeps at an end can sit a rounding error outside
  # the secondary's lookup grid; it is still placed and labelled
  cases <- list(
    list(x = c(5e-6, 5e-5), scale = scale_x_log10),
    list(x = c(0.1, 0.7), scale = scale_x_continuous),
    list(x = c(0.03, 0.3), scale = scale_x_sqrt),
    # a log axis over many decades: a range check in data units, with a
    # tolerance set by the top decade, would keep a secondary break at 10,
    # below the lower end
    list(x = c(20, 1e12), scale = scale_x_log10)
  )
  for (cs in cases) {
    p <- vplot(data.frame(x = cs$x, y = 1:2)) |>
      mark_point(x = x, y = y) |>
      cs$scale(sec.axis = sec_axis(~ . * 1))
    xsc <- build_panels(p)$scales$x
    # (the secondary places its breaks by interpolating a lookup grid)
    expect_equal(xsc$sec$breaks, xsc$breaks, tolerance = 1e-5)
    expect_identical(xsc$sec$labels, xsc$labels)
  }
})

test_that("labels without matching breaks error rather than recycle", {
  base <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = hp)
  expect_error(
    build_panels(base |> scale_color_continuous(labels = c("a", "b"))),
    "one entry per break"
  )
})

test_that("discrete colour breaks select and order the legend levels", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    scale_color_discrete(breaks = c("8", "4"))
  sc <- build_panels(p)$scales$color
  expect_identical(sc$levels, c("8", "4"))
  expect_length(sc$colors, 2L)
})

test_that("discrete colour labels ride along with their levels", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(cyl)) |>
    scale_color_discrete(labels = c("four", "six", "eight"))
  sc <- build_panels(p)$scales$color
  expect_identical(sc$labels, c("four", "six", "eight"))
})

test_that("a continuous colour scale honours a `lims()` domain", {
  # `lims(color = ...)` sets the colour scale domain; the continuous colour
  # trainer must not derive its range from data only and drop it.
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = hp) |>
    lims(color = c(0, 400))
  sc <- build_panels(p)$scales$color
  expect_equal(sc$range, c(0, 400))
})

test_that("a guide-only scale (no `type`) does not crash the position path", {
  # guides(x = "none") appends a ScaleSpec with no `type`; the position trainer
  # must treat a zero-info type as "infer", not error on logical(0).
  p <- vplot(mtcars) |>
    mark_point(x = factor(cyl), y = mpg) |>
    guides(x = "none")
  expect_renders(p)
  # And the default itself is length-1, not character(0).
  expect_identical(vellumplot:::ScaleSpec(aesthetic = "x")@type, "")
})

# One-sided limits ----------------------------------------------------------
test_that("one-sided limits pin one end and train the other from data", {
  lo <- build_panels(
    vplot(mtcars) |> mark_point(x = wt, y = mpg) |> ylim(0, NA)
  )
  yr <- lo$scales$y$data_range
  expect_equal(yr[1], 0)
  expect_equal(yr[2], max(mtcars$mpg))

  # (the cars heavier than 5 are censored)
  hi <- suppressWarnings(
    build_panels(vplot(mtcars) |> mark_point(x = wt, y = mpg) |> xlim(NA, 5))
  )
  xr <- hi$scales$x$data_range
  expect_equal(xr[1], min(mtcars$wt))
  expect_equal(xr[2], 5)
})

# Discrete axes and single-value domains still render -----------------------
test_that("a discrete axis and a single-value domain still render", {
  expect_no_error(svg_text(
    vplot(data.frame(g = c("a", "b", "c"), y = c(1, 2, 3))) |>
      mark_bar(x = g, y = y)
  ))
})

test_that("a date or date-time on colour, fill, size or alpha trains a continuous scale with date labels", {
  d <- data.frame(
    x = 1:5,
    y = 1:5,
    day = as.Date("2020-01-01") + c(0, 30, 60, 90, 120),
    at = as.POSIXct("2020-01-01", tz = "UTC") + 3600 * (0:4)
  )
  for (aes in c("color", "fill", "size", "alpha")) {
    p <- vplot(d) |> mark_point(x = x, y = y, !!rlang::sym(aes) := day)
    sc <- suppressWarnings(train_scales(p))[[aes]]
    expect_identical(sc$type, "continuous", info = aes)
    expect_identical(
      sc$legend_labels,
      c("Jan", "Feb", "Mar", "Apr"),
      info = aes
    )
    # each records its epoch unit, and a date-time the zone it is
    # labelled in
    expect_identical(sc$time_unit, "day", info = aes)
    expect_null(sc$time_zone, info = aes)
    for (tz in c("UTC", "Europe/Berlin", "")) {
      dz <- data.frame(
        x = 1:5,
        y = 1:5,
        at = as.POSIXct("2020-01-01", tz = tz) + 3600 * (0:4)
      )
      p <- vplot(dz) |> mark_point(x = x, y = y, !!rlang::sym(aes) := at)
      sc <- suppressWarnings(train_scales(p))[[aes]]
      expect_identical(sc$time_unit, "second", info = aes)
      expect_identical(sc$time_zone, tz, info = aes)
    }
  }
  sc <- train_scales(vplot(d) |> mark_point(x = x, y = y, color = at))$color
  expect_identical(sc$type, "continuous")
  expect_identical(
    sc$legend_labels,
    c("00:00", "01:00", "02:00", "03:00", "04:00")
  )
  # one colour per value along the ramp, not a qualitative palette
  expect_length(unique(sc$map(d$at)), 5L)
  expect_identical(sc$time_unit, "second")
  # the legend is a colourbar labelled with the dates
  s <- layout_scene(vplot(d) |> mark_point(x = x, y = y, color = day))
  expect_true(all(c("Jan", "Apr") %in% drawn_text(s)$label))
  expect_false("2020-01-31" %in% drawn_text(s)$label)
  # an explicit discrete scale still draws one key per value
  p <- vplot(d) |>
    mark_point(x = x, y = y, color = day) |>
    scale_color_manual(values = c("red", "blue", "green", "orange", "grey"))
  expect_identical(train_scales(p)$color$type, "discrete")
})

test_that("a labelling function on a date colour, size or alpha scale gets dates", {
  d <- data.frame(
    x = 1:3,
    y = 1:3,
    day = as.Date("2020-01-01") + c(0, 30, 60)
  )
  fmt <- function(x) format(x, "%b %d")
  coloured <- vplot(d) |>
    mark_point(x = x, y = y, color = day) |>
    scale_color_continuous(labels = fmt)
  sc <- train_scales(coloured)$color
  expect_identical(
    sc$legend_labels,
    format(structure(sc$legend_breaks, class = "Date"), "%b %d")
  )
  sized <- vplot(d) |>
    mark_point(x = x, y = y, size = day) |>
    scale_size(labels = fmt)
  sc <- train_scales(sized)$size
  expect_identical(
    sc$legend_labels,
    format(structure(sc$legend_breaks, class = "Date"), "%b %d")
  )
})

test_that("a single date or date-time on colour or size is labelled in full", {
  d <- data.frame(
    x = 1,
    y = 1,
    day = as.Date("2020-01-01"),
    at = as.POSIXct("2020-01-01 10:30", tz = "UTC")
  )
  sc <- train_scales(vplot(d) |> mark_point(x = x, y = y, color = day))$color
  expect_identical(sc$legend_labels, "2020-01-01")
  expect_equal(sc$legend_breaks, as.numeric(d$day))
  sc <- train_scales(vplot(d) |> mark_point(x = x, y = y, size = day))$size
  expect_identical(sc$legend_labels, "2020-01-01")
  sc <- train_scales(vplot(d) |> mark_point(x = x, y = y, color = at))$color
  expect_identical(sc$legend_labels, "2020-01-01 10:30:00")
})

test_that("binned colour, fill and size scales refuse dates, as ggplot2 does", {
  d <- data.frame(
    x = 1:3,
    y = 1:3,
    day = as.Date("2020-01-01") + c(0, 50, 100),
    at = as.POSIXct("2020-01-01", tz = "UTC") + 3600 * (0:2)
  )
  msg <- "Binned scales only support continuous data"
  expect_error(
    train_scales(
      vplot(d) |> mark_point(x = x, y = y, color = day) |> scale_color_binned()
    ),
    msg
  )
  expect_error(
    train_scales(
      vplot(d) |> mark_point(x = x, y = y, fill = at) |> scale_fill_steps()
    ),
    msg
  )
  expect_error(
    train_scales(
      vplot(d) |> mark_point(x = x, y = y, size = day) |> scale_size_binned()
    ),
    msg
  )
  # numbers still bin
  expect_identical(
    train_scales(
      vplot(d) |> mark_point(x = x, y = y, color = y) |> scale_color_binned()
    )$color$type,
    "binned"
  )
})

test_that("a numeric intercept keeps a date-time axis in the data's zone", {
  withr::local_timezone("Europe/Zurich")
  t <- as.POSIXct("2024-01-01", tz = "UTC") + (0:4) * 86400
  d <- data.frame(t = t, y = 1:5)
  utc <- function(sc) format(.POSIXct(sc$breaks, tz = "UTC"), "%Y-%m-%d %H:%M")
  want <- utc(train_scales(vplot(d) |> mark_line(x = t, y = y))$x)
  expect_true(all(endsWith(want, "00:00")))
  # whichever layer comes first, as ggplot2's date-time scale
  after <- vplot(d) |>
    mark_line(x = t, y = y) |>
    mark_rule(xintercept = as.numeric(t[3]))
  before <- vplot(d) |>
    mark_rule(xintercept = as.numeric(t[3])) |>
    mark_line(x = t, y = y)
  for (p in list(after, before)) {
    sc <- train_scales(p)$x
    expect_identical(utc(sc), want)
    expect_identical(sc$labels, format(t, "%b %d", tz = "UTC"))
  }
  # a numeric intercept on a date axis is days
  d$day <- as.Date("2024-01-01") + 0:4
  sc <- train_scales(
    vplot(d) |>
      mark_rule(xintercept = as.numeric(d$day[3])) |>
      mark_line(x = day, y = y)
  )$x
  expect_identical(sc$time_unit, "day")
})

test_that("a date or date-time intercept keeps a numeric axis numeric, as ggplot2", {
  d <- data.frame(x = c(19000, 19010), y = 1:2)
  intercepts <- list(
    as.Date("2022-01-05"),
    as.POSIXct("2022-01-05", tz = "UTC")
  )
  for (ic in intercepts) {
    after <- vplot(d) |> mark_point(x = x, y = y) |> mark_rule(xintercept = ic)
    before <- vplot(d) |> mark_rule(xintercept = ic) |> mark_point(x = x, y = y)
    for (p in list(after, before)) {
      sc <- train_scales(p)$x
      expect_null(sc$time_unit)
      expect_false(any(grepl("-", sc$labels)))
    }
  }
  sc <- train_scales(
    vplot(d) |>
      mark_point(x = x, y = y) |>
      mark_rule(xintercept = as.Date("2022-01-05"))
  )$x
  expect_identical(sc$labels, c("19000", "19004", "19008"))
})

test_that("a page is rounded to whole pixels as the renderer draws it", {
  expect_equal(vellumplot:::.px_page(c(4.1, 1.6), 96), c(394, 154) / 96)
  # (half a pixel rounds away from zero, and a side keeps at least one)
  expect_equal(vellumplot:::.px_page(c(0.5, 0.001), 3), c(2, 1) / 3)
  expect_equal(vellumplot:::.px_page(c(2, 3), 300), c(2, 3))
})

test_that("date breaks are fitted to the page as rounded to whole pixels", {
  days <- data.frame(d = as.Date("2000-01-01") + 0:59, v = sin(1:60 / 5))
  fitted_len <- function(obj) {
    lens <- numeric()
    fit <- .axis_fit_panel_mm
    local_mocked_bindings(
      .axis_fit_panel_mm = function(spec, rt, horiz, ...) {
        len <- fit(spec, rt, horiz, ...)
        lens <<- c(lens, len)
        len
      }
    )
    suppressWarnings(vellum::as_vellum_scene(obj))
    lens
  }
  # 4.1 in is 393.6 px, drawn on 394; 4.003 in is 384.3 px, drawn on 384
  for (w in c(4.1, 4.003)) {
    whole <- round(w * 96) / 96
    lone <- function(w) {
      vplot(days, width = w, height = 2.5) |> mark_line(x = d, y = v)
    }
    expect_identical(
      fitted_len(lone(w)),
      fitted_len(lone(whole)),
      info = paste(w, "in")
    )
    comp <- function(w) {
      p <- vplot(days) |> mark_line(x = d, y = v)
      hconcat(p, p, width = w, height = 2.5)
    }
    expect_identical(
      fitted_len(comp(w)),
      fitted_len(comp(whole)),
      info = paste(w, "in")
    )
  }
  # a plot at another resolution is rounded to its own pixels
  p <- vplot(days, width = 4.1013, height = 2.5, dpi = 300) |>
    mark_line(x = d, y = v)
  q <- p
  q@width <- round(4.1013 * 300) / 300
  expect_identical(fitted_len(p), fitted_len(q))
})

test_that("a breaks function is given the scale limits in data units", {
  d <- data.frame(
    x = c(1.5, 4.5),
    y = c(10, 250),
    day = as.Date(c("2024-01-01", "2024-12-31"))
  )
  base <- vplot(d) |> mark_point(x = x, y = y)
  x <- build_panels(
    base |> scale_x_continuous(breaks = function(l) c(2, 3, 4))
  )$scales$x
  expect_identical(x$labels, c("2", "3", "4"))
  # a log axis passes its limits untransformed, padding included
  seen <- NULL
  y <- build_panels(
    base |>
      scale_y_log10(breaks = function(l) {
        seen <<- l
        c(10, 100)
      })
  )$scales$y
  expect_identical(y$labels, c("10", "100"))
  expect_true(seen[1] < 10 && seen[2] > 250)
  dt <- build_panels(
    vplot(d) |>
      mark_point(x = day, y = y) |>
      scale_x_date(breaks = scales::breaks_width("3 months"))
  )$scales$x
  months <- as.POSIXlt(as.Date(dt$labels))$mon
  expect_true(length(months) >= 3L)
  expect_true(all(diff(months) == 3L))
  col <- build_panels(
    vplot(d) |>
      mark_point(x = x, y = y, color = y) |>
      scale_color_continuous(breaks = scales::breaks_width(100))
  )$scales$color
  expect_identical(col$legend_labels, c("100", "200"))
  binned <- build_panels(
    vplot(d) |>
      mark_point(x = x, y = y, color = y) |>
      scale_color_steps(breaks = scales::breaks_width(100))
  )$scales$color
  expect_length(binned$colors, 3L)
  size <- build_panels(
    vplot(d) |>
      mark_point(x = x, y = y, size = y) |>
      scale_size_binned(breaks = scales::breaks_width(100))
  )$scales$size
  expect_length(size$legend_labels, 3L)
  xb <- build_panels(
    base |> scale_x_binned(breaks = function(l) c(2, 3, 4))
  )$scales$x
  expect_identical(xb$labels, c("2", "3", "4"))
})

test_that("a breaks function that returns no numbers aborts naming the scale", {
  d <- data.frame(x = c(1.5, 4.5), y = c(10, 250))
  expect_error(
    build_panels(
      vplot(d) |>
        mark_point(x = x, y = y) |>
        scale_x_continuous(breaks = function(l) "a")
    ),
    "breaks.*function\\s+of\\s+the\\s+x\\s+scale"
  )
})
