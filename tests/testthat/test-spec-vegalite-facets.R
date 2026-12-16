# spec_to_vegalite() / spec_from_vegalite(): Vega-Lite facets and the facet-level resolve.

test_that("facet_wrap maps to the Vega-Lite facet operator", {
  p <- cars_pts() |> facet_wrap(~cyl, ncol = 2L)
  vl <- spec_to_vegalite(p)
  expect_identical(vl$facet$field, "cyl")
  expect_identical(vl$columns, 2L)
  expect_identical(vl$spec$mark$type, "point")
})

test_that("a facet on a non-syntactic column exports the column's name", {
  d <- data.frame(
    x = 1:6,
    y = 1:6,
    `my var` = rep(c("a", "b"), 3),
    `a-b` = rep(c("p", "q", "r"), 2),
    check.names = FALSE
  )
  vl <- vplot(d) |>
    mark_point(x = x, y = y) |>
    facet_grid(`my var` ~ `a-b`) |>
    spec_to_vegalite()
  fields <- c(vl$facet$row$field, vl$facet$column$field)
  # a field Vega-Lite would misread is faceted on a plain-named copy,
  # titled with the column's name
  titles <- c(
    vl$facet$row$title %||% fields[1],
    vl$facet$column$title %||% fields[2]
  )
  expect_identical(titles, c("my var", "a-b"))
  expect_false(any(grepl("`", fields, fixed = TRUE)))
  calc <- vapply(vl$transform, function(t) t$calculate %||% "", "")
  expect_false(any(grepl("`", calc, fixed = TRUE)))
  wrap <- vplot(d) |>
    mark_point(x = x, y = y) |>
    facet_wrap(~`my var`) |>
    spec_to_vegalite()
  expect_identical(wrap$facet$title %||% wrap$facet$field, "my var")
})

test_that("a Vega-Lite facet on a non-syntactic field imports as that column", {
  values <- list(
    list(x = 1, y = 1, `a-b` = "p", `my var` = "u"),
    list(x = 2, y = 2, `a-b` = "q", `my var` = "v")
  )
  view <- list(
    mark = "point",
    encoding = list(
      x = list(field = "x", type = "quantitative"),
      y = list(field = "y", type = "quantitative")
    )
  )
  wrap <- spec_from_vegalite(list(
    data = list(values = values),
    facet = list(field = "a-b", type = "nominal"),
    spec = view
  ))
  expect_identical(
    rlang::quo_get_expr(wrap@facet@cols[[1]]),
    as.symbol("a-b")
  )
  expect_no_error(.build_panels(wrap))
  grid <- spec_from_vegalite(list(
    data = list(values = values),
    facet = list(
      row = list(field = "my var", type = "nominal"),
      column = list(field = "a-b", type = "nominal")
    ),
    spec = view
  ))
  expect_identical(
    lapply(c(grid@facet@rows, grid@facet@cols), rlang::quo_get_expr),
    list(as.symbol("my var"), as.symbol("a-b"))
  )
  # and exports the column's name again
  out <- spec_to_vegalite(wrap)$facet
  expect_identical(out$title %||% out$field, "a-b")
})

test_that("a facet exports its panel order as the Vega-Lite sort", {
  d <- data.frame(
    x = 1:4,
    y = 1:4,
    f = factor(c("b", "c", "a", NA), levels = c("c", "b", "a"))
  )
  vl <- spec_to_vegalite(vplot(d) |> mark_point(x = x, y = y) |> facet_wrap(~f))
  expect_identical(vl$facet$sort, c("c", "b", "a"))
  vl <- spec_to_vegalite(
    vplot(d) |> mark_point(x = x, y = y) |> facet_grid(f ~ .)
  )
  expect_identical(vl$facet$row$sort, c("c", "b", "a"))
  # the panel of the missing values is headed "NA", where Vega would write
  # "null"
  expect_match(vl$facet$row$header$labelExpr, "'NA'")
  # panels already in Vega-Lite's ascending order need no sort
  d$f <- c("b", "c", "a", "a")
  vl <- spec_to_vegalite(vplot(d) |> mark_point(x = x, y = y) |> facet_wrap(~f))
  expect_null(vl$facet$sort)
  expect_null(vl$facet$header)
  # ascending panels with missing values still need the array, which keeps
  # the NA panel last
  d$f <- factor(c("a", "b", NA, "a"))
  vl <- spec_to_vegalite(vplot(d) |> mark_point(x = x, y = y) |> facet_wrap(~f))
  expect_identical(vl$facet$sort, c("a", "b"))
  d$f <- c("a", "b", NA, "a")
  vl <- spec_to_vegalite(vplot(d) |> mark_point(x = x, y = y) |> facet_wrap(~f))
  expect_identical(vl$facet$sort, c("a", "b"))
  # a logical facet: booleans, labelled as R prints them
  d$f <- c(TRUE, FALSE, NA, TRUE)
  vl <- spec_to_vegalite(vplot(d) |> mark_point(x = x, y = y) |> facet_wrap(~f))
  expect_identical(vl$facet$sort, c(FALSE, TRUE))
  expect_match(vl$facet$header$labelExpr, "'TRUE'")
})

test_that("free facet scales and resolve_scale() export as Vega-Lite resolve", {
  skip_if_not_installed("jsonlite")
  mt <- mtcars
  mt$gear <- factor(mt$gear)
  p <- vplot(mt) |>
    mark_point(x = wt, y = mpg, color = gear) |>
    facet_wrap(~cyl, scales = "free_y") |>
    resolve_scale(color = "independent")
  vl <- spec_to_vegalite(p)
  # hand-written expectation (validated against the Vega-Lite v5 schema)
  expected <- jsonlite::fromJSON(
    '{
      "scale": {"y": "independent", "color": "independent"},
      "axis": {"y": "independent"},
      "legend": {"color": "independent"}
    }',
    simplifyVector = FALSE
  )
  expect_identical(vl$resolve, expected)
  # the resolve sits on the facet operator, beside `facet` / `spec`
  expect_null(vl$spec$resolve)
  js <- jsonlite::fromJSON(
    spec_to_vegalite(p, json = TRUE),
    simplifyVector = FALSE
  )
  expect_identical(js$resolve, expected)

  # every mapped aesthetic, a grid facet, free x and y; fill shares `color`
  q <- vplot(mt) |>
    mark_point(x = wt, y = mpg, size = hp, shape = gear, alpha = qsec) |>
    facet_grid(am ~ cyl, scales = "free") |>
    resolve_scale(
      size = "independent",
      shape = "independent",
      alpha = "independent",
      fill = "independent"
    )
  r <- spec_to_vegalite(q)$resolve
  expect_setequal(
    names(r$scale),
    c("x", "y", "size", "shape", "opacity", "color")
  )
  expect_true(all(unlist(r$scale) == "independent"))
  expect_setequal(names(r$axis), c("x", "y"))
  expect_setequal(names(r$legend), c("size", "shape", "opacity", "color"))

  # shared (the default) adds nothing; a single panel has no facet, so no resolve
  expect_null(
    spec_to_vegalite(
      vplot(mt) |> mark_point(x = wt, y = mpg) |> facet_wrap(~cyl)
    )$resolve
  )
  expect_null(
    spec_to_vegalite(
      vplot(mt) |>
        mark_point(x = wt, y = mpg) |>
        resolve_scale(y = "independent")
    )$resolve
  )
})

test_that("a facet-level Vega-Lite resolve imports as the resolve lattice", {
  skip_if_not_installed("jsonlite")
  vl <- '{
    "data": {"values": [
      {"a": 1, "b": 2, "g": "x", "f": "p"},
      {"a": 2, "b": 5, "g": "y", "f": "q"},
      {"a": 3, "b": 4, "g": "x", "f": "q"}
    ]},
    "facet": {"field": "f", "type": "nominal"},
    "spec": {
      "mark": "point",
      "encoding": {
        "x": {"field": "a", "type": "quantitative"},
        "y": {"field": "b", "type": "quantitative"},
        "color": {"field": "g", "type": "nominal"}
      }
    },
    "resolve": {
      "scale": {"x": "independent", "color": "independent", "opacity": "shared"},
      "axis": {"x": "independent"},
      "legend": {"color": "independent"}
    }
  }'
  p <- spec_from_vegalite(vl)
  expect_identical(p@resolve, list(x = "independent", color = "independent"))
  expect_no_error(vellum::as_vellum_scene(p))
  # and round-trips through the exporter
  back <- spec_to_vegalite(p)$resolve
  expect_identical(back$scale, list(x = "independent", color = "independent"))

  # an independent guide over a shared scale is reported, not imported
  vl2 <- sub(
    '"axis": {"x": "independent"}',
    '"axis": {"x": "independent", "y": "independent"}',
    vl,
    fixed = TRUE
  )
  expect_warning(p2 <- spec_from_vegalite(vl2), "over a shared scale")
  expect_null(p2@resolve$y)

  # a resolve between layers (no facet) is a dual axis: reported
  layered <- '{
    "data": {"values": [{"a": 1, "b": 2, "c": 3}]},
    "layer": [
      {"mark": "point", "encoding": {"x": {"field": "a"}, "y": {"field": "b"}}},
      {"mark": "line", "encoding": {"x": {"field": "a"}, "y": {"field": "c"}}}
    ],
    "resolve": {"scale": {"y": "independent"}}
  }'
  expect_warning(p3 <- spec_from_vegalite(layered), "between layers")
  expect_length(p3@resolve, 0L)
})
