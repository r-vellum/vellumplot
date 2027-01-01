# plot_svg() draws a freed plot and refuses an animation or an object vellum cannot draw

    Code
      plot_svg(a)
    Condition
      Error in `plot_svg()`:
      ! `plot_svg()` draws a still, and `plot` is an animation.
      i Write the animation as an SVG file with `anim_save("file.svg", animation)`, or one of its frames with `anim_frame()`.
    Code
      plot_svg(1:3)
    Condition
      Error in `plot_svg()`:
      ! `plot` must be a <PlotSpec>, <PlotComposition> or <VTable>, not an integer vector.
      i A ggplot, a grid grob or a vellum scene also works.
    Code
      plot_svg(p, scaling = "Fit")
    Condition
      Error in `plot_svg()`:
      ! `scaling` must be one of "fixed" or "fit", not "Fit".
      i Did you mean "fit"?

# plot_data_uri() names itself when it refuses its plot

    Code
      plot_data_uri(1, "png")
    Condition
      Error in `plot_data_uri()`:
      ! `plot` must be a <PlotSpec>, <PlotComposition> or <VTable>, not a number.
      i A ggplot, a grid grob or a vellum scene also works.
    Code
      plot_data_uri(a)
    Condition
      Error in `plot_data_uri()`:
      ! `plot_data_uri(format = "svg")` draws a still, and `plot` is an animation.
      i Use `format = "png"` for an animated PNG, or `anim_frame()` for one of its frames.

