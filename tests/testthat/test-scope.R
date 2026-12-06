# R-16: one scope value names every viewport and key prefix (R/scope.R). It
# fixes by construction VP-242 (the draw state outlived a compile), VP-244
# (nested collected legends both named "legend"), VP-246 (the inset wrapper
# was not scoped by cell) and VP-257 (a plot drawn as a mark repeated its
# host's names and keys).

scope_names <- function(x) vellum::node_names(vellum::as_vellum_scene(x))

scope_keys <- function(x) {
  e <- vellum::scene_model(vellum::as_vellum_scene(x))$elements
  e$key[!is.na(e$key) & !startsWith(e$key, "legend:")]
}

test_that("the naming function derives names and key units from the path", {
  root <- vellumplot:::.scope_root()
  expect_identical(vellumplot:::.scope_name(root, "panel-1-1"), "panel-1-1")
  expect_null(vellumplot:::.scope_unit(root))
  cell <- vellumplot:::.scope_cell(root, 2L)
  ins <- vellumplot:::.scope_inset(2L, 1L)
  expect_identical(
    vellumplot:::.scope_name(ins, "panel-1-1"),
    "cell-2-inset-1-panel-1-1"
  )
  expect_identical(vellumplot:::.scope_name(ins), "cell-2-inset-1")
  expect_identical(vellumplot:::.scope_unit(ins), "cell-2:inset-1")
  expect_true(vellumplot:::.scope_is_cell(cell))
  expect_false(vellumplot:::.scope_is_cell(ins))
  mark <- vellumplot:::.scope_mark(ins, 1L)
  expect_identical(vellumplot:::.scope_unit(mark), "cell-2:inset-1:mark-1")
})

test_that("a composition's scopes number cells, insets and nested ones", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  comp <- hconcat(inset(p, p), vconcat(p, plot_spacer(), inset(p, p)))
  sc <- vellumplot:::.comp_scope(comp)
  expect_identical(sc$path, character())
  expect_identical(sc$plots[[1]]$path, "comp-1")
  expect_identical(sc$plots[[1]]$plots[[1]]$path, "cell-1")
  expect_identical(sc$plots[[1]]$insets[[1]]$path, c("cell-1", "inset-1"))
  inner <- sc$plots[[2]]
  expect_identical(inner$path, "comp-2")
  expect_identical(inner$plots[[1]]$path, "cell-2")
  expect_null(inner$plots[[2]])
  expect_identical(inner$plots[[3]]$path, "comp-3")
  expect_identical(inner$plots[[3]]$insets[[1]]$path, c("cell-3", "inset-1"))
  # the interaction model reads the same ids
  expect_identical(
    vapply(vellumplot:::.composition_units(comp), `[[`, "", "id"),
    c("cell-1", "cell-1:inset-1", "cell-2", "cell-3", "cell-3:inset-1")
  )
})

test_that("an inset's wrapper viewport is scoped by its cell (VP-246)", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  q <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
  nn <- scope_names(hconcat(inset(p, q), inset(p, q)))
  expect_true(all(c("cell-1-inset-1", "cell-2-inset-1") %in% nn))
  expect_false("inset-1" %in% nn)
  expect_false(anyDuplicated(nn) > 0L)
  # an inset over one plot is under that plot's cell
  expect_true("cell-1-inset-1" %in% scope_names(inset(p, q)))
})

test_that("nested compositions' collected legends get their own names (VP-244)", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, color = factor(cyl))
  q <- vplot(mtcars) |> mark_point(x = hp, y = mpg, color = factor(cyl))
  nn <- scope_names(hconcat(
    vconcat(p, q, guides = "collect"),
    vconcat(q, p, guides = "collect"),
    guides = "keep"
  ))
  expect_true(all(c("comp-1-legend", "comp-2-legend") %in% nn))
  expect_false("legend" %in% nn)
  # the same with an inner composition laid out independently
  pf <- p |> facet_wrap(~am)
  nn <- scope_names(hconcat(
    vconcat(pf, q, guides = "collect"),
    vconcat(q, p, guides = "collect"),
    guides = "keep"
  ))
  expect_true(all(c("comp-1-legend", "comp-2-legend") %in% nn))
  # the top-level composition's collected legend keeps its name
  expect_true("legend" %in% scope_names(hconcat(p, q, guides = "collect")))
})

test_that("a plot drawn as a mark gets a scope under its host (VP-257)", {
  mt <- mtcars
  mt$nm <- rownames(mtcars)
  inner <- vplot(mt) |> mark_point(x = wt, y = mpg, data_id = nm)
  host <- function() {
    vplot(mt) |>
      mark_point(x = wt, y = mpg, data_id = nm) |>
      annotate("grob", x = 3, y = 25, grob = inner, width = 70, height = 50)
  }
  nn <- scope_names(host())
  expect_true(all(c("mark-1-plot", "mark-1-panel-1-1") %in% nn))
  expect_false(anyDuplicated(nn) > 0L)
  k <- scope_keys(host())
  expect_false(anyDuplicated(k) > 0L)
  expect_true(any(startsWith(k, "mark-1:")))
  # in a composition cell, under the cell
  comp <- hconcat(host(), host())
  nn <- scope_names(comp)
  expect_true(all(c("cell-1-mark-1-plot", "cell-2-mark-1-plot") %in% nn))
  expect_false(anyDuplicated(nn) > 0L)
  k <- scope_keys(comp)
  expect_true(any(startsWith(k, "cell-2:mark-1:")))
  expect_false(anyDuplicated(k) > 0L)
})

test_that("the draw state does not outlive a compile (VP-242)", {
  # it lives in the compile's own context (R/context.R, test-context.R)
  state <- function() vellumplot:::.ctx_now()
  before <- state()
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  df <- data.frame(g = c("a", "b"))
  df$v <- list(1:5, 5:1)
  spark <- vtable(df, spark = list(v = "line"))
  for (x in list(p, hconcat(p, inset(p, p)), spark)) {
    vellum::as_vellum_scene(x)
    # $page (the plot's page size) used to keep the last compile's value
    expect_identical(state(), before)
  }
})

# VP-182: an inset plot is no composition cell, so its mark keys took no cell
# prefix and repeated from inset to inset. Each inset now has a scope,
# "<first cell of its composition>:inset-<j>", in front of its keys.

inset_keys_spec <- function() {
  mt <- mtcars
  mt$nm <- rownames(mtcars)
  vplot(mt) |>
    mark_point(x = wt, y = mpg, tooltip = nm) |>
    select_point("s")
}

# (a small inset is laid out on its box and leaves out its axis titles or
# labels with a warning, VP-238: not what these tests are about)
keyed_elements <- function(x) {
  e <- suppressWarnings(vellum::scene_model(vellum::as_vellum_scene(
    x
  )))$elements
  e[!is.na(e$key) & !startsWith(e$key, "legend:"), ]
}

key_scopes <- function(k) unique(sub(":p[0-9]+-[0-9]+:l.*$", "", k))

test_that("insets in two cells get distinct, cell-scoped keys", {
  sp <- inset_keys_spec()
  ins <- function() {
    inset(sp, sp, left = 0.6, bottom = 0.6, right = 0.95, top = 0.95)
  }
  e <- keyed_elements(hconcat(ins(), ins()))
  expect_false(anyDuplicated(e$key) > 0)
  expect_setequal(
    key_scopes(e$key),
    c("cell-1", "cell-1:inset-1", "cell-2", "cell-2:inset-1")
  )
  # every inset key still names its cell first, as hosts match on "cell-"
  expect_true(all(startsWith(e$key, "cell-")))
  # an inset mark carries its unprefixed identity as `join`, as a cell's does
  hit <- which(e$key == "cell-2:inset-1:p1-1:l1:3")
  expect_length(hit, 1L)
  expect_identical(e$meta[[hit]]$join, "3")
})

test_that("chained insets count up; a lone plot's keys are unchanged", {
  sp <- inset_keys_spec()
  x <- inset(sp, sp, on_top = FALSE) |>
    inset(
      sp,
      left = 0.1,
      right = 0.3,
      bottom = 0.1,
      top = 0.3,
      align_to = "full"
    )
  e <- keyed_elements(x)
  expect_false(anyDuplicated(e$key) > 0)
  expect_setequal(
    key_scopes(e$key),
    c("cell-1", "cell-1:inset-1", "cell-1:inset-2")
  )
  expect_true(all(startsWith(keyed_elements(sp)$key, "p1-1:l1:")))
})

test_that("an inset over a composition sharing a first cell stays unique", {
  sp <- inset_keys_spec()
  x <- inset(
    hconcat(inset(sp, sp), sp),
    sp,
    left = 0.4,
    right = 0.6,
    bottom = 0.4,
    top = 0.6
  )
  e <- keyed_elements(x)
  expect_false(anyDuplicated(e$key) > 0)
  expect_setequal(
    key_scopes(e$key),
    c("cell-1", "cell-1:inset-1", "cell-1:inset-2", "cell-2")
  )
})

# VP-191: an inset's panels were named "panel-1-1" like a lone plot's, so two
# insets shared panel names and a host finding a pan group by name zoomed the
# wrong one. They now take the inset's scope.
test_that("inset panels are named and celled by their scope (VP-191)", {
  sp <- inset_keys_spec()
  ins <- function() {
    inset(sp, sp, left = 0.6, bottom = 0.6, right = 0.95, top = 0.95)
  }
  x <- hconcat(ins(), ins())
  # (on some fonts the small insets leave out their x title, VP-238)
  sc <- suppressWarnings(vellum::as_vellum_scene(x))
  pn <- vellum::scene_model(sc)$panels
  pn <- pn[grepl("panel-", pn$name), ]
  expect_identical(
    pn$name,
    c(
      "cell-1-panel-1-1",
      "cell-1-inset-1-panel-1-1",
      "cell-2-panel-1-1",
      "cell-2-inset-1-panel-1-1"
    )
  )
  expect_identical(
    vapply(pn$meta, function(m) m$cell %||% NA_character_, ""),
    c("cell-1", "cell-1:inset-1", "cell-2", "cell-2:inset-1")
  )
  # provenance names the inset's panel the same way
  pr <- attr(sc, "vellumplot_provenance")
  expect_true("cell-2-inset-1-panel-1-1" %in% unlist(lapply(pr, `[[`, "panel")))
  # a faceted inset scopes each of its panels
  pn <- suppressWarnings(vellum::scene_model(vellum::as_vellum_scene(
    inset(sp, sp |> facet_wrap(~am))
  )))$panels
  expect_true(all(
    c("cell-1-inset-1-panel-1-1", "cell-1-inset-1-panel-1-2") %in% pn$name
  ))
  # a lone plot's panels are unchanged
  pn <- vellum::scene_model(vellum::as_vellum_scene(sp))$panels
  expect_true("panel-1-1" %in% pn$name)
})

# VP-192: only a composition's leaf cells were walked for its interaction
# model, so a selection declared on an inset never reached the host, and an
# inset's condition tags took no scope.
test_that("an inset's selections and conditions join the model (VP-192)", {
  plain <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  top <- vplot(mtcars) |>
    mark_point(
      x = hp,
      y = qsec,
      color = condition("ins", factor(cyl), "grey80")
    ) |>
    select_point("ins")
  im <- interaction_model(inset(plain, top))
  expect_length(im$selections, 1L)
  expect_identical(im$selections[[1]]$name, "ins")
  expect_identical(im$selections[[1]]$cells, list("cell-1:inset-1"))
  expect_identical(im$conditions[[1]]$tag, "ins:color")
  # a cell may condition on a selection only an inset declares
  cond <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg, color = condition("ins", factor(cyl), "red"))
  x <- hconcat(cond, inset(plain, top))
  im <- interaction_model(x)
  expect_identical(im$selections[[1]]$cells, list("cell-2:inset-1"))
  # the tag both share takes each one's id, in the model and on the marks
  tags <- vapply(im$conditions, `[[`, "", "tag")
  expect_setequal(tags, c("cell-1:ins:color", "cell-2:inset-1:ins:color"))
  e <- suppressWarnings(vellum::scene_model(vellum::as_vellum_scene(
    x
  )))$elements
  expect_setequal(unique(unlist(lapply(e$meta, `[[`, "cond"))), tags)
})

test_that("unit ids follow the compiled key scopes (VP-192)", {
  sp <- inset_keys_spec()
  ins <- function(p = sp, ...) {
    inset(p, sp, left = 0.6, bottom = 0.6, right = 0.95, top = 0.95, ...)
  }
  layouts <- list(
    hconcat(ins(), ins()),
    vconcat(hconcat(ins(), sp), hconcat(sp, ins())),
    inset(hconcat(ins(), ins()), sp),
    hconcat(plot_spacer(), ins(), hconcat(sp, ins())),
    ins(on_top = FALSE) |> inset(sp, align_to = "full")
  )
  for (x in layouts) {
    ids <- vapply(vellumplot:::.composition_units(x), `[[`, "", "id")
    expect_setequal(ids, key_scopes(keyed_elements(x)$key))
  }
})

test_that("strip and axis viewports are scoped by cell and inset (VP-204)", {
  pc <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  pf <- pc |> facet_wrap(~am)
  nn <- vellum::node_names(vellum::as_vellum_scene(
    hconcat(inset(pf, pf, left = 0.3, bottom = 0.3), pf, width = 12, height = 8)
  ))
  sa <- grep("strip|axis", nn, value = TRUE)
  # nothing unscoped, and every name once
  expect_true(all(startsWith(sa, "cell-")))
  expect_false(anyDuplicated(sa) > 0L)
  expect_true(all(
    c(
      "cell-1-strip-1-1",
      "cell-1-inset-1-strip-1-1",
      "cell-2-strip-1-1",
      "cell-1-inset-1-axis-title-y"
    ) %in%
      sa
  ))
  expect_true(any(startsWith(sa, "cell-1-inset-1-axis-x-")))
  expect_true(any(startsWith(sa, "cell-2-axis-y-")))
  # the aligned layout scopes its cells' axes too ("axis-y-<row>" was shared
  # by two cells in one row)
  na <- vellum::node_names(vellum::as_vellum_scene(hconcat(pc, pc)))
  ya <- grep("axis-y-", na, value = TRUE)
  expect_length(ya, 2L)
  expect_true(all(startsWith(ya, c("cell-1-", "cell-2-"))))
  # a lone plot keeps its names
  nl <- vellum::node_names(vellum::as_vellum_scene(pf))
  expect_true("strip-1-1" %in% nl)
  expect_true("axis-title-x" %in% nl)
})

test_that("vtable sparklines are each scoped as a cell (VP-220)", {
  df <- data.frame(name = c("a", "b", "c"))
  df$trend <- list(1:5, c(2, 1, 3), c(5, 4, 4, 2))
  nn <- vellum::node_names(vellum::as_vellum_scene(
    vtable(df, spark = list(trend = "line"))
  ))
  expect_false(anyDuplicated(nn) > 0L)
  expect_true(all(
    paste0("cell-", 1:3, "-panel-1-1") %in% nn
  ))
  expect_false("panel-1-1" %in% nn)
  # a keyed sparkline's keys carry its cell, so rows no longer share keys
  spark <- function(v) {
    vplot(data.frame(
      i = seq_along(v),
      v = v,
      id = paste0("k", seq_along(v))
    )) |>
      mark_point(x = i, y = v, data_id = id)
  }
  el <- suppressWarnings(vellum::scene_model(vellum::as_vellum_scene(
    vtable(df, spark = list(trend = spark))
  )))$elements
  keys <- el$key[!is.na(el$key)]
  expect_false(anyDuplicated(keys) > 0L)
  expect_true(all(grepl("^cell-[1-3]:", keys)))
  expect_setequal(unique(sub(":.*", "", keys)), paste0("cell-", 1:3))
  # the numbering restarts with every table
  nn2 <- vellum::node_names(vellum::as_vellum_scene(
    vtable(df, spark = list(trend = "line"))
  ))
  expect_identical(sort(nn2), sort(nn))
})

test_that("free facet axes are named by panel track (VP-221)", {
  pw <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  axes <- function(p) {
    nn <- vellum::node_names(vellum::as_vellum_scene(p))
    grep("^axis-[xy]-", nn, value = TRUE)
  }
  fy <- axes(pw |> facet_wrap(~carb, ncol = 3, scales = "free_y"))
  expect_false(anyDuplicated(fy) > 0L)
  expect_length(grep("^axis-y-[0-9]+-[0-9]+$", fy), 6L)
  # the shared x axes keep their names
  expect_length(grep("^axis-x-[0-9]+$", fy), 3L)
  fx <- axes(pw |> facet_wrap(~carb, ncol = 3, scales = "free_x"))
  expect_false(anyDuplicated(fx) > 0L)
  expect_length(grep("^axis-x-[0-9]+-[0-9]+$", fx), 6L)
  expect_length(grep("^axis-y-[0-9]+$", fx), 2L)
  fg <- axes(pw |> facet_grid(am ~ gear, scales = "free"))
  expect_false(anyDuplicated(fg) > 0L)
  # fixed scales: one axis per layout row / column, unchanged
  fixed <- axes(pw |> facet_wrap(~carb, ncol = 3))
  expect_true(all(grepl("^axis-[xy]-[0-9]+$", fixed)))
  # scoped in a composition cell like the shared ones
  nc <- vellum::node_names(vellum::as_vellum_scene(
    hconcat(pw, pw |> facet_wrap(~am, scales = "free_y"))
  ))
  expect_length(grep("^cell-2-axis-y-[0-9]+-[0-9]+$", nc), 2L)
})

test_that("frame and legend viewports are scoped by cell and inset (VP-222)", {
  p <- vplot(mtcars) |> mark_point(x = wt, y = mpg, colour = factor(cyl))
  q <- vplot(mtcars) |> mark_point(x = wt, y = mpg, colour = factor(gear))
  nn <- function(x) {
    suppressWarnings(vellum::node_names(vellum::as_vellum_scene(x)))
  }
  frame <- c("plot", "plot-background", "panel-area")
  # a lone plot keeps its names
  expect_true(all(c(frame, "legend") %in% nn(p)))
  # the cell-by-cell layout, an inset and a marginal plot
  # (an inset wide enough to keep its legend, VP-239)
  ni <- nn(hconcat(
    inset(p |> add_marginal(), q, left = 0.2, bottom = 0.4),
    q |> facet_wrap(~am),
    guides = "keep"
  ))
  expect_false(anyDuplicated(ni) > 0L)
  expect_false(any(c(frame, "legend") %in% ni))
  expect_true(all(
    c(
      paste0("cell-1-", frame),
      paste0("cell-1-inset-1-", frame),
      paste0("cell-2-", frame),
      "cell-1-legend",
      "cell-1-inset-1-legend",
      "cell-2-legend",
      "cell-1-marginal-top",
      "cell-1-marginal-right"
    ) %in%
      ni
  ))
  # the aligned layout's per-cell legends, at and off the theme position and
  # inside
  na <- nn(hconcat(
    p |> theme(legend.position = "inside"),
    q |> guides(colour = guide_legend(position = "left")),
    guides = "keep"
  ))
  expect_false(anyDuplicated(na) > 0L)
  expect_true(all(
    c(
      "cell-1-legend",
      "cell-1-legend-inside-anchor",
      "cell-2-legend-left"
    ) %in%
      na
  ))
  # a guide placed inside while the theme's legend is outside: the legend
  # ("legend-inside") and its anchor span no longer share a name
  gi <- p |> guides(colour = guide_legend(position = "inside"))
  nl <- nn(gi)
  expect_false(anyDuplicated(nl) > 0L)
  expect_true(all(c("legend-inside", "legend-inside-anchor") %in% nl))
  ng <- nn(hconcat(gi, q |> facet_wrap(~am), guides = "keep"))
  expect_false(anyDuplicated(ng) > 0L)
  expect_true(all(
    c("cell-1-legend-inside", "cell-1-legend-inside-anchor") %in% ng
  ))
  # a collected legend belongs to the figure: unscoped
  nf <- nn(hconcat(p, p |> facet_wrap(~am)))
  expect_true("legend" %in% nf)
  expect_false(any(grepl("^cell-[0-9]+-legend", nf)))
  # per-panel legends in a cell
  np <- nn(hconcat(
    p,
    q |> facet_wrap(~am) |> resolve_scale(colour = "independent"),
    guides = "keep"
  ))
  expect_true(all(
    c("cell-2-legend-panel-1-1", "cell-2-legend-panel-1-2") %in% np
  ))
})

test_that("a selection name declared two ways is an error (VP-206)", {
  pc <- vplot(mtcars) |> mark_point(x = wt, y = mpg)
  a <- pc |> select_point("s")
  b <- pc |> select_interval("s")
  expect_error(interaction_model(hconcat(a, b)), "cell-1.*cell-2")
  expect_error(interaction_model(hconcat(a, b)), "declared twice")
  expect_error(interaction_model(inset(a, b)), "cell-1:inset-1")
  # same type, different options
  c2 <- pc |> select_point("s", on = "hover")
  expect_error(
    interaction_model(vconcat(a, c2)),
    'on = "click".*on = "hover"'
  )
  expect_error(interaction_model(hconcat(a, b)), 'an "interval" selection')
  # one plot declaring it twice
  expect_error(
    interaction_model(a |> add_selection(select_interval("s"))),
    "the plot"
  )
  # one plot declaring the same selection twice keeps one record, as a
  # composition does
  im <- interaction_model(a |> select_point("s"))
  expect_length(im$selections, 1L)
  im <- interaction_model(hconcat(a |> select_point("s"), a))
  expect_identical(unlist(im$selections[[1]]$cells), c("cell-1", "cell-2"))
  # the same declaration on several cells is one selection
  sel <- select_point("s")
  im <- interaction_model(hconcat(
    pc |> add_selection(sel),
    pc |> add_selection(sel)
  ))
  expect_length(im$selections, 1L)
  expect_identical(unlist(im$selections[[1]]$cells), c("cell-1", "cell-2"))
})
