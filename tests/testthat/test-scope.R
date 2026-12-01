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
  ins <- vellumplot:::.scope_child(cell, "inset-1")
  expect_identical(
    vellumplot:::.scope_name(ins, "panel-1-1"),
    "cell-2-inset-1-panel-1-1"
  )
  expect_identical(vellumplot:::.scope_name(ins), "cell-2-inset-1")
  expect_identical(vellumplot:::.scope_unit(ins), "cell-2:inset-1")
  expect_true(vellumplot:::.scope_is_cell(cell))
  expect_false(vellumplot:::.scope_is_cell(ins))
  mark <- vellumplot:::.scope_child(ins, "mark-1")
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
      annotate("grob", x = 3, y = 25, grob = inner, width = 30, height = 20)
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
  state <- function() {
    ctx <- vellumplot:::.mark_ctx
    nm <- setdiff(ls(ctx, all.names = TRUE), vellumplot:::.MARK_CTX_SHARED)
    mget(sort(nm), envir = ctx)
  }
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
