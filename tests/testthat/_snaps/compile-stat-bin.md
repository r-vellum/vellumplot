# a histogram of a discrete position aborts

    Code
      as_vellum_scene(mark_histogram(vplot(m), x = cyl))
    Condition
      Error:
      ! `mark_histogram()` requires a continuous x aesthetic.
      x The x aesthetic is discrete.
      i Perhaps you want `mark_bar()`, which counts each category?

---

    Code
      as_vellum_scene(mark_histogram(vplot(m), y = cyl))
    Condition
      Error:
      ! `mark_histogram()` requires a continuous y aesthetic.
      x The y aesthetic is discrete.
      i Perhaps you want `mark_bar()`, which counts each category?

# a histogram with both x and y aborts

    Code
      as_vellum_scene(mark_freqpoly(vplot(mtcars), x = mpg, y = wt))
    Condition
      Error:
      ! `mark_freqpoly()` must only have an x or y aesthetic.
      i It counts the values of one position and puts the counts on the other.

