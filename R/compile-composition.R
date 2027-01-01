#' @include classes.R concat.R compile-layout.R compile-guides.R seam.R
NULL

# ============================================================================
# Patchwork-style aligned composition.
#
# Instead of giving each sub-plot its own grid, a composition builds ONE
# vellum grid_layout for the whole figure from the
# cells' plans (`.plan_plot(solve = FALSE)`, R/plot-plan.R): the tracks of
# the cells in a composition row (their heights) and in a composition column
# (their widths) are merged by track id (`.comp_merge_tracks()`), each merged
# track as large as the largest of the cells', so the panel tracks are shared
# and panel edges line up across sub-plots even when their axis labels differ
# (patchwork's killer feature). A cell that lacks a track gets an empty one of
# the merged size, so its panel still lines up. Each cell then draws through
# the plot drawer (`.draw_planned()`) into its tracks of the shared grid.
# Identical legends are collected into one (guides = "collect"), a track of
# the composition decided from the plans the cells draw from.
#
# A cell that cannot share its neighbours' tracks (polar, sf, fixed aspect, a
# nested composition) is a block of the grid (`.comp_cell_modes()`): it takes
# its row's and column's whole area and is laid out there as a plot (or
# composition) on its own box, and a spacer is an empty block. A design
# (`concat(design =)`) places its cells on the same grid: a plot whose area
# spans several rows or columns aligns too, its panel covering the panel tracks
# of every row and column it spans (`.comp_cell_tracks()`), and a cell whose
# area overlaps another's is a block over its whole area. A faceted cell whose
# panel grid does not line up with its neighbours' lines its whole panel area up
# with theirs the same way (`.comp_cell_collapse()`). A cell that is a plot with
# insets (`inset()`) aligns its plot, and its insets are drawn over the solved
# grid (`.comp_overlays()`). Only a plot with insets and nothing else
# (`.comp_plot_path()`) is drawn as that plot instead.
# ============================================================================

# How each cell of a composition sits in the shared aligned grid: "aligned"
# (its tracks merge with its neighbours', `.comp_merge_tracks()`), "opaque"
# (a block the grid sizes but does not see into: it takes its composition
# row's and column's whole area, tracks included, and is laid out and
# drawn there as a plot on its own box, the way patchwork places a free
# plot) or "empty" (a `plot_spacer()`, a block with nothing drawn). A cell
# is opaque when:
# - its panel keeps its aspect (polar, sf, fixed or a theme
#   `aspect.ratio`, `.aspect_locked()`), which the shared null tracks would
#   stretch, or it has no layers;
# - it is itself a composition, laid out on its block as it would be on a
#   page;
# - it is freed on all four sides (`free()`, `.free_panel()`), as
#   patchwork's free plots are (freed on some sides only, it stays aligned
#   and lays out those sides itself, `.comp_cell_tracks()`), or freed so
#   on some sides with marginal plots (`add_marginal()`), whose flexible
#   tracks beside its panel would then lie in its own tracks;
# - it is a marginal cell whose row or column puts a secondary axis on its
#   marginal's side (`.comp_marginal_sec_clash()`);
# - its design area overlaps another's, or spans several rows or columns
#   and the cell is freed or has marginal plots (`.comp_area_apart()`).
# A faceted cell whose panel grid does not line up with its neighbours'
# (`.comp_grid_odd()`) stays aligned, its panels collapsed into one panel
# area in the directions they do not line up (`.comp_cell_collapse()`).
.comp_cell_modes <- function(comp) {
  modes <- vapply(
    seq_along(comp@plots),
    function(i) {
      p <- comp@plots[[i]]
      if (S7::S7_inherits(p, Spacer)) {
        return("empty")
      }
      if (!S7::S7_inherits(p, PlotSpec) || .free_panel(comp, i)) {
        return("opaque")
      }
      locked <- !length(p@layers) ||
        .coord_of(p)@kind %in% c("polar", "sf") ||
        .has_sf_layer(p) ||
        .aspect_locked(p) ||
        (!is.null(p@marginal) && any(.free_own(comp, i)))
      if (locked) "opaque" else "aligned"
    },
    character(1)
  )
  modes[modes == "aligned" & .comp_area_apart(comp)] <- "opaque"
  al <- which(modes == "aligned")
  modes[al[.comp_marginal_sec_clash(comp, al)]] <- "opaque"
  modes
}

# Which cells of composition `comp` cannot merge their tracks with the grid's,
# by their `design` areas: areas that overlap another, which are drawn over each
# other in order, and an area spanning more than one row or column whose cell
# frees a label or an axis's space (`free(type = "label")`, `"space"`), whose
# own tracks would not stay inside the grid's, or has marginal plots
# (`add_marginal()`), whose flexible tracks beside its panel the spanning panel
# cannot share. Each such cell is a block over its whole area, gaps included. A
# spanning cell freed with `type = "panel"` on some sides aligns on the others.
# Another spanning area aligns, its panel over the panel tracks of every row and
# column it covers, as patchwork lays a spanning plot (`.comp_cell_tracks()`).
# Returns a logical vector over the cells (all FALSE without a design).
.comp_area_apart <- function(comp) {
  n <- length(comp@plots)
  if (is.null(comp@design)) {
    return(logical(n))
  }
  a <- lapply(seq_len(n), .comp_cell_area, comp = comp)
  span <- vapply(
    seq_len(n),
    function(i) {
      p <- comp@plots[[i]]
      (a[[i]]$rs > 1L || a[[i]]$cs > 1L) &&
        ((i <= length(comp@free) && any(comp@free[[i]] != "panel")) ||
          (S7::S7_inherits(p, PlotSpec) && !is.null(p@marginal)))
    },
    NA
  )
  hit <- function(e, f) {
    e$r <= f$r + f$rs - 1L &&
      f$r <= e$r + e$rs - 1L &&
      e$c <= f$c + f$cs - 1L &&
      f$c <= e$c + e$cs - 1L
  }
  over <- vapply(
    seq_len(n),
    function(i) {
      any(vapply(seq_len(n)[-i], function(j) hit(a[[i]], a[[j]]), NA))
    },
    NA
  )
  span | over
}

# The cells of composition `comp` whose areas (`.comp_cell_area()`) cover
# composition column `k` (`dir = "col"`) or row `k` (`"row"`): those whose
# tracks merge there (`.comp_merge_tracks()`). A cell outside a design
# covers one row and one column.
.comp_cells_in <- function(comp, dir, k) {
  which(vapply(
    seq_along(comp@plots),
    function(i) {
      a <- .comp_cell_area(comp, i)
      if (dir == "col") {
        a$c <= k && k < a$c + a$cs
      } else {
        a$r <= k && k < a$r + a$rs
      }
    },
    NA
  ))
}

# Which cells of `comp`, aligned by their `modes` (`.comp_cell_modes()`), have a
# panel grid that does not line up with their neighbours'? The aligned cells'
# tracks merge by id and number (`.comp_merge_tracks()`), so their panels line
# up when the aligned cells of a composition row have as many panel rows, and
# those of a composition column as many panel columns: a faceted cell aligns
# then, its panel tracks merged with its neighbours' like any other. With
# different counts a panel would span part of another's tracks, so in each
# composition row (and column) the count most of its aligned cells have stays
# aligned panel by panel, a tie going to the smallest count (a faceted plot's
# panels collapse into one panel area, where a plain one beside it would align
# with nothing), and the cells with another count are left out
# (`.comp_cell_collapse()`). A composition row holding a cell with a top
# marginal plot (`add_marginal()`, one panel only), or a column holding one
# with a right marginal, keeps that cell's count there: the marginal is a
# flexible track above (beside) its panel, which a panel area collapsed in
# that direction could not hold, so its faceted neighbours collapse instead.
# In the other direction the marginal adds no track and the cell counts as
# any other. Leaving a cell out of a row can change its column's count, so
# the rule runs until no cell moves. A cell left out whose kept
# row-mates and column-mates all have its counts (or that has none left) then
# aligns again, one at a time, until none does. A cell whose design area spans
# several rows (columns) shares no panel row (column) with its neighbours, its
# panel covering theirs (`.comp_cell_tracks()`), so it counts in neither rule
# that way. Returns a logical vector over the cells, TRUE for a cell left out,
# with attribute `collapse`: per direction (rows `"row"`, panel rows across a
# composition row, and `"col"`) and cell, whether a cell left out has another
# count there than the cells kept beside it or, where none is kept there, than
# the other cells left out beside it.
.comp_grid_odd <- function(comp, modes) {
  odd <- logical(length(modes))
  collapse <- matrix(
    FALSE,
    2L,
    length(modes),
    dimnames = list(c("row", "col"), NULL)
  )
  attr(odd, "collapse") <- collapse
  al <- which(modes == "aligned")
  if (length(al) < 2L) {
    return(odd)
  }
  # each aligned cell's panel grid (1 x 1 unfaceted)
  dims <- vapply(
    comp@plots[al],
    function(p) {
      if (is.null(p@facet)) {
        c(1, 1)
      } else {
        as.numeric(unlist(.facet_assign(p)[c("R", "C")]))
      }
    },
    numeric(2)
  )
  cell <- vapply(al, function(i) unlist(.comp_cell(i, comp)), numeric(2))
  # (a spanning cell's panel rows, or columns, merge with none)
  span <- vapply(
    al,
    function(i) {
      a <- .comp_cell_area(comp, i)
      c(a$rs > 1L, a$cs > 1L)
    },
    logical(2)
  )
  # (per direction, whether a cell's marginal adds a flexible track there:
  # a top marginal a row, across a composition row; a right one a column)
  marg <- vapply(
    comp@plots[al],
    function(p) {
      sd <- if (is.null(p@marginal)) "" else p@marginal@sides
      c(grepl("t", sd, fixed = TRUE), grepl("r", sd, fixed = TRUE))
    },
    logical(2)
  )
  keep <- rep(TRUE, length(al))
  repeat {
    moved <- FALSE
    for (d in 1:2) {
      # (panel rows across a composition row, panel columns down a column)
      for (k in unique(cell[d, keep & !span[d, ]])) {
        in_k <- which(keep & !span[d, ] & cell[d, ] == k)
        v <- dims[d, in_k]
        n <- table(v)
        win <- if (any(marg[d, in_k])) {
          dims[d, in_k[marg[d, in_k]][1]]
        } else {
          min(as.numeric(names(n)[n == max(n)]))
        }
        out <- in_k[v != win]
        if (length(out)) {
          keep[out] <- FALSE
          moved <- TRUE
        }
      }
    }
    if (!moved) break
  }
  # (a cell left out that clashes with no kept neighbour any more)
  repeat {
    back <- FALSE
    for (j in which(!keep)) {
      fits <- vapply(
        1:2,
        function(d) {
          mates <- which(keep & !span[d, ] & cell[d, ] == cell[d, j])
          span[d, j] || all(dims[d, mates] == dims[d, j])
        },
        NA
      )
      if (all(fits)) {
        keep[j] <- TRUE
        back <- TRUE
      }
    }
    if (!back) break
  }
  # (the directions a cell left out clashes with the cells kept beside it,
  # or, where none is kept there, with the other cells left out beside it)
  for (j in which(!keep)) {
    for (d in 1:2) {
      beside <- !span[d, ] & cell[d, ] == cell[d, j] & seq_along(keep) != j
      mates <- which(keep & beside)
      if (!length(mates)) {
        mates <- which(beside)
      }
      collapse[d, al[j]] <- !span[d, j] && any(dims[d, mates] != dims[d, j])
    }
  }
  odd[al[!keep]] <- TRUE
  attr(odd, "collapse") <- collapse
  odd
}

# Per cell of composition `comp`, aligned by their `modes`
# (`.comp_cell_modes()`), the directions (`col`, `row`) in which its
# panels collapse into one panel area: those in which its panel grid does
# not line up with the panel grids of the cells beside it
# (`.comp_grid_odd()`). In such a direction it merges only its first panel
# track and its tracks before its first panel and after its last
# (`.comp_cell_tracks()`), as a spanning cell does, so its whole panel
# area lines up with its neighbours' panels, its first strip merged as a
# track above or beside them; its strips, axes and spacing between its
# panels stay inside that area. All FALSE for the other cells.
.comp_cell_collapse <- function(comp, modes) {
  co <- attr(.comp_grid_odd(comp, modes), "collapse")
  lapply(seq_along(modes), function(i) {
    c(col = co[["col", i]], row = co[["row", i]])
  })
}

# Is the composition placed on the shared aligned grid? Every composition
# is, its cells that cannot share their neighbours' tracks blocks of the
# grid (`.comp_cell_modes()`), but a plot with insets and nothing else
# (`.comp_plot_path()`), which is drawn as that plot. Insets over a
# composition of several cells are drawn over the whole figure after the
# grid (`.draw_composition()`), so they leave the cells aligned; a cell
# that is a plot with insets aligns its plot like any cell, its insets drawn
# over it (`.comp_overlays()`), and so does the plot of a composition of
# one plot with insets and labels of its own.
.comp_alignable <- function(comp) {
  length(comp@plots) > 0L && !.comp_plot_path(comp)
}

# Is composition `comp` a plot with insets and nothing of its own (no
# design, figure labels, tags or theme): `inset(p, x)`? It is drawn as that
# plot, its insets aligned to the plot's panels or plot area placed inside
# its layout and the rest over its whole box (`.draw_inset_plot()`), on a
# page or on a block of an aligned parent.
.comp_plot_path <- function(comp) {
  S7::S7_inherits(comp, PlotComposition) &&
    length(comp@plots) == 1L &&
    S7::S7_inherits(comp@plots[[1]], PlotSpec) &&
    length(comp@insets) > 0L &&
    is.null(comp@design) &&
    !length(Filter(Negate(is.null), comp@labels)) &&
    is.null(comp@tag) &&
    is.null(comp@theme)
}

# Draw plot-with-insets composition `comp` (`.comp_plot_path()`) into the
# current viewport, whose size is `box_mm` (mm, NULL when unknown): its
# plot laid out on the box with the insets aligned to its panels or plot
# area (`.comp_insets_in_plot()`) placed inside its layout, and the rest
# over the whole box, behind it or over it. `scopes` holds the insets'
# scopes and `ctx` is the compile context they draw in. `plan_of(insets)`
# gives the plot's plan solved with those insets; by default the plot is
# built (in scope `plot_scope`) and solved on the box, as on a page of its
# own.
.draw_inset_plot <- function(
  scene,
  comp,
  box_mm,
  scopes,
  ctx,
  plan_of = NULL,
  plot_scope = NULL
) {
  aligned <- .comp_insets_in_plot(comp)
  full <- which(!aligned)
  plot_insets <- if (any(aligned)) {
    list(
      insets = comp@insets,
      which = which(aligned),
      box_mm = box_mm,
      scopes = scopes
    )
  }
  if (is.null(plan_of)) {
    page <- if (!is.null(box_mm) && all(is.finite(box_mm))) box_mm / 25.4
    plan_of <- function(insets) {
      build <- .plan_build(
        comp@plots[[1]],
        plot_scope %||% .scope_root(),
        ctx,
        page = page,
        fit = list(page = .comp_inset_fit_page(comp, box_mm))
      )
      .plan_solve(build, page = page, insets = insets)
    }
  }
  # (laid out in a grid of one cell, as every composition's cells are)
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      layout = vellum::vl_grid_layout(
        vellum::vl_unit(1, "null"),
        vellum::vl_unit(1, "null")
      )
    )
  )
  scene <- .draw_insets(
    scene,
    comp,
    on_top = FALSE,
    box_mm = box_mm,
    which = full,
    scopes = scopes,
    ctx = ctx
  )
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(row = 1, col = 1, rowspan = 1, colspan = 1)
  )
  scene <- .draw_planned(scene, plan_of(plot_insets), insets = plot_insets)
  scene <- vellum::vl_pop(scene)
  scene <- .draw_insets(
    scene,
    comp,
    on_top = TRUE,
    box_mm = box_mm,
    which = full,
    scopes = scopes,
    ctx = ctx
  )
  vellum::vl_pop(scene)
}

# The box (inches) the date breaks of the plot of plot-with-insets
# composition `comp` fit to when it is drawn on a box of `box_mm` (mm): the
# box, on whole pixels when it is the composition's own page; NULL when
# unknown.
.comp_inset_fit_page <- function(comp, box_mm) {
  if (is.null(box_mm) || !all(is.finite(box_mm))) {
    return(NULL)
  }
  own <- c(comp@width, comp@height)
  if (isTRUE(all.equal(unname(box_mm), own * 25.4))) {
    box_mm <- .px_page(own, comp@dpi) * 25.4
  }
  pmax(box_mm, 0) / 25.4
}

# Is cell `p` of a composition an overlay cell: a composition of one plot
# with insets (`inset()`) and nothing of its own besides (no design,
# figure labels, tags, theme or freed cell, and its plot's legend given up
# to its parent as a nested one's is)? Its plot can take its place in the
# grid, its insets drawn over it once the grid is solved. An inset drawn
# behind its plot (`on_top = FALSE`) keeps the cell a nested composition:
# laid out on its own, the plot's background hides it, as on a lone plot,
# where an aligned cell draws no background of its own.
.comp_overlay_cell <- function(p) {
  S7::S7_inherits(p, PlotComposition) &&
    length(p@plots) == 1L &&
    S7::S7_inherits(p@plots[[1]], PlotSpec) &&
    length(p@insets) > 0L &&
    is.null(p@design) &&
    !length(Filter(Negate(is.null), p@labels)) &&
    is.null(p@tag) &&
    is.null(p@theme) &&
    !length(p@free) &&
    identical(p@guides, "collect") &&
    all(vapply(p@insets, function(ins) isTRUE(ins$on_top), NA))
}

# Composition `comp` (with its scope `scope`, `.comp_scope()`) with each
# overlay cell (`.comp_overlay_cell()`) whose plot aligns replaced by that
# plot, and the insets drawn over those cells: `list(comp, scope,
# overlays)`, `overlays` one entry per cell, NULL or `list(insets, scopes)`
# (the cell's insets and their scopes). The insets are overlays on the
# solved grid (`.comp_draw_overlays()`), so they never move the alignment.
# An overlay cell whose plot would be a block (aspect-locked, freed, a
# panel grid out of line) stays a nested composition, laid out with its
# insets on its block. Dropping one can change its neighbours' modes, so
# the choice runs until every replaced cell aligns.
.comp_overlays <- function(comp, scope = NULL) {
  n <- length(comp@plots)
  overlays <- vector("list", n)
  cand <- which(vapply(comp@plots, .comp_overlay_cell, NA))
  while (length(cand)) {
    un <- comp
    for (i in cand) {
      un@plots[[i]] <- comp@plots[[i]]@plots[[1]]
    }
    modes <- .comp_cell_modes(un)
    ok <- modes[cand] == "aligned"
    if (all(ok)) {
      break
    }
    cand <- cand[ok]
  }
  for (i in cand) {
    cell <- comp@plots[[i]]
    sc <- scope$plots[[i]]
    overlays[[i]] <- list(insets = cell@insets, scopes = sc$insets)
    comp@plots[[i]] <- cell@plots[[1]]
    if (!is.null(scope)) {
      scope$plots[i] <- list(sc$plots[[1]])
    }
  }
  # (a composition of one plot with insets and labels of its own draws
  # the insets aligned to its plot's panels or plot area over that plot
  # too; those over the whole figure stay its own)
  single <- n == 1L && length(comp@insets) > 0L
  if (single) {
    own <- which(vapply(
      comp@insets,
      function(ins) !identical(ins$align_to %||% "full", "full"),
      NA
    ))
    if (length(own)) {
      overlays[[1]] <- list(
        insets = c(overlays[[1]]$insets, comp@insets[own]),
        scopes = c(overlays[[1]]$scopes, scope$insets[own])
      )
      comp@insets <- comp@insets[-own]
      if (!is.null(scope)) {
        scope$insets <- scope$insets[-own]
      }
    }
  }
  list(comp = comp, scope = scope, overlays = overlays, single = single)
}

# Which of the aligned `cells` of `comp` are marginal cells whose
# composition row also has a secondary x axis on the top marginal's side,
# or whose column a secondary y axis on the right marginal's side? The
# merged grid puts each kind of track on one side of the other
# (`.TRACK_ORDER`): the marginal next to its panel, the secondary axis
# outside it, so the neighbour's secondary axis would float the marginal's
# size away from its panel (and the other order detaches the marginal).
# Such a marginal cell takes a block of the grid, where it keeps its own
# tracks. Returns a logical vector over `cells`.
.comp_marginal_sec_clash <- function(comp, cells = seq_along(comp@plots)) {
  side <- lapply(comp@plots[cells], function(p) {
    m <- p@marginal
    sec <- vapply(
      Filter(function(s) !is.null(.sec_axis_of(s)), p@scales),
      function(s) s@aesthetic,
      character(1)
    )
    c(
      top = !is.null(m) && grepl("t", m@sides, fixed = TRUE),
      right = !is.null(m) && grepl("r", m@sides, fixed = TRUE),
      x2 = "x" %in% sec,
      y2 = "y" %in% sec
    )
  })
  out <- logical(length(cells))
  if (!length(cells)) {
    return(out)
  }
  cell <- lapply(cells, .comp_cell, comp = comp)
  for (by in list(c("r", "top", "x2"), c("c", "right", "y2"))) {
    g <- vapply(cell, `[[`, numeric(1), by[1])
    marg <- vapply(side, `[[`, NA, by[2])
    sec <- vapply(side, `[[`, NA, by[3])
    for (k in unique(g)) {
      in_k <- g == k
      if (any(sec[in_k])) {
        out <- out | (in_k & marg)
      }
    }
  }
  out
}

# Does a plot lock its panel's aspect (`coord_fixed()`, a Venn diagram, a
# theme `aspect.ratio`)? The shared grid gives every cell in a row / column the
# same panel track, so it would stretch such a panel to the track's shape (a
# Venn's circles drew as ellipses). Rather than letterbox the panel
# inside the shared tracks -- which would break the alignment the grid is for
# anyway -- these cells are blocks of the grid, laid out as plots on their
# areas, which keep the aspect inside, as polar and sf cells do.
.aspect_locked <- function(p) {
  identical(.coord_of(p)@kind, "fixed") ||
    !is.null(.resolve_theme(.theme_of(p))[["aspect.ratio"]])
}

# The plans of an aligned composition's cells, each with its cell's scope
# from the composition's `scope` (`.comp_scope()`), measured in compile
# context `ctx`: `list(plans, guides)`. Each cell is built once and laid out
# on no box (`.plan_plot(solve = FALSE)`); the composition solves the grid.
# A composition collecting its legends (`guides = "collect"`) pools its
# cells' outside legends (`guides`, `.pool_guides()`) as their plans place
# them (`.build_outside_guides()`, which reads them as the plan on no box
# places them without laying the cell out twice), and lays each cell out
# without the ones it gave up. `page` is the box (inches) the composition is
# drawn into, its own size when NULL; each cell is built for its share of it
# (`.comp_build_pages()`), its date breaks fitted to that share less the
# figure's bands (`.comp_fit_pages()`). A cell whose breaks were fitted is
# built again once the collected legend is known, for the box the legend
# leaves it, unless the composition gives its legend up (`place$up`) to a
# parent that places it. `place` is the composition's placement
# (`.comp_place()`), whose trim the fit boxes take.
.comp_plans <- function(
  comp,
  scope = NULL,
  ctx,
  page = NULL,
  place = .comp_place()
) {
  page <- page %||% c(comp@width, comp@height)
  pages <- .comp_build_pages(comp, page)
  rt0 <- .resolve_theme(.comp_figure_theme(comp))
  box_mm <- if (.known_page(page)) page * 25.4
  up <- isTRUE(place$up)
  fit_pages <- .comp_fit_pages(comp, box_mm, rt0, place = place)
  modes <- .comp_cell_modes(comp)
  # (the directions a faceted cell's panels collapse in)
  collapse <- .comp_cell_collapse(comp, modes)
  # (a nested plot with insets, `.comp_plot_path()`, is a block of its
  # plot, its insets drawn with it, `.comp_block_draw()`: its plot is
  # built here and gives its legends up as an opaque cell's do, unless
  # it keeps them, `guides = "keep"`)
  inset_plot <- vapply(comp@plots, .comp_plot_path, NA)
  nested <- vapply(comp@plots, S7::S7_inherits, NA, PlotComposition) &
    !inset_plot
  plot_of <- function(i) {
    p <- comp@plots[[i]]
    if (inset_plot[[i]]) p@plots[[1]] else p
  }
  scope_of <- function(i) {
    sc <- scope$plots[[i]]
    if (inset_plot[[i]]) sc$plots[[1]] else sc
  }
  gives <- function(i) {
    !inset_plot[[i]] || identical(comp@plots[[i]]@guides, "collect")
  }
  collect <- identical(comp@guides, "collect")
  n <- length(comp@plots)
  builds <- vector("list", n)
  # (the messages of the warnings and messages each cell's first build
  # raised, which a build after the solve does not repeat)
  seen <- vector("list", n)
  given <- vector("list", n)
  outside <- if (collect) vector("list", n)
  for (i in seq_len(n)) {
    if (nested[[i]]) {
      # (a nested composition that collects gives its collected legend up
      # to this one, `.comp_collect_up()`, built for its share of the page)
      if (collect) {
        given[i] <- list(.comp_collect_up(
          comp@plots[[i]],
          scope$plots[[i]],
          ctx,
          box_mm = if (!is.null(pages[[i]])) pages[[i]] * 25.4,
          block = TRUE
        ))
        outside[i] <- list(given[[i]]$guides)
      }
      next
    }
    if (identical(modes[[i]], "empty")) {
      next
    }
    so_far <- if (collect) unname(.pool_guides(outside[seq_len(i - 1L)]))
    first <- .comp_conditions_seen(.plan_build(
      plot_of(i),
      scope_of(i) %||% .scope_root(),
      ctx,
      page = pages[[i]],
      fit = .comp_fit_guess(
        comp,
        box_mm,
        rt0,
        so_far,
        place,
        fit_pages[[i]],
        i,
        room = !up
      )
    ))
    builds[i] <- list(first$value)
    seen[[i]] <- first$seen
    if (collect && gives(i)) {
      outside[i] <- list(.build_outside_guides(builds[[i]]))
    }
  }
  guides <- if (collect) .pool_guides(outside) else list()
  keys_of <- function(i) if (collect) vapply(outside[[i]], .guide_key, "")
  # (only a cell whose date breaks were fitted is built again, and a
  # block of an aligned parent only for its block)
  fitted <- vapply(builds, function(b) isTRUE(b$ctx$fit_read$yes), NA)
  # (an aligned cell's panel is fitted again below to the share the grid
  # gives it, the collected legend in place, when the composition places
  # its legend and its box is known)
  on_grid <- !up && !is.null(box_mm)
  aligned <- modes == "aligned" & !nested & !inset_plot
  if (length(guides) && any(fitted) && !isTRUE(place$block)) {
    if (on_grid) {
      fit_pages <- .comp_fit_pages(comp, box_mm, rt0, unname(guides), place)
    }
    builds <- lapply(seq_along(builds), function(i) {
      if (on_grid && aligned[[i]]) {
        return(builds[[i]])
      }
      .comp_refit(
        builds[[i]],
        plot_of(i),
        scope_of(i),
        ctx,
        pages[[i]],
        list(page = fit_pages[[i]], collected = keys_of(i))
      )
    })
  }
  plan_of <- function(i, build = builds[[i]]) {
    keys <- keys_of(i)
    if (nested[[i]]) {
      return(.comp_nested_plan(
        comp@plots[[i]],
        given[[i]],
        scope$plots[[i]],
        ctx
      ))
    }
    pl <- if (identical(modes[[i]], "aligned")) {
      .comp_cell_across(
        .plan_solve(build, collected = keys, solve = FALSE),
        pages[[i]]
      )
    } else {
      .comp_block_plan(build, keys)
    }
    if (inset_plot[[i]]) {
      pl$insets <- list(
        comp = comp@plots[[i]],
        scopes = scope$plots[[i]]$insets
      )
    }
    # (to build it again for the box it is drawn on: a block's,
    # `.comp_block_draw()`, or a nested composition's, `.comp_nested_refit()`)
    # (and its `free()` settings, side -> type, which the merge and the
    # drawn axis titles read, `.comp_free_space()`, `.comp_title_nudge()`)
    if (identical(modes[[i]], "aligned")) {
      pl$collapse <- collapse[[i]]
    }
    pl$cell <- list(
      plot = plot_of(i),
      scope = scope_of(i),
      ctx = ctx,
      page = pages[[i]],
      keys = keys,
      free = if (i <= length(comp@free)) comp@free[[i]]
    )
    pl
  }
  plans <- lapply(seq_along(builds), plan_of)
  # An aligned cell whose date breaks were fitted is built again for the
  # panel the grid gives it (`.comp_grid_fit_pages()`): the merge shares
  # the panel tracks out by `widths` / `heights` once every cell's axis
  # tracks are taken, not the cells' whole boxes.
  refit <- which(fitted & aligned)
  if (on_grid && length(refit) && !isTRUE(place$block)) {
    figguides <- if (collect) guides else list()
    grid_pages <- .comp_grid_fit_pages(
      comp,
      plans,
      rt0,
      figguides,
      box_mm,
      place
    )
    for (i in refit) {
      # (a cell whose breaks hold on the grid's box keeps its build)
      terms <- .comp_fit_terms(
        builds[[i]],
        grid_pages[[i]] %||% fit_pages[[i]],
        keys_of(i),
        attr(grid_pages, "panel")[[i]]
      )
      if (is.null(terms)) {
        next
      }
      build <- .comp_refit(
        builds[[i]],
        plot_of(i),
        scope_of(i),
        ctx,
        pages[[i]],
        terms
      )
      if (!identical(build, builds[[i]])) {
        builds[[i]] <- build
        plans[[i]] <- plan_of(i)
      }
    }
    # The grid those boxes came from is provisional, and each pick was
    # judged on the panel its own layout of the box gives it: the solve's
    # end-tick spacer and drops can leave the drawn panel about a
    # millimetre longer, which near a threshold leaves a cell fewer date
    # labels than its drawn panel holds. Once solved, the composition asks
    # again of each such cell (`redo()`, `.comp_solve_refit()`).
    redo <- function(drawn) {
      again <- integer()
      out <- plans
      for (i in refit) {
        d <- .comp_fit_drawn(builds[[i]], drawn[[i]])
        if (is.null(d)) {
          next
        }
        old <- builds[[i]]$ctx$layout$fit
        build <- .comp_refit(
          builds[[i]],
          plot_of(i),
          scope_of(i),
          ctx,
          pages[[i]],
          list(
            page = old$page,
            collected = keys_of(i),
            shift = (old$shift %||% c(0, 0)) + d
          ),
          seen = seen[[i]]
        )
        if (!identical(build, builds[[i]])) {
          out[[i]] <- plan_of(i, build)
          again <- c(again, i)
        }
      }
      if (length(again)) {
        structure(out, again = again)
      }
    }
    return(list(plans = plans, guides = guides, redo = redo))
  }
  list(plans = plans, guides = guides)
}

# The least difference (mm) between a date cell's drawn panel and the one
# its breaks were fitted to that asks its breaks again after the solve
# (`.comp_solve_refit()`), as `.comp_fit_terms()` keeps a build for a box
# that differs by less.
.FIT_REDO_MM <- 0.5

# The shift (mm, w / h) build `build` is fitted again with for its drawn
# panel `drawn` (mm, w / h), or NULL to keep it: each date axis it fitted
# (`.fit_record()`) whose drawn panel is longer than the one the fit gave
# its breaks by `.FIT_REDO_MM` or more picks again with its panel longer
# by the difference, and shifts there only when that picks other breaks.
# A drawn panel shorter than the fit's thins the labels the drawer finds
# colliding, as a lone plot's does.
.comp_fit_drawn <- function(build, drawn) {
  picks <- build$ctx$fit_read$picks
  if (
    !length(picks) ||
      is.null(drawn) ||
      !all(is.finite(drawn)) ||
      !.known_page(build$ctx$layout$fit$page)
  ) {
    return(NULL)
  }
  prev <- .ctx_bind(build$ctx)
  on.exit(.ctx_bind(prev), add = TRUE)
  d <- c(0, 0)
  for (p in picks) {
    if (!is.function(p$panel) || is.null(p$side)) {
      next
    }
    k <- p$side
    # (a pick that fitted with its end labels off the panel bounds its
    # panel from below: where even that bound asks for no other breaks,
    # the panel is not laid out again)
    low <- if (is.function(p$panel_low)) p$panel_low() else NA_real_
    if (is.finite(low)) {
      most <- drawn[[k]] - low
      if (!isTRUE(most >= .FIT_REDO_MM)) {
        next
      }
      far <- p$again(replace(c(0, 0), k, most))
      if (identical(as.numeric(far$breaks), as.numeric(p$breaks))) {
        next
      }
    }
    longer <- drawn[[k]] - p$panel()
    if (!isTRUE(longer >= .FIT_REDO_MM)) {
      next
    }
    dk <- replace(c(0, 0), k, longer)
    again <- p$again(dk)
    if (
      !identical(as.numeric(again$breaks), as.numeric(p$breaks)) ||
        !identical(as.character(again$labels), as.character(p$labels))
    ) {
      d[[k]] <- longer
    }
  }
  if (any(d != 0)) d
}

# Do the date breaks of build `build` hold on its drawn panel `drawn` (mm,
# w / h): is no drawn panel shorter than the one its fit gave its breaks
# by `.FIT_REDO_MM` or more? So a cell fitted again for its drawn panel
# (`.comp_solve_refit()`) keeps that build only where its new labels fit
# the panel they are drawn on.
.comp_fit_holds <- function(build, drawn) {
  picks <- build$ctx$fit_read$picks
  if (!length(picks) || is.null(drawn) || !all(is.finite(drawn))) {
    return(TRUE)
  }
  prev <- .ctx_bind(build$ctx)
  on.exit(.ctx_bind(prev), add = TRUE)
  for (p in picks) {
    if (is.function(p$panel) && !is.null(p$side)) {
      if (isTRUE(drawn[[p$side]] - p$panel() <= -.FIT_REDO_MM)) {
        return(FALSE)
      }
    }
  }
  TRUE
}

# The value of `expr` (`value`) and the messages of the warnings and
# messages it raised (`seen`), which go on as they are.
.comp_conditions_seen <- function(expr) {
  h <- .comp_hold(expr, muffle = FALSE)
  list(value = h$value, seen = vapply(h$conds, conditionMessage, ""))
}

# The value of `expr` (`value`) and the warnings and messages it raised
# (`conds`, in order), held back from the caller unless `muffle` is FALSE.
.comp_hold <- function(expr, muffle = TRUE) {
  got <- new.env(parent = emptyenv())
  got$conds <- list()
  keep <- function(cnd, restart) {
    got$conds[[length(got$conds) + 1L]] <- cnd
    if (muffle) invokeRestart(restart)
  }
  value <- withCallingHandlers(
    expr,
    warning = function(w) keep(w, "muffleWarning"),
    message = function(m) keep(m, "muffleMessage")
  )
  list(value = value, conds = got$conds)
}

# Raise the warnings and messages `conds` (`.comp_hold()`) again, in order.
.comp_raise <- function(conds) {
  for (cnd in conds) {
    if (inherits(cnd, "warning")) warning(cnd) else message(cnd)
  }
}

# Is aligned cell plan `pl`, placed in the grid as `gm`, one whose drawn
# panel the date-break fit can be asked about after the solve
# (`.comp_solve_refit()`)? Its fit gives the length of one panel, so its
# panels must share one length along each side: a block, a cell whose
# panels collapse into a panel area (spanning, mismatched or partly freed)
# and a faceted cell with panels of free size are left as fitted.
.comp_refit_panel_one <- function(pl, gm) {
  if (.comp_block(pl) || is.null(pl$lay) || any(gm$region$collapsed)) {
    return(FALSE)
  }
  same <- function(units, at) {
    w <- .unit_parts(units)$weight[at]
    length(unique(w)) <= 1L
  }
  same(pl$lay$widths, pl$lay$panel_col) &&
    same(.lay_heights(pl$lay), pl$lay$panel_row)
}

# The aligned composition solved by `run(plans)` (`.comp_solve()`), its
# date cells asked once more for the panels the solve gave them: `redo`
# (from `.comp_plans()`) gets each cell's drawn panel (mm, w / h, on the
# `page` in inches) and returns the plans with the cells whose breaks
# change there built again (their indices as attribute `again`), or NULL.
# Then the composition is solved again from those plans, once and never
# more, and that solve stands when every rebuilt cell's new breaks hold on
# the panel it now draws (`.comp_fit_holds()`). The warnings, messages and
# collected drops (in the compile context `ctx`) of the solve that does
# not stand are set aside; those of the one that does are raised as they
# came.
.comp_solve_refit <- function(run, plans, redo, page, ctx) {
  coll <- ctx$overrun
  fields <- c("dropped", "still", "where", "caps")
  # (a solve with its conditions held back and the drops it collected)
  held <- function(plans) {
    before <- if (!is.null(coll)) mget(fields, envir = coll)
    h <- .comp_hold(run(plans))
    after <- if (!is.null(coll)) mget(fields, envir = coll)
    if (!is.null(coll)) {
      list2env(before, envir = coll)
    }
    list(solved = h$value, conds = h$conds, after = after)
  }
  stand <- function(h) {
    if (!is.null(coll)) {
      list2env(h$after, envir = coll)
    }
    .comp_raise(h$conds)
    h$solved
  }
  drawn_of <- function(solved) {
    one <- .comp_null_mm(solved$glo, solved$m, page)
    if (!all(is.finite(one)) || !all(one > 0)) {
      return(NULL)
    }
    grid_mm <- .comp_grid_mm(solved$glo, one)
    lapply(seq_along(solved$plans), function(i) {
      if (.comp_refit_panel_one(solved$plans[[i]], solved$glo$map[[i]])) {
        unname(.comp_cell_panel_mm(solved$glo, i, grid_mm, "panel"))
      }
    })
  }
  first <- held(plans)
  drawn <- drawn_of(first$solved)
  if (is.null(drawn)) {
    return(stand(first))
  }
  # (the warnings only the cells' new builds raise count with the second
  # solve)
  rebuilt <- .comp_hold(redo(drawn))
  again <- rebuilt$value
  if (is.null(again)) {
    return(stand(first))
  }
  second <- held(again)
  second$conds <- c(rebuilt$conds, second$conds)
  drawn2 <- drawn_of(second$solved)
  holds <- !is.null(drawn2) &&
    all(vapply(
      attr(again, "again"),
      function(i) .comp_fit_holds(again[[i]]$build, drawn2[[i]]),
      NA
    ))
  stand(if (holds) second else first)
}

# Aligned cell plan `pl`, laid out on no page, with the most a guide laid
# out across its legend beside the panels may take of the width
# (`pl$legend_across`, `.build_layout()`): `.LEGEND_SPLIT_MAX_SHARE` of its
# share of the composition's page, `page` (inches, `.comp_build_pages()`),
# as a lone plot's takes of its page (`.legend_across_mm()`). Laid out again
# only when such a guide sits beside its panels; unchanged on no page.
.comp_cell_across <- function(pl, page) {
  if (is.null(page) || !is.finite(page[1])) {
    return(pl)
  }
  pl$legend_across <- .legend_across_mm(page[1], pl$rt, "w")
  g <- .legend_groups(pl$guides, pl$rt)
  side <- c(g$left, g$right)
  m <- .legend_metrics(pl$rt)
  if (
    !length(side) ||
      !any(vapply(.guides_directed(side, m, "vertical"), .guide_horizontal, NA))
  ) {
    return(pl)
  }
  .plan_relayout(pl)
}

# The block plan of a nested composition `comp` (`.comp_block_plan()`):
# it keeps the composition, its scope `scope` and the compile context `ctx`
# to lay it out on its block once the grid is solved
# (`.comp_block_draw()`), and its placement when it gave its collected
# legend up to its parent (`up`, `.comp_collect_up()`, NULL when it did
# not).
.comp_nested_plan <- function(comp, up, scope, ctx) {
  pl <- .comp_block_plan(NULL)
  pl$drawn <- TRUE
  pl$nested <- comp
  pl$place <- up$place
  pl$scope <- scope
  pl$ctx <- ctx
  pl$interactive <- isTRUE(up$interactive)
  pl
}

# Does cell plan `pl` declare an interaction (its plot, or the cells of a
# nested composition that gave its collected legend up)?
.comp_plan_interactive <- function(pl) {
  isTRUE(pl$interactive) || (!is.null(pl$spec) && .spec_interactive(pl$spec))
}

# The plan an opaque or empty cell (`.comp_cell_modes()`) takes in the
# aligned grid: a block, whose only tracks are one panel column and one
# panel row (`null` 1, `.comp_merge_tracks()`), so it takes its share of
# the grid and the area of its composition row and column. `build` is an
# opaque cell's build (`.plan_build()`), NULL for an empty one; `keys` the
# guides its composition collected from it, which its own plan, solved on
# the block once the grid is solved, leaves out (`.comp_block_solve()`).
.comp_block_plan <- function(build, keys = NULL) {
  one <- vellum::vl_unit(1, "null")
  lay <- list(
    widths = one,
    heights = one,
    panel_col = 1L,
    panel_row = 1L,
    R = 1L,
    C = 1L,
    ylabels_col = NA_integer_,
    xlabels_row = NA_integer_,
    ytitle_col = NA_integer_,
    xtitle_row = NA_integer_,
    y2labels_col = NA_integer_,
    y2title_col = NA_integer_,
    x2labels_row = NA_integer_,
    x2title_row = NA_integer_,
    wrapstrip_row = NA_integer_,
    colstrip_row = NA_integer_,
    rowstrip_col = NA_integer_,
    marg_top_row = NA_integer_,
    marg_right_col = NA_integer_,
    legend_cols = c(left = NA_integer_, right = NA_integer_),
    legend_rows = c(top = NA_integer_, bottom = NA_integer_),
    tag_row = NA_integer_,
    title_row = NA_integer_,
    subtitle_row = NA_integer_,
    caption_row = NA_integer_,
    respect = FALSE
  )
  list(
    block = TRUE,
    drawn = !is.null(build),
    build = build,
    collected = keys,
    spec = build$spec,
    lay = lay,
    tracks = .plan_tracks(lay),
    guides = list(),
    rt = build$rt %||% .resolve_theme(.theme_auto())
  )
}

# Is cell plan `pl` an opaque or empty block (`.comp_block_plan()`)?
.comp_block <- function(pl) isTRUE(pl$block)

# The area of block cell `i` in the solved grid `glo`: its composition
# column's tracks (`cols`, first and last) by its composition row's
# (`rows`; its tag band aside), its size (`mm`, w / h) when the mm of one
# `null` unit of the grid (`null_mm`, w / h) is known, else NULL, and the
# room past each of its sides (`room`, t, r, b, l mm) that its end tick
# labels may overhang into: the figure's margin `m` on a side at the edge
# of the grid, half the gap between cells on a side facing another cell.
.comp_block_box <- function(glo, i, null_mm = NULL, m = c(0, 0, 0, 0)) {
  gm <- glo$map[[i]]
  e <- gm$cell
  cols <- c(gm$first_col, gm$last_col)
  rows <- c(gm$first_row, gm$last_row)
  mm <- .comp_span_mm(glo, rows, cols, null_mm)
  half_gap <- (glo$gap_mm %||% 0) / 2
  edge <- c(
    e$r == 1L,
    e$c + (e$cs %||% 1L) - 1L == length(glo$merged$gcol),
    e$r + (e$rs %||% 1L) - 1L == length(glo$merged$grow),
    e$c == 1L
  )
  room <- ifelse(edge, rep_len(m, 4L), half_gap)
  list(cols = cols, rows = rows, mm = mm, room = room)
}

# The size (mm, w / h) of the rows `rows` and columns `cols` (first and
# last) of the solved grid `glo` when the mm of one `null` unit of the grid
# (`null_mm`, w / h) is known, else NULL.
.comp_span_mm <- function(glo, rows, cols, null_mm = NULL) {
  if (is.null(null_mm) || !all(is.finite(null_mm))) {
    return(NULL)
  }
  size <- function(units, one, at) {
    p <- .unit_parts(units)
    sum(ifelse(p$weight > 0, p$weight * one, p$mm)[at[1]:at[2]], na.rm = TRUE)
  }
  c(
    size(glo$widths, null_mm[[1]], cols),
    size(glo$heights, null_mm[[2]], rows)
  )
}

# The mm of each width (`w`) and height (`h`) track of the solved grid
# `glo` when one `null` unit of it takes `one` mm (w / h): a flexible
# track's share, a fixed track's size (NA where unknown), with the
# tracks' `null` weights (`ww`, `hw`) and `one` itself, as
# `.comp_cell_panel_mm()` reads them.
.comp_grid_mm <- function(glo, one) {
  wp <- .unit_parts(glo$widths)
  hp <- .unit_parts(glo$heights)
  list(
    w = ifelse(wp$weight > 0, wp$weight * one[["w"]], wp$mm),
    h = ifelse(hp$weight > 0, hp$weight * one[["h"]], hp$mm),
    ww = wp$weight,
    hw = hp$weight,
    one = one
  )
}

# The size (mm, w / h) of the panels of aligned cell `i` in the solved
# grid `glo`, whose tracks measure `mm` (`.comp_grid_mm()`), read off the
# grid tracks its panel area covers (its `region`, `.composition_grid()`):
# `what = "panel"` one panel (its first panel column's and row's share),
# `"panels"` its panels together without the tracks between them (their
# `null` shares), `"region"` its panel area from its first panel track to
# its last, the tracks between them included. Every stage of the solve
# that sizes a cell's panels reads them here.
.comp_cell_panel_mm <- function(glo, i, mm, what = "panel") {
  rg <- glo$map[[i]]$region
  region <- c(
    w = sum(mm$w[rg$cols[1]:rg$cols[2]], na.rm = TRUE),
    h = sum(mm$h[rg$rows[1]:rg$rows[2]], na.rm = TRUE)
  )
  out <- switch(
    what,
    panel = c(w = mm$w[rg$cols[1]], h = mm$h[rg$rows[1]]),
    panels = c(
      w = sum(mm$ww[rg$cols[1]:rg$cols[2]]) * mm$one[[1]],
      h = sum(mm$hw[rg$rows[1]:rg$rows[2]]) * mm$one[[2]]
    ),
    region = region
  )
  # (a panel area over several columns or rows, `.comp_cell_tracks()`: its
  # panels share the region less its own tracks between them, by their
  # weights)
  for (d in names(rg$collapsed)[rg$collapsed]) {
    k <- if (d == "col") "w" else "h"
    panels <- region[[k]] - rg$inner_mm[[d]]
    wts <- rg$weights[[d]]
    out[[k]] <- switch(
      what,
      panel = panels * wts[1] / sum(wts),
      panels = panels,
      region = region[[k]]
    )
  }
  out
}

# Cell plan `pl`, whose area is `e` (`.comp_cell_area()`), with the tracks
# of direction `dir` (`"col"` or `"row"`) it merges with the cells of
# composition column or row `k` (`.comp_merge_tracks()`,
# `.comp_track_model()`): all of them for an area of one column (row) or
# a block, whose panel tracks are the grid's. An aligned cell whose area
# spans several columns (rows) has one panel area over the panel tracks
# of all of them, as patchwork lays a spanning plot: in each it merges its
# first panel track, which shares out the column's panel weight, and in
# its area's first and last it merges its tracks before its first panel
# and after its last there. The tracks between its panels (a faceted
# cell's strips, axes and spacing) stay inside its panel area, which
# `.comp_cell_panel_mm()` takes them from. A cell that frees its panel on
# some sides (`.comp_own_sides()`) lays out its tracks on those sides
# itself: it merges none of them, so its panel area reaches to its area's
# edge there with them inside it; its panels and the tracks between them
# merge as they are when its area is one column (row) wide. A faceted cell
# whose panels collapse in direction `dir` (`pl$collapse`,
# `.comp_cell_collapse()`) merges as a spanning cell does.
.comp_cell_tracks <- function(pl, e, dir, k) {
  pl <- .comp_top_strip(pl, dir)
  first <- if (dir == "col") e$c else e$r
  n <- if (dir == "col") e$cs else e$rs
  own_side <- .comp_own_sides(pl)[
    if (dir == "col") c("l", "r") else c("t", "b")
  ]
  folded <- isTRUE(pl$collapse[[dir]])
  if ((n <= 1L && !any(own_side) && !folded) || .comp_block(pl)) {
    return(pl)
  }
  tk <- pl$tracks
  own <- tk[tk$dir == dir, , drop = FALSE]
  at <- if (dir == "col") pl$lay$panel_col else pl$lay$panel_row
  lo <- min(at)
  hi <- max(at)
  # (an area of one column or row merges its panels and the tracks
  # between them as they are, so its panels keep their share of the
  # grid's weight and fixed room; a spanning area, or panels that
  # collapse, merge their first panel track only)
  inner <- if (n <= 1L && !folded) {
    own$index >= lo & own$index <= hi
  } else {
    own$index == lo
  }
  keep <- inner |
    (k == first & own$index < lo & !own_side[[1]]) |
    (k == first + n - 1L & own$index > hi & !own_side[[2]])
  # (its tracks after its last panel merge as the first of their role, as
  # a neighbour with one panel numbers them: the x labels under the last
  # panel of a cell with free scales are its third, but merge with the
  # first of a plain plot beside it; panels merged as they are keep their
  # numbers)
  after <- keep & own$index > hi & !(n <= 1L && !folded)
  for (id in unique(own$id[after])) {
    at_id <- after & own$id == id
    own$k[at_id] <- own$k[at_id] - min(own$k[at_id]) + 1L
  }
  pl$tracks <- rbind(
    tk[tk$dir != dir, , drop = FALSE],
    own[keep, , drop = FALSE]
  )
  pl
}

# Cell plan `pl` with its facet_wrap() strip above its first panel row
# (`strip-wrap#1`, or `strip-wrap-outside#1` outside a secondary axis)
# named as a facet_grid()'s column strips, for the merge of direction
# `dir`. Both lie in the same place, between the first panel row and the
# axis or title above it, so a grid beside a wrap shares one strip track
# with it and its strips touch its panels, rather than the two kinds
# stacking above both.
.comp_top_strip <- function(pl, dir) {
  if (dir != "row") {
    return(pl)
  }
  tk <- pl$tracks
  wrap <- tk$dir == "row" &
    tk$k == 1L &
    tk$id %in% c("strip-wrap", "strip-wrap-outside")
  if (!any(wrap, na.rm = TRUE)) {
    return(pl)
  }
  wrap <- wrap & !is.na(wrap)
  tk$id[wrap] <- sub("strip-wrap", "strip-col", tk$id[wrap], fixed = TRUE)
  pl$tracks <- tk
  pl
}

# The left and right edges (mm from its area's left) of the panels of
# aligned cell plan `pl`, placed in the grid as `gm` (its map entry), whose
# area's columns measure `blk` (mm): its region's, less its own tracks on a
# side it lays out itself (`.comp_own_sides()`), where its panels are drawn
# inside the region.
.comp_cell_panel_x <- function(gm, pl, blk) {
  rg <- gm$region
  at <- rg$cols - gm$first_col + 1L
  edge <- c(sum(blk[seq_len(at[1] - 1L)]), sum(blk[seq_len(at[2])]))
  w <- .unit_parts(pl$lay$widths)$mm
  if (isTRUE(rg$own[["l"]])) {
    edge[1] <- edge[1] +
      sum(w[seq_len(min(pl$lay$panel_col) - 1L)], na.rm = TRUE)
  }
  if (isTRUE(rg$own[["r"]])) {
    edge[2] <- edge[2] -
      sum(w[-seq_len(max(pl$lay$panel_col))], na.rm = TRUE)
  }
  edge
}

# The sides (t, r, b, l, a logical vector) aligned cell plan `pl` lays out
# itself rather than sharing the grid's tracks there: those it frees with
# `type = "panel"` (`free()`, `.free_own()`). All FALSE for a block.
.comp_own_sides <- function(pl) {
  own <- c(t = FALSE, r = FALSE, b = FALSE, l = FALSE)
  if (.comp_block(pl)) {
    return(own)
  }
  st <- pl$cell$free
  own[intersect(names(own), names(st)[st == "panel"])] <- TRUE
  own
}

# The rows and columns (first and last) of the solved grid `glo` that an
# inset over aligned cell `i` (plan `pl`) aligned to `align_to` spans, as
# a lone plot's (`.inset_span()`) but read from the grid, so a neighbour's
# tracks or a legend the composition collected do not move it: "panel"
# from the cell's first panel to its last, "plot" its composition row's
# and column's block without the title, subtitle, caption and tag bands of
# its row, "full" the whole block.
.comp_overlay_span <- function(glo, i, pl, align_to) {
  gm <- glo$map[[i]]
  if (identical(align_to, "panel")) {
    return(list(rows = gm$region$rows, cols = gm$region$cols))
  }
  r <- gm$cell$r
  grow <- glo$merged$grow[[r]]
  keep <- if (identical(align_to, "plot")) {
    !glo$merged$rows[[r]]$id %in% c("tag", "title", "subtitle", "caption")
  } else {
    rep(TRUE, length(grow))
  }
  list(rows = range(grow[keep]), cols = c(gm$first_col, gm$last_col))
}

# Draw the insets of a composition's overlay cells (`overlays`,
# `.comp_overlays()`) layered `on_top` or behind, each over its span of the
# solved grid `glo` (`.comp_overlay_span()`) pushed as the current layout,
# sized from the grid with one `null` unit `null_mm` mm (w / h; the inset's
# own page when unknown). They draw in their cell's plot context.
.comp_draw_overlays <- function(scene, overlays, plans, glo, null_mm, on_top) {
  for (i in which(!vapply(overlays, is.null, NA))) {
    ov <- overlays[[i]]
    for (k in seq_along(ov$insets)) {
      ins <- ov$insets[[k]]
      if (!identical(isTRUE(ins$on_top), on_top)) {
        next
      }
      span <- .comp_overlay_span(glo, i, plans[[i]], ins$align_to %||% "full")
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
        .comp_span_mm(glo, span$rows, span$cols, null_mm),
        scope = ov$scopes[[k]],
        ctx = plans[[i]]$ctx %||% plans[[i]]$cell$ctx
      )
      scene <- vellum::vl_pop(scene)
    }
  }
  scene
}

# The plan of opaque cell plan `pl` solved on its block's box `box`
# (`.comp_block_box()`; its `mm` NULL when unknown) as a plot on its own
# page, without the guides its composition collected and without a plot
# margin of its own (the figure's frame keeps the margin around the grid,
# as for the aligned cells); its end tick labels overhang into the room
# past the block before a spacer takes any of it. `provisional` and the
# insets drawn inside its layout (`insets`), as for `.plan_solve()`.
.comp_block_solve <- function(pl, box, provisional = FALSE, insets = NULL) {
  .plan_solve(
    pl$build,
    page = if (!is.null(box$mm)) pmax(box$mm, 0) / 25.4,
    collected = pl$collected,
    insets = insets,
    margin = .comp_block_margin(box),
    provisional = provisional
  )
}

# The plot margin a block is laid out with (`.comp_block_solve()`): none,
# with the room past its sides as the margin's `overhang`
# (`.tick_overhang_spacer()`).
.comp_block_margin <- function(box) {
  structure(c(0, 0, 0, 0), overhang = box$room)
}

# The own tracks `units` of a collapsed panel area in one direction, its
# panels at `at`, its fixed tracks between its first panel and its last
# (and past them on the sides `sd` it lays out itself), `inner` mm in all
# (the region record's `inner_mm`, `.composition_grid()`), scaled down to
# fit a region of `region` mm when they outgrow it: on a page too small
# for its strips and spacing even after the drops, its panels get no room
# and its tracks share the region, rather than run past it (and off the
# page). Unchanged when they fit or the region is unknown (NULL).
.comp_region_squeeze <- function(units, at, sd, region, inner) {
  if (is.null(region) || !is.finite(region) || inner <= region) {
    return(units)
  }
  p <- .unit_parts(units)
  idx <- seq(
    if (sd[[1]]) 1L else min(at),
    if (sd[[2]]) length(units) else max(at)
  )
  idx <- idx[p$weight[idx] == 0 & !is.na(p$mm[idx])]
  f <- max(region, 0) / inner
  do.call(
    c,
    lapply(seq_along(units), function(j) {
      if (j %in% idx) vellum::vl_unit(p$mm[[j]] * f, "mm") else units[j]
    })
  )
}

# The panel areas among the cells of grid map `map` (`.composition_grid()`)
# that collapse their panels in direction `dir` ("col" / "row"), and so
# hold their own tracks inside them (`region$inner_mm`), on the grid's
# tracks `units` of that direction: per such cell (`cell`) the flexible
# tracks its panel area covers (`idx`) and the mm they must take for it
# to hold its own tracks and give its smallest panel `.PANEL_MIN_MM`
# (`need`), less the grid's fixed tracks inside it, which it reaches over.
# Its panels share that room by their weights, so the floor of the whole
# area is the least panel's floor scaled by their weights. With the cell
# plans `plans`, an area whose cell draws a legend inside its panels
# (`.comp_inside_need()`) needs room for that legend too, as drawn at its
# own size, so the grid's growth gives it its legend where the other
# panels can spare the room; the layout solve's track model, which drops
# rows for the area, counts the panels' floor alone.
.comp_region_floors <- function(units, map, dir, plans = NULL) {
  p <- .unit_parts(units)
  out <- list()
  for (i in seq_along(map)) {
    rg <- map[[i]]$region
    wts <- rg$weights[[dir]]
    if (
      !isTRUE(rg$collapsed[[dir]]) ||
        !length(wts) ||
        !all(is.finite(wts) & wts > 0)
    ) {
      next
    }
    ends <- if (dir == "col") rg$cols else rg$rows
    ix <- seq(ends[1], ends[2])
    flex <- p$weight[ix] > 0
    if (!any(flex)) {
      next
    }
    fixed <- sum(p$mm[ix][!flex], na.rm = TRUE)
    panels <- .PANEL_MIN_MM * sum(wts) / min(wts)
    need <- rg$inner_mm[[dir]] + panels
    if (!is.null(plans)) {
      lay <- plans[[i]]$lay
      legend <- .comp_inside_need(plans[[i]], dir)
      outer <- .lay_outer_mm(lay, rg$own)[[if (dir == "col") "w" else "h"]]
      need <- max(need, legend + outer)
    }
    out[[length(out) + 1L]] <- list(
      cell = i,
      idx = ix[flex],
      need = need - fixed
    )
  }
  out
}

# The length (mm) along direction `dir` ("col" / "row") of what the legend
# cell plan `pl` draws inside its panel area takes at its own size
# (`.legend_inside_box()`, less the room around it that may hang over the
# panels' edge, `.legend_inside_inset()`); 0 without one.
.comp_inside_need <- function(pl, dir) {
  lay <- pl$lay
  inside <- lay$legend_groups$inside
  if (is.null(lay$legend_inside) || !length(inside)) {
    return(0)
  }
  box <- .legend_inside_box(inside, pl$rt)
  i <- .legend_inside_inset(box)
  if (dir == "col") {
    box[[1]] - i[["l"]] - i[["r"]]
  } else {
    box[[2]] - i[["b"]] - i[["t"]]
  }
}

# The `null` unit (mm) at which the smallest of the panel tracks `panel`
# (grid indices) among the tracks `units` gets `.PANEL_MIN_MM`: each
# flexible track's floor is its weight times it, so the floors keep the
# tracks' ratios (`widths`, `heights`). NA without panel tracks.
.comp_floor_unit <- function(units, panel) {
  w <- .unit_parts(units)$weight[panel]
  w <- w[w > 0]
  if (!length(w)) NA_real_ else .PANEL_MIN_MM / min(w)
}

# The grid tracks `units` of one direction with their flexible tracks
# weighted again so each panel area of `floors` (`.comp_region_floors()`)
# takes the mm it needs, on a content length of `avail` mm: the flexible
# room (`avail` less the fixed tracks) is shared out with each area's
# tracks taking at least their part of its need (the most any area over
# them asks), and the other flexible tracks the rest by their weights.
# Those keep their floors (`.comp_floor_unit()` of the panel tracks
# `panel`): where the room cannot give every area its need over them,
# the areas share what is left above the floors in proportion to what
# they lack, and the solve's drops take the rest
# (`.comp_track_model()`). An area grows only as far as its need, and
# only when its share falls short of it; every share grows with
# `avail`, so a larger page never gives an area less. The tracks come
# back as they are when no area falls short, the length is unknown, or
# every flexible track lies under an area (no other track can give
# room).
.comp_grow_regions <- function(units, floors, panel, avail) {
  if (!length(floors) || !is.finite(avail)) {
    return(units)
  }
  p <- .unit_parts(units)
  w <- p$weight
  flex <- w > 0
  phi <- .comp_floor_unit(units, panel)
  room <- avail - sum(p$mm[!flex], na.rm = TRUE)
  if (!is.finite(phi) || !is.finite(room) || room <= 0) {
    return(units)
  }
  # (the unit each track's areas ask of it)
  ask <- numeric(length(w))
  for (f in floors) {
    wr <- sum(w[f$idx])
    if (wr > 0 && is.finite(f$need)) {
      ask[f$idx] <- pmax(ask[f$idx], f$need / wr)
    }
  }
  other <- flex & ask == 0
  u <- room / sum(w[flex])
  if (!any(other) || u >= max(ask)) {
    return(units)
  }
  # The unit of the other tracks with every area at its need: the room
  # `sum(w * pmax(u, ask))` takes grows with `u`, piecewise linearly.
  at <- sort(unique(c(0, ask[flex])))
  took <- vapply(at, function(x) sum(w[flex] * pmax(x, ask[flex])), 1)
  if (took[1] <= room) {
    k <- max(which(took <= room))
    slope <- sum(w[flex & ask <= at[k]])
    u <- at[k] + (room - took[k]) / slope
  } else {
    u <- 0
  }
  if (u >= phi) {
    unit <- pmax(u, ask)
  } else {
    # (the other tracks at their floors; the areas share the rest above
    # theirs by what they lack)
    lack <- sum(w[flex] * pmax(ask[flex] - phi, 0))
    lam <- (room - phi * sum(w[flex])) / lack
    if (!is.finite(lam) || lam <= 0) {
      return(units)
    }
    u <- phi
    unit <- phi + min(lam, 1) * pmax(ask - phi, 0)
  }
  grown <- flex & unit > u
  do.call(
    c,
    lapply(seq_along(units), function(j) {
      if (grown[[j]]) {
        vellum::vl_unit(w[[j]] * unit[[j]] / u, "null")
      } else {
        units[j]
      }
    })
  )
}

# Draw aligned cell plan `pl`, cell `i` of the solved grid `glo` whose
# panel area spans several columns or rows (`.comp_cell_tracks()`), into
# its area: in a direction its panel area spans, on its own tracks with
# the margin that puts its panels on the grid tracks its region covers
# (`.comp_region_margin()`), its tracks between its panels inside the
# region; in the other, on the grid's tracks, as every aligned cell. It is
# drawn from its plan as the solve left it, with no background of its own.
# `one` holds the mm of one `null` unit of the grid (`mm`) and its tracks'
# mm (`grid`, `.comp_grid_mm()`), NULL without a page. `legend(placed,
# span_mm)`, when given, says whether its legend beside its panels fits
# there and how far it moves (`fit`, `shift`), as for the composition's
# other cells, from the rows it centres on (`span_mm`, top and bottom, mm
# down its area; NULL without a page). Where its own tracks inside the
# region outgrow it once the drops gave up all they could, they shrink to
# fit it (`.comp_region_squeeze()`), so the cell keeps to its area.
.comp_region_draw <- function(scene, pl, glo, i, one, legend = NULL) {
  gm <- glo$map[[i]]
  rg <- gm$region
  lay <- pl$lay
  grid_w <- glo$widths[gm$first_col:gm$last_col]
  grid_h <- glo$heights[gm$first_row:gm$last_row]
  margin <- .comp_region_margin(glo, i, pl, one$grid)
  region <- if (!is.null(one) && all(is.finite(one$mm))) {
    .comp_cell_panel_mm(glo, i, one$grid, "region")
  }
  # (the tracks of one direction: its own with the margin either side, or
  # the grid's; and where its own tracks sit in them)
  side <- function(own, grid, map, first, collapsed, lo, hi, d) {
    if (!collapsed) {
      return(list(
        units = grid,
        at = map - first + 1L,
        names = first - 1L + seq_along(grid)
      ))
    }
    at <- if (d == "col") lay$panel_col else lay$panel_row
    sd <- rg$own[if (d == "col") c("l", "r") else c("t", "b")]
    own <- .comp_region_squeeze(
      own,
      at,
      sd,
      region[[if (d == "col") "w" else "h"]],
      rg$inner_mm[[d]]
    )
    # (its own tracks by the grid track each merged into; one between its
    # panels merged into none and is numbered past the grid's tracks)
    n_grid <- length(if (d == "col") glo$widths else glo$heights)
    k <- seq_along(own)
    list(
      units = c(
        vellum::vl_unit(lo, "mm"),
        own,
        vellum::vl_unit(hi, "mm")
      ),
      at = k + 1L,
      names = c(NA, ifelse(is.na(map), n_grid + k + 1L, map), NA)
    )
  }
  cols <- side(
    lay$widths,
    grid_w,
    gm$cmap,
    gm$first_col,
    rg$collapsed[["col"]],
    margin[[4]],
    margin[[2]],
    "col"
  )
  rows <- side(
    .lay_heights(lay),
    grid_h,
    gm$rmap,
    gm$first_row,
    rg$collapsed[["row"]],
    margin[[1]],
    margin[[3]],
    "row"
  )
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      row = gm$first_row,
      col = gm$first_col,
      rowspan = gm$last_row - gm$first_row + 1L,
      colspan = gm$last_col - gm$first_col + 1L
    )
  )
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      layout = vellum::vl_grid_layout(cols$units, rows$units)
    )
  )
  placed <- .comp_placed_lay(
    lay,
    list(
      rmap = rows$at,
      cmap = cols$at,
      first_col = 1L,
      last_col = length(cols$units)
    ),
    rows$units,
    cols$units
  )
  # (its axes are named by the grid's tracks, as the other aligned cells'
  # are, not by the tracks of its own viewport)
  placed$axis_names <- list(row = rows$names, col = cols$names)
  # (a panel's size: the grid's `null` unit in a direction it shares the
  # grid's tracks, its own panels' share of the region in the other)
  per <- NULL
  pm <- if (!is.null(one) && all(is.finite(one$mm))) {
    out <- .comp_cell_panel_mm(glo, i, one$grid)
    per <- one$mm
    for (d in names(rg$collapsed)[rg$collapsed]) {
      k <- if (d == "col") "w" else "h"
      per[[k]] <- out[[k]] / rg$weights[[d]][1]
    }
    attr(out, "per_null") <- per
    if (all(out > 0)) out
  }
  if (!is.null(legend)) {
    # (the top and bottom, mm down its area, of the rows its legend
    # beside the panels centres on)
    span_mm <- if (!is.null(per)) {
      hp <- .unit_parts(rows$units)
      h <- ifelse(hp$weight > 0, hp$weight * per[["h"]], hp$mm)
      top <- c(0, cumsum(ifelse(is.na(h), 0, h)))
      ls <- placed$legend_span
      c(top[ls[1]], top[ls[2] + 1L])
    }
    lg <- legend(placed, span_mm)
    placed$legend_side_fit <- lg$fit
    placed$legend_side_shift <- lg$shift
  }
  # (an axis title it frees with `type = "label"` or `"space"` moves as an
  # aligned cell's, against the tracks it is drawn on: its own, where it
  # sits next to its labels already, or the grid's)
  placed$title_nudge <- .comp_title_nudge(
    pl,
    placed,
    list(widths = cols$units, heights = rows$units),
    one$mm
  )
  .ctx_set_panel_mm(pl$ctx, pm)
  scene <- .draw_planned(scene, pl, placed = placed)
  vellum::vl_pop(vellum::vl_pop(scene))
}

# The margin (mm, t / r / b / l) around the own tracks of aligned cell
# plan `pl`, cell `i` of the solved grid `glo` whose tracks measure `mm`
# (`.comp_grid_mm()`), on each side where its panel area spans several
# columns or rows (`.comp_region_draw()`): the grid's tracks between its
# area's edge and its region's less its own tracks before its first panel
# (after its last). 0 on the other sides, and on a side it lays out itself
# (`.comp_own_sides()`), where its region reaches its area's edge with its
# own tracks inside it. The grid merged those own tracks
# (`.comp_cell_tracks()`) and is at least as large, so with the margin its
# own tracks put its panels on its region exactly: anything else (a
# negative margin, a flexible track outside its panels, panels of another
# size than the region less its tracks between them) is a fault in the
# merge, and stops the draw rather than misalign the cell.
.comp_region_margin <- function(glo, i, pl, mm) {
  out <- c(0, 0, 0, 0)
  if (is.null(mm) || !all(is.finite(mm$one))) {
    return(out)
  }
  gm <- glo$map[[i]]
  rg <- gm$region
  lay <- pl$lay
  size <- function(x, from, to) {
    if (to < from) 0 else sum(x[from:to], na.rm = TRUE)
  }
  bad <- character()
  # (one direction: its own tracks `units` with panels at `at`, the grid's
  # track sizes `g`, its area `area` and region `reg` there; the margins
  # before and after)
  side <- function(units, at, g, area, reg, inner, d, own) {
    p <- .unit_parts(units)
    n <- length(units)
    outer <- setdiff(seq_len(n), min(at):max(at))
    if (any(p$weight[outer] > 0)) {
      bad <<- c(bad, paste(d, "has a flexible track outside its panels"))
    }
    mg <- c(
      if (own[[1]]) {
        0
      } else {
        size(g, area[1], reg[1] - 1L) - size(p$mm, 1L, min(at) - 1L)
      },
      if (own[[2]]) {
        0
      } else {
        size(g, reg[2] + 1L, area[2]) - size(p$mm, max(at) + 1L, n)
      }
    )
    panels <- size(g, area[1], area[2]) - sum(mg) - sum(p$mm, na.rm = TRUE)
    want <- size(g, reg[1], reg[2]) - inner
    if (any(mg < -0.01) || abs(panels - want) > 0.01) {
      bad <<- c(
        bad,
        sprintf(
          "%s: margins %s mm, panels %.2f mm for %.2f mm",
          d,
          paste(round(mg, 2), collapse = " / "),
          panels,
          want
        )
      )
    }
    mg
  }
  if (rg$collapsed[["col"]]) {
    mg <- side(
      lay$widths,
      lay$panel_col,
      mm$w,
      c(gm$first_col, gm$last_col),
      rg$cols,
      rg$inner_mm[["col"]],
      "columns",
      rg$own[c("l", "r")]
    )
    out[c(4, 2)] <- mg
  }
  if (rg$collapsed[["row"]]) {
    mg <- side(
      .lay_heights(lay),
      lay$panel_row,
      mm$h,
      c(gm$first_row, gm$last_row),
      rg$rows,
      rg$inner_mm[["row"]],
      "rows",
      rg$own[c("t", "b")]
    )
    out[c(1, 3)] <- mg
  }
  if (length(bad)) {
    cli::cli_abort(
      c(
        "A collapsed cell's own tracks do not fit the grid's.",
        stats::setNames(bad, rep("x", length(bad)))
      ),
      .internal = TRUE
    )
  }
  out
}

# The opaque cells of the laid-out aligned grid `lay` (`glo`, `plans`, the
# margin `m`) on the `page` (inches) still too short on their blocks in
# direction `dir` ("row" or "col", the one drop `kind` frees) once they gave up
# their own kinds before `kind` (`.plot_cell_short()`): their blocks' sizes in
# `dir` (mm), named by cell. A polar cell whose panel is too small for its angle
# labels (`.comp_block_polar_drop()`) is short too, at size 0, so only a step
# that keeps its labels grows it. A nested composition is short when its own
# grid is (`.comp_nested_short()`), its plans kept in the environment `cache`
# between calls. An aligned cell whose panel area holds its own tracks (a
# spanning, mismatched or partly freed cell's) is not a block: the track
# model counts its need (`.comp_floor_tracks()`). Empty when the grid has no
# block or its size is unknown.
.comp_blocks_short <- function(lay, page, dir, kind, cache = new.env()) {
  blocks <- which(vapply(
    lay$plans,
    function(pl) .comp_block(pl) && (!is.null(pl$build) || !is.null(pl$nested)),
    NA
  ))
  if (!length(blocks)) {
    return(numeric())
  }
  one <- .comp_null_mm(lay$glo, lay$m, page)
  if (!all(is.finite(one))) {
    return(numeric())
  }
  out <- numeric()
  for (i in blocks) {
    pl <- lay$plans[[i]]
    box <- .comp_block_box(lay$glo, i, one, lay$m)
    if (!is.null(pl$nested)) {
      if (.comp_nested_short(pl, box, dir, kind, cache, as.character(i))) {
        out[[as.character(i)]] <- box$mm[[if (dir == "row") 2L else 1L]]
      }
    } else if (
      .plot_cell_short(
        pl$build,
        pmax(box$mm, 0) / 25.4,
        kind,
        collected = pl$collected,
        margin = .comp_block_margin(box)
      )
    ) {
      out[[as.character(i)]] <- box$mm[[if (dir == "row") 2L else 1L]]
    } else if (.comp_block_polar_drop(pl, box)) {
      out[[as.character(i)]] <- 0
    }
  }
  out
}

# Is nested composition plan `pl` (`.comp_nested_plan()`) still too short
# in direction `dir` on its block's box `box` (`.comp_block_box()`) once
# its grid gave up its own kinds before drop `kind`: its figure's bands and
# collected legend and its cells' kinds (`.comp_drop_steps()`), freed in
# its track model (`.comp_track_model()`) as `.plot_cell_short()` frees a
# plot's, with the blocks inside it asked the same? So its figure's
# bands and its cells' rows count in the drops of the composition holding
# it as a plot cell's do. It is prepared as its block draws it: its
# margins trimmed (`.comp_block_place()`), so its grid fills the box, and
# a single plot with insets keeping its legend (`.comp_draw_prep()`). Its
# plans, which only estimate the room their tracks take, are made once
# and kept in `cache` under `key`.
.comp_nested_short <- function(pl, box, dir, kind, cache, key) {
  if (is.null(box$mm)) {
    return(FALSE)
  }
  page <- pmax(box$mm, 0) / 25.4
  # (prepared as the block draws it, `.comp_block_draw()`)
  place <- .comp_block_place(pl, box)
  ov <- .comp_draw_prep(pl$nested, pl$scope, place)
  comp <- ov$comp
  up <- isTRUE(place$up)
  cp <- cache[[key]]
  if (is.null(cp)) {
    cp <- place$plans %||%
      .comp_plans(comp, ov$scope, pl$ctx, page = page, place = place)
    cache[[key]] <- cp
  }
  rtn <- .resolve_theme(.comp_figure_theme(comp))
  collect <- identical(comp@guides, "collect")
  figguides <- if (collect && !up) cp$guides else list()
  glo <- .composition_grid(
    cp$plans,
    comp,
    rtn,
    figguides,
    box$mm[2],
    box$mm[1]
  )
  tk <- .comp_track_model(glo, cp$plans, comp, floors = TRUE)
  before <- names(.DROP_TABLE)[seq_len(match(kind, names(.DROP_TABLE)) - 1L)]
  st <- list(comp = comp, plans = cp$plans, figguides = figguides)
  steps <- Filter(
    function(s) sub("^fig_", "", s$kind) %in% before,
    .comp_drop_steps(st, rtn)
  )
  room <- c(w = box$mm[1], h = box$mm[2])
  panel <- c(col = "panel-col", row = "panel-row")
  for (s in .solve_drops(tk, room, steps, panel)) {
    tk$mm[s$select(tk)] <- 0
  }
  ext <- if (dir == "row") "h" else "w"
  if (.panel_short(.panel_extent(tk, room, panel)[[ext]])) {
    return(TRUE)
  }
  lay <- list(glo = glo, plans = cp$plans, m = c(0, 0, 0, 0))
  length(.comp_blocks_short(lay, page, dir, kind, new.env())) > 0L
}

# Does polar cell plan `pl`, laid out on its block's box `box`
# (`.comp_block_box()`), leave out its angle labels, its panel too small
# for them (`.polar_labels_drop()`)? The drop takes no track, so the track
# model of `.plot_cell_short()` does not see it. FALSE for a cell that is
# not polar.
.comp_block_polar_drop <- function(pl, box) {
  if (!isTRUE(pl$build$polar)) {
    return(FALSE)
  }
  page <- pmax(box$mm, 0) / 25.4
  pv <- .plan_solve(
    pl$build,
    page = page,
    collected = pl$collected,
    margin = .comp_block_margin(box),
    provisional = TRUE
  )
  isTRUE(.polar_labels_drop(
    pv$co,
    pv$built,
    pv$rt,
    .lay_panel_mm(pv$lay, page, pv$rt),
    .lay_panel_room(pv$lay, page, pv$rt),
    .polar_bbox(pv$co, pv$lay$polar_rmax %||% 0.8, pv$lay$polar_reach)
  ))
}

# Draw opaque cell plan `pl` (cell `i` of the grid `glo`, whose `null`
# unit is `null_mm` mm, w / h, inside the figure margin `m`) into its
# block, laid out there as a plot (with its insets, for a plot with
# insets). A nested composition is laid out on its block as on a page,
# without an outer margin of its own and with the room past the block as
# the room its end tick labels may overhang into (the `trim` and
# `trim_room` of its placement), and the distance from its block's top and
# bottom edges to the page's (`page_room` of its placement, from the
# figure's own, `page_room`, mm), which its y titles may reach into, less
# what the cells above and below it in its column keep for themselves
# (`plans`, the cells' plans, `.comp_block_title_caps()`; `page_room2`
# for its secondary titles).
.comp_block_draw <- function(
  scene,
  pl,
  glo,
  i,
  null_mm = NULL,
  m = c(0, 0, 0, 0),
  page_room = c(0, 0),
  plans = NULL,
  page_room2 = page_room
) {
  box <- .comp_block_box(glo, i, null_mm, m)
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      row = box$rows[1],
      col = box$cols[1],
      rowspan = box$rows[2] - box$rows[1] + 1L,
      colspan = box$cols[2] - box$cols[1] + 1L
    )
  )
  if (is.null(pl$nested)) {
    pl$build <- .comp_block_refit(pl, box)
    if (is.null(pl$insets)) {
      scene <- .draw_planned(scene, .comp_block_solve(pl, box))
    } else {
      scene <- .draw_inset_plot(
        scene,
        pl$insets$comp,
        box$mm,
        pl$insets$scopes,
        ctx = pl$cell$ctx,
        plan_of = function(insets) .comp_block_solve(pl, box, insets = insets)
      )
    }
    return(vellum::vl_pop(scene))
  }
  pl$place <- .comp_block_place(pl, box)
  if (!is.null(null_mm) && all(is.finite(null_mm))) {
    h <- .comp_grid_mm(glo, null_mm)$h
    h[is.na(h)] <- 0
    past <- c(
      m[1] + sum(h[seq_len(box$rows[1] - 1L)]),
      m[3] + sum(h[-seq_len(box$rows[2])])
    )
    pl$place$page_room <- page_room + past
    pl$place$page_room2 <- page_room2 + past
    if (!is.null(plans)) {
      pl$place$page_room <- pmin(
        pl$place$page_room,
        .comp_block_title_caps(plans, glo, i, h, FALSE)
      )
      pl$place$page_room2 <- pmin(
        pl$place$page_room2,
        .comp_block_title_caps(plans, glo, i, h, TRUE)
      )
    }
  }
  place <- .comp_nested_refit(pl, box)
  scene <- .draw_composition(
    scene,
    pl$nested,
    page = if (!is.null(box$mm)) pmax(box$mm, 0) / 25.4,
    scope = pl$scope,
    place = place,
    ctx = pl$ctx
  )
  vellum::vl_pop(scene)
}

# The placement nested composition plan `pl` is laid out with on its
# block's box `box` (`.comp_block_box()`): its own (`.comp_collect_up()`),
# with no outer margin on any side and the room past the block as the room
# its end tick labels may overhang into.
.comp_block_place <- function(pl, box) {
  place <- pl$place %||% .comp_place()
  place$trim <- c(top = TRUE, right = TRUE, bottom = TRUE, left = TRUE)
  place$trim_room <- stats::setNames(
    box$room,
    c("top", "right", "bottom", "left")
  )
  place
}

# The build of opaque cell plan `pl` for its block's box `box`
# (`.comp_block_box()`): built again (`.comp_refit()`) when its date
# breaks were fitted to the cell's share of the page, which a block, given
# only its column's panel share, does not get. The fit lays the plot out
# with its own plot margin, which the block's solve leaves out
# (`.comp_block_solve()`), so it fits to the box with that margin added.
.comp_block_refit <- function(pl, box) {
  cell <- pl$cell
  if (is.null(cell) || is.null(box$mm)) {
    return(pl$build)
  }
  pm <- rep_len(pl$build$rt[["plot.margin"]] %||% 0, 4L)
  .comp_refit(
    pl$build,
    cell$plot,
    cell$scope,
    cell$ctx,
    cell$page,
    list(
      page = pmax(box$mm + c(pm[2] + pm[4], pm[1] + pm[3]), 0) / 25.4,
      collected = pl$collected
    )
  )
}

# The placement nested composition plan `pl` is drawn with on its block's
# box `box`: the one it gave its legend up with (`.comp_collect_up()`),
# whose builds fitted their date breaks to the nested composition's share
# of its parent's page, with those builds fitted again to the block. The
# block trims the nested composition's outer margins (`place$trim`), so
# the fit boxes are taken with that trim. A cell fitted to another box
# than its box in the block (`.comp_fit_pages()`) is built again on it,
# the guides it gave up left out, and an aligned one's plan solved again
# from that build.
.comp_nested_refit <- function(pl, box) {
  place <- pl$place
  if (!isTRUE(place$up)) {
    return(place)
  }
  comp <- .comp_overlays(pl$nested)$comp
  rtn <- .resolve_theme(.comp_figure_theme(comp))
  fits <- if (!is.null(box$mm)) {
    .comp_fit_pages(comp, pmax(box$mm, 0), rtn, place = place)
  }
  # (a cell keeps its fit box when the block's is unknown, and drops the
  # guides it gave up; `.comp_refit()` keeps a build whose terms hold)
  fit_of <- function(build, i, keys) {
    list(page = fits[[i]] %||% build$ctx$layout$fit$page, collected = keys)
  }
  # (an aligned cell is solved again from its new build; a block builds
  # itself again for its own box when drawn, `.comp_block_draw()`)
  for (i in seq_along(place$plans$plans)) {
    plan <- place$plans$plans[[i]]
    cell <- plan$cell
    if (is.null(cell) || .comp_block(plan)) {
      next
    }
    build <- .comp_refit(
      plan$build,
      cell$plot,
      cell$scope,
      cell$ctx,
      cell$page,
      fit_of(plan$build, i, cell$keys)
    )
    if (identical(build, plan$build)) {
      next
    }
    # (it keeps what `.comp_plans()` gave the first plan beside its solve:
    # the legend's room across, its insets and the panels it collapses)
    new <- .comp_cell_across(
      .plan_solve(build, collected = cell$keys, solve = FALSE),
      cell$page
    )
    new$insets <- plan$insets
    new$collapse <- plan$collapse
    new$cell <- cell
    place$plans$plans[[i]] <- new
  }
  place
}

# The box (inches) each cell of `comp` is built for when the composition is
# drawn into `page` (inches): its share of the null tracks once the tag
# bands are taken (`.comp_cell_boxes()`), before the figure's title bands
# and collected legend take theirs. The build only estimates its panel
# length on it (the date-break fit, `.axis_fit_panel_mm()`), and it is the
# same box in every pass that builds the cell. NULL entries when `page` is
# unknown.
.comp_build_pages <- function(comp, page) {
  box_mm <- if (.known_page(page)) page * 25.4
  .comp_cell_boxes(comp, box_mm, .resolve_theme(.comp_figure_theme(comp)))
}

# Max of vellum units (`max()` is unreliable on units; pairwise `>` works, even
# across mm / grobwidth kinds). Empty -> 0 mm.
.umax <- function(units) {
  units <- Filter(Negate(is.null), units)
  if (!length(units)) {
    return(vellum::vl_unit(0, "mm"))
  }
  Reduce(function(a, b) if (b > a) b else a, units)
}

# The outside sides of a plan's legend groups (`.plan_legend_groups()`).
.LEGEND_SIDES <- c("left", "right", "top", "bottom")

# Merge the tracks of `plans` (the cells of one composition row, `dir =
# "row"`, or column, `"col"`) by track id and number (`id`, `k`, the plan's
# track model): one merged track per (id, k) any cell has, in the order the
# cells have them (an ordered union; every plot orders its tracks the same
# way), as large as the largest of the cells' (`.umax()`), so a cell without
# a track gets an empty one of matching size. A flexible (`null`) track takes
# the largest weight times `weight` (the composition's `widths` / `heights`
# for this row or column). Returns `units` (the merged tracks), `id`, `k`, and
# `map`: per plan, its own track index (`tracks$index`) -> merged position.
# The per-track solver inputs of the merged tracks (natural and minimum size,
# wrap, thin, drop priority) are the cells' (`.comp_track_model()`).
.comp_merge_tracks <- function(plans, dir, weight = 1) {
  tks <- lapply(plans, function(pl) {
    tk <- pl$tracks
    tk <- tk[tk$dir == dir, , drop = FALSE]
    tk[order(tk$index), , drop = FALSE]
  })
  keys <- lapply(tks, function(tk) paste(tk$id, tk$k, sep = "#"))
  # (a cell's axis on a side it frees with `type = "space"` takes no room)
  space <- lapply(seq_along(plans), function(j) {
    .comp_free_space(plans[[j]], tks[[j]])
  })
  skeleton <- paste0(.COMP_SKELETON[[dir]], "#1")
  order_keys <- .ordered_union(c(list(skeleton), keys), dir)
  n <- length(order_keys)
  units <- vector("list", n)
  null_w <- rep(0, n)
  map <- vector("list", length(plans))
  for (j in seq_along(plans)) {
    pl <- plans[[j]]
    tk <- tks[[j]]
    own <- if (dir == "col") pl$lay$widths else .lay_heights(pl$lay)
    pos <- match(keys[[j]], order_keys)
    m <- integer(length(own))
    m[tk$index] <- pos
    map[[j]] <- m
    for (t in seq_len(nrow(tk))) {
      at <- pos[t]
      if (tk$null[t] > 0) {
        null_w[at] <- max(null_w[at], tk$null[t])
      } else if (!space[[j]][t]) {
        units[[at]] <- .umax(list(units[[at]], own[tk$index[t]]))
      }
    }
  }
  for (at in which(null_w > 0)) {
    units[[at]] <- vellum::vl_unit(null_w[at] * weight, "null")
  }
  # (a skeleton track no cell has stays empty, but for the panel track of
  # a row or column with no cell at all, an empty row or column of a
  # design, which keeps its share of the grid)
  for (at in which(vapply(units, is.null, NA))) {
    units[[at]] <- if (
      !length(plans) && order_keys[at] %in% c("panel-col#1", "panel-row#1")
    ) {
      vellum::vl_unit(weight, "null")
    } else {
      vellum::vl_unit(0, "mm")
    }
  }
  ids <- sub("#[0-9]+$", "", order_keys)
  list(
    units = units,
    id = ids,
    k = as.integer(sub("^.*#", "", order_keys)),
    map = map
  )
}

# The axis tracks on each side of a plot, from its panel outwards, that
# `free()` frees (`type = "label"` moves the title next to the labels,
# `"space"` takes them out of the merge): its outermost tick labels and
# its axis title.
.FREE_AXIS <- list(
  l = list(labels = "axis-y-labels", title = "axis-y-title", outer = "first"),
  r = list(labels = "axis-y2-labels", title = "axis-y2-title", outer = "last"),
  b = list(labels = "axis-x-labels", title = "axis-x-title", outer = "last"),
  t = list(labels = "axis-x2-labels", title = "axis-x2-title", outer = "first")
)

# Which rows of track table `tk` (one direction of aligned cell plan
# `pl`'s track model) are its axis tracks on the sides it frees with
# `type = "space"` (`free()`): its outermost tick labels and its axis
# title there, which the merge sizes without it, as patchwork does, so its
# axis reaches past its tracks into the room beside them.
.comp_free_space <- function(pl, tk) {
  st <- pl$cell$free
  out <- logical(nrow(tk))
  for (sd in names(st)[st == "space"]) {
    ax <- .FREE_AXIS[[sd]]
    lab <- tk$id == ax$labels
    if (any(lab)) {
      k <- if (ax$outer == "first") min(tk$k[lab]) else max(tk$k[lab])
      out <- out | (lab & tk$k == k)
    }
    out <- out | tk$id == ax$title
  }
  out
}

# The tracks every row (`row`) and column (`col`) of an aligned
# composition's grid keeps, empty when none of its cells has one, so the
# grid's track numbers (which name the axis viewports) do not depend on
# which of them its cells use: the axis title and tick labels, the panel,
# the right legend, and the title bands.
.COMP_SKELETON <- list(
  col = c("axis-y-title", "axis-y-labels", "panel-col", "legend-right"),
  row = c(
    "tag",
    "title",
    "subtitle",
    "panel-row",
    "axis-x-labels",
    "axis-x-title",
    "caption"
  )
)

# The order of a plot's tracks by role (`.build_layout()`), for the merge
# (`.ordered_union()`): where two cells' tracks are not ordered by either
# cell, the one whose role comes first in its plot goes first.
.TRACK_ORDER <- list(
  col = c(
    "spacer-left",
    "legend-left",
    "legend-panel-col",
    "axis-y-title",
    "axis-y-labels",
    "panel-col",
    "gap-col",
    "gap-marginal-right",
    "marginal-right",
    "strip-row",
    "axis-y2-labels",
    "strip-row-outside",
    "axis-y2-title",
    "legend-right",
    "spacer-right"
  ),
  row = c(
    "spacer-top",
    "tag",
    "title",
    "subtitle",
    "legend-top",
    "legend-panel-row",
    "axis-x2-title",
    "strip-col-outside",
    "strip-wrap-outside",
    "axis-x2-labels",
    "strip-col",
    "marginal-top",
    "gap-marginal-top",
    "strip-wrap",
    "panel-row",
    "gap-row",
    "axis-x-labels",
    "axis-x-title",
    "legend-bottom",
    "caption",
    "spacer-bottom"
  )
)

# The ordered union of the track keys ("<id>#<k>") `seqs` of one direction
# (`dir`): every key once, in an order that keeps each vector's own order (a
# topological sort of their consecutive pairs); where they leave two keys
# unordered, by role (`.TRACK_ORDER`) and then number. Order conflicts
# between vectors (none arise between plots' track models) keep the role
# order.
.ordered_union <- function(seqs, dir) {
  nodes <- unique(unlist(seqs, use.names = FALSE))
  rank <- match(sub("#[0-9]+$", "", nodes), .TRACK_ORDER[[dir]])
  rank[is.na(rank)] <- length(.TRACK_ORDER[[dir]]) + 1L
  k <- as.integer(sub("^.*#", "", nodes))
  pri <- order(rank, k, seq_along(nodes))
  nodes <- nodes[pri]
  indeg <- stats::setNames(integer(length(nodes)), nodes)
  succ <- stats::setNames(vector("list", length(nodes)), nodes)
  for (s in seqs) {
    if (length(s) < 2L) {
      next
    }
    for (i in seq_len(length(s) - 1L)) {
      a <- s[i]
      b <- s[i + 1L]
      if (!b %in% succ[[a]]) {
        succ[[a]] <- c(succ[[a]], b)
        indeg[[b]] <- indeg[[b]] + 1L
      }
    }
  }
  out <- character()
  left <- nodes
  while (length(left)) {
    ready <- left[indeg[left] == 0L]
    nxt <- if (length(ready)) ready[1] else left[1]
    out <- c(out, nxt)
    left <- setdiff(left, nxt)
    for (b in succ[[nxt]]) {
      indeg[[b]] <- indeg[[b]] - 1L
    }
  }
  out
}

# Recycle a relative-size vector to length n (NULL -> all 1).
.size_weights <- function(v, n) {
  if (is.null(v)) {
    return(rep(1, n))
  }
  rep_len(as.numeric(v), n)
}

# Build the shared figure grid from the cells' plans: each composition
# column's widths and each row's heights are the cells' tracks merged
# (`.comp_merge_tracks()`), with the composition's gap between them, and
# around them the figure's own tracks: its title, subtitle and caption bands,
# its auto-tags (`tag_levels`, a band above each row) and the collected
# legend `figguides` (a column or row on the composition theme's
# `legend.position` side; a column wraps its guides into columns that fit
# the height its rows get of the figure's content height `avail_h` mm, as a
# lone plot's does; a row wraps them into rows that fit the width it
# can take of the figure's content width `avail_w` mm, and the bands
# wrap to that width). Returns the width / height track vectors, per cell
# its place (`map`: the global index of each of its own tracks, `rmap` /
# `cmap`, its first panel row and column, its horizontal extent and its tag
# band), the figure-band rows and the collected legend's track, and the
# merged blocks the merged track model is read from (`.comp_track_model()`).
.composition_grid <- function(
  plans,
  comp,
  rt0,
  figguides = list(),
  avail_h = Inf,
  avail_w = Inf
) {
  nr <- as.integer(comp@nrow)
  nc <- as.integer(comp@ncol)
  # (each cell's area: one row and column, or a design area a block spans)
  cell <- lapply(seq_along(plans), .comp_cell_area, comp = comp)
  in_col <- function(c) .comp_cells_in(comp, "col", c)
  in_row <- function(r) .comp_cells_in(comp, "row", r)
  wts_w <- .size_weights(comp@widths, nc)
  wts_h <- .size_weights(comp@heights, nr)
  # (the plans with the tracks they merge in column or row `k`)
  merged_in <- function(ids, dir, k) {
    lapply(ids, function(i) .comp_cell_tracks(plans[[i]], cell[[i]], dir, k))
  }
  cols <- lapply(seq_len(nc), function(c) {
    .comp_merge_tracks(merged_in(in_col(c), "col", c), "col", wts_w[c])
  })
  rows <- lapply(seq_len(nr), function(r) {
    .comp_merge_tracks(merged_in(in_row(r), "row", r), "row", wts_h[r])
  })
  # Cell `i`'s own tracks of direction `dir` placed in the grid tracks `g`
  # (`gcol`, `grow`): their global index, NA for a track that merged
  # nowhere (one between a spanning cell's panels). A spanning cell's tracks
  # after its last panel merged in its area's last column (row).
  own_map <- function(i, dir, g) {
    e <- cell[[i]]
    mg <- if (dir == "col") cols else rows
    ids <- if (dir == "col") in_col else in_row
    k0 <- if (dir == "col") e$c else e$r
    k1 <- k0 + (if (dir == "col") e$cs else e$rs) - 1L
    at <- function(k) {
      m <- mg[[k]]$map[[match(i, ids(k))]]
      g[[k]][replace(m, m == 0L, NA)]
    }
    out <- at(k0)
    if (k1 > k0 && !.comp_block(plans[[i]])) {
      lay <- plans[[i]]$lay
      hi <- max(if (dir == "col") lay$panel_col else lay$panel_row)
      after <- seq_along(out) > hi
      out[after] <- at(k1)[after]
    }
    out
  }
  # The sides cell `i` lays out itself (`.comp_own_sides()`).
  own_sides <- function(i) .comp_own_sides(plans[[i]])
  # Whether cell `i`'s panel area spans several columns (rows) of the grid
  # or collapses its panels into one (`pl$collapse`), its tracks between
  # its panels inside it (`.comp_cell_tracks()`), or reaches its area's
  # edge on a side it lays out itself, its tracks there inside it too.
  collapsed <- function(i) {
    e <- cell[[i]]
    own <- own_sides(i)
    folded <- plans[[i]]$collapse
    c(
      col = e$cs > 1L || own[["l"]] || own[["r"]] || isTRUE(folded[["col"]]),
      row = e$rs > 1L || own[["t"]] || own[["b"]] || isTRUE(folded[["row"]])
    ) &
      !.comp_block(plans[[i]])
  }
  # The grid tracks (first, last) cell `i`'s panel area covers in
  # direction `dir`, its own tracks placed at `own` (`own_map()`): from its
  # first panel to its last, or, collapsed, to the last panel track of its
  # area's last column (row), and on a side it lays out itself from (to)
  # its area's edge (with `edges`; without, from its first panel track as
  # it merged it, `.comp_cell_tracks()`).
  region_of <- function(i, dir, own, g, edges = TRUE) {
    lay <- plans[[i]]$lay
    at <- if (dir == "col") lay$panel_col else lay$panel_row
    n <- if (dir == "col") lay$C else lay$R
    if (!collapsed(i)[[dir]]) {
      return(own[at[c(1L, n)]])
    }
    e <- cell[[i]]
    k0 <- if (dir == "col") e$c else e$r
    k1 <- if (dir == "col") e$c + e$cs - 1L else e$r + e$rs - 1L
    mg <- if (dir == "col") cols[[k1]] else rows[[k1]]
    id <- if (dir == "col") "panel-col" else "panel-row"
    sd <- own_sides(i)[if (dir == "col") c("l", "r") else c("t", "b")] &
      edges
    c(
      if (sd[[1]]) min(g[[k0]]) else own[at[1]],
      if (sd[[2]]) max(g[[k1]]) else max(g[[k1]][mg$id == id])
    )
  }
  # The composition's own auto-tags (`tag_levels`) take a band above each row
  # of cells, as tall as the row's tallest tag measured as drawn (rotated by
  # the plot.tag element's angle), like a plot's own tag track. Empty cells
  # (`plot_spacer()`) take no tag, and the tags count the drawn cells only
  # (`.comp_tag_bands()`).
  drawn <- which(vapply(
    plans,
    function(pl) !.comp_block(pl) || isTRUE(pl$drawn),
    NA
  ))
  ctags <- .comp_tags(comp, length(drawn), rt0)
  if (!is.null(ctags)) {
    ctags <- replace(rep(NA_character_, length(plans)), drawn, ctags)
  }
  gap <- vellum::vl_unit(rt0[["panel.spacing"]] %||% 5, "mm")
  # The collected legend goes where the composition theme's `legend.position`
  # puts it, as patchwork's does: a column left / right of the cells, or a row
  # above / below them.
  figside <- .fig_legend_side(rt0)
  has_fig <- length(figguides) > 0L && !identical(figside, "none")
  # (a guide laid out across the collected legend may take its share of
  # the figure's content the other way, as a lone plot's of its page)
  across <- .fig_legend_across(avail_w, avail_h)

  # --- columns -------------------------------------------------------------
  W <- .tracks()
  figlegend_col <- NA_integer_
  # (its width, which depends on the rows it spans, is set below)
  if (has_fig && identical(figside, "left")) {
    figlegend_col <- .frame_legend_col(W, gap, "left", gap)
  }
  gcol <- vector("list", nc)
  for (c in seq_len(nc)) {
    gcol[[c]] <- vapply(cols[[c]]$units, function(u) .tk_add(W, u), 1L)
    if (c < nc) .tk_add(W, gap)
  }
  if (has_fig && identical(figside, "right")) {
    figlegend_col <- .frame_legend_col(W, gap, "right", gap)
  }

  # A collected legend above or below the cells spans their panel columns,
  # centred on them: its guides wrap into rows no wider than the room either
  # side of that centre leaves inside the figure's content width.
  band_w <- if (is.finite(avail_w)) avail_w else NA_real_
  # (the columns from the first cell panel's to the last's, `block_edge`:
  # with a block's whole column, its panel being placed only once it is
  # laid out on its box)
  panel_span <- function(block_edge = FALSE) {
    range(unlist(lapply(seq_along(plans), function(i) {
      e <- cell[[i]]
      if (block_edge && .comp_block(plans[[i]])) {
        return(range(gcol[[e$c]], gcol[[e$c + e$cs - 1L]]))
      }
      region_of(i, "col", own_map(i, "col", gcol), gcol, edges = FALSE)
    })))
  }
  pc <- panel_span()
  # (a band aligned with the panels reaches a block's outer edge, axes
  # included, at either end of the grid)
  band_pc <- panel_span(block_edge = TRUE)
  # The width (mm) band `kind` wraps to: the figure's content width, or,
  # where the composition's own theme aligns it with the panels
  # (`.comp_band_on_panels()`), the width of the panel columns `pc`.
  kind_w <- function(kind) {
    if (.comp_band_on_panels(comp, kind) && is.finite(avail_w)) {
      .centred_room_mm(.tk_units(W), band_pc, avail_w, just = 0)
    } else {
      band_w
    }
  }
  leg_w <- Inf
  if (has_fig && figside %in% c("top", "bottom")) {
    leg_w <- .centred_room_mm(.tk_units(W), pc, avail_w, .legend_row_just(rt0))
  }
  # (packed once: its track's size and what the drawer draws,
  # `.legend_pack()`)
  fig_pack <- if (has_fig && figside %in% c("top", "bottom")) {
    .legend_pack(
      figguides,
      rt0,
      "horizontal",
      leg_w,
      collected = TRUE,
      across = across[["row"]]
    )
  }

  # --- rows ----------------------------------------------------------------
  H <- .tracks()
  # (a collected legend above or below the cells: a frame row)
  row_legend <- function(side) {
    if (has_fig && identical(figside, side)) {
      vellum::vl_unit(fig_pack$height, "mm")
    }
  }
  # (its tags sit above each row of cells)
  title_w <- kind_w("title")
  caption_w <- kind_w("caption")
  top <- .frame_rows_top(
    H,
    rt0,
    comp@labels,
    title_w,
    legend = row_legend("top"),
    gap = gap,
    tag = FALSE
  )
  figtitle_row <- top$title_row
  figsubtitle_row <- top$subtitle_row
  figlegend_row <- top$legend_row
  grow <- vector("list", nr)
  ctag_row <- rep(NA_integer_, nr)
  for (r in seq_len(nr)) {
    if (!is.null(ctags)) {
      ctag_row[r] <- .tk_add(
        H,
        .umax(lapply(intersect(in_row(r), drawn), function(i) {
          .track_h_band(.band_el(rt0, "tag"), ctags[i], NA_real_)
        }))
      )
    }
    grow[[r]] <- vapply(rows[[r]]$units, function(u) .tk_add(H, u), 1L)
    if (r < nr) .tk_add(H, gap)
  }
  bottom <- .frame_rows_bottom(
    H,
    rt0,
    comp@labels,
    caption_w,
    legend = row_legend("bottom"),
    gap = gap
  )
  if (!is.na(bottom$legend_row)) {
    figlegend_row <- bottom$legend_row
  }
  figcaption_row <- bottom$caption_row

  # (the flexible tracks among grid tracks `from`..`to`: the panel tracks
  # a panel area spanning them sits on, not the gaps and axis tracks
  # between them)
  w_flex <- .unit_parts(.tk_units(W))$weight > 0
  h_flex <- .unit_parts(.tk_units(H))$weight > 0
  flex_in <- function(flex, ends) {
    ix <- seq(ends[1], ends[2])
    ix[flex[ix]]
  }
  map <- lapply(seq_along(plans), function(i) {
    e <- cell[[i]]
    cmap <- own_map(i, "col", gcol)
    rmap <- own_map(i, "row", grow)
    lay <- plans[[i]]$lay
    rcols <- region_of(i, "col", cmap, gcol)
    rrows <- region_of(i, "row", rmap, grow)
    # (its panel tracks, its own tracks on the sides it lays out itself
    # left out)
    pcols <- region_of(i, "col", cmap, gcol, edges = FALSE)
    prows <- region_of(i, "row", rmap, grow, edges = FALSE)
    span <- collapsed(i)
    # (its own tracks between its first panel and its last, and beyond
    # them on the sides it lays out itself, `sd`, and its panels' weights,
    # which a collapsed panel area shares out, `.comp_cell_panel_mm()`)
    own <- own_sides(i)
    inner <- function(units, at, sd) {
      p <- .unit_parts(units)
      idx <- seq(
        if (sd[[1]]) 1L else min(at),
        if (sd[[2]]) length(units) else max(at)
      )
      sum(p$mm[idx][p$weight[idx] == 0], na.rm = TRUE)
    }
    weights <- function(units, at) .unit_parts(units)$weight[at]
    list(
      cell = e,
      cmap = cmap,
      rmap = rmap,
      panel_row = rrows[1],
      panel_col = rcols[1],
      # its last panel row and column (a faceted cell's; a spanning
      # cell's area's last)
      panel_row_last = rrows[2],
      panel_col_last = rcols[2],
      ctag_row = ctag_row[e$r],
      # the cell's horizontal extent: its composition column's tracks, which
      # its own title bands and its auto-tag span (every column a block's
      # design area covers)
      first_col = min(gcol[[e$c]]),
      last_col = max(gcol[[e$c + e$cs - 1L]]),
      # and its vertical one, its tag band aside
      first_row = min(grow[[e$r]]),
      last_row = max(grow[[e$r + e$rs - 1L]]),
      # the grid tracks its panel area covers, which the solve sizes its
      # panels from (`.comp_cell_panel_mm()`): its first and last panel
      # row and column, the tracks its panels sit on (the flexible tracks
      # of a panel area spanning several columns or rows, `collapsed`, with its
      # own tracks between its panels, `inner_mm`, and its panels'
      # `weights`), and the sides it lays out itself rather than sharing
      # the grid's tracks there (`own`, `.comp_own_sides()`), where its
      # panel area reaches its area's edge
      region = list(
        rows = rrows,
        cols = rcols,
        panel_rows = if (span[["row"]]) {
          flex_in(h_flex, prows)
        } else {
          rmap[lay$panel_row]
        },
        panel_cols = if (span[["col"]]) {
          flex_in(w_flex, pcols)
        } else {
          cmap[lay$panel_col]
        },
        collapsed = span,
        inner_mm = c(
          col = if (span[["col"]]) {
            inner(lay$widths, lay$panel_col, own[c("l", "r")])
          } else {
            0
          },
          row = if (span[["row"]]) {
            inner(.lay_heights(lay), lay$panel_row, own[c("t", "b")])
          } else {
            0
          }
        ),
        weights = list(
          col = if (span[["col"]]) weights(lay$widths, lay$panel_col),
          row = if (span[["row"]]) weights(.lay_heights(lay), lay$panel_row)
        ),
        own = own
      )
    )
  })
  # (each cell's first panel track, its own tracks on the sides it lays
  # out itself left out)
  panel_rows <- vapply(map, function(gm) gm$region$panel_rows[1], 1)
  panel_cols <- vapply(map, function(gm) gm$region$panel_cols[1], 1)
  # The rows of the cells, from the first row's tag band to the last row:
  # all but the figure's own bands (and a collected legend above or below).
  cell_rows <- c(
    min(c(ctag_row[1], grow[[1]]), na.rm = TRUE),
    max(grow[[nr]])
  )
  # A collected legend beside the cells wraps its guides into columns that
  # fit the height of the cells' rows, as a lone plot's legend does beside
  # its rows: the figure's content height `avail_h` less the figure bands
  # and the legend's own margins. It is drawn centred on the cells' panel
  # rows when it fits there, else on the cells' rows
  # (`.draw_composition()`).
  leg_h <- avail_h
  side_pack <- function() {
    out <- setdiff(seq_along(H$u), cell_rows[1]:cell_rows[2])
    hp <- .unit_parts(.tk_units(H))
    lm <- .legend_metrics(rt0)$margin
    leg_h <<- avail_h - sum(hp$mm[out], na.rm = TRUE) - lm[1] - lm[3]
    fig_pack <<- .legend_pack(
      figguides,
      rt0,
      "vertical",
      leg_h,
      collected = TRUE,
      across = across[["side"]]
    )
    W$u[[figlegend_col]] <- vellum::vl_unit(fig_pack$width, "mm")
  }
  # Bands aligned with the panels wrap to the panel columns, which the
  # legend column beside them narrows, and the legend packs into the height
  # the bands leave. Solved in one bounded pass: the legend packs into the
  # height the bands leave wrapped across the whole figure (their fewest
  # lines), the bands then wrap to the panel columns that legend leaves,
  # and where that makes them taller the legend packs again into the
  # smaller height, kept only if it comes out no wider (a wider one would
  # narrow the panels under the wrapped bands) and fits that height. A legend that keeps its
  # first packing is a little taller than the cells' rows; it is centred
  # on them and reaches into the band rows in its own column, which the
  # bands, spanning the panel columns, leave empty.
  bands <- list(
    list(kind = "title", row = figtitle_row),
    list(kind = "subtitle", row = figsubtitle_row),
    list(kind = "caption", row = figcaption_row)
  )
  on_panels <- Filter(
    function(b) !is.na(b$row) && .comp_band_on_panels(comp, b$kind),
    bands
  )
  wrap_bands <- function(w_of) {
    changed <- FALSE
    for (b in on_panels) {
      w <- w_of(b$kind)
      h <- .track_h_band(.band_el(rt0, b$kind), comp@labels[[b$kind]], w)
      if (b$kind == "caption") {
        caption_w <<- w
      } else {
        title_w <<- w
      }
      if (!isTRUE(all.equal(.unit_parts(h)$mm, .unit_parts(H$u[[b$row]])$mm))) {
        H$u[[b$row]] <<- h
        changed <- TRUE
      }
    }
    changed
  }
  # (the rows the legend's column has free: the cells' rows and the rows
  # of the bands aligned with the panels next to them)
  free_span <- cell_rows
  # (nearest first: the subtitle before the title above them)
  for (b in rev(on_panels)) {
    if (b$row == free_span[1] - 1L) {
      free_span[1] <- b$row
    }
    if (b$row == free_span[2] + 1L) {
      free_span[2] <- b$row
    }
  }
  if (!is.na(figlegend_col)) {
    wrap_bands(function(kind) band_w)
    side_pack()
    if (wrap_bands(kind_w)) {
      first <- list(pack = fig_pack, h = leg_h, w = W$u[[figlegend_col]])
      side_pack()
      # (nor one whose tallest key column overruns the smaller height: a
      # guide that cannot split comes back as wide but taller, and would
      # be given back for a height the bands gained nothing from)
      if (
        fig_pack$width > first$pack$width + 0.01 ||
          isTRUE(fig_pack$tallest > leg_h + 0.01)
      ) {
        fig_pack <- first$pack
        leg_h <- first$h
        W$u[[figlegend_col]] <- first$w
      }
    }
  }
  # A panel area that holds its own tracks (a spanning, mismatched or
  # partly freed cell's) grows to hold them and its panels' floor where
  # its share of the grid would not (`.comp_grow_regions()`): the grid's
  # other flexible tracks give it room down to their own floors. The
  # tracks as merged are kept too, which the layout solve's track model
  # reads (`.comp_track_model()`).
  panel_idx <- function(mg, g, id) {
    unlist(Map(function(m, gi) gi[m$id == id], mg, g))
  }
  base_w <- .tk_units(W)
  base_h <- .tk_units(H)
  widths <- .comp_grow_regions(
    base_w,
    .comp_region_floors(base_w, map, "col", plans),
    panel_idx(cols, gcol, "panel-col"),
    avail_w
  )
  heights <- .comp_grow_regions(
    base_h,
    .comp_region_floors(base_h, map, "row", plans),
    panel_idx(rows, grow, "panel-row"),
    avail_h
  )
  list(
    widths = widths,
    heights = heights,
    base_widths = base_w,
    base_heights = base_h,
    ncol_total = length(W$u),
    map = map,
    tags = ctags,
    figguides = if (has_fig) figguides else list(),
    figlegend_avail_h = leg_h,
    figlegend_avail_w = leg_w,
    figlegend_across = across,
    # the collected legend's guides packed into that room (`.legend_pack()`),
    # beside the cells and above or below them, which the drawer draws
    figlegend_pack = fig_pack,
    band_w = band_w,
    # the width (mm) the title and subtitle, and the caption, wrap to, and
    # the columns a band aligned with the panels spans
    title_w = title_w,
    caption_w = caption_w,
    band_cols = band_pc,
    # the rows the collected legend beside the cells may centre on when
    # it is taller than the cells' rows (`.draw_composition()`)
    figlegend_free_span = free_span,
    figlegend_side = figside,
    figlegend_col = figlegend_col,
    figlegend_row = figlegend_row,
    panel_row_span = range(panel_rows),
    cell_row_span = cell_rows,
    panel_col_span = range(panel_cols),
    figtitle_row = figtitle_row,
    figsubtitle_row = figsubtitle_row,
    figcaption_row = figcaption_row,
    # the gap between cells (mm)
    gap_mm = rt0[["panel.spacing"]] %||% 5,
    # the merged blocks, for the merged track model (`.comp_track_model()`)
    merged = list(cols = cols, rows = rows, gcol = gcol, grow = grow)
  )
}

# The track model of an aligned composition's grid, which the layout solve
# reads (`.comp_solve()`): one row per width and height track of the grid
# `glo` (`.composition_grid()`) of `plans` laid out in composition `comp`, by
# its global index (`dir`, `index`), its measured size `mm` and `null`
# weight (`.unit_parts()`), and for a merged cell track its composition row
# or column (`block`), id and number (`id`, `k`), with the per-track inputs
# merged from the cells' track models (`.plan_tracks()`): the largest
# `natural_mm`, the largest `min_mm`, the first `wrap` and whether any cell's
# is `wrapped`, whether its labels `thin`, the first `overrun` and the first
# (most urgent) `drop` priority. The figure's own tracks have `block` 0: its bands are named
# `fig-title`, `fig-subtitle` and `fig-caption`, its collected legend
# `fig-legend`, the rest (gaps, tag bands) have no id. With `floors`, the
# model the layout solve reads: its `null` weights the tracks' as merged,
# before the grid grows the panel areas that hold their own tracks
# (`glo$base_widths`, `.comp_grow_regions()`), and with the rows that count
# what those areas need beyond their tracks' floors (`.comp_floor_tracks()`,
# with no grid index).
.comp_track_model <- function(glo, plans, comp, floors = FALSE) {
  cols <- glo$merged$cols
  rows <- glo$merged$rows
  gcol <- glo$merged$gcol
  grow <- glo$merged$grow
  one <- function(blocks, glob, dir, of) {
    do.call(
      rbind,
      lapply(seq_along(blocks), function(b) {
        bl <- blocks[[b]]
        # (an axis a cell frees with `type = "space"` asks for no room)
        tks <- lapply(of(b), function(i) {
          pl <- .comp_cell_tracks(
            plans[[i]],
            .comp_cell_area(comp, i),
            dir,
            b
          )
          tk <- pl$tracks
          tk <- tk[tk$dir == dir, , drop = FALSE]
          tk[!.comp_free_space(pl, tk), , drop = FALSE]
        })
        tk <- do.call(rbind, tks)
        key <- paste(tk$id, tk$k, sep = "#")
        bkey <- paste(bl$id, bl$k, sep = "#")
        agg <- function(x, f, na) {
          vapply(
            bkey,
            function(kk) {
              v <- x[key == kk]
              v <- v[!is.na(v)]
              if (length(v)) f(v) else na
            },
            na,
            USE.NAMES = FALSE
          )
        }
        data.frame(
          dir = dir,
          index = glob[[b]],
          block = b,
          id = bl$id,
          k = bl$k,
          natural_mm = agg(tk$natural_mm, max, NA_real_),
          min_mm = agg(tk$min_mm, max, NA_real_),
          wrap = agg(tk$wrap, function(v) v[1], NA_character_),
          wrapped = agg(tk$wrapped, any, NA),
          thin = agg(tk$thin, any, NA),
          overrun = agg(tk$overrun, function(v) v[1], NA_character_),
          drop = agg(tk$drop, min, NA_integer_),
          stringsAsFactors = FALSE
        )
      })
    )
  }
  of_col <- function(c) .comp_cells_in(comp, "col", c)
  of_row <- function(r) .comp_cells_in(comp, "row", r)
  # the figure's own tracks of direction `dir` (all but the merged ones)
  figure <- function(units, dir, merged, own) {
    idx <- setdiff(seq_along(units), merged)
    id <- rep(NA_character_, length(idx))
    for (nm in names(own)) {
      if (!is.na(own[[nm]])) id[idx == own[[nm]]] <- nm
    }
    data.frame(
      dir = rep(dir, length(idx)),
      index = idx,
      block = rep(0L, length(idx)),
      id = id,
      k = rep(1L, length(idx)),
      natural_mm = rep(NA_real_, length(idx)),
      min_mm = rep(NA_real_, length(idx)),
      wrap = rep(NA_character_, length(idx)),
      wrapped = rep(NA, length(idx)),
      thin = rep(NA, length(idx)),
      overrun = rep(NA_character_, length(idx)),
      drop = rep(NA_integer_, length(idx)),
      stringsAsFactors = FALSE
    )
  }
  out <- rbind(
    one(cols, gcol, "col", of_col),
    figure(
      glo$widths,
      "col",
      unlist(gcol),
      list("fig-legend" = glo$figlegend_col)
    ),
    one(rows, grow, "row", of_row),
    figure(
      glo$heights,
      "row",
      unlist(grow),
      list(
        "fig-title" = glo$figtitle_row,
        "fig-subtitle" = glo$figsubtitle_row,
        "fig-caption" = glo$figcaption_row,
        "fig-legend" = glo$figlegend_row
      )
    )
  )
  out <- out[order(out$dir, out$index), , drop = FALSE]
  widths <- if (floors) glo$base_widths %||% glo$widths else glo$widths
  heights <- if (floors) glo$base_heights %||% glo$heights else glo$heights
  wp <- .unit_parts(widths)
  hp <- .unit_parts(heights)
  col <- out$dir == "col"
  out$mm <- ifelse(col, wp$mm[out$index], hp$mm[out$index])
  out$null <- ifelse(col, wp$weight[out$index], hp$weight[out$index])
  if (floors) {
    out <- rbind(
      out,
      .comp_floor_tracks(out, widths, glo$map, plans, "col"),
      .comp_floor_tracks(out, heights, glo$map, plans, "row")
    )
  }
  rownames(out) <- NULL
  out
}

# The rows the layout solve's track model (`.comp_track_model()`, `tk`
# so far, on the grid's tracks `units` of direction `dir` as merged) adds
# for the panel areas of grid map `map` that hold their own tracks
# (`.comp_region_floors()`) and need more than the floor of the flexible
# tracks they cover: the room the grid grows them by
# (`.comp_grow_regions()`) comes out of the other tracks, so the solve
# counts it as a fixed need. Per such area of cell plan `plans[[i]]`, its
# own tracks inside it that the drops can leave out, named and ranked as
# the cell's (so leaving one out frees its room, up to what the area
# lacks), and one track without a name for the rest of what it lacks
# beyond the floor of its flexible tracks: its own tracks and its panels'
# floor, less the grid's fixed tracks it reaches over. The panels of the grid then come
# out short (`.panel_extent()`) exactly when the other tracks at their
# floors leave an area less than it needs. None when every area fits
# within its tracks' floors.
.comp_floor_tracks <- function(tk, units, map, plans, dir) {
  floors <- .comp_region_floors(units, map, dir)
  panel <- tk$index[tk$dir == dir & tk$id %in% c("panel-col", "panel-row")]
  phi <- .comp_floor_unit(units, panel)
  if (!length(floors) || !is.finite(phi)) {
    return(NULL)
  }
  w <- .unit_parts(units)$weight
  out <- list()
  for (f in floors) {
    extra <- f$need - phi * sum(w[f$idx])
    if (!is.finite(extra) || extra <= 0) {
      next
    }
    pl <- plans[[f$cell]]
    rg <- map[[f$cell]]$region
    own <- .unit_parts(
      if (dir == "col") pl$lay$widths else .lay_heights(pl$lay)
    )
    at <- if (dir == "col") pl$lay$panel_col else pl$lay$panel_row
    sd <- rg$own[if (dir == "col") c("l", "r") else c("t", "b")]
    idx <- seq(
      if (sd[[1]]) 1L else min(at),
      if (sd[[2]]) length(own$mm) else max(at)
    )
    idx <- idx[own$weight[idx] == 0 & !is.na(own$mm[idx])]
    ptk <- pl$tracks[pl$tracks$dir == dir, , drop = FALSE]
    inner <- ptk[match(idx, ptk$index), , drop = FALSE]
    # (its tracks count in the order the drops take them, each at most what
    # the area still lacks once those before it went: leaving one out frees
    # no more than the area needs, and what its tracks that never go hold
    # stays in the unnamed track, which never goes below 0)
    ord <- order(inner$drop, na.last = TRUE)
    take <- numeric(length(idx))
    left <- extra
    for (j in ord) {
      if (is.na(inner$drop[j])) {
        next
      }
      take[j] <- min(own$mm[idx][j], left)
      left <- left - take[j]
    }
    n <- length(idx) + 1L
    out[[length(out) + 1L]] <- data.frame(
      dir = rep(dir, n),
      index = rep(NA_integer_, n),
      block = rep(NA_integer_, n),
      id = c(inner$id, NA_character_),
      k = c(inner$k, 1L),
      natural_mm = rep(NA_real_, n),
      min_mm = rep(NA_real_, n),
      wrap = rep(NA_character_, n),
      wrapped = rep(NA, n),
      thin = rep(NA, n),
      overrun = rep(NA_character_, n),
      drop = c(inner$drop, NA_integer_),
      mm = c(take, extra - sum(take)),
      null = rep(0, n),
      stringsAsFactors = FALSE
    )
  }
  do.call(rbind, out)
}

# A cell's layout placed in the composition grid: its track indices moved to
# the global tracks the merge gave them (`gm`, `.composition_grid()`), its
# title bands spanning its composition column, and its vertical legends its
# panel rows (and its top marginal), so the plot drawer (`.draw_planned()`) draws it into the
# shared grid.
.comp_placed_lay <- function(lay, gm, heights = NULL, widths = NULL) {
  # (the x tick-label row's height, for the axis of a facet_wrap column
  # drawn under its last panel: the merged row's in the grid of
  # `heights`, which a neighbouring cell's taller labels may have grown,
  # else the cell's own)
  own <- if (!is.na(lay$xlabels_row[1])) .lay_heights(lay)[lay$xlabels_row[1]]
  # (likewise the secondary y label column, for the secondary axis of a
  # facet_wrap row drawn beside its last panel)
  own2 <- if (!is.na(lay$y2labels_col)) lay$widths[lay$y2labels_col]
  lay <- .remap_tracks(lay, gm$rmap, gm$cmap)
  if (!is.null(own2)) {
    lay$y2labels_unit <- if (!is.null(widths)) {
      widths[lay$y2labels_col]
    } else {
      own2
    }
  }
  if (!is.null(own)) {
    lay$xlabels_unit <- if (!is.null(heights)) {
      heights[lay$xlabels_row[1]]
    } else {
      own
    }
  }
  lay$band_col <- gm$first_col
  lay$ncol_total <- gm$last_col - gm$first_col + 1L
  # the figure grid's tracks, which the remapped panel rows and columns
  # index (`.panel_cell_mm()` reads a panel's track weight from them)
  lay$grid_widths <- widths
  lay$grid_heights <- heights
  # (with its top marginal, as a lone marginal plot's legend is centred on
  # its panel and marginal)
  lay$legend_span <- range(lay$panel_row, lay$marg_top_row, na.rm = TRUE)
  lay
}

# How far (mm, towards the panels) aligned cell plan `pl`, placed in the
# solved grid `glo` as `placed` (`.comp_placed_lay()`), moves its axis
# title on each side it frees with `type = "label"` or `"space"`
# (`free()`), named `l`, `r`, `b`, `t`: the title then sits as far from
# its panels as on the cell's own layout, next to its own tick labels,
# not at the outer edge of the tracks its neighbours' labels widen (or,
# for `"space"`, past the tracks its labels took no room in). Zero on the
# other sides. `null_mm` is the mm of one `null` unit of the grid
# (w / h); a track between panel and title with no fixed size counts as
# its share of it.
.comp_title_nudge <- function(pl, placed, glo, null_mm = NULL) {
  out <- c(l = 0, r = 0, b = 0, t = 0)
  st <- pl$cell$free
  sides <- names(st)[st %in% c("label", "space")]
  if (!length(sides)) {
    return(out)
  }
  lay <- pl$lay
  own_w <- .unit_parts(lay$widths)
  own_h <- .unit_parts(.lay_heights(lay))
  grid_w <- .unit_parts(glo$widths)
  grid_h <- .unit_parts(glo$heights)
  size <- function(p, at, one) {
    if (!length(at)) {
      return(0)
    }
    one <- if (is.null(one) || !is.finite(one)) 0 else one
    sum(ifelse(p$weight[at] > 0, p$weight[at] * one, p$mm[at]), na.rm = TRUE)
  }
  # (the tracks strictly between `a` and `b`, either order)
  between <- function(a, b) {
    if (is.na(a) || is.na(b) || abs(a - b) < 2L) {
      return(integer())
    }
    seq(min(a, b) + 1L, max(a, b) - 1L)
  }
  # the move towards the panel of a title in track `title` beside panel
  # track `panel` (own indices) placed at `ptitle` / `ppanel` (grid ones)
  move <- function(own, grid, title, panel, ptitle, ppanel, one) {
    if (is.na(title) || is.na(ptitle)) {
      return(0)
    }
    size(grid, between(ptitle, ppanel), one) -
      size(own, between(title, panel), 0) +
      (size(grid, ptitle, one) - size(own, title, 0)) / 2
  }
  w1 <- null_mm[[1]] %||% NA_real_
  h1 <- null_mm[[2]] %||% NA_real_
  for (sd in sides) {
    out[[sd]] <- switch(
      sd,
      l = move(
        own_w,
        grid_w,
        lay$ytitle_col,
        lay$panel_col[1],
        placed$ytitle_col,
        placed$panel_col[1],
        w1
      ),
      r = move(
        own_w,
        grid_w,
        lay$y2title_col,
        lay$panel_col[lay$C],
        placed$y2title_col,
        placed$panel_col[placed$C],
        w1
      ),
      b = move(
        own_h,
        grid_h,
        lay$xtitle_row,
        lay$panel_row[lay$R],
        placed$xtitle_row,
        placed$panel_row[placed$R],
        h1
      ),
      t = move(
        own_h,
        grid_h,
        lay$x2title_row,
        lay$panel_row[1],
        placed$x2title_row,
        placed$panel_row[1],
        h1
      )
    )
  }
  out
}

# The most (mm) a guide laid out across a composition's collected legend
# may take the other way (`.legend_pack(across = )`), as a lone plot's
# (`.legend_across_mm()`): `.LEGEND_SPLIT_MAX_SHARE` of the figure's
# content width `avail_w` (mm) for a legend beside the cells (`side`), of
# its content height `avail_h` for one above or below them (`row`); Inf
# where unknown.
.fig_legend_across <- function(avail_w, avail_h) {
  share <- function(x) {
    if (is.finite(x)) .LEGEND_SPLIT_MAX_SHARE * max(x, 0) else Inf
  }
  c(side = share(avail_w), row = share(avail_h))
}

# Where a composition's collected legend goes: the composition theme's
# `legend.position` ("right", the default, "left", "top", "bottom" or "none").
# An inside position has no cell to sit in, so it falls back to the right.
.fig_legend_side <- function(rt) {
  pos <- .legend_default_position(rt)
  if (
    is.character(pos) && length(pos) == 1L && pos %in% c(.LEGEND_SIDES, "none")
  ) {
    pos
  } else {
    "right"
  }
}

# A declarative key for a guide, so identical guides across sub-plots collapse to
# one (dedupe by spec, not by rendered grob, so robust to position/theme diffs).
# Only identical guides merge, as in patchwork: the key covers the
# whole guide -- its kind, aesthetic and every value of its trained scale
# (title, levels or breaks and limits, labels, the resolved palette / sizes /
# shapes, the NA key, the key glyph and its style) -- so a manual palette
# beside the default one, or a point colour legend beside a bar fill legend
# with the same levels, stay two legends. Left out: closures and environments
# (the scale's `map`), which differ per sub-plot even when the guide draws the
# same, and the guide's position (`guide_legend(position =)`), since a
# collected legend is drawn on the composition's side whatever its cell asked.
.guide_key <- function(g) {
  rlang::hash(.guide_key_data(g))
}

# `x` without its functions, environments and guide positions (`position`,
# `guide_position`), at any depth.
.guide_key_data <- function(x) {
  if (!is.list(x)) {
    return(x)
  }
  keep <- !vapply(
    x,
    function(v) is.function(v) || is.environment(v),
    logical(1)
  )
  if (!is.null(names(x))) {
    keep <- keep & !names(x) %in% c("position", "guide_position")
  }
  lapply(x[keep], .guide_key_data)
}

# Pool the outside guides of sub-plots (`outside`, a list of guide lists, one
# per cell, `.build_outside_guides()`), keeping the first of each distinct
# key. An inside legend stays in its cell.
.pool_guides <- function(outside) {
  out <- list()
  seen <- character(0)
  for (g in unlist(outside, recursive = FALSE)) {
    k <- .guide_key(g)
    if (!k %in% seen) {
      seen <- c(seen, k)
      out <- c(out, list(g))
    }
  }
  out
}

# Whether figure band `kind` (`.BANDS`) of composition `comp` spans its
# cells' panel columns: only where the composition's own theme
# (`compose_annotation()`'s or `theme()` on the composition) sets the
# band's position setting to "panel". patchwork spans its annotation
# across the whole figure whatever that setting, and so does a
# composition by default; a theme a cell brings, or the theme defaults,
# leave it so.
.comp_band_on_panels <- function(comp, kind) {
  key <- .BANDS[[kind]]$position
  !is.null(key) &&
    !is.null(comp@theme) &&
    identical(comp@theme[[key]], "panel")
}

# Figure-level title / subtitle / caption bands: across the whole grid, or
# across the cells' panel columns where the composition's own theme aligns
# them with the panels (`.comp_band_on_panels()`).
.draw_figure_bands <- function(scene, comp, glo, rt0) {
  # (each wraps to the width its rows were measured at, `title_w` /
  # `caption_w` mm; NA: unknown, one line)
  band <- function(scene, kind, row, w) {
    if (is.na(row)) {
      return(scene)
    }
    pc <- glo$band_cols
    on_panels <- .comp_band_on_panels(comp, kind) && !is.null(pc)
    .draw_band_kind(
      scene,
      kind,
      row,
      if (on_panels) pc[2] - pc[1] + 1L else glo$ncol_total,
      comp@labels[[kind]],
      rt0,
      w %||% glo$band_w %||% NA_real_,
      col = if (on_panels) pc[1] else 1L
    )
  }
  scene <- band(scene, "title", glo$figtitle_row, glo$title_w)
  scene <- band(scene, "subtitle", glo$figsubtitle_row, glo$title_w)
  band(scene, "caption", glo$figcaption_row, glo$caption_w)
}

# Composition `comp` (scope `scope`) as `.draw_composition()` lays it out
# under placement `place`: its cells that are plots with insets align their
# plots, the insets drawn over them (`.comp_overlays()`, whose list this
# returns), and a composition of one plot with insets collects no legend
# of its own: it has nothing to share one with, and its insets are placed
# against the plot, legend included.
.comp_draw_prep <- function(comp, scope = NULL, place = NULL) {
  ov <- .comp_overlays(comp, scope)
  if (ov$single && !isTRUE(place$up)) {
    ov$comp@guides <- "keep"
  }
  ov
}

# Draw a composition into the current viewport (so nesting works): push the
# shared grid, draw figure bands, the collected legend, then each sub-plot.
# `page` is the (width, height) in inches of the box it is drawn into: the
# figure's for the top-level composition, its cell's for a nested one;
# NULL when that is unknown. `scope` is the composition's scope
# (`.comp_scope()`), which names its cells and its collected legend; `place`
# its placement in its parent (`.comp_place()`), NULL at the top level. `ctx`
# is the compile context (R/context.R); the figure level (its collected
# legend) draws in a plot context of its own, each cell in its own.
.draw_composition <- function(
  scene,
  comp,
  page = NULL,
  scope,
  place = NULL,
  ctx
) {
  ov <- .comp_draw_prep(comp, scope, place)
  comp <- ov$comp
  scope <- ov$scope
  overlays <- ov$overlays
  collect <- identical(comp@guides, "collect")
  # (a nested composition whose legend its parent collected keeps the plans
  # made for that, `.comp_collect_up()`, and draws no legend of its own:
  # its cells still leave the collected guides out. Those plans were built
  # for the nested composition's share of its parent's page, not for the
  # block it is drawn on (`.comp_block_draw()`): a build reads its box only
  # to estimate the panel length its date breaks fit (`.comp_build_pages()`),
  # which the block refits (`.comp_nested_refit()`), and the plans are
  # solved here on `page`, so they draw as plans built for the block would)
  cp <- place$plans %||%
    .comp_plans(comp, scope, ctx, page = page, place = place)
  plans <- cp$plans
  figguides <- if (collect && !isTRUE(place$up)) cp$guides else list()
  # Figure-level chrome (title/subtitle/caption bands, the collected legend, panel
  # gap, tags) honours a theme set on the composition (compose_annotation(theme=)),
  # else the first themed sub-plot's (see `.comp_figure_theme()`). Sub-plots
  # resolve their own theme in `.plan_plot`.
  rt0 <- .resolve_theme(.comp_figure_theme(comp))
  # (a collected legend beside the cells wraps into columns that fit the
  # height its rows get of the figure's content height)
  m_fig <- .comp_apply_band_trim(
    rep_len(rt0[["plot.margin"]] %||% 0, 4L),
    place$trim
  )
  avail_h <- if (!is.null(page)) page[2] * 25.4 - m_fig[1] - m_fig[3] else Inf
  # (and the bands and a collected legend above or below them wrap to its
  # content width)
  avail_w <- if (!is.null(page)) page[1] * 25.4 - m_fig[2] - m_fig[4] else Inf
  glo <- .composition_grid(plans, comp, rt0, figguides, avail_h, avail_w)
  # Default mark colours: each cell takes its own theme's; the collected
  # legend keys take the composition theme's, else the first sub-plot's, in
  # the figure level's own plot context, dropped afterwards.
  # The collected legend keys its swatches (a hoverable element per series)
  # when any cell is interactive, as a single plot's legend does.
  fig_ctx <- .plot_ctx(
    ctx,
    scope = scope,
    theme = if (!is.null(.theme_geom(comp@theme))) {
      comp@theme
    } else {
      # (the first cell's that draws a plot, else the first plot's of a
      # nested composition)
      first <- Find(Negate(is.null), lapply(plans, `[[`, "spec")) %||%
        .composition_leaf_plots(comp)[1][[1]]
      if (is.null(first)) .theme_auto() else .theme_of(first)
    },
    legend_interactive = any(vapply(plans, .comp_plan_interactive, NA))
  )
  old_ctx <- .ctx_bind(fig_ctx)
  on.exit(.ctx_bind(old_ctx), add = TRUE)

  # The figure keeps the theme's `plot.margin` around its grid, as a single
  # plot does (`.dp_push_frame()`); without it the first row's panels would
  # touch the top edge and the last column's the right edge.
  m <- rep_len(rt0[["plot.margin"]] %||% 0, 4L) # (t, r, b, l) mm
  # Its insets are placed in the whole figure, bands and legend included:
  # those with `on_top = FALSE` behind the cells, the rest over them once
  # the grid is drawn.
  box_mm <- if (!is.null(page)) page * 25.4
  scene <- .draw_insets(
    scene,
    comp,
    on_top = FALSE,
    box_mm = box_mm,
    scopes = scope$insets,
    ctx = ctx
  )
  # nested as a block of its parent: no margin of its own on a trimmed
  # side, and the end tick labels of its cells there overhang into the room
  # past the block (`.comp_block_draw()`)
  m <- .comp_apply_band_trim(m, place$trim)
  room <- .band_room(place$trim_room)
  if (any(room > 0)) {
    attr(m, "overhang") <- unname(room[c("top", "right", "bottom", "left")])
  }
  # (how far its box's top and bottom edges are from the page's: 0 on a
  # page of its own, the rest of its parent's figure for a nested one,
  # which a y title centred on its panels may reach into)
  page_room <- place$page_room %||% c(0, 0)
  page_room2 <- place$page_room2 %||% page_room
  attr(m, "page_room") <- page_room
  attr(m, "page_room2") <- page_room2
  # End tick labels of the cells on the figure's edge get the room the margin
  # and the tracks outside them cannot give, as a single plot's do:
  # the spacer widens the margin frame, so no grid index moves.
  if (!is.null(page)) {
    run <- function(plans) {
      .comp_solve(
        comp,
        plans,
        rt0,
        figguides,
        m,
        page,
        avail_h,
        avail_w,
        pool = collect && !isTRUE(place$up)
      )
    }
    # (a date cell whose drawn panel holds other breaks than the
    # provisional grid's is built again once, `.comp_solve_refit()`)
    solved <- if (is.function(cp$redo)) {
      .comp_solve_refit(run, plans, cp$redo, page, ctx)
    } else {
      run(plans)
    }
    comp <- solved$comp
    plans <- solved$plans
    glo <- solved$glo
    figguides <- solved$figguides
    m <- solved$m
  }
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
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
  scene <- vellum::vl_push(scene, vellum::vl_viewport(row = 2, col = 2))
  scene <- vellum::vl_push(
    scene,
    vellum::vl_viewport(
      layout = vellum::vl_grid_layout(glo$widths, glo$heights)
    )
  )
  scene <- .draw_figure_bands(scene, comp, glo, rt0)
  if (collect && length(glo$figguides)) {
    .ctx_add_lint_legend(ctx, .scope_name(scope, "legend"), glo$figguides)
  }
  if (collect && length(glo$figguides) && !is.na(glo$figlegend_col)) {
    span <- glo$panel_row_span
    # (taller than the panel rows, it centres on the cells' rows, whose
    # height it packed into, `.composition_grid()`)
    if (!is.null(page)) {
      one_h <- .comp_null_mm(glo, m, page)[["h"]]
      hp <- .unit_parts(glo$heights)
      row_mm <- ifelse(hp$weight > 0, hp$weight * one_h, hp$mm)
      panel_h <- sum(row_mm[span[1]:span[2]], na.rm = TRUE)
      if (isTRUE(glo$figlegend_pack$height > panel_h + 0.01)) {
        span <- glo$cell_row_span
        # (taller than those too, as it can be beside bands aligned with
        # the panels, it centres on the rows its column has free: the
        # cells' and those bands', which leave its column empty)
        cell_h <- sum(row_mm[span[1]:span[2]], na.rm = TRUE)
        if (isTRUE(glo$figlegend_pack$height > cell_h + 0.01)) {
          span <- glo$figlegend_free_span %||% span
        }
      }
    }
    scene <- .draw_legends(
      scene,
      list(
        row = span[1],
        col = glo$figlegend_col,
        rowspan = span[2] - span[1] + 1L
      ),
      glo$figlegend_pack,
      rt0,
      scope = scope
    )
  }
  if (collect && length(glo$figguides) && !is.na(glo$figlegend_row)) {
    span <- glo$panel_col_span
    scene <- .draw_legends(
      scene,
      list(
        row = glo$figlegend_row,
        col = span[1],
        colspan = span[2] - span[1] + 1L
      ),
      glo$figlegend_pack,
      rt0,
      just = .legend_row_just(rt0),
      scope = scope
    )
  }
  # Each cell's panel mm size on the page, for emitters that fit text to it;
  # unknown (NULL) without a page.
  one <- if (!is.null(page)) {
    as_list <- function(u) lapply(seq_along(u), function(i) u[i])
    wu <- as_list(glo$widths)
    hu <- as_list(glo$heights)
    mm <- .panel_mm(wu, hu, page[1], page[2], list(plot.margin = m))
    list(mm = mm, grid = .comp_grid_mm(glo, mm))
  }
  cell_panel_mm <- function(i) {
    if (is.null(one) || !all(is.finite(one$mm))) {
      return(NULL)
    }
    out <- .comp_cell_panel_mm(glo, i, one$grid)
    if (isTRUE(plans[[i]]$lay$respect)) {
      out[] <- min(out)
    }
    # mm per null unit of the figure grid (see `.lay_panel_mm()`)
    attr(out, "per_null") <- one$mm
    if (all(out > 0)) out
  }
  # Each cell draws through the plot drawer into its tracks of the shared
  # grid, in its own plot context (the plan's), with its panel's size.
  # Whether a cell's legend beside its panels fits beside its panel rows (and
  # a top marginal), where a vertical `legend.justification` places it:
  # NA without a page, which keeps it centred.
  side_fit <- function(i, lay) {
    out <- c(left = NA, right = NA)
    if (is.null(one) || !is.finite(one$mm[["h"]])) {
      return(out)
    }
    hp <- .unit_parts(glo$heights)
    row_mm <- ifelse(hp$weight > 0, hp$weight * one$mm[["h"]], hp$mm)
    span <- lay$legend_span
    room <- if (!is.null(lay$legend_span_mm)) {
      diff(lay$legend_span_mm)
    } else {
      sum(row_mm[span[1]:span[2]], na.rm = TRUE)
    }
    m_leg <- .legend_metrics(plans[[i]]$rt)
    for (sd in names(out)) {
      g <- lay$legend_groups[[sd]]
      if (length(g)) {
        h <- lay$legend_side_avail_h[[sd]] %||% Inf
        a <- lay$legend_side_across %||% Inf
        out[[sd]] <- .legend_tallest_mm(g, m_leg, h, across = a) +
          sum(m_leg$margin[c(1, 3)]) <=
          room + 0.01
      }
    }
    out
  }
  # How far (mm, down) a centred legend beside a cell's panels moves to
  # stay in the room its column gives it (`.comp_legend_bounds()`): a
  # legend taller than its panel rows, centred on them, would run past the
  # page's edge or into the cell beside it. 0 where it fits centred.
  side_shift <- function(i, lay) {
    out <- c(left = 0, right = 0)
    if (is.null(one) || !is.finite(one$mm[["h"]])) {
      return(out)
    }
    hp <- .unit_parts(glo$heights)
    row_mm <- ifelse(hp$weight > 0, hp$weight * one$mm[["h"]], hp$mm)
    top_of <- c(0, cumsum(ifelse(is.na(row_mm), 0, row_mm)))
    span <- lay$legend_span
    mid <- if (!is.null(lay$legend_span_mm)) {
      mean(lay$legend_span_mm)
    } else {
      (top_of[span[1]] + top_of[span[2] + 1L]) / 2
    }
    bounds <- .comp_legend_bounds(plans, glo, i, top_of, m)
    m_leg <- .legend_metrics(plans[[i]]$rt)
    for (sd in names(out)) {
      g <- lay$legend_groups[[sd]]
      if (!length(g)) {
        next
      }
      h <- lay$legend_side_avail_h[[sd]] %||% Inf
      a <- lay$legend_side_across %||% Inf
      half <- (.legend_tallest_mm(g, m_leg, h, across = a) +
        sum(m_leg$margin[c(1, 3)])) /
        2
      # (one taller than its room stays centred: the solve packed or left
      # it out)
      if (2 * half <= bounds[2] - bounds[1] + 0.01) {
        at <- min(max(mid, bounds[1] + half), bounds[2] - half)
        out[[sd]] <- at - mid
      }
    }
    out
  }
  # The insets of the cells that are plots with insets, behind every cell.
  scene <- .comp_draw_overlays(scene, overlays, plans, glo, one$mm, FALSE)
  # Opaque cells draw first: a block's box reaches to the middle of the gap
  # beside it, and its plot background would otherwise cover the end tick
  # labels an aligned neighbour lets overhang into that gap.
  for (i in seq_along(plans)) {
    pl <- plans[[i]]
    if (.comp_block(pl) && isTRUE(pl$drawn)) {
      scene <- .comp_block_draw(
        scene,
        pl,
        glo,
        i,
        one$mm,
        m,
        page_room,
        plans,
        page_room2
      )
    }
  }
  for (i in seq_along(plans)) {
    pl <- plans[[i]]
    if (.comp_block(pl)) {
      next
    }
    if (any(glo$map[[i]]$region$collapsed)) {
      # (its legend beside its panels fits and moves as an aligned cell's,
      # read off its region's grid rows)
      legend <- function(placed, span_mm) {
        on_grid <- placed
        rg <- glo$map[[i]]$region
        on_grid$legend_span <- rg$rows
        # (on a side it lays out itself the panel rows are its own, inside
        # its region: their place on the page, below its area's top)
        if (any(rg$own[c("t", "b")]) && !is.null(span_mm)) {
          hp <- .unit_parts(glo$heights)
          h <- ifelse(hp$weight > 0, hp$weight * one$mm[["h"]], hp$mm)
          top <- sum(h[seq_len(glo$map[[i]]$first_row - 1L)], na.rm = TRUE)
          on_grid$legend_span_mm <- top + span_mm
        }
        list(fit = side_fit(i, on_grid), shift = side_shift(i, on_grid))
      }
      scene <- .comp_region_draw(scene, pl, glo, i, one, legend)
      next
    }
    .ctx_set_panel_mm(pl$ctx, cell_panel_mm(i))
    placed <- .comp_placed_lay(
      pl$lay,
      glo$map[[i]],
      glo$heights,
      glo$widths
    )
    placed$legend_side_fit <- side_fit(i, placed)
    placed$legend_side_shift <- side_shift(i, placed)
    placed$title_nudge <- .comp_title_nudge(pl, placed, glo, one$mm)
    scene <- .draw_planned(scene, pl, placed = placed)
  }
  # The insets over the cells that are plots with insets, once every cell
  # is drawn: an inset reaching to its block's edge is not painted over by
  # the end tick labels a neighbour drawn later lets overhang into the gap.
  scene <- .comp_draw_overlays(scene, overlays, plans, glo, one$mm, TRUE)
  for (i in which(!is.na(glo$tags))) {
    scene <- .draw_tag_corner(scene, glo$map[[i]], glo$tags[i], rt0)
  }
  scene <- vellum::vl_pop(vellum::vl_pop(vellum::vl_pop(scene)))
  .draw_insets(
    scene,
    comp,
    on_top = TRUE,
    box_mm = box_mm,
    scopes = scope$insets,
    ctx = ctx
  )
}

# The end-tick spacer (mm per side, t / r / b / l) an aligned composition
# needs around its grid: each cell's end tick labels on a figure edge
# must fit in the figure margin `m`, the tracks between the cell's panel and
# that edge, and the end gap of its panel, which the spacer itself shrinks.
# The cell sizes come from the solved figure grid on the `page` (inches).
# Aspect-locked cells (whose panel size the grid alone does not give) get none.
# A left / right spacer narrows the panels, so the cells' x labels wrap
# again to the narrower panels while the spacer is solved, as a lone
# plot's do (`.layout_spacers()`): `refresh(s)`, when given, returns the
# plans and grid with the labels wrapped for the spacer `s`, which the
# need at `s` is measured on.
.comp_overhang_spacer <- function(comp, plans, glo, m, page, refresh = NULL) {
  zero <- c(t = 0, r = 0, b = 0, l = 0)
  if (any(vapply(plans, function(pl) isTRUE(pl$lay$respect), NA))) {
    return(zero)
  }
  as_list <- function(u) lapply(seq_along(u), function(i) u[i])
  nr <- as.integer(comp@nrow)
  nc <- as.integer(comp@ncol)
  # (the cells as the grid `glo` places them)
  cells_of <- function(plans, glo) {
    wu <- as_list(glo$widths)
    hu <- as_list(glo$heights)
    cells <- lapply(seq_along(plans), function(i) {
      pl <- plans[[i]]
      # (a block gets its spacer from its own solve, inside its area)
      if (.comp_block(pl)) {
        return(NULL)
      }
      gm <- glo$map[[i]]
      e <- .comp_cell_area(comp, i)
      rt <- .rt_dropping(pl$rt, pl$dropped_tracks)
      rt[["plot.margin"]] <- m # the figure's margin is the room at its edge
      hv <- .hv_roles(pl$built$scales$x, pl$built$scales$y, pl$flip)
      list(
        pl = pl,
        rt = rt,
        gm = gm,
        i = i,
        xrot = .axis_rot(hv$h, rt[["axis.text.x"]]),
        yrot = .axis_rot(hv$v, rt[["axis.text.y"]]),
        edge = c(
          t = e$r == 1L,
          r = e$c + e$cs - 1L == nc,
          b = e$r + e$rs - 1L == nr,
          l = e$c == 1L
        ),
        outer = list(
          t = seq_len(gm$panel_row - 1L),
          b = seq_along(hu)[-seq_len(gm$panel_row_last)],
          l = seq_len(gm$panel_col - 1L),
          r = seq_along(wu)[-seq_len(gm$panel_col_last)]
        )
      )
    })
    list(
      cells = Filter(Negate(is.null), cells),
      wu = wu,
      hu = hu,
      glo = glo
    )
  }
  base <- cells_of(plans, glo)
  rt_page <- list(plot.margin = m)
  null_mm <- function(s, wu, hu) {
    .panel_mm(
      wu,
      hu,
      page[1] - (s[["l"]] + s[["r"]]) / 25.4,
      page[2] - (s[["t"]] + s[["b"]]) / 25.4,
      rt_page
    )
  }
  .solve_overhang(function(s) {
    at <- if (is.null(refresh)) {
      base
    } else {
      r <- refresh(s)
      cells_of(r$plans, r$glo)
    }
    one <- null_mm(s, at$wu, at$hu)
    if (!all(is.finite(one))) {
      return(s) # no grid left to place: keep what was found
    }
    need <- zero
    grid_mm <- .comp_grid_mm(at$glo, one)
    for (cl in at$cells) {
      n <- .tick_overhang_spacer(
        cl$pl$built,
        cl$pl$flip,
        cl$rt,
        .comp_cell_panel_mm(at$glo, cl$i, grid_mm),
        cl$xrot,
        cl$yrot,
        cl$pl$lay$xwrap_mm %||% NA_real_,
        at$wu,
        at$hu,
        cl$pl$co,
        cl$outer,
        cur = s,
        x2wrap_mm = cl$pl$lay$x2wrap_mm %||% NA_real_
      )
      need <- pmax(need, ifelse(cl$edge, n, 0))
    }
    need
  })
}

# The plans of an aligned composition drawn on a `page` (inches) with their
# long x tick labels wrapped to the width of their cell's panel, as a single
# plot wraps them (`.build_layout()`): each plan whose neighbouring
# labels collide gets its budgets (`lay$xwrap_mm`, which the axis drawer
# reads) and the wrapped label row's height (`lay$xlabels_h`, which its
# track model and so the merged grid read); the others have both cleared. A secondary x axis's
# labels wrap the same way (`lay$x2wrap_mm`, `lay$x2labels_h`). The
# panel widths come from the figure grid `glo` inside the margin `m` (mm,
# t / r / b / l). `engaged` (per cell, `c(x = , x2 = )`, `.comp_x_engaged()`)
# keeps a cell's labels wrapping once they wrapped while the end spacer is
# solved, as a lone plot's do (`.x_wrap_at()`).
.comp_wrap_x <- function(plans, glo, m, page, enabled = TRUE, engaged = NULL) {
  for (i in seq_along(plans)) {
    plans[[i]]$lay$xwrap_mm <- NA_real_
    plans[[i]]$lay["xlabels_h"] <- list(NULL)
    plans[[i]]$lay$x2wrap_mm <- NA_real_
    plans[[i]]$lay["x2labels_h"] <- list(NULL)
  }
  # (`enabled = FALSE`: a figure too short for its rows keeps them on one
  # line)
  if (!enabled) {
    return(.comp_refresh_tracks(plans))
  }
  one <- .comp_null_mm(glo, m, page)
  if (!is.finite(one[["w"]])) {
    return(.comp_refresh_tracks(plans))
  }
  # each row of cells may give its wrapped labels its share of the figure
  # height (by the rows' weights), as a single plot gives its one row the page
  hw <- vapply(
    seq_along(glo$heights),
    function(k) .null_weight(glo$heights[k]),
    numeric(1)
  )
  avail_h <- page[2] * 25.4 - m[1] - m[3]
  grid_mm <- .comp_grid_mm(glo, one)
  for (i in seq_along(plans)) {
    pl <- plans[[i]]
    if (.comp_block(pl)) {
      next
    }
    rt <- .rt_dropping(pl$rt, pl$dropped_tracks)
    el <- rt[["axis.text.x"]]
    hsc <- .hv_roles(pl$built$scales$x, pl$built$scales$y, pl$flip)$h
    gm <- glo$map[[i]]
    w <- .comp_cell_panel_mm(glo, i, grid_mm)[["w"]]
    # (a panel area spanning several rows has all of their shares)
    rg <- gm$region
    rows_w <- if (isTRUE(rg$collapsed[["row"]])) {
      sum(hw[rg$rows[1]:rg$rows[2]])
    } else {
      hw[gm$panel_row]
    }
    row_h <- avail_h * rows_w / sum(hw)
    # The wrap budgets for scale `sc`'s labels, NA when they keep one line
    # (they fit, or wrap too tall for the figure), measured as a single
    # plot's are (`.x_wrap_at()`).
    eng <- engaged[[i]] %||% c(x = FALSE, x2 = FALSE)
    wrap_of <- function(sc, tick, top = FALSE) {
      .x_wrap_at(
        sc,
        rt,
        w,
        row_h,
        engaged = eng[[if (top) "x2" else "x"]],
        tick = tick,
        top = top
      )
    }
    # (the one wrap rule of a plot, `.x_wrap_allowed()`)
    if (
      .axis_shows_labels(hsc) &&
        .x_wrap_allowed(
          hsc,
          rt,
          .axis_rot(hsc, el),
          .axis_guide_of(hsc)$n.dodge %||% 1L,
          pl$lay$respect,
          FALSE,
          pl$built$free_x
        )
    ) {
      wrap <- wrap_of(hsc, .axis_tick_room(rt, "x.bottom", hsc))
      if (.any_wrap(wrap)) {
        plans[[i]]$lay$xwrap_mm <- wrap
        plans[[i]]$lay$xlabels_h <- .x_track_h(
          rt,
          hsc$labels,
          .axis_tick_room(rt, "x.bottom", hsc),
          0,
          wrap
        )
      }
    }
    # A secondary x axis wraps the same way, unless its own guide
    # rotates, staggers or hides its labels.
    x2 <- hsc$sec
    if (
      !is.null(x2) &&
        .axis_shows_labels(x2) &&
        .x_wrap_allowed(
          x2,
          rt,
          .axis_rot(x2, rt[["axis.text.x.top"]]),
          .axis_guide_of(x2)$n.dodge %||% 1L,
          pl$lay$respect
        )
    ) {
      wrap <- wrap_of(
        x2,
        .axis_tick_room(rt, "x.top", x2, sec = TRUE),
        top = TRUE
      )
      if (.any_wrap(wrap)) {
        plans[[i]]$lay$x2wrap_mm <- wrap
        plans[[i]]$lay$x2labels_h <- .x_track_h(
          rt,
          x2$labels,
          .axis_tick_room(rt, "x.top", x2, sec = TRUE),
          0,
          wrap,
          top = TRUE
        )
      }
    }
  }
  .comp_refresh_tracks(plans)
}

# Whether a composition cell's plan draws a legend beside its panels.
.comp_side_legend <- function(pl) {
  g <- .legend_groups(pl$guides, pl$rt)
  length(c(g$left, g$right)) > 0L
}

# The room (mm from the top of the grid `glo`, `c(lo, hi)`) a legend beside
# cell `i`'s panels has in its column: from the nearest cell above it that
# draws a side legend too, or is a drawn block or a cell whose panel area
# spans several columns, else the top of the cells' rows, to the nearest
# such cell below it, else the bottom of the cells' rows. A block is laid
# out over its composition column's whole width, so its panels, row
# strips, secondary axis and legend can lie where the legend reaches past
# its own rows, and a spanning panel covers the legend's column. The cells'
# rows
# stop at the figure's title, subtitle and caption (and a collected legend
# above or below the cells), which a cell's legend never reaches into; with
# none of those on a side, the figure margin `m` there is room too. `top_of`
# is where each grid row starts (mm from the grid's top).
.comp_legend_bounds <- function(plans, glo, i, top_of, m) {
  gm <- glo$map[[i]]
  span <- glo$cell_row_span %||% c(1L, length(top_of) - 1L)
  end <- top_of[length(top_of)]
  cells_top <- top_of[span[1]]
  cells_bottom <- top_of[span[2] + 1L]
  lo <- if (cells_top > 0.01) cells_top else -m[1]
  hi <- if (cells_bottom < end - 0.01) cells_bottom else end + m[3]
  grow <- glo$merged$grow
  ci <- gm$cell$c + c(0L, (gm$cell$cs %||% 1L) - 1L)
  for (j in seq_along(plans)[-i]) {
    gj <- glo$map[[j]]
    pj <- plans[[j]]
    cj <- gj$cell$c + c(0L, (gj$cell$cs %||% 1L) - 1L)
    if (ci[2] < cj[1] || ci[1] > cj[2]) {
      next
    }
    if (
      !.comp_side_legend(pj) &&
        !(.comp_block(pj) && isTRUE(pj$drawn)) &&
        !isTRUE(gj$region$collapsed[["col"]])
    ) {
      next
    }
    last_r <- gj$cell$r + (gj$cell$rs %||% 1L) - 1L
    if (last_r < gm$cell$r) {
      lo <- max(lo, top_of[max(grow[[last_r]]) + 1L])
    } else if (gj$cell$r > gm$cell$r) {
      hi <- min(hi, top_of[min(grow[[gj$cell$r]])])
    }
  }
  c(lo, hi)
}

# The y title (`sec`: the secondary one) cell plan `pl` draws: its name and
# element, or NULL for none: a block (which lays its titles out itself),
# no name, a blank element, no title track, or a title the solve left out.
.comp_cell_ytitle <- function(pl, sec) {
  if (.comp_block(pl)) {
    return(NULL)
  }
  sc <- if (sec) pl$vshared$sec else pl$vshared
  el <- pl$rt[[if (sec) "axis.title.y.right" else "axis.title.y"]]
  col <- if (sec) pl$lay$y2title_col else pl$lay$ytitle_col
  gone <- if (sec) {
    isTRUE(pl$y2title_dropped)
  } else {
    isTRUE(pl$ytitle_dropped) ||
      .track_dropped(pl$dropped_tracks, "axis-y-title")
  }
  if (
    is.null(sc) ||
      gone ||
      is.null(sc$name) ||
      identical(sc$name, "") ||
      .is_blank(el) ||
      length(col) != 1L ||
      is.na(col)
  ) {
    return(NULL)
  }
  list(name = sc$name, el = el)
}

# The composition column a y title (`sec`: a secondary one) of a cell at
# `cell` (its grid position) sits beside: its first column, or its last
# for a secondary title.
.comp_ytitle_col <- function(cell, sec) {
  if (sec) cell$c + (cell$cs %||% 1L) - 1L else cell$c
}

# May composition `x` (a nested block's) draw a y title (`sec`: a
# secondary one)? It holds a plot whose y title is not blanked with
# `labs(y = "")` (and, for a secondary one, a scale with a secondary
# axis). A spacer draws none; anything else may.
.comp_may_title_y <- function(x, sec = FALSE) {
  if (S7::S7_inherits(x, PlotComposition)) {
    return(any(vapply(x@plots, .comp_may_title_y, NA, sec = sec)))
  }
  if (S7::S7_inherits(x, Spacer)) {
    return(FALSE)
  }
  if (S7::S7_inherits(x, PlotSpec)) {
    if (sec) {
      return(any(vapply(
        x@scales,
        function(sc) !is.null(tryCatch(sc@sec_axis, error = function(e) NULL)),
        NA
      )))
    }
    return(!identical(x@labels$y, ""))
  }
  TRUE
}

# Is cell plan `pl` a nested composition that may draw a y title (`sec`:
# a secondary one) running past its block (`.comp_may_title_y()`)?
.comp_nested_titles <- function(pl, sec) {
  .comp_block(pl) && !is.null(pl$nested) && .comp_may_title_y(pl$nested, sec)
}

# How far the y titles (`sec`: the secondary ones) of the nested
# composition in block `i` of the grid `glo` may run past the block's top
# and bottom edges (mm; `h`, the grid's row heights) towards the nearest
# cell above and below it in its column (`plans`, the cells' plans):
#
# * a cell that keeps a y title there: into what that title's ink leaves
#   of the height between the block and its panel rows, beside its rows
#   too where its ink ends inside them (`.comp_ytitle_overshoot()`). That
#   title was laid out first and may take all of it; the two inks may
#   touch by `.YTITLE_TOUCH_MM`.
# * another nested composition that may draw titles there: half the
#   height between them, the other half being its own.
# * any other cell: not past the block, as the cell's tick labels or
#   panel may sit where the block's titles would run.
#
# Inf where no cell is (the page's edge bounds them); an empty cell bounds
# nothing.
.comp_block_title_caps <- function(plans, glo, i, h, sec) {
  gi <- glo$map[[i]]
  col <- .comp_ytitle_col(gi$cell, sec)
  between <- function(a, b) if (b >= a) sum(h[a:b]) else 0
  near <- list(up = NULL, down = NULL)
  for (j in seq_along(plans)) {
    gj <- glo$map[[j]]
    pj <- plans[[j]]
    if (
      j == i ||
        (.comp_block(pj) && !isTRUE(pj$drawn)) ||
        .comp_ytitle_col(gj$cell, sec) != col
    ) {
      next
    }
    d <- if (gj$last_row < gi$first_row) {
      "up"
    } else if (gj$first_row > gi$last_row) {
      "down"
    }
    if (is.null(d)) {
      next
    }
    far <- if (d == "up") {
      gi$first_row - gj$last_row
    } else {
      gj$first_row - gi$last_row
    }
    if (is.null(near[[d]]) || far < near[[d]]$far) {
      near[[d]] <- list(far = far, js = j)
    } else if (far == near[[d]]$far) {
      near[[d]]$js <- c(near[[d]]$js, j)
    }
  }
  caps <- c(Inf, Inf)
  for (k in 1:2) {
    d <- c("up", "down")[k]
    for (j in near[[d]]$js) {
      gj <- glo$map[[j]]
      pj <- plans[[j]]
      rows <- if (.comp_block(pj)) {
        c(gj$first_row, gj$last_row)
      } else {
        gj$region$rows
      }
      gap <- if (d == "up") {
        between(rows[2] + 1L, gi$first_row - 1L)
      } else {
        between(gi$last_row + 1L, rows[1] - 1L)
      }
      t <- .comp_cell_ytitle(pj, sec)
      cap <- if (.comp_nested_titles(pj, sec)) {
        .ytitle_share(gap, Inf)
      } else if (!is.null(t)) {
        wrap <- (pj$wraps %||% .comp_no_wraps())[[if (sec) "y2" else "y"]]
        o <- .comp_ytitle_overshoot(t, between(rows[1], rows[2]), wrap)
        max(gap - o[[if (d == "up") "down" else "up"]], 0) +
          .YTITLE_TOUCH_MM / 2
      } else {
        0
      }
      caps[k] <- min(caps[k], cap)
    }
  }
  pmax(caps, 0)
}

# The height between two y titles' panel rows (`gap`, mm) that one of
# them may run into when the other's ink runs `other` mm past its own rows
# towards it (negative: the other's ink ends inside its rows, which then
# leave the rest of their height free too): what the other leaves, and at
# least half. Two inks that just meet may touch by `.YTITLE_TOUCH_MM`, so a
# title whose share is a hair short of what it needs is kept: the sizes
# are measured on the grid before it is laid out again, which can move
# them by a fraction of a millimetre.
.ytitle_share <- function(gap, other) {
  max(gap / 2, gap - other) + .YTITLE_TOUCH_MM / 2
}

# The fits of the y titles `kept` (logical, one per cell) beside each
# other, starting from their fits alone (`alone`): `judge(i, kept, fs)` is
# title `i`'s fit beside the others as fits `fs` draw them. A wrap a
# neighbour takes changes how far its ink runs, so the titles are judged
# again on the fits the pass before left until a pass changes nothing; a
# fit is only safe once the neighbours it was judged against keep the fits
# they have. Two titles can flip each other between one line and a wrap
# for ever (each fits on one line beside the other wrapped, and wraps
# beside it on one line): such a set has no fits that hold, and its titles
# are all "drop", so the set is not kept. `max_pass` bounds the passes.
.ytitle_kept_fits <- function(alone, kept, judge, max_pass = 8L) {
  fs <- alone
  for (pass in seq_len(max_pass)) {
    now <- fs
    for (i in which(kept)) {
      now[i] <- list(judge(i, kept, fs))
    }
    if (identical(now, fs)) {
      return(fs)
    }
    fs <- now
  }
  fs[kept] <- list("drop")
  fs
}

# How far (mm) the inks of two y titles stacked in a column may touch.
.YTITLE_TOUCH_MM <- 0.11

# How far the ink of a y title (`t`: its `name` and element `el`) on panel
# rows `rows_h` mm tall runs past them (mm, `up` and `down`; negative where
# it ends inside them), wrapped to `wrap` mm (NA: one line): centred on the
# rows less its own margins, its longest word included.
.comp_ytitle_overshoot <- function(t, rows_h, wrap = NA_real_) {
  ext <- .ytitle_extent(t$name, t$el, wrap)
  over <- (max(ext$len, ext$word) - (rows_h - .margin_v(t$el))) / 2
  tm <- .el_margin(t$el)
  c(up = over - tm[1], down = over - tm[3])
}

# An aligned composition's cells with their axis titles wrapped to their
# room in the grid `glo`, on a `page` (inches) inside the margin `m` (mm), as
# a lone plot's titles wrap (`.build_layout()`), in one of three stages
# (`what`), each read off the grid the stage before left (`.comp_solve()`
# lays it out again between them):
#
# * "legend": a legend beside a cell's panels (centred on its panel rows,
#   `.comp_placed_lay()`) taller than the room it has in its column (from
#   the nearest cell above it that has a side legend too, else the figure's
#   top edge, to the nearest such cell below it, else the bottom edge, `m`
#   included) packs into key
#   columns that fit, as a lone plot's does. One that does not fit
#   even packed, or whose columns would take more than
#   `.LEGEND_SPLIT_MAX_SHARE` of the width it shares with the cell's panels,
#   is left out of that cell (`legend_dropped`), rather than run
#   into a neighbour's. A legend above or below a cell's panels wraps its
#   keys into rows as wide as the room centred on its panel columns that
#   its composition column's tracks give (`row_fit`), as a lone plot's
#   wraps to its page; one with a key wider than that is left out of that
#   cell (`legend_rows_dropped`). First, so the titles wrap to the panels
#   it leaves.
# * "strip": long facet strip labels wrap to the width of the cell's
#   panels, as a lone plot's do to its panels (`.strip_wrap_fit()`), the
#   strips taking at most `.STRIP_WRAP_MAX_SHARE` of the height of the
#   cell's row in the grid between them. Before the titles, whose room the
#   strip rows take.
# * "x": an x-axis title wider than its room wraps to it: the room
#   centred under its panel columns that its composition column's tracks
#   give, as a lone plot's title takes the room centred under its panels;
#   one whose room is narrower than three characters, or which wrapped
#   would be taller than a panel row, is left out (`xtitle_dropped`), unless
#   `drop_x` is FALSE, when it keeps the wrap it has. Before the y titles,
#   whose room its rows take.
# * "y": a y-axis title (and a secondary one) longer than the panels
#   it spans are tall (its panel rows, with the rows between them) wraps to
#   their height; one still too long, or taking more than
#   `.YTITLE_WRAP_MAX_LINES` lines, is left out (`ytitle_dropped`,
#   `y2title_dropped`).
#
# A cell with something to change is laid out again (`.plan_relayout()`),
# keeping what the earlier stages decided (`pl$wraps`); what is left out
# goes from that cell alone, and the solve reports it. Returns the plans and
# whether any was laid out again.
.comp_wrap_titles <- function(
  plans,
  glo,
  m,
  page,
  what = c("legend", "strip", "x", "y"),
  drop_x = TRUE
) {
  what <- match.arg(what)
  one <- .comp_null_mm(glo, m, page)
  if (!any(is.finite(one))) {
    return(list(plans = plans, changed = FALSE))
  }
  grid_mm <- .comp_grid_mm(glo, one)
  row_mm <- grid_mm$h
  col_mm <- grid_mm$w
  # (where each row starts, mm from the grid's top)
  top_of <- c(0, cumsum(ifelse(is.na(row_mm), 0, row_mm)))
  changed <- FALSE
  # (each cell's side legends as they enter the stage, to tell identical
  # cells, and the cells whose side legend the stage leaves out)
  side_key <- if (what == "legend") {
    vapply(plans, .comp_side_legend_key, "")
  }
  # Does cell `i`'s legend beside its panels fit the room its column gives
  # it, with the side legends of `ps` (the cells' plans) in place? `drop`
  # when it does not fit even packed into key columns (or packing makes it
  # too wide), else `avail`, the height it packs into (NULL: it fits as
  # it is).
  side_fit <- function(i, ps) {
    pl <- plans[[i]]
    cols_w <- .comp_cell_panel_mm(glo, i, grid_mm, "region")[["w"]]
    groups <- .legend_groups(pl$guides, pl$rt)
    lmet <- .legend_metrics(pl$rt)
    bounds <- .comp_legend_bounds(ps, glo, i, top_of, m)
    avail <- bounds[[2]] - bounds[[1]] - lmet$margin[1] - lmet$margin[3]
    tall <- function(g, h) .legend_tallest_mm(g, lmet, h, fit = is.finite(h))
    sides <- list(groups$left, groups$right)
    # (a horizontal guide too wide for the width the legend shares with the
    # panel columns goes as a lone plot's does: the columns were measured
    # beside the legend as laid out)
    laid <- vapply(
      c("left", "right"),
      function(sd) pl$lay$legend_packs[[sd]]$width %||% 0,
      0
    )
    wide <- vapply(
      1:2,
      function(k) {
        .legend_too_wide_across(sides[[k]], pl$rt, cols_w + laid[[k]])
      },
      NA
    )
    if (any(wide)) {
      return(list(drop = TRUE))
    }
    over <- vapply(
      sides,
      function(g) length(g) > 0L && tall(g, Inf) > avail + 0.01,
      NA
    )
    if (!any(over)) {
      return(list(drop = FALSE))
    }
    fits <- vapply(
      sides,
      function(g) {
        if (!length(g)) {
          return(TRUE)
        }
        w1 <- vellum::vl_convert(.legend_width(g, pl$rt), "mm")
        wn <- vellum::vl_convert(.legend_width(g, pl$rt, avail), "mm")
        # (the panels lose what packing adds to the legend's width: `cols_w`
        # was measured beside the unpacked legend, so the panels and the
        # packed legend together are `cols_w + w1`, the total a lone plot
        # judges by)
        tall(g, avail) <= avail + 0.01 &&
          !.legend_side_too_wide(g, pl$rt, wn, w1, cols_w + w1)
      },
      NA
    )
    if (avail > 0 && all(fits)) {
      list(drop = FALSE, avail = avail)
    } else {
      list(drop = TRUE)
    }
  }
  # The width cell `i`'s legend above or below its panels wraps its guides
  # into rows to: centred on its panel columns, it may reach over the
  # tracks of its composition column, as a lone plot's reaches over its own
  # tracks, but not past them (a justified one keeps to the panel columns,
  # as a lone plot's does). `drop` when a single key is wider than that
  # (`.legend_overruns()`), NULL for a cell with no such legend or one
  # that fits on the row it is laid out on.
  row_fit <- function(i) {
    pl <- plans[[i]]
    groups <- .legend_groups(pl$guides, pl$rt)
    if (!length(c(groups$top, groups$bottom))) {
      return(NULL)
    }
    gm <- glo$map[[i]]
    blk <- col_mm[gm$first_col:gm$last_col]
    blk[is.na(blk)] <- 0
    span <- c(gm$panel_col, gm$panel_col_last) - gm$first_col + 1L
    # (panels reaching into the area on a side the cell lays out itself:
    # the room either side of where they are drawn)
    if (any(gm$region$own[c("l", "r")])) {
      px <- .comp_cell_panel_x(gm, pl, blk)
      blk <- c(px[1], px[2] - px[1], sum(blk) - px[2])
      span <- c(2L, 2L)
    }
    room <- .centred_room_mm(
      vellum::vl_unit(blk, "mm"),
      span,
      sum(blk),
      .legend_row_just(pl$rt)
    )
    over <- .legend_overruns(groups, pl$rt, c(left = Inf, right = Inf), room)
    if (isTRUE(attr(over, "rows"))) {
      return(list(drop = TRUE))
    }
    # (a legend laid out on one row no wider than its room keeps its
    # layout: the cell is not laid out again for it)
    laid <- vapply(
      c("top", "bottom"),
      function(sd) pl$lay$legend_packs[[sd]]$width %||% 0,
      0
    )
    if (
      !is.finite(pl$wraps[["legend_row"]] %||% NA_real_) &&
        max(laid) <= room + 0.01
    ) {
      return(NULL)
    }
    list(w = room)
  }
  # The y titles (`sec`: the secondary ones) of the cells: for cell `i`,
  # its name, element, panel rows (grid tracks), their height and the
  # composition column it sits beside, or NULL for none
  # (`.comp_cell_ytitle()`).
  y_title <- function(i, sec) {
    t <- .comp_cell_ytitle(plans[[i]], sec)
    rows_h <- if (!is.null(t)) {
      .comp_cell_panel_mm(glo, i, grid_mm, "region")[["h"]]
    }
    if (is.null(t) || !is.finite(rows_h) || rows_h <= 0) {
      return(NULL)
    }
    gm <- glo$map[[i]]
    c(
      t,
      list(
        rows = gm$region$rows,
        rows_h = rows_h,
        col = .comp_ytitle_col(gm$cell, sec)
      )
    )
  }
  # How far the ink of title `t` (`y_title()`) runs past its panel rows
  # (`.comp_ytitle_overshoot()`) as fit `f` draws it (NULL: one line, a
  # number: the width it wraps to).
  y_overshoot <- function(t, f) {
    .comp_ytitle_overshoot(t, t$rows_h, if (is.numeric(f)) f else NA_real_)
  }
  # How a y title fits (`.ytitle_verdict()`): NULL on one line, the room
  # it wraps to, or "drop". `reach` is how long it can be centred on its
  # rows and keep its ink on the page and off its neighbours' titles: its
  # room and twice the nearer of the heights it may run into above and
  # below, its own margins included (`.ytitle_need()`).
  y_verdict <- function(t, up, down) {
    room <- t$rows_h - .margin_v(t$el)
    if (room <= 0) {
      return("drop")
    }
    tm <- .el_margin(t$el)
    reach <- t$rows_h - .margin_v(t$el) + 2 * min(up + tm[1], down + tm[3])
    if (.ytitle_verdict(.ytitle_extent(t$name, t$el), room, reach) == "fits") {
      return(NULL)
    }
    ext <- .ytitle_extent(t$name, t$el, room)
    if (.ytitle_verdict(ext, room, reach) == "fits") room else "drop"
  }
  # The fits of the y titles on one side (`sec`), one per cell (NULL for a
  # cell with no title, or one that fits on one line), decided together.
  # A title may run past its panel rows up to the page's edge (the figure
  # margin included, and for a nested composition the rest of the page
  # past its block, `page_room`). Where a cell above or below in the same
  # column keeps a title too, the two share the height between their panel
  # rows: this one may run into what the other's ink leaves of it, and at
  # least half, so the titles do not run into each other. Titles that go
  # however the neighbours fit (too long for the page) go first. The rest
  # are kept one at a time, those that clash with the fewest others first
  # (ties in cell order): a title is kept when it and the titles kept so
  # far all still fit together, so no kept pair overlaps, a title left out
  # bounds no other, and a long column keeps every other title where
  # dropping them front to back would keep one. A nested composition in
  # the same column lays its titles out later, on its block: this title
  # may run up to the block's edge but not past it, and the nested
  # composition runs its own titles only into what this one leaves
  # (`.comp_block_title_caps()`), so neither reaches into the other's
  # cells, and a title either leaves out moves no tick labels under the
  # other's.
  y_fits_of <- function(sec) {
    n <- length(plans)
    titles <- lapply(seq_len(n), y_title, sec = sec)
    has <- !vapply(titles, is.null, NA)
    fits <- vector("list", n)
    if (!any(has)) {
      return(fits)
    }
    end <- top_of[length(top_of)]
    pr <- attr(m, if (sec) "page_room2" else "page_room") %||%
      attr(m, "page_room") %||%
      c(0, 0)
    # (the nested compositions in the grid that may draw titles on this
    # side, which they lay out later, running them past their blocks into
    # what this composition's titles leave, `.comp_block_title_caps()`)
    blocks <- which(vapply(plans, .comp_nested_titles, NA, sec = sec))
    overhang <- (glo$gap_mm %||% 0) / 2
    edge <- function(t) {
      c(
        up = top_of[t$rows[1]] + m[1] + pr[1],
        down = end - top_of[t$rows[2] + 1L] + m[3] + pr[2]
      )
    }
    # (title `i`'s fit beside the titles `kept` as fits `fs` draw them)
    judge <- function(i, kept, fs) {
      t <- titles[[i]]
      room <- edge(t)
      # (a nested composition above or below in the same column: up to its
      # block, less the half of the gap its end tick labels may overhang
      # into, `.comp_block_box()`; its own titles take only what this one
      # leaves)
      for (j in blocks) {
        gj <- glo$map[[j]]
        if (.comp_ytitle_col(gj$cell, sec) != t$col) {
          next
        }
        if (gj$last_row < t$rows[1]) {
          gap <- top_of[t$rows[1]] - top_of[gj$last_row + 1L]
          room[["up"]] <- min(room[["up"]], gap - overhang)
        } else if (gj$first_row > t$rows[2]) {
          gap <- top_of[gj$first_row] - top_of[t$rows[2] + 1L]
          room[["down"]] <- min(room[["down"]], gap - overhang)
        }
      }
      for (j in which(kept)) {
        tj <- titles[[j]]
        if (j == i || tj$col != t$col) {
          next
        }
        o <- y_overshoot(tj, fs[[j]])
        if (tj$rows[2] < t$rows[1]) {
          gap <- top_of[t$rows[1]] - top_of[tj$rows[2] + 1L]
          room[["up"]] <- min(room[["up"]], .ytitle_share(gap, o[["down"]]))
        } else if (tj$rows[1] > t$rows[2]) {
          gap <- top_of[tj$rows[1]] - top_of[t$rows[2] + 1L]
          room[["down"]] <- min(room[["down"]], .ytitle_share(gap, o[["up"]]))
        }
      }
      y_verdict(t, room[["up"]], room[["down"]])
    }
    is_drop <- function(f) identical(f, "drop")
    # (the fits of the titles `kept` beside each other, `.ytitle_kept_fits()`)
    fits_with <- function(kept) .ytitle_kept_fits(alone, kept, judge)
    alone <- fits
    for (i in which(has)) {
      alone[i] <- list(judge(i, rep(FALSE, n), alone))
    }
    cand <- has & !vapply(alone, is_drop, NA)
    if (sum(cand) < 2L) {
      return(alone)
    }
    # (how many of the other titles each one cannot keep beside it)
    clash <- integer(n)
    idx <- which(cand)
    for (a in seq_along(idx)) {
      for (b in seq_along(idx)[-seq_len(a)]) {
        i <- idx[a]
        j <- idx[b]
        if (titles[[i]]$col != titles[[j]]$col) {
          next
        }
        pair <- seq_len(n) %in% c(i, j)
        fs <- fits_with(pair)
        if (is_drop(fs[[i]]) || is_drop(fs[[j]])) {
          clash[c(i, j)] <- clash[c(i, j)] + 1L
        }
      }
    }
    kept <- rep(FALSE, n)
    fits[has] <- list("drop")
    for (i in idx[order(clash[idx], idx)]) {
      try_kept <- kept
      try_kept[i] <- TRUE
      fs <- fits_with(try_kept)
      if (!any(vapply(fs[try_kept], is_drop, NA))) {
        kept <- try_kept
        fits[kept] <- fs[kept]
      }
    }
    fits
  }
  y_fits <- if (what == "y") list(y = y_fits_of(FALSE), y2 = y_fits_of(TRUE))
  # (the plans as they enter the stage, side legends and all)
  entered <- plans
  leg_gone <- integer()
  for (i in seq_along(plans)) {
    pl <- plans[[i]]
    if (.comp_block(pl)) {
      next
    }
    gm <- glo$map[[i]]
    region <- .comp_cell_panel_mm(glo, i, grid_mm, "region")
    rows_h <- region[["h"]]
    cols_w <- region[["w"]]
    panel <- .comp_cell_panel_mm(glo, i, grid_mm)
    before <- pl$wraps %||% .comp_no_wraps()
    wraps <- before
    fit <- list()
    leg_drop <- FALSE
    row_drop <- FALSE
    if (what == "legend" && .comp_side_legend(pl) && is.finite(one[["h"]])) {
      sf <- side_fit(i, plans)
      if (isTRUE(sf$drop)) {
        leg_drop <- TRUE
      } else if (!is.null(sf$avail)) {
        fit$legend <- sf$avail
      }
    }
    if (what == "legend" && is.finite(one[["w"]])) {
      rf <- row_fit(i)
      if (isTRUE(rf$drop)) {
        row_drop <- TRUE
      } else if (!is.null(rf$w)) {
        fit$legend_row <- rf$w
      }
    }
    # the facet strips above the panel columns
    fa <- pl$built$fa
    strip_labs <- c(fa$wrap_labels, fa$col_labels)
    if (what == "strip" && length(strip_labs) && is.finite(one[["w"]])) {
      cell_h <- sum(row_mm[gm$first_row:gm$last_row], na.rm = TRUE)
      strip_rows <- if (identical(fa$type, "wrap")) fa$R else 1L
      fit$strip <- .strip_wrap_fit(
        strip_labs,
        pl$rt,
        panel[["w"]],
        .STRIP_WRAP_MAX_SHARE * cell_h / strip_rows
      )
    }
    # the x title under the panel columns
    xel <- pl$rt[["axis.title.x"]]
    xname <- pl$hshared$name
    if (
      what == "x" &&
        is.finite(cols_w) &&
        !.is_blank(xel) &&
        !is.null(xname) &&
        !identical(xname, "") &&
        !is.na(pl$lay$xtitle_row %||% NA) &&
        !.track_dropped(pl$dropped_tracks, "axis-x-title")
    ) {
      # (centred under the panels, it may reach over the tracks of its
      # composition column, as a lone plot's reaches over its own tracks,
      # but not past them: the room beyond is the figure margin, a collected
      # legend or the neighbour's half of the gap)
      blk <- col_mm[gm$first_col:gm$last_col]
      blk[is.na(blk)] <- 0
      s1 <- gm$panel_col - gm$first_col + 1L
      s2 <- gm$panel_col_last - gm$first_col + 1L
      centre <- if (any(gm$region$own[c("l", "r")])) {
        mean(.comp_cell_panel_x(gm, pl, blk))
      } else {
        (sum(blk[seq_len(s1 - 1L)]) + sum(blk[seq_len(s2)])) / 2
      }
      xf <- .xtitle_fit(xname, xel, 2 * max(min(centre, sum(blk) - centre), 0))
      if (xf$overrun || is.finite(xf$wrap)) {
        h <- if (xf$overrun) Inf else xf$h
        # (taller than a panel row, as a lone plot's; a stage that may not
        # leave it out keeps the wrap it has). The row is judged as it is
        # with the title on one line, as the first x stage finds it: the
        # lines an earlier wrap added took their height from the panel
        # row, and a title judged against what its own wrap left would go
        # where the first stage kept it.
        # (its own row on a side it lays out itself, which merged nowhere)
        xt_row <- gm$rmap[pl$lay$xtitle_row]
        xt_mm <- if (is.na(xt_row)) {
          .unit_parts(.lay_heights(pl$lay))$mm[pl$lay$xtitle_row]
        } else {
          row_mm[xt_row]
        }
        xt_one <- .xtitle_height(xname, xel, NA_real_) + .margin_v(xel)
        row1 <- panel[["h"]] + max(xt_mm - xt_one, 0)
        fit$x <- if (!isTRUE(h > row1)) {
          xf$wrap
        } else if (drop_x) {
          "drop"
        }
      }
    }
    if (what == "y") {
      fit$y <- y_fits$y[[i]]
      fit$y2 <- y_fits$y2[[i]]
    }
    drop <- character()
    for (k in names(fit)) {
      if (identical(fit[[k]], "drop")) {
        drop <- c(drop, k)
      } else if (!is.null(fit[[k]])) {
        wraps[[k]] <- fit[[k]]
      }
    }
    if (!length(drop) && !leg_drop && !row_drop && identical(wraps, before)) {
      next
    }
    if (leg_drop) {
      pl <- .comp_drop_side_legend(pl)
      leg_gone <- c(leg_gone, i)
    }
    if (row_drop) {
      pl <- .comp_drop_side_legend(pl, "legend_rows")
    }
    if ("y" %in% drop) {
      pl$dropped_tracks <- union(pl$dropped_tracks, "axis-y-title")
      pl$ytitle_dropped <- TRUE
    }
    if ("x" %in% drop) {
      pl$dropped_tracks <- union(pl$dropped_tracks, "axis-x-title")
      pl$xtitle_dropped <- TRUE
    }
    if ("y2" %in% drop) {
      st <- .drop_kind(
        list(spec = pl$spec, built = pl$built, rt = pl$rt, guides = pl$guides),
        "y_sec_title",
        pl$flip
      )
      if (!is.null(st)) {
        pl$built <- st$built
        pl$y2title_dropped <- TRUE
      }
    }
    pl <- .comp_relayout_wraps(pl, wraps)
    pl$wraps <- wraps
    plans[[i]] <- pl
    changed <- TRUE
  }
  # Identical side legends stacked in one column are kept or left out
  # alike: once one is left out, the room it frees would let a neighbour
  # keep the same legend where it would not fit beside it, and the column
  # would look lopsided. So a cell whose side legend is identical to one
  # left out in its column drops its own too when it would not fit with
  # those neighbours' legends still in place (which only frees room); one
  # that fits there on its own room keeps it.
  for (i in seq_along(plans)) {
    pl <- plans[[i]]
    if (i %in% leg_gone || !.comp_side_legend(pl)) {
      next
    }
    alike <- leg_gone[
      side_key[leg_gone] == side_key[[i]] &
        vapply(leg_gone, function(j) as.numeric(glo$map[[j]]$cell$c), 0) ==
          glo$map[[i]]$cell$c
    ]
    if (!length(alike)) {
      next
    }
    with_alike <- plans
    with_alike[alike] <- entered[alike]
    if (!isTRUE(side_fit(i, with_alike)$drop)) {
      next
    }
    pl <- .comp_drop_side_legend(pl)
    plans[[i]] <- .comp_relayout_wraps(pl, pl$wraps %||% .comp_no_wraps())
    changed <- TRUE
  }
  list(plans = plans, changed = changed)
}

# A key for the legends beside cell plan `pl`'s panels (`.guide_key()`), so
# cells whose side legends draw the same compare equal; "" for none.
.comp_side_legend_key <- function(pl) {
  g <- .legend_groups(pl$guides, pl$rt)
  side <- c(g$left, g$right)
  if (!length(side)) "" else rlang::hash(lapply(side, .guide_key_data))
}

# Cell plan `pl` with its legends beside the panels (`kind` "legend_cols",
# flagged `legend_dropped`) or above and below them ("legend_rows",
# `legend_rows_dropped`) left out, before it is laid out again.
.comp_drop_side_legend <- function(pl, kind = "legend_cols") {
  st <- .drop_kind(
    list(spec = pl$spec, built = pl$built, rt = pl$rt, guides = pl$guides),
    kind,
    pl$flip
  )
  if (!is.null(st)) {
    pl$guides <- st$guides
    flag <- if (kind == "legend_rows") {
      "legend_rows_dropped"
    } else {
      "legend_dropped"
    }
    pl[[flag]] <- TRUE
  }
  pl
}

# The wraps `.comp_wrap_titles()` records for a cell that none of its
# stages changed (`pl$wraps`): every one NA, as the cell was laid out.
.comp_no_wraps <- function() {
  c(
    y = NA_real_,
    y2 = NA_real_,
    x = NA_real_,
    legend = NA_real_,
    legend_row = NA_real_,
    strip = NA_real_
  )
}

# Cell plan `pl` laid out again (`.plan_relayout()`) with the wraps `w`
# its title stages decided (`.comp_no_wraps()` names them).
.comp_relayout_wraps <- function(pl, w) {
  .plan_relayout(
    pl,
    ytitle_wrap_mm = w[["y"]],
    y2title_wrap_mm = w[["y2"]],
    xtitle_wrap_mm = w[["x"]],
    legend_side_h = w[["legend"]],
    strip_wrap_mm = w[["strip"]],
    legend_row_w = w[["legend_row"]]
  )
}

# An aligned composition's cells with their title, subtitle and caption
# bands wrapped to the width of their composition column (the tracks
# `first_col` to `last_col` of the grid `glo`, which the cell's bands span,
# `.comp_placed_lay()`), on a `page` (inches) inside the margin `m` (mm), as
# a lone plot's bands wrap to its page: each band row takes the
# height of its wrapped text and the layout records the width
# (`lay$band_w`), which the drawer wraps to. Returns the plans (their track
# models in step) and whether a band row's height changed.
.comp_wrap_bands <- function(plans, glo, m, page) {
  one <- .comp_null_mm(glo, m, page)
  if (!is.finite(one[["w"]])) {
    return(list(plans = plans, changed = FALSE))
  }
  grid_mm <- .comp_grid_mm(glo, one)
  col_mm <- grid_mm$w
  changed <- FALSE
  bands <- list(
    title = list(row = "title_row", kind = "title"),
    subtitle = list(row = "subtitle_row", kind = "subtitle"),
    caption = list(row = "caption_row", kind = "caption")
  )
  for (i in seq_along(plans)) {
    pl <- plans[[i]]
    lay <- pl$lay
    has <- vapply(bands, function(b) !is.na(lay[[b$row]] %||% NA), NA)
    if (!any(has)) {
      next
    }
    gm <- glo$map[[i]]
    w <- sum(col_mm[gm$first_col:gm$last_col], na.rm = TRUE)
    # (a band aligned with the panels wraps to their columns)
    pw <- .comp_cell_panel_mm(glo, i, grid_mm, "region")[["w"]]
    tw <- if (.band_on_panels(pl$rt, "title")) pw else w
    cw <- if (.band_on_panels(pl$rt, "caption")) pw else w
    if (
      identical(lay$band_w, w) &&
        identical(lay$title_w, tw) &&
        identical(lay$caption_w, cw)
    ) {
      next
    }
    for (b in bands[has]) {
      h <- .track_h_band(
        .band_el(pl$rt, b$kind),
        pl$spec@labels[[b$kind]],
        if (identical(b$kind, "caption")) cw else tw
      )
      old <- vellum::vl_convert(lay$heights[lay[[b$row]]], "mm")
      if (!isTRUE(all.equal(old, vellum::vl_convert(h, "mm")))) {
        changed <- TRUE
      }
      lay$heights[lay[[b$row]]] <- h
    }
    lay$band_w <- w
    lay$title_w <- tw
    lay$caption_w <- cw
    pl$lay <- lay
    pl$tracks <- .plan_tracks(lay)
    plans[[i]] <- pl
  }
  list(plans = plans, changed = changed)
}

# Per cell plan of `plans`, whether its x labels (`x`) and its secondary
# x labels (`x2`) wrap (`.comp_wrap_x()`).
.comp_x_engaged <- function(plans) {
  lapply(plans, function(pl) {
    c(
      x = .any_wrap(pl$lay$xwrap_mm %||% NA_real_),
      x2 = .any_wrap(pl$lay$x2wrap_mm %||% NA_real_)
    )
  })
}

# The plans with their track models in step with their layouts, after
# `.comp_wrap_x()` set (or cleared) their wrapped x label heights.
.comp_refresh_tracks <- function(plans) {
  lapply(plans, function(pl) {
    pl$tracks <- .plan_tracks(pl$lay)
    pl
  })
}

# The mm one `null` unit of the figure grid `glo` takes on a `page` (inches)
# inside the margin `m` (mm): `c(w, h)`, NA where unknown (and, unless
# `overflow`, where the fixed tracks leave nothing).
.comp_null_mm <- function(glo, m, page, overflow = FALSE) {
  as_list <- function(u) lapply(seq_along(u), function(i) u[i])
  .panel_mm(
    as_list(glo$widths),
    as_list(glo$heights),
    page[1],
    page[2],
    list(plot.margin = m),
    overflow = overflow
  )
}

# Solve an aligned composition's grid on its `page` (inches) inside the
# margin `m0` (mm, t / r / b / l), in the order of the layout solve
# (R/layout-solve.R), from its cells' `plans`, the figure theme `rt0` and its
# collected legend `figguides`: long x labels wrap to their cell's panel
# (`.comp_wrap_x()`), the end tick labels on the figure's edge get their
# spacer (`.comp_overhang_spacer()`, which widens the margin), then, while
# the panels are too short or narrow, the long labels stop wrapping and
# optional tracks go (`.solve_overrun()`, over the grid's track model
# `.comp_track_model()`, in the order of `.comp_drop_steps()`), and last the
# tick labels of a squeezed cell thin (`.comp_tick_keep()`). Returns the
# composition and plans as solved, the grid `glo` and the margin `m` with the
# spacer. `avail_h` is the height (mm) a collected legend beside the cells
# wraps its guides to, `avail_w` the width (mm) the figure bands
# and a collected legend above or below them wrap to.
.comp_solve <- function(
  comp,
  plans,
  rt0,
  figguides,
  m0,
  page,
  avail_h = Inf,
  avail_w = Inf,
  pool = FALSE
) {
  wraps <- function(plans) {
    any(vapply(
      plans,
      function(pl) !is.null(pl$lay$xlabels_h) || !is.null(pl$lay$x2labels_h),
      NA
    ))
  }
  layout <- function(st) {
    plans <- st$plans
    comp <- st$comp
    # (the collected legend, which a drop step can leave out)
    figguides <- st$figguides
    glo <- .composition_grid(plans, comp, rt0, figguides, avail_h, avail_w)
    # Long x tick labels wrap to their cell's panel width, as a single
    # plot's do; the label rows grow, so the grid is laid out
    # again (`rewrap_at()`, inside the margin `mm`, `engaged` as for
    # `.comp_wrap_x()`).
    # (each cell's x label wraps, to tell whether a rewrap changed the
    # label rows the grid was laid out with)
    wrap_state <- function(plans) {
      lapply(plans, function(pl) {
        list(pl$lay$xwrap_mm %||% NA_real_, pl$lay$x2wrap_mm %||% NA_real_)
      })
    }
    rewrap_at <- function(plans, glo, mm, engaged = NULL) {
      before <- wrap_state(plans)
      # (a cell's title bands wrap to its column's width, as a lone plot's
      # do to its page)
      bw <- .comp_wrap_bands(plans, glo, mm, page)
      plans <- .comp_wrap_x(
        bw$plans,
        glo,
        mm,
        page,
        enabled = st$wrap_x,
        engaged = engaged
      )
      if (bw$changed || !identical(before, wrap_state(plans))) {
        glo <- .composition_grid(
          plans,
          comp,
          rt0,
          figguides,
          avail_h,
          avail_w
        )
      }
      list(plans = plans, glo = glo)
    }
    rewrap <- function(mm) {
      r <- rewrap_at(plans, glo, mm)
      plans <<- r$plans
      glo <<- r$glo
    }
    rewrap(m0)
    # A cell's legend beside its panels packs into the room it has (or
    # goes), its facet strips wrap to its panels' width, then its x-axis
    # title wraps to its panels' width
    # and its y-axis titles to their height: each
    # stage on the grid the one before left, its rows wrapped again.
    # A y title wrapped to its rows' height widens its column, which can
    # rewrap the x labels and change that height: it is checked again on
    # the grid its wrap left, three times at most, as a lone plot's is
    # (`.solve_ytitle_wraps()`). Its wider column narrows the panels, so
    # the x titles are wrapped again on the grid it leaves, to stay within
    # the room they reach into, and the y titles checked once more.
    # The x stage that follows the y titles' rewraps only (`drop_x`
    # FALSE): a title it finds too tall is judged again on the grid the
    # last y stage leaves, by a last x stage that may leave it out.
    stages <- list(
      list("legend", TRUE),
      list("strip", TRUE),
      list("x", TRUE),
      list("y", TRUE),
      list("x", FALSE),
      list("y", TRUE),
      list("x", TRUE),
      list("y", TRUE)
    )
    for (stage in stages) {
      what <- stage[[1]]
      for (pass in seq_len(if (what == "y") 3L else 1L)) {
        yw <- .comp_wrap_titles(plans, glo, m0, page, what, drop_x = stage[[2]])
        if (!yw$changed) {
          break
        }
        plans <- yw$plans
        glo <- .composition_grid(plans, comp, rt0, figguides, avail_h, avail_w)
        rewrap(m0)
      }
    }
    # The end tick labels on the figure's edge get their spacer, solved
    # with the x labels wrapped to the panels each spacer leaves, as a lone
    # plot's (`.layout_spacers()`): a left / right spacer narrows the
    # panels, so labels that fit beside a smaller one may collide beside
    # it, and the wrapped labels reach less far past the panel ends. Once a
    # cell's labels wrap they keep wrapping while the spacer is solved
    # (`engaged`), so the solve sees one rule; the labels draw with the
    # wraps of the spacer it returns.
    engaged <- engaged0 <- .comp_x_engaged(plans)
    seen <- list()
    # (the top and bottom spacers leave the panels' width and the labels'
    # height cap alone: a lone plot's cap is its page less the plot
    # margins, whatever its spacers, `.layout_wrap_rules()`)
    at_spacer <- function(s) {
      # (no left / right spacer and no cell newly wrapping: the labels keep
      # the wraps the stages left)
      if (s[["l"]] + s[["r"]] <= 0 && identical(engaged, engaged0)) {
        return(list(plans = plans, glo = glo))
      }
      for (p in seen) {
        if (identical(p$s, s)) {
          return(p$r)
        }
      }
      r <- rewrap_at(plans, glo, m0 + c(0, s[["r"]], 0, s[["l"]]), engaged)
      engaged <<- Map(`|`, engaged, .comp_x_engaged(r$plans))
      seen[[length(seen) + 1L]] <<- list(s = s, r = r)
      r
    }
    sp <- .comp_overhang_spacer(
      comp,
      plans,
      glo,
      m0,
      page,
      refresh = at_spacer
    )
    fin <- at_spacer(sp)
    list(
      glo = fin$glo,
      plans = fin$plans,
      m = m0 + unname(sp[c("t", "r", "b", "l")])
    )
  }
  st <- list(comp = comp, plans = plans, figguides = figguides, wrap_x = TRUE)
  lay0 <- layout(st)
  # Per-panel legends that squeeze a cell's panels on the first layout are
  # collected before the solve, as a lone plot's are (`.plan_solve()`):
  # into the cell's own legend or, when the composition collects its
  # legends (`pool`), into the figure's. They are then part of the state
  # the drop steps see, so the solve can leave them out like any legend.
  pc <- .comp_collect_panel_legends(
    lay0$plans,
    lay0$glo,
    lay0$m,
    page,
    pool = pool,
    into = st$plans
  )
  if (pc$changed) {
    st$plans <- pc$plans
    if (length(pc$figure)) {
      st$figguides <- .pool_guides(list(st$figguides, pc$figure))
    }
    lay0 <- layout(st)
  }
  thinned <- NULL
  # (the plans of the nested compositions in blocks, made once for the
  # solve's questions to them, `.comp_nested_short()`)
  nested_plans <- new.env()
  solved <- .solve_overrun(
    lay0,
    st,
    layout = layout,
    tracks = function(lay) {
      .comp_track_model(lay$glo, lay$plans, comp, floors = TRUE)
    },
    room = function(lay) {
      c(
        w = page[1] * 25.4 - lay$m[2] - lay$m[4],
        h = page[2] * 25.4 - lay$m[1] - lay$m[3]
      )
    },
    unwrap = function(st, lay) {
      if (st$wrap_x && wraps(lay$plans)) {
        st$wrap_x <- FALSE
        st
      }
    },
    steps = function(st) .comp_drop_steps(st, rt0),
    # a collected legend that cannot fit even wrapped goes before the drop
    # step, which would otherwise give up the cells' axis rows first
    first = function(lay) .comp_fig_legend_over(lay, page, rt0),
    # an opaque cell, which the grid's track model does not see into, asks
    # for the figure's and the aligned cells' rows while it is short on its
    # block once it gave up its own
    blocks = function(lay, dir, kind) {
      .comp_blocks_short(lay, page, dir, kind, nested_plans)
    },
    # the cells' axis titles and legends left out as too long for their
    # room even wrapped (`.comp_wrap_titles()`)
    lost = function(lay) {
      flags <- c(
        "ytitle_dropped",
        "y2title_dropped",
        "xtitle_dropped",
        "legend_dropped",
        "legend_rows_dropped"
      )
      unlist(lapply(seq_along(lay$plans), function(i) {
        on <- vapply(flags, function(f) isTRUE(lay$plans[[i]][[f]]), NA)
        if (any(on)) paste(i, flags[on])
      }))
    },
    # a kind whose labels thin away in every cell that draws them
    # (the solve asks last of the layout it returns, so the cells thinned
    # here are the ones drawn)
    emptied = function(lay) {
      thinned <<- .comp_tick_keep(lay$plans, lay$glo, lay$m, page, comp)
      e <- vapply(
        Filter(Negate(.comp_block), thinned),
        function(p) .keeps_emptied(p$lay, p$tracks),
        character(4)
      )
      if (!length(e)) {
        return(character())
      }
      e <- matrix(e, nrow = 4L, dimnames = list(names(.keeps_kinds()), NULL))
      rownames(e)[apply(e, 1L, function(k) {
        any(k == "empty") && !any(k == "shown")
      })]
    }
  )
  lay <- solved$lay
  # (a cell's axis title too long for its room even wrapped was left out
  # of that cell, `.comp_wrap_titles()`)
  dropped <- solved$dropped
  dirs <- solved$dirs
  gone <- list(
    list(flag = "ytitle_dropped", kind = "y_title"),
    list(flag = "y2title_dropped", kind = "y_sec_title"),
    list(flag = "xtitle_dropped", kind = "x_title"),
    list(flag = "legend_dropped", kind = "legend_cols"),
    # (a legend above or below the panels goes when a key is wider than
    # its room, short of width)
    list(flag = "legend_rows_dropped", kind = "legend_rows", dir = "col")
  )
  for (g in gone) {
    cells <- Filter(function(p) isTRUE(p[[g$flag]]), lay$plans)
    if (!length(cells)) {
      next
    }
    flip <- all(vapply(cells, function(p) isTRUE(p$flip), NA))
    # (one cell's title in the singular: "cell y-axis title"; legends
    # always in the plural, as the cells laid out on their own name theirs)
    lab <- if (length(cells) == 1L && !startsWith(g$kind, "legend_")) {
      paste("cell", .overrun_label(g$kind, flip = flip))
    } else {
      .overrun_label(g$kind, flip = flip, box = "cell")
    }
    dropped <- union(dropped, lab)
    dirs <- union(dirs, g$dir %||% "row")
  }
  # (a cell's legend inside its panels fits the cell's panel area, or goes,
  # as a lone plot's does, `.plan_fit_inside()`)
  mm <- .comp_grid_mm(lay$glo, .comp_null_mm(lay$glo, lay$m, page))
  for (i in which(!vapply(thinned, .comp_block, NA))) {
    area <- .comp_cell_panel_mm(lay$glo, i, mm, "region") -
      .lay_outer_mm(thinned[[i]]$lay, .comp_own_sides(thinned[[i]]))
    thinned[[i]] <- .plan_fit_inside(thinned[[i]], area)
    if (length(thinned[[i]]$inside_legend_dropped)) {
      dropped <- union(dropped, .overrun_label("legend_cols", box = "cell"))
      dirs <- union(dirs, thinned[[i]]$inside_legend_dropped)
    }
  }
  # (on panels with almost no room, a cell's strip label longer than its
  # strip is left out rather than drawn past the page, as a lone plot's is)
  if (solved$still) {
    one <- .comp_null_mm(lay$glo, lay$m, page, overflow = TRUE)
    # (each grid track's size and where it ends on the page, mm)
    size <- list(
      w = .track_size_mm(lay$glo$widths, one[["w"]]),
      h = .track_size_mm(lay$glo$heights, one[["h"]])
    )
    far <- list(w = lay$m[4] + cumsum(size$w), h = lay$m[1] + cumsum(size$h))
    page_mm <- c(w = page[1], h = page[2]) * 25.4
    for (i in which(!vapply(thinned, .comp_block, NA))) {
      pl <- thinned[[i]]
      gm <- lay$glo$map[[i]]
      # (the cell's own tracks on the grid: NA for one it lays out itself)
      out <- .strip_labels_unfit(
        pl$lay,
        pl$built,
        pl$rt,
        one,
        list(w = far$w[gm$cmap], h = far$h[gm$rmap]),
        list(w = size$w[gm$cmap], h = size$h[gm$rmap]),
        page_mm
      )
      if (length(out)) {
        thinned[[i]]$lay$strip_labels_dropped <- as.vector(out)
        dropped <- union(dropped, .overrun_label("strip_labels", box = "cell"))
        dirs <- union(dirs, attr(out, "dirs"))
      }
    }
  }
  .overrun_report(dropped, solved$still, dirs = dirs, skipped = solved$skipped)
  .comp_panel_legends_report(lay$plans)
  list(
    comp = solved$state$comp,
    figguides = solved$state$figguides,
    # Tick labels of a cell squeezed too small for them thin, as a single
    # plot's do, and `check.overlap` applies, on the solved grid.
    plans = thinned,
    glo = lay$glo,
    m = lay$m
  )
}

# An aligned composition's cells with their per-panel legends
# (`position = "panel"`) collected where, on the grid `glo` (on a `page`,
# inside the margin `m`), they leave the panels narrower (beside them) or
# shorter (above or below them) than `.PANEL_LEGEND_MIN_MM`, as a lone plot
# collects them (`.plan_solve()`): into the cell's own legend, titled
# "title (panel)" (`.facet_legend_guides()`), or, when the composition
# collects its legends (`pool`), into the figure's. A cell that collects
# them is flagged (`panel_legends_collected`, `.comp_panel_legends_report()`).
# The cells are judged as laid out in `plans` and collected in `into` (the
# same cells before the solve laid them out). Returns those plans, the
# guides that join the figure's legend (`figure`) and whether a cell
# changed.
.comp_collect_panel_legends <- function(
  plans,
  glo,
  m,
  page,
  pool = FALSE,
  into = plans
) {
  out <- list(plans = into, figure = list(), changed = FALSE)
  # (fixed tracks that overrun the page leave the panels no room at all,
  # which squeezes them too)
  one <- .comp_null_mm(glo, m, page, overflow = TRUE)
  if (!any(is.finite(one))) {
    return(out)
  }
  grid_mm <- .comp_grid_mm(glo, one)
  for (i in seq_along(plans)) {
    pl <- plans[[i]]
    pleg <- pl$lay$panel_legends
    if (
      .comp_block(pl) ||
        is.null(pleg) ||
        !pleg$side %in% .LEGEND_SIDES ||
        !any(lengths(pleg$guides) > 0L)
    ) {
      next
    }
    mm <- .comp_cell_panel_mm(glo, i, grid_mm)[[
      if (pleg$side %in% c("left", "right")) "w" else "h"
    ]]
    if (!isTRUE(mm < .PANEL_LEGEND_MIN_MM)) {
      next
    }
    pl <- into[[i]]
    # (less the guides the figure's legend already holds)
    keys <- pl$cell$keys
    gathered <- Filter(
      function(g) !.guide_key(g) %in% keys,
      .facet_legend_guides(pl$built, collect = TRUE)
    )
    if (pool) {
      own <- Filter(function(g) is.null(g$panel), pl$guides)
      own_keys <- vapply(own, .guide_key, "")
      out$figure <- c(
        out$figure,
        Filter(function(g) !.guide_key(g) %in% own_keys, gathered)
      )
      pl$guides <- own
    } else {
      pl$guides <- gathered
    }
    pl$panel_legends_collected <- pleg$side
    out$plans[[i]] <- .plan_relayout(pl)
    out$changed <- TRUE
  }
  out
}

# Say that cells of an aligned composition (its solved `plans`) collected
# their per-panel legends (`.comp_collect_panel_legends()`), as a lone plot
# says it (`.plan_solve()`).
.comp_panel_legends_report <- function(plans) {
  sides <- unlist(lapply(plans, `[[`, "panel_legends_collected"))
  if (!length(sides)) {
    return(invisible())
  }
  vertical <- all(sides %in% c("top", "bottom"))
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
}

# Does the collected legend of an aligned composition run off its room even
# with its guides wrapped and its keys split into columns or rows, or take
# more than `.LEGEND_SPLIT_MAX_SHARE` of the width it shares with the
# cells' panels once split, by the rules of a lone plot's legend
# (`.legend_overruns()`)? Beside the cells it
# is judged on the height its column packs into (`figlegend_avail_h`) and
# the width of the cells' panel columns beside it (a block's whole span);
# above or below them on the width its row packs into (`figlegend_avail_w`). `lay` is the laid-out
# grid (`glo`, `plans` and the margin `m`) on the `page` (inches); `rt0` the
# figure theme. Returns the legend's drop kind (`fig_legend_cols` or
# `fig_legend_rows`) with the direction it runs short in as its `dirs`
# attribute, as `.overrun_kinds()` names a plot's, or none.
.comp_fig_legend_over <- function(lay, page, rt0) {
  glo <- lay$glo
  side <- glo$figlegend_side
  if (!length(glo$figguides) || !side %in% .LEGEND_SIDES) {
    return(character())
  }
  m <- .legend_metrics(rt0)
  across <- side %in% c("left", "right")
  orient <- if (across) "vertical" else "horizontal"
  # (the collected guides take the legend's direction, a colour bar's
  # label side falling back where no guide or theme set it, as packed)
  guides <- .check_bar_label_position(
    .guides_directed(glo$figguides, m, orient),
    orient,
    collected = TRUE,
    m = m
  )
  groups <- stats::setNames(list(list(), list(), list(), list()), .LEGEND_SIDES)
  groups[[side]] <- guides
  panels_w <- NA_real_
  if (across) {
    # (a legend packed wider than the page leaves the panels no width,
    # never less, as a lone plot's)
    one <- .comp_null_mm(glo, lay$m, page, overflow = TRUE)
    if (is.finite(one[["w"]])) {
      # (a drawn block's panels lie somewhere in its whole span, which the
      # grid's track model does not see into: the span counts as its panels)
      cols <- unique(unlist(lapply(seq_along(lay$plans), function(i) {
        pl <- lay$plans[[i]]
        if (!.comp_block(pl)) {
          glo$map[[i]]$region$panel_cols
        } else if (isTRUE(pl$drawn)) {
          glo$map[[i]]$first_col:glo$map[[i]]$last_col
        }
      })))
      wp <- .unit_parts(glo$widths)
      col_mm <- ifelse(wp$weight > 0, wp$weight * one[["w"]], wp$mm)
      panels_w <- max(sum(col_mm[cols], na.rm = TRUE), 0)
    }
  }
  h <- glo$figlegend_avail_h
  over <- .legend_overruns(
    groups,
    rt0,
    c(left = h, right = h),
    glo$figlegend_avail_w,
    panels_w = panels_w,
    across = glo$figlegend_across
  )
  if (!isTRUE(over[[side]])) {
    return(character())
  }
  kind <- if (across) "fig_legend_cols" else "fig_legend_rows"
  dir <- if (!across || side %in% attr(over, "wide")) "col" else "row"
  structure(kind, dirs = stats::setNames(dir, kind))
}

# The drop steps an aligned composition's state `st` (`comp`, `plans`) can
# still take (see `.solve_overrun()`), in the order of the drop table
# (`.DROP_TABLE`) with its own frame first (`.frame_drop_steps()`): its
# caption, then its cells' captions, and so on through the subtitles and
# titles, then the cells' other kinds: the secondary x axes, x-axis titles,
# x tick labels and legends above or below them; across, the secondary y
# axes, y-axis titles, y tick labels and legends beside them, the collected
# legend just before the cells' legends on its side. Each cell step
# leaves the kind out of every cell at once (`.drop_kind()`), so cells in a
# row keep matching, and lays each changed cell out again on no box
# (`.plan_relayout()`). `rt0` is the figure theme.
.comp_drop_steps <- function(st, rt0) {
  plans <- st$plans
  cell_step <- function(kind) {
    has <- vapply(
      plans,
      function(pl) !.comp_block(pl) && !is.null(.drop_kind(pl, kind, pl$flip)),
      NA
    )
    if (!any(has)) {
      return(list())
    }
    flip <- all(vapply(plans[has], function(pl) isTRUE(pl$flip), NA))
    list(.drop_step(
      kind,
      .overrun_label(kind, flip = flip, box = "cell"),
      .DROP_TABLE[[kind]]$tracks,
      function(st) {
        for (i in seq_along(st$plans)) {
          pl <- st$plans[[i]]
          if (.comp_block(pl)) {
            next
          }
          d <- .drop_kind(pl, kind, pl$flip)
          if (is.null(d)) {
            next
          }
          pl[c("spec", "built", "rt", "guides")] <- d[c(
            "spec",
            "built",
            "rt",
            "guides"
          )]
          pl["dropped_tracks"] <- list(d$dropped_tracks)
          st$plans[[i]] <- .plan_relayout(pl)
        }
        st
      }
    ))
  }
  .frame_drop_steps(st, rt0, cell = cell_step)
}

# A drop step of `.solve_overrun()` for drop `kind` (a `.DROP_TABLE` kind,
# or one of the figure's, prefixed "fig_"): it is named `label` in the
# warning, frees the tracks whose ids are among `ids`, and `apply(st)`
# returns the state without it.
.drop_step <- function(kind, label, ids, apply) {
  force(ids)
  row <- .DROP_TABLE[[sub("^fig_", "", kind)]]
  list(
    kind = kind,
    dir = row$dir,
    give_back = isTRUE(row$give_back),
    label = label,
    select = function(tk) tk$id %in% ids,
    apply = apply
  )
}

# The drop steps of a figure's frame (`.frame_rows_top()` and friends) in
# the state `st` (`comp`, its collected legend `figguides`) with the theme
# `rt0`, in the order of the drop table (`.DROP_TABLE`), with the steps
# `cell(kind)` gives for each kind added after the figure's own: the
# figure's caption, subtitle and title bands each go before the cells'
# of the same kind, and its collected legend before the cells' legends on
# its side (with the legend rows above or below the cells, the legend
# columns beside them, after every axis kind of its direction).
.frame_drop_steps <- function(st, rt0, cell = function(kind) list()) {
  comp <- st$comp
  out <- list()
  fig_side <- if (length(st$figguides)) .fig_legend_side(rt0)
  drop_legend <- function(st) {
    st$figguides <- list()
    st
  }
  for (kind in names(.DROP_TABLE)) {
    if (
      kind %in%
        c("caption", "subtitle", "title") &&
        .has_band(comp@labels, rt0, kind)
    ) {
      fk <- paste0("fig_", kind)
      out[[length(out) + 1L]] <- .drop_step(
        fk,
        .overrun_label(fk),
        paste0("fig-", kind),
        local({
          kind <- kind
          function(st) {
            labels <- st$comp@labels
            labels[kind] <- list(NULL)
            st$comp@labels <- labels
            st
          }
        })
      )
    }
    if (
      identical(kind, "legend_rows") && isTRUE(fig_side %in% c("top", "bottom"))
    ) {
      out[[length(out) + 1L]] <- .drop_step(
        "fig_legend_rows",
        .overrun_label("fig_legend_rows"),
        "fig-legend",
        drop_legend
      )
    }
    if (
      identical(kind, "legend_cols") && isTRUE(fig_side %in% c("left", "right"))
    ) {
      out[[length(out) + 1L]] <- .drop_step(
        "fig_legend_cols",
        .overrun_label("fig_legend_cols"),
        "fig-legend",
        drop_legend
      )
    }
    out <- c(out, cell(kind))
  }
  out
}

# The plans of an aligned composition with their tick-label keep masks
# (`.panel_keeps()`, the one thinning step of a plot) for their panel's size
# in the solved figure grid `glo` on the `page` inside the margin `m`: the
# labels of a cell squeezed far below what they need thin, its
# secondary axes' too, and `guide_axis(check.overlap =
# TRUE)` applies, as in a single plot. Thinned labels keep inside their cell:
# towards a neighbouring cell, the tracks between the cell's panel
# and its composition column's (row's) edge and half the gap between cells;
# towards the figure's edge, as much as they need (the spacer holds them).
.comp_tick_keep <- function(plans, glo, m, page, comp) {
  # (a cell squeezed away keeps 0 mm, so its labels thin to none)
  one <- pmax(.comp_null_mm(glo, m, page, overflow = TRUE), 0)
  if (!all(is.finite(one))) {
    return(plans)
  }
  tk <- .comp_track_model(glo, plans, comp)
  size <- ifelse(
    tk$null > 0,
    tk$null * ifelse(tk$dir == "col", one[["w"]], one[["h"]]),
    tk$mm
  )
  size[!is.finite(size)] <- 0
  wmm <- size[tk$dir == "col"]
  hmm <- size[tk$dir == "row"]
  half_gap <- (glo$gap_mm %||% 0) / 2
  ncomp <- c(length(glo$merged$gcol), length(glo$merged$grow))
  grid_mm <- .comp_grid_mm(glo, one)
  for (i in seq_along(plans)) {
    pl <- plans[[i]]
    if (.comp_block(pl) || isTRUE(pl$lay$respect)) {
      next
    }
    gm <- glo$map[[i]]
    e <- gm$cell
    pmm <- .comp_cell_panel_mm(glo, i, grid_mm)
    # (the tracks of its area outside its panel area, `from` to `to`, and
    # on a side it lays out itself its own tracks inside the area)
    own <- .comp_own_sides(pl)
    lay_w <- .unit_parts(pl$lay$widths)$mm
    lay_h <- .unit_parts(.lay_heights(pl$lay))$mm
    own_mm <- c(
      l = sum(lay_w[seq_len(min(pl$lay$panel_col) - 1L)], na.rm = TRUE),
      r = sum(lay_w[-seq_len(max(pl$lay$panel_col))], na.rm = TRUE),
      t = sum(lay_h[seq_len(min(pl$lay$panel_row) - 1L)], na.rm = TRUE),
      b = sum(lay_h[-seq_len(max(pl$lay$panel_row))], na.rm = TRUE)
    ) *
      own[c("l", "r", "t", "b")]
    past <- function(size, from, to, sd) {
      sum(size[seq(from, length.out = max(to - from + 1L, 0L))]) + own_mm[[sd]]
    }
    room <- list(
      x = c(
        if (e$c > 1L) {
          past(wmm, gm$first_col, gm$panel_col - 1L, "l") + half_gap
        } else {
          Inf
        },
        if (e$c + e$cs - 1L < ncomp[1]) {
          past(wmm, gm$panel_col_last + 1L, gm$last_col, "r") + half_gap
        } else {
          Inf
        }
      ),
      y = c(
        if (e$r + e$rs - 1L < ncomp[2]) {
          past(hmm, gm$panel_row_last + 1L, gm$last_row, "b") + half_gap
        } else {
          Inf
        },
        if (e$r > 1L) {
          past(hmm, gm$first_row, gm$panel_row - 1L, "t") + half_gap
        } else {
          Inf
        }
      )
    )
    rt <- .rt_dropping(pl$rt, pl$dropped_tracks)
    hv <- .hv_roles(pl$built$scales$x, pl$built$scales$y, pl$flip)
    keeps <- .panel_keeps(
      pl$built,
      pl$flip,
      rt,
      pmm,
      pmm,
      .axis_rot(hv$h, rt[["axis.text.x"]]),
      .axis_rot(hv$v, rt[["axis.text.y"]]),
      room = room,
      wrap_mm = list(
        x = pl$lay$xwrap_mm %||% NA_real_,
        x2 = pl$lay$x2wrap_mm %||% NA_real_
      )
    )
    for (f in c(
      "x_keep",
      "y_keep",
      "x_keep_panels",
      "y_keep_panels",
      "x2_keep",
      "y2_keep"
    )) {
      plans[[i]]$lay[f] <- list(keeps[[f]])
    }
  }
  plans
}

# Spreadsheet-style alphabetic labels: A..Z, AA, AB, ... (bijective base-26), so
# a composition of more than 26 sub-plots keeps labelling instead of hitting the
# NA that `LETTERS[seq_len(n)]` returns past 26.
.alpha_labels <- function(n, upper = TRUE) {
  alph <- if (upper) LETTERS else letters
  vapply(
    seq_len(n),
    function(i) {
      out <- character(0)
      while (i > 0) {
        i <- i - 1L
        out <- c(alph[i %% 26L + 1L], out)
        i <- i %/% 26L
      }
      paste(out, collapse = "")
    },
    character(1)
  )
}

# Auto-tag labels for n sub-plots, e.g. "A","B",… / "1","2",… / "i","ii",…
.format_tags <- function(n, tag) {
  level <- tag$levels[1]
  body <- switch(
    level,
    "A" = .alpha_labels(n, upper = TRUE),
    "a" = .alpha_labels(n, upper = FALSE),
    "1" = as.character(seq_len(n)),
    "i" = tolower(utils::as.roman(seq_len(n))),
    "I" = as.character(utils::as.roman(seq_len(n))),
    as.character(seq_len(n))
  )
  paste0(tag$prefix %||% "", body, tag$suffix %||% "")
}

# A composition's auto-tag labels, one per sub-plot, or NULL when it has none
# (no `tag_levels`, or a blank plot.tag element).
.comp_tags <- function(comp, n, rt) {
  if (is.null(comp@tag) || .is_blank(.band_el(rt, "tag"))) {
    return(NULL)
  }
  .format_tags(n, comp@tag)
}

# Draw a sub-plot's auto-tag in the band reserved above its row
# (`ctag_row`), across the cell's own columns: at its top-left
# corner, as ggplot2 / patchwork place plot.tag, and rotated by the element's
# angle as the plot tag is.
.draw_tag_corner <- function(scene, gm, text, rt) {
  ncol <- gm$last_col - gm$first_col + 1L
  .draw_band_kind(scene, "tag", gm$ctag_row, ncol, text, rt, col = gm$first_col)
}
