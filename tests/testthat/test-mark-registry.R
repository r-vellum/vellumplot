test_that("every mark record names functions that exist", {
  for (spec in .mark_registry()) {
    expect_true(is.function(.mark_fn(spec, "emit")), label = spec$id)
    for (field in c("resolve", "footprint")) {
      if (!is.null(spec[[field]])) {
        expect_true(is.function(.mark_fn(spec, field)), label = spec$id)
      }
    }
    expect_true(
      exists(spec$constructor, envir = asNamespace("vellumplot")),
      label = spec$constructor
    )
  }
})

test_that("mark records carry only known flags, positions and policies", {
  for (spec in .mark_registry()) {
    expect_true(all(spec$flags %in% .MARK_FLAGS), label = spec$id)
    expect_true(all(spec$positions %in% .MARK_POSITIONS), label = spec$id)
    expect_true(
      is.null(spec$na) || spec$na %in% c("remove", "gap"),
      label = spec$id
    )
    expect_true(
      is.null(spec$graph) || spec$graph %in% c("nodes", "edges", "flow"),
      label = spec$id
    )
    expect_true(
      spec$key_glyph %in% c("point", "line", "label", "square"),
      label = spec$id
    )
  }
  expect_identical(
    names(.mark_registry()),
    unname(vapply(
      .mark_registry(),
      function(m) m$id,
      ""
    ))
  )
})

test_that("registry queries answer for unknown marks without error", {
  expect_null(.mark_spec("no_such_mark"))
  expect_false(.mark_has("no_such_mark", "paint"))
  expect_identical(.mark_has(c("bar", "point"), "paint"), c(TRUE, FALSE))
  expect_identical(.key_glyph_for_mark("no_such_mark"), "square")
  expect_identical(
    .layer_phrase(LayerSpec(mark = "no_such_mark")),
    "no_such_mark plot"
  )
  expect_null(.mark_footprint(list(mark = "no_such_mark"), "x", NULL))
})

test_that("the stat-backed constructors add registered marks", {
  layers <- list(
    vplot(mtcars) |> mark_histogram(x = wt),
    vplot(mtcars) |> mark_density(x = wt),
    vplot(mtcars) |> mark_qq(sample = mpg),
    vplot(mtcars) |> mark_ecdf(x = mpg)
  )
  marks <- vapply(layers, function(p) p@layers[[1]]@mark, "")
  expect_true(all(marks %in% names(.mark_registry())))
})
