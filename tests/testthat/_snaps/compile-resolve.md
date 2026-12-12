# a mapping of neither length 1 nor the row count aborts, as in ggplot2

    Code
      vellum::as_vellum_scene(mark_point(vplot(mtcars), x = wt, y = c(1, 2, 3)))
    Condition
      Error:
      ! Aesthetics must be either length 1 or the same as the data (32).
      x Fix the following mapping of layer 1 (a point mark): `y` (length 3).
      i Map a column of the data, or compute the values in the data first.

