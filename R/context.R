#' @include classes.R
NULL

#' Draw contexts: the state of one compile and of one plot draw
#'
#' Everything a compile accumulates, and everything a plot draw tells the mark
#' emitters and guide drawers, lives in a context object owned by the call
#' that made it. Nothing outlives the call: a context is created at a compile
#' entry point or a plot boundary and dropped when that call returns, error or
#' not. (One package-global environment saved and restored around nested
#' draws would leak any field a nested draw missed into its parent.)
#'
#' **The compile context** (`.compile_ctx()`, class `vellumplot_compile_ctx`)
#' is created by each compile entry point: `.compile_plot()` (also once per
#' animation keyframe), `.compile_composition()` and `.compile_vtable()`. A
#' nested compile (a plot compiled inside a mark while another compile runs)
#' makes its own, so it can neither wipe nor add to the outer one. It is a
#' list of groups, each an environment only the functions below write:
#'
#' * `provenance`: the provenance table and the grob counter (`entries`,
#'   `seq`, R/provenance.R), and `element_keys`: whether every unkeyed mark
#'   grob takes stand-in keys, so `vl_scene_model()` lists its elements for
#'   [provenance_join()].
#' * `text`: the text-metric memo (`memo`) and the hyphenated-label
#'   cache (`hyphen`). The keyframe compiles of one `animate()` call share
#'   one memo.
#' * `lint`: each plot draw's trained-scale summary with its scope (`cells`)
#'   and the key counts of each collected legend (`legends`), which a
#'   composition or table leaves on its scene for the grammar lint rules
#'   (`.lint_cells()`).
#' * `glyphs`: the node glyphs under repelled node labels, read by
#'   the repel pass after the compile (`.repel_scene()`).
#' * `builds`: the plot builds made so far (`.plan_build()`), by scope, so a
#'   composition cell measured in several passes is built once
#'   (`.ctx_build()`).
#' * `fits`: the panel lengths the date-break fit laid out so far
#'   (`.axis_fit_panel_mm()`), by the terms the layout reads
#'   (`.ctx_fit_panel()`). The compiles of one `as_vellum_scene()` or
#'   `animate()` call share it: the probes that place an auto legend and
#'   the scale training of the states and their keyframes.
#' * `overrun`: the rows the draws dropped, collected into one warning
#'   (`.ctx_overrun()`), or NULL when each plot warns on its own.
#' * `anim`: the animation context (`.anim_ctx()`), or NULL outside
#'   `animate()`. It is shared by every keyframe compile of one `animate()`
#'   call, which owns it: its frame-variable bands, its group sizes
#'   per state, its templated labels and the keyframe being
#'   compiled.
#'
#' **The plot context** (`.plot_ctx()`, class `vellumplot_plot_ctx`) belongs
#' to one compile context, created for each plot draw: a single plot, a
#' composition cell (aligned or not), an inset, a table sparkline, a plot
#' drawn as a mark, and the figure level of a composition (its collected
#' legend). Nesting a plot makes a new one, so nothing is saved or restored.
#' It is an environment with an empty parent (nothing is inherited by
#' lookup) and one field per group:
#'
#' * `compile`: the compile context it belongs to (a reference, not an
#'   enclosing environment).
#' * `scope`: the plot's scope (R/scope.R), from the caller's argument.
#' * `interaction` (`.ctx_interaction()`): whether the plot is interactive,
#'   the selections its filters name, the brushed channels and each layer's
#'   condition tags.
#' * `legend` (`.ctx_legend()`): the plot-wide hand-drawn default its
#'   legend keys take (`sketch`) and whether its legend swatches are keyed
#'   for a host (`interactive`).
#' * `paint` (`.ctx_paint()`): the theme's default mark colours (`geom`),
#'   the colour the marks are drawn over (`ground`) and its base text font
#'   (`font`).
#' * `layout` (`.ctx_layout()`): the page (inches), the box the date-break
#'   fit lays the plot out on when it is not the page and the guides that
#'   fit leaves out (`fit`),
#'   the laid-out panel size
#'   (mm, once known), whether the plot has several panels (`faceted`) and
#'   its panel grid (`panel_grid`, while its panels are built).
#' * `layer` (`.ctx_layer()`): the panel and layer being drawn: what
#'   provenance records (`panel`, `id`, `layer`, `mark`, `channels`, `rows`,
#'   `source`, `kind`), the layer's element keys and metadata (`data_id`,
#'   `tooltip`, ..., `join`) and its animation series and effect-copy count
#'   (`anim_series`, `fx_seq`). It is set per layer by `.compile_marks()` and
#'   keeps the last layer's values (with no `id`) until the plot ends. The
#'   marginal layers drawn after the panels get a record of their own first
#'   (`.draw_planned()`): no keys, and a layer number past the panel
#'   layers for their sketch seed.
#' * `mark_plots`: how many plots it has drawn as marks, which numbers their
#'   scopes (`.emit_grob()`).
#' * `layer_order`: when the plan sorts the layers by `z`, each sorted
#'   layer's position in the user's spec, for provenance (`.layer_source()`);
#'   NULL when the layers keep their order.
#' * `solves`: the provisional plans solved from its build so far, with the
#'   terms each was solved on (`.ctx_solve()`).
#'
#' **How it is passed.** The compile context is an argument of the
#' compile-level drawers: `.draw_plot()`, `.plan_plot()`,
#' `.draw_composition()`, `.draw_inset_plot()`,
#' `.draw_inset(s)()` and the composition planners. The plot context is built
#' from it at the plot boundary (by `.plan_plot()`, which builds the panels in
#' it and keeps it in the plan, R/plot-plan.R) and passed to the `.dp_*`
#' drawers in `dp`.
#' The mark emitters (about 80 of them, and every helper that draws a grob
#' through `.draw()`), the guide drawers and the text measurers do not take
#' it as an argument: threading it through every emitter signature, and the
#' helpers between them, would touch several hundred calls for no gain in
#' clarity. They read the one binding `.ctx_bind()` makes at the plot and
#' compile boundaries, through `.ctx_plot()`, `.ctx_compile()` and
#' `.ctx_anim()`. `.ctx_bind()` is the only writer of that binding; each
#' caller puts the previous value back with `on.exit()`.
#'
#' The readers of the binding:
#'
#' * plot context: `.draw()`, `.elem_meta()`, `.draw_key()`,
#'   `.tag_steps_segment()`, the bivariate legend drawer, `.single_shape_row_keys()`,
#'   `.interval_series_span()`, `.default_keys()`, `.mark_panel_id()`,
#'   `.compile_marks()`, `.emit_underlay()`, `.emit_copies()`,
#'   `.emit_soft()`, `.emit_grob()`, `.inherit_sparkline_geom()`,
#'   `.mark_sketch()`, `.mark_text_el()`, `.geom_paint()`,
#'   `.geom_paint_visible()`, `.repel_name()`, `.chord_extent()`,
#'   `.chord_fit()`, `.venn_box_mm()`, `.emit_sunburst_labels()`,
#'   `.hier_nat2mm()`, `.emit_sf()`, `.flow_branch_ids()`,
#'   `.note_label_templates()`, `.anim_keys()`, `.axis_fit_panel_mm()`,
#'   `.build_panels()` (which binds a copy with its own font and panel
#'   grid), and `.plot_scope()` (the guide drawers' default `scope`,
#'   `.draw_strip()`, `.draw_marginals()`);
#' * compile context: `.provenance_record()`, `.el_text_metric()`,
#'   `.tick_label_box()`, `.hyphenate_label()`, `.overrun_report()`,
#'   `.repel_note_glyphs()`, `.repel_glyph_lookup()`;
#' * animation context: `.facet_assign()`, `.anim_keys()`,
#'   `.anim_note_row_order()`, `.emit_text()`, `.note_label_templates()`,
#'   `.draw_band()`.
#'
#' No code outside this file assigns a context field: each group has one
#' constructor, and the few fields that change during a draw have one
#' mutator each (below).
#'
#' **Package-level environments that are not draw state.** They are caches
#' of pure functions of their key, so a value cached in one compile is right
#' in any other: `.font_cache` and `.brand_cache` (R/brand.R: resolved fonts
#' and brands), `.pal_cache` (R/compile-train.R: palettes by name),
#' `.theme_cache` (R/theme-tree.R: the default theme and resolved themes),
#' `.coord_default` (R/coord.R: the default cartesian coord). The
#' environments made inside a function (`new.env()` in R/brand.R,
#' R/theme.R, R/theme-tree.R, R/compile-layout.R, R/compile-marks-spatial.R,
#' R/spec-vegalite.R, R/scope.R) are local to that call.
#' @name vellumplot-context
#' @keywords internal
#' @noRd
NULL

# --- the binding -------------------------------------------------------------

# The context the emitters read: a plot context, a compile context (at the
# compile level, outside any plot), or NULL outside a compile.
.ctx_binding <- new.env(parent = emptyenv())
.ctx_binding$now <- NULL

# Bind `ctx` (a plot or compile context, or NULL) and return the context it
# replaces, for the caller to put back with `on.exit(.ctx_bind(old))`.
.ctx_bind <- function(ctx) {
  old <- .ctx_binding$now
  .ctx_binding$now <- ctx
  invisible(old)
}

# The bound context, whatever it is.
.ctx_now <- function() .ctx_binding$now

.is_plot_ctx <- function(x) inherits(x, "vellumplot_plot_ctx")

# The plot context being drawn, or NULL outside a plot.
.ctx_plot <- function() {
  x <- .ctx_binding$now
  if (.is_plot_ctx(x)) x
}

# The compile context of `ctx` (a plot or compile context; the bound one by
# default), or NULL outside a compile.
.ctx_compile <- function(ctx = .ctx_binding$now) {
  if (.is_plot_ctx(ctx)) ctx$compile else ctx
}

# The animation context of the bound compile, or NULL outside `animate()`.
.ctx_anim <- function() .ctx_compile()$anim

# --- the compile context -----------------------------------------------------

# A compile's context (see above). `anim` is the animation context of the
# `animate()` call compiling this keyframe; `overrun` a collector of dropped
# rows (`.ctx_overrun()`), shared when one warning covers several compiles;
# `memo = FALSE` opens no text-metric memo (an animation's scale training,
# which is not a compile); an environment is a memo opened by the caller,
# which `animate()` shares between the keyframe compiles of one call
# (`.ctx_text()`). `fits` is the date-break fit's cache, shared with the
# compiles that lay out the same plot (`.ctx_fit_panel()`).
.compile_ctx <- function(
  anim = NULL,
  overrun = NULL,
  memo = TRUE,
  element_keys = FALSE,
  fits = new.env(parent = emptyenv())
) {
  structure(
    list(
      provenance = .ctx_provenance(element_keys),
      text = .ctx_text(memo),
      lint = .ctx_lint(),
      glyphs = new.env(parent = emptyenv()),
      builds = new.env(parent = emptyenv()),
      fits = fits,
      overrun = overrun,
      anim = anim
    ),
    class = "vellumplot_compile_ctx"
  )
}

# The build (`.plan_build()`) of plot `spec` in `scope` for box `page` (and
# date-break fit terms `fit`) made
# earlier in the compile whose build cache is `cache`, or NULL. Builds are
# filed under the scope's path; one path can hold builds of different plots,
# or of one plot for different boxes (its date breaks are fitted to the box),
# told apart by the plot and the box. `identical()` returns at once for the
# same object, which every pass passes.
.ctx_build <- function(cache, spec, scope, page, fit = NULL) {
  key <- paste0("/", paste(scope$path, collapse = "/"))
  for (e in cache[[key]]) {
    if (
      identical(e$page, page) &&
        identical(e$fit, fit) &&
        identical(e$scope, scope) &&
        identical(e$spec, spec)
    ) {
      return(e$build)
    }
  }
  NULL
}

# File `build`, of plot `spec` in `scope` for box `page` and fit box
# fit terms `fit`, in build cache `cache`.
.ctx_set_build <- function(cache, spec, scope, page, build, fit = NULL) {
  key <- paste0("/", paste(scope$path, collapse = "/"))
  cache[[key]] <- c(
    cache[[key]],
    list(list(
      spec = spec,
      scope = scope,
      page = page,
      fit = fit,
      build = build
    ))
  )
  invisible()
}

# The provisional plan (`.plan_solve()`) solved on terms `args` from the
# build whose plot context is `pctx`, or NULL.
.ctx_solve <- function(pctx, args) {
  for (e in pctx$solves) {
    if (identical(e$args, args)) {
      return(e$plan)
    }
  }
  NULL
}

# File provisional plan `plan`, solved on terms `args`, in plot context
# `pctx`.
.ctx_set_solve <- function(pctx, args, plan) {
  pctx$solves <- c(pctx$solves, list(list(args = args, plan = plan)))
  invisible()
}

.ctx_provenance <- function(element_keys = FALSE) {
  e <- new.env(parent = emptyenv())
  e$entries <- new.env(parent = emptyenv())
  e$n <- 0L
  e$seq <- 0L
  e$element_keys <- isTRUE(element_keys)
  e
}

# A compile's text group. `memo` is TRUE for a fresh text-metric memo, FALSE
# for none, or a memo to use. The keyframes of one `animate()` call share
# one: they draw one plot in one theme, and no font can be registered
# between them, so a label measured in one keyframe measures the same in the
# next.
.ctx_text <- function(memo = TRUE) {
  e <- new.env(parent = emptyenv())
  e$memo <- if (is.environment(memo)) {
    memo
  } else if (isTRUE(memo)) {
    new.env(parent = emptyenv())
  }
  e$hyphen <- NULL
  e
}

.ctx_lint <- function() {
  e <- new.env(parent = emptyenv())
  e$cells <- list()
  e$legends <- list()
  e
}

# A collector of the rows a compile's draws drop, for one warning at its end
# (`.overrun_flush()`), and of the date intervals whose breaks it thinned
# (`.note_time_cap()`).
.ctx_overrun <- function() {
  e <- new.env(parent = emptyenv())
  e$dropped <- character()
  e$still <- FALSE
  e$where <- character()
  e$caps <- list()
  e
}

# The next grob number of the compile, counted.
.ctx_next_seq <- function(cc) {
  cc$provenance$seq <- cc$provenance$seq + 1L
  cc$provenance$seq
}

# Add one provenance entry to the compile's table.
.ctx_add_provenance <- function(cc, entry) {
  # Each entry is bound in an environment under its number: growing a list
  # held in the context copies every entry so far for each grob, which adds
  # up over thousands of grobs.
  pv <- cc$provenance
  pv$n <- pv$n + 1L
  assign(as.character(pv$n), entry, envir = pv$entries)
  invisible()
}

# The compile's provenance table so far, in the order the grobs were drawn.
.ctx_provenance_table <- function(cc) {
  pv <- cc$provenance
  if (is.null(pv) || !pv$n) {
    return(list())
  }
  unname(mget(as.character(seq_len(pv$n)), envir = pv$entries))
}

# The compile's text-metric memo, or NULL (no compile, or none opened).
.ctx_memo <- function(cc = .ctx_compile()) cc$text$memo

# The compile's hyphenated-label cache, made on first use; outside a compile
# a throwaway one, so nothing is kept.
.ctx_hyphen_cache <- function(cc = .ctx_compile()) {
  if (is.null(cc)) {
    return(new.env(parent = emptyenv()))
  }
  if (is.null(cc$text$hyphen)) {
    cc$text$hyphen <- new.env(parent = emptyenv())
  }
  cc$text$hyphen
}

# Record one plot draw's trained-scale summary, with the plot's scope.
.ctx_add_lint <- function(cc, scope, scales) {
  if (!is.null(cc)) {
    cc$lint$cells <- c(
      cc$lint$cells,
      list(list(scope = scope, scales = scales))
    )
  }
  invisible()
}

# Note a composition's collected legend for the grammar lint rules: its
# viewport `name` and the number of keys of each of its keyed `guides`.
.ctx_add_lint_legend <- function(cc, name, guides) {
  if (!is.null(cc)) {
    keys <- vapply(guides, .lint_guide_keys, integer(1))
    cc$lint$legends <- c(
      cc$lint$legends,
      list(list(name = name, keys = keys[keys > 0L]))
    )
  }
  invisible()
}

# Note the glyph record of the repel label `name` (`.repel_note_glyphs()`).
.ctx_note_glyph <- function(cc, name, value) {
  if (!is.null(cc)) {
    assign(name, value, envir = cc$glyphs)
  }
  invisible()
}

# The glyph record of the repel label `name`, or NULL.
.ctx_glyph <- function(cc, name) cc$glyphs[[name]]

# Add dropped tracks to the compile's collector, with where they were
# dropped (`where`, "<box>:<dir>", `.warn_overrun_drops()`); FALSE when it
# has none (the caller warns now).
.ctx_add_overrun <- function(cc, dropped, still, where = "plot:row") {
  coll <- cc$overrun
  if (is.null(coll)) {
    return(FALSE)
  }
  coll$dropped <- c(coll$dropped, dropped)
  coll$still <- isTRUE(coll$still) || still
  coll$where <- union(coll$where, where)
  TRUE
}

# --- the animation context ---------------------------------------------------

# The state one `animate()` call shares with its keyframe compiles (see
# above): `identity` keys every mark by its data identity;
# `facet_datas` lays a faceted animation's panels out from the whole data;
# `bands` records how each frame-variable title band was drawn, by
# slot; `counts` and `labels` collect group sizes per state
# and templated data labels; `env` is where frame variables are
# evaluated. The keyframe being compiled is set by `.ctx_anim_keyframe()`.
.anim_ctx <- function(
  identity = FALSE,
  facet_datas = NULL,
  bands = NULL,
  counts = NULL,
  labels = NULL,
  env = NULL
) {
  e <- new.env(parent = emptyenv())
  e$identity <- identity
  e$facet_datas <- facet_datas
  e$bands <- bands
  e$counts <- counts
  e$labels <- labels
  e$env <- env
  e$state <- NULL
  e$k <- NULL
  e$kvars <- NULL
  e$pooling <- FALSE
  class(e) <- "vellumplot_anim_ctx"
  e
}

# Whether the builds under way only pool the states' layers for the frozen
# scales (`pooling`), whose axes are not drawn: their date breaks are not
# fitted (`.axis_label_fit()`).
.ctx_anim_pooling <- function(actx, pooling) {
  actx$pooling <- pooling
  invisible()
}

# The keyframe about to be compiled: its state's label (`state`), index
# (`k`) and frame variables (`kvars`).
.ctx_anim_keyframe <- function(actx, state = NULL, k = NULL, kvars = NULL) {
  actx$state <- state
  actx$k <- k
  actx$kvars <- kvars
  invisible()
}

# Record how a frame-variable title band was drawn (`.draw_band()`).
.ctx_anim_band <- function(actx, slot, value) {
  actx$bands[[slot]] <- value
  invisible()
}

# Replace the group sizes per state (`.anim_note_row_order()`).
.ctx_anim_counts <- function(actx, counts) {
  actx$counts <- counts
  invisible()
}

# Replace the templated-label record (`.note_label_templates()`).
.ctx_anim_labels <- function(actx, labels) {
  actx$labels <- labels
  invisible()
}

# --- the plot context --------------------------------------------------------

# Is `page` a box (inches, w / h) of known, positive size?
.known_page <- function(page) {
  length(page) == 2L && all(is.finite(page)) && all(page > 0)
}

# A plot draw's context (see above), belonging to the compile context of
# `ctx` (a compile context, or a plot context whose compile it shares): an
# empty-parent environment whose `compile` field points at it. `spec` is the plot being drawn
# (its interaction and page; NULL for a composition's figure level or the
# repel leaders), `theme` the theme whose paint the marks and legend keys
# take (the plot's own by default) and `scope` its scope. `page` is the box
# (inches, w / h) the plot is drawn into when it is not its own page (a
# composition cell, an inset, a sparkline); its page is the plot's own size
# otherwise. `fit` holds the terms its date-break fit lays it out on when
# they are not its own (`.fit_page()`): the box (`page`, inches) and the
# keys of the guides its composition collects from it (`collected`), which
# take no room beside its panels, and the mm (w / h) every panel length
# the fit lays out on that box is taken longer by (`shift`, none when
# NULL: a composition refitting a cell to a box it measured the first one
# against, `.comp_fit_terms()`). Its panel size is set once the plan knows
# it (`.ctx_set_panel_mm()`). `fit_read` records whether the build's
# date-break fit read the box (`.axis_fit_panel_mm()`), so a composition
# builds again only the cells whose breaks were fitted.
.plot_ctx <- function(
  ctx,
  spec = NULL,
  scope = .scope_root(),
  theme = if (!is.null(spec)) .theme_of(spec),
  page = NULL,
  legend_interactive = NULL,
  fit = NULL
) {
  is_plot <- S7::S7_inherits(spec, PlotSpec)
  if (is_plot && !.known_page(page)) {
    page <- c(spec@width, spec@height)
  }
  e <- new.env(parent = emptyenv())
  e$compile <- .ctx_compile(ctx)
  e$scope <- scope
  e$interaction <- .ctx_interaction(spec, scope)
  e$legend <- .ctx_legend(spec, legend_interactive)
  e$paint <- .ctx_paint(theme)
  e$layout <- .ctx_layout(
    page = if (is_plot) c(w = page[[1]], h = page[[2]]),
    fit = if (is_plot) {
      list(
        page = if (.known_page(fit$page)) {
          c(w = fit$page[[1]], h = fit$page[[2]])
        },
        collected = fit$collected,
        shift = fit$shift
      )
    }
  )
  e$fit_read <- new.env(parent = emptyenv())
  e$layer <- .ctx_layer()
  e$mark_plots <- 0L
  e$layer_order <- NULL
  e$solves <- list()
  class(e) <- "vellumplot_plot_ctx"
  e
}

# A copy of the bound context for building a plot's panels
# (`.build_panels()`): the same compile, its font replaced by `font`,
# and its layout ready for the panel grid. Outside a plot, a bare one.
.ctx_for_build <- function(now, font) {
  if (.is_plot_ctx(now)) {
    e <- new.env(parent = emptyenv())
    for (nm in ls(now, all.names = TRUE)) {
      assign(nm, get(nm, envir = now), envir = e)
    }
    class(e) <- class(now)
  } else {
    e <- .plot_ctx(now)
  }
  e$paint$font <- font
  e
}

# The interaction group: `interactive` (a plot declaring any selection,
# filter or bind keys its marks so a host can address them), `filters` (the
# selection names whose filter_by() targets this view, emitted as
# per-element `filt` tags so a host scopes the hide to this view), the
# position channels interval selections brush (`interval_aes`), and each
# layer's condition tags (`cond_tags`, `.condition_tags()`: two layers
# conditioning one aesthetic on one selection stay apart, and so do two
# composition cells, by the scope's unit). `source_keys`: the plot asks for
# click-to-source (`inspect_source()`) and declares no other interactivity,
# so its marks take keys only so a host can tell which element was clicked
# (`.spec_source_keyed()`); they stay out of hover and selection. For anything
# but a plot (a composition's figure level), not interactive.
.ctx_interaction <- function(spec = NULL, scope = .scope_root()) {
  if (!S7::S7_inherits(spec, PlotSpec)) {
    return(list(
      interactive = FALSE,
      source_keys = FALSE,
      filters = NULL,
      interval_aes = NULL,
      cond_tags = NULL
    ))
  }
  filt_names <- vapply(spec@filters, function(f) f@selection, character(1))
  list(
    interactive = length(spec@selections) > 0L ||
      length(filt_names) > 0L ||
      length(spec@binds) > 0L,
    source_keys = .spec_source_keyed(spec),
    filters = if (length(filt_names)) unique(filt_names) else NULL,
    interval_aes = .interval_encodings(spec@selections),
    cond_tags = .condition_tags(spec@layers, .scope_unit(scope), scope$shared)
  )
}

# The legend group of `spec`: the plot-wide hand-drawn default
# (`theme_sketch()`) its legend keys take, so they match a hand-drawn plot
# (`sketch`, NULL for none), and whether its discrete legend swatches are
# tagged (a keyed, hoverable element per series) so a host can highlight or
# select a whole series from the legend (`interactive`, any layer declaring
# interactivity, `.spec_interactive()`). A composition's figure level, which
# has no spec, gives `interactive` itself: whether any of its cells is.
.ctx_legend <- function(spec = NULL, interactive = NULL) {
  is_plot <- S7::S7_inherits(spec, PlotSpec)
  list(
    sketch = if (is_plot) .theme_sketch_default(spec),
    interactive = interactive %||% (is_plot && .spec_interactive(spec))
  )
}

# The paint group of `theme` (`.geom_paint()`, R/theme-tree.R): its default
# mark colours (`geom`), the colour its marks are drawn over (`ground`) and
# its base text font (`font`). All NULL without a theme.
.ctx_paint <- function(theme = NULL) {
  if (is.null(theme)) {
    return(list(geom = NULL, ground = NULL, font = NULL))
  }
  list(
    geom = .theme_geom(theme),
    ground = .theme_ground(theme),
    font = .text_font_of(theme)
  )
}

# The layout group: the page (inches, w / h) for emitters that compare text
# extent to a native span (sunburst labels, a chord's guessed extent); the
# terms the date-break fit lays the plot out on (`fit`, `.fit_page()`):
# the box (`page`, inches, w / h) when it is not the page (a composition
# cell's box less the figure's title bands and collected legend; the page
# keeps the cell's whole share) and the keys of the guides a composition
# collects from it (`collected`);
# the laid-out panel size (mm, w / h), set by the drawer once the layout is
# known (`.lay_panel_mm()`); whether the plot draws several panels
# (`faceted`, `.default_keys()`); the panel grid and the facet layout while
# its panels are built (`panel_grid`, `facet`, `.axis_fit_panel_mm()`); and
# the room (mm) beside an
# aspect-locked lone panel inside its track (`panel_room`, l / r / b / t,
# `.lay_panel_room()`), into which polar angle labels may reach.
.ctx_layout <- function(
  page = NULL,
  fit = NULL,
  panel_mm = NULL,
  faceted = NULL,
  panel_grid = NULL,
  panel_room = NULL,
  facet = NULL
) {
  list(
    page = page,
    fit = fit,
    panel_mm = panel_mm,
    faceted = faceted,
    panel_grid = panel_grid,
    panel_room = panel_room,
    facet = facet
  )
}

# The layer group: the panel and layer being drawn (see above). `panel` is
# the panel key ("panel-r-c", "cell-<k>" or NA). For provenance: `id` (the
# layer's grob id stem, NULL outside a layer), `layer`, `mark`, `channels`,
# `rows` (the default row refinement), `source` and `kind` ("mark" or
# "effect"). Element keys and metadata (`.draw()`, `.elem_meta()`):
# `data_id`, `tooltip`, `hover_group`, `hover_color`, `selected_color`,
# `href`, `legend`, `filter_value`, `conditions`, `edge_source`, `edge_target`,
# `flow_prefix`, `flow_tooltip`, `interval_values`, `join`. Animation:
# `anim_series` (a series' key in a keyframe), and `fx_seq` (the effect copy
# being drawn). The record stays set after the last layer (only `id`
# is cleared); the marginal layers drawn after the panels are given an empty
# record of their own, so they take no key or sketch seed of the
# last panel layer.
.ctx_layer <- function(
  panel = NA_character_,
  id = NULL,
  layer = NULL,
  mark = NULL,
  channels = NULL,
  rows = NULL,
  source = NULL,
  kind = "mark",
  data_id = NULL,
  source_keys = FALSE,
  tooltip = NULL,
  hover_group = NULL,
  hover_color = NULL,
  selected_color = NULL,
  href = NULL,
  legend = NULL,
  filter_value = NULL,
  conditions = NULL,
  edge_source = NULL,
  edge_target = NULL,
  flow_prefix = NULL,
  flow_tooltip = NULL,
  interval_values = NULL,
  join = NULL,
  anim_series = NULL,
  fx_seq = NULL
) {
  list(
    panel = panel,
    id = id,
    layer = layer,
    mark = mark,
    channels = channels,
    rows = rows,
    source = source,
    kind = kind,
    data_id = data_id,
    source_keys = source_keys,
    tooltip = tooltip,
    hover_group = hover_group,
    hover_color = hover_color,
    selected_color = selected_color,
    href = href,
    legend = legend,
    filter_value = filter_value,
    conditions = conditions,
    edge_source = edge_source,
    edge_target = edge_target,
    flow_prefix = flow_prefix,
    flow_tooltip = flow_tooltip,
    interval_values = interval_values,
    join = join,
    anim_series = anim_series,
    fx_seq = fx_seq
  )
}

# --- plot context mutators ---------------------------------------------------
# The fields that change while a plot draws, one mutator each.

# `list` with `field` set to `value` (NULL kept as a value).
.ctx_put <- function(x, field, value) {
  x[field] <- list(value)
  x
}

# The user's spec position of each layer, once the plan sorts the layers by
# `z` (`.plan_plot()`).
.ctx_set_layer_order <- function(ctx, order) {
  ctx$layer_order <- order
  invisible()
}

# The panel size, once the layout is known (`.plan_plot()`).
.ctx_set_panel_mm <- function(ctx, panel_mm) {
  ctx$layout <- .ctx_put(ctx$layout, "panel_mm", panel_mm)
  invisible()
}

# The room beside a lone aspect-locked panel (`.lay_panel_room()`).
.ctx_set_panel_room <- function(ctx, room) {
  ctx$layout <- .ctx_put(ctx$layout, "panel_room", room)
  invisible()
}

# Whether the plot draws several panels (`.dp_draw_panels()`); returns the
# previous value, for the caller to put back.
.ctx_set_faceted <- function(ctx, faceted) {
  old <- ctx$layout$faceted
  ctx$layout <- .ctx_put(ctx$layout, "faceted", faceted)
  invisible(old)
}

# The panel grid of the panels being built (`.build_panels()`), and their
# facet layout (`.facet_assign()`), which the date-break fit lays out
# (`.axis_fit_panel_mm()`).
.ctx_set_panel_grid <- function(ctx, grid, facet = NULL) {
  ctx$layout <- .ctx_put(ctx$layout, "panel_grid", grid)
  ctx$layout <- .ctx_put(ctx$layout, "facet", facet)
  invisible()
}

# The panel length (mm) the date-break fit found for `key` earlier in the
# compile whose context is `cc`, or in a compile sharing its cache
# (`.axis_fit_panel_mm()`), or NULL. The key holds every input the layout
# reads (`.fit_layout_key()`), so a free scale's panels, the identical
# cells of a composition, the builds of one cell on the same terms, an auto
# legend's probes and an animation's states lay the panel out once.
.ctx_fit_panel <- function(cc, key) {
  for (e in cc$fits$entries) {
    if (identical(e$key, key)) {
      return(e$mm)
    }
  }
  NULL
}

.ctx_set_fit_panel <- function(cc, key, mm) {
  cc$fits$entries <- c(cc$fits$entries, list(list(key = key, mm = mm)))
  invisible()
}

# The panel the next layers draw in (`.compile_marks()`).
.ctx_set_panel <- function(ctx, panel) {
  ctx$layer <- .ctx_put(ctx$layer, "panel", panel)
  invisible()
}

# The layer about to be drawn (`.compile_marks()`): `layer` is its
# `.ctx_layer()` record; the panel stays.
.ctx_set_layer <- function(ctx, layer) {
  layer$panel <- ctx$layer$panel
  ctx$layer <- layer
  invisible()
}

# The layer is done: what draws next is not part of it (no provenance id).
.ctx_end_layer <- function(ctx) {
  ctx$layer <- .ctx_put(ctx$layer, "id", NULL)
  invisible()
}

# Draw the layer's effect underlays (`.emit_underlay()`): its grobs are
# "effect"s until the returned kind is put back with `.ctx_set_kind()`.
.ctx_set_kind <- function(ctx, kind) {
  old <- ctx$layer$kind
  ctx$layer <- .ctx_put(ctx$layer, "kind", kind)
  invisible(old)
}

# The next effect copy of the layer.
.ctx_next_effect_copy <- function(ctx) {
  ctx$layer <- .ctx_put(ctx$layer, "fx_seq", (ctx$layer$fx_seq %||% 0L) + 1L)
  invisible()
}

# The number of the next plot drawn as a mark in this plot.
.ctx_next_mark_plot <- function(ctx) {
  ctx$mark_plots <- ctx$mark_plots + 1L
  ctx$mark_plots
}
