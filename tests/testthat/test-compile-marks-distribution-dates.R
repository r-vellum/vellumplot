# Distribution marks on a date or date-time category axis.

set.seed(1)
dist_dates <- data.frame(
  t = rep(as.Date("2024-01-01") + c(0, 30), each = 10),
  y = rnorm(20)
)
dist_dates$ct <- as.POSIXct(dist_dates$t)

# Where each shape layer 1 draws as a filled path (a violin, slab or ridge)
# sits, in data units of the first panel: the middle of its extent along x,
# or its foot (lowest point) along y.
filled_mids <- function(p, axis = "x") {
  s <- vellum::as_vellum_scene(p)
  m <- vellum::vl_scene_model(s)
  pn <- m$panels[m$panels$name == "panel-1-1", ]
  svg <- vellum::vl_scene_svg(s)
  g <- regmatches(
    svg,
    gregexpr('<g data-vellum-id="layer-1[^"]*"[^>]*>.*?</g>', svg, perl = TRUE)
  )[[1]]
  d <- regmatches(g, regexpr('<path d="[^"]*"(?! fill="none")', g, perl = TRUE))
  vapply(
    d,
    function(path) {
      num <- as.numeric(regmatches(path, gregexpr("-?[0-9.]+", path))[[1]])
      if (axis == "x") {
        v <- range(num[c(TRUE, FALSE)])
        pn$xscale_lo +
          (mean(v) - pn$px0) / (pn$px1 - pn$px0) * (pn$xscale_hi - pn$xscale_lo)
      } else {
        v <- max(num[c(FALSE, TRUE)])
        pn$yscale_lo +
          (pn$py1 - v) / (pn$py1 - pn$py0) * (pn$yscale_hi - pn$yscale_lo)
      }
    },
    numeric(1),
    USE.NAMES = FALSE
  )
}

test_that("box plots on a date axis draw one box per date, as ggplot2's", {
  skip_if_not_installed("ggplot2")
  p <- vplot(dist_dates) |> mark_boxplot(x = t, y = y)
  expect_no_warning(r <- d2_rects(p))
  g <- ggplot2::ggplot(dist_dates, ggplot2::aes(t, y, group = t)) +
    ggplot2::geom_boxplot()
  gd <- ggplot2::layer_data(g)
  expect_equal(nrow(r), 2L)
  expect_equal(r$xmin, gd$xmin, tolerance = 1e-4)
  expect_equal(r$xmax, gd$xmax, tolerance = 1e-4)
  expect_equal(r$ymin, gd$lower, tolerance = 1e-3)
  expect_equal(r$ymax, gd$upper, tolerance = 1e-3)
})

test_that("box plots on a date axis widen it to their boxes, as ggplot2's", {
  skip_if_not_installed("ggplot2")
  p <- vplot(dist_dates) |> mark_boxplot(x = t, y = y)
  dom <- train_scales(p)$x$domain
  g <- ggplot2::ggplot(dist_dates, ggplot2::aes(t, y, group = t)) +
    ggplot2::geom_boxplot()
  gdom <- ggplot2::layer_scales(g)$x$dimension(ggplot2::expansion(mult = 0.05))
  expect_equal(dom, gdom, tolerance = 1e-6)
  # the boxes lie inside the panel
  r <- d2_rects(p)
  expect_true(all(r$xmin >= dom[1] & r$xmax <= dom[2]))
})

test_that("box plots on a date-time axis sit on their instants", {
  p <- vplot(dist_dates) |> mark_boxplot(x = ct, y = y)
  expect_no_warning(r <- d2_rects(p))
  expect_equal(nrow(r), 2L)
  expect_equal(
    (r$xmin + r$xmax) / 2,
    as.numeric(unique(dist_dates$ct)),
    tolerance = 1e-6
  )
})

test_that("violins, half-eyes and rainclouds on a date axis sit on their dates", {
  days <- as.numeric(unique(dist_dates$t))
  expect_no_warning(
    v <- filled_mids(vplot(dist_dates) |> mark_violin(x = t, y = y))
  )
  expect_equal(v, days, tolerance = 0.05)
  # a half-eye's slab runs right of its date, less than the gap to the next
  cases <- list(
    t = vplot(dist_dates) |> mark_halfeye(x = t, y = y),
    t = vplot(dist_dates) |> mark_raincloud(x = t, y = y),
    ct = vplot(dist_dates) |> mark_halfeye(x = ct, y = y)
  )
  for (k in seq_along(cases)) {
    expect_no_warning(h <- filled_mids(cases[[k]]))
    at <- as.numeric(unique(dist_dates[[names(cases)[k]]]))
    expect_length(h, 2L)
    expect_true(all(h > at & h < at + diff(at)))
  }
})

test_that("ridgelines on a date axis rise from their dates", {
  days <- as.numeric(unique(dist_dates$t))
  expect_no_warning(
    feet <- filled_mids(
      vplot(dist_dates) |> mark_ridgeline(x = y, y = t),
      axis = "y"
    )
  )
  expect_equal(sort(feet), days, tolerance = 0.05)
})
