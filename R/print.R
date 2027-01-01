#' @include classes.R
NULL

# A short text label for a channel's expression, e.g. `wt` or `factor(cyl)`.
.channel_label <- function(ch) .pronoun_label(rlang::quo_get_expr(ch@expr))

# A mapping's label, without a leading `.data$` / `.env$` pronoun: `.env$ink`
# (an R value mapped on purpose) titles its legend "ink".
.pronoun_label <- function(e) {
  if (
    is.call(e) &&
      length(e) == 3L &&
      (identical(e[[1]], as.name("$")) || identical(e[[1]], as.name("[["))) &&
      is.symbol(e[[2]]) &&
      rlang::as_string(e[[2]]) %in% c(".data", ".env")
  ) {
    nm <- e[[3]]
    if (is.symbol(nm)) {
      return(rlang::as_string(nm))
    }
    if (is.character(nm) && length(nm) == 1L) {
      return(nm)
    }
  }
  rlang::as_label(e)
}

# A printable form of a title/label value. Plain strings print verbatim; a rich
# vl_md() / vl_tex() label prints its text (see `.label_text()`), so `paste0()` does
# not mangle it in summary output.
.lab_str <- function(x) {
  if (is.character(x) || .is_rich(x)) .label_text(x) else "<rich text>"
}

# The facet variable expressions (a list of quosures) as one string joined by
# `sep`, or NULL for an empty/absent set. Shared by the summary tree (" + ") and
# the alt-text builder (" and ").
.facet_var_labels <- function(qs, sep) {
  if (is.null(qs) || !length(qs)) {
    return(NULL)
  }
  paste(
    vapply(
      qs,
      function(q) rlang::as_label(rlang::quo_get_expr(q)),
      character(1)
    ),
    collapse = sep
  )
}

# A constant setting as summary text. A paint is a list of drawing fields
# (or grobs, which have no format() method), so it is shown as the call that
# builds it, with the arguments that differ from the defaults:
# `pattern_hatch(angle = 30)`, `vl_linear_gradient(c("red", "blue"))`.
.format_param <- function(v) {
  rec <- attr(v, "vellumplot_pattern", exact = TRUE)
  if (!is.null(rec) && is.character(rec$type)) {
    ctor <- paste0("pattern_", rec$type)
    args <- rec[setdiff(names(rec), "type")]
    return(.format_call(ctor, args, formals(get(ctor))))
  }
  if (inherits(v, "vellum_gradient")) {
    return(.format_gradient(v))
  }
  if (inherits(v, "vellum_hatch")) {
    args <- list(
      angle = v$angle,
      spacing = v$spacing,
      width = v$width,
      col = v$col,
      bg = v$bg
    )
    return(.format_call("vl_hatch", args, formals(vellum::vl_hatch)))
  }
  if (inherits(v, "vellum_pattern")) {
    return("vl_pattern()")
  }
  paste(format(v), collapse = ", ")
}

# A gradient as the `vl_linear_gradient()` / `vl_radial_gradient()` call that builds
# it: its colours, then every stored setting that differs from the
# constructor's default. The object keeps the resolved values, so the
# defaults that depend on other arguments (evenly spaced stops, a radial focus
# at the centre) are worked out here the way vellum works them out.
.format_gradient <- function(v) {
  ctor <- paste0("vl_", v$kind, "_gradient")
  radial <- identical(v$kind, "radial")
  coord_names <- if (radial) {
    c("cx", "cy", "r", "fx", "fy", "fr")
  } else {
    c("x1", "y1", "x2", "y2")
  }
  coords <- as.list(v$coords)
  names(coords) <- coord_names[seq_along(coords)]
  args <- c(
    list(stops = v$stops),
    coords,
    list(units = v$units, extend = v$extend, interpolation = v$interpolation)
  )
  args <- args[!vapply(args, is.null, logical(1))]
  defaults <- formals(get(ctor))
  n <- length(v$colours)
  defaults$stops <- if (n == 1L) 0 else seq(0, 1, length.out = n)
  if (radial) {
    defaults$fx <- coords$cx
    defaults$fy <- coords$cy
  }
  inner <- sub("^\\((.*)\\)$", "\\1", .format_call("", args, defaults))
  paste0(
    ctor,
    "(",
    paste(c(deparse1(v$colours), if (nzchar(inner)) inner), collapse = ", "),
    ")"
  )
}

# `ctor(name = value, ...)` for the `args` whose value is not the default in
# `defaults` (a formals() list).
.format_call <- function(ctor, args, defaults) {
  keep <- vapply(
    names(args),
    function(nm) {
      def <- defaults[[nm]]
      !(is.atomic(def) && identical(as.vector(def), as.vector(args[[nm]])))
    },
    logical(1)
  )
  bits <- vapply(
    names(args)[keep],
    function(nm) paste0(nm, " = ", deparse1(args[[nm]])),
    character(1)
  )
  paste0(ctor, "(", paste(bits, collapse = ", "), ")")
}

# The summary lines of `layers` (`.format_layer()`), one per layer, except
# that a raincloud (`mark_raincloud()`: a half-eye followed by its points,
# both recording it) prints as the one call that added it.
.format_layers <- function(layers, data = NULL) {
  out <- character()
  i <- 1L
  while (i <= length(layers)) {
    layer <- layers[[i]]
    nxt <- if (i < length(layers)) layers[[i + 1L]]
    if (.raincloud_pair(layer, nxt)) {
      out <- c(out, .format_raincloud(layer, nxt, data))
      i <- i + 2L
    } else {
      out <- c(out, .format_layer(layer, data))
      i <- i + 1L
    }
  }
  out
}

# Are `a` and `b` the half-eye and the points one `mark_raincloud()` call
# added?
.raincloud_pair <- function(a, b) {
  !is.null(b) &&
    identical(a@constructor, "mark_raincloud") &&
    identical(b@constructor, "mark_raincloud") &&
    identical(a@mark, "halfeye") &&
    identical(b@mark, "point")
}

# A raincloud as the `mark_raincloud()` call that added it: its half-eye's
# encodings (the points share them), and the rain's spread and opacity where
# they are not the defaults.
.format_raincloud <- function(slab, rain, data = NULL) {
  args <- list(
    width = rain@stat_params$sina_width,
    alpha = rain@params$alpha
  )
  args <- Filter(Negate(is.null), args)
  slab@params <- c(slab@params, args)
  defaults <- formals(mark_raincloud)
  for (nm in names(args)) {
    if (identical(as.vector(defaults[[nm]]), as.vector(args[[nm]]))) {
      slab@params[[nm]] <- NULL
    }
  }
  .format_layer(slab, data)
}

# The encodings of `layer` under the names its constructor takes: a pie's or
# donut's slice size is its `value` (stored as the bar's `y`, beside the
# single band `x = factor(1)` the constructor adds).
.user_encoding <- function(layer) {
  enc <- layer@encoding
  if (
    .layer_constructor(layer) %in%
      c("mark_pie", "mark_donut") &&
      isTRUE(layer@stat_params$pie)
  ) {
    enc$x <- NULL
    names(enc)[names(enc) == "y"] <- "value"
  }
  enc
}

# One line per layer: `mark_point(x = wt, y = mpg, color = hp)  [size = 3]`.
.format_layer <- function(layer, data = NULL) {
  encoding <- .user_encoding(layer)
  enc <- vapply(
    names(encoding),
    function(nm) paste0(nm, " = ", .channel_label(encoding[[nm]])),
    character(1)
  )
  # a per-row nudge prints as the values it holds in its hidden column
  # (`.tie_row_nudges()`), under its own name
  params <- layer@params
  for (nm in c("nudge_x", "nudge_y")) {
    col <- params[[paste0(nm, "_col")]]
    if (is.null(col)) {
      next
    }
    params[[paste0(nm, "_col")]] <- NULL
    params[[nm]] <- (layer@data %||% data)[[col]]
  }
  par <- vapply(
    names(params),
    function(nm) paste0(nm, " = ", .format_param(params[[nm]])),
    character(1)
  )
  out <- paste0(
    .layer_constructor(layer),
    "(",
    paste(enc, collapse = ", "),
    ")"
  )
  if (length(par)) {
    out <- paste0(out, "  [", paste(par, collapse = ", "), "]")
  }
  if (!is.null(layer@data)) {
    out <- paste0(out, "  {own data}")
  }
  out
}

.format_scale <- function(s) {
  bits <- paste0(s@aesthetic, ": ", s@type)
  if (!is.null(s@trans) && !identical(s@trans, "identity")) {
    tr <- if (is.character(s@trans)) s@trans else "custom"
    bits <- paste0(bits, "/", tr)
  }
  if (!is.null(s@domain)) {
    bits <- paste0(
      bits,
      " domain[",
      if (is.function(s@domain)) {
        "<function>"
      } else {
        paste(format(s@domain), collapse = ", ")
      },
      "]"
    )
  }
  if (!is.null(s@range)) {
    bits <- paste0(
      bits,
      " range[",
      paste(format(s@range), collapse = ", "),
      "]"
    )
  }
  if (!is.null(s@name)) {
    bits <- paste0(bits, " name=", .lab_str(s@name))
  }
  bits
}

# Text shown verbatim in a cli bullet: cli reads `{` and `}` as glue, and the
# lines carry user strings (labels, titles, parameters) and `{own data}`.
.cli_verbatim <- function(x) {
  gsub("}", "}}", gsub("{", "{{", x, fixed = TRUE), fixed = TRUE)
}

# Print a readable tree: data dims, page size, layers, declared scales.
.print_plotspec <- function(x, ...) {
  d <- .user_columns(x@data)
  # A spec can carry no data frame (e.g. a graph spec built differently);
  # report 0x0 rather than let nrow(NULL)/ncol(NULL) mangle the summary line.
  nr <- nrow(d) %||% 0L
  nc <- ncol(d) %||% 0L
  cli::cli_text(
    "{.cls PlotSpec} {.field {nr}}x{.field {nc}} ({nc} column{?s}), page {x@width}x{x@height} in"
  )
  if (length(x@layers)) {
    cli::cli_h3("layers")
    cli::cli_ul(.cli_verbatim(.format_layers(x@layers, x@data)))
  } else {
    cli::cli_text("{.emph no layers}")
  }
  if (length(x@scales)) {
    cli::cli_h3("scales")
    cli::cli_ul(.cli_verbatim(vapply(x@scales, .format_scale, character(1))))
  }
  if (length(x@labels)) {
    cli::cli_h3("labels")
    cli::cli_ul(.cli_verbatim(vapply(
      names(x@labels),
      function(nm) paste0(nm, ": ", .lab_str(x@labels[[nm]])),
      character(1)
    )))
  }
  if (!is.null(x@facet)) {
    f <- x@facet
    lab <- function(qs) .facet_var_labels(qs, " + ")
    spec <- if (f@type == "wrap") {
      paste0("wrap(", lab(f@cols), ")")
    } else {
      # a margin without variables is `.`, as in a facet_grid() formula
      paste0("grid(", lab(f@rows) %||% ".", " ~ ", lab(f@cols) %||% ".", ")")
    }
    cli::cli_text("facet: {spec}")
  }
  if (!is.null(x@coord)) {
    co <- x@coord
    lims <- c(
      if (!is.null(co@xlim)) {
        paste0("xlim[", paste(co@xlim, collapse = ", "), "]")
      },
      if (!is.null(co@ylim)) {
        paste0("ylim[", paste(co@ylim, collapse = ", "), "]")
      }
    )
    extra <- if (identical(co@kind, "polar")) {
      c(
        paste0("theta=", co@theta),
        paste0("start=", co@start),
        paste0("dir=", co@direction)
      )
    }
    cli::cli_text("coord: {paste(c(co@kind, extra, lims), collapse = ' ')}")
  }
  invisible(x)
}

# Printing a plot draws it into the active graphics device (the RStudio /
# Positron Plots pane, or a knitr/Quarto chunk), like ggplot2 — via vellum's
# vl_display(), which no-ops when there is no device (so scripts / R CMD check
# draw nothing). `summary()` shows the inspectable spec tree instead. (Methods
# registered at load by S7::methods_register().)
S7::method(print, PlotSpec) <- function(x, ...) {
  .display_plot(x)
  invisible(x)
}

S7::method(plot, PlotSpec) <- function(x, y, ...) {
  .display_plot(x)
  invisible(x)
}

# Draw a plot or composition in the active device. The dimensions it was
# given no value for (`.size_defaults()`) follow the device, as ggplot2 does:
# vl_display() compiles the plot again for each new size the device takes (a
# resized Plots pane), so text wrapping, break thinning, dropped titles and
# legend columns are solved for the size it is shown at, not scaled from the
# default page. A dimension the user set (`vplot(width = )`) keeps priority,
# like it does for render_plot() and for an HTML knit: the layout is solved
# at that size, and the device redraws it at its own size as before.
.display_plot <- function(x) {
  .warn_still_transition(x, call = NULL)
  free <- .size_defaults(x)
  # With no device to draw in (Rscript, R CMD check), vl_display() draws
  # nothing; the plot is still compiled at its own size, so printing a plot
  # that cannot be drawn errors there as it does in the Plots pane.
  no_device <- !interactive() && grDevices::dev.cur() == 1L
  if (!any(free) || no_device) {
    return(vellum::vl_display(vellum::as_vellum_scene(x)))
  }
  vellum::vl_display(
    compile = function(width, height) {
      if (free[["width"]]) {
        x <- S7::set_props(x, width = as.double(width))
      }
      if (free[["height"]]) {
        x <- S7::set_props(x, height = as.double(height))
      }
      vellum::as_vellum_scene(x)
    }
  )
}

# A plot with a transition drawn as a still shows every state at once (bars
# stacked to the sum over states, points piled up), which reads as a wrong
# chart, so each still path says so once. Only `animate()` and the animated
# formats play the states in turn.
.warn_still_transition <- function(x, call = rlang::caller_env()) {
  if (!.has_transition(x)) {
    return(invisible())
  }
  what <- if (S7::S7_inherits(x, PlotComposition)) {
    "A plot in this composition has"
  } else {
    "This plot has"
  }
  cli::cli_warn(
    c(
      "{what} a transition, and a still image draws all of its states at once.",
      i = "Use {.fn animate} and {.fn anim_save} (or {.fn render_plot} to a {.val .gif} or {.val .apng} file) to animate it, or {.fn anim_frame} to draw one frame."
    ),
    class = "vellumplot_still_transition",
    call = call
  )
  invisible()
}

# Does a plot, or any plot of a composition (its insets and freed cells
# included), carry a transition?
.has_transition <- function(x) {
  x <- .free_plot(x)
  if (S7::S7_inherits(x, PlotSpec)) {
    return(!is.null(x@transition))
  }
  if (S7::S7_inherits(x, PlotComposition)) {
    insets <- lapply(x@insets, function(i) i$plot)
    return(any(vapply(c(x@plots, insets), .has_transition, NA)))
  }
  FALSE
}

S7::method(summary, PlotSpec) <- function(object, ...) {
  .print_plotspec(object, ...)
}

# Adaptive knit output. In an HTML target emit a crisp inline SVG (vector,
# selectable text, resolution-independent) instead of a rasterised device
# figure, or, for a plot that declares interactivity, vellumwidget's widget
# (`.knit_widget_wanted()`); other targets (LaTeX / Word) fall through to the
# default device render via `print()`, which knitr captures as a figure.
# Registered at load (see `.register_knit_print()`) so it activates only when
# knitr is present and a document is knitting -- interactive `print()` is
# untouched.
.knit_print_plot <- function(x, ...) {
  if (
    requireNamespace("knitr", quietly = TRUE) && isTRUE(knitr::is_html_output())
  ) {
    .warn_still_transition(x, call = NULL)
    if (.knit_widget_wanted(x)) {
      return(.knit_widget(x, ...))
    }
    return(knitr::asis_output(.knit_svg(x)))
  }
  print(x)
  invisible(x)
}

# Does an HTML knit of `x` become vellumwidget's widget? Yes for a plot or a
# composition with interactivity a static SVG cannot act on (a tooltip, a
# data_id, a selection, a filter, a condition() or a scale bind), when
# vellumwidget is installed and neither the chunk option nor the option
# `vellumplot.knit_widget` is FALSE (the chunk's wins). Markdown targets
# (`github_document`'s gfm and the like) count as HTML to knitr but cannot
# run a widget: knitr would replace it with a screenshot, so they keep the
# SVG.
.knit_widget_wanted <- function(x) {
  markdown <- c("gfm", "commonmark", "markdown")
  if (!isTRUE(knitr::is_html_output(excludes = markdown))) {
    return(FALSE)
  }
  opt <- knitr::opts_current$get("vellumplot.knit_widget")
  if (is.null(opt)) {
    opt <- getOption("vellumplot.knit_widget", TRUE)
  }
  isTRUE(opt) && .plot_interactive(x) && .knit_widget_installed()
}

.knit_widget_installed <- function() {
  requireNamespace("vellumwidget", quietly = TRUE)
}

# Does a plot, or any plot of a composition (its insets included), declare
# interactivity (`.spec_interactive()`)?
.plot_interactive <- function(x) {
  if (S7::S7_inherits(x, PlotSpec)) {
    return(.spec_interactive(x))
  }
  if (S7::S7_inherits(x, PlotComposition)) {
    insets <- lapply(x@insets, function(i) i$plot)
    return(any(vapply(c(x@plots, insets), .plot_interactive, NA)))
  }
  FALSE
}

# The widget an interactive plot knits to, laid out at the chunk's figure size
# where the plot was given none, as the inline SVG is (`.knit_dims()`), and as
# wide as a chunk's `out-width` asks. Its SVG takes the knit's id prefix
# (`.knit_id_prefix()`), as the inline SVG does, where the installed
# vellumwidget takes one (`render_options(id_prefix =)`).
.knit_widget <- function(x, ...) {
  dims <- .knit_dims(x)
  if (!is.null(dims$width)) {
    x <- S7::set_props(x, width = dims$width)
  }
  if (!is.null(dims$height)) {
    x <- S7::set_props(x, height = dims$height)
  }
  w <- if (.widget_takes_id_prefix()) {
    vellumwidget::as_widget(
      x,
      width = dims$fs$out_width,
      render = vellumwidget::render_options(id_prefix = .knit_id_prefix())
    )
  } else {
    vellumwidget::as_widget(x, width = dims$fs$out_width)
  }
  knitr::knit_print(w, ...)
}

# Does the installed vellumwidget's `render_options()` take `id_prefix`?
.widget_takes_id_prefix <- function() {
  "id_prefix" %in% names(formals(vellumwidget::render_options))
}

# The size a knit lays a plot out at, in inches: the chunk's figure size
# (`.knit_fig_size()`) for the dimensions the plot was given no value for
# (`.size_defaults()`), NULL to keep the plot's own; and the chunk's figure
# size itself, as `fs`.
.knit_dims <- function(x) {
  fs <- .knit_fig_size()
  free <- .size_defaults(x)
  w <- if (free[["width"]]) fs$width
  h <- NULL
  if (free[["height"]]) {
    h <- if (!is.null(fs$asp)) (w %||% x@width) * fs$asp else fs$height
  }
  list(width = w, height = h, fs = fs)
}

# The inline SVG a plot knits to in HTML. By default it fills the column
# (`scaling = "fit"`), at the plot's own aspect. The chunk's figure size
# (`.knit_fig_size()`) sizes the dimensions a plot was given no value for
# (`.size_defaults()`): it is laid out at that size, and a chunk-set
# `fig-width` also caps the figure at that width (CSS `max-width`, 96 px per
# inch), so it still shrinks to a narrower column but a small figure is not
# stretched to fill it. A chunk's `out-width` becomes the figure's CSS width.
# A plot given a size keeps it and still fills the column.
.knit_svg <- function(x) {
  dims <- .knit_dims(x)
  fs <- dims$fs
  w <- dims$width
  h <- dims$height
  svg <- .plot_svg(
    x,
    width = w,
    height = h,
    scaling = "fit",
    inline = TRUE,
    recolor = NULL,
    text = "native",
    manifest = FALSE,
    id_prefix = .knit_id_prefix()
  )
  style <- c(
    if (!is.null(fs$out_width)) paste0("width:", fs$out_width),
    if (!is.null(w)) sprintf("max-width:%spx", format(w * 96, digits = 7))
  )
  if (!length(style)) {
    return(svg)
  }
  sub(
    '(<svg[^>]*?width="100%" height="100%")',
    paste0('\\1 style="', paste(style, collapse = ";"), '"'),
    svg
  )
}

# The id prefix of each inline SVG a knit writes. The ids an SVG derives from
# its content repeat when one plot is knitted twice on a page, and a page with
# repeated ids is invalid HTML whose `aria-labelledby` and `clip-path`
# references can resolve to the other copy. The prefix names the chunk and
# counts the SVGs within it (`vp-<label>-<i>`): chunk labels are unique in a
# document, so the ids are too, a cached chunk that replays its output keeps
# ids no other chunk takes, and a re-knit writes the same ids. A label that
# is not a valid id as it stands is sanitised and given a short hash of
# itself, so labels that sanitise alike ("fig a", "fig.a") stay apart. The
# counts start again with each document: each outermost `knitr::knit()` call
# on the stack (a child document knitted inside a chunk continues its
# parent's counts). Outside a knit the count runs over the session.
.knit_ids <- new.env(parent = emptyenv())
.knit_ids$knit <- 0L
.knit_ids$last <- 0L
.knit_ids$n <- list()
.knit_id_prefix <- function() {
  knit <- .knit_token()
  if (!identical(knit, .knit_ids$knit)) {
    .knit_ids$knit <- knit
    .knit_ids$n <- list()
  }
  label <- .knit_id_label(knitr::opts_current$get("label"))
  key <- label %||% "."
  n <- (.knit_ids$n[[key]] %||% 0L) + 1L
  .knit_ids$n[[key]] <- n
  paste0("vp-", if (!is.null(label)) paste0(label, "-"), n)
}

# A chunk label as part of an id: as it is when it is letters, digits, `_`
# and `-`, else sanitised to those and suffixed with a hash of the label.
# NULL for no label.
.knit_id_label <- function(label) {
  if (
    !is.character(label) ||
      length(label) != 1L ||
      is.na(label) ||
      !nzchar(label)
  ) {
    return(NULL)
  }
  clean <- gsub("[^A-Za-z0-9_-]", "-", label)
  if (identical(clean, label)) {
    return(label)
  }
  paste0(clean, "-", substr(rlang::hash(label), 1L, 6L))
}

# A number naming the document being knitted: the outermost `knitr::knit()`
# call on the stack gets one the first time it is asked, kept in that call's
# frame so it goes when the knit returns. 0 outside a knit.
.knit_token <- function() {
  knit <- knitr::knit
  for (i in seq_len(sys.nframe())) {
    if (identical(sys.function(i), knit)) {
      fr <- sys.frame(i)
      tok <- get0(".vellumplot_knit", envir = fr, inherits = FALSE)
      if (is.null(tok)) {
        .knit_ids$last <- .knit_ids$last + 1L
        tok <- .knit_ids$last
        assign(".vellumplot_knit", tok, envir = fr)
      }
      return(tok)
    }
  }
  0L
}

# The figure size the current chunk asks for, in inches: `width` and `height`
# where the chunk's value differs from the document's default
# (`knitr::opts_chunk`), else NULL; `asp`, the chunk's own `fig.asp` (else
# NULL), which then sets the height from the width; and `out_width`, the
# chunk's `out.width` (as a CSS length; NULL when unset or knitr's own). A value equal to the document default
# counts as not set. knitr folds a `fig.asp` into the chunk's `fig.height`,
# so under a document-wide `fig.asp` the default height is
# `fig.width * fig.asp`. Outside a chunk everything is NULL.
.knit_fig_size <- function() {
  num <- function(v) is.numeric(v) && length(v) == 1L && is.finite(v) && v > 0
  same <- function(a, b) num(b) && isTRUE(all.equal(a, b))
  cur <- knitr::opts_current$get
  doc <- knitr::opts_chunk$get
  w <- cur("fig.width")
  w0 <- doc("fig.width")
  width <- if (num(w) && !same(w, w0)) as.double(w)
  a <- cur("fig.asp")
  a0 <- doc("fig.asp")
  asp <- if (num(a) && !same(a, a0)) as.double(a)
  height <- NULL
  if (is.null(asp)) {
    h <- cur("fig.height")
    h0 <- if (num(a0) && num(w0)) w0 * a0 else doc("fig.height")
    height <- if (num(h) && !same(h, h0)) as.double(h)
  }
  ow <- cur("out.width")
  # under `fig.retina`, knitr fills an unset `out.width` with the figure's
  # pixel width (`fig.width * dpi`, before it scales `dpi` by the retina
  # factor); that one is not the author's
  r <- cur("fig.retina")
  auto <- num(ow) &&
    num(w) &&
    num(cur("dpi")) &&
    num(r) &&
    r != 1 &&
    (same(ow, w * cur("dpi") / r) || same(ow, w * cur("dpi")))
  out_width <- if (auto) {
    NULL
  } else if (is.numeric(ow) && length(ow) == 1L && is.finite(ow)) {
    paste0(ow, "px")
  } else if (is.character(ow) && length(ow) == 1L && nzchar(ow)) {
    ow
  }
  list(width = width, height = height, asp = asp, out_width = out_width)
}

# Which of the plot's dimensions were left at their default, so a knitr chunk
# may size them: `vplot()` records the `width` / `height` it was not given
# (attribute `vp_default_size`), and a composition the ones it was not given
# whose first plot left them at the default too. Anything else (a table, a
# sparkline, a spec read back from JSON) counts as sized.
.size_defaults <- function(x) {
  d <- attr(x, "vp_default_size")
  if (
    !is.logical(d) ||
      !all(c("width", "height") %in% names(d)) ||
      !(S7::S7_inherits(x, PlotSpec) || S7::S7_inherits(x, PlotComposition))
  ) {
    return(c(width = FALSE, height = FALSE))
  }
  c(width = isTRUE(d[["width"]]), height = isTRUE(d[["height"]]))
}

.register_knit_print <- function() {
  if (!requireNamespace("knitr", quietly = TRUE)) {
    return(invisible())
  }
  ns <- asNamespace("knitr")
  for (cls in c(
    "vellumplot::PlotSpec",
    "vellumplot::PlotComposition",
    "vellumplot::VTable"
  )) {
    registerS3method("knit_print", cls, .knit_print_plot, envir = ns)
  }
  invisible()
}
