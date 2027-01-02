#' @include classes.R sparkline.R
NULL

#' Render a plot to a self-contained SVG string
#'
#' `plot_svg()` compiles any vellumplot object (a [PlotSpec], [vtable()], or a
#' composition) to a stand-alone `<svg>` **string** rather than a file — the way
#' to embed a chart *inline* in HTML: a [vsparkline()] in a `gt` / `reactable` /
#' `DT` cell, a chart in a Quarto callout, or an inline glyph in a report. The
#' string carries a `viewBox`, so it scales.
#'
#' @param plot A [PlotSpec], [vtable()], or composition. Anything else vellum
#'   renders also works: a ggplot or a grid grob (converted at 7 by 7 inches,
#'   see [vellum::as_vellum()]) or a vellum scene.
#' @param width,height Optional page-size override in `units` (defaults to the
#'   object's own size). Only for a [PlotSpec], [vtable()] or composition; size
#'   a ggplot or grob when converting it with [vellum::as_vellum()].
#' @param scaling `"fixed"` (default) keeps the pixel size; `"fit"` sets the root
#'   `<svg>` `width`/`height` to `100%` so it fills its container (the `viewBox`
#'   preserves the aspect).
#' @param inline `TRUE` strips the leading `<?xml …?>` prolog so the `<svg>` is a
#'   valid fragment to drop straight into an HTML paragraph / cell / Quarto inline
#'   expression. `FALSE` (default) keeps the stand-alone-file prolog.
#' @param recolor Optional named character vector mapping a **source colour** to a
#'   replacement written verbatim into the SVG — e.g.
#'   `c(grey30 = "currentColor")` makes a `grey30` sparkline follow the surrounding
#'   text colour (dark-mode-adaptive inline). Each name is resolved to its hex and
#'   swapped for the value; use for CSS keywords (`"currentColor"`) or `var(--x)`
#'   that R's colour engine can't emit itself.
#' @param text How glyphs are emitted: `"native"` (default) or `"outline"` (paths,
#'   for maximum portability).
#' @param manifest If `TRUE`, embed a reproducibility manifest (see
#'   [plot_manifest()]) as an XML comment in the SVG, so the figure carries its
#'   own data fingerprint; [plot_verify()] reads it back. Default `FALSE`. Only
#'   a single plot has a manifest: for a composition or a table `plot_svg()`
#'   warns and embeds none.
#' @param units The units of `width` and `height`: `"in"` (default), `"cm"`,
#'   `"mm"` or `"px"` (pixels at the `dpi` of the plot, composition or
#'   table), as in [render_plot()].
#' @return A length-1 character SVG string.
#' @seealso [vsparkline()], [gt_vsparkline()], [render_plot()], [plot_manifest()]
#' @examples
#' svg <- plot_svg(vsparkline(cumsum(rnorm(20))))
#' substr(svg, 1, 40)
#' # a transparent, prolog-free, dark-mode-adaptive inline sparkline:
#' plot_svg(vsparkline(1:9, color = "grey30"),
#'   inline = TRUE, recolor = c(grey30 = "currentColor")
#' )
#' @export
plot_svg <- function(
  plot,
  width = NULL,
  height = NULL,
  scaling = c("fixed", "fit"),
  inline = FALSE,
  recolor = NULL,
  text = "native",
  manifest = FALSE,
  units = c("in", "cm", "mm", "px")
) {
  scaling <- rlang::arg_match(scaling)
  units <- rlang::arg_match(units)
  plot <- .output_plot(plot)
  if (S7::S7_inherits(plot, vellum_animation)) {
    cli::cli_abort(c(
      "{.fn plot_svg} draws a still, and {.arg plot} is an animation.",
      i = "Write the animation as an SVG file with {.code anim_save(\"file.svg\", animation)}, or one of its frames with {.fn anim_frame}."
    ))
  }
  if (isTRUE(manifest) && !S7::S7_inherits(plot, PlotSpec)) {
    # a manifest fingerprints one plot's data; a composition or table has
    # no single data set, so the SVG goes out without one
    cli::cli_warn(c(
      "{.arg manifest} is ignored: {.obj_type_friendly {plot}} has no manifest, so none is embedded.",
      i = if (S7::S7_inherits(plot, PlotComposition)) {
        "Take each plot's manifest with {.fn plot_manifest}."
      }
    ))
  }
  .check_sizable(plot, width, height)
  .warn_still_transition(plot)
  plot <- .size_plot(plot, width, height, units, dpi = NULL)
  .plot_svg(plot, NULL, NULL, scaling, inline, recolor, text, manifest)
}

# `plot_svg()` with its arguments checked. `id_prefix`, when given, names the
# SVG's ids (see `vellum::vl_describe()`) unless the scene already sets its own;
# NULL keeps the ids derived from the SVG's content.
.plot_svg <- function(
  plot,
  width,
  height,
  scaling,
  inline,
  recolor,
  text,
  manifest,
  id_prefix = NULL
) {
  # Size override is set on the plot object (PlotSpec / VTable / composition all
  # carry a double `width`/`height` in inches) before it compiles.
  if (!is.null(width)) {
    .check_dim(width, "width")
    plot <- S7::set_props(plot, width = as.double(width))
  }
  if (!is.null(height)) {
    .check_dim(height, "height")
    plot <- S7::set_props(plot, height = as.double(height))
  }
  # Compiling the plot and rendering it are one render: its warnings (a font
  # that is not installed) show once, on every call.
  vellum::vl_render_scope({
    compiled <- vellum::as_vellum_scene(plot)
    scene <- compiled
    if (!is.null(id_prefix) && is.null(scene@a11y_prefix)) {
      scene <- vellum::vl_describe(scene, id_prefix = id_prefix)
    }
    svg <- vellum::vl_scene_svg(scene, text = text)
  })
  if (identical(scaling, "fit")) {
    # rewrite only the root <svg ...> element's fixed width/height to 100%,
    # keeping the viewBox so the aspect is preserved.
    svg <- sub(
      '(<svg[^>]*?)width="[0-9.]+" height="[0-9.]+"',
      '\\1width="100%" height="100%"',
      svg
    )
  }
  if (length(recolor)) {
    from <- names(recolor)
    if (is.null(from) || any(!nzchar(from))) {
      cli::cli_abort(
        "{.arg recolor} must be a named vector: {.code c(from = to)}."
      )
    }
    for (i in seq_along(recolor)) {
      # resolve the source colour to the hex the backend emits (lowercase), then
      # swap it for the replacement token verbatim.
      hex <- tolower(.as_hex(from[i]))
      svg <- gsub(hex, recolor[[i]], svg, ignore.case = TRUE)
    }
  }
  if (isTRUE(inline)) {
    svg <- sub("^\\s*<\\?xml[^>]*\\?>\\s*", "", svg)
  }
  if (isTRUE(manifest) && S7::S7_inherits(plot, PlotSpec)) {
    # inject the manifest comment just before the root <svg> element.
    svg <- sub(
      "(<svg)",
      paste0(.manifest_comment(plot, compiled), "\n\\1"),
      svg
    )
  }
  svg
}

#' Encode a plot as a data URI
#'
#' `plot_data_uri()` renders a plot to a self-contained **`data:` URI** string —
#' the bytes of the image inlined as base64 — ready to drop into an HTML `<img
#' src>`, a Markdown image, an email, or anywhere a URL is expected without a
#' separate file. `"svg"` (default) inlines the crisp vector SVG; `"png"` inlines
#' a raster render.
#'
#' @param plot A [PlotSpec] (or any object [plot_svg()] / [render_plot()]
#'   accepts).
#' @param format `"svg"` (vector, default) or `"png"` (raster).
#' @param width,height Optional size override in `units`; `NULL` (default)
#'   keeps the plot's own size. Both formats lay the plot out at this size.
#' @param dpi For `format = "png"`, the render resolution (the plot's own
#'   when `NULL`), which also converts a size in pixels. An SVG counts pixels
#'   at the plot's own resolution.
#' @param ... Further arguments: `units` (`"in"`, the default, `"cm"`, `"mm"`
#'   or `"px"`) for either format, then the other arguments of [plot_svg()]
#'   for `"svg"` (such as `scaling`, `text` or `recolor`) or of
#'   [render_plot()] for `"png"` (such as `scale` or `cvd`).
#' @return A length-1 character `data:` URI.
#' @seealso [plot_svg()], [render_plot()]
#' @examples
#' uri <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> plot_data_uri()
#' substr(uri, 1, 30)
#' @export
plot_data_uri <- function(
  plot,
  format = c("svg", "png"),
  width = NULL,
  height = NULL,
  dpi = NULL,
  ...
) {
  format <- rlang::arg_match(format)
  plot <- .output_plot(plot)
  if (identical(format, "svg")) {
    if (S7::S7_inherits(plot, vellum_animation)) {
      cli::cli_abort(c(
        "{.code plot_data_uri(format = \"svg\")} draws a still, and {.arg plot} is an animation.",
        i = "Use {.code format = \"png\"} for an animated PNG, or {.fn anim_frame} for one of its frames."
      ))
    }
    svg <- plot_svg(plot, width = width, height = height, ...)
    paste0("data:image/svg+xml;base64,", jsonlite::base64_enc(svg))
  } else {
    f <- tempfile(fileext = ".png")
    on.exit(unlink(f), add = TRUE)
    render_plot(plot, f, dpi = dpi, width = width, height = height, ...)
    bytes <- readBin(f, "raw", n = file.info(f)$size)
    paste0("data:image/png;base64,", jsonlite::base64_enc(bytes))
  }
}

# A colour spec -> the `#rrggbb` string the SVG backend emits. A hex is returned
# as-is; a name / spec is resolved via grDevices (no alpha -- SVG uses fill-opacity).
.as_hex <- function(color) {
  if (is.character(color) && grepl("^#[0-9A-Fa-f]{6,8}$", color)) {
    return(substr(color, 1L, 7L))
  }
  rgb <- grDevices::col2rgb(color)
  grDevices::rgb(rgb[1L], rgb[2L], rgb[3L], maxColorValue = 255)
}

#' Add a vellumplot sparkline column to a `gt` table
#'
#' `gt_vsparkline()` renders a **list-column of numeric vectors** as a per-row
#' [vsparkline()], embedded as inline SVG in a [gt::gt()] table — so a gt table
#' (with all of gt's formatting and theming) gains a vellum sparkline column.
#' Needs the \pkg{gt} package, and HTML output (inline SVG is not embedded by gt's
#' LaTeX / Word backends).
#'
#' The vectors are recovered from the gt object's data in its current row order;
#' apply `gt_vsparkline()` **before** any gt row reordering / grouping.
#'
#' @param gt_object A [gt::gt()] object.
#' @param column The list-column to render (bare name or string).
#' @param type Sparkline type: `"line"` (default), `"bar"`, or `"winloss"`.
#' @param ... Further [vsparkline()] arguments (e.g. `color`, `points`).
#' @param width,height,units Sparkline size (default `30 x 8` mm).
#' @return The modified `gt` object.
#' @seealso [vsparkline()], [vtable()], [plot_svg()]
#' @examples
#' \dontrun{
#' df <- data.frame(metric = c("A", "B"))
#' df$trend <- list(cumsum(rnorm(20)), cumsum(rnorm(20)))
#' gt::gt(df) |> gt_vsparkline(trend, type = "line")
#' }
#' @export
gt_vsparkline <- function(
  gt_object,
  column,
  type = "line",
  ...,
  width = 30,
  height = 8,
  units = "mm"
) {
  .need_pkg("gt", "gt_vsparkline()")
  col <- rlang::as_name(rlang::ensym(column))
  data <- gt_object[["_data"]]
  if (is.null(data) || !col %in% names(data)) {
    cli::cli_abort("{.arg gt_object} has no column {.field {col}}.")
  }
  raw <- data[[col]]
  if (!is.list(raw)) {
    cli::cli_abort(
      "Column {.field {col}} must be a list-column of numeric vectors."
    )
  }
  svgs <- lapply(raw, function(v) {
    gt::html(plot_svg(
      vsparkline(
        as.numeric(v),
        type = type,
        width = width,
        height = height,
        units = units,
        ...
      ),
      scaling = "fit",
      # an XML prolog is invalid inside an HTML table cell
      inline = TRUE
    ))
  })
  gt::text_transform(
    gt_object,
    locations = gt::cells_body(columns = {{ column }}),
    fn = function(x) svgs
  )
}
