# Accessibility

A chart that a screen-reader user cannot perceive, or that a keyboard
user cannot operate, excludes people. The vellum ecosystem treats
accessibility as part of the output contract rather than an
afterthought: **every plot you compile starts from a usable baseline** —
a title and a generated text alternative, an SVG that announces itself
as an image, a tagged PDF, and a widget you can operate without a mouse.

A baseline is not compliance. A generated description can say what is
plotted but not what it means.
[`plot_lint()`](https://r-vellum.github.io/vellumplot/reference/plot_lint.md)
checks your colour contrast and text legibility (see below), but nothing
decides whether your *takeaway* is legible. What the ecosystem removes
is the boilerplate excuse: the mechanics are already in place, so the
remaining work is editorial. This article is the cross-package guide to
both halves.

The work is split across the three packages along the same seam as
everything else:

- **vellumplot** (this package) is the *author*. It generates the plot’s
  text alternative and hands it, with the title, to the scene.
- **vellum** is the *emitter*. It turns that title/description into an
  accessible SVG and a tagged PDF.
- **vellumwidget** is the *interactive layer*. It makes the widget
  keyboard- and screen-reader-navigable.

## Alt text: the text alternative

The single most important thing a chart needs is a **text alternative**,
a prose sentence or two describing what it shows (WCAG 1.1.1).
vellumplot writes one for every plot automatically, from the spec it
already has:

``` r

p <- vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = hp)

plot_alt(p)
#> [1] "A scatter plot. It plots mpg (vertical axis) against wt (horizontal axis), where colour shows hp. Based on 32 observations."
```

The generated description names the chart type, what is mapped to each
axis and to colour/size, the number of observations, and any faceting.
It is a *sensible default*, not a substitute for editorial judgement.
The auto text says *what* is plotted, not *what it means*. When you know
the takeaway, write it:

``` r

p <- p |>
  labs(
    title = "Heavier cars use more fuel",
    alt = paste(
      "Scatter plot of fuel economy against weight for 32 cars.",
      "Fuel economy falls roughly linearly as weight rises, from about",
      "34 mpg at 1.5 tons to about 10 mpg at 5 tons."
    )
  )

plot_alt(p)
#> [1] "Scatter plot of fuel economy against weight for 32 cars. Fuel economy falls roughly linearly as weight rises, from about 34 mpg at 1.5 tons to about 10 mpg at 5 tons."
```

`labs(alt =)` always wins over the automatic text.
[`plot_alt()`](https://r-vellum.github.io/vellumplot/reference/plot_alt.md)
returns whichever applies, so you can inspect exactly what assistive
technology will receive.

Rich labels are read as text. An
[`md()`](https://r-vellum.github.io/vellumplot/reference/md.md) title
becomes the accessible name as plain words, without the markup, and an
[`md()`](https://r-vellum.github.io/vellumplot/reference/md.md) legend
title appears the same way in the generated description. A
[`tex()`](https://r-vellum.github.io/vellumplot/reference/tex.md) or
[`plotmath()`](https://r-vellum.github.io/vellumplot/reference/tex.md)
label contributes its source (`\alpha`), which a screen reader can spell
out. Here the legend title reaches the description as “Power (hp)”:

``` r

vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = hp) |>
  labs(title = md("Heavier cars use **more** fuel"), color = md("Power (*hp*)")) |>
  plot_alt()
#> [1] "A scatter plot. It plots mpg (vertical axis) against wt (horizontal axis), where colour shows Power (hp). Based on 32 observations."
```

## What the accessible SVG emits

At the compile seam the plot **title** becomes the scene’s accessible
*name* and
[`plot_alt()`](https://r-vellum.github.io/vellumplot/reference/plot_alt.md)
becomes its *description*. vellum emits these as the reliable
screen-reader pattern: `role="img"` with `<title>` and `<desc>`
referenced by `aria-labelledby`:

``` r

f <- tempfile(fileext = ".svg")
render_plot(p, f)

svg <- paste(readLines(f), collapse = "\n")
# the opening <svg> tag plus its <title>/<desc>
regmatches(svg, regexpr("<svg[^>]*>.*?</desc>", svg, perl = TRUE))
#> [1] "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"576\" height=\"384\" viewBox=\"0 0 576 384\" role=\"img\" aria-labelledby=\"vl28a17ff4-t vl28a17ff4-d\"><title id=\"vl28a17ff4-t\">Heavier cars use more fuel</title><desc id=\"vl28a17ff4-d\">Scatter plot of fuel economy against weight for 32 cars. Fuel economy falls roughly linearly as weight rises, from about 34 mpg at 1.5 tons to about 10 mpg at 5 tons.</desc>"
```

A screen reader announces the title as the image’s name and the
description on request. This happens for every compiled plot; you never
have to remember to turn it on. (A plot with no title still carries the
auto-generated description, so it is never a mute image.)

## Accessible PDF

The same title/description drive a **tagged PDF** (the basis of PDF/UA)
when you export to `.pdf`. The chart becomes a `Figure` in the
document’s structure tree, carrying the description as its `Alt` text,
so a PDF reader can announce it:

``` r

render_plot(p, "fuel.pdf") # a tagged PDF: /StructTreeRoot + a Figure with Alt
```

Tagging is automatic and additive. A plot with no title/description
exports as an ordinary, untagged PDF exactly as before. (Strict PDF/UA-1
*validation* is a planned follow-up; the tag tree and `Alt` ship today.)

The chart is a **single** `Figure` carrying the one description — the
individual marks are its visual content, tagged as *artifacts* rather
than each becoming its own announced figure. That is deliberate: a
screen reader should hear the plot’s text alternative once, not read out
every line, point, and label (still less the internal identifiers a mark
carries for provenance and interactivity). Gridlines and other furniture
are artifacts for the same reason.

## Colour, contrast, and legibility

Alt text and tags make a plot *perceivable to assistive technology*. A
separate question is whether the picture itself is legible — text large
enough to read, contrast high enough to see, and information that does
not vanish for a colour-blind viewer. Three tools form a loop: **see**
the problem, **flag** it, **fix** it.

### See it: `render_plot(cvd = )`

About 1 in 12 men has some form of colour-vision deficiency, most
commonly red–green. `render_plot(cvd = )` renders a `.png` through a
simulation of how a palette reads for such a viewer — `"protanopia"`,
`"deuteranopia"`, `"tritanopia"`, or `"achromatopsia"` — so you can see
a failing palette instead of guessing:

``` r

p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))

render_plot(p, "normal.png")
render_plot(p, "deuteranopia.png", cvd = "deuteranopia") # red-green preview
```

Simulation is raster-only (it is a pixel operation), so it is ignored
for `.svg`/`.pdf`.

### Flag it: `plot_lint()`

[`plot_lint()`](https://r-vellum.github.io/vellumplot/reference/plot_lint.md)
compiles the plot and reports the legibility problems a green test suite
hides: text below a readable size, contrast under the WCAG threshold,
two palette colours a colour-blind reader cannot tell apart, labels that
overlap or fall off the panel (all judged in real device pixels by the
engine), plus grammar-level mistakes such as an encoding with a single
level or a legend too long to read.

``` r

p_bad <- vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = factor(rep("all cars", nrow(mtcars)))) |>
  theme(axis.text = element_text(size = 4))

plot_lint(p_bad)
#> 9 lint findings (8 warnings):
#> ✖ [tiny_text] text: 5.3 px tall - below the 7 px legibility floor
#> ✖ [tiny_text] text: 5.3 px tall - below the 7 px legibility floor
#> ✖ [tiny_text] text: 5.3 px tall - below the 7 px legibility floor
#> ✖ [tiny_text] text: 5.3 px tall - below the 7 px legibility floor
#> ✖ [tiny_text] text: 5.3 px tall - below the 7 px legibility floor
#> ✖ [tiny_text] text: 5.3 px tall - below the 7 px legibility floor
#> ✖ [tiny_text] text: 5.3 px tall - below the 7 px legibility floor
#> ✖ [tiny_text] text: 5.3 px tall - below the 7 px legibility floor
#> ℹ [single_level_scale] scale:color: The color scale has a single level (all
#>   cars): the encoding conveys nothing and its legend is redundant.
```

A well-made plot lints clean:

``` r

plot_lint(vplot(mtcars) |> mark_point(x = wt, y = mpg))
#> ✔ No lint findings.
```

Each finding is a row: `rule`, `severity`, `node`, `message`, and the
device-px box the finding refers to. `min_text_px` and `min_contrast`
set the thresholds, and every other argument of
[`vellum::vl_lint()`](https://r-vellum.github.io/vellum/reference/vl_lint.html)
comes through too — `exclude` to accept a finding you have already
judged, `cvd` to choose which colour-vision deficiency to check, `rules`
to run one rule on its own.

Because the findings carry their boxes, the report can be drawn onto the
plot instead of read:

``` r

scene <- vellum::as_vellum_scene(p_bad)
vellum::display(vellum::vl_lint_overlay(scene, plot_lint(p_bad)))
```

![The plot above with boxes drawn around each linted
element.](accessibility_files/figure-html/unnamed-chunk-10-1.png)

And it can gate a test suite, which is the point of flagging things at
all:

``` r

test_that("the figure is legible", {
  vellum::vl_lint_assert(my_plot())
})
```

The grammar rules are not a separate mechanism. vellumplot registers
them in the engine’s own rule registry, so
[`vellum::vl_lint_rules()`](https://r-vellum.github.io/vellum/reference/vl_lint_rule.html)
lists them, `rules =` selects them, and a plain
[`vellum::vl_lint()`](https://r-vellum.github.io/vellum/reference/vl_lint.html)
of a compiled plot reports the encoding problems alongside the geometric
ones:

``` r

subset(vellum::vl_lint_rules(), tags == "grammar", c("rule", "description"))
#>                    rule
#> 14      legend_overflow
#> 19   single_level_scale
#> 23 undeclared_selection
#>                                                    description
#> 14 A discrete encoding has more levels than a legend can show.
#> 19   A discrete encoding has one level, so it encodes nothing.
#> 23  An interaction uses a selection the plot declares nowhere.
```

### Fix it: a redundant, non-colour encoding

The robust fix for a colour encoding that fails under CVD or in
greyscale is to carry the same information a second way. Map the
`pattern` aesthetic alongside `fill`, and reach for
[`pattern_hatch()`](https://r-vellum.github.io/vellumplot/reference/pattern_hatch.md)
— a crisp **vector** hatch that stays sharp in PDF and survives being
printed in black and white (unlike the raster tile patterns):

``` r

d <- data.frame(grp = c("A", "B", "C"), n = c(8, 5, 11))

vplot(d) |>
  mark_bar(x = grp, y = n, fill = grp, pattern = grp) |>
  scale_pattern(values = list(
    pattern_hatch(angle = 0),
    pattern_hatch(angle = 45),
    pattern_hatch(angle = 90)
  ))
```

![](data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIxMDAlIiBoZWlnaHQ9IjEwMCUiIHN0eWxlPSJ3aWR0aDoxMDAlIiB2aWV3Ym94PSIwIDAgNTc2IDM4NCIgcm9sZT0iaW1nIiBhcmlhLWxhYmVsbGVkYnk9InZsNzRkNzliMmUtZCI+PGRlc2MgaWQ9InZsNzRkNzliMmUtZCI+QSBiYXIgY2hhcnQuIEl0IHBsb3RzIG4gKHZlcnRpY2FsIGF4aXMpIGFnYWluc3QgZ3JwIChob3Jpem9udGFsIGF4aXMpLCB3aGVyZSBjb2xvdXIgc2hvd3MgZ3JwLiBCYXNlZCBvbiAzIG9ic2VydmF0aW9ucy48L2Rlc2M+PGRlZnM+PGNsaXBwYXRoIGlkPSJ2bDc0ZDc5YjJlLWMwIiBjbGlwcGF0aHVuaXRzPSJ1c2VyU3BhY2VPblVzZSI+PHBhdGggZD0iTTgwLjc4OTM2NzY3NTc4MTI1IDIwLjc4NzQwMTE5OTM0MDgyIEw1MDUuMjYyNzkyODcyNjMxNiAyMC43ODc0MDExOTkzNDA4MiBMNTA1LjI2Mjc5Mjg3MjYzMTYgMzE1LjkxODk2Mjg3OTEzMDg1IEw4MC43ODkzNjc2NzU3ODEyNSAzMTUuOTE4OTYyODc5MTMwODUgWiIgLz48L2NsaXBwYXRoPjwvZGVmcz48cmVjdCB3aWR0aD0iNTc2IiBoZWlnaHQ9IjM4NCIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIxIiAvPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJwbG90Ij48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGxvdC1iYWNrZ3JvdW5kIj48ZyByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik0wIDAgTDU3NiAwIEw1NzYgMzg0IEwwIDM4NCBaIiBmaWxsPSIjZmZmZmZmIiAvPjwvZz48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9InBhbmVsLWFyZWEiPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJwYW5lbC0xLTEiIGNsaXAtcGF0aD0idXJsKCN2bDc0ZDc5YjJlLWMwKSI+PGcgZGF0YS12ZWxsdW0tcGFuPSJwYW5lbC0xLTEiPjxwYXRoIGQ9Ik04MC43OSAyMC43OSBMNTA1LjI2IDIwLjc5IEw1MDUuMjYgMzE1LjkyIEw4MC43OSAzMTUuOTIgWiIgZmlsbD0iI2ViZWJlYiIgLz48ZyByb2xlPSJncmlkIj48cGF0aCBkPSJNODAuNzkgMzMyLjk5IEw1MDUuMjYgMzMyLjk5IE04MC43OSAyNzIuMDIgTDUwNS4yNiAyNzIuMDIgTTgwLjc5IDIxMS4wNCBMNTA1LjI2IDIxMS4wNCBNODAuNzkgMTUwLjA2IEw1MDUuMjYgMTUwLjA2IE04MC43OSA4OS4wOCBMNTA1LjI2IDg5LjA4IE04MC43OSAyOC4xIEw1MDUuMjYgMjguMSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjAuNSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyByb2xlPSJncmlkIj48cGF0aCBkPSJNMTUxLjUzIDMxNS45MiBMMTUxLjUzIDIwLjc5IE0yOTMuMDMgMzE1LjkyIEwyOTMuMDMgMjAuNzkgTTQzNC41MiAzMTUuOTIgTDQzNC41MiAyMC43OSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgcm9sZT0iZ3JpZCI+PHBhdGggZD0iTTgwLjc5IDMwMi41IEw1MDUuMjYgMzAyLjUgTTgwLjc5IDI0MS41MyBMNTA1LjI2IDI0MS41MyBNODAuNzkgMTgwLjU1IEw1MDUuMjYgMTgwLjU1IE04MC43OSAxMTkuNTcgTDUwNS4yNiAxMTkuNTcgTTgwLjc5IDU4LjU5IEw1MDUuMjYgNTguNTkiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZmZmZiIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWJhci1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNODcuODYgMTA3LjM4IEwyMTUuMjEgMTA3LjM4IEwyMTUuMjEgMzAyLjUgTDg3Ljg2IDMwMi41IFoiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMCIgLz48cGF0aCBkPSJNODcuODYgMTA4Ljc5IEwyMTUuMjEgMTA4Ljc5IE04Ny44NiAxMTIuNzkgTDIxNS4yMSAxMTIuNzkgTTg3Ljg2IDExNi43OSBMMjE1LjIxIDExNi43OSBNODcuODYgMTIwLjc5IEwyMTUuMjEgMTIwLjc5IE04Ny44NiAxMjQuNzkgTDIxNS4yMSAxMjQuNzkgTTg3Ljg2IDEyOC43OSBMMjE1LjIxIDEyOC43OSBNODcuODYgMTMyLjc5IEwyMTUuMjEgMTMyLjc5IE04Ny44NiAxMzYuNzkgTDIxNS4yMSAxMzYuNzkgTTg3Ljg2IDE0MC43OSBMMjE1LjIxIDE0MC43OSBNODcuODYgMTQ0Ljc5IEwyMTUuMjEgMTQ0Ljc5IE04Ny44NiAxNDguNzkgTDIxNS4yMSAxNDguNzkgTTg3Ljg2IDE1Mi43OSBMMjE1LjIxIDE1Mi43OSBNODcuODYgMTU2Ljc5IEwyMTUuMjEgMTU2Ljc5IE04Ny44NiAxNjAuNzkgTDIxNS4yMSAxNjAuNzkgTTg3Ljg2IDE2NC43OSBMMjE1LjIxIDE2NC43OSBNODcuODYgMTY4Ljc5IEwyMTUuMjEgMTY4Ljc5IE04Ny44NiAxNzIuNzkgTDIxNS4yMSAxNzIuNzkgTTg3Ljg2IDE3Ni43OSBMMjE1LjIxIDE3Ni43OSBNODcuODYgMTgwLjc5IEwyMTUuMjEgMTgwLjc5IE04Ny44NiAxODQuNzkgTDIxNS4yMSAxODQuNzkgTTg3Ljg2IDE4OC43OSBMMjE1LjIxIDE4OC43OSBNODcuODYgMTkyLjc5IEwyMTUuMjEgMTkyLjc5IE04Ny44NiAxOTYuNzkgTDIxNS4yMSAxOTYuNzkgTTg3Ljg2IDIwMC43OSBMMjE1LjIxIDIwMC43OSBNODcuODYgMjA0Ljc5IEwyMTUuMjEgMjA0Ljc5IE04Ny44NiAyMDguNzkgTDIxNS4yMSAyMDguNzkgTTg3Ljg2IDIxMi43OSBMMjE1LjIxIDIxMi43OSBNODcuODYgMjE2Ljc5IEwyMTUuMjEgMjE2Ljc5IE04Ny44NiAyMjAuNzkgTDIxNS4yMSAyMjAuNzkgTTg3Ljg2IDIyNC43OSBMMjE1LjIxIDIyNC43OSBNODcuODYgMjI4Ljc5IEwyMTUuMjEgMjI4Ljc5IE04Ny44NiAyMzIuNzkgTDIxNS4yMSAyMzIuNzkgTTg3Ljg2IDIzNi43OSBMMjE1LjIxIDIzNi43OSBNODcuODYgMjQwLjc5IEwyMTUuMjEgMjQwLjc5IE04Ny44NiAyNDQuNzkgTDIxNS4yMSAyNDQuNzkgTTg3Ljg2IDI0OC43OSBMMjE1LjIxIDI0OC43OSBNODcuODYgMjUyLjc5IEwyMTUuMjEgMjUyLjc5IE04Ny44NiAyNTYuNzkgTDIxNS4yMSAyNTYuNzkgTTg3Ljg2IDI2MC43OSBMMjE1LjIxIDI2MC43OSBNODcuODYgMjY0Ljc5IEwyMTUuMjEgMjY0Ljc5IE04Ny44NiAyNjguNzkgTDIxNS4yMSAyNjguNzkgTTg3Ljg2IDI3Mi43OSBMMjE1LjIxIDI3Mi43OSBNODcuODYgMjc2Ljc5IEwyMTUuMjEgMjc2Ljc5IE04Ny44NiAyODAuNzkgTDIxNS4yMSAyODAuNzkgTTg3Ljg2IDI4NC43OSBMMjE1LjIxIDI4NC43OSBNODcuODYgMjg4Ljc5IEwyMTUuMjEgMjg4Ljc5IE04Ny44NiAyOTIuNzkgTDIxNS4yMSAyOTIuNzkgTTg3Ljg2IDI5Ni43OSBMMjE1LjIxIDI5Ni43OSBNODcuODYgMzAwLjc5IEwyMTUuMjEgMzAwLjc5IiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWJhci1nMiIgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMjI5LjM2IDE4MC41NSBMMzU2LjcgMTgwLjU1IEwzNTYuNyAzMDIuNSBMMjI5LjM2IDMwMi41IFoiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMCIgLz48cGF0aCBkPSJNMjI5LjM2IDE4My4zNSBMMjMyLjE2IDE4MC41NSBNMjI5LjM2IDE4OS4wMSBMMjM3LjgxIDE4MC41NSBNMjI5LjM2IDE5NC42NiBMMjQzLjQ3IDE4MC41NSBNMjI5LjM2IDIwMC4zMiBMMjQ5LjEzIDE4MC41NSBNMjI5LjM2IDIwNS45OCBMMjU0Ljc4IDE4MC41NSBNMjI5LjM2IDIxMS42MyBMMjYwLjQ0IDE4MC41NSBNMjI5LjM2IDIxNy4yOSBMMjY2LjEgMTgwLjU1IE0yMjkuMzYgMjIyLjk1IEwyNzEuNzUgMTgwLjU1IE0yMjkuMzYgMjI4LjYgTDI3Ny40MSAxODAuNTUgTTIyOS4zNiAyMzQuMjYgTDI4My4wNyAxODAuNTUgTTIyOS4zNiAyMzkuOTIgTDI4OC43MiAxODAuNTUgTTIyOS4zNiAyNDUuNTcgTDI5NC4zOCAxODAuNTUgTTIyOS4zNiAyNTEuMjMgTDMwMC4wNCAxODAuNTUgTTIyOS4zNiAyNTYuODkgTDMwNS42OSAxODAuNTUgTTIyOS4zNiAyNjIuNTQgTDMxMS4zNSAxODAuNTUgTTIyOS4zNiAyNjguMiBMMzE3LjAxIDE4MC41NSBNMjI5LjM2IDI3My44NiBMMzIyLjY2IDE4MC41NSBNMjI5LjM2IDI3OS41MiBMMzI4LjMyIDE4MC41NSBNMjI5LjM2IDI4NS4xNyBMMzMzLjk4IDE4MC41NSBNMjI5LjM2IDI5MC44MyBMMzM5LjY0IDE4MC41NSBNMjI5LjM2IDI5Ni40OSBMMzQ1LjI5IDE4MC41NSBNMjI5LjM2IDMwMi4xNCBMMzUwLjk1IDE4MC41NSBNMjM0LjY1IDMwMi41IEwzNTYuNjEgMTgwLjU1IE0yNDAuMzEgMzAyLjUgTDM1Ni43IDE4Ni4xMSBNMjQ1Ljk2IDMwMi41IEwzNTYuNyAxOTEuNzcgTTI1MS42MiAzMDIuNSBMMzU2LjcgMTk3LjQzIE0yNTcuMjggMzAyLjUgTDM1Ni43IDIwMy4wOCBNMjYyLjkzIDMwMi41IEwzNTYuNyAyMDguNzQgTTI2OC41OSAzMDIuNSBMMzU2LjcgMjE0LjQgTTI3NC4yNSAzMDIuNSBMMzU2LjcgMjIwLjA2IE0yNzkuOTEgMzAyLjUgTDM1Ni43IDIyNS43MSBNMjg1LjU2IDMwMi41IEwzNTYuNyAyMzEuMzcgTTI5MS4yMiAzMDIuNSBMMzU2LjcgMjM3LjAzIE0yOTYuODggMzAyLjUgTDM1Ni43IDI0Mi42OCBNMzAyLjUzIDMwMi41IEwzNTYuNyAyNDguMzQgTTMwOC4xOSAzMDIuNSBMMzU2LjcgMjU0IE0zMTMuODUgMzAyLjUgTDM1Ni43IDI1OS42NSBNMzE5LjUgMzAyLjUgTDM1Ni43IDI2NS4zMSBNMzI1LjE2IDMwMi41IEwzNTYuNyAyNzAuOTcgTTMzMC44MiAzMDIuNSBMMzU2LjcgMjc2LjYyIE0zMzYuNDcgMzAyLjUgTDM1Ni43IDI4Mi4yOCBNMzQyLjEzIDMwMi41IEwzNTYuNyAyODcuOTQgTTM0Ny43OSAzMDIuNSBMMzU2LjcgMjkzLjU5IE0zNTMuNDQgMzAyLjUgTDM1Ni43IDI5OS4yNSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjMzMzMzMzIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJidXR0IiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1iYXItZzMiIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTM3MC44NSAzNC4yIEw0OTguMTkgMzQuMiBMNDk4LjE5IDMwMi41IEwzNzAuODUgMzAyLjUgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwIiAvPjxwYXRoIGQ9Ik0zNzIuNzkgMzAyLjUgTDM3Mi43OSAzNC4yIE0zNzYuNzkgMzAyLjUgTDM3Ni43OSAzNC4yIE0zODAuNzkgMzAyLjUgTDM4MC43OSAzNC4yIE0zODQuNzkgMzAyLjUgTDM4NC43OSAzNC4yIE0zODguNzkgMzAyLjUgTDM4OC43OSAzNC4yIE0zOTIuNzkgMzAyLjUgTDM5Mi43OSAzNC4yIE0zOTYuNzkgMzAyLjUgTDM5Ni43OSAzNC4yIE00MDAuNzkgMzAyLjUgTDQwMC43OSAzNC4yIE00MDQuNzkgMzAyLjUgTDQwNC43OSAzNC4yIE00MDguNzkgMzAyLjUgTDQwOC43OSAzNC4yIE00MTIuNzkgMzAyLjUgTDQxMi43OSAzNC4yIE00MTYuNzkgMzAyLjUgTDQxNi43OSAzNC4yIE00MjAuNzkgMzAyLjUgTDQyMC43OSAzNC4yIE00MjQuNzkgMzAyLjUgTDQyNC43OSAzNC4yIE00MjguNzkgMzAyLjUgTDQyOC43OSAzNC4yIE00MzIuNzkgMzAyLjUgTDQzMi43OSAzNC4yIE00MzYuNzkgMzAyLjUgTDQzNi43OSAzNC4yIE00NDAuNzkgMzAyLjUgTDQ0MC43OSAzNC4yIE00NDQuNzkgMzAyLjUgTDQ0NC43OSAzNC4yIE00NDguNzkgMzAyLjUgTDQ0OC43OSAzNC4yIE00NTIuNzkgMzAyLjUgTDQ1Mi43OSAzNC4yIE00NTYuNzkgMzAyLjUgTDQ1Ni43OSAzNC4yIE00NjAuNzkgMzAyLjUgTDQ2MC43OSAzNC4yIE00NjQuNzkgMzAyLjUgTDQ2NC43OSAzNC4yIE00NjguNzkgMzAyLjUgTDQ2OC43OSAzNC4yIE00NzIuNzkgMzAyLjUgTDQ3Mi43OSAzNC4yIE00NzYuNzkgMzAyLjUgTDQ3Ni43OSAzNC4yIE00ODAuNzkgMzAyLjUgTDQ4MC43OSAzNC4yIE00ODQuNzkgMzAyLjUgTDQ4NC43OSAzNC4yIE00ODguNzkgMzAyLjUgTDQ4OC43OSAzNC4yIE00OTIuNzkgMzAyLjUgTDQ5Mi43OSAzNC4yIE00OTYuNzkgMzAyLjUgTDQ5Ni43OSAzNC4yIiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjwvZz48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMteS0xIj48ZyByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik04MC43OSAzMDIuNSBMNzUuMTIgMzAyLjUgTTgwLjc5IDI0MS41MyBMNzUuMTIgMjQxLjUzIE04MC43OSAxODAuNTUgTDc1LjEyIDE4MC41NSBNODAuNzkgMTE5LjU3IEw3NS4xMiAxMTkuNTcgTTgwLjc5IDU4LjU5IEw3NS4xMiA1OC41OSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjMzMzMzMzIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJidXR0IiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48dGV4dCB4PSIyOS4zMzMxNjkyOTEzMzg1ODUiIHk9IjI4MS43MTY0OTA2OTQzNDUiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNDMuMTQxMjQgMjAuNzg3NDAxKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0ic2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjAuMDwvdGV4dD48dGV4dCB4PSIyOS4zMzMxNjkyOTEzMzg1ODUiIHk9IjIyMC43Mzg4OTUzMDU5NTg3IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDQzLjE0MTI0IDIwLjc4NzQwMSkiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9InNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJlbmQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj4yLjU8L3RleHQ+PHRleHQgeD0iMjkuMzMzMTY5MjkxMzM4NTg1IiB5PSIxNTkuNzYxMjk5OTE3NTcyMyIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA0My4xNDEyNCAyMC43ODc0MDEpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSJzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0iZW5kIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+NS4wPC90ZXh0Pjx0ZXh0IHg9IjI5LjMzMzE2OTI5MTMzODU4NSIgeT0iOTguNzgzNzA0NTI5MTg1OTEiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNDMuMTQxMjQgMjAuNzg3NDAxKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0ic2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjcuNTwvdGV4dD48dGV4dCB4PSIyOS4zMzMxNjkyOTEzMzg1ODUiIHk9IjM3LjgwNjEwOTE0MDc5OTU1IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDQzLjE0MTI0IDIwLjc4NzQwMSkiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9InNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJlbmQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj4xMC4wPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0iYXhpcy14LTMiPjxnIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTE1MS41MyAzMTUuOTIgTDE1MS41MyAzMjEuNTkgTTI5My4wMyAzMTUuOTIgTDI5My4wMyAzMjEuNTkgTTQzNC41MiAzMTUuOTIgTDQzNC41MiAzMjEuNTkiIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzMzMzMzMyIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0iYnV0dCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PHRleHQgeD0iNzAuNzQ1NTcwODY2MTQxNzIiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgODAuNzg5MzcgMzE1LjkxODk4KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0ic2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPkE8L3RleHQ+PHRleHQgeD0iMjEyLjIzNjcxMjU5ODQyNTE5IiB5PSI4LjMxNDk2MDYyOTkyMTI2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDgwLjc4OTM3IDMxNS45MTg5OCkiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9InNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJ0ZXh0LWJlZm9yZS1lZGdlIj5CPC90ZXh0Pjx0ZXh0IHg9IjM1My43Mjc4NTQzMzA3MDg3IiB5PSI4LjMxNDk2MDYyOTkyMTI2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDgwLjc4OTM3IDMxNS45MTg5OCkiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9InNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJ0ZXh0LWJlZm9yZS1lZGdlIj5DPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0iYXhpcy10aXRsZS15Ij48dGV4dCB4PSIxMS4xNzY5MTkyOTEzMzg1ODIiIHk9IjE0Ny41NjU3ODA4Mzk4OTUiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjAuNzg3NDAxIDIwLjc4NzQwMSkgcm90YXRlKC05MCAxMS4xNzY5MTkyOTEzMzg1ODIgMTQ3LjU2NTc4MDgzOTg5NSkiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9InNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+bjwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMtdGl0bGUteCI+PHRleHQgeD0iMjEyLjIzNjcxMjU5ODQyNTE5IiB5PSIxMS4xNzY5MTkyOTEzMzg1NzgiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgODAuNzg5MzcgMzQwLjg1ODc2KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0ic2Fucy1zZXJpZiIgZm9udC1zaXplPSIxNC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5ncnA8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJsZWdlbmQiPjx0ZXh0IHg9IjAiIHk9IjEyLjAzMzc1OTg0MjUxOTY4NCIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1MTIuODIxOSAxMDQuMTAxMjIpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSJzYW5zLXNlcmlmIiBmb250LXNpemU9IjEzLjMzMzMzMzMzMzMzMzMzNCIgdGV4dC1hbmNob3I9InN0YXJ0IiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+Z3JwPC90ZXh0PjxwYXRoIGQ9Ik01MTguNDkgMTI2LjggTDUzMy42MSAxMjYuOCBMNTMzLjYxIDE0MS45MiBMNTE4LjQ5IDE0MS45MiBaIiBmaWxsPSIjMmY0ODU4IiAvPjx0ZXh0IHg9IjAiIHk9IjEwLjIwNDcyNDQwOTQ0ODgyIiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDUzOS4yNzg1NiAxMjQuMTU3NDg2KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0ic2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9InN0YXJ0IiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+QTwvdGV4dD48cGF0aCBkPSJNNTE4LjQ5IDE0Ny4yMSBMNTMzLjYxIDE0Ny4yMSBMNTMzLjYxIDE2Mi4zMyBMNTE4LjQ5IDE2Mi4zMyBaIiBmaWxsPSIjMDA3MmIyIiAvPjx0ZXh0IHg9IjAiIHk9IjEwLjIwNDcyNDQwOTQ0ODgxOSIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1MzkuMjc4NTYgMTQ0LjU2NjkzKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0ic2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9InN0YXJ0IiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+QjwvdGV4dD48cGF0aCBkPSJNNTE4LjQ5IDE2Ny42MiBMNTMzLjYxIDE2Ny42MiBMNTMzLjYxIDE4Mi43NCBMNTE4LjQ5IDE4Mi43NCBaIiBmaWxsPSIjMDA5ZTczIiAvPjx0ZXh0IHg9IjAiIHk9IjEwLjIwNDcyNDQwOTQ0ODgyMiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1MzkuMjc4NTYgMTY0Ljk3NjM4KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0ic2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9InN0YXJ0IiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+QzwvdGV4dD48dGV4dCB4PSIwIiB5PSIxMi4wMzM3NTk4NDI1MTk2ODQiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTEyLjgyMTkgMTk4LjYxNDE4KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0ic2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMy4zMzMzMzMzMzMzMzMzMzQiIHRleHQtYW5jaG9yPSJzdGFydCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPmdycDwvdGV4dD48cGF0aCBkPSJNNTE0LjY3IDIyMC4xIEw1MzcuNDMgMjIwLjEgTDUzNy40MyAyMzcuNjUgTDUxNC42NyAyMzcuNjUgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwIiAvPjxwYXRoIGQ9Ik01MTQuNjcgMjIyLjY3IEw1MzcuNDMgMjIyLjY3IE01MTQuNjcgMjI2LjY3IEw1MzcuNDMgMjI2LjY3IE01MTQuNjcgMjMwLjY3IEw1MzcuNDMgMjMwLjY3IE01MTQuNjcgMjM0LjY3IEw1MzcuNDMgMjM0LjY3IiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PHBhdGggZD0iTTUxNC42NyAyMjAuMSBMNTM3LjQzIDIyMC4xIEw1MzcuNDMgMjM3LjY1IEw1MTQuNjcgMjM3LjY1IFoiIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzhjOGM4YyIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PHRleHQgeD0iMCIgeT0iMTAuMjA0NzI0NDA5NDQ4ODIiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTM5LjI3ODU2IDIxOC42NzA0NCkiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9InNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJzdGFydCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPkE8L3RleHQ+PHBhdGggZD0iTTUxNC42NyAyNDAuNTEgTDUzNy40MyAyNDAuNTEgTDUzNy40MyAyNTguMDYgTDUxNC42NyAyNTguMDYgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwIiAvPjxwYXRoIGQ9Ik01MTQuNjcgMjQyLjg4IEw1MTcuMDUgMjQwLjUxIE01MTQuNjcgMjQ4LjU0IEw1MjIuNzEgMjQwLjUxIE01MTQuNjcgMjU0LjIgTDUyOC4zNiAyNDAuNTEgTTUxNi40NyAyNTguMDYgTDUzNC4wMiAyNDAuNTEgTTUyMi4xMyAyNTguMDYgTDUzNy40MyAyNDIuNzYgTTUyNy43OCAyNTguMDYgTDUzNy40MyAyNDguNDIgTTUzMy40NCAyNTguMDYgTDUzNy40MyAyNTQuMDciIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzMzMzMzMyIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0iYnV0dCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48cGF0aCBkPSJNNTE0LjY3IDI0MC41MSBMNTM3LjQzIDI0MC41MSBMNTM3LjQzIDI1OC4wNiBMNTE0LjY3IDI1OC4wNiBaIiBmaWxsPSJub25lIiBzdHJva2U9IiM4YzhjOGMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjx0ZXh0IHg9IjAiIHk9IjEwLjIwNDcyNDQwOTQ0ODgxOSIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1MzkuMjc4NTYgMjM5LjA3OTkpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSJzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ic3RhcnQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5CPC90ZXh0PjxwYXRoIGQ9Ik01MTQuNjcgMjYwLjkyIEw1MzcuNDMgMjYwLjkyIEw1MzcuNDMgMjc4LjQ3IEw1MTQuNjcgMjc4LjQ3IFoiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMCIgLz48cGF0aCBkPSJNNTE2LjgyIDI3OC40NyBMNTE2LjgyIDI2MC45MiBNNTIwLjgyIDI3OC40NyBMNTIwLjgyIDI2MC45MiBNNTI0LjgyIDI3OC40NyBMNTI0LjgyIDI2MC45MiBNNTI4LjgyIDI3OC40NyBMNTI4LjgyIDI2MC45MiBNNTMyLjgyIDI3OC40NyBMNTMyLjgyIDI2MC45MiBNNTM2LjgyIDI3OC40NyBMNTM2LjgyIDI2MC45MiIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjMzMzMzMzIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJidXR0IiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjxwYXRoIGQ9Ik01MTQuNjcgMjYwLjkyIEw1MzcuNDMgMjYwLjkyIEw1MzcuNDMgMjc4LjQ3IEw1MTQuNjcgMjc4LjQ3IFoiIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzhjOGM4YyIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PHRleHQgeD0iMCIgeT0iMTAuMjA0NzI0NDA5NDQ4ODIyIiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDUzOS4yNzg1NiAyNTkuNDg5MzUpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSJzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ic3RhcnQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5DPC90ZXh0PjwvZz48L2c+PC9nPjwvc3ZnPg==)

Now each bar is distinguished by hatch *and* colour: the plot survives
the CVD preview above, and
[`plot_lint()`](https://r-vellum.github.io/vellumplot/reference/plot_lint.md)’s
contrast rule has less to complain about.

## The interactive widget

A static image with alt text is enough for a picture, but an
*interactive* chart must also be operable and explorable without a
mouse. `vellumwidget::as_widget()` (accessibility on by default,
`a11y = TRUE`) makes the widget a first-class interactive chart:

``` r

library(vellumwidget)

vplot(mtcars) |>
  mark_point(x = wt, y = mpg, tooltip = rownames(mtcars), data_id = rownames(mtcars)) |>
  labs(title = "Fuel economy", alt = "Fuel economy against weight for 32 cars.") |>
  as_widget()
```

That widget:

- announces itself as an **interactive chart**
  (`role="graphics-document"`), labelled from the title/description
  vellumplot already emitted (or an explicit `as_widget(alt =)`);
- makes **every mark focusable**. Tab into the chart, then use the
  **arrow keys** to move between marks; each is a `graphics-symbol`
  labelled with its tooltip. **Enter** or **Space** selects the focused
  mark; **Escape** leaves traversal mode;
- announces the focused and selected mark through a polite
  **`aria-live`** region, so a screen-reader user hears what they land
  on;
- ships a visually-hidden **data table** listing every mark, so the
  underlying data is available even without traversing the chart.

Setting `a11y = FALSE` restores the previous behaviour exactly, but
there is rarely a reason to.

## Authoring checklist

- **Give plots a `title`.** It becomes the accessible name.
- **Write a real `alt`** when the automatic one misses the point: say
  what the chart *shows*, not only what it plots. Inspect it with
  [`plot_alt()`](https://r-vellum.github.io/vellumplot/reference/plot_alt.md).
- **Set `tooltip` / `data_id`** on interactive marks: the tooltip is
  what a screen-reader user hears when focusing a mark, and appears in
  the data table.
- **Don’t rely on colour alone.** Pair a colour encoding with a
  redundant non-colour one — `shape`, or a `pattern` mapped through
  [`scale_pattern()`](https://r-vellum.github.io/vellumplot/reference/scale_pattern.md)
  with
  [`pattern_hatch()`](https://r-vellum.github.io/vellumplot/reference/pattern_hatch.md)
  — or label the extremes, so the chart is legible without colour
  perception. Preview it with `render_plot(cvd = )`.
- **Lint before you ship.** Run
  [`plot_lint()`](https://r-vellum.github.io/vellumplot/reference/plot_lint.md)
  to catch tiny text, low contrast, overlaps and dead encodings while
  they are still cheap to fix.

## See also

- vellum’s *The scene contract* vignette: the SVG/PDF a11y attributes
  and the additivity invariant, from the emitter’s side.
- vellumwidget’s interactivity article: the widget’s full keyboard and
  screen-reader model.
