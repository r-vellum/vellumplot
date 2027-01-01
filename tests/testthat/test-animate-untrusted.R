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

  # a constant text label from the spec
  spec <- as_spec(vplot(d) |> mark_text(x = x, y = y, label = "plain"))
  spec$layers[[1]]$params$label <- payload
  p <- from_spec(spec)
  expect_error(
    animate(p |> transition_states(g), nframes = 4),
    class = "vellumplot_unsafe_spec"
  )
  expect_false(file.exists(flag))

  # a template reads frame variables directly, not through `.data`
  p <- spec_from_json(spec_to_json(
    vplot(d) |> mark_point(x = x, y = y) |> labs(title = "{.data$frame}")
  ))
  expect_error(
    animate(p |> transition_states(g), nframes = 4),
    "`.data`",
    class = "vellumplot_unsafe_spec"
  )
})

test_that("animate() draws text labels mapped from data as they are, without evaluating them", {
  skip_if_not_installed("jsonlite")
  flag <- tempfile()
  withr::defer(unlink(flag))
  payload <- sprintf("{file.create('%s')}", gsub("\\\\", "/", flag))
  d <- data.frame(
    x = 1:4,
    y = 1:4,
    g = c("a", "a", "b", "b"),
    lab = c(payload, "{closest_state}", "c", "d")
  )
  texts <- vplot(d) |> mark_text(x = x, y = y, label = lab)
  for (p in list(texts, spec_from_json(spec_to_json(texts)))) {
    a <- animate(p |> transition_states(g), nframes = 4)
    expect_false(file.exists(flag))
    svg <- vellum::vl_scene_svg(a@scenes[[1]])
    expect_match(svg, "file.create", fixed = TRUE)
    expect_match(svg, "{closest_state}", fixed = TRUE)
  }
  # data taken out of an untrusted plot into a new one stays text too
  u <- spec_from_json(spec_to_json(texts))
  a <- animate(
    vplot(u@data) |>
      mark_text(x = x, y = y, label = lab) |>
      transition_states(g),
    nframes = 4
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
  # a constant text label given in the mark call fills in too
  texts <- vplot(d) |> mark_text(x = x, y = y, label = "at {closest_state}")
  expect_match(first_svg(texts), "at a", fixed = TRUE)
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
