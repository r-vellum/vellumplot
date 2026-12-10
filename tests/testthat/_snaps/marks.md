# an unnamed argument in a mark's dots errors naming the mark and its position

    Code
      mark_point(vplot(mtcars), x = wt, y = mpg, 3)
    Condition
      Error in `mark_point()`:
      ! Every argument in `...` of `mark_point()` must be named.
      x Unnamed argument at position 3 (`3`) of `...`.
      i Name each encoding or setting, for example `size = 3` or `color = cyl`.
    Code
      mark_line(vplot(mtcars), wt, mpg)
    Condition
      Error in `mark_line()`:
      ! Every argument in `...` of `mark_line()` must be named.
      x Unnamed arguments at positions 1 (`wt`) and 2 (`mpg`) of `...`.
      i Name each encoding or setting, for example `size = 3` or `color = cyl`.

