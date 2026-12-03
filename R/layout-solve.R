#' @include classes.R compile-layout.R seam.R
NULL

#' The layout solve: one order for wrap, spacers, drops and thinning
#'
#' A plot's grid (`.build_layout()`) and an aligned composition's merged grid
#' (`.composition_grid()`) are measured once into a track model (one row per
#' width and height track, `.plan_tracks()` / `.comp_track_model()`) and then
#' negotiate the room on their box in one fixed order, decided here:
#'
#' 1. **wrap**: long x tick labels (primary and secondary) wrap to the
#'    distance between their ticks, and long strip labels to the panel
#'    width, each under its cap (`.X_WRAP_MAX_SHARE`,
#'    `.STRIP_WRAP_MAX_SHARE`). Whether labels may wrap at all is one rule
#'    (`.x_wrap_allowed()`).
#' 2. **spacers**: end tick labels that hang past the panels further than
#'    the margin and the outer tracks hold get a spacer track per side
#'    (`.solve_overhang()`, VP-138, VP-140). A left / right spacer narrows the
#'    panels, so the labels wrap again to the narrower panels inside this
#'    step.
#' 3. **drop**: while the panels are shorter (or narrower) than
#'    `.PANEL_MIN_MM`, first the long x labels stop wrapping (height only),
#'    then optional tracks are left out in the order of `.DROP_TABLE`, the
#'    one list of what may be dropped (`.solve_overrun()`). How many go is
#'    decided by arithmetic over the measured track sizes (`.solve_drops()`):
#'    each step frees its tracks' size, and the steps are taken until the
#'    panels would have their room; the layout is then placed again once
#'    with them gone and checked (a spacer the dropped rows held can take some
#'    of the room back, so the check may drop more). Text is measured once
#'    per compile (`.measure_mm()`), so placing the layout again re-measures
#'    nothing (VP-270).
#' 4. **thin**: on the final panel size, the tick labels of every axis a
#'    panel draws (primary and secondary) that pile up are thinned
#'    (`.axis_keep()`, VP-189, VP-249), keeping the end labels inside the
#'    room beside the panel (VP-237).
#'
#' Thinning comes last because it reads the final panel size: the spacers
#' and drops change it, and thinning changes nothing they read (the end
#' labels are always kept). The drops come after the spacers because a
#' spacer takes room the panels need.
#'
#' The drop step tells the user once (`.overrun_report()`), naming the box
#' the plot is drawn into (`.overrun_box()`: a plot or composition cell, an
#' inset, a plot drawn as a mark, a table's sparkline, VP-267).
#' @name vellumplot-layout-solve
#' @keywords internal
#' @noRd
NULL

# The optional tracks a layout gives up when its panels are too short
# (`dir = "row"`) or too narrow (`"col"`), in the order they go: the caption,
# subtitle and title bands, the secondary x axis, the x-axis title, the x
# tick labels and then the legends above or below the panels (VP-197,
# VP-239); across, the secondary y axis, the y-axis title, the y tick labels
# and then the legends beside the panels (VP-239). Strips, the tag and the
# panels themselves are never dropped. `tracks` are the track ids
# (`.plan_tracks()`) each kind frees; `one` / `flip` name it in the warning
# (`flip` under `coord_flip()`, for the axis rows, where the x rows are the
# horizontal axis's). The single source of the order: the solve
# (`.solve_overrun()`), the plot's drop step (`.drop_kind()`), the track
# model's drop priority (`.track_drop()`) and the warning read it.
.DROP_TABLE <- list(
  caption = list(dir = "row", tracks = "caption", one = "caption"),
  subtitle = list(dir = "row", tracks = "subtitle", one = "subtitle"),
  title = list(dir = "row", tracks = "title", one = "title"),
  x_sec = list(
    dir = "row",
    tracks = c("axis-x2-title", "axis-x2-labels"),
    one = "secondary x axis",
    flip = "secondary horizontal axis"
  ),
  x_title = list(
    dir = "row",
    tracks = "axis-x-title",
    one = "x-axis title",
    flip = "horizontal axis title"
  ),
  x_labels = list(
    dir = "row",
    tracks = "axis-x-labels",
    one = "x tick labels",
    flip = "horizontal tick labels"
  ),
  legend_rows = list(
    dir = "row",
    tracks = c("legend-top", "legend-bottom"),
    one = "legend"
  ),
  y_sec = list(
    dir = "col",
    tracks = c("axis-y2-labels", "axis-y2-title"),
    one = "secondary y axis",
    flip = "secondary vertical axis"
  ),
  y_title = list(
    dir = "col",
    tracks = "axis-y-title",
    one = "y-axis title",
    flip = "vertical axis title"
  ),
  y_labels = list(
    dir = "col",
    tracks = "axis-y-labels",
    one = "y tick labels",
    flip = "vertical tick labels"
  ),
  legend_cols = list(
    dir = "col",
    tracks = c("legend-left", "legend-right"),
    one = "legend"
  )
)

# The drop priority of tracks `id` (1 goes first: the kind's place in
# `.DROP_TABLE`), NA for a track never dropped.
.track_drop <- function(id) {
  kinds <- names(.DROP_TABLE)
  of <- rep(kinds, vapply(.DROP_TABLE, function(d) length(d$tracks), 1L))
  tracks <- unlist(lapply(.DROP_TABLE, `[[`, "tracks"), use.names = FALSE)
  match(of[match(id, tracks)], kinds)
}

# --- the room the panels get --------------------------------------------------

# The extent (mm) of the smallest panel across (`w`) and down (`h`) a track
# model `tk` (`.plan_tracks()`, or a composition's) leaves on a box whose
# content is `room` mm (`c(w, h)`: the box less its margins): what the fixed
# tracks leave, shared among the `null` tracks by weight; zero or negative
# when the fixed tracks overrun the box, NA when unknown. `panel` names the
# panel tracks by direction. Aspect locks are ignored: this asks only whether
# the fixed tracks fit.
.panel_extent <- function(
  tk,
  room,
  panel = c(col = "panel-col", row = "panel-row")
) {
  one <- function(dir, total) {
    t <- tk[tk$dir == dir, , drop = FALSE]
    t <- t[order(t$index), , drop = FALSE]
    w <- t$null[t$id == panel[[dir]]]
    if (!is.finite(total) || !length(w)) {
      return(NA_real_)
    }
    fixed <- ifelse(t$null > 0, 0, t$mm)
    (total - sum(fixed)) / sum(t$null) * min(w)
  }
  c(w = one("col", room[["w"]]), h = one("row", room[["h"]]))
}

# Is a panel extent (mm, `.panel_extent()`) too small to read?
.panel_short <- function(h) isTRUE(h < .PANEL_MIN_MM)

# --- the drop step ------------------------------------------------------------

# Which of the drop `steps` to take now, when the panels of the track model
# `tk` on `room` (`.panel_extent()`) are short across or down: per short
# direction, the steps of that direction in order, each freeing the size of
# its tracks (a step's `select(tk)`, the rows of `tk` it frees), until the
# panels would get `.PANEL_MIN_MM`, or every step when even all do not
# give it. `jump = FALSE` takes one step at a time: dropping a row can widen
# the panels (an end label's spacer goes with it) and so shorten rows that
# wrap to their width (strips), which the arithmetic does not see; one step
# at a time then sees it, as the loop before R-20 did.
.solve_drops <- function(tk, room, steps, panel, jump = TRUE) {
  ext <- .panel_extent(tk, room, panel)
  take <- integer()
  for (dir in c("row", "col")) {
    short <- .panel_short(ext[[if (dir == "row") "h" else "w"]])
    in_dir <- which(vapply(steps, `[[`, "", "dir") == dir)
    if (!short || !length(in_dir)) {
      next
    }
    t <- tk[tk$dir == dir, , drop = FALSE]
    t <- t[order(t$index), , drop = FALSE]
    total <- room[[if (dir == "row") "h" else "w"]]
    fixed <- ifelse(t$null > 0, 0, t$mm)
    nulls <- sum(t$null)
    w <- min(t$null[t$id == panel[[dir]]])
    for (i in in_dir) {
      take <- c(take, i)
      if (!jump) {
        break
      }
      gone <- steps[[i]]$select(t)
      fixed[gone] <- 0
      if (!.panel_short((total - sum(fixed)) / nulls * w)) {
        break
      }
    }
  }
  steps[sort(take)]
}

# Solve the drop step of a layout (see above). `state` is what the layout is
# placed from, `layout(state)` places it (a solved layout, with the wrap,
# spacer and thinning steps done), `tracks(lay)` reads its track model and
# `room` (`c(w, h)`, mm) is the box's content. `unwrap(state, lay)` returns
# the state with its long x labels kept on one line, or NULL when none is
# wrapped. `steps(state)` lists the drops the state can still take, in
# `.DROP_TABLE` order: each a list of `dir`, `label` (its name in the
# warning), `select(tk)` (the rows of a track model it frees) and
# `apply(state)` (the state without it). `jump(lay)` says whether drops may
# be taken several at once (`.solve_drops()`). Returns the final `lay` and
# `state`, the labels of the steps taken (`dropped`), the directions they
# freed (`dirs`), their kinds (`kinds`, a step's `kind`, else its label) and
# whether the panels are still short (`still`).
.solve_overrun <- function(
  lay,
  state,
  layout,
  tracks,
  room,
  unwrap,
  steps,
  panel = c(col = "panel-col", row = "panel-row"),
  jump = function(lay) TRUE
) {
  dropped <- character()
  kinds <- character()
  dirs <- character()
  repeat {
    tk <- tracks(lay)
    ext <- .panel_extent(tk, room, panel)
    short <- c(row = .panel_short(ext[["h"]]), col = .panel_short(ext[["w"]]))
    if (!any(short)) {
      break
    }
    if (short[["row"]]) {
      st <- unwrap(state, lay)
      if (!is.null(st)) {
        state <- st
        lay <- layout(state)
        next
      }
    }
    take <- .solve_drops(tk, room, steps(state), panel, jump(lay))
    if (!length(take)) {
      break
    }
    for (s in take) {
      state <- s$apply(state)
    }
    dropped <- c(dropped, vapply(take, `[[`, "", "label"))
    kinds <- c(kinds, vapply(take, function(s) s$kind %||% s$label, ""))
    dirs <- union(dirs, vapply(take, `[[`, "", "dir"))
    lay <- layout(state)
  }
  list(
    lay = lay,
    state = state,
    dropped = dropped,
    kinds = kinds,
    dirs = dirs,
    still = any(short)
  )
}

# --- a plot's drops -----------------------------------------------------------

# Has a plot's label band `kind` ("title", ...) anything to show?
.has_band <- function(labels, rt, kind) {
  lab <- labels[[kind]]
  !is.null(lab) &&
    !identical(lab, "") &&
    !.is_blank(rt[[paste0("plot.", kind)]])
}

# A plot's state `state` (`spec`, `built`, `rt`, `guides`: the pieces
# `.build_layout()` and the drawers read) with the drop `kind` of
# `.DROP_TABLE` left out, or NULL when it has nothing of that kind to drop.
# A band goes from the labels, a secondary axis from the trained scales,
# an axis title and tick labels by blanking their theme elements, and the
# legends of a side from the guides. `flip` and `polar` are the plot's
# coordinate flags: polar panels carry their axes inside, so they have no
# axis tracks to give up.
.drop_kind <- function(state, kind, flip = FALSE, polar = FALSE) {
  spec <- state$spec
  built <- state$built
  rt <- state$rt
  if (kind %in% c("caption", "subtitle", "title")) {
    if (!.has_band(spec@labels, rt, kind)) {
      return(NULL)
    }
    labels <- spec@labels
    labels[kind] <- list(NULL)
    spec@labels <- labels
    state$spec <- spec
    return(state)
  }
  if (kind %in% c("legend_rows", "legend_cols")) {
    sides <- if (kind == "legend_rows") {
      c("top", "bottom")
    } else {
      c("left", "right")
    }
    groups <- .legend_groups(state$guides, rt)
    gone <- unlist(groups[sides], recursive = FALSE)
    if (!length(gone)) {
      return(NULL)
    }
    keys <- vapply(gone, .guide_key, "")
    state$guides <- Filter(function(g) !.guide_key(g) %in% keys, state$guides)
    return(state)
  }
  if (polar) {
    return(NULL)
  }
  hv <- .hv_roles(built$scales$x, built$scales$y, flip)
  x <- startsWith(kind, "x_")
  sc <- if (x) hv$h else hv$v
  what <- sub("^[xy]_", "", kind)
  if (what == "sec") {
    if (is.null(sc$sec)) {
      return(NULL)
    }
    # (the trained scale whose secondary axis this is: the horizontal one is
    # y's under coord_flip())
    ch <- if (x == !flip) "x" else "y"
    built$scales[[ch]]["sec"] <- list(NULL)
    sc_name <- paste0(ch, "_sc")
    for (i in seq_along(built$panels)) {
      if (!is.null(built$panels[[i]][[sc_name]])) {
        built$panels[[i]][[sc_name]]["sec"] <- list(NULL)
      }
    }
    state$built <- built
    return(state)
  }
  el <- paste0(
    if (what == "title") "axis.title." else "axis.text.",
    if (x) "x" else "y"
  )
  if (.is_blank(rt[[el]])) {
    return(NULL)
  }
  if (what == "title" && (is.null(sc$name) || identical(sc$name, ""))) {
    return(NULL)
  }
  if (what == "labels" && !.axis_shows_labels(sc)) {
    return(NULL)
  }
  rt[[el]] <- element_blank()
  state$rt <- rt
  state
}

# The drop steps a plot's `state` can still take (see `.solve_overrun()`),
# in `.DROP_TABLE` order, each named for the box `box` it is drawn in
# (`.overrun_label()`).
.plot_drop_steps <- function(state, flip, polar, box = "plot") {
  out <- list()
  for (kind in names(.DROP_TABLE)) {
    st <- .drop_kind(state, kind, flip, polar)
    if (is.null(st)) {
      next
    }
    ids <- .DROP_TABLE[[kind]]$tracks
    out[[length(out) + 1L]] <- list(
      kind = kind,
      dir = .DROP_TABLE[[kind]]$dir,
      label = .overrun_label(kind, flip, box),
      select = local({
        ids <- ids
        function(tk) tk$id %in% ids
      }),
      apply = local({
        kind <- kind
        function(state) .drop_kind(state, kind, flip, polar)
      })
    )
  }
  out
}

# --- the warning --------------------------------------------------------------

# The kind of box a plot of scope `scope` is drawn into, for the overrun
# warning: "inset", "mark" (a plot drawn as a mark), "cell" (a composition
# cell laid out on its own) or "plot"; a table's sparkline says so itself
# ("table").
.overrun_box <- function(scope) {
  path <- scope$path
  n <- length(path)
  if (!n) {
    return("plot")
  }
  last <- path[[n]]
  if (startsWith(last, "inset-")) {
    "inset"
  } else if (startsWith(last, "mark-")) {
    "mark"
  } else if (startsWith(last, "cell-")) {
    "cell"
  } else {
    "plot"
  }
}

# The name the warning gives a dropped track `kind` (`.DROP_TABLE`, or a
# composition's own "fig_caption" / "fig_subtitle" / "fig_title"): the
# figure's bands, the rows of a composition's cells (`box = "cell"`), an
# inset's, a mark plot's or a sparkline's (VP-267), or a plot's. Under
# `coord_flip()` (`flip`) the axis rows are named for the horizontal and
# vertical axes.
.overrun_label <- function(kind, flip = FALSE, box = "plot") {
  if (startsWith(kind, "fig_")) {
    return(paste("figure", sub("^fig_", "", kind)))
  }
  d <- .DROP_TABLE[[kind]]
  one <- if (flip && !is.null(d$flip)) d$flip else d$one
  switch(
    box,
    cell = .overrun_cells(one),
    inset = paste("inset", one),
    mark = paste("mark plot", one),
    table = paste("sparkline", one),
    one
  )
}

# The name of a dropped row of every cell of a composition ("cell titles",
# "cell secondary x axes", ...).
.overrun_cells <- function(one) {
  many <- c(
    "secondary x axis" = "secondary x axes",
    "secondary horizontal axis" = "secondary horizontal axes",
    "secondary y axis" = "secondary y axes",
    "secondary vertical axis" = "secondary vertical axes",
    "x-axis title" = "x-axis titles",
    "horizontal axis title" = "horizontal axis titles",
    "y-axis title" = "y-axis titles",
    "vertical axis title" = "vertical axis titles",
    caption = "captions",
    subtitle = "subtitles",
    title = "titles",
    legend = "legends"
  )
  paste("cell", if (one %in% names(many)) many[[one]] else one)
}

# The rows dropped while one composition or animation compiles are collected
# into one warning, so a composition warns once rather than once per cell, and
# an animation once rather than once per keyframe: the composition (or
# `animate()`) puts a collector (`.ctx_overrun()`) in its compile context,
# and warns for what it collected when it ends (`.overrun_flush()`).

# Warn once for what the collector `coll` collected (nothing without one).
.overrun_flush <- function(coll) {
  if (is.null(coll) || !length(coll$dropped)) {
    return(invisible())
  }
  .warn_overrun_drops(unique(coll$dropped), isTRUE(coll$still), coll$where)
  invisible()
}

# Report the tracks (`dropped`, warning names, `.overrun_label()`) a plot or
# composition too small for them gave up in directions `dirs` ("row",
# "col"), whether its panels are still too small (`still`) and the kind of
# box it is drawn into (`box`, `.overrun_box()`): into the compile's
# collection, else as a warning now.
.overrun_report <- function(
  dropped,
  still = FALSE,
  box = "plot",
  dirs = "row"
) {
  if (!length(dropped)) {
    return(invisible())
  }
  where <- paste(box, dirs, sep = ":")
  if (.ctx_add_overrun(.ctx_compile(), dropped, still, where)) {
    return(invisible())
  }
  .warn_overrun_drops(dropped, still, where)
}

# Tell the user which tracks a plot or composition too small for them gave
# up (`dropped`), whether its panels are still too small (`still`), and how
# to keep them: enlarge each box they were dropped from in the directions it
# ran short (`where`, "<box>:<dir>": the kind of box, `.overrun_box()`, a
# composition cell's advice being a plot's, and "row" or "col").
.warn_overrun_drops <- function(dropped, still = FALSE, where = "plot:row") {
  box <- sub(":.*$", "", where)
  box[box == "cell"] <- "plot"
  dir <- sub("^.*:", "", where)
  room <- function(dirs) {
    if (setequal(dirs, "col")) {
      "width"
    } else if (setequal(dirs, "row")) {
      "height"
    } else {
      "room"
    }
  }
  more <- c(width = "wider", height = "taller", room = "larger")
  what <- vapply(
    unique(box),
    function(b) {
      m <- more[[room(dir[box == b])]]
      switch(
        b,
        inset = paste("the inset", m),
        mark = paste(
          "the plot drawn as a mark",
          m,
          "(its {.arg width} / {.arg height})"
        ),
        table = "the table's {.arg row_height} or {.arg spark_width} larger",
        paste("the plot (or its composition cell)", m)
      )
    },
    ""
  )
  cli::cli_warn(c(
    "Not enough {room(dir)} for the panels: left out the {dropped}.",
    "!" = if (still) "The panels still have almost no room.",
    i = paste0(
      "Make ",
      paste(what, collapse = ", or "),
      if (length(what) > 1L) ",",
      " to keep them."
    )
  ))
}
