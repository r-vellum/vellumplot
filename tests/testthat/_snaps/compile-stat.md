# mark_count() without x or y names the missing aesthetic

    Code
      .build_panels(mark_count(vplot(d), x = g))
    Condition
      Error:
      ! `mark_count()` requires the y aesthetic.
      i It counts the rows at each x and y position; `mark_bar()` counts the rows of each category.

# mark_density() refuses both x and y, as ggplot2

    Code
      build_panels(mark_density(vplot(mtcars), x = mpg, y = hp))
    Condition
      Error:
      ! `mark_density()` must only have an x or y aesthetic.
      i Map x for a density along x, or only y for one along y.

