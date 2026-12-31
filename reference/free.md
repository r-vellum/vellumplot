# Free a composition cell from the alignment of its neighbours

In a composition the panels of neighbouring cells line up: their axis
and title tracks are shared, so a cell with long tick labels moves the
panel of every cell beside it, and its axis titles sit at the outer edge
of those shared tracks. `free()` loosens that for one cell, as
patchwork's `free()` does.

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

  What to free:

  - `"panel"` (the default): the cell's panel no longer aligns with its
    neighbours' on the freed sides. Freed on all four sides, it is laid
    out on its whole cell area (axis tracks included) as a plot on its
    own, and its neighbours stay aligned with each other. Freed on some
    sides only, a plot keeps its panel edges aligned on the other sides,
    and on each freed side its panel reaches to the edge of its cell
    area less its own axis, titles and legend there, which take no room
    in the tracks its neighbours share:
    `vconcat(a, free(b, side = "l"))` lines up the right edges of `a`'s
    and `b`'s panels, and `b`'s left edge sits next to its own y axis.
    Its panel then takes the share of the grid a panel gets less its own
    tracks on the freed sides, so it may come out smaller than its
    neighbours', as in patchwork. Where that would leave it less than
    the least panel size, its share grows out of the other rows' or
    columns' panels, down to their own least size and keeping the ratio
    of their `widths` or `heights`, before the composition leaves out
    titles or labels for it.

  - `"label"`: the panel stays aligned, but the axis title on each freed
    side sits next to the cell's own tick labels, not at the outer edge
    of the tracks its neighbours' wider labels take.

  - `"space"`: the panel stays aligned, but the axis (tick labels and
    title) on each freed side takes no room in the tracks it shares with
    its neighbours: they are sized by the other cells, and the axis
    reaches past them into the room beside them. Nothing keeps it clear
    of what lies there: it can draw over the neighbouring cell's panel,
    or, on a cell at the edge of the grid, past the figure margin and
    off the page.

  `"label"` and `"space"` act on the cell's outermost axis on each side.
  A cell laid out on its own block of the grid is not changed by them,
  for example a polar, map or fixed-aspect plot, a plot without layers,
  a marginal plot beside a secondary axis on its side, a marginal plot
  freed with `type = "panel"` on some sides, or a nested composition. A
  plot whose `design` area spans several rows or columns takes such a
  block when it is freed with `"label"` or `"space"`; freed with
  `"panel"` on some sides, it stays aligned on the others.

- side:

  The sides to free, any of `"t"`, `"r"`, `"b"` and `"l"` in one string.
  Sides freed over several `free()` calls combine, and a cell may free
  some sides with one type and others with another. A composition (a
  plot with insets included) freed with `type = "panel"` must be freed
  on all four sides (`"trbl"`, the default): freeing some of its sides
  only is an error.

## Value

A freed cell, for
[`concat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
[`hconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
[`vconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
or
[`wrap_plots()`](https://r-vellum.github.io/vellumplot/reference/concat.md).
Drawn on its own it is `x`. The settings are kept per side: freeing
other sides of a freed cell adds them, and freeing a side `x` already
frees replaces that side's setting, with a warning, as in patchwork.
`free()` acts on the cells of a composition only: a freed plot an inset
is placed on (`inset(free(x), p)`) or placed as an inset is drawn as
`x`.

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

# b's panel free on the left only: the right edges still line up
vconcat(a, free(b, side = "l"))

# a's y title next to its own labels, the panels still aligned
vconcat(free(a, "label", "l"), b)
```
