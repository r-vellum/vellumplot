#' @include classes.R elements.R theme-tree.R
NULL

# A theme is a *complete* element theme: a named list keyed by element slots
# (element_*() objects) plus scalar settings (see theme-tree.R). Presets build a
# complete theme; theme() / set_theme() element-merge a partial onto it. The
# compile pipeline resolves it once (.resolve_theme) before drawing.

# The default (gray) theme. Text sizes below the `text` root are `rel()`
# multiples of `base_size`, so `theme(text = element_text(size = ...))` and a
# preset's `base_size` cascade to every text element; at the default
# `base_size = 11` they resolve to exactly 14/11/9/12/10/9/9/9 pt. Axis/legend
# titles inherit black from the text root; the tick/line/minor elements carry
# their intended values for the drawers.
.theme_gray_complete <- function(
  base_size = .BASE_SIZE,
  base_family = "",
  call = rlang::caller_env()
) {
  .check_base_text(base_size, base_family, call = call)
  b <- .BASE_SIZE
  list(
    text = element_text(
      colour = "black",
      size = base_size,
      family = if (nzchar(base_family)) base_family
    ),
    plot.title = element_text(size = rel(14 / b), colour = "grey10"),
    plot.subtitle = element_text(size = rel(11 / b), colour = "grey30"),
    plot.caption = element_text(size = rel(9 / b), colour = "grey30"),
    plot.tag = element_text(size = rel(12 / b), colour = "grey10"),
    legend.title = element_text(size = rel(10 / b)),
    axis.text = element_text(size = rel(9 / b), colour = "grey20"),
    legend.text = element_text(size = rel(9 / b), colour = "grey20"),
    strip.text = element_text(size = rel(9 / b), colour = "grey10"),
    # (a row strip's text turned a quarter, reading up; `angle = 0` draws
    # it level, `-90` reading down as ggplot2's does)
    strip.text.y = element_text(angle = 90),
    # Lines are black at the root, as in ggplot2, so an `axis.line` the user
    # turns on with a bare `element_line()` is drawn black; the grid is white.
    line = element_line(colour = "black", linewidth = 1),
    panel.grid = element_line(colour = "white"),
    # (half the major grid's width, as in ggplot2, so it follows a thinner
    # or thicker grid)
    panel.grid.minor = element_line(linewidth = rel(0.5)),
    axis.ticks = element_line(colour = "grey20"),
    axis.line = element_blank(),
    rect = element_rect(fill = NA, colour = NA),
    plot.background = element_rect(fill = "white", colour = NA),
    panel.background = element_rect(fill = "grey92", colour = NA),
    # (drawn over the panel's marks; blank but in the themes that frame
    # their panels)
    panel.border = element_blank(),
    strip.background = element_rect(fill = "grey85", colour = NA),
    legend.background = element_blank()
  )
}

# The default theme is the same list every time, so it is built once per
# session (`.theme_cache`, R/theme-tree.R) rather than on every compile.
.theme_default <- function() {
  .theme_cache$default %||% (.theme_cache$default <- .theme_gray_complete())
}

.check_base_text <- function(
  base_size,
  base_family,
  call = rlang::caller_env()
) {
  if (
    !is.numeric(base_size) ||
      length(base_size) != 1L ||
      !is.finite(base_size) ||
      base_size <= 0
  ) {
    cli::cli_abort(
      "{.arg base_size} must be a single positive number (points).",
      call = call
    )
  }
  if (
    !is.character(base_family) ||
      length(base_family) != 1L ||
      is.na(base_family)
  ) {
    cli::cli_abort("{.arg base_family} must be a single string.", call = call)
  }
  invisible()
}

# The resolved-or-default complete theme for a spec. The single theme
# resolver: a spec with no theme of its own gets the automatic default, and one
# holding only deferred `theme()` / `set_theme()` tweaks gets them replayed onto
# that default here, at compile time.
.theme_of <- function(spec) {
  th <- spec@theme
  if (is.null(th)) {
    th <- .theme_auto()
  } else if (.is_theme_tweak(th)) {
    th <- .theme_replay(.theme_auto(), th)
  }
  if (isTRUE(attr(spec, "vp_sparkline"))) {
    th <- .sparkline_axes(th, attr(spec, "vp_sparkline_margin"))
  }
  th
}

# The axis elements a sparkline keeps blank whatever theme it is given, with
# the theme-tree parents that style them.
.SPARKLINE_BLANK <- list(
  axis.text.x = c("axis.text.x", "axis.text"),
  axis.text.y = c("axis.text.y", "axis.text"),
  axis.title.x = c("axis.title.x", "axis.title"),
  axis.title.y = c("axis.title.y", "axis.title"),
  axis.ticks.x = c("axis.ticks.x", "axis.ticks"),
  axis.ticks.y = c("axis.ticks.y", "axis.ticks"),
  axis.ticks.x.bottom = c("axis.ticks.x.bottom", "axis.ticks.x", "axis.ticks"),
  axis.ticks.x.top = c("axis.ticks.x.top", "axis.ticks.x", "axis.ticks"),
  axis.ticks.y.left = c("axis.ticks.y.left", "axis.ticks.y", "axis.ticks"),
  axis.ticks.y.right = c("axis.ticks.y.right", "axis.ticks.y", "axis.ticks"),
  axis.line.x = c("axis.line.x", "axis.line"),
  axis.line.y = c("axis.line.y", "axis.line")
)

# A sparkline's theme `th` with its axes blank: a full theme put on
# a `vsparkline()` (`theme_bw(sp)`) would give its few mm axis rows. Under
# the user's own tweaks, though: an axis element they styled with `theme()`
# (recorded as un-blanked, `.mark_unblank()`) is drawn. The theme's colours,
# grid and background still apply. The sparkline's own `margin` (the room its
# end dots need) stays too, where a full theme's 5.5 pt (about 1.9 mm) margin
# would squeeze the few mm box and clip the dots, unless
# `theme(plot.margin =)` set one (`.mark_settings()`).
.sparkline_axes <- function(th, margin = NULL) {
  styled <- attr(th, "vp_unblank")
  for (leaf in names(.SPARKLINE_BLANK)) {
    if (!any(.SPARKLINE_BLANK[[leaf]] %in% styled)) {
      th[[leaf]] <- element_blank()
    }
  }
  if (!is.null(margin) && !"plot.margin" %in% attr(th, "vp_settings")) {
    th$plot.margin <- margin
  }
  th
}

# Deferred theme tweaks. `theme()` on a plot with no theme of its own
# does not merge onto `.theme_auto()` at call time -- that would freeze the
# brand state (`options(vellumplot.brand)`) of the moment `theme()` ran. It
# stores the tweak instead: an empty theme list whose `vp_tweaks` attribute
# holds each call's arguments in order, which `.theme_of()` replays onto the
# automatic default when the plot compiles. Replaying the calls one by one
# (rather than merging them into one partial theme) keeps the semantics of
# successive calls exactly, e.g. two `rel()` text sizes multiply.
.is_theme_tweak <- function(theme) !is.null(attr(theme, "vp_tweaks"))

# Add one call's arguments to a plot's deferred tweaks (starting them on an
# unthemed plot). `unblank` records the call's drawn elements as `theme()` does
# (`.mark_unblank()`); `set_theme()` does not.
.theme_add_tweak <- function(theme, args, unblank = TRUE) {
  tweaks <- attr(theme, "vp_tweaks")
  structure(
    list(),
    vp_tweaks = c(tweaks, list(list(args = args, unblank = unblank)))
  )
}

# Replay deferred tweaks onto a base theme, call by call.
.theme_replay <- function(base, theme) {
  for (tw in attr(theme, "vp_tweaks")) {
    base <- .merge_theme(base, tw$args)
    if (isTRUE(tw$unblank)) {
      base <- .mark_unblank(base, tw$args)
    }
  }
  base
}

# The default theme for a plot that sets none: the brand theme when
# `options(vellumplot.brand)` asks for one and a brand is found (see
# `theme_brand()`), else the gray default.
.theme_auto <- function() .brand_auto_theme() %||% .theme_default()

# The theme a composition's figure (page background, title bands, collected
# legend chrome) draws with: the composition's own theme when it has one;
# else, when any leaf plot sets a theme, the first leaf's (so composed dark or
# branded plots get a matching page) with the figure-level settings
# (legend placement, spacing, margins) left at their defaults; else the
# automatic default (`.theme_auto()`), the brand when auto-apply is on.
.comp_figure_theme <- function(comp) {
  if (!is.null(comp@theme)) {
    return(comp@theme)
  }
  leaves <- .composition_leaf_plots(comp)
  themed <- vapply(leaves, function(p) !is.null(p@theme), logical(1))
  if (!any(themed)) {
    return(.theme_auto())
  }
  th <- .theme_of(leaves[[1]])
  th[intersect(names(th), .theme_setting_names)] <- NULL
  th
}

# Neon qualitative palette for theme_cyberpunk (bright saturated hues on a dark
# canvas). Ordered so the first few series stay maximally distinct.
.NEON_QUAL <- c(
  "#08F7FE", # cyan
  "#FE53BB", # magenta
  "#F5D300", # yellow
  "#00FF9F", # green
  "#9D72FF", # violet
  "#FF6E27" # orange
)

# Neon sequential ramp (dark base -> cyan -> magenta) for continuous fills.
.NEON_RAMP <- c("#0d0f18", "#08F7FE", "#FE53BB")

# The plot-wide sketch default (a `vellum_sketch` from theme_sketch()), or NULL.
# Rides the theme as a plain key, like `palette`; mark emitters read it as the
# fallback when a layer sets no `sketch =` of its own (see `.mark_sketch`).
.theme_sketch_default <- function(spec) {
  # `.theme_of()` without building the gray default, which has no sketch.
  th <- spec@theme
  s <- (if (is.null(th) || .is_theme_tweak(th)) {
    .theme_replay(.brand_auto_theme() %||% list(), th)
  } else {
    th
  })[["sketch"]]
  if (inherits(s, "vellum_sketch")) s else NULL
}

# A theme-supplied default palette for a colour scale, or NULL: `palette` for a
# discrete scale, `palette.continuous` for continuous/binned. Read from the raw
# theme list (these keys ride the theme but are not drawn elements).
.theme_palette <- function(spec, kind) {
  # `.theme_of()` without building the gray default, which has no palette.
  th <- spec@theme
  if (is.null(th) || .is_theme_tweak(th)) {
    th <- .theme_replay(.brand_auto_theme() %||% list(), th)
  }
  if (identical(kind, "discrete")) {
    th[["palette"]]
  } else {
    th[["palette.continuous"]]
  }
}

# Legacy NA-as-"draw nothing" colour -> element (for set_theme back-compat).
.legacy_rect <- function(col) {
  if (is.na(col)) element_blank() else element_rect(fill = col, colour = NA)
}
.legacy_line <- function(col) {
  if (is.na(col)) element_blank() else element_line(colour = col)
}

#' Plot themes
#'
#' Control the non-data look of a plot. `theme_gray()` is the default (grey panel,
#' white gridlines); `theme_minimal()` drops the panel fill for light gridlines on
#' the page; `theme_bw()` is a white panel with light grey gridlines in a
#' dark grey frame (`theme_light()` and `theme_linedraw()` frame theirs too);
#' `theme_classic()` has axis lines and no gridlines; `theme_void()` strips
#' everything but the marks, legend, and titles, with no plot margin (as in
#' ggplot2); `theme_cyberpunk()` is a dark
#' neon theme (see Details). As in ggplot2 4.0, the legend keys sit on boxes
#' of the panel background (`legend.key` inherits `panel.background`): grey
#' in `theme_gray()`, white in `theme_bw()`, none in `theme_minimal()`;
#' `theme(legend.key = element_blank())` drops them.
#'
#' [theme()] overrides individual elements on top of the current theme using
#' [element_text()] / [element_line()] / [element_rect()] / [element_blank()].
#' `set_theme()` is a small back-compatible shortcut for the most common colours.
#' On a plot with no theme of its own, both apply on top of the default theme
#' chosen when the plot is drawn (the brand theme under
#' `options(vellumplot.brand)`, see [theme_brand()], else `theme_gray()`).
#'
#' @param plot A [PlotSpec], or a [vtable()], which takes its colours and font
#'   from the theme. [theme()] also accepts a `PlotComposition`, setting
#'   the figure-level chrome (title bands, collected legend, panel spacing, tags).
#' @param ... Named theme elements, e.g. `plot.title = element_text(size = 16)`,
#'   `panel.grid.minor = element_blank()`, or settings like `legend.position`,
#'   one of `"right"` (default), `"left"`, `"top"`, `"bottom"`, `"none"`, or
#'   `"inside"`. An inside legend sits over the panels at
#'   `legend.position.inside = c(x, y)` (fractions of the panel area; the older
#'   `legend.position = c(x, y)` works too), its `legend.justification` point
#'   (`c(x, y)` or words such as `c("right", "top")`, defaulting to the
#'   position) on that spot. An inside legend stays inside the panel area (all
#'   the panels of a faceted plot, or of a composition cell): one too large
#'   for it wraps its keys into more columns (legends set side by side with
#'   `legend.box = "horizontal"` wrap into rows), then shrinks its keys to the
#'   height of a label line, and one that still does not fit is left out with
#'   a warning, as a legend beside the panels is; one whose justification
#'   would hang it past an edge moves back inside. Its outer
#'   `legend.margin` may still hang over the edge. A legend placed wholly
#'   outside the panel area (a position below 0 or above 1, or e.g.
#'   `c(1, 0.5)` justified `c(0, 0.5)`) is left where it is. ggplot2 keeps
#'   every legend's own size and place, so there it can run off the panels
#'   or the page.
#'   `"auto"` puts the legend inside the panels at a
#'   spot their marks leave empty: a corner, else the middle of an edge,
#'   else any clear spot, keeping 1 mm clear of the ink; where no spot is
#'   clear it goes on the right. A faceted plot's legend is placed on the
#'   panel area as a whole, so an empty facet slot can take it. ggplot2 has
#'   no `"auto"`; this follows matplotlib's `loc = "best"`. A plot in a
#'   composition has its auto legend on the right; an animation places it
#'   once, from the whole plot, and keeps it there in every frame. Legends
#'   drawn beside each facet panel
#'   (`guide_legend(position = "panel")`) sit on the side `legend.position`
#'   names, justified along the panel edge by `legend.justification` (e.g.
#'   `"top"` aligns a legend right of a panel with the panel's top). With an
#'   inside position they sit inside each panel, and each fits its own
#'   panel as an inside legend fits the panel area; where they are left
#'   out, one warning says so. One placed outside its panel on purpose
#'   keeps its size and place, so it may cover the neighbouring panel.
#'   `panel.border` (an [element_rect()], blank by default) frames each
#'   panel, drawn over its marks; as in ggplot2 4.0 its fill is ignored.
#'   It is clipped to the panel, so half its stroke shows, and a
#'   [clip_to()] or [set_mask()] mask masks it along with the panel
#'   background.
#'   `geom = element_geom(ink, paper, accent)` sets the default colours of
#'   unmapped marks (see [element_geom()]).
#'   Tick labels, axis titles and axis lines have an element per side too:
#'   `axis.text.x.bottom` and `axis.text.x.top`, `axis.text.y.left` and
#'   `axis.text.y.right`, likewise `axis.title.*` and `axis.line.*`, each
#'   inheriting from its axis's (`axis.text.x`, ...), so
#'   `theme(axis.text.x.top = element_text(colour = "red"))` colours only a
#'   secondary x axis's labels.
#'   Axis ticks have an element per side, as in ggplot2: `axis.ticks.x.bottom`
#'   and `axis.ticks.y.left` for the primary axes, `axis.ticks.x.top` and
#'   `axis.ticks.y.right` for a secondary axis (`sec.axis =`), each inheriting
#'   from `axis.ticks.x` or `axis.ticks.y`, so
#'   `theme(axis.ticks.x.top = element_blank())` removes only the ticks of a
#'   secondary x axis. Minor ticks (`guide_axis(minor.ticks = TRUE)`) have
#'   their own elements, `axis.minor.ticks.x.bottom`, `axis.minor.ticks.x.top`,
#'   `axis.minor.ticks.y.left` and `axis.minor.ticks.y.right`, each inheriting
#'   from the tick element of its side.
#'   `axis.ticks.length` sets the length of all ticks (mm, default 1.5); as in
#'   ggplot2, `axis.ticks.length.x` and `axis.ticks.length.y` override it per
#'   axis, and `axis.ticks.length.x.bottom`, `axis.ticks.length.x.top`,
#'   `axis.ticks.length.y.left` and `axis.ticks.length.y.right` per side. Minor
#'   ticks take `axis.minor.ticks.length` (default `rel(0.75)`), with the same
#'   `.x`, `.y` and per-side forms. Each of these takes a length in mm or a
#'   [rel()] of the length it inherits; a relative minor length scales the
#'   major length of its side, so `axis.minor.ticks.length = rel(0.5)` makes
#'   every minor tick half as long as the major ticks beside it. `NULL`
#'   unsets one, so it inherits again. As in ggplot2, ticks point out of the
#'   panel, and a negative length points them into it. The layout makes room
#'   for each side's own length, or for its minor ticks when they are longer
#'   (or for the long ticks of [guide_axis_logticks()]); a side whose ticks
#'   are blank or point inward takes none, and an axis whose labels are blank
#'   keeps the room of its ticks.
#'   Legend geometry is tunable via `legend.key.size` (key/swatch side, mm),
#'   `legend.key.width` and `legend.key.height` (the keys' width and height,
#'   mm, each `legend.key.size` unless set, as in ggplot2; a colour bar set
#'   by them is `legend.key.width` thick and five `legend.key.height`s long
#'   upright, `legend.key.height` thick and five `legend.key.width`s long
#'   lying down, as in ggplot2 4, unless its guide sets `barwidth` or
#'   `barheight`; a bar neither sets is sized to its labels. A small
#'   `legend.key.height` makes an upright bar short, and its labels may then
#'   overlap: give the guide a `barheight`, or fewer breaks),
#'   `legend.key.point.min` (the smallest radius, mm, a point key of a layer
#'   with a constant `size` is drawn at, default 1 -- an unsized point's
#'   radius -- so tiny points keep readable keys; a size legend keeps its
#'   mapped sizes), `legend.spacing` (gap between stacked guides, mm), and `legend.margin`
#'   (inset around the legend block, one or four millimetres, `t, r, b, l`).
#'   `legend.direction` (`"horizontal"` or `"vertical"`) lays every legend out
#'   in that direction, as in ggplot2; `NULL` (the default) follows each
#'   legend's place, horizontal above or below the panels and vertical beside
#'   or inside them. A guide's own `direction =` ([guide_legend()] and the
#'   other legend guides) outranks it. `legend.box` (`"horizontal"` or
#'   `"vertical"`) sets how the legends on one side are arranged: in a row or
#'   in a column. `NULL` (the default) follows the side, as in ggplot2: a row
#'   above or below the panels, a column beside or inside them. A row of
#'   legends beside the panels (or a column above or below them) does not
#'   wrap, and sits as one block justified along its side.
#'   `legend.box.just` places each legend across that arrangement, as
#'   `legend.justification` places the legend (`"top"`, `"bottom"`, `"left"`,
#'   `"right"`, `"center"` or a numeric `c(x, y)`): `"bottom"` aligns the
#'   feet of a row of legends, `"right"` the right edges of a column. `NULL`
#'   (the default) aligns the tops of a row and the left edges of a column.
#'   `panel.spacing` (mm, default 1.6) is the room between facet panels;
#'   as in ggplot2, `panel.spacing.x` sets it between the panel columns and
#'   `panel.spacing.y` between the rows (`NULL`: `panel.spacing`).
#'   Every length among these settings (the margins, spacings, key sizes and
#'   tick lengths) also takes an absolute grid unit, or a sum of them,
#'   converted to mm, so ported ggplot2 code such as `plot.margin =
#'   ggplot2::margin(1, 1, 1, 1, "cm")` or `legend.key.size = grid::unit(1,
#'   "cm")` works; a relative unit (`"npc"`, `"lines"`) has no fixed length
#'   and is refused. A margin side given as `NA` (as `ggplot2::margin_part()`
#'   gives the sides it leaves out) keeps the margin it is laid over.
#'   `strip.clip` sets whether facet strip text is clipped to its strip, as
#'   in ggplot2: `"inherit"` (the default) and `"on"` clip it at the strip's
#'   edge; `"off"` lets it run past the strip (a neighbouring strip drawn
#'   after it still paints over it, as in ggplot2). With clipping on, a plain
#'   label wider than its wrap or column strip wraps to the strip's width,
#'   and the strip grows to fit it (see "Long strip labels" in
#'   [facet_wrap()] for when it cannot); with `"off"` it stays on one line. `labeller = label_wrap_gen()` wraps by
#'   character count instead.
#'   As in ggplot2, `strip.text.x` and `strip.background.x` style the
#'   strips of [facet_wrap()] and the column strips of [facet_grid()], and
#'   `strip.text.y` and `strip.background.y` its row strips, each inheriting
#'   from `strip.text` or `strip.background`. A row strip's text is turned by
#'   `strip.text.y`'s `angle`: 90 by default (reading up), `-90` reading
#'   down as in ggplot2, `0` level, its strip as wide as its widest label;
#'   `strip.text.x`'s `angle` turns the wrap and column strips likewise, the
#'   strip as tall as its tallest turned label (a turned label does not
#'   wrap). A margin set on `strip.text` reaches both unless one sets its
#'   own, and fills the sides one leaves `NA`.
#'   `strip.placement` sets where the top facet strips go when the plot has a
#'   secondary x axis on top, and the right strips of [facet_grid()] when it
#'   has a secondary y axis, as in ggplot2: `"inside"` (the default) puts
#'   them between the axis and the panels, `"outside"` between the axis's
#'   title and its labels.
#'   `plot.title.position` sets what the title and subtitle align with, as in
#'   ggplot2: `"panel"` (the default) spans the panels, so a left-aligned
#'   title starts at the panels' left edge; `"plot"` spans the whole plot,
#'   so it starts at the plot's margin, left of the axis. The tag keeps the
#'   plot's top-left corner either way. `plot.caption.position` does the same
#'   for the caption.
#' @param base_size Base text size in points (default 11). Every text element
#'   is sized relative to it, so `theme_gray(base_size = 14)` scales titles,
#'   axis text, legend text and strips together.
#' @param base_family Base font family for all text; `""` (default) keeps the
#'   system default.
#' @param panel_bg,grid_col,label_col,strip_bg Colours (or `NA` to draw nothing)
#'   for the panel background, gridlines, axis-label/legend text, and facet strip
#'   background.
#' @return The modified [PlotSpec].
#' @examples
#' vplot(mtcars) |> mark_point(x = wt, y = mpg) |> theme_minimal()
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg) |>
#'   theme(panel.grid.minor = element_blank(), legend.position = "none")
#'
#' # a legend tucked into the top-right corner of the panel
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, color = factor(cyl)) |>
#'   theme(legend.position = "inside", legend.justification = c(1, 1))
#' @export
theme_gray <- function(plot, base_size = 11, base_family = "") {
  .check_themeable(plot)
  plot@theme <- .theme_gray_complete(base_size, base_family)
  plot@theme <- .tag_preset(plot@theme, "gray", base_size, base_family)
  plot
}

#' @rdname theme_gray
#' @export
theme_minimal <- function(plot, base_size = 11, base_family = "") {
  .check_themeable(plot)
  plot@theme <- .merge_theme(
    .theme_gray_complete(base_size, base_family),
    list(
      panel.background = element_blank(),
      panel.grid = element_line(colour = "grey92"),
      strip.background = element_blank(),
      axis.text = element_text(colour = "grey30"),
      legend.text = element_text(colour = "grey30"),
      axis.ticks = element_blank()
    )
  )
  plot@theme <- .tag_preset(plot@theme, "minimal", base_size, base_family)
  plot
}

#' @rdname theme_gray
#' @export
theme_bw <- function(plot, base_size = 11, base_family = "") {
  .check_themeable(plot)
  plot@theme <- .merge_theme(
    .theme_gray_complete(base_size, base_family),
    list(
      panel.background = element_rect(fill = "white", colour = NA),
      panel.border = element_rect(colour = "grey20", linewidth = 1),
      panel.grid = element_line(colour = "grey90"),
      strip.background = element_rect(
        fill = "grey85",
        colour = "grey20",
        linewidth = 1
      )
    )
  )
  plot@theme <- .tag_preset(plot@theme, "bw", base_size, base_family)
  plot
}

#' @rdname theme_gray
#' @export
theme_classic <- function(plot, base_size = 11, base_family = "") {
  .check_themeable(plot)
  plot@theme <- .merge_theme(
    .theme_gray_complete(base_size, base_family),
    list(
      panel.background = element_rect(fill = "white", colour = NA),
      panel.grid = element_blank(),
      axis.line = element_line(colour = "black"),
      axis.ticks = element_line(colour = "black"),
      strip.background = element_blank()
    )
  )
  plot@theme <- .tag_preset(plot@theme, "classic", base_size, base_family)
  plot
}

#' @rdname theme_gray
#' @export
theme_void <- function(plot, base_size = 11, base_family = "") {
  .check_themeable(plot)
  plot@theme <- .merge_theme(
    .theme_gray_complete(base_size, base_family),
    list(
      panel.background = element_blank(),
      panel.grid = element_blank(),
      axis.text = element_blank(),
      axis.title = element_blank(),
      axis.ticks = element_blank(),
      axis.line = element_blank(),
      strip.background = element_blank(),
      # no margin, as in ggplot2: a void plot fills its box
      plot.margin = c(0, 0, 0, 0)
    )
  )
  plot@theme <- .tag_preset(plot@theme, "void", base_size, base_family)
  plot
}

#' @rdname theme_gray
#' @export
theme_light <- function(plot, base_size = 11, base_family = "") {
  .check_themeable(plot)
  plot@theme <- .merge_theme(
    .theme_gray_complete(base_size, base_family),
    list(
      panel.background = element_rect(fill = "white", colour = NA),
      panel.border = element_rect(colour = "grey70", linewidth = 1),
      panel.grid = element_line(colour = "grey87"),
      # as ggplot2: half and a quarter of the line width
      panel.grid.major = element_line(linewidth = rel(0.5)),
      panel.grid.minor = element_line(linewidth = rel(0.25)),
      axis.ticks = element_line(colour = "grey70", linewidth = rel(0.5)),
      axis.text = element_text(colour = "grey30"),
      strip.background = element_rect(fill = "grey70", colour = NA)
    )
  )
  plot@theme <- .tag_preset(plot@theme, "light", base_size, base_family)
  plot
}

#' @rdname theme_gray
#' @export
theme_dark <- function(plot, base_size = 11, base_family = "") {
  .check_themeable(plot)
  plot@theme <- .merge_theme(
    .theme_gray_complete(base_size, base_family),
    list(
      panel.background = element_rect(fill = "grey50", colour = NA),
      panel.grid = element_line(colour = "grey42"),
      # as ggplot2: half and a quarter of the line width
      panel.grid.major = element_line(linewidth = rel(0.5)),
      panel.grid.minor = element_line(linewidth = rel(0.25)),
      axis.ticks = element_line(colour = "grey20", linewidth = rel(0.5)),
      strip.background = element_rect(fill = "grey15", colour = NA)
    )
  )
  plot@theme <- .tag_preset(plot@theme, "dark", base_size, base_family)
  plot
}

#' @rdname theme_gray
#' @export
theme_linedraw <- function(plot, base_size = 11, base_family = "") {
  .check_themeable(plot)
  plot@theme <- .merge_theme(
    .theme_gray_complete(base_size, base_family),
    list(
      panel.background = element_rect(fill = "white", colour = NA),
      panel.border = element_rect(colour = "black", linewidth = 1),
      # ggplot2's hairline grid: a tenth of the line width, the minor grid
      # a twentieth
      panel.grid = element_line(colour = "black"),
      panel.grid.major = element_line(linewidth = rel(0.1)),
      panel.grid.minor = element_line(linewidth = rel(0.05)),
      axis.ticks = element_line(colour = "black", linewidth = rel(0.5)),
      axis.text = element_text(colour = "black"),
      strip.background = element_rect(fill = "black", colour = NA)
    )
  )
  plot@theme <- .tag_preset(plot@theme, "linedraw", base_size, base_family)
  plot
}

#' @rdname theme_gray
#' @details
#' `theme_cyberpunk()` sets a dark canvas with dim neon gridlines and a bright
#' neon default palette (both discrete and continuous), in the spirit of
#' [mplcyberpunk](https://github.com/dhaitz/mplcyberpunk). It pairs with the
#' [glow()] layer effect and [vl_linear_gradient()] fills for the full neon look;
#' the palette is only a *default*, so `scale_*` overrides still win. Unmapped
#' marks draw in the light foreground colour (`element_geom(ink = "#c7d0f0")`),
#' with smooths and contours in neon cyan.
#' @export
theme_cyberpunk <- function(plot, base_size = 11, base_family = "") {
  .check_themeable(plot)
  ink <- "#0d0f18" # near-black canvas
  grid <- "#2b3350"
  fg <- "#c7d0f0"
  th <- .merge_theme(
    .theme_gray_complete(base_size, base_family),
    list(
      text = element_text(colour = fg),
      # lines that inherit from `line` (a bare `axis.line = element_line()`)
      # draw in the light foreground, not black on the dark canvas
      line = element_line(colour = fg),
      plot.title = element_text(colour = "#08F7FE"),
      plot.subtitle = element_text(colour = "#8fa0c8"),
      plot.caption = element_text(colour = "#8fa0c8"),
      plot.background = element_rect(fill = ink, colour = NA),
      panel.background = element_rect(fill = ink, colour = NA),
      panel.grid.major = element_line(colour = grid, linewidth = 0.6),
      panel.grid.minor = element_line(colour = "#1c2136", linewidth = 0.4),
      axis.text = element_text(colour = "#8fa0c8"),
      legend.text = element_text(colour = "#8fa0c8"),
      axis.ticks = element_line(colour = grid),
      strip.background = element_rect(fill = "#161b2e", colour = NA),
      strip.text = element_text(colour = fg)
    )
  )
  # Unmapped marks draw in the light foreground (points, lines, text), bars and
  # areas in a mix of it with the canvas, smooths and contours in neon cyan.
  th[["geom"]] <- element_geom(ink = fg, paper = ink, accent = "#08F7FE")
  # Neon palette defaults ride the theme (read by .train_colour when no scale
  # palette is set); they are plain keys, not drawn elements.
  th[["palette"]] <- .NEON_QUAL
  th[["palette.continuous"]] <- .NEON_RAMP
  th <- .tag_preset(th, "cyberpunk", base_size, base_family)
  plot@theme <- th
  plot
}

# Tag a preset's theme with its name and the constructor arguments that
# differ from the defaults. A spec writes both, so the reader rebuilds the same
# theme; a default argument is left out, so the spec of a plain preset names
# only the preset.
.tag_preset <- function(theme, preset, base_size, base_family) {
  attr(theme, "vp_preset") <- preset
  args <- list()
  if (!isTRUE(base_size == 11)) {
    args$base_size <- as.double(base_size)
  }
  if (!identical(base_family, "")) {
    args$base_family <- base_family
  }
  attr(theme, "vp_preset_args") <- if (length(args)) args
  theme
}

#' Hand-drawn plot theme
#'
#' `theme_sketch()` turns a whole plot hand-drawn in one line: it sets a
#' plot-wide [vl_sketch()] default that every geometry mark and theme element
#' inherits (wobbly gridlines, axis lines, ticks, and marks), on a warm
#' paper-toned background. Text is never sketched — pass a handwriting `font` to
#' complete the look.
#'
#' It is a complete theme (like [theme_cyberpunk()]): the sketch it sets is only
#' a *default*, so any mark's `sketch =` argument, any [element_line()] /
#' [element_rect()] `sketch =` slot, or a `scale_*` override still wins. Force an
#' individual element crisp with `sketch = NA`.
#'
#' @param plot A [PlotSpec] or a [vtable()].
#' @param roughness,bowing,fill_style,seed Passed to [vl_sketch()] to build the
#'   plot-wide default (see [vl_sketch()] for the full set of knobs).
#' @param font Font family for all text (text is not sketched; a handwriting font
#'   such as `"Comic Sans MS"` or `"Chilanka"` sells the hand-drawn look).
#'   `NULL` (default) keeps the system default family.
#' @param paper,ink Background and foreground (text/line) colours. Setting
#'   either also makes them the default mark colours ([element_geom()]), so
#'   unmapped marks draw in `ink` and fills mix `ink` with `paper`.
#' @return The modified [PlotSpec].
#' @seealso [vl_sketch()], [theme_gray()], [mark_point()]
#' @examples
#' vplot(mtcars) |>
#'   mark_point(x = wt, y = mpg, color = factor(cyl)) |>
#'   theme_sketch()
#'
#' # tune the wobble; a crosshatch-filled bar layer that stays crisp
#' df <- data.frame(g = c("a", "b", "c"), n = c(3, 5, 2))
#' vplot(df) |>
#'   mark_bar(x = g, y = n, fill = g) |>
#'   theme_sketch(roughness = 1.4, fill_style = "crosshatch", seed = 7)
#' @export
theme_sketch <- function(
  plot,
  roughness = 1,
  bowing = 1,
  fill_style = "hachure",
  seed = 1L,
  font = NULL,
  paper = "#f4ecd8",
  ink = "#2b2b2b"
) {
  .check_themeable(plot)
  sk <- vl_sketch(
    roughness = roughness,
    bowing = bowing,
    fill_style = fill_style,
    seed = seed
  )
  grid <- "#c7b98f" # muted pencil grid on paper
  # Sketch-ify the plot's CURRENT theme rather than resetting to grey. The ruled
  # grid, axis lines and ticks are part of the sketch look, but a self-contained
  # chart (vwaffle/vvenn/vsankey) is deliberately axis-free -- hand-drawing it must
  # not draw a coordinate frame it never had. Gate all of that on whether the base
  # theme actually shows an axis at all (its resolved `axis.text`, which those
  # charts blank): an axis chart gets the full frame; an axis-free one keeps its
  # blanks. The paper/ink palette applies to both.
  base <- .theme_of(plot)
  cache <- new.env(parent = emptyenv())
  has_axes <- !.is_blank(.resolve_slot("axis.text", base, cache))
  frame <- function(el) if (has_axes) el else element_blank()
  th <- .merge_theme(
    base,
    list(
      text = element_text(colour = ink, family = font),
      plot.title = element_text(colour = ink),
      plot.background = element_rect(fill = paper, colour = NA),
      panel.background = element_rect(fill = paper, colour = NA),
      # the ruled grid, axis lines and ticks go hand-drawn -- only on an axis chart.
      panel.grid.major = frame(
        element_line(colour = grid, linewidth = 0.6, sketch = sk)
      ),
      panel.grid.minor = frame(
        element_line(colour = grid, linewidth = 0.4, sketch = sk)
      ),
      axis.line = frame(
        element_line(colour = ink, linewidth = 0.8, sketch = sk)
      ),
      axis.ticks = frame(element_line(colour = ink, sketch = sk)),
      axis.text = frame(element_text(colour = ink)),
      strip.background = element_rect(fill = "#e7dcc0", colour = NA),
      strip.text = element_text(colour = ink)
    )
  )
  # Marks follow a custom paper / ink (`element_geom()`); the default pair keeps
  # them as on any light theme.
  if (!missing(ink) || !missing(paper)) {
    th <- .merge_theme(th, list(geom = element_geom(ink = ink, paper = paper)))
  }
  # The plot-wide mark default rides the theme as a plain key (read by mark
  # emitters + legend keys via `.theme_sketch_default`), like `palette`.
  th[["sketch"]] <- sk
  plot@theme <- th
  plot
}

#' @rdname theme_gray
#' @export
theme <- function(plot, ...) {
  args <- .theme_lengths_to_mm(rlang::list2(...))
  .validate_theme_args(args)
  # A composition carries its own figure-level theme (title bands, collected
  # legend, panel spacing, tags); merge onto its base like a plot's.
  if (S7::S7_inherits(plot, PlotComposition)) {
    plot@theme <- .mark_unblank(
      .merge_theme(plot@theme %||% .theme_auto(), args),
      args
    )
    return(plot)
  }
  .check_themeable(plot, composition = TRUE)
  # An unthemed plot stores the tweak, resolved onto the automatic (brand or
  # gray) default at compile time; a themed one merges now.
  plot@theme <- if (is.null(plot@theme) || .is_theme_tweak(plot@theme)) {
    .theme_add_tweak(plot@theme, args)
  } else {
    .mark_settings(.mark_unblank(.merge_theme(plot@theme, args), args), args)
  }
  plot
}

# The theme constructors take a plot or a table (`vtable()`), which draws
# its colours and font from the theme it carries; `theme()` also takes a
# composition (`composition = TRUE`), which its error then names.
.check_themeable <- function(
  plot,
  composition = FALSE,
  call = rlang::caller_env()
) {
  if (!S7::S7_inherits(plot, PlotSpec) && !S7::S7_inherits(plot, VTable)) {
    msg <- if (composition) {
      "{.arg plot} must be a {.cls PlotSpec} from {.fn vplot}, a table from {.fn vtable} or a composition (such as {.fn hconcat})."
    } else {
      "{.arg plot} must be a {.cls PlotSpec} from {.fn vplot} or a table from {.fn vtable}."
    }
    cli::cli_abort(msg, call = call)
  }
}

# Record the theme settings (`plot.margin`, ...) a `theme()` call set, in the
# theme's `vp_settings` attribute, so a default that would otherwise replace
# them (a sparkline's margin, `.sparkline_axes()`) leaves them be. A complete
# theme put on the plot starts afresh.
.mark_settings <- function(theme, args) {
  set <- intersect(names(args), .theme_setting_names)
  if (length(set)) {
    attr(theme, "vp_settings") <- union(attr(theme, "vp_settings"), set)
  }
  theme
}

#' @rdname theme_gray
#' @export
set_theme <- function(
  plot,
  panel_bg = NULL,
  grid_col = NULL,
  label_col = NULL,
  strip_bg = NULL
) {
  .check_themeable(plot)
  over <- list()
  if (!is.null(panel_bg)) {
    over$panel.background <- .legacy_rect(panel_bg)
  }
  if (!is.null(grid_col)) {
    over$panel.grid <- .legacy_line(grid_col)
  }
  if (!is.null(label_col)) {
    over$axis.text <- element_text(colour = label_col)
    over$legend.text <- element_text(colour = label_col)
  }
  if (!is.null(strip_bg)) {
    over$strip.background <- .legacy_rect(strip_bg)
  }
  plot@theme <- if (is.null(plot@theme) || .is_theme_tweak(plot@theme)) {
    .theme_add_tweak(plot@theme, over, unblank = FALSE)
  } else {
    .merge_theme(plot@theme, over)
  }
  plot
}
