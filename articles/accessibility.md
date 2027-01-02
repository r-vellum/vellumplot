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
[`vl_md()`](https://r-vellum.github.io/vellumplot/reference/vl_md.md)
title becomes the accessible name as plain words, without the markup,
and an
[`vl_md()`](https://r-vellum.github.io/vellumplot/reference/vl_md.md)
legend title appears the same way in the generated description. A
[`vl_tex()`](https://r-vellum.github.io/vellumplot/reference/vl_tex.md)
or
[`vl_plotmath()`](https://r-vellum.github.io/vellumplot/reference/vl_tex.md)
label contributes its source (`\alpha`), which a screen reader can spell
out. Here the legend title reaches the description as “Power (hp)”:

``` r

vplot(mtcars) |>
  mark_point(x = wt, y = mpg, color = hp) |>
  labs(title = vl_md("Heavier cars use **more** fuel"), color = vl_md("Power (*hp*)")) |>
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
#> [1] "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"576\" height=\"384\" viewBox=\"0 0 576 384\" role=\"img\" aria-labelledby=\"vl3f168622-t vl3f168622-d\"><title id=\"vl3f168622-t\">Heavier cars use more fuel</title><desc id=\"vl3f168622-d\">Scatter plot of fuel economy against weight for 32 cars. Fuel economy falls roughly linearly as weight rises, from about 34 mpg at 1.5 tons to about 10 mpg at 5 tons.</desc>"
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
vellum::vl_display(vellum::vl_lint_overlay(scene, plot_lint(p_bad)))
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

![](data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIxMDAlIiBoZWlnaHQ9IjEwMCUiIHN0eWxlPSJ3aWR0aDoxMDAlIiB2aWV3Ym94PSIwIDAgNTc2IDM4NCIgcm9sZT0iaW1nIiBhcmlhLWxhYmVsbGVkYnk9InZwLXVubmFtZWQtY2h1bmstMTMtMS1kIj48ZGVzYyBpZD0idnAtdW5uYW1lZC1jaHVuay0xMy0xLWQiPkEgYmFyIGNoYXJ0LiBJdCBwbG90cyBuICh2ZXJ0aWNhbCBheGlzKSBhZ2FpbnN0IGdycCAoaG9yaXpvbnRhbCBheGlzKSwgd2hlcmUgY29sb3VyIHNob3dzIGdycC4gQmFzZWQgb24gMyBvYnNlcnZhdGlvbnMuPC9kZXNjPjxkZWZzPjxjbGlwcGF0aCBpZD0idnAtdW5uYW1lZC1jaHVuay0xMy0xLWMwIiBjbGlwcGF0aHVuaXRzPSJ1c2VyU3BhY2VPblVzZSI+PHBhdGggZD0iTTQ4LjI0NTQwMzI4OTc5NDkyIDcuMzA1OTM1ODU5NjgwMTc2IEw1MTguNzQ0MjU5NDkwMTMyOSA3LjMwNTkzNTg1OTY4MDE3NiBMNTE4Ljc0NDI1OTQ5MDEzMjkgMzI5LjQwMDQyODU0Mjk1Nzc0IEw0OC4yNDU0MDMyODk3OTQ5MiAzMjkuNDAwNDI4NTQyOTU3NzQgWiIgLz48L2NsaXBwYXRoPjwvZGVmcz48cmVjdCB3aWR0aD0iNTc2IiBoZWlnaHQ9IjM4NCIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIxIiAvPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJwbG90Ij48ZyBkYXRhLXZlbGx1bS1wYW5lbD0icGxvdC1iYWNrZ3JvdW5kIj48ZyByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik0wIDAgTDU3NiAwIEw1NzYgMzg0IEwwIDM4NCBaIiBmaWxsPSIjZmZmZmZmIiAvPjwvZz48L2c+PGcgZGF0YS12ZWxsdW0tcGFuZWw9InBhbmVsLWFyZWEiPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJwYW5lbC0xLTEiIGNsaXAtcGF0aD0idXJsKCN2cC11bm5hbWVkLWNodW5rLTEzLTEtYzApIj48ZyBkYXRhLXZlbGx1bS1wYW49InBhbmVsLTEtMSI+PHBhdGggZD0iTTQ4LjI1IDcuMzEgTDUxOC43NCA3LjMxIEw1MTguNzQgMzI5LjQgTDQ4LjI1IDMyOS40IFoiIGZpbGw9IiNlYmViZWIiIC8+PGcgcm9sZT0iZ3JpZCI+PHBhdGggZD0iTTQ4LjI1IDI3NC44MyBMNTE4Ljc0IDI3NC44MyBNNDguMjUgMTk0Ljk3IEw1MTguNzQgMTk0Ljk3IE00OC4yNSAxMTUuMTEgTDUxOC43NCAxMTUuMTEgTTQ4LjI1IDM1LjI2IEw1MTguNzQgMzUuMjYiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZmZmZiIgc3Ryb2tlLXdpZHRoPSIwLjUiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgcm9sZT0iZ3JpZCI+PHBhdGggZD0iTTEyNi42NiAzMjkuNCBMMTI2LjY2IDcuMzEgTTI4My40OSAzMjkuNCBMMjgzLjQ5IDcuMzEgTTQ0MC4zMyAzMjkuNCBMNDQwLjMzIDcuMzEiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZmZmZiIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIHJvbGU9ImdyaWQiPjxwYXRoIGQ9Ik00OC4yNSAzMTQuNzYgTDUxOC43NCAzMTQuNzYgTTQ4LjI1IDIzNC45IEw1MTguNzQgMjM0LjkgTTQ4LjI1IDE1NS4wNCBMNTE4Ljc0IDE1NS4wNCBNNDguMjUgNzUuMTkgTDUxOC43NCA3NS4xOSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjZmZmZmZmIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PGcgZGF0YS12ZWxsdW0taWQ9ImxheWVyLTEtYmFyLWcxIiByb2xlPSJwcmVzZW50YXRpb24iPjxwYXRoIGQ9Ik01Ni4wOSAxMDEuOCBMMTk3LjI0IDEwMS44IEwxOTcuMjQgMzE0Ljc2IEw1Ni4wOSAzMTQuNzYgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwIiAvPjxwYXRoIGQ9Ik01Ni4wOSAxMDMuMzEgTDE5Ny4yNCAxMDMuMzEgTTU2LjA5IDEwNy4zMSBMMTk3LjI0IDEwNy4zMSBNNTYuMDkgMTExLjMxIEwxOTcuMjQgMTExLjMxIE01Ni4wOSAxMTUuMzEgTDE5Ny4yNCAxMTUuMzEgTTU2LjA5IDExOS4zMSBMMTk3LjI0IDExOS4zMSBNNTYuMDkgMTIzLjMxIEwxOTcuMjQgMTIzLjMxIE01Ni4wOSAxMjcuMzEgTDE5Ny4yNCAxMjcuMzEgTTU2LjA5IDEzMS4zMSBMMTk3LjI0IDEzMS4zMSBNNTYuMDkgMTM1LjMxIEwxOTcuMjQgMTM1LjMxIE01Ni4wOSAxMzkuMzEgTDE5Ny4yNCAxMzkuMzEgTTU2LjA5IDE0My4zMSBMMTk3LjI0IDE0My4zMSBNNTYuMDkgMTQ3LjMxIEwxOTcuMjQgMTQ3LjMxIE01Ni4wOSAxNTEuMzEgTDE5Ny4yNCAxNTEuMzEgTTU2LjA5IDE1NS4zMSBMMTk3LjI0IDE1NS4zMSBNNTYuMDkgMTU5LjMxIEwxOTcuMjQgMTU5LjMxIE01Ni4wOSAxNjMuMzEgTDE5Ny4yNCAxNjMuMzEgTTU2LjA5IDE2Ny4zMSBMMTk3LjI0IDE2Ny4zMSBNNTYuMDkgMTcxLjMxIEwxOTcuMjQgMTcxLjMxIE01Ni4wOSAxNzUuMzEgTDE5Ny4yNCAxNzUuMzEgTTU2LjA5IDE3OS4zMSBMMTk3LjI0IDE3OS4zMSBNNTYuMDkgMTgzLjMxIEwxOTcuMjQgMTgzLjMxIE01Ni4wOSAxODcuMzEgTDE5Ny4yNCAxODcuMzEgTTU2LjA5IDE5MS4zMSBMMTk3LjI0IDE5MS4zMSBNNTYuMDkgMTk1LjMxIEwxOTcuMjQgMTk1LjMxIE01Ni4wOSAxOTkuMzEgTDE5Ny4yNCAxOTkuMzEgTTU2LjA5IDIwMy4zMSBMMTk3LjI0IDIwMy4zMSBNNTYuMDkgMjA3LjMxIEwxOTcuMjQgMjA3LjMxIE01Ni4wOSAyMTEuMzEgTDE5Ny4yNCAyMTEuMzEgTTU2LjA5IDIxNS4zMSBMMTk3LjI0IDIxNS4zMSBNNTYuMDkgMjE5LjMxIEwxOTcuMjQgMjE5LjMxIE01Ni4wOSAyMjMuMzEgTDE5Ny4yNCAyMjMuMzEgTTU2LjA5IDIyNy4zMSBMMTk3LjI0IDIyNy4zMSBNNTYuMDkgMjMxLjMxIEwxOTcuMjQgMjMxLjMxIE01Ni4wOSAyMzUuMzEgTDE5Ny4yNCAyMzUuMzEgTTU2LjA5IDIzOS4zMSBMMTk3LjI0IDIzOS4zMSBNNTYuMDkgMjQzLjMxIEwxOTcuMjQgMjQzLjMxIE01Ni4wOSAyNDcuMzEgTDE5Ny4yNCAyNDcuMzEgTTU2LjA5IDI1MS4zMSBMMTk3LjI0IDI1MS4zMSBNNTYuMDkgMjU1LjMxIEwxOTcuMjQgMjU1LjMxIE01Ni4wOSAyNTkuMzEgTDE5Ny4yNCAyNTkuMzEgTTU2LjA5IDI2My4zMSBMMTk3LjI0IDI2My4zMSBNNTYuMDkgMjY3LjMxIEwxOTcuMjQgMjY3LjMxIE01Ni4wOSAyNzEuMzEgTDE5Ny4yNCAyNzEuMzEgTTU2LjA5IDI3NS4zMSBMMTk3LjI0IDI3NS4zMSBNNTYuMDkgMjc5LjMxIEwxOTcuMjQgMjc5LjMxIE01Ni4wOSAyODMuMzEgTDE5Ny4yNCAyODMuMzEgTTU2LjA5IDI4Ny4zMSBMMTk3LjI0IDI4Ny4zMSBNNTYuMDkgMjkxLjMxIEwxOTcuMjQgMjkxLjMxIE01Ni4wOSAyOTUuMzEgTDE5Ny4yNCAyOTUuMzEgTTU2LjA5IDI5OS4zMSBMMTk3LjI0IDI5OS4zMSBNNTYuMDkgMzAzLjMxIEwxOTcuMjQgMzAzLjMxIE01Ni4wOSAzMDcuMzEgTDE5Ny4yNCAzMDcuMzEgTTU2LjA5IDMxMS4zMSBMMTk3LjI0IDMxMS4zMSIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjMzMzMzMzIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJidXR0IiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjwvZz48ZyBkYXRhLXZlbGx1bS1pZD0ibGF5ZXItMS1iYXItZzIiIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTIxMi45MiAxODEuNjYgTDM1NC4wNyAxODEuNjYgTDM1NC4wNyAzMTQuNzYgTDIxMi45MiAzMTQuNzYgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwIiAvPjxwYXRoIGQ9Ik0yMTIuOTIgMTgyLjA0IEwyMTMuMyAxODEuNjYgTTIxMi45MiAxODcuNyBMMjE4Ljk2IDE4MS42NiBNMjEyLjkyIDE5My4zNiBMMjI0LjYxIDE4MS42NiBNMjEyLjkyIDE5OS4wMSBMMjMwLjI3IDE4MS42NiBNMjEyLjkyIDIwNC42NyBMMjM1LjkzIDE4MS42NiBNMjEyLjkyIDIxMC4zMyBMMjQxLjU4IDE4MS42NiBNMjEyLjkyIDIxNS45OCBMMjQ3LjI0IDE4MS42NiBNMjEyLjkyIDIyMS42NCBMMjUyLjkgMTgxLjY2IE0yMTIuOTIgMjI3LjMgTDI1OC41NSAxODEuNjYgTTIxMi45MiAyMzIuOTUgTDI2NC4yMSAxODEuNjYgTTIxMi45MiAyMzguNjEgTDI2OS44NyAxODEuNjYgTTIxMi45MiAyNDQuMjcgTDI3NS41MyAxODEuNjYgTTIxMi45MiAyNDkuOTIgTDI4MS4xOCAxODEuNjYgTTIxMi45MiAyNTUuNTggTDI4Ni44NCAxODEuNjYgTTIxMi45MiAyNjEuMjQgTDI5Mi41IDE4MS42NiBNMjEyLjkyIDI2Ni45IEwyOTguMTUgMTgxLjY2IE0yMTIuOTIgMjcyLjU1IEwzMDMuODEgMTgxLjY2IE0yMTIuOTIgMjc4LjIxIEwzMDkuNDcgMTgxLjY2IE0yMTIuOTIgMjgzLjg3IEwzMTUuMTIgMTgxLjY2IE0yMTIuOTIgMjg5LjUyIEwzMjAuNzggMTgxLjY2IE0yMTIuOTIgMjk1LjE4IEwzMjYuNDQgMTgxLjY2IE0yMTIuOTIgMzAwLjg0IEwzMzIuMDkgMTgxLjY2IE0yMTIuOTIgMzA2LjQ5IEwzMzcuNzUgMTgxLjY2IE0yMTIuOTIgMzEyLjE1IEwzNDMuNDEgMTgxLjY2IE0yMTUuOTcgMzE0Ljc2IEwzNDkuMDYgMTgxLjY2IE0yMjEuNjIgMzE0Ljc2IEwzNTQuMDcgMTgyLjMxIE0yMjcuMjggMzE0Ljc2IEwzNTQuMDcgMTg3Ljk3IE0yMzIuOTQgMzE0Ljc2IEwzNTQuMDcgMTkzLjYzIE0yMzguNTkgMzE0Ljc2IEwzNTQuMDcgMTk5LjI4IE0yNDQuMjUgMzE0Ljc2IEwzNTQuMDcgMjA0Ljk0IE0yNDkuOTEgMzE0Ljc2IEwzNTQuMDcgMjEwLjYgTTI1NS41NyAzMTQuNzYgTDM1NC4wNyAyMTYuMjYgTTI2MS4yMiAzMTQuNzYgTDM1NC4wNyAyMjEuOTEgTTI2Ni44OCAzMTQuNzYgTDM1NC4wNyAyMjcuNTcgTTI3Mi41NCAzMTQuNzYgTDM1NC4wNyAyMzMuMjMgTTI3OC4xOSAzMTQuNzYgTDM1NC4wNyAyMzguODggTTI4My44NSAzMTQuNzYgTDM1NC4wNyAyNDQuNTQgTTI4OS41MSAzMTQuNzYgTDM1NC4wNyAyNTAuMiBNMjk1LjE2IDMxNC43NiBMMzU0LjA3IDI1NS44NSBNMzAwLjgyIDMxNC43NiBMMzU0LjA3IDI2MS41MSBNMzA2LjQ4IDMxNC43NiBMMzU0LjA3IDI2Ny4xNyBNMzEyLjEzIDMxNC43NiBMMzU0LjA3IDI3Mi44MiBNMzE3Ljc5IDMxNC43NiBMMzU0LjA3IDI3OC40OCBNMzIzLjQ1IDMxNC43NiBMMzU0LjA3IDI4NC4xNCBNMzI5LjEgMzE0Ljc2IEwzNTQuMDcgMjg5Ljc5IE0zMzQuNzYgMzE0Ljc2IEwzNTQuMDcgMjk1LjQ1IE0zNDAuNDIgMzE0Ljc2IEwzNTQuMDcgMzAxLjExIE0zNDYuMDcgMzE0Ljc2IEwzNTQuMDcgMzA2Ljc3IE0zNTEuNzMgMzE0Ljc2IEwzNTQuMDcgMzEyLjQyIiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PC9nPjxnIGRhdGEtdmVsbHVtLWlkPSJsYXllci0xLWJhci1nMyIgcm9sZT0icHJlc2VudGF0aW9uIj48cGF0aCBkPSJNMzY5Ljc1IDIxLjk1IEw1MTAuOSAyMS45NSBMNTEwLjkgMzE0Ljc2IEwzNjkuNzUgMzE0Ljc2IFoiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMCIgLz48cGF0aCBkPSJNMzcyLjI1IDMxNC43NiBMMzcyLjI1IDIxLjk1IE0zNzYuMjUgMzE0Ljc2IEwzNzYuMjUgMjEuOTUgTTM4MC4yNSAzMTQuNzYgTDM4MC4yNSAyMS45NSBNMzg0LjI1IDMxNC43NiBMMzg0LjI1IDIxLjk1IE0zODguMjUgMzE0Ljc2IEwzODguMjUgMjEuOTUgTTM5Mi4yNSAzMTQuNzYgTDM5Mi4yNSAyMS45NSBNMzk2LjI1IDMxNC43NiBMMzk2LjI1IDIxLjk1IE00MDAuMjUgMzE0Ljc2IEw0MDAuMjUgMjEuOTUgTTQwNC4yNSAzMTQuNzYgTDQwNC4yNSAyMS45NSBNNDA4LjI1IDMxNC43NiBMNDA4LjI1IDIxLjk1IE00MTIuMjUgMzE0Ljc2IEw0MTIuMjUgMjEuOTUgTTQxNi4yNSAzMTQuNzYgTDQxNi4yNSAyMS45NSBNNDIwLjI1IDMxNC43NiBMNDIwLjI1IDIxLjk1IE00MjQuMjUgMzE0Ljc2IEw0MjQuMjUgMjEuOTUgTTQyOC4yNSAzMTQuNzYgTDQyOC4yNSAyMS45NSBNNDMyLjI1IDMxNC43NiBMNDMyLjI1IDIxLjk1IE00MzYuMjUgMzE0Ljc2IEw0MzYuMjUgMjEuOTUgTTQ0MC4yNSAzMTQuNzYgTDQ0MC4yNSAyMS45NSBNNDQ0LjI1IDMxNC43NiBMNDQ0LjI1IDIxLjk1IE00NDguMjUgMzE0Ljc2IEw0NDguMjUgMjEuOTUgTTQ1Mi4yNSAzMTQuNzYgTDQ1Mi4yNSAyMS45NSBNNDU2LjI1IDMxNC43NiBMNDU2LjI1IDIxLjk1IE00NjAuMjUgMzE0Ljc2IEw0NjAuMjUgMjEuOTUgTTQ2NC4yNSAzMTQuNzYgTDQ2NC4yNSAyMS45NSBNNDY4LjI1IDMxNC43NiBMNDY4LjI1IDIxLjk1IE00NzIuMjUgMzE0Ljc2IEw0NzIuMjUgMjEuOTUgTTQ3Ni4yNSAzMTQuNzYgTDQ3Ni4yNSAyMS45NSBNNDgwLjI1IDMxNC43NiBMNDgwLjI1IDIxLjk1IE00ODQuMjUgMzE0Ljc2IEw0ODQuMjUgMjEuOTUgTTQ4OC4yNSAzMTQuNzYgTDQ4OC4yNSAyMS45NSBNNDkyLjI1IDMxNC43NiBMNDkyLjI1IDIxLjk1IE00OTYuMjUgMzE0Ljc2IEw0OTYuMjUgMjEuOTUgTTUwMC4yNSAzMTQuNzYgTDUwMC4yNSAyMS45NSBNNTA0LjI1IDMxNC43NiBMNTA0LjI1IDIxLjk1IE01MDguMjUgMzE0Ljc2IEw1MDguMjUgMjEuOTUiIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzMzMzMzMyIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0iYnV0dCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PC9nPjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0iYXhpcy15LTEiPjxnIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTQ4LjI1IDMxNC43NiBMNDIuNTggMzE0Ljc2IE00OC4yNSAyMzQuOSBMNDIuNTggMjM0LjkgTTQ4LjI1IDE1NS4wNCBMNDIuNTggMTU1LjA0IE00OC4yNSA3NS4xOSBMNDIuNTggNzUuMTkiIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzMzMzMzMyIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0iYnV0dCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PHRleHQgeD0iMTAuMjcwNjY5MjkxMzM4NTgzIiB5PSIzMDcuNDUzODMzOTI0OTQ2NzYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgMjkuNjU5Nzc1IDcuMzA1OTM2KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0iZW5kIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+MDwvdGV4dD48dGV4dCB4PSIxMC4yNzA2NjkyOTEzMzg1ODMiIHk9IjIyNy41OTU2OTUyNDMxNDI0MiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSAyOS42NTk3NzUgNy4zMDU5MzYpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJlbmQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj4zPC90ZXh0Pjx0ZXh0IHg9IjEwLjI3MDY2OTI5MTMzODU4MyIgeT0iMTQ3LjczNzU1NjU2MTMzODA3IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDI5LjY1OTc3NSA3LjMwNTkzNikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9ImVuZCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPjY8L3RleHQ+PHRleHQgeD0iMTAuMjcwNjY5MjkxMzM4NTgzIiB5PSI2Ny44Nzk0MTc4Nzk1MzM3MiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSAyOS42NTk3NzUgNy4zMDU5MzYpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJlbmQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj45PC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0iYXhpcy14LTMiPjxnIHJvbGU9InByZXNlbnRhdGlvbiI+PHBhdGggZD0iTTEyNi42NiAzMjkuNCBMMTI2LjY2IDMzNS4wNyBNMjgzLjQ5IDMyOS40IEwyODMuNDkgMzM1LjA3IE00NDAuMzMgMzI5LjQgTDQ0MC4zMyAzMzUuMDciIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzMzMzMzMyIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0iYnV0dCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48L2c+PHRleHQgeD0iNzguNDE2NDc2MDMzMzg5NjYiIHk9IjguMzE0OTYwNjI5OTIxMjYiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNDguMjQ1NDAzIDMyOS40MDA0MikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9InRleHQtYmVmb3JlLWVkZ2UiPkE8L3RleHQ+PHRleHQgeD0iMjM1LjI0OTQyODEwMDE2ODk4IiB5PSI4LjMxNDk2MDYyOTkyMTI2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDQ4LjI0NTQwMyAzMjkuNDAwNDIpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJ0ZXh0LWJlZm9yZS1lZGdlIj5CPC90ZXh0Pjx0ZXh0IHg9IjM5Mi4wODIzODAxNjY5NDgzIiB5PSI4LjMxNDk2MDYyOTkyMTI2IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDQ4LjI0NTQwMyAzMjkuNDAwNDIpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGRvbWluYW50LWJhc2VsaW5lPSJ0ZXh0LWJlZm9yZS1lZGdlIj5DPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0iYXhpcy10aXRsZS15Ij48dGV4dCB4PSIxMS4xNzY5MTkyOTEzMzg1ODIiIHk9IjE2MS4wNDcyNDYzNDE2Mzg3OCIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA3LjMwNTkzNiA3LjMwNTkzNikgcm90YXRlKC05MCAxMS4xNzY5MTkyOTEzMzg1ODIgMTYxLjA0NzI0NjM0MTYzODc4KSIgZmlsbD0iIzAwMDAwMCIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjE0LjY2NjY2NjY2NjY2NjY2NiIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPm48L3RleHQ+PC9nPjxnIGRhdGEtdmVsbHVtLXBhbmVsPSJheGlzLXRpdGxlLXgiPjx0ZXh0IHg9IjIzNS4yNDk0MjgxMDAxNjg5OCIgeT0iMTEuMTc2OTE5MjkxMzM4NTc4IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDQ4LjI0NTQwMyAzNTQuMzQwMjQpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTQuNjY2NjY2NjY2NjY2NjY2IiB0ZXh0LWFuY2hvcj0ibWlkZGxlIiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+Z3JwPC90ZXh0PjwvZz48ZyBkYXRhLXZlbGx1bS1wYW5lbD0ibGVnZW5kIj48dGV4dCB4PSIwIiB5PSIxMi4wMzM3NTk4NDI1MTk2ODQiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTI2LjMwMzM0IDEwNC4xMDEyMSkiIGZpbGw9IiMwMDAwMDAiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMy4zMzMzMzMzMzMzMzMzMzQiIHRleHQtYW5jaG9yPSJzdGFydCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPmdycDwvdGV4dD48cGF0aCBkPSJNNTMxLjk3IDEyNi44IEw1NDcuMDkgMTI2LjggTDU0Ny4wOSAxNDEuOTIgTDUzMS45NyAxNDEuOTIgWiIgZmlsbD0iI2ViZWJlYiIgLz48cGF0aCBkPSJNNTMxLjk3IDEyNi44IEw1NDcuMDkgMTI2LjggTDU0Ny4wOSAxNDEuOTIgTDUzMS45NyAxNDEuOTIgWiIgZmlsbD0iIzJmNDg1OCIgLz48dGV4dCB4PSIwIiB5PSIxMC4yMDQ3MjQ0MDk0NDg4MiIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NTIuNzYgMTI0LjE1NzQ4KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ic3RhcnQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5BPC90ZXh0PjxwYXRoIGQ9Ik01MzEuOTcgMTQ3LjIxIEw1NDcuMDkgMTQ3LjIxIEw1NDcuMDkgMTYyLjMzIEw1MzEuOTcgMTYyLjMzIFoiIGZpbGw9IiNlYmViZWIiIC8+PHBhdGggZD0iTTUzMS45NyAxNDcuMjEgTDU0Ny4wOSAxNDcuMjEgTDU0Ny4wOSAxNjIuMzMgTDUzMS45NyAxNjIuMzMgWiIgZmlsbD0iIzAwNzJiMiIgLz48dGV4dCB4PSIwIiB5PSIxMC4yMDQ3MjQ0MDk0NDg4MTkiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUyLjc2IDE0NC41NjY5MykiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9InN0YXJ0IiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+QjwvdGV4dD48cGF0aCBkPSJNNTMxLjk3IDE2Ny42MiBMNTQ3LjA5IDE2Ny42MiBMNTQ3LjA5IDE4Mi43NCBMNTMxLjk3IDE4Mi43NCBaIiBmaWxsPSIjZWJlYmViIiAvPjxwYXRoIGQ9Ik01MzEuOTcgMTY3LjYyIEw1NDcuMDkgMTY3LjYyIEw1NDcuMDkgMTgyLjc0IEw1MzEuOTcgMTgyLjc0IFoiIGZpbGw9IiMwMDllNzMiIC8+PHRleHQgeD0iMCIgeT0iMTAuMjA0NzI0NDA5NDQ4ODIyIiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDU1Mi43NiAxNjQuOTc2MzgpIiBmaWxsPSIjMzMzMzMzIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTIiIHRleHQtYW5jaG9yPSJzdGFydCIgZG9taW5hbnQtYmFzZWxpbmU9ImNlbnRyYWwiPkM8L3RleHQ+PHRleHQgeD0iMCIgeT0iMTIuMDMzNzU5ODQyNTE5Njg0IiB0cmFuc2Zvcm09Im1hdHJpeCgxIDAgMCAxIDUyNi4zMDMzNCAxOTguNjE0MTcpIiBmaWxsPSIjMDAwMDAwIiBmaWxsLW9wYWNpdHk9IjEiIGZvbnQtZmFtaWx5PSImIzM5O0RlamFWdSBTYW5zJiMzOTssIHNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTMuMzMzMzMzMzMzMzMzMzM0IiB0ZXh0LWFuY2hvcj0ic3RhcnQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5ncnA8L3RleHQ+PHBhdGggZD0iTTUzMS45NyAyMjEuMzIgTDU0Ny4wOSAyMjEuMzIgTDU0Ny4wOSAyMzYuNDMgTDUzMS45NyAyMzYuNDMgWiIgZmlsbD0iI2ViZWJlYiIgLz48cGF0aCBkPSJNNTI4LjE2IDIyMC4xIEw1NTAuOTEgMjIwLjEgTDU1MC45MSAyMzcuNjUgTDUyOC4xNiAyMzcuNjUgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwIiAvPjxwYXRoIGQ9Ik01MjguMTYgMjIyLjY3IEw1NTAuOTEgMjIyLjY3IE01MjguMTYgMjI2LjY3IEw1NTAuOTEgMjI2LjY3IE01MjguMTYgMjMwLjY3IEw1NTAuOTEgMjMwLjY3IE01MjguMTYgMjM0LjY3IEw1NTAuOTEgMjM0LjY3IiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PHBhdGggZD0iTTUyOC4xNiAyMjAuMSBMNTUwLjkxIDIyMC4xIEw1NTAuOTEgMjM3LjY1IEw1MjguMTYgMjM3LjY1IFoiIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzhjOGM4YyIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PHRleHQgeD0iMCIgeT0iMTAuMjA0NzI0NDA5NDQ4ODIiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUyLjc2IDIxOC42NzA0NCkiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9InN0YXJ0IiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+QTwvdGV4dD48cGF0aCBkPSJNNTMxLjk3IDI0MS43MyBMNTQ3LjA5IDI0MS43MyBMNTQ3LjA5IDI1Ni44NCBMNTMxLjk3IDI1Ni44NCBaIiBmaWxsPSIjZWJlYmViIiAvPjxwYXRoIGQ9Ik01MjguMTYgMjQwLjUxIEw1NTAuOTEgMjQwLjUxIEw1NTAuOTEgMjU4LjA2IEw1MjguMTYgMjU4LjA2IFoiIGZpbGw9IiNmZmZmZmYiIGZpbGwtb3BhY2l0eT0iMCIgLz48cGF0aCBkPSJNNTI4LjE2IDI0Mi44OCBMNTMwLjUzIDI0MC41MSBNNTI4LjE2IDI0OC41NCBMNTM2LjE5IDI0MC41MSBNNTI4LjE2IDI1NC4yIEw1NDEuODUgMjQwLjUxIE01MjkuOTUgMjU4LjA2IEw1NDcuNSAyNDAuNTEgTTUzNS42MSAyNTguMDYgTDU1MC45MSAyNDIuNzYgTTU0MS4yNiAyNTguMDYgTDU1MC45MSAyNDguNDIgTTU0Ni45MiAyNTguMDYgTDU1MC45MSAyNTQuMDciIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzMzMzMzMyIgc3Ryb2tlLXdpZHRoPSIxIiBzdHJva2UtbGluZWNhcD0iYnV0dCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48cGF0aCBkPSJNNTI4LjE2IDI0MC41MSBMNTUwLjkxIDI0MC41MSBMNTUwLjkxIDI1OC4wNiBMNTI4LjE2IDI1OC4wNiBaIiBmaWxsPSJub25lIiBzdHJva2U9IiM4YzhjOGMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9InJvdW5kIiBzdHJva2UtbGluZWpvaW49InJvdW5kIiAvPjx0ZXh0IHg9IjAiIHk9IjEwLjIwNDcyNDQwOTQ0ODgxOSIgdHJhbnNmb3JtPSJtYXRyaXgoMSAwIDAgMSA1NTIuNzYgMjM5LjA3OTg4KSIgZmlsbD0iIzMzMzMzMyIgZmlsbC1vcGFjaXR5PSIxIiBmb250LWZhbWlseT0iJiMzOTtEZWphVnUgU2FucyYjMzk7LCBzYW5zLXNlcmlmIiBmb250LXNpemU9IjEyIiB0ZXh0LWFuY2hvcj0ic3RhcnQiIGRvbWluYW50LWJhc2VsaW5lPSJjZW50cmFsIj5CPC90ZXh0PjxwYXRoIGQ9Ik01MzEuOTcgMjYyLjEzIEw1NDcuMDkgMjYyLjEzIEw1NDcuMDkgMjc3LjI1IEw1MzEuOTcgMjc3LjI1IFoiIGZpbGw9IiNlYmViZWIiIC8+PHBhdGggZD0iTTUyOC4xNiAyNjAuOTIgTDU1MC45MSAyNjAuOTIgTDU1MC45MSAyNzguNDcgTDUyOC4xNiAyNzguNDcgWiIgZmlsbD0iI2ZmZmZmZiIgZmlsbC1vcGFjaXR5PSIwIiAvPjxwYXRoIGQ9Ik01MzAuMyAyNzguNDcgTDUzMC4zIDI2MC45MiBNNTM0LjMgMjc4LjQ3IEw1MzQuMyAyNjAuOTIgTTUzOC4zIDI3OC40NyBMNTM4LjMgMjYwLjkyIE01NDIuMyAyNzguNDcgTDU0Mi4zIDI2MC45MiBNNTQ2LjMgMjc4LjQ3IEw1NDYuMyAyNjAuOTIgTTU1MC4zIDI3OC40NyBMNTUwLjMgMjYwLjkyIiBmaWxsPSJub25lIiBzdHJva2U9IiMzMzMzMzMiIHN0cm9rZS13aWR0aD0iMSIgc3Ryb2tlLWxpbmVjYXA9ImJ1dHQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiIC8+PHBhdGggZD0iTTUyOC4xNiAyNjAuOTIgTDU1MC45MSAyNjAuOTIgTDU1MC45MSAyNzguNDcgTDUyOC4xNiAyNzguNDcgWiIgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjOGM4YzhjIiBzdHJva2Utd2lkdGg9IjEiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIgc3Ryb2tlLWxpbmVqb2luPSJyb3VuZCIgLz48dGV4dCB4PSIwIiB5PSIxMC4yMDQ3MjQ0MDk0NDg4MjIiIHRyYW5zZm9ybT0ibWF0cml4KDEgMCAwIDEgNTUyLjc2IDI1OS40ODkzMikiIGZpbGw9IiMzMzMzMzMiIGZpbGwtb3BhY2l0eT0iMSIgZm9udC1mYW1pbHk9IiYjMzk7RGVqYVZ1IFNhbnMmIzM5Oywgc2Fucy1zZXJpZiIgZm9udC1zaXplPSIxMiIgdGV4dC1hbmNob3I9InN0YXJ0IiBkb21pbmFudC1iYXNlbGluZT0iY2VudHJhbCI+QzwvdGV4dD48L2c+PC9nPjwvZz48L3N2Zz4=)

Now each bar is distinguished by hatch *and* colour: the plot survives
the CVD preview above, and
[`plot_lint()`](https://r-vellum.github.io/vellumplot/reference/plot_lint.md)’s
contrast rule has less to complain about.

## The interactive widget

A static image with alt text is enough for a picture, but an
*interactive* chart must also be operable and explorable without a
mouse.
[`vellumwidget::as_widget()`](https://r-vellum.github.io/vellumwidget/reference/as_widget.html)
(accessibility on by default, `a11y = TRUE`) makes the widget a
first-class interactive chart:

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

- vellum’s [*The scene
  contract*](https://r-vellum.github.io/vellum/articles/scene-contract.html)
  article: the SVG/PDF a11y attributes and the additivity invariant,
  from the emitter’s side.
- vellumwidget’s interactivity article: the widget’s full keyboard and
  screen-reader model.
