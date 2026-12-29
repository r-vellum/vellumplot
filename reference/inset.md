# Overlay a plot as an inset

Place `plot` as an inset over `base`, positioned by fractional
coordinates (0–1) of the chosen reference box. Returns a 1-cell
`PlotComposition` carrying the inset (compose it further or render
directly).

## Usage

``` r
inset(
  base,
  plot,
  left = 0.6,
  bottom = 0.6,
  right = 0.98,
  top = 0.98,
  align_to = c("panel", "plot", "full"),
  on_top = TRUE,
  shadow = NULL
)
```

## Arguments

- base:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md)
  or `PlotComposition` to draw underneath.

- plot:

  The
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md)
  to overlay.

- left, bottom, right, top:

  Inset position as fractions (0–1).

- align_to:

  Reference box the fractions are measured in, as in patchwork's
  `inset_element()`:

  - `"panel"` (default): the base plot's panel area. For a faceted plot
    this is the area spanned by all panels (from the first panel to the
    last, the strips and gaps between them included).

  - `"plot"`: the base plot without its title, subtitle, caption and
    tag, axes and legends included (inside the plot margin).

  - `"full"`: the whole `base` cell, plot margin included.

  When `base` is a composition of several plots there is no single plot
  to align to, and every inset is placed in the whole figure (`"full"`).

  When the result of `inset()` is a cell of a larger composition
  (`hconcat(a, inset(b, x))`), `b` aligns with its neighbours like any
  cell and the inset is drawn over it, so it never moves the alignment.
  The reference box is then read from the composition's grid: `"panel"`
  is `b`'s panel area, `"plot"` its cell area (its row and column of the
  grid) without the title, subtitle, caption and tag rows of its row,
  and `"full"` the whole cell area. A legend the composition collects
  from `b` leaves its cell, so it is no longer inside the box.

- on_top:

  Draw the inset above (`TRUE`) or below the base.

- shadow:

  Optional drop shadow cast by the inset, from
  [`vellum::vl_shadow()`](https://r-vellum.github.io/vellum/reference/vl_shadow.html)
  (e.g. `vl_shadow(dx = 2, dy = 3, blur = 6)`).

## Value

A `PlotComposition`.

## Details

Up to vellumplot 0.21.1 every inset was placed in the whole base cell,
whatever `align_to` said; pass `align_to = "full"` for that placement.

A plot with a locked aspect ratio
([`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
[`coord_sf()`](https://r-vellum.github.io/vellumplot/reference/coord_sf.md),
[`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md),
or `theme(aspect.ratio =)`) is fitted inside the inset box: the box
shrinks in one direction to the plot's own shape, keeping the side
nearest the edge it sits on (a box in the right half keeps its right
edge, one in the top half its top edge), so its background and border
hug the panel rather than framing empty bands.

Each inset has a scope, `"cell-<n>:inset-<j>"`, where `cell-<n>` is the
composition's first cell (the base plot's, for an inset over one plot)
and `<j>` counts the insets scoped to that cell, in the order the
compositions are entered (in `inset(hconcat(inset(a, x), b), y)`, `y` is
`inset-1` and `x` `inset-2`). Its viewport is named by the scope,
`"cell-<n>-inset-<j>"` (`"cell-1-inset-1"` for an inset over one plot),
so it can be found with
[`vellum::vl_node_names()`](https://r-vellum.github.io/vellum/reference/vl_node_names.html)
and stays unique when several cells carry insets.

An interactive inset's mark keys start with its scope,
`"cell-<n>:inset-<j>:"`, so the keys stay unique too. Its marks also
carry the unprefixed key as their cross-view `join`, as composition
cells do. Its panels are named with the same scope
(`"cell-2-inset-1-panel-1-1"`) and carry it as their `cell`
(`"cell-2:inset-1"`), so a host can tell two insets' panels apart. A
selection declared on the inset plot is registered on that scope in the
composition's
[`interaction_model()`](https://r-vellum.github.io/vellumplot/reference/interaction_model.md).

## Examples

``` r
a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
b <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
inset(a, b, left = 0.5, bottom = 0.45, right = 1, top = 1)
```
