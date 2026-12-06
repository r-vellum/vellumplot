# mark_count() without x or y names the missing aesthetic

    Code
      .build_panels(mark_count(vplot(d), x = g))
    Condition
      Error:
      ! `mark_count()` requires the y aesthetic.
      i It counts the rows at each x and y position; `mark_bar()` counts the rows of each category.

