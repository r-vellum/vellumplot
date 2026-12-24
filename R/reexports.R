# Functions vellumplot re-exports from vellum unchanged. Thin wrappers
# (`vl_md <- function(text) vellum::vl_md(text)`) would be distinct objects, so
# attaching both packages (as `library(vellumverse)` does) reported
# each one as a conflict. Re-exporting the vellum object itself keeps the name
# available with vellumplot alone and makes the two identical. The topics below
# keep vellumplot's own documentation for them; they carry no \usage because the
# functions are vellum's (see the linked vellum reference for the signatures).
#
# vellum's old, unprefixed names (`md`, `tex`, `sketch`, ...) are re-exported
# alongside the `vl_` ones until vellum removes them, so scripts that attach
# only vellumplot keep working; vellum's own deprecation message tells their
# users the new name.

#' Rich-text labels
#'
#' `vl_md(text)` builds a rich-text label from a markdown subset: `**bold**`,
#' `*italic*` / `_italic_`, `^superscript^`, `~subscript~`, a colour span
#' `[text]{#c00}`, and inline math `$...$` (see [vl_tex()]). It is [vellum::vl_md()],
#' re-exported. The result can be used
#' anywhere vellumplot draws a *title*: [labs()] (`title` / `subtitle` /
#' `caption` / `tag` / `x` / `y` / `color`) and `scale_*(name = )`.
#' Per-element rich labels go in `mark_text()` as a list, one per row.
#'
#' `text` is a length-one markdown string; the result is a `vellum_md_label`
#' object accepted by [vellum::vl_text_grob()]. See [vellum::vl_md()] for the
#' full reference. `md()` is vellum's old name for it, deprecated there.
#'
#' @examples
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg) |>
#'   labs(title = vl_md("**Fuel** economy"), y = vl_md("Efficiency (mi gal^-1^)"))
#' @name vl_md
#' @aliases md
#' @importFrom vellum vl_md md
#' @export vl_md md
NULL

#' Math labels
#'
#' `vl_tex()` builds a label from TeX math notation and `vl_plotmath()` from
#' R's plotmath notation (as ggplot2's `parse = TRUE` reads it); `vl_tex()`
#' also takes plotmath unevaluated, `vl_tex(quote(x[i]^2))`. They are
#' [vellum::vl_tex()] and [vellum::vl_plotmath()], re-exported. `tex()` and
#' `plotmath()` are vellum's old names for them, deprecated there. A math
#' label goes wherever a [vl_md()]
#' label does: [labs()] titles, scale names, discrete scale `labels =`
#' (a list, one label per key), `mark_text()` and `mark_label()` labels (one
#' label, or a list with one per row; or `parse = TRUE` to parse a column),
#' facet strips through [label_parsed()], and [annotate()]. [vl_md()] labels can
#' carry inline math between `$` signs. The formula is typeset by vellum, the
#' same in PNG, SVG and PDF. Alt text ([plot_alt()]) and the SVG's accessible
#' `<title>`/`<desc>` read a math title as plain text instead (Greek letters
#' and common symbols as Unicode: `vl_tex("\\alpha^{2}")` reads "α^2"); the
#' widget's tooltips show its TeX source.
#'
#' @examples
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg) |>
#'   labs(
#'     title = vl_md("Fuel use against weight, $\\hat{y} = \\beta_0 + \\beta_1 x$"),
#'     x = vl_tex("w\\ (10^3\\,\\mathrm{lb})"),
#'     y = vl_plotmath("mpg ~ (mi~gal^-1)")
#'   )
#' @name vl_tex
#' @aliases vl_plotmath tex plotmath
#' @importFrom vellum vl_tex vl_plotmath tex plotmath
#' @export vl_tex vl_plotmath tex plotmath
NULL

#' Gradient fill paints
#'
#' `vl_linear_gradient()` and `vl_radial_gradient()` are
#' [vellum::vl_linear_gradient()] and [vellum::vl_radial_gradient()],
#' re-exported; `linear_gradient()` and `radial_gradient()` are vellum's old
#' names for them, deprecated there. A gradient is an unscaled *value* for the
#' `fill` aesthetic: pass it directly, e.g.
#' `mark_area(x = t, y = y, fill = vl_linear_gradient(c("#00e5ff", "#00e5ff00")))`,
#' and the filled region (area / ribbon / bar) is painted with the paint as a
#' single grob. Use `"transparent"` (or an `"#RRGGBB00"` colour) as a stop to
#' fade out --- the "glow fade under a line" look. A gradient cannot be
#' *mapped* to a data column (it is one paint per region).
#'
#' Both take `colours` and optional `stops`. A linear gradient's
#' `x1`/`y1`/`x2`/`y2` (in `units`, `"npc"` by default) set its direction; a
#' radial gradient takes `cx`/`cy`/`r` plus the optional focal circle
#' `fx`/`fy`/`fr`. Both also take `extend` and `interpolation` (`"srgb"`
#' default, or `"oklab"` / `"oklch"` to blend the stops perceptually ---
#' `"oklch"` additionally preserves chroma by rotating hue). Each returns a
#' `vellum_gradient` object usable as a `fill` value. See
#' [vellum::vl_linear_gradient()] / [vellum::vl_radial_gradient()] for the
#' full reference.
#'
#' @seealso [glow()], [theme_cyberpunk()]
#' @examples
#' df <- data.frame(x = 1:20, y = cumsum(abs(rnorm(20))))
#' vplot(df) |>
#'   mark_area(x = x, y = y, fill = vl_linear_gradient(c("#00e5ff", "#00e5ff00"),
#'     x1 = 0, y1 = 1, x2 = 0, y2 = 0))
#' @name gradients
#' @aliases vl_linear_gradient vl_radial_gradient linear_gradient radial_gradient
#' @importFrom vellum vl_linear_gradient vl_radial_gradient
#' @importFrom vellum linear_gradient radial_gradient
#' @export vl_linear_gradient vl_radial_gradient linear_gradient radial_gradient
NULL

#' Custom tiling-pattern fill
#'
#' `vl_pattern()` is [vellum::vl_pattern()], re-exported, for building a
#' pattern fill from an arbitrary tile grob when the ready-made
#' [pattern_stripe()] family does not fit. Like a gradient, the result (a
#' `vellum_pattern` object) is an unscaled `fill` *value*. It takes the tile
#' `grob`, the tile `width` / `height` and anchor `x` / `y` in `units`, and
#' `extend`; see [vellum::vl_pattern()] for the full reference.
#'
#' @seealso [pattern_stripe()], [vl_linear_gradient()]
#' @examples
#' dots <- vellum::vl_circle_grob(r = 0.25, gp = vellum::vl_gpar(fill = "grey30"))
#' vl_pattern(dots, width = 0.08, height = 0.08)
#' @name vl_pattern
#' @importFrom vellum vl_pattern
#' @export vl_pattern
NULL

#' Hand-drawn ("sketch") rendering
#'
#' `vl_sketch()` is [vellum::vl_sketch()], re-exported --- the one vocabulary
#' vellumplot speaks for the hand-drawn look (wobbly outlines, hachure fills, à
#' la [Rough.js](https://roughjs.com)). `sketch()` is vellum's old name for
#' it, deprecated there. Pass a `vl_sketch()` value to any mark's
#' `sketch =` argument, to an [element_line()] / [element_rect()] `sketch =`
#' slot, or set it plot-wide with [theme_sketch()]:
#'
#' ```r
#' vplot(mpg) |> mark_point(x = displ, y = hwy, sketch = vl_sketch(roughness = 1.2))
#' ```
#'
#' Sketch is a geometry property, not a layer [effect][glow]: it perturbs the
#' mark itself (its wobble is generated natively in the vellum engine, so it is
#' exact, cross-backend, and works in PDF), rather than compositing extra copies.
#' Text is never sketched --- pair a handwriting `family` with it for a fully
#' hand-drawn plot.
#'
#' Resolution is most-specific-wins: a mark's `sketch =` beats an element slot,
#' which beats the plot-wide [theme_sketch()] default. At any level `sketch = NA`
#' (or `FALSE`) forces that element crisp, overriding a broader default;
#' `sketch = NULL` inherits.
#'
#' Its arguments are the sketch parameters of [vellum::vl_sketch()] ---
#' `roughness`, `bowing`, `fill_style`, `fill_weight`, `hachure_angle`,
#' `hachure_gap`, `curve_tightness`, `disable_multi_stroke`,
#' `preserve_vertices`, `seed`; see there for defaults. It returns a
#' `vellum_sketch` object.
#'
#' @seealso [theme_sketch()], [mark_point()], [element_line()]
#' @examples
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, sketch = vl_sketch(roughness = 1.5, seed = 7))
#' @name vl_sketch
#' @aliases sketch
#' @importFrom vellum vl_sketch sketch
#' @export vl_sketch sketch
NULL

#' Multi-page PDFs and batch rendering
#'
#' `vl_pdf_pages()` writes several plots into one PDF, one plot per page: a
#' report, a slide deck, or one page per facet. `vl_render_all()` renders a
#' list of plots to separate files across CPU cores: small multiples, a batch
#' export, one file per group. Both are vellum's, re-exported; they take
#' plots, compositions and tables as they take vellum scenes, and can be
#' mixed with them. See [vellum::vl_pdf_pages()] and [vellum::vl_render_all()]
#' for the arguments.
#'
#' Given a single faceted plot instead of a list, each splits it into one page
#' per facet cell: the facet is dropped, the data filtered to the cell, its
#' label used as the title unless the plot has one, and each page trains its
#' own scales. The pages are named after their cells, so
#' `vl_render_all(faceted, dir)` writes one `<cell>.png` per cell. Inside a
#' list, a faceted plot stays one page.
#'
#' `pdf_pages()` and `render_all()` are vellum's old names for them, deprecated
#' there.
#'
#' @seealso [render_plot()] for a single file.
#' @examples
#' p1 <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
#' p2 <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
#' vl_pdf_pages(list(p1, p2), tempfile(fileext = ".pdf"))
#'
#' # one page per facet cell:
#' faceted <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> facet_wrap(~cyl)
#' vl_pdf_pages(faceted, tempfile(fileext = ".pdf"))
#'
#' plots <- list(
#'   wt = vplot(mtcars) |> mark_point(x = wt, y = mpg),
#'   hp = vplot(mtcars) |> mark_point(x = hp, y = mpg)
#' )
#' vl_render_all(plots, tempdir())
#' @name documents
#' @aliases vl_pdf_pages vl_render_all pdf_pages render_all
#' @importFrom vellum vl_pdf_pages vl_render_all pdf_pages render_all
#' @export vl_pdf_pages vl_render_all pdf_pages render_all
NULL
