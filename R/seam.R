#' @include classes.R coord.R compile-resolve.R compile-train.R
#' @include compile-facet.R compile-layout.R compile-guides.R compile-marks.R
#' @include marginal.R
NULL

# --- panel-level scale metadata (the `scales` meta convention) --------------
# A per-axis descriptor of a trained position scale, attached to a cartesian
# panel viewport's `meta` (surfaced by vellum as `vl_scene_model()$panels$meta`) and
# read by a host (vellumwidget) to map device px <-> native <-> data. All values
# are in data/native space; the host pairs them with the panel's device-px rect
# (which vellum resolves) to build the affine. The carrier (panel `meta`) is
# described in vellum's scene contract article; the fields below are this package's convention.
#
# Per-axis fields: `type` ("continuous" | "log10" | "discrete" | "binned" | "date"
# | "datetime"), `transform` (identity | log10 | sqrt | reverse — how native maps
# back to data), `data_lo`/`data_hi` (data-space extent), `native_lo`/`native_hi`
# (the expanded native domain == the panel viewport's xscale/yscale), `breaks` +
# `labels` (native tick positions and their formatted strings), `discrete`,
# `band_width`, `time_unit` (NULL | "day" | "second" — the epoch unit for a
# date/datetime axis, so a host round-trips `as.numeric()` values back to R dates),
# `aesthetic` (the channel the axis shows), for a discrete axis `levels`, and
# for a date or time axis with `date_minor_breaks` its `minor_breaks` (native
# positions) and `minor_interval` (the interval string, e.g. "1 week"), which
# a host steps a zoomed axis's minor gridlines by.
.axis_scale_desc <- function(sc) {
  if (is.null(sc)) {
    return(NULL)
  }
  # Report date/datetime as the axis type (vellumplot keeps the internal `type`
  # as "continuous"); `time_unit` disambiguates and gives the numeric epoch unit.
  rtype <- if (identical(sc$time_unit, "second")) {
    "datetime"
  } else if (identical(sc$time_unit, "day")) {
    "date"
  } else {
    sc$type
  }
  list(
    type = rtype,
    transform = sc$transform %||% "identity",
    data_lo = sc$data_range[1],
    data_hi = sc$data_range[2],
    native_lo = sc$domain[1],
    native_hi = sc$domain[2],
    breaks = as.numeric(sc$breaks),
    labels = .label_text(sc$labels),
    discrete = isTRUE(sc$discrete),
    band_width = sc$band_width,
    time_unit = sc$time_unit,
    # The aesthetic this axis shows ("x" or "y"; swapped under coord_flip), so a
    # host maps an interval selection's encoding to the right panel axis.
    aesthetic = sc$aesthetic,
    # A discrete axis's levels in position order (level i sits at native i), so
    # a host turns a brushed native range into the categories it covers.
    levels = if (isTRUE(sc$discrete)) .discrete_levels(sc) else NULL,
    minor_breaks = if (!is.null(sc$minor_interval)) as.numeric(sc$minor_breaks),
    minor_interval = sc$minor_interval
  )
}

# The levels of a trained discrete position scale, in position order: level i is
# drawn at native position i. A scale trained here carries them as `levels`; for
# any other, fall back to the labels when the scale's own `map` confirms they are
# the data values (a relabelled axis would not, and yields NULL).
.discrete_levels <- function(sc) {
  if (!is.null(sc$levels)) {
    return(as.character(sc$levels))
  }
  labs <- .label_text(sc$labels)
  if (is.function(sc$map) && length(labs)) {
    pos <- suppressWarnings(sc$map(labs))
    if (identical(as.numeric(pos), as.numeric(seq_along(labs)))) {
      return(labs)
    }
  }
  NULL
}

# The `meta` list for a cartesian panel viewport: per-axis scale descriptors plus
# a `cartesian = TRUE` marker. NULL when neither axis has a descriptor (so the
# viewport carries no meta). Non-cartesian panels (polar / coord_trans / sf) get
# no `scales` meta at all, which the host reads as "decline data-space mapping".
.panel_scales_meta <- function(hsc, vsc) {
  x <- .axis_scale_desc(hsc)
  y <- .axis_scale_desc(vsc)
  if (is.null(x) && is.null(y)) {
    return(NULL)
  }
  list(scales = list(cartesian = TRUE, x = x, y = y))
}

# The panel viewport `meta`: the scale descriptors plus, inside a composition,
# the `cell` id the panel belongs to (its scope's unit, `.scope_unit()`).
.panel_meta <- function(hsc, vsc, cell = NULL, rt = NULL) {
  meta <- .panel_scales_meta(hsc, vsc)
  if (!is.null(meta) && !is.null(rt)) {
    # Which gridlines the panel draws along each axis (`.draw_panel_bg()`), so a
    # host re-ticking the axes draws the same set: a cell themed with
    # `panel.grid = element_blank()` keeps no gridlines under zoom.
    grid <- function(sc, axis) {
      list(
        major = !.is_blank(rt[[paste0("panel.grid.major.", axis)]]),
        minor = !.is_blank(rt[[paste0("panel.grid.minor.", axis)]]) &&
          !isTRUE(sc$discrete)
      )
    }
    if (!is.null(meta$scales$x)) {
      meta$scales$x$grid <- grid(hsc, "x")
    }
    if (!is.null(meta$scales$y)) meta$scales$y$grid <- grid(vsc, "y")
  }
  if (!is.null(cell)) {
    meta$cell <- cell
  }
  meta
}

# Resolved theme `rt` with no minor gridlines along either axis.
.no_minor_grid <- function(rt) {
  rt[["panel.grid.minor.x"]] <- element_blank()
  rt[["panel.grid.minor.y"]] <- element_blank()
  rt
}

# --- .draw_plot() compatibility guards --------------------------------------
# Each aborts on an unsupported combination up front (before drawing), with a
# clear message rather than a low-level failure deeper in the pipeline. Split out
# of .draw_plot() so the orchestrator reads as a sequence of named checks.

# Layout marks (sankey/hierarchy/chord) compute one global layout in an axis-free
# panel; they cannot be faceted or share a panel with other marks. Guard *before*
# building panels: faceting would resolve the flow/hierarchy per panel (splitting
# it) and fail obscurely inside the layout instead.
.check_layout_mark_solo <- function(spec) {
  if (
    !any(vapply(
      spec@layers,
      function(l) .mark_has(l@mark, "layout"),
      logical(1)
    ))
  ) {
    return(invisible())
  }
  if (length(spec@layers) != 1L) {
    cli::cli_abort(
      "A layout plot (sankey/hierarchy/chord) takes no other layers."
    )
  }
  if (!is.null(spec@facet)) {
    cli::cli_abort(
      "A layout plot (sankey/hierarchy/chord) cannot be faceted."
    )
  }
  invisible()
}

# Marginal plots (add_marginal()) reserve tracks around a single panel and reuse
# its scales; they are incompatible with facets, non-Cartesian coords, and a
# locked aspect (which would distort the panel under `respect = TRUE`).
.check_marginal_compat <- function(spec, built, co, rt) {
  if (is.null(spec@marginal)) {
    return(invisible())
  }
  if (built$fa$R != 1L || built$fa$C != 1L) {
    cli::cli_abort(
      "{.fn add_marginal} is not supported with facets (single panel only)."
    )
  }
  if (!identical(co@kind, "cartesian")) {
    cli::cli_abort(
      "{.fn add_marginal} requires the default Cartesian coordinate system (no flip/polar/fixed/sf)."
    )
  }
  if (!is.null(rt[["aspect.ratio"]])) {
    cli::cli_abort(
      "{.fn add_marginal} is incompatible with a locked aspect ratio."
    )
  }
  invisible()
}

# coord_trans warps only the marks that route through the value-based position
# seam (.xy_units / .xy_path / .xy_area / .rect_units). Marks built from pre-made
# unit segments (rule/segment/interval/edges/boxplot) or rasters
# (datashade/raster) would misplace in the warped viewport, so refuse them rather
# than silently clip. bar/area also draw from a zero baseline, which a nonlinear
# value-axis transform cannot place (0 -> -Inf under log): y, or x for
# horizontal bars, read from the resolved layers of `built` (`.needs_zero()`).
.check_coord_trans_marks <- function(spec, co, built = NULL) {
  if (!identical(co@kind, "trans")) {
    return(invisible())
  }
  marks <- unique(vapply(spec@layers, function(L) L@mark, character(1)))
  bad <- marks[!.mark_has(marks, "trans")]
  if (length(bad)) {
    cli::cli_abort(c(
      "{.fn coord_trans} does not yet support the {.val {bad}} mark{?s}.",
      i = "Supported: points, lines, areas/ribbons, bars, tiles, smooths, text, and similar.",
      i = "Segment/rule/interval, boxplot, edges, and raster/datashade marks are not warped yet."
    ))
  }
  # (A warp of the other axis leaves the baseline linear, so allow it.)
  res <- unlist(
    lapply(built$panels, function(p) p$resolved),
    recursive = FALSE
  )
  for (aes in c("y", "x")) {
    tr <- if (identical(aes, "x")) co@xtrans else co@ytrans
    if (.is_linear_trans(tr)) {
      next
    }
    on_aes <- Filter(
      function(L) {
        L$mark %in% c("bar", "area") && identical(.value_axis(L), aes)
      },
      res
    )
    zero_marks <- if (is.null(built)) {
      if (identical(aes, "y")) intersect(marks, c("bar", "area"))
    } else {
      unique(vapply(on_aes, function(L) L$mark, character(1)))
    }
    if (length(zero_marks)) {
      cli::cli_abort(c(
        "{.fn coord_trans} cannot place the zero baseline of the {.val {zero_marks}} mark{?s} on a nonlinear {.field {aes}} axis.",
        i = "Transform the scale instead: {.code scale_{aes}_continuous(transform = ...)}."
      ))
    }
  }
  invisible()
}

# A secondary axis asked for only by `guides(x.sec = )` (no `sec.axis`) where
# none can be drawn -- under coord_flip(), a polar, transformed or map coord,
# with a marginal plot, or on a free facet_wrap() scale -- is left out with a
# warning, as ggplot2 draws such a guide or ignores it, rather than abort as
# for an explicit `sec.axis`. Returns `spec` without those guides.
.drop_unsupported_sec_guides <- function(spec, co) {
  # (a free facet_grid() scale is shared along a row or column, whose outer
  # edge takes its secondary axis)
  free <- .free_position_aes(spec) & !.is_grid_facet(spec)
  why <- if (co@kind %in% c("flip", "polar", "trans")) {
    # (coord_radial() is a polar coord too: name the one the user wrote)
    fn <- if (identical(co@kind, "polar") && isTRUE(co@radial)) {
      "coord_radial"
    } else {
      c(flip = "coord_flip", polar = "coord_polar", trans = "coord_trans")[[
        co@kind
      ]]
    }
    sprintf("{.fn %s}", fn)
  } else if (identical(co@kind, "sf") || .has_sf_layer(spec)) {
    "a map"
  } else if (!is.null(spec@marginal)) {
    "{.fn add_marginal}"
  }
  for (i in seq_along(spec@scales)) {
    s <- spec@scales[[i]]
    if (
      !s@aesthetic %in% c("x", "y") ||
        !is.null(s@sec_axis) ||
        !is.list(s@sec_guide)
    ) {
      next
    }
    reason <- why %||%
      (if (isTRUE(free[[s@aesthetic]])) "free {.fn facet_wrap} scales")
    if (is.null(reason)) {
      next
    }
    cli::cli_warn(
      paste0(
        "{.code guides(",
        s@aesthetic,
        ".sec = )} draws no secondary axis with ",
        reason,
        "."
      ),
      call = NULL
    )
    s@sec_guide <- NULL
    spec@scales[[i]] <- s
  }
  spec
}

# Secondary axes (sec_axis()/dup_axis()) are scoped to the default Cartesian
# system, with position scales shared across the panels or along a
# facet_grid() row or column (whose outer edge takes the secondary axis, as in
# ggplot2); reject the unsupported combinations up front with a clear message
# rather than mis-drawing. A map (`sf`, coord_sf()
# or an sf layer) has no secondary axis either: it would label the graticule's
# degrees, or under a projected CRS its metres.
.check_sec_axis_compat <- function(
  spec,
  built,
  flip,
  polar,
  trans,
  sf = FALSE
) {
  sec_aes <- unique(vapply(
    Filter(function(s) !is.null(.sec_axis_of(s)), spec@scales),
    function(s) s@aesthetic,
    character(1)
  ))
  if (!length(sec_aes)) {
    return(invisible())
  }
  # Name the coord that is refused; coord_cartesian() and coord_fixed() take
  # a secondary axis.
  ok <- "Secondary axes work with {.fn coord_cartesian} and {.fn coord_fixed}."
  if (flip || polar || trans) {
    coord <- if (flip) {
      "{.fn coord_flip}"
    } else if (polar) {
      "{.fn coord_polar} or {.fn coord_radial}"
    } else {
      "{.fn coord_trans}"
    }
    cli::cli_abort(c(
      paste0("A secondary axis is not supported with ", coord, "."),
      i = ok,
      i = "Drop the {.arg sec.axis}, or the coord."
    ))
  }
  if (isTRUE(sf)) {
    cli::cli_abort(c(
      "A secondary axis is not supported on a map ({.fn coord_sf}, or an sf layer).",
      i = ok,
      i = "Drop the {.arg sec.axis}."
    ))
  }
  if (!is.null(spec@marginal)) {
    cli::cli_abort(
      "A secondary axis is not supported together with {.fn add_marginal}."
    )
  }
  if (built$free_x && "x" %in% sec_aes && .axis_per_panel(built, "x")) {
    cli::cli_abort(c(
      "A secondary {.field x} axis requires a shared {.field x} scale (not {.code scales = \"free_x\"} in {.fn facet_wrap}).",
      i = "{.fn facet_grid} takes one with free scales."
    ))
  }
  if (built$free_y && "y" %in% sec_aes && .axis_per_panel(built, "y")) {
    cli::cli_abort(c(
      "A secondary {.field y} axis requires a shared {.field y} scale (not {.code scales = \"free_y\"} in {.fn facet_wrap}).",
      i = "{.fn facet_grid} takes one with free scales."
    ))
  }
  invisible()
}

# Push the plot's outer scaffold and leave the cursor inside `panel-area`: an
# outer mm-margin grid around a single `null` cell (a grid, not an inset viewport,
# because vellum disallows the mixed npc/mm unit arithmetic an inset would need),
# the plot background behind the margins, the margin-inset centre cell, and the
# panel-area layout grid. Structural viewports carry stable `name`s so vellum's
# layout-debug tools work on a compiled plot: `vl_render(scene, debug = TRUE)`
# outlines them and `vl_why_size(scene, "<name>")` explains a region's extent (the
# "plot" / "plot-background" / "panel-area" / "panel-<r>-<c>" / "axis-*" /
# "strip-*" / "legend*" names are the query keys -- the title bands are
# unnamed; in a composition
# cell or inset the panel, axis, strip, legend and these frame names carry its
# scope in front, "cell-2-axis-x-1", "cell-2-plot-background", see
# `.scope_name()`). Leaves three
# viewports pushed; the caller pops them after drawing.
# `skeleton = TRUE` pushes the same grids unnamed and without the background:
# the frame an inset drawn behind the plot is placed in.
.dp_push_frame <- function(
  scene,
  lay,
  rt,
  skeleton = FALSE,
  scope = .plot_scope()
) {
  m <- rep_len(rt[["plot.margin"]] %||% 0, 4L) # (t, r, b, l) mm
  nm <- function(x) {
    if (skeleton) NULL else .scope_name(scope, x)
  }
  scene <- vellum::vl_push(
    scene,
    vellum::new_vl_viewport(
      name = nm("plot"),
      layout = vellum::vl_grid_layout(
        c(
          vellum::vl_unit(m[4], "mm"),
          vellum::vl_unit(1, "null"),
          vellum::vl_unit(m[2], "mm")
        ),
        c(
          vellum::vl_unit(m[1], "mm"),
          vellum::vl_unit(1, "null"),
          vellum::vl_unit(m[3], "mm")
        )
      )
    )
  )

  # plot background fills the whole page region (behind the margins too)
  pbg <- rt[["plot.background"]]
  if (!skeleton && !.is_blank(pbg)) {
    scene <- vellum::vl_push(
      scene,
      vellum::new_vl_viewport(
        row = 1,
        col = 1,
        rowspan = 3,
        colspan = 3,
        name = nm("plot-background")
      )
    )
    # decorative backdrop -> a PDF artifact, not a read-aloud figure
    scene <- vellum::vl_draw(
      scene,
      vellum::vl_rect_grob(gp = .el_gpar_rect(pbg), role = "presentation")
    )
    scene <- vellum::vl_pop(scene)
  }

  # the real layout lives in the centre cell, inset by the margins
  scene <- vellum::vl_push(scene, vellum::new_vl_viewport(row = 2, col = 2))
  vellum::vl_push(
    scene,
    vellum::new_vl_viewport(
      name = nm("panel-area"),
      layout = vellum::vl_grid_layout(
        lay$widths,
        lay$heights,
        respect = lay$respect
      )
    )
  )
}

# Draw every panel: background + gridlines + marks, each in its own native
# scales, into the pushed `panel-area` grid. A polar panel uses a fixed symmetric
# [-1, 1] square scale, or the box around a partial arc (`.polar_bbox()`; the
# polar context maps data to cartesian within it) and
# its own circular gridlines/labels; a coord_trans panel spans the warped domain;
# the cartesian branch (incl. coord_flip) carries the pan group, clip mask, and
# scale meta. See `dp` (assembled in `.draw_plot`) for the threaded state.

# The mm size (w, h) of panel `p` of layout `lay`, from `pm`, the plot
# context's `panel_mm`. A panel on a lighter track than the others
# (`facet_grid(space = "free")`) is that much smaller: its track's null weight
# times the mm per null unit `pm` carries (`attr(pm, "per_null")`, set where
# `pm` is solved, for a lone plot and for a composition cell alike, and for
# an aspect-locked layout too, whose `pm` is squared to its shorter side for
# the marks that fit a square). Without it, `pm` itself. NULL when `pm` is.
.panel_cell_mm <- function(lay, p, pm) {
  if (is.null(pm)) {
    return(NULL)
  }
  per <- attr(pm, "per_null")
  if (is.null(per)) {
    return(c(w = pm[["w"]], h = pm[["h"]]))
  }
  track <- function(u, i, axis) {
    w <- if (isTRUE(i <= length(u))) .null_weight(u[i]) else 0
    if (w > 0) w * per[[axis]] else pm[[axis]]
  }
  # in a composition cell the panel tracks index the figure grid
  c(
    w = track(lay$grid_widths %||% lay$widths, lay$panel_col[p$c], "w"),
    h = track(lay$grid_heights %||% lay$heights, lay$panel_row[p$r], "h")
  )
}

.dp_draw_panels <- function(scene, dp) {
  spec <- dp$spec
  co <- dp$co
  built <- dp$built
  lay <- dp$lay
  rt <- dp$rt
  flip <- dp$flip
  polar <- dp$polar
  trans <- dp$trans
  plot_sketch <- dp$plot_sketch
  panel_clip <- dp$panel_clip
  hscale <- dp$hscale
  vscale <- dp$vscale
  # More than one panel: facet-panel default keys also carry the source row
  # as a cross-panel `join` (see `.default_keys()`).
  old_faceted <- .ctx_set_faceted(dp$ctx, length(built$panels) > 1L)
  on.exit(.ctx_set_faceted(dp$ctx, old_faceted), add = TRUE)
  for (p in built$panels) {
    hsc <- hscale(p)
    vsc <- vscale(p)
    # Non-position scales: the shared ones, or the panel's own for an
    # aesthetic resolved as independent (see `.panel_scale()`).
    aes_sc <- function(k) .panel_scale(built, p, k)
    psc <- list(
      x = p$x_sc,
      y = p$y_sc,
      color = aes_sc("color"),
      fill = aes_sc("fill"),
      size = aes_sc("size"),
      shape = aes_sc("shape"),
      pattern = aes_sc("pattern"),
      edge_width = aes_sc("edge_width"),
      linewidth = aes_sc("linewidth"),
      alpha = aes_sc("alpha"),
      linetype = aes_sc("linetype"),
      edge_color = aes_sc("edge_color"),
      edge_alpha = aes_sc("edge_alpha"),
      edge_linetype = aes_sc("edge_linetype"),
      flip = flip,
      polar = NULL,
      trans = NULL,
      sketch = plot_sketch,
      sf_geographic = isTRUE(built$sf_geographic),
      sf_crs = built$sf_crs
    )
    psc$graph <- .graph_caps(
      p$resolved,
      spec@edge_data,
      nrow(spec@data),
      psc
    )
    # node glyphs a repelled node label's leader stops at
    psc$node_glyphs <- .node_glyphs(p$resolved, psc)
    # this panel's own mm size, for emitters that size marks to the panel
    psc$panel_mm <- .panel_cell_mm(lay, p, .ctx_plot()$layout$panel_mm)
    pname <- sprintf("panel-%d-%d", p$r, p$c)
    # The viewport name: unique per composition cell and inset.
    vname <- .scope_name(dp$scope, pname)
    # Mark keys keep `pname`, or the cell id an aligned composition's
    # one-panel cell keys its marks by (`dp$panel_key`).
    mkey <- dp$panel_key %||% pname
    # Overlay descriptor (scales + clip flag) for the unclipped boundary-mark
    # sibling, filled per branch below and used by the shared tail.
    this_clip <- panel_clip
    ov_xscale <- hsc$domain
    ov_yscale <- vsc$domain
    # Whether the panel viewport carries a clip_to()/set_mask() mask: its
    # frame is then drawn inside it, masked in one group with the marks.
    masked <- FALSE
    if (polar) {
      ctx <- .polar_ctx(
        co,
        p$x_sc,
        p$y_sc,
        rt,
        .ctx_plot()$layout$panel_mm,
        .ctx_plot()$layout$panel_room,
        # (the box the layout shaped the panel to, for the rim it solved)
        .polar_bbox(co, lay$polar_rmax %||% .POLAR_RMAX, lay$polar_reach)
      )
      psc$polar <- ctx
      this_clip <- TRUE
      ov_xscale <- ctx$bbox$x
      ov_yscale <- ctx$bbox$y
      scene <- vellum::vl_push(
        scene,
        vellum::new_vl_viewport(
          row = lay$panel_row[p$r],
          col = lay$panel_col[p$c],
          xscale = ctx$bbox$x,
          yscale = ctx$bbox$y,
          clip = TRUE,
          name = vname
        )
      )
      scene <- .draw_panel_polar(scene, ctx, rt)
    } else if (trans) {
      # Nonlinear display remap: the panel viewport spans the warped domain; marks
      # warp via `psc$trans`, gridlines/ticks via break/domain-warped scale copies.
      ctx <- .trans_ctx(co, p$x_sc, p$y_sc)
      psc$trans <- ctx
      ov_xscale <- ctx$x_dom
      ov_yscale <- ctx$y_dom
      scene <- vellum::vl_push(
        scene,
        vellum::new_vl_viewport(
          row = lay$panel_row[p$r],
          col = lay$panel_col[p$c],
          xscale = ctx$x_dom,
          yscale = ctx$y_dom,
          clip = panel_clip,
          name = vname,
          # A linear (e.g. identity) coord_trans is effectively cartesian, so it
          # stays pannable and byte-identical to the plain plot; a nonlinear warp is
          # not (a linear pan/zoom wouldn't be axis-aware there).
          pannable = .is_linear_trans(co@xtrans) && .is_linear_trans(co@ytrans)
        )
      )
      scene <- .draw_panel_bg(
        scene,
        .warp_scale(hsc, ctx$x_map),
        .warp_scale(vsc, ctx$y_map),
        rt
      )
    } else {
      # A map draws only the major graticule, as ggplot2's coord_sf() does:
      # `panel.grid.minor` has no effect there.
      rt_bg <- if (identical(co@kind, "sf") || .has_sf_layer(spec)) {
        .no_minor_grid(rt)
      } else {
        rt
      }
      panel_mask <- .clip_mask(spec@clip, hsc$domain, vsc$domain)
      masked <- !is.null(panel_mask)
      scene <- vellum::vl_push(
        scene,
        vellum::new_vl_viewport(
          row = lay$panel_row[p$r],
          col = lay$panel_col[p$c],
          xscale = hsc$domain,
          yscale = vsc$domain,
          clip = panel_clip,
          # A clip_to()/set_mask() geometry mask, built in this panel's native
          # coords (NULL when none is set, leaving the common path untouched).
          mask = panel_mask,
          name = vname,
          meta = .panel_meta(hsc, vsc, .scope_unit(dp$scope), rt_bg),
          # Clip-stable pan group so a host (vellumwidget) can pan/zoom this panel's
          # marks while its clip + the axes stay fixed (axis-aware zoom). Inert for
          # static rendering. This cartesian branch (incl. coord_flip) is pannable;
          # a linear coord_trans matches it (above); polar / nonlinear trans are not.
          pannable = TRUE
        )
      )
      scene <- .draw_panel_bg(scene, hsc, vsc, rt_bg)
      # where this panel's node glyphs sit, for the repel pass
      .repel_note_panel_glyphs(vname, psc$node_glyphs, flip = flip)
      if (identical(co@kind, "sf") && !is.null(co@graticule)) {
        scene <- .draw_graticule(
          scene,
          hsc,
          vsc,
          rt,
          built$sf_crs,
          isTRUE(built$sf_geographic),
          co@graticule
        )
      }
    }
    boundary <- vapply(
      p$resolved,
      function(L) .mark_has(L$mark, "boundary"),
      logical(1)
    )
    if (this_clip && any(boundary) && !all(boundary)) {
      # Mixed plot: draw the ordinary marks clipped to the panel, then the
      # boundary marks (grob/sparkline annotations, graph decorations) in an
      # unclipped sibling overlay at the same cell + scales, so a single inset
      # near the edge does not disable clipping for the whole panel. Boundary
      # marks land on top of the ordinary ones (they are annotations/decorations).
      scene <- .compile_marks(
        scene,
        p$resolved[!boundary],
        psc,
        panel = mkey,
        layer_index = which(!boundary)
      )
      # (the frame under the boundary marks)
      scene <- .draw_panel_frame(
        scene,
        rt,
        lay$panel_row[p$r],
        lay$panel_col[p$c],
        masked
      )
      scene <- vellum::vl_push(
        scene,
        vellum::new_vl_viewport(
          row = lay$panel_row[p$r],
          col = lay$panel_col[p$c],
          xscale = ov_xscale,
          yscale = ov_yscale,
          clip = FALSE,
          name = paste0(vname, "-overlay")
        )
      )
      scene <- .compile_marks(
        scene,
        p$resolved[boundary],
        psc,
        panel = mkey,
        layer_index = which(boundary)
      )
      scene <- vellum::vl_pop(scene) # leave the overlay
    } else {
      scene <- .compile_marks(scene, p$resolved, psc, panel = mkey)
      scene <- .draw_panel_frame(
        scene,
        rt,
        lay$panel_row[p$r],
        lay$panel_col[p$c],
        masked,
        clip = !this_clip
      )
    }
  }
  scene
}

# Leave the panel viewport (current here) and draw its frame
# (`panel.border`) over the panel cell at `row`, `col`, clipped to it, so its
# stroke is cut at the panel's edge. The frame lies outside the panel
# viewport, and so outside the group a host (vellumwidget) pans and zooms: it
# stays put, as the axes do, while the marks move. A panel under a
# clip_to()/set_mask() mask (`masked`) keeps its frame inside its viewport,
# drawn before it is left (clipped there when `clip`, the viewport being
# unclipped): the mask covers the marks and the frame as one group, which a
# mask on a viewport of the frame's own would not reproduce to the pixel, so
# there the frame moves with a pan. A blank border draws nothing.
.draw_panel_frame <- function(
  scene,
  rt,
  row,
  col,
  masked = FALSE,
  clip = FALSE
) {
  if (masked) {
    scene <- .draw_panel_border(scene, rt, clip = clip)
    return(vellum::vl_pop(scene))
  }
  scene <- vellum::vl_pop(scene)
  if (.is_blank(rt[["panel.border"]] %||% element_blank())) {
    return(scene)
  }
  scene <- vellum::vl_push(
    scene,
    vellum::new_vl_viewport(row = row, col = col, clip = TRUE)
  )
  scene <- .draw_panel_border(scene, rt)
  vellum::vl_pop(scene)
}

# Cartesian axes down the left / along the bottom: per panel when a facet_wrap
# scale is free, otherwise once per panel row / column for alignment (a free
# facet_grid scale too: each column / row has its own scale, drawn on the
# outer edge). The left gutter shows the vertical scale, the bottom gutter the
# horizontal; they swap under coord_flip. Secondary axes go on the opposite edge (shared-scale path only, so
# h == x and v == y). Polar panels draw their angular/radial labels inside the
# panel, so this whole block is skipped for them.
.dp_draw_axes <- function(scene, dp) {
  if (dp$polar) {
    return(scene)
  }
  built <- dp$built
  lay <- dp$lay
  rt <- dp$rt
  warp_h <- dp$warp_h
  warp_v <- dp$warp_v
  hscale <- dp$hscale
  vscale <- dp$vscale
  hshared <- dp$hshared
  vshared <- dp$vshared
  # (the row and column an axis drawn at layout row `r` and column `c` is
  # named by: the composition grid's, for a cell drawn on tracks of its
  # own, `.comp_region_draw()`)
  nm <- lay$axis_names
  name_at <- function(r, c) {
    if (!is.null(nm)) c(nm$row[r], nm$col[c])
  }
  if (built$free_y) {
    for (i in seq_along(built$panels)) {
      p <- built$panels[[i]]
      if (!.panel_draws_axis(built, p, "y")) {
        next
      }
      scene <- .draw_y_axis(
        scene,
        lay$panel_row[p$r],
        lay$ylabels_col[p$c],
        warp_v(vscale(p)),
        rt,
        keep = lay$y_keep_panels[[i]],
        free = .axis_per_panel(built, "y"),
        name_at = name_at(lay$panel_row[p$r], lay$ylabels_col[p$c])
      )
    }
  } else {
    for (r in seq_len(lay$R)) {
      scene <- .draw_y_axis(
        scene,
        lay$panel_row[r],
        lay$ylabels_col[1],
        warp_v(vshared),
        rt,
        keep = lay$y_keep,
        name_at = name_at(lay$panel_row[r], lay$ylabels_col[1])
      )
    }
  }
  if (built$free_x) {
    for (i in seq_along(built$panels)) {
      p <- built$panels[[i]]
      if (!.panel_draws_axis(built, p, "x")) {
        next
      }
      scene <- .draw_x_axis(
        scene,
        lay$xlabels_row[p$r],
        lay$panel_col[p$c],
        warp_h(hscale(p)),
        rt,
        keep = lay$x_keep_panels[[i]],
        free = .axis_per_panel(built, "x"),
        name_at = name_at(lay$xlabels_row[p$r], lay$panel_col[p$c])
      )
    }
  } else {
    # A facet_wrap column whose last row is empty draws its axis under its
    # last panel, as ggplot2 does, not at the foot of the grid: in
    # the empty rows below that panel, as tall as the axis row.
    last_r <- vapply(
      seq_len(lay$C),
      function(cc) {
        max(c(
          0L,
          vapply(built$panels, function(p) if (p$c == cc) p$r else 0L, 1L)
        ))
      },
      1L
    )
    for (cc in seq_len(lay$C)) {
      up <- identical(built$fa$type, "wrap") &&
        last_r[cc] > 0L &&
        last_r[cc] < lay$R
      if (up) {
        top <- lay$panel_row[last_r[cc]] + 1L
        scene <- vellum::vl_push(
          scene,
          vellum::new_vl_viewport(
            row = top,
            col = lay$panel_col[cc],
            rowspan = lay$panel_row[lay$R] - top + 1L
          )
        )
        scene <- vellum::vl_push(
          scene,
          vellum::new_vl_viewport(
            layout = vellum::vl_grid_layout(
              vellum::vl_unit(1, "null"),
              c(
                lay$xlabels_unit %||% .lay_heights(lay)[lay$xlabels_row[1]],
                vellum::vl_unit(1, "null")
              )
            )
          )
        )
      }
      scene <- .draw_x_axis(
        scene,
        lay$xlabels_row[1],
        lay$panel_col[cc],
        warp_h(hshared),
        rt,
        lay$xwrap_mm,
        keep = lay$x_keep,
        at = if (up) c(1L, 1L),
        name_at = name_at(lay$xlabels_row[1], lay$panel_col[cc])
      )
      if (up) {
        scene <- vellum::vl_pop(vellum::vl_pop(scene))
      }
    }
  }
  # Secondary axes on the opposite edge. Flip/polar/trans and free facet_wrap
  # scales are rejected above; a free facet_grid() scale draws each row's
  # (column's) own secondary axis on its outer edge, as ggplot2 does.
  # Returns the secondary scale and its keep mask for row (column) `k`.
  sec_of <- function(shared, keep, free, role, side, k) {
    if (free) {
      for (i in seq_along(built$panels)) {
        p <- built$panels[[i]]
        if (p[[side]] == k) {
          return(list(
            sc = .hv_roles(p$x_sc, p$y_sc, FALSE)[[role]]$sec,
            keep = lay[[paste0(keep, "_panels")]][[i]]
          ))
        }
      }
    }
    list(sc = shared$sec, keep = lay[[keep]])
  }
  # A facet_wrap row whose last column is empty draws its secondary y axis
  # beside its last panel, as the x axis of an incomplete column sits under
  # its last panel: in the empty columns right of that
  # panel, as wide as the secondary label column.
  if (!is.null(vshared$sec)) {
    last_c <- vapply(
      seq_len(lay$R),
      function(r) {
        max(c(
          0L,
          vapply(built$panels, function(p) if (p$r == r) p$c else 0L, 1L)
        ))
      },
      1L
    )
    for (r in seq_len(lay$R)) {
      left <- identical(built$fa$type, "wrap") &&
        last_c[r] > 0L &&
        last_c[r] < lay$C
      if (left) {
        first <- lay$panel_col[last_c[r]] + 1L
        scene <- vellum::vl_push(
          scene,
          vellum::new_vl_viewport(
            row = lay$panel_row[r],
            col = first,
            colspan = lay$panel_col[lay$C] - first + 1L
          )
        )
        scene <- vellum::vl_push(
          scene,
          vellum::new_vl_viewport(
            layout = vellum::vl_grid_layout(
              c(
                lay$y2labels_unit %||% lay$widths[lay$y2labels_col],
                vellum::vl_unit(1, "null")
              ),
              vellum::vl_unit(1, "null")
            )
          )
        )
      }
      sec <- sec_of(vshared, "y2_keep", built$free_y, "v", "r", r)
      scene <- .draw_y_axis_sec(
        scene,
        lay$panel_row[r],
        lay$y2labels_col,
        sec$sc,
        rt,
        keep = sec$keep,
        at = if (left) c(1L, 1L),
        name_at = name_at(lay$panel_row[r], lay$y2labels_col)
      )
      if (left) {
        scene <- vellum::vl_pop(vellum::vl_pop(scene))
      }
    }
  }
  if (!is.null(hshared$sec)) {
    for (cc in seq_len(lay$C)) {
      sec <- sec_of(hshared, "x2_keep", built$free_x, "h", "c", cc)
      scene <- .draw_x_axis_sec(
        scene,
        lay$x2labels_row,
        lay$panel_col[cc],
        sec$sc,
        rt,
        lay$x2wrap_mm %||% NA_real_,
        keep = sec$keep,
        name_at = name_at(lay$x2labels_row, lay$panel_col[cc])
      )
    }
  }
  scene
}

# Axis titles, the legend, and the plot title/subtitle/caption/tag bands. Axis
# titles span the panel block (suppressed under polar, which has no title
# gutters); a left/right legend takes its whole column spanning every row, a
# top/bottom legend its row spanning the panel columns; the plot bands span the
# full figure width (an aligned composition cell's: its composition column,
# `lay$band_col` on). `cell = TRUE` draws an aligned composition cell, in the
# order the composition always drew them: the bands (tag first) before the
# legends, and the inside legend before the others.
.dp_draw_labels_legends <- function(scene, dp, cell = FALSE) {
  lay <- dp$lay
  rt <- dp$rt
  vshared <- dp$vshared
  hshared <- dp$hshared
  # (how far a composition cell freed with `free(type = "label")` moves
  # each title towards its panels, mm, `.comp_title_nudge()`)
  nudge <- lay$title_nudge %||% c(l = 0, r = 0, b = 0, t = 0)
  # (a title the layout solve left out, `lay$dropped_tracks`, is not drawn)
  if (!dp$polar && !.track_dropped(lay$dropped_tracks, "axis-y-title")) {
    scene <- .draw_y_title(
      scene,
      lay$panel_row[1],
      lay$ytitle_col,
      vshared$name,
      rt,
      rowspan = lay$panel_row[lay$R] - lay$panel_row[1] + 1,
      wrap_mm = lay$ytitle_wrap_mm %||% NA_real_,
      nudge = c(nudge[["l"]], 0)
    )
  }
  if (!dp$polar && !.track_dropped(lay$dropped_tracks, "axis-x-title")) {
    scene <- .draw_x_title(
      scene,
      lay$xtitle_row,
      lay$panel_col[1],
      hshared$name,
      rt,
      colspan = lay$panel_col[lay$C] - lay$panel_col[1] + 1,
      wrap_mm = lay$xtitle_wrap_mm %||% NA_real_,
      nudge = c(0, nudge[["b"]])
    )
  }
  if (!dp$polar) {
    if (!is.null(vshared$sec) && !is.na(lay$y2title_col)) {
      scene <- .draw_y_title_sec(
        scene,
        lay$panel_row[1],
        lay$y2title_col,
        vshared$sec$name,
        rt,
        rowspan = lay$panel_row[lay$R] - lay$panel_row[1] + 1,
        wrap_mm = lay$y2title_wrap_mm %||% NA_real_,
        nudge = c(-nudge[["r"]], 0)
      )
    }
    if (!is.null(hshared$sec) && !is.na(lay$x2title_row)) {
      scene <- .draw_x_title_sec(
        scene,
        lay$x2title_row,
        lay$panel_col[1],
        hshared$sec$name,
        rt,
        colspan = lay$panel_col[lay$C] - lay$panel_col[1] + 1,
        nudge = c(0, -nudge[["t"]])
      )
    }
  }
  if (cell) {
    scene <- .dp_draw_bands(scene, lay, rt, dp$spec@labels, tag_first = TRUE)
    return(.dp_draw_legends(scene, lay, rt, inside_first = TRUE))
  }
  scene <- .dp_draw_legends(scene, lay, rt)
  .dp_draw_bands(scene, lay, rt, dp$spec@labels)
}

# The plot's title, subtitle and caption bands and its tag, across the
# plot's columns (`lay$ncol_total` from `lay$band_col`, the first), or the
# title and subtitle, and the caption, across the panel columns when the
# theme aligns them with the panels (`.band_on_panels()`). The tag is drawn
# last, or first (`tag_first`, an aligned composition cell).
.dp_draw_bands <- function(scene, lay, rt, labels, tag_first = FALSE) {
  col <- lay$band_col %||% 1
  # (`band_ncol`: bands stepping off a legend column)
  ncol <- lay$band_ncol %||% lay$ncol_total
  # the first column, the column count and the wrap width (mm) of band
  # `kind`
  span <- function(kind, w) {
    if (!.band_on_panels(rt, kind)) {
      return(list(col = col, ncol = ncol, w = w %||% lay$band_w))
    }
    first <- lay$panel_col[1]
    list(
      col = first,
      ncol = lay$panel_col[lay$C] - first + 1L,
      w = w %||% lay$band_w
    )
  }
  tag <- function(scene) {
    if (is.na(lay$tag_row)) {
      return(scene)
    }
    .draw_band_kind(scene, "tag", lay$tag_row, ncol, labels$tag, rt, col = col)
  }
  if (tag_first) {
    scene <- tag(scene)
  }
  ts <- span("title", lay$title_w)
  if (!is.na(lay$title_row)) {
    scene <- .draw_band_kind(
      scene,
      "title",
      lay$title_row,
      ts$ncol,
      labels$title,
      rt,
      ts$w,
      col = ts$col
    )
  }
  if (!is.na(lay$subtitle_row)) {
    scene <- .draw_band_kind(
      scene,
      "subtitle",
      lay$subtitle_row,
      ts$ncol,
      labels$subtitle,
      rt,
      ts$w,
      col = ts$col
    )
  }
  if (!is.na(lay$caption_row)) {
    cs <- span("caption", lay$caption_w)
    scene <- .draw_band_kind(
      scene,
      "caption",
      lay$caption_row,
      cs$ncol,
      labels$caption,
      rt,
      cs$w,
      col = cs$col
    )
  }
  if (!tag_first) {
    scene <- tag(scene)
  }
  scene
}

# The legends at each position (`lay$legend_groups`, split by each guide's
# `position =` or the theme's). A left/right legend takes its column spanning
# every row (an aligned composition cell's: its panel rows,
# `lay$legend_span`); a top/bottom legend takes its row spanning the panel
# columns (centred under/over the panels); an inside legend overlays the
# panels, drawn after the others or before them (`inside_first`). The
# legends at the theme's own position keep the viewport name "legend"; others
# are named "legend-<position>". In a composition cell or inset the names carry
# its scope in front ("cell-2-legend"; `.draw_legends()`).
.dp_draw_legends <- function(scene, lay, rt, inside_first = FALSE) {
  groups <- lay$legend_groups
  vp_name <- function(pos) {
    if (identical(pos, lay$legend_pos)) "legend" else paste0("legend-", pos)
  }
  span <- lay$legend_span %||% c(1L, lay$nrow_total)
  inside <- function(scene) {
    if (is.null(lay$legend_inside) || !length(groups$inside)) {
      return(scene)
    }
    .draw_legend_inside(
      scene,
      lay,
      groups$inside,
      rt,
      name = vp_name("inside"),
      box = lay$legend_inside_box
    )
  }
  if (inside_first) {
    scene <- inside(scene)
  }
  for (side in c("left", "right")) {
    col <- lay$legend_cols[[side]]
    if (is.na(col)) {
      next
    }
    # A vertical legend takes its whole column, spanning every row, and centres
    # its content block within -- so a tall multi-guide legend has the full
    # figure height to work with instead of only the panel-row span. One
    # justified up or down (`legend.justification`) keeps to the
    # panel rows (and a top marginal), clear of the title bands,
    # when it fits beside them; else (or not known to) it stays centred in
    # its column. A composition cell's centred legend moves down or up
    # (`lay$legend_side_shift`) to stay on the page and clear of the cells
    # beside it.
    vj <- lay$legend_side_vjust %||% 0.5
    rows <- span
    just <- 0.5
    if (
      !isTRUE(all.equal(vj, 0.5)) &&
        isTRUE(lay$legend_side_fit[[side]] %||% NA)
    ) {
      just <- vj
      if (is.null(lay$legend_span)) {
        rows <- range(lay$panel_row, lay$marg_top_row, na.rm = TRUE)
      }
    }
    scene <- .draw_legends(
      scene,
      list(row = rows[1], col = col, rowspan = rows[2] - rows[1] + 1L),
      lay$legend_packs[[side]],
      rt,
      name = vp_name(side),
      just = just,
      shift_mm = if (isTRUE(all.equal(just, 0.5))) {
        lay$legend_side_shift[[side]] %||% 0
      } else {
        0
      }
    )
  }
  for (side in c("top", "bottom")) {
    row <- lay$legend_rows[[side]]
    if (is.na(row)) {
      next
    }
    scene <- .draw_legends(
      scene,
      list(
        row = row,
        col = lay$panel_col[1],
        colspan = lay$panel_col[lay$C] - lay$panel_col[1] + 1
      ),
      lay$legend_packs[[side]],
      rt,
      name = vp_name(side),
      just = lay$legend_row_just %||% 0.5,
      shift_x_mm = .legend_row_shift(
        lay$legend_row_room,
        lay$legend_packs[[side]]$width,
        lay$legend_row_just %||% 0.5
      )
    )
  }
  if (!inside_first) {
    scene <- inside(scene)
  }
  .dp_draw_panel_legends(scene, lay, rt)
}

# The per-panel legends (`position = "panel"`, the default of a scale resolved
# "independent"): each panel's legends in its own legend track -- a vertical
# stack in the panel's row of its column's track (left / right), or a
# horizontal row in the panel's column of its row's track (top / bottom),
# justified along the panel edge by `legend.justification` -- or inside the
# panel, at the box and position its plan fitted to that panel
# (`.plan_fit_inside()`). Named "legend-panel-<row>-<col>" (scoped like the
# plot's legend).
.dp_draw_panel_legends <- function(scene, lay, rt) {
  pl <- lay$panel_legends
  if (is.null(pl)) {
    return(scene)
  }
  for (i in seq_along(pl$guides)) {
    g <- pl$guides[[i]]
    if (!length(g)) {
      next
    }
    r <- pl$at[[i]][1]
    c <- pl$at[[i]][2]
    name <- sprintf("legend-panel-%d-%d", r, c)
    if (identical(pl$side, "inside")) {
      scene <- .draw_legend_inside(
        scene,
        list(
          legend_inside = if (is.null(pl$inside_pos[[i]])) {
            pl$inside
          } else {
            list(pos = pl$inside_pos[[i]], just = pl$inside$just)
          },
          panel_row = lay$panel_row[r],
          panel_col = lay$panel_col[c],
          R = 1L,
          C = 1L
        ),
        g,
        rt,
        name = name,
        box = pl$inside_boxes[[i]]
      )
    } else if (pl$side %in% c("left", "right")) {
      scene <- .draw_legends(
        scene,
        list(row = lay$panel_row[r], col = pl$cols[c]),
        pl$packs[[i]],
        rt,
        name = name,
        just = pl$just[2]
      )
    } else {
      scene <- .draw_legends(
        scene,
        list(row = pl$rows[r], col = lay$panel_col[c]),
        pl$packs[[i]],
        rt,
        name = name,
        just = pl$just[1]
      )
    }
  }
  scene
}

# The least height (mm) a panel row may keep before a plot too short for its
# fixed rows gives up optional ones, and the least width a panel
# column may keep before a plot too narrow gives up optional columns. A panel
# squeezed below it is unreadable, so "some room" is not
# enough. (The layout solve, R/layout-solve.R.)
.PANEL_MIN_MM <- 5

# Compile one plot: plan it (`.plan_plot()`, R/plot-plan.R: build the panels,
# lay out and solve its grid), then draw the plan (`.draw_planned()`). The
# single-panel case is a 1x1 grid. `.draw_plot()` renders into the *current*
# viewport of `scene` (pushing and popping its own grid_layout), so a
# composition can place plots in cells.
# `describe = TRUE` (the single-plot compile) also sets the scene's alt text from
# the titles record the panel build made, so it names the titles that are drawn.
# `insets` (from `.draw_inset_plot()`) carries the insets of a
# one-plot composition that are aligned to this plot's panel area or plot area:
# `list(insets, which, box_mm)`, drawn inside the plot's layout grid.
# `page` is the size (inches, w / h) of the box the plot is drawn into when the
# caller knows it and it is not the plot's own (a composition cell); it sizes
# the panel the mark emitters fit text to (the plot context's `panel_mm`), and
# the layout is solved on it (tick labels, strips and title bands wrap to its
# width; legends, strips and tick labels fit its height).
# `scope` says where the plot sits (`.comp_scope()`, R/scope.R: a lone plot,
# a composition or table cell, an inset, a plot drawn as a mark); it names
# every viewport the plot draws and prefixes its mark keys. `collected` holds
# the keys of the guides its composition collected into the figure legend,
# which this cell leaves out.
# `ctx` is the compile context (`.compile_ctx()`, R/context.R), or the plot
# context of the host a plot drawn as a mark sits in; the plot draws in a
# plot context of its own, belonging to that compile. `box` is the kind of
# box it is drawn into, for the overrun warning (`.overrun_box()`).
.draw_plot <- function(
  scene,
  spec,
  frozen_scales = NULL,
  describe = FALSE,
  insets = NULL,
  page = NULL,
  scope = .scope_root(),
  collected = NULL,
  ctx,
  box = NULL
) {
  plan <- .plan_plot(
    spec,
    scope = scope,
    ctx = ctx,
    page = page,
    frozen_scales = frozen_scales,
    collected = collected,
    insets = insets,
    box = box
  )
  .draw_planned(scene, plan, insets = insets, describe = describe)
}

# Draw a plot plan (`.plan_plot()`) into the current viewport of `scene`:
# push the plot's frame and its solved grid (`.dp_push_frame()`), then draw
# the panels, marginals, axes, strips, axis titles, legends and title bands
# into the tracks the plan gave them. No plot-level size is measured here:
# the tracks, wrap budgets, keep masks, inside legend boxes and inset
# placements come from the plan. (Inside those boxes the guide drawers still
# arrange their guides, and the mark emitters fit text to the panel.)
# `insets` are the insets the plan placed (`plan$insets`); `describe` sets
# the scene's alt text. `placed` is the plan's layout placed in an aligned
# composition's grid (`.comp_placed_lay()`), which the composition has
# pushed: the plot then draws into those tracks, with no frame of its own.
.draw_planned <- function(
  scene,
  plan,
  insets = NULL,
  describe = FALSE,
  placed = NULL
) {
  pctx <- plan$ctx
  old_ctx <- .ctx_bind(pctx)
  on.exit(.ctx_bind(old_ctx), add = TRUE)
  cell <- !is.null(placed)
  lay <- placed %||% plan$lay
  rt <- .rt_dropping(plan$rt, plan$dropped_tracks)
  built <- plan$built
  spec <- plan$spec
  scope <- plan$scope

  # The draw context threaded to the panel/axis/legend drawers below, so each is
  # a `(scene, dp)` helper rather than a call with a dozen positional locals.
  # `hscale`/`vscale` (per-panel h/v role picks) and `warp_h`/`warp_v` (coord_trans
  # axis warps) are closures the plan made; everything else is a plain value.
  dp <- list(
    spec = spec,
    co = plan$co,
    built = built,
    lay = lay,
    rt = rt,
    guides = plan$guides,
    flip = plan$flip,
    polar = plan$polar,
    trans = plan$trans,
    plot_sketch = plan$plot_sketch,
    panel_clip = plan$panel_clip,
    hshared = plan$hshared,
    vshared = plan$vshared,
    hscale = plan$hscale,
    vscale = plan$vscale,
    warp_h = plan$warp_h,
    warp_v = plan$warp_v,
    scope = scope,
    ctx = pctx,
    # an aligned cell of one panel keys its marks by its cell id
    panel_key = if (cell && length(built$panels) == 1L) {
      .scope_unit(scope) %||% NA_character_
    }
  )

  if (!is.null(insets)) {
    # insets behind the plot: placed in an unnamed copy of its grid, drawn
    # before anything of the plot itself
    scene <- .dp_push_frame(scene, lay, rt, skeleton = TRUE, scope = scope)
    scene <- .dp_draw_insets(scene, plan, insets, on_top = FALSE)
    scene <- vellum::vl_pop(vellum::vl_pop(vellum::vl_pop(scene)))
  }

  if (!cell) {
    scene <- .dp_push_frame(scene, lay, rt, scope = scope)
  }

  scene <- .dp_draw_panels(scene, dp)

  # marginal distributions (add_marginal()): drawn into the reserved top/right
  # tracks, sharing the single panel's scales. Single panel, Cartesian only
  # (guarded in the plan), so `built$panels[[1]]` is the panel. The marginals
  # draw with a layer record of their own, not the last panel layer's: no
  # element keys (a density curve or a histogram bar is no row
  # of the data) and a sketch seed of their own.
  if (!is.null(spec@marginal)) {
    p1 <- built$panels[[1]]
    src <- .marginal_source(p1$resolved)
    .ctx_set_layer(pctx, .ctx_layer(layer = length(spec@layers) + 1L))
    scene <- .draw_marginals(
      scene,
      spec@marginal,
      src,
      lay,
      plan$hscale(p1),
      plan$vscale(p1),
      built$scales[[src$channel]],
      rt,
      plan$plot_sketch,
      trans = .stat_trans(spec),
      bin_range = p1$bin_range
    )
  }

  scene <- .dp_draw_axes(scene, dp)

  scene <- .draw_strips(scene, built, lay, rt)

  scene <- .dp_draw_labels_legends(scene, dp, cell = cell)

  if (!is.null(insets)) {
    scene <- .dp_draw_insets(scene, plan, insets, on_top = TRUE)
  }

  if (!cell) {
    scene <- vellum::vl_pop(scene) # inner layout grid
    scene <- vellum::vl_pop(scene) # centre cell
    scene <- vellum::vl_pop(scene) # outer margin grid
  }
  # What the grammar lint rules need from the trained scales, left on the scene
  # for them to read. Set here because this is where `built` already exists --
  # recomputing it would put a panel build on every render, including every frame
  # of an animation, to serve a check almost no render asks for. See R/lint.R.
  attr(scene, "vellumplot_lint_scales") <- .lint_scales_summary(
    built$scales,
    built$titles
  )
  # and kept per plot in the compile context, for a composition
  .ctx_add_lint(pctx$compile, scope, attr(scene, "vellumplot_lint_scales"))
  if (describe) {
    scene <- vellum::vl_describe(
      scene,
      title = scene@title,
      desc = .alt_desc_safe(plan$spec0, built$titles, built)
    )
    # An aspect-locked plot (coord_fixed / coord_sf / polar / aspect.ratio)
    # tells vellum::vl_scene_inset() the shape of its content, so an inset of it
    # hugs the map instead of framing empty bands.
    attr(scene, "vellum_content_fit") <- plan$content_fit
  }
  scene
}

# The first and last row and column of a plot's `panel-area` grid that an
# inset aligned to `align_to` spans, as patchwork's inset_element()
# does: `"panel"` from the first panel to the last (strips and gaps between
# panels included), `"plot"` every track but the tag, title, subtitle and
# caption bands (which stack outermost, above and below).
.inset_span <- function(lay, align_to) {
  if (identical(align_to, "panel")) {
    return(list(rows = range(lay$panel_row), cols = range(lay$panel_col)))
  }
  top <- max(c(0L, lay$tag_row, lay$title_row, lay$subtitle_row), na.rm = TRUE)
  bottom <- if (is.na(lay$caption_row)) {
    lay$nrow_total
  } else {
    lay$caption_row - 1L
  }
  list(rows = c(top + 1L, bottom), cols = c(1L, lay$ncol_total))
}

# The mm size (width, height) of a `.inset_span()` region when the plot fills a
# `box_mm` page, or NULL when the page size is unknown (NA entries for a track
# that cannot be measured).
.inset_span_mm <- function(lay, rt, span, box_mm) {
  if (is.null(box_mm)) {
    return(NULL)
  }
  u <- .panel_mm(
    lay$widths,
    lay$heights,
    box_mm[1] / 25.4,
    box_mm[2] / 25.4,
    rt,
    respect = isTRUE(lay$respect)
  )
  size <- function(units, idx, unull) {
    sum(vapply(
      idx,
      function(i) {
        w <- .null_weight(units[i])
        if (w > 0) {
          w * unull
        } else {
          tryCatch(vellum::vl_convert(units[i], "mm"), error = function(e) {
            NA_real_
          })
        }
      },
      numeric(1)
    ))
  }
  c(
    size(lay$widths, seq(span$cols[1], span$cols[2]), u[["w"]]),
    size(lay$heights, seq(span$rows[1], span$rows[2]), u[["h"]])
  )
}

# Draw the aligned insets (`insets`, see `.draw_plot()`) layered `on_top` or
# behind, each in the region of the pushed `panel-area` grid the plan placed
# it in (`plan$insets`: its span and that span's mm size). The insets draw in
# the plot's context, whose compile they share.
.dp_draw_insets <- function(scene, plan, insets, on_top) {
  for (k in insets$which) {
    ins <- insets$insets[[k]]
    if (!identical(isTRUE(ins$on_top), on_top)) {
      next
    }
    at <- plan$insets[[k]]
    span <- at$span
    scene <- vellum::vl_push(
      scene,
      vellum::vl_viewport(
        row = span$rows[1],
        col = span$cols[1],
        rowspan = span$rows[2] - span$rows[1] + 1L,
        colspan = span$cols[2] - span$cols[1] + 1L
      )
    )
    scene <- .draw_inset(
      scene,
      ins,
      k,
      at$mm,
      scope = insets$scopes[[k]],
      ctx = plan$ctx
    )
    scene <- vellum::vl_pop(scene)
  }
  scene
}

# The fixed-aspect content box of a plot's layout, in vellum's
# `vellum_content_fit` form: `c(fixed_w, fixed_h, null_w, null_h)` -- the
# absolute width and height (mm) of the frame (the theme's plot.margin plus
# every gutter, title and legend track) and the weights of the aspect-locked
# `null` (panel) tracks, one null unit being the same size both ways. NULL for
# a plot without a locked aspect, or a track that cannot be measured.
.content_fit <- function(lay, rt) {
  if (!isTRUE(lay$respect)) {
    return(NULL)
  }
  pm <- rep_len(rt[["plot.margin"]] %||% 0, 4L) # (t, r, b, l) mm
  part <- function(units) {
    n <- length(units)
    w <- vapply(seq_len(n), function(i) .null_weight(units[i]), numeric(1))
    f <- vapply(
      seq_len(n),
      function(i) {
        if (w[i] > 0) {
          0
        } else {
          tryCatch(vellum::vl_convert(units[i], "mm"), error = function(e) NA)
        }
      },
      numeric(1)
    )
    c(sum(f), sum(w))
  }
  wd <- part(lay$widths)
  ht <- part(lay$heights)
  out <- c(wd[1] + pm[2] + pm[4], ht[1] + pm[1] + pm[3], wd[2], ht[2])
  if (!all(is.finite(out)) || any(out[3:4] <= 0)) {
    return(NULL)
  }
  out
}

# Shrink a box (`w` x `h` mm) to the content of a `.content_fit()` box: the
# frame plus the largest aspect-locked panel that fits. When the frame alone
# overruns the box one way (an extreme aspect on a small box), the panel gets
# no room and the box shrinks the other way to the frame, rather than keep
# its whole size around a panel it cannot show. NULL when the frame
# overruns the box both ways.
.fit_box <- function(cf, w, h) {
  aw <- w - cf[1]
  ah <- h - cf[2]
  if (!is.finite(aw) || !is.finite(ah) || (aw <= 0 && ah <= 0)) {
    return(NULL)
  }
  u <- max(0, min(aw / cf[3], ah / cf[4]))
  c(w = min(w, cf[1] + u * cf[3]), h = min(h, cf[2] + u * cf[4]))
}

# The scene (page) background, derived from the resolved theme's plot.background:
# a blank / NA-fill background yields a transparent canvas (so the plot sits on
# whatever surrounds it -- e.g. an embedded sparkline). The default theme keeps a
# white plot.background, so ordinary plots are unchanged.
.scene_bg <- function(rt) {
  pbg <- rt[["plot.background"]]
  if (.is_blank(pbg)) {
    return("transparent")
  }
  fill <- pbg@fill
  if (is.null(fill) || (length(fill) == 1L && is.na(fill))) {
    "transparent"
  } else {
    fill
  }
}

# The body of the as_vellum_scene() method for a single plot. `ctx` is the
# compile context (`.compile_ctx()`, R/context.R): made here, or by the caller
# when it reads it afterwards (the repel pass) or shares part of it with other
# compiles (an animation's keyframes). It is bound for the compile and
# dropped with it, so nothing of the compile outlives it.
.compile_plot <- function(spec, frozen_scales = NULL, ctx = .compile_ctx()) {
  # The rows the plot and the plots drawn as its marks drop are told in one
  # warning, at the end of the compile (unless a caller, an animation,
  # collects them across compiles).
  ok <- FALSE
  if (is.null(ctx$overrun)) {
    ctx$overrun <- .ctx_overrun()
    on.exit(.overrun_flush(ctx$overrun, ok), add = TRUE)
  }
  old_ctx <- .ctx_bind(ctx)
  on.exit(.ctx_bind(old_ctx), add = TRUE)
  scene <- vellum::vl_scene(
    width = spec@width,
    height = spec@height,
    dpi = spec@dpi,
    bg = .scene_bg(.resolve_theme(.theme_of(spec))),
    # Accessibility (WCAG 1.1.1): the plot title is the accessible name and the
    # alt text is the description. vellum emits these as an accessible SVG /
    # tagged PDF. Additive — geometry is unchanged. See R/alt.R.
    # The description (alt text) is set once the panels are built, from their
    # titles record; see .draw_plot(describe = TRUE).
    title = .alt_name(spec@labels)
  )
  scene <- .draw_plot(
    scene,
    spec,
    frozen_scales = frozen_scales,
    describe = TRUE,
    ctx = ctx
  )
  # Carry the row-key / scale-ref schema on the returned scene (DESIGN §4). Set
  # last so it survives to the caller; the `id` of each record matches a grob's
  # `data-vellum-id`. Additive only -- vl_render() ignores it.
  attr(scene, "vellumplot_provenance") <- .provenance_snapshot(ctx)
  ok <- TRUE
  scene
}

# Facet strips: wrap draws one above each panel; grid draws column strips along
# the top and rotated row strips down the right.
.draw_strips <- function(scene, built, lay, rt) {
  fa <- built$fa
  # (the strips whose labels the solve left out, `.strip_labels_unfit()`,
  # keep their backgrounds)
  gone <- lay$strip_labels_dropped %||% character()
  if (fa$type == "wrap") {
    labs <- fa$wrap_labels
    for (i in seq_along(built$panels)) {
      p <- built$panels[[i]]
      scene <- .draw_strip(
        scene,
        lay$wrapstrip_row[p$r],
        lay$panel_col[p$c],
        labs[[i]],
        rt,
        name = sprintf("strip-%d-%d", p$r, p$c),
        label_out = sprintf("strip-%d-%d", p$r, p$c) %in% gone,
        wrap_mm = lay$strip_wrap_mm %||% NA_real_
      )
    }
  } else if (fa$type == "grid") {
    if (!is.null(fa$col_labels)) {
      for (cc in seq_len(lay$C)) {
        scene <- .draw_strip(
          scene,
          lay$colstrip_row,
          lay$panel_col[cc],
          fa$col_labels[[cc]],
          rt,
          name = sprintf("strip-col-%d", cc),
          label_out = sprintf("strip-col-%d", cc) %in% gone,
          wrap_mm = lay$strip_wrap_mm %||% NA_real_
        )
      }
    }
    if (!is.null(fa$row_labels)) {
      for (r in seq_len(lay$R)) {
        scene <- .draw_strip(
          scene,
          lay$panel_row[r],
          lay$rowstrip_col,
          fa$row_labels[[r]],
          rt,
          dir = "y",
          name = sprintf("strip-row-%d", r),
          label_out = sprintf("strip-row-%d", r) %in% gone
        )
      }
    }
  }
  scene
}

# Register the compiler on vellum's seam generic. Bind the generic to a local
# name first: the `method(g, cls) <- fn` replacement form would otherwise try to
# assign back into the `vellum` namespace. Mutating via the local binding still
# registers on the shared generic, so `vellum::vl_render(plot, path)` dispatches here.
.as_vellum_scene <- vellum::as_vellum_scene
S7::method(.as_vellum_scene, PlotSpec) <- function(x, ...) {
  .plot_scene(x)
}

# The compile behind a plot's as_vellum_scene(). `element_keys = TRUE` is
# provenance_join()'s compile only (see `.compile_ctx()`): it is kept out of
# the public method so no user-visible scene carries the stand-in keys.
.plot_scene <- function(x, element_keys = FALSE) {
  # the compile's context, kept for the repel pass, which reads the node
  # glyphs the marks noted in it
  ctx <- .compile_ctx(element_keys = element_keys)
  # (`legend.position = "auto"` placed before the compile, from a probe of
  # the plot drawn without its legend)
  x <- .resolve_auto_legend(x, ctx$fits)
  scene <- .compile_plot(x, ctx = ctx)
  # Label repulsion is a single post-compile pass over the built scene: the
  # engine solver moves each named label (and its background) by an absolute mm
  # offset and we draw the leaders. Coordinate-agnostic, so it spans facets /
  # polar / warped panels together. See R/repel.R.
  if (.any_repel(x)) {
    scene <- .repel_scene(scene, x, ctx)
  }
  # the selections its interactions use but nobody declares, for the
  # undeclared_selection lint rule
  undeclared <- .undeclared_selections(x)
  if (length(undeclared)) {
    attr(scene, "vellumplot_lint_selections") <- undeclared
  }
  scene
}

# The size (mm, w / h) of an inside legend's box holding `guides`, and
# their packing (`pack`, one column, `.legend_pack()`), which the drawer
# draws.
.legend_inside_box <- function(guides, rt) {
  pack <- .legend_pack(guides, rt)
  list(pack$width, pack$height, pack = pack)
}

# The extent (mm) of what an inside legend box `box` (`.legend_inside_box()`)
# draws, from the left, right, bottom and top of the box: inside its outer
# `legend.margin`, and inside the half key-row gap below its last key row
# and above its first, which hold nothing (each key row's pitch holds a
# whole gap, `.guide_height_mm()`). A title on top of a guide fills the
# box's top edge, and a guide other than keys (a colour bar, bins) has no
# such gap.
.legend_inside_inset <- function(box) {
  pack <- box$pack
  m <- pack$m
  keys <- all(vapply(
    pack$guides,
    function(g) {
      !g$kind %in%
        c(
          "color_continuous",
          "color_steps",
          "color_bivariate",
          "size_nested"
        ) &&
        !isTRUE(g$sc$bins)
    },
    NA
  ))
  titled <- isTRUE(m$show_title) &&
    any(vapply(pack$guides, function(g) !is.null(g$sc$name), NA))
  gap <- if (keys) m$row_gap / 2 else 0
  c(
    l = m$margin[4],
    r = m$margin[2],
    b = m$margin[3] + gap,
    t = m$margin[1] + if (titled) 0 else gap
  )
}

# An inside legend holding `guides` fitted to the panel area it is placed
# in (`area`, mm, w / h): kept at its own size where it fits, else its keys
# wrapped into columns as a legend beside the panels wraps them to its
# height (`.legend_pack()`), or its guides set side by side
# (`legend.box = "horizontal"`) wrapped into rows of its width as a legend
# above the panels wraps them, else wrapped with its keys shrunk to the
# height of a label line, the smallest that still shortens a key row (a
# row is never shorter than its label, `.guide_height_mm()`). A legend fits
# when what it draws does (`.legend_inside_inset()`): the empty room around
# that may hang over the panels' edge, as it did before legends were
# fitted. Returns the box (`.legend_inside_box()`), or NULL when it does
# not fit even then, with the directions it runs short in (`dirs`: "row"
# too tall, "col" too wide).
.legend_inside_fit <- function(guides, rt, area) {
  m <- .legend_metrics(rt)
  over <- function(b) {
    i <- .legend_inside_inset(b)
    c(
      row = b[[2]] - i[["b"]] - i[["t"]] > area[["h"]] + 0.01,
      col = b[[1]] - i[["l"]] - i[["r"]] > area[["w"]] + 0.01
    )
  }
  box <- .legend_inside_box(guides, rt)
  if (!any(over(box))) {
    return(list(box = box))
  }
  # (a row of guides, `legend.box = "horizontal"`, wraps into rows of the
  # area's width, its guides splitting their keys to its height; a column
  # of them wraps into columns of its height)
  row_box <- identical(m$box, "horizontal")
  packed <- function(m) {
    pack <- .legend_pack(
      guides,
      rt,
      "vertical",
      if (row_box) area[["w"]] + m$margin[2] + m$margin[4] else area[["h"]],
      m = m,
      across = if (row_box) {
        area[["h"]] + m$margin[1] + m$margin[3]
      } else {
        area[["w"]] + m$margin[2] + m$margin[4]
      },
      along_box = TRUE
    )
    list(pack$width, pack$height, pack = pack)
  }
  box <- packed(m)
  if (!any(over(box))) {
    return(list(box = box))
  }
  small <- m
  small$key <- min(m$key, m$text_h)
  small$key_w <- min(m$key_w, m$text_h)
  small$key_h <- min(m$key_h, m$text_h)
  box <- packed(small)
  if (!any(over(box))) {
    return(list(box = box))
  }
  list(box = NULL, dirs = names(which(over(box))))
}

# The extent (mm, from the panel area's left and bottom: x0, x1, y0, y1)
# of what an inside legend at `at` (panel-area fractions, x / y), justified
# at `just`, draws from its box `box` (`.legend_inside_box()`,
# `.legend_inside_inset()`), on the panel area `area` (mm, w / h).
.legend_inside_extent <- function(at, just, box, area) {
  i <- .legend_inside_inset(box)
  x0 <- at[1] * area[[1]] - just[1] * box[[1]]
  y0 <- at[2] * area[[2]] - just[2] * box[[2]]
  c(
    x0 = x0 + i[["l"]],
    x1 = x0 + box[[1]] - i[["r"]],
    y0 = y0 + i[["b"]],
    y1 = y0 + box[[2]] - i[["t"]]
  )
}

# Is an inside legend at `at` (panel-area fractions, x / y), justified at
# `just`, holding the box `box` (`.legend_inside_box()`) placed outside the
# panel area (`area`, mm, w / h) on purpose: its position off the area
# (below 0 or above 1), or what it draws (`.legend_inside_extent()`) wholly
# past an edge along either axis (`c(1, 0.5)` justified `c(0, 0.5)` sits
# just right of the panels, as in ggplot2)? Such a legend is neither
# fitted nor moved.
.legend_inside_outside <- function(at, just, box, area) {
  e <- .legend_inside_extent(at, just, box, area)
  any(at < 0 | at > 1) ||
    e[["x0"]] >= area[[1]] - 0.01 ||
    e[["x1"]] <= 0.01 ||
    e[["y0"]] >= area[[2]] - 0.01 ||
    e[["y1"]] <= 0.01
}

# The position `at` (panel-area fractions, x / y) of an inside legend
# holding the box `box` (`.legend_inside_box()`), justified at `just`,
# moved just far enough that what it draws (`.legend_inside_extent()`)
# stays inside the panel area (`area`, mm, w / h). An axis along which it
# does not fit keeps its position.
.legend_inside_clamp <- function(at, just, box, area) {
  e <- .legend_inside_extent(at, just, box, area)
  lo <- e[c("x0", "y0")]
  hi <- e[c("x1", "y1")]
  for (k in 1:2) {
    a <- area[[k]]
    if (!is.finite(a) || a <= 0 || hi[[k]] - lo[[k]] > a + 1e-6) {
      next
    }
    shift <- if (lo[[k]] < 0) {
      -lo[[k]]
    } else if (hi[[k]] > a) {
      a - hi[[k]]
    } else {
      0
    }
    if (abs(shift) > 1e-6) {
      at[k] <- at[k] + shift / a
    }
  }
  at
}

# An inside legend (theme(legend.position = "inside" / c(x, y))): a vertical
# legend box over the panel area, its justification point at the position
# (both in fractions of the panel area). A 1 mm anchor viewport sits at the
# position and the box is offset from it in mm, since the panel's own size is
# only known at render time. The panel-area span is named
# "legend-inside-anchor": the legend itself takes `name`, which is
# "legend-inside" when a guide (not the theme) puts it inside, and the two
# shared that name. `box` is the legend box's size (mm, w / h,
# `.legend_inside_box()`) as the plot's plan measured it (measured here when
# NULL).
.draw_legend_inside <- function(
  scene,
  lay,
  guides,
  rt,
  name = "legend",
  scope = .plot_scope(),
  box = NULL
) {
  at <- lay$legend_inside$pos
  just <- lay$legend_inside$just
  box <- box %||% .legend_inside_box(guides, rt)
  w <- box[[1]]
  h <- box[[2]]
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      row = lay$panel_row[1],
      col = lay$panel_col[1],
      rowspan = lay$panel_row[lay$R] - lay$panel_row[1] + 1,
      colspan = lay$panel_col[lay$C] - lay$panel_col[1] + 1,
      name = .scope_name(scope, "legend-inside-anchor")
    )
  )
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      x = vellum::vl_unit(at[1], "npc"),
      y = vellum::vl_unit(at[2], "npc"),
      width = vellum::vl_unit(1, "mm"),
      height = vellum::vl_unit(1, "mm")
    )
  )
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      x = vellum::vl_unit(0.5 + (0.5 - just[1]) * w, "mm"),
      y = vellum::vl_unit(0.5 + (0.5 - just[2]) * h, "mm"),
      width = vellum::vl_unit(w, "mm"),
      height = vellum::vl_unit(h, "mm"),
      layout = vellum::vl_grid_layout(
        widths = vellum::vl_unit(1, "null"),
        heights = vellum::vl_unit(1, "null")
      )
    )
  )
  scene <- .draw_legends(
    scene,
    list(row = 1, col = 1),
    box$pack %||% .legend_pack(guides, rt),
    rt,
    name = name,
    scope = scope
  )
  scene <- vellum::vl_pop(scene)
  scene <- vellum::vl_pop(scene)
  vellum::vl_pop(scene)
}

#' Render a plot to a file
#'
#' Compiles a [PlotSpec] into a [vellum::vl_scene()] and writes it, the
#' counterpart of `ggplot2::ggsave()`. The output format is taken from the
#' file extension:
#'
#' * `.png` and `.tif`/`.tiff`: a raster at `dpi`. A TIFF is RGB on an opaque
#'   background (the form journals ask for) and RGBA otherwise.
#' * `.jpg`/`.jpeg`: the same raster, compressed lossily at `quality`, for
#'   the journals and upload forms that ask for JPEG. JPEG has no
#'   transparency, so a transparent background is flattened on white.
#' * `.svg` and `.pdf`: vector output, at the plot's physical size.
#' * `.pptx`: a one-slide PowerPoint file of editable shapes at the plot's
#'   size, with no other package needed. For several slides use
#'   [vellum::vl_pptx_pages()], and to place a plot on a slide of an officer
#'   deck wrap it in [vellum::vl_as_dml()] for `officer::ph_with()`.
#' * `.html`: the interactive widget of vellumwidget's `as_widget()`, with
#'   tooltips, selection and pan/zoom, as a stand-alone page. It needs the
#'   vellumwidget package, and pandoc (which RStudio and Quarto ship) to inline
#'   the JavaScript into one file; without pandoc the JavaScript goes into a
#'   `_files` folder that must travel with the page.
#' * `.gif`, `.apng`, and `.png` or `.svg` given an animation: an animation
#'   from [animate()] is written by [anim_save()]. A plot with a transition
#'   (from [transition_states()] and friends) written to `.gif` or `.apng` is
#'   animated with [animate()]'s defaults first, at the `width`, `height`,
#'   `dpi` and `scale` given here; call [animate()] yourself to set the frames.
#'   Written to any other format, such a plot is a still that draws all of
#'   its states at once, and `render_plot()` warns (class
#'   `vellumplot_still_transition`), as [plot_svg()], printing and knitting
#'   do; use [anim_frame()] for a still of one frame.
#'
#' Prefer PNG or TIFF to JPEG where you can: they are lossless, and a
#' plot's flat colours and sharp edges are what JPEG compresses worst. Video
#' (`.mp4`, `.webm`, `.mov`) and animated WebP are not written; see
#' [anim_save()] for how to convert a GIF or APNG.
#'
#' [vellum::vl_render()] also works on a plot directly, dispatching through
#' the `as_vellum_scene()` seam.
#'
#' @section Size:
#' A plot is laid out at its own `width` and `height` (set in [vplot()],
#' 6 by 4 inches unless given), and `width` and `height` here replace them for
#' this file, in `units`. The size changes the layout: text keeps its point
#' size, so a smaller figure has relatively bigger text, as in
#' `ggplot2::ggsave()`. Pixels (`"px"`) count at `dpi` (the plot's own when
#' `dpi` is `NULL`), so `width = 1200, units = "px", dpi = 300` is a 4-inch
#' figure. An animation from [animate()] keeps the size it was animated at,
#' so these arguments are an error for one.
#'
#' `scale` is vellum's resolution multiplier, not `ggsave()`'s: `scale = 2`
#' doubles the pixels of a raster at the same physical size and layout (it
#' multiplies `dpi`), where `ggsave(scale = 2)` doubles the figure's size.
#' It also doubles an SVG's `width` and `height` attributes, which are in
#' pixels; a `.pdf`, `.pptx` or `.html` file ignores it, with a warning. For
#' a bigger figure, give a bigger `width` and `height`. The default
#' resolution is the plot's, 96 dpi unless set in [vplot()], where `ggsave()`
#' uses 300.
#'
#' @param plot A [PlotSpec], a composition, a [vtable()], or an animation from
#'   [animate()]. A plot wrapped in [free()] is drawn as the plot. Anything
#'   else vellum renders also works, as in [plot_svg()]: a ggplot or a grid
#'   grob (converted at 7 by 7 inches, see [vellum::as_vellum()]) or a vellum
#'   scene, drawn at its own size.
#' @param path Output file path; its extension picks the format.
#' @param text For SVG and PowerPoint output, how text is written: `"native"`
#'   (default) for selectable, editable text, `"outline"` for glyph outlines
#'   (see [vellum::vl_render()]). Ignored for raster output.
#' @param dpi Output resolution in dots per inch. `NULL` (default) uses the
#'   plot's authored resolution (set on [vplot()]); a number overrides it for
#'   this render, so the PNG's pixel dimensions become `width * dpi` by
#'   `height * dpi`. Ignored by `.svg`, `.pdf` and `.pptx`, which are
#'   resolution-independent, except to convert a size in pixels.
#' @param cvd Colour-vision-deficiency simulation for a raster render: one of
#'   `"none"` (default), `"protanopia"`, `"deuteranopia"`, `"tritanopia"`, or
#'   `"achromatopsia"`. Use it to preview how a palette reads for a
#'   colour-blind viewer (pair with [plot_lint()], which flags low contrast, and
#'   [scale_pattern()] / [pattern_hatch()], which add a redundant non-colour
#'   encoding). Simulation is raster-only: a `.svg`, `.pdf`, `.pptx` or
#'   `.html` file is written unsimulated, with a warning. An `.html` widget
#'   also ignores `text`, and `dpi` except to convert a size in pixels, with
#'   the same warning.
#' @param width,height The figure's size in `units`, replacing the plot's own
#'   for this file. `NULL` (default) keeps the plot's.
#' @param units The units of `width` and `height`: `"in"` (default), `"cm"`,
#'   `"mm"` or `"px"`.
#' @param scale Resolution multiplier (default `1`); see *Size*.
#' @param quality JPEG quality, a whole number from 1 (smallest file) to 100
#'   (best picture). The default, 90, is higher than the 75 of `ggsave()`'s
#'   JPEG devices: at 90 and above the colour is not subsampled, so thin
#'   coloured lines and small text keep their colour. Ignored, and not
#'   checked, for other formats (see [vellum::vl_render()]).
#' @return `path`, invisibly.
#' @examples
#' p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
#' f <- tempfile(fileext = ".png")
#' render_plot(p, f)
#' render_plot(p, f, dpi = 300) # denser raster, same physical size
#' render_plot(p, f, width = 12, height = 8, units = "cm")
#' render_plot(p, f, cvd = "deuteranopia") # preview for red-green colour blindness
#' render_plot(p, tempfile(fileext = ".jpg")) # for a form that asks for JPEG
#'
#' # a one-slide PowerPoint file of editable shapes
#' render_plot(p, tempfile(fileext = ".pptx"))
#' @export
render_plot <- function(
  plot,
  path,
  text = "native",
  dpi = NULL,
  cvd = "none",
  width = NULL,
  height = NULL,
  units = c("in", "cm", "mm", "px"),
  scale = 1,
  quality = 90
) {
  units <- rlang::arg_match(units)
  if (!is.null(dpi)) {
    .check_dpi(dpi)
  }
  .check_dim(scale, "scale")
  plot <- .output_plot(plot)
  ext <- tolower(tools::file_ext(path))
  # Checked here, before the plot compiles; other formats ignore it, so it
  # reaches `vl_render()` only for a JPEG.
  if (ext %in% c("jpg", "jpeg")) {
    .check_quality(quality)
  } else {
    quality <- 90
  }
  animated <- S7::S7_inherits(plot, vellum_animation) ||
    (S7::S7_inherits(plot, PlotSpec) && !is.null(plot@transition))
  # A still plot as WebP: no WebP encoder, and the advice is for a still.
  if (identical(ext, "webp") && !animated) {
    cli::cli_abort(c(
      "{.fn render_plot} cannot write {.val .webp} files.",
      x = "WebP is not supported: vellum has no WebP encoder.",
      i = "Use {.val .png} (lossless) or {.val .jpg} instead."
    ))
  }
  # Video and animated WebP: no encoder, so the same advice `anim_save()`
  # gives, whatever the plot.
  if (ext %in% c("mp4", "m4v", "mov", "webm", "mkv", "avi", "ogv", "webp")) {
    .anim_format_error(ext)
  }
  if (
    S7::S7_inherits(plot, PlotSpec) &&
      !is.null(plot@transition) &&
      ext %in% c("gif", "apng")
  ) {
    # The frames are drawn at the plot's size and resolution, so both are
    # set before it is animated.
    plot <- .size_plot(plot, width, height, units, dpi)
    plot <- S7::set_props(plot, dpi = (dpi %||% plot@dpi) * scale)
    return(anim_save(path, animate(plot)))
  }
  if (S7::S7_inherits(plot, vellum_animation)) {
    if (!is.null(width) || !is.null(height) || !is.null(dpi) || scale != 1) {
      cli::cli_abort(c(
        "{.fn render_plot} cannot resize an animation: its frames were drawn when it was animated.",
        i = "Pass the plot before {.fn animate} to {.fn render_plot} with {.arg width}, {.arg height}, {.arg dpi} or {.arg scale}, or set them on the plot and animate it again."
      ))
    }
    if (identical(ext, "html")) {
      return(.render_widget(plot, path))
    }
    return(anim_save(path, plot))
  }
  if (ext %in% c("gif", "apng")) {
    cli::cli_abort(c(
      "{.fn render_plot} writes {.val .{ext}} files for an animation.",
      i = "Add a transition (such as {.fn transition_states}) to animate the plot."
    ))
  }
  .check_sizable(plot, width, height)
  .warn_still_transition(plot)
  plot <- .size_plot(plot, width, height, units, dpi)
  if (scale != 1 && ext %in% c("pdf", "pptx", "html")) {
    cli::cli_warn(
      "{.arg scale} multiplies a raster's pixels and has no effect on a {.val .{ext}} file."
    )
  }
  if (identical(ext, "html")) {
    # The widget draws in the browser, at screen resolution and with its
    # own text, so the raster and text settings do not reach it. `dpi` only
    # converts a width or height given in pixels.
    px_size <- identical(units, "px") && (!is.null(width) || !is.null(height))
    ignored <- c(
      cvd = !identical(cvd, "none"),
      text = !identical(text, "native"),
      dpi = !is.null(dpi) && !px_size
    )
    if (any(ignored)) {
      cli::cli_warn(
        "{.fn render_plot} ignores {.arg {names(ignored)[ignored]}} for an {.val .html} file."
      )
    }
    return(.render_widget(plot, path))
  }
  # Compiling the plot and rendering it are one render: its warnings (a font
  # that is not installed) show once, on every call.
  vellum::vl_render_scope({
    scene <- vellum::as_vellum_scene(plot)
    if (!is.null(dpi)) {
      scene <- S7::set_props(scene, dpi = as.double(dpi))
    }
    vellum::vl_render(
      scene,
      path,
      text = text,
      cvd = cvd,
      scale = scale,
      quality = quality
    )
  })
}

# The object an output function (`render_plot()`, `plot_svg()`,
# `plot_data_uri()`) draws. A free() plot drawn on its own has nothing to be
# freed from, so it is drawn (and sized) as the plot it wraps, as
# `spec_to_json()` takes it. Anything vellum can compile to a scene is taken
# (a ggplot or a grid grob, converted by vellum, or a scene itself), as is
# an animation, which each caller handles. Anything else is refused here,
# before a file is opened.
.output_plot <- function(plot, call = rlang::caller_env()) {
  plot <- .free_plot(plot)
  if (S7::S7_inherits(plot, vellum_animation)) {
    return(plot)
  }
  drawable <- tryCatch(
    {
      S7::method(vellum::as_vellum_scene, object = plot)
      TRUE
    },
    error = function(e) FALSE
  )
  if (!drawable) {
    cli::cli_abort(
      c(
        "{.arg plot} must be a {.cls PlotSpec}, {.cls PlotComposition} or {.cls VTable}, not {.obj_type_friendly {plot}}.",
        i = "A ggplot, a grid grob or a vellum scene also works."
      ),
      call = call
    )
  }
  plot
}

# Only vellumplot's own objects carry a size to set (and the dpi that
# converts pixels); anything else vellum renders (a ggplot, a grid grob, a
# scene) is drawn at its own size.
.check_sizable <- function(plot, width, height, call = rlang::caller_env()) {
  if (is.null(width) && is.null(height)) {
    return(invisible())
  }
  if (
    S7::S7_inherits(plot, PlotSpec) ||
      S7::S7_inherits(plot, PlotComposition) ||
      S7::S7_inherits(plot, VTable)
  ) {
    return(invisible())
  }
  cli::cli_abort(
    c(
      "{.arg width} and {.arg height} size a {.cls PlotSpec}, {.cls PlotComposition} or {.cls VTable}, not {.obj_type_friendly {plot}}.",
      i = "Size a ggplot or a grid grob as you convert it, with {.code vellum::as_vellum(x, width, height)}, and pass the scene."
    ),
    call = call
  )
}

# `plot` with `width` and `height` (in `units`; NULL keeps the plot's own)
# set in inches. Pixels convert at `dpi`, else the plot's own resolution (a
# plot, a composition and a table each carry one).
.size_plot <- function(
  plot,
  width,
  height,
  units,
  dpi,
  call = rlang::caller_env()
) {
  if (is.null(width) && is.null(height)) {
    return(plot)
  }
  per_inch <- switch(
    units,
    `in` = 1,
    cm = 2.54,
    mm = 25.4,
    px = dpi %||% plot@dpi
  )
  if (!is.null(width)) {
    .check_dim(width, "width", call = call)
    plot <- S7::set_props(plot, width = as.double(width) / per_inch)
  }
  if (!is.null(height)) {
    .check_dim(height, "height", call = call)
    plot <- S7::set_props(plot, height = as.double(height) / per_inch)
  }
  plot
}

# Write `plot` as vellumwidget's widget to the HTML file `path`: one
# self-contained file when pandoc can inline the JavaScript, else the page and
# its `_files` folder.
.render_widget <- function(plot, path) {
  if (!.has_vellumwidget()) {
    cli::cli_abort(c(
      "Writing an {.val .html} file needs the {.pkg vellumwidget} package.",
      i = "Install it with {.code install.packages(\"vellumwidget\", repos = c(\"https://schochastics.r-universe.dev\", getOption(\"repos\")))}."
    ))
  }
  w <- vellumwidget::as_widget(plot)
  selfcontained <- .pandoc_available()
  if (!selfcontained) {
    cli::cli_inform(c(
      "Pandoc is not available, so the widget's JavaScript is written to a {.file _files} folder next to {.file {basename(path)}}.",
      i = "Keep the two together, or install pandoc for a single self-contained file."
    ))
  }
  # `saveWidget()` removes its `_files` folder relative to the working
  # directory, so it writes from the file's own.
  dir <- dirname(path)
  if (!dir.exists(dir)) {
    cli::cli_abort("Directory {.path {dir}} does not exist.")
  }
  old <- setwd(dir)
  on.exit(setwd(old), add = TRUE)
  htmlwidgets::saveWidget(w, basename(path), selfcontained = selfcontained)
  invisible(path)
}

.has_vellumwidget <- function() {
  requireNamespace("vellumwidget", quietly = TRUE)
}

.pandoc_available <- function() {
  requireNamespace("rmarkdown", quietly = TRUE) &&
    isTRUE(rmarkdown::pandoc_available())
}
