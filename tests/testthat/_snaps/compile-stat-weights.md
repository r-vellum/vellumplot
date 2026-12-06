# a value that overflows the transform says so

    Code
      vellumplot:::.build_panels(p)
    Condition
      Error:
      ! The x values overflow the scale transform.
      x 800 maps to infinity, too large to draw.
      i Use a transform that keeps the values finite, or rescale them.

