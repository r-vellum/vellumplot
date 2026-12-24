# Math labels

`vl_tex()` builds a label from TeX math notation and `vl_plotmath()`
from R's plotmath notation (as ggplot2's `parse = TRUE` reads it);
`vl_tex()` also takes plotmath unevaluated, `vl_tex(quote(x[i]^2))`.
They are
[`vellum::vl_tex()`](https://r-vellum.github.io/vellum/reference/vl_tex.html)
and
[`vellum::vl_plotmath()`](https://r-vellum.github.io/vellum/reference/vl_plotmath.html),
re-exported. `tex()` and `plotmath()` are vellum's old names for them,
deprecated there. A math label goes wherever a
[`vl_md()`](https://r-vellum.github.io/vellumplot/reference/vl_md.md)
label does:
[`labs()`](https://r-vellum.github.io/vellumplot/reference/labs.md)
titles, scale names, discrete scale `labels =` (a list, one label per
key),
[`mark_text()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
and
[`mark_label()`](https://r-vellum.github.io/vellumplot/reference/mark_text.md)
labels (one label, or a list with one per row; or `parse = TRUE` to
parse a column), facet strips through
[`label_parsed()`](https://r-vellum.github.io/vellumplot/reference/labellers.md),
and
[`annotate()`](https://r-vellum.github.io/vellumplot/reference/annotate.md).
[`vl_md()`](https://r-vellum.github.io/vellumplot/reference/vl_md.md)
labels can carry inline math between `$` signs. The formula is typeset
by vellum, the same in PNG, SVG and PDF. Alt text
([`plot_alt()`](https://r-vellum.github.io/vellumplot/reference/plot_alt.md))
and the SVG's accessible `<title>`/`<desc>` read a math title as plain
text instead (Greek letters and common symbols as Unicode:
`vl_tex("\\alpha^{2}")` reads "α^2"); the widget's tooltips show its TeX
source.

## Examples

``` r
vplot(mtcars) |>
  mark_point(x = wt, y = mpg) |>
  labs(
    title = vl_md("Fuel use against weight, $\\hat{y} = \\beta_0 + \\beta_1 x$"),
    x = vl_tex("w\\ (10^3\\,\\mathrm{lb})"),
    y = vl_plotmath("mpg ~ (mi~gal^-1)")
  )
```
