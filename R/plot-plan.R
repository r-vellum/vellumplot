#' @include classes.R compile-layout.R seam.R scope.R context.R
NULL

#' The plot plan: one plot measured once, then drawn
#'
#' A plot is drawn in two steps. `.plan_plot()` measures it, in two halves:
#' `.plan_build()` sets up the coordinate system (projecting an sf map) and
#' builds and trains the panels; `.plan_solve()` lays out the plot's grid
#' (`.build_layout()`) and solves it on the box the plot is drawn into
#' (collecting per-panel legends that would squeeze the panels, then the
#' layout solve of R/layout-solve.R: wrap, end-tick spacers, un-wrapping and
#' dropping optional tracks while the panels are too short or narrow,
#' thinning), and measures what takes no track (each inside legend's box,
#' inset placement, the content box). A composition solves one build
#' more than once where it decides something from the plan first (its
#' collected legend), so the panels are built once. `.draw_planned()`
#' then pushes the plot's grid and draws every piece into the track the plan
#' gave it: the drawers read track indices, wrap budgets, keep masks and box
#' sizes off the plan, and no plot-level size is measured while drawing.
#' What the drawers still measure is inside a box the plan sized: the guide
#' drawers arrange the guides within a legend box (`.draw_legends()`), and
#' the mark emitters fit text to the panel.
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
#'   a one-plot composition's insets.
#' * `content_fit`: an aspect-locked plot's content box (`.content_fit()`),
#'   NULL for a free aspect.
#' * `page`: the box (inches) the plot is solved on, `dropped`: the optional
#'   rows it gave up, `solved`: FALSE for an aligned composition cell's plan
#'   (below).
#' * `build`: the build it was solved from (`.plan_build()`), which a
#'   composition solves again.
#'
#' **The track model.** Every width and height track of the plot's grid is
#' one row of `tracks`, a data frame with these columns:
#'
#' * `id` and `k`: the track's role and its number within the role (1, 2,
#'   ... for a role with a track per panel column, row or gap; 1 for the
#'   others), together unique. The same role has the same id in every plot,
#'   so a composition can match the tracks of its cells across a row or
#'   column: `tag`, `title`, `subtitle`, `caption`;
#'   `legend-left` / `-right` / `-top` / `-bottom`; `legend-panel-col` /
#'   `legend-panel-row` (per-panel legends, `k` the panel column / row);
#'   `axis-y-title`, `axis-y-labels` (one track for a shared scale, one per
#'   panel column for free y scales), `axis-x-labels` (likewise per panel
#'   row), `axis-x-title`, `axis-x2-title`, `axis-x2-labels`,
#'   `axis-y2-labels`, `axis-y2-title` (secondary axes); `strip-col`,
#'   `strip-row`, `strip-wrap` (`k` the panel row; facet strips), and
#'   `strip-col-outside`, `strip-row-outside`, `strip-wrap-outside` for
#'   strips placed outside a secondary axis (`strip.placement = "outside"`);
#'   `panel-col`, `panel-row` (the panel grid); `gap-col` / `gap-row` (the
#'   panel spacing, one track per gap); `marginal-top` / `marginal-right` and
#'   their gaps `gap-marginal-top` / `gap-marginal-right`; `spacer-top` /
#'   `-right` / `-bottom` / `-left` (end-tick overhang spacers).
#' * `dir` (`"col"` or `"row"`) and `index`: where the track sits in
#'   `lay$widths` / `lay$heights`.
#' * `mm`: its measured size, NA for a `null` (flexible) track, whose `null`
#'   weight is `null`. An x tick-label row an aligned composition wrapped
#'   (`.comp_wrap_x()`) has its wrapped height (`.lay_heights()`).
#' * `drop`: its drop priority when the panels are too short or narrow (1
#'   goes first, the order of `.DROP_TABLE`), NA for a track that is never
#'   dropped.
#' * `natural_mm`: its size without wrapping (NA when the track is or may
#'   be wrapped, or is flexible); `min_mm`: the least size it may keep (0 for a droppable
#'   track, `.PANEL_MIN_MM` for a panel row, NA where today's code sets
#'   none).
#' * `wrap`: what wraps in it (`"x-labels"`, `"strip"`, `"band"`, NA) and
#'   `wrapped` whether it is wrapped now (NA for a title band on a known
#'   width, which wraps when its text needs it, unrecorded); `thin`: whether
#'   its tick labels thin when squeezed.
#' * `overrun`: the direction (`"row"`, `"col"`) the box runs short in
#'   because what the track holds does not fit even wrapped, NA when it
#'   fits: a y-axis title too long for the panels' height, an x-axis title
#'   too long for its room or too tall wrapped, a legend that runs off the
#'   page even packed, per-panel legends that squeeze the panels. The
#'   layout records what it measured (`lay$fit`) and `.overrun_record()`
#'   judges it; the solve gives the track back
#'   (`.overrun_kinds()`).
#'
#' The layout solve (R/layout-solve.R) decides its drops over `id`, `dir`,
#' `index`, `mm`, `null` and `drop` (`.solve_drops()`), and what goes for
#' not fitting over `overrun`; the other columns
#' record what the layout knows of each track's wrapping, thinning and
#' least size. The drawers read the role indices of `lay`, not `tracks`.
#'
#' **Composition cells.** Every composition cell is planned by
#' `.plan_plot()` and drawn by `.draw_planned()`. A block of a composition
#' is solved on its area's box, as a plot on its page. A composition plans
#' its aligned cells with `solve = FALSE`:
#' laid out on no box (their natural track sizes, nothing dropped), then
#' merged by track id into the composition's grid
#' (`.composition_grid()`, R/compile-composition.R); the composition solves
#' that grid with the same layout solve (`.comp_solve()`, over the merged
#' track model `.comp_track_model()`: wrap, spacers, drops in the drop
#' table's order with each figure band before the cells' kind, then the
#' cells' thinning), and each cell is drawn into its tracks of the grid
#' (`.draw_planned(placed = )`). `.plan_relayout()` and
#' `.comp_refresh_tracks()` keep a cell's tracks in step when the
#' composition drops one of its rows or wraps its x labels. Insets, plots
#' drawn as a mark and table sparklines are plans solved on their own box,
#' named for the overrun warning (`box`).
#' @name vellumplot-plot-plan
#' @keywords internal
#' @noRd
NULL

# Measure one plot (see above): build it (`.plan_build()`), then solve its
# layout on its box (`.plan_solve()`). `scope` names what it draws
# (R/scope.R); `ctx` is the compile context it is measured in, or the plot
# context of the host a plot drawn as a mark sits in (required, NULL outside
# a compile). `page` is the box (inches, w / h) the plot is drawn into when
# it is not its own (a composition cell), `frozen_scales` an animation's
# trained scales, `collected` the keys of the guides its composition
# collected, which it leaves out, and `insets` the insets of a
# one-plot composition aligned to it (`list(insets, which, box_mm, scopes)`).
# `solve = FALSE` plans an aligned composition cell, whose grid the
# composition solves (see above). `box` is the kind of box the plot is drawn
# into, for the overrun warning (`.overrun_box()`; by default read off
# `scope`).
.plan_plot <- function(
  spec,
  scope = .scope_root(),
  ctx,
  page = NULL,
  frozen_scales = NULL,
  collected = NULL,
  insets = NULL,
  solve = TRUE,
  box = NULL
) {
  .plan_solve(
    .plan_build(spec, scope, ctx, frozen_scales, page = page),
    page = page,
    collected = collected,
    insets = insets,
    solve = solve,
    box = box
  )
}

# The first half of a plan: the plot's draw context, its coordinate set-up
# and z order, the checks, the panel build and its guides. Everything
# `.plan_solve()` lays out, and nothing that depends on the box. A
# composition solves one build more than once (a block is probed on its
# box before it is drawn, `.comp_blocks_short()`), so the panels are built
# once. `page` is the box (inches, w / h) the
# plot is drawn into when it is not its own page, as far as it is known
# before the layout: the date-break fit estimates the panel length on it,
# or on the fit terms `fit` when given (`.plot_ctx()`: a composition
# cell's box less the figure's bands and collected legend, and the guides
# collected from it). A composition measures a cell in
# several passes (its collected legend, its figure bands, the draw); the
# cell is built once per compile and fit box, and the later passes take
# that build from the compile context (`.ctx_build()`), keyed by the plot,
# its scope and its boxes. An animation keyframe
# (`frozen_scales`) is built afresh.
.plan_build <- function(
  spec,
  scope = .scope_root(),
  ctx,
  frozen_scales = NULL,
  page = NULL,
  fit = NULL
) {
  cache <- if (is.null(frozen_scales)) .ctx_compile(ctx)$builds
  if (!is.null(cache)) {
    hit <- .ctx_build(cache, spec, scope, page, fit)
    if (!is.null(hit)) {
      return(hit)
    }
  }
  build <- .plan_build_new(spec, scope, ctx, frozen_scales, page, fit)
  if (!is.null(cache)) {
    .ctx_set_build(cache, spec, scope, page, build, fit)
  }
  build
}

.plan_build_new <- function(spec, scope, ctx, frozen_scales, page, fit) {
  # Non-column single-value symbols are settings, not mappings.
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
  pctx <- .plot_ctx(ctx, spec, scope, page = page, fit = fit)
  old_ctx <- .ctx_bind(pctx)
  on.exit(.ctx_bind(old_ctx), add = TRUE)
  # Draw-order bands: layers sort by `z` (stable — insertion order within a band).
  # Ordinary marks all sit at z = 0; graph marks fix edges (1) under
  # edge labels (2) under nodes (3) under node labels (4) regardless of pipe order.
  zz <- vapply(spec@layers, function(l) l@z, integer(1))
  if (any(zz != 0L)) {
    # Remember each layer's position in the user's spec: provenance names a
    # layer's own `data =` by it ("layer:<i>", `.layer_source()`), and
    # `provenance_payload()` looks the table up in `x@layers`, which is not
    # z-sorted.
    ord <- order(zz, seq_along(zz))
    .ctx_set_layer_order(pctx, ord)
    spec@layers <- spec@layers[ord]
  }
  # Clip the panel unless *every* layer is a boundary mark (a pure graph plot,
  # whose decorations legitimately extend past the bbox). A mixed plot still
  # clips: `.dp_draw_panels` draws its boundary marks in an unclipped overlay, so
  # one inset near the edge does not un-clip the ordinary marks. (A plain plot
  # has no boundary marks, so this is TRUE.)
  panel_clip <- !all(vapply(
    spec@layers,
    function(l) .mark_has(l@mark, "boundary"),
    logical(1)
  ))
  rt <- .resolve_theme(.theme_of(spec))

  sfc <- .plan_coord(spec)
  spec <- sfc$spec
  co <- sfc$co

  .check_layout_mark_solo(spec)
  spec <- .drop_unsupported_sec_guides(spec, co)

  built <- .build_panels(spec, frozen_scales = frozen_scales)
  built$sf_geographic <- sfc$sf_geographic
  built$sf_crs <- sfc$sf_crs

  .check_marginal_compat(spec, built, co, rt)
  # Plot-wide hand-drawn default (from theme_sketch()); mark emitters fall back
  # to it when a layer sets no sketch of its own. The legend keys read it, and
  # whether their swatches are keyed, from the plot context's legend group
  # (`.ctx_legend()`).
  plot_sketch <- .theme_sketch_default(spec)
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
  .check_coord_trans_marks(spec, co, built)
  .check_sec_axis_compat(
    spec,
    built,
    flip,
    polar,
    trans,
    co@kind == "sf" || .has_sf_layer(spec)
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
      flip = flip,
      polar = polar,
      trans = trans,
      plot_sketch = plot_sketch,
      panel_clip = panel_clip,
      hscale = hscale,
      vscale = vscale,
      warp_h = warp_h,
      warp_v = warp_v
    ),
    class = "vellumplot_plot_build"
  )
}

# The plan of a build (`.plan_build()`): its layout solved on the box the
# plot is drawn into (`page`, inches; NULL for the plot's own page), less the
# guides its composition `collected`, with the `insets` of a one-plot
# composition placed (see `.plan_plot()`). `margin` (t, r, b, l mm) replaces
# the theme's plot margin: a block of a composition has none of its own
# (`.comp_block_margin()`). `solve = FALSE`
# lays an aligned composition cell out on no box: its natural track sizes,
# which the composition merges into its grid and solves (wraps, thins,
# drops) there. `provisional = TRUE` stops after the legends are placed (the
# per-panel legends collected when they squeeze the panels), with no
# message, no rows dropped and no panel size set: what a composition asks
# of a block (`.comp_blocks_short()`). `placed` is a
# plan already solved on a larger box (an aspect-locked inset's, before it
# shrinks to its shape): the layout is placed again on `page` with
# that plan's rows, legends and wrap decisions, dropping nothing more and
# telling nothing again. `wrap_x = FALSE` keeps the long x labels on one line
# (the layout solve's first step on a box too short, which a composition
# asks of a block's provisional plan, `.plot_cell_short()`). A
# provisional plan changes nothing in the plot context, so one asked for
# again on the same terms (a composition asks it once for each figure band
# it tries to keep) is taken from the plot context (`.ctx_solve()`).
.plan_solve <- function(
  build,
  page = NULL,
  collected = NULL,
  insets = NULL,
  solve = TRUE,
  margin = NULL,
  provisional = FALSE,
  placed = NULL,
  box = NULL,
  wrap_x = TRUE
) {
  args <- list(page, collected, insets, solve, margin, box, wrap_x)
  memo <- isTRUE(provisional) && is.null(placed)
  if (memo) {
    hit <- .ctx_solve(build$ctx, args)
    if (!is.null(hit)) {
      return(hit)
    }
  }
  plan <- .plan_solve_new(
    build,
    page,
    collected,
    insets,
    solve,
    margin,
    provisional,
    placed,
    box,
    wrap_x
  )
  if (memo) {
    .ctx_set_solve(build$ctx, args, plan)
  }
  plan
}

.plan_solve_new <- function(
  build,
  page,
  collected,
  insets,
  solve,
  margin,
  provisional,
  placed,
  box,
  wrap_x
) {
  pctx <- build$ctx
  old_ctx <- .ctx_bind(pctx)
  on.exit(.ctx_bind(old_ctx), add = TRUE)
  spec <- placed$spec %||% build$spec
  built <- placed$built %||% build$built
  rt <- placed$rt %||% build$rt
  if (!is.null(margin)) {
    rt[["plot.margin"]] <- margin
  }
  co <- build$co
  flip <- build$flip
  polar <- build$polar
  drop_collected <- function(guides) {
    if (!length(collected)) {
      return(guides)
    }
    Filter(function(g) !.guide_key(g) %in% collected, guides)
  }
  guides <- placed$guides %||% drop_collected(.facet_legend_guides(built))
  plan <- function(lay, page, dropped) {
    out <- unclass(build)
    out$build <- build
    out$spec <- spec
    out$built <- built
    out$rt <- rt
    out$guides <- guides
    # (the shared scales of the panels as solved: a dropped secondary axis
    # is gone from them)
    shared_hv <- .hv_roles(built$scales$x, built$scales$y, flip)
    out$hshared <- shared_hv$h
    out$vshared <- shared_hv$v
    out$lay <- .plan_legend_boxes(lay, rt)
    out$tracks <- .plan_tracks(out$lay)
    out$insets <- .plan_insets(out$lay, rt, insets)
    # an aspect-locked plot's content box, for vellum::vl_scene_inset()
    out$content_fit <- .content_fit(out$lay, rt)
    out$page <- page
    out$dropped <- dropped
    # (the tracks the solve left out, which the layout measured as absent
    # and the drawers skip)
    out$dropped_tracks <- lay$dropped_tracks %||% character()
    out$wrap_x <- wrap_x
    out$solved <- solve
    # (an inside legend fits the panel area it is placed in, on a known box)
    out <- .plan_fit_inside(out, .lay_panel_area_mm(out$lay, page, rt))
    structure(out, class = "vellumplot_plot_plan")
  }
  if (!solve) {
    # (the composition sets the panel size once its grid is solved)
    lay <- .build_layout(
      built,
      guides,
      spec@labels,
      rt,
      flip,
      co,
      spec@marginal
    )
    return(plan(lay, NULL, character()))
  }
  # The layout is solved on the box the plot is drawn into: a composition
  # cell's, not the plot's own `width` / `height`, so tick labels and strips
  # wrap to the cell's width and a squeezed panel's labels thin, and legends
  # and strips are capped by the cell's height.
  # (a cell with no room left is a zero box, not the plot's own size)
  in_box <- length(page) == 2L && all(is.finite(page)) && all(page >= 0)
  page_w <- if (in_box) page[1] else spec@width
  page_h <- if (in_box) page[2] else spec@height
  wrap_x <- placed$wrap_x %||% wrap_x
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
      wrap_x = wrap_x,
      dropped_tracks = placed$dropped_tracks %||% character()
    )
  }
  lay <- relayout()
  if (!is.null(placed)) {
    .ctx_set_panel_mm(pctx, .lay_panel_mm(lay, c(page_w, page_h), rt))
    return(plan(lay, c(page_w, page_h), placed$dropped))
  }
  # Legends beside (or above / below) each facet panel (`position = "panel"`)
  # that would leave the panels too narrow (or too short) on this page are
  # collected into the plot's legend instead, titled "title (panel)".
  tk <- .plan_tracks(lay)
  squeeze <- !all(
    is.na(tk$overrun[tk$id %in% c("legend-panel-col", "legend-panel-row")])
  )
  if (squeeze && provisional) {
    guides <- drop_collected(.facet_legend_guides(built, collect = TRUE))
    lay <- relayout()
  } else if (squeeze) {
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
  if (provisional) {
    return(plan(lay, c(page_w, page_h), character()))
  }
  # Fixed tracks (title bands, axis rows, strips, legends) that leave the
  # panels too short (or narrow) on this box would squeeze them away and push
  # the axes and caption off it. The layout solve (R/layout-solve.R) first
  # keeps the long x labels on one line (they thin), then leaves out optional
  # tracks in `.DROP_TABLE` order until the panels get `.PANEL_MIN_MM`, and
  # tells the user once, naming the box.
  box <- box %||% .overrun_box(build$scope)
  pm <- rep_len(rt[["plot.margin"]] %||% 0, 4L)
  solved <- .solve_plot_overrun(
    lay,
    list(
      spec = spec,
      built = built,
      rt = rt,
      guides = guides,
      wrap_x = wrap_x,
      dropped_tracks = character()
    ),
    layout = function(st) {
      .build_layout(
        st$built,
        st$guides,
        st$spec@labels,
        st$rt,
        flip,
        co,
        st$spec@marginal,
        page_height = page_h,
        page_width = page_w,
        wrap_x = st$wrap_x,
        dropped_tracks = st$dropped_tracks
      )
    },
    room = c(
      w = page_w * 25.4 - pm[2] - pm[4],
      h = page_h * 25.4 - pm[1] - pm[3]
    ),
    flip = flip,
    polar = polar,
    box = box
  )
  lay <- solved$lay
  spec <- solved$state$spec
  built <- solved$state$built
  rt <- solved$state$rt
  guides <- solved$state$guides
  wrap_x <- solved$state$wrap_x
  dropped <- solved$kinds
  # The panel's mm size, for emitters that fit text to it: on the box
  # the plot is drawn into when the caller knows it (`page`, inches: a
  # composition cell), else on the plot's own page.
  panel_page <- page %||% c(spec@width, spec@height)
  if (polar) {
    # (a partial arc is shaped for the rim its panels pull in and the
    # radius labels along its start spoke, laid out again with the rows the
    # solve kept)
    lay <- .polar_rim_solve(
      lay,
      function(rim, reach) {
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
          wrap_x = wrap_x,
          dropped_tracks = solved$state$dropped_tracks,
          polar_rmax = rim,
          polar_reach = reach
        )
      },
      co,
      built,
      rt,
      panel_page
    )
  }
  panel_mm <- .lay_panel_mm(lay, panel_page, rt)
  .ctx_set_panel_mm(pctx, panel_mm)
  # (and the room beside a lone aspect-locked panel, into which polar angle
  # labels may reach)
  panel_room <- .lay_panel_room(lay, panel_page, rt)
  .ctx_set_panel_room(pctx, panel_room)
  # A polar panel too small for its angle labels even pulled in
  # (`.polar_rim()`) leaves them out, and its radius labels with them, and
  # says so with the rows.
  told <- solved$dropped
  dirs <- solved$dirs
  still <- solved$still
  # (a polar panel left no room at all on a known box has collapsed: its
  # labels go too, and the warning says it has almost no room)
  collapsed <- polar &&
    is.null(panel_mm) &&
    length(panel_page) == 2L &&
    all(is.finite(panel_page))
  if (collapsed) {
    still <- TRUE
  }
  if (
    polar &&
      (collapsed ||
        .polar_labels_drop(
          co,
          built,
          rt,
          panel_mm,
          panel_room,
          .polar_bbox(co, lay$polar_rmax, lay$polar_reach)
        ))
  ) {
    r_el <- paste0("axis.text.", if (co@theta == "x") "y" else "x")
    radius <- !.is_blank(rt[[r_el]])
    lay$dropped_tracks <- union(lay$dropped_tracks, "polar-labels")
    told <- c(
      told,
      .overrun_label(if (radius) "polar_labels" else "angle_labels", box = box)
    )
    dirs <- union(dirs, c("row", "col"))
  }
  # (on panels with almost no room, a strip label longer than its strip
  # is left out rather than drawn past the page, and said so with the rows)
  if (still && length(panel_page) == 2L && all(is.finite(panel_page))) {
    as_list <- function(u) lapply(seq_along(u), function(i) u[i])
    hu <- .lay_heights(lay)
    per_null <- .panel_mm(
      as_list(lay$widths),
      as_list(hu),
      panel_page[1],
      panel_page[2],
      rt,
      isTRUE(lay$respect),
      overflow = TRUE
    )
    pm <- rep_len(rt[["plot.margin"]] %||% 0, 4L)
    size <- list(
      w = .track_size_mm(lay$widths, per_null[["w"]]),
      h = .track_size_mm(hu, per_null[["h"]])
    )
    far <- list(w = pm[4] + cumsum(size$w), h = pm[1] + cumsum(size$h))
    page_mm <- c(w = panel_page[1], h = panel_page[2]) * 25.4
    gone <- .strip_labels_unfit(lay, built, rt, per_null, far, size, page_mm)
    if (length(gone)) {
      lay$strip_labels_dropped <- as.vector(gone)
      told <- c(told, .overrun_label("strip_labels", box = box))
      dirs <- union(dirs, attr(gone, "dirs"))
    }
  }
  out <- plan(lay, c(page_w, page_h), dropped)
  # (an inside legend too large for the panel area even squeezed is left
  # out, and said so with the rows)
  if (length(out$inside_legend_dropped)) {
    told <- union(told, .overrun_label("legend_cols", box = box))
    dirs <- union(dirs, out$inside_legend_dropped)
  }
  .overrun_report(told, still, box, dirs, solved$skipped)
  out
}

# The facet strips of a plot (`built`, laid out as `lay`, theme `rt`)
# whose labels do not fit their strips on the page: a column or wrap
# strip's label wider than its panel column, a row strip's turned label
# taller than its panel row (a label wrapped to its strip fits), or a
# strip whose track ends past the page, where fixed tracks that overrun
# the page push it. `per_null` is the mm one `null` unit of the panel
# tracks takes (`w`, `h`; NA or negative where the fixed tracks leave the
# panels nothing); `far` the far edge (mm from the page's left or top) of
# each of the layout's width tracks (`w`) and height tracks (`h`), NA
# where unknown, `size` their sizes (mm) and `page_mm` the page's size
# (mm, `w`, `h`). Named as
# `.draw_strips()` names the strips (`strip-col-1`, `strip-row-2`,
# `strip-1-2`), with the directions they ran short in (`dirs`
# attribute: "row" for want of height, "col" of width); empty for a plot
# with no strips or none drawn. Read on
# panels the solve left with almost no room: there such a label is left
# out, not drawn off the page.
.strip_labels_unfit <- function(
  lay,
  built,
  rt,
  per_null,
  far,
  size,
  page_mm
) {
  fa <- built$fa
  if (is.null(fa) || !fa$type %in% c("wrap", "grid")) {
    return(character())
  }
  # (the panel track `k`'s size, none where the panels have no room)
  track_mm <- function(units, k, axis) {
    mm <- .null_weight(units[k]) * per_null[[axis]]
    if (isTRUE(mm > 0)) mm else 0
  }
  wrap_mm <- lay$strip_wrap_mm %||% NA_real_
  # (the size, mm, label `l` takes along and across a strip drawn with
  # direction `dir`, wrapped as it draws)
  label_mm <- function(l, dir) {
    st <- rt[[paste0("strip.text.", dir)]]
    rot <- .strip_rot(st, dir)
    g <- .strip_text_grob(
      l,
      rot,
      .el_gpar_text(st),
      st,
      if (dir == "x") wrap_mm else NA_real_
    )
    w <- vellum::vl_convert(vellum::vl_grob_width(g), "mm")
    h <- vellum::vl_convert(vellum::vl_grob_height(g), "mm")
    if (dir == "x") c(along = w, across = h) else c(along = h, across = w)
  }
  out <- character()
  dirs <- character()
  # (strip `name` with label `l` and direction `dir`, on a strip `room` mm
  # long whose track is `strip`): the label is centred on its strip, so
  # its far edge sits half the room it leaves inside the track's end
  check <- function(name, l, dir, room, strip) {
    if (.is_blank(rt[[paste0("strip.text.", dir)]])) {
      return()
    }
    across <- if (dir == "x") "h" else "w"
    along <- if (dir == "x") "w" else "h"
    lab <- label_mm(l, dir)
    leaves <- max(size[[across]][strip] - lab[["across"]], 0)
    reach <- far[[across]][strip] - leaves / 2
    # (the direction each reason runs short in: "row" for want of height)
    short <- c(
      if (isTRUE(reach > page_mm[[across]] + 0.01)) across,
      if (lab[["along"]] > room + 0.01) along
    )
    if (length(short)) {
      out <<- c(out, name)
      dirs <<- union(dirs, c(w = "col", h = "row")[short])
    }
  }
  if (fa$type == "wrap") {
    for (i in seq_along(built$panels)) {
      p <- built$panels[[i]]
      k <- lay$panel_col[p$c]
      check(
        sprintf("strip-%d-%d", p$r, p$c),
        fa$wrap_labels[[i]],
        "x",
        track_mm(lay$widths, k, "w"),
        lay$wrapstrip_row[p$r]
      )
    }
    return(structure(out, dirs = unname(dirs)))
  }
  for (cc in seq_along(fa$col_labels)) {
    k <- lay$panel_col[cc]
    check(
      sprintf("strip-col-%d", cc),
      fa$col_labels[[cc]],
      "x",
      track_mm(lay$widths, k, "w"),
      lay$colstrip_row
    )
  }
  for (r in seq_along(fa$row_labels)) {
    k <- lay$panel_row[r]
    check(
      sprintf("strip-row-%d", r),
      fa$row_labels[[r]],
      "y",
      track_mm(lay$heights, k, "h"),
      lay$rowstrip_col
    )
  }
  structure(out, dirs = unname(dirs))
}

# The size (mm) of each of tracks `units`, `null` tracks taking
# `per_null` mm a weight (none where that is negative or unknown).
.track_size_mm <- function(units, per_null) {
  p <- .unit_parts(units)
  one <- if (isTRUE(per_null > 0)) per_null else 0
  ifelse(p$weight > 0, p$weight * one, ifelse(is.na(p$mm), 0, p$mm))
}

# Does a polar plot (`co`, its built panels `built`, theme `rt`) on panels
# `panel_mm` (mm), with `room` beside a lone panel (`.lay_panel_room()`)
# and shaped to `bbox` (`.polar_bbox()`), leave out its angle labels, too
# small for them in some panel even pulled in (`.polar_rim()`)?
.polar_labels_drop <- function(
  co,
  built,
  rt,
  panel_mm,
  room = NULL,
  bbox = .polar_bbox(co)
) {
  if (is.null(panel_mm)) {
    return(FALSE)
  }
  any(vapply(
    built$panels,
    function(p) {
      isTRUE(.polar_ctx(co, p$x_sc, p$y_sc, rt, panel_mm, room, bbox)$rim_drop)
    },
    NA
  ))
}

# A partial polar arc takes the shape of the box around it
# (`.polar_bbox()`), whose inner edge sits at the inner radius times the
# rim and which takes in the radius labels along its start spoke
# (`.polar_r_reach()`); and a small panel pulls its rim in to fit its angle
# labels (`.polar_rim()`), by how much depending on the panel's shape. The
# layout `lay` is shaped for the rim 0.8 the labels need no room from; each
# pass measures the rim its panels draw (the smallest across them) and how
# far their radius labels reach (the furthest across them), which
# `layout(rim, reach)` lays every panel out for, and lays the plot out
# again, until the box stops changing, at most `.POLAR_RIM_PASSES` times.
# Full turns keep their box whatever the rim, so they are never laid out
# again; nor are panels too small for their labels, which leave them out
# and draw their rim on the first layout's box.
.polar_rim_solve <- function(lay, layout, co, built, rt, page) {
  if (!.polar_partial(co)) {
    return(lay)
  }
  for (pass in seq_len(.POLAR_RIM_PASSES)) {
    panel_mm <- .lay_panel_mm(lay, page, rt)
    if (is.null(panel_mm)) {
      break
    }
    room <- .lay_panel_room(lay, page, rt)
    bb <- .polar_bbox(co, lay$polar_rmax, lay$polar_reach)
    ctxs <- lapply(built$panels, function(p) {
      .polar_ctx(co, p$x_sc, p$y_sc, rt, panel_mm, room, bb)
    })
    if (any(vapply(ctxs, function(r) isTRUE(r$rim_drop), NA))) {
      break
    }
    rim <- min(vapply(ctxs, function(r) r$rmax, 0))
    reach <- .polar_reach_union(lapply(ctxs, .polar_r_reach, rt = rt))
    moved <- abs(unlist(.polar_bbox(co, rim, reach)) - unlist(bb))
    if (max(moved) < .POLAR_RIM_TOL) {
      break
    }
    lay <- layout(rim, reach)
  }
  lay
}

# The furthest of the radius label reaches `reaches` (`.polar_r_reach()`,
# NULL for a panel that draws none) on each side; NULL when none has one.
.polar_reach_union <- function(reaches) {
  reaches <- Filter(Negate(is.null), reaches)
  if (!length(reaches)) {
    return(NULL)
  }
  lo <- function(k, i) min(vapply(reaches, function(r) r[[k]][i], 0))
  hi <- function(k, i) max(vapply(reaches, function(r) r[[k]][i], 0))
  list(x = c(lo("x", 1), hi("x", 2)), y = c(lo("y", 1), hi("y", 2)))
}

# How many times a polar layout is placed again for its rim, and how close
# (panel-native units, the panel's half-width 1) its box must come to the
# one it was placed for.
.POLAR_RIM_PASSES <- 4L
.POLAR_RIM_TOL <- 1e-3

# The legend groups a plan's layout puts outside its panels: the guides on
# each side (`left`, `right`, `top`, `bottom`), with a per-panel legend of a
# single panel joining the side it sits on, and `inside` (over its panel,
# at `inside_at`). What a composition pools when it collects its cells'
# legends (`.pool_guides()`), read off the plan the cell draws from.
.plan_legend_groups <- function(plan) {
  lay <- plan$lay
  sides <- c(.LEGEND_SIDES, "inside")
  out <- stats::setNames(rep(list(list()), length(sides)), sides)
  groups <- lay$legend_groups
  for (sd in sides) {
    out[[sd]] <- groups[[sd]] %||% list()
  }
  pl <- lay$panel_legends
  if (!is.null(pl) && length(pl$guides) == 1L && length(pl$guides[[1]])) {
    out[[pl$side]] <- c(out[[pl$side]], pl$guides[[1]])
  }
  out$inside_at <- lay$legend_inside %||% pl$inside
  out
}

# The legends a build places outside its panels when laid out on no box
# (`.plan_solve(solve = FALSE)`): the guides of each outside side
# (`.legend_groups()`) with a single panel's per-panel legend joining the
# side it sits on, in the order `.plan_legend_groups()` reads them off that
# plan, without laying the plot out. What an aligned composition collects
# from a cell before solving it (`.comp_plans()`).
.build_outside_guides <- function(build) {
  rt <- build$rt
  groups <- .legend_groups(.facet_legend_guides(build$built), rt)
  out <- lapply(.LEGEND_SIDES, function(sd) groups[[sd]] %||% list())
  names(out) <- .LEGEND_SIDES
  if (length(groups$panel) && length(build$built$panels) == 1L) {
    side <- .panel_legend_side(.legend_default_position(rt))
    pg <- .panel_legend_guides(groups$panel, 1L)
    if (side %in% .LEGEND_SIDES && length(pg)) {
      out[[side]] <- c(out[[side]], pg)
    }
  }
  unlist(out, recursive = FALSE, use.names = FALSE)
}

# The legend boxes of the layout `lay` (`.legend_inside_box()`): the plot's
# inside legend (`legend_inside_box`) and, for per-panel legends inside their
# panels, each panel's (`inside_boxes`, in `built$panels` order, NULL for a
# panel with none). They take no track, so the drawer would otherwise
# measure them. And every legend's guides packed into the room the layout
# gave its box (`.legend_pack()`), which the drawer draws as packed: per
# side (`legend_packs`; beside the panels on the height it wraps to, above
# or below them on the width), and per panel (`panel_legends$packs`).
.plan_legend_boxes <- function(lay, rt) {
  groups <- lay$legend_groups
  lay$legend_packs <- list(
    left = .legend_pack(
      groups$left,
      rt,
      "vertical",
      lay$legend_side_avail_h[["left"]] %||% lay$legend_avail_h %||% Inf,
      across = lay$legend_side_across %||% Inf
    ),
    right = .legend_pack(
      groups$right,
      rt,
      "vertical",
      lay$legend_side_avail_h[["right"]] %||% lay$legend_avail_h %||% Inf,
      across = lay$legend_side_across %||% Inf
    ),
    top = .legend_pack(
      groups$top,
      rt,
      "horizontal",
      lay$legend_row_avail_w %||% Inf,
      across = lay$legend_row_across %||% Inf
    ),
    bottom = .legend_pack(
      groups$bottom,
      rt,
      "horizontal",
      lay$legend_row_avail_w %||% Inf,
      across = lay$legend_row_across %||% Inf
    )
  )
  inside <- lay$legend_groups$inside
  if (!is.null(lay$legend_inside) && length(inside)) {
    lay$legend_inside_box <- .legend_inside_box(inside, rt)
  }
  pl <- lay$panel_legends
  if (!is.null(pl) && identical(pl$side, "inside")) {
    lay$panel_legends$inside_boxes <- lapply(pl$guides, function(g) {
      if (length(g)) .legend_inside_box(g, rt)
    })
  } else if (!is.null(pl)) {
    orient <- if (pl$side %in% c("top", "bottom")) "horizontal" else "vertical"
    lay$panel_legends$packs <- lapply(pl$guides, function(g) {
      if (length(g)) .legend_pack(g, rt, orient)
    })
  }
  lay
}

# Plan `plan` with its inside legend fitted to the panel area it is placed
# in (`area`, mm, w / h: all the panels of a faceted plot with the tracks
# between them, the box the legend is positioned against), and each
# per-panel legend drawn inside its panel (`guide_legend(position =
# "panel")` with an inside position) fitted to its own panel's box
# (`.lay_one_panel_mm()`), as `.legend_inside_place()` fits one. A legend
# that does not fit even wrapped with small keys is left out of the plan
# (its layout's inside group or its panel's guides, and its guides once no
# legend draws them), and `inside_legend_dropped` names the directions it
# ran short in, for the overrun warning, which names it once however many
# panels gave theirs up; an `area` without room (panels squeezed to
# nothing) leaves them all out. NULL `area` (an unknown box) leaves the
# plan as it is.
.plan_fit_inside <- function(plan, area) {
  lay <- plan$lay
  if (is.null(area) || !all(is.finite(area))) {
    return(plan)
  }
  gone <- character()
  kept <- character()
  dirs <- character()
  inside <- lay$legend_groups$inside
  if (!is.null(lay$legend_inside) && length(inside)) {
    # (NULL: placed outside the panel area on purpose, left as it is)
    fit <- .legend_inside_place(inside, plan$rt, lay$legend_inside, area)
    if (!is.null(fit) && is.null(fit$box)) {
      gone <- c(gone, vapply(inside, .guide_key, ""))
      lay$legend_groups$inside <- list()
      lay["legend_inside_box"] <- list(NULL)
      dirs <- union(dirs, fit$dirs)
    } else if (!is.null(fit)) {
      lay$legend_inside_box <- fit$box
      lay$legend_inside$pos <- fit$pos
    }
  }
  pl <- lay$panel_legends
  if (!is.null(pl) && identical(pl$side, "inside") && !is.null(pl$inside)) {
    pl$inside_pos <- vector("list", length(pl$guides))
    for (i in seq_along(pl$guides)) {
      g <- pl$guides[[i]]
      if (!length(g)) {
        next
      }
      one <- .lay_one_panel_mm(lay, area, pl$at[[i]][1], pl$at[[i]][2])
      fit <- if (!is.null(one)) .legend_inside_place(g, plan$rt, pl$inside, one)
      if (is.null(fit)) {
        kept <- c(kept, vapply(g, .guide_key, ""))
      } else if (is.null(fit$box)) {
        gone <- c(gone, vapply(g, .guide_key, ""))
        pl$guides[i] <- list(list())
        pl$inside_boxes[i] <- list(NULL)
        dirs <- union(dirs, fit$dirs)
      } else {
        kept <- c(kept, vapply(g, .guide_key, ""))
        pl$inside_boxes[[i]] <- fit$box
        pl$inside_pos[[i]] <- fit$pos
      }
    }
    lay$panel_legends <- pl
  }
  gone <- setdiff(gone, kept)
  if (length(gone)) {
    plan$guides <- Filter(function(g) !.guide_key(g) %in% gone, plan$guides)
  }
  if (length(dirs)) {
    plan$inside_legend_dropped <- dirs
  }
  plan$lay <- lay
  plan
}

# An inside legend holding `guides`, placed at `li` (`.legend_inside()`:
# its position and justification), fitted to the box `area` (mm, w / h) it
# is placed against (`.legend_inside_fit()`), and moved back inside it
# where its justification pushes it past an edge (`.legend_inside_clamp()`).
# Returns its box and position (`box`, `pos`), `box` NULL with the
# directions it runs short in (`dirs`) when it does not fit even wrapped
# with small keys or `area` has no room in some direction, or NULL for a
# legend placed outside the box on purpose (`.legend_inside_outside()`),
# which is left as it is. A legend that fits as it is keeps its box and
# position.
.legend_inside_place <- function(guides, rt, li, area) {
  # (panels squeezed to nothing leave an inside legend no room at all; one
  # placed outside them on purpose stays)
  short <- c(row = area[["h"]] <= 0, col = area[["w"]] <= 0)
  if (any(short) && all(li$pos >= 0 & li$pos <= 1)) {
    return(list(box = NULL, dirs = names(short)[short]))
  }
  natural <- .legend_inside_box(guides, rt)
  if (.legend_inside_outside(li$pos, li$just, natural, area)) {
    return(NULL)
  }
  fit <- .legend_inside_fit(guides, rt, area)
  if (is.null(fit$box)) {
    return(list(box = NULL, dirs = fit$dirs))
  }
  list(
    box = fit$box,
    pos = .legend_inside_clamp(li$pos, li$just, fit$box, area)
  )
}

# The size (mm, w / h) of the panel at row `r`, column `c` of the panel
# grid of layout `lay`, whose panel area (first panel track to last, the
# tracks between them included) is `area` (mm, w / h): the room the fixed
# tracks between the panels leave, shared by the panels' null weights, and
# zero where they leave none. NULL when it cannot be known.
.lay_one_panel_mm <- function(lay, area, r, c) {
  one <- function(units, first, last, k, total) {
    p <- .unit_parts(units[seq(first, last)])
    w <- p$weight
    if (!(k %in% seq_along(w)) || w[k] <= 0) {
      return(NA_real_)
    }
    fixed <- sum(p$mm[w == 0], na.rm = TRUE)
    (total - fixed) * w[k] / sum(w)
  }
  out <- c(
    w = one(
      lay$widths,
      lay$panel_col[1],
      lay$panel_col[lay$C],
      lay$panel_col[c] - lay$panel_col[1] + 1L,
      area[["w"]]
    ),
    h = one(
      .lay_heights(lay),
      lay$panel_row[1],
      lay$panel_row[lay$R],
      lay$panel_row[r] - lay$panel_row[1] + 1L,
      area[["h"]]
    )
  )
  if (!all(is.finite(out))) {
    return(NULL)
  }
  pmax(out, 0)
}

# The room (mm, w / h) the tracks of layout `lay` take outside its panels
# on the sides `own` (t, r, b, l, a logical vector): what an aligned cell
# that lays those sides out itself holds inside its panel region
# (`.comp_own_sides()`), around the panels its inside legend is drawn on.
.lay_outer_mm <- function(lay, own) {
  w <- .unit_parts(lay$widths)$mm
  h <- .unit_parts(.lay_heights(lay))$mm
  side <- function(x, idx) sum(x[idx], na.rm = TRUE)
  c(
    w = (if (own[["l"]]) side(w, seq_len(min(lay$panel_col) - 1L)) else 0) +
      (if (own[["r"]]) side(w, -seq_len(max(lay$panel_col))) else 0),
    h = (if (own[["t"]]) side(h, seq_len(min(lay$panel_row) - 1L)) else 0) +
      (if (own[["b"]]) side(h, -seq_len(max(lay$panel_row))) else 0)
  )
}

# The size (mm, w / h) of the panel area of layout `lay` drawn on a `page`
# (inches, w / h): from its first panel track to its last, the strips, axes
# and spacing between the panels included, the box an inside legend is
# positioned against, zero along a direction in which the fixed tracks
# leave the panels no room. NULL when it cannot be known (no page).
.lay_panel_area_mm <- function(lay, page, rt) {
  if (
    is.null(page) ||
      length(page) != 2L ||
      !all(is.finite(page)) ||
      is.null(lay$panel_row)
  ) {
    return(NULL)
  }
  as_list <- function(u) lapply(seq_along(u), function(i) u[i])
  wu <- as_list(lay$widths)
  hu <- as_list(lay$heights)
  one <- .panel_mm(
    wu,
    hu,
    page[1],
    page[2],
    rt,
    isTRUE(lay$respect),
    overflow = TRUE
  )
  if (!all(is.finite(one))) {
    return(NULL)
  }
  span <- function(units, idx, one) {
    sum(vapply(
      units[idx],
      function(u) {
        w <- .null_weight(u)
        if (w > 0) {
          w * one
        } else {
          tryCatch(vellum::vl_convert(u, "mm"), error = function(e) 0)
        }
      },
      0
    ))
  }
  c(
    w = if (one[["w"]] > 0) {
      span(wu, seq(lay$panel_col[1], lay$panel_col[lay$C]), one[["w"]])
    } else {
      0
    },
    h = if (one[["h"]] > 0) {
      span(hu, seq(lay$panel_row[1], lay$panel_row[lay$R]), one[["h"]])
    } else {
      0
    }
  )
}

# An aligned cell's plan (`solve = FALSE`) whose spec, built panels or theme
# its composition changed (a cell giving up a row), laid out again on
# no box, with its tracks in step; `ytitle_wrap_mm` / `y2title_wrap_mm` wrap
# its y-axis titles (`.comp_wrap_titles()`) and `xtitle_wrap_mm` its x-axis
# title (`.comp_wrap_titles()`), `legend_side_h` packs its legends beside
# the panels into that height, `legend_row_w` wraps its legends above or
# below them to that width and `strip_wrap_mm` wraps its facet strip labels.
.plan_relayout <- function(
  plan,
  ytitle_wrap_mm = NA_real_,
  y2title_wrap_mm = NA_real_,
  xtitle_wrap_mm = NA_real_,
  legend_side_h = NA_real_,
  strip_wrap_mm = NA_real_,
  legend_row_w = NA_real_
) {
  plan$lay <- .plan_legend_boxes(
    .build_layout(
      plan$built,
      plan$guides,
      plan$spec@labels,
      plan$rt,
      plan$flip,
      plan$co,
      plan$spec@marginal,
      ytitle_wrap_mm = ytitle_wrap_mm,
      y2title_wrap_mm = y2title_wrap_mm,
      xtitle_wrap_mm = xtitle_wrap_mm,
      legend_side_h = legend_side_h,
      strip_wrap_mm = strip_wrap_mm,
      dropped_tracks = plan$dropped_tracks %||% character(),
      legend_across = plan$legend_across %||% NA_real_,
      legend_row_w = legend_row_w
    ),
    plan$rt
  )
  plan$tracks <- .plan_tracks(plan$lay)
  shared_hv <- .hv_roles(plan$built$scales$x, plan$built$scales$y, plan$flip)
  plan$hshared <- shared_hv$h
  plan$vshared <- shared_hv$v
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

# What a track vector's units are, for the track model: each one's `null`
# weight (0 for any other unit, as `.null_weight()` reads it) and its mm size
# (NA for a `null` track or a unit that does not convert). vellum has no
# accessor for a unit's kind and value, so this is the one place that reads
# them: the kind from one `format()` of the vector, the value of a plain mm
# unit from its `value` field (exact, unlike the formatted digits); any other
# unit is converted on its own.
.unit_parts <- function(units) {
  f <- format(units)
  num <- "^[0-9.eE+-]+"
  weight <- ifelse(
    grepl(paste0(num, "null$"), f),
    suppressWarnings(as.numeric(sub("null$", "", f))),
    0
  )
  plain <- grepl(paste0(num, "mm$"), f)
  mm <- rep(NA_real_, length(f))
  mm[plain] <- unclass(units)$value[plain]
  for (i in which(!plain & weight == 0)) {
    mm[i] <- tryCatch(
      vellum::vl_convert(units[i], "mm"),
      error = function(e) NA_real_
    )
  }
  list(weight = weight, mm = mm)
}

# A layout's height tracks as its plot draws them: the x tick-label rows
# with the heights an aligned composition wrapped them to (`lay$xlabels_h`,
# `lay$x2labels_h`, `.comp_wrap_x()`), when it did.
.lay_heights <- function(lay) {
  h <- lay$heights
  if (!is.null(lay$xlabels_h) && !is.na(lay$xlabels_row[1])) {
    h[unique(lay$xlabels_row)] <- lay$xlabels_h
  }
  if (!is.null(lay$x2labels_h) && !is.na(lay$x2labels_row)) {
    h[lay$x2labels_row] <- lay$x2labels_h
  }
  h
}

# The track model of a solved layout `lay` (see above): one row per width
# and height track, named by role, and numbered `k` within its role.
.plan_tracks <- function(lay) {
  widths <- lay$widths
  heights <- .lay_heights(lay)
  nc <- length(widths)
  nr <- length(heights)
  cid <- rep(NA_character_, nc)
  ck <- rep(1L, nc)
  rid <- rep(NA_character_, nr)
  rk <- rep(1L, nr)
  # name the tracks at `idx` (NA and 0: none) role `id`, numbered 1, 2, ...
  # in the order given
  name_col <- function(idx, id) {
    k <- seq_along(idx)
    ok <- !is.na(idx) & idx > 0L
    cid[idx[ok]] <<- id
    ck[idx[ok]] <<- k[ok]
  }
  name_row <- function(idx, id) {
    k <- seq_along(idx)
    ok <- !is.na(idx) & idx > 0L
    rid[idx[ok]] <<- id
    rk[idx[ok]] <<- k[ok]
  }
  # spacers first: the role tracks overwrite nothing of theirs
  sp <- lay$spacer %||% c(t = 0, r = 0, b = 0, l = 0)
  if (sp[["t"]] > 0) {
    name_row(1L, "spacer-top")
  }
  if (sp[["b"]] > 0) {
    name_row(nr, "spacer-bottom")
  }
  if (sp[["l"]] > 0) {
    name_col(1L, "spacer-left")
  }
  if (sp[["r"]] > 0) {
    name_col(nc, "spacer-right")
  }
  name_col(lay$panel_col, "panel-col")
  name_row(lay$panel_row, "panel-row")
  # (one track when the scale is shared, one per panel column / row when free)
  name_col(unique(lay$ylabels_col), "axis-y-labels")
  name_row(unique(lay$xlabels_row), "axis-x-labels")
  name_col(lay$ytitle_col, "axis-y-title")
  name_row(lay$xtitle_row, "axis-x-title")
  name_col(lay$y2labels_col, "axis-y2-labels")
  name_col(lay$y2title_col, "axis-y2-title")
  name_row(lay$x2labels_row, "axis-x2-labels")
  name_row(lay$x2title_row, "axis-x2-title")
  # Strips placed outside a secondary axis (`strip.placement = "outside"`)
  # take ids of their own, so a composition merging them with a neighbour's
  # inside strips keeps each cell's order.
  x2 <- lay$x2labels_row %||% NA_integer_
  y2 <- lay$y2labels_col %||% NA_integer_
  out_row <- function(idx) !is.na(idx) & !is.na(x2) & idx > 0L & idx < x2
  ws <- lay$wrapstrip_row
  wout <- out_row(ws)
  name_row(replace(ws, wout, NA_integer_), "strip-wrap")
  name_row(replace(ws, !wout, NA_integer_), "strip-wrap-outside")
  cs_id <- if (any(out_row(lay$colstrip_row))) "strip-col-outside"
  name_row(lay$colstrip_row, cs_id %||% "strip-col")
  rs <- lay$rowstrip_col
  rs_out <- !is.na(rs) & !is.na(y2) & rs > y2
  name_col(rs, if (any(rs_out)) "strip-row-outside" else "strip-row")
  if (!is.na(lay$marg_top_row)) {
    name_row(lay$marg_top_row, "marginal-top")
    name_row(lay$marg_top_row + 1L, "gap-marginal-top")
  }
  if (!is.na(lay$marg_right_col)) {
    name_col(lay$marg_right_col, "marginal-right")
    name_col(lay$marg_right_col - 1L, "gap-marginal-right")
  }
  for (sd in c("left", "right")) {
    name_col(lay$legend_cols[[sd]], paste0("legend-", sd))
  }
  for (sd in c("top", "bottom")) {
    name_row(lay$legend_rows[[sd]], paste0("legend-", sd))
  }
  pl <- lay$panel_legends
  if (!is.null(pl)) {
    name_col(pl$cols, "legend-panel-col")
    name_row(pl$rows, "legend-panel-row")
  }
  name_row(lay$tag_row, "tag")
  name_row(lay$title_row, "title")
  name_row(lay$subtitle_row, "subtitle")
  name_row(lay$caption_row, "caption")
  # what is left is the spacing between panels, one track per gap
  gaps <- which(is.na(cid))
  name_col(gaps, "gap-col")
  gaps <- which(is.na(rid))
  name_row(gaps, "gap-row")
  one <- function(units, id, k, dir) {
    n <- length(units)
    parts <- .unit_parts(units)
    weight <- parts$weight
    mm <- parts$mm
    drop <- .track_drop(id)
    wrap <- rep(NA_character_, n)
    wrapped <- rep(FALSE, n)
    wrap[id == "axis-x-labels"] <- "x-labels"
    wrapped[id == "axis-x-labels"] <- .any_wrap(lay$xwrap_mm)
    wrap[id == "axis-x2-labels"] <- "x-labels"
    wrapped[id == "axis-x2-labels"] <- .any_wrap(lay$x2wrap_mm)
    top_strips <- c(
      "strip-wrap",
      "strip-col",
      "strip-wrap-outside",
      "strip-col-outside"
    )
    wrap[id %in% top_strips] <- "strip"
    wrapped[id %in% top_strips] <- is.finite(
      lay$strip_wrap_mm %||% NA_real_
    )
    wrap[id %in% c("title", "subtitle", "caption")] <- "band"
    # (a band wraps to the box width when its text needs it, which the
    # layout does not record: unknown on a known width, else one line)
    wrapped[id %in% c("title", "subtitle", "caption")] <- if (
      is.finite(lay$band_w %||% NA_real_)
    ) {
      NA
    } else {
      FALSE
    }
    min_mm <- rep(NA_real_, n)
    min_mm[!is.na(drop)] <- 0
    if (dir == "row") {
      min_mm[id == "panel-row"] <- .PANEL_MIN_MM
    }
    over <- .overrun_record(lay$fit)
    overrun <- unname(over[id])
    overrun[is.na(id)] <- NA_character_
    list(
      id = id,
      k = k,
      dir = rep(dir, n),
      index = seq_len(n),
      mm = mm,
      null = weight,
      drop = drop,
      natural_mm = ifelse(
        is.na(wrapped) | wrapped | weight > 0,
        NA_real_,
        mm
      ),
      min_mm = min_mm,
      wrap = wrap,
      wrapped = wrapped,
      thin = id %in% c("axis-x-labels", "axis-y-labels"),
      overrun = overrun
    )
  }
  cols <- one(widths, cid, ck, "col")
  rows <- one(heights, rid, rk, "row")
  out <- Map(c, cols, rows)
  # (a plain data frame, built without `data.frame()`'s checks: one row per
  # track, columns as above; `respect`: an aspect-locked panel, whose
  # extent the layout solve reads as such)
  structure(
    out,
    class = "data.frame",
    row.names = .set_row_names(nc + nr),
    respect = isTRUE(lay$respect)
  )
}
