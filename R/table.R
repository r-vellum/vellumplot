#' @include classes.R sparkline.R concat.R
NULL

# A laid-out table: per-column descriptors (text or sparkline cells) plus the
# resolved grid geometry (mm), compiled to a vellum scene by `.compile_vtable`.
VTable <- S7::new_class(
  "VTable",
  package = "vellumplot",
  properties = list(
    descs = S7::class_list, # per column: list(name, kind, header, cells, align, width)
    col_widths = S7::class_double, # mm, one per column
    row_heights = S7::class_double, # mm, header + body rows
    n = S7::class_double, # body rows
    header = S7::new_property(S7::class_logical, default = TRUE),
    font_size = S7::new_property(S7::class_double, default = 9),
    # cell padding (mm), kept so text columns can be re-measured when drawn
    cell_pad = S7::new_property(S7::class_double, default = 1.5),
    width = S7::new_property(S7::class_double, default = 6),
    height = S7::new_property(S7::class_double, default = 4),
    dpi = S7::new_property(S7::class_double, default = 96),
    # the theme its colours and font come from (set by the theme
    # constructors, `vtable() |> theme_dark()`), NULL for the automatic
    # default (the brand's under `options(vellumplot.brand)`)
    theme = S7::new_property(S7::class_any, default = NULL)
  )
)

# `units` length -> mm (the table works in mm internally; strings measure in mm).
.mm <- function(x, units) {
  x * switch(units, mm = 1, cm = 10, `in` = 25.4, pt = 25.4 / 72, 1)
}

# A `spark` spec entry -> a function(values) -> a sparkline PlotSpec. Accepts a
# ready function, or a `type` string as shorthand for vsparkline(v, type=).
.as_spark_fn <- function(spec) {
  if (is.function(spec)) {
    return(spec)
  }
  if (is.character(spec) && length(spec) == 1L) {
    return(function(v) vsparkline(v, type = spec))
  }
  cli::cli_abort(
    "Each {.arg spark} entry must be a function {.code function(values)} or a type string."
  )
}

# Format a data column for display in a text cell.
.fmt_col <- function(x) {
  if (is.numeric(x)) {
    trimws(formatC(x, format = "g", digits = 4)) # alignment is set per cell
  } else if (inherits(x, c("Date", "POSIXt"))) {
    format(x)
  } else {
    as.character(x)
  }
}

.strw_mm <- function(labels, fontsize, font = NULL) {
  vapply(
    labels,
    function(s) {
      vellum::vl_strwidth(
        s,
        family = font$family %||% "",
        fontface = font$face %||% "plain",
        fontsize = fontsize,
        unit = "mm",
        fontweight = font$weight
      )
    },
    numeric(1)
  )
}

#' Tables with sparkline columns
#'
#' `vtable()` lays a data frame out as a grid of cells where an ordinary column
#' renders as text and a **list-column of numeric vectors** renders as a
#' per-row [vsparkline()] — chart-in-table, drawn as one vector scene (so it
#' renders on PNG / SVG / PDF like any plot). It returns a compiled object;
#' [render_plot()] it or `print()` it. A table is not a plot, so it cannot be a
#' composition cell or an inset: [hconcat()], [vconcat()], [concat()] and
#' [inset()] reject it.
#'
#' A theme constructor or [theme()] piped onto the table sets its colours and
#' font, as on a plot: `vtable(df) |> theme_cyberpunk()`. The background is
#' the theme's `plot.background` fill, the text its `text` colour mixed a
#' little towards that background, and the header rule its `axis.line` colour
#' where the theme draws an axis line, else the text colour mixed further
#' towards the background. Sparklines that set no mark colours of their own
#' draw in the theme's ([element_geom()]). Without a theme the table takes the
#' default theme's, the brand's under `options(vellumplot.brand)`.
#'
#' @param data A data frame. Sparkline columns must be **list-columns** whose
#'   cells are numeric vectors.
#' @param spark A named list mapping a (list-)column name to how it draws: a
#'   `type` string (`"line"`/`"bar"`/`"winloss"`) or a function
#'   `function(values)` returning a [vsparkline()].
#' @param cols Character vector of columns to show, in order (default all).
#' @param align Optional named list of per-column alignment
#'   (`"left"`/`"right"`/`"centre"`); defaults to right for numeric, left otherwise.
#' @param header Draw a bold header row with an underline (default `TRUE`).
#' @param font_size Text size in points (default `9`).
#' @param spark_width Width of a sparkline column, in `units` (default `24`).
#' @param row_height Row height, in `units` (default `7`).
#' @param cell_pad Horizontal padding inside a text cell, in `units` (default `1.5`).
#' @param units Length unit for the sizes above: `"mm"` (default), `"cm"`, `"in"`,
#'   `"pt"`.
#' @param dpi Resolution for raster output.
#' @return A `VTable` (renders via [render_plot()]).
#' @seealso [vsparkline()]
#' @examples
#' df <- data.frame(name = c("A", "B", "C"), mean = c(3.1, 5.4, 2.2))
#' df$trend <- list(cumsum(rnorm(20)), cumsum(rnorm(20)), cumsum(rnorm(20)))
#' vtable(df, spark = list(trend = "line"))
#' vtable(df, spark = list(trend = "line")) |> theme_cyberpunk()
#' @export
vtable <- function(
  data,
  spark = list(),
  cols = NULL,
  align = NULL,
  header = TRUE,
  font_size = 9,
  spark_width = 24,
  row_height = 7,
  cell_pad = 1.5,
  units = "mm",
  dpi = 96
) {
  if (!is.data.frame(data)) {
    cli::cli_abort("{.arg data} must be a data frame.")
  }
  cols <- cols %||% names(data)
  bad <- setdiff(cols, names(data))
  if (length(bad)) {
    cli::cli_abort("Unknown column{?s} in {.arg cols}: {.val {bad}}.")
  }
  n <- nrow(data)
  spark_fns <- lapply(spark, .as_spark_fn)
  sw_mm <- .mm(spark_width, units)
  pad_mm <- .mm(cell_pad, units)

  descs <- lapply(cols, function(nm) {
    if (nm %in% names(spark_fns)) {
      colvals <- data[[nm]]
      if (!is.list(colvals)) {
        cli::cli_abort(
          "Spark column {.field {nm}} must be a list-column of numeric vectors."
        )
      }
      list(
        name = nm,
        kind = "spark",
        header = nm,
        # A too-short / empty / all-non-finite cell would make vsparkline() abort
        # and take down the whole table; render it as a blank cell instead.
        cells = lapply(colvals, function(v) {
          tryCatch(spark_fns[[nm]](as.numeric(v)), error = function(e) NULL)
        }),
        align = "centre",
        width = sw_mm
      )
    } else {
      fmt <- .fmt_col(data[[nm]])
      al <- (align %||% list())[[nm]] %||%
        (if (is.numeric(data[[nm]])) "right" else "left")
      w <- .vtable_col_w(nm, fmt, font_size, NULL, isTRUE(header), pad_mm)
      list(
        name = nm,
        kind = "text",
        header = nm,
        cells = fmt,
        align = al,
        width = w
      )
    }
  })
  names(descs) <- cols

  col_widths <- vapply(descs, function(d) d$width, numeric(1))
  rh <- .mm(row_height, units)
  row_heights <- rep(rh, n + as.integer(isTRUE(header)))
  VTable(
    descs = descs,
    col_widths = unname(col_widths),
    row_heights = row_heights,
    n = as.double(n),
    header = isTRUE(header),
    font_size = font_size,
    cell_pad = pad_mm,
    width = sum(col_widths) / 25.4,
    height = sum(row_heights) / 25.4,
    dpi = dpi
  )
}

# The complete theme a table draws with: its own (a deferred `theme()` tweak
# replayed onto the automatic default), else the automatic default.
.vtable_full_theme <- function(vt) {
  th <- vt@theme
  if (is.null(th)) {
    .theme_auto()
  } else if (.is_theme_tweak(th)) {
    .theme_replay(.theme_auto(), th)
  } else {
    th
  }
}

# Does theme `th` (complete, or deferred `theme()` tweaks) set the mark
# colours (`geom = element_geom()`)?
.theme_sets_geom <- function(th) {
  !is.null(th[["geom"]]) ||
    any(vapply(
      attr(th, "vp_tweaks"),
      function(t) "geom" %in% names(t$args),
      logical(1)
    ))
}

# The colours a table draws in, from its theme `th`: `bg`, the
# `plot.background` fill (white where the theme draws none, NA for a
# transparent page under a blank one); `text`, the `text` colour mixed 15% of
# the way to the background (grey15 on the default theme); `rule`, the header
# underline: the `axis.line` colour where the theme draws one, else the text
# colour mixed 60% of the way (grey60); and `geom`, the mark colours
# (`element_geom()`) its sparklines take: the theme's own, or its text on its
# background when those are not the default black on white, else NULL.
.vtable_colours <- function(th) {
  rt <- .resolve_theme(th)
  pb <- rt[["plot.background"]]
  paper <- if (S7::S7_inherits(pb, .element_rect)) pb@fill %||% "white"
  if (length(paper) != 1L || is.na(paper)) {
    paper <- NULL
  }
  # (`text` is the root of the text elements: the theme's own)
  txt <- th[["text"]]
  ink <- (if (S7::S7_inherits(txt, .element_text)) txt@colour) %||% "black"
  ground <- paper %||% "white"
  al <- rt[["axis.line.x"]]
  rule <- if (
    S7::S7_inherits(al, .element_line) &&
      .is_colour1(al@colour) &&
      !is.na(al@colour)
  ) {
    al@colour
  }
  geom <- th[["geom"]]
  plain <- identical(
    unname(grDevices::col2rgb(c(ink, ground))),
    unname(grDevices::col2rgb(c("black", "white")))
  )
  if (is.null(geom) && !plain) {
    geom <- element_geom(ink = ink, paper = ground)
  }
  list(
    bg = paper %||% NA,
    text = if (plain) "grey15" else .col_mix(ink, ground, 0.15),
    rule = rule %||% if (plain) "grey60" else .col_mix(ink, ground, 0.6),
    geom = geom
  )
}

# The font a header cell draws in: the cells' font, bold. A bold face means at
# least weight 700, as `.vtable_text()` draws it.
.vtable_bold <- function(font) {
  font$face <- "bold"
  if (!is.null(font$weight)) {
    font$weight <- max(font$weight, 700L)
  }
  font
}

# The mm width a text column needs: its widest cell, and its header measured in
# the bold face it draws in, plus the cell padding either side. A table
# without a header row keeps measuring the (undrawn) name in the cells' face,
# as it always has.
.vtable_col_w <- function(header, cells, fontsize, font, bold_header, pad_mm) {
  hw <- .strw_mm(
    header,
    fontsize,
    if (bold_header) .vtable_bold(font) else font
  )
  cw <- .strw_mm(cells, fontsize, font)
  max(hw, cw, na.rm = TRUE) + 2 * pad_mm
}

# Draw a text cell at grid (row, col), aligned within it, in colour `ink`.
.vtable_text <- function(
  scene,
  row,
  col,
  text,
  align,
  fontsize,
  bold,
  font = NULL,
  ink = "grey15"
) {
  x <- switch(align, left = 0.06, right = 0.94, 0.5)
  just <- switch(align, left = "left", right = "right", "centre")
  scene <- vellum::vl_push(scene, vellum::vl_viewport(row = row, col = col))
  scene <- vellum::vl_draw(
    scene,
    vellum::vl_text_grob(
      as.character(text),
      x = vellum::vl_unit(x, "npc"),
      y = vellum::vl_unit(0.5, "npc"),
      just = just,
      gp = vellum::vl_gpar(
        fontsize = fontsize,
        fontface = if (bold) "bold" else font$face %||% "plain",
        col = ink,
        fontfamily = font$family,
        fontweight = if (bold && !is.null(font$weight)) {
          max(font$weight, 700L)
        } else {
          font$weight
        }
      )
    )
  )
  vellum::vl_pop(scene)
}

# The font a table's cells draw in, and the column widths it needs: its
# theme's base text font (`.vtable_full_theme()`: the default theme's, the
# brand's under `options(vellumplot.brand)`, without a theme of its own),
# resolved when the table is drawn, as an unthemed plot's theme is.
# `vtable()` lays the text columns out in the default family; with a theme
# font they are re-measured in it and the page widens or narrows by the
# difference. No theme font: the table as laid out.
.vtable_font <- function(vt, th = .vtable_full_theme(vt)) {
  font <- .text_font_of(th)
  if (is.null(font)) {
    return(list(font = NULL, vt = vt))
  }
  w <- vt@col_widths
  for (c in seq_along(vt@descs)) {
    d <- vt@descs[[c]]
    if (identical(d$kind, "text")) {
      w[c] <- .vtable_col_w(
        d$header,
        d$cells,
        vt@font_size,
        font,
        vt@header,
        vt@cell_pad
      )
    }
  }
  vt@width <- vt@width + (sum(w) - sum(vt@col_widths)) / 25.4
  vt@col_widths <- w
  list(font = font, vt = vt)
}

# `ctx` is the compile context (`.compile_ctx()`, R/context.R), bound for the
# compile (not for sizing the table, which is measured before it) and dropped
# with it. Its overrun collector gathers the rows its sparklines drop (each
# planned on its cell) into one warning, as a composition's does.
.compile_vtable <- function(vt, ctx = .compile_ctx(overrun = .ctx_overrun())) {
  th <- .vtable_full_theme(vt)
  pal <- .vtable_colours(th)
  rv <- .vtable_font(vt, th)
  vt <- rv$vt
  font <- rv$font
  old_ctx <- .ctx_bind(ctx)
  on.exit(.ctx_bind(old_ctx), add = TRUE)
  # the rows its sparklines drop, planned on their cells: one warning
  ok <- FALSE
  on.exit(.overrun_flush(ctx$overrun, ok), add = TRUE)
  # Each sparkline is drawn as its own cell ("cell-<k>", numbered in row-major
  # order), so its panel, axis and frame viewports are unique across the table.
  root <- .scope_root()
  k <- 0L
  scene <- vellum::vl_scene(
    width = vt@width,
    height = vt@height,
    dpi = vt@dpi,
    bg = pal$bg
  )
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      layout = vellum::vl_grid_layout(
        widths = vellum::vl_unit(vt@col_widths, "mm"),
        heights = vellum::vl_unit(vt@row_heights, "mm")
      )
    )
  )
  ncol <- length(vt@descs)
  row0 <- if (vt@header) 1L else 0L
  if (vt@header) {
    for (c in seq_len(ncol)) {
      d <- vt@descs[[c]]
      scene <- .vtable_text(
        scene,
        1L,
        c,
        d$header,
        d$align,
        vt@font_size,
        TRUE,
        font,
        pal$text
      )
    }
    # header underline: a rule spanning all columns at the header row's baseline.
    scene <- vellum::vl_push(
      scene,
      vellum::vl_viewport(row = 1L, col = 1L, colspan = ncol)
    )
    scene <- vellum::vl_draw(
      scene,
      vellum::vl_segments_grob(
        vellum::vl_unit(0, "npc"),
        vellum::vl_unit(0.02, "npc"),
        vellum::vl_unit(1, "npc"),
        vellum::vl_unit(0.02, "npc"),
        gp = vellum::vl_gpar(col = pal$rule, lwd = 1)
      )
    )
    scene <- vellum::vl_pop(scene)
  }
  for (r in seq_len(vt@n)) {
    grow <- r + row0
    for (c in seq_len(ncol)) {
      d <- vt@descs[[c]]
      if (identical(d$kind, "spark") && !is.null(d$cells[[r]])) {
        scene <- vellum::vl_push(
          scene,
          vellum::vl_viewport(row = grow, col = c)
        )
        # inset a little so the sparkline has breathing room from cell edges /
        # the neighbouring rows.
        scene <- vellum::vl_push(
          scene,
          vellum::vl_viewport(
            width = vellum::vl_unit(0.94, "npc"),
            height = vellum::vl_unit(0.78, "npc")
          )
        )
        k <- k + 1L
        cell <- d$cells[[r]]
        # a sparkline without mark colours of its own draws in the table's
        if (!is.null(pal$geom) && !.theme_sets_geom(cell@theme)) {
          cell <- theme(cell, geom = pal$geom)
        }
        # planned on that box, as an inset is
        scene <- .draw_plot(
          scene,
          cell,
          page = c(vt@col_widths[c] * 0.94, vt@row_heights[grow] * 0.78) / 25.4,
          scope = .scope_cell(root, k),
          ctx = ctx,
          box = "table"
        )
        scene <- vellum::vl_pop(scene)
        scene <- vellum::vl_pop(scene)
      } else {
        scene <- .vtable_text(
          scene,
          grow,
          c,
          d$cells[[r]],
          d$align,
          vt@font_size,
          FALSE,
          font,
          pal$text
        )
      }
    }
  }
  scene <- vellum::vl_pop(scene)
  attr(scene, "vellumplot_provenance") <- .provenance_snapshot(ctx)
  # each sparkline's trained-scale summary, for the grammar lint rules
  attr(scene, "vellumplot_lint_cells") <- .lint_cells(ctx)
  ok <- TRUE
  scene
}

S7::method(.as_vellum_scene, VTable) <- function(x, ...) {
  scene <- .compile_vtable(x)
  # As for a composition: cells go through `.draw_plot()`, and a table reports
  # per cell (`vellumplot_lint_cells`). See R/lint.R and vellumplot#147.
  attr(scene, "vellumplot_lint_scales") <- NULL
  scene
}

S7::method(print, VTable) <- function(x, ...) {
  vellum::vl_display(vellum::as_vellum_scene(x))
  invisible(x)
}

# summary() reports a table's shape and how each column draws, as it does for
# a plot (`.print_plotspec()`). Text column widths follow the installed fonts,
# so only the fixed sparkline widths are shown.
S7::method(summary, VTable) <- function(object, ...) {
  nr <- as.integer(object@n)
  nc <- length(object@descs)
  cli::cli_text(
    "{.cls VTable} {.field {nr}}x{.field {nc}} ({nr} row{?s}, {nc} column{?s})"
  )
  cli::cli_text(
    "header: {if (object@header) 'yes' else 'no'}, text {object@font_size} pt"
  )
  if (nc) {
    cli::cli_h3("columns")
    cli::cli_ul(.cli_verbatim(vapply(
      object@descs,
      .vtable_col_summary,
      character(1)
    )))
  }
  if (!is.null(object@theme)) {
    cli::cli_text(
      "theme: {if (.is_theme_tweak(object@theme)) 'theme() changes' else 'set'}"
    )
  }
  invisible(object)
}

# One column of a table's summary: its name and kind, and its alignment (a
# text column) or its sparkline type ("plot" for a cell that is not a
# vsparkline()), width and any cells left blank (a sparkline column).
.vtable_col_summary <- function(desc) {
  if (!identical(desc$kind, "spark")) {
    return(paste0(desc$name, ": text, ", desc$align))
  }
  drawn <- Filter(Negate(is.null), desc$cells)
  # a vsparkline() cell names its type; any other plot a `spark` function
  # returns (other marks, or no layers at all) is reported as a plot
  types <- unique(vapply(
    drawn,
    function(p) {
      if (length(p@layers) && identical(p@layers[[1]]@mark, "sparkline")) {
        p@layers[[1]]@stat_params$type %||% "line"
      } else {
        "plot"
      }
    },
    character(1)
  ))
  blank <- length(desc$cells) - length(drawn)
  paste0(
    desc$name,
    ": sparkline",
    if (length(types)) paste0(" (", paste(types, collapse = ", "), ")"),
    ", ",
    format(desc$width, digits = 3L),
    " mm wide",
    if (blank) paste0(", ", blank, " blank cell", if (blank != 1L) "s")
  )
}
