# an out-of-range size or dpi is reported by its value, a wrong type by its type

    Code
      render_plot(p, f, dpi = -1)
    Condition
      Error in `render_plot()`:
      ! `dpi` must be a finite positive number, not -1.
    Code
      render_plot(p, f, width = 0)
    Condition
      Error in `render_plot()`:
      ! `width` must be a finite positive number, not 0.
    Code
      render_plot(p, f, height = Inf)
    Condition
      Error in `render_plot()`:
      ! `height` must be a finite positive number, not Inf.
    Code
      render_plot(p, f, dpi = "hi")
    Condition
      Error in `render_plot()`:
      ! `dpi` must be a single positive number, not a string.
    Code
      vplot(mtcars, width = NA)
    Condition
      Error in `vplot()`:
      ! `width` must be a single positive number, not `NA`.

