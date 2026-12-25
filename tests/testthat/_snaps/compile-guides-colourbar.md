# a label.position across the bar's direction is an error, as in ggplot2

    Code
      vellum::as_vellum_scene(guides(cbar_base, color = guide_colourbar(
        label.position = "top")))
    Condition
      Error:
      ! On a vertical colour bar, `label.position` must be "right" or "left", not "top".
      i Give `guide_colourbar(label.position = )` a side of the bar, or the guide `direction = "horizontal"`.
    Code
      vellum::as_vellum_scene(guides(theme(cbar_base, legend.position = "bottom"),
      color = guide_colourbar(label.position = "left")))
    Condition
      Error:
      ! On a horizontal colour bar, `label.position` must be "top" or "bottom", not "left".
      i Give `guide_colourbar(label.position = )` a side of the bar, or the guide `direction = "vertical"`.
    Code
      vellum::as_vellum_scene(guides(scale_color_binned(cbar_base), color = guide_coloursteps(
        label.position = "bottom")))
    Condition
      Error:
      ! On a vertical colour bar, `label.position` must be "right" or "left", not "bottom".
      i Give `guide_coloursteps(label.position = )` a side of the bar, or the guide `direction = "horizontal"`.

# the label.position error names a guide's own position and suggests a direction

    Code
      vellum::as_vellum_scene(guides(theme(cbar_base, legend.position = "bottom"),
      color = guide_colourbar(label.position = "top", position = "right")))
    Condition
      Error:
      ! On a vertical colour bar, `label.position` must be "right" or "left", not "top".
      i The guide's own `position = "right"` makes the bar vertical: give `guide_colourbar(label.position = )` a side of it, or the guide `direction = "horizontal"`.
    Code
      vellum::as_vellum_scene(guides(theme(cbar_base, legend.position = "inside"),
      color = guide_colourbar(label.position = "bottom")))
    Condition
      Error:
      ! On a vertical colour bar, `label.position` must be "right" or "left", not "bottom".
      i Give `guide_colourbar(label.position = )` a side of the bar, or the guide `direction = "horizontal"`.

