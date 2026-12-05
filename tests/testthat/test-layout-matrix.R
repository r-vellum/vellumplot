# Layout safety net (R-15): a pairwise combination matrix over the layout and
# composition features, snapshotting each case twice.
#
# * Structure: the named-viewport tree with the grob ids each viewport holds,
#   the pannable panels, the text of every viewport but the tick labels, the
#   element-key prefixes, the widget's `scene_model()` metadata (panel cells,
#   axis scales, per-prefix meta counts), the lint scales, and any warning or
#   error. See helper-layout-matrix.R. None of it depends on font metrics.
#   Which rows an overrun drops does, so the cases on a short, mid or narrow
#   page keep one snapshot per system: `_snaps/darwin/` from a local macOS
#   run and `_snaps/ci-linux/` from the ubuntu CI runner. They skip on any
#   other machine (a local Linux box has other fonts than the runner). When
#   the runner's fonts change, take the new `ci-linux` file from the CI run's
#   `testthat-snapshots` artifact.
# * Ink (local macOS only): an md5 per case of the whole SVG. Every position
#   downstream of a text measurement depends on the system fonts.
#
# The layout refactor (R-16 to R-20) must leave both snapshots unchanged,
# except for the cases a stage's absorbed board items fix. A diff here is a
# regression to explain, not a snapshot to accept. Cases whose current output
# is known to be wrong keep that output; `lm_known()` names the board item.
# tools/layout-mutations.R checks that typical refactor slips fail here.
#
# Combinations the package rejects are recorded as expected errors (the
# message is in the structure snapshot). The pairwise design leaves out the
# ones that are rejected or meaningless (see `lm_valid()`) so that every
# other pair is really drawn, and `lm_extra` adds the rejections back as
# single cases, with a few targeted cases the pairs do not guarantee.

skip_on_cran()

lm_factors <- list(
  container = c(
    "single",
    "hconcat",
    "vconcat",
    "fallback",
    "indep",
    "nested",
    "vtable",
    "as_mark"
  ),
  facet = c("none", "wrap", "grid"),
  legend = c("none", "right", "bottom", "inside", "collect", "nested_collect"),
  sec = c("none", "x", "y", "both"),
  coord = c("cartesian", "flip", "polar", "fixed", "sf"),
  marginal = c("none", "density"),
  inset = c("none", "panel", "plot"),
  xlab = c("short", "long"),
  page = c("normal", "mid", "short", "narrow"),
  titles = c("none", "titles", "tags"),
  interact = c("none", "keys", "selection", "tooltip"),
  anim = c("none", "states")
)

# hconcat and vconcat are kept on the shared (aligned) grid; "fallback" is an
# hconcat with a faceted second cell (two panel rows), which the aligned
# layout refuses unless the first cell has as many panel rows (R-19:
# `lm_fallback_aligns()`).
lm_comps <- c("hconcat", "vconcat", "fallback", "indep", "nested")
# containers only extra cases use
lm_extra_comps <- c(
  "inset_cell2",
  "vtable_in_comp",
  "mark_in_cell",
  "inset_shared_cond",
  "nested_compile",
  "facet_mismatch",
  "legend_columns",
  "legend_columns_indep",
  "weighted_rows",
  "thin_neighbour",
  "rotated_labels",
  "legend_rows",
  "legend_rows_indep"
)

# The level a vtable case takes for each factor (it varies only by page).
lm_default <- list(
  facet = 1L,
  legend = 2L,
  sec = 1L,
  coord = 1L,
  marginal = 1L,
  inset = 1L,
  xlab = 1L,
  titles = 1L,
  interact = 1L,
  anim = 1L
)

# Constraints on the pairwise design: TRUE unless an assigned pair of levels
# is meaningless or rejected (rejections come back through `lm_extra`).
lm_valid <- function(case) {
  is <- function(f, lv) !is.null(case[[f]]) && case[[f]] %in% lv
  isnt <- function(f, lv) !is.null(case[[f]]) && !case[[f]] %in% lv
  # collecting legends needs a composition; nested collect a nested one
  if (
    is("legend", c("collect", "nested_collect")) && isnt("container", lm_comps)
  ) {
    return(FALSE)
  }
  if (is("legend", "nested_collect") && isnt("container", "nested")) {
    return(FALSE)
  }
  # hconcat and vconcat stay aligned: no cell the shared grid refuses
  if (
    is("container", c("hconcat", "vconcat")) &&
      (isnt("facet", "none") ||
        isnt("coord", c("cartesian", "flip")) ||
        isnt("inset", "none"))
  ) {
    return(FALSE)
  }
  # only a single plot animates
  if (is("anim", "states") && isnt("container", "single")) {
    return(FALSE)
  }
  # a plot drawn as a mark, or animated, is a PlotSpec; an inset is a
  # composition
  if (is("container", "as_mark") && isnt("inset", "none")) {
    return(FALSE)
  }
  if (is("anim", "states") && isnt("inset", "none")) {
    return(FALSE)
  }
  # secondary axes are rejected under flip and polar
  if (isnt("sec", "none") && is("coord", c("flip", "polar"))) {
    return(FALSE)
  }
  # marginals need one Cartesian panel and no secondary axis
  if (
    is("marginal", "density") &&
      (isnt("facet", "none") ||
        isnt("coord", "cartesian") ||
        isnt("sec", "none"))
  ) {
    return(FALSE)
  }
  # a vtable cannot join a composition and has none of the plot factors: it
  # only varies by page
  if (is("container", "vtable")) {
    for (f in setdiff(names(lm_factors), c("container", "page"))) {
      if (
        !is.null(case[[f]]) && case[[f]] != lm_factors[[f]][[lm_default[[f]]]]
      ) {
        return(FALSE)
      }
    }
  }
  TRUE
}

lm_cases <- lm_pairwise(lm_factors, lm_valid)

lm_base <- list(
  container = "single",
  facet = "none",
  legend = "right",
  sec = "none",
  coord = "cartesian",
  marginal = "none",
  inset = "none",
  xlab = "short",
  page = "normal",
  titles = "none",
  interact = "none",
  anim = "none"
)
lm_extra <- lapply(
  list(
    # rejected combinations, so their messages are pinned
    list(container = "vtable_in_comp"),
    list(container = "hconcat", anim = "states"),
    list(inset = "panel", anim = "states"),
    list(container = "as_mark", inset = "panel"),
    list(sec = "x", coord = "flip"),
    list(sec = "y", coord = "polar"),
    list(marginal = "density", facet = "wrap"),
    list(marginal = "density", coord = "polar"),
    list(marginal = "density", sec = "x"),
    # pages that drop only part of the drop list, so its order shows: a
    # titled plot keeps its title; a plain one drops its x title but keeps
    # its tick labels; an independent composition drops its figure caption
    # but keeps its subtitle; aligned and fallback compositions with titles
    list(titles = "titles", page = "mid"),
    list(page = "h0.95"),
    list(container = "indep", titles = "titles", page = "h1.15"),
    list(container = "hconcat", titles = "titles", page = "mid"),
    list(
      container = "fallback",
      titles = "titles",
      page = "mid",
      legend = "bottom"
    ),
    # the x-label wrap cap binds: a tall page, narrow cells, very long labels
    list(container = "hconcat", xlab = "xlong", page = "tall"),
    list(xlab = "xlong", page = "tall", facet = "wrap"),
    # NEW-2: a nested composition of aligned cells with secondary x axes and
    # long labels
    list(container = "nested", sec = "x", xlab = "long"),
    # a collected legend the composition's own theme puts at the bottom, on
    # the aligned grid and in the independent layout
    list(container = "hconcat", legend = "collect_bottom"),
    list(container = "indep", legend = "collect_bottom"),
    # an inset on cell 2, whose plot is keyed (inset key scope)
    list(container = "inset_cell2"),
    # R-16 scopes: a keyed plot drawn as a mark in each cell of an aligned
    # composition (its scope under its cell's, its count per cell), and an
    # inset conditioning on the selection its composition's cells condition
    # on (the shared condition tags reach the inset's scope)
    list(container = "mark_in_cell"),
    list(container = "inset_shared_cond", interact = "selection"),
    # R-17: a scale labeller of cell 2 compiles another (keyed) plot while
    # the composition compiles; the nested compile has its own context, so
    # the outer grob ids and keys do not move
    list(container = "nested_compile", interact = "keys"),
    # R-18: a map with a secondary axis is rejected (VP-259)
    list(sec = "x", coord = "sf", map_sec = "kept"),
    # R-18: a lone plot that keeps its title, subtitle and caption bands
    # (the pairwise cases with titles squeeze them away or are compositions)
    list(titles = "titles"),
    # R-18: the pairs only the pairwise cases above that pair a secondary
    # axis with coord_sf() covered, which now draw the map without one
    # (VP-259, `lm_sec()`)
    list(sec = "x", anim = "states"),
    list(sec = "y", facet = "wrap"),
    list(sec = "y", container = "fallback"),
    list(sec = "y", container = "indep"),
    list(sec = "y", legend = "none"),
    list(sec = "y", inset = "panel"),
    list(sec = "both", container = "as_mark"),
    # R-19 (b): a composition that falls back only because its cells' panel
    # counts differ (a two-column facet over a one-panel plot in a column)
    list(container = "facet_mismatch", facet = "wrap"),
    # R-20: a collected legend of three guides that wraps into columns
    # fitting the rows it spans, between the figure's title and caption
    # (VP-265; aligned and independent); an aligned column whose rows take
    # unequal heights, on a page short enough to drop (the solve reads the
    # smallest panel); long labels kept on one line in side-by-side cells,
    # which thin inside the room beside their cell (VP-237, VP-258)
    list(container = "legend_columns", page = "h3"),
    list(container = "legend_columns_indep", page = "h3"),
    list(container = "weighted_rows", titles = "titles", page = "h2.8"),
    list(container = "thin_neighbour", page = "h2.2"),
    # sprint 126: long x labels turned 90 degrees, hanging from the ticks
    # clear of the x title (VP-281); a collected legend below the cells
    # wider than the figure, wrapped into rows (VP-283; aligned and
    # independent)
    list(container = "rotated_labels"),
    list(container = "legend_rows"),
    list(container = "legend_rows_indep")
  ),
  function(x) utils::modifyList(lm_base, x)
)

lm_case_label <- function(case) {
  paste(names(case), unlist(case), sep = "=", collapse = " ")
}

# Page sizes in inches. "mid" drops part of a plot's drop list (a titled
# plot gives up its caption and subtitle, not its title); "short" drops
# most of it. An extra case may name its own height, "h0.95".
lm_page <- function(case) {
  if (startsWith(case$page, "h")) {
    return(c(6, as.numeric(substring(case$page, 2))))
  }
  switch(
    case$page,
    normal = c(6, 4),
    mid = c(6, 1.5),
    short = c(6, 1),
    narrow = c(1.8, 4),
    tall = c(6, 8)
  )
}

lm_labels <- function(case) {
  switch(
    case$xlab,
    short = NULL,
    long = function(b) paste("a long tick label", b),
    xlong = function(b) {
      paste("an extremely long tick label that has to wrap at", b)
    }
  )
}

# Board items whose current output is known to be wrong in a case. The
# snapshot keeps today's output, and the case's snapshot names the item, so
# the stage that fixes it knows which diffs to expect. Some items show in the
# structure snapshot; the others show in the ink (an SVG hash) and in a
# rendered picture.
#
# Fixed by R-16 (the scope value, R/scope.R), whose cases' names changed:
# VP-244 (nested compositions each collecting a legend both named it
# "legend"; now "comp-<n>-legend"), VP-246 (the inset wrapper "inset-1" was
# not scoped by cell; now "cell-<k>-inset-<j>") and VP-257, found here as
# NEW-1 (a plot drawn as a mark repeated its host's viewport names and keys;
# now "mark-<m>-..." under its host). VP-242 (the old `.mark_ctx` global kept
# the last compile's state) was not visible in any one case's output.
# R-17 (the draw contexts, R/context.R) changed case 16 only: a coord_sf()
# plot drawn as a mark took its host layer's provenance id for its graticule
# labels ("layer-2-grob-g2", ...), which now carry none, as a lone plot's do.
# R-18 (the plot plan, R/plot-plan.R) fixed VP-262: the marginals of cases 42
# (an animation keyed by identity) and 45 (tooltips) took the last panel
# layer's keys, and now carry none. VP-259: the cases pairing a secondary axis
# with coord_sf() (03, 07, 16, 30, 56) now draw the map without one
# (`lm_sec()`), and case 86 pins the rejection. Cases 88-94 put back the
# secondary-axis pairs only those five cases covered. Case 87 was added for
# R-18: a lone plot that draws all three title bands (mutation R01).
# R-19 (compositions place plot plans) fixed VP-245: the marginals of the
# aligned cells of cases 43 and 44 vanished, and are now drawn into marginal
# tracks merged like any other. Case 83 (a plot drawn as a mark in each cell
# of an aligned composition) changed because the aligned cells now draw
# through the plot drawer: the plot-mark sits in the unclipped overlay a lone
# host plot gives its boundary marks ("cell-1-panel-1-1-overlay"), so its
# own panel is pannable, as under a lone host.
# R-19 (b): an inset is planned on its box (VP-238), so on the small boxes of
# the inset cases (07, 09, 11, 13, 28, 29, 31, 33, 46, 47, 82, 93 and 02) its
# own overrun handling leaves out its title (and, on the smallest, its x
# title and tick labels) and warns, where before it was laid out on its own
# 2 x 1.5 in page and squeezed into the box (case 84's inset changes in its
# ink only). A plot drawn as a mark is
# planned on its box too: cases 16, 18 and 35 (a 90 x 60 mm box, larger than
# the short or mid page the plot was planned on) keep what they dropped, and
# case 83 (a 50 x 35 mm box) leaves out its title. Case 08 now aligns: its
# first cell's facet has as many panel rows as the faceted second cell
# (`.comp_alignable()` widened), so the composition drops its figure bands
# before its cells' rows and VP-240 no longer applies. Compositions and
# tables now carry the lint scales of each cell and inset (VP-254). Case 95
# falls back only because its cells' panel counts differ.
#
# R-20 (the one layout solve, R/layout-solve.R) fixed every item still
# listed here. VP-239: a plot (a lone plot, a cell, an inset, a plot drawn
# as a mark, an aligned composition's cells) too narrow for its panels
# leaves out its secondary y axis, y-axis title, y tick labels and then its
# legends beside the panels, and one too short its legends above or below
# them after its x tick labels (the narrow and short cases with those rows,
# among them 03, 04, 05, 06, 13, 23, 24, 28, 30, 34, 44, 45, 53, 76).
# VP-240: an independent composition drops its figure bands before its
# cells' rows, as an aligned one does (74, 76). VP-237, VP-249 and NEW-2
# (VP-258): thinned labels keep inside their panel or cell, secondary axes
# thin, and long labels the layout keeps on one line thin rather than
# overprint (ink only). VP-267: the overrun warnings name the inset, plot
# drawn as a mark or sparkline that dropped rows (the inset and as_mark
# cases). VP-268: an incomplete facet_wrap column draws its axis under its
# last panel (ink only).
lm_known <- function(case) {
  character()
}

# Does the fallback container align? Its first cell, faceted (two panel rows,
# as its faceted second cell has) on a coord that does not lock the aspect,
# lines up with the second (R-19 widened `.comp_alignable()`); an inset still
# makes it fall back.
lm_fallback_aligns <- function(case) {
  case$container == "fallback" &&
    case$facet != "none" &&
    case$coord %in% c("cartesian", "flip") &&
    case$inset == "none"
}

# The secondary axes a case's plots take. A map rejects them (VP-259, R-18),
# so the pairwise cases that pair a secondary axis with coord_sf() draw the
# map without one (their snapshots say so, `lm_sec_note()`), keeping the
# other factors' pairs and the case numbers; the extra case with
# `map_sec = "kept"` pins the rejection.
lm_sec <- function(case) {
  if (identical(case$coord, "sf") && is.null(case$map_sec)) "none" else case$sec
}
lm_sec_note <- function(case) {
  if (!identical(lm_sec(case), case$sec)) {
    "note: secondary axes left out: a map rejects them (VP-259)"
  }
}

lm_data <- function() {
  d <- mtcars
  d$model <- rownames(mtcars)
  d$cyl_f <- factor(d$cyl)
  d
}

lm_sf_data <- function() {
  nc <- sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
  nc <- nc[1:24, ]
  nc$grp <- rep(c("a", "b", "c"), length.out = nrow(nc))
  nc$half <- rep(c("north", "south"), each = 12)
  nc
}

# The plot that carries the case's plot-level factors. Cell 1 (`cell =
# TRUE`) takes all of them; the other cells of a composition (`cell =
# FALSE`, with other `x`/`y` columns) take the coord, secondary axes, labels,
# legend position and interactivity, but no titles, marginals or animation,
# and facets only when `facet` asks for them (the fallback container).
lm_plot <- function(case, x = "wt", y = "mpg", cell = TRUE, facet = cell) {
  page <- lm_page(case)
  inter <- switch(
    case$interact,
    none = list(),
    keys = list(data_id = quote(model)),
    tooltip = list(tooltip = quote(model)),
    selection = list(color = quote(condition("pick", cyl_f, "grey80")))
  )
  sf <- identical(case$coord, "sf")
  if (sf) {
    nc <- lm_sf_data()
    inter <- lapply(inter, function(e) {
      if (identical(e, quote(model))) quote(NAME) else e
    })
    if (case$interact == "selection") {
      inter <- list(fill = quote(condition("pick", grp, "grey80")))
    }
    aes <- utils::modifyList(list(fill = quote(grp)), inter)
    p <- do.call(
      mark_sf,
      c(list(vplot(nc, width = page[1], height = page[2])), aes)
    )
  } else {
    aes <- utils::modifyList(
      list(x = as.name(x), y = as.name(y), color = quote(cyl_f)),
      inter
    )
    p <- do.call(
      mark_point,
      c(list(vplot(lm_data(), width = page[1], height = page[2])), aes)
    )
    # an animated line is keyed by series (single shapes carry the keys)
    if (cell && case$anim == "states") {
      p <- mark_line(p, x = !!as.name(x), y = !!as.name(y), color = cyl_f)
    }
  }
  xs <- list()
  ys <- list()
  labels <- lm_labels(case)
  if (!is.null(labels)) {
    xs$labels <- labels
  }
  sec <- lm_sec(case)
  if (sec %in% c("x", "both")) {
    # long secondary labels too, so they could thin (VP-249)
    xs$sec.axis <- sec_axis(
      ~ . * 2,
      name = "twice",
      labels = labels %||% waiver()
    )
  }
  if (sec %in% c("y", "both")) {
    ys$sec.axis <- dup_axis()
  }
  if (length(xs)) {
    p <- do.call(scale_x_continuous, c(list(p), xs))
  }
  if (length(ys)) {
    p <- do.call(scale_y_continuous, c(list(p), ys))
  }
  p <- switch(
    case$coord,
    cartesian = p,
    sf = coord_sf(p, graticule = TRUE),
    flip = coord_flip(p),
    polar = coord_polar(p),
    fixed = coord_fixed(p)
  )
  if (!isFALSE(facet)) {
    fv <- if (sf) c("grp", "half") else c("gear", "am")
    lv <- if (isTRUE(facet)) case$facet else facet
    p <- switch(
      lv,
      none = p,
      wrap = facet_wrap(p, stats::as.formula(paste0("~", fv[1]))),
      grid = facet_grid(p, stats::as.formula(paste(fv[2], "~", fv[1])))
    )
  }
  p <- switch(
    case$legend,
    none = theme(p, legend.position = "none"),
    bottom = theme(p, legend.position = "bottom"),
    inside = theme(p, legend.position = "inside"),
    p
  )
  own <- cell && case$container %in% c("single", "as_mark")
  if (own && case$titles == "titles") {
    p <- labs(
      p,
      title = "A title",
      subtitle = "A subtitle",
      caption = "A caption"
    )
  }
  if (own && case$titles == "tags") {
    p <- labs(p, tag = "A")
  }
  if (cell && case$marginal == "density") {
    p <- add_marginal(p, type = "density")
  }
  if (case$interact == "selection") {
    p <- select_point(p, "pick")
  }
  if (cell && case$anim == "states") {
    p <- if (sf) transition_states(p, grp) else transition_states(p, gear)
  }
  p
}

lm_inset_plot <- function(keyed = FALSE) {
  if (keyed) {
    return(
      vplot(lm_data(), width = 2, height = 1.5) |>
        mark_point(x = wt, y = mpg, data_id = model) |>
        labs(title = "Inset", x = "wt")
    )
  }
  vplot(mtcars, width = 2, height = 1.5) |>
    mark_histogram(x = mpg, bins = 8) |>
    labs(title = "Inset", x = "mpg")
}

lm_table <- function() {
  df <- data.frame(name = c("a", "b", "c"), mean = c(3.1, 5.4, 2.2))
  df$trend <- list(c(1, 3, 2, 5), c(2, 2, 4, 3), c(5, 4, 4, 1))
  vtable(df, spark = list(trend = "line"))
}

# Build the object a case renders: a PlotSpec, a composition, or an
# animation.
lm_build <- function(case) {
  p <- lm_plot(case)
  if (case$inset != "none") {
    p <- inset(p, lm_inset_plot(), align_to = case$inset)
  }
  obj <- lm_container(case, p)
  if (case$anim == "states") {
    obj <- animate(obj, nframes = 3, fps = 3)
  }
  obj
}

# The containers R-20 and sprint 126 added (see `lm_extra`), or NULL for
# another.
lm_r20_container <- function(case) {
  keys <- function(i, n = 5) {
    d <- data.frame(x = 1:n, y = 1:n, f = factor(paste0(letters[i], 1:n)))
    vplot(d) |> mark_point(x = x, y = y, color = f)
  }
  titled <- function(x) {
    compose_annotation(
      x,
      title = "Figure title",
      subtitle = "A subtitle",
      caption = "cap"
    )
  }
  kw <- paste0("Pneu mono ultra ", letters[1:8], " volcano sis")
  bars <- vplot(data.frame(k = factor(kw, levels = kw), v = 1:8)) |>
    mark_bar(x = k, y = v)
  switch(
    case$container,
    legend_columns = titled(hconcat(
      keys(1),
      keys(2),
      keys(3),
      guides = "collect"
    )),
    legend_columns_indep = titled(concat(
      keys(1),
      keys(2),
      keys(3),
      design = list(area(1, 1), area(1, 2), area(2, 1, 2, 2)),
      guides = "collect"
    )),
    weighted_rows = titled(vconcat(
      lm_plot(case, cell = FALSE) |> labs(title = "Cell title"),
      lm_plot(case, x = "hp", y = "qsec", cell = FALSE),
      heights = c(1, 3)
    )),
    thin_neighbour = hconcat(bars, bars, bars),
    rotated_labels = bars |>
      theme(axis.text.x = element_text(angle = 90, hjust = 1)) |>
      labs(x = "Category"),
    legend_rows = hconcat(
      keys(1, 8),
      keys(2, 8),
      keys(3, 8),
      guides = "collect"
    ) |>
      theme(legend.position = "bottom"),
    legend_rows_indep = concat(
      keys(1, 8),
      keys(2, 8),
      keys(3, 8),
      design = list(area(1, 1), area(1, 2), area(1, 3)),
      guides = "collect"
    ) |>
      theme(legend.position = "bottom"),
    NULL
  )
}

lm_container <- function(case, p) {
  if (case$container == "single") {
    return(p)
  }
  if (case$container == "vtable") {
    return(lm_table())
  }
  r20 <- lm_r20_container(case)
  if (!is.null(r20)) {
    return(r20)
  }
  if (case$container == "mark_in_cell") {
    host <- function(x) {
      vplot(data.frame(x = c(0, 10), y = c(0, 10))) |>
        mark_point(x = x, y = y) |>
        annotate("grob", x = 5, y = 5, grob = x, width = 50, height = 35)
    }
    keyed <- lm_inset_plot(keyed = TRUE)
    return(hconcat(host(keyed), host(keyed)))
  }
  if (case$container == "as_mark") {
    page <- c(p@width, p@height)
    host <- vplot(
      data.frame(x = c(0, 10), y = c(0, 10)),
      width = page[1],
      height = page[2]
    ) |>
      mark_point(x = x, y = y) |>
      annotate("grob", x = 5, y = 5, grob = p, width = 90, height = 60)
    if (case$titles == "titles") {
      host <- labs(host, title = "Host title")
    }
    return(host)
  }
  q <- lm_plot(case, x = "hp", y = "qsec", cell = FALSE)
  # "collect": the outer composition collects; "nested_collect": each inner
  # composition of the nested container collects its own and the outer one
  # keeps them (VP-244); "collect_bottom": the outer composition collects
  # and its theme puts the legend at the bottom
  collect <- if (case$legend %in% c("collect", "collect_bottom")) {
    "collect"
  } else {
    "keep"
  }
  comp <- switch(
    case$container,
    hconcat = hconcat(p, q, guides = collect),
    vconcat = vconcat(p, q, guides = collect),
    fallback = hconcat(
      p,
      lm_plot(case, x = "hp", y = "qsec", cell = FALSE, facet = "wrap"),
      guides = collect
    ),
    indep = concat(
      p,
      q,
      design = list(area(1, 1, 1, 1), area(1, 2, 1, 2)),
      guides = collect
    ),
    nested = {
      inner <- if (case$legend == "nested_collect") "collect" else "keep"
      hconcat(
        vconcat(p, q, guides = inner),
        vconcat(
          lm_plot(case, x = "disp", y = "drat", cell = FALSE),
          lm_plot(case, x = "qsec", y = "hp", cell = FALSE),
          guides = inner
        ),
        guides = collect
      )
    },
    inset_cell2 = hconcat(
      p,
      inset(q, lm_inset_plot(keyed = TRUE)),
      guides = collect
    ),
    inset_shared_cond = hconcat(
      p,
      inset(
        q,
        lm_plot(case, x = "qsec", y = "mpg", cell = FALSE),
        left = 0.4,
        bottom = 0.4
      ),
      guides = collect
    ),
    vtable_in_comp = vconcat(p, lm_table(), guides = collect),
    facet_mismatch = vconcat(p, q, guides = collect),
    nested_compile = hconcat(
      p,
      scale_x_continuous(
        q,
        labels = function(x) {
          vellum::as_vellum_scene(lm_inset_plot(keyed = TRUE))
          format(x)
        }
      ),
      guides = collect
    )
  )
  if (case$legend == "collect_bottom") {
    comp <- theme(comp, legend.position = "bottom")
  }
  if (case$titles == "titles") {
    comp <- compose_annotation(
      comp,
      title = "A title",
      subtitle = "A subtitle",
      caption = "A caption"
    )
  } else if (case$titles == "tags") {
    comp <- compose_annotation(comp, tag_levels = "A")
  }
  comp
}

# Render a case: one or more SVG strings (an animation gives its first and
# last frame) with the scenes behind them (an animation's first and last
# keyframe), the lint-scale summary the scene carries for the grammar lint
# rules, the warnings, or the error. Memoised so the structure and ink tests
# render each case once.
lm_memo <- new.env(parent = emptyenv())

lm_render <- function(id, case) {
  if (!is.null(lm_memo[[id]])) {
    return(lm_memo[[id]])
  }
  warns <- character()
  lint <- NULL
  scenes <- list()
  svgs <- withCallingHandlers(
    tryCatch(
      {
        set.seed(1)
        obj <- lm_build(case)
        if (inherits(obj, "vellumplot::vellum_animation")) {
          ks <- obj@scenes
          scenes <- list(ks[[1]], ks[[length(ks)]])
          lint <- lm_lint(ks[[1]])
          vapply(
            c(1L, 3L),
            function(k) {
              f <- tempfile(fileext = ".svg")
              on.exit(unlink(f))
              anim_frame(f, obj, frame = k)
              paste(readLines(f, warn = FALSE), collapse = "\n")
            },
            character(1)
          )
        } else {
          # as plot_svg(obj, width, height), keeping the scene
          page <- lm_page(case)
          obj <- S7::set_props(obj, width = page[1], height = page[2])
          scene <- vellum::as_vellum_scene(obj)
          scenes <- list(scene)
          lint <- lm_lint(scene)
          vellum::scene_svg(scene)
        }
      },
      error = function(e) structure(conditionMessage(e), class = "lm_error")
    ),
    warning = function(w) {
      warns[[length(warns) + 1L]] <<- conditionMessage(w)
      invokeRestart("muffleWarning")
    },
    message = function(m) invokeRestart("muffleMessage")
  )
  model <- if (!inherits(svgs, "lm_error")) lapply(scenes, lm_model_structure)
  res <- list(svgs = svgs, model = model, lint = lint, warnings = unique(warns))
  lm_memo[[id]] <- res
  res
}

lm_structure_lines <- function(res) {
  out <- character()
  if (length(res$warnings)) {
    out <- c(out, paste("warning:", cli::ansi_strip(res$warnings)))
  }
  if (inherits(res$svgs, "lm_error")) {
    return(c(
      out,
      paste("EXPECTED ERROR:", cli::ansi_strip(unclass(res$svgs)))
    ))
  }
  anim <- length(res$svgs) > 1L
  frames <- c(1L, 3L)
  for (k in seq_along(res$svgs)) {
    if (anim) {
      out <- c(out, paste0("-- frame ", frames[[k]]))
    }
    out <- c(out, lm_svg_structure(res$svgs[[k]]))
  }
  for (k in seq_along(res$model)) {
    if (anim) {
      out <- c(out, paste0("-- keyframe ", c("first", "last")[[k]]))
    }
    out <- c(out, res$model[[k]])
  }
  c(out, res$lint)
}

# The lint-scale summary a scene carries for the grammar lint rules: a lone
# plot's own ("lint scales: color(3)"), or a composition's or table's per
# cell ("lint scales: cell-1 color(3); cell-2 none") with its collected
# legends' key counts (VP-254).
lm_lint <- function(scene) {
  scales <- function(sc) {
    n <- vapply(sc, function(s) length(s$levels), integer(1))
    if (length(n)) paste0(names(n), "(", n, ")", collapse = " ") else "none"
  }
  one <- attr(scene, "vellumplot_lint_scales", exact = TRUE)
  cells <- attr(scene, "vellumplot_lint_cells", exact = TRUE)
  if (is.null(cells)) {
    return(paste("lint scales:", scales(one)))
  }
  units <- vapply(
    cells$cells,
    function(u) paste(u$unit %||% "(plot)", scales(u$scales)),
    character(1)
  )
  legends <- vapply(
    cells$legends,
    function(l) paste0(l$name, "(", paste(l$keys, collapse = "+"), ")"),
    character(1)
  )
  c(
    paste(
      "lint scales:",
      if (length(units)) paste(units, collapse = "; ") else "none"
    ),
    if (length(legends)) paste("lint legends:", paste(legends, collapse = " "))
  )
}

# The snapshot variant for overrun-sensitive cases: the CI runner's system,
# or a local macOS run; NULL (skip) anywhere else.
lm_variant <- function() {
  os <- switch(
    Sys.info()[["sysname"]],
    Darwin = "darwin",
    Linux = "linux",
    NULL
  )
  if (is.null(os)) {
    return(NULL)
  }
  if (nzchar(Sys.getenv("CI"))) {
    return(paste0("ci-", os))
  }
  if (os == "darwin") "darwin"
}

# Normal-page cases whose small boxes drop rows that depend on the fonts
# (case 11: an inset over a small independent cell, whose y tick labels
# thin away on some systems; case 60: small polar cells, whose radius labels
# thin by their text heights, VP-344), kept per system like the squeezed
# pages.
lm_per_system <- c("case 11", "case 60")

lm_all <- c(
  lapply(seq_len(nrow(lm_cases)), function(i) as.list(lm_cases[i, ])),
  lm_extra
)
lm_ids <- sprintf("case %02d", seq_along(lm_all))

for (i in seq_along(lm_all)) {
  local({
    case <- lm_all[[i]]
    id <- lm_ids[[i]]
    test_that(paste0(id, ": ", lm_case_label(case)), {
      if (case$coord == "sf") {
        skip_if_not_installed("sf")
      }
      variant <- NULL
      if (case$page != "normal" || id %in% lm_per_system) {
        # which rows a squeezed page drops depends on the text heights, so
        # these snapshots are kept per system
        variant <- lm_variant()
        skip_if(
          is.null(variant),
          "overrun drops depend on font metrics; pinned for local macOS and the CI runner only"
        )
      }
      res <- lm_render(id, case)
      known <- if (!inherits(res$svgs, "lm_error")) lm_known(case)
      lines <- c(
        lm_case_label(case),
        lm_sec_note(case),
        if (length(known)) paste("known wrong:", known),
        lm_structure_lines(res)
      )
      expect_snapshot(cat(lines, sep = "\n"), variant = variant)
    })
  })
}

test_that("ink: an SVG hash per case (macOS only)", {
  skip_if(
    nzchar(Sys.getenv("CI")),
    "SVG hashes depend on the system fonts; they are pinned on a local macOS run, not on CI"
  )
  skip_if_not(
    identical(Sys.info()[["sysname"]], "Darwin"),
    "SVG hashes depend on the system fonts; they are pinned on macOS only"
  )
  skip_if_not_installed("sf")
  hashes <- vapply(
    seq_along(lm_all),
    function(i) {
      res <- lm_render(lm_ids[[i]], lm_all[[i]])
      if (inherits(res$svgs, "lm_error")) {
        return("error")
      }
      paste(vapply(res$svgs, lm_svg_hash, character(1)), collapse = " ")
    },
    character(1)
  )
  expect_snapshot(cat(paste(lm_ids, hashes), sep = "\n"), variant = "darwin")
})
