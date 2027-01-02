#' @include vellumplot-package.R
NULL

# Theme elements --------------------------------------------------------------
#
# A theme is built from typed `element_*()` objects. Every visual property
# defaults to NULL, meaning "inherit from this element's parent in the theme
# tree" (see theme-tree.R). `element_blank()` is a marker meaning "draw nothing".
# The element classes are S7 records (serializable, so the spec stays data); the
# exported `element_text()` / `element_line()` / `element_rect()` are thin
# constructors that add the `color`/`colour` alias and `margin` recycling.

.element_text <- S7::new_class(
  ".element_text",
  package = "vellumplot",
  properties = list(
    family = S7::class_any,
    face = S7::class_any,
    colour = S7::class_any,
    size = S7::class_any, # points
    cex = S7::class_any, # relative size multiplier on `size`
    hjust = S7::class_any,
    vjust = S7::class_any,
    angle = S7::class_any,
    lineheight = S7::class_any,
    margin = S7::class_any, # numeric length-4 (t, r, b, l) in mm
    weight = S7::class_any # numeric font weight 100..900
  )
)

.element_line <- S7::new_class(
  ".element_line",
  package = "vellumplot",
  properties = list(
    colour = S7::class_any,
    linewidth = S7::class_any,
    linetype = S7::class_any,
    lineend = S7::class_any,
    # A hand-drawn sketch spec, `NA` for forced-crisp, or NULL to inherit.
    sketch = S7::class_any
  )
)

.element_rect <- S7::new_class(
  ".element_rect",
  package = "vellumplot",
  properties = list(
    fill = S7::class_any,
    colour = S7::class_any,
    linewidth = S7::class_any,
    linetype = S7::class_any,
    sketch = S7::class_any
  )
)

#' Theme elements
#'
#' Typed building blocks for [theme()]. Each describes how a family of theme
#' slots is drawn; any property left `NULL` is inherited from the slot's parent
#' in the theme tree. `element_blank()` draws nothing.
#'
#' @param family,face,size,cex,colour,color,hjust,vjust,angle,lineheight,margin
#'   Text properties. `color` is an alias for `colour`; `size` is in points and
#'   `cex` is a relative multiplier on the inherited `size`; `margin` is a
#'   numeric vector of millimetres (recycled to length 4: top, right, bottom,
#'   left), the room around the text of `plot.title`, `plot.subtitle`,
#'   `plot.caption`, `plot.tag`, `axis.title.x`, `axis.title.y`,
#'   `axis.text.x`, `axis.text.y`, `legend.title`, `legend.text` and
#'   `strip.text`. A [ggplot2::margin()] (or any absolute grid unit) is
#'   converted to millimetres, so `margin(t = 20)` is 20 pt, about 7.03 mm.
#'   An `NA` side, such as those [ggplot2::margin_part()] leaves unset, keeps
#'   the margin it is laid over on that side: the one an earlier `theme()`
#'   call set on the element, else the element's own default margin (ggplot2
#'   fills it from the parent element instead). Set it on those elements themselves: as in
#'   ggplot2's complete themes, each of them sets its own margin, so one set
#'   on a parent element such as `axis.title` does not reach them. The
#'   elements of each side (`axis.text.x.top`, `axis.title.y.right`, ...)
#'   take their own margin, else their axis's, a secondary side's mirrored
#'   (the top x title takes the bottom one's top margin below it). Unset,
#'   each keeps the room
#'   vellumplot has always given it (for example 1.4 mm above and below the
#'   plot title). A tick label's margin on the panel's side is its gap
#'   from the ticks, and the far side its gap from the axis title;
#'   a legend title's bottom margin is
#'   its gap above the keys (the title is always on top, beside the panels
#'   and above or below them alike), and a legend label's margin on the
#'   side facing its key its gap from the key: the left for labels right of
#'   their keys, the right for `label.position = "left"`, the top for
#'   labels under a horizontal colour bar.
#' @param weight Font weight for text: a number from `100` to `900` in steps
#'   of 100 (300 light, 400 regular, 600 semi-bold, 700 bold) or a CSS weight
#'   name such as `"light"` or `"semi-bold"`, for families that ship more than
#'   regular and bold (see [vellum::vl_gpar()]'s `fontweight`). It keeps the
#'   italic of `face`; a bold `face` draws at least 700, so `face = "bold"` on
#'   a title stays bold under a light inherited weight. `NULL` (default)
#'   inherits.
#' @param linewidth,linetype,lineend Line properties.
#' @param fill Fill colour (rectangles).
#' @param sketch For [element_line()] / [element_rect()], a [vl_sketch()] spec giving
#'   that theme element (gridlines, axis lines, ticks, panel/strip/legend
#'   backgrounds) a hand-drawn look, `NA` to force it crisp, or `NULL` (default)
#'   to inherit from its parent element / the plot-wide [theme_sketch()] default.
#'   Text elements are never sketched.
#' @return An element object for use in [theme()].
#' @examples
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg) |>
#'   theme(plot.title = element_text(size = 16), panel.grid.minor = element_blank())
#' @name element
#' @export
element_text <- function(
  family = NULL,
  face = NULL,
  colour = NULL,
  color = NULL,
  size = NULL,
  cex = NULL,
  hjust = NULL,
  vjust = NULL,
  angle = NULL,
  lineheight = NULL,
  margin = NULL,
  weight = NULL
) {
  colour <- colour %||% color
  call <- environment()
  margin <- .check_text_margin(margin, call)
  .check_el_gpar(
    list(
      colour = colour,
      size = size,
      cex = cex,
      face = face,
      lineheight = lineheight
    ),
    c("col", "fontsize", "cex", "fontface", "lineheight"),
    call
  )
  if (!is.null(weight)) {
    # vellum validates and normalises a weight (a name becomes its number)
    weight <- tryCatch(
      vellum::vl_gpar(fontweight = weight)@fontweight,
      vellum_error_fontweight = function(e) {
        cli::cli_abort(
          c(
            "{.arg weight} must be a font weight from 100 to 900 in steps of 100, or a weight name.",
            i = "For example {.code 300}, {.code \"light\"} or {.code \"semi-bold\"}."
          ),
          call = call
        )
      }
    )
  }
  .element_text(
    family = family,
    face = face,
    colour = colour,
    size = size,
    cex = cex,
    hjust = hjust,
    vjust = vjust,
    angle = angle,
    lineheight = lineheight,
    margin = margin,
    weight = weight
  )
}

# Theme element values are checked when the element is made, against the
# rules `vellum::vl_gpar()` applies to the graphical parameter each one
# becomes: the drawers build every theme gpar with `vellum::new_vl_gpar()`,
# which checks nothing. A value `vl_gpar()` rejects is an error here, in the
# words of the element's own argument.
.EL_VALUE_RULE <- c(
  linewidth = "a non-negative number (0 draws no line), or {.code NA} to inherit",
  size = "a positive number of points, or a {.fn rel} size",
  cex = "a non-negative number",
  lineheight = "a single non-negative finite number",
  face = paste(
    "one of {.val plain}, {.val bold}, {.val italic}, {.val bold.italic},",
    "{.val oblique} or {.val bold.oblique} (or 1 to 4)"
  )
)

# The values `args` of an element's arguments (named by them; NULL inherits
# and is not checked), checked as `vl_gpar()` checks the graphical parameters
# `gpar_args` they become. One `vl_gpar()` call checks them all; only when it
# fails is each tried on its own, to name the argument at fault. A set of
# values that passed is remembered for the session (`vl_gpar()` answers the
# same for the same values), as theme presets make the same elements on
# every call and building a `vl_gpar()` costs about 0.1 ms.
.el_gpar_ok <- new.env(parent = emptyenv())
.check_el_gpar <- function(args, gpar_args, call) {
  set <- !vapply(args, is.null, logical(1))
  if (!any(set)) {
    return(invisible())
  }
  gp <- args[set]
  names(gp) <- gpar_args[set]
  key <- rlang::hash(gp)
  if (!is.null(.el_gpar_ok[[key]])) {
    return(invisible())
  }
  ok <- tryCatch(
    {
      do.call(vellum::vl_gpar, gp)
      TRUE
    },
    error = function(e) FALSE
  )
  if (ok) {
    if (length(.el_gpar_ok) > 1000L) {
      rm(list = ls(.el_gpar_ok, all.names = TRUE), envir = .el_gpar_ok)
    }
    .el_gpar_ok[[key]] <- TRUE
    return(invisible())
  }
  for (i in which(set)) {
    if (gpar_args[[i]] %in% c("col", "fill")) {
      .check_el_colour(args[[i]], names(args)[[i]], gpar_args[[i]], call)
    } else {
      .check_el_value(args[[i]], names(args)[[i]], gpar_args[[i]], call)
    }
  }
  invisible()
}

# `value` of element argument `arg`, checked as `vl_gpar()` checks its
# `gpar_arg` (NULL inherits and passes).
.check_el_value <- function(value, arg, gpar_arg, call) {
  if (is.null(value) || .gpar_accepts(value, gpar_arg)) {
    return(invisible())
  }
  cli::cli_abort(
    paste0("{.arg ", arg, "} must be ", .EL_VALUE_RULE[[arg]], "."),
    call = call
  )
}

# A colour argument of an element: a colour name, hex string or `NA`, or a
# vellum gradient or pattern, as `vl_gpar()` takes its `gpar_arg` (`col` or
# `fill`; only a fill takes a hatch).
.check_el_colour <- function(value, arg, gpar_arg, call) {
  if (is.null(value) || .gpar_accepts(value, gpar_arg)) {
    return(invisible())
  }
  ok_type <- is.character(value) ||
    is.numeric(value) ||
    (is.logical(value) && all(is.na(value)))
  bad <- if (ok_type && length(value)) {
    cand <- unique(value[!is.na(value)])
    cand[!vapply(cand, .gpar_accepts, logical(1), gpar_arg = gpar_arg)]
  }
  cli::cli_abort(
    c(
      "{.arg {arg}} must be a colour (a name, a hex string or {.code NA}), a gradient or a pattern.",
      x = if (length(bad)) "Not a colour: {.val {bad}}.",
      x = if (!ok_type) "It is {.obj_type_friendly {value}}.",
      i = if (ok_type && !length(value)) {
        "Use {.code NA} for no paint or {.code NULL} to inherit."
      }
    ),
    call = call
  )
}

# Whether `vl_gpar()` takes `value` as its `gpar_arg`.
.gpar_accepts <- function(value, gpar_arg) {
  args <- list(value)
  names(args) <- gpar_arg
  tryCatch(
    {
      do.call(vellum::vl_gpar, args)
      TRUE
    },
    error = function(e) FALSE
  )
}

#' @rdname element
#' @export
element_line <- function(
  colour = NULL,
  color = NULL,
  linewidth = NULL,
  linetype = NULL,
  lineend = NULL,
  sketch = NULL
) {
  colour <- colour %||% color
  .check_el_gpar(
    list(colour = colour, linewidth = linewidth),
    c("col", "lwd"),
    environment()
  )
  .element_line(
    colour = colour,
    linewidth = linewidth,
    linetype = linetype,
    lineend = lineend,
    sketch = .check_sketch(sketch)
  )
}

#' @rdname element
#' @export
element_rect <- function(
  fill = NULL,
  colour = NULL,
  color = NULL,
  linewidth = NULL,
  linetype = NULL,
  sketch = NULL
) {
  colour <- colour %||% color
  .check_el_gpar(
    list(fill = fill, colour = colour, linewidth = linewidth),
    c("fill", "col", "lwd"),
    environment()
  )
  .element_rect(
    fill = fill,
    colour = colour,
    linewidth = linewidth,
    linetype = linetype,
    sketch = .check_sketch(sketch)
  )
}

.element_geom <- S7::new_class(
  ".element_geom",
  package = "vellumplot",
  properties = list(
    ink = S7::class_any,
    paper = S7::class_any,
    accent = S7::class_any,
    colour = S7::class_any,
    fill = S7::class_any
  )
)

#' Default mark colours of a theme
#'
#' `element_geom()` sets the colours a theme gives marks whose colour or fill
#' is neither mapped nor set, as ggplot2's `element_geom()` does. Pass it as
#' `theme(geom = element_geom(...))`; dark themes such as [theme_cyberpunk()]
#' set a light `ink` so unmapped points, lines and text stay visible.
#'
#' Each mark's default is derived from these as in ggplot2. Points, lines,
#' text, rules and error bars use `ink`; filled marks use a mix of `ink` and
#' `paper` (bars, histograms and areas `col_mix(ink, paper, 0.35)`, the default
#' light-theme `"grey35"`); box plot, violin and label backgrounds use
#' `paper`; fitted smooths and contours use `accent`. A mapped scale and a
#' constant `color =` / `fill =` on a mark always win.
#'
#' @param ink Foreground colour of marks (default `"black"`).
#' @param paper Background colour marks are mixed against (default `"white"`).
#' @param accent Colour of fitted smooths and contour lines (default
#'   `"#3366CC"`).
#' @param colour,color A colour for every unmapped mark stroke, overriding the
#'   colour derived from `ink` / `accent`. `color` is an alias for `colour`.
#' @param fill A fill for every unmapped filled mark, overriding the fill
#'   derived from `ink` / `paper`.
#' @return An element object for the `geom` slot of [theme()].
#' @seealso [theme()], [theme_cyberpunk()]
#' @examples
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg) |>
#'   theme(
#'     plot.background = element_rect(fill = "grey10"),
#'     panel.background = element_rect(fill = "grey15"),
#'     geom = element_geom(ink = "grey90", paper = "grey15")
#'   )
#' @export
element_geom <- function(
  ink = NULL,
  paper = NULL,
  accent = NULL,
  colour = NULL,
  color = NULL,
  fill = NULL
) {
  colour <- colour %||% color
  vals <- list(
    ink = ink,
    paper = paper,
    accent = accent,
    colour = colour,
    fill = fill
  )
  for (nm in names(vals)) {
    v <- vals[[nm]]
    if (!is.null(v) && !.is_colour1(v)) {
      cli::cli_abort("{.arg {nm}} must be a single colour.")
    }
  }
  do.call(.element_geom, vals)
}

# A single valid colour string (a name, hex, or NA).
.is_colour1 <- function(x) {
  if (length(x) != 1L) {
    return(FALSE)
  }
  if (is.na(x)) {
    return(TRUE)
  }
  is.character(x) &&
    !inherits(try(grDevices::col2rgb(x), silent = TRUE), "try-error")
}

#' @rdname element
#' @export
element_blank <- S7::new_class(
  "element_blank",
  package = "vellumplot"
)

#' Relative sizing
#'
#' `rel()` gives a theme element size as a multiple of the size it inherits,
#' as in ggplot2. `theme(axis.text = element_text(size = rel(0.8)))` draws the
#' axis text at 80% of the base text size, so it follows a later
#' `theme(text = element_text(size = ...))` or a preset's `base_size`.
#'
#' A `rel()` size is resolved against the parent element in the theme tree
#' (`text` -> `axis.text` -> `axis.text.x` and so on). Set on a slot that
#' already holds an absolute size, such as the `text` root, it scales that
#' size instead: `theme(text = element_text(size = rel(2)))` doubles every
#' text size.
#'
#' The `linewidth` of [element_line()] and [element_rect()] takes a `rel()`
#' the same way, as in ggplot2: `theme(panel.grid.minor = element_line(
#' linewidth = rel(0.5)))` draws the minor grid half as wide as the major
#' grid it inherits from. A relative width with no width above it scales the
#' width of an unset line, 1.
#'
#' Tick lengths below `axis.ticks.length` take a `rel()` too (see [theme()]):
#' `theme(axis.minor.ticks.length = rel(0.5))` draws minor ticks at half the
#' major length of their side.
#'
#' @param x A single positive number, the multiplier.
#' @return A number of class `rel`, for the `size` of [element_text()], the
#'   `linewidth` of [element_line()] or [element_rect()], or a tick length in
#'   [theme()].
#' @examples
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg) |>
#'   theme(axis.text = element_text(size = rel(1.2)))
#' @export
rel <- function(x) {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x <= 0) {
    cli::cli_abort("{.arg x} must be a single positive number.")
  }
  structure(as.double(x), class = "rel")
}

#' @export
print.rel <- function(x, ...) {
  cat("<rel> ", format(unclass(x)), "\n", sep = "")
  invisible(x)
}

.is_rel <- function(x) inherits(x, "rel")

# Combine a child size with the size it inherits: a `rel()` child multiplies
# an absolute parent (giving points) or another `rel()` (giving a `rel()`); an
# absolute child, or one with nothing to scale, is returned as is.
.combine_size <- function(parent, child) {
  if (!.is_rel(child) || is.null(parent)) {
    child
  } else if (.is_rel(parent)) {
    rel(unclass(parent) * unclass(child))
  } else {
    parent * unclass(child)
  }
}

# --- helpers ----------------------------------------------------------------

# Is `x` an element_blank (draw nothing)?
.is_blank <- function(x) S7::S7_inherits(x, element_blank)

# Merge a child element onto its (already-resolved) parent: each unset (NULL)
# child property falls back to the parent's. Both are the same element class.
.merge_element <- function(parent, child) {
  cls <- S7::S7_class(child)
  pp <- S7::props(parent)
  cp <- S7::props(child)
  merged <- Map(function(c, p) c %||% p, cp, pp[names(cp)])
  do.call(cls, merged)
}

# Inherit a child element from its resolved parent in the theme tree: the
# property fallback of `.merge_element()`, plus a `rel()` text size or line
# width resolved against the parent's.
.inherit_element <- function(parent, child) {
  merged <- .merge_element(parent, child)
  if (S7::S7_inherits(child, .element_text) && .is_rel(child@size)) {
    merged@size <- .combine_size(parent@size, child@size)
  } else if (.has_rel_linewidth(child)) {
    merged@linewidth <- .combine_size(
      parent@linewidth %||% .LINEWIDTH_UNSET,
      child@linewidth
    )
  }
  merged
}

# The width an element line or outline with no linewidth set draws at
# (grid's `lwd = 1`), which a `rel()` width with nothing else above it scales.
.LINEWIDTH_UNSET <- 1

# Whether `el` is a line or rect element whose linewidth is a `rel()`.
.has_rel_linewidth <- function(el) {
  (S7::S7_inherits(el, .element_line) || S7::S7_inherits(el, .element_rect)) &&
    .is_rel(el@linewidth)
}

# Build a vellum gpar from a resolved element (NULL fields stay NULL = inherit),
# without vellum's checks: the element's values were checked when it was made
# (`.check_el_gpar()`).
# `features` opts into OpenType features on the text (e.g. "tnum" for tabular
# figures on axis labels, so digits keep a constant width and stop jittering
# between ticks). `cex` is a relative size multiplier vellum applies to
# `fontsize` -- how a theme cascades a base size (`element_text(cex = 1.2)`).
.el_gpar_text <- function(el, features = NULL) {
  vellum::new_vl_gpar(
    fontsize = el@size,
    cex = el@cex %||% 1,
    col = el@colour,
    fontfamily = el@family,
    fontface = el@face,
    fontweight = .el_weight(el),
    lineheight = el@lineheight,
    features = features
  )
}

# The numeric weight a resolved text element draws with (NULL = the face's
# own). A bold face means at least 700, as a `**bold**` run in a rich label
# does: a weight inherited from a parent (a light brand body, say) must not turn
# an element's own `face = "bold"` light.
.el_weight <- function(el) {
  weight <- el@weight
  if (!is.null(weight) && grepl("bold", el@face %||% "")) {
    weight <- max(weight, 700L)
  }
  weight
}

# Width or height (mm) of `label` set in a resolved text element's font: the
# family, face, weight and `cex` the drawers pass through `.el_gpar_text()`, at
# `fontsize` (default: the element's own size). Layout reserves text space
# through this, so a wide or heavy theme font gets the room it draws
# at. `el = NULL` measures the default family in the plain face. Vectorised over
# `label`; rich vl_md() / vl_tex() labels measure as they draw.
.el_strwidth <- function(label, el = NULL, fontsize = NULL, features = NULL) {
  .el_text_metric(label, el, fontsize, features, "width")
}
.el_strheight <- function(label, el = NULL, fontsize = NULL, features = NULL) {
  .el_text_metric(label, el, fontsize, features, "height")
}
.el_text_metric <- function(label, el, fontsize, features, kind) {
  if (is.null(el) || .is_blank(el)) {
    el <- .element_text()
  }
  family <- el@family %||% ""
  face <- el@face %||% "plain"
  size <- fontsize %||% el@size
  cex <- el@cex %||% 1
  weight <- .el_weight(el)
  # Height is measured at the element's own line pitch, as the drawers set it
  # through `.el_gpar_text()`; width does not depend on it.
  lineheight <- if (kind == "height") el@lineheight
  measure <- function(lab) {
    if (kind == "width") {
      vellum::vl_strwidth(
        lab,
        family = family,
        fontface = face,
        fontsize = size,
        cex = cex,
        unit = "mm",
        features = features,
        fontweight = weight
      )
    } else {
      vellum::vl_strheight(
        lab,
        family = family,
        fontface = face,
        fontsize = size,
        cex = cex,
        unit = "mm",
        features = features,
        fontweight = weight,
        lineheight = lineheight
      )
    }
  }
  memo <- .ctx_memo()
  if (
    is.null(memo) ||
      !is.character(label) ||
      !length(label) ||
      length(size) != 1L ||
      length(cex) != 1L ||
      length(family) != 1L ||
      length(face) != 1L ||
      length(lineheight) > 1L
  ) {
    return(measure(label))
  }
  .text_memo_lookup(
    memo,
    label,
    measure,
    family,
    face,
    size,
    cex,
    weight,
    features,
    kind,
    lineheight
  )
}

# Per-compile memo of plain-string text metrics. The spacer solve re-measures
# the same tick and strip labels in the same fonts many times per compile, and
# each measurement shapes the string afresh. Each compile's context
# (`.compile_ctx()`, R/context.R) opens a fresh memo, dropped with the context
# when the compile ends, so a cached width never outlives the compile it was
# measured in: a font registered, or a theme changed, between compiles is
# measured anew, and a measurement taken outside a compile is never cached.
# The one exception is `animate()`, whose keyframe compiles share a memo for
# the length of the call, in which no font can change. Within a compile the
# key holds everything the measurement depends on -- metric, family, face,
# size, cex, weight, OpenType features, line height and the label itself; a
# missing label is never cached (its key would collide with the string "NA").
.text_memo_lookup <- function(
  memo,
  label,
  measure,
  family,
  face,
  size,
  cex,
  weight,
  features,
  kind,
  lineheight = NULL
) {
  font_key <- paste(
    kind,
    family,
    face,
    sprintf("%.17g", size),
    sprintf("%.17g", cex),
    if (is.null(weight)) "" else sprintf("%.17g", weight),
    paste0(names(features), "=", features, collapse = ","),
    if (is.null(lineheight)) "" else sprintf("%.17g", lineheight),
    sep = "\u0001"
  )
  keys <- paste(font_key, enc2utf8(label), sep = "\u0002")
  # R limits a variable name to 10,000 bytes: a long key is stored by its hash
  long <- which(nchar(keys, type = "bytes") > .TEXT_MEMO_MAX_KEY)
  for (i in long) {
    keys[i] <- paste0("hash\u0001", rlang::hash(keys[i]))
  }
  out <- numeric(length(label))
  miss <- is.na(label)
  for (i in which(!miss)) {
    hit <- memo[[keys[i]]]
    if (is.null(hit)) {
      miss[i] <- TRUE
    } else {
      out[i] <- hit
    }
  }
  if (any(miss)) {
    got <- measure(label[miss])
    out[miss] <- got
    store <- which(miss & !is.na(label))
    for (i in store) {
      assign(keys[i], out[i], envir = memo)
    }
  }
  out
}

.TEXT_MEMO_MAX_KEY <- 1000L

.el_gpar_line <- function(el) {
  vellum::new_vl_gpar(
    col = el@colour,
    lwd = el@linewidth,
    lty = el@linetype,
    lineend = el@lineend
  )
}

# The stroke of an axis tick: its element's, with butt caps unless the
# element sets its own `lineend`, as ggplot2's ticks end flush at their
# length rather than overhang it by half the line width.
.el_gpar_tick <- function(el) {
  if (is.null(el@lineend)) {
    el@lineend <- "butt"
  }
  .el_gpar_line(el)
}

.el_gpar_rect <- function(el) {
  vellum::new_vl_gpar(
    fill = el@fill,
    col = el@colour,
    lwd = el@linewidth,
    lty = el@linetype
  )
}

# Text rotation for a resolved text element (degrees). Blank elements draw
# nothing and carry no `angle` property, so they read as unrotated.
.el_rot <- function(el) if (.is_blank(el)) 0 else el@angle %||% 0

# The resolved sketch for a drawn line/rect element: the `vellum_sketch` it (or,
# via the theme tree, a parent element) carries, else NULL (crisp). `NA` (forced
# crisp) and an unset slot both resolve to NULL here. A per-element seed `offset`
# keeps distinct elements (gridlines vs axis line vs panel border) from sharing
# an identical wobble. Blank elements draw nothing, so never carry a sketch.
.el_sketch <- function(el, offset = 0L) {
  if (.is_blank(el)) {
    return(NULL)
  }
  # Only line/rect elements carry a `sketch` property; a text element has none.
  s <- if (
    S7::S7_inherits(el, .element_line) || S7::S7_inherits(el, .element_rect)
  ) {
    S7::prop(el, "sketch")
  } else {
    NULL
  }
  if (is.null(s) || !inherits(s, "vellum_sketch") || !offset) {
    if (inherits(s, "vellum_sketch")) s else NULL
  } else {
    s$seed <- s$seed + offset
    s
  }
}

# An `element_text()` margin as 4 millimetres (t, r, b, l), or NULL: 1, 2
# (vertical, horizontal) or 4 non-negative numbers of millimetres, or an
# absolute grid unit such as a `ggplot2::margin()` (points by default),
# converted to millimetres. An NA side, as `ggplot2::margin_part()` leaves
# the sides it is not given, keeps the margin it is laid over there
# (`.merge_theme()`), else the element's default (`.resolve_theme_new()`).
.check_text_margin <- function(margin, call = rlang::caller_env()) {
  if (is.null(margin)) {
    return(NULL)
  }
  if (inherits(margin, "unit")) {
    margin <- .unit_to_mm(margin, call)
  }
  if (
    !is.numeric(margin) ||
      !length(margin) %in% c(1L, 2L, 4L) ||
      any(is.infinite(margin) | is.nan(margin)) ||
      any(margin < 0, na.rm = TRUE)
  ) {
    cli::cli_abort(
      c(
        "{.arg margin} must be 1, 2 or 4 non-negative numbers of millimetres (top, right, bottom, left), or a {.fn ggplot2::margin}.",
        x = if (is.numeric(margin)) {
          "Got {.val {round(margin, 2)}}."
        } else if (is.atomic(margin)) {
          "Got {.val {margin}}."
        } else {
          "Got {.obj_type_friendly {margin}}."
        }
      ),
      call = call
    )
  }
  rep_len(as.numeric(margin), 4L)
}

# The millimetres in a grid unit vector `u` of absolute units (`pt`,
# `bigpts`, `mm`, `cm`, `inches`, `picas`, ...); relative units (`npc`,
# `lines`, `char`) have no fixed length and are refused, the message naming
# the argument `arg`.
.unit_to_mm <- function(u, call = rlang::caller_env(), arg = "margin") {
  mm_per <- c(
    points = 25.4 / 72.27,
    pt = 25.4 / 72.27,
    bigpts = 25.4 / 72,
    mm = 1,
    cm = 10,
    inches = 25.4,
    picas = 12 * 25.4 / 72.27,
    dida = 25.4 / 72.27 * 1238 / 1157,
    cicero = 12 * 25.4 / 72.27 * 1238 / 1157,
    scaledpts = 25.4 / 72.27 / 65536
  )
  type <- grid::unitType(u)
  # an arithmetic unit (`unit(1, "cm") + unit(2, "mm")`) is absolute when
  # every unit in it is
  leaves <- unique(unlist(grid::unitType(u, recurse = TRUE)))
  bad <- setdiff(leaves, names(mm_per))
  if (length(bad)) {
    cli::cli_abort(
      c(
        "{.arg {arg}} must be in absolute units such as {.val pt} or {.val mm}, not {.val {bad}}.",
        i = "Give it as a number of mm, or in {.val pt}, {.val cm} or {.val in}."
      ),
      call = call
    )
  }
  simple <- type %in% names(mm_per)
  if (all(simple)) {
    return(as.numeric(u) * unname(mm_per[type]))
  }
  .arith_unit_mm(u)
}

# The lengths, in mm, of grid units some of which are arithmetic (sums,
# minima, maxima of absolute units), which only grid can evaluate. grid
# converts on the current device and starts a page on it, so the conversion
# runs on a throwaway null device (no file), and the device that was current
# before is made current again; the user's open device gets no extra page.
.arith_unit_mm <- function(u) {
  prev <- grDevices::dev.cur()
  grDevices::pdf(NULL)
  on.exit(
    {
      grDevices::dev.off()
      if (prev > 1L) grDevices::dev.set(prev)
    },
    add = TRUE
  )
  grid::convertUnit(u, "mm", valueOnly = TRUE)
}
