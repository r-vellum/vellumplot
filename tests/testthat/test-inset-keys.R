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

keyed_elements <- function(x) {
  e <- vellum::scene_model(vellum::as_vellum_scene(x))$elements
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
  sc <- vellum::as_vellum_scene(x)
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
  pn <- vellum::scene_model(vellum::as_vellum_scene(
    inset(sp, sp |> facet_wrap(~am))
  ))$panels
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
  e <- vellum::scene_model(vellum::as_vellum_scene(x))$elements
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
