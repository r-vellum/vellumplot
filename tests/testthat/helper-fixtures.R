# Plots and scene shortcuts that many tests start from.

# The scatter of mtcars' weight against mileage; `...` goes to vplot()
# (e.g. `width`, `height`).
cars_pts <- function(...) vplot(mtcars, ...) |> mark_point(x = wt, y = mpg)

# The scene model of a plot or composition (`...` to vellum::scene_model()).
scene_model_of <- function(x, ...) {
  vellum::scene_model(vellum::as_vellum_scene(x), ...)
}

# The first panel of a plot as drawn in its SVG: its box (`panel`, px: left,
# top, right, bottom) and its axis tick segments (`ticks`, one row each: the
# side it ticks, its length in mm and its stroke colour).
panel_ticks <- function(p) {
  svg <- vellum::scene_svg(vellum::as_vellum_scene(p))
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
  paths <- regmatches(
    pan,
    gregexpr('<g role="presentation"><path d="[^"]*"[^>]*stroke="[^"]*"', pan)
  )[[1]]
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
          if (abs(v[2] - box[4]) < abs(v[2] - box[2])) "bottom" else "top"
        } else {
          if (abs(v[1] - box[1]) < abs(v[1] - box[3])) "left" else "right"
        }
        data.frame(
          side = side,
          mm = round(sqrt((v[3] - v[1])^2 + (v[4] - v[2])^2) * 25.4 / 96, 2),
          col = col
        )
      })
    )
  })
  list(panel = box, ticks = do.call(rbind, rows))
}
