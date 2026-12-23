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
#> [1] "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"576\" height=\"384\" viewBox=\"0 0 576 384\" role=\"img\" aria-labelledby=\"vl4e77a9ac-t vl4e77a9ac-d\"><title id=\"vl4e77a9ac-t\">Heavier cars use more fuel</title><desc id=\"vl4e77a9ac-d\">Scatter plot of fuel economy against weight for 32 cars. Fuel economy falls roughly linearly as weight rises, from about 34 mpg at 1.5 tons to about 10 mpg at 5 tons.</desc>"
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
#> 11 lint findings (10 warnings):
#> ✖ [tiny_text] text: 5.3 px tall - below the 7 px legibility floor
#> ✖ [tiny_text] text: 5.3 px tall - below the 7 px legibility floor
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

![](data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIxMDAlIiBoZWlnaHQ9IjEwMCUiIHN0eWxlPSJ3aWR0aDoxMDAlIiB2aWV3Ym94PSIwIDAgNTc2IDM4NCIgcm9sZT0iaW1nIiBhcmlhLWxhYmVsbGVkYnk9InZwLXVubmFtZWQtY2h1bmstMTMtMS1kIj48ZGVzYyBpZD0idnAtdW5uYW1lZC1jaHVuay0xMy0xLWQiPkEgYmFyIGNoYXJ0LiBJdCBwbG90cyBuICh2ZXJ0aWNhbCBheGlzKSBhZ2FpbnN0IGdycCAoaG9yaXpvbnRhbCBheGlzKSwgd2hlcmUgY29sb3VyIHNob3dzIGdycC4gQmFzZWQgb24gMyBvYnNlcnZhdGlvbnMuPC9kZXNjPjxkZWZzPjxjbGlwcGF0aCBpZD0idnAtdW5uYW1lZC1jaHVuay0xMy0xLWMwIiBjbGlwcGF0aHVuaXRzPSJ1c2VyU3BhY2VPblVzZSI+PHBhdGggZD0iTTYxLjcyNjg2NzY3NTc4MTI1IDIwLjc4NzQwMTE5OTM0MDgyIEw1MDUuMjYyNzkyODcyNjMxNiAyMC43ODc0MDExOTkzNDA4MiBMNTA1LjI2Mjc5Mjg3MjYzMTYgMzE1LjkxODk2Mjg3OTEzMDg1IEw2MS43MjY4Njc2NzU3ODEyNSAzMTUuOTE4OTYyODc5MTMwODUgWiIgLz48L2NsaXBwYXRoPjwvZGVmcz48cmVjdCB3aWR0aD0iNTc2IiBoZWlnaHQ9IjM4NCIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIxIiAvPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJwbG90Ij48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGxvdC1iYWNrZ3JvdW5kIj48ZyByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik0wIDAgTDU3NiAwIEw1NzYgMzg0IEwwIDM4NCBaIiBmaWxsPSIjZmZmZmZmIiAvPjwvZz48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9InBhbmVsLWFyZWEiPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJwYW5lbC0xLTEiIGNsaXAtcGF0aD0idXJsKCN2cC11bm5hbWVkLWNodW5rLTEzLTEtYzApIj48ZyBkYXRhLXZlbGx1bS1wYW49InBhbmVsLTEtMSI+PHBhdGggZD0iTTYxLjczIDIwLjc5IEw1MDUuMjYgMjAuNzkgTDUwNS4yNiAzMTUuOTIgTDYxLjczIDMxNS45MiBaIiBmaWxsPSIjZWJlYmViIiAvPjxnIHJvbGU9ImdyaWQiPjxwYXRoIGQ9Ik02MS43MyAyNjUuOTIgTDUwNS4yNiAyNjUuOTIgTTYxLjczIDE5Mi43NCBMNTA1LjI2IDE5Mi43NCBNNjEuNzMgMTE5LjU3IEw1MDUuMjYgMTE5LjU3IE02MS43MyA0Ni40IEw1MDUuMjYgNDYuNCIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjAuNSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyByb2xlPSJncmlkIj48cGF0aCBkPSJNMTM1LjY1IDMxNS45MiBMMTM1LjY1IDIwLjc5IE0yODMuNDkgMzE1LjkyIEwyODMuNDkgMjAuNzkgTTQzMS4zNCAzMTUuOTIgTDQzMS4zNCAyMC43OSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgcm9sZT0iZ3JpZCI+PHBhdGggZD0iTTYxLjczIDMwMi41IEw1MDUuMjYgMzAyLjUgTTYxLjczIDIyOS4zMyBMNTA1LjI2IDIyOS4zMyBNNjEuNzMgMTU2LjE2IEw1MDUuMjYgMTU2LjE2IE02MS43MyA4Mi45OCBMNTA1LjI2IDgyLjk4IiBmaWxsPSJub25lIiBzdHJva2U9IiNmZmZmZmYiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1iYXItZzEiIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTY5LjEyIDEwNy4zOCBMMjAyLjE4IDEwNy4zOCBMMjAyLjE4IDMwMi41IEw2OS4xMiAzMDIuNSBaIiBmaWxsPSIjZmZmZmZmIiBmaWxsLW9wYWNpdHk9IjAiIC8+PHBhdGggZD0iTTY5LjEyIDEwOC43OSBMMjAyLjE4IDEwOC43OSBNNjkuMTIgMTEyLjc5IEwyMDIuMTggMTEyLjc5IE02OS4xMiAxMTYuNzkgTDIwMi4xOCAxMTYuNzkgTTY5LjEyIDEyMC43OSBMMjAyLjE4IDEyMC43OSBNNjkuMTIgMTI0Ljc5IEwyMDIuMTggMTI0Ljc5IE02OS4xMiAxMjguNzkgTDIwMi4xOCAxMjguNzkgTTY5LjEyIDEzMi43OSBMMjAyLjE4IDEzMi43OSBNNjkuMTIgMTM2Ljc5IEwyMDIuMTggMTM2Ljc5IE02OS4xMiAxNDAuNzkgTDIwMi4xOCAxNDAuNzkgTTY5LjEyIDE0NC43OSBMMjAyLjE4IDE0NC43OSBNNjkuMTIgMTQ4Ljc5IEwyMDIuMTggMTQ4Ljc5IE02OS4xMiAxNTIuNzkgTDIwMi4xOCAxNTIuNzkgTTY5LjEyIDE1Ni43OSBMMjAyLjE4IDE1Ni43OSBNNjkuMTIgMTYwLjc5IEwyMDIuMTggMTYwLjc5IE02OS4xMiAxNjQuNzkgTDIwMi4xOCAxNjQuNzkgTTY5LjEyIDE2OC43OSBMMjAyLjE4IDE2OC43OSBNNjkuMTIgMTcyLjc5IEwyMDIuMTggMTcyLjc5IE02OS4xMiAxNzYuNzkgTDIwMi4xOCAxNzYuNzkgTTY5LjEyIDE4MC43OSBMMjAyLjE4IDE4MC43OSBNNjkuMTIgMTg0Ljc5IEwyMDIuMTggMTg0Ljc5IE02OS4xMiAxODguNzkgTDIwMi4xOCAxODguNzkgTTY5LjEyIDE5Mi43OSBMMjAyLjE4IDE5Mi43OSBNNjkuMTIgMTk2Ljc5IEwyMDIuMTggMTk2Ljc5IE02OS4xMiAyMDAuNzkgTDIwMi4xOCAyMDAuNzkgTTY5LjEyIDIwNC43OSBMMjAyLjE4IDIwNC43OSBNNjkuMTIgMjA4Ljc5IEwyMDIuMTggMjA4Ljc5IE02OS4xMiAyMTIuNzkgTDIwMi4xOCAyMTIuNzkgTTY5LjEyIDIxNi43OSBMMjAyLjE4IDIxNi43OSBNNjkuMTIgMjIwLjc5IEwyMDIuMTggMjIwLjc5IE02OS4xMiAyMjQuNzkgTDIwMi4xOCAyMjQuNzkgTTY5LjEyIDIyOC43OSBMMjAyLjE4IDIyOC43OSBNNjkuMTIgMjMyLjc5IEwyMDIuMTggMjMyLjc5IE02OS4xMiAyMzYuNzkgTDIwMi4xOCAyMzYuNzkgTTY5LjEyIDI0MC43OSBMMjAyLjE4IDI0MC43OSBNNjkuMTIgMjQ0Ljc5IEwyMDIuMTggMjQ0Ljc5IE02OS4xMiAyNDguNzkgTDIwMi4xOCAyNDguNzkgTTY5LjEyIDI1Mi43OSBMMjAyLjE4IDI1Mi43OSBNNjkuMTIgMjU2Ljc5IEwyMDIuMTggMjU2Ljc5IE02OS4xMiAyNjAuNzkgTDIwMi4xOCAyNjAuNzkgTTY5LjEyIDI2NC43OSBMMjAyLjE4IDI2NC43OSBNNjkuMTIgMjY4Ljc5IEwyMDIuMTggMjY4Ljc5IE02OS4xMiAyNzIuNzkgTDIwMi4xOCAyNzIuNzkgTTY5LjEyIDI3Ni43OSBMMjAyLjE4IDI3Ni43OSBNNjkuMTIgMjgwLjc5IEwyMDIuMTggMjgwLjc5IE02OS4xMiAyODQuNzkgTDIwMi4xOCAyODQuNzkgTTY5LjEyIDI4OC43OSBMMjAyLjE4IDI4OC43OSBNNjkuMTIgMjkyLjc5IEwyMDIuMTggMjkyLjc5IE02OS4xMiAyOTYuNzkgTDIwMi4xOCAyOTYuNzkgTTY5LjEyIDMwMC43OSBMMjAyLjE4IDMwMC43OSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjMzMzMzMzIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJidXR0IiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1iYXItZzIiIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTIxNi45NiAxODAuNTUgTDM1MC4wMyAxODAuNTUgTDM1MC4wMyAzMDIuNSBMMjE2Ljk2IDMwMi41IFoiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMCIgLz48cGF0aCBkPSJNMjE2Ljk2IDE4Mi4zMyBMMjE4Ljc1IDE4MC41NSBNMjE2Ljk2IDE4Ny45OSBMMjI0LjQxIDE4MC41NSBNMjE2Ljk2IDE5My42NSBMMjMwLjA2IDE4MC41NSBNMjE2Ljk2IDE5OS4zIEwyMzUuNzIgMTgwLjU1IE0yMTYuOTYgMjA0Ljk2IEwyNDEuMzggMTgwLjU1IE0yMTYuOTYgMjEwLjYyIEwyNDcuMDMgMTgwLjU1IE0yMTYuOTYgMjE2LjI3IEwyNTIuNjkgMTgwLjU1IE0yMTYuOTYgMjIxLjkzIEwyNTguMzUgMTgwLjU1IE0yMTYuOTYgMjI3LjU5IEwyNjQgMTgwLjU1IE0yMTYuOTYgMjMzLjI1IEwyNjkuNjYgMTgwLjU1IE0yMTYuOTYgMjM4LjkgTDI3NS4zMiAxODAuNTUgTTIxNi45NiAyNDQuNTYgTDI4MC45NyAxODAuNTUgTTIxNi45NiAyNTAuMjIgTDI4Ni42MyAxODAuNTUgTTIxNi45NiAyNTUuODcgTDI5Mi4yOSAxODAuNTUgTTIxNi45NiAyNjEuNTMgTDI5Ny45NSAxODAuNTUgTTIxNi45NiAyNjcuMTkgTDMwMy42IDE4MC41NSBNMjE2Ljk2IDI3Mi44NCBMMzA5LjI2IDE4MC41NSBNMjE2Ljk2IDI3OC41IEwzMTQuOTIgMTgwLjU1IE0yMTYuOTYgMjg0LjE2IEwzMjAuNTcgMTgwLjU1IE0yMTYuOTYgMjg5LjgxIEwzMjYuMjMgMTgwLjU1IE0yMTYuOTYgMjk1LjQ3IEwzMzEuODkgMTgwLjU1IE0yMTYuOTYgMzAxLjEzIEwzMzcuNTQgMTgwLjU1IE0yMjEuMjQgMzAyLjUgTDM0My4yIDE4MC41NSBNMjI2LjkgMzAyLjUgTDM0OC44NiAxODAuNTUgTTIzMi41NiAzMDIuNSBMMzUwLjAzIDE4NS4wNCBNMjM4LjIyIDMwMi41IEwzNTAuMDMgMTkwLjY5IE0yNDMuODcgMzAyLjUgTDM1MC4wMyAxOTYuMzUgTTI0OS41MyAzMDIuNSBMMzUwLjAzIDIwMi4wMSBNMjU1LjE5IDMwMi41IEwzNTAuMDMgMjA3LjY2IE0yNjAuODQgMzAyLjUgTDM1MC4wMyAyMTMuMzIgTTI2Ni41IDMwMi41IEwzNTAuMDMgMjE4Ljk4IE0yNzIuMTYgMzAyLjUgTDM1MC4wMyAyMjQuNjQgTTI3Ny44MSAzMDIuNSBMMzUwLjAzIDIzMC4yOSBNMjgzLjQ3IDMwMi41IEwzNTAuMDMgMjM1Ljk1IE0yODkuMTMgMzAyLjUgTDM1MC4wMyAyNDEuNjEgTTI5NC43OCAzMDIuNSBMMzUwLjAzIDI0Ny4yNiBNMzAwLjQ0IDMwMi41IEwzNTAuMDMgMjUyLjkyIE0zMDYuMSAzMDIuNSBMMzUwLjAzIDI1OC41OCBNMzExLjc1IDMwMi41IEwzNTAuMDMgMjY0LjIzIE0zMTcuNDEgMzAyLjUgTDM1MC4wMyAyNjkuODkgTTMyMy4wNyAzMDIuNSBMMzUwLjAzIDI3NS41NSBNMzI4LjczIDMwMi41IEwzNTAuMDMgMjgxLjIgTTMzNC4zOCAzMDIuNSBMMzUwLjAzIDI4Ni44NiBNMzQwLjA0IDMwMi41IEwzNTAuMDMgMjkyLjUyIE0zNDUuNyAzMDIuNSBMMzUwLjAzIDI5OC4xNyIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjMzMzMzMzIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJidXR0IiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1iYXItZzMiIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTM2NC44MSAzNC4yIEw0OTcuODcgMzQuMiBMNDk3Ljg3IDMwMi41IEwzNjQuODEgMzAyLjUgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwIiAvPjxwYXRoIGQ9Ik0zNjUuNzMgMzAyLjUgTDM2NS43MyAzNC4yIE0zNjkuNzMgMzAyLjUgTDM2OS43MyAzNC4yIE0zNzMuNzMgMzAyLjUgTDM3My43MyAzNC4yIE0zNzcuNzMgMzAyLjUgTDM3Ny43MyAzNC4yIE0zODEuNzMgMzAyLjUgTDM4MS43MyAzNC4yIE0zODUuNzMgMzAyLjUgTDM4NS43MyAzNC4yIE0zODkuNzMgMzAyLjUgTDM4OS43MyAzNC4yIE0zOTMuNzMgMzAyLjUgTDM5My43MyAzNC4yIE0zOTcuNzMgMzAyLjUgTDM5Ny43MyAzNC4yIE00MDEuNzMgMzAyLjUgTDQwMS43MyAzNC4yIE00MDUuNzMgMzAyLjUgTDQwNS43MyAzNC4yIE00MDkuNzMgMzAyLjUgTDQwOS43MyAzNC4yIE00MTMuNzMgMzAyLjUgTDQxMy43MyAzNC4yIE00MTcuNzMgMzAyLjUgTDQxNy43MyAzNC4yIE00MjEuNzMgMzAyLjUgTDQyMS43MyAzNC4yIE00MjUuNzMgMzAyLjUgTDQyNS43MyAzNC4yIE00MjkuNzMgMzAyLjUgTDQyOS43MyAzNC4yIE00MzMuNzMgMzAyLjUgTDQzMy43MyAzNC4yIE00MzcuNzMgMzAyLjUgTDQzNy43MyAzNC4yIE00NDEuNzMgMzAyLjUgTDQ0MS43MyAzNC4yIE00NDUuNzMgMzAyLjUgTDQ0NS43MyAzNC4yIE00NDkuNzMgMzAyLjUgTDQ0OS43MyAzNC4yIE00NTMuNzMgMzAyLjUgTDQ1My43MyAzNC4yIE00NTcuNzMgMzAyLjUgTDQ1Ny43MyAzNC4yIE00NjEuNzMgMzAyLjUgTDQ2MS43MyAzNC4yIE00NjUuNzMgMzAyLjUgTDQ2NS43MyAzNC4yIE00NjkuNzMgMzAyLjUgTDQ2OS43MyAzNC4yIE00NzMuNzMgMzAyLjUgTDQ3My43MyAzNC4yIE00NzcuNzMgMzAyLjUgTDQ3Ny43MyAzNC4yIE00ODEuNzMgMzAyLjUgTDQ4MS43MyAzNC4yIE00ODUuNzMgMzAyLjUgTDQ4NS43MyAzNC4yIE00ODkuNzMgMzAyLjUgTDQ4OS43MyAzNC4yIE00OTMuNzMgMzAyLjUgTDQ5My43MyAzNC4yIE00OTcuNzMgMzAyLjUgTDQ5Ny43MyAzNC4yIiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjwvZz48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMteS0xIj48ZyByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik02MS43MyAzMDIuNSBMNTYuMDYgMzAyLjUgTTYxLjczIDIyOS4zMyBMNTYuMDYgMjI5LjMzIE02MS43MyAxNTYuMTYgTDU2LjA2IDE1Ni4xNiBNNjEuNzMgODIuOTggTDU2LjA2IDgyLjk4IiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjx0ZXh0IHg9IjEwLjI3MDY2OTI5MTMzODU4MyIgeT0iMjgxLjcxNjQ5MDY5NDM0NSIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA0My4xNDEyNCAyMC43ODc0MDEpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJlbmQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj4wPC90ZXh0Pjx0ZXh0IHg9IjEwLjI3MDY2OTI5MTMzODU4MyIgeT0iMjA4LjU0MzM3NjIyODI4MTM3IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDQzLjE0MTI0IDIwLjc4NzQwMSkiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjM8L3RleHQ+PHRleHQgeD0iMTAuMjcwNjY5MjkxMzM4NTgzIiB5PSIxMzUuMzcwMjYxNzYyMjE3NzUiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNDMuMTQxMjQgMjAuNzg3NDAxKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0iZW5kIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+NjwvdGV4dD48dGV4dCB4PSIxMC4yNzA2NjkyOTEzMzg1ODMiIHk9IjYyLjE5NzE0NzI5NjE1NDEzIiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDQzLjE0MTI0IDIwLjc4NzQwMSkiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjk8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJheGlzLXgtMyI+PGcgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMTM1LjY1IDMxNS45MiBMMTM1LjY1IDMyMS41OSBNMjgzLjQ5IDMxNS45MiBMMjgzLjQ5IDMyMS41OSBNNDMxLjM0IDMxNS45MiBMNDMxLjM0IDMyMS41OSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjMzMzMzMzIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJidXR0IiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48dGV4dCB4PSI3My45MjI2NTQxOTk0NzUwNiIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA2MS43MjY4NjggMzE1LjkxODk4KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+QTwvdGV4dD48dGV4dCB4PSIyMjEuNzY3OTYyNTk4NDI1MTkiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNjEuNzI2ODY4IDMxNS45MTg5OCkiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPkI8L3RleHQ+PHRleHQgeD0iMzY5LjYxMzI3MDk5NzM3NTMiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNjEuNzI2ODY4IDMxNS45MTg5OCkiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPkM8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJheGlzLXRpdGxlLXkiPjx0ZXh0IHg9IjExLjE3NjkxOTI5MTMzODU4MiIgeT0iMTQ3LjU2NTc4MDgzOTg5NSIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSAyMC43ODc0MDEgMjAuNzg3NDAxKSByb3RhdGUoLTkwIDExLjE3NjkxOTI5MTMzODU4MiAxNDcuNTY1NzgwODM5ODk1KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPm48L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJheGlzLXRpdGxlLXgiPjx0ZXh0IHg9IjIyMS43Njc5NjI1OTg0MjUxOSIgeT0iMTEuMTc2OTE5MjkxMzM4NTc4IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDYxLjcyNjg2OCAzNDAuODU4NzYpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+Z3JwPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0ibGVnZW5kIj48dGV4dCB4PSIwIiB5PSIxMi4wMzM3NTk4NDI1MTk2ODQiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTEyLjgyMTkgMTA0LjEwMTIyKSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEzLjMzMzMzMzMzMzMzMzMzNCIgdGV4dC1hbmNob3I9InN0YXJ0IiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+Z3JwPC90ZXh0PjxwYXRoIGQ9Ik01MTguNDkgMTI2LjggTDUzMy42MSAxMjYuOCBMNTMzLjYxIDE0MS45MiBMNTE4LjQ5IDE0MS45MiBaIiBmaWxsPSIjMmY0ODU4IiAvPjx0ZXh0IHg9IjAiIHk9IjEwLjIwNDcyNDQwOTQ0ODgyIiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDUzOS4yNzg1NiAxMjQuMTU3NDg2KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ic3RhcnQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5BPC90ZXh0PjxwYXRoIGQ9Ik01MTguNDkgMTQ3LjIxIEw1MzMuNjEgMTQ3LjIxIEw1MzMuNjEgMTYyLjMzIEw1MTguNDkgMTYyLjMzIFoiIGZpbGw9IiMwMDcyYjIiIC8+PHRleHQgeD0iMCIgeT0iMTAuMjA0NzI0NDA5NDQ4ODE5IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDUzOS4yNzg1NiAxNDQuNTY2OTMpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJzdGFydCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPkI8L3RleHQ+PHBhdGggZD0iTTUxOC40OSAxNjcuNjIgTDUzMy42MSAxNjcuNjIgTDUzMy42MSAxODIuNzQgTDUxOC40OSAxODIuNzQgWiIgZmlsbD0iIzAwOWU3MyIgLz48dGV4dCB4PSIwIiB5PSIxMC4yMDQ3MjQ0MDk0NDg4MjIiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTM5LjI3ODU2IDE2NC45NzYzOCkiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9InN0YXJ0IiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+QzwvdGV4dD48dGV4dCB4PSIwIiB5PSIxMi4wMzM3NTk4NDI1MTk2ODQiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTEyLjgyMTkgMTk4LjYxNDE4KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEzLjMzMzMzMzMzMzMzMzMzNCIgdGV4dC1hbmNob3I9InN0YXJ0IiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+Z3JwPC90ZXh0PjxwYXRoIGQ9Ik01MTQuNjcgMjIwLjEgTDUzNy40MyAyMjAuMSBMNTM3LjQzIDIzNy42NSBMNTE0LjY3IDIzNy42NSBaIiBmaWxsPSIjZmZmZmZmIiBmaWxsLW9wYWNpdHk9IjAiIC8+PHBhdGggZD0iTTUxNC42NyAyMjIuNjcgTDUzNy40MyAyMjIuNjcgTTUxNC42NyAyMjYuNjcgTDUzNy40MyAyMjYuNjcgTTUxNC42NyAyMzAuNjcgTDUzNy40MyAyMzAuNjcgTTUxNC42NyAyMzQuNjcgTDUzNy40MyAyMzQuNjciIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzMzMzMzMyIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0iYnV0dCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48cGF0aCBkPSJNNTE0LjY3IDIyMC4xIEw1MzcuNDMgMjIwLjEgTDUzNy40MyAyMzcuNjUgTDUxNC42NyAyMzcuNjUgWiIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjOGM4YzhjIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48dGV4dCB4PSIwIiB5PSIxMC4yMDQ3MjQ0MDk0NDg4MiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1MzkuMjc4NTYgMjE4LjY3MDQ0KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ic3RhcnQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5BPC90ZXh0PjxwYXRoIGQ9Ik01MTQuNjcgMjQwLjUxIEw1MzcuNDMgMjQwLjUxIEw1MzcuNDMgMjU4LjA2IEw1MTQuNjcgMjU4LjA2IFoiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMCIgLz48cGF0aCBkPSJNNTE0LjY3IDI0Mi44OCBMNTE3LjA1IDI0MC41MSBNNTE0LjY3IDI0OC41NCBMNTIyLjcxIDI0MC41MSBNNTE0LjY3IDI1NC4yIEw1MjguMzYgMjQwLjUxIE01MTYuNDcgMjU4LjA2IEw1MzQuMDIgMjQwLjUxIE01MjIuMTMgMjU4LjA2IEw1MzcuNDMgMjQyLjc2IE01MjcuNzggMjU4LjA2IEw1MzcuNDMgMjQ4LjQyIE01MzMuNDQgMjU4LjA2IEw1MzcuNDMgMjU0LjA3IiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PHBhdGggZD0iTTUxNC42NyAyNDAuNTEgTDUzNy40MyAyNDAuNTEgTDUzNy40MyAyNTguMDYgTDUxNC42NyAyNTguMDYgWiIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjOGM4YzhjIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48dGV4dCB4PSIwIiB5PSIxMC4yMDQ3MjQ0MDk0NDg4MTkiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTM5LjI3ODU2IDIzOS4wNzk5KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ic3RhcnQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5CPC90ZXh0PjxwYXRoIGQ9Ik01MTQuNjcgMjYwLjkyIEw1MzcuNDMgMjYwLjkyIEw1MzcuNDMgMjc4LjQ3IEw1MTQuNjcgMjc4LjQ3IFoiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMCIgLz48cGF0aCBkPSJNNTE2LjgyIDI3OC40NyBMNTE2LjgyIDI2MC45MiBNNTIwLjgyIDI3OC40NyBMNTIwLjgyIDI2MC45MiBNNTI0LjgyIDI3OC40NyBMNTI0LjgyIDI2MC45MiBNNTI4LjgyIDI3OC40NyBMNTI4LjgyIDI2MC45MiBNNTMyLjgyIDI3OC40NyBMNTMyLjgyIDI2MC45MiBNNTM2LjgyIDI3OC40NyBMNTM2LjgyIDI2MC45MiIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjMzMzMzMzIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJidXR0IiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjxwYXRoIGQ9Ik01MTQuNjcgMjYwLjkyIEw1MzcuNDMgMjYwLjkyIEw1MzcuNDMgMjc4LjQ3IEw1MTQuNjcgMjc4LjQ3IFoiIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzhjOGM4YyIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PHRleHQgeD0iMCIgeT0iMTAuMjA0NzI0NDA5NDQ4ODIyIiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDUzOS4yNzg1NiAyNTkuNDg5MzUpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJzdGFydCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPkM8L3RleHQ+PC9nPjwvZz48L2c+PC9zdmc+)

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
