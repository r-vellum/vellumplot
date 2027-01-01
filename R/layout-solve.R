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
#'    (`.solve_overhang()`). A left / right spacer narrows the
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
#'    nothing.
#' 4. **thin**: on the final panel size, the tick labels of every axis a
#'    panel draws (primary and secondary) that pile up are thinned
#'    (`.axis_keep()`), keeping only labels that stay inside the room
#'    beside the panel. An axis whose labels all
#'    thin away (none fits) gives its label track back: the solve leaves
#'    that kind of the drop table out, reports it with the drops, and places
#'    the layout once more (`.keeps_emptied()`).
#'
#' Thinning comes last because it reads the final panel size: the spacers
#' and drops change it, and a label track that keeps labels keeps its size,
#' so thinning changes nothing they read; one that keeps none is dropped as
#' above, which only gives the panels more room. The drops come after the
#' spacers because a spacer takes room the panels need.
#'
#' **Who solves through it.** A plot (`.plan_solve()`, R/plot-plan.R): a
#' lone plot, a block of a composition, an inset, a plot drawn as
#' a mark and a table's sparkline, each on its own box. A
#' composition (`.comp_solve()`, R/compile-composition.R) solves its merged
#' grid: the same order, its drop steps (`.comp_drop_steps()`) taking for
#' each kind of the table the figure's own band first and then the kind
#' from every cell, its thinning per cell with the room beside the cell
#' (`.comp_tick_keep()`, `.panel_keeps()`), and asks of each block, which
#' its track model does not see into, whether a step frees it room
#' (`.comp_blocks_short()`).
#'
#' The drop step tells the user once (`.overrun_report()`), naming the box
#' the plot is drawn into (`.overrun_box()`: a plot or composition cell, an
#' inset, a plot drawn as a mark, a table's sparkline).
#' @name vellumplot-layout-solve
#' @keywords internal
#' @noRd
NULL

# The optional tracks a layout gives up when its panels are too short
# (`dir = "row"`) or too narrow (`"col"`), in the order they go: the caption,
# subtitle and title bands, the secondary x axis, the x-axis title, the x
# tick labels and then the legends above or below the panels; across, the
# secondary y axis, the y-axis title, the y tick labels and then the legends
# beside the panels. Strips, the tag and the
# panels themselves are never dropped. `tracks` are the track ids
# (`.plan_tracks()`) each kind frees; `one` / `flip` name it in the warning
# (`flip` under `coord_flip()`, for the axis rows, where the x rows are the
# horizontal axis's). A `give_back` kind is never dropped for room: it is a
# part of the kind before it that the solve gives back on its own: the
# secondary tick labels when they all thin away (the axis
# keeps its title), and a secondary y title too long for the panels' height
# even wrapped. The single source of the order: the solve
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
  x_sec_labels = list(
    dir = "row",
    tracks = "axis-x2-labels",
    one = "secondary x tick labels (with their ticks)",
    flip = "secondary horizontal tick labels (with their ticks)",
    give_back = TRUE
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
    one = "x tick labels (with their ticks)",
    flip = "horizontal tick labels (with their ticks)"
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
  y_sec_labels = list(
    dir = "col",
    tracks = "axis-y2-labels",
    one = "secondary y tick labels (with their ticks)",
    flip = "secondary vertical tick labels (with their ticks)",
    give_back = TRUE
  ),
  y_sec_title = list(
    dir = "col",
    tracks = "axis-y2-title",
    one = "secondary y-axis title",
    flip = "secondary vertical axis title",
    give_back = TRUE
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
    one = "y tick labels (with their ticks)",
    flip = "vertical tick labels (with their ticks)"
  ),
  legend_cols = list(
    dir = "col",
    tracks = c("legend-left", "legend-right"),
    one = "legend"
  )
)

# The drop priority of tracks `id` (1 goes first: the kind's place in
# `.DROP_TABLE`, its `give_back` kinds left out), NA for a track never
# dropped.
.track_drop <- function(id) {
  tbl <- Filter(function(d) !isTRUE(d$give_back), .DROP_TABLE)
  kinds <- names(tbl)
  of <- rep(kinds, vapply(tbl, function(d) length(d$tracks), 1L))
  tracks <- unlist(lapply(tbl, `[[`, "tracks"), use.names = FALSE)
  match(of[match(id, tracks)], kinds)
}

# The drop kind that leaves out a track `id` that overruns its room (the
# track model's `overrun`): the kind of the drop table that frees that
# track and the fewest others (a secondary y title is its own kind, not the
# whole secondary axis), NA for none.
.overrun_kind <- function(id) {
  n <- vapply(.DROP_TABLE, function(d) length(d$tracks), 1L)
  kinds <- names(.DROP_TABLE)[order(n)]
  vapply(
    id,
    function(i) {
      hit <- kinds[vapply(
        .DROP_TABLE[kinds],
        function(d) i %in% d$tracks,
        NA
      )]
      if (length(hit)) hit[[1]] else NA_character_
    },
    "",
    USE.NAMES = FALSE
  )
}

# What overruns its room in a layout, from what the layout measured
# (`fit`, `lay$fit` of `.build_layout()`): a named character vector, track
# id to the direction the box runs short in, which the track model carries
# as its `overrun` column (`.plan_tracks()`). A legend that runs off the
# page even with its guides wrapped and its keys split into columns or rows
# (`fit$legends`, `.legend_overruns()`): beside the panels short of height,
# or of width when it goes for its width; above or below them short of
# width. Per-panel legends that would leave the panels narrower (shorter)
# than `.PANEL_LEGEND_MIN_MM`, which the plan collects. An x-axis title too
# long for its room even wrapped (short of width), or one that wrapped
# would be taller than a panel row on this box (a row, not all of them, so
# a faceted plot's title does not crowd out its rows either; short of
# height, judged once a legend beside the panels that goes has gone, since
# the panels widen and the title takes fewer lines). A y-axis title (and a
# secondary one) too long for the panels' height even wrapped (short of
# height). Empty for a layout that measured none (`fit` NULL).
.overrun_record <- function(fit) {
  out <- character()
  if (is.null(fit)) {
    return(out)
  }
  leg_over <- fit$legends
  if (isTRUE(fit$panel_legends_squeeze)) {
    if (fit$panel_legend_side %in% c("top", "bottom")) {
      out[["legend-panel-row"]] <- "row"
    } else {
      out[["legend-panel-col"]] <- "col"
    }
  }
  if (isTRUE(fit$xtitle_overrun)) {
    out[["axis-x-title"]] <- "col"
  }
  xtitle_tall <- is.finite(fit$xtitle_h) && isTRUE(fit$xtitle_h > fit$panel_h)
  if (xtitle_tall && !isTRUE(attr(leg_over, "cols"))) {
    out[["axis-x-title"]] <- "row"
  }
  for (sd in c("left", "right")) {
    if (isTRUE(leg_over[[sd]])) {
      # (one that goes for its width, `.legend_overruns()`, runs short in
      # the columns)
      wide <- sd %in% attr(leg_over, "wide")
      out[[paste0("legend-", sd)]] <- if (wide) "col" else "row"
    }
  }
  for (sd in c("top", "bottom")) {
    if (isTRUE(leg_over[[sd]])) {
      out[[paste0("legend-", sd)]] <- "col"
    }
  }
  if (isTRUE(fit$ytitle_over)) {
    out[["axis-y-title"]] <- "row"
  }
  if (isTRUE(fit$y2title_over)) {
    out[["axis-y2-title"]] <- "row"
  }
  out
}

# The drop kinds the tracks of track model `tk` ask to be left out for not
# fitting (`overrun`), with the direction each ran short in (`dirs`
# attribute), as `.give_back()` reads them; `legends = TRUE` only the
# legends beside or above / below the panels, which go before the drop
# step (`.solve_overrun()`'s `first`).
.overrun_kinds <- function(tk, legends = FALSE) {
  over <- !is.na(tk$overrun %||% rep(NA_character_, nrow(tk)))
  kinds <- .overrun_kind(tk$id[over])
  dirs <- tk$overrun[over]
  keep <- !is.na(kinds)
  if (legends) {
    keep <- keep & kinds %in% c("legend_cols", "legend_rows")
  }
  kinds <- kinds[keep]
  dirs <- dirs[keep]
  first <- !duplicated(kinds)
  out <- kinds[first]
  if (!length(out)) {
    return(character())
  }
  structure(out, dirs = stats::setNames(dirs[first], out))
}

# --- the room the panels get --------------------------------------------------

# The extent (mm) of the smallest panel across (`w`) and down (`h`) a track
# model `tk` (`.plan_tracks()`, or a composition's) leaves on a box whose
# content is `room` mm (`c(w, h)`: the box less its margins): what the fixed
# tracks leave, shared among the `null` tracks by weight; zero or negative
# when the fixed tracks overrun the box, NA when unknown. `panel` names the
# panel tracks by direction. An aspect-locked panel (a track model with the
# `respect` attribute: coord_fixed(), a map, polar, a theme aspect ratio)
# takes one `null` size in both directions, the smaller of the two, so its
# smallest side follows whichever direction binds: each
# direction's extent is then its `null` size times the smallest panel
# weight of either direction, and a direction too tight for that side is
# short, though the panel's own extent in it may be large.
.panel_extent <- function(
  tk,
  room,
  panel = c(col = "panel-col", row = "panel-row")
) {
  one <- function(dir, total) {
    t <- tk[tk$dir == dir, , drop = FALSE]
    t <- t[order(t$index), , drop = FALSE]
    w <- .panel_weights(tk, panel, dir)
    if (!is.finite(total) || !length(w)) {
      return(NA_real_)
    }
    fixed <- ifelse(t$null > 0, 0, t$mm)
    (total - sum(fixed)) / sum(t$null) * min(w)
  }
  c(w = one("col", room[["w"]]), h = one("row", room[["h"]]))
}

# The `null` weights of the panel tracks of track model `tk` in direction
# `dir` ("col" / "row"), named by `panel`; with an aspect lock
# (`attr(tk, "respect")`), those of both directions (see `.panel_extent()`).
.panel_weights <- function(tk, panel, dir) {
  dirs <- if (isTRUE(attr(tk, "respect"))) c("col", "row") else dir
  unlist(lapply(dirs, function(d) {
    tk$null[which(tk$dir == d & tk$id == panel[[d]])]
  }))
}

# The least relative growth of an aspect-locked panel's shortest side that
# the drops of a direction must bring for them to be taken: a
# locked panel grows only as far as its other direction lets it, so
# dropping the x title and tick labels can free a row and grow the panel by
# next to nothing. Judged on the panel's extent before and after all of the
# direction's drops (`.panel_extent()`); a panel under half of
# `.PANEL_MIN_MM` is collapsing and always drops, as an unlocked one does.
.RESPECT_GAIN_SHARE <- 0.25

# Would the drops `gone` (rows of `tk`) hardly grow the shortest side of the
# aspect-locked panel of track model `tk` on `room`?
.respect_low_gain <- function(tk, room, panel, gone) {
  side <- function(t) {
    e <- .panel_extent(t, room, panel)
    min(e[["w"]], e[["h"]])
  }
  before <- side(tk)
  if (!is.finite(before) || before < .PANEL_MIN_MM / 2) {
    return(FALSE)
  }
  after_tk <- tk
  after_tk$mm[gone] <- 0
  after <- side(after_tk)
  is.finite(after) && (after - before) / before < .RESPECT_GAIN_SHARE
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
# wrap to their width (strips), which the arithmetic does not see; placing
# the layout again after each single step sees it.
.solve_drops <- function(tk, room, steps, panel, jump = TRUE) {
  # (the kinds the solve only gives back are not dropped for room)
  steps <- Filter(function(s) !isTRUE(s$give_back), steps)
  ext <- .panel_extent(tk, room, panel)
  take <- integer()
  skipped <- character()
  for (dir in c("row", "col")) {
    short <- .panel_short(ext[[if (dir == "row") "h" else "w"]])
    in_dir <- which(vapply(steps, `[[`, "", "dir") == dir)
    if (!short || !length(in_dir)) {
      next
    }
    rows <- which(tk$dir == dir)
    rows <- rows[order(tk$index[rows])]
    t <- tk[rows, , drop = FALSE]
    total <- room[[if (dir == "row") "h" else "w"]]
    fixed <- ifelse(t$null > 0, 0, t$mm)
    nulls <- sum(t$null)
    w <- min(.panel_weights(tk, panel, dir))
    # (an aspect-locked panel that all of the direction's drops would hardly
    # grow skips them)
    if (isTRUE(attr(tk, "respect"))) {
      gone <- unique(unlist(lapply(steps[in_dir], function(s) {
        rows[which(s$select(t))]
      })))
      if (.respect_low_gain(tk, room, panel, gone)) {
        skipped <- c(skipped, dir)
        next
      }
    }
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
  # (the directions whose drops were skipped)
  structure(steps[sort(take)], skipped = skipped)
}

# Solve the drop step of a layout (see above). `state` is what the layout is
# placed from, `layout(state)` places it (a solved layout, with the wrap,
# spacer and thinning steps done), `tracks(lay)` reads its track model and
# `room` (`c(w, h)`, mm) is the box's content (or a function of the layout
# giving it, where a spacer widens the margin around the grid). `unwrap(state, lay)` returns
# the state with its long x labels kept on one line, or NULL when none is
# wrapped. `steps(state)` lists the drops the state can still take, in
# `.DROP_TABLE` order: each a list of `dir`, `label` (its name in the
# warning), `select(tk)` (the rows of a track model it frees) and
# `apply(state)` (the state without it). `jump(lay)` says whether drops may
# be taken several at once (`.solve_drops()`). Returns the final `lay` and
# `state`, the labels of the steps taken (`dropped`), the directions they
# freed (`dirs`), their kinds (`kinds`, a step's `kind`, else its label) and
# whether the panels are still short (`still`), and the directions whose
# drops an aspect-locked panel skipped while short (`skipped`).
# `emptied(lay)` names the
# label kinds of the drop table (`x_labels`, `y_labels`, `x_sec`, `y_sec`)
# whose tick labels the thinning step left out altogether on the solved
# layout (`.keeps_emptied()`): their tracks are given back, as drops the
# warning reports, and the layout is placed again. `first(lay)` names kinds
# given back the same way before the drop step: a legend that cannot fit
# even wrapped, whose going can spare the rows the drop
# step would give up. `blocks(lay, dir, kind)` gives the size (mm, in
# direction `dir`) of each block of the layout that its track model does
# not see into (an opaque cell of an aligned composition,
# `.comp_cell_modes()`) and that is still short in `dir` once it gave up
# its own kinds before drop `kind`, named by block; empty when none is.
# While one is, the first step of that direction that grows a short block
# (or ends its shortness) is taken, one at a time, so the block gets what
# each step frees before the next is asked for. A step that frees room
# only beside the block (a row of a cell in the block's own composition
# row) does not grow it and is passed over. `lost(lay)` names what the
# layout leaves out of its own accord beyond `emptied(lay)` (a cell's axis
# title too long for its room even wrapped); a kind the solve gives back
# once a legend has gone (`.solve_give_back()`) must not make it leave out
# more.
.solve_overrun <- function(
  lay,
  state,
  layout,
  tracks,
  room,
  unwrap,
  steps,
  panel = c(col = "panel-col", row = "panel-row"),
  jump = function(lay) TRUE,
  emptied = function(lay) character(),
  first = function(lay) character(),
  blocks = NULL,
  lost = function(lay) character()
) {
  dropped <- character()
  kinds <- character()
  dirs <- character()
  skipped <- character()
  room_of <- if (is.function(room)) room else function(lay) room
  first_dirs <- character()
  # a legend that cannot fit even wrapped (`first`) goes before the drop
  # step, which would otherwise give up rows a box without it does not need
  gb <- .give_back(first(lay), state, kinds, steps)
  if (!is.null(gb)) {
    state <- gb$state
    dropped <- c(dropped, gb$dropped)
    kinds <- c(kinds, gb$kinds)
    dirs <- union(dirs, gb$dirs)
    first_dirs <- gb$dirs
    lay <- layout(state)
  }
  # what the drop step changes, in order, so a kind can be given back by
  # placing the state again without it (`.solve_give_back()`): each entry
  # a `kind` (NA for the unwrap of the x labels, never given back), its
  # `dir` and `apply(state)`
  state0 <- state
  ops <- list()
  # (the first drop step of direction `dir` the state can take that grows a
  # block short in `dir`, NULL for none; a kind the solve only gives back
  # is never taken for room)
  block_step <- function(lay, dir) {
    cand <- Filter(
      function(s) identical(s$dir, dir) && !isTRUE(s$give_back),
      steps(state)
    )
    for (s in cand) {
      kind <- sub("^fig_", "", s$kind)
      was <- blocks(lay, dir, kind)
      if (!length(was)) {
        # (the blocks spare enough themselves before this kind)
        return(NULL)
      }
      next_lay <- layout(s$apply(state))
      now <- blocks(next_lay, dir, kind)
      grown <- vapply(
        names(was),
        function(b) !b %in% names(now) || now[[b]] > was[[b]] + 1e-6,
        NA
      )
      if (any(grown)) {
        # (the layout it leads to, which the solve takes on when this is
        # the only step it takes)
        s$next_lay <- next_lay
        return(s)
      }
    }
    NULL
  }
  repeat {
    tk <- tracks(lay)
    room <- room_of(lay)
    ext <- .panel_extent(tk, room, panel)
    short <- c(row = .panel_short(ext[["h"]]), col = .panel_short(ext[["w"]]))
    # (a block short in a direction whose panels are not)
    by_block <- list()
    if (is.function(blocks)) {
      for (dir in names(short)[!short]) {
        s <- block_step(lay, dir)
        if (!is.null(s)) {
          by_block <- c(by_block, list(s))
        }
      }
    }
    if (!any(short) && !length(by_block)) {
      break
    }
    if (short[["row"]]) {
      st <- unwrap(state, lay)
      if (!is.null(st)) {
        ops[[length(ops) + 1L]] <- list(
          kind = NA_character_,
          apply = local({
            at <- lay
            function(s) unwrap(s, at)
          })
        )
        state <- st
        lay <- layout(state)
        next
      }
    }
    take <- if (any(short)) {
      .solve_drops(tk, room, steps(state), panel, jump(lay))
    } else {
      list()
    }
    skipped <- union(skipped, attr(take, "skipped"))
    take <- c(take, by_block)
    if (!length(take)) {
      break
    }
    for (s in take) {
      state <- s$apply(state)
      ops[[length(ops) + 1L]] <- list(
        kind = s$kind %||% s$label,
        dir = s$dir,
        apply = s$apply
      )
    }
    dropped <- c(dropped, vapply(take, `[[`, "", "label"))
    kinds <- c(kinds, vapply(take, function(s) s$kind %||% s$label, ""))
    dirs <- union(dirs, vapply(take, `[[`, "", "dir"))
    lay <- if (length(take) == 1L && !is.null(take[[1]]$next_lay)) {
      take[[1]]$next_lay
    } else {
      layout(state)
    }
  }
  # a kind dropped before a later one (a legend) that freed more than the
  # panels needed comes back while they stay readable
  if (!any(short)) {
    gb <- .solve_give_back(
      state0,
      ops,
      layout,
      tracks,
      room_of,
      panel,
      lay,
      blocks,
      lost = function(l) c(emptied(l), lost(l))
    )
    if (!is.null(gb)) {
      state <- gb$state
      lay <- gb$lay
      back <- match(gb$kinds, kinds)
      dropped <- dropped[-back]
      kinds <- kinds[-back]
      dirs <- intersect(dirs, union(first_dirs, gb$dirs))
    }
  }
  # tick labels thinned away altogether leave an empty track: give it back
  # (an emptied kind may name the direction it ran short in, `dirs`
  # attribute: a y-axis title too long for the panels' height)
  repeat {
    gb <- .give_back(emptied(lay), state, kinds, steps)
    if (is.null(gb)) {
      break
    }
    state <- gb$state
    dropped <- c(dropped, gb$dropped)
    kinds <- c(kinds, gb$kinds)
    dirs <- union(dirs, gb$dirs)
    lay <- layout(state)
  }
  list(
    lay = lay,
    state = state,
    dropped = dropped,
    kinds = kinds,
    dirs = dirs,
    still = any(short),
    # the directions an aspect-locked panel skipped its drops in
    skipped = if (any(short)) skipped else character()
  )
}

# The give-back of the drop step of `.solve_overrun()`. The drop table
# takes the kinds of a direction in order until the panels are readable,
# the legend last, so a legend much larger than the axis rows taken before
# it can end the shortness with room to spare for them. Per direction whose
# last kind taken is a legend, the kinds taken before it come back in
# reverse drop order, up to the first that does not fit. A kind fits when
# the layout placed without it (`ops` replayed on `state0`, the state
# before the drop step) leaves the panels at `.PANEL_MIN_MM` or more in
# both directions and, in a composition, squeezes no opaque block
# (`.blocks_squeezed()`) of the layout as it stands (`lay_now`), and the
# layout leaves out nothing of its own that `lay_now` keeps (`lost(lay)`:
# tick labels thinned away, a title too long for its room). Returns
# the state and layout with the kinds given back (`kinds`) and the
# directions of the drops that stay (`dirs`), or NULL when none comes back.
.solve_give_back <- function(
  state0,
  ops,
  layout,
  tracks,
  room_of,
  panel,
  lay_now,
  blocks = NULL,
  lost = function(lay) character()
) {
  taken <- Filter(function(o) !is.na(o$kind), ops)
  if (length(taken) < 2L) {
    return(NULL)
  }
  replay <- function(without) {
    st <- state0
    for (o in ops) {
      if (!is.na(o$kind) && o$kind %in% without) {
        next
      }
      st <- o$apply(st) %||% st
    }
    st
  }
  back <- character()
  state <- NULL
  lay <- NULL
  cur <- lay_now
  cur_lost <- NULL
  for (dir in c("row", "col")) {
    ks <- vapply(
      Filter(function(o) identical(o$dir, dir), taken),
      `[[`,
      "",
      "kind"
    )
    # (only after a legend: each kind before it was taken while the panels
    # were still short, and only the legend, far larger than an axis row,
    # frees room to spare)
    if (length(ks) < 2L || !grepl("legend_", ks[length(ks)], fixed = TRUE)) {
      next
    }
    # (asked only once a direction has a kind to give back)
    if (is.null(cur_lost)) {
      cur_lost <- lost(cur)
    }
    for (k in rev(ks[-length(ks)])) {
      st <- replay(c(back, k))
      l <- layout(st)
      ext <- .panel_extent(tracks(l), room_of(l), panel)
      ok <- !.panel_short(ext[["h"]]) && !.panel_short(ext[["w"]])
      if (ok && is.function(blocks)) {
        ok <- !.blocks_squeezed(blocks, cur, l)
      }
      if (ok) {
        l_lost <- lost(l)
        ok <- !length(setdiff(l_lost, cur_lost))
      }
      # (a kind that does not fit keeps those before it out too, so what
      # goes stays a prefix of the drop order)
      if (!ok) {
        break
      }
      back <- c(back, k)
      state <- st
      lay <- l
      cur <- l
      cur_lost <- l_lost
    }
  }
  if (!length(back)) {
    return(NULL)
  }
  stay <- Filter(function(o) !o$kind %in% back, taken)
  list(
    state = state,
    lay = lay,
    kinds = back,
    dirs = unique(vapply(stay, `[[`, "", "dir"))
  )
}

# Does layout `to` leave an opaque block of a composition (`blocks`, see
# `.solve_overrun()`) short that layout `from` does not, or shorter than
# there? Asked as short before the block gives up any kind of its own, so
# a give-back never makes a nested composition or a polar cell drop its
# own rows.
.blocks_squeezed <- function(blocks, from, to) {
  for (dir in c("row", "col")) {
    was <- blocks(from, dir, names(.DROP_TABLE)[1])
    now <- blocks(to, dir, names(.DROP_TABLE)[1])
    for (b in names(now)) {
      if (!b %in% names(was) || now[[b]] < was[[b]] - 1e-6) {
        return(TRUE)
      }
    }
  }
  FALSE
}

# The kinds of the drop table that `e` names (with an optional `dirs`
# attribute naming the direction each ran short in) and that are not among
# `kinds` (gone already), given back from `state` by its `steps(state)`
# (`.solve_overrun()`): the new state, the warning labels, kinds and
# directions of what went, or NULL when nothing did.
.give_back <- function(e, state, kinds, steps) {
  gone <- setdiff(e, kinds)
  take <- Filter(function(s) (s$kind %||% "") %in% gone, steps(state))
  if (!length(take)) {
    return(NULL)
  }
  for (s in take) {
    state <- s$apply(state)
  }
  dir_of <- attr(e, "dirs")
  list(
    state = state,
    dropped = vapply(take, `[[`, "", "label"),
    kinds = vapply(take, `[[`, "", "kind"),
    dirs = vapply(
      take,
      function(s) {
        d <- if (!is.null(dir_of)) dir_of[s$kind] else NA_character_
        # (tick labels thin away along their axis: y labels on panels too
        # short for them, x labels on panels too narrow, whatever track they
        # give back)
        if (is.na(d)) {
          d <- .EMPTIED_DIR[s$kind]
        }
        if (is.na(d)) s$dir else unname(d)
      },
      ""
    )
  )
}

# --- the wrap step -------------------------------------------------------------

# The y-axis titles' wrap: a layout placed by `place(wrap)` (`wrap`: the
# widths the primary and secondary y titles wrap to, NA for one line) whose
# y title is longer than the panels it spans are tall: the title wraps to
# their height and the layout is placed again, at most three placements in
# all, since a wider title column can change the panels' height. `need_of(lay, sec)` is what the
# title needs on the placed layout (`.ytitle_need()`; NULL when that is
# not known: no page, no title). A title still too long, one that would
# take more than `.YTITLE_WRAP_MAX_LINES` lines, or one with a word longer
# than its wrap that would run off the page (`need$reach`,
# `.ytitle_verdict()`) does not fit (`lay$fit$ytitle_over`, `lay$fit$y2title_over`), which the
# track model records as overrunning (`.overrun_record()`).
.solve_ytitle_wraps <- function(place, wrap, need_of) {
  over <- c(FALSE, FALSE)
  lay <- place(wrap)
  for (pass in 1:3) {
    redo <- FALSE
    for (j in 1:2) {
      need <- if (!over[j]) need_of(lay, j == 2L)
      if (is.null(need)) {
        next
      }
      verdict <- .ytitle_verdict(need, need$room, need$reach %||% Inf)
      if (verdict == "fits") {
        next
      }
      if (verdict == "over" || pass == 3L || isTRUE(need$room <= 0)) {
        over[j] <- TRUE
        next
      }
      wrap[j] <- need$room
      redo <- TRUE
    }
    if (!redo) {
      break
    }
    lay <- place(wrap)
  }
  # (too long for the panels' height: short of height)
  lay$fit$ytitle_over <- over[1]
  lay$fit$y2title_over <- over[2]
  lay
}


# May the x tick labels of scale `sc` wrap to their ticks? Unrotated
# (`rot`), not staggered (`dodge`), on a panel whose width the grid gives in
# mm (not aspect-locked, `respect`, nor polar), with a shared scale (not
# `free`), breaks to label and labels drawn. The one rule of a plot
# (`.build_layout()`) and of an aligned composition's cells
# (`.comp_wrap_x()`): a plot with a marginal wraps like any other, its panel
# taking its share of the width beside the marginal.
.x_wrap_allowed <- function(
  sc,
  rt,
  rot,
  dodge = 1L,
  respect = FALSE,
  polar = FALSE,
  free = FALSE
) {
  isTRUE(rot == 0) &&
    dodge == 1L &&
    !isTRUE(respect) &&
    !polar &&
    !isTRUE(free) &&
    length(sc$breaks) > 0L &&
    !.is_blank(rt[["axis.text.x"]])
}

# Do the x tick labels of scale `sc`, on one line on a panel `panel_mm`
# wide, collide where they could wrap (`.x_wrap_budget()` would wrap them)?
# Labels the layout keeps on one line all the same (wrapped they would take
# too much of the height, or the box ran short) then thin by the overlap rule
# (`.axis_keep(collide = TRUE)`), rather than overprint. `top` measures a
# secondary axis's labels in their own element (`axis.text.x.top`).
.x_labels_collide <- function(sc, rt, panel_mm, rot = 0, top = FALSE) {
  el <- .x_text_el(rt, top)
  if (
    !.x_wrap_allowed(sc, rt, rot) ||
      !.axis_shows_labels(sc) ||
      .is_blank(el)
  ) {
    return(FALSE)
  }
  .any_wrap(.x_wrap_budget(
    sc,
    panel_mm,
    .tick_natural_mm(sc$labels, el),
    function() .tick_widths_mm(sc$labels, el),
    .tick_gap_mm(el)
  ))
}

# The keep mask of the x tick labels of scale `sc` wrapped to budgets
# `wrap_mm` (`.x_wrap_budget()`) on a panel `panel_mm` wide, or NULL to keep
# them all. A wrapped label breaks into lines no wider than its budget,
# except where a word is wider (one too short to hyphenate, or too long for
# `.HYPHEN_MAX_LINES` pieces): that word keeps a line of its own, and the
# label is as wide as its widest drawn line. Such labels can overlap their
# neighbours, or reach past `room` (mm beyond the panel's left and right
# edge, as for `.axis_keep()`) into a neighbouring cell; then the axis thins
# by the overlap rule (`.regular_keep()`), with each label as wide as its
# widest line and `.TICK_WRAP_GAP_MM` between labels, as the budgets keep
# them, and a label reaching past its room is left out. Labels whose widest
# lines neither overlap nor leave their room are kept as wrapped. Rich
# labels wrap as they always have.
.x_wrapped_keep <- function(sc, el, wrap_mm, panel_mm, room = c(Inf, Inf)) {
  labs <- sc$labels
  b <- suppressWarnings(as.numeric(sc$breaks))
  n <- length(b)
  if (
    !.any_wrap(wrap_mm) ||
      !is.character(labs) ||
      length(labs) != n ||
      n < 2L ||
      !isTRUE(panel_mm > 0) ||
      .is_blank(el)
  ) {
    return(NULL)
  }
  wrap_mm <- rep_len(wrap_mm, n)
  size <- .tick_widths_mm(labs, el)
  over <- FALSE
  for (i in which(is.finite(wrap_mm) & wrap_mm > 0 & size > wrap_mm)) {
    l <- .hyphenate_label(labs[[i]], el, wrap_mm[[i]])
    words <- strsplit(l, "\\s+", perl = TRUE)[[1]]
    words <- words[nzchar(words)]
    widest <- if (length(words)) {
      max(.el_strwidth(words, el, features = .TNUM))
    } else {
      0
    }
    over <- over || widest > wrap_mm[[i]] + 0.01
    size[[i]] <- max(widest, wrap_mm[[i]])
  }
  if (!over) {
    return(NULL)
  }
  dom <- suppressWarnings(range(as.numeric(sc$domain)))
  centre <- (b - dom[1]) / diff(dom) * panel_mm
  out <- centre - size / 2 < -room[1] - 1e-9 |
    centre + size / 2 > panel_mm + room[2] + 1e-9
  # (labels whose widest lines do not overlap, and none reaching out of
  # its room, are left as wrapped)
  ok <- which(is.finite(centre))
  o <- ok[order(centre[ok])]
  hit <- centre[o[-1]] - size[o[-1]] / 2 <
    centre[o[-length(o)]] + size[o[-length(o)]] / 2 - 0.01
  if (!any(hit) && !any(out, na.rm = TRUE)) {
    return(NULL)
  }
  centre[out] <- NA_real_
  # (labels exactly as wide as their budgets just touch the gap: a small
  # tolerance keeps them)
  keep <- .regular_keep(centre, size + .TICK_WRAP_GAP_MM - 0.01)
  if (all(keep | !is.finite(centre))) {
    return(NULL)
  }
  keep
}

# --- the thinning step ---------------------------------------------------------

# The tick-label keep masks of a plot's panels (`.axis_keep()`): the
# labels of a panel squeezed far below what they need thin, and
# `guide_axis(check.overlap = TRUE)` applies. `pmm` is the panel's laid-out
# size (`c(w, h)` mm) and `short` its extent even when the fixed tracks
# overrun the box (0 then; NA: unknown); `xrot` / `yrot` the tick labels'
# rotations. Every axis a panel draws thins, the secondary ones too (they
# keep the plain guide, turned only by the theme's angle). Labels
# wrapped to their ticks (`wrap_mm`, the budgets of the primary and
# secondary x axes, `.x_wrap_budget()`) are left as wrapped, unless a word
# wider than its budget makes a wrapped label overlap its neighbour
# (`.x_wrapped_keep()`). Thinned labels keep inside the room beside the panel:
# half the panel spacing towards a neighbouring panel, and
# `room` (mm, per axis the low and high side: left / right, bottom / top)
# towards the edge of the plot (`Inf`: the end-tick spacer holds them) or,
# in an aligned composition, a neighbouring cell. A shared scale draws one
# mask in every panel, so it keeps inside the tightest of them, and the last
# label of one panel keeps clear of the first label of the panel beside it
# (`.axis_keep(pair = TRUE)`) where only the panel spacing parts them.
# Returns
# `x_keep` / `y_keep` (shared scales) or `x_keep_panels` / `y_keep_panels`
# (free ones, in `built$panels` order), and `x2_keep` / `y2_keep` (or
# `x2_keep_panels` / `y2_keep_panels` for free ones); NULL
# keeps every label. The one thinning step of a plot (`.build_layout()`) and
# of an aligned composition's cells (`.comp_tick_keep()`).
.panel_keeps <- function(
  built,
  flip,
  rt,
  pmm,
  short,
  xrot,
  yrot,
  room = list(x = c(Inf, Inf), y = c(Inf, Inf)),
  wrap_mm = list(x = NA_real_, x2 = NA_real_)
) {
  wrapped <- vapply(wrap_mm[c("x", "x2")], .any_wrap, logical(1))
  names(wrapped) <- c("x", "x2")
  R <- built$fa$R
  C <- built$fa$C
  half <- c(
    x = rt[["panel.spacing.x"]] %||% rt[["panel.spacing"]] %||% 0,
    y = rt[["panel.spacing.y"]] %||% rt[["panel.spacing"]] %||% 0
  ) /
    2
  # Panels side by side are only the panel spacing apart when nothing is
  # drawn between them: a facet_wrap() with a free y scale draws a y axis
  # beside every panel, and facet_wrap() rows have each panel's strip (and,
  # with a free x scale, its x axis) between them. There the end labels of
  # neighbouring panels are not paired.
  wrap <- identical(built$fa$type, "wrap")
  pair_x <- C > 1L && !(wrap && isTRUE(built$free_y))
  pair_y <- R > 1L && !wrap
  # the room of the panel at (`r`, `c`); NA for either: a shared scale's
  side_room <- function(r, c) {
    lo_x <- if (is.na(c)) {
      if (C > 1L) half[["x"]] else Inf
    } else if (c > 1L) {
      half[["x"]]
    } else {
      Inf
    }
    hi_x <- if (is.na(c)) {
      if (C > 1L) half[["x"]] else Inf
    } else if (c < C) {
      half[["x"]]
    } else {
      Inf
    }
    lo_y <- if (is.na(r)) {
      if (R > 1L) half[["y"]] else Inf
    } else if (r < R) {
      half[["y"]]
    } else {
      Inf
    }
    hi_y <- if (is.na(r)) {
      if (R > 1L) half[["y"]] else Inf
    } else if (r > 1L) {
      half[["y"]]
    } else {
      Inf
    }
    list(
      x = pmin(c(lo_x, hi_x), room$x),
      y = pmin(c(lo_y, hi_y), room$y)
    )
  }
  # (`top`: the secondary axis, whose labels draw in `axis.text.x.top`)
  keep_x <- function(
    sc,
    rot,
    wrap,
    rm,
    pair = FALSE,
    budget = NA_real_,
    top = FALSE
  ) {
    el <- .x_text_el(rt, top)
    if (wrap) {
      keep <- .x_wrapped_keep(
        sc,
        el,
        budget,
        short[["w"]],
        rm$x
      )
      if (!is.null(keep)) {
        return(keep)
      }
    }
    .axis_keep(
      sc,
      el,
      rot,
      pmm[["w"]],
      "x",
      if (wrap) NA_real_ else short[["w"]],
      rm$x,
      collide = !wrap &&
        .x_labels_collide(sc, rt, short[["w"]], rot, top = top),
      pair = pair && !wrap
    )
  }
  keep_y <- function(sc, rot, rm, pair = FALSE) {
    .axis_keep(
      sc,
      rt[["axis.text.y"]],
      rot,
      pmm[["h"]],
      "y",
      short[["h"]],
      rm$y,
      pair = pair
    )
  }
  out <- list()
  hv <- .hv_roles(built$scales$x, built$scales$y, flip)
  shared <- side_room(NA, NA)
  panel_hv <- function(p) .hv_roles(p$x_sc, p$y_sc, flip)
  if (isTRUE(built$free_x)) {
    out$x_keep_panels <- lapply(built$panels, function(p) {
      keep_x(
        panel_hv(p)$h,
        xrot,
        wrapped[["x"]],
        side_room(p$r, p$c),
        budget = wrap_mm[["x"]]
      )
    })
  } else {
    out$x_keep <- keep_x(
      hv$h,
      xrot,
      wrapped[["x"]],
      shared,
      pair = pair_x,
      budget = wrap_mm[["x"]]
    )
  }
  if (isTRUE(built$free_y)) {
    out$y_keep_panels <- lapply(built$panels, function(p) {
      keep_y(panel_hv(p)$v, yrot, side_room(p$r, p$c))
    })
  } else {
    out$y_keep <- keep_y(hv$v, yrot, shared, pair = pair_y)
  }
  # (a free facet_grid() scale draws a secondary axis per column or row:
  # each panel's mask, as for its primary axis)
  if (!is.null(hv$h$sec)) {
    keep_x2 <- function(sc, rm, pair = FALSE) {
      keep_x(
        sc,
        .axis_rot(sc, rt[["axis.text.x.top"]]),
        wrapped[["x2"]],
        rm,
        pair,
        budget = wrap_mm[["x2"]],
        top = TRUE
      )
    }
    if (isTRUE(built$free_x)) {
      out$x2_keep_panels <- lapply(built$panels, function(p) {
        keep_x2(panel_hv(p)$h$sec, side_room(p$r, p$c))
      })
    } else {
      out$x2_keep <- keep_x2(hv$h$sec, shared, pair = pair_x)
    }
  }
  if (!is.null(hv$v$sec)) {
    keep_y2 <- function(sc, rm, pair = FALSE) {
      keep_y(sc, .axis_rot(sc, rt[["axis.text.y.right"]]), rm, pair)
    }
    if (isTRUE(built$free_y)) {
      out$y2_keep_panels <- lapply(built$panels, function(p) {
        keep_y2(panel_hv(p)$v$sec, side_room(p$r, p$c))
      })
    } else {
      out$y2_keep <- keep_y2(hv$v$sec, shared, pair = pair_y)
    }
  }
  out
}

# The direction that ran out when the thinning step leaves out every tick
# label of a kind: x labels run along the panel's width, y labels
# along its height.
.EMPTIED_DIR <- c(
  x_labels = "col",
  x_sec_labels = "col",
  y_labels = "row",
  y_sec_labels = "row"
)

# The label kinds of the drop table the thinning step can empty: each its
# label track, keep mask and per-panel keep masks (`.panel_keeps()`).
.keeps_kinds <- function() {
  list(
    x_labels = c("axis-x-labels", "x_keep", "x_keep_panels"),
    y_labels = c("axis-y-labels", "y_keep", "y_keep_panels"),
    x_sec_labels = c("axis-x2-labels", "x2_keep", "x2_keep_panels"),
    y_sec_labels = c("axis-y2-labels", "y2_keep", "y2_keep_panels")
  )
}

# Which label kinds of the drop table did the thinning step leave out
# altogether on a solved layout `lay` (its keep masks, `.panel_keeps()`)
# with track model `tk`? Per kind (`x_labels`, `y_labels`, `x_sec`,
# `y_sec`): "empty" (its labels take a track, but no label is kept), "shown"
# or "none" (no labels drawn).
.keeps_emptied <- function(lay, tk) {
  vapply(
    .keeps_kinds(),
    function(o) {
      mm <- tk$mm[tk$id == o[1]]
      if (!any(mm > 0, na.rm = TRUE)) {
        return("none")
      }
      keep <- lay[[o[2]]]
      panels <- if (!is.na(o[3])) lay[[o[3]]]
      empty <- if (!is.null(keep)) {
        !any(keep)
      } else if (length(panels)) {
        all(vapply(panels, function(k) !is.null(k) && !any(k), NA))
      } else {
        FALSE
      }
      if (empty) "empty" else "shown"
    },
    ""
  )
}

# --- a plot's drops -----------------------------------------------------------

# Has a plot's label band `kind` ("title", ...) anything to show?
.has_band <- function(labels, rt, kind) {
  lab <- labels[[kind]]
  !is.null(lab) &&
    !identical(lab, "") &&
    !.is_blank(.band_el(rt, kind))
}

# A plot's state `state` (`spec`, `built`, `rt`, `guides`: the pieces
# `.build_layout()` and the drawers read) with the drop `kind` of
# `.DROP_TABLE` left out, or NULL when it has nothing of that kind to drop.
# A band goes from the labels, a secondary axis from the trained scales,
# an axis title and tick labels into the dropped tracks (`.drop_track()`),
# and the legends of a side from the guides. `flip` and `polar` are the plot's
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
  if (what %in% c("sec", "sec_labels", "sec_title")) {
    if (is.null(sc$sec)) {
      return(NULL)
    }
    # (the trained scale whose secondary axis this is: the horizontal one is
    # y's under coord_flip())
    ch <- if (x == !flip) "x" else "y"
    sc_name <- paste0(ch, "_sc")
    # the whole axis, or its labels or its title alone
    edit <- switch(
      what,
      sec = function(s) NULL,
      sec_labels = function(s) {
        if (isTRUE(s$labels_gone) || !.axis_shows_labels(s)) {
          NULL
        } else {
          `[[<-`(s, "labels_gone", TRUE)
        }
      },
      sec_title = function(s) {
        if (is.null(s$name) || identical(s$name, "")) {
          NULL
        } else {
          `[<-`(s, "name", list(NULL))
        }
      }
    )
    new <- edit(built$scales[[ch]]$sec)
    if (what != "sec" && is.null(new)) {
      return(NULL)
    }
    built$scales[[ch]]["sec"] <- list(new)
    for (i in seq_along(built$panels)) {
      ps <- built$panels[[i]][[sc_name]]$sec
      if (!is.null(ps)) {
        built$panels[[i]][[sc_name]]["sec"] <- list(
          if (what != "sec") edit(ps) %||% ps
        )
      }
    }
    state$built <- built
    return(state)
  }
  el <- paste0(
    if (what == "title") "axis.title." else "axis.text.",
    if (x) "x" else "y"
  )
  if (.is_blank(.rt_dropping(rt, state$dropped_tracks)[[el]])) {
    return(NULL)
  }
  if (what == "title" && (is.null(sc$name) || identical(sc$name, ""))) {
    return(NULL)
  }
  if (what == "labels" && !.axis_shows_labels(sc)) {
    return(NULL)
  }
  if (what == "title") {
    # (kept in the plan's dropped tracks, which the layout measures as
    # absent and the drawers skip: the theme is the user's, and the
    # secondary axis's title keeps inheriting its element)
    return(.drop_track(state, if (x) "axis-x-title" else "axis-y-title"))
  }
  # (the ticks go with the labels, `.DROPPED_ELEMENTS`, so the axis gives
  # back its whole track rather than keep the room of ticks that would
  # point out into it)
  .drop_track(state, if (x) "axis-x-labels" else "axis-y-labels")
}

# The theme elements a dropped track leaves out: tick labels go with their
# ticks, and a polar panel too small for its angle labels leaves out its
# radius labels too (`.plan_solve()`). The theme stays the user's; the layout
# and the drawers read it through `.rt_dropping()`.
.DROPPED_ELEMENTS <- list(
  "axis-x-labels" = c(
    "axis.text.x",
    "axis.ticks.x.bottom",
    "axis.minor.ticks.x.bottom"
  ),
  "axis-y-labels" = c(
    "axis.text.y",
    "axis.ticks.y.left",
    "axis.minor.ticks.y.left"
  ),
  "polar-labels" = c("axis.text.x", "axis.text.y")
)

# Resolved theme `rt` as the layout and the drawers read it once the tracks
# `dropped` are left out: the elements they draw (`.DROPPED_ELEMENTS`) blank.
.rt_dropping <- function(rt, dropped) {
  for (id in intersect(dropped, names(.DROPPED_ELEMENTS))) {
    for (el in .DROPPED_ELEMENTS[[id]]) {
      rt[[el]] <- element_blank()
    }
  }
  rt
}

# The plot `state` with track `id` (`.plan_tracks()`) left out: added to its
# dropped tracks (`state$dropped_tracks`), or NULL when it was left out
# already.
.drop_track <- function(state, id) {
  if (id %in% state$dropped_tracks) {
    return(NULL)
  }
  state$dropped_tracks <- c(state$dropped_tracks, id)
  state
}

# Is track `id` among the tracks the layout solve left out (`dropped`, the
# plan's or the layout's `dropped_tracks`)?
.track_dropped <- function(dropped, id) id %in% dropped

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
      give_back = isTRUE(.DROP_TABLE[[kind]]$give_back),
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

# The layout solve of a plot (`.solve_overrun()`) from its first layout
# `lay` and `state` (`spec`, `built`, `rt`, `guides`, `wrap_x`,
# `dropped_tracks`), placed by `layout(state)` on a box whose content is
# `room` mm (`c(w, h)`): the plot's own solve (`.plan_solve()`), and the
# date-break fit's provisional layout of it (`.axis_fit_panel_mm()`), so
# the panel fitted is the one drawn. `flip` and `polar` are the plot's
# coordinate flags, `box` names the box in the warning.
.solve_plot_overrun <- function(
  lay,
  state,
  layout,
  room,
  flip,
  polar = FALSE,
  box = "plot"
) {
  .solve_overrun(
    lay,
    state,
    layout = layout,
    tracks = .plan_tracks,
    room = room,
    unwrap = function(st, lay) {
      if (st$wrap_x && (.any_wrap(lay$xwrap_mm) || .any_wrap(lay$x2wrap_mm))) {
        st$wrap_x <- FALSE
        st
      }
    },
    steps = function(st) .plot_drop_steps(st, flip, polar, box),
    # (a wrapped strip follows the panel width, which a drop can change)
    jump = function(lay) !is.finite(lay$strip_wrap_mm %||% NA_real_),
    # a legend that runs off the page even wrapped or whose key columns
    # would squeeze the panels goes first
    first = function(lay) .overrun_kinds(.plan_tracks(lay), legends = TRUE),
    # tick labels thinned away altogether, and what the measure found
    # overrunning its room even wrapped (the track model's `overrun`: a
    # y-axis title too long for the panels' height, an x-axis title too
    # long for its room or too tall wrapped, a legend that runs off the
    # page), each in the direction it ran short in
    emptied = function(lay) {
      tk <- .plan_tracks(lay)
      e <- .keeps_emptied(lay, tk)
      over <- .overrun_kinds(tk)
      out <- union(names(e)[e == "empty"], over)
      dirs <- attr(over, "dirs")
      if (length(dirs)) structure(out, dirs = dirs) else out
    }
  )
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

# The name the warning gives a dropped track `kind` (`.DROP_TABLE`, a
# composition's own "fig_caption" / "fig_subtitle" / "fig_title", or a polar
# panel's "angle_labels"): the
# figure's bands, the rows of a composition's cells (`box = "cell"`), an
# inset's, a mark plot's or a sparkline's, or a plot's. Under
# `coord_flip()` (`flip`) the axis rows are named for the horizontal and
# vertical axes.
.overrun_label <- function(kind, flip = FALSE, box = "plot") {
  if (startsWith(kind, "fig_")) {
    k <- sub("^fig_", "", kind)
    return(paste("figure", .DROP_TABLE[[k]]$one %||% k))
  }
  d <- .DROP_TABLE[[kind]]
  one <- if (flip && !is.null(d$flip)) d$flip else d$one
  # (a polar panel's angle labels take no track: they go when the panel is
  # too small for them)
  if (identical(kind, "angle_labels")) {
    one <- "angle labels"
  }
  # (with the radius labels)
  if (identical(kind, "polar_labels")) {
    one <- "angle and radius labels"
  }
  # (facet strip labels take no track of their own either: they go when
  # the panels have almost no room and a label is longer than its strip)
  if (identical(kind, "strip_labels")) {
    one <- "strip labels"
  }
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
    "secondary y-axis title" = "secondary y-axis titles",
    "secondary vertical axis title" = "secondary vertical axis titles",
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
# `ok = FALSE`: the compile is unwinding from an error, which a warning
# turned into an error (`options(warn = 2)`) would hide: say nothing.
.overrun_flush <- function(coll, ok = TRUE) {
  if (isTRUE(ok) && length(coll$caps)) {
    .flush_time_caps(coll)
  }
  # (nothing left out but an aspect-locked panel that skipped its drops
  # still says it has almost no room, once)
  if (
    !isTRUE(ok) ||
      is.null(coll) ||
      (!length(coll$dropped) && !isTRUE(coll$still))
  ) {
    return(invisible())
  }
  .warn_overrun_drops(
    .overrun_group(unique(coll$dropped)),
    isTRUE(coll$still),
    coll$where
  )
  invisible()
}

# The dropped rows `dropped` (warning names, `.overrun_label()`) grouped by
# the box they were dropped from, in the order each box first gave one up,
# each box's in the order it gave them up: a warning covering a
# composition's cells and an inset names the cells' rows together, not
# interleaved with the inset's. (A composition's own bands and its cells'
# rows are one box, in the drop table's order.)
.overrun_group <- function(dropped) {
  box <- sub(" .*$", "", dropped)
  box[box == "figure"] <- "cell"
  box[!box %in% c("cell", "inset", "mark", "sparkline")] <- ""
  dropped[order(match(box, unique(box)))]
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
  dirs = "row",
  skipped = character()
) {
  if (!length(dropped)) {
    # (an aspect-locked panel that skipped its drops still says it has
    # almost no room: into the compile's collection too, so a composition's
    # cells or an animation's keyframes say it once)
    if (still && length(skipped)) {
      where <- paste(box, skipped, sep = ":")
      if (!.ctx_add_overrun(.ctx_compile(), character(), TRUE, where)) {
        .warn_overrun_drops(character(), TRUE, where)
      }
    }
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
  if (!length(dropped)) {
    # (nothing left out: an aspect-locked panel that leaving labels out
    # would hardly grow)
    cli::cli_warn(c(
      "Not enough {room(dir)} for the panels: they have almost no room.",
      i = paste0(
        "Their aspect ratio keeps them small; leaving labels out would ",
        "hardly grow them. Make ",
        paste(what, collapse = ", or "),
        if (length(what) > 1L) ",",
        " to give them room."
      )
    ))
    return(invisible())
  }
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
