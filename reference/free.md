# Free a composition cell from the alignment of its neighbours

In a composition the panels of neighbouring cells line up: their axis
and title tracks are shared, so a cell with long tick labels moves the
panel of every cell beside it. `free()` takes a cell out of that
alignment: it is laid out on its whole cell area (axis tracks included)
as a plot on its own, and its neighbours stay aligned with each other.
This is patchwork's `free()`.

## Usage

``` r
free(x, type = c("panel", "label", "space"), side = "trbl")
```

## Arguments

- x:

  A plot
  ([`vplot()`](https://r-vellum.github.io/vellumplot/reference/vplot.md))
  or a composition
  ([`concat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  and friends). A freed composition is laid out on its cell as one
  block. A spacer
  ([`plot_spacer()`](https://r-vellum.github.io/vellumplot/reference/plot_spacer.md))
  is returned as it is.

- type:

  What to free. Only `"panel"` (the default) is supported: the cell's
  panel no longer aligns with its neighbours'. patchwork's `"label"`
  (axis titles beside the cell's own tick labels) and `"space"` (axes
  that take no room) are not supported yet.

- side:

  The sides to free, any of `"t"`, `"r"`, `"b"` and `"l"` in one string.
  A cell freed with `type = "panel"` must be freed on all four sides
  (`"trbl"`, the default), possibly over several `free()` calls; freeing
  some sides only is not supported yet.

## Value

A freed cell, for
[`concat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
[`hconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
[`vconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
or
[`wrap_plots()`](https://r-vellum.github.io/vellumplot/reference/concat.md).
Drawn on its own it is `x`. Freeing a side `x` already frees replaces
that side's setting, with a warning, as in patchwork.

## Examples

``` r
a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
b <- vplot(mtcars) |>
  mark_point(x = hp, y = disp * 1000) |>
  labs(y = "displacement (a long title)")
# b's long y labels push a's panel right ...
vconcat(a, b)

# ... unless b is freed
vconcat(a, free(b))
```
