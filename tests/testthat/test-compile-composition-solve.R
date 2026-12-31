# The layout solve of an aligned composition (`.comp_solve()`): the wraps,
# spacers and drops it settles on, checked against the grid it returns.

test_that("cells' x labels draw with the wraps the panels the end-tick spacer leaves call for", {
  labs <- c("aa bb", "cc dd", "ee ff", "the last label of all")
  a <- vplot(data.frame(x = factor(labs, labs), y = 1:4)) |>
    mark_bar(x = x, y = y, stat = "identity")
  solve <- .comp_solve
  got <- NULL
  local_mocked_bindings(
    .comp_solve = function(comp, plans, rt0, figguides, m0, page, ...) {
      r <- solve(comp, plans, rt0, figguides, m0, page, ...)
      got <<- list(r = r, page = page)
      r
    }
  )
  # (a right spacer for the last label, with no figure margin to hold it)
  for (w in seq(4, 8, by = 0.1)) {
    got <- NULL
    suppressWarnings(vellum::as_vellum_scene(theme(
      hconcat(a, a, width = w, height = 2.5),
      plot.margin = c(0, 0, 0, 0)
    )))
    expect_false(is.null(got))
    # the wraps the drawn panels call for, from scratch
    need <- .comp_wrap_x(got$r$plans, got$r$glo, got$r$m, got$page)
    for (i in seq_along(need)) {
      drawn <- got$r$plans[[i]]$lay$xwrap_mm %||% NA_real_
      want <- need[[i]]$lay$xwrap_mm %||% NA_real_
      if (!any(is.finite(want))) {
        next
      }
      # labels that collide on the drawn panel wrap, to budgets no wider
      # than the panel gives them
      expect_length(drawn, length(want))
      expect_true(
        all(!is.finite(want) | (is.finite(drawn) & drawn <= want + 0.01)),
        label = paste("width", w, "cell", i)
      )
    }
  }
})

test_that("a nested composition's drop estimate makes its plans as its block draws them", {
  pa <- vplot(mtcars) |>
    mark_point(x = wt, y = mpg) |>
    labs(title = "a", caption = "a caption")
  pb <- vplot(mtcars) |>
    mark_point(x = wt, y = disp, color = factor(cyl)) |>
    labs(caption = "b caption")
  pc <- vplot(mtcars) |> mark_histogram(x = mpg, bins = 8)
  # (a plot with insets and labels of its own: a nested composition in a
  # block, which keeps its legend and trims its outer margins)
  nested <- inset(pb, pc) |> compose_annotation(title = "T", subtitle = "S")
  calls <- list()
  plans <- .comp_plans
  local_mocked_bindings(
    .comp_plans = function(comp, scope = NULL, ctx, page = NULL, place) {
      if (identical(comp@labels$title, "T")) {
        estimate <- any(vapply(
          sys.calls(),
          function(cl) identical(cl[[1]], quote(.comp_nested_short)),
          NA
        ))
        calls[[length(calls) + 1L]] <<- list(
          from = if (estimate) "estimate" else "draw",
          made = list(guides = comp@guides, trim = place$trim)
        )
      }
      plans(comp, scope, ctx, page, place)
    }
  )
  comp <- hconcat(pa, nested, width = 6, height = 1.6, guides = "keep")
  suppressWarnings(vellum::as_vellum_scene(comp))
  from <- vapply(calls, `[[`, "", "from")
  expect_true(all(c("estimate", "draw") %in% from))
  made <- unique(lapply(calls, `[[`, "made"))
  expect_length(made, 1L)
  expect_identical(made[[1]]$guides, "keep")
  expect_true(all(made[[1]]$trim))
})

test_that("stacked y titles keep fits only once a further pass leaves them unchanged", {
  # Each title fits on one line beside the other wrapped and wraps beside
  # it on one line, so the two flip together on every pass.
  flip <- function(i, kept, fs) {
    other <- setdiff(which(kept), i)
    if (is.numeric(fs[[other]])) NULL else 20
  }
  alone <- list(NULL, NULL)
  fs <- .ytitle_kept_fits(alone, c(TRUE, TRUE), flip)
  expect_identical(fs, list("drop", "drop"))

  # Fits that settle are returned as they settle, the titles not kept left
  # as they were alone.
  settle <- function(i, kept, fs) {
    if (i == 1L) {
      20
    } else if (is.numeric(fs[[1]])) {
      NULL
    } else {
      30
    }
  }
  fs <- .ytitle_kept_fits(list(NULL, NULL, 5), c(TRUE, TRUE, FALSE), settle)
  expect_identical(fs, list(20, NULL, 5))
  # a lone title judged with nothing beside it is its fit alone
  lone <- function(i, kept, fs) NULL
  expect_identical(.ytitle_kept_fits(list(NULL), TRUE, lone), list(NULL))
})
