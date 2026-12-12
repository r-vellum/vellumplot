# mark_pie and mark_donut without a value abort naming `value`

    Code
      mark_pie(vplot(mtcars), fill = factor(cyl))
    Condition
      Error in `mark_pie()`:
      ! `mark_pie()` needs a `value` for the slice sizes.
      i Map `value` to a column, e.g. `mark_pie(value = n, fill = part)`.
      i To count rows per slice, count them first, e.g. with `dplyr::count()`.

---

    Code
      mark_donut(vplot(mtcars), value = NULL, fill = factor(cyl))
    Condition
      Error in `mark_donut()`:
      ! `mark_donut()` needs a `value` for the slice sizes.
      i Map `value` to a column, e.g. `mark_donut(value = n, fill = part)`.
      i To count rows per slice, count them first, e.g. with `dplyr::count()`.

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

