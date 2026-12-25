# legend.key.width and legend.key.height inherit legend.key.size and are checked

    Code
      theme(key_fill, legend.key.width = -1)
    Condition
      Error in `theme()`:
      ! legend.key.width must be a single non-negative number (mm).
    Code
      theme(key_fill, legend.key.height = "tall")
    Condition
      Error in `theme()`:
      ! legend.key.height must be a single non-negative number (mm).

