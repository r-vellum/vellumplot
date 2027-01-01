test_that("animate() runs no R code from the labels of a plot read from an untrusted spec", {
  skip_if_not_installed("jsonlite")
  flag <- tempfile()
  withr::defer(unlink(flag))
  payload <- sprintf("{file.create('%s')}", gsub("\\\\", "/", flag))
  d <- data.frame(x = 1:4, y = 1:4, g = c("a", "a", "b", "b"), l = payload)

  titled <- vplot(d) |> mark_point(x = x, y = y) |> labs(title = payload)
  p <- vplot_from_spec(spec_to_json(titled), data = d)
  expect_error(
    animate(p |> transition_states(g), nframes = 4),
    "file.create",
    class = "vellumplot_unsafe_spec"
  )
  expect_false(file.exists(flag))

  # a text label from the spec's inline data
  texts <- vplot(d) |> mark_text(x = x, y = y, label = l)
  p <- spec_from_json(spec_to_json(texts))
  expect_error(
    animate(p |> transition_states(g), nframes = 4),
    class = "vellumplot_unsafe_spec"
  )
  expect_false(file.exists(flag))
})

test_that("frame variables still fill in the labels of trusted and untrusted plots", {
  skip_if_not_installed("jsonlite")
  d <- data.frame(x = 1:4, y = 1:4, g = c("a", "a", "b", "b"))
  p <- vplot(d) |>
    mark_point(x = x, y = y) |>
    labs(title = "State {toupper(closest_state)}")
  first_svg <- function(plot) {
    a <- animate(plot |> transition_states(g), nframes = 4)
    vellum::vl_scene_svg(a@scenes[[1]])
  }
  expect_match(first_svg(p), "State A", fixed = TRUE)
  expect_match(
    first_svg(spec_from_json(spec_to_json(p))),
    "State A",
    fixed = TRUE
  )
  # a trusted plot's labels may call any function of the caller
  shout <- function(x) paste0(toupper(x), "!")
  q <- vplot(d) |>
    mark_point(x = x, y = y) |>
    labs(title = "State {shout(closest_state)}")
  expect_match(first_svg(q), "State A!", fixed = TRUE)
  expect_match(
    first_svg(spec_from_json(spec_to_json(q), trusted = TRUE)),
    "State A!",
    fixed = TRUE
  )
})
