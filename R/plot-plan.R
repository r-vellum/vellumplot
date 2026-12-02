#' @include classes.R compile-layout.R seam.R scope.R context.R
NULL

#' The plot plan: one plot measured once, then drawn
#'
#' A plot is drawn in two steps. `.plan_plot()` measures it: it sets up the
#' coordinate system (projecting an sf map), builds and trains the panels,
#' lays out the plot's grid (`.build_layout()`), and solves it on the box the
#' plot is drawn into (collecting per-panel legends that would squeeze the
#' panels, un-wrapping long x labels and then dropping optional rows while the
#' panels are too short, VP-197). `.draw_planned()` then pushes the plot's
#' grid and draws every piece into the track the plan gave it. Nothing is
#' measured while drawing: the drawers read track indices, wrap budgets and
#' keep masks off the plan.
#'
#' **The plan object** (class `vellumplot_plot_plan`) is a list. Besides what
#' the drawers read (`spec`, `built`, `rt`, `co`, `guides`, `flip`, `polar`,
#' `trans`, the shared horizontal and vertical scales `hshared` / `vshared`,
#' the role pickers `hscale` / `vscale`, the coord_trans axis warps `warp_h` /
#' `warp_v`, `plot_sketch`, `panel_clip`, `scope`, and `ctx`, the plot
#' context the plot draws in), it holds:
#'
#' * `lay`: the solved layout (`.build_layout()`): the width and height
#'   track vectors and the index of every role's track.
#' * `tracks`: the track model (`.plan_tracks()`), one row per track of
#'   `lay`, below.
#' * `insets`: where each inset aligned to this plot goes (`span`, the rows
#'   and columns of the grid it covers, and `mm`, their size on the box), for
#'   a one-plot composition's insets (VP-127).
#' * `content_fit`: an aspect-locked plot's content box (`.content_fit()`,
#'   VP-120), NULL for a free aspect.
#' * `page`: the box (inches) the plot is solved on, `dropped`: the optional
#'   rows it gave up, `aligned`: whether it is an aligned composition cell's
#'   plan (below).
#'
#' **The track model.** Every width and height track of the plot's grid is
#' one row of `tracks`, a data frame with these columns:
#'
#' * `id`: the track's stable name. The same role has the same id in every
#'   plot, so a composition can match the tracks of its cells across a row or
#'   column (R-19): `tag`, `title`, `subtitle`, `caption`;
#'   `legend-left` / `-right` / `-top` / `-bottom`; `legend-panel-col-<c>` /
#'   `legend-panel-row-<r>` (per-panel legends); `axis-y-title`,
#'   `axis-y-labels` (`axis-y-labels-<c>` per panel column for free y
#'   scales), `axis-x-labels` (`axis-x-labels-<r>`), `axis-x-title`,
#'   `axis-x2-title`, `axis-x2-labels`, `axis-y2-labels`, `axis-y2-title`
#'   (secondary axes); `strip-col`, `strip-row`, `strip-wrap-<r>` (facet
#'   strips); `panel-col-<c>`, `panel-row-<r>` (the panel grid); `gap-col-<k>`
#'   / `gap-row-<k>` (the panel spacing, one track per gap);
#'   `marginal-top` / `marginal-right` and their gaps `gap-marginal-top` /
#'   `gap-marginal-right`; `spacer-top` / `-right` / `-bottom` / `-left`
#'   (end-tick overhang spacers, VP-138).
#' * `dir` (`"col"` or `"row"`) and `index`: where the track sits in
#'   `lay$widths` / `lay$heights`.
#' * `draws`: what is drawn in it (`"panel"`, `"x tick labels"`, `"legend"`,
#'   `"gap"`, ...).
#' * `mm`: its measured size, NA for a `null` (flexible) track, whose `null`
#'   weight is `null`.
#' * `drop`: its drop priority when the panels are too short (1 goes first,
#'   `.OVERRUN_DROPS`), NA for a track that is never dropped.
#' * `natural_mm`: its size without wrapping (NA when the track is or may
#'   be wrapped, or is flexible); `min_mm`: the least size it may keep (0 for a droppable
#'   track, `.PANEL_MIN_MM` for a panel row, NA where today's code sets
#'   none).
#' * `wrap`: what wraps in it (`"x-labels"`, `"strip"`, `"band"`, NA) and
#'   `wrapped` whether it is wrapped now (NA for a title band on a known
#'   width, which wraps when its text needs it, unrecorded); `thin`: whether
#'   its tick labels thin when squeezed (VP-189).
#'
#' These are the inputs the one layout solve of R-20 will read; the plan
#' records them only where today's code already knows them. The drawers read
#' the role indices of `lay`, not `tracks`.
#'
#' **Aligned composition cells.** An aligned composition still measures its
#' cells the old way until R-19 merges their plans: `aligned = TRUE` plans a
#' cell on no page, without the coordinate set-up, the layer z order, the
#' sketch default, the marginal tracks (VP-245) and the overrun solve (the
#' composition solves its own grid), and draws it through
#' `.draw_subplot_aligned()`. It is the same object, read through the same
#' accessors (`.plan_size()`), and `.plan_relayout()` keeps its tracks in step
#' when the composition rebuilds its layout.
#' @name vellumplot-plot-plan
#' @keywords internal
#' @noRd
NULL

# Measure one plot (see above). `scope` names what it draws (R/scope.R);
# `ctx` is the compile context it is measured in, or the plot context of the
# host a plot drawn as a mark sits in (required, NULL outside a compile).
# `page` is the box (inches, w / h) the plot is drawn into when it is not its
# own (a composition cell), `frozen_scales` an animation's trained scales,
# `collected` the keys of the guides its composition collected (VP-152),
# which it leaves out, and `insets` the insets of a one-plot composition
# aligned to it (`list(insets, which, box_mm, scopes)`, VP-127).
# `aligned = TRUE` plans an aligned composition cell (see above).
.plan_plot <- function(
  spec,
  scope = .scope_root(),
  ctx,
  page = NULL,
  frozen_scales = NULL,
  collected = NULL,
  insets = NULL,
  aligned = FALSE
) {
  if (aligned) {
    return(.plan_aligned_cell(spec, scope, ctx))
  }
  drop_collected <- function(guides) {
    if (!length(collected)) {
      return(guides)
    }
    Filter(function(g) !.guide_key(g) %in% collected, guides)
  }
  # Non-column single-value symbols are settings, not mappings (VP-126).
  spec <- .settle_constants(spec)
  spec0 <- spec # as the user wrote it, for the alt text
  if (!length(spec@layers)) {
    cli::cli_abort(
      "Nothing to draw: add a layer with {.fn mark_point} / {.fn mark_line}."
    )
  }
  # The plot's own draw context (R/context.R), in the compile's: its
  # interaction (keys for the mark emitter), its scope (for the drawers and
  # emitters that read it, `.plot_scope()`), its page, and its theme's default
  # mark colours (`theme(geom = element_geom())`, read by the mark emitters
  # and legend keys through `.geom_paint()`). A plot drawn inside another one
  # (an inset sub-plot via `.emit_grob`) gets its own, so the outer plot's is
  # untouched; the compile's provenance keeps accumulating. The panels are
  # built in it, and `.draw_planned()` draws in it.
  pctx <- .plot_ctx(ctx, spec, scope)
  old_ctx <- .ctx_bind(pctx)
  on.exit(.ctx_bind(old_ctx), add = TRUE)
  # Draw-order bands: layers sort by `z` (stable — insertion order within a band).
  # Ordinary marks all sit at z = 0 (unchanged); graph marks fix edges (1) under
  # edge labels (2) under nodes (3) under node labels (4) regardless of pipe order.
  zz <- vapply(spec@layers, function(l) l@z, integer(1))
  if (any(zz != 0L)) {
    # Remember each layer's position in the user's spec: provenance names a
    # layer's own `data =` by it ("layer:<i>"), and `provenance_payload()` looks
    # the table up in `x@layers`, which is not z-sorted.
    for (k in seq_along(spec@layers)) {
      attr(spec@layers[[k]], "vp_spec_index") <- k
    }
    spec@layers <- spec@layers[order(zz, seq_along(zz))]
  }
  # Clip the panel unless *every* layer is a boundary mark (a pure graph plot,
  # whose decorations legitimately extend past the bbox). A mixed plot still
  # clips: `.dp_draw_panels` draws its boundary marks in an unclipped overlay, so
  # one inset near the edge no longer un-clips the ordinary marks. (A plain plot
  # has no boundary marks, so this stays TRUE -- unchanged.)
  panel_clip <- !all(vapply(
    spec@layers,
    function(l) l@mark %in% .BOUNDARY_MARKS,
    logical(1)
  ))
  rt <- .resolve_theme(.theme_of(spec))

  sfc <- .plan_coord(spec)
  spec <- sfc$spec
  co <- sfc$co

  .check_layout_mark_solo(spec)

  built <- .build_panels(spec, frozen_scales = frozen_scales)
  built$sf_geographic <- sfc$sf_geographic
  built$sf_crs <- sfc$sf_crs

  .check_marginal_compat(spec, built, co, rt)
  # Reserved resolved-theme keys: `.sketch` / `.interactive` are injected into the
  # resolved theme `rt` as a per-plot transport, but they are NOT theme members --
  # they come from the spec, not from theme(), so they bypass the theme tree
  # (absent from .DRAWN_LEAVES / .SETTINGS_DEFAULTS). The contract: reserved keys
  # carry a leading dot and are documented here, so a
  # drawer reading one is never confused with a real theme leaf. Read by the guide
  # drawers in compile-guides.R.
  #
  # Plot-wide hand-drawn default (from theme_sketch()); mark emitters fall back
  # to it when a layer sets no sketch of its own, and legend keys read it from
  # `rt` so they match a hand-drawn plot.
  plot_sketch <- .theme_sketch_default(spec)
  rt[[".sketch"]] <- plot_sketch
  # Interactivity: when any layer declares it, discrete legend swatches are tagged
  # (a keyed, hoverable element per series) so a host can highlight/select a whole
  # series from the legend. Read by the guide drawers (see `.tag_legend_swatch`).
  rt[[".interactive"]] <- .spec_interactive(spec)
  guides <- drop_collected(.facet_legend_guides(built))
  # coord_flip swaps which trained scale drives the horizontal vs vertical axis.
  flip <- identical(co@kind, "flip")
  polar <- identical(co@kind, "polar")
  trans <- identical(co@kind, "trans")
  # A geometry clip/mask is applied only in the cartesian panel branch; warn if
  # one was set under a coordinate system that cannot carry it.
  if (!is.null(spec@clip) && (polar || trans)) {
    cli::cli_warn(
      "{.fn clip_to} / {.fn set_mask} are only applied under cartesian coordinates; ignoring here."
    )
  }
  hscale <- function(p) .hv_roles(p$x_sc, p$y_sc, flip)$h # horizontal (bottom)
  vscale <- function(p) .hv_roles(p$x_sc, p$y_sc, flip)$v # vertical (left)
  # coord_trans warps the display of the horizontal/vertical axes (no flip under
  # trans, so h = x, v = y). The axis drawers get break/domain-warped scale copies
  # (labels kept); marks warp via the per-panel context built in the panel loop.
  tfx <- if (trans) .resolve_coord_trans(co@xtrans, "x") else NULL
  tfy <- if (trans) .resolve_coord_trans(co@ytrans, "y") else NULL
  warp_h <- function(sc) if (trans) .warp_scale(sc, tfx) else sc
  warp_v <- function(sc) if (trans) .warp_scale(sc, tfy) else sc
  .check_coord_trans_marks(spec, co)
  .check_sec_axis_compat(spec, built, flip, polar, trans, co@kind == "sf")
  # The layout is solved on the box the plot is drawn into: a composition
  # cell's, not the plot's own `width` / `height`, so tick labels and strips
  # wrap to the cell's width and a squeezed panel's labels thin (VP-188,
  # VP-189), and legends and strips are capped by the cell's height.
  # (a cell with no room left is a zero box, not the plot's own size)
  in_box <- length(page) == 2L && all(is.finite(page)) && all(page >= 0)
  page_w <- if (in_box) page[1] else spec@width
  page_h <- if (in_box) page[2] else spec@height
  wrap_x <- TRUE
  relayout <- function() {
    .build_layout(
      built,
      guides,
      spec@labels,
      rt,
      flip,
      co,
      spec@marginal,
      page_height = page_h,
      page_width = page_w,
      wrap_x = wrap_x
    )
  }
  lay <- relayout()
  # Legends beside (or above / below) each facet panel (`position = "panel"`)
  # that would leave the panels too narrow (or too short) on this page are
  # collected into the plot's legend instead, titled "title (panel)" (VP-59,
  # VP-62).
  if (isTRUE(lay$panel_legends_squeeze)) {
    vertical <- lay$panel_legends$side %in% c("top", "bottom")
    cli::cli_inform(c(
      if (vertical) {
        "Collecting the per-panel legends: above or below each panel they would leave the panels shorter than {(.PANEL_LEGEND_MIN_MM)} mm."
      } else {
        "Collecting the per-panel legends: beside each panel they would leave the panels narrower than {(.PANEL_LEGEND_MIN_MM)} mm."
      },
      i = if (vertical) {
        "Make the plot taller, or place the legends with {.code guide_legend(position = )}."
      } else {
        "Make the plot wider, or place the legends with {.code guide_legend(position = )}."
      }
    ))
    guides <- drop_collected(.facet_legend_guides(built, collect = TRUE))
    lay <- relayout()
  }
  # Fixed rows (title bands, axis rows, strips) that leave the panels too
  # short on this page would squeeze them away and push the x axis and
  # caption off it. Instead the long x labels stop wrapping (they thin), and
  # then the optional rows are dropped, one at a time, until the panels get
  # `.PANEL_MIN_MM` (VP-197).
  dropped <- character()
  while (.panel_short(.lay_panel_h_mm(lay, page_w, page_h, rt))) {
    if (wrap_x && (.any_wrap(lay$xwrap_mm) || .any_wrap(lay$x2wrap_mm))) {
      wrap_x <- FALSE
      lay <- relayout()
      next
    }
    d <- .drop_overrun_row(spec, built, rt, flip, polar)
    if (is.null(d)) {
      break
    }
    spec <- d$spec
    built <- d$built
    rt <- d$rt
    dropped <- c(dropped, d$dropped)
    lay <- relayout()
  }
  if (length(dropped)) {
    .overrun_report(
      unname(vapply(
        dropped,
        .overrun_label,
        "",
        flip = flip,
        cell = .scope_is_cell(scope)
      )),
      .panel_short(.lay_panel_h_mm(lay, page_w, page_h, rt))
    )
  }
  shared_hv <- .hv_roles(built$scales$x, built$scales$y, flip)
  # The panel's mm size, for emitters that fit text to it (VP-148): on the box
  # the plot is drawn into when the caller knows it (`page`, inches: a
  # composition cell), else on the plot's own page.
  .ctx_set_panel_mm(
    pctx,
    .lay_panel_mm(lay, page %||% c(spec@width, spec@height), rt)
  )
  structure(
    list(
      spec = spec,
      spec0 = spec0,
      scope = scope,
      ctx = pctx,
      rt = rt,
      co = co,
      built = built,
      guides = guides,
      flip = flip,
      polar = polar,
      trans = trans,
      plot_sketch = plot_sketch,
      panel_clip = panel_clip,
      hshared = shared_hv$h,
      vshared = shared_hv$v,
      hscale = hscale,
      vscale = vscale,
      warp_h = warp_h,
      warp_v = warp_v,
      lay = lay,
      tracks = .plan_tracks(lay),
      insets = .plan_insets(lay, rt, insets),
      # an aspect-locked plot's content box, for vellum::scene_inset()
      # (VP-120)
      content_fit = .content_fit(lay, rt),
      page = c(page_w, page_h),
      dropped = dropped,
      aligned = FALSE
    ),
    class = "vellumplot_plot_plan"
  )
}

# An aligned composition cell's plan (`.plan_plot(aligned = TRUE)`): measured
# at the compile level with no plot's draw state, on no page; the composition
# wraps, thins and drops on its own grid (`.draw_composition()`).
.plan_aligned_cell <- function(spec, scope, ctx) {
  old_ctx <- .ctx_bind(.ctx_compile(ctx))
  on.exit(.ctx_bind(old_ctx), add = TRUE)
  spec <- .settle_constants(spec)
  rt <- .resolve_theme(.theme_of(spec))
  # keyed legend swatches for an interactive cell, as a single plot sets
  rt[[".interactive"]] <- .spec_interactive(spec)
  built <- .build_panels(spec)
  guides <- .facet_legend_guides(built)
  co <- .coord_of(spec)
  flip <- identical(co@kind, "flip")
  polar <- identical(co@kind, "polar")
  trans <- identical(co@kind, "trans")
  # secondary axes only where a single plot draws them (VP-199)
  .check_sec_axis_compat(spec, built, flip, polar, trans, co@kind == "sf")
  lay <- .build_layout(built, guides, spec@labels, rt, flip, co)
  shared_hv <- .hv_roles(built$scales$x, built$scales$y, flip)
  structure(
    list(
      spec = spec,
      scope = scope,
      rt = rt,
      co = co,
      built = built,
      guides = guides,
      flip = flip,
      polar = polar,
      trans = trans,
      hshared = shared_hv$h,
      vshared = shared_hv$v,
      lay = lay,
      tracks = .plan_tracks(lay),
      page = NULL,
      dropped = character(),
      aligned = TRUE
    ),
    class = "vellumplot_plot_plan"
  )
}

# A plan whose layout its composition rebuilt after changing its spec, built
# panels or theme (an aligned cell giving up a row, VP-197), with its tracks
# in step.
.plan_relayout <- function(plan) {
  plan$lay <- .build_layout(
    plan$built,
    plan$guides,
    plan$spec@labels,
    plan$rt,
    plan$flip,
    plan$co
  )
  plan$tracks <- .plan_tracks(plan$lay)
  plan
}

# sf layers: an sf mark implies a map coordinate system. If the user did not ask
# for coord_sf() explicitly, adopt it (matching geom_sf's auto-add) so the map is
# aspect-locked. Reproject every sf layer to the target CRS before training, and
# record whether that CRS is geographic (for the aspect ratio). Returns the
# (possibly coord-adopted, reprojected) spec plus the resolved coord and sf facts.
.plan_coord <- function(spec) {
  co <- .coord_of(spec)
  sf_geographic <- FALSE
  sf_crs <- NULL
  if (.has_sf_layer(spec) && identical(co@kind, "cartesian")) {
    spec@coord <- CoordSpec(kind = "sf", xlim = co@xlim, ylim = co@ylim)
    co <- spec@coord
  }
  if (identical(co@kind, "sf")) {
    proj <- .project_sf_data(spec)
    spec <- proj$spec
    sf_geographic <- proj$geographic
    sf_crs <- proj$crs
  }
  list(spec = spec, co = co, sf_geographic = sf_geographic, sf_crs = sf_crs)
}

# Where each inset of a one-plot composition aligned to this plot goes
# (`insets`, see `.plan_plot()`): per inset index, the rows and columns of the
# plot's grid it covers (`.inset_span()`) and their mm size on the box
# (`.inset_span_mm()`), NULL without insets.
.plan_insets <- function(lay, rt, insets) {
  if (is.null(insets)) {
    return(NULL)
  }
  out <- vector("list", length(insets$insets))
  for (k in insets$which) {
    span <- .inset_span(lay, insets$insets[[k]]$align_to)
    out[[k]] <- list(
      span = span,
      mm = .inset_span_mm(lay, rt, span, insets$box_mm)
    )
  }
  out
}

# The drop priority of each optional row's track (`.OVERRUN_DROPS`: the
# caption goes first).
.TRACK_DROP <- c(
  caption = 1L,
  subtitle = 2L,
  title = 3L,
  `axis-x2-title` = 4L,
  `axis-x2-labels` = 4L,
  `axis-x-title` = 5L,
  `axis-x-labels` = 6L
)

# The track model of a solved layout `lay` (see above): one row per width
# and height track, named by role.
.plan_tracks <- function(lay) {
  nc <- length(lay$widths)
  nr <- length(lay$heights)
  cid <- rep(NA_character_, nc)
  cdraw <- rep(NA_character_, nc)
  rid <- rep(NA_character_, nr)
  rdraw <- rep(NA_character_, nr)
  name_col <- function(idx, id, draws) {
    ok <- !is.na(idx) & idx > 0L
    cid[idx[ok]] <<- id[ok]
    cdraw[idx[ok]] <<- draws
  }
  name_row <- function(idx, id, draws) {
    ok <- !is.na(idx) & idx > 0L
    rid[idx[ok]] <<- id[ok]
    rdraw[idx[ok]] <<- draws
  }
  R <- lay$R
  C <- lay$C
  per <- function(stem, idx) {
    if (length(unique(idx)) > 1L) paste0(stem, "-", seq_along(idx)) else stem
  }
  # spacers first: the role tracks overwrite nothing of theirs
  sp <- lay$spacer %||% c(t = 0, r = 0, b = 0, l = 0)
  if (sp[["t"]] > 0) {
    name_row(1L, "spacer-top", "spacer")
  }
  if (sp[["b"]] > 0) {
    name_row(nr, "spacer-bottom", "spacer")
  }
  if (sp[["l"]] > 0) {
    name_col(1L, "spacer-left", "spacer")
  }
  if (sp[["r"]] > 0) {
    name_col(nc, "spacer-right", "spacer")
  }
  name_col(lay$panel_col, paste0("panel-col-", seq_len(C)), "panel")
  name_row(lay$panel_row, paste0("panel-row-", seq_len(R)), "panel")
  ylab <- unique(lay$ylabels_col)
  name_col(ylab, per("axis-y-labels", ylab), "y tick labels")
  xlab <- unique(lay$xlabels_row)
  name_row(xlab, per("axis-x-labels", xlab), "x tick labels")
  name_col(lay$ytitle_col, "axis-y-title", "y-axis title")
  name_row(lay$xtitle_row, "axis-x-title", "x-axis title")
  name_col(lay$y2labels_col, "axis-y2-labels", "secondary y tick labels")
  name_col(lay$y2title_col, "axis-y2-title", "secondary y-axis title")
  name_row(lay$x2labels_row, "axis-x2-labels", "secondary x tick labels")
  name_row(lay$x2title_row, "axis-x2-title", "secondary x-axis title")
  name_row(lay$wrapstrip_row, paste0("strip-wrap-", seq_len(R)), "strip")
  name_row(lay$colstrip_row, "strip-col", "strip")
  name_col(lay$rowstrip_col, "strip-row", "strip")
  if (!is.na(lay$marg_top_row)) {
    name_row(lay$marg_top_row, "marginal-top", "marginal")
    name_row(lay$marg_top_row + 1L, "gap-marginal-top", "gap")
  }
  if (!is.na(lay$marg_right_col)) {
    name_col(lay$marg_right_col, "marginal-right", "marginal")
    name_col(lay$marg_right_col - 1L, "gap-marginal-right", "gap")
  }
  for (sd in c("left", "right")) {
    name_col(lay$legend_cols[[sd]], paste0("legend-", sd), "legend")
  }
  for (sd in c("top", "bottom")) {
    name_row(lay$legend_rows[[sd]], paste0("legend-", sd), "legend")
  }
  pl <- lay$panel_legends
  if (!is.null(pl)) {
    name_col(pl$cols, paste0("legend-panel-col-", seq_along(pl$cols)), "legend")
    name_row(pl$rows, paste0("legend-panel-row-", seq_along(pl$rows)), "legend")
  }
  name_row(lay$tag_row, "tag", "tag")
  name_row(lay$title_row, "title", "title")
  name_row(lay$subtitle_row, "subtitle", "subtitle")
  name_row(lay$caption_row, "caption", "caption")
  # what is left is the spacing between panels, one track per gap
  gaps <- function(id, draw) {
    k <- which(is.na(id))
    id[k] <- if (length(k)) paste0(draw, "-", seq_along(k))
    id
  }
  cdraw[is.na(cid)] <- "gap"
  rdraw[is.na(rid)] <- "gap"
  cid <- gaps(cid, "gap-col")
  rid <- gaps(rid, "gap-row")
  one <- function(units, id, draws, dir) {
    n <- length(units)
    # One `format()` of the track vector gives each track's kind: a plain
    # `null` weight (as `.null_weight()` reads it) or a plain mm size; any
    # other unit is converted on its own.
    f <- format(units)
    num <- "^[0-9.eE+-]+"
    weight <- ifelse(
      grepl(paste0(num, "null$"), f),
      suppressWarnings(as.numeric(sub("null$", "", f))),
      0
    )
    # (the value itself, not its formatted digits)
    plain <- grepl(paste0(num, "mm$"), f)
    mm <- rep(NA_real_, n)
    mm[plain] <- unclass(units)$value[plain]
    for (i in which(!plain & weight == 0)) {
      mm[i] <- tryCatch(
        vellum::vl_convert(units[i], "mm"),
        error = function(e) {
          NA_real_
        }
      )
    }
    stem <- sub("-[0-9]+$", "", id)
    drop <- unname(.TRACK_DROP[stem])
    wrap <- rep(NA_character_, n)
    wrapped <- rep(FALSE, n)
    wrap[stem == "axis-x-labels"] <- "x-labels"
    wrapped[stem == "axis-x-labels"] <- .any_wrap(lay$xwrap_mm)
    wrap[stem == "axis-x2-labels"] <- "x-labels"
    wrapped[stem == "axis-x2-labels"] <- .any_wrap(lay$x2wrap_mm)
    wrap[stem %in% c("strip-wrap", "strip-col")] <- "strip"
    wrapped[stem %in% c("strip-wrap", "strip-col")] <- is.finite(
      lay$strip_wrap_mm %||% NA_real_
    )
    wrap[stem %in% c("title", "subtitle", "caption")] <- "band"
    # (a band wraps to the box width when its text needs it, which the
    # layout does not record: unknown on a known width, else one line)
    wrapped[stem %in% c("title", "subtitle", "caption")] <- if (
      is.finite(lay$band_w %||% NA_real_)
    ) {
      NA
    } else {
      FALSE
    }
    min_mm <- rep(NA_real_, n)
    min_mm[!is.na(drop)] <- 0
    if (dir == "row") {
      min_mm[stem == "panel-row"] <- .PANEL_MIN_MM
    }
    list(
      id = id,
      dir = rep(dir, n),
      index = seq_len(n),
      draws = draws,
      mm = mm,
      null = weight,
      drop = drop,
      natural_mm = ifelse(is.na(wrapped) | wrapped | weight > 0, NA_real_, mm),
      min_mm = min_mm,
      wrap = wrap,
      wrapped = wrapped,
      thin = stem %in%
        c("axis-x-labels", "axis-y-labels")
    )
  }
  cols <- one(lay$widths, cid, cdraw, "col")
  rows <- one(lay$heights, rid, rdraw, "row")
  out <- Map(c, cols, rows)
  # (a plain data frame, built without `data.frame()`'s checks: one row per
  # track, columns as above)
  structure(out, class = "data.frame", row.names = .set_row_names(nc + nr))
}

# The size (a vellum unit) of the first of the tracks `id` a plan has, read
# off its layout, or 0 mm when it has none of them.
.plan_size <- function(plan, id) {
  tk <- plan$tracks
  hit <- match(id, tk$id)
  hit <- hit[!is.na(hit)]
  if (!length(hit)) {
    return(vellum::vl_unit(0, "mm"))
  }
  k <- hit[1]
  units <- if (tk$dir[k] == "col") plan$lay$widths else plan$lay$heights
  units[tk$index[k]]
}
