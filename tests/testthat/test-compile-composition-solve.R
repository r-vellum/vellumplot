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
