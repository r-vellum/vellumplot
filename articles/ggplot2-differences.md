# Differences from ggplot2

vellumplot follows ggplot2’s defaults wherever it can, and most plots
come out the same. This page lists the places where it does not, on
purpose. Each entry says what vellumplot does, what ggplot2 does, why
vellumplot keeps its behaviour, and how to get the ggplot2 result if
there is a way.

For a broader guide to moving code over from ggplot2, see [Coming from
ggplot2](https://r-vellum.github.io/vellumverse/articles/coming-from-ggplot2.html)
in vellumverse.

## Scales

### Descending limits reverse the axis

`scale_x_continuous(limits = c(40, 5))` (and the same on
[`scale_x_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
and the other continuous position scales) draws the axis from 40 down to
5. ggplot2 sorts the limits and draws 5 to 40; only `xlim(40, 5)`
reverses there. The same holds for a `limits` function on free facet
scales: a panel whose range it maps to descending limits is drawn
reversed, where ggplot2 removes that panel’s rows.

Why: the limits read as “from, to” in every vellumplot function that
takes them, so one rule covers `limits =`,
[`xlim()`](https://r-vellum.github.io/vellumplot/reference/lims.md) and
[`lims()`](https://r-vellum.github.io/vellumplot/reference/lims.md).

For the ggplot2 result, give the limits in increasing order.

### Rows dropped for a missing position do not train the other axis

With `x = c(1, 2, 10)` and `y = c(1, 2, NA)`, vellumplot drops the third
row and the x axis covers 1 to 2. ggplot2 trains the x axis on all three
rows before dropping the row, so its axis runs to 10 with nothing drawn
there.

Why: the axis covers what is drawn. A row that is not drawn does not
stretch it.

For the ggplot2 result, set `limits = range(x)` on the scale.

### `-Inf` and `Inf` sit on the panel edge on a log, sqrt, exp or reciprocal axis

`annotate("rect", xmin = -Inf, xmax = 5, ymin = 1, ymax = 2)` under
[`scale_x_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
(or
[`scale_x_sqrt()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md))
draws the rectangle from the left edge of the panel, as `-Inf` does on a
linear axis. ggplot2 transforms `-Inf` to `NaN` there, warns “NaNs
produced” and drops the rectangle’s left edge.

The same holds for a transform that maps an infinity to a finite value:
`x = -Inf` under `scale_x_continuous(transform = "exp")`, and either
infinity under `transform = "reciprocal"`, sit on the panel edge the
transform runs towards (on positive or negative data the reciprocal
decreases, so `Inf` is the left edge). ggplot2 draws them at the
transform’s value there, 0.

Why: `-Inf` and `Inf` name the ends of the axis whatever its transform,
and an ECDF’s padding rows, which ggplot2 adds after the transform, need
the same reading to start and end the step at the edges.

For the ggplot2 result, give the finite value (0 for the reciprocal)
instead of the infinity, or leave such rows out on a log or sqrt axis.

### `oob = scales::oob_squish` moves values, not bar edges

A bar at `x = 1` with x limits `c(0.8, 3.5)` keeps its full width in
vellumplot, reaching left to 0.55; the panel clips what falls outside
it. ggplot2 squishes the bar’s left edge onto 0.8.

Why: `oob` acts on data values. The bar’s value, 1, is inside the
limits, so there is nothing to squish.

There is no option for the ggplot2 result.

### A box plot whose box passes a limit keeps its box

When a box (for example a box at `x = 4` with limits starting at 3.8)
reaches past a continuous limit, vellumplot draws the box and the panel
clips it. ggplot2 drops the box, draws only the whiskers, and warns.

Why: limits remove data values outside them. The values behind this box
are inside the limits, so the box is drawn.

There is no option for the ggplot2 result.

### Histogram end bins that hang past a limit are kept

vellumplot keeps a histogram’s end bins when their outer edge passes a
scale limit; the panel clips them. ggplot2 removes those bins.

Why: an end bin holds counts from data inside the limits. Removing it
would hide them.

To avoid end bins past the limits, give `breaks =` that end at the
limits.

### A discrete colour scale over dates draws one key per date

A date or date-time mapped to `color` or `fill` gets a continuous scale
with date labels, as in ggplot2. With an explicit discrete scale
([`scale_color_manual()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md),
[`scale_color_discrete()`](https://r-vellum.github.io/vellumplot/reference/scale_color_continuous.md),
…) vellumplot draws one legend key per date. ggplot2 refuses that with
“Continuous values supplied to discrete scale”.

Why: an explicit discrete scale says that each date is a category, so
vellumplot draws it as one.

For ggplot2’s behaviour, drop the discrete scale. For a key per date in
either package, map `factor(date)`.

### A colour over times of day gets a continuous scale

An `hms` time of day mapped to `color`, `fill`, `size` or `alpha` gets a
continuous scale whose legend keys are clock times (`03:00:00`), as a
date gets date labels. ggplot2 has no `scale_colour_time()`: it finds no
scale for an `hms` colour, passes the values through and draws no
legend.

Why: a time of day is a continuous quantity, and ggplot2 already treats
it as one on a position axis
([`scale_x_time()`](https://r-vellum.github.io/vellumplot/reference/scale_x_date.md)).

For a key per time in either package, map `factor(time)`.

### A discrete Cartesian axis is padded by half a band

Under Cartesian coordinates, a discrete position axis with `k` levels
runs from 0.5 to `k + 0.5`, half a band past its first and last level.
ggplot2 pads it by 0.6 of a band (`expansion(add = 0.6)`), so its axis
runs from 0.4 to `k + 0.6`: for `geom_col()` over three levels, from 0.4
to 3.6. The bars are the same width in both; ggplot2 leaves a little
more room beside the outer ones.

Why: half a band gives the outer levels the same band as the inner ones,
and changing it would move the bars on most existing bar charts.

For ggplot2’s padding, give the coordinate limits 0.1 inside the outer
levels: a discrete axis keeps its half band past them. With free facet
scales each panel has its own `k`, so one pair of limits fits only
panels with the same number of levels. Without padding on the left and
right the limits are the exact view, so
`coord_cartesian(xlim = c(0.4, 3.6), expand = c(left = FALSE, right = FALSE))`
gives ggplot2’s axis for three levels and keeps the y axis padded;
`expand = FALSE` would strip the y padding too.

``` r

d <- data.frame(g = c("a", "b", "c"), n = c(3, 5, 2))
vplot(d) |>
  mark_bar(x = g, y = n) |>
  coord_cartesian(xlim = c(0.9, 3.1))
```

![](data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIxMDAlIiBoZWlnaHQ9IjEwMCUiIHN0eWxlPSJ3aWR0aDoxMDAlIiB2aWV3Ym94PSIwIDAgNTc2IDM4NCIgcm9sZT0iaW1nIiBhcmlhLWxhYmVsbGVkYnk9InZwLXVubmFtZWQtY2h1bmstMi0xLWQiPjxkZXNjIGlkPSJ2cC11bm5hbWVkLWNodW5rLTItMS1kIj5BIGJhciBjaGFydC4gSXQgcGxvdHMgbiAodmVydGljYWwgYXhpcykgYWdhaW5zdCBnIChob3Jpem9udGFsIGF4aXMpLiBCYXNlZCBvbiAzIG9ic2VydmF0aW9ucy48L2Rlc2M+PGRlZnM+PGNsaXBwYXRoIGlkPSJ2cC11bm5hbWVkLWNodW5rLTItMS1jMCIgY2xpcHBhdGh1bml0cz0idXNlclNwYWNlT25Vc2UiPjxwYXRoIGQ9Ik00OC4yNDU0MDMyODk3OTQ5MiA3LjMwNTkzNTg1OTY4MDE3NiBMNTY4LjY5NDA2MjYzOTczOTMgNy4zMDU5MzU4NTk2ODAxNzYgTDU2OC42OTQwNjI2Mzk3MzkzIDMyOS40MDA0Mjg1NDI5NTc3NCBMNDguMjQ1NDAzMjg5Nzk0OTIgMzI5LjQwMDQyODU0Mjk1Nzc0IFoiIC8+PC9jbGlwcGF0aD48L2RlZnM+PHJlY3Qgd2lkdGg9IjU3NiIgaGVpZ2h0PSIzODQiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMSIgLz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGxvdCI+PGcgZGF0YS12ZWxsdW0tcGFuZWw9InBsb3QtYmFja2dyb3VuZCI+PGcgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMCAwIEw1NzYgMCBMNTc2IDM4NCBMMCAzODQgWiIgZmlsbD0iI2ZmZmZmZiIgLz48L2c+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJwYW5lbC1hcmVhIj48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGFuZWwtMS0xIiBjbGlwLXBhdGg9InVybCgjdnAtdW5uYW1lZC1jaHVuay0yLTEtYzApIj48ZyBkYXRhLXZlbGx1bS1wYW49InBhbmVsLTEtMSI+PHBhdGggZD0iTTQ4LjI1IDcuMzEgTDU2OC42OSA3LjMxIEw1NjguNjkgMzI5LjQgTDQ4LjI1IDMyOS40IFoiIGZpbGw9IiNlYmViZWIiIC8+PGcgcm9sZT0iZ3JpZCI+PHBhdGggZD0iTTQ4LjI1IDI4NS40OCBMNTY4LjY5IDI4NS40OCBNNDguMjUgMjI2LjkyIEw1NjguNjkgMjI2LjkyIE00OC4yNSAxNjguMzUgTDU2OC42OSAxNjguMzUgTTQ4LjI1IDEwOS43OSBMNTY4LjY5IDEwOS43OSBNNDguMjUgNTEuMjMgTDU2OC42OSA1MS4yMyIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjAuNSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyByb2xlPSJncmlkIj48cGF0aCBkPSJNMTQ1LjgzIDMyOS40IEwxNDUuODMgNy4zMSBNMzA4LjQ3IDMyOS40IEwzMDguNDcgNy4zMSBNNDcxLjExIDMyOS40IEw0NzEuMTEgNy4zMSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgcm9sZT0iZ3JpZCI+PHBhdGggZD0iTTQ4LjI1IDMxNC43NiBMNTY4LjY5IDMxNC43NiBNNDguMjUgMjU2LjIgTDU2OC42OSAyNTYuMiBNNDguMjUgMTk3LjYzIEw1NjguNjkgMTk3LjYzIE00OC4yNSAxMzkuMDcgTDU2OC42OSAxMzkuMDcgTTQ4LjI1IDgwLjUxIEw1NjguNjkgODAuNTEgTTQ4LjI1IDIxLjk1IEw1NjguNjkgMjEuOTUiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZmZmZiIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWJhci1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNNzIuNjQgMTM5LjA3IEwyMTkuMDIgMTM5LjA3IEwyMTkuMDIgMzE0Ljc2IEw3Mi42NCAzMTQuNzYgWiIgZmlsbD0iIzU5NTk1OSIgLz48cGF0aCBkPSJNMjM1LjI4IDIxLjk1IEwzODEuNjYgMjEuOTUgTDM4MS42NiAzMTQuNzYgTDIzNS4yOCAzMTQuNzYgWiIgZmlsbD0iIzU5NTk1OSIgLz48cGF0aCBkPSJNMzk3LjkyIDE5Ny42MyBMNTQ0LjMgMTk3LjYzIEw1NDQuMyAzMTQuNzYgTDM5Ny45MiAzMTQuNzYgWiIgZmlsbD0iIzU5NTk1OSIgLz48L2c+PC9nPjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0iYXhpcy15LTEiPjxnIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTQ4LjI1IDMxNC43NiBMNDIuNTggMzE0Ljc2IE00OC4yNSAyNTYuMiBMNDIuNTggMjU2LjIgTTQ4LjI1IDE5Ny42MyBMNDIuNTggMTk3LjYzIE00OC4yNSAxMzkuMDcgTDQyLjU4IDEzOS4wNyBNNDguMjUgODAuNTEgTDQyLjU4IDgwLjUxIE00OC4yNSAyMS45NSBMNDIuNTggMjEuOTUiIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzMzMzMzMyIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0iYnV0dCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PHRleHQgeD0iMTAuMjcwNjY5MjkxMzM4NTgzIiB5PSIzMDcuNDUzODMzOTI0OTQ2NzYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjkuNjU5Nzc1IDcuMzA1OTM2KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0iZW5kIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+MDwvdGV4dD48dGV4dCB4PSIxMC4yNzA2NjkyOTEzMzg1ODMiIHk9IjI0OC44OTExOTg4OTE2MjM1NiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSAyOS42NTk3NzUgNy4zMDU5MzYpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJlbmQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj4xPC90ZXh0Pjx0ZXh0IHg9IjEwLjI3MDY2OTI5MTMzODU4MyIgeT0iMTkwLjMyODU2Mzg1ODMwMDM4IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSA3LjMwNTkzNikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjI8L3RleHQ+PHRleHQgeD0iMTAuMjcwNjY5MjkxMzM4NTgzIiB5PSIxMzEuNzY1OTI4ODI0OTc3MTgiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjkuNjU5Nzc1IDcuMzA1OTM2KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0iZW5kIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+MzwvdGV4dD48dGV4dCB4PSIxMC4yNzA2NjkyOTEzMzg1ODMiIHk9IjczLjIwMzI5Mzc5MTY1NCIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSAyOS42NTk3NzUgNy4zMDU5MzYpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJlbmQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj40PC90ZXh0Pjx0ZXh0IHg9IjEwLjI3MDY2OTI5MTMzODU4MyIgeT0iMTQuNjQwNjU4NzU4MzMwODAxIiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSA3LjMwNTkzNikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjU8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJheGlzLXgtMyI+PGcgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMTQ1LjgzIDMyOS40IEwxNDUuODMgMzM1LjA3IE0zMDguNDcgMzI5LjQgTDMwOC40NyAzMzUuMDcgTTQ3MS4xMSAzMjkuNCBMNDcxLjExIDMzNS4wNyIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjMzMzMzMzIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJidXR0IiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48dGV4dCB4PSI5Ny41ODQxMjM2MjgxMTQ1NSIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA0OC4yNDU0MDMgMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+YTwvdGV4dD48dGV4dCB4PSIyNjAuMjI0MzI5Njc0OTcyMiIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA0OC4yNDU0MDMgMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+YjwvdGV4dD48dGV4dCB4PSI0MjIuODY0NTM1NzIxODI5OCIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA0OC4yNDU0MDMgMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+YzwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMtdGl0bGUteSI+PHRleHQgeD0iMTEuMTc2OTE5MjkxMzM4NTgyIiB5PSIxNjEuMDQ3MjQ2MzQxNjM4NzgiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNy4zMDU5MzYgNy4zMDU5MzYpIHJvdGF0ZSgtOTAgMTEuMTc2OTE5MjkxMzM4NTgyIDE2MS4wNDcyNDYzNDE2Mzg3OCkiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxNC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5uPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0iYXhpcy10aXRsZS14Ij48dGV4dCB4PSIyNjAuMjI0MzI5Njc0OTcyMiIgeT0iMTEuMTc2OTE5MjkxMzM4NTc4IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDQ4LjI0NTQwMyAzNTQuMzQwMjQpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+ZzwvdGV4dD48L2c+PC9nPjwvZz48L3N2Zz4=)

### A number before the categories keeps the axis discrete

A number on an axis that another layer fills with categories is a band
position, as in ggplot2: `x = 1` sits on the first level and `x = 1.5`
between the first two. ggplot2 trains its scale from the first layer, so
when the layer with the number comes first it builds a continuous scale
and then stops with “Discrete value supplied to a continuous scale”.
vellumplot keeps the axis discrete whichever layer comes first.

Why: the layer order changes the drawing order only, and the plot it
draws is the one ggplot2 draws with the layers swapped.

``` r

d <- data.frame(g = c("a", "b", "c"), n = c(3, 5, 2))
vplot(d) |>
  mark_text(x = 1, y = 6, label = "first level") |>
  mark_bar(x = g, y = n)
```

![](data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIxMDAlIiBoZWlnaHQ9IjEwMCUiIHN0eWxlPSJ3aWR0aDoxMDAlIiB2aWV3Ym94PSIwIDAgNTc2IDM4NCIgcm9sZT0iaW1nIiBhcmlhLWxhYmVsbGVkYnk9InZwLXVubmFtZWQtY2h1bmstMy0xLWQiPjxkZXNjIGlkPSJ2cC11bm5hbWVkLWNodW5rLTMtMS1kIj5BIHBsb3QgY29tYmluaW5nIGEgdGV4dC1sYWJlbCBwbG90IGFuZCBhIGJhciBjaGFydC4gSXQgcGxvdHMgbiAodmVydGljYWwgYXhpcykgYWdhaW5zdCBnIChob3Jpem9udGFsIGF4aXMpLiBCYXNlZCBvbiAzIG9ic2VydmF0aW9ucy48L2Rlc2M+PGRlZnM+PGNsaXBwYXRoIGlkPSJ2cC11bm5hbWVkLWNodW5rLTMtMS1jMCIgY2xpcHBhdGh1bml0cz0idXNlclNwYWNlT25Vc2UiPjxwYXRoIGQ9Ik00OC4yNDU0MDMyODk3OTQ5MiA3LjMwNTkzNTg1OTY4MDE3NiBMNTY4LjY5NDA2MjYzOTczOTMgNy4zMDU5MzU4NTk2ODAxNzYgTDU2OC42OTQwNjI2Mzk3MzkzIDMyOS40MDA0Mjg1NDI5NTc3NCBMNDguMjQ1NDAzMjg5Nzk0OTIgMzI5LjQwMDQyODU0Mjk1Nzc0IFoiIC8+PC9jbGlwcGF0aD48L2RlZnM+PHJlY3Qgd2lkdGg9IjU3NiIgaGVpZ2h0PSIzODQiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMSIgLz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGxvdCI+PGcgZGF0YS12ZWxsdW0tcGFuZWw9InBsb3QtYmFja2dyb3VuZCI+PGcgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMCAwIEw1NzYgMCBMNTc2IDM4NCBMMCAzODQgWiIgZmlsbD0iI2ZmZmZmZiIgLz48L2c+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJwYW5lbC1hcmVhIj48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGFuZWwtMS0xIiBjbGlwLXBhdGg9InVybCgjdnAtdW5uYW1lZC1jaHVuay0zLTEtYzApIj48ZyBkYXRhLXZlbGx1bS1wYW49InBhbmVsLTEtMSI+PHBhdGggZD0iTTQ4LjI1IDcuMzEgTDU2OC42OSA3LjMxIEw1NjguNjkgMzI5LjQgTDQ4LjI1IDMyOS40IFoiIGZpbGw9IiNlYmViZWIiIC8+PGcgcm9sZT0iZ3JpZCI+PHBhdGggZD0iTTQ4LjI1IDI2NS45NiBMNTY4LjY5IDI2NS45NiBNNDguMjUgMTY4LjM1IEw1NjguNjkgMTY4LjM1IE00OC4yNSA3MC43NSBMNTY4LjY5IDcwLjc1IiBmaWxsPSJub25lIiBzdHJva2U9IiNmZmZmZmYiIHN0cm9rZS13aWR0aD0iMC41IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIHJvbGU9ImdyaWQiPjxwYXRoIGQ9Ik0xMzQuOTkgMzI5LjQgTDEzNC45OSA3LjMxIE0zMDguNDcgMzI5LjQgTDMwOC40NyA3LjMxIE00ODEuOTUgMzI5LjQgTDQ4MS45NSA3LjMxIiBmaWxsPSJub25lIiBzdHJva2U9IiNmZmZmZmYiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyByb2xlPSJncmlkIj48cGF0aCBkPSJNNDguMjUgMzE0Ljc2IEw1NjguNjkgMzE0Ljc2IE00OC4yNSAyMTcuMTYgTDU2OC42OSAyMTcuMTYgTTQ4LjI1IDExOS41NSBMNTY4LjY5IDExOS41NSBNNDguMjUgMjEuOTUgTDU2OC42OSAyMS45NSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtdGV4dC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSI4Ni43NDE0NDMyMjQ5OTA3MiIgeT0iMTQuNjQwNjU4NzU4MzMwODAxIiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDQ4LjI0NTQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5maXJzdCBsZXZlbDwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTItYmFyLWcyIiByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik01Ni45MiAxNjguMzUgTDIxMy4wNSAxNjguMzUgTDIxMy4wNSAzMTQuNzYgTDU2LjkyIDMxNC43NiBaIiBmaWxsPSIjNTk1OTU5IiAvPjxwYXRoIGQ9Ik0yMzAuNCA3MC43NSBMMzg2LjU0IDcwLjc1IEwzODYuNTQgMzE0Ljc2IEwyMzAuNCAzMTQuNzYgWiIgZmlsbD0iIzU5NTk1OSIgLz48cGF0aCBkPSJNNDAzLjg5IDIxNy4xNiBMNTYwLjAyIDIxNy4xNiBMNTYwLjAyIDMxNC43NiBMNDAzLjg5IDMxNC43NiBaIiBmaWxsPSIjNTk1OTU5IiAvPjwvZz48L2c+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJheGlzLXktMSI+PGcgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNNDguMjUgMzE0Ljc2IEw0Mi41OCAzMTQuNzYgTTQ4LjI1IDIxNy4xNiBMNDIuNTggMjE3LjE2IE00OC4yNSAxMTkuNTUgTDQyLjU4IDExOS41NSBNNDguMjUgMjEuOTUgTDQyLjU4IDIxLjk1IiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjx0ZXh0IHg9IjEwLjI3MDY2OTI5MTMzODU4MyIgeT0iMzA3LjQ1MzgzMzkyNDk0Njc2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSA3LjMwNTkzNikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjA8L3RleHQ+PHRleHQgeD0iMTAuMjcwNjY5MjkxMzM4NTgzIiB5PSIyMDkuODQ5NDQyMjAyNzQxNDQiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjkuNjU5Nzc1IDcuMzA1OTM2KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0iZW5kIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+MjwvdGV4dD48dGV4dCB4PSIxMC4yNzA2NjkyOTEzMzg1ODMiIHk9IjExMi4yNDUwNTA0ODA1MzYxMiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSAyOS42NTk3NzUgNy4zMDU5MzYpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJlbmQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj40PC90ZXh0Pjx0ZXh0IHg9IjEwLjI3MDY2OTI5MTMzODU4MyIgeT0iMTQuNjQwNjU4NzU4MzMwODAxIiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSA3LjMwNTkzNikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjY8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJheGlzLXgtMyI+PGcgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMTM0Ljk5IDMyOS40IEwxMzQuOTkgMzM1LjA3IE0zMDguNDcgMzI5LjQgTDMwOC40NyAzMzUuMDcgTTQ4MS45NSAzMjkuNCBMNDgxLjk1IDMzNS4wNyIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjMzMzMzMzIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJidXR0IiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48dGV4dCB4PSI4Ni43NDE0NDMyMjQ5OTA3MiIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA0OC4yNDU0MDMgMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+YTwvdGV4dD48dGV4dCB4PSIyNjAuMjI0MzI5Njc0OTcyMiIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA0OC4yNDU0MDMgMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+YjwvdGV4dD48dGV4dCB4PSI0MzMuNzA3MjE2MTI0OTUzNyIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA0OC4yNDU0MDMgMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+YzwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMtdGl0bGUteSI+PHRleHQgeD0iMTEuMTc2OTE5MjkxMzM4NTgyIiB5PSIxNjEuMDQ3MjQ2MzQxNjM4NzgiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNy4zMDU5MzYgNy4zMDU5MzYpIHJvdGF0ZSgtOTAgMTEuMTc2OTE5MjkxMzM4NTgyIDE2MS4wNDcyNDYzNDE2Mzg3OCkiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxNC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5uPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0iYXhpcy10aXRsZS14Ij48dGV4dCB4PSIyNjAuMjI0MzI5Njc0OTcyMiIgeT0iMTEuMTc2OTE5MjkxMzM4NTc4IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDQ4LjI0NTQwMyAzNTQuMzQwMjQpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+ZzwvdGV4dD48L2c+PC9nPjwvZz48L3N2Zz4=)

### `scale_x_discrete("Title")` sets the limits, not the title

A position scale’s first argument after the plot is `limits` (`style` on
[`scale_x_binned()`](https://r-vellum.github.io/vellumplot/reference/scale_x_binned.md)),
where ggplot2’s is `name`. A continuous, date or time scale reads one
string or an expression there as the title, so
`scale_y_continuous("Weight")` and `scale_x_date("Day")` work as in
ggplot2. A discrete scale reads one string as its one level. The
continuous colour scales take a palette (`palette`, `low`, `option`)
first: `scale_colour_continuous("Horsepower")` reads one string there as
the legend title too, unless it names a palette or a colour, so
`scale_colour_gradient("red")` still sets the low colour.

Why: a discrete scale’s limits can be a single level, so a lone string
is ambiguous there.

Write `name =` on a discrete or binned scale:
`scale_x_discrete(name = "Title")`.

### Secondary axes not with free `facet_wrap()` scales

[`sec_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)
and
[`dup_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)
work on continuous, discrete and date or time position scales under
[`coord_cartesian()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md)
and
[`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
with the scale shared across facets or free in
[`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
(one secondary axis per row or column, as in ggplot2). ggplot2 also
draws them with free
[`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
scales. vellumplot aborts for an explicit `sec.axis` it cannot draw. A
secondary axis asked for only through `guides(x.sec = )` or
`guides(y.sec = )` is left out with a warning there: under
[`coord_flip()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
a polar, transformed or map coord, with
[`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md),
or on a free
[`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
scale (`facet_wrap(scales = "free_x")`, for example).

Why: a free
[`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
scale would need its own secondary axis beside every panel.

Use
[`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
for free scales with a secondary axis.

### `dup_axis()` repeats the primary axis’s breaks

A plain
[`dup_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md)
draws the primary axis’s breaks and labels again. ggplot2 computes the
duplicate’s breaks over its own range, which can differ: on
[`scale_y_sqrt()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
over 4 to 9000 the primary axis breaks at 0, 2500, 5000 and 7500 in
both, and ggplot2’s duplicate leaves out the 0.

Why: a duplicate axis reads as a copy of the primary one.

For other breaks, give `dup_axis(breaks = )` or use
[`sec_axis()`](https://r-vellum.github.io/vellumplot/reference/sec_axis.md).

### `guide_axis_logticks()` on a secondary axis ticks the secondary’s values

As a secondary axis’s guide,
[`guide_axis_logticks()`](https://r-vellum.github.io/vellumplot/reference/guide_axis.md)
puts its long ticks at the secondary axis’s own 1, 10, 100, … (and its
mid and short ticks at their multiples), with `prescale.base` read in
the secondary’s units too. ggplot2 places them at the primary axis’s
values, so they do not line up with the secondary labels, and aborts
with a log10 primary scale.

Why: a log tick marks a power of ten on the axis it is drawn on.

For ggplot2’s ticks, set
[`guide_axis_logticks()`](https://r-vellum.github.io/vellumplot/reference/guide_axis.md)
on the primary scale and read them there.

### Tick labels that collide are thinned

ggplot2 draws every tick label and lets them overprint when the panel is
too small for them, unless you ask for
`guide_axis(check.overlap = TRUE)`. vellumplot leaves out the labels
that collide on its own: it keeps every k-th label, choosing the step
and the starting label that keep the most labels clear of each other;
among sets of the same size it prefers one that holds the first label,
then the smaller step. `check.overlap = TRUE` keeps ggplot2’s rule
instead: the first and last labels, then the middle ones.

In facet panels side by side on one scale, with only the panel spacing
between them, the last label of a panel is also left out of every panel
when it would collide with the first label of the next. This check
applies with `check.overlap = TRUE` too: ggplot2 checks each panel’s
labels on their own and lets the end labels of neighbouring panels
overprint. Panels with an axis or a strip between them (a
[`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
with a free y scale, or the rows of a
[`facet_wrap()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md))
are not checked against each other. A date axis whose breaks vellumplot
picks itself (no `breaks` or `date_breaks`) counts that left-out label:
of the sets of breaks that fit a panel, it takes the one that draws the
most labels, and of two that draw as many, the one whose labels all
clear the next panel’s.

Why: overprinted labels cannot be read, and labels at a regular step
still read as a scale.

The angle labels around a polar panel are thinned the same way when
their glyphs would overlap, with `check.overlap = TRUE`’s order: the
first and last labels, then the middle ones. ggplot2’s
[`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
draws them all.

To keep every label, give fewer `breaks`, a larger figure or a smaller
`axis.text` size.

### Only colour and fill scales take `aesthetics`

ggplot2’s scales all take `aesthetics`, so one scale can set several
aesthetics. vellumplot’s colour and fill scales take it, for colour and
fill:
`scale_colour_manual(values = ..., aesthetics = c("colour", "fill"))`
gives both one palette, trained on the values of both, so a level has
the same colour in either, as in ggplot2. The other scales (size, alpha,
line width, shape, line type) set their own aesthetic only.

Where colour and fill have different titles (they map different
variables and the scale has no `name`), vellumplot draws a legend for
each, each listing all the levels. ggplot2’s one scale draws one legend,
titled after the first aesthetic.

Why: one scale for colour and fill is the common use; a size scale that
also sets line width mixes units (mm and lwd). The legends merge as any
two legends do, when their titles and keys match.

To give two other aesthetics the same mapping, declare a scale for each.
For one legend, give the scale a `name` or give colour and fill the same
title with
[`labs()`](https://r-vellum.github.io/vellumplot/reference/labs.md).

## Positions

### `mark_boxplot(position = "identity")` still places groups side by side

`"identity"` is the box plot’s default and lays out several groups at
one `x` side by side, the same as `"dodge2"` and ggplot2’s default
[`position_dodge2()`](https://r-vellum.github.io/vellumplot/reference/position.md).
ggplot2’s `position = "identity"` instead draws each group at full width
on top of the others.

Why: full-width boxes on top of each other hide all but the last one.

There is no option to overlap the boxes.

### `varwidth = TRUE` with `position = "dodge"`

vellumplot dodges the boxes into equal slots and then narrows each box
inside its slot by its group size. ggplot2 applies `varwidth` before
dodging, so the slots themselves vary in width and the boxes sit at
other positions.

Why: equal slots keep each box centred over its own place in the group,
and boxes never overlap.

There is no option for the ggplot2 layout.

### A box plot counts an infinite value on the panel edge

[`mark_boxplot()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
draws an infinite value on the panel edge and counts it in its box’s
summary, so `varwidth = TRUE` sizes that box by one more value, and the
other boxes against it. ggplot2 leaves infinite values out of the
summary and of `varwidth`.

Why: the box summarises the values as the panel draws them, as a value
the scale squishes onto a limit is summarised on the limit.

For the ggplot2 result, drop the infinite values from the data first.

### Bars with a discrete length do not stack

`mark_bar(x = f, y = g)` with a discrete `y` draws each bar from 0 to
its level’s position, as ggplot2 does. Two bars at the same `x` overlap
there. ggplot2 stacks them by their level positions: levels 1 and 2 at
one `x` become bars from 0 to 2 and from 2 to 3.

Why: level positions do not add up to anything a discrete axis can
label.

There is no option to stack them.

### Bars in free-scale facets are sized per panel

With `facet_wrap(scales = "free_x")`, vellumplot sizes each panel’s bars
from the gaps between bars in that panel. ggplot2 takes the smallest gap
across all panels, so bars in a panel with wide gaps come out thin.

Why: each panel has its own scale, and bars fill it the same way they
would in a plot of their own.

For the ggplot2 result, set `width =` to 0.9 times the smallest gap
between bars across all panels.

### A layer repeated across facets maps its own rows once

When a layer’s own `data` lacks the facet variable, vellumplot repeats
the layer in every panel, as ggplot2 does. vellumplot evaluates the
layer’s mappings on its own rows first and then repeats the result.
ggplot2 copies the rows into every panel first and then evaluates, so a
mapping that looks at every row sees each row once per panel. With three
rows `v = c(10, 30, 20)` repeated over three `cyl` panels, `y = rank(v)`
is 1, 3, 2 in vellumplot and 2, 8, 5 in ggplot2. Row-wise mappings,
[`mean()`](https://rdrr.io/r/base/mean.html) and
[`cut()`](https://rdrr.io/r/base/cut.html) give the same result either
way.

Why: the layer’s rows are one data set, and a summary of them should not
depend on how many panels show it.

For the ggplot2 result, repeat the data across the facet values yourself
(e.g. with `tidyr::crossing()`) before computing the mapping.

``` r

ref <- data.frame(x = c(2, 3.5, 5), v = c(10, 30, 20))
vplot(mtcars) |>
  mark_point(x = wt, y = mpg) |>
  mark_point(x = x, y = rank(v) * 10, data = ref, color = "tomato", size = 3) |>
  facet_wrap(~cyl)
```

![](data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIxMDAlIiBoZWlnaHQ9IjEwMCUiIHN0eWxlPSJ3aWR0aDoxMDAlIiB2aWV3Ym94PSIwIDAgNTc2IDM4NCIgcm9sZT0iaW1nIiBhcmlhLWxhYmVsbGVkYnk9InZwLXVubmFtZWQtY2h1bmstNC0xLWQiPjxkZXNjIGlkPSJ2cC11bm5hbWVkLWNodW5rLTQtMS1kIj5BIHNjYXR0ZXIgcGxvdC4gSXQgcGxvdHMgbXBnICh2ZXJ0aWNhbCBheGlzKSBhZ2FpbnN0IHd0IChob3Jpem9udGFsIGF4aXMpLiBCYXNlZCBvbiAzMiBvYnNlcnZhdGlvbnMuIEZhY2V0ZWQgYnkgY3lsLjwvZGVzYz48ZGVmcz48Y2xpcHBhdGggaWQ9InZwLXVubmFtZWQtY2h1bmstNC0xLWMwIiBjbGlwcGF0aHVuaXRzPSJ1c2VyU3BhY2VPblVzZSI+PHBhdGggZD0iTTU1Ljg3MDQwMzI4OTc5NDkyIDMxLjg2Nzc3ODc3ODA3NjE3MiBMMjIyLjc4MDEyNzAxMDExNzU1IDMxLjg2Nzc3ODc3ODA3NjE3MiBMMjIyLjc4MDEyNzAxMDExNzU1IDMyOS40MDA0Mjc2MjkzMzI3NCBMNTUuODcwNDAzMjg5Nzk0OTIgMzI5LjQwMDQyNzYyOTMzMjc0IFoiIC8+PC9jbGlwcGF0aD48Y2xpcHBhdGggaWQ9InZwLXVubmFtZWQtY2h1bmstNC0xLWMxIiBjbGlwcGF0aHVuaXRzPSJ1c2VyU3BhY2VPblVzZSI+PHBhdGggZD0iTTIyOC44MjczNzczMTkzMzU5NCAzMS44Njc3Nzg3NzgwNzYxNzIgTDM5NS43MzcxMDEwMzk2NTg1NyAzMS44Njc3Nzg3NzgwNzYxNzIgTDM5NS43MzcxMDEwMzk2NTg1NyAzMjkuNDAwNDI3NjI5MzMyNzQgTDIyOC44MjczNzczMTkzMzU5NCAzMjkuNDAwNDI3NjI5MzMyNzQgWiIgLz48L2NsaXBwYXRoPjxjbGlwcGF0aCBpZD0idnAtdW5uYW1lZC1jaHVuay00LTEtYzIiIGNsaXBwYXRodW5pdHM9InVzZXJTcGFjZU9uVXNlIj48cGF0aCBkPSJNNDAxLjc4NDMzMjI3NTM5MDYgMzEuODY3Nzc4Nzc4MDc2MTcyIEw1NjguNjk0MDU1OTk1NzEzNCAzMS44Njc3Nzg3NzgwNzYxNzIgTDU2OC42OTQwNTU5OTU3MTM0IDMyOS40MDA0Mjc2MjkzMzI3NCBMNDAxLjc4NDMzMjI3NTM5MDYgMzI5LjQwMDQyNzYyOTMzMjc0IFoiIC8+PC9jbGlwcGF0aD48Y2xpcHBhdGggaWQ9InZwLXVubmFtZWQtY2h1bmstNC0xLWMzIiBjbGlwcGF0aHVuaXRzPSJ1c2VyU3BhY2VPblVzZSI+PHBhdGggZD0iTTU1Ljg3MDQwMzI4OTc5NDkyIDcuMzA1OTM1ODU5NjgwMTc2IEwyMjIuNzgwMTI3MDEwMTE3NTUgNy4zMDU5MzU4NTk2ODAxNzYgTDIyMi43ODAxMjcwMTAxMTc1NSAzMS44Njc3Nzk2OTE3MDExNzMgTDU1Ljg3MDQwMzI4OTc5NDkyIDMxLjg2Nzc3OTY5MTcwMTE3MyBaIiAvPjwvY2xpcHBhdGg+PGNsaXBwYXRoIGlkPSJ2cC11bm5hbWVkLWNodW5rLTQtMS1jNCIgY2xpcHBhdGh1bml0cz0idXNlclNwYWNlT25Vc2UiPjxwYXRoIGQ9Ik0yMjguODI3Mzc3MzE5MzM1OTQgNy4zMDU5MzU4NTk2ODAxNzYgTDM5NS43MzcxMDEwMzk2NTg1NyA3LjMwNTkzNTg1OTY4MDE3NiBMMzk1LjczNzEwMTAzOTY1ODU3IDMxLjg2Nzc3OTY5MTcwMTE3MyBMMjI4LjgyNzM3NzMxOTMzNTk0IDMxLjg2Nzc3OTY5MTcwMTE3MyBaIiAvPjwvY2xpcHBhdGg+PGNsaXBwYXRoIGlkPSJ2cC11bm5hbWVkLWNodW5rLTQtMS1jNSIgY2xpcHBhdGh1bml0cz0idXNlclNwYWNlT25Vc2UiPjxwYXRoIGQ9Ik00MDEuNzg0MzMyMjc1MzkwNiA3LjMwNTkzNTg1OTY4MDE3NiBMNTY4LjY5NDA1NTk5NTcxMzQgNy4zMDU5MzU4NTk2ODAxNzYgTDU2OC42OTQwNTU5OTU3MTM0IDMxLjg2Nzc3OTY5MTcwMTE3MyBMNDAxLjc4NDMzMjI3NTM5MDYgMzEuODY3Nzc5NjkxNzAxMTczIFoiIC8+PC9jbGlwcGF0aD48L2RlZnM+PHJlY3Qgd2lkdGg9IjU3NiIgaGVpZ2h0PSIzODQiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMSIgLz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGxvdCI+PGcgZGF0YS12ZWxsdW0tcGFuZWw9InBsb3QtYmFja2dyb3VuZCI+PGcgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMCAwIEw1NzYgMCBMNTc2IDM4NCBMMCAzODQgWiIgZmlsbD0iI2ZmZmZmZiIgLz48L2c+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJwYW5lbC1hcmVhIj48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGFuZWwtMS0xIiBjbGlwLXBhdGg9InVybCgjdnAtdW5uYW1lZC1jaHVuay00LTEtYzApIj48ZyBkYXRhLXZlbGx1bS1wYW49InBhbmVsLTEtMSI+PHBhdGggZD0iTTU1Ljg3IDMxLjg3IEwyMjIuNzggMzEuODcgTDIyMi43OCAzMjkuNCBMNTUuODcgMzI5LjQgWiIgZmlsbD0iI2ViZWJlYiIgLz48ZyByb2xlPSJncmlkIj48cGF0aCBkPSJNNjIuOTUgMzI5LjQgTDYyLjk1IDMxLjg3IE0xMDEuNzUgMzI5LjQgTDEwMS43NSAzMS44NyBNMTQwLjU1IDMyOS40IEwxNDAuNTUgMzEuODcgTTE3OS4zNCAzMjkuNCBMMTc5LjM0IDMxLjg3IE0yMTguMTQgMzI5LjQgTDIxOC4xNCAzMS44NyIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjAuNSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyByb2xlPSJncmlkIj48cGF0aCBkPSJNNTUuODcgMjg3LjU4IEwyMjIuNzggMjg3LjU4IE01NS44NyAyMzEgTDIyMi43OCAyMzEgTTU1Ljg3IDE3NC40MSBMMjIyLjc4IDE3NC40MSBNNTUuODcgMTE3LjgyIEwyMjIuNzggMTE3LjgyIE01NS44NyA2MS4yNCBMMjIyLjc4IDYxLjI0IiBmaWxsPSJub25lIiBzdHJva2U9IiNmZmZmZmYiIHN0cm9rZS13aWR0aD0iMC41IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIHJvbGU9ImdyaWQiPjxwYXRoIGQ9Ik04Mi4zNSAzMjkuNCBMODIuMzUgMzEuODcgTTEyMS4xNSAzMjkuNCBMMTIxLjE1IDMxLjg3IE0xNTkuOTUgMzI5LjQgTDE1OS45NSAzMS44NyBNMTk4Ljc0IDMyOS40IEwxOTguNzQgMzEuODciIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZmZmZiIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIHJvbGU9ImdyaWQiPjxwYXRoIGQ9Ik01NS44NyAzMTUuODggTDIyMi43OCAzMTUuODggTTU1Ljg3IDI1OS4yOSBMMjIyLjc4IDI1OS4yOSBNNTUuODcgMjAyLjcgTDIyMi43OCAyMDIuNyBNNTUuODcgMTQ2LjEyIEwyMjIuNzggMTQ2LjEyIE01NS44NyA4OS41MyBMMjIyLjc4IDg5LjUzIE01NS44NyAzMi45NCBMMjIyLjc4IDMyLjk0IiBmaWxsPSJub25lIiBzdHJva2U9IiNmZmZmZmYiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1wb2ludC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48Y2lyY2xlIGN4PSI5NC43NyIgY3k9IjE3MS4wMSIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjEyOC41MiIgY3k9IjE1Mi45MSIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjEyNi45NyIgY3k9IjE3MS4wMSIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjkwLjExIiBjeT0iNjIuMzciIHI9IjMuNzgiIGZpbGw9IiMwMDAwMDAiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIxIj48L2NpcmNsZT48Y2lyY2xlIGN4PSI2Ny40MSIgY3k9Ijg1IiByPSIzLjc4IiBmaWxsPSIjMDAwMDAwIiBzdHJva2U9IiMwMDAwMDAiIHN0cm9rZS13aWR0aD0iMSI+PC9jaXJjbGU+PGNpcmNsZSBjeD0iNzUuOTUiIGN5PSI0NS4zOSIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjEwMC4zOSIgY3k9IjE4NS43MyIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9Ijc5LjgzIiBjeT0iMTIwLjA5IiByPSIzLjc4IiBmaWxsPSIjMDAwMDAwIiBzdHJva2U9IiMwMDAwMDAiIHN0cm9rZS13aWR0aD0iMSI+PC9jaXJjbGU+PGNpcmNsZSBjeD0iODcuNzgiIGN5PSIxMzQuOCIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjYzLjQ2IiBjeT0iODUiIHI9IjMuNzgiIGZpbGw9IiMwMDAwMDAiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIxIj48L2NpcmNsZT48Y2lyY2xlIGN4PSIxMTIuNjEiIGN5PSIxODYuODYiIHI9IjMuNzgiIGZpbGw9IiMwMDAwMDAiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIxIj48L2NpcmNsZT48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTItcG9pbnQtZzIiIHJvbGU9InByZXNlbnRhdGlvbiI+PGNpcmNsZSBjeD0iODIuMzUiIGN5PSIzMTUuODgiIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3IiBzdHJva2U9IiNmZjYzNDciIHN0cm9rZS13aWR0aD0iMSI+PC9jaXJjbGU+PGNpcmNsZSBjeD0iMTQwLjU1IiBjeT0iODkuNTMiIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3IiBzdHJva2U9IiNmZjYzNDciIHN0cm9rZS13aWR0aD0iMSI+PC9jaXJjbGU+PGNpcmNsZSBjeD0iMTk4Ljc0IiBjeT0iMjAyLjciIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3IiBzdHJva2U9IiNmZjYzNDciIHN0cm9rZS13aWR0aD0iMSI+PC9jaXJjbGU+PC9nPjwvZz48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9InBhbmVsLTEtMiIgY2xpcC1wYXRoPSJ1cmwoI3ZwLXVubmFtZWQtY2h1bmstNC0xLWMxKSI+PGcgZGF0YS12ZWxsdW0tcGFuPSJwYW5lbC0xLTIiPjxwYXRoIGQ9Ik0yMjguODMgMzEuODcgTDM5NS43NCAzMS44NyBMMzk1Ljc0IDMyOS40IEwyMjguODMgMzI5LjQgWiIgZmlsbD0iI2ViZWJlYiIgLz48ZyByb2xlPSJncmlkIj48cGF0aCBkPSJNMjM1LjkxIDMyOS40IEwyMzUuOTEgMzEuODcgTTI3NC43MSAzMjkuNCBMMjc0LjcxIDMxLjg3IE0zMTMuNSAzMjkuNCBMMzEzLjUgMzEuODcgTTM1Mi4zIDMyOS40IEwzNTIuMyAzMS44NyBNMzkxLjEgMzI5LjQgTDM5MS4xIDMxLjg3IiBmaWxsPSJub25lIiBzdHJva2U9IiNmZmZmZmYiIHN0cm9rZS13aWR0aD0iMC41IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIHJvbGU9ImdyaWQiPjxwYXRoIGQ9Ik0yMjguODMgMjg3LjU4IEwzOTUuNzQgMjg3LjU4IE0yMjguODMgMjMxIEwzOTUuNzQgMjMxIE0yMjguODMgMTc0LjQxIEwzOTUuNzQgMTc0LjQxIE0yMjguODMgMTE3LjgyIEwzOTUuNzQgMTE3LjgyIE0yMjguODMgNjEuMjQgTDM5NS43NCA2MS4yNCIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjAuNSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyByb2xlPSJncmlkIj48cGF0aCBkPSJNMjU1LjMxIDMyOS40IEwyNTUuMzEgMzEuODcgTTI5NC4xMSAzMjkuNCBMMjk0LjExIDMxLjg3IE0zMzIuOSAzMjkuNCBMMzMyLjkgMzEuODcgTTM3MS43IDMyOS40IEwzNzEuNyAzMS44NyIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgcm9sZT0iZ3JpZCI+PHBhdGggZD0iTTIyOC44MyAzMTUuODggTDM5NS43NCAzMTUuODggTTIyOC44MyAyNTkuMjkgTDM5NS43NCAyNTkuMjkgTTIyOC44MyAyMDIuNyBMMzk1Ljc0IDIwMi43IE0yMjguODMgMTQ2LjEyIEwzOTUuNzQgMTQ2LjEyIE0yMjguODMgODkuNTMgTDM5NS43NCA4OS41MyBNMjI4LjgzIDMyLjk0IEwzOTUuNzQgMzIuOTQiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZmZmZiIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLXBvaW50LWczIiByb2xlPSJwcmVzZW50YXRpb24iPjxjaXJjbGUgY3g9IjI3OS4zNiIgY3k9IjE5MS4zOSIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjI4OS4yNiIgY3k9IjE5MS4zOSIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjMwMi40NSIgY3k9IjE4Ni44NiIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjMxMS45NSIgY3k9IjIyNC4yMSIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjMxMS4xOCIgY3k9IjIxMS43NiIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjMxMS4xOCIgY3k9IjIyNy42IiByPSIzLjc4IiBmaWxsPSIjMDAwMDAwIiBzdHJva2U9IiMwMDAwMDAiIHN0cm9rZS13aWR0aD0iMSI+PC9jaXJjbGU+PGNpcmNsZSBjeD0iMjg1LjE4IiBjeT0iMjA2LjEiIHI9IjMuNzgiIGZpbGw9IiMwMDAwMDAiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIxIj48L2NpcmNsZT48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTItcG9pbnQtZzQiIHJvbGU9InByZXNlbnRhdGlvbiI+PGNpcmNsZSBjeD0iMjU1LjMxIiBjeT0iMzE1Ljg4IiByPSIxMS4zNCIgZmlsbD0iI2ZmNjM0NyIgc3Ryb2tlPSIjZmY2MzQ3IiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjMxMy41IiBjeT0iODkuNTMiIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3IiBzdHJva2U9IiNmZjYzNDciIHN0cm9rZS13aWR0aD0iMSI+PC9jaXJjbGU+PGNpcmNsZSBjeD0iMzcxLjciIGN5PSIyMDIuNyIgcj0iMTEuMzQiIGZpbGw9IiNmZjYzNDciIHN0cm9rZT0iI2ZmNjM0NyIgc3Ryb2tlLXdpZHRoPSIxIj48L2NpcmNsZT48L2c+PC9nPjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGFuZWwtMS0zIiBjbGlwLXBhdGg9InVybCgjdnAtdW5uYW1lZC1jaHVuay00LTEtYzIpIj48ZyBkYXRhLXZlbGx1bS1wYW49InBhbmVsLTEtMyI+PHBhdGggZD0iTTQwMS43OCAzMS44NyBMNTY4LjY5IDMxLjg3IEw1NjguNjkgMzI5LjQgTDQwMS43OCAzMjkuNCBaIiBmaWxsPSIjZWJlYmViIiAvPjxnIHJvbGU9ImdyaWQiPjxwYXRoIGQ9Ik00MDguODcgMzI5LjQgTDQwOC44NyAzMS44NyBNNDQ3LjY2IDMyOS40IEw0NDcuNjYgMzEuODcgTTQ4Ni40NiAzMjkuNCBMNDg2LjQ2IDMxLjg3IE01MjUuMjYgMzI5LjQgTDUyNS4yNiAzMS44NyBNNTY0LjA2IDMyOS40IEw1NjQuMDYgMzEuODciIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZmZmZiIgc3Ryb2tlLXdpZHRoPSIwLjUiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgcm9sZT0iZ3JpZCI+PHBhdGggZD0iTTQwMS43OCAyODcuNTggTDU2OC42OSAyODcuNTggTTQwMS43OCAyMzEgTDU2OC42OSAyMzEgTTQwMS43OCAxNzQuNDEgTDU2OC42OSAxNzQuNDEgTTQwMS43OCAxMTcuODIgTDU2OC42OSAxMTcuODIgTTQwMS43OCA2MS4yNCBMNTY4LjY5IDYxLjI0IiBmaWxsPSJub25lIiBzdHJva2U9IiNmZmZmZmYiIHN0cm9rZS13aWR0aD0iMC41IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIHJvbGU9ImdyaWQiPjxwYXRoIGQ9Ik00MjguMjcgMzI5LjQgTDQyOC4yNyAzMS44NyBNNDY3LjA2IDMyOS40IEw0NjcuMDYgMzEuODcgTTUwNS44NiAzMjkuNCBMNTA1Ljg2IDMxLjg3IE01NDQuNjYgMzI5LjQgTDU0NC42NiAzMS44NyIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgcm9sZT0iZ3JpZCI+PHBhdGggZD0iTTQwMS43OCAzMTUuODggTDU2OC42OSAzMTUuODggTTQwMS43OCAyNTkuMjkgTDU2OC42OSAyNTkuMjkgTTQwMS43OCAyMDIuNyBMNTY4LjY5IDIwMi43IE00MDEuNzggMTQ2LjEyIEw1NjguNjkgMTQ2LjEyIE00MDEuNzggODkuNTMgTDU2OC42OSA4OS41MyBNNDAxLjc4IDMyLjk0IEw1NjguNjkgMzIuOTQiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZmZmZiIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLXBvaW50LWc1IiByb2xlPSJwcmVzZW50YXRpb24iPjxjaXJjbGUgY3g9IjQ4NC4xMyIgY3k9IjIxNy40MiIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjQ4OS4xOCIgY3k9IjI2Ny4yMSIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjUwOC41OCIgY3k9IjI0My40NSIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjQ5NS4zOCIgY3k9IjIzMy4yNiIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjQ5Ny4zMiIgY3k9IjI1Ny4wMyIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjU1NC4zNiIgY3k9IjMxMS4zNSIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjU2MS4xMSIgY3k9IjMxMS4zNSIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjU1OC4wNCIgY3k9IjI2Mi42OCIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjQ4Ny4yNCIgY3k9IjI1My42MyIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjQ4My45NCIgY3k9IjI1Ny4wMyIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjQ5OS42NSIgY3k9IjI3OC41MyIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjQ5OS44NSIgY3k9IjIxMS43NiIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjQ3My42NiIgY3k9IjI1MC4yNCIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjQ4OS4xOCIgY3k9IjI1OS4yOSIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMi1wb2ludC1nNiIgcm9sZT0icHJlc2VudGF0aW9uIj48Y2lyY2xlIGN4PSI0MjguMjciIGN5PSIzMTUuODgiIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3IiBzdHJva2U9IiNmZjYzNDciIHN0cm9rZS13aWR0aD0iMSI+PC9jaXJjbGU+PGNpcmNsZSBjeD0iNDg2LjQ2IiBjeT0iODkuNTMiIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3IiBzdHJva2U9IiNmZjYzNDciIHN0cm9rZS13aWR0aD0iMSI+PC9jaXJjbGU+PGNpcmNsZSBjeD0iNTQ0LjY2IiBjeT0iMjAyLjciIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3IiBzdHJva2U9IiNmZjYzNDciIHN0cm9rZS13aWR0aD0iMSI+PC9jaXJjbGU+PC9nPjwvZz48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMteS0yIj48ZyByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik01NS44NyAzMTUuODggTDUwLjIgMzE1Ljg4IE01NS44NyAyNTkuMjkgTDUwLjIgMjU5LjI5IE01NS44NyAyMDIuNyBMNTAuMiAyMDIuNyBNNTUuODcgMTQ2LjEyIEw1MC4yIDE0Ni4xMiBNNTUuODcgODkuNTMgTDUwLjIgODkuNTMgTTU1Ljg3IDMyLjk0IEw1MC4yIDMyLjk0IiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjx0ZXh0IHg9IjE3Ljg5NTY2OTI5MTMzODU3OCIgeT0iMjg0LjAwODQzNzUzOTgzNTgiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjkuNjU5Nzc1IDMxLjg2Nzc3OSkiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjEwPC90ZXh0Pjx0ZXh0IHg9IjE3Ljg5NTY2OTI5MTMzODU3OCIgeT0iMjI3LjQyMTc3OTMzMzA1NDQyIiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSAzMS44Njc3NzkpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJlbmQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj4xNTwvdGV4dD48dGV4dCB4PSIxNy44OTU2NjkyOTEzMzg1NzgiIHk9IjE3MC44MzUxMjExMjYyNzMiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjkuNjU5Nzc1IDMxLjg2Nzc3OSkiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjIwPC90ZXh0Pjx0ZXh0IHg9IjE3Ljg5NTY2OTI5MTMzODU3OCIgeT0iMTE0LjI0ODQ2MjkxOTQ5MTYzIiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSAzMS44Njc3NzkpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJlbmQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj4yNTwvdGV4dD48dGV4dCB4PSIxNy44OTU2NjkyOTEzMzg1NzgiIHk9IjU3LjY2MTgwNDcxMjcxMDIyIiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSAzMS44Njc3NzkpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJlbmQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj4zMDwvdGV4dD48dGV4dCB4PSIxNy44OTU2NjkyOTEzMzg1NzgiIHk9IjEuMDc1MTQ2NTA1OTI4ODQyIiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSAzMS44Njc3NzkpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJlbmQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj4zNTwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMteC0zIj48ZyByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik04Mi4zNSAzMjkuNCBMODIuMzUgMzM1LjA3IE0xMjEuMTUgMzI5LjQgTDEyMS4xNSAzMzUuMDcgTTE1OS45NSAzMjkuNCBMMTU5Ljk1IDMzNS4wNyBNMTk4Ljc0IDMyOS40IEwxOTguNzQgMzM1LjA3IiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjx0ZXh0IHg9IjI2LjQ4MTA3NDgwNjU2MTAzNiIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+MjwvdGV4dD48dGV4dCB4PSI2NS4yNzgzNDIxMjI1OTgiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPjM8L3RleHQ+PHRleHQgeD0iMTA0LjA3NTYwOTQzODYzNDk3IiB5PSI4LjMxNDk2MDYyOTkyMTI2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyAzMjkuNDAwNDIpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJ0ZXh0LWJlZm9yZS1lZGdlIj40PC90ZXh0Pjx0ZXh0IHg9IjE0Mi44NzI4NzY3NTQ2NzE5MiIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+NTwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMteC01Ij48ZyByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik0yNTUuMzEgMzI5LjQgTDI1NS4zMSAzMzUuMDcgTTI5NC4xMSAzMjkuNCBMMjk0LjExIDMzNS4wNyBNMzMyLjkgMzI5LjQgTDMzMi45IDMzNS4wNyBNMzcxLjcgMzI5LjQgTDM3MS43IDMzNS4wNyIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjMzMzMzMzIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJidXR0IiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48dGV4dCB4PSIyNi40ODEwNzQ4MDY1NjEwMzYiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjI4LjgyNzM4IDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPjI8L3RleHQ+PHRleHQgeD0iNjUuMjc4MzQyMTIyNTk4IiB5PSI4LjMxNDk2MDYyOTkyMTI2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDIyOC44MjczOCAzMjkuNDAwNDIpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJ0ZXh0LWJlZm9yZS1lZGdlIj4zPC90ZXh0Pjx0ZXh0IHg9IjEwNC4wNzU2MDk0Mzg2MzQ5NyIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSAyMjguODI3MzggMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+NDwvdGV4dD48dGV4dCB4PSIxNDIuODcyODc2NzU0NjcxOTIiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjI4LjgyNzM4IDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPjU8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJheGlzLXgtNyI+PGcgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNNDI4LjI3IDMyOS40IEw0MjguMjcgMzM1LjA3IE00NjcuMDYgMzI5LjQgTDQ2Ny4wNiAzMzUuMDcgTTUwNS44NiAzMjkuNCBMNTA1Ljg2IDMzNS4wNyBNNTQ0LjY2IDMyOS40IEw1NDQuNjYgMzM1LjA3IiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjx0ZXh0IHg9IjI2LjQ4MTA3NDgwNjU2MTA0NyIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA0MDEuNzg0MzMgMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+MjwvdGV4dD48dGV4dCB4PSI2NS4yNzgzNDIxMjI1OTgwMiIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA0MDEuNzg0MzMgMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+MzwvdGV4dD48dGV4dCB4PSIxMDQuMDc1NjA5NDM4NjM1IiB5PSI4LjMxNDk2MDYyOTkyMTI2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDQwMS43ODQzMyAzMjkuNDAwNDIpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJ0ZXh0LWJlZm9yZS1lZGdlIj40PC90ZXh0Pjx0ZXh0IHg9IjE0Mi44NzI4NzY3NTQ2NzE5OCIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA0MDEuNzg0MzMgMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+NTwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9InN0cmlwLTEtMSI+PHBhdGggZD0iTTU1Ljg3IDcuMzEgTDIyMi43OCA3LjMxIEwyMjIuNzggMzEuODcgTDU1Ljg3IDMxLjg3IFoiIGZpbGw9IiNkOWQ5ZDkiIC8+PGcgY2xpcC1wYXRoPSJ1cmwoI3ZwLXVubmFtZWQtY2h1bmstNC0xLWMzKSI+PHRleHQgeD0iODMuNDU0ODYxODYwMTYxMzIiIHk9IjEyLjI4MDkyMTkxNjAxMDQ5OSIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMWExYTFhIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj40PC90ZXh0PjwvZz48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9InN0cmlwLTEtMiI+PHBhdGggZD0iTTIyOC44MyA3LjMxIEwzOTUuNzQgNy4zMSBMMzk1Ljc0IDMxLjg3IEwyMjguODMgMzEuODcgWiIgZmlsbD0iI2Q5ZDlkOSIgLz48ZyBjbGlwLXBhdGg9InVybCgjdnAtdW5uYW1lZC1jaHVuay00LTEtYzQpIj48dGV4dCB4PSI4My40NTQ4NjE4NjAxNjEzMiIgeT0iMTIuMjgwOTIxOTE2MDEwNDk5IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDIyOC44MjczOCA3LjMwNTkzNikiIGZpbGw9IiMxYTFhMWEiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjY8L3RleHQ+PC9nPjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0ic3RyaXAtMS0zIj48cGF0aCBkPSJNNDAxLjc4IDcuMzEgTDU2OC42OSA3LjMxIEw1NjguNjkgMzEuODcgTDQwMS43OCAzMS44NyBaIiBmaWxsPSIjZDlkOWQ5IiAvPjxnIGNsaXAtcGF0aD0idXJsKCN2cC11bm5hbWVkLWNodW5rLTQtMS1jNSkiPjx0ZXh0IHg9IjgzLjQ1NDg2MTg2MDE2MTM0IiB5PSIxMi4yODA5MjE5MTYwMTA0OTkiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNDAxLjc4NDMzIDcuMzA1OTM2KSIgZmlsbD0iIzFhMWExYSIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+ODwvdGV4dD48L2c+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJheGlzLXRpdGxlLXkiPjx0ZXh0IHg9IjExLjE3NjkxOTI5MTMzODU4NSIgeT0iMTQ4Ljc2NjMyNDQyNTYyODI4IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDcuMzA1OTM2IDMxLjg2Nzc3OSkgcm90YXRlKC05MCAxMS4xNzY5MTkyOTEzMzg1ODUgMTQ4Ljc2NjMyNDQyNTYyODI4KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPm1wZzwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMtdGl0bGUteCI+PHRleHQgeD0iMjU2LjQxMTgyOTY3NDk3MjIiIHk9IjExLjE3NjkxOTI5MTMzODU3OCIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgMzU0LjM0MDI0KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPnd0PC90ZXh0PjwvZz48L2c+PC9nPjwvc3ZnPg==)

### Facet variables given as strings name columns

`facet_wrap("my var")` and `facet_wrap(c("cyl", "a-b"))` facet by the
columns with those names, and
[`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
takes such names in `rows` and `cols` too. ggplot2 parses each string as
R code, so `"my var"` is a syntax error there and `"a-b"` facets by `a`
minus `b`; its
[`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
reads strings in `rows` the same way and refuses them in `cols`. A
single string holding a `~`, such as `"am ~ cyl"`, is read as a formula
in both.

Why: a character vector of facet variables is nearly always a vector of
column names, and a column name need not be valid R code.

For an expression, use a formula or
[`vars()`](https://r-vellum.github.io/vellumplot/reference/vars.md):
`facet_wrap(~ a - b)` or `facet_wrap(vars(a - b))`.

## Stats

### Counting a numeric variable draws a discrete axis

`mark_bar(x = cyl)` with numeric `cyl` counts each distinct value and
draws one band per value, labelled 4, 6 and 8. ggplot2 keeps a
continuous axis with bars at 4, 6 and 8.

Why: a count is a summary per category, so the counted values become
categories.

For a continuous axis, count first and draw the counts:

``` r

counts <- as.data.frame(table(cyl = mtcars$cyl))
counts$cyl <- as.numeric(as.character(counts$cyl))
vplot(counts) |> mark_bar(x = cyl, y = Freq)
```

![](data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIxMDAlIiBoZWlnaHQ9IjEwMCUiIHN0eWxlPSJ3aWR0aDoxMDAlIiB2aWV3Ym94PSIwIDAgNTc2IDM4NCIgcm9sZT0iaW1nIiBhcmlhLWxhYmVsbGVkYnk9InZwLXVubmFtZWQtY2h1bmstNS0xLWQiPjxkZXNjIGlkPSJ2cC11bm5hbWVkLWNodW5rLTUtMS1kIj5BIGJhciBjaGFydC4gSXQgcGxvdHMgRnJlcSAodmVydGljYWwgYXhpcykgYWdhaW5zdCBjeWwgKGhvcml6b250YWwgYXhpcykuIEJhc2VkIG9uIDMgb2JzZXJ2YXRpb25zLjwvZGVzYz48ZGVmcz48Y2xpcHBhdGggaWQ9InZwLXVubmFtZWQtY2h1bmstNS0xLWMwIiBjbGlwcGF0aHVuaXRzPSJ1c2VyU3BhY2VPblVzZSI+PHBhdGggZD0iTTU1Ljg3MDQwMzI4OTc5NDkyIDcuMzA1OTM1ODU5NjgwMTc2IEw1NjguNjk0MDYyNjM5NzM5MyA3LjMwNTkzNTg1OTY4MDE3NiBMNTY4LjY5NDA2MjYzOTczOTMgMzI5LjQwMDQyODU0Mjk1Nzc0IEw1NS44NzA0MDMyODk3OTQ5MiAzMjkuNDAwNDI4NTQyOTU3NzQgWiIgLz48L2NsaXBwYXRoPjwvZGVmcz48cmVjdCB3aWR0aD0iNTc2IiBoZWlnaHQ9IjM4NCIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIxIiAvPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJwbG90Ij48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGxvdC1iYWNrZ3JvdW5kIj48ZyByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik0wIDAgTDU3NiAwIEw1NzYgMzg0IEwwIDM4NCBaIiBmaWxsPSIjZmZmZmZmIiAvPjwvZz48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9InBhbmVsLWFyZWEiPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJwYW5lbC0xLTEiIGNsaXAtcGF0aD0idXJsKCN2cC11bm5hbWVkLWNodW5rLTUtMS1jMCkiPjxnIGRhdGEtdmVsbHVtLXBhbj0icGFuZWwtMS0xIj48cGF0aCBkPSJNNTUuODcgNy4zMSBMNTY4LjY5IDcuMzEgTDU2OC42OSAzMjkuNCBMNTUuODcgMzI5LjQgWiIgZmlsbD0iI2ViZWJlYiIgLz48ZyByb2xlPSJncmlkIj48cGF0aCBkPSJNMTExLjMzIDMyOS40IEwxMTEuMzMgNy4zMSBNMTkxLjcxIDMyOS40IEwxOTEuNzEgNy4zMSBNMjcyLjA5IDMyOS40IEwyNzIuMDkgNy4zMSBNMzUyLjQ3IDMyOS40IEwzNTIuNDcgNy4zMSBNNDMyLjg1IDMyOS40IEw0MzIuODUgNy4zMSBNNTEzLjIzIDMyOS40IEw1MTMuMjMgNy4zMSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjAuNSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyByb2xlPSJncmlkIj48cGF0aCBkPSJNNTUuODcgMjYyLjQ3IEw1NjguNjkgMjYyLjQ3IE01NS44NyAxNTcuOSBMNTY4LjY5IDE1Ny45IE01NS44NyA1My4zMiBMNTY4LjY5IDUzLjMyIiBmaWxsPSJub25lIiBzdHJva2U9IiNmZmZmZmYiIHN0cm9rZS13aWR0aD0iMC41IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIHJvbGU9ImdyaWQiPjxwYXRoIGQ9Ik03MS4xNCAzMjkuNCBMNzEuMTQgNy4zMSBNMTUxLjUyIDMyOS40IEwxNTEuNTIgNy4zMSBNMjMxLjkgMzI5LjQgTDIzMS45IDcuMzEgTTMxMi4yOCAzMjkuNCBMMzEyLjI4IDcuMzEgTTM5Mi42NiAzMjkuNCBMMzkyLjY2IDcuMzEgTTQ3My4wNCAzMjkuNCBMNDczLjA0IDcuMzEgTTU1My40MiAzMjkuNCBMNTUzLjQyIDcuMzEiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZmZmZiIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIHJvbGU9ImdyaWQiPjxwYXRoIGQ9Ik01NS44NyAzMTQuNzYgTDU2OC42OSAzMTQuNzYgTTU1Ljg3IDIxMC4xOCBMNTY4LjY5IDIxMC4xOCBNNTUuODcgMTA1LjYxIEw1NjguNjkgMTA1LjYxIiBmaWxsPSJub25lIiBzdHJva2U9IiNmZmZmZmYiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1iYXItZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTc5LjE4IDg0LjY5IEwyMjMuODYgODQuNjkgTDIyMy44NiAzMTQuNzYgTDc5LjE4IDMxNC43NiBaIiBmaWxsPSIjNTk1OTU5IiAvPjxwYXRoIGQ9Ik0yMzkuOTQgMTY4LjM1IEwzODQuNjIgMTY4LjM1IEwzODQuNjIgMzE0Ljc2IEwyMzkuOTQgMzE0Ljc2IFoiIGZpbGw9IiM1OTU5NTkiIC8+PHBhdGggZD0iTTQwMC43IDIxLjk1IEw1NDUuMzggMjEuOTUgTDU0NS4zOCAzMTQuNzYgTDQwMC43IDMxNC43NiBaIiBmaWxsPSIjNTk1OTU5IiAvPjwvZz48L2c+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJheGlzLXktMSI+PGcgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNNTUuODcgMzE0Ljc2IEw1MC4yIDMxNC43NiBNNTUuODcgMjEwLjE4IEw1MC4yIDIxMC4xOCBNNTUuODcgMTA1LjYxIEw1MC4yIDEwNS42MSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjMzMzMzMzIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJidXR0IiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48dGV4dCB4PSIxNy44OTU2NjkyOTEzMzg1NzgiIHk9IjMwNy40NTM4MzM5MjQ5NDY3NiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSAyOS42NTk3NzUgNy4zMDU5MzYpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJlbmQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj4wPC90ZXh0Pjx0ZXh0IHg9IjE3Ljg5NTY2OTI5MTMzODU3OCIgeT0iMjAyLjg3NzY5OTkzNjg2OTYyIiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSA3LjMwNTkzNikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjU8L3RleHQ+PHRleHQgeD0iMTcuODk1NjY5MjkxMzM4NTc4IiB5PSI5OC4zMDE1NjU5NDg3OTI0NyIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSAyOS42NTk3NzUgNy4zMDU5MzYpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJlbmQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj4xMDwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMteC0zIj48ZyByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik03MS4xNCAzMjkuNCBMNzEuMTQgMzM1LjA3IE0xNTEuNTIgMzI5LjQgTDE1MS41MiAzMzUuMDcgTTIzMS45IDMyOS40IEwyMzEuOSAzMzUuMDcgTTMxMi4yOCAzMjkuNCBMMzEyLjI4IDMzNS4wNyBNMzkyLjY2IDMyOS40IEwzOTIuNjYgMzM1LjA3IE00NzMuMDQgMzI5LjQgTDQ3My4wNCAzMzUuMDcgTTU1My40MiAzMjkuNCBMNTUzLjQyIDMzNS4wNyIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjMzMzMzMzIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJidXR0IiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48dGV4dCB4PSIxNS4yNzIxNzc5NDMwMjM0MTUiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPjM8L3RleHQ+PHRleHQgeD0iOTUuNjUyMDYxODUzNjcyOTkiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPjQ8L3RleHQ+PHRleHQgeD0iMTc2LjAzMTk0NTc2NDMyMjYiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPjU8L3RleHQ+PHRleHQgeD0iMjU2LjQxMTgyOTY3NDk3MjEiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPjY8L3RleHQ+PHRleHQgeD0iMzM2Ljc5MTcxMzU4NTYyMTY2IiB5PSI4LjMxNDk2MDYyOTkyMTI2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyAzMjkuNDAwNDIpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJ0ZXh0LWJlZm9yZS1lZGdlIj43PC90ZXh0Pjx0ZXh0IHg9IjQxNy4xNzE1OTc0OTYyNzEyNiIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+ODwvdGV4dD48dGV4dCB4PSI0OTcuNTUxNDgxNDA2OTIwODYiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPjk8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJheGlzLXRpdGxlLXkiPjx0ZXh0IHg9IjExLjE3NjkxOTI5MTMzODU4NSIgeT0iMTYxLjA0NzI0NjM0MTYzODc4IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDcuMzA1OTM2IDcuMzA1OTM2KSByb3RhdGUoLTkwIDExLjE3NjkxOTI5MTMzODU4NSAxNjEuMDQ3MjQ2MzQxNjM4NzgpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+RnJlcTwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMtdGl0bGUteCI+PHRleHQgeD0iMjU2LjQxMTgyOTY3NDk3MjIiIHk9IjExLjE3NjkxOTI5MTMzODU3OCIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgMzU0LjM0MDI0KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPmN5bDwvdGV4dD48L2c+PC9nPjwvZz48L3N2Zz4=)

### Contour levels from `bins =` are rounded

For `bins =`, vellumplot picks round contour levels with
[`pretty()`](https://rdrr.io/r/base/pretty.html), so `bins` is a target,
not an exact count. ggplot2 splits the range into exactly `bins` equal
steps: for the density of `faithful` with `bins = 3`, vellumplot draws
levels 0.01 and 0.02, and ggplot2 levels 0.009 and 0.018. This applies
to
[`mark_contour()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md),
[`mark_contour_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md),
[`mark_density_2d()`](https://r-vellum.github.io/vellumplot/reference/mark_density_2d.md)
and
[`mark_density_2d_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_density_2d.md).

Why: round levels are easier to read in a legend.

For exact levels, pass `breaks =` (or `binwidth =`).

### A frequency polygon on a sqrt axis ends at zero

A frequency polygon adds a zero-count point one bin beyond each end. On
a
[`scale_x_sqrt()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
axis that padding point can fall below zero; vellumplot holds it at
zero, while ggplot2 places it at its negative position in square-root
space.

Why: a sqrt axis has no values below zero.

There is no option for the ggplot2 result.

### A nudge past a sqrt axis’s origin stops at zero

[`position_nudge()`](https://r-vellum.github.io/vellumplot/reference/position.md)
shifts in square-root units on a
[`scale_y_sqrt()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md)
axis, as in ggplot2. A point or bar end nudged below zero there
(`y = 0.25` with `position_nudge(y = -1)`, or the base of a bar nudged
down) is held at zero; ggplot2 places it at its negative position in
square-root space.

Why: a sqrt axis has no values below zero.

There is no option for the ggplot2 result.

### Hexagon cells differ from ggplot2’s

[`mark_hex()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
bins on its own hexagonal lattice, with flat-topped cells. ggplot2 uses
the hexbin package’s lattice with pointy-topped cells. The cells sit at
other positions, so their number and counts do not match ggplot2’s for
the same `bins`.

Why: the lattice is vellumplot’s own and needs no extra package. Neither
lattice is more correct.

There is no option for ggplot2’s lattice.

### A grouped dot plot stacks its groups together

[`mark_dotplot()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
bins the whole layer at once, and the dots of every group (a mapped
`fill`, say) stack in one pile per bin, each group a band of it.
ggplot2’s `geom_dotplot()` by default bins each group on its own
(`binpositions = "bygroup"`) and draws each group’s stacks from the
axis, so groups that share a bin overlap.

Why: overlapping stacks hide dots, and a single pile per bin keeps every
dot visible and counts the bin as a whole.

This matches `geom_dotplot(binpositions = "all", stackgroups = TRUE)`.
There is no option for ggplot2’s default.

### Missing weights count as zero, without a warning

vellumplot treats an `NA` weight as 0 on every mark that takes a
`weight`. ggplot2 handles them differently from stat to stat:
`stat_ecdf()` also replaces them by 0 but warns, a loess smooth drops
those rows before fitting (which changes the fit), `stat_boxplot()`
drops them with a “Removed rows” warning, and `stat_density()` fails the
whole layer (“‘weights’ must all be finite”).

Why: one rule for every mark.

To match ggplot2’s loess and boxplot results, drop the rows with missing
weights before plotting.

### `mark_summary()` groups numeric x by its printed value

[`mark_summary()`](https://r-vellum.github.io/vellumplot/reference/mark_boxplot.md)
groups a numeric `x` by its value printed to 15 significant digits, so
two values that differ only beyond that are summarised together. ggplot2
groups by the exact value.

Why: the difference shows only for values that print the same, where
merging them is what you would expect.

To group by the exact value, number the distinct values and group by
that number. `factor(x)` does not help, since its levels are the same
printed values.

``` r

d <- data.frame(x = c(1, 1 + 1e-15, 2), y = c(1, 3, 5))
d$id <- match(d$x, unique(d$x))
vplot(d) |> mark_summary(x = x, y = y, group = id)
```

![](data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIxMDAlIiBoZWlnaHQ9IjEwMCUiIHN0eWxlPSJ3aWR0aDoxMDAlIiB2aWV3Ym94PSIwIDAgNTc2IDM4NCIgcm9sZT0iaW1nIiBhcmlhLWxhYmVsbGVkYnk9InZwLXVubmFtZWQtY2h1bmstNi0xLWQiPjxkZXNjIGlkPSJ2cC11bm5hbWVkLWNodW5rLTYtMS1kIj5BIHN1bW1hcnkgcGxvdC4gSXQgcGxvdHMgeSAodmVydGljYWwgYXhpcykgYWdhaW5zdCB4IChob3Jpem9udGFsIGF4aXMpLiBCYXNlZCBvbiAzIG9ic2VydmF0aW9ucy48L2Rlc2M+PGRlZnM+PGNsaXBwYXRoIGlkPSJ2cC11bm5hbWVkLWNodW5rLTYtMS1jMCIgY2xpcHBhdGh1bml0cz0idXNlclNwYWNlT25Vc2UiPjxwYXRoIGQ9Ik00OC4yNDU0MDMyODk3OTQ5MiA3LjMwNTkzNTg1OTY4MDE3NiBMNTY4LjY5NDA2MjYzOTczOTMgNy4zMDU5MzU4NTk2ODAxNzYgTDU2OC42OTQwNjI2Mzk3MzkzIDMyOS40MDA0Mjg1NDI5NTc3NCBMNDguMjQ1NDAzMjg5Nzk0OTIgMzI5LjQwMDQyODU0Mjk1Nzc0IFoiIC8+PC9jbGlwcGF0aD48L2RlZnM+PHJlY3Qgd2lkdGg9IjU3NiIgaGVpZ2h0PSIzODQiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMSIgLz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGxvdCI+PGcgZGF0YS12ZWxsdW0tcGFuZWw9InBsb3QtYmFja2dyb3VuZCI+PGcgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMCAwIEw1NzYgMCBMNTc2IDM4NCBMMCAzODQgWiIgZmlsbD0iI2ZmZmZmZiIgLz48L2c+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJwYW5lbC1hcmVhIj48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGFuZWwtMS0xIiBjbGlwLXBhdGg9InVybCgjdnAtdW5uYW1lZC1jaHVuay02LTEtYzApIj48ZyBkYXRhLXZlbGx1bS1wYW49InBhbmVsLTEtMSI+PHBhdGggZD0iTTQ4LjI1IDcuMzEgTDU2OC42OSA3LjMxIEw1NjguNjkgMzI5LjQgTDQ4LjI1IDMyOS40IFoiIGZpbGw9IiNlYmViZWIiIC8+PGcgcm9sZT0iZ3JpZCI+PHBhdGggZD0iTTEzMS4wNCAzMjkuNCBMMTMxLjA0IDcuMzEgTTI0OS4zMyAzMjkuNCBMMjQ5LjMzIDcuMzEgTTM2Ny42MSAzMjkuNCBMMzY3LjYxIDcuMzEgTTQ4NS45IDMyOS40IEw0ODUuOSA3LjMxIiBmaWxsPSJub25lIiBzdHJva2U9IiNmZmZmZmYiIHN0cm9rZS13aWR0aD0iMC41IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIHJvbGU9ImdyaWQiPjxwYXRoIGQ9Ik00OC4yNSAyNzguMTYgTDU2OC42OSAyNzguMTYgTTQ4LjI1IDIwNC45NSBMNTY4LjY5IDIwNC45NSBNNDguMjUgMTMxLjc1IEw1NjguNjkgMTMxLjc1IE00OC4yNSA1OC41NSBMNTY4LjY5IDU4LjU1IiBmaWxsPSJub25lIiBzdHJva2U9IiNmZmZmZmYiIHN0cm9rZS13aWR0aD0iMC41IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIHJvbGU9ImdyaWQiPjxwYXRoIGQ9Ik03MS45IDMyOS40IEw3MS45IDcuMzEgTTE5MC4xOSAzMjkuNCBMMTkwLjE5IDcuMzEgTTMwOC40NyAzMjkuNCBMMzA4LjQ3IDcuMzEgTTQyNi43NSAzMjkuNCBMNDI2Ljc1IDcuMzEgTTU0NS4wNCAzMjkuNCBMNTQ1LjA0IDcuMzEiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZmZmZiIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIHJvbGU9ImdyaWQiPjxwYXRoIGQ9Ik00OC4yNSAzMTQuNzYgTDU2OC42OSAzMTQuNzYgTTQ4LjI1IDI0MS41NiBMNTY4LjY5IDI0MS41NiBNNDguMjUgMTY4LjM1IEw1NjguNjkgMTY4LjM1IE00OC4yNSA5NS4xNSBMNTY4LjY5IDk1LjE1IE00OC4yNSAyMS45NSBMNTY4LjY5IDIxLjk1IiBmaWxsPSJub25lIiBzdHJva2U9IiNmZmZmZmYiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1wb2ludC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48Y2lyY2xlIGN4PSI3MS45IiBjeT0iMzE0Ljc2IiByPSIzLjc4IiBmaWxsPSIjMDAwMDAwIiBzdHJva2U9IiMwMDAwMDAiIHN0cm9rZS13aWR0aD0iMSI+PC9jaXJjbGU+PGNpcmNsZSBjeD0iNzEuOSIgY3k9IjE2OC4zNSIgcj0iMy43OCIgZmlsbD0iIzAwMDAwMCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjU0NS4wNCIgY3k9IjIxLjk1IiByPSIzLjc4IiBmaWxsPSIjMDAwMDAwIiBzdHJva2U9IiMwMDAwMDAiIHN0cm9rZS13aWR0aD0iMSI+PC9jaXJjbGU+PC9nPjwvZz48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMteS0xIj48ZyByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik00OC4yNSAzMTQuNzYgTDQyLjU4IDMxNC43NiBNNDguMjUgMjQxLjU2IEw0Mi41OCAyNDEuNTYgTTQ4LjI1IDE2OC4zNSBMNDIuNTggMTY4LjM1IE00OC4yNSA5NS4xNSBMNDIuNTggOTUuMTUgTTQ4LjI1IDIxLjk1IEw0Mi41OCAyMS45NSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjMzMzMzMzIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJidXR0IiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48dGV4dCB4PSIxMC4yNzA2NjkyOTEzMzg1ODMiIHk9IjMwNy40NTM4MzM5MjQ5NDY3NiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSAyOS42NTk3NzUgNy4zMDU5MzYpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJlbmQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj4xPC90ZXh0Pjx0ZXh0IHg9IjEwLjI3MDY2OTI5MTMzODU4MyIgeT0iMjM0LjI1MDU0MDEzMzI5MjgiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjkuNjU5Nzc1IDcuMzA1OTM2KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0iZW5kIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+MjwvdGV4dD48dGV4dCB4PSIxMC4yNzA2NjkyOTEzMzg1ODMiIHk9IjE2MS4wNDcyNDYzNDE2Mzg3OCIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSAyOS42NTk3NzUgNy4zMDU5MzYpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJlbmQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj4zPC90ZXh0Pjx0ZXh0IHg9IjEwLjI3MDY2OTI5MTMzODU4MyIgeT0iODcuODQzOTUyNTQ5OTg0NzgiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjkuNjU5Nzc1IDcuMzA1OTM2KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0iZW5kIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+NDwvdGV4dD48dGV4dCB4PSIxMC4yNzA2NjkyOTEzMzg1ODMiIHk9IjE0LjY0MDY1ODc1ODMzMDgwMSIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSAyOS42NTk3NzUgNy4zMDU5MzYpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJlbmQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj41PC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0iYXhpcy14LTMiPjxnIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTcxLjkgMzI5LjQgTDcxLjkgMzM1LjA3IE0xOTAuMTkgMzI5LjQgTDE5MC4xOSAzMzUuMDcgTTMwOC40NyAzMjkuNCBMMzA4LjQ3IDMzNS4wNyBNNDI2Ljc1IDMyOS40IEw0MjYuNzUgMzM1LjA3IE01NDUuMDQgMzI5LjQgTDU0NS4wNCAzMzUuMDciIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzMzMzMzMyIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0iYnV0dCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PHRleHQgeD0iMjMuNjU2NzU3MjQzMTc5MzEiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNDguMjQ1NDAzIDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPjEuMDA8L3RleHQ+PHRleHQgeD0iMTQxLjk0MDU0MzQ1OTA3NTc3IiB5PSI4LjMxNDk2MDYyOTkyMTI2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDQ4LjI0NTQwMyAzMjkuNDAwNDIpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJ0ZXh0LWJlZm9yZS1lZGdlIj4xLjI1PC90ZXh0Pjx0ZXh0IHg9IjI2MC4yMjQzMjk2NzQ5NzIyNCIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA0OC4yNDU0MDMgMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+MS41MDwvdGV4dD48dGV4dCB4PSIzNzguNTA4MTE1ODkwODY4NyIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA0OC4yNDU0MDMgMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+MS43NTwvdGV4dD48dGV4dCB4PSI0OTYuNzkxOTAyMTA2NzY1MiIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA0OC4yNDU0MDMgMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+Mi4wMDwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMtdGl0bGUteSI+PHRleHQgeD0iMTEuMTc2OTE5MjkxMzM4NTgyIiB5PSIxNjEuMDQ3MjQ2MzQxNjM4NzgiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNy4zMDU5MzYgNy4zMDU5MzYpIHJvdGF0ZSgtOTAgMTEuMTc2OTE5MjkxMzM4NTgyIDE2MS4wNDcyNDYzNDE2Mzg3OCkiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxNC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj55PC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0iYXhpcy10aXRsZS14Ij48dGV4dCB4PSIyNjAuMjI0MzI5Njc0OTcyMiIgeT0iMTEuMTc2OTE5MjkxMzM4NTc4IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDQ4LjI0NTQwMyAzNTQuMzQwMjQpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+eDwvdGV4dD48L2c+PC9nPjwvZz48L3N2Zz4=)

### `stat =` works on the cartesian marks only

A ggplot2 geom takes any stat whose output it can draw. vellumplot’s
cartesian marks take one the same way
(`mark_line(x = mpg, stat = "density")`,
`mark_errorbar(stat = "summary")`; see the Stats section of
[`?mark_point`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)),
but the marks that compute a stat of their own
([`mark_histogram()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md),
[`mark_smooth()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md),
…) and the graph, spatial and layout marks take none, and the box plot,
violin, ridgeline and half-eye stats draw only through their own marks:
`mark_point(stat = "boxplot")` is an error, where ggplot2 tries it. A
stat whose output lacks an aesthetic the mark needs
(`mark_errorbar(stat = "aggregate")`) is an error naming it, where
ggplot2 reports the missing aesthetic when it draws.

Why: the marks that compute their own stat, and the box plot and violin
stats, which keep the layer’s rows, have no other output a second mark
could draw.

For a box plot’s numbers on another mark, compute them with your own
summary and draw them with an identity mark.

### `mark_signif()` shows more digits near a star threshold

`mark_signif(label = "p")` writes a p-value to two significant digits,
as ggsignif does, but adds digits when two would round it onto or across
a star threshold (0.0001, 0.001, 0.01, 0.05). A p-value of 0.0499999
reads `p = 0.0499999`; ggsignif rounds it to 0.05, although
`label = "stars"` gives that p-value a star.

Why: the shown value stays on the same side of each threshold as the
p-value, so the number and the stars never disagree.

There is no option for ggsignif’s rounding.

### A box plot’s `after_stat()` values are in data units

On a transformed axis, `mark_boxplot(fill = after_stat(middle))` reads
each box’s median in data units: 26 for the four-cylinder cars of
`mtcars` on
[`scale_y_log10()`](https://r-vellum.github.io/vellumplot/reference/scale_x_continuous.md).
ggplot2 gives it in the transformed units, 1.41 there. The box itself is
the same in both, computed from the log values.

Why: vellumplot’s stats map their position outputs back to data units,
so
[`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md)
reads the values the axis labels show.

For the ggplot2 value, transform it yourself:
`fill = after_stat(log10(middle))`.

### A violin’s `after_stat()` values belong to its data rows

`mark_violin(fill = after_stat(density))` reads the violin’s density at
each data row’s own value. ggplot2’s `stat_ydensity()` returns a grid of
512 points per violin instead, and
[`after_stat()`](https://r-vellum.github.io/vellumplot/reference/after_stat.md)
reads the density at those. A violin is drawn in the fill of its first
row, as ggplot2 draws it in the fill of its first grid point. `width` is
the same in both, and so are `n` and the shape, as long as every value
lies inside the scale’s limits; `density`, `scaled`, `count` and
`violinwidth` are then the same curve, read at other points. A value the
scale squishes onto a limit, or an infinite value, is counted and
estimated where it is drawn, on the limit or the panel edge, where
ggplot2 estimates from the values before the scale moves them and leaves
an infinite value out: a violin with two infinite values has an `n` two
higher than ggplot2’s. ggplot2’s `wdensity` and `quantile` are not
provided. As in ggplot2, a density on a transformed axis is per
transformed unit.

Why: the violin stat keeps the layer’s rows, so they stay the violin’s
tooltip and selection keys and train the axes as the data does.

For a value that is the same over the whole violin, map `after_stat(n)`.

[`mark_ridgeline()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
and
[`mark_halfeye()`](https://r-vellum.github.io/vellumplot/reference/mark_halfeye.md)
read their densities the same way: each row’s `density`, `scaled` (and
its alias `ndensity`), `count` and `n` are its ridge’s or slab’s, at the
row’s own value, where ggridges and ggdist return a grid of points.

## Coordinates

### Polar bars fill the whole band

Under
[`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
and
[`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md),
bars on the angle axis fill their whole band, so the wedges of a rose or
coxcomb chart meet without gaps. ggplot2 draws them at 90% of the band,
with gaps between wedges.

Why: wedges that tile the circle are the usual look for these charts.

For the ggplot2 result on a rose or coxcomb chart, set
`mark_bar(width = 0.9)`: a constant width narrows polar bars as it does
Cartesian ones. A pie needs nothing: its radius spans the bars, so it
fills the disc at any width, as in ggplot2. The rings of a bullseye
(`coord_polar(theta = "y")` with several categories) take the same width
as in ggplot2, with the gaps between them.

### A discrete angle keeps its half band under `coord_radial(expand = FALSE)`

Under `coord_radial(expand = FALSE)`, a discrete angle axis still
reaches half a band past its first and last level, as it does under
[`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md),
in ggplot2 as in vellumplot. ggplot2’s `coord_radial(expand = FALSE)`
spans the angle from the first level to the last, so on a full circle
those two levels share one angle and their points draw on top of each
other. Continuous axes, and the radius, span exactly their data in both.

Why: a full turn has no ends, so a level at each end would collide.

For ggplot2’s angles, map the levels to numbers on a continuous axis.

### A pie under `coord_radial()` closes the circle

Under `coord_radial(theta = "y")`, a pie (stacked bars in a single ring,
or
[`mark_pie()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md)
and
[`mark_donut()`](https://r-vellum.github.io/vellumplot/reference/mark_pie.md))
sweeps the angle scale without its padding, so it closes the circle as
it does under
[`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md).
ggplot2’s
[`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
pads the angle scale, so its pie leaves a gap where the slices end. The
pie’s single ring also spans the whole radius, so it fills the disc;
ggplot2’s
[`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
pads its discrete radius 0.6 of a band each side, which leaves a hole at
the centre and a gap at the rim. Bars in several rings, such as a radial
bar chart or a bullseye, keep the padding, as in ggplot2.

Why: a pie with a gap does not read as parts of a whole.

For the ggplot2 result, draw the pie with
[`mark_bar()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md)
and give the angle scale its padding explicitly:
`scale_y_continuous(expand = c(0.05, 0))`. An explicit `expand` is
always kept, even when it equals the default.

### The radius axis of a full circle runs up the top spoke

Under
[`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
and a full-circle
[`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md),
the radius axis is drawn inside the panel, up the spoke from the centre
to the top of the rim: each break gets a tick pointing right and its
label just past it. ggplot2 draws the radius axis outside the panel, on
its left edge, from the centre’s height up, with the ticks pointing
left. On a partial circle (`coord_radial(end = )`) both draw it as
ggplot2 does: inside, along the start angle, on the side away from the
arc. There vellumplot also widens the panel’s box around the arc until
it holds the radius labels, so a small gauge never clips them; the arc
gets smaller where the page has no room to spare.

Why: the polar panel has no axis gutters, so the axis stays inside the
disc where the circles it labels are, and the panel keeps its whole
width.

The ticks and labels take the radius aesthetic’s elements
(`axis.ticks.y`, `axis.text.y` when the angle is `x`), so
[`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
styles or hides them as on a Cartesian axis.

### A `coord_trans()` axis is not padded past the transform’s domain

[`coord_trans()`](https://r-vellum.github.io/vellumplot/reference/coord_trans.md)
pads each axis in the transformed space, as ggplot2 does, so a log axis
over 1234 to 98765 runs from about 990 to 123000. Where that padding
reaches past what the transform can map back, such as below zero on a
`"sqrt"` axis whose data starts at 0, vellumplot ends the axis on the
data at that side. ggplot2 pads into the gap, so its axis starts a
little before the square root of zero.

Why: vellumplot keeps an axis’s range in data units, and no data value
lies there.

The other end, and axes whose padding stays inside the domain, match
ggplot2.

### A title over a locked panel wraps to the page

Under
[`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
[`coord_sf()`](https://r-vellum.github.io/vellumplot/reference/coord_sf.md),
[`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md),
[`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
or a theme `aspect.ratio`, the panel keeps its shape and may be narrower
than the page. A title, subtitle or caption aligned with the panel
(`plot.title.position = "panel"`, the default) starts at the panel’s
left edge, as in ggplot2, or centres on it, or ends at its right edge,
by its `hjust`. A long one wraps to the room from there to the edge of
the plot: a left-aligned title runs from the panel’s left edge to the
plot’s right margin (a single word longer than that is kept whole).
ggplot2 does not wrap titles, so a long one runs off the page.

A title aligned with the plot (`plot.title.position = "plot"`) starts at
the left edge of the plot’s grid, as in ggplot2, which a locked panel
narrows and centres along with it, so it is not flush with the plot
margin. It wraps the same way, from there to the plot’s right margin,
and so has a little more room than a title aligned with the panel.

Why: wrapping to the narrow panel itself would make a tall title of a
few words a line, and not wrapping would cut it off at the page edge.

## Marks

### `linewidth` is in lwd units, not millimetres

`linewidth` is in lwd units (1/96 inch, as `lwd` in grid and base R) on
every mark. ggplot2 reads `linewidth` in millimetres, so a value copied
from ggplot2 draws about 2.85 times thinner. To convert a ggplot2 width,
multiply it by `72.27 / 25.4`: ggplot2’s `linewidth = 0.5` is about
`linewidth = 1.42` here. Give the result as a number, or compute it
before the call: an expression such as `linewidth = 0.5 * 72.27 / 25.4`
is read as a mapping.

The defaults are chosen in lwd. Lines
([`mark_line()`](https://r-vellum.github.io/vellumplot/reference/mark_point.md),
[`mark_step()`](https://r-vellum.github.io/vellumplot/reference/mark_area.md),
[`mark_smooth()`](https://r-vellum.github.io/vellumplot/reference/mark_histogram.md))
default to 1.5, close to ggplot2’s 0.5 mm (1.4 lwd) line; ggplot2’s
smoother is twice as wide. Outlines of filled shapes (bars, tiles,
rectangles, polygons, areas, ribbons, filled contour bands) default to
0.5, thinner than ggplot2’s 0.5 mm (1.4 lwd). A mapped `linewidth` spans
0.5 to 4 lwd, and the levels of a discrete one
([`scale_linewidth_discrete()`](https://r-vellum.github.io/vellumplot/reference/scale_linewidth.md))
1 to 4 lwd, where ggplot2 spans 1 to 6 mm and 2 to 6 mm.

Why: lwd is the unit of grid, base R and vellum, and thin outlines keep
the fill in front.

``` r

vplot(mtcars) |>
  mark_bar(x = factor(cyl), fill = "grey80", color = "black",
    linewidth = 1.42) # ggplot2's 0.5 mm
```

![](data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIxMDAlIiBoZWlnaHQ9IjEwMCUiIHN0eWxlPSJ3aWR0aDoxMDAlIiB2aWV3Ym94PSIwIDAgNTc2IDM4NCIgcm9sZT0iaW1nIiBhcmlhLWxhYmVsbGVkYnk9InZwLXVubmFtZWQtY2h1bmstNy0xLWQiPjxkZXNjIGlkPSJ2cC11bm5hbWVkLWNodW5rLTctMS1kIj5BIGJhciBjaGFydC4gSXQgcGxvdHMgY291bnQgKHZlcnRpY2FsIGF4aXMpIGFnYWluc3QgZmFjdG9yKGN5bCkgKGhvcml6b250YWwgYXhpcykuIEJhc2VkIG9uIDMyIG9ic2VydmF0aW9ucy48L2Rlc2M+PGRlZnM+PGNsaXBwYXRoIGlkPSJ2cC11bm5hbWVkLWNodW5rLTctMS1jMCIgY2xpcHBhdGh1bml0cz0idXNlclNwYWNlT25Vc2UiPjxwYXRoIGQ9Ik01NS44NzA0MDMyODk3OTQ5MiA3LjMwNTkzNTg1OTY4MDE3NiBMNTY4LjY5NDA2MjYzOTczOTMgNy4zMDU5MzU4NTk2ODAxNzYgTDU2OC42OTQwNjI2Mzk3MzkzIDMyOS40MDA0Mjg1NDI5NTc3NCBMNTUuODcwNDAzMjg5Nzk0OTIgMzI5LjQwMDQyODU0Mjk1Nzc0IFoiIC8+PC9jbGlwcGF0aD48L2RlZnM+PHJlY3Qgd2lkdGg9IjU3NiIgaGVpZ2h0PSIzODQiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMSIgLz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGxvdCI+PGcgZGF0YS12ZWxsdW0tcGFuZWw9InBsb3QtYmFja2dyb3VuZCI+PGcgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMCAwIEw1NzYgMCBMNTc2IDM4NCBMMCAzODQgWiIgZmlsbD0iI2ZmZmZmZiIgLz48L2c+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJwYW5lbC1hcmVhIj48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGFuZWwtMS0xIiBjbGlwLXBhdGg9InVybCgjdnAtdW5uYW1lZC1jaHVuay03LTEtYzApIj48ZyBkYXRhLXZlbGx1bS1wYW49InBhbmVsLTEtMSI+PHBhdGggZD0iTTU1Ljg3IDcuMzEgTDU2OC42OSA3LjMxIEw1NjguNjkgMzI5LjQgTDU1Ljg3IDMyOS40IFoiIGZpbGw9IiNlYmViZWIiIC8+PGcgcm9sZT0iZ3JpZCI+PHBhdGggZD0iTTU1Ljg3IDI2Mi40NyBMNTY4LjY5IDI2Mi40NyBNNTUuODcgMTU3LjkgTDU2OC42OSAxNTcuOSBNNTUuODcgNTMuMzIgTDU2OC42OSA1My4zMiIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjAuNSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyByb2xlPSJncmlkIj48cGF0aCBkPSJNMTQxLjM0IDMyOS40IEwxNDEuMzQgNy4zMSBNMzEyLjI4IDMyOS40IEwzMTIuMjggNy4zMSBNNDgzLjIyIDMyOS40IEw0ODMuMjIgNy4zMSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgcm9sZT0iZ3JpZCI+PHBhdGggZD0iTTU1Ljg3IDMxNC43NiBMNTY4LjY5IDMxNC43NiBNNTUuODcgMjEwLjE4IEw1NjguNjkgMjEwLjE4IE01NS44NyAxMDUuNjEgTDU2OC42OSAxMDUuNjEiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZmZmZiIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWJhci1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNNjQuNDIgODQuNjkgTDIxOC4yNiA4NC42OSBMMjE4LjI2IDMxNC43NiBMNjQuNDIgMzE0Ljc2IFoiIGZpbGw9IiNjY2NjY2MiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIxLjQyIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PHBhdGggZD0iTTIzNS4zNiAxNjguMzUgTDM4OS4yMSAxNjguMzUgTDM4OS4yMSAzMTQuNzYgTDIzNS4zNiAzMTQuNzYgWiIgZmlsbD0iI2NjY2NjYyIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjEuNDIiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48cGF0aCBkPSJNNDA2LjMgMjEuOTUgTDU2MC4xNSAyMS45NSBMNTYwLjE1IDMxNC43NiBMNDA2LjMgMzE0Ljc2IFoiIGZpbGw9IiNjY2NjY2MiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIxLjQyIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjwvZz48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMteS0xIj48ZyByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik01NS44NyAzMTQuNzYgTDUwLjIgMzE0Ljc2IE01NS44NyAyMTAuMTggTDUwLjIgMjEwLjE4IE01NS44NyAxMDUuNjEgTDUwLjIgMTA1LjYxIiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjx0ZXh0IHg9IjE3Ljg5NTY2OTI5MTMzODU3OCIgeT0iMzA3LjQ1MzgzMzkyNDk0Njc2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSA3LjMwNTkzNikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjA8L3RleHQ+PHRleHQgeD0iMTcuODk1NjY5MjkxMzM4NTc4IiB5PSIyMDIuODc3Njk5OTM2ODY5NjIiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjkuNjU5Nzc1IDcuMzA1OTM2KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0iZW5kIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+NTwvdGV4dD48dGV4dCB4PSIxNy44OTU2NjkyOTEzMzg1NzgiIHk9Ijk4LjMwMTU2NTk0ODc5MjQ3IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSA3LjMwNTkzNikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjEwPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0iYXhpcy14LTMiPjxnIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTE0MS4zNCAzMjkuNCBMMTQxLjM0IDMzNS4wNyBNMzEyLjI4IDMyOS40IEwzMTIuMjggMzM1LjA3IE00ODMuMjIgMzI5LjQgTDQ4My4yMiAzMzUuMDciIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzMzMzMzMyIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0iYnV0dCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PHRleHQgeD0iODUuNDcwNjA5ODkxNjU3MzkiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPjQ8L3RleHQ+PHRleHQgeD0iMjU2LjQxMTgyOTY3NDk3MjIiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPjY8L3RleHQ+PHRleHQgeD0iNDI3LjM1MzA0OTQ1ODI4NyIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+ODwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMtdGl0bGUteSI+PHRleHQgeD0iMTEuMTc2OTE5MjkxMzM4NTg1IiB5PSIxNjEuMDQ3MjQ2MzQxNjM4NzgiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNy4zMDU5MzYgNy4zMDU5MzYpIHJvdGF0ZSgtOTAgMTEuMTc2OTE5MjkxMzM4NTg1IDE2MS4wNDcyNDYzNDE2Mzg3OCkiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxNC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5jb3VudDwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMtdGl0bGUteCI+PHRleHQgeD0iMjU2LjQxMTgyOTY3NDk3MjIiIHk9IjExLjE3NjkxOTI5MTMzODU3OCIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgMzU0LjM0MDI0KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPmZhY3RvcihjeWwpPC90ZXh0PjwvZz48L2c+PC9nPjwvc3ZnPg==)

### A dashed line with a mapped `linewidth` dashes one tapered ribbon

A line, path or step whose `linewidth` is mapped is one ribbon that
tapers between its vertices. With a dashed or dotted `linetype` that
ribbon is cut into dashes along its length, each a tapered piece, and
the pattern scales by the line’s mean width. ggplot2 draws such a line
as one segment per pair of vertices, each with its own width, so the
dash pattern starts again at every vertex and its dashes are as long as
that segment is wide.

Why: one ribbon keeps the taper and its joins smooth, and one dash
rhythm reads as one line.

There is no option for the ggplot2 result.

### A layer’s data function runs when the layer is added

A layer’s `data` may be a function or a one-sided formula of the plot
data, as in ggplot2 (`mark_point(data = ~ subset(.x, cyl == 4))`).
ggplot2 calls it each time the plot is built, on the plot data of that
moment; vellumplot calls it once, when the layer is added, and keeps the
data frame it returns as the layer’s data.

Why: a vellumplot spec holds its data, so a layer can be inspected,
compiled and exported without calling user code again.

The result is the same wherever the layer is drawn: a facet panel, a
page of
[`vl_render_all()`](https://r-vellum.github.io/vellumplot/reference/documents.md)
or an animation state takes the layer’s rows that belong to it, as it
takes the plot data’s.

### Violins are 80% of the band wide

[`mark_violin()`](https://r-vellum.github.io/vellumplot/reference/mark_violin.md)
draws a violin at most 0.8 of the band wide. ggplot2’s default width is
0.9.

Why: the gap keeps neighbouring violins apart.

There is no option to change the width.

### `color = NA` on points draws them without an outline

`mark_point(shape = 21, fill = "red", color = NA)` draws red points with
no outline. ggplot2 removes every point, with a “Removed rows” warning,
because it reads a missing colour as missing data.

Why: `color = NA` is the usual way to draw filled shapes without an
outline.

``` r

vplot(mtcars) |>
  mark_point(x = wt, y = mpg, shape = 21, fill = "tomato", color = NA, size = 3)
```

![](data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIxMDAlIiBoZWlnaHQ9IjEwMCUiIHN0eWxlPSJ3aWR0aDoxMDAlIiB2aWV3Ym94PSIwIDAgNTc2IDM4NCIgcm9sZT0iaW1nIiBhcmlhLWxhYmVsbGVkYnk9InZwLXVubmFtZWQtY2h1bmstOC0xLWQiPjxkZXNjIGlkPSJ2cC11bm5hbWVkLWNodW5rLTgtMS1kIj5BIHNjYXR0ZXIgcGxvdC4gSXQgcGxvdHMgbXBnICh2ZXJ0aWNhbCBheGlzKSBhZ2FpbnN0IHd0IChob3Jpem9udGFsIGF4aXMpLiBCYXNlZCBvbiAzMiBvYnNlcnZhdGlvbnMuPC9kZXNjPjxkZWZzPjxjbGlwcGF0aCBpZD0idnAtdW5uYW1lZC1jaHVuay04LTEtYzAiIGNsaXBwYXRodW5pdHM9InVzZXJTcGFjZU9uVXNlIj48cGF0aCBkPSJNNTUuODcwNDAzMjg5Nzk0OTIgNy4zMDU5MzU4NTk2ODAxNzYgTDU2OC42OTQwNjI2Mzk3MzkzIDcuMzA1OTM1ODU5NjgwMTc2IEw1NjguNjk0MDYyNjM5NzM5MyAzMjkuNDAwNDI4NTQyOTU3NzQgTDU1Ljg3MDQwMzI4OTc5NDkyIDMyOS40MDA0Mjg1NDI5NTc3NCBaIiAvPjwvY2xpcHBhdGg+PC9kZWZzPjxyZWN0IHdpZHRoPSI1NzYiIGhlaWdodD0iMzg0IiBmaWxsPSIjZmZmZmZmIiBmaWxsLW9wYWNpdHk9IjEiIC8+PGcgZGF0YS12ZWxsdW0tcGFuZWw9InBsb3QiPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJwbG90LWJhY2tncm91bmQiPjxnIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTAgMCBMNTc2IDAgTDU3NiAzODQgTDAgMzg0IFoiIGZpbGw9IiNmZmZmZmYiIC8+PC9nPjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGFuZWwtYXJlYSI+PGcgZGF0YS12ZWxsdW0tcGFuZWw9InBhbmVsLTEtMSIgY2xpcC1wYXRoPSJ1cmwoI3ZwLXVubmFtZWQtY2h1bmstOC0xLWMwKSI+PGcgZGF0YS12ZWxsdW0tcGFuPSJwYW5lbC0xLTEiPjxwYXRoIGQ9Ik01NS44NyA3LjMxIEw1NjguNjkgNy4zMSBMNTY4LjY5IDMyOS40IEw1NS44NyAzMjkuNCBaIiBmaWxsPSIjZWJlYmViIiAvPjxnIHJvbGU9ImdyaWQiPjxwYXRoIGQ9Ik03Ny42MyAzMjkuNCBMNzcuNjMgNy4zMSBNMTk2LjgzIDMyOS40IEwxOTYuODMgNy4zMSBNMzE2LjA0IDMyOS40IEwzMTYuMDQgNy4zMSBNNDM1LjI0IDMyOS40IEw0MzUuMjQgNy4zMSBNNTU0LjQ0IDMyOS40IEw1NTQuNDQgNy4zMSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjAuNSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyByb2xlPSJncmlkIj48cGF0aCBkPSJNNTUuODcgMjg4LjU5IEw1NjguNjkgMjg4LjU5IE01NS44NyAyMjYuMjkgTDU2OC42OSAyMjYuMjkgTTU1Ljg3IDE2My45OSBMNTY4LjY5IDE2My45OSBNNTUuODcgMTAxLjY5IEw1NjguNjkgMTAxLjY5IE01NS44NyAzOS4zOSBMNTY4LjY5IDM5LjM5IiBmaWxsPSJub25lIiBzdHJva2U9IiNmZmZmZmYiIHN0cm9rZS13aWR0aD0iMC41IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIHJvbGU9ImdyaWQiPjxwYXRoIGQ9Ik0xMzcuMjMgMzI5LjQgTDEzNy4yMyA3LjMxIE0yNTYuNDQgMzI5LjQgTDI1Ni40NCA3LjMxIE0zNzUuNjQgMzI5LjQgTDM3NS42NCA3LjMxIE00OTQuODQgMzI5LjQgTDQ5NC44NCA3LjMxIiBmaWxsPSJub25lIiBzdHJva2U9IiNmZmZmZmYiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyByb2xlPSJncmlkIj48cGF0aCBkPSJNNTUuODcgMzE5Ljc0IEw1NjguNjkgMzE5Ljc0IE01NS44NyAyNTcuNDQgTDU2OC42OSAyNTcuNDQgTTU1Ljg3IDE5NS4xNCBMNTY4LjY5IDE5NS4xNCBNNTUuODcgMTMyLjg0IEw1NjguNjkgMTMyLjg0IE01NS44NyA3MC41NCBMNTY4LjY5IDcwLjU0IE01NS44NyA4LjI0IEw1NjguNjkgOC4yNCIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtcG9pbnQtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PGNpcmNsZSBjeD0iMjExLjE0IiBjeT0iMTgyLjY4IiByPSIxMS4zNCIgZmlsbD0iI2ZmNjM0NyI+PC9jaXJjbGU+PGNpcmNsZSBjeD0iMjQxLjU0IiBjeT0iMTgyLjY4IiByPSIxMS4zNCIgZmlsbD0iI2ZmNjM0NyI+PC9jaXJjbGU+PGNpcmNsZSBjeD0iMTc1LjM4IiBjeT0iMTYwLjI1IiByPSIxMS4zNCIgZmlsbD0iI2ZmNjM0NyI+PC9jaXJjbGU+PGNpcmNsZSBjeD0iMjgyLjA2IiBjeT0iMTc3LjciIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3Ij48L2NpcmNsZT48Y2lyY2xlIGN4PSIzMDguODgiIGN5PSIyMTEuMzQiIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3Ij48L2NpcmNsZT48Y2lyY2xlIGN4PSIzMTEuMjciIGN5PSIyMTguODIiIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3Ij48L2NpcmNsZT48Y2lyY2xlIGN4PSIzMjQuMzgiIGN5PSIyNjYuMTciIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3Ij48L2NpcmNsZT48Y2lyY2xlIGN4PSIyNzkuMDgiIGN5PSIxNDAuMzIiIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3Ij48L2NpcmNsZT48Y2lyY2xlIGN4PSIyNzQuMzIiIGN5PSIxNjAuMjUiIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3Ij48L2NpcmNsZT48Y2lyY2xlIGN4PSIzMDguODgiIGN5PSIyMDUuMTEiIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3Ij48L2NpcmNsZT48Y2lyY2xlIGN4PSIzMDguODgiIGN5PSIyMjIuNTUiIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3Ij48L2NpcmNsZT48Y2lyY2xlIGN4PSIzODMuOTgiIGN5PSIyNDAiIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3Ij48L2NpcmNsZT48Y2lyY2xlIGN4PSIzNDMuNDUiIGN5PSIyMjguNzgiIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3Ij48L2NpcmNsZT48Y2lyY2xlIGN4PSIzNDkuNDEiIGN5PSIyNTQuOTUiIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3Ij48L2NpcmNsZT48Y2lyY2xlIGN4PSI1MjQuNjQiIGN5PSIzMTQuNzYiIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3Ij48L2NpcmNsZT48Y2lyY2xlIGN4PSI1NDUuMzgiIGN5PSIzMTQuNzYiIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3Ij48L2NpcmNsZT48Y2lyY2xlIGN4PSI1MzUuOTciIGN5PSIyNjEuMTgiIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3Ij48L2NpcmNsZT48Y2lyY2xlIGN4PSIxNjEuMDciIGN5PSI0MC42NCIgcj0iMTEuMzQiIGZpbGw9IiNmZjYzNDciPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjkxLjM0IiBjeT0iNjUuNTYiIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3Ij48L2NpcmNsZT48Y2lyY2xlIGN4PSIxMTcuNTYiIGN5PSIyMS45NSIgcj0iMTEuMzQiIGZpbGw9IiNmZjYzNDciPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjE5Mi42NiIgY3k9IjE3Ni40NSIgcj0iMTEuMzQiIGZpbGw9IiNmZjYzNDciPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjMxOC40MiIgY3k9IjI1MS4yMSIgcj0iMTEuMzQiIGZpbGw9IiNmZjYzNDciPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjMwOC4yOSIgY3k9IjI1NC45NSIgcj0iMTEuMzQiIGZpbGw9IiNmZjYzNDciPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjM1Ni41NyIgY3k9IjI3OC42MyIgcj0iMTEuMzQiIGZpbGw9IiNmZjYzNDciPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjM1Ny4xNiIgY3k9IjIwNS4xMSIgcj0iMTEuMzQiIGZpbGw9IiNmZjYzNDciPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjEyOS40OCIgY3k9IjEwNC4xOCIgcj0iMTEuMzQiIGZpbGw9IiNmZjYzNDciPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjE1My45MiIgY3k9IjEyMC4zOCIgcj0iMTEuMzQiIGZpbGw9IiNmZjYzNDciPjwvY2lyY2xlPjxjaXJjbGUgY3g9Ijc5LjE4IiBjeT0iNjUuNTYiIHI9IjExLjM0IiBmaWxsPSIjZmY2MzQ3Ij48L2NpcmNsZT48Y2lyY2xlIGN4PSIyNzYuNyIgY3k9IjI0Ny40OCIgcj0iMTEuMzQiIGZpbGw9IiNmZjYzNDciPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjIyOS4wMiIgY3k9IjE5OC44OCIgcj0iMTEuMzQiIGZpbGw9IiNmZjYzNDciPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjMyNC4zOCIgY3k9IjI1Ny40NCIgcj0iMTEuMzQiIGZpbGw9IiNmZjYzNDciPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjIzMC4yMSIgY3k9IjE3Ny43IiByPSIxMS4zNCIgZmlsbD0iI2ZmNjM0NyI+PC9jaXJjbGU+PC9nPjwvZz48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMteS0xIj48ZyByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik01NS44NyAzMTkuNzQgTDUwLjIgMzE5Ljc0IE01NS44NyAyNTcuNDQgTDUwLjIgMjU3LjQ0IE01NS44NyAxOTUuMTQgTDUwLjIgMTk1LjE0IE01NS44NyAxMzIuODQgTDUwLjIgMTMyLjg0IE01NS44NyA3MC41NCBMNTAuMiA3MC41NCBNNTUuODcgOC4yNCBMNTAuMiA4LjI0IiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjx0ZXh0IHg9IjE3Ljg5NTY2OTI5MTMzODU3OCIgeT0iMzEyLjQzNzg4Nzk3MDMzNTk2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSA3LjMwNTkzNikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjEwPC90ZXh0Pjx0ZXh0IHg9IjE3Ljg5NTY2OTI5MTMzODU3OCIgeT0iMjUwLjEzNzIxMjQwMjk3MDg1IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSA3LjMwNTkzNikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjE1PC90ZXh0Pjx0ZXh0IHg9IjE3Ljg5NTY2OTI5MTMzODU3OCIgeT0iMTg3LjgzNjUzNjgzNTYwNTc2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSA3LjMwNTkzNikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjIwPC90ZXh0Pjx0ZXh0IHg9IjE3Ljg5NTY2OTI5MTMzODU3OCIgeT0iMTI1LjUzNTg2MTI2ODI0MDY0IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSA3LjMwNTkzNikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjI1PC90ZXh0Pjx0ZXh0IHg9IjE3Ljg5NTY2OTI5MTMzODU3OCIgeT0iNjMuMjM1MTg1NzAwODc1NTUiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjkuNjU5Nzc1IDcuMzA1OTM2KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0iZW5kIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+MzA8L3RleHQ+PHRleHQgeD0iMTcuODk1NjY5MjkxMzM4NTc4IiB5PSIwLjkzNDUxMDEzMzUxMDQwMDUiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjkuNjU5Nzc1IDcuMzA1OTM2KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0iZW5kIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+MzU8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJheGlzLXgtMyI+PGcgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMTM3LjIzIDMyOS40IEwxMzcuMjMgMzM1LjA3IE0yNTYuNDQgMzI5LjQgTDI1Ni40NCAzMzUuMDcgTTM3NS42NCAzMjkuNCBMMzc1LjY0IDMzNS4wNyBNNDk0Ljg0IDMyOS40IEw0OTQuODQgMzM1LjA3IiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjx0ZXh0IHg9IjgxLjM2MjA3NjM1NTU3MTYiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPjI8L3RleHQ+PHRleHQgeD0iMjAwLjU2NTE3NzAxNTcwMTQiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPjM8L3RleHQ+PHRleHQgeD0iMzE5Ljc2ODI3NzY3NTgzMTIiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPjQ8L3RleHQ+PHRleHQgeD0iNDM4Ljk3MTM3ODMzNTk2MDk0IiB5PSI4LjMxNDk2MDYyOTkyMTI2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyAzMjkuNDAwNDIpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJ0ZXh0LWJlZm9yZS1lZGdlIj41PC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0iYXhpcy10aXRsZS15Ij48dGV4dCB4PSIxMS4xNzY5MTkyOTEzMzg1ODUiIHk9IjE2MS4wNDcyNDYzNDE2Mzg3OCIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA3LjMwNTkzNiA3LjMwNTkzNikgcm90YXRlKC05MCAxMS4xNzY5MTkyOTEzMzg1ODUgMTYxLjA0NzI0NjM0MTYzODc4KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPm1wZzwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMtdGl0bGUteCI+PHRleHQgeD0iMjU2LjQxMTgyOTY3NDk3MjIiIHk9IjExLjE3NjkxOTI5MTMzODU3OCIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgMzU0LjM0MDI0KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPnd0PC90ZXh0PjwvZz48L2c+PC9nPjwvc3ZnPg==)

### `alpha` fades the outline of a filled shape too

`alpha` fades the whole shape: on bars, histograms, tiles, rectangles,
hexagons,
[`mark_bin2d()`](https://r-vellum.github.io/vellumplot/reference/mark_tile.md)
cells, filled contour bands
([`mark_contour_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_contour.md),
[`mark_density_2d_filled()`](https://r-vellum.github.io/vellumplot/reference/mark_density_2d.md)),
polygons, ellipses, areas, ribbons, densities, box plots, violins and
crossbars it fades the outline (the `color` drawn beside a `fill`) as
well as the fill. A crossbar’s middle line stays opaque. ggplot2 fades
only the fill of these shapes and draws their outline opaque. Both fade
a point’s fill and outline alike.

Why: a faded shape reads as one shape, its outline no stronger than its
fill, as a faded point does.

To fade only the fill, give the fill colour its own alpha and leave
`alpha` unset (`"#4682B44D"` is `"steelblue"` at 0.3,
`scales::alpha("steelblue", 0.3)`):

``` r

vplot(mtcars) |>
  mark_bar(x = factor(cyl), fill = "#4682B44D", color = "black")
```

![](data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIxMDAlIiBoZWlnaHQ9IjEwMCUiIHN0eWxlPSJ3aWR0aDoxMDAlIiB2aWV3Ym94PSIwIDAgNTc2IDM4NCIgcm9sZT0iaW1nIiBhcmlhLWxhYmVsbGVkYnk9InZwLXVubmFtZWQtY2h1bmstOS0xLWQiPjxkZXNjIGlkPSJ2cC11bm5hbWVkLWNodW5rLTktMS1kIj5BIGJhciBjaGFydC4gSXQgcGxvdHMgY291bnQgKHZlcnRpY2FsIGF4aXMpIGFnYWluc3QgZmFjdG9yKGN5bCkgKGhvcml6b250YWwgYXhpcykuIEJhc2VkIG9uIDMyIG9ic2VydmF0aW9ucy48L2Rlc2M+PGRlZnM+PGNsaXBwYXRoIGlkPSJ2cC11bm5hbWVkLWNodW5rLTktMS1jMCIgY2xpcHBhdGh1bml0cz0idXNlclNwYWNlT25Vc2UiPjxwYXRoIGQ9Ik01NS44NzA0MDMyODk3OTQ5MiA3LjMwNTkzNTg1OTY4MDE3NiBMNTY4LjY5NDA2MjYzOTczOTMgNy4zMDU5MzU4NTk2ODAxNzYgTDU2OC42OTQwNjI2Mzk3MzkzIDMyOS40MDA0Mjg1NDI5NTc3NCBMNTUuODcwNDAzMjg5Nzk0OTIgMzI5LjQwMDQyODU0Mjk1Nzc0IFoiIC8+PC9jbGlwcGF0aD48L2RlZnM+PHJlY3Qgd2lkdGg9IjU3NiIgaGVpZ2h0PSIzODQiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMSIgLz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGxvdCI+PGcgZGF0YS12ZWxsdW0tcGFuZWw9InBsb3QtYmFja2dyb3VuZCI+PGcgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMCAwIEw1NzYgMCBMNTc2IDM4NCBMMCAzODQgWiIgZmlsbD0iI2ZmZmZmZiIgLz48L2c+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJwYW5lbC1hcmVhIj48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGFuZWwtMS0xIiBjbGlwLXBhdGg9InVybCgjdnAtdW5uYW1lZC1jaHVuay05LTEtYzApIj48ZyBkYXRhLXZlbGx1bS1wYW49InBhbmVsLTEtMSI+PHBhdGggZD0iTTU1Ljg3IDcuMzEgTDU2OC42OSA3LjMxIEw1NjguNjkgMzI5LjQgTDU1Ljg3IDMyOS40IFoiIGZpbGw9IiNlYmViZWIiIC8+PGcgcm9sZT0iZ3JpZCI+PHBhdGggZD0iTTU1Ljg3IDI2Mi40NyBMNTY4LjY5IDI2Mi40NyBNNTUuODcgMTU3LjkgTDU2OC42OSAxNTcuOSBNNTUuODcgNTMuMzIgTDU2OC42OSA1My4zMiIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjAuNSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyByb2xlPSJncmlkIj48cGF0aCBkPSJNMTQxLjM0IDMyOS40IEwxNDEuMzQgNy4zMSBNMzEyLjI4IDMyOS40IEwzMTIuMjggNy4zMSBNNDgzLjIyIDMyOS40IEw0ODMuMjIgNy4zMSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgcm9sZT0iZ3JpZCI+PHBhdGggZD0iTTU1Ljg3IDMxNC43NiBMNTY4LjY5IDMxNC43NiBNNTUuODcgMjEwLjE4IEw1NjguNjkgMjEwLjE4IE01NS44NyAxMDUuNjEgTDU2OC42OSAxMDUuNjEiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZmZmZiIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWJhci1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNNjQuNDIgODQuNjkgTDIxOC4yNiA4NC42OSBMMjE4LjI2IDMxNC43NiBMNjQuNDIgMzE0Ljc2IFoiIGZpbGw9IiM0NjgyYjQiIGZpbGwtb3BhY2l0eT0iMC4zMDE5NjA4IiBzdHJva2U9IiMwMDAwMDAiIHN0cm9rZS13aWR0aD0iMC41IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PHBhdGggZD0iTTIzNS4zNiAxNjguMzUgTDM4OS4yMSAxNjguMzUgTDM4OS4yMSAzMTQuNzYgTDIzNS4zNiAzMTQuNzYgWiIgZmlsbD0iIzQ2ODJiNCIgZmlsbC1vcGFjaXR5PSIwLjMwMTk2MDgiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIwLjUiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48cGF0aCBkPSJNNDA2LjMgMjEuOTUgTDU2MC4xNSAyMS45NSBMNTYwLjE1IDMxNC43NiBMNDA2LjMgMzE0Ljc2IFoiIGZpbGw9IiM0NjgyYjQiIGZpbGwtb3BhY2l0eT0iMC4zMDE5NjA4IiBzdHJva2U9IiMwMDAwMDAiIHN0cm9rZS13aWR0aD0iMC41IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjwvZz48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMteS0xIj48ZyByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik01NS44NyAzMTQuNzYgTDUwLjIgMzE0Ljc2IE01NS44NyAyMTAuMTggTDUwLjIgMjEwLjE4IE01NS44NyAxMDUuNjEgTDUwLjIgMTA1LjYxIiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjx0ZXh0IHg9IjE3Ljg5NTY2OTI5MTMzODU3OCIgeT0iMzA3LjQ1MzgzMzkyNDk0Njc2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSA3LjMwNTkzNikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjA8L3RleHQ+PHRleHQgeD0iMTcuODk1NjY5MjkxMzM4NTc4IiB5PSIyMDIuODc3Njk5OTM2ODY5NjIiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjkuNjU5Nzc1IDcuMzA1OTM2KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0iZW5kIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+NTwvdGV4dD48dGV4dCB4PSIxNy44OTU2NjkyOTEzMzg1NzgiIHk9Ijk4LjMwMTU2NTk0ODc5MjQ3IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSA3LjMwNTkzNikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjEwPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0iYXhpcy14LTMiPjxnIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTE0MS4zNCAzMjkuNCBMMTQxLjM0IDMzNS4wNyBNMzEyLjI4IDMyOS40IEwzMTIuMjggMzM1LjA3IE00ODMuMjIgMzI5LjQgTDQ4My4yMiAzMzUuMDciIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzMzMzMzMyIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0iYnV0dCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PHRleHQgeD0iODUuNDcwNjA5ODkxNjU3MzkiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPjQ8L3RleHQ+PHRleHQgeD0iMjU2LjQxMTgyOTY3NDk3MjIiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPjY8L3RleHQ+PHRleHQgeD0iNDI3LjM1MzA0OTQ1ODI4NyIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+ODwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMtdGl0bGUteSI+PHRleHQgeD0iMTEuMTc2OTE5MjkxMzM4NTg1IiB5PSIxNjEuMDQ3MjQ2MzQxNjM4NzgiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNy4zMDU5MzYgNy4zMDU5MzYpIHJvdGF0ZSgtOTAgMTEuMTc2OTE5MjkxMzM4NTg1IDE2MS4wNDcyNDYzNDE2Mzg3OCkiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxNC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5jb3VudDwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMtdGl0bGUteCI+PHRleHQgeD0iMjU2LjQxMTgyOTY3NDk3MjIiIHk9IjExLjE3NjkxOTI5MTMzODU3OCIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgMzU0LjM0MDI0KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPmZhY3RvcihjeWwpPC90ZXh0PjwvZz48L2c+PC9nPjwvc3ZnPg==)

### `alpha` fades a label’s border and text too

`mark_label(alpha = )` fades the whole label: its box, the box’s border
and the text. ggplot2 4.0’s `geom_label()` fades only the box fill and
draws the border and the text opaque.

Why: as for the outlines of filled shapes above, a faded label reads as
one label.

To fade only the box, give the fill its own alpha and leave `alpha`
unset:

``` r

vplot(mtcars) |>
  mark_label(x = wt, y = mpg, label = rownames(mtcars), fill = "#FFFFFF80")
```

![](data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIxMDAlIiBoZWlnaHQ9IjEwMCUiIHN0eWxlPSJ3aWR0aDoxMDAlIiB2aWV3Ym94PSIwIDAgNTc2IDM4NCIgcm9sZT0iaW1nIiBhcmlhLWxhYmVsbGVkYnk9InZwLXVubmFtZWQtY2h1bmstMTAtMS1kIj48ZGVzYyBpZD0idnAtdW5uYW1lZC1jaHVuay0xMC0xLWQiPkEgdGV4dC1sYWJlbCBwbG90LiBJdCBwbG90cyBtcGcgKHZlcnRpY2FsIGF4aXMpIGFnYWluc3Qgd3QgKGhvcml6b250YWwgYXhpcykuIEJhc2VkIG9uIDMyIG9ic2VydmF0aW9ucy48L2Rlc2M+PGRlZnM+PGNsaXBwYXRoIGlkPSJ2cC11bm5hbWVkLWNodW5rLTEwLTEtYzAiIGNsaXBwYXRodW5pdHM9InVzZXJTcGFjZU9uVXNlIj48cGF0aCBkPSJNNTUuODcwNDAzMjg5Nzk0OTIgNy4zMDU5MzU4NTk2ODAxNzYgTDU2OC42OTQwNjI2Mzk3MzkzIDcuMzA1OTM1ODU5NjgwMTc2IEw1NjguNjk0MDYyNjM5NzM5MyAzMjkuNDAwNDI4NTQyOTU3NzQgTDU1Ljg3MDQwMzI4OTc5NDkyIDMyOS40MDA0Mjg1NDI5NTc3NCBaIiAvPjwvY2xpcHBhdGg+PC9kZWZzPjxyZWN0IHdpZHRoPSI1NzYiIGhlaWdodD0iMzg0IiBmaWxsPSIjZmZmZmZmIiBmaWxsLW9wYWNpdHk9IjEiIC8+PGcgZGF0YS12ZWxsdW0tcGFuZWw9InBsb3QiPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJwbG90LWJhY2tncm91bmQiPjxnIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTAgMCBMNTc2IDAgTDU3NiAzODQgTDAgMzg0IFoiIGZpbGw9IiNmZmZmZmYiIC8+PC9nPjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGFuZWwtYXJlYSI+PGcgZGF0YS12ZWxsdW0tcGFuZWw9InBhbmVsLTEtMSIgY2xpcC1wYXRoPSJ1cmwoI3ZwLXVubmFtZWQtY2h1bmstMTAtMS1jMCkiPjxnIGRhdGEtdmVsbHVtLXBhbj0icGFuZWwtMS0xIj48cGF0aCBkPSJNNTUuODcgNy4zMSBMNTY4LjY5IDcuMzEgTDU2OC42OSAzMjkuNCBMNTUuODcgMzI5LjQgWiIgZmlsbD0iI2ViZWJlYiIgLz48ZyByb2xlPSJncmlkIj48cGF0aCBkPSJNNzcuNjMgMzI5LjQgTDc3LjYzIDcuMzEgTTE5Ni44MyAzMjkuNCBMMTk2LjgzIDcuMzEgTTMxNi4wNCAzMjkuNCBMMzE2LjA0IDcuMzEgTTQzNS4yNCAzMjkuNCBMNDM1LjI0IDcuMzEgTTU1NC40NCAzMjkuNCBMNTU0LjQ0IDcuMzEiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZmZmZiIgc3Ryb2tlLXdpZHRoPSIwLjUiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgcm9sZT0iZ3JpZCI+PHBhdGggZD0iTTU1Ljg3IDI4OC41OSBMNTY4LjY5IDI4OC41OSBNNTUuODcgMjI2LjI5IEw1NjguNjkgMjI2LjI5IE01NS44NyAxNjMuOTkgTDU2OC42OSAxNjMuOTkgTTU1Ljg3IDEwMS42OSBMNTY4LjY5IDEwMS42OSBNNTUuODcgMzkuMzkgTDU2OC42OSAzOS4zOSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjAuNSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyByb2xlPSJncmlkIj48cGF0aCBkPSJNMTM3LjIzIDMyOS40IEwxMzcuMjMgNy4zMSBNMjU2LjQ0IDMyOS40IEwyNTYuNDQgNy4zMSBNMzc1LjY0IDMyOS40IEwzNzUuNjQgNy4zMSBNNDk0Ljg0IDMyOS40IEw0OTQuODQgNy4zMSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgcm9sZT0iZ3JpZCI+PHBhdGggZD0iTTU1Ljg3IDMxOS43NCBMNTY4LjY5IDMxOS43NCBNNTUuODcgMjU3LjQ0IEw1NjguNjkgMjU3LjQ0IE01NS44NyAxOTUuMTQgTDU2OC42OSAxOTUuMTQgTTU1Ljg3IDEzMi44NCBMNTY4LjY5IDEzMi44NCBNNTUuODcgNzAuNTQgTDU2OC42OSA3MC41NCBNNTUuODcgOC4yNCBMNTY4LjY5IDguMjQiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZmZmZiIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWxhYmVsLWcxIiByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik0xODAuMDcgMTc1LjU5IEwyNDIuMjEgMTc1LjU5IEMyNDMuMjcgMTc1LjU5IDI0NC4xMyAxNzYuNDUgMjQ0LjEzIDE3Ny41MSBMMjQ0LjEzIDE4Ny44NSBDMjQ0LjEzIDE4OC45MSAyNDMuMjcgMTg5Ljc3IDI0Mi4yMSAxODkuNzcgTDE4MC4wNyAxODkuNzcgQzE3OS4wMSAxODkuNzcgMTc4LjE1IDE4OC45MSAxNzguMTUgMTg3Ljg1IEwxNzguMTUgMTc3LjUxIEMxNzguMTUgMTc2LjQ1IDE3OS4wMSAxNzUuNTkgMTgwLjA3IDE3NS41OSBaIiBmaWxsPSIjZmZmZmZmIiBmaWxsLW9wYWNpdHk9IjAuNTAxOTYwOCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjAuNzExMzE4OSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMTk3LjE4IDE3NS41OSBMMjg1Ljg5IDE3NS41OSBDMjg2Ljk1IDE3NS41OSAyODcuODEgMTc2LjQ1IDI4Ny44MSAxNzcuNTEgTDI4Ny44MSAxODcuODUgQzI4Ny44MSAxODguOTEgMjg2Ljk1IDE4OS43NyAyODUuODkgMTg5Ljc3IEwxOTcuMTggMTg5Ljc3IEMxOTYuMTIgMTg5Ljc3IDE5NS4yNiAxODguOTEgMTk1LjI2IDE4Ny44NSBMMTk1LjI2IDE3Ny41MSBDMTk1LjI2IDE3Ni40NSAxOTYuMTIgMTc1LjU5IDE5Ny4xOCAxNzUuNTkgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwLjUwMTk2MDgiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIwLjcxMTMxODkiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtbGFiZWwtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTE0My4xOSAxNTMuMTcgTDIwNy41NiAxNTMuMTcgQzIwOC42MiAxNTMuMTcgMjA5LjQ4IDE1NC4wMyAyMDkuNDggMTU1LjA5IEwyMDkuNDggMTY1LjQyIEMyMDkuNDggMTY2LjQ4IDIwOC42MiAxNjcuMzQgMjA3LjU2IDE2Ny4zNCBMMTQzLjE5IDE2Ny4zNCBDMTQyLjEzIDE2Ny4zNCAxNDEuMjcgMTY2LjQ4IDE0MS4yNyAxNjUuNDIgTDE0MS4yNyAxNTUuMDkgQzE0MS4yNyAxNTQuMDMgMTQyLjEzIDE1My4xNyAxNDMuMTkgMTUzLjE3IFoiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMC41MDE5NjA4IiBzdHJva2U9IiMwMDAwMDAiIHN0cm9rZS13aWR0aD0iMC43MTEzMTg5IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWxhYmVsLWcxIiByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik0yNDEuNjQgMTcwLjYxIEwzMjIuNDkgMTcwLjYxIEMzMjMuNTUgMTcwLjYxIDMyNC40MSAxNzEuNDcgMzI0LjQxIDE3Mi41MyBMMzI0LjQxIDE4Mi44NyBDMzI0LjQxIDE4My45MyAzMjMuNTUgMTg0Ljc5IDMyMi40OSAxODQuNzkgTDI0MS42NCAxODQuNzkgQzI0MC41OCAxODQuNzkgMjM5LjcyIDE4My45MyAyMzkuNzIgMTgyLjg3IEwyMzkuNzIgMTcyLjUzIEMyMzkuNzIgMTcxLjQ3IDI0MC41OCAxNzAuNjEgMjQxLjY0IDE3MC42MSBaIiBmaWxsPSIjZmZmZmZmIiBmaWxsLW9wYWNpdHk9IjAuNTAxOTYwOCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjAuNzExMzE4OSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMjU4LjA1IDIwNC4yNSBMMzU5LjcyIDIwNC4yNSBDMzYwLjc4IDIwNC4yNSAzNjEuNjQgMjA1LjExIDM2MS42NCAyMDYuMTcgTDM2MS42NCAyMTYuNTEgQzM2MS42NCAyMTcuNTcgMzYwLjc4IDIxOC40MyAzNTkuNzIgMjE4LjQzIEwyNTguMDUgMjE4LjQzIEMyNTYuOTkgMjE4LjQzIDI1Ni4xMyAyMTcuNTcgMjU2LjEzIDIxNi41MSBMMjU2LjEzIDIwNi4xNyBDMjU2LjEzIDIwNS4xMSAyNTYuOTkgMjA0LjI1IDI1OC4wNSAyMDQuMjUgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwLjUwMTk2MDgiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIwLjcxMTMxODkiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtbGFiZWwtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTI5MS43OCAyMTEuNzMgTDMzMC43NiAyMTEuNzMgQzMzMS44MiAyMTEuNzMgMzMyLjY4IDIxMi41OSAzMzIuNjggMjEzLjY1IEwzMzIuNjggMjIzLjk4IEMzMzIuNjggMjI1LjA1IDMzMS44MiAyMjUuOSAzMzAuNzYgMjI1LjkgTDI5MS43OCAyMjUuOSBDMjkwLjcyIDIyNS45IDI4OS44NiAyMjUuMDUgMjg5Ljg2IDIyMy45OCBMMjg5Ljg2IDIxMy42NSBDMjg5Ljg2IDIxMi41OSAyOTAuNzIgMjExLjczIDI5MS43OCAyMTEuNzMgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwLjUwMTk2MDgiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIwLjcxMTMxODkiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtbGFiZWwtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTI5My4zNyAyNTkuMDggTDM1NS4zOSAyNTkuMDggQzM1Ni40NSAyNTkuMDggMzU3LjMxIDI1OS45NCAzNTcuMzEgMjYxIEwzNTcuMzEgMjcxLjMzIEMzNTcuMzEgMjcyLjM5IDM1Ni40NSAyNzMuMjUgMzU1LjM5IDI3My4yNSBMMjkzLjM3IDI3My4yNSBDMjkyLjMxIDI3My4yNSAyOTEuNDUgMjcyLjM5IDI5MS40NSAyNzEuMzMgTDI5MS40NSAyNjEgQzI5MS40NSAyNTkuOTQgMjkyLjMxIDI1OS4wOCAyOTMuMzcgMjU5LjA4IFoiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMC41MDE5NjA4IiBzdHJva2U9IiMwMDAwMDAiIHN0cm9rZS13aWR0aD0iMC43MTEzMTg5IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWxhYmVsLWcxIiByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik0yNDguOTEgMTMzLjIzIEwzMDkuMjYgMTMzLjIzIEMzMTAuMzIgMTMzLjIzIDMxMS4xOCAxMzQuMDkgMzExLjE4IDEzNS4xNSBMMzExLjE4IDE0NS40OSBDMzExLjE4IDE0Ni41NSAzMTAuMzIgMTQ3LjQxIDMwOS4yNiAxNDcuNDEgTDI0OC45MSAxNDcuNDEgQzI0Ny44NSAxNDcuNDEgMjQ2Ljk5IDE0Ni41NSAyNDYuOTkgMTQ1LjQ5IEwyNDYuOTkgMTM1LjE1IEMyNDYuOTkgMTM0LjA5IDI0Ny44NSAxMzMuMjMgMjQ4LjkxIDEzMy4yMyBaIiBmaWxsPSIjZmZmZmZmIiBmaWxsLW9wYWNpdHk9IjAuNTAxOTYwOCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjAuNzExMzE4OSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMjQ4LjI0IDE1My4xNyBMMzAwLjM5IDE1My4xNyBDMzAxLjQ1IDE1My4xNyAzMDIuMzEgMTU0LjAzIDMwMi4zMSAxNTUuMDkgTDMwMi4zMSAxNjUuNDIgQzMwMi4zMSAxNjYuNDggMzAxLjQ1IDE2Ny4zNCAzMDAuMzkgMTY3LjM0IEwyNDguMjQgMTY3LjM0IEMyNDcuMTggMTY3LjM0IDI0Ni4zMiAxNjYuNDggMjQ2LjMyIDE2NS40MiBMMjQ2LjMyIDE1NS4wOSBDMjQ2LjMyIDE1NC4wMyAyNDcuMTggMTUzLjE3IDI0OC4yNCAxNTMuMTcgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwLjUwMTk2MDgiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIwLjcxMTMxODkiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtbGFiZWwtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTI4Mi44MSAxOTguMDIgTDMzNC45NiAxOTguMDIgQzMzNi4wMiAxOTguMDIgMzM2Ljg4IDE5OC44OCAzMzYuODggMTk5Ljk0IEwzMzYuODggMjEwLjI4IEMzMzYuODggMjExLjM0IDMzNi4wMiAyMTIuMiAzMzQuOTYgMjEyLjIgTDI4Mi44MSAyMTIuMiBDMjgxLjc1IDIxMi4yIDI4MC44OSAyMTEuMzQgMjgwLjg5IDIxMC4yOCBMMjgwLjg5IDE5OS45NCBDMjgwLjg5IDE5OC44OCAyODEuNzUgMTk4LjAyIDI4Mi44MSAxOTguMDIgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwLjUwMTk2MDgiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIwLjcxMTMxODkiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtbGFiZWwtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTI3OS4wOCAyMTUuNDcgTDMzOC42OSAyMTUuNDcgQzMzOS43NSAyMTUuNDcgMzQwLjYxIDIxNi4zMyAzNDAuNjEgMjE3LjM5IEwzNDAuNjEgMjI3LjcyIEMzNDAuNjEgMjI4Ljc4IDMzOS43NSAyMjkuNjQgMzM4LjY5IDIyOS42NCBMMjc5LjA4IDIyOS42NCBDMjc4LjAyIDIyOS42NCAyNzcuMTYgMjI4Ljc4IDI3Ny4xNiAyMjcuNzIgTDI3Ny4xNiAyMTcuMzkgQzI3Ny4xNiAyMTYuMzMgMjc4LjAyIDIxNS40NyAyNzkuMDggMjE1LjQ3IFoiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMC41MDE5NjA4IiBzdHJva2U9IiMwMDAwMDAiIHN0cm9rZS13aWR0aD0iMC43MTEzMTg5IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWxhYmVsLWcxIiByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik0zNTEuMTUgMjMyLjkxIEw0MTYuODEgMjMyLjkxIEM0MTcuODggMjMyLjkxIDQxOC43MyAyMzMuNzcgNDE4LjczIDIzNC44MyBMNDE4LjczIDI0NS4xNyBDNDE4LjczIDI0Ni4yMyA0MTcuODggMjQ3LjA5IDQxNi44MSAyNDcuMDkgTDM1MS4xNSAyNDcuMDkgQzM1MC4wOSAyNDcuMDkgMzQ5LjIzIDI0Ni4yMyAzNDkuMjMgMjQ1LjE3IEwzNDkuMjMgMjM0LjgzIEMzNDkuMjMgMjMzLjc3IDM1MC4wOSAyMzIuOTEgMzUxLjE1IDIzMi45MSBaIiBmaWxsPSIjZmZmZmZmIiBmaWxsLW9wYWNpdHk9IjAuNTAxOTYwOCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjAuNzExMzE4OSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMzExLjAzIDIyMS43IEwzNzUuODggMjIxLjcgQzM3Ni45NCAyMjEuNyAzNzcuOCAyMjIuNTYgMzc3LjggMjIzLjYyIEwzNzcuOCAyMzMuOTUgQzM3Ny44IDIzNS4wMSAzNzYuOTQgMjM1Ljg3IDM3NS44OCAyMzUuODcgTDMxMS4wMyAyMzUuODcgQzMwOS45NyAyMzUuODcgMzA5LjExIDIzNS4wMSAzMDkuMTEgMjMzLjk1IEwzMDkuMTEgMjIzLjYyIEMzMDkuMTEgMjIyLjU2IDMwOS45NyAyMjEuNyAzMTEuMDMgMjIxLjcgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwLjUwMTk2MDgiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIwLjcxMTMxODkiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtbGFiZWwtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTMxMy4yNiAyNDcuODYgTDM4NS41NyAyNDcuODYgQzM4Ni42MyAyNDcuODYgMzg3LjQ5IDI0OC43MiAzODcuNDkgMjQ5Ljc4IEwzODcuNDkgMjYwLjEyIEMzODcuNDkgMjYxLjE4IDM4Ni42MyAyNjIuMDQgMzg1LjU3IDI2Mi4wNCBMMzEzLjI2IDI2Mi4wNCBDMzEyLjIgMjYyLjA0IDMxMS4zNCAyNjEuMTggMzExLjM0IDI2MC4xMiBMMzExLjM0IDI0OS43OCBDMzExLjM0IDI0OC43MiAzMTIuMiAyNDcuODYgMzEzLjI2IDI0Ny44NiBaIiBmaWxsPSIjZmZmZmZmIiBmaWxsLW9wYWNpdHk9IjAuNTAxOTYwOCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjAuNzExMzE4OSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNNDczLjE1IDMwNy42NyBMNTc2LjEzIDMwNy42NyBDNTc3LjE5IDMwNy42NyA1NzguMDUgMzA4LjUzIDU3OC4wNSAzMDkuNTkgTDU3OC4wNSAzMTkuOTMgQzU3OC4wNSAzMjAuOTkgNTc3LjE5IDMyMS44NSA1NzYuMTMgMzIxLjg1IEw0NzMuMTUgMzIxLjg1IEM0NzIuMDkgMzIxLjg1IDQ3MS4yMyAzMjAuOTkgNDcxLjIzIDMxOS45MyBMNDcxLjIzIDMwOS41OSBDNDcxLjIzIDMwOC41MyA0NzIuMDkgMzA3LjY3IDQ3My4xNSAzMDcuNjcgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwLjUwMTk2MDgiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIwLjcxMTMxODkiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtbGFiZWwtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTQ5Mi42NyAzMDcuNjcgTDU5OC4xIDMwNy42NyBDNTk5LjE2IDMwNy42NyA2MDAuMDIgMzA4LjUzIDYwMC4wMiAzMDkuNTkgTDYwMC4wMiAzMTkuOTMgQzYwMC4wMiAzMjAuOTkgNTk5LjE2IDMyMS44NSA1OTguMSAzMjEuODUgTDQ5Mi42NyAzMjEuODUgQzQ5MS42MSAzMjEuODUgNDkwLjc1IDMyMC45OSA0OTAuNzUgMzE5LjkzIEw0OTAuNzUgMzA5LjU5IEM0OTAuNzUgMzA4LjUzIDQ5MS42MSAzMDcuNjcgNDkyLjY3IDMwNy42NyBaIiBmaWxsPSIjZmZmZmZmIiBmaWxsLW9wYWNpdHk9IjAuNTAxOTYwOCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjAuNzExMzE4OSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNNDg4LjkyIDI1NC4wOSBMNTgzLjAyIDI1NC4wOSBDNTg0LjA4IDI1NC4wOSA1ODQuOTQgMjU0Ljk1IDU4NC45NCAyNTYuMDEgTDU4NC45NCAyNjYuMzUgQzU4NC45NCAyNjcuNDEgNTg0LjA4IDI2OC4yNyA1ODMuMDIgMjY4LjI3IEw0ODguOTIgMjY4LjI3IEM0ODcuODYgMjY4LjI3IDQ4NyAyNjcuNDEgNDg3IDI2Ni4zNSBMNDg3IDI1Ni4wMSBDNDg3IDI1NC45NSA0ODcuODYgMjU0LjA5IDQ4OC45MiAyNTQuMDkgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwLjUwMTk2MDgiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIwLjcxMTMxODkiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtbGFiZWwtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTEzOC4zOCAzMy41NSBMMTgzLjc3IDMzLjU1IEMxODQuODMgMzMuNTUgMTg1LjY5IDM0LjQxIDE4NS42OSAzNS40NyBMMTg1LjY5IDQ1LjggQzE4NS42OSA0Ni44NyAxODQuODMgNDcuNzIgMTgzLjc3IDQ3LjcyIEwxMzguMzggNDcuNzIgQzEzNy4zMiA0Ny43MiAxMzYuNDYgNDYuODcgMTM2LjQ2IDQ1LjggTDEzNi40NiAzNS40NyBDMTM2LjQ2IDM0LjQxIDEzNy4zMiAzMy41NSAxMzguMzggMzMuNTUgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwLjUwMTk2MDgiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIwLjcxMTMxODkiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtbGFiZWwtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTU4LjI3IDU4LjQ3IEwxMjQuNDEgNTguNDcgQzEyNS40NyA1OC40NyAxMjYuMzMgNTkuMzMgMTI2LjMzIDYwLjM5IEwxMjYuMzMgNzAuNzMgQzEyNi4zMyA3MS43OSAxMjUuNDcgNzIuNjUgMTI0LjQxIDcyLjY1IEw1OC4yNyA3Mi42NSBDNTcuMjEgNzIuNjUgNTYuMzUgNzEuNzkgNTYuMzUgNzAuNzMgTDU2LjM1IDYwLjM5IEM1Ni4zNSA1OS4zMyA1Ny4yMSA1OC40NyA1OC4yNyA1OC40NyBaIiBmaWxsPSIjZmZmZmZmIiBmaWxsLW9wYWNpdHk9IjAuNTAxOTYwOCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjAuNzExMzE4OSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNNzguNjMgMTQuODYgTDE1Ni41IDE0Ljg2IEMxNTcuNTYgMTQuODYgMTU4LjQyIDE1LjcyIDE1OC40MiAxNi43OCBMMTU4LjQyIDI3LjExIEMxNTguNDIgMjguMTcgMTU3LjU2IDI5LjAzIDE1Ni41IDI5LjAzIEw3OC42MyAyOS4wMyBDNzcuNTcgMjkuMDMgNzYuNzEgMjguMTcgNzYuNzEgMjcuMTEgTDc2LjcxIDE2Ljc4IEM3Ni43MSAxNS43MiA3Ny41NyAxNC44NiA3OC42MyAxNC44NiBaIiBmaWxsPSIjZmZmZmZmIiBmaWxsLW9wYWNpdHk9IjAuNTAxOTYwOCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjAuNzExMzE4OSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMTUzLjMgMTY5LjM2IEwyMzIuMDMgMTY5LjM2IEMyMzMuMDkgMTY5LjM2IDIzMy45NSAxNzAuMjIgMjMzLjk1IDE3MS4yOCBMMjMzLjk1IDE4MS42MiBDMjMzLjk1IDE4Mi42OCAyMzMuMDkgMTgzLjU0IDIzMi4wMyAxODMuNTQgTDE1My4zIDE4My41NCBDMTUyLjI0IDE4My41NCAxNTEuMzggMTgyLjY4IDE1MS4zOCAxODEuNjIgTDE1MS4zOCAxNzEuMjggQzE1MS4zOCAxNzAuMjIgMTUyLjI0IDE2OS4zNiAxNTMuMyAxNjkuMzYgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwLjUwMTk2MDgiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIwLjcxMTMxODkiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtbGFiZWwtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTI2OS4xNSAyNDQuMTMgTDM2Ny42OSAyNDQuMTMgQzM2OC43NSAyNDQuMTMgMzY5LjYxIDI0NC45OCAzNjkuNjEgMjQ2LjA1IEwzNjkuNjEgMjU2LjM4IEMzNjkuNjEgMjU3LjQ0IDM2OC43NSAyNTguMyAzNjcuNjkgMjU4LjMgTDI2OS4xNSAyNTguMyBDMjY4LjA5IDI1OC4zIDI2Ny4yMyAyNTcuNDQgMjY3LjIzIDI1Ni4zOCBMMjY3LjIzIDI0Ni4wNSBDMjY3LjIzIDI0NC45OCAyNjguMDkgMjQ0LjEzIDI2OS4xNSAyNDQuMTMgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwLjUwMTk2MDgiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIwLjcxMTMxODkiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtbGFiZWwtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTI3NS43MSAyNDcuODYgTDM0MC44NyAyNDcuODYgQzM0MS45MyAyNDcuODYgMzQyLjc5IDI0OC43MiAzNDIuNzkgMjQ5Ljc4IEwzNDIuNzkgMjYwLjEyIEMzNDIuNzkgMjYxLjE4IDM0MS45MyAyNjIuMDQgMzQwLjg3IDI2Mi4wNCBMMjc1LjcxIDI2Mi4wNCBDMjc0LjY1IDI2Mi4wNCAyNzMuNzkgMjYxLjE4IDI3My43OSAyNjAuMTIgTDI3My43OSAyNDkuNzggQzI3My43OSAyNDguNzIgMjc0LjY1IDI0Ny44NiAyNzUuNzEgMjQ3Ljg2IFoiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMC41MDE5NjA4IiBzdHJva2U9IiMwMDAwMDAiIHN0cm9rZS13aWR0aD0iMC43MTEzMTg5IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWxhYmVsLWcxIiByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik0zMjIuMzMgMjcxLjU0IEwzOTAuOCAyNzEuNTQgQzM5MS44NiAyNzEuNTQgMzkyLjcyIDI3Mi40IDM5Mi43MiAyNzMuNDYgTDM5Mi43MiAyODMuNzkgQzM5Mi43MiAyODQuODUgMzkxLjg2IDI4NS43MSAzOTAuOCAyODUuNzEgTDMyMi4zMyAyODUuNzEgQzMyMS4yNyAyODUuNzEgMzIwLjQxIDI4NC44NSAzMjAuNDEgMjgzLjc5IEwzMjAuNDEgMjczLjQ2IEMzMjAuNDEgMjcyLjQgMzIxLjI3IDI3MS41NCAzMjIuMzMgMjcxLjU0IFoiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMC41MDE5NjA4IiBzdHJva2U9IiMwMDAwMDAiIHN0cm9rZS13aWR0aD0iMC43MTEzMTg5IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWxhYmVsLWcxIiByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik0zMTQuODQgMTk4LjAyIEwzOTkuNDggMTk4LjAyIEM0MDAuNTQgMTk4LjAyIDQwMS40IDE5OC44OCA0MDEuNCAxOTkuOTQgTDQwMS40IDIxMC4yOCBDNDAxLjQgMjExLjM0IDQwMC41NCAyMTIuMiAzOTkuNDggMjEyLjIgTDMxNC44NCAyMTIuMiBDMzEzLjc4IDIxMi4yIDMxMi45MiAyMTEuMzQgMzEyLjkyIDIxMC4yOCBMMzEyLjkyIDE5OS45NCBDMzEyLjkyIDE5OC44OCAzMTMuNzggMTk4LjAyIDMxNC44NCAxOTguMDIgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwLjUwMTk2MDgiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIwLjcxMTMxODkiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtbGFiZWwtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTEwNC42IDk3LjEgTDE1NC4zNyA5Ny4xIEMxNTUuNDMgOTcuMSAxNTYuMjkgOTcuOTYgMTU2LjI5IDk5LjAyIEwxNTYuMjkgMTA5LjM1IEMxNTYuMjkgMTEwLjQxIDE1NS40MyAxMTEuMjcgMTU0LjM3IDExMS4yNyBMMTA0LjYgMTExLjI3IEMxMDMuNTQgMTExLjI3IDEwMi42OCAxMTAuNDEgMTAyLjY4IDEwOS4zNSBMMTAyLjY4IDk5LjAyIEMxMDIuNjggOTcuOTYgMTAzLjU0IDk3LjEgMTA0LjYgOTcuMSBaIiBmaWxsPSIjZmZmZmZmIiBmaWxsLW9wYWNpdHk9IjAuNTAxOTYwOCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjAuNzExMzE4OSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMTE0LjU2IDExMy4yOSBMMTkzLjI4IDExMy4yOSBDMTk0LjM0IDExMy4yOSAxOTUuMiAxMTQuMTUgMTk1LjIgMTE1LjIxIEwxOTUuMiAxMjUuNTUgQzE5NS4yIDEyNi42MSAxOTQuMzQgMTI3LjQ3IDE5My4yOCAxMjcuNDcgTDExNC41NiAxMjcuNDcgQzExMy41IDEyNy40NyAxMTIuNjQgMTI2LjYxIDExMi42NCAxMjUuNTUgTDExMi42NCAxMTUuMjEgQzExMi42NCAxMTQuMTUgMTEzLjUgMTEzLjI5IDExNC41NiAxMTMuMjkgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwLjUwMTk2MDgiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIwLjcxMTMxODkiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtbGFiZWwtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTQzLjA1IDU4LjQ3IEwxMTUuMzEgNTguNDcgQzExNi4zOCA1OC40NyAxMTcuMjMgNTkuMzMgMTE3LjIzIDYwLjM5IEwxMTcuMjMgNzAuNzMgQzExNy4yMyA3MS43OSAxMTYuMzggNzIuNjUgMTE1LjMxIDcyLjY1IEw0My4wNSA3Mi42NSBDNDEuOTkgNzIuNjUgNDEuMTMgNzEuNzkgNDEuMTMgNzAuNzMgTDQxLjEzIDYwLjM5IEM0MS4xMyA1OS4zMyA0MS45OSA1OC40NyA0My4wNSA1OC40NyBaIiBmaWxsPSIjZmZmZmZmIiBmaWxsLW9wYWNpdHk9IjAuNTAxOTYwOCIgc3Ryb2tlPSIjMDAwMDAwIiBzdHJva2Utd2lkdGg9IjAuNzExMzE4OSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMjM2Ljk0IDI0MC4zOSBMMzE2LjQ2IDI0MC4zOSBDMzE3LjUyIDI0MC4zOSAzMTguMzggMjQxLjI1IDMxOC4zOCAyNDIuMzEgTDMxOC4zOCAyNTIuNjQgQzMxOC4zOCAyNTMuNyAzMTcuNTIgMjU0LjU2IDMxNi40NiAyNTQuNTYgTDIzNi45NCAyNTQuNTYgQzIzNS44OCAyNTQuNTYgMjM1LjAyIDI1My43IDIzNS4wMiAyNTIuNjQgTDIzNS4wMiAyNDIuMzEgQzIzNS4wMiAyNDEuMjUgMjM1Ljg4IDI0MC4zOSAyMzYuOTQgMjQwLjM5IFoiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMC41MDE5NjA4IiBzdHJva2U9IiMwMDAwMDAiIHN0cm9rZS13aWR0aD0iMC43MTEzMTg5IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWxhYmVsLWcxIiByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik0xOTYuNSAxOTEuNzkgTDI2MS41NCAxOTEuNzkgQzI2Mi42IDE5MS43OSAyNjMuNDYgMTkyLjY1IDI2My40NiAxOTMuNzEgTDI2My40NiAyMDQuMDUgQzI2My40NiAyMDUuMTEgMjYyLjYgMjA1Ljk3IDI2MS41NCAyMDUuOTcgTDE5Ni41IDIwNS45NyBDMTk1LjQ0IDIwNS45NyAxOTQuNTggMjA1LjExIDE5NC41OCAyMDQuMDUgTDE5NC41OCAxOTMuNzEgQzE5NC41OCAxOTIuNjUgMTk1LjQ0IDE5MS43OSAxOTYuNSAxOTEuNzkgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwLjUwMTk2MDgiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIwLjcxMTMxODkiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtbGFiZWwtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTI4Ni4wNCAyNTAuMzYgTDM2Mi43MiAyNTAuMzYgQzM2My43OCAyNTAuMzYgMzY0LjY0IDI1MS4yMSAzNjQuNjQgMjUyLjI4IEwzNjQuNjQgMjYyLjYxIEMzNjQuNjQgMjYzLjY3IDM2My43OCAyNjQuNTMgMzYyLjcyIDI2NC41MyBMMjg2LjA0IDI2NC41MyBDMjg0Ljk4IDI2NC41MyAyODQuMTIgMjYzLjY3IDI4NC4xMiAyNjIuNjEgTDI4NC4xMiAyNTIuMjggQzI4NC4xMiAyNTEuMjEgMjg0Ljk4IDI1MC4zNiAyODYuMDQgMjUwLjM2IFoiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMC41MDE5NjA4IiBzdHJva2U9IiMwMDAwMDAiIHN0cm9rZS13aWR0aD0iMC43MTEzMTg5IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWxhYmVsLWcxIiByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik0xOTkuMjkgMTcwLjYxIEwyNjEuMTQgMTcwLjYxIEMyNjIuMiAxNzAuNjEgMjYzLjA2IDE3MS40NyAyNjMuMDYgMTcyLjUzIEwyNjMuMDYgMTgyLjg3IEMyNjMuMDYgMTgzLjkzIDI2Mi4yIDE4NC43OSAyNjEuMTQgMTg0Ljc5IEwxOTkuMjkgMTg0Ljc5IEMxOTguMjIgMTg0Ljc5IDE5Ny4zNyAxODMuOTMgMTk3LjM3IDE4Mi44NyBMMTk3LjM3IDE3Mi41MyBDMTk3LjM3IDE3MS40NyAxOTguMjIgMTcwLjYxIDE5OS4yOSAxNzAuNjEgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwLjUwMTk2MDgiIHN0cm9rZT0iIzAwMDAwMCIgc3Ryb2tlLXdpZHRoPSIwLjcxMTMxODkiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtbGFiZWwtZzIiIHJvbGU9InByZXNlbnRhdGlvbiI+PHRleHQgeD0iMTU1LjI2Nzk5ODc2NDg1MjA4IiB5PSIxNzUuNTcxMDY4Mzg4Nzk5NCIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTAuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+TWF6ZGEgUlg0PC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMiIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIxODUuNjY0Nzg5NDMzMTg1MTgiIHk9IjE3NS41NzEwNjgzODg3OTk0IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5NYXpkYSBSWDQgV2FnPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMiIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIxMTkuNTA3MDY4NTY2ODEzMTIiIHk9IjE1My4xNDI4MjUxODQ1NDc5NSIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTAuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+RGF0c3VuIDcxMDwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtbGFiZWwtZzIiIHJvbGU9InByZXNlbnRhdGlvbiI+PHRleHQgeD0iMjI2LjE5Mzg0MzY1NzYyOTI2IiB5PSIxNzAuNTg3MDE0MzQzNDEwMiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTAuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+SG9ybmV0IDQgRHJpdmU8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWxhYmVsLWcyIiByb2xlPSJwcmVzZW50YXRpb24iPjx0ZXh0IHg9IjI1My4wMTQ1NDEzMDYxNTg1IiB5PSIyMDQuMjI5Mzc5MTQ5Nzg3MzUiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDcuMzA1OTM2KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEwLjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPkhvcm5ldCBTcG9ydGFib3V0PC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMiIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIyNTUuMzk4NjAzMzE5MzYxMDYiIHk9IjIxMS43MDU0NjAyMTc4NzExMiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTAuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+VmFsaWFudDwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtbGFiZWwtZzIiIHJvbGU9InByZXNlbnRhdGlvbiI+PHRleHQgeD0iMjY4LjUxMDk0NDM5MTk3NTQiIHk9IjI1OS4wNTM5NzM2NDkwNjg2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5EdXN0ZXIgMzYwPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMiIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIyMjMuMjEzNzY2MTQxMTI2MDMiIHk9IjEzMy4yMDY2MDkwMDI5OTExNCIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTAuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+TWVyYyAyNDBEPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMiIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIyMTguNDQ1NjQyMTE0NzIwODQiIHk9IjE1My4xNDI4MjUxODQ1NDc5NSIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTAuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+TWVyYyAyMzA8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWxhYmVsLWcyIiByb2xlPSJwcmVzZW50YXRpb24iPjx0ZXh0IHg9IjI1My4wMTQ1NDEzMDYxNTg1IiB5PSIxOTcuOTk5MzExNTkzMDUwODMiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDcuMzA1OTM2KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEwLjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPk1lcmMgMjgwPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMiIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIyNTMuMDE0NTQxMzA2MTU4NSIgeT0iMjE1LjQ0MzUwMDc1MTkxMzA0IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5NZXJjIDI4MEM8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWxhYmVsLWcyIiByb2xlPSJwcmVzZW50YXRpb24iPjx0ZXh0IHg9IjMyOC4xMTI0OTQ3MjIwNDAyNSIgeT0iMjMyLjg4NzY4OTkxMDc3NTMiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDcuMzA1OTM2KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEwLjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPk1lcmMgNDUwU0U8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWxhYmVsLWcyIiByb2xlPSJwcmVzZW50YXRpb24iPjx0ZXh0IHg9IjI4Ny41ODM0NDA0OTc1OTYxNCIgeT0iMjIxLjY3MzU2ODMwODY0OTU4IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5NZXJjIDQ1MFNMPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMiIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIyOTMuNTQzNTk1NTMwNjAyNiIgeT0iMjQ3LjgzOTg1MjA0Njk0MjkyIiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5NZXJjIDQ1MFNMQzwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtbGFiZWwtZzIiIHJvbGU9InByZXNlbnRhdGlvbiI+PHRleHQgeD0iNDY4Ljc3MjE1MzUwMDk5MzQiIHk9IjMwNy42NDg1MDA1OTE2MTM0IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5DYWRpbGxhYyBGbGVldHdvb2Q8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWxhYmVsLWcyIiByb2xlPSJwcmVzZW50YXRpb24iPjx0ZXh0IHg9IjQ4OS41MTM0OTMwMTU4NTYiIHk9IjMwNy42NDg1MDA1OTE2MTM0IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5MaW5jb2xuIENvbnRpbmVudGFsPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMiIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSI0ODAuMDk2NDQ4MDYzNzA1NyIgeT0iMjU0LjA2OTkxOTYwMzY3OTQ0IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5DaHJ5c2xlciBJbXBlcmlhbDwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtbGFiZWwtZzIiIHJvbGU9InByZXNlbnRhdGlvbiI+PHRleHQgeD0iMTA1LjIwMjY5NjQ4NzU5NzU5IiB5PSIzMy41MjU1MjgwOTUyMDY5NCIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTAuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+RmlhdCAxMjg8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWxhYmVsLWcyIiByb2xlPSJwcmVzZW50YXRpb24iPjx0ZXh0IHg9IjM1LjQ2ODg4MjYwMTQyMTY0IiB5PSI1OC40NDU3OTgzMjIxNTI5OTYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDcuMzA1OTM2KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEwLjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPkhvbmRhIENpdmljPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMiIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSI2MS42OTM1NjQ3NDY2NTAxOTYiIHk9IjE0LjgzNTMyNTQyNDk5NzM5MyIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTAuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+VG95b3RhIENvcm9sbGE8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWxhYmVsLWcyIiByb2xlPSJwcmVzZW50YXRpb24iPjx0ZXh0IHg9IjEzNi43OTE1MTgxNjI1MzE5MyIgeT0iMTY5LjM0MTAwMDgzMjA2MjkiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDcuMzA1OTM2KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEwLjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPlRveW90YSBDb3JvbmE8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWxhYmVsLWcyIiByb2xlPSJwcmVzZW50YXRpb24iPjx0ZXh0IHg9IjI2Mi41NTA3ODkzNTg5Njg5IiB5PSIyNDQuMTAxODExNTEyOTAxIiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5Eb2RnZSBDaGFsbGVuZ2VyPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMiIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIyNTIuNDE4NTI1ODAyODU3ODkiIHk9IjI0Ny44Mzk4NTIwNDY5NDI5MiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTAuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+QU1DIEphdmVsaW48L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWxhYmVsLWcyIiByb2xlPSJwcmVzZW50YXRpb24iPjx0ZXh0IHg9IjMwMC42OTU3ODE1NzAyMTAzMyIgeT0iMjcxLjUxNDEwODc2MjU0MTY0IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5DYW1hcm8gWjI4PC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMiIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIzMDEuMjkxNzk3MDczNTExMSIgeT0iMTk3Ljk5OTMxMTU5MzA1MDgzIiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5Qb250aWFjIEZpcmViaXJkPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMiIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSI3My42MTM4NzQ4MTI2NjMxOCIgeT0iOTcuMDcyMjE3MTczOTE5MzQiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDcuMzA1OTM2KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEwLjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPkZpYXQgWDEtOTwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtbGFiZWwtZzIiIHJvbGU9InByZXNlbnRhdGlvbiI+PHRleHQgeD0iOTguMDUwNTEwNDQ3OTg5OCIgeT0iMTEzLjI3MDM5MjgyMTQzNDMxIiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5Qb3JzY2hlIDkxNC0yPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMiIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIyMy4zMTAxNjYzMzQwODgzOTMiIHk9IjU4LjQ0NTc5ODMyMjE1Mjk5NiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTAuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+TG90dXMgRXVyb3BhPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1sYWJlbC1nMiIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIyMjAuODI5NzA0MTI3OTIzNDYiIHk9IjI0MC4zNjM3NzA5Nzg4NTkwNyIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTAuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+Rm9yZCBQYW50ZXJhIEw8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWxhYmVsLWcyIiByb2xlPSJwcmVzZW50YXRpb24iPjx0ZXh0IHg9IjE3My4xNDg0NjM4NjM4NzE1NCIgeT0iMTkxLjc2OTI0NDAzNjMxNDM1IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5GZXJyYXJpIERpbm88L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWxhYmVsLWcyIiByb2xlPSJwcmVzZW50YXRpb24iPjx0ZXh0IHg9IjI2OC41MTA5NDQzOTE5NzU0IiB5PSIyNTAuMzMxODc5MDY5NjM3NTIiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDcuMzA1OTM2KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEwLjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPk1hc2VyYXRpIEJvcmE8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWxhYmVsLWcyIiByb2xlPSJwcmVzZW50YXRpb24iPjx0ZXh0IHg9IjE3NC4zNDA0OTQ4NzA0NzI4IiB5PSIxNzAuNTg3MDE0MzQzNDEwMiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTAuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+Vm9sdm8gMTQyRTwvdGV4dD48L2c+PC9nPjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0iYXhpcy15LTEiPjxnIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTU1Ljg3IDMxOS43NCBMNTAuMiAzMTkuNzQgTTU1Ljg3IDI1Ny40NCBMNTAuMiAyNTcuNDQgTTU1Ljg3IDE5NS4xNCBMNTAuMiAxOTUuMTQgTTU1Ljg3IDEzMi44NCBMNTAuMiAxMzIuODQgTTU1Ljg3IDcwLjU0IEw1MC4yIDcwLjU0IE01NS44NyA4LjI0IEw1MC4yIDguMjQiIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzMzMzMzMyIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0iYnV0dCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PHRleHQgeD0iMTcuODk1NjY5MjkxMzM4NTc4IiB5PSIzMTIuNDM3ODg3OTcwMzM1OTYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjkuNjU5Nzc1IDcuMzA1OTM2KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0iZW5kIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+MTA8L3RleHQ+PHRleHQgeD0iMTcuODk1NjY5MjkxMzM4NTc4IiB5PSIyNTAuMTM3MjEyNDAyOTcwODUiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjkuNjU5Nzc1IDcuMzA1OTM2KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0iZW5kIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+MTU8L3RleHQ+PHRleHQgeD0iMTcuODk1NjY5MjkxMzM4NTc4IiB5PSIxODcuODM2NTM2ODM1NjA1NzYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjkuNjU5Nzc1IDcuMzA1OTM2KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0iZW5kIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+MjA8L3RleHQ+PHRleHQgeD0iMTcuODk1NjY5MjkxMzM4NTc4IiB5PSIxMjUuNTM1ODYxMjY4MjQwNjQiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjkuNjU5Nzc1IDcuMzA1OTM2KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0iZW5kIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+MjU8L3RleHQ+PHRleHQgeD0iMTcuODk1NjY5MjkxMzM4NTc4IiB5PSI2My4yMzUxODU3MDA4NzU1NSIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSAyOS42NTk3NzUgNy4zMDU5MzYpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJlbmQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj4zMDwvdGV4dD48dGV4dCB4PSIxNy44OTU2NjkyOTEzMzg1NzgiIHk9IjAuOTM0NTEwMTMzNTEwNDAwNSIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSAyOS42NTk3NzUgNy4zMDU5MzYpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJlbmQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj4zNTwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMteC0zIj48ZyByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik0xMzcuMjMgMzI5LjQgTDEzNy4yMyAzMzUuMDcgTTI1Ni40NCAzMjkuNCBMMjU2LjQ0IDMzNS4wNyBNMzc1LjY0IDMyOS40IEwzNzUuNjQgMzM1LjA3IE00OTQuODQgMzI5LjQgTDQ5NC44NCAzMzUuMDciIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzMzMzMzMyIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0iYnV0dCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PHRleHQgeD0iODEuMzYyMDc2MzU1NTcxNiIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+MjwvdGV4dD48dGV4dCB4PSIyMDAuNTY1MTc3MDE1NzAxNCIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+MzwvdGV4dD48dGV4dCB4PSIzMTkuNzY4Mjc3Njc1ODMxMiIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgMzI5LjQwMDQyKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+NDwvdGV4dD48dGV4dCB4PSI0MzguOTcxMzc4MzM1OTYwOTQiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPjU8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJheGlzLXRpdGxlLXkiPjx0ZXh0IHg9IjExLjE3NjkxOTI5MTMzODU4NSIgeT0iMTYxLjA0NzI0NjM0MTYzODc4IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDcuMzA1OTM2IDcuMzA1OTM2KSByb3RhdGUoLTkwIDExLjE3NjkxOTI5MTMzODU4NSAxNjEuMDQ3MjQ2MzQxNjM4NzgpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+bXBnPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0iYXhpcy10aXRsZS14Ij48dGV4dCB4PSIyNTYuNDExODI5Njc0OTcyMiIgeT0iMTEuMTc2OTE5MjkxMzM4NTc4IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyAzNTQuMzQwMjQpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+d3Q8L3RleHQ+PC9nPjwvZz48L2c+PC9zdmc+)

### Text size is in points, 8 by default

[`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
and
[`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
take `size` in points and default to 8 pt. ggplot2’s `geom_text()` and
`geom_label()` take it in millimetres (`size.unit = "mm"`) and default
to 3.88 mm, which is 11 pt. A mapped `size` spans the size scale’s
range, 1 to 6, so mapped text runs from 1 to 6 pt, where ggplot2’s runs
from 1 to 6 mm (about 3 to 17 pt); give `scale_size(range = )` in points
to choose.

Why: points are the unit of type everywhere else (themes, `vl_gpar()`),
and 8 pt labels sit a little under the 9 pt axis text of the default
theme.

For ggplot2’s size, give `size = 11`; to convert a ggplot2 size,
multiply it by `72.27 / 25.4`:

``` r

vplot(mtcars) |>
  mark_text(x = wt, y = mpg, label = rownames(mtcars), size = 11)
```

![](data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIxMDAlIiBoZWlnaHQ9IjEwMCUiIHN0eWxlPSJ3aWR0aDoxMDAlIiB2aWV3Ym94PSIwIDAgNTc2IDM4NCIgcm9sZT0iaW1nIiBhcmlhLWxhYmVsbGVkYnk9InZwLXVubmFtZWQtY2h1bmstMTEtMS1kIj48ZGVzYyBpZD0idnAtdW5uYW1lZC1jaHVuay0xMS0xLWQiPkEgdGV4dC1sYWJlbCBwbG90LiBJdCBwbG90cyBtcGcgKHZlcnRpY2FsIGF4aXMpIGFnYWluc3Qgd3QgKGhvcml6b250YWwgYXhpcykuIEJhc2VkIG9uIDMyIG9ic2VydmF0aW9ucy48L2Rlc2M+PGRlZnM+PGNsaXBwYXRoIGlkPSJ2cC11bm5hbWVkLWNodW5rLTExLTEtYzAiIGNsaXBwYXRodW5pdHM9InVzZXJTcGFjZU9uVXNlIj48cGF0aCBkPSJNNTUuODcwNDAzMjg5Nzk0OTIgNy4zMDU5MzU4NTk2ODAxNzYgTDU2OC42OTQwNjI2Mzk3MzkzIDcuMzA1OTM1ODU5NjgwMTc2IEw1NjguNjk0MDYyNjM5NzM5MyAzMjkuNDAwNDI4NTQyOTU3NzQgTDU1Ljg3MDQwMzI4OTc5NDkyIDMyOS40MDA0Mjg1NDI5NTc3NCBaIiAvPjwvY2xpcHBhdGg+PC9kZWZzPjxyZWN0IHdpZHRoPSI1NzYiIGhlaWdodD0iMzg0IiBmaWxsPSIjZmZmZmZmIiBmaWxsLW9wYWNpdHk9IjEiIC8+PGcgZGF0YS12ZWxsdW0tcGFuZWw9InBsb3QiPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJwbG90LWJhY2tncm91bmQiPjxnIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTAgMCBMNTc2IDAgTDU3NiAzODQgTDAgMzg0IFoiIGZpbGw9IiNmZmZmZmYiIC8+PC9nPjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGFuZWwtYXJlYSI+PGcgZGF0YS12ZWxsdW0tcGFuZWw9InBhbmVsLTEtMSIgY2xpcC1wYXRoPSJ1cmwoI3ZwLXVubmFtZWQtY2h1bmstMTEtMS1jMCkiPjxnIGRhdGEtdmVsbHVtLXBhbj0icGFuZWwtMS0xIj48cGF0aCBkPSJNNTUuODcgNy4zMSBMNTY4LjY5IDcuMzEgTDU2OC42OSAzMjkuNCBMNTUuODcgMzI5LjQgWiIgZmlsbD0iI2ViZWJlYiIgLz48ZyByb2xlPSJncmlkIj48cGF0aCBkPSJNNzcuNjMgMzI5LjQgTDc3LjYzIDcuMzEgTTE5Ni44MyAzMjkuNCBMMTk2LjgzIDcuMzEgTTMxNi4wNCAzMjkuNCBMMzE2LjA0IDcuMzEgTTQzNS4yNCAzMjkuNCBMNDM1LjI0IDcuMzEgTTU1NC40NCAzMjkuNCBMNTU0LjQ0IDcuMzEiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZmZmZiIgc3Ryb2tlLXdpZHRoPSIwLjUiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgcm9sZT0iZ3JpZCI+PHBhdGggZD0iTTU1Ljg3IDI4OC41OSBMNTY4LjY5IDI4OC41OSBNNTUuODcgMjI2LjI5IEw1NjguNjkgMjI2LjI5IE01NS44NyAxNjMuOTkgTDU2OC42OSAxNjMuOTkgTTU1Ljg3IDEwMS42OSBMNTY4LjY5IDEwMS42OSBNNTUuODcgMzkuMzkgTDU2OC42OSAzOS4zOSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjAuNSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyByb2xlPSJncmlkIj48cGF0aCBkPSJNMTM3LjIzIDMyOS40IEwxMzcuMjMgNy4zMSBNMjU2LjQ0IDMyOS40IEwyNTYuNDQgNy4zMSBNMzc1LjY0IDMyOS40IEwzNzUuNjQgNy4zMSBNNDk0Ljg0IDMyOS40IEw0OTQuODQgNy4zMSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgcm9sZT0iZ3JpZCI+PHBhdGggZD0iTTU1Ljg3IDMxOS43NCBMNTY4LjY5IDMxOS43NCBNNTUuODcgMjU3LjQ0IEw1NjguNjkgMjU3LjQ0IE01NS44NyAxOTUuMTQgTDU2OC42OSAxOTUuMTQgTTU1Ljg3IDEzMi44NCBMNTY4LjY5IDEzMi44NCBNNTUuODcgNzAuNTQgTDU2OC42OSA3MC41NCBNNTUuODcgOC4yNCBMNTY4LjY5IDguMjQiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZmZmZiIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLXRleHQtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHRleHQgeD0iMTU1LjI2Nzk5ODc2NDg1MjA4IiB5PSIxNzUuMzc2NDAxNzIyMTMyNzMiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDcuMzA1OTM2KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPk1hemRhIFJYNDwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtdGV4dC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIxODUuNjY0Nzg5NDMzMTg1MTgiIHk9IjE3NS4zNzY0MDE3MjIxMzI3MyIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+TWF6ZGEgUlg0IFdhZzwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtdGV4dC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIxMTkuNTA3MDY4NTY2ODEzMTIiIHk9IjE1Mi45NDgxNTg1MTc4ODEyNyIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+RGF0c3VuIDcxMDwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtdGV4dC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIyMjYuMTkzODQzNjU3NjI5MjYiIHk9IjE3MC4zOTIzNDc2NzY3NDM1MyIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+SG9ybmV0IDQgRHJpdmU8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLXRleHQtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHRleHQgeD0iMjUzLjAxNDU0MTMwNjE1ODUiIHk9IjIwNC4wMzQ3MTI0ODMxMjA2NyIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+SG9ybmV0IFNwb3J0YWJvdXQ8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLXRleHQtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHRleHQgeD0iMjU1LjM5ODYwMzMxOTM2MTA2IiB5PSIyMTEuNTEwNzkzNTUxMjA0NDciIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDcuMzA1OTM2KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPlZhbGlhbnQ8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLXRleHQtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHRleHQgeD0iMjY4LjUxMDk0NDM5MTk3NTQiIHk9IjI1OC44NTkzMDY5ODI0MDE5NiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+RHVzdGVyIDM2MDwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtdGV4dC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIyMjMuMjEzNzY2MTQxMTI2MDMiIHk9IjEzMy4wMTE5NDIzMzYzMjQ0NyIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+TWVyYyAyNDBEPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS10ZXh0LWcxIiByb2xlPSJwcmVzZW50YXRpb24iPjx0ZXh0IHg9IjIxOC40NDU2NDIxMTQ3MjA4NCIgeT0iMTUyLjk0ODE1ODUxNzg4MTI3IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxNC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5NZXJjIDIzMDwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtdGV4dC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIyNTMuMDE0NTQxMzA2MTU4NSIgeT0iMTk3LjgwNDY0NDkyNjM4NDE5IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxNC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5NZXJjIDI4MDwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtdGV4dC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIyNTMuMDE0NTQxMzA2MTU4NSIgeT0iMjE1LjI0ODgzNDA4NTI0NjM2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxNC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5NZXJjIDI4MEM8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLXRleHQtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHRleHQgeD0iMzI4LjExMjQ5NDcyMjA0MDI1IiB5PSIyMzIuNjkzMDIzMjQ0MTA4NjQiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDcuMzA1OTM2KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPk1lcmMgNDUwU0U8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLXRleHQtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHRleHQgeD0iMjg3LjU4MzQ0MDQ5NzU5NjE0IiB5PSIyMjEuNDc4OTAxNjQxOTgyOSIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+TWVyYyA0NTBTTDwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtdGV4dC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIyOTMuNTQzNTk1NTMwNjAyNiIgeT0iMjQ3LjY0NTE4NTM4MDI3NjI1IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxNC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5NZXJjIDQ1MFNMQzwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtdGV4dC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSI0NjguNzcyMTUzNTAwOTkzNCIgeT0iMzA3LjQ1MzgzMzkyNDk0Njc2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxNC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5DYWRpbGxhYyBGbGVldHdvb2Q8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLXRleHQtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHRleHQgeD0iNDg5LjUxMzQ5MzAxNTg1NiIgeT0iMzA3LjQ1MzgzMzkyNDk0Njc2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxNC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5MaW5jb2xuIENvbnRpbmVudGFsPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS10ZXh0LWcxIiByb2xlPSJwcmVzZW50YXRpb24iPjx0ZXh0IHg9IjQ4MC4wOTY0NDgwNjM3MDU3IiB5PSIyNTMuODc1MjUyOTM3MDEyNzYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDcuMzA1OTM2KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPkNocnlzbGVyIEltcGVyaWFsPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS10ZXh0LWcxIiByb2xlPSJwcmVzZW50YXRpb24iPjx0ZXh0IHg9IjEwNS4yMDI2OTY0ODc1OTc1OSIgeT0iMzMuMzMwODYxNDI4NTQwMjkiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDcuMzA1OTM2KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPkZpYXQgMTI4PC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS10ZXh0LWcxIiByb2xlPSJwcmVzZW50YXRpb24iPjx0ZXh0IHg9IjM1LjQ2ODg4MjYwMTQyMTY0IiB5PSI1OC4yNTExMzE2NTU0ODYzNSIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+SG9uZGEgQ2l2aWM8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLXRleHQtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHRleHQgeD0iNjEuNjkzNTY0NzQ2NjUwMTk2IiB5PSIxNC42NDA2NTg3NTgzMzA3NDQiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDcuMzA1OTM2KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPlRveW90YSBDb3JvbGxhPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS10ZXh0LWcxIiByb2xlPSJwcmVzZW50YXRpb24iPjx0ZXh0IHg9IjEzNi43OTE1MTgxNjI1MzE5MyIgeT0iMTY5LjE0NjMzNDE2NTM5NjIiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDcuMzA1OTM2KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPlRveW90YSBDb3JvbmE8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLXRleHQtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHRleHQgeD0iMjYyLjU1MDc4OTM1ODk2ODkiIHk9IjI0My45MDcxNDQ4NDYyMzQzNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+RG9kZ2UgQ2hhbGxlbmdlcjwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtdGV4dC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIyNTIuNDE4NTI1ODAyODU3ODkiIHk9IjI0Ny42NDUxODUzODAyNzYyNSIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+QU1DIEphdmVsaW48L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLXRleHQtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHRleHQgeD0iMzAwLjY5NTc4MTU3MDIxMDMzIiB5PSIyNzEuMzE5NDQyMDk1ODc1IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxNC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5DYW1hcm8gWjI4PC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS10ZXh0LWcxIiByb2xlPSJwcmVzZW50YXRpb24iPjx0ZXh0IHg9IjMwMS4yOTE3OTcwNzM1MTExIiB5PSIxOTcuODA0NjQ0OTI2Mzg0MTkiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDcuMzA1OTM2KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPlBvbnRpYWMgRmlyZWJpcmQ8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLXRleHQtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHRleHQgeD0iNzMuNjEzODc0ODEyNjYzMTgiIHk9Ijk2Ljg3NzU1MDUwNzI1MjY2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxNC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5GaWF0IFgxLTk8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLXRleHQtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHRleHQgeD0iOTguMDUwNTEwNDQ3OTg5OCIgeT0iMTEzLjA3NTcyNjE1NDc2NzY0IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxNC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5Qb3JzY2hlIDkxNC0yPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS10ZXh0LWcxIiByb2xlPSJwcmVzZW50YXRpb24iPjx0ZXh0IHg9IjIzLjMxMDE2NjMzNDA4ODM5MyIgeT0iNTguMjUxMTMxNjU1NDg2MzUiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDcuMzA1OTM2KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPkxvdHVzIEV1cm9wYTwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtdGV4dC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIyMjAuODI5NzA0MTI3OTIzNDYiIHk9IjI0MC4xNjkxMDQzMTIxOTI0MiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgNy4zMDU5MzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+Rm9yZCBQYW50ZXJhIEw8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLXRleHQtZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHRleHQgeD0iMTczLjE0ODQ2Mzg2Mzg3MTU0IiB5PSIxOTEuNTc0NTc3MzY5NjQ3NjciIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDcuMzA1OTM2KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPkZlcnJhcmkgRGlubzwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtdGV4dC1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48dGV4dCB4PSIyNjguNTEwOTQ0MzkxOTc1NCIgeT0iMjUwLjEzNzIxMjQwMjk3MDg1IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyA3LjMwNTkzNikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxNC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5NYXNlcmF0aSBCb3JhPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS10ZXh0LWcxIiByb2xlPSJwcmVzZW50YXRpb24iPjx0ZXh0IHg9IjE3NC4zNDA0OTQ4NzA0NzI4IiB5PSIxNzAuMzkyMzQ3Njc2NzQzNTMiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDcuMzA1OTM2KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPlZvbHZvIDE0MkU8L3RleHQ+PC9nPjwvZz48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMteS0xIj48ZyByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik01NS44NyAzMTkuNzQgTDUwLjIgMzE5Ljc0IE01NS44NyAyNTcuNDQgTDUwLjIgMjU3LjQ0IE01NS44NyAxOTUuMTQgTDUwLjIgMTk1LjE0IE01NS44NyAxMzIuODQgTDUwLjIgMTMyLjg0IE01NS44NyA3MC41NCBMNTAuMiA3MC41NCBNNTUuODcgOC4yNCBMNTAuMiA4LjI0IiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjx0ZXh0IHg9IjE3Ljg5NTY2OTI5MTMzODU3OCIgeT0iMzEyLjQzNzg4Nzk3MDMzNTk2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSA3LjMwNTkzNikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjEwPC90ZXh0Pjx0ZXh0IHg9IjE3Ljg5NTY2OTI5MTMzODU3OCIgeT0iMjUwLjEzNzIxMjQwMjk3MDg1IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSA3LjMwNTkzNikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjE1PC90ZXh0Pjx0ZXh0IHg9IjE3Ljg5NTY2OTI5MTMzODU3OCIgeT0iMTg3LjgzNjUzNjgzNTYwNTc2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSA3LjMwNTkzNikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjIwPC90ZXh0Pjx0ZXh0IHg9IjE3Ljg5NTY2OTI5MTMzODU3OCIgeT0iMTI1LjUzNTg2MTI2ODI0MDY0IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSA3LjMwNTkzNikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjI1PC90ZXh0Pjx0ZXh0IHg9IjE3Ljg5NTY2OTI5MTMzODU3OCIgeT0iNjMuMjM1MTg1NzAwODc1NTUiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjkuNjU5Nzc1IDcuMzA1OTM2KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0iZW5kIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+MzA8L3RleHQ+PHRleHQgeD0iMTcuODk1NjY5MjkxMzM4NTc4IiB5PSIwLjkzNDUxMDEzMzUxMDQwMDUiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjkuNjU5Nzc1IDcuMzA1OTM2KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0iZW5kIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+MzU8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJheGlzLXgtMyI+PGcgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMTM3LjIzIDMyOS40IEwxMzcuMjMgMzM1LjA3IE0yNTYuNDQgMzI5LjQgTDI1Ni40NCAzMzUuMDcgTTM3NS42NCAzMjkuNCBMMzc1LjY0IDMzNS4wNyBNNDk0Ljg0IDMyOS40IEw0OTQuODQgMzM1LjA3IiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjx0ZXh0IHg9IjgxLjM2MjA3NjM1NTU3MTYiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPjI8L3RleHQ+PHRleHQgeD0iMjAwLjU2NTE3NzAxNTcwMTQiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPjM8L3RleHQ+PHRleHQgeD0iMzE5Ljc2ODI3NzY3NTgzMTIiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUuODcwNDAzIDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPjQ8L3RleHQ+PHRleHQgeD0iNDM4Ljk3MTM3ODMzNTk2MDk0IiB5PSI4LjMxNDk2MDYyOTkyMTI2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Ljg3MDQwMyAzMjkuNDAwNDIpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJ0ZXh0LWJlZm9yZS1lZGdlIj41PC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0iYXhpcy10aXRsZS15Ij48dGV4dCB4PSIxMS4xNzY5MTkyOTEzMzg1ODUiIHk9IjE2MS4wNDcyNDYzNDE2Mzg3OCIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA3LjMwNTkzNiA3LjMwNTkzNikgcm90YXRlKC05MCAxMS4xNzY5MTkyOTEzMzg1ODUgMTYxLjA0NzI0NjM0MTYzODc4KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPm1wZzwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMtdGl0bGUteCI+PHRleHQgeD0iMjU2LjQxMTgyOTY3NDk3MjIiIHk9IjExLjE3NjkxOTI5MTMzODU3OCIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NS44NzA0MDMgMzU0LjM0MDI0KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPnd0PC90ZXh0PjwvZz48L2c+PC9nPjwvc3ZnPg==)

### Label box sizes are millimetres

[`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)’s
`label_padding` and `label_radius` (ggplot2’s `label.padding` and
`label.r`) take a bare number as millimetres, where ggplot2 takes a grid
unit, by default in lines. A `vellum::vl_unit(0.5, "line")` is half a
line of 12 pt text, whatever the label’s size, where ggplot2’s
`unit(0.5, "lines")` is half a line of the label’s own text. The
defaults (`NULL`) are ggplot2’s, 0.25 and 0.15 lines of the label’s
text, so the boxes match ggplot2’s at every size.

### Overlapping labels draw every box before any text

Every
[`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
layer draws all its boxes first, in row order, and then all its texts on
top of them, whether its labels share one style or each has its own
colour, size or alpha. Where two labels overlap, the later box does not
cover the earlier label’s text. ggplot2’s `geom_label()` draws each
label whole, box then text, so a later label hides the one under it.

Why: a layer of labels is two grobs, one for the boxes and one for the
texts, which keeps a large layer fast. Use `repel = TRUE` to keep labels
apart.

## Drawing

### A legend shared with a point layer keys only the point

When layers of different kinds share a legend, ggplot2 draws every
layer’s key on top of the others. vellumplot does so for a line layer
over filled ones (bars, areas, box plots: their swatches with the line
over them), but a point layer’s key replaces the others: a legend shared
by points and bars keys points.

Why: a point drawn over a filled swatch of the same colour is lost in
it, and a point key reads as the scatter it stands for.

### A colour bar follows the key size only where the theme sets its width or height

ggplot2 4 draws a colour bar `legend.key.width` thick and five
`legend.key.height`s long (lying down, the other way round), so
`legend.key.size` sizes every bar. vellumplot does that once the theme
sets `legend.key.width` or `legend.key.height`; otherwise a bar is 6 mm
thick and as long as its labels need, whatever `legend.key.size` says.
Set `theme(legend.key.width = , legend.key.height = )`, or the guide’s
`barwidth` / `barheight`, to size a bar.

Why: vellumplot’s bars have always sized themselves to their labels, and
tying them to `legend.key.size` would change every plot that sets it.

### A horizontal legend beside the panels goes when it would squeeze them

A legend beside the panels whose guide is laid out horizontally
(`theme(legend.direction = "horizontal")` or
`guide_legend(direction = "horizontal")`) is left out, with a warning,
when its keys in ggplot2’s default rows of five take more than two
thirds of the width the legend shares with the panels, or leave the
panels less than 5 mm. Once kept, its keys wrap into as few rows as fit
two thirds of the page width. ggplot2 keeps every legend and squeezes
the panels instead. The same rule judges a lone plot’s legend, a
composition cell’s and a collected legend.

Why: the legend is judged at a size that does not depend on the page, so
it is kept from one page width on. Judged after it wraps into rows to
fit the page, it took about two thirds of every width and was kept and
left out by turns as the page widened.

### A legend above or below the panels wraps to the page

ggplot2 lays the keys of a legend above or below the panels out in rows
of five (`nrow = ceiling(n / 5)`), filled column by column, centred on
the panels whatever the page’s width, so on a narrow page it runs off
both sides. vellumplot puts as many keys in a row as the plot’s width
holds, fills the rows left to right, and moves the legend along its row,
away from the centre of the panels, only as far as it takes to stay on
the page.
[`guide_legend()`](https://r-vellum.github.io/vellumplot/reference/guides.md)
takes no `nrow`, `ncol` or `byrow`. This holds for a lone plot and for a
composition cell laid out on a block; an aligned composition cell keeps
the width the grid gives its legend, centred on its panel columns
(`.centred_room_mm()`), so its neighbours stay clear.

Why: a legend that runs off the page loses keys, and one key per row
under narrow panels makes a tall legend that takes the panels’ height.

### A legend inside the panels stays inside them

ggplot2 draws a legend placed inside the panels
(`legend.position = "inside"`, `legend.position.inside = c(x, y)`, the
older `legend.position = c(x, y)` or
`guide_legend(position = "inside")`) at its own size, with its
`legend.justification` point on the position, so on a small plot or
composition cell it runs past the panels, over a neighbouring cell or
off the page, and a justification that points away from the panel’s
middle hangs it over the edge. vellumplot fits the legend to the panel
area it is placed in (all the panels of a faceted plot, the box ggplot2
positions it against): a legend too tall or wide wraps its keys into
more columns, as a legend beside the panels does (legends set side by
side with `legend.box = "horizontal"` wrap into rows, as a legend above
the panels does), then shrinks its keys to the height of a label line,
and one that still does not fit is left out with the warning a legend
beside the panels gives. A legend that fits but whose justification
would hang it over an edge moves just far enough to sit inside. A legend
fits when its keys, title and labels do: its outer `legend.margin` may
hang over the edge, so a legend that fits as it is keeps its size and
place. A legend placed wholly outside the panel area, by a position
below 0 or above 1 or by a position on an edge justified away from the
panels (`legend.position.inside = c(1, 0.5)` with
`legend.justification = c(0, 0.5)`), is left where it is, as in ggplot2.
Legends repeated inside each facet panel
(`guide_legend(position = "panel")` with an inside position) fit each
one its own panel the same way, and those left out give one warning
between them. On a page so small that the panels have no room left,
inside legends are left out with that warning too.

Why: a legend that runs off the page or over another plot hides what it
covers and loses keys, with no sign that anything went wrong.

### Row strip labels read up

The row strips of
[`facet_grid()`](https://r-vellum.github.io/vellumplot/reference/facet_wrap.md)
turn their labels to read up (`strip.text.y` has `angle = 90`), where
ggplot2 turns them to read down (`angle = -90`). Set
`theme(strip.text.y = element_text(angle = -90))` for ggplot2’s
direction, or `angle = 0` for level labels.

Why: vellumplot has always drawn its row strips that way; switching
would turn every faceted plot’s row labels.

### Long strip labels wrap to their strip

ggplot2 draws a facet strip label on one line, clipped to its strip.
vellumplot wraps a plain label wider than its strip onto more lines and
makes the strip taller. That holds for panels of a locked shape too
([`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
[`coord_sf()`](https://r-vellum.github.io/vellumplot/reference/coord_sf.md),
[`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md),
[`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md)
or a theme `aspect.ratio`): their labels wrap to the width the panel
column is left with once the layout has fixed the panel’s shape. Strips
that would take more than a quarter of the plot’s height between them
stay on one line, clipped, as in ggplot2, and
`theme(strip.clip = "off")` keeps one line that runs past the strip. On
a page so small that the panels have almost no room left, a strip label
longer than its strip, or one whose strip the other rows and columns
push past the page edge, is left out (its strip background stays) and
the warning that lists what the layout left out names the strip labels.

Why: a label clipped at both ends of a narrow strip cannot be read, and
one drawn past the page edge is cut off with no sign that anything went
wrong.

### Text margins are millimetres, with vellumplot’s own defaults

`element_text(margin =)` takes a numeric vector of millimetres (top,
right, bottom, left), or a
[`ggplot2::margin()`](https://ggplot2.tidyverse.org/reference/element.html),
which is converted from points. It applies to the plot title, subtitle,
caption and tag, the axis titles, the axis tick labels (`axis.text.x`,
`axis.text.y`), the legend title and labels and the facet strip text,
when set on the element itself. That matches ggplot2’s complete themes,
where each of these elements sets its own margin, so one set on a parent
such as `axis.title` does not reach them. The elements of a secondary
axis (`axis.title.x.top`, `axis.title.y.right`, `axis.text.x.top`,
`axis.text.y.right`) take their own margin, else their axis’s mirrored:
the top x title takes the bottom one’s top margin below it, and the
right y title the left one’s right margin on its left. In ggplot2 they
keep their own default instead, which a margin set on `axis.title.x`
does not reach. Unset, they keep vellumplot’s spacing rather than
ggplot2 4.x’s: 1.4 mm above and below the title (ggplot2: 5.5 pt, about
1.9 mm, below it only), 0.7 mm above and below the subtitle, caption and
tag, 0.7 mm either side of an axis title (ggplot2: 2.75 pt, about 1 mm,
on the panel side only) and 1.4 mm around strip text (ggplot2: 4.4 pt,
about 1.6 mm). Tick labels take 0.7 mm on either side (ggplot2: 2.2 pt,
about 0.8 mm, on the panel side only): the side facing the panel is
their gap from the ticks, the far side their gap from the axis title. A
legend title’s bottom margin, 1.2 mm, is its gap above the keys, in
legends beside the panels and above or below them alike (vellumplot
always puts the title on top). A legend label’s margin on the side
facing its key, 1.6 mm on every side, is its gap from the key, as
ggplot2 takes it by the label position: the left one for labels right of
their keys, the right one for `label.position = "left"`, the top one for
labels under a horizontal colour bar. The room between neighbouring
labels along a colour bar stays 1.6 mm whatever the margin.

Why: adopting ggplot2’s defaults would move every plot’s titles and
panels by a fraction of a millimetre. To match a ggplot2 layout, set
them, for example
`theme(plot.title = element_text(margin = c(0, 0, 1.93, 0)))`.

A side left `NA`, as `ggplot2::margin_part(t = 5)` leaves the sides it
is not given, keeps the margin it is laid over: one an earlier
[`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md)
call set on that element, else the element’s own default margin, as `NA`
sides of `plot.margin` do in both packages. ggplot2 4.0 fills it by
inheritance from the parent element instead, which for an axis title
loses its 2.75 pt on the panel side. Why: vellumplot’s margins do not
inherit from a parent element (see above), so the element’s default is
the only margin an `NA` side can mean.

### An empty title keeps no room

`labs(title = "")` (and an empty `subtitle`, `caption` or `tag`, or an
empty
[`compose_annotation()`](https://r-vellum.github.io/vellumplot/reference/compose_annotation.md)
title, subtitle or caption) leaves the band out, as `NULL` does in both
packages. ggplot2 keeps an empty title’s line and margins, so
`ggtitle("")` is a way to leave a gap above the panel there.

Why: an empty band has nothing to draw, and on a small page its room
comes out of the panel. To keep a gap above the panel, widen the plot’s
top margin instead (`theme(plot.margin =)`).

### An empty axis title keeps no room

`labs(x = "")` (and an empty `y`, a scale’s `name = ""` or a secondary
axis’s `name = ""`) leaves the axis title’s track out, as `NULL` does in
both packages, so the panel grows into its room. So does any title with
nothing to draw: `character(0)`, a named `c(a = "")` or `c("", "")`.
ggplot2 keeps an empty axis title’s line and margins (a shorter one for
`character(0)`). An `NA` title keeps its track in both packages.

Why: an empty title has nothing to draw, as an empty plot title has none
(above). To keep a gap beside the axis, widen the plot’s margin instead
(`theme(plot.margin =)`), or set the title to a space (`" "`).

### A plot given a size keeps it when printed

Printing a plot lays it out for the device it is drawn in, like ggplot2:
in the Plots pane, text wraps, axis labels thin and legends change
columns for the size of the pane, and resizing the pane lays it out
again. A `width` or `height` given to
[`vplot()`](https://r-vellum.github.io/vellumplot/reference/vplot.md)
(or to a composition) is kept instead: the plot is laid out at that
size, as
[`render_plot()`](https://r-vellum.github.io/vellumplot/reference/render_plot.md)
and an HTML knit lay it out, and the device draws that layout at its own
size. A ggplot has no size of its own, so it always takes the device’s.

Why: a size you set is the size the plot is designed for, and printing
to a device of that size gives the same layout as saving it. To lay a
plot out for the pane, leave `width` and `height` at their defaults.

A plot left at its default size knits by its target: an HTML document
embeds it as an SVG laid out at the plot’s own size (or at a `fig.width`
/ `fig.height` set on the chunk itself) and scaled to the column, while
a PDF or Word document draws it on the chunk’s device, laid out at the
chunk’s `fig.width` and `fig.height`, document defaults included.

### `render_plot(scale =)` adds pixels, not size

[`render_plot()`](https://r-vellum.github.io/vellumplot/reference/render_plot.md)
takes `width`, `height`, `units` and `dpi` as `ggsave()` does, but its
`scale` is vellum’s resolution multiplier: `scale = 2` doubles the
pixels of a PNG or TIFF and leaves the figure’s layout alone, so text is
just as big relative to the plot. It also doubles an SVG’s `width` and
`height` attributes, which count pixels, while its layout stays the
same; a PDF, PowerPoint or HTML file ignores it. `ggsave(scale = 2)`
doubles the figure’s width and height instead, so the text, which keeps
its point size, gets relatively smaller.

The default resolution differs too:
[`render_plot()`](https://r-vellum.github.io/vellumplot/reference/render_plot.md)
uses the plot’s own, 96 dpi unless set in `vplot(dpi =)`, where
`ggsave()` uses 300. Pass `dpi = 300` for print.

Why: every vellum and vellumplot function that writes a file
([`vellum::vl_render()`](https://r-vellum.github.io/vellum/reference/vl_scene.html),
[`anim_frame()`](https://r-vellum.github.io/vellumplot/reference/anim_frame.md))
uses `scale` this way, the retina idiom. For ggsave’s effect, give
[`render_plot()`](https://r-vellum.github.io/vellumplot/reference/render_plot.md)
a bigger `width` and `height`.

### `render_plot()` writes a JPEG at quality 90

`render_plot(p, "x.jpg")` compresses at `quality = 90`, where
`ggsave()`’s JPEG device
([`grDevices::jpeg()`](https://rdrr.io/r/grDevices/png.html) or
[`ragg::agg_jpeg()`](https://ragg.r-lib.org/reference/agg_jpeg.html))
uses 75. A transparent background is flattened on white, as JPEG has no
alpha.

Why: at 90 and above the colour is not subsampled, so thin coloured
lines and small text keep their colour and edges, which matters more for
a plot than for a photograph. Pass `quality = 75` for ggsave’s file
size.

## Compositions

These compare vellumplot’s compositions
([`hconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
[`vconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
[`concat()`](https://r-vellum.github.io/vellumplot/reference/concat.md),
[`wrap_plots()`](https://r-vellum.github.io/vellumplot/reference/concat.md))
with patchwork’s.

### A polar, map or fixed-aspect cell takes its whole cell area

A cell whose panel keeps its shape
([`coord_polar()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md),
[`coord_radial()`](https://r-vellum.github.io/vellumplot/reference/coord_polar.md),
[`coord_sf()`](https://r-vellum.github.io/vellumplot/reference/coord_sf.md)
or an sf layer,
[`coord_fixed()`](https://r-vellum.github.io/vellumplot/reference/coord_cartesian.md),
`theme(aspect.ratio =)`) is laid out as a block of the composition’s
grid: it fills its row’s and column’s whole area, axis tracks included,
and keeps its aspect inside it, while the other cells stay aligned. This
matches patchwork’s `free(type = "panel")`. Two differences:

- `widths` and `heights` share out the panel tracks, not the whole cell
  boxes, as patchwork does: `hconcat(pa, pb, widths = c(3, 1))` at 8 x 3
  in gives the panels 474 and 158 px. A composition laid out on separate
  boxes, as one with such a cell used to be, gives each cell box its
  share instead (517 and 106.5 px).
- Cells keep no `plot.margin` of their own: the figure keeps its margin
  around the grid and `panel.spacing` between cells. patchwork keeps
  every plot’s margin.

A composition whose cells are all such blocks (or spacers) is laid out
on the same grid, each block on its share of it.

Why: a single cell that cannot share its neighbours’ tracks used to put
the whole composition on separate boxes, so the panels of the other
cells no longer lined up.

### `free(type = "panel")` on some sides only applies to plots

[`free()`](https://r-vellum.github.io/vellumplot/reference/free.md)
loosens a cell’s alignment, as patchwork’s does. With `type = "panel"`
on all four sides the cell is laid out on its whole cell area, axis
tracks included, and its neighbours stay aligned with each other; a
freed composition is one block. A plot freed on some sides only keeps
its panel edges aligned on the others, and on each freed side its panel
reaches to the edge of its cell area less its own axis, titles and
legend there, as in patchwork: `vconcat(a, free(b, side = "l"))` lines
up the right edges of the two panels and leaves `b`’s left edge next to
its own y axis. `type = "label"` keeps the panel aligned and draws the
axis title on each freed side next to the cell’s own tick labels;
`type = "space"` keeps the panel aligned and lets the axis on each freed
side take no room in the tracks it shares, so it reaches past them. The
settings are kept per side: freeing other sides adds them, and freeing a
side twice overwrites it with a warning, as in patchwork. Three
differences:

- A composition freed with `type = "panel"` must be freed on all four
  sides (`"trbl"`, possibly over several calls); freeing some of its
  sides only is an error. patchwork aligns the other sides of a freed
  composition too. A plot with marginal plots
  ([`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md))
  freed on some sides takes its own block, as if freed on all four. On
  the side opposite a freed one (the right of a plot freed on the left),
  the plot’s panel edge stays aligned but an axis title there sits next
  to its own tick labels, as with `type = "label"`; patchwork keeps it
  at the outer edge of the shared tracks.
- A freed cell keeps no `plot.margin` of its own, like every cell of a
  vellumplot composition, so it sits flush with its cell area; patchwork
  keeps the plot’s margin. An axis freed with `type = "space"` therefore
  has only the gap between cells, or the figure margin at the edge of
  the grid, to reach into before it runs past the next cell or the page.
- `type = "label"` and `type = "space"` act on a plot cell’s outermost
  axis on each side and change nothing for a cell laid out on its own (a
  polar, map or fixed-aspect plot, a nested composition), whose axes
  take part in no shared track.

### A figure title can align with the panels only on an aligned composition

A composition’s figure title, subtitle and caption
([`compose_annotation()`](https://r-vellum.github.io/vellumplot/reference/compose_annotation.md))
span the whole figure inside its margin, as patchwork’s annotation does,
whatever `plot.title.position` and `plot.caption.position` say in the
cells’ themes or the theme defaults. Setting either to `"panel"` on the
composition itself, `theme(comp, plot.title.position = "panel")`, aligns
those bands with the panels of an aligned composition: the title starts
at the first cell’s panel, the caption ends at the last cell’s, and they
wrap to the width between. A block at either end of the grid (a polar,
map, fixed-aspect or nested cell) counts with its whole cell area, its
axes included. patchwork spans them across the whole figure in every
case.

Why: a plot’s title aligns with its panels by default, so the setting
gives a composition the same choice; a block’s panel is placed only
after the bands are measured.

### A faceted cell whose panel grid does not line up gives up its rows on a small page

Faceted cells align panel by panel when the cells of a composition row
have as many panel rows, and those of a column as many panel columns. A
cell whose count differs from the rest of its row (or column) lines its
whole panel area up with its neighbours’ panels in that direction, as
patchwork does: in `hconcat(p, q, p |> facet_wrap(~cyl, ncol = 1))` the
faceted plot’s first panel starts at the others’ panel top and its last
panel ends at their panel bottom, its inner strips, axes and spacing
inside that area. The count most of the row’s cells have keeps aligning
panel by panel; in a tie the smaller count does, so in
`hconcat(p, p |> facet_wrap(~cyl, ncol = 1))` the faceted plot is the
one whose panels collapse into one area.

On a page too small for it, the collapsed cell’s panel area first grows
out of the other rows’ (or columns’) panels, which keep their least size
and the ratio of their `heights` (`widths`), until each of its own
panels has the least size a panel gets. Past that, it gives up its rows
in the drop order with every other cell, but its inner strips and axes
stay: its panels squeeze between them, as a lone plot’s do, and where
even those outgrow its panel area they shrink to fit it rather than run
past its neighbours’ panels. A spanning cell, and a plot freed with
`type = "panel"` on some sides (whose own axis sits in its panel area),
grow the same way. patchwork drops nothing and grows nothing: its
collapsed and freed panels shrink with the page.

### A nested composition takes its whole cell area

A nested composition is a block: it is laid out on its cell area as it
would be on a page, its legends collected into the outer composition’s
when both collect. patchwork lines up the panels of a nested patchwork
with the outer ones.

A plot with a marginal plot
([`add_marginal()`](https://r-vellum.github.io/vellumplot/reference/add_marginal.md))
in the same row as a plot with a secondary x axis, or the same column as
one with a secondary y axis, on the marginal’s side is a block too.

Why: any of these used to put the whole composition on separate boxes.

### A design area that overlaps another takes its whole area

A composition with a `design =` lays its plots out on the same grid as
any other: a plot whose area covers one row and one column aligns with
its neighbours, and so does a plot whose area spans several rows or
columns, as in patchwork: its panel runs from the first panel of the
rows and columns it spans to the last, over the axes and gaps between
them, and its axes and titles share the tracks of its area’s first and
last rows and columns. In `"AB\nCC"`, C’s panel starts where A’s does
and ends where B’s does. A plot whose area overlaps another plot’s area,
or a spanning plot freed with
[`free()`](https://r-vellum.github.io/vellumplot/reference/free.md), is
a block over its whole area, the gaps between the rows and columns
included, laid out there as a plot on its own; overlapping areas are
drawn in order, the later one on top. A row or column of the design that
no area covers keeps its share of the grid, empty.

`widths` and `heights` share out the panel tracks, as for every
composition (see above). Up to vellumplot 0.31 a design laid every plot
out on its own box: its panels did not line up, each kept its own
`plot.margin`, and `widths`/`heights` shared out whole cell boxes.

Why: a design’s cells used to be laid out on separate boxes, so its
panels did not line up even where a plot covers one row and column.
