# Multi-page PDFs and batch rendering

`vl_pdf_pages()` writes several plots into one PDF, one plot per page: a
report, a slide deck, or one page per facet. `vl_render_all()` renders a
list of plots to separate files across CPU cores: small multiples, a
batch export, one file per group. Both are vellum's, re-exported; they
take plots, compositions and tables as they take vellum scenes, and can
be mixed with them. See
[`vellum::vl_pdf_pages()`](https://r-vellum.github.io/vellum/reference/vl_pdf_pages.html)
and
[`vellum::vl_render_all()`](https://r-vellum.github.io/vellum/reference/vl_render_all.html)
for the arguments.

## Details

Given a single faceted plot instead of a list, each splits it into one
page per facet cell: the facet is dropped, the data filtered to the
cell, its label used as the title unless the plot has one, and each page
trains its own scales. The pages are named after their cells, so
`vl_render_all(faceted, dir)` writes one `<cell>.png` per cell. Inside a
list, a faceted plot stays one page.

`pdf_pages()` and `render_all()` are vellum's old names for them,
deprecated there.

## See also

[`render_plot()`](https://r-vellum.github.io/vellumplot/reference/render_plot.md)
for a single file.

## Examples

``` r
p1 <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
p2 <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
vl_pdf_pages(list(p1, p2), tempfile(fileext = ".pdf"))

# one page per facet cell:
faceted <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> facet_wrap(~cyl)
vl_pdf_pages(faceted, tempfile(fileext = ".pdf"))

plots <- list(
  wt = vplot(mtcars) |> mark_point(x = wt, y = mpg),
  hp = vplot(mtcars) |> mark_point(x = hp, y = mpg)
)
vl_render_all(plots, tempdir())
```
