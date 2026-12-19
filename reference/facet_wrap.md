# Facet a plot into a grid of panels

`facet_wrap()` lays panels out in a ribbon wrapped into `ncol`/`nrow`;
`facet_grid()` arranges them on a 2-D grid defined by a `rows ~ cols`
formula. Position scales are shared across panels by default (so axes
align); pass `scales = "free_x"`, `"free_y"`, or `"free"` to train them
per panel. Colour, size and the other non-position scales are shared too
(one legend); `resolve_scale(color = "independent")` gives each panel
its own.

## Usage

``` r
facet_wrap(
  plot,
  facets,
  ncol = NULL,
  nrow = NULL,
  scales = c("fixed", "free_x", "free_y", "free"),
  labeller = NULL
)

facet_grid(
  plot,
  rows = NULL,
  cols = NULL,
  scales = c("fixed", "free_x", "free_y", "free"),
  space = c("fixed", "free_x", "free_y", "free"),
  labeller = NULL,
  facets = NULL
)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

- facets:

  For `facet_wrap()`, the faceting variables: a one-sided formula such
  as `~ cyl` (one or more `+`-separated variables),
  [`vars()`](https://r-vellum.github.io/vellumplot/reference/vars.md)
  (`vars(cyl, gear)`) or a character vector of column names
  (`c("cyl", "gear")`). For `facet_grid()`, another name for `rows`,
  kept for code that names it. A column whose name is not syntactic is
  written in backticks in a formula or
  [`vars()`](https://r-vellum.github.io/vellumplot/reference/vars.md)
  (`` ~ `my var` ``), or as it stands in a character vector
  (`"my var"`); a character vector names columns, it is not parsed as
  code. A single string holding a `~`, such as `"am ~ cyl"`, is read as
  a formula, as in ggplot2.

- ncol, nrow:

  Number of columns/rows for `facet_wrap()`. With neither, the panels
  lie as ggplot2's `wrap_dims()` lays them out (three in a row, four in
  a 2 x 2 grid). The grid keeps only the columns its panels reach, as in
  ggplot2: two panels with `ncol = 3` lie in one row of two. With both,
  `ncol` sets the columns, and `ncol * nrow` below the number of panels
  is an error, as in ggplot2.

- scales:

  One of `"fixed"` (default), `"free_x"`, `"free_y"`, `"free"`.
  `"free_x"` frees the horizontal axis and `"free_y"` the vertical one,
  so under
  [`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
  `"free_x"` frees the `y` scale, as in ggplot2.

- labeller:

  How to label the facet strips: a labeller such as
  [`label_both()`](https://r-vellum.github.io/vellumplot/reference/labellers.md),
  [`label_value()`](https://r-vellum.github.io/vellumplot/reference/labellers.md)
  or
  [`label_wrap_gen()`](https://r-vellum.github.io/vellumplot/reference/labellers.md),
  a named character vector looking values up (`c("4" = "Four")`), or a
  function from values to labels (see
  [`as_labeller()`](https://r-vellum.github.io/vellumplot/reference/labellers.md)).
  The default, `NULL`, shows the values, several variables on one side
  joined by `", "`.

- rows, cols:

  For `facet_grid()`, as in ggplot2: `rows` is a two-sided formula
  `rows ~ cols` (use `.` for no faceting on a side), or the row
  variables as
  [`vars()`](https://r-vellum.github.io/vellumplot/reference/vars.md) or
  a character vector of column names; `cols` the column variables as
  [`vars()`](https://r-vellum.github.io/vellumplot/reference/vars.md) or
  a character vector, when `rows` is not a formula. `scales`, `space`
  and `labeller` come after them, so name them.

- space:

  For `facet_grid()`, one of `"fixed"` (default: every panel the same
  size), `"free_x"`, `"free_y"` or `"free"`: a free direction sizes each
  column's width (each row's height) by the range of its scale, so one
  data unit takes the same room in every panel, as in ggplot2. Pair it
  with the matching free `scales`; with shared scales every range is the
  same. It cannot be combined with a theme `aspect.ratio` or
  [`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md).

## Value

The modified
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md).

## Long strip labels

A plain strip label wider than its strip wraps onto several lines, and
the strip grows to hold them (see `strip.clip` in
[`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)).
The wrapping is decided when the plot is compiled, from the width it is
drawn at: its `width`
([`vplot()`](https://r-vellum.github.io/vellumplot/reference/vplot.md),
6 inches by default) or, in a composition, its cell's share of the
composition's width. A compiled scene is laid out once, so the strips
cannot grow later from the size an image is shown at; set the `width`
you render at. Some labels never wrap: rich labels (from a labeller that
returns them), the rotated row strips of `facet_grid()`, labels with
`strip.clip = "off"`, and labels whose wrapped strips would take more
than a quarter of the plot's height. Wrap those yourself with
`labeller = label_wrap_gen()` or a `"\n"` in the label.

## See also

[labellers](https://r-vellum.github.io/vellumplot/reference/labellers.md)

## Examples

``` r
vplot(mtcars) |> mark_point(x = wt, y = mpg) |> facet_wrap(~cyl)

vplot(mtcars) |> mark_point(x = wt, y = mpg) |> facet_grid(am ~ cyl)

vplot(mtcars) |>
  mark_point(x = wt, y = mpg) |>
  facet_grid(vars(am), vars(cyl))


# a column whose name is not syntactic
d <- data.frame(x = 1:4, y = 1:4, `fuel type` = c("a", "a", "b", "b"),
  check.names = FALSE)
vplot(d) |> mark_point(x = x, y = y) |> facet_wrap(vars(`fuel type`))

vplot(d) |> mark_point(x = x, y = y) |> facet_wrap("fuel type")

vplot(mtcars) |>
  mark_point(x = wt, y = mpg) |>
  facet_grid(am ~ cyl, labeller = label_both)
```
