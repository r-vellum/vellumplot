# A JSON spec is untrusted input: its expressions are checked against an
# allowlist before anything is evaluated.

# A spec over a small inline data frame, with `layer` spliced in as its one
# layer and `extra` merged into the top level.
unsafe_spec <- function(layer, extra = list()) {
  df <- data.frame(wt = c(1, 2, 3), mpg = c(10, 20, 30), cyl = c(4, 6, 8))
  spec <- as_spec(vplot(df) |> mark_point(x = wt, y = mpg))
  spec$layers <- list(utils::modifyList(list(mark = "point"), layer))
  utils::modifyList(spec, extra)
}

# The JSON text of `spec`, as an agent would send it.
as_json_text <- function(spec) {
  jsonlite::toJSON(spec, auto_unbox = TRUE, null = "null", digits = NA)
}

test_that("a JSON channel expression that writes a file is refused before it runs", {
  skip_if_not_installed("jsonlite")
  target <- withr::local_tempfile(fileext = ".txt")
  json <- as_json_text(unsafe_spec(list(
    encoding = list(
      x = list(
        expr = sprintf('{writeLines("pwned", "%s"); wt}', target)
      ),
      y = list(field = "mpg")
    )
  )))
  expect_error(spec_from_json(json), class = "vellumplot_unsafe_spec")
  expect_false(file.exists(target))
  # spec_diagnose() reports it as a diagnostic without evaluating it
  d <- spec_diagnose(json)
  expect_false(d$ok)
  expect_false(file.exists(target))
  msgs <- vapply(d$diagnostics, function(r) r$message, character(1))
  expect_true(any(grepl("encoding$x", msgs, fixed = TRUE)))
  hints <- vapply(d$diagnostics, function(r) r$hint, character(1))
  expect_true(any(grepl("vellumplot_unsafe_spec", hints, fixed = TRUE)))
})

test_that("the refusal names the field and the offending function", {
  spec <- unsafe_spec(list(
    encoding = list(
      x = list(expr = 'log(system("echo hi"))'),
      y = list(field = "mpg")
    )
  ))
  err <- expect_error(from_spec(spec), class = "vellumplot_unsafe_spec")
  expect_match(conditionMessage(err), "layers[[1]]$encoding$x", fixed = TRUE)
  expect_match(conditionMessage(err), "system", fixed = TRUE)
  expect_match(conditionMessage(err), "trusted = TRUE", fixed = TRUE)
  expect_equal(err$field, "layers[[1]]$encoding$x")
})

test_that("each kind of channel expression refuses code outside the allowlist", {
  bad <- c(
    "{wt}",
    "x <- wt",
    "(function() wt)()",
    "base::log(wt)",
    "base:::log(wt)",
    'get("wt")',
    "eval(quote(wt))",
    'do.call("log", list(wt))',
    'Sys.setenv(A = "1")',
    'file.remove("x")',
    "environment()",
    "globalenv()$x",
    "wt@x",
    "mtcars$wt",
    "sapply(wt, log)",
    "Sys.time",
    "log(wt, base = exp)"
  )
  for (expr in bad) {
    spec <- unsafe_spec(list(
      encoding = list(x = list(expr = expr), y = list(field = "mpg"))
    ))
    expect_error(
      from_spec(spec),
      class = "vellumplot_unsafe_spec",
      info = expr
    )
  }
})

test_that("an after_stat expression is checked too", {
  spec <- unsafe_spec(list(
    mark = "bar",
    stat = "bin",
    encoding = list(
      x = list(field = "wt"),
      y = list(expr = 'after_stat(count / nchar(Sys.getenv("HOME")))')
    )
  ))
  expect_error(from_spec(spec), class = "vellumplot_unsafe_spec")
  spec$layers[[1]]$encoding$y <- list(
    expr = 'system("echo hi")',
    after_stat = TRUE
  )
  expect_error(from_spec(spec), class = "vellumplot_unsafe_spec")
})

test_that("a condition's if_false expression is checked", {
  spec <- unsafe_spec(list(
    encoding = list(
      x = list(field = "wt"),
      y = list(field = "mpg"),
      color = list(
        field = "cyl",
        condition = list(selection = "s", if_false = 'system("echo hi")')
      )
    )
  ))
  expect_error(from_spec(spec), class = "vellumplot_unsafe_spec")
})

test_that("facet expressions are checked", {
  spec <- unsafe_spec(
    list(encoding = list(x = list(field = "wt"), y = list(field = "mpg"))),
    extra = list(facet = list(type = "wrap", cols = list('system("echo hi")')))
  )
  expect_error(from_spec(spec), class = "vellumplot_unsafe_spec")
})

test_that("formula parameters are checked, as text and as a formula record", {
  layer <- list(
    mark = "smooth",
    stat = "smooth",
    encoding = list(x = list(field = "wt"), y = list(field = "mpg")),
    stat_params = list(
      method = "lm",
      formula = list(.formula = 'y ~ x + system("echo hi")')
    )
  )
  target <- withr::local_tempfile(fileext = ".txt")
  # `as.formula()` on text evaluates it, so the check runs before it
  layer$stat_params$formula$.formula <- sprintf(
    '{writeLines("pwned", "%s"); y ~ x}',
    target
  )
  expect_error(from_spec(unsafe_spec(layer)), class = "vellumplot_unsafe_spec")
  expect_false(file.exists(target))
  layer$stat_params$formula <- 'y ~ x + system("echo hi")'
  expect_error(from_spec(unsafe_spec(layer)), class = "vellumplot_unsafe_spec")
})

test_that("function names given as text must be on the allowlist", {
  cases <- list(
    list(mark = "fun", params = list(fun = "system")),
    list(mark = "point", stat = "summary", stat_params = list(fun = "system")),
    list(
      mark = "point",
      stat = "summary",
      stat_params = list(fun = "mean", fun.max = "unlink")
    ),
    list(mark = "point", stat = "qq", stat_params = list(distribution = "q")),
    list(
      mark = "smooth",
      stat = "smooth",
      stat_params = list(method = "glm", method.args = list(family = "quit"))
    ),
    list(
      mark = "point",
      stat = "summary",
      stat_params = list(fun = "mean", fun.args = list(na.action = "system"))
    )
  )
  for (layer in cases) {
    layer$encoding <- list(x = list(field = "wt"), y = list(field = "mpg"))
    expect_error(
      from_spec(unsafe_spec(layer)),
      class = "vellumplot_unsafe_spec",
      info = deparse(layer$stat_params %||% layer$params)
    )
  }
})

test_that("a symbol that is neither a column nor a constant is refused", {
  spec <- unsafe_spec(list(
    encoding = list(x = list(expr = "log(secret)"), y = list(field = "mpg"))
  ))
  expect_error(from_spec(spec), class = "vellumplot_unsafe_spec")
})

test_that("allowlisted expressions round-trip through JSON and render", {
  skip_if_not_installed("jsonlite")
  df <- data.frame(x = c(1, 2, 4, 8), cyl = c(4, 6, 8, 4), y = c(3, 1, 2, 5))
  plots <- list(
    vplot(df) |> mark_point(x = log(x), y = y),
    vplot(df) |> mark_point(x = x, y = y, color = factor(cyl)),
    vplot(df) |> mark_point(x = x * 2, y = y),
    vplot(df) |>
      mark_histogram(x = x, y = after_stat(count / max(count)), bins = 3),
    vplot(df) |> mark_smooth(x = x, y = y, method = "lm", formula = y ~ log(x))
  )
  for (p in plots) {
    p2 <- spec_from_json(spec_to_json(p))
    expect_identical(as_spec(p2), as_spec(p))
    expect_no_warning(expect_no_error(vellum::as_vellum_scene(p2)))
  }
})

test_that("smoothing formulas with basis functions round-trip and fit", {
  skip_if_not_installed("jsonlite")
  df <- data.frame(x = 1:30, y = sin(1:30) + (1:30) / 5)
  for (f in list(y ~ poly(x, 2), y ~ splines::ns(x, 3))) {
    p <- vplot(df) |> mark_smooth(x = x, y = y, method = "lm", formula = f)
    p2 <- spec_from_json(spec_to_json(p))
    expect_no_warning(vellum::as_vellum_scene(p2))
  }
})

test_that("a formula with the `.` placeholder passes the check", {
  expect_no_error(
    vellumplot:::.check_safe_expr(quote(~ . * 2), "sec_axis", formula = TRUE)
  )
})

test_that("trusted = TRUE reads a spec that calls functions off the allowlist", {
  skip_if_not_installed("jsonlite")
  spec <- unsafe_spec(list(
    encoding = list(
      x = list(expr = "vapply(wt, function(v) v * 2, numeric(1))"),
      y = list(field = "mpg")
    )
  ))
  expect_error(from_spec(spec), class = "vellumplot_unsafe_spec")
  p <- from_spec(spec, trusted = TRUE)
  expect_no_error(vellum::as_vellum_scene(p))
  json <- as_json_text(spec)
  expect_error(spec_from_json(json), class = "vellumplot_unsafe_spec")
  expect_no_error(spec_from_json(json, trusted = TRUE))
  expect_true(spec_diagnose(json, trusted = TRUE)$ok)
})

test_that("Vega-Lite facet fields are checked", {
  skip_if_not_installed("jsonlite")
  vl <- list(
    data = list(values = list(list(a = 1, b = 2), list(a = 2, b = 3))),
    mark = "point",
    encoding = list(
      x = list(field = "a", type = "quantitative"),
      y = list(field = "b", type = "quantitative")
    ),
    facet = list(field = 'system("echo hi")')
  )
  vl_spec <- list(
    data = vl$data,
    facet = vl$facet,
    spec = list(mark = vl$mark, encoding = vl$encoding)
  )
  expect_error(
    spec_from_vegalite(vl_spec),
    class = "vellumplot_unsafe_spec"
  )
})
