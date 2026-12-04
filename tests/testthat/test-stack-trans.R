# A stack on a transformed value axis adds the transformed heights and maps
# the ends back, as ggplot2 4.0.3 does (VP-326).

st_data <- function() {
  data.frame(
    g = rep(c("a", "b", "c"), each = 2),
    h = rep(c("p", "q"), 3),
    v = c(10, 100, 3, 30, 5, 2)
  )
}

# the stacked [min, max] spans of layer 1 along `axis`, in data units, sorted
st_spans <- function(p, axis = "y") {
  L <- .resolve_layers(p)[[1]]
  lo <- L$values[[paste0(axis, "min")]]
  hi <- L$values[[paste0(axis, "max")]]
  out <- round(data.frame(lo = pmin(lo, hi), hi = pmax(lo, hi)), 4)
  out <- out[do.call(order, out), ]
  rownames(out) <- NULL
  out
}

# ggplot2's spans along `axis`, mapped back from its transformed space by `inv`
st_gg_spans <- function(g, axis, inv) {
  d <- ggplot2::layer_data(g)
  lo <- inv(d[[paste0(axis, "min")]])
  hi <- inv(d[[paste0(axis, "max")]])
  out <- round(data.frame(lo = pmin(lo, hi), hi = pmax(lo, hi)), 4)
  out <- out[do.call(order, out), ]
  rownames(out) <- NULL
  out
}

test_that("bars stack in log space (VP-326)", {
  d <- st_data()
  s <- st_spans(
    vplot(d) |> mark_bar(x = g, y = v, fill = h) |> scale_y_log10()
  )
  # g = a: q (100) at the bottom, from 1 (log 0) to 100; p (10) on top adds
  # one decade, to 1000
  expect_equal(
    s[s$hi %in% c(100, 1000), ],
    data.frame(lo = c(1, 100), hi = c(100, 1000)),
    ignore_attr = TRUE
  )
})

test_that("stacks on log, sqrt and reversed axes match ggplot2 (VP-326)", {
  skip_if_not_installed("ggplot2")
  d <- st_data()
  aes <- ggplot2::aes
  v_sc <- list(log = scale_y_log10, sqrt = scale_y_sqrt, rev = scale_y_reverse)
  h_sc <- list(log = scale_x_log10, sqrt = scale_x_sqrt, rev = scale_x_reverse)
  g_vsc <- list(
    log = ggplot2::scale_y_log10,
    sqrt = ggplot2::scale_y_sqrt,
    rev = ggplot2::scale_y_reverse
  )
  g_hsc <- list(
    log = ggplot2::scale_x_log10,
    sqrt = ggplot2::scale_x_sqrt,
    rev = ggplot2::scale_x_reverse
  )
  inv <- list(
    log = function(v) 10^v,
    sqrt = function(v) v^2,
    rev = function(v) -v
  )
  for (tr in names(v_sc)) {
    for (pos in c("stack", "fill")) {
      info <- paste(tr, pos)
      expect_equal(
        st_spans(
          vplot(d) |>
            mark_bar(x = g, y = v, fill = h, position = pos) |>
            v_sc[[tr]]()
        ),
        st_gg_spans(
          ggplot2::ggplot(d, aes(g, v, fill = h)) +
            ggplot2::geom_col(position = pos) +
            g_vsc[[tr]](),
          "y",
          inv[[tr]]
        ),
        tolerance = 1e-3,
        info = paste("vertical", info)
      )
      expect_equal(
        st_spans(
          vplot(d) |>
            mark_bar(y = g, x = v, fill = h, position = pos) |>
            h_sc[[tr]](),
          "x"
        ),
        st_gg_spans(
          ggplot2::ggplot(d, aes(v, g, fill = h)) +
            ggplot2::geom_col(position = pos) +
            g_hsc[[tr]](),
          "x",
          inv[[tr]]
        ),
        tolerance = 1e-3,
        info = paste("horizontal", info)
      )
    }
  }
  # stat output stacks there too: counts and a histogram's bins
  m <- mtcars
  m$cyl <- factor(m$cyl)
  m$gear <- factor(m$gear)
  expect_equal(
    st_spans(vplot(m) |> mark_bar(x = cyl, fill = gear) |> scale_y_log10()),
    st_gg_spans(
      ggplot2::ggplot(m, aes(cyl, fill = gear)) +
        ggplot2::geom_bar() +
        ggplot2::scale_y_log10(),
      "y",
      inv$log
    ),
    tolerance = 1e-3
  )
  expect_equal(
    st_spans(
      vplot(m) |>
        mark_histogram(x = mpg, fill = gear, bins = 5) |>
        scale_y_sqrt()
    ),
    st_gg_spans(
      ggplot2::ggplot(m, aes(mpg, fill = gear)) +
        ggplot2::geom_histogram(bins = 5) +
        ggplot2::scale_y_sqrt(),
      "y",
      inv$sqrt
    ),
    tolerance = 1e-3
  )
})

test_that("stacked text sits in its log-space span (VP-326)", {
  skip_if_not_installed("ggplot2")
  d <- st_data()
  L <- .resolve_layers(
    vplot(d) |>
      mark_text(
        x = g,
        y = v,
        label = v,
        group = h,
        position = position_stack(vjust = 0.5)
      ) |>
      scale_y_log10()
  )[[1]]
  g <- ggplot2::layer_data(
    ggplot2::ggplot(d, ggplot2::aes(g, v, label = v, group = h)) +
      ggplot2::geom_text(position = ggplot2::position_stack(vjust = 0.5)) +
      ggplot2::scale_y_log10()
  )
  expect_equal(sort(L$values$y), sort(10^g$y), tolerance = 1e-6)
})

test_that("a histogram on a transformed count axis draws (VP-326)", {
  # the count axis has no data values to train the bins' range on
  for (sc in list(scale_y_log10, scale_y_sqrt)) {
    expect_s3_class(
      as_vellum_scene(
        vplot(mtcars) |> mark_histogram(x = mpg, bins = 5) |> sc()
      ),
      "vellum::vellum_scene"
    )
  }
})

test_that("a height a log axis cannot map is left out, and counted", {
  d <- data.frame(
    g = c("a", "a", "b", "b", "c"),
    h = c("p", "q", "p", "q", "p"),
    v = c(10, -2, 0, 5, 3)
  )
  p <- vplot(d) |> mark_bar(x = g, y = v, fill = h) |> scale_y_log10()
  expect_warning(L <- .build_panels(p), "Removed 2 rows")
  r <- L$panels[[1]]$resolved[[1]]
  # the negative and the zero bar stack as nothing and are not drawn
  expect_true(all(is.na(r$values$ymin[2:3])))
  expect_equal(r$values$ymin[c(1, 4, 5)], c(1, 1, 1))
  expect_equal(r$values$ymax[c(1, 4, 5)], c(10, 5, 3))
})
