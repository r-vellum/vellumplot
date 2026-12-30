# Annotate a composition

Add figure-level text (a `title`, `subtitle`, `caption`) spanning the
whole composition, and/or auto-tag the sub-plots (`A`, `B`, `C`, …).
Because every `PlotComposition` carries its own annotation, this works
at any nesting level (unlike patchwork, where annotation is top-level
only).

## Usage

``` r
compose_annotation(
  plot,
  title = NULL,
  subtitle = NULL,
  caption = NULL,
  tag_levels = NULL,
  tag_prefix = "",
  tag_suffix = "",
  alt = NULL
)
```

## Arguments

- plot:

  A `PlotComposition` (from
  [`concat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  /
  [`hconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)
  /
  [`vconcat()`](https://r-vellum.github.io/vellumplot/reference/concat.md)).

- title, subtitle, caption:

  Figure-level text. `NULL` passed explicitly removes one set before, as
  in
  [`labs()`](https://r-vellum.github.io/vellumplot/reference/labs.md);
  leave the argument out to keep it. An empty string `""` keeps no room
  either.

- tag_levels:

  Auto-tag style: `"A"`, `"a"`, `"1"`, `"i"`, or `"I"`. `NULL` passed
  explicitly removes tags set before; leave it out to keep them.

- tag_prefix, tag_suffix:

  Strings wrapped around each tag.

- alt:

  A text alternative (alt text) describing the whole figure for screen
  readers and other assistive technology, as
  [`labs()`](https://r-vellum.github.io/vellumplot/reference/labs.md)
  sets it on a plot. It replaces the summary vellumplot writes itself
  (see
  [`plot_alt()`](https://r-vellum.github.io/vellumplot/reference/plot_alt.md))
  and goes into the exported SVG's `<desc>` and the tagged PDF's Figure
  `Alt`. `NULL` passed explicitly removes one set before.

## Value

The modified `PlotComposition`.

## Details

Repeated `compose_annotation()` calls merge: each changes only the
arguments it is given. Up to vellumplot 0.31, a `NULL` kept the value
set before, so `compose_annotation(title = NULL)` left the title as it
was.

## See also

[`theme()`](https://r-vellum.github.io/vellumplot/reference/theme_gray.md),
which also accepts a composition to set the figure-level chrome (title
bands, collected legend, panel spacing, tags).

## Examples

``` r
a <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
b <- vplot(mtcars) |> mark_point(x = hp, y = mpg)
hconcat(a, b) |> compose_annotation(title = "Fuel economy", tag_levels = "A")

hconcat(a, b) |>
  compose_annotation(alt = "Two scatter plots: mpg falls with weight and power.")
```
