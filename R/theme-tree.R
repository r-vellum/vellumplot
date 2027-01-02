#' @include elements.R
NULL

# The theme element tree -------------------------------------------------------
#
# A theme is a named list keyed by dotted slot names (element values) plus a few
# scalar settings. Slots inherit unset properties from their parent; `text`,
# `line`, `rect` are abstract roots (inheritance origins, never drawn directly).
# `.resolve_theme()` flattens a complete theme into one resolved element per
# *drawn* leaf.

# child slot -> parent slot (roots map to NA).
.ELEMENT_PARENTS <- c(
  text = NA_character_,
  title = "text",
  plot.title = "title",
  plot.subtitle = "title",
  plot.caption = "title",
  plot.tag = "title",
  axis.title = "title",
  axis.title.x = "axis.title",
  axis.title.y = "axis.title",
  axis.title.x.bottom = "axis.title.x",
  axis.title.x.top = "axis.title.x",
  axis.title.y.left = "axis.title.y",
  axis.title.y.right = "axis.title.y",
  legend.title = "title",
  axis.text = "text",
  axis.text.x = "axis.text",
  axis.text.y = "axis.text",
  axis.text.x.bottom = "axis.text.x",
  axis.text.x.top = "axis.text.x",
  axis.text.y.left = "axis.text.y",
  axis.text.y.right = "axis.text.y",
  legend.text = "text",
  strip.text = "text",
  strip.text.x = "strip.text",
  strip.text.y = "strip.text",
  line = NA_character_,
  axis.ticks = "line",
  axis.ticks.x = "axis.ticks",
  axis.ticks.y = "axis.ticks",
  axis.ticks.x.bottom = "axis.ticks.x",
  axis.ticks.x.top = "axis.ticks.x",
  axis.ticks.y.left = "axis.ticks.y",
  axis.ticks.y.right = "axis.ticks.y",
  axis.minor.ticks.x.bottom = "axis.ticks.x.bottom",
  axis.minor.ticks.x.top = "axis.ticks.x.top",
  axis.minor.ticks.y.left = "axis.ticks.y.left",
  axis.minor.ticks.y.right = "axis.ticks.y.right",
  axis.line = "line",
  axis.line.x = "axis.line",
  axis.line.y = "axis.line",
  axis.line.x.bottom = "axis.line.x",
  axis.line.x.top = "axis.line.x",
  axis.line.y.left = "axis.line.y",
  axis.line.y.right = "axis.line.y",
  panel.grid = "line",
  panel.grid.major = "panel.grid",
  panel.grid.major.x = "panel.grid.major",
  panel.grid.major.y = "panel.grid.major",
  panel.grid.minor = "panel.grid",
  panel.grid.minor.x = "panel.grid.minor",
  panel.grid.minor.y = "panel.grid.minor",
  rect = NA_character_,
  plot.background = "rect",
  panel.background = "rect",
  panel.border = "rect",
  legend.background = "rect",
  # legend keys take the panel's background, as in ggplot2 4.0: grey92 keys
  # in theme_gray(), white in theme_bw(), none where the panel has none
  legend.key = "panel.background",
  strip.background = "rect",
  strip.background.x = "strip.background",
  strip.background.y = "strip.background"
)

# The leaves the drawers actually request (the resolver fills these).
.DRAWN_LEAVES <- c(
  "plot.title",
  "plot.subtitle",
  "plot.caption",
  "plot.tag",
  "axis.title.x",
  "axis.title.y",
  "legend.title",
  "axis.text.x",
  "axis.text.y",
  "legend.text",
  "strip.text",
  "strip.text.x",
  "strip.text.y",
  "axis.ticks.x",
  "axis.ticks.y",
  "axis.ticks.x.bottom",
  "axis.ticks.x.top",
  "axis.ticks.y.left",
  "axis.ticks.y.right",
  "axis.minor.ticks.x.bottom",
  "axis.minor.ticks.x.top",
  "axis.minor.ticks.y.left",
  "axis.minor.ticks.y.right",
  "axis.line.x",
  "axis.line.y",
  "axis.title.x.bottom",
  "axis.title.x.top",
  "axis.title.y.left",
  "axis.title.y.right",
  "axis.text.x.bottom",
  "axis.text.x.top",
  "axis.text.y.left",
  "axis.text.y.right",
  "axis.line.x.bottom",
  "axis.line.x.top",
  "axis.line.y.left",
  "axis.line.y.right",
  "panel.grid.major.x",
  "panel.grid.major.y",
  "panel.grid.minor.x",
  "panel.grid.minor.y",
  "plot.background",
  "panel.background",
  "panel.border",
  "legend.background",
  "legend.key",
  "strip.background",
  "strip.background.x",
  "strip.background.y"
)

# The default base text size (points) of the complete themes.
.BASE_SIZE <- 11

# Non-element scalar settings + defaults.
.SETTINGS_DEFAULTS <- list(
  # or "inside" / c(x, y): over the panels; "auto": inside where the marks
  # leave room, else right
  legend.position = "right",
  legend.position.inside = NULL, # c(x, y) panel npc for "inside"
  legend.justification = "center", # anchor point of an inside legend
  # "horizontal" / "vertical": every legend's direction; NULL follows its
  # place (horizontal above or below the panels, else vertical)
  legend.direction = NULL,
  # "horizontal" / "vertical": how the legends of one side stack; NULL
  # follows the side (a row above or below the panels, else a column)
  legend.box = NULL,
  # where each legend sits across that stack, as legend.justification;
  # NULL: top of a row, left of a column
  legend.box.just = NULL,
  legend.key.size = 4, # mm; default legend key / swatch side
  # mm; the keys' width and height, NULL for `legend.key.size`
  legend.key.width = NULL,
  legend.key.height = NULL,
  legend.key.point.min = 1, # mm; smallest point-key radius
  legend.spacing = 3.5, # mm; gap between stacked guides
  legend.margin = c(2, 2, 2, 2), # mm (t, r, b, l) inset around the legend block
  panel.spacing = 1.6, # mm
  # mm between the panel columns and between the rows; NULL is
  # `panel.spacing`
  panel.spacing.x = NULL,
  panel.spacing.y = NULL,
  # mm (t, r, b, l) padding around the plot: ggplot2's 5.5 pt a side
  plot.margin = rep(5.5 * 25.4 / 72.27, 4),
  aspect.ratio = NULL, # carried for coord_fixed
  axis.ticks.length = 1.5, # mm
  # per-side tick lengths (mm, or rel() of the length they inherit); unset
  # ones inherit (`.TICK_LENGTH_PARENTS`)
  axis.ticks.length.x = NULL,
  axis.ticks.length.x.bottom = NULL,
  axis.ticks.length.x.top = NULL,
  axis.ticks.length.y = NULL,
  axis.ticks.length.y.left = NULL,
  axis.ticks.length.y.right = NULL,
  axis.minor.ticks.length = rel(0.75),
  axis.minor.ticks.length.x = NULL,
  axis.minor.ticks.length.x.bottom = NULL,
  axis.minor.ticks.length.x.top = NULL,
  axis.minor.ticks.length.y = NULL,
  axis.minor.ticks.length.y.left = NULL,
  axis.minor.ticks.length.y.right = NULL,
  strip.clip = "inherit", # "on" / "off": clip strip text to its strip
  # "inside" / "outside": the top strips between a secondary x axis and the
  # panels, or outside its labels
  strip.placement = "inside",
  # "panel" / "plot": the title and subtitle, and the caption, span the
  # panel columns or the whole plot
  plot.title.position = "panel",
  plot.caption.position = "panel"
)

# The tick-length settings each length inherits from, in order, as ggplot2's
# element tree: a side's minor length takes the minor chain first, then its
# side's major length, so a `rel()` minor length (the default
# `axis.minor.ticks.length = rel(0.75)`) scales the major length of its side.
.TICK_LENGTH_PARENTS <- list(
  axis.ticks.length = character(),
  axis.ticks.length.x = "axis.ticks.length",
  axis.ticks.length.x.bottom = "axis.ticks.length.x",
  axis.ticks.length.x.top = "axis.ticks.length.x",
  axis.ticks.length.y = "axis.ticks.length",
  axis.ticks.length.y.left = "axis.ticks.length.y",
  axis.ticks.length.y.right = "axis.ticks.length.y",
  axis.minor.ticks.length = character(),
  axis.minor.ticks.length.x = "axis.minor.ticks.length",
  axis.minor.ticks.length.x.bottom = c(
    "axis.minor.ticks.length.x",
    "axis.ticks.length.x.bottom"
  ),
  axis.minor.ticks.length.x.top = c(
    "axis.minor.ticks.length.x",
    "axis.ticks.length.x.top"
  ),
  axis.minor.ticks.length.y = "axis.minor.ticks.length",
  axis.minor.ticks.length.y.left = c(
    "axis.minor.ticks.length.y",
    "axis.ticks.length.y.left"
  ),
  axis.minor.ticks.length.y.right = c(
    "axis.minor.ticks.length.y",
    "axis.ticks.length.y.right"
  )
)

# The tick lengths the drawers read: each side's major and minor length (mm).
.TICK_LENGTH_SIDES <- c(
  "axis.ticks.length.x.bottom",
  "axis.ticks.length.x.top",
  "axis.ticks.length.y.left",
  "axis.ticks.length.y.right",
  "axis.minor.ticks.length.x.bottom",
  "axis.minor.ticks.length.x.top",
  "axis.minor.ticks.length.y.left",
  "axis.minor.ticks.length.y.right"
)

# Resolve tick-length setting `nm` of theme `theme` against its parents: an
# absolute length holds, a `rel()` one multiplies the first absolute length up
# its chain (`.combine_size()`).
.resolve_tick_length <- function(nm, theme) {
  v <- theme[[nm]] %||% .SETTINGS_DEFAULTS[[nm]]
  for (parent in .TICK_LENGTH_PARENTS[[nm]]) {
    pv <- .resolve_tick_length(parent, theme)
    v <- if (is.null(v)) pv else .combine_size(pv, v)
  }
  v
}

# The length a side's ticks are drawn at (mm): `side` is "x.bottom",
# "x.top", "y.left" or "y.right"; `minor` asks for its minor ticks'.
.tick_length <- function(rt, side, minor = FALSE) {
  nm <- paste0(
    if (minor) "axis.minor.ticks.length." else "axis.ticks.length.",
    side
  )
  len <- rt[[nm]]
  if (!is.numeric(len) || .is_rel(len)) {
    cli::cli_abort(
      "The resolved theme has no length for {.field {nm}}.",
      .internal = TRUE
    )
  }
  len
}

# The values `strip.clip` takes (ggplot2's): "inherit" (the default) and "on"
# clip strip text to its strip, "off" lets it overflow.
.STRIP_CLIP <- c("inherit", "on", "off")

# The values `strip.placement` takes (ggplot2's): "inside" (the default)
# puts the top strips between a secondary x axis and the panels, "outside"
# puts them outside the axis's labels.
.STRIP_PLACEMENT <- c("inside", "outside")

# Check a `strip.placement` value (from `theme()` or a spec read back).
.check_strip_placement <- function(val, call = rlang::caller_env()) {
  if (!is.character(val) || length(val) != 1L || !val %in% .STRIP_PLACEMENT) {
    cli::cli_abort(
      "{.field strip.placement} must be one of {.or {.val {(.STRIP_PLACEMENT)}}}.",
      call = call
    )
  }
  invisible(val)
}

# The values `plot.title.position` and `plot.caption.position` take
# (ggplot2's): "panel" (the default) aligns the bands with the panels,
# "plot" with the whole plot.
.BAND_POSITION <- c("panel", "plot")

# Check a `plot.title.position` or `plot.caption.position` value (from
# `theme()` or a spec read back).
.check_band_position <- function(val, nm, call = rlang::caller_env()) {
  if (!is.character(val) || length(val) != 1L || !val %in% .BAND_POSITION) {
    cli::cli_abort(
      "{.field {nm}} must be one of {.or {.val {(.BAND_POSITION)}}}.",
      call = call
    )
  }
  invisible(val)
}

# Check a `strip.clip` value (from `theme()` or a spec read back).
.check_strip_clip <- function(val, call = rlang::caller_env()) {
  if (!is.character(val) || length(val) != 1L || !val %in% .STRIP_CLIP) {
    cli::cli_abort(
      "{.field strip.clip} must be one of {.or {.val {(.STRIP_CLIP)}}}.",
      call = call
    )
  }
  invisible(val)
}

.theme_setting_names <- names(.SETTINGS_DEFAULTS)

# The root (text/line/rect) a slot descends from.
.slot_root <- function(slot) {
  if (!slot %in% names(.ELEMENT_PARENTS)) {
    cli::cli_abort("Unknown theme element {.val {slot}}.", .internal = TRUE)
  }
  while (!is.na(.ELEMENT_PARENTS[[slot]])) {
    slot <- .ELEMENT_PARENTS[[slot]]
  }
  slot
}

# An empty element of a slot's class (all properties NULL).
.empty_element <- function(slot) {
  root <- .slot_root(slot)
  switch(
    root,
    text = .element_text(),
    line = .element_line(),
    rect = .element_rect(),
    cli::cli_abort(
      "Theme element {.val {slot}} has no element class.",
      .internal = TRUE
    )
  )
}

# Does a value have the element class a slot expects (or is it blank)?
.slot_accepts <- function(slot, value) {
  if (.is_blank(value)) {
    return(TRUE)
  }
  root <- .slot_root(slot)
  cls <- switch(
    root,
    text = .element_text,
    line = .element_line,
    rect = .element_rect,
    cli::cli_abort(
      "Theme element {.val {slot}} has no element class.",
      .internal = TRUE
    )
  )
  S7::S7_inherits(value, cls)
}

# Resolve one slot against a complete theme, memoised in `cache` (an env).
.resolve_slot <- function(slot, theme, cache) {
  if (!is.null(cache[[slot]])) {
    return(cache[[slot]])
  }
  el <- theme[[slot]]
  parent <- .ELEMENT_PARENTS[[slot]]
  resolved <- if (is.na(parent)) {
    # root: a complete theme defines it; fall back to an empty element. A
    # root text size left relative has no parent to scale; read it against
    # the default base size so drawers always get points.
    root <- if (.is_blank(el)) el else (el %||% .empty_element(slot))
    if (S7::S7_inherits(root, .element_text) && .is_rel(root@size)) {
      root@size <- .combine_size(.BASE_SIZE, root@size)
    } else if (.has_rel_linewidth(root)) {
      root@linewidth <- .combine_size(.LINEWIDTH_UNSET, root@linewidth)
    }
    root
  } else {
    presolved <- .resolve_slot(parent, theme, cache)
    if (.is_blank(el)) {
      element_blank()
    } else if (.is_blank(presolved)) {
      # A blank parent blanks its children, except an element the user set
      # with theme(): as in ggplot2 (where theme() elements have
      # `inherit.blank = FALSE`), `theme_void() |> theme(axis.text.x =
      # element_text())` draws the x axis text. It inherits its unset
      # properties from the nearest ancestor that is not blank.
      if (!is.null(el) && slot %in% attr(theme, "vp_unblank")) {
        .inherit_element(.nearest_unblank(parent, theme, cache, slot), el)
      } else {
        element_blank()
      }
    } else if (is.null(el)) {
      presolved
    } else {
      .inherit_element(presolved, el)
    }
  }
  cache[[slot]] <- resolved
  resolved
}

# The resolved element of the nearest ancestor of `parent` (itself included)
# that is not blank, or an empty element of `slot`'s class when the whole chain
# is blank.
.nearest_unblank <- function(parent, theme, cache, slot) {
  while (!is.na(parent)) {
    r <- .resolve_slot(parent, theme, cache)
    if (!.is_blank(r)) {
      return(r)
    }
    parent <- .ELEMENT_PARENTS[[parent]]
  }
  root <- .empty_element(slot)
  if (S7::S7_inherits(root, .element_text)) {
    root@size <- .BASE_SIZE
  }
  root
}

# Record the element slots a theme() call set to a drawn (non-blank) element,
# so they are drawn even under a blank parent (see `.resolve_slot()`). A slot
# set blank again is dropped from the record.
.mark_unblank <- function(theme, args) {
  els <- names(args)[!names(args) %in% .theme_setting_names]
  blank <- vapply(args[els], .is_blank, logical(1))
  attr(theme, "vp_unblank") <- setdiff(
    union(attr(theme, "vp_unblank"), els[!blank]),
    els[blank]
  )
  theme
}

# Flatten a complete theme into a resolved element per drawn leaf, plus the
# scalar settings (filled from defaults). A plot with no theme of its own (a
# NULL `@theme`) resolves the default theme, as a render does (`.theme_of()`):
# resolving NULL left every element's size NULL, and a layout built from it
# measured text at no size at all. Deferred `theme()` tweaks
# replay onto that default too.
.resolve_theme <- function(theme) {
  if (is.null(theme) || .is_theme_tweak(theme)) {
    theme <- .theme_replay(.theme_auto(), theme)
  }
  # A compile resolves the same theme several times (the plan, the guides,
  # the date-break fit, the figure of a composition), and the next compile
  # usually the same theme again: the resolved theme is a function of the
  # theme alone, so the last few are kept, keyed by the theme itself.
  # (`identical()` returns at once for the same object.)
  for (e in .theme_cache$resolved) {
    if (identical(e$theme, theme)) {
      return(e$resolved)
    }
  }
  out <- .resolve_theme_new(theme)
  .theme_cache$resolved <- c(
    list(list(theme = theme, resolved = out)),
    utils::head(.theme_cache$resolved, .THEME_CACHE_N - 1L)
  )
  out
}

# Resolved themes kept by `.resolve_theme()`, and the default theme
# (`.theme_default()`): package-level caches of pure functions of their key.
.theme_cache <- new.env(parent = emptyenv())
.THEME_CACHE_N <- 8L

.resolve_theme_new <- function(theme) {
  cache <- new.env(parent = emptyenv())
  out <- list()
  for (slot in .DRAWN_LEAVES) {
    out[[slot]] <- .resolve_slot(slot, theme, cache)
  }
  # A text margin is the element's own, not one set on a parent element:
  # this matches ggplot2's complete themes, where each element that takes a
  # margin sets its own. Unset, it is the default room (`.TEXT_MARGINS`),
  # and so is each side it leaves NA (`ggplot2::margin_part()`) that no
  # earlier margin on the element filled (`.merge_theme()`).
  # The strips of each direction take their own margin, else the one set
  # on `strip.text`, as ggplot2's complete themes set only `strip.text`'s;
  # an NA side fills from `strip.text`'s.
  own_margin <- function(slot) {
    own <- theme[[slot]]
    if (S7::S7_inherits(own, .element_text)) own@margin
  }
  for (slot in c(names(.TEXT_MARGINS), names(.TEXT_MARGIN_FROM))) {
    el <- out[[slot]]
    if (!S7::S7_inherits(el, .element_text)) {
      next
    }
    from <- .TEXT_MARGIN_FROM[slot]
    from <- if (is.na(from)) slot else from[[1]]
    m <- own_margin(slot)
    # (a strip's unset margin, or each side it leaves NA, is its parent's
    # resolved margin, settled earlier in this loop)
    parent <- if (from != slot) out[[from]]
    def <- if (S7::S7_inherits(parent, .element_text)) {
      parent@margin
    } else {
      .TEXT_MARGINS[[from]]
    }
    if (!is.null(m)) {
      m[is.na(m)] <- def[is.na(m)]
    }
    el@margin <- m %||% def
    out[[slot]] <- el
  }
  out <- .resolve_axis_sides(out, theme)
  for (nm in .theme_setting_names) {
    out[[nm]] <- theme[[nm]] %||% .SETTINGS_DEFAULTS[[nm]]
  }
  for (nm in .TICK_LENGTH_SIDES) {
    out[[nm]] <- .resolve_tick_length(nm, theme)
  }
  for (nm in c("panel.spacing.x", "panel.spacing.y")) {
    out[[nm]] <- out[[nm]] %||% out[["panel.spacing"]]
  }
  out
}

# The axis elements of each side (ggplot2's `axis.text.x.top`,
# `axis.title.y.right`, `axis.line.x.bottom`, ...): the side, the element
# it inherits from and the direction its margins mirror in (NA for the
# primary sides, which face the panel as their parent does).
.AXIS_SIDES <- data.frame(
  leaf = c(
    "axis.text.x.bottom",
    "axis.text.x.top",
    "axis.text.y.left",
    "axis.text.y.right",
    "axis.title.x.bottom",
    "axis.title.x.top",
    "axis.title.y.left",
    "axis.title.y.right",
    "axis.line.x.bottom",
    "axis.line.x.top",
    "axis.line.y.left",
    "axis.line.y.right"
  ),
  parent = rep(
    c(
      "axis.text.x",
      "axis.text.x",
      "axis.text.y",
      "axis.text.y",
      "axis.title.x",
      "axis.title.x",
      "axis.title.y",
      "axis.title.y",
      "axis.line.x",
      "axis.line.x",
      "axis.line.y",
      "axis.line.y"
    )
  ),
  mirror = rep(c(NA, "v", NA, "h"), 3)
)

# Resolved theme `out` (of the complete theme `theme`) with its axis
# elements per side settled. A side's text margin is its own, else its
# parent's resolved margin, mirrored for a secondary side so that it faces
# the panel: the top x labels take the bottom ones' top margin below them.
# The primary sides then stand for their parents (`axis.text.x`,
# `axis.title.y`, `axis.line.x`, ...), which is what the layout and the
# drawers read for the primary axes: `theme(axis.text.x.bottom =)` styles
# the bottom labels alone, `theme(axis.text.x =)` both.
.resolve_axis_sides <- function(out, theme) {
  for (i in seq_len(nrow(.AXIS_SIDES))) {
    leaf <- .AXIS_SIDES$leaf[i]
    el <- out[[leaf]]
    if (!S7::S7_inherits(el, .element_text)) {
      next
    }
    pname <- .AXIS_SIDES$parent[i]
    parent <- out[[pname]]
    # (a blank parent has no margin: the side takes its default, the
    # parent's default margin, `.TEXT_MARGINS`)
    if (!S7::S7_inherits(parent, .element_text)) {
      parent <- .element_text(margin = .TEXT_MARGINS[[pname]])
    }
    from <- parent@margin
    mirror <- .AXIS_SIDES$mirror[i]
    if (!is.na(mirror) && !is.null(from)) {
      from <- .mirror_margin(parent, mirror)@margin
    }
    own <- theme[[leaf]]
    m <- if (S7::S7_inherits(own, .element_text)) own@margin
    if (!is.null(m) && !is.null(from)) {
      m[is.na(m)] <- from[is.na(m)]
    }
    el@margin <- m %||% from
    out[[leaf]] <- el
  }
  primary <- is.na(.AXIS_SIDES$mirror)
  for (i in which(primary)) {
    out[[.AXIS_SIDES$parent[i]]] <- out[[.AXIS_SIDES$leaf[i]]]
  }
  out
}

# Merge a partial theme onto a complete base (ggplot2 element-wise semantics):
# a blank replaces; an element of the same class merges onto the base element;
# a scalar or a slot absent from the base replaces.
.merge_theme <- function(base, partial) {
  for (nm in names(partial)) {
    val <- partial[[nm]]
    if (nm %in% .theme_setting_names) {
      base[[nm]] <- .inherit_na_sides(nm, val, base[[nm]])
    } else if (.is_blank(val) || is.null(base[[nm]]) || .is_blank(base[[nm]])) {
      base[[nm]] <- val
    } else {
      merged <- .merge_element(base[[nm]], val)
      # A `rel()` size laid over an absolute one scales it (so
      # `theme(text = element_text(size = rel(2)))` doubles the base size);
      # over a relative or unset size it replaces, and is resolved against
      # the parent element later, as in ggplot2.
      if (
        S7::S7_inherits(val, .element_text) &&
          .is_rel(val@size) &&
          is.numeric(base[[nm]]@size) &&
          !.is_rel(base[[nm]]@size)
      ) {
        merged@size <- .combine_size(base[[nm]]@size, val@size)
      }
      # likewise a `rel()` line width over an absolute one
      if (
        .has_rel_linewidth(val) &&
          is.numeric(base[[nm]]@linewidth) &&
          !.is_rel(base[[nm]]@linewidth)
      ) {
        merged@linewidth <- .combine_size(base[[nm]]@linewidth, val@linewidth)
      }
      # a text margin with NA sides (`ggplot2::margin_part()`) keeps the
      # margin it is laid over on those sides, as `plot.margin` does
      # (`.inherit_na_sides()`); sides still NA take the element's default
      # when the theme resolves
      if (
        S7::S7_inherits(val, .element_text) &&
          anyNA(val@margin) &&
          !is.null(base[[nm]]@margin)
      ) {
        old <- rep_len(base[[nm]]@margin, 4L)
        m <- rep_len(val@margin, 4L)
        m[is.na(m)] <- old[is.na(m)]
        merged@margin <- m
      }
      base[[nm]] <- merged
    }
  }
  base
}

# A margin setting (`plot.margin`, `legend.margin`) with some sides NA, as
# `ggplot2::margin_part()` gives it: those sides keep the margin it is laid
# over (or the default), as in ggplot2. Any other value replaces it.
.inherit_na_sides <- function(nm, val, old) {
  if (
    !nm %in% c("plot.margin", "legend.margin") ||
      !is.numeric(val) ||
      !anyNA(val)
  ) {
    return(val)
  }
  old <- rep_len(old %||% .SETTINGS_DEFAULTS[[nm]], 4L)
  val <- rep_len(val, 4L)
  val[is.na(val)] <- old[is.na(val)]
  val
}

# The theme settings that are lengths in millimetres.
.THEME_LENGTHS <- c(
  names(.TICK_LENGTH_PARENTS),
  "legend.key.size",
  "legend.key.width",
  "legend.key.height",
  "legend.key.point.min",
  "legend.spacing",
  "legend.margin",
  "panel.spacing",
  "panel.spacing.x",
  "panel.spacing.y",
  "plot.margin"
)

# theme()'s arguments with every length given as an absolute grid unit (or a
# `ggplot2::margin()` or `ggplot2::margin_part()`, which are ones, or a sum
# of them) converted to millimetres, as ported ggplot2 code passes them. A
# relative unit (`npc`, `lines`) has no fixed length and is refused.
.theme_lengths_to_mm <- function(args, call = rlang::caller_env()) {
  for (nm in intersect(names(args), .THEME_LENGTHS)) {
    if (inherits(args[[nm]], "unit")) {
      args[[nm]] <- .unit_to_mm(args[[nm]], call, arg = nm)
    }
  }
  args
}

# Validate the named arguments to theme(): each must be a known element slot
# (with a matching element/blank value) or a known scalar setting.
.validate_theme_args <- function(args, call = rlang::caller_env()) {
  nms <- names(args)
  if (is.null(nms) || any(!nzchar(nms))) {
    cli::cli_abort("All arguments to {.fn theme} must be named.", call = call)
  }
  known_slots <- names(.ELEMENT_PARENTS)
  for (nm in nms) {
    if (nm %in% .theme_setting_names) {
      if (nm == "legend.position") {
        ok <- c("right", "left", "top", "bottom", "none", "inside", "auto")
        val <- args[[nm]]
        if (
          !.is_npc_pair(val) &&
            (!is.character(val) || length(val) != 1L || !val %in% ok)
        ) {
          cli::cli_abort(
            "{.field legend.position} must be one of {.val {ok}}, or a numeric
            {.code c(x, y)} inside the panel (0-1).",
            call = call
          )
        }
      } else if (nm %in% c("legend.direction", "legend.box")) {
        if (!is.null(args[[nm]])) {
          .check_legend_choice(args[[nm]], nm, call)
        }
      } else if (nm == "legend.box.just") {
        if (!is.null(args[[nm]]) && is.null(.legend_just(args[[nm]]))) {
          cli::cli_abort(
            "{.field legend.box.just} must be a numeric {.code c(x, y)}
            (0-1), or {.val center}, {.val left}, {.val right}, {.val top},
            {.val bottom} (or a pair such as {.code c(\"left\", \"top\")}).",
            call = call
          )
        }
      } else if (nm == "strip.clip") {
        .check_strip_clip(args[[nm]], call = call)
      } else if (nm == "strip.placement") {
        .check_strip_placement(args[[nm]], call = call)
      } else if (nm %in% c("plot.title.position", "plot.caption.position")) {
        .check_band_position(args[[nm]], nm, call = call)
      } else if (nm == "legend.position.inside") {
        if (!is.null(args[[nm]]) && !.is_npc_pair(args[[nm]])) {
          cli::cli_abort(
            "{.field legend.position.inside} must be a numeric {.code c(x, y)} (0-1).",
            call = call
          )
        }
      } else if (nm == "legend.justification") {
        if (is.null(.legend_just(args[[nm]]))) {
          cli::cli_abort(
            "{.field legend.justification} must be a numeric {.code c(x, y)}
            (0-1), or {.val center}, {.val left}, {.val right}, {.val top},
            {.val bottom} (or a pair such as {.code c(\"right\", \"top\")}).",
            call = call
          )
        }
      } else if (
        nm %in% setdiff(names(.TICK_LENGTH_PARENTS), "axis.ticks.length")
      ) {
        # a length below the root may be relative to the one it inherits;
        # NULL unsets it, so it inherits again. A negative length points the
        # ticks into the panel, as in ggplot2.
        # (a grid unit is in mm by now, `.theme_lengths_to_mm()`)
        val <- args[[nm]]
        if (
          !is.null(val) &&
            !.is_rel(val) &&
            (!is.numeric(val) || length(val) != 1L || !is.finite(val))
        ) {
          cli::cli_abort(
            "{.field {nm}} must be a single number of mm or a {.fn rel}.",
            call = call
          )
        }
      } else if (nm == "axis.ticks.length") {
        # (negative: the ticks point into the panel, as in ggplot2)
        val <- args[[nm]]
        if (
          !is.numeric(val) ||
            .is_rel(val) ||
            length(val) != 1L ||
            !is.finite(val)
        ) {
          cli::cli_abort(
            "{.field {nm}} must be a single number (mm).",
            call = call
          )
        }
      } else if (
        nm %in%
          c(
            "legend.key.size",
            "legend.key.width",
            "legend.key.height",
            "legend.key.point.min",
            "legend.spacing",
            "panel.spacing",
            "panel.spacing.x",
            "panel.spacing.y"
          )
      ) {
        val <- args[[nm]]
        # (NULL unsets a per-direction spacing, which then takes
        # `panel.spacing`, and a key width or height, which then takes
        # `legend.key.size`)
        if (
          is.null(val) &&
            nm %in%
              c(
                "panel.spacing.x",
                "panel.spacing.y",
                "legend.key.width",
                "legend.key.height"
              )
        ) {
          next
        }
        if (
          !is.numeric(val) ||
            .is_rel(val) ||
            length(val) != 1L ||
            !is.finite(val) ||
            val < 0
        ) {
          cli::cli_abort(
            "{.field {nm}} must be a single non-negative number (mm).",
            call = call
          )
        }
      } else if (nm %in% c("legend.margin", "plot.margin")) {
        val <- args[[nm]]
        # (an NA side keeps the margin it is laid over, `.inherit_na_sides()`)
        set <- val[!is.na(val)]
        if (
          !is.numeric(val) ||
            !length(val) %in% c(1L, 4L) ||
            any(!is.finite(set)) ||
            any(set < 0)
        ) {
          cli::cli_abort(
            "{.field {nm}} must be 1 or 4 non-negative numbers (mm), NA for a side that keeps its margin.",
            call = call
          )
        }
      } else if (nm == "aspect.ratio") {
        val <- args[[nm]]
        if (
          !is.null(val) &&
            (!is.numeric(val) ||
              length(val) != 1L ||
              !is.finite(val) ||
              val <= 0)
        ) {
          cli::cli_abort(
            "{.field aspect.ratio} must be {.code NULL} or a single positive number.",
            call = call
          )
        }
      }
      next
    }
    if (identical(nm, "geom")) {
      if (!S7::S7_inherits(args[[nm]], .element_geom)) {
        cli::cli_abort(
          "{.field geom} must be an {.fn element_geom}.",
          call = call
        )
      }
      next
    }
    if (!nm %in% known_slots) {
      cli::cli_abort(
        "Unknown theme element {.field {nm}}.",
        call = call
      )
    }
    if (!.slot_accepts(nm, args[[nm]])) {
      want <- paste0("element_", .slot_root(nm))
      cli::cli_abort(
        "{.field {nm}} must be an {.fn {want}} or {.fn element_blank}.",
        call = call
      )
    }
  }
  invisible(args)
}

# A `legend.direction` (or `legend.box`): "horizontal" or "vertical".
.check_legend_choice <- function(val, nm, call) {
  ok <- c("horizontal", "vertical")
  if (!.is_string(val) || !val %in% ok) {
    cli::cli_abort(
      "{.field {nm}} must be {.or {.val {ok}}}, or {.code NULL}.",
      call = call
    )
  }
  invisible(val)
}

# A numeric c(x, y) pair of finite panel fractions.
.is_npc_pair <- function(x) {
  is.numeric(x) && length(x) == 2L && all(is.finite(x))
}

# A legend.justification value as numeric c(x, y), or NULL when it is not
# one. Words name a side ("left" = c(0, 0.5)); two words name a corner
# (c("right", "top") = c(1, 1)).
.legend_just <- function(x) {
  if (.is_npc_pair(x)) {
    return(as.numeric(x))
  }
  if (!is.character(x) || !length(x) %in% 1:2 || anyNA(x)) {
    return(NULL)
  }
  h <- c(left = 0, center = 0.5, centre = 0.5, right = 1)
  v <- c(bottom = 0, center = 0.5, centre = 0.5, top = 1)
  if (length(x) == 1L) {
    out <- switch(
      x,
      center = ,
      centre = c(0.5, 0.5),
      left = c(0, 0.5),
      right = c(1, 0.5),
      top = c(0.5, 1),
      bottom = c(0.5, 0)
    )
    return(out)
  }
  if (!x[1] %in% names(h) || !x[2] %in% names(v)) {
    return(NULL)
  }
  unname(c(h[[x[1]]], v[[x[2]]]))
}

# Where an inside legend sits, from the resolved theme: list(pos, just), both
# numeric c(x, y) in panel fractions, or NULL when the legend is outside the
# panels (or off). `legend.position = c(x, y)` (the old ggplot2 form) places
# it there; "inside" uses `legend.position.inside`, else the justification.
# The justification defaults to the position, so c(1, 1) is the top-right
# corner with the legend inside it. `force = TRUE` answers for a legend that
# asked to be inside itself (`guide_legend(position = "inside")`) whatever the
# theme's position: `legend.position.inside`, else the justification.
.legend_inside <- function(rt, force = FALSE) {
  pos <- rt[["legend.position"]]
  just <- rt[["legend.justification"]]
  explicit_just <- !identical(just, "center")
  just <- .legend_just(just) %||% c(0.5, 0.5)
  at <- if (.is_npc_pair(pos)) {
    as.numeric(pos)
  } else if (identical(pos, "inside") || force) {
    rt[["legend.position.inside"]] %||% just
  } else {
    return(NULL)
  }
  list(pos = at, just = if (explicit_just) just else at)
}

# --- default mark colours: theme(geom = element_geom()) ---------------------
#
# A mark whose colour or fill is neither mapped nor set falls back to a
# built-in light-theme literal ("black" points, "grey35" bars, "white" box
# plot fills, "#3366CC" smooths). `.geom_paint()` turns that literal into the
# theme's version of it, as ggplot2's `from_theme()` defaults do: "black" is
# `ink`, "white" is `paper`, "greyNN" is `col_mix(ink, paper, NN / 100)` (so
# "grey35" is ggplot2's bar fill `col_mix(ink, paper, 0.35)`), and the smooth /
# contour blues are `accent`. The theme's resolved geom rides the plot
# context's paint (`.ctx_paint()`, R/context.R) for the duration of a plot's
# draw; it is NULL when the theme sets nothing, and then every literal is
# returned unchanged.

# The light-theme defaults that stand for `accent` (smooth, contour).
.GEOM_ACCENT_LITERALS <- c("#3366cc", "#3366bb")

# The properties a theme's `geom` element sets (a named list), or NULL when it
# sets none.
.theme_geom <- function(theme) {
  g <- theme[["geom"]]
  if (is.null(g) || !S7::S7_inherits(g, .element_geom)) {
    return(NULL)
  }
  p <- S7::props(g)
  p <- p[!vapply(p, is.null, logical(1))]
  if (length(p)) p
}

# A theme's base `text` font, for the mark-label drawers: the
# family, face and weight of its root `text` element, keeping only what
# differs from the default family in the plain face, so a default-font plot's
# labels draw (and measure) as they would with no theme font. The plot
# context's paint carries it (`.ctx_paint()`), with the theme's default mark
# colours and the colour the marks are drawn over (see `.geom_paint_visible()`).
.text_font_of <- function(theme) {
  el <- theme[["text"]]
  if (!S7::S7_inherits(el, .element_text)) {
    return(NULL)
  }
  font <- list(
    family = if (nzchar(el@family %||% "")) el@family,
    face = if (!identical(el@face %||% "plain", "plain")) el@face,
    weight = el@weight
  )
  font <- font[!vapply(font, is.null, logical(1))]
  if (length(font)) font
}

# The colour a theme draws its marks over: the panel background's fill, else
# (a blank panel) the plot background's, else NULL.
.theme_ground <- function(theme) {
  rt <- .resolve_theme(theme)
  for (slot in c("panel.background", "plot.background")) {
    el <- rt[[slot]]
    if (is.null(el) || .is_blank(el)) {
      next
    }
    f <- el@fill
    if (is.character(f) && length(f) == 1L && !is.na(f)) {
      return(f)
    }
    return(NULL)
  }
  NULL
}

# WCAG contrast ratio of two colours (1 = the same luminance, 21 = black on
# white).
.contrast_ratio <- function(a, b) {
  lum <- function(col) {
    v <- grDevices::col2rgb(col)[, 1] / 255
    v <- ifelse(v <= 0.03928, v / 12.92, ((v + 0.055) / 1.055)^2.4)
    sum(c(0.2126, 0.7152, 0.0722) * v)
  }
  l <- sort(c(lum(a), lum(b)), decreasing = TRUE)
  (l[1] + 0.05) / (l[2] + 0.05)
}

# Below this contrast with the panel a default mark fill counts as lost in it.
.GROUND_MIN_CONTRAST <- 1.5

# `.geom_paint()` for a default fill that must stay visible on the panel. A few
# marks fall back to ggplot2's mid grey, `col_mix(ink, paper, 0.5)`, which is
# exactly `theme_dark()`'s grey50 panel, since that theme keeps the black ink
# and white paper. When the theme's version of `default` is that close to the
# colour the marks sit on, use the area fill `col_mix(ink, paper, 0.2)` instead
# ("grey20" on a light-ink theme). An `element_geom(fill = )` override is used
# as given, and a light theme, whose panel is far from the grey, keeps
# `default`. ggplot2 draws its grey either way.
.geom_paint_visible <- function(default, role = "fill") {
  p <- .geom_paint(default, role)
  paint <- .ctx_plot()$paint
  ground <- paint$ground
  over <- switch(role, fill = paint$geom$fill, paint$geom$colour)
  if (
    is.null(ground) ||
      !is.null(over) ||
      !is.character(p) ||
      length(p) != 1L ||
      is.na(p)
  ) {
    return(p)
  }
  ok <- tryCatch(
    .contrast_ratio(p, ground) >= .GROUND_MIN_CONTRAST,
    error = function(e) TRUE
  )
  if (ok) p else .geom_paint("grey20", role)
}

# The theme's version of a built-in default colour `default`, for a stroke
# (`role = "colour"`) or a fill (`role = "fill"`). An `element_geom(colour = ,
# fill = )` override wins for its role; otherwise the literal is mapped onto
# ink / paper / accent. A colour that is not one of the mapped literals (or no
# theme geom at all) comes back as is.
#
# Two more roles serve drawn chrome that is not a data mark:
# `"neutral"` maps the literal onto ink / paper but ignores the colour / fill
# overrides (legend NA swatches, borders between hierarchy cells, leader
# lines, labels on the background), and `"accent"` is the theme's accent
# whatever the literal (a sparkline's highlight dots), else the literal.
.geom_paint <- function(default, role = "colour") {
  g <- .ctx_plot()$paint$geom
  if (
    is.null(g) ||
      !is.character(default) ||
      length(default) != 1L ||
      is.na(default)
  ) {
    return(default)
  }
  if (identical(role, "accent")) {
    return(g$accent %||% default)
  }
  over <- switch(role, fill = g$fill, neutral = NULL, g$colour)
  if (!is.null(over)) {
    return(over)
  }
  key <- tolower(default)
  if (key %in% .GEOM_ACCENT_LITERALS) {
    return(g$accent %||% default)
  }
  if (is.null(g$ink) && is.null(g$paper)) {
    return(default)
  }
  amount <- if (identical(key, "black")) {
    0
  } else if (identical(key, "white")) {
    1
  } else {
    m <- regmatches(key, regexec("^gr[ae]y([0-9]{1,3})$", key))[[1]]
    if (length(m) == 2L) as.numeric(m[2]) / 100 else NA_real_
  }
  if (is.na(amount)) {
    return(default)
  }
  .col_mix(g$ink %||% "black", g$paper %||% "white", amount)
}

# `.geom_paint()` for a built-in default written as some other literal than
# the one it stands for (`"#7f7f7f"` for `"grey50"`): the literal itself when
# the theme leaves `as` unchanged, so a light theme draws that literal.
.geom_paint_as <- function(default, as, role = "colour") {
  p <- .geom_paint(as, role)
  if (identical(p, as)) default else p
}

# Mix colour `a` towards `b` by `amount` (0 = a, 1 = b), as ggplot2's
# `col_mix()`.
.col_mix <- function(a, b, amount) {
  if (amount <= 0) {
    return(a)
  }
  if (amount >= 1) {
    return(b)
  }
  v <- grDevices::col2rgb(a, alpha = TRUE) *
    (1 - amount) +
    grDevices::col2rgb(b, alpha = TRUE) * amount
  v <- round(v)
  if (v[4] >= 255) {
    grDevices::rgb(v[1], v[2], v[3], maxColorValue = 255)
  } else {
    grDevices::rgb(v[1], v[2], v[3], v[4], maxColorValue = 255)
  }
}
