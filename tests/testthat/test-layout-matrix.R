# Layout safety net: a pairwise combination matrix over the layout and
# composition features, snapshotting each case twice.
#
# * Structure: the named-viewport tree with the grob ids each viewport holds,
#   the pannable panels, the text of every viewport but the tick labels, the
#   element-key prefixes, the widget's `vl_scene_model()` metadata (panel cells,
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
# A layout change must leave both snapshots unchanged, except for the cases
# it is meant to change. A diff here is a behaviour change to explain, not a
# snapshot to accept. Cases whose current output is known to be wrong keep
# that output; `lm_known()` notes what is wrong in them.
# tools/layout-mutations.R checks that typical refactor slips fail here.
#
# Combinations the package rejects are recorded as expected errors (the
# message is in the structure snapshot). The pairwise design leaves out the
# ones that are rejected or meaningless (see `lm_valid()`) so that every
# other pair is really drawn, and `lm_extra` adds the rejections back as
# single cases, with a few targeted cases the pairs do not guarantee.
#
# Each test skips on CRAN from inside its own body, not with one skip at the
# top of the file: testthat keeps the snapshots of a skipped test, but deletes
# the snapshot file of a test file that skips before registering any test, as
# `testthat::test_file()` on this file alone (NOT_CRAN unset) would.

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
# layout refuses unless the first cell has as many panel rows (see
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
  "legend_rows_indep",
  "thin_unbreakable",
  "rotated_labels_mid",
  "polar_collect",
  "span",
  "free_side",
  "facet_unkept"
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
  # hconcat and vconcat keep plain cells: no facet, no coord that makes a
  # block of the grid and no inset, which the other containers cover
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
    # its tick labels; a design composition drops its figure caption but
    # keeps its subtitle; aligned and fallback compositions with titles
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
    # a nested composition of aligned cells with secondary x axes and
    # long labels
    list(container = "nested", sec = "x", xlab = "long"),
    # a collected legend the composition's own theme puts at the bottom,
    # with and without a design
    list(container = "hconcat", legend = "collect_bottom"),
    list(container = "indep", legend = "collect_bottom"),
    # an inset on cell 2, whose plot is keyed (inset key scope)
    list(container = "inset_cell2"),
    # key scopes: a keyed plot drawn as a mark in each cell of an aligned
    # composition (its scope under its cell's, its count per cell), and an
    # inset conditioning on the selection its composition's cells condition
    # on (the shared condition tags reach the inset's scope)
    list(container = "mark_in_cell"),
    list(container = "inset_shared_cond", interact = "selection"),
    # a scale labeller of cell 2 compiles another (keyed) plot while
    # the composition compiles; the nested compile has its own context, so
    # the outer grob ids and keys do not move
    list(container = "nested_compile", interact = "keys"),
    # a map with a secondary axis is rejected
    list(sec = "x", coord = "sf", map_sec = "kept"),
    # a lone plot that keeps its title, subtitle and caption bands
    # (the pairwise cases with titles squeeze them away or are compositions)
    list(titles = "titles"),
    # the pairs only the pairwise cases above that pair a secondary
    # axis with coord_sf() covered, which now draw the map without one
    # (`lm_sec()`)
    list(sec = "x", anim = "states"),
    list(sec = "y", facet = "wrap"),
    list(sec = "y", container = "fallback"),
    list(sec = "y", container = "indep"),
    list(sec = "y", legend = "none"),
    list(sec = "y", inset = "panel"),
    list(sec = "both", container = "as_mark"),
    # a composition that falls back only because its cells' panel
    # counts differ (a two-column facet over a one-panel plot in a column)
    list(container = "facet_mismatch", facet = "wrap"),
    # a collected legend of three guides that wraps into columns
    # fitting the rows it spans, between the figure's title and caption
    # (with and without a design); an aligned column whose rows take
    # unequal heights, on a page short enough to drop (the solve reads the
    # smallest panel); long labels in side-by-side cells, close enough
    # to collide, which wrap to their ticks
    list(container = "legend_columns", page = "h3"),
    list(container = "legend_columns_indep", page = "h3"),
    list(container = "weighted_rows", titles = "titles", page = "h2.8"),
    list(container = "thin_neighbour", page = "h2.2"),
    # long x labels turned 90 degrees, hanging from the ticks
    # clear of the x title; a collected legend below the cells
    # wider than the figure, wrapped into rows (with and without a
    # design)
    list(container = "rotated_labels"),
    list(container = "legend_rows"),
    list(container = "legend_rows_indep"),
    # long numbers in side-by-side cells, which cannot wrap and thin
    # inside the room beside their cell (the room on a cell's left is its
    # own y axis and half the gap); long x labels turned 90 degrees and
    # anchored at their middle, which still hang below the panel; two
    # polar cells (blocks of the grid) collecting their legend on a wide,
    # short page with room for it
    list(container = "thin_unbreakable", page = "h3"),
    list(container = "rotated_labels_mid"),
    list(container = "polar_collect", page = "8x0.9"),
    # design areas spanning several rows or columns, aligned with them: a
    # plot with a legend and a caption spanning a row's columns (faceted
    # too, with free y scales and long x labels that wrap to its panels),
    # a column's rows, or both, on a normal and a squeezed page
    list(container = "span", span = "ab_cc"),
    list(container = "span", span = "ab_ac"),
    list(container = "span", span = "ab_cc", facet = "wrap", xlab = "long"),
    list(container = "span", span = "aab_ccb"),
    list(container = "span", span = "ab_cc", page = "h2.2"),
    list(container = "span", span = "ab_ac", page = "h2.2"),
    # a plot freed with `type = "panel"` on some sides: on the left under a
    # plot with a two-line y title, on the top and bottom beside a titled
    # plot, and on the left with its x title freed as a label beside a plot
    # with rotated x labels, on a squeezed page
    list(container = "free_side", side = "l"),
    list(container = "free_side", side = "tb"),
    list(container = "free_side", side = "l_label_b", page = "h2.2"),
    # a faceted plot freed on the right beside a faceted plot with as
    # many panel rows
    list(container = "free_side", side = "r", facet = "wrap"),
    # two faceted grids side by side, with two and three panel rows, over
    # two plain plots: neither lines its panel columns up with the plot
    # below, so each collapses its panel rows against the other
    list(container = "facet_unkept")
  ),
  function(x) utils::modifyList(lm_base, x)
)

lm_case_label <- function(case) {
  paste(names(case), unlist(case), sep = "=", collapse = " ")
}

# Page sizes in inches. "mid" drops part of a plot's drop list (a titled
# plot gives up its caption and subtitle, not its title); "short" drops
# most of it. An extra case may name its own height, "h0.95", or its own
# width and height, "8x0.9".
lm_page <- function(case) {
  if (startsWith(case$page, "h")) {
    return(c(6, as.numeric(substring(case$page, 2))))
  }
  if (grepl("^[0-9.]+x[0-9.]+$", case$page)) {
    return(as.numeric(strsplit(case$page, "x", fixed = TRUE)[[1]]))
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

# Output known to be wrong in a case: the lines its snapshot starts with
# ("known wrong: ..."), naming what is wrong. The snapshot keeps today's
# output, so a change that corrects it knows which diffs to expect. No case
# is known to be wrong.
lm_known <- function(case) {
  character()
}

# Does the fallback container align? Its first cell, faceted (two panel rows,
# as its faceted second cell has) on a coord that does not lock the aspect,
# lines up with the second; an inset still makes it fall back.
lm_fallback_aligns <- function(case) {
  case$container == "fallback" &&
    case$facet != "none" &&
    case$coord %in% c("cartesian", "flip") &&
    case$inset == "none"
}

# The secondary axes a case's plots take. A map rejects them,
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
    # long secondary labels too, so they could thin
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
      # two panel rows, which keep a composition from aligning
      wrap_rows = facet_wrap(
        p,
        stats::as.formula(paste0("~", fv[1])),
        ncol = 2
      ),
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

# The extra containers for legend columns and rows, weighted rows, thinned
# neighbours, rotated labels and collecting polar cells (see `lm_extra`), or
# NULL for another.
lm_extra_container <- function(case) {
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
  # numbers have no space to break at and no word to hyphenate
  codes <- paste0("1000000000000000000", 1:8)
  code_bars <- vplot(data.frame(k = factor(codes, levels = codes), v = 1:8)) |>
    mark_bar(x = k, y = v)
  polar <- vplot(lm_data()) |>
    mark_point(x = wt, y = mpg, color = cyl_f) |>
    coord_polar()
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
    thin_unbreakable = hconcat(code_bars, code_bars, code_bars),
    rotated_labels_mid = bars |>
      theme(axis.text.x = element_text(angle = 90, hjust = 0.5)) |>
      labs(x = "Category"),
    polar_collect = hconcat(polar, polar, guides = "collect"),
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
  extra_case <- lm_extra_container(case)
  if (!is.null(extra_case)) {
    return(extra_case)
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
  # keeps them; "collect_bottom": the outer composition collects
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
      lm_plot(case, x = "hp", y = "qsec", cell = FALSE, facet = "wrap_rows"),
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
    # (the spanning cell is cell 1's plot with a caption; the others draw
    # no legend)
    span = {
      sp <- labs(p, caption = "A caption")
      if (case$facet == "wrap") {
        sp <- facet_wrap(sp, ~gear, scales = "free_y")
      }
      plain <- function(x, y) {
        theme(
          lm_plot(case, x = x, y = y, cell = FALSE),
          legend.position = "none"
        )
      }
      switch(
        case$span,
        ab_cc = concat(
          plain("hp", "qsec"),
          plain("disp", "drat"),
          sp,
          design = "AB\nCC",
          guides = collect
        ),
        ab_ac = concat(
          sp,
          plain("hp", "qsec"),
          plain("disp", "drat"),
          design = "AB\nAC",
          guides = collect
        ),
        aab_ccb = concat(
          sp,
          labs(plain("hp", "qsec"), x = "a two-line\nx title"),
          plain("disp", "drat"),
          design = "AAB\nCCB",
          guides = collect
        )
      )
    },
    # (the freed cell is the second, with the legend; the first draws none)
    free_side = {
      plain <- theme(p, legend.position = "none")
      switch(
        case$side,
        l = vconcat(
          labs(plain, y = "a two-line\ny title"),
          free(q, side = "l"),
          guides = collect
        ),
        tb = hconcat(
          labs(plain, title = "A cell title", x = "a two-line\nx title"),
          free(q, side = "tb"),
          guides = collect
        ),
        l_label_b = hconcat(
          theme(plain, axis.text.x = element_text(angle = 90)),
          free(free(q, "label", "b"), "panel", "l"),
          guides = collect
        ),
        r = hconcat(
          plain,
          free(facet_wrap(q, ~gear), side = "r"),
          guides = collect
        )
      )
    },
    facet_mismatch = vconcat(p, q, guides = collect),
    facet_unkept = {
      plain <- theme(p, legend.position = "none")
      concat(
        facet_grid(plain, vs ~ am),
        facet_grid(q, cyl ~ am),
        plain,
        q,
        ncol = 2,
        guides = collect
      )
    },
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
  clashes <- character()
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
          svg <- vellum::vl_scene_svg(scene)
          clashes <- lm_legend_clashes(scene, svg)
          svg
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
  res <- list(
    svgs = svgs,
    model = model,
    lint = lint,
    warnings = unique(warns),
    clashes = clashes
  )
  lm_memo[[id]] <- res
  res
}

# Text a cell's legend draws over another cell's text or panels: the ink
# boxes of the scene's text, each named by the viewport holding it in the
# SVG, against the other cells' text ink and panel boxes. Both list the
# text in draw order, the SVG a multi-line label as one text element per
# line.
lm_legend_clashes <- function(scene, svg) {
  svg <- sub(' xmlns="http://www.w3.org/2000/svg"', "", svg, fixed = TRUE)
  doc <- xml2::read_xml(lm_svg_normalise(svg), options = "HUGE")
  tn <- xml2::xml_find_all(doc, "//text[not(ancestor::text)]")
  tidy <- function(x) trimws(gsub("\\s+", " ", x))
  svg_label <- tidy(xml2::xml_text(tn))
  svg_owner <- xml2::xml_attr(
    xml2::xml_find_first(tn, "ancestor::*[@data-vellum-panel][1]"),
    "data-vellum-panel"
  )
  nodes <- utils::getFromNamespace(".resolved_nodes", "vellum")(scene)
  nodes <- nodes[nodes$kind == "text" & !is.na(nodes$label), , drop = FALSE]
  nodes$owner <- NA_character_
  j <- 1L
  for (i in seq_len(nrow(nodes))) {
    lines <- tidy(strsplit(nodes$label[i], "\n", fixed = TRUE)[[1]])
    lines <- lines[nzchar(lines)]
    k <- length(lines)
    if (!k) {
      next
    }
    at <- j + seq_len(k) - 1L
    if (max(at) > length(svg_label) || !identical(svg_label[at], lines)) {
      return("the SVG's text does not follow the scene's")
    }
    nodes$owner[i] <- svg_owner[j]
    j <- j + k
  }
  nodes <- nodes[!is.na(nodes$owner), , drop = FALSE]
  cell_of <- function(o) sub("^(cell-[0-9]+)-.*$", "\\1", o)
  leg <- nodes[grepl("^cell-[0-9]+-legend$", nodes$owner), , drop = FALSE]
  nb <- data.frame(
    owner = nodes$owner,
    label = nodes$label,
    ink_x0 = nodes$ink_x0,
    ink_y0 = nodes$ink_y0,
    ink_x1 = nodes$ink_x1,
    ink_y1 = nodes$ink_y1
  )
  nb <- nb[
    grepl("^cell-[0-9]+-", nb$owner) & !grepl("-legend$", nb$owner),
    ,
    drop = FALSE
  ]
  pn <- vellum::vl_scene_model(scene)$panels
  pn <- pn[grepl("^cell-[0-9]+-(.*-)?panel-[0-9]+-[0-9]+$", pn$name), ]
  nb <- rbind(
    nb,
    data.frame(
      owner = pn$name,
      label = rep("(panel)", nrow(pn)),
      ink_x0 = pn$x0,
      ink_y0 = pn$y0,
      ink_x1 = pn$x1,
      ink_y1 = pn$y1
    )
  )
  out <- character()
  for (a in seq_len(nrow(leg))) {
    for (b in seq_len(nrow(nb))) {
      if (cell_of(leg$owner[a]) == cell_of(nb$owner[b])) {
        next
      }
      if (
        leg$ink_x0[a] < nb$ink_x1[b] - 0.5 &&
          nb$ink_x0[b] < leg$ink_x1[a] - 0.5 &&
          leg$ink_y0[a] < nb$ink_y1[b] - 0.5 &&
          nb$ink_y0[b] < leg$ink_y1[a] - 0.5
      ) {
        out <- c(
          out,
          sprintf(
            "%s '%s' over %s '%s'",
            leg$owner[a],
            leg$label[a],
            nb$owner[b],
            nb$label[b]
          )
        )
      }
    }
  }
  unique(out)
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
# legends' key counts.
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
# or a local macOS run; NULL (skip) anywhere else. VELLUMPLOT_LM_SHARED_ONLY
# set skips them, and the ink, everywhere: what is left is what the
# CI runner checks with any fonts (tools/layout-mutations.R --shared-only).
lm_shared_only <- function() nzchar(Sys.getenv("VELLUMPLOT_LM_SHARED_ONLY"))

lm_variant <- function() {
  if (lm_shared_only()) {
    return(NULL)
  }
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
# (case 10: a narrow faceted cell of a design with long x labels on both
# x axes, whose tick labels thin on some systems and go on others; case 11:
# an inset over a small cell of a design, whose y tick labels thin away on
# some systems; case 40: three small polar panels in a row, whose angle and
# radius labels thin on some systems and go on others; case 46: an inset
# over a cell with marginals, whose panel-area text wraps on some systems;
# case 47: a cell with marginals and an inset, whose y axis takes a spacer
# track on some systems; case 07: a map beside a faceted cell with an inset,
# whose cell y tick labels go with other fonts; case 82: an inset over a
# plot laid out on a block beside an aligned cell, whose y tick labels go
# with other fonts; case 84: an inset sharing a condition tag, whose y tick
# labels go with other fonts; case 33: an inset over a nested composition's
# cell, whose y title runs past the inset's box with other fonts), kept per
# system
# like the squeezed pages. The test "shared cases do not depend on the
# fonts" below finds the cases that belong here.
lm_per_system <- c(
  "case 07",
  "case 10",
  "case 11",
  "case 33",
  "case 40",
  "case 46",
  "case 47",
  "case 82",
  "case 84"
)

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
      skip_on_cran()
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

# The normal-page cases outside `lm_per_system` share one structure snapshot
# on every system, so none of them may depend on the fonts. Each is drawn
# again with the default theme's text in a serif and in a monospace family
# (other widths and heights than the default sans, as another system's
# fonts have) and must keep its structure; one whose drop decisions move
# belongs in `lm_per_system`. A family the system lacks falls back to the
# default font, which checks nothing but fails nothing either.
test_that("shared cases do not depend on the fonts", {
  skip_on_cran()
  skip_if_not_installed("sf")
  shared <- which(
    vapply(lm_all, function(case) identical(case$page, "normal"), NA) &
      !lm_ids %in% lm_per_system
  )
  # (a fresh render, past the memo the snapshot tests fill)
  structure_of <- function(i) {
    res <- lm_memo[[lm_ids[[i]]]]
    lm_memo[[lm_ids[[i]]]] <- NULL
    on.exit(lm_memo[[lm_ids[[i]]]] <- res)
    lm_structure_lines(lm_render(lm_ids[[i]], lm_all[[i]]))
  }
  base <- lapply(shared, structure_of)
  moved <- character()
  for (family in c("serif", "mono")) {
    local_mocked_bindings(
      .theme_default = function() .theme_gray_complete(base_family = family)
    )
    out <- lapply(shared, structure_of)
    moved <- c(moved, lm_ids[shared][!mapply(identical, base, out)])
  }
  moved <- unique(moved)
  expect(
    !length(moved),
    paste0(
      "The structure of ",
      paste(moved, collapse = ", "),
      " changes with the fonts: add ",
      if (length(moved) == 1L) "it" else "them",
      " to `lm_per_system` and pin the darwin and ci-linux snapshots."
    )
  )
})

test_that("no cell's legend draws over another cell's text or panels", {
  skip_on_cran()
  skip_if_not_installed("xml2")
  skip_if_not_installed("sf")
  # (a legend inside the panels keeps its own size however small they get,
  # as a lone plot's does and as ggplot2's does, so on a short page it
  # spills over its panel's edges; only the legends beside or below the
  # panels are checked)
  beside <- vapply(lm_all, function(case) case$legend != "inside", NA)
  clashes <- unlist(lapply(which(beside), function(i) {
    res <- lm_render(lm_ids[[i]], lm_all[[i]])
    if (length(res$clashes)) paste0(lm_ids[[i]], ": ", res$clashes)
  }))
  expect_identical(clashes, NULL)
})

test_that("a cell's legend taller than its row stays off a plot spanning the row below", {
  skip_on_cran()
  skip_if_not_installed("xml2")
  d <- data.frame(x = 1:12, y = 1:12, k = factor(paste0("key", 1:12)))
  keyed <- vplot(d) |> mark_point(x = x, y = y, color = k)
  q <- vplot(mtcars) |> mark_point(x = hp, y = qsec)
  r <- vplot(mtcars) |> mark_point(x = wt, y = mpg) |> labs(x = "an x title")
  for (comp in list(
    concat(keyed, q, r, design = "AB\nCC", guides = "keep"),
    concat(q, keyed, r, design = "AB\nCC", guides = "keep")
  )) {
    comp <- S7::set_props(comp, width = 3.5, height = 3)
    s <- layout_scene(comp)
    expect_identical(lm_legend_clashes(s, vellum::vl_scene_svg(s)), character())
  }
})

# The darwin ink hashes, and the darwin structure snapshots, come from a
# local run on macOS 27.2.1 (build 26B131), R 4.5.3, systemfonts 1.3.2 and
# vellum 0.23.0.9001 (commit 7dbf5844), with the default family ("" and
# "sans") resolving to /System/Library/Fonts/Helvetica.ttc, "serif" to
# Times.ttc and "mono" to Courier New.ttf (`systemfonts::match_fonts()`),
# checked on 2026-12-24. Another macOS version or font set can fail them
# with no R change: check the fonts first, and re-pin them on a machine
# that matches.
test_that("ink: an SVG hash per case (macOS only)", {
  skip_on_cran()
  skip_if(
    nzchar(Sys.getenv("CI")),
    "SVG hashes depend on the system fonts; they are pinned on a local macOS run, not on CI"
  )
  skip_if_not(
    identical(Sys.info()[["sysname"]], "Darwin"),
    "SVG hashes depend on the system fonts; they are pinned on macOS only"
  )
  skip_if(lm_shared_only(), "only the font-independent checks run")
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

# Relations between drawn boxes that hold with any fonts, so the CI runner
# checks them too: the ink hashes and the per-system snapshots catch these
# slips on one system only.

# The scene of an extra case, drawn on its page.
lm_extra_scene <- function(container, page = "normal") {
  case <- utils::modifyList(lm_base, list(container = container, page = page))
  pg <- lm_page(case)
  layout_scene(S7::set_props(lm_build(case), width = pg[1], height = pg[2]))
}

test_that("x labels thinned in an aligned cell keep clear of the cell on their left", {
  skip_on_cran()
  s <- lm_extra_scene("thin_unbreakable", "h3")
  pn <- scene_panels(s)
  pn <- pn[grepl("^cell-[0-9]+-panel-", pn$name), , drop = FALSE]
  pn <- pn[order(pn$x0), , drop = FALSE]
  expect_identical(nrow(pn), 3L)
  tx <- drawn_text(s)
  # the x tick labels, each in the cell whose panel holds its centre
  tx <- tx[startsWith(tx$label, "1000000000000000000"), , drop = FALSE]
  expect_gt(nrow(tx), 0L)
  # (the labels thin: eight of them could not fit three narrow panels)
  expect_lt(nrow(tx), 3L * 8L)
  mid <- (tx$x0 + tx$x1) / 2
  cell <- findInterval(mid, pn$x0)
  expect_true(all(cell >= 1L))
  for (k in 2:3) {
    left <- tx$x0[cell == k]
    expect_true(all(left >= pn$x1[[k - 1L]]), info = paste("cell", k))
  }
})

test_that("rotated x labels anchored at their middle hang below the panel", {
  skip_on_cran()
  s <- lm_extra_scene("rotated_labels_mid")
  pn <- scene_panel(s, "panel-1-1")
  tx <- drawn_text(s)
  lab <- tx[startsWith(tx$label, "Pneu mono"), , drop = FALSE]
  title <- tx[tx$label == "Category", , drop = FALSE]
  expect_identical(nrow(lab), 8L)
  expect_identical(nrow(title), 1L)
  # turned, each label is taller than wide
  expect_true(all(lab$y1 - lab$y0 > lab$x1 - lab$x0))
  expect_true(all(lab$y0 >= pn$y1))
  expect_true(all(lab$y1 <= title$y0))
})

test_that("a row strip turned a quarter is as wide as a column strip is tall", {
  skip_on_cran()
  d <- data.frame(
    x = 1:4,
    y = 1:4,
    g = c("a long row strip label", "another long row label"),
    h = c("one column", "two")
  )
  for (family in c("", "mono")) {
    p <- vplot(d) |>
      mark_point(x = x, y = y) |>
      facet_grid(g ~ h) |>
      theme(text = element_text(family = family))
    pn <- scene_panels(layout_scene(S7::set_props(p, width = 6, height = 4)))
    col <- pn[startsWith(pn$name, "strip-col-"), , drop = FALSE]
    row <- pn[startsWith(pn$name, "strip-row-"), , drop = FALSE]
    expect_identical(nrow(col), 2L)
    expect_identical(nrow(row), 2L)
    expect_near(row$x1 - row$x0, col$y1[[1]] - col$y0[[1]], within = 0.1)
  }
})

test_that("a collected legend too tall for its rows wraps into columns on the page", {
  skip_on_cran()
  s <- lm_extra_scene("legend_columns", "h3")
  expect_identical(off_page(s, 6, 3), character())
  tx <- drawn_text(s)
  keys <- tx[grepl("^[abc][1-5]$", tx$label), , drop = FALSE]
  expect_identical(nrow(keys), 15L)
  expect_gt(length(unique(round(keys$x0))), 1L)
})

test_that("a collected legend below the cells wraps into rows across the page", {
  skip_on_cran()
  s <- lm_extra_scene("legend_rows")
  expect_identical(off_page(s, 6, 4), character())
  tx <- drawn_text(s)
  keys <- tx[grepl("^[abc][1-8]$", tx$label), , drop = FALSE]
  expect_identical(nrow(keys), 24L)
  expect_gt(length(unique(round(keys$y0))), 1L)
})

test_that("two polar cells on a short, wide page keep their collected legend", {
  skip_on_cran()
  s <- lm_extra_scene("polar_collect", "8x0.9")
  pn <- scene_panels(s)
  legend <- pn[pn$name == "legend", , drop = FALSE]
  cells <- pn[grepl("^cell-[0-9]+-plot-background$", pn$name), , drop = FALSE]
  expect_identical(nrow(legend), 1L)
  expect_identical(nrow(cells), 2L)
  expect_true(legend$x0 >= max(cells$x1))
  tx <- drawn_text(s)
  expect_true(all(c("cyl_f", "6", "8") %in% tx$label))
  expect_identical(off_page(s, 8, 0.9), character())
})

test_that("a plot spanning design rows or columns lines its panel up with theirs", {
  skip_on_cran()
  scene_of <- function(span, ...) {
    case <- utils::modifyList(
      lm_base,
      list(container = "span", span = span, ...)
    )
    pg <- lm_page(case)
    layout_scene(S7::set_props(lm_build(case), width = pg[1], height = pg[2]))
  }
  # each cell's panels (first to last), left, right, top and bottom
  box <- function(s, k) {
    pn <- scene_panels(s)
    pn <- pn[grepl(sprintf("^cell-%d-panel-", k), pn$name), , drop = FALSE]
    expect_gt(nrow(pn), 0L)
    c(l = min(pn$x0), r = max(pn$x1), t = min(pn$y0), b = max(pn$y1))
  }
  # "AB\nCC", plain and faceted: C from A's left edge to B's right one
  for (facet in c("none", "wrap")) {
    s <- scene_of("ab_cc", facet = facet)
    expect_near(box(s, 3)[["l"]], box(s, 1)[["l"]], 0.1)
    expect_near(box(s, 3)[["r"]], box(s, 2)[["r"]], 0.1)
  }
  # "AB\nAC": A from B's top edge to C's bottom one
  s <- scene_of("ab_ac")
  expect_near(box(s, 1)[["t"]], box(s, 2)[["t"]], 0.1)
  expect_near(box(s, 1)[["b"]], box(s, 3)[["b"]], 0.1)
  # "AAB\nCCB": A over C's columns, B over A's and C's rows
  s <- scene_of("aab_ccb")
  expect_near(box(s, 1)[c("l", "r")], box(s, 3)[c("l", "r")], 0.1)
  expect_near(box(s, 2)[["t"]], box(s, 1)[["t"]], 0.1)
  expect_near(box(s, 2)[["b"]], box(s, 3)[["b"]], 0.1)
})

test_that("a faceted cell whose panel grid differs from its neighbour's lines its panel area up with the neighbour's", {
  skip_on_cran()
  box <- function(s, k) drawn_cell(drawn_panels(s), k)
  checked <- 0L
  for (i in seq_along(lm_all)) {
    case <- lm_all[[i]]
    if (!case$container %in% c("fallback", "facet_mismatch", "facet_unkept")) {
      next
    }
    if (case$coord %in% c("polar", "sf", "fixed")) {
      next
    }
    comp <- lm_build(case)
    if (!all(.comp_cell_modes(comp) == "aligned")) {
      next
    }
    pg <- lm_page(case)
    s <- layout_scene(S7::set_props(comp, width = pg[1], height = pg[2]))
    sides <- if (case$container == "facet_mismatch") {
      c("l", "r")
    } else {
      c("t", "b")
    }
    expect_near(box(s, 2)[sides], box(s, 1)[sides], 0.1, info = lm_ids[[i]])
    checked <- checked + 1L
  }
  # (the facet_mismatch and facet_unkept cases and the fallback cases with
  # a plain first cell, on any page)
  expect_gt(checked, 4L)
})

test_that("a faceted plot spanning design columns wraps its x labels to its drawn panels", {
  skip_on_cran()
  cars <- c(
    "Mazda RX4 Wagon",
    "Hornet Sportabout",
    "Cadillac Fleetwood",
    "Lincoln Continental"
  )
  d <- transform(mtcars, car = factor(rep(cars, 8)))
  plain <- function(x, y) {
    vplot(mtcars) |> mark_point(x = .data[[x]], y = .data[[y]])
  }
  sp <- vplot(d) |>
    mark_point(x = car, y = mpg) |>
    facet_wrap(~gear, scales = "free_y")
  # the drawn width (px) of the first panel and the x tick labels drawn
  # under each panel of scene `s`, its panels' names starting `prefix`
  # (the labels as drawn, wrapped lines and all)
  panels_of <- function(s, prefix) {
    pn <- drawn_panels(s)
    pn <- pn[startsWith(pn$name, prefix), , drop = FALSE]
    pn <- pn[order(pn$x0), , drop = FALSE]
    tx <- drawn_text(s)
    one_line <- gsub("\\s", "", gsub("-\n", "", tx$label), perl = TRUE)
    tx <- tx[one_line %in% gsub(" ", "", cars), , drop = FALSE]
    labs <- lapply(seq_len(nrow(pn)), function(k) {
      mid <- (tx$x0 + tx$x1) / 2
      l <- tx[mid >= pn$x0[k] & mid <= pn$x1[k], , drop = FALSE]
      l$label[order(l$x0)]
    })
    list(w = pn$x1[1] - pn$x0[1], labels = labs)
  }
  # a lone plot's panel width grows linearly with the page: the page that
  # draws the faceted plot alone with panels `w` px wide
  lone <- function(width) {
    panels_of(
      layout_scene(S7::set_props(sp, width = width, height = 3)),
      "panel-"
    )
  }
  a <- lone(6)$w
  b <- lone(8)$w
  checked <- 0L
  for (w in seq(7.5, 10, by = 0.5)) {
    comp <- concat(
      plain("hp", "qsec"),
      plain("disp", "drat"),
      sp,
      design = "AB\nCC",
      width = w,
      height = 6
    )
    cell <- panels_of(layout_scene(comp), "cell-3-panel-")
    alone <- lone(6 + (cell$w - a) / (b - a) * 2)
    expect_near(alone$w, cell$w, 0.5, info = paste("width", w))
    # the spanning cell wraps its labels as the plot alone does on panels
    # as wide: wrapped to the panels' estimate in the solve, which would
    # count the tracks between them as panel, they would break less
    expect_identical(cell$labels, alone$labels, info = paste("width", w))
    checked <- checked + any(grepl("\n", unlist(cell$labels)))
  }
  # (the labels wrap at some of these widths)
  expect_gt(checked, 0L)
})

test_that("wrapped x labels take at most half the page height", {
  skip_on_cran()
  labs <- c(
    "North East Region",
    "South West Region",
    "Central Highland Region",
    "Far North Territory",
    "Deep South Coast"
  )
  df <- data.frame(g = factor(labs, levels = labs), v = 1:5)
  margin <- .resolve_theme(NULL)[["plot.margin"]]
  # the height (px) of the x labels' row, whether they wrap, and the page
  # height less its margins (px) of the plot `h` inches tall
  row_at <- function(h) {
    s <- layout_scene(
      vplot(df, width = 2.5, height = h) |>
        mark_bar(x = g, y = v, stat = "identity")
    )
    pn <- scene_panels(s)
    ax <- pn[startsWith(pn$name, "axis-x"), , drop = FALSE]
    tx <- drawn_text(s)
    # (a label wrapped at a space or hyphenated within a word)
    one_line <- gsub("\n", " ", gsub("-\n", "", tx$label))
    lab <- tx[one_line %in% labs, , drop = FALSE]
    c(
      row = ax$py1[[1]] - ax$py0[[1]],
      wrapped = any(grepl("\n", lab$label)),
      avail = h * 96 - (margin[[1]] + margin[[3]]) / 25.4 * 96
    )
  }
  tall <- row_at(8)
  expect_equal(tall[["wrapped"]], 1)
  # pages from one where the wrapped row would take two thirds of the
  # height to one where it takes two fifths: they wrap only from half on
  hs <- seq(tall[["row"]] / 0.66, tall[["row"]] / 0.42, length.out = 14) / 96
  rows <- vapply(hs, row_at, numeric(3))
  wrapped <- rows["wrapped", ] == 1
  expect_true(any(wrapped) && !all(wrapped))
  expect_true(all(
    rows["row", wrapped] <= 0.5 * rows["avail", wrapped] + 0.5
  ))
})

test_that("a plot or composition short of height drops its bands in the drop table's order", {
  skip_on_cran()
  # what is drawn of the caption, subtitle, title, x title and x tick
  # labels, in the order they are dropped, and of a nested composition's
  # x titles
  drawn <- function(x, h) {
    tx <- drawn_text(layout_scene(S7::set_props(x, width = 4, height = h)))
    c(
      caption = "A caption" %in% tx$label,
      subtitle = "A subtitle" %in% tx$label,
      title = "A title" %in% tx$label,
      x_title = "The x title" %in% tx$label,
      x_labels = any(c("2", "3", "4", "5") %in% tx$label),
      inner_x_title = "Inner x title" %in% tx$label
    )
  }
  # a band is dropped only after every band before it in the order:
  # what is drawn is the order's tail
  in_order <- function(x, kinds) {
    hs <- seq(0.4, 2.4, by = 0.05)
    got <- vapply(hs, function(h) drawn(x, h)[kinds], logical(length(kinds)))
    tail_ok <- apply(got, 2, function(d) !is.unsorted(as.integer(d)))
    expect_true(all(tail_ok), info = paste(hs[!tail_ok], collapse = ", "))
    # (the sweep runs from all of them drawn to some of them dropped)
    expect_true(all(got[, length(hs)]))
    expect_false(all(got[, 1]))
    # each drop frees its band's room: some page drops the first band only
    # while the last is drawn, not every band at once
    expect_true(any(!got[1, ] & got[length(kinds), ]))
  }
  p <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    labs(x = "The x title")
  in_order(
    labs(p, title = "A title", subtitle = "A subtitle", caption = "A caption"),
    c("caption", "subtitle", "title", "x_title", "x_labels")
  )
  in_order(
    compose_annotation(
      hconcat(p, p),
      title = "A title",
      subtitle = "A subtitle",
      caption = "A caption"
    ),
    c("caption", "subtitle", "title")
  )
  # the figure's bands go before the rows of the cells of a nested
  # composition drawn as a block
  q <- vplot(mtcars) |>
    mark_point(x = hp, y = qsec) |>
    labs(x = "Inner x title")
  in_order(
    compose_annotation(
      hconcat(p, vconcat(q, q)),
      title = "A title",
      subtitle = "A subtitle",
      caption = "A caption"
    ),
    c("caption", "subtitle", "title", "inner_x_title")
  )
})

test_that("an inset scoped to a composition cell is drawn inside that cell", {
  skip_on_cran()
  checked <- 0L
  for (i in seq_along(lm_all)) {
    case <- lm_all[[i]]
    if (
      case$inset == "none" &&
        !case$container %in% c("inset_cell2", "inset_shared_cond")
    ) {
      next
    }
    if (case$anim != "none" || case$container %in% c("single", "as_mark")) {
      next
    }
    pg <- lm_page(case)
    s <- layout_scene(S7::set_props(
      lm_build(case),
      width = pg[1],
      height = pg[2]
    ))
    pn <- scene_panels(s)
    is_inset <- grepl("^cell-[0-9]+-inset-", pn$name)
    ins <- pn[grepl("^cell-[0-9]+-inset-[0-9]+-plot-background$", pn$name), ]
    for (j in seq_len(nrow(ins))) {
      # the inset's centre inside the boxes its cell draws (panels, strips,
      # axes and legend; px): a small inset keeps a size of its own that may
      # reach past them
      k <- sub("^(cell-[0-9]+-).*", "\\1", ins$name[[j]])
      cell <- pn[startsWith(pn$name, k) & !is_inset, , drop = FALSE]
      expect_gt(nrow(cell), 0L)
      mx <- (ins$px0[[j]] + ins$px1[[j]]) / 2
      my <- (ins$py0[[j]] + ins$py1[[j]]) / 2
      expect_true(
        mx >= min(cell$px0) &&
          mx <= max(cell$px1) &&
          my >= min(cell$py0) &&
          my <= max(cell$py1),
        info = paste(lm_ids[[i]], ins$name[[j]])
      )
      checked <- checked + 1L
    }
  }
  expect_gt(checked, 2L)
})

test_that("secondary x tick labels of a narrow plot thin so they keep apart", {
  skip_on_cran()
  p <- vplot(mtcars) |>
    mark_point(x = hp * 1e6, y = mpg) |>
    scale_x_continuous(sec.axis = sec_axis(~ . * 2, name = "twice"))
  # (on the narrowest pages they thin to one label or go with their row)
  pairs <- 0L
  for (w in c(1.2, 1.6, 2, 2.5, 3)) {
    s <- layout_scene(S7::set_props(p, width = w, height = 3))
    pan <- scene_panel(s, "panel-1-1")
    tx <- drawn_text(s)
    # the tick labels above the panel
    top <- tx[tx$y1 <= pan$py0 & grepl("^[0-9e+.,]+$", tx$label), ]
    top <- top[order(top$x0), , drop = FALSE]
    if (nrow(top) > 1L) {
      expect_true(
        all(top$x0[-1] > top$x1[-nrow(top)]),
        info = paste("width", w)
      )
      pairs <- pairs + 1L
    }
  }
  # neighbouring labels are drawn on some of these pages
  expect_gt(pairs, 0L)
})

test_that("an inset conditioning on a selection its cells share takes its own unit in the tag", {
  skip_on_cran()
  i <- which(vapply(
    lm_all,
    function(case) case$container == "inset_shared_cond",
    logical(1)
  ))
  expect_length(i, 1L)
  case <- lm_all[[i]]
  pg <- lm_page(case)
  s <- layout_scene(S7::set_props(
    lm_build(case),
    width = pg[1],
    height = pg[2]
  ))
  el <- vellum::vl_scene_model(s)$elements
  tags <- unlist(lapply(el$meta, function(m) m$cond))
  tags <- unique(tags[!is.na(tags)])
  # the cell's marks and the inset's each prefix the shared tag with their
  # unit, so a selection in one does not dim the other's marks by mistake
  expect_true(any(startsWith(tags, "cell-2:inset-1:")))
  expect_true(all(grepl("^cell-[0-9]+(:inset-[0-9]+)?:", tags)))
})

test_that("an inset over a short cell lays its titles out in its own box", {
  skip_on_cran()
  pa <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  pc <- vplot(mtcars) |>
    mark_histogram(x = mpg, bins = 8) |>
    labs(x = "inset x title", y = "inset y title")
  for (comp in list(
    concat(pa, inset(pa, pc), ncol = 1, width = 6, height = 6),
    concat(pa, inset(pa, pc), ncol = 1, width = 6, height = 4)
  )) {
    s <- layout_scene(comp)
    box <- scene_panel(s, "cell-2-inset-1-plot-background")
    expect_identical(nrow(box), 1L)
    tx <- drawn_text(s)
    tx <- tx[tx$label %in% c("inset x title", "inset y title"), ]
    # what the inset keeps of its titles fits inside its box: laid out on
    # the page instead, it would keep a y title taller than its panel
    expect_true(all(
      tx$x0 >= box$px0 - 0.5 &
        tx$x1 <= box$px1 + 0.5 &
        tx$y0 >= box$py0 - 0.5 &
        tx$y1 <= box$py1 + 0.5
    ))
  }
})

test_that("a composition short of width drops its cells' y axes and its collected legend in the drop table's order", {
  skip_on_cran()
  p <- vplot(transform(mtcars, cyl_f = factor(cyl))) |>
    mark_point(x = wt, y = mpg, color = cyl_f) |>
    labs(y = "The y title")
  ws <- seq(0.8, 3.2, by = 0.1)
  # what is drawn of the cells' y titles and y tick labels and of the
  # collected legend, in the order they are dropped
  got <- vapply(
    ws,
    function(w) {
      tx <- drawn_text(layout_scene(
        hconcat(p, p, guides = "collect", width = w, height = 3)
      ))
      c(
        y_title = "The y title" %in% tx$label,
        y_labels = any(c("15", "20", "25", "30", "35") %in% tx$label),
        legend = "cyl_f" %in% tx$label
      )
    },
    logical(3)
  )
  tail_ok <- apply(got, 2, function(d) !is.unsorted(as.integer(d)))
  expect_true(all(tail_ok), info = paste(ws[!tail_ok], collapse = ", "))
  expect_true(all(got[, length(ws)]))
  # each drop frees its room: some page drops the y titles while it keeps
  # the legend, not everything at once
  expect_true(any(!got["y_title", ] & got["legend", ]))
  expect_false(all(got[, 1]))
})

test_that("a plot drawn as a mark lays its titles out in its own box", {
  skip_on_cran()
  sub <- vplot(mtcars) |>
    mark_histogram(x = mpg, bins = 8) |>
    labs(x = "sub x title", y = "sub y title")
  for (h in c(20, 25, 30)) {
    host <- vplot(
      data.frame(x = c(0, 10), y = c(0, 10)),
      width = 6,
      height = 4
    ) |>
      mark_point(x = x, y = y) |>
      annotate("grob", x = 5, y = 5, grob = sub, width = 40, height = h)
    s <- layout_scene(host)
    box <- scene_panel(s, "mark-1-plot-background")
    expect_identical(nrow(box), 1L)
    tx <- drawn_text(s)
    tx <- tx[grepl("^sub", tx$label), , drop = FALSE]
    # laid out on a page of its own instead, it would keep a y title on one
    # line taller than its panel
    expect_true(
      all(
        tx$x0 >= box$px0 - 0.5 &
          tx$x1 <= box$px1 + 0.5 &
          tx$y0 >= box$py0 - 0.5 &
          tx$y1 <= box$py1 + 0.5
      ),
      info = paste(h, "mm")
    )
  }
})
