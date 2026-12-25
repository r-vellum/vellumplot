# passing point_padding or seed to a text mark warns that it is ignored

    Code
      invisible(mark_text(p, x = wt, y = mpg, label = "a", point_padding = 2, seed = 1))
    Condition
      Warning:
      `mark_text()` ignores `point_padding` and `seed`.
      i The repel solver is deterministic and pads every label by `box_padding`; set `box_padding` to keep labels further apart.

