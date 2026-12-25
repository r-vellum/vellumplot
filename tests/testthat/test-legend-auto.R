# `theme(legend.position = "auto")`: the legend inside the panels where the
# marks leave room, else on the right.

auto_cars <- vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = factor(cyl)) |>
  theme(legend.position = "auto")

# The legend placement the resolved theme of `p` asks for.
placed <- function(p) {
  rt <- vellumplot:::.resolve_theme(
    vellumplot:::.theme_of(vellumplot:::.resolve_auto_legend(p))
  )
  list(
    position = rt[["legend.position"]],
    inside = rt[["legend.position.inside"]]
  )
}

# An ink matrix of `ny` x `nx` pixels over a `w` x `h` mm panel area.
ink_of <- function(ny = 40, nx = 60, w = 60, h = 40) {
  structure(matrix(FALSE, ny, nx), w = w, h = h)
}

test_that("theme() takes legend.position = 'auto'", {
  expect_no_error(theme(auto_cars, legend.position = "auto"))
  expect_snapshot(error = TRUE, theme(auto_cars, legend.position = "best"))
})

test_that("an auto legend goes inside the panel's empty top-right corner", {
  expect_identical(
    placed(auto_cars),
    list(position = "inside", inside = c(1, 1))
  )
  # drawn over the panel, in its top-right corner
  pn <- scene_model_of(auto_cars)$panels
  leg <- pn[pn$name == "legend", ]
  pan <- pn[pn$name == "panel-1-1", ]
  expect_true(leg$x1 <= pan$x1 && leg$y0 >= pan$y0)
  expect_gt(leg$x0, (pan$x0 + pan$x1) / 2)
  expect_lt(leg$y1, (pan$y0 + pan$y1) / 2)
})

test_that("an auto legend takes the first clear corner", {
  # mpg falling with wt leaves the top right clear; plotted against -wt
  # the top right is full and the top left clear
  flipped <- vplot(mtcars) |>
    mark_point(x = -wt, y = mpg, color = factor(cyl)) |>
    theme(legend.position = "auto")
  expect_identical(placed(flipped)$inside, c(0, 1))
})

test_that("an auto legend finds room beside lines, areas and polygons", {
  set.seed(1)
  walk <- data.frame(t = 1:100, v = cumsum(rnorm(100)))
  line <- vplot(walk) |>
    mark_line(x = t, y = v, color = v > 0) |>
    theme(legend.position = "auto")
  expect_identical(placed(line), list(position = "inside", inside = c(0, 1)))
  expect_no_error(vellum::as_vellum_scene(line))
  hills <- data.frame(
    x = c(1, 2, 3, 1, 2, 3),
    y = c(1, 3, 2, 2, 1, 3),
    g = rep(c("a", "b"), each = 3)
  )
  area <- vplot(hills) |>
    mark_area(x = x, y = y, fill = g) |>
    theme(legend.position = "auto")
  expect_identical(placed(area)$position, "inside")
  # two squares filling the panel's height, with a gap between them: the
  # gap's top takes the legend
  squares <- data.frame(
    x = c(0, 1, 1, 0, 2, 3, 3, 2),
    y = c(0, 0, 1, 1, 0, 0, 1, 1),
    id = rep(c("a", "b"), each = 4)
  )
  poly <- vplot(squares) |>
    mark_polygon(x = x, y = y, fill = id, group = id) |>
    theme(legend.position = "auto")
  expect_identical(placed(poly), list(position = "inside", inside = c(0.5, 1)))
  skip_if_not_installed("sf")
  sq <- function(x0) {
    sf::st_polygon(list(rbind(
      c(x0, 0),
      c(x0 + 1, 0),
      c(x0 + 1, 1),
      c(x0, 1),
      c(x0, 0)
    )))
  }
  shapes <- sf::st_sf(id = c("a", "b"), geometry = sf::st_sfc(sq(0), sq(2)))
  map <- vplot(shapes) |>
    mark_sf(fill = id) |>
    theme(legend.position = "auto")
  expect_identical(placed(map)$position, "inside")
  expect_no_error(vellum::as_vellum_scene(map))
})

test_that("an auto legend with no clear spot goes on the right", {
  grid <- expand.grid(x = 1:20, y = 1:20)
  grid$z <- grid$x * grid$y
  full <- vplot(grid) |>
    mark_tile(x = x, y = y, fill = z) |>
    theme(legend.position = "auto")
  expect_identical(placed(full)$position, "right")
  pk <- solved_plan(full, page = c(6, 4))$lay$legend_packs$right
  expect_length(pk$guides, 1L)
})

test_that("a plot with no legend keeps its auto position harmlessly", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    theme(legend.position = "auto")
  expect_identical(placed(p)$position, "right")
  expect_no_error(vellum::as_vellum_scene(p))
})

test_that("a faceted plot's auto legend is placed on the panel area as a whole", {
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = factor(gear)) |>
    facet_wrap(~cyl, ncol = 2) |>
    theme(legend.position = "auto")
  at <- placed(p)
  expect_identical(at$position, "inside")
  # (the top-right panel's corner is clear)
  expect_identical(at$inside, c(1, 1))
})

test_that("an auto legend in a composition's cell goes on the right", {
  comp <- concat(auto_cars, auto_cars)
  pn <- scene_model_of(comp)$panels
  leg <- pn[pn$name == "legend", ]
  expect_identical(nrow(leg), 1L)
  # the collected legend sits right of every cell's panel
  expect_gte(leg$px0, max(pn$px1[grepl("panel", pn$name)]))
})

test_that("the spot search tries the corners, then the edges, then any clear spot", {
  box <- c(10, 8)
  ink <- ink_of()
  expect_identical(vellumplot:::.auto_legend_spot(ink, box), c(1, 1))
  ink[1:12, ] <- TRUE # the top band is inked
  expect_identical(vellumplot:::.auto_legend_spot(ink, box), c(0, 0))
  ink[29:40, ] <- TRUE # and the bottom band
  expect_identical(vellumplot:::.auto_legend_spot(ink, box), c(0, 0.5))
  ink[, 1:12] <- TRUE
  ink[, 49:60] <- TRUE
  ink[13:28, 25:36] <- TRUE # the left, right and centre too
  at <- vellumplot:::.auto_legend_spot(ink, box)
  expect_length(at, 2L)
  expect_true(all(at > 0 & at < 1))
  ink[] <- TRUE
  expect_null(vellumplot:::.auto_legend_spot(ink, box))
  # a box larger than the area fits nowhere
  expect_null(vellumplot:::.auto_legend_spot(ink_of(), c(70, 8)))
})

test_that("an animation places its auto legend once and keeps it in every frame", {
  a <- suppressMessages(animate(
    auto_cars |> transition_states(gear),
    nframes = 3
  ))
  boxes <- lapply(a@scenes, function(s) {
    pn <- vellum::vl_scene_model(s)$panels
    unlist(pn[pn$name == "legend", c("px0", "py0", "px1", "py1")])
  })
  expect_length(boxes[[1]], 4L)
  for (b in boxes[-1]) {
    expect_equal(b, boxes[[1]])
  }
  # inside the panel, where the whole plot leaves room
  pn <- vellum::vl_scene_model(a@scenes[[1]])$panels
  pan <- pn[pn$name == "panel-1-1", ]
  expect_lte(boxes[[1]][["px1"]], pan$px1 + 0.01)
})
