# Render a plot to a file

Compiles a
[PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md)
into a
[`vellum::vl_scene()`](https://r-vellum.github.io/vellum/reference/vl_scene.html)
and writes it, the counterpart of
[`ggplot2::ggsave()`](https://ggplot2.tidyverse.org/reference/ggsave.html).
The output format is taken from the file extension:

## Usage

``` r
render_plot(
  plot,
  path,
  text = "native",
  dpi = NULL,
  cvd = "none",
  width = NULL,
  height = NULL,
  units = c("in", "cm", "mm", "px"),
  scale = 1,
  quality = 90
)
```

## Arguments

- plot:

  A
  [PlotSpec](https://r-vellum.github.io/vellumplot/reference/PlotSpec.md),
  a composition, a
  [`vtable()`](https://r-vellum.github.io/vellumplot/reference/vtable.md),
  or an animation from
  [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md).
  A plot wrapped in
  [`free()`](https://r-vellum.github.io/vellumplot/reference/free.md) is
  drawn as the plot. Anything else vellum renders also works, as in
  [`plot_svg()`](https://r-vellum.github.io/vellumplot/reference/plot_svg.md):
  a ggplot or a grid grob (converted at 7 by 7 inches, see
  [`vellum::as_vellum()`](https://r-vellum.github.io/vellum/reference/as_vellum.html))
  or a vellum scene, drawn at its own size.

- path:

  Output file path; its extension picks the format.

- text:

  For SVG and PowerPoint output, how text is written: `"native"`
  (default) for selectable, editable text, `"outline"` for glyph
  outlines (see
  [`vellum::vl_render()`](https://r-vellum.github.io/vellum/reference/vl_scene.html)).
  Ignored for raster output.

- dpi:

  Output resolution in dots per inch. `NULL` (default) uses the plot's
  authored resolution (set on
  [`vplot()`](https://r-vellum.github.io/vellumplot/reference/vplot.md));
  a number overrides it for this render, so the PNG's pixel dimensions
  become `width * dpi` by `height * dpi`. Ignored by `.svg`, `.pdf` and
  `.pptx`, which are resolution-independent, except to convert a size in
  pixels.

- cvd:

  Colour-vision-deficiency simulation for a raster render: one of
  `"none"` (default), `"protanopia"`, `"deuteranopia"`, `"tritanopia"`,
  or `"achromatopsia"`. Use it to preview how a palette reads for a
  colour-blind viewer (pair with
  [`plot_lint()`](https://r-vellum.github.io/vellumplot/reference/plot_lint.md),
  which flags low contrast, and
  [`scale_pattern()`](https://r-vellum.github.io/vellumplot/reference/scale_pattern.md)
  /
  [`pattern_hatch()`](https://r-vellum.github.io/vellumplot/reference/pattern_hatch.md),
  which add a redundant non-colour encoding). Simulation is raster-only:
  a `.svg`, `.pdf`, `.pptx` or `.html` file is written unsimulated, with
  a warning. An `.html` widget also ignores `text`, and `dpi` except to
  convert a size in pixels, with the same warning.

- width, height:

  The figure's size in `units`, replacing the plot's own for this file.
  `NULL` (default) keeps the plot's.

- units:

  The units of `width` and `height`: `"in"` (default), `"cm"`, `"mm"` or
  `"px"`.

- scale:

  Resolution multiplier (default `1`); see *Size*.

- quality:

  JPEG quality, a whole number from 1 (smallest file) to 100 (best
  picture). The default, 90, is higher than the 75 of `ggsave()`'s JPEG
  devices: at 90 and above the colour is not subsampled, so thin
  coloured lines and small text keep their colour. Ignored, and not
  checked, for other formats (see
  [`vellum::vl_render()`](https://r-vellum.github.io/vellum/reference/vl_scene.html)).

## Value

`path`, invisibly.

## Details

- `.png` and `.tif`/`.tiff`: a raster at `dpi`. A TIFF is RGB on an
  opaque background (the form journals ask for) and RGBA otherwise.

- `.jpg`/`.jpeg`: the same raster, compressed lossily at `quality`, for
  the journals and upload forms that ask for JPEG. JPEG has no
  transparency, so a transparent background is flattened on white.

- `.svg` and `.pdf`: vector output, at the plot's physical size.

- `.pptx`: a one-slide PowerPoint file of editable shapes at the plot's
  size, with no other package needed. For several slides use
  [`vellum::vl_pptx_pages()`](https://r-vellum.github.io/vellum/reference/vl_pptx_pages.html),
  and to place a plot on a slide of an officer deck wrap it in
  [`vellum::vl_as_dml()`](https://r-vellum.github.io/vellum/reference/vl_as_dml.html)
  for `officer::ph_with()`.

- `.html`: the interactive widget of vellumwidget's `as_widget()`, with
  tooltips, selection and pan/zoom, as a stand-alone page. It needs the
  vellumwidget package, and pandoc (which RStudio and Quarto ship) to
  inline the JavaScript into one file; without pandoc the JavaScript
  goes into a `_files` folder that must travel with the page.

- `.gif`, `.apng`, and `.png` or `.svg` given an animation: an animation
  from
  [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  is written by
  [`anim_save()`](https://r-vellum.github.io/vellumplot/reference/anim_save.md).
  A plot with a transition (from
  [`transition_states()`](https://r-vellum.github.io/vellumplot/reference/transition_states.md)
  and friends) written to `.gif` or `.apng` is animated with
  [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)'s
  defaults first, at the `width`, `height`, `dpi` and `scale` given
  here; call
  [`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
  yourself to set the frames. Written to any other format, such a plot
  is a still that draws all of its states at once, and `render_plot()`
  warns (class `vellumplot_still_transition`), as
  [`plot_svg()`](https://r-vellum.github.io/vellumplot/reference/plot_svg.md),
  printing and knitting do; use
  [`anim_frame()`](https://r-vellum.github.io/vellumplot/reference/anim_frame.md)
  for a still of one frame.

Prefer PNG or TIFF to JPEG where you can: they are lossless, and a
plot's flat colours and sharp edges are what JPEG compresses worst.
Video (`.mp4`, `.webm`, `.mov`) and animated WebP are not written; see
[`anim_save()`](https://r-vellum.github.io/vellumplot/reference/anim_save.md)
for how to convert a GIF or APNG.

[`vellum::vl_render()`](https://r-vellum.github.io/vellum/reference/vl_scene.html)
also works on a plot directly, dispatching through the
`as_vellum_scene()` seam.

## Size

A plot is laid out at its own `width` and `height` (set in
[`vplot()`](https://r-vellum.github.io/vellumplot/reference/vplot.md), 6
by 4 inches unless given), and `width` and `height` here replace them
for this file, in `units`. The size changes the layout: text keeps its
point size, so a smaller figure has relatively bigger text, as in
[`ggplot2::ggsave()`](https://ggplot2.tidyverse.org/reference/ggsave.html).
Pixels (`"px"`) count at `dpi` (the plot's own when `dpi` is `NULL`), so
`width = 1200, units = "px", dpi = 300` is a 4-inch figure. An animation
from
[`animate()`](https://r-vellum.github.io/vellumplot/reference/animate.md)
keeps the size it was animated at, so these arguments are an error for
one.

`scale` is vellum's resolution multiplier, not `ggsave()`'s: `scale = 2`
doubles the pixels of a raster at the same physical size and layout (it
multiplies `dpi`), where `ggsave(scale = 2)` doubles the figure's size.
It also doubles an SVG's `width` and `height` attributes, which are in
pixels; a `.pdf`, `.pptx` or `.html` file ignores it, with a warning.
For a bigger figure, give a bigger `width` and `height`. The default
resolution is the plot's, 96 dpi unless set in
[`vplot()`](https://r-vellum.github.io/vellumplot/reference/vplot.md),
where `ggsave()` uses 300.

## Examples

``` r
p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
f <- tempfile(fileext = ".png")
render_plot(p, f)
render_plot(p, f, dpi = 300) # denser raster, same physical size
render_plot(p, f, width = 12, height = 8, units = "cm")
render_plot(p, f, cvd = "deuteranopia") # preview for red-green colour blindness
render_plot(p, tempfile(fileext = ".jpg")) # for a form that asks for JPEG

# a one-slide PowerPoint file of editable shapes
render_plot(p, tempfile(fileext = ".pptx"))
```
