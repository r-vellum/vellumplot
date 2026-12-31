#' @include classes.R elements.R theme-tree.R theme.R
NULL

# Layout geometry constants (mm). Font sizes, tick length, and panel spacing
# come from the resolved theme; only the legend geometry and the generic gutter
# padding remain fixed here.
.PAD_MM <- 1.4

# The room between neighbouring legend labels along a colour bar or a row of
# bins, and a legend label's default margin (`.TEXT_MARGINS`).
.LEGEND_KEY_LABEL_GAP_MM <- 1.6

# The text margins (mm, t / r / b / l) the titles, axis titles, tick
# labels, legend titles and labels and strip text take when their element
# sets none (`element_text(margin =)`): the room around their text. Each of
# these elements takes its own margin, not one set on a parent element,
# which matches ggplot2's complete themes, where each of them sets its own.
# A secondary axis title mirrors its axis's (the top x title takes the
# bottom one's top margin below it), and so do the secondary tick labels.
# A tick label's margin on the panel's side is its gap from the ticks, the
# far one its gap from the axis title; a legend title's bottom margin is its
# gap above the keys and a legend label's margin on the side facing its key
# (the left for labels right of the keys, the top for labels under a
# horizontal colour bar, ...) its gap from the key.
.TEXT_MARGINS <- list(
  plot.title = c(1, 0, 1, 0) * .PAD_MM,
  plot.subtitle = c(1, 0, 1, 0) * .PAD_MM / 2,
  plot.caption = c(1, 0, 1, 0) * .PAD_MM / 2,
  plot.tag = c(1, 0, 1, 0) * .PAD_MM / 2,
  axis.title.x = c(1, 0, 1, 0) * .PAD_MM / 2,
  axis.title.y = c(0, 1, 0, 1) * .PAD_MM / 2,
  axis.text.x = c(1, 0, 1, 0) * .PAD_MM / 2,
  axis.text.y = c(0, 1, 0, 1) * .PAD_MM / 2,
  legend.title = c(0, 0, 1.2, 0),
  legend.text = c(1, 1, 1, 1) * .LEGEND_KEY_LABEL_GAP_MM,
  strip.text = c(1, 1, 1, 1) * .PAD_MM
)

# The text elements that take the margin of another when they set none of
# their own: the strips of each direction take `strip.text`'s, whose
# default (`.TEXT_MARGINS`) is theirs too.
.TEXT_MARGIN_FROM <- c(strip.text.x = "strip.text", strip.text.y = "strip.text")

# The margins (mm, t / r / b / l) of a resolved text element `el`; none for
# a blank one, nor on a side left NA (`ggplot2::margin_part()`) where the
# element has no default margin to fill it from.
.el_margin <- function(el) {
  if (.is_blank(el) || is.null(el@margin)) {
    return(c(0, 0, 0, 0))
  }
  m <- rep_len(as.numeric(el@margin), 4L)
  m[is.na(m)] <- 0
  m
}

# The room a text element's margins add across its text: above and below
# (`.margin_v()`) or left and right (`.margin_h()`).
.margin_v <- function(el) sum(.el_margin(el)[c(1L, 3L)])
.margin_h <- function(el) sum(.el_margin(el)[c(2L, 4L)])

# The gap (mm) between an axis's ticks and its tick labels `el` on `side`
# ("x.bottom", "x.top", "y.left" or "y.right"): the labels' margin on the
# side facing the panel.
.axis_text_gap <- function(el, side) {
  m <- .el_margin(el)
  switch(side, x.bottom = m[1], x.top = m[3], y.left = m[2], y.right = m[4])
}

# Where a text element's margins move its text from the centre of its box
# (mm, `c(x, y)`, y up): half the difference of the opposite margins.
.margin_shift <- function(el) {
  m <- .el_margin(el)
  c((m[4] - m[2]) / 2, (m[3] - m[1]) / 2)
}

# A text element `el` with its margins mirrored across (`"v"`: top and
# bottom swapped, for the secondary x axis title above the panels; `"h"`:
# left and right, for the secondary y axis title on the right).
.mirror_margin <- function(el, dir) {
  if (.is_blank(el) || is.null(el@margin)) {
    return(el)
  }
  m <- rep_len(as.numeric(el@margin), 4L)
  el@margin <- if (dir == "v") m[c(3, 2, 1, 4)] else m[c(1, 4, 3, 2)]
  el
}

.LEGEND_BAR_MM <- 6 # colour-bar thickness
.LEGEND_ROW_GAP_MM <- 1.4 # vertical gap between key rows
.LEGEND_INNER_PAD_MM <- 1.4 # legend content inset
# Narrowest a facet panel may get beside per-panel legends before they are
# collected into the plot's legend instead.
.PANEL_LEGEND_MIN_MM <- 25
.LEGEND_MIN_BAR_MM <- 22 # minimum colour-bar length
.LEGEND_TICK_MM <- 1.6 # colour-bar break tick length

# A trained position range can be a single point (min == max) -- e.g. one
# distinct value under coord_fixed()/coord_sf(). Its width is 0, which as a `null`
# track weight collapses the panel to nothing under respect = TRUE. Floor a
# degenerate (zero / non-finite) span to 1 so the panel keeps a finite extent.
.nonzero_span <- function(x) if (!is.finite(x) || x == 0) 1 else x

# The scale ranges a `facet_grid(space =)` layout sizes its panels by: `w`,
# one per column, the range of the column's horizontal scale (its first
# panel's, as ggplot2 takes the top row's), and `w0` the shared horizontal
# scale's; `h` and `h0` the same for the rows and the vertical scales. The
# horizontal scale is x, or y under coord_flip() (`flip`). NULL for a
# direction `space` keeps fixed.
.free_space_spans <- function(built, space, C, R, flip = FALSE) {
  span <- function(sc) {
    .nonzero_span(abs(diff(range(as.numeric(sc$domain), na.rm = TRUE))))
  }
  panels <- built$panels
  sh <- built$scales
  first <- function(key, k) {
    Find(function(p) identical(as.integer(p[[key]]), as.integer(k)), panels)
  }
  h <- if (flip) "y" else "x"
  v <- if (flip) "x" else "y"
  out <- list()
  if (space %in% c("free_x", "free")) {
    out$w <- vapply(
      seq_len(C),
      function(k) span(first("c", k)[[paste0(h, "_sc")]] %||% sh[[h]]),
      1
    )
    out$w0 <- span(sh[[h]])
  }
  if (space %in% c("free_y", "free")) {
    out$h <- vapply(
      seq_len(R),
      function(k) span(first("r", k)[[paste0(v, "_sc")]] %||% sh[[v]]),
      1
    )
    out$h0 <- span(sh[[v]])
  }
  out
}

# The longest string in a vector (by character count). For an empty vector it
# returns "0" -- a one-character width floor so an axis with no labels still
# reserves a sane gutter. Labels that are all blank (`labels = NULL` hides
# them) give "", so the gutter keeps only the ticks.
.longest <- function(x) {
  if (.all_blank_labels(x)) {
    return("")
  }
  x <- x[nzchar(x)]
  if (!length(x)) {
    return("0")
  }
  x[which.max(nchar(x))]
}

# The widest of a set of tick labels as the element `el` draws them (its family,
# face, weight and size, with tabular figures as `.axis_text_grob()` sets them),
# for the axis sizers to measure. The most characters is not the widest
# in a proportional font ("1111111" against "WWWW"). Empty -> "0", as
# `.longest()`; labels that are not plain strings fall back to it.
.widest <- function(x, el = NULL) {
  if (!is.character(x)) {
    return(.longest(x))
  }
  if (.all_blank_labels(x)) {
    return("")
  }
  x <- x[!is.na(x) & nzchar(x)]
  if (length(x) < 2L) {
    return(if (length(x)) x else "0")
  }
  x[which.max(.el_strwidth(x, el, features = .TNUM))]
}

# The tick labels that can set an axis track: the widest and the one with the
# most lines. Along the axis an unrotated label's extent follows its width,
# across it its line count; rotated, the two swap and mix, so the sizers
# measure both (as drawn) and take the larger.
.axis_probe <- function(x, el = NULL) {
  if (!is.character(x)) {
    return(.longest(x))
  }
  w <- .widest(x, el)
  x <- x[!is.na(x) & nzchar(x)]
  if (!length(x)) {
    return(w)
  }
  lines <- lengths(strsplit(x, "\n", fixed = TRUE))
  unique(c(w, x[which.max(lines)]))
}

# Are there labels and are they all blank, as a hidden scale's are?
.all_blank_labels <- function(x) {
  is.character(x) && length(x) > 0L && all(!is.na(x) & !nzchar(x))
}

.txt <- function(label, fontsize, rot = 0) {
  vellum::vl_text_grob(
    label,
    rot = rot,
    gp = vellum::vl_gpar(fontsize = fontsize)
  )
}

# A text grob for measuring `label` as a resolved theme element draws it: its
# size, family, face, weight, cex and line height. The track sizers
# below measure through it, so a wide or heavy theme font reserves the room it
# actually draws at instead of the default family's.
.el_txt <- function(label, el, rot = 0, features = NULL) {
  vellum::new_vl_text_grob(
    label,
    rot = rot,
    gp = .el_gpar_text(el, features = features)
  )
}

# The element an axis title with name `name` is sized with: blank when the
# name is NULL or "", so an axis without a title keeps no track for it, not
# even its margins, as `theme(axis.title.x = element_blank())` keeps none.
.axis_title_el <- function(el, name) {
  if (is.null(name) || (is.character(name) && identical(c(name), ""))) {
    return(element_blank())
  }
  el
}

# Size of a text gutter/band track from a resolved theme element: the measured
# text extent in the element's font plus `pad_mm`, or zero when the element is
# blank (so the track collapses).
.track_h <- function(el, label, pad_mm, rot = 0) {
  if (.is_blank(el)) {
    return(vellum::new_vl_unit(0, "mm"))
  }
  h <- .measure_mm("h", list(label, el, rot), function() {
    vellum::vl_grob_height(.el_txt(label, el, rot))
  })
  vellum::new_vl_unit(h + pad_mm, "mm")
}
.track_w <- function(el, label, pad_mm, rot = 0) {
  if (.is_blank(el)) {
    return(vellum::new_vl_unit(0, "mm"))
  }
  w <- .measure_mm("w", list(label, el, rot), function() {
    vellum::vl_grob_width(.el_txt(label, el, rot))
  })
  vellum::new_vl_unit(w + pad_mm, "mm")
}

# The mm size of one measured text box, kept in the compile's text-metric
# memo under `tag` and everything it depends on (`parts`: the
# label, the resolved element, as its properties, and the rotation, wrap
# width or other arguments), so a layout solved again on the same plot (a
# row dropped; the end-tick spacers) measures no text twice.
# `size()` gives the box's size as a unit (`vl_grob_height()` / `vl_grob_width()`),
# converted to mm once. Outside a compile nothing is kept.
.measure_mm <- function(tag, parts, size) {
  memo <- .ctx_memo()
  if (is.null(memo)) {
    return(vellum::vl_convert(size(), "mm"))
  }
  parts <- lapply(parts, function(x) {
    if (S7::S7_inherits(x)) S7::props(x) else x
  })
  key <- paste0("size\u0001", tag, "\u0001", rlang::hash(parts))
  hit <- memo[[key]]
  if (!is.null(hit)) {
    return(hit)
  }
  out <- vellum::vl_convert(size(), "mm")
  assign(key, out, envir = memo)
  out
}

# The most of the page height the wrapped facet strips may take between them
# before long strip labels fall back to one clipped line.
.STRIP_WRAP_MAX_SHARE <- 0.25

# The tallest of the facet strip labels `labs` (element `el`) wrapped to
# `wrap_mm`, padding included (mm).
.strip_wrapped_h <- function(labs, el, wrap_mm) {
  gp <- .el_gpar_text(el)
  hs <- vapply(
    labs,
    function(l) {
      .measure_mm("strip-h", list(l, el, wrap_mm), function() {
        vellum::vl_grob_height(.strip_text_grob(l, 0, gp, el, wrap_mm))
      })
    },
    numeric(1)
  )
  max(hs) + .margin_v(el)
}

# The width of the row strips of labels `labs` (element `el`, its angle
# their rotation, `.strip_rot()`), their left and right margins included:
# turned a quarter, the height of their tallest label; at any other angle,
# the widest label as it is drawn.
.row_strip_w <- function(labs, el) {
  if (.is_blank(el) || !length(labs)) {
    return(.track_h(el, .strip_probe(labs, el), .margin_h(el)))
  }
  rot <- .strip_rot(el, "y")
  if (rot %% 180 == 90) {
    return(.track_h(el, .strip_probe(labs, el), .margin_h(el)))
  }
  labs <- if (is.list(labs)) labs else as.list(labs)
  w <- max(vapply(
    labs,
    function(l) {
      .measure_mm("strip-w", list(l, el, rot), function() {
        vellum::vl_grob_width(.strip_text_grob(l, rot, .el_gpar_text(el), el))
      })
    },
    numeric(1)
  ))
  vellum::new_vl_unit(w + .margin_h(el), "mm")
}

# The rotation (degrees) of the strips along `dir` ("x": the wrap and column
# strips, "y": the row strips): their element's angle, else level for a
# wrap or column strip and turned a quarter for a row strip (vellumplot's
# default, `strip.text.y`'s angle in the complete themes).
.strip_rot <- function(el, dir) {
  def <- if (dir == "x") 0 else 90
  if (.is_blank(el)) {
    return(def)
  }
  el@angle %||% def
}

# The height of the wrap / column strips of labels `labs` (element `el`),
# their top and bottom margins included: level, the height of their tallest
# label; turned (`strip.text.x`'s angle), the tallest label as it is drawn.
.col_strip_h <- function(labs, el) {
  rot <- .strip_rot(el, "x")
  if (.is_blank(el) || !length(labs) || rot %% 180 == 0) {
    return(.track_h(el, .strip_probe(labs, el), .margin_v(el)))
  }
  labs <- if (is.list(labs)) labs else as.list(labs)
  h <- max(vapply(
    labs,
    function(l) {
      .measure_mm("strip-h-rot", list(l, el, rot), function() {
        vellum::vl_grob_height(.strip_text_grob(l, rot, .el_gpar_text(el), el))
      })
    },
    numeric(1)
  ))
  vellum::new_vl_unit(h + .margin_v(el), "mm")
}

# The width the wrap / column strip labels `labs` wrap to (theme `rt`) on
# panels `per_mm` wide, when each strip row may take `cap_mm` of height: NA
# (one line) when no label is wider than its strip, the strips do not clip
# (`strip.clip = "off"` lets a label overflow instead), the panel width is
# unknown, or the wrapped labels would be taller than the cap (they stay on
# one line, clipped, rather than squeeze the panels away). The one rule of
# a lone plot (`.build_layout()`) and of an aligned composition cell
# (`.comp_wrap_titles()`).
.strip_wrap_fit <- function(labs, rt, per_mm, cap_mm) {
  el <- rt[["strip.text.x"]]
  if (
    !length(labs) ||
      .is_blank(el) ||
      .strip_rot(el, "x") != 0 ||
      identical(rt[["strip.clip"]], "off") ||
      !isTRUE(per_mm > .margin_h(el))
  ) {
    return(NA_real_)
  }
  w <- per_mm - .margin_h(el)
  gp <- .el_gpar_text(el)
  wraps <- vapply(labs, function(l) .strip_wraps(l, 0, gp, w), logical(1))
  if (!any(wraps) || isTRUE(.strip_wrapped_h(labs, el, w) > cap_mm)) {
    return(NA_real_)
  }
  w
}

# The most of the page height a row of wrapped x tick labels may take before
# the labels fall back to one line (and thin when they collide):
# taller, wrapping them would squeeze the panels to slivers. Looser
# than the strips' cap: a plot of a normal size often wraps long labels to a
# third of its height, which reads better than thinning them.
.X_WRAP_MAX_SHARE <- 0.5

# Do x tick labels wrapped to budgets `wrap_mm` (`.x_wrap_budget()`) fit in
# `.X_WRAP_MAX_SHARE` of `avail_h` (mm: the page height less its margins, or
# a composition row's share of it)? The row is measured as `.x_track_h()`
# sizes it, with `tick` (mm) the room of the axis's ticks
# (`.axis_tick_room()`); `top` measures the secondary (top) labels.
.x_wrap_fits <- function(
  rt,
  labs,
  wrap_mm,
  avail_h,
  tick = .axis_tick_room(rt, "x.bottom", list()),
  top = FALSE
) {
  if (!.any_wrap(wrap_mm) || !is.finite(avail_h)) {
    return(TRUE)
  }
  h <- .x_track_h(rt, labs, tick, 0, wrap_mm, top = top)
  vellum::vl_convert(h, "mm") <= .X_WRAP_MAX_SHARE * avail_h
}

# The wrap budgets of the x tick labels of scale `sc` on a panel column
# `per_mm` wide (`.x_wrap_budget()`), or NA when they keep one line: they
# fit, or wrapped they would take more than their share of `avail_h`
# (`.x_wrap_fits()`). `natural` and `widths` as for `.x_wrap_budget()`
# (measured only when needed); `engaged` keeps wrapping once engaged; `tick`
# the room of the axis's ticks (a secondary axis's: the top side's), `top`
# whether the labels are a secondary axis's (`axis.text.x.top`). The
# one wrap measure of a plot (`.build_layout()`) and of an aligned
# composition's cells (`.comp_wrap_x()`).
.x_wrap_at <- function(
  sc,
  rt,
  per_mm,
  avail_h,
  natural = .tick_natural_mm(sc$labels, .x_text_el(rt, top)),
  widths = function() .tick_widths_mm(sc$labels, .x_text_el(rt, top)),
  engaged = FALSE,
  tick = .axis_tick_room(rt, if (top) "x.top" else "x.bottom", sc),
  top = FALSE
) {
  out <- .x_wrap_budget(
    sc,
    per_mm,
    natural,
    widths,
    .tick_gap_mm(.x_text_el(rt, top)),
    engaged = engaged
  )
  if (!.x_wrap_fits(rt, sc$labels, out, avail_h, tick, top = top)) {
    return(NA_real_)
  }
  if (!.x_wrap_narrows(sc$labels, .x_text_el(rt, top), out)) {
    return(NA_real_)
  }
  out
}

# Does wrapping the x tick labels `labs` to budgets `wrap_mm` (one per
# label, NA for one kept on one line) narrow every label it must: is each
# label wider than its budget broken, at its spaces or by
# `.hyphenate_label()`, into words narrower than the whole label? A label
# that is one word the wrap cannot break (too short to hyphenate, a number
# or code, or too long for `.HYPHEN_MAX_LINES` pieces) stays as wide as it
# is and overprints its neighbours, which a wrapped axis does not thin.
# Such labels keep one line instead, and thin where they collide
# (`.x_labels_collide()`). Rich labels wrap as they always have.
.x_wrap_narrows <- function(labs, el, wrap_mm) {
  if (!.any_wrap(wrap_mm) || !is.character(labs)) {
    return(TRUE)
  }
  wrap_mm <- rep_len(wrap_mm, length(labs))
  for (i in which(is.finite(wrap_mm) & wrap_mm > 0 & !is.na(labs))) {
    whole <- .el_strwidth(labs[[i]], el, features = .TNUM)
    if (whole <= wrap_mm[[i]]) {
      next
    }
    l <- .hyphenate_label(labs[[i]], el, wrap_mm[[i]])
    words <- strsplit(l, "\\s+", perl = TRUE)[[1]]
    words <- words[nzchar(words)]
    if (
      length(words) &&
        max(.el_strwidth(words, el, features = .TNUM)) >= whole - 0.01
    ) {
      return(FALSE)
    }
  }
  TRUE
}

# A run of CJK characters (Han, kana, Hangul, full-width forms): text that
# sets no spaces between words and may break between any two characters.
.CJK_RE <- "[\\x{3040}-\\x{30ff}\\x{3400}-\\x{4dbf}\\x{4e00}-\\x{9fff}\\x{f900}-\\x{faff}\\x{ac00}-\\x{d7af}\\x{ff00}-\\x{ffef}]"

# The pieces of `text` a line may break between, in order (each keeping the
# space that follows it): words at their spaces, every CJK character on its
# own.
.break_units <- function(text) {
  words <- regmatches(text, gregexpr("[^ ]+ *| +", text))[[1]]
  unlist(lapply(words, function(w) {
    if (!grepl(paste0("(*UTF8)", .CJK_RE), w, perl = TRUE)) {
      return(w)
    }
    regmatches(
      w,
      gregexpr(
        paste0("(*UTF8)", .CJK_RE, " *|(?:(?!", .CJK_RE, ").)+"),
        w,
        perl = TRUE
      )
    )[[1]]
  }))
}

# Lines of break units `units` (`.break_units()`) filled greedily up to
# `width_mm`, `measure(text)` giving a piece's width (mm): a unit wider than
# the line alone is broken between its characters, or with `force
# = FALSE` keeps a line of its own. Returns the lines, each a vector of
# pieces.
.fill_lines <- function(units, width_mm, measure, force = TRUE) {
  lines <- list()
  cur <- character()
  fits <- function(x) {
    measure(sub(" +$", "", paste(x, collapse = ""))) <= width_mm
  }
  for (u in units) {
    if (fits(c(cur, u))) {
      cur <- c(cur, u)
      next
    }
    if (length(cur)) {
      lines <- c(lines, list(cur))
      cur <- character()
    }
    if (fits(u) || !force) {
      cur <- u
      next
    }
    # (too wide alone: break it between characters, at least one a line)
    ch <- strsplit(u, "")[[1]]
    piece <- character()
    for (chr in ch) {
      if (length(piece) && !fits(paste0(c(piece, chr), collapse = ""))) {
        lines <- c(lines, list(paste(piece, collapse = "")))
        piece <- character()
      }
      piece <- c(piece, chr)
    }
    cur <- paste(piece, collapse = "")
  }
  if (length(cur)) {
    lines <- c(lines, list(cur))
  }
  lines
}

# `label` broken into lines no wider than `width_mm` in element `el`'s font
# where vellum's own wrap (at spaces, plain text only) cannot: a
# rich `vl_md()` label by its runs, each line ending in a line break; plain
# text with CJK characters between them; and a word longer than the line
# between its characters (`force = FALSE`, an axis title: the word keeps
# its line, as vellum's wrap keeps it). A plain label vellum wraps itself
# (every word fits, no CJK), a `vl_tex()` label and an unknown width come back
# unchanged.
.prewrap_label <- function(label, el, width_mm, force = TRUE) {
  if (!is.finite(width_mm) || width_mm <= 0 || .is_blank(el)) {
    return(label)
  }
  family <- el@family %||% ""
  size <- el@size
  cex <- el@cex %||% 1
  weight <- .el_weight(el)
  measure_as <- function(face, scale = 1) {
    function(x) {
      if (!nzchar(x)) {
        return(0)
      }
      vellum::vl_strwidth(
        x,
        family = family,
        fontface = face,
        fontsize = size * scale,
        cex = cex,
        unit = "mm",
        fontweight = weight
      )
    }
  }
  if (is.character(label) && length(label) == 1L && !is.na(label)) {
    m <- measure_as(el@face %||% "plain")
    paras <- strsplit(label, "\n", fixed = FALSE)[[1]]
    need <- vapply(
      paras,
      function(p) {
        grepl(paste0("(*UTF8)", .CJK_RE), p, perl = TRUE) ||
          (force && any(vapply(strsplit(p, " +")[[1]], m, 0) > width_mm))
      },
      NA
    )
    if (!any(need)) {
      return(label)
    }
    out <- vapply(
      paras,
      function(p) {
        lines <- .fill_lines(.break_units(p), width_mm, m, force)
        paste(
          vapply(
            lines,
            function(l) sub(" +$", "", paste(l, collapse = "")),
            ""
          ),
          collapse = "\n"
        )
      },
      ""
    )
    return(paste(out, collapse = "\n"))
  }
  if (!inherits(label, "vellum::vellum_md_label")) {
    return(label)
  }
  runs <- attr(label, "runs")
  # each run's pieces, with the run they came from
  pieces <- list()
  for (r in runs) {
    if (isTRUE(r$brk)) {
      pieces <- c(pieces, list(list(brk = TRUE)))
      next
    }
    # A `$...$` run is one formula: split at its spaces, every piece would
    # carry the whole formula and draw it once per piece.
    units <- if (is.null(r$math)) .break_units(r$text) else r$text
    for (u in units) {
      pieces <- c(pieces, list(utils::modifyList(r, list(text = u))))
    }
  }
  # (a line of runs measured as vellum composes it, less its trailing space)
  as_label <- function(rs) {
    n <- length(rs)
    if (n) {
      rs[[n]]$text <- sub(" +$", "", rs[[n]]$text)
    }
    attr(label, "runs") <- rs
    attr(label, "text") <- paste(vapply(rs, `[[`, "", "text"), collapse = "")
    label
  }
  line_w <- function(rs) .el_strwidth(as_label(rs), el)
  out <- list()
  cur <- list()
  brk <- function() {
    n <- length(cur)
    if (n) {
      cur[[n]]$text <- sub(" +$", "", cur[[n]]$text)
    }
    out <<- c(out, cur, list(list(brk = TRUE)))
    cur <<- list()
  }
  for (pc in pieces) {
    if (isTRUE(pc$brk)) {
      brk()
      next
    }
    if (length(cur) && line_w(c(cur, list(pc))) > width_mm) {
      brk()
    }
    if (
      force && is.null(pc$math) && !length(cur) && line_w(list(pc)) > width_mm
    ) {
      # (a word longer than the line: broken between its characters)
      lines <- .fill_lines(pc$text, width_mm, function(x) {
        line_w(list(utils::modifyList(pc, list(text = x))))
      })
      for (j in seq_along(lines)) {
        cur <- list(utils::modifyList(pc, list(text = lines[[j]])))
        if (j < length(lines)) brk()
      }
      next
    }
    cur <- c(cur, list(pc))
  }
  out <- c(out, cur)
  if (!length(out) || identical(out, runs)) {
    return(label)
  }
  attr(label, "runs") <- out
  attr(label, "text") <- paste(
    vapply(out, function(r) if (isTRUE(r$brk)) "\n" else r$text, ""),
    collapse = ""
  )
  label
}

# The figure bands, by kind: each one's theme element (`el`), the hjust it
# takes when its element sets none, the theme setting that aligns it with
# the panel columns or the whole plot (`position`; NULL for the tag, which
# sits in the corner) and whether it wraps to its band's width (`wraps`; the
# tag is a short corner mark kept on one line). The one band spec of a lone
# plot and a composition: they measure
# (`.track_h_band()`) and draw (`.draw_band_kind()`) every band from it.
.BANDS <- list(
  tag = list(el = "plot.tag", hjust = 0, position = NULL, wraps = FALSE),
  title = list(
    el = "plot.title",
    hjust = 0,
    position = "plot.title.position",
    wraps = TRUE
  ),
  subtitle = list(
    el = "plot.subtitle",
    hjust = 0,
    position = "plot.title.position",
    wraps = TRUE
  ),
  caption = list(
    el = "plot.caption",
    hjust = 1,
    position = "plot.caption.position",
    wraps = TRUE
  )
)

# The resolved theme element of band `kind` (`.BANDS`) in theme `rt`.
.band_el <- function(rt, kind) rt[[.BANDS[[kind]]$el]]

# Whether band `kind` (`.BANDS`: the title, subtitle or caption) spans the
# panel columns rather than the whole plot: its theme setting
# (`plot.title.position` for the title and subtitle, `plot.caption.position`)
# is "panel", as in ggplot2 by default. Never for the tag.
.band_on_panels <- function(rt, kind) {
  key <- .BANDS[[kind]]$position
  !is.null(key) && identical(rt[[key]] %||% "panel", "panel")
}

# --- the figure frame ---------------------------------------------------------
# The chrome around an inner grid (a plot's panel grid, an aligned
# composition's cells): the tag, title and subtitle bands and a legend above
# it, a legend and the caption band below it, and legend columns either side.
# A lone plot and an aligned composition emit these tracks through the same
# functions; they differ in what they pass: a composition puts a gap
# (`panel.spacing`) between its collected legend and the cells, sizes a side
# legend after its rows are known (its height is the cells' rows less the
# frame's), packs its legend as collected, and keeps its tags per row of
# cells inside the inner grid, while a plot's tag is a frame row and its
# band widths follow the bands' position settings.

# Add band `kind` (`.BANDS`) with label `label` as a row of `H`, wrapped to
# `width` mm when the band wraps (`.track_h_band()`); its track index, NA
# for no label.
.frame_band_row <- function(H, rt, kind, label, width = NA_real_) {
  # (an empty string is no band either: it has nothing to draw)
  if (is.null(label) || (is.character(label) && identical(c(label), ""))) {
    return(NA_integer_)
  }
  w <- if (.BANDS[[kind]]$wraps) width else NA_real_
  .tk_add(H, .track_h_band(.band_el(rt, kind), label, w))
}

# Add the frame rows above the inner grid to `H`, top down: the tag (`tag`:
# TRUE for a plot's own; a composition's tags sit in its inner grid), the title and subtitle wrapped to `title_w` mm, and a legend
# row of height `legend` (a unit, NULL for none) followed by `gap` (NULL for
# none). Returns their track indices, NA for those left out.
.frame_rows_top <- function(
  H,
  rt,
  labels,
  title_w,
  legend = NULL,
  gap = NULL,
  tag
) {
  # (the tag measured as drawn, rotated by its element's angle)
  tag_row <- if (tag) .frame_band_row(H, rt, "tag", labels$tag) else NA_integer_
  title_row <- .frame_band_row(H, rt, "title", labels$title, title_w)
  subtitle_row <- .frame_band_row(H, rt, "subtitle", labels$subtitle, title_w)
  legend_row <- NA_integer_
  if (!is.null(legend)) {
    legend_row <- .tk_add(H, legend)
    if (!is.null(gap)) .tk_add(H, gap)
  }
  list(
    tag_row = tag_row,
    title_row = title_row,
    subtitle_row = subtitle_row,
    legend_row = legend_row
  )
}

# Add the frame rows below the inner grid to `H`, top down: `gap` (NULL for
# none) and a legend row of height `legend` (NULL for none), then the
# caption wrapped to `caption_w` mm. Returns their track indices.
.frame_rows_bottom <- function(
  H,
  rt,
  labels,
  caption_w,
  legend = NULL,
  gap = NULL
) {
  legend_row <- NA_integer_
  if (!is.null(legend)) {
    if (!is.null(gap)) {
      .tk_add(H, gap)
    }
    legend_row <- .tk_add(H, legend)
  }
  list(
    legend_row = legend_row,
    caption_row = .frame_band_row(H, rt, "caption", labels$caption, caption_w)
  )
}

# Add a legend column of width `width` (a unit) on `side` ("left", before
# the inner columns, or "right", after them) to `W`, with `gap` (NULL for
# none) between it and the inner columns. Returns its track index.
.frame_legend_col <- function(W, width, side, gap = NULL) {
  if (identical(side, "left")) {
    at <- .tk_add(W, width)
    if (!is.null(gap)) {
      .tk_add(W, gap)
    }
    return(at)
  }
  if (!is.null(gap)) {
    .tk_add(W, gap)
  }
  .tk_add(W, width)
}

# Where the panel columns `cols` (first, last) of the width tracks `wu` sit
# under a locked aspect on a `page_width` x `page_height` inch page: the
# layout engine shrinks the `null` tracks of the looser direction until one
# null unit is the same size both ways, and centres the grid in the plot's
# content box. Returns `c(l, r, w)`: the left and right edges of the columns
# (mm from the content box's left) and the box's width; NULL when the page
# size is unknown.
.respect_span_mm <- function(wu, hu, cols, page_width, page_height, rt) {
  if (is.null(page_width) || is.null(page_height)) {
    return(NULL)
  }
  m <- .panel_mm(wu, hu, page_width, page_height, rt, respect = TRUE)[["w"]]
  if (!is.finite(m)) {
    return(NULL)
  }
  pm <- rep_len(rt[["plot.margin"]] %||% 0, 4L)
  box <- page_width * 25.4 - pm[2] - pm[4]
  at <- vapply(
    wu,
    function(u) {
      wt <- .null_weight(u)
      if (wt > 0) {
        wt * m
      } else {
        tryCatch(vellum::vl_convert(u, "mm"), error = function(e) 0)
      }
    },
    numeric(1)
  )
  off <- (box - sum(at)) / 2
  c(
    l = off + sum(at[seq_len(cols[1] - 1L)]),
    r = off + sum(at[seq_len(cols[2])]),
    w = box
  )
}

# The width (mm) a band of element `el` aligned with the panel columns at
# `span` (`.respect_span_mm()`) wraps to: the room from its anchor (the
# columns' left edge, centre or right edge, by the element's hjust, else
# `default_hjust`) to the edge of the plot's content box on the side the
# text runs to, both sides for a centred band.
.anchored_wrap_mm <- function(span, el, default_hjust) {
  h <- .band_anchor(el@hjust %||% default_hjust)$x
  at <- span[["l"]] + h * (span[["r"]] - span[["l"]])
  room <- c(
    if (h < 1) (span[["w"]] - at) / (1 - h),
    if (h > 0) at / h
  )
  max(min(room), 0)
}

# The width (mm) of the widest word of band label `label` set in element
# `el`, 0 for no label or a blank element. A rich label is measured by its
# plain text.
.widest_word_mm <- function(label, el) {
  if (is.null(label) || .is_blank(el)) {
    return(0)
  }
  words <- unique(strsplit(.label_text(label), "\\s+")[[1]])
  words <- words[nzchar(words)]
  if (!length(words)) {
    return(0)
  }
  max(vapply(
    words,
    function(w) {
      .measure_mm("word-w", list(w, el), function() {
        vellum::vl_grob_width(vellum::vl_text_grob(w, gp = .el_gpar_text(el)))
      })
    },
    numeric(1)
  ))
}

# Height (mm) of a full-width title/subtitle/caption band. `band_w` is the mm
# width the band spans; when finite the label wraps to it (less the
# element's left and right margins), so a long band grows to as many lines
# as it needs, and its top and bottom margins add to it. Measured through the
# *same* grob the drawer uses (`.band_text_grob`), so the reserved height and
# the drawn text never disagree.
.track_h_band <- function(el, label, band_w) {
  if (.is_blank(el)) {
    return(vellum::vl_unit(0, "mm"))
  }
  h <- .measure_mm("band", list(label, el, band_w), function() {
    vellum::vl_grob_height(.band_text_grob(label, el, band_w))
  })
  vellum::vl_unit(h + .margin_v(el), "mm")
}

# Height (mm) of the x tick-label row. Measured through the *same* grob the axis
# drawer builds (`.axis_text_grob`), so a rotated or wrapped label reserves the
# height it actually draws at. `wrap_mm` is the mm budget (NA = no wrap): one
# for every label, or one per label in `label`. `n_dodge` stacks that many
# label rows (`guide_axis(n.dodge =)`), each the label's own height apart.
# `label` may be several labels: the tallest counts. With the labels blank
# the row keeps `tick_mm`, the room of the ticks, as ggplot2's axis does.
.track_h_axis <- function(
  el,
  label,
  pad_mm,
  rot = 0,
  wrap_mm = NA_real_,
  n_dodge = 1L,
  tick_mm = 0
) {
  if (.is_blank(el)) {
    return(vellum::new_vl_unit(tick_mm, "mm"))
  }
  # hidden labels (all blank): the ticks only
  if (.all_blank_labels(label)) {
    return(vellum::new_vl_unit(pad_mm, "mm"))
  }
  per_label <- length(wrap_mm) > 1L && length(wrap_mm) == length(label)
  hs <- vapply(
    seq_along(label),
    function(i) {
      wi <- if (per_label) wrap_mm[[i]] else wrap_mm
      .measure_mm("axis-h", list(label[[i]], el, rot, wi), function() {
        vellum::vl_grob_height(.axis_text_grob(
          label[[i]],
          el,
          c("centre", "top"),
          rot = rot,
          wrap_mm = wi
        ))
      })
    },
    numeric(1)
  )
  h <- vellum::new_vl_unit(max(hs), "mm")
  if (n_dodge > 1L) {
    h <- vellum::new_vl_unit(
      n_dodge * vellum::vl_convert(h, "mm") + (n_dodge - 1L) * .DODGE_GAP_MM,
      "mm"
    )
  }
  h + vellum::new_vl_unit(pad_mm, "mm")
}

# Width (mm) of the y tick-label gutter: the widest label (rotated as drawn),
# times `n_dodge` staggered columns. `label` may be several labels: the widest
# counts. With the labels blank the gutter keeps `tick_mm`, the room of the
# ticks, as ggplot2's axis does.
.track_w_axis <- function(
  el,
  label,
  pad_mm,
  rot = 0,
  n_dodge = 1L,
  tick_mm = 0
) {
  if (.is_blank(el)) {
    return(vellum::new_vl_unit(tick_mm, "mm"))
  }
  if (.all_blank_labels(label)) {
    return(vellum::new_vl_unit(pad_mm, "mm"))
  }
  # tabular figures, as `.axis_text_grob()` draws the tick labels
  tnum_w <- function(l) {
    .measure_mm("tnum-w", list(l, el, rot), function() {
      vellum::vl_grob_width(.el_txt(l, el, rot, features = .TNUM))
    })
  }
  if (length(label) > 1L) {
    ws <- vapply(label, tnum_w, numeric(1))
    label <- label[[which.max(ws)]]
  }
  w <- tnum_w(label)
  if (n_dodge > 1L) {
    w <- n_dodge * w + (n_dodge - 1L) * .DODGE_GAP_MM
  }
  vellum::new_vl_unit(w + pad_mm, "mm")
}

# Gap (mm) between staggered rows / columns of dodged axis labels.
.DODGE_GAP_MM <- 0.8

# Build the panel + gutter layout. In the simplest single-panel case the columns
# are [ y-title | y-labels | panel(null) ] and the rows [ panel(null) | x-labels
# | x-title ]; faceting, strips, a legend track, and the title/subtitle/tag/
# caption bands add further tracks (see the column/row builders below for the
# full track order). Gutter tracks are absolute (mm) from grobwidth/grobheight
# measurement; the panel track is `null` so it absorbs the remaining space.
# Width of the legend column: room for the widest swatch/bar/key needed by any
# guide, plus the widest label or title across all guides. Level/break labels are
# always plain strings; a guide title may be a rich `vl_md()` object, so it is
# measured directly (never folded into the character vector, which would coerce
# it to a mangled string).
# The width (mm) one guide needs: the wider of its key+label body and its title.
.guide_col_width <- function(g, m) {
  if (g$kind == "color_bivariate") {
    return(.bi_geom(g, m)$width)
  }
  if (isTRUE(g$sc$bins)) {
    return(.bins_geom(g, m)$width)
  }
  labs <- .guide_labels(g)
  lw <- .mm_tw(labs, m$text_fs, m$text_el)
  body <- if (g$kind %in% c("color_continuous", "color_steps")) {
    m$pad +
      .bar_w_mm(g, m) +
      .lab_gap(m, identical(g$sc$bar_label_pos, "left")) +
      lw
  } else if (!is.null(g$key_cols)) {
    # keys split into columns (`.legend_fit()`): each column as
    # wide as its padded key and its widest label, `legend.spacing` apart
    nc <- length(.key_col_widths(g, m))
    nc * m$pad + sum(.key_col_widths(g, m)) + (nc - 1L) * m$spacing
  } else {
    m$pad + .guide_key_w(g, m) + m$lab_gap + lw
  }
  tw <- if (m$show_title && !is.null(g$sc$name)) {
    .mm_tw_any(g$sc$name, m$title_fs, m$title_el)
  } else {
    0
  }
  max(body, tw)
}

# Can guide `g` split its keys into a grid: a legend of keys with labels,
# not a colour bar, binned bar or a bivariate square? Nested bubbles share one
# baseline in a vertical legend and cannot split there; a `horizontal` legend
# draws them as a row of plain size keys, which wrap like any other.
.guide_keylist <- function(g, horizontal = FALSE) {
  no_grid <- c("color_continuous", "color_steps", "color_bivariate")
  if (!horizontal) {
    no_grid <- c(no_grid, "size_nested")
  }
  !isTRUE(g$sc$bins) && !g$kind %in% no_grid
}

# Where the `k` keys of guide `g` sit in its key grid: a vertical guide
# (`horizontal = FALSE`) fills its `g$key_cols` columns top to bottom, a
# horizontal one its `g$key_rows` rows left to right (one column / row when
# the guide is not split). `row` / `col` per key, and the grid's `nr` / `nc`.
.key_grid <- function(k, g, horizontal = FALSE) {
  i <- seq_len(k) - 1L
  if (horizontal) {
    nc <- max(1L, ceiling(k / (g$key_rows %||% 1L)))
    nr <- max(1L, ceiling(k / nc))
    list(row = i %/% nc + 1L, col = i %% nc + 1L, nr = nr, nc = nc)
  } else {
    nr <- max(1L, ceiling(k / (g$key_cols %||% 1L)))
    nc <- max(1L, ceiling(k / nr))
    list(row = i %% nr + 1L, col = i %/% nr + 1L, nr = nr, nc = nc)
  }
}

# The width (mm) of each key column of a vertical guide split into columns
# (`g$key_cols`): its key and its widest label.
.key_col_widths <- function(g, m) {
  labs <- .guide_labels(g)
  kg <- .key_grid(length(labs), g)
  key_d <- .guide_key_w(g, m)
  vapply(
    seq_len(kg$nc),
    function(j) {
      key_d + m$lab_gap + .mm_tw(labs[kg$col == j], m$text_fs, m$text_el)
    },
    0
  )
}

# The width (mm) of each key column of a horizontal guide split into rows
# (`g$key_rows`): the widest of its keys' cells (key, label and spacer), so
# the keys of every row line up.
.key_cell_cols <- function(g, m) {
  labs <- .guide_labels(g)
  kg <- .key_grid(length(labs), g, horizontal = TRUE)
  cellw <- .guide_key_w(g, m) +
    m$lab_gap +
    vapply(labs, .mm_tw, 0, fs = m$text_fs, el = m$text_el) +
    m$spacing
  vapply(seq_len(kg$nc), function(j) max(cellw[kg$col == j]), 0)
}

# A legend's `guides` fitted to the room it stacks them in, `avail` mm (a
# non-finite `avail` splits nothing). Beside the panels (`horizontal`
# FALSE), every keyed guide taller than `avail` alone is split into as few
# key columns as fit that height (`g$key_cols`); a guide where not even one
# key row fits under its title takes one key per column (and the layout may
# leave the legend out, `.legend_overruns()`). Above or below them, every
# keyed guide wider than `avail` alone is split into as few key rows as fit
# that width (`g$key_rows`), one key per row as far as it goes, and a
# stepped colour bar sized to its labels and too long for `avail` is capped
# to fit instead (`g$max_len`) and thins its labels (`.steps_h_geom()`).
.legend_fit <- function(guides, m, avail, horizontal = FALSE) {
  lapply(guides, function(g) {
    if (horizontal) {
      g$key_rows <- NULL
      g$max_len <- NULL
    } else {
      g$key_cols <- NULL
    }
    # (a guide laid out across the legend's direction, `g$dir`, is not split)
    g$dir <- g$dir %||%
      .guide_direction(g, m, if (horizontal) "horizontal" else "vertical")
    across <- .guide_horizontal(g) != horizontal
    if (!is.finite(avail) || across) {
      return(g)
    }
    if (
      horizontal &&
        identical(g$kind, "color_steps") &&
        !isTRUE(g$sc$bins) &&
        is.null(g$sc$bar_width)
    ) {
      over <- .steps_h_width_mm(g, m) - avail
      if (over > 0) {
        g$max_len <- .steps_h_geom(g, m)$len - over
      }
      return(g)
    }
    size <- function() {
      if (horizontal) .guide_w_mm(g, m) else .guide_h_mm(g, m)
    }
    if (!.guide_keylist(g, horizontal = horizontal) || size() <= avail) {
      return(g)
    }
    k <- length(.guide_labels(g))
    if (horizontal) {
      for (r in seq_len(k)[-1L]) {
        g$key_rows <- r
        if (sum(.key_cell_cols(g, m)) <= avail) {
          break
        }
      }
      return(g)
    }
    th <- if (isTRUE(m$show_title) && !is.null(g$sc$name)) {
      m$title_h + m$title_gap
    } else {
      0
    }
    pitch <- max(.guide_key_h(g, m), m$text_h) + m$row_gap
    per <- max(1L, floor((avail - th) / pitch))
    nc <- as.integer(ceiling(k / per))
    if (nc > 1L) {
      g$key_cols <- nc
    }
    g
  })
}

# Pack a vertical legend's guides into columns that each fit `avail_h` (mm) --
# the height the legend column has to work with (roughly the figure height). A
# non-finite `avail_h` (the default, and every horizontal / composition path)
# keeps everything in one column, so behaviour is unchanged unless the caller
# opts in with a real height. Greedy top-to-bottom fill; a lone guide taller than
# `avail_h` still gets its own column (nothing else it can do). Returns a list of
# integer index vectors, one per column.
.legend_columns <- function(guides, m, avail_h) {
  n <- length(guides)
  if (!n) {
    return(list())
  }
  if (!is.finite(avail_h) || n == 1L) {
    return(list(seq_len(n)))
  }
  hs <- vapply(guides, .guide_h_mm, 0, m = m)
  cols <- list()
  cur <- integer(0)
  cur_h <- 0
  for (i in seq_len(n)) {
    inc <- if (length(cur)) m$spacing + hs[i] else hs[i]
    if (length(cur) && (cur_h + inc) > avail_h) {
      cols <- c(cols, list(cur))
      cur <- i
      cur_h <- hs[i]
    } else {
      cur <- c(cur, i)
      cur_h <- cur_h + inc
    }
  }
  c(cols, list(cur))
}

# Does a legend run off its box even wrapped (`.legend_fit()`)? `cols`: a
# legend beside the panels taller than the height it wraps to (`side_avail_h`, per side), a key row of a guide
# alone being taller, or one that wrapping into columns made take more than
# `.LEGEND_SPLIT_MAX_SHARE` of the width it shares with the panels
# (`panels_w`, mm, their total width beside it): it goes rather
# than squeeze them; `rows`: one above or below them wider than `row_w` (mm), a
# single key being wider. FALSE where the room is unknown. Per side
# (`left`, `right`, `top`, `bottom`); `cols` is any of the first two, `rows`
# any of the last two.
# The most of the width beside the panels a legend wrapped into key columns
# may take: two thirds, so the panels keep at least half its width.
.LEGEND_SPLIT_MAX_SHARE <- 2 / 3

.legend_overruns <- function(
  groups,
  rt,
  side_avail_h,
  row_w,
  panels_w = NA_real_,
  across = c(side = Inf, row = Inf)
) {
  m <- .legend_metrics(rt)
  # (the sides whose legend goes for its width, not its height)
  wide_sides <- character()
  cols <- vapply(
    c(left = "left", right = "right"),
    function(sd) {
      g <- groups[[sd]]
      h <- side_avail_h[[sd]]
      if (!length(g) || !is.finite(h)) {
        return(FALSE)
      }
      a <- across[["side"]]
      if (.legend_tallest_mm(g, m, h, across = a) > h + 0.01) {
        return(TRUE)
      }
      if (!isTRUE(is.finite(panels_w))) {
        return(FALSE)
      }
      w <- vellum::vl_convert(.legend_width(g, rt, h, a), "mm")
      w1 <- vellum::vl_convert(.legend_width(g, rt, across = a), "mm")
      # (the panels and the legend share `panels_w + w` whatever the
      # legend's packing)
      too <- .legend_side_too_wide(g, rt, w, w1, panels_w + w)
      if (isTRUE(attr(too, "wide"))) {
        wide_sides <<- c(wide_sides, sd)
      }
      too
    },
    NA
  )
  avail_w <- row_w - m$margin[2] - m$margin[4]
  rows <- vapply(
    c(top = "top", bottom = "bottom"),
    function(sd) {
      if (!is.finite(avail_w)) {
        return(FALSE)
      }
      g <- .guides_directed(groups[[sd]], m, "horizontal")
      g <- .legend_fit(g, m, avail_w, horizontal = TRUE)
      # (a vertical guide here, split into the key columns that fit the
      # height it may take, as the packing splits it)
      a <- across[["row"]]
      g <- .legend_fit(g, m, a - m$margin[1] - m$margin[3])
      length(g) > 0L &&
        max(vapply(g, .guide_w_mm, 0, m = m)) > avail_w + 0.01
    },
    NA
  )
  out <- c(cols, rows)
  attr(out, "wide") <- wide_sides
  attr(out, "cols") <- any(cols)
  attr(out, "rows") <- any(rows)
  out
}

# Does a legend that packing into key columns widened from `w1` to `wn` mm
# take more than `.LEGEND_SPLIT_MAX_SHARE` of the width `total_mm` it
# shares with the panels beside it (the panels and the packed legend)? The
# one rule of a lone plot (`.legend_overruns()`) and a composition cell
# (`.comp_wrap_titles()`).
.legend_split_too_wide <- function(wn, w1, total_mm) {
  isTRUE(wn > w1 + 0.01 && wn > .LEGEND_SPLIT_MAX_SHARE * total_mm + 0.01)
}

# Does a legend of guides `g` (theme `rt`) beside the panels take too much
# of the width `total_mm` it shares with them, so it goes rather than
# squeeze them? Either a horizontal guide among them is too wide
# (`.legend_too_wide_across()`, the "wide" attribute), or packing it into
# key columns widened it from `w1` to `wn` mm past its share
# (`.legend_split_too_wide()`). The one rule of a lone plot
# (`.legend_overruns()`) and a composition's cells
# (`.comp_wrap_titles()`) and collected legend.
.legend_side_too_wide <- function(g, rt, wn, w1, total_mm) {
  wide <- .legend_too_wide_across(g, rt, total_mm)
  out <- wide || .legend_split_too_wide(wn, w1, total_mm)
  attr(out, "wide") <- wide
  out
}

# Does a legend of guides `g` (theme `rt`) beside the panels hold a guide
# laid out across it (a horizontal guide) that takes more than
# `.LEGEND_SPLIT_MAX_SHARE` of the width `total_mm` it shares with the
# panels, or leaves them less than `.PANEL_MIN_MM`? The legend is judged at
# its natural width, before its horizontal guides are laid across into the
# rows a share of the page fits (`.legend_across_mm()`): that packing widens
# them as the page widens, so a share judged after it would keep and drop
# the legend by turns as the page grows. Judged before it, the legend is
# kept from one page width on. The natural width lays a horizontal guide's
# keys out as ggplot2's `guide_legend()` does by default, in rows of
# `.LEGEND_ROW_KEYS` (`.legend_natural_across()`).
.legend_too_wide_across <- function(g, rt, total_mm) {
  if (!length(g) || !isTRUE(is.finite(total_mm))) {
    return(FALSE)
  }
  m <- .legend_metrics(rt)
  gd <- .guides_directed(g, m, "vertical")
  if (!any(vapply(gd, .guide_horizontal, NA))) {
    return(FALSE)
  }
  w <- vellum::vl_convert(
    .legend_width(g, rt, across = .legend_natural_across(gd, m)),
    "mm"
  )
  total_mm - w < .PANEL_MIN_MM ||
    w > .LEGEND_SPLIT_MAX_SHARE * total_mm + 0.01
}

# How many keys a row of a horizontal legend guide holds in ggplot2's
# default layout (`guide_legend()`: `nrow = ceiling(n / 5)`).
.LEGEND_ROW_KEYS <- 5L

# The width (mm, legend margins included) that a legend's horizontal
# guides `gd` (laid out in their directions, `.guides_directed()`; `m` the
# legend metrics) take with their keys in rows of `.LEGEND_ROW_KEYS`, the
# widest of them: the across budget that packs each into that layout.
.legend_natural_across <- function(gd, m) {
  w <- vapply(
    gd,
    function(g) {
      if (!.guide_horizontal(g)) {
        return(0)
      }
      if (.guide_keylist(g, horizontal = TRUE)) {
        k <- length(.guide_labels(g))
        g$key_rows <- max(1L, as.integer(ceiling(k / .LEGEND_ROW_KEYS)))
      }
      .guide_w_mm(g, m)
    },
    0
  )
  max(w) + m$margin[2] + m$margin[4] + 0.01
}

# Available height (mm) for a vertical legend that spans the whole figure height,
# less its top/bottom margins. `NULL` page height -> Inf (single column).
.legend_avail_h <- function(page_height, rt) {
  if (is.null(page_height)) {
    return(Inf)
  }
  m <- .legend_metrics(rt)
  page_height * 25.4 - m$margin[1] - m$margin[3]
}

# The direction legend guide `g` is laid out in: its own `direction =`,
# else the theme's `legend.direction` (`m$direction`), else that of the
# legend box it sits in (`orient`: horizontal above or below the panels,
# vertical beside or inside them), as in ggplot2.
.guide_direction <- function(g, m, orient) {
  g$sc$guide_direction %||% m$direction %||% orient
}

# `guides`, each given the direction it is laid out in (`g$dir`,
# `.guide_direction()`) in a legend box of direction `orient`. Recomputed on
# every call, so a guide packed once and packed again in another box takes
# that box's direction.
.guides_directed <- function(guides, m, orient) {
  lapply(guides, function(g) {
    g$dir <- .guide_direction(g, m, orient)
    .bar_from_keys(g, m)
  })
}

# A colour bar or stepped bar (`g`, laid out in `g$dir`) sized by the
# theme's key size where the theme sets it, as ggplot2 4 sizes its bars:
# `legend.key.width` is a vertical bar's thickness and a fifth of a
# horizontal one's length, `legend.key.height` a horizontal bar's
# thickness and a fifth of a vertical one's length. The guide's own
# `barwidth` / `barheight` (kept in `g$bar_own`, so a guide directed again
# starts from them) win; a theme that sets neither leaves the bar sized to
# its labels.
.bar_from_keys <- function(g, m) {
  if (!g$kind %in% c("color_continuous", "color_steps") || isTRUE(g$sc$bins)) {
    return(g)
  }
  if (is.null(g$bar_own)) {
    g$bar_own <- list(w = g$sc$bar_width, h = g$sc$bar_height)
  }
  horiz <- .guide_horizontal(g)
  w <- g$bar_own$w
  if (is.null(w) && isTRUE(m$key_w_set)) {
    w <- m$key_w * (if (horiz) 5 else 1)
  }
  h <- g$bar_own$h
  if (is.null(h) && isTRUE(m$key_h_set)) {
    h <- m$key_h * (if (horiz) 1 else 5)
  }
  g$sc["bar_width"] <- list(w)
  g$sc["bar_height"] <- list(h)
  g
}

# Is guide `g` laid out horizontally (`g$dir`, `.guides_directed()`)?
.guide_horizontal <- function(g) identical(g$dir, "horizontal")

# The width and the height (mm) guide `g` takes laid out in its direction
# (`g$dir`): a horizontal guide's keys in a row under its title, a vertical
# one's stacked.
.guide_w_mm <- function(g, m) {
  if (.guide_horizontal(g)) .guide_width_mm(g, m) else .guide_col_width(g, m)
}
.guide_h_mm <- function(g, m) {
  if (.guide_horizontal(g)) {
    .guide_height_h_mm(g, m)
  } else {
    .guide_height_mm(g, m)
  }
}

# A legend's guides packed into the room its box has: the one packing that
# sizes a legend's track and that `.draw_legends()` draws, so the drawn
# legend always matches the room reserved for it. A vertical legend (beside
# the panels, `orient = "vertical"`) packs its guides into as many columns
# as it takes to fit `avail` mm of height (`.legend_columns()`), a guide
# taller than that alone splitting its keys into columns
# (`.legend_fit()`; `fit = FALSE`: not split); a horizontal one (above or
# below them) into rows that fit `avail` mm of width less the legend's side
# margins (`.legend_rows()`, `.legend_fit()`). Inf packs one column (row).
# A guide laid out across the legend (a horizontal guide beside the panels,
# a vertical one above or below them) splits its keys into rows (columns)
# that fit `across` mm the other way (`.legend_across_mm()`), as a guide
# along a legend above or below the panels wraps; Inf splits none.
# `orient` is the direction of the legend's place, which its guides take
# unless they or the theme set their own (`.guide_direction()`); the
# theme's `legend.box` (`m$box`) may stack them the other way, a row of
# guides beside the panels or a column of them above or below, which wraps
# into no further columns (rows) and splits no keys, as the room `avail`
# and `across` run the other way. `along_box = TRUE` reads `avail` and
# `across` along and across the stacking of `legend.box` instead, so a row
# of guides wraps into rows of `avail` mm of width: an inside legend's,
# which has no side of the panels to run along and so wraps either way.
# Returns a `vellumplot_legend_pack`: `orient` (the direction the guides
# stack in), `side_orient` (the direction of the legend's place), the
# metrics `m`, the packed
# `guides`, `groups` (the guides' indices per column, or per row), `sizes`
# (each column's width, or each row's height, mm), `stacks` (each guide's
# height in a vertical legend, its width in a horizontal one, mm), `tallest`
# (a vertical legend's tallest column, a horizontal one's rows, mm, margins
# left out) and the box
# (`width`, `height`, mm, the legend margins included). `m` is the legend
# metrics of the theme `rt` (`.legend_metrics()`); `collected` packs a
# composition's collected legend (`.check_bar_label_position()`).
.legend_pack <- function(
  guides,
  rt,
  orient = "vertical",
  avail = Inf,
  fit = TRUE,
  m = .legend_metrics(rt),
  collected = FALSE,
  across = Inf,
  along_box = FALSE
) {
  guides <- .guides_directed(guides, m, orient)
  guides <- .check_bar_label_position(guides, orient, collected, m)
  box <- m$box %||% orient
  if (!identical(box, orient) && !along_box) {
    avail <- Inf
    across <- Inf
  }
  out <- if (identical(box, "horizontal")) {
    .legend_pack_h(guides, m, avail, across)
  } else {
    .legend_pack_v(guides, m, avail, fit, across)
  }
  structure(
    c(list(orient = box, side_orient = orient, m = m), out),
    class = "vellumplot_legend_pack"
  )
}

# The colour bars among `guides` checked to put their labels on a side of
# their direction (`g$dir`, `.guide_direction()`, else the legend box's
# `orient`: a vertical bar runs up, a horizontal one right): "right" or
# "left" of a vertical bar, "top" or "bottom" of a horizontal one. ggplot2
# errors on any other side, and so does this, rather than draw the labels
# where they were not asked for. A composition's collected legend
# (`collected = TRUE`) packs its cells' guides in a direction of its own,
# which a plot drawn alone may not share: there a side across a bar whose
# direction neither the guide nor the theme (`m$direction`) set falls back
# to the default side, as the plot's own legend had no say in it. Returns
# the guides.
.check_bar_label_position <- function(
  guides,
  orient,
  collected = FALSE,
  m = NULL
) {
  for (k in seq_along(guides)) {
    g <- guides[[k]]
    dir <- g$dir %||% orient
    ok <- if (identical(dir, "horizontal")) {
      c("top", "bottom")
    } else {
      c("right", "left")
    }
    pos <- g$sc$bar_label_pos
    if (is.null(pos) || pos %in% ok) {
      next
    }
    own_dir <- g$sc$guide_direction
    theme_dir <- m$direction
    if (collected && is.null(own_dir) && is.null(theme_dir)) {
      guides[[k]]$sc["bar_label_pos"] <- list(NULL)
      next
    }
    fn <- if (identical(g$kind, "color_steps") || isTRUE(g$sc$bins)) {
      "guide_coloursteps"
    } else {
      "guide_colourbar"
    }
    own <- .guide_position(g)
    other <- setdiff(c("horizontal", "vertical"), dir)
    hint <- if (!is.null(own_dir)) {
      "The guide's own {.code direction = {.val {dir}}} makes the bar {dir}: give {.code {fn}(label.position = )} a side of it, or the guide {.code direction = {.val {other}}}."
    } else if (!is.null(theme_dir)) {
      "{.code theme(legend.direction = {.val {dir}})} makes the bar {dir}: give {.code {fn}(label.position = )} a side of it, or the guide {.code direction = {.val {other}}}."
    } else if (!is.null(own)) {
      "The guide's own {.code position = {.val {own}}} makes the bar {dir}: give {.code {fn}(label.position = )} a side of it, or the guide {.code direction = {.val {other}}}."
    } else {
      "Give {.code {fn}(label.position = )} a side of the bar, or the guide {.code direction = {.val {other}}}."
    }
    cli::cli_abort(
      c(
        "On a {dir} colour bar, {.arg label.position} must be {.or {.val {ok}}}, not {.val {pos}}.",
        i = hint
      ),
      class = "vellumplot_error_label_position",
      call = NULL
    )
  }
  guides
}

.legend_pack_v <- function(guides, m, avail_h, fit = TRUE, across = Inf) {
  if (fit) {
    guides <- .legend_fit(guides, m, avail_h)
  }
  # (the horizontal guides among them, fitted to the width they may take)
  guides <- .legend_fit(
    guides,
    m,
    across - m$margin[2] - m$margin[4],
    horizontal = TRUE
  )
  cols <- .legend_columns(guides, m, avail_h)
  stacks <- vapply(guides, .guide_h_mm, 0, m = m)
  colw <- vapply(
    cols,
    function(idx) max(vapply(guides[idx], .guide_w_mm, 0, m = m)),
    0
  )
  col_h <- vapply(
    cols,
    function(idx) sum(stacks[idx]) + (length(idx) - 1L) * m$spacing,
    0
  )
  inner_w <- if (length(cols)) {
    sum(colw) + (length(cols) - 1L) * m$spacing
  } else {
    0
  }
  tallest <- max(0, col_h)
  list(
    guides = guides,
    groups = cols,
    sizes = colw,
    stacks = stacks,
    tallest = tallest,
    width = inner_w + m$margin[2] + m$margin[4],
    height = tallest + m$margin[1] + m$margin[3]
  )
}

.legend_pack_h <- function(guides, m, avail_w, across = Inf) {
  room <- avail_w - m$margin[2] - m$margin[4]
  guides <- .legend_fit(guides, m, room, horizontal = TRUE)
  # (the vertical guides among them, fitted to the height they may take)
  guides <- .legend_fit(guides, m, across - m$margin[1] - m$margin[3])
  rows <- .legend_rows(guides, m, room)
  stacks <- vapply(guides, .guide_w_mm, 0, m = m)
  hs <- vapply(
    rows,
    function(idx) {
      max(0, vapply(guides[idx], .guide_h_mm, 0, m = m))
    },
    0
  )
  row_w <- vapply(
    rows,
    function(idx) sum(stacks[idx]) + (length(idx) - 1L) * m$spacing,
    0
  )
  h <- if (length(hs)) sum(hs) + (length(hs) - 1L) * m$spacing else 0
  list(
    guides = guides,
    groups = rows,
    sizes = hs,
    stacks = stacks,
    tallest = h,
    width = max(0, row_w) + m$margin[2] + m$margin[4],
    height = h + m$margin[1] + m$margin[3]
  )
}

# Width (mm) a vertical legend reserves on `avail_h` mm of height: its
# packed box (`.legend_pack()`).
.legend_width <- function(guides, rt, avail_h = Inf, across = Inf) {
  pack <- .legend_pack(guides, rt, "vertical", avail_h, across = across)
  vellum::vl_unit(pack$width, "mm")
}

# The height (mm) of the tallest column a vertical legend's guides pack into
# on `avail_h` mm (`.legend_pack()`), `m` its metrics: more than
# `avail_h` only when a guide alone is taller even with its keys split into
# columns (`fit = FALSE`: not split).
.legend_tallest_mm <- function(
  guides,
  m,
  avail_h,
  fit = TRUE,
  across = Inf
) {
  .legend_pack(
    guides,
    NULL,
    "vertical",
    avail_h,
    fit = fit,
    m = m,
    across = across
  )$tallest
}

# The widest block (mm) that, centred on the tracks `span[1]` to `span[2]` of
# the width tracks `widths`, stays inside their `avail_w` mm (the `null`
# tracks sharing what the fixed ones leave): what a legend above or below
# the panels, centred on their columns, may take before it wraps into rows.
# Inf when `avail_w` is unknown. A legend justified off centre
# (`just`, `legend.justification`) keeps to the tracks themselves,
# so it can sit flush with either end of them.
.centred_room_mm <- function(widths, span, avail_w, just = 0.5) {
  if (!is.finite(avail_w)) {
    return(Inf)
  }
  wp <- .unit_parts(widths)
  fixed <- ifelse(wp$weight > 0, 0, wp$mm)
  one <- max((avail_w - sum(fixed, na.rm = TRUE)) / sum(wp$weight), 0)
  at <- ifelse(wp$weight > 0, wp$weight * one, wp$mm)
  at[is.na(at)] <- 0
  if (!isTRUE(all.equal(just, 0.5))) {
    return(sum(at[seq(span[1], span[2])]))
  }
  centre <- (sum(at[seq_len(span[1] - 1L)]) + sum(at[seq_len(span[2])])) / 2
  2 * max(min(centre, avail_w - centre), 0)
}

# The room a legend above or below the panels has along its row, on the
# width tracks `widths` laid out on `avail_w` mm (the `null` tracks sharing
# what the fixed ones leave): the tracks `band[1]` to `band[2]` it may move
# across (`w`, mm) and where in them the tracks `span[1]` to `span[2]` it is
# justified on lie (`x0`, mm from the left end of `band`, and `span_w`, mm).
# `w` is Inf when `avail_w` is unknown.
.legend_row_room <- function(widths, span, avail_w, band) {
  if (!is.finite(avail_w)) {
    return(list(w = Inf, x0 = NA_real_, span_w = NA_real_))
  }
  wp <- .unit_parts(widths)
  fixed <- ifelse(wp$weight > 0, 0, wp$mm)
  one <- max((avail_w - sum(fixed, na.rm = TRUE)) / sum(wp$weight), 0)
  at <- ifelse(wp$weight > 0, wp$weight * one, wp$mm)
  at[is.na(at)] <- 0
  lo <- sum(at[seq_len(band[1] - 1L)])
  list(
    w = sum(at[seq(band[1], band[2])]),
    x0 = sum(at[seq_len(span[1] - 1L)]) - lo,
    span_w = sum(at[seq(span[1], span[2])])
  )
}

# How far (mm, rightwards) a legend `w` mm wide above or below the panels
# moves from where its justification `just` puts it on the tracks it is
# justified on, to stay inside its row's `room` (`.legend_row_room()`). 0
# when it fits there or is wider than the whole row. A centred legend
# wider than those tracks overhangs both ends alike; a justified one starts
# at their left end, as `.push_justified()` leaves it no slack to share out.
.legend_row_shift <- function(room, w, just = 0.5) {
  if (is.null(room) || !is.finite(room$w) || !is.finite(w) || w > room$w) {
    return(0)
  }
  slack <- room$span_w - w
  if (!isTRUE(all.equal(just, 0.5))) {
    slack <- max(slack, 0)
  }
  left <- room$x0 + just * slack
  min(max(left, 0), room$w - w) - left
}

# Where along its row a legend above or below the panels sits: the
# horizontal part of the theme's `legend.justification` (0 left, 0.5
# centred, 1 right).
.legend_row_just <- function(rt) {
  (.legend_just(rt[["legend.justification"]]) %||% c(0.5, 0.5))[1]
}

# Height (mm) of a vertical legend drawn as one column: its guides stacked
# with their spacing, plus the legend margins. What an inside legend's box
# needs.
.legend_stack_height <- function(guides, rt) {
  m <- .legend_metrics(rt)
  guides <- .guides_directed(guides, m, "vertical")
  hs <- vapply(guides, .guide_h_mm, 0, m = m)
  sum(hs) + (length(hs) - 1L) * m$spacing + m$margin[1] + m$margin[3]
}

# The height (mm) one guide takes in a horizontal legend (top/bottom): a
# title line above its keys (or above bar + labels for a colour bar).
.guide_height_h_mm <- function(g, m) {
  th <- if (m$show_title) m$title_h + m$title_gap else 0
  # (keys split into rows, `.legend_fit()`, stack their rows)
  nr <- if (!is.null(g$key_rows)) {
    .key_grid(length(.guide_labels(g)), g, horizontal = TRUE)$nr
  } else {
    1L
  }
  if (g$kind == "color_bivariate") {
    .bi_geom(g, m)$height
  } else if (isTRUE(g$sc$bins)) {
    .bins_geom(g, m, horizontal = TRUE)$height
  } else if (g$kind %in% c("color_continuous", "color_steps")) {
    # A horizontal colour bar / stepped bar: title + bar thickness
    # (guide_colourbar(barheight=) or the theme default) + the label row.
    th +
      (g$sc$bar_height %||% m$bar_w) +
      m$text_h +
      .lab_gap(m, identical(g$sc$bar_label_pos, "top"), horizontal = TRUE)
  } else {
    th + nr * (max(.guide_key_h(g, m), m$text_h) + m$row_gap)
  }
}

# Pack a horizontal legend's guides into rows that each fit `avail_w` (mm),
# the width the legend has to work with: the horizontal twin of
# `.legend_columns()`. Greedy left-to-right fill; a lone guide wider than
# `avail_w` still gets its own row. A non-finite `avail_w` (the default)
# keeps every guide in one row, as before. Returns a list of integer index
# vectors, one per row.
.legend_rows <- function(guides, m, avail_w) {
  n <- length(guides)
  if (!n) {
    return(list())
  }
  if (!is.finite(avail_w) || n == 1L) {
    return(list(seq_len(n)))
  }
  ws <- vapply(guides, .guide_w_mm, 0, m = m)
  rows <- list()
  cur <- integer(0)
  cur_w <- 0
  for (i in seq_len(n)) {
    inc <- if (length(cur)) m$spacing + ws[i] else ws[i]
    if (length(cur) && (cur_w + inc) > avail_w) {
      rows <- c(rows, list(cur))
      cur <- i
      cur_w <- ws[i]
    } else {
      cur <- c(cur, i)
      cur_w <- cur_w + inc
    }
  }
  c(rows, list(cur))
}

# Height of a horizontal legend (top/bottom) on `avail_w` mm of width: its
# packed box (`.legend_pack()`), its guides in rows (one by default), each
# as tall as its tallest guide, the rows `legend.spacing` apart.
.legend_height <- function(guides, rt, avail_w = Inf, across = Inf) {
  pack <- .legend_pack(guides, rt, "horizontal", avail_w, across = across)
  vellum::vl_unit(pack$height, "mm")
}

# The most (mm) a guide laid out across its legend may take the other way
# (`.legend_pack(across = )`): `.LEGEND_SPLIT_MAX_SHARE` of the page's
# `page_in` inches (its width for a legend beside the panels, `side =
# "w"`, its height above or below them, `"h"`) less the plot margins. Inf
# on an unknown page.
.legend_across_mm <- function(page_in, rt, side = "w") {
  if (is.null(page_in) || !is.finite(page_in)) {
    return(Inf)
  }
  pm <- rep_len(rt[["plot.margin"]] %||% 0, 4L)
  edge <- if (side == "w") pm[2] + pm[4] else pm[1] + pm[3]
  .LEGEND_SPLIT_MAX_SHARE * max(page_in * 25.4 - edge, 0)
}

# Where a legend guide asked to go (`guide_legend(position =)` & co.), or NULL
# to follow the theme. A merged guide carries its members' shared position.
.guide_position <- function(g) {
  g$position %||% g$sc$guide_position
}

# The theme's legend position as one of "right" / "left" / "top" / "bottom" /
# "inside" / "none" (`legend.position = c(x, y)` is "inside", and an
# unplaced "auto" is "right").
.legend_default_position <- function(rt) {
  pos <- rt[["legend.position"]]
  if (!is.null(.legend_inside(rt))) {
    return("inside")
  }
  # (an "auto" legend not placed before the compile, `.resolve_auto_legend()`,
  # as in a composition's cell, goes on the right)
  if (identical(pos, "auto")) "right" else pos
}

# Split the guides by where they are drawn: each guide's own `position =`, else
# the theme's `legend.position`. Returns a named list of guide lists, one per
# position (empty when nothing goes there); `panel` holds the legends drawn
# beside each facet panel (see `.panel_legend_guides()`). `legend.position =
# "none"` hides every legend, whatever its guide asked for (as in ggplot2 3.5).
.legend_groups <- function(guides, rt) {
  out <- list(
    right = list(),
    left = list(),
    top = list(),
    bottom = list(),
    inside = list(),
    panel = list()
  )
  default <- .legend_default_position(rt)
  if (identical(default, "none")) {
    return(out)
  }
  for (g in guides) {
    p <- .guide_position(g) %||% default
    out[[p]] <- c(out[[p]], list(g))
  }
  out
}

# Which side of its panel a per-panel legend (`position = "panel"`) sits on:
# the side the theme's `legend.position` names, so the per-panel legends sit
# the way the plot's other legends do -- right of each panel by default, left,
# above or below it -- or "inside" each panel (at `legend.position.inside` /
# the justification) when the theme puts the legends inside.
.panel_legend_side <- function(pos) {
  if (pos %in% c("left", "right", "top", "bottom")) pos else "inside"
}

# A tiny ordered track builder: `add(unit)` appends a track and returns its
# 1-based index; `units()` returns the concatenated unit vector.
.tracks <- function() {
  e <- new.env(parent = emptyenv())
  e$u <- list()
  e
}
.tk_add <- function(t, u) {
  t$u[[length(t$u) + 1L]] <- u
  length(t$u)
}
.tk_units <- function(t) do.call(c, t$u)

# Tick labels are thinned only on a panel smaller than this share of the
# room they take end to end (`.axis_keep()`), and a y label's room is
# this share of its font size per line (its glyphs, not its line box).
.THIN_SHARE <- 0.25
# The least gap, as a share of the font size, that thinned x tick labels
# keep from their neighbours: about a word space, so two numbers side by
# side read as two (labels closer than this read as one, "170180", even
# when their ink does not overlap). Stacked y labels read apart as soon as
# their glyphs do not overlap, so they keep no gap.
.TICK_GAP_EM <- 0.25
.GLYPH_EM <- 0.75

# The least gap (mm) the axis drawer keeps between neighbouring tick labels
# of element `el` along axis `axis`: `.TICK_GAP_EM` of the font size for x
# labels, none for stacked y labels. Two labels collide when their centres
# are closer than half their extents together plus this gap. The one
# collision measure of the thinning (`.axis_keep()`) and of the x-label wrap
# (`.x_wrap_budget()`), so labels close enough to be thinned wrap instead
# wherever they can.
.tick_gap_mm <- function(el, axis = "x") {
  if (axis != "x") {
    return(0)
  }
  .TICK_GAP_EM * .el_gpar_text(el)@fontsize * 25.4 / 72
}

# The gap (mm) a wrapped x tick label keeps from its neighbours: the wrap
# budget is the distance between neighbouring ticks less this.
.TICK_WRAP_GAP_MM <- 1.5

# The natural (single-line) mm width of the widest of the tick labels `labs`,
# as the axis drawer builds them.
.tick_natural_mm <- function(labs, el) {
  .tick_width_mm(.widest(labs, el), el)
}

# The natural (single-line) mm width of one tick label `l`, as the axis
# drawer builds it (memoised, `.measure_mm()`).
.tick_width_mm <- function(l, el) {
  .measure_mm("tick-w", list(l, el), function() {
    vellum::vl_grob_width(.axis_text_grob(l, el, c("centre", "top")))
  })
}

# Does a tick-label wrap budget (one, or one per label) wrap any label?
.any_wrap <- function(wrap_mm) {
  any(is.finite(wrap_mm) & wrap_mm > 0)
}

# The natural (single-line) mm width of each tick label in `labs` (0 for a
# missing or empty one), as the axis drawer builds them.
.tick_widths_mm <- function(labs, el) {
  vapply(
    seq_along(labs),
    function(i) {
      l <- labs[[i]]
      if (!.is_rich(l) && (!length(l) || is.na(l[1]) || !nzchar(l[1]))) {
        return(0)
      }
      .tick_width_mm(l, el)
    },
    numeric(1)
  )
}

# The mm widths the x tick labels of scale `sc` wrap to on a panel `panel_mm`
# wide: one per break (NA for a label left on one line), or a single NA when
# none wraps. Wrapping engages only when two neighbouring labels collide by
# the axis drawer's measure (their centres closer than half their widths
# together plus `gap`, `.tick_gap_mm()`), so labels that fit keep their
# exact single-line layout and labels the drawer would thin wrap instead.
# Then every label wider than its budget wraps to it (alike, so similar
# labels wrap alike): the distance to its nearest neighbour less
# `.TICK_WRAP_GAP_MM`, so wrapped labels do not touch, or more beside a
# narrower neighbour. `natural_mm` is the widest label's width (labels no
# wider than the closest breaks less the gap cannot collide, so that check
# is cheap), `widths()` gives every label's width (`.tick_widths_mm()`),
# measured only when needed. Labels that cannot break (numbers, single short
# words: no space and no word long enough to hyphenate) do not wrap; a panel
# too small for them thins them instead (`.axis_keep()`). A word wider than
# its budget still takes a line of its own and can touch its neighbour. `engaged = TRUE` skips the
# collision test (wrapping already engaged at another width while the end
# spacers were solved), so the solve sees one consistent rule.
.x_wrap_budget <- function(
  sc,
  panel_mm,
  natural_mm,
  widths,
  gap,
  engaged = FALSE
) {
  b <- suppressWarnings(as.numeric(sc$breaks))
  n <- length(b)
  if (
    !isTRUE(panel_mm > 0) ||
      n < 2L ||
      length(sc$labels) != n ||
      !.labels_can_break(sc$labels)
  ) {
    return(NA_real_)
  }
  dom <- suppressWarnings(range(as.numeric(sc$domain)))
  span <- dom[2] - dom[1]
  ok <- which(is.finite(b))
  if (!isTRUE(is.finite(span) && span > 0) || length(ok) < 2L) {
    return(NA_real_)
  }
  pos <- (b[ok] - dom[1]) / span * panel_mm
  o <- order(pos)
  idx <- ok[o]
  pos <- pos[o]
  d <- diff(pos)
  if (!engaged && !isTRUE(natural_mm + gap > min(d))) {
    return(NA_real_)
  }
  w <- widths()[idx]
  hit <- d < (w[-1L] + w[-length(w)]) / 2 + gap
  if (!engaged && !any(hit)) {
    return(NA_real_)
  }
  # Each pair of neighbours shares the distance between their centres less
  # the gap: each label gets half of it, or what its neighbour leaves when
  # that one is narrower. A label's budget is twice its smallest share, so
  # no pair can overlap, and the budget grows smoothly with the panel.
  g <- .TICK_WRAP_GAP_MM
  m <- length(w)
  share <- function(dd, wn) pmax(dd / 2 - g / 2, dd - g - wn / 2)
  left <- c(Inf, share(d, w[-m]))
  right <- c(share(d, w[-1L]), Inf)
  budget <- 2 * pmin(left, right)
  wrap <- w > budget & budget > 0
  if (!any(wrap)) {
    return(NA_real_)
  }
  out <- rep(NA_real_, n)
  out[idx[wrap]] <- budget[wrap]
  out
}

# Can any of the tick labels `labs` break across lines: a plain label with a
# space, or with a word `.hyphenate_word()` could break (letters only, at
# least `2 * .HYPHEN_MIN` of them)? Rich labels wrap as they always have.
.labels_can_break <- function(labs) {
  if (!is.character(labs)) {
    return(TRUE)
  }
  labs <- labs[!is.na(labs)]
  any(grepl("\\s", labs, perl = TRUE)) ||
    any(grepl(
      paste0("(?:", .HYPHEN_LETTER, "|-){", 2L * .HYPHEN_MIN, ",}"),
      labs,
      perl = TRUE
    ))
}

# The x tick-label row height for labels `labs` wrapped to `wrap_mm` (NA:
# single-line; one per label, from `.x_wrap_budget()`), rotated `rot` and
# staggered over `n_dodge` rows; `top` for a secondary axis's labels.
.x_track_h <- function(
  rt,
  labs,
  tick,
  rot,
  wrap_mm,
  n_dodge = 1L,
  top = FALSE
) {
  el <- .x_text_el(rt, top)
  .track_h_axis(
    el,
    # wrapped labels: the one with the most lines need not be the longest
    # (short words wrap more), so measure them all
    if (.any_wrap(wrap_mm)) {
      labs
    } else {
      .axis_probe(labs, el)
    },
    tick + .margin_v(el),
    rot = rot,
    wrap_mm = wrap_mm,
    n_dodge = n_dodge,
    tick_mm = tick
  )
}

# The x tick labels' element: the primary (bottom) axis's, or with `top` the
# secondary (top) axis's.
.x_text_el <- function(rt, top = FALSE) {
  rt[[if (top) "axis.text.x.top" else "axis.text.x"]]
}

# Build the panel-grid layout for `built` (panels + scales + free flags). Returns
# the width/height track vectors plus the grid indices the seam needs to place
# panels, axes, strips, titles and the legend. The 1x1, no-facet, fixed-scale
# case reduces to a single-panel layout.
#
# A y-axis title longer than the panels it spans are tall (on a known page)
# wraps to their height, its column widening to the lines it takes, as a
# lone plot's title band wraps to its width: the layout is placed again with
# the title wrapped (`ytitle_wrap_mm`, which the drawer wraps to), and once
# more when that changed the height (`.solve_ytitle_wraps()`). A title still
# longer, one with a word so much longer than the panels that it would run
# off the page, or one that would take more than `.YTITLE_WRAP_MAX_LINES`
# lines, is recorded as not fitting (`lay$fit`),
# which the track model turns into its overrun (`.overrun_record()`): the
# layout solve leaves it out and says so (`.plan_solve()`). An aligned
# composition decides its cells' wraps on its grid by the same rule
# (`.ytitle_verdict()`, `.comp_wrap_titles()`) and passes them in
# (`ytitle_wrap_mm`). `legend_across` (mm) is the most a guide laid out
# across a legend beside the panels may take of the width, in place of the
# page's share (`.legend_across_mm()`): what an aligned composition cell,
# laid out on no page, takes of its share of the composition's
# (`.comp_plans()`).
.build_layout <- function(
  built,
  guides = list(),
  labels = list(),
  rt = .resolve_theme(.theme_default()),
  flip = FALSE,
  coord = NULL,
  marginal = NULL,
  page_height = NULL,
  page_width = NULL,
  wrap_x = TRUE,
  ytitle_wrap_mm = NA_real_,
  y2title_wrap_mm = NA_real_,
  xtitle_wrap_mm = NA_real_,
  legend_side_h = NA_real_,
  strip_wrap_mm = NA_real_,
  dropped_tracks = character(),
  polar_rmax = .POLAR_RMAX,
  legend_across = NA_real_,
  polar_reach = NULL,
  legend_row_w = NA_real_
) {
  rt <- .rt_dropping(rt, dropped_tracks)
  place <- function(wrap, strip_wrap_mm) {
    .build_layout_once(
      built,
      guides,
      labels,
      rt,
      flip,
      coord,
      marginal,
      page_height,
      page_width,
      wrap_x,
      ytitle_wrap_mm = wrap[1],
      y2title_wrap_mm = wrap[2],
      xtitle_wrap_mm = xtitle_wrap_mm,
      legend_side_h = legend_side_h,
      strip_wrap_mm = strip_wrap_mm,
      dropped_tracks = dropped_tracks,
      polar_rmax = polar_rmax,
      legend_across = legend_across,
      polar_reach = polar_reach,
      legend_row_w = legend_row_w
    )
  }
  # (an aligned composition cell, laid out on no box, is given its wraps,
  # `.comp_wrap_titles()`; the secondary y title
  # wraps and is left out as the primary is)
  solve <- function(strip_wrap_mm) {
    .solve_ytitle_wraps(
      function(wrap) place(wrap, strip_wrap_mm),
      c(ytitle_wrap_mm, y2title_wrap_mm),
      function(lay, sec) {
        .ytitle_need(
          lay,
          built,
          rt,
          flip,
          coord,
          page_width,
          page_height,
          sec = sec
        )
      }
    )
  }
  lay <- solve(strip_wrap_mm)
  if (is.finite(strip_wrap_mm)) {
    return(lay)
  }
  # An aspect-locked or polar panel's width is known only once the grid is
  # placed (its null tracks shrink to the locked shape), so its strips wrap
  # to the width the placed column gives them, and the layout is placed
  # again. Taller strips can shorten, and so narrow, a panel whose height
  # binds: each pass wraps to the column the last one left, until the wrap
  # holds, at most `.LOCKED_STRIP_PASSES` times. The wrap never ends wider
  # than the column: when the narrower column would make the strips too tall
  # for their cap, or the passes run out before the wrap holds, the strips
  # keep one line, clipped, as a plot's strips past the cap do.
  one_line <- lay
  for (pass in seq_len(.LOCKED_STRIP_PASSES + 1L)) {
    w <- .locked_strip_wrap(lay, built, rt, page_width, page_height)
    held <- lay$strip_wrap_mm %||% NA_real_
    if (!is.finite(w)) {
      return(if (is.finite(held)) one_line else lay)
    }
    if (is.finite(held) && w >= held - 0.01) {
      return(lay)
    }
    if (pass > .LOCKED_STRIP_PASSES) {
      break
    }
    lay <- solve(w)
  }
  one_line
}

# How many times an aspect-locked or polar layout is placed again for the
# width its facet strips wrap to (`.locked_strip_wrap()`).
.LOCKED_STRIP_PASSES <- 3L

# The width (mm) the wrap / column strips of an aspect-locked or polar
# layout `lay` wrap to on a `page_width` x `page_height` inch page: the
# narrowest placed panel column, by the rule of a plot whose panel width is
# known before placing (`.strip_wrap_fit()`, with the same cap on the
# strips' height). NA when the labels fit on one line, the layout is not
# locked, the page is unknown, or the wrapped strips would be too tall.
.locked_strip_wrap <- function(lay, built, rt, page_width, page_height) {
  fa <- built$fa
  labs <- c(fa$wrap_labels, fa$col_labels)
  if (!isTRUE(lay$respect) || !length(labs)) {
    return(NA_real_)
  }
  pm <- .lay_panel_mm(lay, c(page_width %||% NA, page_height %||% NA), rt)
  if (is.null(pm)) {
    return(NA_real_)
  }
  per_null <- attr(pm, "per_null")[["w"]]
  wt <- vapply(
    lay$panel_col,
    function(k) .null_weight(lay$widths[k]),
    numeric(1)
  )
  col_mm <- min(wt) * per_null
  rows <- if (identical(fa$type, "wrap")) lay$R else 1L
  content_h <- .layout_rooms(page_width, page_height, rt)$content_h
  .strip_wrap_fit(labs, rt, col_mm, .STRIP_WRAP_MAX_SHARE * content_h / rows)
}

# The most lines a y-axis title wraps onto before it is left out.
.YTITLE_WRAP_MAX_LINES <- 3L

# How long a y-axis title `name` (element `el`) is along its axis when
# wrapped to `wrap_mm` (NA: one line): `len` (mm, as drawn) and the lines it
# takes (the wrapped width over one line's). The one measure of a lone
# plot's (`.ytitle_need()`) and of an aligned composition cell's title
# (`.comp_wrap_titles()`). A wrapped title's box is as long as its wrap,
# but a plain word longer than that keeps its line and runs past both ends
# of the box: `word` is the longest word of a wrapped plain title (mm, 0
# otherwise), how far its ink reaches along the axis.
.ytitle_extent <- function(name, el, wrap_mm = NA_real_) {
  len <- .measure_mm("ytitle", list(name, el, wrap_mm), function() {
    vellum::vl_grob_height(.axis_title_grob(name, el, 90, wrap_mm))
  })
  word <- 0
  if (
    is.finite(wrap_mm) &&
      is.character(name) &&
      length(name) == 1L &&
      !is.na(name) &&
      !grepl(paste0("(*UTF8)", .CJK_RE), name, perl = TRUE)
  ) {
    word <- .widest_word_mm(name, el)
  }
  lines <- 1
  if (is.finite(wrap_mm)) {
    across <- function(w) {
      .measure_mm("ytitle-w", list(name, el, w), function() {
        vellum::vl_grob_width(.axis_title_grob(name, el, 90, w))
      })
    }
    lines <- round(across(wrap_mm) / across(NA_real_))
  }
  list(len = len, lines = lines, word = word)
}

# Does a y-axis title of extent `ext` (`.ytitle_extent()`) fit along `room`
# mm? "fits": within the room on at most `.YTITLE_WRAP_MAX_LINES` lines;
# "over": within the room but on more lines, or with a word that runs past
# `reach` (mm: how long a title centred on the room can be and stay on the
# page), which no narrower wrap mends; "wrap": longer than the room, so
# wrapping to it may fit.
.ytitle_verdict <- function(ext, room, reach = Inf) {
  fits <- ext$len <= room + 0.01
  if (fits && isTRUE((ext$word %||% 0) > reach + 0.01)) {
    "over"
  } else if (fits && ext$lines <= .YTITLE_WRAP_MAX_LINES) {
    "fits"
  } else if (fits) {
    "over"
  } else {
    "wrap"
  }
}

# The narrowest room an x-axis title wraps to: three characters ("mmm") of
# its element `el`; in a narrower one it would break into slivers, and the
# title is left out instead.
.xtitle_min_room_mm <- function(el) {
  .measure_mm("xtitle-w", list("mmm", el), function() {
    vellum::vl_grob_width(.axis_title_grob("mmm", el, 0))
  })
}

# How an x-axis title `name` (element `el`) fits a room `room` mm wide:
# `wrap`, the width it wraps to (NA: it fits on one line, or the room is too
# narrow to wrap to), `h`, its height wrapped (mm, NA when it does not
# wrap), and `overrun`, TRUE when it is wider than the room and the room
# narrower than `.xtitle_min_room_mm()`. The title's own left and right
# margins keep its text off the ends of the room, so its text has the room
# less those. The one rule of a lone plot (`.build_layout()`) and of an
# aligned composition cell (`.comp_wrap_titles()`).
.xtitle_fit <- function(name, el, room) {
  out <- list(wrap = NA_real_, h = NA_real_, overrun = FALSE)
  room <- room - .margin_h(el)
  w <- .measure_mm("xtitle-w", list(name, el), function() {
    vellum::vl_grob_width(.axis_title_grob(name, el, 0))
  })
  if (w <= room + 0.01) {
    return(out)
  }
  if (room < .xtitle_min_room_mm(el)) {
    out$overrun <- TRUE
    return(out)
  }
  out$wrap <- room
  out$h <- .xtitle_height(name, el, room)
  out
}

# The height (mm) of an x-axis title `name` (element `el`) wrapped to
# `wrap_mm`.
.xtitle_height <- function(name, el, wrap_mm) {
  .measure_mm("xtitle-h", list(name, el, wrap_mm), function() {
    vellum::vl_grob_height(.axis_title_grob(name, el, 0, wrap_mm))
  })
}

# How long the y-axis title of a laid-out plot `lay` is (`len`, mm along the
# axis, as drawn: wrapped to `lay$ytitle_wrap_mm` when set; `lines`, the
# lines it takes, and `word`, its longest word, `.ytitle_extent()`), how
# tall the panels it spans are (`room`, mm on the page) and how long a title
# centred on them can be and keep its ink on the page (`reach`: the room
# and twice the nearer of the heights above and below it, its own margins
# included), or
# NULL when that is not known (no page or no title drawn; polar panels have
# none).
.ytitle_need <- function(
  lay,
  built,
  rt,
  flip,
  coord,
  page_width,
  page_height,
  sec = FALSE
) {
  el <- rt[[if (sec) "axis.title.y.right" else "axis.title.y"]]
  if (!sec && .track_dropped(lay$dropped_tracks, "axis-y-title")) {
    return(NULL)
  }
  vsc <- .hv_roles(built$scales$x, built$scales$y, flip)$v
  if (sec) {
    vsc <- vsc$sec
  }
  name <- vsc$name
  col <- if (sec) lay$y2title_col else lay$ytitle_col
  if (
    is.null(page_height) ||
      is.null(page_width) ||
      is.null(vsc) ||
      .is_blank(el) ||
      is.null(name) ||
      identical(name, "") ||
      (!is.null(coord) && identical(coord@kind, "polar")) ||
      length(col) != 1L ||
      is.na(col)
  ) {
    return(NULL)
  }
  hp <- .unit_parts(lay$heights)
  wu <- lapply(seq_along(lay$widths), function(i) lay$widths[i])
  hu <- lapply(seq_along(lay$heights), function(i) lay$heights[i])
  one <- .panel_mm(wu, hu, page_width, page_height, rt, lay$respect)[["h"]]
  if (!is.finite(one)) {
    return(list(len = Inf, room = 0))
  }
  rows <- lay$panel_row[1]:lay$panel_row[lay$R]
  row_mm <- ifelse(hp$weight > 0, hp$weight * one, hp$mm)
  room <- sum(row_mm[rows])
  # (its own top and bottom margins keep the text off the ends of the rows;
  # a secondary title mirrors only its left and right ones)
  room <- room - .margin_v(el)
  tm <- .el_margin(el)
  pm <- rep_len(rt[["plot.margin"]] %||% 0, 4L)
  # (an aspect-locked grid shorter than the page sits centred on it, the
  # slack shared above and below)
  slack <- max(
    page_height * 25.4 - pm[1] - pm[3] - sum(row_mm),
    0,
    na.rm = TRUE
  )
  above <- sum(row_mm[seq_len(min(rows) - 1L)], na.rm = TRUE) +
    pm[1] +
    slack / 2
  below <- sum(row_mm[-seq_len(max(rows))], na.rm = TRUE) + pm[3] + slack / 2
  wrap <- (if (sec) lay$y2title_wrap_mm else lay$ytitle_wrap_mm) %||% NA_real_
  ext <- .ytitle_extent(name, el, wrap)
  list(
    len = ext$len,
    room = room,
    lines = ext$lines,
    word = ext$word,
    # (centred between its own margins: they count towards the page)
    reach = room + 2 * min(above + tm[1], below + tm[3])
  )
}

# The text grob of an axis title, turned `rot` degrees and, when `wrap_mm`
# is finite, wrapped to lines no longer than that. Shared by the
# drawer and the layout's measure.
.axis_title_grob <- function(
  name,
  el,
  rot,
  wrap_mm = NA_real_,
  shift = c(0, 0)
) {
  wrap <- length(wrap_mm) == 1L && is.finite(wrap_mm) && wrap_mm > 0
  # (rich titles and CJK break too. A word longer than the line
  # keeps it on a turned title, which the layout leaves out instead; an
  # unturned x title breaks it)
  if (wrap) {
    name <- .prewrap_label(name, el, wrap_mm, force = rot == 0)
  }
  at <- function(off) {
    if (off == 0) {
      0.5
    } else {
      vellum::vl_unit(0.5, "npc") + vellum::vl_unit(off, "mm")
    }
  }
  vellum::new_vl_text_grob(
    name,
    x = at(shift[1]),
    y = at(shift[2]),
    rot = rot,
    width = if (wrap) vellum::new_vl_unit(wrap_mm, "mm") else NULL,
    align = if (wrap) "centre" else "left",
    gp = .el_gpar_text(el)
  )
}

# What a plot's layout measures before any box is known: the panel shape
# (aspect lock, polar box, `facet_grid(space =)` weights), the axis gutters
# and secondary axis pairs, the single-line strips, the legend groups and
# the per-panel legend sizes, for `built` (panels + scales + free flags)
# drawn with `guides`, theme `rt` and coord `coord`. The tracks the layout
# solve left out (`dropped_tracks`) measure as absent. The y-axis titles'
# widths depend on the width they wrap to, which the box decides, so they
# come as functions of it (`ytitle_w()`, `y2title_w()`; NA: one line).
# Every track size and panel weight stays a unit: `null` weights are read
# back through `format()` (`.null_weight()`), so a weight kept as a number
# would not round-trip. The per-panel legend sizes (`pleg_w`, `pleg_h`) are
# mm, `-Inf` where a column or row has no legend.
.layout_measure <- function(
  built,
  guides,
  rt,
  flip,
  coord,
  marginal,
  dropped_tracks,
  polar_rmax = .POLAR_RMAX,
  polar_reach = NULL
) {
  fa <- built$fa
  R <- fa$R
  C <- fa$C

  # Marginal-plot tracks (single panel only; guarded in the seam). A top row and/
  # or a right column, each a `null` track weighted to `size` relative to the
  # panel's `1`, so the marginal takes `size/(1+size)` of the combined extent.
  has_top <- !is.null(marginal) && grepl("t", marginal@sides, fixed = TRUE)
  has_right <- !is.null(marginal) && grepl("r", marginal@sides, fixed = TRUE)
  marg <- if (is.null(marginal)) {
    NULL
  } else {
    vellum::vl_unit(marginal@size, "null")
  }
  # Under coord_flip the bottom (x) axis shows the y-scale and the left (y) axis
  # shows the x-scale, so gutter sizing follows the horizontal / vertical roles.
  hv <- .hv_roles(built$scales$x, built$scales$y, flip)
  hsc <- hv$h
  vsc <- hv$v
  free_x <- built$free_x
  free_y <- built$free_y
  # A free facet_wrap scale gives every panel its own axis track; a free
  # facet_grid scale is shared down a column (x) or along a row (y), so its
  # axes sit in the one track on the outer edge, as ggplot2 draws them.
  own_x <- .axis_per_panel(built, "x")
  own_y <- .axis_per_panel(built, "y")

  # Aspect lock. The panel `null` tracks carry weights that, with the layout's
  # `respect = TRUE`, force the device cell aspect (vellum makes 1 null-width =
  # 1 null-height in device units). coord_fixed(ratio) -> width:height of
  # x-range : (ratio * y-range); a bare theme aspect.ratio -> 1 : aspect.ratio.
  panel_w <- vellum::vl_unit(1, "null")
  panel_h <- vellum::vl_unit(1, "null")
  respect <- FALSE
  asp_locked <- FALSE
  asp <- rt[["aspect.ratio"]]
  polar <- !is.null(coord) && identical(coord@kind, "polar")
  if (polar) {
    # Polar panels are square (1 null x 1 null, respect = TRUE), or take the
    # shape of the box around a partial arc (`.polar_bbox()`) with its rim
    # at `polar_rmax`.
    bb <- .polar_bbox(coord, polar_rmax, polar_reach)
    panel_w <- vellum::vl_unit(diff(bb$x) / 2, "null")
    panel_h <- vellum::vl_unit(diff(bb$y) / 2, "null")
    respect <- TRUE
  } else if (!is.null(coord) && identical(coord@kind, "fixed")) {
    ratio <- coord@ratio %||% 1
    xr <- .nonzero_span(abs(diff(range(built$scales$x$domain))))
    yr <- .nonzero_span(abs(diff(range(built$scales$y$domain))))
    panel_w <- vellum::vl_unit(xr, "null")
    panel_h <- vellum::vl_unit(ratio * yr, "null")
    respect <- TRUE
  } else if (!is.null(coord) && identical(coord@kind, "sf")) {
    # Map aspect: 1 for a projected CRS; the equirectangular correction
    # 1/cos(mean_latitude) for unprojected lon/lat (one degree N == one degree E
    # at the map centre). Same null-track mechanism as coord_fixed.
    xr <- .nonzero_span(abs(diff(range(built$scales$x$domain))))
    yr <- .nonzero_span(abs(diff(range(built$scales$y$domain))))
    ratio <- if (isTRUE(built$sf_geographic)) {
      # Clamp away from the poles: cos(+-90deg) == 0 would make the aspect
      # infinite for pole-centred lon/lat.
      mean_lat <- max(min(mean(built$scales$y$domain), 89.9), -89.9)
      1 / cos(mean_lat * pi / 180)
    } else {
      1
    }
    panel_w <- vellum::vl_unit(xr, "null")
    panel_h <- vellum::vl_unit(ratio * yr, "null")
    respect <- TRUE
  } else if (!is.null(asp)) {
    panel_h <- vellum::vl_unit(asp, "null")
    respect <- TRUE
    asp_locked <- TRUE
  }
  # facet_grid(space =): a free direction sizes each column (row) by its
  # scale's range (`.free_space_spans()`). `panel_w` / `panel_h` become the
  # mean weight, so the mm a panel gets on average -- what the label fitting
  # in `.build_layout_once()` budgets with -- is unchanged.
  col_u <- rep(list(panel_w), C)
  row_u <- rep(list(panel_h), R)
  space <- if (identical(fa$type, "grid")) fa$space %||% "fixed" else "fixed"
  if (!identical(space, "fixed")) {
    if (polar) {
      cli::cli_abort(
        "{.code facet_grid(space = \"{space}\")} cannot be used with {.fn coord_polar}.",
        call = NULL
      )
    }
    if (asp_locked) {
      cli::cli_abort(
        "Free scales cannot be mixed with a fixed aspect ratio.",
        call = NULL
      )
    }
    # Each span relative to the mean span; aspect-locked (coord_fixed(),
    # coord_sf()) to the shared scale's span instead, so the panels keep the
    # coord's units per mm.
    fw <- .free_space_spans(built, space, C, R, flip)
    if (!is.null(fw$w)) {
      col_w <- .null_weight(panel_w) *
        fw$w /
        (if (respect) fw$w0 else mean(fw$w))
      col_u <- lapply(col_w, vellum::vl_unit, units = "null")
      panel_w <- vellum::vl_unit(mean(col_w), "null")
    }
    if (!is.null(fw$h)) {
      row_h <- .null_weight(panel_h) *
        fw$h /
        (if (respect) fw$h0 else mean(fw$h))
      row_u <- lapply(row_h, vellum::vl_unit, units = "null")
      panel_h <- vellum::vl_unit(mean(row_h), "null")
    }
  }

  # Gutter sizes (measured from the widest labels across all panels) using the
  # resolved theme's font sizes; blank elements collapse their track.
  v_labs <- unique(unlist(lapply(
    built$panels,
    function(p) (if (flip) p$x_sc else p$y_sc)$labels
  )))
  h_labs <- unique(unlist(lapply(
    built$panels,
    function(p) (if (flip) p$y_sc else p$x_sc)$labels
  )))
  # each gutter makes room for the ticks of its own side
  tick_b <- .axis_tick_room(rt, "x.bottom", hsc)
  tick_t <- .axis_tick_room(rt, "x.top", hsc$sec, sec = TRUE)
  tick_l <- .axis_tick_room(rt, "y.left", vsc)
  tick_r <- .axis_tick_room(rt, "y.right", vsc$sec, sec = TRUE)
  # Tick labels honour the element's rotation (`axis.text.x/y` angle), so the
  # gutter/row is sized from the *rotated* extent. The x tick-label row height is
  # left to `.build_layout_once()` (it also depends on the wrap budget, which
  # needs the legend placement resolved first).
  # A `guide_axis()` can override the rotation and stagger the labels over
  # `n.dodge` rows / columns; `guides(x = "none")` collapses the labels.
  xrot <- .axis_rot(hsc, rt[["axis.text.x"]])
  yrot <- .axis_rot(vsc, rt[["axis.text.y"]])
  xdodge <- .axis_guide_of(hsc)$n.dodge %||% 1L
  ydodge <- .axis_guide_of(vsc)$n.dodge %||% 1L
  # (an axis title the layout solve left out measures as absent)
  yt_el <- if (.track_dropped(dropped_tracks, "axis-y-title")) {
    element_blank()
  } else {
    .axis_title_el(rt[["axis.title.y"]], vsc$name)
  }
  ytitle_w <- function(ytitle_wrap_mm) {
    if (is.finite(ytitle_wrap_mm) && !.is_blank(yt_el)) {
      # (wrapped to the panels' height)
      w <- .measure_mm(
        "w-wrap",
        list(vsc$name, yt_el, ytitle_wrap_mm),
        function() {
          vellum::vl_grob_width(.axis_title_grob(
            vsc$name,
            yt_el,
            90,
            ytitle_wrap_mm
          ))
        }
      )
      vellum::vl_unit(w + .margin_h(yt_el), "mm")
    } else {
      .track_w(yt_el, vsc$name, .margin_h(yt_el), rot = 90)
    }
  }
  yl <- if (.axis_shows_labels(vsc)) {
    .track_w_axis(
      rt[["axis.text.y"]],
      .axis_probe(v_labs, rt[["axis.text.y"]]),
      tick_l + .margin_h(rt[["axis.text.y"]]),
      rot = yrot,
      n_dodge = ydodge,
      tick_mm = tick_l
    )
  } else {
    vellum::vl_unit(0, "mm")
  }
  xt_el <- if (.track_dropped(dropped_tracks, "axis-x-title")) {
    element_blank()
  } else {
    .axis_title_el(rt[["axis.title.x"]], hsc$name)
  }
  xt <- .track_h(xt_el, hsc$name, .margin_v(xt_el))
  # Secondary axes (opposite edge): a right-column pair for the vertical scale's
  # sec axis, a top-row pair for the horizontal scale's. Only sized when present,
  # so a plot without a secondary axis keeps its original track layout.
  y_sec <- vsc$sec
  x_sec <- hsc$sec
  has_y_sec <- !is.null(y_sec)
  has_x_sec <- !is.null(x_sec)
  # The secondary tick labels draw through the same `.axis_text_grob()` as the
  # primary ones (tabular figures included), so they measure through the same
  # axis sizers, rotated and staggered by their own guide; under
  # `guide_none()` they take no room.
  x2rot <- if (has_x_sec) .axis_rot(x_sec, rt[["axis.text.x.top"]])
  y2rot <- if (has_y_sec) .axis_rot(y_sec, rt[["axis.text.y.right"]])
  x2dodge <- if (has_x_sec) .axis_guide_of(x_sec)$n.dodge %||% 1L
  # A free facet_grid() scale draws each row's (column's) own secondary axis:
  # its gutter fits the widest of their labels, as the primary's does.
  sec_labs <- function(sc, free, role) {
    if (!free) {
      return(sc$labels)
    }
    unique(unlist(lapply(
      built$panels,
      function(p) .hv_roles(p$x_sc, p$y_sc, flip)[[role]]$sec$labels
    )))
  }
  y2_labs <- if (has_y_sec) sec_labs(y_sec, free_y, "v")
  x2_labs <- if (has_x_sec) sec_labs(x_sec, free_x, "h")
  y2l <- if (has_y_sec && !.axis_shows_labels(y_sec)) {
    vellum::vl_unit(0, "mm")
  } else if (has_y_sec) {
    .track_w_axis(
      rt[["axis.text.y.right"]],
      .axis_probe(y2_labs, rt[["axis.text.y.right"]]),
      tick_r + .margin_h(rt[["axis.text.y.right"]]),
      rot = y2rot,
      n_dodge = .axis_guide_of(y_sec)$n.dodge %||% 1L,
      tick_mm = tick_r
    )
  }
  y2title_w <- function(y2title_wrap_mm) {
    if (has_y_sec) {
      el2 <- .axis_title_el(rt[["axis.title.y.right"]], y_sec$name)
      if (is.finite(y2title_wrap_mm) && !.is_blank(el2)) {
        # (wrapped to the panels' height, as the primary is)
        w <- .measure_mm(
          "w-wrap",
          list(y_sec$name, el2, y2title_wrap_mm),
          function() {
            vellum::vl_grob_width(.axis_title_grob(
              y_sec$name,
              el2,
              -90,
              y2title_wrap_mm
            ))
          }
        )
        vellum::vl_unit(w + .margin_h(el2), "mm")
      } else {
        .track_w(el2, y_sec$name, .margin_h(el2), rot = 90)
      }
    }
  }
  x2l <- if (has_x_sec && !.axis_shows_labels(x_sec)) {
    vellum::vl_unit(0, "mm")
  } else if (has_x_sec) {
    .track_h_axis(
      rt[["axis.text.x.top"]],
      .axis_probe(x2_labs, rt[["axis.text.x.top"]]),
      tick_t + .margin_v(rt[["axis.text.x.top"]]),
      rot = x2rot,
      n_dodge = x2dodge,
      tick_mm = tick_t
    )
  }
  x2t <- if (has_x_sec) {
    el2 <- .axis_title_el(rt[["axis.title.x.top"]], x_sec$name)
    .track_h(el2, x_sec$name, .margin_v(el2))
  }
  # (a secondary axis whose labels the layout solve gave back keeps its
  # title; its ticks go with the labels, as the primary axes' do)
  if (has_y_sec && isTRUE(y_sec$labels_gone)) {
    y2l <- vellum::vl_unit(0, "mm")
  }
  if (has_x_sec && isTRUE(x_sec$labels_gone)) {
    x2l <- vellum::vl_unit(0, "mm")
  }
  x2l1 <- x2l # the single-line secondary label row
  # Strip tracks fit their tallest label (a labeller can make several lines):
  # `strip` for the wrap / column strips, `row_strip` for the rotated row strips.
  strip <- .col_strip_h(c(fa$wrap_labels, fa$col_labels), rt[["strip.text.x"]])
  # (a row strip's text is turned: its width takes the left and right
  # margins, as in ggplot2)
  row_strip <- .row_strip_w(fa$row_labels, rt[["strip.text.y"]])
  # (between the panel columns, and the rows: `panel.spacing.x` and
  # `panel.spacing.y`, each `panel.spacing` unless set)
  gap <- vellum::vl_unit(rt[["panel.spacing.x"]], "mm")
  gap_y <- vellum::vl_unit(rt[["panel.spacing.y"]], "mm")

  # Only grid facets get a dedicated column-strip row here (wrap strips flow
  # through the per-panel wrapstrip_row instead).
  has_col_strip <- fa$type == "grid" && !is.null(fa$col_labels)
  has_row_strip <- fa$type == "grid" && !is.null(fa$row_labels)

  # Legend placement. Each guide goes where its `position =` says, else where
  # the theme's `legend.position` does (`.legend_groups()`), so one plot can
  # have legends on several sides. "right"/"left" take a column beside the
  # panels (vertical guide stack); "top"/"bottom" take a row spanning the panel
  # columns (horizontal guide flow); "none" suppresses them all. "inside" /
  # c(x, y) overlays the panels and takes no track (`.legend_inside()`).
  pos <- .legend_default_position(rt)
  groups <- .legend_groups(guides, rt)
  inside <- if (length(groups$inside)) .legend_inside(rt, force = TRUE)
  # Per-panel legends (`position = "panel"`): one legend track per panel
  # column (beside the panels) or per panel row (above / below them), as wide
  # / tall as the largest of the legends in it. Panels with no legend of their
  # own leave the track to their neighbours; a column / row with none gets no
  # track at all.
  pside <- .panel_legend_side(pos)
  panel_guides <- if (length(groups$panel)) {
    lapply(seq_along(built$panels), function(i) {
      .panel_legend_guides(groups$panel, i)
    })
  } else {
    list()
  }
  # -Inf: no legend in that column / row (decided by presence, not by the
  # measured size, so a track never depends on font metrics to exist)
  pleg_w <- rep(-Inf, C)
  pleg_h <- rep(-Inf, R)
  for (i in seq_along(panel_guides)) {
    pg <- panel_guides[[i]]
    if (!length(pg)) {
      next
    }
    pp <- built$panels[[i]]
    if (pside %in% c("left", "right")) {
      w <- vellum::vl_convert(.legend_width(pg, rt), "mm")
      pleg_w[pp$c] <- max(pleg_w[pp$c], w)
    } else if (pside %in% c("top", "bottom")) {
      h <- vellum::vl_convert(.legend_height(pg, rt), "mm")
      pleg_h[pp$r] <- max(pleg_h[pp$r], h)
    }
  }
  list(
    fa = fa,
    R = R,
    C = C,
    has_top = has_top,
    has_right = has_right,
    marg = marg,
    hsc = hsc,
    free_x = free_x,
    own_x = own_x,
    own_y = own_y,
    panel_w = panel_w,
    panel_h = panel_h,
    respect = respect,
    polar = polar,
    col_u = col_u,
    row_u = row_u,
    h_labs = h_labs,
    tick_b = tick_b,
    tick_t = tick_t,
    xrot = xrot,
    yrot = yrot,
    xdodge = xdodge,
    ytitle_w = ytitle_w,
    yl = yl,
    xt_el = xt_el,
    xt = xt,
    x_sec = x_sec,
    has_y_sec = has_y_sec,
    has_x_sec = has_x_sec,
    x2rot = x2rot,
    x2dodge = x2dodge,
    y2l = y2l,
    y2title_w = y2title_w,
    x2l = x2l,
    x2t = x2t,
    x2l1 = x2l1,
    strip = strip,
    row_strip = row_strip,
    gap = gap,
    gap_y = gap_y,
    has_col_strip = has_col_strip,
    has_row_strip = has_row_strip,
    pos = pos,
    groups = groups,
    inside = inside,
    pside = pside,
    panel_guides = panel_guides,
    pleg_w = pleg_w,
    pleg_h = pleg_h
  )
}

# The rooms a plot's page gives its layout before any track is placed:
# `legend_avail_h`, the height a legend beside the panels may take (Inf on
# no page); `content_h`, the page height less its plot margins, which the
# wrapped strips and x tick labels may take a share of (Inf on no page), as
# a composition cell's take a share of its row; `side_across` /
# `row_across`, the most a guide laid out across a legend may take the
# other way; and `band_w`, the width the title bands wrap to (NA on no
# page).
.layout_rooms <- function(
  page_width,
  page_height,
  rt
) {
  # A vertical legend spans the whole figure height; tell the width/draw code how
  # much height it has so a tall guide stack wraps into columns instead of
  # spilling off the top and bottom of the page (#80).
  legend_avail_h <- .legend_avail_h(page_height, rt)
  # (the most a guide laid out across a legend may take the other way:
  # a horizontal guide beside the panels, a vertical one above or below)
  side_across <- .legend_across_mm(page_width, rt, "w")
  row_across <- .legend_across_mm(page_height, rt, "h")
  # The mm width a full-width title/subtitle/caption band spans: the page content
  # box, i.e. the page less its left/right plot margins (the band viewport spans
  # every column of that box). Long bands wrap to it; NA when the page width is
  # unknown (the composition path), where bands stay single-line.
  pm <- rep_len(rt[["plot.margin"]] %||% 0, 4L) # (t, r, b, l) mm
  band_w <- if (is.null(page_width)) {
    NA_real_
  } else {
    page_width * 25.4 - pm[2] - pm[4]
  }
  content_h <- if (is.null(page_height)) {
    Inf
  } else {
    page_height * 25.4 - pm[1] - pm[3]
  }
  list(
    legend_avail_h = legend_avail_h,
    content_h = content_h,
    side_across = side_across,
    row_across = row_across,
    band_w = band_w
  )
}

# The height each legend beside the panels (`groups`, per side) wraps its
# guides to on a page `page_height` inches tall (`side_avail_h`), kept
# clear of the title bands (`labels`, wrapping to `band_w` mm) that reach
# its column, and per side whether the bands step off the legend column
# instead (`bands_off`).
.legend_side_room <- function(
  groups,
  labels,
  rt,
  page_height,
  legend_avail_h,
  legend_side_h,
  band_w,
  side_across
) {
  # A legend beside the panels takes its column spanning every row, centred
  # in it, so a stack taller than the room the title bands leave above and
  # below it would reach into them. Its guides wrap into columns
  # that keep clear of the bands (`side_avail_h`); a guide too tall for that
  # even alone keeps the room it had, and the bands step off the legend
  # column instead (`bands_off`), wrapping to the columns they keep.
  # (an aligned composition cell, laid out on no box, is given the height
  # its legend beside the panels has in the grid, `legend_side_h`,
  # `.comp_wrap_titles()`)
  side_h <- if (is.finite(legend_side_h)) legend_side_h else legend_avail_h
  side_avail_h <- c(left = side_h, right = side_h)
  bands_off <- c(left = FALSE, right = FALSE)
  if (is.finite(legend_avail_h) && !is.null(page_height)) {
    lm <- .legend_metrics(rt)
    # the bands, top to bottom above the panels, then the caption: each its
    # height (mm) and the stretch of the band's width its text covers
    band <- function(kind) {
      lab <- labels[[kind]]
      el <- .band_el(rt, kind)
      if (is.null(lab) || .is_blank(el)) {
        return(NULL)
      }
      hjust <- .BANDS[[kind]]$hjust
      bw <- if (.BANDS[[kind]]$wraps) band_w else NA_real_
      h <- vellum::vl_convert(.track_h_band(el, lab, bw), "mm")
      tw <- .measure_mm(
        "w",
        list(lab, el, .el_rot(el)),
        function() {
          vellum::vl_grob_width(.band_text_grob(lab, el, NA_real_, hjust))
        }
      )
      hj <- el@hjust %||% hjust
      # (a band aligned with the panels never reaches a legend beside them)
      list(
        h = h,
        w = tw,
        hj = hj,
        m = .el_margin(el),
        reach = !.band_on_panels(rt, kind)
      )
    }
    top <- Filter(
      Negate(is.null),
      list(band("tag"), band("title"), band("subtitle"))
    )
    cap <- band("caption")
    # does band `b`'s text reach a legend `lw` mm wide on side `sd`? (a
    # band that wraps, or on an unknown width, fills its text's room: the
    # band less the element's left and right margins, which also move the
    # text, as `.band_text_grob()` draws it)
    reaches <- function(b, sd, lw) {
      if (!b$reach) {
        return(FALSE)
      }
      if (!is.finite(band_w)) {
        return(TRUE)
      }
      inner <- band_w - b$m[2] - b$m[4]
      w <- min(b$w, inner)
      x0 <- b$m[4] + b$hj * (inner - w)
      if (sd == "left") x0 < lw else x0 + w > band_w - lw
    }
    # how far the bands that reach the legend's column come in from the
    # top and the bottom of it, past its own margins
    over_of <- function(sd, lw) {
      hit <- vapply(top, reaches, NA, sd = sd, lw = lw)
      t_mm <- if (any(hit)) {
        sum(vapply(top[seq_len(max(which(hit)))], `[[`, 0, "h"))
      } else {
        0
      }
      b_mm <- if (!is.null(cap) && reaches(cap, sd, lw)) cap$h else 0
      max(t_mm - lm$margin[1], b_mm - lm$margin[3], 0)
    }
    # (the legend's column spans the page inside the plot margins; its
    # guides sit inside the legend margins)
    pm_v <- rep_len(rt[["plot.margin"]] %||% 0, 4L)
    inner_h <- page_height *
      25.4 -
      pm_v[1] -
      pm_v[3] -
      lm$margin[1] -
      lm$margin[3]
    for (sd in c("left", "right")) {
      g <- groups[[sd]]
      if (!length(g)) {
        next
      }
      # (judged against the legend as wide as it gets, wrapped clear of
      # every band)
      all_h <- inner_h - 2 * over_of(sd, Inf)
      lw <- vellum::vl_convert(.legend_width(g, rt, all_h, side_across), "mm")
      over <- over_of(sd, lw)
      if (over <= 0) {
        next
      }
      clear_h <- inner_h - 2 * over
      # (judged on the guides as they are: a guide too tall alone keeps
      # the room it had rather than split its keys)
      tall <- .legend_tallest_mm(g, lm, clear_h, FALSE, side_across)
      if (tall <= clear_h) {
        side_avail_h[[sd]] <- clear_h
      } else {
        bands_off[[sd]] <- TRUE
      }
    }
  }
  list(
    side_avail_h = side_avail_h,
    bands_off = bands_off
  )
}

# The mm width each panel column has on a page whose bands span `band_w`
# mm, once the fixed columns beside the panels are taken (`per_panel_mm`;
# NA on no page, or for an aspect-locked or polar panel), with the gap and
# the share of the null width a right marginal takes (`marg_gap_mm`,
# `panel_share`). `side_w(side)` is the width of the legend beside the
# panels on `side`.
.layout_panel_width <- function(
  has_right,
  gap,
  C,
  marginal,
  band_w,
  respect,
  polar,
  groups,
  side_w,
  yt,
  pleg_w,
  yl,
  own_y,
  has_row_strip,
  row_strip,
  has_y_sec,
  y2l,
  y2t
) {
  marg_gap_mm <- if (has_right) vellum::vl_convert(gap, "mm") else 0
  panel_share <- C + if (has_right) marginal@size else 0
  per_panel_mm <- NA_real_
  if (is.finite(band_w) && !respect && !polar) {
    leg_w <- lapply(
      Filter(function(sd) length(groups[[sd]]) > 0L, c("left", "right")),
      side_w
    )
    # free y scales give every panel column its own y label gutter (the
    # column tracks below); a shared one is a single gutter
    side <- c(
      list(yt, vellum::vl_unit(sum(pleg_w[is.finite(pleg_w)]), "mm")),
      rep(list(yl), if (own_y) C else 1L),
      leg_w,
      if (has_row_strip) list(row_strip),
      if (has_y_sec) list(y2l, y2t)
    )
    side_mm <- sum(vapply(
      side,
      function(u) vellum::vl_convert(u, "mm"),
      numeric(1)
    ))
    gaps_mm <- vellum::vl_convert(gap, "mm") * (C - 1L)
    per_panel_mm <- (band_w - side_mm - gaps_mm - marg_gap_mm) / panel_share
  }
  list(
    marg_gap_mm = marg_gap_mm,
    panel_share = panel_share,
    per_panel_mm = per_panel_mm
  )
}

# The wrap rules of a plot's layout, each a function of the room the box
# leaves: `strip_wrap(per_mm)` / `strip_track(wrap_mm)`, the width the
# facet strip labels wrap to on panels `per_mm` wide (capped at
# `.STRIP_WRAP_MAX_SHARE` of `content_h`, the page height less its plot
# margins, `.layout_rooms()`) and the strip track for it
# (`strip1`: the single-line track); `x_wrap(per_mm)` / `x_track(wrap_mm)`,
# the x tick labels' budgets and row height, and `x2_wrap(per_mm)` for a
# secondary x axis's labels (`can_wrap_x`, `can_wrap_x2`: whether they may
# wrap at all). The x rules keep their state between calls: the labels'
# measured widths, and whether wrapping has engaged, after which it stays
# engaged while the end spacers are solved.
.layout_wrap_rules <- function(
  fa,
  R,
  rt,
  content_h,
  strip1,
  wrap_x,
  band_w,
  hsc,
  xrot,
  xdodge,
  respect,
  polar,
  free_x,
  h_labs,
  tick_b,
  has_x_sec,
  x_sec,
  x2rot,
  x2dodge,
  tick_t
) {
  strip_labs <- c(fa$wrap_labels, fa$col_labels)
  strip_rows <- if (fa$type == "wrap") R else 1L
  strip_cap_mm <- .STRIP_WRAP_MAX_SHARE * content_h / strip_rows
  strip_wrapped_h <- function(wrap_mm) {
    .strip_wrapped_h(strip_labs, rt[["strip.text.x"]], wrap_mm)
  }
  strip_wrap <- function(per_mm) {
    .strip_wrap_fit(strip_labs, rt, per_mm, strip_cap_mm)
  }
  # The wrap / column strip track for a wrap width: the single-line track, or
  # the tallest wrapped label if taller.
  strip_track <- function(wrap_mm) {
    if (!is.finite(wrap_mm)) {
      return(strip1)
    }
    vellum::vl_unit(
      max(vellum::vl_convert(strip1, "mm"), strip_wrapped_h(wrap_mm)),
      "mm"
    )
  }
  can_wrap_x <- wrap_x &&
    is.finite(band_w) &&
    .x_wrap_allowed(hsc, rt, xrot, xdodge, respect, polar, free_x)
  natural_x <- x_widths <- NULL
  # Once the labels wrap at one panel width they keep wrapping while the end
  # spacers are solved (a wider spacer narrows the panel and makes the labels
  # collide; switching back and forth gave the solve no consistent need, and
  # it over-reserved the spacer).
  x_engaged <- x2_engaged <- FALSE
  # The x wrap budgets for a panel column `per_mm` wide (NA: single-line).
  x_wrap <- function(per_mm) {
    # Any track that does not resolve to a plain mm (a null width slipping
    # through) leaves `per_mm` non-finite -- fall back to single-line.
    if (!can_wrap_x || !isTRUE(per_mm > 0)) {
      return(NA_real_)
    }
    # Only engage wrapping when neighbouring labels actually collide, so
    # every plot whose labels already fit keeps its exact single-line layout
    # (measured through the same grob the drawer builds).
    el_x <- rt[["axis.text.x"]]
    natural_x <<- natural_x %||% .tick_natural_mm(h_labs, el_x)
    # (labels that wrap too tall for the page stay on one line)
    out <- .x_wrap_at(
      hsc,
      rt,
      per_mm,
      content_h,
      natural_x,
      function() {
        x_widths <<- x_widths %||% .tick_widths_mm(hsc$labels, el_x)
      },
      engaged = x_engaged
    )
    x_engaged <<- x_engaged || .any_wrap(out)
    out
  }
  # The x tick-label row height for wrap budgets (one per break).
  x_track <- function(wrap_mm) {
    if (!.axis_shows_labels(hsc)) {
      return(vellum::vl_unit(0, "mm"))
    }
    labs <- if (.any_wrap(wrap_mm)) hsc$labels else h_labs
    .x_track_h(rt, labs, tick_b, xrot, wrap_mm, xdodge)
  }
  can_wrap_x2 <- wrap_x &&
    has_x_sec &&
    !isTRUE(x_sec$labels_gone) &&
    .axis_shows_labels(x_sec) &&
    is.finite(band_w) &&
    .x_wrap_allowed(x_sec, rt, x2rot, x2dodge, respect, polar)
  natural_x2 <- x2_widths <- NULL
  x2_wrap <- function(per_mm) {
    if (!can_wrap_x2 || !isTRUE(per_mm > 0)) {
      return(NA_real_)
    }
    el_x <- rt[["axis.text.x.top"]]
    natural_x2 <<- natural_x2 %||% .tick_natural_mm(x_sec$labels, el_x)
    out <- .x_wrap_at(
      x_sec,
      rt,
      per_mm,
      content_h,
      natural_x2,
      function() {
        x2_widths <<- x2_widths %||% .tick_widths_mm(x_sec$labels, el_x)
      },
      engaged = x2_engaged,
      tick = tick_t,
      top = TRUE
    )
    x2_engaged <<- x2_engaged || .any_wrap(out)
    out
  }
  list(
    strip_labs = strip_labs,
    strip_wrap = strip_wrap,
    strip_track = strip_track,
    can_wrap_x = can_wrap_x,
    x_wrap = x_wrap,
    x_track = x_track,
    can_wrap_x2 = can_wrap_x2,
    x2_wrap = x2_wrap
  )
}

# The width tracks of a plot's layout, left to right: a legend beside the
# panels on the left, per-panel legend columns, the y-axis title, per
# panel column its y tick labels (one shared gutter unless `own_y`), the
# panel and the gap after it, a right marginal, the row strips and a
# secondary y axis (in the order `strip.placement` gives them) and a legend
# on the right. Returns the track builder `W` and the track index of each
# role (NA where it has none).
.layout_place_cols <- function(
  groups,
  side_w,
  C,
  pleg_w,
  pside,
  yt,
  own_y,
  yl,
  col_u,
  gap,
  has_right,
  marg,
  has_y_sec,
  rt,
  has_row_strip,
  row_strip,
  y2l,
  y2t
) {
  marg_right_col <- NA_integer_
  W <- .tracks()
  legend_cols <- c(left = NA_integer_, right = NA_integer_)
  if (length(groups$left)) {
    legend_cols[["left"]] <- .frame_legend_col(W, side_w("left"), "left")
  }
  # A per-panel legend column sits right beside its panel; the outermost one
  # (left of the first column / right of the last) outside the axis title /
  # row strips instead, so it never splits a panel from its own chrome.
  panel_legend_col <- rep(NA_integer_, C)
  add_pleg_col <- function(c) {
    if (is.finite(pleg_w[c])) {
      panel_legend_col[c] <<- .tk_add(W, vellum::vl_unit(pleg_w[c], "mm"))
    }
  }
  if (pside == "left") {
    add_pleg_col(1L)
  }
  ytitle_col <- .tk_add(W, yt)
  panel_col <- integer(C)
  ylabels_col <- integer(C)
  shared_yl <- if (!own_y) .tk_add(W, yl) else NA_integer_
  for (c in seq_len(C)) {
    if (pside == "left" && c > 1L) {
      add_pleg_col(c)
    }
    ylabels_col[c] <- if (own_y) .tk_add(W, yl) else shared_yl
    panel_col[c] <- .tk_add(W, col_u[[c]])
    if (pside == "right" && c < C) {
      add_pleg_col(c)
    }
    if (c < C) .tk_add(W, gap)
  }
  if (has_right) {
    .tk_add(W, gap)
    marg_right_col <- .tk_add(W, marg)
  }
  # A secondary y-axis sits right of the panels (labels then title), inside
  # any right legend. The row strips lie between the panels and its labels,
  # as ggplot2 places them by default (`strip.placement = "inside"`), or
  # between its labels and its title (`"outside"`).
  y2labels_col <- NA_integer_
  y2title_col <- NA_integer_
  rowstrip_col <- NA_integer_
  ystrips_out <- has_y_sec && identical(rt[["strip.placement"]], "outside")
  if (has_row_strip && !ystrips_out) {
    rowstrip_col <- .tk_add(W, row_strip)
  }
  if (has_y_sec) {
    y2labels_col <- .tk_add(W, y2l)
    if (has_row_strip && ystrips_out) {
      rowstrip_col <- .tk_add(W, row_strip)
    }
    y2title_col <- .tk_add(W, y2t)
  }
  if (pside == "right") {
    add_pleg_col(C)
  }
  if (length(groups$right)) {
    legend_cols[["right"]] <- .frame_legend_col(W, side_w("right"), "right")
  }
  list(
    W = W,
    legend_cols = legend_cols,
    panel_legend_col = panel_legend_col,
    ytitle_col = ytitle_col,
    panel_col = panel_col,
    ylabels_col = ylabels_col,
    marg_right_col = marg_right_col,
    y2labels_col = y2labels_col,
    y2title_col = y2title_col,
    rowstrip_col = rowstrip_col
  )
}

# Where the title bands and a legend above or below the panels go across
# the width tracks `W`: the width a legend row wraps its guides to, centred
# on the panel columns (`leg_row_w`, at `leg_row_just`); the columns the
# bands span (`band_col`, `band_ncol`) and their width (`band_w`), less a
# legend column they step off (`bands_off`); and the widths the title and
# subtitle (`title_w`) and the caption (`caption_w`) wrap to, the panel
# columns' span or the plot's.
.layout_band_span <- function(
  W,
  panel_col,
  C,
  band_w,
  bands_off,
  legend_cols,
  rt
) {
  # (bands stepping off a legend column: they span the other
  # columns, `band_col` on for `band_ncol`, and wrap to their width)
  band_col <- 1L
  band_ncol <- length(W$u)
  leg_row_just <- .legend_row_just(rt)
  tracks_w <- band_w
  for (sd in names(bands_off)[bands_off]) {
    lw <- vellum::vl_convert(W$u[[legend_cols[[sd]]]], "mm")
    band_w <- max(band_w - lw, 0)
    band_ncol <- band_ncol - 1L
    if (sd == "left") {
      band_col <- 2L
    }
  }
  # (a legend above or below the panels sits at its justification on their
  # columns and moves along its row to stay inside the page, so it wraps
  # its guides into rows as wide as the bands' tracks)
  leg_row_room <- .legend_row_room(
    .tk_units(W),
    c(panel_col[1], panel_col[C]),
    tracks_w,
    c(band_col, band_col + band_ncol - 1L)
  )
  leg_row_w <- leg_row_room$w

  # The title and subtitle, and the caption, span the panel columns
  # (`plot.title.position`, `plot.caption.position` "panel", ggplot2's
  # default) or the plot's, and wrap to that width.
  panel_span_w <- .centred_room_mm(
    .tk_units(W),
    c(panel_col[1], panel_col[C]),
    band_w,
    just = 0
  )
  if (!is.finite(panel_span_w)) {
    panel_span_w <- NA_real_
  }
  title_w <- if (.band_on_panels(rt, "title")) panel_span_w else band_w
  caption_w <- if (.band_on_panels(rt, "caption")) {
    panel_span_w
  } else {
    band_w
  }
  list(
    band_col = band_col,
    band_ncol = band_ncol,
    leg_row_just = leg_row_just,
    leg_row_w = leg_row_w,
    leg_row_room = leg_row_room,
    band_w = band_w,
    panel_span_w = panel_span_w,
    title_w = title_w,
    caption_w = caption_w
  )
}

# How the x-axis title fits under the panels: the width it wraps to
# (`xtitle_wrap_mm`; given, `xtitle_wrap_mm` on entry, or as the room
# centred under the panel columns of `W` on a page whose bands span
# `band_w` mm says, `.xtitle_fit()`), whether that room is too narrow for
# it (`xtitle_overrun`), its wrapped height (`xtitle_h`, mm, NA when it
# keeps one line) and its track (`xt`, the single-line one when it does
# not wrap).
.layout_xtitle <- function(
  xtitle_wrap_mm,
  polar,
  xt_el,
  hsc,
  band_w,
  rt,
  W,
  panel_col,
  C,
  xt
) {
  xtitle_wrap_in <- xtitle_wrap_mm
  xtitle_wrap_mm <- NA_real_
  xtitle_overrun <- FALSE
  xtitle_h <- NA_real_
  xt_shown <- !polar &&
    !.is_blank(xt_el) &&
    !is.null(hsc$name) &&
    !identical(hsc$name, "")
  if (xt_shown && is.finite(xtitle_wrap_in)) {
    xtitle_wrap_mm <- xtitle_wrap_in
  } else if (xt_shown && is.finite(band_w)) {
    # (centred under the panels, it may reach into the plot's margins)
    pm_x <- rep_len(rt[["plot.margin"]] %||% 0, 4L)
    xt_room <- .centred_room_mm(
      c(
        vellum::vl_unit(pm_x[4], "mm"),
        .tk_units(W),
        vellum::vl_unit(pm_x[2], "mm")
      ),
      c(panel_col[1], panel_col[C]) + 1L,
      band_w + pm_x[2] + pm_x[4]
    )
    xt_fit <- .xtitle_fit(hsc$name, xt_el, xt_room)
    xtitle_wrap_mm <- xt_fit$wrap
    xtitle_overrun <- xt_fit$overrun
  }
  if (is.finite(xtitle_wrap_mm)) {
    xtitle_h <- .xtitle_height(hsc$name, xt_el, xtitle_wrap_mm)
    xt <- vellum::vl_unit(xtitle_h + .margin_v(xt_el), "mm")
  }
  list(
    xtitle_wrap_mm = xtitle_wrap_mm,
    xtitle_overrun = xtitle_overrun,
    xtitle_h = xtitle_h,
    xt = xt
  )
}

# The height tracks of a plot's layout, top to bottom: the tag, title and
# subtitle bands (wrapping to `title_w`), a legend above the panels,
# per-panel legend rows, a secondary x axis and the top strips (in the
# order `strip.placement` gives them), per panel row its wrap strip, a top
# marginal, the panel, its x tick labels (one shared row unless `own_x`)
# and the gap after it, the x-axis title, a legend below the panels and
# the caption (wrapping to `caption_w`). Returns the track builder `H` and
# the track index of each role (NA where it has none).
.layout_place_rows <- function(
  labels,
  rt,
  title_w,
  caption_w,
  groups,
  leg_row_w,
  row_across,
  R,
  pleg_h,
  pside,
  has_x_sec,
  x2t,
  fa,
  strip,
  has_col_strip,
  x2l,
  has_top,
  marg,
  gap_y,
  row_u,
  own_x,
  xl,
  xt
) {
  marg_top_row <- NA_integer_
  H <- .tracks()
  row_legend <- function(g) {
    if (length(g)) {
      pack <- .legend_pack(
        g,
        rt,
        "horizontal",
        leg_row_w,
        collected = FALSE,
        across = row_across
      )
      vellum::vl_unit(pack$height, "mm")
    }
  }
  top <- .frame_rows_top(
    H,
    rt,
    labels,
    title_w,
    legend = row_legend(groups$top),
    tag = TRUE
  )
  tag_row <- top$tag_row
  title_row <- top$title_row
  subtitle_row <- top$subtitle_row
  legend_rows <- c(top = top$legend_row, bottom = NA_integer_)
  # Per-panel legend rows, placed as the columns are: beside their panel row,
  # the outermost outside the column strips / x-axis title.
  panel_legend_row <- rep(NA_integer_, R)
  add_pleg_row <- function(r) {
    if (is.finite(pleg_h[r])) {
      panel_legend_row[r] <<- .tk_add(H, vellum::vl_unit(pleg_h[r], "mm"))
    }
  }
  if (pside == "top") {
    add_pleg_row(1L)
  }
  # A secondary x-axis sits above the panels, its title outermost, inside any
  # top legend. The top strips lie between its labels and the panels, as
  # ggplot2 places them by default (`strip.placement = "inside"`), or
  # between its title and its labels (`"outside"`).
  strips_out <- has_x_sec && identical(rt[["strip.placement"]], "outside")
  colstrip_row <- NA_integer_
  x2title_row <- NA_integer_
  x2labels_row <- NA_integer_
  panel_row <- integer(R)
  xlabels_row <- integer(R)
  wrapstrip_row <- integer(R)
  if (has_x_sec) {
    x2title_row <- .tk_add(H, x2t)
  }
  if (strips_out && fa$type == "wrap") {
    wrapstrip_row[1L] <- .tk_add(H, strip)
  }
  if (strips_out && fa$type == "grid" && has_col_strip) {
    colstrip_row <- .tk_add(H, strip)
  }
  if (has_x_sec) {
    x2labels_row <- .tk_add(H, x2l)
  }
  if (!strips_out && fa$type == "grid" && has_col_strip) {
    colstrip_row <- .tk_add(H, strip)
  }
  for (r in seq_len(R)) {
    if (pside == "top" && r > 1L) {
      add_pleg_row(r)
    }
    if (fa$type == "wrap" && !(strips_out && r == 1L)) {
      wrapstrip_row[r] <- .tk_add(H, strip)
    }
    if (r == 1L && has_top) {
      marg_top_row <- .tk_add(H, marg)
      .tk_add(H, gap_y)
    }
    panel_row[r] <- .tk_add(H, row_u[[r]])
    if (own_x) {
      xlabels_row[r] <- .tk_add(H, xl)
    }
    if (pside == "bottom" && r < R) {
      add_pleg_row(r)
    }
    if (r < R) .tk_add(H, gap_y)
  }
  shared_xl <- if (!own_x) .tk_add(H, xl) else NA_integer_
  if (!own_x) {
    for (r in seq_len(R)) {
      xlabels_row[r] <- shared_xl
    }
  }
  xtitle_row <- .tk_add(H, xt)
  if (pside == "bottom") {
    add_pleg_row(R)
  }
  bottom <- .frame_rows_bottom(
    H,
    rt,
    labels,
    caption_w,
    legend = row_legend(groups$bottom)
  )
  legend_rows[["bottom"]] <- bottom$legend_row
  caption_row <- bottom$caption_row
  list(
    H = H,
    tag_row = tag_row,
    title_row = title_row,
    subtitle_row = subtitle_row,
    legend_rows = legend_rows,
    panel_legend_row = panel_legend_row,
    colstrip_row = colstrip_row,
    x2title_row = x2title_row,
    x2labels_row = x2labels_row,
    panel_row = panel_row,
    xlabels_row = xlabels_row,
    wrapstrip_row = wrapstrip_row,
    marg_top_row = marg_top_row,
    shared_xl = shared_xl,
    xtitle_row = xtitle_row,
    caption_row = caption_row
  )
}

# Under an aspect lock (`respect`), the title, subtitle and caption bands
# wrapped to the room from their anchor on the shrunk, centred grid of
# `W` / `H` to the edge of the plot, settling in a few rounds (a taller
# band shrinks the panel and moves its edge). Updates the band rows of `H`
# in place and returns the widths the bands wrap to (`title_w`,
# `caption_w`), unchanged without an aspect lock.
.respect_band_rewrap <- function(
  respect,
  W,
  H,
  panel_col,
  C,
  band_col,
  band_ncol,
  page_width,
  page_height,
  rt,
  labels,
  title_row,
  subtitle_row,
  caption_row,
  title_w,
  caption_w
) {
  if (respect) {
    rows <- list(
      list(row = title_row, kind = "title"),
      list(row = subtitle_row, kind = "subtitle"),
      list(row = caption_row, kind = "caption")
    )
    for (pass in 1:3) {
      span <- .respect_span_mm(
        W$u,
        H$u,
        c(panel_col[1], panel_col[C]),
        page_width,
        page_height,
        rt
      )
      # (a band aligned with the plot, `plot.title.position = "plot"`,
      # anchors on the grid's columns, which the shrink narrows and centres
      # too)
      grid_span <- .respect_span_mm(
        W$u,
        H$u,
        c(band_col, band_col + band_ncol - 1L),
        page_width,
        page_height,
        rt
      )
      if (is.null(span) || is.null(grid_span)) {
        break
      }
      span_of <- function(kind) {
        if (.band_on_panels(rt, kind)) span else grid_span
      }
      # (never narrower than a band's longest word, which would break it
      # mid-word: that word reaches into the plot margin instead)
      tw <- max(
        .anchored_wrap_mm(
          span_of("title"),
          .band_el(rt, "title"),
          .BANDS$title$hjust
        ),
        .widest_word_mm(labels$title, .band_el(rt, "title")),
        .widest_word_mm(labels$subtitle, .band_el(rt, "subtitle"))
      )
      cw <- max(
        .anchored_wrap_mm(
          span_of("caption"),
          .band_el(rt, "caption"),
          .BANDS$caption$hjust
        ),
        .widest_word_mm(labels$caption, .band_el(rt, "caption"))
      )
      if (isTRUE(all.equal(c(tw, cw), c(title_w, caption_w)))) {
        break
      }
      title_w <- tw
      caption_w <- cw
      for (b in rows) {
        if (!is.na(b$row)) {
          w <- if (identical(b$kind, "caption")) cw else tw
          H$u[[b$row]] <- .track_h_band(
            .band_el(rt, b$kind),
            labels[[b$kind]],
            w
          )
        }
      }
    }
  }
  list(
    title_w = title_w,
    caption_w = caption_w
  )
}

# The end-tick spacers of a plot's layout (`.solve_overhang()`): end tick
# labels that hang past the panels further than the plot margin and the
# tracks beside them hold get a spacer track per side, added to `W` / `H`
# in place. A left / right spacer narrows the panels, so the x labels (and
# a secondary axis's) and the facet strips wrap again to the narrower
# panels while the spacers are solved, through the wrap rules of
# `.layout_wrap_rules()`. Returns the spacer (mm per side), the panel's mm
# size `pmm`, the wraps and tracks as the returned spacer leaves them, and
# whether per-panel legends beside the panels now squeeze them
# (`panel_legends_squeeze`).
.layout_spacers <- function(
  W,
  H,
  page_width,
  page_height,
  rt,
  respect,
  panel_w,
  panel_h,
  polar,
  panel_row,
  R,
  panel_col,
  C,
  per_panel_mm,
  panel_share,
  can_wrap_x,
  x_wrap,
  x_track,
  shared_xl,
  can_wrap_x2,
  x2_wrap,
  x2labels_row,
  x_sec,
  tick_t,
  x2l1,
  wrap_strips,
  strip_wrap,
  strip_track,
  wrapstrip_row,
  colstrip_row,
  built,
  flip,
  xrot,
  yrot,
  coord,
  xwrap_mm,
  xl,
  x2wrap_mm,
  strip_wrap_mm,
  strip,
  pleg_w,
  panel_legends_squeeze
) {
  pmm <- .panel_mm(W$u, H$u, page_width, page_height, rt, respect)
  pmm <- c(
    w = .null_weight(panel_w) * pmm[["w"]],
    h = .null_weight(panel_h) * pmm[["h"]]
  )
  # End tick labels hang half (or, rotated, more) of their extent past the
  # panel edge. The tracks beside the panels and the plot margin normally hold
  # that; when they cannot (`plot.margin = 0` with nothing above the panels,
  # say) a spacer track reserves the rest. Only knowable once the
  # page size is set; a plot that needs no spacer keeps its layout.
  with_spacer <- function(wu, hu, s) {
    sp <- function(side) list(vellum::vl_unit(s[[side]], "mm"))
    if (s[["t"]] > 0) {
      hu <- c(sp("t"), hu)
    }
    if (s[["b"]] > 0) {
      hu <- c(hu, sp("b"))
    }
    if (s[["l"]] > 0) {
      wu <- c(sp("l"), wu)
    }
    if (s[["r"]] > 0) {
      wu <- c(wu, sp("r"))
    }
    list(w = wu, h = hu)
  }
  panel_mm_at <- function(s) {
    tr <- with_spacer(W$u, H$u, s)
    m <- .panel_mm(tr$w, tr$h, page_width, page_height, rt, respect)
    c(
      w = .null_weight(panel_w) * m[["w"]],
      h = .null_weight(panel_h) * m[["h"]]
    )
  }
  spacer <- c(t = 0, r = 0, b = 0, l = 0)
  if (!polar && all(is.finite(pmm))) {
    outer <- list(
      t = seq_len(panel_row[1] - 1L),
      b = seq_along(H$u)[-seq_len(panel_row[R])],
      l = seq_len(panel_col[1] - 1L),
      r = seq_along(W$u)[-seq_len(panel_col[C])]
    )
    # A left / right spacer narrows the panel columns, so the x wrap budget
    # (and with it the x label row and the end labels' reach) follows it.
    # (refreshed for a zero spacer too: the shrink step can return to it)
    refresh_x <- function(s) {
      per_mm <- per_panel_mm - (s[["l"]] + s[["r"]]) / panel_share
      if (can_wrap_x) {
        xwrap_mm <<- x_wrap(per_mm)
        xl <<- x_track(xwrap_mm)
        if (!is.na(shared_xl)) H$u[[shared_xl]] <<- xl
      }
      if (can_wrap_x2) {
        x2wrap_mm <<- x2_wrap(per_mm)
        H$u[[x2labels_row]] <<- if (.any_wrap(x2wrap_mm)) {
          .x_track_h(rt, x_sec$labels, tick_t, 0, x2wrap_mm, top = TRUE)
        } else {
          x2l1
        }
      }
      # wrapped strips follow the narrower panels too
      if (wrap_strips) {
        strip_wrap_mm <<- strip_wrap(per_mm)
        strip <<- strip_track(strip_wrap_mm)
        for (k in c(wrapstrip_row[wrapstrip_row > 0L], colstrip_row)) {
          if (!is.na(k)) H$u[[k]] <<- strip
        }
      }
    }
    spacer <- .solve_overhang(function(s) {
      refresh_x(s)
      .tick_overhang_spacer(
        built,
        flip,
        rt,
        panel_mm_at(s),
        xrot,
        yrot,
        xwrap_mm,
        W$u,
        H$u,
        coord,
        outer,
        cur = s,
        x2wrap_mm = x2wrap_mm
      )
    })
    # the budget the labels draw with is the returned spacer's
    refresh_x(spacer)
  }
  if (any(spacer > 0)) {
    tr <- with_spacer(W$u, H$u, spacer)
    W$u <- tr$w
    H$u <- tr$h
    pmm <- panel_mm_at(c(t = 0, r = 0, b = 0, l = 0))
    # Per-panel legends beside the panels: re-check the width they leave
    # now that a left / right spacer took its share.
    if (spacer[["l"]] + spacer[["r"]] > 0) {
      panel_legends_squeeze <- panel_legends_squeeze ||
        (any(is.finite(pleg_w)) &&
          isTRUE(
            per_panel_mm - (spacer[["l"]] + spacer[["r"]]) / panel_share <
              .PANEL_LEGEND_MIN_MM
          ))
    }
  }
  list(
    spacer = spacer,
    pmm = pmm,
    xwrap_mm = xwrap_mm,
    xl = xl,
    x2wrap_mm = x2wrap_mm,
    strip_wrap_mm = strip_wrap_mm,
    strip = strip,
    panel_legends_squeeze = panel_legends_squeeze
  )
}

# What a placed layout (`W`, `H`, panels `pmm` mm) runs short of on its
# page: whether per-panel legends above or below the panels leave them
# shorter than `.PANEL_LEGEND_MIN_MM` (`panel_legends_squeeze`, or-ed onto
# the width check made before), the panel's extent even when the fixed
# tracks overrun the page (`short`), the tick labels each axis keeps on it
# (`keeps`, `.panel_keeps()`) and the legends that run off the page even
# wrapped (`leg_over`, `.legend_overruns()`).
#
# The keeps say which tick labels survive, from the panel's laid-out mm
# size (NULL keeps them all), as `guide_axis(check.overlap = TRUE)` asks
# too. A shared axis gets one mask; a free one a mask per panel
# (`*_keep_panels`, in `built$panels` order). Polar panels draw their
# labels inside the panel, so they keep them all.
.layout_checks <- function(
  pleg_h,
  respect,
  polar,
  W,
  H,
  page_width,
  page_height,
  rt,
  panel_w,
  panel_h,
  panel_legends_squeeze,
  built,
  flip,
  pmm,
  xrot,
  yrot,
  xwrap_mm,
  x2wrap_mm,
  groups,
  side_avail_h,
  leg_row_w,
  C,
  side_across,
  row_across
) {
  # Per-panel legends above / below the panels that would leave them shorter
  # than `.PANEL_LEGEND_MIN_MM` on this page: collected, as for the width.
  # `ph` is one panel row's mm height once every fixed row track, the
  # legend rows included, is taken (negative when they overrun the page); NA
  # when the page height is unknown.
  if (any(is.finite(pleg_h)) && !respect && !polar) {
    ph <- .panel_mm(
      W$u,
      H$u,
      page_width,
      page_height,
      rt,
      overflow = TRUE
    )[["h"]] *
      .null_weight(panel_h)
    panel_legends_squeeze <- panel_legends_squeeze ||
      isTRUE(ph < .PANEL_LEGEND_MIN_MM)
  }
  keeps <- list()
  short <- NULL
  if (!polar) {
    # The panel's extent on the page even when the fixed tracks overrun it
    # (0 then: the panel is squeezed away), for thinning the labels of a
    # panel too small to hold them. Wrapped x labels fit their ticks
    # unless a word is wider than its budget (`.x_wrapped_keep()`).
    short <- .panel_mm(
      W$u,
      H$u,
      page_width,
      page_height,
      rt,
      respect,
      overflow = TRUE
    )
    short <- c(
      w = .null_weight(panel_w) * max(short[["w"]], 0),
      h = .null_weight(panel_h) * max(short[["h"]], 0)
    )
    keeps <- .panel_keeps(
      built,
      flip,
      rt,
      pmm,
      short,
      xrot,
      yrot,
      wrap_mm = list(x = xwrap_mm, x2 = x2wrap_mm)
    )
  }

  leg_over <- .legend_overruns(
    groups,
    rt,
    side_avail_h,
    leg_row_w,
    panels_w = if (length(short)) short[["w"]] * C else NA_real_,
    across = c(side = side_across, row = row_across)
  )
  list(
    panel_legends_squeeze = panel_legends_squeeze,
    short = short,
    keeps = keeps,
    leg_over = leg_over
  )
}

# One placement of `.build_layout()`, with the y-axis titles wrapped to
# `ytitle_wrap_mm` / `y2title_wrap_mm` (NA: one line) and the x-axis title
# to `xtitle_wrap_mm` (NA: as its room on a known width says; an
# aligned composition cell is given it), a legend beside the
# panels packed into `legend_side_h` mm (NA: the page's height), a legend
# above or below them wrapped to `legend_row_w` mm (NA: as the page's width
# says; an aligned composition cell is given it) and the facet strip labels wrapped to `strip_wrap_mm` (NA: as the panel width on a
# known page says; an aligned composition cell is given it). The tracks
# the layout solve left out (`dropped_tracks`, ids of `.plan_tracks()`: the
# axis titles) take no room.
#
# It measures the plot once (`.layout_measure()`) and then takes the
# decisions its page forces, in order: the rooms the page gives
# (`.layout_rooms()`), the height a legend beside the panels wraps to
# clear of the title bands (`.legend_side_room()`), the panel width
# (`.layout_panel_width()`), the strip and x label wraps
# (`.layout_wrap_rules()`), the width tracks (`.layout_place_cols()`), the
# bands' span (`.layout_band_span()`), the x title's wrap
# (`.layout_xtitle()`), the height tracks (`.layout_place_rows()`), the
# bands under an aspect lock (`.respect_band_rewrap()`), the end-tick
# spacers (`.layout_spacers()`) and what the placed layout runs short of
# (`.layout_checks()`).
.build_layout_once <- function(
  built,
  guides = list(),
  labels = list(),
  rt = .resolve_theme(.theme_default()),
  flip = FALSE,
  coord = NULL,
  marginal = NULL,
  page_height = NULL,
  page_width = NULL,
  wrap_x = TRUE,
  ytitle_wrap_mm = NA_real_,
  y2title_wrap_mm = NA_real_,
  xtitle_wrap_mm = NA_real_,
  legend_side_h = NA_real_,
  strip_wrap_mm = NA_real_,
  dropped_tracks = character(),
  polar_rmax = .POLAR_RMAX,
  legend_across = NA_real_,
  polar_reach = NULL,
  legend_row_w = NA_real_
) {
  # `wrap_x = FALSE` keeps long x tick labels on one line (they thin
  # instead): the first thing a plot too short for its rows gives up.
  rooms <- .layout_rooms(
    page_width,
    page_height,
    rt
  )
  legend_avail_h <- rooms$legend_avail_h
  side_across <- if (isTRUE(is.finite(legend_across))) {
    legend_across
  } else {
    rooms$side_across
  }
  row_across <- rooms$row_across
  band_w <- rooms$band_w
  ms <- .layout_measure(
    built,
    guides,
    rt,
    flip,
    coord,
    marginal,
    dropped_tracks,
    polar_rmax,
    polar_reach
  )
  fa <- ms$fa
  R <- ms$R
  C <- ms$C
  has_top <- ms$has_top
  has_right <- ms$has_right
  marg <- ms$marg
  hsc <- ms$hsc
  free_x <- ms$free_x
  own_x <- ms$own_x
  own_y <- ms$own_y
  panel_w <- ms$panel_w
  panel_h <- ms$panel_h
  respect <- ms$respect
  polar <- ms$polar
  col_u <- ms$col_u
  row_u <- ms$row_u
  h_labs <- ms$h_labs
  tick_b <- ms$tick_b
  tick_t <- ms$tick_t
  xrot <- ms$xrot
  yrot <- ms$yrot
  xdodge <- ms$xdodge
  yl <- ms$yl
  xt_el <- ms$xt_el
  xt <- ms$xt
  x_sec <- ms$x_sec
  has_y_sec <- ms$has_y_sec
  has_x_sec <- ms$has_x_sec
  x2rot <- ms$x2rot
  x2dodge <- ms$x2dodge
  y2l <- ms$y2l
  x2l <- ms$x2l
  x2t <- ms$x2t
  x2l1 <- ms$x2l1
  strip <- ms$strip
  row_strip <- ms$row_strip
  gap <- ms$gap
  gap_y <- ms$gap_y
  has_col_strip <- ms$has_col_strip
  has_row_strip <- ms$has_row_strip
  pos <- ms$pos
  groups <- ms$groups
  inside <- ms$inside
  pside <- ms$pside
  panel_guides <- ms$panel_guides
  pleg_w <- ms$pleg_w
  pleg_h <- ms$pleg_h
  yt <- ms$ytitle_w(ytitle_wrap_mm)
  y2t <- ms$y2title_w(y2title_wrap_mm)
  # Polar panels carry their axis labels/titles inside the square panel, so the
  # four cartesian gutter tracks collapse to zero.
  if (polar) {
    yt <- yl <- xl <- xt <- vellum::vl_unit(0, "mm")
    has_y_sec <- has_x_sec <- FALSE
  }
  side_room <- .legend_side_room(
    groups,
    labels,
    rt,
    page_height,
    legend_avail_h,
    legend_side_h,
    band_w,
    side_across
  )
  side_avail_h <- side_room$side_avail_h
  bands_off <- side_room$bands_off
  side_w <- function(side) {
    pack <- .legend_pack(
      groups[[side]],
      rt,
      "vertical",
      side_avail_h[[side]],
      collected = FALSE,
      across = side_across
    )
    vellum::vl_unit(pack$width, "mm")
  }

  # Per-x-tick wrap budget (mm): the panel's mm width shared among its x ticks, so
  # a long discrete label wraps to its own column instead of running into its
  # neighbour. Only knowable when the page width is set (`band_w`), the labels are
  # unrotated, the x scale is shared, and the panel is a plain (unweighted) null
  # track -- aspect/fixed/sf/polar/marginal give the panel a weighted null width
  # that does not resolve to mm here, so those fall back to single-line labels.
  # Panel mm = content box less the fixed flanking columns (y title/labels, any
  # secondary y pair, a row strip, a vertical legend) and the inter-panel gaps,
  # split across the C panel columns.
  # The mm width each panel column is left with once the fixed flanking
  # columns are taken (NA when the page width is unknown or a track does not
  # resolve to mm, e.g. an aspect-locked panel).
  # A right marginal takes its weight's share of the null width beside the
  # panel, and a gap: the panel column gets `1 / panel_share` of what is left.
  pw <- .layout_panel_width(
    has_right,
    gap,
    C,
    marginal,
    band_w,
    respect,
    polar,
    groups,
    side_w,
    yt,
    pleg_w,
    yl,
    own_y,
    has_row_strip,
    row_strip,
    has_y_sec,
    y2l,
    y2t
  )
  marg_gap_mm <- pw$marg_gap_mm
  panel_share <- pw$panel_share
  per_panel_mm <- pw$per_panel_mm
  # Long wrap / column strip labels wrap to the panel width, and the
  # strip track grows to the lines they take. Only when the panel width is
  # known in mm, the strips clip (`strip.clip = "off"` lets a label overflow
  # instead), and some plain label is wider than its strip; else the strips
  # keep their single-line layout exactly. The wrapped strips may take at
  # most `.STRIP_WRAP_MAX_SHARE` of the content height between them (one strip
  # row per panel row in a wrap facet, one in a grid): taller, and the
  # labels stay on one line, clipped, rather than squeeze the panels away.
  wr <- .layout_wrap_rules(
    fa,
    R,
    rt,
    rooms$content_h,
    strip,
    wrap_x,
    band_w,
    hsc,
    xrot,
    xdodge,
    respect,
    polar,
    free_x,
    h_labs,
    tick_b,
    has_x_sec,
    x_sec,
    x2rot,
    x2dodge,
    tick_t
  )
  strip_labs <- wr$strip_labs
  strip_wrap <- wr$strip_wrap
  strip_track <- wr$strip_track
  can_wrap_x <- wr$can_wrap_x
  x_wrap <- wr$x_wrap
  x_track <- wr$x_track
  can_wrap_x2 <- wr$can_wrap_x2
  x2_wrap <- wr$x2_wrap
  strip_wrap_in <- strip_wrap_mm
  strip_wrap_mm <- if (is.finite(strip_wrap_in) && length(strip_labs)) {
    strip_wrap_in
  } else {
    strip_wrap(per_panel_mm)
  }
  strip <- strip_track(strip_wrap_mm)
  # (refreshed as the spacers narrow the panels, inside `.layout_spacers()`,
  # unless the width was given)
  wrap_strips <- is.finite(strip_wrap_mm) && !is.finite(strip_wrap_in)

  # Per-panel legends beside the panels that would leave them narrower than
  # `.PANEL_LEGEND_MIN_MM`: the seam collects them instead. Legends
  # above / below the panels are checked against the panel height once the
  # rows are laid out (`.layout_checks()`).
  panel_legends_squeeze <- any(is.finite(pleg_w)) &&
    isTRUE(per_panel_mm < .PANEL_LEGEND_MIN_MM)

  xwrap_mm <- x_wrap(per_panel_mm)
  # The x tick-label row height, now that the wrap budget is known (the
  # measure leaves it, `.layout_measure()`). Polar keeps the collapsed zero
  # set earlier.
  if (!polar) {
    xl <- x_track(xwrap_mm)
  }
  # A secondary x axis wraps its labels the same way, unless its guide
  # rotates or staggers them.
  x2wrap_mm <- x2_wrap(per_panel_mm)
  if (.any_wrap(x2wrap_mm)) {
    x2l <- .x_track_h(rt, x_sec$labels, tick_t, 0, x2wrap_mm, top = TRUE)
  }

  # --- columns: [ legend(left)? | ytitle | (ylabels panel gap)xC |
  #               row-strip? | legend(right)? ] ---
  cols <- .layout_place_cols(
    groups,
    side_w,
    C,
    pleg_w,
    pside,
    yt,
    own_y,
    yl,
    col_u,
    gap,
    has_right,
    marg,
    has_y_sec,
    rt,
    has_row_strip,
    row_strip,
    y2l,
    y2t
  )
  W <- cols$W
  legend_cols <- cols$legend_cols
  panel_legend_col <- cols$panel_legend_col
  ytitle_col <- cols$ytitle_col
  panel_col <- cols$panel_col
  ylabels_col <- cols$ylabels_col
  marg_right_col <- cols$marg_right_col
  y2labels_col <- cols$y2labels_col
  y2title_col <- cols$y2title_col
  rowstrip_col <- cols$rowstrip_col
  bspan <- .layout_band_span(
    W,
    panel_col,
    C,
    band_w,
    bands_off,
    legend_cols,
    rt
  )
  band_col <- bspan$band_col
  band_ncol <- bspan$band_ncol
  leg_row_just <- bspan$leg_row_just
  leg_row_w <- bspan$leg_row_w
  leg_row_room <- bspan$leg_row_room
  # (an aligned composition cell, laid out on no box, is given the width its
  # legend above or below the panels has in the grid, `.comp_wrap_titles()`)
  if (is.finite(legend_row_w)) {
    leg_row_w <- legend_row_w
    leg_row_room <- NULL
  }
  band_w <- bspan$band_w
  panel_span_w <- bspan$panel_span_w
  title_w <- bspan$title_w
  caption_w <- bspan$caption_w

  # An x title wider than the room it has, centred under the panels on a
  # known width (a narrow inset, a plot drawn as a mark, a small plot), wraps
  # to that room, on as many lines as it takes, breaking a word longer than
  # the room; when those rows leave the panels too short, the drop step
  # leaves the title out, short of height, and so does the solve when the
  # wrapped title would be taller than a panel row. A room narrower than
  # three characters (`.xtitle_min_room_mm()`), where it would break into
  # slivers, records it as overrunning short of width: the solve leaves it
  # out (`.overrun_record()`, `.plan_solve()`). An aligned composition cell,
  # laid out on no box, is given the width to wrap to (`xtitle_wrap_mm`,
  # `.comp_wrap_titles()`).
  xtf <- .layout_xtitle(
    xtitle_wrap_mm,
    polar,
    xt_el,
    hsc,
    band_w,
    rt,
    W,
    panel_col,
    C,
    xt
  )
  xtitle_wrap_mm <- xtf$xtitle_wrap_mm
  xtitle_overrun <- xtf$xtitle_overrun
  xtitle_h <- xtf$xtitle_h
  xt <- xtf$xt
  # --- rows: [ tag? | title? | subtitle? | col-strip? |
  #             (strip? panel xlabels?)xR | xlabels? | xtitle | caption? ] ---
  # The tag, title, and subtitle bands stack above the panels (the tag in the
  # top-left corner, like ggplot2's plot.tag.position = "topleft"); the caption
  # band sits below. Each band only occupies a track when its label is present,
  # so an unlabelled plot's layout is unchanged.
  rows <- .layout_place_rows(
    labels,
    rt,
    title_w,
    caption_w,
    groups,
    leg_row_w,
    row_across,
    R,
    pleg_h,
    pside,
    has_x_sec,
    x2t,
    fa,
    strip,
    has_col_strip,
    x2l,
    has_top,
    marg,
    gap_y,
    row_u,
    own_x,
    xl,
    xt
  )
  H <- rows$H
  tag_row <- rows$tag_row
  title_row <- rows$title_row
  subtitle_row <- rows$subtitle_row
  legend_rows <- rows$legend_rows
  panel_legend_row <- rows$panel_legend_row
  colstrip_row <- rows$colstrip_row
  x2title_row <- rows$x2title_row
  x2labels_row <- rows$x2labels_row
  panel_row <- rows$panel_row
  xlabels_row <- rows$xlabels_row
  wrapstrip_row <- rows$wrapstrip_row
  marg_top_row <- rows$marg_top_row
  shared_xl <- rows$shared_xl
  xtitle_row <- rows$xtitle_row
  caption_row <- rows$caption_row
  # Under a locked aspect the layout shrinks the panel tracks to the panel's
  # shape and centres the grid, so a band aligned with the panels starts where
  # the panel does, and one aligned with the plot where the grid does, not
  # where their unshrunk tracks would. ggplot2 does not wrap
  # such a band at all; here it wraps to the room from its anchor (the panel's
  # left edge, centre or right edge, by its hjust) to the edge of the plot,
  # so it never runs off the page. A taller band shrinks the panel and moves
  # its edge, so this settles in a few rounds.
  rbands <- .respect_band_rewrap(
    respect,
    W,
    H,
    panel_col,
    C,
    band_col,
    band_ncol,
    page_width,
    page_height,
    rt,
    labels,
    title_row,
    subtitle_row,
    caption_row,
    title_w,
    caption_w
  )
  title_w <- rbands$title_w
  caption_w <- rbands$caption_w

  sp <- .layout_spacers(
    W,
    H,
    page_width,
    page_height,
    rt,
    respect,
    panel_w,
    panel_h,
    polar,
    panel_row,
    R,
    panel_col,
    C,
    per_panel_mm,
    panel_share,
    can_wrap_x,
    x_wrap,
    x_track,
    shared_xl,
    can_wrap_x2,
    x2_wrap,
    x2labels_row,
    x_sec,
    tick_t,
    x2l1,
    wrap_strips,
    strip_wrap,
    strip_track,
    wrapstrip_row,
    colstrip_row,
    built,
    flip,
    xrot,
    yrot,
    coord,
    xwrap_mm,
    xl,
    x2wrap_mm,
    strip_wrap_mm,
    strip,
    pleg_w,
    panel_legends_squeeze
  )
  spacer <- sp$spacer
  pmm <- sp$pmm
  xwrap_mm <- sp$xwrap_mm
  xl <- sp$xl
  x2wrap_mm <- sp$x2wrap_mm
  strip_wrap_mm <- sp$strip_wrap_mm
  strip <- sp$strip
  panel_legends_squeeze <- sp$panel_legends_squeeze
  chk <- .layout_checks(
    pleg_h,
    respect,
    polar,
    W,
    H,
    page_width,
    page_height,
    rt,
    panel_w,
    panel_h,
    panel_legends_squeeze,
    built,
    flip,
    pmm,
    xrot,
    yrot,
    xwrap_mm,
    x2wrap_mm,
    groups,
    side_avail_h,
    leg_row_w,
    C,
    side_across,
    row_across
  )
  panel_legends_squeeze <- chk$panel_legends_squeeze
  short <- chk$short
  keeps <- chk$keeps
  leg_over <- chk$leg_over
  out <- list(
    widths = .tk_units(W),
    heights = .tk_units(H),
    R = R,
    C = C,
    panel_row = panel_row,
    panel_col = panel_col,
    ylabels_col = ylabels_col,
    xlabels_row = xlabels_row,
    ytitle_col = ytitle_col,
    xtitle_row = xtitle_row,
    wrapstrip_row = wrapstrip_row,
    colstrip_row = colstrip_row,
    rowstrip_col = rowstrip_col,
    y2labels_col = y2labels_col,
    y2title_col = y2title_col,
    x2labels_row = x2labels_row,
    x2title_row = x2title_row,
    marg_top_row = marg_top_row,
    marg_right_col = marg_right_col,
    # One legend track per side that has guides (`legend_cols` / `legend_rows`,
    # NA where none), and `legend_groups` the guides drawn at each position.
    # `legend_col` / `legend_row` are the first of them (the right / bottom
    # one when both sides are used), for callers that place a single legend.
    legend_col = .first_non_na(legend_cols[c("right", "left")]),
    legend_row = .first_non_na(legend_rows[c("bottom", "top")]),
    legend_cols = legend_cols,
    legend_rows = legend_rows,
    legend_groups = groups,
    legend_pos = pos,
    legend_inside = inside,
    # The per-panel legends: the side they sit on, each panel's guides (in
    # `built$panels` order, empty for a panel with none), its (row, col) in the
    # panel grid, and the per-column / per-row legend tracks (NA where none).
    panel_legends = if (length(panel_guides)) {
      list(
        side = pside,
        guides = panel_guides,
        at = lapply(built$panels, function(p) c(p$r, p$c)),
        cols = panel_legend_col,
        rows = panel_legend_row,
        inside = if (pside == "inside") .legend_inside(rt, force = TRUE),
        just = .legend_just(rt[["legend.justification"]]) %||% c(0.5, 0.5)
      )
    },
    # What the measure found about the tracks that may not fit their room,
    # which the track model turns into its overrun column
    # (`.overrun_record()`): the legends that run off the page even
    # wrapped (`.legend_overruns()`), whether per-panel legends squeeze the
    # panels and on which side they sit, whether the x-axis title's room is
    # too narrow even to wrap to, its wrapped height (mm, NA on one line)
    # and one panel row's extent on this box (mm, NA unknown), and whether
    # the y-axis titles are too long for the panels' height even wrapped
    # (set by `.solve_ytitle_wraps()`).
    fit = list(
      legends = leg_over,
      panel_legends_squeeze = panel_legends_squeeze,
      panel_legend_side = pside,
      xtitle_overrun = xtitle_overrun,
      xtitle_h = xtitle_h,
      panel_h = if (length(short) > 0L) short[["h"]] else NA_real_,
      ytitle_over = FALSE,
      y2title_over = FALSE
    ),
    legend_avail_h = legend_avail_h,
    # the height a legend beside the panels wraps its guides to, per side
    # (clear of the title bands)
    legend_side_avail_h = side_avail_h,
    # where up or down a legend beside the panels sits (the vertical part of
    # `legend.justification`) and, per side, whether its tallest
    # column fits beside the panel rows (NA: unknown, on no box): justified,
    # it keeps to them; one that does not fit stays centred in its column
    legend_side_vjust = (.legend_just(rt[["legend.justification"]]) %||%
      c(0.5, 0.5))[2],
    legend_side_fit = vapply(
      c(left = "left", right = "right"),
      function(sd) {
        g <- groups[[sd]]
        if (!length(g) || !length(short) || !is.finite(short[["h"]])) {
          return(NA)
        }
        .legend_tallest_mm(
          g,
          .legend_metrics(rt),
          side_avail_h[[sd]],
          across = side_across
        ) +
          sum(.legend_metrics(rt)$margin[c(1, 3)]) <=
          short[["h"]] * R + 0.01
      },
      NA
    ),
    # the width a legend above or below the panels wraps its guides to
    legend_row_avail_w = leg_row_w,
    legend_side_across = side_across,
    legend_row_across = row_across,
    # where along its row a legend above or below the panels sits
    # (`legend.justification`)
    legend_row_just = leg_row_just,
    # the room it moves along its row in to stay inside the page
    legend_row_room = leg_row_room,
    title_row = title_row,
    subtitle_row = subtitle_row,
    tag_row = tag_row,
    caption_row = caption_row,
    ncol_total = length(W$u),
    nrow_total = length(H$u),
    band_w = band_w,
    band_col = if (any(bands_off)) band_col,
    band_ncol = if (any(bands_off)) band_ncol,
    # the widths (mm) the title and subtitle, and the caption, wrap to
    title_w = title_w,
    caption_w = caption_w,
    xwrap_mm = xwrap_mm,
    x2wrap_mm = x2wrap_mm,
    strip_wrap_mm = strip_wrap_mm,
    x_keep = keeps[["x_keep"]],
    y_keep = keeps[["y_keep"]],
    x_keep_panels = keeps$x_keep_panels,
    y_keep_panels = keeps$y_keep_panels,
    x2_keep_panels = keeps$x2_keep_panels,
    y2_keep_panels = keeps$y2_keep_panels,
    x2_keep = keeps[["x2_keep"]],
    y2_keep = keeps[["y2_keep"]],
    respect = respect,
    # the y-axis title's wrap width (mm, NA: one line)
    ytitle_wrap_mm = ytitle_wrap_mm,
    # the secondary y-axis title's
    y2title_wrap_mm = y2title_wrap_mm,
    # the x-axis title's wrap width (mm, NA: one line)
    xtitle_wrap_mm = xtitle_wrap_mm,
    # the end-tick overhang spacer tracks (mm per side, 0 for none), which
    # the plan's track model names (`.plan_tracks()`)
    spacer = spacer,
    # the tracks the layout solve left out, which the drawers skip
    dropped_tracks = dropped_tracks,
    # the rim radius a polar panel is shaped for (`.polar_bbox()`), which
    # its drawer draws it in
    polar_rmax = polar_rmax,
    # how far its radius labels reach, which the box around a partial arc
    # takes in (`.polar_r_reach()`)
    polar_reach = polar_reach
  )
  # a top / left spacer shifts every track index after it
  .shift_tracks(
    out,
    as.integer(spacer[["t"]] > 0),
    as.integer(spacer[["l"]] > 0)
  )
}

# Track-index fields of a `.build_layout()` result: rows, then columns.
.LAYOUT_ROW_FIELDS <- c(
  "panel_row",
  "xlabels_row",
  "xtitle_row",
  "wrapstrip_row",
  "colstrip_row",
  "x2labels_row",
  "x2title_row",
  "marg_top_row",
  "legend_row",
  "legend_rows",
  "title_row",
  "subtitle_row",
  "tag_row",
  "caption_row"
)
.LAYOUT_COL_FIELDS <- c(
  "panel_col",
  "ylabels_col",
  "ytitle_col",
  "rowstrip_col",
  "y2labels_col",
  "y2title_col",
  "marg_right_col",
  "legend_col",
  "legend_cols"
)

# Shift a layout's track indices by `dr` rows and `dc` columns, for a spacer
# track put in front of them. NA (no such track) and 0 (the unused
# wrap-strip rows of a grid facet) stay as they are.
.shift_tracks <- function(lay, dr = 0L, dc = 0L) {
  if (!dr && !dc) {
    return(lay)
  }
  bump <- function(x, d) {
    hit <- !is.na(x) & x > 0L
    x[hit] <- x[hit] + d
    x
  }
  for (f in .LAYOUT_ROW_FIELDS) {
    lay[[f]] <- bump(lay[[f]], dr)
  }
  for (f in .LAYOUT_COL_FIELDS) {
    lay[[f]] <- bump(lay[[f]], dc)
  }
  if (!is.null(lay$panel_legends)) {
    lay$panel_legends$rows <- bump(lay$panel_legends$rows, dr)
    lay$panel_legends$cols <- bump(lay$panel_legends$cols, dc)
  }
  lay
}

# A layout's track indices moved to other tracks: row `i` to `rows[i]`,
# column `j` to `cols[j]` (an aligned composition placing a cell's layout in
# its grid, `.comp_placed_lay()`). NA (no such track) and 0 (the unused
# wrap-strip rows of a grid facet) stay as they are.
.remap_tracks <- function(lay, rows, cols) {
  move <- function(x, to) {
    hit <- !is.na(x) & x > 0L
    x[hit] <- to[x[hit]]
    x
  }
  for (f in .LAYOUT_ROW_FIELDS) {
    lay[[f]] <- move(lay[[f]], rows)
  }
  for (f in .LAYOUT_COL_FIELDS) {
    lay[[f]] <- move(lay[[f]], cols)
  }
  if (!is.null(lay$panel_legends)) {
    lay$panel_legends$rows <- move(lay$panel_legends$rows, rows)
    lay$panel_legends$cols <- move(lay$panel_legends$cols, cols)
  }
  lay
}

# Justification words as fractions (left / bottom 0, centre 0.5, right / top 1).
.just_frac <- function(word) {
  switch(word, left = , bottom = 0, right = , top = 1, 0.5)
}

# How far the tick labels at the two ends of a position scale reach past the
# panel along the axis. Each label is measured through the grob the
# axis draws, its box rotated about its anchor by `rot`. Returns `e`, the
# extent (mm) of the end labels beyond their breaks on the low / high side
# (bottom / top for `axis = "y"`, left / right for "x"), and `g`, the share of
# the panel between each end break and the panel edge, or NULL when no label
# is drawn.
.end_tick_extent <- function(sc, el, rot, just, axis, wrap_mm = NA_real_) {
  b <- suppressWarnings(as.numeric(sc$breaks))
  labs <- sc$labels
  d <- as.numeric(sc$domain)
  if (!length(b) || length(labs) != length(b) || length(d) != 2L) {
    return(NULL)
  }
  span <- d[2] - d[1]
  if (!is.finite(span) || span == 0) {
    return(NULL)
  }
  frac <- (b - d[1]) / span
  ok <- is.finite(frac) & frac >= -1e-9 & frac <= 1 + 1e-9
  ok <- ok &
    vapply(
      labs,
      function(l) .is_rich(l) || (!is.na(l[1]) && nzchar(l[1])),
      logical(1)
    )
  if (!any(ok)) {
    return(NULL)
  }
  idx <- which(ok)
  lo <- idx[which.min(frac[idx])]
  hi <- idx[which.max(frac[idx])]
  hj <- .just_frac(just[1])
  vj <- .just_frac(just[2])
  th <- rot * pi / 180
  reach <- function(i) {
    wi <- if (length(wrap_mm) == length(b)) wrap_mm[[i]] else wrap_mm[[1]]
    ext <- .tick_label_box(labs[[i]], el, wi)
    w <- ext[["w"]]
    h <- ext[["h"]]
    x <- c(-hj, 1 - hj, 1 - hj, -hj) * w
    # A wrapped label measures as its wrap box, but its lines are centred in
    # the box: it reaches half its widest line either side of the box centre,
    # not half the box -- less for short lines, more for a word wider than the
    # box, which takes a line of its own.
    lw <- ext[["lw"]]
    if (!is.na(lw)) {
      mid <- (0.5 - hj) * w
      x <- mid + c(-0.5, 0.5, 0.5, -0.5) * lw
    }
    y <- c(-vj, -vj, 1 - vj, 1 - vj) * h
    along <- if (axis == "y") {
      x * sin(th) + y * cos(th)
    } else {
      x * cos(th) - y * sin(th)
    }
    c(lo = max(0, -min(along)), hi = max(0, max(along)))
  }
  list(
    e = c(reach(lo)[["lo"]], reach(hi)[["hi"]]),
    g = c(frac[lo], 1 - frac[hi])
  )
}

# The box (mm) one tick label draws in, as `.axis_text_grob()` sets it -- its
# width `w` and height `h` -- and its widest wrapped line `lw`
# (`.wrapped_line_mm()`). The spacer solve asks for the same end labels on
# every pass, so the box is kept in the compile's text-metric memo,
# keyed on the label, every property of the element and the wrap width.
.tick_label_box <- function(label, el, wrap_mm) {
  memo <- .ctx_memo()
  key <- if (!is.null(memo)) {
    paste0("tick\u0001", rlang::hash(list(label, S7::props(el), wrap_mm)))
  }
  if (!is.null(key)) {
    hit <- memo[[key]]
    if (!is.null(hit)) {
      return(hit)
    }
  }
  g <- .axis_text_grob(label, el, c("left", "bottom"), wrap_mm = wrap_mm)
  out <- c(
    w = vellum::vl_convert(vellum::vl_grob_width(g), "mm"),
    h = vellum::vl_convert(vellum::vl_grob_height(g), "mm"),
    lw = .wrapped_line_mm(label, el, wrap_mm)
  )
  if (!is.null(key)) {
    assign(key, out, envir = memo)
  }
  out
}

# The widest line (mm) of a plain tick label wrapped at `wrap_mm` as
# `.axis_text_grob()` draws it: vellum's greedy word wrap (words fill a line
# while it fits) after `.hyphenate_label()` breaks any word wider than the
# box, measured in the element's font. NA when the label is not wrapped or
# not a plain string.
.wrapped_line_mm <- function(label, el, wrap_mm) {
  if (
    !(length(wrap_mm) == 1L && is.finite(wrap_mm) && wrap_mm > 0) ||
      !is.character(label) ||
      length(label) != 1L ||
      is.na(label)
  ) {
    return(NA_real_)
  }
  width <- function(x) .el_strwidth(x, el, features = .TNUM)
  # an overlong word breaks as `.axis_text_grob()` breaks it
  label <- .hyphenate_label(label, el, wrap_mm)
  out <- 0
  for (para in strsplit(label, "\n", fixed = TRUE)[[1]]) {
    words <- strsplit(para, "[ \t]+")[[1]]
    words <- words[nzchar(words)]
    i <- 1L
    while (i <= length(words)) {
      cand <- vapply(
        seq.int(i, length(words)),
        function(k) paste(words[i:k], collapse = " "),
        character(1)
      )
      w <- width(cand)
      fits <- which(w <= wrap_mm)
      take <- if (length(fits)) max(fits) else 1L
      out <- max(out, w[take])
      i <- i + take
    }
  }
  out
}

# Solve the end-tick spacers of all four sides together. `need(s)`
# returns the spacer each side needs given the spacers `s` already placed (the
# panel shrunk by all of them). A spacer on one side shrinks the panel and so
# the end gap on the opposite side too; solving each side alone would leave a
# sub-millimetre clip there. Spacers only grow from pass to pass, so a side
# that needed nothing extra keeps what the first pass gave it (one spacer
# alone converges at once). The coupling is the end gaps' share of the panel,
# which can be large when the end breaks sit well inside it, so iterate until
# no side grows by more than `tol` mm (`max_passes` is only a safety cap). A
# need that cannot be computed (the spacers left no panel: `.panel_mm()` is
# NA) keeps the spacers found so far.
#
# Growing alone can overshoot when the need falls as the spacers grow: a left /
# right spacer narrows the panels, the x labels wrap to the narrower budget,
# and the wrapped end labels reach less far than the wider ones the earlier
# pass measured, so the first spacer can be ~2 mm more than its labels need at
# the final wrap. The sides also share that budget: the side whose spacer is
# just right may have to grow a little for the other to shrink a lot. So once
# growth stops, search the spacers `n + lambda` (the last need, every side in
# play raised by one offset) for the smallest offset that covers its own need,
# re-measured at its wrap, to within `shrink_tol` mm, and keep it when it
# reserves less in total than the grown spacers. Where nothing wraps,
# the last need already equals the spacers and no further pass runs.
.solve_overhang <- function(
  need,
  tol = 1e-3,
  max_passes = 25L,
  shrink_tol = 0.05
) {
  # each need is a layout pass: measure no set of spacers twice
  need_at <- need
  seen <- list()
  need <- function(x) {
    for (p in seen) {
      if (identical(p$x, x)) {
        return(p$n)
      }
    }
    n <- need_at(x)
    seen[[length(seen) + 1L]] <<- list(x = x, n = n)
    n
  }
  s <- c(t = 0, r = 0, b = 0, l = 0)
  fill <- function(n, s) {
    bad <- !is.finite(n)
    n[bad] <- s[bad]
    n
  }
  n <- s
  for (i in seq_len(max_passes)) {
    n <- fill(need(s), s)
    nxt <- pmax(s, n)
    grew <- max(nxt - s)
    s <- nxt
    if (grew < tol) {
      break
    }
  }
  # `n` is the need at (within `tol` of) the grown spacers
  if (max(s - n) < tol) {
    return(s)
  }
  live <- s > 0 | n > 0
  at <- function(lambda) n + lambda * live
  # how far the spacers `n + lambda` fall short of their own need (<= tol:
  # they cover it), on the sides in play (the others must still need nothing)
  short <- function(lambda) {
    x <- at(lambda)
    d <- fill(need(x), x) - x
    if (any(d[!live] > tol)) Inf else max(d[live])
  }
  lo <- 0
  f_lo <- short(lo)
  if (f_lo <= tol) {
    return(.shrink_overhang_sides(
      at(lo),
      need,
      fill,
      live,
      tol,
      shrink_tol,
      max_passes
    ))
  }
  # The far end raises every side in play to at least its grown spacer. Its
  # shortfall is first estimated from the last need (the need barely moves
  # between there and the grown spacers) and only measured if the search never
  # lands on a covering offset of its own.
  hi <- max(s - n)
  f_hi <- max((n - at(hi))[live])
  hi_known <- FALSE
  # The shortfall falls about linearly in the offset, so false position (the
  # Illinois variant) lands within `shrink_tol` of the need in a few passes;
  # stop once a measured covering end is that close.
  side <- 0L
  for (i in seq_len(max_passes)) {
    if (hi - lo <= shrink_tol || (hi_known && f_hi >= -shrink_tol)) {
      break
    }
    mid <- (lo * f_hi - hi * f_lo) / (f_hi - f_lo)
    # A side not in play that starts needing room makes the shortfall
    # infinite (`short()`), and false position has no line to follow: bisect.
    if (!is.finite(mid)) {
      mid <- (lo + hi) / 2
    }
    mid <- min(max(mid, lo + shrink_tol / 4), hi - shrink_tol / 4)
    f_mid <- short(mid)
    if (f_mid <= tol) {
      hi <- mid
      f_hi <- f_mid
      hi_known <- TRUE
      if (side == 1L) {
        f_lo <- f_lo / 2
      }
      side <- 1L
    } else {
      lo <- mid
      f_lo <- f_mid
      if (side == -1L) {
        f_hi <- f_hi / 2
      }
      side <- -1L
    }
  }
  res <- s
  if (hi_known || short(hi) <= tol) {
    best <- at(hi)
    if (sum(best) < sum(s)) res <- best
  }
  .shrink_overhang_sides(res, need, fill, live, tol, shrink_tol, max_passes)
}

# Shrink the covering spacers `s` one side at a time. The shared
# offset search raises every side together, so where an end label's wrap
# flips near the solution (its wrapped lines reach much less far than its
# single line) one side holds the offset up and another keeps a few mm it
# does not need. Each side with room is dropped to its own need at `s`, and
# the spacers regrown from there as the first passes grow them (a side that
# now needs more, say because the wider panel unwrapped its end label, takes
# it); the regrown spacers are kept when they cover their need and reserve
# less in total. Repeat while that helps. Only spacers measured to cover are
# kept, so the result never clips; `s` itself covers.
.shrink_overhang_sides <- function(
  s,
  need,
  fill,
  live,
  tol,
  shrink_tol,
  max_passes
) {
  regrow <- function(y) {
    for (i in seq_len(max_passes)) {
      ny <- fill(need(y), y)
      if (all(ny - y <= tol)) {
        return(y)
      }
      y <- pmax(y, ny)
    }
    NULL
  }
  for (round in seq_len(max_passes)) {
    n <- fill(need(s), s)
    room <- (s - n)[live]
    gained <- FALSE
    for (side in names(room)[order(-room)]) {
      if (s[[side]] - n[[side]] <= shrink_tol) {
        next
      }
      y <- s
      y[[side]] <- max(0, n[[side]])
      y <- regrow(y)
      if (!is.null(y) && sum(y) < sum(s) - shrink_tol) {
        s <- y
        gained <- TRUE
        break
      }
    }
    if (!gained) {
      break
    }
  }
  s
}

# The spacer (mm per side, t / r / b / l) the end tick labels need beyond what
# the plot margin and the tracks between the panels and the page edge already
# give them. `outer` names, per side, the track indices outside the
# panels (before any spacer); `pmm` is the panel's mm size with the spacers
# `cur` in place. A side's own spacer shrinks the panel, which moves the end
# break nearer its edge, so it is solved for that: the reach `e` must fit in
# the room `avail` plus the end gap `g * (size - s)`, where `size` is the
# panel with every other side's spacer taken (`.solve_overhang()`).
.tick_overhang_spacer <- function(
  built,
  flip,
  rt,
  pmm,
  xrot,
  yrot,
  xwrap_mm,
  wu,
  hu,
  coord,
  outer,
  cur = c(t = 0, r = 0, b = 0, l = 0),
  x2wrap_mm = NA_real_
) {
  pm <- rep_len(rt[["plot.margin"]] %||% 0, 4L) # (t, r, b, l) mm
  # a block of a composition, laid out with no margin of its own, may
  # overhang into the room past its area (`.comp_block_margin()`)
  pm <- pm + rep_len(attr(rt[["plot.margin"]], "overhang") %||% 0, 4L)
  # coord_trans draws its axes from break/domain-warped copies of the scales
  # (no flip under it): place the end breaks where those draw them
  warp <- function(sc, axis) sc
  if (!is.null(coord) && identical(coord@kind, "trans")) {
    tf <- list(
      x = .resolve_coord_trans(coord@xtrans, "x"),
      y = .resolve_coord_trans(coord@ytrans, "y")
    )
    warp <- function(sc, axis) .warp_scale(sc, tf[[axis]])
  }
  track_mm <- function(units, idx) {
    sum(vapply(
      units[idx],
      function(u) {
        if (.null_weight(u) > 0) {
          0
        } else {
          tryCatch(vellum::vl_convert(u, "mm"), error = function(e) 0)
        }
      },
      numeric(1)
    ))
  }
  avail <- c(
    t = pm[1] + track_mm(hu, outer$t),
    r = pm[2] + track_mm(wu, outer$r),
    b = pm[3] + track_mm(hu, outer$b),
    l = pm[4] + track_mm(wu, outer$l)
  )
  need <- c(t = 0, r = 0, b = 0, l = 0)
  solve <- function(e, g, size, side) {
    size <- size + cur[[side]] # the panel without this side's own spacer
    s <- if (g < 0.999) (e - g * size - avail[[side]]) / (1 - g) else 0
    need[[side]] <<- max(need[[side]], s)
  }
  # One scale's end labels on the sides `lo` / `hi` of its axis (NA: that end
  # faces another panel, not the page edge).
  add <- function(sc, el_name, rot, gjust, axis, lo, hi, wrap_mm = NA_real_) {
    el <- rt[[el_name]]
    # (a secondary axis whose labels the layout solve gave back has none
    # to overhang)
    if (
      is.null(sc) ||
        .is_blank(el) ||
        isTRUE(sc$labels_gone) ||
        !.axis_shows_labels(sc)
    ) {
      return()
    }
    guide <- .axis_guide_of(sc)
    just <- .axis_text_just(
      list(just = gjust),
      if (is.null(guide$angle)) el else .el_unjust(el),
      rot
    )
    ex <- .end_tick_extent(warp(sc, axis), el, rot, just, axis, wrap_mm)
    if (is.null(ex)) {
      return()
    }
    size <- if (axis == "y") pmm[["h"]] else pmm[["w"]]
    if (!is.na(lo)) {
      solve(ex$e[1], ex$g[1], size, lo)
    }
    if (!is.na(hi)) solve(ex$e[2], ex$g[2], size, hi)
  }
  R <- built$fa$R
  C <- built$fa$C
  edge <- function(at_edge, side) if (at_edge) side else NA_character_
  for (p in built$panels) {
    hv <- .hv_roles(p$x_sc, p$y_sc, flip)
    # (a facet_grid draws its axes on the outer panels only)
    if (!.panel_draws_axis(built, p, "y")) {
      hv$v <- NULL
    }
    if (!.panel_draws_axis(built, p, "x")) {
      hv$h <- NULL
    }
    add(
      hv$v,
      "axis.text.y",
      yrot,
      c("right", "centre"),
      "y",
      edge(p$r == R, "b"),
      edge(p$r == 1L, "t")
    )
    add(
      hv$h,
      "axis.text.x",
      xrot,
      c("centre", "top"),
      "x",
      edge(p$c == 1L, "l"),
      edge(p$c == C, "r"),
      xwrap_mm
    )
  }
  # Secondary axes (shared scales only), rotated by their own guides.
  hv <- .hv_roles(built$scales$x, built$scales$y, flip)
  yr2 <- .axis_rot(hv$v$sec, rt[["axis.text.y.right"]])
  xr2 <- .axis_rot(hv$h$sec, rt[["axis.text.x.top"]])
  add(hv$v$sec, "axis.text.y.right", yr2, c("left", "centre"), "y", "b", "t")
  # (the secondary x labels wrapped to `x2wrap_mm` as drawn)
  add(
    hv$h$sec,
    "axis.text.x.top",
    xr2,
    c("centre", "bottom"),
    "x",
    "l",
    "r",
    x2wrap_mm
  )
  pmax(need, 0)
}

# Does the horizontal (`axis = "x"`) or vertical ("y") axis, as drawn, get a
# track per panel? Only a free facet_wrap scale: a free facet_grid scale is
# shared down a column (horizontal) or along a row (vertical), so one axis on
# the outer edge serves each column or row, as in ggplot2.
.axis_per_panel <- function(built, axis) {
  free <- if (identical(axis, "x")) built$free_x else built$free_y
  isTRUE(free) && !identical(built$fa$type, "grid")
}

# Does panel `p` draw its own horizontal (`axis = "x"`) or vertical ("y")
# axis of a free scale? Every panel of a facet_wrap does; in a facet_grid
# only the bottom row draws the horizontal axes and the first column the
# vertical ones.
.panel_draws_axis <- function(built, p, axis) {
  if (!identical(built$fa$type, "grid")) {
    return(TRUE)
  }
  if (identical(axis, "x")) p$r == built$fa$R else p$c == 1L
}

# The first non-NA element of an integer vector, unnamed (NA when all are).
.first_non_na <- function(x) {
  x <- unname(x[!is.na(x)])
  if (length(x)) x[1] else NA_integer_
}

# The mm size of one `null` unit across and down, from the solved tracks: the
# page content box less every fixed track, shared among the `null` tracks of
# each direction by weight (panels, and any marginal-plot track). Under
# `respect` (fixed aspect, `coord_fixed()`/`coord_sf()`/`aspect.ratio`) one
# null unit is the same size both ways -- the smaller of the two, as the layout
# engine shrinks the looser direction. NA when the page size is unknown or a
# track cannot be converted.
.panel_mm <- function(
  wu,
  hu,
  page_width,
  page_height,
  rt,
  respect = FALSE,
  overflow = FALSE
) {
  pm <- rep_len(rt[["plot.margin"]] %||% 0, 4L) # (t, r, b, l) mm
  free <- function(units, total) {
    if (is.null(total) || !is.finite(total)) {
      return(NA_real_)
    }
    fixed <- vapply(
      units,
      function(u) {
        if (.null_weight(u) > 0) {
          0
        } else {
          tryCatch(vellum::vl_convert(u, "mm"), error = function(e) NA_real_)
        }
      },
      numeric(1)
    )
    nulls <- sum(vapply(units, .null_weight, numeric(1)))
    out <- (total - sum(fixed)) / nulls
    # `overflow = TRUE` keeps a negative size (the fixed tracks overrun the
    # page), for callers asking whether the panels are squeezed at all
    if (is.finite(out) && (out > 0 || overflow)) out else NA_real_
  }
  w <- free(wu, if (!is.null(page_width)) page_width * 25.4 - pm[2] - pm[4])
  h <- free(hu, if (!is.null(page_height)) page_height * 25.4 - pm[1] - pm[3])
  if (isTRUE(respect)) {
    w <- h <- min(w, h)
  }
  c(w = w, h = h)
}

# The room (mm) inside its track beside the one panel of an aspect-locked
# layout `lay` on `page` (inches): the panel keeps its shape, so its track
# is wider (or taller) than it, and the slack sits evenly on either side
# (`c(l, r, b, t)`). NULL for a free aspect, several panels or an unknown
# page. Polar angle labels may reach into it before they pull in.
.lay_panel_room <- function(lay, page, rt) {
  pm <- .lay_panel_mm(lay, page, rt)
  if (is.null(pm) || !isTRUE(lay$respect) || lay$R != 1L || lay$C != 1L) {
    return(NULL)
  }
  as_list <- function(u) lapply(seq_along(u), function(i) u[i])
  wu <- as_list(lay$widths)
  hu <- as_list(lay$heights)
  m <- .panel_mm(wu, hu, page[1], page[2], rt, FALSE)
  wt <- c(
    w = max(vapply(wu, .null_weight, numeric(1))),
    h = max(vapply(hu, .null_weight, numeric(1)))
  )
  slack <- pmax((wt * m - pm) / 2, 0)
  if (!all(is.finite(slack))) {
    return(NULL)
  }
  c(l = slack[["w"]], r = slack[["w"]], b = slack[["h"]], t = slack[["h"]])
}

# One panel's mm size (w, h) in a laid-out plot drawn on a `page` (inches,
# w / h): what the panel tracks get once every fixed track and the plot margin
# are taken, the panel's own share of them, in the locked aspect when there is
# one. NULL when it cannot be known (no page, or no room left). For emitters
# that fit text to the panel. `each = TRUE` keeps the size known in each
# direction (NA in one with no room left): a panel without a locked aspect
# has a width whatever its height, and a height whatever its width.
.lay_panel_mm <- function(lay, page, rt, each = FALSE) {
  if (is.null(page) || length(page) != 2L || !all(is.finite(page))) {
    return(NULL)
  }
  as_list <- function(u) lapply(seq_along(u), function(i) u[i])
  wu <- as_list(lay$widths)
  hu <- as_list(lay$heights)
  m <- .panel_mm(wu, hu, page[1], page[2], rt, isTRUE(lay$respect))
  wt <- c(
    w = max(vapply(wu, .null_weight, numeric(1))),
    h = max(vapply(hu, .null_weight, numeric(1)))
  )
  # Under `respect` one null unit is the same mm both ways (`.panel_mm()`), so
  # the panel takes its tracks' weights as its shape: the largest box of the
  # locked aspect that fits, as the layout engine draws it.
  out <- wt * m
  # mm per null unit, so a panel on a lighter track (`facet_grid(space =
  # "free")`) or of a locked aspect finds its own size (`.panel_cell_mm()`)
  attr(out, "per_null") <- m
  if (each) {
    out[!is.finite(out) | out <= 0] <- NA_real_
    return(out)
  }
  if (!all(is.finite(out)) || any(out <= 0)) NULL else out
}

# The length (mm) of one panel along the axis whose date breaks are being
# fitted (`.axis_label_fit()`), before the scales are trained: the plot
# `spec` (theme `rt`) laid out as it will be (`.build_layout()`), on the box
# it is drawn into (`.fit_page()`: its page, a composition cell's or an
# inset's box) with its legends (`ctx$guides`, from the fit context
# `.axis_fit_ctx()`), so its legends, facet strips, secondary axes, title
# bands and tag take the room they will. `horiz`: the length along the
# horizontal axis (the panel's width), else along the vertical.
# The axis fitted is laid out with the candidate `labels` at their
# `breaks` over its expanded range `domain`, so the end labels' reach past
# the panel takes the end-tick spacer it will (a short "0" or "00.0"
# without them). The other axis takes its trained labels, name, range and
# guide when it is trained (`ctx$vertical`, `ctx$horizontal`), so a tall
# row of turned x labels shortens the panels as drawn; else a short stand-in
# and its name. Under `coord_fixed()` the panel keeps the shape of the two
# ranges once both are known, as it is drawn.
# A panel left no room at all even with the tracks the layout solve leaves
# out is fitted as a sliver, so its axis still thins rather than erroring;
# a narrow one is fitted at its own size, however small.
# A panel is laid out once for the same layout terms
# (`.fit_layout_key()`, `.ctx_fit_panel()`).
.axis_fit_panel_mm <- function(
  spec,
  rt,
  horiz,
  ctx = NULL,
  domain = NULL,
  breaks = NULL,
  labels = NULL
) {
  pctx <- .ctx_plot()
  fa <- pctx$layout$facet %||% .facet_assign(spec)
  n <- if (horiz) fa$C else fa$R
  box <- .fit_page(spec)
  # (the build's composition builds it again when its fit box changes)
  if (!is.null(pctx$fit_read)) {
    pctx$fit_read$yes <- TRUE
  }
  co <- .coord_of(spec)
  fitted <- list(domain = domain, breaks = breaks, labels = labels)
  h <- if (horiz) fitted else ctx[["horizontal"]]
  v <- if (horiz) ctx$vertical else fitted
  # (the lock of a coord_fixed() panel is known once both ranges are)
  fixed <- identical(co@kind, "fixed")
  lock <- fixed && length(h$domain) > 0L && length(v$domain) > 0L
  # (the coord the panel is laid out with: none for a lock not known yet)
  lay_co <- if (fixed && !lock) NULL else co
  # (a stand-in without breaks lays out the same over any range, unless
  # the range shapes the panel)
  if (is.null(breaks) && !lock) {
    fitted$domain <- NULL
  }
  # (nor does the fitted axis's own trained scale, a free scale's shared
  # one, change it)
  kctx <- ctx
  if (horiz) {
    kctx["horizontal"] <- list(NULL)
  } else if (!is.null(kctx$vertical)) {
    kctx$vertical <- kctx$vertical["name"]
  }
  # (a training outside a plot's draw, an animation's frozen scales, keeps
  # its fits in the bound compile's cache)
  cc <- .ctx_compile(pctx %||% .ctx_binding$now)
  key <- if (!is.null(cc)) {
    .fit_layout_key(cc, spec, rt, fa, horiz, kctx, box, fitted, lock)
  }
  hit <- if (!is.null(cc)) .ctx_fit_panel(cc, key)
  if (!is.null(hit)) {
    return(hit)
  }
  sliver <- 10 / n
  if (!all(is.finite(box)) || any(box <= 0)) {
    return(sliver)
  }
  flip <- identical(co@kind, "flip")
  # under coord_flip() the horizontal axis shows the y scale
  h_aes <- if (flip) "y" else "x"
  v_aes <- if (flip) "x" else "y"
  # the axis guide of position aesthetic `aes`: the trained axis's (`a`),
  # else the scale's own turn and stagger
  guide <- function(aes, a) {
    g <- .scale_for(spec, aes)
    g <- if (!is.null(g)) g@guide
    g <- if (is.list(g) && identical(g$kind, "axis")) g else list()
    list(
      kind = if (isFALSE(a$shows_labels)) "none" else "axis",
      n.dodge = a$n_dodge %||% g$n.dodge %||% 1L,
      cap = "none",
      angle = a$rot %||% g$angle
    )
  }
  # a secondary axis of position aesthetic `aes`: its labels the pretty
  # values of the primary's labelled range (`labels`, when they are
  # numbers) through its transform, else a short number
  sec_of <- function(aes, labels = NULL) {
    ss <- .scale_for(spec, aes)
    sec <- .sec_axis_of(ss)
    if (is.null(sec)) {
      return(NULL)
    }
    rng <- suppressWarnings(range(as.numeric(labels), na.rm = TRUE))
    vals <- if (all(is.finite(rng))) {
      suppressWarnings(as.numeric(sec@transform(rng)))
    }
    labs <- if (isFALSE(sec@breaks)) {
      character(0)
    } else if (length(vals) == 2L && all(is.finite(vals))) {
      as.character(pretty(vals))
    } else {
      "00.0"
    }
    .attach_sec_guide(
      list(domain = c(0, 1), breaks = NULL, labels = labs, name = sec@name),
      sec,
      ss
    )
  }
  # (labels without their breaks stand in for the labels' size only)
  axis_of <- function(a, name, stub, aes, sec_labels) {
    list(
      name = name,
      labels = a$labels %||% stub,
      breaks = if (length(a$labels) == length(a$breaks)) a$breaks,
      domain = a$domain %||% c(0, 1),
      axis_guide = guide(aes, a),
      sec = sec_of(aes, sec_labels)
    )
  }
  hsc <- axis_of(
    h,
    (if (!horiz) h$name) %||% ctx$horizontal_name,
    "0",
    h_aes,
    if (!horiz) h$labels
  )
  vsc <- axis_of(v, ctx$vertical$name, "00.0", v_aes, if (horiz) v$labels)
  scales <- if (flip) list(x = vsc, y = hsc) else list(x = hsc, y = vsc)
  built <- list(
    fa = fa,
    scales = scales,
    panels = lapply(fa$panels, function(p) {
      list(r = p$r, c = p$c, x_sc = scales$x, y_sc = scales$y)
    }),
    free_x = .resolve_for(spec, "x") == "independent",
    free_y = .resolve_for(spec, "y") == "independent"
  )
  layout <- function(st) {
    .build_layout(
      st$built,
      st$guides,
      st$spec@labels,
      rt,
      flip,
      lay_co,
      spec@marginal,
      page_height = box[[2]],
      page_width = box[[1]],
      wrap_x = st$wrap_x,
      dropped_tracks = st$dropped_tracks
    )
  }
  st <- list(
    spec = spec,
    built = built,
    rt = rt,
    guides = ctx$guides %||% list(),
    wrap_x = TRUE,
    dropped_tracks = character()
  )
  # The layout solve, as the plot's (`.plan_solve()`): the legends that run
  # off the box go first; the long x labels keep to one line; the optional
  # tracks go in `.DROP_TABLE` order, in either direction, while the
  # panels are short; and tick labels thinned away altogether give their
  # tracks back, as do the axis titles that overrun their room. The panel
  # is fitted as it is drawn after all of them.
  pm <- rep_len(rt[["plot.margin"]] %||% 0, 4L)
  solved <- .solve_plot_overrun(
    layout(st),
    st,
    layout = layout,
    room = c(
      w = box[[1]] * 25.4 - pm[2] - pm[4],
      h = box[[2]] * 25.4 - pm[1] - pm[3]
    ),
    # (a polar plot fits no date breaks to its panel, `.axis_label_fit()`)
    flip = flip,
    polar = FALSE
  )
  len <- .lay_panel_mm(solved$lay, box, rt, each = TRUE)[[
    if (horiz) "w" else "h"
  ]]
  # (no room: NA, or a size of zero or less)
  out <- if (is.na(len) || len <= 0) sliver else len
  if (!is.null(cc)) {
    .ctx_set_fit_panel(cc, key, out)
  }
  out
}

# The terms of the date-break fit's layout (`.axis_fit_panel_mm()`) by
# which its cache (`.ctx_fit_panel()`) tells panels apart: what the layout
# reads of them. Those are the plot without its rows (`.fit_spec_key()`:
# the layout reads its labels, scales, facets, coord and marginals), the
# theme without what only paints (`.fit_theme_key()`), the facet layout
# without each panel's rows, and the legends that take room beside the
# panels. A legend inside the panels or hidden takes none, so where the
# theme puts the legends there (`legend.position = "inside"` or "none"),
# only the legends whose own position puts them beside the panels count,
# and where inside the others go does not. `cc` is the compile context,
# whose cache keeps the key of the last plot and theme, which a fit asks
# for once per candidate; the rest are `.axis_fit_panel_mm()`'s terms
# (`ctx` without the fitted axis's trained scale).
.fit_layout_key <- function(cc, spec, rt, fa, horiz, ctx, box, fitted, lock) {
  memo <- cc$fits$memo
  if (is.null(memo) || !identical(memo$spec, spec) || !identical(memo$rt, rt)) {
    memo <- list(
      spec = spec,
      rt = rt,
      spec_key = .fit_spec_key(spec),
      theme_key = .fit_theme_key(rt)
    )
    cc$fits$memo <- memo
  }
  theme_key <- memo$theme_key
  if (.legend_default_position(rt) %in% c("inside", "none")) {
    groups <- .legend_groups(ctx$guides %||% list(), rt)
    ctx$guides <- groups[c("right", "left", "top", "bottom")]
    placing <- c(
      "legend.position",
      "legend.position.inside",
      grep("^legend\\.justification", names(theme_key), value = TRUE)
    )
    theme_key[placing] <- NULL
  }
  fa$panels <- lapply(fa$panels, function(p) p[c("r", "c", "lvl")])
  list(memo$spec_key, theme_key, fa, horiz, ctx, box, fitted, lock)
}

# Plot `spec` as the date-break fit's cache key holds it
# (`.fit_layout_key()`): its properties without its data and its layers'
# (the layout draws no rows), its theme (held apart, `.fit_theme_key()`)
# and its resolution (the fit's box holds the page as drawn).
.fit_spec_key <- function(spec) {
  p <- S7::props(spec)
  p$data <- NULL
  p$theme <- NULL
  p$dpi <- NULL
  p$layers <- lapply(p$layers, function(L) {
    lp <- S7::props(L)
    lp$data <- NULL
    lp
  })
  p
}

# Resolved theme `rt` as the date-break fit's cache key holds it
# (`.fit_layout_key()`): without the elements that only paint (the plot
# and panel backgrounds, the grid lines and the panel border) and without
# every element's colour and fill. Sizes, margins, fonts, angles and
# whether an element is drawn at all stay.
.fit_theme_key <- function(rt) {
  paint <- grepl("^panel\\.grid", names(rt)) |
    names(rt) %in% c("plot.background", "panel.background", "panel.border")
  lapply(rt[!paint], function(e) {
    if (!S7::S7_inherits(e)) {
      return(e)
    }
    p <- S7::props(e)
    p$colour <- NULL
    p$fill <- NULL
    c(list(class = class(e)[[1]]), p)
  })
}

# The weight of a plain `null` track unit (`vl_unit(2, "null")` -> 2), or 0 for
# any other unit (fixed, or a compound sum).
.null_weight <- function(u) {
  f <- format(u)
  if (length(f) == 1L && grepl("^[0-9.eE+-]+null$", f)) {
    as.numeric(sub("null$", "", f))
  } else {
    0
  }
}

# The extent (mm) along `axis` of each tick label in `labels`, set in `el`
# and turned `rot` degrees, as the drawn label grob measures it: its width
# or its line's height, or for turned text the side of the box the turned
# line takes. Plain single-line labels are shaped in one call, as shaping
# them one at a time costs a font lookup apiece, a few milliseconds each,
# which an axis of a thousand breaks pays a thousand times. NULL for any
# other labels (rich, multi-line or missing), which are measured one by one.
.axis_label_extents <- function(labels, el, rot, axis) {
  if (
    !is.character(labels) ||
      anyNA(labels) ||
      any(grepl("\n", labels, fixed = TRUE)) ||
      is.null(el@size)
  ) {
    return(NULL)
  }
  memo <- .ctx_memo()
  key <- paste0(
    "keep-batch\u0001",
    rlang::hash(list(labels, S7::props(el), rot, axis))
  )
  hit <- if (!is.null(memo)) memo[[key]]
  if (!is.null(hit)) {
    return(hit)
  }
  w <- .el_strwidth(labels, el, features = .TNUM)
  h <- .el_strheight(labels, el, features = .TNUM)
  turn <- rot %% 180 != 0
  out <- if (turn) {
    th <- rot * pi / 180
    c <- abs(cos(th))
    s <- abs(sin(th))
    if (axis == "x") w * c + h * s else w * s + h * c
  } else if (axis == "x") {
    w
  } else {
    h
  }
  if (!is.null(memo)) {
    assign(key, out, envir = memo)
  }
  out
}

# The `check.overlap` keep mask of a position scale's labels, or NULL to keep
# them all (no `check.overlap`, or an unknown panel size). Each label's extent
# along the axis is measured through the grob the drawer builds; dodged rows are
# checked row by row, as only labels in one row can collide.
#
# Without `check.overlap`, `short_mm` (the panel's laid-out extent along the
# axis, 0 for a panel squeezed away; NA when unknown) thins the labels of a
# panel squeezed far below what they need: when the panel is less
# than `.THIN_SHARE` of the room a row of labels takes end to end, they pile
# up, so the ones that collide are dropped (keeping every k-th label, the
# smallest k that clears them, `.regular_keep()`), and a panel less than half a label tall (or wide)
# keeps none. A y label's room is its glyphs' height, not its line box. An
# ordinary dense axis (its labels needing up to four times the panel) thins
# by the same overlap rule wherever two unturned labels collide, whatever
# the width (left alone, labels needing one to four times the panel would
# overprint), but keeps every label that collides with none. x labels
# thinned this way keep a gap of `.TICK_GAP_EM` from their neighbours. A
# lone label, and labels the guide staggers (`n.dodge`) or turns
# (`angle`), are left as asked: the user arranged those. Squeezed below `.THIN_SHARE`, thinned labels also
# keep inside `room` (mm beyond the panel's low and high edge: half the
# spacing to a neighbouring panel or cell, `Inf` at the figure's edge, where
# the end-tick spacer holds them): an end label reaching past it is left out.
# `collide = TRUE` (long x labels that collide and would wrap, but
# the layout keeps them on one line: too tall to wrap, or a box too short,
# `.x_labels_collide()`) thins them by the overlap rule however dense they
# are, rather than overprint them.
#
# `pair = TRUE` marks a mask that panels side by side along the axis share
# (one scale, more than one panel column for x or row for y): the last label
# of one panel then sits across the panel spacing from the first label of the
# next, and when the two would collide (`.axis_end_pair()`) the last label
# is left out of every panel.
.axis_keep <- function(
  sc,
  el,
  rot,
  panel_mm,
  axis,
  short_mm = NA_real_,
  room = c(Inf, Inf),
  collide = FALSE,
  pair = FALSE
) {
  keep <- .axis_keep_within(
    sc,
    el,
    rot,
    panel_mm,
    axis,
    short_mm,
    room,
    collide
  )
  if (!pair) {
    return(keep)
  }
  .axis_end_pair(keep, sc, el, rot, panel_mm, axis, short_mm, room)
}

# The labels kept along one panel's axis (`.axis_keep()`, without the
# neighbouring panels).
.axis_keep_within <- function(
  sc,
  el,
  rot,
  panel_mm,
  axis,
  short_mm = NA_real_,
  room = c(Inf, Inf),
  collide = FALSE
) {
  g <- .axis_guide_of(sc)
  check <- isTRUE(g$check.overlap) && is.finite(panel_mm)
  short <- !check && isTRUE(is.finite(short_mm))
  if ((!check && !short) || .is_blank(el)) {
    return(NULL)
  }
  b <- sc$breaks
  n <- length(b)
  if (!n) {
    return(NULL)
  }
  em <- .el_gpar_text(el)@fontsize * 25.4 / 72
  # (side by side, x labels keep a word space; stacked y labels none)
  min_gap <- .tick_gap_mm(el, axis)
  glyphs <- function(h) {
    if (axis == "y" && short && rot == 0) {
      # the glyphs of the last line, not its line box with the leading
      h <- pmax(h - em + .GLYPH_EM * em, 0)
    }
    h
  }
  extent <- function(l) {
    t <- function() .axis_text_grob(l, el, c("centre", "centre"), rot = rot)
    if (axis == "x") {
      return(.measure_mm("keep-w", list(l, el, rot), function() {
        vellum::vl_grob_width(t())
      }))
    }
    glyphs(.measure_mm("keep-h", list(l, el, rot), function() {
      vellum::vl_grob_height(t())
    }))
  }
  nd <- g$n.dodge %||% 1L
  # a lone label, and labels the guide staggers or turns, are left as asked
  if (short && (n < 2L || nd > 1L || !is.null(g$angle))) {
    return(NULL)
  }
  dom <- range(sc$domain)
  squeezed <- TRUE
  if (short) {
    panel_mm <- max(short_mm, 0)
    centre <- (as.numeric(b) - dom[1]) / diff(dom) * panel_mm
    # (cheap bound first: every label as large as the largest probe, and
    # no two neighbours that close)
    probe <- max(vapply(.axis_probe(sc$labels, el), extent, numeric(1)))
    gap <- min(diff(sort(centre[is.finite(centre)])), Inf)
    if (!collide && probe + min_gap <= gap) {
      return(NULL)
    }
  }
  size <- .axis_label_extents(sc$labels, el, rot, axis)
  size <- if (is.null(size)) {
    vapply(seq_len(n), function(i) extent(sc$labels[i]), numeric(1))
  } else {
    glyphs(size)
  }
  row <- (seq_len(n) - 1L) %% nd
  if (short) {
    # (labels needing less than four times the panel only thin where they
    # collide; squeezed further, they also keep clear of their neighbours)
    squeezed <- collide || sum(size) * .THIN_SHARE > panel_mm
    if (squeezed && panel_mm < max(size) / 2) {
      return(rep(FALSE, n))
    }
    # (turned labels whose boxes overlap along the axis are drawn side by
    # side, slanted: only squeezed do they thin)
    if (!squeezed && rot != 0) {
      return(NULL)
    }
  }
  centre <- (as.numeric(b) - dom[1]) / diff(dom) * panel_mm
  if (short && squeezed && rot == 0) {
    # thinned labels stay inside the room beside the panel: one that would
    # reach into a neighbouring panel or cell is not kept
    out <- centre - size / 2 < -room[1] - 1e-9 |
      centre + size / 2 > panel_mm + room[2] + 1e-9
    centre[out] <- NA_real_
  }
  keep <- rep(FALSE, n)
  sz <- if (short) size + min_gap else size
  # (`check.overlap` keeps ggplot2's ends-then-middle labels; thinning
  # of its own keeps every k-th)
  rule <- if (check) .overlap_keep else .regular_keep
  for (r in unique(row)) {
    i <- which(row == r)
    keep[i] <- rule(centre[i], sz[i])
  }
  # (an axis whose labels all fit, only thinned by the overlap rule, is
  # drawn as before)
  if (short && !squeezed && all(keep | !is.finite(centre))) {
    return(NULL)
  }
  keep
}

# Which of `n` labels an axis thinned without `check.overlap` keeps so none
# overlaps a kept one: every `k`-th label for the `k` and starting label
# that keep the most, preferring a set that holds the first label, then the
# smaller `k`. Evenly spaced survivors read as a scale, where the
# ends-then-middle order of `.overlap_keep()` can leave uneven gaps. A label
# at a non-finite `centre` is not drawn and does not count. `centre`/`size`
# are each label's centre and extent along the axis (same units).
.regular_keep <- function(centre, size) {
  n <- length(centre)
  keep <- rep(FALSE, n)
  ok <- is.finite(centre)
  if (!any(ok)) {
    return(keep)
  }
  lo <- centre - size / 2
  hi <- centre + size / 2
  clear <- function(i) {
    if (length(i) < 2L) {
      return(TRUE)
    }
    m <- length(i)
    a <- i[-m]
    b <- i[-1L]
    # (labels in axis order only need checking against their neighbours)
    if (!is.unsorted(centre[i])) {
      return(all(lo[b] >= hi[a]))
    }
    if (!is.unsorted(rev(centre[i]))) {
      return(all(lo[a] >= hi[b]))
    }
    hit <- outer(lo[i], hi[i], "<") & outer(hi[i], lo[i], ">")
    diag(hit) <- FALSE
    !any(hit)
  }
  # No two labels at a step k fit when no k breaks apart are as far apart
  # as the smallest label is wide, so the search starts at the first step
  # where some pair could. With a label left out between the first and the
  # last, neighbours in a set can be several steps apart, so the search
  # then starts at 1.
  c0 <- centre
  c0[!ok] <- NA_real_
  s_min <- min(size[ok])
  span <- range(which(ok))
  gaps <- !all(ok[span[1]:span[2]])
  k0 <- 1L
  while (!gaps && k0 < n) {
    d <- abs(c0[-seq_len(k0)] - c0[seq_len(n - k0)])
    if (any(d >= s_min, na.rm = TRUE)) {
      break
    }
    k0 <- k0 + 1L
  }
  first <- which(ok)[1L]
  best <- first
  best_first <- TRUE
  for (k in seq.int(k0, n)) {
    # (no set at this step or any larger one can keep more, or as many
    # once the best holds the first label)
    top <- ceiling(n / k)
    if (top < length(best) || (best_first && top <= length(best))) {
      break
    }
    for (from in seq_len(min(k, n))) {
      # (at most this many labels from here, and fewer from any later
      # start)
      cand <- (n - from) %/% k + 1L
      if (cand < length(best) || (best_first && cand <= length(best))) {
        break
      }
      i <- seq(from, n, by = k)
      i <- i[ok[i]]
      has_first <- first %in% i
      better <- length(i) > length(best) ||
        (length(i) == length(best) && has_first && !best_first)
      if (better && clear(i)) {
        best <- i
        best_first <- has_first
      }
    }
  }
  keep[best] <- TRUE
  keep
}

# `keep` (a keep mask, or NULL for every label) less the last kept label
# while it would collide with the first kept label of the neighbouring
# panel: unturned, unstaggered labels centred on their ticks, the last one
# reaching past the panel's high edge and the first past its low edge by
# more, together, than the panel spacing (`room`, half of it on each side)
# less the gap x labels keep (`.TICK_GAP_EM`). Every panel draws the same
# mask, so the panel at the end of the row thins with the others.
.axis_end_pair <- function(keep, sc, el, rot, panel_mm, axis, short_mm, room) {
  g <- .axis_guide_of(sc)
  b <- sc$breaks
  n <- length(b)
  spacing <- sum(room)
  if (
    n < 2L ||
      !is.finite(spacing) ||
      !isTRUE(rot == 0) ||
      (g$n.dodge %||% 1L) > 1L ||
      !is.null(g$angle) ||
      .is_blank(el) ||
      !.axis_shows_labels(sc)
  ) {
    return(keep)
  }
  len <- if (is.finite(short_mm)) max(short_mm, 0) else panel_mm
  if (!is.finite(len) || len <= 0) {
    return(keep)
  }
  dom <- range(sc$domain)
  centre <- (as.numeric(b) - dom[1]) / diff(dom) * len
  kept <- if (is.null(keep)) rep(TRUE, n) else keep
  kept <- kept & is.finite(centre)
  em <- .el_gpar_text(el)@fontsize * 25.4 / 72
  min_gap <- .tick_gap_mm(el, axis)
  extent <- function(i) {
    l <- sc$labels[i]
    t <- function() .axis_text_grob(l, el, c("centre", "centre"), rot = 0)
    if (axis == "x") {
      return(.measure_mm("keep-w", list(l, el, rot), function() {
        vellum::vl_grob_width(t())
      }))
    }
    # the glyphs of the last line, not its line box with the leading
    h <- .measure_mm("keep-h", list(l, el, rot), function() {
      vellum::vl_grob_height(t())
    })
    max(h - em + .GLYPH_EM * em, 0)
  }
  lo_of <- function(i) centre[i] - extent(i) / 2
  hi_of <- function(i) centre[i] + extent(i) / 2
  repeat {
    k <- which(kept)
    if (length(k) < 2L) {
      break
    }
    first <- k[which.min(centre[k])]
    last <- k[which.max(centre[k])]
    over <- (hi_of(last) - len) + (0 - lo_of(first))
    if (over + min_gap <= spacing + 1e-9) {
      break
    }
    kept[last] <- FALSE
  }
  if (is.null(keep) && all(kept | !is.finite(centre))) {
    return(NULL)
  }
  kept
}
