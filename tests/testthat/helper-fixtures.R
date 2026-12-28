# Plots and scene shortcuts that many tests start from.

# The scatter of mtcars' weight against mileage; `...` goes to vplot()
# (e.g. `width`, `height`).
cars_pts <- function(...) vplot(mtcars, ...) |> mark_point(x = wt, y = mpg)

# The scene model of a plot or composition (`...` to vellum::vl_scene_model()).
scene_model_of <- function(x, ...) {
  vellum::vl_scene_model(vellum::as_vellum_scene(x), ...)
}

# The values a plot's layer `i` draws in its first panel, after its stat.
drawn_values <- function(p, i = 1L) {
  .build_panels(p)$panels[[1]]$resolved[[i]]$values
}

# The data panels of a plot or composition's scene model, one row each.
panels_of <- function(x) {
  sm <- scene_model_of(x)
  sm$panels[grepl("panel-", sm$panels$name), , drop = FALSE]
}

# The first panel of a plot as drawn in its SVG: its box (`panel`, px: left,
# top, right, bottom) and the tick segments its axes draw (`ticks`, one row
# each: the side it ticks, its length in mm, its stroke colour, and its ends
# in px, `x0`, `y0` on the panel edge and `x1`, `y1`, so a tick drawn out of
# the panel has `y1 > y0` at the bottom and `x1 < x0` at the left).
panel_ticks <- function(p) {
  svg <- vellum::vl_scene_svg(vellum::as_vellum_scene(p))
  pan <- regmatches(
    svg,
    regexpr('<g data-vellum-pan="panel-1-1">.*?<g data-vellum-id', svg)
  )
  num <- function(s) as.numeric(strsplit(trimws(s), "[ ,]+")[[1]])
  bg <- regmatches(pan, regexpr('<path d="[^"]*"', pan))
  bg <- num(gsub('[MLZ]|<path d=|"', " ", bg))
  box <- c(
    min(bg[c(1, 3, 5, 7)]),
    min(bg[c(2, 4, 6, 8)]),
    max(bg[c(1, 3, 5, 7)]),
    max(bg[c(2, 4, 6, 8)])
  )
  # the axis groups ("axis-x-3", "axis-y2-3", ...; not the axis titles), each
  # up to the next named group
  chunks <- strsplit(svg, '<g data-vellum-panel="', fixed = TRUE)[[1]]
  axes <- chunks[grepl("^([a-z0-9-]*-)?axis-[xy]2?-[0-9]", chunks)]
  paths <- unlist(lapply(axes, function(a) {
    regmatches(
      a,
      gregexpr('<g role="presentation"><path d="[^"]*"[^>]*stroke="[^"]*"', a)
    )[[1]]
  }))
  near <- function(a, b) abs(a - b) < 0.5
  rows <- lapply(paths, function(tk) {
    d <- sub('.*d="([^"]*)".*', "\\1", tk)
    col <- sub('.*stroke="([^"]*)"$', "\\1", tk)
    segs <- strsplit(trimws(d), "M")[[1]]
    segs <- segs[nzchar(trimws(segs))]
    do.call(
      rbind,
      lapply(segs, function(s) {
        v <- num(gsub("L", " ", s))
        side <- if (v[1] == v[3]) {
          if (near(v[2], box[4])) {
            "bottom"
          } else if (near(v[2], box[2])) {
            "top"
          }
        } else if (v[2] == v[4]) {
          if (near(v[1], box[1])) {
            "left"
          } else if (near(v[1], box[3])) {
            "right"
          }
        }
        if (is.null(side)) {
          return(NULL)
        }
        data.frame(
          side = side,
          mm = round(sqrt((v[3] - v[1])^2 + (v[4] - v[2])^2) * 25.4 / 96, 2),
          col = col,
          x0 = v[1],
          y0 = v[2],
          x1 = v[3],
          y1 = v[4]
        )
      })
    )
  })
  list(panel = box, ticks = do.call(rbind, rows))
}

# The SVG of a plot, with the per-render accessible-description counter ids
# (`vl<n>-d`) normalised so two renders of the same plot compare equal.
rt_svg <- function(p) {
  gsub("vl[0-9]+", "vl", vellum::vl_scene_svg(vellum::as_vellum_scene(p)))
}
