# Rect geometry of a compiled plot against ggplot2's `layer_data()`, in data
# units, for the position and distribution-mark tests.

# The data-unit edges of layer 1's rects in the first panel, sorted.
d2_rects <- function(p) {
  m <- vellum::vl_scene_model(vellum::as_vellum_scene(p))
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
