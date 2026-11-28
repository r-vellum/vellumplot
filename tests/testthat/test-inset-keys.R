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
