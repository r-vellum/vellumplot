# the legend guides take a direction and check it

    Code
      guide_legend(direction = "up")
    Condition
      Error in `guide_legend()`:
      ! `direction` must be "horizontal", "vertical" or `NULL`.
    Code
      guide_colourbar(direction = c("horizontal", "vertical"))
    Condition
      Error in `.guide_bar()`:
      ! `direction` must be "horizontal", "vertical" or `NULL`.

# theme(legend.direction = ) takes horizontal, vertical or NULL

    Code
      theme(dir_base, legend.direction = "up")
    Condition
      Error in `theme()`:
      ! legend.direction must be "horizontal" or "vertical", or `NULL`.

# a colour bar's label.position is checked against its own direction

    Code
      vellum::as_vellum_scene(guides(dir_base, color = guide_colourbar(direction = "horizontal",
        label.position = "left")))
    Condition
      Error:
      ! On a horizontal colour bar, `label.position` must be "top" or "bottom", not "left".
      i The guide's own `direction = "horizontal"` makes the bar horizontal: give `guide_colourbar(label.position = )` a side of it, or the guide `direction = "vertical"`.
    Code
      vellum::as_vellum_scene(guides(theme(dir_base, legend.direction = "horizontal"),
      color = guide_colourbar(label.position = "right")))
    Condition
      Error:
      ! On a horizontal colour bar, `label.position` must be "top" or "bottom", not "right".
      i `theme(legend.direction = "horizontal")` makes the bar horizontal: give `guide_colourbar(label.position = )` a side of it, or the guide `direction = "vertical"`.

