# a margin is millimetres, or a ggplot2 margin() converted from points

    Code
      element_text(margin = "a")
    Condition
      Error in `element_text()`:
      ! `margin` must be 1, 2 or 4 non-negative numbers of millimetres (top, right, bottom, left), or a `ggplot2::margin()`.
      x Got "a".
    Code
      element_text(margin = -1)
    Condition
      Error in `element_text()`:
      ! `margin` must be 1, 2 or 4 non-negative numbers of millimetres (top, right, bottom, left), or a `ggplot2::margin()`.
      x Got -1.
    Code
      element_text(margin = c(1, NA, 1, 1))
    Condition
      Error in `element_text()`:
      ! `margin` must be 1, 2 or 4 non-negative numbers of millimetres (top, right, bottom, left), or a `ggplot2::margin()`.
      x Got 1, NA, 1, and 1.
    Code
      element_text(margin = 1:3)
    Condition
      Error in `element_text()`:
      ! `margin` must be 1, 2 or 4 non-negative numbers of millimetres (top, right, bottom, left), or a `ggplot2::margin()`.
      x Got 1, 2, and 3.
    Code
      element_text(margin = grid::unit(1, "npc"))
    Condition
      Error in `element_text()`:
      ! `margin` must be in absolute units such as "pt" or "mm", not "npc".
    Code
      element_text(margin = grid::unit(-1, "pt"))
    Condition
      Error in `element_text()`:
      ! `margin` must be 1, 2 or 4 non-negative numbers of millimetres (top, right, bottom, left), or a `ggplot2::margin()`.
      x Got -0.35.

