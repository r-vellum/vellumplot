# theme(legend.box = ) and legend.box.just are checked

    Code
      theme(box_base, legend.box = "diagonal")
    Condition
      Error in `theme()`:
      ! legend.box must be "horizontal" or "vertical", or `NULL`.
    Code
      theme(box_base, legend.box.just = "middle")
    Condition
      Error in `theme()`:
      ! legend.box.just must be a numeric `c(x, y)` (0-1), or "center", "left", "right", "top", "bottom" (or a pair such as `c("left", "top")`).

