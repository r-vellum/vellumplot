# Plots and scene shortcuts that many tests start from.

# The scatter of mtcars' weight against mileage; `...` goes to vplot()
# (e.g. `width`, `height`).
cars_pts <- function(...) vplot(mtcars, ...) |> mark_point(x = wt, y = mpg)

# The scene model of a plot or composition (`...` to vellum::scene_model()).
scene_model_of <- function(x, ...) {
  vellum::scene_model(vellum::as_vellum_scene(x), ...)
}
