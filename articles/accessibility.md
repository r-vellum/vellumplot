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
#> [1] "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"576\" height=\"384\" viewBox=\"0 0 576 384\" role=\"img\" aria-labelledby=\"vl898bd122-t vl898bd122-d\"><title id=\"vl898bd122-t\">Heavier cars use more fuel</title><desc id=\"vl898bd122-d\">Scatter plot of fuel economy against weight for 32 cars. Fuel economy falls roughly linearly as weight rises, from about 34 mpg at 1.5 tons to about 10 mpg at 5 tons.</desc>"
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

![](data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIxMDAlIiBoZWlnaHQ9IjEwMCUiIHN0eWxlPSJ3aWR0aDoxMDAlIiB2aWV3Ym94PSIwIDAgNTc2IDM4NCIgcm9sZT0iaW1nIiBhcmlhLWxhYmVsbGVkYnk9InZwLXVubmFtZWQtY2h1bmstMTMtMS1kIj48ZGVzYyBpZD0idnAtdW5uYW1lZC1jaHVuay0xMy0xLWQiPkEgYmFyIGNoYXJ0LiBJdCBwbG90cyBuICh2ZXJ0aWNhbCBheGlzKSBhZ2FpbnN0IGdycCAoaG9yaXpvbnRhbCBheGlzKSwgd2hlcmUgY29sb3VyIHNob3dzIGdycC4gQmFzZWQgb24gMyBvYnNlcnZhdGlvbnMuPC9kZXNjPjxkZWZzPjxjbGlwcGF0aCBpZD0idnAtdW5uYW1lZC1jaHVuay0xMy0xLWMwIiBjbGlwcGF0aHVuaXRzPSJ1c2VyU3BhY2VPblVzZSI+PHBhdGggZD0iTTYxLjcyNjg2NzY3NTc4MTI1IDIwLjc4NzQwMTE5OTM0MDgyIEw1MDUuMjYyNzkyODcyNjMxNiAyMC43ODc0MDExOTkzNDA4MiBMNTA1LjI2Mjc5Mjg3MjYzMTYgMzE1LjkxODk2Mjg3OTEzMDg1IEw2MS43MjY4Njc2NzU3ODEyNSAzMTUuOTE4OTYyODc5MTMwODUgWiIgLz48L2NsaXBwYXRoPjwvZGVmcz48cmVjdCB3aWR0aD0iNTc2IiBoZWlnaHQ9IjM4NCIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIxIiAvPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJwbG90Ij48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGxvdC1iYWNrZ3JvdW5kIj48ZyByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik0wIDAgTDU3NiAwIEw1NzYgMzg0IEwwIDM4NCBaIiBmaWxsPSIjZmZmZmZmIiAvPjwvZz48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9InBhbmVsLWFyZWEiPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJwYW5lbC0xLTEiIGNsaXAtcGF0aD0idXJsKCN2cC11bm5hbWVkLWNodW5rLTEzLTEtYzApIj48ZyBkYXRhLXZlbGx1bS1wYW49InBhbmVsLTEtMSI+PHBhdGggZD0iTTYxLjczIDIwLjc5IEw1MDUuMjYgMjAuNzkgTDUwNS4yNiAzMTUuOTIgTDYxLjczIDMxNS45MiBaIiBmaWxsPSIjZWJlYmViIiAvPjxnIHJvbGU9ImdyaWQiPjxwYXRoIGQ9Ik02MS43MyAzMzkuMDkgTDUwNS4yNiAzMzkuMDkgTTYxLjczIDI2NS45MiBMNTA1LjI2IDI2NS45MiBNNjEuNzMgMTkyLjc0IEw1MDUuMjYgMTkyLjc0IE02MS43MyAxMTkuNTcgTDUwNS4yNiAxMTkuNTcgTTYxLjczIDQ2LjQgTDUwNS4yNiA0Ni40IiBmaWxsPSJub25lIiBzdHJva2U9IiNmZmZmZmYiIHN0cm9rZS13aWR0aD0iMC41IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIHJvbGU9ImdyaWQiPjxwYXRoIGQ9Ik0xMzUuNjUgMzE1LjkyIEwxMzUuNjUgMjAuNzkgTTI4My40OSAzMTUuOTIgTDI4My40OSAyMC43OSBNNDMxLjM0IDMxNS45MiBMNDMxLjM0IDIwLjc5IiBmaWxsPSJub25lIiBzdHJva2U9IiNmZmZmZmYiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyByb2xlPSJncmlkIj48cGF0aCBkPSJNNjEuNzMgMzAyLjUgTDUwNS4yNiAzMDIuNSBNNjEuNzMgMjI5LjMzIEw1MDUuMjYgMjI5LjMzIE02MS43MyAxNTYuMTYgTDUwNS4yNiAxNTYuMTYgTTYxLjczIDgyLjk4IEw1MDUuMjYgODIuOTgiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZmZmZiIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWJhci1nMSIgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNNjkuMTIgMTA3LjM4IEwyMDIuMTggMTA3LjM4IEwyMDIuMTggMzAyLjUgTDY5LjEyIDMwMi41IFoiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMCIgLz48cGF0aCBkPSJNNjkuMTIgMTA4Ljc5IEwyMDIuMTggMTA4Ljc5IE02OS4xMiAxMTIuNzkgTDIwMi4xOCAxMTIuNzkgTTY5LjEyIDExNi43OSBMMjAyLjE4IDExNi43OSBNNjkuMTIgMTIwLjc5IEwyMDIuMTggMTIwLjc5IE02OS4xMiAxMjQuNzkgTDIwMi4xOCAxMjQuNzkgTTY5LjEyIDEyOC43OSBMMjAyLjE4IDEyOC43OSBNNjkuMTIgMTMyLjc5IEwyMDIuMTggMTMyLjc5IE02OS4xMiAxMzYuNzkgTDIwMi4xOCAxMzYuNzkgTTY5LjEyIDE0MC43OSBMMjAyLjE4IDE0MC43OSBNNjkuMTIgMTQ0Ljc5IEwyMDIuMTggMTQ0Ljc5IE02OS4xMiAxNDguNzkgTDIwMi4xOCAxNDguNzkgTTY5LjEyIDE1Mi43OSBMMjAyLjE4IDE1Mi43OSBNNjkuMTIgMTU2Ljc5IEwyMDIuMTggMTU2Ljc5IE02OS4xMiAxNjAuNzkgTDIwMi4xOCAxNjAuNzkgTTY5LjEyIDE2NC43OSBMMjAyLjE4IDE2NC43OSBNNjkuMTIgMTY4Ljc5IEwyMDIuMTggMTY4Ljc5IE02OS4xMiAxNzIuNzkgTDIwMi4xOCAxNzIuNzkgTTY5LjEyIDE3Ni43OSBMMjAyLjE4IDE3Ni43OSBNNjkuMTIgMTgwLjc5IEwyMDIuMTggMTgwLjc5IE02OS4xMiAxODQuNzkgTDIwMi4xOCAxODQuNzkgTTY5LjEyIDE4OC43OSBMMjAyLjE4IDE4OC43OSBNNjkuMTIgMTkyLjc5IEwyMDIuMTggMTkyLjc5IE02OS4xMiAxOTYuNzkgTDIwMi4xOCAxOTYuNzkgTTY5LjEyIDIwMC43OSBMMjAyLjE4IDIwMC43OSBNNjkuMTIgMjA0Ljc5IEwyMDIuMTggMjA0Ljc5IE02OS4xMiAyMDguNzkgTDIwMi4xOCAyMDguNzkgTTY5LjEyIDIxMi43OSBMMjAyLjE4IDIxMi43OSBNNjkuMTIgMjE2Ljc5IEwyMDIuMTggMjE2Ljc5IE02OS4xMiAyMjAuNzkgTDIwMi4xOCAyMjAuNzkgTTY5LjEyIDIyNC43OSBMMjAyLjE4IDIyNC43OSBNNjkuMTIgMjI4Ljc5IEwyMDIuMTggMjI4Ljc5IE02OS4xMiAyMzIuNzkgTDIwMi4xOCAyMzIuNzkgTTY5LjEyIDIzNi43OSBMMjAyLjE4IDIzNi43OSBNNjkuMTIgMjQwLjc5IEwyMDIuMTggMjQwLjc5IE02OS4xMiAyNDQuNzkgTDIwMi4xOCAyNDQuNzkgTTY5LjEyIDI0OC43OSBMMjAyLjE4IDI0OC43OSBNNjkuMTIgMjUyLjc5IEwyMDIuMTggMjUyLjc5IE02OS4xMiAyNTYuNzkgTDIwMi4xOCAyNTYuNzkgTTY5LjEyIDI2MC43OSBMMjAyLjE4IDI2MC43OSBNNjkuMTIgMjY0Ljc5IEwyMDIuMTggMjY0Ljc5IE02OS4xMiAyNjguNzkgTDIwMi4xOCAyNjguNzkgTTY5LjEyIDI3Mi43OSBMMjAyLjE4IDI3Mi43OSBNNjkuMTIgMjc2Ljc5IEwyMDIuMTggMjc2Ljc5IE02OS4xMiAyODAuNzkgTDIwMi4xOCAyODAuNzkgTTY5LjEyIDI4NC43OSBMMjAyLjE4IDI4NC43OSBNNjkuMTIgMjg4Ljc5IEwyMDIuMTggMjg4Ljc5IE02OS4xMiAyOTIuNzkgTDIwMi4xOCAyOTIuNzkgTTY5LjEyIDI5Ni43OSBMMjAyLjE4IDI5Ni43OSBNNjkuMTIgMzAwLjc5IEwyMDIuMTggMzAwLjc5IiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWJhci1nMiIgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMjE2Ljk2IDE4MC41NSBMMzUwLjAzIDE4MC41NSBMMzUwLjAzIDMwMi41IEwyMTYuOTYgMzAyLjUgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwIiAvPjxwYXRoIGQ9Ik0yMTYuOTYgMTgyLjMzIEwyMTguNzUgMTgwLjU1IE0yMTYuOTYgMTg3Ljk5IEwyMjQuNDEgMTgwLjU1IE0yMTYuOTYgMTkzLjY1IEwyMzAuMDYgMTgwLjU1IE0yMTYuOTYgMTk5LjMgTDIzNS43MiAxODAuNTUgTTIxNi45NiAyMDQuOTYgTDI0MS4zOCAxODAuNTUgTTIxNi45NiAyMTAuNjIgTDI0Ny4wMyAxODAuNTUgTTIxNi45NiAyMTYuMjcgTDI1Mi42OSAxODAuNTUgTTIxNi45NiAyMjEuOTMgTDI1OC4zNSAxODAuNTUgTTIxNi45NiAyMjcuNTkgTDI2NCAxODAuNTUgTTIxNi45NiAyMzMuMjUgTDI2OS42NiAxODAuNTUgTTIxNi45NiAyMzguOSBMMjc1LjMyIDE4MC41NSBNMjE2Ljk2IDI0NC41NiBMMjgwLjk3IDE4MC41NSBNMjE2Ljk2IDI1MC4yMiBMMjg2LjYzIDE4MC41NSBNMjE2Ljk2IDI1NS44NyBMMjkyLjI5IDE4MC41NSBNMjE2Ljk2IDI2MS41MyBMMjk3Ljk1IDE4MC41NSBNMjE2Ljk2IDI2Ny4xOSBMMzAzLjYgMTgwLjU1IE0yMTYuOTYgMjcyLjg0IEwzMDkuMjYgMTgwLjU1IE0yMTYuOTYgMjc4LjUgTDMxNC45MiAxODAuNTUgTTIxNi45NiAyODQuMTYgTDMyMC41NyAxODAuNTUgTTIxNi45NiAyODkuODEgTDMyNi4yMyAxODAuNTUgTTIxNi45NiAyOTUuNDcgTDMzMS44OSAxODAuNTUgTTIxNi45NiAzMDEuMTMgTDMzNy41NCAxODAuNTUgTTIyMS4yNCAzMDIuNSBMMzQzLjIgMTgwLjU1IE0yMjYuOSAzMDIuNSBMMzQ4Ljg2IDE4MC41NSBNMjMyLjU2IDMwMi41IEwzNTAuMDMgMTg1LjA0IE0yMzguMjIgMzAyLjUgTDM1MC4wMyAxOTAuNjkgTTI0My44NyAzMDIuNSBMMzUwLjAzIDE5Ni4zNSBNMjQ5LjUzIDMwMi41IEwzNTAuMDMgMjAyLjAxIE0yNTUuMTkgMzAyLjUgTDM1MC4wMyAyMDcuNjYgTTI2MC44NCAzMDIuNSBMMzUwLjAzIDIxMy4zMiBNMjY2LjUgMzAyLjUgTDM1MC4wMyAyMTguOTggTTI3Mi4xNiAzMDIuNSBMMzUwLjAzIDIyNC42NCBNMjc3LjgxIDMwMi41IEwzNTAuMDMgMjMwLjI5IE0yODMuNDcgMzAyLjUgTDM1MC4wMyAyMzUuOTUgTTI4OS4xMyAzMDIuNSBMMzUwLjAzIDI0MS42MSBNMjk0Ljc4IDMwMi41IEwzNTAuMDMgMjQ3LjI2IE0zMDAuNDQgMzAyLjUgTDM1MC4wMyAyNTIuOTIgTTMwNi4xIDMwMi41IEwzNTAuMDMgMjU4LjU4IE0zMTEuNzUgMzAyLjUgTDM1MC4wMyAyNjQuMjMgTTMxNy40MSAzMDIuNSBMMzUwLjAzIDI2OS44OSBNMzIzLjA3IDMwMi41IEwzNTAuMDMgMjc1LjU1IE0zMjguNzMgMzAyLjUgTDM1MC4wMyAyODEuMiBNMzM0LjM4IDMwMi41IEwzNTAuMDMgMjg2Ljg2IE0zNDAuMDQgMzAyLjUgTDM1MC4wMyAyOTIuNTIgTTM0NS43IDMwMi41IEwzNTAuMDMgMjk4LjE3IiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWJhci1nMyIgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMzY0LjgxIDM0LjIgTDQ5Ny44NyAzNC4yIEw0OTcuODcgMzAyLjUgTDM2NC44MSAzMDIuNSBaIiBmaWxsPSIjZmZmZmZmIiBmaWxsLW9wYWNpdHk9IjAiIC8+PHBhdGggZD0iTTM2NS43MyAzMDIuNSBMMzY1LjczIDM0LjIgTTM2OS43MyAzMDIuNSBMMzY5LjczIDM0LjIgTTM3My43MyAzMDIuNSBMMzczLjczIDM0LjIgTTM3Ny43MyAzMDIuNSBMMzc3LjczIDM0LjIgTTM4MS43MyAzMDIuNSBMMzgxLjczIDM0LjIgTTM4NS43MyAzMDIuNSBMMzg1LjczIDM0LjIgTTM4OS43MyAzMDIuNSBMMzg5LjczIDM0LjIgTTM5My43MyAzMDIuNSBMMzkzLjczIDM0LjIgTTM5Ny43MyAzMDIuNSBMMzk3LjczIDM0LjIgTTQwMS43MyAzMDIuNSBMNDAxLjczIDM0LjIgTTQwNS43MyAzMDIuNSBMNDA1LjczIDM0LjIgTTQwOS43MyAzMDIuNSBMNDA5LjczIDM0LjIgTTQxMy43MyAzMDIuNSBMNDEzLjczIDM0LjIgTTQxNy43MyAzMDIuNSBMNDE3LjczIDM0LjIgTTQyMS43MyAzMDIuNSBMNDIxLjczIDM0LjIgTTQyNS43MyAzMDIuNSBMNDI1LjczIDM0LjIgTTQyOS43MyAzMDIuNSBMNDI5LjczIDM0LjIgTTQzMy43MyAzMDIuNSBMNDMzLjczIDM0LjIgTTQzNy43MyAzMDIuNSBMNDM3LjczIDM0LjIgTTQ0MS43MyAzMDIuNSBMNDQxLjczIDM0LjIgTTQ0NS43MyAzMDIuNSBMNDQ1LjczIDM0LjIgTTQ0OS43MyAzMDIuNSBMNDQ5LjczIDM0LjIgTTQ1My43MyAzMDIuNSBMNDUzLjczIDM0LjIgTTQ1Ny43MyAzMDIuNSBMNDU3LjczIDM0LjIgTTQ2MS43MyAzMDIuNSBMNDYxLjczIDM0LjIgTTQ2NS43MyAzMDIuNSBMNDY1LjczIDM0LjIgTTQ2OS43MyAzMDIuNSBMNDY5LjczIDM0LjIgTTQ3My43MyAzMDIuNSBMNDczLjczIDM0LjIgTTQ3Ny43MyAzMDIuNSBMNDc3LjczIDM0LjIgTTQ4MS43MyAzMDIuNSBMNDgxLjczIDM0LjIgTTQ4NS43MyAzMDIuNSBMNDg1LjczIDM0LjIgTTQ4OS43MyAzMDIuNSBMNDg5LjczIDM0LjIgTTQ5My43MyAzMDIuNSBMNDkzLjczIDM0LjIgTTQ5Ny43MyAzMDIuNSBMNDk3LjczIDM0LjIiIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzMzMzMzMyIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0iYnV0dCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PC9nPjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0iYXhpcy15LTEiPjxnIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTYxLjczIDMwMi41IEw1Ni4wNiAzMDIuNSBNNjEuNzMgMjI5LjMzIEw1Ni4wNiAyMjkuMzMgTTYxLjczIDE1Ni4xNiBMNTYuMDYgMTU2LjE2IE02MS43MyA4Mi45OCBMNTYuMDYgODIuOTgiIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzMzMzMzMyIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0iYnV0dCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PHRleHQgeD0iMTAuMjcwNjY5MjkxMzM4NTgzIiB5PSIyODEuNzE2NDkwNjk0MzQ1IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDQzLjE0MTI0IDIwLjc4NzQwMSkiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjA8L3RleHQ+PHRleHQgeD0iMTAuMjcwNjY5MjkxMzM4NTgzIiB5PSIyMDguNTQzMzc2MjI4MjgxMzciIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNDMuMTQxMjQgMjAuNzg3NDAxKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0iZW5kIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+MzwvdGV4dD48dGV4dCB4PSIxMC4yNzA2NjkyOTEzMzg1ODMiIHk9IjEzNS4zNzAyNjE3NjIyMTc3NSIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA0My4xNDEyNCAyMC43ODc0MDEpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJlbmQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj42PC90ZXh0Pjx0ZXh0IHg9IjEwLjI3MDY2OTI5MTMzODU4MyIgeT0iNjIuMTk3MTQ3Mjk2MTU0MTMiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNDMuMTQxMjQgMjAuNzg3NDAxKSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0iZW5kIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+OTwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMteC0zIj48ZyByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik0xMzUuNjUgMzE1LjkyIEwxMzUuNjUgMzIxLjU5IE0yODMuNDkgMzE1LjkyIEwyODMuNDkgMzIxLjU5IE00MzEuMzQgMzE1LjkyIEw0MzEuMzQgMzIxLjU5IiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjx0ZXh0IHg9IjczLjkyMjY1NDE5OTQ3NTA2IiB5PSI4LjMxNDk2MDYyOTkyMTI2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDYxLjcyNjg2OCAzMTUuOTE4OTgpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJ0ZXh0LWJlZm9yZS1lZGdlIj5BPC90ZXh0Pjx0ZXh0IHg9IjIyMS43Njc5NjI1OTg0MjUxOSIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA2MS43MjY4NjggMzE1LjkxODk4KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+QjwvdGV4dD48dGV4dCB4PSIzNjkuNjEzMjcwOTk3Mzc1MyIgeT0iOC4zMTQ5NjA2Mjk5MjEyNiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA2MS43MjY4NjggMzE1LjkxODk4KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0idGV4dC1iZWZvcmUtZWRnZSI+QzwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMtdGl0bGUteSI+PHRleHQgeD0iMTEuMTc2OTE5MjkxMzM4NTgyIiB5PSIxNDcuNTY1NzgwODM5ODk1IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDIwLjc4NzQwMSAyMC43ODc0MDEpIHJvdGF0ZSgtOTAgMTEuMTc2OTE5MjkxMzM4NTgyIDE0Ny41NjU3ODA4Mzk4OTUpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+bjwvdGV4dD48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9ImF4aXMtdGl0bGUteCI+PHRleHQgeD0iMjIxLjc2Nzk2MjU5ODQyNTE5IiB5PSIxMS4xNzY5MTkyOTEzMzg1NzgiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNjEuNzI2ODY4IDM0MC44NTg3NikiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxNC42NjY2NjY2NjY2NjY2NjYiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5ncnA8L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJsZWdlbmQiPjx0ZXh0IHg9IjAiIHk9IjEyLjAzMzc1OTg0MjUxOTY4NCIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1MTIuODIxOSAxMDQuMTAxMjIpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTMuMzMzMzMzMzMzMzMzMzM0IiB0ZXh0LWFuY2hvcj0ic3RhcnQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5ncnA8L3RleHQ+PHBhdGggZD0iTTUxOC40OSAxMjYuOCBMNTMzLjYxIDEyNi44IEw1MzMuNjEgMTQxLjkyIEw1MTguNDkgMTQxLjkyIFoiIGZpbGw9IiMyZjQ4NTgiIC8+PHRleHQgeD0iMCIgeT0iMTAuMjA0NzI0NDA5NDQ4ODIiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTM5LjI3ODU2IDEyNC4xNTc0ODYpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJzdGFydCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPkE8L3RleHQ+PHBhdGggZD0iTTUxOC40OSAxNDcuMjEgTDUzMy42MSAxNDcuMjEgTDUzMy42MSAxNjIuMzMgTDUxOC40OSAxNjIuMzMgWiIgZmlsbD0iIzAwNzJiMiIgLz48dGV4dCB4PSIwIiB5PSIxMC4yMDQ3MjQ0MDk0NDg4MTkiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTM5LjI3ODU2IDE0NC41NjY5MykiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9InN0YXJ0IiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+QjwvdGV4dD48cGF0aCBkPSJNNTE4LjQ5IDE2Ny42MiBMNTMzLjYxIDE2Ny42MiBMNTMzLjYxIDE4Mi43NCBMNTE4LjQ5IDE4Mi43NCBaIiBmaWxsPSIjMDA5ZTczIiAvPjx0ZXh0IHg9IjAiIHk9IjEwLjIwNDcyNDQwOTQ0ODgyMiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1MzkuMjc4NTYgMTY0Ljk3NjM4KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ic3RhcnQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5DPC90ZXh0Pjx0ZXh0IHg9IjAiIHk9IjEyLjAzMzc1OTg0MjUxOTY4NCIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1MTIuODIxOSAxOTguNjE0MTgpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTMuMzMzMzMzMzMzMzMzMzM0IiB0ZXh0LWFuY2hvcj0ic3RhcnQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5ncnA8L3RleHQ+PHBhdGggZD0iTTUxNC42NyAyMjAuMSBMNTM3LjQzIDIyMC4xIEw1MzcuNDMgMjM3LjY1IEw1MTQuNjcgMjM3LjY1IFoiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMCIgLz48cGF0aCBkPSJNNTE0LjY3IDIyMi42NyBMNTM3LjQzIDIyMi42NyBNNTE0LjY3IDIyNi42NyBMNTM3LjQzIDIyNi42NyBNNTE0LjY3IDIzMC42NyBMNTM3LjQzIDIzMC42NyBNNTE0LjY3IDIzNC42NyBMNTM3LjQzIDIzNC42NyIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjMzMzMzMzIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJidXR0IiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjxwYXRoIGQ9Ik01MTQuNjcgMjIwLjEgTDUzNy40MyAyMjAuMSBMNTM3LjQzIDIzNy42NSBMNTE0LjY3IDIzNy42NSBaIiBmaWxsPSJub25lIiBzdHJva2U9IiM4YzhjOGMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjx0ZXh0IHg9IjAiIHk9IjEwLjIwNDcyNDQwOTQ0ODgyIiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDUzOS4yNzg1NiAyMTguNjcwNDQpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJzdGFydCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPkE8L3RleHQ+PHBhdGggZD0iTTUxNC42NyAyNDAuNTEgTDUzNy40MyAyNDAuNTEgTDUzNy40MyAyNTguMDYgTDUxNC42NyAyNTguMDYgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwIiAvPjxwYXRoIGQ9Ik01MTQuNjcgMjQyLjg4IEw1MTcuMDUgMjQwLjUxIE01MTQuNjcgMjQ4LjU0IEw1MjIuNzEgMjQwLjUxIE01MTQuNjcgMjU0LjIgTDUyOC4zNiAyNDAuNTEgTTUxNi40NyAyNTguMDYgTDUzNC4wMiAyNDAuNTEgTTUyMi4xMyAyNTguMDYgTDUzNy40MyAyNDIuNzYgTTUyNy43OCAyNTguMDYgTDUzNy40MyAyNDguNDIgTTUzMy40NCAyNTguMDYgTDUzNy40MyAyNTQuMDciIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzMzMzMzMyIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0iYnV0dCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48cGF0aCBkPSJNNTE0LjY3IDI0MC41MSBMNTM3LjQzIDI0MC41MSBMNTM3LjQzIDI1OC4wNiBMNTE0LjY3IDI1OC4wNiBaIiBmaWxsPSJub25lIiBzdHJva2U9IiM4YzhjOGMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjx0ZXh0IHg9IjAiIHk9IjEwLjIwNDcyNDQwOTQ0ODgxOSIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1MzkuMjc4NTYgMjM5LjA3OTkpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJzdGFydCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPkI8L3RleHQ+PHBhdGggZD0iTTUxNC42NyAyNjAuOTIgTDUzNy40MyAyNjAuOTIgTDUzNy40MyAyNzguNDcgTDUxNC42NyAyNzguNDcgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwIiAvPjxwYXRoIGQ9Ik01MTYuODIgMjc4LjQ3IEw1MTYuODIgMjYwLjkyIE01MjAuODIgMjc4LjQ3IEw1MjAuODIgMjYwLjkyIE01MjQuODIgMjc4LjQ3IEw1MjQuODIgMjYwLjkyIE01MjguODIgMjc4LjQ3IEw1MjguODIgMjYwLjkyIE01MzIuODIgMjc4LjQ3IEw1MzIuODIgMjYwLjkyIE01MzYuODIgMjc4LjQ3IEw1MzYuODIgMjYwLjkyIiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PHBhdGggZD0iTTUxNC42NyAyNjAuOTIgTDUzNy40MyAyNjAuOTIgTDUzNy40MyAyNzguNDcgTDUxNC42NyAyNzguNDcgWiIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjOGM4YzhjIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48dGV4dCB4PSIwIiB5PSIxMC4yMDQ3MjQ0MDk0NDg4MjIiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTM5LjI3ODU2IDI1OS40ODkzNSkiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9InN0YXJ0IiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+QzwvdGV4dD48L2c+PC9nPjwvZz48L3N2Zz4=)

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
