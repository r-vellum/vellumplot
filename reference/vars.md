# Quote faceting variables

`vars()` quotes the variables
[`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
and
[`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
facet by, as ggplot2's `vars()`: column names or expressions evaluated
in the data. A column whose name is not syntactic goes in backticks
(`` vars(`my var`) ``). A name given to an argument
(`vars(Cylinders = cyl)`) is the variable's name in the strip labels
([`label_both()`](https://r-vellum.github.io/vellumplot/reference/labellers.md)).
The object is the same as ggplot2's and dplyr's `vars()`, so code ported
from ggplot2 works unchanged with either.

## Usage

``` r
vars(...)
```

## Arguments

- ...:

  Variables or expressions, evaluated in the data when the plot is
  drawn.

## Value

A list of quosures.

## Examples

``` r
vplot(mtcars) |> mark_point(x = wt, y = mpg) |> facet_wrap(vars(cyl, am))
```
